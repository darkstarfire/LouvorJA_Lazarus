unit fmAtualiza;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Forms, Dialogs, Graphics, ExtCtrls, ComCtrls,
  StdCtrls, IdHTTP, IdComponent;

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
    procedure httpWork(ASender: TObject; AWorkMode: TWorkMode;
      AWorkCount: Int64);
    procedure httpWorkBegin(ASender: TObject; AWorkMode: TWorkMode;
      AWorkCountMax: Int64);
    procedure btCancelarClick(Sender: TObject);
    procedure tmrFechaTimer(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
  private
    { Private declarations }
    temUrlDownload: Boolean;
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
  local, remoto: string;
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

      destino := ExtractFilePath(Application.ExeName) + arquivos[i];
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
  saida: TFileStream;
  workAnterior: TWorkEvent;
  workBeginAnterior: TWorkBeginEvent;
begin
  Result := False;

  workAnterior := DM.IdHTTP1.OnWork;
  workBeginAnterior := DM.IdHTTP1.OnWorkBegin;
  DM.IdHTTP1.OnWork := @httpWork;
  DM.IdHTTP1.OnWorkBegin := @httpWorkBegin;
  try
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

        saida := TFileStream.Create(destinoTemp, fmCreate);
        try
          DM.IdHTTP1.Get(url, saida);
          Result := saida.Size > 0;
        finally
          saida.Free;
        end;

        if Result then
          Exit;
      except
        on E: Exception do
          fmMenu.fmIndex.gravaLog('Falha ao baixar ' + url + ': ' + E.Message);
      end;
    end;
  finally
    DM.IdHTTP1.OnWork := workAnterior;
    DM.IdHTTP1.OnWorkBegin := workBeginAnterior;
  end;
end;

procedure TfAtualiza.httpWorkBegin(ASender: TObject; AWorkMode: TWorkMode;
  AWorkCountMax: Int64);
begin
  if (tmrFecha.Enabled) then
    Exit;

  pbProgresso.Position := 0;
  pbProgresso.Max := AWorkCountMax;
  if (pbProgresso.Max > 0) then
    pbProgresso.Style := pbstNormal
  else
    pbProgresso.Style := pbstMarquee;
end;

procedure TfAtualiza.httpWork(ASender: TObject; AWorkMode: TWorkMode;
  AWorkCount: Int64);
begin
  if (tmrFecha.Enabled) then
    Exit;

  if (pbProgresso.Max > 0) then
  begin
    pbProgresso.Position := AWorkCount;
    sProgresso.Caption := IntToStr(AWorkCount div 1024) + ' KB / ' +
      IntToStr(pbProgresso.Max div 1024) + ' KB';
  end
  else
    sProgresso.Caption := IntToStr(AWorkCount div 1024) + ' KB';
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
var
  LinkPag, txt: string;
begin
  { LOUVORJA_AUTOEXIT: nao bloqueia runs automatizados (mesmo harness do
    fmArquivosFalta). Producao nao seta a env. }
  if GetEnvironmentVariable('LOUVORJA_AUTOEXIT') = '1' then
  begin
    cancela := True;
    ModalResult := mrOk;
    Exit;
  end;

  cancela := False;
  erro := False;

  tmrFecha.Enabled := False;
  arquivos_falha.Clear;
  sStatus.Caption := '';

  fmMenu.fmIndex.gravaLog('Buscando parametros');

  sTitulo.Caption := 'Buscando informações...';
  pbProgresso.Style := pbstMarquee;

  fmMenu.fmIndex.gravaLog('URL: ' + fmMenu.fmIndex.url_params);

  DM.IdHTTP1.Request.CustomHeaders.Values['Api-Token'] :=
    fmMenu.fmIndex.api_token;
  try
    LinkPag := DM.IdHTTP1.Get(fmMenu.fmIndex.url_params);
  except
    EsperaComUI(2000);
    try
      LinkPag := DM.IdHTTP1.Get(fmMenu.fmIndex.url_params);
    except
      Application.MessageBox(PChar('Não foi possível se conectar!'),
        fmMenu.fmIndex.TITULO, mb_ok + MB_ICONERROR);
      tmrFecha.Enabled := True;
      erro := True;
      Exit;
    end;
  end;
  txt := LinkPag;
  txt := IfThen(trim(txt) = '', '=', txt);
  fmMenu.fmIndex.Param.Strings.Text := txt;
  fmMenu.fmIndex.Param.Strings.SaveToFile(fmMenu.fmIndex.dir_dados +
    'configweb.ja');

  sTitulo.Caption := 'Obtendo informações dos arquivos...';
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
