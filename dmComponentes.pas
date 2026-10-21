unit dmComponentes;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, Controls, DB, BufDataset, sqldb, sqlite3conn, ExtCtrls,
  Forms, Dialogs, extdlgs, LCLType, LCLIntf, IdHTTP, IdCoderMIME;

type
  { Stub do dialogo de senha do bsSkin (bsPasswordDialog). }
  TPasswordDialogStub = class(TComponent)
  private
    FPassword: string;
  public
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

  { Stub do TntProgressDialog do Delphi (progresso de downloads).
    Era modal (Execute); no fmMenu o codigo continua no mesmo metodo apos
    Execute e chama Close depois, entao o stub so guarda estado. }
  TProgressDialogStub = class(TComponent)
  private
    FCaption: string;
    FLabelCaption: string;
    FValue: Integer;
    FMaxValue: Integer;
  public
    procedure Execute;
    procedure Close;
    property Caption: string read FCaption write FCaption;
    property LabelCaption: string read FLabelCaption write FLabelCaption;
    property Value: Integer read FValue write FValue;
    property MaxValue: Integer read FMaxValue write FMaxValue;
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
    IdDecoderMIME: TIdDecoderMIME;
    imCapas: TImageList;
    ico_doxologia: TImageList;
    ico_on_canais: TImageList;
    ico_on_playlists: TImageList;
    ico_on_videos: TImageList;
    ico_janela_clk: TImageList;
    ico_janela_hot: TImageList;
    ico_16x16: TImageList;
    bsSkinData1: TbsSkinDataStub;
    procedure tmrRelogioTimer(Sender: TObject);
    procedure tmrSairTimer(Sender: TObject);
    procedure ClientDataSetSaveToFile(DataSet: TDataSet);
    procedure tmrBuscaTimer(Sender: TObject);
    procedure DataModuleCreate(Sender: TObject);
  private
    procedure CriaDataSet(cds: TBufDataset);
  public
    { Public declarations }
  end;

var
  DM: TDM;

implementation

uses
  fmStubs, xmldatapacketreader;

{$R *.lfm}

procedure TDM.CriaDataSet(cds: TBufDataset);
begin
  if cds.Active then Exit;
  if (cds.FieldDefs.Count > 0) or (cds.Fields.Count > 0) then
    cds.CreateDataSet;
end;

procedure TProgressDialogStub.Execute;
begin
  { TODO UNIX: dialog de progresso real nao portado (ver classe). }
end;

procedure TProgressDialogStub.Close;
begin
end;

function TPasswordDialogStub.Execute: Boolean;
begin
  { TODO UNIX: dialog de senha do skin nao portado: cancela (senha fica vazia
    e o fmMenu aborta o acesso, caminho ja tratado). }
  Result := False;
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
  with fmIndex do
  begin
    spData.Caption := formatdatetime('dd/mm/yyyy', now());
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
  ColorDialog := TColorDialog.Create(Self);
  DirectoryDialog := TSelectDirectoryDialog.Create(Self);
  OpenDialog := TOpenDialog.Create(Self);
  OpenPictureDialog := TOpenPictureDialog.Create(Self);
  OpenTextFileDialog := TOpenDialog.Create(Self);
  SaveDialog := TSaveDialog.Create(Self);
  SavePictureDialog := TSavePictureDialog.Create(Self);
  SaveTextFileDialog := TSaveDialog.Create(Self);
  PasswordDialog := TPasswordDialogStub.Create(Self);
  pwd := TPasswordDialogStub.Create(Self);
  IdHTTP1 := TIdHTTP.Create(Self);
  IdDecoderMIME := TIdDecoderMIME.Create(Self);
  imCapas := TImageList.Create(Self);
  ico_doxologia := TImageList.Create(Self);
  ico_on_canais := TImageList.Create(Self);
  ico_on_playlists := TImageList.Create(Self);
  ico_on_videos := TImageList.Create(Self);
  ico_janela_clk := TImageList.Create(Self);
  ico_janela_hot := TImageList.Create(Self);
  ico_16x16 := TImageList.Create(Self);
  bsSkinData1 := TbsSkinDataStub.Create;
  CriaDataSet(cdsVideosOnPerso);
  CriaDataSet(cdsFavoritos);
  CriaDataSet(cdsSLIDE_MUSICA2);
  CriaDataSet(cdsItensAgendadosClone);
  CriaDataSet(cdsSLIDE_MUSICA);
  CriaDataSet(cdsItensAgendados);
  CriaDataSet(cdsCategoriasItensAgendados);
  CriaDataSet(cdsCOLETANEAS_PERSO);
  CriaDataSet(cdsBIBLIA_HISTORICO);
  CriaDataSet(cdsArquivos);
  CriaDataSet(cdsCOLETANEAS_PERSO_IMP);
  CriaDataSet(cdsMonitores);
end;

procedure TDM.ClientDataSetSaveToFile(DataSet: TDataSet);
var
  nome, arquivo: string;
begin
  nome := DataSet.Name;
  if nome = 'cdsCategoriasItensAgendados'
    then arquivo := fmIndex.dir_dados + 'itensAgendadosCategorias.xml'
  else if nome = 'cdsItensAgendados'
    then arquivo := fmIndex.dir_dados + 'itensAgendados.xml'
  else if nome = 'cdsCOLETANEAS_PERSO'
    then arquivo := fmIndex.dir_dados + 'coletaneasUsuario.xml'
  else if nome = 'cdsFavoritos'
    then arquivo := fmIndex.dir_dados + 'favoritos.xml'
  else if nome = 'cdsVideosOnPerso'
    then arquivo := fmIndex.dir_dados + 'videosOnUsuario.xml';

  TBufDataset(FindComponent(nome)).MergeChangeLog;
  TBufDataset(FindComponent(nome)).SaveToFile(arquivo, dfXML);

  if nome = 'cdsItensAgendados'
    then cdsItensAgendadosClone.LoadFromFile(arquivo, dfXML);
end;

procedure TDM.tmrBuscaTimer(Sender: TObject);
begin
  tmrBusca.Enabled := False;
  fmIndex.buscaMusicas();
end;

procedure TDM.tmrSairTimer(Sender: TObject);
begin
  Application.Terminate;
end;

end.
