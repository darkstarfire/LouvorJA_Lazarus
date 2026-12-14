unit fmArquivosFalta;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Forms, Dialogs, Graphics, ExtCtrls, ComCtrls,
  StdCtrls, Buttons, LCLIntf
{$IFDEF MSWINDOWS}
  , Windows
{$ELSE}
  , BaseUnix
{$ENDIF}
  , uControlesDelphi { TButton com icone };

type
  TfArquivosFalta = class(TForm)
    pnlTopo: TPanel;
    lbl1: TLabel;
    gpBotoes: TPanel;
    btMarcarTodos: TSpeedButton;
    btDesmarcarTodos: TSpeedButton;
    btInverter: TSpeedButton;
    lvArquivos: TListView;
    gProgresso: TProgressBar;
    pnlBottom: TPanel;
    lblStatus: TLabel;
    btBaixa: TButton;
    btVerifica: TButton;
    btFechar: TButton;
    tmrFecha: TTimer;
    procedure FormActivate(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure pnlTopoMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure verificaArquivos();
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure btBaixaClick(Sender: TObject);
    procedure btFecharClick(Sender: TObject);
    procedure tmrFechaTimer(Sender: TObject);
    procedure btMarcarTodosClick(Sender: TObject);
    procedure btDesmarcarTodosClick(Sender: TObject);
    procedure btInverterClick(Sender: TObject);
    procedure btVerificaClick(Sender: TObject);
  private
    alerta: Boolean;
    verificado: Boolean;
    procedure limpaLista;
  public
  end;

var
  fArquivosFalta: TfArquivosFalta;

implementation

{$R *.lfm}

uses
  LCLType, fmMenu, dmComponentes, fmIniciando, fmAtualiza, uMensagens;

{$IFNDEF MSWINDOWS}
function InternetGetConnectedState(lpdwFlags: Pointer;
  dwReserved: Cardinal): Boolean;
begin
  Result := True; { TODO UNIX: checagem real de conexao }
end;
{$ENDIF}

{$IFNDEF MSWINDOWS}
function QWidget_windowHandle(AWidget: Pointer): Pointer; external 'libQt6Widgets.so';
procedure QWindow_startSystemMove(AWindow: Pointer); external 'libQt6Gui.so';
{$ENDIF}

procedure TfArquivosFalta.pnlTopoMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
{$IFNDEF MSWINDOWS}
var
  qw: Pointer;
{$ENDIF}
begin
  if (Button = mbLeft) then
  begin
    {$IFDEF MSWINDOWS}
    ReleaseCapture;
    {$ELSE}
    { Qt6: arrasto nativo da janela frameless (equivale ao SC_MOVE/HTCAPTION) }
    qw := QWidget_windowHandle(Pointer(Self.Handle));
    if qw <> nil then
      QWindow_startSystemMove(qw);
    {$ENDIF}
  end;
end;

{ A LCL apaga os itens um a um e, com a árvore visível, o Qt6 refaz o layout
  a cada remoção (BeginUpdate não evita): com milhares de arquivos em falta a
  reabertura congelava antes de a janela aparecer. Com o controle escondido o
  Clear é imediato. }
procedure TfArquivosFalta.limpaLista;
var
  mostrava: Boolean;
begin
  if lvArquivos.Items.Count = 0 then
    Exit;
  mostrava := lvArquivos.Visible;
  lvArquivos.Visible := False;
  try
    lvArquivos.Items.Clear;
  finally
    lvArquivos.Visible := mostrava;
  end;
end;

procedure TfArquivosFalta.btVerificaClick(Sender: TObject);
begin
  verificaArquivos();
end;

procedure TfArquivosFalta.btFecharClick(Sender: TObject);
begin
  tmrFecha.Enabled := False;
  alerta := False;
  DM.qrARQUIVOS_SISTEMA.Last;
  tmrFecha.Enabled := True;
end;

procedure TfArquivosFalta.btMarcarTodosClick(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to lvArquivos.Items.Count - 1 do
    lvArquivos.Items[i].Checked := True;
end;

procedure TfArquivosFalta.btDesmarcarTodosClick(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to lvArquivos.Items.Count - 1 do
    lvArquivos.Items[i].Checked := False;
end;

procedure TfArquivosFalta.btInverterClick(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to lvArquivos.Items.Count - 1 do
    lvArquivos.Items[i].Checked := not lvArquivos.Items[i].Checked;
end;

procedure TfArquivosFalta.btBaixaClick(Sender: TObject);
var
  lista: TStringList;
  i: integer;
  Flags: Cardinal;
  Item: TListItem;
begin
  lista := TStringList.Create;
  for i := 0 to lvArquivos.Items.Count - 1 do
  begin
    if (lvArquivos.Items[i].Checked) then
      lista.Add(lvArquivos.Items[i].SubItems[0]);
  end;

  if (lista.Count <= 0) then
  begin
    application.MessageBox(PChar('Nenhum arquivo selecionado!'), fmMenu.fmIndex.titulo,
      mb_ok + MB_ICONEXCLAMATION);
    lista.Free;
    Exit;
  end;

  if not (InternetGetConnectedState(@Flags, 0)) then
  begin
    application.messagebox(
      PChar('Não foi possível conectar à internet! Verifique sua conexão e ' +
      'tente novamente.'), fmMenu.fmIndex.TITULO, MB_OK + mb_iconerror);
    lista.Free;
    Exit;
  end;

  fIniciando.AppCreateForm(TfAtualiza, fAtualiza);
  fAtualiza.cancela := False;
  fAtualiza.arquivos := lista;
  try
    fAtualiza.ShowModal;
  finally
    { A lista é nossa: libera e não deixa o fAtualiza (reaproveitado)
      apontando para ela. Cada chamador atribui a sua antes do ShowModal. }
    fAtualiza.arquivos := nil;
    lista.Free;
  end;

  limpaLista;
  if (fAtualiza.cancela = True) then
  begin
    application.MessageBox(PChar('Operação cancelada!'), fmMenu.fmIndex.titulo,
      mb_ok + MB_ICONEXCLAMATION);
    tmrFecha.Enabled := False;
    alerta := False;
    DM.qrARQUIVOS_SISTEMA.Last;
    tmrFecha.Enabled := True;
  end
  else if (fAtualiza.arquivos_falha.Count > 0) then
  begin
    gProgresso.Position := 0;
    lblStatus.Caption := '';

    gProgresso.Max := fAtualiza.arquivos_falha.Count;
    btBaixa.Enabled := False;
    btVerifica.Enabled := False;
    for i := 0 to fAtualiza.arquivos_falha.Count - 1 do
    begin
      lblStatus.Caption := 'Verificando falhas... ' +
        IntToStr(DM.qrARQUIVOS_SISTEMA.RecNo) + ' / ' +
        IntToStr(DM.qrARQUIVOS_SISTEMA.RecordCount);

      Item := lvArquivos.Items.Add;
      Item.Checked := True;
      Item.Caption := ExtractFileName(fAtualiza.arquivos_falha[i]);
      Item.SubItems.Add(fAtualiza.arquivos_falha[i]);
      Item.SubItems.Add('Falha no Download');

      gProgresso.Position := DM.qrARQUIVOS_SISTEMA.RecNo;
      Application.ProcessMessages;
    end;

    btBaixa.Enabled := True;
    btVerifica.Enabled := True;
    lblStatus.Caption := 'Falha no Download: ' +
      IntToStr(fAtualiza.arquivos_falha.Count);

    application.MessageBox(
      'Alguns arquivos não puderam ser baixados!' + #13#10 +
      'Pode ser que seu firewall ou antivírus esteja impedindo o download. ' +
      'Adicione este programa à lista de exceções ou desative temporariamente ' +
      'o firewall e antivírus, tente novamente.',
      fmMenu.fmIndex.titulo, mb_ok + MB_ICONINFORMATION);
  end
  else
  begin
    if (fAtualiza.erro <> True) then
      application.MessageBox(PChar('Arquivos atualizados com sucesso!'),
        fmMenu.fmIndex.titulo, mb_ok + MB_ICONINFORMATION);
    tmrFecha.Enabled := False;
    alerta := False;
    DM.qrARQUIVOS_SISTEMA.Last;
    tmrFecha.Enabled := True;
  end;
end;

procedure TfArquivosFalta.FormActivate(Sender: TObject);
begin
  { OnActivate dispara toda vez que a janela reganha o foco, inclusive
    quando o fAtualiza interno fecha. Sem esta trava a verificação do
    acervo inteiro recomeca sozinha. O botão Verifica chama direto. }
  if verificado then
    Exit;
  verificado := True;

  { Harness de run automatizado (LOUVORJA_AUTOEXIT): o original stub
    auto-fechava; sem isto o MessageBox de verificaArquivos trava o
    ShowModal do tmrVersao e o run nunca termina. Produção não seta a env. }
  if GetEnvironmentVariable('LOUVORJA_AUTOEXIT') = '1' then
  begin
    ModalResult := mrOk;
    Exit;
  end;
  verificaArquivos();
end;

procedure TfArquivosFalta.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  alerta := True;
  fmMenu.fmIndex.FormKeyUp(Sender, Key, Shift);
end;

procedure TfArquivosFalta.tmrFechaTimer(Sender: TObject);
begin
  { Disparo único: ligado continuaria chamando Close a cada 10 ms com a
    janela escondida e fecharia a próxima abertura antes de ela aparecer. }
  tmrFecha.Enabled := False;
  lblStatus.Caption := '';
  Close;
end;

procedure TfArquivosFalta.FormClose(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  { O form é reaproveitado (AppCreateForm não recria): zera o estado da
    sessão para a próxima abertura verificar de novo, como no Delphi. }
  tmrFecha.Enabled := False;
  verificado := False;
  { Esvazia já aqui: com milhares de itens o ShowModal seguinte levava tempo
    só para exibir a árvore ainda cheia, antes mesmo do OnShow. }
  limpaLista;
end;

{ Existência e tamanho numa chamada só ao sistema de arquivos. Pasta não conta
  como arquivo.

  O tamanho vinha de fmIndex.FileSize(url), com o caminho RELATIVO, enquanto a
  existência era conferida no caminho absoluto. Fora da pasta do exe o relativo
  não resolvia, o tamanho voltava -1 e a checagem de arquivo danificado nunca
  rodava: truncado passava por íntegro.

  No FPC, FileExists já é falso para diretórios; usa fpstat (um syscall) onde
  disponível, senão FileExists+FileSize. }
{$IFDEF MSWINDOWS}
function dadosDoArquivo(const caminho: string; out tamanho: Int64): Boolean;
var
  info: TWin32FileAttributeData;
begin
  tamanho := -1;
  Result := GetFileAttributesEx(PChar(caminho), GetFileExInfoStandard, @info);
  if not Result then
    Exit;
  Result := (info.dwFileAttributes and FILE_ATTRIBUTE_DIRECTORY) = 0;
  if Result then
    tamanho := Int64(info.nFileSizeHigh) shl 32 or Int64(info.nFileSizeLow);
end;
{$ELSE}
function dadosDoArquivo(const caminho: string; out tamanho: Int64): Boolean;
var
  st: BaseUnix.Stat;
begin
  tamanho := -1;
  Result := FpStat(caminho, st) = 0;
  if not Result then
    Exit;
  Result := BaseUnix.FpS_ISREG(st.st_mode);
  if Result then
    tamanho := st.st_size;
end;
{$ENDIF}

procedure TfArquivosFalta.verificaArquivos;
const
  { De quantos em quantos arquivos a tela acompanha a varredura. }
  PASSO_INTERFACE = 100;
var
  Item: TListItem;
  existe: Boolean;
  a_sim, a_nao: Integer;
  tamanho: Int64;
  url, completo: string;
  usa_mp3: Boolean;
  lidos: Integer;

  procedure mostraProgresso;
  begin
    lblStatus.Caption := 'Verificando... ' +
      IntToStr(DM.qrARQUIVOS_SISTEMA.RecNo) + ' / ' +
      IntToStr(DM.qrARQUIVOS_SISTEMA.RecordCount);
    gProgresso.Position := DM.qrARQUIVOS_SISTEMA.RecNo;
    Application.ProcessMessages;
  end;

begin
  gpBotoes.Visible := False;

  alerta := True;
  gProgresso.Position := 0;
  limpaLista;
  lblStatus.Caption := '';
  a_sim := 0;
  a_nao := 0;
  lidos := 0;

  DM.qrARQUIVOS_SISTEMA.Close;
  DM.qrARQUIVOS_SISTEMA.Open;
  DM.qrARQUIVOS_SISTEMA.First;
  gProgresso.Max := DM.qrARQUIVOS_SISTEMA.RecordCount;
  btBaixa.Enabled := False;
  btVerifica.Enabled := False;

  mostraProgresso;

  { Sem isto o ListView recalcula o layout e repinta a cada item inserido.
    Numa instalação nova, com milhares de arquivos em falta, é o que trava a
    tela: assim ele desenha a lista uma vez, no fim. }
  lvArquivos.Items.BeginUpdate;
  try
    while not DM.qrARQUIVOS_SISTEMA.Eof do
    begin
      url := DM.qrARQUIVOS_SISTEMA.FieldByName('URL').AsString;
      if (fIniciando.paramexec.Strings.Values['dir_config'] <> '') then
        url := StringReplace(url, 'config' + PathDelim,
          fIniciando.paramexec.Strings.Values['dir_config'] + PathDelim,
          [rfIgnoreCase, rfReplaceAll]);
      { O banco grava URLs com \ (estilo Windows); normaliza para o SO. }
      url := StringReplace(url, '\', PathDelim, [rfReplaceAll]);
      completo := ExtractFilePath(Application.ExeName) + url;
      existe := dadosDoArquivo(completo, tamanho);

      { Transição mp3 -> opus: quem já tem o .mp3 de mesmo nome não precisa
        baixar o .opus. O TAMANHO do registro é do opus, então nesse caso
        não faz sentido conferir o tamanho do arquivo. }
      usa_mp3 := False;
      if not existe then
      begin
        usa_mp3 := (fmMenu.fmIndex.audioComAlternativaMp3(completo) <> completo);
        existe := usa_mp3;
      end;

      if not existe then
      begin
        Item := lvArquivos.Items.Add;
        Item.Checked := not existe;
        Item.Caption := DM.qrARQUIVOS_SISTEMA.FieldByName('ARQUIVO').AsString;
        Item.SubItems.Add(url);
        a_nao := a_nao + 1;
        Item.SubItems.Add('Não encontrado');
      end
      else if usa_mp3 then
        a_sim := a_sim + 1
      else if (DM.qrARQUIVOS_SISTEMA.FieldByName('TAMANHO').AsInteger > 0) then
      begin
        if (tamanho >= 0) and
          (tamanho < DM.qrARQUIVOS_SISTEMA.FieldByName('TAMANHO').AsInteger) then
        begin
          Item := lvArquivos.Items.Add;
          Item.Checked := True;
          Item.Caption := DM.qrARQUIVOS_SISTEMA.FieldByName('ARQUIVO').AsString;
          Item.SubItems.Add(url);
          Item.SubItems.Add('Danificado');
          a_nao := a_nao + 1;
        end
        else
          a_sim := a_sim + 1;
      end
      else
        a_sim := a_sim + 1;

      Inc(lidos);
      if (lidos mod PASSO_INTERFACE = 0) then
        mostraProgresso;

      DM.qrARQUIVOS_SISTEMA.Next;
    end;
  finally
    lvArquivos.Items.EndUpdate;
  end;

  gProgresso.Position := gProgresso.Max;
  btBaixa.Enabled := True;
  btVerifica.Enabled := True;
  lblStatus.Caption := 'Encontrados: ' + IntToStr(a_sim) + #13#10 +
    'Em falta/danificado(s): ' + IntToStr(a_nao);

  if (alerta) and (a_nao <= 0) then
  begin
    application.MessageBox(
      'Sua coletânea está completa! Nenhum arquivo está faltando.',
      fmMenu.fmIndex.titulo, mb_ok + MB_ICONINFORMATION);
  end
  else if (alerta) then
  begin
    if PerguntaSimNao(
      'Sua coletânea possui ' + IntToStr(a_nao) +
      ' arquivo(s) faltando ou danificado(s)!' + #13#10 +
      'Deseja baixar estes arquivos agora? (necessário conexão com a internet)',
      fmMenu.fmIndex.titulo) then
      btBaixaClick(nil);
  end;

  gpBotoes.Visible := True;
end;

end.