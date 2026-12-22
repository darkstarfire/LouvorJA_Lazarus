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

  Abertura (Fase 2):
  - Ao abrir, a tela "Carregando..." (este form, sem borda) aparece no
    monitor de projecao e some quando o video comeca a tocar, quando o
    usuario fecha o painel ou quando ha erro.
  - O link do stream e resolvido pelo yt-dlp numa thread (TResolvedorYt),
    sem travar a interface; fechar o painel ou abrir outro video cancela a
    resolucao. O resultado fica num cache em memoria por videoID (50 min,
    ou menos se o link do YouTube expirar antes), e reabrir o mesmo video
    na sessao e imediato. PreCarregaVideo resolve antes do clique (o mouse
    parado sobre o cartao do video).
  - O mpv recebe os links ja resolvidos (--ytdl=no). Se isso falhar antes
    de tocar (link expirado, formato), o video e reaberto uma vez pelo
    caminho antigo: o mpv resolve sozinho pelo yt-dlp (ytdl_hook).
  - Cache/buffer do mpv ajustados para rede instavel (ver IniciaMpv).

  Teste automatico: se LOUVORJA_VIDEO_URL estiver definida, ela substitui o
  link do YouTube (ex.: av://lavfi:testsrc=duration=60) e nao ha resolucao
  previa. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls, LCLType,
  Dialogs, LCLIntf, Clipbrd, Process, Pipes, Sockets, BaseUnix, SyncObjs, fpjson, jsonparser;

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
    //Destruindo a janela (fim do programa): o mpv e encerrado esperando,
    //para nao sobrar processo quando o programa sair
    FDestruindo: Boolean;
    FEncerrando: Boolean;
    FMsgFalha: string;
    FFalhaYtDlp: Boolean;    //a falha e do yt-dlp: oferece baixar/atualizar
    FUrlNavegador: string;
    FTitulo: string;
    FMonitor: Integer;
    FAguardando: Boolean;    //esperando o yt-dlp resolver o link
    FUsouStream: Boolean;    //o mpv recebeu os links ja resolvidos
    FTentouPagina: Boolean;  //ja reabriu pelo ytdl_hook do mpv
    //Arquivo de video local (player de arquivos): sem yt-dlp nem YouTube;
    //na falha a alternativa e o player padrao do sistema
    FArquivo: Boolean;
    FCaminhoArquivo: string;
    FTmrCarga: TTimer;
    procedure FinalizaComFalha(const texto: string);
    procedure FalhaAoIniciar(const msg: string; ehYtDlp: Boolean = False);
    function IniciaMpv(const url, audio: string; direto: Boolean): Boolean;
    procedure LiberaMpv;
    procedure MostraCarregando;
    procedure EscondeCarregando;
    procedure TmrCargaTimer(Sender: TObject);
    procedure ResolucaoConcluida;
    procedure NotificaFalha(Data: PtrInt);
    procedure ReabreVideo(Data: PtrInt);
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
    //Video local do player de arquivos, no mesmo mpv e com o mesmo painel.
    //False quando nao abriu (o usuario ja foi avisado, com a opcao de abrir
    //no player padrao do sistema).
    function AbreArquivo(const aArquivo: string; indiceMonitor: Integer): Boolean;
    //Encerra o mpv, a thread leitora e o socket
    procedure Encerra;
    //True enquanto o video atual esta carregando ou o mpv esta rodando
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

{ Resolve o link do video em segundo plano (para o cache), antes de o
  usuario clicar. Nao faz nada se ja estiver no cache ou se um video
  estiver sendo aberto. }
procedure PreCarregaVideo(const aVideoID: string);

{ Baixar/Atualizar suporte ao YouTube (menu Opcoes e mensagens de falha):
  baixa o yt-dlp oficial para a pasta do LouvorJA (uAtualizaYtDlp) e, se
  der certo, passa a usar a copia nova (descarta cache de links). }
function AtualizaSuporteYouTube: Boolean;

implementation

uses
  fmMenu, fmIniciando, uAtualizaYtDlp, uAreaUtil;

type
  { Encerra um mpv fora da thread da interface. Esperar o mpv sair e a
    thread leitora terminar custava 150-200 ms de tela travada a cada ESC.
    Recebe o processo, a leitora e o socket (que agora sao so dela). }
  TEncerraMpv = class(TThread)
  private
    FProc: TProcess;
    FLeitor: TLeitorMpv;
    FSockPath: string;
  protected
    procedure Execute; override;
  public
    constructor Create(aProc: TProcess; aLeitor: TLeitorMpv; const aSockPath: string);
  end;

var
  //Encerramentos em andamento: o fim do programa espera por eles
  gEncerrando: LongInt = 0;
  //Numero do socket: cada mpv tem o seu, senao o encerramento do anterior
  //(em segundo plano) poderia apagar o socket do seguinte
  gSeqMpv: LongInt = 0;

constructor TEncerraMpv.Create(aProc: TProcess; aLeitor: TLeitorMpv;
  const aSockPath: string);
begin
  FProc := aProc;
  FLeitor := aLeitor;
  FSockPath := aSockPath;
  FreeOnTerminate := True;
  InterLockedIncrement(gEncerrando);
  inherited Create(False);
end;

procedure TEncerraMpv.Execute;
var
  inicio: QWord;
begin
  try
    if FProc <> nil then
    begin
      inicio := GetTickCount64;
      while FProc.Running and (GetTickCount64 - inicio < 1000) do
        Sleep(20);
      //Processo filho deste programa: se ainda nao saiu, encerra
      if FProc.Running then
        FProc.Terminate(0);
      FProc.Free;
    end;
    //A leitora sai em ate ~200 ms (limite de leitura do socket)
    if FLeitor <> nil then
    begin
      FLeitor.Terminate;
      FLeitor.WaitFor;
      FLeitor.Free;
    end;
    if FSockPath <> '' then
      DeleteFile(FSockPath);
  finally
    InterLockedDecrement(gEncerrando);
  end;
end;

{$R *.lfm}

const
  SO_RCVTIMEO_LINUX = 20;
  MSG_NOSIGNAL_LINUX = $4000;  //sem SIGPIPE se o mpv ja tiver saido
  //Limite das mensagens de erro guardadas (so as ultimas interessam)
  MAX_ERROS = 4000;

var
  //Verificacao de ambiente: feita uma vez por sessao, quando da certo
  FAmbienteOk: Boolean = False;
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

{ Mensagem de falha com as saidas possiveis; usada em todas as falhas.
  ehYtDlp: a falha e do yt-dlp (ausente, quebrado, desatualizado) e
  tambem se oferece baixar/atualizar. True = o yt-dlp foi atualizado (o
  chamador pode tentar abrir o video de novo). }
function OfereceOpcoes(const msg, url: string; ehYtDlp: Boolean = False): Boolean;
begin
  Result := False;
  if ehYtDlp and (GetEnvironmentVariable('LOUVORJA_AUTO_YES') = '1') then
  begin
    //Teste automatico: escolhe baixar/atualizar
    WriteLn('FALHA_YTDLP: ', StringReplace(msg, LineEnding, ' | ', [rfReplaceAll]));
    Flush(Output);
    Exit(AtualizaSuporteYouTube);
  end;
  if ehYtDlp then
  begin
    case QuestionDlg(fmMenu.fmIndex.TITULO,
           msg + LineEnding + LineEnding +
           'Você pode baixar a versão mais recente do yt-dlp para o LouvorJA ' +
           '(sem senha de administrador) ou abrir o vídeo no navegador.',
           mtError, [mrRetry, 'Baixar/Atualizar suporte ao YouTube', 'isdefault',
                     mrYes, 'Abrir no navegador', mrNo, 'Fechar'], 0) of
      mrRetry: Result := AtualizaSuporteYouTube;
      mrYes: AbreNoNavegador(url);
    end;
  end
  else if QuestionDlg(fmMenu.fmIndex.TITULO,
       msg + LineEnding + LineEnding + 'Deseja abrir o vídeo no navegador?',
       mtError, [mrYes, 'Abrir no navegador', mrNo, 'Fechar', 'isdefault'], 0) = mrYes then
    AbreNoNavegador(url);
end;

{ yt-dlp: primeiro a copia do LouvorJA (Baixar/Atualizar suporte ao
  YouTube), depois o do sistema }
function ProcuraYtDlp: string;
begin
  Result := YtDlpLocalUtilizavel;
  if Result = '' then
    Result := ProcuraPrograma('yt-dlp');
end;

type
  { Le a versao do yt-dlp em segundo plano ("yt-dlp --version" leva ~3 s:
    o Python carrega o programa inteiro). So serve para a mensagem de
    yt-dlp desatualizado; a interface nao espera por ela. }
  TVersaoYtDlp = class(TThread)
  private
    FYtDlp: string;
  protected
    procedure Execute; override;
  public
    Versao: string;
    constructor Create(const aYtDlp: string);
  end;

var
  gVersao: TVersaoYtDlp = nil;

constructor TVersaoYtDlp.Create(const aYtDlp: string);
begin
  FYtDlp := aYtDlp;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TVersaoYtDlp.Execute;
var
  p: TProcess;
  saida, pedaco: string;
  buf: array[0..255] of Char;
  n, i: Integer;
  inicio: QWord;
  linhas: TStringList;
begin
  saida := '';
  p := TProcess.Create(nil);
  try
    try
      p.Executable := FYtDlp;
      p.Parameters.Add('--version');
      p.Options := [poUsePipes, poStderrToOutPut, poNoConsole];
      p.Execute;
      inicio := GetTickCount64;
      while p.Running do
      begin
        if Terminated or (GetTickCount64 - inicio > 15000) then
        begin
          p.Terminate(1);
          Exit;
        end;
        Sleep(50);
      end;
      while p.Output.NumBytesAvailable > 0 do
      begin
        n := p.Output.Read(buf[0], SizeOf(buf));
        if n <= 0 then Break;
        SetString(pedaco, buf, n);
        saida := saida + pedaco;
      end;
      if p.ExitCode <> 0 then Exit;
      //Avisos podem vir antes: a versao e a ultima linha
      linhas := TStringList.Create;
      try
        linhas.Text := saida;
        for i := linhas.Count - 1 downto 0 do
          if Trim(linhas[i]) <> '' then
          begin
            Versao := Trim(linhas[i]);
            Break;
          end;
      finally
        linhas.Free;
      end;
    except
      Versao := '';
    end;
  finally
    p.Free;
  end;
end;

{ Versao do yt-dlp, se a leitura em segundo plano ja terminou }
function VersaoYtDlp: string;
begin
  Result := '';
  if (gVersao <> nil) and gVersao.Finished then
    Result := gVersao.Versao;
end;

{ Confere se mpv e yt-dlp existem (instantaneo: so procura os arquivos).
  Se o yt-dlp existe mas nao funciona, isso aparece na resolucao do link
  (TResolvedorYt), que ja roda em segundo plano. }
function VerificaAmbiente(out msg: string; out ehYtDlp: Boolean): Boolean;
var
  mpv, ytdlp: string;
begin
  msg := '';
  ehYtDlp := False;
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

  ytdlp := ProcuraYtDlp;
  if ytdlp = '' then
  begin
    ehYtDlp := True;
    msg := 'O yt-dlp não está instalado.' + LineEnding +
           'Ele é usado para obter os vídeos do YouTube. Instale o pacote ' +
           '"yt-dlp" pelo gerenciador de pacotes da sua distribuição.';
    Exit;
  end;

  FCaminhoMpv := mpv;
  FCaminhoYtDlp := ytdlp;
  FAmbienteOk := True;
  if gVersao = nil then
    gVersao := TVersaoYtDlp.Create(ytdlp);
  Result := True;
end;

{ yt-dlp existe mas falhou sem dizer por que (ex.: Python quebrado) }
function MsgYtDlpQuebrado(const detalhe: string): string;
begin
  Result := 'O yt-dlp está instalado, mas não está funcionando.' + LineEnding +
            'Ele é usado para obter os vídeos do YouTube. Reinstale ou atualize ' +
            'o yt-dlp.';
  if Trim(detalhe) <> '' then
    Result := Result + LineEnding + LineEnding + 'Detalhe: ' + Copy(Trim(detalhe), 1, 300);
end;

{ Transforma as mensagens de erro do mpv/yt-dlp num texto para o usuario }
function ClassificaFalha(const detalhes: string; out ehYtDlp: Boolean): string;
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
  ehYtDlp := False;

  if Tem('not found or not enough permissions') or Tem('youtube-dl failed: not found') then
  begin
    ehYtDlp := True;
    Result := 'O yt-dlp, usado para obter os vídeos do YouTube, não foi encontrado.' +
              LineEnding + 'Instale o pacote "yt-dlp" pelo gerenciador de pacotes da sua distribuição.';
  end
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
    ehYtDlp := True;
    Result := 'O yt-dlp não conseguiu obter este vídeo do YouTube. Isso costuma ' +
              'acontecer quando o yt-dlp está desatualizado: o YouTube muda com ' +
              'frequência. Atualize o yt-dlp e tente de novo.';
    if VersaoYtDlp <> '' then
      Result := Result + LineEnding + 'Versão instalada: ' + VersaoYtDlp + '.';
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

{ ---------------------------------------------------------------------
  Resolucao do link (yt-dlp -g) em thread, e cache em memoria
  --------------------------------------------------------------------- }

const
  { Ate 1080p, preferindo arquivo direto (https) em H.264. Sem filtro, o
    yt-dlp atual escolhe o formato HLS "premium" (m3u8, ex.: 616): o mpv leva
    ~4 s so para abrir o manifesto e os primeiros segmentos (H.264 por https:
    ~1,4 s, medido), e o pre-carregamento do link quase nao fazia diferenca.
    Tambem evita AV1/VP9, pesados de decodificar sem aceleracao de video.
    Os ultimos itens sao os de antes: valem se o video nao tiver nada disso
    (ex.: transmissao ao vivo, so em HLS). }
  FORMATO_YT =
    'bestvideo[height<=1080][vcodec^=avc1][protocol=https]+bestaudio[protocol=https]/' +
    'bestvideo[height<=1080][vcodec^=vp09][protocol=https]+bestaudio[protocol=https]/' +
    'bestvideo[height<=1080][protocol=https]+bestaudio[protocol=https]/' +
    'bestvideo[height<=1080]+bestaudio/best[height<=1080]/best';
  { Computador antigo (ver ComputadorAntigo): ate 720p e 30 quadros/s, em
    H.264. Se o video nao tiver nada ate 720p, vale o formato normal. }
  FORMATO_YT_LEVE =
    'bestvideo[height<=720][fps<=30][vcodec^=avc1][protocol=https]+bestaudio[protocol=https]/' +
    'bestvideo[height<=720][vcodec^=avc1][protocol=https]+bestaudio[protocol=https]/' +
    'bestvideo[height<=720][fps<=30]+bestaudio/bestvideo[height<=720]+bestaudio/' +
    'best[height<=720]/' + FORMATO_YT;
  VALIDADE_CACHE = 50 * 60;          //segundos
  MARGEM_EXPIRA = 5 * 60;            //nao usa link a menos de 5 min de expirar
  LIMITE_RESOLUCAO_MS = 45000;
  MAX_CACHE = 60;

type
  { Roda "yt-dlp -g" e guarda os links. Nao toca na interface: o form
    consulta Concluido por um timer. Terminate cancela (mata o yt-dlp). }
  TResolvedorYt = class(TThread)
  private
    FVideoID: string;
    FUrl: string;
    FYtDlp: string;
    FFormato: string;
    FConcluido: LongInt;
  protected
    procedure Execute; override;
  public
    Ok: Boolean;
    UrlVideo: string;
    UrlAudio: string;
    Erro: string;
    constructor Create(const aVideoID, aUrl, aYtDlp: string);
    function Concluido: Boolean;
    property VideoID: string read FVideoID;
  end;

  TResolucao = class
    UrlVideo: string;
    UrlAudio: string;
    Expira: Int64;   //segundos Unix
  end;

var
  //Usados so na thread principal
  gResolvedor: TResolvedorYt = nil;
  gResolvedorDoPlayer: Boolean = False;  //o player esta esperando por ele
  gCache: TStringList = nil;

var
  gFormato: string = '';  //decidido uma vez por sessao, na thread principal

{ Processador antigo, que engasga em 1080p: x86 com ate 2 nucleos e sem
  SSE4.2 (ex.: Core 2 Duo). Os Intel Core desde 2008 e os AMD desde 2011 (FX,
  Ryzen) tem SSE4.2. Na duvida (arquivo ausente, outra arquitetura, maquina
  virtual, que pode esconder as extensoes) responde False: fica o 1080p.
  Memoria e placa de video nao entram: ha computador atual com pouca RAM.
  Teste: LOUVORJA_CPUINFO aponta para outro arquivo no mesmo formato. }
function ComputadorAntigo: Boolean;
var
  f: TextFile;
  arq, l, flags: string;
  nucleos: Integer;
begin
  Result := False;
  arq := GetEnvironmentVariable('LOUVORJA_CPUINFO');
  if arq = '' then
    arq := '/proc/cpuinfo';
  flags := '';
  nucleos := 0;
  try
    AssignFile(f, arq);
    Reset(f);
    try
      while not Eof(f) do
      begin
        ReadLn(f, l);
        if Pos('processor', l) = 1 then
          Inc(nucleos)
        else if (flags = '') and (Pos('flags', l) = 1) then
          flags := StringReplace(l, #9, ' ', [rfReplaceAll]) + ' ';
      end;
    finally
      CloseFile(f);
    end;
  except
    Exit;
  end;
  Result := (nucleos in [1..2]) and (Pos(' sse2 ', flags) > 0) and
    (Pos(' sse4_2 ', flags) = 0) and (Pos(' hypervisor ', flags) = 0);
end;

{ Formato pedido ao yt-dlp. O automatico pode ser trocado no config.ja:
  [Videos Online] Qualidade=1080 ou 720. So na thread principal. }
function FormatoYt: string;
var
  q, motivo: string;
  leve: Boolean;
begin
  if gFormato = '' then
  begin
    q := Trim(fmMenu.fmIndex.lerParam('Videos Online', 'Qualidade', ''));
    motivo := 'config.ja';
    if q = '720' then
      leve := True
    else if q = '1080' then
      leve := False
    else
    begin
      leve := ComputadorAntigo;
      if leve then
        motivo := 'automático: processador antigo, até 2 núcleos e sem SSE4.2'
      else
        motivo := 'automático';
    end;
    if leve then
      gFormato := FORMATO_YT_LEVE
    else
      gFormato := FORMATO_YT;
    fmMenu.fmIndex.gravaLog('Vídeos On-line: qualidade até ' +
      BoolToStr(leve, '720p', '1080p') + ' (' + motivo + ')');
  end;
  Result := gFormato;
end;

constructor TResolvedorYt.Create(const aVideoID, aUrl, aYtDlp: string);
begin
  FFormato := FormatoYt;
  FVideoID := aVideoID;
  FUrl := aUrl;
  FYtDlp := aYtDlp;
  FConcluido := 0;
  FreeOnTerminate := False;
  inherited Create(False);
end;

function TResolvedorYt.Concluido: Boolean;
begin
  Result := InterlockedCompareExchange(FConcluido, 0, 0) = 1;
end;

procedure TResolvedorYt.Execute;
var
  p: TProcess;
  saida, erros, tmp: string;
  buf: array[0..4095] of Char;
  inicio: QWord;
  sl: TStringList;
  i: Integer;
  leu: Boolean;

  function Le(s: TInputPipeStream; var dest: string): Boolean;
  var
    n: LongInt;
  begin
    Result := False;
    while (s <> nil) and (s.NumBytesAvailable > 0) do
    begin
      n := s.Read(buf, SizeOf(buf));
      if n <= 0 then Break;
      SetString(tmp, buf, n);
      dest := dest + tmp;
      Result := True;
    end;
  end;

begin
  Ok := False;
  saida := '';
  erros := '';
  p := TProcess.Create(nil);
  try
    try
      p.Executable := FYtDlp;
      p.Parameters.Add('--no-playlist');
      p.Parameters.Add('--no-warnings');
      p.Parameters.Add('--no-progress');
      p.Parameters.Add('-f');
      p.Parameters.Add(FFormato);
      p.Parameters.Add('-g');
      p.Parameters.Add('--');      //IDs podem comecar com "-"
      p.Parameters.Add(FUrl);
      p.Options := [poUsePipes, poNoConsole];
      if Terminated then Exit;
      p.Execute;
      inicio := GetTickCount64;
      while True do
      begin
        leu := Le(p.Output, saida);
        leu := Le(p.Stderr, erros) or leu;
        if not p.Running then
        begin
          Le(p.Output, saida);
          Le(p.Stderr, erros);
          Break;
        end;
        if Terminated then
        begin
          p.Terminate(1);
          Exit;
        end;
        if GetTickCount64 - inicio > LIMITE_RESOLUCAO_MS then
        begin
          p.Terminate(1);
          Erro := 'yt-dlp: timed out';
          Exit;
        end;
        if not leu then
          Sleep(50);
      end;

      //Uma linha por stream: so video+audio juntos, ou video e depois audio
      sl := TStringList.Create;
      try
        sl.Text := saida;
        for i := 0 to sl.Count - 1 do
          if Pos('http', Trim(sl[i])) = 1 then
          begin
            if UrlVideo = '' then
              UrlVideo := Trim(sl[i])
            else if UrlAudio = '' then
              UrlAudio := Trim(sl[i]);
          end;
      finally
        sl.Free;
      end;
      Ok := (UrlVideo <> '') and (p.ExitCode = 0);
      if not Ok then
        Erro := Trim(erros);
    except
      on E: Exception do
        Erro := E.Message;
    end;
  finally
    p.Free;
    InterlockedExchange(FConcluido, 1);
  end;
end;

function AgoraUnix: Int64;
begin
  Result := fpTime;
end;

{ Validade do link do YouTube: parametro "expire=" (ou "/expire/") }
function ExpiraDaUrl(const url: string): Int64;
var
  p, q: Integer;
begin
  Result := 0;
  p := Pos('expire=', url);
  if p > 0 then
    Inc(p, Length('expire='))
  else
  begin
    p := Pos('/expire/', url);
    if p = 0 then Exit;
    Inc(p, Length('/expire/'));
  end;
  q := p;
  while (q <= Length(url)) and (url[q] in ['0'..'9']) do
    Inc(q);
  Result := StrToInt64Def(Copy(url, p, q - p), 0);
end;

procedure TiraDoCache(const aVideoID: string);
var
  i: Integer;
begin
  if gCache = nil then Exit;
  i := gCache.IndexOf(aVideoID);
  if i >= 0 then
  begin
    gCache.Objects[i].Free;
    gCache.Delete(i);
  end;
end;

procedure GuardaNoCache(r: TResolvedorYt);
var
  item: TResolucao;
  exp: Int64;
begin
  if gCache = nil then
  begin
    gCache := TStringList.Create;
    gCache.CaseSensitive := True;  //IDs do YouTube diferenciam maiusculas
  end;
  TiraDoCache(r.VideoID);
  //Mais antigo sai primeiro (entradas novas vao para o fim)
  while gCache.Count >= MAX_CACHE do
  begin
    gCache.Objects[0].Free;
    gCache.Delete(0);
  end;
  item := TResolucao.Create;
  item.UrlVideo := r.UrlVideo;
  item.UrlAudio := r.UrlAudio;
  item.Expira := AgoraUnix + VALIDADE_CACHE;
  exp := ExpiraDaUrl(r.UrlVideo);
  if (exp > 0) and (exp - MARGEM_EXPIRA < item.Expira) then
    item.Expira := exp - MARGEM_EXPIRA;
  gCache.AddObject(r.VideoID, item);
end;

function PegaDoCache(const aVideoID: string; out video, audio: string): Boolean;
var
  i: Integer;
  item: TResolucao;
begin
  Result := False;
  video := '';
  audio := '';
  if gCache = nil then Exit;
  i := gCache.IndexOf(aVideoID);
  if i < 0 then Exit;
  item := TResolucao(gCache.Objects[i]);
  if item.Expira <= AgoraUnix then
  begin
    TiraDoCache(aVideoID);
    Exit;
  end;
  video := item.UrlVideo;
  audio := item.UrlAudio;
  Result := True;
end;

{ Cancela e libera o resolvedor atual (sai em ~50 ms: mata o yt-dlp) }
procedure CancelaResolvedor;
begin
  if gResolvedor = nil then Exit;
  gResolvedor.Terminate;
  gResolvedor.WaitFor;
  FreeAndNil(gResolvedor);
  gResolvedorDoPlayer := False;
end;

{ Resolvedor terminado e que ninguem espera (pre-carga): guarda e libera }
procedure ColhePreCarga;
begin
  if (gResolvedor = nil) or gResolvedorDoPlayer or (not gResolvedor.Concluido) then
    Exit;
  gResolvedor.WaitFor;
  if gResolvedor.Ok then
    GuardaNoCache(gResolvedor);
  FreeAndNil(gResolvedor);
end;

function CaminhoYtDlp: string;
begin
  if FCaminhoYtDlp = '' then
    FCaminhoYtDlp := ProcuraYtDlp;
  Result := FCaminhoYtDlp;
end;

procedure PreCarregaVideo(const aVideoID: string);
var
  v, a, yt: string;
begin
  if (aVideoID = '') or (GetEnvironmentVariable('LOUVORJA_VIDEO_URL') <> '') then
    Exit;
  //Um video sendo aberto tem prioridade: nao mexe no resolvedor dele
  if gResolvedorDoPlayer then Exit;
  ColhePreCarga;
  if PegaDoCache(aVideoID, v, a) then Exit;
  if gResolvedor <> nil then
  begin
    if gResolvedor.VideoID = aVideoID then Exit;  //ja esta resolvendo
    CancelaResolvedor;
  end;
  yt := CaminhoYtDlp;
  if yt = '' then Exit;
  gResolvedor := TResolvedorYt.Create(aVideoID, UrlDoVideo(aVideoID), yt);
end;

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
  FAguardando := False;
  estado := -1;
  tempoAtual := 0;
  duracao := 0;
  //Tela "Carregando..." sem borda (fica no monitor de projecao)
  BorderStyle := bsNone;
  ShowInTaskBar := stNever;
  FTmrCarga := TTimer.Create(Self);
  FTmrCarga.Enabled := False;
  FTmrCarga.Interval := 100;
  FTmrCarga.OnTimer := @TmrCargaTimer;
end;

destructor TfVideoOn.Destroy;
begin
  Application.RemoveAsyncCalls(Self);
  FDestruindo := True;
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
  Result := FAguardando or ((FProc <> nil) and FProc.Running);
end;

procedure TfVideoOn.MostraCarregando;
var
  mi: TMonitorInfo;
begin
  lblLoading.Caption := 'Carregando...' + LineEnding + LineEnding + FTitulo;
  mi := fmMenu.fmIndex.monitorInfo(FMonitor);
  //Legivel no projetor: proporcional a altura do monitor
  if mi.Height div 18 > 21 then
    lblLoading.Font.Height := -(mi.Height div 18)
  else
    lblLoading.Font.Height := -21;
  lblLoading.WordWrap := True;
  if not Visible then
  begin
    SetBounds(mi.Left, mi.Top, mi.Width, mi.Height);
    Show;
  end;
  //O Qt so aplica a posicao depois do Show
  SetBounds(mi.Left, mi.Top, mi.Width, mi.Height);
  FTmrCarga.Enabled := True;
end;

procedure TfVideoOn.EscondeCarregando;
begin
  if Visible then
    Hide;
end;

{ Falha antes de o mpv rodar: mensagem fora do fluxo atual (fila) }
procedure TfVideoOn.FalhaAoIniciar(const msg: string; ehYtDlp: Boolean);
begin
  EscondeCarregando;
  FAguardando := False;
  FTerminou := True;
  estado := YT_ENCERRADO;
  if FEncerrando or (FMsgFalha <> '') then Exit;
  FMsgFalha := msg;
  FFalhaYtDlp := ehYtDlp;
  Application.QueueAsyncCall(@NotificaFalha, 0);
end;

function TfVideoOn.AbreVideo(const aVideoID, aTitulo: string; indiceMonitor: Integer): Boolean;
var
  msg, v, a, yt: string;
  ehYtDlp: Boolean;
begin
  Result := False;
  Encerra;
  Application.RemoveAsyncCalls(Self);

  videoID := aVideoID;
  id := aVideoID;
  Caption := aTitulo;
  FTitulo := aTitulo;
  FMonitor := indiceMonitor;
  tempoAtual := 0;
  duracao := 0;
  estado := -1;
  FTerminou := False;
  FEncerrando := False;
  FMsgFalha := '';
  FFalhaYtDlp := False;
  FUsouStream := False;
  FTentouPagina := False;
  FArquivo := False;
  FCaminhoArquivo := '';
  FUrlNavegador := UrlDoVideo(aVideoID);

  if not VerificaAmbiente(msg, ehYtDlp) then
  begin
    estado := YT_ENCERRADO;
    FTerminou := True;
    //Baixou o yt-dlp: tenta de novo (fora desta chamada)
    if OfereceOpcoes(msg, FUrlNavegador, ehYtDlp) then
      Application.QueueAsyncCall(@ReabreVideo, 0);
    Exit;
  end;

  MostraCarregando;

  //Teste: link fixo, sem resolucao previa
  if GetEnvironmentVariable('LOUVORJA_VIDEO_URL') <> '' then
  begin
    FTentouPagina := True;
    Result := IniciaMpv(GetEnvironmentVariable('LOUVORJA_VIDEO_URL'), '', False);
    Exit;
  end;

  //Ja resolvido nesta sessao: abre na hora
  ColhePreCarga;
  if PegaDoCache(aVideoID, v, a) then
  begin
    Result := IniciaMpv(v, a, True);
    Exit;
  end;

  //Resolve em segundo plano; a pre-carga deste mesmo video e aproveitada
  if (gResolvedor <> nil) and (gResolvedor.VideoID <> aVideoID) then
    CancelaResolvedor;
  if gResolvedor = nil then
  begin
    yt := CaminhoYtDlp;
    gResolvedor := TResolvedorYt.Create(aVideoID, FUrlNavegador, yt);
  end;
  gResolvedorDoPlayer := True;
  FAguardando := True;
  FTmrCarga.Enabled := True;
  Result := True;
end;

{ Falha com video local: oferece o player padrao do sistema }
procedure OfereceArquivoPadrao(const msg, arquivo: string);
begin
  if QuestionDlg(fmMenu.fmIndex.TITULO,
       msg + LineEnding + LineEnding + 'Deseja abrir o vídeo no player padrão do sistema?',
       mtError, [mrYes, 'Abrir no player padrão', 'isdefault', mrNo, 'Fechar'], 0) = mrYes then
    fmMenu.fmIndex.abrirArquivo(arquivo, True);
end;

function TfVideoOn.AbreArquivo(const aArquivo: string; indiceMonitor: Integer): Boolean;
begin
  Result := False;
  Encerra;
  Application.RemoveAsyncCalls(Self);

  videoID := '';
  id := '';
  FTitulo := ExtractFileName(aArquivo);
  Caption := FTitulo;
  FMonitor := indiceMonitor;
  tempoAtual := 0;
  duracao := 0;
  estado := -1;
  FTerminou := False;
  FEncerrando := False;
  FMsgFalha := '';
  FFalhaYtDlp := False;
  FUsouStream := False;
  //Sem segunda tentativa pelo yt-dlp: o arquivo e aberto direto
  FTentouPagina := True;
  FArquivo := True;
  FCaminhoArquivo := aArquivo;
  FUrlNavegador := '';

  if not FileExists(aArquivo) then
  begin
    estado := YT_ENCERRADO;
    FTerminou := True;
    MessageDlg(fmMenu.fmIndex.TITULO, 'O arquivo de vídeo não foi encontrado:' +
      LineEnding + LineEnding + aArquivo, mtError, [mbOK], 0);
    Exit;
  end;

  //So o mpv: o yt-dlp e dos Videos On-line
  if FCaminhoMpv = '' then
    FCaminhoMpv := ProcuraPrograma('mpv');
  if FCaminhoMpv = '' then
  begin
    estado := YT_ENCERRADO;
    FTerminou := True;
    OfereceArquivoPadrao('O player de vídeo (mpv) não está instalado.' + LineEnding +
      'Para reproduzir vídeos no player do programa, instale o pacote "mpv" ' +
      'pelo gerenciador de pacotes da sua distribuição.', aArquivo);
    Exit;
  end;

  MostraCarregando;
  Result := IniciaMpv(aArquivo, '', True);
end;

{ Resolucao do link terminou (chamado pelo timer, na thread principal) }
procedure TfVideoOn.ResolucaoConcluida;
var
  ok: Boolean;
  v, a, erro: string;
begin
  gResolvedor.WaitFor;
  ok := gResolvedor.Ok;
  v := gResolvedor.UrlVideo;
  a := gResolvedor.UrlAudio;
  erro := gResolvedor.Erro;
  if ok then
    GuardaNoCache(gResolvedor);
  FreeAndNil(gResolvedor);
  gResolvedorDoPlayer := False;
  FAguardando := False;

  if ok then
    IniciaMpv(v, a, True)
  else if (Pos('ERROR:', erro) > 0) or (Pos('timed out', erro) > 0) then
  begin
    //Erro informado pelo yt-dlp (video indisponivel, rede, extracao): o mpv
    //falharia do mesmo jeito; avisa ja
    FTentouPagina := True;
    EscondeCarregando;
    FinalizaComFalha(erro);
  end
  else if erro <> '' then
    //Falhou sem um "ERROR:" do yt-dlp: o proprio yt-dlp nao roda
    FalhaAoIniciar(MsgYtDlpQuebrado(erro), True)
  else
  begin
    //Saida inesperada: deixa o mpv resolver sozinho (caminho antigo)
    FTentouPagina := True;
    IniciaMpv(FUrlNavegador, '', False);
  end;
end;

procedure TfVideoOn.TmrCargaTimer(Sender: TObject);
begin
  if FAguardando then
  begin
    if (gResolvedor = nil) or (not gResolvedorDoPlayer) then
    begin
      //Perdeu o resolvedor (nao deveria): abre pelo caminho antigo
      FAguardando := False;
      FTentouPagina := True;
      IniciaMpv(FUrlNavegador, '', False);
    end
    else if gResolvedor.Concluido then
      ResolucaoConcluida;
    Exit;
  end;

  //A tela "Carregando..." sai quando o video comeca a tocar ou o mpv sai
  if Visible then
  begin
    if (FProc = nil) or (not FProc.Running) or
       ((FLeitor <> nil) and FLeitor.Estado.TemTempo) then
      EscondeCarregando;
  end;
  if not Visible then
    FTmrCarga.Enabled := False;
end;

{ Inicia o mpv. direto = links ja resolvidos pelo yt-dlp (video e, se
  separado, audio); senao url e a pagina do video (o mpv resolve). }
function TfVideoOn.IniciaMpv(const url, audio: string; direto: Boolean): Boolean;
var
  tmpDir, nomeSaida: string;
  mi: TMonitorInfo;
begin
  mi := fmMenu.fmIndex.monitorInfo(FMonitor);
  Result := False;
  LiberaMpv;
  FUsouStream := direto;
  FTerminou := False;
  estado := -1;

  //Socket e log por processo do LouvorJA (nao colide com outra sessao)
  tmpDir := IncludeTrailingPathDelimiter(GetTempDir(False));
  FSockPath := tmpDir + 'lja-mpv-' + IntToStr(GetProcessID) + '-' +
    IntToStr(InterLockedIncrement(gSeqMpv)) + '.sock';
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

  FProc := TProcess.Create(nil);
  FProc.Executable := FCaminhoMpv;
  FProc.Parameters.Add('--fullscreen');
  { Monitor do video. O numero do monitor no LouvorJA segue a lista ordenada
    por posicao (como no Delphi), e o --fs-screen=N do mpv segue a ordem do
    sistema grafico: com o monitor principal a direita (ou em cima), o video
    ia para o monitor errado. O nome da saida (HDMI-1, eDP-1...) identifica o
    mesmo monitor nos dois programas, no X11 e no Wayland; o numero fica so
    para quando o nome nao e conhecido. }
  nomeSaida := NomeSaidaDoMonitor(Bounds(mi.Left, mi.Top, mi.Width, mi.Height));
  if nomeSaida <> '' then
  begin
    FProc.Parameters.Add('--screen-name=' + nomeSaida);
    FProc.Parameters.Add('--fs-screen-name=' + nomeSaida);
  end
  else
    FProc.Parameters.Add('--fs-screen=' + IntToStr(FMonitor));
  //A janela do mpv so aparece quando o video estiver pronto: ate la fica a
  //tela "Carregando..." do LouvorJA
  FProc.Parameters.Add('--force-window=no');
  FProc.Parameters.Add('--osc=no');
  FProc.Parameters.Add('--no-input-default-bindings');
  if FConfPath <> '' then
    FProc.Parameters.Add('--input-conf=' + FConfPath);

  { Cache para rede instavel: le ate 60 s adiante (limitado a 150 MiB) e
    guarda 50 MiB do que ja passou (voltar um pouco nao baixa de novo). Se o
    cache esvaziar, pausa e so retoma com 3 s guardados, em vez de engasgar
    a cada pedaco (o estado paused-for-cache vira "buffer" no painel). }
  FProc.Parameters.Add('--cache=yes');
  FProc.Parameters.Add('--cache-secs=60');
  FProc.Parameters.Add('--demuxer-readahead-secs=20');
  FProc.Parameters.Add('--demuxer-max-bytes=150MiB');
  FProc.Parameters.Add('--demuxer-max-back-bytes=50MiB');
  FProc.Parameters.Add('--cache-pause-wait=3');
  FProc.Parameters.Add('--network-timeout=20');

  if direto then
  begin
    FProc.Parameters.Add('--ytdl=no');
    FProc.Parameters.Add('--force-media-title=' + FTitulo);
    //Video e audio separados (DASH): o audio entra como faixa externa.
    //"--audio-file" acrescenta um item so (nao divide a URL em ":")
    if audio <> '' then
      FProc.Parameters.Add('--audio-file=' + audio);
  end
  else
  begin
    FProc.Parameters.Add('--ytdl-format=' + FormatoYt);
    //yt-dlp pelo caminho completo: funciona mesmo fora do PATH do mpv
    FProc.Parameters.Add('--script-opts=ytdl_hook-ytdl_path=' + FCaminhoYtDlp);
  end;
  FProc.Parameters.Add('--no-terminal');
  FProc.Parameters.Add('--log-file=' + FLogPath);
  FProc.Parameters.Add('--title=' + FTitulo);
  FProc.Parameters.Add('--input-ipc-server=' + FSockPath);
  FProc.Parameters.Add('--');
  FProc.Parameters.Add(url);
  try
    FProc.Execute;
  except
    on E: Exception do
    begin
      FreeAndNil(FProc);
      FalhaAoIniciar('Não foi possível abrir o player de vídeo (mpv).' +
        LineEnding + LineEnding + 'Detalhe: ' + E.Message);
      Exit;
    end;
  end;

  FLeitor := TLeitorMpv.Create(FSockPath);
  FTmrCarga.Enabled := True;
  Result := True;
end;

{ Fecha o mpv, a thread leitora e o socket (sem mexer no estado do video) }
procedure TfVideoOn.LiberaMpv;
var
  i: Integer;
begin
  //Fora do fim do programa o mpv sai em segundo plano: a interface segue
  //na hora (o mpv recebe "quit" agora e some da tela em seguida)
  if (not FDestruindo) and ((FProc <> nil) or (FLeitor <> nil)) then
  begin
    if (FProc <> nil) and FProc.Running and (FLeitor <> nil) then
      FLeitor.Comando('["quit"]');
    if FLeitor <> nil then
      FLeitor.Terminate;
    TEncerraMpv.Create(FProc, FLeitor, FSockPath);
    FProc := nil;
    FLeitor := nil;
    FSockPath := '';
    Exit;
  end;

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
end;

procedure TfVideoOn.Encerra;
begin
  FEncerrando := True;
  //Fechar o painel (ou abrir outro video) cancela a resolucao em andamento
  if FAguardando then
  begin
    FAguardando := False;
    if gResolvedorDoPlayer then
      CancelaResolvedor;
  end;
  LiberaMpv;
  if FTmrCarga <> nil then
    FTmrCarga.Enabled := False;
  EscondeCarregando;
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

{ Mensagem de falha de um video local: o motivo e a primeira linha de erro
  do mpv (ex.: formato nao reconhecido) }
function MsgFalhaArquivo(const detalhes: string): string;
var
  sl: TStringList;
  i: Integer;
  primeira: string;
begin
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
  Result := 'Não foi possível reproduzir este vídeo no player do programa (mpv).';
  if primeira <> '' then
    Result := Result + LineEnding + LineEnding + 'Detalhe: ' + primeira;
end;

procedure TfVideoOn.FinalizaComFalha(const texto: string);
begin
  FTerminou := True;
  estado := YT_ENCERRADO;
  if FEncerrando or (FMsgFalha <> '') then Exit;
  if FArquivo then
  begin
    FFalhaYtDlp := False;
    FMsgFalha := MsgFalhaArquivo(texto);
  end
  else
    FMsgFalha := ClassificaFalha(texto, FFalhaYtDlp);
  //Fora do timer do painel: a mensagem e modal e o timer continua rodando
  Application.QueueAsyncCall(@NotificaFalha, 0);
end;

procedure TfVideoOn.NotificaFalha(Data: PtrInt);
begin
  if FMsgFalha = '' then Exit;
  if FArquivo then
  begin
    OfereceArquivoPadrao(FMsgFalha, FCaminhoArquivo);
    Exit;
  end;
  if OfereceOpcoes(FMsgFalha, FUrlNavegador, FFalhaYtDlp) then
    ReabreVideo(0);
end;

{ Depois de baixar o yt-dlp: abre de novo o video que falhou, pelo mesmo
  caminho do clique (painel do player incluido) }
procedure TfVideoOn.ReabreVideo(Data: PtrInt);
begin
  if (videoID = '') or Application.Terminated then Exit;
  fmMenu.fmIndex.abreVideoOn(videoID, FTitulo);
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

    { Links ja resolvidos falharam antes de tocar (expirados, formato): tira
      do cache e reabre uma vez pelo caminho antigo (o mpv resolve sozinho) }
    if falha and FUsouStream and (not FTentouPagina) and (not e.TemTempo) and
       (not FEncerrando) then
    begin
      TiraDoCache(videoID);
      FTentouPagina := True;
      MostraCarregando;
      IniciaMpv(FUrlNavegador, '', False);
      Exit;
    end;

    if falha then
    begin
      if detalhes = '' then
        detalhes := ErrosDoLog;
      EscondeCarregando;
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
  t0: QWord;
begin
  t0 := GetTickCount64;
  AbreVideo(aVideoID, 'Teste', 0);
  WriteLn('TESTE 0 abre: ativo=', Ativo, ' carregando=', Visible);

  ok := False;
  for k := 1 to 400 do
  begin
    Espera(100);
    consultaEstado;
    if (estado >= 0) and (duracao > 0) then
    begin
      ok := True;
      Break;
    end;
  end;
  WriteLn('TESTE 1 inicio: ok=', ok, ' estado=', estado, ' duracao=', FormatFloat('0.00', duracao),
    ' ms=', GetTickCount64 - t0);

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
  WriteLn('TESTE 6 encerra: ativo=', Ativo, ' estado=', estado, ' terminou=', terminou,
    ' carregando=', Visible);

  //Reabre o mesmo video: deve vir do cache (sem esperar o yt-dlp)
  t0 := GetTickCount64;
  AbreVideo(aVideoID, 'Teste', 0);
  ok := False;
  for k := 1 to 400 do
  begin
    Espera(100);
    consultaEstado;
    if (estado >= 0) and (duracao > 0) and (tempoAtual > 0) then
    begin
      ok := True;
      Break;
    end;
  end;
  Espera(300);
  WriteLn('TESTE 7 reabre: ok=', ok, ' cache=', FUsouStream, ' ms=', GetTickCount64 - t0,
    ' carregando=', Visible);
  Encerra;
end;
procedure LiberaCache;
var
  i: Integer;
begin
  if gCache = nil then Exit;
  for i := 0 to gCache.Count - 1 do
    gCache.Objects[i].Free;
  FreeAndNil(gCache);
end;

function AtualizaSuporteYouTube: Boolean;
var
  atual: string;
begin
  atual := ProcuraYtDlp;
  Result := BaixaAtualizaYtDlp(atual);
  if not Result then Exit;
  //Passa a usar a copia nova: refaz a procura e a leitura da versao
  FAmbienteOk := False;
  FCaminhoYtDlp := '';
  if gVersao <> nil then
  begin
    gVersao.Terminate;
    gVersao.WaitFor;
    FreeAndNil(gVersao);
  end;
  //Links resolvidos pelo yt-dlp antigo (e pre-carga em andamento) saem
  if not gResolvedorDoPlayer then
    CancelaResolvedor;
  LiberaCache;
end;

var
  inicioFim: QWord;

finalization
  //mpv encerrando em segundo plano: espera (no maximo 2 s) para nenhum
  //ficar sem dono quando o programa sair
  inicioFim := GetTickCount64;
  while (gEncerrando > 0) and (GetTickCount64 - inicioFim < 2000) do
    Sleep(20);
  CancelaResolvedor;
  LiberaCache;
  if gVersao <> nil then
  begin
    gVersao.Terminate;
    gVersao.WaitFor;
    FreeAndNil(gVersao);
  end;
end.
