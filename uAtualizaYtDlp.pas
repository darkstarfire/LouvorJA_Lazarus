unit uAtualizaYtDlp;

{ Baixar/Atualizar suporte ao YouTube: copia local do yt-dlp.

  O yt-dlp muda com frequencia (o YouTube muda junto) e as distribuicoes
  demoram a atualizar o pacote. Aqui o binario oficial do yt-dlp e baixado
  para a pasta de dados do LouvorJA (<dir_dados>/bin/yt-dlp, ex.:
  ~/.local/share/LouvorJA/bin/yt-dlp), sem sudo. Os Videos On-line usam essa
  copia antes da do sistema (fmVideoOn.ProcuraYtDlp).

  - Binario por plataforma (diretivas de compilacao): Linux x86_64 e
    aarch64, Windows 64 e 32 bits. Outras: sem binario automatico (mensagem
    orientando o gerenciador de pacotes).
  - Fonte oficial: https://github.com/yt-dlp/yt-dlp/releases/latest/download/
    (segue os redirecionamentos HTTPS).
  - O download roda numa thread (TBaixaYtDlp), com janela de progresso e
    botao Cancelar. Grava em yt-dlp.tmp, confere tamanho e formato (nao
    vazio, nao pagina HTML, cabecalho ELF/EXE), aplica permissao de execucao,
    roda "--version" no arquivo novo e so entao troca o arquivo final. Queda
    de conexao, cancelamento ou arquivo invalido nunca apagam a copia
    anterior.

  Teste automatico: LOUVORJA_AUTO_YES=1 confirma sem perguntar e escreve as
  mensagens na saida padrao; LOUVORJA_YTDLP_URL troca o endereco do
  download (para simular falhas); LOUVORJA_YTDLP_CANCELA_MS cancela o
  download sozinho depois desse tempo. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

{ Pasta e caminho da copia local (podem nao existir) }
function PastaBinLocal: string;
function CaminhoYtDlpLocal: string;

{ Copia local existe e pode ser executada }
function YtDlpLocalUtilizavel: string;

{ Versao de um yt-dlp ("" se nao rodar). Espera sem travar a interface. }
function VersaoDoYtDlp(const caminho: string): string;

{ Confirmacao + download com progresso. caminhoAtual: o yt-dlp que esta em
  uso (local, do sistema ou ""), para mostrar ao usuario. True se instalou
  e validou uma versao nova. }
function BaixaAtualizaYtDlp(const caminhoAtual: string): Boolean;

implementation

uses
  Forms, Controls, StdCtrls, ComCtrls, ExtCtrls, Dialogs, Process, SyncObjs,
  fphttpclient, opensslsockets
  {$IFDEF UNIX}, BaseUnix{$ENDIF}, fmIniciando;

const
  URL_BASE = 'https://github.com/yt-dlp/yt-dlp/releases/latest/download/';
  //O binario oficial tem dezenas de MB: menos que isso e erro
  TAMANHO_MINIMO = 1024 * 1024;

{$IF DEFINED(LINUX) AND DEFINED(CPUX86_64)}
  BINARIO = 'yt-dlp_linux';
{$ELSEIF DEFINED(LINUX) AND DEFINED(CPUAARCH64)}
  BINARIO = 'yt-dlp_linux_aarch64';
{$ELSEIF DEFINED(WIN64)}
  BINARIO = 'yt-dlp.exe';
{$ELSEIF DEFINED(WIN32)}
  BINARIO = 'yt-dlp_x86.exe';
{$ELSE}
  {$DEFINE SEM_BINARIO}
  BINARIO = '';
{$ENDIF}

{$IFDEF MSWINDOWS}
  NOME_LOCAL = 'yt-dlp.exe';
{$ELSE}
  NOME_LOCAL = 'yt-dlp';
{$ENDIF}

function PastaBinLocal: string;
begin
  Result := IncludeTrailingPathDelimiter(fIniciando.dir_dados) + 'bin' + PathDelim;
end;

function CaminhoYtDlpLocal: string;
begin
  Result := PastaBinLocal + NOME_LOCAL;
end;

function Executavel(const caminho: string): Boolean;
begin
  Result := FileExists(caminho);
  {$IFDEF UNIX}
  if Result then
    Result := fpAccess(caminho, X_OK) = 0;
  {$ENDIF}
end;

function YtDlpLocalUtilizavel: string;
begin
  Result := CaminhoYtDlpLocal;
  if (fIniciando = nil) or not Executavel(Result) then
    Result := '';
end;

{ Roda "<caminho> --version"; aguarda ate limiteMs. paraInterface = processa
  mensagens enquanto espera (thread principal). cancelado: para a thread. }
function RodaVersao(const caminho: string; limiteMs: Integer;
  paraInterface: Boolean; cancelado: PBoolean; out detalhe: string): string;
var
  p: TProcess;
  saida, pedaco: string;
  buf: array[0..1023] of Char;
  n, i: Integer;
  inicio: QWord;
  linhas: TStringList;

  procedure Le;
  begin
    while p.Output.NumBytesAvailable > 0 do
    begin
      n := p.Output.Read(buf[0], SizeOf(buf));
      if n <= 0 then Break;
      SetString(pedaco, buf, n);
      saida := saida + pedaco;
    end;
  end;

begin
  Result := '';
  detalhe := '';
  saida := '';
  p := TProcess.Create(nil);
  try
    try
      p.Executable := caminho;
      p.Parameters.Add('--version');
      p.Options := [poUsePipes, poStderrToOutPut, poNoConsole];
      p.Execute;
      inicio := GetTickCount64;
      while p.Running do
      begin
        Le;
        if ((cancelado <> nil) and cancelado^) or
           (GetTickCount64 - inicio > QWord(limiteMs)) then
        begin
          p.Terminate(1);
          detalhe := 'o yt-dlp não respondeu a tempo';
          Exit;
        end;
        if paraInterface then
          Application.ProcessMessages;
        Sleep(30);
      end;
      Le;
      if p.ExitCode <> 0 then
      begin
        detalhe := Trim(saida);
        Exit;
      end;
      //Avisos podem vir antes: a versao e a ultima linha
      linhas := TStringList.Create;
      try
        linhas.Text := saida;
        for i := linhas.Count - 1 downto 0 do
          if Trim(linhas[i]) <> '' then
          begin
            Result := Trim(linhas[i]);
            Break;
          end;
      finally
        linhas.Free;
      end;
    except
      on E: Exception do
        detalhe := E.Message;
    end;
  finally
    p.Free;
  end;
end;

function VersaoDoYtDlp(const caminho: string): string;
var
  det: string;
  cursor: TCursor;
begin
  Result := '';
  if caminho = '' then Exit;
  cursor := Screen.Cursor;
  Screen.Cursor := crHourGlass;
  try
    Result := RodaVersao(caminho, 20000, True, nil, det);
  finally
    Screen.Cursor := cursor;
  end;
end;

{ ---------------------------------------------------------------------
  Thread de download + validacao + troca do arquivo
  --------------------------------------------------------------------- }

type
  TBaixaYtDlp = class(TThread)
  private
    FUrl: string;
    FDestino: string;
    FTemp: string;
    FHttp: TFPHTTPClient;
    FLock: TCriticalSection;  //FHttp e usado tambem por Cancela
    FCancelado: Boolean;
    procedure Recebendo(Sender: TObject; const ContentLength, CurrentPos: Int64);
  protected
    procedure Execute; override;
  public
    //Lidos pela janela de progresso (thread principal)
    Total: Int64;
    Atual: Int64;
    Etapa: Integer;   //0 baixando, 1 conferindo
    Ok: Boolean;
    Erro: string;
    Versao: string;
    constructor Create(const aUrl, aDestino: string);
    destructor Destroy; override;
    procedure Cancela;
  end;

constructor TBaixaYtDlp.Create(const aUrl, aDestino: string);
begin
  FUrl := aUrl;
  FDestino := aDestino;
  FTemp := ChangeFileExt(aDestino, '.tmp');
  if FTemp = aDestino then
    FTemp := aDestino + '.tmp';
  FLock := TCriticalSection.Create;
  FreeOnTerminate := False;
  inherited Create(False);
end;

destructor TBaixaYtDlp.Destroy;
begin
  inherited Destroy;
  FLock.Free;
end;

procedure TBaixaYtDlp.Recebendo(Sender: TObject; const ContentLength,
  CurrentPos: Int64);
begin
  Total := ContentLength;
  Atual := CurrentPos;
end;

procedure TBaixaYtDlp.Cancela;
begin
  FCancelado := True;
  Terminate;
  //Interrompe a leitura em andamento (sai com excecao, tratada no Execute)
  FLock.Enter;
  try
    if FHttp <> nil then
      FHttp.Terminate;
  finally
    FLock.Leave;
  end;
end;

{ Primeiros bytes: binario de verdade, nao pagina de erro }
function CabecalhoValido(const arq: string; out motivo: string): Boolean;
var
  fs: TFileStream;
  cab: array[0..15] of Char;
  n: Integer;
  ini: string;
begin
  Result := False;
  motivo := '';
  fs := TFileStream.Create(arq, fmOpenRead or fmShareDenyNone);
  try
    if fs.Size < TAMANHO_MINIMO then
    begin
      motivo := Format('arquivo incompleto (%d bytes)', [fs.Size]);
      Exit;
    end;
    FillChar(cab, SizeOf(cab), 0);
    n := fs.Read(cab[0], SizeOf(cab));
  finally
    fs.Free;
  end;
  SetString(ini, cab, n);
  if (Pos('<', TrimLeft(ini)) = 1) then
  begin
    motivo := 'o servidor devolveu uma página em vez do programa';
    Exit;
  end;
  {$IFDEF MSWINDOWS}
  Result := Copy(ini, 1, 2) = 'MZ';
  {$ELSE}
  Result := Copy(ini, 1, 4) = #127'ELF';
  {$ENDIF}
  if not Result then
    motivo := 'o arquivo baixado não é um programa válido para este sistema';
end;

procedure TBaixaYtDlp.Execute;
var
  fs: TFileStream;
  det: string;
  {$IFDEF MSWINDOWS}
  antigo: string;
  {$ENDIF}
begin
  Ok := False;
  try
  try
    ForceDirectories(ExtractFilePath(FDestino));
    DeleteFile(FTemp);

    //1. Baixa para o temporario
    fs := TFileStream.Create(FTemp, fmCreate);
    try
      FLock.Enter;
      try
        FHttp := TFPHTTPClient.Create(nil);
      finally
        FLock.Leave;
      end;
      try
        FHttp.AllowRedirect := True;
        FHttp.ConnectTimeout := 20000;
        FHttp.IOTimeout := 30000;
        FHttp.AddHeader('User-Agent', 'LouvorJA');
        FHttp.OnDataReceived := @Recebendo;
        if FCancelado then Exit;
        FHttp.Get(FUrl, fs);
        if FHttp.ResponseStatusCode <> 200 then
          raise Exception.CreateFmt('o servidor respondeu %d', [FHttp.ResponseStatusCode]);
      finally
        FLock.Enter;
        try
          FreeAndNil(FHttp);
        finally
          FLock.Leave;
        end;
      end;
    finally
      fs.Free;
    end;
    if FCancelado then Exit;

    //2. Confere o arquivo
    Etapa := 1;
    if not CabecalhoValido(FTemp, det) then
      raise Exception.Create(det);
    {$IFDEF UNIX}
    if fpChmod(FTemp, &755) <> 0 then
      raise Exception.Create('não foi possível dar permissão de execução ao arquivo');
    {$ENDIF}
    Versao := RodaVersao(FTemp, 60000, False, @FCancelado, det);
    if FCancelado then Exit;
    if Versao = '' then
    begin
      if det = '' then det := 'o programa baixado não informou a versão';
      raise Exception.Create('o yt-dlp baixado não funcionou neste computador (' + det + ')');
    end;

    //3. Troca o arquivo final (a copia anterior so sai agora)
    {$IFDEF MSWINDOWS}
    antigo := FDestino + '.old';
    DeleteFile(antigo);
    if FileExists(FDestino) and not RenameFile(FDestino, antigo) then
      raise Exception.Create('o yt-dlp atual está em uso; feche os vídeos e tente de novo');
    if not RenameFile(FTemp, FDestino) then
    begin
      RenameFile(antigo, FDestino);
      raise Exception.Create('não foi possível gravar o arquivo em ' + FDestino);
    end;
    DeleteFile(antigo);
    {$ELSE}
    //rename() substitui o destino de forma atomica
    if not RenameFile(FTemp, FDestino) then
      raise Exception.Create('não foi possível gravar o arquivo em ' + FDestino);
    {$ENDIF}
    Ok := True;
  except
    on E: Exception do
      if not FCancelado then
        Erro := E.Message;
  end;
  finally
    //Qualquer saida sem sucesso (erro, cancelamento) apaga o temporario;
    //a copia anterior nunca e tocada
    if not Ok then
      DeleteFile(FTemp);
  end;
end;

{ ---------------------------------------------------------------------
  Janela de progresso (montada em codigo)
  --------------------------------------------------------------------- }

type
  TJanelaProgresso = class(TForm)
  private
    FLbl: TLabel;
    FBarra: TProgressBar;
    FBtn: TButton;
    FTimer: TTimer;
    FThread: TBaixaYtDlp;
    FInicio: QWord;
    FCancelaTeste: Integer;  //LOUVORJA_YTDLP_CANCELA_MS: cancela sozinho (teste)
    procedure Tick(Sender: TObject);
    procedure CancelaClick(Sender: TObject);
    procedure FechaQuery(Sender: TObject; var CanClose: Boolean);
  public
    constructor CriaPara(t: TBaixaYtDlp);
  end;

constructor TJanelaProgresso.CriaPara(t: TBaixaYtDlp);
begin
  inherited CreateNew(nil);
  FThread := t;
  Caption := 'Suporte ao YouTube';
  BorderStyle := bsDialog;
  Position := poMainFormCenter;
  ClientWidth := 440;
  ClientHeight := 120;
  OnCloseQuery := @FechaQuery;

  FLbl := TLabel.Create(Self);
  FLbl.Parent := Self;
  FLbl.SetBounds(16, 14, 408, 20);
  FLbl.Caption := 'Conectando ao site do yt-dlp...';

  FBarra := TProgressBar.Create(Self);
  FBarra.Parent := Self;
  FBarra.SetBounds(16, 42, 408, 20);
  FBarra.Style := pbstMarquee;

  FBtn := TButton.Create(Self);
  FBtn.Parent := Self;
  FBtn.SetBounds(324, 78, 100, 30);
  FBtn.Caption := 'Cancelar';
  FBtn.Cancel := True;
  FBtn.OnClick := @CancelaClick;

  FTimer := TTimer.Create(Self);
  FTimer.Interval := 150;
  FTimer.OnTimer := @Tick;
  FInicio := GetTickCount64;
  FCancelaTeste := StrToIntDef(GetEnvironmentVariable('LOUVORJA_YTDLP_CANCELA_MS'), 0);
end;

{ Mensagem final (no teste automatico vai para a saida padrao) }
procedure Avisa(const texto: string; tipo: TMsgDlgType);
begin
  if GetEnvironmentVariable('LOUVORJA_AUTO_YES') = '1' then
  begin
    WriteLn('YTDLP: ', StringReplace(texto, LineEnding, ' | ', [rfReplaceAll]));
    Flush(Output);
  end
  else
    MessageDlg('Suporte ao YouTube', texto, tipo, [mbOK], 0);
end;

procedure TJanelaProgresso.Tick(Sender: TObject);
var
  tot, atu: Int64;
begin
  if FThread.Finished then
  begin
    FTimer.Enabled := False;
    ModalResult := mrOk;
    Exit;
  end;
  if (FCancelaTeste > 0) and FBtn.Enabled and
     (GetTickCount64 - FInicio > QWord(FCancelaTeste)) then
    CancelaClick(nil);
  if FThread.Etapa = 1 then
  begin
    FLbl.Caption := 'Conferindo o arquivo baixado...';
    FBarra.Style := pbstMarquee;
    Exit;
  end;
  tot := FThread.Total;
  atu := FThread.Atual;
  if tot > 0 then
  begin
    FBarra.Style := pbstNormal;
    FBarra.Max := 1000;
    FBarra.Position := Round(atu / tot * 1000);
    FLbl.Caption := Format('Baixando o yt-dlp... %.1f MB de %.1f MB',
      [atu / 1048576, tot / 1048576]);
  end
  else if atu > 0 then
    FLbl.Caption := Format('Baixando o yt-dlp... %.1f MB', [atu / 1048576]);
end;

procedure TJanelaProgresso.CancelaClick(Sender: TObject);
begin
  FBtn.Enabled := False;
  FLbl.Caption := 'Cancelando...';
  FThread.Cancela;
end;

procedure TJanelaProgresso.FechaQuery(Sender: TObject; var CanClose: Boolean);
begin
  //Fechar a janela = cancelar; so fecha de fato quando a thread terminar
  CanClose := FThread.Finished;
  if not CanClose then
    CancelaClick(nil);
end;

{ ---------------------------------------------------------------------
  Fluxo completo
  --------------------------------------------------------------------- }

function BaixaAtualizaYtDlp(const caminhoAtual: string): Boolean;
var
  situacao, versao, destino, msg, url: string;
  t: TBaixaYtDlp;
  j: TJanelaProgresso;
begin
  Result := False;
  {$IFDEF SEM_BINARIO}
  begin
    MessageDlg('Suporte ao YouTube',
      'Não há um yt-dlp pronto para baixar automaticamente para este tipo de ' +
      'computador (arquitetura do processador).' + LineEnding + LineEnding +
      'Instale o pacote "yt-dlp" pelo gerenciador de pacotes da sua distribuição.',
      mtInformation, [mbOK], 0);
    Exit;
  end;
  {$ENDIF}

  destino := CaminhoYtDlpLocal;

  //Situacao atual
  if caminhoAtual = '' then
    situacao := 'O yt-dlp não está instalado.'
  else
  begin
    versao := VersaoDoYtDlp(caminhoAtual);
    if SameFileName(ExpandFileName(caminhoAtual), ExpandFileName(destino)) then
      situacao := 'Instalado na pasta do LouvorJA'
    else
      situacao := 'Instalado no sistema';
    situacao := situacao + ':' + LineEnding + caminhoAtual + LineEnding;
    if versao <> '' then
      situacao := situacao + 'Versão: ' + versao
    else
      situacao := situacao + 'Versão: não foi possível ler (o yt-dlp não está funcionando)';
  end;

  msg := situacao + LineEnding + LineEnding +
    'O LouvorJA vai baixar a versão mais recente do yt-dlp do site oficial ' +
    '(github.com/yt-dlp) para:' + LineEnding + destino + LineEnding + LineEnding +
    'Não precisa de senha de administrador e o yt-dlp do sistema não é alterado: ' +
    'os Vídeos On-line passam a usar esta cópia.';
  if GetEnvironmentVariable('LOUVORJA_AUTO_YES') = '1' then
    Avisa('CONFIRMACAO ' + msg, mtConfirmation)
  else if QuestionDlg('Baixar/Atualizar suporte ao YouTube', msg, mtConfirmation,
       [mrYes, 'Baixar / Atualizar', 'isdefault', mrCancel, 'Cancelar'], 0) <> mrYes then
    Exit;

  url := URL_BASE + BINARIO;
  if GetEnvironmentVariable('LOUVORJA_YTDLP_URL') <> '' then
    url := GetEnvironmentVariable('LOUVORJA_YTDLP_URL');
  t := TBaixaYtDlp.Create(url, destino);
  j := TJanelaProgresso.CriaPara(t);
  try
    j.ShowModal;
    t.WaitFor;
    if t.Ok then
    begin
      Result := True;
      Avisa('Pronto! O yt-dlp foi instalado na pasta do LouvorJA.' + LineEnding +
        'Versão: ' + t.Versao, mtInformation);
    end
    else if t.Erro <> '' then
      Avisa('Não foi possível baixar o yt-dlp.' + LineEnding + LineEnding +
        'Detalhe: ' + t.Erro + LineEnding + LineEnding +
        'Verifique a conexão com a internet e tente de novo. Nada foi alterado ' +
        'no yt-dlp que já estava instalado.', mtError)
    else if GetEnvironmentVariable('LOUVORJA_AUTO_YES') = '1' then
      Avisa('CANCELADO', mtInformation);
    //Cancelado pelo usuario: sem mensagem (nada foi alterado)
    //Cancelado: sem mensagem (nada foi alterado)
  finally
    j.Free;
    t.Free;
  end;
end;

end.
