unit uCamposEstilo;

{ Campos (combo, campo numerico, campo de texto) no tamanho do layout do
  Delphi em qualquer estilo do Qt.

  O .dfm foi desenhado para campos de 21-24 px. No Qt cada estilo pede o seu
  tamanho: Fusion 23-24, Breeze 29-32 e, no Kvantum, depende do tema (no
  Glove-light um combo somente-leitura pede 41 px, quase o dobro de um campo
  de texto). Os ajustes daqui valem so onde o estilo passa do layout:

  - CombosNaAlturaDoEstilo: quando o tema pede combos bem mais altos que um
    campo de texto (mais de 4 px), os combos ficam com a altura de um campo
    de texto do proprio estilo. No Fusion e no Breeze a diferenca e de 1 a
    3 px e nada muda.
  - SpinsNaLarguraDoLayout: o Kvantum impoe ao campo numerico uma largura
    minima maior que a do layout; a celula cortava os botoes -/+.
  - PainelCresceComFilhos: painel de altura fixa que corta um campo do
    estilo cresce so o que falta (nunca diminui). }

{$mode objfpc}{$H+}

interface

uses
  Classes, Controls, StdCtrls, Spin, Forms;

procedure CombosNaAlturaDoEstilo(pai: TWinControl);
procedure SpinsNaLarguraDoLayout(pai: TWinControl);
procedure PainelCresceComFilhos(pnl: TWinControl);

implementation

uses
  Math{$IFNDEF MSWINDOWS}, qt6, qtwidgets{$ENDIF};

type
  TCtlAcesso = class(TControl);

  TCrescePainel = class
    procedure FilhoResize(Sender: TObject);
  end;

var
  AlturaCombo: Integer = -1; { -1: ainda nao medido; 0: estilo nao precisa }
  Cresce: TCrescePainel = nil;

{ Mede uma vez, num formulario oculto, a altura que o estilo pede para um
  combo somente-leitura e para um campo de texto. }
procedure MedeEstilo;
var
  f: TForm;
  cb: TComboBox;
  ed: TEdit;
  w, hCombo, hEdit: Integer;
begin
  AlturaCombo := 0;
  f := TForm.CreateNew(nil);
  try
    cb := TComboBox.Create(f);
    cb.Style := csDropDownList;
    cb.Parent := f;
    ed := TEdit.Create(f);
    ed.Parent := f;
    cb.HandleNeeded;
    ed.HandleNeeded;
    w := 0; hCombo := 0; hEdit := 0;
    cb.GetPreferredSize(w, hCombo);
    w := 0;
    ed.GetPreferredSize(w, hEdit);
    if (hEdit > 0) and (hCombo > hEdit + 4) then
      AlturaCombo := hEdit + 2;
  finally
    f.Free;
  end;
end;

procedure CombosNaAlturaDoEstilo(pai: TWinControl);
var
  i: Integer;
  c: TControl;
begin
  if AlturaCombo < 0 then
    MedeEstilo;
  if AlturaCombo = 0 then
    Exit;
  for i := 0 to pai.ControlCount - 1 do
  begin
    c := pai.Controls[i];
    if (c is TCustomComboBox) and TCustomComboBox(c).AutoSize and
       (TCustomComboBox(c).Style in [csDropDown, csDropDownList]) then
    begin
      TCustomComboBox(c).AutoSize := False;
      c.Height := Max(c.Height, AlturaCombo);
    end
    else if c is TWinControl then
      CombosNaAlturaDoEstilo(TWinControl(c));
  end;
end;

procedure SpinsNaLarguraDoLayout(pai: TWinControl);
{$IFNDEF MSWINDOWS}
var
  i: Integer;
  c: TControl;
  w: QWidgetH;
{$ENDIF}
begin
{$IFNDEF MSWINDOWS}
  for i := 0 to pai.ControlCount - 1 do
  begin
    c := pai.Controls[i];
    if (c is TCustomFloatSpinEdit) and TWinControl(c).HandleAllocated then
    begin
      w := TQtWidget(TWinControl(c).Handle).Widget;
      if QWidget_minimumWidth(w) > c.Width then
      begin
        QWidget_setMinimumWidth(w, 0);
        TQtWidget(TWinControl(c).Handle).setGeometry(c.BoundsRect);
      end;
    end
    else if c is TWinControl then
      SpinsNaLarguraDoLayout(TWinControl(c));
  end;
{$ENDIF}
end;

procedure TCrescePainel.FilhoResize(Sender: TObject);
var
  pnl: TWinControl;
  i, h: Integer;
  c: TControl;
begin
  pnl := TControl(Sender).Parent;
  if pnl = nil then Exit;
  { so cresce se algum campo passa da borda (no Fusion nada muda) }
  h := pnl.Height;
  for i := 0 to pnl.ControlCount - 1 do
  begin
    c := pnl.Controls[i];
    if c.Visible and (c.Align = alNone) and (c.Top + c.Height > pnl.ClientHeight) then
      h := Max(h, c.Top + c.Height + 3 + (pnl.Height - pnl.ClientHeight));
  end;
  if h <> pnl.Height then
    pnl.Height := h;
end;

procedure PainelCresceComFilhos(pnl: TWinControl);
var
  i: Integer;
  c: TControl;
begin
  if Cresce = nil then
    Cresce := TCrescePainel.Create;
  c := nil;
  for i := 0 to pnl.ControlCount - 1 do
    if (pnl.Controls[i] is TWinControl) and (pnl.Controls[i].Align = alNone) then
    begin
      c := pnl.Controls[i];
      if not Assigned(TCtlAcesso(c).OnResize) then
        TCtlAcesso(c).OnResize := @Cresce.FilhoResize;
    end;
  { ajusta ja: os campos podem ter chegado ao tamanho do estilo antes }
  if c <> nil then
    Cresce.FilhoResize(c);
end;

finalization
  Cresce.Free;
end.
