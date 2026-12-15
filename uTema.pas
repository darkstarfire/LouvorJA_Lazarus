unit uTema;

{ Tema da interface (estilo Qt) do LouvorJA.

  Opcoes (menu do programa > Opcoes > "Tema da interface"):
  - 'padrao'  : estilo Fusion + paleta clara propria (AplicaPaleta). E o
                visual fixo do port, igual em qualquer desktop.
  - 'kvantum' : estilo "kvantum" do Qt (plugin libkvantum.so do Qt6). O tema
                Kvantum usado e o escolhido no Kvantum Manager do usuario
                (~/.config/Kvantum/kvantum.kvconfig). A paleta propria NAO e
                aplicada: o Kvantum traz a dele, e sobrepor a paleta clara
                misturaria as cores dos dois.
  - 'sistema' : nem estilo nem paleta do LouvorJA: o Qt usa o tema do
                desktop (no KDE, o estilo e o esquema de cores escolhidos nas
                Configuracoes do Sistema, inclusive os escuros). Os textos
                seguem legiveis pela verificacao de contraste (uContraste).
  Fallback: se o plugin kvantum nao existir (QStyleFactory nao lista
  'kvantum' ou o create devolve nil), usa o 'padrao' sem erro.

  A escolha fica em <dados>/interface.ja ([Interface] Tema=...), um arquivo
  proprio: o tema e aplicado no .lpr, ANTES do fIniciando, quando o idioma
  (que da nome ao config<LANG>.ja) e o dir_dados do fmIndex ainda nao
  existem. A troca vale no proximo inicio (o LCL e o uContraste ja leram as
  cores do tema atual; trocar o estilo com as janelas abertas deixa partes
  com cores velhas), por isso a opcao oferece reiniciar.

  LOUVORJA_TEMA (testes) continua tendo prioridade: sistema | escuro |
  padrao | kvantum. }

{$mode objfpc}{$H+}

interface

const
  TEMA_PADRAO = 'padrao';
  TEMA_KVANTUM = 'kvantum';
  TEMA_SISTEMA = 'sistema';

var
  { tema efetivamente aplicado neste inicio (apos o fallback) }
  TemaAtivo: string = '';

function KvantumDisponivel: Boolean;
{ estilo Qt em uso e o Kvantum (escolhido aqui ou pelo tema do sistema) }
function EstiloKvantumEmUso: Boolean;
function LeTemaSalvo: string;
procedure GravaTema(const tema: string);
procedure AplicaTemaInicial;

implementation

uses
  SysUtils, IniFiles, qt6;

function DirDados: string;
var
  v: string;
begin
  v := GetEnvironmentVariable('LOUVORJA_DIR_DADOS');
  if v <> '' then
    Exit(IncludeTrailingPathDelimiter(v));
  {$IFDEF MSWINDOWS}
  Result := GetEnvironmentVariable('APPDATA') + PathDelim + 'LouvorJA' + PathDelim;
  {$ELSE}
  v := GetEnvironmentVariable('XDG_DATA_HOME');
  if v = '' then
    v := IncludeTrailingPathDelimiter(GetEnvironmentVariable('HOME')) +
      '.local' + PathDelim + 'share';
  Result := IncludeTrailingPathDelimiter(v) + 'LouvorJA' + PathDelim;
  {$ENDIF}
end;

function ArquivoTema: string;
begin
  Result := DirDados + 'interface.ja';
end;

function LeTemaSalvo: string;
var
  ini: TIniFile;
begin
  Result := TEMA_PADRAO;
  if not FileExists(ArquivoTema) then
    Exit;
  try
    ini := TIniFile.Create(ArquivoTema);
    try
      Result := LowerCase(Trim(ini.ReadString('Interface', 'Tema', TEMA_PADRAO)));
    finally
      ini.Free;
    end;
  except
    Result := TEMA_PADRAO;
  end;
  if (Result <> TEMA_PADRAO) and (Result <> TEMA_KVANTUM) and
     (Result <> TEMA_SISTEMA) then
    Result := TEMA_PADRAO;
end;

procedure GravaTema(const tema: string);
var
  ini: TIniFile;
begin
  try
    ForceDirectories(DirDados);
    ini := TIniFile.Create(ArquivoTema);
    try
      ini.WriteString('Interface', 'Tema', tema);
    finally
      ini.Free;
    end;
  except
  end;
end;

{ O Qt lista os estilos instalados (plugins em plugins/styles); o Kvantum
  registra a chave "kvantum". }
function KvantumDisponivel: Boolean;
var
  lista: QStringListH;
  i: Integer;
  ws: WideString;
begin
  Result := False;
  lista := QStringList_Create();
  try
    QStyleFactory_keys(lista);
    for i := 0 to QStringList_size(lista) - 1 do
    begin
      QStringList_at(lista, @ws, i);
      if WideSameText(ws, 'kvantum') then
        Exit(True);
    end;
  finally
    QStringList_Destroy(lista);
  end;
end;

{ O QStyleFactory da ao estilo o nome da chave ("kvantum", "breeze",
  "fusion"...), tambem quando quem cria e o tema do desktop. }
function EstiloKvantumEmUso: Boolean;
var
  ws: WideString;
  st: QStyleH;
begin
  Result := False;
  st := QApplication_style();
  if st = nil then
    Exit;
  ws := '';
  QObject_objectName(QObjectH(st), @ws);
  Result := Pos('kvantum', LowerCase(UTF8Encode(ws))) > 0;
end;

function AplicaKvantum: Boolean;
var
  ws: WideString;
  st: QStyleH;
begin
  Result := False;
  if not KvantumDisponivel then
    Exit;
  ws := 'kvantum';
  st := QStyleFactory_create(@ws);
  if st = nil then
    Exit;
  QApplication_setStyle(st);
  Result := True;
end;

procedure AplicaPaleta(escuro: Boolean);
var
  ws: WideString;
  st: QStyleH;
  pal: QPaletteH;
  c: TQColor;

  function Cor(r, g, b: Word): TQColor;
  begin
    Result.ColorSpec := 1;      // Qt::Rgb
    Result.Alpha := $FFFF;
    Result.r := r * 257;
    Result.g := g * 257;
    Result.b := b * 257;
    Result.Pad := 0;
  end;

  procedure Define(role: QPaletteColorRole; r, g, b: Word);
  begin
    c := Cor(r, g, b);
    QPalette_setColor(pal, role, @c);
  end;

begin
  ws := 'Fusion';
  st := QStyleFactory_create(@ws);
  if st <> nil then
    QApplication_setStyle(st);

  pal := QPalette_Create();
  if escuro then
  begin
    { paleta escura parecida com a do Breeze Dark (teste) }
    Define(0, 239, 240, 241);    // WindowText
    Define(1, 49, 54, 59);       // Button
    Define(2, 70, 75, 80);       // Light
    Define(4, 20, 22, 24);       // Dark
    Define(5, 40, 44, 48);       // Mid
    Define(6, 239, 240, 241);    // Text
    Define(8, 239, 240, 241);    // ButtonText
    Define(9, 35, 38, 41);       // Base
    Define(10, 49, 54, 59);      // Window
    Define(12, 61, 174, 233);    // Highlight
    Define(13, 0, 0, 0);         // HighlightedText
    Define(16, 42, 46, 50);      // AlternateBase
    Define(18, 49, 54, 59);      // ToolTipBase
    Define(19, 239, 240, 241);   // ToolTipText
  end
  else
  begin
    Define(0, 0, 0, 0);          // WindowText
    Define(1, 240, 240, 240);    // Button
    Define(2, 255, 255, 255);    // Light
    Define(4, 160, 160, 160);    // Dark
    Define(5, 176, 176, 176);    // Mid
    Define(6, 0, 0, 0);          // Text
    Define(8, 0, 0, 0);          // ButtonText
    Define(9, 255, 255, 255);    // Base
    Define(10, 240, 240, 240);   // Window
    Define(12, 43, 87, 154);     // Highlight (azul do app)
    Define(13, 255, 255, 255);   // HighlightedText
    Define(16, 245, 245, 245);   // AlternateBase
    Define(18, 255, 255, 225);   // ToolTipBase
    Define(19, 0, 0, 0);         // ToolTipText
  end;
  QApplication_setPalette(pal, nil);
end;

procedure AplicaTemaInicial;
var
  env, tema: string;
begin
  env := LowerCase(GetEnvironmentVariable('LOUVORJA_TEMA'));
  if env = TEMA_SISTEMA then
  begin
    TemaAtivo := TEMA_SISTEMA;
    Exit;
  end;
  if env = 'escuro' then
  begin
    AplicaPaleta(True);
    TemaAtivo := 'escuro';
    Exit;
  end;

  if (env = TEMA_KVANTUM) or (env = TEMA_PADRAO) then
    tema := env
  else
    tema := LeTemaSalvo;

  if tema = TEMA_SISTEMA then
  begin
    TemaAtivo := TEMA_SISTEMA;
    Exit;
  end;

  if (tema = TEMA_KVANTUM) and AplicaKvantum then
    TemaAtivo := TEMA_KVANTUM
  else
  begin
    AplicaPaleta(False);
    TemaAtivo := TEMA_PADRAO;
  end;
end;

end.
