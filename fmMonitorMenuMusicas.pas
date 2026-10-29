unit fmMonitorMenuMusicas;

{ Port de fmMonitorMenuMusicas.pas/.dfm (Delphi + BusinessSkinForm).

  Monitor de menu de musicas: janela flutuante (BorderStyle=bsNone) com
  painel superior (titulo/subtitulo/capa) e grade de musicas abaixo.

  Mapeamentos Delphi -> LCL:
  - TbsBusinessSkinForm -> form nativo LCL (BorderStyle=bsNone).
  - TDBCtrlGrid -> TDBGrid (mesmo nome DBCtrlGrid, pois o fmMenu ajusta
    .DataSource). Linhas de 52px, fundo #232323, separador #5395026;
    icones de acao empacotados à direita em colunas de 40px.
  - Painel superior com imgCapa (alLeft) e lblTitulo/lblSubtitulo empilhados
    (alClient nas duas metades). }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls, DbGrids, LCLType;

type
  TfMonitorMenuMusicas = class(TForm)
    Panel1: TPanel;
    DBCtrlGrid: TDBGrid;
    Panel2: TPanel;
    Panel4: TPanel;
    imgCapa: TImage;
    lblTitulo: TLabel;
    lblSubtitulo: TLabel;
    procedure FormActivate(Sender: TObject);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
  private
    procedure CreateParams(var Params: TCreateParams); override;
  public
    { Public declarations }
  end;

var
  fMonitorMenuMusicas: TfMonitorMenuMusicas;

implementation

{$R *.lfm}

uses
  fmMenu;

procedure TfMonitorMenuMusicas.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  if fmMenu.fmIndex.ckMesmaJanela.Checked then
    Exit;
  Params.WndParent := 0;
end;

procedure TfMonitorMenuMusicas.FormActivate(Sender: TObject);
begin
  { Sem equivalente de btExp_MenuMusicas no monitor; nao altera estado do botao. }
end;

procedure TfMonitorMenuMusicas.FormClose(Sender: TObject; var aAction: TCloseAction);
begin
  fmMenu.fmIndex.fadeJanela(Self, 0);
end;

procedure TfMonitorMenuMusicas.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmMenu.fmIndex.FormKeyUp(Sender, Key, Shift);
end;

end.
