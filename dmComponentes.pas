unit dmComponentes;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, Controls, DB, BufDataset, sqldb, sqlite3conn, ExtCtrls,
  Forms, Dialogs, extdlgs, LCLType, LCLIntf, IdHTTP, IdCoderMIME, StdCtrls,
  ComCtrls,
  IdSSLOpenSSL, IdComponent,
  Graphics, ImgList;

type
  { Stub do dialogo de senha do bsSkin (bsPasswordDialog). }
  TPasswordDialogStub = class(TComponent)
  private
    FPassword: string;
  public
    Caption: string;
    PasswordCaption: string;
    function Execute: Boolean;
    property Password: string read FPassword write FPassword;
  end;

  { Stub do TbsSkinData (tema/skin): guarda o indice escolhido e devolve
    descricao vazia para a lista de skins. }
  TSkinStub = class(TPersistent)
  public
    Description: string;
  end;

  TSkinCollectionStub = class(TPersistent)
  private
    FSkin: TSkinStub;
    function GetSkin(Index: Integer): TSkinStub;
  public
    destructor Destroy; override;
    property Skins[Index: Integer]: TSkinStub read GetSkin;
  end;

  TbsSkinDataStub = class(TPersistent)
  public
    SkinIndex: Integer;
    SkinList: TSkinCollectionStub;
    constructor Create;
    destructor Destroy; override;
  end;

  { Janela de andamento no lugar do TbsSkinProgressDialog (DM.progressDialog
    do Delphi: nao modal, "manter acima", rotulo e barra com porcentagem, sem
    Cancelar nem fechar). Era um stub vazio: "Atualizar Coletanea" procurava
    sem mostrar nada.
    - Execute mostra; Close fecha e libera. Value/MaxValue sem janela so
      guardam o valor (o carregaParams do arranque mexe neles sem Execute).
    - Enquanto aberta, liga o uHttpClient.HttpEsperando: HttpGet/HttpPostForm
      da thread principal vao para uma thread auxiliar e a principal fica
      atendendo a pintura, sem entrada do usuario (clique e tecla ficam na
      fila para depois, como no uProgressoLongo) -- a janela anda e o
      programa nao fica "sem resposta". Os bytes recebidos chegam pelo
      OnRecebendo (DM.HttpRecebendo, que faz o papel do IdHTTP1Work).
    - Aguarda substitui o Sleep do Delphi: espera sem congelar a pintura. }
  TRecebendoEvent = procedure(const recebido, total: Int64) of object;

  TProgressDialogStub = class(TComponent)
  private
    FCaption: string;
    FLabelCaption: string;
    FValue: Integer;
    FMaxValue: Integer;
    FJanela: TForm;
    FRotulo: TLabel;
    FBarra: TProgressBar;
    FFechando: Boolean;
    FRecebido, FTotal: Int64;
    FOnRecebendo: TRecebendoEvent;
    procedure SetCaption(const AValue: string);
    procedure SetLabelCaption(const AValue: string);
    procedure SetValue(AValue: Integer);
    procedure SetMaxValue(AValue: Integer);
    procedure AtualizaBarra;
    procedure Bombeia;
    procedure Esperando(const recebido, total: Int64);
    procedure JanelaCloseQuery(Sender: TObject; var CanClose: Boolean);
  public
    destructor Destroy; override;
    procedure Execute;
    procedure Close;
    procedure Aguarda(ms: Integer);
    property Caption: string read FCaption write SetCaption;
    property LabelCaption: string read FLabelCaption write SetLabelCaption;
    property Value: Integer read FValue write SetValue;
    property MaxValue: Integer read FMaxValue write SetMaxValue;
    property OnRecebendo: TRecebendoEvent read FOnRecebendo write FOnRecebendo;
  end;

  { TbsPngImageList do AlphaSkins: TImageList cujos PNGs vem do DFM na
    colecao PngImages (item com Name + PngImage.Data em hex).
    PngWidth/PngHeight sao lidos ANTES de PngImages para a lista ja ter
    o tamanho certo; o ultimo item fecha a colecao com 'end>'. }
  TbsPngBinary = class;

  TbsPngDataNotify = procedure(const ADados: TBytes) of object;

  TbsPngBinary = class(TPersistent)
  private
    FData: TBytes;
    FOnData: TbsPngDataNotify;
    procedure ReadData(AStream: TStream);
    procedure WriteData(AStream: TStream);
  public
    procedure DefineProperties(Filer: TFiler); override;
    property OnData: TbsPngDataNotify read FOnData write FOnData;
  end;

  TbsPngImageItem = class(TCollectionItem)
  private
    FName: string;
    FPng: TbsPngBinary;
    procedure CarregaPng(const ADados: TBytes);
  public
    constructor Create(ACollection: TCollection); override;
    destructor Destroy; override;
  published
    property Name: string read FName write FName;
    property PngImage: TbsPngBinary read FPng write FPng;
  end;

  TbsPngImages = class(TOwnedCollection)
  private
    FLista: TPersistent;
    function GetItem(Index: Integer): TbsPngImageItem;
    procedure SetItem(Index: Integer; AValue: TbsPngImageItem);
  public
    constructor Create(ALista: TPersistent);
    property Items[Index: Integer]: TbsPngImageItem read GetItem
      write SetItem; default;
  end;

  TbsPngImageList = class(TImageList)
  private
    FPngImages: TbsPngImages;
    FPngWidth: Integer;
    FPngHeight: Integer;
    procedure SetPngWidth(AValue: Integer);
    procedure SetPngHeight(AValue: Integer);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property PngImages: TbsPngImages read FPngImages write FPngImages;
    property PngWidth: Integer read FPngWidth write SetPngWidth;
    property PngHeight: Integer read FPngHeight write SetPngHeight;
  end;

  TDM = class(TDataModule)
    tmrSortearNM: TTimer;
    tmrSair: TTimer;
    tmrRelogio: TTimer;
    tmrVersao: TTimer;
    tmrSortear: TTimer;
    tmrSorteio: TTimer;
    tmrCrono: TTimer;
    tmrMediaPlayer: TTimer;
    qrALBUNS: TSQLQuery;
    qrMUSICA: TSQLQuery;
    qrSEL_MUSICAS_IDMUS: TSQLQuery;
    qrONL_CANAIS: TSQLQuery;
    ADOQuery: TSQLQuery;
    qrLETRA_MUSICA: TSQLQuery;
    qrONL_PLAYLISTS_TUDO: TSQLQuery;
    qrONL_VIDEOS_TUDO: TSQLQuery;
    qrHINOS_LITURGIA: TSQLQuery;
    qrHINO_NUMERO: TSQLQuery;
    qrSEL_COLETANEAS_ID: TSQLQuery;
    qrVERSAO: TSQLQuery;
    qrMUSICAS_INFANTIS: TSQLQuery;
    qrSLIDE_MUSICA_ALBUM: TSQLQuery;
    qrONL_PLAYLISTS: TSQLQuery;
    qrBIBLIA_LIVROS: TSQLQuery;
    qrHINOS: TSQLQuery;
    qrBIBLIA_VERSAO: TSQLQuery;
    qrDOXOLOGIA_CATE: TSQLQuery;
    qrLETRA: TSQLQuery;
    qrBUSCA_MAX_CAPITULOS: TSQLQuery;
    qrSLIDE_MUSICA_GRAVA: TSQLQuery;
    qrONL_VIDEOS: TSQLQuery;
    qrBUSCA_MAX_VERSOS: TSQLQuery;
    qrBUSCA: TSQLQuery;
    qrMUSICAS: TSQLQuery;
    qrSLIDE_MUSICA_TEMPOS: TSQLQuery;
    qrSLIDE_MUSICA: TSQLQuery;
    ADO: TSQLite3Connection;
    trDados: TSQLTransaction;
    cdsVideosOnPerso: TBufDataset;
    StringField3: TStringField;
    StringField5: TStringField;
    StringField7: TStringField;
    cdsVideosOnPersoVIDEOID: TStringField;
    cdsFavoritos: TBufDataset;
    StringField6: TStringField;
    cdsFavoritosNOME: TStringField;
    cdsFavoritosNOME_ABA: TStringField;
    cdsFavoritosIMAGEM: TIntegerField;
    cdsFavoritosORDEM: TIntegerField;
    cdsSLIDE_MUSICA2: TBufDataset;
    cdsItensAgendadosClone: TBufDataset;
    cdsSLIDE_MUSICA: TBufDataset;
    cdsItensAgendados: TBufDataset;
    cdsCategoriasItensAgendados: TBufDataset;
    cdsCOLETANEAS_PERSO: TBufDataset;
    cdsCOLETANEAS_PERSOID: TStringField;
    cdsCOLETANEAS_PERSONOME: TStringField;
    cdsCOLETANEAS_PERSOURL_INFO: TStringField;
    cdsCOLETANEAS_PERSOURL: TStringField;
    cdsCOLETANEAS_PERSOIMAGEM_INFO: TStringField;
    cdsCOLETANEAS_PERSOIMAGEM: TStringField;
    dsLETRA_MUSICA: TDataSource;
    dsFavoritos: TDataSource;
    dsMUSICAS: TDataSource;
    dsSLIDE_MUSICA: TDataSource;
    dsBIBLIA_LIVROS: TDataSource;
    dsVideosOnPerso: TDataSource;
    dsMUSICAS_INFANTIS: TDataSource;
    dsItensAgendados: TDataSource;
    dsItensAgendadosClone: TDataSource;
    dsBIBLIA_VERSAO: TDataSource;
    dsCOLETANEAS_PERSO: TDataSource;
    dsSLIDE_MUSICA2: TDataSource;
    dsHINOS: TDataSource;
    dsHINOS_LITURGIA: TDataSource;
    dsBUSCA: TDataSource;
    dsCategoriasItensAgendados: TDataSource;
    dsBD: TDataSource;
    qrARQUIVOS_HELP_DELETE: TSQLQuery;
    qrARQUIVOS_HELP: TSQLQuery;
    qrBD: TSQLQuery;
    tmrBusca: TTimer;
    qrBIBLIA_CAPITULOS: TSQLQuery;
    dsBIBLIA_CAPITULOS: TDataSource;
    qrBIBLIA_VERSICULOS: TSQLQuery;
    dsBIBLIA_VERSICULOS: TDataSource;
    cdsBIBLIA_HISTORICO: TBufDataset;
    dsBIBLIA_HISTORICO: TDataSource;
    cdsBIBLIA_HISTORICOVERSAO: TStringField;
    cdsBIBLIA_HISTORICOLIVRO: TIntegerField;
    cdsBIBLIA_HISTORICOCAPITULO: TIntegerField;
    cdsBIBLIA_HISTORICOPASSAGEM: TStringField;
    cdsBIBLIA_HISTORICODATAHORA: TDateTimeField;
    cdsBIBLIA_HISTORICOID: TStringField;
    cdsBIBLIA_HISTORICOBRANCO: TStringField;
    qrBIBLIA_BUS_LIVROS: TSQLQuery;
    dsBIBLIA_BUSCA: TDataSource;
    qrBIBLIA_BUSCA: TSQLQuery;
    qrBIBLIA_VERSAO_2: TSQLQuery;
    dsBIBLIA_VERSAO_2: TDataSource;
    cdsBIBLIA_HISTORICOVERSICULO: TStringField;
    cdsBIBLIA_HISTORICODESC_PASSAGEM: TStringField;
    qrALBUM_ATIV: TSQLQuery;
    dsALBUM_ATIV: TDataSource;
    qrDEL_ALBUM_IGNORAR: TSQLQuery;
    qrADD_ALBUM_IGNORAR: TSQLQuery;
    qrALBUM_INATIV: TSQLQuery;
    dsALBUM_INATIV: TDataSource;
    qrARQUIVOS_SISTEMA: TSQLQuery;
    qrGRAVA_TAMANHO_ARQUIVO: TSQLQuery;
    qrINSERE_LETRA_MUSICA: TSQLQuery;
    cdsArquivos: TBufDataset;
    dsArquivos: TDataSource;
    tmrPlayer: TTimer;
    qrALTERA_LETRA_MUSICA: TSQLQuery;
    qrSELECT_LETRA_MUSICA: TSQLQuery;
    qrINSERE_MUSICA: TSQLQuery;
    qrSELECT_MAX_MUSICA: TSQLQuery;
    qrINSERE_MUSICA_ALBUM: TSQLQuery;
    qrHINOSN: TSQLQuery;
    dsHINOSN: TDataSource;
    qrMUSICA_ATUALIZAR: TSQLQuery;
    qrALBUM_IGNORAR: TSQLQuery;
    cdsCOLETANEAS_PERSO_IMP: TBufDataset;
    StringField1: TStringField;
    StringField2: TStringField;
    StringField4: TStringField;
    StringField8: TStringField;
    StringField9: TStringField;
    StringField10: TStringField;
    qrDEL_COLETANEAS_PERSO: TSQLQuery;
    qrADD_COLETANEAS_PERSO: TSQLQuery;
    cdsMonitores: TBufDataset;
    StringField11: TStringField;
    cdsMonitoresTOP: TIntegerField;
    cdsMonitoresWIDTH: TIntegerField;
    cdsMonitoresHEIGHT: TIntegerField;
    cdsMonitoresNUM: TIntegerField;
    cdsMonitoresLEFT: TIntegerField;
    dsMonitores: TDataSource;
    cdsMonitoresX: TStringField;
    qrBUSCA_VERSAO: TSQLQuery;
    qrBUSCA_VERSAO_1: TSQLQuery;
    progressDialog: TProgressDialogStub;
    ColorDialog: TColorDialog;
    DirectoryDialog: TSelectDirectoryDialog;
    OpenDialog: TOpenDialog;
    OpenPictureDialog: TOpenPictureDialog;
    { LCL nao tem TOpenTextFileDialog/TSaveTextFileDialog: TOpenDialog e
      TSaveDialog cobrem a superficie usada (Title/Filter/Files/Execute). }
    OpenTextFileDialog: TOpenDialog;
    SaveDialog: TSaveDialog;
    SavePictureDialog: TSavePictureDialog;
    SaveTextFileDialog: TSaveDialog;
    PasswordDialog: TPasswordDialogStub;
    pwd: TPasswordDialogStub;
    IdHTTP1: TIdHTTP;
    IdSSLIOHandlerSocketOpenSSL1: TIdSSLIOHandlerSocketOpenSSL;
    IdDecoderMIME: TIdDecoderMIME;
    imCapas: TImageList;
    ico_doxologia: TImageList;
    ico_on_canais: TImageList;
    ico_on_playlists: TImageList;
    ico_on_videos: TImageList;
    ico_janela_clk: TImageList;
    ico_janela_hot: TImageList;
    ico_16x16: TbsPngImageList;
    ico_24x24: TbsPngImageList;
    ico_40x40: TbsPngImageList;
    ico_64x64: TbsPngImageList;
    ico_flags: TbsPngImageList;
    bsSkinData1: TbsSkinDataStub;
    procedure tmrRelogioTimer(Sender: TObject);
    procedure tmrSairTimer(Sender: TObject);
    procedure ClientDataSetSaveToFile(DataSet: TDataSet);
    procedure ItensAgendadosAfterOpen(DataSet: TDataSet);
    procedure CategoriasAgendadosAfterOpen(DataSet: TDataSet);
    procedure tmrBuscaTimer(Sender: TObject);
    procedure tmrCronoTimer(Sender: TObject);
    procedure tmrMediaPlayerTimer(Sender: TObject);
    procedure tmrPlayerTimer(Sender: TObject);
    procedure tmrSortearTimer(Sender: TObject);
    procedure tmrSorteioTimer(Sender: TObject);
    procedure tmrVersaoTimer(Sender: TObject);
    procedure IdHTTP1Work(ASender: TObject; AWorkMode: TWorkMode;
      AWorkCount: Int64);
    procedure HttpRecebendo(const recebido, total: Int64);
    procedure IdHTTP1WorkBegin(ASender: TObject; AWorkMode: TWorkMode;
      AWorkCountMax: Int64);
    procedure DataModuleCreate(Sender: TObject);
  private
    procedure CriaDataSet(cds: TBufDataset);
  public
    { Public declarations }
  end;

var
  DM: TDM;

implementation

{ fmMenu/fmIniciando/fmTransmitir entram so na implementacao: as units
  tambem usam dmComponentes (ciclo legal, todos no nivel da implementacao).
  Com isso os timers do DM acionam o fmIndex REAL (fmMenu.fmIndex), nao o
  TfmIndexStub do fmStubs (este continua para fMonitor*/...). }
uses
  uHttpClient, uCamposEstilo{$IFNDEF MSWINDOWS}, qt6, qtwidgets{$ENDIF},
  fmStubs, fmMenu, fmIniciando, fmTransmitir, xmldatapacketreader, uXMLClientDataSet,
  fmArquivosFalta, fmAtualiza, fmHelp, fmVideoOn, fmMonitorSorteio, fmMonitorRelogio, fmMonitorTextoInterativo, fmMonitorPainelDinamico, fmMonitorCronometro, fmMonitorCronometroCulto, fmMonitorBiblia, fmMonitorBibliaBusca, fmMonitorMenuMusicas, fmLiturgia, fmItensAgendados, fmArquivosExcesso, fmEditorSlides;

{$R *.lfm}

{ TbsPngBinary }

procedure TbsPngBinary.ReadData(AStream: TStream);
var
  n: Integer;
begin
  n := AStream.Size - AStream.Position;
  SetLength(FData, n);
  if n > 0 then
    AStream.ReadBuffer(FData[0], n);
  if Assigned(FOnData) then
    FOnData(FData);
end;

procedure TbsPngBinary.WriteData(AStream: TStream);
begin
  if Length(FData) > 0 then
    AStream.WriteBuffer(FData[0], Length(FData));
end;

procedure TbsPngBinary.DefineProperties(Filer: TFiler);
begin
  inherited DefineProperties(Filer);
  Filer.DefineBinaryProperty('Data', @ReadData, @WriteData, True);
end;

{ TbsPngImageItem }

constructor TbsPngImageItem.Create(ACollection: TCollection);
begin
  inherited Create(ACollection);
  FPng := TbsPngBinary.Create;
  FPng.OnData := @CarregaPng;
end;

destructor TbsPngImageItem.Destroy;
begin
  FPng.Free;
  inherited Destroy;
end;

procedure TbsPngImageItem.CarregaPng(const ADados: TBytes);
var
  lista: TbsPngImageList;
  ms: TMemoryStream;
  png: TPortableNetworkGraphic;
  bmp: TBitmap;
begin
  if (Length(ADados) = 0) or (Collection = nil) then
    Exit;
  lista := TbsPngImageList(TbsPngImages(Collection).FLista);
  if lista = nil then
    Exit;
  ms := TMemoryStream.Create;
  png := TPortableNetworkGraphic.Create;
  bmp := TBitmap.Create;
  try
    ms.WriteBuffer(ADados[0], Length(ADados));
    ms.Position := 0;
    png.LoadFromStream(ms);
    // PngWidth/PngHeight vem antes no LFM; se faltar, usa a propria PNG.
    if (lista.Count = 0) and ((lista.Width <> png.Width) or
      (lista.Height <> png.Height)) then
    begin
      lista.Width := png.Width;
      lista.Height := png.Height;
    end;
    bmp.LoadFromIntfImage(png.CreateIntfImage);
    lista.Add(bmp, nil);
  finally
    bmp.Free;
    png.Free;
    ms.Free;
  end;
end;

{ TbsPngImages }

constructor TbsPngImages.Create(ALista: TPersistent);
begin
  inherited Create(ALista, TbsPngImageItem);
  FLista := ALista;
end;

function TbsPngImages.GetItem(Index: Integer): TbsPngImageItem;
begin
  Result := TbsPngImageItem(inherited Items[Index]);
end;

procedure TbsPngImages.SetItem(Index: Integer; AValue: TbsPngImageItem);
begin
  inherited Items[Index] := AValue;
end;

{ TbsPngImageList }

constructor TbsPngImageList.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FPngImages := TbsPngImages.Create(Self);
end;

destructor TbsPngImageList.Destroy;
begin
  FPngImages.Free;
  inherited Destroy;
end;

procedure TbsPngImageList.SetPngWidth(AValue: Integer);
begin
  FPngWidth := AValue;
  if AValue > 0 then
    Width := AValue;
end;

procedure TbsPngImageList.SetPngHeight(AValue: Integer);
begin
  FPngHeight := AValue;
  if AValue > 0 then
    Height := AValue;
end;

procedure TDM.CriaDataSet(cds: TBufDataset);
begin
  if cds.Active then Exit;
  if (cds.FieldDefs.Count > 0) or (cds.Fields.Count > 0) then
    cds.CreateDataSet;
end;

destructor TProgressDialogStub.Destroy;
begin
  Close;
  inherited Destroy;
end;

procedure TProgressDialogStub.SetCaption(const AValue: string);
begin
  FCaption := AValue;
  if Assigned(FJanela) then
    FJanela.Caption := AValue;
end;

procedure TProgressDialogStub.SetLabelCaption(const AValue: string);
begin
  FLabelCaption := AValue;
  if Assigned(FRotulo) then
    FRotulo.Caption := AValue;
end;

procedure TProgressDialogStub.SetValue(AValue: Integer);
begin
  FValue := AValue;
  AtualizaBarra;
end;

procedure TProgressDialogStub.SetMaxValue(AValue: Integer);
begin
  FMaxValue := AValue;
  AtualizaBarra;
end;

procedure TProgressDialogStub.AtualizaBarra;
var
  maximo, posicao: Integer;
begin
  if not Assigned(FBarra) then
    Exit;
  maximo := FMaxValue;
  if (maximo < 1) then
    maximo := 1;
  posicao := FValue;
  if (posicao > maximo) then
    posicao := maximo;
  if (posicao < 0) then
    posicao := 0;
  { so marca para pintar: a pintura sai no Bombeia ou no ProcessMessages de
    quem chamou, uma vez so, por mais avisos de bytes que cheguem }
  if (FBarra.Max <> maximo) then
    FBarra.Max := maximo;
  if (FBarra.Position <> posicao) then
    FBarra.Position := posicao;
end;

{ Atende a fila do Qt SEM entrada do usuario: pintura, exposicao e
  temporizadores andam; clique, tecla e o fechar da janela (o Qt trata o
  fechar como entrada) ficam guardados. A fila do QueueAsyncCall do LCL nao
  roda aqui. }
procedure TProgressDialogStub.Bombeia;
begin
{$IFNDEF MSWINDOWS}
  QCoreApplication_processEvents(QEventLoopExcludeUserInputEvents);
{$ELSE}
  if Assigned(FJanela) then
    FJanela.Repaint;
{$ENDIF}
end;

procedure TProgressDialogStub.Esperando(const recebido, total: Int64);
begin
  if ((recebido <> FRecebido) or (total <> FTotal)) then
  begin
    FRecebido := recebido;
    FTotal := total;
    if Assigned(FOnRecebendo) then
      FOnRecebendo(recebido, total);
  end;
  Bombeia;
end;

procedure TProgressDialogStub.Aguarda(ms: Integer);
var
  limite: QWord;
begin
  limite := GetTickCount64 + QWord(ms);
  repeat
    Bombeia;
    Sleep(15);
  until (GetTickCount64 >= limite);
end;

procedure TProgressDialogStub.JanelaCloseQuery(Sender: TObject;
  var CanClose: Boolean);
begin
  { sem botao de fechar, como no Delphi (ShowCloseButton = False): Alt+F4
    num ProcessMessages do meio do caminho nao some com ela antes do fim }
  CanClose := FFechando;
end;

procedure TProgressDialogStub.Execute;
{$IFNDEF MSWINDOWS}
var
  limite: QWord;
  janela: QWindowH;
{$ENDIF}
begin
  if Assigned(FJanela) then
    Exit;

  FFechando := False;
  FRecebido := 0;
  FTotal := -1;

  FJanela := TForm.CreateNew(nil);
  FJanela.BorderStyle := bsDialog;
  FJanela.BorderIcons := [];
  { centro da janela principal: com a projecao em outro monitor, aparece
    onde o operador esta }
  FJanela.Position := poMainFormCenter;
  FJanela.FormStyle := fsStayOnTop;
  FJanela.ClientWidth := 400;
  FJanela.ClientHeight := 92;
  FJanela.Caption := FCaption;
  FJanela.OnCloseQuery := @JanelaCloseQuery;
  { DefaultLabelFont do .dfm (Tahoma, 13 px de celula); sem isto o
    CreateNew deixava a fonte padrao do Qt, monoespacada }
  FJanela.Font.Name := 'Tahoma';
  FJanela.Font.Height := -11;

  FRotulo := TLabel.Create(FJanela);
  FRotulo.AutoSize := False;
  FRotulo.SetBounds(16, 16, FJanela.ClientWidth - 32, 20);
  FRotulo.Caption := FLabelCaption;
  FRotulo.Parent := FJanela;

  FBarra := TProgressBar.Create(FJanela);
  FBarra.SetBounds(16, 48, FJanela.ClientWidth - 32, 24);
  FBarra.Min := 0;
  FBarra.Smooth := True;
  FBarra.BarShowText := True;    { ShowPercent do Delphi }
  FBarra.Parent := FJanela;
{$IFNDEF MSWINDOWS}
  { porcentagem no meio da barra, como no Delphi (o Fusion poe a esquerda) }
  QProgressBar_setAlignment(QProgressBarH(TQtProgressBar(FBarra.Handle).Widget),
    QtAlignCenter);
{$ENDIF}
  AtualizaBarra;

  FJanela.Show;
  BarrasDeProgressoVerdes(FJanela);

  { o Qt so pinta depois da exposicao pelo servidor X (limite de meio
    segundo), mesmo esquema do uProgressoLongo }
{$IFNDEF MSWINDOWS}
  limite := GetTickCount64 + 500;
  repeat
    Bombeia;
    janela := QWidget_windowHandle(TQtWidget(FJanela.Handle).Widget);
    if (janela <> nil) and QWindow_isExposed(janela) then
      Break;
    Sleep(5);
  until (GetTickCount64 > limite);
{$ENDIF}
  FJanela.Repaint;

  HttpEsperando := @Esperando;
end;

procedure TProgressDialogStub.Close;
begin
  if (TMethod(HttpEsperando).Data = Pointer(Self)) then
    HttpEsperando := nil;
  if not Assigned(FJanela) then
    Exit;
  FFechando := True;
  FJanela.Hide;
  FRotulo := nil;
  FBarra := nil;
  FreeAndNil(FJanela);
end;

function TPasswordDialogStub.Execute: Boolean;
var
  s: string;
begin
  { Port: o TbsSkinPasswordDialog vira o InputQuery do LCL com o texto
    mascarado (botoes em PT-BR pelo uTraducaoLCL). Cancelar deixa a senha
    vazia, que o fmMenu trata como desistencia (sem "Senha incorreta"). }
  s := '';
  Result := InputQuery(Caption, PasswordCaption, True, s);
  if Result then
    FPassword := s
  else
    FPassword := '';
end;

function TSkinCollectionStub.GetSkin(Index: Integer): TSkinStub;
begin
  { Lista de skins vazia no stub; descricao em branco. }
  if FSkin = nil then
    FSkin := TSkinStub.Create;
  Result := FSkin;
end;

destructor TSkinCollectionStub.Destroy;
begin
  FreeAndNil(FSkin);
  inherited Destroy;
end;

constructor TbsSkinDataStub.Create;
begin
  inherited Create;
  SkinList := TSkinCollectionStub.Create;
end;

destructor TbsSkinDataStub.Destroy;
begin
  FreeAndNil(SkinList);
  inherited Destroy;
end;

procedure TDM.tmrRelogioTimer(Sender: TObject);
begin
  with fmMenu.fmIndex do
  begin
    { barras entre aspas: sem elas o FPC no Linux troca '/' pelo separador
      padrao dele ('-'), e o Delphi mostra 15/12/2026 }
    spData.Caption := formatdatetime('dd"/"mm"/"yyyy', now());
    spRelogio.Caption := formatdatetime('hh:mm:ss', now());
    if (PageControl1.ActivePage = tsRelogio) or (fMonitorRelogio <> nil) then
    begin
      pnlRelogio.DoubleBuffered := True;
      lmdRelogio.Caption := formatdatetime(cbFormatoHora.Items[cbFormatoHora.ItemIndex], now());
      if fMonitorRelogio <> nil then
      begin
        fMonitorRelogio.lmdRelogio.Caption := lmdRelogio.Caption;
        fMonitorRelogio.pnlRelogio.DoubleBuffered := pnlRelogio.DoubleBuffered;
      end;
    end;

    if (PageControl1.ActivePage = tsCronoCulto) or (fMonitorCronometroCulto <> nil) then
    begin
      pnlEscSB.DoubleBuffered := True;
      if (cbEscSBRelogioFunc.Checked) or (btLigar.Caption <> 'Ligar')
        then lmdEscSb.Caption := formatdatetime(cbFormatoHoraES.Items[cbFormatoHoraES.ItemIndex], Now())
        else lmdEscSb.Caption := formatdatetime(cbFormatoHoraES.Items[cbFormatoHoraES.ItemIndex], StrToTime('00:00:00'));

      if (btLigar.Caption = 'Ligar') then
      begin
        lmdEscSbR.Caption := formatdatetime(cbFormatoTempoES.Items[cbFormatoTempoES.ItemIndex], StrToTime('00:00:00'));
        lblCronoCFim.Caption := '00:00';
      end
      else
      begin
        escSBTempo;
        lblCronoCFim.Caption := FormatDateTime('hh:mm', tEscSBCrono);
      end;

      if fMonitorCronometroCulto <> nil then
      begin
        fMonitorCronometroCulto.lmdEscSb.Caption := lmdEscSb.Caption;
        fMonitorCronometroCulto.lmdEscSbR.Caption := lmdEscSbR.Caption;
        fMonitorCronometroCulto.pnlEscSB.DoubleBuffered := pnlEscSB.DoubleBuffered;
      end;
    end;
  end;
end;

procedure TDM.DataModuleCreate(Sender: TObject);
begin
  progressDialog := TProgressDialogStub.Create(Self);
  progressDialog.OnRecebendo := @HttpRecebendo;
  ColorDialog := TColorDialog.Create(Self);
  DirectoryDialog := TSelectDirectoryDialog.Create(Self);
  OpenDialog := TOpenDialog.Create(Self);
  OpenPictureDialog := TOpenPictureDialog.Create(Self);
  OpenTextFileDialog := TOpenDialog.Create(Self);
  SaveDialog := TSaveDialog.Create(Self);
  SavePictureDialog := TSavePictureDialog.Create(Self);
  SaveTextFileDialog := TSaveDialog.Create(Self);
  PasswordDialog := TPasswordDialogStub.Create(Self);
  PasswordDialog.Caption := 'Modo Desenvolvedor';
  PasswordDialog.PasswordCaption := 'Digite a Senha do Desenvolvedor';
  pwd := TPasswordDialogStub.Create(Self);
  pwd.Caption := 'Acesso Bloqueado';
  pwd.PasswordCaption := 'Digite a senha para continuar:';
  IdHTTP1 := TIdHTTP.Create(Self);
  IdSSLIOHandlerSocketOpenSSL1 := TIdSSLIOHandlerSocketOpenSSL.Create(Self);
  IdHTTP1.IOHandler := IdSSLIOHandlerSocketOpenSSL1;
  IdHTTP1.OnWork := @IdHTTP1Work;
  IdHTTP1.OnWorkBegin := @IdHTTP1WorkBegin;
  IdHTTP1.HandleRedirects := True;
  IdHTTP1.Request.UserAgent := 'Mozilla/3.0 (compatible; Indy Library)';
  IdDecoderMIME := TIdDecoderMIME.Create(Self);
  imCapas := TImageList.Create(Self);
  ico_doxologia := TImageList.Create(Self);
  ico_on_canais := TImageList.Create(Self);
  ico_on_playlists := TImageList.Create(Self);
  ico_on_videos := TImageList.Create(Self);
  ico_janela_clk := TImageList.Create(Self);
  ico_janela_hot := TImageList.Create(Self);
  bsSkinData1 := TbsSkinDataStub.Create;
  CriaDataSet(cdsVideosOnPerso);
  CriaDataSet(cdsFavoritos);
  CriaDataSet(cdsSLIDE_MUSICA2);
  CriaDataSet(cdsItensAgendadosClone);
  CriaDataSet(cdsSLIDE_MUSICA);
  { antes de abrir: o LoadFromFile posterior nao reabre o dataset }
  cdsItensAgendados.AfterOpen := @ItensAgendadosAfterOpen;
  CriaDataSet(cdsItensAgendados);
  cdsCategoriasItensAgendados.AfterOpen := @CategoriasAgendadosAfterOpen;
  CriaDataSet(cdsCategoriasItensAgendados);
  { ordem do Delphi (no fmMenu so era aplicada com o dataset fechado, o que
    nunca acontecia: o DM ja os cria abertos) }
  cdsCategoriasItensAgendados.IndexFieldNames := 'NOME';
  cdsItensAgendados.IndexFieldNames := 'DATA';
  cdsItensAgendadosClone.IndexFieldNames := 'DATA';
  CriaDataSet(cdsCOLETANEAS_PERSO);
  CriaDataSet(cdsBIBLIA_HISTORICO);
  CriaDataSet(cdsArquivos);
  CriaDataSet(cdsCOLETANEAS_PERSO_IMP);
  CriaDataSet(cdsMonitores);
end;

{ Data dos itens agendados como no Delphi (dd/mm/aaaa). No Linux o FPC nao le
  o formato de data do sistema (sem a unit clocale) e o padrao dele mostrava
  "10-1-27" na grade. As barras vao entre aspas para nao virarem o separador
  do FPC ('-'). So muda o texto exibido: gravacao e comparacoes usam a data. }
procedure TDM.ItensAgendadosAfterOpen(DataSet: TDataSet);
var
  campo: TField;
begin
  campo := DataSet.FindField('DATA');
  if campo is TDateTimeField then
    TDateTimeField(campo).DisplayFormat := 'dd"/"mm"/"yyyy';
end;

{ a grade mostra so o nome, como no Delphi; a cada reabertura do arquivo os
  campos sao recriados e o ID voltaria a aparecer }
procedure TDM.CategoriasAgendadosAfterOpen(DataSet: TDataSet);
var
  campo: TField;
begin
  campo := DataSet.FindField('ID');
  if campo <> nil then
    campo.Visible := False;
end;

procedure TDM.ClientDataSetSaveToFile(DataSet: TDataSet);
var
  nome, arquivo: string;
begin
  nome := DataSet.Name;
  if nome = 'cdsCategoriasItensAgendados'
    then arquivo := fmMenu.fmIndex.dir_dados + 'itensAgendadosCategorias.xml'
  else if nome = 'cdsItensAgendados'
    then arquivo := fmMenu.fmIndex.dir_dados + 'itensAgendados.xml'
  else if nome = 'cdsCOLETANEAS_PERSO'
    then arquivo := fmMenu.fmIndex.dir_dados + 'coletaneasUsuario.xml'
  else if nome = 'cdsFavoritos'
    then arquivo := fmMenu.fmIndex.dir_dados + 'favoritos.xml'
  else if nome = 'cdsVideosOnPerso'
    then arquivo := fmMenu.fmIndex.dir_dados + 'videosOnUsuario.xml';

  TBufDataset(FindComponent(nome)).MergeChangeLog;
  { itens agendados: XML no formato do TClientDataSet (data "aaaammdd"),
    legivel tambem pelo LouvorJA do Windows; os demais seguem como antes }
  if (nome = 'cdsItensAgendados') or (nome = 'cdsCategoriasItensAgendados') then
    GravaXML(TBufDataset(FindComponent(nome)), arquivo)
  else
    TBufDataset(FindComponent(nome)).SaveToFile(arquivo, dfXML);

  { CarregaXML: o LoadFromFile do TBufDataset aberto nao relia o arquivo e o
    clone (dias marcados no calendario) ficava vazio }
  if nome = 'cdsItensAgendados'
    then CarregaXML(cdsItensAgendadosClone, arquivo);
end;

procedure TDM.IdHTTP1Work(ASender: TObject; AWorkMode: TWorkMode;
  AWorkCount: Int64);
begin
  if AWorkCount >= progressDialog.MaxValue then
    progressDialog.MaxValue := AWorkCount + 1;

  progressDialog.Value := AWorkCount;
  fmMenu.fmIndex.buffer := AWorkCount;
end;

{ Bytes da requisicao feita com a janela aberta (uHttpClient numa thread
  auxiliar): mesmo efeito do OnWorkBegin/OnWork do IdHTTP1 no Delphi -- barra
  pelos bytes e fmIndex.buffer, que o carregaParams grava como estimativa do
  tamanho para a proxima vez. }
procedure TDM.HttpRecebendo(const recebido, total: Int64);
begin
  if (total > 0) then
    IdHTTP1WorkBegin(nil, wmRead, total);
  if (recebido > 0) then
    IdHTTP1Work(nil, wmRead, recebido);
end;

procedure TDM.IdHTTP1WorkBegin(ASender: TObject; AWorkMode: TWorkMode;
  AWorkCountMax: Int64);
begin
  if (AWorkCountMax > 0) then
    progressDialog.MaxValue := AWorkCountMax;
end;

procedure TDM.tmrBuscaTimer(Sender: TObject);
begin
  tmrBusca.Enabled := False;
  fmMenu.fmIndex.buscaMusicas();
end;

procedure TDM.tmrSairTimer(Sender: TObject);
begin
  Application.Terminate;
end;

procedure TDM.tmrCronoTimer(Sender: TObject);
var
  MyHora, MyMinuto, MySegundo, MyMiliSegundo: Word;
  Segundos: integer;
begin
  with fmMenu.fmIndex do
  begin
    if rbDirecao.ItemIndex = 0 then
    begin
      tCronoT := tCrono + Now - tCronoOld;
      lmdCrono.Caption := FormatDateTime(cbFormatoTempoCrono.Items[cbFormatoTempoCrono.ItemIndex], tCrono + Now - tCronoOld);
      if (gCrono.Max <= 1) then
        gCrono.Max := 1000;
      gCrono.Position := gCrono.Position + 1;
      gCrono.Max := gCrono.Max + 2;
      if fMonitorCronometro <> nil then
      begin
        fMonitorCronometro.lmdCrono.Caption := lmdCrono.Caption;
        fMonitorCronometro.gCrono.Position := gCrono.Position;
        fMonitorCronometro.gCrono.Max := gCrono.Max;
        fMonitorCronometro.pnlCrono.DoubleBuffered := pnlCrono.DoubleBuffered;
      end;
    end
    else
    begin
      tCronoT := tCrono - (Now - tCronoOld);
      lmdCrono.Caption := FormatDateTime(cbFormatoTempoCrono.Items[cbFormatoTempoCrono.ItemIndex], tCrono - (Now - tCronoOld));

      DecodeTime(tCrono - (Now - tCronoOld), MyHora, MyMinuto, MySegundo, MyMiliSegundo);
      Segundos := MyMiliSegundo + (MySegundo * 1000) + (MyMinuto * 60000) + (MyHora * 3600000);
      if (Segundos > gCrono.Max) then
        gCrono.Max := Segundos;
      gCrono.Position := Segundos;

      if fMonitorCronometro <> nil then
      begin
        fMonitorCronometro.lmdCrono.Caption := lmdCrono.Caption;
        fMonitorCronometro.gCrono.Position := gCrono.Position;
        fMonitorCronometro.gCrono.Max := gCrono.Max;
        fMonitorCronometro.pnlCrono.DoubleBuffered := pnlCrono.DoubleBuffered;
      end;

      if tCronoT <= 0 then
      begin
        tmrCrono.Enabled := false;
        lmdCrono.Caption := FormatDateTime(cbFormatoTempoCrono.Items[cbFormatoTempoCrono.ItemIndex], StrToTime('00:00:00'));
        if fMonitorCronometro <> nil then
          fMonitorCronometro.lmdCrono.Caption := lmdCrono.Caption;
        if tsCronometro.TabVisible = false then
          abrePagina(tsCronometro);
        PageControl1.ActivePage := tsCronometro;
        //application.messagebox('Tempo esgotado!', PChar(TITULO + ' - Cronometro'), mb_ok + mb_iconinformation);
        btZerarCrono.Tag := 1;
        //Sender aqui e o proprio tmrCrono; a rotina espera o botao
        btZerarCronoClick(btZerarCrono);
      end;
    end;
  end;
end;

procedure TDM.tmrMediaPlayerTimer(Sender: TObject);
begin
  with fmMenu.fmIndex do
  begin
    if audioESTocando then
      Exit;

    paraAudioES;
    btOuvir.Caption := 'Ouvir';
    btOuvir.Down := False;
    btOuvir.ImageIndex := 7;
    tmrMediaPlayer.Enabled := false;
  end;
end;

procedure TDM.tmrPlayerTimer(Sender: TObject);
begin
  //Video online: o estado vem do navegador e chega de forma assincrona, entao
  //aqui se le o ultimo valor recebido e se pede o proximo
  if (fmMenu.fmIndex.origemPlayer = 'YOUTUBE') then
  begin
    if (fVideoOn = nil) or (not fVideoOn.Ativo) then
    begin
      //O mpv saiu: le o estado final antes de fechar o painel, para uma
      //falha (sem internet, video indisponivel, yt-dlp) virar mensagem em
      //vez de o video sumir sem explicacao
      if (fVideoOn <> nil) then
        fVideoOn.consultaEstado;
      //consultaEstado pode ter reaberto o video (links do cache vencidos)
      if (fVideoOn = nil) or (not fVideoOn.Ativo) then
      begin
        fmMenu.fmIndex.btplFecharClick(Sender);
        Exit;
      end;
    end;

    {
      So atribui o que mudou de fato. Estes controles repintam a cada
      atribuicao, mesmo recebendo o valor que ja tinham, e este timer roda
      quatro vezes por segundo - era isso que fazia os botoes piscarem.
    }
    fmMenu.fmIndex.AtualizaTempoPlayer(fVideoOn.tempoAtual, fVideoOn.duracao);
    //Transmissao ao vivo: a "duracao" e a janela de DVR, que cresce, e a
    //posicao fica em 0 - a barra pareceria travada no inicio. Fica cheia
    //(na borda ao vivo), sem busca (ver pbPlayerMouseUp)
    if fmMenu.fmIndex.PlayerAoVivo then
    begin
      if (fmMenu.fmIndex.pbPlayer.Max <> 1) then
        fmMenu.fmIndex.pbPlayer.Max := 1;
      if (fmMenu.fmIndex.pbPlayer.Position <> 1) then
        fmMenu.fmIndex.pbPlayer.Position := 1;
    end
    else if (fVideoOn.duracao > 0) then
    begin
      if (fmMenu.fmIndex.pbPlayer.Max <> Round(fVideoOn.duracao * 1000)) then
        fmMenu.fmIndex.pbPlayer.Max := Round(fVideoOn.duracao * 1000);
      if (fmMenu.fmIndex.pbPlayer.Position <> Round(fVideoOn.tempoAtual * 1000)) then
        fmMenu.fmIndex.pbPlayer.Position := Round(fVideoOn.tempoAtual * 1000);
    end;

    //Os botoes acompanham o que o operador fizer pelo proprio video, mas so
    //depois de o navegador informar algum estado: antes disso o estado e -1 e
    //os botoes piscariam para "pausado" logo na abertura
    if (fVideoOn.estado >= 0) then
    begin
      //O SetDown da biblioteca repinta sempre e, em botao agrupado, ainda
      //manda os vizinhos do painel repintarem junto
      if (fmMenu.fmIndex.btplPlay.Down <> fVideoOn.tocando) then
        fmMenu.fmIndex.btplPlay.Down := fVideoOn.tocando;
      if (fmMenu.fmIndex.btplPause.Down = fVideoOn.tocando) then
        fmMenu.fmIndex.btplPause.Down := not fVideoOn.tocando;
    end;

    if fVideoOn.terminou then
      fmMenu.fmIndex.btplFecharClick(Sender)
    else
      fVideoOn.consultaEstado;

    Exit;
  end;

  if (fmMenu.fmIndex.origemPlayer = 'BASS') then
  begin
    fmMenu.fmIndex.playerBassTick(Sender);
    Exit;
  end;

  fmMenu.fmIndex.pbPlayer.Position := fmMenu.fmIndex.MediaPlayer1.Position;
  if fmMenu.fmIndex.MediaPlayer1.Position >= fmMenu.fmIndex.MediaPlayer1.Length
    then fmMenu.fmIndex.btplFecharClick(Sender);
end;

procedure TDM.tmrSortearTimer(Sender: TObject);
var
  sorteado: string;
begin
  with fmMenu.fmIndex do
  begin
    if vSorteioAnimFim <= Now then
    begin
      pnlSorteio.DoubleBuffered := False;
      tmrSortear.Enabled := false;

      btLimpaSorteio.Enabled := true;
      btSortear.Enabled := true;
      btLimpaSorteioReinicia.Enabled := true;
      btLimpaSorteioLimpa.Enabled := true;
      btAddSorteio.Enabled := true;

      sorteado := opNumSorteado.Text;
      lmdSorteio.Caption := sorteado;

      lbSorteio.ItemIndex := StrToInt(vlSorteio.Strings.Values[sorteado]);
      lbSorteio.Checked[lbSorteio.ItemIndex] := True;
      lbSorteioItemCheckClick(Sender);

      lbSorteado.Items.Insert(0, sorteado);

      SorteioContador();
      gSorteio.Position := gSorteio.Max;

      if fMonitorSorteio <> nil then
      begin
        fMonitorSorteio.lmdSorteio.Caption := lmdSorteio.Caption;
        fMonitorSorteio.lbSorteio.Items := lbSorteio.Items;
        fMonitorSorteio.lbSorteio.ItemIndex := lbSorteio.ItemIndex;
        fMonitorSorteio.lbSorteado.Items := lbSorteado.Items;
        fMonitorSorteio.lbSorteado.ItemIndex := lbSorteado.ItemIndex;
        fMonitorSorteio.gSorteio.Max := gSorteio.Max;
        fMonitorSorteio.gSorteio.Min := gSorteio.Min;
        fMonitorSorteio.gSorteio.Position := gSorteio.Position;
        fMonitorSorteio.pnlSorteio.DoubleBuffered := pnlSorteio.DoubleBuffered;
      end;
    end
    else
    begin
      btLimpaSorteio.Enabled := false;
      btSortear.Enabled := false;
      btLimpaSorteioReinicia.Enabled := false;
      btLimpaSorteioLimpa.Enabled := false;
      btAddSorteio.Enabled := false;

      lmdSorteio.Caption := opNumSorteado.Text;
      gSorteio.Position := Integer(Trunc(now * 10000000000));

      if fMonitorSorteio <> nil then
      begin
        fMonitorSorteio.lmdSorteio.Caption := lmdSorteio.Caption;
        fMonitorSorteio.gSorteio.Max := gSorteio.Max;
        fMonitorSorteio.gSorteio.Min := gSorteio.Min;
        fMonitorSorteio.gSorteio.Position := gSorteio.Position;
        fMonitorSorteio.pnlSorteio.DoubleBuffered := pnlSorteio.DoubleBuffered;
      end;
    end;
  end;
end;

procedure TDM.tmrSorteioTimer(Sender: TObject);
var
  Rnd: integer;
begin
  with fmMenu.fmIndex do
  begin
    if vlSorteio.Strings.Count > 0 then
    begin
      Rnd := 0 + Random(vlSorteio.Strings.Count);
      opNumSorteado.Text := vlSorteio.Cells[0, Rnd + 1];
      opNumIndice.Text := IntToStr(Rnd);
    end;
  end;
end;

procedure TDM.tmrVersaoTimer(Sender: TObject);
var
  versao_atu: TStringList;
  versao_hlp: TStringList;
begin
  with fmMenu.fmIndex do
  begin
    tmrVersao.Enabled := False;
    { Chave temporaria em fmMenu: desligada, nao abre o dialogo de nova versao
      no arranque (ver VerificaNovaVersaoNoInicio). }
    verVersao(fmMenu.VerificaNovaVersaoNoInicio);

    if (tmrSair.Enabled) then
      Exit;

    if lerParam('Config', 'AbreHelp', '0') <> lblVersao.Caption then
    begin
      atualizaIgnoreAlbum;
      DM.qrALBUM_ATIV.Close;
      DM.qrALBUM_ATIV.Open;
      DM.qrALBUM_INATIV.Close;
      DM.qrALBUM_INATIV.Open;

      fIniciando.AppCreateForm(TfArquivosFalta, fArquivosFalta);
      fArquivosFalta.ShowModal;

      versao_atu := TStringList.Create;
      versao_atu.Delimiter := '.';
      versao_atu.DelimitedText := VersaoExe;

      versao_hlp := TStringList.Create;
      versao_hlp.Delimiter := '.';
      versao_hlp.DelimitedText := lerParam('Config', 'AbreHelp', '0.0.0.0');

      if (versao_atu[0] <> versao_hlp[0])
        or (versao_atu[1] <> versao_hlp[1]) then
      begin
        fIniciando.AppCreateForm(TfHelp, fHelp);
        fHelp.tabPage := '';
        fHelp.ShowModal;
      end;

      versao_atu.Free;
      versao_hlp.Free;

      gravaParam('Config', 'AbreHelp', lblVersao.Caption);
    end;

    if (fTransmitir.ckSrvConectar.Checked) then
      if (fTransmitir.btServidor.ImageIndex = 8) then
        fTransmitir.btServidorClick(Sender);
  end;
end;

initialization
  RegisterClasses([TbsPngImageList]);

end.
