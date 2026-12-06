unit uAreaUtil;

{ Area util (sem os paineis do ambiente grafico) de um monitor.

  O Qt calcula a area util de cada monitor cortando o retangulo do monitor
  pela _NET_WORKAREA do X11. Essa propriedade e uma so para a area de
  trabalho inteira: com dois monitores de alturas diferentes (ex.: notebook
  1600x900 + HDMI 1920x1080), o KDE publica 0,0,3520x1080 e o painel de baixo
  do notebook nao e descontado - a janela maximizada fica por baixo dele.

  Aqui a area util e calculada como os gerenciadores de janela fazem: cada
  painel (janela da _NET_CLIENT_LIST) declara o espaco que reserva em
  _NET_WM_STRUT_PARTIAL (ou _NET_WM_STRUT), e so as reservas que tocam o
  monitor diminuem a area dele.

  A libX11 e carregada so quando usada (dynlibs): no Wayland, sem X11 ou em
  qualquer falha vale a area informada pelo Qt (TMonitor.WorkareaRect). }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Forms;

{ Area util do monitor, ja descontados os paineis que estao nele }
function AreaUtilDoMonitor(mon: TMonitor): TRect;

{ Monitor onde esta a maior parte do retangulo (ou o principal) }
function MonitorDoRetangulo(const r: TRect): TMonitor;

{ Refaz a lista de monitores do LCL se um monitor foi ligado ou desligado.
  O LCL monta Screen.Monitors uma vez so; no Windows o proprio LCL refaz a
  lista (WM_DISPLAYCHANGE), mas no widgetset Qt ninguem refaz: um monitor
  ligado com o programa aberto nao aparecia ate reiniciar e, ao desligar um,
  o indice dele continuava na lista. A posicao e o tamanho de cada monitor
  sao lidos na hora; so a quantidade ficava velha. }
procedure AtualizaListaMonitores;

{ Nome da saida de video do monitor com esse retangulo (ex.: HDMI-1, eDP-1),
  como o sistema grafico o identifica (X11/RandR ou Wayland). Vazio se nao
  for possivel saber. }
function NomeSaidaDoMonitor(const r: TRect): string;
implementation

{$IFNDEF MSWINDOWS}
uses
  dynlibs, ctypes{$IFDEF LCLQt6}, qt6{$ENDIF};

type
  TXID = culong;
  TAtom = culong;
  PDisplayX = Pointer;

  TXOpenDisplay = function(name: PChar): PDisplayX; cdecl;
  TXCloseDisplay = function(d: PDisplayX): cint; cdecl;
  TXDefaultRootWindow = function(d: PDisplayX): TXID; cdecl;
  TXDefaultScreen = function(d: PDisplayX): cint; cdecl;
  TXDisplayWidth = function(d: PDisplayX; screen: cint): cint; cdecl;
  TXDisplayHeight = function(d: PDisplayX; screen: cint): cint; cdecl;
  TXInternAtom = function(d: PDisplayX; name: PChar; onlyIfExists: cint): TAtom; cdecl;
  TXGetWindowProperty = function(d: PDisplayX; w: TXID; prop: TAtom;
    offset, length: clong; delete: cint; reqType: TAtom; out actualType: TAtom;
    out actualFormat: cint; out nItems: culong; out bytesAfter: culong;
    out data: Pointer): cint; cdecl;
  TXFree = function(data: Pointer): cint; cdecl;
  TXSetErrorHandler = function(handler: Pointer): Pointer; cdecl;

const
  XA_CARDINAL = 6;
  XA_WINDOW = 33;

var
  LibX11: TLibHandle = NilHandle;
  LibCarregada: Boolean = False;
  XOpenDisplay_: TXOpenDisplay;
  XCloseDisplay_: TXCloseDisplay;
  XDefaultRootWindow_: TXDefaultRootWindow;
  XDefaultScreen_: TXDefaultScreen;
  XDisplayWidth_: TXDisplayWidth;
  XDisplayHeight_: TXDisplayHeight;
  XInternAtom_: TXInternAtom;
  XGetWindowProperty_: TXGetWindowProperty;
  XFree_: TXFree;
  XSetErrorHandler_: TXSetErrorHandler;

function CarregaX11: Boolean;
begin
  if not LibCarregada then
  begin
    LibCarregada := True;
    LibX11 := LoadLibrary('libX11.so.6');
    if LibX11 <> NilHandle then
    begin
      Pointer(XOpenDisplay_) := GetProcAddress(LibX11, 'XOpenDisplay');
      Pointer(XCloseDisplay_) := GetProcAddress(LibX11, 'XCloseDisplay');
      Pointer(XDefaultRootWindow_) := GetProcAddress(LibX11, 'XDefaultRootWindow');
      Pointer(XDefaultScreen_) := GetProcAddress(LibX11, 'XDefaultScreen');
      Pointer(XDisplayWidth_) := GetProcAddress(LibX11, 'XDisplayWidth');
      Pointer(XDisplayHeight_) := GetProcAddress(LibX11, 'XDisplayHeight');
      Pointer(XInternAtom_) := GetProcAddress(LibX11, 'XInternAtom');
      Pointer(XGetWindowProperty_) := GetProcAddress(LibX11, 'XGetWindowProperty');
      Pointer(XFree_) := GetProcAddress(LibX11, 'XFree');
      Pointer(XSetErrorHandler_) := GetProcAddress(LibX11, 'XSetErrorHandler');
      if (not Assigned(XOpenDisplay_)) or (not Assigned(XCloseDisplay_)) or
         (not Assigned(XDefaultRootWindow_)) or (not Assigned(XDefaultScreen_)) or
         (not Assigned(XDisplayWidth_)) or (not Assigned(XDisplayHeight_)) or
         (not Assigned(XInternAtom_)) or (not Assigned(XGetWindowProperty_)) or
         (not Assigned(XFree_)) or (not Assigned(XSetErrorHandler_)) then
      begin
        UnloadLibrary(LibX11);
        LibX11 := NilHandle;
      end;
    end;
  end;
  Result := LibX11 <> NilHandle;
end;

{ Ignora erros do X (ex.: janela fechada entre a lista e a leitura) }
function IgnoraErroX(d: PDisplayX; ev: Pointer): cint; cdecl;
begin
  Result := 0;
end;

{ Le uma propriedade de inteiros de 32 bits (no Xlib vem como long) }
function LePropriedade(d: PDisplayX; w: TXID; prop, tipo: TAtom;
  out valores: array of culong; out qtd: Integer): Boolean;
var
  tipoReal: TAtom;
  formato: cint;
  nItens, resto: culong;
  dados: Pointer;
  i: Integer;
begin
  Result := False;
  qtd := 0;
  dados := nil;
  if XGetWindowProperty_(d, w, prop, 0, Length(valores), 0, tipo, tipoReal,
       formato, nItens, resto, dados) <> 0 then
    Exit;
  try
    if (dados = nil) or (formato <> 32) or (tipoReal <> tipo) then Exit;
    qtd := nItens;
    if qtd > Length(valores) then qtd := Length(valores);
    for i := 0 to qtd - 1 do
      valores[i] := PCULong(dados)[i];
    Result := qtd > 0;
  finally
    if dados <> nil then
      XFree_(dados);
  end;
end;

function Cruza(const a, b: TRect): Boolean;
begin
  Result := (a.Left < b.Right) and (b.Left < a.Right) and
            (a.Top < b.Bottom) and (b.Top < a.Bottom);
end;

{ Desconta do retangulo r (coordenadas da area de trabalho) os paineis }
function DescontaPaineisX11(var r: TRect): Boolean;
var
  d: PDisplayX;
  raiz: TXID;
  aLista, aParcial, aStrut, aDesk, aGtk: TAtom;
  janelas: array[0..1023] of culong;
  s: array[0..11] of culong;
  areas: array[0..63] of culong;
  desk: array[0..0] of culong;
  nJan, n, i, larg, alt, nAreas, melhor, sobra: Integer;
  ag, c: TRect;
  antigo: Pointer;
begin
  Result := False;
  if GetEnvironmentVariable('DISPLAY') = '' then Exit;
  //Sessao Wayland com o Qt em modo nativo: posicao de janela nao vale
  if (GetEnvironmentVariable('WAYLAND_DISPLAY') <> '') and
     (Pos('xcb', GetEnvironmentVariable('QT_QPA_PLATFORM')) = 0) then
    Exit;
  if not CarregaX11 then Exit;

  d := XOpenDisplay_(nil);
  if d = nil then Exit;
  antigo := XSetErrorHandler_(@IgnoraErroX);
  try
    raiz := XDefaultRootWindow_(d);
    larg := XDisplayWidth_(d, XDefaultScreen_(d));
    alt := XDisplayHeight_(d, XDefaultScreen_(d));
    aLista := XInternAtom_(d, '_NET_CLIENT_LIST', 1);
    aParcial := XInternAtom_(d, '_NET_WM_STRUT_PARTIAL', 1);
    aStrut := XInternAtom_(d, '_NET_WM_STRUT', 1);
    { GNOME (Mutter) e Cinnamon (Muffin): a barra do shell nao e uma janela
      com reserva; o gerenciador publica a area util de cada monitor em
      _GTK_WORKAREAS_D<area de trabalho> (x, y, larg, alt por monitor) }
    aDesk := XInternAtom_(d, '_NET_CURRENT_DESKTOP', 1);
    desk[0] := 0;
    if aDesk <> 0 then
      LePropriedade(d, raiz, aDesk, XA_CARDINAL, desk, n);
    aGtk := XInternAtom_(d, PChar('_GTK_WORKAREAS_D' + IntToStr(desk[0])), 1);
    if (aGtk <> 0) and LePropriedade(d, raiz, aGtk, XA_CARDINAL, areas, nAreas) then
    begin
      melhor := 0;
      i := 0;
      while i + 3 < nAreas do
      begin
        ag := Bounds(Integer(areas[i]), Integer(areas[i + 1]),
          Integer(areas[i + 2]), Integer(areas[i + 3]));
        //A area deste monitor e a que mais se sobrepoe a ele
        if IntersectRect(c, ag, r) then
        begin
          sobra := (c.Right - c.Left) * (c.Bottom - c.Top);
          if sobra > melhor then
          begin
            melhor := sobra;
            Result := True;
            r := c;
          end;
        end;
        Inc(i, 4);
      end;
    end;

    { Demais ambientes (KDE, XFCE, MATE, LXQt...): cada painel e uma janela
      que declara a reserva (padrao EWMH) }
    if aLista = 0 then Exit;
    if not LePropriedade(d, raiz, aLista, XA_WINDOW, janelas, nJan) then Exit;

    for i := 0 to nJan - 1 do
    begin
      FillChar(s, SizeOf(s), 0);
      n := 0;
      if (aParcial = 0) or
         (not LePropriedade(d, janelas[i], aParcial, XA_CARDINAL, s, n)) or (n < 12) then
      begin
        //So a reserva simples: vale para toda a extensao da borda
        if (aStrut = 0) or
           (not LePropriedade(d, janelas[i], aStrut, XA_CARDINAL, s, n)) or (n < 4) then
          Continue;
        s[4] := 0; s[5] := alt - 1;   //esquerda
        s[6] := 0; s[7] := alt - 1;   //direita
        s[8] := 0; s[9] := larg - 1;  //topo
        s[10] := 0; s[11] := larg - 1; //base
      end;

      if (s[0] > 0) and Cruza(Rect(0, Integer(s[4]), Integer(s[0]), Integer(s[5]) + 1), r) then
        if Integer(s[0]) > r.Left then r.Left := Integer(s[0]);
      if (s[1] > 0) and Cruza(Rect(larg - Integer(s[1]), Integer(s[6]), larg, Integer(s[7]) + 1), r) then
        if larg - Integer(s[1]) < r.Right then r.Right := larg - Integer(s[1]);
      if (s[2] > 0) and Cruza(Rect(Integer(s[8]), 0, Integer(s[9]) + 1, Integer(s[2])), r) then
        if Integer(s[2]) > r.Top then r.Top := Integer(s[2]);
      if (s[3] > 0) and Cruza(Rect(Integer(s[10]), alt - Integer(s[3]), Integer(s[11]) + 1, alt), r) then
        if alt - Integer(s[3]) < r.Bottom then r.Bottom := alt - Integer(s[3]);
    end;
    Result := True;
  finally
    XSetErrorHandler_(antigo);
    XCloseDisplay_(d);
  end;
end;
{$ENDIF}

{$IFNDEF MSWINDOWS}
function EscalaDoMonitor(mon: TMonitor): Double;
{$IFDEF LCLQt6}
var
  tela: QScreenH;
{$ENDIF}
begin
  Result := 1;
  {$IFDEF LCLQt6}
  //No widgetset Qt o Handle do TMonitor e a posicao do QScreen + 1
  if (mon = nil) or (mon.Handle = 0) then Exit;
  tela := QGuiApplication_screenFromNumber(Integer(mon.Handle) - 1);
  if tela <> nil then
    Result := QScreen_devicePixelRatio(tela);
  {$ENDIF}
end;
{$ENDIF}

procedure AtualizaListaMonitores;
begin
  {$IFDEF LCLQt6}
  if QGuiApplication_screenCount <> Screen.MonitorCount then
    Screen.UpdateMonitors;
  {$ENDIF}
end;

function NomeSaidaDoMonitor(const r: TRect): string;
{$IFDEF LCLQt6}
var
  i: Integer;
  tela: QScreenH;
  g: TRect;
  nome: WideString;
{$ENDIF}
begin
  Result := '';
  {$IFDEF LCLQt6}
  for i := 0 to QGuiApplication_screenCount - 1 do
  begin
    tela := QGuiApplication_screenFromNumber(i);
    if tela = nil then Continue;
    QScreen_geometry(tela, @g);
    if (g.Left = r.Left) and (g.Top = r.Top) and
       (g.Right - g.Left = r.Right - r.Left) and
       (g.Bottom - g.Top = r.Bottom - r.Top) then
    begin
      nome := '';
      QScreen_name(tela, @nome);
      Exit(UTF8Encode(nome));
    end;
  end;
  {$ENDIF}
end;

function AreaUtilDoMonitor(mon: TMonitor): TRect;
var
  r, qt: TRect;
begin
  if mon = nil then
    mon := Screen.PrimaryMonitor;
  if mon = nil then
    Exit(Screen.WorkAreaRect);
  qt := mon.WorkareaRect;
  Result := qt;
  {$IFNDEF MSWINDOWS}
  r := mon.BoundsRect;
  //Com escala (HiDPI) o Qt trabalha em pixels logicos e as reservas do X11
  //estao em pixels fisicos: nesse caso vale a area do Qt
  if EscalaDoMonitor(mon) <> 1 then
    Exit;
  if DescontaPaineisX11(r) then
  begin
    //Fica com o menor dos dois (o Qt pode ja ter descontado algo)
    if r.Left < qt.Left then r.Left := qt.Left;
    if r.Top < qt.Top then r.Top := qt.Top;
    if r.Right > qt.Right then r.Right := qt.Right;
    if r.Bottom > qt.Bottom then r.Bottom := qt.Bottom;
    //Reserva absurda (painel cobrindo o monitor): fica com a do Qt
    if (r.Right - r.Left >= 200) and (r.Bottom - r.Top >= 200) then
      Result := r;
  end;
  {$ENDIF}
end;

function MonitorDoRetangulo(const r: TRect): TMonitor;
var
  i, area, melhor: Integer;
  c: TRect;
begin
  AtualizaListaMonitores;
  Result := Screen.PrimaryMonitor;
  melhor := 0;
  for i := 0 to Screen.MonitorCount - 1 do
  begin
    c := Screen.Monitors[i].BoundsRect;
    if not IntersectRect(c, c, r) then Continue;
    area := (c.Right - c.Left) * (c.Bottom - c.Top);
    if area > melhor then
    begin
      melhor := area;
      Result := Screen.Monitors[i];
    end;
  end;
end;

end.
