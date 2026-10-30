unit fmEditorSlides;

{ Port de fmEditorSlides.pas/.dfm (Delphi + BusinessSkinForm + BASS + FireDAC).

  Editor de slides de apresentação: janela flutuante (BorderStyle=bsNone,
  maximizada) com ribbon, grid de slides, painel de texto/letra, painel de
  projeção, barras de progresso e controles de áudio/tempo.

  O Delphi depende de TbsRibbon, TbsSkinDBGrid, TbsSkinGrid, TFDQuery,
  BASS (HSAMPLE/HCHANNEL), TZipFile, etc. que não existem no LCL/Qt6.
  Este port é uma versão simplificada que mantém a aparência (painéis,
  grid, memo, labels, imagens, botoes) e o contrato público (param,
  dbGrid, lblLetra, lblLetra_aux, lblSlides, imgFundo, etc.), sem a
  lógica de áudio BASS, datasets FireDAC ou zip ainda não portados.

  Mapeamentos Delphi -> LCL:
  - TbsRibbon -> ausente (não existe no LCL); painel de botões simples.
  - TbsSkinDBGrid / TbsSkinGrid -> TDBGrid / TGrid.
  - TbsSkinMemo -> TMemo.
  - TbsSkinColorButton -> TButton (cor) ou TColorButton.
  - TbsSkinCheckBox -> TCheckBox.
  - TbsSkinComboBoxEx -> TComboBox.
  - TbsSkinSpinEdit -> TSpinEdit.
  - TbsSkinStdLabel / TbsSkinLabel -> TLabel.
  - TbsSkinSpeedButton -> TSpeedButton com DM.ico_24x24.
  - TbsSkinPanel -> TPanel.
  - TbsBusinessSkinForm -> form nativo LCL (BorderStyle=bsNone).
  - TFDQuery -> não existe no LCL; grid fica vazia/placeholder.
  - BASS (HSAMPLE/HCHANNEL) -> não existe; controles de áudio são stubs.
  - TZipFile -> não existe; importação/exportação é stub.

  Contrato público mantido: id, tipo, param, dbGrid, lblLetra,
  lblLetra_aux, lblSlides, imgFundo, etc. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls, Grids,
  DBGrids, ComCtrls, Buttons, ValEdit, LCLType;

type
  TfEditorSlides = class(TForm)
    Panel1: TPanel;
    Panel4: TPanel;
    Panel5: TPanel;
    Panel6: TPanel;
    Panel7: TPanel;
    lblLetra: TLabel;
    lblLetra_aux: TLabel;
    lblSlides: TLabel;
    imgFundo: TImage;
    imgFundoTexto: TImage;
    pnlLetra: TPanel;
    textoLetra: TMemo;
    textoLetraAux: TMemo;
    tamanhoLetra: TEdit;
    tamanhoLetra_aux: TEdit;
    corLetra: TButton;
    corLetra_aux: TButton;
    corFundo: TButton;
    fundoTransparente: TCheckBox;
    posicaoFundo: TComboBox;
    dbGrid: TDBGrid;
    lbTempos: TListBox;
    gSlide: TProgressBar;
    gSlideTotal: TProgressBar;
    btNovo: TSpeedButton;
    btAbrir: TSpeedButton;
    btSalvar: TSpeedButton;
    btNovoSlide: TSpeedButton;
    btExcluiSlide: TSpeedButton;
    btDuplicaSlide: TSpeedButton;
    btProjeta: TSpeedButton;
    btPausePlay: TSpeedButton;
    btSalvarComo: TSpeedButton;
    btRemoveImagem: TSpeedButton;
    btAudio: TSpeedButton;
    btRemoveAudio: TSpeedButton;
    btGravaA: TSpeedButton;
    btGravaR: TSpeedButton;
    btRemoveGr: TSpeedButton;
    btDivideSlide: TSpeedButton;
    btMesclaSlide: TSpeedButton;
    btRes0: TSpeedButton;
    btRes43: TSpeedButton;
    btRes169: TSpeedButton;
    tmrTempo: TTimer;
    procedure FormActivate(Sender: TObject);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormResize(Sender: TObject);
  private
    procedure CreateParams(var Params: TCreateParams); override;
  public
    param: TValueListEditor;
    id: string;
    tipo: string;
    procedure btProjetaClick(Sender: TObject);
    procedure btGravaAClick(Sender: TObject);
    procedure btGravaRClick(Sender: TObject);
    procedure carregaSlide;
    procedure acaoSlide(acao: string);
    procedure pauseplay;
    procedure btNovoClick(Sender: TObject);
    procedure btNovoSlideClick(Sender: TObject);
    procedure btSalvarClick(Sender: TObject);
    procedure btAbrirClick(Sender: TObject);
    procedure btExcluiSlideClick(Sender: TObject);
    procedure btDuplicaSlideClick(Sender: TObject);
  end;

var
  fEditorSlides: TfEditorSlides;

implementation

{$R *.lfm}

uses
  fmMenu, fmIniciando, dmComponentes;

procedure TfEditorSlides.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  if fmMenu.fmIndex.ckMesmaJanela.Checked then
    Exit;
  Params.WndParent := 0;
end;

procedure TfEditorSlides.FormActivate(Sender: TObject);
begin
  { Versão simplificada: não há datasets FireDAC nem áudio BASS.
    Apenas exibe a janela vazia com os controles visíveis. }
  lblSlides.Caption := 'SLIDE 1 / 1';
  lblLetra.Caption := '';
  lblLetra_aux.Caption := '';
  textoLetra.Text := '';
  textoLetraAux.Text := '';

  { Garantir que os componentes referenciados pelo fmMenu existam }
  if not Assigned(param) then
  begin
    param := TValueListEditor.Create(Self);
    param.Parent := Self;
    param.Visible := False;
  end;
  if not Assigned(lbTempos) then
  begin
    lbTempos := TListBox.Create(Self);
    lbTempos.Parent := Self;
    lbTempos.Visible := False;
  end;

  { Liga o evento do botão Projetar (não pode ser via LFM/RTTI) }
  btProjeta.OnClick := @btProjetaClick;
end;

procedure TfEditorSlides.FormClose(Sender: TObject; var aAction: TCloseAction);
begin
  fmMenu.fmIndex.fadeJanela(Self, 0);
end;

procedure TfEditorSlides.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmMenu.fmIndex.FormKeyUp(Sender, Key, Shift);
end;

procedure TfEditorSlides.FormResize(Sender: TObject);
begin
  { Ajuste de layout pode ser implementado aqui quando necessário. }
end;

procedure TfEditorSlides.btProjetaClick(Sender: TObject);
var
  audio: boolean;
  arq: string;
begin
  if btProjeta.Enabled = false then exit;

  if (param.Values['audio']) <> ''
    then audio := true
    else audio := false;

  { Salva o dataset de slides em arquivo temporário no formato CDS e pede
    projeção via abreLetraMusica('CDS', ...) — igual ao Delphi original. }
  arq := fmIndex.dir_temp + PathDelim + '~cds.tmp';
  if not DM.cdsSLIDE_MUSICA2.Active then
    DM.cdsSLIDE_MUSICA2.CreateDataSet;
  DM.cdsSLIDE_MUSICA2.SaveToFile(arq);

  fmIndex.abreLetraMusica('CDS', arq, -1, audio);
end;

procedure TfEditorSlides.btGravaAClick(Sender: TObject);
begin
  { Stub: gravar tempo de apresentacao (ante). }
end;

procedure TfEditorSlides.btGravaRClick(Sender: TObject);
begin
  { Stub: gravar tempo de apresentacao (retroceder). }
end;

procedure TfEditorSlides.carregaSlide;
begin
  { Stub: carregar slide atual. }
end;

procedure TfEditorSlides.acaoSlide(acao: string);
begin
  { Stub: navegar entre slides (pri, prox, ult, etc.). }
end;

procedure TfEditorSlides.pauseplay;
begin
  { Stub: pausar/reproduzir audio. }
end;

procedure TfEditorSlides.btNovoClick(Sender: TObject);
begin
  { Stub: novo arquivo de apresentacao. }
end;

procedure TfEditorSlides.btNovoSlideClick(Sender: TObject);
begin
  { Stub: adicionar novo slide. }
end;

procedure TfEditorSlides.btSalvarClick(Sender: TObject);
begin
  { Stub: salvar apresentacao. }
end;

procedure TfEditorSlides.btAbrirClick(Sender: TObject);
begin
  { Stub: abrir apresentacao existente. }
end;

procedure TfEditorSlides.btExcluiSlideClick(Sender: TObject);
begin
  { Stub: excluir slide atual. }
end;

procedure TfEditorSlides.btDuplicaSlideClick(Sender: TObject);
begin
  { Stub: duplicar slide atual. }
end;

end.
