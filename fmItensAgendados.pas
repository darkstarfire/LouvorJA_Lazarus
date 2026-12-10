unit fmItensAgendados;

{ Port de fmItensAgendados.pas/.dfm (Delphi + BusinessSkinForm).

  Editor de um item agendado (arquivo de um dia) ou de uma categoria de
  itens agendados: painel de categoria (nome), painel de item (arquivo) e
  botoes Salvar/Excluir na base. Aberto em modo modal pela guia Itens
  Agendados da tela principal, que preenche id e tipo antes de exibir.

  Os dados ficam em DM.cdsCategoriasItensAgendados e DM.cdsItensAgendados
  (TBufDataset); o AfterPost/AfterDelete deles (DM.ClientDataSetSaveToFile)
  grava o XML em dir_dados, como o TClientDataSet do Delphi. As grades da
  tela principal sao ligadas aos mesmos datasets e mostram a mudanca na hora.

  Mapeamentos Delphi -> LCL:
  - TbsBusinessSkinForm -> form nativo LCL.
  - TbsSkinPanel -> TPanel; TbsSkinLabel -> TLabel; TbsSkinEdit -> TEdit.
  - TbsSkinFileEdit -> TEdit + TSpeedButton "..." (o botao abre o mesmo
    fmIndex.openDialog do Delphi).
  - TbsSkinButton -> TSpeedButton com DM.ico_24x24.
  - TGridPanel -> TPanel com Left/Top/Width/Height gravados.

  Diferencas em relacao ao Delphi (todas corrigem defeitos do original):
  - Os dados sao carregados ao exibir (OnShow), nao a cada ativacao: no
    Delphi o OnActivate recarregava o arquivo do banco quando o seletor de
    arquivo fechava, apagando a escolha feita.
  - Excluir uma categoria exclui todos os itens dela. O Delphi excluia so
    o primeiro (e, se nao achasse nenhum, o registro corrente de outra
    categoria); os itens que sobravam continuavam sendo abertos pela
    liturgia como se a categoria existisse.
  - Salvar/Excluir conferem se o registro foi encontrado antes de editar.
  - O TSpeedButton nao recebe foco: o caminho digitado e convertido para
    relativo (OnExit do Delphi) tambem ao Salvar.

  Contrato publico mantido: id, tipo. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls, Buttons,
  LCLType, DB;

type
  TfItensAgendados = class(TForm)
    pnlCategoria: TPanel;
    lblDescricao: TLabel;
    txtCategoria: TEdit;
    pnlItem: TPanel;
    lblArquivo: TLabel;
    txtArquivo: TEdit;
    btArquivo: TSpeedButton;
    txtArquivoInfo: TEdit;
    GridPanel2: TPanel;
    btSave: TSpeedButton;
    btDel: TSpeedButton;
    procedure FormActivate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure btSaveClick(Sender: TObject);
    procedure btDelClick(Sender: TObject);
    procedure txtArquivoButtonClick(Sender: TObject);
    procedure txtArquivoEnter(Sender: TObject);
    procedure txtArquivoExit(Sender: TObject);
  private
    { txtArquivo mostra o caminho completo (depois do OnEnter ou do seletor)
      e precisa voltar ao formato gravado (relativo, flag 'I') antes de
      salvar }
    FCaminhoCompleto: Boolean;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure NormalizaArquivo;
    procedure Aviso(const texto: string; campo: TWinControl);
  public
    id: string;
    tipo: string;
  end;

var
  fItensAgendados: TfItensAgendados;

implementation

{$R *.lfm}

uses
  fmMenu, fmIniciando, dmComponentes, uMensagens, uCamposEstilo;

const
  FILTRO_ARQUIVOS = 'Todos os Arquivos (*.*)|*.*';

procedure TfItensAgendados.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  if fmMenu.fmIndex.ckMesmaJanela.Checked then
    Exit;
  Params.WndParent := 0;
end;

{ Mensagem e foco no campo a corrigir. No Qt a janela pode ainda nao estar
  ativa quando a caixa de mensagem fecha: o SetFocus direto levantava
  EInvalidOperation ("Impossivel focar uma janela inativa"). }
procedure TfItensAgendados.Aviso(const texto: string; campo: TWinControl);
begin
  Application.MessageBox(PChar(texto), fmMenu.fmIndex.TITULO,
    MB_OK + MB_ICONEXCLAMATION);
  if (campo = nil) or not Visible then
    Exit;
  try
    if campo.CanFocus then
      campo.SetFocus;
  except
    on EInvalidOperation do
      ActiveControl := campo;
  end;
end;

procedure TfItensAgendados.FormShow(Sender: TObject);
begin
  FCaminhoCompleto := False;
  { no Breeze o campo do arquivo passa dos 29 px do .dfm (uCamposEstilo) }
  PainelCresceComFilhos(pnlItem);
  { tambem aqui (nao so no OnActivate): reexibida, a janela nem sempre e
    ativada de novo e ficava com o painel do modo anterior }
  pnlCategoria.Visible := (tipo = 'CATEGORIA');
  pnlItem.Visible := (tipo <> 'CATEGORIA');
  txtCategoria.Text := '';
  txtArquivo.Text := '';
  txtArquivoInfo.Text := '';
  if (tipo = 'CATEGORIA') then
  begin
    Caption := 'Editar Categoria';
    if DM.cdsCategoriasItensAgendados.Locate('ID', id, []) then
      txtCategoria.Text := DM.cdsCategoriasItensAgendados.FieldByName('NOME').AsString;
  end
  else
  begin
    Caption := 'Editar Item';
    if DM.cdsItensAgendados.Locate('ID', id, []) then
    begin
      { '/' entre aspas: a data sai dd/mm/aaaa como no Delphi, qualquer que
        seja o separador de data do sistema }
      Caption := 'Editar Item - ' + FormatDateTime('dd"/"mm"/"yyyy',
        DM.cdsItensAgendados.FieldByName('DATA').AsDateTime);
      txtArquivo.Text := DM.cdsItensAgendados.FieldByName('ARQUIVO').AsString;
      txtArquivoInfo.Text := DM.cdsItensAgendados.FieldByName('ARQUIVO_INFO').AsString;
    end;
  end;
end;

procedure TfItensAgendados.FormActivate(Sender: TObject);
begin
  pnlCategoria.Visible := (tipo = 'CATEGORIA');
  pnlItem.Visible := (tipo <> 'CATEGORIA');
end;

procedure TfItensAgendados.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmMenu.fmIndex.FormKeyUp(Sender, Key, Shift);
end;

{ Caminho completo -> formato gravado (como o OnExit do Delphi): dentro da
  pasta do programa vira relativo com flag 'I', fora dela fica com 'E'. }
procedure TfItensAgendados.NormalizaArquivo;
begin
  if not FCaminhoCompleto then
    Exit;
  txtArquivo.Text := StringReplace(txtArquivo.Text, '|', '', [rfIgnoreCase, rfReplaceAll]);
  txtArquivo.Text := fmMenu.fmIndex.verificaURL(txtArquivo.Text, txtArquivoInfo, False);
  FCaminhoCompleto := False;
end;

procedure TfItensAgendados.txtArquivoEnter(Sender: TObject);
begin
  if FCaminhoCompleto then
    Exit;
  txtArquivo.Text := fmMenu.fmIndex.verificaURL(txtArquivo.Text, txtArquivoInfo, True);
  FCaminhoCompleto := True;
end;

procedure TfItensAgendados.txtArquivoExit(Sender: TObject);
begin
  NormalizaArquivo;
end;

procedure TfItensAgendados.txtArquivoButtonClick(Sender: TObject);
var
  arq: string;
begin
  arq := fmMenu.fmIndex.openDialog('arquivo', FILTRO_ARQUIVOS, 'ItensAgendados');
  if arq <> '' then
  begin
    txtArquivo.Text := arq;
    FCaminhoCompleto := True;
    if not txtArquivo.Focused then
      NormalizaArquivo;
  end;
end;

procedure TfItensAgendados.btSaveClick(Sender: TObject);
begin
  if (tipo = 'CATEGORIA') then
  begin
    if (Trim(txtCategoria.Text) = '') then
    begin
      Aviso('Digite o nome da categoria!', txtCategoria);
      Exit;
    end;

    if not DM.cdsCategoriasItensAgendados.Locate('ID', id, []) then
    begin
      Aviso('Categoria não encontrada. Ela pode ter sido excluída.', nil);
      Close;
      Exit;
    end;
    DM.cdsCategoriasItensAgendados.Edit;
    DM.cdsCategoriasItensAgendados.FieldByName('NOME').Value := txtCategoria.Text;
    DM.cdsCategoriasItensAgendados.Post;
    Close;
  end
  else
  begin
    NormalizaArquivo;
    if (Trim(txtArquivo.Text) = '') then
    begin
      Aviso('Escolha o arquivo!', txtArquivo);
      Exit;
    end;

    if not DM.cdsItensAgendados.Locate('ID', id, []) then
    begin
      Aviso('Item não encontrado. Ele pode ter sido excluído.', nil);
      Close;
      Exit;
    end;
    DM.cdsItensAgendados.Edit;
    DM.cdsItensAgendados.FieldByName('NOME').Value := ChangeFileExt(ExtractFileName(txtArquivo.Text), '');
    DM.cdsItensAgendados.FieldByName('ARQUIVO').Value := txtArquivo.Text;
    DM.cdsItensAgendados.FieldByName('ARQUIVO_INFO').Value := txtArquivoInfo.Text;
    DM.cdsItensAgendados.Post;
    Close;
  end;
end;

procedure TfItensAgendados.btDelClick(Sender: TObject);
var
  ds: TDataSet;
  filtrado: Boolean;
begin
  if (tipo = 'CATEGORIA') then
  begin
    if not PerguntaSimNao('Deseja realmente excluir esta categoria e todos os itens agendados dela?',
      fmMenu.fmIndex.TITULO) then
      Exit;

    { todos os itens da categoria, nao so os do filtro atual da tela }
    ds := DM.cdsItensAgendados;
    filtrado := ds.Filtered;
    ds.DisableControls;
    try
      ds.Filtered := False;
      while ds.Locate('CATEGORIA', id, []) do
        ds.Delete;
    finally
      ds.Filtered := filtrado;
      ds.EnableControls;
    end;

    if DM.cdsCategoriasItensAgendados.Locate('ID', id, []) then
      DM.cdsCategoriasItensAgendados.Delete;

    fmMenu.fmIndex.pnlItensAgendados.Visible := False;
    Close;
  end
  else
  begin
    if not PerguntaSimNao('Deseja realmente excluir este item?', fmMenu.fmIndex.TITULO) then
      Exit;

    if DM.cdsItensAgendados.Locate('ID', id, []) then
      DM.cdsItensAgendados.Delete;
    Close;
  end;
end;

end.
