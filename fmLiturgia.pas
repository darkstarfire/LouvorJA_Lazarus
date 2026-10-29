unit fmLiturgia;

{ Port de fmLiturgia.pas/.dfm (Delphi + BusinessSkinForm + FireDAC/ADO).

  Edicao de item de liturgia: janela flutuante (BorderStyle=bsNone) com
  controles para tipo de item, texto, arquivo, site, hinos e itens
  agendados.

  O Delphi depende de TFDQuery/TDataSource (FireDAC), TDBLookupComboBox,
  TbsBusinessSkinForm e varios TbsSkin* que nao existem no LCL/Qt6. Este
  port e uma versao simplificada que mantem a aparencia (painel com abas
  de opcoes) e o contrato publico (id, arquivoInicial), sem a logica de
  banco de dados ainda nao portada.

  Mapeamentos Delphi -> LCL:
  - TbsBusinessSkinForm -> form nativo LCL (BorderStyle=bsNone).
  - TbsSkinButton/TbsSkinSpeedButton -> TSpeedButton com DM.ico_24x24.
  - TbsSkinEdit/TbsSkinURLEdit -> TEdit.
  - TbsSkinComboBox -> TComboBox.
  - TbsSkinStdLabel -> TLabel.
  - TbsSkinRadioButton -> TRadioButton.
  - TbsSkinColorButton -> TColorButton (ou TButton simplificado).
  - TbsSkinDBLookupComboBox/TDBLookupComboBox -> TComboBox.
  - TScrollBox -> TScrollBox.
  - TFDQuery/TDataSource -> nao ha equivalente direto no LCL sem datasets;
    os controles ligados a dataset ficam como placeholders visuais.
  - TGridPanel -> TPanel com Left/Top/Width/Height gravados.

  Contrato publico mantido: id, arquivoInicial. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls, Buttons,
  LCLType;

type
  TfLiturgia = class(TForm)
    Panel1: TPanel;
    cbItens: TComboBox;
    lblItem: TLabel;
    txtItem: TEdit;
    btAdd: TSpeedButton;
    btDel: TSpeedButton;
    pnlAnotacoes: TPanel;
    edtAnotacao: TEdit;
    pnlArquivo: TPanel;
    edtDiretorio: TEdit;
    edtDiretorioInfo: TEdit;
    pnlSite: TPanel;
    urlSite: TEdit;
    pnlItensAgendados: TPanel;
    dblItem: TComboBox;
    pnlHinos: TPanel;
    imgCapa: TImage;
    procedure FormActivate(Sender: TObject);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure cbItensChange(Sender: TObject);
    procedure btAddClick(Sender: TObject);
  private
    procedure CreateParams(var Params: TCreateParams); override;
  public
    id: string;
    arquivoInicial: string;
  end;

var
  fLiturgia: TfLiturgia;

implementation

{$R *.lfm}

uses
  fmMenu, fmIniciando;

procedure TfLiturgia.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  if fmMenu.fmIndex.ckMesmaJanela.Checked then
    Exit;
  Params.WndParent := 0;
end;

procedure TfLiturgia.FormActivate(Sender: TObject);
begin
  { Sem equivalente direto de btExp_Liturgia no monitor; nao altera estado. }
  if (Trim(id) = '') then
  begin
    btAdd.Caption := ' Adicionar';
    btDel.Visible := False;
  end
  else
  begin
    btAdd.Caption := ' Salvar';
    btDel.Visible := True;
  end;

  cbItens.ItemIndex := 0;
  cbItensChange(Sender);
end;

procedure TfLiturgia.FormClose(Sender: TObject; var aAction: TCloseAction);
begin
  fmMenu.fmIndex.fadeJanela(Self, 0);
end;

procedure TfLiturgia.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmMenu.fmIndex.FormKeyUp(Sender, Key, Shift);
end;

procedure TfLiturgia.cbItensChange(Sender: TObject);
var
  idx: Integer;
begin
  idx := cbItens.ItemIndex;

  pnlAnotacoes.Visible := (idx = 0);  // anotacao
  pnlArquivo.Visible   := (idx = 1);  // arquivo
  pnlItensAgendados.Visible := (idx = 3);  // itens agendados
  pnlHinos.Visible     := (idx = 4);  // musica
  pnlSite.Visible      := (idx = 5);  // site

  lblItem.Visible := not pnlItensAgendados.Visible;
  txtItem.Visible := not pnlItensAgendados.Visible;
end;

procedure TfLiturgia.btAddClick(Sender: TObject);
begin
  { Stub: logica completa de salvamento de item de liturgia sera implementada
    quando os datasets FireDAC/ADO forem portados. }
end;

end.
