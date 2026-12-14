unit fmEditorSlides;

{ Editor de Músicas (slides .slja/.lja) -- port de fmEditorSlides.pas/.dfm.

  Mesma estrutura e rotinas do Delphi. Diferenças de plataforma:
  - TbsRibbon -> TPageControl com TGroupBox (mesmo padrão do fmMenu);
    TbsSkinGauge -> TProgressBar; TbsSkinColorButton -> TfmColorButton;
    TbsSkinSpinEdit -> TSpinEdit; TbsSkinComboBoxEx -> TComboBox.
  - Áudio: BASS para Linux (libbass.so), como no fmMusica. O sample é
    liberado ao trocar de arquivo e ao fechar; nunca BASS_Free (derrubaria o
    áudio das outras telas).
  - Caminhos: o Delphi trocava '/' por '\'; aqui tudo usa o separador do
    sistema e os caminhos do Windows guardados no .slja são convertidos.
  - Perguntas Sim/Não/Cancelar em português (uMensagens); o MessageBox do Qt
    mostraria os botões do sistema.
  - TClientDataSet.EmptyDataSet/LogChanges -> Close/Open e MergeChangeLog.
  - imgFundoTexto: a PNG do Delphi (preto, alfa 191) vem embutida no código;
    o LCL não lê o Picture.Data do TPngImage.
  - Defeitos do Delphi corrigidos: listas temporárias que vazavam
    (arquivoCodificado, ExtractStrings), RecNo fora da faixa quando o slide
    atual some, Null em campos vazios ao copiar slides. }

{$mode objfpc}{$H+}

interface

uses
  fmMenu, { primeiro: as classes de mesmo nome das units da LCL prevalecem }
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls, Grids,
  DBGrids, ComCtrls, Buttons, ValEdit, Spin, Dialogs, LCLType, DB, BufDataset,
  bass, uControlesDelphi; { por ultimo: classes de mesmo nome das da LCL }

type

  { TfEditorSlides }

  TfEditorSlides = class(TForm)
    bsRibbon1: TPageControl;
    bsArquivo: TTabSheet;
    bsRibbonGroup1: TGroupBox;
    btNovo: TSpeedButton;
    btAbrir: TSpeedButton;
    btSalvar: TSpeedButton;
    bsRibbonDivider1: TBevel;
    btSalvarComo: TSpeedButton;
    bsRibbonDivider3: TBevel;
    brImportar: TSpeedButton;
    bsRibbonPage2: TTabSheet;
    bsRibbonGroup3: TGroupBox;
    bsSkinSpeedButton13: TSpeedButton;
    bsSkinSpeedButton11: TSpeedButton;
    bsRibbonDivider4: TBevel;
    bsSkinSpeedButton9: TSpeedButton;
    bsSkinSpeedButton12: TSpeedButton;
    bsRibbonGroup4: TGroupBox;
    btNovoSlide: TSpeedButton;
    btExcluiSlide: TSpeedButton;
    btDuplicaSlide: TSpeedButton;
    bsRibbonDivider2: TBevel;
    btDivideSlide: TSpeedButton;
    btMesclaSlide: TSpeedButton;
    bsRibbonGroup5: TGroupBox;
    btProjeta: TSpeedButton;
    bsRibbonPage3: TTabSheet;
    bsRibbonGroup7: TGroupBox;
    btPausePlay2: TSpeedButton;
    bsRibbonDivider5: TBevel;
    btGravaI: TSpeedButton;
    btGravaA: TSpeedButton;
    btGravaR: TSpeedButton;
    bsRibbonDivider6: TBevel;
    bsRibbonDivider7: TBevel;
    btRemoveGr: TSpeedButton;
    bsRibbonGroup2: TGroupBox;
    btAudio: TSpeedButton;
    btRemoveAudio: TSpeedButton;
    bsRibbonPage4: TTabSheet;
    bsRibbonGroup8: TGroupBox;
    bsSkinStdLabel1: TLabel;
    tamanhoLetra: TSpinEdit;
    bsSkinStdLabel2: TLabel;
    corLetra: TfmColorButton;
    bsRibbonGroup12: TGroupBox;
    bsSkinStdLabel3: TLabel;
    tamanhoLetra_aux: TSpinEdit;
    bsSkinStdLabel4: TLabel;
    corLetra_aux: TfmColorButton;
    bsRibbonGroup9: TGroupBox;
    bsSkinSpeedButton6: TSpeedButton;
    btRemoveImagem: TSpeedButton;
    GridPanel4: TPanel;
    bsSkinStdLabel8: TLabel;
    posicaoFundo: TComboBox;
    bsSkinStdLabel9: TLabel;
    corFundo: TfmColorButton;
    bsRibbonGroup13: TGroupBox;
    bsSkinSpeedButton8: TSpeedButton;
    bsSkinSpeedButton10: TSpeedButton;
    bsSkinSpeedButton2: TSpeedButton;
    bsRibbonGroup14: TGroupBox;
    bsSkinSpeedButton18: TSpeedButton;
    bsSkinSpeedButton23: TSpeedButton;
    bsSkinSpeedButton17: TSpeedButton;
    bsRibbonGroup15: TGroupBox;
    fundoTransparente: TCheckBox;
    bsRibbonPage1: TTabSheet;
    bsRibbonGroup6: TGroupBox;
    btRes0: TSpeedButton;
    btRes43: TSpeedButton;
    btRes169: TSpeedButton;
    param: TValueListEditor;
    dbGrid: TDBGrid;
    lbTempos: TListBox;
    Panel2: TPanel;
    Panel5: TPanel;
    bsSkinStdLabel5: TLabel;
    textoLetra: TMemo;
    Panel4: TPanel;
    bsSkinStdLabel6: TLabel;
    textoLetraAux: TMemo;
    Panel6: TPanel;
    bsSkinStdLabel10: TLabel;
    DBGrid1: TDBGrid;
    Panel7: TPanel;
    pnlProgress: TPanel;
    lblTempo: TLabel;
    pnlGauges: TPanel;
    gSlide: TProgressBar;
    gSlideTotal: TProgressBar;
    Panel3: TPanel;
    bsSkinSpeedButton5: TSpeedButton;
    bsSkinSpeedButton1: TSpeedButton;
    btPausePlay: TSpeedButton;
    bsSkinSpeedButton4: TSpeedButton;
    bsSkinSpeedButton3: TSpeedButton;
    Panel1: TPanel;
    lblSlides: TLabel;
    areaPanel: TPanel;
    Panel: TPanel;
    pnlLetra: TPanel;
    imgFundo: TImage;
    imgFundoTexto: TImage;
    lblLetra_aux: TLabel;
    lblLetra: TLabel;
    tmrSlideCarregado: TTimer;
    tmrTempo: TTimer;
    procedure FormCreate(Sender: TObject);
    procedure FormActivate(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormDestroy(Sender: TObject);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormResize(Sender: TObject);
    procedure btNovoClick(Sender: TObject);
    procedure btSalvarClick(Sender: TObject);
    procedure btSalvarComoClick(Sender: TObject);
    procedure btAbrirClick(Sender: TObject);
    procedure brImportarClick(Sender: TObject);
    procedure DBGrid1DrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure DBGrid1CellClick(Column: TColumn);
    procedure DBGrid1KeyPress(Sender: TObject; var Key: Char);
    procedure DBGrid1KeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure dbGridDrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure tamanhoLetraChange(Sender: TObject);
    procedure tamanhoLetra_auxChange(Sender: TObject);
    procedure textoLetraChange(Sender: TObject);
    procedure textoLetraAuxChange(Sender: TObject);
    procedure tmrSlideCarregadoTimer(Sender: TObject);
    procedure tmrTempoTimer(Sender: TObject);
    procedure corLetraChangeColor(Sender: TObject);
    procedure corLetra_auxChangeColor(Sender: TObject);
    procedure corFundoChangeColor(Sender: TObject);
    procedure bsRibbonPage4Show(Sender: TObject);
    procedure posicaoFundoClick(Sender: TObject);
    procedure fundoTransparenteClick(Sender: TObject);
    procedure replicaFormatacaoFundo(Sender: TObject);
    procedure replicaFormatacaoTexto(Sender: TObject);
    procedure bsSkinSpeedButton1Click(Sender: TObject);
    procedure bsSkinSpeedButton3Click(Sender: TObject);
    procedure bsSkinSpeedButton4Click(Sender: TObject);
    procedure bsSkinSpeedButton5Click(Sender: TObject);
    procedure bsSkinSpeedButton6Click(Sender: TObject);
    procedure btPausePlayClick(Sender: TObject);
    procedure btNovoSlideClick(Sender: TObject);
    procedure btExcluiSlideClick(Sender: TObject);
    procedure btDivideSlideClick(Sender: TObject);
    procedure btMesclaSlideClick(Sender: TObject);
    procedure btRemoveGrClick(Sender: TObject);
    procedure btGravaAClick(Sender: TObject);
    procedure btGravaIClick(Sender: TObject);
    procedure btGravaRClick(Sender: TObject);
    procedure btProjetaClick(Sender: TObject);
    procedure btRes0Click(Sender: TObject);
    procedure btRemoveImagemClick(Sender: TObject);
    procedure btAudioClick(Sender: TObject);
    procedure btRemoveAudioClick(Sender: TObject);
  private
    FFaixa: TfmFaixaAbas;
    carregando_slide: Boolean;
    pause: Boolean;
    bass_musica: HSAMPLE;
    bass_channel: HCHANNEL;
    FDirExtraido: string;   { pasta temporaria do .slja aberto }
    function SlideAtual: Integer;
    procedure PosicionaSlide;
    procedure GuardaCampos;
    procedure CopiaCamposGuardados(copiaTexto: Boolean);
    procedure GaugeFaixa(g: TProgressBar; minimo, maximo, valor: Int64);
    procedure GaugeValor(g: TProgressBar; valor: Int64);
    procedure GaugeMinimo(g: TProgressBar; minimo: Int64);
    procedure MedeTexto(lbl: TLabel; out largura, altura: Integer);
    procedure MostraTexto;
    function TempoEmBytes(nslide: Integer; formatoH: Boolean): Int64;
    procedure LiberaAudio;
    procedure LimpaExtracao;
    function SalvarAntes: Boolean;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
  public
    { Delphi: geraTitulo/modifica/CDS2Text/Text2CDS/carregaSlide... }
    procedure geraTitulo;
    procedure modifica;
    procedure CDS2Text;
    procedure Text2CDS;
    procedure ajustaTexto;
    procedure carregaSlide(setPosicao: Boolean = True);
    procedure acaoSlide(acao: string; setPosicao: Boolean = True);
    procedure carregaImagem(dir: string);
    procedure pauseplay;
    procedure acaoPauseplay(liga: Boolean);
    procedure carregaMusica;
    procedure Error(msg: string);
    { o que os dialogos fazem depois de escolher o arquivo (tambem usados
      pelos testes, que nao abrem dialogos) }
    procedure AbreArquivo(const arquivo: string);
    procedure GravaArquivo(const arquivo: string);
    procedure ImportaTexto(const arquivo: string);
    procedure DefineAudio(const arquivo: string);
    procedure DefineImagem(const arquivo: string);
  end;

var
  fEditorSlides: TfEditorSlides;

implementation

{$R *.lfm}

uses
  LCLIntf, LazUTF8, zipper, dmComponentes, uMensagens, fmFontes, uPainelFormatar, uRibbonRolagem;

const
  { PNG 10x10 preta com alfa 191: a mesma do imgFundoTexto do Delphi }
  PNG_FUNDO_TEXTO: array[0..93] of Byte = (
    $89,$50,$4E,$47,$0D,$0A,$1A,$0A,$00,$00,$00,$0D,$49,$48,$44,$52,$00,$00,
    $00,$0A,$00,$00,$00,$0A,$08,$06,$00,$00,$00,$8D,$32,$CF,$BD,$00,$00,$00,
    $01,$6F,$72,$4E,$54,$01,$CF,$A2,$77,$9A,$00,$00,$00,$18,$49,$44,$41,$54,
    $18,$D3,$63,$64,$60,$60,$D8,$CF,$40,$04,$60,$22,$46,$D1,$A8,$42,$EA,$29,
    $04,$00,$40,$97,$00,$D3,$80,$1A,$32,$AA,$00,$00,$00,$00,$49,$45,$4E,$44,
    $AE,$42,$60,$82);

  { campos copiados ao criar/duplicar/dividir/mesclar slides (Delphi: _CAMPO) }
  CAMPOS_SLIDE: array[0..14] of string = ('LOCAL', 'MUSICA_ID', 'LETRA_ID',
    'URL_MUSICA', 'IMAGEM', 'IMAGEM_POSICAO', 'COR_FUNDO', 'FUNDO_LETRA',
    'TAMANHO_LETRA', 'TAMANHO_LETRA_AUX', 'COR_LETRA', 'COR_LETRA_AUX',
    'LETRA', 'LETRA_UCASE', 'LETRA_AUX');

  MSG_SALVAR = 'Deseja salvar as modificações deste arquivo?';
  FILTRO_SLJA = 'Apresentação LouvorJA (*.slja)|*.slja';

{ caminho gravado no slide -> arquivo local: '*' = pasta do programa; aceita
  o separador do Windows (\) de arquivos feitos no Delphi }
function CaminhoLocal(const s: string): string;
begin
  Result := StringReplace(s, '*', ExtractFilePath(Application.ExeName), [rfReplaceAll]);
  if Result = '' then Exit;
  if FileExists(Result) then Exit;
  Result := StringReplace(Result, '\', PathDelim, [rfReplaceAll]);
  Result := StringReplace(Result, PathDelim + PathDelim, PathDelim, [rfReplaceAll]);
end;

function CorDoCampo(const s: string; padrao: TColor): TColor;
begin
  Result := padrao;
  if Trim(s) = '' then Exit;
  try
    Result := StringToColor(s);
  except
    Result := padrao;
  end;
end;

{ ---------------------------------------------------------------------- }

procedure TfEditorSlides.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  if fmMenu.fmIndex.ckMesmaJanela.Checked then Exit;
  Params.WndParent := 0;
end;

function TfEditorSlides.SlideAtual: Integer;
var
  n: Integer;
begin
  Result := StrToIntDef(param.Values['slide'], 1);
  n := DM.cdsSLIDE_MUSICA2.RecordCount;
  if Result > n then Result := n;
  if Result < 1 then Result := 1;
end;

{ Delphi: DM.cdsSLIDE_MUSICA2.RecNo := StrToInt('0'+param.Values['slide']) }
procedure TfEditorSlides.PosicionaSlide;
begin
  if DM.cdsSLIDE_MUSICA2.RecordCount > 0 then
    DM.cdsSLIDE_MUSICA2.RecNo := SlideAtual;
end;

procedure TfEditorSlides.GuardaCampos;
var
  i: Integer;
begin
  for i := Low(CAMPOS_SLIDE) to High(CAMPOS_SLIDE) do
    param.Values['_' + CAMPOS_SLIDE[i]] :=
      DM.cdsSLIDE_MUSICA2.FieldByName(CAMPOS_SLIDE[i]).AsString;
end;

{ grava no registro em edicao os campos guardados; o texto so se pedido }
procedure TfEditorSlides.CopiaCamposGuardados(copiaTexto: Boolean);
var
  i: Integer;
  nome: string;
begin
  for i := Low(CAMPOS_SLIDE) to High(CAMPOS_SLIDE) do
  begin
    nome := CAMPOS_SLIDE[i];
    if (not copiaTexto) and ((nome = 'LETRA') or (nome = 'LETRA_UCASE') or (nome = 'LETRA_AUX')) then
      Continue;
    DM.cdsSLIDE_MUSICA2.FieldByName(nome).AsString := param.Values['_' + nome];
  end;
end;

{ TbsSkinGauge tinha MinValue/MaxValue/Value livres; o TProgressBar exige
  Min <= Position <= Max }
procedure TfEditorSlides.GaugeFaixa(g: TProgressBar; minimo, maximo, valor: Int64);
begin
  if maximo > High(Integer) then maximo := High(Integer);
  if minimo > maximo then minimo := maximo;
  if minimo < 0 then minimo := 0;
  if valor < minimo then valor := minimo;
  if valor > maximo then valor := maximo;
  g.Min := 0;
  g.Max := Integer(maximo);
  g.Min := Integer(minimo);
  g.Position := Integer(valor);
end;

procedure TfEditorSlides.GaugeValor(g: TProgressBar; valor: Int64);
begin
  GaugeFaixa(g, g.Min, g.Max, valor);
end;

procedure TfEditorSlides.GaugeMinimo(g: TProgressBar; minimo: Int64);
var
  maximo: Int64;
begin
  maximo := g.Max;
  if minimo > maximo then maximo := minimo;
  GaugeFaixa(g, minimo, maximo, g.Position);
end;

{ ---------------------------------------------------------------------- }

procedure TfEditorSlides.acaoPauseplay(liga: Boolean);
begin
  if liga then
  begin
    if param.Values['audio_rep'] <> param.Values['audio'] then
      carregaMusica;
    if bass_channel <> 0 then
      BASS_ChannelPlay(bass_channel, False);
    btPausePlay.ImageIndex := 9;
    btPausePlay2.Caption := 'Parar';
  end
  else
  begin
    if bass_channel <> 0 then
      BASS_ChannelPause(bass_channel);
    btPausePlay.ImageIndex := 8;
    btPausePlay2.Caption := 'Reproduzir';
  end;
  btPausePlay2.ImageIndex := btPausePlay.ImageIndex;
  btGravaA.Enabled := liga;
  btGravaI.Enabled := liga;
  btGravaR.Enabled := liga;
  btAudio.Enabled := not liga;
  btRemoveAudio.Enabled := not liga;
  btRemoveGr.Enabled := not liga;
  btProjeta.Enabled := not liga;
  lblTempo.Visible := liga;
end;

procedure TfEditorSlides.acaoSlide(acao: string; setPosicao: Boolean);
var
  tempo: Int64;
  ds: TBufDataset;
begin
  ds := DM.cdsSLIDE_MUSICA2;
  if ds.RecordCount = 0 then Exit;
  PosicionaSlide;

  if (acao = 'pri') then ds.First
  else if (acao = 'ult') then ds.Last
  else if (acao = 'prox') then ds.Next
  else if (acao = 'ant') then ds.Prior
  else if (acao = 'prox_grava') then
  begin
    if bass_channel = 0 then Exit;
    tempo := BASS_ChannelGetPosition(bass_channel, BASS_POS_BYTE);
    acaoSlide('prox', False);
    ds.Edit;
    ds.FieldByName('TEMPO').AsString := IntToStr(tempo);
    ds.Post;
    if ds.RecNo - 1 < lbTempos.Items.Count then
      lbTempos.Items[ds.RecNo - 1] := IntToStr(tempo);
    modifica;
    Exit;
  end;

  if setPosicao then tmrTempo.Enabled := False;
  param.Values['slide'] := IntToStr(ds.RecNo);
  carregaSlide(setPosicao);
end;

{ mede o rotulo como o AutoSize do Delphi: linha mais larga x linhas }
procedure TfEditorSlides.MedeTexto(lbl: TLabel; out largura, altura: Integer);
var
  linhas: TStringList;
  i, w, h: Integer;
  bmp: TBitmap;
begin
  largura := 0;
  altura := 0;
  linhas := TStringList.Create;
  bmp := TBitmap.Create;
  try
    linhas.Text := lbl.Caption;
    bmp.SetSize(1, 1);
    bmp.Canvas.Font.Assign(lbl.Font);
    h := bmp.Canvas.TextHeight('ÁjgY');
    for i := 0 to linhas.Count - 1 do
    begin
      w := bmp.Canvas.TextWidth(linhas[i]);
      if w > largura then largura := w;
    end;
    altura := h * linhas.Count;
    Inc(largura, 4);
  finally
    bmp.Free;
    linhas.Free;
  end;
end;

procedure TfEditorSlides.ajustaTexto;
var
  w, h: Integer;
begin
  lblLetra.AutoSize := False;
  lblLetra.Font.Height := Trunc((Panel.Height / 100) * tamanhoLetra.Value);
  MedeTexto(lblLetra, w, h);
  lblLetra.SetBounds(Trunc((pnlLetra.Width / 2) - (w / 2)),
    Trunc((pnlLetra.Height / 2) - (h / 2)), w, h);

  imgFundoTexto.SetBounds(lblLetra.Left - 10, lblLetra.Top - 5,
    lblLetra.Width + 20, lblLetra.Height + 10);

  if (Trim(lblLetra_aux.Caption) <> '') then
  begin
    lblLetra_aux.AutoSize := False;
    lblLetra_aux.Font.Height := Trunc((Panel.Height / 100) * tamanhoLetra_aux.Value);
    MedeTexto(lblLetra_aux, w, h);
    lblLetra_aux.SetBounds(lblLetra.Left, lblLetra.Top - h, lblLetra.Width, h);

    imgFundoTexto.Top := lblLetra_aux.Top - 5;
    imgFundoTexto.Height := lblLetra_aux.Height + lblLetra.Height + 10;
  end;
end;

{ trecho comum de textoLetraChange/textoLetraAuxChange/carregaSlide }
procedure TfEditorSlides.MostraTexto;
begin
  lblLetra.Visible := False;
  lblLetra_aux.Visible := False;
  imgFundoTexto.Visible := False;
  if Trim(lblLetra.Caption) <> '' then
  begin
    ajustaTexto;
    imgFundoTexto.Visible := not fundoTransparente.Checked;
    lblLetra.Visible := True;
    if Trim(lblLetra_aux.Caption) <> '' then
      lblLetra_aux.Visible := True;
  end;
end;

procedure TfEditorSlides.replicaFormatacaoTexto(Sender: TObject);
var
  ctag, i, ini, fin: Integer;
  ds: TBufDataset;
begin
  ds := DM.cdsSLIDE_MUSICA2;
  if ds.RecordCount = 0 then Exit;
  ctag := TComponent(Sender).Tag;
  if ctag = 1 then begin ini := SlideAtual; fin := ini + 1; end
  else if ctag = 2 then begin ini := SlideAtual; fin := ds.RecordCount; end
  else if ctag = 3 then begin ini := 1; fin := ds.RecordCount; end
  else Exit;
  if fin > ds.RecordCount then fin := ds.RecordCount;

  ds.RecNo := ini;
  param.Values['_TAMANHO_LETRA'] := ds.FieldByName('TAMANHO_LETRA').AsString;
  param.Values['_TAMANHO_LETRA_AUX'] := ds.FieldByName('TAMANHO_LETRA_AUX').AsString;
  param.Values['_COR_LETRA'] := ds.FieldByName('COR_LETRA').AsString;
  param.Values['_COR_LETRA_AUX'] := ds.FieldByName('COR_LETRA_AUX').AsString;
  param.Values['_FUNDO_LETRA'] := ds.FieldByName('FUNDO_LETRA').AsString;

  ds.DisableControls;
  try
    for i := ini to fin do
    begin
      ds.RecNo := i;
      ds.Edit;
      ds.FieldByName('TAMANHO_LETRA').AsString := param.Values['_TAMANHO_LETRA'];
      ds.FieldByName('TAMANHO_LETRA_AUX').AsString := param.Values['_TAMANHO_LETRA_AUX'];
      ds.FieldByName('COR_LETRA').AsString := param.Values['_COR_LETRA'];
      ds.FieldByName('COR_LETRA_AUX').AsString := param.Values['_COR_LETRA_AUX'];
      ds.FieldByName('FUNDO_LETRA').AsString := param.Values['_FUNDO_LETRA'];
      ds.Post;
    end;
    PosicionaSlide;
  finally
    ds.EnableControls;
  end;
  carregaSlide;
  modifica;
end;

procedure TfEditorSlides.btNovoSlideClick(Sender: TObject);
var
  i, ordem, ordem_p: Integer;
  ds: TBufDataset;
begin
  ds := DM.cdsSLIDE_MUSICA2;
  if ds.RecordCount = 0 then Exit;
  ds.DisableControls;
  try
    PosicionaSlide;
    ordem := ds.FieldByName('ORDEM').AsInteger;
    GuardaCampos;

    if ds.RecNo < ds.RecordCount then
      for i := ds.RecordCount downto ds.RecNo + 1 do
      begin
        ds.RecNo := i;
        ordem_p := ds.FieldByName('ORDEM').AsInteger;
        ds.Edit;
        ds.FieldByName('ORDEM').AsInteger := ordem_p + 1;
        ds.Post;
      end;

    ds.Append;
    CopiaCamposGuardados(TComponent(Sender).Tag = 2);   { 2 = Duplicar }
    ds.FieldByName('TIPO').AsString := 'LETRA';
    ds.FieldByName('ORDEM').AsInteger := ordem + 1;
    ds.FieldByName('TEMPO').AsString := '0';
    if TComponent(Sender).Tag <> 2 then
    begin
      ds.FieldByName('LETRA').AsString := '';
      ds.FieldByName('LETRA_UCASE').AsString := '';
      ds.FieldByName('LETRA_AUX').AsString := '';
    end;
    ds.Post;

    PosicionaSlide;
    lbTempos.Items.Insert(ds.RecNo, '0');
  finally
    ds.EnableControls;
  end;

  acaoSlide('prox');
  modifica;
end;

procedure TfEditorSlides.ImportaTexto(const arquivo: string);
var
  linhas: TStringList;
begin
  btNovoSlideClick(btNovoSlide);
  linhas := fmIndex.arquivoCodificado(arquivo);
  try
    textoLetra.Lines.Assign(linhas);   { dispara textoLetraChange }
  finally
    linhas.Free;
  end;

  PosicionaSlide;
  DM.cdsSLIDE_MUSICA2.Edit;
  DM.cdsSLIDE_MUSICA2.FieldByName('LETRA').AsString := textoLetra.Text;
  DM.cdsSLIDE_MUSICA2.FieldByName('LETRA_UCASE').AsString := UTF8UpperCase(textoLetra.Text);
  DM.cdsSLIDE_MUSICA2.Post;

  btDivideSlideClick(btDivideSlide);
end;

procedure TfEditorSlides.brImportarClick(Sender: TObject);
var
  arquivo: string;
begin
  try
    arquivo := fmIndex.openDialog('geral', 'Arquivo de Texto (*.txt)|*.txt', '');
    BringToFront;
    if arquivo <> '' then
      ImportaTexto(arquivo);
  except
    on E: Exception do
      Application.MessageBox(PChar(string('Não foi possível importar o arquivo.' + LineEnding + E.Message)),
        PChar(fmIndex.TITULO), MB_OK + MB_ICONERROR);
  end;
end;

procedure TfEditorSlides.btProjetaClick(Sender: TObject);
var
  audio: Boolean;
  arq: string;
begin
  if not btProjeta.Enabled then Exit;
  if DM.cdsSLIDE_MUSICA2.RecordCount = 0 then Exit;

  audio := (param.Values['audio'] <> '');
  arq := fmIndex.dir_temp + '~cds.tmp';
  DM.cdsSLIDE_MUSICA2.MergeChangeLog;
  DM.cdsSLIDE_MUSICA2.SaveToFile(arq);
  PosicionaSlide;

  fmIndex.abreLetraMusica('CDS', arq, -1, audio);
end;

procedure TfEditorSlides.btRemoveAudioClick(Sender: TObject);
begin
  if DM.cdsSLIDE_MUSICA2.RecordCount = 0 then Exit;
  DM.cdsSLIDE_MUSICA2.RecNo := 1;
  DM.cdsSLIDE_MUSICA2.Edit;
  DM.cdsSLIDE_MUSICA2.FieldByName('URL_MUSICA').AsString := '';
  DM.cdsSLIDE_MUSICA2.Post;
  param.Values['audio'] := '';
  if (btPausePlay.ImageIndex = 9)
    then btRemoveAudio.Enabled := False
    else btRemoveAudio.Enabled := (param.Values['audio'] <> '');
  PosicionaSlide;
  carregaSlide;
  modifica;
end;

procedure TfEditorSlides.bsSkinSpeedButton1Click(Sender: TObject);
begin
  acaoSlide('ant');
end;

procedure TfEditorSlides.bsSkinSpeedButton3Click(Sender: TObject);
begin
  acaoSlide('prox');
end;

procedure TfEditorSlides.bsSkinSpeedButton4Click(Sender: TObject);
begin
  acaoSlide('ult');
end;

procedure TfEditorSlides.bsSkinSpeedButton5Click(Sender: TObject);
begin
  acaoSlide('pri');
end;

procedure TfEditorSlides.DefineImagem(const arquivo: string);
begin
  if DM.cdsSLIDE_MUSICA2.RecordCount = 0 then Exit;
  PosicionaSlide;
  DM.cdsSLIDE_MUSICA2.Edit;
  DM.cdsSLIDE_MUSICA2.FieldByName('IMAGEM').AsString := arquivo;
  DM.cdsSLIDE_MUSICA2.Post;
  carregaSlide;
  modifica;
end;

procedure TfEditorSlides.bsSkinSpeedButton6Click(Sender: TObject);
var
  arq: string;
begin
  arq := fmIndex.openDialog('imagem');
  BringToFront;
  if arq <> '' then
    DefineImagem(arq);
end;

procedure TfEditorSlides.DefineAudio(const arquivo: string);
begin
  if DM.cdsSLIDE_MUSICA2.RecordCount = 0 then Exit;
  DM.cdsSLIDE_MUSICA2.RecNo := 1;
  DM.cdsSLIDE_MUSICA2.Edit;
  DM.cdsSLIDE_MUSICA2.FieldByName('URL_MUSICA').AsString := arquivo;
  DM.cdsSLIDE_MUSICA2.Post;
  param.Values['audio'] := arquivo;
  if (btPausePlay.ImageIndex = 9)
    then btRemoveAudio.Enabled := False
    else btRemoveAudio.Enabled := (param.Values['audio'] <> '');
  PosicionaSlide;
  carregaSlide;
  modifica;
end;

procedure TfEditorSlides.btAudioClick(Sender: TObject);
var
  arq: string;
begin
  arq := fmIndex.openDialog('musica_mp3');
  BringToFront;
  if arq <> '' then
    DefineAudio(arq);
end;

procedure TfEditorSlides.btRemoveImagemClick(Sender: TObject);
begin
  DefineImagem('');
end;

procedure TfEditorSlides.btExcluiSlideClick(Sender: TObject);
var
  ds: TBufDataset;
begin
  ds := DM.cdsSLIDE_MUSICA2;
  if ds.RecordCount = 0 then Exit;
  PosicionaSlide;
  if ds.RecordCount <= 1 then
  begin
    if lbTempos.Items.Count > 0 then
      lbTempos.Items[0] := '0';
    ds.Edit;
    ds.FieldByName('LETRA').AsString := '';
    ds.FieldByName('LETRA_UCASE').AsString := '';
    ds.FieldByName('LETRA_AUX').AsString := '';
    ds.Post;
  end
  else
  begin
    if ds.RecNo - 1 < lbTempos.Items.Count then
      lbTempos.Items.Delete(ds.RecNo - 1);
    ds.Delete;
  end;

  if StrToIntDef(param.Values['slide'], 1) > ds.RecordCount then
    param.Values['slide'] := IntToStr(ds.RecordCount);
  PosicionaSlide;

  carregaSlide;
  modifica;
end;

procedure TfEditorSlides.btGravaAClick(Sender: TObject);
begin
  if not btGravaA.Enabled then Exit;
  acaoSlide('prox_grava');
end;

procedure TfEditorSlides.btGravaIClick(Sender: TObject);
var
  tempo: Int64;
begin
  if not btGravaI.Enabled then Exit;
  if bass_channel = 0 then Exit;

  tempo := BASS_ChannelGetPosition(bass_channel, BASS_POS_BYTE);
  PosicionaSlide;
  DM.cdsSLIDE_MUSICA2.Edit;
  DM.cdsSLIDE_MUSICA2.FieldByName('TEMPO').AsString := IntToStr(tempo);
  DM.cdsSLIDE_MUSICA2.Post;
  GaugeMinimo(gSlide, tempo);
  if DM.cdsSLIDE_MUSICA2.RecNo - 1 < lbTempos.Items.Count then
    lbTempos.Items[DM.cdsSLIDE_MUSICA2.RecNo - 1] := IntToStr(tempo);
  modifica;
end;

procedure TfEditorSlides.btGravaRClick(Sender: TObject);
var
  tempo: Int64;
  n: Integer;
begin
  if not btGravaR.Enabled then Exit;
  if bass_channel = 0 then Exit;

  PosicionaSlide;
  n := DM.cdsSLIDE_MUSICA2.RecNo;
  if n = 1 then
  begin
    GaugeMinimo(gSlide, 0);
    BASS_ChannelSetPosition(bass_channel, 0, BASS_POS_BYTE);
    Exit;
  end;
  if n - 1 >= lbTempos.Items.Count then Exit;

  { volta 100000 bytes (~0,5 s em 44,1 kHz estéreo) }
  tempo := StrToInt64Def(lbTempos.Items[n - 1], 0) - 100000;
  if tempo <= 0 then tempo := 0;

  GaugeMinimo(gSlide, tempo);
  BASS_ChannelSetPosition(bass_channel, tempo, BASS_POS_BYTE);

  DM.cdsSLIDE_MUSICA2.Edit;
  DM.cdsSLIDE_MUSICA2.FieldByName('TEMPO').AsString := IntToStr(tempo);
  DM.cdsSLIDE_MUSICA2.Post;
  lbTempos.Items[n - 1] := IntToStr(tempo);
  modifica;
end;

procedure TfEditorSlides.btMesclaSlideClick(Sender: TObject);
var
  reg: Integer;
  ds: TBufDataset;
  letra: string;
begin
  ds := DM.cdsSLIDE_MUSICA2;
  if ds.RecordCount = 0 then Exit;
  reg := SlideAtual;
  ds.RecNo := reg;

  if ds.RecNo < ds.RecordCount then
  begin
    acaoSlide('prox');
    GuardaCampos;

    btExcluiSlideClick(btExcluiSlide);
    ds.RecNo := reg;

    letra := ds.FieldByName('LETRA').AsString + LineEnding + param.Values['_LETRA'];
    param.Values['_LETRA'] := letra;
    ds.Edit;
    ds.FieldByName('LETRA').AsString := letra;
    ds.FieldByName('LETRA_UCASE').AsString := UTF8UpperCase(letra);
    ds.Post;

    param.Values['slide'] := IntToStr(reg);
  end;

  carregaSlide;
  modifica;
end;

function TfEditorSlides.SalvarAntes: Boolean;
begin
  Result := True;
  if param.Values['modifica'] <> '1' then Exit;
  case PerguntaSimNaoCancelar(MSG_SALVAR, fmIndex.TITULO) of
    mrCancel: Result := False;
    mrYes:
      begin
        btSalvarClick(nil);
        Result := (param.Values['modifica'] <> '1');
      end;
  end;
end;

procedure TfEditorSlides.AbreArquivo(const arquivo: string);
var
  ok: Boolean;
begin
  param.Values['novo'] := '0';
  param.Values['arquivo'] := arquivo;
  param.Values['modifica'] := '0';
  geraTitulo;
  try
    Text2CDS;
    { copiaArquivoParaSlides já avisou se o arquivo não tinha slides }
    ok := DM.cdsSLIDE_MUSICA2.RecordCount > 0;
  except
    ok := False;
    { arquivo corrompido ou que não é zip: volta para um arquivo novo antes
      de repassar o erro, para o editor não ficar sem slides }
    param.Values['arquivo'] := '';
    param.Values['novo'] := '1';
    geraTitulo;
    Text2CDS;
    param.Values['slide'] := '1';
    carregaSlide;
    raise;
  end;
  if not ok then
  begin
    param.Values['arquivo'] := '';
    param.Values['novo'] := '1';
    geraTitulo;
    Text2CDS;
  end;
  param.Values['slide'] := '1';
  carregaSlide;
end;

procedure TfEditorSlides.btAbrirClick(Sender: TObject);
var
  arquivo: string;
begin
  if not SalvarAntes then Exit;
  try
    arquivo := fmIndex.openDialog('geral', 'Apresentação LouvorJA (*.slja;*.lja)|*.slja;*.lja', '');
    BringToFront;
    if arquivo <> '' then
      AbreArquivo(arquivo);
  except
    on E: Exception do
      Application.MessageBox(PChar(string('Não foi possível abrir o arquivo.' + LineEnding + E.Message)),
        PChar(fmIndex.TITULO), MB_OK + MB_ICONERROR);
  end;
end;

procedure TfEditorSlides.btDivideSlideClick(Sender: TObject);
var
  i, ordem, ordem_p, ini: Integer;
  linhas: TStringList;
  ds: TBufDataset;
  letra: string;
begin
  ds := DM.cdsSLIDE_MUSICA2;
  if ds.RecordCount = 0 then Exit;
  linhas := TStringList.Create;
  ds.DisableControls;
  try
    PosicionaSlide;
    ini := ds.RecNo;
    { Delphi: fmIndex.paramtemp.Text := textoLetra.Text }
    linhas.Text := textoLetra.Text;
    if linhas.Count = 0 then linhas.Add('');

    ordem := ds.FieldByName('ORDEM').AsInteger;
    GuardaCampos;

    if ds.RecNo < ds.RecordCount then
      for i := ds.RecordCount downto ds.RecNo + 1 do
      begin
        ds.RecNo := i;
        ordem_p := ds.FieldByName('ORDEM').AsInteger;
        ds.Edit;
        ds.FieldByName('ORDEM').AsInteger := ordem_p + linhas.Count;
        ds.Post;
      end;

    for i := 0 to linhas.Count - 1 do
    begin
      letra := StringReplace(linhas[i], '|', LineEnding, [rfReplaceAll]);
      if i = 0 then
      begin
        ds.RecNo := ini;
        ds.Edit;
      end
      else
      begin
        lbTempos.Items.Insert(ds.RecNo, '0');
        ds.Append;
        CopiaCamposGuardados(False);
        ds.FieldByName('TIPO').AsString := 'LETRA';
        ds.FieldByName('ORDEM').AsInteger := ordem + i;
        ds.FieldByName('TEMPO').AsString := '0';
      end;
      ds.FieldByName('LETRA').AsString := letra;
      ds.FieldByName('LETRA_UCASE').AsString := UTF8UpperCase(letra);
      ds.FieldByName('LETRA_AUX').AsString := param.Values['_LETRA_AUX'];
      ds.Post;
    end;

    PosicionaSlide;
  finally
    ds.EnableControls;
    linhas.Free;
  end;

  carregaSlide;
  modifica;
end;

procedure TfEditorSlides.btNovoClick(Sender: TObject);
begin
  if not SalvarAntes then Exit;
  param.Values['novo'] := '1';
  param.Values['arquivo'] := '';
  param.Values['modifica'] := '0';
  param.Values['slide'] := '1';
  geraTitulo;
  Text2CDS;
  carregaSlide;
end;

procedure TfEditorSlides.btPausePlayClick(Sender: TObject);
var
  n: Integer;
begin
  if btPausePlay.ImageIndex = 8 then
  begin
    n := SlideAtual;
    if (Trim(param.Values['audio']) = '') then
    begin
      Application.MessageBox('Escolha um arquivo de áudio para reproduzir!', PChar(fmIndex.TITULO), MB_OK + MB_ICONEXCLAMATION);
      Exit;
    end
    else if not FileExists(param.Values['audio']) then
    begin
      Application.MessageBox('Arquivo de áudio não localizado!', PChar(fmIndex.TITULO), MB_OK + MB_ICONERROR);
      Exit;
    end
    else if (n > 1) and (n - 1 < lbTempos.Items.Count) and (StrToInt64Def(lbTempos.Items[n - 1], 0) <= 0) then
    begin
      Application.MessageBox('Não há tempo gravado neste slide! Reproduza a partir do primeiro slide para começar a gravar os tempos.',
        PChar(fmIndex.TITULO), MB_OK + MB_ICONEXCLAMATION);
      Exit;
    end;
  end;
  pauseplay;
end;

procedure TfEditorSlides.btRemoveGrClick(Sender: TObject);
var
  ds: TBufDataset;
begin
  if not PerguntaSimNao('Deseja realmente remover os tempos dos slides?', fmIndex.TITULO) then Exit;
  ds := DM.cdsSLIDE_MUSICA2;
  ds.DisableControls;
  try
    ds.First;
    while not ds.EOF do
    begin
      ds.Edit;
      ds.FieldByName('TEMPO').AsString := '0';
      ds.Post;
      if ds.RecNo - 1 < lbTempos.Items.Count then
        lbTempos.Items[ds.RecNo - 1] := '0';
      ds.Next;
    end;
    PosicionaSlide;
  finally
    ds.EnableControls;
  end;
  modifica;
end;

procedure TfEditorSlides.btRes0Click(Sender: TObject);
var
  ctag, w, h: Integer;
begin
  ctag := TComponent(Sender).Tag;

  btRes0.Down := (ctag = 0);
  btRes43.Down := (ctag = 43);
  btRes169.Down := (ctag = 169);

  if ctag = 0 then
    Panel.Align := alClient
  else
  begin
    Panel.Align := alNone;
    w := areaPanel.Width;
    if ctag = 43
      then h := Trunc(w / 4 * 3)
      else h := Trunc(w / 16 * 9);

    if h > areaPanel.Height then
    begin
      h := areaPanel.Height;
      if ctag = 43
        then w := Trunc(h / 3 * 4)
        else w := Trunc(h / 9 * 16);
    end;

    Panel.SetBounds(Trunc(areaPanel.Width / 2) - Trunc(w / 2),
      Trunc(areaPanel.Height / 2) - Trunc(h / 2), w, h);
  end;
  param.Values['res'] := IntToStr(ctag);
  carregaSlide;
  fmIndex.ajustaImagem(imgFundo, pnlLetra, StrToIntDef(param.Values['posicao'], 0));
end;

procedure TfEditorSlides.GravaArquivo(const arquivo: string);
var
  arq: string;
begin
  arq := arquivo;
  if LowerCase(ExtractFileExt(arq)) <> '.slja' then
    arq := arq + '.slja';
  param.Values['arquivo'] := arq;
  CDS2Text;
  param.Values['novo'] := '0';
  param.Values['modifica'] := '0';
  geraTitulo;
end;

procedure TfEditorSlides.btSalvarClick(Sender: TObject);
begin
  if (param.Values['arquivo'] = '') or
     (LowerCase(ExtractFileExt(param.Values['arquivo'])) <> '.slja') then
  begin
    btSalvarComoClick(Sender);
    Exit;
  end;

  try
    GravaArquivo(param.Values['arquivo']);
  except
    on E: Exception do
      Application.MessageBox(PChar(string('Não foi possível salvar o arquivo.' + LineEnding + E.Message)),
        PChar(fmIndex.TITULO), MB_OK + MB_ICONERROR);
  end;
  geraTitulo;
end;

procedure TfEditorSlides.btSalvarComoClick(Sender: TObject);
var
  arquivo, anterior: string;
begin
  arquivo := fmIndex.saveDialog('geral', FILTRO_SLJA);
  BringToFront;
  if arquivo <> '' then
  begin
    anterior := param.Values['arquivo'];
    try
      GravaArquivo(arquivo);
    except
      on E: Exception do
      begin
        param.Values['arquivo'] := anterior;
        Application.MessageBox(PChar(string('Não foi possível salvar o arquivo.' + LineEnding + E.Message)),
          PChar(fmIndex.TITULO), MB_OK + MB_ICONERROR);
      end;
    end;
  end;
  geraTitulo;
end;

procedure TfEditorSlides.carregaImagem(dir: string);
begin
  imgFundo.Visible := False;
  if not FileExists(dir) then
    imgFundo.Picture.Clear
  else
  begin
    try
      imgFundo.Picture.LoadFromFile(dir);
      fmIndex.ajustaImagem(imgFundo, pnlLetra, StrToIntDef(param.Values['posicao'], 0));
    except
      imgFundo.Picture.Clear;   { imagem corrompida/formato desconhecido }
    end;
  end;
  imgFundo.Visible := True;
end;

procedure TfEditorSlides.LiberaAudio;
begin
  if bass_channel <> 0 then
    BASS_ChannelStop(bass_channel);
  if bass_musica <> 0 then
    BASS_SampleFree(bass_musica);
  bass_channel := 0;
  bass_musica := 0;
  param.Values['audio_rep'] := '';
end;

procedure TfEditorSlides.carregaMusica;
var
  musica: string;
begin
  LiberaAudio;
  musica := CaminhoLocal(param.Values['audio']);

  if ((BASS_GetVersion shr 16) <> BASSVERSION) then
  begin
    Application.MessageBox(PChar('A versão do seu arquivo "BASS" está incorreta!'), PChar(fmIndex.TITULO), MB_OK + MB_ICONERROR);
    Exit;
  end;

  { inicia o dispositivo padrão; se outra tela já iniciou, segue }
  if not BASS_Init(-1, 44100, 0, Handle, nil) and (BASS_ErrorGetCode <> BASS_ERROR_ALREADY) then
  begin
    Error('Erro ao iniciar áudio "' + musica + '"!');
    Exit;
  end;

  try
    fmIndex.carregaPluginsBass;
    bass_musica := BASS_SampleLoad(False, PChar(musica), 0, 0, 3, BASS_SAMPLE_OVER_POS or BASS_UNICODE);
    bass_channel := BASS_SampleGetChannel(bass_musica, False);
    if (bass_channel = 0) or not BASS_ChannelPlay(bass_channel, False) then
    begin
      Error('Erro ao reproduzir áudio "' + musica + '"!');
      LiberaAudio;
      Exit;
    end;
  except
    Application.MessageBox(PChar(string('O programa travou ao tentar reproduzir áudio "' + musica + '"')),
      PChar(fmIndex.TITULO), MB_OK + MB_ICONERROR);
    LiberaAudio;
    Exit;
  end;

  param.Values['audio_rep'] := param.Values['audio'];
end;

{ posição (bytes) gravada para o slide nslide (base 0); converte "m:s" ou
  "h:m:s" para bytes como o Delphi }
function TfEditorSlides.TempoEmBytes(nslide: Integer; formatoH: Boolean): Int64;
var
  stempo: string;
  partes: TStringList;
  seg: Integer;
begin
  Result := 0;
  if (nslide < 0) or (nslide >= lbTempos.Items.Count) then Exit;
  stempo := lbTempos.Items[nslide];
  if Pos(':', stempo) > 0 then
  begin
    partes := TStringList.Create;
    try
      ExtractStrings([':'], [], PChar(stempo), partes);
      if formatoH and (partes.Count >= 3) then
        seg := StrToIntDef(partes[1], 0) * 60 + StrToIntDef(partes[2], 0)
      else if partes.Count >= 2 then
        seg := StrToIntDef(partes[0], 0) * 60 + StrToIntDef(partes[1], 0)
      else
        seg := 0;
    finally
      partes.Free;
    end;
    if bass_channel <> 0
      then Result := BASS_ChannelSeconds2Bytes(bass_channel, seg)
      else Result := 0;
    lbTempos.Items[nslide] := IntToStr(Result);
  end
  else
    Result := StrToInt64Def(stempo, 0);
end;

procedure TfEditorSlides.carregaSlide(setPosicao: Boolean);
var
  posT: Int64;
  nslide: Integer;
  ds: TBufDataset;
begin
  carregando_slide := True;
  ds := DM.cdsSLIDE_MUSICA2;
  if ds.RecordCount = 0 then
  begin
    tmrSlideCarregado.Enabled := True;
    Exit;
  end;

  PosicionaSlide;
  DBGrid1.Invalidate;

  lblLetra.Visible := False;
  lblLetra_aux.Visible := False;
  imgFundoTexto.Visible := False;

  if ds.RecNo = 1 then
  begin
    param.Values['audio'] := CaminhoLocal(ds.FieldByName('URL_MUSICA').AsString);
    if (btPausePlay.ImageIndex = 9)
      then btRemoveAudio.Enabled := False
      else btRemoveAudio.Enabled := (param.Values['audio'] <> '');
  end;
  textoLetra.Text := ds.FieldByName('LETRA').AsString;
  textoLetraAux.Text := ds.FieldByName('LETRA_AUX').AsString;
  tamanhoLetra.Value := ds.FieldByName('TAMANHO_LETRA').AsInteger;
  tamanhoLetra_aux.Value := ds.FieldByName('TAMANHO_LETRA_AUX').AsInteger;
  corLetra.ColorValue := CorDoCampo(ds.FieldByName('COR_LETRA').AsString, clWhite);
  corLetra_aux.ColorValue := CorDoCampo(ds.FieldByName('COR_LETRA_AUX').AsString, clWhite);
  corFundo.ColorValue := CorDoCampo(ds.FieldByName('COR_FUNDO').AsString, clBlack);
  btRemoveImagem.Enabled := (ds.FieldByName('IMAGEM').AsString <> '');
  posicaoFundo.ItemIndex := ds.FieldByName('IMAGEM_POSICAO').AsInteger - 1;
  fundoTransparente.Checked := not ds.FieldByName('FUNDO_LETRA').AsBoolean;

  param.Values['imagem'] := CaminhoLocal(ds.FieldByName('IMAGEM').AsString);
  param.Values['posicao'] := ds.FieldByName('IMAGEM_POSICAO').AsString;
  if (param.Values['imagem'] <> '') then
  begin
    if (param.Values['imagem'] <> param.Values['u_imagem']) then
    begin
      param.Values['u_imagem'] := param.Values['imagem'];
      param.Values['u_posicao'] := param.Values['posicao'];
      carregaImagem(param.Values['imagem']);
    end
    else if param.Values['u_posicao'] <> param.Values['posicao'] then
    begin
      param.Values['u_posicao'] := param.Values['posicao'];
      fmIndex.ajustaImagem(imgFundo, pnlLetra, StrToIntDef(param.Values['posicao'], 0));
    end;
  end
  else
  begin
    imgFundo.Picture.Clear;
    param.Values['u_imagem'] := '';
    param.Values['u_posicao'] := '';
  end;

  if (tamanhoLetra.Value <= 0) then
  begin
    if ds.FieldByName('TIPO').AsString = 'CAPA'
      then tamanhoLetra.Value := 18
      else tamanhoLetra.Value := 14;
  end;
  if (tamanhoLetra_aux.Value <= 0) then tamanhoLetra_aux.Value := 10;
  lblLetra.Caption := UTF8UpperCase(textoLetra.Text);
  lblLetra_aux.Caption := UTF8UpperCase(textoLetraAux.Text);
  lblLetra.Font.Color := corLetra.ColorValue;
  lblLetra_aux.Font.Color := corLetra_aux.ColorValue;
  pnlLetra.Color := corFundo.ColorValue;
  lblSlides.Caption := 'SLIDE    ' + IntToStr(ds.RecNo) + ' / ' + IntToStr(ds.RecordCount);

  MostraTexto;

  if setPosicao and not pause then
  begin
    nslide := SlideAtual - 1;
    posT := TempoEmBytes(nslide, False);

    if (nslide > 0) and (posT = 0) then
    begin
      GaugeValor(gSlide, 0);
      pauseplay;
    end
    else
    begin
      GaugeMinimo(gSlide, posT);
      if bass_channel <> 0 then
        BASS_ChannelSetPosition(bass_channel, posT, BASS_POS_BYTE);
      tmrTempo.Enabled := True;
    end;
  end
  else
  begin
    GaugeFaixa(gSlide, 0, 1, 0);
    GaugeFaixa(gSlideTotal, 0, ds.RecordCount, SlideAtual - 1);
  end;

  tmrSlideCarregado.Enabled := True;
end;

procedure TfEditorSlides.CDS2Text;
begin
  DM.cdsSLIDE_MUSICA2.MergeChangeLog;
  fmIndex.copiaSlidesParaArquivo(param.Values['arquivo'], DM.cdsSLIDE_MUSICA2);
end;

{ Port: icones da lista "Posicao" (ItemsEx do .dfm, imagens 92 a 100) }
procedure TfEditorSlides.bsRibbonPage4Show(Sender: TObject);
begin
  IconesPosicaoImagem(bsRibbonPage4, DM.ico_16x16, 92);
end;

procedure TfEditorSlides.corFundoChangeColor(Sender: TObject);
begin
  if carregando_slide then Exit;
  if DM.cdsSLIDE_MUSICA2.RecordCount = 0 then Exit;
  PosicionaSlide;
  DM.cdsSLIDE_MUSICA2.Edit;
  DM.cdsSLIDE_MUSICA2.FieldByName('COR_FUNDO').AsString := ColorToString(corFundo.ColorValue);
  DM.cdsSLIDE_MUSICA2.Post;
  carregaSlide;
  modifica;
end;

procedure TfEditorSlides.corLetraChangeColor(Sender: TObject);
begin
  if carregando_slide then Exit;
  if DM.cdsSLIDE_MUSICA2.RecordCount = 0 then Exit;
  PosicionaSlide;
  DM.cdsSLIDE_MUSICA2.Edit;
  DM.cdsSLIDE_MUSICA2.FieldByName('COR_LETRA').AsString := ColorToString(corLetra.ColorValue);
  DM.cdsSLIDE_MUSICA2.Post;
  carregaSlide;
  modifica;
end;

procedure TfEditorSlides.corLetra_auxChangeColor(Sender: TObject);
begin
  if carregando_slide then Exit;
  if DM.cdsSLIDE_MUSICA2.RecordCount = 0 then Exit;
  PosicionaSlide;
  DM.cdsSLIDE_MUSICA2.Edit;
  DM.cdsSLIDE_MUSICA2.FieldByName('COR_LETRA_AUX').AsString := ColorToString(corLetra_aux.ColorValue);
  DM.cdsSLIDE_MUSICA2.Post;
  carregaSlide;
  modifica;
end;

procedure TfEditorSlides.DBGrid1CellClick(Column: TColumn);
begin
  param.Values['slide'] := IntToStr(DBGrid1.DataSource.DataSet.RecNo);
  carregaSlide;
end;

{ Delphi: coluna 0 = número do slide, 1 = texto, 2 = marca de tempo gravado;
  o slide atual em branco, a capa em amarelo }
procedure TfEditorSlides.DBGrid1DrawColumnCell(Sender: TObject;
  const Rect: TRect; DataCol: Integer; Column: TColumn; State: TGridDrawState);
var
  c: TCanvas;
  ds: TDataSet;
  r: TRect;
  estilo: TTextStyle;
  texto: string;
begin
  c := DBGrid1.Canvas;
  ds := DBGrid1.DataSource.DataSet;
  c.Font.Assign(DBGrid1.Font);
  c.Font.Color := clWhite;
  c.Brush.Color := TColor($00353535);
  if (ds = nil) or not ds.Active or ds.IsEmpty then
  begin
    c.FillRect(Rect);
    Exit;
  end;

  if ds.RecNo = 1 then
    c.Font.Color := TColor($002AC3F6);
  if ds.RecNo = SlideAtual then
  begin
    c.Brush.Color := TColor($00FFFFFF);
    c.Font.Color := TColor($00353535);
  end;
  if (Column.Index = 2) and (ds.FieldByName('TEMPO').AsString <> '')
    and (ds.FieldByName('TEMPO').AsString <> '0') then
    c.Brush.Color := TColor($0000C6FD);

  c.FillRect(Rect);
  r := Rect;
  r.Top := r.Top + 10;
  r.Left := r.Left + 10;

  estilo := c.TextStyle;
  estilo.Wordbreak := True;
  estilo.SingleLine := False;
  estilo.Clipping := True;
  estilo.Opaque := False;
  estilo.Layout := tlTop;

  if Column.Index = 0 then
    texto := IntToStr(ds.RecNo)
  else if Column.Index = 1 then
  begin
    texto := ds.FieldByName('LETRA_UCASE').AsString;
    c.Font.Height := 22; { fonte da coluna no .dfm }
  end
  else
    texto := '';
  if texto <> '' then
    c.TextRect(r, r.Left, r.Top, texto, estilo);
end;

procedure TfEditorSlides.DBGrid1KeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  { a navegação é pelas teclas do formulário (fmIndex.FormKeyUp) }
  Key := 0;
end;

procedure TfEditorSlides.DBGrid1KeyPress(Sender: TObject; var Key: Char);
begin
  Key := #0;
end;

procedure TfEditorSlides.dbGridDrawColumnCell(Sender: TObject;
  const Rect: TRect; DataCol: Integer; Column: TColumn; State: TGridDrawState);
begin
  fmIndex.DBGridDrawColumnCell(Sender, Rect, DataCol, Column, State);
end;

procedure TfEditorSlides.Error(msg: string);
var
  s: string;
begin
  s := msg + LineEnding + 'Verifique se o dispositivo de áudio está conectado em seu computador.' +
    LineEnding + '(Código do Erro: ' + IntToStr(BASS_ErrorGetCode) + ')';
  Application.MessageBox(PChar(s), PChar(fmIndex.TITULO), MB_OK + MB_ICONERROR);
end;

type
  TGradeAcesso = class(TDBGrid);

{ Ribbon como no Delphi: faixa azul com as abas (as nativas do Qt ficam
  escondidas), titulos embaixo dos grupos, so a divisoria entre eles e setas
  quando a janela e mais estreita que os grupos. As cores da faixa sao as da
  janela principal; as do corpo, as do estilo. }
procedure TfEditorSlides.FormCreate(Sender: TObject);
var
  corpo, azul: TColor;
begin
  bsRibbon1.ShowTabs := False;
  bsRibbon1.SemQuadro := True;
  FFaixa := TfmFaixaAbas.Create(Self);
  FFaixa.Parent := Self;
  FFaixa.Align := alTop;
  FFaixa.Top := 0;
  bsRibbon1.Top := FFaixa.Height;
  { 57 px: AppButtonWidth do .dfm mais a margem }
  FFaixa.Liga(bsRibbon1, 57);
  azul := fmIndex.pnlfmBarraTituloForm.Color;
  { clForm: em alguns temas escuros do Kvantum a cor dos botoes (clBtnFace) e clara }
  corpo := ColorToRGB(clForm);
  Color := corpo;
  Font.Color := CorTextoSobre(corpo);
  textoLetra.Font.Color := CorTextoSobre(clWindow);
  textoLetraAux.Font.Color := textoLetra.Font.Color;
  FFaixa.Cores(azul, CorTextoSobre(azul), corpo, CorTextoSobre(corpo));
  with LinhaRibbon(bsRibbon1) do
    Brush.Color := MisturaCor(corpo, CorTextoSobre(corpo), 12);
  RotulosDosGrupos(bsRibbon1);
  CorRotulosGrupos(bsRibbon1, corpo);
  RibbonDelphi(bsRibbon1);
  RibbonRolagemInstala(bsRibbon1);
  { o TDBGrid da LCL nao publica a cor das linhas (GridLineColor no .dfm) }
  TGradeAcesso(DBGrid1).GridLineColor := 5395026;
end;

procedure TfEditorSlides.FormActivate(Sender: TObject);
var
  ms: TMemoryStream;
begin
  if (param.Values['load'] <> '1') then
  begin
    bsRibbon1.ActivePage := bsArquivo;
    FFaixa.Invalidate;
    pause := True;
    acaoPauseplay(False);

    fmIndex.desenvolvedor(fmIndex.pnlModDes.Visible);

    if imgFundoTexto.Picture.Graphic = nil then
    begin
      ms := TMemoryStream.Create;
      try
        ms.WriteBuffer(PNG_FUNDO_TEXTO, SizeOf(PNG_FUNDO_TEXTO));
        ms.Position := 0;
        imgFundoTexto.Picture.LoadFromStream(ms);
      finally
        ms.Free;
      end;
    end;

    if not DM.cdsSLIDE_MUSICA2.Active then
      DM.cdsSLIDE_MUSICA2.CreateDataSet;
    DM.cdsSLIDE_MUSICA2.Close;   { EmptyDataSet }
    DM.cdsSLIDE_MUSICA2.Open;

    lblLetra.Font.Name := 'DIN Condensed';
    lblLetra_aux.Font.Name := 'DIN Condensed';
    { 'DIN Condensed' -> D-DIN Condensed embutida (fontes/) }
    SubstituiFontesAusentes(Self);
    carregando_slide := True;

    param.Values['modifica'] := '0';
    btNovoClick(Sender);
    param.Values['load'] := '1';
  end;
end;

procedure TfEditorSlides.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  if (btPausePlay.ImageIndex <> 8) then
    pauseplay;

  if not SalvarAntes then
  begin
    CloseAction := caNone;
    Exit;
  end;

  tmrTempo.Enabled := False;
  LiberaAudio;
  LimpaExtracao;
  if DM.cdsSLIDE_MUSICA2.Active then
  begin
    DM.cdsSLIDE_MUSICA2.Close;   { libera os slides da memória }
    DM.cdsSLIDE_MUSICA2.Open;
  end;
  lbTempos.Items.Clear;
  imgFundo.Picture.Clear;
  param.Values['load'] := '';
end;

procedure TfEditorSlides.FormDestroy(Sender: TObject);
begin
  LiberaAudio;
end;

procedure TfEditorSlides.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmIndex.FormKeyUp(Sender, Key, Shift);
end;

procedure TfEditorSlides.FormResize(Sender: TObject);
begin
  { Delphi: o ribbon reposicionava; aqui reaplica a proporção escolhida }
  if (param <> nil) and (param.Values['load'] = '1') and (param.Values['res'] <> '') and
     (param.Values['res'] <> '0') then
  begin
    if param.Values['res'] = '43' then btRes0Click(btRes43)
    else btRes0Click(btRes169);
  end
  else if (param <> nil) and (param.Values['load'] = '1') and (DM.cdsSLIDE_MUSICA2.RecordCount > 0) then
    MostraTexto;
end;

procedure TfEditorSlides.fundoTransparenteClick(Sender: TObject);
begin
  if carregando_slide then Exit;
  if DM.cdsSLIDE_MUSICA2.RecordCount = 0 then Exit;
  PosicionaSlide;
  DM.cdsSLIDE_MUSICA2.Edit;
  DM.cdsSLIDE_MUSICA2.FieldByName('FUNDO_LETRA').AsBoolean := not fundoTransparente.Checked;
  DM.cdsSLIDE_MUSICA2.Post;
  carregaSlide;
  modifica;
end;

procedure TfEditorSlides.geraTitulo;
var
  titulo: string;
begin
  titulo := '';
  if (param.Values['modifica'] = '1') then
    titulo := titulo + '* ';
  if (param.Values['arquivo'] <> '') then
    titulo := titulo + '[' + param.Values['arquivo'] + ']'
  else
    titulo := titulo + 'Novo';
  titulo := titulo + ' - Editor de Músicas';
  Caption := titulo;
end;

procedure TfEditorSlides.modifica;
begin
  { TClientDataSet.LogChanges = False no Delphi }
  DM.cdsSLIDE_MUSICA2.MergeChangeLog;
  param.Values['modifica'] := '1';
  geraTitulo;
end;

procedure TfEditorSlides.pauseplay;
begin
  acaoPauseplay(pause);

  pause := not pause;
  if not pause then
    carregaSlide(True);
  tmrTempo.Enabled := not pause;
end;

procedure TfEditorSlides.posicaoFundoClick(Sender: TObject);
begin
  if carregando_slide then Exit;
  if DM.cdsSLIDE_MUSICA2.RecordCount = 0 then Exit;
  PosicionaSlide;
  DM.cdsSLIDE_MUSICA2.Edit;
  DM.cdsSLIDE_MUSICA2.FieldByName('IMAGEM_POSICAO').AsInteger := posicaoFundo.ItemIndex + 1;
  DM.cdsSLIDE_MUSICA2.Post;
  carregaSlide;
  modifica;
end;

procedure TfEditorSlides.replicaFormatacaoFundo(Sender: TObject);
var
  ctag, i, ini, fin: Integer;
  ds: TBufDataset;
begin
  ds := DM.cdsSLIDE_MUSICA2;
  if ds.RecordCount = 0 then Exit;
  ctag := TComponent(Sender).Tag;
  if ctag = 1 then begin ini := SlideAtual; fin := ini + 1; end
  else if ctag = 2 then begin ini := SlideAtual; fin := ds.RecordCount; end
  else if ctag = 3 then begin ini := 1; fin := ds.RecordCount; end
  else Exit;
  if fin > ds.RecordCount then fin := ds.RecordCount;

  ds.RecNo := ini;
  param.Values['_COR_FUNDO'] := ds.FieldByName('COR_FUNDO').AsString;
  param.Values['_IMAGEM'] := ds.FieldByName('IMAGEM').AsString;
  param.Values['_IMAGEM_POSICAO'] := ds.FieldByName('IMAGEM_POSICAO').AsString;

  ds.DisableControls;
  try
    for i := ini to fin do
    begin
      ds.RecNo := i;
      ds.Edit;
      ds.FieldByName('COR_FUNDO').AsString := param.Values['_COR_FUNDO'];
      ds.FieldByName('IMAGEM').AsString := param.Values['_IMAGEM'];
      ds.FieldByName('IMAGEM_POSICAO').AsString := param.Values['_IMAGEM_POSICAO'];
      ds.Post;
    end;
    PosicionaSlide;
  finally
    ds.EnableControls;
  end;
  carregaSlide;
  modifica;
end;

procedure TfEditorSlides.tamanhoLetraChange(Sender: TObject);
begin
  if carregando_slide then Exit;
  if DM.cdsSLIDE_MUSICA2.RecordCount = 0 then Exit;
  PosicionaSlide;
  DM.cdsSLIDE_MUSICA2.Edit;
  DM.cdsSLIDE_MUSICA2.FieldByName('TAMANHO_LETRA').AsInteger := tamanhoLetra.Value;
  DM.cdsSLIDE_MUSICA2.Post;
  carregaSlide;
  modifica;
end;

procedure TfEditorSlides.tamanhoLetra_auxChange(Sender: TObject);
begin
  if carregando_slide then Exit;
  if DM.cdsSLIDE_MUSICA2.RecordCount = 0 then Exit;
  PosicionaSlide;
  DM.cdsSLIDE_MUSICA2.Edit;
  DM.cdsSLIDE_MUSICA2.FieldByName('TAMANHO_LETRA_AUX').AsInteger := tamanhoLetra_aux.Value;
  DM.cdsSLIDE_MUSICA2.Post;
  carregaSlide;
  modifica;
end;

{ pasta extraída do .slja anterior: só a do editor, dentro do dir_temp }
procedure TfEditorSlides.LimpaExtracao;
var
  dir: string;
begin
  dir := FDirExtraido;
  FDirExtraido := '';
  if dir = '' then Exit;
  if Pos(fmIndex.dir_temp + '~edit_', dir) <> 1 then Exit;
  if DirectoryExists(dir) then
  begin
    { RecursiveDelete no nivel 1 esvazia e remove a pasta }
    fmIndex.RecursiveDelete(dir, 1);
  end;
end;

procedure TfEditorSlides.Text2CDS;
var
  arquivo, dir_t: string;
  modelo: TStringList;
  zip: TUnZipper;
begin
  { pausa e solta o áudio do arquivo anterior }
  if not pause then pauseplay;
  LiberaAudio;

  DM.cdsSLIDE_MUSICA2.Close;   { EmptyDataSet }
  DM.cdsSLIDE_MUSICA2.Open;
  LimpaExtracao;

  arquivo := param.Values['arquivo'];
  if (Trim(arquivo) = '') then
  begin
    arquivo := fmIndex.dir_temp + '~editor.tmp';
    modelo := TStringList.Create;
    try
      modelo.Add('[Geral]');
      modelo.Add('slides=3');
      modelo.Add('[Slide:1]');
      modelo.Add('tipo=CAPA');
      modelo.Add('letra=Título');
      modelo.Add('fundo_letra=1');
      modelo.Add('tamanho_letra=18');
      modelo.Add('tamanho_letra_aux=10');
      modelo.Add('cor_letra=#efb400');
      modelo.Add('cor_letra_aux=#efb400');
      modelo.Add('[Slide:2]');
      modelo.Add('tipo=LETRA');
      modelo.Add('letra=Texto');
      modelo.Add('fundo_letra=1');
      modelo.Add('tamanho_letra=14');
      modelo.Add('tamanho_letra_aux=10');
      modelo.Add('cor_letra=#FFFFFF');
      modelo.Add('cor_letra_aux=#efb400');
      modelo.Add('[Slide:3]');
      modelo.Add('tipo=LETRA');
      modelo.Add('letra=');
      modelo.Add('fundo_letra=1');
      modelo.Add('tamanho_letra=14');
      modelo.Add('tamanho_letra_aux=10');
      modelo.Add('cor_letra=#FFFFFF');
      modelo.Add('cor_letra_aux=#efb400');
      modelo.SaveToFile(arquivo);
    finally
      modelo.Free;
    end;
    param.Values['arquivo_temp'] := arquivo;
  end
  else if (LowerCase(ExtractFileExt(arquivo)) = '.slja') then
  begin
    dir_t := fmIndex.dir_temp + '~edit_' + FormatDateTime('yyyymmddhhnnsszzz', Now);
    FDirExtraido := dir_t;
    zip := TUnZipper.Create;
    try
      zip.FileName := arquivo;
      zip.OutputPath := dir_t;
      try
        zip.UnZipAllFiles;
      except
        on E: EZipError do
          raise Exception.Create('O arquivo está corrompido ou não é uma apresentação do LouvorJA.');
      end;
    finally
      zip.Free;
    end;
    arquivo := dir_t + PathDelim + 'slides.lja';
    if not FileExists(arquivo) then
      raise Exception.Create('O arquivo não contém os slides (slides.lja).');
  end;

  lbTempos.Items.Clear;
  fmIndex.copiaArquivoParaSlides(arquivo, DM.cdsSLIDE_MUSICA2, False, lbTempos, True);
  DM.cdsSLIDE_MUSICA2.MergeChangeLog;
  if arquivo = fmIndex.dir_temp + '~editor.tmp' then
    DeleteFile(arquivo);
  param.Values['u_imagem'] := '';
  param.Values['u_posicao'] := '';

  if dbGrid.Visible then fmIndex.AjustaLarguraCamposDBGrid(dbGrid);
end;

procedure TfEditorSlides.textoLetraAuxChange(Sender: TObject);
begin
  if carregando_slide then Exit;
  if DM.cdsSLIDE_MUSICA2.RecordCount = 0 then Exit;
  PosicionaSlide;
  DM.cdsSLIDE_MUSICA2.Edit;
  DM.cdsSLIDE_MUSICA2.FieldByName('LETRA_AUX').AsString := textoLetraAux.Text;
  DM.cdsSLIDE_MUSICA2.Post;

  lblLetra_aux.Caption := UTF8UpperCase(textoLetraAux.Text);
  MostraTexto;
  modifica;
end;

procedure TfEditorSlides.textoLetraChange(Sender: TObject);
begin
  if carregando_slide then Exit;
  if DM.cdsSLIDE_MUSICA2.RecordCount = 0 then Exit;
  PosicionaSlide;
  DM.cdsSLIDE_MUSICA2.Edit;
  DM.cdsSLIDE_MUSICA2.FieldByName('LETRA').AsString := textoLetra.Text;
  DM.cdsSLIDE_MUSICA2.FieldByName('LETRA_UCASE').AsString := UTF8UpperCase(textoLetra.Text);
  DM.cdsSLIDE_MUSICA2.Post;

  lblLetra.Caption := UTF8UpperCase(textoLetra.Text);
  MostraTexto;
  DBGrid1.Invalidate;
  modifica;
end;

procedure TfEditorSlides.tmrSlideCarregadoTimer(Sender: TObject);
begin
  carregando_slide := False;
  tmrSlideCarregado.Enabled := False;
end;

procedure TfEditorSlides.tmrTempoTimer(Sender: TObject);
var
  posT, len: QWord;
  nslide: Integer;
  next_time: Int64;
begin
  if (Trim(param.Values['audio']) = '') then
  begin
    tmrTempo.Enabled := False;
    pauseplay;
    Application.MessageBox('Escolha um arquivo de áudio para reproduzir!', PChar(fmIndex.TITULO), MB_OK + MB_ICONEXCLAMATION);
    Exit;
  end
  else if not FileExists(param.Values['audio']) then
  begin
    tmrTempo.Enabled := False;
    pauseplay;
    Application.MessageBox('Arquivo de áudio não localizado!', PChar(fmIndex.TITULO), MB_OK + MB_ICONERROR);
    Exit;
  end
  else if param.Values['audio_rep'] <> param.Values['audio'] then
  begin
    tmrTempo.Enabled := False;
    pauseplay;
    Exit;
  end;

  if (bass_channel <> 0) and (BASS_ChannelIsActive(bass_channel) = BASS_ACTIVE_PLAYING) then
  begin
    posT := BASS_ChannelGetPosition(bass_channel, BASS_POS_BYTE);
    len := BASS_ChannelGetLength(bass_channel, BASS_POS_BYTE);
    nslide := SlideAtual;
    if nslide < lbTempos.Items.Count
      then next_time := TempoEmBytes(nslide, True)
      else next_time := 0;
    param.Values['prox_tempo'] := IntToStr(next_time);

    if (fmIndex.lerParam('Musicas', 'ModoOperador', '1') = '1') then
    begin
      if next_time <= 0
        then GaugeFaixa(gSlide, gSlide.Min, len, posT)
        else GaugeFaixa(gSlide, gSlide.Min, next_time, posT);
      GaugeFaixa(gSlideTotal, 0, len, posT);
      lblTempo.Caption := fmIndex.SegundosToTime(Trunc(BASS_ChannelBytes2Seconds(bass_channel, posT)))
        + ' / ' + fmIndex.SegundosToTime(Trunc(BASS_ChannelBytes2Seconds(bass_channel, len)));
    end;

    if (next_time > 0) and (Int64(posT) >= next_time) then
    begin
      GaugeMinimo(gSlide, next_time);
      acaoSlide('prox', False);
    end;
  end
  else
  begin
    tmrTempo.Enabled := False;
    pauseplay;
  end;
end;

end.
