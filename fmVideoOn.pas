unit fmVideoOn;

{ Player de video online (YouTube) para Linux.

  No Delphi o video era tocado num WebView2 (Chromium/Edge), que nao existe
  no Linux. Aqui o video toca num processo mpv em tela cheia, no monitor
  escolhido em "Videos Online / Monitor". O mpv resolve o link do YouTube via
  yt-dlp. O programa controla o mpv pelo socket IPC (JSON, uma linha por
  comando): play/pause, busca no tempo e leitura de posicao/duracao/estado.

  Contrato publico mantido (usado pelo restante do programa): videoID,
  tempoAtual, duracao, estado, reproduz, pausa, buscaSegundos,
  consultaEstado, tocando, terminou. Novos: AbreVideo, Encerra, Ativo.

  Teste automatico: se LOUVORJA_VIDEO_URL estiver definida, ela substitui o
  link do YouTube (ex.: av://lavfi:testsrc=duration=60). }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls, LCLType,
  Process, Sockets, fpjson, jsonparser;

const
  //Estados do player (mesmos valores do Delphi, para compatibilidade)
  YT_ENCERRADO   = 0;
  YT_REPRODUZIDO = 1;
  YT_PAUSADO     = 2;
  YT_BUFFER      = 3;

  SO_RCVTIMEO_LINUX = 20;

type
  //Endereco de socket Unix (sockaddr_un) do Linux
  TSockAddrUn = packed record
    sun_family: Word;
    sun_path: array[0..107] of Char;
  end;

  TTimeValLinux = packed record
    tv_sec: Int64;
    tv_usec: Int64;
  end;

  TfVideoOn = class(TForm)
    pnlLoading: TPanel;
    lblLoading: TLabel;
    procedure FormActivate(Sender: TObject);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
  private
    FProc: TProcess;
    FSocket: LongInt;
    FSockPath: string;
    FBuf: string;
    FReqId: Integer;
    FTerminou: Boolean;
    function Conecta: Boolean;
    procedure Desconecta;
    function LeLinha(out linha: string): Boolean;
    function Envia(const cmd: string; out dado: TJSONData): Boolean;
    procedure EnviaSemResposta(const cmd: string);
    function ComandoMpv(const cmd: string): Boolean;
    function Consulta(const prop: string; out dado: TJSONData): Boolean;
    function ObtemNumero(const prop: string; out valor: Double): Boolean;
    function ObtemBool(const prop: string; out valor: Boolean): Boolean;
    procedure mostraErro(const msg: string);
  public
    videoID: string;
    id: string;

    //Estado do video, atualizado por consultaEstado (le o mpv)
    tempoAtual: Double;
    duracao: Double;
    estado: Integer;

    destructor Destroy; override;
    //Abre o video em tela cheia no monitor (indice 0-based) e comeca a tocar
    procedure AbreVideo(const aVideoID, aTitulo: string; indiceMonitor: Integer);
    //Encerra o mpv e libera o socket
    procedure Encerra;
    //True enquanto o mpv do video atual esta rodando
    function Ativo: Boolean;

    procedure reproduz;
    procedure pausa;
    procedure buscaSegundos(segundos: Double);
    procedure consultaEstado;
    function tocando: Boolean;
    function terminou: Boolean;
    //Teste automatico do player (LOUVORJA_OPEN=videoon): imprime cada etapa
    procedure AutoTeste(const aVideoID: string);
  end;

var
  fVideoOn: TfVideoOn;

implementation

{$R *.lfm}

uses
  fmMenu, fmIniciando;

function FormataSegundos(const v: Double): string;
var
  fs: TFormatSettings;
begin
  fs := DefaultFormatSettings;
  fs.DecimalSeparator := '.';
  Result := FormatFloat('0.###', v, fs);
end;

procedure TfVideoOn.FormCreate(Sender: TObject);
begin
  FProc := nil;
  FSocket := -1;
  FSockPath := '';
  FBuf := '';
  FReqId := 0;
  FTerminou := False;
  estado := -1;
  tempoAtual := 0;
  duracao := 0;
end;

destructor TfVideoOn.Destroy;
begin
  Encerra;
  inherited Destroy;
end;

procedure TfVideoOn.FormActivate(Sender: TObject);
begin
  { O video nao usa mais a janela do programa: ela fica oculta e so serve
    de controlador. }
end;

procedure TfVideoOn.FormClose(Sender: TObject; var aAction: TCloseAction);
begin
  Encerra;
end;

procedure TfVideoOn.FormResize(Sender: TObject);
begin
end;

procedure TfVideoOn.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmMenu.fmIndex.FormKeyUp(Sender, Key, Shift);
end;

procedure TfVideoOn.mostraErro(const msg: string);
begin
  Application.MessageBox(PChar(msg), fmMenu.fmIndex.TITULO, MB_OK or MB_ICONERROR);
end;

function TfVideoOn.Ativo: Boolean;
begin
  Result := (FProc <> nil) and FProc.Running;
end;

procedure TfVideoOn.AbreVideo(const aVideoID, aTitulo: string; indiceMonitor: Integer);
var
  url, tmpDir: string;
begin
  Encerra;

  videoID := aVideoID;
  id := aVideoID;
  Caption := aTitulo;
  tempoAtual := 0;
  duracao := 0;
  estado := -1;
  FTerminou := False;

  tmpDir := IncludeTrailingPathDelimiter(GetTempDir(False));
  FSockPath := tmpDir + 'lja-mpv-' + IntToStr(GetProcessID) + '.sock';
  DeleteFile(FSockPath);

  url := 'https://www.youtube.com/watch?v=' + aVideoID;
  if GetEnvironmentVariable('LOUVORJA_VIDEO_URL') <> '' then
    url := GetEnvironmentVariable('LOUVORJA_VIDEO_URL');

  FProc := TProcess.Create(nil);
  FProc.Executable := 'mpv';
  FProc.Parameters.Add('--fullscreen');
  FProc.Parameters.Add('--fs-screen=' + IntToStr(indiceMonitor));
  FProc.Parameters.Add('--force-window=yes');
  FProc.Parameters.Add('--osc=no');
  FProc.Parameters.Add('--ytdl-format=bestvideo[height<=1080]+bestaudio/best[height<=1080]');
  FProc.Parameters.Add('--no-input-default-bindings');
  FProc.Parameters.Add('--input-vo-keyboard=no');
  FProc.Parameters.Add('--no-terminal');
  FProc.Parameters.Add('--log-file=' + tmpDir + 'lja-mpv.log');
  FProc.Parameters.Add('--title=' + aTitulo);
  FProc.Parameters.Add('--input-ipc-server=' + FSockPath);
  FProc.Parameters.Add(url);
  try
    FProc.Execute;
  except
    on E: Exception do
    begin
      FreeAndNil(FProc);
      mostraErro('Não foi possível abrir o player de vídeo (mpv): ' + E.Message);
      estado := YT_ENCERRADO;
      FTerminou := True;
    end;
  end;
end;

procedure TfVideoOn.Encerra;
var
  i: Integer;
begin
  if FProc <> nil then
  begin
    if FProc.Running then
    begin
      if Conecta then
        EnviaSemResposta('["quit"]');
      for i := 1 to 20 do
      begin
        if not FProc.Running then Break;
        Sleep(50);
      end;
      //Processo filho deste programa: se ainda nao saiu, encerra
      if FProc.Running then
        FProc.Terminate(0);
    end;
    FreeAndNil(FProc);
  end;

  Desconecta;
  if FSockPath <> '' then
    DeleteFile(FSockPath);
  FTerminou := True;
  estado := YT_ENCERRADO;
end;

function TfVideoOn.Conecta: Boolean;
var
  addr: TSockAddrUn;
  tv: TTimeValLinux;
  s: LongInt;
begin
  if FSocket >= 0 then
  begin
    Result := True;
    Exit;
  end;
  Result := False;
  if (FSockPath = '') or (not FileExists(FSockPath)) then Exit;

  s := fpSocket(AF_UNIX, SOCK_STREAM, 0);
  if s < 0 then Exit;

  FillChar(addr, SizeOf(addr), 0);
  addr.sun_family := AF_UNIX;
  StrPLCopy(addr.sun_path, FSockPath, SizeOf(addr.sun_path) - 1);

  if fpConnect(s, PSockAddr(@addr), SizeOf(addr)) <> 0 then
  begin
    CloseSocket(s);
    Exit;
  end;

  //Leitura com limite de 300 ms: o mpv responde em milissegundos
  tv.tv_sec := 0;
  tv.tv_usec := 300000;
  fpSetSockOpt(s, SOL_SOCKET, SO_RCVTIMEO_LINUX, @tv, SizeOf(tv));

  FSocket := s;
  FBuf := '';
  Result := True;
end;

procedure TfVideoOn.Desconecta;
begin
  if FSocket >= 0 then
    CloseSocket(FSocket);
  FSocket := -1;
  FBuf := '';
end;

function TfVideoOn.LeLinha(out linha: string): Boolean;
var
  p, n: Integer;
  chunk: array[0..4095] of Char;
begin
  Result := False;
  linha := '';
  repeat
    p := Pos(#10, FBuf);
    if p > 0 then
    begin
      linha := Copy(FBuf, 1, p - 1);
      Delete(FBuf, 1, p);
      Result := True;
      Exit;
    end;
    n := fpRecv(FSocket, @chunk[0], SizeOf(chunk), 0);
    if n <= 0 then
    begin
      Desconecta;
      Exit;
    end;
    SetString(linha, chunk, n);
    FBuf := FBuf + linha;
  until False;
end;

function TfVideoOn.Envia(const cmd: string; out dado: TJSONData): Boolean;
var
  req, linha: string;
  obj: TJSONData;
  i, enviados, total: Integer;
begin
  dado := nil;
  Result := False;
  if not Conecta then Exit;

  Inc(FReqId);
  req := '{"command":' + cmd + ',"request_id":' + IntToStr(FReqId) + '}' + #10;
  total := Length(req);
  enviados := 0;
  while enviados < total do
  begin
    i := fpSend(FSocket, @req[enviados + 1], total - enviados, 0);
    if i <= 0 then
    begin
      Desconecta;
      Exit;
    end;
    Inc(enviados, i);
  end;

  //Eventos (linhas sem request_id) podem vir antes da resposta: descarta
  for i := 1 to 100 do
  begin
    if not LeLinha(linha) then Exit;
    try
      obj := GetJSON(linha);
    except
      obj := nil;
    end;
    if obj = nil then Continue;
    try
      if (obj is TJSONObject) and
         (TJSONObject(obj).Get('request_id', -1) = FReqId) then
      begin
        Result := TJSONObject(obj).Get('error', '') = 'success';
        if Result then
        begin
          dado := TJSONObject(obj).Find('data');
          if dado <> nil then
            dado := dado.Clone;
        end;
        Exit;
      end;
    finally
      obj.Free;
    end;
  end;
end;

procedure TfVideoOn.EnviaSemResposta(const cmd: string);
var
  req: string;
  n: Integer;
begin
  if FSocket < 0 then Exit;
  Inc(FReqId);
  req := '{"command":' + cmd + ',"request_id":' + IntToStr(FReqId) + '}' + #10;
  n := fpSend(FSocket, @req[1], Length(req), 0);
  if n <= 0 then Desconecta;
end;

function TfVideoOn.ComandoMpv(const cmd: string): Boolean;
var
  dado: TJSONData;
begin
  Result := Envia(cmd, dado);
  if dado <> nil then
    dado.Free;
end;

function TfVideoOn.Consulta(const prop: string; out dado: TJSONData): Boolean;
begin
  Result := Envia('["get_property","' + prop + '"]', dado);
  if Result and ((dado = nil) or dado.IsNull) then
  begin
    if dado <> nil then dado.Free;
    dado := nil;
    Result := False;
  end;
end;

function TfVideoOn.ObtemNumero(const prop: string; out valor: Double): Boolean;
var
  dado: TJSONData;
begin
  Result := Consulta(prop, dado);
  if Result then
  begin
    valor := dado.AsFloat;
    dado.Free;
  end;
end;

function TfVideoOn.ObtemBool(const prop: string; out valor: Boolean): Boolean;
var
  dado: TJSONData;
begin
  Result := Consulta(prop, dado);
  if Result then
  begin
    valor := dado.AsBoolean;
    dado.Free;
  end;
end;

procedure TfVideoOn.reproduz;
begin
  ComandoMpv('["set_property","pause",false]');
  estado := YT_REPRODUZIDO;
end;

procedure TfVideoOn.pausa;
begin
  ComandoMpv('["set_property","pause",true]');
  estado := YT_PAUSADO;
end;

procedure TfVideoOn.buscaSegundos(segundos: Double);
begin
  if segundos < 0 then
    segundos := 0;
  ComandoMpv('["seek",' + FormataSegundos(segundos) + ',"absolute"]');
  tempoAtual := segundos;
end;

procedure TfVideoOn.consultaEstado;
var
  t, dur: Double;
  pausado, cache, fim: Boolean;
begin
  if FTerminou then Exit;

  if not Ativo then
  begin
    estado := YT_ENCERRADO;
    FTerminou := True;
    Exit;
  end;

  //Ainda abrindo o mpv: o socket ainda nao existe
  if not Conecta then Exit;

  if ObtemNumero('time-pos', t) then tempoAtual := t;
  if ObtemNumero('duration', dur) then duracao := dur;

  if ObtemBool('eof-reached', fim) and fim then
  begin
    estado := YT_ENCERRADO;
    FTerminou := True;
    Exit;
  end;

  if ObtemBool('pause', pausado) and pausado then
    estado := YT_PAUSADO
  else if ObtemBool('paused-for-cache', cache) and cache then
    estado := YT_BUFFER
  else
    estado := YT_REPRODUZIDO;
end;

function TfVideoOn.tocando: Boolean;
begin
  Result := (estado = YT_REPRODUZIDO) or (estado = YT_BUFFER);
end;

function TfVideoOn.terminou: Boolean;
begin
  Result := FTerminou or (estado = YT_ENCERRADO);
end;


{ Teste automatico do player (diagnostico, LOUVORJA_OPEN=videoon). Abre o
  video, pausa, reproduz, busca no tempo e encerra, imprimindo cada etapa. }
procedure TfVideoOn.AutoTeste(const aVideoID: string);

  procedure Espera(ms: Integer);
  var
    fim: TDateTime;
  begin
    fim := Now + ms / MSecsPerDay;
    while Now < fim do
    begin
      Application.ProcessMessages;
      Sleep(20);
    end;
  end;

var
  t1, t2: Double;
  ok: Boolean;
  k: Integer;
begin
  AbreVideo(aVideoID, 'Teste', 0);
  WriteLn('TESTE 0 abre: ativo=', Ativo);

  ok := False;
  for k := 1 to 150 do
  begin
    Espera(100);
    consultaEstado;
    if (estado >= 0) and (duracao > 0) then
    begin
      ok := True;
      Break;
    end;
  end;
  WriteLn('TESTE 1 inicio: ok=', ok, ' estado=', estado, ' duracao=', FormatFloat('0.00', duracao));

  pausa;
  Espera(1000);
  consultaEstado;
  t1 := tempoAtual;
  WriteLn('TESTE 2 pausa: estado=', estado, ' tempo=', FormatFloat('0.00', t1), ' tocando=', tocando);

  Espera(1000);
  consultaEstado;
  t2 := tempoAtual;
  WriteLn('TESTE 3 parado: tempo=', FormatFloat('0.00', t2), ' parou=', Abs(t2 - t1) < 0.05);

  reproduz;
  for k := 1 to 200 do
  begin
    Espera(100);
    consultaEstado;
    if tempoAtual > 0.5 then Break;
  end;
  Espera(1500);
  consultaEstado;
  WriteLn('TESTE 4 reproduz: estado=', estado, ' tempo=', FormatFloat('0.00', tempoAtual),
    ' avancou=', tempoAtual > t2 + 0.5, ' tocando=', tocando);

  buscaSegundos(30);
  Espera(1500);
  consultaEstado;
  WriteLn('TESTE 5 seek30: tempo=', FormatFloat('0.00', tempoAtual),
    ' ok=', (tempoAtual >= 30) and (tempoAtual < 33));

  Encerra;
  WriteLn('TESTE 6 encerra: ativo=', Ativo, ' estado=', estado, ' terminou=', terminou);
end;
end.
