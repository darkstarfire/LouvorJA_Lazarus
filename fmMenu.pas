unit fmMenu;

{$mode objfpc}{$H+}
{ Port automatico Delphi/VCL -> Lazarus/LCL (fase A, ver conv_fmMenu.py). }

interface

uses
  {$IFDEF MSWINDOWS} Windows, Messages, MMSystem, ActiveX, ShellApi, WinInet,
  OleCtrls, OleCtnrs, urlmon, RichEdit,{$ELSE} qt6, qtwidgets, qtobjects,{$ENDIF}
  SysUtils, Variants, Classes, Graphics, Controls, Forms, LMessages,
  Dialogs, StdCtrls, Buttons, DB, ComCtrls, ImgList, Grids,
  DBGrids, dbcardgrid, IniFiles, Menus, ExtCtrls, IdBaseComponent, IdIPWatch,
  IdAntiFreeze, BufDataset, IdHTTP, ValEdit, MaskEdit, DateUtils,
  Spin, editbtn, groupededit, sqldb, calendar,
  DBCtrls, CheckLst, ClipBrd, Zipper, IdStack, Types, Generics.Collections,
  Generics.Defaults, LCLIntf, base64, BASS, uMediaPlayer, uGradeVideos,
  uLiturgia, uLiturgiaTroca, uLiturgiaLlja, uProgressoLongo, uBaixaCatalogo, uAreaUtil, uGradeDelphi, uPainelFormatar{$IFNDEF MSWINDOWS}, uRede{$ENDIF},
  uControlesDelphi; { por ultimo: classes de mesmo nome das da LCL }
  (*"MidasLib" NECESSÁRIA PARA EVITAR ERRO DE ACCESS VIOLATION NO DM.cds*)

type
  TMonitorInfo = record
    Left: Integer;
    Top: Integer;
    Width: Integer;
    Height: Integer;
  end;
  { Port FPC: sem TArray<T> generica no FPC 3.2 em objfpc }
  TMonitorInfoArray = array of TMonitorInfo;
  TParamItem = record
    Grupo: string;
    Param: string;
    Valor: string;
  end;
  { Port: no LCL o botao do TFileNameEdit chama o OnButtonClick e DEPOIS abre o
    seletor de arquivo proprio do componente (TFileNameEdit.ButtonClick ->
    RunDialog). Os campos de arquivo do LouvorJA ja abrem o seletor deles no
    OnButtonClick (inputOpenDialog / inputOpenPictureDialog), entao o usuario
    via dois seletores seguidos. Esta classe (mesmo nome, resolvida pelo .lfm)
    so abre o seletor do LCL quando o campo nao tem OnButtonClick, como o
    TbsSkinFileEdit do Delphi. }
  TFileNameEdit = class(editbtn.TFileNameEdit)
  private
    FBotaoDentro: Boolean;
  protected
    procedure RunDialog; override;
    procedure Paint; override;
  public
    { Botao dentro da caixa, como o TbsSkinFileEdit do Delphi: o campo perde
      a moldura propria e este controle (que contem campo e botao) pinta o
      fundo e o contorno em volta dos dois, com um filete antes do botao.
      Por ora so no campo "Imagem" das Opcoes. }
    procedure BotaoDentroDaCaixa;
  end;
  { Botoes da barra de titulo (download, minimizar, maximizar/restaurar,
    fechar). Como TSpeedButton plano, o estilo do Qt pintava o realce do mouse
    quase branco sobre a barra azul. Aqui o botao pinta o proprio fundo: a cor
    da barra, clareada com o mouse em cima (ou CorRealce, ex. vermelho no
    fechar, como no Windows/Delphi), e o glyph branco centralizado. }
  TBotaoJanela = class(TSpeedButton)
  private
    FCorRealce: TColor;
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    { clNone = realce claro sobre a cor da barra }
    property CorRealce: TColor read FCorRealce write FCorRealce;
  end;
  { Cores originais de um controle da pagina (antes do tema escuro) }
  TCoresOrig = record
    Cor: TColor;
    CorFonte: TColor;
  end;
  { Cartao de album (Coletaneas): como o TbsSkinButtonEx do Delphi -
    titulo em negrito no topo, capa centralizada e subtitulo (ano) embaixo. }
  TCardAlbum = class(TGraphicControl)
  private
    FTitulo: string;
    FSubtitulo: string;
    FCapa: TPicture;
    FArquivoCapa: string;
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function CarregaCapa(const arquivo: string): Boolean;
    property ArquivoCapa: string read FArquivoCapa;
    property Titulo: string read FTitulo write FTitulo;
    property Subtitulo: string read FSubtitulo write FSubtitulo;
  end;
  type
  { Port: replica minima do TbsSkinColorButton (bsColorCtrls). }
  TfmColorButton = class(TSpeedButton)
  private
    FColorValue: TColor;
    FOnChangeColor: TNotifyEvent;
    FBarraDeCor: Boolean;
    procedure SetColorValue(AValue: TColor);
    procedure PintaBarra;
  protected
    procedure Paint; override;
  public
    procedure Click; override;
  published
    property ColorValue: TColor read FColorValue write SetColorValue;
    property OnChangeColor: TNotifyEvent read FOnChangeColor write FOnChangeColor;
    { paineis Formatar: so a barra com a cor e a seta, sem moldura de botao }
    property BarraDeCor: Boolean read FBarraDeCor write FBarraDeCor default False;
  end;

  { Painel do ribbon com duas linhas de controles (ver OrganizaLinhas) }
  TLinhasPainel = record
    Painel: TWinControl;
    Linha1, Linha2: array of TControl;
  end;

{$IFNDEF MSWINDOWS}
type
  { Aresta de redimensionamento da janela frameless (Qt6).
    TCustomControl nao publica OnMouseDown (protegido em TControl), entao esta
    subclasse o publica para o handler de resize. }
  TArestaResize = class(TCustomControl)
  published
    property OnMouseDown;
  end;
{$ENDIF}

TfmIndex = class(TForm)
    IdAntiFreeze1: TIdAntiFreeze;
    bsRibbon1: TPageControl;
    bsColetaneas: TTabSheet;
    bsBiblia: TTabSheet;
    bsHinario: TTabSheet;
    pnlImagemCapa: TPanel;
    imgImagemCapa: TImage;
    PageControl1: TPageControl;
    TabSheet14: TTabSheet;
    tsJA: TTabSheet;
    sbColJA: TScrollBox;
    tsDiversas: TTabSheet;
    sbColDIV: TScrollBox;
    tsPersonalizadas: TTabSheet;
    tsHinario: TTabSheet;
    DBGrid1: TDBGrid;
    tsBuscaMusica: TTabSheet;
    tsBiblia: TTabSheet;
    tsBuscaBiblica: TTabSheet;
    tsCronoCulto: TTabSheet;
    tsSorteio: TTabSheet;
    pnlSorteio: TPanel;
    lmdSorteio: TLabel;
    gSorteio: TProgressBar;
    opNumSorteado: TEdit;
    opNumIndice: TEdit;
    tsCronometro: TTabSheet;
    pnlCrono: TPanel;
    lmdCrono: TLabel;
    gCrono: TProgressBar;
    bsButtonModel: TButton;
    bsPopupMenuRibon: TPopupMenu;
    mnFechaAba: TMenuItem;
    mnFechaTodasAbas: TMenuItem;
    N1: TMenuItem;
    bsSkinScrollBar1: TScrollBar;
    bsSkinScrollBar2: TScrollBar;
    bsSkinScrollBar7: TScrollBar;
    bsRibbonGroup5: TGroupBox;
    bsBuscaMusica: TTabSheet;
    bsSkinPanel1: TPanel;
    bsSkinStdLabel2: TLabel;
    bsRibbonGroup7: TGroupBox;
    btAbreColJA: TSpeedButton;
    bsRibbonGroup8: TGroupBox;
    bsSkinSpeedButton14: TSpeedButton;
    bsSkinDBText1: TDBText;
    bsRibbonGroup11: TGroupBox;
    ckgFiltros: TCheckGroup;
    bsRibbonGroup2: TGroupBox;
    bsSkinSpeedButton10: TSpeedButton;
    bsSkinSpeedButton9: TSpeedButton;
    bsConfBiblia: TTabSheet;
    bsRibbonGroup3: TGroupBox;
    btLimpar: TSpeedButton;
    bsRibbonGroup10: TGroupBox;
    btExp_Biblia: TSpeedButton;
    bsRibbonGroup14: TGroupBox;
    sButton7: TSpeedButton;
    bsUtilitarios: TTabSheet;
    bsConfBuscaBiblica: TTabSheet;
    bsRibbonGroup15: TGroupBox;
    btLimparBBusca: TSpeedButton;
    bsRibbonGroup17: TGroupBox;
    bsSkinSpeedButton19: TSpeedButton;
    bsRibbonGroup18: TGroupBox;
    btExp_BibliaBusca: TSpeedButton;
    bsRibbonGroup19: TGroupBox;
    ckLivros: TCheckListBox;
    bsRibbonGroup20: TGroupBox;
    bsSkinSpeedButton20: TSpeedButton;
    bsColetPerso: TTabSheet;
    ppColetaneasPerso: TPopupMenu;
    Modificar1: TMenuItem;
    Excluir1: TMenuItem;
    bsRibbonGroup22: TGroupBox;
    btAddColPerso: TSpeedButton;
    btAltColPerso: TSpeedButton;
    bsSkinSpeedButton24: TSpeedButton;
    txtUrlInfoColetV: TEdit;
    pnlreHino: TPanel;
    bsSkinScrollBar11: TScrollBar;
    reHino: TMemo;
    bsRibbonGroup23: TGroupBox;
    bsSkinSpeedButton25: TSpeedButton;
    bsSkinSpeedButton26: TSpeedButton;
    bsRibbonGroup24: TGroupBox;
    bsSkinSpeedButton30: TSpeedButton;
    GridPanel2: TPanel;
    txtHino: TEdit;
    bsSkinStdLabel3: TLabel;
    bsLiturgia: TTabSheet;
    bsRibbonGroup25: TGroupBox;
    bsRibbonGroup27: TGroupBox;
    cbMarcarConc: TCheckBox;
    pnLivros: TfmPainelFormatar;
    GridPanel15: TPanel;
    Button5: TButton;
    Button6: TButton;
    Button9: TButton;
    GridPanel14: TPanel;
    Button7: TButton;
    Button8: TButton;
    GridPanel13: TPanel;
    ckLivros2: TCheckListBox;
    pnlAltColPerso: TPanel;
    pnlAddColPerso: TPanel;
    GridPanel18: TPanel;
    bsSkinStdLabel24: TLabel;
    txtAbrirColet: TFileNameEdit;
    bsSkinStdLabel25: TLabel;
    bsSkinStdLabel26: TLabel;
    txtCapaColet: TFileNameEdit;
    txtImgInfoColet: TEdit;
    txtColetanea: TEdit;
    txtUrlInfoColet: TEdit;
    GridPanel19: TPanel;
    btAddColetPerso: TButton;
    GridPanel22: TPanel;
    bsSkinStdLabel28: TLabel;
    txtAbrirColet2: TFileNameEdit;
    bsSkinStdLabel29: TLabel;
    bsSkinStdLabel30: TLabel;
    txtCapaColet2: TFileNameEdit;
    txtImgInfoColet2: TEdit;
    txtColetanea2: TEdit;
    txtUrlInfoColet2: TEdit;
    bsSkinStdLabel31: TLabel;
    cbColetaneasPerso: TDBLookupComboBox;
    GridPanel17: TPanel;
    bsSkinButton1: TButton;
    bsCronoCulto: TTabSheet;
    bsRibbonGroup28: TGroupBox;
    btLigar: TSpeedButton;
    bsRibbonGroup30: TGroupBox;
    bsSkinSpeedButton33: TSpeedButton;
    bsRibbonGroup31: TGroupBox;
    btExp_EscolaSabatina: TSpeedButton;
    rbgAudioES: TGroupBox;
    cgEscSBAudio: TCheckGroup;
    GridPanel21: TPanel;
    cbMusica: TComboBox;
    btOuvir: TSpeedButton;
    bsRibbonGroup33: TGroupBox;
    bsRibbonGroup34: TGroupBox;
    bsSkinSpeedButton31: TSpeedButton;
    bsSkinSpeedButton27: TSpeedButton;
    bsSorteio: TTabSheet;
    bsRibbonGroup35: TGroupBox;
    btLimpaSorteio: TSpeedButton;
    GridPanel25: TPanel;
    btLimpaSorteioReinicia: TSpeedButton;
    btLimpaSorteioLimpa: TSpeedButton;
    bsRibbonGroup36: TGroupBox;
    btAddSorteio: TSpeedButton;
    pnlSorteioE: TPanel;
    lbSorteio: TCheckListBox;
    pnlSorteioD: TPanel;
    lbSorteado: TCheckListBox;
    GridPanel26: TPanel;
    bsSkinStdLabel41: TLabel;
    bsSkinStdLabel42: TLabel;
    opSort_Ini: TEdit;
    opSort_Fin: TEdit;
    bsRibbonGroup37: TGroupBox;
    btExp_Sorteio: TSpeedButton;
    bsRibbonGroup38: TGroupBox;
    btSortear: TSpeedButton;
    bsRibbonGroup39: TGroupBox;
    GridPanel29: TPanel;
    lblNumSortDisp: TLabel;
    lblNumSortSort: TLabel;
    ckSorteioExp: TCheckGroup;
    bsRibbonGroup41: TGroupBox;
    bsSkinSpeedButton32: TSpeedButton;
    btFormatBiblia: TSpeedButton;
    pnlFormatBibliaB: TfmPainelFormatar;
    bsSkinScrollPanel2: TScrollBox;
    bsSkinPanel5: TPanel;
    btFormatBibliaB: TSpeedButton;
    btFormatEscSB: TSpeedButton;
    pnlFormatEscSB: TfmPainelFormatar;
    bsSkinScrollPanel3: TScrollBox;
    bsSkinPanel6: TPanel;
    gEscSbR: TProgressBar;
    pnlEscSB: TPanel;
    pnlFormatSorteio: TfmPainelFormatar;
    bsSkinScrollPanel4: TScrollBox;
    bsSkinGroupBox8: TfmGrupoFormatar;
    bsSkinGroupBox9: TfmGrupoFormatar;
    btFormatSorteio: TSpeedButton;
    bsRibbonGroup13: TGroupBox;
    bsSkinSpeedButton29: TSpeedButton;
    bsRibbonGroup29: TGroupBox;
    GridPanel47: TPanel;
    bsSkinButton3: TBitBtn;
    bsSkinButton4: TBitBtn;
    bsSkinButton5: TButton;
    bsSkinButton6: TBitBtn;
    GridPanel48: TPanel;
    bsSkinButton9: TButton;
    GridPanel51: TPanel;
    bsSkinStdLabel48: TLabel;
    opSort_Nm: TEdit;
    btAddSorteioNM: TSpeedButton;
    btImpSorteioNM: TSpeedButton;
    bsCronometro: TTabSheet;
    pnlFormatCrono: TfmPainelFormatar;
    bsSkinScrollPanel6: TScrollBox;
    pnlTempoGravado: TPanel;
    GridPanel56: TPanel;
    bsSkinButton13: TButton;
    lbCrono: TCheckListBox;
    bsRibbonGroup46: TGroupBox;
    btExp_Cronometro: TSpeedButton;
    cbCronoEl: TCheckGroup;
    bsRibbonGroup45: TGroupBox;
    bsSkinSpeedButton35: TSpeedButton;
    btFormatCrono: TSpeedButton;
    bsRibbonGroup47: TGroupBox;
    btIniciarCrono: TSpeedButton;
    btZerarCrono: TSpeedButton;
    bsRibbonGroup48: TGroupBox;
    rbDirecao: TRadioGroup;
    GridPanel57: TPanel;
    txtDecr: TMaskEdit;
    btAnotTempo: TSpeedButton;
    tsPainelD: TTabSheet;
    pnlFormatPainelD: TfmPainelFormatar;
    bsSkinScrollPanel7: TScrollBox;
    pnlTxtPainelD: TPanel;
    lmdTxtPainelD: TLabel;
    bsPainelD: TTabSheet;
    bsRibbonGroup49: TGroupBox;
    bsSkinSpeedButton36: TSpeedButton;
    btFormatPainelD: TSpeedButton;
    bsRibbonGroup50: TGroupBox;
    btExp_PainelD: TSpeedButton;
    bsRibbonGroup51: TGroupBox;
    btExibeTxtPainelD: TSpeedButton;
    bsSkinPanel7: TPanel;
    mmPainelD: TMemo;
    tsTextoInterativo: TTabSheet;
    RichEdit0: TMemo;
    bsTextoInterativo: TTabSheet;
    bsRibbonGroup52: TGroupBox;
    btExp_TextoInterativo: TSpeedButton;
    bsRibbonGroup53: TGroupBox;
    GridPanel62: TPanel;
    fcTxtI0: TComboBox;
    btfsBold0: TSpeedButton;
    btfsItalic0: TSpeedButton;
    btfsUnderline0: TSpeedButton;
    btfsStrikeOut0: TSpeedButton;
    cbFontSizeModel: TComboBox;
    GridPanel63: TPanel;
    seTxtITamanho0: TComboBox;
    cbColorTxtI0: TfmColorButton;
    cbColorFTxtI0: TfmColorButton;
    bsRibbonGroup54: TGroupBox;
    GridPanel64: TPanel;
    bsSkinSpeedButton39: TSpeedButton;
    bsSkinSpeedButton41: TSpeedButton;
    bsSkinSpeedButton42: TSpeedButton;
    bsRibbonGroup55: TGroupBox;
    bsSkinSpeedButton38: TSpeedButton;
    bsSkinSpeedButton43: TSpeedButton;
    bsSkinScrollBar12: TScrollBar;
    bsSkinScrollBar13: TScrollBar;
    cbColorRTxtI0: TfmColorButton;
    bsSkinSpeedButton44: TSpeedButton;
    bsRibbonGroup56: TGroupBox;
    bsSkinSpeedButton45: TSpeedButton;
    GridPanel65: TPanel;
    bttaLeftJustify0: TSpeedButton;
    bttaRightJustify0: TSpeedButton;
    bttaCenter0: TSpeedButton;
    bsAppMenu1: TPageControl;
    bsSkinTabSheet3: TTabSheet;
    ampAbout: TTabSheet;
    ampOpcoes: TTabSheet;
    bsSkinPanel8: TPanel;
    bsSkinPanel9: TPanel;
    Image19: TImage;
    bsSkinStdLabel75: TLabel;
    bsSkinPanel28: TPanel;
    bsSkinPanel29: TPanel;
    bsSkinStdLabel77: TLabel;
    ScrollBox2: TScrollBox;
    { Opcoes: as divisorias (TbsRibbonDivider) do Delphi }
    bsRibbonDivider51, bsRibbonDivider54, bsRibbonDivider67, bsRibbonDivider68, bsRibbonDivider69, bsRibbonDivider71, bsRibbonDivider8, bsRibbonDivider73, bsRibbonDivider48, bsRibbonDivider31, bsRibbonDivider74, bsRibbonDivider10, bsRibbonDivider66, bsRibbonDivider82, bsRibbonDivider61, bsRibbonDivider50: TPaintBox;
    bsSkinPanel46: TPanel;
    ckMonitorJanela: TCheckBox;
    ampDesenvolvedor: TTabSheet;
    bsSkinPanel34: TPanel;
    bsSkinStdLabel82: TLabel;
    ScrollBox4: TPanel;
    PageControl5: TPageControl;
    sTabSheet9: TTabSheet;
    loadCol: TValueListEditor;
    sTabSheet10: TTabSheet;
    param: TValueListEditor;
    sTabSheet11: TTabSheet;
    paramAtualiz: TValueListEditor;
    sTabSheet16: TTabSheet;
    sTabSheet13: TTabSheet;
    mmConfigJA: TMemo;
    sPanel22: TPanel;
    sTabSheet12: TTabSheet;
    sTabSheet14: TTabSheet;
    sTabSheet15: TTabSheet;
    lvMonitores: TListView;
    sTabSheet17: TTabSheet;
    sTabSheet18: TTabSheet;
    Splitter1: TSplitter;
    slbTabelas: TListBox;
    bsSkinTabSheet1: TTabSheet;
    bsSkinTabSheet2: TTabSheet;
    bsSkinPanel36: TPanel;
    lblVersao: TLabel;
    bsSkinStdLabel85: TLabel;
    gpSobre: TPanel;
    ScrollBox1: TScrollBox;
    bsSkinPanel37: TPanel;
    bsSkinStdLabel86: TLabel;
    bsSkinPanel38: TPanel;
    Image29: TImage;
    bsSkinLinkLabel10: TLabel;
    bsSkinPanel39: TPanel;
    bsSkinLinkLabel11: TLabel;
    Image30: TImage;
    bsSkinPanel40: TPanel;
    bsSkinStdLabel89: TLabel;
    bsSkinPanel41: TPanel;
    bsSkinLinkLabel12: TLabel;
    Image31: TImage;
    bsSkinPanel42: TPanel;
    bsSkinLinkLabel13: TLabel;
    Image32: TImage;
    bsSkinPanel43: TPanel;
    bsSkinStdLabel92: TLabel;
    ScrollBox5: TScrollBox;
    bsSkinPanel22: TPanel;
    bsSkinStdLabel69: TLabel;
    bsSkinPanel23: TPanel;
    bsSkinStdLabel70: TLabel;
    bsSkinPanel24: TPanel;
    bsSkinLinkLabel7: TLabel;
    Image25: TImage;
    bsSkinPanel25: TPanel;
    bsSkinLinkLabel8: TLabel;
    Image20: TImage;
    bsSkinPanel10: TPanel;
    bsSkinLinkLabel1: TLabel;
    Image21: TImage;
    bsErroHino: TGroupBox;
    bsSkinSpeedButton23: TSpeedButton;
    bsErroMusica: TGroupBox;
    bsSkinSpeedButton37: TSpeedButton;
    sButton10: TButton;
    bsSkinButton14: TButton;
    mmParam: TMemo;
    DBGrid3: TDBGrid;
    bsSkinScrollBar16: TScrollBar;
    bsSkinScrollBar17: TScrollBar;
    paramtemp: TMemo;
    bsSkinPanel11: TPanel;
    bsSkinScrollBar20: TScrollBar;
    bsSkinScrollBar21: TScrollBar;
    bsSkinDBGrid2: TDBGrid;
    bsSkinPanel12: TPanel;
    bsSkinButton15: TButton;
    bsSkinTabSheet4: TTabSheet;
    mmLog: TMemo;
    bsSkinScrollBar22: TScrollBar;
    ppExcluirPersonalizadas: TPopupMenu;
    Excluir2: TMenuItem;
    ExcluirTodas1: TMenuItem;
    bsSkinSpeedButton46: TSpeedButton;
    bsRibbonGroup26: TGroupBox;
    cbBibliaHistorico: TCheckBox;
    bsSkinTabSheet5: TTabSheet;
    bsSkinSpeedButton50: TSpeedButton;
    tsRelogio: TTabSheet;
    pnlFormatRelogio: TfmPainelFormatar;
    bsSkinScrollPanel8: TScrollBox;
    pnlRelogio: TPanel;
    lmdRelogio: TLabel;
    bsRelogio: TTabSheet;
    bsRibbonGroup57: TGroupBox;
    bsSkinSpeedButton51: TSpeedButton;
    btFormatRelogio: TSpeedButton;
    bsRibbonGroup58: TGroupBox;
    btExp_Relogio: TSpeedButton;
    pnlImagemCapaModel: TPanel;
    imgImagemCapaModel: TImage;
    bsSkinPanel18: TPanel;
    bsSkinStdLabel59: TLabel;
    corCapaPrograma: TfmColorButton;
    bsSkinPanel19: TPanel;
    bsSkinStdLabel63: TLabel;
    imgCapaPrograma: TFileNameEdit;
    bsSkinPanel21: TPanel;
    bsSkinStdLabel60: TLabel;
    cbAlinhamentoCapaPrograma: TComboBox;
    btRestaurarCapaPrograma: TButton;
    txtImgCapaProgramaInfo: TEdit;
    bsRibbonGroup59: TGroupBox;
    GridPanel75: TPanel;
    bsSkinSpeedButton53: TSpeedButton;
    bsSkinSpeedButton54: TSpeedButton;
    bsSkinSpeedButton55: TSpeedButton;
    btCopiaLitSel: TSpeedButton;
    btApagaLitSel: TSpeedButton;
    imgCrono: TImage;
    imgEscSB: TImage;
    lmdEscSb: TLabel;
    lmdEscSbR: TLabel;
    imgSorteio: TImage;
    imgTxtPainelD: TImage;
    imgRelogio: TImage;
    bsColetaneasOnline: TTabSheet;
    bsRibbonGroup60: TGroupBox;
    bsSkinSpeedButton58: TSpeedButton;
    tsColetaneasOnline: TTabSheet;
    bsSkinExPanel6: TPanel;
    bsSkinButton25: TButton;
    bgOnlCanais: TListBox;
    imgYoutubeCapa: TImage;
    pnlOnlPlaylists: TPanel;
    bsSkinButton24: TButton;
    bgOnlPlaylists: TListBox;
    pnlOnlVideos: TPanel;
    GridPanel81: TPanel;
    bsSkinButton26: TButton;
    lbbgOnlCanais: TListBox;
    lbbgOnlPlaylists: TListBox;
    lbbgOnlVideos: TListBox;
    gaOnlVideos: TProgressBar;
    bgOnlVideos: TListBox;
    bsSkinPanel13: TPanel;
    bsSkinStdLabel96: TLabel;
    sbVideoOnAreaExtendida: TComboBox;
    bsSkinPanel48: TPanel;
    ckVideoOnJanela: TCheckBox;
    bsConfigColetaneasOnline: TTabSheet;
    bsRibbonGroup61: TGroupBox;
    bsSkinSpeedButton60: TSpeedButton;
    bsRibbonGroup62: TGroupBox;
    bsSkinSpeedButton62: TSpeedButton;
    btUrlVideoOn: TSpeedButton;
    GridPanel82: TPanel;
    bsSkinStdLabel97: TLabel;
    txtUrlVideoOn: TEdit;
    Image37: TImage;
    bsSkinPanel49: TPanel;
    bsSkinStdLabel98: TLabel;
    sbVideoOnAbreLiturgia: TComboBox;
    bsRibbonGroup63: TGroupBox;
    bsRibbonGroup64: TGroupBox;
    bsSkinSpeedButton59: TSpeedButton;
    bsSkinSpeedButton61: TSpeedButton;
    bsRibbonGroup65: TGroupBox;
    btColetaneasOnlinePerso: TSpeedButton;
    bsRibbonGroup66: TGroupBox;
    btUrlVideoOn2: TSpeedButton;
    bsSkinSpeedButton66: TSpeedButton;
    GridPanel83: TPanel;
    bsSkinStdLabel99: TLabel;
    txtUrlVideoOn2: TEdit;
    Image23: TImage;
    tsColetaneasOnlinePerso: TTabSheet;
    bsConfigColetaneasOnlinePerso: TTabSheet;
    DBGrid4: TDBGrid;
    bsSkinScrollBar24: TScrollBar;
    stVideosOnPerso: TStatusBar;
    bsRibbonGroup67: TGroupBox;
    btAddVideoOn3: TSpeedButton;
    GridPanel84: TPanel;
    bsSkinStdLabel100: TLabel;
    txtUrlVideoOn3: TEdit;
    txtNomeVideoOn3: TEdit;
    bsSkinStdLabel101: TLabel;
    bsSkinSpeedButton68: TSpeedButton;
    bsSkinTabSheet6: TTabSheet;
    bsSkinDBGrid3: TDBGrid;
    bsSkinScrollBar25: TScrollBar;
    ppVideosOnPerso: TPopupMenu;
    Excluir3: TMenuItem;
    N3: TMenuItem;
    Executar1: TMenuItem;
    CopiarLink1: TMenuItem;
    AbrirnoNavegador1: TMenuItem;
    pnlfmBarraTituloForm: TPanel;
    pnlQuickBtns: TPanel;
    btwsformBotoes: TToolBar;
    btwsMinimize: TBotaoJanela;
    btwsMaximized: TBotaoJanela;
    btwsClose: TBotaoJanela;
    pnlfmTituloRib: TPanel;
    pnlTitForm: TPanel;
    btwsspDownload: TBevel;
    btwsDownload: TBotaoJanela;
    lblfmTituloRib: TLabel;
    btAppMenu: TSpeedButton;
    pnlAppMenu: TPanel;
    pnlAppMenuColuna: TPanel;
    btAppMenuVoltar: TSpeedButton;
    bsFavoritos: TTabSheet;
    bsRibbonGroup68: TGroupBox;
    ogFavoritos: TListBox;
    bsRibbonGroup69: TGroupBox;
    btAddFav: TSpeedButton;
    bsSkinTabSheet7: TTabSheet;
    bsSkinDBGrid4: TDBGrid;
    bsPopupMenuFavoritos: TPopupMenu;
    MenuItem1: TMenuItem;
    miAddFav: TMenuItem;
    miDelFav: TMenuItem;
    GridPanel85: TPanel;
    btDelFav: TSpeedButton;
    btOrdFav: TSpeedButton;
    AlterarOrdem1: TMenuItem;
    pnlfmSubTituloRib: TPanel;
    pnlModDes: TPanel;
    bsSkinPanel15: TPanel;
    bsSkinLinkLabel2: TLabel;
    bsPngImageView1: TImage;
    bsSkinSpeedButton63: TSpeedButton;
    bsSkinSpeedButton64: TSpeedButton;
    bsSkinPanel16: TPanel;
    bsSkinScrollBar9: TScrollBar;
    sbColPERSO: TScrollBox;
    GridPanel86: TPanel;
    txtBuscaColetPeso: TEdit;
    bsSkinStdLabel57: TLabel;
    stColetPerso: TStatusBar;
    bsSkinScrollBar14: TScrollBar;
    bsSkinScrollBar15: TScrollBar;
    bsSkinPanel14: TPanel;
    bsSkinStdLabel71: TLabel;
    bsSkinPanel17: TPanel;
    bsSkinLinkLabel3: TLabel;
    bsPngImageView2: TImage;
    bsSkinPanel50: TPanel;
    bsSkinLinkLabel4: TLabel;
    bsPngImageView3: TImage;
    bsSkinPanel20: TPanel;
    bsSkinPanel52: TPanel;
    bsSkinStdLabel72: TLabel;
    sbMusicaAreaExtendida: TComboBox;
    bsSkinPanel53: TPanel;
    ckMusicaJanela: TCheckBox;
    bsRibbonGroup21: TGroupBox;
    btAbreHinos: TSpeedButton;
    bsSkinSpeedButton4: TSpeedButton;
    bsSkinPanel54: TPanel;
    ckMusicaOperador: TCheckBox;
    btAddItemLiturgia: TSpeedButton;
    ampImpExp: TTabSheet;
    bsSkinPanel31: TPanel;
    bsSkinPanel32: TPanel;
    bsSkinStdLabel1: TLabel;
    ScrollBox3: TScrollBox;
    bsSkinPanel62: TPanel;
    bsSkinButton17: TButton;
    bsSkinButton18: TButton;
    bsSkinPanel56: TPanel;
    bsSkinButton16: TButton;
    bsSkinButton19: TButton;
    bsSkinPanel57: TPanel;
    bsSkinButton28: TButton;
    bsSkinButton29: TButton;
    bsSkinPanel58: TPanel;
    bsSkinButton30: TButton;
    bsSkinButton31: TButton;
    bsSkinPanel60: TPanel;
    bsSkinButton32: TButton;
    bsSkinButton33: TButton;
    ampDoe: TTabSheet;
    bsSkinPanel33: TPanel;
    bsSkinStdLabel6: TLabel;
    ScrollBox6: TScrollBox;
    bsSkinPanel61: TPanel;
    bsSkinStdLabel83: TLabel;
    tsDoxologia: TTabSheet;
    bsSkinExPanel1: TPanel;
    bgDoxologiaCate: TListBox;
    lbbgDoxologiaCate: TListBox;
    pnlDoxologiaMusicas: TPanel;
    dbctrlDoxologiaMusicas: TDBCardGrid;
    Panel6: TPanel;
    bsSkinDBText4: TDBText;
    bsSkinPanel64: TPanel;
    imgDoxologiaCate: TImage;
    lblDoxologiaCate: TLabel;
    btErro: TButton;
    tsLiturgia: TTabSheet;
    sbLiturgia: TScrollBox;
    bsSkinScrollBar3: TScrollBar;
    GridPanel23: TPanel;
    lcal_2: TSpeedButton;
    lcal_3: TSpeedButton;
    lcal_4: TSpeedButton;
    lcal_5: TSpeedButton;
    lcal_6: TSpeedButton;
    lcal_7: TSpeedButton;
    lcal_8: TSpeedButton;
    divLitAvulsa: TBevel;
    grpLitArquivo: TGroupBox;
    btImportaLiturgia: TSpeedButton;
    btExportaLiturgia: TSpeedButton;
    lcal_1: TSpeedButton;
    lit_modItem: TPanel;
    lit_modItem_icomus6: TImage;
    lit_modItem_icomus4: TImage;
    lit_modItem_icomus3: TImage;
    lit_modItem_icomus1: TImage;
    lit_modItem_btedit: TImage;
    lit_modItem_btmove: TPanel;
    lit_modItem_bticon: TPanel;
    lit_modItem_bticon_img: TImage;
    lit_modItem_checkb: TCheckBox;
    lit_modItem_texto: TPanel;
    lit_modItem_subtitulo: TLabel;
    lit_modItem_titulo: TLabel;
    lit_modItem_btmove_img: TImage;
    mmLiturgia: TMemo;
    bsSkinPanel3: TPanel;
    bsSkinButton34: TButton;
    bsSkinButton35: TButton;
    bsSkinPanel65: TPanel;
    ckMusicaTituloSlide: TCheckBox;
    ckMusicaNumeroHino: TCheckBox;
    bsSkinPanelNumHino: TPanel;
    ampSincroniza: TTabSheet;
    bsSkinPanel66: TPanel;
    bsSkinPanel67: TPanel;
    bsSkinStdLabel33: TLabel;
    ScrollBox7: TScrollBox;
    tabLetras: TTabControl;
    DBGrid2: TDBGrid;
    bsSkinScrollBar8: TScrollBar;
    pnlreBusca: TPanel;
    bsSkinScrollBar10: TScrollBar;
    reBusca: TMemo;
    GridPanel3: TPanel;
    txtBusca: TEdit;
    bsSkinStdLabel5: TLabel;
    txtIDMusica: TDBText;
    bsFormatSlPerso: TPanel;
    ckSlideTxtFormatPerso: TCheckBox;
    GridPanel1: TPanel;
    bsSkinStdLabel103: TLabel;
    seSorteioTempo: TFloatSpinEdit;
    bsRibbonGroup1: TGroupBox;
    btExportarHino: TSpeedButton;
    bsExportarMusica: TPopupMenu;
    miOpcExportar1: TMenuItem;
    miOpcExportar3: TMenuItem;
    bsRibbonGroup4: TGroupBox;
    btExportarMusica: TSpeedButton;
    bsFormatSlidePerso: TPanel;
    bsSkinSpeedButton1: TSpeedButton;
    rbHinoTipo: TRadioGroup;
    lit_modItem_icomus2: TImage;
    bsRibbonGroup71: TGroupBox;
    GridPanel27: TPanel;
    bsSkinStdLabel107: TLabel;
    cbFormatoHora: TComboBox;
    tsMusicasInfantis: TTabSheet;
    dbctrlMusicasInfantis: TDBCardGrid;
    Panel1: TPanel;
    bsSkinDBText3: TDBText;
    bsPngImageView6: TImage;
    bsPngImageView7: TImage;
    bsPngImageView8: TImage;
    bsPngImageView9: TImage;
    bsPngImageView10: TImage;
    bsSkinStdLabel108: TLabel;
    fcSorteioFonte: TComboBox;
    GridPanel28: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    bsSkinStdLabel18: TLabel;
    bsSkinStdLabel109: TLabel;
    csSorteioCor: TfmColorButton;
    seSorteioTamanho: TSpinEdit;
    bsSkinStdLabel19: TLabel;
    tsSorteioImagem: TFileNameEdit;
    tsSorteioImagemInfo: TEdit;
    GridPanel38: TPanel;
    Panel4: TPanel;
    bsSkinStdLabel37: TLabel;
    Panel5: TPanel;
    bsSkinStdLabel110: TLabel;
    csSorteioCorFundo: TfmColorButton;
    cbSorteioPosicaoFundo: TComboBox;
    bsSkinGroupBox10: TfmGrupoFormatar;
    bsSkinStdLabel13: TLabel;
    tsEscSBImagem: TFileNameEdit;
    tsEscSBImagemInfo: TEdit;
    GridPanel16: TPanel;
    Panel11: TPanel;
    bsSkinStdLabel39: TLabel;
    cbEscsbPosicaoFundo: TComboBox;
    Panel12: TPanel;
    bsSkinStdLabel43: TLabel;
    csEscsbCorFundo: TfmColorButton;
    bsSkinGroupBox18: TfmGrupoFormatar;
    bsSkinStdLabel64: TLabel;
    tsCronoImagem: TFileNameEdit;
    tsCronoImagemInfo: TEdit;
    GridPanel30: TPanel;
    Panel13: TPanel;
    bsSkinStdLabel65: TLabel;
    cbCronoPosicaoFundo: TComboBox;
    Panel14: TPanel;
    bsSkinStdLabel111: TLabel;
    csCronoCorFundo: TfmColorButton;
    bsSkinGroupBox19: TfmGrupoFormatar;
    bsSkinStdLabel112: TLabel;
    tsTxtPainelDImagem: TFileNameEdit;
    tsTxtPainelDImagemInfo: TEdit;
    GridPanel40: TPanel;
    Panel16: TPanel;
    bsSkinStdLabel113: TLabel;
    cbTxtPainelDPosicaoFundo: TComboBox;
    Panel17: TPanel;
    bsSkinStdLabel114: TLabel;
    csPainelDCorFundo: TfmColorButton;
    bsSkinGroupBox20: TfmGrupoFormatar;
    bsSkinStdLabel115: TLabel;
    tsRelogioImagem: TFileNameEdit;
    tsRelogioImagemInfo: TEdit;
    GridPanel41: TPanel;
    Panel18: TPanel;
    bsSkinStdLabel116: TLabel;
    cbRelogioPosicaoFundo: TComboBox;
    Panel19: TPanel;
    bsSkinStdLabel117: TLabel;
    csRelogioCorFundo: TfmColorButton;
    bsSkinGroupBox21: TfmGrupoFormatar;
    bsSkinStdLabel118: TLabel;
    fcRelogioFonte: TComboBox;
    GridPanel42: TPanel;
    Panel20: TPanel;
    bsSkinStdLabel119: TLabel;
    seRelogioTamanho: TSpinEdit;
    Panel21: TPanel;
    bsSkinStdLabel120: TLabel;
    csRelogioCor: TfmColorButton;
    bsSkinGroupBox16: TfmGrupoFormatar;
    bsSkinStdLabel21: TLabel;
    fcPainelDFonte: TComboBox;
    GridPanel43: TPanel;
    Panel22: TPanel;
    bsSkinStdLabel22: TLabel;
    sePainelDTamanho: TSpinEdit;
    Panel23: TPanel;
    bsSkinStdLabel27: TLabel;
    csPainelDCor: TfmColorButton;
    bsSkinGroupBox14: TfmGrupoFormatar;
    bsSkinStdLabel32: TLabel;
    fcCronoFonte: TComboBox;
    GridPanel45: TPanel;
    Panel24: TPanel;
    bsSkinStdLabel34: TLabel;
    seCronoTamanho: TSpinEdit;
    Panel25: TPanel;
    bsSkinStdLabel36: TLabel;
    csCronoCor: TfmColorButton;
    bsSkinGroupBox12: TfmGrupoFormatar;
    bsSkinStdLabel44: TLabel;
    GridPanel52: TPanel;
    Panel26: TPanel;
    bsSkinStdLabel45: TLabel;
    seEscsbTamanho2: TSpinEdit;
    Panel27: TPanel;
    bsSkinStdLabel46: TLabel;
    csEscsbCor2: TfmColorButton;
    bsSkinStdLabel47: TLabel;
    bsSkinStdLabel49: TLabel;
    GridPanel53: TPanel;
    Panel28: TPanel;
    bsSkinStdLabel50: TLabel;
    seEscsbTamanho: TSpinEdit;
    Panel29: TPanel;
    bsSkinStdLabel51: TLabel;
    csEscsbCor: TfmColorButton;
    bsSkinSpeedButton5: TSpeedButton;
    tsItensAgendados: TTabSheet;
    bsSkinExPanel4: TPanel;
    pnlItensAgendados: TPanel;
    dbctrlCategoriasItensAgendados: TDBGrid;
    bsItensAgendados: TTabSheet;
    bsRibbonGroup72: TGroupBox;
    btAddCategoriaAgendados: TSpeedButton;
    bsRibbonGroup73: TGroupBox;
    bsSkinSpeedButton8: TSpeedButton;
    cbRemoveItensAgendados: TCheckBox;
    Panel34: TPanel;
    dbctrlItensAgendados: TDBGrid;
    Panel35: TPanel;
    bsSkinDBText8: TDBText;
    Panel36: TPanel;
    MonthCalendar1: TCalendar;
    bsSkinStdLabel52: TLabel;
    txtCategoria: TEdit;
    bsSkinPanel68: TPanel;
    bsSkinButton37: TButton;
    bsSkinButton39: TButton;
    bsSkinPanel71: TPanel;
    bsSkinButton40: TButton;
    bsSkinButton41: TButton;
    cbAnotacoesLiturgia: TCheckBox;
    pnlAnotacoesLiturgia: TPanel;
    lblAnotacoesTitulo: TLabel;
    RichEdit1: TMemo;
    bsSkinScrollBar5: TScrollBar;
    bsPopupExpand: TPopupMenu;
    mmPopMonitor1: TMenuItem;
    bsRibbonGroup70: TGroupBox;
    GridPanel59: TPanel;
    cbFormatoHoraES: TComboBox;
    Panel15: TPanel;
    GridPanel60: TPanel;
    fcTxtI1: TComboBox;
    btfsBold1: TSpeedButton;
    btfsItalic1: TSpeedButton;
    btfsUnderline1: TSpeedButton;
    btfsStrikeOut1: TSpeedButton;
    GridPanel61: TPanel;
    seTxtITamanho1: TComboBox;
    cbColorTxtI1: TfmColorButton;
    cbColorRTxtI1: TfmColorButton;
    bsSkinSpeedButton34: TSpeedButton;
    bsSkinSpeedButton47: TSpeedButton;
    bsSkinScrollBar6: TScrollBar;
    GridPanel66: TPanel;
    bttaLeftJustify1: TSpeedButton;
    bttaRightJustify1: TSpeedButton;
    bttaCenter1: TSpeedButton;
    bsSkinTabSheet8: TTabSheet;
    bsSkinPanel72: TPanel;
    bsSkinButton43: TButton;
    GridPanel68: TPanel;
    Label3: TLabel;
    Label1: TLabel;
    lbHlpArquivos: TListBox;
    lbHlpImagens: TListBox;
    lblStatusHlp: TLabel;
    Label4: TLabel;
    lbHlpFalta: TListBox;
    lbHlpTemp: TMemo;
    bsSkinStatusBar1: TStatusBar;
    spVersao: TPanel;
    spRelogio: TPanel;
    spData: TPanel;
    spNomePC: TPanel;
    bsPngImageView12: TImage;
    bsPngImageView5: TImage;
    bsPngImageView14: TImage;
    bsPngImageView15: TImage;
    bsPngImageView16: TImage;
    bsPngImageView17: TImage;
    bsPngImageView18: TImage;
    lit_modItem_icomus5: TImage;
    gpLiturgiaDes: TPanel;
    lbLiturgia: TListBox;
    lbLiturgiaPos: TListBox;
    mmBD: TMemo;
    btExecSQL: TButton;
    GridPanel71: TPanel;
    Label5: TLabel;
    Label6: TLabel;
    GridPanel72: TPanel;
    Label7: TLabel;
    Label8: TLabel;
    vlSorteio: TValueListEditor;
    vlSorteados: TValueListEditor;
    stHinos: TStatusBar;
    stHinos0: TPanel;
    stHinos1: TPanel;
    pnlStatusBuscaMusicas: TStatusBar;
    pnlStatusBuscaMusicas0: TPanel;
    pnlStatusBuscaMusicas1: TPanel;
    miOpcExportar2: TMenuItem;
    bsRibbonGroup75: TGroupBox;
    cbEscSBZerarTempo: TCheckBox;
    cbEscSBRelogioFunc: TCheckBox;
    bsRibbonGroup76: TGroupBox;
    GridPanel73: TPanel;
    bsSkinStdLabel73: TLabel;
    cbFormatoTempoCrono: TComboBox;
    cbFormatoTempoES: TComboBox;
    bsSkinStdLabel131: TLabel;
    bsSkinStdLabel132: TLabel;
    bsSkinPanel26: TPanel;
    bsSkinPanel27: TPanel;
    bsSkinStdLabel129: TLabel;
    bsSkinPanel35: TPanel;
    bsSkinLinkLabel5: TLabel;
    bsPngImageView4: TImage;
    bsSkinPanel73: TPanel;
    bsSkinLinkLabel6: TLabel;
    bsPngImageView19: TImage;
    bsSkinPanel74: TPanel;
    bsSkinLinkLabel9: TLabel;
    bsPngImageView20: TImage;
    Panel52: TPanel;
    bsSkinStdLabel133: TLabel;
    csEscsbCor3: TfmColorButton;
    fcEscsbFonte: TComboBox;
    pnlFormatBiblia: TfmPainelFormatar;
    bsSkinScrollPanel1: TScrollBox;
    GridPanel74: TPanel;
    bsSkinExPanel7: TfmPainelFormatar;
    bsSkinExPanel8: TfmPainelFormatar;
    bsSkinExPanel5: TfmPainelFormatar;
    DBCtrlGridBibliaLivro: TDBCardGrid;
    DBCtrlGridBibliaCapitulo: TDBCardGrid;
    DBCtrlGridBibliaVersiculo: TDBCardGrid;
    bsSkinStdLabel137: TLabel;
    bsSkinStdLabel136: TLabel;
    bsSkinStdLabel138: TLabel;
    busBibliaVersiculo: TEdit;
    bsRibbonGroup77: TGroupBox;
    pnlBibliaHistorico: TfmPainelFormatar;
    DBCtrlGridBibliaHistorico: TDBCardGrid;
    GridPanel70: TPanel;
    bsSkinButton20: TButton;
    bsSkinPanel4: TPanel;
    pnlBiblia: TPanel;
    imgBiblia: TImage;
    lmdBibliaTxt: TLabel;
    lmdBibliaInfo: TLabel;
    bsSkinGroupBox15: TfmGrupoFormatar;
    bsSkinStdLabel7: TLabel;
    bsSkinStdLabel8: TLabel;
    bsSkinStdLabel9: TLabel;
    GridPanel76: TPanel;
    Panel56: TPanel;
    bsSkinStdLabel140: TLabel;
    seBibliaTamanho2: TSpinEdit;
    Panel57: TPanel;
    bsSkinStdLabel141: TLabel;
    csBibliaCor2: TfmColorButton;
    fcBibliaFonte: TComboBox;
    GridPanel77: TPanel;
    Panel58: TPanel;
    bsSkinStdLabel142: TLabel;
    seBibliaTamanho: TSpinEdit;
    Panel59: TPanel;
    bsSkinStdLabel143: TLabel;
    csBibliaCor: TfmColorButton;
    bsSkinGroupBox3: TfmGrupoFormatar;
    bsSkinStdLabel10: TLabel;
    tsBibliaImagem: TFileNameEdit;
    tsBibliaImagemInfo: TEdit;
    GridPanel5: TPanel;
    Panel53: TPanel;
    bsSkinStdLabel11: TLabel;
    cbBibliaPosicaoFundo: TComboBox;
    Panel54: TPanel;
    bsSkinStdLabel139: TLabel;
    csBibliaCorFundo: TfmColorButton;
    bsRibbonGroup78: TGroupBox;
    btBibVersAnt: TSpeedButton;
    btBibVersSeg: TSpeedButton;
    bsRibbonGroup79: TGroupBox;
    bsSkinExPanel9: TfmPainelFormatar;
    GridPanel12: TPanel;
    bsSkinStdLabel20: TLabel;
    btBibLocaliza: TBitBtn;
    txtBibLocaliza: TEdit;
    DBCtrlGridBibliaBusca: TDBCardGrid;
    pnlBibliaBusca: TPanel;
    imgBibliaBusca: TImage;
    lmdBibliaBuscaTxt: TLabel;
    lmdBibliaBuscaInfo: TLabel;
    bsSkinGroupBox2: TfmGrupoFormatar;
    bsSkinStdLabel23: TLabel;
    bsSkinStdLabel144: TLabel;
    bsSkinStdLabel145: TLabel;
    GridPanel31: TPanel;
    Panel55: TPanel;
    bsSkinStdLabel146: TLabel;
    seBibliabTamanho2: TSpinEdit;
    Panel60: TPanel;
    bsSkinStdLabel147: TLabel;
    csBibliabCor2: TfmColorButton;
    fcBibliabFonte: TComboBox;
    GridPanel32: TPanel;
    Panel61: TPanel;
    bsSkinStdLabel148: TLabel;
    seBibliabTamanho: TSpinEdit;
    Panel62: TPanel;
    bsSkinStdLabel149: TLabel;
    csBibliabCor: TfmColorButton;
    bsSkinGroupBox5: TfmGrupoFormatar;
    bsSkinStdLabel150: TLabel;
    tsBibliabImagem: TFileNameEdit;
    tsBibliabImagemInfo: TEdit;
    GridPanel8: TPanel;
    Panel63: TPanel;
    bsSkinStdLabel151: TLabel;
    cbBibliabPosicaoFundo: TComboBox;
    Panel64: TPanel;
    bsSkinStdLabel152: TLabel;
    csBibliabCorFundo: TfmColorButton;
    bsRibbonGroup80: TGroupBox;
    btBibBusVersAnt: TSpeedButton;
    btBibBusVersSeg: TSpeedButton;
    bsSkinPanel80: TPanel;
    bsSkinStdLabel153: TLabel;
    bsSkinPanel81: TPanel;
    bsSkinPanel82: TPanel;
    bsSkinLinkLabel18: TLabel;
    bsPngImageView24: TImage;
    bsSkinPanel83: TPanel;
    bsSkinLinkLabel19: TLabel;
    bsPngImageView25: TImage;
    bsSkinSpeedButton18: TSpeedButton;
    bsRibbonGroup81: TGroupBox;
    GridPanel6: TPanel;
    btVidOnlPExcluir: TSpeedButton;
    btVidOnlPCopiarLink: TSpeedButton;
    btVidOnlPAbrirNaveg: TSpeedButton;
    btVidOnlPExec: TSpeedButton;
    ampAtivDesAlbum: TTabSheet;
    bsSkinPanel84: TPanel;
    bsSkinStdLabel154: TLabel;
    bsSkinPanel63: TPanel;
    bsSkinPanel85: TPanel;
    bsSkinStdLabel91: TLabel;
    GridPanel7: TPanel;
    Panel65: TPanel;
    Panel66: TPanel;
    bsSkinSpeedButton17: TSpeedButton;
    bsSkinSpeedButton21: TSpeedButton;
    Panel67: TPanel;
    gridAlbAt: TDBGrid;
    bsSkinScrollBar18: TScrollBar;
    Panel68: TPanel;
    gridAlbInat: TDBGrid;
    bsSkinScrollBar19: TScrollBar;
    bsSkinPanel75: TPanel;
    bsSkinStdLabel134: TLabel;
    bsSkinPanel76: TPanel;
    bsSkinStdLabel135: TLabel;
    bsSkinPanel79: TPanel;
    bsSkinLinkLabel17: TLabel;
    bsPngImageView23: TImage;
    bsSkinPanel77: TPanel;
    bsSkinLinkLabel15: TLabel;
    bsPngImageView21: TImage;
    bsSkinPanel78: TPanel;
    bsSkinLinkLabel16: TLabel;
    bsPngImageView22: TImage;
    imagemFundoInfo: TEdit;
    audioFundoInfo: TEdit;
    bsSkinTabSheet9: TTabSheet;
    bsSkinPanel86: TPanel;
    Label2: TLabel;
    bsSkinButton21: TButton;
    bsSkinButton22: TButton;
    lvArquivos: TListView;
    gProgresso: TProgressBar;
    bsSkinButton23: TButton;
    bsSkinButton27: TButton;
    bsSkinPanel59: TPanel;
    bsSkinStdLabel56: TLabel;
    bsSkinPanel88: TPanel;
    bsSkinStdLabel66: TLabel;
    bsSkinStdLabel68: TLabel;
    bsSkinStdLabel102: TLabel;
    corTextoMusica: TfmColorButton;
    corTextoAuxMusica: TfmColorButton;
    ckMusicaFundoTransparente: TCheckBox;
    seTamanhoTexto: TSpinEdit;
    bsSkinStdLabel106: TLabel;
    seTamanhoTextoAux: TSpinEdit;
    bsSkinStdLabel61: TLabel;
    seTamanhoTitulo: TSpinEdit;
    corTituloMusica: TfmColorButton;
    bsSkinPanel89: TPanel;
    bsSkinStdLabel121: TLabel;
    bsSkinPanel90: TPanel;
    bsSkinPanel91: TPanel;
    bsSkinLinkLabel20: TLabel;
    bsPngImageView26: TImage;
    bsSkinPanel92: TPanel;
    bsSkinLinkLabel21: TLabel;
    bsPngImageView27: TImage;
    bsSkinPanel93: TPanel;
    bsSkinLinkLabel22: TLabel;
    bsPngImageView28: TImage;
    bsSkinStdLabel122: TLabel;
    corTextoRepetido: TfmColorButton;
    bsSkinTabSheet10: TTabSheet;
    lbTempos: TListBox;
    Panel37: TPanel;
    Label9: TLabel;
    idMusica: TEdit;
    Button1: TButton;
    dbGrid: TDBGrid;
    bsSkinPanel44: TPanel;
    bsSkinStdLabel93: TLabel;
    bsSkinPanel45: TPanel;
    bsSkinStdLabel94: TLabel;
    bsSkinPanel47: TPanel;
    bsSkinLinkLabel14: TLabel;
    Image33: TImage;
    bsSkinTabSheet11: TTabSheet;
    cboard: TListBox;
    btPersoClipBoard: TSpeedButton;
    bsSkinPanel51: TPanel;
    ckFadeForm: TCheckBox;
    btLitClipBoard: TSpeedButton;
    cbBloqItens: TCheckBox;
    bsSkinPanel94: TPanel;
    bsSkinStdLabel124: TLabel;
    cbLayout: TComboBox;
    bsSkinPanel95: TPanel;
    bsSkinStdLabel78: TLabel;
    bsSkinPanel96: TPanel;
    bsSkinStdLabel125: TLabel;
    bsSkinPanel98: TPanel;
    bsSkinPanel97: TPanel;
    bsSkinPanel99: TPanel;
    bsSkinPanel100: TPanel;
    bsSkinPanel101: TPanel;
    bsSkinPanel102: TPanel;
    bsSkinStdLabel123: TLabel;
    bsSkinPanel103: TPanel;
    bsSkinStdLabel67: TLabel;
    bsSkinPanel104: TPanel;
    bsSkinStdLabel58: TLabel;
    bsSkinPanel105: TPanel;
    bsSkinPanel106: TPanel;
    bsSkinPanel107: TPanel;
    bsSkinPanel108: TPanel;
    bsSkinPanel109: TPanel;
    bsSkinPanel110: TPanel;
    bsSkinPanel111: TPanel;
    bsSkinPanel112: TPanel;
    bsSkinPanel113: TPanel;
    bsSkinPanel114: TPanel;
    bsSkinPanel115: TPanel;
    bsSkinPanel116: TPanel;
    bsSkinStdLabel84: TLabel;
    bsSkinPanel117: TPanel;
    bsSkinStdLabel81: TLabel;
    bsSkinPanel118: TPanel;
    bsSkinStdLabel126: TLabel;
    bsSkinPanel119: TPanel;
    bsSkinStdLabel127: TLabel;
    bsSkinPanel120: TPanel;
    bsSkinStdLabel128: TLabel;
    bsSkinPanel121: TPanel;
    bsSkinStdLabel130: TLabel;
    bsSkinPanel122: TPanel;
    bsSkinStdLabel155: TLabel;
    bsSkinPanel124: TPanel;
    bsSkinStdLabel74: TLabel;
    bsSkinPanel70: TPanel;
    bsSkinButton38: TButton;
    bsSkinPanel127: TPanel;
    bsSkinStdLabel35: TLabel;
    bsSkinPanel130: TPanel;
    bsSkinPanel126: TPanel;
    bsSkinStdLabel54: TLabel;
    bsSkinPanel69: TPanel;
    bsSkinButton36: TButton;
    bsSkinPanel128: TPanel;
    bsSkinStdLabel90: TLabel;
    bsSkinPanel123: TPanel;
    bsSkinPanel125: TPanel;
    bsSkinPanel129: TPanel;
    bsSkinPanel131: TPanel;
    bsSkinPanel132: TPanel;
    bsSkinPanel133: TPanel;
    bsSkinPanel134: TPanel;
    bsSkinTabSheet12: TTabSheet;
    layoutValue: TValueListEditor;
    bsSkinPanel135: TPanel;
    bsSkinStdLabel53: TLabel;
    bsSkinPanel136: TPanel;
    bsSkinPanel138: TPanel;
    bsSkinLinkLabel24: TLabel;
    bsPngImageView30: TImage;
    bsSkinPanel139: TPanel;
    bsSkinPanel140: TPanel;
    bsSkinStdLabel79: TLabel;
    bsSkinPanel141: TPanel;
    bsSkinLinkLabel25: TLabel;
    bsPngImageView31: TImage;
    bsFormatSlImgPerso: TPanel;
    ckSlideImgFormatPerso: TCheckBox;
    bsFormatSlideImgPerso: TPanel;
    bsSkinPanel87: TPanel;
    bsSkinStdLabel105: TLabel;
    corFundoMusica: TfmColorButton;
    bsSkinStdLabel55: TLabel;
    imgFundoMusica: TFileNameEdit;
    bsSkinStdLabel62: TLabel;
    txtImgFundoMusicaInfo: TEdit;
    posicaoFundo: TComboBox;
    bsSkinButton2: TButton;
    bsRibbonGroup9: TGroupBox;
    bsSkinSpeedButton2: TSpeedButton;
    bsSkinSpeedButton16: TSpeedButton;
    bsSkinPanel142: TPanel;
    bsSkinPanel143: TPanel;
    bsSkinStdLabel87: TLabel;
    bsSkinPanel144: TPanel;
    bsSkinLinkLabel26: TLabel;
    bsPngImageView32: TImage;
    bsSkinPanel145: TPanel;
    bsSkinLinkLabel27: TLabel;
    bsPngImageView33: TImage;
    stColetPerso_0: TPanel;
    stColetPerso_1: TPanel;
    stVideosOnPerso_1: TPanel;
    DBCtrlGridBibliaLivro_pnl: TPanel;
    txtdbBibliaLivro: TDBText;
    txtdbBibliaLivroSg: TDBText;
    DBCtrlGridBibliaCapitulo_pnl: TPanel;
    txtdbBibliaCapitulo: TDBText;
    DBCtrlGridBibliaVersiculo_pnl: TPanel;
    txtdbBibliaVersiculoTxt: TDBText;
    txtdbBibliaVersiculo: TDBText;
    DBCtrlGridBibliaHistorico_pnl: TPanel;
    txtBibliaHistoricoPassagem: TDBText;
    txtBibliaHistorico: TDBText;
    DBCtrlGridBibliaBusca_pnl: TPanel;
    txtBibliaBusca: TDBText;
    txtBibliaBuscaPassagem: TDBText;
    txtdbBibliaLivroNm: TDBText;
    bsSkinPanel146: TPanel;
    bsSkinStdLabel95: TLabel;
    bsSkinPanel147: TPanel;
    bsSkinPanel148: TPanel;
    bsSkinPanel149: TPanel;
    bsSkinPanel150: TPanel;
    bsSkinStdLabel88: TLabel;
    bsSkinPanel151: TPanel;
    bsSkinStdLabel156: TLabel;
    bsSkinPanel152: TPanel;
    bsSkinLinkLabel28: TLabel;
    bsPngImageView34: TImage;
    bsSkinPanel153: TPanel;
    bsSkinLinkLabel29: TLabel;
    bsPngImageView35: TImage;
    bsSkinPanel154: TPanel;
    bsSkinLinkLabel30: TLabel;
    bsPngImageView36: TImage;
    bsSkinPanel155: TPanel;
    bsSkinLinkLabel31: TLabel;
    bsPngImageView37: TImage;
    bsSkinPanel156: TPanel;
    bsSkinLinkLabel32: TLabel;
    bsPngImageView38: TImage;
    bsSkinPanel157: TPanel;
    bsSkinLinkLabel33: TLabel;
    bsPngImageView39: TImage;
    pnlPlayer: TPanel;
    MediaPlayer1: TMediaPlayer;
    lblPlayer: TLabel;
    lblPlayerTempo: TLabel;
    btplPlay: TSpeedButton;
    btplPause: TSpeedButton;
    btplFechar: TSpeedButton;
    pbPlayer: TProgressBar;
    bsSkinPanel158: TPanel;
    bsSkinPanel159: TPanel;
    bsSkinStdLabel157: TLabel;
    bsSkinPanel160: TPanel;
    bsSkinStdLabel158: TLabel;
    sbPlayerAreaExtendida: TComboBox;
    bsSkinPanel161: TPanel;
    ckPlayerTelaCheia: TCheckBox;
    bsSkinPanel162: TPanel;
    ckPlayerVideo: TCheckBox;
    bsSkinPanel163: TPanel;
    ckPlayerAudio: TCheckBox;
    bsSkinPanel164: TPanel;
    bsSkinStdLabel159: TLabel;
    pnlInstalarCodecs: TPanel;
    lblInstalarCodecs: TLabel;
    btInstalarCodecs: TButton;
    pnlSuporteYouTube: TPanel;
    lblSuporteYouTube: TLabel;
    btSuporteYouTube: TButton;
    bsRibbonGroup12: TGroupBox;
    btHinoSlideMusica: TSpeedButton;
    GridPanel69: TPanel;
    btHinoSlideMusicaPB: TSpeedButton;
    btHinoSlideMusicaSA: TSpeedButton;
    bsRibbonGroup74: TGroupBox;
    GridPanel87: TPanel;
    bsSkinSpeedButton13: TSpeedButton;
    bsSkinSpeedButton3: TSpeedButton;
    bsSkinSpeedButton12: TSpeedButton;
    bsRibbonGroup82: TGroupBox;
    bsSkinPanel2: TPanel;
    bsSkinStdLabel4: TLabel;
    bsSkinDBText2: TDBText;
    btMusicaLetra: TSpeedButton;
    bsRibbonGroup83: TGroupBox;
    btMusicaSlideMusica: TSpeedButton;
    GridPanel33: TPanel;
    btMusicaSlideMusicaPB: TSpeedButton;
    btMusicaSlideMusicaSA: TSpeedButton;
    bsRibbonGroup84: TGroupBox;
    GridPanel34: TPanel;
    btMusicaAudioMusicaPB: TSpeedButton;
    btMusicaAudioMusica: TSpeedButton;
    bsSkinSpeedButton6: TSpeedButton;
    dblBibVersao: TDBLookupComboBox;
    bsSkinStdLabel160: TLabel;
    bsSkinStdLabel161: TLabel;
    dblBibVersao2: TDBLookupComboBox;
    busBibliaLivro: TComboBox;
    busBibliaCapitulo: TComboBox;
    bsSkinDBGrid1: TDBGrid;
    bsSkinScrollBar4: TScrollBar;
    bsSkinScrollBar23: TScrollBar;
    bsRibbonGroup6: TGroupBox;
    opcCronoCTempo: TRadioGroup;
    GridPanel35: TPanel;
    meESHora: TMaskEdit;
    meESDuracao: TSpinEdit;
    bsSkinPanel165: TPanel;
    bsSkinStdLabel40: TLabel;
    lblCronoCFim: TLabel;
    bsRibbonGroup85: TGroupBox;
    GridPanel24: TPanel;
    bsAddT1: TSpeedButton;
    bsAddT5: TSpeedButton;
    bsAddT10: TSpeedButton;
    bsAddTm1: TSpeedButton;
    bsAddTm5: TSpeedButton;
    bsAddTm10: TSpeedButton;
    bsSkinStdLabel162: TLabel;
    paramexec: TValueListEditor;
    Label10: TLabel;
    idAlbum: TEdit;
    Label11: TLabel;
    idFaixa: TEdit;
    bsSkinPanel166: TPanel;
    ckMesmaJanela: TCheckBox;
    bsSkinPanel167: TPanel;
    bsSkinStdLabel76: TLabel;
    sbAlinhMusica: TComboBox;
    bsSkinStdLabel163: TLabel;
    cbRelogioAlinhamento: TComboBox;
    bsSkinStdLabel164: TLabel;
    cbPainelDAlinhamento: TComboBox;
    bsSkinStdLabel165: TLabel;
    cbCronometroAlinhamento: TComboBox;
    bsSkinStdLabel167: TLabel;
    cbSorteioAlinhamento: TComboBox;
    bsSkinPanel168: TPanel;
    ckMusicaTopo: TCheckBox;
    spServer: TPanel;
    bsSkinPanel170: TPanel;
    bsSkinPanel171: TPanel;
    bsSkinStdLabel168: TLabel;
    bsSkinPanel172: TPanel;
    bsSkinLinkLabel34: TLabel;
    bsPngImageView40: TImage;
    bsSkinPanel173: TPanel;
    bsSkinLinkLabel35: TLabel;
    bsPngImageView41: TImage;
    bsPngImageView42: TImage;
    bsPngImageView43: TImage;
    bsPngImageView44: TImage;
    bsPngImageView45: TImage;
    bsPngImageView46: TImage;
    bsPngImageView47: TImage;
    bsPngImageView48: TImage;
    bsPngImageView49: TImage;
    bsSkinPanel174: TPanel;
    bsSkinPanel175: TPanel;
    bsSkinStdLabel169: TLabel;
    bsPngImageView50: TImage;
    bsSkinPanel176: TPanel;
    bsSkinLinkLabel36: TLabel;
    bsPngImageView51: TImage;
    bsSkinPanel177: TPanel;
    bsSkinLinkLabel37: TLabel;
    bsPngImageView52: TImage;
    bsSkinPanel178: TPanel;
    bsSkinStdLabel170: TLabel;
    bsPngImageView53: TImage;
    bsSkinPanel179: TPanel;
    bsSkinLinkLabel38: TLabel;
    bsPngImageView54: TImage;
    bsSkinPanel180: TPanel;
    bsSkinLinkLabel39: TLabel;
    bsPngImageView55: TImage;
    bsSkinPanel181: TPanel;
    bsSkinPanel182: TPanel;
    bsSkinPanel183: TPanel;
    bsSkinStdLabel171: TLabel;
    bsPngImageView56: TImage;
    bsSkinPanel184: TPanel;
    bsSkinLinkLabel40: TLabel;
    bsPngImageView57: TImage;
    bsSkinPanel185: TPanel;
    bsSkinLinkLabel41: TLabel;
    bsPngImageView58: TImage;
    bsSkinPanel186: TPanel;
    bsSkinStdLabel172: TLabel;
    bsPngImageView59: TImage;
    bsSkinPanel187: TPanel;
    bsSkinLinkLabel42: TLabel;
    bsPngImageView60: TImage;
    bsSkinPanel188: TPanel;
    bsSkinLinkLabel43: TLabel;
    bsPngImageView61: TImage;
    bsSkinPanel189: TPanel;
    bsSkinTabSheet13: TTabSheet;
    erro_log: TMemo;
    Panel38: TPanel;
    Button2: TButton;
    bsSkinPanel137: TPanel;
    bsSkinPanel190: TPanel;
    bsSkinStdLabel173: TLabel;
    bsPngImageView29: TImage;
    bsSkinPanel191: TPanel;
    bsSkinLinkLabel23: TLabel;
    bsPngImageView62: TImage;
    bsSkinPanel192: TPanel;
    bsSkinLinkLabel44: TLabel;
    bsPngImageView63: TImage;
    bsSkinPanel30: TPanel;
    bsSkinButton42: TButton;
    sbMusicaOperadorAreaExtendida: TComboBox;
    ckFundoTransparente: TCheckBox;
    bsFormatSlideImgPerso2: TPanel;
    btAbreHinosN: TSpeedButton;
    tsHinarioN: TTabSheet;
    GridPanel36: TPanel;
    txtHinoN: TEdit;
    bsSkinStdLabel80: TLabel;
    rbHinoTipoN: TRadioGroup;
    DBGrid1N: TDBGrid;
    pnlreHinoN: TPanel;
    bsSkinScrollBar26: TScrollBar;
    reHinoN: TMemo;
    stHinosN: TStatusBar;
    stHinos0N: TPanel;
    stHinos1N: TPanel;
    bsSkinScrollBar7N: TScrollBar;
    bsHinarioN: TTabSheet;
    bsRibbonGroup32: TGroupBox;
    bsSkinSpeedButton12N: TSpeedButton;
    bsSkinPanel193: TPanel;
    bsSkinStdLabel174: TLabel;
    bsSkinDBText1N: TDBText;
    bsRibbonGroup86: TGroupBox;
    btHinoSlideMusicaN: TSpeedButton;
    bsSkinSpeedButton6N: TSpeedButton;
    GridPanel37: TPanel;
    btHinoSlideMusicaPBN: TSpeedButton;
    btHinoSlideMusicaSAN: TSpeedButton;
    bsRibbonGroup87: TGroupBox;
    GridPanel39: TPanel;
    bsSkinSpeedButton13N: TSpeedButton;
    bsSkinSpeedButton3N: TSpeedButton;
    bsRibbonGroup88: TGroupBox;
    btExportarHinoN: TSpeedButton;
    bsRibbonGroup89: TGroupBox;
    bsSkinSpeedButton23N: TSpeedButton;
    bsSkinTabSheet14: TTabSheet;
    bsSkinPanel194: TPanel;
    bsSkinButton44: TButton;
    Memo1: TMemo;
    bsSkinButton45: TButton;
    pnlHinario1996Ativo: TPanel;
    pnlHinario1996Inativo: TPanel;
    bsSkinStdLabel175: TLabel;
    bsSkinStdLabel176: TLabel;
    bsSkinButton46: TButton;
    bsSkinStdLabel177: TLabel;
    ckgColetaneas: TCheckGroup;
    bsSkinPanel195: TPanel;
    GridPanel54: TPanel;
    bsknbtn1: TButton;
    bsSkinPanel55: TPanel;
    bsSkinPanel196: TPanel;
    bsSkinStdLabel178: TLabel;
    bsSkinPanel197: TPanel;
    ctrlMonitores: TDBCardGrid;
    Panel39: TPanel;
    GridPanel55: TPanel;
    bsSkinDBText9: TDBText;
    bsSkinDBText10: TDBText;
    bsSkinDBText11: TDBText;
    bsSkinPanel198: TPanel;
    bsSkinPanel199: TPanel;
    bsSkinStdLabel179: TLabel;
    bsPngImageView64: TImage;
    bsSkinPanel200: TPanel;
    bsSkinLinkLabel45: TLabel;
    bsPngImageView65: TImage;
    bsSkinPanel201: TPanel;
    bsSkinLinkLabel46: TLabel;
    bsPngImageView66: TImage;
    bsSkinPanel202: TPanel;
    bsPngImageView67: TImage;
    bsSkinLinkLabel47: TLabel;
    bsSkinPanel203: TPanel;
    bsPngImageView68: TImage;
    bsSkinLinkLabel48: TLabel;
    bsSkinPanel204: TPanel;
    bsPngImageView69: TImage;
    bsSkinLinkLabel49: TLabel;
    bsSkinPanel205: TPanel;
    bsSkinStdLabel180: TLabel;
    bsSkinDBText12: TDBText;
    bsSkinSpeedButton7: TSpeedButton;
    bsSkinPanel206: TPanel;
    ckSlideFormatPersoExt: TCheckBox;
    ckMusicaRetorno: TCheckBox;
    sbMusicaRetornoAreaExtendida: TComboBox;
    bsFormatSlRetorno: TPanel;
    bsFormatSlideRetorno: TPanel;
    bsSkinPanel207: TPanel;
    bsSkinStdLabel183: TLabel;
    seTamanhoTextoRetorno: TSpinEdit;
    bsSkinButton47: TButton;
    pnlImagemCapaModelES: TPanel;
    imgImagemCapaModelES: TImage;
    bsSkinPanel169: TPanel;
    bsSkinLinkLabel50: TLabel;
    bsPngImageView70: TImage;
    function VersaoExe: String;
    procedure FormCreate(Sender: TObject);
    procedure TelaAtivaMudou(Sender: TObject);
    procedure PintaIconeMenu(Sender: TObject);
    procedure PintaSetaVoltar(Sender: TObject);
    procedure CliqueIconeMenu(Sender: TObject);
    procedure CliqueSetaVoltar(Sender: TObject);
    procedure RealceBotaoMenuEntra(Sender: TObject);
    procedure RealceBotaoMenuSai(Sender: TObject);
    procedure GarantePaineisMenu;
    procedure TimerContrasteTick(Sender: TObject);
    procedure fExibeColetaneas(Tipo: string; ScrollBox: TScrollBox);
    procedure fExibeColetaneasPerso(ScrollBox: TScrollBox);
    procedure sbClick(Sender: TObject);
    procedure sbClickPerso(Sender: TObject);
    procedure FormActivate(Sender: TObject);
    procedure tsHinarioShow(Sender: TObject);
    procedure txtHinoChange(Sender: TObject);
    procedure corCampoBusca(Query: TDataSet; Campo: TEdit; aGrade: TDBGrid);
    function qtItens(Query: TDataSet;texto_sing,texto_plu,texto_nenh:string): string;
    procedure DBGrid1DblClick(Sender: TObject);
    procedure txtHinoKeyPress(Sender: TObject; var Key: Char);
    procedure abreLetra(ID: integer; BUSCA: string = '');
    procedure tsJAShow(Sender: TObject);
    procedure tsDiversasShow(Sender: TObject);
    procedure tsBuscaMusicaShow(Sender: TObject);
    procedure txtBuscaChange(Sender: TObject);
    procedure buscaMusicas();
    procedure DBGrid2DblClick(Sender: TObject);
    procedure txtBuscaKeyPress(Sender: TObject; var Key: Char);
    procedure txtBuscaKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure SorteioContador();
    procedure ConsultaVersaoLinux;
    function verVersao(checaAtualizacoes: Boolean = True):Boolean;
    function bancoTemColunaDownload: Boolean;
    //Abre uma nova copia do programa (relancamento apos baixar o banco).
    procedure ReabrePrograma(repassaParametros: Boolean = False);
    procedure tsSorteioShow(Sender: TObject);
    procedure tsCronometroShow(Sender: TObject);
    procedure tsCronoCultoShow(Sender: TObject);
    procedure txtDecrExit(Sender: TObject);
    function lerParam(Grupo, ppar, Valor: string;Arquivo: string = ''; Diretorio:string = ''): string;
    procedure gravaParam(Grupo, ppar, Valor: string;Arquivo: string = '');
    procedure gravaParamLote(const Arquivo: string; const Itens: array of TParamItem);
    //Faz a janela aparecer ou sumir em tempo fixo, respeitando o ckFadeForm
    procedure fadeJanela(Janela: TForm; alvo: Integer);

    procedure gravaParamServer(Grupo, ppar, Valor: string);
    procedure apagaParam(Grupo: string; ppar: string = '';Arquivo: string = '');
    procedure cbMusicaChange(Sender: TObject);
    procedure selMusica();
    procedure meESHoraChange(Sender: TObject);
    procedure tsBuscaBiblicaShow(Sender: TObject);
    procedure Button5Click(Sender: TObject);
    procedure Button6Click(Sender: TObject);
    procedure Button7Click(Sender: TObject);
    procedure Button8Click(Sender: TObject);
    procedure Button9Click(Sender: TObject);
    procedure tsPersonalizadasShow(Sender: TObject);
    procedure btOuvirClick(Sender: TObject);
    procedure btLigarClick(Sender: TObject);
    procedure btIniciarCronoClick(Sender: TObject);
    procedure btZerarCronoClick(Sender: TObject);
    procedure btAnotTempoClick(Sender: TObject);
    procedure btSortearClick(Sender: TObject);
    procedure Localizar(ValorBusca: string; RichEdit: TMemo; recolore: boolean);
    procedure formataTexto(RichEdit: TMemo);
    procedure FormResize(Sender: TObject);
    procedure tsBibliaShow(Sender: TObject);
    procedure inicializaBiblia;
    procedure carregaParams();
    function GetComputerNameFunc: string;
    procedure LiturgiaCalendarClick(Sender: TObject);
    procedure btImportaLiturgiaClick(Sender: TObject);
    procedure btExportaLiturgiaClick(Sender: TObject);
    procedure GridPanel23Resize(Sender: TObject);
    function verificaURL(url: string; input: TCustomEdit; reverso: Boolean = False): string; overload;
    function verificaURL(url: string; input: TCustomAbstractGroupedEdit; reverso: Boolean = False): string; overload;
    procedure expandirArea(Sender: TObject);
    procedure copiaDadosTelaExtendida();
    procedure fcOpcFonteChange(Sender: TObject);
    procedure seOpcTamanhoChange(Sender: TObject);
    procedure csOpcCorChange(Sender: TObject);
    procedure btOpcResetClick(Sender: TObject);
    procedure btOpcFileNameEditExit(Sender: TObject);
    function ColorToHtml(DColor: TColor): string;
    function termo_busca(busca: string): string;
    function termo_busca_biblia(const campo, busca: string): string;
    procedure sButton10Click(Sender: TObject);
    procedure sTabSheet15Show(Sender: TObject);
    procedure sTabSheet16Show(Sender: TObject);
    procedure sTabSheet13Show(Sender: TObject);
    procedure sTabSheet18Show(Sender: TObject);
    procedure abrePagina(TabSheet: TTabSheet);
    procedure btAbreHinosClick(Sender: TObject);
    procedure mnFechaAbaClick(Sender: TObject);
    procedure mnFechaTodasAbasClick(Sender: TObject);
    procedure confereAbasAbertas();
    procedure bsSkinSpeedButton4Click(Sender: TObject);
    procedure btAbreColJAClick(Sender: TObject);
    procedure PaginaMenuAtiva(page: TTabSheet;tabvinc: TTabSheet = nil);
    procedure marcaAbaAberta(TabSheet: TTabSheet);
    procedure mnSelecionaAbaClick(Sender: TObject);
    procedure mnAbreFavoritoClick(Sender: TObject);
    procedure btHinoSlideMusicaClick(Sender: TObject);
    procedure bsSkinSpeedButton13Click(Sender: TObject);
    procedure bsSkinSpeedButton12Click(Sender: TObject);
    procedure bsSkinSpeedButton14Click(Sender: TObject);
    procedure bsSkinSpeedButton9Click(Sender: TObject);
    procedure carregaConfiguracoes(pagina: string);
    procedure bsSkinSpeedButton10Click(Sender: TObject);
    procedure ckLivrosClickCheck(Sender: TObject);
    procedure bsRibbonGroup19DialogButtonClick(Sender: TObject);
    procedure pnLivrosClose(Sender: TObject);
    procedure ckLivros2ClickCheck(Sender: TObject);
    procedure bsSkinSpeedButton20Click(Sender: TObject);
    procedure txtAbrirColetExit(Sender: TObject);
    procedure txtCapaColetExit(Sender: TObject);
    procedure txtCapaColetEnter(Sender: TObject);
    procedure txtAbrirColetEnter(Sender: TObject);
    procedure btOpcFileNameEditEnter(Sender: TObject);
    procedure Excluir1Click(Sender: TObject);
    procedure Modificar1Click(Sender: TObject);
    procedure btAddColPersoClick(Sender: TObject);
    procedure btAddColetPersoClick(Sender: TObject);
    procedure btAltColPersoClick(Sender: TObject);
    procedure bsSkinButton1Click(Sender: TObject);
    procedure txtAbrirColet2Enter(Sender: TObject);
    procedure txtAbrirColet2Exit(Sender: TObject);
    procedure txtCapaColet2Enter(Sender: TObject);
    procedure txtCapaColet2Exit(Sender: TObject);
    procedure cbColetaneasPersoChange(Sender: TObject);
    procedure bsSkinSpeedButton24Click(Sender: TObject);
    procedure bsSkinSpeedButton26Click(Sender: TObject);
    procedure cbMarcarConcClick(Sender: TObject);
    procedure bsSkinSpeedButton25Click(Sender: TObject);
    procedure ckMonitorJanelaClick(Sender: TObject);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure cgEscSBAudioClick(Sender: TObject);
    procedure meESHoraExit(Sender: TObject);
    procedure bsSkinSpeedButton30Click(Sender: TObject);
    procedure opSortKeyPress(Sender: TObject; var Key: Char);
    procedure lbSorteioItemCheckClick(Sender: TObject);
    procedure btAddSorteioClick(Sender: TObject);
    procedure btLimpaSorteioReiniciaClick(Sender: TObject);
    procedure btLimpaSorteioLimpaClick(Sender: TObject);
    procedure btLimpaSorteioClick(Sender: TObject);
    procedure ckSorteioExpClick(Sender: TObject);
    procedure btFormatClick(Sender: TObject);
    procedure pnlFormatClose(Sender: TObject);
    procedure bsSkinButton3Click(Sender: TObject);
    procedure bsSkinButton4Click(Sender: TObject);
    procedure bsSkinButton6Click(Sender: TObject);
    procedure bsSkinButton5Click(Sender: TObject);
    procedure bsSkinButton9Click(Sender: TObject);
    procedure opSort_IniKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure opSort_NmKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure btAddSorteioNMClick(Sender: TObject);
    procedure btImpSorteioNMClick(Sender: TObject);
    procedure cbCronoElClick(Sender: TObject);
    procedure bsSkinSpeedButton29Click(Sender: TObject);
    procedure bsSkinButton13Click(Sender: TObject);
    procedure rbDirecaoClick(Sender: TObject);
    procedure txtDecrChange(Sender: TObject);
    procedure bsSkinSpeedButton27Click(Sender: TObject);
    procedure tsPainelDShow(Sender: TObject);
    procedure btExibeTxtPainelDClick(Sender: TObject);
    procedure bsSkinSpeedButton31Click(Sender: TObject);
    procedure tsTextoInterativoShow(Sender: TObject);
    procedure RichEditChange(Sender: TObject);
    procedure RichEditKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure RichEditMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure RichEditEnter(Sender: TObject);
    procedure fcTxtIChange(Sender: TObject);
    procedure seTxtITamanhoChange(Sender: TObject);
    procedure btfsStrikeOutClick(Sender: TObject);
    procedure btfsUnderlineClick(Sender: TObject);
    procedure btfsItalicClick(Sender: TObject);
    procedure btfsBoldClick(Sender: TObject);
    procedure cbColorTxtIChangeColor(Sender: TObject);
    procedure cbColorFTxtIChangeColor(Sender: TObject);
    procedure bsSkinSpeedButton42Click(Sender: TObject);
    procedure bsSkinSpeedButton41Click(Sender: TObject);
    procedure bsSkinSpeedButton39Click(Sender: TObject);
    procedure bsSkinSpeedButton38Click(Sender: TObject);
    procedure bsSkinSpeedButton43Click(Sender: TObject);
    procedure cbColorRTxtIChangeColor(Sender: TObject);
    procedure RE_SetSelBgColor(RichEdit: TMemo; AColor: TColor);
    procedure bsSkinSpeedButton44Click(Sender: TObject);
    procedure bsSkinSpeedButton45Click(Sender: TObject);
    procedure bttaLeftJustifyClick(Sender: TObject);
    procedure bttaRightJustifyClick(Sender: TObject);
    procedure bttaCenterClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure mmPainelDKeyPress(Sender: TObject; var Key: Char);
    procedure bsAppMenu1Items6Click(Sender: TObject);
    procedure bsSkinSpeedButton23Click(Sender: TObject);
    procedure bsSkinSpeedButton37Click(Sender: TObject);
    procedure sTabSheet12Show(Sender: TObject);
    procedure sTabSheet14Show(Sender: TObject);
    procedure bsSkinButton15Click(Sender: TObject);
    procedure DBGridDrawColumnCell(Sender: TObject; const Rect: TRect; DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure AjustaLarguraCamposDBGrid(aGrade: TDBGrid);
    procedure abrirArquivo(url: string;externo: Boolean = false;
      sairSeInvalido: Boolean = false);
    procedure bsSkinSpeedButton46Click(Sender: TObject);
    procedure bsRibbon1Buttons3Click(Sender: TObject);
    procedure ExcluirTodas1Click(Sender: TObject);
    procedure inputOpenDialog(Sender: TObject);
    procedure inputOpenPictureDialog(Sender: TObject);
    procedure FormMouseWheelDown(Sender: TObject; Shift: TShiftState; MousePos: TPoint; var Handled: Boolean);
    procedure FormMouseWheelUp(Sender: TObject; Shift: TShiftState; MousePos: TPoint; var Handled: Boolean);
    procedure MouseWheel(Direction: string; Sender: TObject; Shift: TShiftState; MousePos: TPoint; var Handled: Boolean);
    procedure cbBibliaHistoricoClick(Sender: TObject);
    procedure bsSkinSpeedButton50Click(Sender: TObject);
    procedure tsRelogioShow(Sender: TObject);
    procedure imgCapaProgramaEnter(Sender: TObject);
    procedure imgCapaProgramaExit(Sender: TObject);
    procedure corCapaProgramaChangeColor(Sender: TObject);
    procedure btRestaurarCapaProgramaClick(Sender: TObject);
    procedure cbAlinhamentoCapaProgramaChange(Sender: TObject);
    procedure bsSkinSpeedButton53Click(Sender: TObject);
    procedure bsSkinSpeedButton54Click(Sender: TObject);
    procedure bsSkinSpeedButton55Click(Sender: TObject);
    procedure btCopiaLitSelClick(Sender: TObject);
    procedure btApagaLitSelClick(Sender: TObject);
    procedure bsSkinSpeedButton58Click(Sender: TObject);
    procedure bsSkinButton25Click(Sender: TObject);
    procedure atualiza_coletaneas_web(p: string; id: string = '');
    procedure lista_coletaneas_web(p: string; id: string = '');
    procedure tsColetaneasOnlineShow(Sender: TObject);
    function DownloadArquivo(const Origem, Destino: string): Boolean;
    procedure bgOnlCanaisButtonClicked(Sender: TObject; Index: Integer);
    procedure bgOnlListaDrawItem(Control: TWinControl; Index: Integer; ARect: TRect; State: TOwnerDrawState);
    procedure ogFavoritosDrawItem(Control: TWinControl; Index: Integer; ARect: TRect; State: TOwnerDrawState);
    procedure bsSkinButton24Click(Sender: TObject);
    procedure bgOnlPlaylistsButtonClicked(Sender: TObject; Index: Integer);
    procedure bsSkinButton26Click(Sender: TObject);
    procedure bgOnlVideosButtonClicked(Sender: TObject; Index: Integer);
    procedure abreVideoOn(videoID: string; videoTITULO: string = '');
    procedure AtualizaTempoPlayer(posicao, total: Double);
    procedure LimpaTempoPlayer;
    function PlayerAoVivo: Boolean;
    procedure abreVideoLocal(url: string);
    procedure abreLetraMusica(tipo: string;ppar: string;musicaID: Integer;audio: boolean = True);
    procedure abreLetraMusicaInterno(tipo: string;ppar: string;musicaID: Integer;audio: boolean);
    procedure abreLetraMusicaAlbum(albumID: Integer;musicaID: Integer = 0);
    //Mostra a lista de musicas de uma coletanea (modal so p/ a janela principal).
    procedure MostraListaMusica;
    //Tela do operador na area de trabalho do monitor (antes do Show).
    procedure PreparaOperador(idxMonitor: Integer);
    //Devolve o foco a lista de musicas aberta (apos fechar o slide).
    procedure FocaListaMusica;
    procedure TimerFocoListaTick(Sender: TObject);
    //Opcoes > Tema da interface (padrao do LouvorJA ou Kvantum)
    procedure CriaOpcaoTema;
    procedure posicaoFundoResize(Sender: TObject);
    procedure AjustaLinhaFundoAsync(Data: PtrInt);
    procedure AjustaLinhaFundo;
    procedure DivisoriaOpcoesPaint(Sender: TObject);
    procedure AlturaLinhaOpcoes(pnl: TControl; h: Integer);
    procedure CbTemaChange(Sender: TObject);
    //Coletanea On-line > Videos: grade de cartoes com miniatura (uGradeVideos)
    procedure CriaGradeVideos;
    procedure GradeVideosAbre(Sender: TObject; const VideoID, Titulo: string);
    procedure GradeVideosPreCarrega(Sender: TObject; const VideoID: string);

    //Prepara um .slja/.lja para exibição: devolve o caminho do .lja pronto
    //para ler e diz se o áudio deve tocar. O .slja é um zip, e precisa ser
    //extraído antes.
    function preparaArquivoSlides(arq: string; out audio: Boolean): string;

    //Lê da seção [Geral] do pacote a faixa declarada e se ela deve tocar,
    //sem extrair o pacote
    function leGeralSlides(arq: string; out faixa: string): Boolean;

    //Diz se o nome indica a versão playback, devolvendo nele o nome da música
    function ehNomePlayback(var nome: string): Boolean;

    //Diz se o pacote de slides traz música, sem extraí-lo
    function slidesTemAudio(arq: string): Boolean;

    //Deixa a faixa do pacote pronta para tocar sozinha e devolve o caminho
    function extraiAudioSlides(arq: string): string;

    //Abre um item de coletânea personalizada pelo botão correspondente
    procedure abreSlidesArquivo(arq, arqPB: string; aTag: Integer);

    //Reproduz em sequência os slides de uma pasta de coletânea personalizada
    procedure abreSlidesPasta(dir: string);
    procedure abreArquivoMusica(musicaID: Integer;album: string = '';url: string = '');
    function resolveArquivosFaltando(lista: TStringList;
      qtdAudio, qtdImagens: Integer): TModalResult;
    procedure abreVerificacaoArquivos;
    procedure avisaArquivosNaoBaixados(falhas: Integer;
      semAudio, semImagem: Boolean);
    procedure agendaVerificacaoArquivos;
    procedure fechaMusicaEVerifica(Data: PtrInt);
    procedure player(url: string;video: Boolean = true);
    function mciErroDeCodec(erro: DWORD): Boolean;
    function avisaCodecAusente: Boolean;
    procedure btInstalarCodecsClick(Sender: TObject);
    procedure btSuporteYouTubeClick(Sender: TObject);
    procedure sbVideoOnAreaExtendidaChange(Sender: TObject);
    procedure ckVideoOnJanelaClick(Sender: TObject);
    procedure bsSkinSpeedButton60Click(Sender: TObject);
    procedure bsSkinSpeedButton62Click(Sender: TObject);
    procedure btUrlVideoOnClick(Sender: TObject);
    procedure btExecVideoOn(campo: TEdit; limpa: Boolean = true);
    function getVideoID(aLink: string):string;
    procedure btAbreSaveVideoOn(campo: TEdit);
    procedure txtUrlVideoOnKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure sbVideoOnAbreLiturgiaChange(Sender: TObject);
    procedure DBGrid2DrawColumnCell(Sender: TObject; const Rect: TRect; DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure DBGrid2PrepareCanvas(Sender: TObject; DataCol: Integer; Column: TColumn; AState: TGridDrawState);
    procedure bsSkinSpeedButton59Click(Sender: TObject);
    procedure btUrlVideoOn2Click(Sender: TObject);
    procedure bsSkinSpeedButton66Click(Sender: TObject);
    procedure bsSkinSpeedButton61Click(Sender: TObject);
    procedure btColetaneasOnlinePersoClick(Sender: TObject);
    procedure tsColetaneasOnlinePersoShow(Sender: TObject);
    procedure bsSkinSpeedButton68Click(Sender: TObject);
    procedure btAddVideoOn3Click(Sender: TObject);
    procedure txtUrlVideoOn2KeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure txtUrlVideoOn3KeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure DBGrid4DblClick(Sender: TObject);
    procedure bsSkinTabSheet6Show(Sender: TObject);
    procedure Excluir3Click(Sender: TObject);
    procedure CopiarLink1Click(Sender: TObject);
    procedure AbrirnoNavegador1Click(Sender: TObject);
    procedure btwsCloseClick(Sender: TObject);
    procedure btwsMinimizeClick(Sender: TObject);
    procedure btwsMaximizedClick(Sender: TObject);
    procedure pnlfmBarraTituloFormMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure pnlfmBarraTituloFormDblClick(Sender: TObject);
    procedure pnlTitFormPaint(Sender: TObject);
    procedure DefineTituloBarra(const s: string);
    procedure pnlTitFormResize(Sender: TObject);
    procedure focoAplicacao(acao: Boolean);
    procedure btwsDownloadClick(Sender: TObject);
    procedure carregaFavoritos();
    procedure btAddFavClick(Sender: TObject);
    procedure bsSkinTabSheet7Show(Sender: TObject);
    procedure ogFavoritosItemClick(Sender: TObject);
    procedure btDelFavClick(Sender: TObject);
    procedure bsRibbon1Buttons4Click(Sender: TObject);
    procedure btwsMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure btwsMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure botoesFavoritos(acao: string);
    procedure btOrdFavClick(Sender: TObject);
    procedure pnlfmSubTituloRibMouseMove(Sender: TObject; Shift: TShiftState; X,
      Y: Integer);
    procedure pnlfmSubTituloRibMouseLeave(Sender: TObject);
    procedure pnlfmSubTituloRibClick(Sender: TObject);
    procedure desenvolvedor(ativo: boolean);
    procedure txtBuscaColetPesoChange(Sender: TObject);
    procedure sbMusicaAreaExtendidaChange(Sender: TObject);
    procedure ckMusicaJanelaClick(Sender: TObject);
    procedure edtKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure usaFontes(usar: Boolean = true);
    procedure ckMusicaOperadorClick(Sender: TObject);
    procedure btMusicaSlideMusicaClick(Sender: TObject);
    procedure btMusicaLetraClick(Sender: TObject);
    procedure btMusicaAudioMusicaClick(Sender: TObject);
    procedure btAddItemLiturgiaClick(Sender: TObject);
    function FonteExiste(Fonte:STring):Boolean;
    procedure defineFonteCombo(cb: TComboBox; const nome: string);
    procedure FormDestroy(Sender: TObject);
    procedure ImpExpClick(Sender: TObject);
    procedure bsSkinSpeedButton16Click(Sender: TObject);
    procedure tsDoxologiaShow(Sender: TObject);
    procedure bgDoxologiaCateButtonClicked(Sender: TObject; Index: Integer);
    procedure btErroClick(Sender: TObject);
    procedure move_MouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure move_MouseMove(Sender: TObject; Shift: TShiftState; X,
      Y: Integer);
    procedure move_MouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure PanelColorClick(Sender: TObject);
    procedure tsLiturgiaShow(Sender: TObject);
    procedure carregaLiturgia(semana: Integer);
    procedure carregaItemLiturgia(item: string;ordem: Integer = 0);
    procedure apagaItemLiturgia(item: string);
    procedure salvaItensLiturgia();
    function CopyComponent(Component,AParent: TComponent; NewComponentName: String): TComponent;
    procedure lit_modItem_checkbClick(Sender: TObject);
    procedure lit_modItem_bteditClick(Sender: TObject);
    procedure lit_modItem_textoClick(Sender: TObject);
    procedure bsSkinButton34Click(Sender: TObject);
    procedure bsRibbon1Buttons5Click(Sender: TObject);
    procedure bsRibbon1Buttons0Click(Sender: TObject);
    { quick access buttons do ribbon (port de bsRibbon1.Buttons) com PopupMenu }
    procedure btRibAbasClick(Sender: TObject);
    procedure btRibFavoritosClick(Sender: TObject);
    procedure ckMusicaTituloSlideClick(Sender: TObject);
    procedure ckMusicaNumeroHinoClick(Sender: TObject);
    procedure bsSkinButton38Click(Sender: TObject);
    procedure bsSkinButton36Click(Sender: TObject);
    procedure tabLetrasChange(Sender: TObject);
    procedure ckSlideTxtFormatPersoClick(Sender: TObject);
    procedure seSorteioTempoChange(Sender: TObject);
    function diretorio(dir:string):string;
    procedure processaArquivo(arq: string; sairSeInvalido: Boolean = false);
    procedure ExportarMusicaClick(Sender: TObject);
    procedure miOpcExportar1Click(Sender: TObject);
    procedure exportarMusica(id:integer;audio:boolean;nome:string = '';ppar:string = '');
    function SegundosToTime( Segundos : Cardinal ) : String;
    procedure gravaLog(txt:string);
    procedure corFundoMusicaChangeColor(Sender: TObject);
    procedure bsSkinSpeedButton1Click(Sender: TObject);
    procedure DBGrid2KeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure DBGrid2KeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure DBGrid2CellClick(Column: TColumn);
    procedure cbFormatoChange(Sender: TObject);
    procedure tsMusicasInfantisShow(Sender: TObject);
    procedure bsSkinSpeedButton2Click(Sender: TObject);
    procedure dbctrlMusicasClick(Sender: TObject);
    procedure cbPosicaoFundoClick(Sender: TObject);
    procedure ajustaImagem(imagem:TImage;panel:TPanel;posicao:integer);
    function RemoveAcento(Str: string): string;
    procedure tsItensAgendadosShow(Sender: TObject);
    procedure bsSkinSpeedButton5Click(Sender: TObject);
    procedure btAddCategoriaAgendadosClick(Sender: TObject);
    procedure bsPngImageView13Click(Sender: TObject);
    procedure categoriasItensAgendadosClick(Sender: TObject);
    procedure dbctrlAgendadosDrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure dbctrlCategoriasItensAgendadosCellClick(Column: TColumn);
    procedure dbctrlItensAgendadosCellClick(Column: TColumn);
    procedure itensAgendadosClick(Sender: TObject);
    procedure MonthCalendar1DblClick(Sender: TObject);
    procedure CriaCalendariosAgenda;
    procedure CompactaCabecalhoCalendario(cal: TCalendar);
    procedure Panel36Resize(Sender: TObject);
    procedure HojeAgendaClick(Sender: TObject);
    procedure CompactaAgendaAsync(Data: PtrInt);
    procedure bsPngImageView11Click(Sender: TObject);
    procedure bsSkinSpeedButton8Click(Sender: TObject);
    procedure removeItensAgendadosPassados();
    procedure cbRemoveItensAgendadosClick(Sender: TObject);
    procedure refreshCalendar();
    procedure copiaTextoParaSlides(texto: string; cds: TBufDataset);
    procedure copiaArquivoParaSlides(url: string; cds: TBufDataset; fechaerro: boolean = true; ListBox: TListBox = nil; editor: boolean = false);
    procedure copiaSlidesParaArquivo(url: string; cds: TBufDataset);
    function HtmlToColor(aColor: string): String;
    procedure cbAnotacoesLiturgiaClick(Sender: TObject);
    procedure RichEdit1Exit(Sender: TObject);
    procedure RichEdit1KeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure RichEdit1MouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure TxtIComboCloseUp(Sender: TObject);
    procedure TxtIComboKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure mmPopMonitorClick(Sender: TObject);
    procedure identifica_monitores(Sender: TObject);
    function lista_monitores(): TMonitorInfoArray;
    procedure carrega_monitores();
    procedure ppVideosOnPersoPopup(Sender: TObject);
    procedure bsPopupMenuFavoritosPopup(Sender: TObject);
    procedure carregaComboFormatoTempo(combo:TComboBox;formato:string);
    function openDialog(tipo:string = '';filtros:string = '';ppar:string = '';multiplos:boolean = False;diretorio_inicial:string = '';titulo_dialog: string = '';nome_arquivo:string = ''):string;
    function saveDialog(tipo:string = '';filtros:string = '';ppar:string = '';diretorio_inicial:string = '';titulo_dialog: string = '';nome_arquivo:string = ''):string;
    procedure bsSkinButton43Click(Sender: TObject);
    procedure bsAppMenu1Items7Click(Sender: TObject);
    procedure btExecSQLClick(Sender: TObject);
    procedure mmBDKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure cbEscSBRelogioFuncClick(Sender: TObject);
    procedure cbEscSBZerarTempoClick(Sender: TObject);
    procedure escSBTempo();
    procedure DBCtrlGridBibliaLivroClick(Sender: TObject);
    procedure carregaBiblia(tipo:string);
    procedure DBCtrlGridBibliaCapituloClick(Sender: TObject);
    procedure DBCtrlGridBibliaVersiculoClick(Sender: TObject);
    procedure busBibliaVersiculoChange(Sender: TObject);
    function GetStrNumber2(const S: string): string;
    function primeiroIntervaloNum(S: string): string;
    function geraIntervaloNum(S: string): string;
    function formataIntervaloNum(S: string): string;
    function maiorLista(L: string): string;
    function menorLista(L: string): string;
    procedure DBCtrlGridBibliaHistoricoClick(Sender: TObject);
    procedure bsSkinButton20Click(Sender: TObject);
    procedure pnlBibliaHistoricoClose(Sender: TObject);
    procedure ajustaTexto(pagina:string;areaExpandida: Boolean = false);
    procedure AjustaGradeBiblia;
    procedure BibliaGradeResize(Sender: TObject);
    procedure GridPanel74Resize(Sender: TObject);
    procedure GarantePreviaBiblia;
    procedure CriaBarraGrade(g: TDBCardGrid);
    procedure btLimparClick(Sender: TObject);
    procedure busBibliaVersiculoKeyPress(Sender: TObject; var Key: Char);
    procedure btBibVersAntClick(Sender: TObject);
    procedure btBibVersSegClick(Sender: TObject);
    procedure btBibLocalizaClick(Sender: TObject);
    procedure txtBibLocalizaKeyPress(Sender: TObject; var Key: Char);
    procedure dblBibVersao2Click(Sender: TObject);
    procedure dblBibVersao2Change(Sender: TObject);
    procedure AjustaLarguraVersao(cb: TDBLookupComboBox);
    procedure DBCtrlGridBibliaBuscaClick(Sender: TObject);
    procedure btLimparBBuscaClick(Sender: TObject);
    procedure btBibBusVersSegClick(Sender: TObject);
    procedure btBibBusVersAntClick(Sender: TObject);
    procedure ckgFiltrosClick(Sender: TObject);
    procedure aSort(var Vetor: Array of Integer);
    procedure atualizaIgnoreAlbum();
    procedure gridAlbAtDblClick(Sender: TObject);
    procedure gridAlbInatDblClick(Sender: TObject);
    procedure GridPanel7Resize(Sender: TObject);
    procedure MoveAlbunsSelecionados(gDB: TDBGrid; desativar: Boolean);
    procedure bsSkinButton21Click(Sender: TObject);
    function FileSize(const FileName: string): Int64;
    procedure corTituloMusicaChangeColor(Sender: TObject);
    procedure corTextoMusicaChangeColor(Sender: TObject);
    procedure corTextoAuxMusicaChangeColor(Sender: TObject);
    procedure ckMusicaFundoTransparenteClick(Sender: TObject);
    procedure seTamanhoTituloChange(Sender: TObject);
    procedure seTamanhoTextoChange(Sender: TObject);
    procedure seTamanhoTextoAuxChange(Sender: TObject);
    procedure imgFundoMusicaEnter(Sender: TObject);
    procedure imgFundoMusicaExit(Sender: TObject);
    procedure posicaoFundoClick(Sender: TObject);
    procedure corTextoRepetidoChangeColor(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure getClipboard();
    procedure btPersoClipBoardClick(Sender: TObject);
    procedure ckFadeFormClick(Sender: TObject);
    function RecursiveDelete(FullPath: String;nivel: integer = 0): Boolean;
    procedure btLitClipBoardClick(Sender: TObject);
    procedure cbBloqItensClick(Sender: TObject);
    procedure cbLayoutChange(Sender: TObject);
    procedure ckSlideImgFormatPersoClick(Sender: TObject);
    procedure bsSkinButton2Click(Sender: TObject);
    procedure DBCtrlGridBibliaLivroPaintPanel(DBCtrlGrid: TDBCardGrid;
      Index: Integer; Cnvs: TCanvas; ClRect: TRect);
    procedure DBCtrlGridBibliaCapituloPaintPanel(DBCtrlGrid: TDBCardGrid;
      Index: Integer; Cnvs: TCanvas; ClRect: TRect);
    procedure DBCtrlGridBibliaVersiculoPaintPanel(DBCtrlGrid: TDBCardGrid;
      Index: Integer; Cnvs: TCanvas; ClRect: TRect);
    procedure DBCtrlGridBibliaHistoricoPaintPanel(DBCtrlGrid: TDBCardGrid;
      Index: Integer; Cnvs: TCanvas; ClRect: TRect);
    procedure DBCtrlGridBibliaBuscaPaintPanel(DBCtrlGrid: TDBCardGrid;
      Index: Integer; Cnvs: TCanvas; ClRect: TRect);
    procedure bsAppMenu1Click(Sender: TObject);
    procedure bsAppMenu1Items1Click(Sender: TObject);
    procedure ReaplicaCoresFixas(W: TWinControl);
    procedure AplicaTema(idx: Integer);
    procedure AplicaTemaPagina;
    procedure AplicaTemaJanela;
    procedure CriaGlyphMenuApp;
    procedure CriaAbasRibbon;
    procedure AjustaTextosCortados;
    procedure QuebraLegendasRibbon;
    procedure AplicaGradesDelphi;
    procedure AjustaPaineisFormatar;
    procedure AlinhaAtalhosRibbon;
    procedure CriaAbasConteudo;
    procedure PageControl1MudouAba(Sender: TObject);
    procedure RestauraAbaFrente(Data: PtrInt);
    procedure LigaPaineisDaJuncao(W: TWinControl; nivel: Integer);
    procedure LigaGradeLista(g: TDBGrid);
    procedure GradeListaRoda(Sender: TObject; Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean);
    procedure PainelDaJuncaoPaint(Sender: TObject);
    procedure AbaConteudoPaint(Sender: TObject);
    procedure AbaConteudoMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; MX, MY: Integer);
    procedure AbaConteudoMouseMove(Sender: TObject; Shift: TShiftState; MX, MY: Integer);
    procedure AbaConteudoMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; MX, MY: Integer);
    procedure AbaConteudoMouseLeave(Sender: TObject);
    function AbaConteudoNoPonto(MX, MY: Integer; out noX: Boolean): TTabSheet;
    procedure RealcaAbaConteudo(pg: TTabSheet; noX: Boolean);
    procedure CriaBarraLetras;
    procedure LetrasPaint(Sender: TObject);
    procedure LetrasMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; MX, MY: Integer);
    procedure LetrasMouseMove(Sender: TObject; Shift: TShiftState; MX, MY: Integer);
    procedure LetrasMouseLeave(Sender: TObject);
    function LetraNoPonto(MX: Integer): Integer;
    procedure LetraRetangulo(i: Integer; out r: TRect);
    procedure MolduraLetrasPaint(Sender: TObject);
    function CorContornoAba(cPag: TColor): TColor;
    procedure EstilizaBotoesOnline;
    function AbaConteudoLargura(pg: TTabSheet): Integer;
    procedure OrganizaAbasConteudo;
    procedure AjustaAlturaAbas;
    procedure AbaConteudoResize(Sender: TObject);
    procedure FechaAbaConteudo(pg: TTabSheet);
    procedure AjustaPaginaSobre;
    procedure gpSobreResize(Sender: TObject);
    procedure gradeCartoesResize(Sender: TObject);
    procedure CarregaIconesCartoes;
    procedure bsAppMenu1ChangePage(Sender: TObject);
    procedure btAppMenuClick(Sender: TObject);
    procedure btAppMenuVoltarClick(Sender: TObject);
    procedure btAppMenuItemClick(Sender: TObject);
    procedure btAppMenuItemEnter(Sender: TObject);
    procedure btAppMenuItemLeave(Sender: TObject);
    procedure pbPlayerMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure btplPlayClick(Sender: TObject);
    procedure btplPauseClick(Sender: TObject);
    procedure btplFecharClick(Sender: TObject);
    procedure pnlPlayerResize(Sender: TObject);
    procedure GridPanel84Resize(Sender: TObject);
    procedure txtBibLocalizaResize(Sender: TObject);
    procedure txtHinoResize(Sender: TObject);
    procedure LinhasResize(Sender: TObject);
    procedure AjustaNomesSorteio;
    procedure OrganizaLinhasAsync(Data: PtrInt);
    procedure AbaLinhasShow(Sender: TObject);
    procedure sbPlayerAreaExtendidaChange(Sender: TObject);
    procedure ckPlayerTelaCheiaClick(Sender: TObject);
    procedure ckPlayerVideoClick(Sender: TObject);
    procedure ckPlayerAudioClick(Sender: TObject);
    procedure bsSkinSpeedButton6Click(Sender: TObject);
    procedure dblBibVersaoClick(Sender: TObject);
    procedure dblBibVersaoChange(Sender: TObject);
    procedure busBibliaLivroChange(Sender: TObject);
    procedure busBibliaLivroExit(Sender: TObject);
    procedure busBibliaCapituloExit(Sender: TObject);
    procedure busBibliaCapituloChange(Sender: TObject);
    procedure bsSkinTabSheet5Show(Sender: TObject);
    procedure opcCronoCTempoClick(Sender: TObject);
    procedure meESDuracaoChange(Sender: TObject);
    procedure bsAddTClick(Sender: TObject);
    procedure ckMesmaJanelaClick(Sender: TObject);
    procedure sbAlinhMusicaChange(Sender: TObject);
    procedure cbRelogioAlinhamentoChange(Sender: TObject);
    procedure bsAppMenu1Items10Click(Sender: TObject);
    procedure bsAppMenu1Items3Click(Sender: TObject);
    procedure ckMusicaTopoClick(Sender: TObject);
    procedure spServerClick(Sender: TObject);
    procedure ckMusicaRetornoClick(Sender: TObject);
    procedure sbMusicaRetornoAreaExtendidaChange(Sender: TObject);
    function GetIP(): string;
    procedure Button2Click(Sender: TObject);
    procedure monitores(padrao: integer = -1);
    procedure monitor_bt_label(botao: Buttons.TSpeedButton);
    function monitor_tp_config(botao: Buttons.TSpeedButton):string;
    procedure sbMusicaOperadorAreaExtendidaChange(Sender: TObject);
    procedure ckFundoTransparenteClick(Sender: TObject);
    procedure btAbreHinosNClick(Sender: TObject);
    procedure tsHinarioNShow(Sender: TObject);
    procedure txtHinoNKeyPress(Sender: TObject; var Key: Char);
    procedure txtHinoNChange(Sender: TObject);
    procedure DBGrid1NDblClick(Sender: TObject);
    procedure bsSkinSpeedButton13NClick(Sender: TObject);
    procedure bsSkinSpeedButton3NClick(Sender: TObject);
    procedure bsSkinSpeedButton6NClick(Sender: TObject);
    procedure btHinoSlideMusicaNClick(Sender: TObject);
    procedure bsSkinSpeedButton12NClick(Sender: TObject);
    procedure bsSkinButton44Click(Sender: TObject);
    procedure bsSkinButton45Click(Sender: TObject);
    procedure bsSkinButton46Click(Sender: TObject);
    function monitorInfo(index: integer): TMonitorInfo;
    //Monitor configurado (1, 2, 3... como aparece para o usuario) -> indice
    //em monitorInfo; inexistente ou invalido -> monitor principal
    function IndiceMonitor(cfg: Integer): Integer;
    function MonitorExiste(cfg: Integer): Boolean;
    procedure importColetaneasPerso();
    procedure ckgColetaneasClick(Sender: TObject);
    procedure ckgColetaneasItemClick(Sender: TObject; Index: Integer);
    procedure ckgFiltrosItemClick(Sender: TObject; Index: Integer);
    function arquivoCodificado(arq: string): TStringList;
    procedure bsknbtn1Click(Sender: TObject);
    procedure bsSkinSpeedButton7Click(Sender: TObject);
    procedure ckSlideFormatPersoExtClick(Sender: TObject);
    procedure bsSkinButton47Click(Sender: TObject);
    procedure seTamanhoTextoRetornoChange(Sender: TObject);
    function removeTagsHTML(texto: string): string;
    procedure SaveBase64ImageToFile(const Base64String, FilePath: string);
    function ExtractBase64Data(const Base64String: string): string;
    procedure RestartApplication;
  private
    { Private declarations }
    //Add-ons do BASS ja carregados? Ver carregaPluginsBass
    plugins_bass_carregados: Boolean;
    bass_player: HSTREAM;
    //Audio da Escola Sabatina (tocaAudioES/paraAudioES)
    bass_escsb: HSTREAM;
    arquivo_escsb: string;
    move_x,move_y:integer;
    move_panel: TPanel;
    move: Boolean;
    FLogChamadas: Integer;  // contador para checagem de truncamento do louvorja.log
    arquivo_recebido: string;  // caminho enviado por outra instância (WM_COPYDATA)
    FColetItemIndex: Integer;  // equivale a ckgColetaneas.ItemIndex do Delphi (ultimo checkbox clicado, -1 = nenhum)
    {$IFNDEF MSWINDOWS}
    //usado porque a janela e frameless e os botoes sao os controles reais.
    FGlyphMaximizado: Char;
    //Maximize/restaurar manuais da janela frameless: no Qt6, WindowState em
    //janela sem decoracao e aplicado de forma assincrona e a geometria nao
    //segue a tempo (a borda/recriacao do handle zera o estado). Por isso a
    //geometria e controlada via SetBounds (sincrono e confiavel).
    FMaximizado: Boolean;
    FBoundsRestore: TRect; // bounds antes de maximizar (restaurar volta p/ aqui)
    //Arestas de redimensionamento (5px) para a janela frameless no Qt6.
    FResizeEdges: array[0..3] of TArestaResize; // top, right, bottom, left
    {$ENDIF}

    { Menu do programa (port do bsAppMenu1: TbsAppMenu):
      os 11 itens da coluna esquerda viram panels criados em runtime
      (no Delphi eram a colecao Items pintada pelo controle). }
    FAppMenuItens: array[0..10] of TPanel;
    FTimerFocoLista: TTimer; //devolve o foco a lista apos fechar o slide
    FCbTema: TComboBox;       //Opcoes > Tema da interface
    FCarregandoTema: Boolean;
    FGradeVideos: TGradeVideos; //Coletanea On-line > Videos (cartoes com miniatura)
    { Filtro das Coletaneas Personalizadas. O interpretador de Filter do
      TBufDataset nao conhece LIKE nem "<>" com numero (no Delphi o
      TClientDataSet conhecia): a busca e a checagem de nome repetido davam
      EDatabaseError. O criterio fica em Pascal (OnFilterRecord). }
    FFiltroColetModo: Integer;   //1 = busca por parte do nome; 2 = nome repetido
    FFiltroColetNome, FFiltroColetID: string;
    //Atualizacao do catalogo on-line em segundo plano (uBaixaCatalogo)
    FBaixaCatalogo: TBaixaCatalogo;
    FCatalogoPendente: Boolean;     //pedido diferente feito durante o download
    FCatalogoPendTipo, FCatalogoPendId: string;
    FCaptionsCatalogo: array[0..3] of string;
    FAppMenuLbls: array[0..10] of TLabel;
    FAppMenuPaginas: array[0..10] of TTabSheet;
    FAppMenuItem: Integer;
    procedure CatalogoBaixado(Data: PtrInt);
    procedure IndicaAtualizacaoCatalogo(const p: string; ativo: Boolean);
    {$IFNDEF MSWINDOWS}
    //Aplica maximize (True) ou restaura (False) via SetBounds na area de trabalho.
    procedure AplicaMaximizeFrameless(valor: Boolean);
    {$ENDIF}
    //Estado "maximizado" da janela (plataforma-correto: WindowState no Windows,
    //flag manual no Qt6). Usado por todos os leitores de estado.
    function EstaMaximizado: Boolean;
    procedure CriaAppMenuItens;
    //Coluna do menu do programa: largura pelo texto mais longo; paginas
    //logo depois da coluna
    procedure OrganizaAppMenu;
    procedure EscondeAppMenu;
    {$IFNDEF MSWINDOWS}
    //Desenha o glyph de um controle de janela (min/max/restore/close) direto
    //no TSpeedButton - o port nao tem DM.ico_janela, entao Images=nil.
    procedure DesenhaGlyphJanela(btn: TSpeedButton; tipo: Char);
    //Arestas de redimensionamento da janela frameless (Qt6 nativo).
    procedure CriaArestasRedimensionamento;
    procedure AtualizaArestasRedimensionamento;
    procedure IniciaRedimensionamento(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    {$ENDIF}
    function ItemIndexDaPaginaAtiva: Integer;
    procedure AplicaCorAppMenuItem(idx: Integer);

    { Port: TEdit e TFileNameEdit nao tem ancestral comum com Text;
      o nucleo de verificaURL opera sobre a string do "flag" I/E }
    function verificaURLBase(const url: string; var flag: string; reverso: Boolean): string;

    const
      VERSAO_MIN_BD: integer = 140;
      fonte: string = 'Arial Rounded MT Bold';
      //Pixels por "linha" ao rolar um TScrollBox com a roda do mouse
      ALTURA_LINHA_ROLAGEM: integer = 24;

    //Permite arrastar form via Panel
    {$IFDEF MSWINDOWS}
    procedure WMNCHitTest(var Msg: TWMNCHitTest); message WM_NCHITTEST;
    {$ENDIF}

    //Define tamanho da tel maximizada (evita que form fique embaixo da barra de tarefas)
    {$IFDEF MSWINDOWS}
    procedure WMGetMinmaxInfo(var Msg: TWMGetMinmaxInfo); message WM_GETMINMAXINFO;
    {$ENDIF}

    //Aceita arquivos arrastados do Windows Explorer (drop na aba Liturgia)
    {$IFDEF MSWINDOWS}
    procedure WMDropFiles(var Msg: TWMDropFiles); message WM_DROPFILES;
    {$ELSE}
    procedure FormDropFiles(Sender: TObject; const FileNames: array of string);
    procedure AbreArquivosSoltos(Data: PtrInt);
    {$ENDIF}
    function ArquivoConfigJA: string;
    procedure MostraArquivoDesenvolvedor(memo: TMemo; const arquivo: string);
    procedure AbreArquivoDesenvolvedor(const arquivo: string);
    procedure CarregaXMLUsuario(ds: TBufDataset; const nomeArq, descricao, indice: string);
    procedure bsFavoritosShow(Sender: TObject);


    //Atende o pedido de outra instância para trazer esta janela para frente
    {$IFDEF MSWINDOWS}
    procedure WndProc(var Message: TMessage); override;
    {$ELSE}
    procedure WndProc(var Message: TLMessage); override;
    {$ENDIF}

    //Define as ações para quando perder ou receber o foco
    procedure ApplicationDeactivate(Sender: TObject);
    procedure ApplicationActivate(Sender: TObject);

    //Entrega a roda do mouse ao controle sob o cursor, não ao que tem foco.
    //True quando a rolagem foi resolvida e a mensagem não deve seguir adiante.
    {$IFDEF MSWINDOWS}
    function TrataRodaMouse(const Msg: TMsg): Boolean;
    {$ENDIF}
    procedure InstalaGanchoRoda;
    procedure RemoveGanchoRoda;
    procedure ForceDirectoriesRecursive(const Path: string);

    //As listas de livros e capítulos são desenhadas em colunas. Quando o total
    //de itens não fecha a última coluna, o fim da rolagem embaralha a ordem
    //visual. Completa a consulta com registros vazios até fechar a coluna.
    procedure completaColunasGrade(q: TSQLQuery; grade: TDBCardGrid;
      const campoChave: string);
    //True quando o registro atual é um desses registros de preenchimento,
    //que não corresponde a item nenhum
    function registroEmBranco(q: TSQLQuery; const campoChave: string): Boolean;

    procedure completaColunasCapitulos;
    function capituloEmBranco: Boolean;
    procedure completaColunasLivros;
    function livroEmBranco: Boolean;

    //Helpers internos para acesso ao liturgia.ja (UTF-8 garantido + migração on-demand)
    function caminhoLiturgia: string;
    procedure garanteUtf8Liturgia;
    function abreIniLiturgia: TMemIniFile;
    //Liturgia em JSON (port do PR #47 do Delphi): liturgia.json no dir_dados,
    //quando existe, tem precedencia sobre o liturgia.ja. Ver uLiturgia.
    function dataDoDiaLiturgia(const diaSemana: string): TDateTime;
    function caminhoLiturgiaJson: string;
    function leTextoDeArquivo(const caminho: string): string;
    function leLiturgiaJson: TLiturgiaArq;
    procedure gravaLiturgiaJson(doc: TLiturgiaArq);
    procedure importaArquivoLiturgia;
    procedure exportaArquivoLiturgia;

  private
    //Guia Avulsa e pacotes .llja (port do PR #47 do Delphi). Ver uLiturgiaLlja.
    //Pacote .llja aberto de fora nesta sessao. Vazio = a guia Avulsa mostra
    //o pacote guardado.
    lljaSessao: string;
    //Trava contra reentrada: a sincronizacao grava a liturgia, e gravar a
    //liturgia pede sincronizacao.
    sincronizandoAvulsa: Boolean;
    //Ha um pedido de sincronizacao na fila (QueueAsyncCall).
    avulsaPendente: Boolean;
    //Ja avisou nesta sessao que o pacote da Avulsa nao pode ser gravado.
    avisouFalhaAvulsa: Boolean;
    //CACHE DE LEITURA da liturgia (oficial, a4e5e52). Ver liturgiaParaLeitura:
    //o documento fica aqui enquanto o selo do arquivo nao muda, e quem le NAO
    //libera.
    FLitCache: TMemIniFile;
    FLitSelo: string;
    //Os componentes-modelo do item de liturgia ja serializados, um
    //TMemoryStream por nome de modelo. Ver fluxoDoModelo.
    FModelosClonados: TStringList;
    //O itensAgendados.xml ja foi lido nesta montagem da lista? Sem isto ele
    //era carregado uma vez POR ITEM agendado.
    agendadosLidosNestaCarga: Boolean;
    //Paineis que o apagaItemLiturgia escondeu; a montagem seguinte os
    //destroi. Ver o carregaLiturgia.
    FPaineisApagados: TStringList;
    function liturgiaParaLeitura: TMemIniFile;
    procedure invalidaCacheLiturgia;
    function seloLiturgia: string;
    function fluxoDoModelo(Component: TComponent): TMemoryStream;
    function textoDoItemAgendado(const item: string): string;
    procedure pintaMarcacaoItemLiturgia(panel: TPanel; titulo, subtitulo: TLabel;
      marcado: Boolean);
    function diaLiturgiaAberto: Integer;
    function pastaLiturgiasLlja: string;
    function caminhoLljaAvulsa: string;
    function pastaExtracaoAvulsa: string;
    function pastaArquivosAvulsa: string;
    function pacoteAvulsaAtivo: string;
    function avulsaTemConteudo: Boolean;
    procedure limpaExtracaoAvulsa;
    procedure limpaDiaAvulsa;
    procedure garanteArquivosAvulsa;
    procedure carregaPacoteAvulsa(const origem: string; sessao: Boolean);
    procedure pedeSincronizaAvulsa;
    procedure SincronizaAvulsaAsync(Data: PtrInt);
    procedure encerraSincronizaAvulsa;
    procedure sincronizaAvulsaNoPacote(atualizaTela: Boolean = True);
    function caminhoAbsolutoItemLiturgia(const dir, dirInfo: string): string;
    procedure converteItemAgendadoParaArquivo(it: TItemTroca; dia: Integer;
      avisos: TStringList);
    function confirmaExportacaoLlja(avisos, pastas, semArquivo: TStringList): Boolean;
    function exportaLiturgiaLlja(dia: Integer): Boolean;
    function importaLiturgiaLlja: Boolean;

  private
    //Tecla do controle remoto (ver TeclaRemota): janela que o FormKeyUp
    //deve tratar como ativa enquanto a tecla e processada. nil = foco real.
    FFormaRemota: TCustomForm;
    function FormAtiva: TCustomForm;
    function EstaAtiva(f: TCustomForm): Boolean;
    function ControleLivre: Boolean;
  private
    //Esc que respondeu uma pergunta da abertura da musica (ver
    //descartaEscDaPergunta)
    FEscDaPergunta: Boolean;
    procedure descartaEscDaPergunta;
    procedure EscPressionado(Sender: TObject; var Key: Word;
      Shift: TShiftState);
  private
    procedure FiltraColetPerso(DataSet: TDataSet; var Accept: Boolean);
  public
    //Tecla vinda do controle remoto / API (/api/keyboard): tratada como se
    //tivesse sido digitada na projecao aberta (ou na janela principal)
    procedure TeclaRemota(tecla: Word);
    procedure abreLljaExterno(const arq: string);
    //Usados pelo fmLiturgia (a guia Avulsa so aceita arquivos).
    function pastaInicialSeletorLiturgia: string;
    function liturgiaAvulsaAberta: Boolean;
  private
    //Barra das Anotacoes sendo ajustada ao texto: os OnChange da fonte e do
    //tamanho nao podem reaplicar o valor na selecao
    FSincronizandoAnotacoes: Boolean;
    //Editor rico do botao/campo da barra (pela Tag): RichEdit0 (Texto
    //Interativo) ou RichEdit1 (Anotacoes da Liturgia)
    FMemoRico: TMemo;
    //Último tempo exibido no painel do player (AtualizaTempoPlayer)
    FTempoPlayerPos, FTempoPlayerTot: Integer;
    //Duração vista por último, desde quando, e quantas vezes mudou (a que
    //cresce sozinha é de transmissão ao vivo)
    FTempoPlayerDur: Double;
    FTempoPlayerDurDesde: QWord;
    FTempoPlayerMudancas: Integer;
    //Paineis de duas linhas ajustados à altura dos campos (OrganizaLinhas)
    FLinhas: array of TLinhasPainel;
    FLinhasNaFila: Boolean;
    FCalAgenda: array of TCalendar;
    FHojeAgenda: TLabel;
    FCabAgendaCompacto: Boolean;
    FCalAgendaMin: Integer;
    FTituloBarra: string;
    procedure RegistraLinhas(p: TWinControl; const l1, l2: array of TControl);
    procedure RegistraLinhasRibbon;
    procedure MargemGruposKvantum;
    procedure OrganizaLinhas(const e: TLinhasPainel);
    function AnotacaoRica(Sender: TObject): Boolean;
    procedure SincronizaBarraAnotacoes;
    procedure VoltaFocoEditorRico(Data: PtrInt);
    function EntraCampoArquivo(Sender: TObject): Boolean;
    procedure SaiCampoArquivo(Sender: TObject; semFoco: Boolean);
    function arqAnotacoesLiturgia(const dia: string): string;
    function DigitandoTexto: Boolean;
  public
    { Public declarations }
    dir_dados: string;
    dir_temp: string;
    dir_config: string;
    url_params: string;
    api_token: string;

    carrega_opc: Boolean;

    //Quem o painel pnlPlayer está controlando: 'MCI' para arquivo local,
    //'YOUTUBE' para vídeo online, vazio quando o painel está escondido.
    //Sem isso os botões mandariam comando para o MediaPlayer1 mesmo com um
    //vídeo do YouTube na tela.
    origemPlayer: string;

    vSorteioAnimFim, vSorteioAnimFimNM: TDateTime;
    tCrono: TDateTime;
    tCronoOld: TDateTime;
    tCronoT: TDateTime;

    tEscSBCrono: TDateTime;

    buffer: integer;
    botao_trmenu: Buttons.TSpeedButton;


    TITULO: PChar;
    arq_liturgia: string;
    FLitClipboard: TStringList;
    FArquivosSoltos: TStringList; { arquivos soltos na Liturgia, abertos por AbreArquivosSoltos }
    FPersoCarregadas: Boolean;    { coletaneasUsuario.xml ja lido (CarregaXMLUsuario) }
    FFavoritosCarregados: Boolean; { favoritos.xml ja lido (carregaFavoritos) }
    FLitClipboardSemana: Integer;
    senha_bd: string;

    externo: Boolean;

    //Garante que a janela esteja maximizada de fato (geometria cheia), usado no
    //arranque apos o Show - o maximize pre-Show nao sobrevive a criacao do
    //handle no Qt6. Idempotente: preserva o tamanho "restaurar" existente.
    procedure GaranteMaximizada;
    //Depois do arranque, ja com o laco de mensagens rodando: garante a
    //janela principal visivel, opaca, na area util e na frente
    procedure GaranteJanelaVisivel(Data: PtrInt);
    procedure TimerJanelaTimer(Sender: TObject);
    procedure AplicaGeometria(const r: TRect);

    //Seleciona item do menu do programa (equivalente a TbsAppMenu.ItemIndex;
    //o Delphi expoe ItemIndex publico - fmIniciando usa no arranque).
    procedure SelecionaAppMenuItem(idx: Integer);

    //Abre/posiciona o menu do programa no item indicado (-1 = item atual).
    procedure MostraAppMenu(itemIndex: Integer);

    //Diagnostico de posicionamento/pintura do btAppMenu (LOUVORJA_DEBUGZ=1).
    procedure DumpAppButtonInfo(const etiq: string);

    //Suporte a arquivos .opus (add-on do BASS)
    procedure carregaPluginsBass;
    function audioComAlternativaMp3(const caminho: string): string;
    procedure playerBass(url: string);
    procedure fechaPlayerBass;
    procedure playerBassTick(Sender: TObject);

    //Audio da Escola Sabatina (abertura, 5 minutos e 1 minuto)
    function tocaAudioES: Boolean;
    procedure paraAudioES;
    function audioESTocando: Boolean;

  end;

var
  fmIndex: TfmIndex;

  //Duração do fade das janelas, em milissegundos. É tempo de relógio: a
  //animação termina neste prazo em qualquer computador
  fade_ms: Integer = 250;

  { TEMP (validacao do port): a checagem automatica de novas versoes no
    arranque esta desligada para nao abrir o dialogo "Nova versao" a cada
    execucao. Com False o arranque ainda atualiza o rotulo de versao, exige
    o banco minimo e oferece banco novo (https_db_version), mas nao consulta
    a versao publicada do PROGRAMA (hoje um instalador .exe do Windows).
    O menu "Atualizar Coletanea" continua chamando verVersao() completo.
    Quando o port estiver validado, trocar para True. }
  VerificaNovaVersaoNoInicio: Boolean = False;

  { Port Linux: versao publicada nos Releases do GitHub (uVersaoPublicada),
    preenchida por ConsultaVersaoLinux. Ficam vazias no Windows e em falha. }
  fRelVersao, fRelUrl, fRelErro: string;

{ Descarta uma janela de projecao da musica (fMusica, fMusicaOperador,
  fMusicaRetorno) que acabou de ser fechada, liberando-a. Essas janelas so
  se escondem ao fechar (caHide) e cada abertura cria janelas novas: antes
  a referencia era so zerada e as janelas antigas (com as imagens de fundo)
  ficavam na memoria ate o fim do programa - cerca de 20 MB por musica
  aberta e fechada (medido abrindo e fechando pelo controle remoto). A
  liberacao e adiada (Application.ReleaseComponent), entao pode ser chamada
  de dentro dos eventos da propria janela. Se o fechamento foi cancelado
  (janela ainda visivel), nada muda. }
procedure DescartaForm(var f);

{$IFNDEF MSWINDOWS}
{ Aplica o icone do recurso MAINICON a uma janela (visivel na barra de
  tarefas / no alternador de janelas atraves de _NET_WM_ICON).

  O Delphi embutia o Icon.Data no form (fmMenu.dfm:17, que e byte a byte
  igual ao LouvorJA_Icon3.ico do .dproj) e a VCL o propagava para cada
  janela. A LCL/Qt6 nao implementa TWSCustomForm.SetIcon - o widgetset so
  tem AppSetIcon, que na pratica so surte efeito na primeira janela criada
  depois de Application.Initialize (o fIniciando). Pior: a janela do
  fmIndex tem o handle recriado entre o FormCreate e o Show, o que
  descarta qualquer icone aplicado antes - por isso este procedimento
  deve ser chamado sempre DEPOIS do Show. }
procedure AplicaIconeJanela(AForm: TCustomForm);
{$ENDIF}

implementation


uses
  StrUtils, Math, LCLType, LazUTF8, LConvEncoding, uApagaPasta, WSComCtrls, RegExpr, Process, uTema, uHttpClient{$IFNDEF MSWINDOWS}, uVersaoPublicada{$ENDIF}, uMensagens, uArquivosWeb, uContraste, uCamposEstilo, uRibbonRolagem,
  fmStubs, uInstanciaUnica, dmComponentes, fmTransmitir, fmIniciando, uTextoRico, URIParser,
  fmFavoritos, fmArquivosFalta, fmAtualiza, fmBuscaMusica, fmNovaVersao,
  fmMusica, fmMusicaOperador, fmMusicaRetorno, fmLetra, fmListaMusica,
  fmHelp, fmVideoOn, fmPlayer, uXMLClientDataSet, fmMonitorSorteio, fmMonitorRelogio, fmMonitorTextoInterativo, fmMonitorPainelDinamico, fmMonitorCronometro, fmMonitorCronometroCulto, fmMonitorBiblia, fmMonitorBibliaBusca, fmMonitorMenuMusicas, fmIdentificaMonitores, fmLiturgia, fmItensAgendados, fmArquivosExcesso, fmEditorSlides, fmCopiaLiturgiaDia;

procedure DescartaForm(var f);
var
  frm: TCustomForm;
begin
  frm := TCustomForm(f);
  if frm = nil then
    Exit;
  if frm.Visible then
    Exit;
  Pointer(f) := nil;
  Application.ReleaseComponent(frm);
end;

{ Luminancia aproximada (0..255) de uma cor; clDefault conta como clara. }
function Lumi(c: TColor): Integer;
var
  rgb: TColor;
begin
  if c = clDefault then Exit(255);
  rgb := ColorToRGB(c);
  Result := (Red(rgb) * 299 + Green(rgb) * 587 + Blue(rgb) * 114) div 1000;
end;

{ Texto preto sobre fundo claro, branco sobre fundo escuro (itens do menu). }
function ContrasteComFundo(c: TColor): TColor;
begin
  if Lumi(c) > 160 then Result := clBlack else Result := clWhite;
end;


var
  FCoresOrig: specialize TDictionary<Pointer, TCoresOrig>;
  FTemaIdx: Integer;
  FTemaEscuro: Boolean;
  FTemaCor, FTemaCorSel, FTemaCorEsc: TColor;
  FPgBg, FPgTexto, FComboBg, FComboTexto: TColor;
  FAbaBarra: TfmFaixaAbas;
  { rotulos de exibicao da previa da Biblia (texto ja quebrado em linhas) }
  FBibDispTxt, FBibDispInfo: TLabel;
  FTimerContraste: TTimer;
  FPnlIconeMenu, FPnlSetaVoltar: TPanel;
  FAbaRibbonAntesMenu: TTabSheet;   { aba do ribbon ao abrir o menu do programa }
  FLinhaFundoNaFila: Boolean;       { AjustaLinhaFundoAsync ja enfileirado }
  FAbaConteudo: TPaintBox;
  FRetAbas: array of TRect;      { retangulo de cada aba (por pagina) }
  FFileirasAbas: Integer = 1;
  FCorAbaAtiva: TColor = clNone; { cor com que a aba ativa foi pintada }
  FMeioAbaAtiva: Integer;        { e a coluna do meio dela }
  FAbasDesenv: TfmAbasPagina;    { abas da pagina DESENVOLVEDOR }
  FRodaResto: Integer;           { roda fracionada (touchpad) nas listas }
  { realce do mouse nas faixas desenhadas: so repinta quando o item muda }
  FHoverAba: TTabSheet;      { aba de conteudo sob o mouse }
  FHoverFechar: Boolean;     { mouse sobre o "x" dessa aba }
  FFecharApertado: TTabSheet; { "x" apertado: fecha ao soltar sobre ele }
  FBarraLetras: TPaintBox;
  FMolduraLetras: TPanel;    { quadro da lista, onde a letra ativa se abre }
  FHoverLetra: Integer = -1;
  FBotoesOnlineEstilizados: Boolean;
  { aba de conteudo que deve estar na frente (ver PageControl1MudouAba) }
  FAbaFrente: TTabSheet;
  FAbaFundo, FAbaTxt: TColor;
  FLinhaRibbon: TShape;

{$IFNDEF MSWINDOWS}
{ Compat: shims da API Win usada pelo form. Verificado no port:
  - ShellExecute abre URL via OpenURL (browser);
  - SystemParametersInfo nao e imitado: vale o do LCLIntf (roda e area util
    reais no Qt6);
  - o resto e no-op de proposito: estilo de janela (a janela e bsNone),
    versao de arquivo e fontes (fmFontes) nao tem uso fora do Windows. }
const
  SW_SHOWNORMAL = 1;
  SW_MAXIMIZE = 3;
  SPI_GETWORKAREA = $0030;
  SPI_GETWHEELSCROLLLINES = $0068;
  GWL_STYLE = -16;
  GWL_WNDPROC = -4;
  WM_COPYDATA = $004A;
  WM_SYSCOMMAND = $0112;
  WM_NCHITTEST = $0084;
  WM_GETMINMAXINFO = $0024;
  WM_DROPFILES = $0233;
  WM_MOUSEWHEEL = $020A;
  WM_NULL = $0000;
  CF_HDROP = 15;

function ShellExecute(hWnd: THandle; lpOperation, lpFile, lpParameters,
  lpDirectory: PChar; uShowCmd: Integer): Integer;
begin
  Result := 0;
  if (lpFile <> nil) and OpenURL(string(lpFile)) then
    Result := 33; { WinAPI: >= 32 = sucesso }
end;

function InternetGetConnectedState(lpdwFlags: Pointer;
  dwReserved: Cardinal): Boolean;
begin
  { Verificacao real (rota padrao + TCP com limite de tempo), ver uRede }
  Result := TemConexaoInternet;
end;

function SetWindowLong(hWnd: THandle; nIndex: Integer;
  dwNewLong: PtrInt): PtrInt;
begin
  { Port: estilo de janela do Windows (tirar WS_CAPTION). Aqui a janela ja
    e bsNone no LFM e desenha os proprios botoes; nada a fazer. }
  Result := 0;
end;

function GetWindowLong(hWnd: THandle; nIndex: Integer): PtrInt;
begin
  Result := 0;
end;

function GetWindowRect(hWnd: THandle; var lpRect: TRect): Boolean;
begin
  { LCL devolve Integer (0 = falha), nao Boolean }
  Result := LCLIntf.GetWindowRect(hWnd, lpRect) <> 0;
end;

function GetCursorPos(var lpPoint: TPoint): Boolean;
begin
  Result := LCLIntf.GetCursorPos(lpPoint);
end;

{ WinAPI GetCommandLine: montado a partir de ParamStr }
function GetCommandLine: string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to ParamCount do
  begin
    if Result <> '' then
      Result := Result + ' ';
    Result := Result + ParamStr(i);
  end;
end;

{ WinAPI CopyFile: copia bytes via TFileStream (bFailIfExists = nao sobrescrever) }
function CopyFile(lpExistingFileName, lpNewFileName: PChar;
  bFailIfExists: Boolean): Boolean;
var
  src, dst: TFileStream;
begin
  Result := False;
  if (lpExistingFileName = nil) or (lpNewFileName = nil) then
    Exit;
  if bFailIfExists and FileExists(string(lpNewFileName)) then
    Exit;
  try
    src := TFileStream.Create(string(lpExistingFileName), fmOpenRead or fmShareDenyNone);
    try
      dst := TFileStream.Create(string(lpNewFileName), fmCreate);
      try
        if src.Size > 0 then
          dst.CopyFrom(src, 0);
        Result := True;
      finally
        dst.Free;
      end;
    finally
      src.Free;
    end;
  except
    Result := False;
  end;
end;

function AddFontResource(p0: PChar): Integer;
begin
  { Port: a fonte condensada (D-DIN Condensed, pasta fontes/) e carregada
    por fmFontes.CarregaFontesEmbutidas e trocada no lugar de 'DIN Condensed'
    por SubstituiFontesAusentes; o usaFontes do Delphi nao tem o que fazer. }
  Result := 0;
end;

function RemoveFontResource(p0: PChar): Boolean;
begin
  Result := True;
end;

procedure DragAcceptFiles(hWnd: THandle; Accept: Boolean);
begin
  { No port, os arquivos soltos chegam por AllowDropFiles/OnDropFiles
    (FormDropFiles), ligados no FormCreate. }
end;

function HlinkNavigateString(punk: Pointer; wzTarget: PChar): Integer;
begin
  Result := 0;
  if (wzTarget <> nil) and OpenURL(string(wzTarget)) then
    Result := 0; { S_OK }
end;
{$ENDIF}

{$R *.lfm}

{$IFNDEF MSWINDOWS}
procedure AplicaIconeJanela(AForm: TCustomForm);
var
  icn: TIcon;
begin
  if (AForm = nil) or not AForm.HandleAllocated then Exit;
  { Icone novo a cada chamada: o handle devolvido por ReleaseHandle e de
    propriedade do widgetset e nao pode ser reaproveitado entre janelas. }
  icn := TIcon.Create;
  try
    icn.LoadFromLazarusResource('mainicon');
    if not icn.Empty then
      TQtWidget(AForm.Handle).setWindowIcon(
        TQtIcon(icn.ReleaseHandle).Handle);
  finally
    icn.Free;
  end;
end;
{$ENDIF}

{ Port: StringToColor do VCL lancava EConvertError com string vazia/corrompida.
  Com o bsSkin removido, layoutValue vem vazio -> devolve o padrao. }
function CorOu(const s: string; def: TColor): TColor;
begin
  if Trim(s) = '' then
    Exit(def);
  try
    Result := StringToColor(s);
  except
    Result := def;
  end;
end;

{ Port FPC: le um arquivo inteiro em TBytes (usado no lugar do metodo Read
  de arquivo-zip do Delphi, que lia uma entrada na memoria). }
function LerBytesArquivo(const arq: string): TBytes;
var
  fs: TFileStream;
begin
  SetLength(Result, 0);
  if not FileExists(arq) then
    Exit;
  fs := TFileStream.Create(arq, fmOpenRead or fmShareDenyWrite);
  try
    SetLength(Result, fs.Size);
    if fs.Size > 0 then
      fs.ReadBuffer(Result[0], fs.Size);
  finally
    fs.Free;
  end;
end;


const
  //Página de download do codec pack que o player interno (MCI) exige para
  //vídeo. Aponta para a página, não para o instalador: o nome do arquivo muda
  //a cada versão lançada.
  URL_CODECS = 'https://codecguide.com/download_k-lite_codec_pack_full.htm';


Function TfmIndex.VersaoExe: String;
{$IFDEF MSWINDOWS}
type
  PFFI = ^vs_FixedFileInfo;
var
  F : PFFI;
  { Port FPC: Handle/Buffer sombreiam propriedades herdadas }
  hArqInfo : Dword;
  Len : Longint;
  Data : Pchar;
  pInfo : Pointer;
  Tamanho : Dword;
  Parquivo: Pchar;
  Arquivo : String;
begin
  Arquivo := Application.ExeName;
  Parquivo := StrAlloc(Length(Arquivo) + 1);
  StrPcopy(Parquivo, Arquivo);
  Len := GetFileVersionInfoSize(Parquivo, hArqInfo);
  Result := '';
  if Len > 0 then
  begin
    Data:=StrAlloc(Len+1);
    if GetFileVersionInfo(Parquivo,hArqInfo,Len,Data) then
    begin
      VerQueryValue(Data, '\',pInfo,Tamanho);
      F := PFFI(pInfo);
      Result := Format('%d.%d.%d.%d',
        [HiWord(F^.dwFileVersionMs),
        LoWord(F^.dwFileVersionMs),
        HiWord(F^.dwFileVersionLs),
        Loword(F^.dwFileVersionLs)]
      );
    end;
    StrDispose(Data);
  end;
  StrDispose(Parquivo);
end;
{$ELSE}
begin
  { No Delphi o Windows le FileVersion do recurso VERSIONINFO do .exe
    (versao exibida no Delphi: 27.2.<build>). Fora do Windows
    nao ha como ler esse recurso de volta, entao a versao vem de uma constante
    espelhando o FileVersion do .dproj do oficial (27.2.0.0 desde 39213cc;
    ao atualizar, conferir tambem o VERSION do install.sh). Sem isto o programa nascia como "0.0.0.0", o que
    quebrava tres coisas de uma vez:
      - a barra de status mostrava "0.0.<bd>" em vez de "27.2.<bd>";
      - TfmIndex.verVersao comparava 0.0 com a versao publicada na web (27.x)
        e SEMPRE achava que havia nova versao, abrindo o dialogo a cada
        inicio;
      - o servidor recebeia versao_exe=0.0.0.0. }
  Result := '27.2.0.0';
end;
{$ENDIF}

{ TClientDataSet.EmptyDataSet (Delphi) nao existe em TBufDataset: fechar e
  reabrir zera os registros mantidos em memoria. }
procedure EsvaziaDataset(ds: TDataSet);
begin
  ds.Close;
  ds.Open;
end;

{ TFile.AppendAllText (System.IOUtils) nao existe em FPC: anexa os bytes
  UTF-8 no fim do arquivo, criando-o se ainda nao existir. }
procedure AnexarTextoUtf8(const caminho, texto: string);
var
  fs: TFileStream;
  bytes: RawByteString;
begin
  bytes := UTF8Encode(texto);
  if (bytes = '') then Exit;

  if FileExists(caminho) then
    fs := TFileStream.Create(caminho, fmOpenReadWrite or fmShareDenyNone)
  else
    fs := TFileStream.Create(caminho, fmCreate);
  try
    fs.Seek(0, soEnd);
    fs.WriteBuffer(bytes[1], Length(bytes));
  finally
    fs.Free;
  end;
end;

{ MoveFileEx(..., MOVEFILE_REPLACE_EXISTING): no POSIX rename() ja sobrescreve
  o destino atomicamente, que e o comportamento exigido aqui. }
function SubstituiArquivo(const origem, destino: string): Boolean;
{$IFDEF MSWINDOWS}
begin
  Result := MoveFileEx(PChar(origem), PChar(destino), MOVEFILE_REPLACE_EXISTING);
end;
{$ELSE}
begin
  Result := RenameFile(origem, destino);
end;
{$ENDIF}

{ TfmColorButton: o TbsSkinColorButton abria um seletor de cor e mostrava a
  cor escolhida numa faixa sob o icone. Sem OnChangeColor ligado o botao fica
  como antes (so o icone). }
procedure TfmColorButton.SetColorValue(AValue: TColor);
begin
  if FColorValue = AValue then
    Exit;
  FColorValue := AValue;
  if Assigned(FOnChangeColor) then
    Invalidate;
end;

{ Botao de cor do skin do Delphi ('toolmenubutton'): barra de 8 px com a cor
  e uma seta a direita, plano; com o mouse em cima ganha um fundo. }
procedure TfmColorButton.PintaBarra;
var
  fundo, cor: TColor;
  y, x: Integer;

  procedure Seta;
  var
    i, xs: Integer;
  begin
    Canvas.Pen.Color := MisturaCor(fundo, CorTextoSobre(fundo), 60);
    xs := Width - 8;
    for i := 0 to 2 do
      Canvas.Line(xs - 3 + i, y + 3 + i, xs + 3 - i, y + 3 + i);
  end;

begin
  fundo := Parent.Color;
  if fundo = clDefault then
    fundo := clBtnFace;
  fundo := ColorToRGB(fundo);
  Canvas.Brush.Style := bsSolid;
  if FState in [bsHot, bsDown] then
  begin
    fundo := MisturaCor(fundo, CorTextoSobre(fundo), 10);
    Canvas.Brush.Color := fundo;
    Canvas.FillRect(0, 0, Width, Height);
  end;
  cor := FColorValue;
  if cor = clNone then
    cor := clWhite;
  if (Images <> nil) and (ImageIndex >= 0) then
  begin
    { com icone (letra "A"): a cor vira um sublinhado de 3 px sob ele }
    x := (Width - 10 - Images.Width) div 2;
    y := (Height - Images.Height - 1) div 2;
    Images.Draw(Canvas, x, y, ImageIndex);
    Canvas.Brush.Color := ColorToRGB(cor);
    Canvas.FillRect(x, y + Images.Height - 2, x + Images.Width, y + Images.Height + 1);
    y := (Height - 8) div 2;
    Seta;
    Exit;
  end;
  y := (Height - 8) div 2;
  Canvas.Brush.Color := ColorToRGB(cor);
  Canvas.FillRect(5, y, Width - 14, y + 8);
  { cor igual a do painel: sem um contorno a barra sumiria }
  if Abs(Lumi(ColorToRGB(cor)) - Lumi(fundo)) < 12 then
  begin
    Canvas.Brush.Color := CorContorno(fundo);
    Canvas.FrameRect(5, y, Width - 14, y + 8);
  end;
  Seta;
end;

procedure TfmColorButton.Paint;
var
  r: TRect;
begin
  if FBarraDeCor then
  begin
    PintaBarra;
    Exit;
  end;
  inherited Paint;
  if not Assigned(FOnChangeColor) then
    Exit;
  r := Rect(4, Height - 5, Width - 4, Height - 2);
  Canvas.Brush.Style := bsSolid;
  if FColorValue = clNone
    then Canvas.Brush.Color := clWhite
    else Canvas.Brush.Color := FColorValue;
  Canvas.Pen.Color := clGray;
  Canvas.Rectangle(r);
end;

procedure TfmColorButton.Click;
var
  dlg: TColorDialog;
begin
  inherited Click;
  if not Assigned(FOnChangeColor) then
    Exit;
  dlg := TColorDialog.Create(nil);
  try
    if FColorValue <> clNone then
      dlg.Color := FColorValue;
    if dlg.Execute then
    begin
      ColorValue := dlg.Color;
      FOnChangeColor(Self);
    end;
  finally
    dlg.Free;
  end;
end;

{ cor "a" com p% da cor "b" (realces do mouse) }
function MisturaCor(a, b: TColor; p: Integer): TColor;
var
  x, y: LongInt;
begin
  x := ColorToRGB(a);
  y := ColorToRGB(b);
  Result := RGB(Red(x) + (Red(y) - Red(x)) * p div 100,
    Green(x) + (Green(y) - Green(x)) * p div 100,
    Blue(x) + (Blue(y) - Blue(x)) * p div 100);
end;

procedure TfmIndex.FormClose(Sender: TObject; var aAction: TCloseAction);
begin
  RichEdit1Exit(RichEdit1);
  DM.tmrSair.Enabled := true;
end;

{ Frameless (Qt6): desenha o glyph de um controle de janela direto no
  TSpeedButton. O port nao tem DM.ico_janela (so ico_janela_clk/hot), entao a
  toolbar fica com Images=nil e os botoes ficariam sem icone. Cada glyph e
  branco (a title bar e azul escura) e transparente. }
{$IFNDEF MSWINDOWS}
procedure TfmIndex.DesenhaGlyphJanela(btn: TSpeedButton; tipo: Char);
var
  bmp: TBitmap;
  chave: TColor;
begin
  bmp := TBitmap.Create;
  try
    { 16x16 com traco de 2px e ~10px de desenho, como os icones do Delphi }
    bmp.SetSize(16, 16);
    { Fundo magenta = chave de transparencia (nao colide com branco/azul) }
    chave := clFuchsia;
    bmp.Transparent := True;
    bmp.TransparentColor := chave;
    bmp.Canvas.Brush.Color := chave;
    bmp.Canvas.FillRect(0, 0, 16, 16);
    bmp.Canvas.Brush.Style := bsClear;
    bmp.Canvas.Pen.Color := clWhite;
    bmp.Canvas.Pen.Width := 2;
    case tipo of
      'm': { minimizar: traço embaixo }
        begin
          bmp.Canvas.MoveTo(3, 9); bmp.Canvas.LineTo(13, 9);
        end;
      'x': { maximizar: quadrado }
        bmp.Canvas.Rectangle(3, 3, 13, 13);
      'r': { restaurar: quadrado de tras e da frente (a frente tapa o de tras) }
        begin
          bmp.Canvas.Rectangle(6, 3, 13, 10);
          bmp.Canvas.Brush.Style := bsSolid;
          bmp.Canvas.Brush.Color := chave;
          bmp.Canvas.Rectangle(3, 6, 10, 13);
        end;
      'c': { fechar: X }
        begin
          bmp.Canvas.MoveTo(3, 3); bmp.Canvas.LineTo(13, 13);
          bmp.Canvas.MoveTo(13, 3); bmp.Canvas.LineTo(3, 13);
        end;
      'd': { download (nova versao): seta para baixo sobre a base }
        begin
          bmp.Canvas.MoveTo(8, 2); bmp.Canvas.LineTo(8, 10);
          bmp.Canvas.MoveTo(4, 6); bmp.Canvas.LineTo(8, 10);
          bmp.Canvas.MoveTo(12, 6); bmp.Canvas.LineTo(8, 10);
          bmp.Canvas.MoveTo(3, 13); bmp.Canvas.LineTo(13, 13);
        end;
    end;
    btn.Glyph.Assign(bmp);
  finally
    bmp.Free;
  end;
end;

{ Frameless (Qt6): cria 4 arestas invisiveis de 5px nas bordas do form para
  redimensionamento nativo (QWindow_startSystemResize). Sao TCustomControl sem
  OnPaint, entao nao pintam nada (transparentes) e deixam o conteudo aparecer. }
procedure TfmIndex.CriaArestasRedimensionamento;
const
  EDGE = 5;
var
  i: Integer;
  e: TArestaResize;

  procedure ConfigAresta(idx: Integer; l, t, w, h: Integer; cur: TCursor;
    tag: Integer);
  begin
    e := TArestaResize.Create(Self);
    FResizeEdges[idx] := e;
    e.Parent := Self;
    e.SetBounds(l, t, w, h);
    e.Anchors := [];
    e.Tag := tag;
    e.Cursor := cur;
    e.OnMouseDown := @IniciaRedimensionamento;
    { no pinta fundo: fica transparente sobre o conteudo do form }
    TQtWidget(e.Handle).setAutoFillBackground(False);
    { translucida: sem isto o Qt pinta a cor do fundo da paleta (faixa preta/azul
      na borda da janela, visivel tambem maximizado) }
    TQtWidget(e.Handle).setAttribute(QtWA_TranslucentBackground);
  end;

begin
  for i := 0 to 3 do
    FResizeEdges[i] := nil;

  ConfigAresta(0, 0, 0, ClientWidth, EDGE, crSizeNS, 0);      { topo }
  ConfigAresta(1, ClientWidth - EDGE, 0, EDGE, ClientHeight, crSizeWE, 1); { direita }
  ConfigAresta(2, 0, ClientHeight - EDGE, ClientWidth, EDGE, crSizeNS, 2); { base }
  ConfigAresta(3, 0, 0, EDGE, ClientHeight, crSizeWE, 3);     { esquerda }

  AtualizaArestasRedimensionamento;
end;

{ Repoiciona/esconde arestas conforme o estado da janela (maximizado = sem
  arestas, pois nao ha o que redimensionar). }
procedure TfmIndex.AtualizaArestasRedimensionamento;
const
  EDGE = 5;
var
  i: Integer;
begin
  if FResizeEdges[0] = nil then Exit; { ainda nao criadas }

  if fmIndex.EstaMaximizado then
  begin
    for i := 0 to 3 do
      FResizeEdges[i].Visible := False;
    Exit;
  end;

  FResizeEdges[0].SetBounds(0, 0, ClientWidth, EDGE);
  FResizeEdges[1].SetBounds(ClientWidth - EDGE, 0, EDGE, ClientHeight);
  FResizeEdges[2].SetBounds(0, ClientHeight - EDGE, ClientWidth, EDGE);
  FResizeEdges[3].SetBounds(0, 0, EDGE, ClientHeight);
  { No topo dos irmaos: o LCL so cria o widget nativo de um controle quando ele
    aparece, e o Qt poe o widget novo por cima dos que ja existem. A
    PageControl1 (oculta ate a primeira aba) e a ribbon ficavam sobre as
    arestas, e a borda nao respondia com uma pagina aberta. As arestas nao
    pintam nada; so a ordem muda. }
  for i := 0 to 3 do
  begin
    FResizeEdges[i].Visible := True;
    FResizeEdges[i].BringToFront;
  end;
end;

{ Inicia redimensionamento nativo Qt6 a partir da aresta clicada. }
procedure TfmIndex.IniciaRedimensionamento(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
const
  TamMinQt = 0;          { QtMinimumWidgetSize }
  TamMaxQt = 16777215;   { QtMaximumWidgetSize }
var
  qw: QWindowH;
  edges: QtEdge;
begin
  if (Button <> mbLeft) or (fmIndex.EstaMaximizado) then Exit;
  if not (Sender is TArestaResize) then Exit;

  case TArestaResize(Sender).Tag of
    0: edges := QtTopEdge;
    1: edges := QtRightEdge;
    2: edges := QtBottomEdge;
    3: edges := QtLeftEdge;
  else
    Exit;
  end;

  { canto: combina duas arestas (Tag+4 guardado via Left/Top do controle) }
  qw := QWidget_windowHandle(TQtWidget(Self.Handle).Widget);
  if qw <> nil then
  begin
    { O LCL Qt6 fixa o tamanho de todo form bsNone (TQtMainWindow.Resize chama
      QWidget_setFixedSize): minimo = maximo = tamanho atual, e o KWin recusa
      o redimensionamento. Aqui a trava sai antes de o gerenciador de janelas
      assumir o arraste, com os limites que o proprio LCL usa nos forms
      dimensionaveis (QtMinimumWidgetSize/QtMaximumWidgetSize, unit qtint).
      O Delphi tambem nao tem limite: WMNCHitTest so devolve HTLEFT etc. }
    TQtWidget(Self.Handle).setMinimumSize(TamMinQt, TamMinQt);
    TQtWidget(Self.Handle).setMaximumSize(TamMaxQt, TamMaxQt);
    QWindow_startSystemResize(qw, edges);
  end;
end;
{$ENDIF}

{ Paginas e cores definidas em tempo de execucao (tema do app) nao disparam
  eventos de janela: a verificacao roda periodicamente. }
procedure TfmIndex.TimerContrasteTick(Sender: TObject);
begin
  GarantirContrasteForm(Self);
  if Screen.ActiveForm <> nil then
    GarantirContrasteForm(Screen.ActiveForm);
end;

procedure TfmIndex.TelaAtivaMudou(Sender: TObject);
begin
  if Screen.ActiveForm <> nil then
  begin
    GarantirContrasteForm(Screen.ActiveForm);
    { campos numericos das demais janelas na largura do layout (Kvantum) }
    SpinsNaLarguraDoLayout(Screen.ActiveForm);
  end;
end;

procedure TfmIndex.FormCreate(Sender: TObject);
var
  i: Integer;
begin
  { contraste coerente com o tema do desktop: ver uContraste.pas }
  Screen.OnActiveFormChange := @TelaAtivaMudou;
  GarantirContrasteForm(Self);
  FTimerContraste := TTimer.Create(Self);
  FTimerContraste.Interval := 1000;
  FTimerContraste.OnTimer := @TimerContrasteTick;
  FTimerContraste.Enabled := True;
  FColetItemIndex := -1;
  Application.OnDeactivate := @ApplicationDeactivate;
  Application.OnActivate := @ApplicationActivate;
  InstalaGanchoRoda;
  RegistraLinhasRibbon;
  MargemGruposKvantum;
  SysUtils.FormatSettings.DecimalSeparator := '.';

  SetWindowLong(fmIndex.Handle,
                GWL_STYLE,
                GetWindowLong(Handle,GWL_STYLE) and not WS_CAPTION);

  {$IFNDEF MSWINDOWS}
  { Janela frameless (bsNone no LFM): sem decoracao nativa. Desenha os
    controles de janela (minimizar/maximizar/fechar) direto nos botoes. }
  DesenhaGlyphJanela(btwsMinimize, 'm');
  DesenhaGlyphJanela(btwsMaximized, 'x');
  DesenhaGlyphJanela(btwsClose, 'c');
  btwsClose.CorRealce := RGBToColor(232, 17, 35);  { vermelho do fechar (Delphi/Windows) }
  { Opcoes: o K-Lite Codec Pack e para o player interno do Windows (MCI);
    aqui os Videos On-line dependem do yt-dlp (painel Suporte ao YouTube) }
  pnlInstalarCodecs.Visible := False;
  { a linha "E necessario ter o Codec Pack Full instalado..." (bsSkinStdLabel159)
    e do mesmo player do Windows: no Linux o video vai pelo mpv. Escondida, em
    vez de ficar uma faixa em branco na secao Player de Audio/Video. }
  bsSkinPanel164.Visible := False;
  { Botao de nova versao (mostrado por verVersao): sem o glyph ele ficaria
    vazio, ja que DM.ico_janela nao existe no port. }
  DesenhaGlyphJanela(btwsDownload, 'd');
  { O separador em relevo do Delphi vira um artefato (caixa clara/escura) na
    barra azul: fica so como espaco entre o download e o minimizar. }
  btwsspDownload.Shape := bsSpacer;
  FGlyphMaximizado := 'x';
  { Arestas invisiveis de redimensionamento (5px) nas bordas do form }
  CriaArestasRedimensionamento;

  {$ENDIF}

  DragAcceptFiles(Self.Handle, True);
  {$IFNDEF MSWINDOWS}
  AllowDropFiles := True;
  OnDropFiles := @FormDropFiles;
  {$ENDIF}
  FLitClipboard := TStringList.Create;
  FLitClipboardSemana := 0;
  FPaineisApagados := TStringList.Create;

  { Menu do programa (bsAppMenu1): as paginas (amp*) eram TbsAppMenuPage
    diretas no controle; no port viraram TTabSheet de um TPageControl -
    esconde as abas e move o PageControl do bsSkinTabSheet3 (pagina oculta
    do PageControl1, onde o LFM o guardou) para o overlay pnlAppMenu,
    como o ShowAppMenu do Delphi re-aponta o Parent para o form. }
  for i := 0 to bsAppMenu1.PageCount - 1 do
    bsAppMenu1.Pages[i].TabVisible := False;
  { sem o quadro do estilo em volta das paginas do menu (no Delphi elas sao
    lisas) e sem a faixa vazia das abas escondidas }
  bsAppMenu1.ShowTabs := False;
  bsAppMenu1.SemQuadro := True;
  FAbasDesenv := TfmAbasPagina.Create(Self);
  FAbasDesenv.Liga(PageControl5);
  bsAppMenu1.Parent := pnlAppMenu;
  { no .lfm as paginas tem Anchors = [] (estavam guardadas fora da vista);
    sem ancora o LCL desloca o controle em proporcao quando o pnlAppMenu muda
    de tamanho, e a pagina aberta logo ao ligar o modo desenvolvedor ia para
    (327, 104), cortada a direita. As posicoes vem do OrganizaAppMenu. }
  bsAppMenu1.Anchors := [akLeft, akTop];
  bsAppMenu1.Visible := True;
  CriaAppMenuItens;
  AjustaPaginaSobre;
  CriaGlyphMenuApp;
  dbctrlMusicasInfantis.OnResize := @gradeCartoesResize;
  ogFavoritos.Style := lbOwnerDrawFixed;
  ogFavoritos.ItemHeight := 25;
  ogFavoritos.OnDrawItem := @ogFavoritosDrawItem;
  bsFavoritos.OnShow := @bsFavoritosShow;
  dbctrlDoxologiaMusicas.OnResize := @gradeCartoesResize;
  CriaAbasRibbon;
  { titulo dos grupos da aba Coletaneas embaixo dos botoes, centralizado }
  RotulosDosGrupos(bsRibbon1);
  { icone de abrir no canto do "Filtros de Busca" (Busca Biblica) }
  BotaoDialogoGrupo(bsRibbonGroup19, @bsRibbonGroup19DialogButtonClick);
  RibbonRolagemAtualiza(bsRibbon1);
  AjustaTextosCortados;
  AplicaGradesDelphi;
  AjustaPaineisFormatar;
  CriaAbasConteudo;
  CriaBarraLetras;
  CriaCalendariosAgenda;
  { btAppMenu agora nasce (LFM) DENTRO de pnlTitForm, junto com o painel que
    ocupa a esquerda da barra de titulo - reparent em runtime nao fazia o
    TSpeedButton ser pintado no Qt6 (ficava invisivel); como filho direto do
    painel, no design-time, ele pinta junto com o fundo azul. }
  CriaOpcaoTema;
  CriaGradeVideos;
  { temas que pedem combos bem mais altos que um campo (ver uCamposEstilo) }
  CombosNaAlturaDoEstilo(Self);
  BarrasDeProgressoVerdes(Self);
  posicaoFundo.OnResize := @posicaoFundoResize;
  DumpAppButtonInfo('create');
end;

procedure TfmIndex.FormDestroy(Sender: TObject);
begin
  //Download do catalogo em andamento: cancela sem esperar a rede (a thread
  //nao chama mais a interface depois do Terminate)
  if FBaixaCatalogo <> nil then
  begin
    FBaixaCatalogo.Terminate;
    if FBaixaCatalogo.Finished then
      FBaixaCatalogo.Free;
    FBaixaCatalogo := nil;
  end;
  Application.RemoveAsyncCalls(Self);
  RemoveGanchoRoda;
  DragAcceptFiles(Self.Handle, False);
  RichEdit1Exit(Sender);
  usaFontes(false);

  //Antes de o dir_temp ir embora: pedido pendente ainda e mexida que o
  //pacote da Avulsa nao recebeu.
  encerraSincronizaAvulsa;

  RecursiveDelete(dir_temp);
  FreeAndNil(FLitClipboard);
  FreeAndNil(FArquivosSoltos);
  FreeAndNil(FPaineisApagados);

  //Libera o documento em cache da liturgia e os modelos serializados
  //(OwnsObjects: os TMemoryStream vao com a lista).
  invalidaCacheLiturgia;
  FreeAndNil(FModelosClonados);
end;

{ Janela ativa para o FormKeyUp. No Delphi o controle remoto chamava
  SetForegroundWindow na projecao (ou na principal) e simulava a tecla com
  keybd_event, entao o FormKeyUp via essa janela como ativa. No Linux o
  programa nao pode simular tecla nem tomar o foco de forma confiavel
  (Wayland, prevencao de roubo de foco do gerenciador); a tecla remota chega
  direto aqui (TeclaRemota), e estas funcoes fazem o FormKeyUp tratar a
  janela-alvo como ativa, com o mesmo resultado do Delphi. }
function TfmIndex.FormAtiva: TCustomForm;
begin
  if FFormaRemota <> nil then
    Result := FFormaRemota
  else
    Result := Screen.ActiveForm;
end;

function TfmIndex.EstaAtiva(f: TCustomForm): Boolean;
begin
  if f = nil then
    Exit(False);
  if FFormaRemota <> nil then
    Result := (f = FFormaRemota)
  else
    Result := f.Active;
end;

{ Tag 9999 = campo de digitacao: as setas ficam com ele. A tecla remota nao
  vem de nenhum campo. Sem controle com foco (Screen.ActiveControl = nil) o
  original dava violacao de acesso. }
function TfmIndex.ControleLivre: Boolean;
begin
  if FFormaRemota <> nil then
    Exit(True);
  Result := (Screen.ActiveControl = nil) or (Screen.ActiveControl.Tag <> 9999);
end;

procedure TfmIndex.TeclaRemota(tecla: Word);
var
  k: Word;
begin
  //Reentrada (tecla remota abrindo dialogo que processa outra): ignora
  if FFormaRemota <> nil then
    Exit;
  if (fMusica <> nil) and fMusica.Visible then
    FFormaRemota := fMusica
  else
    FFormaRemota := Self;
  try
    k := tecla;
    FormKeyUp(FFormaRemota, k, []);
  finally
    FFormaRemota := nil;
  end;
end;

{ O FormKeyUp trata o Esc ao SOLTAR a tecla, e a caixa de pergunta fecha ao
  APERTAR: o Esc que respondia "Não baixar" era solto ja no operador, que
  perguntava em seguida se era para fechar os slides. Depois da pergunta o
  proximo soltar de Esc e ignorado, a menos que um novo apertar chegue antes
  a uma janela do programa (quem respondeu com o mouse nao perde o seu). }
procedure TfmIndex.descartaEscDaPergunta;
begin
  if not FEscDaPergunta then
    Application.AddOnKeyDownBeforeHandler(@EscPressionado);
  FEscDaPergunta := True;
end;

procedure TfmIndex.EscPressionado(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key <> VK_ESCAPE then
    Exit;
  FEscDaPergunta := False;
  Application.RemoveOnKeyDownBeforeHandler(@EscPressionado);
end;

procedure TfmIndex.FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_ESCAPE) and FEscDaPergunta and (FFormaRemota = nil) then
  begin
    FEscDaPergunta := False;
    Application.RemoveOnKeyDownBeforeHandler(@EscPressionado);
    Key := 0;
  end
  else if (Key = VK_ESCAPE) then
  begin
    { ESC fecha o menu do programa antes de qualquer outra acao
      (Delphi: TbsAppMenu.NewAppMessage via Application.OnMessage; aqui
      KeyPreview + FormKeyUp, ja que TPanel nao consome ESC) }
    if pnlAppMenu.Visible then
    begin
      EscondeAppMenu;
      Key := 0;
    end
    else if (FormAtiva <> nil) and (FormAtiva.Name <> 'fmIndex') then
    begin
      if FormAtiva = fMusica then
      begin
        fMusica.Close;
        DescartaForm(fMusica);
      end
      else if FormAtiva = fMusicaOperador then
      begin
        fMusicaOperador.Close;
        DescartaForm(fMusicaOperador);
      end
      else if FormAtiva = fMusicaRetorno then
      begin
        fMusicaRetorno.Close;
        DescartaForm(fMusicaRetorno);
      end
      //fPlayer e fVideoOn sao reaproveitados na proxima abertura (como no
      //Delphi, o ESC so fecha). Zerar a referencia deixava a janela antiga
      //viva e escondida e criava outra a cada vez.
      else if FormAtiva = fPlayer then
        fPlayer.Close
      else if FormAtiva = fVideoOn then
        fVideoOn.Encerra
      else
        FormAtiva.Close;
    end
    else
    begin
      if (fMusica <> nil) and (fMusica.Visible) then
      begin
        fMusica.Close;
        DescartaForm(fMusica);
      end
      else if (fVideoOn <> nil) and (fVideoOn.Ativo) then
        fVideoOn.Encerra
      ;
    end;
  end
  else if (((Chr(Key) = 'V') or (Chr(Key) = 'v')) and (Shift = [ssCtrl])) and
          not DigitandoTexto then
  begin
    cboard.Items.Clear;
    getClipboard();
    if EstaAtiva(fmIndex) and (PageControl1.Visible) and (PageControl1.ActivePage = tsPersonalizadas)
      then btPersoClipBoardClick(Sender)
    else if EstaAtiva(fmIndex) and (PageControl1.Visible) and (PageControl1.ActivePage = tsLiturgia)
      then btLitClipBoardClick(Sender);
  end
  else if (((Chr(Key) = 'W') or (Chr(Key) = 'w')) and (Shift = [ssCtrl])) then
  begin
    if ((FormAtiva.Name = 'fmIndex') and (PageControl1.Visible = True)) then
    begin
      mnFechaAbaClick(Sender);
    end;
  end
  else if (((Chr(Key) = 'F') or (Chr(Key) = 'f')) and (Shift = [ssCtrl])) then
  begin
    bsRibbon1Buttons0Click(Sender);
  end
  else if (Key = VK_F2) and (Shift = [ssShift,ssCtrl]) then
  begin
    if pnlModDes.Visible then
    begin
      desenvolvedor(false);
      if not pnlModDes.Visible then Application.MessageBox(PChar('Modo ''Desenvolvedor'' desativado!'), TITULO, mb_ok + mb_iconinformation);
    end
    else
    begin
      desenvolvedor(true);
      if pnlModDes.Visible then Application.MessageBox(PChar('Modo ''Desenvolvedor'' ativado!'), TITULO, mb_ok + mb_iconinformation);
    end;
  end
  else if (Key = VK_F1) then
    bsRibbon1Buttons5Click(Sender)

  else if ((Key = VK_F5) or (Key = VK_F9)) then
  begin
    if (fListaMusica <> nil) and (fListaMusica.Visible) and EstaAtiva(fListaMusica) and (fListaMusica.btExp_MenuMusicas.ImageIndex = 53)
      then fListaMusica.btExp_MenuMusicasClick(fListaMusica.btExp_MenuMusicas)

    else if EstaAtiva(fmIndex) and (PageControl1.Visible) and (PageControl1.ActivePage = tsHinario)
      then DBGrid1DblClick(DBGrid1)
    else if EstaAtiva(fmIndex) and (PageControl1.Visible) and (PageControl1.ActivePage = tsBuscaMusica)
      then DBGrid2DblClick(DBGrid2)

    else if EstaAtiva(fmIndex) and (PageControl1.Visible) and (PageControl1.ActivePage = tsBiblia) and (btExp_Biblia.ImageIndex = 10)
      then expandirArea(btExp_Biblia)
    else if EstaAtiva(fmIndex) and (PageControl1.Visible) and (PageControl1.ActivePage = tsBuscaBiblica) and (btExp_BibliaBusca.ImageIndex = 10)
      then expandirArea(btExp_BibliaBusca)
    else if EstaAtiva(fmIndex) and (PageControl1.Visible) and (PageControl1.ActivePage = tsCronoCulto) and (btExp_EscolaSabatina.ImageIndex = 10)
      then expandirArea(btExp_EscolaSabatina)
    else if EstaAtiva(fmIndex) and (PageControl1.Visible) and (PageControl1.ActivePage = tsSorteio) and (btExp_Sorteio.ImageIndex = 10)
      then expandirArea(btExp_Sorteio)
    else if EstaAtiva(fmIndex) and (PageControl1.Visible) and (PageControl1.ActivePage = tsCronometro) and (btExp_Cronometro.ImageIndex = 10)
      then expandirArea(btExp_Cronometro)
    else if EstaAtiva(fmIndex) and (PageControl1.Visible) and (PageControl1.ActivePage = tsPainelD) and (btExp_PainelD.ImageIndex = 10)
      then expandirArea(btExp_PainelD)
    else if EstaAtiva(fmIndex) and (PageControl1.Visible) and (PageControl1.ActivePage = tsTextoInterativo) and (btExp_TextoInterativo.ImageIndex = 10)
      then expandirArea(btExp_TextoInterativo)
    else if EstaAtiva(fmIndex) and (PageControl1.Visible) and (PageControl1.ActivePage = tsRelogio) and (btExp_Relogio.ImageIndex = 10)
      then expandirArea(btExp_Relogio)

    else if (fMusica <> nil) and (fMusica.Visible) and (pnlModDes.Visible)
      then fMusica.btRefreshClick(Sender)

    else if (fEditorSlides <> nil) and (fEditorSlides.Visible)
      then fEditorSlides.btProjetaClick(Sender);

  end

  else if (fMusica <> nil) and (fMusica.Visible) then
  begin
    if ControleLivre then
    begin
      if EstaAtiva(fMusica) or EstaAtiva(fMusicaOperador) then
      begin
        if (Key = VK_DOWN) and (Shift = [ssCtrl])  then
          fMusica.btProxGravaClick(Sender)
        else if (Key = VK_UP) and (Shift = [ssCtrl])  then
          fMusica.btGravaRClick(Sender)
        else if (Key = VK_LEFT) and (Shift = [ssCtrl])  then
          fMusica.btGravaAClick(Sender)
        else if (Key = VK_F5) then
          fMusica.refresh
        else if ((Key = VK_UP) or (Key = VK_LEFT) or (Key = VK_PRIOR)) then
          fMusica.acaoSlide('ant')
        else if ((Key = VK_DOWN) or (Key = VK_RIGHT) or (Key = VK_NEXT)) then
          fMusica.acaoSlide('prox')
        else if (Key = VK_HOME) then
          fMusica.acaoSlide('pri')
        else if (Key = VK_END) then
          fMusica.acaoSlide('ult')
        else if (Key = VK_PAUSE) or (Key = VK_SPACE) or (Key = VK_PLAY) or ((Shift = [ssCtrl]) and ((Key = 50) or (Key = 80))) then
          fMusica.pauseplay
        ;
      end;
    end;

  end

  else if (fEditorSlides <> nil) and (fEditorSlides.Visible) and EstaAtiva(fEditorSlides) then
  begin
    if ControleLivre then
    begin
      if ((Key = VK_RIGHT) and (Shift = [ssCtrl])) or ((Key = VK_DOWN) and (Shift = [ssCtrl]))  then
        fEditorSlides.btGravaAClick(Sender)
      else if ((Key = VK_LEFT) and (Shift = [ssCtrl])) or ((Key = VK_UP) and (Shift = [ssCtrl]))  then
        fEditorSlides.btGravaRClick(Sender)

      else if (Key = VK_F5) then
        fEditorSlides.carregaSlide
      else if ((Key = VK_UP) or (Key = VK_LEFT) or (Key = VK_PRIOR)) then
        fEditorSlides.acaoSlide('ant')
      else if ((Key = VK_DOWN) or (Key = VK_RIGHT) or (Key = VK_NEXT)) then
        fEditorSlides.acaoSlide('prox')
      else if (Key = VK_HOME) then
        fEditorSlides.acaoSlide('pri')
      else if (Key = VK_END) then
        fEditorSlides.acaoSlide('ult')
      else if (Key = VK_PAUSE) or (Key = VK_SPACE) or (Key = VK_PLAY) or ((Shift = [ssCtrl]) and ((Key = 50) or (Key = 80))) then
        fEditorSlides.pauseplay
      else if (((Chr(Key) = 'N') or (Chr(Key) = 'n')) and (Shift = [ssShift,ssCtrl])) then
        fEditorSlides.btNovoClick(fEditorSlides.btNovo)
      else if (((Chr(Key) = 'N') or (Chr(Key) = 'n')) and (Shift = [ssCtrl])) then
        fEditorSlides.btNovoSlideClick(fEditorSlides.btNovoSlide)
      else if (((Chr(Key) = 'S') or (Chr(Key) = 's')) and (Shift = [ssCtrl])) then
        fEditorSlides.btSalvarClick(fEditorSlides.btSalvar)
      else if (((Chr(Key) = 'A') or (Chr(Key) = 'a')) and (Shift = [ssCtrl])) then
        fEditorSlides.btAbrirClick(fEditorSlides.btAbrir)
      else if (((Chr(Key) = 'D') or (Chr(Key) = 'd')) and (Shift = [ssCtrl])) then
        fEditorSlides.btNovoSlideClick(fEditorSlides.btDuplicaSlide)
      else if (Key = VK_DELETE) then
        fEditorSlides.btExcluiSlideClick(fEditorSlides.btExcluiSlide)
      ;
    end;

  end

  else if (PageControl1.Visible) and (PageControl1.ActivePage = tsBiblia) then
  begin
    if ControleLivre then
    begin
      if ((Key = VK_UP) or (Key = VK_LEFT) or (Key = VK_PRIOR)) then
      begin
        btBibVersAntClick(Sender)
      end
      else if ((Key = VK_DOWN) or (Key = VK_RIGHT) or (Key = VK_NEXT)) then
      begin
        btBibVersSegClick(Sender);
      end;
    end;
  end
  else if (PageControl1.Visible) and (PageControl1.ActivePage = tsBuscaBiblica) then
  begin
    if ControleLivre then
    begin
      if ((Key = VK_UP) or (Key = VK_LEFT) or (Key = VK_PRIOR)) then btBibBusVersAntClick(Sender)
      else if ((Key = VK_DOWN) or (Key = VK_RIGHT) or (Key = VK_NEXT)) then btBibBusVersSegClick(Sender);
    end;
  end

  else if (Key = VK_PRIOR) then  //PASSADOR DE SLIDES
  begin
    if EstaAtiva(fmIndex) and (PageControl1.Visible) and (PageControl1.ActivePage = tsCronoCulto)
      then bsAddTClick(bsAddTm1)
    else if EstaAtiva(fmIndex) and (PageControl1.Visible) and (PageControl1.ActivePage = tsSorteio)
      then btLimpaSorteioReiniciaClick(btLimpaSorteioReinicia)
    else if EstaAtiva(fmIndex) and (PageControl1.Visible) and (PageControl1.ActivePage = tsCronometro)
      then btZerarCronoClick(btZerarCrono);
  end
  else if (Key = VK_NEXT) then  //PASSADOR DE SLIDES
  begin
    if EstaAtiva(fmIndex) and (PageControl1.Visible) and (PageControl1.ActivePage = tsCronoCulto)
      then bsAddTClick(bsAddT1)
    else if EstaAtiva(fmIndex) and (PageControl1.Visible) and (PageControl1.ActivePage = tsSorteio)
      then btSortearClick(btSortear)
    else if EstaAtiva(fmIndex) and (PageControl1.Visible) and (PageControl1.ActivePage = tsCronometro)
      then btIniciarCronoClick(btIniciarCrono);
  end;
end;

procedure TfmIndex.FormMouseWheelDown(Sender: TObject; Shift: TShiftState; MousePos: TPoint; var Handled: Boolean);
begin
  MouseWheel('Down', Sender, Shift, MousePos, Handled);
end;

procedure TfmIndex.FormMouseWheelUp(Sender: TObject; Shift: TShiftState; MousePos: TPoint; var Handled: Boolean);
begin
  MouseWheel('Up', Sender, Shift, MousePos, Handled);
end;

constructor TCardAlbum.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FCapa := TPicture.Create;
  Cursor := crHandPoint;
  Color := clWhite;
end;

destructor TCardAlbum.Destroy;
begin
  FCapa.Free;
  inherited Destroy;
end;

function TCardAlbum.CarregaCapa(const arquivo: string): Boolean;
begin
  Result := False;
  if FileExists(arquivo) then
  try
    FCapa.LoadFromFile(arquivo);
    FArquivoCapa := arquivo;
    Result := True;
  except
    { imagem invalida: o cartao fica sem capa, como um erro silencioso no Delphi }
    FCapa.Clear;
  end;
end;

procedure TCardAlbum.Paint;
var
  r, rImg: TRect;
  w, h, x, y, tw, th: Integer;
  txt: string;
begin
  r := ClientRect;
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := clWhite;
  Canvas.FillRect(r);
  Canvas.Pen.Color := RGB($C8, $C8, $C8);
  Canvas.Pen.Style := psSolid;
  Canvas.Rectangle(0, 0, Width, Height);

  Canvas.Brush.Style := bsClear;
  Canvas.Font.Name := 'Tahoma';
  Canvas.Font.Size := 8;
  Canvas.Font.Style := [fsBold];
  Canvas.Font.Color := RGB($1F, $1F, $1F);
  Canvas.TextOut(6, 4, FTitulo);

  if (FCapa <> nil) and (FCapa.Width > 0) and (FCapa.Height > 0) then
  begin
    { capa centralizada, proporcional, dentro de 150 x 140 }
    w := FCapa.Width;
    h := FCapa.Height;
    if w > 150 then begin h := Round(h * 150 / w); w := 150; end;
    if h > 140 then begin w := Round(w * 140 / h); h := 140; end;
    x := (Width - w) div 2;
    y := 24 + (140 - h) div 2;
    rImg := Rect(x, y, x + w, y + h);
    Canvas.StretchDraw(rImg, FCapa.Graphic);
  end;

  Canvas.Font.Style := [];
  Canvas.Font.Size := 9;
  Canvas.Font.Color := RGB($1F, $1F, $1F);
  txt := FSubtitulo;
  tw := Canvas.TextWidth(txt);
  th := Canvas.TextHeight(txt);
  Canvas.TextOut((Width - tw) div 2, Height - th - 6, txt);
end;

procedure TfmIndex.fExibeColetaneas(Tipo: string; ScrollBox: TScrollBox);
var
  Button: TCardAlbum;
  gLeft, gTop, gWidth, gHeight: Integer;
  mLeft: integer;
  dirIMG: string;
  id: string;
  formWidth: Integer;
begin
  DM.qrALBUNS.Close;
  DM.qrALBUNS.ParamByName('TIPO').Value := Tipo;
  DM.qrALBUNS.Open;

  formWidth := ScrollBox.Width;

  ScrollBox.VertScrollBar.Position := 0;
  gLeft := 0;
  gTop := 10;
  gWidth := 165;
  gHeight := 190;

  while ((gLeft + gWidth + 10 + gWidth + 20) < formWidth) do
    gLeft := gLeft + gWidth + 10;
  mLeft := trunc((formWidth - (gLeft + gWidth + 10)) / 2);
  gLeft := mLeft;

  while not DM.qrALBUNS.Eof do
  begin
    id := DM.qrALBUNS.FieldByName('ID').AsString;

    Button := TCardAlbum(FindComponent('gb_' + Tipo + '_' + id));
    if Assigned(Button) then
    begin
      DM.qrALBUNS.Next;
      continue;
    end;

    Button := TCardAlbum.Create(ScrollBox);
    Button.Visible := False;
    Button.Parent := ScrollBox;
    Button.Name := 'gb_' + Tipo + '_' + id;
    Button.Tag := DM.qrALBUNS.FieldByName('ID_ALBUM').AsInteger;
    Button.Titulo := DM.qrALBUNS.FieldByName('NOME').AsString;
    Button.Subtitulo := DM.qrALBUNS.FieldByName('SUBTITULO').AsString;
    { caminho com PathDelim (o Delphi usava 'capas\' e so BMP) }
    dirIMG := dir_config + 'capas' + PathDelim + DM.qrALBUNS.FieldByName('IMAGEM').AsString;
    Button.CarregaCapa(dirIMG);
    Button.OnClick := @sbClick;
    Button.SetBounds(gLeft, gTop, gWidth, gHeight);
    Button.Visible := True;

    if ((gLeft + gWidth + 10 + gWidth + 20) >= formWidth) then
    begin
      gLeft := mLeft;
      gTop := gTop + gHeight + 10;
    end
    else
      gLeft := gLeft + gWidth + 10;

    DM.qrALBUNS.Next;
  end;

  ScrollBox.VertScrollBar.Position := 0;
  ScrollBox.VertScrollBar.Visible := True;
  ScrollBox.VertScrollBar.Position := 0;
end;

{ Lista de ids de um dia da liturgia no formato do [Geral]: "id1;id2;id3;".
  O Delphi fazia StringReplace(Items.Text, #13#10, ';'), mas no Linux o
  Items.Text separa as linhas so com #10: a troca nao acontecia, o valor ia
  com quebras de linha para o INI e so o 1o item ficava na lista do dia -- os
  outros sumiam ao trocar de dia ou reiniciar. }
function JuntaIdsLiturgia(lista: TStrings): string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to lista.Count - 1 do
    if Trim(lista[i]) <> '' then
      Result := Result + Trim(lista[i]) + ';';
end;

procedure TfmIndex.salvaItensLiturgia;
var
  semana: string;
  itens: array[0..1] of TParamItem;
begin
  semana := fmIndex.loadCol.Strings.Values['LITURGIA:SEMANA'];

  itens[0].Grupo := 'Geral';
  itens[0].Param := semana;
  itens[0].Valor := JuntaIdsLiturgia(lbLiturgia.Items);

  itens[1].Grupo := 'Geral';
  itens[1].Param := 'AlteraOrdem-' + semana;
  itens[1].Valor := FormatDateTime('dd/mm/yyyy hh:mm:ss', now());

  gravaParamLote(arq_liturgia, itens);
end;

procedure TfmIndex.SaveBase64ImageToFile(const Base64String, FilePath: string);
var
  InputStream: TBytesStream;
  OutputStream: TFileStream;
  b64: RawByteString;
  bb: TBytes;
  Image: TImage;
begin
  // Port FPC: decodifica base64 com a unit base64 (nao ha NetEncoding)
  b64 := DecodeStringBase64(Base64String);
  SetLength(bb, Length(b64));
  if Length(b64) > 0 then
    System.Move(b64[1], bb[0], Length(b64));
  InputStream := TBytesStream.Create(bb);
  try
      // Cria um TImage para carregar a imagem decodificada
      Image := TImage.Create(nil);
      try
        // Carrega a imagem a partir do stream
        InputStream.Position := 0;
        Image.Picture.LoadFromStream(InputStream);

        // Port LCL: o Picture ja decodificou png/jpg (fpimage); salva no formato
        // carregado em vez de instanciar TJPEGImage/TPngImage do Delphi.
        if not (SameText(ExtractFileExt(FilePath), '.jpg')
          or SameText(ExtractFileExt(FilePath), '.png')) then
          raise Exception.Create('Formato de imagem nao suportado');

        // Cria o diretorio recursivamente, se nao existir
        ForceDirectoriesRecursive(ExtractFilePath(FilePath));

        OutputStream := TFileStream.Create(FilePath, fmCreate);
        try
          Image.Picture.SaveToStream(OutputStream);
        finally
          OutputStream.Free;
        end;
      finally
        Image.Free;
      end;
    finally
      InputStream.Free;
    end;
end;

procedure TfmIndex.sbAlinhMusicaChange(Sender: TObject);
begin
  gravaParam('Musicas', 'Alinhamento', inttostr(sbAlinhMusica.ItemIndex));
end;

procedure TfmIndex.sbClick(Sender: TObject);
var
  id_album: integer;
  titulo_album: string;
  subtitulo_album: string;
  titulo_form: string;
begin
  id_album := TComponent(Sender).Tag;
  titulo_album := TCardAlbum(Sender).Titulo;
  subtitulo_album := TCardAlbum(Sender).Subtitulo;
  titulo_form := titulo_album;
  if (trim(subtitulo_album) <> '') then
    titulo_form := titulo_form+' ('+trim(subtitulo_album)+')';

  fIniciando.AppCreateForm(TfListaMusica, fListaMusica);
  fListaMusica.id_album := id_album;
  fListaMusica.inicio := false;
  fListaMusica.Caption := titulo_form;
  fListaMusica.lblTitulo.Caption := titulo_album;
  fListaMusica.lblSubtitulo.Caption := subtitulo_album;
  fListaMusica.dir := '';
  fListaMusica.DBCtrlGrid.DataSource := DM.dsMUSICAS;
  fListaMusica.pnlBotoes.Visible := True;
  MostraListaMusica;
end;

function TfmIndex.FonteExiste(Fonte: STring): Boolean;
begin
  with Screen.Fonts do
    Result := IndexOf(Trim(Fonte)) > 0;
end;

//Port: no Delphi os combos de fonte eram TbsSkinFontComboBox, que se enchem
//sozinhos com as fontes do sistema (FontName). Como TComboBox de lista
//fechada eles ficavam vazios e nao havia como trocar a fonte do Painel
//Dinamico, Relogio, Cronometro, Sorteio, Escola Sabatina e Biblia. A fonte
//salva que nao existe neste sistema (ex.: a padrao Arial Rounded MT Bold)
//entra na lista para continuar visivel; o Qt usa a mais parecida
procedure TfmIndex.defineFonteCombo(cb: TComboBox; const nome: string);
var
  i: Integer;
begin
  if cb.Items.Count = 0 then
  begin
    cb.Items.Assign(Screen.Fonts);
    cb.DropDownCount := 16;
  end;
  i := cb.Items.IndexOf(nome);
  if (i < 0) and (Trim(nome) <> '') then
    i := cb.Items.Add(nome);
  if cb.ItemIndex <> i then
    cb.ItemIndex := i;
end;

procedure TfmIndex.ForceDirectoriesRecursive(const Path: string);
begin
  if not DirectoryExists(Path) then
    ForceDirectories(Path);
end;

function TfmIndex.registroEmBranco(q: TSQLQuery; const campoChave: string): Boolean;
begin
  Result := q.Active and q.FieldByName(campoChave).IsNull;
end;

procedure TfmIndex.completaColunasGrade(q: TSQLQuery; grade: TDBCardGrid;
  const campoChave: string);
var
  colunas, faltam, brancos, reais, i: integer;
  precisaAlterar: Boolean;
  marca: TBookmark;
begin
  if not q.Active then
    Exit;

  //Port FPC: TSQLQuery nao tem CachedUpdates; o DELETE vai direto ao banco
  //Os campos herdam o NOT NULL das colunas e recusariam o registro vazio no Post
  for i := 0 to q.FieldCount - 1 do
    q.Fields[i].Required := False;

  colunas := grade.ColCountEfetivo;

  q.DisableControls;
  try
    { Otimizacao: primeiro so CONTA (leitura, sem Delete/Append/Post). Cada
      alteracao do dataset dispara eventos no componente da grade; quando a
      grade ja esta completa a rotina antiga apagava e recriava tudo mesmo
      assim. Agora so altera se a quantidade de brancos for diferente da
      necessaria. O resultado final e o mesmo da rotina anterior. }
    brancos := 0;
    reais := 0;
    marca := q.Bookmark;
    q.First;
    while not q.Eof do
    begin
      if q.FieldByName(campoChave).IsNull then
        Inc(brancos)
      else
        Inc(reais);
      q.Next;
    end;

    if colunas < 2 then
      faltam := 0
    else
      faltam := (colunas - (reais mod colunas)) mod colunas;

    precisaAlterar := (brancos <> faltam);
    if not precisaAlterar then
      Exit;

    //Limpa o preenchimento anterior: a rotina roda de novo quando a grade
    //já foi preenchida com outro número de colunas
    { Port: os brancos sao desfeitos (CancelUpdates), nao apagados. Eles so
      existem na memoria (nada chama ApplyUpdates) e sao as unicas alteracoes
      destas consultas. Um registro incluido e depois apagado (Delete) fica
      alocado no TBufDataset ate a consulta fechar; como a rotina roda de novo
      a cada mudanca no numero de colunas (BibliaGradeResize), redimensionar a
      janela com a Biblia aberta somava ~7,5 kB por registro. O CancelUpdates
      libera os incluidos na hora. O laco abaixo fica para algum branco que
      venha do banco. }
    q.CancelUpdates;
    q.First;
    while not q.Eof do
      if q.FieldByName(campoChave).IsNull then
        q.Delete
      else
        q.Next;

    { Mesmo do Delphi: completa a ultima linha com registros em branco. }
    if colunas >= 2 then
      for i := 1 to faltam do
      begin
        q.Append;
        q.FieldByName(campoChave).Clear;
        q.Post;
      end;
  finally
    { posiciona no inicio somente quando houve alteracao (como a rotina antiga);
      sem alteracao o cursor fica onde estava }
    if precisaAlterar then
      q.First
    else if q.BookmarkValid(marca) then
      q.GotoBookmark(marca);
    q.EnableControls;
  end;
end;

function TfmIndex.capituloEmBranco: Boolean;
begin
  Result := registroEmBranco(DM.qrBIBLIA_CAPITULOS, 'CAPITULO');
end;

procedure TfmIndex.completaColunasCapitulos;
begin
  completaColunasGrade(DM.qrBIBLIA_CAPITULOS, DBCtrlGridBibliaCapitulo, 'CAPITULO');
end;

function TfmIndex.livroEmBranco: Boolean;
begin
  Result := registroEmBranco(DM.qrBIBLIA_LIVROS, 'ID');
end;

procedure TfmIndex.completaColunasLivros;
begin
  completaColunasGrade(DM.qrBIBLIA_LIVROS, DBCtrlGridBibliaLivro, 'ID');
end;

procedure TfmIndex.FormActivate(Sender: TObject);
begin
  //ROTINAS DE INICIALIZAÇÃO NO FORM FMINICANDO....
end;

procedure TfmIndex.tsHinarioNShow(Sender: TObject);
begin
  PaginaMenuAtiva(bsHinarioN,tsHinarioN);
  marcaAbaAberta(tsHinarioN);

  DM.qrALBUM_IGNORAR.Close;
  DM.qrALBUM_IGNORAR.ParamByName('ID').Value := 629;
  DM.qrALBUM_IGNORAR.Open;
  if (DM.qrALBUM_IGNORAR.RecordCount > 0) then
  begin
    pnlHinario1996Ativo.Visible := False;
    pnlHinario1996Inativo.Visible := True;
    pnlHinario1996Inativo.Align := alClient;
  end
  else
  begin
    pnlHinario1996Ativo.Visible := True;
    pnlHinario1996Inativo.Visible := False;


    txtHinoNChange(Sender);
    txtHinoN.SetFocus;
  end;
end;

procedure TfmIndex.tsHinarioShow(Sender: TObject);
begin
  PaginaMenuAtiva(bsHinario,tsHinario);
  marcaAbaAberta(tsHinario);

  txtHinoChange(Sender);
  txtHino.SetFocus;
end;

procedure TfmIndex.tsItensAgendadosShow(Sender: TObject);
begin
  PaginaMenuAtiva(bsItensAgendados,tsItensAgendados);
  marcaAbaAberta(tsItensAgendados);
  carrega_opc := True;

  if (loadCol.Strings.Values['ITENS_AGENDADOS'] <> 'okf') then
  begin
    loadCol.Strings.Values['ITENS_AGENDADOS'] := 'okf';
    cbRemoveItensAgendados.Checked := (lerParam('Itens Agendados', 'RemovePassados', '1') = '1');

    if not DM.cdsCategoriasItensAgendados.Active then
    begin
      DM.cdsCategoriasItensAgendados.CreateDataSet;
      DM.cdsCategoriasItensAgendados.IndexName := '';
      DM.cdsCategoriasItensAgendados.IndexFieldNames := 'NOME';
    end;

    if (FileExists(dir_dados + 'itensAgendadosCategorias.xml')) then
      CarregaXML(DM.cdsCategoriasItensAgendados, dir_dados + 'itensAgendadosCategorias.xml');
    DM.cdsCategoriasItensAgendados.Open;
    { o grid mostra so o nome da categoria, como no Delphi }
    if DM.cdsCategoriasItensAgendados.FindField('ID') <> nil then
      DM.cdsCategoriasItensAgendados.FieldByName('ID').Visible := False;


    if not DM.cdsItensAgendados.Active then
    begin
      DM.cdsItensAgendados.CreateDataSet;
      DM.cdsItensAgendados.IndexName := '';
      DM.cdsItensAgendados.IndexFieldNames := 'DATA';
    end;

    if not DM.cdsItensAgendadosClone.Active then
    begin
      DM.cdsItensAgendadosClone.CreateDataSet;
      DM.cdsItensAgendadosClone.IndexName := '';
      DM.cdsItensAgendadosClone.IndexFieldNames := 'DATA';
    end;

    if (FileExists(dir_dados + 'itensAgendados.xml')) then
    begin
      CarregaXML(DM.cdsItensAgendados, dir_dados + 'itensAgendados.xml');
      CarregaXML(DM.cdsItensAgendadosClone, dir_dados + 'itensAgendados.xml');
    end;
    DM.cdsItensAgendados.Open;
    DM.cdsItensAgendadosClone.Open;

    if cbRemoveItensAgendados.Checked  then removeItensAgendadosPassados;
  end;
  { RowCount/ColCount do TDBCtrlGrid: o TDBGrid mostra todas as linhas }

  carrega_opc := False;
end;

procedure TfmIndex.txtHinoChange(Sender: TObject);
var
  valor: string;
  nr: integer;
  c: integer;
  letra: string;
begin
  pnlreHino.Visible := False;
  valor := trim(txtHino.Text);
  stHinos0.Caption := '';
  if trim(valor) <> '' then
  begin
    val(txtHino.Text, nr, c);
    if c = 0 then
    begin
      stHinos0.Caption := fIniciando.Translate('Buscando nº: ') + valor;
    end
    else
    begin
      stHinos0.Caption := fIniciando.Translate('Buscando nome: ')+'''' + valor + '''';
    end;
  end;

  DM.qrHINOS.Close;
  DM.qrHINOS.ParamByName('VALOR').AsString := fmIndex.termo_busca(valor);
  DM.qrHINOS.Open;

  if (DM.qrHINOS.RecordCount = 1) then
  begin
    reHino.Lines.Clear;
    DM.qrLETRA.Close;
    DM.qrLETRA.ParamByName('MUSICA').Value := DM.qrHINOS.fieldbyname('ID').AsInteger;
    DM.qrLETRA.Open;
    while not DM.qrLETRA.Eof do
    begin
      letra := '';
      if (DM.qrLETRA.fieldbyname('LETRA_AUX').AsString <> '') then
        letra := letra+'['+DM.qrLETRA.fieldbyname('LETRA_AUX').AsString+'] ';

      letra := letra+DM.qrLETRA.fieldbyname('LETRA').AsString;
      letra := StringReplace(letra, #13#10, ' ', [rfIgnoreCase, rfReplaceAll]);
      reHino.Lines.Add(letra);
      DM.qrLETRA.Next;
    end;

    pnlreHino.Height := DBGrid1.Height - stHinos.Height - 22;
    pnlreHino.Top := 0;
    formataTexto(reHino);
    pnlreHino.Visible := true;
  end
  else
  begin
    pnlreHino.Visible := False;
  end;

  corCampoBusca(DM.qrHinos, txtHino, DBGrid1);
  stHinos1.Caption := qtItens(DM.qrHinos,'hino encontrado','hinos encontrados','Nenhum hino encontrado');;
end;

procedure TfmIndex.corCampoBusca(Query: TDataSet; Campo: TEdit; aGrade: TDBGrid);
begin
  { Port: o Delphi escondia/mostrava a VScrollBar da grade com skin; no LCL a
    barra da TDBGrid aparece sozinha quando ha linhas a rolar. }
  if (Query.Active = false) or (Query.RecordCount > 0) then
  begin
    Campo.Font.Color := CorOu(layoutValue.Strings.Values['cor_texto_input'], clWindowText);
  end
  else
  begin
    Campo.Font.Color := clRed;
  end;
end;

procedure TfmIndex.corCapaProgramaChangeColor(Sender: TObject);
begin
  pnlImagemCapa.Color := TfmColorButton(Sender).ColorValue;
  gravaParam('Config', 'Cor Fundo', ColorToString(TfmColorButton(Sender).ColorValue));
end;


procedure TfmIndex.corFundoMusicaChangeColor(Sender: TObject);
begin
  gravaParam('Musicas', 'Cor Fundo', ColorToString(TfmColorButton(Sender).ColorValue));
end;

procedure TfmIndex.corTextoAuxMusicaChangeColor(Sender: TObject);
begin
  gravaParam('Musicas', 'Cor Texto Aux', ColorToString(TfmColorButton(Sender).ColorValue));
end;

procedure TfmIndex.corTextoMusicaChangeColor(Sender: TObject);
begin
  gravaParam('Musicas', 'Cor Texto', ColorToString(TfmColorButton(Sender).ColorValue));
end;

procedure TfmIndex.corTextoRepetidoChangeColor(Sender: TObject);
begin
  gravaParam('Musicas', 'Cor Texto Repetido', ColorToString(TfmColorButton(Sender).ColorValue));
end;

procedure TfmIndex.corTituloMusicaChangeColor(Sender: TObject);
begin
  gravaParam('Musicas', 'Cor Titulo', ColorToString(TfmColorButton(Sender).ColorValue));
end;

function TfmIndex.qtItens(Query: TDataSet; texto_sing,
  texto_plu,texto_nenh: string): string;
begin
  if Query.Active = false then
    result := texto_nenh
  else if Query.RecordCount > 1 then
//    result := inttostr(Query.RecordCount) +' '+ texto_plu
    result := ''
  else if Query.RecordCount = 1 then
    result := inttostr(Query.RecordCount) +' '+ texto_sing
  else
    result := texto_nenh;
end;

procedure TfmIndex.DBGrid1DblClick(Sender: TObject);
begin
  if (rbHinoTipo.ItemIndex = 0) then btHinoSlideMusicaClick(btHinoSlideMusica)
  else if (rbHinoTipo.ItemIndex = 1) then btHinoSlideMusicaClick(btHinoSlideMusicaPB)
  else if (rbHinoTipo.ItemIndex = 2) then btHinoSlideMusicaClick(btHinoSlideMusicaSA)
  else btHinoSlideMusicaClick(Sender);
end;

procedure TfmIndex.DBGrid1NDblClick(Sender: TObject);
begin
  if (rbHinoTipoN.ItemIndex = 0) then btHinoSlideMusicaNClick(btHinoSlideMusica)
  else if (rbHinoTipoN.ItemIndex = 1) then btHinoSlideMusicaNClick(btHinoSlideMusicaPB)
  else if (rbHinoTipoN.ItemIndex = 2) then btHinoSlideMusicaNClick(btHinoSlideMusicaSA)
  else btHinoSlideMusicaNClick(Sender);
end;

procedure TfmIndex.txtHinoKeyPress(Sender: TObject; var Key: Char);
begin
  if Key = #13 then
  begin
    Key := #0;
    DBGrid1DblClick(Sender);
  end;
end;

procedure TfmIndex.txtHinoNChange(Sender: TObject);
var
  valor: string;
  nr: integer;
  c: integer;
  letra: string;
begin
  pnlreHinoN.Visible := False;
  valor := trim(txtHinoN.Text);
  stHinos0N.Caption := '';
  if trim(valor) <> '' then
  begin
    val(txtHinoN.Text, nr, c);
    if c = 0 then
    begin
      stHinos0N.Caption := fIniciando.Translate('Buscando nº: ') + valor;
    end
    else
    begin
      stHinos0N.Caption := fIniciando.Translate('Buscando nome: ')+'''' + valor + '''';
    end;
  end;

  DM.qrHINOSN.Close;
  DM.qrHINOSN.ParamByName('VALOR').AsString := fmIndex.termo_busca(valor);
  DM.qrHINOSN.Open;

  if (DM.qrHINOSN.RecordCount = 1) then
  begin
    reHinoN.Lines.Clear;
    DM.qrLETRA.Close;
    DM.qrLETRA.ParamByName('MUSICA').Value := DM.qrHINOSN.fieldbyname('ID').AsInteger;
    DM.qrLETRA.Open;
    while not DM.qrLETRA.Eof do
    begin
      letra := '';
      if (DM.qrLETRA.fieldbyname('LETRA_AUX').AsString <> '') then
        letra := letra+'['+DM.qrLETRA.fieldbyname('LETRA_AUX').AsString+'] ';

      letra := letra+DM.qrLETRA.fieldbyname('LETRA').AsString;
      letra := StringReplace(letra, #13#10, ' ', [rfIgnoreCase, rfReplaceAll]);
      reHinoN.Lines.Add(letra);
      DM.qrLETRA.Next;
    end;

    pnlreHinoN.Height := DBGrid1N.Height - stHinosN.Height - 22;
    pnlreHinoN.Top := 0;
    formataTexto(reHinoN);
    pnlreHinoN.Visible := true;
  end
  else
  begin
    pnlreHinoN.Visible := False;
  end;

  corCampoBusca(DM.qrHinosN, txtHinoN, DBGrid1N);
  stHinos1N.Caption := qtItens(DM.qrHinosN,'hino encontrado','hinos encontrados','Nenhum hino encontrado');
end;

procedure TfmIndex.txtHinoNKeyPress(Sender: TObject; var Key: Char);
begin
  if Key = #13 then
  begin
    Key := #0;
    DBGrid1NDblClick(Sender);
  end;
end;

procedure TfmIndex.txtBibLocalizaKeyPress(Sender: TObject; var Key: Char);
begin
  if Key = #13 then
  begin
    Key := #0;
    btBibLocalizaClick(Sender);
  end;
end;

var
  { abertura de musica em andamento (ver abreLetraMusica) }
  AbrindoMusica: Boolean = False;

{ Uma pergunta so para tudo que falta na musica, no lugar de uma por arquivo.
  Devolve o botao escolhido: mrYes ja tentou baixar (o chamador reconfere os
  arquivos), mrAll pede a verificacao do acervo inteiro (quem abre e o
  chamador, porque ela demora e a musica tem de sair da frente antes), mrNo
  segue sem baixar. mrNone quando nao havia o que perguntar.

  A lista e do chamador: aqui ela so e lida.

  Cada Translate recebe uma linha so: o arquivo de idioma e nome=valor, e uma
  quebra de linha dentro da chave o corromperia.

  Port: QuestionDlg (uMensagens) no lugar do TTaskDialog, como nas demais
  perguntas. A caixa e modal com laco de mensagens proprio: o pedido da API
  que abriu a musica estoura o prazo e responde UI_BUSY sem travar nada. }
function TfmIndex.resolveArquivosFaltando(lista: TStringList;
  qtdAudio, qtdImagens: Integer): TModalResult;
var
  total: Integer;
  descricao, texto: string;
begin
  Result := mrNone;
  if (lista = nil) or (lista.Count <= 0) then
    Exit;

  total := qtdAudio + qtdImagens;

  descricao := '';
  if (qtdAudio > 0) then
    descricao := fIniciando.Translate('o áudio');
  if (qtdImagens > 0) then
  begin
    if (descricao <> '') then
      descricao := descricao + ' ' + fIniciando.Translate('e') + ' ';
    if (qtdImagens = 1)
      then descricao := descricao + fIniciando.Translate('1 imagem de fundo')
      else descricao := descricao + IntToStr(qtdImagens) + ' ' +
        fIniciando.Translate('imagens de fundo');
  end;

  if (total = 1)
    then texto := fIniciando.Translate('1 arquivo em falta')
    else texto := IntToStr(total) + ' ' +
      fIniciando.Translate('arquivos em falta');
  texto := fIniciando.Translate('Esta música tem arquivos que ainda não foram baixados.') +
    LineEnding + LineEnding + texto + ': ' + descricao + '.';

  Result := PerguntaArquivosFalta(texto, TITULO,
    fIniciando.Translate('Verificar tudo'), fIniciando.Translate('Baixar esta'),
    fIniciando.Translate('Não baixar'));
  if (Result = mrNo) then
    descartaEscDaPergunta;

  if (Result = mrYes) then
  begin
    fIniciando.AppCreateForm(TfAtualiza, fAtualiza);
    fAtualiza.cancela := False;
    fAtualiza.arquivos := lista;
    try
      fAtualiza.ShowModal;
    finally
      { fAtualiza e reaproveitado: nao fica apontando para a lista alheia }
      fAtualiza.arquivos := nil;
    end;
  end;
end;

{ A verificacao do acervo inteiro. Fica em metodo proprio porque quem escolhe
  "Verificar tudo" precisa primeiro se livrar do que estiver na frente - a
  musica, por exemplo - antes de encarar uma varredura demorada. }
procedure TfmIndex.abreVerificacaoArquivos;
begin
  fIniciando.AppCreateForm(TfArquivosFalta, fArquivosFalta);
  fArquivosFalta.ShowModal;
end;

{ Um aviso so para tudo que continuou faltando depois da tentativa. }
procedure TfmIndex.avisaArquivosNaoBaixados(falhas: Integer;
  semAudio, semImagem: Boolean);
var
  aviso: string;
begin
  if (falhas <= 0) then
    Exit;

  if (falhas = 1)
    then aviso := fIniciando.Translate('Não foi possível baixar 1 arquivo!')
    else aviso := IntToStr(falhas) + ' ' +
      fIniciando.Translate('arquivos não puderam ser baixados!');

  if semAudio then
    aviso := aviso + LineEnding +
      fIniciando.Translate('Os slides serão executados sem áudio.');
  if semImagem then
    aviso := aviso + LineEnding +
      fIniciando.Translate('A tela ficará preta onde faltar imagem.');

  Application.MessageBox(PChar(aviso), TITULO, mb_ok + mb_iconerror);
  descartaEscDaPergunta;
end;

{ "Verificar tudo" escolhido durante a carga da musica. Port: o original posta
  uma mensagem para a propria janela, porque ela nao pode ser fechada de dentro
  do FormActivate; aqui e a fila assincrona da LCL. Durante a abertura
  (AbrindoMusica) quem agenda e o abreLetraMusica, depois de terminar: o
  ProcessMessages da abertura rodaria a verificacao no meio dela. }
procedure TfmIndex.agendaVerificacaoArquivos;
begin
  if not AbrindoMusica then
    Application.QueueAsyncCall(@fechaMusicaEVerifica, 0);
end;

procedure TfmIndex.fechaMusicaEVerifica(Data: PtrInt);
begin
  { ja fechada ou trocada por outra musica: a verificacao foi pedida e abre
    do mesmo jeito }
  if (fMusica <> nil) and fMusica.fecharPorVerificacao then
  begin
    fMusica.fecharPorVerificacao := False;
    fMusica.Close;
    DescartaForm(fMusica);
  end;
  { o FormClose agenda a volta do foco para a lista de musicas; ela nao pode
    passar na frente da verificacao, entao fica para depois }
  if FTimerFocoLista <> nil then
    FTimerFocoLista.Enabled := False;
  abreVerificacaoArquivos;
  if (fListaMusica <> nil) and fListaMusica.Visible then
    FocaListaMusica;
end;

procedure TfmIndex.abreArquivoMusica(musicaID: Integer; album, url: string);
var
  musica, rel: string;
  lista: TStringList;
  escolha: TModalResult;
begin
  if (url = '') then
  begin
    DM.qrMUSICA.Close;
    DM.qrMUSICA.ParamByName('ID').Value := musicaID;
    DM.qrMUSICA.Open;
    album := DM.qrMUSICA.FieldByName('ALBUM').AsString;
    url := DM.qrMUSICA.FieldByName('URL').AsString;
    DM.qrMUSICA.Close;
  end;
  { rel no formato do banco (\\ p/ Locate); musica no formato do SO }
  rel := 'config\musicas\' + album + '\' + url;
  musica := caminhoDoSistema(dir_config + 'musicas' + PathDelim + album +
    PathDelim + url);
  musica := audioComAlternativaMp3(musica);
  if not (FileExists(musica)) then
  begin
    lista := TStringList.Create;
    try
      lista.Add(rel);
      escolha := resolveArquivosFaltando(lista, 1, 0);
    finally
      lista.Free;
    end;

    if (escolha = mrAll) then
      abreVerificacaoArquivos
    else if (escolha <> mrYes) then
      Exit;

    if not (FileExists(musica)) then
    begin
      avisaArquivosNaoBaixados(1, False, False);
      Exit;
    end;
  end;

  fmIndex.abrirArquivo(musica);
end;

procedure TfmIndex.abreLetra(ID: integer; BUSCA: string);
begin
  fIniciando.AppCreateForm(TfLetra, fLetra);
  fLetra.id_mus := ID;
  fLetra.txtLocaliz.Text := BUSCA;
  fLetra.txtLocalizChange(nil);
  fLetra.ShowModal;
end;

procedure TfmIndex.abreLetraMusica(tipo: string;ppar: string;musicaID: Integer;audio:boolean);
begin
  { O Show e o ProcessMessages da abertura rodam o laco de mensagens no meio
    dela. Um clique duplicado chegava aqui de novo, aninhado: a projecao em
    criacao era fechada e trocada por outra, e o ponteiro fMusica perdia a
    primeira. Ignora a chamada aninhada. }
  if AbrindoMusica then
  begin
    gravaLog('abreLetraMusica: ignorada (abertura em andamento) musicaID=' + IntToStr(musicaID));
    Exit;
  end;
  AbrindoMusica := True;
  try
    abreLetraMusicaInterno(tipo, ppar, musicaID, audio);
  finally
    AbrindoMusica := False;
  end;
  if (fMusica <> nil) and fMusica.fecharPorVerificacao then
    agendaVerificacaoArquivos;
end;

procedure TfmIndex.abreLetraMusicaInterno(tipo: string;ppar: string;musicaID: Integer;audio:boolean);
var
  mon,monitor_ret,monitor_ope: integer;
begin
  mon := strtoint(lerParam('Musicas', 'Monitor', '2'));
  monitor_ret := strtoint(lerParam('Musicas', 'MonitorRetorno', '3'));
  monitor_ope := strtoint(lerParam('Musicas', 'MonitorOperador', '1'));

  mon := IndiceMonitor(mon);

  monitor_ret := IndiceMonitor(monitor_ret);

  monitor_ope := IndiceMonitor(monitor_ope);

  if fMusica <> nil then
  begin
    fMusica.Close;
    DescartaForm(fMusica);
  end;

  if fMusicaOperador <> nil then
  begin
    fMusicaOperador.Close;
    DescartaForm(fMusicaOperador);
  end;

  if fMusicaRetorno <> nil then
  begin
    fMusicaRetorno.Close;
    DescartaForm(fMusicaRetorno);
  end;

  fIniciando.AppCreateForm(TfMusicaOperador, fMusicaOperador);
  fIniciando.AppCreateForm(TfMusicaRetorno, fMusicaRetorno);

  if (lerParam('Musicas', 'ModoOperador', '1') = '1') then
  begin
    fMusicaOperador.lblTempo.Caption := '';
    fMusicaOperador.gSlide.Position := 0;
    fMusicaOperador.gSlideTotal.Position := 0;
    fMusicaOperador.lblSlides.Caption := '';
    fMusicaOperador.pnlProgress.Visible := audio;
    fMusicaOperador.btPausePlay.Visible := audio;
    PreparaOperador(monitor_ope);
  end;

  if (lerParam('Musicas', 'ModoRetorno', '1') = '1') then
  begin
    fMusicaRetorno.lblTempo.Caption := '';
    fMusicaRetorno.gSlide.Position := 0;
    fMusicaRetorno.gSlideTotal.Position := 0;
    fMusicaRetorno.lblSlides.Caption := '';
    fMusicaRetorno.pnlProgress.Visible := audio;
    fMusicaRetorno.Left := monitorInfo(monitor_ret).Left;
    fMusicaRetorno.Top := monitorInfo(monitor_ret).Top;
    fMusicaRetorno.Width := monitorInfo(monitor_ret).Width;
    fMusicaRetorno.Height := monitorInfo(monitor_ret).Height;
  end;

  { A retorno precisa estar mostrada (com o tamanho final) antes de a
    projecao calcular o texto: o Qt so aplica o tamanho depois do Show. }
  if (lerParam('Musicas', 'ModoRetorno', '1') = '1') then
  begin
    fMusicaRetorno.Show;
    fMusicaRetorno.SetBounds(monitorInfo(monitor_ret).Left, monitorInfo(monitor_ret).Top,
      monitorInfo(monitor_ret).Width, monitorInfo(monitor_ret).Height);
  end;

  fIniciando.AppCreateForm(TfMusica, fMusica);
  fMusica.AlphaBlend := True;
  fMusica.AlphaBlendValue := 0;

  fMusica.tipo := tipo;
  fMusica.param := ppar;
  fMusica.musicaID := musicaID;
  fMusica.albumID := 0;
  fMusica.audio := audio;
  fMusica.inicio := false;
  fMusica.monitor := mon;
  gravaLog('abreLetraMusica: tipo=' + tipo + ' ppar=' + ppar + ' musicaID=' + IntToStr(musicaID) + ' audio=' + BoolToStr(audio));

  if ckMusicaJanela.Checked then
    fMusica.BorderStyle := bsNone
  else
    fMusica.BorderStyle := bsSizeable;

  { No Qt6 a janela so recebe o tamanho definitivo depois de Show; se
    ajustaTexto rodar antes disso a letra fica fora de centro. Define os
    limites antes de exibir (o OnActivate/FormActivate ja usa o tamanho
    final). }
  if (pnlModDes.Visible) then
  begin
    fMusica.Left := StrToInt(lerParam('Desenvolvedor', 'SlideLeft', IntToStr(monitorInfo(mon).Left)));
    fMusica.Top := StrToInt(lerParam('Desenvolvedor', 'SlideTop', IntToStr(monitorInfo(mon).Top)));
    fMusica.Width := StrToInt(lerParam('Desenvolvedor', 'SlideWidth', IntToStr(monitorInfo(mon).Width)));
    fMusica.Height := StrToInt(lerParam('Desenvolvedor', 'SlideHeight', IntToStr(monitorInfo(mon).Height)));
  end
  else
  begin
    if (fMusica.BorderStyle = bsNone) then
    begin
      fMusica.Left := monitorInfo(mon).Left;
      fMusica.Top := monitorInfo(mon).Top;
      fMusica.Width := monitorInfo(mon).Width;
      fMusica.Height := monitorInfo(mon).Height;
    end
    else
    begin
      fMusica.Left := monitorInfo(mon).Left;
      fMusica.Top := monitorInfo(mon).Top;
      fMusica.Width := 800;
      fMusica.Height := 600;
    end;
  end;

  fMusica.show;
  if not pnlModDes.Visible then
  begin
    { Reaplica a posicao do monitor depois do Show (como no Delphi). }
    if fMusica.BorderStyle = bsNone then
      fMusica.SetBounds(monitorInfo(mon).Left, monitorInfo(mon).Top,
        monitorInfo(mon).Width, monitorInfo(mon).Height)
    else
      fMusica.SetBounds(monitorInfo(mon).Left, monitorInfo(mon).Top, 800, 600);
  end;

  { No Qt6 o Show nem sempre dispara OnActivate quando outra janela do
    operador ja esta ativa. Forcar o ProcessMessages para permitir que o
    OnActivate dispare naturalmente. Evita chamar FormActivate diretamente,
    que causava Access Violation ao reutilizar o form apos um Close. }
  Application.ProcessMessages;
  { Se o OnActivate nao disparou (Qt6 com outra janela ativa), o dataset da
    projecao nao e criado e o operador fica sem lista e com "inactive dataset"
    nos cliques. Mesma garantia do caminho de album. }
  if not fMusica.inicio then
    fMusica.FormActivate(nil);

  { "Verificar tudo": a musica vai ser fechada, nao mostra o resto }
  if fMusica.fecharPorVerificacao then
    Exit;

  { O operador e a retorno so aparecem depois que a projecao carregou os
    slides: assim o dataset ja esta aberto quando o operador ativa. }
  if (lerParam('Musicas', 'ModoOperador', '1') = '1') then
  begin
    fMusicaOperador.Show;
    fMusicaOperador.WindowState := wsMaximized;
  end;

  { Delphi: a projecao e a ultima a ser mostrada e fica por cima do operador.
    Aqui o operador aparece depois (ver acima), entao a projecao volta para a
    frente; sem isso, na primeira abertura o operador cobre a projecao. }
  if fMusica <> nil then
    fMusica.BringToFront;

  { O texto do operador foi centralizado antes de a janela ter o tamanho
    final (area da letra ainda 419px); deixa o Qt aplicar o tamanho e recalcula. }
  Application.ProcessMessages;
  if fMusica <> nil then
    fMusica.ajustaTexto;

  if fMusica <> nil then
    fMusica.ReajustaFundoOperador;
  fadeJanela(fMusica, 255);
end;

{ Tela do Operador: MAXIMIZADA (borda normal, respeitando os paineis do
  sistema), como no Delphi (WindowState=wsMaximized, bsSizeable). O port
  tinha BorderStyle=bsNone e SetBounds com o retangulo INTEIRO do monitor,
  o que equivale a tela cheia; tela cheia e so da projecao (fMusica).
  Ordem: sai de maximizado, posiciona na area de trabalho do monitor
  escolhido (assim o gerenciador de janelas maximiza nesse monitor e, se
  ignorar o maximize, a janela ja ocupa a area util), Show e entao
  WindowState := wsMaximized. }
procedure TfmIndex.PreparaOperador(idxMonitor: Integer);
var
  mi: TMonitorInfo;
  m: TMonitor;
  r: TRect;
begin
  mi := monitorInfo(idxMonitor);
  m := Screen.MonitorFromPoint(Point(mi.Left + mi.Width div 2,
    mi.Top + mi.Height div 2), mdNearest);
  //Area util calculada por monitor (ver uAreaUtil): o WorkareaRect do Qt
  //nao desconta o painel quando os monitores tem alturas diferentes
  if m <> nil then
    r := AreaUtilDoMonitor(m)
  else
    r := Bounds(mi.Left, mi.Top, mi.Width, mi.Height);
  if fMusicaOperador.WindowState <> wsNormal then
    fMusicaOperador.WindowState := wsNormal;
  fMusicaOperador.SetBounds(r.Left, r.Top, r.Right - r.Left, r.Bottom - r.Top);
end;

{ Lista de musicas de uma coletanea, "modal" como no Delphi, mas sem o modal
  do Qt. No Qt6 o ShowModal marca a janela como QtApplicationModal: o Qt
  bloqueia teclado/mouse de TODAS as outras janelas, inclusive as abertas
  depois (projecao, operador, retorno). Projetando a partir da lista, o ESC
  no operador nao chegava ao FormKeyUp e a confirmacao "Deseja fechar os
  slides?" so aparecia depois de fechar a lista. No VCL o modal so desativa
  as janelas que ja existiam, e e isso que se reproduz aqui: desativa a
  janela principal, mostra a lista e espera ela fechar. }
procedure TfmIndex.MostraListaMusica;
begin
  {$IFDEF MSWINDOWS}
  fListaMusica.ShowModal;
  {$ELSE}
  Enabled := False;
  try
    fListaMusica.Show;
    { O form e reaproveitado (AppCreateForm nao recria; fechar so esconde) e
      a capa/lista sao carregadas no FormActivate quando inicio=False. Com
      Show, na 2a abertura o LCL ainda tem a lista como ActiveForm (a
      principal estava desativada) e o OnActivate nao dispara: o titulo
      mudava, mas capa e musicas ficavam da coletanea anterior. Garante a
      carga; FormActivate e idempotente (guarda por inicio). }
    Application.ProcessMessages;
    if fListaMusica.Visible and (not fListaMusica.inicio) then
      fListaMusica.FormActivate(fListaMusica);
    while fListaMusica.Visible and (not Application.Terminated) do
      Application.HandleMessage;
  finally
    Enabled := True;
  end;
  if not Application.Terminated then
    BringToFront;
  {$ENDIF}
end;

{ Chamado no FormClose da projecao. Fechar o slide pelo operador segue:
  FormClose do operador -> fMusica.Close -> FormClose da projecao -> o
  operador so e escondido depois. Trazer a lista para a frente ali era
  cedo demais: em seguida o operador sumia e o gerenciador de janelas
  dava o foco para outra janela. O timer roda depois de todas fecharem. }
procedure TfmIndex.FocaListaMusica;
begin
  if FTimerFocoLista = nil then
  begin
    FTimerFocoLista := TTimer.Create(Self);
    FTimerFocoLista.Interval := 200;
    FTimerFocoLista.OnTimer := @TimerFocoListaTick;
  end;
  FTimerFocoLista.Enabled := False;
  FTimerFocoLista.Tag := 0;
  FTimerFocoLista.Enabled := True;
end;

procedure TfmIndex.TimerFocoListaTick(Sender: TObject);
begin
  FTimerFocoLista.Enabled := False;
  if (fListaMusica = nil) or (not fListaMusica.Visible) then
    Exit;
  { outra musica ja foi projetada nesse intervalo: nao rouba o foco }
  if (fMusica <> nil) and fMusica.Visible then
    Exit;

  if FTimerFocoLista.Tag = 0 then
  begin
    { 1a etapa: pedido normal de ativacao. Basta onde o sistema grafico
      aceita que o programa ative a propria janela. }
    fListaMusica.BringToFront;
    try
      if fListaMusica.CanFocus then
        fListaMusica.SetFocus;
    except
    end;
    { 2a etapa logo depois: confere o resultado, seja qual for o ambiente }
    FTimerFocoLista.Tag := 1;
    FTimerFocoLista.Enabled := True;
  end
  else
  begin
    FTimerFocoLista.Tag := 0;
    { O pedido de ativacao pode ser ignorado: Wayland sem xdg_activation_v1,
      gerenciador X11 com prevencao de roubo de foco etc. Nesses casos quem
      escolhe o foco e o sistema grafico, e uma janela recem-mostrada o
      recebe. Decide pelo resultado (lista nao ficou ativa), nao pelo
      ambiente. Hide+Show no mesmo tick nao encerra o laco de
      MostraListaMusica (ele so confere Visible depois que este evento
      retorna) nem recarrega a lista (inicio ja e True). }
    if not fListaMusica.Active then
    begin
      fListaMusica.Hide;
      fListaMusica.Show;
    end;
  end;
end;

procedure TfmIndex.abreLetraMusicaAlbum(albumID: Integer;musicaID: Integer);
var
  mon, monitor_ret, monitor_ope: integer;
begin
  mon := strtoint(lerParam('Musicas', 'Monitor', '2'));
  mon := IndiceMonitor(mon);

  monitor_ret := strtoint(lerParam('Musicas', 'MonitorRetorno', '3'));
  monitor_ret := IndiceMonitor(monitor_ret);

  monitor_ope := strtoint(lerParam('Musicas', 'MonitorOperador', '1'));
  monitor_ope := IndiceMonitor(monitor_ope);

  if fMusica <> nil then
  begin
    fMusica.Close;
    DescartaForm(fMusica);
  end;


  if fMusicaOperador <> nil then
  begin
    fMusicaOperador.Close;
    DescartaForm(fMusicaOperador);
  end;

  if fMusicaRetorno <> nil then
  begin
    fMusicaRetorno.Close;
    DescartaForm(fMusicaRetorno);
  end;

  fIniciando.AppCreateForm(TfMusicaOperador, fMusicaOperador);

  {
    O fMusicaRetorno precisa existir mesmo quando o modo retorno está
    desligado: o fmMusica o acessa em dezenas de pontos protegido apenas pela
    configuração ModoRetorno, e não por verificação de nulo.

    Esta rotina não o criava. Quem usasse "Reproduzir Todas" sem ter aberto
    uma música antes recebia violação de acesso, porque o formulário era nil.
    Abrir uma música primeiro mascarava o problema: o caminho normal o cria, e
    formulários aqui só são escondidos, nunca liberados - então o ponteiro
    continuava válido depois.
  }
  fIniciando.AppCreateForm(TfMusicaRetorno, fMusicaRetorno);

  if (lerParam('Musicas', 'ModoOperador', '1') = '1') then
  begin
    fMusicaOperador.pnlErroMsg.Visible := false;
    fMusicaOperador.lblTempo.Caption := '';
    fMusicaOperador.gSlide.Position := 0;
    fMusicaOperador.gSlideTotal.Position := 0;
    fMusicaOperador.lblSlides.Caption := '';
    fMusicaOperador.pnlProgress.Visible := true;
    fMusicaOperador.btPausePlay.Visible := true;
    PreparaOperador(monitor_ope);
  end;

  //Mesmo tratamento do caminho normal (abreLetraMusica)
  if (lerParam('Musicas', 'ModoRetorno', '1') = '1') then
  begin
    fMusicaRetorno.lblTempo.Caption := '';
    fMusicaRetorno.gSlide.Position := 0;
    fMusicaRetorno.gSlideTotal.Position := 0;
    fMusicaRetorno.lblSlides.Caption := '';
    fMusicaRetorno.pnlProgress.Visible := true;
    fMusicaRetorno.Left := monitorInfo(monitor_ret).Left;
    fMusicaRetorno.Top := monitorInfo(monitor_ret).Top;
    fMusicaRetorno.Width := monitorInfo(monitor_ret).Width;
    fMusicaRetorno.Height := monitorInfo(monitor_ret).Height;
  end;

  { A retorno precisa estar mostrada (com o tamanho final) antes de a
    projecao calcular o texto: o Qt so aplica o tamanho depois do Show. }
  if (lerParam('Musicas', 'ModoRetorno', '1') = '1') then
  begin
    fMusicaRetorno.Show;
    fMusicaRetorno.SetBounds(monitorInfo(monitor_ret).Left, monitorInfo(monitor_ret).Top,
      monitorInfo(monitor_ret).Width, monitorInfo(monitor_ret).Height);
  end;

  fIniciando.AppCreateForm(TfMusica, fMusica);
  fMusica.AlphaBlend := True;
  fMusica.AlphaBlendValue := 0;

  fMusica.musicaID := musicaID;
  fMusica.albumID := albumID;
  fMusica.tipo := 'BD';
  fMusica.audio := true;
  fMusica.inicio := false;
  fMusica.monitor := mon;

  if ckMusicaJanela.Checked then
    fMusica.BorderStyle := bsNone
  else
    fMusica.BorderStyle := bsSizeable;

  if pnlModDes.Visible then
  begin
    fMusica.Left := StrToInt(lerParam('Desenvolvedor', 'SlideLeft', IntToStr(monitorInfo(mon).Left)));
    fMusica.Top := StrToInt(lerParam('Desenvolvedor', 'SlideTop', IntToStr(monitorInfo(mon).Top)));
    fMusica.Width := StrToInt(lerParam('Desenvolvedor', 'SlideWidth', IntToStr(monitorInfo(mon).Width)));
    fMusica.Height := StrToInt(lerParam('Desenvolvedor', 'SlideHeight', IntToStr(monitorInfo(mon).Height)));
  end
  else
  begin
    fMusica.Left := monitorInfo(mon).Left;
    fMusica.Top := monitorInfo(mon).Top;
    fMusica.Width := monitorInfo(mon).Width;
    fMusica.Height := monitorInfo(mon).Height;
  end;

  fMusica.show;
  if not pnlModDes.Visible then
  begin
    { Reaplica a posicao do monitor depois do Show (como no Delphi). }
    if fMusica.BorderStyle = bsNone then
      fMusica.SetBounds(monitorInfo(mon).Left, monitorInfo(mon).Top,
        monitorInfo(mon).Width, monitorInfo(mon).Height)
    else
      fMusica.SetBounds(monitorInfo(mon).Left, monitorInfo(mon).Top, 800, 600);
  end;

  { Mesmo tratamento do caminho normal: o Qt6 pode nao disparar OnActivate
    quando outra janela do operador ja esta ativa. }
  if not fMusica.inicio then
    fMusica.FormActivate(nil);

  { "Verificar tudo": a musica vai ser fechada, nao mostra o resto }
  if fMusica.fecharPorVerificacao then
    Exit;

  { O operador so aparece depois que a projecao carregou os slides. }
  if (lerParam('Musicas', 'ModoOperador', '1') = '1') then
  begin
    fMusicaOperador.Show;
    fMusicaOperador.WindowState := wsMaximized;
  end;
  { mesma correcao do caminho normal: projecao por cima e texto recalculado
    com o tamanho final do operador }
  if fMusica <> nil then
    fMusica.BringToFront;
  Application.ProcessMessages;
  if fMusica <> nil then
    fMusica.ajustaTexto;
  if fMusica <> nil then
    fMusica.ReajustaFundoOperador;
  fadeJanela(fMusica, 255);
end;

procedure TfmIndex.abrePagina(TabSheet: TTabSheet);
var
  item: TMenuItem;
begin
  FAbaFrente := TabSheet;
  PageControl1.Visible := True;
  TabSheet.Tag := -1;
  if TabSheet.TabVisible = False then
  begin
    TabSheet.TabVisible := True;
    PageControl1.ActivePage := TabSheet;
    PageControl1.Pages[PageControl1.ActivePageIndex].PageIndex := PageControl1.PageCount - 1;

    item := TMenuItem.Create(bsPopupMenuRibon);
    item.Caption := TabSheet.Caption;
    item.ImageIndex := TabSheet.ImageIndex;
    item.OnClick := @mnSelecionaAbaClick;
    item.Checked := False;
    item.RadioItem := True;

    bsPopupMenuRibon.Items.Insert(bsPopupMenuRibon.Items.Count - 3, item);
  end
  else
    PageControl1.ActivePage := TabSheet;

  confereAbasAbertas();
  marcaAbaAberta(TabSheet);
  if TabSheet = tsColetaneasOnline then
    EstilizaBotoesOnline;
  if FAbaConteudo <> nil then
  begin
    FAbaConteudo.Visible := True;
    AjustaAlturaAbas;
    FAbaConteudo.Invalidate;
  end;
  {$IFNDEF MSWINDOWS}
  { a pagina recem-mostrada pode ter ganho widget nativo agora, no topo do Qt:
    as arestas de redimensionamento voltam para cima dela }
  AtualizaArestasRedimensionamento;
  {$ENDIF}
end;

procedure TfmIndex.abreVideoOn(videoID, videoTITULO: string);
var
  mon: integer;
  Flags: Cardinal;
begin
  if not InternetGetConnectedState(@Flags, 0) then
  begin
    application.messagebox(PChar('Não foi possível conectar à internet! Verifique sua conexão e tente novamente.'), TITULO, MB_OK + mb_iconerror);
    Exit;
  end;

  if (trim(param.Strings.Values['embed_youtube']) = '') then
  begin
    gravaParam('Config', 'UltimaConexao', '-');
    carregaParams;
  end;

  mon := strtoint(lerParam('Videos Online', 'Monitor', '2'));
  mon := IndiceMonitor(mon);

  //Reaproveita a janela em vez de criar outra: a anterior só era escondida,
  //nunca liberada, e cada uma mantém um navegador WebView2 com processo
  //próprio (~75 MB por vídeo aberto, medido)
  if fVideoOn = nil then
    fIniciando.AppCreateForm(TfVideoOn, fVideoOn);

  //O video toca num mpv em tela cheia no monitor escolhido (ver fmVideoOn).
  //False: falta mpv/yt-dlp ou o mpv nao abriu (o usuario ja foi avisado,
  //com a opcao de abrir no navegador) - o painel do player nao aparece.
  if not fVideoOn.AbreVideo(videoID, videoTITULO, mon) then
    Exit;

  //O mesmo painel usado no player de arquivos passa a controlar o vídeo
  //online. A barra só ganha escala quando o YouTube informar a duração.
  origemPlayer := 'YOUTUBE';
  pbPlayer.Position := 0;
  pbPlayer.Max := 1;
  LimpaTempoPlayer;
  lblPlayer.Caption := 'Reproduzindo: ' + videoTITULO;
  pnlPlayer.Visible := True;
  btplPlay.Down := True;
  btplPause.Down := False;

  //O intervalo do timer é 1 ms, pensado para ler a posição do MCI, que é
  //barata. Aqui cada ciclo só lê o estado guardado pela thread do mpv;
  //quatro por segundo bastam para a barra andar.
  DM.tmrPlayer.Interval := 250;
  DM.tmrPlayer.Enabled := True;
end;

{ Vídeo local do player de arquivos. O player interno (BASS) só decodifica
  áudio: o vídeo toca no mpv, em tela cheia no monitor do player, pelo mesmo
  caminho dos Vídeos On-line (fVideoOn). O painel do player o controla como
  a um vídeo on-line (origem 'YOUTUBE' = vídeo no mpv). }
procedure TfmIndex.abreVideoLocal(url: string);
var
  mon: integer;
begin
  mon := strtoint(lerParam('Player', 'Monitor', '2'));
  mon := IndiceMonitor(mon);

  if fVideoOn = nil then
    fIniciando.AppCreateForm(TfVideoOn, fVideoOn);

  //False: sem mpv, arquivo inexistente ou o mpv não abriu (o usuário já foi
  //avisado, com a opção do player padrão) - o painel não aparece
  if not fVideoOn.AbreArquivo(url, mon) then
    Exit;

  origemPlayer := 'YOUTUBE';
  pbPlayer.Position := 0;
  pbPlayer.Max := 1;
  LimpaTempoPlayer;
  lblPlayer.Caption := 'Reproduzindo: ' + ExtractFileName(url);
  pnlPlayer.Visible := True;
  btplPlay.Down := True;
  btplPause.Down := False;
  DM.tmrPlayer.Interval := 250;
  DM.tmrPlayer.Enabled := True;
end;

procedure TfmIndex.abrirArquivo(url: string;externo: Boolean;
  sairSeInvalido: Boolean);
var
  ext: string;
begin
  if url <> '' then
  begin
    gravaLog('Abrindo arquivo: '+url);
    ext := LowerCase(ExtractFileExt(url));
    if externo
      then ShellExecute(handle, nil, PChar(url), nil, nil, SW_MAXIMIZE)
    else if (ext = '.slja') or (ext = '.lja') or (ext = '.llja')
      then processaArquivo(url, sairSeInvalido)
    else if (ckPlayerAudio.Checked)
      and ((ext = '.mp3') or (ext = '.wma') or (ext = '.wav')
        or (ext = '.opus')) then
    begin
      player(url,false);
    end
    else if (ckPlayerVideo.Checked)
      and ((ext = '.mp4') or (ext = '.avi') or (ext = '.wmv') or (ext = '.mkv')
        or (ext = '.webm')) then
    begin
      player(url);
    end
    else
      ShellExecute(handle, nil, PChar(url), nil, nil, SW_MAXIMIZE);
  end;
end;

procedure TfmIndex.AbrirnoNavegador1Click(Sender: TObject);
var
  txt: string;
begin
  if (DM.cdsVideosOnPerso.Active = false) or
    (DM.cdsVideosOnPerso.RecordCount <= 0) then
  begin
    application.messagebox(PChar('Nenhum vídeo selecionado!'), TITULO, mb_ok + MB_ICONEXCLAMATION);
    Exit;
  end;

  txt := DM.cdsVideosOnPerso.FieldByName('URL').AsString;
  HlinkNavigateString(nil, PChar(txt));
end;

procedure TfmIndex.ajustaImagem(imagem: TImage; panel: TPanel;
  posicao: integer);
var
  w,h: integer;
begin
  w := imagem.Picture.Width;
  h := imagem.Picture.Height;

  imagem.Width := panel.Width;
  imagem.Height := Trunc(imagem.Width*h/w);

  if (imagem.Height < panel.Height) then
  begin
    imagem.Height := panel.Height;
    imagem.Width := Trunc(imagem.Height*w/h);
  end;

  case posicao of
    1: begin
         imagem.Top := 0;
         imagem.Left := 0;
       end;
    2: begin
         imagem.Top := 0;
         imagem.Left := Trunc((panel.Width-imagem.Width)/2);
       end;
    3: begin
         imagem.Top := 0;
         imagem.Left := (panel.Width-imagem.Width);
       end;
    4: begin
         imagem.Top := Trunc((panel.Height-imagem.Height)/2);
         imagem.Left := 0;
       end;
    5: begin
         imagem.Top := Trunc((panel.Height-imagem.Height)/2);
         imagem.Left := Trunc((panel.Width-imagem.Width)/2);
       end;
    6: begin
         imagem.Top := Trunc((panel.Height-imagem.Height)/2);
         imagem.Left := (panel.Width-imagem.Width);
       end;
    7: begin
         imagem.Top := (panel.Height-imagem.Height);
         imagem.Left := 0;
       end;
    8: begin
         imagem.Top := (panel.Height-imagem.Height);
         imagem.Left := Trunc((panel.Width-imagem.Width)/2);
       end;
    9: begin
         imagem.Top := (panel.Height-imagem.Height);
         imagem.Left := (panel.Width-imagem.Width);
       end;
    else
      begin
         imagem.Top := Trunc((panel.Height-imagem.Height)/2);
         imagem.Left := Trunc((panel.Width-imagem.Width)/2);
      end;
  end;
end;

procedure TfmIndex.AjustaLarguraCamposDBGrid(aGrade: TDBGrid);
var
  i: integer;
begin
  for i := 0 to aGrade.Columns.Count - 1 do
    aGrade.Columns[i].Width := 5 + aGrade.Canvas.TextWidth(aGrade.Columns[i].title.caption)
end;

procedure TfmIndex.tsJAShow(Sender: TObject);
var
  i: Integer;
begin

  PaginaMenuAtiva(bsColetaneas);
  marcaAbaAberta(tsJA);
  if (loadCol.Strings.Values['JA'] <> 'ok') then
  begin
    loadCol.Strings.Values['JA'] := 'ok';

    for i := sbColJA.ComponentCount - 1 downto 0 do
      sbColJA.Components[i].Free;

    fExibeColetaneas('JA_ANO', sbColJA);
  end;
end;

procedure TfmIndex.tsLiturgiaShow(Sender: TObject);
begin
  PaginaMenuAtiva(bsLiturgia,tsLiturgia);
  marcaAbaAberta(tsLiturgia);

  if (loadCol.Strings.Values['LITURGIA'] <> 'okf') then
  begin
    loadCol.Strings.Values['LITURGIA'] := 'okf';

    cbMarcarConc.Checked := (lerParam('Liturgia', 'MarcarConcluido', '1') = '1');
    cbBloqItens.Checked := (lerParam('Liturgia', 'BloquearItens', '0') = '1');
    cbAnotacoesLiturgia.Checked := (lerParam('Liturgia', 'ExibirAnotacoes', '1') = '1');

//    LiturgiaCalendarClick(nil); //ESTÁ DENTRO DE BLOQUEAR ITENS
  end;
end;

procedure TfmIndex.tsMusicasInfantisShow(Sender: TObject);
begin
  CarregaIconesCartoes;
  PaginaMenuAtiva(bsColetaneas); { ribbon da Coletaneas (como JA/Diversas) }
  marcaAbaAberta(tsMusicasInfantis);
  carrega_opc := True;

  if (loadCol.Strings.Values['INFANTIS'] <> 'okf') then
  begin
    loadCol.Strings.Values['INFANTIS'] := 'okf';

    DM.qrMUSICAS_INFANTIS.Close;
    DM.qrMUSICAS_INFANTIS.Open;
  end;
  { RowCount/ColCount da grade (ClientHeight/60, ClientWidth/350, como o
    Delphi) sao recalculados em gradeCartoesResize }

  carrega_opc := False;
end;

{ Listas do usuario em XML (videosOnUsuario.xml, coletaneasUsuario.xml).
  Como o cdsFavoritos: o DM ja deixa o TBufDataset aberto (CriaDataSet) e o
  LoadFromFile de um dataset aberto nao le nada, entao fecha antes. Arquivo
  com 0 byte (o que a gravacao quebrada do cdsVideosOnPerso deixava) ou
  ilegivel: a lista comeca vazia; se havia conteudo, uma copia .corrompido
  fica guardada antes de a proxima gravacao sobrescrever o arquivo. }
procedure TfmIndex.CarregaXMLUsuario(ds: TBufDataset; const nomeArq, descricao, indice: string);
var
  arq, copia: string;
begin
  arq := dir_dados + nomeArq;
  ds.Close;
  if FileSize(arq) > 0 then
  try
    ds.LoadFromFile(arq);
  except
    on E: Exception do
    begin
      ds.Close;
      copia := arq + '.corrompido';
      CopyFile(PChar(arq), PChar(copia), False);
      gravaLog(Format('%s: %s ilegivel (%s); copia em %s', [nomeArq, arq, E.Message, copia]));
      application.messagebox(PChar(Format('O arquivo da lista de %s está danificado ' +
        'e não pôde ser lido. A lista começa vazia; o arquivo original foi ' +
        'guardado em:%s%s', [descricao, LineEnding, copia])), TITULO, MB_OK + MB_ICONWARNING);
    end;
  end;
  if not ds.Active then
    ds.CreateDataSet;
  ds.IndexName := '';
  ds.IndexFieldNames := indice;
end;

procedure TfmIndex.tsColetaneasOnlinePersoShow(Sender: TObject);
begin
  PaginaMenuAtiva(bsConfigColetaneasOnlinePerso,tsColetaneasOnlinePerso);
  marcaAbaAberta(tsColetaneasOnlinePerso);
  { Port: a coluna Link preenche a largura pelo AutoFillColumns (descontando a
    barra de rolagem nativa); a bsSkinScrollBar24 era uma barra da skin sem
    funcao, ligada aqui, que aparecia ao lado da barra do Qt. }
  carrega_opc := True;

  if (loadCol.Strings.Values['COLETANEAS_PERSO_ONL'] <> 'okf') then
  begin
    loadCol.Strings.Values['COLETANEAS_PERSO_ONL'] := 'okf';

    CarregaXMLUsuario(DM.cdsVideosOnPerso, 'videosOnUsuario.xml', 'vídeos personalizados', 'NOME');

    btVidOnlPExcluir.Enabled := ((DM.cdsVideosOnPerso.Active = true) and (DM.cdsVideosOnPerso.RecordCount > 0));
    btVidOnlPCopiarLink.Enabled := ((DM.cdsVideosOnPerso.Active = true) and (DM.cdsVideosOnPerso.RecordCount > 0));
    btVidOnlPAbrirNaveg.Enabled := ((DM.cdsVideosOnPerso.Active = true) and (DM.cdsVideosOnPerso.RecordCount > 0));
    btVidOnlPExec.Enabled := ((DM.cdsVideosOnPerso.Active = true) and (DM.cdsVideosOnPerso.RecordCount > 0));


    stVideosOnPerso_1.caption := qtItens(DM.cdsVideosOnPerso,'vídeo encontrado','vídeos encontrados','Nenhum vídeo encontrado');
  end;
  carrega_opc := False;
end;

procedure TfmIndex.tsColetaneasOnlineShow(Sender: TObject);
begin
  PaginaMenuAtiva(bsConfigColetaneasOnline,tsColetaneasOnline);
  marcaAbaAberta(tsColetaneasOnline);
  carrega_opc := True;

  if (loadCol.Strings.Values['COLETANEAS_ONL'] <> 'okf') then
  begin
    loadCol.Strings.Values['COLETANEAS_ONL'] := 'okf';

    DM.qrONL_CANAIS.Close;
    DM.qrONL_CANAIS.Open;
    if DM.qrONL_CANAIS.RecordCount <= 0 then
      atualiza_coletaneas_web('canais')
    else
      lista_coletaneas_web('canais');
  end;
  carrega_opc := False;
end;

procedure TfmIndex.tsDiversasShow(Sender: TObject);
var
  i: integer;
begin
  PaginaMenuAtiva(bsColetaneas);
  marcaAbaAberta(tsDiversas);
  if (loadCol.Strings.Values['DIV'] <> 'ok') then
  begin
    loadCol.Strings.Values['DIV'] := 'ok';

    for i := sbColDIV.ComponentCount - 1 downto 0 do
      sbColDIV.Components[i].Free;

    fExibeColetaneas('DIV', sbColDIV);
  end;
end;

procedure TfmIndex.tsDoxologiaShow(Sender: TObject);
var
  Jpg: TJPEGImage;
  bmp: TBitmap;
  i: integer;
  dir: string;
begin
  CarregaIconesCartoes;
  PaginaMenuAtiva(bsColetaneas); { ribbon da Coletaneas (como JA/Diversas) }
  marcaAbaAberta(tsDoxologia);
  carrega_opc := True;

  if (loadCol.Strings.Values['DOXOLOGIA'] <> 'okf') then
  begin
    loadCol.Strings.Values['DOXOLOGIA'] := 'okf';

    DM.qrDOXOLOGIA_CATE.Close;
    DM.qrDOXOLOGIA_CATE.Open;
    bgDoxologiaCate.Items.Clear;
    bgDoxologiaCate.ItemIndex := -1;
    lbbgDoxologiaCate.Items.Clear;
    pnlDoxologiaMusicas.Visible := False;
    DM.ico_doxologia.Clear;
    DM.ico_doxologia.Width := 88;
    DM.ico_doxologia.Height := 88;
    bgDoxologiaCate.Style := lbOwnerDrawFixed;
    bgDoxologiaCate.ItemHeight := 92;
    bgDoxologiaCate.OnDrawItem := @bgOnlListaDrawItem;
    while not DM.qrDOXOLOGIA_CATE.eof do
    begin
      dir := dir_config + 'capas' + PathDelim;
      bgDoxologiaCate.Items.Add(DM.qrDOXOLOGIA_CATE.FieldByName('NOME').AsString);
      lbbgDoxologiaCate.Items.Add(DM.qrDOXOLOGIA_CATE.FieldByName('ID').AsString);
      i := bgDoxologiaCate.Items.Count - 1;

      Jpg := TJPEGImage.Create;
      bmp := TBitmap.Create;
      if FileExists(dir + DM.qrDOXOLOGIA_CATE.FieldByName('IMAGEM').AsString) then
        Jpg.LoadFromFile(dir + DM.qrDOXOLOGIA_CATE.FieldByName('IMAGEM').AsString);
      bmp.Assign(Jpg);
      bmp.Height := 88;
      bmp.Width := 88;
      DM.ico_doxologia.Add(bmp, nil);
      bmp.Free;  { Add copia a imagem para a lista }
      Jpg.Free;

      DM.qrDOXOLOGIA_CATE.Next;
    end;
  end;

  { RowCount/ColCount de dbctrlDoxologiaMusicas: gradeCartoesResize }
  carrega_opc := False;
end;

procedure TfmIndex.ApplicationActivate(Sender: TObject);
begin
  focoAplicacao(true);
end;

procedure TfmIndex.ApplicationDeactivate(Sender: TObject);
begin
  focoAplicacao(false);
end;

{
  Componentes que tratam a roda por conta própria: basta entregar a mensagem.

  Atenção: a biblioteca de skin NÃO deriva dos controles do VCL - ela os
  reimplementa a partir de classes próprias. Por isso as duas listas: as
  classes-base do VCL não cobrem os equivalentes com skin.
}
function RolaSozinho(c: TControl): Boolean;
begin
  Result := //controles do VCL
            (c is TCustomListBox) or (c is TCustomMemo) or (c is TCustomGrid) or
            (c is TCustomTreeView) or (c is TCustomListView) or
            (c is TCustomComboBox) or (c is TCustomMemo) or
            //equivalentes com skin, que não descendem dos acima
            (c is TCheckListBox);
end;

//Row, TopRow e VisibleRowCount são protegidos no grid com skin. Esta classe de
//acesso (TAcessoGrade, no Delphi) permitia lê-los sem alterar a biblioteca.
//Port (Windows): TAcessoGrade (TbsSkinCustomGrid) nao existe no LCL; so o
//gancho do Windows usa RolaSozinho. No Qt a roda vai direto ao controle sob o
//cursor e cada grade rola sozinha.

{
  O VCL entrega a roda do mouse ao controle que está com FOCO, não ao que está
  sob o cursor. Era a origem de rolar as guias em vez do conteúdo, e de não
  rolar nada quando o foco estava em outro lugar.

  Aqui a mensagem é resolvida antes de o VCL distribuí-la, olhando quem está
  sob o cursor. A cadeia de pais é percorrida até encontrar quem deve rolar:

  - TScrollBox e TDBGrid não tratam a roda, então são rolados aqui;
  - os demais recebem a mensagem e rolam com a lógica nativa deles.

  Janelas que não são do VCL (o navegador do player, por exemplo) são deixadas
  em paz: elas já recebem a roda do próprio Windows.
}
{
  A roda é interceptada por um gancho de mensagens da thread, e não pelo
  Application.OnMessage. Motivo: o TPageControl substitui o OnMessage quando o
  menu do aplicativo aparece e o substituto dele não repassa para o tratador
  anterior - só trata a tecla ESC e descarta o resto. Com o menu aberto
  (Opções, Sobre, Desenvolvedor) o nosso tratamento simplesmente não era
  chamado. Um gancho de thread não pode ser deslocado assim.
}
{$IFDEF MSWINDOWS}
var
  GanchoRoda: HHOOK = 0;

function ProcGanchoRoda(Code: Integer; wParam: WPARAM; lParam: LPARAM): LRESULT; stdcall;
var
  msg: PMsg;
begin
  if (Code = HC_ACTION) and (wParam = PM_REMOVE) and (fmIndex <> nil) then
  begin
    msg := PMsg(lParam);
    if (msg^.message = WM_MOUSEWHEEL) and fmIndex.TrataRodaMouse(msg^) then
      //Já rolamos: neutraliza a mensagem para ninguém mais reagir a ela
      msg^.message := WM_NULL;
  end;

  Result := CallNextHookEx(GanchoRoda, Code, wParam, lParam);
end;

procedure TfmIndex.InstalaGanchoRoda;
begin
  if (GanchoRoda = 0) then
    GanchoRoda := SetWindowsHookEx(WH_GETMESSAGE, @ProcGanchoRoda, 0,
                                   GetCurrentThreadId);
end;

procedure TfmIndex.RemoveGanchoRoda;
begin
  if (GanchoRoda <> 0) then
  begin
    UnhookWindowsHookEx(GanchoRoda);
    GanchoRoda := 0;
  end;
end;
{$ELSE}
procedure TfmIndex.InstalaGanchoRoda;
begin
  { Port: sem gancho de mensagens (SetWindowsHookEx e do Windows). O Qt ja
    entrega a roda ao controle sob o cursor, que era o motivo do gancho. }
end;

procedure TfmIndex.RemoveGanchoRoda;
begin
end;
{$ENDIF}

{$IFDEF MSWINDOWS}function TfmIndex.TrataRodaMouse(const Msg: TMsg): Boolean;
var
  janela: HWND;
  ctl: TControl;
  fonte: TDataSource;
  colunas, visiveis, indice: Integer;
  passo, desloc: Integer;
  delta: SmallInt;
begin
  Result := False;

  if (Msg.message <> WM_MOUSEWHEEL) then
    Exit;

  janela := WindowFromPoint(Msg.pt);
  if (janela = 0) then
    Exit;

  ctl := FindControl(janela);
  if (ctl = nil) then
    Exit;

  delta := SmallInt(HiWord(Msg.wParam));
  if (delta = 0) then
    Exit;

  //Passo conforme a configuração do Windows, e não um valor fixo: o valor
  //antigo (10 pixels) era o motivo de rolar tão devagar
  if not SystemParametersInfo(SPI_GETWHEELSCROLLLINES, 0, @passo, 0) then
    passo := 3;
  if (passo <= 0) then
    passo := 3;

  //Deslocamento em pixels, já com o sinal: roda para cima sobe o conteúdo
  if (delta > 0) then
    desloc := -passo * ALTURA_LINHA_ROLAGEM
  else
    desloc := passo * ALTURA_LINHA_ROLAGEM;

  while (ctl <> nil) do
  begin
    //Quem sabe rolar sozinho tem preferência sobre o contêiner que o abriga
    if RolaSozinho(ctl) then
      Break;

    //Nenhum destes três contêineres trata a roda por conta própria: o
    //TScrollBox até tem tratamento, mas só age quando está com foco
    if (ctl is TScrollBox) then
    begin
      with TScrollBox(ctl).VertScrollBar do
        Position := Position + desloc;
      Result := True;
      Exit;
    end;

    if (ctl is TScrollBox) then
    begin
      with TScrollBox(ctl) do
        Position := Position + desloc;
      Result := True;
      Exit;
    end;

    //Páginas do menu do aplicativo (Opções, Sobre, Desenvolvedor): rolam pela
    //mesma propriedade Position, e também não tratam a roda por conta própria
    if (ctl is TbsAppMenuCustomPage) then
    begin
      with TbsAppMenuCustomPage(ctl) do
        Position := Position + desloc;
      Result := True;
      Exit;
    end;

    if (ctl is TScrollBox) then
    begin
      with TScrollBox(ctl).VertScrollBar do
        Position := Position + desloc;
      Result := True;
      Exit;
    end;

    //Grades de registros rolam andando no dataset. O TDBGrid não
    //descende do TDBGrid e não trata a roda - é o que a Bíblia inteira usa
    {
      Grids de linhas (editor de slides, tela do apresentador). O tratamento
      nativo deles anda um registro por clique, então era preciso percorrer
      todas as linhas da tela antes de a página rolar. Aqui vale a mesma
      correção das grades de cartões: o deslocamento parte da posição da linha
      atual dentro das visíveis.
    }
    if (ctl is TDBGrid) then
    begin
      fonte := TDBGrid(ctl).DataSource;
      if Assigned(fonte) and Assigned(fonte.DataSet) and fonte.DataSet.Active then
      begin
        visiveis := 1; { Port (Windows): sem TAcessoGrade, ver acima }
        //Posição da linha atual dentro da parte visível
        indice := 0;

        if (visiveis < 1) then
          visiveis := 1;
        if (indice < 0) then
          indice := 0;

        if (delta > 0) then
          fonte.DataSet.MoveBy(-(indice + passo))
        else
          fonte.DataSet.MoveBy((visiveis - 1 - indice) + passo);
        Result := True;
      end;
      Exit;
    end;

    fonte := nil;
    colunas := 1;
    visiveis := 1;
    indice := 0;
    if (ctl is TDBGrid) then
    begin
      fonte := TDBGrid(ctl).DataSource;
      colunas := TDBGrid(ctl).ColCount;
      visiveis := TDBGrid(ctl).PanelCount;
      indice := TDBGrid(ctl).PanelIndex;
    end
    else if (ctl is TDBGrid) then
    begin
      fonte := TDBGrid(ctl).DataSource;
      colunas := TDBGrid(ctl).ColCount;
      visiveis := TDBGrid(ctl).PanelCount;
      indice := TDBGrid(ctl).PanelIndex;
    end;

    if (fonte <> nil) then
    begin
      if Assigned(fonte.DataSet) and fonte.DataSet.Active then
      begin
        {
          Anda uma LINHA inteira por clique, e não um registro solto.

          Estas grades distribuem os registros em colunas (a de capítulos
          calcula quantas cabem pela largura da tela). Andar de um em um faria
          cada item mudar de coluna a cada clique, e exigiria um clique por
          item para descer a tela - eram 104 cliques na tela de capítulos.
          Sendo o passo igual ao número de colunas, cada item fica na mesma
          coluna. Nas listas de uma coluna só, isso dá um item por clique.

          O deslocamento é calculado a partir da posição do cursor dentro dos
          painéis visíveis. Sem isso, a grade rola só o necessário para manter
          o cursor à vista, e o primeiro clique a partir do topo andava
          diferente dos demais.
        }
        if (colunas < 1) then
          colunas := 1;
        if (visiveis < 1) then
          visiveis := 1;
        if (indice < 0) then
          indice := 0;

        if (delta > 0) then
          //Sobe: leva o cursor para antes do primeiro painel visível
          fonte.DataSet.MoveBy(-(indice + colunas))
        else
          //Desce: leva o cursor para depois do último painel visível
          fonte.DataSet.MoveBy((visiveis - 1 - indice) + colunas);
        Result := True;
      end;
      Exit;
    end;

    ctl := ctl.Parent;
  end;

  //Controle que rola sozinho: entrega direto a ele, sem passar pelo foco.
  //SendMessage não volta pela fila, então não reentra aqui.
  if (janela <> Msg.hwnd) then
  begin
    SendMessage(janela, WM_MOUSEWHEEL, Msg.wParam, Msg.lParam);
    Result := True;
  end;
end;{$ENDIF}

function TfmIndex.arquivoCodificado(arq: string): TStringList;
var
  fileStream: TFileStream;
  utf8Stream: TStringStream;
  lista: TStringList;
begin
  lista := TStringList.Create;

  try
    fileStream := TFileStream.Create(arq, fmOpenRead);
    try
      utf8Stream := TStringStream.Create('', TEncoding.UTF8);
      try
        try
          utf8Stream.CopyFrom(fileStream, 0);
          lista.Text := utf8Stream.DataString;
        except
          // Se ocorrer uma exceção durante a conversão para UTF-8, carregue o arquivo sem a conversão
          fileStream.Position := 0; // Volte ao início do arquivo
          lista.LoadFromStream(fileStream);
        end;
      finally
        utf8Stream.Free;
      end;
    finally
      fileStream.Free;
    end;
  except
    lista.LoadFromStream(fileStream);
  end;

  Result := lista;
end;

procedure TfmIndex.aSort(var Vetor: array of Integer);
var
  i, temp: Integer;
  trocou: Boolean;
begin
  trocou := True;

  while trocou do
  begin
    trocou := False;
    for i := Low(Vetor) to High(Vetor)-1 do
    begin
      if (Vetor[i] > Vetor[i+1]) then // Para ordem crescente altere o sinal para ">" nesta linha
      begin
        temp := Vetor[i+1];
        Vetor[i+1] := Vetor[i];
        Vetor[i] := temp;
        trocou := True;
      end;
    end;
  end;
end;

procedure TfmIndex.atualizaIgnoreAlbum;
var
  ids: string;
begin
  if lerParam('Config','IgnorarAlbumHASD1996','1') = '1' then
  begin
    ids := lerParam('Config','IgnorarAlbuns','');
    if ids <> '' then ids := ids+',';
    ids := ids+'629';
    gravaParam('Config','IgnorarAlbuns',ids);
  end;

  DM.qrDEL_ALBUM_IGNORAR.ExecSQL;
  if lerParam('Config','IgnorarAlbuns','0') <> '0' then
  begin
    DM.qrADD_ALBUM_IGNORAR.SQL.Clear;
    DM.qrADD_ALBUM_IGNORAR.SQL.Add('INSERT INTO _ALBUM_IGNORAR (ID) SELECT ID FROM ALBUM WHERE ID IN (0'+lerParam('Config','IgnorarAlbuns','0')+')');
    DM.qrADD_ALBUM_IGNORAR.ExecSQL;
  end;

  { grava de fato no banco: sem o commit, a transacao trDados era desfeita ao
    fechar o programa e _ALBUM_IGNORAR/LISTA_MUSICAS voltavam ao estado
    anterior. CommitRetaining mantem as consultas abertas. }
  try
    if DM.trDados.Active then
      DM.trDados.CommitRetaining;
  except
    { sem commit a lista continua valendo nesta sessao (mesma conexao) e e
      regravada a partir do config na proxima atualizacao }
  end;

  if lerParam('Config','IgnorarAlbumHASD1996','1') = '1' then
  begin
    gravaParam('Config','IgnorarAlbumHASD1996','0');
    DM.qrALBUM_ATIV.Close;
    DM.qrALBUM_ATIV.Open;
    DM.qrALBUM_INATIV.Close;
    DM.qrALBUM_INATIV.Open;
  end;
end;

{ Atualiza o catalogo dos Videos On-line (p = canais, playlists, videos ou
  tudo). O download roda numa thread (uBaixaCatalogo) e a interface segue
  livre; os botoes de atualizar ficam desabilitados e o botao do pedido
  mostra "Atualizando...". Um pedido igual ao que esta em andamento e
  ignorado; um diferente fica guardado e roda em seguida (vale o ultimo).
  Os comandos SQL sao aplicados na thread principal (CatalogoBaixado). }
procedure TfmIndex.atualiza_coletaneas_web(p: string; id: string);
var
  Flags: Cardinal;
  url_conexao, url1, url2: string;
begin
  if FBaixaCatalogo <> nil then
  begin
    if (FBaixaCatalogo.Tipo = p) and (FBaixaCatalogo.Id = id) then
      Exit;
    FCatalogoPendente := True;
    FCatalogoPendTipo := p;
    FCatalogoPendId := id;
    Exit;
  end;

  if not InternetGetConnectedState(@Flags, 0) then
  begin
    application.messagebox(PChar('Não foi possível conectar à internet! Verifique sua conexão e tente novamente.'), TITULO, MB_OK + mb_iconerror);
    Exit;
  end;

  url_conexao := Trim(param.Strings.Values['coletaneas_online']);
  if (url_conexao = '') then
  begin
    gravaParam('Config', 'UltimaConexao', '-');
    carregaParams;
  end;

  url_conexao := Trim(param.Strings.Values['coletaneas_online']);
  if (url_conexao = '') then
  begin
    application.messagebox(PChar('Não foi possível atualizar coletâneas on-line! Algum firewall ou antivírus pode estar impedindo o programa de se conectar à internet!'), TITULO, MB_OK + mb_iconerror);
    Exit;
  end;

  //Mesmos enderecos do Delphi: o segundo (http, sem idioma) se o primeiro falhar
  url1 := url_conexao + '?tipo=' + p + '&id=' + id +
    '&atualiza_playlist=1&lang=' + fIniciando.LANG;
  url2 := StringReplace(url_conexao, 'https://', 'http://', [rfIgnoreCase, rfReplaceAll]) +
    '?tipo=' + p + '&id=' + id + '&atualiza_playlist=1';

  IndicaAtualizacaoCatalogo(p, True);
  FBaixaCatalogo := TBaixaCatalogo.Create(p, id, url1, url2, api_token, @CatalogoBaixado);
end;

{ Status discreto da atualizacao do catalogo: botoes desabilitados (sem
  clique duplo), o do pedido com "Atualizando..." e a barra da aba Videos
  em modo continuo }
procedure TfmIndex.IndicaAtualizacaoCatalogo(const p: string; ativo: Boolean);
var
  botoes: array[0..3] of TControl;
  alvo, i: Integer;
begin
  botoes[0] := bsSkinButton25;        //canais
  botoes[1] := bsSkinButton24;        //listas de reproducao
  botoes[2] := bsSkinButton26;        //videos
  botoes[3] := bsSkinSpeedButton60;   //atualizar tudo
  if p = 'playlists' then alvo := 1
  else if p = 'videos' then alvo := 2
  else if p = 'tudo' then alvo := 3
  else alvo := 0;

  for i := 0 to 3 do
  begin
    if ativo then
    begin
      FCaptionsCatalogo[i] := botoes[i].Caption;
      if i = alvo then
      begin
        if botoes[i] is TButton then
          botoes[i].Caption := '    Atualizando...'
        else
          botoes[i].Caption := 'Atualizando...';
      end;
    end
    else if FCaptionsCatalogo[i] <> '' then
      botoes[i].Caption := FCaptionsCatalogo[i];
    botoes[i].Enabled := not ativo;
  end;

  if ativo and (p = 'videos') then
  begin
    gaOnlVideos.Style := pbstMarquee;
    gaOnlVideos.Visible := True;
  end
  else
  begin
    gaOnlVideos.Visible := False;
    gaOnlVideos.Style := pbstNormal;
  end;

  if ativo then
    Screen.Cursor := crAppStart
  else
    Screen.Cursor := crDefault;
end;

{ Download do catalogo terminou (fila de mensagens, thread principal) }
procedure TfmIndex.CatalogoBaixado(Data: PtrInt);
var
  t: TBaixaCatalogo;
  p, id, sql, atual: string;
  ok, aplicou: Boolean;
  txt: TStringList;
  i: Integer;
begin
  t := FBaixaCatalogo;
  if (t = nil) or (PtrInt(t) <> Data) then Exit;
  t.WaitFor;
  FBaixaCatalogo := nil;
  p := t.Tipo;
  id := t.Id;
  ok := t.Ok;
  sql := t.Resposta;
  t.Free;
  IndicaAtualizacaoCatalogo(p, False);

  if not ok then
    application.messagebox(PChar('O sistema não conseguiu se conectar ao servidor! Tente novamente mais tarde.'), TITULO, MB_OK + mb_iconerror)
  else
  begin
    aplicou := True;
    txt := TStringList.Create;
    try
      ExtractStrings(['|'], [], PChar(sql), txt);
      try
        for i := 0 to txt.Count - 1 do
          if Trim(txt[i]) <> '' then
          begin
            DM.ADOQuery.SQL.Text := txt[i];
            DM.ADOQuery.ExecSQL;
          end;
      except
        aplicou := False;
      end;
    finally
      txt.Free;
    end;

    { Grava de fato no banco: sem o commit a transacao trDados era desfeita
      ao fechar o programa e o catalogo era baixado de novo a cada sessao.
      CommitRetaining mantem as consultas abertas. }
    try
      if DM.trDados.Active then
        DM.trDados.CommitRetaining;
    except
      aplicou := False;
    end;

    if not aplicou then
      application.messagebox(PChar('Houve um erro ao tentar atualizar! Tente novamente mais tarde.'), TITULO, MB_OK + mb_iconerror)
    else
    begin
      if (p = 'canais') then
        application.messagebox(PChar('Canais atualizados com sucesso!'), TITULO, MB_OK + mb_iconinformation);
      if (p = 'playlists') then
        application.messagebox(PChar('Listas de Reprodução atualizadas com sucesso!'), TITULO, MB_OK + mb_iconinformation);
      if (p = 'videos') or (p = 'tudo') then
        application.messagebox(PChar('Vídeos atualizados com sucesso!'), TITULO, MB_OK + mb_iconinformation);

      { Remonta a lista so se o usuario ainda estiver nela: durante o
        download ele pode ter escolhido outro canal ou outra lista }
      if (p = 'tudo') or (p = 'canais') then
        lista_coletaneas_web('canais', id)
      else if p = 'playlists' then
      begin
        atual := '';
        if (bgOnlCanais.ItemIndex >= 0) and (bgOnlCanais.ItemIndex < lbbgOnlCanais.Items.Count) then
          atual := lbbgOnlCanais.Items[bgOnlCanais.ItemIndex];
        if (atual = id) and pnlOnlPlaylists.Visible then
          lista_coletaneas_web(p, id);
      end
      else if p = 'videos' then
      begin
        atual := '';
        if (bgOnlPlaylists.ItemIndex >= 0) and (bgOnlPlaylists.ItemIndex < lbbgOnlPlaylists.Items.Count) then
          atual := lbbgOnlPlaylists.Items[bgOnlPlaylists.ItemIndex];
        if (atual = id) and pnlOnlVideos.Visible then
          lista_coletaneas_web(p, id);
      end;
    end;
  end;

  //Pedido feito durante o download (outro canal/lista)
  if FCatalogoPendente then
  begin
    FCatalogoPendente := False;
    atualiza_coletaneas_web(FCatalogoPendTipo, FCatalogoPendId);
  end;
end;

procedure TfmIndex.bgDoxologiaCateButtonClicked(Sender: TObject;
  Index: Integer);
begin
  if Sender is TListBox then Index := TListBox(Sender).ItemIndex;
  if (Index < 0) or (Index >= lbbgDoxologiaCate.Items.Count) then Exit;
  DM.qrMUSICAS.Close;
  DM.qrMUSICAS.ParamByName('ID_ALBUM').Value := lbbgDoxologiaCate.Items[Index];
  DM.qrMUSICAS.Open;
  lblDoxologiaCate.Caption := bgDoxologiaCate.Items[Index];
  pnlDoxologiaMusicas.Visible := True;

  imgDoxologiaCate.Picture.Bitmap:= nil;
  DM.ico_doxologia.GetBitmap(Index, imgDoxologiaCate.Picture.Bitmap);
  dbctrlDoxologiaMusicas.Visible := (DM.qrMUSICAS.RecordCount > 0);

  loadCol.Strings.Values['DOXOLOGIA_MUSICAS'] := '';
  tsDoxologiaShow(Sender);
end;

{ Item da lista de canais/listas: miniatura (ImageList do DM) + nome, como no
  botao com imagem do Delphi. Selecionado em cinza claro. }
{ Favoritos: icone (DM.ico_16x16, indice no Objects do item) e nome, como os
  itens da galeria do Delphi (ItemHeight 25). }
procedure TfmIndex.ogFavoritosDrawItem(Control: TWinControl; Index: Integer; ARect: TRect; State: TOwnerDrawState);
var
  lb: TListBox;
  img, x: Integer;
begin
  lb := TListBox(Control);
  lb.Canvas.Brush.Style := bsSolid;
  if odSelected in State then
    lb.Canvas.Brush.Color := RGB($C4, $C4, $C4)
  else
    lb.Canvas.Brush.Color := lb.Color;
  lb.Canvas.FillRect(ARect);
  if (Index < 0) or (Index >= lb.Items.Count) then
    Exit;
  x := ARect.Left + 4;
  img := PtrInt(lb.Items.Objects[Index]);
  if (img >= 0) and (img < DM.ico_16x16.Count) then
    DM.ico_16x16.Draw(lb.Canvas, x, ARect.Top + (ARect.Height - DM.ico_16x16.Height) div 2, img);
  Inc(x, DM.ico_16x16.Width + 6);
  lb.Canvas.Brush.Style := bsClear;
  lb.Canvas.Font.Color := RGB($1F, $1F, $1F);
  lb.Canvas.TextOut(x, ARect.Top + (ARect.Height - lb.Canvas.TextHeight('Ag')) div 2,
    lb.Items[Index]);
end;

procedure TfmIndex.bgOnlListaDrawItem(Control: TWinControl; Index: Integer; ARect: TRect; State: TOwnerDrawState);
var
  lb: TListBox;
  il: TImageList;
  txt: string;
  x, y, i, largTxt, altLinha: Integer;
  palavras: TStringList;
begin
  lb := TListBox(Control);
  if lb = bgOnlPlaylists then il := DM.ico_on_playlists
  else if lb = bgDoxologiaCate then il := DM.ico_doxologia
  else il := DM.ico_on_canais;
  lb.Canvas.Brush.Style := bsSolid;
  if odSelected in State then
    lb.Canvas.Brush.Color := RGB($C4, $C4, $C4)
  else
    lb.Canvas.Brush.Color := RGB($F0, $F0, $F0);
  lb.Canvas.FillRect(ARect);
  x := ARect.Left + 4;
  if (il <> nil) and (Index >= 0) and (Index < il.Count) then
  begin
    il.Draw(lb.Canvas, x, ARect.Top + (ARect.Height - il.Height) div 2, Index);
    x := x + il.Width + 8;
  end;
  txt := lb.Items[Index];
  lb.Canvas.Brush.Style := bsClear;
  lb.Canvas.Font.Name := 'Tahoma';
  lb.Canvas.Font.Size := 9;
  lb.Canvas.Font.Color := RGB($1F, $1F, $1F);
  { quebra o titulo em quantas linhas couberem na altura do item, na ordem
    das palavras (antes, palavras curtas que coubessem voltavam para a 1a
    linha e o restante da 2a era cortado: "Novo Hinario - - Adventista 101 20") }
  { no Qt o retangulo do item pode ser mais largo que a area visivel da
    lista; sem limitar, a 1a linha passava da borda e era cortada
    ("TODOS OS DESENHOS - Minha Vida [é Uma]") }
  largTxt := Min(ARect.Right, lb.ClientWidth) - x - 6;
  altLinha := lb.Canvas.TextHeight('Ag');
  palavras := QuebraLinhas(lb.Canvas, txt, largTxt,
    Min(4, Max(1, (ARect.Height - 4) div Max(1, altLinha))));
  try
    y := ARect.Top + (ARect.Height - palavras.Count * altLinha) div 2;
    for i := 0 to palavras.Count - 1 do
    begin
      lb.Canvas.TextOut(x, y, palavras[i]);
      Inc(y, altLinha);
    end;
  finally
    palavras.Free;
  end;
end;

procedure TfmIndex.bgOnlCanaisButtonClicked(Sender: TObject; Index: Integer);
begin
  { TListBox: o indice vem como coordenada; usa o item selecionado }
  if Sender is TListBox then Index := TListBox(Sender).ItemIndex;
  if (Index < 0) or (Index >= lbbgOnlCanais.Items.Count) then Exit;
  bgOnlPlaylists.Items.Clear;
  pnlOnlPlaylists.Visible := True;

  DM.qrONL_PLAYLISTS.Close;
  DM.qrONL_PLAYLISTS.ParamByName('CANAL_ID').Value := lbbgOnlCanais.Items[Index];
  DM.qrONL_PLAYLISTS.Open;
  if DM.qrONL_PLAYLISTS.RecordCount <= 0 then
    atualiza_coletaneas_web('playlists', lbbgOnlCanais.Items[Index])
  else
    lista_coletaneas_web('playlists', lbbgOnlCanais.Items[Index]);
end;

procedure TfmIndex.bgOnlPlaylistsButtonClicked(Sender: TObject; Index: Integer);
begin
  if Sender is TListBox then Index := TListBox(Sender).ItemIndex;
  if (Index < 0) or (Index >= lbbgOnlPlaylists.Items.Count) then Exit;
  FGradeVideos.Limpa;
  pnlOnlVideos.Visible := True;
  imgYoutubeCapa.Visible := not pnlOnlVideos.Visible;

  DM.qrONL_VIDEOS.Close;
  DM.qrONL_VIDEOS.ParamByName('PLAYLIST_ID').Value := lbbgOnlPlaylists.Items[Index];
  DM.qrONL_VIDEOS.Open;
  if DM.qrONL_VIDEOS.RecordCount <= 0 then
    atualiza_coletaneas_web('videos', lbbgOnlPlaylists.Items[Index])
  else
    lista_coletaneas_web('videos', lbbgOnlPlaylists.Items[Index]);
end;

procedure TfmIndex.bgOnlVideosButtonClicked(Sender: TObject; Index: Integer);
begin
  { substituido pela grade de cartoes (GradeVideosAbre); o TListBox do .lfm
    fica escondido }
  if Sender is TListBox then Index := TListBox(Sender).ItemIndex;
  if (Index < 0) or (Index >= lbbgOnlVideos.Items.Count) then Exit;
  abreVideoOn(lbbgOnlVideos.Items[Index], bgOnlVideos.Items[Index]);
end;

{ Coletanea On-line > Videos: no Delphi um TbsSkinButtonGroup mostrava os
  videos em cartoes de 250x92 com a miniatura e o titulo; o port tinha so um
  TListBox de texto. A grade (uGradeVideos) ocupa o lugar dele. }
procedure TfmIndex.CriaGradeVideos;
begin
  bgOnlVideos.Visible := False;
  FGradeVideos := TGradeVideos.Create(Self);
  FGradeVideos.Parent := pnlOnlVideos;
  FGradeVideos.Align := alClient;
  FGradeVideos.OnAbreVideo := @GradeVideosAbre;
  FGradeVideos.OnPreCarrega := @GradeVideosPreCarrega;
end;

procedure TfmIndex.GradeVideosPreCarrega(Sender: TObject; const VideoID: string);
begin
  //Resolve o link do YouTube em segundo plano: o clique abre na hora
  PreCarregaVideo(VideoID);
end;

procedure TfmIndex.GradeVideosAbre(Sender: TObject; const VideoID, Titulo: string);
begin
  abreVideoOn(VideoID, Titulo);
end;

procedure TfmIndex.tsBuscaMusicaShow(Sender: TObject);
begin
  PaginaMenuAtiva(bsBuscaMusica,tsBuscaMusica);
  marcaAbaAberta(tsBuscaMusica);
  carrega_opc := true;
  { Port: a coluna Musica preenche a largura pelo AutoFillColumns da grade
    (SizePriority no .lfm), que desconta a barra de rolagem vertical e as
    linhas de grade. A conta do Delphi (Width - demais colunas) usava a
    largura externa e empurrava a ultima coluna para fora da area visivel. }

  loadCol.Strings.Values['BUSCA:CARREGADO'] := 'N';
  if (loadCol.Strings.Values['BUSCA'] <> 'okf') then
  begin
//    loadCol.Strings.Values['BUSCA'] := 'okf';
    txtBusca.Text := '';
    DM.tmrBusca.Enabled := False;

    ckgFiltros.Checked[0] := (lerParam('Busca', 'Filtro 1', '1') = '1');
    ckgFiltros.Checked[1] := (lerParam('Busca', 'Filtro 2', '0') = '1');
    ckgFiltros.Checked[2] := (lerParam('Busca', 'Filtro 3', '0') = '1');

    ckgColetaneas.Checked[0] := (lerParam('Busca', 'Baixadas', '1') = '1');
    ckgColetaneas.Checked[1] := (lerParam('Busca', 'Web', '0') = '1');
    ckgColetaneas.Checked[2] := (lerParam('Busca', 'Personalizadas', '0') = '1');

//    ckgIdiomas.Checked[0] := True;
//    ckgIdiomas.Checked[1] := True;
//    ckgIdiomas.Checked[2] := True;
    DM.tmrBusca.Enabled := False;

//    buscaMusicas;
  end;
  loadCol.Strings.Values['BUSCA:CARREGADO'] := 'S';
  txtBusca.SetFocus;
  carrega_opc := false;
  DM.tmrBusca.Enabled := False;

  if (loadCol.Strings.Values['BUSCA'] <> 'okf') then
  begin
    loadCol.Strings.Values['BUSCA'] := 'okf';
    buscaMusicas;
  end;
end;

procedure TfmIndex.txtAbrirColet2Enter(Sender: TObject);
begin
  txtAbrirColet2.Text := verificaURL(txtAbrirColet2.Text, txtUrlInfoColet2, true);
end;

procedure TfmIndex.txtAbrirColet2Exit(Sender: TObject);
begin
  if trim(txtColetanea2.Text) = '' then
    txtColetanea2.Text := ChangeFileExt(ExtractFileName(txtAbrirColet2.Text), '');
  txtAbrirColet2.Text := verificaURL(txtAbrirColet2.Text, txtUrlInfoColet2);
end;

procedure TfmIndex.txtAbrirColetEnter(Sender: TObject);
begin
  txtAbrirColet.Text := verificaURL(txtAbrirColet.Text, txtUrlInfoColet, true);
end;

procedure TfmIndex.txtAbrirColetExit(Sender: TObject);
begin
  if trim(txtColetanea.Text) = '' then
    txtColetanea.Text := ChangeFileExt(ExtractFileName(txtAbrirColet.Text), '');
  txtAbrirColet.Text := verificaURL(txtAbrirColet.Text, txtUrlInfoColet);
end;

procedure TfmIndex.txtBuscaChange(Sender: TObject);
begin
  if carrega_opc then exit;

  if ckgFiltros.Checked[1] then
  begin
    DM.tmrBusca.Enabled := False;
    DM.tmrBusca.Enabled := True;
  end
  else buscaMusicas();
end;

procedure TfmIndex.txtBuscaColetPesoChange(Sender: TObject);
begin
  loadCol.Strings.Values['PERSO'] := '';
  tsPersonalizadasShow(Sender);
end;

procedure TfmIndex.DBGrid2CellClick(Column: TColumn);
begin
  if (DM.qrBUSCA.Active = false) then Exit;
  if (DM.qrBUSCA.RecordCount <= 0) then Exit;

  { O cursor do dataset (DM.qrBUSCA) ja acompanha a linha selecionada no grid,
    como no Delphi. NAO usar DBGrid2.SelectedIndex: no LCL ele e o indice da
    COLUNA (Col), nao da linha. }
  btExportarMusica.Enabled := not(DM.qrBUSCA.fieldbyname('TIPO_WEB').AsString = 'S') and not(DM.qrBUSCA.fieldbyname('TIPO_PERSO').AsString = 'S');

  btMusicaSlideMusicaPB.Enabled := (DM.qrBUSCA.fieldbyname('URL_INSTRUMENTAL').AsString <> '');
  btMusicaAudioMusicaPB.Enabled := (DM.qrBUSCA.fieldbyname('URL_INSTRUMENTAL').AsString <> '');
  btMusicaSlideMusicaSA.Enabled := not(DM.qrBUSCA.fieldbyname('TIPO_WEB').AsString = 'S') and not(DM.qrBUSCA.fieldbyname('TIPO_PERSO').AsString = 'S');
  btMusicaAudioMusica.Enabled := not(DM.qrBUSCA.fieldbyname('TIPO_WEB').AsString = 'S') and not(DM.qrBUSCA.fieldbyname('TIPO_PERSO').AsString = 'S');
  btMusicaLetra.Enabled := not(DM.qrBUSCA.fieldbyname('TIPO_WEB').AsString = 'S') and not(DM.qrBUSCA.fieldbyname('TIPO_PERSO').AsString = 'S');
end;

procedure TfmIndex.DBGrid2DblClick(Sender: TObject);
begin
  btMusicaSlideMusicaClick(Sender);
end;

procedure TfmIndex.DBGrid2DrawColumnCell(Sender: TObject; const Rect: TRect; DataCol: Integer; Column: TColumn; State: TGridDrawState);
begin
  { Icones da grade direto da lista (16x16, sem esticar). Antes cada celula
    pintada criava um TBitmap liberado so no "except" (nunca, na pratica):
    ~230 kB perdidos a cada vez que a tela era exibida. }
  Canvas.Brush.Style := bsClear;
  if (DM.qrBUSCA.fieldbyname('TIPO_WEB').AsString = 'S') and (Column.FieldName = 'ICONE1') then
  begin
    DM.ico_16x16.Draw(TDBGrid(Sender).Canvas, Rect.Left + 1, Rect.Top + 1, 82);
  end;
  if (DM.qrBUSCA.fieldbyname('TIPO_PERSO').AsString = 'S') and (Column.FieldName = 'ICONE1') then
  begin
    DM.ico_16x16.Draw(TDBGrid(Sender).Canvas, Rect.Left + 1, Rect.Top + 1, 37);
  end;
  if (DM.qrBUSCA.fieldbyname('URL_INSTRUMENTAL').AsString <> '') and (Column.FieldName = 'ICONE2') then
  begin
    DM.ico_16x16.Draw(TDBGrid(Sender).Canvas, Rect.Left + 1, Rect.Top + 1, 103);
  end;
end;

{ realce da linha atual como no Delphi (CDCDCD sobre a pagina F1F1F1, texto
  normal): 36 niveis a partir da pagina, clareando no tema escuro. So muda o
  pincel e a fonte ja preparados para a celula; nada e invalidado. }
procedure TfmIndex.DBGrid2PrepareCanvas(Sender: TObject; DataCol: Integer;
  Column: TColumn; AState: TGridDrawState);
var
  cPag: TColor;
  d: Integer;
  g: TDBGrid;
begin
  if (gdFixed in AState) or not (gdSelected in AState) then Exit;
  cPag := ColorToRGB(Color);
  if Lumi(cPag) > 128 then d := -36 else d := 36;
  { Localizar Musicas e os dois Hinarios (LigaGradeLista) }
  g := TDBGrid(Sender);
  g.Canvas.Brush.Color := RGB(EnsureRange(Red(cPag) + d, 0, 255),
    EnsureRange(Green(cPag) + d, 0, 255), EnsureRange(Blue(cPag) + d, 0, 255));
  if Column <> nil then
    g.Canvas.Font.Color := Column.Font.Color
  else
    g.Canvas.Font.Color := g.Font.Color;
end;

procedure TfmIndex.DBGrid2KeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  { Port: no LCL o TDBGrid processa Enter como navegacao de linha (move para a
    proxima linha) DENTRO do KeyDown. Capturamos aqui ANTES do processamento
    padrao, definindo Key := 0 para impedir a navegacao indesejada e
    chamando DBGrid2DblClick para executar a musica selecionada.
    Equivalente ao comportamento do Delphi (VCL nao move a linha ao pressionar
    Enter no grid; a execucao vem do duplo-clique). }
  if Key = VK_RETURN then
  begin
    Key := 0;
    DBGrid2DblClick(Sender);
  end;
end;

procedure TfmIndex.DBGrid2KeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  DBGrid2CellClick(nil);
end;


procedure TfmIndex.DBGrid4DblClick(Sender: TObject);
begin
  if (DM.cdsVideosOnPerso.Active = false) or
    (DM.cdsVideosOnPerso.RecordCount <= 0) then
  begin
    application.messagebox(PChar('Nenhum vídeo selecionado!'), TITULO, mb_ok + MB_ICONEXCLAMATION);
    Exit;
  end;

  abreVideoOn(DM.cdsVideosOnPerso.FieldByName('VIDEOID').AsString, DM.cdsVideosOnPerso.fieldbyname('NOME').AsString);
end;

procedure TfmIndex.DBGridDrawColumnCell(Sender: TObject; const Rect: TRect; DataCol: Integer; Column: TColumn; State: TGridDrawState);
var
  w: Integer;
begin
  w := 10 + TDBGrid(Sender).Canvas.TextExtent(Column.Field.DisplayText).cx;
  if w > Column.Width then
    Column.Width := w;
end;

procedure TfmIndex.txtBuscaKeyPress(Sender: TObject; var Key: Char);
begin
  if Key = #13 then
  begin
    Key := #0;
    DBGrid2DblClick(Sender);
  end;
end;

{ Setas no campo de Localizar Músicas andam na lista sem tirar o foco do
  campo: digita, desce ate a musica e Enter abre. O texto nao muda, entao o
  filtro nao roda de novo; Key := 0 impede o Qt de mover o cursor do campo.

  Port: o original tambem sai do FormKeyUp quando o foco esta neste campo.
  Aqui nao precisa (o FormKeyUp so passa slide com a projecao ou o operador
  ativos) e atrapalharia: a tecla do celular (TeclaRemota) usa o mesmo
  FormKeyUp e deixaria de passar o slide. }
procedure TfmIndex.txtBuscaKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if (Shift <> []) then Exit;
  if (Key <> VK_UP) and (Key <> VK_DOWN) then Exit;
  if (DM.qrBUSCA.Active = False) or (DM.qrBUSCA.RecordCount <= 0) then Exit;

  if (Key = VK_DOWN)
    then DM.qrBUSCA.Next
    else DM.qrBUSCA.Prior;
  Key := 0;
  DBGrid2CellClick(nil);
end;

function TfmIndex.RemoveAcento(Str: string): string;
const
  ComAcento = 'áàâãäéèêëíìîïóòôõöúùûüçÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇ';
  SemAcento = 'aaaaaeeeeiiiiooooouuuucAAAAAEEEEIIIIOOOOOUUUUC';
var
  uStr, uAcento, uSem, uRes: UnicodeString;
  i, j, p: Integer;
begin
  { Port: no Delphi string=ANSI (1 byte por acento), entao o loop byte-a-byte
    funcionava. Aqui string=UTF-8 e cada acento ocupa 2 bytes, entao
    Length()/Str[x] contam e indexam BYTES -> o codigo antigo media cada
    caractere ao meio e gerava lixo (ex.: 'Música' -> 'MA?sica'), o que
    quebrava a busca com nome acentuado (RemoveAcento roda dentro de
    termo_busca, cujo resultado vira o param :VALOR do SQL).
    Solucao: decodifica para UnicodeString e compara CARACTERE a caracter.
    UTF8Decode e UTF8Encode vem da unit System (sem uses novo). }
  uStr    := UTF8Decode(Str);
  uAcento := UTF8Decode(ComAcento);
  uSem    := UTF8Decode(SemAcento);
  uRes    := '';
  for i := 1 to Length(uStr) do
  begin
    p := 0;
    for j := 1 to Length(uAcento) do
      if uStr[i] = uAcento[j] then
      begin
        p := j;
        Break;
      end;
    if p > 0 then
      uRes := uRes + uSem[p]
    else
      uRes := uRes + uStr[i];
  end;
  Result := UTF8Encode(uRes);
end;

procedure TfmIndex.removeItensAgendadosPassados;
var
  hoje: TDateTime;
  campo: TField;
begin
  { Apaga os itens com data anterior a hoje. O Delphi filtrava com
    "DATA < 'dd/mm/aaaa'", que o TBufDataset não interpreta (EDatabaseError
    "Index based on unknown field" ao abrir Itens Agendados). }
  hoje := Date;
  campo := DM.cdsItensAgendados.FieldByName('DATA');
  DM.cdsItensAgendados.DisableControls;
  try
    DM.cdsItensAgendados.First;
    while not DM.cdsItensAgendados.Eof do
      if (not campo.IsNull) and (campo.AsDateTime < hoje) then
        DM.cdsItensAgendados.Delete
      else
        DM.cdsItensAgendados.Next;
  finally
    DM.cdsItensAgendados.EnableControls;
  end;
end;

procedure TfmIndex.FiltraColetPerso(DataSet: TDataSet; var Accept: Boolean);
var
  nome: string;
begin
  nome := UTF8UpperCase(DataSet.FieldByName('NOME').AsString);
  case FFiltroColetModo of
    1: Accept := Pos(FFiltroColetNome, nome) > 0;
    2: Accept := (nome = FFiltroColetNome) and
                 (DataSet.FieldByName('ID').AsString <> FFiltroColetID);
  else
    Accept := True;
  end;
end;


procedure TfmIndex.playerBass(url: string);
var
  total: QWORD;
begin
  if (origemPlayer <> '') then
    btplFecharClick(nil);
  fechaPlayerBass;

  carregaPluginsBass;

  try
    BASS_Init(-1, 44100, 0, Handle, nil);
  except
  end;

  bass_player := BASS_StreamCreateFile(False, PChar(url), 0, 0, BASS_UNICODE);
  if (bass_player = 0) then
  begin
    gravaLog('Player interno: o BASS nao abriu ' + url + ' (erro ' +
      IntToStr(BASS_ErrorGetCode) + ')');
    abrirArquivo(url, True);
    Exit;
  end;

  origemPlayer := 'BASS';
  lblPlayer.Caption := 'Reproduzindo: ' + ExtractFileName(url);
  pnlPlayer.Visible := True;

  total := BASS_ChannelGetLength(bass_player, BASS_POS_BYTE);
  pbPlayer.Max := Round(BASS_ChannelBytes2Seconds(bass_player, total) * 1000);
  pbPlayer.Position := 0;

  BASS_ChannelPlay(bass_player, False);
  btplPlay.Down := True;
  btplPause.Down := False;

  DM.tmrPlayer.Interval := 250;
  DM.tmrPlayer.Enabled := True;
end;

procedure TfmIndex.fechaPlayerBass;
begin
  if (bass_player = 0) then
    Exit;

  BASS_ChannelStop(bass_player);
  BASS_StreamFree(bass_player);
  bass_player := 0;
end;

procedure TfmIndex.playerBassTick(Sender: TObject);
var
  posicao: QWORD;
begin
  if (bass_player = 0) then
  begin
    btplFecharClick(Sender);
    Exit;
  end;

  posicao := BASS_ChannelGetPosition(bass_player, BASS_POS_BYTE);
  pbPlayer.Position := Round(BASS_ChannelBytes2Seconds(bass_player, posicao) * 1000);

  if (BASS_ChannelIsActive(bass_player) = BASS_ACTIVE_STOPPED) then
    btplFecharClick(Sender);
end;

//Transicao do MP3 para o Opus.
//
//Quando o banco passar a apontar arquivos .opus, quem ja tem a biblioteca em
//.mp3 da versao anterior nao precisa baixar tudo de novo: se o .opus ainda nao
//esta no disco mas existe o .mp3 de mesmo nome, o mp3 serve.
//
//Devolve o caminho que deve ser usado. Quando nenhum dos dois existe, devolve
//o caminho original, para quem chamou oferecer o download do .opus.
function TfmIndex.audioComAlternativaMp3(const caminho: string): string;
var
  alternativo: string;
begin
  Result := caminho;

  if (trim(caminho) = '') or FileExists(caminho) then
    Exit;
  if not SameText(ExtractFileExt(caminho), '.opus') then
    Exit;

  alternativo := ChangeFileExt(caminho, '.mp3');
  if FileExists(alternativo) then
    Result := alternativo;
end;

//Carrega os add-ons do BASS que estiverem na pasta do programa. O BASS nao
//decodifica Opus sozinho: precisa do bassopus.dll. Com o add-on carregado, o
//BASS_SampleLoad passa a aceitar .opus sem nenhuma outra mudanca, e a posicao
//continua sendo deslocamento em bytes no sample em memoria.
//Idempotente: so tenta carregar uma vez por execucao.
procedure TfmIndex.carregaPluginsBass;
var
  arquivo: string;
begin
  if plugins_bass_carregados then
    Exit;
  plugins_bass_carregados := True;

  // Mesmo add-on do Delphi (bassopus.dll) na variante Linux do BASS
  {$IFDEF MSWINDOWS}
  arquivo := ExtractFilePath(Application.ExeName) + 'bassopus.dll';
  {$ELSE}
  arquivo := ExtractFilePath(Application.ExeName) + 'libbassopus.so';
  {$ENDIF}
  if not FileExists(arquivo) then
    Exit;

  if (BASS_PluginLoad(PChar(arquivo), BASS_UNICODE) = 0) then
    gravaLog('Nao foi possivel carregar ' + ExtractFileName(arquivo) + ' (erro ' +
      IntToStr(BASS_ErrorGetCode) + '). Arquivos .opus nao serao reproduzidos.');
end;

function TfmIndex.removeTagsHTML(texto: string): string;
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

procedure TfmIndex.RichEditChange(Sender: TObject);
begin
  //As anotacoes nao aparecem em nenhuma tela de projecao: copiar a tela
  //estendida a cada tecla so gastava tempo (no Delphi tambem copiava)
  if (Sender <> RichEdit1) then
    copiaDadosTelaExtendida;
  RichEditEnter(Sender);
end;

procedure TfmIndex.RichEditEnter(Sender: TObject);
var
  atag: Integer;
  RichEdit: TMemo;
  fcTxtI:  TComboBox;
  seTxtITamanho: TComboBox;
  btfsBold: TSpeedButton;
  btfsItalic: TSpeedButton;
  btfsUnderline: TSpeedButton;
  btfsStrikeOut: TSpeedButton;
  cbColorFTxtI: TfmColorButton;
  cbColorTxtI: TfmColorButton;
  bttaLeftJustify: TSpeedButton;
  bttaCenter: TSpeedButton;
  bttaRightJustify: TSpeedButton;
begin
  if carrega_opc = True then
    Exit;

  RichEdit := TMemo(Sender);
  atag := RichEdit.Tag;

  if ((RichEdit = RichEdit0) or (RichEdit = RichEdit1)) and TextoRicoDisponivel(RichEdit) then
  begin
    FMemoRico := RichEdit;
    SincronizaBarraAnotacoes;
    Exit;
  end;

  { Port: daqui para baixo e a reserva para widgetset sem QTextEdit (o Qt6
    sai acima, pelo uTextoRico): os botoes nao refletem a formatacao. }
  fcTxtI := TComboBox(FindComponent('fcTxtI'+inttostr(atag)));
  if (Assigned(fcTxtI)) then ;

  seTxtITamanho := TComboBox(FindComponent('seTxtITamanho'+inttostr(atag)));
  if (Assigned(seTxtITamanho)) then ;

  btfsBold := TSpeedButton(FindComponent('btfsBold'+inttostr(atag)));
  if (Assigned(btfsBold)) then
  begin
  end;

  btfsItalic := TSpeedButton(FindComponent('btfsItalic'+inttostr(atag)));
  if (Assigned(btfsItalic)) then
  begin
  end;

  btfsUnderline := TSpeedButton(FindComponent('btfsUnderline'+inttostr(atag)));
  if (Assigned(btfsUnderline)) then
  begin
  end;

  btfsStrikeOut := TSpeedButton(FindComponent('btfsStrikeOut'+inttostr(atag)));
  if (Assigned(btfsStrikeOut)) then
  begin
  end;

  cbColorFTxtI := TfmColorButton(FindComponent('cbColorFTxtI'+inttostr(atag)));
  if (Assigned(cbColorFTxtI))
    then cbColorFTxtI.ColorValue := RichEdit.Color;

  cbColorTxtI := TfmColorButton(FindComponent('cbColorTxtI'+inttostr(atag)));
  if (Assigned(cbColorTxtI)) then
  begin
  end;

  bttaLeftJustify := TSpeedButton(FindComponent('bttaLeftJustify'+inttostr(atag)));
  if (Assigned(bttaLeftJustify)) then
  begin
  end;

  bttaCenter := TSpeedButton(FindComponent('bttaCenter'+inttostr(atag)));
  if (Assigned(bttaCenter)) then
  begin
  end;

  bttaRightJustify := TSpeedButton(FindComponent('bttaRightJustify'+inttostr(atag)));
  if (Assigned(bttaRightJustify)) then
  begin
  end;

end;

procedure TfmIndex.RichEditKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  //Atalhos do RichEdit do Windows, que o QTextEdit nao tem
  if ((Sender = RichEdit0) or (Sender = RichEdit1)) and (Shift = [ssCtrl]) and
     TextoRicoDisponivel(TMemo(Sender)) then
    case Key of
      VK_B: begin TRAlternaEstilo(TMemo(Sender), fsBold); Key := 0; end;
      VK_I: begin TRAlternaEstilo(TMemo(Sender), fsItalic); Key := 0; end;
      VK_U: begin TRAlternaEstilo(TMemo(Sender), fsUnderline); Key := 0; end;
      VK_Y: begin TRRefaz(TMemo(Sender)); Key := 0; end;
      VK_L: begin TRAlinha(TMemo(Sender), atEsquerda); Key := 0; end;
      VK_E: begin TRAlinha(TMemo(Sender), atCentro); Key := 0; end;
      VK_R: begin TRAlinha(TMemo(Sender), atDireita); Key := 0; end;
      VK_J: begin TRAlinha(TMemo(Sender), atJustificado); Key := 0; end;
    end;
  RichEditEnter(Sender);
end;

//A barra acompanha o cursor DEPOIS que ele anda (no KeyDown/MouseDown ele
//ainda esta no lugar antigo)
procedure TfmIndex.RichEdit1KeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  edtKeyUp(Sender, Key, Shift);
  RichEditEnter(Sender);
end;

procedure TfmIndex.RichEdit1MouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  RichEditEnter(Sender);
end;

//Fonte ou tamanho escolhidos na barra: o foco volta ao texto. Sem isso o
//foco ficava no combo, o que se digitava a seguir ia para ele (a busca por
//letra trocava a fonte de novo) e, ao clicar de volta no texto, a fonte
//escolhida para o ponto de insercao se perdia
procedure TfmIndex.TxtIComboCloseUp(Sender: TObject);
begin
  if Sender is TComponent then
    Application.QueueAsyncCall(@VoltaFocoEditorRico, TComponent(Sender).Tag);
end;

procedure TfmIndex.TxtIComboKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_RETURN) and (Shift = []) and (Sender is TCustomComboBox) and
     not TCustomComboBox(Sender).DroppedDown then
  begin
    //O tamanho digitado ja foi aplicado pelo OnChange a cada tecla
    Key := 0;
    Application.QueueAsyncCall(@VoltaFocoEditorRico, TComponent(Sender).Tag);
  end;
end;

//Depois que o popup do combo fecha (o Qt devolve o foco ao combo nesse meio
//tempo); o cursor e o formato pendente do QTextEdit nao mudam com o foco
procedure TfmIndex.VoltaFocoEditorRico(Data: PtrInt);
var
  c: TComponent;
begin
  c := FindComponent('RichEdit' + IntToStr(Data));
  if (c is TMemo) and TMemo(c).CanFocus then
  begin
    TMemo(c).SetFocus;
    RichEditEnter(c);
  end;
end;

function TfmIndex.AnotacaoRica(Sender: TObject): Boolean;
var
  c: TComponent;
begin
  //A barra do Texto Interativo (Tag 0) e a das Anotacoes (Tag 1) usam os
  //mesmos handlers; cada uma age no seu editor
  FMemoRico := nil;
  if Sender is TComponent then
  begin
    c := FindComponent('RichEdit' + IntToStr(TComponent(Sender).Tag));
    if ((c = RichEdit0) or (c = RichEdit1)) and TextoRicoDisponivel(TMemo(c)) then
      FMemoRico := TMemo(c);
  end;
  Result := FMemoRico <> nil;
end;

//Estado da barra das Anotacoes pelo formato onde esta o cursor (o
//SelAttributes/Paragraph do RichEditEnter do Delphi)
procedure TfmIndex.SincronizaBarraAnotacoes;
var
  e: TEstadoTexto;
  i: Integer;
  t: string;
  fc, tam: TComboBox;
  cor: TComponent;

  procedure Baixa(const nome: string; valor: Boolean);
  var
    b: TComponent;
  begin
    b := FindComponent(nome + t);
    if b is TSpeedButton then
      TSpeedButton(b).Down := valor;
  end;

begin
  if carrega_opc or FSincronizandoAnotacoes or (FMemoRico = nil) then
    Exit;
  if not TRLeEstado(FMemoRico, e) then
    Exit;

  t := IntToStr(FMemoRico.Tag);
  fc := TComboBox(FindComponent('fcTxtI' + t));
  tam := TComboBox(FindComponent('seTxtITamanho' + t));
  cor := FindComponent('cbColorTxtI' + t);
  FSincronizandoAnotacoes := True;
  try
    if fc <> nil then
    begin
      if fc.Items.Count = 0 then
      begin
        fc.Items.Assign(Screen.Fonts);
        fc.DropDownCount := 16;
      end;
      i := fc.Items.IndexOf(e.Fonte);
      if (i < 0) and (e.Fonte <> '') then
        i := fc.Items.Add(e.Fonte);
      if fc.ItemIndex <> i then
        fc.ItemIndex := i;
    end;
    if (tam <> nil) and (tam.Text <> IntToStr(e.Tamanho)) then
      tam.Text := IntToStr(e.Tamanho);

    Baixa('btfsBold', e.Negrito);
    Baixa('btfsItalic', e.Italico);
    Baixa('btfsUnderline', e.Sublinhado);
    Baixa('btfsStrikeOut', e.Riscado);
    if cor is TfmColorButton then
      TfmColorButton(cor).ColorValue := e.Cor;
    Baixa('bttaLeftJustify', e.Alinhamento in [atEsquerda, atJustificado]);
    Baixa('bttaCenter', e.Alinhamento = atCentro);
    Baixa('bttaRightJustify', e.Alinhamento = atDireita);
  finally
    FSincronizandoAnotacoes := False;
  end;
end;

function TfmIndex.arqAnotacoesLiturgia(const dia: string): string;
begin
  Result := dir_dados + 'AnotacoesLiturgia_' + dia + '.rtf';
end;

//Foco num campo de texto: atalhos como o Ctrl+V sao dele, nao da tela
function TfmIndex.DigitandoTexto: Boolean;
begin
  Result := (Screen.ActiveControl is TCustomEdit) or
            (Screen.ActiveControl is TCustomComboBox);
end;

procedure TfmIndex.RichEditMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  RichEditEnter(Sender);
end;

procedure TfmIndex.RestartApplication;
begin
  //Solta o mutex antes de relançar, senão a nova cópia se recusa a abrir
  LiberaInstanciaUnica;

  { Antes: ShellExecute(ParamStr(0)). No Linux o shim vira xdg-open, que nao
    executa binario: depois de baixar o banco no arranque o navegador abria
    o proprio LouvorJA como download. ReabrePrograma inicia o executavel
    (ou o $APPIMAGE) direto, com os mesmos parametros. }
  ReabrePrograma(True);


  DM.tmrSair.enabled := true;
  Halt;
end;

{$IFDEF MSWINDOWS}
procedure TfmIndex.WndProc(var Message: TMessage);
var
  dados: PCopyDataStruct;
begin
  if (WM_LOUVORJA_RESTAURA <> 0)
    and (Message.Msg = WM_LOUVORJA_RESTAURA)
    and (Cardinal(Message.WParam) = IdInstanciaUnica) then
    TrazJanelaParaFrente(Self);

  //Arquivo aberto pelo Windows enquanto o programa já estava rodando: a outra
  //instância entrega o caminho aqui em vez de tentar abrir uma segunda cópia
  if (Message.Msg = WM_COPYDATA) then
  begin
    dados := PCopyDataStruct(Message.LParam);
    if (dados <> nil) and (Cardinal(dados^.dwData) = IdInstanciaUnica) then
    begin
      arquivo_recebido := PChar(dados^.lpData);
      Message.Result := 1;

      //Abrir aqui dentro travaria a instância que enviou até o arquivo
      //terminar de abrir; a mensagem postada trata isso depois
      PostMessage(Handle, WM_LOUVORJA_ABRE_ARQUIVO, 0, 0);
      Exit;
    end;
  end;

  if (WM_LOUVORJA_ABRE_ARQUIVO <> 0)
    and (Message.Msg = WM_LOUVORJA_ABRE_ARQUIVO)
    and (Trim(arquivo_recebido) <> '') then
  begin
    //Mesmo caminho usado pelos itens da liturgia. O programa já estava aberto
    //quando o arquivo chegou, então um arquivo inválido apenas avisa: encerrar
    //aqui derrubaria a sessão que o usuário já tinha em andamento
    abrirArquivo(arquivo_recebido);
    arquivo_recebido := '';
    Exit;
  end;

  inherited WndProc(Message);
end;
{$ELSE}
procedure TfmIndex.WndProc(var Message: TLMessage);
begin
  inherited WndProc(Message);
end;
{$ENDIF}

procedure TfmIndex.RE_SetSelBgColor(RichEdit: TMemo; AColor: TColor);
{$IFDEF MSWINDOWS}
var
  Format: CHARFORMAT2;
begin
  FillChar(Format, SizeOf(Format), 0);
  with Format do
  begin
    cbSize := SizeOf(Format);
    dwMask := CFM_BACKCOLOR;
    crBackColor := AColor;
    RichEdit.Perform(EM_SETCHARFORMAT, SCF_SELECTION, Longint(@Format));
  end;
end;
{$ELSE}
begin
  { Port: realce de selecao vem do uTextoRico (TRAplicaRealce); TMemo puro nao tem }
end;
{$ENDIF}

procedure TfmIndex.SorteioContador;
begin
  lblNumSortDisp.Caption := 'Disponíveis: ' + IntToStr(vlSorteio.Strings.Count);
  lblNumSortSort.Caption := 'Sorteados: ' + IntToStr(vlSorteados.Strings.Count);
end;

{ Barra "Todas, A ... Z" do Localizar Musica. As abas nativas do TTabControl
  mudam de forma a cada estilo (caixas no Fusion, "pilula" alta no Kvantum,
  cortadas depois do "S" com setas no Breeze). Como no ribbon e nas abas de
  conteudo, a barra e desenhada aqui; o tabLetras fica invisivel e continua
  guardando a lista e a letra escolhida.
  Como no Delphi, a lista fica num quadro (FMolduraLetras) e a letra ativa e
  uma aba aberta nele: lateral esquerda, topo e lateral direita, sem linha
  embaixo. A barra desenha so as abas; o quadro, a linha de cima com a
  abertura da aba ativa. }
type
  { acesso a FixedGridLineColor (protegida no TDBGrid) }
  TGradeTitulo = class(TDBGrid);

{ Grade lisa da Localizar Musicas, usada tambem nos Hinarios. Sem borda: a
  de fora dobraria a linha do quadro ou cortaria a juncao com a aba. Flat:
  sem o relevo branco no topo e na esquerda do titulo, que ficava a 2 px da
  linha de base e a fazia parecer mais clara (no Delphi, o TbsSkinDBGrid nao
  tem borda propria e o titulo e liso). Linhas do titulo na cor do proprio
  titulo: como no Delphi, o conteudo continua a aba sem divisoria (pretas,
  separavam a aba da lista). Titulo na fonte das abas, sem negrito (no
  Delphi, UseSkinFont). }
procedure GradeLisa(g: TDBGrid);
begin
  g.BorderStyle := bsNone;
  g.Flat := True;
  TGradeTitulo(g).FixedGridLineColor := g.FixedColor;
  g.TitleFont.Name := 'Tahoma';
  g.TitleFont.Size := 9;
  g.TitleFont.Style := [];
end;

procedure TfmIndex.CriaBarraLetras;
begin
  FBarraLetras := TPaintBox.Create(Self);
  FBarraLetras.Parent := tsBuscaMusica;
  FBarraLetras.Top := tabLetras.Top;
  FBarraLetras.Height := 24;
  FBarraLetras.Align := alTop;
  FBarraLetras.OnPaint := @LetrasPaint;
  FBarraLetras.OnMouseDown := @LetrasMouseDown;
  FBarraLetras.OnMouseMove := @LetrasMouseMove;
  FBarraLetras.OnMouseLeave := @LetrasMouseLeave;
  { o conteudo que estava dentro do TTabControl passa para o quadro: linha de
    1 px e 1 px de folga ate a lista, como no Delphi }
  FMolduraLetras := TPanel.Create(Self);
  FMolduraLetras.Parent := tsBuscaMusica;
  FMolduraLetras.Align := alClient;
  FMolduraLetras.BevelOuter := bvNone;
  FMolduraLetras.BorderWidth := 2;
  FMolduraLetras.ParentColor := True;
  { ' ' e nao '': o TCustomPanel.Paint desenha o Caption, e vazio o Qt
    devolve o titulo da janela }
  FMolduraLetras.Caption := ' ';
  FMolduraLetras.OnPaint := @MolduraLetrasPaint;
  pnlreBusca.Parent := FMolduraLetras;
  bsSkinScrollBar8.Parent := FMolduraLetras;
  DBGrid2.Parent := FMolduraLetras;
  { a borda agora e o quadro }
  LigaGradeLista(DBGrid2);
  tabLetras.Visible := False;
end;

{ Listas de musicas e hinos (Localizar Musicas, Hinario e Hinario 1996), como
  o TbsSkinDBGrid do Delphi: grade lisa; linha atual sempre realcada em cinza,
  com ou sem foco (a cor vem de DBGrid2PrepareCanvas; no Qt era o azul do
  estilo); e a roda do mouse rola a lista. }
procedure TfmIndex.LigaGradeLista(g: TDBGrid);
begin
  GradeLisa(g);
  g.Options := g.Options + [dgAlwaysShowSelection];
  g.FocusRectVisible := False;
  g.OnPrepareCanvas := @DBGrid2PrepareCanvas;
  g.OnMouseWheel := @GradeListaRoda;
end;

{ Roda do mouse nas listas, como no TrataRodaMouse do Delphi: o registro atual
  vai para alem da parte visivel, a "linhas por giro" do sistema (3), e a
  lista rola junto. No LCL a grade andava 1 registro por giro dentro da tela
  e so rolava quando a selecao chegava a borda. A roda fracionada do touchpad
  e somada ate completar um giro (120). }
procedure TfmIndex.GradeListaRoda(Sender: TObject; Shift: TShiftState;
  WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean);
var
  g: TGradeTitulo;
  ds: TDataSet;
  giros, passo, visiveis, indice: Integer;
begin
  Handled := True;
  g := TGradeTitulo(Sender);
  if (g.DataSource = nil) or (g.DataSource.DataSet = nil) or
     not g.DataSource.DataSet.Active then
    Exit;
  ds := g.DataSource.DataSet;
  FRodaResto := FRodaResto + WheelDelta;
  giros := FRodaResto div 120;
  FRodaResto := FRodaResto - giros * 120;
  passo := Mouse.WheelScrollLines;
  if passo <= 0 then
    passo := 3;
  while giros <> 0 do
  begin
    visiveis := Max(1, g.VisibleRowCount);
    indice := Max(0, g.Row - g.TopRow);
    if giros > 0 then
    begin
      ds.MoveBy(-(indice + passo));
      Dec(giros);
    end
    else
    begin
      ds.MoveBy((visiveis - 1 - indice) + passo);
      Inc(giros);
    end;
  end;
end;

{ contorno das abas desenhadas, como no Delphi (ABABAB sobre a pagina F1F1F1);
  o mesmo tom no tema escuro, clareando em vez de escurecer }
function TfmIndex.CorContornoAba(cPag: TColor): TColor;
var
  d: Integer;
begin
  if Lumi(cPag) > 128 then d := -20 else d := 20;
  Result := RGB(EnsureRange(Red(cPag) + 3 * d + d div 2, 0, 255),
    EnsureRange(Green(cPag) + 3 * d + d div 2, 0, 255),
    EnsureRange(Blue(cPag) + 3 * d + d div 2, 0, 255));
end;

{ "Todas" tem 52 px; as letras, ate 42 px, encolhendo na janela estreita.
  Sem margem: a aba "Todas" comeca na lateral esquerda do quadro, como no
  Delphi. }
procedure TfmIndex.LetraRetangulo(i: Integer; out r: TRect);
const
  MARGEM = 0;
  TODAS = 52;
var
  larg: Integer;
begin
  larg := Min(42, (FBarraLetras.Width - 2 * MARGEM - TODAS) div Max(1, tabLetras.Tabs.Count - 1));
  if i = 0 then
    r := Rect(MARGEM, 0, MARGEM + TODAS, FBarraLetras.Height)
  else
    r := Rect(MARGEM + TODAS + (i - 1) * larg, 0, MARGEM + TODAS + i * larg, FBarraLetras.Height);
end;

function TfmIndex.LetraNoPonto(MX: Integer): Integer;
var
  i: Integer;
  r: TRect;
begin
  for i := 0 to tabLetras.Tabs.Count - 1 do
  begin
    LetraRetangulo(i, r);
    if (MX >= r.Left) and (MX < r.Right) then Exit(i);
  end;
  Result := -1;
end;

procedure TfmIndex.LetrasPaint(Sender: TObject);
var
  c: TCanvas;
  i, d, hB: Integer;
  r, ativa: TRect;
  txt: string;
  cPag: TColor;
begin
  cPag := ColorToRGB(Color);
  if Lumi(cPag) > 128 then d := -20 else d := 20;
  c := FBarraLetras.Canvas;
  c.Brush.Style := bsSolid;
  c.Brush.Color := cPag;
  c.FillRect(0, 0, FBarraLetras.Width, FBarraLetras.Height);
  c.Font.Name := 'Tahoma';
  c.Font.Size := 9;
  if Lumi(cPag) > 160 then c.Font.Color := RGB($1F, $1F, $1F) else c.Font.Color := clWhite;
  hB := FBarraLetras.Height;
  ativa := Rect(0, 0, 0, 0);
  for i := 0 to tabLetras.Tabs.Count - 1 do
  begin
    LetraRetangulo(i, r);
    if i = tabLetras.TabIndex then
      ativa := r
    else if i = FHoverLetra then
    begin
      { realce leve, no mesmo tom das abas de conteudo; sem contorno, para
        nao virar botao }
      c.Brush.Style := bsSolid;
      c.Brush.Color := RGB(EnsureRange(Red(cPag) + d * 3 div 5, 0, 255),
        EnsureRange(Green(cPag) + d * 3 div 5, 0, 255), EnsureRange(Blue(cPag) + d * 3 div 5, 0, 255));
      c.FillRect(r.Left, 2, r.Right, hB);
    end;
    txt := tabLetras.Tabs[i];
    c.Brush.Style := bsClear;
    c.TextOut(r.Left + (r.Right - r.Left - c.TextWidth(txt)) div 2, (FBarraLetras.Height - c.TextHeight(txt)) div 2 + 1, txt);
  end;
  { aba ativa: lateral esquerda, topo e lateral direita ate o pe da barra; a
    linha de baixo e do quadro (MolduraLetrasPaint), aberta sob esta aba }
  if ativa.Right > 0 then
  begin
    c.Pen.Color := CorContornoAba(cPag);
    c.Pen.Width := 1;
    c.Line(ativa.Left, hB, ativa.Left, 2);
    c.Line(ativa.Left, 2, ativa.Right - 1, 2);
    c.Line(ativa.Right - 1, 2, ativa.Right - 1, hB);
  end;
  c.Brush.Style := bsSolid;
end;

{ quadro da lista: laterais e base, e em cima a linha de base das abas, com
  a abertura sob a aba ativa (o FBarraLetras fica logo acima, na mesma
  coluna 0) }
procedure TfmIndex.MolduraLetrasPaint(Sender: TObject);
var
  c: TCanvas;
  w, h: Integer;
  ativa: TRect;
begin
  c := FMolduraLetras.Canvas;
  w := FMolduraLetras.Width;
  h := FMolduraLetras.Height;
  c.Pen.Color := CorContornoAba(ColorToRGB(Color));
  c.Pen.Width := 1;
  c.Line(0, 0, 0, h);
  c.Line(w - 1, 0, w - 1, h);
  c.Line(0, h - 1, w, h - 1);
  if (tabLetras.TabIndex >= 0) and (tabLetras.TabIndex < tabLetras.Tabs.Count) then
  begin
    LetraRetangulo(tabLetras.TabIndex, ativa);
    if ativa.Left > 0 then
      c.Line(0, 0, ativa.Left + 1, 0);
    c.Line(ativa.Right - 1, 0, w, 0);
  end
  else
    c.Line(0, 0, w, 0);
end;

procedure TfmIndex.LetrasMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; MX, MY: Integer);
var
  i: Integer;
begin
  if Button <> mbLeft then Exit;
  i := LetraNoPonto(MX);
  if (i < 0) or (i = tabLetras.TabIndex) then Exit;
  tabLetras.TabIndex := i;
  FBarraLetras.Invalidate;
  FMolduraLetras.Invalidate;
  tabLetrasChange(tabLetras);
end;

procedure TfmIndex.LetrasMouseMove(Sender: TObject; Shift: TShiftState; MX, MY: Integer);
var
  i: Integer;
begin
  i := LetraNoPonto(MX);
  if i = FHoverLetra then Exit;
  FHoverLetra := i;
  FBarraLetras.Invalidate;
end;

procedure TfmIndex.LetrasMouseLeave(Sender: TObject);
begin
  if FHoverLetra < 0 then Exit;
  FHoverLetra := -1;
  FBarraLetras.Invalidate;
end;

{ "Atualizar Canais / Listas de Reproducao / Videos": a pagina de Videos
  On-line e sempre clara (como no Delphi), mas os botoes seguiam o estilo e no
  tema escuro viravam barras quase pretas. Cores fixas, iguais nos dois temas,
  com realce ao passar o mouse. Aplicado na primeira vez que a pagina abre
  (pedir o Handle no FormCreate mostra a janela cedo demais). }
procedure TfmIndex.EstilizaBotoesOnline;
{$IFNDEF MSWINDOWS}
const
  ESTILO = 'QPushButton { background-color: #e2e2e2; color: #1f1f1f; border: 1px solid #ababab; }' +
    'QPushButton:hover { background-color: #d6e4f5; border-color: #2a579a; }' +
    'QPushButton:pressed { background-color: #c0d5ef; }' +
    'QPushButton:disabled { color: #6a6a6a; }';
var
  botoes: array[0..2] of TButton;
  i: Integer;
  css: WideString;
{$ENDIF}
begin
  if FBotoesOnlineEstilizados then Exit;
  FBotoesOnlineEstilizados := True;
  {$IFNDEF MSWINDOWS}
  botoes[0] := bsSkinButton25;
  botoes[1] := bsSkinButton24;
  botoes[2] := bsSkinButton26;
  css := ESTILO;
  for i := 0 to 2 do
    QWidget_setStyleSheet(TQtWidget(botoes[i].Handle).Widget, @css);
  {$ENDIF}
end;

procedure TfmIndex.tabLetrasChange(Sender: TObject);
begin
  txtBuscaChange(Sender);
end;

function TfmIndex.termo_busca(busca: string): string;
var
  busca_ori: string;
begin
  busca_ori := busca;
  busca := RemoveAcento(busca);
  busca := StringReplace(busca,'*','%',[rfIgnoreCase, rfReplaceAll]);
//  busca := StringReplace(busca,'a','[aáàâãä]',[rfIgnoreCase, rfReplaceAll]);
//  busca := StringReplace(busca,'e','[eéèêë]',[rfIgnoreCase, rfReplaceAll]);
//  busca := StringReplace(busca,'i','[iíìîï]',[rfIgnoreCase, rfReplaceAll]);
//  busca := StringReplace(busca,'o','[oóòôõö]',[rfIgnoreCase, rfReplaceAll]);
//  busca := StringReplace(busca,'u','[uúùûü]',[rfIgnoreCase, rfReplaceAll]);
//  busca := StringReplace(busca,'c','[cç]',[rfIgnoreCase, rfReplaceAll]);
//  loadCol.Strings.Values['BUSCA:'+busca_ori] := busca;
  busca := LowerCase(busca);
  Result := busca;
end;

{ A Biblia nao tem coluna sem acento (como NOME_SEMAC dos hinos): com o
  termo_busca, "coração" virava "coracao" e nao achava nada (o texto tem
  acento). Aqui o termo mantem o acento, em minusculas (UTF-8). O LIKE do
  SQLite so ignora a caixa no ASCII: se o termo comeca com letra acentuada,
  procura tambem com ela maiuscula ("água" acha "Água", "é" acha "É").
  O apostrofo e dobrado, senao quebrava o SQL montado por concatenacao. }
function TfmIndex.termo_busca_biblia(const campo, busca: string): string;
var
  t, ini: string;
begin
  t := UTF8LowerCase(busca);
  t := StringReplace(t, '*', '%', [rfReplaceAll]);
  t := StringReplace(t, '''', '''''', [rfReplaceAll]);
  Result := campo + ' LIKE ''%' + t + '%''';
  if (t <> '') and (Ord(t[1]) > 127) then
  begin
    ini := UTF8Copy(t, 1, 1);
    Result := '(' + Result + ' OR ' + campo + ' LIKE ''%' + UTF8UpperCase(ini) +
      UTF8Copy(t, 2, MaxInt) + '%'')';
  end;
end;

procedure TfmIndex.ogFavoritosItemClick(Sender: TObject);
var
  i: Integer;
  tabsheet: TTabSheet;
  nome,nome_aba: string;
begin
  if carrega_opc = true then Exit;

  { Port LCL: sem este guard, ItemIndex=-1 (lista vazia / sem selecao)
    gera RecNo=0 e FieldByName em registro invalido (candidato a EListError). }
  if (DM.cdsFavoritos.RecordCount <= 0) or (ogFavoritos.ItemIndex < 0) then
    Exit;

  i := ogFavoritos.ItemIndex+1;
  if i > DM.cdsFavoritos.RecordCount then
    Exit;
  DM.cdsFavoritos.RecNo := i;

  tabsheet := TTabSheet(FindComponent(DM.cdsFavoritos.FieldByName('NOME_ABA').AsString));
  if assigned(tabsheet)
    then abrePagina(tabsheet)
  else
  begin
    nome_aba := DM.cdsFavoritos.FieldByName('NOME_ABA').AsString;
    nome := DM.cdsFavoritos.FieldByName('NOME').AsString;
    if PerguntaSimNao('Esta página não existe ou foi removida nesta versão! Deseja remover ''' + nome + ''' dos favoritos?', titulo) then
    begin
      DM.cdsFavoritos.Locate('NOME_ABA', nome_aba, []);
      DM.cdsFavoritos.Delete;

      carregaFavoritos();
      botoesFavoritos('add');
      application.messagebox(PChar(string('Página '''+nome+''' removida com sucesso dos favoritos!')), fmIndex.TITULO, MB_OK + MB_ICONINFORMATION);
      exit;
    end
    else
    begin
      carregaFavoritos();
      botoesFavoritos('add');
    end;
  end;

end;

{ Port: o caminho escolhido recebia +'\' (separador do Windows). No Linux,
  "/home/x" virava "/home/x\", que nao existe: escolher pasta sempre dava
  "Diretorio nao localizado!" (ex.: Exportar Arquivo de Liturgia) e a pasta
  lembrada para a proxima abertura nunca era achada. Agora usa PathDelim. }
function TfmIndex.openDialog(tipo, filtros, ppar: string;
  multiplos: boolean;diretorio_inicial:string;titulo_dialog:string;nome_arquivo:string): string;
var
  titulo_dialog_def: string;
  filtros_def: string;
  param_def: string;
  dir,arq,a: string;
  i: Integer;
begin
  if (tipo = 'arquivo') then
  begin
    titulo_dialog_def := 'Abrir arquivo';
    filtros_def := 'Todos os Arquivos (*.*)|*.*';
    param_def := 'Geral';
  end
  else
  if (tipo = 'imagem') then
  begin
    titulo_dialog_def := 'Abrir imagem';
    filtros_def := 'Arquivos de Imagem (*.png_old;*.gif;*.png;*.jpg;*.jpeg;*.bmp;*.tif;*.tiff;*.ico;*.emf;*.wmf)|*.png_old;*.gif;*.png;*.jpg;*.jpeg;*.bmp;*.tif;*.tiff;*.ico;*.emf;*.wmf';
    param_def := 'GeralImagem';
  end
  else
  if (tipo = 'musica_mp3') then
  begin
    titulo_dialog_def := 'Abrir música';
    filtros_def := 'Arquivos de Áudio MP3 (*.mp3)|*.mp3';
    param_def := 'GeralAudio';
  end
  else
  if (tipo = 'texto') then
  begin
    titulo_dialog_def := 'Abrir arquivo de texto';
    filtros_def := 'Arquivo de Texto (*.txt)|*.txt|Arquivo CSV (*.csv)|*.csv|Todos os Arquivos (*.*)|*.*';
    param_def := 'GeralTexto';
  end
  else
  if (tipo = 'pasta') then
  begin
    titulo_dialog_def := 'Selecione o Diretório';
    filtros_def := '';
    param_def := 'GeralPasta';
  end
  else
  begin
    titulo_dialog_def := 'Abrir';
    filtros_def := 'Todos os Arquivos (*.*)|*.*';
    param_def := 'Geral';
  end;

  if trim(filtros) = '' then filtros := filtros_def;
  if trim(ppar) = '' then ppar := param_def;
  if trim(titulo_dialog) = '' then titulo_dialog := titulo_dialog_def;
  nome_arquivo := Trim(nome_arquivo);

  dir := '';
  arq := '';
  if (trim(diretorio_inicial) <> '') then
  begin
    dir := diretorio(diretorio_inicial);
    if not DirectoryExists(dir) then dir := '';
  end;
  if (Trim(dir) <> '') and (DirectoryExists(ExtractFilePath(Application.ExeName)+dir))
    then dir := ExtractFilePath(Application.ExeName)+dir;
  if Trim(dir) = '' then
  begin
    dir := lerParam('OpenDialog', ppar, param_def);
    dir := diretorio(dir);
    if not DirectoryExists(dir) then dir := '';
  end;

  if (tipo = 'imagem') then
  begin
    DM.OpenPictureDialog.Title := titulo_dialog;
    DM.OpenPictureDialog.Filter := filtros;
    if (multiplos)
      then DM.OpenPictureDialog.Options := DM.OpenPictureDialog.Options + [ofAllowMultiSelect]
      else DM.OpenPictureDialog.Options := DM.OpenPictureDialog.Options - [ofAllowMultiSelect];
    DM.OpenPictureDialog.FileName := nome_arquivo;
    DM.OpenPictureDialog.InitialDir := dir;
    if (DM.OpenPictureDialog.Execute) then
    begin
      for i := 0 to DM.OpenPictureDialog.Files.Count - 1 do
      begin
        a := DM.OpenPictureDialog.Files[i];
        a := diretorio(a);

        if not FileExists(a) then
        begin
          if DM.OpenPictureDialog.Files.Count = 1
            then application.messagebox(PChar(string('Imagem '+arq+' não localizada!')), TITULO, MB_ok + mb_iconerror);
          a := '';
        end;

        if a <> '' then
        begin
          if ppar <> '' then gravaParam('OpenDialog', ppar, diretorio(ExtractFileDir(a)+PathDelim));
          if arq <> '' then arq := arq + '|';
          arq := arq + a;
        end;
      end;
    end;
  end
  else
  if (tipo = 'texto') then
  begin
    DM.OpenTextFileDialog.Title := titulo_dialog;
    DM.OpenTextFileDialog.Filter := filtros;
    if (multiplos)
      then DM.OpenTextFileDialog.Options := DM.OpenTextFileDialog.Options + [ofAllowMultiSelect]
      else DM.OpenTextFileDialog.Options := DM.OpenTextFileDialog.Options - [ofAllowMultiSelect];
    DM.OpenTextFileDialog.FileName := nome_arquivo;
    DM.OpenTextFileDialog.InitialDir := dir;
    if (DM.OpenTextFileDialog.Execute) then
    begin
      for i := 0 to DM.OpenTextFileDialog.Files.Count - 1 do
      begin
        a := DM.OpenTextFileDialog.Files[i];
        a := diretorio(a);

        if not FileExists(a) then
        begin
          if DM.OpenTextFileDialog.Files.Count = 1
            then application.messagebox(PChar(string('Arquivo '+arq+' não localizado!')), TITULO, MB_ok + mb_iconerror);
          a := '';
        end;

        if a <> '' then
        begin
          if ppar <> '' then gravaParam('OpenDialog', ppar, diretorio(ExtractFileDir(a)+PathDelim));
          if arq <> '' then arq := arq + '|';
          arq := arq + a;
        end;
      end;
    end;
  end
  else
  if (tipo = 'pasta') then
  begin
    DM.DirectoryDialog.Title := titulo_dialog;
    DM.DirectoryDialog.FileName := dir;
    if (DM.DirectoryDialog.Execute) then
    begin
      a := DM.DirectoryDialog.FileName;
      a := diretorio(a+PathDelim);

      if not DirectoryExists(a) then
      begin
        application.messagebox(PChar(string('Diretório '+arq+' não localizado!')), TITULO, MB_ok + mb_iconerror);
        a := '';
      end;

      if a <> '' then
      begin
        if ppar <> '' then gravaParam('OpenDialog', ppar, diretorio(a+PathDelim));
        arq := a;
      end;
    end;
  end
  else
  begin
    DM.OpenDialog.Title := titulo_dialog;
    DM.OpenDialog.Filter := filtros;
    if (multiplos)
      then DM.OpenDialog.Options := DM.OpenDialog.Options + [ofAllowMultiSelect]
      else DM.OpenDialog.Options := DM.OpenDialog.Options - [ofAllowMultiSelect];
    DM.OpenDialog.FileName := nome_arquivo;
    DM.OpenDialog.InitialDir := dir;
    if (DM.OpenDialog.Execute) then
    begin
      for i := 0 to DM.OpenDialog.Files.Count - 1 do
      begin
        a := DM.OpenDialog.Files[i];
        a := diretorio(a);

        if not FileExists(a) then
        begin
          if DM.OpenDialog.Files.Count = 1
            then application.messagebox(PChar(string('Arquivo '+arq+' não localizado!')), TITULO, MB_ok + mb_iconerror);
          a := '';
        end;

        if a <> '' then
        begin
          if ppar <> '' then gravaParam('OpenDialog', ppar, diretorio(ExtractFileDir(a)+PathDelim));
          if arq <> '' then arq := arq + '|';
          arq := arq + a;
        end;
      end;
    end;
  end;

  if (Trim(arq) = '') then arq := Trim(arq);

  Result := arq;
end;

function TfmIndex.saveDialog(tipo, filtros, ppar, diretorio_inicial,
  titulo_dialog: string;nome_arquivo:string): string;
var
  titulo_dialog_def: string;
  filtros_def: string;
  param_def: string;
  dir,arq: string;
  ext: TStringList;
  ext_info: string;
begin
  if (tipo = 'arquivo') then
  begin
    titulo_dialog_def := 'Salvar arquivo';
    filtros_def := 'Todos os Arquivos (*.*)|*.*';
    param_def := 'Geral';
  end
  else
  if (tipo = 'imagem') then
  begin
    titulo_dialog_def := 'Salvar imagem';
    filtros_def := 'PNG (*.png)|*.png|GIF (*.gif)|*.gif|JPEG (*.jpg;*.jpeg)|*.jpg;*.jpeg|BMP (*.bmp)|*.bmp|TIFF (*.tif;*.tiff)|*.tif;*.tiff|ICO (*.ico)|*.ico|EMF (*.emf)|*.emf|WMF (*.wmf)|*.wmf';
    param_def := 'GeralImagem';
  end
  else
  if (tipo = 'texto') then
  begin
    titulo_dialog_def := 'Salvar arquivo de texto';
    filtros_def := 'Arquivo de Texto (*.txt)|*.txt|Arquivo CSV (*.csv)';
    param_def := 'GeralTexto';
  end
  else
  begin
    titulo_dialog_def := 'Salvar';
    filtros_def := 'Todos os Arquivos (*.*)|*.*';
    param_def := 'Geral';
  end;

  if trim(filtros) = '' then filtros := filtros_def;
  if trim(ppar) = '' then ppar := param_def;
  if trim(titulo_dialog) = '' then titulo_dialog := titulo_dialog_def;
  nome_arquivo := Trim(nome_arquivo);

  ext := TStringList.Create;
  ExtractStrings(['|'], [], PChar(filtros), ext);

  dir := '';
  arq := '';
  if (trim(diretorio_inicial) <> '') then
  begin
    dir := diretorio(diretorio_inicial);
    if not DirectoryExists(dir) then dir := '';
  end;
  if (Trim(dir) <> '') and (DirectoryExists(ExtractFilePath(Application.ExeName)+dir))
    then dir := ExtractFilePath(Application.ExeName)+dir;
  if Trim(dir) = '' then
  begin
    dir := lerParam('OpenDialog', ppar, param_def);
    dir := diretorio(dir);
    if not DirectoryExists(dir) then dir := '';
  end;

  if (tipo = 'imagem') then
  begin
    DM.SavePictureDialog.Title := titulo_dialog;
    DM.SavePictureDialog.Filter := filtros;
    DM.SavePictureDialog.FileName := nome_arquivo;
    DM.SavePictureDialog.InitialDir := dir;
    if (DM.SavePictureDialog.Execute) then
    begin
      arq := DM.SavePictureDialog.FileName;
      arq := diretorio(arq);

      if ExtractFileExt(arq) = '' then
      begin
        ext_info := ext[(DM.SavePictureDialog.FilterIndex*2)-1]+';';
        ext_info := Copy(ext_info,1,Pos(';',ext_info)-1);
        if Pos('.',ext_info) > 0
          then ext_info := Copy(ext_info,Pos('.',ext_info)+1,length(ext_info));
        ext_info := StringReplace(ext_info, '*', '', [rfIgnoreCase, rfReplaceAll]);

        if ext_info <> ''
          then arq := arq+'.'+ext_info;
      end;

      if FileExists(arq) then
        if not PerguntaSimNao('Já existe uma imagem com este nome neste diretório. Deseja substituir a imagem?', TITULO) then
          arq := '';

      if arq <> '' then
        if ppar <> '' then gravaParam('OpenDialog', ppar, diretorio(ExtractFileDir(arq)+PathDelim));
    end;
  end
  else
  if (tipo = 'texto') then
  begin
    DM.SaveTextFileDialog.Title := titulo_dialog;
    DM.SaveTextFileDialog.Filter := filtros;
    DM.SaveTextFileDialog.FileName := nome_arquivo;
    DM.SaveTextFileDialog.InitialDir := dir;
    if (DM.SaveTextFileDialog.Execute) then
    begin
      arq := DM.SaveTextFileDialog.FileName;
      arq := diretorio(arq);

      if ExtractFileExt(arq) = '' then
      begin
        ext_info := ext[(DM.SaveTextFileDialog.FilterIndex*2)-1]+';';
        ext_info := Copy(ext_info,1,Pos(';',ext_info)-1);
        if Pos('.',ext_info) > 0
          then ext_info := Copy(ext_info,Pos('.',ext_info)+1,length(ext_info));
        ext_info := StringReplace(ext_info, '*', '', [rfIgnoreCase, rfReplaceAll]);

        if ext_info <> ''
          then arq := arq+'.'+ext_info;
      end;

      if FileExists(arq) then
        if not PerguntaSimNao('Já existe um arquivo com este nome neste diretório. Deseja substituir o arquivo?', TITULO) then
          arq := '';

      if arq <> '' then
        if ppar <> '' then gravaParam('OpenDialog', ppar, diretorio(ExtractFileDir(arq)+PathDelim));
    end;
  end
  else
  begin
    DM.SaveDialog.Title := titulo_dialog;
    DM.SaveDialog.Filter := filtros;
    DM.SaveDialog.FileName := nome_arquivo;
    DM.SaveDialog.InitialDir := dir;
    if (DM.SaveDialog.Execute) then
    begin
      arq := DM.SaveDialog.FileName;
      arq := diretorio(arq);

      if ExtractFileExt(arq) = '' then
      begin
        ext_info := ext[(DM.SaveDialog.FilterIndex*2)-1]+';';
        ext_info := Copy(ext_info,1,Pos(';',ext_info)-1);
        if Pos('.',ext_info) > 0
          then ext_info := Copy(ext_info,Pos('.',ext_info)+1,length(ext_info));
        ext_info := StringReplace(ext_info, '*', '', [rfIgnoreCase, rfReplaceAll]);

        if ext_info <> ''
          then arq := arq+'.'+ext_info;
      end;

      if FileExists(arq) then
        if not PerguntaSimNao('Já existe um arquivo com este nome neste diretório. Deseja substituir o arquivo?', TITULO) then
          arq := '';

      if arq <> '' then
        if ppar <> '' then gravaParam('OpenDialog', ppar, diretorio(ExtractFileDir(arq)+PathDelim));
    end;
  end;

  if (Trim(arq) = '') then arq := Trim(arq);

  Result := arq;
end;

procedure TfmIndex.opSortKeyPress(Sender: TObject; var Key: Char);
begin
  if not (CharInSet(Key,['0'..'9',#8])) then
    Key := #0;
end;

procedure TfmIndex.opSort_IniKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_RETURN then
    btAddSorteioClick(nil);
end;

procedure TfmIndex.opSort_NmKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_RETURN then
    btAddSorteioNMClick(nil);
end;

//Largura renderizada da aba: no VCL TbsTab.Width e a largura do rotulo; no LCL
//TTabSheet.Width e a do cliente, entao estima pelo caption (TabWidth do
//TPageControl so vale quando as abas tem largura fixa).
function LarguraAba(pc: TPageControl; indice: Integer): Integer;
begin
  if (pc.TabWidth > 0) then
    Result := pc.TabWidth
  else
    Result := (Length(pc.Pages[indice].Caption) * 7) + 24;
end;

procedure TfmIndex.PaginaMenuAtiva(page: TTabSheet;tabvinc: TTabSheet);
var
  i: integer;
  tl,idx: integer;
begin
  if page <> nil then
  begin
    page.Visible := True;
    bsRibbon1.ActivePage := page;
    { a troca por codigo nao dispara OnChange: repinta a barra de abas aqui
      para a aba ativa (ex.: Coletaneas) aparecer destacada }
    if FAbaBarra <> nil then FAbaBarra.Invalidate;
    { grupos da Biblia: reajusta ao exibir a pagina (titulos embaixo) }
    RotulosDosGrupos(bsRibbon1);
  end;

  bsRibbon1.Refresh;
  tl := 0;
  idx := -1;
  for i := 0 to bsRibbon1.PageCount - 1 do
  begin
    if (bsRibbon1.Pages[i].Tag = -1) then
    begin
      if ((page <> nil) and (bsRibbon1.Pages[i] <> page) or (page = nil)) then
        bsRibbon1.Pages[i].Visible := False;

      if (page <> nil) and (bsRibbon1.Pages[i] = page) and (bsRibbon1.Pages[i].Visible = True) then
        idx := i;
    end
    else tl := tl + LarguraAba(bsRibbon1, i)+1;
  end;

  pnlfmSubTituloRib.Visible := false;
  if idx >= 0 then
  begin
    { O rotulo da aba contextual (pnlfmTituloRib) nao aparece na barra de
      titulo: o nome da aba ja esta no titulo ("Aba - Louvor JA") e, sem as
      medidas reais das abas do ribbon, ele nao ficava sobre a aba e parecia
      um botao solto. O painel do titulo ocupa a barra inteira.
      O atalho de volta a aba (pnlfmSubTituloRib) continua sobre a aba
      contextual, a direita das abas fixas (tl + 38: os 40 px do botao de
      menu, como o AppButtonWidth do Delphi). }
    if tabvinc <> nil then lblfmTituloRib.Caption := tabvinc.Caption
    else lblfmTituloRib.Caption := '';

    pnlfmSubTituloRib.width := LarguraAba(bsRibbon1, idx);
    pnlfmSubTituloRib.Left := tl + 38;
    pnlfmSubTituloRib.Top := pnlfmTituloRib.Top+pnlfmTituloRib.height;
    pnlfmSubTituloRib.Height := 31;
    pnlfmSubTituloRib.Caption := bsRibbon1.ActivePage.Caption;
    pnlfmSubTituloRib.Tag := 1;
  end
  else
  begin
    pnlfmTituloRib.Visible := false;
    pnlfmSubTituloRib.Caption := '';
    pnlfmSubTituloRib.Tag := 0;
  end;

  { btAppMenu e filho de pnlTitForm (ver FormCreate): acompanha o painel e nao
    depende de z-order contra os paineis alinhados da barra de titulo. }
end;

{ Titulo da barra superior: centralizado no meio da janela, que nao depende
  da aba, para o texto nao "dancar" ao trocar de aba. Titulo que nao cabe
  ali (janela estreita) fica o mais perto do meio sem passar da folga de
  12 px da borda esquerda nem dos botoes da janela; se nem assim couber,
  comeca na folga e e cortado antes dos botoes.
  Antes o painel trocava de alinhamento: na tela inicial centralizava so na
  area a esquerda dos botoes e, com aba aberta, encolhia sobre as abas fixas
  e alinhava o texto colado na borda esquerda. }
procedure TfmIndex.pnlTitFormPaint(Sender: TObject);
const
  FOLGA = 12;
var
  ini, fim, tw, x: Integer;
  r: TRect;
  ts: TTextStyle;
begin
  if FTituloBarra = '' then Exit;
  pnlTitForm.Canvas.Font.Assign(pnlTitForm.Font);
  tw := pnlTitForm.Canvas.TextWidth(FTituloBarra);
  { coordenadas do proprio pnlTitForm (as do Canvas); o meio da janela vem
    em coordenadas da barra, por isso o - Left }
  ini := FOLGA;
  if btAppMenu.Visible and (btAppMenu.Parent = pnlTitForm) then
    ini := Max(ini, btAppMenu.Left + btAppMenu.Width + FOLGA);
  fim := pnlTitForm.ClientWidth - FOLGA;
  x := pnlfmBarraTituloForm.ClientWidth div 2 - pnlTitForm.Left - tw div 2;
  if tw <= fim - ini then
    x := EnsureRange(x, ini, fim - tw)
  else
    x := ini;
  r := Rect(x, 0, Max(x, fim), pnlTitForm.ClientHeight);
  ts := pnlTitForm.Canvas.TextStyle;
  ts.Layout := tlCenter;
  ts.Alignment := taLeftJustify;
  ts.SingleLine := True;
  ts.Clipping := True;
  ts.EndEllipsis := True;
  ts.Opaque := False;
  pnlTitForm.Canvas.Brush.Style := bsClear;
  pnlTitForm.Canvas.TextRect(r, r.Left, r.Top, FTituloBarra, ts);
end;

{ Texto da barra de titulo. Fica fora do Caption do painel porque o
  TCustomPanel.Paint desenha o Caption sempre (ShowCaption nao o esconde
  nesta LCL): o Caption fica ' ' (o do .lfm; vazio, o Qt devolve o titulo
  da janela) e quem desenha e pnlTitFormPaint. So repinta se mudou. }
procedure TfmIndex.DefineTituloBarra(const s: string);
begin
  if s = FTituloBarra then Exit;
  FTituloBarra := s;
  pnlTitForm.Invalidate;
end;

{ o ponto de centro depende da largura: redesenha o texto inteiro }
procedure TfmIndex.pnlTitFormResize(Sender: TObject);
begin
  pnlTitForm.Invalidate;
end;

procedure TfmIndex.PanelColorClick(Sender: TObject);
var
  Panel: TPanel;
begin
  if Sender is TPanel
    then Panel := TPanel(TPanel(Sender))
    else Panel := TPanel(TPanel(Sender).Parent);

  DM.ColorDialog.Color := Panel.Color;
  DM.ColorDialog.Execute;
  Panel.Color := DM.ColorDialog.Color;

  gravaParam(Panel.Parent.Name, 'cor', ColorToString(DM.ColorDialog.Color), arq_liturgia);
end;

procedure TfmIndex.pnlfmBarraTituloFormDblClick(Sender: TObject);
begin
  btwsMaximizedClick(Sender);
end;

procedure TfmIndex.pnlfmBarraTituloFormMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
{$IFNDEF MSWINDOWS}
var
  qw: QWindowH;
{$ENDIF}
begin
  if (fmIndex.EstaMaximizado) then Exit;
  if (Button = mbLeft) then
  begin
    {$IFDEF MSWINDOWS}
    ReleaseCapture;
    WindowState := wsMaximized; { era Perform(WM_SYSCOMMAND,$F012,0) }
    {$ELSE}
    { Qt6: arrasto nativo da janela frameless (equivale ao SC_MOVE/HTCAPTION) }
    qw := QWidget_windowHandle(TQtWidget(Self.Handle).Widget);
    if qw <> nil then
      QWindow_startSystemMove(qw);
    {$ENDIF}
  end;
end;

procedure TfmIndex.pnlfmSubTituloRibClick(Sender: TObject);
begin
  if PageControl1.Visible = true then
  begin
    try
      PageControl1.Pages[PageControl1.ActivePageIndex].OnShow(Sender);
    except
      //
    end;
  end;
end;

procedure TfmIndex.pnlfmSubTituloRibMouseLeave(Sender: TObject);
begin
  pnlfmSubTituloRib.Color := pnlfmTituloRib.Color;
  pnlfmSubTituloRib.Font.Color := CorOu(layoutValue.Strings.Values['cor_texto_marc'], clWindowText);
end;

procedure TfmIndex.pnlfmSubTituloRibMouseMove(Sender: TObject;
  Shift: TShiftState; X, Y: Integer);
begin
  pnlfmSubTituloRib.Color := CorOu(layoutValue.Strings.Values['cor_sel'], clNavy);
  pnlfmSubTituloRib.Font.Color := CorOu(layoutValue.Strings.Values['cor_texto_sel'], clWindowText);
end;

procedure TfmIndex.carregaBiblia(tipo: string);
var
  bus,busp:string;
  i:integer;
begin
  if (tipo = 'VER') then
  begin
    DM.qrBIBLIA_VERSAO.Close;
    DM.qrBIBLIA_VERSAO.Open;
    dblBibVersao.KeyValue := loadCol.Strings.Values['BIBLIA_VERSAO'];
    AjustaLarguraVersao(dblBibVersao);
  end
  else if (tipo = 'VER2') then
  begin
    DM.qrBIBLIA_VERSAO_2.Close;
    DM.qrBIBLIA_VERSAO_2.Open;
    dblBibVersao2.KeyValue := loadCol.Strings.Values['BIBLIA_BUSCA_VERSAO'];
    AjustaLarguraVersao(dblBibVersao2);
  end
  else if (tipo = 'LIV') then
  begin
    DM.qrBIBLIA_LIVROS.Close;
    DM.qrBIBLIA_LIVROS.Open;
    completaColunasLivros;
    DM.qrBIBLIA_LIVROS.Locate('ID',loadCol.Strings.Values['BIBLIA_LIVRO'],[]);
    busBibliaLivro.ItemIndex := StrToInt(loadCol.Strings.Values['BIBLIA_LIVRO'])-1;
  end
  else if (tipo = 'CAP') then
  begin
    DM.qrBIBLIA_CAPITULOS.Close;
    DM.qrBIBLIA_CAPITULOS.ParamByName('LIVRO').Value := StrToInt('0'+loadCol.Strings.Values['BIBLIA_LIVRO']);
    DM.qrBIBLIA_CAPITULOS.ParamByName('VERSAO').Value := loadCol.Strings.Values['BIBLIA_VERSAO'];
    DM.qrBIBLIA_CAPITULOS.Open;
    completaColunasCapitulos;
    busBibliaCapitulo.Items.Clear;
    for i := 1 to DM.qrBIBLIA_LIVROS.FieldByName('CAPITULOS').AsInteger do
    begin
      busBibliaCapitulo.Items.Add(IntToStr(i));
    end;
    DM.qrBIBLIA_CAPITULOS.Locate('CAPITULO',loadCol.Strings.Values['BIBLIA_CAPITULO'],[]);
    busBibliaCapitulo.ItemIndex := StrToInt(loadCol.Strings.Values['BIBLIA_CAPITULO'])-1;
  end
  else if (tipo = 'VSC') then
  begin
    DM.qrBIBLIA_VERSICULOS.Close;
    DM.qrBIBLIA_VERSICULOS.SQL.Clear;

    if (trim(busBibliaVersiculo.Text) <> '') then
    begin
      busp := geraIntervaloNum(GetStrNumber2(trim(busBibliaVersiculo.Text)));
      bus := termo_busca_biblia('PASSAGEM', trim(busBibliaVersiculo.Text));
      DM.qrBIBLIA_VERSICULOS.SQL.Add('SELECT ID, LIVRO, CAPITULO, VERSICULO, VERSICULO || " " AS VERSICULO_TXT, PASSAGEM || "" AS PASSAGEM, PASSAGEM AS PASSAGEM_ORI FROM BIBLIA');
      DM.qrBIBLIA_VERSICULOS.SQL.Add('WHERE LIVRO = 0'+loadCol.Strings.Values['BIBLIA_LIVRO']);
      DM.qrBIBLIA_VERSICULOS.SQL.Add('AND VERSAO = '''+loadCol.Strings.Values['BIBLIA_VERSAO']+'''');
      DM.qrBIBLIA_VERSICULOS.SQL.Add('AND CAPITULO = 0'+loadCol.Strings.Values['BIBLIA_CAPITULO']);
      DM.qrBIBLIA_VERSICULOS.SQL.Add('AND (VERSICULO IN (0'+busp+')');
      DM.qrBIBLIA_VERSICULOS.SQL.Add('OR ' + bus + ')');
      DM.qrBIBLIA_VERSICULOS.SQL.Add('ORDER BY VERSICULO');
    end
    else
    begin
      DM.qrBIBLIA_VERSICULOS.SQL.Add('SELECT ID, LIVRO, CAPITULO, VERSICULO, VERSICULO || " " AS VERSICULO_TXT, PASSAGEM || "" AS PASSAGEM, PASSAGEM AS PASSAGEM_ORI FROM BIBLIA');
      DM.qrBIBLIA_VERSICULOS.SQL.Add('WHERE LIVRO = 0'+loadCol.Strings.Values['BIBLIA_LIVRO']);
      DM.qrBIBLIA_VERSICULOS.SQL.Add('AND VERSAO = '''+loadCol.Strings.Values['BIBLIA_VERSAO']+'''');
      DM.qrBIBLIA_VERSICULOS.SQL.Add('AND CAPITULO = 0'+loadCol.Strings.Values['BIBLIA_CAPITULO']);
      DM.qrBIBLIA_VERSICULOS.SQL.Add('ORDER BY VERSICULO');
    end;
    DM.qrBIBLIA_VERSICULOS.Open;
    corCampoBusca(TSQLQuery(DM.qrBIBLIA_VERSICULOS),busBibliaVersiculo,nil);

    if (not (DM.qrBIBLIA_LIVROS.Eof)) and (trim(loadCol.Strings.Values['BIBLIA_VERSICULO']) <> '') then
      DM.qrBIBLIA_VERSICULOS.Locate('VERSICULO',primeiroIntervaloNum(loadCol.Strings.Values['BIBLIA_VERSICULO']),[]);

  end
  else if (tipo = 'BUS') then
  begin
    DM.qrBIBLIA_BUSCA.Close;
    DM.qrBIBLIA_BUSCA.SQL.Clear;
    if (Trim(txtBibLocaliza.Text) <> '') then
    begin
      bus := termo_busca_biblia('BIBLIA.PASSAGEM', trim(txtBibLocaliza.Text));
      DM.qrBIBLIA_BUSCA.SQL.Add('SELECT "" AS BRANCO,');
      DM.qrBIBLIA_BUSCA.SQL.Add('BIBLIA.VERSAO,BIBLIA.LIVRO,');
      DM.qrBIBLIA_BUSCA.SQL.Add('BIBLIA.CAPITULO,BIBLIA.VERSICULO,BIBLIA.PASSAGEM || "" AS PASSAGEM,');
      DM.qrBIBLIA_BUSCA.SQL.Add('" " || LIVRO.LIVRO || " " || BIBLIA.CAPITULO || ":" || BIBLIA.VERSICULO || " (" || BIBLIA.VERSAO || ")" AS DESC_PASSAGEM,');
      DM.qrBIBLIA_BUSCA.SQL.Add('LIVRO.LIVRO || " " || BIBLIA.CAPITULO || ":" || BIBLIA.VERSICULO || " (" || BIBLIA.VERSAO || ")" AS DESC_PASSAGEM2');
      DM.qrBIBLIA_BUSCA.SQL.Add('FROM BIBLIA,LIVRO');
      DM.qrBIBLIA_BUSCA.SQL.Add('WHERE BIBLIA.LIVRO = LIVRO.ID');
      DM.qrBIBLIA_BUSCA.SQL.Add('AND BIBLIA.VERSAO = '''+loadCol.Strings.Values['BIBLIA_BUSCA_VERSAO']+'''');
      DM.qrBIBLIA_BUSCA.SQL.Add('AND ' + bus);
      DM.qrBIBLIA_BUSCA.SQL.Add('AND BIBLIA.LIVRO IN (0');
      for i := 0 to ckLivros.Items.Count-1 do
      begin
        if (ckLivros.Checked[i]) then
        begin
          DM.qrBIBLIA_BUSCA.SQL.Add(','+IntToStr(i+1));
        end;
      end;
      DM.qrBIBLIA_BUSCA.SQL.Add(')');
      DM.qrBIBLIA_BUSCA.SQL.Add('ORDER BY BIBLIA.LIVRO,BIBLIA.CAPITULO,BIBLIA.VERSICULO');

      DM.qrBIBLIA_BUSCA.Open;
      { a grade nao recebe o aviso de dados deste TSQLQuery: repinta explicitamente }
      DBCtrlGridBibliaBusca.ScrollBy(0);
      DBCtrlGridBibliaBusca.Invalidate;
    end;
  end;
end;

procedure TfmIndex.carregaComboFormatoTempo(combo: TComboBox;
  formato: string);
begin
  combo.ItemIndex := combo.Items.IndexOf(formato);
  if combo.ItemIndex < 0 then
  begin
    combo.Items.Add(formato);
    combo.ItemIndex := combo.Items.IndexOf(formato);
  end;
end;

procedure TfmIndex.carregaConfiguracoes(pagina: string);
begin
  carrega_opc := True;
  if (pagina = 'BIBLIA') then
  begin
    monitor_bt_label(btExp_Biblia);
    cbBibliaHistorico.Checked := (lerParam('Biblia', 'Historico', '1') = '1');
    defineFonteCombo(fcBibliaFonte, lerParam('Biblia', 'Fonte', fonte));
    seBibliaTamanho.Text := lerParam('Biblia', 'Tamanho', '7');
    seBibliaTamanho2.Text := lerParam('Biblia', 'Tamanho Passagem', '7');
    csBibliaCor.ColorValue := StringToColor(lerParam('Biblia', 'Cor', 'clWhite'));
    csBibliaCor2.ColorValue := StringToColor(lerParam('Biblia', 'Cor Passagem', '$000066FF'));
    csBibliaCorFundo.ColorValue := StringToColor(lerParam('Biblia', 'Cor Fundo', 'clBlack'));

    //cbBibliaAlinhamento.ItemIndex := strtoint(lerParam('Relogio', 'Alinhamento', '1'));

    lmdBibliaTxt.Font.Name := fcBibliaFonte.Text;
    lmdBibliaTxt.Font.Height := Trunc((pnlBiblia.Height/100)*seBibliaTamanho.Value);
    lmdBibliaTxt.Font.Color := csBibliaCor.ColorValue;

    lmdBibliaInfo.Font.Name := fcBibliaFonte.Text;
    lmdBibliaInfo.Font.Height := Trunc((pnlBiblia.Height/100)*seBibliaTamanho2.Value);
    lmdBibliaInfo.Font.Color := csBibliaCor2.ColorValue;

    pnlBiblia.Color := csBibliaCorFundo.ColorValue;
    pnlBiblia.DoubleBuffered := True;
    if (loadCol.Strings.Values['BIBLIA_IMG'] <> lerParam('Biblia', 'Imagem Fundo', '')) then
    begin
      tsBibliaImagem.Text := lerParam('Biblia', 'Imagem Fundo', '');
      tsBibliaImagemInfo.Text := lerParam('Biblia', 'Imagem Fundo - UrlInfo', '');

      loadCol.Strings.Values['BIBLIA_IMG'] := tsBibliaImagem.Text;
      if (Trim(tsBibliaImagem.Text) <> '') and (FileExists(tsBibliaImagem.Text)) then
        imgBiblia.Picture.LoadFromFile(tsBibliaImagem.Text)
      else
        imgBiblia.Picture := nil;
      imgBiblia.Refresh;
      imgBiblia.Repaint;
      pnlBiblia.Refresh;
      pnlBiblia.Invalidate;
      pnlBiblia.Repaint;

      cbBibliaPosicaoFundo.ItemIndex := StrToInt(lerParam('Biblia', 'Posicao Fundo', '5'))-1;
      ajustaImagem(imgBiblia,pnlBiblia,cbBibliaPosicaoFundo.ItemIndex+1);
    end;
    ajustaTexto(pagina);
  end
  else if (pagina = 'BIBLIA_BUSCA') then
  begin
    monitor_bt_label(btExp_BibliaBusca);
    defineFonteCombo(fcBibliabFonte, lerParam('Busca Biblica', 'Fonte', fonte));
    seBibliabTamanho.Text := lerParam('Busca Biblica', 'Tamanho', '7');
    seBibliabTamanho2.Text := lerParam('Busca Biblica', 'Tamanho Passagem', '7');
    csBibliabCor.ColorValue := StringToColor(lerParam('Busca Biblica', 'Cor', 'clWhite'));
    csBibliabCor2.ColorValue := StringToColor(lerParam('Busca Biblica', 'Cor Passagem', '$000066FF'));
    csBibliabCorFundo.ColorValue := StringToColor(lerParam('Busca Biblica', 'Cor Fundo', 'clBlack'));

    //cbBibliabAlinhamento.ItemIndex := strtoint(lerParam('Relogio', 'Alinhamento', '1'));

		lmdBibliaBuscaTxt.Font.Name := fcBibliabFonte.Text;
    lmdBibliaBuscaTxt.Font.Height := Trunc((pnlBibliaBusca.Height/100)*seBibliabTamanho.Value);
    lmdBibliaBuscaTxt.Font.Color := csBibliabCor.ColorValue;

    lmdBibliaBuscaInfo.Font.Name := fcBibliabFonte.Text;
    lmdBibliaBuscaInfo.Font.Height := Trunc((pnlBibliaBusca.Height/100)*seBibliabTamanho2.Value);
    lmdBibliaBuscaInfo.Font.Color := csBibliabCor2.ColorValue;

    pnlBibliaBusca.Color := csBibliabCorFundo.ColorValue;
    pnlBibliaBusca.DoubleBuffered := True;
    if (loadCol.Strings.Values['BIBLIA_BUSCA_IMG'] <> lerParam('Busca Biblica', 'Imagem Fundo', '')) then
    begin
      tsBibliabImagem.Text := lerParam('Busca Biblica', 'Imagem Fundo', '');
      tsBibliabImagemInfo.Text := lerParam('Busca Biblica', 'Imagem Fundo - UrlInfo', '');

      loadCol.Strings.Values['BIBLIA_BUSCA_IMG'] := tsBibliabImagem.Text;
      if (Trim(tsBibliabImagem.Text) <> '') and (FileExists(tsBibliabImagem.Text)) then
        imgBibliaBusca.Picture.LoadFromFile(tsBibliabImagem.Text)
      else
        imgBibliaBusca.Picture := nil;
      imgBibliaBusca.Refresh;
      imgBibliaBusca.Repaint;
      pnlBibliaBusca.Refresh;
      pnlBibliaBusca.Invalidate;
      pnlBibliaBusca.Repaint;

      cbBibliabPosicaoFundo.ItemIndex := StrToInt(lerParam('Busca Biblica', 'Posicao Fundo', '5'))-1;
      ajustaImagem(imgBibliaBusca,pnlBibliaBusca,cbBibliabPosicaoFundo.ItemIndex+1);
    end;
    ajustaTexto(pagina);
  end
  else if (pagina = 'ES') then
  begin
    monitor_bt_label(btExp_EscolaSabatina);
    defineFonteCombo(fcEscsbFonte, lerParam('Escola Sabatina', 'Fonte', fonte));
    seEscsbTamanho.Value := StrToFloat(lerParam('Escola Sabatina', 'Tamanho', '30'));
    csEscsbCor.ColorValue := StringToColor(lerParam('Escola Sabatina', 'Cor', 'clBlack'));
    seEscsbTamanho2.Value := StrToFloat(lerParam('Escola Sabatina', 'Tamanho 2', '20'));
    csEscsbCor2.ColorValue := StringToColor(lerParam('Escola Sabatina', 'Cor 2', 'clBlue'));
    csEscsbCor3.ColorValue := StringToColor(lerParam('Escola Sabatina', 'Cor 3', 'clRed'));
    csEscsbCorFundo.ColorValue := StringToColor(lerParam('Escola Sabatina', 'Cor Fundo', 'clWhite'));

    lmdEscSb.Top := 0;
    lmdEscSb.Left := 0;
    lmdEscSb.Width := pnlEscSB.Width;
    lmdEscSb.Height := round(pnlEscSB.Height / 2);
    lmdEscSbR.Top := round(pnlEscSB.Height / 2);
    lmdEscSbR.Left := 0;
    lmdEscSbR.Width := pnlEscSB.Width;
    lmdEscSbR.Height := round(pnlEscSB.Height / 2);


    lmdEscSb.Font.Name := fcEscsbFonte.Text;
    lmdEscSb.Font.Height := Trunc((pnlEscSB.Height/100)*seEscsbTamanho.Value);
    lmdEscSb.Font.Color := csEscsbCor.ColorValue;

    lmdEscSbR.Font.Name := fcEscsbFonte.Text;
    lmdEscSbR.Font.Height := Trunc((pnlEscSB.Height/100)*seEscsbTamanho2.Value);
    lmdEscSbR.Font.Color := csEscsbCor2.ColorValue;

    pnlEscSB.Color := csEscsbCorFundo.ColorValue;

    carregaComboFormatoTempo(cbFormatoHoraES,lerParam('Escola Sabatina', 'FormatoHora', 'hh:mm:ss'));
    carregaComboFormatoTempo(cbFormatoTempoES,lerParam('Escola Sabatina', 'FormatoTempo', 'hh:mm:ss'));

    //selMusica();
    opcCronoCTempo.ItemIndex := StrToInt(lerParam('Escola Sabatina', 'TempoFim', '0'));
    meESHora.text := lerParam('Escola Sabatina', 'Hora', '10:00');
    meESDuracao.Value := StrToInt(lerParam('Escola Sabatina', 'Duracao', '40'));
    opcCronoCTempoClick(nil);

    cgEscSBAudio.Checked[0] := (lerParam('Escola Sabatina', 'Abertura', '1') = '1');
    cgEscSBAudio.Checked[1] := (lerParam('Escola Sabatina', '5 min.', '1') = '1');
    cgEscSBAudio.Checked[2] := (lerParam('Escola Sabatina', '1 min.', '1') = '1');

    cbEscSBRelogioFunc.Checked := (lerParam('Escola Sabatina', 'RelogioSempreAtivo', '1') = '1');
    cbEscSBZerarTempo.Checked := (lerParam('Escola Sabatina', 'DesligarZerarTempo', '1') = '1');

    pnlEscSB.DoubleBuffered := True;
    if (loadCol.Strings.Values['ES_IMG'] <> lerParam('Escola Sabatina', 'Imagem Fundo', '')) then
    begin
      tsEscSBImagem.Text := lerParam('Escola Sabatina', 'Imagem Fundo', '');
      tsEscSBImagemInfo.Text := lerParam('Escola Sabatina', 'Imagem Fundo - UrlInfo', '');

      loadCol.Strings.Values['ES_IMG'] := tsEscSBImagem.Text;
      if (Trim(tsEscSBImagem.Text) <> '') and (FileExists(tsEscSBImagem.Text)) then
        imgEscSB.Picture.LoadFromFile(tsEscSBImagem.Text)
      else
        imgEscSB.Picture := nil;
      imgEscSB.Refresh;
      imgEscSB.Repaint;
      pnlEscSB.Refresh;
      pnlEscSB.Invalidate;
      pnlEscSB.Repaint;

      cbEscSBPosicaoFundo.ItemIndex := StrToInt(lerParam('Escola Sabatina', 'Posicao Fundo', '5'))-1;
      ajustaImagem(imgEscSB,pnlEscSB,cbEscSBPosicaoFundo.ItemIndex+1);
    end;
  end
  else if (pagina = 'SORTEIO') then
  begin
    monitor_bt_label(btExp_Sorteio);
    seSorteioTempo.Value := StrToFloat(lerParam('Sorteio', 'TempoAnimacao','1.0'));

    defineFonteCombo(fcSorteioFonte, lerParam('Sorteio', 'Fonte', fonte));
    seSorteioTamanho.Value := StrToFloat(lerParam('Sorteio', 'Tamanho', '35'));
    csSorteioCor.ColorValue := StringToColor(lerParam('Sorteio', 'Cor', 'clBlack'));
    csSorteioCorFundo.ColorValue := StringToColor(lerParam('Sorteio', 'Cor Fundo', 'clWhite'));

    cbSorteioAlinhamento.ItemIndex := strtoint(lerParam('Sorteio', 'Alinhamento', '1'));
    if cbSorteioAlinhamento.ItemIndex = 0 then
    begin
      lmdSorteio.Align := alTop;
      lmdSorteio.Height := Trunc(pnlSorteio.Height/2);
    end
    else
    if cbSorteioAlinhamento.ItemIndex = 1 then
    begin
      lmdSorteio.Align := alClient;
      lmdSorteio.Height := Trunc(pnlSorteio.Height);
    end
    else
    if cbSorteioAlinhamento.ItemIndex = 2 then
    begin
      lmdSorteio.Align := alBottom;
      lmdSorteio.Height := Trunc(pnlSorteio.Height/2);
    end;


    lmdSorteio.Font.Name := fcSorteioFonte.Text;
    lmdSorteio.Font.Height := Trunc((pnlSorteio.Height/100)*seSorteioTamanho.Value);
    lmdSorteio.Font.Color := csSorteioCor.ColorValue;
    pnlSorteio.Color := csSorteioCorFundo.ColorValue;

    ckSorteioExp.Checked[0] := (lerParam('Sorteio', 'Numeros Sorteio (Extendido)', '1') = '1');
    ckSorteioExp.Checked[1] := (lerParam('Sorteio', 'Numeros Sorteados (Extendido)', '1') = '1');

    pnlSorteio.DoubleBuffered := True;
    if (loadCol.Strings.Values['SORTEIO_IMG'] <> lerParam('Sorteio', 'Imagem Fundo', '')) then
    begin
      tsSorteioImagem.Text := lerParam('Sorteio', 'Imagem Fundo', '');
      tsSorteioImagemInfo.Text := lerParam('Sorteio', 'Imagem Fundo - UrlInfo', '');

      loadCol.Strings.Values['SORTEIO_IMG'] := tsSorteioImagem.Text;
      if (Trim(tsSorteioImagem.Text) <> '') and (FileExists(tsSorteioImagem.Text)) then
        imgSorteio.Picture.LoadFromFile(tsSorteioImagem.Text)
      else
        imgSorteio.Picture := nil;
      imgSorteio.Refresh;
      imgSorteio.Repaint;
      pnlSorteio.Refresh;
      pnlSorteio.Invalidate;
      pnlSorteio.Repaint;

      cbSorteioPosicaoFundo.ItemIndex := StrToInt(lerParam('Sorteio', 'Posicao Fundo', '5'))-1;
      ajustaImagem(imgSorteio,pnlSorteio,cbSorteioPosicaoFundo.ItemIndex+1);
    end;
    DM.tmrSorteio.Enabled := true;
  end
  else if (pagina = 'CRONO') then
  begin
    monitor_bt_label(btExp_Cronometro);
    defineFonteCombo(fcCronoFonte, lerParam('Cronometro', 'Fonte', fonte));
    seCronoTamanho.Value := StrToFloat(lerParam('Cronometro', 'Tamanho', '22'));

    cbCronometroAlinhamento.ItemIndex := strtoint(lerParam('Cronometro', 'Alinhamento', '1'));
    if cbCronometroAlinhamento.ItemIndex = 0 then
    begin
      lmdCrono.Align := alTop;
      lmdCrono.Height := Trunc(pnlCrono.Height/2);
    end
    else
    if cbCronometroAlinhamento.ItemIndex = 1 then
    begin
      lmdCrono.Align := alClient;
      lmdCrono.Height := Trunc(pnlCrono.Height);
    end
    else
    if cbCronometroAlinhamento.ItemIndex = 2 then
    begin
      lmdCrono.Align := alBottom;
      lmdCrono.Height := Trunc(pnlCrono.Height/2);
    end;

    csCronoCor.ColorValue := StringToColor(lerParam('Cronometro', 'Cor', 'clBlack'));
    csCronoCorFundo.ColorValue := StringToColor(lerParam('Cronometro', 'Cor Fundo', 'clWhite'));
    cbCronoEl.Checked[0] := (lerParam('Cronometro', 'Tempos Gravados (Extendido)', '1') = '1');

    carregaComboFormatoTempo(cbFormatoTempoCrono,lerParam('Cronometro', 'FormatoTempo', 'hh:mm:ss.zzz'));
    txtDecr.Text := lerParam('Cronometro', 'Tempo Decrescente', '00:01:00');

    lmdCrono.Font.Name := fcCronoFonte.Text;
    lmdCrono.Font.Height := Trunc((pnlCrono.Height/100)*seCronoTamanho.Value);
    lmdCrono.Font.Color := csCronoCor.ColorValue;
    pnlCrono.Color := csCronoCorFundo.ColorValue;

    pnlCrono.DoubleBuffered := True;
    if (loadCol.Strings.Values['CRONO_IMG'] <> lerParam('Cronometro', 'Imagem Fundo', '')) then
    begin
      tsCronoImagem.Text := lerParam('Cronometro', 'Imagem Fundo', '');
      tsCronoImagemInfo.Text := lerParam('Cronometro', 'Imagem Fundo - UrlInfo', '');

      loadCol.Strings.Values['CRONO_IMG'] := tsCronoImagem.Text;
      if (Trim(tsCronoImagem.Text) <> '') and (FileExists(tsCronoImagem.Text)) then
        imgCrono.Picture.LoadFromFile(tsCronoImagem.Text)
      else
        imgCrono.Picture := nil;
      imgCrono.Refresh;
      imgCrono.Repaint;
      pnlCrono.Refresh;
      pnlCrono.Invalidate;
      pnlCrono.Repaint;

      cbCronoPosicaoFundo.ItemIndex := StrToInt(lerParam('Cronometro', 'Posicao Fundo', '5'))-1;
      ajustaImagem(imgCrono,pnlCrono,cbCronoPosicaoFundo.ItemIndex+1);
    end;

    rbDirecao.ItemIndex := StrToInt(lerParam('Cronometro', 'Direcao', '0'));
    rbDirecaoClick(nil);
  end
  else if (pagina = 'PAINELD') then
  begin
    monitor_bt_label(btExp_PainelD);
    defineFonteCombo(fcPainelDFonte, lerParam('Painel Dinamico', 'Fonte', fonte));
    sePainelDTamanho.Value := StrToFloat(lerParam('Painel Dinamico', 'Tamanho', '15'));

    cbPainelDAlinhamento.ItemIndex := strtoint(lerParam('Painel Dinamico', 'Alinhamento', '1'));
    if cbPainelDAlinhamento.ItemIndex = 0 then
    begin
      lmdTxtPainelD.Align := alTop;
      lmdTxtPainelD.Height := Trunc(pnlTxtPainelD.Height/2);
    end
    else
    if cbPainelDAlinhamento.ItemIndex = 1 then
    begin
      lmdTxtPainelD.Align := alClient;
      lmdTxtPainelD.Height := Trunc(pnlTxtPainelD.Height);
    end
    else
    if cbPainelDAlinhamento.ItemIndex = 2 then
    begin
      lmdTxtPainelD.Align := alBottom;
      lmdTxtPainelD.Height := Trunc(pnlTxtPainelD.Height/2);
    end;


    csPainelDCor.ColorValue := StringToColor(lerParam('Painel Dinamico', 'Cor', 'clBlack'));
    csPainelDCorFundo.ColorValue := StringToColor(lerParam('Painel Dinamico', 'Cor Fundo', 'clWhite'));

    lmdTxtPainelD.Font.Name := fcPainelDFonte.Text;
    lmdTxtPainelD.Font.Height := Trunc((pnlTxtPainelD.Height/100)*sePainelDTamanho.Value);
    lmdTxtPainelD.Font.Color := csPainelDCor.ColorValue;
    pnlTxtPainelD.Color := csPainelDCorFundo.ColorValue;

    pnlTxtPainelD.DoubleBuffered := True;
    if (loadCol.Strings.Values['PAINELD_IMG'] <> lerParam('Painel Dinamico', 'Imagem Fundo', '')) then
    begin
      tsTxtPainelDImagem.Text := lerParam('Painel Dinamico', 'Imagem Fundo', '');
      tsTxtPainelDImagemInfo.Text := lerParam('Painel Dinamico', 'Imagem Fundo - UrlInfo', '');

      loadCol.Strings.Values['PAINELD_IMG'] := tsTxtPainelDImagem.Text;
      if (Trim(tsTxtPainelDImagem.Text) <> '') and (FileExists(tsTxtPainelDImagem.Text)) then
        imgTxtPainelD.Picture.LoadFromFile(tsTxtPainelDImagem.Text)
      else
        imgTxtPainelD.Picture := nil;
      imgTxtPainelD.Refresh;
      imgTxtPainelD.Repaint;
      pnlTxtPainelD.Refresh;
      pnlTxtPainelD.Invalidate;
      pnlTxtPainelD.Repaint;

      cbTxtPainelDPosicaoFundo.ItemIndex := StrToInt(lerParam('Painel Dinamico', 'Posicao Fundo', '5'))-1;
      ajustaImagem(imgTxtPainelD,pnlTxtPainelD,cbTxtPainelDPosicaoFundo.ItemIndex+1);
    end;
  end
  else if (pagina = 'TEXTOI') then
  begin
    monitor_bt_label(btExp_TextoInterativo);
  end
  else if (pagina = 'RELOGIO') then
  begin
    monitor_bt_label(btExp_Relogio);
    defineFonteCombo(fcRelogioFonte, lerParam('Relogio', 'Fonte', fonte));
    seRelogioTamanho.Value := StrToFloat(lerParam('Relogio', 'Tamanho', '30'));

    cbRelogioAlinhamento.ItemIndex := strtoint(lerParam('Relogio', 'Alinhamento', '1'));
    if cbRelogioAlinhamento.ItemIndex = 0 then
    begin
      lmdRelogio.Align := alTop;
      lmdRelogio.Height := Trunc(pnlRelogio.Height/2);
    end
    else
    if cbRelogioAlinhamento.ItemIndex = 1 then
    begin
      lmdRelogio.Align := alClient;
      lmdRelogio.Height := Trunc(pnlRelogio.Height);
    end
    else
    if cbRelogioAlinhamento.ItemIndex = 2 then
    begin
      lmdRelogio.Align := alBottom;
      lmdRelogio.Height := Trunc(pnlRelogio.Height/2);
    end;

    csRelogioCor.ColorValue := StringToColor(lerParam('Relogio', 'Cor', 'clBlack'));
    csRelogioCorFundo.ColorValue := StringToColor(lerParam('Relogio', 'Cor Fundo', 'clWhite'));

    lmdRelogio.Font.Name := fcRelogioFonte.Text;
    lmdRelogio.Font.Height := Trunc((pnlRelogio.Height/100)*seRelogioTamanho.Value);
    lmdRelogio.Font.Color := csRelogioCor.ColorValue;
    pnlRelogio.Color := csRelogioCorFundo.ColorValue;

    carregaComboFormatoTempo(cbFormatoHora,lerParam('Relogio', 'FormatoHora', 'hh:mm:ss'));

    pnlRelogio.DoubleBuffered := True;
    if (loadCol.Strings.Values['RELOGIO_IMG'] <> lerParam('Relogio', 'Imagem Fundo', '')) then
    begin
      tsRelogioImagem.Text := lerParam('Relogio', 'Imagem Fundo', '');
      tsRelogioImagemInfo.Text := lerParam('Relogio', 'Imagem Fundo - UrlInfo', '');

      loadCol.Strings.Values['RELOGIO_IMG'] := tsRelogioImagem.Text;
      if (Trim(tsRelogioImagem.Text) <> '') and (FileExists(tsRelogioImagem.Text)) then
        imgRelogio.Picture.LoadFromFile(tsRelogioImagem.Text)
      else
        imgRelogio.Picture := nil;
      imgRelogio.Refresh;
      imgRelogio.Repaint;
      pnlRelogio.Refresh;
      pnlRelogio.Invalidate;
      pnlRelogio.Repaint;

      cbRelogioPosicaoFundo.ItemIndex := StrToInt(lerParam('Relogio', 'Posicao Fundo', '5'))-1;
      ajustaImagem(imgRelogio,pnlRelogio,cbRelogioPosicaoFundo.ItemIndex+1);
    end;
  end
  else if (pagina = 'SLIDESD') then
  begin
    //
  end
  else
    application.MessageBox(PChar(string('Não localizado parâmetro ''' + pagina + ''' para a função ''carregaConfiguracoes''!')), titulo, mb_ok + mb_iconerror);

  copiaDadosTelaExtendida;
  carrega_opc := False;
end;

{ Aba Favoritos da faixa: o bsRibbon1ChangePage do Delphi carregava os
  favoritos ao abri-la pela 1a vez }
procedure TfmIndex.bsFavoritosShow(Sender: TObject);
begin
  if not FFavoritosCarregados then
    carregaFavoritos;
end;

procedure TfmIndex.carregaFavoritos();
var
  itemNome: string;
  itemImg: Integer;
  itemMenu: TMenuItem;
  i: integer;
begin
  if not DM.cdsFavoritos.Active then
  begin
    DM.cdsFavoritos.CreateDataSet;
    DM.cdsFavoritos.IndexName := '';
    DM.cdsFavoritos.IndexFieldNames := 'ORDEM';
  end;

  { Port: o DM ja cria cdsFavoritos (CriaDataSet, FieldDefs vazios + campos
    persistentes) — sem este branch o LoadFromFile nunca rodaria (Active=True
    com 0 registros). TBufDataset exige Close antes do LoadFromFile (senao
    carrega 0 linhas em silencio); xmldatapacketreader le o DATAPACKET do
    ClientDataSet original. }
  { o arquivo e lido uma vez: antes o teste era RecordCount = 0, e os
    chamadores so vinham com o dataset fechado, o que nunca acontecia (o DM o
    cria aberto); o favoritos.xml nao era lido e o 1o "Adicionar aos
    Favoritos" gravava so o item novo por cima dele }
  if not FFavoritosCarregados then
  begin
    FFavoritosCarregados := True;
    if (FileExists(dir_dados + 'favoritos.xml')) then
    begin
      DM.cdsFavoritos.Close;
      try
        DM.cdsFavoritos.LoadFromFile(dir_dados + 'favoritos.xml');
      except
        { arquivo corrompido/incompativel: segue com dataset vazio }
      end;
    end;
    if not DM.cdsFavoritos.Active then
    begin
      if DM.cdsFavoritos.FieldDefs.Count = 0 then
        DM.cdsFavoritos.CreateDataSet;
      DM.cdsFavoritos.Open;
    end;
  end;

  carrega_opc := True;
  if ogFavoritos.Items.Count > 0 then
    ogFavoritos.ItemIndex := 0;
  carrega_opc := False;

  ogFavoritos.Items.Clear;
  { Free (e nao Items.Delete): o Delete so tirava o item do menu; o dono
    continuava sendo o popup, e cada recarga (adicionar, remover, reordenar)
    deixava os itens anteriores vivos ate fechar o programa. O Free tambem
    retira do menu. }
  for i := bsPopupMenuFavoritos.Items.Count-5 downto 0 do
    bsPopupMenuFavoritos.Items[i].Free;


  i := DM.cdsFavoritos.RecordCount;
  DM.cdsFavoritos.First;
  while not DM.cdsFavoritos.Eof do
  begin
    itemNome := DM.cdsFavoritos.FieldByName('NOME').AsString;
    itemImg := DM.cdsFavoritos.FieldByName('IMAGEM').AsInteger;
    { o indice do icone (DM.ico_16x16) vai no Objects do item: a galeria do
      Delphi (TbsSkinOfficeGallery) mostrava o icone de cada favorito }
    ogFavoritos.Items.AddObject(itemNome, TObject(PtrInt(itemImg)));

    itemMenu := TMenuItem.Create(bsPopupMenuFavoritos);
    itemMenu.Caption := itemNome;
    itemMenu.ImageIndex := itemImg;
    itemMenu.OnClick := @mnAbreFavoritoClick;
    itemMenu.Tag := ogFavoritos.Items.Count-1;
    itemMenu.Checked := false;
    itemMenu.RadioItem := True;

    if (PageControl1.Visible = true) and (DM.cdsFavoritos.FieldByName('NOME_ABA').AsString = PageControl1.ActivePage.Name) then
    begin
      i := ogFavoritos.Items.Count-1;
      itemMenu.Checked := True;
    end;

    bsPopupMenuFavoritos.Items.Insert(bsPopupMenuFavoritos.Items.Count - 4, itemMenu);
    DM.cdsFavoritos.Next;
  end;

  { Port LCL: ItemIndex >= Count levanta EListError (o VCL aceitava e
    tratava como "sem selecao"): i = RecordCount quando nenhuma NOME_ABA
    casa com a aba ativa. }
  if (i >= 0) and (i < ogFavoritos.Items.Count) then
    ogFavoritos.ItemIndex := i
  else
    ogFavoritos.ItemIndex := -1;
end;

{ Libera um controle E os controles dentro dele.
  No Delphi, destruir um painel destroi tambem os filhos. No LCL os filhos so
  sao desligados do painel e continuam vivos, porque o dono deles e o form
  (CopyComponent cria com Owner = fmIndex). Os itens da liturgia sao criados
  com nome fixo (id do item + sufixo): ao voltar para um dia ja aberto na
  sessao, recriar o item dava "Duplicate name" e a lista ficava vazia ou pela
  metade ate reiniciar o programa. }
procedure LiberaComFilhos(c: TControl);
var
  w: TWinControl;
begin
  if (c is TWinControl) then
  begin
    w := TWinControl(c);
    while (w.ControlCount > 0) do
      LiberaComFilhos(w.Controls[w.ControlCount - 1]);
  end;

  c.Free;
end;

procedure TfmIndex.carregaItemLiturgia(item: string; ordem: integer);
var
  i: integer;
  tipo,subtipo: string;
  panel,pnl2: TPanel;
  image: TImage;
  checkbox: TCheckBox;
  slabel: TLabel;
  pb: Boolean;
  musica: string;
  //Guardados em variavel em vez de buscados de volta com FindComponent, que e
  //varredura linear sobre os milhares de componentes do form (oficial,
  //a4e5e52): eram ~7 varreduras por item de musica, todas atras do
  //componente que a linha anterior acabou de criar.
  imgIcone: TImage;
  lblSubtitulo: TLabel;
  imgMus: array[1..6] of TImage;
  corItem: TColor;
begin
  tipo := lerParam(item, 'tipo', '', arq_liturgia);
  subtipo := lerParam(item, 'subtipo', '', arq_liturgia);

  imgIcone := nil;
  lblSubtitulo := nil;
  corItem := StringToColor(lerParam(item, 'cor', '$004F0000', arq_liturgia));

  panel := TPanel(FindComponent(item));
  if Assigned(Panel) then
  begin
    for i := pred(panel.ControlCount) downto 0 do
    begin
      try
        if (panel.Controls[i].Visible) and (panel.Controls[i].Tag <> 9999)
          then LiberaComFilhos(panel.Controls[i]);
      except
        //
      end;
    end;
  end
  else
  begin
    panel := TPanel(CopyComponent(lit_modItem,sbLiturgia,item));
    panel.OnClick := lit_modItem.OnClick;

    pnl2 := TPanel(CopyComponent(lit_modItem_btmove,panel,item+'_btmove'));
    pnl2.OnMouseDown := lit_modItem_btmove.OnMouseDown;
    pnl2.OnMouseMove := lit_modItem_btmove.OnMouseMove;
    pnl2.OnMouseUp := lit_modItem_btmove.OnMouseUp;
    pnl2.Visible := not cbBloqItens.Checked;
    image := TImage(CopyComponent(lit_modItem_btmove_img,pnl2,item+'_btmove_img'));
    image.OnMouseDown := lit_modItem_btmove_img.OnMouseDown;
    image.OnMouseMove := lit_modItem_btmove_img.OnMouseMove;
    image.OnMouseUp := lit_modItem_btmove_img.OnMouseUp;
    image := TImage(CopyComponent(lit_modItem_btedit,panel,item+'_btedit'));
    image.OnClick := lit_modItem_btedit.OnClick;
    image.Visible := not cbBloqItens.Checked;
    //Port: lit_modItem_divider (TbsRibbonDivider, separador do bsSkin) nao
    //tem equivalente no LCL; o item fica sem o separador.
  end;

  if (tipo <> 'categoria') then
  begin
    pnl2 := TPanel(CopyComponent(lit_modItem_bticon,panel,item+'_bticon'));
    pnl2.OnClick := lit_modItem_bticon.OnClick;
    pnl2.Color := corItem;
    imgIcone := TImage(CopyComponent(lit_modItem_bticon_img,pnl2,item+'_bticon_img'));
    imgIcone.OnClick := lit_modItem_bticon_img.OnClick;
    pnl2 := TPanel(CopyComponent(lit_modItem_texto,panel,item+'_texto'));
    pnl2.OnClick := lit_modItem_texto.OnClick;
    lblSubtitulo := TLabel(CopyComponent(lit_modItem_subtitulo,pnl2,item+'_subtitulo'));
    slabel := lblSubtitulo;
    slabel.OnClick := lit_modItem_subtitulo.OnClick;
    if (tipo = 'itensagendados')
      then slabel.Caption := textoDoItemAgendado(item)
      else slabel.Caption := lerParam(item, 'subitem', '', arq_liturgia);
    { Fundo do rotulo e claro: o texto precisa ser escuro, senao o tema
      escuro do Qt deixa o clWindowText (claro) sem contraste. }
    slabel.Font.Color := clBlack;
    slabel := TLabel(CopyComponent(lit_modItem_titulo,pnl2,item+'_titulo'));
    slabel.OnClick := lit_modItem_titulo.OnClick;
    slabel.Caption := lerParam(item, 'item', '', arq_liturgia);
    slabel.Font.Color := clBlack;
    slabel.Align := alTop;
    checkbox := TCheckBox(CopyComponent(lit_modItem_checkb,panel,item+'_checkb'));

    //A ORDEM IMPORTA (oficial, a4e5e52): Checked vem ANTES do OnClick. No LCL
    //atribuir Checked := True dispara o OnClick, e com o handler ja ligado a
    //MONTAGEM da lista chamava o lit_modItem_checkbClick, que GRAVA O ARQUIVO
    //DA LITURGIA -- uma vez por item marcado hoje, a cada troca de dia. Com o
    //evento ainda nil nada e gravado, e a pintura que o handler fazia e feita
    //logo abaixo -- SO no item marcado: no LCL o Checked := False de um check
    //ja desmarcado nao dispara nada, entao o item nao marcado nunca foi
    //pintado na montagem e fica com a cor do modelo. No Delphi o skin
    //disparava sempre e ele ficava branco; aqui o visual continua o do port.
    checkbox.Checked := (lerParam(item, 'checked', '', arq_liturgia) = FormatDateTime('dd/mm/yyyy',Now()));
    checkbox.OnClick := lit_modItem_checkb.OnClick;
    if checkbox.Checked then
      pintaMarcacaoItemLiturgia(panel, slabel, lblSubtitulo, True);
    //AlignWithMargins/Margins do Delphi = BorderSpacing do LCL: item comum
    //sem recuo; a categoria (abaixo) tem 20 px acima
    panel.BorderSpacing.Top := 0;
    panel.Height := 56;
  end
  else
  begin
    pnl2 := TPanel(CopyComponent(lit_modItem_bticon,panel,item+'_bticon'));
    pnl2.OnClick := @PanelColorClick;
    pnl2.Color := corItem;
    pnl2.Align := alClient;
//    panel.Color := StringToColor(lerParam(item, 'cor', '$004F0000', arq_liturgia));
    panel.Height := 36;
    panel.BorderSpacing.Top := 20; { Margins.Top := 20 do Delphi }
    //panel3 := TPanel(CopyComponent(lit_modItem_texto,pnl2,item+'_texto'));
    //panel3.OnClick := lit_modItem_texto.OnClick;
    slabel := TLabel(CopyComponent(lit_modItem_titulo,pnl2,item+'_titulo'));
    slabel.Align := alClient;
    slabel.Font.Color := clWhite;
//    slabel.OnClick := lit_modItem_titulo.OnClick;
    slabel.Caption := lerParam(item, 'item', '', arq_liturgia);
    slabel.Font.Color := clWhite;
    slabel.Align := alClient;
    slabel.Alignment := taCenter;
    slabel.Layout := tlCenter;
  end;

  if (pnlModDes.Visible)
    then slabel.Caption := slabel.Caption + ' | ' + item + ' ['+inttostr(ordem)+']';

  if (tipo = 'musica') and Assigned(imgIcone) then
  begin
    if (subtipo = 'hasd')
      then imgIcone.ImageIndex := 47
    else if (subtipo = 'ja')
      then imgIcone.ImageIndex := 46
    else if (subtipo = 'div')
      then imgIcone.ImageIndex := 45
    else imgIcone.ImageIndex := 60;

    //Uma leitura so, guardada aqui (eram duas na mesma decisao).
    musica := lerParam(item, 'musica', '0', arq_liturgia);

    if musica = '-1'
      then pb := true
    else
    begin
      DM.qrMUSICA.Close;
      DM.qrMUSICA.ParamByName('ID').Value := StrToInt('0'+musica);
      DM.qrMUSICA.Open;
      if DM.qrMUSICA.RecordCount <= 0
        then pb := true
      else if (DM.qrMUSICA.FieldByName('URL_INSTRUMENTAL').AsString <> '')
        then pb := True
        else pb := False;
    end;

    for i := 1 to 6 do
      imgMus[i] := nil;

    imgMus[1] := TImage(CopyComponent(lit_modItem_icomus1,panel,item+'_icomus1'));
    imgMus[1].OnClick := lit_modItem_icomus1.OnClick;
    if pb then
    begin
      imgMus[2] := TImage(CopyComponent(lit_modItem_icomus2,panel,item+'_icomus2'));
      imgMus[2].OnClick := lit_modItem_icomus2.OnClick;
    end;
    imgMus[3] := TImage(CopyComponent(lit_modItem_icomus3,panel,item+'_icomus3'));
    imgMus[3].OnClick := lit_modItem_icomus3.OnClick;
    imgMus[4] := TImage(CopyComponent(lit_modItem_icomus4,panel,item+'_icomus4'));
    imgMus[4].OnClick := lit_modItem_icomus4.OnClick;
    if pb then
    begin
      imgMus[5] := TImage(CopyComponent(lit_modItem_icomus5,panel,item+'_icomus5'));
      imgMus[5].OnClick := lit_modItem_icomus5.OnClick;
    end;
    imgMus[6] := TImage(CopyComponent(lit_modItem_icomus6,panel,item+'_icomus6'));
    imgMus[6].OnClick := lit_modItem_icomus6.OnClick;

    //DE 6 PARA 1, como era: os seis sao alRight, e a ordem das atribuicoes
    //de Left e que decide a ordem na tela.
    for i := 6 downto 1 do
      if Assigned(imgMus[i]) then
        imgMus[i].Left := 0;
  end
  else if (tipo = 'site') and Assigned(imgIcone) then
  begin
    subtipo := lerParam(item, 'subitem', '', arq_liturgia);
    if  (Pos('.youtube.',subtipo) > 0)
     or (Pos('/youtube.',subtipo) > 0)
     or (Pos('.youtu.be.',subtipo) > 0)
     or (Pos('/youtu.be.',subtipo) > 0)
      then imgIcone.ImageIndex := 38
      else imgIcone.ImageIndex := 49;
  end
  else
  if (tipo = 'arquivo') and Assigned(imgIcone) then
  begin
    if (subtipo = 'dir')
      then imgIcone.ImageIndex := 32
    else if (subtipo = 'arq')
      then imgIcone.ImageIndex := 4;
  end
  else
  if (tipo = 'anotacao') and Assigned(imgIcone)
    then imgIcone.ImageIndex := 63
  else
  if (tipo = 'itensagendados') and Assigned(imgIcone)
    then imgIcone.ImageIndex := 83;

  //Port: passo FIXO (altura do item, 56, mais 20). Era (Height + 20), e a
  //categoria tem 36 de altura, entao a conta nao crescia com a ordem: a
  //categoria na posicao 21 ficava com Top menor que o item na 20. Alinhando
  //um painel por vez isso nao aparecia; com o alinhamento da lista adiado
  //para o fim da montagem (DisableAutoSizing no carregaLiturgia), o LCL
  //ordena os alTop pelo Top e a categoria subia de lugar.
  if (ordem > 0) then
    panel.Top := (56 + 20) * (ordem + 3);

  panel.Visible := True;
end;

procedure TfmIndex.carregaLiturgia(semana: Integer);
var
  itens: TStringList;
  i: integer;
begin
  garanteUtf8Liturgia;

  //Sob demanda, so quando a Avulsa e aberta: extrair na abertura do
  //programa pagaria o custo toda vez, inclusive para quem nao vai usar.
  if (semana = DIA_AVULSA) then
    garanteArquivosAvulsa;

  itens := TStringList.Create;
  try
    itens.Delimiter := ';';
    itens.DelimitedText := lerParam('Geral', IntToStr(semana), '', arq_liturgia);

    lbLiturgia.Items.Clear;
    //Copia, entao da para liberar a lista: antes vazava uma TStringList por
    //montagem (oficial, a4e5e52).
    lbLiturgia.Items := itens;
  finally
    itens.Free;
  end;

  //O XML dos itens agendados e lido UMA vez por montagem. Zerado antes e
  //depois: chamada solta do textoDoItemAgendado continua relendo, porque o
  //XML pode ter mudado pela aba de itens agendados.
  agendadosLidosNestaCarga := False;

  //Port: no lugar do DisableAlign + WM_SETREDRAW do Delphi, o
  //DisableAutoSizing do LCL. Destruir e criar os paineis dispara o
  //realinhamento da lista a cada painel; com a trava ele acontece UMA vez, no
  //EnableAutoSizing. A pintura nao precisa de trava no Qt: a montagem nao
  //atende a fila de eventos, e a lista e pintada inteira depois.
  sbLiturgia.DisableAutoSizing;
  try
    //Os paineis dos itens (visiveis) mais os que o apagaItemLiturgia
    //escondeu, que antes sobreviviam ate o fim da sessao. Pelo nome, e nao
    //"todo filho que nao e o modelo": nao leva junto controle interno do
    //scrollbox.
    for i := pred(sbLiturgia.ControlCount) downto 0 do
    begin
      if sbLiturgia.Controls[i].Visible or
         (FPaineisApagados.IndexOf(sbLiturgia.Controls[i].Name) >= 0)
        then LiberaComFilhos(sbLiturgia.Controls[i]);
    end;

    FPaineisApagados.Clear;

    if (lbLiturgia.Items.Count > 0) and
      (trim(lbLiturgia.Items[lbLiturgia.Items.Count-1]) = '')
      then lbLiturgia.Items.Delete(lbLiturgia.Items.Count-1);

    for i := 0 to lbLiturgia.Items.Count-1 do
      carregaItemLiturgia(lbLiturgia.Items[i],i+1);
  finally
    agendadosLidosNestaCarga := False;
    sbLiturgia.EnableAutoSizing;
  end;
end;

//O subtitulo de um item agendado: o arquivo que a data do dia resolve.
//O XML era carregado uma vez POR ITEM agendado; numa montagem da lista agora
//e uma vez so (agendadosLidosNestaCarga).
function TfmIndex.textoDoItemAgendado(const item: string): string;
begin
  if not DM.cdsItensAgendados.Active then
  begin
    DM.cdsItensAgendados.CreateDataSet;
    DM.cdsItensAgendados.IndexName := '';
    DM.cdsItensAgendados.IndexFieldNames := 'DATA';
  end;

  if not agendadosLidosNestaCarga then
  begin
    if (FileExists(dir_dados + 'itensAgendados.xml')) then
      CarregaXML(DM.cdsItensAgendados, dir_dados + 'itensAgendados.xml');
    agendadosLidosNestaCarga := True;
  end;

  DM.cdsItensAgendados.Open;

  DM.cdsItensAgendados.Filtered := false;
  if (DM.cdsItensAgendados.Locate('CATEGORIA;DATA', VarArrayOf([lerParam(item, 'id', '', arq_liturgia),dataDoDiaLiturgia(loadCol.Strings.Values['LITURGIA:SEMANA'])]), []))
    then Result := 'Arquivo '+DM.cdsItensAgendados.FieldByName('ARQUIVO').AsString
    else Result := 'Não há arquivo agendado para esta data!';
end;

//Pinta a linha do item conforme o check, SEM GRAVAR NADA (oficial, a4e5e52).
//Estava dentro do lit_modItem_checkbClick, junto da gravacao; separado, a
//montagem da lista tem o visual sem a escrita. Os rotulos vem por parametro:
//quem chama ja os tem, e procurar por nome e varredura linear.
procedure TfmIndex.pintaMarcacaoItemLiturgia(panel: TPanel;
  titulo, subtitulo: TLabel; marcado: Boolean);
begin
  if not Assigned(panel) then
    Exit;

  if marcado then
  begin
    if Assigned(titulo) then titulo.Font.Style := [fsBold,fsStrikeOut];
    if Assigned(subtitulo) then subtitulo.Font.Style := [fsStrikeOut];
    panel.Color := $00CED5FF;
  end
  else
  begin
    if Assigned(titulo) then titulo.Font.Style := [fsBold];
    if Assigned(subtitulo) then subtitulo.Font.Style := [];
    panel.Color := clWhite;
  end;
end;

procedure TfmIndex.btRestaurarCapaProgramaClick(Sender: TObject);
begin
  if (not PerguntaSimNao('Deseja restaurar a imagem de fundo?', titulo)) then
    Exit;

  pnlImagemCapa.Color := pnlImagemCapaModel.Color;
  corCapaPrograma.ColorValue := pnlImagemCapa.Color;
  apagaParam('Config', 'Cor Fundo');

  cbAlinhamentoCapaPrograma.ItemIndex := 0;
  imgImagemCapa.Stretch := (cbAlinhamentoCapaPrograma.ItemIndex = 1);
  apagaParam('Config', 'Alinhamento Imagem Fundo');

  imgImagemCapa.Picture := imgImagemCapaModel.Picture;
  imgCapaPrograma.Text := '';
  txtImgCapaProgramaInfo.Text := '';
  apagaParam('Config', 'Imagem Fundo');
  apagaParam('Config', 'Imagem Fundo Info');
end;

{ Relanca o programa (banco novo baixado). No Linux o shim de ShellExecute
  vira OpenURL/xdg-open, que nao executa binario: o programa fechava e nao
  voltava. Aqui o executavel e iniciado direto; dentro de um AppImage o
  caminho certo e $APPIMAGE (ExeName aponta para o mount temporario, que
  some quando esta copia termina). }
procedure TfmIndex.ReabrePrograma(repassaParametros: Boolean);
var
  i: Integer;
{$IFDEF MSWINDOWS}
  params: string;
{$ELSE}
  p: TProcess;
  exe: string;
{$ENDIF}
begin
  {$IFDEF MSWINDOWS}
  params := '';
  if repassaParametros then
    for i := 1 to ParamCount do
      params := params + ' "' + ParamStr(i) + '"';
  ShellExecute(handle, 'open', PChar(Application.ExeName), PChar(params), nil, SW_SHOWNORMAL);
  {$ELSE}
  exe := GetEnvironmentVariable('APPIMAGE');
  if exe = '' then
    exe := Application.ExeName;
  p := TProcess.Create(nil);
  try
    p.Executable := exe;
    p.CurrentDirectory := ExtractFilePath(exe);
    p.Options := [];
    if repassaParametros then
      for i := 1 to ParamCount do
        p.Parameters.Add(ParamStr(i));
    try
      p.Execute;
    except
      on E: Exception do
        gravaLog('Falha ao reabrir o programa: ' + E.Message);
    end;
  finally
    p.Free; { Free nao encerra o processo filho }
  end;
  {$ENDIF}
end;

{ O banco tem a coluna ARQUIVOS_SISTEMA.URL_DOWNLOAD? (port do Delphi, que
  usava ADO.GetFieldNames; aqui uma consulta que falha sem a coluna). }
function TfmIndex.bancoTemColunaDownload: Boolean;
var
  q: TSQLQuery;
begin
  Result := False;
  q := TSQLQuery.Create(nil);
  try
    try
      q.DataBase := DM.ADO;
      q.SQL.Text := 'SELECT URL_DOWNLOAD FROM ARQUIVOS_SISTEMA LIMIT 0';
      q.Open;
      Result := True;
      q.Close;
    except
      Result := False;
    end;
  finally
    q.Free;
  end;
end;

{ Port Linux: consulta a ultima release publicada no GitHub (ver
  uVersaoPublicada). Chamada com a janela de progresso aberta, como o
  carregaParams: a rede roda na thread auxiliar do uHttpClient e a interface
  continua pintando. Nunca levanta excecao; em falha deixa fRelErro. No
  Windows nao faz nada (a versao vem do parametro do servidor). }
procedure TfmIndex.ConsultaVersaoLinux;
{$IFNDEF MSWINDOWS}
var
  info: TVersaoPublicada;
{$ENDIF}
begin
  fRelVersao := '';
  fRelUrl := '';
  fRelErro := '';
{$IFNDEF MSWINDOWS}
  if ConsultaUltimaRelease(8000, info, fRelErro) then
  begin
    fRelVersao := info.Versao;
    fRelUrl := info.Url;
  end;
{$ENDIF}
end;

function TfmIndex.verVersao(checaAtualizacoes: Boolean):Boolean;
var
  versao_atu: TStringList;
  versao_new: TStringList;
  param_versao: String;
  versaoPublicada: String;
  lista: TStringList;
  Flags: Cardinal;
  faltaColuna: Boolean;
  pergunta: string;
  achouApp: Boolean;
begin
  achouApp := False;
  DM.qrVERSAO.Close;
  DM.qrVERSAO.Open;

  { Port: as duas listas eram criadas e nunca liberadas (10 blocos a cada
    "Procurar Atualizacoes", tambem no arranque, no heaptrc). O finally cobre
    todos os Exit abaixo. }
  versao_new := nil;
  versao_atu := TStringList.Create;
  try
  versao_atu.Delimiter := '.';
  versao_atu.DelimitedText := VersaoExe;

  lblVersao.Caption := versao_atu[0] + '.' + versao_atu[1] + '.' + DM.qrVERSAO.fieldbyname('VERSAO_BD').AsString;
  spVersao.Caption := 'versão '+lblVersao.Caption+' ';

  if (DM.qrVERSAO.fieldbyname('VERSAO_BD').AsInteger < VERSAO_MIN_BD) then
  begin
    Result := false;

    if not PerguntaSimNao(fIniciando.Translate('Esta versão do sistema exige o banco de dados mais recente! Deseja se conectar para fazer o download do banco de dados?'), TITULO) then
    begin
      application.terminate;
      DM.tmrSair.enabled := true;
      Exit;
    end
    else
    begin
      if not (InternetGetConnectedState(@Flags, 0)) then
      begin
        application.messagebox(PChar(fIniciando.Translate('Não foi possível conectar à internet! Verifique sua conexão e tente novamente.')), TITULO, MB_OK + mb_iconerror);
        DM.tmrSair.enabled := true;
        application.terminate;
        Exit;
      end;

      lista := TStringList.Create;
      lista.Add('config\database.db');

      fIniciando.AppCreateForm(TfAtualiza, fAtualiza);
      fAtualiza.arquivos := lista;
      fAtualiza.ShowModal;

      if not FileExists(dir_config + 'database.db') then
      begin
        application.messagebox(PChar(fIniciando.Translate('Não foi possível baixar o Banco de Dados da internet. Favor, instale seu programa novamente!')), TITULO, MB_ok + mb_iconerror);
        DM.tmrSair.enabled := true;
        application.terminate;
        Exit;
      end;
    end;

    //Solta o mutex antes de relançar, senão a nova cópia se recusa a abrir
    LiberaInstanciaUnica;

    ReabrePrograma;
    DM.tmrSair.enabled := true;
    Application.Terminate;
    Exit;
  end;

  { Nova versao do PROGRAMA: so quando checaAtualizacoes (menu "Atualizar
    Coletanea"; no arranque depende de VerificaNovaVersaoNoInicio). Pular
    esta parte NAO pode pular a checagem do banco logo abaixo: antes o Exit
    aqui fazia o arranque nunca oferecer banco novo. }
  param_versao := LowerCase(fIniciando.LANG)+'_version';
  { Windows: versao do parametro do servidor (upstream). Linux: release do
    GitHub consultado em ConsultaVersaoLinux (vazia se a consulta falhou). }
  {$IFDEF MSWINDOWS}
  versaoPublicada := param.Strings.Values[param_versao];
  {$ELSE}
  versaoPublicada := fRelVersao;
  {$ENDIF}

  if checaAtualizacoes and (Trim(versaoPublicada) <> '') then
  begin
  versao_new := TStringList.Create;
  versao_new.Delimiter := '.';
  versao_new.DelimitedText := versaoPublicada;

  if (StrToInt(trim(versao_atu[0])) < StrToInt(trim(versao_new[0]))) or
     (
        (StrToInt(trim(versao_atu[0])) = StrToInt(trim(versao_new[0]))) and
        (StrToInt(trim(versao_atu[1])) < StrToInt(trim(versao_new[1])))
     ) then
  begin
    Result := True;
    { Botoes da barra sao Align=alLeft: o LCL os ordena pelo Left atual, e o
      Left := 0 do Delphi empatava com o minimizar (download ficava por cima).
      Ordem explicita: download, separador, minimizar, maximizar, fechar. }
    btwsformBotoes.DisableAlign;
    try
      btwsspDownload.Visible := true;
      btwsDownload.Visible := true;
      btwsDownload.Left := 0;
      btwsspDownload.Left := btwsDownload.Left + btwsDownload.Width;
      btwsMinimize.Left := btwsspDownload.Left + btwsspDownload.Width;
      btwsMaximized.Left := btwsMinimize.Left + btwsMinimize.Width;
      btwsClose.Left := btwsMaximized.Left + btwsMaximized.Width;
      { O AutoSize do TToolBar ignora filhos com Align (alLeft): a barra
        ficava com a largura de 3 botoes e o fechar saia da tela. Como ela e
        alRight no titulo, aumentar Width a estende para a esquerda. }
      btwsformBotoes.AutoSize := False;
      btwsformBotoes.Width := btwsClose.Left + btwsClose.Width;
    finally
      btwsformBotoes.EnableAlign;
    end;

    fIniciando.AppCreateForm(TfNovaVersao, fNovaVersao);
    fNovaVersao.lblVAtu.Caption := versao_atu[0]+'.'+versao_atu[1];
    fNovaVersao.lblVNova.Caption := versao_new[0]+'.'+versao_new[1];
    {$IFNDEF MSWINDOWS}
    fNovaVersao.urlPagina := fRelUrl;
    {$ENDIF}
    { Dialogo transitorio (so aparece se houver versao nova): o handle nasce
      no ShowModal e e recriado por ele, entao o icone nao cola aqui - fica
      registrado no ANDAMENTO como pendencia cosmética. }
    AplicaIconeJanela(fNovaVersao);
    fNovaVersao.showmodal;
    { "Sim" baixa o instalador e encerra o programa. Com "Nao" segue para a
      checagem do banco (no Delphi havia Exit aqui: enquanto o programa
      estivesse desatualizado, o banco nunca era oferecido pelo menu). }
    if Application.Terminated or DM.tmrSair.Enabled then
      Exit;
    achouApp := True;
  end;
  end;




  { Nova versao do BANCO (sempre, inclusive no arranque), como no Delphi:
    chave https_db_version e banco sem a coluna URL_DOWNLOAD (sem ela o
    programa nao consegue baixar arquivos) tambem pede o banco novo. }
  if (Trim(param.Strings.Values['https_db_version']) = '') then
  begin
    Result := achouApp;
    Exit;
  end;

  faltaColuna := not bancoTemColunaDownload;

  if (DM.qrVERSAO.fieldbyname('VERSAO_BD').AsInteger <
      StrToIntDef(Trim(param.Strings.Values['https_db_version']), 0))
     or faltaColuna then
  begin
    { banco novo encontrado: mesmo recusando, o menu nao deve dizer que nao
      ha novas versoes }
    Result := True;

    if faltaColuna
      then pergunta := 'O banco de dados precisa ser atualizado para o programa conseguir baixar arquivos. Deseja baixar agora?'
      else pergunta := 'Uma versão mais recente do banco de dados foi encontrada. Deseja baixar agora?';

    if not PerguntaSimNao(fIniciando.Translate(pergunta), TITULO) then
    begin
      Exit;
    end
    else
    begin
      if not (InternetGetConnectedState(@Flags, 0)) then
      begin
        application.messagebox(PChar(fIniciando.Translate('Não foi possível conectar à internet! Verifique sua conexão e tente novamente.')), TITULO, MB_OK + mb_iconerror);
        Exit;
      end;

      lista := TStringList.Create;
      lista.Add('config\database.db');

      fIniciando.AppCreateForm(TfAtualiza, fAtualiza);
      fAtualiza.arquivos := lista;
      fAtualiza.ShowModal;

      if not FileExists(dir_config + 'database.db') then
      begin
        application.messagebox(PChar(fIniciando.Translate('Não foi possível baixar o Banco de Dados da internet. Favor, instale seu programa novamente!')), TITULO, MB_ok + mb_iconerror);
        Exit;
      end;

      if faltaColuna and (fAtualiza.arquivos_falha.Count > 0) then
      begin
        application.messagebox(PChar(fIniciando.Translate('Não foi possível atualizar o banco de dados. O programa seguirá funcionando, mas não conseguirá baixar arquivos.')), TITULO, MB_ok + mb_iconerror);
        Exit;
      end;
    end;

    try
      DM.ADO.Connected := False;
    except
    end;

    //Solta o mutex antes de relançar, senão a nova cópia se recusa a abrir
    LiberaInstanciaUnica;

    ReabrePrograma;
    DM.tmrSair.enabled := true;
    Application.Terminate;
    Exit;
  end;


  Result := achouApp;
  finally
    versao_new.Free;
    versao_atu.Free;
  end;
end;

procedure TfmIndex.tsSorteioShow(Sender: TObject);
begin
  PaginaMenuAtiva(bsSorteio,tsSorteio);
  marcaAbaAberta(tsSorteio);
  carrega_opc := True;

  if (loadCol.Strings.Values['SORTEIO'] <> 'ok') then
  begin
    loadCol.Strings.Values['SORTEIO'] := 'ok';
    loadCol.Strings.Values['SORTEIO_IMG'] := '|';
    loadCol.Strings.Values['SORTEIO_IMG_E'] := '|';
    carregaConfiguracoes('SORTEIO');
  end;
  carrega_opc := False;
end;

procedure TfmIndex.tsTextoInterativoShow(Sender: TObject);
begin
  PaginaMenuAtiva(bsTextoInterativo,tsTextoInterativo);
  marcaAbaAberta(tsTextoInterativo);
  carrega_opc := True;

  if (loadCol.Strings.Values['TEXTOI'] <> 'okf') then
  begin
    loadCol.Strings.Values['TEXTOI'] := 'okf';
    RichEdit0.Lines.Clear;
    carregaConfiguracoes('TEXTOI');
    RichEdit0.Font.Name := 'Tahoma';
    fcTxtI0.Text := RichEdit0.Font.Name;
    seTxtITamanho0.Text := IntToStr(RichEdit0.Font.Size);
    RichEditEnter(RichEdit0);
  end;
  carrega_opc := False;
end;

procedure TfmIndex.tsCronometroShow(Sender: TObject);
begin
  PaginaMenuAtiva(bsCronometro,tsCronometro);
  marcaAbaAberta(tsCronometro);
  carrega_opc := True;

  if (loadCol.Strings.Values['CRONO'] <> 'ok') then
  begin
    loadCol.Strings.Values['CRONO'] := 'ok';
    loadCol.Strings.Values['CRONO_IMG'] := '|';
    loadCol.Strings.Values['CRONO_IMG_E'] := '|';

    carregaConfiguracoes('CRONO');
  end;
  carrega_opc := False;
end;

procedure TfmIndex.tsCronoCultoShow(Sender: TObject);
begin
  PaginaMenuAtiva(bsCronoCulto,tsCronoCulto);
  marcaAbaAberta(tsCronoCulto);
  carrega_opc := True;

  if (loadCol.Strings.Values['ES'] <> 'ok') then
  begin
    loadCol.Strings.Values['ES'] := 'ok';
    loadCol.Strings.Values['ES_IMG'] := '|';
    loadCol.Strings.Values['ES_IMG_E'] := '|';

    rbgAudioES.Visible := (fIniciando.LANG <> 'ES');

    carregaConfiguracoes('ES');
  end;
  DM.tmrRelogioTimer(Sender);
  carrega_opc := False;
end;

procedure TfmIndex.txtDecrChange(Sender: TObject);
begin
  //Durante a carga das configurações o texto é reescrito com o mesmo valor;
  //zerar aqui interromperia um cronômetro em andamento
  if carrega_opc then Exit;

  btZerarCronoClick(Sender);
end;

procedure TfmIndex.txtDecrExit(Sender: TObject);
begin
  txtDecr.text := StringReplace(txtDecr.text, ' ', '0', [rfIgnoreCase, rfReplaceAll]);

  try
    StrToTime(txtDecr.Text)
  except
    application.MessageBox('Tempo inválido!', TITULO, mb_ok + mb_iconerror);
    txtDecr.text := '00:01:00';
    txtDecr.SetFocus;
  end;

  gravaParam('Cronometro', 'Tempo Decrescente', txtDecr.Text);
end;

function TfmIndex.lerParam(Grupo, ppar, Valor, Arquivo, Diretorio:string): string;
var
  ArqIni: TCustomIniFile;
  vl: string;
  dir: string;
begin
  if Arquivo = '' then
    Arquivo := 'config'+fIniciando.LANG+'.ja';

  vl := Valor;
  if (Trim(Diretorio) <> '')
    then dir := Diretorio
    else dir := dir_dados;

  try
    //A liturgia vem do CACHE DE LEITURA e NAO E LIBERADA aqui (oficial,
    //a4e5e52): ela e lida dezenas de vezes para montar um dia, e reabrir e
    //reparsear o arquivo a cada chave era o custo dominante. Ver
    //liturgiaParaLeitura. Fora da thread da interface continua um documento
    //por leitura, porque o cache e um objeto so.
    if (Arquivo = arq_liturgia) and (GetCurrentThreadId = MainThreadID) then
      vl := liturgiaParaLeitura.ReadString(Grupo, ppar, Valor)
    else
    begin
      // Always use abreIniLiturgia for liturgia.ja to ensure UTF-8 and avoid ANSI APIs
      if Arquivo = arq_liturgia then
        ArqIni := abreIniLiturgia
      else
        ArqIni := TIniFile.Create(dir + Arquivo);
      try
        vl := ArqIni.ReadString(Grupo, ppar, Valor);
      finally
        ArqIni.Free;
      end;
    end;
  except
    on E: Exception do
    begin
      try
        gravaLog('lerParam(' + Arquivo + ',' + Grupo + ',' + ppar + '): ' + E.ClassName + ' - ' + E.Message);
      except
        // Silencioso - erro ao logar não deve quebrar a app
      end;
    end;
  end;
  result := vl;
end;

function TfmIndex.getVideoID(aLink: string): string;
begin
  if Pos('v=', aLink) > 0 then
    aLink := Copy(aLink, Pos('v=', aLink) + 2, length(aLink));

  if Pos('&', aLink) > 0 then
    aLink := Copy(aLink, 0, Pos('&', aLink) - 1);

  if Pos('#', aLink) > 0 then
    aLink := Copy(aLink, 0, Pos('#', aLink) - 1);

  result := aLink;
end;

//Data da ocorrencia do dia da semana escolhido na liturgia (1=domingo..7=sabado).
//Dia que ja passou nesta semana aponta para a proxima, nunca para a anterior.
//Antes a conta era IncDay(now, dia - dayofweek(now)), que para um dia ja
//passado dava a data da semana ANTERIOR e o item agendado nao era achado.
function TfmIndex.dataDoDiaLiturgia(const diaSemana: string): TDateTime;
var
  agora: TDateTime;
  dia, deslocamento: Integer;
begin
  agora := Now();
  dia := StrToIntDef(diaSemana, DayOfWeek(agora));

  //A guia Avulsa (8) nao e dia da semana: o unico ancoradouro e hoje.
  if (dia < PRIMEIRO_DIA) or (dia > 7) then
    Exit(agora);

  deslocamento := dia - DayOfWeek(agora);

  if (deslocamento < 0) then
    deslocamento := deslocamento + 7;

  Result := IncDay(agora, deslocamento);
end;

function TfmIndex.caminhoLiturgiaJson: string;
begin
  Result := dir_dados + ChangeFileExt(arq_liturgia, '.json');
end;

//Le o arquivo como texto, tolerando quem gravou em ANSI (CP1252) por fora.
function TfmIndex.leTextoDeArquivo(const caminho: string): string;
var
  sl: TStringList;
  enc1252: TEncoding;
begin
  Result := '';

  if not FileExists(caminho) then
    Exit;

  sl := TStringList.Create;
  try
    try
      sl.LoadFromFile(caminho, TEncoding.UTF8);
    except
      enc1252 := TEncoding.GetEncoding(1252);
      try
        sl.LoadFromFile(caminho, enc1252);
      finally
        enc1252.Free;
      end;
    end;

    Result := sl.Text;
  finally
    sl.Free;
  end;
end;

//Documento da liturgia em JSON, ou nil quando o arquivo nao existe.
//JSON ilegivel e posto de lado com outro nome e tambem devolve nil, para a
//leitura cair no INI: devolver documento vazio apagaria a liturgia na
//gravacao seguinte.
function TfmIndex.leLiturgiaJson: TLiturgiaArq;
var
  caminho, backup: string;
begin
  Result := nil;
  caminho := caminhoLiturgiaJson;

  if not FileExists(caminho) then
    Exit;

  Result := TLiturgiaArq.criaPara(caminho);
  try
    Result.carregaTexto(leTextoDeArquivo(caminho));
  except
    on E: Exception do
    begin
      FreeAndNil(Result);

      try
        gravaLog('leLiturgiaJson: ' + caminho + ' - ' + E.ClassName + ' - ' + E.Message);
      except
      end;

      try
        backup := caminho + '.corrupt.' + FormatDateTime('yyyymmddhhnnsszzz', Now);
        RenameFile(caminho, backup);
        gravaLog('leLiturgiaJson: JSON ilegivel movido para ' + backup);
      except
      end;
    end;
  end;
end;

//Grava trocando o arquivo de uma vez, para nao deixar liturgia pela metade
//se faltar energia no meio. Mesmo esquema do ramo INI do gravaParamLote.
procedure TfmIndex.gravaLiturgiaJson(doc: TLiturgiaArq);
var
  caminho, temp: string;
begin
  caminho := caminhoLiturgiaJson;
  temp := caminho + '.tmp';

  //Funil de toda gravacao em JSON, inclusive a sincronizacao da Avulsa.
  invalidaCacheLiturgia;

  doc.gravaEm(temp);

  if not SubstituiArquivo(temp, caminho) then
  begin
    if FileExists(caminho) then
      DeleteFile(caminho);

    RenameFile(temp, caminho);
  end;
end;

function TfmIndex.caminhoLiturgia: string;
begin
  Result := dir_dados + arq_liturgia;
end;

procedure TfmIndex.garanteUtf8Liturgia;
var
  path: string;
  fs: TFileStream;
  bom: array[0..2] of Byte;
  sl: TStringList;
  enc1252: TEncoding;
begin
  path := caminhoLiturgia;
  if not FileExists(path) then Exit;
  FillChar(bom, SizeOf(bom), 0);
  try
    fs := TFileStream.Create(path, fmOpenRead or fmShareDenyWrite);
    try
      if fs.Size >= 3 then fs.Read(bom, 3);
    finally
      fs.Free;
    end;
  except
    Exit;
  end;
  // If file already has UTF-8 BOM, assume UTF-8 and exit
  if (bom[0] = $EF) and (bom[1] = $BB) and (bom[2] = $BF) then Exit;

  sl := TStringList.Create;
  try
    // First try reading as UTF-8 (no BOM). If it succeeds, assume file is valid UTF-8.
    try
      sl.LoadFromFile(path, TEncoding.UTF8);
      // Successfully read as UTF-8; nothing to do.
      Exit;
    except
      // Not valid UTF-8: fall back to legacy encoding (CP1252) and convert to UTF-8
    end;

    enc1252 := nil;
    try
      enc1252 := TEncoding.GetEncoding(1252);
      sl.LoadFromFile(path, enc1252);
      invalidaCacheLiturgia;
      sl.SaveToFile(path, TEncoding.UTF8);
    finally
      enc1252.Free;
    end;
  finally
    sl.Free;
  end;
end;

//Tamanho, data (em nanossegundos) e inode dos DOIS nomes possiveis da
//liturgia, num texto so (oficial, a4e5e52).
//
//O selo NAO e o que garante que o usuario ve a propria alteracao: isso e a
//invalidacao explicita (invalidaCacheLiturgia). Ele cobre o que o PROGRAMA
//NAO FEZ por esses caminhos -- alguem editando o arquivo na mao, ou um
//documento do abreIniLiturgia gravado depois de uma leitura.
function TfmIndex.seloLiturgia: string;
begin
  Result := seloDoArquivo(caminhoLiturgiaJson) + '|' +
            seloDoArquivo(caminhoLiturgia);
end;

//Joga fora o documento em cache; ele e refeito na leitura seguinte.
//
//Chamado por: gravaParamLote (topo do ramo da liturgia), gravaLiturgiaJson,
//abreIniLiturgia (cobre apagaParam e o pacote da Avulsa), a conversao do
//garanteUtf8Liturgia, importaArquivoLiturgia (copia e rename) e FormDestroy.
procedure TfmIndex.invalidaCacheLiturgia;
begin
  //So a thread da interface mexe no cache; gravacao feita de outra thread
  //muda o selo do arquivo, e a leitura seguinte o refaz.
  if (GetCurrentThreadId <> MainThreadID) then
    Exit;

  FLitSelo := '';
  FreeAndNil(FLitCache);
end;

//O DOCUMENTO DA LITURGIA PARA LER. QUEM CHAMA NAO LIBERA.
//
//Cada lerParam reabria e reparseava o arquivo inteiro. Todo caminho de
//escrita continua pedindo documento proprio ao abreIniLiturgia, recem-lido do
//disco: e essa separacao que torna o cache seguro -- nunca existe um escritor
//mexendo no objeto que os leitores veem.
//
//THREAD: so a da interface (ver lerParam). Toda leitura de liturgia da API
//roda dentro de executaNaInterface.
function TfmIndex.liturgiaParaLeitura: TMemIniFile;
var
  atual: string;
begin
  atual := seloLiturgia;

  if (FLitCache <> nil) and (FLitSelo = atual) then
    Exit(FLitCache);

  invalidaCacheLiturgia;
  FLitCache := abreIniLiturgia;
  FLitSelo := atual;
  Result := FLitCache;
end;

function TfmIndex.abreIniLiturgia: TMemIniFile;
var
  path: string;
  sl: TStringList;
  enc1252: TEncoding;
  backupPath: string;
  docJson: TLiturgiaArq;
begin
  //Documento proprio, recem-lido: quem pede por aqui e ESCRITOR (ou quer um
  //documento so seu), e o do cache de leitura nao pode ser dado a ele.
  //Invalidar aqui cobre o apagaParam e a aplicacao do pacote da Avulsa, que
  //gravam no documento que receberam.
  invalidaCacheLiturgia;

  //Liturgia em JSON tem precedencia sobre o INI. TLiturgiaArq descende de
  //TMemIniFile, entao quem chama esta funcao nao percebe a diferenca --
  //inclusive o apagaParam, que termina chamando UpdateFile.
  docJson := leLiturgiaJson;
  if (docJson <> nil) then
    Exit(docJson);

  path := caminhoLiturgia;
  try
    // Ensure file is converted to UTF-8 where possible
    try
      garanteUtf8Liturgia;
    except
      try gravaLog('abreIniLiturgia: garanteUtf8Liturgia falhou para ' + path); except end;
    end;

    try
      gravaLog('abreIniLiturgia: opening ' + path + ' (ensured UTF-8)');
    except
      // best effort
    end;

    try
      Result := TMemIniFile.Create(path, TEncoding.UTF8);
      Exit;
    except
      on E: EEncodingError do
      begin
        try
          gravaLog('abreIniLiturgia: EEncodingError creating TMemIniFile for ' + path + ' - ' + E.Message);
        except end;

        // Try a forced conversion: read as CP1252 and rewrite as UTF-8
        try
          sl := TStringList.Create;
          try
            enc1252 := TEncoding.GetEncoding(1252);
            try
              sl.LoadFromFile(path, enc1252);
              sl.SaveToFile(path, TEncoding.UTF8);
            finally
              enc1252.Free;
            end;
          finally
            sl.Free;
          end;
        except
          try gravaLog('abreIniLiturgia: repair (CP1252->UTF8) failed for ' + path); except end;
          // Backup corrupted file and create an empty one
          try
            backupPath := path + '.corrupt.' + FormatDateTime('yyyymmddhhnnsszzz', Now);
            RenameFile(path, backupPath);
            gravaLog('abreIniLiturgia: moved corrupted file to ' + backupPath);
          except
            try gravaLog('abreIniLiturgia: failed to backup corrupted file ' + path); except end;
          end;
          // create an empty file to continue
          try
            sl := TStringList.Create;
            try
              sl.SaveToFile(path, TEncoding.UTF8);
            finally
              sl.Free;
            end;
          except
            // give up and re-raise original error
            raise;
          end;
        end;

        // Try creating again after repair/backout
        try
          Result := TMemIniFile.Create(path, TEncoding.UTF8);
          Exit;
        except
          on E2: Exception do
          begin
            try gravaLog('abreIniLiturgia: second attempt failed for ' + path + ' - ' + E2.ClassName + ' - ' + E2.Message); except end;
            // as last resort, backup and create empty ini
            try
              backupPath := path + '.corrupt.' + FormatDateTime('yyyymmddhhnnsszzz', Now);
              if FileExists(path) then RenameFile(path, backupPath);
            except
              // ignore
            end;
            Result := TMemIniFile.Create(path, TEncoding.UTF8);
            Exit;
          end;
        end;
      end
      else
        raise;
    end;
  except
    on E: Exception do
    begin
      try
        gravaLog('abreIniLiturgia: erro ao abrir ' + path + ' - ' + E.ClassName + ' - ' + E.Message);
      except end;
      raise;
    end;
  end;
end;

procedure TfmIndex.gravaLog(txt:string);
const
  LIMITE_BYTES = 1048576;     // 1MB
  ALVO_BYTES   = 730 * 1024;  // ~70% do limite
var
  linha, path: string;
  tamanho, soma: Int64;
  fs: TFileStream;
  sl: TStringList;
  i, corte: Integer;
begin
  linha := FormatDateTime('dd/mm/yyyy HH:MM:SS.ZZZ', now()) + '    ' + txt;

  try
    if mmLog <> nil then
      mmLog.Lines.Add(linha);
  except
    // Silencioso se mmLog falhar
  end;

  // Persistência em disco sempre (para debug via terminal com tail -f)
  if dir_dados = '' then Exit;

  Inc(FLogChamadas);

  path := dir_dados + 'louvorja.log';
  try
    AnexarTextoUtf8(path, linha + sLineBreak);

    // Só checa truncamento a cada 100 chamadas para não pagar custo em todo log
    if (FLogChamadas mod 100) <> 0 then Exit;

    if not FileExists(path) then Exit;
    fs := TFileStream.Create(path, fmOpenRead or fmShareDenyNone);
    try
      tamanho := fs.Size;
    finally
      fs.Free;
    end;
    if tamanho <= LIMITE_BYTES then Exit;

    sl := TStringList.Create;
    try
      sl.LoadFromFile(path, TEncoding.UTF8);
      soma := 0;
      corte := 0;
      for i := sl.Count - 1 downto 0 do
      begin
        Inc(soma, Length(sl[i]) + 2); // +2 = CRLF
        if soma > ALVO_BYTES then
        begin
          corte := i + 1; // qtde de linhas iniciais a remover
          Break;
        end;
      end;
      for i := 1 to corte do
        sl.Delete(0);
      sl.SaveToFile(path, TEncoding.UTF8);
    finally
      sl.Free;
    end;
  except
    // Silencioso por design: falha do log não pode quebrar o app nem causar recursão
  end;
end;

//True quando o lote so mexe no "concluido hoje" do item. Marcar e desmarcar
//e a acao mais frequente durante o culto, e nao muda o conteudo da liturgia
//-- regravar o pacote da Avulsa a cada clique seria caro a toa.
function soMarcacao(const Itens: array of TParamItem): Boolean;
var
  i: Integer;
begin
  Result := Length(Itens) > 0;

  for i := Low(Itens) to High(Itens) do
    if not SameText(Itens[i].Param, 'checked') then
      Exit(False);
end;

procedure TfmIndex.gravaParamLote(const Arquivo: string; const Itens: array of TParamItem);
var
  ArqIni: TCustomIniFile;
  i: Integer;
  arq: string;
  origPath, tempPath: string;
  origIni, tempIni: TMemIniFile;
  sections, keys: TStringList;

  var k : integer;
  var backup : string;
  docJson: TLiturgiaArq;
begin
  arq := Arquivo;
  if arq = '' then
    arq := 'config' + fIniciando.LANG + '.ja';

  try
    if arq = arq_liturgia then
    begin
      //AQUI, e nao so no abreIniLiturgia: esta procedure nao passa por ele em
      //nenhum dos dois ramos, e e o caminho de escrita mais usado.
      invalidaCacheLiturgia;

      //Liturgia em JSON: le, aplica e regrava no mesmo formato. Sem isto um
      //liturgia.json existente seria lido mas nunca atualizado. JSON ilegivel
      //devolve nil e a gravacao segue pelo INI.
      docJson := leLiturgiaJson;
      if (docJson <> nil) then
      begin
        try
          for i := 0 to High(Itens) do
            docJson.WriteString(Itens[i].Grupo, Itens[i].Param, Itens[i].Valor);

          gravaLiturgiaJson(docJson);
        finally
          docJson.Free;
        end;

        //Este ramo termina em Exit, entao o gancho do fim da procedure nao
        //alcanca ele: a Avulsa em JSON tambem tem de pedir a sincronizacao.
        if not soMarcacao(Itens) then
          pedeSincronizaAvulsa;

        Exit;
      end;

      // Write atomically: copy existing INI to temp, apply changes, write temp and replace
      origPath := dir_dados + arq;
      tempPath := origPath + '.tmp';

      // Ensure liturgia.ja is in UTF-8 before attempting to read it
      try
        garanteUtf8Liturgia;
      except
        try gravaLog('gravaParamLote: garanteUtf8Liturgia failed for ' + origPath); except end;
      end;

      tempIni := TMemIniFile.Create(tempPath, TEncoding.UTF8);
      try
        if FileExists(origPath) then
        begin
          try
            origIni := TMemIniFile.Create(origPath, TEncoding.UTF8);
            try
              sections := TStringList.Create;
              try
                origIni.ReadSections(sections);
                for i := 0 to sections.Count - 1 do
                begin
                  keys := TStringList.Create;
                  try
                    origIni.ReadSection(sections[i], keys);
                    for k := 0 to keys.Count - 1 do
                      tempIni.WriteString(sections[i], keys[k], origIni.ReadString(sections[i], keys[k], ''));
                  finally
                    keys.Free;
                  end;
                end;
              finally
                sections.Free;
              end;
            finally
              origIni.Free;
            end;
          except
            on E: Exception do
            begin
              // Orig file could be corrupt or unreadable; backup and continue with empty base
              try
                gravaLog('gravaParamLote: failed to read orig INI ' + origPath + ' - ' + E.ClassName + ' - ' + E.Message);
              except end;
              try
                backup := origPath + '.corrupt.' + FormatDateTime('yyyymmddhhnnsszzz', Now);
                if FileExists(origPath) then RenameFile(origPath, backup);
                gravaLog('gravaParamLote: moved corrupted orig INI to ' + backup);
              except
                try gravaLog('gravaParamLote: failed to backup corrupted orig INI ' + origPath); except end;
              end;
              // proceed without copying original contents
            end;
          end;
        end;

        for i := 0 to High(Itens) do
          tempIni.WriteString(Itens[i].Grupo, Itens[i].Param, Itens[i].Valor);

        tempIni.UpdateFile;
      finally
        tempIni.Free;
      end;

      // Replace original atomically (replace if exists)
      if not SubstituiArquivo(tempPath, origPath) then
      begin
        // Attempt fallback: delete original then rename
        try
          if FileExists(origPath) then
            DeleteFile(origPath);
          RenameFile(tempPath, origPath);
        except
          raise;
        end;
      end;
    end
    else
    begin
      ArqIni := TIniFile.Create(dir_dados + arq);
      try
        for i := 0 to High(Itens) do
          ArqIni.WriteString(Itens[i].Grupo, Itens[i].Param, Itens[i].Valor);
        ArqIni.UpdateFile;
      finally
        ArqIni.Free;
      end;
    end;
  except
    on E: Exception do
      gravaLog('gravaParamLote(' + arq + '): ' + E.ClassName + ' - ' + E.Message);
  end;

  //A Avulsa mora no .llja, entao o pacote acompanha o que foi gravado. Fora
  //do try acima de proposito: falha ao regravar o pacote nao pode desfazer a
  //gravacao da liturgia, que ja aconteceu.
  if (arq = arq_liturgia) and not soMarcacao(Itens) then
    pedeSincronizaAvulsa;
end;

procedure TfmIndex.gravaParam(Grupo, ppar, Valor, Arquivo: string);
var
  item: TParamItem;
begin
  item.Grupo := Grupo;
  item.Param := ppar;
  item.Valor := Valor;
  gravaParamLote(Arquivo, [item]);
end;

{
  Faz a janela aparecer ou sumir suavemente, num prazo fixo.

  O laço anterior dava 256 passos com sleep entre eles, então quem definia a
  duração era a velocidade da máquina - num PC lento a animação se arrastava,
  num rápido passava batido. Aqui a duração é a referência e o alfa sai do
  tempo já decorrido: máquina lenta desenha menos quadros, mas termina no
  mesmo instante.

  O sleep continua para não ocupar a CPU à toa, e agora influencia apenas
  quantos quadros são desenhados, nunca o prazo total.
}
procedure TfmIndex.fadeJanela(Janela: TForm; alvo: Integer);
var
  t0, agora: QWord;
  inicio, decorrido: Double;
  valor: Integer;
begin
  if (Janela = nil) then
    Exit;

  if (alvo < 0) then
    alvo := 0
  else if (alvo > 255) then
    alvo := 255;

  { Port: QueryPerformanceFrequency/Counter sao do Windows; GetTickCount64
    (ms) e suficiente para o fade de `fade_ms` milissegundos. }
  if (not ckFadeForm.Checked) or (fade_ms <= 0) then
  begin
    Janela.AlphaBlendValue := alvo;
    Exit;
  end;

  inicio := Janela.AlphaBlendValue;
  if (Trunc(inicio) = alvo) then
    Exit;

  t0 := GetTickCount64;
  repeat
    agora := GetTickCount64;
    decorrido := agora - t0;

    if (decorrido >= fade_ms) then
      valor := alvo
    else
      valor := Trunc(inicio + (alvo - inicio) * (decorrido / fade_ms));

    Janela.AlphaBlendValue := valor;

    if (valor <> alvo) then
      Sleep(1);
  until (valor = alvo);
end;

procedure TfmIndex.gravaParamServer(Grupo, ppar, Valor: string);
var
  {$IFNDEF UNIX}
  ArqIni: TIniFile;
  {$ENDIF}
  Arquivo: string;
  {$IFDEF UNIX}
  ArqMem: TMemIniFile;
  destino, temp: string;
  {$ENDIF}
begin
  Arquivo := 'file.ja';

  Valor := StringReplace(Valor, #13#10, '|', [rfIgnoreCase, rfReplaceAll]);
  Valor := StringReplace(Valor, #10, '|', [rfIgnoreCase, rfReplaceAll]);
  try
    {$IFDEF UNIX}
    { Gravacao atomica: as paginas de transmissao (mirror.html) leem este
      arquivo pelo servidor a cada 500 ms, numa thread do Indy, enquanto a
      interface o regrava a cada slide. Regravado no lugar, uma leitura no
      meio da gravacao pegava o arquivo pela metade e a transmissao piscava
      vazia. Grava num temporario e troca pelo rename, que e atomico: quem
      le ve o arquivo antigo inteiro ou o novo inteiro. }
    destino := dir_config + 'server/file/' + Arquivo;
    temp := destino + '.tmp';
    ArqMem := TMemIniFile.Create(destino);
    try
      ArqMem.WriteString(Grupo, ppar, Valor);
      ArqMem.Rename(temp, False);
      ArqMem.UpdateFile;
    finally
      ArqMem.Free;
    end;
    if not RenameFile(temp, destino) then
      DeleteFile(temp);
    {$ELSE}
    ArqIni := TIniFile.Create(dir_config + 'server/file/' + Arquivo);
    try
      ArqIni.WriteString(Grupo, ppar, Valor);
    finally
      ArqIni.Free;
    end;
    {$ENDIF}
  except
    //
  end;
end;

procedure TfmIndex.ajustaTexto(pagina: string;areaExpandida: Boolean);
var
  mxBusca: Integer;
  mxBibTxt, mxBibInfo: Integer;
begin
  if (pagina = 'BIBLIA') then
  begin
    if not (areaExpandida) then
    begin
      { Previa: os rotulos lmdBibliaTxt/lmdBibliaInfo guardam o texto original
        (o servidor e a transmissao leem o Caption deles). A exibicao usa dois
        rotulos proprios, com o texto ja quebrado em linhas. }
      GarantePreviaBiblia;
      lmdBibliaTxt.Visible := False;
      lmdBibliaInfo.Visible := False;

      FBibDispTxt.Font.Assign(lmdBibliaTxt.Font);
      FBibDispTxt.Font.Color := lmdBibliaTxt.Font.Color;
      FBibDispTxt.Caption := lmdBibliaTxt.Caption;
      AjustaRotuloQuebrado(FBibDispTxt, pnlBiblia.Width-20, True, mxBibTxt);
      FBibDispTxt.Left := Trunc((pnlBiblia.Width/2) - (FBibDispTxt.Width/2));
      FBibDispTxt.Top := Trunc((pnlBiblia.Height/2) - (FBibDispTxt.Height/2));
      FBibDispTxt.Visible := True;

      FBibDispInfo.Font.Assign(lmdBibliaInfo.Font);
      FBibDispInfo.Font.Color := lmdBibliaInfo.Font.Color;
      FBibDispInfo.Caption := lmdBibliaInfo.Caption;
      AjustaRotuloQuebrado(FBibDispInfo, pnlBiblia.Width-20, False, mxBibInfo);
      FBibDispInfo.Left := 10;
      FBibDispInfo.Top := FBibDispTxt.Top + FBibDispTxt.Height;
      FBibDispInfo.Visible := True;
    end
    else
    begin
      with fMonitorBiblia do
      begin
        { projecao: o Qt nao quebra o rotulo com WordWrap (a linha sairia da
          tela). AjustaRotuloQuebrado quebra o texto em linhas que cabem e
          devolve a altura; so os rotulos da projecao sao alterados. O texto
          enviado ao servidor vem de fmIndex, nao daqui. }
        AjustaRotuloQuebrado(lmdBibliaTxt, pnlBiblia.Width-20, True, mxBibTxt);
        lmdBibliaTxt.Left := Trunc((pnlBiblia.Width/2) - (lmdBibliaTxt.Width/2));
        lmdBibliaTxt.Top := Trunc((pnlBiblia.Height/2) - (lmdBibliaTxt.Height/2));
        lmdBibliaTxt.Refresh;

        { referencia: largura do painel, texto alinhado a direita (taRightJustify) }
        AjustaRotuloQuebrado(lmdBibliaInfo, pnlBiblia.Width-20, False, mxBibInfo);
        lmdBibliaInfo.Left := 10;
        lmdBibliaInfo.Top := lmdBibliaTxt.Top + lmdBibliaTxt.Height;
        lmdBibliaInfo.Refresh;
      end;
    end;
  end
  else if (pagina = 'BIBLIA_BUSCA') then
  begin
    if not (areaExpandida) then
    begin
      { como o Delphi (AutoSize + WordWrap): largura = area - 20, altura pelas
        linhas; o bloco fica centralizado e a passagem fica abaixo do texto }
      AjustaRotuloQuebrado(lmdBibliaBuscaTxt, pnlBibliaBusca.Width - 20, False, mxBusca);
      lmdBibliaBuscaTxt.Left := (pnlBibliaBusca.Width - lmdBibliaBuscaTxt.Width) div 2;
      lmdBibliaBuscaTxt.Top := (pnlBibliaBusca.Height - lmdBibliaBuscaTxt.Height) div 2;
      lmdBibliaBuscaTxt.Refresh;

      AjustaRotuloQuebrado(lmdBibliaBuscaInfo, pnlBibliaBusca.Width - 20, True, mxBusca);
      lmdBibliaBuscaInfo.Top := lmdBibliaBuscaTxt.Top + lmdBibliaBuscaTxt.Height;
      lmdBibliaBuscaInfo.Left := pnlBibliaBusca.Width - lmdBibliaBuscaInfo.Width - 10;
      lmdBibliaBuscaInfo.Refresh;
    end
    else
    begin
      with fMonitorBibliaBusca do
      begin
        lmdBibliaBuscaTxt.Top := pnlBibliaBusca.Height;
        lmdBibliaBuscaTxt.Left := pnlBibliaBusca.Width;
        lmdBibliaBuscaTxt.AutoSize := False;
        lmdBibliaBuscaTxt.Height := 1;
        lmdBibliaBuscaTxt.Width := pnlBibliaBusca.Width-20;
        lmdBibliaBuscaTxt.AutoSize := True;
        lmdBibliaBuscaTxt.Top := Trunc((pnlBibliaBusca.Height/2) - (lmdBibliaBuscaTxt.Height/2));
        lmdBibliaBuscaTxt.Left := Trunc((pnlBibliaBusca.Width/2) - (lmdBibliaBuscaTxt.Width/2));
        lmdBibliaBuscaTxt.Refresh;

        lmdBibliaBuscaInfo.Top := pnlBibliaBusca.Height;
        lmdBibliaBuscaInfo.Left := pnlBibliaBusca.Width;
        lmdBibliaBuscaInfo.AutoSize := False;
        lmdBibliaBuscaInfo.Height := 1;
        lmdBibliaBuscaInfo.Width := pnlBibliaBusca.Width-20;
        lmdBibliaBuscaInfo.AutoSize := True;
        lmdBibliaBuscaInfo.Top := lmdBibliaBuscaTxt.Top + lmdBibliaBuscaTxt.Height;
        lmdBibliaBuscaInfo.Left := Trunc((pnlBibliaBusca.Width) - (lmdBibliaBuscaInfo.Width))-10;
        lmdBibliaBuscaInfo.Refresh;
      end;
    end;
  end;
end;

procedure TfmIndex.apagaItemLiturgia(item: string);
var
  Panel: TPanel;
begin
  Panel := TPanel(FindComponent(item));

  //Escondido, e NAO liberado aqui: o lapis e o menu de contexto chegam com
  //uma mensagem de um FILHO deste painel ainda na pilha. A montagem seguinte
  //o destroi (FPaineisApagados); antes ele ficava escondido ate o fim da
  //sessao (oficial, a4e5e52).
  if Assigned(Panel) then
  begin
    Panel.Visible := False;
    FPaineisApagados.Add(Panel.Name);
  end;
  apagaParam(item,'',arq_liturgia);
  lbLiturgia.Items.Delete(lbLiturgia.Items.IndexOf(item));

  salvaItensLiturgia;
end;

procedure TfmIndex.apagaParam(Grupo, ppar, Arquivo: string);
var
  ArqIni: TCustomIniFile;
begin
  if Arquivo = '' then
    Arquivo := 'config'+fIniciando.LANG+'.ja';

  try
    if Arquivo = arq_liturgia then
      ArqIni := abreIniLiturgia
    else
      ArqIni := TIniFile.Create(dir_dados + Arquivo);
    try
      if (trim(ppar) <> '') then
        ArqIni.DeleteKey(Grupo, ppar)
      else
        ArqIni.EraseSection(Grupo);
      ArqIni.UpdateFile;
    finally
      ArqIni.Free;
    end;
  except
    on E: Exception do
      gravaLog('apagaParam(' + Arquivo + ',' + Grupo + ',' + ppar + '): ' + E.ClassName + ' - ' + E.Message);
  end;

  if (Arquivo = arq_liturgia) then
    pedeSincronizaAvulsa;
end;

procedure TfmIndex.cbAlinhamentoCapaProgramaChange(Sender: TObject);
begin
  imgImagemCapa.Stretch := (cbAlinhamentoCapaPrograma.ItemIndex = 1);
  gravaParam('Config', 'Alinhamento Imagem Fundo', inttostr(cbAlinhamentoCapaPrograma.ItemIndex));
end;

procedure TfmIndex.cbAnotacoesLiturgiaClick(Sender: TObject);
begin
  if cbAnotacoesLiturgia.Checked then
    gravaParam('Liturgia', 'ExibirAnotacoes', '1')
  else
    gravaParam('Liturgia', 'ExibirAnotacoes', '0');
  pnlAnotacoesLiturgia.Visible := cbAnotacoesLiturgia.Checked;
end;

procedure TfmIndex.cbBibliaHistoricoClick(Sender: TObject);
begin
  if cbBibliaHistorico.Checked then
    gravaParam('Biblia', 'Historico', '1')
  else
    gravaParam('Biblia', 'Historico', '0');
  pnlBibliaHistorico.Visible := cbBibliaHistorico.Checked;
  ajustaTexto('BIBLIA');
end;

procedure TfmIndex.cbBloqItensClick(Sender: TObject);
begin
  if cbBloqItens.Checked then
    gravaParam('Liturgia', 'BloquearItens', '1')
  else
    gravaParam('Liturgia', 'BloquearItens', '0');

  LiturgiaCalendarClick(nil);
  btApagaLitSel.Enabled := not cbBloqItens.Checked;
end;

procedure TfmIndex.cbColetaneasPersoChange(Sender: TObject);
begin
  if DM.cdsCOLETANEAS_PERSO.Active = false then
    Exit;

  DM.cdsCOLETANEAS_PERSO.Locate('ID', cbColetaneasPerso.KeyValue, []);
  txtColetanea2.Text := DM.cdsCOLETANEAS_PERSO.fieldbyname('NOME').AsString;
  txtAbrirColet2.Text := DM.cdsCOLETANEAS_PERSO.fieldbyname('URL').AsString;
  txtUrlInfoColet2.Text := DM.cdsCOLETANEAS_PERSO.fieldbyname('URL_INFO').AsString;
  txtCapaColet2.Text := DM.cdsCOLETANEAS_PERSO.fieldbyname('IMAGEM').AsString;
  txtImgInfoColet2.Text := DM.cdsCOLETANEAS_PERSO.fieldbyname('IMAGEM_INFO').AsString;
end;

procedure TfmIndex.cbCronoElClick(Sender: TObject);
begin
  if carrega_opc then
    Exit;

  if cbCronoEl.Checked[0] then
    gravaParam('Cronometro', 'Tempos Gravados (Extendido)', '1')
  else
    gravaParam('Cronometro', 'Tempos Gravados (Extendido)', '0');

  copiaDadosTelaExtendida;
end;

procedure TfmIndex.cbEscSBRelogioFuncClick(Sender: TObject);
begin
  if cbEscSBRelogioFunc.Checked then
    gravaParam('Escola Sabatina', 'RelogioSempreAtivo', '1')
  else
    gravaParam('Escola Sabatina', 'RelogioSempreAtivo', '0');
end;

procedure TfmIndex.cbEscSBZerarTempoClick(Sender: TObject);
begin
  if cbEscSBZerarTempo.Checked then
    gravaParam('Escola Sabatina', 'DesligarZerarTempo', '1')
  else
    gravaParam('Escola Sabatina', 'DesligarZerarTempo', '0');
end;

procedure TfmIndex.cbMarcarConcClick(Sender: TObject);
begin
  if cbMarcarConc.Checked then
    gravaParam('Liturgia', 'MarcarConcluido', '1')
  else
    gravaParam('Liturgia', 'MarcarConcluido', '0');
end;

procedure TfmIndex.cbMusicaChange(Sender: TObject);
begin
  paraAudioES;
  btOuvir.Caption := 'Ouvir';
  btOuvir.Down := False;
  btOuvir.ImageIndex := 7;
  selMusica();
end;

procedure TfmIndex.cbPosicaoFundoClick(Sender: TObject);
var
  ntag: integer;
  valor: string;
begin
  if carrega_opc then
    Exit;

  ntag := TComboBox(Sender).tag;
  valor := IntToStr(TComboBox(Sender).ItemIndex+1);
  if (ntag = 1) then
  begin
    gravaParam('Biblia', 'Posicao Fundo', valor);
    loadCol.Strings.Values['BIBLIA_IMG'] := '|';
    loadCol.Strings.Values['BIBLIA_IMG_E'] := '|';
    carregaConfiguracoes('BIBLIA');
  end
  else if (ntag = 2) then
  begin
    gravaParam('Busca Biblica', 'Posicao Fundo', valor);
    loadCol.Strings.Values['BIBLIA_BUSCA_IMG'] := '|';
    loadCol.Strings.Values['BIBLIA_BUSCA_IMG_E'] := '|';
    carregaConfiguracoes('BIBLIA_BUSCA');
  end
  else if (ntag = 3) then
  begin
    gravaParam('Escola Sabatina', 'Posicao Fundo', valor);
    loadCol.Strings.Values['ES_IMG'] := '|';
    loadCol.Strings.Values['ES_IMG_E'] := '|';
    carregaConfiguracoes('ES');
  end
  else if (ntag = 4) then
  begin
    gravaParam('Sorteio', 'Posicao Fundo', valor);
    loadCol.Strings.Values['SORTEIO_IMG'] := '|';
    loadCol.Strings.Values['SORTEIO_IMG_E'] := '|';
    carregaConfiguracoes('SORTEIO');
  end
  else if (ntag = 5) then
  begin
    gravaParam('Cronometro', 'Posicao Fundo', valor);
    loadCol.Strings.Values['CRONO_IMG'] := '|';
    loadCol.Strings.Values['CRONO_IMG_E'] := '|';
    carregaConfiguracoes('CRONO');
  end
  else if (ntag = 6) then
  begin
    gravaParam('Sorteio Nomes', 'Posicao Fundo', valor);
    loadCol.Strings.Values['SORTEIO_NOMES_IMG'] := '|';
    loadCol.Strings.Values['SORTEIO_NOMES_IMG_E'] := '|';
    carregaConfiguracoes('SORTEIO_NOMES');
  end
  else if (ntag = 7) then
  begin
    gravaParam('Painel Dinamico', 'Posicao Fundo', valor);
    loadCol.Strings.Values['PAINELD_IMG'] := '|';
    loadCol.Strings.Values['PAINELD_IMG_E'] := '|';
    carregaConfiguracoes('PAINELD');
  end
  else if (ntag = 9) then
  begin
    gravaParam('Relogio', 'Posicao Fundo', valor);
    loadCol.Strings.Values['RELOGIO_IMG'] := '|';
    loadCol.Strings.Values['RELOGIO_IMG_E'] := '|';
    carregaConfiguracoes('RELOGIO');
  end;

  copiaDadosTelaExtendida();
end;

procedure TfmIndex.cbRelogioAlinhamentoChange(Sender: TObject);
var
  ntag: integer;
  valor: string;
begin
  if carrega_opc then
    Exit;

  ntag := TComboBox(Sender).tag;
  valor := IntToStr(TComboBox(Sender).ItemIndex);
  if (ntag = 1) then
  begin
    gravaParam('Biblia', 'Alinhamento', valor);
    carregaConfiguracoes('BIBLIA');
  end
  else if (ntag = 2) then
  begin
    gravaParam('Busca Biblica', 'Alinhamento', valor);
    carregaConfiguracoes('BIBLIA_BUSCA');
  end
  else if (ntag = 3) then
  begin
    gravaParam('Escola Sabatina', 'Alinhamento', valor);
    carregaConfiguracoes('ES');
  end
  else if (ntag = 4) then
  begin
    gravaParam('Sorteio', 'Alinhamento', valor);
    carregaConfiguracoes('SORTEIO');
  end
  else if (ntag = 5) then
  begin
    gravaParam('Cronometro', 'Alinhamento', valor);
    carregaConfiguracoes('CRONO');
  end
  else if (ntag = 6) then
  begin
    gravaParam('Sorteio Nomes', 'Alinhamento', valor);
    carregaConfiguracoes('SORTEIO_NOMES');
  end
  else if (ntag = 7) then
  begin
    gravaParam('Painel Dinamico', 'Alinhamento', valor);
    carregaConfiguracoes('PAINELD');
  end
  else if (ntag = 9) then
  begin
    gravaParam('Relogio', 'Alinhamento', valor);
    carregaConfiguracoes('RELOGIO');
  end;

  copiaDadosTelaExtendida();
end;

procedure TfmIndex.cbRemoveItensAgendadosClick(Sender: TObject);
begin
  if cbRemoveItensAgendados.Checked then
    gravaParam('Itens Agendados', 'RemovePassados', '1')
  else
    gravaParam('Itens Agendados', 'RemovePassados', '0');
end;

function TfmIndex.tocaAudioES: Boolean;
begin
  Result := False;
  paraAudioES;

  if (trim(arquivo_escsb) = '') or (not FileExists(arquivo_escsb)) then
  begin
    gravaLog('Audio da Escola Sabatina nao encontrado: ' + arquivo_escsb);
    Exit;
  end;

  carregaPluginsBass;

  // BASS ja deve estar inicializado pelo player principal. Re-inicializar
  // apenas se ainda nao estiver; se falhar por outro motivo, loga e sai.
  // Ja inicializado, o BASS_Init responde BASS_ERROR_ALREADY (14), nao
  // BASS_ERROR_INIT (8): com o codigo errado, da segunda vez em diante
  // (Ligar de novo, Ouvir) o audio ia para o player externo.
  if not BASS_Init(-1, 44100, 0, Handle, nil) then
    if BASS_ErrorGetCode <> BASS_ERROR_ALREADY then
    begin
      gravaLog('BASS_Init falhou (erro ' + IntToStr(BASS_ErrorGetCode) + ')');
      Exit;
    end;

  bass_escsb := BASS_StreamCreateFile(False, PChar(arquivo_escsb), 0, 0,
    BASS_UNICODE);
  if (bass_escsb = 0) then
  begin
    gravaLog('O BASS nao abriu ' + arquivo_escsb + ' (erro ' +
      IntToStr(BASS_ErrorGetCode) + ')');
    Exit;
  end;

  if not BASS_ChannelPlay(bass_escsb, False) then
  begin
    gravaLog('O BASS nao reproduziu ' + arquivo_escsb + ' (erro ' +
      IntToStr(BASS_ErrorGetCode) + ')');
    paraAudioES;
    Exit;
  end;

  Result := True;
end;

procedure TfmIndex.paraAudioES;
begin
  if (bass_escsb = 0) then
    Exit;

  BASS_ChannelStop(bass_escsb);
  BASS_StreamFree(bass_escsb);
  bass_escsb := 0;
end;

//Outro ponto do programa pode ter chamado BASS_Free e levado o canal junto.
//Com o handle invalido o BASS responde como parado, que e o que interessa aqui.
function TfmIndex.audioESTocando: Boolean;
begin
  Result := (bass_escsb <> 0) and
    (BASS_ChannelIsActive(bass_escsb) = BASS_ACTIVE_PLAYING);
end;

procedure TfmIndex.selMusica;
begin
  if not rbgAudioES.Visible then Exit;

  // Tenta o arquivo selecionado; se nao existir, cai para um arquivo disponivel
  if (cbMusica.ItemIndex = 0) then
    arquivo_escsb := dir_config + 'abertura_escsb.mp3'
  else if (cbMusica.ItemIndex = 1) then
    arquivo_escsb := dir_config + '5minutos_escsb.mp3'
  else
    arquivo_escsb := dir_config + '1minuto_escsb.mp3';

  if not FileExists(arquivo_escsb) then
  begin
    if FileExists(dir_config + '5minutos_escsb.mp3') then
      arquivo_escsb := dir_config + '5minutos_escsb.mp3'
    else if FileExists(dir_config + '1minuto_escsb.mp3') then
      arquivo_escsb := dir_config + '1minuto_escsb.mp3'
    else if FileExists(dir_config + 'abertura_escsb.mp3') then
      arquivo_escsb := dir_config + 'abertura_escsb.mp3';
  end;
end;

function TfmIndex.maiorLista(L: string): string;
var
  str: TStringList;
  m: string;
  i: integer;
begin
  str := TStringList.Create;
  ExtractStrings([','], [], PChar(L), str);
  m := '0';
  for i := 0 to str.Count-1 do
  begin
    if StrToInt(str[i]) > StrToInt(m) then
      m := str[i];
  end;
  str.Free;
  result := m;
end;

procedure TfmIndex.marcaAbaAberta(TabSheet: TTabSheet);
begin
  DefineTituloBarra(TITULO);
  if (TabSheet.Tag > -1) then
  begin
    bsPopupMenuRibon.Items[TabSheet.Tag].Checked := True;

    if not FFavoritosCarregados then
      carregaFavoritos;

    carrega_opc := True;

    if (DM.cdsFavoritos.Locate('NOME_ABA', TabSheet.Name, [])) then
    begin
      { Port LCL: ItemIndex >= Count levanta EListError (o VCL aceitava e
        tratava como "sem selecao"); o recno vem do dataset e o tamanho da
        lista vem do listbox/popup. }
      ogFavoritos.ItemIndex := Min(DM.cdsFavoritos.recno - 1,
        ogFavoritos.Items.Count - 1);
      if (DM.cdsFavoritos.recno - 1 < bsPopupMenuFavoritos.Items.Count) then
        bsPopupMenuFavoritos.Items[DM.cdsFavoritos.recno - 1].Checked := True;
      botoesFavoritos('del');
    end
    else
    begin
      ogFavoritos.ItemIndex := Min(DM.cdsFavoritos.RecordCount,
        ogFavoritos.Items.Count - 1);
      if bsPopupMenuFavoritos.Items.Count > 0 then
      begin
        bsPopupMenuFavoritos.Items[0].Checked := True;
        bsPopupMenuFavoritos.Items[0].Checked := False;
      end;
      botoesFavoritos('add');
    end;

    carrega_opc := False;

    DefineTituloBarra(TabSheet.Caption + ' - ' + TITULO);
  end;
end;

procedure TfmIndex.meESDuracaoChange(Sender: TObject);
begin
  gravaParam('Escola Sabatina', 'Duracao', meESDuracao.Text);
end;

procedure TfmIndex.meESHoraChange(Sender: TObject);
begin
  gravaParam('Escola Sabatina', 'Hora', meESHora.Text);
end;

procedure TfmIndex.meESHoraExit(Sender: TObject);
begin
  meESHora.text := StringReplace(meESHora.text, ' ', '0', [rfIgnoreCase, rfReplaceAll]);

  try
    StrToTime(meESHora.Text)
  except
    application.MessageBox('Hora inválida!', TITULO, mb_ok + mb_iconerror);
    meESHora.Text := '00:00';
    meESHora.SetFocus;
    Exit;
  end;
end;

function TfmIndex.menorLista(L: string): string;
var
  str: TStringList;
  m: string;
  i: integer;
begin
  str := TStringList.Create;
  ExtractStrings([','], [], PChar(L), str);
  m := '0';
  for i := 0 to str.Count-1 do
  begin
    if m = '0' then
      m := str[i];

    if (StrToInt(str[i]) > 0) and (StrToInt(str[i]) < StrToInt(m)) then
      m := str[i];
  end;
  str.Free;
  result := m;
end;

procedure TfmIndex.tsBuscaBiblicaShow(Sender: TObject);
begin
  PaginaMenuAtiva(bsConfBuscaBiblica,tsBuscaBiblica);
  marcaAbaAberta(tsBuscaBiblica);
  if (loadCol.Strings.Values['BIBLIA_BUSCA_F'] <> 'okf') then
  begin
    loadCol.Strings.Values['BIBLIA_BUSCA_F'] := 'okf';

    lmdBibliaBuscaTxt.Caption := '';
    lmdBibliaBuscainfo.Caption := '';

    if (fIniciando.LANG='ES') then
    begin
      loadCol.Strings.Values['BIBLIA_BUSCA_VERSAO'] := lerParam('Busca Biblica', 'Versão', 'RV');
    end
    else
    begin
      loadCol.Strings.Values['BIBLIA_BUSCA_VERSAO'] := lerParam('Busca Biblica', 'Versão', 'ARA');
    end;

    loadCol.Strings.Values['BIBLIA_BUSCA_INFO'] := '';

    ckLivros.Items.Clear;
    ckLivros2.Items.Clear;
    DM.qrBIBLIA_BUS_LIVROS.Close;
    DM.qrBIBLIA_BUS_LIVROS.Open;
    DM.qrBIBLIA_BUS_LIVROS.First;
    while not DM.qrBIBLIA_BUS_LIVROS.Eof do
    begin
      ckLivros.Items.Add(DM.qrBIBLIA_BUS_LIVROS.FieldByName('LIVRO').AsString);
      ckLivros2.Items.Add(DM.qrBIBLIA_BUS_LIVROS.FieldByName('LIVRO').AsString);
      ckLivros.Checked[ckLivros.Items.Count-1] := true;
      ckLivros2.Checked[ckLivros2.Items.Count-1] := true;
      DM.qrBIBLIA_BUS_LIVROS.Next;
    end;

    carregaBiblia('VER2');
    carregaBiblia('BUS');
  end;

  if (loadCol.Strings.Values['BIBLIA_BUSCA'] <> 'ok') then
  begin
    DBCtrlGridBibliaBusca.RowCount := Trunc(DBCtrlGridBibliaBusca.ClientHeight / 75);
    DBCtrlGridBibliaBusca.ColCount := 1;
    { barra de rolagem a direita da grade, como no Delphi (ver CriaBarraGrade) }
    CriaBarraGrade(DBCtrlGridBibliaBusca);

    loadCol.Strings.Values['BIBLIA_BUSCA'] := 'ok';
    loadCol.Strings.Values['BIBLIA_BUSCA_IMG'] := '|';
    loadCol.Strings.Values['BIBLIA_BUSCA_IMG_E'] := '|';

    carregaConfiguracoes('BIBLIA_BUSCA');
  end;
  txtBibLocaliza.SetFocus;
end;

procedure TfmIndex.txtUrlVideoOn2KeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  edtKeyUp(Sender,Key,Shift);
  if Key = VK_RETURN then
    btUrlVideoOn2Click(nil);
end;

procedure TfmIndex.txtUrlVideoOn3KeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  edtKeyUp(Sender,Key,Shift);
  if Key = VK_RETURN then
    btAddVideoOn3Click(nil);
end;

procedure TfmIndex.txtUrlVideoOnKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  edtKeyUp(Sender,Key,Shift);
  if Key = VK_RETURN then
    btUrlVideoOnClick(nil);
end;

procedure TfmIndex.btMusicaSlideMusicaClick(Sender: TObject);
var
  txt: string;
begin
  if (TComponent(Sender).Tag = 2)
    then txt := 'PB'
    else txt := '';

  if DM.qrBUSCA.Active = false then
    exit;

  if DM.qrBUSCA.RecordCount <= 0 then
  begin
    application.MessageBox('Música não encontrada!', TITULO, mb_ok + mb_iconerror);
    txtHino.SetFocus;
    Exit;
  end;

  if (DM.qrBUSCA.fieldbyname('TIPO_WEB').AsString = 'S') then
  begin
    if (TComponent(Sender).Tag) = 2
      then application.MessageBox('Não é possível abrir side playback de coletâneas na web!', TITULO, mb_ok + MB_ICONEXCLAMATION)
    else if (TComponent(Sender).Tag) = 3
      then application.MessageBox('Não é possível abrir slide sem música de coletâneas na web!', TITULO, mb_ok + MB_ICONEXCLAMATION)
    else abreVideoOn(DM.qrBUSCA.fieldbyname('ID').AsString, DM.qrBUSCA.fieldbyname('NOME').AsString);
  end
  else if (DM.qrBUSCA.fieldbyname('TIPO_PERSO').AsString = 'S') then
  begin
    if (TComponent(Sender).Tag) = 2
      then application.MessageBox('Não é possível abrir side playback de coletâneas personalizadas!', TITULO, mb_ok + MB_ICONEXCLAMATION)
    else if (TComponent(Sender).Tag) = 3
      then application.MessageBox('Não é possível abrir slide sem música de coletâneas personalizadas!', TITULO, mb_ok + MB_ICONEXCLAMATION)
    else
    begin
      if FileExists(DM.qrBUSCA.fieldbyname('URL').AsString) then
      begin
        abrirArquivo(DM.qrBUSCA.fieldbyname('URL').AsString);
        Exit;
      end
      else
      if DirectoryExists(DM.qrBUSCA.fieldbyname('URL').AsString) then
      begin
        fIniciando.AppCreateForm(TfListaMusica, fListaMusica);
        fListaMusica.id_album := 0;
        fListaMusica.inicio := false;
        fListaMusica.Caption := DM.qrBUSCA.fieldbyname('NOME').AsString;
        fListaMusica.lblTitulo.Caption := DM.qrBUSCA.fieldbyname('NOME').AsString;
        fListaMusica.lblSubtitulo.Caption := '';
        fListaMusica.dir := DM.qrBUSCA.fieldbyname('URL').AsString;
        fListaMusica.DBCtrlGrid.DataSource := DM.dsArquivos;
        fListaMusica.pnlBotoes.Visible := False;
        MostraListaMusica;
      end
      else
      begin
        application.MessageBox(PChar(string('Arquivo "'+DM.qrBUSCA.fieldbyname('URL').AsString+' não localizado"!')), fmIndex.titulo, mb_ok + mb_iconerror)
      end;
    end;
  end
  else
  begin
    abreLetraMusica('BD',txt,DM.qrBUSCA.FieldByName('ID').AsInteger,(TComponent(Sender).Tag) < 3);
  end;
end;

procedure TfmIndex.lit_modItem_bteditClick(Sender: TObject);
begin
  fIniciando.AppCreateForm(TfLiturgia, fLiturgia);
  fLiturgia.Caption := 'Alterar Item';
  fLiturgia.id := TPanel(Sender).Parent.Name;
  fLiturgia.ShowModal;
end;

procedure TfmIndex.lit_modItem_checkbClick(Sender: TObject);
var
  Panel: TPanel;
begin
  Panel := TPanel(TPanel(Sender).Parent);

  //O clique de verdade: grava e pinta. A pintura mora no
  //pintaMarcacaoItemLiturgia, que a montagem usa sem gravar.
  if TCheckBox(Sender).Checked
    then gravaParam(Panel.Name, 'checked', FormatDateTime('dd/mm/yyyy',Now()), arq_liturgia)
    else gravaParam(Panel.Name, 'checked', '', arq_liturgia);

  pintaMarcacaoItemLiturgia(Panel,
    TLabel(FindComponent(Panel.Name+'_titulo')),
    TLabel(FindComponent(Panel.Name+'_subtitulo')),
    TCheckBox(Sender).Checked);
end;

procedure TfmIndex.lit_modItem_textoClick(Sender: TObject);
var
  Panel: TPanel;
  item,subitem: string;
  id,ntag: Integer;
  txt:string;
begin
  if Sender is TLabel
    then Panel := TPanel(TPanel(Sender).Parent.Parent)
    else Panel := TPanel(TPanel(Sender).Parent);
  item := Panel.Name;
  if (lerParam(item, 'tipo', '', arq_liturgia) = 'categoria') then
  begin
    DM.ColorDialog.Color := Panel.Color;
    DM.ColorDialog.Execute;
    Panel.Color := DM.ColorDialog.Color;

    gravaParam(item, 'cor', ColorToString(DM.ColorDialog.Color), arq_liturgia);
  end
  else if (lerParam(item, 'tipo', '', arq_liturgia) = 'musica') then
  begin
    if (lerParam(item, 'escolha', '0', arq_liturgia) = '1') then
    begin
      fIniciando.AppCreateForm(TfBuscaMusica, fBuscaMusica);
      fBuscaMusica.ShowModal;
      if (fBuscaMusica.id) > 0
        then id := fBuscaMusica.id
        else Exit;
    end
    else
      id := StrToInt('0'+lerParam(item, 'musica', '0', arq_liturgia));

    ntag := TComponent(Sender).Tag;

    if (ntag = 4) then
      abreArquivoMusica(id)
    else if (ntag = 5) then
    begin
      DM.qrMUSICA.Close;
      DM.qrMUSICA.ParamByName('ID').Value := id;
      DM.qrMUSICA.Open;

      if (DM.qrMUSICA.FieldByName('URL_INSTRUMENTAL').AsString = '')
        then application.MessageBox(PChar('Esta música não possui playback!'), titulo, mb_ok + MB_ICONEXCLAMATION)
        else abreArquivoMusica(id,DM.qrMUSICA.FieldByName('ALBUM').AsString,DM.qrMUSICA.FieldByName('URL_INSTRUMENTAL').AsString);
    end
    else if (ntag = 6) then
      abreLetra(id)
    else
    begin
      if Tag = 2
        then txt := 'PB'
        else txt := '';
      abreLetraMusica('BD',txt,id,(ntag < 3));
    end;
  end
  else if (lerParam(item, 'tipo', '', arq_liturgia) = 'site') then
  begin
    if (sbVideoOnAbreLiturgia.ItemIndex = 1) then
    begin
      subitem := lerParam(item, 'url', '0', arq_liturgia);
      if
       (Pos('v=', subitem) > 0)
       and (
          (Pos('.youtube.',subitem) > 0)
       or (Pos('/youtube.',subitem) > 0)
       or (Pos('.youtu.be.',subitem) > 0)
       or (Pos('/youtu.be.',subitem) > 0)
       )
        then abreVideoOn(getVideoID(subitem), lerParam(item, 'item', '0', arq_liturgia))
        else abrirArquivo(lerParam(item, 'url', '', arq_liturgia));
    end
    else abrirArquivo(lerParam(item, 'url', '', arq_liturgia));
  end
  else if (lerParam(item, 'tipo', '', arq_liturgia) = 'arquivo') then
  begin
    if (lerParam(item, 'dir_info', 'E', arq_liturgia) = 'I')
      then subitem := ExtractFilePath(Application.ExeName)+lerParam(item, 'dir', '', arq_liturgia)
      else subitem := lerParam(item, 'dir', '', arq_liturgia);

    if FileExists(subitem)
      then abrirArquivo(subitem)
    else if DirectoryExists(subitem) then
    begin
      if (Copy(subitem,Length(subitem),1)) <> '\'
        then subitem := subitem + '\';

      abrirArquivo(openDialog('arquivo', '', '.',false,subitem));
    end
    else application.MessageBox('Arquivo ou diretório não encotrado!',TITULO,mb_ok+mb_iconerror);
  end
  else if (lerParam(item, 'tipo', '', arq_liturgia) = 'itensagendados') then
  begin
    subitem := lerParam(item, 'id', '', arq_liturgia);

    if not DM.cdsItensAgendados.Active then
    begin
      DM.cdsItensAgendados.CreateDataSet;
      DM.cdsItensAgendados.IndexName := '';
      DM.cdsItensAgendados.IndexFieldNames := 'DATA';
    end;

    if (FileExists(dir_dados + 'itensAgendados.xml')) then
      CarregaXML(DM.cdsItensAgendados, dir_dados + 'itensAgendados.xml');
    DM.cdsItensAgendados.Open;

    DM.cdsItensAgendados.Filtered := false;
    if not (DM.cdsItensAgendados.Locate('CATEGORIA', subitem, [])) then
    begin
      if not DM.cdsCategoriasItensAgendados.Active then
      begin
        DM.cdsCategoriasItensAgendados.CreateDataSet;
        DM.cdsCategoriasItensAgendados.IndexName := '';
        DM.cdsCategoriasItensAgendados.IndexFieldNames := 'NOME';
      end;

      if (FileExists(dir_dados + 'itensAgendadosCategorias.xml')) then
        CarregaXML(DM.cdsCategoriasItensAgendados, dir_dados + 'itensAgendadosCategorias.xml');
      DM.cdsCategoriasItensAgendados.Open;

      if not (DM.cdsCategoriasItensAgendados.Locate('ID', subitem, []))
        then application.MessageBox(PChar(string('Categoria '''+lerParam(item, 'item', '', arq_liturgia)+''' não encontrada. Será necessário corrigir este item!')),TITULO,mb_ok+MB_ICONERROR)
        else application.MessageBox(PChar(string('Não foi encontrado '''+lerParam(item, 'item', '', arq_liturgia)+''' agendado para esta data!')),TITULO,mb_ok+MB_ICONEXCLAMATION);
    end
    else if (DM.cdsItensAgendados.Locate('CATEGORIA;DATA', VarArrayOf([subitem,dataDoDiaLiturgia(loadCol.Strings.Values['LITURGIA:SEMANA'])]), [])) then
    begin

      if (DM.cdsItensAgendados.FieldByName('ARQUIVO_INFO').AsString = 'I')
        then subitem := ExtractFilePath(Application.ExeName)+DM.cdsItensAgendados.FieldByName('ARQUIVO').AsString
        else subitem := DM.cdsItensAgendados.FieldByName('ARQUIVO').AsString;

      if FileExists(subitem)
        then abrirArquivo(subitem)
      else
      begin
        application.MessageBox('Arquivo não encotrado!',TITULO,mb_ok+mb_iconerror);
        if DirectoryExists(ExtractFileDir(subitem))
          then subitem := ExtractFileDir(subitem)
        else subitem := '';

        abrirArquivo(openDialog('arquivo', '', 'ItemAgendadoLiturgia',false,subitem))
      end;

    end
    else application.MessageBox(PChar(string('Não foi encontrado '''+lerParam(item, 'item', '', arq_liturgia)+''' agendado para esta data!')),TITULO,mb_ok+MB_ICONEXCLAMATION);
    DM.cdsItensAgendados.Filtered := true;
  end;

  if (lerParam(item, 'tipo', '', arq_liturgia) <> 'categoria')
    and (cbMarcarConc.Checked) then
  begin
    TCheckBox(FindComponent(item+'_checkb')).Checked := True;
  end;
end;

procedure TfmIndex.btLimparBBuscaClick(Sender: TObject);
begin
  lmdBibliaBuscaTxt.Caption := '';
  lmdBibliaBuscaInfo.Caption := '';
  loadCol.Strings.Values['BIBLIA_BUSCA_INFO'] := '';
  DBCtrlGridBibliaBusca.Refresh;
  copiaDadosTelaExtendida;
  if (fTransmitir.btServidor.ImageIndex <> 8) then
  begin
     fmIndex.gravaParamServer('BIBLIA', 'texto', '');
     fmIndex.gravaParamServer('BIBLIA', 'info', '');
  end;
end;

procedure TfmIndex.btLimparClick(Sender: TObject);
begin
  lmdBibliaTxt.Caption := '';
  lmdBibliaInfo.Caption := '';
  loadCol.Strings.Values['BIBLIA_VERSICULO'] := '0';
  loadCol.Strings.Values['BIBLIA_P_VERSICULO'] := '0';
  DBCtrlGridBibliaVersiculo.Refresh;
  copiaDadosTelaExtendida;
  if (fTransmitir.btServidor.ImageIndex <> 8) then
  begin
     fmIndex.gravaParamServer('BIBLIA', 'texto', '');
     fmIndex.gravaParamServer('BIBLIA', 'info', '');
  end;
end;

procedure TfmIndex.Button1Click(Sender: TObject);
var
  arquivo:string;
  nome_arquivo: string;
  ordem: Integer;
  letra: TStringList;
  letra_ok: string;
  i,l,n: integer;
  uc: string;
  ZipFile: TUnZipper;
  dir_t: string;
  str: string;
  nr,c: Integer;
begin
  letra := TStringList.Create;

  fmIndex.openDialog('geral', 'Apresentação LouvorJA (*.slja;*.lja)|*.slja;*.lja', '', true);
  for i := 0 to DM.OpenDialog.Files.Count - 1 do
  begin

    if not DM.cdsSLIDE_MUSICA2.Active then
    begin
      DM.cdsSLIDE_MUSICA2.CreateDataSet;
    end;
    DM.cdsSLIDE_MUSICA2.Open;
    EsvaziaDataset(DM.cdsSLIDE_MUSICA2);

    arquivo := DM.OpenDialog.Files[i];
    nome_arquivo := ExtractFileName(arquivo);


    if (arquivo <> '') then
    begin
      if (ExtractFileExt(arquivo) = '.slja') then
      begin
        ZipFile := TUnZipper.Create;
        try
          dir_t := fmIndex.dir_temp+'~edit_'+FormatDateTime('yyyymmddHHMMSSZZZ', now());
          ZipFile.FileName := arquivo;
          ZipFile.OutputPath := dir_t;
          ZipFile.UnZipAllFiles;
          arquivo := dir_t+PathDelim+'slides.lja';
        finally
          ZipFile.Free;
        end;
      end;
      copiaArquivoParaSlides(arquivo,DM.cdsSLIDE_MUSICA2,false,lbTempos);
    end
    else
      Continue;



    if (idMusica.Text = '') or (idMusica.Text = '0') then
    begin
      DM.cdsSLIDE_MUSICA2.First;
      DM.qrINSERE_MUSICA.Close;
      DM.qrINSERE_MUSICA.ParamByName('NOME').Value := DM.cdsSLIDE_MUSICA2.FieldByName('LETRA').AsString;
      DM.qrINSERE_MUSICA.ParamByName('IMAGEM').Value := ExtractFileName(DM.cdsSLIDE_MUSICA2.FieldByName('IMAGEM').AsString);
      DM.qrINSERE_MUSICA.ExecSQL;

      DM.qrSELECT_MAX_MUSICA.Close;
      DM.qrSELECT_MAX_MUSICA.Open;
      idMusica.Text := DM.qrSELECT_MAX_MUSICA.FieldByName('MAX_ID').AsString;
    end;

    if (idMusica.Text = '') or (idMusica.Text = '0') then
    begin
      application.MessageBox('Não foi possível inserir!', TITULO, mb_ok + mb_iconerror);
      Exit;
    end;

    DM.cdsSLIDE_MUSICA2.First;

    DM.qrSELECT_LETRA_MUSICA.Close;
    DM.qrSELECT_LETRA_MUSICA.ParamByName('MUSICA').Value := idMusica.Text;
    DM.qrSELECT_LETRA_MUSICA.Open;
    DM.qrSELECT_LETRA_MUSICA.First;

    ordem := 0;
    while not DM.cdsSLIDE_MUSICA2.Eof do
    begin
      letra.Clear;
      letra_ok := '';
      uc := '';
      letra.Text := DM.cdsSLIDE_MUSICA2.FieldByName('LETRA').AsString;
      letra.Text := trim(letra.Text);
      letra.Text := AnsiUpperCase(Copy(letra.Text,1,1))+Copy(letra.Text,2,Length(letra.Text));
      letra.Text := StringReplace(letra.Text, '|', #13#10, [rfIgnoreCase, rfReplaceAll]);
      for l := 0 to letra.Count-1 do
      begin
        letra[l] := Trim(letra[l]);
        uc := Copy(letra[l],Length(letra[l]),1);
        if (uc = '.') or (uc = ',') or (uc = ';') then
          letra[l] := Copy(letra[l],1,Length(letra[l])-1);
        letra[l] := Trim(letra[l]);

        if Trim(letra[l]) <> '' then
        begin
          if Trim(letra_ok) <> '' then
            letra_ok := letra_ok+#13#10;
          letra_ok := letra_ok+letra[l];
        end;
      end;

      if DM.cdsSLIDE_MUSICA2.RecNo > 1 then
      begin
        if DM.qrSELECT_LETRA_MUSICA.Eof then
        begin
          ordem := ordem+1;
          DM.qrINSERE_LETRA_MUSICA.Close;
          DM.qrINSERE_LETRA_MUSICA.ParamByName('MUSICA').Value := idMusica.Text;
          DM.qrINSERE_LETRA_MUSICA.ParamByName('LETRA').Value := letra_ok;
          DM.qrINSERE_LETRA_MUSICA.ParamByName('TEMPO').Value := DM.cdsSLIDE_MUSICA2.FieldByName('TEMPO').AsString;
          DM.qrINSERE_LETRA_MUSICA.ParamByName('ORDEM').Value := ordem;
          DM.qrINSERE_LETRA_MUSICA.ParamByName('IMAGEM').Value := ExtractFileName(DM.cdsSLIDE_MUSICA2.FieldByName('IMAGEM').AsString);
          DM.qrINSERE_LETRA_MUSICA.ExecSQL;
        end
        else
        begin
          DM.qrALTERA_LETRA_MUSICA.Close;
          DM.qrALTERA_LETRA_MUSICA.ParamByName('MUSICA').Value := idMusica.Text;
          DM.qrALTERA_LETRA_MUSICA.ParamByName('LETRA').Value := letra_ok;
          DM.qrALTERA_LETRA_MUSICA.ParamByName('TEMPO').Value := DM.cdsSLIDE_MUSICA2.FieldByName('TEMPO').AsString;
          DM.qrALTERA_LETRA_MUSICA.ParamByName('ID').Value := DM.qrSELECT_LETRA_MUSICA.FieldByName('ID').AsInteger;
          DM.qrALTERA_LETRA_MUSICA.ExecSQL;
          DM.qrSELECT_LETRA_MUSICA.Next;
          ordem := DM.qrSELECT_LETRA_MUSICA.FieldByName('ORDEM').AsInteger;
        end;
      end;
      DM.cdsSLIDE_MUSICA2.Next;
    end;

    if ((idAlbum.Text <> '') and (idAlbum.Text <> '0')) then
    begin
      if (Trim(idFaixa.Text) = '') then idFaixa.Text := '0';
      if (idFaixa.Text = '0') then
      begin
        for n := 1 to Length(nome_arquivo) do
        begin
          str := Copy(nome_arquivo,n,1);
          val(str, nr, c);
          if c = 0 then
          begin
            idFaixa.Text := idFaixa.Text + str;
          end
          else Break;
        end;
      end;

      DM.qrINSERE_MUSICA_ALBUM.Close;
      DM.qrINSERE_MUSICA_ALBUM.ParamByName('ID_ALBUM').Value := idAlbum.Text;
      DM.qrINSERE_MUSICA_ALBUM.ParamByName('ID_MUSICA').Value := idMusica.Text;
      DM.qrINSERE_MUSICA_ALBUM.ParamByName('FAIXA').Value := idFaixa.Text;
      DM.qrINSERE_MUSICA_ALBUM.ExecSQL;
    end;

    idMusica.Text := '0';
    idFaixa.Text := '0';
  end;
  idMusica.SetFocus;
  application.MessageBox(PChar('Arquivos importados com sucesso!'), TITULO, mb_ok + mb_iconinformation);
end;

procedure TfmIndex.Button2Click(Sender: TObject);
var
  lista: TStringList;
  Flags: Cardinal;
begin
  lista := TStringList.Create;
  lista.Add('_teste_ftp.txt');

  if not (InternetGetConnectedState(@Flags, 0)) then
  begin
    application.messagebox(PChar('Não foi possível conectar à internet! Verifique sua conexão e tente novamente.'), fmIndex.TITULO, MB_OK + mb_iconerror);
    Exit;
  end;

  fIniciando.AppCreateForm(TfAtualiza, fAtualiza);
  fAtualiza.cancela := false;
  fAtualiza.arquivos := lista;
  fAtualiza.ShowModal;
end;

{$IFDEF MSWINDOWS}
procedure TfmIndex.getClipboard();
var
  f: THandle;
  buffer: Array [0..MAX_PATH] of Char;
  i, numFiles: Integer;
begin
  cboard.Items.Clear;
  Clipboard.Open;
  try
    f := Clipboard.GetAsHandle(CF_HDROP);
    if f <> 0 then
    begin
      numFiles := DragQueryFile(f, $FFFFFFFF, nil, 0);
      for i:= 0 to numfiles - 1 do
      begin
        buffer[0] := #0;
        DragQueryFile( f, i, buffer, sizeof(buffer));
        cboard.Items.Add(buffer);
      end;
    end
    else cboard.Items.Add(Clipboard.AsText);
  finally
    Clipboard.close;
  end;
end;
{$ELSE}
{ Arquivos copiados no gerenciador de arquivos (Dolphin, Nautilus...) chegam
  como text/uri-list, o CF_HDROP do Windows: cada file:// vira um caminho, e o
  colar da Liturgia/Personalizadas os trata como arquivo. Sem lista de
  arquivos, vale o texto. }
procedure TfmIndex.getClipboard();
var
  fmt: TClipboardFormat;
  ms: TStringStream;
  linhas: TStringList;
  i: Integer;
  arquivo: string;
begin
  cboard.Items.Clear;
  fmt := 0;
  if Clipboard.HasFormatName('text/uri-list') then
    fmt := Clipboard.FindFormatID('text/uri-list');
  if fmt <> 0 then
  begin
    ms := TStringStream.Create('');
    linhas := TStringList.Create;
    try
      if Clipboard.GetFormat(fmt, ms) then
      begin
        linhas.Text := ms.DataString;
        for i := 0 to linhas.Count - 1 do
          if (Trim(linhas[i]) <> '') and (Copy(linhas[i], 1, 1) <> '#') and
             URIToFilename(Trim(linhas[i]), arquivo) then
            cboard.Items.Add(arquivo);
      end;
    finally
      linhas.Free;
      ms.Free;
    end;
  end;
  if cboard.Items.Count = 0 then
    cboard.Items.Add(Clipboard.AsText);
end;
{$ENDIF}

{ Busca Biblica, grupo "Filtros de Busca": o botao de dialogo do grupo
  (ShowDialogButton do TbsRibbonGroup) abre e fecha o painel de livros ao lado
  do texto, como no Delphi }
procedure TfmIndex.bsRibbonGroup19DialogButtonClick(Sender: TObject);
begin
  pnLivros.Visible := not pnLivros.Visible;
  ajustaTexto('BIBLIA_BUSCA');
end;

{ "x" do painel (no Delphi o TbsSkinExPanel se escondia sozinho e chamava o
  OnClose) }
procedure TfmIndex.pnLivrosClose(Sender: TObject);
begin
  pnLivros.Visible := False;
  ajustaTexto('BIBLIA_BUSCA');
end;

procedure TfmIndex.Button5Click(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to ckLivros.Items.Count - 1 do
  begin
    ckLivros.Checked[i] := true;
    ckLivros2.Checked[i] := true;
  end;
end;

procedure TfmIndex.Button6Click(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to ckLivros.Items.Count - 1 do
  begin
    ckLivros.Checked[i] := false;
    ckLivros2.Checked[i] := false;
  end;
end;

procedure TfmIndex.Button7Click(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to ckLivros.Items.Count - 1 do
  begin
    ckLivros.Checked[i] := (i <= 38);
    ckLivros2.Checked[i] := (i <= 38);
  end;
end;

procedure TfmIndex.Button8Click(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to ckLivros.Items.Count - 1 do
  begin
    ckLivros.Checked[i] := (i > 38);
    ckLivros2.Checked[i] := (i > 38);
  end;
end;

procedure TfmIndex.Button9Click(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to ckLivros.Items.Count - 1 do
  begin
    ckLivros.Checked[i] := not ckLivros.Checked[i];
    ckLivros2.Checked[i] := ckLivros.Checked[i];
  end;
end;

{ TStringList.CustomSort com ComparaNatural (uGradeVideos) }
function OrdenaNatural(List: TStringList; Index1, Index2: Integer): Integer;
begin
  Result := ComparaNatural(List[Index1], List[Index2]);
end;

procedure TfmIndex.lista_coletaneas_web(p: string; id: string);
var
  Jpg: TJPEGImage;
  bmp: TBitmap;
  i: integer;
  dir: string;
  Base64String: string;
  ordem: TStringList;
  k: Integer;
begin
  if (p = 'canais') then
  begin
    DM.qrONL_CANAIS.Close;
    DM.qrONL_CANAIS.Open;
    bgOnlCanais.Items.Clear;
    bgOnlCanais.ItemIndex := -1;
    lbbgOnlCanais.Items.Clear;
    pnlOnlPlaylists.Visible := False;
    pnlOnlVideos.Visible := False;
    DM.ico_on_canais.Clear;
    DM.ico_on_canais.Width := 88;
    DM.ico_on_canais.Height := 88;
    { miniaturas do canal ao lado do nome (o Delphi usa o botao com imagem) }
    bgOnlCanais.Style := lbOwnerDrawFixed;
    bgOnlCanais.ItemHeight := 92;
    bgOnlCanais.OnDrawItem := @bgOnlListaDrawItem;
    dir := dir_temp + 'imagens_onl' + PathDelim + 'canais' + PathDelim;
    ForceDirectories(dir);
    while not DM.qrONL_CANAIS.eof do
    begin
      bgOnlCanais.Items.Add(DM.qrONL_CANAIS.FieldByName('NOME').AsString);
      lbbgOnlCanais.Items.Add(DM.qrONL_CANAIS.FieldByName('CANAL_ID').AsString);
      i := bgOnlCanais.Items.Count - 1;

      try
        Jpg := TJPEGImage.Create;
        bmp := TBitmap.Create;
        if FileExists(dir + DM.qrONL_CANAIS.FieldByName('CANAL_ID').AsString + '.jpg') then
          Jpg.LoadFromFile(dir + DM.qrONL_CANAIS.FieldByName('CANAL_ID').AsString + '.jpg')
        else
        begin
          Base64String := DM.qrONL_CANAIS.FieldByName('IMAGEM_64').AsString;
          SaveBase64ImageToFile(
            ExtractBase64Data(Base64String),
            dir + DM.qrONL_CANAIS.FieldByName('CANAL_ID').AsString + '.jpg'
          );

          if FileExists(dir + DM.qrONL_CANAIS.FieldByName('CANAL_ID').AsString + '.jpg') then
            Jpg.LoadFromFile(dir + DM.qrONL_CANAIS.FieldByName('CANAL_ID').AsString + '.jpg');
        end;
        bmp.Assign(Jpg);
      except
        Jpg := TJPEGImage.Create;
        bmp := TBitmap.Create;
        bmp.Assign(Jpg);
      end;
      bmp.Height := 88;
      bmp.Width := 88;
      DM.ico_on_canais.Add(bmp, nil);
      bmp.Free;  { Add copia a imagem para a lista }
      Jpg.Free;

      DM.qrONL_CANAIS.Next;
    end;
  end
  else if (p = 'playlists') then
  begin
    DM.qrONL_PLAYLISTS.Close;
    DM.qrONL_PLAYLISTS.ParamByName('CANAL_ID').Value := id;
    DM.qrONL_PLAYLISTS.Open;
    bgOnlPlaylists.Items.Clear;
    bgOnlPlaylists.ItemIndex := -1;
    lbbgOnlPlaylists.Items.Clear;
    pnlOnlVideos.Visible := False;
    DM.ico_on_playlists.Clear;
    DM.ico_on_playlists.Width := 120;
    DM.ico_on_playlists.Height := 90;
    bgOnlPlaylists.Style := lbOwnerDrawFixed;
    bgOnlPlaylists.ItemHeight := 96;
    bgOnlPlaylists.OnDrawItem := @bgOnlListaDrawItem;
    dir := dir_temp + 'imagens_onl' + PathDelim + 'playlists' + PathDelim;
    ForceDirectories(dir);
    { ordem natural (numeros pelo valor): por nome puro, "Novo Hinario
      Adventista 1-100" ficava depois de "Novo Hinario Adventista - 101 - 200",
      porque '-' vem antes de '1'. A consulta continua por NOME; aqui so se
      decide a ordem de exibicao. }
    ordem := TStringList.Create;
    try
    while not DM.qrONL_PLAYLISTS.eof do
    begin
      ordem.AddObject(DM.qrONL_PLAYLISTS.FieldByName('NOME').AsString,
        TObject(PtrInt(DM.qrONL_PLAYLISTS.RecNo)));
      DM.qrONL_PLAYLISTS.Next;
    end;
    ordem.CustomSort(@OrdenaNatural);
    for k := 0 to ordem.Count - 1 do
    begin
      DM.qrONL_PLAYLISTS.RecNo := PtrInt(ordem.Objects[k]);
      bgOnlPlaylists.Items.Add(DM.qrONL_PLAYLISTS.FieldByName('NOME').AsString);
      lbbgOnlPlaylists.Items.Add(DM.qrONL_PLAYLISTS.FieldByName('PLAYLIST_ID').AsString);
      i := bgOnlPlaylists.Items.Count - 1;

      try
        Jpg := TJPEGImage.Create;
        bmp := TBitmap.Create;
        if FileExists(dir + DM.qrONL_PLAYLISTS.FieldByName('PLAYLIST_ID').AsString + '.jpg') then
          Jpg.LoadFromFile(dir + DM.qrONL_PLAYLISTS.FieldByName('PLAYLIST_ID').AsString + '.jpg')
        else
        begin
          Base64String := DM.qrONL_PLAYLISTS.FieldByName('IMAGEM_64').AsString;
          SaveBase64ImageToFile(
            ExtractBase64Data(Base64String),
            dir + DM.qrONL_PLAYLISTS.FieldByName('PLAYLIST_ID').AsString + '.jpg'
          );

          if FileExists(dir + DM.qrONL_PLAYLISTS.FieldByName('PLAYLIST_ID').AsString + '.jpg') then
            Jpg.LoadFromFile(dir + DM.qrONL_PLAYLISTS.FieldByName('PLAYLIST_ID').AsString + '.jpg');
        end;
        bmp.Assign(Jpg);
      except
        Jpg := TJPEGImage.Create;
        bmp := TBitmap.Create;
        bmp.Assign(Jpg);
      end;
      bmp.Height := 90;
      bmp.Width := 120;
      DM.ico_on_playlists.Add(bmp, nil);
      bmp.Free;  { Add copia a imagem para a lista }
      Jpg.Free;
    end;
    finally
      ordem.Free;
    end;
  end
  else if (p = 'videos') then
  begin
    { grade de cartoes: os titulos aparecem na hora e as miniaturas (base64
      no banco, campo IMAGEM_64) sao decodificadas aos poucos pela propria
      grade, sem travar a tela. Nao grava mais copia em disco: a imagem ja
      esta no banco, e no Linux o caminho com '\' virava um arquivo
      chamado "imagens_onl\videos\ID.jpg" na pasta temporaria. }
    DM.qrONL_VIDEOS.Close;
    DM.qrONL_VIDEOS.ParamByName('PLAYLIST_ID').Value := id;
    DM.qrONL_VIDEOS.Open;
    FGradeVideos.Limpa;
    bgOnlVideos.Items.Clear;
    lbbgOnlVideos.Items.Clear;
    while not DM.qrONL_VIDEOS.Eof do
    begin
      FGradeVideos.Adiciona(DM.qrONL_VIDEOS.FieldByName('VIDEO_ID').AsString,
        DM.qrONL_VIDEOS.FieldByName('NOME').AsString,
        DM.qrONL_VIDEOS.FieldByName('IMAGEM_64').AsString);
      bgOnlVideos.Items.Add(DM.qrONL_VIDEOS.FieldByName('NOME').AsString);
      lbbgOnlVideos.Items.Add(DM.qrONL_VIDEOS.FieldByName('VIDEO_ID').AsString);
      DM.qrONL_VIDEOS.Next;
    end;
    FGradeVideos.Conclui;
    gaOnlVideos.Visible := False;
  end;
  imgYoutubeCapa.Visible := not pnlOnlVideos.Visible;
end;

function TfmIndex.lista_monitores: TMonitorInfoArray;
var
  qtd_monitores: integer;
  i, j: Integer;
  tmp: TMonitorInfo;
  MonitorsArray: TMonitorInfoArray;
begin
  AtualizaListaMonitores;
  qtd_monitores := Screen.MonitorCount;
  SetLength(MonitorsArray, qtd_monitores);

  for i := 0 to qtd_monitores-1 do
  begin
    MonitorsArray[i].Left := Screen.Monitors[i].Left;
    MonitorsArray[i].Top := Screen.Monitors[i].Top;
    MonitorsArray[i].Width := Screen.Monitors[i].Width;
    MonitorsArray[i].Height := Screen.Monitors[i].Height;
  end;

  { Port FPC: sort por insercao (antes: TArray.Sort + comparer) }
  for i := 1 to High(MonitorsArray) do
  begin
    tmp := MonitorsArray[i];
    j := i;
    while (j > 0) and ((MonitorsArray[j-1].Top > tmp.Top)
      or ((MonitorsArray[j-1].Top = tmp.Top)
          and (MonitorsArray[j-1].Left > tmp.Left))) do
    begin
      MonitorsArray[j] := MonitorsArray[j-1];
      Dec(j);
    end;
    MonitorsArray[j] := tmp;
  end;

  result := MonitorsArray;
end;

procedure TfmIndex.tsPainelDShow(Sender: TObject);
begin
  PaginaMenuAtiva(bsPainelD,tsPainelD);
  marcaAbaAberta(tsPainelD);
  carrega_opc := True;

  if (loadCol.Strings.Values['PAINELD'] <> 'ok') then
  begin
    loadCol.Strings.Values['PAINELD'] := 'ok';
    loadCol.Strings.Values['PAINELD_IMG'] := '|';
    loadCol.Strings.Values['PAINELD_IMG_E'] := '|';

    lmdTxtPainelD.Caption := '';
    carregaConfiguracoes('PAINELD');
  end;
  carrega_opc := False;
end;

procedure TfmIndex.tsPersonalizadasShow(Sender: TObject);
var
  i: Integer;
begin
  PaginaMenuAtiva(bsColetPerso,tsPersonalizadas);
  marcaAbaAberta(tsPersonalizadas);
  if (loadCol.Strings.Values['PERSO'] <> 'ok') then
  begin
    loadCol.Strings.Values['PERSO'] := 'ok';

    { so na 1a vez: depois o dataset em memoria ja tem o que foi gravado }
    if not FPersoCarregadas then
    begin
      FPersoCarregadas := True;
      CarregaXMLUsuario(DM.cdsCOLETANEAS_PERSO, 'coletaneasUsuario.xml',
        'coletâneas personalizadas', 'NOME');
    end;

    for i := sbColPERSO.ComponentCount - 1 downto 0 do
      sbColPERSO.Components[i].Free;

    if trim(txtBuscaColetPeso.Text) <> '' then
    begin
      //Como o LIKE do Delphi: parte do nome, sem diferenciar maiúsculas
      FFiltroColetModo := 1;
      FFiltroColetNome := UTF8UpperCase(txtBuscaColetPeso.Text);
      DM.cdsCOLETANEAS_PERSO.Filter := '';
      DM.cdsCOLETANEAS_PERSO.OnFilterRecord := @FiltraColetPerso;
      DM.cdsCOLETANEAS_PERSO.Filtered := false;
      DM.cdsCOLETANEAS_PERSO.Filtered := true;
      stColetPerso_0.Caption := 'Buscando nome: ''' + txtBuscaColetPeso.Text + '''';
    end
    else
    begin
      DM.cdsCOLETANEAS_PERSO.Filtered := false;
      stColetPerso_0.Caption := '';
    end;

    stColetPerso_1.Caption := qtItens(DM.cdsCOLETANEAS_PERSO,'álbum encontrado','álbuns encontrados','Nenhum álbum encontrado');

    corCampoBusca(DM.cdsCOLETANEAS_PERSO,txtBuscaColetPeso,nil);
    fExibeColetaneasPerso(sbColPERSO);
  end;
end;

procedure TfmIndex.tsRelogioShow(Sender: TObject);
begin
  PaginaMenuAtiva(bsRelogio,tsRelogio);
  marcaAbaAberta(tsRelogio);
  carrega_opc := True;

  if (loadCol.Strings.Values['RELOGIO'] <> 'ok') then
  begin
    loadCol.Strings.Values['RELOGIO'] := 'ok';
    loadCol.Strings.Values['RELOGIO_IMG'] := '|';
    loadCol.Strings.Values['RELOGIO_IMG_E'] := '|';

    carregaConfiguracoes('RELOGIO');
  end;
  DM.tmrRelogioTimer(Sender);
  DM.tmrRelogio.Enabled := True;

  carrega_opc := False;
end;

procedure TfmIndex.fExibeColetaneasPerso(ScrollBox: TScrollBox);
var
  Button: TCardAlbum;
  gLeft, gTop, gWidth, gHeight: Integer;
  mLeft: integer;
  dirIMG: string;
  id: string;
  formWidth: Integer;
const
  Tipo = 'PERSO';
begin
  formWidth := ScrollBox.Width;

  ScrollBox.VertScrollBar.Position := 0; { Port: era VScroll(0) }
  gLeft := 0;
  gTop := 10;
  gWidth := 165;
  gHeight := 190;

  while ((gLeft + gWidth + 10 + gWidth + 20) < formWidth) do
    gLeft := gLeft + gWidth + 10;
  mLeft := trunc((formWidth - (gLeft + gWidth + 10)) / 2);
  gLeft := mLeft;

  DM.cdsCOLETANEAS_PERSO.First;
  while not DM.cdsCOLETANEAS_PERSO.Eof do
  begin
    id := DM.cdsCOLETANEAS_PERSO.FieldByName('ID').Value;

    { recria o cartao: nome, capa ou caminho podem ter mudado (o Delphi
      tambem liberava o botao e voltava ao mesmo registro) }
    Button := TCardAlbum(FindComponent('gbPerso_' + id));
    Button.Free;
    if Assigned(Button) then
      continue;

    { Cartao com capa, como os albuns (fExibeColetaneas): no Delphi era um
      TbsSkinButtonEx com a capa na ImageList; aqui o TCardAlbum le o arquivo. }
    Button := TCardAlbum.Create(ScrollBox);
    Button.Visible := False;
    Button.Parent := ScrollBox;
    Button.Name := 'gbPerso_' + id;
    Button.Titulo := DM.cdsCOLETANEAS_PERSO.FieldByName('NOME').AsString;
    Button.OnClick := @sbClickPerso;
    Button.PopupMenu := ppColetaneasPerso;

    dirIMG := DM.cdsCOLETANEAS_PERSO.FieldByName('IMAGEM').AsString;
    if (trim(dirIMG) <> '') and (DM.cdsCOLETANEAS_PERSO.FieldByName('IMAGEM_INFO').AsString = 'I') then
      dirIMG := ExtractFilePath(Application.ExeName) + dirIMG;
    if (Trim(dirIMG) <> '') and not Button.CarregaCapa(dirIMG) then
    begin
      if FileExists(dirIMG)
        then Button.Subtitulo := 'Imagem de capa inválida!'
        else Button.Subtitulo := 'Capa não localizada!';
    end;

    if ((not FileExists(DM.cdsCOLETANEAS_PERSO.FieldByName('URL').AsString)) and
       (not DirectoryExists(DM.cdsCOLETANEAS_PERSO.FieldByName('URL').AsString))) then
      Button.Subtitulo := 'Não localizada! Clique.';

    Button.SetBounds(gLeft, gTop, gWidth, gHeight);
    Button.Visible := True;

    if ((gLeft + gWidth + 10 + gWidth + 20) >= formWidth) then
    begin
      gLeft := mLeft;
      gTop := gTop + gHeight + 10;
    end
    else
      gLeft := gLeft + gWidth + 10;

    DM.cdsCOLETANEAS_PERSO.Next;
  end;
  ScrollBox.VertScrollBar.Position := 0; { Port: era VScroll(0) }
  ScrollBox.VertScrollBar.Visible := True;
  ScrollBox.VertScrollBar.Position := 0;
end;

function TfmIndex.FileSize(const FileName: string): Int64;
var
  sr: TSearchRec;
begin
  { Port: FindFirst no lugar do GetFileAttributesEx do Windows }
  if FindFirst(FileName, faAnyFile, sr) = 0 then
  begin
    Result := Int64(sr.Size);
    FindClose(sr);
  end
  else
    Result := -1;
end;

procedure TfmIndex.focoAplicacao(acao: Boolean);
begin
  if btwsMinimize.Enabled <> acao then btwsMinimize.Enabled := acao;
  if btwsMaximized.Enabled <> acao then btwsMaximized.Enabled := acao;
  if btwsClose.Enabled <> acao then btwsClose.Enabled := acao;
  if btwsDownload.Enabled <> acao then btwsDownload.Enabled := acao;

  if acao = true
    then pnlTitForm.Font.Color := CorOu(layoutValue.Strings.Values['cor_texto'], clWindowText)
    else pnlTitForm.Font.Color := CorOu(layoutValue.Strings.Values['cor_texto_dis'], clGray);
end;

procedure TfmIndex.sbClickPerso(Sender: TObject);
var
  mComponente: string;
  URL: string;
  id: string;
begin
  mComponente := TSpeedButton(Sender).Name;

  id := Copy(mComponente, Pos('_', mComponente) + 1, Length(mComponente));

  DM.cdsCOLETANEAS_PERSO.Locate('ID', id, []);
  URL := DM.cdsCOLETANEAS_PERSO.FieldByName('URL').AsString;

  if FileExists(URL) then
  begin
    abrirArquivo(URL);
    Exit;
  end
  else
  if DirectoryExists(URL) then
  begin
    fIniciando.AppCreateForm(TfListaMusica, fListaMusica);
    fListaMusica.id_album := 0;
    fListaMusica.inicio := false;
    fListaMusica.Caption := TCardAlbum(Sender).Titulo;
    fListaMusica.lblTitulo.Caption := TCardAlbum(Sender).Titulo;
    fListaMusica.lblSubtitulo.Caption := '';
    fListaMusica.dir := URL;
    fListaMusica.DBCtrlGrid.DataSource := DM.dsArquivos;
    fListaMusica.pnlBotoes.Visible := False;
    { a capa do cartao vai para a lista (o Delphi copiava o bitmap da ImageList) }
    fListaMusica.capaPerso := TCardAlbum(Sender).ArquivoCapa;
    MostraListaMusica;
  end
  else
  begin
    pnlAltColPerso.Visible := False;
    btAltColPersoClick(Sender);
    cbColetaneasPerso.KeyValue := id;
    cbColetaneasPersoChange(Sender);
    cbColetaneasPerso.Enabled := False;
    exit;
  end;
end;

procedure TfmIndex.sButton10Click(Sender: TObject);
begin
  AbreArquivoDesenvolvedor(ArquivoConfigJA);
end;

{ Desenvolvedor > Arquivo config.ja: ao iniciar, o fIniciando renomeia o
  config.ja para config<LANG>.ja (configPT.ja), entao o config.ja quase nunca
  existe. Vale o do idioma; o config.ja so se ainda estiver la. }
function TfmIndex.ArquivoConfigJA: string;
begin
  Result := dir_dados + 'config' + fIniciando.LANG + '.ja';
  if (not FileExists(Result)) and FileExists(dir_dados + 'config.ja') then
    Result := dir_dados + 'config.ja';
end;

{ Abas do Desenvolvedor: arquivo ausente ou ilegivel vira um aviso no proprio
  quadro, sem a janela de erro do LoadFromFile. }
procedure TfmIndex.MostraArquivoDesenvolvedor(memo: TMemo; const arquivo: string);
begin
  if not FileExists(arquivo) then
  begin
    memo.Lines.Text := Format('Arquivo não encontrado: %s', [arquivo]);
    Exit;
  end;
  try
    memo.Lines.LoadFromFile(arquivo);
  except
    on E: Exception do
      memo.Lines.Text := Format('Não foi possível ler o arquivo %s: %s', [arquivo, E.Message]);
  end;
end;

procedure TfmIndex.AbreArquivoDesenvolvedor(const arquivo: string);
begin
  if FileExists(arquivo) then
    abrirArquivo(arquivo)
  else
    application.messagebox(PChar(Format('Arquivo não encontrado:%s%s', [LineEnding, arquivo])),
      TITULO, MB_OK + MB_ICONWARNING);
end;

procedure TfmIndex.sbVideoOnAbreLiturgiaChange(Sender: TObject);
begin
  gravaParam('Videos Online', 'Player Liturgia', IntToStr(sbVideoOnAbreLiturgia.ItemIndex));
end;

procedure TfmIndex.sbVideoOnAreaExtendidaChange(Sender: TObject);
begin
  gravaParam('Videos Online', 'Monitor', sbVideoOnAreaExtendida.Items[sbVideoOnAreaExtendida.ItemIndex]);
end;

{ Tempo transcorrido / total do vídeo no mpv (Vídeos On-line e vídeo local),
  no painel do player. Recurso do port: o Delphi não mostrava o tempo.
  Chamado pelo DM.tmrPlayer (4x/s, só com vídeo ativo); o texto só é
  trocado quando o que se exibe muda (uma vez por segundo tocando, nenhuma
  parado), sem repintar à toa.
  - "mm:ss / mm:ss", ou "hh:mm:ss / hh:mm:ss" a partir de 1 hora;
  - transmissão ao vivo: o mpv informa como duração a janela de DVR do
    YouTube (~1 h), que cresce a cada atualização da lista HLS (5 s), e o
    time-pos fica em 0 (medido). Um total assim engana: a duração só é
    exibida depois de ficar 7 s sem mudar, e a que mudou duas vezes marca o
    vídeo como ao vivo ("Ao vivo"). Enquanto isso, só o transcorrido. }
procedure TfmIndex.AtualizaTempoPlayer(posicao, total: Double);
const
  ESTAVEL_MS = 7000;
var
  p, t: Integer;
  agora: QWord;
  comHora: Boolean;

  function Fmt(seg: Integer): string;
  begin
    if comHora then
      Result := Format('%.2d:%.2d:%.2d', [seg div 3600, (seg mod 3600) div 60, seg mod 60])
    else
      Result := Format('%.2d:%.2d', [seg div 60, seg mod 60]);
  end;

begin
  if IsNan(posicao) or IsInfinite(posicao) or (posicao < 0) then posicao := 0;
  if IsNan(total) or IsInfinite(total) or (total < 0) then total := 0;
  agora := GetTickCount64;

  if (total > 0) and (Abs(total - FTempoPlayerDur) > 0.5) then
  begin
    if FTempoPlayerDur > 0 then
      Inc(FTempoPlayerMudancas);
    FTempoPlayerDur := total;
    FTempoPlayerDurDesde := agora;
  end;

  if FTempoPlayerMudancas >= 2 then
  begin
    if lblPlayerTempo.Caption <> 'Ao vivo' then
    begin
      lblPlayerTempo.Caption := 'Ao vivo';
      pnlPlayerResize(nil);
      //Sem busca ao vivo: a barra deixa de parecer clicável
      pbPlayer.Cursor := crDefault;
    end;
    Exit;
  end;

  p := Trunc(Min(posicao, 359999));
  t := 0;
  if (FTempoPlayerDur > 0) and (agora - FTempoPlayerDurDesde >= ESTAVEL_MS) then
    t := Trunc(Min(FTempoPlayerDur, 359999));
  if (t > 0) and (p > t) then p := t;
  if (p = FTempoPlayerPos) and (t = FTempoPlayerTot) then
    Exit;
  FTempoPlayerPos := p;
  FTempoPlayerTot := t;
  comHora := (p >= 3600) or (t >= 3600);
  if t > 0 then
    lblPlayerTempo.Caption := Fmt(p) + ' / ' + Fmt(t)
  else if p > 0 then
    lblPlayerTempo.Caption := Fmt(p)
  else
    lblPlayerTempo.Caption := '';
  pnlPlayerResize(nil);
end;

{ O tempo fica centrado no painel (âncora no .lfm). Com a janela estreita
  demais o centro cairia sobre os botões: aí ele passa a ficar 12 px à
  direita do Fechar, e volta ao centro quando couber. Só reancora quando o
  modo muda. }
procedure TfmIndex.pnlPlayerResize(Sender: TObject);
var
  limite: Integer;
  centrado: Boolean;
begin
  if lblPlayerTempo = nil then
    Exit;
  limite := btplFechar.Left + btplFechar.Width + 12;
  centrado := (pnlPlayer.ClientWidth - lblPlayerTempo.Width) div 2 >= limite;
  if centrado = (lblPlayerTempo.AnchorSideLeft.Control = pnlPlayer) then
    Exit;
  if centrado then
  begin
    lblPlayerTempo.BorderSpacing.Left := 0;
    lblPlayerTempo.AnchorSideLeft.Control := pnlPlayer;
    lblPlayerTempo.AnchorSideLeft.Side := asrCenter;
  end
  else
  begin
    lblPlayerTempo.BorderSpacing.Left := 12;
    lblPlayerTempo.AnchorSideLeft.Control := btplFechar;
    lblPlayerTempo.AnchorSideLeft.Side := asrBottom;
  end;
end;

{ Transmissão ao vivo detectada pelo AtualizaTempoPlayer (duração que
  cresce sozinha): barra cheia e sem busca }
function TfmIndex.PlayerAoVivo: Boolean;
begin
  Result := FTempoPlayerMudancas >= 2;
end;

{ Vídeos Personalizados: campos Nome e Link um sobre o outro num painel de
  altura fixa do ribbon. No Delphi (TbsSkinEdit) tinham 19 px; no Qt o
  AutoSize os leva à altura pedida pelo estilo (Fusion 23, Kvantum 28,
  Breeze 29), e com o Top fixo do .dfm (8 e 32) o Nome cobria a borda de
  cima do Link e o Link passava da base do painel. Aqui o par fica
  centrado na altura do painel, com 2 px entre eles. Chamado quando o
  painel ou um dos campos muda de tamanho (mudar só o Top não dispara
  OnResize). Rótulos e o botão Executar seguem o centro do seu campo pela
  âncora do .lfm. }
procedure TfmIndex.GridPanel84Resize(Sender: TObject);
var
  vao, y: Integer;
begin
  if (txtNomeVideoOn3 = nil) or (txtUrlVideoOn3 = nil) then
    Exit;
  vao := GridPanel84.ClientHeight - txtNomeVideoOn3.Height - txtUrlVideoOn3.Height;
  vao := Max(0, Min(2, vao));
  y := Max(0, (GridPanel84.ClientHeight - txtNomeVideoOn3.Height - vao - txtUrlVideoOn3.Height) div 2);
  if txtNomeVideoOn3.Top <> y then
    txtNomeVideoOn3.Top := y;
  y := y + txtNomeVideoOn3.Height + vao;
  if txtUrlVideoOn3.Top <> y then
    txtUrlVideoOn3.Top := y;
end;

{ Painéis do ribbon com duas linhas de controles em posições fixas do
  .dfm (rótulo e campo, ou campo e botões). No Delphi os campos tinham
  19-20 px; no Qt o AutoSize os leva à altura do estilo (combos: Fusion 23,
  Kvantum 28, Breeze 32) e a segunda linha passava da base do painel ou
  era coberta pela primeira. OrganizaLinhas só mexe quando o layout
  original não cabe: aí centra as duas linhas na altura do painel, até
  4 px entre elas, cada controle no meio da sua linha; se nem assim
  couber, encolhe os botões da segunda linha. Roda quando o painel ou um
  dos campos muda de tamanho (só mudar o Top não dispara o OnResize). }
type
  TControlAcesso = class(TControl);

procedure TfmIndex.RegistraLinhas(p: TWinControl; const l1, l2: array of TControl);
var
  n, i: Integer;
  pai: TWinControl;

  procedure Liga(c: TControl);
  begin
    if (c is TWinControl) and (TControlAcesso(c).OnResize = nil) then
      TControlAcesso(c).OnResize := @LinhasResize;
  end;

begin
  n := Length(FLinhas);
  SetLength(FLinhas, n + 1);
  FLinhas[n].Painel := p;
  SetLength(FLinhas[n].Linha1, Length(l1));
  for i := 0 to High(l1) do begin FLinhas[n].Linha1[i] := l1[i]; Liga(l1[i]); end;
  SetLength(FLinhas[n].Linha2, Length(l2));
  for i := 0 to High(l2) do begin FLinhas[n].Linha2[i] := l2[i]; Liga(l2[i]); end;
  if TControlAcesso(TControl(p)).OnResize = nil then
    TControlAcesso(TControl(p)).OnResize := @LinhasResize;
  //Campos de aba oculta ganham a altura do estilo quando a aba aparece, sem
  //disparar o OnResize: a aba reorganiza depois de exibida
  pai := p.Parent;
  while (pai <> nil) and not (pai is TTabSheet) do
    pai := pai.Parent;
  if (pai <> nil) and not Assigned(TTabSheet(pai).OnShow) then
    TTabSheet(pai).OnShow := @AbaLinhasShow;
  //Campos que já ganharam a altura do estilo (handle criado antes daqui)
  //não disparam mais o OnResize
  OrganizaLinhas(FLinhas[n]);
end;

{ No Kvantum o TGroupBox do ribbon nao tem margem lateral interna: a area
  cliente ocupa a largura toda do grupo e os campos alinhados (alClient,
  grade) encostavam na divisoria do grupo vizinho (ex.: "Tempo de animacao"
  do Sorteio colado em "Formatar"). Fusion e Breeze ja deixam 2 a 3 px de
  cada lado; aplica 3 px so no Kvantum. O grupo cresce os mesmos 6 px: sem
  isso textos justos perdiam a ponta ("Localizar Musicas"). }
procedure TfmIndex.MargemGruposKvantum;
var
  i, j: Integer;
  pg: TWinControl;
begin
  if not EstiloKvantumEmUso then Exit;
  for i := 0 to bsRibbon1.PageCount - 1 do
  begin
    pg := bsRibbon1.Pages[i];
    for j := 0 to pg.ControlCount - 1 do
      if pg.Controls[j] is TGroupBox then
      begin
        TGroupBox(pg.Controls[j]).ChildSizing.LeftRightSpacing := 3;
        pg.Controls[j].Width := pg.Controls[j].Width + 6;
      end;
  end;
end;

procedure TfmIndex.RegistraLinhasRibbon;
begin
  //Sorteio
  RegistraLinhas(GridPanel26, [bsSkinStdLabel41, opSort_Ini], [bsSkinStdLabel42, opSort_Fin]);
  RegistraLinhas(GridPanel51, [bsSkinStdLabel48], [opSort_Nm, btAddSorteioNM]);
  //Relógio e Cronômetro
  RegistraLinhas(GridPanel27, [bsSkinStdLabel107], [cbFormatoHora]);
  RegistraLinhas(GridPanel73, [bsSkinStdLabel73], [cbFormatoTempoCrono]);
  //Cronômetro do Culto
  RegistraLinhas(GridPanel59, [bsSkinStdLabel131, cbFormatoHoraES], [bsSkinStdLabel132, cbFormatoTempoES]);
  RegistraLinhas(GridPanel35, [meESHora], [meESDuracao]);
  RegistraLinhas(GridPanel21, [cbMusica], [btOuvir]);
  //Texto Interativo e Anotações da Liturgia
  RegistraLinhas(GridPanel62, [fcTxtI0], [btfsBold0, btfsItalic0, btfsUnderline0, btfsStrikeOut0]);
  RegistraLinhas(GridPanel63, [seTxtITamanho0, bsSkinSpeedButton44], [cbColorTxtI0, cbColorRTxtI0, cbColorFTxtI0]);
  RegistraLinhas(GridPanel60, [fcTxtI1], [btfsBold1, btfsItalic1, btfsUnderline1, btfsStrikeOut1]);
  RegistraLinhas(GridPanel61, [seTxtITamanho1, bsSkinSpeedButton34], [cbColorTxtI1, cbColorRTxtI1, bsSkinSpeedButton47]);
  AjustaNomesSorteio;
end;

procedure TfmIndex.AbaLinhasShow(Sender: TObject);
begin
  if not FLinhasNaFila then
  begin
    FLinhasNaFila := True;
    Application.QueueAsyncCall(@OrganizaLinhasAsync, 0);
  end;
end;

procedure TfmIndex.OrganizaLinhasAsync(Data: PtrInt);
var
  i: Integer;
begin
  FLinhasNaFila := False;
  for i := 0 to High(FLinhas) do
    OrganizaLinhas(FLinhas[i]);
  { Tempo de animacao (Sorteio) e Duracao (Crono Culto): a aba ja apareceu }
  if bsRibbon1.ActivePage <> nil then
    SpinsNaLarguraDoLayout(bsRibbon1.ActivePage);
end;

procedure TfmIndex.LinhasResize(Sender: TObject);
var
  i: Integer;
  p: TWinControl;
begin
  if not (Sender is TControl) then
    Exit;
  for i := 0 to High(FLinhas) do
  begin
    p := FLinhas[i].Painel;
    if (Sender = p) or (TControl(Sender).Parent = p) then
      OrganizaLinhas(FLinhas[i]);
  end;
  AjustaNomesSorteio;
end;

{ Adicionar Nomes (Sorteio): o grupo cresce para caber o texto na fonte do Qt
  e a folga ia para o painel, deixando o "+" colado ao campo e um vao grande
  ate "Importar Nomes". O "+" fica encostado na borda direita do painel (perto
  da divisoria e de "Importar Nomes") e o campo ocupa o resto. }
procedure TfmIndex.AjustaNomesSorteio;
var
  w: Integer;
begin
  if (GridPanel51 = nil) or (opSort_Nm = nil) or (btAddSorteioNM = nil) then
    Exit;
  if btAddSorteioNM.Left <> GridPanel51.ClientWidth - btAddSorteioNM.Width then
    btAddSorteioNM.Left := GridPanel51.ClientWidth - btAddSorteioNM.Width;
  w := btAddSorteioNM.Left - opSort_Nm.Left - 4;
  if w < 40 then
    w := 40;
  if opSort_Nm.Width <> w then
    opSort_Nm.Width := w;
end;

procedure TfmIndex.OrganizaLinhas(const e: TLinhasPainel);
var
  h1, h2, alt, vao, y1, y2, i: Integer;
  cabe: Boolean;

  function Maior(const l: array of TControl): Integer;
  var k: Integer;
  begin
    Result := 0;
    for k := 0 to High(l) do
      Result := Max(Result, l[k].Height);
  end;

  procedure Posiciona(const l: array of TControl; y, h: Integer);
  var k, t: Integer;
  begin
    for k := 0 to High(l) do
    begin
      t := y + (h - l[k].Height) div 2;
      if l[k].Top <> t then
        l[k].Top := t;
    end;
  end;

begin
  alt := e.Painel.ClientHeight;
  if alt <= 0 then
    Exit;

  //Cabe como está: nada se move (no Fusion, em geral, o layout do .dfm)
  cabe := True;
  y2 := MaxInt;
  for i := 0 to High(e.Linha2) do
  begin
    y2 := Min(y2, e.Linha2[i].Top);
    if e.Linha2[i].Top + e.Linha2[i].Height > alt then cabe := False;
  end;
  for i := 0 to High(e.Linha1) do
    if (e.Linha1[i].Top < 0) or (e.Linha1[i].Top + e.Linha1[i].Height > y2) then
      cabe := False;
  if cabe then
    Exit;

  h1 := Maior(e.Linha1);
  h2 := Maior(e.Linha2);
  //Nem com as linhas coladas: os botões da segunda linha encolhem
  if h1 + h2 > alt then
  begin
    for i := 0 to High(e.Linha2) do
      if (e.Linha2[i] is TSpeedButton) and (e.Linha2[i].Height > alt - h1) then
        e.Linha2[i].Height := Max(16, alt - h1);
    h2 := Maior(e.Linha2);
  end;
  vao := Max(0, Min(4, alt - h1 - h2));
  y1 := Max(0, (alt - h1 - vao - h2) div 2);
  Posiciona(e.Linha1, y1, h1);
  Posiciona(e.Linha2, y1 + h1 + vao, h2);
end;

{ Busca Bíblica: o campo abaixo de "Localizar Palavra:" fica num painel
  alTop de 38 px (o do .dfm), com o campo em Top 16. Com a altura do
  estilo (Fusion 22, Kvantum 24, Breeze 28) a base passava da borda do
  painel fora do Fusion. O painel cresce só o que falta (nunca abaixo dos
  38 px); a lupa acompanha o campo pela âncora do .lfm. }
procedure TfmIndex.txtBibLocalizaResize(Sender: TObject);
var
  h: Integer;
begin
  h := Max(38, txtBibLocaliza.Top + txtBibLocaliza.Height);
  if GridPanel12.Height <> h then
    GridPanel12.Height := h;
end;

{ Hinario e Hinario 1996: no Delphi o campo de busca era alClient numa
  celula do TGridPanel (colunas 30 | 100% | 30; linhas 20 | 19 | resto):
  acompanhava a largura da janela, com 19 px de altura e a caixa "Slide
  Cantado/Playback/sem Audio" 3 px abaixo. No port a largura ficou fixa em
  1308 px (passava da borda com a janela restaurada) e, com a altura do
  estilo (Fusion 23, Kvantum 22, Breeze 29), a base do campo ficava por
  baixo da caixa de opcoes. O .lfm ancora o campo nas laterais e a caixa na
  base do campo; aqui o painel cresce so o que falta (nunca abaixo dos 81 px
  do Delphi). }
procedure TfmIndex.txtHinoResize(Sender: TObject);
var
  e, rb: TControl;
  h: Integer;
begin
  e := TControl(Sender);
  if e = txtHino then rb := rbHinoTipo else rb := rbHinoTipoN;
  h := Max(81, e.Top + e.Height + 3 + rb.Height + 3);
  if e.Parent.Height <> h then
    e.Parent.Height := h;
end;

procedure TfmIndex.LimpaTempoPlayer;
begin
  if pbPlayer.Cursor <> crHandPoint then
    pbPlayer.Cursor := crHandPoint;
  FTempoPlayerPos := -1;
  FTempoPlayerTot := -1;
  FTempoPlayerDur := 0;
  FTempoPlayerDurDesde := 0;
  FTempoPlayerMudancas := 0;
  if lblPlayerTempo.Caption <> '' then
    lblPlayerTempo.Caption := '';
end;

function TfmIndex.SegundosToTime(Segundos: Cardinal): String;
var
  Seg, Min, Hora: Cardinal;
  retorno: string;
begin
  Hora := Segundos div 3600;
  Seg := Segundos mod 3600;
  Min := Seg div 60;
  Seg := Seg mod 60;

  retorno := '';
  if (Hora > 0) then retorno := retorno+FormatFloat(',00', Hora) + ':';
  retorno := retorno + FormatFloat('00', Min) + ':' + FormatFloat('00', Seg);

  Result := retorno;
end;

procedure TfmIndex.btOuvirClick(Sender: TObject);
begin
  if not rbgAudioES.Visible then Exit;

  selMusica();
  if btOuvir.Caption = 'Ouvir' then
  begin
    if not tocaAudioES then
    begin
      DM.tmrMediaPlayer.Enabled := false;
      btOuvir.Caption := 'Ouvir';
      btOuvir.Down := False;
      btOuvir.ImageIndex := 7;
      abrirArquivo(arquivo_escsb,true);
      Exit;
    end;

    //So depois que o audio esta tocando: ligado antes, o tick podia entrar
    //no meio da abertura do arquivo
    DM.tmrMediaPlayer.Enabled := true;
    btOuvir.Caption := 'Parar';
    btOuvir.Down := True;
    btOuvir.ImageIndex := 9;
  end
  else
  begin
    DM.tmrMediaPlayer.Enabled := false;
    paraAudioES;
    btOuvir.Caption := 'Ouvir';
    btOuvir.Down := False;
    btOuvir.ImageIndex := 7;
  end;
end;

procedure TfmIndex.btLigarClick(Sender: TObject);
var
  fmt: TFormatSettings;
begin
  if btLigar.Caption = 'Ligar' then
  begin
    paraAudioES;

    { Port: no Delphi o registro ficava sem iniciar e o FormatDateTime usava
      o separador do Windows ("/"). O FPC nao le o formato do sistema (o
      separador padrao e "-"): a data saia "08-12-2026" e o StrToDateTime
      com "/" dava EConvertError, e o Ligar nao fazia nada. Parte dos
      padroes do FPC e formata e le com o mesmo fmt. }
    fmt := DefaultFormatSettings;
    fmt.ShortDateFormat:='dd/mm/yyyy';
    fmt.DateSeparator  :='/';
    fmt.LongTimeFormat :='hh:nn:ss';
    fmt.TimeSeparator  :=':';

    if opcCronoCTempo.ItemIndex = 0 then
    begin
      try
        StrToTime(meESHora.Text)
      except
        application.MessageBox('Hora inválida!', TITULO, mb_ok + mb_iconerror);
        btOuvir.Down := False;
        meESHora.SetFocus;
        Exit;
      end;
      tEscSBCrono := StrToDateTime(FormatDateTime('dd/mm/yyyy',Now(),fmt)+' '+meESHora.Text + ':00',fmt);
    end
    else
    begin
      tEscSBCrono := StrToDateTime(FormatDateTime('dd/mm/yyyy hh:nn:ss',Now(),fmt),fmt);
      tEscSBCrono := IncSecond(IncMinute(tEscSBCrono,StrToInt(meESDuracao.Text)),1);
    end;

    if (tEscSBCrono < now())
      then tEscSBCrono := tEscSBCrono+1;

    btOuvir.Caption := 'Ouvir';
    btOuvir.Down := False;
    btOuvir.ImageIndex := 7;

    DM.tmrRelogioTimer(Sender);
    btLigar.Caption := 'Desligar';
    btLigar.Down := True;
    btLigar.ImageIndex := 21;

    if (cgEscSBAudio.Checked[0]) then
    begin
      cbMusica.ItemIndex := 0;
      selMusica();
      btOuvirClick(Sender);
    end;
  end
  else
  begin
    DM.tmrRelogioTimer(Sender);
    btLigar.Caption := 'Ligar';
    btLigar.Down := False;
    btLigar.ImageIndex := 20;
    gEscSbR.Max := 1;
    gEscSbR.Position := 1;

    paraAudioES;
    DM.tmrMediaPlayer.Enabled := false;
    btOuvir.Caption := 'Ouvir';
    btOuvir.Down := False;
    btOuvir.ImageIndex := 7;

    lmdEscSbR.Font.Color := csEscsbCor2.ColorValue;
    if (fMonitorCronometroCulto <> nil) then
    begin
      fMonitorCronometroCulto.lmdEscSbR.Font.Color := lmdEscSbR.Font.Color;
    end;
  end;

  bsAddT1.Enabled := not(btLigar.Caption = 'Ligar');
  bsAddT5.Enabled := not(btLigar.Caption = 'Ligar');
  bsAddT10.Enabled := not(btLigar.Caption = 'Ligar');
  bsAddTm1.Enabled := not(btLigar.Caption = 'Ligar');
  bsAddTm5.Enabled := not(btLigar.Caption = 'Ligar');
  bsAddTm10.Enabled := not(btLigar.Caption = 'Ligar');
end;

procedure TfmIndex.pbPlayerMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  newPosition : integer;
begin
  DM.tmrPlayer.Enabled := false;
  newPosition := Round(x * pbPlayer.Max / pbPlayer.ClientWidth);

  if (origemPlayer = 'YOUTUBE') then
  begin
    //Ao vivo a barra só indica a borda ao vivo: a posição do mpv fica em 0
    //e a "duração" é a janela de DVR, então um clique buscaria um ponto
    //sem relação com o que se vê
    if PlayerAoVivo then
    begin
      DM.tmrPlayer.Enabled := True;
      Exit;
    end;
    //A barra trabalha em milissegundos nos dois casos; o YouTube recebe
    //segundos
    if (fVideoOn <> nil) then
    begin
      fVideoOn.buscaSegundos(newPosition / 1000);
      if btplPlay.Down then
        fVideoOn.reproduz;
    end;
    pbPlayer.Position := newPosition;
    DM.tmrPlayer.Enabled := True;
    Exit;
  end;

  if (origemPlayer = 'BASS') then
  begin
    if (bass_player <> 0) then
      BASS_ChannelSetPosition(bass_player,
        BASS_ChannelSeconds2Bytes(bass_player, newPosition / 1000), BASS_POS_BYTE);
    pbPlayer.Position := newPosition;
    DM.tmrPlayer.Enabled := True;
    Exit;
  end;

//  MediaPlayer1.Pause;
  MediaPlayer1.Position := newPosition;
  DM.tmrPlayer.Enabled := True;
  if btplPlay.Down then MediaPlayer1.Play;
end;

{
  Classifica o código que o MediaPlayer1.Error guarda depois de um Open que
  falhou. Lista de exclusão, e não de inclusão: qualquer falha ao abrir um
  arquivo que existe significa que o player interno não dá conta dele, e na
  prática isso é falta de codec. Inclusive o MCIERR_INTERNAL (277), que é o que
  o MPEGVideo devolve quando não consegue montar o grafo de decodificação.

  Comparação um a um: os MCIERR_ passam de 255 e não cabem em conjunto Delphi
}
function TfmIndex.mciErroDeCodec(erro: DWORD): Boolean;
begin
  Result := (erro <> 0) and
            (erro <> MCIERR_FILE_NOT_FOUND) and
            (erro <> MCIERR_INVALID_FILE) and
            (erro <> MCIERR_OUT_OF_MEMORY);
end;

{
  O player interno usa MCI, que depende dos codecs instalados no Windows. Sem
  eles a mensagem do sistema ("Problema ao inicializar o MCI") não diz ao
  operador o que fazer. Retorna True se ele optou por ver as instruções.

  Cada Translate recebe uma linha só: o arquivo de idioma é nome=valor, e uma
  quebra de linha dentro da chave o corromperia.
}
function TfmIndex.avisaCodecAusente: Boolean;
var
  td: TTaskDialog;
  btSim, btPadrao: TTaskDialogButtonItem;
begin
  td := TTaskDialog.Create(nil);
  try
    td.Caption := TITULO;
    td.MainIcon := tdiWarning;
    td.Title := fIniciando.Translate('Não é possível executar este vídeo no player do programa: falta o codec necessário.');
    td.Text := fIniciando.Translate('Deseja abrir a página de download do K-Lite Codec Pack Full agora?');
    //Sem os botões padrão: os dois abaixo são os únicos caminhos
    td.CommonButtons := [];

    btSim := td.Buttons.Add as TTaskDialogButtonItem;
    btSim.Caption := fIniciando.Translate('Sim');
    btSim.ModalResult := mrYes;

    btPadrao := td.Buttons.Add as TTaskDialogButtonItem;
    btPadrao.Caption := fIniciando.Translate('Executar no player padrão');
    btPadrao.ModalResult := mrNo;

    td.Execute;
    //Qualquer coisa diferente de Sim cai no player padrão, que é o seguro
    Result := (td.ModalResult = mrYes);
  finally
    td.Free;
  end;

  if Result then
    ShellExecute(handle, nil, PChar(URL_CODECS), nil, nil, SW_MAXIMIZE);
end;

{ Opcoes > Suporte ao YouTube: baixa/atualiza o yt-dlp na pasta do
  LouvorJA (ver fmVideoOn.AtualizaSuporteYouTube e uAtualizaYtDlp) }
procedure TfmIndex.btSuporteYouTubeClick(Sender: TObject);
begin
  AtualizaSuporteYouTube;
end;

procedure TfmIndex.btInstalarCodecsClick(Sender: TObject);
begin
  ShellExecute(handle, nil, PChar(URL_CODECS), nil, nil, SW_MAXIMIZE);
end;

procedure TfmIndex.player(url: string;video: Boolean);
var
  mon: integer;
  erro: cardinal;
begin
  if (fPlayer <> nil) then
    fPlayer.Close;

  fechaPlayerBass;

  //Outro arquivo no lugar de um vídeo que toca no mpv (on-line ou local):
  //o vídeo para, senão seguiria tocando sem painel
  if (fVideoOn <> nil) and fVideoOn.Ativo then
    fVideoOn.Encerra;

  {$IFDEF UNIX}
  //Vídeo: o player interno (BASS) só decodifica áudio; toca no mpv
  if (video) then
  begin
    if (MediaPlayer1.DeviceID <> 0) then
      MediaPlayer1.Stop;
    MediaPlayer1.Close;
    MediaPlayer1.FileName := '';
    abreVideoLocal(url);
    Exit;
  end;
  {$ENDIF}

  if (video) then
  begin
      mon := strtoint(lerParam('Player', 'Monitor', '2'));
    mon := IndiceMonitor(mon);

    fIniciando.AppCreateForm(TfPlayer, fPlayer);

    if ckPlayerTelaCheia.Checked then
      fPlayer.BorderStyle := bsNone
    else
      fPlayer.BorderStyle := bsSizeable;
    //Nasce invisível e só aparece depois que o Open der certo: falhando, o
    //operador não chega a ver a tela cheia preta piscar antes do aviso. (O
    //fadeJanela(255) que vinha aqui, também no Delphi, mostrava a janela
    //antes do Open: ela aparecia, sumia e voltava.)
    fPlayer.Prepara;
    fPlayer.Show;

    fPlayer.Left := monitorInfo(mon).Left;
    fPlayer.Top := monitorInfo(mon).Top;
    fPlayer.Width := monitorInfo(mon).Width;
    fPlayer.Height := monitorInfo(mon).Height;

    fPlayer.Caption := ExtractFileName(url);
  end;

  if (not video) and SameText(ExtractFileExt(url), '.opus') then
  begin
    playerBass(url);
    Exit;
  end;

  try
    origemPlayer := 'MCI';
    pbPlayer.Position := 0;
    lblPlayer.Caption := 'Reproduzindo: '+ExtractFileName(url);
    pnlPlayer.Visible := True;
    //Áudio não usa a janela do player: fPlayer pode nem existir ainda (só é
    //criado ao abrir um vídeo) e ler fPlayer.Panel1 dava Access violation
    if (video) and (fPlayer <> nil) then
      MediaPlayer1.Display := fPlayer.Panel1
    else
      MediaPlayer1.Display := nil;
    MediaPlayer1.FileName := url;
    MediaPlayer1.Open;
    //Só depois do Open o MCI sabe informar as dimensões do vídeo
    if (fPlayer <> nil) then
      fPlayer.ajustaProporcao;
    MediaPlayer1.Play;

    //Só agora a janela aparece, já com o vídeo montado (fade por timer,
    //sem o laço com Sleep que travava a interface)
    if (video) and (fPlayer <> nil) then
      fPlayer.Aparece;

    btplPlay.Down := True;
    btplPause.Down := False;
    pbPlayer.Max := MediaPlayer1.Length;
    //Devolve o intervalo original: o vídeo online o aumenta enquanto usa o
    //mesmo timer
    DM.tmrPlayer.Interval := 1;
    DM.tmrPlayer.Enabled := True;
  except
    on E: Exception do
    begin
      //MediaPlayer1.Error guarda o código MCI bruto do Open que falhou (a
      //exceção só traz o texto já formatado). Lido antes de fechar, que é
      //quem poderia sobrescrever
      erro := DWORD(MediaPlayer1.Error);
      gravaLog('Falha no player interno ('+IntToStr(erro)+'): '+E.ClassName+': '+E.Message);

      //Fecha antes do diálogo: com um mon só, a janela do player está em
      //tela cheia e a caixa de mensagem ficaria atrás dela
      btplFecharClick(nil);

      if (E is EMCIDeviceError) and mciErroDeCodec(erro) then
      begin
        if not avisaCodecAusente then
          abrirArquivo(url,true);
      end
      else
      begin
        Application.MessageBox(PChar(
          fIniciando.Translate('Ocorreu um erro ao executar arquivo:')+' '+E.Message+#13#10+
          fIniciando.Translate('Pressione Ok para abrir o arquivo!')),
          TITULO,mb_ok+mb_iconerror);
        abrirArquivo(url,true);
      end;
    end;
  end;
end;

procedure TfmIndex.pnlFormatClose(Sender: TObject);
var
  ntag: integer;
begin
  ntag := TPanel(Sender).tag;
  if (ntag = 1) then
  begin
    pnlFormatBiblia.Visible := False;
    btFormatBiblia.Down := pnlFormatBiblia.Visible;
    ajustaTexto('BIBLIA');
  end
  else if (ntag = 2) then
  begin
    pnlFormatBibliaB.Visible := False;
    btFormatBibliaB.Down := pnlFormatBibliaB.Visible;
    ajustaTexto('BIBLIA_BUSCA');
  end
  else if (ntag = 3) then
  begin
    pnlFormatEscSB.Visible := False;
    btFormatEscSB.Down := pnlFormatEscSB.Visible;
    lmdEscSb.Top := 0;
    lmdEscSb.Left := 0;
    lmdEscSb.Width := pnlEscSB.Width;
    lmdEscSb.Height := round(pnlEscSB.Height / 2);
    lmdEscSbR.Top := round(pnlEscSB.Height / 2);
    lmdEscSbR.Left := 0;
    lmdEscSbR.Width := pnlEscSB.Width;
    lmdEscSbR.Height := round(pnlEscSB.Height / 2);
  end
  else if (ntag = 4) then
  begin
    pnlFormatSorteio.Visible := False;
    btFormatSorteio.Down := pnlFormatSorteio.Visible;
  end
  else if (ntag = 5) then
  begin
    pnlFormatCrono.Visible := False;
    btFormatCrono.Down := pnlFormatCrono.Visible;
  end
  else if (ntag = 7) then
  begin
    pnlFormatPainelD.Visible := False;
    btFormatPainelD.Down := pnlFormatPainelD.Visible;
  end
  else if (ntag = 9) then
  begin
    pnlFormatRelogio.Visible := False;
    btFormatRelogio.Down := pnlFormatRelogio.Visible;
  end;
end;

procedure TfmIndex.posicaoFundoClick(Sender: TObject);
begin
  gravaParam('Musicas', 'Imagem Fundo Posicao', IntToStr(fmIndex.posicaoFundo.ItemIndex+1))
end;

procedure TfmIndex.ppVideosOnPersoPopup(Sender: TObject);
begin
  if DM.cdsVideosOnPerso.Active = false then
  begin
    Abort;
    Exit;
  end;
  if DM.cdsVideosOnPerso.RecordCount <= 0 then
  begin
    Abort;
    Exit;
  end;
end;


procedure TfmIndex.btIniciarCronoClick(Sender: TObject);
begin
  if (Sender <> nil) and (not TSpeedButton(Sender).Enabled) then Exit;
  pnlCrono.DoubleBuffered := True;
  if btIniciarCrono.Caption = 'Iniciar' then
  begin
    if txtDecr.Enabled = true then
      txtDecrExit(Sender);
    tCrono := tCronoT;
    tCronoOld := Now;
    DM.tmrCrono.Enabled := True;
    btIniciarCrono.Caption := 'Pausar';
    btIniciarCrono.ImageIndex := 28;
    btIniciarCrono.Down := True;
  end
  else
  begin
    DM.tmrCrono.Enabled := False;
    btIniciarCrono.Caption := 'Iniciar';
    btIniciarCrono.ImageIndex := 20;
    btIniciarCrono.Down := False;
  end;
end;

procedure TfmIndex.btZerarCronoClick(Sender: TObject);
var
  hora: string;
begin
//  pnlCrono.DoubleBuffered := False;
  //Enabled é lido por método virtual: com Sender que não seja TControl (um TTimer,
  //por exemplo) o cast direto desvia para fora da VMT e gera access violation
  if (Sender is TControl) and (not TControl(Sender).Enabled) then Exit;
  DM.tmrCrono.Enabled := false;
  btIniciarCrono.Caption := 'Iniciar';
  btIniciarCrono.ImageIndex := 20;
  btIniciarCrono.Down := False;
  gCrono.Max := 1;
  gCrono.Position := 1;

  tCronoT := 0;
  if rbDirecao.ItemIndex = 0 then
  begin
    tCronoT := 0;
    lmdCrono.Caption := FormatDateTime(cbFormatoTempoCrono.Items[cbFormatoTempoCrono.ItemIndex], StrToTime('00:00:00'));
  end
  else
  begin
    hora := StringReplace(txtDecr.text, ' ', '0', [rfIgnoreCase, rfReplaceAll]);
    btIniciarCrono.Enabled := true;
    try
      tCronoT := strtotime(hora);
    except
      btIniciarCrono.Enabled := false;
    end;

    if btZerarCrono.Tag = 0 then
    begin
      try
        lmdCrono.Caption := FormatDateTime(cbFormatoTempoCrono.Items[cbFormatoTempoCrono.ItemIndex], StrToTime(hora));
      except
      end;
    end;
    btZerarCrono.Tag := 0;
  end;
  if fMonitorCronometro <> nil then
  begin
    fMonitorCronometro.lmdCrono.Caption := lmdCrono.Caption;
    fMonitorCronometro.gCrono.Max := gCrono.Max;
    fMonitorCronometro.gCrono.Position := gCrono.Position;
    fMonitorCronometro.pnlCrono.DoubleBuffered := pnlCrono.DoubleBuffered;
  end;
end;

procedure TfmIndex.buscaMusicas;
var
  valor: string;
  i: Integer;
  tabela: string;
  letra: string;
  opc_colet: string;
begin
  if carrega_opc then exit;
  if loadCol.Strings.Values['BUSCA:CARREGADO'] <> 'S' then Exit;
  if loadCol.Strings.Values['BUSCA:STATUS'] = 'I' then Exit;

  loadCol.Strings.Values['BUSCA:STATUS'] := 'I';

  pnlreBusca.Visible := False;
  valor := trim(txtBusca.Text);

  if (ckgFiltros.Checked[0] = False) and (ckgFiltros.Checked[1] = False) and (ckgFiltros.Checked[2] = False)
    then ckgFiltros.Checked[0] := True;

  if (ckgColetaneas.Checked[0] = False) and (ckgColetaneas.Checked[1] = False) and (ckgColetaneas.Checked[2] = False)
    then ckgColetaneas.Checked[0] := True;

  opc_colet := ',';
  if (ckgColetaneas.Checked[0] = True) then opc_colet := opc_colet + 'B,';
  if (ckgColetaneas.Checked[1] = True) then opc_colet := opc_colet + 'W,';
  if (ckgColetaneas.Checked[2] = True) then opc_colet := opc_colet + 'P,';

  if (trim(valor) = '')
    then pnlStatusBuscaMusicas0.caption := ''
    else pnlStatusBuscaMusicas0.caption := 'Buscando nome: ''' + valor + '''';


  DM.qrBUSCA.Close;
  DM.qrBUSCA.ParamByName('TIPO').AsString := opc_colet;
  DM.qrBUSCA.ParamByName('VALOR').AsString := termo_busca(valor);

  if (ckgFiltros.Checked[0]) then
    DM.qrBUSCA.ParamByName('OPC_NOME').AsString := 'S'
  else
    DM.qrBUSCA.ParamByName('OPC_NOME').AsString := 'N';

  if (ckgFiltros.Checked[1]) then
    DM.qrBUSCA.ParamByName('OPC_LETRA').AsString := 'S'
  else
    DM.qrBUSCA.ParamByName('OPC_LETRA').AsString := 'N';

  if (ckgFiltros.Checked[2]) then
    DM.qrBUSCA.ParamByName('OPC_ALBUM').AsString := 'S'
  else
    DM.qrBUSCA.ParamByName('OPC_ALBUM').AsString := 'N';

  if tabLetras.Tabs[tabLetras.TabIndex] <> 'Todas'  then
    DM.qrBUSCA.ParamByName('INICIAL').AsString := tabLetras.Tabs[tabLetras.TabIndex]
  else
    DM.qrBUSCA.ParamByName('INICIAL').AsString := '';

  DM.qrBUSCA.Open;

  pnlStatusBuscaMusicas1.Caption := qtItens(DM.qrBUSCA,'música encontrada','músicas encontradas','Nenhuma música encontrada');
  loadCol.Strings.Values['BUSCA:STATUS'] := '';



  if (DM.qrBUSCA.RecordCount = 1) then
  begin
    { Delphi: ckgColetaneas.ItemIndex = indice do ultimo checkbox clicado (-1 = nenhum).
      Port: FColetItemIndex, preenchido em ckgColetaneasItemClick. }
    if (FColetItemIndex = 0) or ((FColetItemIndex = 2) and (DM.qrBUSCA.fieldbyname('TIPO_WEB').AsString <> 'S') and (DM.qrBUSCA.fieldbyname('TIPO_PERSO').AsString <> 'S')) then
    begin
      reBusca.Lines.Clear;
      DM.qrLETRA.Close;
      DM.qrLETRA.ParamByName('MUSICA').Value := DM.qrBUSCA.fieldbyname('ID').AsInteger;
      DM.qrLETRA.Open;
      while not DM.qrLETRA.Eof do
      begin
        letra := '';
        if (DM.qrLETRA.fieldbyname('LETRA_AUX').AsString <> '') then
          letra := letra+'['+DM.qrLETRA.fieldbyname('LETRA_AUX').AsString+'] ';

        letra := letra+DM.qrLETRA.fieldbyname('LETRA').AsString;
        letra := StringReplace(letra, #13#10, ' ', [rfIgnoreCase, rfReplaceAll]);
        reBusca.Lines.Add(letra);

        DM.qrLETRA.Next;
      end;

      pnlreBusca.Height := DBGrid2.Height - pnlStatusBuscaMusicas.Height - 22;
      pnlreBusca.Top := 0;
      formataTexto(reBusca);
      pnlreBusca.Visible := true;
    end;
    { Port: a coluna Musica preenche a largura pelo AutoFillColumns da grade
    (SizePriority no .lfm), que desconta a barra de rolagem vertical e as
    linhas de grade. A conta do Delphi (Width - demais colunas) usava a
    largura externa e empurrava a ultima coluna para fora da area visivel. }
  end
  else
  begin
    pnlreBusca.Visible := False;
  end;
//  bsErroMusica.Visible := pnlreBusca.Visible;

  corCampoBusca(DM.qrBUSCA, txtBusca, DBGrid2);
  pnlStatusBuscaMusicas1.Caption := qtItens(DM.qrBUSCA,'música encontrada','músicas encontradas','Nenhuma música encontrada');;
  { Port: a coluna Musica preenche a largura pelo AutoFillColumns da grade
    (SizePriority no .lfm), que desconta a barra de rolagem vertical e as
    linhas de grade. A conta do Delphi (Width - demais colunas) usava a
    largura externa e empurrava a ultima coluna para fora da area visivel. }
  loadCol.Strings.Values['BUSCA:STATUS'] := '';

  DBGrid2CellClick(nil);
end;

procedure TfmIndex.btplFecharClick(Sender: TObject);
var
  eraYoutube, eraBass: Boolean;
begin
  eraYoutube := (origemPlayer = 'YOUTUBE');
  eraBass := (origemPlayer = 'BASS');
  origemPlayer := '';

  pnlPlayer.Visible := False;
  lblPlayer.Caption := '';
  DM.tmrPlayer.Enabled := False;
  LimpaTempoPlayer;
  pbPlayer.Position := 0;

  if eraYoutube then
  begin
    //A janela do vídeo online tem o próprio encerramento, que interrompe a
    //reprodução; o MediaPlayer1 não está envolvido. Também quando o mpv já
    //saiu sozinho (fim do vídeo, ESC na janela dele): libera o processo, a
    //thread leitora e o socket agora, e não só na próxima abertura
    if (fVideoOn <> nil) then
      fVideoOn.Encerra;
    // Fecha janelas de slides
    if (fMusica <> nil) then begin fMusica.Close; DescartaForm(fMusica); end;
    if (fMusicaOperador <> nil) then begin fMusicaOperador.Close; DescartaForm(fMusicaOperador); end;
    if (fMusicaRetorno <> nil) then begin fMusicaRetorno.Close; DescartaForm(fMusicaRetorno); end;
    Exit;
  end;

  if (eraBass) then
  begin
    fechaPlayerBass;
    // Fecha janelas de slides
    if (fMusica <> nil) then begin fMusica.Close; DescartaForm(fMusica); end;
    if (fMusicaOperador <> nil) then begin fMusicaOperador.Close; DescartaForm(fMusicaOperador); end;
    if (fMusicaRetorno <> nil) then begin fMusicaRetorno.Close; DescartaForm(fMusicaRetorno); end;
    Exit;
  end;

  //Stop exige o device aberto; sem a guarda ele levanta EMCIDeviceError sempre
  //que o Open falhou antes, o que polui o depurador a cada erro de codec
  if (MediaPlayer1.DeviceID <> 0) then
    MediaPlayer1.Stop;
  MediaPlayer1.Close;
  MediaPlayer1.FileName := '';

  if (fPlayer <> nil) and (fPlayer.Visible) then
    fPlayer.Close;

  // Fecha janelas de slides (fMusic, operador, retorno)
  if (fMusica <> nil) then begin fMusica.Close; DescartaForm(fMusica); end;
  if (fMusicaOperador <> nil) then begin fMusicaOperador.Close; DescartaForm(fMusicaOperador); end;
  if (fMusicaRetorno <> nil) then begin fMusicaRetorno.Close; DescartaForm(fMusicaRetorno); end;
end;

procedure TfmIndex.btplPauseClick(Sender: TObject);
begin
  if btplPause.Down <> True then
  begin
    btplPause.Down := True;
    Exit;
  end;

  if (origemPlayer = 'YOUTUBE') then
  begin
    if (fVideoOn <> nil) then
      fVideoOn.pausa;
  end
  else if (origemPlayer = 'BASS') then
  begin
    if (bass_player <> 0) then
      BASS_ChannelPause(bass_player);
  end
  else
    MediaPlayer1.Pause;

  btplPlay.Down := false;
end;

procedure TfmIndex.btplPlayClick(Sender: TObject);
begin
  if btplPlay.Down <> True then
  begin
    btplPlay.Down := True;
    Exit;
  end;

  if (origemPlayer = 'YOUTUBE') then
  begin
    if (fVideoOn <> nil) then
      fVideoOn.reproduz;
  end
  else if (origemPlayer = 'BASS') then
  begin
    if (bass_player <> 0) then
      BASS_ChannelPlay(bass_player, False);
  end
  else
    MediaPlayer1.Play;

  btplPause.Down := false;
end;

procedure TfmIndex.botoesFavoritos(acao: string);
begin
  btAddFav.Enabled := (acao = 'add');
  miAddFav.Enabled := (acao = 'add');

  btDelFav.Enabled := (acao = 'del');
  miDelFav.Enabled := (acao = 'del');
end;

procedure TfmIndex.bsAddTClick(Sender: TObject);
var
  t: integer;
begin
  if (Sender <> nil) and (not TSpeedButton(Sender).Enabled) then Exit;

  t := TComponent(Sender).Tag;
  paraAudioES;
  tEscSBCrono := IncMinute(tEscSBCrono,t);
  DM.tmrRelogioTimer(Sender);
end;

{ Com o tema escuro do sistema o Qt reaplica a paleta depois da criacao dos
  controles e apaga as cores fixas do .lfm (texto claro sobre fundo claro).
  Reatribuir a cor de cada controle da pagina restaura o aspecto fixo do Delphi. }
procedure TfmIndex.ReaplicaCoresFixas(W: TWinControl);
var
  i: Integer;
  c: TControl;
  orig: TCoresOrig;
  bg, fn: TColor;
begin
  for i := 0 to W.ControlCount - 1 do
  begin
    c := W.Controls[i];
    if not FCoresOrig.TryGetValue(Pointer(c), orig) then
    begin
      orig.Cor := c.Color;
      orig.CorFonte := c.Font.Color;
      FCoresOrig.Add(Pointer(c), orig);
    end;
    bg := orig.Cor;
    fn := orig.CorFonte;
    if FTemaEscuro then
    begin
      if (bg = clWhite) then
        bg := FComboBg
      else if (bg = clDefault) or (Lumi(bg) >= 200) then
        bg := FPgBg;
      if (fn = clDefault) or (Lumi(fn) < 128) then
        fn := FPgTexto;
    end;
    { atribuir de novo forca o Qt/LCL a reaplicar a cor (ver nota acima) }
    c.Font.Color := clRed;
    c.Font.Color := fn;
    if c is TWinControl then
    begin
      c.Color := clRed;
      c.Color := bg;
      ReaplicaCoresFixas(TWinControl(c));
    end;
  end;
end;

procedure TfmIndex.bsAppMenu1ChangePage(Sender: TObject);
begin
  if bsAppMenu1.ActivePage <> nil then
    ReaplicaCoresFixas(bsAppMenu1.ActivePage);
  bsAppMenu1Items1Click(Sender);
end;

procedure TfmIndex.bsAppMenu1Click(Sender: TObject);
begin
  bsAppMenu1Items1Click(Sender);
end;

procedure TfmIndex.bsAppMenu1Items10Click(Sender: TObject);
begin
  DM.tmrSair.Enabled := True;
end;

{ Grades de cartoes (Infantis/Doxologia): recalcula colunas e linhas quando o
  tamanho muda, como o Delphi faz ao abrir a aba (ClientWidth/ClientHeight). }
procedure TfmIndex.gradeCartoesResize(Sender: TObject);
var
  g: TDBCardGrid;
begin
  g := TDBCardGrid(Sender);
  if (g.ClientWidth <= 0) or (g.ClientHeight <= 0) then Exit;
  if g = dbctrlMusicasInfantis then
  begin
    g.RowCount := Trunc(g.ClientHeight / 60);
    g.ColCount := Trunc(g.ClientWidth / 350);
  end
  else if g = dbctrlDoxologiaMusicas then
  begin
    g.RowCount := Trunc(g.ClientHeight / 60);
    g.ColCount := Trunc(g.ClientWidth / 350);
  end;
end;

{ Icones dos cartoes de musica (Infantis e Doxologia): o Delphi usa
  TbsPngImageView com ImageIndex da lista ico_24x24; no port os TImage recebem
  a imagem dessa lista ao abrir a aba. }
procedure TfmIndex.CarregaIconesCartoes;
const
  ICONES: array[0..11] of record nome: string; idx: Integer; end = (
    (nome: 'bsPngImageView6'; idx: 76), (nome: 'bsPngImageView7'; idx: 77),
    (nome: 'bsPngImageView8'; idx: 75), (nome: 'bsPngImageView9'; idx: 63),
    (nome: 'bsPngImageView10'; idx: 82), (nome: 'bsPngImageView12'; idx: 35),
    (nome: 'bsPngImageView5'; idx: 76), (nome: 'bsPngImageView14'; idx: 82),
    (nome: 'bsPngImageView15'; idx: 77), (nome: 'bsPngImageView16'; idx: 75),
    (nome: 'bsPngImageView17'; idx: 35), (nome: 'bsPngImageView18'; idx: 63));
var
  i: Integer;
  img: TImage;
  bmp: TBitmap;
begin
  for i := 0 to High(ICONES) do
  begin
    img := TImage(FindComponent(ICONES[i].nome));
    if img = nil then Continue;
    bmp := TBitmap.Create;
    try
      DM.ico_24x24.GetBitmap(ICONES[i].idx, bmp);
      img.Picture.Assign(bmp);
    finally
      bmp.Free;
    end;
  end;
end;

procedure TfmIndex.AjustaPaginaSobre;
begin
  { Delphi: gpSobre é TGridPanel com 2 colunas de 50%; aqui as duas caixas de
    rolagem dividem o painel pela largura (senão ambas ocupam tudo). }
  gpSobre.Align := alClient;
  gpSobre.OnResize := @gpSobreResize;
  ScrollBox1.Align := alLeft;
  ScrollBox5.Align := alClient;
  gpSobreResize(gpSobre);
end;

procedure TfmIndex.gpSobreResize(Sender: TObject);
begin
  { Colunas iguais, como nas capturas do Delphi (cada uma ~50% do painel). }
  ScrollBox1.Width := gpSobre.ClientWidth div 2;
end;

procedure TfmIndex.bsAppMenu1Items1Click(Sender: TObject);
begin
  AjustaPaginaSobre;
  carrega_monitores();
end;

procedure TfmIndex.bsAppMenu1Items3Click(Sender: TObject);
begin
//  fIniciando.AppCreateForm(TfTransmitir, fTransmitir);
  fTransmitir.Show;
end;

procedure TfmIndex.bsAppMenu1Items6Click(Sender: TObject);
var
  url: string;
begin
  url := fmIndex.param.Strings.Values['form'+fIniciando.LANG];
  if (url = '') then
    Application.MessageBox(PChar('Não foi possível acessar o formulário de contato! Acesse o formulário em https://louovorja.com.br!'), fmIndex.TITULO, mb_ok + mb_iconinformation)
  else
    ShellExecute(handle, nil, PChar(url), nil, nil, SW_MAXIMIZE);
//  fIniciando.AppCreateForm(TfEnviaMensagem, fEnviaMensagem);
//  fEnviaMensagem.edAssunto.Text := '';
//  fEnviaMensagem.param := 'FEEDBACK';
//  fEnviaMensagem.mmMensagem.Text := '';
//  fEnviaMensagem.ShowModal;
end;

procedure TfmIndex.bsAppMenu1Items7Click(Sender: TObject);
var
  Flags: Cardinal;
begin
  if not (InternetGetConnectedState(@Flags, 0)) then
  begin
    application.messagebox(PChar('Não foi possível conectar à internet! Verifique sua conexão e tente novamente.'), fmIndex.TITULO, MB_OK + mb_iconerror);
    Exit;
  end;

  { Port: o progressDialog agora e uma janela de verdade (era vazio).
    - Aguarda no lugar de Sleep + ProcessMessages: a janela pinta e anda,
      sem atender clique nem tecla no meio (sem reentrar neste menu).
    - A busca na rede (carregaParams) roda com a janela aberta, numa thread
      auxiliar do uHttpClient; a barra segue os bytes, como no OnWork do
      Indy no Delphi.
    - A janela fecha ANTES do verVersao: ele pode abrir "Nova Versao" e
      perguntas modais, e uma janela "manter acima" ficaria por cima delas.
      O try/finally garante o fechamento mesmo com erro no meio. }
  DM.progressDialog.Caption := 'Coletânea JA';
  DM.progressDialog.LabelCaption := 'Procurando atualizações... aguarde...';
  DM.progressDialog.Value := 0;
  DM.progressDialog.MaxValue := 2;
  DM.progressDialog.Execute;
  try
    DM.progressDialog.Aguarda(1000);

    DM.progressDialog.Value := 1;

    gravaParam('Config', 'UltimaConexao', '-');
    carregaParams;
    { Port Linux: a versao do programa vem dos Releases do GitHub (no Windows
      o procedimento nao faz nada). Fica dentro da janela de progresso, assim
      a espera da rede nao trava a interface. }
    ConsultaVersaoLinux;

    DM.progressDialog.MaxValue := 1;
    DM.progressDialog.Value := DM.progressDialog.MaxValue;
    DM.progressDialog.Aguarda(300);
  finally
    DM.progressDialog.Close;
  end;

  if verVersao() = false then
  begin
    if fRelErro <> '' then
      application.messagebox(PChar('Não foi possível verificar as novas versões do programa no GitHub. Verifique sua conexão e tente novamente.'), fmIndex.TITULO, MB_OK + mb_iconwarning)
    else
      application.messagebox(PChar('Não foram encontradas novas versões do programa!'), fmIndex.TITULO, MB_OK + mb_iconinformation);
  end;


end;

{==== Menu do programa (port do bsAppMenu1: TbsAppMenu) ========================
  No Delphi o TbsAppMenu (bsRibbon.pas) e um controle proprietario que pinta
  os itens da coluna esquerda (colecao Items) e hospeda as paginas
  (TbsAppMenuPage = amp*) a direita; ao abrir faz Parent := Form e cobre o
  form inteiro (GetPageBoundsRect: coluna 150px, pagina em
  (152,25,W-177,H-50) = margens de 25px, PageOffset=2). Aqui a coluna sao 11
  TPanels em runtime (CriaAppMenuItens) e as paginas continuam as TTabSheet
  amp* dentro de bsAppMenu1 (TPageControl com TabVisible=False em todas).
  Cores retiradas da skin Office2016_Blue extraida (appmenu.bmp +
  PageItemRects): coluna/fundo #29569B, item hover/acao #15458C,
  item de pagina ativa #3E6DB5, pagina #F1F1F1. }
const
  AppMenuItemCaptions: array[0..10] of string = (
    'DESENVOLVEDOR', 'Sobre...', 'Opções', 'Transmitir', 'Importar/Exportar',
    'Sincronizar Arquivos', 'Enviar Feedback', 'Procurar Atualizações',
    'Ativar/Desativar Álbuns', 'Faça sua Doação', 'Sair');
  AppMenuItemPaginas: array[0..10] of string = (
    'ampDesenvolvedor', 'ampAbout', 'ampOpcoes', '', 'ampImpExp',
    'ampSincroniza', '', '', 'ampAtivDesAlbum', 'ampDoe', '');

procedure TfmIndex.CriaAppMenuItens;
var
  i: Integer;
  lbl: TLabel;
begin
  FAppMenuItem := -1;
  for i := 0 to 10 do
  begin
    if AppMenuItemPaginas[i] <> '' then
      FAppMenuPaginas[i] := TTabSheet(FindComponent(AppMenuItemPaginas[i]))
    else
      FAppMenuPaginas[i] := nil;

    FAppMenuItens[i] := TPanel.Create(Self);
    with FAppMenuItens[i] do
    begin
      Parent := pnlAppMenuColuna;
      SetBounds(0, 47 + 35 * i, 150, 35);
      BevelOuter := bvNone;
      BorderStyle := bsNone;
      Caption := '';
      Color := 10180137;
      ParentColor := False;
      Tag := i;
      OnClick := @btAppMenuItemClick;
      OnMouseEnter := @btAppMenuItemEnter;
      OnMouseLeave := @btAppMenuItemLeave;
    end;

    lbl := TLabel.Create(Self);
    with lbl do
    begin
      Parent := FAppMenuItens[i];
      SetBounds(20, 0, 130, 35);
      { sem AutoSize=False o TLabel do LCL encolhe para a altura do texto e
        fica no topo do item: o Layout=tlCenter nao tinha efeito e o texto
        aparecia colado no alto da faixa de realce }
      AutoSize := False;
      Caption := AppMenuItemCaptions[i];
      Layout := tlCenter;
      Transparent := True;
      ParentFont := False;
      Font.Name := 'Tahoma';
      Font.Height := -13;
      Font.Color := clWhite;
      Tag := i;
      OnClick := @btAppMenuItemClick;
      OnMouseEnter := @btAppMenuItemEnter;
      OnMouseLeave := @btAppMenuItemLeave;
    end;
    FAppMenuLbls[i] := lbl;
  end;
end;

{ Coluna do menu do programa.
  - Largura: a do Delphi (150) era fixa e o rotulo tinha 130 px a partir de
    x=20; "Ativar/Desativar Albuns" nao cabia com a fonte do Qt. Agora a
    coluna mede o texto mais longo (mesma fonte dos rotulos) e soma as
    margens (20 a esquerda, 24 a direita).
  - Os itens ficam na mesma posicao do Delphi (47 + 35*i); o texto de cada
    um fica centralizado na altura do item (ver AutoSize em
    CriaAppMenuItens).
  - As paginas (bsAppMenu1) comecam logo depois da coluna (antes 152 fixo),
    com as mesmas margens de 25 px do Delphi. }
procedure TfmIndex.OrganizaAppMenu;
const
  ALT_ITEM = 35;
  MARGEM_ESQ = 20;
  MARGEM_DIR = 24;
var
  i, larg, maior, y: Integer;
  bmp: TBitmap;
begin
  if FAppMenuItens[1] = nil then Exit;

  maior := 0;
  bmp := TBitmap.Create;
  try
    bmp.Canvas.Font.Assign(FAppMenuLbls[1].Font);
    for i := 0 to 10 do
      if FAppMenuLbls[i] <> nil then
        maior := Max(maior, bmp.Canvas.TextWidth(FAppMenuLbls[i].Caption));
  finally
    bmp.Free;
  end;
  larg := Max(150, MARGEM_ESQ + maior + MARGEM_DIR);
  if pnlAppMenuColuna.Width <> larg then
    pnlAppMenuColuna.Width := larg;

  { como no TbsAppMenu do Delphi, item oculto nao ocupa lugar: sem o modo
    Desenvolvedor (item 0), "Sobre..." fica no alto (47), e nao 35 px abaixo }
  y := 47;
  for i := 0 to 10 do
    if FAppMenuItens[i] <> nil then
    begin
      FAppMenuItens[i].SetBounds(0, y, larg, ALT_ITEM);
      FAppMenuLbls[i].SetBounds(MARGEM_ESQ, 0, larg - MARGEM_ESQ, ALT_ITEM);
      if FAppMenuItens[i].Visible then
        Inc(y, ALT_ITEM);
    end;

  bsAppMenu1.SetBounds(larg + 2, 25, ClientWidth - larg - 27, ClientHeight - 50);
end;

procedure TfmIndex.AplicaCorAppMenuItem(idx: Integer);
var
  c: TColor;
begin
  if (idx < 0) or (idx > 10) or (FAppMenuItens[idx] = nil) then Exit;
  { DrawItem do Delphi: item com pagina selecionado usa PageItemActiveRect
    (cor_sel do tema); item de acao selecionado usa cor_escura; os demais, cor }
  if idx = FAppMenuItem then
    if FAppMenuPaginas[idx] <> nil then c := FTemaCorSel else c := FTemaCorEsc
  else
    c := FTemaCor;
  FAppMenuItens[idx].Color := c;
  if FAppMenuLbls[idx] <> nil then
    FAppMenuLbls[idx].Font.Color := ContrasteComFundo(c);
end;

procedure TfmIndex.SelecionaAppMenuItem(idx: Integer);
var
  i: Integer;
begin
  if (idx < 0) or (idx > 10) then Exit;
  FAppMenuItem := idx;
  for i := 0 to 10 do
    AplicaCorAppMenuItem(i);
  if (FAppMenuPaginas[idx] <> nil) and
     (bsAppMenu1.ActivePage <> FAppMenuPaginas[idx]) then
    bsAppMenu1.ActivePage := FAppMenuPaginas[idx];
  { No Delphi a troca de pagina dispara bsAppMenu1ChangePage, que reaplica
    as cores e recarrega os monitores (bsAppMenu1Items1Click ->
    carrega_monitores). No LCL o OnChange do TPageControl so dispara quando o
    usuario troca a aba, nunca com ActivePage por codigo: a grade "Monitores"
    de Opcoes ficava vazia ate clicar em "Identificar Monitores". Chama aqui,
    a cada item, como o Delphi. }
  if FAppMenuPaginas[idx] <> nil then
    bsAppMenu1ChangePage(bsAppMenu1);
  { campos numericos das Opcoes na largura do layout (Kvantum) }
  SpinsNaLarguraDoLayout(pnlAppMenu);
  { Opcoes > Fundo personalizado > Posicao: icones 92 a 100 da lista, como no
    ItemsEx do .dfm (so com o combo ja criado; ver ckSlideImgFormatPersoClick) }
  IconesPosicaoImagem(pnlAppMenu, DM.ico_16x16, 92);
end;

function TfmIndex.ItemIndexDaPaginaAtiva: Integer;
var
  i: Integer;
begin
  Result := -1;
  for i := 0 to 10 do
    if (FAppMenuPaginas[i] <> nil) and
       (FAppMenuPaginas[i] = bsAppMenu1.ActivePage) then
      Exit(i);
end;

procedure TfmIndex.MostraAppMenu(itemIndex: Integer);
begin
  if not bsRibbon1.Visible then Exit;
  if itemIndex < 0 then
    itemIndex := ItemIndexDaPaginaAtiva;
  { ShowAppMenu do Delphi cobre o form inteiro (a skin tem BackButtonRect) }
  pnlAppMenu.SetBounds(0, 0, ClientWidth, ClientHeight);
  OrganizaAppMenu;
  if not pnlAppMenu.Visible then
    FAbaRibbonAntesMenu := bsRibbon1.ActivePage;
  pnlAppMenu.Visible := True;
  pnlAppMenu.BringToFront;
  if FPnlIconeMenu <> nil then
  begin
    { escondido sob o mouse, nao recebe o "saiu": apaga o realce aqui }
    FPnlIconeMenu.Tag := 0;
    FPnlIconeMenu.Visible := False;
  end;
  { atalhos do ribbon (Busca Rapida, Abas...) ficam na faixa das abas, fora do
    overlay; com o menu aberto eles somem, como no Delphi (cobertos pelo menu) }
  pnlQuickBtns.Visible := False;
  { FindNextItem: se o ItemIndex atual esta oculto (ex.: DESENVOLVEDOR
    escondido em desenvolvedor(false)), avanca ate o proximo visivel }
  while (itemIndex <= 10) and (FAppMenuItens[itemIndex] <> nil) and
        (not FAppMenuItens[itemIndex].Visible) do
    Inc(itemIndex);
  if itemIndex > 10 then
    itemIndex := 1;
  SelecionaAppMenuItem(itemIndex);
end;

procedure TfmIndex.EscondeAppMenu;
begin
  { equivalente a TbsAppMenu.HideAppMenu (sem Items.OnClick - quem abre por
    item e o proprio btAppMenuItemClick, que ja trata o clique) }
  pnlAppMenu.Visible := False;
  { ao voltar do menu, o ribbon fica onde estava; sem aba de conteudo aberta,
    sempre Coletaneas (como ao fechar todas as abas). Garante a regra mesmo
    que algo troque a aba do ribbon com o menu aberto. }
  if not PageControl1.Visible then
  begin
    if bsRibbon1.ActivePage <> bsColetaneas then
      PaginaMenuAtiva(bsColetaneas);
  end
  else if (FAbaRibbonAntesMenu <> nil) and
          (bsRibbon1.ActivePage <> FAbaRibbonAntesMenu) then
    PaginaMenuAtiva(FAbaRibbonAntesMenu, PageControl1.ActivePage);
  FAbaRibbonAntesMenu := nil;
  if FPnlSetaVoltar <> nil then
    FPnlSetaVoltar.Tag := 0;  { idem: a seta some sob o mouse }
  pnlQuickBtns.Visible := True;
  if FPnlIconeMenu <> nil then
    FPnlIconeMenu.Visible := True;
end;

procedure TfmIndex.DumpAppButtonInfo(const etiq: string);
var
  c, probe: TControl;
  pc: TWinControl;
  i: Integer;
  sp: TPoint;
begin
  if GetEnvironmentVariable('LOUVORJA_DEBUGZ') <> '1' then Exit;
  WriteLn('DBZ[', etiq, '] btn vis=', Ord(btAppMenu.Visible),
          ' ena=', Ord(btAppMenu.Enabled),
          ' bounds=', btAppMenu.Left, ',', btAppMenu.Top, ',',
          btAppMenu.Width, 'x', btAppMenu.Height,
          ' showcap=', Ord(btAppMenu.ShowCaption),
          ' transp=', Ord(btAppMenu.Transparent),
          ' flat=', Ord(btAppMenu.Flat));
  sp := btAppMenu.ClientToScreen(Point(0, 0));
  WriteLn('DBZ[', etiq, '] btn screen=', sp.X, ',', sp.Y);
  c := btAppMenu;
  while c <> nil do
  begin
    WriteLn('DBZ[', etiq, '] anc ', c.Name, '(', c.ClassName, ') L=', c.Left,
            ' T=', c.Top, ' W=', c.Width, ' H=', c.Height,
            ' vis=', Ord(c.Visible), ' color=', TColor(c.Color));
    c := c.Parent;
  end;
  pc := btAppMenu.Parent as TWinControl;
  if pc <> nil then
  begin
    WriteLn('DBZ[', etiq, '] pai=', pc.Name, ' idx=', pc.GetControlIndex(btAppMenu),
            ' n=', pc.ControlCount);
    for i := 0 to pc.ControlCount - 1 do
    begin
      c := pc.Controls[i];
      WriteLn('DBZ[', etiq, ']   filho[', i, '] ', c.Name, '(', c.ClassName,
              ') L=', c.Left, ' T=', c.Top, ' W=', c.Width, ' H=', c.Height,
              ' vis=', Ord(c.Visible));
    end;
    probe := pc.ControlAtPos(Point(btAppMenu.Left + 5, btAppMenu.Top + 5), True);
    if probe <> nil then
      WriteLn('DBZ[', etiq, '] probe-pai=', probe.Name, '(', probe.ClassName, ')')
    else
      WriteLn('DBZ[', etiq, '] probe-pai=nil');
  end;
  { caminho do controle 'topmost' no ponto do botao }
  c := Self;
  Write('DBZ[', etiq, '] probe-root:');
  while c is TWinControl do
  begin
    probe := TWinControl(c).ControlAtPos(
      TWinControl(c).ScreenToClient(Point(sp.X + 5, sp.Y + 5)), True);
    if probe = nil then Break;
    Write(' >', probe.Name);
    c := probe;
  end;
  WriteLn;
end;

{ fundo do botao do menu/voltar: com o mouse em cima (Tag = 1), o mesmo
  realce das abas do ribbon (TfmFaixaAbas: 18% de branco sobre a faixa) }
function CorBotaoMenu(pnl: TPanel): TColor;
begin
  if pnl.Tag = 1 then
    Result := MisturaCor(pnl.Color, clWhite, 18)
  else
    Result := pnl.Color;
end;

{ Icones do menu desenhados em um painel (sem estados de mouse do TSpeedButton,
  que pintavam um quadrado claro ao ser pressionado ou sobrevoado). O realce
  do mouse e o das abas do ribbon (CorBotaoMenu). }
procedure TfmIndex.PintaIconeMenu(Sender: TObject);
var
  x, y: Integer;
  pnl: TPanel;
begin
  pnl := TPanel(Sender);
  pnl.Canvas.Brush.Color := CorBotaoMenu(pnl);
  pnl.Canvas.FillRect(pnl.ClientRect);
  pnl.Canvas.Brush.Style := bsSolid;
  pnl.Canvas.Brush.Color := clWhite;
  pnl.Canvas.Pen.Style := psClear;
  for y := 0 to 2 do
    for x := 0 to 2 do
      pnl.Canvas.Rectangle(12 + x * 6, 8 + y * 6, 12 + x * 6 + 4, 8 + y * 6 + 4);
end;

procedure TfmIndex.PintaSetaVoltar(Sender: TObject);
var
  pnl: TPanel;
begin
  pnl := TPanel(Sender);
  pnl.Canvas.Brush.Color := pnl.Color;
  pnl.Canvas.FillRect(pnl.ClientRect);
  { realce so dentro do circulo da seta (o glifo 35x35 e o proprio anel):
    o quadrado inteiro clareado ficava sobrando em volta e embaixo dele }
  if pnl.Tag = 1 then
  begin
    pnl.Canvas.Brush.Color := CorBotaoMenu(pnl);
    pnl.Canvas.Pen.Style := psClear;
    pnl.Canvas.Ellipse(1, 1, 35, 35);
    pnl.Canvas.Pen.Style := psSolid;
  end;
  { usa o mesmo glifo (imagem) que o botao original tinha: fica igual ao icone
    original, sem o serrilhado de desenhar linhas por codigo }
  if (btAppMenuVoltar <> nil) and (btAppMenuVoltar.Glyph <> nil) and
     (not btAppMenuVoltar.Glyph.Empty) then
    pnl.Canvas.Draw(0, 0, btAppMenuVoltar.Glyph);
end;

procedure TfmIndex.CliqueIconeMenu(Sender: TObject);
begin
  btAppMenuClick(btAppMenu);
end;

procedure TfmIndex.CliqueSetaVoltar(Sender: TObject);
begin
  btAppMenuVoltarClick(btAppMenuVoltar);
end;

procedure TfmIndex.RealceBotaoMenuEntra(Sender: TObject);
begin
  if TPanel(Sender).Tag = 1 then Exit;
  TPanel(Sender).Tag := 1;
  TPanel(Sender).Invalidate;
end;

procedure TfmIndex.RealceBotaoMenuSai(Sender: TObject);
begin
  if TPanel(Sender).Tag = 0 then Exit;
  TPanel(Sender).Tag := 0;
  TPanel(Sender).Invalidate;
end;

{ Cria (uma vez) os paineis que substituem visualmente os dois botoes e os
  posiciona sobre eles. Os botoes originais ficam invisiveis. }
procedure TfmIndex.GarantePaineisMenu;
begin
  if (btAppMenu <> nil) and (FPnlIconeMenu = nil) and (btAppMenu.Parent <> nil) then
  begin
    FPnlIconeMenu := TPanel.Create(Self);
    FPnlIconeMenu.Parent := btAppMenu.Parent;
    FPnlIconeMenu.BevelOuter := bvNone;
    FPnlIconeMenu.Caption := '';
    FPnlIconeMenu.OnPaint := @PintaIconeMenu;
    FPnlIconeMenu.OnClick := @CliqueIconeMenu;
    FPnlIconeMenu.OnMouseEnter := @RealceBotaoMenuEntra;
    FPnlIconeMenu.OnMouseLeave := @RealceBotaoMenuSai;
    FPnlIconeMenu.Cursor := crHandPoint;
  end;
  if FPnlIconeMenu <> nil then
  begin
    FPnlIconeMenu.Color := FAbaFundo;
    FPnlIconeMenu.SetBounds(btAppMenu.Left, btAppMenu.Top, btAppMenu.Width, btAppMenu.Height);
    FPnlIconeMenu.Visible := not ((pnlAppMenu <> nil) and pnlAppMenu.Visible);
    FPnlIconeMenu.BringToFront;
    FPnlIconeMenu.Invalidate;
    btAppMenu.Visible := False;
  end;

  if (btAppMenuVoltar <> nil) and (FPnlSetaVoltar = nil) and (btAppMenuVoltar.Parent <> nil) then
  begin
    FPnlSetaVoltar := TPanel.Create(Self);
    FPnlSetaVoltar.Parent := btAppMenuVoltar.Parent;
    FPnlSetaVoltar.BevelOuter := bvNone;
    FPnlSetaVoltar.Caption := '';
    FPnlSetaVoltar.OnPaint := @PintaSetaVoltar;
    FPnlSetaVoltar.OnClick := @CliqueSetaVoltar;
    FPnlSetaVoltar.OnMouseEnter := @RealceBotaoMenuEntra;
    FPnlSetaVoltar.OnMouseLeave := @RealceBotaoMenuSai;
    FPnlSetaVoltar.Cursor := crHandPoint;
    { o glifo traz o azul do Delphi (29569B) como fundo: transparente (cor do
      canto), o realce e a cor do tema aparecem em volta da seta }
    if (btAppMenuVoltar.Glyph <> nil) and not btAppMenuVoltar.Glyph.Empty then
    begin
      btAppMenuVoltar.Glyph.TransparentMode := tmAuto;
      btAppMenuVoltar.Glyph.Transparent := True;
    end;
  end;
  if FPnlSetaVoltar <> nil then
  begin
    FPnlSetaVoltar.Color := btAppMenuVoltar.Parent.Color;
    FPnlSetaVoltar.SetBounds(btAppMenuVoltar.Left, btAppMenuVoltar.Top, btAppMenuVoltar.Width, btAppMenuVoltar.Height);
    FPnlSetaVoltar.Visible := True;
    FPnlSetaVoltar.BringToFront;
    FPnlSetaVoltar.Invalidate;
    btAppMenuVoltar.Visible := False;
  end;
end;

{ O overlay do menu cobre os botoes: o MouseUp do clique cai nele, e o
  TSpeedButton fica no estado "pressionado". Desabilitar e reabilitar devolve o
  botao ao estado normal. }
procedure ReiniciaEstadoBotao(b: TSpeedButton);
begin
  if b = nil then Exit;
  b.Enabled := False;
  b.Enabled := True;
  b.Invalidate;
end;

procedure TfmIndex.btAppMenuClick(Sender: TObject);
begin
  if pnlAppMenu.Visible then
    EscondeAppMenu
  else
    MostraAppMenu(-1);
  ReiniciaEstadoBotao(btAppMenu);
end;

procedure TfmIndex.btAppMenuVoltarClick(Sender: TObject);
begin
  EscondeAppMenu;
  ReiniciaEstadoBotao(btAppMenuVoltar);
  ReiniciaEstadoBotao(btAppMenu);
end;

procedure TfmIndex.btAppMenuItemClick(Sender: TObject);
var
  idx: Integer;
begin
  if Sender is TControl then
    idx := TControl(Sender).Tag
  else
    Exit;
  if (idx < 0) or (idx > 10) then Exit;
  if FAppMenuPaginas[idx] <> nil then
    { item com pagina: seleciona e mantem o menu aberto (Delphi ShowAppMenu
      em SetItemIndex) }
    SelecionaAppMenuItem(idx)
  else
  begin
    { item de acao: esconde o menu antes do handler, como
      TbsRibbon.HideAppMenu que dispara Items.OnClick ao fechar }
    EscondeAppMenu;
    case idx of
      3: bsAppMenu1Items3Click(Sender);
      6: bsAppMenu1Items6Click(Sender);
      7: bsAppMenu1Items7Click(Sender);
      10: bsAppMenu1Items10Click(Sender);
    end;
  end;
end;

procedure TfmIndex.btAppMenuItemEnter(Sender: TObject);
var
  idx: Integer;
begin
  idx := TControl(Sender).Tag;
  if (idx >= 0) and (idx <= 10) and (FAppMenuItens[idx] <> nil) and
     (idx <> FAppMenuItem) then
    FAppMenuItens[idx].Color := FTemaCorEsc;  { hover: cor escura do tema }
end;

procedure TfmIndex.btAppMenuItemLeave(Sender: TObject);
var
  idx: Integer;
  p: TPoint;
begin
  idx := TControl(Sender).Tag;
  if (idx < 0) or (idx > 10) or (FAppMenuItens[idx] = nil) then Exit;
  { label <-> faixa vazia do painel: continua sobre o item, mantem hover }
  p := FAppMenuItens[idx].ScreenToClient(Mouse.CursorPos);
  if (p.X >= 0) and (p.X < FAppMenuItens[idx].Width) and
     (p.Y >= 0) and (p.Y < FAppMenuItens[idx].Height) then
    Exit;
  if idx <> FAppMenuItem then
    FAppMenuItens[idx].Color := FTemaCor;
end;

procedure TfmIndex.bsknbtn1Click(Sender: TObject);
begin
  ShellExecute(0, 'open', PChar('https://louvorja.com.br/doacao/'), nil, nil, SW_SHOWNORMAL);
end;

procedure TfmIndex.bsPngImageView11Click(Sender: TObject);
begin
  if (DM.cdsItensAgendados.FieldByName('ID').AsString = '') then
  begin
    MonthCalendar1DblClick(MonthCalendar1);
    Exit;
  end;

  fIniciando.AppCreateForm(TfItensAgendados, fItensAgendados);
  fItensAgendados.id := DM.cdsItensAgendados.FieldByName('ID').AsString;
  fItensAgendados.tipo := 'ITEM';
  fItensAgendados.ShowModal;
  loadCol.Strings.Values['LITURGIA'] := '';
end;

procedure TfmIndex.bsPngImageView13Click(Sender: TObject);
begin
  if (DM.cdsCategoriasItensAgendados.FieldByName('ID').AsString = '') then
  begin
    btAddCategoriaAgendadosClick(Sender);
    Exit;
  end;

  fIniciando.AppCreateForm(TfItensAgendados, fItensAgendados);
  fItensAgendados.id := DM.cdsCategoriasItensAgendados.FieldByName('ID').AsString;
  fItensAgendados.tipo := 'CATEGORIA';
  fItensAgendados.ShowModal;
  loadCol.Strings.Values['LITURGIA'] := '';
end;

procedure TfmIndex.bsPopupMenuFavoritosPopup(Sender: TObject);
begin
  if not FFavoritosCarregados then
    fmIndex.carregaFavoritos;
end;

procedure TfmIndex.bsRibbon1Buttons0Click(Sender: TObject);
begin
  if (fBuscaMusica <> nil) and (fBuscaMusica.Visible) and (fBuscaMusica.Active)
    then exit;

  fIniciando.AppCreateForm(TfBuscaMusica, fBuscaMusica);
  fBuscaMusica.ShowModal;
  if (fBuscaMusica.id) > 0
    then abreLetraMusica('BD','',fBuscaMusica.id,true);
end;

procedure TfmIndex.bsRibbon1Buttons3Click(Sender: TObject);
var
  url: string;
begin
  url := fmIndex.param.Strings.Values['form'+fIniciando.LANG];
  if (url = '') then
    Application.MessageBox(PChar('Não foi possível acessar o formulário de contato! Acesse o formulário em https://louovorja.com.br!'), fmIndex.TITULO, mb_ok + mb_iconinformation)
  else
    ShellExecute(handle, nil, PChar(url), nil, nil, SW_MAXIMIZE);
end;

procedure TfmIndex.bsRibbon1Buttons4Click(Sender: TObject);
begin
  { Delphi: bsRibbon1.AppMenu.ItemIndex := 1; if not Visible then ShowAppMenu }
  if pnlAppMenu.Visible then
    SelecionaAppMenuItem(1)
  else
    MostraAppMenu(1);
end;

procedure TfmIndex.bsRibbon1Buttons5Click(Sender: TObject);
begin
  if (fHelp <> nil) and (fHelp.Visible) then
  begin
    fHelp.Close;
    fmIndex.Refresh;
  end;

  fIniciando.AppCreateForm(TfHelp, fHelp);
  if (Screen.ActiveForm.Name <> 'fmIndex') then
    fHelp.tabPage := Screen.ActiveForm.Name
  else if PageControl1.Visible then
    fHelp.tabPage := PageControl1.ActivePage.Name
  else
    fHelp.tabPage := '';
  fHelp.Recarregar;
  fHelp.ShowModal;
end;

{ Quick access buttons do ribbon (port dos 6 itens de bsRibbon1.Buttons, que
  so existiam no TbsRibbon). No Delphi o TbsRibbon.MouseDown abria
  Buttons(i).PopupMenu no clique ESQUERDO (bsRibbon.pas:2175-2179). O LCL so
  abre PopupMenu via WMContextMenu (clique direito / tecla de menu), entao os
  dois botoes com PopupMenu precisam deste handler minimo; os outros 4 ja
  reutilizam bsRibbon1Buttons0/3/4/5Click direto do LFM. }
procedure TfmIndex.btRibAbasClick(Sender: TObject);
begin
  bsPopupMenuRibon.PopUp;
end;

procedure TfmIndex.btRibFavoritosClick(Sender: TObject);
begin
  bsPopupMenuFavoritos.PopUp;
end;

procedure TfmIndex.bsSkinButton13Click(Sender: TObject);
begin
  lbCrono.Items.Clear;
  loadCol.Strings.Values['CRONO:ID_TEMPO_GR'] := '1';
  if fMonitorCronometro <> nil then
  begin
    fMonitorCronometro.lbCrono.Items := lbCrono.Items;
  end;
end;

procedure TfmIndex.bsSkinButton15Click(Sender: TObject);
begin
  abrirArquivo(dir_config + 'BD.mdb');
end;

procedure TfmIndex.bsSkinButton1Click(Sender: TObject);
var
  id: string;
begin
  txtAbrirColetExit(Sender);
  id := cbColetaneasPerso.KeyValue;

  if cbColetaneasPerso.KeyValue <= 0 then
  begin
    application.messagebox('Escolha uma coletânea para aterar!', TITULO, MB_OK + mb_iconexclamation);
    cbColetaneasPerso.SetFocus;
    cbColetaneasPerso.DroppedDown := True; { DropDown do Delphi }
    exit;
  end;

  if (trim(txtColetanea2.Text) = '') then
  begin
    application.messagebox('Digite o nome da coletânea!', TITULO, MB_OK + mb_iconexclamation);
    txtColetanea2.SetFocus;
    exit;
  end;

  DM.cdsCOLETANEAS_PERSO.Filtered := false;
  //Outra coletânea (ID diferente) com o mesmo nome, sem diferenciar maiúsculas
  FFiltroColetModo := 2;
  FFiltroColetNome := UTF8UpperCase(txtColetanea2.Text);
  FFiltroColetID := id;
  DM.cdsCOLETANEAS_PERSO.Filter := '';
  DM.cdsCOLETANEAS_PERSO.OnFilterRecord := @FiltraColetPerso;
  DM.cdsCOLETANEAS_PERSO.Filtered := True;
  if (DM.cdsCOLETANEAS_PERSO.RecordCount > 0) then
  begin
    application.messagebox('Já existe uma coletânea com este nome!', TITULO, MB_OK + mb_iconexclamation);
    txtColetanea2.SetFocus;
    DM.cdsCOLETANEAS_PERSO.Filtered := false;
    exit;
  end
  else
    DM.cdsCOLETANEAS_PERSO.Filtered := false;

  DM.cdsCOLETANEAS_PERSO.Locate('ID', id, []);
  DM.cdsCOLETANEAS_PERSO.Edit;
  DM.cdsCOLETANEAS_PERSO.FieldByName('NOME').Value := txtColetanea2.text;
  DM.cdsCOLETANEAS_PERSO.FieldByName('URL_INFO').Value := txtUrlInfoColet2.text;
  DM.cdsCOLETANEAS_PERSO.FieldByName('URL').Value := txtAbrirColet2.text;
  DM.cdsCOLETANEAS_PERSO.FieldByName('IMAGEM_INFO').Value := txtImgInfoColet2.text;
  DM.cdsCOLETANEAS_PERSO.FieldByName('IMAGEM').Value := txtCapaColet2.text;
  DM.cdsCOLETANEAS_PERSO.Post;

  loadCol.Strings.Values['PERSO'] := '';
  tsPersonalizadasShow(Sender);

  txtColetanea2.text := '';
  txtUrlInfoColet2.text := '';
  txtAbrirColet2.text := '';
  txtImgInfoColet2.text := '';
  txtCapaColet2.text := '';
  cbColetaneasPersoChange(Sender);

  importColetaneasPerso();
end;

procedure TfmIndex.bsSkinButton20Click(Sender: TObject);
begin
  if DM.cdsBIBLIA_HISTORICO.RecordCount <= 0 then Exit;

  if (DM.cdsBIBLIA_HISTORICO.Locate('VERSAO;LIVRO;CAPITULO;VERSICULO', VarArrayOf([loadCol.Strings.Values['BIBLIA_P_VERSAO'],loadCol.Strings.Values['BIBLIA_P_LIVRO'],loadCol.Strings.Values['BIBLIA_P_CAPITULO'],loadCol.Strings.Values['BIBLIA_P_VERSICULO']]), [])) then
    DM.cdsBIBLIA_HISTORICO.Delete;
end;

procedure TfmIndex.bsSkinButton21Click(Sender: TObject);
var
  Item: TListItem;
  existe: Boolean;
  a_sim: Integer;
//  a_nao: Integer;
  ntag: integer;
  tabela,campo,campo_a,campo_id: string;
  tamanho: Longint;
  url: string;
begin
  gProgresso.Position := 0;
  lvArquivos.Items.Clear;
  a_sim := 0;
//  a_nao := 0;
  ntag := TButton(Sender).Tag;

  DM.qrARQUIVOS_SISTEMA.Close;
  DM.qrARQUIVOS_SISTEMA.Open;
  DM.qrARQUIVOS_SISTEMA.First;
  gProgresso.Max := DM.qrARQUIVOS_SISTEMA.RecordCount;

  while not DM.qrARQUIVOS_SISTEMA.eof do
  begin
    url := DM.qrARQUIVOS_SISTEMA.FieldByName('URL').AsString;
    if (fIniciando.paramexec.Strings.Values['dir_config'] <> '') then
      url := StringReplace(url,'config\',fIniciando.paramexec.Strings.Values['dir_config']+'\',[rfIgnoreCase, rfReplaceAll]);
    existe := (FileExists(ExtractFilePath(application.ExeName)+'/'+url));

    if not existe then
    begin
      Item := lvArquivos.Items.Add;
      Item.Checked := not existe;
      Item.Caption := DM.qrARQUIVOS_SISTEMA.FieldByName('ARQUIVO').AsString;
      Item.SubItems.Add(url);
//      a_nao := a_nao + 1;
      Item.SubItems.Add('0');
      Item.SubItems.Add('Não encontrado');
    end
    else
    begin
      tamanho := FileSize(url);

      if   ((ntag = 1) and (DM.qrARQUIVOS_SISTEMA.FieldByName('TAMANHO').AsInteger <= 0))
        or ((ntag = 2) and (DM.qrARQUIVOS_SISTEMA.FieldByName('TAMANHO').AsInteger < tamanho))
        or ((ntag = 3) and (DM.qrARQUIVOS_SISTEMA.FieldByName('TAMANHO').AsInteger > tamanho))
        or (ntag < 1) then
      begin
        tabela := '';
        campo := '';
        campo_a := '';

        if DM.qrARQUIVOS_SISTEMA.FieldByName('TABELA').AsString <> '' then
        begin
          tabela := DM.qrARQUIVOS_SISTEMA.FieldByName('TABELA').AsString;
          campo_a := DM.qrARQUIVOS_SISTEMA.FieldByName('CAMPO_ARQ').AsString;
          campo := DM.qrARQUIVOS_SISTEMA.FieldByName('CAMPO_ARQ_TAM').AsString;
          campo_id := DM.qrARQUIVOS_SISTEMA.FieldByName('CHAVE').AsString;
        end;

        if (tabela <> '') then
        begin

          DM.qrGRAVA_TAMANHO_ARQUIVO.Close;
          DM.qrGRAVA_TAMANHO_ARQUIVO.SQL.Clear;
          DM.qrGRAVA_TAMANHO_ARQUIVO.SQL.Add('UPDATE '+tabela+' SET');
          DM.qrGRAVA_TAMANHO_ARQUIVO.SQL.Add(campo+' = '+inttostr(tamanho));
          DM.qrGRAVA_TAMANHO_ARQUIVO.SQL.Add('WHERE '+campo_a+' = "'+campo_id+'"');
          DM.qrGRAVA_TAMANHO_ARQUIVO.ExecSQL;

          Item := lvArquivos.Items.Add;
          Item.Checked := not existe;
          Item.Caption := DM.qrARQUIVOS_SISTEMA.FieldByName('ARQUIVO').AsString;
          Item.SubItems.Add(url);
//          a_nao := a_nao + 1;
          Item.SubItems.Add(IntToStr(tamanho)+'/'+inttostr(DM.qrARQUIVOS_SISTEMA.FieldByName('TAMANHO').AsInteger));
          Item.SubItems.Add('Atualizado');

          a_sim := a_sim + 1;
        end;
      end;
    end;

    gProgresso.Position := DM.qrARQUIVOS_SISTEMA.RecNo;
    Application.ProcessMessages;
    DM.qrARQUIVOS_SISTEMA.Next;
  end;

  application.MessageBox(PChar('Arquivos atualizados: '+inttostr(a_sim)), fmIndex.titulo, mb_ok + MB_ICONINFORMATION);

end;

procedure TfmIndex.bsSkinButton24Click(Sender: TObject);
begin
  atualiza_coletaneas_web('playlists', lbbgOnlCanais.Items[bgOnlCanais.ItemIndex]);
end;

procedure TfmIndex.bsSkinButton25Click(Sender: TObject);
begin
  atualiza_coletaneas_web('canais');
end;

procedure TfmIndex.bsSkinButton26Click(Sender: TObject);
begin
  atualiza_coletaneas_web('videos', lbbgOnlPlaylists.Items[bgOnlPlaylists.ItemIndex]);
end;

procedure TfmIndex.bsSkinButton2Click(Sender: TObject);
begin
  if (not PerguntaSimNao('Deseja restaurar a formatação do texto?', titulo)) then
    Exit;

  apagaParam('Musicas', 'Cor Titulo');
  apagaParam('Musicas', 'Cor Texto');
  apagaParam('Musicas', 'Cor Texto Repetido');
  apagaParam('Musicas', 'Cor Texto Aux');
  apagaParam('Musicas', 'FundoTransparente');
  apagaParam('Musicas', 'Tamanho Titulo');
  apagaParam('Musicas', 'Tamanho Texto');
  apagaParam('Musicas', 'Tamanho Texto Aux');

  corTituloMusica.ColorValue := StringToColor(fmIndex.lerParam('Musicas', 'Cor Titulo', '$000b4ef'));
  corTextoMusica.ColorValue := StringToColor(fmIndex.lerParam('Musicas', 'Cor Texto', '$0FFFFFF'));
  corTextoRepetido.ColorValue := StringToColor(fmIndex.lerParam('Musicas', 'Cor Texto Repetido', '$000b4ef'));
  corTextoAuxMusica.ColorValue := StringToColor(fmIndex.lerParam('Musicas', 'Cor Texto Aux', '$000b4ef'));
  ckMusicaFundoTransparente.Checked := (fmIndex.lerParam('Musicas', 'FundoTransparente', '0') = '1');
  seTamanhoTitulo.Text := fmIndex.lerParam('Musicas', 'Tamanho Titulo', '18');
  seTamanhoTexto.Text := fmIndex.lerParam('Musicas', 'Tamanho Texto', '14');
  seTamanhoTextoAux.Text := fmIndex.lerParam('Musicas', 'Tamanho Texto Aux', '10');

end;

procedure TfmIndex.btAddColetPersoClick(Sender: TObject);
var
  id: string;
begin
  txtAbrirColetExit(Sender);
  if (trim(txtColetanea.Text) = '') then
  begin
    application.messagebox('Digite o nome da coletânea!', fmIndex.TITULO, MB_OK + mb_iconexclamation);
    txtColetanea.SetFocus;
    exit;
  end;

  if (DM.cdsCOLETANEAS_PERSO.Locate('NOME', txtColetanea.text, [])) then
  begin
    application.messagebox('Já existe uma coletânea com este nome!', fmIndex.TITULO, MB_OK + mb_iconexclamation);
    txtColetanea.SetFocus;
    exit;
  end;

  id := FormatDateTime('ddmmyyyyhhnnsszzz', Now);
  if (DM.cdsCOLETANEAS_PERSO.Locate('ID', id, [])) then
  begin
    application.messagebox('Não foi possível salvar. Clique em salvar novamente!', fmIndex.TITULO, MB_OK + mb_iconerror);
    exit;
  end;

  DM.cdsCOLETANEAS_PERSO.Append;
  DM.cdsCOLETANEAS_PERSO.FieldByName('ID').Value := id;
  DM.cdsCOLETANEAS_PERSO.FieldByName('NOME').Value := txtColetanea.text;
  DM.cdsCOLETANEAS_PERSO.FieldByName('URL_INFO').Value := txtUrlInfoColet.text;
  DM.cdsCOLETANEAS_PERSO.FieldByName('URL').Value := txtAbrirColet.text;
  DM.cdsCOLETANEAS_PERSO.FieldByName('IMAGEM_INFO').Value := txtImgInfoColet.text;
  DM.cdsCOLETANEAS_PERSO.FieldByName('IMAGEM').Value := txtCapaColet.text;
  DM.cdsCOLETANEAS_PERSO.Post;

  loadCol.Strings.Values['PERSO'] := '';
  tsPersonalizadasShow(Sender);

  txtColetanea.text := '';
  txtUrlInfoColet.text := '';
  txtAbrirColet.text := '';
  txtImgInfoColet.text := '';
  txtCapaColet.text := '';

  importColetaneasPerso();
end;

procedure TfmIndex.bsSkinButton34Click(Sender: TObject);
begin
  AbreArquivoDesenvolvedor(dir_dados + 'liturgia.ja');
end;

procedure TfmIndex.bsSkinButton36Click(Sender: TObject);
begin
  if pnlAppMenu.Visible then
    EscondeAppMenu;
  fIniciando.AppCreateForm(TfArquivosExcesso,fArquivosExcesso);
  fArquivosExcesso.showmodal;
end;

procedure TfmIndex.bsSkinButton38Click(Sender: TObject);
begin
  if pnlAppMenu.Visible then
    EscondeAppMenu;
  fIniciando.AppCreateForm(TfArquivosFalta,fArquivosFalta);
  fArquivosFalta.showmodal;
end;

procedure TfmIndex.bsSkinButton3Click(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to lbSorteio.Items.Count - 1 do
  begin
    lbSorteio.ItemIndex := i;
    lbSorteio.Checked[i] := True;
    lbSorteioItemCheckClick(Sender);
  end;
  SorteioContador;
  copiaDadosTelaExtendida;
end;

procedure TfmIndex.bsSkinButton43Click(Sender: TObject);
var
  item: TStringList;
  i,id: integer;
  str: string;
begin
  item := TStringList.Create;
  lbHlpTemp.lines.Clear;
  lbHlpArquivos.Items.Clear;
  lbHlpImagens.Items.Clear;
  lbHlpFalta.Items.Clear;

  lblStatusHlp.Caption := 'Inicando Verificação...';
  Application.ProcessMessages;
  //Sleep(500);

  lblStatusHlp.Caption := 'Apagando tabela de arquivos Help...';
  Application.ProcessMessages;
  DM.qrARQUIVOS_HELP_DELETE.ExecSQL;
  //Sleep(500);

  lblStatusHlp.Caption := 'Buscando Arquivos de Ajuda...';
  Application.ProcessMessages;
  if not FileExists(dir_config+'help\menu.hja') then
  begin
    lbHlpFalta.Items.Add('menu.hja');
    lblStatusHlp.Caption := 'Arquivo de Menu não encontrado. Finalizado!';
    Exit;
  end;

  lbHlpTemp.lines.LoadFromFile(dir_config+'help\menu.hja');
  lbHlpArquivos.Items.Add('menu.hja');
  for i := 0 to lbHlpTemp.lines.Count-1 do
  begin
    item.Clear;
    ExtractStrings(['|'], [], PChar(lbHlpTemp.lines[i]+'|_|_|_'), item);

    if item[1] = '_' then Continue;

    if not FileExists(dir_config+'help\'+item[1]) then
    begin
      if lbHlpFalta.Items.IndexOf(item[1]) < 0
        then lbHlpFalta.Items.Add(item[1]);
    end
    else
    begin
      if lbHlpArquivos.Items.IndexOf(item[1]) < 0
        then lbHlpArquivos.Items.Add(item[1]);
    end;
  end;
  //Sleep(500);

  lblStatusHlp.Caption := 'Buscando Imagens...';
  Application.ProcessMessages;
  for i := 0 to lbHlpArquivos.Items.Count-1 do
  begin
    lblStatusHlp.Caption := 'Buscando Imagens... Arquivo '+inttostr(i+1)+' de '+inttostr(lbHlpArquivos.Items.Count)+' ('+lbHlpArquivos.Items[i]+')';
    Application.ProcessMessages;

    lbHlpTemp.Lines.Clear;
    lbHlpTemp.Lines.LoadFromFile(dir_config+'help\'+lbHlpArquivos.Items[i]);
    lbHlpTemp.Text := StringReplace(lbHlpTemp.Text, #13#10, '', [rfIgnoreCase, rfReplaceAll]);
    lbHlpTemp.Text := StringReplace(lbHlpTemp.Text, ' ', '', [rfIgnoreCase, rfReplaceAll]);
    lbHlpTemp.Text := StringReplace(lbHlpTemp.Text, '[DIR_HLP]', '', [rfIgnoreCase, rfReplaceAll]);
    while (pos('<imgsrc',lbHlpTemp.Text) > 0) do
    begin
      lbHlpTemp.Text := Copy(lbHlpTemp.Text,pos('<imgsrc',lbHlpTemp.Text)+9,length(lbHlpTemp.Text));
      str := Copy(lbHlpTemp.Text,0,pos('''',lbHlpTemp.Text)-1);
      lbHlpTemp.Text := Copy(lbHlpTemp.Text,pos('''',lbHlpTemp.Text)+1,length(lbHlpTemp.Text));

      if not FileExists(dir_config+'help\imgs\'+str) then
      begin
        if lbHlpFalta.Items.IndexOf(str) < 0
          then lbHlpFalta.Items.Add(str);
      end
      else
      begin
        if lbHlpImagens.Items.IndexOf(str) < 0
          then lbHlpImagens.Items.Add(str);
      end;
    end;
  end;
  //Sleep(500);


  lblStatusHlp.Caption := 'Gravando no Banco de Dados...';
  Application.ProcessMessages;
  id := 0;
  for i := 0 to lbHlpArquivos.Items.Count-1 do
  begin
    id := id + 1;
    lblStatusHlp.Caption := 'Gravando no Banco de Dados... Registro '+inttostr(id)+' de '+inttostr(lbHlpArquivos.Items.Count+lbHlpImagens.Items.Count)+' ('+lbHlpArquivos.Items[i]+')';
    Application.ProcessMessages;

    DM.qrARQUIVOS_HELP.Close;
    DM.qrARQUIVOS_HELP.ParamByName('ID').Value := id;
    DM.qrARQUIVOS_HELP.ParamByName('ARQUIVO').Value := ExtractFileName(lbHlpArquivos.Items[i]);
    DM.qrARQUIVOS_HELP.ParamByName('URL').Value := 'config\help\'+lbHlpArquivos.Items[i];
    DM.qrARQUIVOS_HELP.ExecSQL;
  end;
  for i := 0 to lbHlpImagens.Items.Count-1 do
  begin
    id := id + 1;
    lblStatusHlp.Caption := 'Gravando no Banco de Dados... Registro '+inttostr(id)+' de '+inttostr(lbHlpArquivos.Items.Count+lbHlpImagens.Items.Count)+' ('+lbHlpImagens.Items[i]+')';
    Application.ProcessMessages;

    DM.qrARQUIVOS_HELP.Close;
    DM.qrARQUIVOS_HELP.ParamByName('ID').Value := id;
    DM.qrARQUIVOS_HELP.ParamByName('ARQUIVO').Value := ExtractFileName(lbHlpImagens.Items[i]);
    DM.qrARQUIVOS_HELP.ParamByName('URL').Value := 'config\help\imgs\'+lbHlpImagens.Items[i];
    DM.qrARQUIVOS_HELP.ExecSQL;
  end;

  lblStatusHlp.Caption := 'Finalizado!';
  Application.ProcessMessages;
end;

procedure TfmIndex.bsSkinButton44Click(Sender: TObject);
var
  bass_musica: HSAMPLE;
  bass_channel: HCHANNEL;
  mus: Boolean;
  musica: string;
  tempo: QWORD;
  ntempo: string;
  query: string;
  erro: boolean;
begin
  mus := false;
  erro := False;

  Memo1.Lines.clear();
  Memo1.Lines.Add('****INICIANDO****');

  DM.qrMUSICA_ATUALIZAR.Close;
  DM.qrMUSICA_ATUALIZAR.Open;


  while not DM.qrMUSICA_ATUALIZAR.eof do
  begin
    erro := False;
    Memo1.Lines.Add(DM.qrMUSICA_ATUALIZAR.FieldByName('ID').AsString+' - '+DM.qrMUSICA_ATUALIZAR.FieldByName('NOME').AsString);

    DM.qrSLIDE_MUSICA.Close;
    DM.qrSLIDE_MUSICA.ParamByName('MUSICA_ID').Value := DM.qrMUSICA_ATUALIZAR.FieldByName('ID').AsInteger;
    DM.qrSLIDE_MUSICA.Open;
    DM.qrSLIDE_MUSICA.First;

    Memo1.Lines.Add(' >> Verifica PLAYBACK!');
    while not DM.qrSLIDE_MUSICA.eof do
    begin
      if (DM.qrSLIDE_MUSICA.FieldByName('TIPO').AsString = 'CAPA') then
      begin
        musica := DM.qrSLIDE_MUSICA.FieldByName('URL_MUSICA_PB').AsString;
        if (musica <> '') then
        begin
          musica := caminhoDoSistema(dir_config + 'musicas' + PathDelim + musica);  { Port: era '\config\musicas\' fixo (Windows) }
          musica := audioComAlternativaMp3(musica);
          Memo1.Lines.Add(musica);
          if (mus) then
          begin
            BASS_MusicFree(bass_musica);
            BASS_Free();
          end;

          try
            BASS_Init(-1, 44100, 0, Handle, nil);
          except
            //
          end;
          carregaPluginsBass;
          bass_musica := BASS_SampleLoad(FALSE, PChar(musica), 0, 0, 3, BASS_SAMPLE_OVER_POS or BASS_UNICODE);
          bass_channel := BASS_SampleGetChannel(bass_musica, False);
          if not BASS_ChannelPlay(bass_channel, False) then
          begin
            Memo1.Lines.Add(' >> Erro ao carregar audio!');
            musica := '';
            erro := True;
          end;
          mus := True;
        end;
      end
      else
      begin

        if (musica <> '') then
        begin
          tempo := DM.qrSLIDE_MUSICA.FieldByName('TEMPO_PB').AsInteger;
          if (tempo <= 0) then
            tempo := DM.qrSLIDE_MUSICA.FieldByName('TEMPO').AsInteger;

          ntempo := floattostr(BASS_ChannelBytes2Seconds(bass_channel,tempo));
          Memo1.Lines.Add('TEMPO: '+inttostr(tempo)+' >> '+ntempo);

          Try
            query := 'UPDATE MUSICAS_LETRA SET TEMPO_PB_s='+ntempo+' WHERE ID='+DM.qrSLIDE_MUSICA.FieldByName('LETRA_ID').AsString;
            DM.qrBD.Close;
            DM.qrBD.SQL.Clear;
            DM.qrBD.SQL.Text := query;
            DM.qrBD.ExecSQL;
          Except
            on E: Exception do
            begin
              Memo1.Lines.Add('ERRO SQL: '+E.Message);
              musica := '';
              erro := True;
            end;
          end;
        end;

      end;

      Application.ProcessMessages;
      DM.qrSLIDE_MUSICA.Next;
    end;

    Memo1.Lines.Add(' >> Verifica VOCAL!');
    DM.qrSLIDE_MUSICA.First;
    while not DM.qrSLIDE_MUSICA.eof do
    begin
      if (DM.qrSLIDE_MUSICA.FieldByName('TIPO').AsString = 'CAPA') then
      begin
        musica := DM.qrSLIDE_MUSICA.FieldByName('URL_MUSICA').AsString;
        if (musica <> '') then
        begin
          musica := caminhoDoSistema(dir_config + 'musicas' + PathDelim + musica);  { Port: era '\config\musicas\' fixo (Windows) }
          musica := audioComAlternativaMp3(musica);
          Memo1.Lines.Add(musica);
          if (mus) then
          begin
            BASS_MusicFree(bass_musica);
            BASS_Free();
          end;

          try
            BASS_Init(-1, 44100, 0, Handle, nil);
          except
            //
          end;
          carregaPluginsBass;
          bass_musica := BASS_SampleLoad(FALSE, PChar(musica), 0, 0, 3, BASS_SAMPLE_OVER_POS or BASS_UNICODE);
          bass_channel := BASS_SampleGetChannel(bass_musica, False);
          if not BASS_ChannelPlay(bass_channel, False) then
          begin
            Memo1.Lines.Add(' >> Erro ao carregar audio!');
            musica := '';
            erro := True;
          end;
          mus := True;
        end;
      end
      else
      begin

        if (musica <> '') then
        begin
          tempo := DM.qrSLIDE_MUSICA.FieldByName('TEMPO').AsInteger;
          ntempo := floattostr(BASS_ChannelBytes2Seconds(bass_channel,tempo));
          Memo1.Lines.Add('TEMPO: '+inttostr(tempo)+' >> '+ntempo);

          Try
            query := 'UPDATE MUSICAS_LETRA SET TEMPO_S='+ntempo+' WHERE ID='+DM.qrSLIDE_MUSICA.FieldByName('LETRA_ID').AsString;
            DM.qrBD.Close;
            DM.qrBD.SQL.Clear;
            DM.qrBD.SQL.Text := query;
            DM.qrBD.ExecSQL;
          Except
            on E: Exception do
            begin
              Memo1.Lines.Add('ERRO SQL: '+E.Message);
              musica := '';
              erro := True;
            end;
          end;
        end;

      end;

      Application.ProcessMessages;
      DM.qrSLIDE_MUSICA.Next;
    end;
    DM.qrSLIDE_MUSICA.Close;

    if (musica <> '') and (erro <> True) then
    begin
      Memo1.Lines.Add(' >> Salva no Banco de Dados!');
      query := 'UPDATE MUSICAS SET `_AJUSTADO`=1  WHERE ID='+DM.qrMUSICA_ATUALIZAR.FieldByName('ID').AsString;
      DM.qrBD.Close;
      DM.qrBD.SQL.Clear;
      DM.qrBD.SQL.Text := query;
      DM.qrBD.ExecSQL;
    end;

    Application.ProcessMessages;
    DM.qrMUSICA_ATUALIZAR.Next;
  end;
  DM.qrMUSICA_ATUALIZAR.Close;

  Memo1.Lines.Add('****FIM****');
end;

procedure TfmIndex.bsSkinButton45Click(Sender: TObject);
begin
  atualizaIgnoreAlbum;
  sTabSheet13Show(Sender);
end;

procedure TfmIndex.bsSkinButton46Click(Sender: TObject);
var
  ids: string;
begin
  ids := lerParam('Config','IgnorarAlbuns','');
  ids := StringReplace(','+ids+',', ',629,', ',', [rfIgnoreCase, rfReplaceAll]);
  ids := StringReplace(ids,',,', ',', [rfIgnoreCase, rfReplaceAll]);
  if (copy(ids,1,1) = ',') then
    ids := copy(ids,2,length(ids));
  if (copy(ids,length(ids),1) = ',') then
    ids := copy(ids,1,length(ids)-1);

  gravaParam('Config','IgnorarAlbuns',ids);

  atualizaIgnoreAlbum;

  DM.qrALBUM_ATIV.Close;
  DM.qrALBUM_ATIV.Open;
  DM.qrALBUM_INATIV.Close;
  DM.qrALBUM_INATIV.Open;

  tsHinarioNShow(Sender);
end;

procedure TfmIndex.bsSkinButton47Click(Sender: TObject);
begin
  if (not PerguntaSimNao('Deseja restaurar a formatação do texto na tela de retorno?', titulo)) then
    Exit;

  apagaParam('Musicas', 'Tamanho Texto Retorno');

  seTamanhoTextoRetorno.Text := fmIndex.lerParam('Musicas', 'Tamanho Texto Retorno', '17');
end;

procedure TfmIndex.bsSkinButton4Click(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to lbSorteio.Items.Count - 1 do
  begin
    lbSorteio.ItemIndex := i;
    lbSorteio.Checked[i] := False;
    lbSorteioItemCheckClick(Sender);
  end;
  SorteioContador;
  copiaDadosTelaExtendida;
end;

procedure TfmIndex.bsSkinButton5Click(Sender: TObject);
var
  i: integer;
  item: string;
  linha: integer;
begin
  for i := lbSorteio.Items.Count - 1 downto 0 do
  begin
    lbSorteio.ItemIndex := i;
    if (lbSorteio.Checked[i] = True) then
    begin
      item := lbSorteio.Items[lbSorteio.ItemIndex];
      lbSorteio.Items.Delete(i);
      vlSorteados.FindRow(item, linha);
      if linha >= 0 then
        vlSorteados.DeleteRow(linha);
    end;
  end;

  for i := 0 to lbSorteio.Items.Count - 1 do
  begin
    lbSorteio.ItemIndex := i;
    item := lbSorteio.Items[lbSorteio.ItemIndex];
    vlSorteio.Strings.Values[item] := IntToStr(lbSorteio.ItemIndex);
  end;

  if fMonitorSorteio <> nil then
  begin
    fMonitorSorteio.lbSorteio.Items := lbSorteio.Items;
    fMonitorSorteio.lbSorteio.ItemIndex := lbSorteio.ItemIndex;
  end;

  SorteioContador;
  copiaDadosTelaExtendida;
end;

procedure TfmIndex.bsSkinButton6Click(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to lbSorteio.Items.Count - 1 do
  begin
    lbSorteio.ItemIndex := i;
    lbSorteio.Checked[i] := not lbSorteio.Checked[i];
    lbSorteioItemCheckClick(Sender);
  end;
  SorteioContador;
  copiaDadosTelaExtendida;
end;

procedure TfmIndex.bsSkinButton9Click(Sender: TObject);
begin
  lbSorteado.Items.Clear;
  if fMonitorSorteio <> nil then
  begin
    fMonitorSorteio.lbSorteado.Items := lbSorteado.Items;
  end;
end;

procedure TfmIndex.opcCronoCTempoClick(Sender: TObject);
begin
  meESHora.Enabled := (opcCronoCTempo.ItemIndex = 0);
  meESDuracao.Enabled := (opcCronoCTempo.ItemIndex = 1);
  if carrega_opc then exit;

  if (meESHora.Enabled) then meESHora.SetFocus;
  if (meESDuracao.Enabled) then meESDuracao.SetFocus;

  gravaParam('Escola Sabatina', 'TempoFim', inttostr(opcCronoCTempo.ItemIndex));
end;

procedure TfmIndex.busBibliaCapituloChange(Sender: TObject);
begin
  DM.qrBIBLIA_CAPITULOS.Locate('CAPITULO',(busBibliaCapitulo.ItemIndex+1),[]);
end;

procedure TfmIndex.busBibliaCapituloExit(Sender: TObject);
begin
  busBibliaCapitulo.Text := busBibliaCapitulo.Items[busBibliaCapitulo.ItemIndex];
  DBCtrlGridBibliaCapituloClick(Sender);
end;

procedure TfmIndex.busBibliaLivroChange(Sender: TObject);
begin
  DM.qrBIBLIA_LIVROS.Locate('ID',(busBibliaLivro.ItemIndex+1),[]);
end;

procedure TfmIndex.busBibliaLivroExit(Sender: TObject);
begin
  busBibliaLivro.Text := busBibliaLivro.Items[busBibliaLivro.ItemIndex];
  DBCtrlGridBibliaLivroClick(Sender);
end;

{ Ativar/Desativar Albuns (menu do programa > Ativar/Desativar Albuns).
  Os ids dos albuns desativados ficam em config<LANG>.ja ([Config]
  IgnorarAlbuns, separados por virgula); atualizaIgnoreAlbum copia essa
  lista para a tabela _ALBUM_IGNORAR do banco, cujos gatilhos refazem a
  LISTA_MUSICAS (buscas, coletaneas, sincronizacao).

  Diferencas em relacao ao Delphi:
  - selecao multipla: o Delphi tinha o GotoBookmark comentado e gravava o
    album da linha atual uma vez por linha selecionada; aqui cada linha
    selecionada (Ctrl/Shift+clique) e lida pelo seu bookmark;
  - gravacao no banco: o port nunca fazia commit da transacao trDados, entao
    _ALBUM_IGNORAR e a LISTA_MUSICAS voltavam ao estado anterior ao fechar o
    programa (o album desativado reaparecia na proxima vez); atualizaIgnoreAlbum
    agora confirma com CommitRetaining, que mantem as consultas abertas;
  - as coletaneas da tela principal sao montadas uma vez so (loadCol); a
    marca e limpa para que sejam remontadas sem os albuns desativados. }
procedure TfmIndex.MoveAlbunsSelecionados(gDB: TDBGrid; desativar: Boolean);
var
  Query: TSQLQuery;
  lista: TStringList;
  sel: TStringList;
  i: Integer;
  marca: TBookmark;
begin
  Query := TSQLQuery(gDB.DataSource.DataSet);
  if (Query = nil) or (not Query.Active) or Query.IsEmpty then Exit;

  sel := TStringList.Create;
  lista := TStringList.Create;
  try
    lista.StrictDelimiter := True;
    lista.Delimiter := ',';
    lista.DelimitedText := lerParam('Config', 'IgnorarAlbuns', '');
    for i := lista.Count - 1 downto 0 do
      if Trim(lista[i]) = '' then
        lista.Delete(i);

    { ids das linhas selecionadas; sem selecao multipla, a linha atual }
    if gDB.SelectedRows.Count <= 0 then
      sel.Add(Query.FieldByName('ID').AsString)
    else
    begin
      marca := Query.GetBookmark;
      Query.DisableControls;
      try
        for i := 0 to gDB.SelectedRows.Count - 1 do
        begin
          Query.GotoBookmark(gDB.SelectedRows.Items[i]);
          sel.Add(Query.FieldByName('ID').AsString);
        end;
        Query.GotoBookmark(marca);
      finally
        Query.FreeBookmark(marca);
        Query.EnableControls;
      end;
    end;

    for i := 0 to sel.Count - 1 do
      if desativar then
      begin
        if lista.IndexOf(sel[i]) < 0 then
          lista.Add(sel[i]);
      end
      else
        while lista.IndexOf(sel[i]) >= 0 do
          lista.Delete(lista.IndexOf(sel[i]));

    gravaParam('Config', 'IgnorarAlbuns', lista.DelimitedText);
  finally
    lista.Free;
    sel.Free;
  end;

  gDB.SelectedRows.Clear;
  atualizaIgnoreAlbum;

  DM.qrALBUM_ATIV.Close;
  DM.qrALBUM_ATIV.Open;
  DM.qrALBUM_INATIV.Close;
  DM.qrALBUM_INATIV.Open;

  { coletaneas da tela principal: remontar na proxima abertura }
  loadCol.Strings.Values['JA'] := '';
  loadCol.Strings.Values['DIV'] := '';

  if gDB.CanFocus then
    gDB.SetFocus;
end;

procedure TfmIndex.gridAlbAtDblClick(Sender: TObject);
begin
  MoveAlbunsSelecionados(gridAlbAt, True);
end;

procedure TfmIndex.gridAlbInatDblClick(Sender: TObject);
begin
  MoveAlbunsSelecionados(gridAlbInat, False);
end;

{ Layout da area dos albuns como o TGridPanel do Delphi (GridPanel7):
  colunas 50% | 60 px | 50%; linhas 30 px (titulos "Ativos"/"Inativos") e o
  restante dividido em 10% | 40% | 40% | 10%. As listas ocupam as linhas
  1 a 4; a seta "desativar" fica centrada na linha 2 e a "ativar" na 3.
  O LCL nao tem TGridPanel, e as posicoes fixas do .lfm nao acompanhavam o
  tamanho da janela. }
procedure TfmIndex.GridPanel7Resize(Sender: TObject);
var
  w, h, col, resto, y2, y3, h2, h3: Integer;
begin
  w := GridPanel7.ClientWidth;
  h := GridPanel7.ClientHeight;
  col := (w - 60) div 2;
  if col < 0 then col := 0;
  resto := h - 30;
  if resto < 0 then resto := 0;

  Panel65.SetBounds(0, 0, col, 30);
  Panel66.SetBounds(w - col, 0, col, 30);
  Panel67.SetBounds(0, 30, col, resto);
  Panel68.SetBounds(w - col, 30, col, resto);

  y2 := 30 + Round(resto * 0.10);
  h2 := Round(resto * 0.40);
  y3 := y2 + h2;
  h3 := Round(resto * 0.40);
  bsSkinSpeedButton17.SetBounds(col + (60 - bsSkinSpeedButton17.Width) div 2,
    y2 + (h2 - bsSkinSpeedButton17.Height) div 2,
    bsSkinSpeedButton17.Width, bsSkinSpeedButton17.Height);
  bsSkinSpeedButton21.SetBounds(col + (60 - bsSkinSpeedButton21.Width) div 2,
    y3 + (h3 - bsSkinSpeedButton21.Height) div 2,
    bsSkinSpeedButton21.Width, bsSkinSpeedButton21.Height);
end;

procedure TfmIndex.busBibliaVersiculoChange(Sender: TObject);
begin
  carregaBiblia('VSC');
end;

procedure TfmIndex.busBibliaVersiculoKeyPress(Sender: TObject; var Key: Char);
var
  desc_passagem:string;
begin
  if Key = #13 then
  begin
    Key := #0;

    if DBCtrlGridBibliaVersiculo.DataSource.DataSet.Eof
      then Exit;

//    DBCtrlGridBibliaVersiculoClick(Sender);
    loadCol.Strings.Values['BIBLIA_VERSICULO'] := geraIntervaloNum(GetStrNumber2(trim(busBibliaVersiculo.Text)));

    if (loadCol.Strings.Values['BIBLIA_VERSICULO'] = '0') or (trim(loadCol.Strings.Values['BIBLIA_VERSICULO']) = '') then
    begin
      DBCtrlGridBibliaVersiculoClick(Sender);
      exit;
    end;

    loadCol.Strings.Values['BIBLIA_P_VERSAO'] := loadCol.Strings.Values['BIBLIA_VERSAO'];
    loadCol.Strings.Values['BIBLIA_P_LIVRO'] := loadCol.Strings.Values['BIBLIA_LIVRO'];
    loadCol.Strings.Values['BIBLIA_P_LIVRO_SIGLA'] := loadCol.Strings.Values['BIBLIA_LIVRO_SIGLA'];
    loadCol.Strings.Values['BIBLIA_P_LIVRO_NOME'] := loadCol.Strings.Values['BIBLIA_LIVRO_NOME'];
    loadCol.Strings.Values['BIBLIA_P_CAPITULO'] := loadCol.Strings.Values['BIBLIA_CAPITULO'];
    loadCol.Strings.Values['BIBLIA_P_VERSICULO'] := loadCol.Strings.Values['BIBLIA_VERSICULO'];

    lmdBibliaTxt.Caption := '';
    DBCtrlGridBibliaVersiculo.DataSource.DataSet.First;
    while not DBCtrlGridBibliaVersiculo.DataSource.DataSet.Eof do
    begin
      if lmdBibliaTxt.Caption <> ''
        then lmdBibliaTxt.Caption := lmdBibliaTxt.Caption+#13#10;

      lmdBibliaTxt.Caption := lmdBibliaTxt.Caption+DBCtrlGridBibliaVersiculo.DataSource.DataSet.FieldByName('PASSAGEM').AsString;
      DBCtrlGridBibliaVersiculo.DataSource.DataSet.Next;
    end;
    lmdBibliaTxt.Caption := '"'+removeTagsHTML(lmdBibliaTxt.Caption)+'"';

    lmdBibliaInfo.Caption := loadCol.Strings.Values['BIBLIA_P_LIVRO_NOME']+' '+loadCol.Strings.Values['BIBLIA_P_CAPITULO']+':'+formataIntervaloNum(loadCol.Strings.Values['BIBLIA_P_VERSICULO'])+' ('+loadCol.Strings.Values['BIBLIA_P_VERSAO']+')';
    ajustaTexto('BIBLIA');
    copiaDadosTelaExtendida;

    if (fTransmitir.btServidor.ImageIndex <> 8) then
    begin
       fmIndex.gravaParamServer('BIBLIA', 'texto', lmdBibliaTxt.Caption);
       fmIndex.gravaParamServer('BIBLIA', 'info', lmdBibliaInfo.Caption);
    end;

    gravaParam('Biblia', 'Versão',loadCol.Strings.Values['BIBLIA_P_VERSAO']);
    gravaParam('Biblia', 'Livro',loadCol.Strings.Values['BIBLIA_P_LIVRO']);
    gravaParam('Biblia', 'Livro Sigla',loadCol.Strings.Values['BIBLIA_P_LIVRO_SIGLA']);
    gravaParam('Biblia', 'Livro Nome',loadCol.Strings.Values['BIBLIA_P_LIVRO_NOME']);
    gravaParam('Biblia', 'Capitulo',loadCol.Strings.Values['BIBLIA_P_CAPITULO']);
    gravaParam('Biblia', 'Versiculo',loadCol.Strings.Values['BIBLIA_P_VERSICULO']);

    desc_passagem := loadCol.Strings.Values['BIBLIA_P_LIVRO_SIGLA']+'. '+loadCol.Strings.Values['BIBLIA_P_CAPITULO']+':'+formataIntervaloNum(loadCol.Strings.Values['BIBLIA_P_VERSICULO'])+' ('+loadCol.Strings.Values['BIBLIA_P_VERSAO']+')';
    if (DM.cdsBIBLIA_HISTORICO.Locate('DESC_PASSAGEM', desc_passagem, [])) then
    begin
      DM.cdsBIBLIA_HISTORICO.Edit;
    end
    else
    begin
      DM.cdsBIBLIA_HISTORICO.Append;
      DM.cdsBIBLIA_HISTORICO.FieldByName('ID').Value := FormatDateTime('ddmmyyyyhhnnsszzz', Now);
      DM.cdsBIBLIA_HISTORICO.FieldByName('DATAHORA').Value := Now;
    end;
    DM.cdsBIBLIA_HISTORICO.FieldByName('VERSAO').Value := loadCol.Strings.Values['BIBLIA_P_VERSAO'];
    DM.cdsBIBLIA_HISTORICO.FieldByName('LIVRO').Value := loadCol.Strings.Values['BIBLIA_P_LIVRO'];
    DM.cdsBIBLIA_HISTORICO.FieldByName('CAPITULO').Value := loadCol.Strings.Values['BIBLIA_P_CAPITULO'];
    DM.cdsBIBLIA_HISTORICO.FieldByName('VERSICULO').Value := loadCol.Strings.Values['BIBLIA_P_VERSICULO'];
    DM.cdsBIBLIA_HISTORICO.FieldByName('PASSAGEM').Value := DBCtrlGridBibliaVersiculo.DataSource.DataSet.FieldByName('PASSAGEM_ORI').AsString;
    DM.cdsBIBLIA_HISTORICO.FieldByName('DESC_PASSAGEM').Value := desc_passagem;
    DM.cdsBIBLIA_HISTORICO.Post;


    DBCtrlGridBibliaVersiculo.Refresh;
    { Port: a area cliente da propria grade faz o papel do
      ClientWidth/PanelHeight do TDBCtrlGrid }
    DBCtrlGridBibliaVersiculoPaintPanel(DBCtrlGridBibliaVersiculo,0,nil,Rect(1, 1, DBCtrlGridBibliaVersiculo.ClientWidth-2, DBCtrlGridBibliaVersiculo.ClientHeight-2));
  end;
end;

procedure TfmIndex.pnlBibliaHistoricoClose(Sender: TObject);
begin
  cbBibliaHistorico.Checked := false;
  cbBibliaHistoricoClick(Sender);
end;

procedure TfmIndex.itensAgendadosClick(Sender: TObject);
var
  arquivo: string;
  info: string;
begin
  if (DM.cdsItensAgendados.FieldByName('ID').AsString = '') then
  begin
    MonthCalendar1DblClick(MonthCalendar1);
    Exit;
  end;

  arquivo := DM.cdsItensAgendados.FieldByName('ARQUIVO').AsString;
  info := DM.cdsItensAgendados.FieldByName('ARQUIVO_INFO').AsString;

  if info = 'I' then
    arquivo := diretorio(ExtractFilePath(Application.ExeName)+'\')+arquivo;


  if (arquivo <> '') then
  begin
    if (FileExists(arquivo)) then
      abrirArquivo(arquivo)
    else
      application.MessageBox(PChar(string('Arquivo '''+arquivo+''' não encontrado!')),TITULO,mb_ok+mb_iconerror);
  end;
end;

{ Grades de categorias e itens agendados. No Delphi sao TDBCtrlGrid: o
  painel-modelo (nome, data, lapis) se repete para cada registro. No port um
  painel fixo sobre o TDBGrid mostrava so o registro atual; agora o proprio
  grid desenha cada linha como o painel (sem controles por linha) e o clique
  segue para os mesmos handlers do Delphi. }
const
  AGENDADOS_LAPIS = 50;          { coluna do lapis (GridPanel do Delphi) }
  AGENDADOS_DATA = 125;          { coluna da data na grade de itens }
  AGENDADOS_COR_SEL = TColor(3487029);   { Panel30/32 do Delphi }
  AGENDADOS_COR_LINHA = TColor(5395026); { separador Panel31/33 }

procedure TfmIndex.dbctrlAgendadosDrawColumnCell(Sender: TObject;
  const Rect: TRect; DataCol: Integer; Column: TColumn; State: TGridDrawState);
var
  g: TDBGrid;
  c: TCanvas;
  ds: TDataSet;
  r: TRect;
  estilo: TTextStyle;
  itens: Boolean;
begin
  g := TDBGrid(Sender);
  c := g.Canvas;
  if gdSelected in State then c.Brush.Color := AGENDADOS_COR_SEL
  else c.Brush.Color := g.Color;
  c.Brush.Style := bsSolid;
  c.FillRect(Rect);
  c.Pen.Color := AGENDADOS_COR_LINHA;
  c.Line(Rect.Left, Rect.Bottom - 1, Rect.Right, Rect.Bottom - 1);

  ds := g.DataSource.DataSet;
  if (ds = nil) or not ds.Active or ds.IsEmpty then Exit;
  itens := (Sender = dbctrlItensAgendados);

  estilo := c.TextStyle;
  estilo.Layout := tlCenter;
  estilo.Wordbreak := True;
  estilo.SingleLine := False;
  estilo.Clipping := True;
  estilo.Opaque := False;
  c.Font.Name := 'Arial';
  c.Font.Height := 20;
  c.Font.Style := [];
  c.Font.Color := clWhite;

  r := Rect;
  r.Left := Rect.Left + 10;
  r.Bottom := Rect.Bottom - 1;
  if itens then
  begin
    r.Right := r.Left + AGENDADOS_DATA - 10;
    c.TextRect(r, r.Left, r.Top, ds.FieldByName('DATA').DisplayText, estilo);
    r.Left := Rect.Left + AGENDADOS_DATA + 20;
  end;
  r.Right := Rect.Right - AGENDADOS_LAPIS;
  c.TextRect(r, r.Left, r.Top, ds.FieldByName('NOME').AsString, estilo);

  DM.ico_24x24.Draw(c, Rect.Right - AGENDADOS_LAPIS, Rect.Top, 5);
end;

{ clique na coluna do lapis edita; no resto da linha, a acao da linha }
function CliqueNoLapis(g: TDBGrid): Boolean;
begin
  Result := g.ScreenToClient(Mouse.CursorPos).X >= g.ClientWidth - AGENDADOS_LAPIS;
end;

{ lista vazia = painel vazio do TDBCtrlGrid (Delphi: ID = '' -> incluir).
  Com filtro sem registros o TBufDataset ainda devolve os campos do ultimo
  registro, entao o teste de ID do Delphi nao basta. }
procedure TfmIndex.dbctrlCategoriasItensAgendadosCellClick(Column: TColumn);
begin
  if DM.cdsCategoriasItensAgendados.IsEmpty then
    btAddCategoriaAgendadosClick(dbctrlCategoriasItensAgendados)
  else if CliqueNoLapis(dbctrlCategoriasItensAgendados)
    then bsPngImageView13Click(dbctrlCategoriasItensAgendados)
    else categoriasItensAgendadosClick(dbctrlCategoriasItensAgendados);
end;

procedure TfmIndex.dbctrlItensAgendadosCellClick(Column: TColumn);
begin
  if DM.cdsItensAgendados.IsEmpty then
    MonthCalendar1DblClick(MonthCalendar1)
  else if CliqueNoLapis(dbctrlItensAgendados)
    then bsPngImageView11Click(dbctrlItensAgendados)
    else itensAgendadosClick(dbctrlItensAgendados);
end;

procedure TfmIndex.categoriasItensAgendadosClick(Sender: TObject);
begin
  if (DM.cdsCategoriasItensAgendados.FieldByName('ID').AsString = '') then
  begin
    btAddCategoriaAgendadosClick(Sender);
    Exit;
  end;

  txtCategoria.Text := DM.cdsCategoriasItensAgendados.FieldByName('ID').AsString;
  DM.cdsItensAgendados.Filtered := true;
  DM.cdsItensAgendados.Filter := 'CATEGORIA = '''+txtCategoria.Text+'''';
  { o TClientDataSet volta ao primeiro registro ao trocar o filtro; o
    TBufDataset ficava no ultimo (lista rolada ate o fim) }
  DM.cdsItensAgendados.First;
  pnlItensAgendados.Visible := True;
  if not FCabAgendaCompacto then
    Application.QueueAsyncCall(@CompactaAgendaAsync, 0);
  { RowCount/ColCount do TDBCtrlGrid: o TDBGrid mostra todas as linhas }

  refreshCalendar();
end;

procedure TfmIndex.move_MouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  Panel: TPanel;
  w: integer;
begin
  if Sender is TImage
    then Panel := TPanel(TPanel(Sender).Parent.Parent)
    else Panel := TPanel(TPanel(Sender).Parent);

  move_panel := TPanel.Create(Self);
//  move_panel.Color := Panel.Color;

  move_x := x;
  move_y := y;
  move := True;

  Panel.BringToFront;
  w := Panel.Width;
  Panel.Align := alNone;
  Panel.Width := w;
  Panel.Color := $0085F8FE;
  panel.DoubleBuffered := True;
  sbLiturgia.DoubleBuffered := True;
end;

procedure TfmIndex.move_MouseMove(Sender: TObject; Shift: TShiftState;
  X, Y: Integer);
var
  Panel: TPanel;
begin
  if Sender is TImage
    then Panel := TPanel(TPanel(Sender).Parent.Parent)
    else Panel := TPanel(TPanel(Sender).Parent);

  if move then
  begin
    Panel.Left := Panel.Left + (x - move_x);
    Panel.Top := Panel.Top + (y - move_y);
  end;
end;

procedure TfmIndex.move_MouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  Panel: TPanel;
  i: integer;
  itens: TStringList;
begin
  if Sender is TImage
    then Panel := TPanel(TPanel(Sender).Parent.Parent)
    else Panel := TPanel(TPanel(Sender).Parent);

  move := False;
  Panel.Align := alTop;
  Panel.Color := move_panel.Color;

  move_panel.Free;
  panel.DoubleBuffered := False;
  sbLiturgia.DoubleBuffered := False;

  itens := TStringList.Create;
  for i := 0 to pred(sbLiturgia.ControlCount) do
  begin
    if sbLiturgia.Controls[i].Visible
      then itens.Add(FormatFloat('000000000',(sbLiturgia.ClientHeight*100)+sbLiturgia.Controls[i].Top)+'|'+sbLiturgia.Controls[i].Name);
  end;
  itens.Sort;
  lbLiturgiaPos.Items.Clear;
  lbLiturgiaPos.Items := itens;
  lbLiturgia.Items.Clear;
  for i := 0 to itens.Count-1 do
    lbLiturgia.Items.Add(Copy(itens[i], Pos('|',itens[i])+1, Length(itens[i])));

  salvaItensLiturgia;
end;

procedure TfmIndex.ckVideoOnJanelaClick(Sender: TObject);
begin
  if ckVideoOnJanela.Checked then
    gravaParam('Videos Online', 'MonitorTelaCheia', '1')
  else
    gravaParam('Videos Online', 'MonitorTelaCheia', '0');
end;

procedure TfmIndex.imgCapaProgramaEnter(Sender: TObject);
begin
  imgCapaPrograma.Text := verificaURL(imgCapaPrograma.Text, txtImgCapaProgramaInfo, true);
end;

procedure TfmIndex.imgCapaProgramaExit(Sender: TObject);
begin
  if trim(imgCapaPrograma.Text) <> '' then
  begin
    try
      imgImagemCapa.Picture.LoadFromFile(imgCapaPrograma.Text);
      imgCapaPrograma.Text := verificaURL(imgCapaPrograma.Text, txtImgCapaProgramaInfo);
    except
      application.messagebox(PChar(string('Arquivo de imagem ''' + imgCapaPrograma.Text + ''' inválido!')), TITULO, MB_OK + mb_iconerror);
      imgImagemCapa.Picture := imgImagemCapaModel.Picture;
      imgCapaPrograma.Text := '';
      txtImgCapaProgramaInfo.Text := '';
    end;
  end
  else
  begin
    imgImagemCapa.Picture := imgImagemCapaModel.Picture;
    txtImgCapaProgramaInfo.Text := '';
  end;
  gravaParam('Config', 'Imagem Fundo', imgCapaPrograma.Text);
  gravaParam('Config', 'Imagem Fundo Info', txtImgCapaProgramaInfo.Text);
end;

procedure TfmIndex.imgFundoMusicaEnter(Sender: TObject);
begin
  imgFundoMusica.Text := verificaURL(imgFundoMusica.Text, txtImgFundoMusicaInfo, true);
end;

procedure TfmIndex.imgFundoMusicaExit(Sender: TObject);
begin
  if trim(imgFundoMusica.Text) <> '' then
  begin
    imgFundoMusica.Text := verificaURL(imgFundoMusica.Text, txtImgFundoMusicaInfo);
  end
  else
  begin
    imgImagemCapa.Picture := imgImagemCapaModel.Picture;
    txtImgCapaProgramaInfo.Text := '';
  end;
  gravaParam('Musicas', 'Imagem Fundo', imgFundoMusica.Text);
  gravaParam('Musicas', 'Imagem Fundo Info', txtImgFundoMusicaInfo.Text);
end;

procedure TfmIndex.cbColorFTxtIChangeColor(Sender: TObject);
var
  ntag: integer;
  RichEdit: TMemo;
begin
  ntag := TfmColorButton(Sender).Tag;
  RichEdit := TMemo(FindComponent('RichEdit'+inttostr(ntag)));
  RichEdit.Color := TfmColorButton(Sender).ColorValue;
  copiaDadosTelaExtendida;
end;

procedure TfmIndex.cbColorRTxtIChangeColor(Sender: TObject);
var
  ntag: Integer;
  RichEdit:TMemo;
begin
  if AnotacaoRica(Sender) then
  begin
    TRAplicaRealce(FMemoRico, TfmColorButton(Sender).ColorValue);
    Exit;
  end;

  ntag := TfmColorButton(Sender).Tag;
  RichEdit := TMemo(FindComponent('RichEdit'+inttostr(ntag)));
  RE_SetSelBgColor(RichEdit, TfmColorButton(Sender).ColorValue);
end;

procedure TfmIndex.cbColorTxtIChangeColor(Sender: TObject);
var
  ntag: Integer;
  RichEdit:TMemo;
begin
  if AnotacaoRica(Sender) then
  begin
    TRAplicaCor(FMemoRico, TfmColorButton(Sender).ColorValue);
    Exit;
  end;

  ntag := TfmColorButton(Sender).Tag;
  RichEdit := TMemo(FindComponent('RichEdit'+inttostr(ntag)));
  { Port: reserva para widgetset sem QTextEdit; no Qt6 o AnotacaoRica acima ja aplicou a formatacao pelo uTextoRico }
end;

procedure TfmIndex.cbFormatoChange(Sender: TObject);
var
  nome,par,subparam: string;
begin
  nome := TComboBox(Sender).Name;
  if nome = 'cbFormatoHora' then
  begin
    par := 'Relogio';
    subparam := 'FormatoHora';
  end
  else if nome = 'cbFormatoHoraES' then
  begin
    par := 'Escola Sabatina';
    subparam := 'FormatoHora';
  end
  else if nome = 'cbFormatoTempoES' then
  begin
    par := 'Escola Sabatina';
    subparam := 'FormatoTempo';
  end
  else if nome = 'cbFormatoTempoCrono' then
  begin
    par := 'Cronometro';
    subparam := 'FormatoTempo';
  end;


  gravaParam(par, subparam, TComboBox(Sender).Items[TComboBox(Sender).ItemIndex])
end;

procedure TfmIndex.cbLayoutChange(Sender: TObject);
begin
  gravaParam('Config', 'Layout', IntToStr(cbLayout.ItemIndex));
  AplicaTema(cbLayout.ItemIndex);
end;

{ Temas do Delphi (BusinessSkinForm): descricao copiada de dmComponentes.dfm
  (bsCompressedSkinList1, campo Description) na mesma ordem do cbLayout.
  Cada linha e chave=valor separada por '|'. Os skins em si (imagens) nao
  foram portados; aplicamos as cores do tema nos mesmos elementos. }
const
  TEMAS_DELPHI: array[0..6] of string = (
    'cor=$009B5629|cor_texto=clWhite|cor_escura=$007B461E|cor_texto_marc=clWhite|cor_texto_dis=$00B88A6A|cor_texto_tit_ribbon=$00D2B9A5|cor_sel=$00B56D3E|cor_texto_sel=$00CCB194|cor_texto_input=$0000000',
    'cor=$002647D2|cor_texto=clWhite|cor_escura=$001D3BB8|cor_texto_marc=clWhite|cor_texto_dis=$003E62F0|cor_texto_tit_ribbon=$00C4CDF4|cor_sel=$003E62F0|cor_texto_sel=$00CFD9FF|cor_texto_input=$0000000',
    'cor=$00687507|cor_texto=clWhite|cor_escura=$00596406|cor_texto_marc=clWhite|cor_texto_dis=$008A943E|cor_texto_tit_ribbon=$00EAF88B|cor_sel=$008A943E|cor_texto_sel=$00CDDEBF|cor_texto_input=$0000000',
    'cor=$007B3980|cor_texto=clWhite|cor_escura=$00682F6C|cor_texto_marc=clWhite|cor_texto_dis=$009E56A3|cor_texto_tit_ribbon=$00CF9CD3|cor_sel=$009E56A3|cor_texto_sel=$00EEDAF0|cor_texto_input=$0000000',
    'cor=$00E2E2E2|cor_texto=clBlack|cor_escura=$00C4C4C4|cor_texto_marc=$00646464|cor_texto_dis=$00B1B1B1|cor_texto_tit_ribbon=$00515151|cor_sel=$00F0F0F0|cor_texto_sel=$00646464|cor_texto_input=$0000000',
    'cor=$00332D22|cor_texto=clWhite|cor_escura=$0026211A|cor_texto_marc=$00BAB4A7|cor_texto_dis=$00443D31|cor_texto_tit_ribbon=$00CACACA|cor_sel=$00443D31|cor_texto_sel=clWhite|cor_texto_input=$0FFFFFF',
    'cor=$001F1F1F|cor_texto=clWhite|cor_escura=$000C0C0C|cor_texto_marc=$00646464|cor_texto_dis=$00333333|cor_texto_tit_ribbon=$00CACACA|cor_sel=$00292929|cor_texto_sel=$008C8C8C|cor_texto_input=$0FFFFFF');

{ Temas escuros (Cinza e Preto): fundo e texto das paginas do menu. }
procedure TfmIndex.AplicaTema(idx: Integer);
var
  tl: TStringList;
  corBarra, corRib, corSel: TColor;
  function Valor(const chave: string; def: TColor): TColor;
  begin
    Result := CorOu(tl.Values[chave], def);
  end;
begin
  if (idx < 0) or (idx > High(TEMAS_DELPHI)) then idx := 0;
  FTemaIdx := idx;
  FTemaEscuro := idx >= 5;
  tl := TStringList.Create;
  try
    tl.Delimiter := '|';
    tl.StrictDelimiter := True;
    tl.DelimitedText := TEMAS_DELPHI[idx];
    layoutValue.Strings.Text := StringReplace(TEMAS_DELPHI[idx], '|', sLineBreak, [rfReplaceAll]);
    corBarra := Valor('cor', clNavy);
    corRib := Valor('cor_escura', clNavy);
    corSel := Valor('cor_sel', clNavy);
    pnlfmBarraTituloForm.Color := corBarra;
    pnlfmTituloRib.Color := corRib;
    pnlTitForm.Font.Color := Valor('cor_texto', clWindowText);
    pnlfmSubTituloRib.Font.Color := Valor('cor_texto_marc', clWindowText);
    lblfmTituloRib.Font.Color := Valor('cor_texto_tit_ribbon', clWindowText);
    pnlTitForm.Color := corBarra;
    pnlfmSubTituloRib.Color := corRib;
    pnlAppMenuColuna.Color := corBarra;
    FTemaCor := corBarra;
    FTemaCorSel := corSel;
    FTemaCorEsc := corRib;
  finally
    tl.Free;
  end;

  { Cores de fundo/texto do conteudo: claro (Delphi) ou escuro (temas Cinza/Preto) }
  case idx of
    5: begin FPgBg := RGB($2E, $3A, $41); FPgTexto := RGB($E6, $E6, $E6);
             FComboBg := RGB($3C, $46, $4E); FComboTexto := RGB($F0, $F0, $F0); end;
    6: begin FPgBg := RGB($2A, $2A, $2A); FPgTexto := RGB($E6, $E6, $E6);
             FComboBg := RGB($3C, $3C, $3C); FComboTexto := RGB($F0, $F0, $F0); end;
  end;

  for idx := 0 to 10 do
    AplicaCorAppMenuItem(idx);
  AplicaTemaPagina;
  AplicaTemaJanela;
end;

{ Ribbon e barra de status: fundo e texto do tema (o Delphi usa o skin, que
  nao segue o tema do sistema). Claro = fundo cinza claro do Office; escuro
  = cores das paginas escuras. }
procedure TfmIndex.AplicaTemaJanela;
var
  cFundo, cTexto: TColor;
  i, j: Integer;
  ctl: TControl;
begin
  if FTemaEscuro then
  begin
    cFundo := FPgBg;
    cTexto := FPgTexto;
  end
  else if (TemaAtivo <> TEMA_PADRAO) and (CorTextoSobre(clForm) = CorTextoSobre(clBlack)) then
  begin
    { Kvantum ou tema do sistema escuros: o estilo pinta o texto das caixas e
      opcoes com a cor dele (clara), sem olhar a paleta; num ribbon claro o
      texto sumia }
    cFundo := ColorToRGB(clForm);
    cTexto := CorTextoSobre(cFundo);
  end
  else
  begin
    { mesmas cores de sistema que o Qt usa nas abas (texto e fundo da aba) }
    cFundo := RGB($F1, $F1, $F1);
    cTexto := RGB($1F, $1F, $1F);
  end;
  bsRibbon1.Color := cFundo;
  if FAbaBarra <> nil then
  begin
    FAbaFundo := pnlfmBarraTituloForm.Color;
    FAbaTxt := ContrasteComFundo(FAbaFundo);
    FAbaBarra.Cores(FAbaFundo, FAbaTxt, cFundo, cTexto);
    FLinhaRibbon.Brush.Color := MisturaCor(cFundo, CorTextoSobre(cFundo), 12);
    AlinhaAtalhosRibbon;
  end;
  { faixa das abas: cor da barra de titulo (tema) e texto das abas conforme o fundo }
  bsRibbon1.Font.Color := cTexto;
  for i := 0 to bsRibbon1.PageCount - 1 do
  begin
    bsRibbon1.Pages[i].Color := cFundo;
    for j := 0 to bsRibbon1.Pages[i].ControlCount - 1 do
    begin
      ctl := bsRibbon1.Pages[i].Controls[j];
      if ctl is TGroupBox then
      begin
        TGroupBox(ctl).Color := cFundo;
        TGroupBox(ctl).Font.Color := cTexto;
      end;
    end;
  end;
  CorRotulosGrupos(bsRibbon1, cFundo);
  { combos de versao da Biblia (ribbon): fundo branco e texto preto fixos,
    reafirmados como no ReaplicaCoresFixas (o Qt sobrescreve no tema escuro) }
  { caixa de busca da Biblia: fundo branco e texto preto (como o Delphi) }
  txtBibLocaliza.Color := clRed; txtBibLocaliza.Color := clWhite;
  txtBibLocaliza.Font.Color := clRed; txtBibLocaliza.Font.Color := clBlack;
  dblBibVersao.Color := clRed; dblBibVersao.Color := clWhite;
  dblBibVersao.Font.Color := clRed; dblBibVersao.Font.Color := clBlack;
  dblBibVersao.Font.Name := 'Tahoma'; dblBibVersao.Font.Height := -13;
  dblBibVersao2.Font.Name := 'Tahoma'; dblBibVersao2.Font.Height := -13;
  { filtros de busca (listas de livros) da ribbon: fundo branco, texto preto }
  ckLivros.Color := clRed; ckLivros.Color := clWhite;
  ckLivros.Font.Color := clRed; ckLivros.Font.Color := clBlack;
  ckLivros2.Color := clRed; ckLivros2.Color := clWhite;
  ckLivros2.Font.Color := clRed; ckLivros2.Font.Color := clBlack;
  dblBibVersao2.Color := clRed; dblBibVersao2.Color := clWhite;
  dblBibVersao2.Font.Color := clRed; dblBibVersao2.Font.Color := clBlack;
  { Coletaneas On-line (como o Delphi): caixa de URL, listas e paineis claros }
  bgOnlCanais.Color := RGB($F0, $F0, $F0);
  bgOnlPlaylists.Color := RGB($F0, $F0, $F0);
  txtUrlVideoOn2.Color := clRed; txtUrlVideoOn2.Color := clWhite;
  txtUrlVideoOn2.Font.Color := clRed; txtUrlVideoOn2.Font.Color := clBlack;
  bsSkinExPanel6.Color := RGB($F0, $F0, $F0);
  pnlOnlPlaylists.Color := RGB($F0, $F0, $F0);
  pnlOnlVideos.Color := RGB($F0, $F0, $F0);
  tsColetaneasOnline.Color := RGB($F0, $F0, $F0);
  { Liturgia (como o Delphi): area da lista e cabecalho das anotacoes claros }
  sbLiturgia.Color := RGB($F0, $F0, $F0);
  gpLiturgiaDes.Color := RGB($F0, $F0, $F0);
  lblAnotacoesTitulo.Color := RGB($D6, $D6, $D6);
  lblAnotacoesTitulo.Font.Color := RGB($1F, $1F, $1F);
  bsSkinStatusBar1.Color := cFundo;
  for i := 0 to bsSkinStatusBar1.ControlCount - 1 do
    if bsSkinStatusBar1.Controls[i] is TPanel then
    begin
      TPanel(bsSkinStatusBar1.Controls[i]).Color := cFundo;
      TPanel(bsSkinStatusBar1.Controls[i]).Font.Color := cTexto;
    end;
end;

{ Botao do menu do programa: grade de 9 quadrados (como o Delphi), no lugar
  do hambúrguer embutido no .lfm. }
procedure TfmIndex.CriaGlyphMenuApp;
var
  bmp: TBitmap;
  x, y: Integer;
begin
  bmp := TBitmap.Create;
  try
    bmp.SetSize(16, 16);
    bmp.Transparent := True;
    bmp.TransparentColor := clFuchsia;
    bmp.Canvas.Brush.Color := clFuchsia;
    bmp.Canvas.FillRect(0, 0, 16, 16);
    bmp.Canvas.Brush.Color := clWhite;
    bmp.Canvas.Pen.Style := psClear;
    for y := 0 to 2 do
      for x := 0 to 2 do
        bmp.Canvas.Rectangle(2 + x * 5, 2 + y * 5, 2 + x * 5 + 3, 2 + y * 5 + 3);
    btAppMenu.Glyph.Assign(bmp);
    btAppMenu.NumGlyphs := 1;
  finally
    bmp.Free;
  end;
end;

{ Faixa de abas da ribbon desenhada pelo programa (como o Delphi). O Qt6
  nao permite pintar as abas do TPageControl, entao escondemos a faixa
  nativa (ShowTabs) e desenhamos as abas num TPaintBox acima da ribbon. }
{ Botoes grandes do ribbon que o Delphi mostra em duas linhas (conferido no
  WINE em 2026-12-16): o skin quebrava a legenda que nao cabia na largura do
  botao. No Qt a fonte mede menos e tudo cabia numa linha so. A quebra vai na
  ultima palavra, como no Delphi ("Cronometro de / Culto", "Adicionar aos /
  Favoritos"), e e feita DEPOIS da traducao (fIniciando chama logo apos criar
  o form): a traducao procura pelo texto inteiro da legenda. A largura dos
  botoes e dos grupos nao muda; o TSpeedButton do LCL ja desenha as duas
  linhas; o icone fica na altura dos vizinhos (TSpeedButton de
  uControlesDelphi), sem centralizar o conjunto e cortar o topo. }
procedure TfmIndex.QuebraLegendasRibbon;
const
  BOTOES: array[0..8] of string = ('btAbreHinos', 'bsSkinSpeedButton14',
    'bsSkinSpeedButton59', 'btColetaneasOnlinePerso', 'bsSkinSpeedButton25',
    'btAddFav', 'bsSkinSpeedButton6', 'bsSkinSpeedButton6N', 'btApagaLitSel');
var
  i, p: Integer;
  c: TComponent;
  s: string;
begin
  for i := 0 to High(BOTOES) do
  begin
    c := FindComponent(BOTOES[i]);
    if not (c is Buttons.TSpeedButton) then
      Continue;
    s := Buttons.TSpeedButton(c).Caption;
    p := LastDelimiter(' ', s);
    if (p > 1) and (Pos(#10, s) = 0) then
      Buttons.TSpeedButton(c).Caption := Copy(s, 1, p - 1) + LineEnding +
        Copy(s, p + 1, MaxInt);
  end;
end;

{ Caixas de marcar dos grupos do ribbon e botoes estreitos: no Delphi o skin
  usava Tahoma 8; com a fonte do sistema no Qt o texto saia cortado a direita
  ("Nome da Mús", "Personalizad") e a ultima caixa cortada embaixo. Cada grupo
  ganha a largura que o Qt pede para o maior texto; os itens ficam sem
  espacamento extra entre si. }
procedure TfmIndex.AjustaTextosCortados;
const
  GRUPOS: array[0..4] of string = ('ckgFiltros', 'ckgColetaneas', 'cbCronoEl',
    'ckSorteioExp', 'cgEscSBAudio');
  //Quadrado da caixa + espaco ate o texto, e folga das bordas (estilo Qt)
  CAIXA = 28;
var
  i, j, w, maior, falta: Integer;
  cg: TCheckGroup;
  c: TComponent;
  bmp: TBitmap;
begin
  { Mede pelo texto (sem criar janelas: aqui o form ainda esta sendo criado
    e invisivel). A fonte padrao do canvas e a mesma dos controles no Qt. }
  bmp := TBitmap.Create;
  try
    bmp.SetSize(1, 1);
    for i := 0 to High(GRUPOS) do
    begin
      c := FindComponent(GRUPOS[i]);
      if not (c is TCheckGroup) then Continue;
      cg := TCheckGroup(c);
      if not (cg.Parent is TGroupBox) then Continue;
      cg.ChildSizing.TopBottomSpacing := 0;
      cg.ChildSizing.VerticalSpacing := 0;
      bmp.Canvas.Font.Assign(cg.Font);
      maior := 0;
      for j := 0 to cg.Items.Count - 1 do
      begin
        w := bmp.Canvas.TextWidth(cg.Items[j]) + CAIXA;
        if w > maior then
          maior := w;
      end;
      //A moldura interna do grupo de caixas ocupa ~6 px de cada lado
      falta := maior + 12 - cg.Width;
      if falta > 0 then
        cg.Parent.Width := cg.Parent.Width + falta;
    end;

    //Cronometro, grupo Direcao: "Crescente"/"Decrescente" saiam cortados.
    //O grupo de opcoes tem largura fixa (alLeft): ele e o grupo crescem.
    bmp.Canvas.Font.Assign(rbDirecao.Font);
    maior := 0;
    for j := 0 to rbDirecao.Items.Count - 1 do
    begin
      w := bmp.Canvas.TextWidth(rbDirecao.Items[j]) + CAIXA;
      if w > maior then
        maior := w;
    end;
    falta := maior + 12 - rbDirecao.Width;
    if falta > 0 then
    begin
      rbDirecao.Width := rbDirecao.Width + falta;
      rbDirecao.Parent.Width := rbDirecao.Parent.Width + falta;
    end;

    //Sorteio: "Apagar Selecionados" perdia a primeira letra
    bmp.Canvas.Font.Assign(bsSkinButton5.Font);
    w := bmp.Canvas.TextWidth(bsSkinButton5.Caption) + 20;
    falta := w - bsSkinButton5.Width;
    if falta > 0 then
    begin
      pnlSorteioE.Width := pnlSorteioE.Width + falta;
      bsSkinButton5.Width := w;
    end;
  finally
    bmp.Free;
  end;
end;

{ Paineis "Formatar..." (Biblia, Busca Biblica, Escola Sabatina/Crono Culto,
  Sorteio, Cronometro, Painel Dinamico e Relogio): no Delphi a rolagem
  (TbsSkinScrollPanel, ScrollType = stVertical) nao tinha moldura nem rolagem
  horizontal, e as linhas "Tamanho | Cor" eram TGridPanel de 60%/40%. No
  port viraram TScrollBox com moldura do estilo (Kvantum: 225 px uteis dos
  231 do .dfm) e TPanel com as duas celulas em posicoes fixas (138 + 93 px):
  os grupos ficavam com 231 px, apareciam rolagem horizontal e o lado
  direito cortado (botoes de cor, setas dos combos, botao do campo de
  imagem). Aqui a rolagem fica so vertical e as celulas voltam a ser
  porcentagens da largura real (uGradeDelphi). Na linha "Tempo" do Crono
  Culto, 33/32/35% em vez de 34/33/33% para "Cor negativa:" caber com a
  fonte do Qt (77 px de texto). }
procedure TfmIndex.AjustaPaineisFormatar;

  procedure Duas(g: TCustomPanel; a, b: TControl);
  begin
    AplicaGradeDelphi(g, 'C=p60,p40;R=p100;' + a.Name + ':0,0;' + b.Name + ':1,0');
  end;

begin
  bsSkinScrollPanel1.HorzScrollBar.Visible := False;
  bsSkinScrollPanel2.HorzScrollBar.Visible := False;
  bsSkinScrollPanel3.HorzScrollBar.Visible := False;
  bsSkinScrollPanel4.HorzScrollBar.Visible := False;
  bsSkinScrollPanel6.HorzScrollBar.Visible := False;
  bsSkinScrollPanel7.HorzScrollBar.Visible := False;
  bsSkinScrollPanel8.HorzScrollBar.Visible := False;
  //Sorteio
  Duas(GridPanel28, Panel2, Panel3);
  Duas(GridPanel38, Panel4, Panel5);
  //Cronometro
  Duas(GridPanel45, Panel24, Panel25);
  Duas(GridPanel30, Panel13, Panel14);
  //Crono Culto (Escola Sabatina)
  Duas(GridPanel53, Panel28, Panel29);
  AplicaGradeDelphi(GridPanel52, 'C=p33,p32,p35;R=p100;Panel26:0,0;Panel27:1,0;Panel52:2,0');
  Duas(GridPanel16, Panel11, Panel12);
  //Painel Dinamico
  Duas(GridPanel43, Panel22, Panel23);
  Duas(GridPanel40, Panel16, Panel17);
  //Relogio
  Duas(GridPanel42, Panel20, Panel21);
  Duas(GridPanel41, Panel18, Panel19);
  //Biblia e Busca Biblica
  Duas(GridPanel76, Panel56, Panel57);
  Duas(GridPanel77, Panel58, Panel59);
  Duas(GridPanel5, Panel53, Panel54);
  Duas(GridPanel31, Panel55, Panel60);
  Duas(GridPanel32, Panel61, Panel62);
  Duas(GridPanel8, Panel63, Panel64);

  AjustaCamposFormatar(pnlFormatBiblia, DM.ico_16x16);
  AjustaCamposFormatar(pnlFormatBibliaB, DM.ico_16x16);
  AjustaCamposFormatar(pnlFormatEscSB, DM.ico_16x16);
  AjustaCamposFormatar(pnlFormatSorteio, DM.ico_16x16);
  AjustaCamposFormatar(pnlFormatCrono, DM.ico_16x16);
  AjustaCamposFormatar(pnlFormatPainelD, DM.ico_16x16);
  AjustaCamposFormatar(pnlFormatRelogio, DM.ico_16x16);
  { campos de arquivo fora dos paineis Formatar }
  IconeCampoArquivo(txtAbrirColet, DM.ico_16x16, 38);
  IconeCampoArquivo(txtAbrirColet2, DM.ico_16x16, 38);
  IconeCampoArquivo(txtCapaColet, DM.ico_16x16, 0);
  IconeCampoArquivo(txtCapaColet2, DM.ico_16x16, 0);
  IconeCampoArquivo(imgCapaPrograma, DM.ico_16x16, 0);
  IconeCampoArquivo(imgFundoMusica, DM.ico_16x16, 0);
  { Opcoes > Fundo personalizado: botao dentro da caixa, como no Delphi }
  imgFundoMusica.BotaoDentroDaCaixa;
end;

{ Campo numerico (TSpinEdit) mais largo do que o layout pede: o Kvantum fixa
  no QSpinBox uma largura minima (155 px nos "Tamanho" dos paineis Formatar,
  153/144 px no Tempo de animacao do Sorteio e na Duracao do Crono Culto) ao
  preparar o widget na primeira exibicao. O LCL continua achando que o campo
  tem a largura do .lfm, o Qt desenha os 155 px e a celula corta o resto: o
  botao "+" (ou os dois botoes) ficava fora da vista e sem clique. Tira o
  minimo e devolve ao widget a largura do layout; o estilo encaixa os botoes
  nela. Roda depois da exibicao (o minimo so aparece ai) e uma vez por
  campo, porque o estilo nao volta a impor o minimo. }
{ Faixas que eram TGridPanel no Delphi e passavam da altura/largura do grupo
  no Qt6 (segunda linha de botoes cortada embaixo, combos passando da borda):
  a grade do .dfm e refeita no tamanho real do grupo (ver uGradeDelphi). As
  especificacoes sao as ColumnCollection/RowCollection/ControlCollection do
  fmMenu.dfm. As demais faixas ja cabem e ficam como estao. }
procedure TfmIndex.AplicaGradesDelphi;
begin
  //Slide / Arquivo de Audio (Hinario, Hinario 1996, Busca de Musica)
  AplicaGradeDelphi(GridPanel33, 'C=p100;R=p50,p50;btMusicaSlideMusicaPB:0,0;btMusicaSlideMusicaSA:0,1');
  AplicaGradeDelphi(GridPanel34, 'C=p100;R=p50,p50;btMusicaAudioMusicaPB:0,1;btMusicaAudioMusica:0,0');
  AplicaGradeDelphi(GridPanel37, 'C=p100;R=p50,p50;btHinoSlideMusicaPBN:0,0;btHinoSlideMusicaSAN:0,1');
  AplicaGradeDelphi(GridPanel39, 'C=p100;R=p50,p50;bsSkinSpeedButton13N:0,1;bsSkinSpeedButton3N:0,0');
  AplicaGradeDelphi(GridPanel69, 'C=p100;R=p50,p50;btHinoSlideMusicaPB:0,0;btHinoSlideMusicaSA:0,1');
  AplicaGradeDelphi(GridPanel87, 'C=p100;R=p50,p50;bsSkinSpeedButton13:0,1;bsSkinSpeedButton3:0,0');
  //Sorteio
  AplicaGradeDelphi(GridPanel25, 'C=p100;R=p50,p50;btLimpaSorteioReinicia:0,0;btLimpaSorteioLimpa:0,1');
  AplicaGradeDelphi(GridPanel1, 'C=p100;R=p50,a19,a5,a19,p50;bsSkinStdLabel103:0,0,1,3;seSorteioTempo:0,3');
  //Crono Culto (Escola Sabatina)
  AplicaGradeDelphi(GridPanel24, 'C=p33.33,p33.33,p33.33;R=p50,p50;bsAddT1:0,0;bsAddT5:1,0;bsAddT10:2,0;bsAddTm1:0,1;bsAddTm5:1,1;bsAddTm10:2,1');
  AplicaGradeDelphi(GridPanel21, 'C=p100;R=p25,a19,p25,p25,a19,p25;cbMusica:0,1;btOuvir:0,3,1,3');
  AplicaGradeDelphi(GridPanel35, 'C=p100;R=p25,a19,p25,p25,a19,p25;meESHora:0,1;meESDuracao:0,4');
  AplicaGradeDelphi(GridPanel59, 'C=a45,p100;R=p50,a19,a5,a19,p50;cbFormatoHoraES:1,1;cbFormatoTempoES:1,3;bsSkinStdLabel131:0,1;bsSkinStdLabel132:0,3');
  //Cronometro
  AplicaGradeDelphi(GridPanel57, 'C=p100;R=p25,a19,p25,p25,a19,p25;txtDecr:0,4');
  AplicaGradeDelphi(GridPanel73, 'C=p100;R=p50,a19,a5,a19,p50;bsSkinStdLabel73:0,1;cbFormatoTempoCrono:0,3');
  //Relogio
  AplicaGradeDelphi(GridPanel27, 'C=p100;R=p50,a19,a5,a19,p50;bsSkinStdLabel107:0,1;cbFormatoHora:0,3');
  //Texto Interativo: Area de Transferencia, Fonte e Paragrafo
  AplicaGradeDelphi(GridPanel64, 'C=p100;R=p33.34,p33.33,p33.33,u0;bsSkinSpeedButton39:0,0;bsSkinSpeedButton41:0,1;bsSkinSpeedButton42:0,2');
  AplicaGradeDelphi(GridPanel62, 'C=p25,p25,p25,p25;R=p25,a20,p50,a24,p25;fcTxtI0:0,1,4,1;btfsBold0:0,3;btfsItalic0:1,3;btfsUnderline0:2,3;btfsStrikeOut0:3,3');
  AplicaGradeDelphi(GridPanel63, 'C=a5,p35.25,p35.25,a5,p29.5;R=p25,a2,a20,a2,p50,a24,p25;seTxtITamanho0:1,2,2,1;cbColorTxtI0:1,5;cbColorFTxtI0:3,5,2,1;cbColorRTxtI0:2,5;bsSkinSpeedButton44:4,1,1,3');
  AplicaGradeDelphi(GridPanel65, 'C=p50,p50;R=p25,a24,p50,a24,p25;bttaLeftJustify0:0,1;bttaRightJustify0:1,1;bttaCenter0:0,3');
end;

procedure TfmIndex.CriaAbasRibbon;
const
  { 86 no Delphi; 6 px a mais para as legendas em duas linhas nao ficarem
    encostadas no icone com fontes de linha alta (Noto Sans do Mint) }
  ALT_RIBBON = 92;
  { controles que tem um TbsRibbonDivider antes deles no .dfm }
  SEPARADORES: array[0..20] of string = ('btAltColPerso', 'bsSkinSpeedButton46',
    'bsSkinSpeedButton64', 'bsSkinSpeedButton2', 'bsSkinSpeedButton63',
    'btVidOnlPExec', 'btMusicaLetra', 'bsSkinSpeedButton12N',
    'bsSkinSpeedButton6N', 'bsSkinSpeedButton12', 'bsSkinSpeedButton6',
    'cbRemoveItensAgendados', 'bsSkinSpeedButton62', 'bsSkinSpeedButton45',
    'cbCronoEl', 'btAnotTempo', 'GridPanel25', 'ckSorteioExp',
    'btImpSorteioNM', 'GridPanel21', 'btCopiaLitSel');
var
  i: Integer;
begin
  bsRibbon1.ShowTabs := False;
  FAbaBarra := TfmFaixaAbas.Create(Self);
  FAbaBarra.Parent := bsRibbon1.Parent;
  FAbaBarra.Align := alTop;
  { abas depois do botao do menu (40 px) }
  FAbaBarra.Liga(bsRibbon1, 40);
  { ordem do fluxo alTop: titulo, faixa de abas, ribbon (o conteudo vem depois) }
  FAbaBarra.Top := pnlfmBarraTituloForm.Top + pnlfmBarraTituloForm.Height;
  bsRibbon1.Top := FAbaBarra.Top + FAbaBarra.Height;
  bsRibbon1.Parent.Realign;
  bsRibbon1.Height := ALT_RIBBON;
  FLinhaRibbon := LinhaRibbon(bsRibbon1);
  {$IFNDEF MSWINDOWS}
  { No Delphi (TbsRibbon, skin 'officetab') a aba ativa sai da faixa azul e
    continua no corpo do ribbon, sem linha entre os dois. Em modo documento o
    QTabWidget nao desenha o quadro do estilo em volta das paginas (as abas
    dele ja estao ocultas: quem as desenha e o FAbaBarra) e as paginas ocupam
    o ribbon inteiro em qualquer estilo (ver TPageControl). }
  bsRibbon1.SemQuadro := True;
  bsRibbon1.HandleNeeded;
  {$ENDIF}
  FAbaFundo := clNavy;
  FAbaTxt := clWhite;
  { grupos sem moldura, com divisoria e separadores, e botoes lisos }
  RibbonDelphi(bsRibbon1);
  for i := 0 to High(SEPARADORES) do
    SeparadorAntes(TControl(FindComponent(SEPARADORES[i])));
  { grupos que nao cabem na pagina rolam com setas, como no Delphi (CanScroll) }
  RibbonRolagemInstala(bsRibbon1);
  AlinhaAtalhosRibbon;
end;

{ Atalhos do ribbon (Busca Rapida, Abas, Favoritos, contato, menu, ajuda) na
  faixa das abas, alinhados a direita, como no Delphi. A barra de titulo fica
  so com o titulo e os botoes da janela. Os handlers e PopupMenus nao mudam:
  so o pai (pnlQuickBtns) e a posicao. Anchors akTop+akRight mantem a
  distancia da borda direita ao redimensionar. }
procedure TfmIndex.AlinhaAtalhosRibbon;
var
  i, mx, my: Integer;
  bmpMenu: TBitmap;
begin
  if FAbaBarra = nil then Exit;
  pnlQuickBtns.Align := alNone;
  pnlQuickBtns.Parent := FAbaBarra.Parent;
  pnlQuickBtns.Anchors := [akTop, akRight];
  pnlQuickBtns.Top := FAbaBarra.Top;
  pnlQuickBtns.Height := FAbaBarra.Height - 1; { a ultima linha e a divisoria }
  pnlQuickBtns.Left := FAbaBarra.Parent.ClientWidth - pnlQuickBtns.Width;
  pnlQuickBtns.Color := FAbaFundo;
  for i := 0 to pnlQuickBtns.ControlCount - 1 do
    if pnlQuickBtns.Controls[i] is TSpeedButton then
      TSpeedButton(pnlQuickBtns.Controls[i]).Font.Color := FAbaTxt;
  pnlQuickBtns.BringToFront;

  { botao do menu (hamburguer) na faixa das abas, a esquerda, como no Delphi.
    Nao transparente: pinta com a cor da faixa (tema). O glyph tem chave
    magenta, entao o fundo do desenho nao depende do tema. }
  btAppMenu.Parent := FAbaBarra.Parent;
  btAppMenu.Align := alNone;
  btAppMenu.Anchors := [akTop, akLeft];
  btAppMenu.SetBounds(0, FAbaBarra.Top, 40, FAbaBarra.Height - 1);
  GarantePaineisMenu;
  btAppMenu.Transparent := False;
  btAppMenu.Color := FAbaFundo;
  { glyph com fundo da faixa (tema) e os 9 pontos brancos, como CriaGlyphMenuApp }
  bmpMenu := TBitmap.Create;
  try
    bmpMenu.SetSize(16, 16);
    bmpMenu.Canvas.Brush.Color := FAbaFundo;
    bmpMenu.Canvas.FillRect(0, 0, 16, 16);
    bmpMenu.Canvas.Brush.Color := clWhite;
    bmpMenu.Canvas.Pen.Style := psClear;
    for my := 0 to 2 do
      for mx := 0 to 2 do
        bmpMenu.Canvas.Rectangle(mx * 6, my * 6, mx * 6 + 4, my * 6 + 4);
    btAppMenu.Glyph.Assign(bmpMenu);
    btAppMenu.NumGlyphs := 1;
  finally
    bmpMenu.Free;
  end;
  btAppMenu.BringToFront;
end;

const
  ALT_ABA_CONTEUDO = 28; { altura de cada fileira das abas do conteudo }

{ Faixa de abas do CONTEUDO (Coletaneas, Sorteio, Biblia...). As abas nativas
  do Qt nao avisam o LCL quando o usuario clica nelas (ActivePage nao muda e o
  conteudo fica vazio). Escondemos a faixa nativa e desenhamos a faixa aqui,
  com clique que usa o mesmo caminho do botao da ribbon (abrePagina). }
procedure TfmIndex.CriaAbasConteudo;
var
  i: Integer;
begin
  PageControl1.ShowTabs := False;
  { sem o quadro do estilo em volta das paginas (como no ribbon, ver
    CriaAbasRibbon): a linha de cima dele separava a aba ativa da pagina. Vale
    quando o widget for criado: pedir o Handle aqui mostrava a pagina atual
    cedo demais e o SetFocus do OnShow dela falhava na abertura. }
  PageControl1.SemQuadro := True;
  FAbaConteudo := TPaintBox.Create(Self);
  FAbaConteudo.Parent := PageControl1.Parent;
  FAbaConteudo.Align := alTop;
  FAbaConteudo.Height := ALT_ABA_CONTEUDO;
  FAbaConteudo.OnResize := @AbaConteudoResize;
  FAbaConteudo.OnPaint := @AbaConteudoPaint;
  FAbaConteudo.OnMouseDown := @AbaConteudoMouseDown;
  FAbaConteudo.OnMouseMove := @AbaConteudoMouseMove;
  FAbaConteudo.OnMouseUp := @AbaConteudoMouseUp;
  FAbaConteudo.OnMouseLeave := @AbaConteudoMouseLeave;
  PageControl1.Parent.SetControlIndex(FAbaConteudo, PageControl1.Parent.GetControlIndex(PageControl1));
  { logo abaixo da ribbon: o conteudo desce 28 px. Depois da linha do ribbon
    (FLinhaRibbon): antes dela, o 1 px da linha ficava entre a aba e a pagina }
  FAbaConteudo.Top := FLinhaRibbon.Top + FLinhaRibbon.Height;
  FAbaConteudo.Visible := False; { aparece quando a primeira aba abrir }
  PageControl1.Parent.Realign;
  PageControl1.OnChange := @PageControl1MudouAba;
  { o que encosta na faixa tambem nao corta a aba ativa: o relevo dos paineis
    e apagado em PainelDaJuncaoPaint; a borda da grade e a do texto saem como
    no Localizar Musicas (CriaBarraLetras) }
  for i := 0 to PageControl1.PageCount - 1 do
    LigaPaineisDaJuncao(PageControl1.Pages[i], 0);
  RichEdit0.BorderStyle := bsNone;
  { Hinarios: a grade abaixo da busca fica como a da Localizar Musicas }
  LigaGradeLista(DBGrid1);
  LigaGradeLista(DBGrid1N);
  { e as opcoes Cantado/Playback/sem Audio ficam sem o quadro do estilo,
    como os grupos do ribbon }
  rbHinoTipo.SemMoldura;
  rbHinoTipoN.SemMoldura;
  { Videos On-line Personalizados: o mesmo TbsSkinDBGrid das listas de
    musicas no Delphi (UseSkinFont: titulo na fonte das abas, sem negrito;
    linha atual em cinza, tambem sem foco) }
  LigaGradeLista(DBGrid4);
end;

{ Paineis que podem ficar no topo da pagina (ate 3 niveis). Os que tem OnPaint
  proprio (quadro das letras) ja cuidam da juncao. }
procedure TfmIndex.LigaPaineisDaJuncao(W: TWinControl; nivel: Integer);
var
  i: Integer;
begin
  for i := 0 to W.ControlCount - 1 do
    if W.Controls[i] is TPanel then
    begin
      if not Assigned(TPanel(W.Controls[i]).OnPaint) then
        TPanel(W.Controls[i]).OnPaint := @PainelDaJuncaoPaint;
      if nivel < 2 then
        LigaPaineisDaJuncao(TWinControl(W.Controls[i]), nivel + 1);
    end;
end;

{ Painel encostado na faixa de abas: cobre a linha de cima do relevo com a cor
  do painel. Ele tambem se pinta quando muda de cor (Cor Fundo do Relogio, do
  Cronometro...) ou de lugar (painel Formatar): se a aba ativa ficou com outra
  cor, a faixa e repintada. }
procedure TfmIndex.PainelDaJuncaoPaint(Sender: TObject);
var
  p: TPanel;
  c: TControl;
  cor: TColor;
begin
  p := TPanel(Sender);
  c := p;
  while (c <> nil) and not (c is TTabSheet) do
  begin
    if c.Top > 0 then Exit;
    c := c.Parent;
  end;
  if c = nil then Exit;
  if c = tsBuscaBiblica then
    cor := ColorToRGB(Color) { mesma regra do AbaConteudoPaint }
  else
    cor := CorSobAAba(TTabSheet(c), FMeioAbaAtiva, Color);
  if (c = PageControl1.ActivePage) and (FCorAbaAtiva <> clNone) and (cor <> FCorAbaAtiva) then
    FAbaConteudo.Invalidate;
  if p.BevelOuter <> bvNone then
  begin
    if p.Color = clDefault then p.Canvas.Brush.Color := clBtnFace
    else p.Canvas.Brush.Color := p.Color;
    p.Canvas.Brush.Style := bsSolid;
    p.Canvas.FillRect(0, 0, p.Width, 1);
  end;
end;

{ Depois de uma aba ser fechada (TabVisible := False), o Qt avisa mais tarde,
  pelo laco de mensagens, que a aba atual do QTabWidget mudou. O LCL traduz
  esse aviso atrasado para "nenhuma pagina" (ActivePage = nil) ou para a
  pagina escondida, e a aba que ficou na frente aparecia em branco -- a cada
  fechamento. Aqui o estado invalido e desfeito: volta para a aba que o
  programa pos na frente. So age quando a pagina ativa e invalida, entao nao
  interfere em troca de aba feita de proposito. Fora do aviso do Qt
  (QueueAsyncCall), para nao trocar de pagina no meio do proprio aviso. }
procedure TfmIndex.PageControl1MudouAba(Sender: TObject);
begin
  if (FAbaFrente <> nil) and FAbaFrente.TabVisible and
     ((PageControl1.ActivePage = nil) or not PageControl1.ActivePage.TabVisible) then
    Application.QueueAsyncCall(@RestauraAbaFrente, 0);
end;

procedure TfmIndex.RestauraAbaFrente(Data: PtrInt);
begin
  if (FAbaFrente = nil) or not FAbaFrente.TabVisible or
     not PageControl1.HandleAllocated then
    Exit;

  if (PageControl1.ActivePage <> FAbaFrente) and
     ((PageControl1.ActivePage = nil) or not PageControl1.ActivePage.TabVisible) then
    PageControl1.ActivePage := FAbaFrente;

  if PageControl1.ActivePage <> FAbaFrente then
    Exit;

  { O LCL ja acha que esta pagina esta na frente e nao reenvia nada; o Qt,
    depois de remover a aba fechada, pode estar mostrando outra (ou o widget
    desta escondido). Reenvia o indice ao Qt e reexibe o widget da pagina. }
  TWSCustomTabControlClass(PageControl1.WidgetSetClass).SetPageIndex(
    PageControl1, PageControl1.PageIndex);
  FAbaFrente.Visible := False;
  FAbaFrente.Visible := True;
  FAbaFrente.Invalidate;
  if FAbaConteudo <> nil then
    FAbaConteudo.Invalidate;
end;

{ Largura de uma aba: texto + icone + espaco do "x" (reservado em todas). }
function TfmIndex.AbaConteudoLargura(pg: TTabSheet): Integer;
begin
  Result := FAbaConteudo.Canvas.TextWidth(pg.Caption) + 52;
  if (PageControl1.Images <> nil) and (pg.ImageIndex >= 0) then
    Result := Result + PageControl1.Images.Width + 4;
end;

{ Retangulo de cada aba: numa linha enquanto couber; senao, em fileiras como
  no Delphi (ver QuebraEmFileiras), com a da aba ativa junto da pagina. }
procedure TfmIndex.OrganizaAbasConteudo;
var
  i, w: Integer;
begin
  FAbaConteudo.Canvas.Font.Name := 'Tahoma';
  FAbaConteudo.Canvas.Font.Size := 9;
  SetLength(FRetAbas, PageControl1.PageCount);
  for i := 0 to High(FRetAbas) do
  begin
    w := 0;
    if PageControl1.Pages[i].TabVisible then
      w := AbaConteudoLargura(PageControl1.Pages[i]);
    FRetAbas[i] := Rect(0, 0, w, ALT_ABA_CONTEUDO);
  end;
  FFileirasAbas := QuebraEmFileiras(FRetAbas, FAbaConteudo.Width,
    ALT_ABA_CONTEUDO, PageControl1.ActivePageIndex);
end;

{ Chamado quando muda o conjunto de abas ou a largura, nunca na pintura. A
  troca de aba so muda as fileiras de lugar, sem mudar a altura. }
procedure TfmIndex.AjustaAlturaAbas;
var
  h: Integer;
begin
  if (FAbaConteudo = nil) or not FAbaConteudo.Visible or
     not FAbaConteudo.Parent.HandleAllocated then
    Exit;
  OrganizaAbasConteudo;
  h := FFileirasAbas * ALT_ABA_CONTEUDO;
  if FAbaConteudo.Height <> h then
  begin
    FAbaConteudo.Height := h;
    FAbaConteudo.Invalidate;
  end;
end;

procedure TfmIndex.AbaConteudoResize(Sender: TObject);
begin
  AjustaAlturaAbas;
end;

{ Fecha a aba como o "x" do Delphi (PageControl1Close): esconde, tira o item do
  menu de abas e seleciona outra aba visivel; sem abas, esconde o conteudo.

  A proxima aba e ativada ANTES de esconder a que fecha. Esconder a aba ATIVA
  (TabVisible := False) faz o LCL trocar de pagina sozinho (PageRemoved) e
  mandar o indice novo para o Qt antes de tirar a aba do QTabWidget
  (AddRemovePageHandle vem depois): o Qt recebia um indice que ainda contava
  a aba que saia, mostrava a pagina errada e, ao remove-la, trocava de pagina
  por conta propria. O abrePagina seguinte nao corrigia, porque para o LCL a
  pagina pedida ja era a ativa -- e a aba que ficava aparecia em branco, a
  cada fechamento. Com a proxima ja ativa, a aba fechada nunca e a ativa
  quando sai, e nao ha troca de pagina escondida. }
procedure TfmIndex.FechaAbaConteudo(pg: TTabSheet);
var
  i, t: Integer;
  prox: TTabSheet;
begin
  prox := nil;
  if (PageControl1.ActivePage <> nil) and (PageControl1.ActivePage <> pg)
     and PageControl1.ActivePage.TabVisible then
    { fechando uma aba que nao e a da frente: a da frente continua }
    prox := PageControl1.ActivePage
  else
    for i := PageControl1.PageCount - 1 downto 0 do
      if PageControl1.Pages[i].TabVisible and (PageControl1.Pages[i] <> pg) then
      begin
        prox := PageControl1.Pages[i];
        Break;
      end;

  if (prox <> nil) and (PageControl1.ActivePage <> prox) then
    PageControl1.ActivePage := prox;

  t := pg.Tag;
  pg.TabVisible := False;
  if (t >= 0) and (t < bsPopupMenuRibon.Items.Count) then
    bsPopupMenuRibon.Items.Delete(t);
  confereAbasAbertas();

  if prox = nil then
    FAbaFrente := nil;

  if prox <> nil then
  begin
    abrePagina(prox);
    { garantia: pagina da frente visivel e repintada }
    if PageControl1.ActivePage <> prox then
      PageControl1.ActivePage := prox;
    prox.Visible := True;
    prox.Invalidate;
    { depois que o Qt terminar de remover a aba (ver RestauraAbaFrente) }
    Application.QueueAsyncCall(@RestauraAbaFrente, 0);
  end
  else
  begin
    PageControl1.Visible := False;
    FAbaConteudo.Visible := False;
    { sem abas abertas: o foco volta para Coletaneas com as opcoes visiveis }
    PaginaMenuAtiva(bsColetaneas);
  end;
  FAbaConteudo.Invalidate;
end;

{ Faixa das abas do conteudo, harmonizada com as abas do ribbon: a aba ativa
  tem a cor da pagina e continua nela (o PageControl1 nao desenha mais o
  quadro do estilo, ver CriaAbasConteudo); a faixa e as abas inativas tambem
  ficam na cor da pagina, e a ativa e marcada por um contorno em cima e nas
  laterais, aberto embaixo, com a linha de base seguindo ate a borda direita
  (print do Delphi). Quando o topo da pagina tem outra cor (branco nas
  Coletaneas, a Cor Fundo do Relogio...), a aba ativa usa a dele: ver
  CorSobAAba. }
procedure TfmIndex.AbaConteudoPaint(Sender: TObject);
var
  c: TCanvas;
  i, ic, d, d2, aEsq, aDir, hB: Integer;
  pg: TTabSheet;
  r, ra: TRect;
  txt: string;
  cPag, cFaixa, cTxt, cLinha: TColor;
begin
  cPag := ColorToRGB(Color);
  if Lumi(cPag) > 128 then d := -20 else d := 20;
  { a faixa e as abas inativas ficam na cor da pagina, como no Delphi: quem
    separa a aba ativa e o contorno desenhado no fim }
  cFaixa := cPag;
  { contorno da aba ativa, como no Delphi (ABABAB sobre a pagina F1F1F1) }
  cLinha := CorContornoAba(cPag);
  aEsq := -1;
  aDir := -1;
  c := FAbaConteudo.Canvas;
  c.Brush.Style := bsSolid;
  c.Brush.Color := cFaixa;
  c.FillRect(0, 0, FAbaConteudo.Width, FAbaConteudo.Height);
  OrganizaAbasConteudo;
  for i := 0 to PageControl1.PageCount - 1 do
  begin
    pg := PageControl1.Pages[i];
    if not pg.TabVisible then Continue;
    txt := pg.Caption;
    ra := FRetAbas[i];
    r := ra;
    if pg = PageControl1.ActivePage then
    begin
      { a aba ativa comeca 2 px abaixo, como no Delphi, com a linha de cima }
      r.Top := r.Top + 2;
      aEsq := r.Left;
      aDir := r.Right - 1;
      FMeioAbaAtiva := (ra.Left + ra.Right) div 2;
      { na Busca Biblica o topo da pagina e a area preta da projecao, e o
        Delphi mantem a aba na cor da faixa }
      if pg = tsBuscaBiblica then
        FCorAbaAtiva := cPag
      else
        FCorAbaAtiva := CorSobAAba(pg, FMeioAbaAtiva, cPag);
      c.Brush.Color := FCorAbaAtiva;
    end
    else if pg = FHoverAba then
      c.Brush.Color := RGB(EnsureRange(Red(cPag) + d * 3 div 5, 0, 255),
        EnsureRange(Green(cPag) + d * 3 div 5, 0, 255), EnsureRange(Blue(cPag) + d * 3 div 5, 0, 255))
    else
      c.Brush.Color := cFaixa;
    if Lumi(c.Brush.Color) > 128 then cTxt := RGB($1F, $1F, $1F) else cTxt := clWhite;
    c.Font.Color := cTxt;
    c.FillRect(r);
    c.Brush.Style := bsClear;
    { esticada (varias fileiras): icone e texto no meio, como no Delphi }
    ic := ra.Left + 10 + (ra.Right - ra.Left - AbaConteudoLargura(pg)) div 2;
    d2 := (ra.Top + ra.Bottom) div 2;
    if (PageControl1.Images <> nil) and (pg.ImageIndex >= 0) then
    begin
      PageControl1.Images.Draw(c, ic, d2 - PageControl1.Images.Height div 2, pg.ImageIndex);
      ic := ic + PageControl1.Images.Width + 4;
    end;
    c.TextOut(ic, d2 - c.TextHeight(txt) div 2, txt);
    { "x" de fechar em todas as abas, para fechar sem trocar de aba; sob o
      mouse ganha um fundo vermelho (mais escuro enquanto apertado) }
    ic := r.Right - 11;
    if (pg = FHoverAba) and FHoverFechar then
    begin
      c.Brush.Style := bsSolid;
      if pg = FFecharApertado then c.Brush.Color := RGB($A8, $0F, $1C)
      else c.Brush.Color := RGB($E8, $11, $23);
      c.FillRect(ic - 7, d2 - 7, ic + 8, d2 + 8);
      c.Pen.Color := clWhite;
    end
    else
      c.Pen.Color := cTxt;
    c.Pen.Width := 1;
    c.Line(ic - 3, d2 - 3, ic + 4, d2 + 4);
    c.Line(ic + 3, d2 - 3, ic - 4, d2 + 4);
    c.Brush.Style := bsSolid;
  end;
  { contorno da aba ativa (em cima e nas laterais, aberto embaixo para emendar
    na pagina) e a linha de base da faixa, fora dela, ate a borda direita }
  hB := FAbaConteudo.Height - 1;
  c.Pen.Color := cLinha;
  c.Pen.Width := 1;
  if aEsq >= 0 then
  begin
    { a ativa esta sempre na fileira de baixo }
    d2 := FAbaConteudo.Height - ALT_ABA_CONTEUDO + 2;
    c.Line(aEsq, hB, aEsq, d2);
    c.Line(aEsq, d2, aDir, d2);
    c.Line(aDir, d2, aDir, hB + 1);
    if aEsq > 0 then
      c.Line(0, hB, aEsq, hB);
    c.Line(aDir, hB, FAbaConteudo.Width, hB);
  end
  else
    c.Line(0, hB, FAbaConteudo.Width, hB);
end;

{ aba sob o ponto (nil fora delas); noX = nos 20 px do "x" }
function TfmIndex.AbaConteudoNoPonto(MX, MY: Integer; out noX: Boolean): TTabSheet;
var
  i: Integer;
begin
  Result := nil;
  noX := False;
  OrganizaAbasConteudo;
  for i := 0 to High(FRetAbas) do
    if PtInRect(FRetAbas[i], Point(MX, MY)) then
    begin
      noX := MX >= FRetAbas[i].Right - 20;
      Exit(PageControl1.Pages[i]);
    end;
end;

procedure TfmIndex.RealcaAbaConteudo(pg: TTabSheet; noX: Boolean);
begin
  if (pg = FHoverAba) and (noX = FHoverFechar) then Exit;
  FHoverAba := pg;
  FHoverFechar := noX;
  FAbaConteudo.Invalidate;
end;

procedure TfmIndex.AbaConteudoMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; MX, MY: Integer);
var
  pg: TTabSheet;
  noX: Boolean;
begin
  if Button <> mbLeft then Exit;
  pg := AbaConteudoNoPonto(MX, MY, noX);
  if pg = nil then Exit;
  if noX then
  begin
    FFecharApertado := pg;
    RealcaAbaConteudo(pg, True);
    FAbaConteudo.Invalidate;
  end
  else
  begin
    abrePagina(pg);
    { as fileiras trocam de lugar: o realce antigo nao vale mais }
    if FFileirasAbas > 1 then FHoverAba := nil;
    FAbaConteudo.Invalidate;
  end;
end;

procedure TfmIndex.AbaConteudoMouseMove(Sender: TObject; Shift: TShiftState; MX, MY: Integer);
var
  pg: TTabSheet;
  noX: Boolean;
begin
  pg := AbaConteudoNoPonto(MX, MY, noX);
  RealcaAbaConteudo(pg, (pg <> nil) and noX);
end;

{ o "x" fecha ao soltar sobre ele (da para desistir arrastando para fora) }
procedure TfmIndex.AbaConteudoMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; MX, MY: Integer);
var
  pg: TTabSheet;
  noX: Boolean;
begin
  if (Button <> mbLeft) or (FFecharApertado = nil) then Exit;
  pg := AbaConteudoNoPonto(MX, MY, noX);
  if (pg = FFecharApertado) and noX then
  begin
    FFecharApertado := nil;
    FHoverAba := nil;
    FechaAbaConteudo(pg);
  end
  else
  begin
    FFecharApertado := nil;
    FAbaConteudo.Invalidate;
  end;
end;

procedure TfmIndex.AbaConteudoMouseLeave(Sender: TObject);
begin
  RealcaAbaConteudo(nil, False);
end;

procedure TfmIndex.AplicaTemaPagina;
begin
  if FTemaEscuro then
    pnlAppMenu.Color := FPgBg
  else
    pnlAppMenu.Color := 15856113; // F1F1F1 (fundo claro fixo do Delphi)
  if bsAppMenu1.ActivePage <> nil then
    ReaplicaCoresFixas(bsAppMenu1.ActivePage);
end;

procedure TfmIndex.rbDirecaoClick(Sender: TObject);
begin
  txtDecr.Enabled := (rbDirecao.ItemIndex = 1);

  //CanFocus cobre página ainda não exibida: focar controle invisível levanta
  //exceção, e este handler é chamado por carregaConfiguracoes antes de a
  //aba do cronômetro aparecer alguma vez
  if txtDecr.Enabled and txtDecr.CanFocus then
    txtDecr.Setfocus;

  //Só zera quando a direção foi trocada pelo usuário, não durante a carga das
  //configurações (que reaplica o mesmo valor a cada redimensionamento da janela)
  if not carrega_opc then
    btZerarCronoClick(Sender);

  gravaParam('Cronometro', 'Direcao', IntToStr(rbDirecao.ItemIndex));
end;

function TfmIndex.RecursiveDelete(FullPath: String;nivel: integer): Boolean;
Var
  sr : TSearchRec;
  iRetorno : Integer;
begin
  Result := False;
  FullPath := IncludeTrailingPathDelimiter(FullPath);
  if not(DirectoryExists(FullPath)) then
    Exit;

  {$IFNDEF MSWINDOWS}
  { Port: no Linux '*.*' so acha nomes com ponto, o atributo de pasta nao vem
    so como faDirectory e o FindFirst corta o nome no '\' (zips do Windows);
    as pastas ~edit_/~read_ ficavam no temp. Veja uApagaPasta. }
  Result := ApagaConteudoPasta(FullPath, nivel > 0);
  Exit;
  {$ENDIF}
  iRetorno := FindFirst(FullPath + '*.*', faAnyFile, sr);
  while iRetorno = 0 do
  begin
    if (sr.Name <> '.') and (sr.Name <> '..') then
      if sr.Attr = faDirectory then
        RecursiveDelete(FullPath + sr.Name,nivel+1)
      else
      begin
        {$IFDEF MSWINDOWS}
        if GetFileAttributes(PWideChar(FullPath + sr.Name)) > 0 then
          SetFileAttributes(PWideChar(FullPath + sr.Name), 0);
        DeleteFile(PWideChar(FullPath + sr.Name));
        {$ELSE}
        { Port: atributo somente-leitura do Windows nao se aplica; so remove }
        DeleteFile(FullPath + sr.Name);
        {$ENDIF}
      end;
      iRetorno := FindNext(sr);
  end;
  FindClose(sr);
  if (nivel > 0) then
    Result := RemoveDir(FullPath)
end;

procedure TfmIndex.refreshCalendar;
//var
//  data: TDate;
begin
//  data := MonthCalendar1.Date;
//  MonthCalendar1.Visible := False;
//  MonthCalendar1.Date := IncMonth(data,12);
//  MonthCalendar1.Date := data;
//  MonthCalendar1.Visible := True;
end;

procedure TfmIndex.ckMonitorJanelaClick(Sender: TObject);
begin
  if ckMonitorJanela.Checked then
    gravaParam('Config', 'MonitorTelaCheia', '1')
  else
    gravaParam('Config', 'MonitorTelaCheia', '0');
end;

procedure TfmIndex.ckSlideFormatPersoExtClick(Sender: TObject);
begin
  if ckSlideFormatPersoExt.Checked then
    gravaParam('Musicas', 'ExternoPersonalizado', '1')
  else
    gravaParam('Musicas', 'ExternoPersonalizado', '0');
end;

procedure TfmIndex.ckSlideImgFormatPersoClick(Sender: TObject);
begin
  { uma troca de altura so, ja com a final (AjustaLinhaFundo): duas trocas
    seguidas com a pagina rolada desencontravam as linhas no Qt }
  bsFormatSlideImgPerso.Visible := False;
  if ckSlideImgFormatPerso.Checked
    then AjustaLinhaFundo
    else AlturaLinhaOpcoes(bsFormatSlImgPerso, 24);
  bsFormatSlideImgPerso.Visible := ckSlideImgFormatPerso.Checked;
  { a linha pode ter acabado de criar o combo Posicao: icones dele }
  if ckSlideImgFormatPerso.Checked and pnlAppMenu.Visible then
    IconesPosicaoImagem(bsFormatSlideImgPerso, DM.ico_16x16, 92);
  if ckSlideImgFormatPerso.Checked then
    gravaParam('Musicas', 'FundoPersonalizado', '1')
  else
    gravaParam('Musicas', 'FundoPersonalizado', '0');
end;

procedure TfmIndex.ckSlideTxtFormatPersoClick(Sender: TObject);
begin
  bsFormatSlidePerso.Visible := False;
  if ckSlideTxtFormatPerso.Checked
    then AlturaLinhaOpcoes(bsFormatSlPerso, 72)
    else AlturaLinhaOpcoes(bsFormatSlPerso, 24);
  bsFormatSlidePerso.Visible := ckSlideTxtFormatPerso.Checked;
  if ckSlideTxtFormatPerso.Checked then
    gravaParam('Musicas', 'TextoPersonalizado', '1')
  else
    gravaParam('Musicas', 'TextoPersonalizado', '0');
end;

procedure TfmIndex.ckMusicaFundoTransparenteClick(Sender: TObject);
begin
  if ckMusicaFundoTransparente.Checked then
    gravaParam('Musicas', 'FundoTransparente', '1')
  else
    gravaParam('Musicas', 'FundoTransparente', '0');
end;

procedure TfmIndex.ckMusicaJanelaClick(Sender: TObject);
begin
  if ckMusicaJanela.Checked then
    gravaParam('Musicas', 'MonitorTelaCheia', '1')
  else
    gravaParam('Musicas', 'MonitorTelaCheia', '0');
end;

procedure TfmIndex.ckMusicaOperadorClick(Sender: TObject);
begin
  if ckMusicaOperador.Checked then
    gravaParam('Musicas', 'ModoOperador', '1')
  else
    gravaParam('Musicas', 'ModoOperador', '0');
end;

procedure TfmIndex.ckMusicaRetornoClick(Sender: TObject);
begin
  bsFormatSlideRetorno.Visible := False;
  if ckMusicaRetorno.Checked
    then AlturaLinhaOpcoes(bsFormatSlRetorno, 48)
    else AlturaLinhaOpcoes(bsFormatSlRetorno, 24);
  bsFormatSlideRetorno.Visible := ckMusicaRetorno.Checked;
  if ckMusicaRetorno.Checked then
    gravaParam('Musicas', 'ModoRetorno', '1')
  else
    gravaParam('Musicas', 'ModoRetorno', '0');
end;

procedure TfmIndex.ckMusicaTituloSlideClick(Sender: TObject);
begin
  if ckMusicaTituloSlide.Checked then
    gravaParam('Musicas', 'TituloSlide', '1')
  else
    gravaParam('Musicas', 'TituloSlide', '0');
end;

procedure TfmIndex.ckMusicaNumeroHinoClick(Sender: TObject);
begin
  if ckMusicaNumeroHino.Checked then
    gravaParam('Musicas', 'NumeroHino', '1')
  else
    gravaParam('Musicas', 'NumeroHino', '0');
end;

procedure TfmIndex.ckMusicaTopoClick(Sender: TObject);
begin
  if ckMusicaTopo.Checked then
    gravaParam('Musicas', 'Topo', '1')
  else
    gravaParam('Musicas', 'Topo', '0');
end;

procedure TfmIndex.ckPlayerAudioClick(Sender: TObject);
begin
  if ckPlayerAudio.Checked then
    gravaParam('Player', 'Audio', '1')
  else
    gravaParam('Player', 'Audio', '0');
end;

procedure TfmIndex.ckPlayerTelaCheiaClick(Sender: TObject);
begin
  if ckPlayerTelaCheia.Checked then
    gravaParam('Player', 'MonitorTelaCheia', '1')
  else
    gravaParam('Player', 'MonitorTelaCheia', '0');
end;

procedure TfmIndex.ckPlayerVideoClick(Sender: TObject);
begin
  if ckPlayerVideo.Checked then
    gravaParam('Player', 'Video', '1')
  else
    gravaParam('Player', 'Video', '0');
end;

procedure TfmIndex.ckSorteioExpClick(Sender: TObject);
begin
  if carrega_opc then
    Exit;

  if ckSorteioExp.Checked[0] then
    gravaParam('Sorteio', 'Numeros Sorteio (Extendido)', '1')
  else
    gravaParam('Sorteio', 'Numeros Sorteio (Extendido)', '0');

  if ckSorteioExp.Checked[1] then
    gravaParam('Sorteio', 'Numeros Sorteados (Extendido)', '1')
  else
    gravaParam('Sorteio', 'Numeros Sorteados (Extendido)', '0');

  copiaDadosTelaExtendida;
end;

procedure TfmIndex.ckMesmaJanelaClick(Sender: TObject);
begin
  if ckMesmaJanela.Checked then
    gravaParam('Config', 'ckMesmaJanela', '1')
  else
    gravaParam('Config', 'ckMesmaJanela', '0');
end;

procedure TfmIndex.bsSkinSpeedButton10Click(Sender: TObject);
begin
  abrePagina(tsBuscaBiblica);
end;

procedure TfmIndex.bsSkinSpeedButton12Click(Sender: TObject);
begin
  if DM.qrHINOS.RecordCount <= 0 then
  begin
    application.MessageBox('Hino não encontrado!', TITULO, mb_ok + mb_iconerror);
    Exit;
  end;
  abreLetra(DM.qrHINOS.FieldByName('ID').AsInteger, txtHino.Text);
end;

procedure TfmIndex.bsSkinSpeedButton12NClick(Sender: TObject);
begin
  if DM.qrHINOSN.RecordCount <= 0 then
  begin
    application.MessageBox('Hino não encontrado!', TITULO, mb_ok + mb_iconerror);
    Exit;
  end;
  abreLetra(DM.qrHINOSN.FieldByName('ID').AsInteger, txtHino.Text);
end;

procedure TfmIndex.bsSkinSpeedButton13Click(Sender: TObject);
begin
  if DM.qrHINOS.RecordCount <= 0 then
  begin
    application.MessageBox('Hino não encontrado!', TITULO, mb_ok + mb_iconerror);
    Exit;
  end;

  if TComponent(Sender).Tag = 1
    then abreArquivoMusica(DM.qrHINOS.fieldbyname('ID').AsInteger,DM.qrHINOS.fieldbyname('ALBUM').AsString,DM.qrHINOS.fieldbyname('URL').AsString)
    else abreArquivoMusica(DM.qrHINOS.fieldbyname('ID').AsInteger,DM.qrHINOS.fieldbyname('ALBUM').AsString,DM.qrHINOS.fieldbyname('URL_INSTRUMENTAL').AsString);
end;

procedure TfmIndex.bsSkinSpeedButton13NClick(Sender: TObject);
begin
  if DM.qrHINOSN.RecordCount <= 0 then
  begin
    application.MessageBox('Hino não encontrado!', TITULO, mb_ok + mb_iconerror);
    Exit;
  end;

  if TComponent(Sender).Tag = 1
    then abreArquivoMusica(DM.qrHINOSN.fieldbyname('ID').AsInteger,DM.qrHINOSN.fieldbyname('ALBUM').AsString,DM.qrHINOSN.fieldbyname('URL').AsString)
    else abreArquivoMusica(DM.qrHINOSN.fieldbyname('ID').AsInteger,DM.qrHINOSN.fieldbyname('ALBUM').AsString,DM.qrHINOSN.fieldbyname('URL_INSTRUMENTAL').AsString);
end;

procedure TfmIndex.bsSkinSpeedButton14Click(Sender: TObject);
begin
  abrePagina(tsBuscaMusica);
//  ckgColetaneas.ItemIndex := 0;
end;

procedure TfmIndex.bsSkinSpeedButton16Click(Sender: TObject);
begin
  abrePagina(tsDoxologia);
end;

procedure TfmIndex.btBibVersAntClick(Sender: TObject);
begin
  if (trim(busBibliaVersiculo.Text) <> '') then
  begin
    loadCol.Strings.Values['BIBLIA_VERSICULO'] := '0';
    busBibliaVersiculo.Text := '';
    busBibliaVersiculoChange(Sender);
  end;
  if (loadCol.Strings.Values['BIBLIA_P_LIVRO'] <> loadCol.Strings.Values['BIBLIA_LIVRO']) then
  begin
    loadCol.Strings.Values['BIBLIA_LIVRO'] := loadCol.Strings.Values['BIBLIA_P_LIVRO'];
    loadCol.Strings.Values['BIBLIA_LIVRO_SIGLA'] := loadCol.Strings.Values['BIBLIA_P_LIVRO_SIGLA'];
    loadCol.Strings.Values['BIBLIA_LIVRO_NOME'] := loadCol.Strings.Values['BIBLIA_P_LIVRO_NOME'];
    loadCol.Strings.Values['BIBLIA_CAPITULO'] := loadCol.Strings.Values['BIBLIA_P_CAPITULO'];
    DBCtrlGridBibliaLivroClick(Sender);
  end;
  if (loadCol.Strings.Values['BIBLIA_P_CAPITULO'] <> loadCol.Strings.Values['BIBLIA_CAPITULO']) then
  begin
    loadCol.Strings.Values['BIBLIA_CAPITULO'] := loadCol.Strings.Values['BIBLIA_P_CAPITULO'];
    DBCtrlGridBibliaCapituloClick(Sender);
  end;

  if (loadCol.Strings.Values['BIBLIA_P_VERSICULO'] = '0')
    then loadCol.Strings.Values['BIBLIA_P_VERSICULO'] := '1';

  DM.qrBIBLIA_VERSICULOS.Locate('VERSICULO',menorLista(loadCol.Strings.Values['BIBLIA_P_VERSICULO']),[]);
  DM.qrBIBLIA_VERSICULOS.Prior;
  if (DM.qrBIBLIA_VERSICULOS.Bof) then
  begin
    DM.qrBIBLIA_CAPITULOS.Locate('CAPITULO',loadCol.Strings.Values['BIBLIA_P_CAPITULO'],[]);
    DM.qrBIBLIA_CAPITULOS.Prior;
    if (DM.qrBIBLIA_CAPITULOS.Bof) then
    begin
      DM.qrBIBLIA_LIVROS.Locate('ID',loadCol.Strings.Values['BIBLIA_P_LIVRO'],[]);
      DM.qrBIBLIA_LIVROS.Prior;
      if (DM.qrBIBLIA_LIVROS.Bof) then
      begin
        DM.qrBIBLIA_LIVROS.Last;
        //O fim da consulta pode ser preenchimento de coluna: volta até um livro
        while livroEmBranco and not DM.qrBIBLIA_LIVROS.Bof do
          DM.qrBIBLIA_LIVROS.Prior;
      end;
      DBCtrlGridBibliaLivroClick(Sender);
      DM.qrBIBLIA_CAPITULOS.Last;
      //O fim da consulta pode ser preenchimento de coluna: volta até um capítulo
      while capituloEmBranco and not DM.qrBIBLIA_CAPITULOS.Bof do
        DM.qrBIBLIA_CAPITULOS.Prior;
    end;
    DBCtrlGridBibliaCapituloClick(Sender);
    DM.qrBIBLIA_VERSICULOS.Last;
  end;
  DBCtrlGridBibliaVersiculoClick(Sender);
end;

procedure TfmIndex.btBibVersSegClick(Sender: TObject);
begin
  if (trim(busBibliaVersiculo.Text) <> '') then
  begin
    loadCol.Strings.Values['BIBLIA_VERSICULO'] := '0';
    busBibliaVersiculo.Text := '';
    busBibliaVersiculoChange(Sender);
  end;
  if (loadCol.Strings.Values['BIBLIA_P_LIVRO'] <> loadCol.Strings.Values['BIBLIA_LIVRO']) then
  begin
    loadCol.Strings.Values['BIBLIA_LIVRO'] := loadCol.Strings.Values['BIBLIA_P_LIVRO'];
    loadCol.Strings.Values['BIBLIA_LIVRO_SIGLA'] := loadCol.Strings.Values['BIBLIA_P_LIVRO_SIGLA'];
    loadCol.Strings.Values['BIBLIA_LIVRO_NOME'] := loadCol.Strings.Values['BIBLIA_P_LIVRO_NOME'];
    loadCol.Strings.Values['BIBLIA_CAPITULO'] := loadCol.Strings.Values['BIBLIA_P_CAPITULO'];
    DBCtrlGridBibliaLivroClick(Sender);
  end;
  if (loadCol.Strings.Values['BIBLIA_P_CAPITULO'] <> loadCol.Strings.Values['BIBLIA_CAPITULO']) then
  begin
    loadCol.Strings.Values['BIBLIA_CAPITULO'] := loadCol.Strings.Values['BIBLIA_P_CAPITULO'];
    DBCtrlGridBibliaCapituloClick(Sender);
  end;

  if (loadCol.Strings.Values['BIBLIA_P_VERSICULO'] = '0')
    then loadCol.Strings.Values['BIBLIA_P_VERSICULO'] := '1';

  DM.qrBIBLIA_VERSICULOS.Locate('VERSICULO',maiorLista(loadCol.Strings.Values['BIBLIA_P_VERSICULO']),[]);
  DM.qrBIBLIA_VERSICULOS.Next;
  if (DM.qrBIBLIA_VERSICULOS.Eof) then
  begin
    DM.qrBIBLIA_CAPITULOS.Locate('CAPITULO',loadCol.Strings.Values['BIBLIA_P_CAPITULO'],[]);
    DM.qrBIBLIA_CAPITULOS.Next;
    //Preenchimento de coluna depois do último capítulo vale como fim da lista
    if (DM.qrBIBLIA_CAPITULOS.Eof) or capituloEmBranco then
    begin
      DM.qrBIBLIA_LIVROS.Locate('ID',loadCol.Strings.Values['BIBLIA_P_LIVRO'],[]);
      DM.qrBIBLIA_LIVROS.Next;
      //Preenchimento de coluna depois do último livro vale como fim da lista
      if (DM.qrBIBLIA_LIVROS.Eof) or livroEmBranco then
      begin
        DM.qrBIBLIA_LIVROS.First;
      end;
      DBCtrlGridBibliaLivroClick(Sender);
      DM.qrBIBLIA_CAPITULOS.First;
    end;
    DBCtrlGridBibliaCapituloClick(Sender);
    DM.qrBIBLIA_VERSICULOS.First;
  end;
  DBCtrlGridBibliaVersiculoClick(Sender);
end;

procedure TfmIndex.bsSkinSpeedButton1Click(Sender: TObject);
begin
  fIniciando.AppCreateForm(TfEditorSlides, fEditorSlides);
  fEditorSlides.Show;
end;

procedure TfmIndex.bsSkinSpeedButton20Click(Sender: TObject);
begin
  abrePagina(tsPersonalizadas);
end;

procedure TfmIndex.bsSkinSpeedButton23Click(Sender: TObject);
var
  url: string;
begin
  url := fmIndex.param.Strings.Values['form'+fIniciando.LANG];
  if (url = '') then
    Application.MessageBox(PChar('Não foi possível acessar o formulário de contato! Acesse o formulário em https://louovorja.com.br!'), fmIndex.TITULO, mb_ok + mb_iconinformation)
  else
    ShellExecute(handle, nil, PChar(url), nil, nil, SW_MAXIMIZE);
(*
  fIniciando.AppCreateForm(TfEnviaMensagem, fEnviaMensagem);
  fEnviaMensagem.edAssunto.Text := 'Erro no Hino "' + DM.qrHINOS.FieldByName('NOME_COM').AsString + '"';
  fEnviaMensagem.param := 'MUSICA.ID=' + DM.qrHINOS.FieldByName('ID').AsString;
  fEnviaMensagem.mmMensagem.Lines.Add('Especifique o erro:');
  fEnviaMensagem.mmMensagem.Lines.Add('(    ) Erro nos tempos dos slides');
  fEnviaMensagem.mmMensagem.Lines.Add('(    ) Erro de ortografia');
  fEnviaMensagem.mmMensagem.Lines.Add('(    ) Imagem inapropriada');
  fEnviaMensagem.mmMensagem.Lines.Add('(    ) Outro: [especifique]');
  fEnviaMensagem.mmMensagem.Lines.Add('');
  fEnviaMensagem.mmMensagem.Lines.Add('[Informe aqui mais detalhes]');
  fEnviaMensagem.ShowModal;    *)
end;

procedure TfmIndex.bsSkinSpeedButton24Click(Sender: TObject);
var
  i, j: Integer;
  id: string;
  url: string;
  nome: string;
  arquivos: TStringList;
begin
  arquivos := TStringList.Create;
  ExtractStrings(['|'], [], PChar(openDialog('arquivo', '', '',true)), arquivos);

  for i := 0 to arquivos.Count - 1 do
  begin
    id := FormatDateTime('ddmmyyyyhhnnsszzz', Now);
    while (DM.cdsCOLETANEAS_PERSO.Locate('ID', id, [])) do
    begin
      id := FormatDateTime('ddmmyyyyhhnnsszzz', Now);
      Sleep(100);
    end;

    j := 0;
    nome := ChangeFileExt(ExtractFileName(arquivos[i]), '');
    while (DM.cdsCOLETANEAS_PERSO.Locate('NOME', nome, [])) do
    begin
      j := j + 1;
      nome := ChangeFileExt(ExtractFileName(arquivos[i]), '') + inttostr(j);
    end;

    txtUrlInfoColetV.Text := '';
    url := verificaURL(arquivos[i], txtUrlInfoColetV);

    DM.cdsCOLETANEAS_PERSO.Append;
    DM.cdsCOLETANEAS_PERSO.FieldByName('ID').Value := id;
    DM.cdsCOLETANEAS_PERSO.FieldByName('NOME').Value := nome;
    DM.cdsCOLETANEAS_PERSO.FieldByName('URL_INFO').Value := txtUrlInfoColetV.Text;
    DM.cdsCOLETANEAS_PERSO.FieldByName('URL').Value := url;
    DM.cdsCOLETANEAS_PERSO.FieldByName('IMAGEM_INFO').Value := '';
    DM.cdsCOLETANEAS_PERSO.FieldByName('IMAGEM').Value := '';
    DM.cdsCOLETANEAS_PERSO.Post;
  end;

  if arquivos.Count > 0 then
  begin
    loadCol.Strings.Values['PERSO'] := '';
    tsPersonalizadasShow(Sender);
  end;
end;

procedure TfmIndex.bsSkinSpeedButton25Click(Sender: TObject);
begin
  abrePagina(tsCronoCulto);
end;

procedure TfmIndex.bsSkinSpeedButton26Click(Sender: TObject);
begin
  abrePagina(tsLiturgia);
end;

procedure TfmIndex.bsSkinSpeedButton27Click(Sender: TObject);
begin
  abrePagina(tsPainelD);
end;


procedure TfmIndex.bsSkinSpeedButton29Click(Sender: TObject);
begin
  abrePagina(tsCronometro);
end;

procedure TfmIndex.bsSkinSpeedButton2Click(Sender: TObject);
begin
  abrePagina(tsMusicasInfantis);
end;

procedure TfmIndex.btAddColPersoClick(Sender: TObject);
begin
  pnlAddColPerso.Visible := not pnlAddColPerso.Visible;
  btAddColPerso.Down := pnlAddColPerso.Visible;
  loadCol.Strings.Values['PERSO'] := '';
  tsPersonalizadasShow(Sender);
  if pnlAddColPerso.Visible then
  begin
    txtColetanea.text := '';
    txtUrlInfoColet.text := '';
    txtAbrirColet.text := '';
    txtImgInfoColet.text := '';
    txtCapaColet.text := '';
    txtAbrirColet.SetFocus;
  end;
end;

procedure TfmIndex.btAltColPersoClick(Sender: TObject);
begin
  pnlAltColPerso.Visible := not pnlAltColPerso.Visible;
  btAltColPerso.Down := pnlAltColPerso.Visible;
  loadCol.Strings.Values['PERSO'] := '';
  tsPersonalizadasShow(Sender);
  if pnlAltColPerso.Visible then
  begin
    cbColetaneasPerso.KeyValue := -1;
    cbColetaneasPerso.Enabled := True;
    txtColetanea2.text := '';
    txtUrlInfoColet2.text := '';
    txtAbrirColet2.text := '';
    txtImgInfoColet2.text := '';
    txtCapaColet2.text := '';
    txtAbrirColet2.SetFocus;
  end;
end;

procedure TfmIndex.btAbreHinosClick(Sender: TObject);
begin
  abrePagina(tsHinario);
end;

procedure TfmIndex.btAbreHinosNClick(Sender: TObject);
begin
  abrePagina(tsHinarioN);
end;

procedure TfmIndex.btAbreSaveVideoOn(campo: TEdit);
begin
  if (campo.Text = '') then
  begin
    application.MessageBox(PChar('Digite a URL ou ID do vídeo do Youtube!'), titulo, mb_ok + MB_ICONEXCLAMATION);
    campo.SetFocus;
    exit;
  end;

  btColetaneasOnlinePersoClick(nil);
  txtNomeVideoOn3.Text := '';
  txtUrlVideoOn3.Text := campo.Text;
  campo.Text := '';
  txtNomeVideoOn3.SetFocus;
end;

procedure TfmIndex.bsSkinSpeedButton30Click(Sender: TObject);
begin
  abrePagina(tsSorteio);
end;

procedure TfmIndex.bsSkinSpeedButton31Click(Sender: TObject);
begin
  abrePagina(tsTextoInterativo);
end;

procedure TfmIndex.bsSkinSpeedButton37Click(Sender: TObject);
var
  url: string;
begin
  url := fmIndex.param.Strings.Values['form'+fIniciando.LANG];
  if (url = '') then
    Application.MessageBox(PChar('Não foi possível acessar o formulário de contato! Acesse o formulário em https://louovorja.com.br!'), fmIndex.TITULO, mb_ok + mb_iconinformation)
  else
    ShellExecute(handle, nil, PChar(url), nil, nil, SW_MAXIMIZE);
end;

procedure TfmIndex.btErroClick(Sender: TObject);
var
url:string;
begin
  url := fmIndex.param.Strings.Values['form'+fIniciando.LANG];
  if (url = '') then
    Application.MessageBox(PChar('Não foi possível acessar o formulário de contato! Acesse o formulário em https://louovorja.com.br!'), fmIndex.TITULO, mb_ok + mb_iconinformation)
  else
    ShellExecute(handle, nil, PChar(url), nil, nil, SW_MAXIMIZE);
(*  fIniciando.AppCreateForm(TfEnviaMensagem, fEnviaMensagem);
  fEnviaMensagem.edAssunto.Text := 'Sugestão de Música para a Categoria "' + lblDoxologiaCate.Caption + '"';
  fEnviaMensagem.param := 'DOXOLOGIA=' + lblDoxologiaCate.Caption;
  fEnviaMensagem.mmMensagem.Lines.Add('Música a ser sugerida para esta categoria: [Especifique]');
  fEnviaMensagem.ShowModal;    *)
end;

procedure TfmIndex.btExecSQLClick(Sender: TObject);
begin
  DM.qrBD.Close;
  DM.qrBD.SQL.Clear;
  DM.qrBD.SQL.Text := mmBD.Text;
  DM.qrBD.Open;

  AjustaLarguraCamposDBGrid(bsSkinDBGrid2);
end;

procedure TfmIndex.btExecVideoOn(campo: TEdit; limpa: Boolean);
var
  videoID: string;
begin
  videoID := trim(campo.Text);

  if (videoID = '') then
  begin
    application.MessageBox(PChar('Digite a URL ou ID do vídeo do Youtube!'), titulo, mb_ok + MB_ICONEXCLAMATION);
    campo.SetFocus;
    exit;
  end;

  videoID := getVideoID(videoID);

  if (limpa = True) then
    campo.Text := '';
  abreVideoOn(videoID, 'Vídeo do Youtube');
end;

procedure TfmIndex.btExibeTxtPainelDClick(Sender: TObject);
begin
  pnlTxtPainelD.DoubleBuffered := True;
  lmdTxtPainelD.Caption := mmPainelD.Text;
  copiaDadosTelaExtendida;
  pnlTxtPainelD.DoubleBuffered := False;
end;

procedure TfmIndex.bsSkinSpeedButton38Click(Sender: TObject);
var
  arq: string;
begin
  arq := openDialog('arquivo', 'Formato Rich Text (*.rtf)|*.rtf|Arquivos de Texto (*.txt)|*.txt|Todos os Arquivos (*.*)|*.*');
  if arq <> '' then
  begin
    //.rtf do Windows com a formatacao; .txt como texto (BytesParaTexto)
    TRCarrega(RichEdit0, arq);
    copiaDadosTelaExtendida;
  end;
end;

procedure TfmIndex.bsSkinSpeedButton39Click(Sender: TObject);
var
  ntag: integer;
  RichEdit: TMemo;
begin
  ntag := TSpeedButton(Sender).Tag;
  RichEdit := TMemo(FindComponent('RichEdit'+inttostr(ntag)));
  RichEdit.CutToClipboard;
end;

procedure TfmIndex.bsSkinSpeedButton3NClick(Sender: TObject);
begin
  if DM.qrHINOSN.RecordCount <= 0 then
  begin
    application.MessageBox('Hino não encontrado!', TITULO, mb_ok + mb_iconerror);
    Exit;
  end;

  if TComponent(Sender).Tag = 1
    then abreArquivoMusica(DM.qrHINOSN.fieldbyname('ID').AsInteger,DM.qrHINOSN.fieldbyname('ALBUM').AsString,DM.qrHINOSN.fieldbyname('URL').AsString)
    else abreArquivoMusica(DM.qrHINOSN.fieldbyname('ID').AsInteger,DM.qrHINOSN.fieldbyname('ALBUM').AsString,DM.qrHINOSN.fieldbyname('URL_INSTRUMENTAL').AsString);
end;

procedure TfmIndex.btImpSorteioNMClick(Sender: TObject);
var
  i: Integer;
  arq: string;
begin
  arq := openDialog('texto', '', '');
  paramtemp.Lines.Clear;

  if Trim(arq) <> '' then
  begin
    paramtemp.Lines := arquivoCodificado(arq);

    for i := 0 to paramtemp.Lines.Count - 1 do
    begin
      try
        opSort_Nm.Text := paramtemp.Lines[i];
        btAddSorteioNMClick(nil);
      except
      end;
    end;
  end;
end;

procedure TfmIndex.btFormatClick(Sender: TObject);
var
  ntag: integer;
  pwd: string;
begin
  if TSpeedButton(Sender).Down then
  begin
    pwd := lerParam('Senha', 'Formatacao', '');

    if Trim(pwd) <> '' then
    begin
      application.MessageBox('O administrador do sistema bloqueou o acesso à este recurso! Para continuar, será necessário colocar a senha de acesso!', titulo, mb_ok + MB_ICONINFORMATION);

      DM.pwd.Password := '';
      DM.pwd.Execute;

      if (DM.pwd.Password = '') then
      begin
        TSpeedButton(Sender).Down := False;
        exit;
      end;

      if (DM.pwd.Password = pwd)
        then pwd := '';
    end;
  end
  else pwd := '';


  if Trim(pwd) <> '' then
  begin
    application.MessageBox('Senha incorreta!', titulo, mb_ok + mb_iconerror);
    TSpeedButton(Sender).Down := False;
    exit;
  end;

  ntag := TSpeedButton(Sender).tag;
  if (ntag = 1) then
  begin
    pnlFormatBiblia.Visible := btFormatBiblia.Down;
      ajustaTexto('BIBLIA');
  end
  else if (ntag = 2) then
  begin
    pnlFormatBibliaB.Visible := btFormatBibliaB.Down;
    ajustaTexto('BIBLIA_BUSCA');
  end
  else if (ntag = 3) then
  begin
    pnlFormatEscSB.Visible := btFormatEscSB.Down;
    lmdEscSb.Top := 0;
    lmdEscSb.Left := 0;
    lmdEscSb.Width := pnlEscSB.Width;
    lmdEscSb.Height := round(pnlEscSB.Height / 2);
    lmdEscSbR.Top := round(pnlEscSB.Height / 2);
    lmdEscSbR.Left := 0;
    lmdEscSbR.Width := pnlEscSB.Width;
    lmdEscSbR.Height := round(pnlEscSB.Height / 2);
  end
  else if (ntag = 4) then
    pnlFormatSorteio.Visible := btFormatSorteio.Down
  else if (ntag = 5) then
    pnlFormatCrono.Visible := btFormatCrono.Down
  else if (ntag = 7) then
    pnlFormatPainelD.Visible := btFormatPainelD.Down
  else if (ntag = 9) then
    pnlFormatRelogio.Visible := btFormatRelogio.Down;
  { campos "Tamanho" do painel que acabou de aparecer, na pagina de conteudo
    ativa (ver SpinsNaLarguraDoLayout) }
  if TSpeedButton(Sender).Down and (PageControl1.ActivePage <> nil) then
  begin
    SpinsNaLarguraDoLayout(PageControl1.ActivePage);
    { icones 92 a 100 da lista, como no ItemsEx do .dfm }
    IconesPosicaoImagem(PageControl1.ActivePage, DM.ico_16x16, 92);
  end;
end;

procedure TfmIndex.btLimpaSorteioClick(Sender: TObject);
var
  i: integer;
begin
  if not PerguntaSimNao('Deseja realmente reiniciar o sorteio?', TITULO) then
    exit;

  if DM.tmrSorteio.Enabled = false then
    DM.tmrSorteio.Enabled := true;

  lmdSorteio.Caption := '----';
  lbSorteado.items.Clear;
  for i := 0 to lbSorteio.Items.Count - 1 do
  begin
    lbSorteio.ItemIndex := i;
    lbSorteio.Checked[i] := False;
    lbSorteioItemCheckClick(Sender);
  end;

  if fMonitorSorteio <> nil then
  begin
    fMonitorSorteio.lbSorteado.items.Clear;
    fMonitorSorteio.lbSorteio.Items := lbSorteio.Items;
    fMonitorSorteio.lmdSorteio.Caption := lmdSorteio.Caption;
  end;
end;

procedure TfmIndex.btLimpaSorteioReiniciaClick(Sender: TObject);
begin
  if (Sender <> nil) and (not TSpeedButton(Sender).Enabled) then Exit;
  if DM.tmrSorteio.Enabled = false then
    DM.tmrSorteio.Enabled := true;

  lmdSorteio.Caption := '----';
  if fMonitorSorteio <> nil then
    fMonitorSorteio.lmdSorteio.Caption := lmdSorteio.Caption;
end;

procedure TfmIndex.btLitClipBoardClick(Sender: TObject);
var
  i: Integer;
begin
  if (not PerguntaSimNao('Colar itens da área de transferência?', fmIndex.titulo)) then Exit;

  for i := 0 to cboard.Items.Count-1 do
  begin
    fIniciando.AppCreateForm(TfLiturgia, fLiturgia);
    fLiturgia.Caption := 'Adicionar Item';
    fLiturgia.id := '';
    fLiturgia.Show;
    if (FileExists(cboard.Items[i])) or (DirectoryExists(cboard.Items[i])) then
    begin
      fLiturgia.cbItens.ItemIndex := fLiturgia.cbItens.Items.IndexOf('Arquivo/Diretório');
      fLiturgia.txtItem.Text := ChangeFileExt(ExtractFileName(cboard.Items[i]),'');
      fLiturgia.edtDiretorio.Text := cboard.Items[i];
      fLiturgia.btAddClick(Sender);
    end
    else
    begin
      fLiturgia.cbItens.ItemIndex := fLiturgia.cbItens.Items.IndexOf('Anotação');
      fLiturgia.txtItem.Text := cboard.Items[i];
      fLiturgia.edtAnotacao.Text := cboard.Items[i];
      fLiturgia.btAddClick(Sender);
    end;
  end;
end;

procedure TfmIndex.btBibBusVersAntClick(Sender: TObject);
begin
  if not DM.qrBIBLIA_BUSCA.Active then exit;
  if DM.qrBIBLIA_BUSCA.RecordCount <= 0 then exit;

  if (loadCol.Strings.Values['BIBLIA_BUSCA_INFO'] = '')
    then DM.qrBIBLIA_BUSCA.First
  else
  begin
    DM.qrBIBLIA_BUSCA.Locate('DESC_PASSAGEM2',loadCol.Strings.Values['BIBLIA_BUSCA_INFO'],[]);
    DM.qrBIBLIA_BUSCA.Prior;
  end;

  if (DM.qrBIBLIA_BUSCA.Bof) then DM.qrBIBLIA_BUSCA.Last;

  DBCtrlGridBibliaBuscaClick(Sender);
end;

procedure TfmIndex.btBibBusVersSegClick(Sender: TObject);
begin
  if not DM.qrBIBLIA_BUSCA.Active then exit;
  if DM.qrBIBLIA_BUSCA.RecordCount <= 0 then exit;

  if (loadCol.Strings.Values['BIBLIA_BUSCA_INFO'] = '')
    then DM.qrBIBLIA_BUSCA.First
  else
  begin
    DM.qrBIBLIA_BUSCA.Locate('DESC_PASSAGEM2',loadCol.Strings.Values['BIBLIA_BUSCA_INFO'],[]);
    DM.qrBIBLIA_BUSCA.Next;
  end;

  if (DM.qrBIBLIA_BUSCA.Eof) then DM.qrBIBLIA_BUSCA.First;

  DBCtrlGridBibliaBuscaClick(Sender);
end;

procedure TfmIndex.btBibLocalizaClick(Sender: TObject);
begin
  carregaBiblia('BUS');
end;

procedure TfmIndex.btLimpaSorteioLimpaClick(Sender: TObject);
var
  i, linha: integer;
  item: string;
begin
  if not PerguntaSimNao('Deseja realmente zerar o sorteio?' + #13 + 'Todos os itens serão apagados!', TITULO) then
    exit;

  if DM.tmrSorteio.Enabled = false then
    DM.tmrSorteio.Enabled := true;

  for i := lbSorteio.Items.Count - 1 downto 0 do
  begin
    lbSorteio.ItemIndex := i;
    item := lbSorteio.Items[lbSorteio.ItemIndex];
    lbSorteio.Items.Delete(i);
    vlSorteio.FindRow(item, linha);
    if linha >= 0 then
      vlSorteio.DeleteRow(linha);
    vlSorteados.FindRow(item, linha);
    if linha >= 0 then
      vlSorteados.DeleteRow(linha);
  end;

  lbSorteado.Items.Clear;
  lmdSorteio.Caption := '----';
  if fMonitorSorteio <> nil then
  begin
    fMonitorSorteio.lbSorteado.items.Clear;
    fMonitorSorteio.lbSorteio.items.Clear;
    fMonitorSorteio.lmdSorteio.Caption := lmdSorteio.Caption;
  end;
  SorteioContador();
end;

procedure TfmIndex.btAddSorteioClick(Sender: TObject);
var
  i, ini, fin, linha: integer;
  Numero: string;
begin
  if DM.tmrSorteio.Enabled = false then
    DM.tmrSorteio.Enabled := true;

  if trim(opSort_Ini.text) = '' then
  begin
    if (trim(opSort_Fin.text) = '') then
    begin
      if (Sender <> nil) then
        application.MessageBox('Coloque o número para ser adicionado!', TITULO, mb_ok + mb_iconexclamation);
      if opSort_Ini.CanFocus then opSort_Ini.SetFocus;
      Exit;
    end;
    opSort_Ini.text := opSort_Fin.text;
    opSort_Fin.text := '';
  end;

  if trim(opSort_Fin.text) = '' then
    opSort_Fin.text := opSort_Ini.text;

  ini := strtoint(opSort_Ini.text);
  fin := strtoint(opSort_Fin.text);

  if ini > fin then
  begin
    fin := strtoint(opSort_Ini.text);
    ini := strtoint(opSort_Fin.text);
  end;

  for i := ini to fin do
  begin

    Numero := formatfloat('0000', i);
    if Trim(vlSorteio.Strings.Values[Numero]) <> '' then
    begin
      lbSorteio.Checked[StrToInt(vlSorteio.Strings.Values[Numero])] := False;
    end
    else if Trim(vlSorteados.Strings.Values[Numero]) <> '' then
    begin
      lbSorteio.Checked[StrToInt(vlSorteados.Strings.Values[Numero])] := False;
      vlSorteio.Strings.Values[Numero] := vlSorteados.Strings.Values[Numero];
      vlSorteados.FindRow(Numero, linha);
      vlSorteados.DeleteRow(linha);
    end
    else
    begin
      { Port: era TbsSkinOfficeItem (Caption/Index) do bsSkin; no
        TCheckListBox do LCL o item e so o texto e o indice e Count-1. }
      lbSorteio.Items.Add(Numero);
      vlSorteio.Strings.Values[Numero] := IntToStr(lbSorteio.Items.Count - 1);
    end;

  end;

  if fMonitorSorteio <> nil then
  begin
    fMonitorSorteio.lbSorteio.Items := lbSorteio.Items;
    fMonitorSorteio.lbSorteio.ItemIndex := lbSorteio.ItemIndex;
  end;

  opSort_Ini.text := '';
  opSort_Fin.text := '';
  SorteioContador();
  if opSort_Ini.CanFocus then opSort_Ini.SetFocus;
end;

procedure TfmIndex.btAddSorteioNMClick(Sender: TObject);
var
  linha: integer;
  nome: string;
begin
  if DM.tmrSorteio.Enabled = false then
    DM.tmrSorteio.Enabled := true;

  if trim(opSort_Nm.text) = '' then
  begin
    if (Sender <> nil) then
      application.MessageBox('Digite o nome para ser adicionado!', TITULO, mb_ok + mb_iconexclamation);
    if opSort_Nm.CanFocus then opSort_Nm.SetFocus;
    Exit;
  end;

  { Port: o Copy do Delphi conta caracteres (UTF-16); aqui o texto e UTF-8,
    e o corte por bytes partia um nome acentuado no meio de uma letra }
  nome := UTF8Copy(opSort_Nm.Text, 1, opSort_Nm.MaxLength);
  if Trim(vlSorteio.Strings.Values[nome]) <> '' then
  begin
    lbSorteio.Checked[StrToInt(vlSorteio.Strings.Values[nome])] := False;
  end
  else if Trim(vlSorteados.Strings.Values[nome]) <> '' then
  begin
    lbSorteio.Checked[StrToInt(vlSorteados.Strings.Values[nome])] := False;
    vlSorteio.Strings.Values[nome] := vlSorteados.Strings.Values[nome];
    vlSorteados.FindRow(nome, linha);
    vlSorteados.DeleteRow(linha);
  end
  else
  begin
    { Port: item da lista e so o texto (era TbsSkinOfficeItem do bsSkin) }
    lbSorteio.Items.Add(nome);
    vlSorteio.Strings.Values[nome] := IntToStr(lbSorteio.Items.Count - 1);
  end;

  if fMonitorSorteio <> nil then
  begin
    fMonitorSorteio.lbSorteio.Items := lbSorteio.Items;
    fMonitorSorteio.lbSorteio.ItemIndex := lbSorteio.ItemIndex;
  end;

  opSort_NM.text := '';
  SorteioContador();
  if opSort_NM.CanFocus then opSort_NM.SetFocus;
end;

procedure TfmIndex.btfsBoldClick(Sender: TObject);
var
  ntag: integer;
  RichEdit: TMemo;
begin
  if AnotacaoRica(Sender) then
  begin
    TRAlternaEstilo(FMemoRico, fsBold);
    SincronizaBarraAnotacoes;
    Exit;
  end;

  ntag := TSpeedButton(Sender).Tag;
  RichEdit := TMemo(FindComponent('RichEdit'+inttostr(ntag)));
  { Port: reserva para widgetset sem QTextEdit; no Qt6 o AnotacaoRica acima ja aplicou a formatacao pelo uTextoRico }
end;

procedure TfmIndex.btfsItalicClick(Sender: TObject);
var
  ntag: integer;
  RichEdit: TMemo;
begin
  if AnotacaoRica(Sender) then
  begin
    TRAlternaEstilo(FMemoRico, fsItalic);
    SincronizaBarraAnotacoes;
    Exit;
  end;

  ntag := TSpeedButton(Sender).Tag;
  RichEdit := TMemo(FindComponent('RichEdit'+inttostr(ntag)));
  { Port: reserva para widgetset sem QTextEdit; no Qt6 o AnotacaoRica acima ja aplicou a formatacao pelo uTextoRico }
end;

procedure TfmIndex.btfsStrikeOutClick(Sender: TObject);
var
  ntag: integer;
  RichEdit: TMemo;
begin
  if AnotacaoRica(Sender) then
  begin
    TRAlternaEstilo(FMemoRico, fsStrikeOut);
    SincronizaBarraAnotacoes;
    Exit;
  end;

  ntag := TSpeedButton(Sender).Tag;
  RichEdit := TMemo(FindComponent('RichEdit'+inttostr(ntag)));
  { Port: reserva para widgetset sem QTextEdit; no Qt6 o AnotacaoRica acima ja aplicou a formatacao pelo uTextoRico }
end;

procedure TfmIndex.btfsUnderlineClick(Sender: TObject);
var
  ntag: integer;
  RichEdit: TMemo;
begin
  if AnotacaoRica(Sender) then
  begin
    TRAlternaEstilo(FMemoRico, fsUnderline);
    SincronizaBarraAnotacoes;
    Exit;
  end;

  ntag := TSpeedButton(Sender).Tag;
  RichEdit := TMemo(FindComponent('RichEdit'+inttostr(ntag)));
  { Port: reserva para widgetset sem QTextEdit; no Qt6 o AnotacaoRica acima ja aplicou a formatacao pelo uTextoRico }
end;

procedure TfmIndex.bsSkinSpeedButton41Click(Sender: TObject);
var
  ntag: integer;
  RichEdit: TMemo;
begin
  ntag := TSpeedButton(Sender).Tag;
  RichEdit := TMemo(FindComponent('RichEdit'+inttostr(ntag)));
  RichEdit.CopyToClipboard;
end;

procedure TfmIndex.bsSkinSpeedButton42Click(Sender: TObject);
var
  ntag: integer;
  RichEdit: TMemo;
begin
  ntag := TSpeedButton(Sender).Tag;
  RichEdit := TMemo(FindComponent('RichEdit'+inttostr(ntag)));
  RichEdit.PasteFromClipboard;
end;

procedure TfmIndex.bsSkinSpeedButton43Click(Sender: TObject);
var
  arq: string;
begin
  arq := saveDialog('texto', 'Formato Rich Text (*.rtf)|*.rtf');
  //Grava em RTF de verdade (o SaveToFile gravava texto puro com .rtf)
  if arq <> '' then TRSalva(RichEdit0, arq);
end;

procedure TfmIndex.bsSkinSpeedButton44Click(Sender: TObject);
var
  SelStart, SelLength: integer;
  ntag: Integer;
  RichEdit:TMemo;
begin
  if AnotacaoRica(Sender) then
  begin
    TRLimpaFormatacao(FMemoRico);
    SincronizaBarraAnotacoes;
    Exit;
  end;

  ntag := TSpeedButton(Sender).Tag;
  RichEdit := TMemo(FindComponent('RichEdit'+inttostr(ntag)));

  paramtemp.Lines.Clear;
  SelStart := RichEdit.SelStart;
  SelLength := RichEdit.SelLength;
  paramtemp.Text := RichEdit.SelText;
  RichEdit.ClearSelection;
  RichEdit.SelText := paramtemp.Text;
  RichEdit.SelStart := SelStart;
  RichEdit.SelLength := SelLength;
  { Port: reserva sem QTextEdit; reescrever o SelText ja tira a formatacao }
  RE_SetSelBgColor(RichEdit, clWhite);
end;

procedure TfmIndex.bsSkinSpeedButton45Click(Sender: TObject);
var
  ntag: Integer;
  RichEdit:TMemo;
begin
  if not PerguntaSimNao('Deseja realmente apagar o texto?', TITULO) then
    exit;

  if AnotacaoRica(Sender) then
  begin
    TRApagaTudo(FMemoRico);
    SincronizaBarraAnotacoes;
    Exit;
  end;

  ntag := TComboBox(Sender).Tag;
  RichEdit := TMemo(FindComponent('RichEdit'+inttostr(ntag)));
  RichEdit.Lines.Clear;
end;

procedure TfmIndex.bsSkinSpeedButton46Click(Sender: TObject);
begin
  Application.MessageBox('Para excluir uma coletânea, clique com o botão direito sobre ela, e em seguida, opção "Excluir".', TITULO, mb_ok + mb_iconinformation);
end;

procedure TfmIndex.bttaLeftJustifyClick(Sender: TObject);
var
  ntag: integer;
  RichEdit: TMemo;
begin
  if AnotacaoRica(Sender) then
  begin
    TRAlinha(FMemoRico, atEsquerda);
    SincronizaBarraAnotacoes;
    Exit;
  end;

  ntag := TSpeedButton(Sender).Tag;
  RichEdit := TMemo(FindComponent('RichEdit'+inttostr(ntag)));
  { Port: reserva para widgetset sem QTextEdit; no Qt6 o AnotacaoRica acima ja aplicou a formatacao pelo uTextoRico }
end;

procedure TfmIndex.bttaRightJustifyClick(Sender: TObject);
var
  ntag: integer;
  RichEdit: TMemo;
begin
  if AnotacaoRica(Sender) then
  begin
    TRAlinha(FMemoRico, atDireita);
    SincronizaBarraAnotacoes;
    Exit;
  end;

  ntag := TSpeedButton(Sender).Tag;
  RichEdit := TMemo(FindComponent('RichEdit'+inttostr(ntag)));
  { Port: reserva para widgetset sem QTextEdit; no Qt6 o AnotacaoRica acima ja aplicou a formatacao pelo uTextoRico }
end;

procedure TfmIndex.bttaCenterClick(Sender: TObject);
var
  ntag: integer;
  RichEdit: TMemo;
begin
  if AnotacaoRica(Sender) then
  begin
    TRAlinha(FMemoRico, atCentro);
    SincronizaBarraAnotacoes;
    Exit;
  end;

  ntag := TSpeedButton(Sender).Tag;
  RichEdit := TMemo(FindComponent('RichEdit'+inttostr(ntag)));
  { Port: reserva para widgetset sem QTextEdit; no Qt6 o AnotacaoRica acima ja aplicou a formatacao pelo uTextoRico }
end;

procedure TfmIndex.bsSkinSpeedButton4Click(Sender: TObject);
begin
  abrePagina(tsDiversas);
end;

procedure TfmIndex.bsSkinSpeedButton50Click(Sender: TObject);
begin
  abrePagina(tsRelogio);
end;

procedure TfmIndex.bsSkinSpeedButton53Click(Sender: TObject);
var
  i: integer;
  item: string;
  checkbox: TCheckBox;
begin
  for i := lbLiturgia.Items.Count-1 downto 0 do
  begin
    item := lbLiturgia.Items[i];
    checkbox := TCheckBox(FindComponent(item+'_checkb'));
    if Assigned(checkbox)
      then checkbox.Checked := True;
  end;
end;

procedure TfmIndex.bsSkinSpeedButton54Click(Sender: TObject);
var
  i: integer;
  item: string;
  checkbox: TCheckBox;
begin
  for i := lbLiturgia.Items.Count-1 downto 0 do
  begin
    item := lbLiturgia.Items[i];
    checkbox := TCheckBox(FindComponent(item+'_checkb'));
    if Assigned(checkbox)
      then checkbox.Checked := False;
  end;
end;

procedure TfmIndex.bsSkinSpeedButton55Click(Sender: TObject);
var
  i: integer;
  item: string;
  checkbox: TCheckBox;
begin
  for i := lbLiturgia.Items.Count-1 downto 0 do
  begin
    item := lbLiturgia.Items[i];
    checkbox := TCheckBox(FindComponent(item+'_checkb'));
    if Assigned(checkbox)
      then checkbox.Checked := not checkbox.Checked;
  end;
end;

procedure TfmIndex.btApagaLitSelClick(Sender: TObject);
var
  i: integer;
  item: string;
  checkbox: TCheckBox;
begin
  if not PerguntaSimNao('Deseja realmente apagar todos os itens marcados?', TITULO) then
    Exit;

  for i := lbLiturgia.Items.Count-1 downto 0 do
  begin
    item := lbLiturgia.Items[i];
    checkbox := TCheckBox(FindComponent(item+'_checkb'));
    if Assigned(checkbox) then
    begin
      if checkbox.Checked
        then apagaItemLiturgia(item);
    end;
  end;
end;

procedure TfmIndex.btCopiaLitSelClick(Sender: TObject);
var
  i, k, dia: Integer;
  item, novoId, semanaStr: string;
  checkbox: TCheckBox;
  dlg: TfCopiaLiturgiaDia;
  diaOrigem: Integer;
  diasDestino: TDiasArray;
  itensExistentes, existingIds, keys: TStringList;
  iniRead: TMemIniFile;
  params: array of TParamItem;
  copiados: TStringList;
  valor: string;

  procedure AddParam(const grupo, param, valor: string);
  begin
    SetLength(params, Length(params) + 1);
    params[High(params)].Grupo := grupo;
    params[High(params)].Param := param;
    params[High(params)].Valor := valor;
  end;

  //Arquivo de item da Avulsa mora na pasta onde o pacote foi extraido,
  //dentro do dir_temp -- que e apagado ao fechar o programa. O item copiado
  //para um dia da semana apontaria para la e, no dia seguinte, estaria com o
  //arquivo ausente. Ele ganha uma copia fixa em dados/liturgias/arquivos (uma
  //vez so por arquivo, mesmo indo para varios dias).
  function arquivoFixo(const caminho: string): string;
  var
    pasta, destino, nome, base, ext: string;
    n: Integer;
  begin
    Result := caminho;
    if (Trim(caminho) = '') or not FileExists(caminho) or
       (nomeDentroDaPasta(caminho, pastaArquivosAvulsa) = '') then
      Exit;

    if copiados.Values[caminho] <> '' then
      Exit(copiados.Values[caminho]);

    pasta := IncludeTrailingPathDelimiter(pastaLiturgiasLlja + 'arquivos');
    if not ForceDirectories(pasta) then
      Exit;

    //Mesmo nome e mesmo tamanho: e o mesmo arquivo de uma copia anterior
    nome := ExtractFileName(caminho);
    ext := ExtractFileExt(nome);
    base := Copy(nome, 1, Length(nome) - Length(ext));
    destino := pasta + nome;
    n := 1;
    while FileExists(destino) and (FileSize(destino) <> FileSize(caminho)) do
    begin
      Inc(n);
      destino := pasta + base + ' (' + IntToStr(n) + ')' + ext;
    end;

    if not FileExists(destino) then
      if not CopyFile(PChar(caminho), PChar(destino), True) then
      begin
        gravaLog('btCopiaLitSelClick: falha ao copiar ' + caminho);
        Exit;
      end;

    copiados.Values[caminho] := destino;
    Result := destino;
  end;
begin
  FLitClipboard.Clear;
  for i := 0 to lbLiturgia.Items.Count - 1 do
  begin
    item := lbLiturgia.Items[i];
    checkbox := TCheckBox(FindComponent(item + '_checkb'));
    if Assigned(checkbox) and checkbox.Checked then
      FLitClipboard.Add(item);
  end;

  if FLitClipboard.Count = 0 then
  begin
    Application.MessageBox('Selecione ao menos um item para copiar!', TITULO, MB_OK + MB_ICONINFORMATION);
    Exit;
  end;

  diaOrigem := StrToIntDef(loadCol.Strings.Values['LITURGIA:SEMANA'], DayOfWeek(Now));
  FLitClipboardSemana := diaOrigem;

  dlg := TfCopiaLiturgiaDia.CreateDialog(Self, diaOrigem);
  try
    if dlg.ShowModal <> mrOk then Exit;
    diasDestino := dlg.GetDiasSelecionados;

    if Length(diasDestino) = 0 then
    begin
      Application.MessageBox('Selecione ao menos um dia de destino!', TITULO, MB_OK + MB_ICONINFORMATION);
      Exit;
    end;

    copiados := TStringList.Create;
    Screen.Cursor := crHourGlass;
    try
    for dia in diasDestino do
    begin
      semanaStr := IntToStr(dia);
      itensExistentes := TStringList.Create;
      try
        if dlg.GetSobrescrever then
        begin
          existingIds := TStringList.Create;
          try
            existingIds.Delimiter := ';';
            existingIds.DelimitedText := lerParam('Geral', semanaStr, '', arq_liturgia);
            for k := 0 to existingIds.Count - 1 do
              if Trim(existingIds[k]) <> '' then
                apagaParam(existingIds[k], '', arq_liturgia);
          finally
            existingIds.Free;
          end;
        end
        else
        begin
          itensExistentes.Delimiter := ';';
          itensExistentes.DelimitedText := lerParam('Geral', semanaStr, '', arq_liturgia);
          for k := itensExistentes.Count - 1 downto 0 do
            if Trim(itensExistentes[k]) = '' then
              itensExistentes.Delete(k);
        end;

        for i := 0 to FLitClipboard.Count - 1 do
        begin
          item := FLitClipboard[i];
          novoId := 'item_' + FormatDateTime('yyyymmddhhnnsszzz', Now)
                    + '_d' + semanaStr + '_i' + IntToStr(i);
          SetLength(params, 0);

          keys := TStringList.Create;
          try
            iniRead := abreIniLiturgia;
            try
              iniRead.ReadSection(item, keys);
              for k := 0 to keys.Count - 1 do
                if keys[k] <> 'checked' then
                begin
                  valor := iniRead.ReadString(item, keys[k], '');
                  if (diaOrigem = DIA_AVULSA) and SameText(keys[k], 'dir') then
                    valor := arquivoFixo(valor);
                  AddParam(novoId, keys[k], valor);
                end;
            finally
              iniRead.Free;
            end;
          finally
            keys.Free;
          end;

          if Length(params) > 0 then
            gravaParamLote(arq_liturgia, params);
          itensExistentes.Add(novoId);
        end;

        gravaParam('Geral', semanaStr,
          JuntaIdsLiturgia(itensExistentes),
          arq_liturgia);
        gravaParam('Geral', 'AlteraOrdem-' + semanaStr,
          FormatDateTime('dd/mm/yyyy hh:mm:ss', Now), arq_liturgia);
      finally
        itensExistentes.Free;
      end;
    end;
    finally
      Screen.Cursor := crDefault;
      copiados.Free;
    end;

    Application.MessageBox(
      PChar('Itens copiados com sucesso para ' + IntToStr(Length(diasDestino)) + ' dia(s)!'),
      TITULO, MB_OK + MB_ICONINFORMATION);

  finally
    dlg.Free;
  end;
end;

procedure TfmIndex.bsSkinSpeedButton58Click(Sender: TObject);
begin
  abrePagina(tsColetaneasOnline);
end;

procedure TfmIndex.bsSkinSpeedButton59Click(Sender: TObject);
begin
  abrePagina(tsBuscaMusica);
//  ckgColetaneas.ItemIndex := 1;
end;

procedure TfmIndex.bsSkinSpeedButton5Click(Sender: TObject);
begin
  abrePagina(tsItensAgendados);
end;

procedure TfmIndex.btUrlVideoOnClick(Sender: TObject);
begin
  btExecVideoOn(txtUrlVideoOn);
end;

procedure TfmIndex.bsSkinSpeedButton60Click(Sender: TObject);
begin
  if not PerguntaSimNao('A atualização de todos os vídeos pode demorar um pouco!' + #13 + #10 + 'Deseja continuar?', titulo) then
    Exit;
  atualiza_coletaneas_web('tudo');
end;

procedure TfmIndex.bsSkinSpeedButton61Click(Sender: TObject);
begin
  btAbreSaveVideoOn(txtUrlVideoOn);
end;

procedure TfmIndex.bsSkinSpeedButton62Click(Sender: TObject);
begin
  if (fVideoOn <> nil) and (fVideoOn.Ativo) then
    fVideoOn.Encerra
  else
    application.MessageBox(PChar('Não há nenhum vídeo aberto para ser encerrado!'), titulo, mb_ok + mb_iconinformation);
end;

procedure TfmIndex.btMusicaLetraClick(Sender: TObject);
begin
  if DM.qrBUSCA.RecordCount <= 0 then
  begin
    application.MessageBox('Música não encontrada!', TITULO, mb_ok + mb_iconerror);
    Exit;
  end;
  if DM.qrBUSCA.FieldByName('TIPO_WEB').AsString = 'S' then
  begin
    application.MessageBox('Não há letras cadastradas para músicas da web!', TITULO, mb_ok + MB_ICONEXCLAMATION);
    exit;
  end;
  abreLetra(DM.qrBUSCA.FieldByName('ID').AsInteger, txtBusca.Text);
end;

procedure TfmIndex.btOrdFavClick(Sender: TObject);
begin
  if DM.cdsFavoritos.RecordCount <= 0 then
  begin
    application.messagebox(PChar('Não há nenhuma página nos favoritos para alterar a ordem!'), TITULO, MB_OK + MB_ICONEXCLAMATION);
    Exit;
  end;

  if DM.cdsFavoritos.RecordCount = 1 then
  begin
    application.messagebox(PChar('É necessário pelo menos, duas páginas nos favoritos para alterar a ordem!'), TITULO, MB_OK + MB_ICONEXCLAMATION);
    Exit;
  end;

  fIniciando.AppCreateForm(TfFavoritos, fFavoritos);
  fFavoritos.ShowModal;

  if PageControl1.Visible = false then exit;

  if (DM.cdsFavoritos.Locate('NOME_ABA', PageControl1.ActivePage.Name, [])) then
  begin
    botoesFavoritos('del');
  end
  else
  begin
    botoesFavoritos('add');
  end;
end;

procedure TfmIndex.btAddFavClick(Sender: TObject);
var
  id,nome,nome_aba: string;
  imagem,ordem: Integer;
begin
  if not FFavoritosCarregados then
    carregaFavoritos;


  if PageControl1.Visible = false then
  begin
    application.messagebox(PChar('Não há nenhuma página aberta para adicionar aos favoritos!'+#13#10+'Clique neste botão após abrir uma página.'), TITULO, MB_OK + MB_ICONEXCLAMATION);
    Exit;
  end;

  nome := PageControl1.ActivePage.Caption;
  nome_aba := PageControl1.ActivePage.Name;
  imagem := PageControl1.ActivePage.ImageIndex;

  if (DM.cdsFavoritos.Locate('NOME_ABA', nome_aba, [])) then
  begin
    application.messagebox(PChar(string('A página '''+nome+''' já está nos favoritos!')), fmIndex.TITULO, MB_OK + MB_ICONEXCLAMATION);
    DM.cdsFavoritos.Locate('NOME_ABA', nome_aba, []);
    DM.cdsFavoritos.Edit;
    DM.cdsFavoritos.FieldByName('NOME').Value := nome;
    DM.cdsFavoritos.FieldByName('IMAGEM').Value := imagem;
    DM.cdsFavoritos.Post;
    exit;
  end;

  id := FormatDateTime('ddmmyyyyhhnnsszzz', Now);
  if (DM.cdsFavoritos.Locate('ID', id, [])) then
  begin
    application.messagebox('Não foi possível adicionar. Clique novamente!', TITULO, MB_OK + mb_iconerror);
    exit;
  end;

  DM.cdsFavoritos.Last;
  if DM.cdsFavoritos.RecordCount <= 0 then
    ordem := 1
  else
    ordem := DM.cdsFavoritos.FieldByName('ORDEM').AsInteger + 1;

  DM.cdsFavoritos.Append;
  DM.cdsFavoritos.FieldByName('ID').Value := id;
  DM.cdsFavoritos.FieldByName('ORDEM').Value := ordem;
  DM.cdsFavoritos.FieldByName('NOME').Value := nome;
  DM.cdsFavoritos.FieldByName('NOME_ABA').Value := nome_aba;
  DM.cdsFavoritos.FieldByName('IMAGEM').Value := imagem;
  DM.cdsFavoritos.Post;

  carregaFavoritos();
  botoesFavoritos('del');
  application.messagebox(PChar(string('Página '''+nome+''' adicionada com sucesso aos favoritos!')), fmIndex.TITULO, MB_OK + MB_ICONINFORMATION);
end;

procedure TfmIndex.btDelFavClick(Sender: TObject);
var
  nome,nome_aba: string;
begin
  if PageControl1.Visible = false then
  begin
    application.messagebox(PChar('Não há nenhuma página aberta para remover dos favoritos!'), TITULO, MB_OK + MB_ICONEXCLAMATION);
    Exit;
  end;

  nome := PageControl1.ActivePage.Caption;
  nome_aba := PageControl1.ActivePage.Name;

  if not (DM.cdsFavoritos.Locate('NOME_ABA', nome_aba, [])) then
  begin
    application.messagebox(PChar(string('A página '''+nome+''' não está nos favoritos!')), fmIndex.TITULO, MB_OK + MB_ICONEXCLAMATION);
    exit;
  end;

  DM.cdsFavoritos.Locate('NOME_ABA', nome_aba, []);
  DM.cdsFavoritos.Delete;

  carregaFavoritos();
  botoesFavoritos('add');
  application.messagebox(PChar(string('Página '''+nome+''' removida com sucesso dos favoritos!')), fmIndex.TITULO, MB_OK + MB_ICONINFORMATION);
end;

procedure TfmIndex.btwsCloseClick(Sender: TObject);
begin
//  close;
  Application.Terminate;
  DM.tmrSair.Enabled := true;
end;

procedure TfmIndex.btwsDownloadClick(Sender: TObject);
begin
  verVersao();
end;

{ Estado "maximizado" da janela de forma plataforma-correta: no Windows e o
  proprio WindowState; no Qt6 (frameless) e a flag manual FMaximizado, pois o
  WindowState la e assincrono e a geometria nao segue betavel. }
function TfmIndex.EstaMaximizado: Boolean;
begin
  {$IFDEF MSWINDOWS}
  Result := WindowState = wsMaximized;
  {$ELSE}
  Result := FMaximizado;
  {$ENDIF}
end;

{$IFNDEF MSWINDOWS}
{ Maximize/restaurar da janela frameless via SetBounds (sincrono e confiavel no
  Qt6, ao contrario de WindowState). `valor=True` preenche a area de trabalho
  (desconta o taskbar) guardando o tamanho atual como "restaurar"; `valor=False`
  volta ao tamanho guardado. As arestas de resize sao recriadas via FormResize. }
procedure TfmIndex.AplicaMaximizeFrameless(valor: Boolean);
begin
  if valor then
  begin
    if FMaximizado then Exit; { ja maximizado }
    { guarda o tamanho "restaurar" atual (ex.: 75%/85% definido no arranque) }
    FBoundsRestore := Bounds(Left, Top, Width, Height);
    FMaximizado := True;
    { area util do monitor onde a janela esta (sem os paineis do sistema);
      Screen.WorkArea* e a do monitor principal e, com dois monitores de
      alturas diferentes, nao desconta o painel (ver uAreaUtil) }
    AplicaGeometria(AreaUtilDoMonitor(MonitorDoRetangulo(BoundsRect)));
  end
  else
  begin
    if not FMaximizado then Exit; { ja restaurado }
    FMaximizado := False;
    SetBounds(FBoundsRestore.Left, FBoundsRestore.Top,
              FBoundsRestore.Right - FBoundsRestore.Left,
              FBoundsRestore.Bottom - FBoundsRestore.Top);
  end;
  AtualizaArestasRedimensionamento; { o SetBounds pode nao disparar OnResize }
end;
{$ENDIF}

{ Garante que a janela esteja maximizada de fato (geometria cheia), nao so na
  flag. Usado no arranque apos o Show: o maximize feito antes do Show (via
  btwsMaximizedClick) define a flag e os bounds, mas a criacao do handle no
  Show pode reajustar a geometria. Idempotente e preserva FBoundsRestore. }
procedure TfmIndex.GaranteMaximizada;
begin
  {$IFDEF MSWINDOWS}
  if WindowState <> wsMaximized then
  begin
    WindowState := wsMaximized;
    BorderStyle := bsNone;
  end;
  {$ELSE}
  if not FMaximizado then
    FBoundsRestore := Bounds(Left, Top, Width, Height);
  FMaximizado := True;
  { arranque: monitor principal (o LCL ainda nao sabe onde o gerenciador de
    janelas colocou a janela) }
  AplicaGeometria(AreaUtilDoMonitor(Screen.PrimaryMonitor));
  AtualizaArestasRedimensionamento;
  {$ENDIF}
end;

{ Aplica a geometria mesmo que o LCL ache que a janela ja esta nela: logo
  apos o Show o gerenciador de janelas pode ter movido a janela sem o LCL
  saber ainda (o aviso so chega pelo laco de mensagens), e um SetBounds com
  os mesmos valores nao faz nada. }
procedure TfmIndex.AplicaGeometria(const r: TRect);
begin
  if (Left = r.Left) and (Top = r.Top) and (Width = r.Right - r.Left) and
     (Height = r.Bottom - r.Top) then
    SetBounds(r.Left, r.Top, r.Right - r.Left - 1, r.Bottom - r.Top);
  SetBounds(r.Left, r.Top, r.Right - r.Left, r.Bottom - r.Top);
end;

{ Chamado depois do arranque pela fila de mensagens e de novo ~1 s depois
  (TimerJanelaTimer). A janela principal e mostrada com opacidade 0 e um
  fade; a geometria e aplicada antes de o laco de mensagens rodar. Se algo
  disso se perder (handle recriado, gerenciador de janelas colocando a
  janela em outro monitor ou atras de outra), aqui tudo e reaplicado. }
procedure TfmIndex.GaranteJanelaVisivel(Data: PtrInt);
begin
  if Application.Terminated or (csDestroying in ComponentState) then Exit;
  if AlphaBlend and (AlphaBlendValue < 255) then
    AlphaBlendValue := 255;
  if WindowState = wsMinimized then
    WindowState := wsNormal;
  if not Visible then
    Show;
  {$IFNDEF MSWINDOWS}
  if FMaximizado then
    AplicaGeometria(AreaUtilDoMonitor(Screen.PrimaryMonitor));
  {$ENDIF}
  BringToFront;
  gravaLog(Format('Janela principal: visivel=%s alfa=%d estado=%d geometria=%d,%d %dx%d',
    [BoolToStr(Visible, True), AlphaBlendValue, Ord(WindowState), Left, Top, Width, Height]));
end;

{$IFNDEF MSWINDOWS}
{ A janela nativa esta de fato na tela? O Visible do LCL (e ate o do Qt) pode
  continuar True com a janela retirada pelo gerenciador de janelas. }
function JanelaExposta(f: TCustomForm): Boolean;
var
  w: QWindowH;
begin
  Result := True;
  if not f.HandleAllocated then Exit;
  w := QWidget_windowHandle(TQtWidget(f.Handle).Widget);
  if w <> nil then
    Result := QWindow_isExposed(w);
end;
{$ENDIF}

{ ~1 s depois do arranque (e de novo a cada 1 s, no maximo 3 vezes): no
  Linux confere se a janela principal chegou mesmo a tela. Se o LCL a da como
  visivel mas o Qt nao a expos, o mapeamento se perdeu (ver Timer1Timer do
  fIniciando): esconde e mostra de novo so no Qt, sem mexer no estado do LCL
  nem disparar eventos do form. }
procedure TfmIndex.TimerJanelaTimer(Sender: TObject);
var
  t: TTimer;
begin
  t := Sender as TTimer;
  t.Enabled := False;
  GaranteJanelaVisivel(1);
  {$IFNDEF MSWINDOWS}
  if Application.Terminated or (csDestroying in ComponentState) then Exit;
  if Visible and (WindowState <> wsMinimized) and not JanelaExposta(Self) then
  begin
    gravaLog('Janela principal fora da tela: mostrando de novo');
    QWidget_setVisible(TQtWidget(Handle).Widget, False);
    QWidget_setVisible(TQtWidget(Handle).Widget, True);
    if FMaximizado then
      AplicaGeometria(AreaUtilDoMonitor(Screen.PrimaryMonitor));
    BringToFront;
    t.Tag := t.Tag + 1;
    if t.Tag < 3 then
      t.Enabled := True;
  end;
  {$ENDIF}
end;

procedure TfmIndex.btwsMaximizedClick(Sender: TObject);
begin
  {$IFDEF MSWINDOWS}
  if (fmIndex.WindowState = wsMaximized) then
  begin
    fmIndex.WindowState := wsNormal;
    btwsMaximized.ImageIndex := StrToInt('0'+layoutValue.Strings.Values['btMaximized']);
    fmIndex.BorderStyle := bsSizeable;
    SetWindowLong(fmIndex.Handle,
                  GWL_STYLE,
                  GetWindowLong(Handle,GWL_STYLE) and not WS_CAPTION);
  end
  else
  begin
    fmIndex.WindowState := wsMaximized;
    btwsMaximized.ImageIndex := StrToInt('0'+layoutValue.Strings.Values['btRestore']);
    fmIndex.BorderStyle := bsNone;
  end;
  {$ELSE}
  { Linux/Qt6 frameless: WindowState e aplicado de forma assincrona e a
    geometria nao segue betavel (a recriacao de handle zera o estado). Controla
    maximize/restaurar manualmente via SetBounds. BorderStyle ANTES do SetBounds
    (a troca recria o handle; SetBounds depois aplica a geometria certa). }
  fmIndex.BorderStyle := bsNone; { frameless (o arranque passa por bsSizeable) }
  AplicaMaximizeFrameless(not FMaximizado);
  if FMaximizado then
  begin
    btwsMaximized.ImageIndex := StrToInt('0'+layoutValue.Strings.Values['btRestore']);
    DesenhaGlyphJanela(btwsMaximized, 'r');
    FGlyphMaximizado := 'r';
  end
  else
  begin
    btwsMaximized.ImageIndex := StrToInt('0'+layoutValue.Strings.Values['btMaximized']);
    DesenhaGlyphJanela(btwsMaximized, 'x');
    FGlyphMaximizado := 'x';
  end;
  {$ENDIF}
end;

procedure TfmIndex.btwsMinimizeClick(Sender: TObject);
begin
  {$IFDEF MSWINDOWS}
  Application.Minimize;
  {$ELSE}
  { Linux/Qt6: Application.Minimize minimizaria o MainForm (fIniciando, o
    splash), nao a janela visivel. Minimiza a propria fmIndex. }
  fmIndex.WindowState := wsMinimized;
  {$ENDIF}
end;

procedure TfmIndex.btwsMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  btwsformBotoes.HotImages := DM.ico_janela_clk;
end;

procedure TfmIndex.btwsMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  btwsformBotoes.HotImages := DM.ico_janela_hot;
end;

procedure TfmIndex.btColetaneasOnlinePersoClick(Sender: TObject);
begin
  abrePagina(tsColetaneasOnlinePerso);
end;

procedure TfmIndex.btUrlVideoOn2Click(Sender: TObject);
begin
  btExecVideoOn(txtUrlVideoOn2);
end;

procedure TfmIndex.bsSkinSpeedButton66Click(Sender: TObject);
begin
  btAbreSaveVideoOn(txtUrlVideoOn2);
end;

procedure TfmIndex.btMusicaAudioMusicaClick(Sender: TObject);
begin
  if DM.qrBUSCA.RecordCount <= 0 then
  begin
    application.MessageBox('Música não encontrada!', TITULO, mb_ok + mb_iconerror);
    Exit;
  end;

  if DM.qrBUSCA.FieldByName('TIPO_WEB').AsString = 'S' then
  begin
    application.MessageBox('Não é possível abrir arquivo da músicas de músicas na web!', TITULO, mb_ok + MB_ICONEXCLAMATION);
    exit;
  end;

  if TComponent(Sender).Tag = 1
    then abreArquivoMusica(DM.qrBUSCA.fieldbyname('ID').AsInteger,DM.qrBUSCA.fieldbyname('ALBUM').AsString,DM.qrBUSCA.fieldbyname('URL').AsString)
    else abreArquivoMusica(DM.qrBUSCA.fieldbyname('ID').AsInteger,DM.qrBUSCA.fieldbyname('ALBUM').AsString,DM.qrBUSCA.fieldbyname('URL_INSTRUMENTAL').AsString);
end;

procedure TfmIndex.btAddVideoOn3Click(Sender: TObject);
var
  videoID: string;
  nomeVIDEO: string;
  id: string;
  url: string;
begin
  nomeVIDEO := trim(txtNomeVideoOn3.Text);
  videoID := trim(txtUrlVideoOn3.Text);

  if (videoID = '') then
  begin
    application.MessageBox(PChar('Digite a URL ou ID do vídeo do Youtube!'), titulo, mb_ok + MB_ICONEXCLAMATION);
    txtUrlVideoOn3.SetFocus;
    exit;
  end;

  videoID := getVideoID(videoID);

  url := 'https://www.youtube.com/watch?v=' + videoID;

  id := FormatDateTime('ddmmyyyyhhnnsszzz', Now);
  if (DM.cdsVideosOnPerso.Locate('ID', id, [])) then
  begin
    application.messagebox('Não foi possível adicionar vídeo. Tente novamente!', TITULO, MB_OK + mb_iconerror);
    exit;
  end;

  DM.cdsVideosOnPerso.Append;
  DM.cdsVideosOnPerso.FieldByName('ID').Value := id;
  DM.cdsVideosOnPerso.FieldByName('NOME').Value := nomeVIDEO;
  DM.cdsVideosOnPerso.FieldByName('URL').Value := url;
  DM.cdsVideosOnPerso.FieldByName('VIDEOID').Value := videoID;
  DM.cdsVideosOnPerso.Post;

  txtNomeVideoOn3.Text := '';
  txtUrlVideoOn3.Text := '';
  stVideosOnPerso_1.Caption := qtItens(DM.cdsVideosOnPerso,'vídeo encontrado','vídeos encontrados','Nenhum vídeo encontrado');

  btVidOnlPExcluir.Enabled := ((DM.cdsVideosOnPerso.Active = true) and (DM.cdsVideosOnPerso.RecordCount > 0));
  btVidOnlPCopiarLink.Enabled := ((DM.cdsVideosOnPerso.Active = true) and (DM.cdsVideosOnPerso.RecordCount > 0));
  btVidOnlPAbrirNaveg.Enabled := ((DM.cdsVideosOnPerso.Active = true) and (DM.cdsVideosOnPerso.RecordCount > 0));
  btVidOnlPExec.Enabled := ((DM.cdsVideosOnPerso.Active = true) and (DM.cdsVideosOnPerso.RecordCount > 0));
end;

procedure TfmIndex.bsSkinSpeedButton68Click(Sender: TObject);
begin
  btExecVideoOn(txtUrlVideoOn3, false);
end;

procedure TfmIndex.bsSkinSpeedButton6Click(Sender: TObject);
begin
  abreLetraMusicaAlbum(712,DM.qrHINOS.FieldByName('ID').AsInteger);
end;

procedure TfmIndex.bsSkinSpeedButton6NClick(Sender: TObject);
begin
  abreLetraMusicaAlbum(629,DM.qrHINOSN.FieldByName('ID').AsInteger);
end;

procedure TfmIndex.bsSkinSpeedButton7Click(Sender: TObject);
var
  arq: string;
begin
    arq := openDialog('pasta');
    if arq <> '' then
    begin
      arq := ExcludeTrailingPathDelimiter(arq);
      txtAbrirColet.Text := arq;
      txtAbrirColetExit(txtAbrirColet);
      btAddColetPersoClick(btAddColetPerso);
    end;
end;

procedure TfmIndex.btPersoClipBoardClick(Sender: TObject);
var
  i: Integer;
begin
  if pnlAddColPerso.Visible then exit;
  if pnlAltColPerso.Visible then exit;
  if txtBuscaColetPeso.Focused then Exit;

  if (not PerguntaSimNao('Colar itens da área de transferência?', fmIndex.titulo)) then Exit;

  for i := 0 to cboard.Items.Count-1 do
  begin
    if (FileExists(cboard.Items[i])) or (DirectoryExists(cboard.Items[i])) then
    begin
      txtCapaColet.Text := '';
      txtColetanea.Text := '';
      txtAbrirColet.Text := cboard.Items[i];
      txtAbrirColetExit(Sender);

      if (DM.cdsCOLETANEAS_PERSO.Locate('NOME', txtColetanea.text, [])) then
        Continue;
      btAddColetPersoClick(Sender);
    end;
  end;
end;

procedure TfmIndex.btAddCategoriaAgendadosClick(Sender: TObject);
var
  id: string;
begin
  id := FormatDateTime('ddmmyyyyhhnnsszzz', Now);
  if (DM.cdsCategoriasItensAgendados.Locate('ID', id, [])) then
  begin
    application.messagebox('Não foi possível criar categoria. Tente novamente!', TITULO, MB_OK + mb_iconerror);
    exit;
  end;

  DM.cdsCategoriasItensAgendados.Append;
  DM.cdsCategoriasItensAgendados.FieldByName('ID').Value := id;
  DM.cdsCategoriasItensAgendados.FieldByName('NOME').Value := 'Categoria '+inttostr(DM.cdsCategoriasItensAgendados.RecordCount+1);
  DM.cdsCategoriasItensAgendados.Post;
  categoriasItensAgendadosClick(Sender);

  fIniciando.AppCreateForm(TfItensAgendados, fItensAgendados);
  fItensAgendados.id := id;
  fItensAgendados.tipo := 'CATEGORIA';
  fItensAgendados.ShowModal;
end;

procedure TfmIndex.btAddItemLiturgiaClick(Sender: TObject);
begin
  fIniciando.AppCreateForm(TfLiturgia, fLiturgia);
  fLiturgia.Caption := 'Adicionar Item';
  fLiturgia.id := '';
  fLiturgia.ShowModal;
end;

{$IFDEF MSWINDOWS}
procedure TfmIndex.WMDropFiles(var Msg: TWMDropFiles);
var
  numFiles, i, size: Integer;
  buffer: array[0..MAX_PATH] of Char;
begin
  try
    if not ((PageControl1.Visible) and (PageControl1.ActivePage = tsLiturgia)) then
    begin
      Msg.Result := 0;
      Exit;
    end;

    numFiles := DragQueryFile(Msg.Drop, $FFFFFFFF, nil, 0);
    for i := 0 to numFiles - 1 do
    begin
      size := DragQueryFile(Msg.Drop, i, nil, 0) + 1;
      if size > SizeOf(buffer) then size := SizeOf(buffer);
      DragQueryFile(Msg.Drop, i, buffer, size);

      fIniciando.AppCreateForm(TfLiturgia, fLiturgia);
      fLiturgia.Caption := 'Adicionar Item';
      fLiturgia.id := '';
      fLiturgia.arquivoInicial := buffer;
      fLiturgia.ShowModal;
    end;
  finally
    DragFinish(Msg.Drop);
    Msg.Result := 0;
  end;
end;
{$ELSE}
{ Arquivos arrastados do gerenciador de arquivos (Dolphin, Nautilus...) para a
  aba Liturgia: o mesmo do WMDropFiles do Delphi, um "Adicionar Item" por
  arquivo. A janela abre depois do evento de soltar (QueueAsyncCall), para o
  ShowModal nao rodar dentro do arraste, que ainda prende o programa de origem. }
procedure TfmIndex.FormDropFiles(Sender: TObject; const FileNames: array of string);
var
  i: Integer;
begin
  if not ((PageControl1.Visible) and (PageControl1.ActivePage = tsLiturgia)) then
    Exit;
  if FArquivosSoltos = nil then
    FArquivosSoltos := TStringList.Create;
  for i := 0 to High(FileNames) do
    if FileExists(FileNames[i]) then
      FArquivosSoltos.Add(FileNames[i]);
  if FArquivosSoltos.Count > 0 then
    Application.QueueAsyncCall(@AbreArquivosSoltos, 0);
end;

procedure TfmIndex.AbreArquivosSoltos(Data: PtrInt);
var
  arquivo: string;
begin
  while (FArquivosSoltos <> nil) and (FArquivosSoltos.Count > 0) do
  begin
    arquivo := FArquivosSoltos[0];
    FArquivosSoltos.Delete(0);
    fIniciando.AppCreateForm(TfLiturgia, fLiturgia);
    fLiturgia.Caption := 'Adicionar Item';
    fLiturgia.id := '';
    fLiturgia.arquivoInicial := arquivo;
    fLiturgia.ShowModal;
  end;
end;
{$ENDIF}

procedure TfmIndex.bsSkinSpeedButton8Click(Sender: TObject);
begin
  if (not PerguntaSimNao('Deseja realmente remover os itens anteriores a data de hoje?', titulo))
    then Exit;

  removeItensAgendadosPassados;
end;

procedure TfmIndex.btHinoSlideMusicaClick(Sender: TObject);
var
  txt: string;
begin
  if DM.qrHINOS.RecordCount <= 0 then
  begin
    application.MessageBox('Hino não encontrado!', TITULO, mb_ok + mb_iconerror);
    txtHino.SetFocus;
    Exit;
  end;
  if (TComponent(Sender).Tag = 2)
    then txt := 'PB'
    else txt := '';

  fmIndex.abreLetraMusica('BD',txt,DM.qrHINOS.FieldByName('ID').AsInteger,(TComponent(Sender).Tag < 3));
end;

procedure TfmIndex.btHinoSlideMusicaNClick(Sender: TObject);
var
  txt: string;
begin
  if DM.qrHINOSN.RecordCount <= 0 then
  begin
    application.MessageBox('Hino não encontrado!', TITULO, mb_ok + mb_iconerror);
    txtHinoN.SetFocus;
    Exit;
  end;
  if (TComponent(Sender).Tag = 2)
    then txt := 'PB'
    else txt := '';

  fmIndex.abreLetraMusica('BD',txt,DM.qrHINOSN.FieldByName('ID').AsInteger,(TComponent(Sender).Tag < 3));
end;

procedure TfmIndex.btAbreColJAClick(Sender: TObject);
begin
  abrePagina(tsJA);
end;

procedure TfmIndex.bsSkinSpeedButton9Click(Sender: TObject);
begin
  abrePagina(tsBiblia);
end;

procedure TfmIndex.seTamanhoTextoAuxChange(Sender: TObject);
begin
  gravaParam('Musicas', 'Tamanho Texto Aux', TComboBox(Sender).Text);
end;

procedure TfmIndex.seTamanhoTextoChange(Sender: TObject);
begin
  gravaParam('Musicas', 'Tamanho Texto', TComboBox(Sender).Text);
end;

procedure TfmIndex.seTamanhoTextoRetornoChange(Sender: TObject);
begin
  gravaParam('Musicas', 'Tamanho Texto Retorno', TComboBox(Sender).Text);
end;

procedure TfmIndex.seTamanhoTituloChange(Sender: TObject);
begin
  gravaParam('Musicas', 'Tamanho Titulo', TComboBox(Sender).Text);
end;

procedure TfmIndex.bsSkinTabSheet5Show(Sender: TObject);
begin
  AjustaLarguraCamposDBGrid(bsSkinDBGrid1);
end;

procedure TfmIndex.bsSkinTabSheet6Show(Sender: TObject);
begin
  loadCol.Strings.Values['COLETANEAS_PERSO_ONL'] := '';
  abrePagina(tsColetaneasOnlinePerso);
  AjustaLarguraCamposDBGrid(bsSkinDBGrid3);
end;

procedure TfmIndex.bsSkinTabSheet7Show(Sender: TObject);
begin
  carregaFavoritos();
  AjustaLarguraCamposDBGrid(bsSkinDBGrid4);
end;

procedure TfmIndex.btAnotTempoClick(Sender: TObject);
var
  i: integer;
  tempo: string;
begin
  if (loadCol.Strings.Values['CRONO:ID_TEMPO_GR'] = '') then
    loadCol.Strings.Values['CRONO:ID_TEMPO_GR'] := '1';

  i := StrToInt(loadCol.Strings.Values['CRONO:ID_TEMPO_GR']);
  loadCol.Strings.Values['CRONO:ID_TEMPO_GR'] := IntToStr(i + 1);

  tempo := lmdCrono.Caption;

  { Port: item da lista e so o texto (era TbsSkinOfficeItem do bsSkin) }
  lbCrono.Items.Add(formatfloat('00', i) + ' - ' + tempo);
  lbCrono.ItemIndex := lbCrono.Items.Count - 1;
  if (fMonitorCronometro <> nil) then
  begin
    fMonitorCronometro.lbCrono.Items := lbCrono.Items;
    fMonitorCronometro.lbCrono.ItemIndex := lbCrono.ItemIndex;
  end;
end;

procedure TfmIndex.btSortearClick(Sender: TObject);
begin
  if (Sender <> nil) and (not TSpeedButton(Sender).Enabled) then Exit;

  if DM.tmrSorteio.Enabled = false then
    DM.tmrSorteio.Enabled := true;

  if (Trim(opSort_Ini.Text) <> '') or (Trim(opSort_Fin.Text) <> '') then
    btAddSorteioClick(Sender);

  if vlSorteio.Strings.Count <= 0 then
  begin
    lmdSorteio.Caption := '----';
    if fMonitorSorteio <> nil then
      fMonitorSorteio.lmdSorteio.Caption := lmdSorteio.Caption;
    application.messagebox('Não há itens disponíveis para serem sorteados!', TITULO, mb_ok + mb_iconexclamation);
    if opSort_Ini.CanFocus then opSort_Ini.SetFocus;
    exit;
  end;

  vSorteioAnimFim := IncMilliSecond(Now,trunc(seSorteioTempo.Value*1000));
  gSorteio.Max := trunc(vSorteioAnimFim * 10000000000);
  gSorteio.Min := trunc(now * 10000000000);

  pnlSorteio.DoubleBuffered := True;
  DM.tmrSortear.Enabled := true;
end;

procedure TfmIndex.desenvolvedor(ativo: boolean);
begin
  if (ativo = true) then
  begin
    if (DM.PasswordDialog.Password <> senha_bd) then
    begin
      DM.PasswordDialog.Execute;
      if (DM.PasswordDialog.Password <> senha_bd) then
      begin
        if (DM.PasswordDialog.Password <> '') then
          Application.MessageBox('Senha incorreta!',TITULO,mb_ok+mb_iconerror);
        Exit;
      end;
    end;
  end;

    { Delphi: bsAppMenu1.Items[0].Visible := ativo - o item DESENVOLVEDOR
      da coluna (a pagina ampDesenvolvedor continua existindo e faz parte
      do menu quando visivel) }
    if FAppMenuItens[0] <> nil then
    begin
      FAppMenuItens[0].Visible := ativo;
      OrganizaAppMenu;
    end;
  { 133 px do .dfm: no Qt o texto em negrito e mais largo e saia cortado dos
    dois lados; a caixa cresce para caber, com folga de 8 px de cada lado }
  if ativo then
    pnlModDes.Width := Max(133, pnlModDes.Canvas.TextWidth(pnlModDes.Caption) + 16);
  pnlModDes.Visible := ativo;
  txtIDMusica.Visible := ativo;
  gpLiturgiaDes.Visible := ativo;

  if (fEditorSlides <> nil) then
  begin
    fEditorSlides.param.Visible := ativo;
    fEditorSlides.dbGrid.Visible := ativo;
    fEditorSlides.lbTempos.Visible := ativo;
  end;
  if (fMusica <> nil) then
  begin
    fMusica.pnlAdm.Visible := ativo;
    fMusica.pnGrid.Visible := ativo;
  end;
end;

function TfmIndex.diretorio(dir:string): string;
begin
  dir := StringReplace(dir,'\\','\',[rfIgnoreCase, rfReplaceAll]);
  result := dir;
end;

function TfmIndex.DownloadArquivo(const Origem, Destino: string): Boolean;
{ Port: WinInet (InternetOpen/InternetOpenURL/InternetReadFile) -> TIdHTTP }
var
  http: TIdHTTP;
  mem: TMemoryStream;
begin
  Result := False;
  http := TIdHTTP.Create(nil);
  mem := TMemoryStream.Create;
  try
    try
      http.Get(Origem, mem);
      if mem.Size > 0 then
      begin
        mem.SaveToFile(Destino);
        Result := True;
      end;
    except
      on E: Exception do
        gravaLog('DownloadArquivo(' + Origem + '): ' + E.ClassName + ' - ' + E.Message);
    end;
  finally
    mem.Free;
    http.Free;
  end;
end;

procedure TfmIndex.edtKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if ((Key = 84) and (Shift = [ssCtrl]) or
      (Key = 65) and (Shift = [ssCtrl])) then
  begin
    TEdit(Sender).SelectAll;
  end;
end;

procedure TfmIndex.escSBTempo;
var
  agora: TDateTime;
  crono: TTime;
  MyHora, MyMinuto, MySegundo, MyMiliSegundo: Word;
  Segundos: integer;
begin
  agora := now();
  crono := tEscSBCrono - agora;

  if (tEscSBCrono < agora) and (not cbEscSBZerarTempo.Checked)
    then lmdEscSbR.Caption := '-'+formatdatetime(cbFormatoTempoES.Items[cbFormatoTempoES.ItemIndex], crono)
    else lmdEscSbR.Caption := formatdatetime(cbFormatoTempoES.Items[cbFormatoTempoES.ItemIndex], crono);

  if (tEscSBCrono < agora) and (lmdEscSbR.Font.Color <> csEscsbCor3.ColorValue)
    then lmdEscSbR.Font.Color := csEscsbCor3.ColorValue
  else if (tEscSBCrono >= agora) and (lmdEscSbR.Font.Color <> csEscsbCor2.ColorValue)
    then lmdEscSbR.Font.Color := csEscsbCor2.ColorValue;

  DecodeTime(crono, MyHora, MyMinuto, MySegundo, MyMiliSegundo);
  Segundos := MyMiliSegundo + (MySegundo * 1000) + (MyMinuto * 60000) + (MyHora * 3600000);
  if (Segundos > gEscSbR.Max) then
    gEscSbR.Max := Segundos;
  gEscSbR.Position := Segundos;

  if (rbgAudioES.Visible) and (tEscSBCrono > agora) and (formatdatetime('hh:mm:ss', crono) = '00:05:10') and (cgEscSBAudio.Checked[1]) then
  begin
    paraAudioES;
    btOuvir.Caption := 'Ouvir';
    btOuvir.Down := False;
    btOuvir.ImageIndex := 7;

    cbMusica.ItemIndex := 1;
    selMusica();
    btOuvirClick(btOuvir);
  end;
  if (rbgAudioES.Visible) and (tEscSBCrono > agora) and (formatdatetime('hh:mm:ss', crono) = '00:01:10') and (cgEscSBAudio.Checked[2]) then
  begin
    paraAudioES;
    btOuvir.Caption := 'Ouvir';
    btOuvir.Down := False;
    btOuvir.ImageIndex := 7;

    cbMusica.ItemIndex := 2;
    selMusica();
    btOuvirClick(btOuvir);
  end;
  if (tEscSBCrono <= now()) and (cbEscSBZerarTempo.Checked) then
  begin
    btLigar.Caption := 'Ligar';
    btLigar.Down := False;
    btLigar.ImageIndex := 20;
    gEscSbR.Max := 1;
    gEscSbR.Position := 1;
    lmdEscSbR.Font.Color := csEscsbCor2.ColorValue;

    bsAddT1.Enabled := not(btLigar.Caption = 'Ligar');
    bsAddT5.Enabled := not(btLigar.Caption = 'Ligar');
    bsAddT10.Enabled := not(btLigar.Caption = 'Ligar');
    bsAddTm1.Enabled := not(btLigar.Caption = 'Ligar');
    bsAddTm5.Enabled := not(btLigar.Caption = 'Ligar');
    bsAddTm10.Enabled := not(btLigar.Caption = 'Ligar');
  end;

  if (fMonitorCronometroCulto <> nil) then
  begin
    fMonitorCronometroCulto.gEscSbR.Max := gEscSbR.Max;
    fMonitorCronometroCulto.gEscSbR.Position := gEscSbR.Position;
    fMonitorCronometroCulto.lmdEscSbR.Caption := lmdEscSbR.Caption;
    fMonitorCronometroCulto.lmdEscSbR.Font.Color := lmdEscSbR.Font.Color;
  end;
end;

{ Troca de versao da Busca Biblica. O Delphi lia a sigla do cursor de
  qrBIBLIA_VERSAO_2, que o combo da skin movia; o TDBLookupComboBox do LCL
  guarda as chaves numa lista propria e nao move o cursor, entao a sigla lida
  era sempre a do registro parado (ACF) e a troca nao tinha efeito. Agora vem
  do KeyValue (OnChange cobre tambem o teclado; a guarda evita repetir).
  Com termo digitado a busca e refeita na nova versao e, se o versiculo que
  estava na previa/Monitor 2 tambem aparece nela, ele continua selecionado,
  agora com o texto da nova versao. }
procedure TfmIndex.dblBibVersao2Change(Sender: TObject);
var
  ref: TStringArray;
begin
  if carrega_opc or VarIsNull(dblBibVersao2.KeyValue) then Exit;
  if VarToStr(dblBibVersao2.KeyValue) = loadCol.Strings.Values['BIBLIA_BUSCA_VERSAO'] then Exit;
  loadCol.Strings.Values['BIBLIA_BUSCA_VERSAO'] := VarToStr(dblBibVersao2.KeyValue);
  gravaParam('Busca Biblica', 'Versão', loadCol.Strings.Values['BIBLIA_BUSCA_VERSAO']);

  if Trim(txtBibLocaliza.Text) = '' then Exit;

  ref := loadCol.Strings.Values['BIBLIA_BUSCA_REF'].Split([';']);

  Screen.Cursor := crHourGlass;
  try
    carregaBiblia('BUS');
    if (Length(ref) = 3) and DM.qrBIBLIA_BUSCA.Active and
      DM.qrBIBLIA_BUSCA.Locate('LIVRO;CAPITULO;VERSICULO',
      VarArrayOf([StrToIntDef(ref[0], 0), StrToIntDef(ref[1], 0),
      StrToIntDef(ref[2], 0)]), []) then
      DBCtrlGridBibliaBuscaClick(nil)
    else
    begin
      DBCtrlGridBibliaBusca.ScrollBy(0);
      DBCtrlGridBibliaBusca.Invalidate;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
end;

procedure TfmIndex.dblBibVersao2Click(Sender: TObject);
begin
  dblBibVersao2Change(Sender);
end;

{ Nome da versao: com a fonte do Qt "NTLH (Nova Tradução na Linguagem de
  Hoje)" nao cabia nos 256 px do Delphi; a caixa rolava o texto e escondia a
  sigla, e a lista cortava os nomes. A caixa (e o grupo) crescem ate caber o
  maior nome; so cresce, entao chamar de novo nao muda nada. }
procedure TfmIndex.AjustaLarguraVersao(cb: TDBLookupComboBox);
const
  SETA = 36; //botao da seta + margens internas do combo no Qt
var
  bmp: TBitmap;
  i, w, maior, falta: Integer;
begin
  if (cb.Parent = nil) or (cb.Items.Count = 0) then Exit;
  bmp := TBitmap.Create;
  try
    bmp.SetSize(1, 1);
    bmp.Canvas.Font.Assign(cb.Font);
    maior := 0;
    for i := 0 to cb.Items.Count - 1 do
    begin
      w := bmp.Canvas.TextWidth(cb.Items[i]);
      if w > maior then
        maior := w;
    end;
  finally
    bmp.Free;
  end;
  falta := maior + SETA - cb.Width;
  if falta > 0 then
  begin
    cb.Parent.Width := cb.Parent.Width + falta;
    cb.Width := cb.Width + falta;
    RibbonRolagemAtualiza(bsRibbon1); { o grupo seguinte anda junto }
  end;
end;

{ Troca de versao da Biblia. O OnClick do TDBLookupComboBox no LCL pode disparar
  antes de o KeyValue ser atualizado (e nao dispara pelo teclado): o OnChange
  roda depois da mudanca. A guarda evita recarregar quando o valor nao mudou. }
procedure TfmIndex.dblBibVersaoChange(Sender: TObject);
begin
  dblBibVersaoClick(Sender);
end;

procedure TfmIndex.dblBibVersaoClick(Sender: TObject);
begin
  if VarIsNull(dblBibVersao.KeyValue) then Exit;
  if VarToStr(dblBibVersao.KeyValue) = loadCol.Strings.Values['BIBLIA_VERSAO'] then Exit;
  loadCol.Strings.Values['BIBLIA_VERSAO'] := VarToStr(dblBibVersao.KeyValue);
  if (loadCol.Strings.Values['BIBLIA_P_LIVRO'] <> loadCol.Strings.Values['BIBLIA_LIVRO']) then
  begin
    loadCol.Strings.Values['BIBLIA_LIVRO'] := loadCol.Strings.Values['BIBLIA_P_LIVRO'];
    loadCol.Strings.Values['BIBLIA_LIVRO_SIGLA'] := loadCol.Strings.Values['BIBLIA_P_LIVRO_SIGLA'];
    loadCol.Strings.Values['BIBLIA_LIVRO_NOME'] := loadCol.Strings.Values['BIBLIA_P_LIVRO_NOME'];
    loadCol.Strings.Values['BIBLIA_CAPITULO'] := loadCol.Strings.Values['BIBLIA_P_CAPITULO'];
  end;
  if (loadCol.Strings.Values['BIBLIA_P_CAPITULO'] <> loadCol.Strings.Values['BIBLIA_P_CAPITULO']) then
  begin
    loadCol.Strings.Values['BIBLIA_CAPITULO'] := loadCol.Strings.Values['BIBLIA_P_CAPITULO'];
  end;
  carregaBiblia('VSC');
  DBCtrlGridBibliaVersiculoClick(DBCtrlGridBibliaVersiculo);
end;

procedure TfmIndex.Localizar(ValorBusca: string; RichEdit: TMemo; recolore: boolean);
var
  textoU, buscaU: UnicodeString;
  primeiroIni, primeiroTam: Integer;
  posAtual, p: Integer;

  { Busca case-insensitive em UnicodeString (equivale ao FindText sem
    stMatchCase do Delphi). Devolve o indice 1-based ou 0. }
  function AchaTexto(const Sub, Texto: UnicodeString; Inicio: Integer): Integer;
  var
    i, lenSub, maxI: Integer;
  begin
    Result := 0;
    lenSub := Length(Sub);
    if lenSub = 0 then
      Exit;
    maxI := Length(Texto) - lenSub + 1;
    for i := Inicio to maxI do
      if WideCompareText(Copy(Texto, i, lenSub), Sub) = 0 then
        Exit(i);
  end;

begin
  { O TMemo do Qt6 usa posicoes em unidades UTF-16 (QString), enquanto
    Length/Pos trabalham em bytes UTF-8. Por isso a busca e feita sobre a
    versao Unicode do texto, e SelStart/SelLength ja saem na unidade certa. }
  textoU := UTF8Decode(RichEdit.Text);
  buscaU := UTF8Decode(ValorBusca);

  primeiroIni := -1;
  primeiroTam := 0;

  if buscaU = '' then
  begin
    RichEdit.SelStart := 0;
    RichEdit.SelLength := 0;
    Exit;
  end;

  posAtual := 1;
  while True do
  begin
    p := AchaTexto(buscaU, textoU, posAtual);
    if p = 0 then
      Break;
    if primeiroIni < 0 then
    begin
      primeiroIni := p - 1;
      primeiroTam := Length(buscaU);
    end;
    posAtual := p + Length(buscaU);
  end;

  { O TMemo nao tem SelAttributes.Color (realce vermelho do Delphi). Como
    retorno visual, deixa a primeira ocorrencia selecionada, o que tambem
    rola a letra ate ela; sem ocorrencia, restaura o cursor no inicio. }
  if primeiroIni >= 0 then
  begin
    RichEdit.SelStart := primeiroIni;
    RichEdit.SelLength := primeiroTam;
  end
  else
  begin
    RichEdit.SelStart := 0;
    RichEdit.SelLength := 0;
  end;
end;

function TfmIndex.formataIntervaloNum(S: string): string;
var
  str: TStringList;
  arr: array of integer;
  i,ant: Integer;
  u: string;
begin
  str := TStringList.Create;
  ExtractStrings([','], [], PChar(S), str);
  str.Sorted := True;
  str.Duplicates := dupIgnore;
  setlength(arr,str.Count);
  u := '';
  for i := 0 to str.Count-1 do
  begin
    if (u <> str[i]) then
    begin
      arr[i] := StrToInt(str[i]);
      u := str[i];
    end;
  end;

  aSort(arr);
  S := '';
  ant := 0;
  for i := 0 to Length(arr)-1 do
  begin
    if (arr[i] > 0) then
    begin
      if (ant = 0) then
      begin
        S := S+IntToStr(arr[i]);
      end
      else if (arr[i]-ant = 1) and (Length(arr)-1 > i) and (arr[i+1]-arr[i] = 1) then
      begin
        S := S+'-';
      end
      else
      begin
        S := S+','+IntToStr(arr[i]);
      end;
      S := StringReplace(S, '-,', '-', [rfIgnoreCase, rfReplaceAll]);
      S := StringReplace(S, '--', '-', [rfIgnoreCase, rfReplaceAll]);
      ant := arr[i];
    end;
  end;
  S := StringReplace(S, '-,', '-', [rfIgnoreCase, rfReplaceAll]);
  S := StringReplace(S, '--', '-', [rfIgnoreCase, rfReplaceAll]);
  Result := S;
  str.Free;
end;

procedure TfmIndex.formataTexto(RichEdit: TMemo);
var
  iPosINI, iPosTAM: integer;
  txt_pre, txt, txt_pos: string;
  i: integer;
  rico: Boolean;
begin
  { Qt6: SelStart/SelLength contam caracteres (UTF8Length), nao bytes; e o
    rotulo [LETRA_AUX] vai em negrito pelo uTextoRico, como o SelAttributes
    do Delphi. Sem o widget criado, so tira os colchetes. }
  rico := TextoRicoDisponivel(RichEdit);
  RichEdit.SelStart := 0;
  RichEdit.SelLength := UTF8Length(RichEdit.text);
  if rico then
    TRLimpaFormatacao(RichEdit);

  paramtemp.lines.Clear;

  while Pos('[', RichEdit.text) > 0 do
  begin
    iPosINI := Pos('[', RichEdit.text);
    iPosTAM := Pos(']', Copy(RichEdit.text, iPosINI, Length(RichEdit.text)));

    txt_pre := Copy(RichEdit.Text, 1, iPosINI - 1);
    txt := Copy(RichEdit.Text, iPosINI + 1, iPosTAM - 2);
    txt_pos := Copy(RichEdit.Text, iPosINI + iPosTAM, Length(RichEdit.Text));

    RichEdit.text := txt_pre + txt + txt_pos;
    if iPosTAM > 0 then
    begin
      paramtemp.Lines.Add(IntToStr(UTF8Length(StringReplace(txt_pre, #13#10, ' ', [rfIgnoreCase, rfReplaceAll]))) + ',' + IntToStr(UTF8Length(StringReplace(txt, #13#10, ' ', [rfIgnoreCase, rfReplaceAll]))));

    end;
  end;

  for i := 0 to paramtemp.Lines.Count - 1 do
  begin
    iPosINI := StrToInt(Copy(paramtemp.Lines[i], 1, Pos(',', paramtemp.Lines[i]) - 1));
    iPosTAM := StrToInt(Copy(paramtemp.Lines[i], Pos(',', paramtemp.Lines[i]) + 1, Length(paramtemp.Lines[i])));
    RichEdit.SelStart := iPosINI;
    RichEdit.SelLength := iPosTAM;
    if rico then
      TRDefineNegrito(RichEdit, True);
//    Application.Processmessages;
  end;

  RichEdit.SelStart := 0;
  RichEdit.SelLength := 0;
end;

procedure TfmIndex.FormResize(Sender: TObject);
var
  i: integer;
begin
  for i := 1 to loadCol.RowCount - 1 do
    if loadCol.Cells[1, i] = 'ok' then
      loadCol.Cells[1, i] := '';

  if PageControl1.Visible = true then
  begin
    try
      PageControl1.Pages[PageControl1.ActivePageIndex].OnShow(Sender);
    except
      //
    end;
  end;

  { grade da aba Biblia acompanha o tamanho da janela }
  AjustaGradeBiblia;

  { menu do programa aberto: reposiciona o overlay e as paginas }
  if pnlAppMenu.Visible then
  begin
    pnlAppMenu.SetBounds(0, 0, ClientWidth, ClientHeight);
    OrganizaAppMenu;
  end;

  {$IFNDEF MSWINDOWS}
  { Frameless: reposiciona/esconde arestas de redimensionamento }
  AtualizaArestasRedimensionamento;
  {$ENDIF}
end;

function TfmIndex.primeiroIntervaloNum(S: string): string;
var
  p: Integer;
begin
  Result := Trim(S);
  p := Pos(',', Result);
  if (p > 0) then
    Result := Trim(Copy(Result, 1, p-1));
end;

function TfmIndex.geraIntervaloNum(S: string): string;
var
  str: TStringList;
  str2: TStringList;
  mi,ma: integer;
  i,j: Integer;
begin
  S := StringReplace(S, ';', ',', [rfIgnoreCase, rfReplaceAll]);
  str := TStringList.Create;
  ExtractStrings([','], [], PChar(S), str);
  S := '';
  for i := 0 to str.Count-1 do
  begin
    str2 := TStringList.Create;
    ExtractStrings(['-'], [], PChar(str[i]), str2);
    mi := 9999;
    ma := 0;
    for j := 0 to str2.Count-1 do
    begin
      if (StrToInt(str2[j]) > ma)
        then ma := StrToInt(str2[j]);

      if (StrToInt(str2[j]) < mi)
        then mi := StrToInt(str2[j]);
    end;

    for j := mi to ma do
    begin
      if S <> '' then
        S := S + ',';
      S := S + IntToStr(j);
    end;
    str2.Free;
  end;
  str.Free;
  result := S;
end;

procedure TfmIndex.inicializaBiblia;
begin
  if (loadCol.Strings.Values['BIBLIA_F'] <> 'okf') then
  begin
    lmdBibliaTxt.Caption := '';
    lmdBibliainfo.Caption := '';

    DM.qrBUSCA_VERSAO.Close;
    DM.qrBUSCA_VERSAO.ParamByName('SIGLA').AsString := lerParam('Biblia', 'Versão', '.');
    DM.qrBUSCA_VERSAO.Open;
    if (DM.qrBUSCA_VERSAO.RecordCount <= 0) then
    begin
      fmIndex.apagaParam('Biblia');
      DM.qrBUSCA_VERSAO_1.Close;
      DM.qrBUSCA_VERSAO_1.Open;
      while not DM.qrBUSCA_VERSAO_1.Eof do
      begin
        loadCol.Strings.Values['BIBLIA_VERSAO'] := DM.qrBUSCA_VERSAO_1.FieldByName('VERSAO').AsString;
        loadCol.Strings.Values['BIBLIA_LIVRO_SIGLA'] := DM.qrBUSCA_VERSAO_1.FieldByName('SIGLA').AsString+'.';
        loadCol.Strings.Values['BIBLIA_LIVRO_NOME'] := DM.qrBUSCA_VERSAO_1.FieldByName('LIVRO').AsString;
        DM.qrBUSCA_VERSAO_1.next;
      end;
    end
    else
    begin
      loadCol.Strings.Values['BIBLIA_VERSAO'] := lerParam('Biblia', 'Versão', '');
      loadCol.Strings.Values['BIBLIA_LIVRO_SIGLA'] := lerParam('Biblia', 'Livro Sigla', '');
      loadCol.Strings.Values['BIBLIA_LIVRO_NOME'] := lerParam('Biblia', 'Livro Nome', '');
    end;
    loadCol.Strings.Values['BIBLIA_F'] := 'okf';
    loadCol.Strings.Values['BIBLIA_LIVRO'] := lerParam('Biblia', 'Livro', '1');
    loadCol.Strings.Values['BIBLIA_CAPITULO'] := lerParam('Biblia', 'Capitulo', '1');
    loadCol.Strings.Values['BIBLIA_VERSICULO'] := '0';

    loadCol.Strings.Values['BIBLIA_P_VERSAO'] := loadCol.Strings.Values['BIBLIA_VERSAO'];
    loadCol.Strings.Values['BIBLIA_P_LIVRO'] := loadCol.Strings.Values['BIBLIA_LIVRO'];
    loadCol.Strings.Values['BIBLIA_P_LIVRO_SIGLA'] := loadCol.Strings.Values['BIBLIA_LIVRO_SIGLA'];
    loadCol.Strings.Values['BIBLIA_P_LIVRO_NOME'] := loadCol.Strings.Values['BIBLIA_LIVRO_NOME'];
    loadCol.Strings.Values['BIBLIA_P_CAPITULO'] := loadCol.Strings.Values['BIBLIA_CAPITULO'];
    loadCol.Strings.Values['BIBLIA_P_VERSICULO'] := loadCol.Strings.Values['BIBLIA_VERSICULO'];

    busBibliaLivro.Items.Clear;
    DM.qrBIBLIA_BUS_LIVROS.Close;
    DM.qrBIBLIA_BUS_LIVROS.Open;
    DM.qrBIBLIA_BUS_LIVROS.First;
    while not DM.qrBIBLIA_BUS_LIVROS.Eof do
    begin
      busBibliaLivro.Items.Add(DM.qrBIBLIA_BUS_LIVROS.FieldByName('LIVRO').AsString);
      DM.qrBIBLIA_BUS_LIVROS.Next;
    end;

    carregaBiblia('VER');
    carregaBiblia('LIV');
    carregaBiblia('CAP');
    carregaBiblia('VSC');

    if not DM.cdsBIBLIA_HISTORICO.Active then
    begin
      DM.cdsBIBLIA_HISTORICO.CreateDataSet;
      DM.cdsBIBLIA_HISTORICO.IndexName := 'ORDER_DATAHORA';
    end;

  end;

  if (loadCol.Strings.Values['BIBLIA'] <> 'ok') then
  begin
    loadCol.Strings.Values['BIBLIA'] := 'ok';

    DBCtrlGridBibliaLivro.RowCount := Trunc(DBCtrlGridBibliaLivro.ClientHeight / 75);
    DBCtrlGridBibliaLivro.ColCount := Trunc(DBCtrlGridBibliaLivro.ClientWidth / 75);
    //A consulta pode ter sido aberta antes da grade saber quantas colunas tem
    completaColunasLivros;

    DBCtrlGridBibliaCapitulo.RowCount := Trunc(DBCtrlGridBibliaCapitulo.ClientHeight / 40);
    DBCtrlGridBibliaCapitulo.ColCount := Trunc(DBCtrlGridBibliaCapitulo.ClientWidth / 40);
    //A consulta pode ter sido aberta antes da grade saber quantas colunas tem
    completaColunasCapitulos;

    DBCtrlGridBibliaVersiculo.RowCount := Trunc(DBCtrlGridBibliaVersiculo.ClientHeight / 80);
    DBCtrlGridBibliaVersiculo.ColCount := 1;

    DBCtrlGridBibliaHistorico.RowCount := Trunc(DBCtrlGridBibliaHistorico.ClientHeight / 90);
    DBCtrlGridBibliaHistorico.ColCount := 1;

    loadCol.Strings.Values['BIBLIA'] := 'ok';
    loadCol.Strings.Values['BIBLIA_IMG'] := '|';
    loadCol.Strings.Values['BIBLIA_IMG_E'] := '|';

    carregaConfiguracoes('BIBLIA');
  end;

end;

{ Cria (uma vez) os rotulos de exibicao da previa da Biblia dentro de pnlBiblia. }
procedure TfmIndex.GarantePreviaBiblia;
begin
  if FBibDispTxt = nil then
  begin
    FBibDispTxt := TLabel.Create(Self);
    FBibDispTxt.Parent := pnlBiblia;
    FBibDispTxt.Alignment := taCenter;
    FBibDispTxt.AutoSize := False;
    FBibDispTxt.WordWrap := False;
    FBibDispTxt.Transparent := True;
    FBibDispTxt.Layout := tlCenter;
  end;
  if FBibDispInfo = nil then
  begin
    FBibDispInfo := TLabel.Create(Self);
    FBibDispInfo.Parent := pnlBiblia;
    FBibDispInfo.Alignment := taRightJustify;
    FBibDispInfo.AutoSize := False;
    FBibDispInfo.WordWrap := False;
    FBibDispInfo.Transparent := True;
    FBibDispInfo.Layout := tlCenter;
  end;
end;

{ Grade da aba Biblia: no Delphi e um TGridPanel (3 colunas iguais: Livros em
  coluna cheia; Capitulos e Versiculos no topo; Previa embaixo das colunas 2 e
  3). No port virou TPanel e os filhos ficavam com a largura de projeto. Aqui
  as posicoes sao recalculadas pela area disponivel. }
{ Barra de rolagem vertical de um grid de cartoes (livros, capitulos,
  versiculos). O Delphi tem uma barra (bsSkinScrollBar) ligada a cada grid; no
  port nao havia barra, entao a rolagem nao funcionava. A barra fica a direita,
  dentro do painel do proprio grid, e e ligada em VScrollBar. }
procedure TfmIndex.CriaBarraGrade(g: TDBCardGrid);
var
  sb: TScrollBar;
begin
  if (g = nil) or (g.Parent = nil) or (g.VScrollBar <> nil) then Exit;
  sb := TScrollBar.Create(Self);
  sb.Parent := g.Parent;
  sb.Kind := sbVertical;
  sb.Align := alRight;
  sb.Width := 17;
  sb.Min := 0;
  sb.Max := 1;
  sb.PageSize := 1;
  sb.SmallChange := 1;
  sb.LargeChange := 1;
  { a barra precisa vir antes do grid na ordem de alinhamento (alRight antes de alClient) }
  g.Parent.SetControlIndex(sb, g.Parent.GetControlIndex(g));
  g.VScrollBar := sb;
end;

procedure TfmIndex.AjustaGradeBiblia;
var
  W, H, c, m: Integer;
begin
  if (GridPanel74 = nil) or (bsSkinExPanel7 = nil) then Exit;
  CriaBarraGrade(DBCtrlGridBibliaLivro);
  CriaBarraGrade(DBCtrlGridBibliaCapitulo);
  CriaBarraGrade(DBCtrlGridBibliaVersiculo);
  W := GridPanel74.ClientWidth;
  H := GridPanel74.ClientHeight;
  if (W < 300) or (H < 200) then Exit;
  c := W div 3;
  m := H div 2;
  { Livros, Capitulos e Versiculos tem titulo e contorno (TfmPainelFormatar,
    o TbsSkinExPanel do Delphi) e, como no Delphi, um respiro entre eles e
    abaixo da faixa de abas: encostado nela, o titulo cinza dava a cor da aba
    ativa }
  bsSkinExPanel7.SetBounds(2, 2, c - 4, H - 2);
  bsSkinExPanel8.SetBounds(c + 2, 2, c - 4, m - 4);
  bsSkinExPanel5.SetBounds(2 * c + 2, 2, W - 2 * c - 4, m - 4);
  bsSkinPanel4.SetBounds(c, m, W - c, H - m);

  { colunas e linhas acompanham o tamanho de cada grade (BibliaGradeResize);
    os quatro paineis acompanham a pagina (GridPanel74Resize) }
  if not Assigned(DBCtrlGridBibliaLivro.OnResize) then
  begin
    GridPanel74.OnResize := @GridPanel74Resize;
    DBCtrlGridBibliaLivro.OnResize := @BibliaGradeResize;
    DBCtrlGridBibliaCapitulo.OnResize := @BibliaGradeResize;
    DBCtrlGridBibliaVersiculo.OnResize := @BibliaGradeResize;
    DBCtrlGridBibliaHistorico.OnResize := @BibliaGradeResize;
  end;
  BibliaGradeResize(DBCtrlGridBibliaLivro);
  BibliaGradeResize(DBCtrlGridBibliaCapitulo);
  BibliaGradeResize(DBCtrlGridBibliaVersiculo);
  BibliaGradeResize(DBCtrlGridBibliaHistorico);
end;

{ A pagina da Biblia tambem muda de tamanho sem a janela mudar: quando ela e
  a primeira aba aberta, a faixa de abas aparece depois e a pagina encolhe.
  Os quatro paineis ficavam com a altura antiga e a lista de livros passava
  por baixo da barra de status, com a ultima linha cortada. }
procedure TfmIndex.GridPanel74Resize(Sender: TObject);
begin
  AjustaGradeBiblia;
end;

{ Numero de colunas e linhas das grades da Biblia pelo tamanho atual, com as
  medidas do Delphi (inicializaBiblia): livros 75 x 75 (5 por linha),
  capitulos 40 x 40 (11 por linha), versiculos 80 e historico 90 de altura.
  O Delphi calcula uma vez, ao abrir, com a grade ja no tamanho final. No
  port, ao abrir, a grade ainda tinha a largura do projeto (294 px: 3 livros
  por linha), e com a janela maximizada cada livro ficava com ~145 x 125 px.
  Aqui a conta e refeita quando a grade muda de tamanho; a ultima linha so e
  completada de novo quando o numero de colunas muda. }
procedure TfmIndex.BibliaGradeResize(Sender: TObject);
var
  g: TDBCardGrid;
  c, r: Integer;
  mudouCol: Boolean;
  q: TSQLQuery;
  chave: string;
  atual: Variant;
begin
  g := TDBCardGrid(Sender);
  if (g.ClientWidth < 20) or (g.ClientHeight < 20) then
    Exit;
  if g = DBCtrlGridBibliaLivro then
  begin
    c := g.ClientWidth div 75;
    r := g.ClientHeight div 75;
  end
  else if g = DBCtrlGridBibliaCapitulo then
  begin
    c := g.ClientWidth div 40;
    r := g.ClientHeight div 40;
  end
  else if g = DBCtrlGridBibliaVersiculo then
  begin
    c := 1;
    r := g.ClientHeight div 80;
  end
  else
  begin
    c := 1;
    r := g.ClientHeight div 90;
  end;
  c := Max(1, c);
  r := Max(1, r);
  mudouCol := g.ColCount <> c;
  if mudouCol then
    g.ColCount := c;
  if g.RowCount <> r then
    g.RowCount := r;
  if mudouCol and ((g = DBCtrlGridBibliaLivro) or (g = DBCtrlGridBibliaCapitulo)) then
  begin
    { completar pode mudar os registros em branco e levar o cursor ao
      primeiro: o livro/capitulo escolhido volta a ser o atual }
    if g = DBCtrlGridBibliaLivro then
    begin
      q := DM.qrBIBLIA_LIVROS;
      chave := 'ID';
    end
    else
    begin
      q := DM.qrBIBLIA_CAPITULOS;
      chave := 'CAPITULO';
    end;
    if not q.Active then
      Exit;
    atual := q.FieldByName(chave).Value;
    completaColunasGrade(q, g, chave);
    if not VarIsNull(atual) and (q.FieldByName(chave).Value <> atual) then
      q.Locate(chave, atual, []);
  end;
end;

procedure TfmIndex.tsBibliaShow(Sender: TObject);
begin
  PaginaMenuAtiva(bsConfBiblia,tsBiblia);
  marcaAbaAberta(tsBiblia);
  AjustaGradeBiblia;
  inicializaBiblia;
end;

procedure TfmIndex.miOpcExportar1Click(Sender: TObject);
begin
  botao_trmenu.OnClick(Sender);
end;

function TfmIndex.ExtractBase64Data(const Base64String: string): string;
const
  Base64Prefix = 'base64,';
var
  PrefixPos: Integer;
begin
  // Encontra a posição do prefixo 'base64,'
  PrefixPos := Pos(Base64Prefix, Base64String);
  if PrefixPos > 0 then
    // Retorna a parte da string após o prefixo 'base64,'
    Result := Copy(Base64String, PrefixPos + Length(Base64Prefix), MaxInt)
  else
    // Se não houver prefixo, retorna a string original
    Result := Base64String;
end;

procedure TfmIndex.carregaParams;
var
  LinkPag: string;
  txt: string;
  Flags: Cardinal;
  vers: string;
  ip: TIdIPWatch;
  lParams: TStringList;
  versao_atu: TStringList;
begin
  if (paramexec.Strings.Values['internet'] <> '0') then
  begin
    if not InternetGetConnectedState(@Flags, 0) then
    begin
      if FileExists(dir_dados + 'configweb.ja') then
        Param.Strings.LoadFromFile(dir_dados + 'configweb.ja');
      Param.Strings.Values['internet_conexao'] := '0';
      Param.Strings.Values['download_params'] := '0';
    end
    else
    begin
      Buffer := 0;

      if (lerParam('Config', 'UltimaConexao', '') <> formatdatetime('yyyy-mm-dd', Now())) then
      begin
        gravaParam('Config', 'UltimaConexao', formatdatetime('yyyy-mm-dd', Now()));

        DM.progressDialog.MaxValue := StrToInt(lerParam('Config', 'Param Buffer', '100000'));
        { Indy nao carrega OpenSSL 3 neste ambiente; TFPHTTPClient via uHttpClient. }
        try
          LinkPag := HttpGet(url_params, api_token, 2);
          //txt := ExtraiTexto(LinkPag, '<params>', '</params>');
          txt := LinkPag;
          txt := IfThen(trim(txt) = '', '=', txt);
          Param.Strings.Text := txt;
          Param.Strings.SaveToFile(dir_dados + 'configweb.ja');
          Param.Strings.Values['internet_conexao'] := '1';
          Param.Strings.Values['download_params'] := '1';
          Param.Strings.Values['tentativas'] := '1';
        except
          on E: Exception do
          begin
            txt := DM.IdDecoderMIME.DecodeString(lerParam('Config', 'Params', '='));
            txt := IfThen(trim(txt) = '', '=', txt);
            Param.Strings.Text := txt;
            Param.Strings.Values['internet_conexao'] := '1';
            Param.Strings.Values['download_params'] := '0';
            erro_log.Lines.Add(E.Message);
            erro_log.Lines.Add(url_params);
            gravaParam('Config', 'UltimaConexao', 'ERR');
          end;
        end;

        if Buffer > 0 then
          gravaParam('Config', 'Param Buffer', IntToStr(Buffer));
        Buffer := 0;

        if (Trim(Param.Strings.Values['formulario']) <> '') then
        begin
          DM.qrVERSAO.Close;
          DM.qrVERSAO.Open;

          versao_atu := TStringList.Create;
          versao_atu.Delimiter := '.';
          versao_atu.DelimitedText := VersaoExe + '.' + DM.qrVERSAO.fieldbyname('VERSAO_BD').AsString;

          vers := versao_atu[0]+'.'+versao_atu[1]+'.'+versao_atu[4]+'.'+versao_atu[5];
          if (vers <> lerParam('Config', 'EnviaAcesso', '')) then
          begin
            DM.progressDialog.Value := 0;
            DM.progressDialog.MaxValue := StrToInt(lerParam('Config', 'Form Buffer', '200'));

            ip := nil;
            lParams := nil;
            try
              ip := TIdIPWatch.Create(nil);
              lParams := TStringList.Create;
              lParams.Add('tipo=acesso');
              lParams.Add('versao=' + vers);
              lParams.Add('versao_exe=' + VersaoExe);
              lParams.Add('datahora=' + formatdatetime('yyyy-mm-dd hh:nn:ss', Now()));
              lParams.Add('ip=' + ip.LocalIP);
              lParams.Add('dir=' + Application.ExeName);
              lParams.Add('parametros=' + GetCommandLine);
              paramtemp.Lines.Clear;
              paramtemp.Text := GetComputerNameFunc;
              lParams.Add('nome=' + trim(paramtemp.Lines[0]));
              paramtemp.Text := HttpPostForm(Param.Strings.Values['formulario'],
                lParams, api_token, 1);
            except
            end;
            FreeAndNil(lParams);
            FreeAndNil(ip);
            gravaParam('Config', 'EnviaAcesso', vers);

            if Buffer > 0 then
              gravaParam('Config', 'Form Buffer', IntToStr(Buffer));
            Buffer := 0;
          end;
        end;
      end
      else
      begin
        if FileExists(dir_dados + 'configweb.ja') then
          Param.Strings.LoadFromFile(dir_dados + 'configweb.ja');

        Param.Strings.Values['internet_conexao'] := '0';
        Param.Strings.Values['download_params'] := '0';
      end;
    end;
  end
  else
  begin
    if FileExists(dir_dados + 'configweb.ja') then
      Param.Strings.LoadFromFile(dir_dados + 'configweb.ja');

    Param.Strings.Values['internet_conexao'] := '-1';
    Param.Strings.Values['download_params'] := '0';
  end;
end;

procedure TfmIndex.carrega_monitores;
var
  i: Integer;
  MonitorsArray: TMonitorInfoArray;
begin
  MonitorsArray := lista_monitores();
  ctrlMonitores.ColCount := Ceil(fmIndex.Width / 300);

  if not DM.cdsMonitores.Active then
  begin
    DM.cdsMonitores.CreateDataSet;
  end;
  DM.cdsMonitores.Open;
  EsvaziaDataset(DM.cdsMonitores);

  for i := 0 to length(MonitorsArray)-1 do
  begin
    DM.cdsMonitores.Append;
    DM.cdsMonitores.FieldByName('ID').Value := i;
    DM.cdsMonitores.FieldByName('NUM').Value := i+1;
    DM.cdsMonitores.FieldByName('WIDTH').Value := MonitorsArray[i].Width;
    DM.cdsMonitores.FieldByName('HEIGHT').Value := MonitorsArray[i].Height;
    DM.cdsMonitores.FieldByName('TOP').Value := MonitorsArray[i].Top;
    DM.cdsMonitores.FieldByName('LEFT').Value := MonitorsArray[i].Left;
    DM.cdsMonitores.FieldByName('X').Value := 'x';
    DM.cdsMonitores.Post;
  end;
end;

procedure TfmIndex.Excluir1Click(Sender: TObject);
var
  id, mComponente: string;
begin
  mComponente := TPopupMenu(TMenuItem(Sender).GetParentMenu).PopupComponent.Name;
  id := Copy(mComponente, Pos('_', mComponente) + 1, Length(mComponente));

  DM.cdsCOLETANEAS_PERSO.Locate('ID', id, []);
  if not PerguntaSimNao('Deseja realmente remover a coletânea ''' + DM.cdsCOLETANEAS_PERSO.FieldByName('NOME').AsString + ''' do Menu?' + #13#10 + #13#10 + 'Nota: Isto não irá excluir os arquivos desta coletânea, somente o link que aponta para ela.', fmIndex.TITULO) then
    exit;

  DM.cdsCOLETANEAS_PERSO.Locate('ID', id, []);
  DM.cdsCOLETANEAS_PERSO.Delete;

  loadCol.Strings.Values['PERSO'] := '';
  tsPersonalizadasShow(Sender);

  importColetaneasPerso();
end;

procedure TfmIndex.Excluir3Click(Sender: TObject);
var
  id: string;
begin
  if (DM.cdsVideosOnPerso.Active = false) or
    (DM.cdsVideosOnPerso.RecordCount <= 0) then
  begin
    application.messagebox(PChar('Nenhum vídeo selecionado!'), TITULO, mb_ok + MB_ICONEXCLAMATION);
    Exit;
  end;

  if not PerguntaSimNao('Deseja realmente excluir este link?', TITULO) then
    Exit;

  id := DM.cdsVideosOnPerso.FieldByName('ID').AsString;

  DM.cdsVideosOnPerso.Locate('ID', id, []);
  DM.cdsVideosOnPerso.Delete;
  stVideosOnPerso_1.Caption := qtItens(DM.cdsVideosOnPerso,'vídeo encontrado','vídeos encontrados','Nenhum vídeo encontrado');

  btVidOnlPExcluir.Enabled := ((DM.cdsVideosOnPerso.Active = true) and (DM.cdsVideosOnPerso.RecordCount > 0));
  btVidOnlPCopiarLink.Enabled := ((DM.cdsVideosOnPerso.Active = true) and (DM.cdsVideosOnPerso.RecordCount > 0));
  btVidOnlPAbrirNaveg.Enabled := ((DM.cdsVideosOnPerso.Active = true) and (DM.cdsVideosOnPerso.RecordCount > 0));
  btVidOnlPExec.Enabled := ((DM.cdsVideosOnPerso.Active = true) and (DM.cdsVideosOnPerso.RecordCount > 0));
end;

procedure TfmIndex.ExcluirTodas1Click(Sender: TObject);
begin
  if not PerguntaSimNao('Deseja realmente excluir todas coletâneas personalizadas?' + #13#10 + #13#10 + 'Nota: Isto não irá excluir os arquivos destas coletâneas, somente os links que apontam para elas.', TITULO) then
    Exit;

  if FileExists(dir_dados + 'coletaneasUsuario.xml') then
    DeleteFile(dir_dados + 'coletaneasUsuario.xml');

  EsvaziaDataset(DM.cdsCOLETANEAS_PERSO);

  loadCol.Strings.Values['PERSO'] := '';
  tsPersonalizadasShow(Sender);

  importColetaneasPerso();
end;

function TfmIndex.GetComputerNameFunc: string;
begin
  { Port: GetComputerName (WinAPI) -> variavel de ambiente HOSTNAME }
  Result := GetEnvironmentVariable('HOSTNAME');
  if Result = '' then
    Result := GetEnvironmentVariable('COMPUTERNAME');
  if Result = '' then
    Result := 'desconhecido';
end;

function TfmIndex.GetIP: string;
begin
  TIdStack.IncUsage;
  try
    Result := GStack.LocalAddress;
  finally
    TIdStack.DecUsage;
  end;
end;

function TfmIndex.GetStrNumber2(const S: string): string;
var
  vText : PChar;
begin
  vText := PChar(S);
  Result := '';

  while (vText^ <> #0) do
  begin
    {$IFDEF UNICODE}
    if CharInSet(vText^, ['0'..'9',',',';','-']) then
    {$ELSE}
    if vText^ in ['0'..'9',',',';','-'] then
    {$ENDIF}
      Result := Result + vText^;

    Inc(vText);
  end;
end;

procedure TfmIndex.LiturgiaCalendarClick(Sender: TObject);
var
  dia_semana: integer;
  i: integer;
begin
  if Sender <> nil then
    RichEdit1Exit(Sender);

  if Sender = nil then
    dia_semana := dayofweek(now())
  else
    dia_semana := TComponent(Sender).Tag;
  loadCol.Strings.Values['LITURGIA:SEMANA'] := inttostr(dia_semana);
  for i := PRIMEIRO_DIA to ULTIMO_DIA do
  begin
    TSpeedButton(FindComponent('lcal_' + inttostr(i)) as TSpeedButton).Down := (TSpeedButton(FindComponent('lcal_' + inttostr(i)) as TSpeedButton).Tag = dia_semana);
    { o Qt nao desenha o estado pressionado: o dia atual fica em negrito }
    if TSpeedButton(FindComponent('lcal_' + inttostr(i)) as TSpeedButton).Tag = dia_semana then
      TSpeedButton(FindComponent('lcal_' + inttostr(i)) as TSpeedButton).Font.Style := [fsBold]
    else
      TSpeedButton(FindComponent('lcal_' + inttostr(i)) as TSpeedButton).Font.Style := [];
  end;

  //RTF do RichEdit (Windows) ou o texto puro que versoes anteriores do port
  //gravavam com a extensao .rtf
  try
    TRCarrega(RichEdit1, arqAnotacoesLiturgia(IntToStr(dia_semana)));
  except
    on E: Exception do
    begin
      gravaLog('LiturgiaCalendarClick: anotacoes - ' + E.Message);
      RichEdit1.Lines.Clear;
    end;
  end;
  RichEdit1.Font.Name := 'Tahoma';
  fcTxtI1.Text := RichEdit1.Font.Name;
  seTxtITamanho1.Text := IntToStr(RichEdit1.Font.Size);
  RichEditEnter(RichEdit1);

  carregaLiturgia(dia_semana);
end;

procedure TfmIndex.spServerClick(Sender: TObject);
begin
  if (trim(spServer.Caption) <> '') then
    ShellExecute(handle, nil, PChar(spServer.Caption), nil, nil, SW_MAXIMIZE);
end;

procedure TfmIndex.sTabSheet12Show(Sender: TObject);
begin
  loadCol.Strings.Values['PERSO'] := '';
  abrePagina(tsPersonalizadas);
  AjustaLarguraCamposDBGrid(DBGrid3);
end;

procedure TfmIndex.sTabSheet13Show(Sender: TObject);
begin
  MostraArquivoDesenvolvedor(mmConfigJA, ArquivoConfigJA);
end;

procedure TfmIndex.sTabSheet14Show(Sender: TObject);
begin
  MostraArquivoDesenvolvedor(mmLiturgia, dir_dados + 'liturgia.ja');
end;

procedure TfmIndex.sTabSheet15Show(Sender: TObject);
var
  i: integer;
  item: TListItem;
begin
  lvMonitores.Items.Clear;
  AtualizaListaMonitores;
  for i := 0 to Screen.MonitorCount - 1 do
  begin
    item := lvMonitores.Items.Add;
    item.Caption := 'Monitor ' + inttostr(i + 1);

    item := lvMonitores.Items.Add;
    item.Caption := 'Índice';
    item.SubItems.Add(inttostr(i));

    item := lvMonitores.Items.Add;
    item.Caption := 'Dimensões';
    item.SubItems.Add(inttostr(monitorInfo(i).Width) + ' x ' + inttostr(monitorInfo(i).Height));

    item := lvMonitores.Items.Add;
    item.Caption := 'Posição';
    item.SubItems.Add(inttostr(monitorInfo(i).Top) + ' (Vertical) x ' + inttostr(monitorInfo(i).Left) + ' (Horizontal)');

    item := lvMonitores.Items.Add;
    item.Caption := '';
  end;
end;

procedure TfmIndex.sTabSheet16Show(Sender: TObject);
begin
  mmParam.Text := GetCommandLine;
end;

procedure TfmIndex.sTabSheet18Show(Sender: TObject);
begin
  { Port: FireDAC GetTableNames(catalog, schema, pattern, list) -> SQLdb }
  DM.ADO.GetTableNames(slbTabelas.Items);
end;

function TfmIndex.verificaURLBase(const url: string; var flag: string; reverso: Boolean): string;
var
  dirCol: string;
  dirArqPart: string;
begin
  Result := url;
  dirCol := ExtractFilePath(Application.ExeName);
  if reverso = true then
  begin
    if flag = 'I' then
      Result := dirCol + Result;
  end
  else
  begin
    dirArqPart := AnsiMidStr(PChar(Result), 1, StrLen(PChar(dirCol)));

    if (dirCol = dirArqPart) then
    begin
      Result := AnsiMidStr(PChar(Result), StrLen(PChar(dirCol)) + 1, StrLen(PChar(Result)));
      if trim(Result) = '' then
      begin
        Result := dirCol;
        flag := 'E';
      end
      else
        flag := 'I';
    end
    else if (FileExists(dirCol + '\' + dirArqPart)) then
      flag := 'I'
    else
      flag := 'E';
  end;

  if (Copy(Result,1,1) = '\') then
    Result := copy(Result,2,Length(Result));
end;

function TfmIndex.verificaURL(url: string; input: TCustomEdit; reverso: Boolean): string;
var
  flag: string;
begin
  flag := input.Text;
  Result := verificaURLBase(url, flag, reverso);
  input.Text := flag;
end;

function TfmIndex.verificaURL(url: string; input: TCustomAbstractGroupedEdit; reverso: Boolean): string;
var
  flag: string;
begin
  flag := input.Text;
  Result := verificaURLBase(url, flag, reverso);
  input.Text := flag;
end;

procedure TfmIndex.lbSorteioItemCheckClick(Sender: TObject);
var
  item: string;
  linha: integer;
begin
  item := lbSorteio.Items[lbSorteio.ItemIndex];
  if lbSorteio.Checked[lbSorteio.ItemIndex] = true then
  begin
    vlSorteados.Strings.Values[item] := IntToStr(lbSorteio.ItemIndex);
    vlSorteio.FindRow(item, linha);
    if linha >= 0 then
      vlSorteio.DeleteRow(linha);
  end
  else
  begin
    vlSorteio.Strings.Values[item] := IntToStr(lbSorteio.ItemIndex);
    vlSorteados.FindRow(item, linha);
    if linha >= 0 then
      vlSorteados.DeleteRow(linha);
  end;

  if fMonitorSorteio <> nil then
  begin
    fMonitorSorteio.lbSorteio.Items := lbSorteio.Items;
    fMonitorSorteio.lbSorteio.ItemIndex := lbSorteio.ItemIndex;
  end;

  SorteioContador;
end;

{
  Diz se um pacote de slides toca música, sem extraí-lo.

  São duas condições, e as duas precisam valer: o pacote declarar uma faixa em
  [Geral] url_musica, e estar configurado para tocá-la em [Geral] audio. Um
  pacote com música desligada se comporta como se fosse só letra - nada toca,
  e a reprodução em sequência pararia nele -, então para efeito de menu ele
  não tem áudio.

  Num .slja essas chaves estão dentro do zip, e extrair o pacote inteiro só
  para lê-las sairia caro: um .slja com áudio passa de 4 MB, e a lista precisa
  consultar todos os itens da pasta ao ser montada. Lendo apenas a entrada
  slides.lja a consulta fica em menos de um milissegundo por arquivo, contra
  dezenas se fosse pela extração.
}
function TfmIndex.leGeralSlides(arq: string; out faixa: string): Boolean;
var
  ext, linha, toca: string;
  ZipFile: TUnZipper;
  bytes: TBytes;
  texto: TStringList;
  i: Integer;
  emGeral: Boolean;
begin
  Result := False;
  faixa := '';
  ext := LowerCase(ExtractFileExt(arq));

  if (ext = '.lja') then
  begin
    faixa := Trim(lerParam('Geral', 'url_musica', '',
      ExtractFileName(arq), ExtractFilePath(arq)));
    toca := Trim(lerParam('Geral', 'audio', '1',
      ExtractFileName(arq), ExtractFilePath(arq)));
    Result := (toca = '1');
    Exit;
  end;

  if (ext <> '.slja') then
    Exit;

  texto := TStringList.Create;
  try
    ZipFile := TUnZipper.Create;
    try
      try
        //Port FPC: TUnZipper nao le entrada direto na memoria; extrai so

        //a entrada dos slides para o temp e le os bytes do arquivo

        ZipFile.FileName := arq;

        ZipFile.OutputPath := dir_temp;

        ZipFile.UnZipFile('slides.lja');

        bytes := LerBytesArquivo(dir_temp + 'slides.lja');
      except
        Exit;
      end;
    finally
      ZipFile.Free;
    end;

    if (Length(bytes) = 0) then
      Exit;

    texto.Text := TEncoding.ANSI.GetString(bytes);

    //Ausente, o audio vale como ligado - é o mesmo padrão que o programa usa
    //ao abrir o arquivo
    toca := '1';

    emGeral := False;
    for i := 0 to texto.Count - 1 do
    begin
      linha := Trim(texto[i]);

      if (linha <> '') and (linha[1] = '[') then
      begin
        //Depois da seção [Geral] não há mais o que ler
        if emGeral then
          Break;
        emGeral := SameText(linha, '[Geral]');
        Continue;
      end;

      if not emGeral then
        Continue;

      if SameText(Copy(linha, 1, 11), 'url_musica=') then
        faixa := Trim(Copy(linha, 12, MaxInt))
      else if SameText(Copy(linha, 1, 6), 'audio=') then
        toca := Trim(Copy(linha, 7, MaxInt));
    end;

    Result := (toca = '1');
  finally
    texto.Free;
  end;
end;

{
  Diz se o nome do arquivo indica a versão playback e, em caso afirmativo,
  devolve nele o nome da música sem o sufixo.

  O sufixo é uma convenção digitada à mão, então o espaço em volta do traço é
  tolerado: "-PB", " -PB", "- PB" e " - PB" valem todos. O nome volta aparado
  para que o playback caia sempre na mesma chave do cantado.
}
function TfmIndex.ehNomePlayback(var nome: string): Boolean;
var
  s: string;
begin
  Result := False;

  s := TrimRight(nome);
  if (Length(s) < 3) or not SameText(Copy(s, Length(s) - 1, 2), 'PB') then
    Exit;

  s := TrimRight(Copy(s, 1, Length(s) - 2));
  if (s = '') or (s[Length(s)] <> '-') then
    Exit;

  //Sem nada antes do traço não há música a que este playback pertença
  s := Trim(Copy(s, 1, Length(s) - 1));
  if (s = '') then
    Exit;

  nome := s;
  Result := True;
end;

function TfmIndex.slidesTemAudio(arq: string): Boolean;
var
  faixa: string;
begin
  //Sem faixa declarada, ou com o áudio desligado, o pacote é só de letras
  Result := leGeralSlides(arq, faixa) and (faixa <> '');
end;

{
  Deixa a faixa de áudio de um pacote de slides pronta para tocar sozinha,
  sem abrir os slides, e devolve o caminho dela.

  No .lja a faixa é um arquivo ao lado; no .slja ela está dentro do pacote e
  precisa ser extraída para a pasta temporária, que o programa limpa ao fechar.
}
function TfmIndex.extraiAudioSlides(arq: string): string;
var
  faixa, dir_t: string;
  ZipFile: TUnZipper;
begin
  Result := '';

  if not leGeralSlides(arq, faixa) or (faixa = '') then
    Exit;

  if (LowerCase(ExtractFileExt(arq)) = '.lja') then
  begin
    faixa := ExtractFilePath(arq) + faixa;
    if FileExists(faixa) then
      Result := faixa;
    Exit;
  end;

  dir_t := dir_temp+'~audio_'+FormatDateTime('yyyymmddHHMMSSZZZ', now());

  ZipFile := TUnZipper.Create;
  try
    try
      ZipFile.FileName := arq;

      ZipFile.Examine;

      //So a faixa sai do pacote: os slides nao interessam aqui

      if (ZipFile.Files.IndexOf(faixa) < 0) then

        Exit;

      ZipFile.OutputPath := dir_t;

      ZipFile.UnZipFile(faixa);
    except
      Exit;
    end;
  finally
    ZipFile.Free;
  end;

  faixa := IncludeTrailingPathDelimiter(dir_t)+faixa;
  if FileExists(faixa) then
    Result := faixa;
end;

{
  Abre um item de coletânea personalizada pelo botão correspondente.

  As tags são as mesmas dos botões das coletâneas do programa:
  1 slides cantado, 2 slides playback, 3 slides sem áudio,
  4 somente áudio cantado, 5 somente áudio playback.
}
procedure TfmIndex.abreSlidesArquivo(arq, arqPB: string; aTag: Integer);
var
  alvo, pronto: string;
  audio: Boolean;
begin
  if (aTag = 2) or (aTag = 5)
    then alvo := arqPB
    else alvo := arq;

  if (alvo = '') then
  begin
    application.MessageBox(PChar('Esta música não possui playback!'), titulo, mb_ok + MB_ICONEXCLAMATION);
    Exit;
  end;

  if (aTag = 4) or (aTag = 5) then
  begin
    alvo := extraiAudioSlides(alvo);
    if (alvo = '') then
      application.MessageBox(PChar('Não foi possível abrir o áudio desta música!'), titulo, mb_ok + mb_iconerror)
    else
      abrirArquivo(alvo);
    Exit;
  end;

  pronto := preparaArquivoSlides(alvo, audio);
  if (pronto = '') then
  begin
    application.MessageBox(PChar(string('Arquivo "'+alvo+'" inválido!')), titulo, mb_ok + mb_iconerror);
    Exit;
  end;

  //O botão "sem áudio" mostra os mesmos slides, só que sem tocar a faixa
  if (aTag = 3) then
    audio := False;

  abreLetraMusica('EXT', pronto, -1, audio);
end;

{
  Deixa um .slja ou .lja pronto para ser exibido.

  Extraído de processaArquivo para poder ser reaproveitado ao encadear os
  arquivos de uma coletânea personalizada, sem repetir a regra do zip nem a
  leitura do parâmetro de áudio.

  Devolve vazio quando a extensão não é de slides.
}
function TfmIndex.preparaArquivoSlides(arq: string; out audio: Boolean): string;
var
  ext: string;
  ZipFile: TUnZipper;
  dir_t: string;
begin
  Result := '';
  audio := True;

  ext := LowerCase(ExtractFileExt(arq));

  if (ext = '.slja') then
  begin
    //O .slja é um zip: os slides estão em slides.lja dentro dele
    ZipFile := TUnZipper.Create;
    try
      dir_t := dir_temp+'~read_'+FormatDateTime('yyyymmddHHMMSSZZZ', now());
      try
        ZipFile.FileName := arq;
        ZipFile.OutputPath := dir_t;
        ZipFile.UnZipAllFiles;
      except
        //Pacote corrompido: para quem chamou vale como arquivo invalido
        Exit;
      end;
      arq := dir_t+PathDelim+'slides.lja';
    finally
      ZipFile.Free;
    end;

    //Um zip que abre mas nao traz os slides tambem nao serve. Sem esta
    //conferencia o caminho inexistente seguia adiante e quebrava mais na frente
    if not FileExists(arq) then
      Exit;
  end
  else if (ext <> '.lja') then
    Exit
  else if not FileExists(arq) then
    Exit;

  audio := (lerParam('Geral', 'audio', '1', ExtractFileName(arq), ExtractFilePath(arq)) = '1');
  Result := arq;
end;

{
  Reproduz em sequência os slides de uma coletânea personalizada.

  A coletânea personalizada é uma pasta, não um álbum do banco, então não há
  ID_ALBUM nem a consulta que o fmMusica usa para encadear. Aqui a fila é a
  própria lista de arquivos, guardada no fmMusica, que avança quando os slides
  de um arquivo terminam.

  Só entram .slja e .lja: a tela só oferece esta opção quando a pasta inteira
  é de slides, então qualquer outra coisa aqui seria engano.
}
procedure TfmIndex.abreSlidesPasta(dir: string);
var
  ordem, dados, arquivos: TStringList;
  sr: TSearchRec;
  ret, i: Integer;
  ext, nome, chave, primeiro: string;
  ehPB, audio: Boolean;
begin
  dir := IncludeTrailingPathDelimiter(dir);
  if not DirectoryExists(dir) then
    Exit;

  //Uma entrada por música, como na lista da tela: a chave ordena e o objeto
  //guarda o que foi achado para ela  --  [0] cantado  [1] playback
  ordem := TStringList.Create;
  arquivos := TStringList.Create;
  try
    ret := FindFirst(dir + '*.*', faAnyFile, sr);
    try
      while (ret = 0) do
      begin
        if (sr.Name <> '.') and (sr.Name <> '..') and (sr.Attr <> faDirectory) then
        begin
          ext := LowerCase(ExtractFileExt(sr.Name));

          if (ext = '.slja') or (ext = '.lja') then
          begin
            nome := Trim(ChangeFileExt(sr.Name, ''));
            ehPB := ehNomePlayback(nome);
            chave := LowerCase(nome);

            i := ordem.IndexOf(chave);
            if (i < 0) then
            begin
              dados := TStringList.Create;
              dados.Add('');
              dados.Add('');
              i := ordem.AddObject(chave, dados);
            end;

            dados := TStringList(ordem.Objects[i]);
            if ehPB
              then dados[1] := dir + sr.Name
              else dados[0] := dir + sr.Name;
          end;
        end;
        ret := FindNext(sr);
      end;
    finally
      FindClose(sr);
    end;

    //Mesma ordem que a lista da tela apresenta
    ordem.Sort;

    for i := 0 to ordem.Count - 1 do
    begin
      dados := TStringList(ordem.Objects[i]);
      //A cantada sempre se sobressai; o playback entra quando ela não existe
      if (dados[0] <> '')
        then arquivos.Add(dados[0])
        else arquivos.Add(dados[1]);
    end;

    if (arquivos.Count = 0) then
      Exit;

    primeiro := preparaArquivoSlides(arquivos[0], audio);
    if (primeiro = '') then
    begin
      application.MessageBox(PChar(string('Arquivo "'+arquivos[0]+'" inválido!')), titulo, mb_ok + mb_iconerror);
      Exit;
    end;

    abreLetraMusica('EXT', primeiro, -1, audio);

    //Depois de aberto: o fmMusica passa a ser dono da fila
    if (fMusica <> nil) then
      fMusica.defineFila(arquivos, 0);
  finally
    for i := 0 to ordem.Count - 1 do
      ordem.Objects[i].Free;
    ordem.Free;
    arquivos.Free;
  end;
end;

procedure TfmIndex.processaArquivo(arq: string; sairSeInvalido: Boolean);
var
  audio: Boolean;
  pronto: string;
begin
  //Liturgia em arquivo nao e pacote de slides. Fica aqui porque este e o
  //ponto por onde passam OS DOIS caminhos de abertura de fora -- o
  //fmIniciando (programa fechado) e o abrirArquivo (programa aberto).
  if SameText(ExtractFileExt(arq), '.llja') then
  begin
    abreLljaExterno(arq);
    Exit;
  end;

  pronto := preparaArquivoSlides(arq, audio);

  if (pronto <> '') then
    abreLetraMusica('EXT',pronto,-1,audio)
  else
  begin
    Application.MessageBox(PChar(string('Arquivo "'+arq+'" inválido!')),TITULO,mb_ok+mb_iconerror);

    //Só encerra quando o programa foi acionado de fora para abrir este
    //arquivo; aberto de dentro, um arquivo ruim não pode derrubar a sessão
    if sairSeInvalido then
      DM.tmrSair.Enabled := True;
  end;
end;

{ Grava as anotacoes do dia aberto. So quando mudaram: o Delphi regravava a
  cada saida de foco, e no port isso criava um arquivo vazio para cada dia
  (e um AnotacoesLiturgia_.rtf quando nenhum dia estava aberto). }
procedure TfmIndex.RichEdit1Exit(Sender: TObject);
var
  dia, msg: string;
begin
  dia := Trim(loadCol.Strings.Values['LITURGIA:SEMANA']);
  if (dia = '') or not TRModificado(RichEdit1) then
    Exit;
  try
    TRSalva(RichEdit1, arqAnotacoesLiturgia(dia));
  except
    on E: Exception do
    begin
      gravaLog('RichEdit1Exit: ' + E.ClassName + ' - ' + E.Message);
      msg := 'Não foi possível gravar as anotações: ';
      msg := msg + E.Message;
      Application.MessageBox(PChar(msg), TITULO, MB_OK + MB_ICONERROR);
    end;
  end;
end;

procedure TfmIndex.mmBDKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if (Key = VK_F9) or (Key = VK_F5)
    then btExecSQLClick(Sender);
  edtKeyUp(Sender,Key,Shift);
end;

procedure TfmIndex.mmPainelDKeyPress(Sender: TObject; var Key: Char);
begin
  if (Key = #13) then
  begin
    btExibeTxtPainelDClick(Sender);
    mmPainelD.SelectAll;
    Key := #0;
  end
  else if (Key = #10) and (GetKeyState(VK_CONTROL) < 0) then
  begin
    Key := #13;
  end;
end;

procedure TfmIndex.mmPopMonitorClick(Sender: TObject);
var
  ntag: integer;
  item_config: string;
begin
  ntag := TMenuItem(Sender).Tag;

//  if (botao_trmenu.ImageList.Name = 'ico_40x40')
//    then botao_trmenu.ImageIndex := 10
//    else botao_trmenu.ImageIndex := 53;
  botao_trmenu.Tag := ntag;

  item_config := monitor_tp_config(botao_trmenu);
  gravaParam(item_config, 'Monitor', IntToStr(ntag+1));

  monitor_bt_label(botao_trmenu);

//  botao_trmenu.OnClick(botao_trmenu);
end;

procedure TfmIndex.mnAbreFavoritoClick(Sender: TObject);
begin
  ogFavoritos.ItemIndex := TMenuItem(Sender).Tag;
end;

procedure TfmIndex.mnFechaAbaClick(Sender: TObject);
begin
  { mesmo caminho do "x" da aba: escolhe a proxima antes de esconder }
  if PageControl1.ActivePage <> nil then
    FechaAbaConteudo(PageControl1.ActivePage);
end;

procedure TfmIndex.mnFechaTodasAbasClick(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to PageControl1.PageCount - 1 do
  begin
    if (PageControl1.Pages[i].TabVisible = true) then
    begin
      PageControl1.Pages[i].TabVisible := False;
      bsPopupMenuRibon.Items.Delete(0);
    end;
  end;
  confereAbasAbertas();
  PaginaMenuAtiva(bsColetaneas);
end;

procedure TfmIndex.mnSelecionaAbaClick(Sender: TObject);
var
  i: Integer;
begin
  for i := 0 to PageControl1.PageCount - 1 do
  begin
    if (PageControl1.Pages[i].TabVisible = True) and (PageControl1.Pages[i].Tag = TMenuItem(Sender).Tag) then
    begin
      PageControl1.ActivePageIndex := i;
      Break;
    end;
  end;
end;

procedure TfmIndex.Modificar1Click(Sender: TObject);
var
  id, mComponente: string;
begin
  mComponente := TPopupMenu(TMenuItem(Sender).GetParentMenu).PopupComponent.Name;
  id := Copy(mComponente, Pos('_', mComponente) + 1, Length(mComponente));

  pnlAltColPerso.Visible := False;
  btAltColPersoClick(Sender);
  cbColetaneasPerso.KeyValue := id;
  cbColetaneasPersoChange(Sender);
  cbColetaneasPerso.Enabled := False;
  txtAbrirColet2Enter(Sender);
end;

procedure TfmIndex.sbMusicaAreaExtendidaChange(Sender: TObject);
begin
  gravaParam('Musicas', 'Monitor', sbMusicaAreaExtendida.Items[sbMusicaAreaExtendida.ItemIndex]);
end;

procedure TfmIndex.sbMusicaOperadorAreaExtendidaChange(Sender: TObject);
begin
  gravaParam('Musicas', 'MonitorOperador', sbMusicaOperadorAreaExtendida.Items[sbMusicaOperadorAreaExtendida.ItemIndex]);
end;

procedure TfmIndex.sbMusicaRetornoAreaExtendidaChange(Sender: TObject);
begin
  gravaParam('Musicas', 'MonitorRetorno', sbMusicaRetornoAreaExtendida.Items[sbMusicaRetornoAreaExtendida.ItemIndex]);
end;

procedure TfmIndex.sbPlayerAreaExtendidaChange(Sender: TObject);
begin
  gravaParam('Player', 'Monitor', sbPlayerAreaExtendida.Items[sbPlayerAreaExtendida.ItemIndex]);
end;

procedure TfmIndex.expandirArea(Sender: TObject);
var
  abre: Boolean;
  mon: Integer;
  item_config: string;
  botao: string;
begin
  if Sender = nil then
    abre := False
  else
  begin
    if (TSpeedButton(Sender).ImageIndex <> 11) and
       (TSpeedButton(Sender).ImageIndex <> 54) then
      abre := True
    else
      abre := False;
  end;

  botao := TSpeedButton(Sender).Name;


  if abre = True then
  begin
    item_config := monitor_tp_config(TSpeedButton(Sender));
    mon := strtoint(lerParam(item_config, 'Monitor', '2'));
    if not MonitorExiste(mon) then
    begin
      if not PerguntaSimNao('Não foi possível localizar o monitor ' + IntToStr(mon) + '. Deseja abrir no monitor principal?', TITULO) then
        Exit;
    end;
    mon := IndiceMonitor(mon);

    if (botao = 'btExp_MenuMusicas') then
    begin
      if fMonitorMenuMusicas <> nil then
        fMonitorMenuMusicas.Close;
      fIniciando.AppCreateForm(TfMonitorMenuMusicas, fMonitorMenuMusicas);
      fMonitorMenuMusicas.AlphaBlend := True;
      fMonitorMenuMusicas.AlphaBlendValue := 0;

      if ckMonitorJanela.Checked then
        fMonitorMenuMusicas.BorderStyle := bsNone
      else
        fMonitorMenuMusicas.BorderStyle := bsSizeable;

      fMonitorMenuMusicas.show;
      fMonitorMenuMusicas.Left := monitorInfo(mon).Left;
      fMonitorMenuMusicas.Top := monitorInfo(mon).Top;
      fMonitorMenuMusicas.Width := monitorInfo(mon).Width;
      fMonitorMenuMusicas.Height := monitorInfo(mon).Height;

      copiaDadosTelaExtendida();

      fadeJanela(fMonitorMenuMusicas, 255);
    end
    else
    if (botao = 'btExp_Biblia') then
    begin
      loadCol.Strings.Values['BIBLIA_IMG_E'] := '|';

      if fMonitorBiblia <> nil then
        fMonitorBiblia.Close;
      fIniciando.AppCreateForm(TfMonitorBiblia, fMonitorBiblia);
      fMonitorBiblia.AlphaBlend := True;
      fMonitorBiblia.AlphaBlendValue := 0;

      if ckMonitorJanela.Checked then
        fMonitorBiblia.BorderStyle := bsNone
      else
        fMonitorBiblia.BorderStyle := bsSizeable;

      fMonitorBiblia.show;
      fMonitorBiblia.Left := monitorInfo(mon).Left;
      fMonitorBiblia.Top := monitorInfo(mon).Top;
      fMonitorBiblia.Width := monitorInfo(mon).Width;
      fMonitorBiblia.Height := monitorInfo(mon).Height;

      copiaDadosTelaExtendida();

      fadeJanela(fMonitorBiblia, 255);
    end
    else
    if (botao = 'btExp_BibliaBusca') then
    begin
      loadCol.Strings.Values['BIBLIA_BUSCA_IMG_E'] := '|';

      if fMonitorBibliaBusca <> nil then
        fMonitorBibliaBusca.Close;
      fIniciando.AppCreateForm(TfMonitorBibliaBusca, fMonitorBibliaBusca);
      fMonitorBibliaBusca.AlphaBlend := True;
      fMonitorBibliaBusca.AlphaBlendValue := 0;

      if ckMonitorJanela.Checked then
        fMonitorBibliaBusca.BorderStyle := bsNone
      else
        fMonitorBibliaBusca.BorderStyle := bsSizeable;

      fMonitorBibliaBusca.show;
      fMonitorBibliaBusca.Left := monitorInfo(mon).Left;
      fMonitorBibliaBusca.Top := monitorInfo(mon).Top;
      fMonitorBibliaBusca.Width := monitorInfo(mon).Width;
      fMonitorBibliaBusca.Height := monitorInfo(mon).Height;

      copiaDadosTelaExtendida();

      fadeJanela(fMonitorBibliaBusca, 255);
    end
    else
    if (botao = 'btExp_EscolaSabatina') then
    begin
      loadCol.Strings.Values['ES_IMG_E'] := '|';

      if fMonitorCronometroCulto <> nil then
        fMonitorCronometroCulto.Close;
      fIniciando.AppCreateForm(TfMonitorCronometroCulto, fMonitorCronometroCulto);
      fMonitorCronometroCulto.AlphaBlend := True;
      fMonitorCronometroCulto.AlphaBlendValue := 0;

      if ckMonitorJanela.Checked then
        fMonitorCronometroCulto.BorderStyle := bsNone
      else
        fMonitorCronometroCulto.BorderStyle := bsSizeable;

      fMonitorCronometroCulto.show;
      fMonitorCronometroCulto.Left := monitorInfo(mon).Left;
      fMonitorCronometroCulto.Top := monitorInfo(mon).Top;
      fMonitorCronometroCulto.Width := monitorInfo(mon).Width;
      fMonitorCronometroCulto.Height := monitorInfo(mon).Height;

      copiaDadosTelaExtendida();

      fadeJanela(fMonitorCronometroCulto, 255);
    end
    else
    if (botao = 'btExp_Sorteio') then
    begin
      loadCol.Strings.Values['SORTEIO_IMG_E'] := '|';

      if fMonitorSorteio <> nil then
        fMonitorSorteio.Close;
      fIniciando.AppCreateForm(TfMonitorSorteio, fMonitorSorteio);
      fMonitorSorteio.AlphaBlend := True;
      fMonitorSorteio.AlphaBlendValue := 0;

      if ckMonitorJanela.Checked then
        fMonitorSorteio.BorderStyle := bsNone
      else
        fMonitorSorteio.BorderStyle := bsSizeable;

      fMonitorSorteio.show;
      fMonitorSorteio.Left := monitorInfo(mon).Left;
      fMonitorSorteio.Top := monitorInfo(mon).Top;
      fMonitorSorteio.Width := monitorInfo(mon).Width;
      fMonitorSorteio.Height := monitorInfo(mon).Height;

      copiaDadosTelaExtendida();

      fadeJanela(fMonitorSorteio, 255);
    end
    else
    if (botao = 'btExp_Cronometro') then
    begin
      loadCol.Strings.Values['CRONO_IMG_E'] := '|';

      if fMonitorCronometro <> nil then
        fMonitorCronometro.Close;
      fIniciando.AppCreateForm(TfMonitorCronometro, fMonitorCronometro);
      fMonitorCronometro.AlphaBlend := True;
      fMonitorCronometro.AlphaBlendValue := 0;

      if ckMonitorJanela.Checked then
        fMonitorCronometro.BorderStyle := bsNone
      else
        fMonitorCronometro.BorderStyle := bsSizeable;

      fMonitorCronometro.show;
      fMonitorCronometro.Left := monitorInfo(mon).Left;
      fMonitorCronometro.Top := monitorInfo(mon).Top;
      fMonitorCronometro.Width := monitorInfo(mon).Width;
      fMonitorCronometro.Height := monitorInfo(mon).Height;

      copiaDadosTelaExtendida();

      fadeJanela(fMonitorCronometro, 255);
    end
    else
    if (botao = 'btExp_PainelD') then
    begin
      loadCol.Strings.Values['PAINELD_IMG_E'] := '|';

      if fMonitorPainelDinamico <> nil then
        fMonitorPainelDinamico.Close;
      fIniciando.AppCreateForm(TfMonitorPainelDinamico, fMonitorPainelDinamico);
      fMonitorPainelDinamico.AlphaBlend := True;
      fMonitorPainelDinamico.AlphaBlendValue := 0;

      if ckMonitorJanela.Checked then
        fMonitorPainelDinamico.BorderStyle := bsNone
      else
        fMonitorPainelDinamico.BorderStyle := bsSizeable;

      fMonitorPainelDinamico.show;
      fMonitorPainelDinamico.Left := monitorInfo(mon).Left;
      fMonitorPainelDinamico.Top := monitorInfo(mon).Top;
      fMonitorPainelDinamico.Width := monitorInfo(mon).Width;
      fMonitorPainelDinamico.Height := monitorInfo(mon).Height;

      copiaDadosTelaExtendida();

      fadeJanela(fMonitorPainelDinamico, 255);
    end
    else
    if (botao = 'btExp_TextoInterativo') then
    begin
      if fMonitorTextoInterativo <> nil then
        fMonitorTextoInterativo.Close;
      fIniciando.AppCreateForm(TfMonitorTextoInterativo, fMonitorTextoInterativo);
      fMonitorTextoInterativo.AlphaBlend := True;
      fMonitorTextoInterativo.AlphaBlendValue := 0;

      if ckMonitorJanela.Checked then
        fMonitorTextoInterativo.BorderStyle := bsNone
      else
        fMonitorTextoInterativo.BorderStyle := bsSizeable;

      fMonitorTextoInterativo.show;
      fMonitorTextoInterativo.Left := monitorInfo(mon).Left;
      fMonitorTextoInterativo.Top := monitorInfo(mon).Top;
      fMonitorTextoInterativo.Width := monitorInfo(mon).Width;
      fMonitorTextoInterativo.Height := monitorInfo(mon).Height;

      copiaDadosTelaExtendida();

      fadeJanela(fMonitorTextoInterativo, 255);
    end
    else if (botao = 'btExp_Relogio') then
    begin
      loadCol.Strings.Values['RELOGIO_IMG_E'] := '|';

      if fMonitorRelogio <> nil then
        fMonitorRelogio.Close;
      fIniciando.AppCreateForm(TfMonitorRelogio, fMonitorRelogio);
      fMonitorRelogio.AlphaBlend := True;
      fMonitorRelogio.AlphaBlendValue := 0;

      if ckMonitorJanela.Checked then
        fMonitorRelogio.BorderStyle := bsNone
      else
        fMonitorRelogio.BorderStyle := bsSizeable;

      fMonitorRelogio.show;
      fMonitorRelogio.Left := monitorInfo(mon).Left;
      fMonitorRelogio.Top := monitorInfo(mon).Top;
      fMonitorRelogio.Width := monitorInfo(mon).Width;
      fMonitorRelogio.Height := monitorInfo(mon).Height;

      copiaDadosTelaExtendida();

      fadeJanela(fMonitorRelogio, 255);
    end;

  end
  else if Sender <> nil then
  begin
    if (botao = 'btExp_MenuMusicas') then
    begin
      if fMonitorMenuMusicas <> nil then
        fMonitorMenuMusicas.Close;
    end
    else
    if (botao = 'btExp_Biblia') then
    begin
      if fMonitorBiblia <> nil then
        fMonitorBiblia.Close;
    end
    else
    if (botao = 'btExp_BibliaBusca') then
    begin
      if fMonitorBibliaBusca <> nil then
        fMonitorBibliaBusca.Close;
    end
    else
    if (botao = 'btExp_EscolaSabatina') then
    begin
      if fMonitorCronometroCulto <> nil then
        fMonitorCronometroCulto.Close;
    end
    else
    if (botao = 'btExp_Sorteio') then
    begin
      if fMonitorSorteio <> nil then
        fMonitorSorteio.Close;
    end
    else
    if (botao = 'btExp_Cronometro') then
    begin
      if fMonitorCronometro <> nil then
        fMonitorCronometro.Close;
    end
    else if (botao = 'btExp_PainelD') then
    begin
      if fMonitorPainelDinamico <> nil then
        fMonitorPainelDinamico.Close;
    end
    else if (botao = 'btExp_TextoInterativo') then
    begin
      if fMonitorTextoInterativo <> nil then
        fMonitorTextoInterativo.Close;
    end
    else if (botao = 'btExp_Relogio') then
    begin
      if fMonitorRelogio <> nil then
        fMonitorRelogio.Close;
    end;

    { Port: TSpeedButton.ImageList (VCL) -> Images (LCL); Images pode ser nil }
    if (TSpeedButton(Sender).Images <> nil)
      and (TSpeedButton(Sender).Images.Name = 'ico_40x40')
      then TSpeedButton(Sender).ImageIndex := 10
      else TSpeedButton(Sender).ImageIndex := 53;

  end;


end;

procedure TfmIndex.ExportarMusica(id: integer;audio:boolean;nome:string;ppar:string);
var
  arquivo : TMemIniFile;
  slide: string;
  tempo: string;
  url: string;
  ZipFile: TZipper;
  arq: string;
  arq_e: string;
  arq_o: string;
  imgList: TStringList;
begin
  url := saveDialog('arquivo', 'Apresentação LouvorJA (*.slja)|*.slja','','','',trim(nome)+'.slja');
  if url <> '' then
  begin

    ZipFile := TZipper.Create;
    imgList := TStringList.Create;

    try
      imgList.Clear;

      try
        ZipFile.FileName := url;

        arq := dir_temp+'~save_'+ExtractFileName(url)+'_'+FormatDateTime('yyyymmddHHMMSSZZZ', now())+'.temp';
        arquivo := Tmeminifile.Create(arq);
        arquivo.Clear;

        try

          DM.qrSLIDE_MUSICA.Close;
          DM.qrSLIDE_MUSICA.ParamByName('MUSICA_ID').Value := id;
          DM.qrSLIDE_MUSICA.Open;

          arquivo.writeString('Geral', 'slides', IntToStr(DM.qrSLIDE_MUSICA.RecordCount));
          if (audio = true)
            then arquivo.writeString('Geral', 'audio', '1')
            else arquivo.writeString('Geral', 'audio', '0');
          if (ppar = 'PB') then
          begin
            if Trim(DM.qrSLIDE_MUSICA.FieldByName('URL_MUSICA_PB').AsString) <> '' then
            begin
              //Transicao mp3 -> opus: empacota o arquivo que existe no disco
              arq_o := audioComAlternativaMp3(dir_config+'musicas\'+DM.qrSLIDE_MUSICA.FieldByName('URL_MUSICA_PB').AsString);
              arq_e := StringReplace(arq_o,'/', '\', [rfIgnoreCase, rfReplaceAll]);
              arq_e := 'audio\'+ExtractFileName(arq_e);
              ZipFile.Entries.AddFileEntry(arq_o,arq_e);
              arquivo.writeString('Geral', 'url_musica', arq_e);
            end
            else
            begin
              Application.MessageBox('Esta música não possui playback!',TITULO,mb_ok+MB_ICONEXCLAMATION);
              Exit;
            end;
          end
          else
          begin
            if Trim(DM.qrSLIDE_MUSICA.FieldByName('URL_MUSICA').AsString) <> '' then
            begin
              //Transicao mp3 -> opus: empacota o arquivo que existe no disco
              arq_o := audioComAlternativaMp3(dir_config+'musicas\'+DM.qrSLIDE_MUSICA.FieldByName('URL_MUSICA').AsString);
              arq_e := StringReplace(arq_o,'/', '\', [rfIgnoreCase, rfReplaceAll]);
              arq_e := 'audio\'+ExtractFileName(arq_e);
              ZipFile.Entries.AddFileEntry(arq_o,arq_e);
              arquivo.writeString('Geral', 'url_musica', arq_e);
            end;
          end;

          while not DM.qrSLIDE_MUSICA.eof do
          begin
            slide := 'Slide:'+inttostr(DM.qrSLIDE_MUSICA.RecNo);
            arquivo.writeString(slide, 'tipo', DM.qrSLIDE_MUSICA.FieldByName('TIPO').AsString);
            if Trim(DM.qrSLIDE_MUSICA.FieldByName('LETRA').AsString) <> ''
              then arquivo.writeString(slide, 'letra', StringReplace(StringReplace(DM.qrSLIDE_MUSICA.FieldByName('LETRA').AsString,#13#10,'|',[rfReplaceAll]),#10,'|',[rfReplaceAll]));

            if DM.qrSLIDE_MUSICA.FieldByName('FUNDO_LETRA').AsInteger = 1
              then arquivo.writeString(slide, 'fundo_letra', '1')
              else arquivo.writeString(slide, 'fundo_letra', '0');

            if (Trim(DM.qrSLIDE_MUSICA.FieldByName('TAMANHO_LETRA').AsString) <> '0') and (Trim(DM.qrSLIDE_MUSICA.FieldByName('TAMANHO_LETRA').AsString) <> '')
              then arquivo.writeString(slide, 'tamanho_letra', DM.qrSLIDE_MUSICA.FieldByName('TAMANHO_LETRA').AsString);

            if (Trim(DM.qrSLIDE_MUSICA.FieldByName('COR_LETRA').AsString) <> '0') and (Trim(DM.qrSLIDE_MUSICA.FieldByName('COR_LETRA').AsString) <> '')
              then arquivo.writeString(slide, 'cor_letra', ColorToHtml(StringToColor(DM.qrSLIDE_MUSICA.FieldByName('COR_LETRA').AsString)));

            if Trim(DM.qrSLIDE_MUSICA.FieldByName('LETRA_AUX').AsString) <> ''
              then arquivo.writeString(slide, 'letra_aux', StringReplace(StringReplace(DM.qrSLIDE_MUSICA.FieldByName('LETRA_AUX').AsString,#13#10,'|',[rfReplaceAll]),#10,'|',[rfReplaceAll]));

            if (Trim(DM.qrSLIDE_MUSICA.FieldByName('TAMANHO_LETRA_AUX').AsString) <> '0') and (Trim(DM.qrSLIDE_MUSICA.FieldByName('TAMANHO_LETRA').AsString) <> '')
              then arquivo.writeString(slide, 'tamanho_letra_aux', DM.qrSLIDE_MUSICA.FieldByName('TAMANHO_LETRA_AUX').AsString);

            if (Trim(DM.qrSLIDE_MUSICA.FieldByName('COR_LETRA_AUX').AsString) <> '0') and (Trim(DM.qrSLIDE_MUSICA.FieldByName('COR_LETRA_AUX').AsString) <> '')
              then arquivo.writeString(slide, 'cor_letra_aux', ColorToHtml(StringToColor(DM.qrSLIDE_MUSICA.FieldByName('COR_LETRA_AUX').AsString)));

            if Trim(DM.qrSLIDE_MUSICA.FieldByName('IMAGEM').AsString) <> '' then
            begin
              arq_e := dir_config+'imagens\'+DM.qrSLIDE_MUSICA.FieldByName('IMAGEM').AsString;
              arq_e := StringReplace(arq_e,'/', '\', [rfIgnoreCase, rfReplaceAll]);
              arq_e := 'imagens\'+ExtractFileName(arq_e);
              if imgList.IndexOf(arq_e) < 0 then
              begin
                imgList.Add(arq_e);
                ZipFile.Entries.AddFileEntry(dir_config+'imagens\'+DM.qrSLIDE_MUSICA.FieldByName('IMAGEM').AsString,arq_e);
              end;
              arquivo.writeString(slide, 'imagem', arq_e);
            end;

            if (ppar = 'PB')
              then tempo := DM.qrSLIDE_MUSICA.FieldByName('TEMPO_PB').AsString
              else tempo := DM.qrSLIDE_MUSICA.FieldByName('TEMPO').AsString;
    //        tempo := SegundosToTime(Trunc(BASS_ChannelBytes2Seconds(bass_channel,pos)))
            arquivo.writeString(slide, 'tempo', tempo);

            DM.qrSLIDE_MUSICA.Next;
          end;
          DM.qrSLIDE_MUSICA.Close;
          arquivo.UpdateFile;
        finally
          arquivo.Free;
        end;

        ZipFile.Entries.AddFileEntry(arq,'slides.lja');
        DeleteFile(arq);
      finally
        { Port FPC: TZipper finaliza o pacote em ZipAllFiles }
        ZipFile.ZipAllFiles;
        ZipFile.Free;
      end;

    finally
      imgList.Free;
    end;

    Application.MessageBox('Slides exportados com sucesso!', TITULO, mb_ok + mb_iconinformation);

  end;
end;

procedure TfmIndex.ExportarMusicaClick(Sender: TObject);
var
  nome:string;
  id,ntag: Integer;
  musica:string;
  par: string;
begin
  nome := TComponent(Sender).Name;
  ntag := TComponent(Sender).Tag;
  id := 0;
  par := '';

  if (nome = 'miOpcExportar1') or (nome = 'miOpcExportar2') or (nome = 'miOpcExportar3')
    then nome := botao_trmenu.Name;

  if (nome = 'btExportarHino') then
  begin
    id := DBGrid1.DataSource.DataSet.FieldByName('ID').AsInteger;
    musica := DBGrid1.DataSource.DataSet.FieldByName('NOME').AsString;
  end
  else if (nome = 'btExportarHinoN') then
  begin
    id := DBGrid1N.DataSource.DataSet.FieldByName('ID').AsInteger;
    musica := DBGrid1N.DataSource.DataSet.FieldByName('NOME').AsString;
  end
  else if (nome = 'btExportarMusica') then
  begin
    if DBGrid2.DataSource.DataSet.FieldByName('TIPO_WEB').AsString = 'S' then
    begin
      application.MessageBox('Não é possível exportar slides de músicas da web!', TITULO, mb_ok + MB_ICONEXCLAMATION);
      exit;
    end;
    id := DBGrid2.DataSource.DataSet.FieldByName('ID').AsInteger;
    musica := DBGrid2.DataSource.DataSet.FieldByName('NOME').AsString;
  end;

  if ntag = 2 then
  begin
    musica := musica + ' - PB';
    par := 'PB';
  end;

  ExportarMusica(id,(ntag <= 2),musica,par);
end;

procedure TfmIndex.confereAbasAbertas;
var
  i, t: Integer;
begin
  mnFechaAba.Enabled := False;
  mnFechaTodasAbas.Enabled := False;

  t := 0;
  for i := 0 to PageControl1.PageCount - 1 do
  begin
    if PageControl1.Pages[i].TabVisible = true then
    begin
      mnFechaAba.Enabled := True;
      mnFechaTodasAbas.Enabled := True;
      PageControl1.Pages[i].Tag := t;
      //Aba visivel sem ter passado pelo abrePagina deixa o menu com menos
      //itens que as abas; sem esta checagem era "List index out of bounds"
      //(correcao do Delphi, PR #47).
      if (t < bsPopupMenuRibon.Items.Count) then
        bsPopupMenuRibon.Items[t].Tag := t;
      t := t + 1;
    end;
  end;

  AjustaAlturaAbas; { fechou aba: a faixa pode voltar a uma fileira }

  if mnFechaAba.Enabled = False then
  begin
    DefineTituloBarra(TITULO);
    PageControl1.Visible := false;
    if FAbaConteudo <> nil then FAbaConteudo.Visible := False;
    botoesFavoritos('-');
    PaginaMenuAtiva(nil);
    bsPopupMenuFavoritos.Items[0].Checked := True;
    bsPopupMenuFavoritos.Items[0].Checked := False;
  end;
end;

procedure TfmIndex.copiaArquivoParaSlides(url: string; cds: TBufDataset; fechaerro: boolean; ListBox: TListBox; editor: Boolean);
var
  i,slides: integer;
  slide,letra,letra_aux,tempo: string;
  uCor,uLetra: string;
  urlIni: string;

  { O Delphi grava o slides.lja em cp1252; o TIniFile do FPC le os bytes
    como estao e os acentos chegavam quebrados. Arquivo que nao e UTF-8
    valido e lido de uma copia convertida no dir_temp. }
  function LjaEmUtf8(const arq: string): string;
  var
    ms: TMemoryStream;
    s: string;
  begin
    Result := arq;
    if not FileExists(arq) then Exit;
    ms := TMemoryStream.Create;
    try
      ms.LoadFromFile(arq);
      SetLength(s, ms.Size);
      if ms.Size > 0 then
        System.Move(ms.Memory^, s[1], ms.Size);
      if FindInvalidUTF8Codepoint(PChar(s), Length(s)) < 0 then Exit;
      s := CP1252ToUTF8(s);
      ms.Clear;
      if s <> '' then
        ms.WriteBuffer(s[1], Length(s));
      Result := dir_temp + '~lja_' + FormatDateTime('yyyymmddHHMMSSZZZ', now()) + '.lja';
      ms.SaveToFile(Result);
    finally
      ms.Free;
    end;
  end;

  { caminhos gravados no Windows (audio\x.mp3, imagens\x.jpg); se o zip
    trouxe o nome com '\' literal, o arquivo extraido tem esse nome }
  function CaminhoDoLja(const s: string): string;
  begin
    Result := s;
    {$IFNDEF MSWINDOWS}
    if (Result <> '') and not FileExists(ExtractFilePath(url) + Result) then
      Result := StringReplace(Result, '\', PathDelim, [rfReplaceAll]);
    {$ENDIF}
  end;

begin

  uCor := '';
  uLetra := '';
  urlIni := LjaEmUtf8(url);
  try

  try
    slides := StrToInt('0'+fmIndex.lerParam('Geral', 'slides', '0',ExtractFileName(urlIni), ExtractFilePath(urlIni)));
    if (slides <= 0) then
    begin
      Application.MessageBox('Ocorreu um erro ao executar este arquivo!', fmIndex.titulo, mb_ok + mb_iconerror);
      if fechaerro then
      begin
        DM.tmrSair.Enabled := true;
        close;
      end;
      Exit;
    end;
  except
    Application.MessageBox('Ocorreu um erro ao executar este arquivo!', fmIndex.titulo, mb_ok + mb_iconerror);
    if fechaerro then
    begin
      DM.tmrSair.Enabled := true;
      close;
    end;
    Exit;
  end;

  for i := 1 to slides do
  begin
    slide := 'Slide:'+inttostr(i);
    letra := fmIndex.lerParam(slide, 'letra', '',ExtractFileName(urlIni), ExtractFilePath(urlIni));
    letra := StringReplace(letra,'|', #13#10, [rfIgnoreCase, rfReplaceAll]);
    letra_aux := fmIndex.lerParam(slide, 'letra_aux', '',ExtractFileName(urlIni), ExtractFilePath(urlIni));
    letra_aux := StringReplace(letra_aux,'|', #13#10, [rfIgnoreCase, rfReplaceAll]);
    tempo := fmIndex.lerParam(slide, 'tempo', '0',ExtractFileName(urlIni), ExtractFilePath(urlIni));

    if ListBox <> nil then
      ListBox.Items.Add(tempo);
    cds.Append;
    cds.FieldByName('LOCAL').Value := 'EXT';
    cds.FieldByName('TIPO').Value := fmIndex.lerParam(slide, 'tipo', 'LETRA',ExtractFileName(urlIni), ExtractFilePath(urlIni));
    cds.FieldByName('MUSICA_ID').Value := '-1';
    cds.FieldByName('LETRA_ID').Value := '-1';
    if not (FileExists(ExtractFilePath(url)+CaminhoDoLja(fmIndex.lerParam('Geral', 'url_musica', '',ExtractFileName(urlIni), ExtractFilePath(urlIni))))) then
      cds.FieldByName('URL_MUSICA').Value := CaminhoDoLja(fmIndex.lerParam('Geral', 'url_musica', '',ExtractFileName(urlIni), ExtractFilePath(urlIni)))
    else
      cds.FieldByName('URL_MUSICA').Value := ExtractFilePath(url)+CaminhoDoLja(fmIndex.lerParam('Geral', 'url_musica', '',ExtractFileName(urlIni), ExtractFilePath(urlIni)));
    cds.FieldByName('LETRA').Value := letra;
    cds.FieldByName('LETRA_UCASE').Value := AnsiUpperCase(letra);
    cds.FieldByName('ORDEM').Value := i;
    if not (FileExists(ExtractFilePath(url)+CaminhoDoLja(fmIndex.lerParam(slide, 'imagem', '',ExtractFileName(urlIni), ExtractFilePath(urlIni))))) then
      cds.FieldByName('IMAGEM').Value := CaminhoDoLja(fmIndex.lerParam(slide, 'imagem', '',ExtractFileName(urlIni), ExtractFilePath(urlIni)))
    else
      cds.FieldByName('IMAGEM').Value := ExtractFilePath(url)+CaminhoDoLja(fmIndex.lerParam(slide, 'imagem', '',ExtractFileName(urlIni), ExtractFilePath(urlIni)));
    cds.FieldByName('IMAGEM_POSICAO').Value := '0'+fmIndex.lerParam(slide, 'imagem_posicao', '5',ExtractFileName(urlIni), ExtractFilePath(urlIni));
    cds.FieldByName('TEMPO').Value := tempo;
    cds.FieldByName('FUNDO_LETRA').Value := (fmIndex.lerParam(slide, 'fundo_letra', '1',ExtractFileName(urlIni), ExtractFilePath(urlIni)) = '1');
    if (i > 1) then
    begin
      cds.FieldByName('TAMANHO_LETRA').Value := '0'+fmIndex.lerParam(slide, 'tamanho_letra', '14',ExtractFileName(urlIni), ExtractFilePath(urlIni));
      cds.FieldByName('COR_LETRA').Value := HtmlToColor(fmIndex.lerParam(slide, 'cor_letra', '#FFFFFF',ExtractFileName(urlIni), ExtractFilePath(urlIni)));
    end
    else
    begin
      cds.FieldByName('TAMANHO_LETRA').Value := '0'+fmIndex.lerParam(slide, 'tamanho_letra', '18',ExtractFileName(urlIni), ExtractFilePath(urlIni));
      cds.FieldByName('COR_LETRA').Value := HtmlToColor(fmIndex.lerParam(slide, 'cor_letra', '#efb400',ExtractFileName(urlIni), ExtractFilePath(urlIni)));
    end;
    cds.FieldByName('LETRA_AUX').Value := letra_aux;
    cds.FieldByName('TAMANHO_LETRA_AUX').Value := '0'+fmIndex.lerParam(slide, 'tamanho_letra_aux', '10',ExtractFileName(urlIni), ExtractFilePath(urlIni));
    cds.FieldByName('COR_LETRA_AUX').Value := HtmlToColor(fmIndex.lerParam(slide, 'cor_letra_aux', '#efb400',ExtractFileName(urlIni), ExtractFilePath(urlIni)));
    cds.FieldByName('COR_FUNDO').Value := HtmlToColor(fmIndex.lerParam(slide, 'cor_fundo', '#000000',ExtractFileName(urlIni), ExtractFilePath(urlIni)));

    if (fmIndex.ckSlideTxtFormatPerso.Checked and fmIndex.ckSlideFormatPersoExt.Checked and not editor) then
    begin
      DM.cdsSLIDE_MUSICA.FieldByName('FUNDO_LETRA').Value := not fmIndex.ckMusicaFundoTransparente.Checked;

      if i = 1 then
      begin
        DM.cdsSLIDE_MUSICA.FieldByName('TAMANHO_LETRA').Value := fmIndex.seTamanhoTitulo.Text;
        DM.cdsSLIDE_MUSICA.FieldByName('COR_LETRA').Value := ColorToString(fmIndex.corTituloMusica.ColorValue);
      end
      else
      begin
        DM.cdsSLIDE_MUSICA.FieldByName('TAMANHO_LETRA').Value := fmIndex.seTamanhoTexto.Text;
        if (uLetra <> '') and (Trim(uLetra) = Trim(AnsiUpperCase(letra))) then
        begin
          if uCor = '' then
          begin
            DM.cdsSLIDE_MUSICA.FieldByName('COR_LETRA').Value := ColorToString(fmIndex.corTextoRepetido.ColorValue);
            uCor := 'S';
          end
          else
          begin
            DM.cdsSLIDE_MUSICA.FieldByName('COR_LETRA').Value := ColorToString(fmIndex.corTextoMusica.ColorValue);
            uCor := '';
          end;
        end
        else
        begin
          DM.cdsSLIDE_MUSICA.FieldByName('COR_LETRA').Value := ColorToString(fmIndex.corTextoMusica.ColorValue);
          uCor := '';
        end;
        uLetra := AnsiUpperCase(letra);
      end;
      DM.cdsSLIDE_MUSICA.FieldByName('TAMANHO_LETRA_AUX').Value := fmIndex.seTamanhoTextoAux.Text;
      DM.cdsSLIDE_MUSICA.FieldByName('COR_LETRA_AUX').Value := ColorToString(fmIndex.corTextoRepetido.ColorValue);
    end;

    if (fmIndex.ckSlideImgFormatPerso.Checked and fmIndex.ckSlideFormatPersoExt.Checked and not editor) then
    begin
      if (fmIndex.ckFundoTransparente.Checked) then
      begin
        DM.cdsSLIDE_MUSICA.FieldByName('COR_FUNDO').Value := fMusica.Color;
        DM.cdsSLIDE_MUSICA.FieldByName('IMAGEM').Value := '';
        DM.cdsSLIDE_MUSICA.FieldByName('IMAGEM_POSICAO').Value := fmIndex.posicaoFundo.ItemIndex+1;
      end
      else
      begin
        DM.cdsSLIDE_MUSICA.FieldByName('COR_FUNDO').Value := ColorToString(fmIndex.corFundoMusica.ColorValue);
        DM.cdsSLIDE_MUSICA.FieldByName('IMAGEM').Value := fmIndex.imgFundoMusica.Text;
        DM.cdsSLIDE_MUSICA.FieldByName('IMAGEM_POSICAO').Value := fmIndex.posicaoFundo.ItemIndex+1;
      end;
    end;

    cds.Post;
  end;
  finally
    if urlIni <> url then
      DeleteFile(urlIni);
  end;
end;

procedure TfmIndex.copiaDadosTelaExtendida;
var
  Stream: TStringStream;
begin
  if (fMonitorMenuMusicas <> nil) then
  begin
    fMonitorMenuMusicas.lblTitulo.Caption := fListaMusica.lblTitulo.Caption;
    fMonitorMenuMusicas.lblSubtitulo.Caption := fListaMusica.lblSubtitulo.Caption;
    fMonitorMenuMusicas.imgCapa.Picture := fListaMusica.imgCapa.Picture;
    { Port: o Delphi fazia RowCount := ClientHeight/80 no TDBCtrlGrid; a
      grade do fMonitorMenuMusicas (TDBGrid) tem linhas de altura fixa }
  end;


  if (fMonitorBiblia <> nil) then
  begin
    fMonitorBiblia.lmdBibliaTxt.Font := lmdBibliaTxt.Font;
    fMonitorBiblia.lmdBibliaInfo.Font := lmdBibliaInfo.Font;
    fMonitorBiblia.lmdBibliaTxt.Font.Height := Trunc((fMonitorBiblia.pnlBiblia.Height/100)*strtoint(lerParam('Biblia', 'Tamanho', '7')));
    fMonitorBiblia.lmdBibliaInfo.Font.Height := Trunc((fMonitorBiblia.pnlBiblia.Height/100)*strtoint(lerParam('Biblia', 'Tamanho Passagem', '7')));
    fMonitorBiblia.pnlBiblia.Color := pnlBiblia.Color;

    fMonitorBiblia.lmdBibliaTxt.Caption := lmdBibliaTxt.Caption;
    fMonitorBiblia.lmdBibliaInfo.Caption := lmdBibliaInfo.Caption;

    fMonitorBiblia.pnlBiblia.DoubleBuffered := pnlBiblia.DoubleBuffered;
    ajustaTexto('BIBLIA',true);

    if (loadCol.Strings.Values['BIBLIA_IMG_E'] <> lerParam('Biblia', 'Imagem Fundo', '')) then
    begin
      loadCol.Strings.Values['BIBLIA_IMG_E'] := lerParam('Biblia', 'Imagem Fundo', '');
      fMonitorBiblia.imgBiblia.Picture := imgBiblia.Picture;

      fMonitorBiblia.imgBiblia.Refresh;
      fMonitorBiblia.imgBiblia.Repaint;
      fMonitorBiblia.pnlBiblia.Refresh;
      fMonitorBiblia.pnlBiblia.Invalidate;
      fMonitorBiblia.pnlBiblia.Repaint;
      ajustaImagem(fMonitorBiblia.imgBiblia,fMonitorBiblia.pnlBiblia,cbBibliaPosicaoFundo.ItemIndex+1);
    end;
  end;


  if (fMonitorBibliaBusca <> nil) then
  begin
    fMonitorBibliaBusca.lmdBibliaBuscaTxt.Font := lmdBibliaBuscaTxt.Font;
    fMonitorBibliaBusca.lmdBibliaBuscaInfo.Font := lmdBibliaBuscaInfo.Font;
    fMonitorBibliaBusca.lmdBibliaBuscaTxt.Font.Height := Trunc((fMonitorBibliaBusca.pnlBibliaBusca.Height/100)*strtoint(lerParam('Busca Biblica', 'Tamanho', '7')));
    fMonitorBibliaBusca.lmdBibliaBuscaInfo.Font.Height := Trunc((fMonitorBibliaBusca.pnlBibliaBusca.Height/100)*strtoint(lerParam('Busca Biblica', 'Tamanho Passagem', '7')));
    fMonitorBibliaBusca.pnlBibliaBusca.Color := pnlBibliaBusca.Color;

    fMonitorBibliaBusca.lmdBibliaBuscaTxt.Caption := lmdBibliaBuscaTxt.Caption;
    fMonitorBibliaBusca.lmdBibliaBuscaInfo.Caption := lmdBibliaBuscaInfo.Caption;

    fMonitorBibliaBusca.pnlBibliaBusca.DoubleBuffered := pnlBibliaBusca.DoubleBuffered;
    ajustaTexto('BIBLIA_BUSCA',true);

    if (loadCol.Strings.Values['BIBLIA_BUSCA_IMG_E'] <> lerParam('Busca Biblica', 'Imagem Fundo', '')) then
    begin
      loadCol.Strings.Values['BIBLIA_BUSCA_IMG_E'] := lerParam('Busca Biblica', 'Imagem Fundo', '');
      fMonitorBibliaBusca.imgBibliaBusca.Picture := imgBibliaBusca.Picture;

      fMonitorBibliaBusca.imgBibliaBusca.Refresh;
      fMonitorBibliaBusca.imgBibliaBusca.Repaint;
      fMonitorBibliaBusca.pnlBibliaBusca.Refresh;
      fMonitorBibliaBusca.pnlBibliaBusca.Invalidate;
      fMonitorBibliaBusca.pnlBibliaBusca.Repaint;
      ajustaImagem(fMonitorBibliaBusca.imgBibliaBusca,fMonitorBibliaBusca.pnlBibliaBusca,cbBibliabPosicaoFundo.ItemIndex+1);
    end;
  end;


  if (fMonitorCronometroCulto <> nil) then
  begin
    fMonitorCronometroCulto.lmdEscSb.Font := lmdEscSb.Font;
    fMonitorCronometroCulto.lmdEscSbR.Font := lmdEscSbR.Font;
    fMonitorCronometroCulto.lmdEscSb.Font.Height := Trunc((fMonitorCronometroCulto.pnlEscSB.Height/100)*strtoint(lerParam('Escola Sabatina', 'Tamanho', '30')));
    fMonitorCronometroCulto.lmdEscSbR.Font.Height := Trunc((fMonitorCronometroCulto.pnlEscSB.Height/100)*strtoint(lerParam('Escola Sabatina', 'Tamanho 2', '20')));
    fMonitorCronometroCulto.pnlEscSB.Color := pnlEscSB.Color;

    fMonitorCronometroCulto.lmdEscSb.Caption := lmdEscSb.Caption;
    fMonitorCronometroCulto.lmdEscSbR.Caption := lmdEscSbR.Caption;
    fMonitorCronometroCulto.gEscSbR.Max := gEscSbR.Max;
    fMonitorCronometroCulto.gEscSbR.Position := gEscSbR.Position;

    fMonitorCronometroCulto.pnlEscSB.DoubleBuffered := pnlEscSB.DoubleBuffered;

    if (loadCol.Strings.Values['ES_IMG_E'] <> lerParam('Escola Sabatina', 'Imagem Fundo', '')) then
    begin
      loadCol.Strings.Values['ES_IMG_E'] := lerParam('Escola Sabatina', 'Imagem Fundo', '');
      fMonitorCronometroCulto.imgEscSB.Picture := imgEscSB.Picture;

      fMonitorCronometroCulto.imgEscSB.Refresh;
      fMonitorCronometroCulto.imgEscSB.Repaint;
      fMonitorCronometroCulto.pnlEscSB.Refresh;
      fMonitorCronometroCulto.pnlEscSB.Invalidate;
      fMonitorCronometroCulto.pnlEscSB.Repaint;
      ajustaImagem(fMonitorCronometroCulto.imgEscSB,fMonitorCronometroCulto.pnlEscSB,cbEscSBPosicaoFundo.ItemIndex+1);
    end;
  end;


  if (fMonitorSorteio <> nil) then
  begin
    fMonitorSorteio.lmdSorteio.Font := lmdSorteio.Font;
    fMonitorSorteio.lmdSorteio.Font.Height := Trunc((fMonitorSorteio.pnlSorteio.Height/100)*strtoint(lerParam('Sorteio', 'Tamanho', '35')));
    fMonitorSorteio.pnlSorteio.Color := pnlSorteio.Color;
    fMonitorSorteio.pnlSorteioE.Visible := ckSorteioExp.Checked[0];
    fMonitorSorteio.pnlSorteioD.Visible := ckSorteioExp.Checked[1];

    fMonitorSorteio.lmdSorteio.Caption := lmdSorteio.Caption;
    fMonitorSorteio.lmdSorteio.Align := lmdSorteio.Align;
    if fMonitorSorteio.lmdSorteio.Align = alClient
      then fMonitorSorteio.lmdSorteio.Height := fMonitorSorteio.pnlSorteio.Height
      else fMonitorSorteio.lmdSorteio.Height := Trunc(fMonitorSorteio.pnlSorteio.Height/2);

    fMonitorSorteio.lbSorteio.Items := lbSorteio.Items;
    try
      fMonitorSorteio.lbSorteio.ItemIndex := lbSorteio.ItemIndex;
    except
    end;
    fMonitorSorteio.lbSorteado.Items := lbSorteado.Items;
    try
      fMonitorSorteio.lbSorteado.ItemIndex := lbSorteado.ItemIndex;
    except
    end;
    fMonitorSorteio.gSorteio.Max := gSorteio.Max;
    fMonitorSorteio.gSorteio.Position := gSorteio.Position;

    fMonitorSorteio.pnlSorteio.DoubleBuffered := pnlSorteio.DoubleBuffered;

    if (loadCol.Strings.Values['SORTEIO_IMG_E'] <> lerParam('Sorteio', 'Imagem Fundo', '')) then
    begin
      loadCol.Strings.Values['SORTEIO_IMG_E'] := lerParam('Sorteio', 'Imagem Fundo', '');
      fMonitorSorteio.imgSorteio.Picture := imgSorteio.Picture;
      fMonitorSorteio.imgSorteio.Refresh;
      fMonitorSorteio.imgSorteio.Repaint;
      fMonitorSorteio.pnlSorteio.Refresh;
      fMonitorSorteio.pnlSorteio.Invalidate;
      fMonitorSorteio.pnlSorteio.Repaint;
      ajustaImagem(fMonitorSorteio.imgSorteio,fMonitorSorteio.pnlSorteio,cbSorteioPosicaoFundo.ItemIndex+1);
    end;
  end;




  if (fMonitorCronometro <> nil) then
  begin
    fMonitorCronometro.lmdCrono.Font := lmdCrono.Font;
    fMonitorCronometro.lmdCrono.Font.Height := Trunc((fMonitorCronometro.pnlCrono.Height/100)*strtoint(lerParam('Cronometro', 'Tamanho', '22')));
    fMonitorCronometro.pnlCrono.Color := pnlCrono.Color;
    fMonitorCronometro.pnlTempoGravado.Visible := cbCronoEl.Checked[0];

    fMonitorCronometro.lmdCrono.Caption := lmdCrono.Caption;
    fMonitorCronometro.lmdCrono.Align := lmdCrono.Align;
    if fMonitorCronometro.lmdCrono.Align = alClient
      then fMonitorCronometro.lmdCrono.Height := fMonitorCronometro.pnlCrono.Height
      else fMonitorCronometro.lmdCrono.Height := Trunc(fMonitorCronometro.pnlCrono.Height/2);

    fMonitorCronometro.lbCrono.Items := lbCrono.Items;
    fMonitorCronometro.gCrono.Max := gCrono.Max;
    fMonitorCronometro.gCrono.Position := gCrono.Position;

    fMonitorCronometro.pnlCrono.DoubleBuffered := pnlCrono.DoubleBuffered;

    if (loadCol.Strings.Values['CRONO_IMG_E'] <> lerParam('Cronometro', 'Imagem Fundo', '')) then
    begin
      loadCol.Strings.Values['CRONO_IMG_E'] := lerParam('Cronometro', 'Imagem Fundo', '');
      fMonitorCronometro.imgCrono.Picture := imgCrono.Picture;

      fMonitorCronometro.imgCrono.Refresh;
      fMonitorCronometro.imgCrono.Repaint;
      fMonitorCronometro.pnlCrono.Refresh;
      fMonitorCronometro.pnlCrono.Invalidate;
      fMonitorCronometro.pnlCrono.Repaint;
      ajustaImagem(fMonitorCronometro.imgCrono,fMonitorCronometro.pnlCrono,cbCronoPosicaoFundo.ItemIndex+1);
    end;
  end;

  if (fMonitorPainelDinamico <> nil) then
  begin
    fMonitorPainelDinamico.lmdTxtPainelD.Font := lmdTxtPainelD.Font;
    fMonitorPainelDinamico.lmdTxtPainelD.Font.Height := Trunc((fMonitorPainelDinamico.pnlTxtPainelD.Height/100)*strtoint(lerParam('Painel Dinamico', 'Tamanho', '15')));
    fMonitorPainelDinamico.pnlTxtPainelD.Color := pnlTxtPainelD.Color;

    fMonitorPainelDinamico.lmdTxtPainelD.Caption := lmdTxtPainelD.Caption;
    fMonitorPainelDinamico.lmdTxtPainelD.Align := lmdTxtPainelD.Align;
    if fMonitorPainelDinamico.lmdTxtPainelD.Align = alClient
      then fMonitorPainelDinamico.lmdTxtPainelD.Height := fMonitorPainelDinamico.pnlTxtPainelD.Height
      else fMonitorPainelDinamico.lmdTxtPainelD.Height := Trunc(fMonitorPainelDinamico.pnlTxtPainelD.Height/2);

    fMonitorPainelDinamico.pnlTxtPainelD.DoubleBuffered := pnlTxtPainelD.DoubleBuffered;

    if (loadCol.Strings.Values['PAINELD_IMG_E'] <> lerParam('Painel Dinamico', 'Imagem Fundo', '')) then
    begin
      loadCol.Strings.Values['PAINELD_IMG_E'] := lerParam('Painel Dinamico', 'Imagem Fundo', '');
      fMonitorPainelDinamico.imgTxtPainelD.Picture := imgTxtPainelD.Picture;

      fMonitorPainelDinamico.imgTxtPainelD.Refresh;
      fMonitorPainelDinamico.imgTxtPainelD.Repaint;
      fMonitorPainelDinamico.pnlTxtPainelD.Refresh;
      fMonitorPainelDinamico.pnlTxtPainelD.Invalidate;
      fMonitorPainelDinamico.pnlTxtPainelD.Repaint;
      ajustaImagem(fMonitorPainelDinamico.imgTxtPainelD,fMonitorPainelDinamico.pnlTxtPainelD,cbTxtPainelDPosicaoFundo.ItemIndex+1);
    end;
  end;

  if (fMonitorRelogio <> nil) then
  begin
    fMonitorRelogio.lmdRelogio.Font := lmdRelogio.Font;
    fMonitorRelogio.lmdRelogio.Font.Height := Trunc((fMonitorRelogio.pnlRelogio.Height/100)*strtoint(lerParam('Relogio', 'Tamanho', '30')));
    fMonitorRelogio.pnlRelogio.Color := pnlRelogio.Color;

    fMonitorRelogio.lmdRelogio.Caption := lmdRelogio.Caption;
    fMonitorRelogio.lmdRelogio.Align := lmdRelogio.Align;
    if fMonitorRelogio.lmdRelogio.Align = alClient
      then fMonitorRelogio.lmdRelogio.Height := fMonitorRelogio.pnlRelogio.Height
      else fMonitorRelogio.lmdRelogio.Height := Trunc(fMonitorRelogio.pnlRelogio.Height/2);


    fMonitorRelogio.pnlRelogio.DoubleBuffered := pnlRelogio.DoubleBuffered;

    if (loadCol.Strings.Values['RELOGIO_IMG_E'] <> lerParam('Relogio', 'Imagem Fundo', '')) then
    begin
      loadCol.Strings.Values['RELOGIO_IMG_E'] := lerParam('Relogio', 'Imagem Fundo', '');
      fMonitorRelogio.imgRelogio.Picture := imgRelogio.Picture;

      fMonitorRelogio.imgRelogio.Refresh;
      fMonitorRelogio.imgRelogio.Repaint;
      fMonitorRelogio.pnlRelogio.Refresh;
      fMonitorRelogio.pnlRelogio.Invalidate;
      fMonitorRelogio.pnlRelogio.Repaint;
      ajustaImagem(fMonitorRelogio.imgRelogio,fMonitorRelogio.pnlRelogio,cbRelogioPosicaoFundo.ItemIndex+1);
    end;
  end;

  if (fMonitorTextoInterativo <> nil) then
  begin
    //Com a formatacao (no Delphi ia como RTF pelo stream)
    TRCopia(RichEdit0, fMonitorTextoInterativo.RichEdit0);
    fMonitorTextoInterativo.RichEdit0.Color := RichEdit0.Color;
  end;
end;

procedure TfmIndex.CopiarLink1Click(Sender: TObject);
var
  txt: string;
begin
  if (DM.cdsVideosOnPerso.Active = false) or
    (DM.cdsVideosOnPerso.RecordCount <= 0) then
  begin
    application.messagebox(PChar('Nenhum vídeo selecionado!'), TITULO, mb_ok + MB_ICONEXCLAMATION);
    Exit;
  end;

  txt := DM.cdsVideosOnPerso.FieldByName('URL').AsString;

  Clipboard.AsText := txt;
  application.messagebox(PChar(string('Link ''' + txt + ''' copiado para a Área de Transferência!')), TITULO, mb_ok + MB_ICONINFORMATION)
end;

{ Grava os slides do editor num .slja (zip com slides.lja, audio/ e imagens/).
  Port: o Delphi tocava o áudio para medir os tempos e chamava BASS_Free
  (derrubava o áudio das outras telas); aqui o tempo_hms sai de um canal só
  de decodificação. O slides.lja era apagado antes de o zip ser montado e o
  pacote saía sem ele; agora o zip é montado num .tmp e só então substitui o
  arquivo, e os temporários são apagados no fim. Nomes dentro do zip usam '/'
  (o TZipFile do Delphi faz o mesmo); no slides.lja os caminhos seguem com
  '\' como o Delphi grava. O texto vai em cp1252 como no Delphi (TMemIniFile
  sem codificação); só se houver caractere fora do cp1252 vai em UTF-8. }
procedure TfmIndex.copiaSlidesParaArquivo(url: string; cds: TBufDataset);
var
  arquivo : TMemIniFile;
  slide: string;
  tempo: string;
  pos: integer;
  ZipFile: TZipper;
  arq, arq_zip: string;
  arq_e, origem: string;
  imgList, texto: TStringList;
  conteudo, ansi: string;
  bass_canal: HSTREAM;
  ms: TMemoryStream;

  function CaminhoOrigem(const s: string): string;
  begin
    Result := StringReplace(s, '*', ExtractFilePath(Application.ExeName), [rfReplaceAll]);
    if not FileExists(Result) then
      Result := StringReplace(Result, '\', PathDelim, [rfReplaceAll]);
  end;

begin
  bass_canal := 0;
  ZipFile := TZipper.Create;
  imgList := TStringList.Create;
  arq := dir_temp+'~save_'+FormatDateTime('yyyymmddHHMMSSZZZ', now())+'.temp';
  arq_zip := url + '.tmp';
  try
    ZipFile.FileName := arq_zip;

    arquivo := TMemIniFile.Create(arq);
    pos := 1;
    if cds.RecNo > 0
      then pos := cds.RecNo;
    try
      arquivo.Clear;
      cds.First;

      arquivo.writeString('Geral', 'slides', IntToStr(cds.RecordCount));
      arquivo.writeString('Geral', 'versao', lblVersao.Caption);

      if Trim(cds.FieldByName('URL_MUSICA').AsString) <> '' then
      begin
        origem := CaminhoOrigem(cds.FieldByName('URL_MUSICA').AsString);
        arq_e := ExtractFileName(origem);
        if FileExists(origem) then
          ZipFile.Entries.AddFileEntry(origem, 'audio/' + arq_e);
        arquivo.writeString('Geral', 'url_musica', 'audio\' + arq_e);
        arquivo.writeString('Geral', 'audio', '1');

        //So decodifica (nao toca): basta para converter bytes em segundos
        if (not BASS_Init(-1, 44100, 0, Handle, nil)) and (BASS_ErrorGetCode <> BASS_ERROR_ALREADY) then
          BASS_Init(0, 44100, 0, Handle, nil);
        carregaPluginsBass;
        bass_canal := BASS_StreamCreateFile(False, PChar(audioComAlternativaMp3(origem)), 0, 0, BASS_STREAM_DECODE or BASS_UNICODE);
        if bass_canal = 0 then
          arquivo.writeString('Geral', 'bass', 'error');
      end
      else
        arquivo.writeString('Geral', 'audio', '0');

      while not cds.eof do
      begin
        slide := 'Slide:'+inttostr(cds.RecNo);
        if cds.RecNo = 1 then
          arquivo.writeString(slide, 'tipo', 'CAPA')
        else
          arquivo.writeString(slide, 'tipo', 'LETRA');

        if Trim(cds.FieldByName('LETRA').AsString) <> ''
          then arquivo.writeString(slide, 'letra', StringReplace(StringReplace(cds.FieldByName('LETRA').AsString,#13#10,'|',[rfReplaceAll]),#10,'|',[rfReplaceAll]));

        if cds.FieldByName('FUNDO_LETRA').AsBoolean = True
          then arquivo.writeString(slide, 'fundo_letra', '1')
          else arquivo.writeString(slide, 'fundo_letra', '0');

        if (Trim(cds.FieldByName('TAMANHO_LETRA').AsString) <> '0') and (Trim(cds.FieldByName('TAMANHO_LETRA').AsString) <> '')
          then arquivo.writeString(slide, 'tamanho_letra', cds.FieldByName('TAMANHO_LETRA').AsString);

        if (Trim(cds.FieldByName('COR_LETRA').AsString) <> '0') and (Trim(cds.FieldByName('COR_LETRA').AsString) <> '')
          then arquivo.writeString(slide, 'cor_letra', ColorToHtml(StringToColor(cds.FieldByName('COR_LETRA').AsString)));

        if (Trim(cds.FieldByName('COR_FUNDO').AsString) <> '0') and (Trim(cds.FieldByName('COR_FUNDO').AsString) <> '')
          then arquivo.writeString(slide, 'cor_fundo', ColorToHtml(StringToColor(cds.FieldByName('COR_FUNDO').AsString)));

        if Trim(cds.FieldByName('LETRA_AUX').AsString) <> ''
          then arquivo.writeString(slide, 'letra_aux', StringReplace(StringReplace(cds.FieldByName('LETRA_AUX').AsString,#13#10,'|',[rfReplaceAll]),#10,'|',[rfReplaceAll]));

        if (Trim(cds.FieldByName('TAMANHO_LETRA_AUX').AsString) <> '0') and (Trim(cds.FieldByName('TAMANHO_LETRA').AsString) <> '')
          then arquivo.writeString(slide, 'tamanho_letra_aux', cds.FieldByName('TAMANHO_LETRA_AUX').AsString);

        if (Trim(cds.FieldByName('COR_LETRA_AUX').AsString) <> '0') and (Trim(cds.FieldByName('COR_LETRA_AUX').AsString) <> '')
          then arquivo.writeString(slide, 'cor_letra_aux', ColorToHtml(StringToColor(cds.FieldByName('COR_LETRA_AUX').AsString)));

        if Trim(cds.FieldByName('IMAGEM').AsString) <> '' then
        begin
          origem := CaminhoOrigem(cds.FieldByName('IMAGEM').AsString);
          arq_e := ExtractFileName(origem);
          if imgList.IndexOf(arq_e) < 0 then
          begin
            imgList.Add(arq_e);
            if FileExists(origem) then
              ZipFile.Entries.AddFileEntry(origem, 'imagens/' + arq_e);
          end;
          arquivo.writeString(slide, 'imagem', 'imagens\' + arq_e);
        end;

        if Trim(cds.FieldByName('IMAGEM_POSICAO').AsString) <> ''
          then arquivo.writeString(slide, 'imagem_posicao', cds.FieldByName('IMAGEM_POSICAO').AsString);

        tempo := cds.FieldByName('TEMPO').AsString;
        arquivo.writeString(slide, 'tempo', tempo);

        if bass_canal <> 0 then
          arquivo.writeString(slide, 'tempo_hms', SegundosToTime(Trunc(BASS_ChannelBytes2Seconds(bass_canal, StrToInt64Def(tempo, 0)))));

        if cds.RecordCount = cds.RecNo then Break;

        cds.Next;
      end;

      texto := TStringList.Create;
      try
        arquivo.GetStrings(texto);
        conteudo := texto.Text;
      finally
        texto.Free;
      end;
    finally
      arquivo.Free;
    end;

    ansi := UTF8ToCP1252(conteudo);
    if CP1252ToUTF8(ansi) = conteudo then
      conteudo := ansi;
    ms := TMemoryStream.Create;
    try
      if conteudo <> '' then
        ms.WriteBuffer(conteudo[1], Length(conteudo));
      ms.SaveToFile(arq);
    finally
      ms.Free;
    end;

    ZipFile.Entries.AddFileEntry(arq, 'slides.lja');
    ZipFile.ZipAllFiles;
    FreeAndNil(ZipFile);

    if FileExists(url) and not DeleteFile(url) then
      raise Exception.Create(string('Não foi possível substituir o arquivo "') + url + '".');
    if not RenameFile(arq_zip, url) then
      raise Exception.Create(string('Não foi possível gravar o arquivo "') + url + '".');
  finally
    if bass_canal <> 0 then
      BASS_StreamFree(bass_canal);
    ZipFile.Free;
    imgList.Free;
    if FileExists(arq) then DeleteFile(arq);
    if FileExists(arq_zip) then DeleteFile(arq_zip);
  end;

  if (cds.Active) and (cds.RecordCount > 0) then
    cds.RecNo := pos;
end;

procedure TfmIndex.copiaTextoParaSlides(texto: string;
  cds: TBufDataset);
var
  linhas: TStringList;
  i,qt_lin,pos: Integer;
  letra: string;
begin
  linhas := TStringList.Create;
  linhas.Text := texto;

  if (linhas.Count <= 0)
    then linhas.Add('');

  if (Trim(linhas[linhas.Count-1]) <> '')
    then linhas.Add('');

  if not cds.Active then
  begin
    cds.CreateDataSet;
  end;

  pos := 1;
  qt_lin := cds.RecordCount;
  if qt_lin > 0 then pos := cds.RecNo;
  for i := 0 to linhas.Count-1 do
  begin
    letra := linhas[i];
    letra := StringReplace(letra,'|', #13#10, [rfIgnoreCase, rfReplaceAll]);

    if (qt_lin >= i+1) then
    begin
      cds.Locate('ORDEM', i+1, []);
      cds.Edit;
      cds.FieldByName('LETRA').Value := letra;
      cds.FieldByName('LETRA_UCASE').Value := AnsiUpperCase(letra);
      cds.Post;
    end
    else
    begin
      cds.Append;
      cds.FieldByName('LOCAL').Value := 'INT';
      if (i = 0)
        then cds.FieldByName('TIPO').Value := 'CAPA'
        else cds.FieldByName('TIPO').Value := 'LETRA';
      cds.FieldByName('MUSICA_ID').Value := '-1';
      cds.FieldByName('LETRA_ID').Value := '-1';
      cds.FieldByName('URL_MUSICA').Value := '';
      cds.FieldByName('LETRA').Value := letra;
      cds.FieldByName('LETRA_UCASE').Value := AnsiUpperCase(letra);
      cds.FieldByName('ORDEM').Value := i+1;
      cds.FieldByName('IMAGEM').Value := '';
      cds.FieldByName('IMAGEM_POSICAO').Value := '5';
      cds.FieldByName('TEMPO').Value := '0';
      cds.FieldByName('FUNDO_LETRA').Value := '1';
      cds.FieldByName('TAMANHO_LETRA').Value := '0';
      cds.FieldByName('COR_LETRA').Value := '';
      cds.FieldByName('LETRA_AUX').Value := '';
      cds.FieldByName('TAMANHO_LETRA_AUX').Value := '0';
      cds.FieldByName('COR_LETRA_AUX').Value := '';
      cds.Post;
    end;
  end;
  i := i+1;
  while i <= qt_lin do
  begin
    cds.Locate('ORDEM', i, []);
    cds.Delete;
    i := i+1;
  end;
  cds.RecNo := pos;
//  cds.Refresh;

end;

{ ------------------------------- clonagem dos componentes-modelo do item }

//NOME SENTINELA sob o qual o modelo e serializado (oficial, a4e5e52). Nunca
//fica pendurado: o clone recebe o nome de verdade logo depois de lido.
const
  MODELO_SENTINELA = 'lja_modelo_clonado';

type
  //Abre a visibilidade do Text, que e protected no TControl.
  TAcessoTexto = class(TControl)
  public
    property Text;
  end;

//Renomeia sem deixar o texto ir junto: o SetName do LCL troca o Caption
//quando ele e igual ao Name (csSetCaption). Nenhum modelo de hoje cai nisso,
//mas depender disso seria depender de um valor dentro do .lfm.
procedure renomeiaPreservandoTexto(c: TComponent; const novo: string);
var
  txt: string;
  ehControle: Boolean;
begin
  ehControle := (c is TControl);

  if ehControle then
    txt := TAcessoTexto(c).Text;

  c.Name := novo;

  if ehControle and (TAcessoTexto(c).Text <> txt) then
    TAcessoTexto(c).Text := txt;
end;

//O fluxo de um componente-modelo, serializado UMA VEZ e guardado.
//
//Vale porque o modelo nao muda: os lit_modItem* vem do .lfm e nada no
//programa escreve neles em execucao (so se le OnClick/OnMouse* deles). A
//chave e o nome do modelo.
function TfmIndex.fluxoDoModelo(Component: TComponent): TMemoryStream;
var
  i: Integer;
  nome: string;
begin
  if (FModelosClonados = nil) then
  begin
    FModelosClonados := TStringList.Create;
    FModelosClonados.OwnsObjects := True;
  end;

  i := FModelosClonados.IndexOf(Component.Name);
  if (i >= 0) then
    Exit(TMemoryStream(FModelosClonados.Objects[i]));

  nome := Component.Name;
  Result := TMemoryStream.Create;
  try
    renomeiaPreservandoTexto(Component, MODELO_SENTINELA);
    try
      Result.WriteComponent(Component);
    finally
      renomeiaPreservandoTexto(Component, nome);
    end;

    FModelosClonados.AddObject(nome, Result);
  except
    Result.Free;
    raise;
  end;
end;

//Clona um componente-modelo para dentro de AParent, com o nome pedido.
//
//O par WriteComponent/ReadComponent faz o clone sair com todas as
//propriedades publicadas do modelo. O que mudou (oficial, a4e5e52): a metade
//de ESCRITA saiu daqui para o fluxoDoModelo, que serializa cada modelo uma vez
//so. O nome viaja no fluxo, entao o clone e lido com o sentinela e renomeado
//aqui.
function TfmIndex.CopyComponent(Component, AParent: TComponent;
  NewComponentName: String): TComponent;
var
  fluxo: TMemoryStream;
begin
  fluxo := fluxoDoModelo(Component);

  Result := TComponentClass(Component.ClassType).Create(Component.Owner);
  fluxo.Seek(0, soFromBeginning);
  fluxo.ReadComponent(Result);

  renomeiaPreservandoTexto(Result, NewComponentName);

  TWinControl(AParent).InsertControl(TControl(Result));
end;

function TfmIndex.monitorInfo(index: integer): TMonitorInfo;
var
  MonitorsArray: TMonitorInfoArray;
begin
  MonitorsArray := lista_monitores();
  if (index < 0) or (index >= length(MonitorsArray)) then
  begin
    result.Left := 0;
    result.Top := 0;
    result.Width := Screen.DesktopWidth;
    result.Height := Screen.DesktopHeight;
    Exit;
  end;
  result := MonitorsArray[index];
end;

function TfmIndex.MonitorExiste(cfg: Integer): Boolean;
begin
  AtualizaListaMonitores;
  Result := (cfg >= 1) and (cfg <= Screen.MonitorCount);
end;

{ No Delphi o monitor que nao existe (ex.: projetor desligado) virava o
  indice 0, que e o primeiro da lista ordenada por posicao (o de cima/a
  esquerda) e nem sempre o principal - e a mensagem de
  "abrir no monitor principal" prometia o principal. Aqui vai para o
  principal de fato; um valor invalido na configuracao (0, negativo) tambem,
  em vez de virar o indice -1 (a area de trabalho inteira). }
function TfmIndex.IndiceMonitor(cfg: Integer): Integer;
var
  lista: TMonitorInfoArray;
  p: TMonitor;
  i: Integer;
begin
  if MonitorExiste(cfg) then
    Exit(cfg - 1);
  Result := 0;
  p := Screen.PrimaryMonitor;
  if p = nil then Exit;
  lista := lista_monitores();
  for i := 0 to High(lista) do
    if (lista[i].Left = p.Left) and (lista[i].Top = p.Top) and
       (lista[i].Width = p.Width) and (lista[i].Height = p.Height) then
      Exit(i);
end;

procedure TfmIndex.monitores(padrao: integer);
var
  qtd_monitores: integer;
  i: Integer;
  item: TMenuItem;
  lista: TStringList;
begin
  AtualizaListaMonitores;
  qtd_monitores := Screen.MonitorCount;

//Randomize;
//qtd_monitores := 3 + Random(10);

  bsPopupExpand.Items.Clear;
  sbMusicaAreaExtendida.Items.Clear;
  sbMusicaRetornoAreaExtendida.Items.Clear;
  sbVideoOnAreaExtendida.Items.Clear;
  sbPlayerAreaExtendida.Items.Clear;

  lista := TStringList.Create;
  lista.Clear;

  for i := 0 to qtd_monitores-1 do
  begin
    item := TMenuItem.Create(bsPopupExpand);
    item.Caption := 'Monitor '+IntToStr(i+1)+' ('+IntToStr(monitorInfo(i).Width)+'x'+IntToStr(monitorInfo(i).Height)+')';
    item.OnClick := @mmPopMonitorClick;
    item.Tag := i;
    item.Checked := (padrao = i);
    item.RadioItem := True;

    bsPopupExpand.Items.Add(item);
    lista.Add(IntToStr(i+1));
  end;

  item := TMenuItem.Create(bsPopupExpand);
  item.Caption := '-';
  item.Tag := -1;
  bsPopupExpand.Items.Add(item);

  item := TMenuItem.Create(bsPopupExpand);
  item.Caption := 'Identificar Monitores';
  item.OnClick := @identifica_monitores;
  item.Tag := -1;
  bsPopupExpand.Items.Add(item);

  sbMusicaAreaExtendida.Items := lista;
  sbMusicaRetornoAreaExtendida.Items := lista;
  sbMusicaOperadorAreaExtendida.Items := lista;
  sbVideoOnAreaExtendida.Items := lista;
  sbPlayerAreaExtendida.Items := lista;
  lista.Free;

  sbMusicaAreaExtendida.ItemIndex := StrToInt(lerParam('Musicas', 'Monitor', '2')) - 1;
  sbMusicaRetornoAreaExtendida.ItemIndex := StrToInt(lerParam('Musicas', 'MonitorRetorno', '3')) - 1;
  sbMusicaOperadorAreaExtendida.ItemIndex := StrToInt(lerParam('Musicas', 'MonitorOperador', '1')) - 1;
  sbVideoOnAreaExtendida.ItemIndex := StrToInt(lerParam('Videos Online', 'Monitor', '2')) - 1;
  sbPlayerAreaExtendida.ItemIndex := StrToInt(lerParam('Player', 'Monitor', '2')) - 1;
end;

procedure TfmIndex.monitor_bt_label(botao: Buttons.TSpeedButton);
var
  mon: Integer;
  item_config: string;
begin
  item_config := monitor_tp_config(botao);
  mon := StrToInt(lerParam(item_config, 'Monitor', '2'));
  if botao.Name = 'btExp_MenuMusicas'
    then botao.Caption := 'Projetar Menu (Monitor '+inttostr(mon)+')'
    else botao.Caption := 'Monitor '+inttostr(mon);
  botao.Tag := mon-1;
end;

function TfmIndex.monitor_tp_config(botao: Buttons.TSpeedButton): string;
var
  tp: string;
begin
  tp := '';
       if botao.Name = 'btExp_Biblia' then tp := 'Biblia'
  else if botao.Name = 'btExp_BibliaBusca' then tp := 'Busca Biblica'
  else if botao.Name = 'btExp_EscolaSabatina' then tp := 'Escola Sabatina'
  else if botao.Name = 'btExp_Sorteio' then tp := 'Sorteio'
  else if botao.Name = 'btExp_SorteioNM' then tp := 'Sorteio Nomes'
  else if botao.Name = 'btExp_Cronometro' then tp := 'Cronometro'
  else if botao.Name = 'btExp_PainelD' then tp := 'Painel Dinamico'
  else if botao.Name = 'btExp_TextoInterativo' then tp := 'Texto Interativo'
  else if botao.Name = 'btExp_Relogio' then tp := 'Relogio'
  else if botao.Name = 'btExp_MenuMusicas' then tp := 'Lista Musicas';

  Result := tp;
end;

const
  CAL_AGENDA_MAX = 4;    { meses exibidos por padrao }
  CAL_AGENDA_ALT = 160;  { altura maxima de cada mes }
  CAL_AGENDA_MIN = 114;  { altura minima; o estilo pode pedir mais }
  HOJE_AGENDA_ALT = 22;  { linha "Hoje: data" }
  CAL_AGENDA_VAO = 3;    { espaco entre os meses }
  CAL_AGENDA_CAB = 20;   { altura do cabecalho (mes/ano e setas) }

{ O cabecalho do QCalendarWidget (barra azul com setas, mes e ano) usa os
  icones e margens do estilo e ficava alto demais (~28 px). Reduz a barra,
  as margens do layout e os icones das setas; nada mais muda no calendario. }
procedure TfmIndex.CompactaCabecalhoCalendario(cal: TCalendar);
{$IFNDEF MSWINDOWS}
var
  filhos, netos: TPtrIntArray;
  i, j: Integer;
  barra: QWidgetH;
  nome: WideString;
  tam: TSize;
begin
  barra := nil;
  filhos := nil;
  QObject_children(QObjectH(TQtWidget(cal.Handle).Widget), @filhos);
  for i := 0 to High(filhos) do
  begin
    nome := '';
    QObject_objectName(QObjectH(filhos[i]), @nome);
    if nome = 'qt_calendar_navigationbar' then
      barra := QWidgetH(filhos[i]);
  end;
  if barra = nil then Exit;
  QWidget_setFixedHeight(barra, CAL_AGENDA_CAB);
  if QWidget_layout(barra) <> nil then
    QLayout_setContentsMargins(QWidget_layout(barra), 2, 0, 2, 0);
  tam := Size(12, 12);
  netos := nil;
  QObject_children(QObjectH(barra), @netos);
  for j := 0 to High(netos) do
  begin
    nome := '';
    QObject_objectName(QObjectH(netos[j]), @nome);
    if (nome = 'qt_calendar_prevmonth') or (nome = 'qt_calendar_nextmonth') then
      QAbstractButton_setIconSize(QAbstractButtonH(netos[j]), @tam);
    if (nome = 'qt_calendar_prevmonth') or (nome = 'qt_calendar_nextmonth') or
       (nome = 'qt_calendar_monthbutton') or (nome = 'qt_calendar_yearbutton') then
      QWidget_setMaximumHeight(QWidgetH(netos[j]), CAL_AGENDA_CAB);
  end;
end;
{$ELSE}
begin
end;
{$ENDIF}

procedure TfmIndex.CriaCalendariosAgenda;
var
  i: Integer;
  cal: TCalendar;
begin
  { Como no Delphi: coluna escura; texto de instrucao com margem de 6 px
    (AlignWithMargins); abaixo, o TMonthCalendar nativo ocupava o resto da
    coluna (alClient), mostrava quantos meses coubessem, em fonte Tahoma 8
    (-11), e trazia "Hoje: data" no rodape. Aqui cada mes e um TCalendar;
    os que cabem na altura ficam visiveis (ver Panel36Resize). Fonte -9
    (a do port) para os 4 meses caberem com folga. }
  MonthCalendar1.Parent.Color := RGB(33, 33, 33);
  MonthCalendar1.DateTime := Now;
  bsSkinStdLabel52.Align := alNone;
  MonthCalendar1.Align := alNone;
  SetLength(FCalAgenda, CAL_AGENDA_MAX);
  FCalAgenda[0] := MonthCalendar1;
  for i := 1 to CAL_AGENDA_MAX - 1 do
  begin
    cal := TCalendar.Create(Self);
    cal.Parent := MonthCalendar1.Parent;
    cal.Align := alNone;
    cal.DateTime := IncMonth(Now, i);
    cal.OnDblClick := @MonthCalendar1DblClick;
    cal.TabStop := False;
    FCalAgenda[i] := cal;
  end;
  for i := 0 to CAL_AGENDA_MAX - 1 do
    FCalAgenda[i].Font.Height := -9;
  FHojeAgenda := TLabel.Create(Self);
  FHojeAgenda.Parent := MonthCalendar1.Parent;
  FHojeAgenda.AutoSize := False;
  FHojeAgenda.Alignment := taCenter;
  FHojeAgenda.Layout := tlCenter;
  FHojeAgenda.Font.Color := clWhite;
  FHojeAgenda.Font.Height := -11;
  FHojeAgenda.Font.Style := [fsBold];
  FHojeAgenda.Cursor := crHandPoint;
  FHojeAgenda.Hint := 'Voltar os calendários para o mês atual';
  FHojeAgenda.ShowHint := True;
  FHojeAgenda.OnClick := @HojeAgendaClick;
  if not Assigned(Panel36.OnResize) then
    Panel36.OnResize := @Panel36Resize;
  Panel36Resize(Panel36);
end;

{ Distribui texto, meses e "Hoje:" na coluna: margem de 6 px e meses na
  largura da coluna. Mostra os 4 meses do padrao, com a altura repartida
  pelo espaco livre (ate 160 px); so em janela baixa demais para 4 meses
  legiveis mostra menos (ao menos um). }
procedure TfmIndex.Panel36Resize(Sender: TObject);
var
  i, w, y, n, h, hMin, livre: Integer;
begin
  if Length(FCalAgenda) = 0 then Exit;
  CompactaAgendaAsync(0);
  w := Max(150, Panel36.ClientWidth - 12);
  bsSkinStdLabel52.SetBounds(6, 6, w, 30);
  y := bsSkinStdLabel52.Top + bsSkinStdLabel52.Height + 6;
  livre := Panel36.ClientHeight - y - HOJE_AGENDA_ALT - 6;
  hMin := Max(CAL_AGENDA_MIN, FCalAgendaMin);
  n := Length(FCalAgenda);
  while (n > 1) and ((livre - (n - 1) * CAL_AGENDA_VAO) div n < hMin) do
    Dec(n);
  h := EnsureRange((livre - (n - 1) * CAL_AGENDA_VAO) div n, hMin, Max(hMin, CAL_AGENDA_ALT));
  for i := 0 to High(FCalAgenda) do
  begin
    FCalAgenda[i].Visible := i < n;
    if i < n then
    begin
      FCalAgenda[i].SetBounds(6, y, w, h);
      Inc(y, h + CAL_AGENDA_VAO);
    end;
  end;
  FHojeAgenda.Caption := 'Hoje: ' + FormatDateTime('dd"/"mm"/"yyyy', Date);
  FHojeAgenda.SetBounds(6, y - CAL_AGENDA_VAO + 4, w, HOJE_AGENDA_ALT);
end;

{ O widget Qt dos meses so existe depois que a aba e exibida (forcar a
  criacao no FormCreate dispara o OnShow das paginas antes da hora): compacta
  os cabecalhos na primeira vez em que todos ja existem. Chamado no resize da
  coluna e, enfileirado, ao abrir uma categoria (quando os meses aparecem). }
procedure TfmIndex.CompactaAgendaAsync(Data: PtrInt);
var
  i: Integer;
  tam: TSize;
begin
  if FCabAgendaCompacto or (Length(FCalAgenda) = 0) then Exit;
  for i := 0 to High(FCalAgenda) do
    if not FCalAgenda[i].HandleAllocated then Exit;
  FCabAgendaCompacto := True;
  for i := 0 to High(FCalAgenda) do
    CompactaCabecalhoCalendario(FCalAgenda[i]);
  {$IFNDEF MSWINDOWS}
  { altura que o estilo pede para o mes inteiro (Fusion/Kvantum 118, Breeze
    174, ja com o cabecalho compacto): abaixo disso a ultima semana e cortada }
  QWidget_minimumSizeHint(TQtWidget(FCalAgenda[0].Handle).Widget, @tam);
  FCalAgendaMin := tam.cy;
  {$ENDIF}
  Panel36Resize(Panel36);
end;

{ Como o "Hoje:" do TMonthCalendar: volta os meses para o mes atual. }
procedure TfmIndex.HojeAgendaClick(Sender: TObject);
var
  i: Integer;
begin
  for i := 0 to High(FCalAgenda) do
    FCalAgenda[i].DateTime := IncMonth(Date, i);
  Panel36Resize(Panel36);
end;



procedure TfmIndex.MonthCalendar1DblClick(Sender: TObject);
var
  data: TDateTime;
  id: string;
//  title: string;
  info: TEdit;
  arq,dir: string;
begin
  { Port: TCalendar.Date (LCL) e String; DateTime e TDateTime }
  { cada mes do calendario (ou o principal) passa seu proprio Sender }
  data := TCalendar(Sender).DateTime;
  if (DM.cdsItensAgendados.Locate('CATEGORIA;DATA', VarArrayOf([txtCategoria.Text,data]), [])) then
  begin
    fIniciando.AppCreateForm(TfItensAgendados, fItensAgendados);
    fItensAgendados.id := DM.cdsItensAgendados.FieldByName('ID').AsString;
    fItensAgendados.tipo := 'ITEM';
    fItensAgendados.ShowModal;
    loadCol.Strings.Values['LITURGIA'] := '';
    Exit;
  end;

  arq := openDialog('arquivo', '', 'ItensAgendados', False, '', 'Escolher arquivo para o dia '+formatdatetime('dd/mm/yyyy',data));
  if (arq <> '') then
  begin
    info := TEdit.Create(nil);
    dir := verificaURL(arq, info, false);

    id := FormatDateTime('ddmmyyyyhhnnsszzz', Now);
    DM.cdsItensAgendados.Append;
    DM.cdsItensAgendados.FieldByName('ID').Value := id;
    DM.cdsItensAgendados.FieldByName('CATEGORIA').Value := txtCategoria.Text;
    DM.cdsItensAgendados.FieldByName('DATA').Value := data;
    DM.cdsItensAgendados.FieldByName('NOME').Value := ChangeFileExt(ExtractFileName(arq),'');
    DM.cdsItensAgendados.FieldByName('ARQUIVO').Value := dir;
    DM.cdsItensAgendados.FieldByName('ARQUIVO_INFO').Value := info.Text;
    DM.cdsItensAgendados.Post;
    refreshCalendar;
  end;
  loadCol.Strings.Values['LITURGIA'] := '';
end;

procedure TfmIndex.MouseWheel(Direction: string; Sender: TObject; Shift: TShiftState; MousePos: TPoint; var Handled: Boolean);
var
  Pt: TPoint;
  Rct: TRect;
  i: integer;
  Delta: Integer;
  ScrollBox: TScrollBox;
  DBCtrlGrid: TDBGrid;
begin
  GetCursorPos(Pt);

  with Screen.ActiveForm do
  begin
//    if not Active then
//      Exit;

    for i := 0 to ComponentCount - 1 do
    begin
      if Components[i] is TScrollBox then
      begin
        ScrollBox := TScrollBox(Components[i]);
        { Port: IsVisible confere todos os pais, e sem janela nativa o
          controle nao esta na tela. Antes, o .Handle de uma rolagem dentro de
          uma pagina escondida criava a janela dela; o Qt mostrava a pagina e
          o OnShow trocava o ribbon (ex.: rolar as Opcoes e o Sobre e voltar
          do menu caia em "Configurar Sorteio", a ActivePage do .lfm). }
        if not ScrollBox.IsVisible or not ScrollBox.HandleAllocated then
          Continue;

        GetWindowRect(ScrollBox.Handle, Rct);
        if PtInRect(Rct, Pt) then
        begin
          //Passo conforme a configuração do sistema (no port, o
          //LCLIntf.SystemParametersInfo lê QApplication.wheelScrollLines),
          //e não um valor fixo: 10 pixels rolavam devagar demais
          Delta := 3;
          if not SystemParametersInfo(SPI_GETWHEELSCROLLLINES, 0, @Delta, 0) then
            Delta := 3;
          if (Delta <= 0) then
            Delta := 3;
          Delta := Delta * ALTURA_LINHA_ROLAGEM;

          if Direction = 'Up' then
            ScrollBox.VertScrollBar.Position := ScrollBox.VertScrollBar.Position - Delta
          else
            ScrollBox.VertScrollBar.Position := ScrollBox.VertScrollBar.Position + Delta;

          //Sem isso o VCL segue distribuindo a roda e a aba rola junto
          Handled := True;
          Exit;
        end;
      end
      else if Components[i].ClassType = TDBGrid then
      begin
        DBCtrlGrid := TDBGrid(Components[i]);
        { idem: grade escondida nao ganha janela nativa pela roda }
        if not DBCtrlGrid.IsVisible or not DBCtrlGrid.HandleAllocated then
          Continue;
        GetWindowRect(DBCtrlGrid.Handle, Rct);
        if PtInRect(Rct, Pt) then
        begin
          { linhas por passo da roda: LCLIntf.SystemParametersInfo (no Qt6,
            QApplication.wheelScrollLines); 3 se nao vier valor valido }
          if not SystemParametersInfo(SPI_GETWHEELSCROLLLINES, 0, @Delta, 0) or (Delta <= 0) then
            Delta := 3;
          if not(PtInRect(DBCtrlGrid.ClientRect, DBCtrlGrid.ScreenToClient(MousePos)))
            then Exit;
          if not Assigned(DBCtrlGrid.DataSource)
            then Exit;
          if DBCtrlGrid.DataSource.DataSet = nil
            then Exit;
          if not DBCtrlGrid.DataSource.DataSet.Active
            then Exit;
          if Direction = 'Up' then
            DBCtrlGrid.DataSource.DataSet.moveby(Delta*-1)
          else
            DBCtrlGrid.DataSource.DataSet.moveby(Delta);

          Handled := True;
          Exit;
        end;
      end;
           (*
      else
      if fmIndex.Components[i].ClassType = TPageControl then
      begin
        Ribbon := TPageControl(fmIndex.Components[i]);
        GetWindowRect(Ribbon.Handle,Rct);
        if (PtInRect(Rct, Pt)) and (Ribbon.Visible) then
        begin
          if Direction = 'Up' then
          begin
            if Ribbon.TabIndex <= 0 then Exit;
            Ribbon.TabIndex := Ribbon.TabIndex - 1
          end
          else
          begin
            Ribbon.TabIndex := Ribbon.TabIndex + 1;
          end;
          ShowMessage(inttostr(Ribbon.TabIndex));
        end;
      end*);
    end;
  end;
end;

{$IFDEF MSWINDOWS}
procedure TfmIndex.WMGetMinmaxInfo(var Msg: TWMGetMinmaxInfo);
var
  R: TRect;
  P_TL: TPoint;
begin
  inherited;

   // Obtem o retangulo com a area livre do desktop
  SystemParametersInfo(SPI_GETWORKAREA, SizeOf(R), @R, 0);

  P_TL := R.TopLeft;
//  P_TL.Y := P_TL.Y+0;
  Msg.MinMaxInfo^.ptMaxPosition := P_TL;
  OffsetRect(R, -R.Left, -R.Top);
  Msg.MinMaxInfo^.ptMaxSize := R.BottomRight;
end;
{$ENDIF}

{$IFDEF MSWINDOWS}
procedure TfmIndex.WMNCHitTest(var Msg: TWMNCHitTest);
var
  ScreenPt: TPoint;
begin
  //inherited;
  ScreenPt := ScreenToClient(Point(Msg.Xpos, Msg.Ypos));
  if (ScreenPt.x < 5) then
    Msg.Result := HTLEFT
    // top side
  else if (ScreenPt.y < 5) then
    Msg.Result := HTTOP
    // right side
  else if (ScreenPt.x >= Width - 5) then
    Msg.Result := HTRIGHT
    // bottom side
  else if (ScreenPt.y >= Height - 5) then
    Msg.Result := HTBOTTOM
    // top left corner
  else if (ScreenPt.x < 5) and (ScreenPt.y < 5) then
    Msg.Result := HTTOPLEFT
    // bottom left corner
  else if (ScreenPt.x < 5) and (ScreenPt.y >= Height - 5) then
    Msg.Result := HTBOTTOMLEFT
    // top right corner
  else if (ScreenPt.x >= Width - 5) and (ScreenPt.y < 5) then
    Msg.Result := HTTOPRIGHT
    // bottom right corner
  else if (ScreenPt.x >= Width - 5) and (ScreenPt.y >= Height - 5) then
    Msg.Result := HTBOTTOMRIGHT
end;
{$ENDIF}

procedure TfmIndex.btOpcResetClick(Sender: TObject);
var
  ntag: integer;
  pwd: string;
begin
  pwd := lerParam('Senha', 'Formatacao', '');

  if Trim(pwd) <> '' then
  begin
    application.MessageBox('O administrador do sistema bloqueou o acesso à este recurso! Para continuar, será necessário colocar a senha de acesso!', titulo, mb_ok + MB_ICONINFORMATION);

    DM.pwd.Password := '';
    DM.pwd.Execute;

    if (DM.pwd.Password = '') then
    begin
      TSpeedButton(Sender).Down := False;
      exit;
    end;

    if (DM.pwd.Password = pwd)
      then pwd := '';
  end;

  if Trim(pwd) <> '' then
  begin
    application.MessageBox('Senha incorreta!', titulo, mb_ok + mb_iconerror);
    TSpeedButton(Sender).Down := False;
    exit;
  end;

  if (not PerguntaSimNao('Deseja restaurar as configurações?', titulo)) then
    Exit;

  ntag := TComponent(Sender).tag;
  if (ntag = 1) then
  begin
    apagaParam('Biblia', 'Historico');
    apagaParam('Biblia', 'Fonte');
    apagaParam('Biblia', 'Tamanho');
    apagaParam('Biblia', 'Tamanho Passagem');
    apagaParam('Biblia', 'Cor');
    apagaParam('Biblia', 'Cor Passagem');
    apagaParam('Biblia', 'Cor Fundo');
    apagaParam('Biblia', 'Imagem Fundo');
    apagaParam('Biblia', 'Imagem Fundo - UrlInfo');
    apagaParam('Biblia', 'Posicao Fundo');
    carregaConfiguracoes('BIBLIA');

  end
  else if (ntag = 2) then
  begin
    apagaParam('Busca Biblica', 'Fonte');
    apagaParam('Busca Biblica', 'Tamanho');
    apagaParam('Busca Biblica', 'Tamanho Passagem');
    apagaParam('Busca Biblica', 'Cor');
    apagaParam('Busca Biblica', 'Cor Passagem');
    apagaParam('Busca Biblica', 'Cor Fundo');
    apagaParam('Busca Biblica', 'Imagem Fundo');
    apagaParam('Busca Biblica', 'Imagem Fundo - UrlInfo');
    apagaParam('Busca Biblica', 'Posicao Fundo');
    carregaConfiguracoes('BIBLIA_BUSCA');
  end
  else if (ntag = 3) then
  begin
    apagaParam('Escola Sabatina', 'Fonte');
    apagaParam('Escola Sabatina', 'Tamanho');
    apagaParam('Escola Sabatina', 'Cor');
    apagaParam('Escola Sabatina', 'Tamanho 2');
    apagaParam('Escola Sabatina', 'Cor 2');
    apagaParam('Escola Sabatina', 'Cor Fundo');
    apagaParam('Escola Sabatina', 'Imagem Fundo');
    apagaParam('Escola Sabatina', 'Imagem Fundo - UrlInfo');
    apagaParam('Escola Sabatina', 'Posicao Fundo');
    apagaParam('Escola Sabatina', 'FormatoHora');
    carregaConfiguracoes('ES');
  end
  else if (ntag = 4) then
  begin
    apagaParam('Sorteio', 'Fonte');
    apagaParam('Sorteio', 'Tamanho');
    apagaParam('Sorteio', 'Cor');
    apagaParam('Sorteio', 'Cor Fundo');
    apagaParam('Sorteio', 'Numeros Disponiveis (Extendido)');
    apagaParam('Sorteio', 'Numeros Sorteados (Extendido)');
    apagaParam('Sorteio', 'Imagem Fundo');
    apagaParam('Sorteio', 'Imagem Fundo - UrlInfo');
    apagaParam('Sorteio', 'Posicao Fundo');
    carregaConfiguracoes('SORTEIO');
  end
  else if (ntag = 5) then
  begin
    apagaParam('Cronometro', 'Fonte');
    apagaParam('Cronometro', 'Tamanho');
    apagaParam('Cronometro', 'Cor');
    apagaParam('Cronometro', 'Cor Fundo');
    apagaParam('Cronometro', 'Tempos Gravados (Extendido)');
    apagaParam('Cronometro', 'Tempo Decrescente');
    apagaParam('Cronometro', 'Direcao');
    apagaParam('Cronometro', 'Imagem Fundo');
    apagaParam('Cronometro', 'Imagem Fundo - UrlInfo');
    apagaParam('Cronometro', 'Posicao Fundo');
    carregaConfiguracoes('CRONO');
  end
  else if (ntag = 6) then
  begin
    apagaParam('Sorteio Nomes', 'Fonte');
    apagaParam('Sorteio Nomes', 'Tamanho');
    apagaParam('Sorteio Nomes', 'Cor');
    apagaParam('Sorteio Nomes', 'Cor Fundo');
    apagaParam('Sorteio Nomes', 'Numeros Disponiveis (Extendido)');
    apagaParam('Sorteio Nomes', 'Numeros Sorteados (Extendido)');
    apagaParam('Sorteio Nomes', 'Imagem Fundo');
    apagaParam('Sorteio Nomes', 'Imagem Fundo - UrlInfo');
    apagaParam('Sorteio Nomes', 'Posicao Fundo');
    carregaConfiguracoes('SORTEIO_NOMES');
  end
  else if (ntag = 7) then
  begin
    apagaParam('Painel Dinamico', 'Fonte');
    apagaParam('Painel Dinamico', 'Tamanho');
    apagaParam('Painel Dinamico', 'Cor');
    apagaParam('Painel Dinamico', 'Cor Fundo');
    apagaParam('Painel Dinamico', 'Imagem Fundo');
    apagaParam('Painel Dinamico', 'Imagem Fundo - UrlInfo');
    apagaParam('Painel Dinamico', 'Posicao Fundo');
    carregaConfiguracoes('PAINELD');
  end
  else if (ntag = 9) then
  begin
    apagaParam('Relogio', 'Fonte');
    apagaParam('Relogio', 'Tamanho');
    apagaParam('Relogio', 'Cor');
    apagaParam('Relogio', 'Cor Fundo');
    apagaParam('Relogio', 'Imagem Fundo');
    apagaParam('Relogio', 'Imagem Fundo - UrlInfo');
    apagaParam('Relogio', 'Posicao Fundo');
    apagaParam('Relogio', 'FormatoHora');
    carregaConfiguracoes('RELOGIO');
  end;
end;

procedure TfmIndex.csOpcCorChange(Sender: TObject);
var
  ntag: integer;
begin
  if carrega_opc then
    Exit;

  ntag := TfmColorButton(Sender).tag;
  if (ntag = 1) then
  begin
    gravaParam('Biblia', 'Cor', ColorToString(TfmColorButton(Sender).ColorValue));
    carregaConfiguracoes('BIBLIA');
  end
  else if (ntag = 12) then
  begin
    gravaParam('Biblia', 'Cor Passagem', ColorToString(TfmColorButton(Sender).ColorValue));
    carregaConfiguracoes('BIBLIA');
  end
  else if (ntag = 19) then
  begin
    gravaParam('Biblia', 'Cor Fundo', ColorToString(TfmColorButton(Sender).ColorValue));
    carregaConfiguracoes('BIBLIA');
  end
  else if (ntag = 2) then
  begin
    gravaParam('Busca Biblica', 'Cor', ColorToString(TfmColorButton(Sender).ColorValue));
    carregaConfiguracoes('BIBLIA_BUSCA');
  end
  else if (ntag = 22) then
  begin
    gravaParam('Busca Biblica', 'Cor Passagem', ColorToString(TfmColorButton(Sender).ColorValue));
    carregaConfiguracoes('BIBLIA_BUSCA');
  end
  else if (ntag = 29) then
  begin
    gravaParam('Busca Biblica', 'Cor Fundo', ColorToString(TfmColorButton(Sender).ColorValue));
    carregaConfiguracoes('BIBLIA_BUSCA');
  end
  else if (ntag = 3) then
  begin
    gravaParam('Escola Sabatina', 'Cor', ColorToString(TfmColorButton(Sender).ColorValue));
    carregaConfiguracoes('ES');
  end
  else if (ntag = 32) then
  begin
    gravaParam('Escola Sabatina', 'Cor 2', ColorToString(TfmColorButton(Sender).ColorValue));
    carregaConfiguracoes('ES');
  end
  else if (ntag = 33) then
  begin
    gravaParam('Escola Sabatina', 'Cor 3', ColorToString(TfmColorButton(Sender).ColorValue));
    carregaConfiguracoes('ES');
  end
  else if (ntag = 39) then
  begin
    gravaParam('Escola Sabatina', 'Cor Fundo', ColorToString(TfmColorButton(Sender).ColorValue));
    carregaConfiguracoes('ES');
  end
  else if (ntag = 4) then
  begin
    gravaParam('Sorteio', 'Cor', ColorToString(TfmColorButton(Sender).ColorValue));
    carregaConfiguracoes('SORTEIO');
  end
  else if (ntag = 49) then
  begin
    gravaParam('Sorteio', 'Cor Fundo', ColorToString(TfmColorButton(Sender).ColorValue));
    carregaConfiguracoes('SORTEIO');
  end
  else if (ntag = 5) then
  begin
    gravaParam('Cronometro', 'Cor', ColorToString(TfmColorButton(Sender).ColorValue));
    carregaConfiguracoes('CRONO');
  end
  else if (ntag = 59) then
  begin
    gravaParam('Cronometro', 'Cor Fundo', ColorToString(TfmColorButton(Sender).ColorValue));
    carregaConfiguracoes('CRONO');
  end
  else if (ntag = 6) then
  begin
    gravaParam('Sorteio Nomes', 'Cor', ColorToString(TfmColorButton(Sender).ColorValue));
    carregaConfiguracoes('SORTEIO_NOMES');
  end
  else if (ntag = 69) then
  begin
    gravaParam('Sorteio Nomes', 'Cor Fundo', ColorToString(TfmColorButton(Sender).ColorValue));
    carregaConfiguracoes('SORTEIO_NOMES');
  end
  else if (ntag = 7) then
  begin
    gravaParam('Painel Dinamico', 'Cor', ColorToString(TfmColorButton(Sender).ColorValue));
    carregaConfiguracoes('PAINELD');
  end
  else if (ntag = 79) then
  begin
    gravaParam('Painel Dinamico', 'Cor Fundo', ColorToString(TfmColorButton(Sender).ColorValue));
    carregaConfiguracoes('PAINELD');
  end
  else if (ntag = 9) then
  begin
    gravaParam('Relogio', 'Cor', ColorToString(TfmColorButton(Sender).ColorValue));
    carregaConfiguracoes('RELOGIO');
  end
  else if (ntag = 99) then
  begin
    gravaParam('Relogio', 'Cor Fundo', ColorToString(TfmColorButton(Sender).ColorValue));
    carregaConfiguracoes('RELOGIO');
  end;
end;

procedure TfmIndex.DBCtrlGridBibliaBuscaClick(Sender: TObject);
begin
  loadCol.Strings.Values['BIBLIA_BUSCA_INFO'] := DM.qrBIBLIA_BUSCA.FieldByName('DESC_PASSAGEM2').AsString;
  //versiculo da previa, para reencontra-lo ao trocar de versao
  loadCol.Strings.Values['BIBLIA_BUSCA_REF'] := DM.qrBIBLIA_BUSCA.FieldByName('LIVRO').AsString +
    ';' + DM.qrBIBLIA_BUSCA.FieldByName('CAPITULO').AsString + ';' +
    DM.qrBIBLIA_BUSCA.FieldByName('VERSICULO').AsString;
  lmdBibliaBuscaTxt.Caption := DM.qrBIBLIA_BUSCA.FieldByName('PASSAGEM').AsString;
  lmdBibliaBuscaInfo.Caption := DM.qrBIBLIA_BUSCA.FieldByName('DESC_PASSAGEM2').AsString;

  ajustaTexto('BIBLIA_BUSCA');
  copiaDadosTelaExtendida;

  if (fTransmitir.btServidor.ImageIndex <> 8) then
  begin
     fmIndex.gravaParamServer('BIBLIA', 'texto', lmdBibliaBuscaTxt.Caption);
     fmIndex.gravaParamServer('BIBLIA', 'info', lmdBibliaBuscaInfo.Caption);
  end;

  DBCtrlGridBibliaBusca.Refresh;
  DBCtrlGridBibliaBuscaPaintPanel(DBCtrlGridBibliaBusca,0, nil, Rect(1, 1, DBCtrlGridBibliaBusca.ClientWidth-2, DBCtrlGridBibliaBusca.ClientHeight-2));
end;

procedure TfmIndex.DBCtrlGridBibliaBuscaPaintPanel(
  DBCtrlGrid: TDBCardGrid; Index: Integer; Cnvs: TCanvas; ClRect: TRect);
var
  R: TRect;
begin
  try
    R:= Rect(1, 1, DBCtrlGrid.ClientWidth-2, DBCtrlGrid.ClientHeight-2);

    if (loadCol.Strings.Values['BIBLIA_BUSCA_INFO'] = DBCtrlGrid.DataSource.DataSet.FieldByName('DESC_PASSAGEM2').AsString) then
    begin
      txtBibliaBusca.Font.Color := $002E2E2E;
      txtBibliaBusca.Font.Color := $002E2E2E;
      txtBibliaBuscaPassagem.Font.Color := $002E2E2E;
      txtBibliaBuscaPassagem.Font.Color := $002E2E2E;
      DBCtrlGrid.Canvas.Brush.Color := clWhite;
    end
    else
    begin
      txtBibliaBusca.Font.Color := clWhite;
      txtBibliaBusca.Font.Color := clWhite;
      txtBibliaBuscaPassagem.Font.Color := clWhite;
      txtBibliaBuscaPassagem.Font.Color := clWhite;
      DBCtrlGrid.Canvas.Brush.Color := $00282828;
    end;

    DBCtrlGridBibliaBusca_pnl.Color := DBCtrlGrid.Canvas.Brush.Color;
//    DBCtrlGrid.Canvas.FillRect(R);
//    if DBCtrlGrid.PanelIndex = Index then
//      DBCtrlGrid.Canvas.DrawFocusRect(R);
  except
    //
  end;
end;

procedure TfmIndex.DBCtrlGridBibliaCapituloClick(Sender: TObject);
begin
  //Preenchimento de coluna: não representa capítulo, não responde ao clique
  if capituloEmBranco then
    Exit;

  if (loadCol.Strings.Values['BIBLIA_LIVRO'] = loadCol.Strings.Values['BIBLIA_P_LIVRO']) and
     (DBCtrlGridBibliaCapitulo.DataSource.DataSet.FieldByName('CAPITULO').AsString = loadCol.Strings.Values['BIBLIA_P_CAPITULO']) then
  begin
    loadCol.Strings.Values['BIBLIA_VERSICULO'] := loadCol.Strings.Values['BIBLIA_P_VERSICULO'];
  end
  else if (loadCol.Strings.Values['BIBLIA_CAPITULO'] <> DBCtrlGridBibliaCapitulo.DataSource.DataSet.FieldByName('CAPITULO').AsString) then
  begin
    loadCol.Strings.Values['BIBLIA_VERSICULO'] := '1';
  end;

  loadCol.Strings.Values['BIBLIA_CAPITULO'] := DBCtrlGridBibliaCapitulo.DataSource.DataSet.FieldByName('CAPITULO').AsString;
  if (loadCol.Strings.Values['BIBLIA_CAPITULO'] <> '') then
    busBibliaCapitulo.ItemIndex := StrToInt(loadCol.Strings.Values['BIBLIA_CAPITULO'])-1;
  DBCtrlGridBibliaCapitulo.Refresh;
  DBCtrlGridBibliaCapituloPaintPanel(DBCtrlGridBibliaCapitulo,StrToInt('0'+loadCol.Strings.Values['BIBLIA_CAPITULO']),nil,Rect(1, 1, DBCtrlGridBibliaCapitulo.ClientWidth-2, DBCtrlGridBibliaCapitulo.ClientHeight-2));

  carregaBiblia('VSC');
end;

procedure TfmIndex.DBCtrlGridBibliaCapituloPaintPanel(
  DBCtrlGrid: TDBCardGrid; Index: Integer; Cnvs: TCanvas; ClRect: TRect);
var
  R: TRect;
begin
  try
    R:= Rect(1, 1, DBCtrlGrid.ClientWidth-2, DBCtrlGrid.ClientHeight-2);

    if DBCtrlGrid.DataSource.DataSet.FieldByName('CAPITULO').IsNull then
    begin
      //Preenchimento de coluna: fica igual ao espaço livre da grade
      DBCtrlGrid.Canvas.Brush.Color := DBCtrlGrid.Color;
    end
    else if (StrToInt('0'+loadCol.Strings.Values['BIBLIA_CAPITULO']) = DBCtrlGrid.DataSource.DataSet.FieldByName('CAPITULO').AsInteger) then
    begin
      txtdbBibliaCapitulo.Font.Color := $002E2E2E;
      txtdbBibliaCapitulo.Font.Color := $002E2E2E;
      DBCtrlGrid.Canvas.Brush.Color := clWhite;
    end
    else
    begin
      txtdbBibliaCapitulo.Font.Color := clWhite;
      txtdbBibliaCapitulo.Font.Color := clWhite;
      DBCtrlGrid.Canvas.Brush.Color := $00000070;
    end;

    DBCtrlGridBibliaCapitulo_pnl.Color := DBCtrlGrid.Canvas.Brush.Color;
//    DBCtrlGrid.Canvas.FillRect(R);
//    if DBCtrlGrid.PanelIndex = Index then
//      DBCtrlGrid.Canvas.DrawFocusRect(R);
  except
    //
  end;
end;

procedure TfmIndex.DBCtrlGridBibliaHistoricoClick(Sender: TObject);
var
  key : Char;
  BIBLIA_VERSAO,BIBLIA_LIVRO,BIBLIA_CAPITULO,BIBLIA_VERSICULO: string;
begin
  BIBLIA_VERSAO := DBCtrlGridBibliaHistorico.DataSource.DataSet.FieldByName('VERSAO').AsString;
  BIBLIA_LIVRO := DBCtrlGridBibliaHistorico.DataSource.DataSet.FieldByName('LIVRO').AsString;
  BIBLIA_CAPITULO := DBCtrlGridBibliaHistorico.DataSource.DataSet.FieldByName('CAPITULO').AsString;
  BIBLIA_VERSICULO := DBCtrlGridBibliaHistorico.DataSource.DataSet.FieldByName('VERSICULO').AsString;

  if trim(BIBLIA_VERSAO) = '' then Exit;


  dblBibVersao.KeyValue := BIBLIA_VERSAO;
  { valor do proprio registro: nao ler de volta o combo (pode nao ter aplicado ainda) }
  loadCol.Strings.Values['BIBLIA_VERSAO'] := BIBLIA_VERSAO;

  DM.qrBIBLIA_LIVROS.Locate('ID',BIBLIA_LIVRO,[]);
  DBCtrlGridBibliaLivroClick(Sender);

  DM.qrBIBLIA_CAPITULOS.Locate('CAPITULO',BIBLIA_CAPITULO,[]);
  DBCtrlGridBibliaCapituloClick(Sender);

  busBibliaVersiculo.Text := BIBLIA_VERSICULO;
  key := Char(13);
  busBibliaVersiculoKeyPress(Sender,key);
  busBibliaVersiculo.Text := '';

  DBCtrlGridBibliaHistorico.Refresh;
  DBCtrlGridBibliaHistoricoPaintPanel(DBCtrlGridBibliaHistorico,0,nil,Rect(1, 1, DBCtrlGridBibliaHistorico.ClientWidth-2, DBCtrlGridBibliaHistorico.ClientHeight-2));
end;

procedure TfmIndex.DBCtrlGridBibliaHistoricoPaintPanel(
  DBCtrlGrid: TDBCardGrid; Index: Integer; Cnvs: TCanvas; ClRect: TRect);
var
  R: TRect;
begin
  try
    R:= Rect(1, 1, DBCtrlGrid.ClientWidth-2, DBCtrlGrid.ClientHeight-2);

    if (loadCol.Strings.Values['BIBLIA_P_VERSICULO'] = DBCtrlGrid.DataSource.DataSet.FieldByName('VERSICULO').AsString) and
       (StrToInt('0'+loadCol.Strings.Values['BIBLIA_P_CAPITULO']) = DBCtrlGrid.DataSource.DataSet.FieldByName('CAPITULO').AsInteger) and
       (StrToInt('0'+loadCol.Strings.Values['BIBLIA_P_LIVRO']) = DBCtrlGrid.DataSource.DataSet.FieldByName('LIVRO').AsInteger) and
       (loadCol.Strings.Values['BIBLIA_P_VERSAO'] = DBCtrlGrid.DataSource.DataSet.FieldByName('VERSAO').AsString) then
    begin
      txtBibliaHistorico.Font.Color := $002E2E2E;
      txtBibliaHistorico.Font.Color := $002E2E2E;
      txtBibliaHistoricoPassagem.Font.Color := $002E2E2E;
      txtBibliaHistoricoPassagem.Font.Color := $002E2E2E;
      DBCtrlGrid.Canvas.Brush.Color := clWhite;
    end
    else
    begin
      txtBibliaHistorico.Font.Color := clWhite;
      txtBibliaHistorico.Font.Color := clWhite;
      txtBibliaHistoricoPassagem.Font.Color := clWhite;
      txtBibliaHistoricoPassagem.Font.Color := clWhite;
      DBCtrlGrid.Canvas.Brush.Color := $002E2E2E;
    end;

    DBCtrlGridBibliaHistorico_pnl.Color := DBCtrlGrid.Canvas.Brush.Color;
//    DBCtrlGrid.Canvas.FillRect(R);
//    if DBCtrlGrid.PanelIndex = Index then
//      DBCtrlGrid.Canvas.DrawFocusRect(R);
  except
    //
  end;
end;

procedure TfmIndex.DBCtrlGridBibliaLivroClick(Sender: TObject);
begin
  //Preenchimento de coluna: não representa livro, não responde ao clique
  if livroEmBranco then
    Exit;

  if (DBCtrlGridBibliaLivro.DataSource.DataSet.FieldByName('ID').AsString = loadCol.Strings.Values['BIBLIA_P_LIVRO']) then
  begin
    loadCol.Strings.Values['BIBLIA_CAPITULO'] := loadCol.Strings.Values['BIBLIA_P_CAPITULO'];
    loadCol.Strings.Values['BIBLIA_VERSICULO'] := loadCol.Strings.Values['BIBLIA_P_VERSICULO'];
  end
  else if (loadCol.Strings.Values['BIBLIA_LIVRO'] <> DBCtrlGridBibliaLivro.DataSource.DataSet.FieldByName('ID').AsString) then
  begin
    loadCol.Strings.Values['BIBLIA_CAPITULO'] := '1';
    loadCol.Strings.Values['BIBLIA_VERSICULO'] := '1';
  end;

  loadCol.Strings.Values['BIBLIA_LIVRO'] := DBCtrlGridBibliaLivro.DataSource.DataSet.FieldByName('ID').AsString;
  loadCol.Strings.Values['BIBLIA_LIVRO_SIGLA'] := DBCtrlGridBibliaLivro.DataSource.DataSet.FieldByName('SIGLA').AsString;
  loadCol.Strings.Values['BIBLIA_LIVRO_NOME'] := DBCtrlGridBibliaLivro.DataSource.DataSet.FieldByName('LIVRO').AsString;
  busBibliaLivro.ItemIndex := StrToInt(loadCol.Strings.Values['BIBLIA_LIVRO'])-1;
  DBCtrlGridBibliaLivro.Refresh;
  DBCtrlGridBibliaLivroPaintPanel(DBCtrlGridBibliaLivro,StrToInt('0'+loadCol.Strings.Values['BIBLIA_LIVRO']),nil,Rect(1, 1,DBCtrlGridBibliaLivro.ClientWidth-2, DBCtrlGridBibliaLivro.ClientHeight-2));

  carregaBiblia('CAP');
  DM.qrBIBLIA_CAPITULOS.Locate('CAPITULO',loadCol.Strings.Values['BIBLIA_CAPITULO'],[]);
  DBCtrlGridBibliaCapituloClick(Sender);
end;

procedure TfmIndex.DBCtrlGridBibliaLivroPaintPanel(
  DBCtrlGrid: TDBCardGrid; Index: Integer; Cnvs: TCanvas; ClRect: TRect);
var
  R: TRect;
begin
  try
    R:= Rect(1, 1, DBCtrlGrid.ClientWidth-2, DBCtrlGrid.ClientHeight-2);

    txtdbBibliaLivroNm.Visible := (DBCtrlGrid.DataSource.DataSet.FieldByName('SIGLA_N').AsString <> '');

    if DBCtrlGrid.DataSource.DataSet.FieldByName('ID').IsNull then
    begin
      //Preenchimento de coluna: fica igual ao espaço livre da grade
      DBCtrlGrid.Canvas.Brush.Color := DBCtrlGrid.Color;
    end
    else if (StrToInt('0'+loadCol.Strings.Values['BIBLIA_LIVRO']) = DBCtrlGrid.DataSource.DataSet.FieldByName('ID').AsInteger) then
    begin
      txtdbBibliaLivroSg.Font.Color := $002E2E2E;
      txtdbBibliaLivroSg.Font.Color := $002E2E2E;
      txtdbBibliaLivro.Font.Color := $002E2E2E;
      txtdbBibliaLivro.Font.Color := $002E2E2E;
      txtdbBibliaLivroNm.Font.Color := $002E2E2E;
      txtdbBibliaLivroNm.Font.Color := $002E2E2E;
      DBCtrlGrid.Canvas.Brush.Color := clWhite;
    end
    else
    begin
      DBCtrlGrid.Canvas.Brush.Color := StringToColor(DBCtrlGrid.DataSource.DataSet.FieldByName('COR').AsString);

      txtdbBibliaLivroSg.Font.Color := clWhite;
      txtdbBibliaLivroSg.Font.Color := clWhite;
      txtdbBibliaLivro.Font.Color := clWhite;
      txtdbBibliaLivro.Font.Color := clWhite;
      txtdbBibliaLivroNm.Font.Color := clWhite;
      txtdbBibliaLivroNm.Font.Color := clWhite;
    end;

    DBCtrlGridBibliaLivro_pnl.Color := DBCtrlGrid.Canvas.Brush.Color;
//    DBCtrlGrid.Canvas.FillRect(R);
//    if DBCtrlGrid.PanelIndex = Index then
//      DBCtrlGrid.Canvas.DrawFocusRect(R);
  except
    //
  end;
end;

procedure TfmIndex.DBCtrlGridBibliaVersiculoClick(Sender: TObject);
begin
  loadCol.Strings.Values['BIBLIA_VERSICULO'] := DBCtrlGridBibliaVersiculo.DataSource.DataSet.FieldByName('VERSICULO').AsString;

  loadCol.Strings.Values['BIBLIA_P_VERSAO'] := loadCol.Strings.Values['BIBLIA_VERSAO'];
  loadCol.Strings.Values['BIBLIA_P_LIVRO'] := loadCol.Strings.Values['BIBLIA_LIVRO'];
  loadCol.Strings.Values['BIBLIA_P_LIVRO_SIGLA'] := loadCol.Strings.Values['BIBLIA_LIVRO_SIGLA'];
  loadCol.Strings.Values['BIBLIA_P_LIVRO_NOME'] := loadCol.Strings.Values['BIBLIA_LIVRO_NOME'];
  loadCol.Strings.Values['BIBLIA_P_CAPITULO'] := loadCol.Strings.Values['BIBLIA_CAPITULO'];
  loadCol.Strings.Values['BIBLIA_P_VERSICULO'] := loadCol.Strings.Values['BIBLIA_VERSICULO'];

  lmdBibliaTxt.Caption := '"'+removeTagsHTML(DBCtrlGridBibliaVersiculo.DataSource.DataSet.FieldByName('PASSAGEM_ORI').AsString)+'"';
  lmdBibliaInfo.Caption := loadCol.Strings.Values['BIBLIA_P_LIVRO_NOME']+' '+loadCol.Strings.Values['BIBLIA_P_CAPITULO']+':'+loadCol.Strings.Values['BIBLIA_P_VERSICULO']+' ('+loadCol.Strings.Values['BIBLIA_P_VERSAO']+')';
  if (fTransmitir.btServidor.ImageIndex <> 8) then
  begin
     fmIndex.gravaParamServer('BIBLIA', 'texto', lmdBibliaTxt.Caption);
     fmIndex.gravaParamServer('BIBLIA', 'info', lmdBibliaInfo.Caption);
  end;
  ajustaTexto('BIBLIA');
  copiaDadosTelaExtendida;

  gravaParam('Biblia', 'Versão',loadCol.Strings.Values['BIBLIA_P_VERSAO']);
  gravaParam('Biblia', 'Livro',loadCol.Strings.Values['BIBLIA_P_LIVRO']);
  gravaParam('Biblia', 'Livro Sigla',loadCol.Strings.Values['BIBLIA_P_LIVRO_SIGLA']);
  gravaParam('Biblia', 'Livro Nome',loadCol.Strings.Values['BIBLIA_P_LIVRO_NOME']);
  gravaParam('Biblia', 'Capitulo',loadCol.Strings.Values['BIBLIA_P_CAPITULO']);
  gravaParam('Biblia', 'Versiculo',loadCol.Strings.Values['BIBLIA_P_VERSICULO']);

  if (DM.cdsBIBLIA_HISTORICO.Locate('VERSAO;LIVRO;CAPITULO;VERSICULO', VarArrayOf([loadCol.Strings.Values['BIBLIA_P_VERSAO'],loadCol.Strings.Values['BIBLIA_P_LIVRO'],loadCol.Strings.Values['BIBLIA_P_CAPITULO'],loadCol.Strings.Values['BIBLIA_P_VERSICULO']]), [])) then
  begin
    DM.cdsBIBLIA_HISTORICO.Edit;
  end
  else
  begin
    DM.cdsBIBLIA_HISTORICO.Append;
    DM.cdsBIBLIA_HISTORICO.FieldByName('ID').Value := FormatDateTime('ddmmyyyyhhnnsszzz', Now);
    DM.cdsBIBLIA_HISTORICO.FieldByName('DATAHORA').Value := Now;
  end;
  DM.cdsBIBLIA_HISTORICO.FieldByName('VERSAO').Value := loadCol.Strings.Values['BIBLIA_P_VERSAO'];
  DM.cdsBIBLIA_HISTORICO.FieldByName('LIVRO').Value := loadCol.Strings.Values['BIBLIA_P_LIVRO'];
  DM.cdsBIBLIA_HISTORICO.FieldByName('CAPITULO').Value := loadCol.Strings.Values['BIBLIA_P_CAPITULO'];
  DM.cdsBIBLIA_HISTORICO.FieldByName('VERSICULO').Value := loadCol.Strings.Values['BIBLIA_P_VERSICULO'];
  DM.cdsBIBLIA_HISTORICO.FieldByName('PASSAGEM').Value := DBCtrlGridBibliaVersiculo.DataSource.DataSet.FieldByName('PASSAGEM_ORI').AsString;
  DM.cdsBIBLIA_HISTORICO.FieldByName('DESC_PASSAGEM').Value := loadCol.Strings.Values['BIBLIA_P_LIVRO_SIGLA']+'. '+loadCol.Strings.Values['BIBLIA_P_CAPITULO']+':'+loadCol.Strings.Values['BIBLIA_P_VERSICULO']+' ('+loadCol.Strings.Values['BIBLIA_P_VERSAO']+')';
  DM.cdsBIBLIA_HISTORICO.Post;


  DBCtrlGridBibliaVersiculo.Refresh;
  DBCtrlGridBibliaVersiculoPaintPanel(DBCtrlGridBibliaVersiculo,StrToInt('0'+primeiroIntervaloNum(loadCol.Strings.Values['BIBLIA_VERSICULO'])),nil,Rect(1, 1, DBCtrlGridBibliaVersiculo.ClientWidth-2, DBCtrlGridBibliaVersiculo.ClientHeight-2));
end;

procedure TfmIndex.DBCtrlGridBibliaVersiculoPaintPanel(
  DBCtrlGrid: TDBCardGrid; Index: Integer; Cnvs: TCanvas; ClRect: TRect);
var
  R: TRect;
begin
  try
    R:= Rect(1, 1, DBCtrlGrid.ClientWidth-2, DBCtrlGrid.ClientHeight-2);

    if (Pos(','+DBCtrlGrid.DataSource.DataSet.FieldByName('VERSICULO').AsString+',',','+loadCol.Strings.Values['BIBLIA_P_VERSICULO']+',') > 0) and
       (StrToInt('0'+loadCol.Strings.Values['BIBLIA_P_CAPITULO']) = DBCtrlGrid.DataSource.DataSet.FieldByName('CAPITULO').AsInteger) and
       (StrToInt('0'+loadCol.Strings.Values['BIBLIA_P_LIVRO']) = DBCtrlGrid.DataSource.DataSet.FieldByName('LIVRO').AsInteger) then
    begin
      txtdbBibliaVersiculo.Font.Color := $002E2E2E;
      txtdbBibliaVersiculo.Font.Color := $002E2E2E;
      txtdbBibliaVersiculoTxt.Font.Color := $002E2E2E;
      txtdbBibliaVersiculoTxt.Font.Color := $002E2E2E;
      DBCtrlGrid.Canvas.Brush.Color := clWhite;
    end
    else
    begin
      txtdbBibliaVersiculo.Font.Color := clWhite;
      txtdbBibliaVersiculo.Font.Color := clWhite;
      txtdbBibliaVersiculoTxt.Font.Color := clWhite;
      txtdbBibliaVersiculoTxt.Font.Color := clWhite;
      DBCtrlGrid.Canvas.Brush.Color := $00282828;
    end;

    DBCtrlGridBibliaVersiculo_pnl.Color := DBCtrlGrid.Canvas.Brush.Color;
//    DBCtrlGrid.Canvas.FillRect(R);
//    if DBCtrlGrid.PanelIndex = Index then
//      DBCtrlGrid.Canvas.DrawFocusRect(R);
  except
    //
  end;
end;

procedure TfmIndex.dbctrlMusicasClick(Sender: TObject);
var
  ntag: integer;
  QUERY: TSQLQuery;
  txt: string;
begin
  ntag := TComponent(Sender).tag;

  if (ntag < 10) then
  begin
    QUERY := DM.qrMUSICAS;
  end
  else if (ntag < 20) then
  begin
    ntag := ntag-10;
    QUERY := DM.qrMUSICAS_INFANTIS;
  end
  else
    QUERY := nil;

  if (QUERY.FieldByName('ID').AsString = '') then Exit;

  if (ntag = 4) then
    abreArquivoMusica(QUERY.FieldByName('ID').AsInteger,QUERY.FieldByName('ALBUM').AsString,QUERY.FieldByName('URL').AsString)
  else if (ntag = 5) then
  begin
    if (QUERY.FieldByName('URL_INSTRUMENTAL').AsString = '') then
    begin
//      application.MessageBox(PChar('Esta música não possui playback. Será aberto o áudio cantado!'), titulo, mb_ok + MB_ICONEXCLAMATION);
      application.MessageBox(PChar('Esta música não possui playback!'), titulo, mb_ok + MB_ICONEXCLAMATION);
//      abreArquivoMusica(QUERY.FieldByName('ID').AsInteger,QUERY.FieldByName('ALBUM').AsString,QUERY.FieldByName('URL').AsString)
    end
    else abreArquivoMusica(QUERY.FieldByName('ID').AsInteger,QUERY.FieldByName('ALBUM').AsString,QUERY.FieldByName('URL_INSTRUMENTAL').AsString);
  end
  else if (ntag = 6) then
    abreLetra(QUERY.FieldByName('ID').AsInteger)
  else
  begin
    { No Delphi a variavel local se chama "tag" e o "Tag = 2" era ela (Pascal
      nao diferencia maiusculas). No port ela virou ntag e o teste ficou lendo
      a Tag do form (0): o icone Slide Playback abria o slide cantado. }
    if (ntag = 2)
      then txt := 'PB'
      else txt := '';
    abreLetraMusica('BD',txt,QUERY.FieldByName('ID').AsInteger,(ntag < 3));
  end;
end;

procedure TfmIndex.fcOpcFonteChange(Sender: TObject);
var
  ntag: integer;
begin
  if carrega_opc then
    Exit;

  ntag := TComboBox(Sender).tag;
  if (ntag = 1) then
  begin
    gravaParam('Biblia', 'Fonte', TComboBox(Sender).Text);
    carregaConfiguracoes('BIBLIA');
  end
  else if (ntag = 2) then
  begin
    gravaParam('Busca Biblica', 'Fonte', TComboBox(Sender).Text);
    carregaConfiguracoes('BIBLIA_BUSCA');
  end
  else if (ntag = 3) then
  begin
    gravaParam('Escola Sabatina', 'Fonte', TComboBox(Sender).Text);
    carregaConfiguracoes('ES');
  end
  else if (ntag = 4) then
  begin
    gravaParam('Sorteio', 'Fonte', TComboBox(Sender).Text);
    carregaConfiguracoes('SORTEIO');
  end
  else if (ntag = 5) then
  begin
    gravaParam('Cronometro', 'Fonte', TComboBox(Sender).Text);
    carregaConfiguracoes('CRONO');
  end
  else if (ntag = 6) then
  begin
    gravaParam('Sorteio Nomes', 'Fonte', TComboBox(Sender).Text);
    carregaConfiguracoes('SORTEIO_NOMES');
  end
  else if (ntag = 7) then
  begin
    gravaParam('Painel Dinamico', 'Fonte', TComboBox(Sender).Text);
    carregaConfiguracoes('PAINELD');
  end
  else if (ntag = 9) then
  begin
    gravaParam('Relogio', 'Fonte', TComboBox(Sender).Text);
    carregaConfiguracoes('RELOGIO');
  end;
end;

procedure TfmIndex.fcTxtIChange(Sender: TObject);
var
  ntag: Integer;
  RichEdit:TMemo;
begin
  if AnotacaoRica(Sender) then
  begin
    if not FSincronizandoAnotacoes then
      TRAplicaFonte(FMemoRico, TComboBox(Sender).Text);
    Exit;
  end;

  ntag := TComboBox(Sender).Tag;
  RichEdit := TMemo(FindComponent('RichEdit'+inttostr(ntag)));
  { Port: reserva para widgetset sem QTextEdit; no Qt6 o AnotacaoRica acima ja aplicou a formatacao pelo uTextoRico }
end;

procedure TfmIndex.seOpcTamanhoChange(Sender: TObject);
var
  ntag: integer;
begin
 if carrega_opc then
    Exit;

  TComboBox(Sender).Text := Trim(TComboBox(Sender).Text);
  if Trim(TComboBox(Sender).Text) = '' then
    Exit;
  //if StrToInt(TComboBox(Sender).Text) < 10 then
  //  Exit;

  ntag := TComboBox(Sender).tag;
  if (ntag = 1) then
  begin
    gravaParam('Biblia', 'Tamanho', TComboBox(Sender).Text);
    carregaConfiguracoes('BIBLIA');
  end
  else if (ntag = 12) then
  begin
    gravaParam('Biblia', 'Tamanho Passagem', TComboBox(Sender).Text);
    carregaConfiguracoes('BIBLIA');
  end
  else if (ntag = 2) then
  begin
    gravaParam('Busca Biblica', 'Tamanho', TComboBox(Sender).Text);
    carregaConfiguracoes('BIBLIA_BUSCA');
  end
  else if (ntag = 22) then
  begin
    gravaParam('Busca Biblica', 'Tamanho Passagem', TComboBox(Sender).Text);
    carregaConfiguracoes('BIBLIA_BUSCA');
  end
  else if (ntag = 3) then
  begin
    gravaParam('Escola Sabatina', 'Tamanho', TComboBox(Sender).Text);
    carregaConfiguracoes('ES');
  end
  else if (ntag = 32) then
  begin
    gravaParam('Escola Sabatina', 'Tamanho 2', TComboBox(Sender).Text);
    carregaConfiguracoes('ES');
  end
  else if (ntag = 4) then
  begin
    gravaParam('Sorteio', 'Tamanho', FloatToStr(TSpinEdit(Sender).Value));
    carregaConfiguracoes('SORTEIO');
  end
  else if (ntag = 5) then
  begin
    gravaParam('Cronometro', 'Tamanho', TComboBox(Sender).Text);
    carregaConfiguracoes('CRONO');
  end
  else if (ntag = 6) then
  begin
    gravaParam('Sorteio Nomes', 'Tamanho', TComboBox(Sender).Text);
    carregaConfiguracoes('SORTEIO_NOMES');
  end
  else if (ntag = 7) then
  begin
    gravaParam('Painel Dinamico', 'Tamanho', TComboBox(Sender).Text);
    carregaConfiguracoes('PAINELD');
  end
  else if (ntag = 9) then
  begin
    gravaParam('Relogio', 'Tamanho', TComboBox(Sender).Text);
    carregaConfiguracoes('RELOGIO');
  end;
end;

procedure TfmIndex.seSorteioTempoChange(Sender: TObject);
begin
  gravaParam('Sorteio', 'TempoAnimacao', FloatToStr(seSorteioTempo.Value));
end;

procedure TfmIndex.seTxtITamanhoChange(Sender: TObject);
var
  ntag: Integer;
  RichEdit:TMemo;
begin
  if AnotacaoRica(Sender) then
  begin
    if not FSincronizandoAnotacoes then
      TRAplicaTamanho(FMemoRico, StrToIntDef(Trim(TComboBox(Sender).Text), 0));
    Exit;
  end;

  ntag := TComboBox(Sender).Tag;
  RichEdit := TMemo(FindComponent('RichEdit'+inttostr(ntag)));

  TComboBox(Sender).Text := Trim(TComboBox(Sender).Text);
  if Trim(TComboBox(Sender).Text) = '' then
    Exit;

  RichEdit.Font.Size := StrToInt(TComboBox(Sender).Text);
end;

function TfmIndex.ColorToHtml(DColor: TColor): string;
var
  tmpRGB: TColorRef;
begin
  tmpRGB := ColorToRGB(DColor);
  Result := Format('#%.2x%.2x%.2x', [GetRValue(tmpRGB), GetGValue(tmpRGB), GetBValue(tmpRGB)]);
end;

procedure TfmIndex.cgEscSBAudioClick(Sender: TObject);
begin
  if carrega_opc then
    Exit;

  if cgEscSBAudio.Checked[0] then
    gravaParam('Escola Sabatina', 'Abertura', '1')
  else
    gravaParam('Escola Sabatina', 'Abertura', '0');

  if cgEscSBAudio.Checked[1] then
    gravaParam('Escola Sabatina', '5 min.', '1')
  else
    gravaParam('Escola Sabatina', '5 min.', '0');

  if cgEscSBAudio.Checked[2] then
    gravaParam('Escola Sabatina', '1 min.', '1')
  else
    gravaParam('Escola Sabatina', '1 min.', '0');

end;

{ Opcoes > "Tema da interface": criado em runtime logo abaixo de "Adicionar
  efeito de esmaecimento nas telas" (mesma fonte e cor). A escolha e salva
  em interface.ja (uTema) e vale no proximo inicio; oferece reiniciar. }
procedure TfmIndex.CriaOpcaoTema;
var
  pnl: TPanel;
  lbl: TLabel;
begin
  pnl := TPanel.Create(Self);
  pnl.Parent := bsSkinPanel51.Parent;
  pnl.BevelOuter := bvNone;
  pnl.Caption := '';
  pnl.Height := 28;
  pnl.Align := alTop;
  pnl.Top := bsSkinPanel51.Top + bsSkinPanel51.Height; { logo abaixo }

  lbl := TLabel.Create(Self);
  lbl.Parent := pnl;
  lbl.Font.Assign(ckFadeForm.Font);
  lbl.Caption := 'Tema da interface:';
  lbl.Layout := tlCenter;
  lbl.AutoSize := False;
  lbl.SetBounds(ckFadeForm.Left, 0, 130, pnl.Height);

  FCbTema := TComboBox.Create(Self);
  FCbTema.Parent := pnl;
  FCbTema.Style := csDropDownList;
  FCbTema.Font.Assign(ckFadeForm.Font);
  FCbTema.SetBounds(lbl.Left + lbl.Width + 4, 2, 260, pnl.Height - 4);
  FCbTema.Items.Add('Padrão do LouvorJA');
  if KvantumDisponivel then
    FCbTema.Items.Add('Kvantum')
  else
    FCbTema.Items.Add('Kvantum (não instalado)');
  FCbTema.Items.Add('Tema do sistema');

  FCarregandoTema := True;
  try
    if LeTemaSalvo = TEMA_KVANTUM then
      FCbTema.ItemIndex := 1
    else if LeTemaSalvo = TEMA_SISTEMA then
      FCbTema.ItemIndex := 2
    else
      FCbTema.ItemIndex := 0;
  finally
    FCarregandoTema := False;
  end;
  FCbTema.OnChange := @CbTemaChange;
  { no Breeze o combo tem 32 px: o painel cresce so o que falta }
  PainelCresceComFilhos(pnl);
end;

{ Divisorias das Opcoes, como o TbsRibbonDivider do Delphi: entre as secoes,
  linha tracejada (3 px sim, 3 nao) com um realce claro embaixo; entre os
  campos de uma linha, um traco vertical no meio dos 15 px. Cor da pagina
  escurecida 10% (D9D9D9 sobre F1F1F1, como no Delphi), clareando no tema
  escuro. }
procedure TfmIndex.DivisoriaOpcoesPaint(Sender: TObject);
var
  pb: TPaintBox;
  c: TControl;
  fundo, linha: TColor;
  x, y: Integer;
begin
  pb := TPaintBox(Sender);
  { cor efetiva da pagina: o primeiro pai com cor propria }
  c := pb.Parent;
  while (c <> nil) and (c.Color = clDefault) do
    c := c.Parent;
  if c = nil then
    fundo := ColorToRGB(clBtnFace)
  else
    fundo := ColorToRGB(c.Color);
  if Lumi(fundo) > 128 then
    linha := MisturaCor(fundo, clBlack, 10)
  else
    linha := MisturaCor(fundo, clWhite, 15);
  if pb.Width > pb.Height then
  begin
    y := pb.Height div 2 - 1;
    x := 0;
    while x < pb.Width do
    begin
      pb.Canvas.Pen.Color := linha;
      pb.Canvas.Line(x, y, Min(x + 3, pb.Width), y);
      if Lumi(fundo) > 128 then
      begin
        pb.Canvas.Pen.Color := clWhite;
        pb.Canvas.Line(x, y + 1, Min(x + 3, pb.Width), y + 1);
      end;
      Inc(x, 6);
    end;
  end
  else
  begin
    pb.Canvas.Pen.Color := linha;
    x := pb.Width div 2;
    pb.Canvas.Line(x, 0, x, pb.Height);
  end;
end;

{ Opcoes > "Fundo personalizado": a linha de baixo (Cor Fundo, Imagem,
  Posicao) tem os 24 px do .dfm; no Breeze o combo "Posicao" tem 32 px e a
  base ficava cortada. A linha cresce so o que falta (nada no Fusion). }
{ A linha "Fundo personalizado" cresce se a caixa Posicao (mais alta com o
  estilo do Qt) nao couber nos 48 px do .dfm. Port: o OnResize da caixa chega
  no meio do realinhamento do LCL; mudar ali a altura da linha (e a rolagem,
  em AlturaLinhaOpcoes) embaralhava os paineis alTop das Opcoes com a pagina
  rolada. O ajuste vai para depois do realinhamento, uma vez so. }
procedure TfmIndex.posicaoFundoResize(Sender: TObject);
begin
  if FLinhaFundoNaFila or not ckSlideImgFormatPerso.Checked then Exit;
  FLinhaFundoNaFila := True;
  Application.QueueAsyncCall(@AjustaLinhaFundoAsync, 0);
end;

procedure TfmIndex.AjustaLinhaFundoAsync(Data: PtrInt);
begin
  FLinhaFundoNaFila := False;
  AjustaLinhaFundo;
end;

procedure TfmIndex.AjustaLinhaFundo;
var
  topo, h: Integer;
begin
  if not ckSlideImgFormatPerso.Checked then Exit;
  { altura final de uma vez: a caixa Posicao fica sob a linha da caixa de
    marcar (24 px), dentro de bsFormatSlideImgPerso2 }
  topo := ckSlideImgFormatPerso.Height;
  h := topo + posicaoFundo.Top + posicaoFundo.Height + 2;
  if h < 48 then h := 48;
  AlturaLinhaOpcoes(bsFormatSlImgPerso, h);
end;

{ Altura de uma linha das Opcoes (Retorno, cores e tamanhos, fundo). Com o
  ScrollBox2 rolado, o LCL realinhava os paineis alTop fora de ordem e abria
  um vao do tamanho da rolagem acima da linha (ex.: rolado 400 px, marcar
  "Abrir Tela de Retorno" deixava 400 px vazios abaixo do Operador). A
  altura muda com a rolagem no inicio, que volta em seguida. }
procedure TfmIndex.AlturaLinhaOpcoes(pnl: TControl; h: Integer);
{$IFNDEF MSWINDOWS}
var
  i, dx, dy: Integer;
  c: TControl;
{$ENDIF}
begin
  if pnl.Height = h then Exit;
  pnl.Height := h;
  { Port (Qt6): o LCL guarda o Top logico das linhas e o Qt rola as janelas
    filhas fisicamente (viewport.scroll); no realinhamento, o SetBounds do
    widgetset desconta o valor da barra do Qt, que nao acompanha a rolagem
    do TScrollBox. Com a pagina rolada as linhas realinhadas iam para o
    lugar errado (vao do tamanho da rolagem; ao marcar "Fundo
    personalizado", a secao inteira embaralhada, so voltando ao reabrir o
    programa). Aqui cada linha vai para onde a rolagem a deixaria: Top
    logico menos a posicao da barra do LCL. }
  {$IFNDEF MSWINDOWS}
  if not ScrollBox2.HandleAllocated then Exit;
  dx := ScrollBox2.HorzScrollBar.Position;
  dy := ScrollBox2.VertScrollBar.Position;
  if (dx = 0) and (dy = 0) then Exit;
  for i := 0 to ScrollBox2.ControlCount - 1 do
  begin
    c := ScrollBox2.Controls[i];
    if (c is TWinControl) and TWinControl(c).HandleAllocated then
      TQtWidget(TWinControl(c).Handle).move(c.Left - dx, c.Top - dy);
  end;
  {$ENDIF}
end;

procedure TfmIndex.CbTemaChange(Sender: TObject);
var
  novo: string;
begin
  if FCarregandoTema then Exit;

  case FCbTema.ItemIndex of
    1: novo := TEMA_KVANTUM;
    2: novo := TEMA_SISTEMA;
  else
    novo := TEMA_PADRAO;
  end;

  if (novo = TEMA_KVANTUM) and not KvantumDisponivel then
  begin
    Application.MessageBox(PChar('O Kvantum não está instalado para o Qt 6 ' +
      'neste sistema (pacote kvantum / plugin libkvantum.so). O LouvorJA ' +
      'continuará usando o tema padrão.'), TITULO, MB_OK + MB_ICONWARNING);
    FCarregandoTema := True;
    FCbTema.ItemIndex := 0;
    FCarregandoTema := False;
    novo := TEMA_PADRAO;
  end;

  if novo = LeTemaSalvo then Exit;
  GravaTema(novo);

  { ja e o tema em uso (ex.: voltou atras antes de reiniciar) }
  if novo = TemaAtivo then Exit;

  if PerguntaSimNao('O novo tema será aplicado quando o LouvorJA for ' +
    'reiniciado. Deseja reiniciar agora?', TITULO) then
    RestartApplication;
end;

procedure TfmIndex.ckFadeFormClick(Sender: TObject);
begin
  if ckFadeForm.Checked then
    gravaParam('Config', 'FadeForm', '1')
  else
    gravaParam('Config', 'FadeForm', '0');
end;

procedure TfmIndex.ckFundoTransparenteClick(Sender: TObject);
begin
  if ckFundoTransparente.Checked then
    gravaParam('Musicas', 'FundoTelaTransparente', '1')
  else
    gravaParam('Musicas', 'FundoTelaTransparente', '0');
  bsFormatSlideImgPerso2.Visible := (not ckFundoTransparente.Checked);
end;

procedure TfmIndex.ckgColetaneasClick(Sender: TObject);
begin
  if carrega_opc then exit;
  txtBuscaChange(Sender);

  if ckgColetaneas.Checked[0] then
    gravaParam('Busca', 'Baixadas', '1')
  else
    gravaParam('Busca', 'Baixadas', '0');

  if ckgColetaneas.Checked[1] then
    gravaParam('Busca', 'Web', '1')
  else
    gravaParam('Busca', 'Web', '0');

  if ckgColetaneas.Checked[2] then
    gravaParam('Busca', 'Personalizadas', '1')
  else
    gravaParam('Busca', 'Personalizadas', '0');
end;

procedure TfmIndex.ckgColetaneasItemClick(Sender: TObject; Index: Integer);
begin
  FColetItemIndex := Index;
  ckgColetaneasClick(Sender);
end;

procedure TfmIndex.ckgFiltrosItemClick(Sender: TObject; Index: Integer);
begin
  ckgFiltrosClick(Sender);
end;

procedure TfmIndex.ckgFiltrosClick(Sender: TObject);
begin
  if carrega_opc then exit;
  txtBuscaChange(Sender);

  if ckgFiltros.Checked[0] then
    gravaParam('Busca', 'Filtro 1', '1')
  else
    gravaParam('Busca', 'Filtro 1', '0');

  if ckgFiltros.Checked[1] then
    gravaParam('Busca', 'Filtro 2', '1')
  else
    gravaParam('Busca', 'Filtro 2', '0');

  if ckgFiltros.Checked[2] then
    gravaParam('Busca', 'Filtro 3', '1')
  else
    gravaParam('Busca', 'Filtro 3', '0');

end;

procedure TfmIndex.ckLivros2ClickCheck(Sender: TObject);
var
  i: Integer;
begin
  for i := 0 to ckLivros2.Items.Count - 1 do
    ckLivros.Checked[i] := ckLivros2.checked[i];
end;

procedure TfmIndex.ckLivrosClickCheck(Sender: TObject);
var
  i: Integer;
begin
  for i := 0 to ckLivros.Items.Count - 1 do
    ckLivros2.Checked[i] := ckLivros.checked[i];
end;

procedure TfmIndex.btOpcFileNameEditEnter(Sender: TObject);
var
  btOpcFileNameEditInfo: TFileNameEdit;
begin
  if carrega_opc then
    Exit;

  btOpcFileNameEditInfo := TFileNameEdit(FindComponent(TFileNameEdit(Sender).Name + 'Info'));
  TFileNameEdit(Sender).Text := verificaURL(TFileNameEdit(Sender).Text, btOpcFileNameEditInfo, true);
end;

procedure TfmIndex.btOpcFileNameEditExit(Sender: TObject);
var
  ntag: integer;
  btOpcFileNameEditInfo: TFileNameEdit;
begin
  if carrega_opc then
    Exit;

  btOpcFileNameEditInfo := TFileNameEdit(FindComponent(TFileNameEdit(Sender).Name + 'Info'));
  TFileNameEdit(Sender).Text := StringReplace(TFileNameEdit(Sender).Text, '|', '', [rfIgnoreCase, rfReplaceAll]);
  TFileNameEdit(Sender).Text := verificaURL(TFileNameEdit(Sender).Text, btOpcFileNameEditInfo, false);

  ntag := TFileNameEdit(Sender).tag;
  if (ntag = 1) then
  begin
    if (TFileNameEdit(Sender).Text = '') then
    begin
      apagaParam('Biblia', 'Imagem Fundo');
      apagaParam('Biblia', 'Imagem Fundo - UrlInfo');
    end
    else
    begin
      gravaParam('Biblia', 'Imagem Fundo', TFileNameEdit(Sender).Text);
      gravaParam('Biblia', 'Imagem Fundo - UrlInfo', btOpcFileNameEditInfo.Text);
    end;
    carregaConfiguracoes('BIBLIA');
  end
  else if (ntag = 2) then
  begin
    if (TFileNameEdit(Sender).Text = '') then
    begin
      apagaParam('Busca Biblica', 'Imagem Fundo');
      apagaParam('Busca Biblica', 'Imagem Fundo - UrlInfo');
    end
    else
    begin
      gravaParam('Busca Biblica', 'Imagem Fundo', TFileNameEdit(Sender).Text);
      gravaParam('Busca Biblica', 'Imagem Fundo - UrlInfo', btOpcFileNameEditInfo.Text);
    end;
    carregaConfiguracoes('BIBLIA_BUSCA');
  end
  else if (ntag = 3) then
  begin
    if (TFileNameEdit(Sender).Text = '') then
    begin
      apagaParam('Escola Sabatina', 'Imagem Fundo');
      apagaParam('Escola Sabatina', 'Imagem Fundo - UrlInfo');
    end
    else
    begin
      gravaParam('Escola Sabatina', 'Imagem Fundo', TFileNameEdit(Sender).Text);
      gravaParam('Escola Sabatina', 'Imagem Fundo - UrlInfo', btOpcFileNameEditInfo.Text);
    end;
    carregaConfiguracoes('ES');
  end
  else if (ntag = 4) then
  begin
    if (TFileNameEdit(Sender).Text = '') then
    begin
      apagaParam('Sorteio', 'Imagem Fundo');
      apagaParam('Sorteio', 'Imagem Fundo - UrlInfo');
    end
    else
    begin
      gravaParam('Sorteio', 'Imagem Fundo', TFileNameEdit(Sender).Text);
      gravaParam('Sorteio', 'Imagem Fundo - UrlInfo', btOpcFileNameEditInfo.Text);
    end;
    carregaConfiguracoes('SORTEIO');
  end
  else if (ntag = 5) then
  begin
    if (TFileNameEdit(Sender).Text = '') then
    begin
      apagaParam('Cronometro', 'Imagem Fundo');
      apagaParam('Cronometro', 'Imagem Fundo - UrlInfo');
    end
    else
    begin
      gravaParam('Cronometro', 'Imagem Fundo', TFileNameEdit(Sender).Text);
      gravaParam('Cronometro', 'Imagem Fundo - UrlInfo', btOpcFileNameEditInfo.Text);
    end;
    carregaConfiguracoes('CRONO');
  end
  else if (ntag = 6) then
  begin
    if (TFileNameEdit(Sender).Text = '') then
    begin
      apagaParam('Sorteio Nomes', 'Imagem Fundo');
      apagaParam('Sorteio Nomes', 'Imagem Fundo - UrlInfo');
    end
    else
    begin
      gravaParam('Sorteio Nomes', 'Imagem Fundo', TFileNameEdit(Sender).Text);
      gravaParam('Sorteio Nomes', 'Imagem Fundo - UrlInfo', btOpcFileNameEditInfo.Text);
    end;
    carregaConfiguracoes('SORTEIO_NOMES');
  end
  else if (ntag = 7) then
  begin
    if (TFileNameEdit(Sender).Text = '') then
    begin
      apagaParam('Painel Dinamico', 'Imagem Fundo');
      apagaParam('Painel Dinamico', 'Imagem Fundo - UrlInfo');
    end
    else
    begin
      gravaParam('Painel Dinamico', 'Imagem Fundo', TFileNameEdit(Sender).Text);
      gravaParam('Painel Dinamico', 'Imagem Fundo - UrlInfo', btOpcFileNameEditInfo.Text);
    end;
    carregaConfiguracoes('PAINELD');
  end
  else if (ntag = 9) then
  begin
    if (TFileNameEdit(Sender).Text = '') then
    begin
      apagaParam('Relogio', 'Imagem Fundo');
      apagaParam('Relogio', 'Imagem Fundo - UrlInfo');
    end
    else
    begin
      gravaParam('Relogio', 'Imagem Fundo', TFileNameEdit(Sender).Text);
      gravaParam('Relogio', 'Imagem Fundo - UrlInfo', btOpcFileNameEditInfo.Text);
    end;
    carregaConfiguracoes('RELOGIO');
  end;

  copiaDadosTelaExtendida();
end;

procedure TfmIndex.txtCapaColet2Enter(Sender: TObject);
begin
  txtCapaColet2.Text := verificaURL(txtCapaColet2.Text, txtImgInfoColet2, true);
end;

procedure TfmIndex.txtCapaColet2Exit(Sender: TObject);
begin
  txtCapaColet2.Text := verificaURL(txtCapaColet2.Text, txtImgInfoColet2);
end;

procedure TfmIndex.txtCapaColetEnter(Sender: TObject);
begin
  txtCapaColet.Text := verificaURL(txtCapaColet.Text, txtImgInfoColet, true);
end;

procedure TfmIndex.txtCapaColetExit(Sender: TObject);
begin
  txtCapaColet.Text := verificaURL(txtCapaColet.Text, txtImgInfoColet);
end;

function TfmIndex.HtmlToColor(aColor: string): String;
begin
  aColor := StringReplace(aColor,'#', '', [rfIgnoreCase, rfReplaceAll]);
  if (aColor <> '')
    then Result := '$0' + Copy(aColor, 5, 2) + Copy(aColor, 3, 2) + Copy(aColor, 1, 2)
    else Result := '';
end;

procedure TfmIndex.identifica_monitores(Sender: TObject);
var
  form: TfIdentificaMonitores;
  qtd_monitores: integer;
  i: Integer;
begin
  carrega_monitores();
  monitores();
  qtd_monitores := Screen.MonitorCount;

  for i := 0 to qtd_monitores-1 do
  begin
    if i > Screen.MonitorCount-1
      then Continue;

    form := TfIdentificaMonitores.Create(Self);
    CombosNaAlturaDoEstilo(form);
    form.Show;
    form.Top := monitorInfo(i).Top;
    form.Left := monitorInfo(i).Left;
    form.rotulo.Caption := IntToStr(i+1);
    form.detalhes.Caption := IntToStr(monitorInfo(i).Width) + ' x ' + IntToStr(monitorInfo(i).Height);
    form.FormStyle := fsStayOnTop;
  end;
end;

//Importa a liturgia inteira de um arquivo no formato de troca, na linha
//"Arquivo de Liturgia" do Importar/Exportar Dados.
//
//O arquivo importado e gravado como liturgia.json, que e exatamente o que o
//usuario conseguiria colando o arquivo em %APPDATA%\LouvorJA na mao -- e o
//mesmo formato, de proposito. Por isso aqui e copia, nao conversao.
{ ===== Guia Avulsa e pacotes .llja (port do PR #47 do Delphi) ===== }

//Dia que esta aberto na tela de liturgia (1 = domingo, 8 = Avulsa).
function TfmIndex.diaLiturgiaAberto: Integer;
begin
  Result := StrToIntDef(loadCol.Strings.Values['LITURGIA:SEMANA'], DayOfWeek(Now));

  if (Result < PRIMEIRO_DIA) or (Result > ULTIMO_DIA) then
    Result := DayOfWeek(Now);
end;

//Onde o .llja importado fica GUARDADO -- permanente, uma liturgia por vez.
//Port: no dir_dados (~/.local/share/LouvorJA no Linux), que e gravavel; o
//Delphi usava config\, ao lado do exe, que no Linux pode ser so leitura.
function TfmIndex.pastaLiturgiasLlja: string;
begin
  Result := IncludeTrailingPathDelimiter(dir_dados + 'liturgias');
end;

function TfmIndex.caminhoLljaAvulsa: string;
begin
  Result := pastaLiturgiasLlja + 'avulsa.llja';
end;

//Onde os arquivos do pacote sao extraidos: DESCARTAVEL, no dir_temp, que o
//programa apaga ao fechar. O caminho e fixo de proposito -- os itens da
//Avulsa guardam caminho absoluto para ca, e a extracao refeita tem de cair
//exatamente no mesmo lugar.
function TfmIndex.pastaExtracaoAvulsa: string;
begin
  Result := IncludeTrailingPathDelimiter(
              IncludeTrailingPathDelimiter(dir_temp + 'liturgia') + 'avulsa');
end;

//Arquivos (so arquivos, sem subpastas) de uma pasta, com caminho completo.
//Substitui o TDirectory.GetFiles do Delphi.
function arquivosDaPasta(const pasta: string): TStringList;
var
  sr: TSearchRec;
  base: string;
begin
  Result := TStringList.Create;
  base := IncludeTrailingPathDelimiter(pasta);

  if FindFirst(base + AllFilesMask, faAnyFile, sr) = 0 then
  try
    repeat
      if (sr.Attr and faDirectory) = 0 then
        Result.Add(base + sr.Name);
    until FindNext(sr) <> 0;
  finally
    FindClose(sr);
  end;
end;

//Apaga uma pasta inteira (substitui o TDirectory.Delete recursivo).
procedure apagaPastaInteira(const pasta: string);
var
  sr: TSearchRec;
  base: string;
begin
  base := IncludeTrailingPathDelimiter(pasta);

  if FindFirst(base + AllFilesMask, faAnyFile, sr) = 0 then
  try
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;

      if ((sr.Attr and faDirectory) <> 0) and ((sr.Attr and faSymLink) = 0) then
        apagaPastaInteira(base + sr.Name)
      else
        DeleteFile(base + sr.Name);
    until FindNext(sr) <> 0;
  finally
    FindClose(sr);
  end;

  RemoveDir(ExcludeTrailingPathDelimiter(base));
end;

procedure TfmIndex.limpaExtracaoAvulsa;
begin
  //A guarda existe porque apagar recursivo com o caminho errado seria
  //estrago grande: so apaga dentro do dir_temp. Comparacao sensivel a
  //maiusculas fora do Windows, onde o sistema de arquivos tambem e.
  if (Trim(dir_temp) = '') or
     ({$IFDEF MSWINDOWS}Pos(LowerCase(dir_temp), LowerCase(pastaExtracaoAvulsa))
      {$ELSE}Pos(dir_temp, pastaExtracaoAvulsa){$ENDIF} <> 1) then
    Exit;

  if not DirectoryExists(pastaExtracaoAvulsa) then
    Exit;

  try
    apagaPastaInteira(pastaExtracaoAvulsa);
  except
    on E: Exception do
      gravaLog('limpaExtracaoAvulsa: ' + E.ClassName + ' - ' + E.Message);
  end;
end;

//Onde o seletor de arquivo da liturgia deve abrir. Na guia Avulsa, na pasta
//dos arquivos do pacote: e de la que o usuario tira o que ja veio dentro do
//.llja -- inclusive para recuperar item apagado sem querer, ja que o arquivo
//so sai do pacote no carregamento. Vazio deixa o openDialog decidir.
function TfmIndex.pastaInicialSeletorLiturgia: string;
begin
  Result := '';

  if (diaLiturgiaAberto = DIA_AVULSA) and
     DirectoryExists(pastaArquivosAvulsa) then
    Result := pastaArquivosAvulsa;
end;

//A guia Avulsa mora dentro do .llja. Serve ao fmLiturgia, que precisa saber
//disso para nao oferecer o que nao cabe num pacote de arquivos.
function TfmIndex.liturgiaAvulsaAberta: Boolean;
begin
  Result := (diaLiturgiaAberto = DIA_AVULSA);
end;

//Pasta onde os arquivos do pacote ficam depois de extraidos.
function TfmIndex.pastaArquivosAvulsa: string;
begin
  Result := IncludeTrailingPathDelimiter(
              pastaExtracaoAvulsa + PASTA_ARQUIVOS_LLJA);
end;

//Qual pacote a guia Avulsa esta mostrando: o aberto de fora nesta sessao,
//se houver, senao o guardado. O da sessao ocupa a guia NO LUGAR do guardado
//sem tocar nele, entao fechar o programa traz o guardado de volta.
function TfmIndex.pacoteAvulsaAtivo: string;
begin
  if (lljaSessao <> '')
    then Result := lljaSessao
    else Result := caminhoLljaAvulsa;
end;

//A guia Avulsa tem conteudo? (oficial, a67390e)
//
//Conta ITEM, e so. A anotacao do dia mora num .rtf proprio no dir_dados,
//fora da liturgia e fora do pacote: o limpaDiaAvulsa nao a toca.
function TfmIndex.avulsaTemConteudo: Boolean;
begin
  Result := Trim(lerParam('Geral', IntToStr(DIA_AVULSA), '',
                          arq_liturgia)) <> '';
end;

//Esvazia a guia Avulsa. Sem pacote nenhum ela nao tem o que mostrar, e
//sobra do que foi aberto na execucao anterior seria mentira.
procedure TfmIndex.limpaDiaAvulsa;
var
  ids: TStringList;
  i: Integer;
begin
  ids := TStringList.Create;
  try
    ids.Delimiter := ';';
    ids.StrictDelimiter := True;
    ids.DelimitedText := lerParam('Geral', IntToStr(DIA_AVULSA), '', arq_liturgia);

    for i := 0 to ids.Count - 1 do
      if (Trim(ids[i]) <> '') then
        apagaParam(Trim(ids[i]), '', arq_liturgia);
  finally
    ids.Free;
  end;

  if (lerParam('Geral', IntToStr(DIA_AVULSA), '', arq_liturgia) <> '') then
    gravaParam('Geral', IntToStr(DIA_AVULSA), '', arq_liturgia);
end;

//Abre um pacote e poe o conteudo dele na guia Avulsa.
//
//sessao = True quando veio de fora (duplo clique no gerenciador de
//arquivos): o pacote e copiado para o dir_temp e o guardado fica intocado.
//False quando o usuario importou: ai o guardado e que e substituido.
procedure TfmIndex.carregaPacoteAvulsa(const origem: string; sessao: Boolean);
var
  alvo, texto, novoDir, nomeNaPasta: string;
  col: TColecaoTroca;
  lit: TLiturgiaTroca;
  it: TItemTroca;
  doc: TMemIniFile;
  usados, extraidos: TStringList;
  i: Integer;
  sobrou: Boolean;
  prog: TProgressoLongo;
begin
  if sessao
    then alvo := IncludeTrailingPathDelimiter(dir_temp + 'liturgia') + 'sessao.llja'
    else alvo := caminhoLljaAvulsa;

  if not ForceDirectories(ExtractFilePath(alvo)) then
    raise Exception.Create('Não foi possível criar a pasta ' +
                           ExtractFilePath(alvo));

  if (ExpandFileName(origem) <> ExpandFileName(alvo)) then
    if not CopyFile(PChar(origem), PChar(alvo), False) then
      raise Exception.Create('Não foi possível guardar o arquivo de liturgia!');

  if sessao
    then lljaSessao := alvo
    else lljaSessao := '';

  limpaExtracaoAvulsa;

  //A janela de progresso so aparece se o pacote for grande -- quem decide e o
  //proprio TProgressoLongo, pelo total em bytes. Para pacote pequeno isto e
  //criar e liberar um objeto sem tela nenhuma.
  prog := TProgressoLongo.Create('Abrindo a liturgia avulsa...');
  try
    texto := abreLlja(alvo, pastaExtracaoAvulsa, @prog.anda);
  finally
    prog.Free;
  end;
  col := leJsonTroca(texto);
  try
    if (col.liturgias.Count = 0) then
      raise Exception.Create('Este arquivo não tem nenhuma liturgia!');

    lit := col.liturgia(0);
    usados := TStringList.Create;
    try
      usados.CaseSensitive := {$IFDEF MSWINDOWS}False{$ELSE}True{$ENDIF};

      //O L nao sai do pacote: vira caminho absoluto e o item volta a ser um
      //arquivo comum, que a reproducao ja sabe tocar.
      for i := 0 to lit.itens.Count - 1 do
      begin
        it := lit.item(i);

        if not SameText(it.valor('dir_info'), DIR_INFO_LOCAL) then
        begin
          //PERDA (oficial, 148debf): item que NAO vem como 'L' tambem pode
          //apontar para dentro da pasta extraida -- pacote gravado por versao
          //antiga traz o caminho absoluto do dir_temp com dir_info 'E'. Sem
          //contar esse nome em usados, a faxina logo abaixo apaga o arquivo
          //que o item usa e o pacote e regravado sem ele.
          //
          //A forma do item se conserta sozinha na regravacao, que converte
          //de volta para 'L' pelo nomeDentroDaPasta. Aqui basta nao apagar.
          nomeNaPasta := nomeDentroDaPasta(
                           caminhoAbsolutoItemLiturgia(it.valor('dir'),
                                                       it.valor('dir_info')),
                           pastaArquivosAvulsa);

          if (nomeNaPasta <> '') then
            usados.Add(nomeNaPasta);

          Continue;
        end;

        novoDir := resolveDirDoPacote(pastaExtracaoAvulsa, it.valor('dir'));

        if (novoDir = '') then
        begin
          //Caminho que escapa da pasta: o item perde o arquivo, de proposito.
          it.poe('tipo', 'anotacao');
          it.poe('subitem', 'Arquivo recusado por caminho inválido');
          it.poe('dir', '');
          it.poe('dir_info', '');
          Continue;
        end;

        it.poe('dir', novoDir);
        it.poe('dir_info', 'E');
        it.poe('subitem', 'Arquivo ' + ExtractFileName(novoDir));
        usados.Add(ExtractFileName(novoDir));
      end;

      doc := abreIniLiturgia;
      try
        lit.aplicaEm(doc, DIA_AVULSA);
        if (doc is TLiturgiaArq)
          then gravaLiturgiaJson(TLiturgiaArq(doc))
          else doc.UpdateFile;
      finally
        doc.Free;
      end;

      //Faxina: arquivo que nenhum item do manifesto usa sai. SO aqui, no
      //carregamento de verdade -- apagar item na guia nao tira o arquivo do
      //pacote, para dar chance de recuperar pelo seletor na mesma sessao.
      sobrou := False;

      if DirectoryExists(pastaArquivosAvulsa) then
      begin
        extraidos := arquivosDaPasta(pastaArquivosAvulsa);
        try
          for i := 0 to extraidos.Count - 1 do
            if (usados.IndexOf(ExtractFileName(extraidos[i])) < 0) then
            begin
              DeleteFile(extraidos[i]);
              sobrou := True;
            end;
        finally
          extraidos.Free;
        end;
      end;

      //O pacote so e regravado quando havia mesmo o que tirar.
      if sobrou then
        sincronizaAvulsaNoPacote;
    finally
      usados.Free;
    end;
  finally
    col.Free;
  end;
end;

//Pede a regravacao do pacote, sem fazer nada agora.
//
//Uma acao da tela grava a liturgia mais de uma vez: incluir grava as chaves
//do item e SO DEPOIS poe o id na ordem do [Geral]; apagar apaga a secao e SO
//DEPOIS tira o id da ordem. Entre as duas gravacoes o arquivo esta
//inconsistente, e regravar o pacote ali gerava item fantasma.
//
//Port: o Delphi postava WM_SINCRONIZA_AVULSA; aqui e QueueAsyncCall, que e o
//equivalente do LCL e funciona igual em X11, Wayland e Windows. As gravacoes
//de uma acao viram UM pedido, atendido quando a acao inteira acabou.
procedure TfmIndex.pedeSincronizaAvulsa;
begin
  if avulsaPendente or sincronizandoAvulsa then
    Exit;

  //Sem pacote carregado nesta sessao nao ha o que sincronizar: evita
  //enfileirar a toa a cada gravacao de outro dia. A excecao e a Avulsa com
  //itens e sem .llja nenhum, que a sincronizacao cria (oficial, a67390e).
  if not DirectoryExists(pastaExtracaoAvulsa) and
     (FileExists(pacoteAvulsaAtivo) or not avulsaTemConteudo) then
    Exit;

  avulsaPendente := True;
  Application.QueueAsyncCall(@SincronizaAvulsaAsync, 0);
end;

procedure TfmIndex.SincronizaAvulsaAsync(Data: PtrInt);
begin
  if not avulsaPendente then
    Exit;

  avulsaPendente := False;
  sincronizaAvulsaNoPacote;
end;

//Atende um pedido pendente antes de o programa fechar e levar o dir_temp
//com ele. Sem isto a ultima mexida na Avulsa nao chegaria ao pacote, e o
//carregamento seguinte a desfaria.
procedure TfmIndex.encerraSincronizaAvulsa;
begin
  Application.RemoveAsyncCalls(Self);

  if not avulsaPendente then
  begin
    //Nada pendente, mas o arquivo pode ter sido EDITADO na pasta (oficial,
    //4a4a7f1): quem abre o .pptx da Avulsa, edita e salva nao mexe na
    //liturgia, entao ninguem pediu a regravacao -- e o RecursiveDelete do
    //dir_temp roda em seguida, levando a edicao com ele. Esta e a ultima
    //hora de guardar; a pergunta e barata (so compara tamanhos).
    try
      if FileExists(pacoteAvulsaAtivo) and
         pastaDifereDoPacote(pacoteAvulsaAtivo, pastaExtracaoAvulsa) then
        sincronizaAvulsaNoPacote(False);
    except
      on E: Exception do
        gravaLog('encerraSincronizaAvulsa: ' + E.ClassName + ' - ' +
                 E.Message);
    end;

    Exit;
  end;

  avulsaPendente := False;

  //Sem repintar: isto roda no FormDestroy, onde mexer nos paineis da
  //liturgia seria tocar em controle que ja esta sendo destruido.
  sincronizaAvulsaNoPacote(False);
end;

//Regrava o pacote a partir do que esta na guia Avulsa, que e o que torna o
//.llja a fonte dela de verdade.
//
//Arquivo que o usuario apontou de fora e COPIADO para dentro do pacote e o
//item passa a apontar para a copia extraida -- assim ele continua tocando
//agora, sem reabrir nada, e existe na outra maquina.
procedure TfmIndex.sincronizaAvulsaNoPacote(atualizaTela: Boolean = True);
var
  doc: TMemIniFile;
  lit: TLiturgiaTroca;
  it: TItemTroca;
  nomes, origens, jaUsados, redesenha, extraidos, faltando: TStringList;
  i: Integer;
  absoluto, nome, destino, temp, subitemNovo, aviso, detalhe: string;
  prog: TProgressoLongo;
begin
  if sincronizandoAvulsa then
    Exit;

  if not FileExists(pacoteAvulsaAtivo) then
  begin
    //SEM PACOTE E COM ITENS NA GUIA, O PACOTE E CRIADO (oficial, a67390e).
    //Antes saia daqui, e o estado nunca se curava: o item criado na Avulsa
    //sem .llja aparecia na tela e o garanteArquivosAvulsa o apagava sem
    //aviso no reinicio.
    //
    //A guarda e o dia 8 ter conteudo: o pedido vem de TODA gravacao de
    //liturgia, de qualquer dia, e sem ela editar a quarta-feira criaria um
    //avulsa.llja vazio. Partir de pasta vazia so e certo aqui, onde nao ha
    //pacote nenhum de onde algo pudesse se perder.
    if not avulsaTemConteudo then
      Exit;

    if not ForceDirectories(ExtractFilePath(pacoteAvulsaAtivo)) or
       not ForceDirectories(pastaArquivosAvulsa) then
    begin
      gravaLog('sincronizaAvulsaNoPacote: não foi possível criar as pastas ' +
               'do pacote');
      Exit;
    end;
  end
  else if not DirectoryExists(pastaExtracaoAvulsa) then
    //Ha pacote, mas ele nao foi aberto nesta sessao: regravar a partir de
    //pasta vazia perderia o que ele tem. O garanteArquivosAvulsa o abre.
    Exit;

  sincronizandoAvulsa := True;
  lit := nil;
  nomes := nil; origens := nil; jaUsados := nil; redesenha := nil;
  faltando := nil;
  temp := '';
  aviso := '';
  try
    try
      doc := abreIniLiturgia;
      try
        lit := liturgiaDoDia(doc, DIA_AVULSA, NOMES_DIAS[DIA_AVULSA]);
      finally
        doc.Free;
      end;

      nomes := TStringList.Create;
      origens := TStringList.Create;
      jaUsados := TStringList.Create;
      redesenha := TStringList.Create;
      faltando := TStringList.Create;
      jaUsados.CaseSensitive := {$IFDEF MSWINDOWS}False{$ELSE}True{$ENDIF};
      faltando.CaseSensitive := jaUsados.CaseSensitive;
      ForceDirectories(pastaArquivosAvulsa);

      //PERDA REAL (oficial, bd117fb): a lista de arquivos do pacote novo sai
      //da PASTA DE EXTRACAO -- o arquivosDaPasta mais abaixo --, entao pasta
      //sem o arquivo produzia pacote sem o arquivo. Antes de remontar, repoe
      //do pacote ATUAL o que algum item ainda cita e falta na pasta.
      //
      //So o que os itens citam, nunca o pacote todo: a faxina do
      //carregamento apaga da pasta o que item nenhum usa, e repor tudo
      //desfaria ela.
      for i := 0 to lit.itens.Count - 1 do
      begin
        it := lit.item(i);

        if not SameText(it.valor('tipo'), 'arquivo') then
          Continue;

        absoluto := caminhoAbsolutoItemLiturgia(it.valor('dir'),
                                                it.valor('dir_info'));
        nome := nomeDentroDaPasta(absoluto, pastaArquivosAvulsa);

        if (nome <> '') and not FileExists(absoluto) then
          faltando.Add(nome);
      end;

      //A pasta de destino e a RAIZ da extracao: o repoeDoPacote monta
      //pastaDestino + arquivos/nome, como o abreLlja.
      if (faltando.Count > 0) then
      begin
        prog := TProgressoLongo.Create('Repondo os arquivos da liturgia avulsa...');
        try
          repoeDoPacote(pacoteAvulsaAtivo, pastaExtracaoAvulsa, faltando,
                        @prog.anda);
        finally
          prog.Free;
        end;
      end;

      extraidos := arquivosDaPasta(pastaArquivosAvulsa);
      try
        for i := 0 to extraidos.Count - 1 do
          jaUsados.Add(ExtractFileName(extraidos[i]));
      finally
        extraidos.Free;
      end;

      //Nome que nem o pacote tinha continua RESERVADO: sem isso um arquivo
      //vindo de fora poderia receber esse mesmo nome e colidir com a
      //referencia que o manifesto ainda carrega.
      for i := 0 to faltando.Count - 1 do
        if (jaUsados.IndexOf(faltando[i]) < 0) then
          jaUsados.Add(faltando[i]);

      for i := 0 to lit.itens.Count - 1 do
      begin
        it := lit.item(i);

        if not SameText(it.valor('tipo'), 'arquivo') then
          Continue;

        absoluto := caminhoAbsolutoItemLiturgia(it.valor('dir'),
                                                it.valor('dir_info'));

        if (absoluto = '') then
          Continue;

        nome := nomeDentroDaPasta(absoluto, pastaArquivosAvulsa);

        if (nome = '') then
        begin
          //Veio de fora: entra no pacote e o item passa a apontar para ca.
          //Aqui o arquivo TEM de existir, porque nao ha como copiar o que nao
          //esta la -- e o item fica como esta, apontando para fora.
          //
          //O item que JA e do pacote segue adiante mesmo com o arquivo
          //faltando (oficial, bd117fb): antes ele caia no Continue e o
          //manifesto saia com dir_info E e o caminho absoluto do dir_temp,
          //o que deixava o .llja inutil em qualquer outra maquina.
          if not FileExists(absoluto) then
            Continue;

          nome := nomeLivreNoPacote(jaUsados, ExtractFileName(absoluto));
          destino := pastaArquivosAvulsa + nome;

          if not CopyFile(PChar(absoluto), PChar(destino), False) then
            Continue;

          gravaParam(it.ident, 'dir', destino, arq_liturgia);
          gravaParam(it.ident, 'dir_info', 'E', arq_liturgia);
        end;

        //O rotulo do item e o subitem, e arquivo que mora no pacote aparece
        //pelo NOME -- o caminho dentro do dir_temp nao diz nada ao operador.
        subitemNovo := 'Arquivo ' + nome;

        if (it.valor('subitem') <> subitemNovo) then
        begin
          gravaParam(it.ident, 'subitem', subitemNovo, arq_liturgia);
          redesenha.Add(it.ident);
        end;

        //Separador do zip e '/': o pacote abre igual no Windows e no Linux.
        it.poe('dir', PASTA_ARQUIVOS_LLJA + '/' + nome);
        it.poe('dir_info', DIR_INFO_LOCAL);
        it.poe('subitem', subitemNovo);
      end;

      //Entram TODOS os arquivos extraidos, inclusive os que nenhum item usa
      //agora: e isso que permite recuperar um item apagado sem querer. A
      //faxina deles e so no carregamento.
      extraidos := arquivosDaPasta(pastaArquivosAvulsa);
      try
        for i := 0 to extraidos.Count - 1 do
        begin
          nomes.Add(ExtractFileName(extraidos[i]));
          origens.Add(extraidos[i]);
        end;
      finally
        extraidos.Free;
      end;

      //Grava num temporario e troca: pacote pela metade seria pior que
      //nao ter gravado.
      temp := pacoteAvulsaAtivo + '.tmp';

      prog := TProgressoLongo.Create('Guardando a liturgia avulsa...');
      try
        gravaLlja(temp, lit.comoJson(True), nomes, origens, @prog.anda);
      finally
        prog.Free;
      end;

      //Falhando a troca, o pacote antigo continua valendo e o temporario e
      //descartado (no except): perder a ultima alteracao e muito melhor que
      //perder o pacote.
      if not SubstituiArquivo(temp, pacoteAvulsaAtivo) then
        raise Exception.Create('não foi possível substituir ' + pacoteAvulsaAtivo);
      temp := '';

      //O item ja foi desenhado antes desta sincronizacao. Sem repintar, o
      //nome curto so apareceria na proxima abertura. So repinta o que existe
      //na tela: se outro dia estiver aberto, os paineis da Avulsa nao estao
      //montados.
      if atualizaTela then
        for i := 0 to redesenha.Count - 1 do
          if Assigned(FindComponent(redesenha[i])) then
            carregaItemLiturgia(redesenha[i]);

      //Chegou aqui: gravou. Um aviso anterior deixa de valer, senao uma
      //falha passageira calaria os avisos pelo resto da sessao.
      avisouFalhaAvulsa := False;
    except
      on E: Exception do
      begin
        gravaLog('sincronizaAvulsaNoPacote: ' + E.ClassName + ' - ' + E.Message);

        //Pacote pela metade nao fica para tras.
        if (temp <> '') and FileExists(temp) then
          DeleteFile(temp);

        //O gravaLog so persiste em modo desenvolvedor, entao para o operador
        //falhar em gravar era indistinguivel de ter gravado (oficial,
        //53d9fd9 e 0151548). UMA vez por sessao: esta rotina roda a cada
        //mexida na liturgia, e uma causa que nao passa renderia uma caixa
        //por clique.
        if not avisouFalhaAvulsa then
        begin
          avisouFalhaAvulsa := True;
          //Port: a mensagem da RTL do FPC vem em ingles ("Unable to create
          //file"); as duas mais comuns aqui saem em portugues.
          if (E is EFCreateError) then
            detalhe := 'não foi possível criar o arquivo temporário do pacote'
          else if (E is EFOpenError) then
            detalhe := 'não foi possível abrir o arquivo do pacote'
          else
            detalhe := E.Message;

          //Format com o texto todo constante: concatenar o texto acentuado
          //com variavel geraria conversao implicita de string.
          aviso := Format(
            'Não foi possível guardar a liturgia avulsa no arquivo.' +
            LineEnding + LineEnding +
            'NADA do que você alterar na guia Avulsa está sendo salvo, e nada ' +
            'será salvo neste arquivo enquanto a causa não for resolvida. Ao ' +
            'reabrir o programa, a Avulsa volta como estava antes destas ' +
            'alterações.' + LineEnding + LineEnding +
            'O arquivo é:' + LineEnding + '%s' + LineEnding + LineEnding +
            'Causas comuns: o arquivo está marcado como somente leitura, está ' +
            'aberto em outro programa, a pasta não dá permissão de gravação, ou ' +
            'o disco está cheio.' + LineEnding + LineEnding +
            'Detalhe técnico: %s', [pacoteAvulsaAtivo, detalhe]);
        end;
      end;
    end;
  finally
    faltando.Free;
    redesenha.Free;
    jaUsados.Free;
    origens.Free;
    nomes.Free;
    lit.Free;
    sincronizandoAvulsa := False;
  end;

  //Port: a caixa sai DEPOIS de soltar a trava. O laco modal atende a fila,
  //e um pedido de sincronizacao que chegasse com a trava ligada seria
  //descartado em silencio. E nao sai no FormDestroy (atualizaTela False),
  //onde a janela ja esta sendo destruida; ali fica so o log.
  if (aviso <> '') and atualizaTela then
    Application.MessageBox(PChar(aviso), TITULO, MB_OK + MB_ICONWARNING);
end;

//Um .llja aberto de fora (duplo clique no gerenciador de arquivos): ocupa a
//guia Avulsa nesta sessao, no lugar do pacote guardado, que fica intocado.
procedure TfmIndex.abreLljaExterno(const arq: string);
begin
  //A janela primeiro: duplo clique num .llja e pedido para USAR o programa,
  //entao ele volta para a tela antes de a extracao comecar, e um erro de
  //leitura aparece na frente.
  TrazJanelaParaFrente(Self);

  try
    carregaPacoteAvulsa(arq, True);
  except
    on E: Exception do
    begin
      Application.MessageBox(PChar(E.Message), TITULO, mb_ok + MB_ICONERROR);
      Exit;
    end;
  end;

  abrePagina(tsLiturgia);
  LiturgiaCalendarClick(lcal_8);
end;

//Carrega o pacote da Avulsa uma vez por execucao, quando a guia e aberta.
//A pasta de extracao existir significa que isso ja aconteceu -- e ela nao
//sobrevive ao fechamento do programa, que limpa o dir_temp.
procedure TfmIndex.garanteArquivosAvulsa;
begin
  if DirectoryExists(pastaExtracaoAvulsa) then
    Exit;

  if not FileExists(pacoteAvulsaAtivo) then
  begin
    //Sem pacote mas com itens e Avulsa montada a mao -- ou vinda de uma
    //versao em que isso se perdia (oficial, a67390e). Em vez de esvaziar,
    //pede a sincronizacao, que cria o pacote a partir dela.
    if avulsaTemConteudo
      then pedeSincronizaAvulsa
      else limpaDiaAvulsa;
    Exit;
  end;

  try
    carregaPacoteAvulsa(pacoteAvulsaAtivo, False);
  except
    on E: Exception do
      gravaLog('garanteArquivosAvulsa: ' + E.ClassName + ' - ' + E.Message);
  end;
end;

//Caminho absoluto de um item de arquivo da liturgia, no mesmo criterio que
//a reproducao usa: I e relativo a pasta do exe, qualquer outro valor e
//caminho absoluto.
function TfmIndex.caminhoAbsolutoItemLiturgia(const dir, dirInfo: string): string;
begin
  if (Trim(dir) = '') then
    Exit('');

  if (dirInfo = 'I')
    then Result := ExtractFilePath(Application.ExeName) + dir
    else Result := dir;
end;

//Item agendado guarda a CATEGORIA, e o arquivo sai do calendario pela data.
//Fora desta maquina nao ha calendario nenhum, entao ele viaja como arquivo
//fixo -- e por isso o usuario e avisado.
//
//A data vem do dia POR PARAMETRO, nunca do LITURGIA:SEMANA: exportando um dia
//diferente do que esta na tela, o global resolveria o dia errado.
procedure TfmIndex.converteItemAgendadoParaArquivo(it: TItemTroca; dia: Integer;
  avisos: TStringList);
var
  data: TDateTime;
  arq: string;
begin
  data := dataDoDiaLiturgia(IntToStr(dia));

  if not DM.cdsItensAgendados.Active then
  begin
    DM.cdsItensAgendados.CreateDataSet;
    DM.cdsItensAgendados.IndexName := '';
    DM.cdsItensAgendados.IndexFieldNames := 'DATA';
  end;

  if (FileExists(dir_dados + 'itensAgendados.xml')) then
    CarregaXML(DM.cdsItensAgendados, dir_dados + 'itensAgendados.xml');
  DM.cdsItensAgendados.Open;
  DM.cdsItensAgendados.Filtered := False;
  try
    if not DM.cdsItensAgendados.Locate('CATEGORIA;DATA',
         VarArrayOf([it.valor('id'), data]), []) then
    begin
      avisos.Add('- ' + it.valor('item') + ': nada agendado para ' +
                 FormatDateTime('dd/mm/yyyy', data));

      //Sem arquivo nenhum, item agendado nao tem como virar arquivo. Vira
      //anotacao para aparecer na liturgia em vez de virar item quebrado.
      it.poe('tipo', 'anotacao');
      it.poe('subitem', 'Item agendado sem arquivo na exportação');
      it.poe('id', '');
      it.poe('dir', '');
      it.poe('dir_info', '');
      Exit;
    end;

    arq := DM.cdsItensAgendados.FieldByName('ARQUIVO').AsString;

    avisos.Add('- ' + it.valor('item') + ': ' + ExtractFileName(arq) +
               ' (agendado para ' + FormatDateTime('dd/mm/yyyy', data) + ')');

    it.poe('tipo', 'arquivo');
    it.poe('subtipo', 'arq');
    it.poe('dir', arq);
    it.poe('dir_info',
           DM.cdsItensAgendados.FieldByName('ARQUIVO_INFO').AsString);
    it.poe('subitem', 'Arquivo ' + arq);

    //A categoria nao faz sentido num item de arquivo.
    it.poe('id', '');
  finally
    DM.cdsItensAgendados.Filtered := True;
  end;
end;

//Uma caixa so para tudo que muda na exportacao.
//Port: TTaskDialog -> QuestionDlg, com os mesmos dois botoes. Esc cancela.
function TfmIndex.confirmaExportacaoLlja(avisos, pastas,
  semArquivo: TStringList): Boolean;
var
  texto: string;

  procedure Secao(const titulo: string; lista: TStringList;
    const rodape: string);
  begin
    if (lista.Count = 0) then
      Exit;

    if (texto <> '') then
      texto := texto + LineEnding;

    texto := texto + titulo + LineEnding + lista.Text;

    if (rodape <> '') then
      texto := texto + rodape + LineEnding;
  end;
begin
  Result := True;

  if (avisos.Count = 0) and (pastas.Count = 0) and (semArquivo.Count = 0) then
    Exit;

  texto := '';

  Secao('Itens agendados vão como arquivo fixo:', avisos,
        'Se a data mudar depois, o arquivo exportado continua sendo esse.');

  Secao('Pasta NÃO é exportada no arquivo de liturgia:', pastas,
        'Só arquivo entra no pacote. Esses itens continuam apontando para a ' +
        'pasta original, que pode não existir na outra máquina.');

  Secao('Arquivo não encontrado, não vai no pacote:', semArquivo, '');

  texto := 'Há itens que não viajam exatamente como estão.' + LineEnding +
           LineEnding + texto;

  Result := QuestionDlg(TITULO, texto, mtWarning,
              [mrYes, 'Exportar assim', 'IsDefault',
               mrCancel, 'Cancelar', 'IsCancel'], 0) = mrYes;
end;

//Exporta a liturgia de UM dia como .llja: o JSON de troca com uma liturgia
//mais os arquivos que os itens apontam.
function TfmIndex.exportaLiturgiaLlja(dia: Integer): Boolean;
var
  doc: TMemIniFile;
  lit: TLiturgiaTroca;
  it: TItemTroca;
  nomes, origens, avisos, pastas, semArquivo: TStringList;
  i, k: Integer;
  dirOrig, absoluto, nomePacote, destino, sugestao: string;
  prog: TProgressoLongo;
begin
  Result := False;

  if (dia < PRIMEIRO_DIA) or (dia > ULTIMO_DIA) then
    Exit;

  doc := abreIniLiturgia;
  try
    lit := liturgiaDoDia(doc, dia, NOMES_DIAS[dia]);
  finally
    doc.Free;
  end;

  nomes := TStringList.Create;
  origens := TStringList.Create;
  avisos := TStringList.Create;
  pastas := TStringList.Create;
  semArquivo := TStringList.Create;
  try
    if (lit.itens.Count = 0) then
    begin
      Application.MessageBox(PChar(string('Não há nada na liturgia de ' +
        NOMES_DIAS[dia] + ' para exportar!')), TITULO,
        mb_ok + mb_iconexclamation);
      Exit;
    end;

    //Os ids do pacote ganham o sufixo _avulso. Sem isso importar de volta
    //faria a Avulsa citar as mesmas secoes do dia de origem, e o
    //carregamento seguinte do pacote apagaria o dia de origem.
    //So aqui, nunca na sincronizacao da Avulsa.
    lit.marcaIdentsComoAvulso;

    //Primeiro resolve os itens agendados: eles viram itens de arquivo e dai
    //entram no empacotamento abaixo como qualquer outro.
    for i := 0 to lit.itens.Count - 1 do
    begin
      it := lit.item(i);

      if SameText(it.valor('tipo'), 'itensagendados') then
        converteItemAgendadoParaArquivo(it, dia, avisos);
    end;

    for i := 0 to lit.itens.Count - 1 do
    begin
      it := lit.item(i);

      if not SameText(it.valor('tipo'), 'arquivo') then
        Continue;

      dirOrig := it.valor('dir');
      absoluto := caminhoAbsolutoItemLiturgia(dirOrig, it.valor('dir_info'));

      //Pasta nao cabe num pacote de arquivos: vira anotacao, que e exibivel
      //e diz a verdade. O usuario e avisado.
      if SameText(it.valor('subtipo'), 'dir') or
         ((absoluto <> '') and DirectoryExists(absoluto)) then
      begin
        pastas.Add('- ' + it.valor('item') + ': ' + dirOrig);

        it.poe('tipo', 'anotacao');
        it.poe('subitem', 'Pasta não exportada: ' + dirOrig);
        it.poe('subtipo', '');
        it.poe('dir', '');
        it.poe('dir_info', '');
        Continue;
      end;

      if (absoluto = '') or not FileExists(absoluto) then
      begin
        semArquivo.Add('- ' + it.valor('item') + ': ' + dirOrig);
        Continue;
      end;

      //Mesmo arquivo em dois itens viaja uma vez so.
      k := origens.IndexOf(absoluto);

      if (k >= 0) then
        nomePacote := nomes[k]
      else
      begin
        nomePacote := nomeLivreNoPacote(nomes, ExtractFileName(absoluto));
        origens.Add(absoluto);
      end;

      //Separador do zip e '/': o pacote abre igual no Windows e no Linux.
      it.poe('dir', PASTA_ARQUIVOS_LLJA + '/' + nomePacote);
      it.poe('dir_info', DIR_INFO_LOCAL);
      it.poe('subitem', 'Arquivo ' + nomePacote);
    end;

    if not confirmaExportacaoLlja(avisos, pastas, semArquivo) then
      Exit;

    //A Avulsa nao e dia da semana, entao nao ha data de culto para o nome.
    if (dia = DIA_AVULSA) then
      sugestao := 'Liturgia ' + NOMES_DIAS[dia] + '.llja'
    else
      sugestao := 'Liturgia ' + NOMES_DIAS[dia] + ' ' +
                  FormatDateTime('dd-mm-yyyy',
                                 dataDoDiaLiturgia(IntToStr(dia))) + '.llja';

    destino := saveDialog('arquivo',
      'Liturgia do LouvorJA (*.llja)|*.llja', 'LiturgiaLlja', '',
      'Exportar a liturgia de ' + NOMES_DIAS[dia], sugestao);

    if (Trim(destino) = '') then
      Exit;

    if not SameText(ExtractFileExt(destino), '.llja') then
      destino := destino + '.llja';

    try
      prog := TProgressoLongo.Create('Exportando a liturgia...');
      try
        gravaLlja(destino, lit.comoJson(True), nomes, origens, @prog.anda);
      finally
        prog.Free;
      end;
    except
      on E: Exception do
      begin
        Application.MessageBox(PChar(E.Message), TITULO, mb_ok + MB_ICONERROR);
        Exit;
      end;
    end;

    Result := True;

    Application.MessageBox(PChar('Liturgia de ' + NOMES_DIAS[dia] +
      ' exportada com ' + IntToStr(nomes.Count) + ' arquivo(s)!'), TITULO,
      mb_ok + mb_iconinformation);
  finally
    semArquivo.Free;
    pastas.Free;
    avisos.Free;
    origens.Free;
    nomes.Free;
    lit.Free;
  end;
end;

//Importa um .llja para a guia Avulsa, que e o oitavo dia -- o lugar de uma
//liturgia que chegou de fora e nao pertence a semana montada aqui.
function TfmIndex.importaLiturgiaLlja: Boolean;
var
  arq: string;
begin
  Result := False;

  arq := openDialog('arquivo', 'Liturgia do LouvorJA (*.llja)|*.llja',
    'LiturgiaLlja', False, '', 'Importar liturgia de um dia');

  if (Trim(arq) = '') then
    Exit;

  //Port: PerguntaSimNao (QuestionDlg, botoes Sim/Nao) em vez do MessageBox
  //com mb_yesno, que no Qt6 aparecia so com a letra "A" na tela.
  if not PerguntaSimNao(
       'A liturgia deste arquivo vai para a guia ' + NOMES_DIAS[DIA_AVULSA] +
       ', substituindo o que estiver lá. Deseja continuar?', TITULO) then
    Exit;

  try
    carregaPacoteAvulsa(arq, False);
  except
    on E: Exception do
    begin
      Application.MessageBox(PChar(E.Message), TITULO, mb_ok + MB_ICONERROR);
      Exit;
    end;
  end;

  Result := True;

  Application.MessageBox(PChar('Liturgia importada para a guia ' +
    NOMES_DIAS[DIA_AVULSA] + '!'), TITULO, mb_ok + mb_iconinformation);

  //Mostra o resultado onde ele caiu, em vez de deixar o usuario procurar.
  LiturgiaCalendarClick(lcal_8);
end;

procedure TfmIndex.btImportaLiturgiaClick(Sender: TObject);
begin
  importaLiturgiaLlja;
end;

procedure TfmIndex.btExportaLiturgiaClick(Sender: TObject);
begin
  exportaLiturgiaLlja(diaLiturgiaAberto);
end;

//Port: o GridPanel23 do Delphi (TGridPanel) virou TPanel com posicoes fixas.
//Com o oitavo botao (Avulsa) as posicoes do .lfm nao cabem mais em telas
//estreitas; aqui os 8 dias sao distribuidos como as colunas do Delphi:
//margem de 30, botoes iguais, 10 entre eles e a divisoria antes da Avulsa.
procedure TfmIndex.GridPanel23Resize(Sender: TObject);
const
  MARGEM = 30;
  ESPACO = 10;
  TOTAL = 8;
var
  larg, x, i: Integer;
  bt: TControl;
begin
  larg := (GridPanel23.ClientWidth - 2 * MARGEM - (TOTAL - 1) * ESPACO) div TOTAL;
  if larg < 40 then
    larg := 40;

  x := MARGEM;
  for i := 1 to TOTAL do
  begin
    bt := TControl(FindComponent('lcal_' + IntToStr(i)));
    if Assigned(bt) then
      bt.SetBounds(x, 10, larg, 29);

    if (i = TOTAL - 1) and Assigned(divLitAvulsa) then
      divLitAvulsa.SetBounds(x + larg + ESPACO div 2, 4, 2, 41);

    Inc(x, larg + ESPACO);
  end;
end;

{ ===== fim da guia Avulsa ===== }

procedure TfmIndex.importaArquivoLiturgia;
var
  arq, destino, guardado: string;
  teste: TColecaoTroca;
begin
  if not PerguntaSimNao(
       'Atenção: a liturgia importada irá sobrepor a que está no sistema. ' +
       'Deseja continuar?', TITULO) then
    Exit;

  arq := openDialog('arquivo',
    'Liturgia do LouvorJA (*.json)|*.json|Liturgia no formato antigo ' +
    '(*.ja)|*.ja',
    'LiturgiaTroca', False, '', 'Importar liturgia', 'liturgia.json');

  if (Trim(arq) = '') then
    Exit;

  if SameText(ExtractFileExt(arq), '.json') then
  begin
    //Confere antes de sobrepor: arquivo que nao e liturgia nao entra.
    try
      teste := leJsonTroca(leTextoDeArquivo(arq));
      teste.Free;
    except
      on E: Exception do
      begin
        Application.MessageBox(PChar(E.Message), TITULO, mb_ok + MB_ICONERROR);
        Exit;
      end;
    end;

    destino := caminhoLiturgiaJson;
  end
  else
    destino := caminhoLiturgia;

  //O arquivo e trocado POR FORA: o documento em cache deixa de valer.
  invalidaCacheLiturgia;

  if not CopyFile(PChar(arq), PChar(destino), False) then
  begin
    Application.MessageBox('Não foi possível gravar a liturgia importada!',
      TITULO, mb_ok + MB_ICONERROR);
    Exit;
  end;

  //Importando o formato antigo com um JSON no lugar, o JSON continuaria
  //ganhando a precedencia e a importacao pareceria nao ter feito nada.
  if (destino = caminhoLiturgia) and FileExists(caminhoLiturgiaJson) then
  begin
    guardado := caminhoLiturgiaJson + '.sobreposto.' +
                FormatDateTime('yyyymmddhhnnss', Now);

    //O rename muda QUAL arquivo manda (o JSON tem precedencia).
    invalidaCacheLiturgia;

    if not RenameFile(caminhoLiturgiaJson, guardado) then
    begin
      Application.MessageBox(PChar(
        'A liturgia foi copiada, mas o liturgia.json que já existia não pôde ' +
        'ser movido e continuará sendo usado no lugar dela!'),
        TITULO, mb_ok + MB_ICONEXCLAMATION);
      Exit;
    end;
  end;

  Application.MessageBox('Liturgia importada com sucesso!', TITULO,
    mb_ok + mb_iconinformation);

  //Redesenha a tela a partir do arquivo novo. Diferente das outras seis
  //linhas do Importar/Exportar, aqui nao e preciso reiniciar o programa: a
  //liturgia e lida do arquivo a cada vez.
  LiturgiaCalendarClick(nil);
end;

//Exporta a liturgia inteira como liturgia.json no formato de troca.
//
//Quem ja esta no JSON e copia byte a byte; quem esta no liturgia.ja e
//convertido na saida, para o arquivo exportado ser sempre o formato padrao.
procedure TfmIndex.exportaArquivoLiturgia;
var
  pasta, destino: string;
  doc: TMemIniFile;
  saida: TLiturgiaArq;
begin
  if not (FileExists(caminhoLiturgiaJson) or FileExists(caminhoLiturgia)) then
  begin
    Application.MessageBox('Não há liturgia para ser exportada!', TITULO,
      mb_ok + mb_iconexclamation);
    Exit;
  end;

  Application.MessageBox(
    'Selecione o diretório onde deverá ser salvo o arquivo ''liturgia.json''!',
    TITULO, mb_ok + mb_iconinformation);

  pasta := openDialog('pasta');

  if (Trim(pasta) = '') then
    Exit;

  destino := IncludeTrailingPathDelimiter(pasta) + 'liturgia.json';

  try
    if FileExists(caminhoLiturgiaJson) then
    begin
      if not CopyFile(PChar(caminhoLiturgiaJson), PChar(destino), False) then
        raise Exception.Create('Não foi possível gravar o arquivo exportado!');
    end
    else
    begin
      doc := abreIniLiturgia;
      try
        saida := TLiturgiaArq.criaPara(destino);
        try
          saida.copiaDe(doc);
          saida.UpdateFile;
        finally
          saida.Free;
        end;
      finally
        doc.Free;
      end;
    end;
  except
    on E: Exception do
    begin
      Application.MessageBox(PChar(E.Message), TITULO, mb_ok + MB_ICONERROR);
      Exit;
    end;
  end;

  Application.MessageBox('Liturgia exportada com sucesso!', TITULO,
    mb_ok + mb_iconinformation);
end;

procedure TfmIndex.ImpExpClick(Sender: TObject);
var
  ntag: integer;
  arquivo,descricao: string;
  arquivos: array[0..6] of string;
  arq: string;
begin
  ntag := TComponent(Sender).Tag;

  //A liturgia nao cabe na copia generica dos outros seis: ela tem dois
  //nomes possiveis no dir_dados (liturgia.json e liturgia.ja) e o arquivo
  //trocado e o formato de troca, o MESMO do liturgia.json interno.
  if (ntag = 131) then
  begin
    importaArquivoLiturgia;
    Exit;
  end;

  if (ntag = 132) then
  begin
    exportaArquivoLiturgia;
    Exit;
  end;

  arquivos[0] := 'config'+fIniciando.LANG+'.ja';
  arquivos[1] := 'coletaneasUsuario.xml';
  arquivos[2] := 'videosOnUsuario.xml';
  arquivos[3] := 'liturgia.ja';
  arquivos[4] := 'favoritos.xml';
  arquivos[5] := 'itensAgendadosCategorias.xml';
  arquivos[6] := 'itensAgendados.xml';

  arquivo := '';
  descricao := '';
  case ntag of
    101, 102: begin arquivo := arquivos[0];descricao := 'Arquivo de Configuração'; end;
    111, 112: begin arquivo := arquivos[1];descricao := 'Arquivo de Coletâneas Personalizadas'; end;
    121, 122: begin arquivo := arquivos[2];descricao := 'Arquivo de Vídeos Online Personalizados'; end;
    131, 132: begin arquivo := arquivos[3];descricao := 'Arquivo de Liturgia'; end;
    141, 142: begin arquivo := arquivos[4];descricao := 'Arquivo de Favoritos'; end;
    151, 152: begin arquivo := arquivos[5];descricao := 'Arquivo de Categorias de Itens Agendados'; end;
    161, 162: begin arquivo := arquivos[6];descricao := 'Arquivo de Itens Agendados'; end;
  end;

  if (ntag = 101) or (ntag = 111) or (ntag = 121) or
     (ntag = 131) or (ntag = 141) or (ntag = 151) or (ntag = 161) then
  begin
    if (PerguntaSimNao('Atenção: O arquivo importado irá sobrepor os dados atuais do sistema. Deseja continuar?', fmIndex.TITULO)) then
    begin
      arq := openDialog('arquivo', descricao+' ('+arquivo+')|'+arquivo, '',false,'','',arquivo);
      if arq <> '' then
      begin
        CopyFile(PChar(arq),PChar(dir_dados+ExtractFileName(arq)),false);
        application.MessageBox('Arquivo importado com sucesso!'+#13#10+'O sistema será reiniciado para que as novas configurações tenham efeito!',TITULO,mb_ok+mb_iconinformation);

        //Solta o mutex antes de relançar, senão a nova cópia se recusa a abrir
        LiberaInstanciaUnica;

        ReabrePrograma;
        Application.Terminate;
      end;
    end;
  end
  else
  if (ntag = 102) or (ntag = 112) or (ntag = 122) or
     (ntag = 132) or (ntag = 142) or (ntag = 152) or (ntag = 162) then
  begin
    if not (FileExists(dir_dados+ExtractFileName(arquivo))) then
    begin
      application.MessageBox(PChar('Não há dados para serem exportados!'),TITULO,mb_ok+mb_iconexclamation);
    end
    else
    begin
      application.MessageBox(PChar(string('Selecione o diretório onde deverá ser salvo o arquivo '''+arquivo+'''!')),TITULO,mb_ok+mb_iconinformation);
      arq := openDialog('pasta');
      if arq <> '' then
      begin
        CopyFile(PChar(dir_dados+ExtractFileName(arquivo)),PChar(arq+'\'+arquivo),false);
        application.MessageBox(PChar('Arquivo '''+arquivo+''' exportado com sucesso!'),TITULO,mb_ok+mb_iconinformation);
      end;
    end;
  end;
end;

procedure TfmIndex.importColetaneasPerso;
var
  url: string;
begin
  DM.cdsCOLETANEAS_PERSO_IMP.Close;
  if not DM.cdsCOLETANEAS_PERSO_IMP.Active then
  begin
    DM.cdsCOLETANEAS_PERSO_IMP.CreateDataSet;
    DM.cdsCOLETANEAS_PERSO_IMP.IndexName := '';
    DM.cdsCOLETANEAS_PERSO_IMP.IndexFieldNames := 'NOME';
  end;

  if (FileExists(dir_dados + 'coletaneasUsuario.xml')) then
    DM.cdsCOLETANEAS_PERSO_IMP.LoadFromFile(dir_dados + 'coletaneasUsuario.xml');
  DM.cdsCOLETANEAS_PERSO_IMP.Open;

  DM.qrDEL_COLETANEAS_PERSO.ExecSQL;

  DM.cdsCOLETANEAS_PERSO_IMP.First;
  while not DM.cdsCOLETANEAS_PERSO_IMP.Eof do
  begin
    url := DM.cdsCOLETANEAS_PERSO_IMP.FieldByName('URL').AsString;
    if (DM.cdsCOLETANEAS_PERSO_IMP.FieldByName('URL_INFO').AsString = 'I')
      then url := ExtractFilePath(Application.ExeName) + url;

    DM.qrADD_COLETANEAS_PERSO.Close;
    DM.qrADD_COLETANEAS_PERSO.ParamByName('ID').Value := DM.cdsCOLETANEAS_PERSO_IMP.FieldByName('ID').AsString;
    DM.qrADD_COLETANEAS_PERSO.ParamByName('NOME').Value := DM.cdsCOLETANEAS_PERSO_IMP.FieldByName('NOME').AsString;
    DM.qrADD_COLETANEAS_PERSO.ParamByName('URL').Value := url;
    DM.qrADD_COLETANEAS_PERSO.ExecSQL;


    DM.cdsCOLETANEAS_PERSO_IMP.Next;
  end;
end;

procedure TfmIndex.inputOpenDialog(Sender: TObject);
var
  arq: string;
  semFoco: Boolean;
begin
  semFoco := EntraCampoArquivo(Sender);
  arq := openDialog('arquivo', TFileNameEdit(Sender).Filter,'',False,ExtractFileDir(TFileNameEdit(Sender).Text));
  if arq <> '' then TFileNameEdit(Sender).Text := arq;
  SaiCampoArquivo(Sender, semFoco);
end;

{ Port: no Delphi o botao fazia parte do TbsSkinFileEdit e o clique dava foco
  ao campo: OnEnter (caminho completo), seletor e, ao sair do campo, OnExit,
  que grava e aplica (imagem de fundo do Painel Dinamico, Relogio,
  Cronometro, Sorteio, Escola Sabatina, Biblia, fundo das musicas, capa...).
  No LCL o botao do TFileNameEdit e um TSpeedButton que nao recebe foco: o
  caminho escolhido ficava so no campo, sem OnExit, sem gravar e sem aplicar.
  Sem foco no campo, os dois eventos sao chamados aqui, na mesma ordem; com
  foco (o usuario estava digitando) o OnExit continua vindo ao sair. }
function TfmIndex.EntraCampoArquivo(Sender: TObject): Boolean;
var
  ed: TFileNameEdit;
begin
  Result := False;
  if not (Sender is TFileNameEdit) then
    Exit;
  ed := TFileNameEdit(Sender);
  Result := not ed.Focused;
  if Result and Assigned(ed.OnEnter) then
    ed.OnEnter(ed);
end;

procedure TfmIndex.SaiCampoArquivo(Sender: TObject; semFoco: Boolean);
begin
  if semFoco and (Sender is TFileNameEdit) and Assigned(TFileNameEdit(Sender).OnExit) then
    TFileNameEdit(Sender).OnExit(Sender);
end;

procedure TfmIndex.inputOpenPictureDialog(Sender: TObject);
var
  arq: string;
  semFoco: Boolean;
begin
  semFoco := EntraCampoArquivo(Sender);
  arq := openDialog('imagem', TFileNameEdit(Sender).Filter,'',False,ExtractFileDir(TFileNameEdit(Sender).Text));
  if arq <> '' then TFileNameEdit(Sender).Text := arq;
  SaiCampoArquivo(Sender, semFoco);
end;

{ TBotaoJanela }

constructor TBotaoJanela.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FCorRealce := clNone;
end;

procedure TBotaoJanela.Paint;

  { mistura a cor c com branco (peso de 0 a 255) }
  function Clareia(c: TColor; peso: Integer): TColor;
  var
    r, g, b: Integer;
  begin
    c := ColorToRGB(c);
    r := Red(c) + (255 - Red(c)) * peso div 255;
    g := Green(c) + (255 - Green(c)) * peso div 255;
    b := Blue(c) + (255 - Blue(c)) * peso div 255;
    Result := RGBToColor(r, g, b);
  end;

var
  fundo: TColor;
  ctl: TControl;
  x, y: Integer;
begin
  {$IFDEF MSWINDOWS}
  inherited Paint;
  Exit;
  {$ENDIF}
  { cor da barra: primeiro pai com cor definida (a barra segue o tema) }
  fundo := clNone;
  ctl := Parent;
  while (ctl <> nil) and (fundo = clNone) do
  begin
    if (ctl.Color <> clDefault) and (ctl.Color <> clNone) and
       not ((ctl is TToolBar) and TToolBar(ctl).Transparent) then
      fundo := ctl.Color;
    ctl := ctl.Parent;
  end;
  if fundo = clNone then
    fundo := clBtnFace;

  if Enabled and (MouseInControl or (FState = bsDown)) then
  begin
    if FCorRealce <> clNone then
    begin
      if FState = bsDown
        then fundo := Clareia(FCorRealce, 70)
        else fundo := FCorRealce;
    end
    else if FState = bsDown then
      fundo := Clareia(fundo, 60)
    else
      fundo := Clareia(fundo, 35);
  end;

  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := fundo;
  Canvas.FillRect(ClientRect);

  if (Glyph <> nil) and not Glyph.Empty then
  begin
    x := (Width - Glyph.Width) div 2;
    y := (Height - Glyph.Height) div 2;
    Canvas.Draw(x, y, Glyph);
  end;
end;

{ TFileNameEdit }

procedure TFileNameEdit.RunDialog;
begin
  if Assigned(OnButtonClick) then
    Exit;
  inherited RunDialog;
end;

procedure TFileNameEdit.BotaoDentroDaCaixa;
begin
  FBotaoDentro := True;
  AutoSize := False;
  BaseEditor.BorderStyle := bsNone;
  { 1 px do contorno em volta; o texto afasta 3 px da borda, como no Delphi }
  BaseEditor.BorderSpacing.Left := 3;
  BaseEditor.BorderSpacing.Top := 1;
  BaseEditor.BorderSpacing.Bottom := 1;
  Buddy.BorderSpacing.Top := 1;
  Buddy.BorderSpacing.Bottom := 1;
  Buddy.BorderSpacing.Right := 1;
  { espaco do filete entre o campo e o botao }
  Spacing := 1;
  Invalidate;
end;

procedure TFileNameEdit.Paint;
var
  fundo, contorno, externo: TColor;
begin
  inherited Paint;
  if not FBotaoDentro then
    Exit;
  fundo := BaseEditor.Color;
  if (fundo = clDefault) then
    fundo := clWindow;
  fundo := ColorToRGB(fundo);
  externo := clBtnFace;
  if Assigned(Parent) and (Parent.Color <> clDefault) then
    externo := Parent.Color;
  contorno := CorContorno(ColorToRGB(externo));
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := fundo;
  Canvas.FillRect(ClientRect);
  Canvas.Brush.Color := contorno;
  Canvas.FrameRect(ClientRect);
  { filete antes do botao }
  if Buddy.Visible then
  begin
    Canvas.Pen.Color := MisturaCor(fundo, contorno, 50);
    Canvas.Line(Buddy.Left - 1, 1, Buddy.Left - 1, Height - 1);
  end;
end;

procedure TfmIndex.usaFontes(usar: boolean);
var
  dir: string;
begin
  dir := dir_config+'fontes/';
  if usar then
  begin
    if not FonteExiste('DIN Condensed')
      then AddFontResource(PChar(dir+'din-condensed-bold.ttf'))
  end
  else RemoveFontResource(PChar(dir+'din-condensed-bold.ttf'));
end;

initialization
  { Classes referenciadas no fmMenu.lfm que nao sao registradas pelo LCL:
    TfmColorButton (classe propria), TMediaPlayer (uMediaPlayer) e
    TIdAntiFreeze (Indy). Precisa rodar antes do streaming do form. }
  RegisterClasses([TfmColorButton, TMediaPlayer, TIdAntiFreeze, TBotaoJanela]);
  FCoresOrig := specialize TDictionary<Pointer, TCoresOrig>.Create;
  FTemaIdx := 0;
  FTemaEscuro := False;
  { Padrao = tema Claro - Azul (mesmas cores que estavam fixas) }
  FTemaCor := 10180137;
  FTemaCorSel := 11889982;
  FTemaCorEsc := 9192725;

end.
