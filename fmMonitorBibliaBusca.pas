unit fmMonitorBibliaBusca;

{ Port de fmMonitorBibliaBusca.pas/.dfm (Delphi + BusinessSkinForm).

  Monitor de busca biblica: janela flutuante (BorderStyle=bsNone) com painel
  branco (pnlBibliaBusca) preenchendo a tela, imagem de fundo (imgBibliaBusca)
  e dois labels de texto (lmdBibliaBuscaTxt e lmdBibliaBuscaInfo) sobre a imagem.

  Mapeamentos Delphi -> LCL:
  - TbsBusinessSkinForm -> form nativo LCL (BorderStyle=bsNone).
  - TImage (imgBibliaBusca, Center/Stretch/Transparent) -> TImage.
  - TLabel (lmdBibliaBuscaTxt/lmdBibliaBuscaInfo) -> TLabel. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls, LCLType;

type
  TfMonitorBibliaBusca = class(TForm)
    pnlBibliaBusca: TPanel;
    imgBibliaBusca: TImage;
    lmdBibliaBuscaTxt: TLabel;
    lmdBibliaBuscaInfo: TLabel;
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure FormActivate(Sender: TObject);
  private
    procedure CreateParams(var Params: TCreateParams); override;
  public
    { Public declarations }
  end;

var
  fMonitorBibliaBusca: TfMonitorBibliaBusca;

implementation

{$R *.lfm}

uses
  fmMenu;

procedure TfMonitorBibliaBusca.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  if fmMenu.fmIndex.ckMesmaJanela.Checked then
    Exit;
  Params.WndParent := 0;
end;

procedure TfMonitorBibliaBusca.FormActivate(Sender: TObject);
begin
  fmMenu.fmIndex.btExp_BibliaBusca.ImageIndex := 11;
end;

procedure TfMonitorBibliaBusca.FormClose(Sender: TObject; var aAction: TCloseAction);
begin
  fmMenu.fmIndex.fadeJanela(Self, 0);
  fmMenu.fmIndex.btExp_BibliaBusca.ImageIndex := 10;
end;

procedure TfMonitorBibliaBusca.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmMenu.fmIndex.FormKeyUp(Sender, Key, Shift);
end;

end.
