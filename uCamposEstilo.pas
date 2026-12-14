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
  Classes, Controls, StdCtrls, Spin, ComCtrls, Forms;

procedure CombosNaAlturaDoEstilo(pai: TWinControl);
procedure BarrasDeProgressoVerdes(pai: TWinControl);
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

{ Barras de progresso (gauges do Delphi, skin 'gauge' do Office2016 Azul):
  o preenchimento e verde #00B213 (lido da bitmap do skin). O Qt pinta o
  preenchimento com a cor de destaque da paleta (azul). So o preenchimento
  muda; posicao, valor e visibilidade continuam os do Delphi. }
procedure PintaBarraVerde(pb: TProgressBar);
{$IFNDEF MSWINDOWS}
var
  folha: WideString;
begin
  { sem HandleNeeded: criar o widget de uma barra de aba oculta na hora faz
    o Qt tentar focar uma janela invisivel ao trocar de pagina }
  if not pb.HandleAllocated then
    Exit;
  { skin do Delphi: trilho cinza claro (#E8E8E8) com borda cinza (#A6A6A6) }
  folha := 'QProgressBar { background-color: #E8E8E8; border: 1px solid #A6A6A6; } ' +
           'QProgressBar::chunk { background-color: #00B213; }';
  QWidget_setStyleSheet(TQtWidget(pb.Handle).Widget, @folha);
end;
{$ELSE}
begin
end;
{$ENDIF}

type
  { Gancho no OnShow da aba (ou do formulario) que contem uma barra ainda sem
    widget: quando a pagina aparece, cria os widgets dela e pinta as barras. }
  TGanchoVerde = class
    FPai: TWinControl;
    FPrev: TNotifyEvent;
    procedure Mostrou(Sender: TObject);
  end;

var
  GanchosVerdes: TList = nil;

procedure TGanchoVerde.Mostrou(Sender: TObject);
begin
  if Assigned(FPrev) then
    FPrev(Sender);
  FPai.HandleNeeded;
  BarrasDeProgressoVerdes(FPai);
end;

function JaTemGancho(pai: TWinControl): Boolean;
var
  i: Integer;
begin
  Result := False;
  if GanchosVerdes = nil then Exit;
  for i := 0 to GanchosVerdes.Count - 1 do
    if TGanchoVerde(GanchosVerdes[i]).FPai = pai then
      Exit(True);
end;

procedure RegistraGancho(pb: TProgressBar);
var
  p: TWinControl;
  g: TGanchoVerde;
begin
  p := pb.Parent;
  while (p <> nil) and not ((p is TTabSheet) or (p is TCustomForm)) do
    p := p.Parent;
  if (p = nil) or JaTemGancho(p) then
    Exit;
  if GanchosVerdes = nil then
    GanchosVerdes := TList.Create;
  g := TGanchoVerde.Create;
  g.FPai := p;
  if p is TTabSheet then
  begin
    g.FPrev := TTabSheet(p).OnShow;
    TTabSheet(p).OnShow := @g.Mostrou;
  end
  else
  begin
    g.FPrev := TCustomForm(p).OnShow;
    TCustomForm(p).OnShow := @g.Mostrou;
  end;
  GanchosVerdes.Add(g);
end;

procedure BarrasDeProgressoVerdes(pai: TWinControl);
var
  i: Integer;
  c: TControl;
begin
  for i := 0 to pai.ControlCount - 1 do
  begin
    c := pai.Controls[i];
    if c is TProgressBar then
    begin
      if TProgressBar(c).HandleAllocated then
        PintaBarraVerde(TProgressBar(c))
      else
        RegistraGancho(TProgressBar(c));
    end
    else if c is TWinControl then
      BarrasDeProgressoVerdes(TWinControl(c));
  end;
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

procedure LiberaGanchosVerdes;
var
  i: Integer;
begin
  if GanchosVerdes = nil then
    Exit;
  for i := 0 to GanchosVerdes.Count - 1 do
    TObject(GanchosVerdes[i]).Free;
  GanchosVerdes.Free;
  GanchosVerdes := nil;
end;

finalization
  Cresce.Free;
  LiberaGanchosVerdes;
end.
