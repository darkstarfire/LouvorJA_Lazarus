unit fmMonitorCronometro;

{ Port de fmMonitorCronometro.pas/.dfm (Delphi + BusinessSkinForm).

  Monitor de cronometro: janela flutuante (BorderStyle=bsNone) com painel
  principal branco (pnlCrono) contendo imagem de fundo (imgCrono) e o tempo
  grande centralizado (lmdCrono), barra de progresso na base (gCrono) e um
  painel lateral direito com a lista de tempos gravados (pnlTempoGravado +
  lbCrono).

  Mapeamentos Delphi -> LCL:
  - TbsBusinessSkinForm -> form nativo LCL (BorderStyle=bsNone).
  - TbsSkinExPanel (pnlTempoGravado, alRight) -> TPanel alRight.
  - TbsSkinOfficeListBox (lbCrono, sem checkboxes) -> TListBox alClient.
  - TbsSkinGauge (gCrono, alBottom) -> TProgressBar alBottom.
  - TImage (imgCrono, Center/Stretch/Transparent) -> TImage.
  - TLabel (lmdCrono, alClient, taCenter) -> TLabel. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls, ComCtrls,
  LCLType;

type
  TfMonitorCronometro = class(TForm)
    pnlCrono: TPanel;
    imgCrono: TImage;
    lmdCrono: TLabel;
    gCrono: TProgressBar;
    pnlTempoGravado: TPanel;
    lbCrono: TListBox;
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure FormActivate(Sender: TObject);
  private
    procedure CreateParams(var Params: TCreateParams); override;
  public
    { Public declarations }
  end;

var
  fMonitorCronometro: TfMonitorCronometro;

implementation

{$R *.lfm}

uses
  fmMenu;

procedure TfMonitorCronometro.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  if fmMenu.fmIndex.ckMesmaJanela.Checked then
    Exit;
  Params.WndParent := 0;
end;

procedure TfMonitorCronometro.FormActivate(Sender: TObject);
begin
  fmMenu.fmIndex.btExp_Cronometro.ImageIndex := 11;
end;

procedure TfMonitorCronometro.FormClose(Sender: TObject; var aAction: TCloseAction);
begin
  fmMenu.fmIndex.fadeJanela(Self, 0);
  fmMenu.fmIndex.btExp_Cronometro.ImageIndex := 10;
end;

procedure TfMonitorCronometro.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmMenu.fmIndex.FormKeyUp(Sender, Key, Shift);
end;

end.
