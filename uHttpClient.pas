unit uHttpClient;

{$mode objfpc}{$H+}

{ HTTP(S) via TFPHTTPClient (OpenSSL 3 do sistema). O Indy desta build so
  carrega libssl 1.0.x (32-bit no Slackware) e falha com EIdOSSLCouldNotLoad
  SSLLibrary em qualquer https. TFPHTTPClient+opensslsockets resolve. }

interface

uses
  Classes, SysUtils;

type
  { Chamado pela thread principal enquanto a requisicao anda numa thread
    auxiliar: recebido/total em bytes (total = -1 se o servidor nao informou).
    Quem liga e a janela de progresso (DM.progressDialog): ela atualiza a
    barra e atende a pintura, sem entrada do usuario. }
  THttpEsperando = procedure(const recebido, total: Int64) of object;

var
  { nil (padrao): requisicao sincrona, como sempre foi. Ligado: so as
    chamadas feitas na thread principal passam a rodar numa thread auxiliar
    (as do uBaixaCatalogo, que ja estao numa thread, nao mudam). }
  HttpEsperando: THttpEsperando = nil;

function HttpGet(const url: string; const apiToken: string = '';
  tentativas: Integer = 2): string;
function HttpPostForm(const url: string; formData: TStrings;
  const apiToken: string = ''; tentativas: Integer = 2): string;
{ GET unica, sem nova tentativa, com limite de tempo (conexao e leitura).
  Serve a consultas que nao podem prender o programa (ex.: versao publicada
  no GitHub). Se a rede travar, levanta excecao depois de timeoutMs. }
function HttpGetLimite(const url, apiToken: string; timeoutMs: Integer): string;

implementation

uses
  fphttpclient, opensslsockets;

procedure AplicaToken(http: TFPHTTPClient; const apiToken: string);
begin
  if (apiToken <> '') then
    http.AddHeader('Api-Token', apiToken);
  http.AddHeader('User-Agent', 'Mozilla/3.0 (compatible; Indy Library)');
  http.AllowRedirect := True;
end;

type
  { Uma requisicao (GET ou POST de formulario) com as tentativas. Roda direto
    (Executa) ou numa thread (TRequisicaoThread). }
  TRequisicao = class
  public
    Url, Token: string;
    Form: TStrings;
    Tentativas: Integer;
    TimeoutMs: Integer; { 0 = padrao do TFPHTTPClient (sem limite) }
    Resposta: string;
    Erro: string;
    Falhou: Boolean;
    { Escritos pela thread auxiliar, lidos pela principal so para a barra:
      um valor velho por uma volta do laco nao faz mal. }
    Recebido, Total: Int64;
    procedure Recebendo(Sender: TObject; const ContentLength,
      CurrentPos: Int64);
    procedure Executa;
  end;

  TRequisicaoThread = class(TThread)
  private
    FReq: TRequisicao;
  protected
    procedure Execute; override;
  public
    constructor Create(req: TRequisicao);
  end;

procedure TRequisicao.Recebendo(Sender: TObject; const ContentLength,
  CurrentPos: Int64);
begin
  Total := ContentLength;
  Recebido := CurrentPos;
end;

procedure TRequisicao.Executa;
var
  http: TFPHTTPClient;
  resp: TStringStream;
  i: Integer;
begin
  if (Tentativas < 1) then
    Tentativas := 1;
  http := TFPHTTPClient.Create(nil);
  resp := TStringStream.Create('');
  try
    AplicaToken(http, Token);
    if (TimeoutMs > 0) then
    begin
      http.ConnectTimeout := TimeoutMs;
      http.IOTimeout := TimeoutMs;
    end;
    http.OnDataReceived := @Recebendo;
    for i := 1 to Tentativas do
    begin
      try
        resp.Clear;
        if Assigned(Form) then
          http.FormPost(Url, Form, resp)
        else
          http.Get(Url, resp);
        Resposta := resp.DataString;
        Exit;
      except
        on E: Exception do
        begin
          if (i = Tentativas) then
            raise;
          Sleep(2000);
        end;
      end;
    end;
  finally
    resp.Free;
    http.Free;
  end;
end;

constructor TRequisicaoThread.Create(req: TRequisicao);
begin
  FReq := req;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TRequisicaoThread.Execute;
begin
  try
    FReq.Executa;
  except
    on E: Exception do
    begin
      FReq.Falhou := True;
      FReq.Erro := E.Message;
    end;
  end;
end;

{ Com a janela de progresso aberta, a rede vai para uma thread auxiliar e a
  principal fica chamando HttpEsperando (barra, pintura e temporizadores) ate
  ela terminar. O erro volta como excecao na thread principal, com a mesma
  mensagem, para os "except" de quem chamou continuarem iguais. }
function Requisita(const url, apiToken: string; formData: TStrings;
  tentativas, timeoutMs: Integer): string;
var
  req: TRequisicao;
  th: TRequisicaoThread;
begin
  req := TRequisicao.Create;
  try
    req.Url := url;
    req.Token := apiToken;
    req.Form := formData;
    req.Tentativas := tentativas;
    req.TimeoutMs := timeoutMs;
    req.Total := -1;

    if Assigned(HttpEsperando) and (GetCurrentThreadId = MainThreadID) then
    begin
      th := TRequisicaoThread.Create(req);
      try
        while not th.Finished do
        begin
          HttpEsperando(req.Recebido, req.Total);
          Sleep(15);
        end;
        th.WaitFor;
      finally
        th.Free;
      end;
      HttpEsperando(req.Recebido, req.Total);
      if req.Falhou then
        raise Exception.Create(req.Erro);
    end
    else
      req.Executa;

    Result := req.Resposta;
  finally
    req.Free;
  end;
end;

function HttpGet(const url: string; const apiToken: string;
  tentativas: Integer): string;
begin
  Result := Requisita(url, apiToken, nil, tentativas, 0);
end;

function HttpPostForm(const url: string; formData: TStrings;
  const apiToken: string; tentativas: Integer): string;
begin
  Result := Requisita(url, apiToken, formData, tentativas, 0);
end;

function HttpGetLimite(const url, apiToken: string; timeoutMs: Integer): string;
begin
  Result := Requisita(url, apiToken, nil, 1, timeoutMs);
end;

end.
