unit fmVideoOn;

{ Player de video online (YouTube) para Linux.

  No Delphi o video era tocado num WebView2 (Chromium/Edge), que nao existe
  no Linux. Aqui o video toca num processo mpv em tela cheia, no monitor
  escolhido em "Videos Online / Monitor". O mpv resolve o link do YouTube via
  yt-dlp.

  Controle do mpv (socket IPC, JSON, uma linha por mensagem):
  - Uma thread dedicada (TLeitorMpv) conecta no socket, assina as
    propriedades time-pos, duration, pause, paused-for-cache e eof-reached
    (observe_property), recebe o evento end-file e as mensagens de log de
    erro (request_log_messages). Ela guarda tudo num estado protegido por
    secao critica e nunca chama a interface (sem Synchronize: nao ha como
    travar o encerramento esperando a thread principal).
  - A interface so le uma copia desse estado (consultaEstado nao espera o
    mpv) e manda comandos sem esperar resposta (play/pause/busca).

  Antes de abrir, VerificaAmbiente confere mpv e yt-dlp (uma vez por sessao).
  Se o video falhar (sem internet, video indisponivel, yt-dlp ausente ou
  desatualizado), a falha e classificada pelo end-file, pelas mensagens de
  erro e pelo log do mpv da sessao, e o usuario recebe uma mensagem em
  portugues com a opcao de abrir o video no navegador.

  Contrato publico mantido (usado pelo restante do programa): videoID,
  tempoAtual, duracao, estado, reproduz, pausa, buscaSegundos,
  consultaEstado, tocando, terminou. Tambem: AbreVideo, Encerra, Ativo.

  Teste automatico: se LOUVORJA_VIDEO_URL estiver definida, ela substitui o
  link do YouTube (ex.: av://lavfi:testsrc=duration=60). }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls, LCLType,
  Dialogs, LCLIntf, Clipbrd, Process, Sockets, BaseUnix, SyncObjs, fpjson, jsonparser;

const
  //Estados do player (mesmos valores do Delphi, para compatibilidade)
  YT_ENCERRADO   = 0;
  YT_REPRODUZIDO = 1;
  YT_PAUSADO     = 2;
  YT_BUFFER      = 3;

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

  //Copia do estado do mpv, preenchida pela thread leitora
  TEstadoMpv = record
    Conectou: Boolean;     //chegou a conectar no socket
    TemTempo: Boolean;     //recebeu alguma posicao (o video chegou a tocar)
    Tempo: Double;
    Duracao: Double;
    Pausado: Boolean;
    Cache: Boolean;        //parado esperando dados da rede
    Eof: Boolean;
    FimMotivo: string;     //reason do end-file: eof, stop, quit, error...
    FimErro: string;       //file_error do end-file
    Erros: string;         //mensagens de log de erro/aviso relevantes
  end;

  { Thread leitora do socket IPC do mpv }
  TLeitorMpv = class(TThread)
  private
    FSockPath: string;
    FSock: LongInt;
    FLockSock: TCriticalSection;
    FLockEstado: TCriticalSection;
    FEstado: TEstadoMpv;
    FBuf: string;
    function Conecta: Boolean;
    procedure EnviaBruto(const s: string);
    procedure TrataLinha(const linha: string);
  protected
    procedure Execute; override;
  public
    constructor Create(const aSockPath: string);
    destructor Destroy; override;
    //Envia um comando (array JSON) sem esperar resposta
    procedure Comando(const cmd: string);
    function Estado: TEstadoMpv;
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
    FLeitor: TLeitorMpv;
    FSockPath: string;
    FLogPath: string;
    FConfPath: string;
    FTerminou: Boolean;
    FEncerrando: Boolean;
    FMsgFalha: string;
    FUrlNavegador: string;
    procedure FinalizaComFalha(const texto: string);
    procedure NotificaFalha(Data: PtrInt);
    function ErrosDoLog: string;
  public
    videoID: string;
    id: string;

    //Estado do video, atualizado por consultaEstado (copia do estado do mpv)
    tempoAtual: Double;
    duracao: Double;
    estado: Integer;

    destructor Destroy; override;
    //Abre o video em tela cheia no monitor (indice 0-based) e comeca a
    //tocar. False quando o ambiente nao permite (o usuario ja foi avisado).
    function AbreVideo(const aVideoID, aTitulo: string; indiceMonitor: Integer): Boolean;
    //Encerra o mpv, a thread leitora e o socket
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

const
  SO_RCVTIMEO_LINUX = 20;
  MSG_NOSIGNAL_LINUX = $4000;  //sem SIGPIPE se o mpv ja tiver saido
  //Limite das mensagens de erro guardadas (so as ultimas interessam)
  MAX_ERROS = 4000;

var
  //Verificacao de ambiente: feita uma vez por sessao, quando da certo
  FAmbienteOk: Boolean = False;
  FVersaoYtDlp: string = '';
  //Caminho completo dos programas (achados no PATH ou nas pastas padrao)
  FCaminhoMpv: string = '';
  FCaminhoYtDlp: string = '';

{ Procura um programa no PATH e, se nao achar, nas pastas padrao de
  programas: o PATH do LouvorJA pode vir reduzido (atalho, lancador,
  ambiente de teste) e o programa existir assim mesmo. }
function ProcuraPrograma(const nome: string): string;
const
  PASTAS: array[0..6] of string = ('/usr/local/bin', '/usr/bin', '/bin',
    '/snap/bin', '/var/lib/flatpak/exports/bin', '/usr/games', '/opt/bin');
var
  i: Integer;
  home: string;
begin
  Result := ExeSearch(nome, GetEnvironmentVariable('PATH'));
  if Result <> '' then Exit;
  home := GetEnvironmentVariable('HOME');
  if (home <> '') and FileExists(home + '/.local/bin/' + nome) then
    Exit(home + '/.local/bin/' + nome);
  for i := 0 to High(PASTAS) do
    if FileExists(PASTAS[i] + '/' + nome) then
      Exit(PASTAS[i] + '/' + nome);
  Result := '';
end;

{ Abre a URL no navegador padrao. O OpenURL do LCL depende de achar o
  xdg-open (ou o navegador) no PATH; se falhar, tenta os abridores comuns
  pelo caminho completo. Se nada abrir, copia o link e avisa. }
procedure AbreNoNavegador(const url: string);
const
  ABRIDORES: array[0..5] of string = ('xdg-open', 'gio', 'kde-open5',
    'kde-open', 'gnome-open', 'x-www-browser');
var
  i: Integer;
  prog: string;
  p: TProcess;
begin
  if OpenURL(url) then Exit;
  for i := 0 to High(ABRIDORES) do
  begin
    prog := ProcuraPrograma(ABRIDORES[i]);
    if prog = '' then Continue;
    p := TProcess.Create(nil);
    try
      p.Executable := prog;
      if ABRIDORES[i] = 'gio' then
        p.Parameters.Add('open');
      p.Parameters.Add(url);
      try
        p.Execute;  //sem esperar: o navegador segue aberto
        Exit;
      except
        //tenta o proximo
      end;
    finally
      p.Free;
    end;
  end;
  Clipboard.AsText := url;
  MessageDlg(fmMenu.fmIndex.TITULO,
    'Não foi possível abrir o navegador automaticamente.' + LineEnding +
    'O link do vídeo foi copiado; cole-o no navegador:' + LineEnding + LineEnding + url,
    mtWarning, [mbOK], 0);
end;

function FormataSegundos(const v: Double): string;
var
  fs: TFormatSettings;
begin
  fs := DefaultFormatSettings;
  fs.DecimalSeparator := '.';
  Result := FormatFloat('0.###', v, fs);
end;

function UrlDoVideo(const aVideoID: string): string;
begin
  Result := 'https://www.youtube.com/watch?v=' + aVideoID;
end;

{ Pergunta se abre o video no navegador; usado em todas as falhas }
procedure OfereceNavegador(const msg, url: string);
begin
  if QuestionDlg(fmMenu.fmIndex.TITULO,
       msg + LineEnding + LineEnding + 'Deseja abrir o vídeo no navegador?',
       mtError, [mrYes, 'Abrir no navegador', mrNo, 'Fechar', 'isdefault'], 0) = mrYes then
    AbreNoNavegador(url);
end;

{ Confere mpv e yt-dlp. Roda "yt-dlp --version" (com limite de tempo) para
  saber se ele funciona, nao so se existe. Fica em cache quando da certo. }
function VerificaAmbiente(out msg: string): Boolean;
var
  mpv, ytdlp, saida: string;
  p: TProcess;
  inicio: QWord;
  buf: array[0..255] of Char;
  n, i: Integer;
  pedaco: string;
  linhas: TStringList;
begin
  msg := '';
  if FAmbienteOk then
    Exit(True);
  Result := False;

  mpv := ProcuraPrograma('mpv');
  if mpv = '' then
  begin
    msg := 'O player de vídeo (mpv) não está instalado.' + LineEnding +
           'Os Vídeos On-line usam o mpv para reproduzir os vídeos. Instale os ' +
           'pacotes "mpv" e "yt-dlp" pelo gerenciador de pacotes da sua distribuição.';
    Exit;
  end;

  ytdlp := ProcuraPrograma('yt-dlp');
  if ytdlp = '' then
  begin
    msg := 'O yt-dlp não está instalado.' + LineEnding +
           'Ele é usado para obter os vídeos do YouTube. Instale o pacote ' +
           '"yt-dlp" pelo gerenciador de pacotes da sua distribuição.';
    Exit;
  end;

  saida := '';
  p := TProcess.Create(nil);
  try
    p.Executable := ytdlp;
    p.Parameters.Add('--version');
    p.Options := [poUsePipes, poStderrToOutPut];
    Screen.Cursor := crHourGlass;
    try
      try
        p.Execute;
        inicio := GetTickCount64;
        while p.Running and (GetTickCount64 - inicio < 8000) do
          Sleep(50);
        if p.Running then
          p.Terminate(1)
        else
          while p.Output.NumBytesAvailable > 0 do
          begin
            n := p.Output.Read(buf[0], SizeOf(buf));
            if n <= 0 then Break;
            SetString(pedaco, buf, n);
            saida := saida + pedaco;
          end;
      except
        on E: Exception do
          saida := '';
      end;
    finally
      Screen.Cursor := crDefault;
    end;

    saida := Trim(saida);
    //Avisos podem vir antes: a versao e a ultima linha
    if saida <> '' then
    begin
      linhas := TStringList.Create;
      try
        linhas.Text := saida;
        for i := linhas.Count - 1 downto 0 do
          if Trim(linhas[i]) <> '' then
          begin
            pedaco := Trim(linhas[i]);
            Break;
          end;
      finally
        linhas.Free;
      end;
    end
    else
      pedaco := '';
    if (p.Running) or (p.ExitCode <> 0) or (pedaco = '') then
    begin
      msg := 'O yt-dlp está instalado, mas não está funcionando.' + LineEnding +
             'Ele é usado para obter os vídeos do YouTube. Reinstale ou atualize ' +
             'o yt-dlp.';
      if saida <> '' then
        msg := msg + LineEnding + LineEnding + 'Detalhe: ' + Copy(saida, 1, 300);
      Exit;
    end;
  finally
    p.Free;
  end;

  FVersaoYtDlp := pedaco;
  FCaminhoMpv := mpv;
  FCaminhoYtDlp := ytdlp;
  FAmbienteOk := True;
  Result := True;
end;

{ Transforma as mensagens de erro do mpv/yt-dlp num texto para o usuario }
function ClassificaFalha(const detalhes: string): string;
var
  t, primeira: string;
  i: Integer;
  sl: TStringList;

  function Tem(const s: string): Boolean;
  begin
    Result := Pos(s, t) > 0;
  end;

begin
  t := LowerCase(detalhes);

  if Tem('not found or not enough permissions') or Tem('youtube-dl failed: not found') then
    Result := 'O yt-dlp, usado para obter os vídeos do YouTube, não foi encontrado.' +
              LineEnding + 'Instale o pacote "yt-dlp" pelo gerenciador de pacotes da sua distribuição.'
  else if Tem('video unavailable') or Tem('private video') or Tem('has been removed') or
          Tem('this video is not available') or Tem('video is unavailable') or
          Tem('members-only') or Tem('confirm your age') or Tem('account associated') or
          Tem('copyright') or Tem('not available in your country') then
    Result := 'Este vídeo não está disponível no YouTube (foi removido, é privado ' +
              'ou tem restrição de acesso).'
  else if Tem('temporary failure in name resolution') or Tem('name or service not known') or
          Tem('failed to resolve') or Tem('network is unreachable') or
          Tem('connection refused') or Tem('timed out') or Tem('connection reset') or
          Tem('no route to host') or Tem('getaddrinfo') or Tem('unable to download webpage') then
    Result := 'Não foi possível carregar o vídeo: a conexão com a internet falhou ' +
              'ou está muito lenta. Verifique a conexão e tente de novo.'
  else if Tem('sign in to confirm') or Tem('unable to extract') or Tem('nsig') or
          Tem('requested format is not available') or Tem('http error 403') or
          Tem('youtube-dl failed') or Tem('ytdl_hook') or Tem('please report this issue') then
  begin
    Result := 'O yt-dlp não conseguiu obter este vídeo do YouTube. Isso costuma ' +
              'acontecer quando o yt-dlp está desatualizado: o YouTube muda com ' +
              'frequência. Atualize o yt-dlp e tente de novo.';
    if FVersaoYtDlp <> '' then
      Result := Result + LineEnding + 'Versão instalada: ' + FVersaoYtDlp + '.';
  end
  else
  begin
    Result := 'O vídeo não pôde ser reproduzido.';
    //Primeira linha de erro, como detalhe
    primeira := '';
    sl := TStringList.Create;
    try
      sl.Text := detalhes;
      for i := 0 to sl.Count - 1 do
        if Trim(sl[i]) <> '' then
        begin
          primeira := Trim(sl[i]);
          Break;
        end;
    finally
      sl.Free;
    end;
    if primeira <> '' then
      Result := Result + LineEnding + LineEnding + 'Detalhe: ' + Copy(primeira, 1, 300);
  end;
end;

{ TLeitorMpv }

constructor TLeitorMpv.Create(const aSockPath: string);
begin
  FSockPath := aSockPath;
  FSock := -1;
  FBuf := '';
  FLockSock := TCriticalSection.Create;
  FLockEstado := TCriticalSection.Create;
  FillChar(FEstado, SizeOf(FEstado), 0);
  FreeOnTerminate := False;
  inherited Create(False);
end;

destructor TLeitorMpv.Destroy;
begin
  //A thread ja terminou (WaitFor no Encerra); o socket ja foi fechado nela
  FLockSock.Free;
  FLockEstado.Free;
  Finalize(FEstado);
  inherited Destroy;
end;

function TLeitorMpv.Conecta: Boolean;
var
  addr: TSockAddrUn;
  tv: TTimeValLinux;
  s: LongInt;
begin
  Result := False;
  if not FileExists(FSockPath) then Exit;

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

  //Leitura com limite de 200 ms: a thread confere Terminated a cada volta
  tv.tv_sec := 0;
  tv.tv_usec := 200000;
  fpSetSockOpt(s, SOL_SOCKET, SO_RCVTIMEO_LINUX, @tv, SizeOf(tv));

  FLockSock.Enter;
  try
    FSock := s;
  finally
    FLockSock.Leave;
  end;
  Result := True;
end;

procedure TLeitorMpv.EnviaBruto(const s: string);
var
  enviados, n: Integer;
begin
  if s = '' then Exit;
  FLockSock.Enter;
  try
    if FSock < 0 then Exit;
    enviados := 0;
    while enviados < Length(s) do
    begin
      n := fpSend(FSock, @s[enviados + 1], Length(s) - enviados, MSG_NOSIGNAL_LINUX);
      if n <= 0 then Break;
      Inc(enviados, n);
    end;
  finally
    FLockSock.Leave;
  end;
end;

procedure TLeitorMpv.Comando(const cmd: string);
begin
  EnviaBruto('{"command":' + cmd + '}' + #10);
end;

function TLeitorMpv.Estado: TEstadoMpv;
begin
  FLockEstado.Enter;
  try
    Result := FEstado;
    //strings independentes da copia da thread
    UniqueString(Result.FimMotivo);
    UniqueString(Result.FimErro);
    UniqueString(Result.Erros);
  finally
    FLockEstado.Leave;
  end;
end;

procedure TLeitorMpv.TrataLinha(const linha: string);
var
  dado: TJSONData;
  obj: TJSONObject;
  ev, nome, nivel, prefixo, texto: string;
  v: TJSONData;
begin
  try
    dado := GetJSON(linha);
  except
    Exit;
  end;
  try
    if not (dado is TJSONObject) then Exit;
    obj := TJSONObject(dado);
    ev := obj.Get('event', '');
    if ev = '' then Exit;  //resposta de comando: nao interessa

    FLockEstado.Enter;
    try
      if ev = 'property-change' then
      begin
        nome := obj.Get('name', '');
        v := obj.Find('data');
        if (v = nil) or (v.JSONType = jtNull) then Exit;
        if (nome = 'time-pos') and (v.JSONType = jtNumber) then
        begin
          FEstado.Tempo := v.AsFloat;
          FEstado.TemTempo := True;
        end
        else if (nome = 'duration') and (v.JSONType = jtNumber) then
          FEstado.Duracao := v.AsFloat
        else if (nome = 'pause') and (v.JSONType = jtBoolean) then
          FEstado.Pausado := v.AsBoolean
        else if (nome = 'paused-for-cache') and (v.JSONType = jtBoolean) then
          FEstado.Cache := v.AsBoolean
        else if (nome = 'eof-reached') and (v.JSONType = jtBoolean) then
          FEstado.Eof := v.AsBoolean;
      end
      else if ev = 'end-file' then
      begin
        FEstado.FimMotivo := obj.Get('reason', '');
        FEstado.FimErro := obj.Get('file_error', '');
      end
      else if ev = 'log-message' then
      begin
        nivel := obj.Get('level', '');
        prefixo := obj.Get('prefix', '');
        texto := Trim(obj.Get('text', ''));
        if (texto <> '') and
           ((nivel = 'error') or (nivel = 'fatal') or
            ((nivel = 'warn') and (prefixo = 'ytdl_hook'))) then
        begin
          FEstado.Erros := FEstado.Erros + '[' + prefixo + '] ' + texto + LineEnding;
          if Length(FEstado.Erros) > MAX_ERROS then
            FEstado.Erros := Copy(FEstado.Erros, Length(FEstado.Erros) - MAX_ERROS + 1, MAX_ERROS);
        end;
      end;
    finally
      FLockEstado.Leave;
    end;
  finally
    dado.Free;
  end;
end;

procedure TLeitorMpv.Execute;
var
  chunk: array[0..4095] of Char;
  n, p, e: Integer;
  pedaco, linha: string;
begin
  try
    //O mpv cria o socket logo depois de abrir; tenta ate conseguir ou ate
    //pedirem para parar (o processo pode ter saido antes)
    while not Terminated do
    begin
      if Conecta then Break;
      Sleep(100);
    end;
    if Terminated then Exit;

    FLockEstado.Enter;
    try
      FEstado.Conectou := True;
    finally
      FLockEstado.Leave;
    end;

    EnviaBruto(
      '{"command":["observe_property",1,"time-pos"]}' + #10 +
      '{"command":["observe_property",2,"duration"]}' + #10 +
      '{"command":["observe_property",3,"pause"]}' + #10 +
      '{"command":["observe_property",4,"paused-for-cache"]}' + #10 +
      '{"command":["observe_property",5,"eof-reached"]}' + #10 +
      '{"command":["request_log_messages","warn"]}' + #10);

    while not Terminated do
    begin
      n := fpRecv(FSock, @chunk[0], SizeOf(chunk), 0);
      if n > 0 then
      begin
        SetString(pedaco, chunk, n);
        FBuf := FBuf + pedaco;
        p := Pos(#10, FBuf);
        while p > 0 do
        begin
          linha := Copy(FBuf, 1, p - 1);
          Delete(FBuf, 1, p);
          if linha <> '' then
            TrataLinha(linha);
          p := Pos(#10, FBuf);
        end;
      end
      else if n = 0 then
        Break  //o mpv fechou o socket (saiu)
      else
      begin
        e := SocketError;
        //tempo de espera esgotado (ou interrompido): so confere Terminated
        if (e <> ESysEAGAIN) and (e <> ESysEINTR) then
          Break;
      end;
    end;
  finally
    FLockSock.Enter;
    try
      if FSock >= 0 then
        CloseSocket(FSock);
      FSock := -1;
    finally
      FLockSock.Leave;
    end;
  end;
end;

{ TfVideoOn }

procedure TfVideoOn.FormCreate(Sender: TObject);
begin
  FProc := nil;
  FLeitor := nil;
  FSockPath := '';
  FLogPath := '';
  FTerminou := False;
  FEncerrando := False;
  estado := -1;
  tempoAtual := 0;
  duracao := 0;
end;

destructor TfVideoOn.Destroy;
begin
  Application.RemoveAsyncCalls(Self);
  Encerra;
  //Log e atalhos da sessao: so servem enquanto o programa roda
  if FLogPath <> '' then
    DeleteFile(FLogPath);
  if FConfPath <> '' then
    DeleteFile(FConfPath);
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

function TfVideoOn.Ativo: Boolean;
begin
  Result := (FProc <> nil) and FProc.Running;
end;

function TfVideoOn.AbreVideo(const aVideoID, aTitulo: string; indiceMonitor: Integer): Boolean;
var
  url, tmpDir, msg: string;
begin
  Result := False;
  Encerra;
  Application.RemoveAsyncCalls(Self);

  videoID := aVideoID;
  id := aVideoID;
  Caption := aTitulo;
  tempoAtual := 0;
  duracao := 0;
  estado := -1;
  FTerminou := False;
  FEncerrando := False;
  FMsgFalha := '';
  FUrlNavegador := UrlDoVideo(aVideoID);

  if not VerificaAmbiente(msg) then
  begin
    estado := YT_ENCERRADO;
    FTerminou := True;
    OfereceNavegador(msg, FUrlNavegador);
    Exit;
  end;

  //Socket e log por processo do LouvorJA (nao colide com outra sessao)
  tmpDir := IncludeTrailingPathDelimiter(GetTempDir(False));
  FSockPath := tmpDir + 'lja-mpv-' + IntToStr(GetProcessID) + '.sock';
  FLogPath := tmpDir + 'lja-mpv-' + IntToStr(GetProcessID) + '.log';
  FConfPath := tmpDir + 'lja-mpv-' + IntToStr(GetProcessID) + '.conf';
  DeleteFile(FSockPath);
  DeleteFile(FLogPath);

  { Teclas na janela do mpv: os atalhos padrao do mpv ficam desligados
    (--no-input-default-bindings) e so vale este arquivo da sessao. ESC
    encerra o video, como o ESC no LouvorJA; o programa ve o mpv sair
    (end-file "quit") e fecha o painel do player. }
  with TStringList.Create do
  try
    Add('ESC quit');
    try
      SaveToFile(FConfPath);
    except
      FConfPath := '';
    end;
  finally
    Free;
  end;

  url := FUrlNavegador;
  if GetEnvironmentVariable('LOUVORJA_VIDEO_URL') <> '' then
    url := GetEnvironmentVariable('LOUVORJA_VIDEO_URL');

  FProc := TProcess.Create(nil);
  FProc.Executable := FCaminhoMpv;
  FProc.Parameters.Add('--fullscreen');
  FProc.Parameters.Add('--fs-screen=' + IntToStr(indiceMonitor));
  FProc.Parameters.Add('--force-window=yes');
  FProc.Parameters.Add('--osc=no');
  FProc.Parameters.Add('--ytdl-format=bestvideo[height<=1080]+bestaudio/best[height<=1080]/best');
  FProc.Parameters.Add('--no-input-default-bindings');
  if FConfPath <> '' then
    FProc.Parameters.Add('--input-conf=' + FConfPath);
  //yt-dlp pelo caminho completo: funciona mesmo fora do PATH do mpv
  FProc.Parameters.Add('--script-opts=ytdl_hook-ytdl_path=' + FCaminhoYtDlp);
  FProc.Parameters.Add('--no-terminal');
  FProc.Parameters.Add('--log-file=' + FLogPath);
  FProc.Parameters.Add('--title=' + aTitulo);
  FProc.Parameters.Add('--input-ipc-server=' + FSockPath);
  FProc.Parameters.Add(url);
  try
    FProc.Execute;
  except
    on E: Exception do
    begin
      FreeAndNil(FProc);
      estado := YT_ENCERRADO;
      FTerminou := True;
      OfereceNavegador('Não foi possível abrir o player de vídeo (mpv).' +
        LineEnding + LineEnding + 'Detalhe: ' + E.Message, FUrlNavegador);
      Exit;
    end;
  end;

  FLeitor := TLeitorMpv.Create(FSockPath);
  Result := True;
end;

procedure TfVideoOn.Encerra;
var
  i: Integer;
begin
  FEncerrando := True;
  if FProc <> nil then
  begin
    if FProc.Running then
    begin
      if FLeitor <> nil then
        FLeitor.Comando('["quit"]');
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

  //A thread leitora sai em ate ~200 ms (limite de leitura do socket) e
  //nunca espera a thread principal: WaitFor nao trava
  if FLeitor <> nil then
  begin
    FLeitor.Terminate;
    FLeitor.WaitFor;
    FreeAndNil(FLeitor);
  end;

  if FSockPath <> '' then
    DeleteFile(FSockPath);
  FTerminou := True;
  estado := YT_ENCERRADO;
end;

function TfVideoOn.ErrosDoLog: string;
const
  MAX_LOG = 256 * 1024;
var
  fs: TFileStream;
  sl: TStringList;
  conteudo, l: string;
  i: Integer;
begin
  Result := '';
  if (FLogPath = '') or not FileExists(FLogPath) then Exit;
  conteudo := '';
  try
    fs := TFileStream.Create(FLogPath, fmOpenRead or fmShareDenyNone);
    try
      //So o fim do log: e onde ficam os erros da abertura que falhou
      if fs.Size > MAX_LOG then
        fs.Position := fs.Size - MAX_LOG;
      SetLength(conteudo, fs.Size - fs.Position);
      if Length(conteudo) > 0 then
        fs.ReadBuffer(conteudo[1], Length(conteudo));
    finally
      fs.Free;
    end;
  except
    Exit;
  end;

  sl := TStringList.Create;
  try
    sl.Text := conteudo;
    //Linhas do log: "[   1.234][e][ytdl_hook] texto" (e=erro, f=fatal, w=aviso)
    for i := 0 to sl.Count - 1 do
    begin
      l := sl[i];
      if (Pos('][e][', l) > 0) or (Pos('][f][', l) > 0) or
         ((Pos('][w][', l) > 0) and (Pos('ytdl_hook', l) > 0)) then
        Result := Result + Copy(l, Pos('][', l) + 4, MaxInt) + LineEnding;
    end;
  finally
    sl.Free;
  end;
  if Length(Result) > MAX_ERROS then
    Result := Copy(Result, Length(Result) - MAX_ERROS + 1, MAX_ERROS);
end;

procedure TfVideoOn.FinalizaComFalha(const texto: string);
begin
  FTerminou := True;
  estado := YT_ENCERRADO;
  if FEncerrando or (FMsgFalha <> '') then Exit;
  FMsgFalha := ClassificaFalha(texto);
  //Fora do timer do painel: a mensagem e modal e o timer continua rodando
  Application.QueueAsyncCall(@NotificaFalha, 0);
end;

procedure TfVideoOn.NotificaFalha(Data: PtrInt);
begin
  if FMsgFalha = '' then Exit;
  OfereceNavegador(FMsgFalha, FUrlNavegador);
end;

procedure TfVideoOn.reproduz;
begin
  if FLeitor <> nil then
    FLeitor.Comando('["set_property","pause",false]');
  estado := YT_REPRODUZIDO;
end;

procedure TfVideoOn.pausa;
begin
  if FLeitor <> nil then
    FLeitor.Comando('["set_property","pause",true]');
  estado := YT_PAUSADO;
end;

procedure TfVideoOn.buscaSegundos(segundos: Double);
begin
  if segundos < 0 then
    segundos := 0;
  if FLeitor <> nil then
    FLeitor.Comando('["seek",' + FormataSegundos(segundos) + ',"absolute"]');
  tempoAtual := segundos;
end;

{ Le a copia do estado (nao espera o mpv) e detecta o fim do video. }
procedure TfVideoOn.consultaEstado;
var
  e: TEstadoMpv;
  vivo, falha: Boolean;
  detalhes: string;
  codigo: Integer;
begin
  if FTerminou then Exit;

  if FLeitor <> nil then
    e := FLeitor.Estado
  else
    FillChar(e, SizeOf(e), 0);

  if e.TemTempo then tempoAtual := e.Tempo;
  if e.Duracao > 0 then duracao := e.Duracao;

  vivo := Ativo;

  //Fim normal: chegou ao fim do video ou o mpv foi fechado pelo usuario
  if e.Eof or (e.FimMotivo = 'eof') then
  begin
    FTerminou := True;
    estado := YT_ENCERRADO;
    Exit;
  end;

  if (e.FimMotivo <> '') or (not vivo) then
  begin
    codigo := 0;
    if (not vivo) and (FProc <> nil) then
      codigo := FProc.ExitCode;

    //Mensagens de erro primeiro (mais informativas); o file_error do
    //end-file (ex.: "loading failed") fica no fim
    detalhes := e.Erros;
    if e.FimErro <> '' then
      detalhes := detalhes + e.FimErro + LineEnding;

    { Falha: end-file com erro, mpv saiu com codigo de erro (1 = erro ao
      iniciar, 2 = arquivo nao pode ser tocado), ou saiu sem tocar nada e
      deixou erro no log. "quit"/"stop" com codigo 0 = fechado pelo usuario. }
    falha := (e.FimMotivo = 'error') or (codigo = 1) or (codigo = 2);
    if (not falha) and (not vivo) and (not e.TemTempo) and (e.FimMotivo = '') then
    begin
      if detalhes = '' then
        detalhes := ErrosDoLog;
      falha := detalhes <> '';
    end;

    if falha then
    begin
      if detalhes = '' then
        detalhes := ErrosDoLog;
      FinalizaComFalha(detalhes);
    end
    else
    begin
      FTerminou := True;
      estado := YT_ENCERRADO;
    end;
    Exit;
  end;

  if not e.Conectou then
    Exit;  //ainda abrindo: o estado continua "carregando" (-1)

  if e.Pausado then
    estado := YT_PAUSADO
  else if e.Cache or (not e.TemTempo) then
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
