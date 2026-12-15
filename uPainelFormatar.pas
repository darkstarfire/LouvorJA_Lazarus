unit uPainelFormatar;

{ Paineis "Formatar..." (Biblia, Busca Biblica, Cronometro de Culto, Sorteio,
  Cronometro, Painel Dinamico e Relogio) com o desenho do Delphi em qualquer
  estilo do Qt.

  - TfmPainelFormatar: o TbsSkinExPanel do Delphi - contorno, barra de titulo
    cinza com "Formatar..." e o "x" que fecha o painel (OnFechar). Tambem os
    paineis Livros, Capitulos, Versiculos e Historico da Biblia; sem OnFechar
    nao ha "x".
  - TfmGrupoFormatar: o TbsSkinGroupBox com CaptionMode - contorno e titulo
    centralizado sobre a faixa cinza. Com Separador, desenha acima do grupo a
    linha esmaecida do TbsSkinDivider.
  - AjustaCamposFormatar: icone do campo de imagem; combos, campos numericos e campo de imagem com uma
    altura so, a de um campo de texto do estilo com a fonte do painel (Delphi:
    20 px), e as linhas "rotulo + campo" na altura que eles pedem.
  - IconesPosicaoImagem: os icones da lista "Posicao da Imagem".

  As medidas sao as do skin, conferidas nos prints do Delphi. As cores saem da
  cor do painel, para valerem tambem nos temas escuros. }

{$mode objfpc}{$H+}

interface

uses
  Classes, Types, Controls, ExtCtrls, Graphics, StdCtrls, EditBtn;

type
  TfmPainelFormatar = class(TPanel)
  private
    FOnFechar: TNotifyEvent;
    FHoverX: Boolean;
    function AreaX: TRect;
    procedure RealcaX(v: Boolean);
  protected
    procedure AdjustClientRect(var ARect: TRect); override;
    procedure Paint; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  published
    property OnFechar: TNotifyEvent read FOnFechar write FOnFechar;
  end;

  TfmGrupoFormatar = class(TPanel)
  private
    FSeparador: Boolean;
    function Topo: Integer;
  protected
    procedure AdjustClientRect(var ARect: TRect); override;
    procedure Paint; override;
  published
    property Separador: Boolean read FSeparador write FSeparador default False;
  end;

{ Cor a p% do caminho entre a (0) e b (100) }
function MisturaCor(a, b: TColor; p: Integer): TColor;
{ Cinza do contorno (Delphi: ABABAB sobre F1F1F1), conforme o fundo }
function CorContorno(fundo: TColor): TColor;
function CorTextoSobre(fundo: TColor): TColor;

{ Icone da lista no botao do campo (ButtonImageIndex do .dfm) }
procedure IconeCampoArquivo(campo: TFileNameEdit; lista: TImageList; indice: Integer);
procedure AjustaCamposFormatar(pnl: TfmPainelFormatar; lista: TImageList);
procedure IconesPosicaoImagem(pnl: TWinControl; lista: TImageList; primeiro: Integer);

implementation

uses
  Math, Spin, Forms, LCLIntf{$IFNDEF MSWINDOWS}, qt6, qtwidgets, qtobjects{$ENDIF};

const
  ALT_TITULO = 17;     { linha do contorno + faixa }
  ALT_SEPARADOR = 9;   { TbsSkinDivider }
  ALT_ROTULO = 20;     { margem de 5 + rotulo de 15 }
  MARGEM_CAMPO = 5;    { abaixo do campo }

function MisturaCor(a, b: TColor; p: Integer): TColor;
begin
  a := ColorToRGB(a);
  b := ColorToRGB(b);
  Result := RGBToColor(
    Red(a) + (Red(b) - Red(a)) * p div 100,
    Green(a) + (Green(b) - Green(a)) * p div 100,
    Blue(a) + (Blue(b) - Blue(a)) * p div 100);
end;

function CorTextoSobre(fundo: TColor): TColor;
begin
  fundo := ColorToRGB(fundo);
  if Red(fundo) * 299 + Green(fundo) * 587 + Blue(fundo) * 114 > 128000 then
    Result := clBlack
  else
    Result := clWhite;
end;

function CorContorno(fundo: TColor): TColor;
begin
  Result := MisturaCor(fundo, CorTextoSobre(fundo), 29);
end;

function CorFaixa(fundo: TColor): TColor;
begin
  Result := MisturaCor(fundo, CorTextoSobre(fundo), 18);
end;

{ cor de fundo do controle, ja resolvida }
function CorFundo(c: TControl): TColor;
begin
  Result := c.Color;
  if Result = clDefault then
    Result := clBtnFace;
  Result := ColorToRGB(Result);
end;

procedure DesenhaCaixa(cv: TCanvas; const r: TRect; fundo: TColor);
begin
  cv.Brush.Style := bsSolid;
  cv.Brush.Color := CorFaixa(fundo);
  cv.FillRect(r.Left, r.Top, r.Right, r.Top + ALT_TITULO);
  cv.Brush.Color := CorContorno(fundo);
  cv.FrameRect(r);
  cv.Brush.Style := bsClear;
end;

{ TfmPainelFormatar }

procedure TfmPainelFormatar.AdjustClientRect(var ARect: TRect);
begin
  inherited AdjustClientRect(ARect);
  ARect := Rect(ARect.Left + 1, ARect.Top + ALT_TITULO, ARect.Right - 1,
    ARect.Bottom - 1);
end;

function TfmPainelFormatar.AreaX: TRect;
begin
  Result := Rect(Width - 17, 2, Width - 2, ALT_TITULO - 1);
end;

procedure TfmPainelFormatar.RealcaX(v: Boolean);
var
  r: TRect;
begin
  if v = FHoverX then
    Exit;
  FHoverX := v;
  r := AreaX;
  if HandleAllocated then
    InvalidateRect(Handle, @r, False);
end;

procedure TfmPainelFormatar.Paint;
var
  fundo, texto: TColor;
  r: TRect;
  cx, cy: Integer;
begin
  fundo := CorFundo(Self);
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := fundo;
  Canvas.FillRect(ClientRect);
  DesenhaCaixa(Canvas, ClientRect, fundo);
  texto := CorTextoSobre(CorFaixa(fundo));
  Canvas.Font.Assign(Font);
  Canvas.Font.Color := texto;
  Canvas.TextOut(4, 1 + (ALT_TITULO - 1 - Canvas.TextHeight(Caption)) div 2, Caption);

  if not Assigned(FOnFechar) then
    Exit;
  r := AreaX;
  if FHoverX then
  begin
    { mesmo realce do "x" das abas de conteudo }
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := RGBToColor($E8, $11, $23);
    Canvas.FillRect(r);
    Canvas.Pen.Color := clWhite;
  end
  else
    Canvas.Pen.Color := MisturaCor(CorFaixa(fundo), texto, 65);
  cx := (r.Left + r.Right) div 2;
  cy := (r.Top + r.Bottom) div 2;
  Canvas.Pen.Width := 2;
  Canvas.Line(cx - 3, cy - 3, cx + 3, cy + 3);
  Canvas.Line(cx + 3, cy - 3, cx - 3, cy + 3);
  Canvas.Pen.Width := 1;
end;

procedure TfmPainelFormatar.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseMove(Shift, X, Y);
  RealcaX(Assigned(FOnFechar) and PtInRect(AreaX, Point(X, Y)));
end;

procedure TfmPainelFormatar.MouseLeave;
begin
  inherited MouseLeave;
  RealcaX(False);
end;

procedure TfmPainelFormatar.MouseUp(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  if (Button = mbLeft) and PtInRect(AreaX, Point(X, Y)) and Assigned(FOnFechar) then
  begin
    RealcaX(False);
    FOnFechar(Self);
  end;
end;

{ TfmGrupoFormatar }

function TfmGrupoFormatar.Topo: Integer;
begin
  if FSeparador then
    Result := ALT_SEPARADOR
  else
    Result := 0;
end;

procedure TfmGrupoFormatar.AdjustClientRect(var ARect: TRect);
begin
  inherited AdjustClientRect(ARect);
  ARect := Rect(ARect.Left + 2, ARect.Top + Topo + ALT_TITULO, ARect.Right - 2,
    ARect.Bottom - 3);
end;

procedure TfmGrupoFormatar.Paint;
var
  fundo: TColor;
  r: TRect;
  m, x: Integer;
begin
  fundo := CorFundo(Self);
  r := ClientRect;
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := fundo;
  Canvas.FillRect(r);
  if FSeparador and (r.Right > 1) then
  begin
    m := r.Right div 2;
    { ponto a ponto: GradientFill nao desenha nada com 1 px de altura }
    for x := 0 to r.Right - 1 do
      Canvas.Pixels[x, 4] := MisturaCor(CorFaixa(fundo), fundo, Abs(x - m) * 100 div m);
    r.Top := r.Top + ALT_SEPARADOR;
  end;
  DesenhaCaixa(Canvas, r, fundo);
  Canvas.Font.Assign(Font);
  Canvas.Font.Color := MisturaCor(CorFaixa(fundo), CorTextoSobre(CorFaixa(fundo)), 75);
  Canvas.TextOut((r.Right - Canvas.TextWidth(Caption)) div 2,
    r.Top + 1 + (ALT_TITULO - 1 - Canvas.TextHeight(Caption)) div 2, Caption);
end;

var
  AlturaCampo: Integer = 0;

{ Altura de um campo de texto do estilo com a fonte dos paineis. Medida uma
  vez: todos os paineis usam a mesma fonte. }
procedure MedeCampo(f: TFont);
var
  frm: TForm;
  ed: TEdit;
  w, h: Integer;
begin
  frm := TForm.CreateNew(nil);
  try
    ed := TEdit.Create(frm);
    ed.Font.Assign(f);
    ed.Parent := frm;
    ed.HandleNeeded;
    w := 0;
    h := 0;
    ed.GetPreferredSize(w, h);
    AlturaCampo := Max(20, h);
  finally
    frm.Free;
  end;
end;

procedure IconeCampoArquivo(campo: TFileNameEdit; lista: TImageList; indice: Integer);
var
  bmp: TBitmap;
begin
  campo.Spacing := 0; { colado ao campo }
  campo.Flat := True;
  bmp := TBitmap.Create;
  try
    lista.GetBitmap(indice, bmp);
    campo.Glyph.Assign(bmp);
  finally
    bmp.Free;
  end;
end;

procedure AjustaCamposFormatar(pnl: TfmPainelFormatar; lista: TImageList);

  { True se pai tem diretamente um campo do tipo "rotulo em cima" }
  function Percorre(pai: TWinControl): Boolean;
  var
    i: Integer;
    c: TControl;
  begin
    Result := False;
    for i := 0 to pai.ControlCount - 1 do
    begin
      c := pai.Controls[i];
      if c is TCustomComboBox then
      begin
        TCustomComboBox(c).AutoSize := False;
        c.Height := AlturaCampo;
        Result := True;
      end
      else if c is TFileNameEdit then
      begin
        TFileNameEdit(c).AutoSize := False;
        c.Height := AlturaCampo;
        IconeCampoArquivo(TFileNameEdit(c), lista, 0);
      end
      else if c is TCustomFloatSpinEdit then
        Result := True
      else if (c is TWinControl) and Percorre(TWinControl(c)) and
              not (pai is TfmGrupoFormatar) and (pai.Align = alTop) then
        { c e a celula; pai, a linha "Tamanho | Cor" ou "Posicao | Cor" }
        pai.Height := ALT_ROTULO + AlturaCampo + MARGEM_CAMPO;
    end;
  end;

begin
  if AlturaCampo = 0 then
    MedeCampo(pnl.Font);
  Percorre(pnl);
end;

procedure IconesPosicaoImagem(pnl: TWinControl; lista: TImageList; primeiro: Integer);
{$IFNDEF MSWINDOWS}
var
  i, j: Integer;
  c: TControl;
  bmp: TBitmap;
  icone: QIconH;
  cb: QComboBoxH;
{$ENDIF}
begin
{$IFNDEF MSWINDOWS}
  for i := 0 to pnl.ControlCount - 1 do
  begin
    c := pnl.Controls[i];
    if (c is TComboBox) and (Pos('posicaofundo', LowerCase(c.Name)) > 0) and
       TComboBox(c).HandleAllocated then
    begin
      cb := QComboBoxH(TQtComboBox(TComboBox(c).Handle).Widget);
      for j := 0 to TComboBox(c).Items.Count - 1 do
      begin
        bmp := TBitmap.Create;
        try
          lista.GetBitmap(primeiro + j, bmp);
          icone := TQtImage(bmp.Handle).AsIcon;
          QComboBox_setItemIcon(cb, j, icone);
          QIcon_destroy(icone);
        finally
          bmp.Free;
        end;
      end;
    end
    else if c is TWinControl then
      IconesPosicaoImagem(TWinControl(c), lista, primeiro);
  end;
{$ENDIF}
end;

end.
