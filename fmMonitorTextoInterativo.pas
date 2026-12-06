unit fmMonitorTextoInterativo;

{ Port de fmMonitorTextoInterativo.pas/.dfm (Delphi + BusinessSkinForm).

  Monitor de texto interativo: janela flutuante (BorderStyle=bsNone) com um
  TMemo somente-leitura (RichEdit0) preenchendo a tela, exibindo texto enviado
  pelo menu principal. Atualizado via fmMenu (RichEdit0.Lines.LoadFromStream
  e RichEdit0.Color).

  Mapeamentos Delphi -> LCL:
  - TbsSkinRichEdit -> TMemo (somente-leitura, alClient). Quebra de linha e
    barra vertical so quando precisa, como o RichEdit do Windows e o editor.
  - TbsBusinessSkinForm -> form nativo LCL (BorderStyle=bsNone). }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, LCLType;

type
  TfMonitorTextoInterativo = class(TForm)
    RichEdit0: TMemo;
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure FormActivate(Sender: TObject);
  private
    procedure CreateParams(var Params: TCreateParams); override;
  public
    { Public declarations }
  end;

var
  fMonitorTextoInterativo: TfMonitorTextoInterativo;

implementation

{$R *.lfm}

uses
  fmMenu;

procedure TfMonitorTextoInterativo.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  if fmMenu.fmIndex.ckMesmaJanela.Checked then
    Exit;
  Params.WndParent := 0;
end;

procedure TfMonitorTextoInterativo.FormActivate(Sender: TObject);
begin
  fmMenu.fmIndex.btExp_TextoInterativo.ImageIndex := 11;
end;

procedure TfMonitorTextoInterativo.FormClose(Sender: TObject; var aAction: TCloseAction);
begin
  fmMenu.fmIndex.fadeJanela(Self, 0);
  fmMenu.fmIndex.btExp_TextoInterativo.ImageIndex := 10;
end;

procedure TfMonitorTextoInterativo.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmMenu.fmIndex.FormKeyUp(Sender, Key, Shift);
end;

end.
