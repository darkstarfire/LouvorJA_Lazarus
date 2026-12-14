unit uProgressoLongo;

//Janela de andamento para operacao que mexe em muitos bytes.
//
//Nasceu para o pacote da liturgia avulsa (.llja): com um video dentro, gravar
//ou extrair o pacote leva segundos, e antes disso o programa simplesmente
//ficava parado sem dizer nada.
//
//SO APARECE ACIMA DE UM TAMANHO (LIMIAR_PROGRESSO). A decisao e tomada aqui, a
//partir do total que o progresso informa, e NAO por quem chama medir arquivos
//antes: assim a regra existe num lugar so e vale para gravar, extrair e repor,
//que tem contas de total diferentes.
//
//NAO CHAMA Application.ProcessMessages, de proposito. Bombear mensagens aqui
//deixaria o operador clicar na liturgia no meio da gravacao, e o pedido de
//sincronizacao que esse clique gera seria DESCARTADO pela trava de reentrancia
//(fmMenu.sincronizaAvulsaNoPacote sai na hora quando sincronizandoAvulsa esta
//ligado) -- ou seja, a alteracao dele se perderia em silencio.
//
//Nao tem Cancelar: interromper a gravacao deixaria o pacote pela metade. O
//.tmp em que o fmMenu grava protege o pacote antigo, mas a alteracao se perde
//de qualquer forma, e um botao que promete menos do que parece e pior que
//nenhum.
//
//PORTE LAZARUS/QT6 (do uProgressoLongo.pas do Delphi, b14284f):
//- Repaint, e nao Update. No widgetset Qt6 o TWinControl.Update vira
//  QWidget_update, que so AGENDA a pintura para o laco de eventos -- e o laco
//  nao roda durante a gravacao, entao a janela ficaria em branco. O Repaint
//  vira QWidget_repaint, que pinta na hora (a janela e os filhos), sem atender
//  a fila: clique nenhum chega a liturgia no meio do caminho.
//- poMainFormCenter em vez de poScreenCenter: com a projecao em outro
//  monitor, a janela aparece onde o operador esta, e nao sobre o telao.
//- fsStayOnTop, como no Delphi: a janela vira "manter acima" no KWin e nao
//  nasce atras de outra janela do programa.
//- A barra ganha o verde do gauge do skin, como as demais (uCamposEstilo).
//- GetTickCount64 (o Delphi 10.2 so tinha o de 32 bits).

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ComCtrls, Graphics;

const
  //Abaixo disto nenhuma janela aparece. 50 MB foi o pedido do usuario do
  //oficial em 2026-12-10, depois de testar com um arquivo de 300 MB.
  LIMIAR_PROGRESSO = Int64(50) * 1024 * 1024;

  //Intervalo minimo entre repintes, em milissegundos. Um arquivo de 300 MB
  //gera milhares de avisos (um por bloco copiado); repintar em todos custaria
  //mais que a copia.
  MS_ENTRE_REPINTES = 60;

type
  TProgressoLongo = class
  private
    FJanela: TForm;
    FTitulo: TLabel;
    FNome: TLabel;
    FBarra: TProgressBar;
    FTexto: string;
    FUltimoRepinte: QWord;
    FUltimoNome: string;
    procedure cria;
    procedure esperaExposta;
  public
    constructor Create(const texto: string);
    destructor Destroy; override;

    //Assinatura igual a TProgressoLlja, de proposito: e passada direto como
    //retorno de chamada para gravaLlja, abreLlja e repoeDoPacote.
    procedure anda(const feito, total: Int64; const nome: string);
  end;

implementation

uses
  uCamposEstilo{$IFNDEF MSWINDOWS}, qt6, qtwidgets{$ENDIF};

constructor TProgressoLongo.Create(const texto: string);
begin
  inherited Create;
  FTexto := texto;
  FUltimoRepinte := 0;
end;

destructor TProgressoLongo.Destroy;
begin
  //A janela pode nunca ter sido criada, e esse e o caso comum: pacote pequeno.
  FJanela.Free;
  inherited Destroy;
end;

procedure TProgressoLongo.cria;
begin
  FJanela := TForm.CreateNew(nil);
  FJanela.BorderStyle := bsDialog;
  FJanela.BorderIcons := [];
  FJanela.Position := poMainFormCenter;
  FJanela.FormStyle := fsStayOnTop;
  FJanela.ClientWidth := 430;
  FJanela.ClientHeight := 112;
  FJanela.Caption := Application.Title;

  FTitulo := TLabel.Create(FJanela);
  FTitulo.AutoSize := False;
  FTitulo.SetBounds(16, 14, FJanela.ClientWidth - 32, 20);
  FTitulo.Caption := FTexto;
  FTitulo.Font.Style := [fsBold];
  FTitulo.Parent := FJanela;

  FNome := TLabel.Create(FJanela);
  FNome.AutoSize := False;
  FNome.SetBounds(16, 38, FJanela.ClientWidth - 32, 20);
  FNome.Caption := '';
  FNome.Parent := FJanela;

  FBarra := TProgressBar.Create(FJanela);
  FBarra.SetBounds(16, 70, FJanela.ClientWidth - 32, 20);
  FBarra.Min := 0;
  FBarra.Max := 1000;
  FBarra.Position := 0;
  FBarra.Parent := FJanela;

  FJanela.Show;
  BarrasDeProgressoVerdes(FJanela);
  esperaExposta;
  FJanela.Repaint;
end;

//O Qt so pinta a janela depois do evento de exposicao do servidor X, e ele
//chega pela fila. Atende a fila SEM entrada do usuario ate a janela estar
//exposta (limite de meio segundo): clique e tecla ficam guardados para depois
//da operacao, e a fila do QueueAsyncCall do LCL -- onde mora o pedido de
//sincronizacao da Avulsa -- nao roda aqui, so no Application.ProcessMessages.
procedure TProgressoLongo.esperaExposta;
{$IFNDEF MSWINDOWS}
var
  limite: QWord;
  janela: QWindowH;
begin
  limite := GetTickCount64 + 500;
  repeat
    QCoreApplication_processEvents(QEventLoopExcludeUserInputEvents);
    janela := QWidget_windowHandle(TQtWidget(FJanela.Handle).Widget);
    if (janela <> nil) and QWindow_isExposed(janela) then
      Break;
    Sleep(5);
  until (GetTickCount64 > limite);
end;
{$ELSE}
begin
end;
{$ENDIF}

procedure TProgressoLongo.anda(const feito, total: Int64; const nome: string);
var
  agora: QWord;
  posicao: Integer;
begin
  //Trabalho pequeno nao ganha janela. O teste e no TOTAL, nunca no que ja foi
  //feito: do contrario a janela apareceria no meio do caminho de uma operacao
  //que nem ia demorar.
  if (total < LIMIAR_PROGRESSO) then
    Exit;

  if (FJanela = nil) then
    cria;

  agora := GetTickCount64;

  //Repinta quando passou o intervalo, quando trocou de arquivo, ou no fim.
  if (agora - FUltimoRepinte < MS_ENTRE_REPINTES) and (nome = FUltimoNome) and
     (feito < total) then
    Exit;

  FUltimoRepinte := agora;
  FUltimoNome := nome;

  if (total > 0) then
    posicao := Round(feito / total * FBarra.Max)
  else
    posicao := 0;

  //A soma dos avisos pode passar do total (o total da gravacao e uma
  //estimativa em passadas). Barra travada no fim e melhor que barra que volta.
  if (posicao > FBarra.Max) then
    posicao := FBarra.Max;

  FBarra.Position := posicao;
  FNome.Caption := nome;

  //Repaint, nao Update nem ProcessMessages -- ver o cabecalho da unit.
  FJanela.Repaint;
end;

end.
