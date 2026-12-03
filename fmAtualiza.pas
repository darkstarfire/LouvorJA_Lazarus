unit fmAtualiza;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Forms, Dialogs, Graphics, ExtCtrls, ComCtrls,
  StdCtrls, IdComponent, fphttpclient, opensslsockets;

type
  TfAtualiza = class(TForm)
    pnlMain: TPanel;
    img1: TImage;
    sTitulo: TLabel;
    pbProgresso: TProgressBar;
    sProgresso: TLabel;
    pbProgressoT: TProgressBar;
    sProgressoT: TLabel;
    pnlBottom: TPanel;
    sStatus: TLabel;
    btCancelar: TButton;
    tmrFecha: TTimer;
    procedure FormActivate(Sender: TObject);
    procedure http_baixa();
    function bancoTemUrlDownload(const arquivo: string): Boolean;
    function urlParaCaminhoLocal(const caminhoLocal, base, urlBanco,
      idioma: string): string;
    function baixaArquivo(const url, destinoTemp: string): Boolean;
    procedure httpWork(ASender: TObject; const ContentLength,
      CurrentPos: Int64);
    function getParametros(const url: string; out corpo: string): Boolean;
    procedure btCancelarClick(Sender: TObject);
    procedure tmrFechaTimer(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
  private
    { Private declarations }
    temUrlDownload: Boolean;
    FIniciado: Boolean;   { o download ja foi disparado nesta exibicao }
    FUltimaBomba: QWord;  { ultimo ProcessMessages durante o download }
    procedure IniciaDownload(Data: PtrInt);
    procedure BombaUI;
    procedure httpPump(ASender: TObject; const ContentLength,
      CurrentPos: Int64);
  public
    { Public declarations }
    arquivos: TStringList;
    arquivos_falha: TStringList;
    cancela: Boolean;
    erro: Boolean;
  end;

var
  fAtualiza: TfAtualiza;

implementation

{$R *.lfm}

uses
  SQLdb, SQLite3Conn, StrUtils, LCLType, DB, uArquivosWeb, fmMenu, dmComponentes,
  fmIniciando, fmStubs;

{$IFNDEF MSWINDOWS}
function InternetGetConnectedState(lpdwFlags: Pointer;
  dwReserved: Cardinal): Boolean;
begin
  Result := True;
end;
{$ENDIF}

{ Espera com paint/message loop (Sleep puro bloqueia o LCL). }
procedure EsperaComUI(ms: Cardinal);
var
  fim: QWord;
begin
  fim := GetTickCount64 + ms;
  while GetTickCount64 < fim do
  begin
    Application.ProcessMessages;
    Sleep(20);
  end;
end;

{ WinAPI CopyFile: copia bytes via TFileStream (bFailIfExists = nao sobrescrever) }
function CopiaArquivo(const origem, destino: string;
  bFailIfExists: Boolean): Boolean;
var
  src, dst: TFileStream;
begin
  Result := False;
  if bFailIfExists and FileExists(destino) then
    Exit;
  try
    src := TFileStream.Create(origem, fmOpenRead or fmShareDenyNone);
    try
      dst := TFileStream.Create(destino, fmCreate);
      try
        if src.Size > 0 then
          dst.CopyFrom(src, 0);
        Result := True;
      finally
        dst.Free;
      end;
    finally
      src.Free;
    end;
  except
    Result := False;
  end;
end;

function TfAtualiza.urlParaCaminhoLocal(const caminhoLocal, base, urlBanco,
  idioma: string): string;
var
  local, remoto, localDb: string;
begin
  Result := '';

  local := trim(caminhoLocal);
  if (local = '') then
    Exit;

  if SameText(local, 'config' + PathDelim + 'database.db') or
     SameText(local, 'config' + PathDelim + idioma + '_database.db') or
     SameText(local, 'config\database.db') or
     SameText(local, 'config\' + idioma + '_database.db') then
  begin
    Result := trim(urlBanco);
    Exit;
  end;

  if (not temUrlDownload) or (not DM.qrARQUIVOS_SISTEMA.Active) then
    Exit;

  { O banco grava URLs com \ (Windows). A lista de download no Linux traz /
    (PathDelim). Tenta os dois formatos no Locate. }
  localDb := StringReplace(local, '/', '\', [rfReplaceAll]);
  if not DM.qrARQUIVOS_SISTEMA.Locate('URL', localDb, [loCaseInsensitive]) then
    if not DM.qrARQUIVOS_SISTEMA.Locate('URL', local, [loCaseInsensitive]) then
      Exit;

  remoto := trim(DM.qrARQUIVOS_SISTEMA.FieldByName('URL_DOWNLOAD').AsString);
  if (remoto = '') then
    Exit;

  Result := urlDoArquivo(base, remoto);
end;

function TfAtualiza.bancoTemUrlDownload(const arquivo: string): Boolean;
var
  conexao: TSQLite3Connection;
  trans: TSQLTransaction;
  consulta: TSQLQuery;
begin
  Result := False;
  if not FileExists(arquivo) then
    Exit;

  conexao := TSQLite3Connection.Create(nil);
  trans := TSQLTransaction.Create(nil);
  try
    try
      conexao.DatabaseName := arquivo;
      conexao.Transaction := trans;
      trans.DataBase := conexao;
      conexao.Connected := True;

      consulta := TSQLQuery.Create(nil);
      try
        consulta.Database := conexao;
        consulta.Transaction := trans;
        consulta.SQL.Text :=
          'SELECT URL_DOWNLOAD FROM ARQUIVOS_SISTEMA LIMIT 1';
        consulta.Open;
        Result := True;
        consulta.Close;
      finally
        consulta.Free;
      end;

      conexao.Close;
    except
      on E: Exception do
        fmMenu.fmIndex.gravaLog('Banco baixado sem a coluna URL_DOWNLOAD: ' +
          E.Message);
    end;
  finally
    trans.Free;
    conexao.Free;
  end;
end;

procedure TfAtualiza.http_baixa;
var
  i: Integer;
  base, urlBanco, lang, url, destino, temp, dir: string;
begin
  lang := LowerCase(fIniciando.LANG);
  base := trim(fmMenu.fmIndex.param.Strings.Values['https_files']);
  urlBanco := trim(fmMenu.fmIndex.param.Strings.Values['https_db_' + lang]);

  if (base = '') then
  begin
    Application.MessageBox(
      PChar('Não foi possível obter o endereço dos arquivos!'),
      fmMenu.fmIndex.TITULO, mb_ok + MB_ICONERROR);
    erro := True;
    tmrFecha.Enabled := True;
    Exit;
  end;

  for i := 0 to arquivos.Count - 1 do
  begin
    if cancela or tmrFecha.Enabled then
      Break;

    url := urlParaCaminhoLocal(arquivos[i], base, urlBanco, lang);
    if (url = '') then
    begin
      fmMenu.fmIndex.gravaLog('Sem endereço de download para: ' + arquivos[i]);
      arquivos_falha.Add(arquivos[i]);
      sStatus.Caption := 'Falha no download: ' + IntToStr(arquivos_falha.Count);
      Continue;
    end;

    fmMenu.fmIndex.gravaLog('Baixando: ' + url);

    sTitulo.Caption := 'Baixando arquivo ''' + ExtractFileName(arquivos[i]) + '''';
    sProgressoT.Caption := 'Arquivo ' + IntToStr(i + 1) + ' / ' +
      IntToStr(arquivos.Count);
    pbProgressoT.Max := arquivos.Count;
    pbProgressoT.Position := i + 1;
    pbProgresso.Position := 0;
    pbProgresso.Max := 0;
    pbProgresso.Style := pbstMarquee;
    sProgresso.Caption := '';
    Application.ProcessMessages;

    temp := fmMenu.fmIndex.dir_temp + 'arquivo_' +
      FormatDateTime('yyyymmdd_hhnnsszzz', Now()) + '.~tmp';

    if baixaArquivo(url, temp) then
    begin
      if SameText(ExtractFileName(arquivos[i]), 'database.db') and
         (not bancoTemUrlDownload(temp)) then
      begin
        DeleteFile(temp);
        fmMenu.fmIndex.gravaLog('O banco baixado nao traz a coluna URL_DOWNLOAD');
        arquivos_falha.Add(arquivos[i]);
        sStatus.Caption := 'Falha no download: ' + IntToStr(arquivos_falha.Count);
        Continue;
      end;

      { lista no formato do banco (\\). Base: config\\... sob dir_config
        (respeita override de teste); o resto sob a pasta do exe. }
      destino := caminhoDoSistema(arquivos[i]);
      if SameText(Copy(destino, 1, Length('config' + PathDelim)),
        'config' + PathDelim) then
        destino := IncludeTrailingPathDelimiter(fmMenu.fmIndex.dir_config) +
          Copy(destino, Length('config' + PathDelim) + 1, MaxInt)
      else
        destino := ExtractFilePath(Application.ExeName) + destino;
      dir := ExtractFilePath(destino);
      if not DirectoryExists(dir) then
        ForceDirectories(dir);

      CopiaArquivo(temp, destino, False);
      DeleteFile(temp);
    end
    else
    begin
      if FileExists(temp) then
        DeleteFile(temp);
      if not (cancela or tmrFecha.Enabled) then
      begin
        arquivos_falha.Add(arquivos[i]);
        sStatus.Caption := 'Falha no download: ' + IntToStr(arquivos_falha.Count);
      end;
    end;
  end;

  sTitulo.Caption := 'Finalizando...';
  pbProgressoT.Max := 1;
  pbProgressoT.Position := 1;
  tmrFecha.Enabled := True;
end;

function TfAtualiza.baixaArquivo(const url, destinoTemp: string): Boolean;
var
  tentativa: Integer;
  http: TFPHTTPClient;
begin
  Result := False;

  http := TFPHTTPClient.Create(nil);
  try
    http.AllowRedirect := True;
    http.OnDataReceived := @httpWork;
    http.AddHeader('User-Agent', 'Mozilla/3.0 (compatible; Indy Library)');
    for tentativa := 1 to 2 do
    begin
      if cancela or tmrFecha.Enabled then
        Exit;

      if (tentativa = 2) then
      begin
        sTitulo.Caption := 'Falha no download... Tentando novamente...';
        Application.ProcessMessages;
        EsperaComUI(2000);
      end;

      try
        if FileExists(destinoTemp) then
          DeleteFile(destinoTemp);

        http.Get(url, destinoTemp);
        Result := FileExists(destinoTemp) and
          (fmMenu.fmIndex.FileSize(destinoTemp) > 0);

        if Result then
          Exit;
      except
        on E: Exception do
          fmMenu.fmIndex.gravaLog('Falha ao baixar ' + url + ': ' + E.Message);
      end;
    end;
  finally
    http.Free;
  end;
end;

procedure TfAtualiza.httpWork(ASender: TObject; const ContentLength,
  CurrentPos: Int64);
begin
  if (tmrFecha.Enabled) or cancela then
    Exit;

  if (ContentLength > 0) then
  begin
    if (pbProgresso.Max <> ContentLength) then
    begin
      pbProgresso.Position := 0;
      pbProgresso.Max := ContentLength;
      pbProgresso.Style := pbstNormal;
    end;
    pbProgresso.Position := CurrentPos;
    sProgresso.Caption := IntToStr(CurrentPos div 1024) + ' KB / ' +
      IntToStr(ContentLength div 1024) + ' KB';
  end
  else
  begin
    pbProgresso.Style := pbstMarquee;
    sProgresso.Caption := IntToStr(CurrentPos div 1024) + ' KB';
  end;
  BombaUI;
end;

{ O download e sincrono (TFPHTTPClient na thread principal): sem devolver o
  controle ao loop de mensagens a janela nao pinta o progresso, o Cancelar
  nao responde e a tela parece congelada. Bombeia no maximo a cada 50ms. }
procedure TfAtualiza.BombaUI;
begin
  if GetTickCount64 - FUltimaBomba < 50 then
    Exit;
  FUltimaBomba := GetTickCount64;
  Application.ProcessMessages;
end;

{ OnDataReceived da busca de parametros: so mantem a janela viva. }
procedure TfAtualiza.httpPump(ASender: TObject; const ContentLength,
  CurrentPos: Int64);
begin
  BombaUI;
end;

{ TFPHTTPClient: OpenSSL 3 do sistema (Indy so carrega 1.0.x e o .so 1.0.0
  e 32-bit neste Slackware). }
function TfAtualiza.getParametros(const url: string; out corpo: string): Boolean;
var
  http: TFPHTTPClient;
begin
  Result := False;
  corpo := '';
  http := TFPHTTPClient.Create(nil);
  try
    http.AllowRedirect := True;
    http.AddHeader('Api-Token', fmMenu.fmIndex.api_token);
    http.OnDataReceived := @httpPump;
    http.AddHeader('User-Agent', 'Mozilla/3.0 (compatible; Indy Library)');
    try
      corpo := http.Get(url);
      Result := True;
    except
      on E: Exception do
        fmMenu.fmIndex.gravaLog('Falha ao obter params ' + url + ': ' + E.Message);
    end;
  finally
    http.Free;
  end;
end;

procedure TfAtualiza.tmrFechaTimer(Sender: TObject);
begin
  fAtualiza.Close;
end;

procedure TfAtualiza.btCancelarClick(Sender: TObject);
begin
  cancela := True;
  try
    tmrFecha.Enabled := True;
  except
  end;
  pbProgresso.Position := 0;
  pbProgressoT.Position := 0;
end;

procedure TfAtualiza.FormActivate(Sender: TObject);
begin
  { LOUVORJA_AUTOEXIT: nao bloqueia runs automatizados (mesmo harness do
    fmArquivosFalta). Producao nao seta a env. }
  if GetEnvironmentVariable('LOUVORJA_AUTOEXIT') = '1' then
  begin
    cancela := True;
    ModalResult := mrOk;
    Exit;
  end;

  { No Delphi o download rodava aqui dentro. No Qt6 o OnActivate chega antes
    de a janela ser mapeada/pintada: rodando sincrono aqui a janela de
    progresso nunca aparecia e a tela congelava ate o fim do download.
    Dispara depois (fila assincrona) e uma vez so: o OnActivate volta a
    disparar quando uma MessageBox fecha. }
  if FIniciado then
    Exit;
  FIniciado := True;
  Application.QueueAsyncCall(@IniciaDownload, 0);
end;

procedure TfAtualiza.IniciaDownload(Data: PtrInt);
var
  LinkPag, txt: string;
begin
  { deixa o gerenciador de janelas mapear e o Qt pintar o form }
  EsperaComUI(150);

  cancela := False;
  erro := False;

  tmrFecha.Enabled := False;
  arquivos_falha.Clear;
  sStatus.Caption := '';

  fmMenu.fmIndex.gravaLog('Buscando parametros');

  sTitulo.Caption := 'Buscando informações...';
  pbProgresso.Style := pbstMarquee;

  fmMenu.fmIndex.gravaLog('URL: ' + fmMenu.fmIndex.url_params);

  try
    if not getParametros(fmMenu.fmIndex.url_params, LinkPag) then
    begin
      EsperaComUI(2000);
      if not getParametros(fmMenu.fmIndex.url_params, LinkPag) then
      begin
        Application.MessageBox(PChar('Não foi possível se conectar!'),
          fmMenu.fmIndex.TITULO, mb_ok + MB_ICONERROR);
        tmrFecha.Enabled := True;
        erro := True;
        Exit;
      end;
    end;
  except
    Application.MessageBox(PChar('Não foi possível se conectar!'),
      fmMenu.fmIndex.TITULO, mb_ok + MB_ICONERROR);
    tmrFecha.Enabled := True;
    erro := True;
    Exit;
  end;
  txt := LinkPag;
  txt := IfThen(trim(txt) = '', '=', txt);
  fmMenu.fmIndex.Param.Strings.Text := txt;
  fmMenu.fmIndex.Param.Strings.SaveToFile(fmMenu.fmIndex.dir_dados +
    'configweb.ja');

  sTitulo.Caption := 'Obtendo informações dos arquivos...';
  { So consulta o banco se ele existe: no arranque SEM banco (download do
    database.db) o DM.ADO ainda nao tem DatabaseName e abrir a consulta
    conectaria o SQLite num caminho errado, criando um banco vazio. O
    database.db tem endereco proprio (https_db_<lang>) e dispensa a tabela. }
  if (DM.ADO.DatabaseName <> '') and FileExists(DM.ADO.DatabaseName) then
  try
    DM.qrARQUIVOS_SISTEMA.Close;
    DM.qrARQUIVOS_SISTEMA.Open;
  except
  end;

  temUrlDownload := DM.qrARQUIVOS_SISTEMA.Active and
    (DM.qrARQUIVOS_SISTEMA.FindField('URL_DOWNLOAD') <> nil);

  http_baixa();
end;

procedure TfAtualiza.FormClose(Sender: TObject; var aAction: TCloseAction);
begin
  tmrFecha.Enabled := False;
  FIniciado := False;
  Application.RemoveAsyncCalls(Self);
end;

procedure TfAtualiza.FormCreate(Sender: TObject);
var
  Result: Integer;
  SearchRec: TSearchRec;
begin
  { Callers (fmArquivosFalta/fmMenu/fmIniciando) leem arquivos_falha.Count
    apos o ShowModal — precisa existir mesmo se FormActivate sair cedo. }
  arquivos := TStringList.Create;
  arquivos_falha := TStringList.Create;

  if (DirectoryExists(fmMenu.fmIndex.dir_temp)) then
  begin
    Result := FindFirst(fmMenu.fmIndex.dir_temp + '*.*', faAnyFile, SearchRec);
    while Result = 0 do
    begin
      if (SearchRec.Name <> '.') and (SearchRec.Name <> '..') then
        DeleteFile(fmMenu.fmIndex.dir_temp + SearchRec.Name);
      Result := FindNext(SearchRec);
    end;
    FindClose(SearchRec);
  end
  else
    CreateDir(fmMenu.fmIndex.dir_temp);
end;

end.
