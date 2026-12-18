unit uVersaoPublicada;

{$mode objfpc}{$H+}

{ Versao publicada do PROGRAMA para o port Linux: consulta os Releases do
  repositorio no GitHub (darkstarfire/LouvorJA_Lazarus).

  No Windows a versao vem do parametro <lang>_version do servidor do
  upstream e o aviso baixa o instalador .exe. No Linux nao ha .exe: o aviso
  abre a pagina do release no navegador (ver fmMenu / fmNovaVersao).

  Por que /releases e nao /releases/latest: a API de "latest" ignora os
  pre-releases e responde 404 quando so existe pre-release publicado (caso
  atual: v27.2.0-beta.1). A lista /releases traz os mais recentes primeiro;
  usa-se o primeiro que nao seja rascunho.

  Nada aqui levanta excecao para quem chama: rede fora, limite de taxa do
  GitHub (HTTP 403), resposta invalida ou ausencia de releases voltam como
  Result False (erro preenchido quando houve falha; vazio quando simplesmente
  nao ha release). }

interface

type
  TVersaoPublicada = record
    Tag: string;     { tag como publicada, ex.: v27.2.0-beta.1 }
    Versao: string;  { normalizada no formato do VersaoExe: 27.2.0.0 }
    Url: string;     { pagina do release (html_url) }
  end;

{ Consulta a lista de releases, com limite de tempo (timeoutMs) para a
  conexao e para a leitura. Quem chama deve estar com a janela de progresso
  aberta (o fmMenu faz isso): assim a rede roda na thread auxiliar do
  uHttpClient e a interface continua respondendo. }
function ConsultaUltimaRelease(timeoutMs: Integer;
  out info: TVersaoPublicada; out erro: string): Boolean;

{ Converte uma tag (v27.2.0-beta.1, 27.2, 27.2.0.1...) para o formato de quatro
  partes numericas do VersaoExe. Falso se a tag nao tiver 2 a 4 numeros. }
function NormalizaVersaoTag(const tag: string; out versao: string): Boolean;

{ Le o JSON de /releases e escolhe o primeiro release nao rascunho com tag
  valida. Falso sem erro se nao houver nenhum; falso com erro se o JSON
  nao for uma lista. }
function ExtraiRelease(const json: string; out info: TVersaoPublicada;
  out erro: string): Boolean;

implementation

uses
  SysUtils, fpjson, jsonparser, uHttpClient;

const
  URL_RELEASES = 'https://api.github.com/repos/darkstarfire/LouvorJA_Lazarus/releases?per_page=5';

function NormalizaVersaoTag(const tag: string; out versao: string): Boolean;
var
  t, parte: string;
  p, v, n: Integer;
  nums: array[0..3] of Integer;
begin
  Result := False;
  versao := '';
  t := Trim(tag);
  if (t <> '') and ((t[1] = 'v') or (t[1] = 'V')) then
    Delete(t, 1, 1);
  p := Pos('-', t);
  if p > 0 then
    t := Copy(t, 1, p - 1);
  p := Pos('+', t);
  if p > 0 then
    t := Copy(t, 1, p - 1);

  n := 0;
  while (t <> '') do
  begin
    p := Pos('.', t);
    if p > 0 then
    begin
      parte := Copy(t, 1, p - 1);
      Delete(t, 1, p);
    end
    else
    begin
      parte := t;
      t := '';
    end;
    if (n > 3) or (not TryStrToInt(parte, v)) or (v < 0) then
      Exit;
    nums[n] := v;
    Inc(n);
  end;
  if n < 2 then
    Exit;
  for p := n to 3 do
    nums[p] := 0;
  versao := IntToStr(nums[0]) + '.' + IntToStr(nums[1]) + '.' +
    IntToStr(nums[2]) + '.' + IntToStr(nums[3]);
  Result := True;
end;

function ExtraiRelease(const json: string; out info: TVersaoPublicada;
  out erro: string): Boolean;
var
  dados: TJSONData;
  lista: TJSONArray;
  item: TJSONObject;
  i: Integer;
  tag, versao: string;
begin
  Result := False;
  erro := '';
  info.Tag := '';
  info.Versao := '';
  info.Url := '';
  dados := nil;
  try
    try
      dados := GetJSON(json);
    except
      on E: Exception do
      begin
        erro := 'JSON invalido: ' + E.Message;
        Exit;
      end;
    end;
    if (dados = nil) or (dados.JSONType <> jtArray) then
    begin
      erro := 'resposta de releases fora do formato esperado';
      Exit;
    end;

    lista := TJSONArray(dados);
    for i := 0 to lista.Count - 1 do
    begin
      if lista.Items[i].JSONType <> jtObject then
        Continue;
      item := TJSONObject(lista.Items[i]);
      if item.Get('draft', False) then
        Continue;
      tag := item.Get('tag_name', '');
      if not NormalizaVersaoTag(tag, versao) then
        Continue;
      info.Tag := tag;
      info.Versao := versao;
      info.Url := item.Get('html_url', '');
      Result := True;
      Exit;
    end;
  finally
    dados.Free;
  end;
end;

function ConsultaUltimaRelease(timeoutMs: Integer;
  out info: TVersaoPublicada; out erro: string): Boolean;
var
  resposta: string;
begin
  Result := False;
  erro := '';
  info.Tag := '';
  info.Versao := '';
  info.Url := '';
  try
    resposta := HttpGetLimite(URL_RELEASES, '', timeoutMs);
  except
    on E: Exception do
    begin
      erro := E.Message;
      Exit;
    end;
  end;
  Result := ExtraiRelease(resposta, info, erro);
end;

end.
