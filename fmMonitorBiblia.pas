unit fmMonitorBiblia;

{ Port de fmMonitorBiblia.pas/.dfm (Delphi + BusinessSkinForm).

  Monitor de biblia: janela flutuante (BorderStyle=bsNone) com painel branco
  (pnlBiblia) preenchendo a tela, imagem de fundo (imgBiblia) e dois labels
  de texto (lmdBibliaTxt e lmdBibliaInfo) posicionados sobre a imagem.

  Mapeamentos Delphi -> LCL:
  - TbsBusinessSkinForm -> form nativo LCL (BorderStyle=bsNone).
  - TImage (imgBiblia, Center/Stretch/Transparent) -> TImage.
  - TLabel (lmdBibliaTxt/lmdBibliaInfo) -> TLabel. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls, LCLType;

type
  TfMonitorBiblia = class(TForm)
    pnlBiblia: TPanel;
    imgBiblia: TImage;
    lmdBibliaTxt: TLabel;
    lmdBibliaInfo: TLabel;
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure FormActivate(Sender: TObject);
  private
    procedure CreateParams(var Params: TCreateParams); override;
  public
    { Public declarations }
  end;

var
  fMonitorBiblia: TfMonitorBiblia;

implementation

{$R *.lfm}

uses
  fmMenu;

procedure TfMonitorBiblia.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  if fmMenu.fmIndex.ckMesmaJanela.Checked then
    Exit;
  Params.WndParent := 0;
end;

procedure TfMonitorBiblia.FormActivate(Sender: TObject);
begin
  fmMenu.fmIndex.btExp_Biblia.ImageIndex := 11;
end;

procedure TfMonitorBiblia.FormClose(Sender: TObject; var aAction: TCloseAction);
begin
  fmMenu.fmIndex.fadeJanela(Self, 0);
  fmMenu.fmIndex.btExp_Biblia.ImageIndex := 10;
end;

procedure TfMonitorBiblia.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmMenu.fmIndex.FormKeyUp(Sender, Key, Shift);
end;

end.
