unit fmMonitorCronometroCulto;

{ Port de fmMonitorCronometroCulto.pas/.dfm (Delphi + BusinessSkinForm).

  Monitor de cronometro de culto: janela flutuante (BorderStyle=bsNone)
  com painel branco (pnlEscSB) preenchendo a tela, imagem de fundo
  (imgEscSB), dois labels de tempo centralizados (lmdEscSb e lmdEscSbR)
  e barra de progresso na base (gEscSbR).

  Mapeamentos Delphi -> LCL:
  - TbsBusinessSkinForm -> form nativo LCL (BorderStyle=bsNone).
  - TbsSkinGauge (gEscSbR, alBottom) -> TProgressBar alBottom.
  - TImage (imgEscSB, Center/Stretch/Transparent) -> TImage.
  - TLabel (lmdEscSb/lmdEscSbR) -> TLabel.
  - FormResize reposiciona os labels dentro de pnlEscSB. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls, ComCtrls,
  LCLType;

type
  TfMonitorCronometroCulto = class(TForm)
    pnlEscSB: TPanel;
    imgEscSB: TImage;
    lmdEscSbR: TLabel;
    lmdEscSb: TLabel;
    gEscSbR: TProgressBar;
    procedure FormActivate(Sender: TObject);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormResize(Sender: TObject);
  private
    procedure CreateParams(var Params: TCreateParams); override;
  public
    { Public declarations }
  end;

var
  fMonitorCronometroCulto: TfMonitorCronometroCulto;

implementation

{$R *.lfm}

uses
  fmMenu;

procedure TfMonitorCronometroCulto.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  if fmMenu.fmIndex.ckMesmaJanela.Checked then
    Exit;
  Params.WndParent := 0;
end;

procedure TfMonitorCronometroCulto.FormActivate(Sender: TObject);
begin
  fmMenu.fmIndex.btExp_EscolaSabatina.ImageIndex := 11;
end;

procedure TfMonitorCronometroCulto.FormClose(Sender: TObject;
  var aAction: TCloseAction);
begin
  fmMenu.fmIndex.fadeJanela(Self, 0);
  fmMenu.fmIndex.btExp_EscolaSabatina.ImageIndex := 10;
end;

procedure TfMonitorCronometroCulto.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmMenu.fmIndex.FormKeyUp(Sender, Key, Shift);
end;

procedure TfMonitorCronometroCulto.FormResize(Sender: TObject);
begin
  lmdEscSb.Top := 0;
  lmdEscSb.Left := 0;
  lmdEscSb.Width := pnlEscSB.Width;
  lmdEscSb.Height := Round(pnlEscSB.Height / 2);
  lmdEscSbR.Top := Round(pnlEscSB.Height / 2);
  lmdEscSbR.Left := 0;
  lmdEscSbR.Width := pnlEscSB.Width;
  lmdEscSbR.Height := Round(pnlEscSB.Height / 2);
end;

end.
