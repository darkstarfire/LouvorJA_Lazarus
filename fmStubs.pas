unit fmStubs;

{
  Stub temporario das dependencias de UI para permitir compilar o fmMenu
  (TfmIndex) no Linux antes dos forms reais serem portados.

  - TfmIndexStub: versao minimal do fmIndex usada por dmComponentes e pelo
    fmTransmitir (lerParam/gravaParam, GetIP, removeTagsHTML, controles do
    player/sorteio). O fmMenu real declara sua propria variavel fmIndex.
  - TfXxx (ex-TfXxxStub): forms nao portados. O fmMenu os cria via
    fIniciando.AppCreateForm(TfXxx, fXxx); os construtores criam os
    controles que o codigo do fmMenu toca, para o form nao estourar com
    nil quando uma janela stub e aberta.
  - TfIniciando: LANG/Translate/paramexec + AppCreateForm (que no stub
    usa CreateNew: nao ha .lfm por tras).

  Substituir pelas units reais conforme o port avancar.
}

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Buttons, CheckLst,
  ComCtrls, Grids, DBGrids, valedit, IniFiles, IdStack, RegExpr, uMediaPlayer;

type
  TDiasArray = array of Integer;

  TfmIndexStub = class(TForm)
  private
    function RemoveAcento(Str: string): string;
    procedure CriaControles;
  public
    // --- dados lidos/gravados pelo programa ---
    TITULO: PChar;
    arq_liturgia: string;
    dir_config: string;
    dir_dados: string;
    dir_temp: string;
    origemPlayer: string;

    // --- controles acessados pelo fmTransmitir ---
    MediaPlayer1: TMediaPlayer;
    btAnotTempo: TSpeedButton;
    btIniciarCrono: TSpeedButton;
    btSortear: TSpeedButton;
    btZerarCrono: TSpeedButton;
    btplPause: TSpeedButton;
    btplPlay: TSpeedButton;
    cbFormatoTempoCrono: TComboBox;
    lbCrono: TCheckListBox;
    lbSorteado: TCheckListBox;
    lbSorteio: TCheckListBox;
    lblPlayer: TLabel;
    lmdBibliaInfo: TLabel;
    lmdBibliaTxt: TLabel;
    lmdCrono: TLabel;
    lmdSorteio: TLabel;
    loadCol: TValueListEditor;
    vlSorteados: TValueListEditor;
    vlSorteio: TValueListEditor;
    opSort_Fin: TEdit;
    opSort_Ini: TEdit;
    opSort_Nm: TEdit;
    pnlPlayer: TPanel;
    rbDirecao: TRadioGroup;
    spServer: TPanel;
    txtDecr: TEdit;

    // --- relogio/cronometro (usados por DM.tmrRelogioTimer via with fmIndex) ---
    PageControl1: TPageControl;
    tsRelogio: TTabSheet;
    tsCronoCulto: TTabSheet;
    spData: TPanel;
    spRelogio: TPanel;
    pnlRelogio: TPanel;
    lmdRelogio: TLabel;
    cbFormatoHora: TComboBox;
    pnlEscSB: TPanel;
    lmdEscSb: TLabel;
    lmdEscSbR: TLabel;
    cbEscSBRelogioFunc: TCheckBox;
    btLigar: TSpeedButton;
    cbFormatoHoraES: TComboBox;
    cbFormatoTempoES: TComboBox;
    lblCronoCFim: TLabel;
    tEscSBCrono: TDateTime;

    constructor CreateNew(AOwner: TComponent); reintroduce;

    // --- funcoes puras (ja funcionam) ---
    function GetIP(): string;
    function VersaoExe: String;
    function lerParam(Grupo, Param, Valor: string; Arquivo: string = '';
      Diretorio: string = ''): string;
    function removeTagsHTML(texto: string): string;
    function termo_busca(busca: string): string;

    // --- gravacao de configuracao ---
    procedure gravaParam(Grupo, Param, Valor: string; Arquivo: string = '');

    // --- rotinas ainda nao portadas: vao virar corpo do fmMenu real ---
    procedure buscaMusicas;
    procedure SorteioContador();
    procedure escSBTempo();
    procedure abreLetraMusica(tipo: string; param: string; musicaID: Integer;
      audio: boolean = True);
    procedure abreVideoOn(videoID: string; videoTITULO: string = '');
    procedure carregaBiblia(tipo: string);
    procedure carregaConfiguracoes(pagina: string);
    procedure carregaLiturgia(semana: Integer);
    procedure inicializaBiblia;
    procedure processaArquivo(arq: string; sairSeInvalido: Boolean = false);

    // --- handlers de evento chamados como metodos ---
    procedure DBCtrlGridBibliaLivroClick(Sender: TObject);
    procedure DBCtrlGridBibliaVersiculoClick(Sender: TObject);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure btAddSorteioClick(Sender: TObject);
    procedure btAddSorteioNMClick(Sender: TObject);
    procedure btAnotTempoClick(Sender: TObject);
    procedure btBibVersAntClick(Sender: TObject);
    procedure btBibVersSegClick(Sender: TObject);
    procedure btIniciarCronoClick(Sender: TObject);
    procedure btSortearClick(Sender: TObject);
    procedure btZerarCronoClick(Sender: TObject);
    procedure btplFecharClick(Sender: TObject);
    procedure btplPauseClick(Sender: TObject);
    procedure btplPlayClick(Sender: TObject);
    procedure lit_modItem_textoClick(Sender: TObject);
  end;

  // Splash/arranque: AppCreateForm e o truque do Delphi para criar forms
  // depois do splash; aqui vira CreateForm generico sem resource LFM.
  TfIniciando = class(TForm)
  public
    LANG: string;
    paramexec: TValueListEditor;
    constructor CreateNew(AOwner: TComponent); reintroduce;
    function Translate(const texto: string): string;
    procedure AppCreateForm(InstanceClass: TComponentClass; var Reference);
  end;

  TfMusica = class(TForm)
  private
    // 'Monitor' tambem e propriedade do TCustomForm do LCL: o campo publico
    // do Delphi vira propriedade com storage propria, que esconde a herdada.
    Fmonitor: Integer;
    function GetMonitor: Integer;
    procedure SetMonitor(AValue: Integer);
  public
    lblLetra: TLabel;
    lbLetras: TListBox;
    pnGrid: TPanel;
    pnlAdm: TPanel;
    nslide: Integer;
    tipo: string;
    param: string;
    musicaID: Integer;
    albumID: Integer;
    audio: Boolean;
    inicio: Boolean;
    property monitor: Integer read GetMonitor write SetMonitor;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
    procedure acaoSlide(acao: string; setPosicao: Boolean = True;
      ac_album: Boolean = True);
    procedure defineFila(arquivos: TStrings; pos: Integer);
    procedure refresh;
    procedure pauseplay;
    procedure btGravaAClick(Sender: TObject);
    procedure btGravaRClick(Sender: TObject);
    procedure btProxGravaClick(Sender: TObject);
    procedure btRefreshClick(Sender: TObject);
  end;

  TfVideoOn = class(TForm)
  public
    videoID: string;
    id: string;
    tempoAtual: Double;
    duracao: Double;
    estado: Integer;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
    procedure reproduz;
    procedure pausa;
    procedure buscaSegundos(segundos: Double);
    procedure consultaEstado;
    function tocando: Boolean;
    function terminou: Boolean;
  end;

  TfMusicaOperador = class(TForm)
  public
    lblTempo: TLabel;
    lblSlides: TLabel;
    gSlide: TProgressBar;
    gSlideTotal: TProgressBar;
    pnlProgress: TPanel;
    pnlErroMsg: TPanel;
    btPausePlay: TSpeedButton;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;

  { Mesma forma que TfMusicaOperador: tela de retorno da musica (monitor 3) }
  TfMusicaRetorno = class(TForm)
  public
    lblTempo: TLabel;
    lblSlides: TLabel;
    gSlide: TProgressBar;
    gSlideTotal: TProgressBar;
    pnlProgress: TPanel;
    pnlErroMsg: TPanel;
    btPausePlay: TSpeedButton;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;

  TfMonitorSorteio = class(TForm)
  public
    lbSorteio: TCheckListBox;
    lbSorteado: TCheckListBox;
    lmdSorteio: TLabel;
    imgSorteio: TImage;
    pnlSorteio: TPanel;
    pnlSorteioE: TPanel;
    pnlSorteioD: TPanel;
    gSorteio: TProgressBar;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;

  TfMonitorRelogio = class(TForm)
  public
    pnlRelogio: TPanel;
    lmdRelogio: TLabel;
    imgRelogio: TImage;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;

  TfMonitorTextoInterativo = class(TForm)
  public
    RichEdit0: TMemo;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;

  TfMonitorPainelDinamico = class(TForm)
  public
    pnlTxtPainelD: TPanel;
    lmdTxtPainelD: TLabel;
    imgTxtPainelD: TImage;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;

  TfMonitorCronometro = class(TForm)
  public
    pnlCrono: TPanel;
    pnlTempoGravado: TPanel;
    lmdCrono: TLabel;
    imgCrono: TImage;
    gCrono: TProgressBar;
    lbCrono: TCheckListBox;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;

  TfMonitorCronometroCulto = class(TForm)
  public
    pnlEscSB: TPanel;
    lmdEscSb: TLabel;
    lmdEscSbR: TLabel;
    imgEscSB: TImage;
    gEscSbR: TProgressBar;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;

  TfMonitorBibliaBusca = class(TForm)
  public
    pnlBibliaBusca: TPanel;
    lmdBibliaBuscaTxt: TLabel;
    lmdBibliaBuscaInfo: TLabel;
    imgBibliaBusca: TImage;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;

  TfMonitorBiblia = class(TForm)
  public
    pnlBiblia: TPanel;
    lmdBibliaTxt: TLabel;
    lmdBibliaInfo: TLabel;
    imgBiblia: TImage;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;

  TfMonitorMenuMusicas = class(TForm)
  public
    lblTitulo: TLabel;
    lblSubtitulo: TLabel;
    imgCapa: TImage;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;

  TfListaMusica = class(TForm)
  public
    lblTitulo: TLabel;
    lblSubtitulo: TLabel;
    pnlBotoes: TPanel;
    imgCapa: TImage;
    DBCtrlGrid: TDBGrid;
    btExp_MenuMusicas: TSpeedButton;
    inicio: Boolean;
    id_album: Integer;
    dir: string;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
    procedure btExp_MenuMusicasClick(Sender: TObject);
  end;

  TfLiturgia = class(TForm)
  public
    cbItens: TComboBox;
    txtItem: TEdit;
    edtDiretorio: TEdit;
    edtAnotacao: TEdit;
    arquivoInicial: string;
    id: string;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
    procedure btAddClick(Sender: TObject);
  end;

  TfAtualiza = class(TForm)
  public
    arquivos: TStrings;
    cancela: Boolean;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;

  TfBuscaMusica = class(TForm)
  public
    id: Integer;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;

  TfItensAgendados = class(TForm)
  public
    id: string;
    tipo: string;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;

  TfLetra = class(TForm)
  public
    txtLocaliz: TEdit;
    id_mus: Integer;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
    procedure txtLocalizChange(Sender: TObject);
  end;

  TfNovaVersao = class(TForm)
  public
    lblVAtu: TLabel;
    lblVNova: TLabel;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;

  TfHelp = class(TForm)
  public
    tabPage: string;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;

  TfFavoritos = class(TForm)
  public
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;

  TfArquivosFalta = class(TForm)
  public
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;

  TfArquivosExcesso = class(TForm)
  public
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;

  TfEditorSlides = class(TForm)
  public
    param: TPanel;
    dbGrid: TDBGrid;
    lbTempos: TListBox;
    btNovo: TSpeedButton;
    btNovoSlide: TSpeedButton;
    btAbrir: TSpeedButton;
    btSalvar: TSpeedButton;
    btExcluiSlide: TSpeedButton;
    btDuplicaSlide: TSpeedButton;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
    procedure acaoSlide(acao: string);
    procedure pauseplay;
    procedure carregaSlide;
    procedure btNovoClick(Sender: TObject);
    procedure btNovoSlideClick(Sender: TObject);
    procedure btAbrirClick(Sender: TObject);
    procedure btSalvarClick(Sender: TObject);
    procedure btExcluiSlideClick(Sender: TObject);
    procedure btGravaAClick(Sender: TObject);
    procedure btGravaRClick(Sender: TObject);
    procedure btProjetaClick(Sender: TObject);
  end;

  TfPlayer = class(TForm)
  public
    Panel1: TPanel;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
    procedure ajustaProporcao;
  end;

  TfIdentificaMonitores = class(TForm)
  public
    rotulo: TLabel;
    detalhes: TLabel;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;

  TfCopiaLiturgiaDia = class(TForm)
  public
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
    constructor CreateDialog(AOwner: TComponent; ADiaOrigem: Integer);
    function GetDiasSelecionados: TDiasArray;
    function GetSobrescrever: Boolean;
  end;

var
  fmIndex: TfmIndexStub;
  fIniciando: TfIniciando;
  fMusica: TfMusica;
  fVideoOn: TfVideoOn;
  fMusicaOperador: TfMusicaOperador;
  fMusicaRetorno: TfMusicaRetorno;
  fMonitorSorteio: TfMonitorSorteio;
  fMonitorRelogio: TfMonitorRelogio;
  fMonitorTextoInterativo: TfMonitorTextoInterativo;
  fMonitorPainelDinamico: TfMonitorPainelDinamico;
  fMonitorCronometro: TfMonitorCronometro;
  fMonitorCronometroCulto: TfMonitorCronometroCulto;
  fMonitorBibliaBusca: TfMonitorBibliaBusca;
  fMonitorBiblia: TfMonitorBiblia;
  fMonitorMenuMusicas: TfMonitorMenuMusicas;
  fListaMusica: TfListaMusica;
  fLiturgia: TfLiturgia;
  fAtualiza: TfAtualiza;
  fBuscaMusica: TfBuscaMusica;
  fItensAgendados: TfItensAgendados;
  fLetra: TfLetra;
  fNovaVersao: TfNovaVersao;
  fHelp: TfHelp;
  fFavoritos: TfFavoritos;
  fArquivosFalta: TfArquivosFalta;
  fArquivosExcesso: TfArquivosExcesso;
  fEditorSlides: TfEditorSlides;
  fPlayer: TfPlayer;
  fIdentificaMonitores: TfIdentificaMonitores;
  fCopiaLiturgiaDia: TfCopiaLiturgiaDia;

implementation

type
  TObjPtr = ^TObject;

// --- helpers de criacao de controles dos forms stub ---

function NovoL(AOwner: TComponent; AParent: TWinControl): TLabel;
begin
  Result := TLabel.Create(AOwner);
  Result.Parent := AParent;
end;

function NovoP(AOwner: TComponent; AParent: TWinControl): TPanel;
begin
  Result := TPanel.Create(AOwner);
  Result.Parent := AParent;
end;

function NovoI(AOwner: TComponent; AParent: TWinControl): TImage;
begin
  Result := TImage.Create(AOwner);
  Result.Parent := AParent;
end;

function NovoB(AOwner: TComponent; AParent: TWinControl): TSpeedButton;
begin
  Result := TSpeedButton.Create(AOwner);
  Result.Parent := AParent;
end;

constructor TfmIndexStub.CreateNew(AOwner: TComponent);
begin
  inherited CreateNew(AOwner, 0);
  TITULO := 'LouvorJA';
  arq_liturgia := '';
  dir_config := GetEnvironmentVariable('LOUVORJA_DIR_CONFIG');
  if dir_config = '' then
    dir_config := ExtractFilePath(ParamStr(0));
  dir_config := IncludeTrailingPathDelimiter(dir_config);
  dir_dados := GetEnvironmentVariable('LOUVORJA_DIR_DADOS');
  if dir_dados = '' then
    dir_dados := dir_config;
  dir_dados := IncludeTrailingPathDelimiter(dir_dados);
  dir_temp := GetTempDir;
  origemPlayer := '';
  CriaControles;
end;

procedure TfmIndexStub.CriaControles;

  function NovoBtn(AOwner: TComponent): TSpeedButton;
  begin
    Result := TSpeedButton.Create(AOwner);
    Result.Parent := Self;
  end;

begin
  MediaPlayer1 := TMediaPlayer.Create(Self);

  btAnotTempo := NovoBtn(Self);
  btIniciarCrono := NovoBtn(Self);
  btSortear := NovoBtn(Self);
  btZerarCrono := NovoBtn(Self);
  btplPause := NovoBtn(Self);
  btplPlay := NovoBtn(Self);

  cbFormatoTempoCrono := TComboBox.Create(Self);
  cbFormatoTempoCrono.Parent := Self;
  cbFormatoTempoCrono.Items.Add('hh:mm:ss');
  cbFormatoTempoCrono.Items.Add('mm:ss');
  cbFormatoTempoCrono.Items.Add('hh:mm:ss:ms');
  cbFormatoTempoCrono.Items.Add('mm:ss:ms');

  lbCrono := TCheckListBox.Create(Self);
  lbCrono.Parent := Self;
  lbSorteado := TCheckListBox.Create(Self);
  lbSorteado.Parent := Self;
  lbSorteio := TCheckListBox.Create(Self);
  lbSorteio.Parent := Self;

  lblPlayer := TLabel.Create(Self);
  lblPlayer.Parent := Self;
  lmdBibliaInfo := TLabel.Create(Self);
  lmdBibliaInfo.Parent := Self;
  lmdBibliaTxt := TLabel.Create(Self);
  lmdBibliaTxt.Parent := Self;
  lmdCrono := TLabel.Create(Self);
  lmdCrono.Parent := Self;
  lmdCrono.Caption := '00:00:00';
  lmdSorteio := TLabel.Create(Self);
  lmdSorteio.Parent := Self;
  lmdSorteio.Caption := '----';

  loadCol := TValueListEditor.Create(Self);
  loadCol.Parent := Self;
  vlSorteados := TValueListEditor.Create(Self);
  vlSorteados.Parent := Self;
  vlSorteio := TValueListEditor.Create(Self);
  vlSorteio.Parent := Self;

  opSort_Fin := TEdit.Create(Self);
  opSort_Fin.Parent := Self;
  opSort_Ini := TEdit.Create(Self);
  opSort_Ini.Parent := Self;
  opSort_Nm := TEdit.Create(Self);
  opSort_Nm.Parent := Self;

  pnlPlayer := TPanel.Create(Self);
  pnlPlayer.Parent := Self;

  rbDirecao := TRadioGroup.Create(Self);
  rbDirecao.Parent := Self;
  rbDirecao.Items.Add('Descendente');
  rbDirecao.Items.Add('Acrescente');

  spServer := TPanel.Create(Self);
  spServer.Parent := Self;

  txtDecr := TEdit.Create(Self);
  txtDecr.Parent := Self;

  PageControl1 := TPageControl.Create(Self);
  PageControl1.Parent := Self;
  tsRelogio := TTabSheet.Create(Self);
  tsRelogio.PageControl := PageControl1;
  tsCronoCulto := TTabSheet.Create(Self);
  tsCronoCulto.PageControl := PageControl1;

  spData := TPanel.Create(Self);
  spData.Parent := Self;
  spRelogio := TPanel.Create(Self);
  spRelogio.Parent := Self;
  pnlRelogio := TPanel.Create(Self);
  pnlRelogio.Parent := Self;
  lmdRelogio := TLabel.Create(Self);
  lmdRelogio.Parent := Self;

  cbFormatoHora := TComboBox.Create(Self);
  cbFormatoHora.Parent := Self;
  cbFormatoHora.Items.Add('hh:mm:ss');
  cbFormatoHora.ItemIndex := 0;

  pnlEscSB := TPanel.Create(Self);
  pnlEscSB.Parent := Self;
  lmdEscSb := TLabel.Create(Self);
  lmdEscSb.Parent := Self;
  lmdEscSbR := TLabel.Create(Self);
  lmdEscSbR.Parent := Self;

  cbEscSBRelogioFunc := TCheckBox.Create(Self);
  cbEscSBRelogioFunc.Parent := Self;

  btLigar := TSpeedButton.Create(Self);
  btLigar.Parent := Self;
  btLigar.Caption := 'Ligar';

  cbFormatoHoraES := TComboBox.Create(Self);
  cbFormatoHoraES.Parent := Self;
  cbFormatoHoraES.Items.Add('hh:mm:ss');
  cbFormatoHoraES.ItemIndex := 0;
  cbFormatoTempoES := TComboBox.Create(Self);
  cbFormatoTempoES.Parent := Self;
  cbFormatoTempoES.Items.Add('hh:mm');
  cbFormatoTempoES.ItemIndex := 0;

  lblCronoCFim := TLabel.Create(Self);
  lblCronoCFim.Parent := Self;
end;

function TfmIndexStub.GetIP(): string;
begin
  TIdStack.IncUsage;
  try
    Result := GStack.LocalAddress;
  finally
    TIdStack.DecUsage;
  end;
end;

function TfmIndexStub.VersaoExe: String;
begin
  Result := '0.0.0-port';
end;

function TfmIndexStub.lerParam(Grupo, Param, Valor: string; Arquivo: string;
  Diretorio: string): string;
var
  ArqIni: TCustomIniFile;
  dir: string;
begin
  Result := Valor;
  if Arquivo = '' then
    Arquivo := 'config.ja';
  if Trim(Diretorio) <> '' then
    dir := Diretorio
  else
    dir := dir_dados;
  try
    ArqIni := TIniFile.Create(dir + Arquivo);
    try
      Result := ArqIni.ReadString(Grupo, Param, Valor);
    finally
      ArqIni.Free;
    end;
  except
    // Erro ao ler nao deve quebrar a app
  end;
end;

procedure TfmIndexStub.gravaParam(Grupo, Param, Valor: string; Arquivo: string);
var
  ArqIni: TCustomIniFile;
begin
  if Arquivo = '' then
    Arquivo := 'config.ja';
  try
    ArqIni := TIniFile.Create(dir_dados + Arquivo);
    try
      ArqIni.WriteString(Grupo, Param, Valor);
    finally
      ArqIni.Free;
    end;
  except
    // Erro ao gravar nao deve quebrar a app
  end;
end;

function TfmIndexStub.removeTagsHTML(texto: string): string;
var
  r: TRegExpr;
begin
  r := TRegExpr.Create;
  try
    r.Expression := '<[^>]+>';
    Result := r.Replace(texto, '');
  finally
    r.Free;
  end;
end;

function TfmIndexStub.RemoveAcento(Str: string): string;
const
  ComAcento = 'áàâãäéèêëíìîïóòôõöúùûüçÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇ';
  SemAcento = 'aaaaaeeeeiiiiooooouuuucAAAAAEEEEIIIIOOOOOUUUUC';
var
  x: Integer;
begin
  for x := 1 to Length(Str) do
    if Pos(Str[x], ComAcento) <> 0 then
      Str[x] := SemAcento[Pos(Str[x], ComAcento)];
  Result := Str;
end;

function TfmIndexStub.termo_busca(busca: string): string;
begin
  busca := RemoveAcento(busca);
  busca := StringReplace(busca, '*', '%', [rfIgnoreCase, rfReplaceAll]);
  busca := LowerCase(busca);
  Result := busca;
end;

// ---------------------------------------------------------------------------
// Rotinas ainda nao portadas
// ---------------------------------------------------------------------------

procedure TfmIndexStub.buscaMusicas;
begin
end;

procedure TfmIndexStub.SorteioContador;
begin
end;

procedure TfmIndexStub.escSBTempo;
begin
end;

procedure TfmIndexStub.abreLetraMusica(tipo: string; param: string;
  musicaID: Integer; audio: boolean);
begin
end;

procedure TfmIndexStub.abreVideoOn(videoID: string; videoTITULO: string);
begin
end;

procedure TfmIndexStub.carregaBiblia(tipo: string);
begin
end;

procedure TfmIndexStub.carregaConfiguracoes(pagina: string);
begin
end;

procedure TfmIndexStub.carregaLiturgia(semana: Integer);
begin
end;

procedure TfmIndexStub.inicializaBiblia;
begin
end;

procedure TfmIndexStub.processaArquivo(arq: string; sairSeInvalido: Boolean);
begin
end;

procedure TfmIndexStub.DBCtrlGridBibliaLivroClick(Sender: TObject);
begin
end;

procedure TfmIndexStub.DBCtrlGridBibliaVersiculoClick(Sender: TObject);
begin
end;

procedure TfmIndexStub.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
end;

procedure TfmIndexStub.btAddSorteioClick(Sender: TObject);
begin
end;

procedure TfmIndexStub.btAddSorteioNMClick(Sender: TObject);
begin
end;

procedure TfmIndexStub.btAnotTempoClick(Sender: TObject);
begin
end;

procedure TfmIndexStub.btBibVersAntClick(Sender: TObject);
begin
end;

procedure TfmIndexStub.btBibVersSegClick(Sender: TObject);
begin
end;

procedure TfmIndexStub.btIniciarCronoClick(Sender: TObject);
begin
end;

procedure TfmIndexStub.btSortearClick(Sender: TObject);
begin
end;

procedure TfmIndexStub.btZerarCronoClick(Sender: TObject);
begin
end;

procedure TfmIndexStub.btplFecharClick(Sender: TObject);
begin
end;

procedure TfmIndexStub.btplPauseClick(Sender: TObject);
begin
end;

procedure TfmIndexStub.btplPlayClick(Sender: TObject);
begin
end;

procedure TfmIndexStub.lit_modItem_textoClick(Sender: TObject);
begin
end;

// ---------------------------------------------------------------------------
// fIniciando
// ---------------------------------------------------------------------------

constructor TfIniciando.CreateNew(AOwner: TComponent);
begin
  inherited CreateNew(AOwner, 0);
  LANG := 'PT';
  paramexec := TValueListEditor.Create(Self);
  paramexec.Parent := Self;
end;

function TfIniciando.Translate(const texto: string): string;
begin
  { Sem recurso de traducao no stub: identidade }
  Result := texto;
end;

procedure TfIniciando.AppCreateForm(InstanceClass: TComponentClass;
  var Reference);
var
  p: TObjPtr;
  inst: TComponent;
begin
  // Form stub nao tem .lfm: CreateNew evita a busca de resource LFM.
  // 'var Reference' e sem tipo (igual ao CreateForm do Delphi): o endereco
  // da variavel do chamador e usado para testar/atribuir via ponteiro.
  p := TObjPtr(@Reference);
  if p^ <> nil then
    Exit;
  inst := TComponent(TCustomFormClass(InstanceClass).CreateNew(Application));
  p^ := inst;
end;

// ---------------------------------------------------------------------------
// TfMusica
// ---------------------------------------------------------------------------

constructor TfMusica.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  lblLetra := NovoL(Self, Self);
  lbLetras := TListBox.Create(Self);
  lbLetras.Parent := Self;
  pnGrid := NovoP(Self, Self);
  pnlAdm := NovoP(Self, Self);
end;

procedure TfMusica.acaoSlide(acao: string; setPosicao: Boolean;
  ac_album: Boolean);
begin
end;

function TfMusica.GetMonitor: Integer;
begin
  Result := Fmonitor;
end;

procedure TfMusica.SetMonitor(AValue: Integer);
begin
  Fmonitor := AValue;
end;

procedure TfMusica.defineFila(arquivos: TStrings; pos: Integer);
begin
end;

procedure TfMusica.refresh;
begin
end;

procedure TfMusica.pauseplay;
begin
end;

procedure TfMusica.btGravaAClick(Sender: TObject);
begin
end;

procedure TfMusica.btGravaRClick(Sender: TObject);
begin
end;

procedure TfMusica.btProxGravaClick(Sender: TObject);
begin
end;

procedure TfMusica.btRefreshClick(Sender: TObject);
begin
end;

// ---------------------------------------------------------------------------
// TfVideoOn
// ---------------------------------------------------------------------------

constructor TfVideoOn.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
end;

constructor TfMusicaOperador.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  lblTempo := NovoL(Self, Self);
  lblSlides := NovoL(Self, Self);
  gSlide := TProgressBar.Create(Self);
  gSlide.Parent := Self;
  gSlideTotal := TProgressBar.Create(Self);
  gSlideTotal.Parent := Self;
  pnlProgress := NovoP(Self, Self);
  pnlErroMsg := NovoP(Self, Self);
  btPausePlay := TSpeedButton.Create(Self);
  btPausePlay.Parent := Self;
end;

constructor TfMusicaRetorno.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  lblTempo := NovoL(Self, Self);
  lblSlides := NovoL(Self, Self);
  gSlide := TProgressBar.Create(Self);
  gSlide.Parent := Self;
  gSlideTotal := TProgressBar.Create(Self);
  gSlideTotal.Parent := Self;
  pnlProgress := NovoP(Self, Self);
  pnlErroMsg := NovoP(Self, Self);
  btPausePlay := TSpeedButton.Create(Self);
  btPausePlay.Parent := Self;
end;

procedure TfVideoOn.reproduz;
begin
end;

procedure TfVideoOn.pausa;
begin
end;

procedure TfVideoOn.buscaSegundos(segundos: Double);
begin
  tempoAtual := segundos;
end;

procedure TfVideoOn.consultaEstado;
begin
end;

function TfVideoOn.tocando: Boolean;
begin
  Result := False;
end;

function TfVideoOn.terminou: Boolean;
begin
  Result := False;
end;

// ---------------------------------------------------------------------------
// Monitores
// ---------------------------------------------------------------------------

constructor TfMonitorSorteio.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  pnlSorteio := NovoP(Self, Self);
  lbSorteio := TCheckListBox.Create(Self);
  lbSorteio.Parent := Self;
  lbSorteado := TCheckListBox.Create(Self);
  lbSorteado.Parent := Self;
  lmdSorteio := NovoL(Self, Self);
  lmdSorteio.Caption := '----';
  imgSorteio := NovoI(Self, Self);
  pnlSorteioE := NovoP(Self, Self);
  pnlSorteioD := NovoP(Self, Self);
  gSorteio := TProgressBar.Create(Self);
  gSorteio.Parent := Self;
end;

constructor TfMonitorRelogio.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  pnlRelogio := NovoP(Self, Self);
  lmdRelogio := NovoL(Self, Self);
  imgRelogio := NovoI(Self, Self);
end;

constructor TfMonitorTextoInterativo.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  RichEdit0 := TMemo.Create(Self);
  RichEdit0.Parent := Self;
end;

constructor TfMonitorPainelDinamico.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  pnlTxtPainelD := NovoP(Self, Self);
  lmdTxtPainelD := NovoL(Self, Self);
  imgTxtPainelD := NovoI(Self, Self);
end;

constructor TfMonitorCronometro.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  pnlCrono := NovoP(Self, Self);
  pnlTempoGravado := NovoP(Self, Self);
  lmdCrono := NovoL(Self, Self);
  lmdCrono.Caption := '00:00:00';
  imgCrono := NovoI(Self, Self);
  gCrono := TProgressBar.Create(Self);
  gCrono.Parent := Self;
  lbCrono := TCheckListBox.Create(Self);
  lbCrono.Parent := Self;
end;

constructor TfMonitorCronometroCulto.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  pnlEscSB := NovoP(Self, Self);
  lmdEscSb := NovoL(Self, Self);
  lmdEscSbR := NovoL(Self, Self);
  imgEscSB := NovoI(Self, Self);
  gEscSbR := TProgressBar.Create(Self);
  gEscSbR.Parent := Self;
end;

constructor TfMonitorBibliaBusca.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  pnlBibliaBusca := NovoP(Self, Self);
  lmdBibliaBuscaTxt := NovoL(Self, Self);
  lmdBibliaBuscaInfo := NovoL(Self, Self);
  imgBibliaBusca := NovoI(Self, Self);
end;

constructor TfMonitorBiblia.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  pnlBiblia := NovoP(Self, Self);
  lmdBibliaTxt := NovoL(Self, Self);
  lmdBibliaInfo := NovoL(Self, Self);
  imgBiblia := NovoI(Self, Self);
end;

constructor TfMonitorMenuMusicas.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  lblTitulo := NovoL(Self, Self);
  lblSubtitulo := NovoL(Self, Self);
  imgCapa := NovoI(Self, Self);
end;

// ---------------------------------------------------------------------------
// Demais forms
// ---------------------------------------------------------------------------

constructor TfListaMusica.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  lblTitulo := NovoL(Self, Self);
  lblSubtitulo := NovoL(Self, Self);
  pnlBotoes := NovoP(Self, Self);
  imgCapa := NovoI(Self, Self);
  DBCtrlGrid := TDBGrid.Create(Self);
  DBCtrlGrid.Parent := Self;
  btExp_MenuMusicas := NovoB(Self, Self);
end;

procedure TfListaMusica.btExp_MenuMusicasClick(Sender: TObject);
begin
end;

constructor TfLiturgia.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  cbItens := TComboBox.Create(Self);
  cbItens.Parent := Self;
  txtItem := TEdit.Create(Self);
  txtItem.Parent := Self;
  edtDiretorio := TEdit.Create(Self);
  edtDiretorio.Parent := Self;
  edtAnotacao := TEdit.Create(Self);
  edtAnotacao.Parent := Self;
end;

procedure TfLiturgia.btAddClick(Sender: TObject);
begin
end;

constructor TfAtualiza.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  arquivos := TStringList.Create;
end;

constructor TfBuscaMusica.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
end;

constructor TfItensAgendados.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
end;

constructor TfLetra.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  txtLocaliz := TEdit.Create(Self);
  txtLocaliz.Parent := Self;
end;

procedure TfLetra.txtLocalizChange(Sender: TObject);
begin
end;

constructor TfNovaVersao.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  lblVAtu := NovoL(Self, Self);
  lblVNova := NovoL(Self, Self);
end;

constructor TfHelp.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
end;

constructor TfFavoritos.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
end;

constructor TfArquivosFalta.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
end;

constructor TfArquivosExcesso.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
end;

constructor TfEditorSlides.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  param := NovoP(Self, Self);
  dbGrid := TDBGrid.Create(Self);
  dbGrid.Parent := Self;
  lbTempos := TListBox.Create(Self);
  lbTempos.Parent := Self;
  btNovo := NovoB(Self, Self);
  btNovoSlide := NovoB(Self, Self);
  btAbrir := NovoB(Self, Self);
  btSalvar := NovoB(Self, Self);
  btExcluiSlide := NovoB(Self, Self);
  btDuplicaSlide := NovoB(Self, Self);
end;

procedure TfEditorSlides.acaoSlide(acao: string);
begin
end;

procedure TfEditorSlides.pauseplay;
begin
end;

procedure TfEditorSlides.carregaSlide;
begin
end;

procedure TfEditorSlides.btNovoClick(Sender: TObject);
begin
end;

procedure TfEditorSlides.btNovoSlideClick(Sender: TObject);
begin
end;

procedure TfEditorSlides.btAbrirClick(Sender: TObject);
begin
end;

procedure TfEditorSlides.btSalvarClick(Sender: TObject);
begin
end;

procedure TfEditorSlides.btExcluiSlideClick(Sender: TObject);
begin
end;

procedure TfEditorSlides.btGravaAClick(Sender: TObject);
begin
end;

procedure TfEditorSlides.btGravaRClick(Sender: TObject);
begin
end;

procedure TfEditorSlides.btProjetaClick(Sender: TObject);
begin
end;

constructor TfPlayer.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  Panel1 := NovoP(Self, Self);
end;

procedure TfPlayer.ajustaProporcao;
begin
end;

constructor TfIdentificaMonitores.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  rotulo := NovoL(Self, Self);
  detalhes := NovoL(Self, Self);
end;

constructor TfCopiaLiturgiaDia.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
end;

constructor TfCopiaLiturgiaDia.CreateDialog(AOwner: TComponent; ADiaOrigem: Integer);
begin
  inherited CreateNew(AOwner, 0);
end;

function TfCopiaLiturgiaDia.GetDiasSelecionados: TDiasArray;
begin
  Result := nil;
end;

function TfCopiaLiturgiaDia.GetSobrescrever: Boolean;
begin
  Result := False;
end;

initialization
  fmIndex := TfmIndexStub.CreateNew(nil);
  fIniciando := TfIniciando.CreateNew(nil);

finalization
  FreeAndNil(fmIndex);
  FreeAndNil(fIniciando);

end.
