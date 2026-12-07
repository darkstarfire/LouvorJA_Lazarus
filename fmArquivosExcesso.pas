unit fmArquivosExcesso;

{ Port de fmArquivosExcesso.pas/.dfm (Delphi + BusinessSkinForm + FireDAC).

  Verifica arquivos em excesso na coletanea: janela flutuante
  (BorderIcons = []) com painel superior (titulo), listview central com
  checkboxes (arquivos encontrados), barra de progresso na base, painel
  inferior com status e botoes (Marcar Todos, Desmarcar Todos, Inverter
  Selecao, Verificar Novamente, Apagar arquivos selecionados, Fechar).

  Como no Delphi: lista os arquivos do disco, tira os que estao na tabela
  ARQUIVOS_SISTEMA do banco (qrVERIFICA) e mostra o que sobra para o usuario
  marcar e apagar.

  Diferencas em relacao ao Delphi (seguranca e Linux):
  - Varre so a pasta de dados (dir_config, a "config" do Delphi), onde
    ficam todos os arquivos do banco. O Delphi varria a pasta do programa
    inteira; no Linux ela tem o executavel, as bibliotecas e (no
    desenvolvimento) o codigo-fonte, que nao estao no banco e seriam
    listados como "em excesso".
  - O banco de dados (database.db, <idioma>_database.db e os -journal) nunca
    e listado: nao esta na ARQUIVOS_SISTEMA e o Delphi o oferecia para apagar.
    O mesmo vale para server/file/file.ja, que a transmissao regrava a cada
    slide.
  - .mp3 de um audio cujo .opus ainda nao foi baixado nao e listado: o
    programa toca esse .mp3 no lugar do .opus (audioComAlternativaMp3).
  - Comparacao sem diferenciar maiusculas (na duvida, o arquivo fica).
  - So apaga dentro de dir_config; FindClose e listas liberadas (o Delphi
    deixava as listas da recursao e as buscas abertas).
  - A varredura roda uma vez por abertura (OnShow), nao a cada ativacao da
    janela: voltar de outra janela apagava as marcacoes do usuario.
  - Fechar durante a varredura interrompe a varredura (como o Last do
    qrVERIFICA no Delphi).

  Mapeamentos Delphi -> LCL:
  - TbsBusinessSkinForm -> form nativo LCL (BorderIcons = [], bsNone).
  - TbsSkinPanel -> TPanel.
  - TbsSkinStdLabel -> TLabel.
  - TbsSkinListView (lvArquivos, checkboxes, vsReport) -> TListView
    com Checkboxes=True, vsReport.
  - TbsSkinSpeedButton/TbsSkinButton -> TSpeedButton com DM.ico_24x24.
  - TProgressBar -> TProgressBar.
  - TTimer -> TTimer.
  - TGridPanel (gpBotoes) -> TPanel com botoes alinhados alRight.
  - TFDQuery (qrVERIFICA) -> TSQLQuery local sobre DM.ADO, com o mesmo SQL.
  - lbArquivos (TListBox oculta) -> TStringList interna; o componente fica
    no .lfm, oculto e sem uso.
  - TbsSkinScrollBar -> nao necessario (TListView tem scroll nativo).

  Contrato publico: nao ha propriedades publicas alem das herdadas de
  TForm. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls, Buttons,
  ComCtrls, LCLIntf, LCLType, sqldb;

type
  TfArquivosExcesso = class(TForm)
    bsSkinPanel2: TPanel;
    lbl1: TLabel;
    gpBotoes: TPanel;
    btMarcarTodos: TSpeedButton;
    btDesmarcarTodos: TSpeedButton;
    btInverter: TSpeedButton;
    bsSkinPanel1: TPanel;
    lblStatus: TLabel;
    btFechar: TSpeedButton;
    btApaga: TSpeedButton;
    gProgresso: TProgressBar;
    lvArquivos: TListView;
    lbArquivos: TListBox;
    tmrFecha: TTimer;
    btVerifica: TSpeedButton;
    procedure FormActivate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure pnlTopoMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure verificaArquivos();
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure btFecharClick(Sender: TObject);
    procedure tmrFechaTimer(Sender: TObject);
    procedure btVerificaClick(Sender: TObject);
    procedure btApagaClick(Sender: TObject);
    procedure btMarcarTodosClick(Sender: TObject);
    procedure btDesmarcarTodosClick(Sender: TObject);
    procedure btInverterClick(Sender: TObject);
  private
    FCaminhos: TStringList;     { caminho completo de cada linha da lista }
    FVerificar: Boolean;        { varrer na proxima ativacao (uma vez por abertura) }
    FVerificando: Boolean;
    FCancelar: Boolean;
    FFecharAoTerminar: Boolean;
    FPassos: Integer;
    function Raiz: string;
    procedure listaArquivos(const dir, rel: string; lista: TStringList; nivel: Integer);
    procedure carregaReferenciados(ref: TStringList);
    procedure Respira;
  public
    { Public declarations }
  end;

var
  fArquivosExcesso: TfArquivosExcesso;

implementation

{$R *.lfm}

uses
  fmMenu, fmIniciando, dmComponentes, uMensagens,
  qt6, qtwidgets, qtobjects;

procedure TfArquivosExcesso.pnlTopoMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
{$IFNDEF MSWINDOWS}
var
  qw: QWindowH;
{$ENDIF}
begin
  if (Button = mbLeft) then
  begin
    {$IFDEF MSWINDOWS}
    ReleaseCapture;
    {$ELSE}
    { Qt6: arrasto nativo da janela frameless (equivale ao SC_MOVE/HTCAPTION) }
    qw := QWidget_windowHandle(TQtWidget(Self.Handle).Widget);
    if qw <> nil then
      QWindow_startSystemMove(qw);
    {$ENDIF}
  end;
end;

const
  { profundidade maxima de pastas (protege contra laco de links simbolicos) }
  NIVEL_MAXIMO = 32;
  { estado da transmissao, regravado pelo programa a cada slide (fmTransmitir) }
  ARQUIVO_TRANSMISSAO = 'server' + PathDelim + 'file' + PathDelim + 'file.ja';

procedure TfArquivosExcesso.FormShow(Sender: TObject);
begin
  FVerificar := True;
end;

procedure TfArquivosExcesso.FormDestroy(Sender: TObject);
begin
  FreeAndNil(FCaminhos);
end;

function TfArquivosExcesso.Raiz: string;
begin
  Result := IncludeTrailingPathDelimiter(fmIndex.dir_config);
end;

{ Deixa a interface responder (barra de progresso, botao Fechar) sem chamar
  o ProcessMessages a cada arquivo, o que deixava a varredura lenta. }
procedure TfArquivosExcesso.Respira;
begin
  Inc(FPassos);
  if (FPassos mod 200) = 0 then
    Application.ProcessMessages;
end;

{ Arquivos que o programa nunca pode oferecer para apagar, mesmo fora da
  ARQUIVOS_SISTEMA: o banco de dados e os arquivos auxiliares do SQLite. }
function ArquivoProtegido(const nome: string): Boolean;
var
  n: string;
begin
  n := LowerCase(nome);
  Result := (Copy(n, Length(n) - Length('database.db') + 1, MaxInt) = 'database.db') or
            (Pos('.db-journal', n) > 0) or (Pos('.db-wal', n) > 0) or
            (Pos('.db-shm', n) > 0);
end;

procedure TfArquivosExcesso.btFecharClick(Sender: TObject);
begin
  tmrFecha.Enabled := False;
  if FVerificando then
  begin
    { a varredura para no proximo passo e fecha a janela ao sair }
    FCancelar := True;
    FFecharAoTerminar := True;
    Exit;
  end;
  Close;
end;

procedure TfArquivosExcesso.btMarcarTodosClick(Sender: TObject);
var
  i: Integer;
begin
  lvArquivos.Items.BeginUpdate;
  try
    for i := 0 to lvArquivos.Items.Count - 1 do
      lvArquivos.Items[i].Checked := True;
  finally
    lvArquivos.Items.EndUpdate;
  end;
end;

procedure TfArquivosExcesso.btDesmarcarTodosClick(Sender: TObject);
var
  i: Integer;
begin
  lvArquivos.Items.BeginUpdate;
  try
    for i := 0 to lvArquivos.Items.Count - 1 do
      lvArquivos.Items[i].Checked := False;
  finally
    lvArquivos.Items.EndUpdate;
  end;
end;

procedure TfArquivosExcesso.btInverterClick(Sender: TObject);
var
  i: Integer;
begin
  lvArquivos.Items.BeginUpdate;
  try
    for i := 0 to lvArquivos.Items.Count - 1 do
      lvArquivos.Items[i].Checked := not lvArquivos.Items[i].Checked;
  finally
    lvArquivos.Items.EndUpdate;
  end;
end;

procedure TfArquivosExcesso.btApagaClick(Sender: TObject);
var
  i, marcados, falhas: Integer;
  raizAbs, arq: string;
begin
  if FVerificando then
    Exit;

  marcados := 0;
  for i := 0 to lvArquivos.Items.Count - 1 do
    if lvArquivos.Items[i].Checked then
      Inc(marcados);
  if (marcados = 0) then
  begin
    Application.MessageBox('Marque os arquivos que deseja apagar.',
      fmIndex.titulo, MB_OK + MB_ICONINFORMATION);
    Exit;
  end;

  if (not PerguntaSimNao('Atenção: Este recurso irá apagar os arquivos selecionados. Uma vez apagado, não é possível recuperar estes arquivos. Deseja realmente apagar estes arquivos?', fmIndex.titulo))
    then Exit;

  raizAbs := ExpandFileName(Raiz);
  falhas := 0;
  for i := 0 to lvArquivos.Items.Count - 1 do
  begin
    if not lvArquivos.Items[i].Checked then
      Continue;
    if (FCaminhos = nil) or (i >= FCaminhos.Count) then
      Continue;
    arq := ExpandFileName(FCaminhos[i]);
    { nunca fora da pasta de dados, nunca o banco }
    if (Copy(arq, 1, Length(raizAbs)) <> raizAbs) or
       ArquivoProtegido(ExtractFileName(arq)) then
    begin
      Inc(falhas);
      Continue;
    end;
    if not DeleteFile(arq) then
      Inc(falhas);
  end;

  verificaArquivos();

  if (falhas > 0) then
    Application.MessageBox(PChar(IntToStr(falhas) +
      ' arquivo(s) não puderam ser apagados (sem permissão ou em uso).'),
      fmIndex.titulo, MB_OK + MB_ICONWARNING);
end;

procedure TfArquivosExcesso.btVerificaClick(Sender: TObject);
begin
  verificaArquivos();
end;

procedure TfArquivosExcesso.FormActivate(Sender: TObject);
begin
  if not FVerificar then
    Exit;
  FVerificar := False;
  verificaArquivos();
end;

procedure TfArquivosExcesso.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmIndex.FormKeyUp(Sender, Key, Shift);
end;

{ Arquivos de dir (caminho completo) e das subpastas, como caminhos relativos
  a dir_config (rel). Pastas vazias sao removidas, como no Delphi. }
procedure TfArquivosExcesso.listaArquivos(const dir, rel: string;
  lista: TStringList; nivel: Integer);
var
  f: Integer;
  SearchRec: TSearchRec;
  antes: Integer;
begin
  if (nivel > NIVEL_MAXIMO) or FCancelar then
    Exit;

  f := FindFirst(dir + '*', faAnyFile, SearchRec);
  try
    while (f = 0) and not FCancelar do
    begin
      if (SearchRec.Name <> '.') and (SearchRec.Name <> '..') then
      begin
        if DirectoryExists(dir + SearchRec.Name) then
        begin
          { pasta de ajuda ignorada pelo Delphi (config\imagens_hlp) }
          if not ((rel = '') and SameText(SearchRec.Name, 'imagens_hlp')) then
          begin
            antes := lista.Count;
            listaArquivos(dir + SearchRec.Name + PathDelim,
              rel + SearchRec.Name + PathDelim, lista, nivel + 1);
            { RemoveDir so apaga pasta vazia (nao toca em pasta com o banco) }
            if (lista.Count = antes) and not FCancelar then
              RemoveDir(dir + SearchRec.Name);
          end;
        end
        else if not ArquivoProtegido(SearchRec.Name) and
                not SameText(rel + SearchRec.Name, ARQUIVO_TRANSMISSAO) then
          lista.Add(rel + SearchRec.Name);
      end;
      Respira;
      f := FindNext(SearchRec);
    end;
  finally
    FindClose(SearchRec);
  end;
end;

{ Caminhos (relativos a dir_config) dos arquivos que o banco conhece: a
  consulta qrVERIFICA do Delphi. }
procedure TfArquivosExcesso.carregaReferenciados(ref: TStringList);
var
  q: TSQLQuery;
  url, prefixo: string;
begin
  prefixo := 'config' + PathDelim;
  q := TSQLQuery.Create(nil);
  try
    q.DataBase := DM.ADO;
    q.Transaction := DM.trDados;
    q.SQL.Text := 'SELECT URL FROM ARQUIVOS_SISTEMA ORDER BY URL';
    q.Open;
    gProgresso.Position := 0;
    gProgresso.Max := q.RecordCount;
    while not q.EOF and not FCancelar do
    begin
      { o banco grava os caminhos como no Windows: config\musicas\... }
      url := StringReplace(q.FieldByName('URL').AsString, '\', PathDelim, [rfReplaceAll]);
      if SameText(Copy(url, 1, Length(prefixo)), prefixo) then
      begin
        url := Copy(url, Length(prefixo) + 1, MaxInt);
        ref.Add(url);
        { sem o .opus no disco, o programa toca o .mp3 de mesmo nome }
        if SameText(ExtractFileExt(url), '.opus') and not FileExists(Raiz + url) then
          ref.Add(ChangeFileExt(url, '.mp3'));
      end;
      gProgresso.Position := q.RecNo;
      Respira;
      q.Next;
    end;
    q.Close;
  finally
    q.Free;
  end;
end;

procedure TfArquivosExcesso.tmrFechaTimer(Sender: TObject);
begin
  lblStatus.Caption := '';
  Close;
end;

procedure TfArquivosExcesso.verificaArquivos;
var
  i, n: Integer;
  disco, ref: TStringList;
begin
  if FVerificando then
    Exit;
  FVerificando := True;
  FCancelar := False;
  FFecharAoTerminar := False;
  FPassos := 0;
  if FCaminhos = nil then
    FCaminhos := TStringList.Create;

  disco := TStringList.Create;
  ref := TStringList.Create;
  try
    gpBotoes.Visible := False;
    btApaga.Enabled := False;
    btVerifica.Enabled := False;

    gProgresso.Visible := True;
    gProgresso.Style := pbstMarquee;
    lblStatus.Caption := 'Localizando arquivos...';
    lvArquivos.Items.Clear;
    FCaminhos.Clear;
    Application.ProcessMessages;

    listaArquivos(Raiz, '', disco, 0);

    lblStatus.Caption := 'Verificando arquivos...';
    gProgresso.Style := pbstNormal;
    ref.CaseSensitive := False;
    ref.Sorted := True;
    ref.Duplicates := dupIgnore;
    if not FCancelar then
      carregaReferenciados(ref);

    if not FCancelar then
    begin
      lblStatus.Caption := 'Listando arquivos...';
      lvArquivos.Items.BeginUpdate;
      try
        for i := 0 to disco.Count - 1 do
        begin
          if ref.Find(disco[i], n) then
            Continue;
          with lvArquivos.Items.Add do
          begin
            Checked := False;
            Caption := ExtractFileName(disco[i]);
            SubItems.Add('config' + PathDelim + disco[i]);
          end;
          FCaminhos.Add(Raiz + disco[i]);
        end;
      finally
        lvArquivos.Items.EndUpdate;
      end;
    end;
  finally
    ref.Free;
    disco.Free;
    FVerificando := False;
  end;

  lblStatus.Caption := '';
  btApaga.Enabled := True;
  btVerifica.Enabled := True;
  gProgresso.Visible := False;
  gpBotoes.Visible := True;

  if FFecharAoTerminar then
  begin
    Close;
    Exit;
  end;

  { resultado na barra de status (sem caixa modal): a caixa bloqueava a janela
    e o botao Fechar nao respondia enquanto nao fosse confirmada }
  if FCancelar then
    lblStatus.Caption := 'Verificação interrompida.'
  else if lvArquivos.Items.Count <= 0 then
    lblStatus.Caption := 'Nenhum arquivo em excesso encontrado!'
  else
    { texto curto: o rotulo tem ~200 px ao lado dos botoes (no Delphi esta
      frase era uma caixa de mensagem) }
    lblStatus.Caption := 'Sua coletânea possui ' + IntToStr(lvArquivos.Items.Count) +
      ' arquivo(s) em excesso. Marque os que deseja apagar.';
end;

end.
