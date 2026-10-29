unit fmMonitorRelogio;

{ Port de fmMonitorRelogio.pas/.dfm (Delphi + BusinessSkinForm).

  Monitor de relogio: janela flutuante (BorderStyle=bsNone) com o horario
  grande centralizado num painel branco, mais uma imagem de fundo. Atualizado
  periodicamente por DM.tmrRelogioTimer, que escreve em lmdRelogio.Caption e
  pnlRelogio.DoubleBuffered.

  Mapeamentos Delphi -> LCL:
  - TbsBusinessSkinForm -> form nativo LCL (BorderStyle=bsNone).
  - TImage (imgRelogio, Center/Stretch/Transparent) -> TImage.
  - TLabel (lmdRelogio, alClient, taCenter) -> TLabel. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls, LCLType;

type
  TfMonitorRelogio = class(TForm)
    pnlRelogio: TPanel;
    imgRelogio: TImage;
    lmdRelogio: TLabel;
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure FormActivate(Sender: TObject);
  private
    procedure CreateParams(var Params: TCreateParams); override;
  public
    { Public declarations }
  end;

var
  fMonitorRelogio: TfMonitorRelogio;

implementation

{$R *.lfm}

uses
  fmMenu;

procedure TfMonitorRelogio.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  if fmMenu.fmIndex.ckMesmaJanela.Checked then
    Exit;
  Params.WndParent := 0;
end;

procedure TfMonitorRelogio.FormActivate(Sender: TObject);
begin
  fmMenu.fmIndex.btExp_Relogio.ImageIndex := 11;
end;

procedure TfMonitorRelogio.FormClose(Sender: TObject; var aAction: TCloseAction);
begin
  fmMenu.fmIndex.fadeJanela(Self, 0);
  fmMenu.fmIndex.btExp_Relogio.ImageIndex := 10;
end;

procedure TfMonitorRelogio.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmMenu.fmIndex.FormKeyUp(Sender, Key, Shift);
end;

end.
