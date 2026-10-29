unit fmMonitorPainelDinamico;

{ Port de fmMonitorPainelDinamico.pas/.dfm (Delphi + BusinessSkinForm).

  Monitor de painel dinamico: janela flutuante (BorderStyle=bsNone) com um
  painel branco (pnlTxtPainelD) preenchendo a tela, uma imagem de fundo
  (imgTxtPainelD) e um label grande centralizado (lmdTxtPainelD) que recebe o
  texto do menu principal.

  Mapeamentos Delphi -> LCL:
  - TbsBusinessSkinForm -> form nativo LCL (BorderStyle=bsNone).
  - TImage (imgTxtPainelD, Center/Stretch/Transparent) -> TImage.
  - TLabel (lmdTxtPainelD, alClient, taCenter) -> TLabel. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls, LCLType;

type
  TfMonitorPainelDinamico = class(TForm)
    pnlTxtPainelD: TPanel;
    imgTxtPainelD: TImage;
    lmdTxtPainelD: TLabel;
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure FormActivate(Sender: TObject);
  private
    procedure CreateParams(var Params: TCreateParams); override;
  public
    { Public declarations }
  end;

var
  fMonitorPainelDinamico: TfMonitorPainelDinamico;

implementation

{$R *.lfm}

uses
  fmMenu;

procedure TfMonitorPainelDinamico.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  if fmMenu.fmIndex.ckMesmaJanela.Checked then
    Exit;
  Params.WndParent := 0;
end;

procedure TfMonitorPainelDinamico.FormActivate(Sender: TObject);
begin
  fmMenu.fmIndex.btExp_PainelD.ImageIndex := 11;
end;

procedure TfMonitorPainelDinamico.FormClose(Sender: TObject; var aAction: TCloseAction);
begin
  fmMenu.fmIndex.fadeJanela(Self, 0);
  fmMenu.fmIndex.btExp_PainelD.ImageIndex := 10;
end;

procedure TfMonitorPainelDinamico.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmMenu.fmIndex.FormKeyUp(Sender, Key, Shift);
end;

end.
