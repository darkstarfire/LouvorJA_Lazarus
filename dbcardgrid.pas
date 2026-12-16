unit dbcardgrid;

{$mode objfpc}{$H+}

{ TDBCardGrid: equivalente ao TbsSkinDBCtrlGrid (DBCtrlGrid) do Delphi.

  O LCL nao tem TDBCtrlGrid. Este componente desenha uma grade de cartoes de
  tamanho fixo (PanelWidth x PanelHeight), com ColCount x RowCount celulas
  visiveis. O painel-modelo e o TPanel filho do componente (como no Delphi):
  seus controles (TDBText/TLabel) sao desenhados uma vez por registro, com o
  cursor do dataset posicionado no registro do cartao. Antes de desenhar cada
  cartao, o evento OnPaintPanel pode ajustar cores e fontes dos controles
  (igual ao PaintPanel do Delphi). }

interface

uses
  Classes, SysUtils, Controls, Graphics, Forms, ExtCtrls, StdCtrls, DB,
  DBCtrls, LCLType, LCLIntf;

type
  TDBCardGrid = class;

  { Expoe as propriedades protegidas de TCustomLabel (Alignment, Layout, WordWrap)
    para o desenho dos controles do modelo. O objeto real continua o mesmo. }
  TLabelAcesso = class(TCustomLabel)
  public
    function AlinhamentoTexto: TAlignment;
    function LayoutTexto: TTextLayout;
    function QuebraTexto: Boolean;
    function Transparente: Boolean;
  end;

  TDBCardPaintEvent = procedure(DBCtrlGrid: TDBCardGrid; Index: Integer;
    Cnvs: TCanvas; ClRect: TRect) of object;

  TCardDataLink = class(TDataLink)
  private
    FGrid: TDBCardGrid;
  protected
    procedure DataSetChanged; override;
    procedure DataSetScrolled(Distance: Integer); override;
    procedure LayoutChanged; override;
    procedure ActiveChanged; override;
  public
    constructor Create(AGrid: TDBCardGrid);
  end;

  TDBCardGrid = class(TCustomControl)
  private
    FDataLink: TCardDataLink;
    FPanelWidth: Integer;
    FPanelHeight: Integer;
    FColCount: Integer;
    FRowCount: Integer;
    FTopRow: Integer;
    FUltimoRecNo: Integer;   { ultimo registro visto: so ele reposiciona a grade }
    FUltimoTotal: Integer;
    FPintando: Boolean;      { True enquanto Paint move o RecNo para desenhar cada celula }
    FMoldurasSemDados: Boolean;
    { Clique por icone: DesenhaModelo em modo "achar" so calcula onde cada filho
      do modelo cai no cartao e guarda o que contem FPonto, sem desenhar. }
    FAcharPonto: Boolean;
    FPonto: TPoint;
    FAchado: TControl;
    FVScrollBar: TScrollBar;
    FOnPaintPanel: TDBCardPaintEvent;
    FAtualizandoScroll: Boolean;
    FCelula: TRect;
    function GetDataSource: TDataSource;
    procedure SetDataSource(AValue: TDataSource);
    procedure SetPanelWidth(AValue: Integer);
    procedure SetPanelHeight(AValue: Integer);
    procedure SetColCount(AValue: Integer);
    procedure SetRowCount(AValue: Integer);
    procedure SetVScrollBar(AValue: TScrollBar);
    procedure BarraScroll(Sender: TObject; ScrollCode: TScrollCode; var ScrollPos: Integer);
    function Template: TPanel;
    function ColunasVisiveis: Integer;
    function CelulaLargura: Integer;
    function CelulaAltura: Integer;
    function LinhasVisiveis: Integer;
    procedure DesenhaMoldurasVazias;
    function DataSetAtivo: Boolean;
    procedure AtualizaScroll;
    procedure GarantirVisivel;
    procedure DesenhaModelo(const Cartao: TRect; Modelo: TPanel);
    procedure DesenhaControle(C: TControl; const R: TRect);
    procedure DesenhaPainelInterno(P: TPanel; const R: TRect);
    function QuebraLinhas(const Texto: string; Largura: Integer): TStringList;
  protected
    procedure Paint; override;
    procedure Loaded; override;
    procedure Resize; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    function RodaParaOPai(WheelDelta: Integer): Boolean;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer;
      MousePos: TPoint): Boolean; override;
    procedure DataChanged;
    procedure MoverPara(Registro: Integer);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function ColCountEfetivo: Integer;
    function RowCountEfetivo: Integer;
    procedure ScrollBy(Linhas: Integer);
  published
    property DataSource: TDataSource read GetDataSource write SetDataSource;
    property PanelWidth: Integer read FPanelWidth write SetPanelWidth default 100;
    property PanelHeight: Integer read FPanelHeight write SetPanelHeight default 100;
    property ColCount: Integer read FColCount write SetColCount default 0;
    property RowCount: Integer read FRowCount write SetRowCount default 0;
    property VScrollBar: TScrollBar read FVScrollBar write SetVScrollBar;
    property OnPaintPanel: TDBCardPaintEvent read FOnPaintPanel write FOnPaintPanel;
    { sem registros (ou antes da primeira busca), desenha as molduras vazias
      das celulas, como o DBCtrlGrid do Delphi na Busca Biblica }
    property MoldurasSemDados: Boolean read FMoldurasSemDados write FMoldurasSemDados default False;
    property Align;
    property Anchors;
    { Opcoes > Monitores: o AlignWithMargins do Delphi }
    property BorderSpacing;
    property Color;
    property Cursor;
    property Enabled;
    property Font;
    property ParentColor;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ShowHint;
    property TabOrder;
    property TabStop default True;
    property Visible;
    property OnClick;
    property OnDblClick;
    property OnEnter;
    property OnExit;
    property OnKeyDown;
    property OnKeyUp;
    property OnMouseDown;
    property OnMouseUp;
    property OnMouseMove;
    property OnMouseWheel;
    property OnResize;
  end;

implementation

uses
  Math{$IFDEF LCLQt6}, qt6, qtwidgets{$ENDIF};

type
  { acesso ao OnClick (protegido em TControl) dos filhos do modelo }
  TControlAcesso = class(TControl);

{ TLabelAcesso }

function TLabelAcesso.AlinhamentoTexto: TAlignment;
begin
  Result := Alignment;
end;

function TLabelAcesso.LayoutTexto: TTextLayout;
begin
  Result := Layout;
end;

function TLabelAcesso.QuebraTexto: Boolean;
begin
  Result := WordWrap;
end;

function TLabelAcesso.Transparente: Boolean;
begin
  Result := Transparent;
end;

{ TCardDataLink }

constructor TCardDataLink.Create(AGrid: TDBCardGrid);
begin
  inherited Create;
  FGrid := AGrid;
end;

procedure TCardDataLink.DataSetChanged;
begin
  inherited DataSetChanged;
  if Assigned(FGrid) then FGrid.DataChanged;
end;

procedure TCardDataLink.DataSetScrolled(Distance: Integer);
begin
  inherited DataSetScrolled(Distance);
  if Assigned(FGrid) then FGrid.DataChanged;
end;

procedure TCardDataLink.LayoutChanged;
begin
  inherited LayoutChanged;
  if Assigned(FGrid) then FGrid.DataChanged;
end;

{ Dataset fechado e reaberto (ex.: Doxologia ao trocar de categoria: Close,
  novo parametro, Open). Sem este aviso a grade so mudava quando algo a
  repintava por outro motivo. }
procedure TCardDataLink.ActiveChanged;
begin
  inherited ActiveChanged;
  if Assigned(FGrid) and not (csDestroying in FGrid.ComponentState) then
    FGrid.DataChanged;
end;

{ TDBCardGrid }

constructor TDBCardGrid.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  { Sem csClickEvents: o MouseDown ja chama Click quando o clique cai num
    cartao. Com o Click automatico do LCL (no MouseUp) o OnClick disparava
    DUAS vezes por clique -- em Doxologia e Musicas Infantis isso abria a
    musica duas vezes, e a primeira janela ficava tocando escondida. }
  ControlStyle := ControlStyle + [csAcceptsControls, csOpaque] - [csClickEvents];
  FDataLink := TCardDataLink.Create(Self);
  FPanelWidth := 100;
  FPanelHeight := 100;
  FColCount := 0;
  FRowCount := 0;
  FTopRow := 0;
  FUltimoRecNo := -1;
  FUltimoTotal := -1;
  FPintando := False;
  Color := clBtnFace;
  Width := 200;
  Height := 200;
  TabStop := True;
end;

destructor TDBCardGrid.Destroy;
begin
  FreeAndNil(FDataLink);
  inherited Destroy;
end;

function TDBCardGrid.GetDataSource: TDataSource;
begin
  Result := FDataLink.DataSource;
end;

procedure TDBCardGrid.SetDataSource(AValue: TDataSource);
begin
  FDataLink.DataSource := AValue;
end;

procedure TDBCardGrid.SetPanelWidth(AValue: Integer);
begin
  if AValue < 1 then AValue := 1;
  if FPanelWidth <> AValue then begin FPanelWidth := AValue; Invalidate; end;
end;

procedure TDBCardGrid.SetPanelHeight(AValue: Integer);
begin
  if AValue < 1 then AValue := 1;
  if FPanelHeight <> AValue then begin FPanelHeight := AValue; Invalidate; end;
end;

procedure TDBCardGrid.SetColCount(AValue: Integer);
begin
  if AValue < 0 then AValue := 0;
  if FColCount <> AValue then begin FColCount := AValue; AtualizaScroll; Invalidate; end;
end;

procedure TDBCardGrid.SetRowCount(AValue: Integer);
begin
  if AValue < 0 then AValue := 0;
  if FRowCount <> AValue then begin FRowCount := AValue; AtualizaScroll; Invalidate; end;
end;

procedure TDBCardGrid.SetVScrollBar(AValue: TScrollBar);
begin
  { A barra so mostra a posicao: a grade e rolada pela roda do mouse e pelo
    teclado (ScrollBy). Nao ligamos OnChange: o Qt entrega eventos antigos de
    Position de forma assincrona, e eles faziam a lista voltar ao topo. }
  FVScrollBar := AValue;
  if Assigned(FVScrollBar) then
    FVScrollBar.OnScroll := @BarraScroll;
  AtualizaScroll;
end;

{ Arraste da barra (setas, pista e polegar). OnScroll so dispara com acao do
  usuario; mudancas feitas pelo codigo (AtualizaScroll) nao passam por aqui. }
procedure TDBCardGrid.BarraScroll(Sender: TObject; ScrollCode: TScrollCode;
  var ScrollPos: Integer);
var
  maxTop: Integer;
begin
  if FAtualizandoScroll or not DataSetAtivo then Exit;
  maxTop := Max(0, FVScrollBar.Max - LinhasVisiveis + 1);
  FTopRow := EnsureRange(ScrollPos, 0, maxTop);
  Invalidate;
end;

function TDBCardGrid.Template: TPanel;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to ControlCount - 1 do
    if Controls[i] is TPanel then
    begin
      Result := TPanel(Controls[i]);
      Exit;
    end;
end;

function TDBCardGrid.ColCountEfetivo: Integer;
begin
  if FColCount > 0 then Result := FColCount
  else Result := Max(1, ClientWidth div Max(1, FPanelWidth));
end;

function TDBCardGrid.RowCountEfetivo: Integer;
begin
  if FRowCount > 0 then Result := FRowCount
  else Result := Max(1, ClientHeight div Max(1, FPanelHeight));
end;

function TDBCardGrid.ColunasVisiveis: Integer;
begin
  Result := ColCountEfetivo;
end;

{ Como o DBCtrlGrid do Delphi: quando ColCount/RowCount sao definidos, a celula
  ocupa a area da grade dividida por eles; senao usa PanelWidth/PanelHeight. }
const
  MargemTopo = 8;

function TDBCardGrid.CelulaLargura: Integer;
begin
  if FColCount > 0 then Result := Max(1, ClientWidth div FColCount)
  else Result := Max(1, FPanelWidth);
end;

function TDBCardGrid.CelulaAltura: Integer;
begin
  if FRowCount > 0 then Result := Max(1, ClientHeight div FRowCount)
  else Result := Max(1, FPanelHeight);
end;

function TDBCardGrid.LinhasVisiveis: Integer;
begin
  Result := RowCountEfetivo;
end;

function TDBCardGrid.DataSetAtivo: Boolean;
begin
  Result := Assigned(DataSource) and Assigned(DataSource.DataSet) and
    DataSource.DataSet.Active;
end;

procedure TDBCardGrid.AtualizaScroll;
var
  totalLinhas, maxTop: Integer;
begin
  if not Assigned(FVScrollBar) then Exit;
  FAtualizandoScroll := True;
  try
    { Durante uma recarga (Refresh) o dataset pode estar momentaneamente sem
      registros: nao se pode prender FTopRow ao maximo nesse instante, senao a
      lista volta ao topo. So ajusta quando o total e conhecido. }
    if DataSetAtivo and (DataSource.DataSet.RecordCount > 0) then
    begin
      totalLinhas := (DataSource.DataSet.RecordCount + ColunasVisiveis - 1) div ColunasVisiveis;
      maxTop := Max(0, totalLinhas - LinhasVisiveis);
      if FTopRow > maxTop then FTopRow := maxTop;
    end
    else
      maxTop := Max(0, FTopRow);
    FVScrollBar.Min := 0;
    FVScrollBar.PageSize := LinhasVisiveis;
    FVScrollBar.LargeChange := LinhasVisiveis;
    FVScrollBar.SmallChange := 1;
    FVScrollBar.Max := Max(1, maxTop + LinhasVisiveis - 1);
    FVScrollBar.Position := FTopRow;
  finally
    FAtualizandoScroll := False;
  end;
end;

procedure TDBCardGrid.GarantirVisivel;
var
  linha, cols, rows: Integer;
begin
  if not DataSetAtivo then Exit;
  cols := ColunasVisiveis;
  rows := LinhasVisiveis;
  if DataSource.DataSet.RecordCount <= 0 then Exit;
  linha := (DataSource.DataSet.RecNo - 1) div cols;
  if linha < FTopRow then FTopRow := linha
  else if linha >= FTopRow + rows then FTopRow := linha - rows + 1;
  if FTopRow < 0 then FTopRow := 0;
end;

procedure TDBCardGrid.DataChanged;
var
  rn, total: Integer;
begin
  { eventos disparados pela propria pintura (RecNo mudando por celula) nao
    reposicionam a grade nem pedem nova pintura: isso causava o retorno ao
    topo e o laco de repintura }
  if FPintando then Exit;
  { So reposiciona a grade quando o registro atual ou o total mudou (navegacao
    ou recarga). Antes, qualquer evento do dataset chamava GarantirVisivel e a
    lista voltava para o registro atual (o topo), desfazendo a rolagem com a roda. }
  if DataSetAtivo then
  begin
    rn := DataSource.DataSet.RecNo;
    total := DataSource.DataSet.RecordCount;
  end
  else
  begin
    rn := -1;
    total := -1;
  end;
  { so a navegacao (mudanca do registro atual) reposiciona a grade; mudanca de
    total (filtro) so ajusta a rolagem em AtualizaScroll }
  if rn <> FUltimoRecNo then
  begin
    FUltimoRecNo := rn;
    GarantirVisivel;
  end;
  FUltimoTotal := total;
  AtualizaScroll;
  Invalidate;
end;

procedure TDBCardGrid.ScrollBy(Linhas: Integer);
var
  maxTop, totalLinhas: Integer;
begin
  if not DataSetAtivo then Exit;
  totalLinhas := (DataSource.DataSet.RecordCount + ColunasVisiveis - 1) div ColunasVisiveis;
  maxTop := Max(0, totalLinhas - LinhasVisiveis);
  FTopRow := EnsureRange(FTopRow + Linhas, 0, maxTop);
  { rolar nao e navegacao: registra o estado atual para que o proximo evento do
    dataset (ex.: Refresh) nao reposicione a grade de volta ao registro atual }
  FUltimoRecNo := DataSource.DataSet.RecNo;
  FUltimoTotal := DataSource.DataSet.RecordCount;
  AtualizaScroll;
  Invalidate;
end;

procedure TDBCardGrid.MoverPara(Registro: Integer);
begin
  if not DataSetAtivo then Exit;
  if DataSource.DataSet.RecordCount <= 0 then Exit;
  Registro := EnsureRange(Registro, 1, DataSource.DataSet.RecordCount);
  DataSource.DataSet.RecNo := Registro;
  GarantirVisivel;
  AtualizaScroll;
  Invalidate;
end;

procedure TDBCardGrid.Loaded;
var
  i: Integer;
begin
  inherited Loaded;
  { O painel-modelo nao aparece por si: quem desenha e este componente. }
  for i := 0 to ControlCount - 1 do
    if Controls[i] is TPanel then
      Controls[i].Visible := False;
  AtualizaScroll;
end;

procedure TDBCardGrid.Resize;
begin
  inherited Resize;
  AtualizaScroll;
end;

function TDBCardGrid.QuebraLinhas(const Texto: string; Largura: Integer): TStringList;
var
  palavras: TStringList;
  i: Integer;
  atual, cand: string;
begin
  Result := TStringList.Create;
  palavras := TStringList.Create;
  try
    palavras.Delimiter := ' ';
    palavras.StrictDelimiter := True;
    palavras.DelimitedText := Trim(Texto);
    atual := '';
    for i := 0 to palavras.Count - 1 do
    begin
      if palavras[i] = '' then Continue;
      if atual = '' then cand := palavras[i] else cand := atual + ' ' + palavras[i];
      if (atual = '') or (Canvas.TextWidth(cand) <= Largura) then
        atual := cand
      else
      begin
        Result.Add(atual);
        atual := palavras[i];
      end;
    end;
    if atual <> '' then Result.Add(atual);
  finally
    palavras.Free;
  end;
  if Result.Count = 0 then Result.Add('');
end;

procedure TDBCardGrid.DesenhaControle(C: TControl; const R: TRect);
var
  RT: TRect;
  Texto: string;
  Estilo: TTextStyle;
  Lbl: TCustomLabel;
  Acesso: TLabelAcesso;
  DS: TDataSource;
  Recorte: TRect;
  X, Y, H: Integer;
  Linhas: TStringList;
begin
  if not C.Visible then Exit;
  { imagens do modelo (icones do cartao) }
  if C is TImage then
  begin
    if Assigned(TImage(C).Picture.Graphic) and not TImage(C).Picture.Graphic.Empty then
    begin
      { icone no tamanho natural, centralizado (como o Delphi, Center=True) }
      if (TImage(C).Picture.Width <= R.Right - R.Left) and (TImage(C).Picture.Height <= R.Bottom - R.Top) then
        Canvas.Draw(R.Left + (R.Right - R.Left - TImage(C).Picture.Width) div 2,
                    R.Top + (R.Bottom - R.Top - TImage(C).Picture.Height) div 2,
                    TImage(C).Picture.Graphic)
      else
        Canvas.StretchDraw(R, TImage(C).Picture.Graphic);
    end;
    Exit;
  end;
  if not (C is TCustomLabel) then Exit;
  Lbl := TCustomLabel(C);
  Acesso := TLabelAcesso(C);

  Texto := Lbl.Caption;
  if (Lbl is TDBText) and (TDBText(Lbl).DataField <> '') then
  begin
    { Como no DBCtrlGrid do Delphi: o controle usa a fonte de dados da grade
      quando nao tem a sua propria. }
    if Assigned(TDBText(Lbl).DataSource) then DS := TDBText(Lbl).DataSource
    else DS := DataSource;
    if Assigned(DS) and Assigned(DS.DataSet) and DS.DataSet.Active then
      Texto := DS.DataSet.FieldByName(TDBText(Lbl).DataField).AsString;
  end;

  Canvas.Font.Assign(Lbl.Font);
  Canvas.Brush.Style := bsClear;
  if (not Acesso.Transparente) and (Lbl.Color <> clNone) then
  begin
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := Lbl.Color;
    Canvas.FillRect(R);
    Canvas.Brush.Style := bsClear;
  end;

  FillChar(Estilo, SizeOf(Estilo), 0);
  case Acesso.AlinhamentoTexto of
    taLeftJustify: Estilo.Alignment := taLeftJustify;
    taRightJustify: Estilo.Alignment := taRightJustify;
    else Estilo.Alignment := taCenter;
  end;
  Estilo.Layout := Acesso.LayoutTexto;
  Estilo.SingleLine := not Acesso.QuebraTexto;
  Estilo.Wordbreak := Acesso.QuebraTexto;
  Estilo.Clipping := True;
  Estilo.Opaque := False;
  Estilo.ShowPrefix := False;

  { Desenha so dentro da celula do cartao (o texto do rotulo pode ser maior). }
  { margem interna de 4 px para textos alinhados a esquerda/direita (como o
    recuo dos rotulos do DBCtrlGrid do Delphi) }
  RT := R;
  if Acesso.AlinhamentoTexto <> taCenter then
    RT := Rect(R.Left + 4, R.Top, R.Right - 4, R.Bottom);
  Recorte := Canvas.ClipRect;
  Canvas.ClipRect := Rect(Max(R.Left, FCelula.Left), Max(R.Top, FCelula.Top),
    Min(R.Right, FCelula.Right), Min(R.Bottom, FCelula.Bottom));
  try
  if Estilo.SingleLine then
  begin
    H := Canvas.TextHeight(Texto);
    case Acesso.LayoutTexto of
      tlTop: Y := RT.Top;
      tlBottom: Y := RT.Bottom - H;
      else Y := RT.Top + (RT.Bottom - RT.Top - H) div 2;
    end;
    X := RT.Left;
    Canvas.TextRect(RT, X, Y, Texto, Estilo);
  end
  else
  begin
    { quebra de linha feita aqui (medida com TextWidth): o TextRect do Qt
      nao quebra todos os textos do cartao de forma confiavel }
    Linhas := QuebraLinhas(Texto, RT.Right - RT.Left);
    H := Canvas.TextHeight('Ag') * Linhas.Count;
    case Acesso.LayoutTexto of
      tlTop: Y := RT.Top;
      tlBottom: Y := RT.Bottom - H;
      else Y := RT.Top + (RT.Bottom - RT.Top - H) div 2;
    end;
    for X := 0 to Linhas.Count - 1 do
    begin
      case Estilo.Alignment of
        taLeftJustify: H := RT.Left;
        taRightJustify: H := RT.Right - Canvas.TextWidth(Linhas[X]);
        else H := RT.Left + (RT.Right - RT.Left - Canvas.TextWidth(Linhas[X])) div 2;
      end;
      Canvas.TextOut(H, Y + X * Canvas.TextHeight('Ag'), Linhas[X]);
    end;
    Linhas.Free;
  end;
  finally
    Canvas.ClipRect := Recorte;
  end;
end;

procedure TDBCardGrid.DesenhaModelo(const Cartao: TRect; Modelo: TPanel);
{ Os filhos do modelo sao posicionados como no DBCtrlGrid do Delphi: pelo
  Align (topo, base, esquerda, direita e depois o restante = alClient) dentro
  da celula do cartao; sem Align, usam as coordenadas de projeto. Assim o
  texto cabe em celulas menores que o modelo. }
var
  i, passo: Integer;
  rem, R, Caixa: TRect;
  C: TControl;
  w, h: Integer;
begin
  if not Assigned(Modelo) then Exit;
  { o cartao fica recuado do limite da celula pela posicao do modelo (4 px no
    Delphi), e os filhos sao alinhados dentro desse retangulo }
  Caixa := Rect(Cartao.Left + Modelo.Left, Cartao.Top + Modelo.Top,
                Cartao.Right - Modelo.Left, Cartao.Bottom - Modelo.Top);
  if not FAcharPonto then
  begin
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := Modelo.Color;
    Canvas.FillRect(Caixa);
  end;
  rem := Caixa;
  for passo := 0 to 5 do
    for i := 0 to Modelo.ControlCount - 1 do
    begin
      C := Modelo.Controls[i];
      if not C.Visible then Continue;
      w := C.Width;
      h := C.Height;
      case passo of
        0: if C.Align = alTop then
           begin
             R := Rect(rem.Left, rem.Top, rem.Right, Min(rem.Bottom, rem.Top + h));
             rem.Top := R.Bottom;
           end
           else Continue;
        1: if C.Align = alBottom then
           begin
             R := Rect(rem.Left, Max(rem.Top, rem.Bottom - h), rem.Right, rem.Bottom);
             rem.Bottom := R.Top;
           end
           else Continue;
        2: if C.Align = alLeft then
           begin
             R := Rect(rem.Left, rem.Top, Min(rem.Right, rem.Left + w), rem.Bottom);
             rem.Left := R.Right;
           end
           else Continue;
        3: if C.Align = alRight then
           begin
             { posicao de projeto (Left) dentro do modelo, como o Delphi: os icones
               ficam na ordem em que foram desenhados, nao na ordem de empilhamento }
             { distancia da borda direita do modelo (preservada na celula) }
             R := Rect(Max(Caixa.Left, Caixa.Right - (Modelo.Width - C.Left - C.Width) - w),
                       rem.Top,
                       Max(Caixa.Left, Caixa.Right - (Modelo.Width - C.Left - C.Width)),
                       rem.Bottom);
             rem.Right := Min(rem.Right, R.Left);
           end
           else Continue;
        4: if C.Align = alClient then R := rem
           else Continue;
        else
          if C.Align = alNone then
            R := Rect(Caixa.Left + C.Left - Modelo.Left, Caixa.Top + C.Top - Modelo.Top,
                      Caixa.Left + C.Left - Modelo.Left + w, Caixa.Top + C.Top - Modelo.Top + h)
          else Continue;
      end;
      if FAcharPonto then
      begin
        if PtInRect(R, FPonto) then
          FAchado := C;
      end
      else if (C is TPanel) and (TPanel(C).ControlCount > 0) then
        DesenhaPainelInterno(TPanel(C), R)
      else
        DesenhaControle(C, R);
    end;
end;

{ Painel dentro do modelo (no Delphi, um TGridPanel com colunas em
  porcentagem; ex.: "1600 x 900" no cartao de Monitores). Antes so os filhos
  diretos do modelo eram desenhados e esse texto nao aparecia. Os filhos
  ficam na mesma proporcao horizontal do projeto, para acompanhar a largura
  da celula, e na posicao vertical de projeto. }
procedure TDBCardGrid.DesenhaPainelInterno(P: TPanel; const R: TRect);
var
  i, x1, x2, larg: Integer;
  C: TControl;
begin
  if not P.ParentColor then
  begin
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := P.Color;
    Canvas.FillRect(R);
  end;
  larg := P.Width;
  if larg <= 0 then Exit;
  for i := 0 to P.ControlCount - 1 do
  begin
    C := P.Controls[i];
    if not C.Visible then Continue;
    x1 := R.Left + MulDiv(C.Left, R.Right - R.Left, larg);
    x2 := R.Left + MulDiv(C.Left + C.Width, R.Right - R.Left, larg);
    DesenhaControle(C, Rect(x1, R.Top + C.Top, x2,
      Min(R.Bottom, R.Top + C.Top + C.Height)));
  end;
end;

procedure TDBCardGrid.DesenhaMoldurasVazias;
var
  r, c: Integer;
begin
  Canvas.Brush.Color := TColor($ABABAB);
  for r := 0 to LinhasVisiveis - 1 do
    for c := 0 to ColunasVisiveis - 1 do
      Canvas.FrameRect(Rect(c * CelulaLargura, MargemTopo + r * CelulaAltura,
        c * CelulaLargura + CelulaLargura, MargemTopo + r * CelulaAltura + CelulaAltura));
end;

procedure TDBCardGrid.Paint;
var
  cols, rows, r, c, rec, salvo: Integer;
  Cartao: TRect;
  ds: TDataSet;
  Modelo: TPanel;
begin
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := Color;
  Canvas.FillRect(ClientRect);
  if not DataSetAtivo or (DataSource.DataSet.RecordCount <= 0) then
  begin
    if FMoldurasSemDados then
      DesenhaMoldurasVazias;
    Exit;
  end;

  ds := DataSource.DataSet;
  Modelo := Template;
  cols := ColunasVisiveis;
  rows := LinhasVisiveis;
  salvo := ds.RecNo;
  FPintando := True;
  try
    for r := 0 to rows - 1 do
      for c := 0 to cols - 1 do
      begin
        rec := (FTopRow + r) * cols + c + 1;
        { margem superior de 8 px: o primeiro cartao nao encosta na barra de cima }
        Cartao := Rect(c * CelulaLargura, MargemTopo + r * CelulaAltura,
                       c * CelulaLargura + CelulaLargura, MargemTopo + r * CelulaAltura + CelulaAltura);
        { moldura cinza de cada celula, cheia ou vazia, como o DBCtrlGrid do
          Delphi (as celulas sem musica continuam desenhadas ate o fim da grade) }
        Canvas.Brush.Color := TColor($ABABAB);
        Canvas.FrameRect(Cartao);
        if rec > ds.RecordCount then Continue;
        ds.RecNo := rec;
        FCelula := Cartao;
        if Assigned(FOnPaintPanel) then
          FOnPaintPanel(Self, rec - 1, Canvas, Cartao);
        DesenhaModelo(Cartao, Modelo);
      end;
  finally
    { o registro original volta ainda com FPintando ligado: devolve-lo depois
      disparava DataChanged -> Invalidate, e a grade se repintava sem parar
      (CPU em ~90% na Busca Biblica depois de uma busca) }
    if (salvo >= 1) and (salvo <= ds.RecordCount) then
      ds.RecNo := salvo;
    FPintando := False;
  end;
end;

procedure TDBCardGrid.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  c, r, rec: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if not DataSetAtivo then Exit;
  if Button <> mbLeft then Exit;
  c := X div CelulaLargura;
  r := (Y - MargemTopo) div CelulaAltura;
  if (c < 0) or (c >= ColunasVisiveis) or (r < 0) or (r >= LinhasVisiveis) then Exit;
  rec := (FTopRow + r) * ColunasVisiveis + c + 1;
  if (rec < 1) or (rec > DataSource.DataSet.RecordCount) then Exit;
  if CanFocus then SetFocus;
  DataSource.DataSet.RecNo := rec;
  Invalidate;

  { Como no DBCtrlGrid do Delphi: o clique vai para o controle do modelo que
    esta sob o mouse (ex.: os icones Slide Cantado, Playback, Sem Audio,
    Arquivo, Letra, cada um com a sua Tag). Sem filho com OnClick ali, vale
    o OnClick da grade. As posicoes sao as mesmas do desenho (DesenhaModelo). }
  FAchado := nil;
  FPonto := Point(X, Y);
  FAcharPonto := True;
  try
    DesenhaModelo(Rect(c * CelulaLargura, MargemTopo + r * CelulaAltura,
                       c * CelulaLargura + CelulaLargura,
                       MargemTopo + r * CelulaAltura + CelulaAltura), Template);
  finally
    FAcharPonto := False;
  end;

  if (FAchado <> nil) and Assigned(TControlAcesso(FAchado).OnClick) then
    TControlAcesso(FAchado).OnClick(FAchado)
  else
    Click;
end;

procedure TDBCardGrid.KeyDown(var Key: Word; Shift: TShiftState);
var
  cols, rows, atual: Integer;
begin
  inherited KeyDown(Key, Shift);
  if not DataSetAtivo then Exit;
  if DataSource.DataSet.RecordCount <= 0 then Exit;
  cols := ColunasVisiveis;
  rows := LinhasVisiveis;
  atual := DataSource.DataSet.RecNo;
  case Key of
    VK_LEFT: MoverPara(atual - 1);
    VK_RIGHT: MoverPara(atual + 1);
    VK_UP: MoverPara(atual - cols);
    VK_DOWN: MoverPara(atual + cols);
    VK_PRIOR: MoverPara(atual - cols * rows);
    VK_NEXT: MoverPara(atual + cols * rows);
    VK_HOME: MoverPara(1);
    VK_END: MoverPara(DataSource.DataSet.RecordCount);
  else
    Exit;
  end;
  Key := 0;
end;

{ Sem nada a rolar (todos os cartoes a vista, como os monitores em Opcoes)
  ou ja no limite, a roda vai para a area rolavel em volta. Nao basta devolver
  False: no Qt6 o viewport do TCustomControl aceita a roda de qualquer jeito e
  ela nunca chega ao pai, e a pagina parava com o mouse sobre a grade. }
function TDBCardGrid.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer;
  MousePos: TPoint): Boolean;
var
  antes: Integer;
begin
  Result := inherited DoMouseWheel(Shift, WheelDelta, MousePos);
  if Result then Exit;
  antes := FTopRow;
  if WheelDelta > 0 then ScrollBy(-1) else ScrollBy(1);
  Result := (FTopRow <> antes) or RodaParaOPai(WheelDelta);
end;

{ rola a primeira area rolavel acima como a roda nativa faria. No Qt6 move a
  barra do proprio Qt (passo simples x linhas da roda, como o QScrollBar): o
  valueChanged avisa o LCL, que rola a area. Mudar VertScrollBar.Position
  pelo LCL deixava o Qt com a posicao antiga e a roda seguinte, fora da
  grade, voltava a partir dela. }
function TDBCardGrid.RodaParaOPai(WheelDelta: Integer): Boolean;
var
  p: TWinControl;
  {$IFDEF LCLQt6}
  barra: TQtScrollBar;
  {$ELSE}
  barra: TControlScrollBar;
  linhas: Integer;
  {$ENDIF}
begin
  Result := False;
  p := Parent;
  while (p <> nil) and not ((p is TScrollingWinControl) and
    TScrollingWinControl(p).VertScrollBar.IsScrollBarVisible) do
    p := p.Parent;
  if p = nil then Exit;
  {$IFDEF LCLQt6}
  if not p.HandleAllocated then Exit;
  barra := TQtAbstractScrollArea(p.Handle).verticalScrollBar;
  barra.setValue(barra.getValue - WheelDelta *
    QAbstractSlider_singleStep(QAbstractSliderH(barra.Widget)) *
    QApplication_wheelScrollLines() div 120);
  {$ELSE}
  barra := TScrollingWinControl(p).VertScrollBar;
  linhas := Max(1, Mouse.WheelScrollLines);
  barra.Position := barra.Position - WheelDelta * Max(1, barra.Page div linhas div 6) * linhas div 120;
  {$ENDIF}
  Result := True;
end;

end.
