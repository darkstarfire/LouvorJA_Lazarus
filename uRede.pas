unit uRede;

{$mode objfpc}{$H+}

{ Verificacao real de conexao com a internet (Linux/Unix), no lugar do
  InternetGetConnectedState do WinINet, que no port respondia sempre True.

  1. Sem rota padrao (IPv4 em /proc/net/route, IPv6 em /proc/net/ipv6_route)
     nao ha internet: responde na hora, sem trafego de rede.
  2. Com rota, tenta abrir uma conexao TCP para alguns IPs publicos na porta
     443, direto pelo IP (sem DNS: a resolucao de nomes pode travar varios
     segundos quando a rede cai). Cada tentativa usa connect nao bloqueante
     com limite de tempo, entao a interface nao trava mais que TimeoutMs.

  Basta uma tentativa dar certo. O "conectado" fica guardado por alguns
  segundos para chamadas seguidas nao repetirem o teste. }

interface

function TemConexaoInternet(TimeoutMs: Integer = 1500): Boolean;

implementation

uses
  SysUtils, Classes, BaseUnix, Unix, Sockets;

const
  VALIDADE_CACHE_MS = 10000;
  { Cloudflare, Google e Quad9: qualquer um basta }
  DESTINOS: array[0..2] of string = ('1.1.1.1', '8.8.8.8', '9.9.9.9');

var
  FUltimoTeste: QWord = 0;
  FUltimoResultado: Boolean = False;

function TemRotaPadrao: Boolean;
var
  sl: TStringList;
  i: Integer;
  campos: TStringArray;
begin
  { Sem /proc (outro Unix): nao da para saber, segue para o teste TCP }
  if not FileExists('/proc/net/route') then
    Exit(True);
  Result := False;
  sl := TStringList.Create;
  try
    try
      sl.LoadFromFile('/proc/net/route');
      { Iface Destination Gateway ... : destino 00000000 = rota padrao }
      for i := 1 to sl.Count - 1 do
      begin
        campos := sl[i].Split([#9, ' '], TStringSplitOptions.ExcludeEmpty);
        if (Length(campos) > 1) and (campos[1] = '00000000') then
          Exit(True);
      end;
      if FileExists('/proc/net/ipv6_route') then
      begin
        sl.LoadFromFile('/proc/net/ipv6_route');
        { destino ::/0 (32 zeros, prefixo 00) fora da interface lo }
        for i := 0 to sl.Count - 1 do
        begin
          campos := sl[i].Split([' '], TStringSplitOptions.ExcludeEmpty);
          if (Length(campos) >= 10) and
             (campos[0] = StringOfChar('0', 32)) and (campos[1] = '00') and
             (campos[9] <> 'lo') then
            Exit(True);
        end;
      end;
    except
      Result := True;
    end;
  finally
    sl.Free;
  end;
end;

function ConectaTcp(const ip: string; porta: Word; timeoutMs: Integer): Boolean;
var
  s: LongInt;
  addr: TInetSockAddr;
  fds: TFDSet;
  tv: TTimeVal;
  erro: LongInt;
  tam: TSockLen;
  flags: LongInt;
begin
  Result := False;
  s := fpSocket(AF_INET, SOCK_STREAM, 0);
  if s < 0 then Exit;
  try
    flags := FpFcntl(s, F_GETFL, 0);
    FpFcntl(s, F_SETFL, flags or O_NONBLOCK);

    FillChar(addr, SizeOf(addr), 0);
    addr.sin_family := AF_INET;
    addr.sin_port := htons(porta);
    addr.sin_addr := StrToNetAddr(ip);

    if fpConnect(s, @addr, SizeOf(addr)) = 0 then
      Exit(True);
    if (SocketError <> ESysEINPROGRESS) and (SocketError <> ESysEAGAIN) then
      Exit;

    fpFD_ZERO(fds);
    fpFD_SET(s, fds);
    tv.tv_sec := timeoutMs div 1000;
    tv.tv_usec := (timeoutMs mod 1000) * 1000;
    if fpSelect(s + 1, nil, @fds, nil, @tv) <= 0 then
      Exit;

    erro := 0;
    tam := SizeOf(erro);
    if fpGetSockOpt(s, SOL_SOCKET, SO_ERROR, @erro, @tam) <> 0 then
      Exit;
    Result := erro = 0;
  finally
    CloseSocket(s);
  end;
end;

function TemConexaoInternet(TimeoutMs: Integer): Boolean;
var
  i, porTentativa: Integer;
begin
  if (FUltimoTeste <> 0) and (GetTickCount64 - FUltimoTeste < VALIDADE_CACHE_MS) then
    Exit(FUltimoResultado);

  Result := False;
  if TemRotaPadrao then
  begin
    porTentativa := TimeoutMs div Length(DESTINOS);
    if porTentativa < 200 then
      porTentativa := 200;
    for i := 0 to High(DESTINOS) do
      if ConectaTcp(DESTINOS[i], 443, porTentativa) then
      begin
        Result := True;
        Break;
      end;
  end;

  { So guarda o "conectado": sem conexao, o proximo pedido testa de novo
    (a rede pode ter voltado). }
  FUltimoResultado := Result;
  if Result then
    FUltimoTeste := GetTickCount64
  else
    FUltimoTeste := 0;
end;

end.
