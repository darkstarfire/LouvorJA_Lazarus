unit fmMonitorSorteio;

{ Port de fmMonitorSorteio.pas/.dfm (Delphi + BusinessSkinForm).

  Monitor do sorteio: janela flutuante (BorderStyle=bsNone) com a lista de
  itens (esquerda), a lista dos j� sorteados (direita) e a grande marca
  do n�mero sorteado no centro, mais uma barra de progresso na base.

  Mapeamentos Delphi -> LCL:
  - TbsSkinExPanel (alLeft/alRight, com bot�o de fechar) -> TPanel alLeft/alRight.
    O LCL TPanel n�o tem OnClose/ShowCloseButton: o fechamento dos pain�is
    laterais n�o � reproduzido (n�o impacta o fluxo do sorteio).
  - TbsSkinOfficeListBox (lbSorteio, com checkboxes) -> TCheckListBox.
  - TbsSkinOfficeListBox (lbSorteado, sem checkboxes) -> TListBox.
  - TbsSkinGauge (gSorteio, alBottom, altura 6) -> TProgressBar alBottom.
  - TImage (imgSorteio, Center/Stretch/Transparent) -> TImage.
  - TbsBusinessSkinForm -> form nativo LCL (BorderStyle=bsNone). }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls, ComCtrls,
  CheckLst, LCLType;

type
  TfMonitorSorteio = class(TForm)
    pnlSorteio: TPanel;
    imgSorteio: TImage;
    lmdSorteio: TLabel;
    gSorteio: TProgressBar;
    pnlSorteioE: TPanel;
    lblpnlSorteioETit: TLabel;
    lbSorteio: TCheckListBox;
    pnlSorteioD: TPanel;
    lblpnlSorteioDTit: TLabel;
    lbSorteado: TListBox;
    procedure FormActivate(Sender: TObject);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure lbSorteioItemCheckClick(Sender: TObject);
  private
    procedure CreateParams(var Params: TCreateParams); override;
  public
    { Public declarations }
  end;

var
  fMonitorSorteio: TfMonitorSorteio;

implementation

{$R *.lfm}

uses
  fmMenu;

procedure TfMonitorSorteio.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  if fmMenu.fmIndex.ckMesmaJanela.Checked then
    Exit;
  Params.WndParent := 0;
end;

procedure TfMonitorSorteio.FormActivate(Sender: TObject);
begin
  fmMenu.fmIndex.btExp_Sorteio.ImageIndex := 11;
end;

procedure TfMonitorSorteio.FormClose(Sender: TObject; var aAction: TCloseAction);
begin
  fmMenu.fmIndex.fadeJanela(Self, 0);
  fmMenu.fmIndex.btExp_Sorteio.ImageIndex := 10;
end;

procedure TfMonitorSorteio.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmMenu.fmIndex.FormKeyUp(Sender, Key, Shift);
end;

procedure TfMonitorSorteio.lbSorteioItemCheckClick(Sender: TObject);
var
  i: Integer;
begin
  i := lbSorteio.ItemIndex;
  if (i < 0) then
    Exit;
  fmMenu.fmIndex.lbSorteio.ItemIndex := i;
  fmMenu.fmIndex.lbSorteio.Checked[i] := lbSorteio.Checked[i];
  fmMenu.fmIndex.lbSorteioItemCheckClick(Sender);
end;

end.
