unit fmItensAgendados;

{ Port de fmItensAgendados.pas/.dfm (Delphi + BusinessSkinForm).

  Editor de itens agendados: janela flutuante (BorderStyle=bsNone) com
  painel de categoria (nome) e painel de item (arquivo), mais botoes
  Salvar/Excluir na base.

  O Delphi depende de TbsBusinessSkinForm, TbsSkinEdit, TbsSkinFileEdit,
  TbsSkinLabel, TbsSkinButton e TGridPanel que nao existem no LCL/Qt6.
  Este port e uma versao simplificada que mantem a aparencia (paineis
  superiores e botoes na base) e o contrato publico (id, tipo), sem a
  logica de banco de dados (cdsCategoriasItensAgendados/cdsItensAgendados)
  ainda nao portada.

  Mapeamentos Delphi -> LCL:
  - TbsBusinessSkinForm -> form nativo LCL (BorderStyle=bsNone).
  - TbsSkinPanel -> TPanel.
  - TbsSkinEdit/TbsSkinFileEdit -> TEdit.
  - TbsSkinLabel -> TLabel.
  - TbsSkinButton -> TSpeedButton com DM.ico_24x24.
  - TGridPanel -> TPanel com Left/Top/Width/Height gravados.

  Contrato publico mantido: id, tipo. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls, Buttons,
  LCLType;

type
  TfItensAgendados = class(TForm)
    pnlCategoria: TPanel;
    lblDescricao: TLabel;
    txtCategoria: TEdit;
    pnlItem: TPanel;
    lblArquivo: TLabel;
    txtArquivo: TEdit;
    txtArquivoInfo: TEdit;
    GridPanel2: TPanel;
    btSave: TSpeedButton;
    btDel: TSpeedButton;
    procedure FormActivate(Sender: TObject);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure btSaveClick(Sender: TObject);
    procedure btDelClick(Sender: TObject);
    procedure txtArquivoButtonClick(Sender: TObject);
  private
    procedure CreateParams(var Params: TCreateParams); override;
  public
    id: string;
    tipo: string;
  end;

var
  fItensAgendados: TfItensAgendados;

implementation

{$R *.lfm}

uses
  fmMenu, fmIniciando;

procedure TfItensAgendados.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  if fmMenu.fmIndex.ckMesmaJanela.Checked then
    Exit;
  Params.WndParent := 0;
end;

procedure TfItensAgendados.FormActivate(Sender: TObject);
begin
  if (tipo = 'CATEGORIA') then
  begin
    Caption := 'Editar Categoria';
    pnlCategoria.Visible := True;
    pnlItem.Visible := False;
  end
  else
  begin
    Caption := 'Editar Item';
    pnlCategoria.Visible := False;
    pnlItem.Visible := True;
  end;
end;

procedure TfItensAgendados.FormClose(Sender: TObject; var aAction: TCloseAction);
begin
  fmMenu.fmIndex.fadeJanela(Self, 0);
end;

procedure TfItensAgendados.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmMenu.fmIndex.FormKeyUp(Sender, Key, Shift);
end;

procedure TfItensAgendados.btSaveClick(Sender: TObject);
begin
  { Stub: logica completa de salvamento via cdsCategoriasItensAgendados/
    cdsItensAgendados sera implementada quando os datasets forem portados. }
  Close;
end;

procedure TfItensAgendados.btDelClick(Sender: TObject);
begin
  { Stub: logica completa de exclusao sera implementada quando os datasets
    forem portados. }
  Close;
end;

procedure TfItensAgendados.txtArquivoButtonClick(Sender: TObject);
begin
  { Stub: selecao de arquivo sera implementada quando o dialogo de arquivo
    estiver integrado. }
end;

end.
