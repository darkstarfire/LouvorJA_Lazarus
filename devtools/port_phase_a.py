#!/usr/bin/env python3
"""Fase A - conversao mecanica de fmTransmitir.pas Delphi -> Lazarus/LCL."""
import re, sys, io

SRC = "/home/logan/Downloads/src/desktop/fmTransmitir.pas"
DST = "/home/logan/Downloads/src/desktop/port_lazarus/fmTransmitir.pas"

s = io.open(SRC, encoding="utf-8-sig", errors="surrogateescape").read()
orig_len = len(s)

def rep(old, new, count=1, label=""):
    global s
    n = s.count(old)
    if n == 0:
        print("FALTOU  [%s]: %r" % (label, old[:90]))
        sys.exit(1)
    if count is not None and n < count:
        print("POUCO   [%s]: esperado %d, achado %d: %r" % (label, count, n, old[:90]))
        sys.exit(1)
    s = s.replace(old, new, count if count else -1)

# ---------------------------------------------------------------- 1. modo FPC
rep("unit fmTransmitir;\n\ninterface",
    "unit fmTransmitir;\n\n{$mode objfpc}{$H+}\n\ninterface",
    label="mode")

# --------------------------------------------------- 2. uses da interface
rep("""uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, BusinessSkinForm, bsSkinBoxCtrls,
  Vcl.StdCtrls, Vcl.Mask, bsSkinCtrls, Vcl.ExtCtrls, idcontext, IdSocketHandle,
  IdCustomHTTPServer, IdBaseComponent, IdComponent, IdCustomTCPServer,
  IdHTTPServer, bsribbon, bsSkinExCtrls, Vcl.Clipbrd, bsdbctrls,
  FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Param,
  FireDAC.Stan.Error, FireDAC.DatS, FireDAC.Phys.Intf, FireDAC.DApt.Intf,
  FireDAC.Stan.Async, FireDAC.DApt, Data.DB, FireDAC.Comp.DataSet,
  FireDAC.Comp.Client;""",
"""uses
  Classes, SysUtils, Variants, Graphics, Controls, Forms, Dialogs, StdCtrls,
  ExtCtrls, Buttons, Menus, Clipbrd, LCLType,
  IdContext, IdSocketHandle, IdCustomHTTPServer, IdBaseComponent, IdComponent,
  IdCustomTCPServer, IdHTTPServer, DB, SQLdb, uMediaPlayer;""",
    label="uses interface")

# --------------------------------- 3. bloco de tipos antes de TfTransmitir
rep("""type
  TfTransmitir = class(TForm)""",
"""type
  // Interfaces de rede: antes vinham do iphlpapi/Windows; agora sao montadas
  // pelo comando 'ip' em EnumerarInterfaces (POSIX).
  TInterfaceInfo = record
    Nome: string;
    IP:   string;
  end;

  TInterfaceInfoArray = array of TInterfaceInfo;

  // Ponte de execucao na thread da interface. O FPC 3.2 nao tem procedures
  // anonimas: os corpos da API v2 viram metodos nomeados de TfTransmitir e
  // sao passados por aqui (@metodo).
  TProc = procedure of object;

  TfTransmitir = class(TForm)""",
    label="type block")

# ---------------------------------------- 4. campos extras no private
rep("""  private
    { Private declarations }""",
"""  private
    { Private declarations }
    // Janela de escolha da interface de rede (substitui o TrackPopupMenu do
    // Windows) e a lista correspondente, para o OnClick achar o IP certo.
    FMenuRede: TPopupMenu;
    FItensRede: TInterfaceInfoArray;

    // Limite de bytes do download externo, aplicado pelo OnWork (antes
    // INTERNET_FLAG_NO_READ + lpBytesAvailable no WinInet).
    FDownloadLimite: Int64;""",
    label="private fields")

# ...e os metodos novos depois de todas as fields existentes
rep("""    function DownloadExternalSlja(const AUrl, ADest: string;
      MaxBytes: Int64): Boolean;""",
"""    function DownloadExternalSlja(const AUrl, ADest: string;
      MaxBytes: Int64): Boolean;
    procedure DownloadWork(ASender: TObject; AWorkMode: TWorkMode;
      AWorkCount: Int64);
    procedure btIPRedeItemClick(Sender: TObject);""",
    label="private methods")

# --------------------------------------------- 5. tipos dos campos do form
# (so dentro da declaracao da classe; conversao igual a do LFM)
m = re.search(r"(  TfTransmitir = class\(TForm\)\n)(.*?)(\n  private\n)", s, re.S)
if not m:
    print("FALTOU  [class decl]")
    sys.exit(1)
head, body, tail = m.group(1), m.group(2), m.group(3)

# remove campos descartados
n_del = 0
lines = body.split("\n")
kept = []
for ln in lines:
    if re.search(r":\s*TbsBusinessSkinForm\s*;", ln) or \
       re.search(r":\s*TbsRibbonDivider\s*;", ln) or \
       re.search(r":\s*TbsSkinExDivider\s*;", ln):
        n_del += 1
        continue
    kept.append(ln)
body = "\n".join(kept)
print("  campos removidos (bsSkinForm/ribbon/divider):", n_del)

TYPE_MAP = [
    ("TbsSkinSpeedButton", "TSpeedButton"),
    ("TbsSkinStdLabel",    "TLabel"),
    ("TbsSkinLinkLabel",   "TLabel"),
    ("TbsSkinLabel",       "TLabel"),
    ("TbsSkinNumericEdit", "TEdit"),
    ("TbsSkinEdit",        "TEdit"),
    ("TbsSkinCheckBox",    "TCheckBox"),
    ("TbsSkinButton",      "TButton"),
    ("TbsSkinPanel",       "TPanel"),
    ("TbsSkinBoxPanel",    "TPanel"),
    ("TGridPanel",         "TPanel"),
    ("TFDQuery",           "TSQLQuery"),
]
# longest-first p/ nao mapear sub-string
for a, b in sorted(TYPE_MAP, key=lambda t: -len(t[0])):
    body, n = re.subn(r"\b" + a + r"\b", b, body)
    if n:
        print("  %-22s -> %-14s x%d" % (a, b, n))

# so pode sobrar tipo valido
for mm in re.finditer(r":\s*(\w+);", body):
    t = mm.group(1)
    if t.startswith("Tbs") or t.startswith("TFD") or t in ("TGridPanel",):
        print("TIPO INESPERADO no form:", t)
        sys.exit(1)

s = s[:m.start(2)] + body + s[m.end(2):]

# ------------------------------------------------- 6. $R *.dfm -> *.lfm
rep("{$R *.dfm}", "{$R *.lfm}", label="$R")

# ------------------------------------------------- 7. uses da implementation
rep("""uses
  fmMusica, fmMenu, fmQRCode, dmComponentes, fmMonitorSorteio, fmVideoOn, Vcl.MPlayer,
  System.SyncObjs, System.StrUtils, System.IOUtils, System.Hash, IdURI, IdGlobal,
  IdStack, Winapi.WinInet;""",
"""uses
  fmStubs, fmQRCode, dmComponentes, SyncObjs, StrUtils, IdURI, IdGlobal, IdStack,
  IdHTTP, md5, Process, Types, IdSSLOpenSSL;""",
    label="uses implementation")

# ------------------------ 8. helpers de plataforma logo apos o uses impl.
rep("""uses
  fmStubs, fmQRCode, dmComponentes, SyncObjs, StrUtils, IdURI, IdGlobal, IdStack,
  IdHTTP, md5, Process, Types, IdSSLOpenSSL;""",
"""uses
  fmStubs, fmQRCode, dmComponentes, SyncObjs, StrUtils, IdURI, IdGlobal, IdStack,
  IdHTTP, md5, Process, Types, IdSSLOpenSSL;

// ---------------------------------------------------------------------------
// Auxiliares de plataforma: substituem as APIs de Windows que nao existem em
// Linux (TFile, THashMD5, WinInet, keybd_event, SetForegroundWindow).
// ---------------------------------------------------------------------------

// Ponto de extensao para trazer a janela para frente (SetForegroundWindow no
// Windows). No Linux a sintese de foco ainda nao existe: o comando /api/keyboard
// e /api/media continuam funcionando, mas sem roubar o foco do gerenciador.
// TODO: XCB/Wayland quando o restante do UI estiver portado.
procedure TrazParaFrente(AHandle: THandle);
begin
  // no-op
end;

// Sintese de teclado (keybd_event no Windows). No Linux ainda nao envia a
// tecla; usa xdotool quando houver display. TODO.
procedure EnviaTecla(tecla: Integer);
begin
  // no-op
end;

// Le arquivo como bytes crus - equivalente a TFile.ReadAllText UTF-8 (o
// decoder do LCL/Indy nao serve: preciso do conteudo exato do disco).
function LeArquivoUtf8(const caminho: string): string;
var
  f: TFileStream;
begin
  Result := '';
  if not FileExists(caminho) then
    Exit;
  f := TFileStream.Create(caminho, fmOpenRead or fmShareDenyNone);
  try
    SetLength(Result, f.Size);
    if f.Size > 0 then
      f.ReadBuffer(Result[1], f.Size);
  finally
    f.Free;
  end;
end;""",
    label="helpers")

# ------------------------------------------------------- 9. hash -> unit md5
rep("LowerCase(THashMD5.GetHashString(AUrl))",
    "LowerCase(MD5Print(MD5String(AUrl)))",
    label="md5")

# --------------------------------------------------- 10. TFile.ReadAllText
rep("conteudo := TFile.ReadAllText(caminho, TEncoding.UTF8);",
    "conteudo := LeArquivoUtf8(caminho);",
    label="ReadAllText")

# --------------------------------------------------- 11. SetForegroundWindow
s, n = re.subn(r"\bSetForegroundWindow\(", "TrazParaFrente(", s)
print("  SetForegroundWindow -> TrazParaFrente x%d" % n)

# -------------------------------------------------------- 12. keybd_event
s, n = re.subn(
    r"[ \t]*keybd_event\((keyCode|tecla), 0, 0, 0\);\r?\n"
    r"[ \t]*keybd_event\(\1, 0, KEYEVENTF_KEYUP, 0\);",
    lambda mo: " " * (len(mo.group(0)) - len(mo.group(0).lstrip())) +
               "EnviaTecla(%s);" % mo.group(1),
    s)
print("  keybd_event pares -> EnviaTecla x%d" % n)

# --------------------------------------- 13. bloco iphlpapi -> POSIX 'ip'
start = s.find("// ── Enumeração de interfaces de rede (iphlpapi)")
if start < 0:
    print("FALTOU  [marcador iphlpapi]")
    sys.exit(1)
endmark = "procedure TfTransmitir.bsSkinButton2Click"
end = s.find(endmark)
if end < 0:
    print("FALTOU  [fim do bloco iphlpapi]")
    sys.exit(1)
# volta ao comentario que separa as funcoes (linhas de "───" antes do handler)
sep = s.rfind("// ──", start, end)
if sep < 0:
    print("FALTOU  [separador pos EnumerarInterfaces]")
    sys.exit(1)

new_block = """// ── Enumeração de interfaces de rede (POSIX: comando ip) ─────────────────────

// Retorna as interfaces IPv4 ativas (nome + IP). Array vazio em qualquer
// falha ou ausência de interfaces — o chamador trata caindo no GetIP.
function EnumerarInterfaces: TInterfaceInfoArray;
var
  proc: TProcess;
  linhas: TStringList;
  partes: TStringList;
  I: Integer;
  nome, ip: string;
begin
  Result := nil;
  proc := TProcess.Create(nil);
  linhas := TStringList.Create;
  partes := TStringList.Create;
  try
    try
      proc.Executable := 'ip';
      proc.Parameters.Add('-o');
      proc.Parameters.Add('-4');
      proc.Parameters.Add('addr');
      proc.Parameters.Add('show');
      proc.Options := [poUsePipes, poWaitOnExit];
      proc.Execute;
      linhas.LoadFromStream(proc.Output);
    except
      Exit;
    end;
    for I := 0 to linhas.Count - 1 do
    begin
      partes.Clear;
      ExtractStrings([' ', #9], [], PChar(linhas[I]), partes);
      // Formato: "2: eth0    inet 192.168.1.5/24 brd 0.0.0.0 scope global ..."
      if partes.Count < 4 then
        Continue;
      if partes[2] <> 'inet' then
        Continue;
      nome := partes[1];
      ip := partes[3];
      if (nome <> '') and (nome[Length(nome)] = ':') then
        Delete(nome, Length(nome), 1);
      if Pos('/', ip) > 0 then
        Delete(ip, Pos('/', ip), MaxInt);
      // loopback e link-local fora: nao servem para o navegador do celular
      if (ip = '') or (Copy(ip, 1, 4) = '127.') or
         (Copy(ip, 1, 8) = '169.254.') then
        Continue;
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)].Nome := nome;
      Result[High(Result)].IP := ip;
    end;
  finally
    partes.Free;
    linhas.Free;
    proc.Free;
  end;
end;

"""
s = s[:start] + new_block + s[sep:]
print("  bloco iphlpapi -> POSIX")

# ------------------------------------------------ 14. btIPRedeClick + item
m = re.search(
    r"procedure TfTransmitir\.btIPRedeClick\(Sender: TObject\);\r?\n"
    r"var.*?\nend;\r?\n\r?\n",
    s, re.S)
if not m:
    print("FALTOU  [btIPRedeClick]")
    sys.exit(1)

new_click = """procedure TfTransmitir.btIPRedeClick(Sender: TObject);
var
  Interfaces: TInterfaceInfoArray;
  I: Integer;
  item: TMenuItem;
  Ponto: TPoint;
begin
  Interfaces := EnumerarInterfaces;
  if Length(Interfaces) = 0 then
  begin
    seSrvUrl.Text := fmIndex.GetIP;
    Exit;
  end;

  // Menu do LCL no lugar do TrackPopupMenu do Windows: lista as interfaces e
  // leva o IP escolhido para seSrvUrl.
  if FMenuRede = nil then
    FMenuRede := TPopupMenu.Create(Self);
  FMenuRede.Items.Clear;
  FItensRede := Interfaces;
  for I := 0 to High(Interfaces) do
  begin
    item := TMenuItem.Create(FMenuRede);
    item.Caption := Interfaces[I].Nome + ' – ' + Interfaces[I].IP;
    item.Tag := I;
    item.OnClick := @btIPRedeItemClick;
    FMenuRede.Items.Add(item);
  end;
  Ponto := btIPRede.ClientToScreen(Point(0, btIPRede.Height));
  FMenuRede.PopUp(Ponto.X, Ponto.Y);
end;

procedure TfTransmitir.btIPRedeItemClick(Sender: TObject);
begin
  if (Sender is TMenuItem) and (TMenuItem(Sender).Tag >= 0) and
     (TMenuItem(Sender).Tag <= High(FItensRede)) then
    seSrvUrl.Text := FItensRede[TMenuItem(Sender).Tag].IP;
end;

"""
s = s[:m.start()] + new_click + s[m.end():]
print("  btIPRedeClick reescrito (menu LCL)")

# ----------------------------------------- 15. remove atribuicoes .URL (LCL
# TLabel nao tem .URL; so existem escritas, nunca leituras)
s, n = re.subn(r"[ \t]*lblLink(?:Mus1|Mus2|Bib1)?\.URL := \w+\.Caption;\r?\n", "", s)
print("  .URL removido x%d" % n)

# ---------------------------------- 16. btQRCodeClick: checagens de classe
rep("""  for i := 0 to painel.ControlCount - 1 do
  begin
    if (painel.Controls[i] is TbsSkinLinkLabel) then
      endereco := TbsSkinLinkLabel(painel.Controls[i]).Caption
    //O rótulo à esquerda diz de que link se trata: "Controle Remoto", "Link -
    //Transmissão" e assim por diante
    else if (painel.Controls[i] is TbsSkinLabel) then
      descricao := TbsSkinLabel(painel.Controls[i]).Caption;
  end;""",
"""  for i := 0 to painel.ControlCount - 1 do
    if (painel.Controls[i] is TLabel) then
      //lblLink* guarda o endereco; bsSkinLabel* diz de que link se trata.
      //A distincao vira por nome porque viraram TLabel os dois.
      if Copy(painel.Controls[i].Name, 1, 7) = 'lblLink' then
        endereco := TLabel(painel.Controls[i]).Caption
      else
        descricao := TLabel(painel.Controls[i]).Caption;""",
    label="btQRCodeClick")

# ------------------------------------- 17. atribuicao de metodo exige @ (FPC)
rep("IdHTTPServer1.OnCommandOther := IdHTTPServer1CommandOther;",
    "IdHTTPServer1.OnCommandOther := @IdHTTPServer1CommandOther;",
    label="@OnCommandOther")
rep("IdHTTPServer1.OnParseAuthentication := IdHTTPServer1ParseAuthentication;",
    "IdHTTPServer1.OnParseAuthentication := @IdHTTPServer1ParseAuthentication;",
    label="@OnParseAuthentication")

# ------------------------------- 18. DownloadExternalSlja: WinInet -> Indy
m = re.search(
    r"function TfTransmitir\.DownloadExternalSlja\(const AUrl, ADest: string;\r?\n"
    r"  MaxBytes: Int64\): Boolean;\r?\n.*?^end;\r?\n",
    s, re.S | re.M)
if not m:
    print("FALTOU  [DownloadExternalSlja]")
    sys.exit(1)

new_dl = """function TfTransmitir.DownloadExternalSlja(const AUrl, ADest: string;
  MaxBytes: Int64): Boolean;
var
  http: TIdHTTP;
  st: TMemoryStream;
begin
  Result := False;
  if (Trim(AUrl) = '') or (Trim(ADest) = '') or (MaxBytes <= 0) then
    Exit;

  http := TIdHTTP.Create(nil);
  st := TMemoryStream.Create;
  try
    try
      // Sem seguir redirects: o hop final passaria por fora de
      // IsAllowedExternalSljaUrl (contrato identico a
      // INTERNET_FLAG_NO_AUTO_REDIRECT - o padrao do Indy e False).
      http.HandleRedirects := False;
      if SameText(Copy(AUrl, 1, 6), 'https:') then
        http.IOHandler := TIdSSLIOHandlerSocketOpenSSL.Create(http);
      FDownloadLimite := MaxBytes;
      http.OnWork := @DownloadWork;
      http.Get(AUrl, st);
    except
      Exit;   // qualquer erro (HTTP >= 400, limite estourado, rede) => False
    end;
    if (st.Size <= 0) or (st.Size > MaxBytes) then
    begin
      if FileExists(ADest) then
        DeleteFile(ADest);
      Exit;
    end;
    st.SaveToFile(ADest);
    Result := True;
  finally
    st.Free;
    http.Free;
  end;
end;

procedure TfTransmitir.DownloadWork(ASender: TObject; AWorkMode: TWorkMode;
  AWorkCount: Int64);
begin
  if (AWorkMode = wmRead) and (AWorkCount > FDownloadLimite) then
    raise Exception.Create('download excede o limite de bytes');
end;

"""
s = s[:m.start()] + new_dl + s[m.end():]
print("  DownloadExternalSlja -> TIdHTTP + OnWork cap")

# ----------------------------- 19. queries locais TFDQuery -> SQLdb
s, n = re.subn(r"\bTArray<string>", "array of string", s)
print("  TArray<string> -> array of string x%d" % n)

s, n = re.subn(r"\bTFDQuery\b", "TSQLQuery", s)
print("  TFDQuery -> TSQLQuery x%d" % n)

# consulta.Connection := DM.ADO  ->  Database + Transaction (SQLdb exige os dois)
s, n = re.subn(
    r"(?m)^([ \t]*)consulta\.Connection := DM\.ADO;$",
    r"\1consulta.Database := DM.ADO;\n\1consulta.Transaction := DM.trDados;",
    s)
print("  consulta.Connection -> Database+Transaction x%d" % n)


# ------------------------------------------------------------ verificacoes
for pat, why in [
    (r"\bWinapi\.", "Winapi"),
    (r"\bVcl\.", "Vcl."),
    (r"\bSystem\.", "System."),
    (r"\bFireDAC\.", "FireDAC"),
    (r"\bTbs\w+", "Tbs*"),
    (r"\bTFD\w+", "TFD*"),
    (r"\bkeybd_event\b", "keybd_event"),
    (r"\bSetForegroundWindow\b", "SetForegroundWindow"),
    (r"\bTHash\w+", "THash"),
    (r"\bTFile\.", "TFile"),
    (r"\biphlpapi\b|GetAdaptersInfo|TIPAdapterInfo|TIPAddrString", "iphlpapi"),
    (r"\bWinInet\b|InternetOpen|HttpQueryInfo|HINTERNET", "WinInet"),
    (r"\bTArray<", "TArray<>"),
    (r"\bTrackPopupMenu\b", "TrackPopupMenu"),
    (r"AnonymousThread", "CreateAnonymousThread"),
    (r"\bTMediaPlayer\b(?!\s*=)", "TMediaPlayer (uMediaPlayer)",
    ),
]:
    hits = re.findall(pat, s)
    if hits:
        print("RESTA %s: %d  ex: %r" % (why, len(hits), hits[0]))

io.open(DST, "w", encoding="utf-8", errors="surrogateescape").write(s)
print("OK %s  (%d -> %d bytes)" % (DST, orig_len, len(s)))
