unit uControlesDelphi;

{ Pecas do ribbon do Delphi (skin 'officetab') usadas pela janela principal e
  pelo Editor de Slides, com o mesmo desenho em qualquer estilo do Qt.

  - TfmFaixaAbas: a faixa azul com os nomes das abas de um TPageControl que
    esta com as abas nativas escondidas.
  - RibbonDelphi: prepara as paginas. No Delphi o TbsRibbonGroup nao tem
    moldura: so uma divisoria fina a direita, o titulo cinza embaixo e
    separadores esmaecidos entre os botoes. No Qt o TGroupBox desenha a
    moldura do estilo.
  - TGroupBox, TRadioGroup, TCheckGroup e TSpeedButton: classes de mesmo nome
    das da LCL (o .lfm as resolve pela unit do formulario). Sem RibbonDelphi
    elas se comportam como as originais.
  - TButton: com Images e ImageIndex, como o TbsSkinButton.

  As cores saem da cor do ribbon, para valerem tambem nos temas escuros. }

{$mode objfpc}{$H+}

interface

uses
  Classes, Types, Controls, ComCtrls, ExtCtrls, Graphics, StdCtrls, Buttons,
  ImgList, LCLType{$IFNDEF MSWINDOWS}, qt6, qtwidgets, qtobjects{$ENDIF};

type
  { Desenha um grupo no lugar do estilo. O filtro e instalado depois do da LCL
    e por isso recebe o evento antes: ao devolver True, nem a LCL nem o Qt
    pintam a moldura. Os controles do grupo continuam se pintando sozinhos. }
  TPinturaGrupo = class
  private
    FGrupo: TCustomGroupBox;
    FDivisoria: Boolean;
    {$IFNDEF MSWINDOWS}
    FHook: QObject_hookH;
    function Filtro(Sender: QObjectH; Event: QEventH): Boolean; cdecl;
    procedure Pinta(w: QWidgetH);
    {$ENDIF}
  public
    constructor Create(AGrupo: TCustomGroupBox; ADivisoria: Boolean);
    destructor Destroy; override;
    procedure Liga;
    procedure Desliga;
  end;

  TGroupBox = class(StdCtrls.TGroupBox)
  private
    FPintura: TPinturaGrupo;
  protected
    procedure InitializeWnd; override;
    procedure DestroyWnd; override;
    procedure PaintWindow(DC: HDC); override;
  public
    destructor Destroy; override;
    procedure SemMoldura(ADivisoria: Boolean);
  end;

  TRadioGroup = class(ExtCtrls.TRadioGroup)
  private
    FPintura: TPinturaGrupo;
  protected
    procedure InitializeWnd; override;
    procedure DestroyWnd; override;
  public
    destructor Destroy; override;
    procedure SemMoldura;
  end;

  TCheckGroup = class(ExtCtrls.TCheckGroup)
  private
    FPintura: TPinturaGrupo;
  protected
    procedure InitializeWnd; override;
    procedure DestroyWnd; override;
  public
    destructor Destroy; override;
    procedure SemMoldura;
  end;

  { Port: com SemQuadro o Qt nao desenha nem reserva a moldura do estilo em
    volta das paginas (modo documento) e a pagina ocupa o controle inteiro.
    So para controles com as abas nativas escondidas (ShowTabs = False).
    O LCL nao sabe do modo documento: num widget filho comum, que o Qt6 nunca
    marca como WA_Mapped, ele mede a area das paginas num QTabWidget
    descartavel COM a moldura (GetDefaultClientRect, qtpagecontrol.inc). A
    pagina ficava menor que o controle e a cor da capa (pnlImagemCapa, atras
    dele) aparecia como uma faixa escura a direita e embaixo. }
  TPageControl = class(ComCtrls.TPageControl)
  private
    FSemQuadro: Boolean;
  protected
    function GetClientRect: TRect; override;
    procedure InitializeWnd; override;
  public
    property SemQuadro: Boolean read FSemQuadro write FSemQuadro;
  end;

  TSpeedButton = class(Buttons.TSpeedButton)
  private
    FPlano: Boolean;
  protected
    procedure Paint; override;
    procedure PaintBackground(var PaintRect: TRect); override;
    function DrawGlyph(ACanvas: TCanvas; const AClient: TRect; const AOffset: TPoint;
      AState: TButtonState; ATransparent: Boolean; BiDiFlags: Longint): TRect; override;
  public
    { botao do ribbon: fundo liso cinza quando apertado ou com o mouse em cima
      e icone esmaecido (nao em tons de cinza) quando desativado }
    property Plano: Boolean read FPlano write FPlano;
  end;

  TButton = class(StdCtrls.TButton)
  private
    FImages: TCustomImageList;
    FImageIndex: TImageIndex;
    procedure AplicaIcone;
  protected
    procedure InitializeWnd; override;
    procedure Loaded; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Images: TCustomImageList read FImages write FImages;
    property ImageIndex: TImageIndex read FImageIndex write FImageIndex default -1;
  end;

  { TbsRibbonDivider: linha vertical esmaecida nas pontas, presa ao controle
    que vem depois dela (acompanha quando os grupos sao rearranjados) }
  TSeparador = class(TGraphicControl)
  protected
    procedure Paint; override;
  end;

  { titulo do grupo, embaixo dos botoes }
  TRotuloGrupo = class(TLabel);

  TfmFaixaAbas = class(TGraphicControl)
  private
    FPaginas: TPageControl;
    FInicio: Integer;
    FMudouAnt: TNotifyEvent;
    FRealce: TTabSheet;
    FCorTexto, FCorAtiva, FCorTextoAtiva: TColor;
    procedure PreparaFonte;
    function Mostra(pg: TTabSheet): Boolean;
    function AbaEm(MX: Integer): TTabSheet;
    procedure Mudou(Sender: TObject);
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
  public
    constructor Create(AOwner: TComponent); override;
    { Liga a faixa as paginas; AInicio = espaco antes da primeira aba }
    procedure Liga(APaginas: TPageControl; AInicio: Integer);
    procedure Cores(AFaixa, ATexto, ACorpo, ATextoCorpo: TColor);
  end;

const
  { altura da faixa: 29 px das abas + a linha que a separa do ribbon }
  ALT_FAIXA = 30;

{ Titulo dos grupos embaixo dos botoes, centralizado }
procedure RotulosDosGrupos(pai: TWinControl);
{ Grupos sem moldura e botoes lisos em todas as paginas }
procedure RibbonDelphi(pc: TPageControl);
{ Separador esmaecido antes do controle (TbsRibbonDivider) }
procedure SeparadorAntes(c: TControl);
{ Cor dos titulos dos grupos conforme o fundo }
procedure CorRotulosGrupos(pai: TWinControl; fundo: TColor);
{ Linha fina embaixo do ribbon }
function LinhaRibbon(pc: TPageControl): TShape;

implementation

uses
  Math, uPainelFormatar, uContraste;

{ cor de fundo efetiva do controle }
function CorDe(c: TControl): TColor;
begin
  while (c <> nil) and (c.Color = clDefault) do
    c := c.Parent;
  if c = nil then
    Result := ColorToRGB(clBtnFace)
  else
    Result := ColorToRGB(c.Color);
end;

{ Delphi: D4D4D4 sobre F1F1F1 }
function CorDivisoria(fundo: TColor): TColor;
begin
  Result := MisturaCor(fundo, CorTextoSobre(fundo), 12);
end;

{ TPinturaGrupo }

constructor TPinturaGrupo.Create(AGrupo: TCustomGroupBox; ADivisoria: Boolean);
begin
  inherited Create;
  FGrupo := AGrupo;
  FDivisoria := ADivisoria;
  if AGrupo.HandleAllocated then
    Liga;
end;

destructor TPinturaGrupo.Destroy;
begin
  Desliga;
  inherited Destroy;
end;

procedure TPinturaGrupo.Liga;
begin
  {$IFNDEF MSWINDOWS}
  Desliga;
  FHook := QObject_hook_create(TQtWidget(FGrupo.Handle).Widget);
  QObject_hook_hook_events(FHook, @Filtro);
  {$ENDIF}
end;

procedure TPinturaGrupo.Desliga;
begin
  {$IFNDEF MSWINDOWS}
  if FHook <> nil then
    QObject_hook_destroy(FHook);
  FHook := nil;
  {$ENDIF}
end;

{$IFNDEF MSWINDOWS}
function TPinturaGrupo.Filtro(Sender: QObjectH; Event: QEventH): Boolean; cdecl;
begin
  Result := QEvent_type(Event) = QEventPaint;
  if Result then
    Pinta(QWidgetH(Sender));
end;

procedure TPinturaGrupo.Pinta(w: QWidgetH);
var
  p: QPainterH;
  fundo: TColor;

  procedure Ret(ax, ay, al, aa: Integer; acor: TColor);
  var
    q: TQColor;
  begin
    ColorRefToTQColor(ColorToRGB(acor), q);
    QPainter_fillRect(p, ax, ay, al, aa, PQColor(@q));
  end;

begin
  fundo := CorDe(FGrupo);
  p := QPainter_create(QWidget_to_QPaintDevice(w));
  try
    Ret(0, 0, FGrupo.Width, FGrupo.Height, fundo);
    if FDivisoria then
      Ret(FGrupo.Width - 1, 5, 1, FGrupo.Height - 11, CorDivisoria(fundo));
    QPainter_end(p);
  finally
    QPainter_destroy(p);
  end;
end;
{$ENDIF}

{ TGroupBox }

destructor TGroupBox.Destroy;
begin
  FPintura.Free;
  FPintura := nil;
  inherited Destroy;
end;

procedure TGroupBox.InitializeWnd;
begin
  inherited InitializeWnd;
  if FPintura <> nil then
    FPintura.Liga;
end;

procedure TGroupBox.DestroyWnd;
begin
  if FPintura <> nil then
    FPintura.Desliga;
  inherited DestroyWnd;
end;

{ Em temas sem margem no grupo (Kvantum Mint) a area dos botoes chega a borda e
  cobre a divisoria pintada pelo TPinturaGrupo: repete a linha por cima. }
procedure TGroupBox.PaintWindow(DC: HDC);
var
  x: Integer;
  c: TCanvas;
begin
  inherited PaintWindow(DC);
  if (FPintura = nil) or not FPintura.FDivisoria then
    Exit;
  x := Width - 1 - (ClientOrigin.X - ControlOrigin.X);
  if x >= ClientWidth then
    Exit;
  c := TCanvas.Create;
  try
    c.Handle := DC;
    c.Brush.Color := CorDivisoria(CorDe(Self));
    c.FillRect(x, 5, x + 1, ClientHeight - 6);
    c.Handle := 0;
  finally
    c.Free;
  end;
end;

procedure TGroupBox.SemMoldura(ADivisoria: Boolean);
begin
  if FPintura = nil then
    FPintura := TPinturaGrupo.Create(Self, ADivisoria);
end;

{ TRadioGroup }

destructor TRadioGroup.Destroy;
begin
  FPintura.Free;
  FPintura := nil;
  inherited Destroy;
end;

procedure TRadioGroup.InitializeWnd;
begin
  inherited InitializeWnd;
  if FPintura <> nil then
    FPintura.Liga;
end;

procedure TRadioGroup.DestroyWnd;
begin
  if FPintura <> nil then
    FPintura.Desliga;
  inherited DestroyWnd;
end;

procedure TRadioGroup.SemMoldura;
begin
  if FPintura = nil then
    FPintura := TPinturaGrupo.Create(Self, False);
end;

{ TCheckGroup }

destructor TCheckGroup.Destroy;
begin
  FPintura.Free;
  FPintura := nil;
  inherited Destroy;
end;

procedure TCheckGroup.InitializeWnd;
begin
  inherited InitializeWnd;
  if FPintura <> nil then
    FPintura.Liga;
end;

procedure TCheckGroup.DestroyWnd;
begin
  if FPintura <> nil then
    FPintura.Desliga;
  inherited DestroyWnd;
end;

procedure TCheckGroup.SemMoldura;
begin
  if FPintura = nil then
    FPintura := TPinturaGrupo.Create(Self, False);
end;

{ TPageControl }

function TPageControl.GetClientRect: TRect;
begin
  if FSemQuadro then
    Result := Rect(0, 0, Width, Height)
  else
    Result := inherited GetClientRect;
end;

procedure TPageControl.InitializeWnd;
begin
  inherited InitializeWnd;
  {$IFNDEF MSWINDOWS}
  if FSemQuadro then
    QTabWidget_setDocumentMode(QTabWidgetH(TQtWidget(Handle).Widget), True);
  {$ENDIF}
end;

{ TSpeedButton }

procedure TSpeedButton.Paint;
{$IFNDEF MSWINDOWS}
var
  p: QPainterH;
{$ENDIF}
begin
  {$IFNDEF MSWINDOWS}
  if FPlano and not Enabled then
  begin
    p := TQtDeviceContext(Canvas.Handle).Widget;
    QPainter_setOpacity(p, 0.45);
    inherited Paint;
    QPainter_setOpacity(p, 1);
    Exit;
  end;
  {$ENDIF}
  inherited Paint;
end;

procedure TSpeedButton.PaintBackground(var PaintRect: TRect);
var
  fundo: TColor;
  p: Integer;
begin
  if not FPlano then
  begin
    inherited PaintBackground(PaintRect);
    Exit;
  end;
  if not Enabled then
    Exit;
  if Down or (FState in [bsDown, bsExclusive]) then
    p := 18
  else if FState = bsHot then
    p := 9
  else
    Exit;
  fundo := CorDe(Parent);
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := MisturaCor(fundo, CorTextoSobre(fundo), p);
  Canvas.FillRect(PaintRect);
end;

function TSpeedButton.DrawGlyph(ACanvas: TCanvas; const AClient: TRect;
  const AOffset: TPoint; AState: TButtonState; ATransparent: Boolean;
  BiDiFlags: Longint): TRect;
begin
  if FPlano and (AState = bsDisabled) then
    AState := bsUp;
  Result := inherited DrawGlyph(ACanvas, AClient, AOffset, AState, ATransparent, BiDiFlags);
end;

{ TButton }

constructor TButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FImageIndex := -1;
end;

procedure TButton.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FImages) then
    FImages := nil;
end;

procedure TButton.InitializeWnd;
begin
  inherited InitializeWnd;
  AplicaIcone;
end;

procedure TButton.Loaded;
begin
  inherited Loaded;
  AplicaIcone;
end;

procedure TButton.AplicaIcone;
{$IFNDEF MSWINDOWS}
var
  bmp: TBitmap;
  icone: QIconH;
  tam: TSize;
  b: QAbstractButtonH;
{$ENDIF}
begin
  {$IFNDEF MSWINDOWS}
  if (FImages = nil) or (FImageIndex < 0) or (FImageIndex >= FImages.Count) or
     not HandleAllocated then
    Exit;
  b := QAbstractButtonH(TQtWidget(Handle).Widget);
  bmp := TBitmap.Create;
  try
    FImages.GetBitmap(FImageIndex, bmp);
    icone := TQtImage(bmp.Handle).AsIcon;
    QAbstractButton_setIcon(b, icone);
    QIcon_destroy(icone);
    tam.cx := FImages.Width;
    tam.cy := FImages.Height;
    QAbstractButton_setIconSize(b, @tam);
  finally
    bmp.Free;
  end;
  {$ENDIF}
end;

{ TSeparador }

procedure TSeparador.Paint;
var
  fundo, cor: TColor;
  y: Integer;
begin
  fundo := CorDe(Parent);
  cor := CorDivisoria(fundo);
  for y := 0 to Height - 1 do
    Canvas.Pixels[0, y] := MisturaCor(fundo, cor, Min(100, Min(y, Height - 1 - y) * 100 div 14));
end;

{ TfmFaixaAbas }

constructor TfmFaixaAbas.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Height := ALT_FAIXA;
  Color := clNavy;
  FCorTexto := clWhite;
  FCorAtiva := RGBToColor($F1, $F1, $F1);
  FCorTextoAtiva := clBlack;
end;

procedure TfmFaixaAbas.Liga(APaginas: TPageControl; AInicio: Integer);
begin
  FPaginas := APaginas;
  FInicio := AInicio;
  FMudouAnt := APaginas.OnChange;
  APaginas.OnChange := @Mudou;
end;

procedure TfmFaixaAbas.Cores(AFaixa, ATexto, ACorpo, ATextoCorpo: TColor);
begin
  Color := AFaixa;
  FCorTexto := ATexto;
  FCorAtiva := ColorToRGB(ACorpo);
  { Delphi: nome da aba ativa no azul da faixa; se a cor da faixa nao se le
    sobre o corpo (tema escuro, cores personalizadas), a cor de texto comum }
  if RazaoContraste(ColorToRGB(AFaixa), FCorAtiva) >= 4.5 then
    FCorTextoAtiva := AFaixa
  else
    FCorTextoAtiva := ATextoCorpo;
  Invalidate;
end;

procedure TfmFaixaAbas.Mudou(Sender: TObject);
begin
  if Assigned(FMudouAnt) then
    FMudouAnt(Sender);
  Invalidate;
end;

procedure TfmFaixaAbas.PreparaFonte;
begin
  Canvas.Font.Name := 'Tahoma';
  Canvas.Font.Size := 9;
end;

{ a pagina ativa aparece mesmo sem TabVisible (ex.: Configurar Sorteio) }
function TfmFaixaAbas.Mostra(pg: TTabSheet): Boolean;
begin
  Result := pg.TabVisible or (pg = FPaginas.ActivePage);
end;

function TfmFaixaAbas.AbaEm(MX: Integer): TTabSheet;
var
  i, x, w: Integer;
begin
  Result := nil;
  if FPaginas = nil then
    Exit;
  PreparaFonte;
  x := FInicio;
  for i := 0 to FPaginas.PageCount - 1 do
  begin
    if not Mostra(FPaginas.Pages[i]) then
      Continue;
    w := Canvas.TextWidth(FPaginas.Pages[i].Caption) + 30;
    if (MX >= x) and (MX < x + w) then
      Exit(FPaginas.Pages[i]);
    x := x + w;
  end;
end;

procedure TfmFaixaAbas.Paint;
var
  i, x, w: Integer;
  pg: TTabSheet;
  txt: string;
begin
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := Color;
  Canvas.FillRect(0, 0, Width, Height - 1);
  Canvas.Brush.Color := CorDivisoria(FCorAtiva);
  Canvas.FillRect(0, Height - 1, Width, Height);
  if FPaginas = nil then
    Exit;
  PreparaFonte;
  x := FInicio;
  for i := 0 to FPaginas.PageCount - 1 do
  begin
    pg := FPaginas.Pages[i];
    if not Mostra(pg) then
      Continue;
    txt := pg.Caption;
    w := Canvas.TextWidth(txt) + 30;
    Canvas.Font.Color := FCorTexto;
    Canvas.Brush.Style := bsSolid;
    if pg = FPaginas.ActivePage then
    begin
      { ate a ultima linha: a aba continua no corpo do ribbon }
      Canvas.Brush.Color := FCorAtiva;
      Canvas.Font.Color := FCorTextoAtiva;
      Canvas.FillRect(x, 0, x + w, Height);
    end
    else if pg = FRealce then
    begin
      Canvas.Brush.Color := MisturaCor(Color, clWhite, 18);
      Canvas.FillRect(x, 0, x + w, Height - 1);
    end;
    Canvas.Brush.Style := bsClear;
    Canvas.TextOut(x + 15, (Height - 1 - Canvas.TextHeight(txt)) div 2, txt);
    x := x + w;
  end;
end;

procedure TfmFaixaAbas.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  pg: TTabSheet;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if Button <> mbLeft then
    Exit;
  pg := AbaEm(X);
  if (pg = nil) or (pg = FPaginas.ActivePage) then
    Exit;
  FPaginas.ActivePage := pg;
  Invalidate;
end;

procedure TfmFaixaAbas.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  pg: TTabSheet;
begin
  inherited MouseMove(Shift, X, Y);
  pg := AbaEm(X);
  if pg = FRealce then
    Exit;
  FRealce := pg;
  Invalidate;
end;

procedure TfmFaixaAbas.MouseLeave;
begin
  inherited MouseLeave;
  if FRealce = nil then
    Exit;
  FRealce := nil;
  Invalidate;
end;

{ Ribbon }

{ Texto do titulo ou de um botao mais largo que o grupo: cresce o que falta }
procedure AlargaGrupoPeloTexto(g: TCustomGroupBox; titulo: TLabel);
const
  FOLGA = 6;
var
  bmp: TBitmap;
  i, falta, f, fixos, cliente: Integer;
  b: Buttons.TSpeedButton;
begin
  { grupos da pagina: uRibbonRolagem troca o alLeft deles por alNone }
  if (g.Align <> alLeft) and not (g.Parent is TTabSheet) then Exit;
  bmp := TBitmap.Create;
  try
    bmp.SetSize(1, 1);
    bmp.Canvas.Font.Assign(titulo.Font);
    falta := bmp.Canvas.TextWidth(titulo.Caption) + FOLGA - (g.Width - 6);
    { botoes de largura fixa crescem o que falta a cada um; o alClient
      recebe o que o grupo crescer alem disso }
    fixos := 0;
    cliente := 0;
    for i := 0 to g.ControlCount - 1 do
      if (g.Controls[i] is Buttons.TSpeedButton) and
         (Buttons.TSpeedButton(g.Controls[i]).Layout = blGlyphTop) and
         (Buttons.TSpeedButton(g.Controls[i]).Caption <> '') then
      begin
        b := Buttons.TSpeedButton(g.Controls[i]);
        bmp.Canvas.Font.Assign(b.Font);
        f := bmp.Canvas.TextWidth(b.Caption) + FOLGA - b.Width;
        if f <= 0 then Continue;
        if b.Align = alClient then
        begin
          if f > cliente then
            cliente := f;
        end
        else
        begin
          b.Width := b.Width + f;
          Inc(fixos, f);
        end;
      end;
    if fixos + cliente > falta then
      falta := fixos + cliente;
    if falta > 0 then
      g.Width := g.Width + falta;
  finally
    bmp.Free;
  end;
end;

procedure RotulosDosGrupos(pai: TWinControl);
var
  i: Integer;
  c: TControl;
  g: TGroupBox;
  lbl: TRotuloGrupo;
begin
  for i := 0 to pai.ControlCount - 1 do
  begin
    c := pai.Controls[i];
    if c is TGroupBox then
    begin
      g := TGroupBox(c);
      if g.Caption <> '' then
      begin
        lbl := TRotuloGrupo.Create(g);
        { Entre controles alBottom o LCL poe mais embaixo o de Top maior (a
          ordem de criacao nao conta). Criado com Top 0, o rotulo subia acima
          de um checkbox alBottom (ex.: "Bloquear Itens" ficava abaixo do
          titulo "Opcoes"). Com Top bem grande ele e sempre o ultimo. }
        lbl.Top := 10000;
        lbl.Parent := g;
        lbl.Align := alBottom;
        lbl.Alignment := taCenter;
        lbl.Font.Assign(g.Font);
        lbl.Caption := g.Caption;
        { altura fixa: com autosize o descendente de letras como g era cortado }
        lbl.AutoSize := False;
        lbl.Height := 16;
        lbl.Layout := tlCenter;
        { primeiro na ordem de encaixe: fica embaixo, abaixo de checkboxes alBottom }
        lbl.SendToBack;
        { 20 px a mais embaixo, para o titulo nao ficar cortado }
        g.Height := g.Height + 20;
        g.Caption := '';
        AlargaGrupoPeloTexto(g, lbl);
      end;
    end;
    if c is TWinControl then
      RotulosDosGrupos(TWinControl(c));
  end;
end;

procedure CorRotulosGrupos(pai: TWinControl; fundo: TColor);
var
  i: Integer;
begin
  fundo := ColorToRGB(fundo);
  for i := 0 to pai.ControlCount - 1 do
    if pai.Controls[i] is TRotuloGrupo then
      TLabel(pai.Controls[i]).Font.Color := MisturaCor(fundo, CorTextoSobre(fundo), 60)
    else if pai.Controls[i] is TWinControl then
      CorRotulosGrupos(TWinControl(pai.Controls[i]), fundo);
end;

procedure RibbonDelphi(pc: TPageControl);

  procedure Percorre(pai: TWinControl);
  var
    i: Integer;
    c: TControl;
  begin
    for i := 0 to pai.ControlCount - 1 do
    begin
      c := pai.Controls[i];
      if c is TGroupBox then
        TGroupBox(c).SemMoldura(pai is TTabSheet)
      else if c is TRadioGroup then
        TRadioGroup(c).SemMoldura
      else if c is TCheckGroup then
        TCheckGroup(c).SemMoldura
      else if c is TSpeedButton then
        TSpeedButton(c).Plano := True
      else if (c is TBevel) and (TBevel(c).Shape = bsSpacer) then
        SeparadorAntes(c);
      if c is TWinControl then
        Percorre(TWinControl(c));
    end;
  end;

var
  i: Integer;
begin
  for i := 0 to pc.PageCount - 1 do
    Percorre(pc.Pages[i]);
end;

procedure SeparadorAntes(c: TControl);
var
  s: TSeparador;
begin
  if not (c.Parent is TGroupBox) then
    Exit;
  s := TSeparador.Create(c);
  s.Width := 1;
  s.Height := 60;
  s.Anchors := [akLeft, akTop];
  if c is TGraphicControl then
  begin
    s.AnchorSide[akLeft].Control := c;
    if c is TBevel then
      s.BorderSpacing.Left := c.Width div 2;
  end
  else
  begin
    { controle com janela propria cobriria a linha: ela fica logo antes dele }
    c.BorderSpacing.Left := Max(3, c.BorderSpacing.Left);
    s.Anchors := [akRight, akTop];
    s.AnchorSide[akRight].Control := c;
    s.AnchorSide[akRight].Side := asrLeft;
  end;
  s.Top := 3;
  s.Parent := c.Parent;
end;

function LinhaRibbon(pc: TPageControl): TShape;
begin
  Result := TShape.Create(pc.Owner);
  Result.Parent := pc.Parent;
  Result.Align := alTop;
  Result.Height := 1;
  Result.Top := pc.Top + pc.Height;
  Result.Pen.Style := psClear;
end;

end.
