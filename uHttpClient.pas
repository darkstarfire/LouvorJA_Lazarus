unit uHttpClient;

{$mode objfpc}{$H+}

{ HTTP(S) via TFPHTTPClient (OpenSSL 3 do sistema). O Indy desta build so
  carrega libssl 1.0.x (32-bit no Slackware) e falha com EIdOSSLCouldNotLoad
  SSLLibrary em qualquer https. TFPHTTPClient+opensslsockets resolve. }

interface

uses
  Classes, SysUtils;

function HttpGet(const url: string; const apiToken: string = '';
  tentativas: Integer = 2): string;
function HttpPostForm(const url: string; formData: TStrings;
  const apiToken: string = ''; tentativas: Integer = 2): string;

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

function HttpGet(const url: string; const apiToken: string;
  tentativas: Integer): string;
var
  http: TFPHTTPClient;
  i: Integer;
begin
  Result := '';
  if (tentativas < 1) then
    tentativas := 1;
  http := TFPHTTPClient.Create(nil);
  try
    AplicaToken(http, apiToken);
    for i := 1 to tentativas do
    begin
      try
        Result := http.Get(url);
        Exit;
      except
        on E: Exception do
        begin
          if (i = tentativas) then
            raise;
          Sleep(2000);
        end;
      end;
    end;
  finally
    http.Free;
  end;
end;

function HttpPostForm(const url: string; formData: TStrings;
  const apiToken: string; tentativas: Integer): string;
var
  http: TFPHTTPClient;
  i: Integer;
  resp: TStringStream;
begin
  Result := '';
  if (tentativas < 1) then
    tentativas := 1;
  http := TFPHTTPClient.Create(nil);
  resp := TStringStream.Create('');
  try
    AplicaToken(http, apiToken);
    for i := 1 to tentativas do
    begin
      try
        resp.Clear;
        http.FormPost(url, formData, resp);
        Result := resp.DataString;
        Exit;
      except
        on E: Exception do
        begin
          if (i = tentativas) then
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

end.
