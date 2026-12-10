unit fmLiturgia;

{ Port de fmLiturgia.pas/.dfm (Delphi + BusinessSkinForm + FireDAC/ADO).

  Edicao de item de liturgia: janela de titulo normal, centralizada, 686x167.
  A linha superior tem Tipo de Item, Nome do Item e Cor. Abaixo fica um painel
  por tipo; so o painel do tipo escolhido aparece:
    Anotacao        -> Anotacao
    Arquivo/Diretorio -> Arquivo/Diretorio + botoes Arquivo e Diretorio
    Categoria       -> so a linha superior (como no Delphi)
    Itens Agendados -> Item (sem Nome do Item)
    Musica          -> radio "A musica sera escolhida na hora" ou lista de hinos
    Site            -> Site + botao Testar link
  Os botoes Adicionar/Excluir ficam na faixa inferior.

  Contrato publico mantido: id, arquivoInicial. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls, Buttons,
  LCLType, Dialogs;

type
  TfLiturgia = class(TForm)
    Panel1: TPanel;
    pnlTopo: TPanel;
    lblTipo: TLabel;
    cbItens: TComboBox;
    lblItem: TLabel;
    txtItem: TEdit;
    lblCor: TLabel;
    csCor: TPanel;
    pnlCorpo: TPanel;
    pnlAnotacoes: TPanel;
    lblAnotacao: TLabel;
    edtAnotacao: TEdit;
    pnlSite: TPanel;
    lblSite: TLabel;
    urlSite: TEdit;
    btTestarLink: TSpeedButton;
    pnlArquivo: TPanel;
    lblArquivo: TLabel;
    edtDiretorio: TEdit;
    btArquivoDlg: TSpeedButton;
    btDiretorioDlg: TSpeedButton;
    edtDiretorioInfo: TEdit;
    pnlItensAgendados: TPanel;
    lblItemAgendado: TLabel;
    dblItem: TComboBox;
    pnlHinos: TPanel;
    opcHinosOpc1: TRadioButton;
    pnlHinosOpc1: TPanel;
    skLitLabel: TLabel;
    dbLitHinoLista: TComboBox;
    bsSkinSpeedButton1: TSpeedButton;
    imgCapa: TImage;
    pnlRodape: TPanel;
    btDel: TSpeedButton;
    btAdd: TSpeedButton;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormActivate(Sender: TObject);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure cbItensChange(Sender: TObject);
    procedure csCorClick(Sender: TObject);
    procedure opcHinosOpc1Click(Sender: TObject);
    procedure btTestarLinkClick(Sender: TObject);
    procedure urlSiteExit(Sender: TObject);
    procedure edtDiretorioEnter(Sender: TObject);
    procedure edtDiretorioExit(Sender: TObject);
    procedure btArquivoDlgClick(Sender: TObject);
    procedure btDiretorioDlgClick(Sender: TObject);
    procedure btBuscaMusicaClick(Sender: TObject);
    procedure btDelClick(Sender: TObject);
    procedure btAddClick(Sender: TObject);
  private
    { Chaves (ID) de cada item dos combos, na mesma ordem dos Items }
    FIdsAgendados: TStringList;
    FIdsHinos: TStringList;
    { Subtipo de cada hino (hasd/ja/div), na mesma ordem dos Items }
    FSubHinos: TStringList;
    procedure CarregaItensAgendados;
    procedure CarregaHinos;
    procedure ConfiguraIcone(btn: TSpeedButton; indice: Integer);
    function ValidaURL(const url: string): string;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure ajustaOpcoesArquivo;
  public
    id: string;
    arquivoInicial: string;
  end;

var
  fLiturgia: TfLiturgia;

implementation

{$R *.lfm}

uses
  fmMenu, fmBuscaMusica, fmIniciando, dmComponentes, sqldb, uXMLClientDataSet,
  uCamposEstilo;

const
  AVISO_SEM_PASTA =
    'Na guia Avulsa só é possível usar arquivos, não pastas.' + LineEnding +
    LineEnding +
    'A liturgia avulsa é guardada dentro do pacote .llja, e uma pasta não ' +
    'pode viajar dentro dele.';

function ChaveSelecionada(cb: TComboBox; ids: TStringList): string;
begin
  Result := '';
  if (cb.ItemIndex >= 0) and (cb.ItemIndex < ids.Count) then
    Result := ids[cb.ItemIndex];
end;

procedure SelecionaChave(cb: TComboBox; ids: TStringList; const chave: string);
begin
  cb.ItemIndex := ids.IndexOf(chave);
end;

procedure Aviso(const msg: string);
begin
  Application.MessageBox(PChar(msg), fmMenu.fmIndex.TITULO, MB_OK or MB_ICONEXCLAMATION);
end;

function IndiceDoTipo(const tipo: string): Integer;
begin
  if tipo = 'anotacao' then Result := 0
  else if tipo = 'arquivo' then Result := 1
  else if tipo = 'categoria' then Result := 2
  else if tipo = 'itensagendados' then Result := 3
  else if tipo = 'musica' then Result := 4
  else if tipo = 'site' then Result := 5
  else Result := -1;
end;

procedure TfLiturgia.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  if fmMenu.fmIndex.ckMesmaJanela.Checked then
    Exit;
  Params.WndParent := 0;
end;

procedure TfLiturgia.FormCreate(Sender: TObject);
begin
  FIdsAgendados := TStringList.Create;
  FIdsHinos := TStringList.Create;
  FSubHinos := TStringList.Create;
  { no Breeze o combo e o campo do topo passam dos 29 px do .dfm }
  PainelCresceComFilhos(pnlTopo);

  cbItens.Items.Clear;
  cbItens.Items.Add('Anotação');
  cbItens.Items.Add('Arquivo/Diretório');
  cbItens.Items.Add('Categoria');
  cbItens.Items.Add('Itens Agendados');
  cbItens.Items.Add('Música');
  cbItens.Items.Add('Site');
  cbItens.ItemIndex := -1;

  lblAnotacao.Caption := 'Anotação:';
  lblSite.Caption := 'Site:';
  lblArquivo.Caption := 'Arquivo/Diretório:';
  lblItemAgendado.Caption := 'Item:';
  opcHinosOpc1.Caption := 'A música será escolhida na hora';
  skLitLabel.Caption := 'Música:';
  btTestarLink.Caption := ' Testar link';
  btArquivoDlg.Caption := ' Arquivo';
  btDiretorioDlg.Caption := ' Diretório';
  bsSkinSpeedButton1.Caption := '...';

  { Combos e campos herdam a fonte dos rotulos (a fonte padrao do app);
    sem isso o Qt usa uma monoespacada para o texto de entrada. }
  cbItens.Font.Name := Screen.SystemFont.Name;
  txtItem.Font.Name := Screen.SystemFont.Name;
  edtAnotacao.Font.Name := Screen.SystemFont.Name;
  urlSite.Font.Name := Screen.SystemFont.Name;
  edtDiretorio.Font.Name := Screen.SystemFont.Name;
  dblItem.Font.Name := Screen.SystemFont.Name;
  dbLitHinoLista.Font.Name := Screen.SystemFont.Name;
end;

procedure TfLiturgia.FormDestroy(Sender: TObject);
begin
  FSubHinos.Free;
  FIdsHinos.Free;
  FIdsAgendados.Free;
end;

procedure TfLiturgia.ConfiguraIcone(btn: TSpeedButton; indice: Integer);
var
  bmp: TBitmap;
begin
  bmp := TBitmap.Create;
  try
    try
      DM.ico_24x24.GetBitmap(indice, bmp);
      btn.Glyph := bmp;
    except
      // sem icone: o botao continua apenas com o texto
    end;
  finally
    bmp.Free;
  end;
end;

function TfLiturgia.ValidaURL(const url: string): string;
begin
  Result := url;
  if (Copy(url, 1, 7) <> 'http://') and
     (Copy(url, 1, 8) <> 'https://') and
     (Copy(url, 1, 6) <> 'ftp://') then
    Result := 'http://' + url;
end;

procedure TfLiturgia.FormActivate(Sender: TObject);
var
  tipo: string;
  arq: string;
begin
  pnlAnotacoes.Visible := False;
  pnlArquivo.Visible := False;
  pnlSite.Visible := False;
  pnlItensAgendados.Visible := False;
  pnlHinos.Visible := False;

  if Trim(id) = '' then
  begin
    btAdd.Caption := ' Adicionar';
    ConfiguraIcone(btAdd, 44);
    btDel.Visible := False;
  end
  else
  begin
    btAdd.Caption := ' Salvar';
    ConfiguraIcone(btAdd, 2);
    btDel.Visible := True;
  end;

  arq := fmMenu.fmIndex.arq_liturgia;
  tipo := fmMenu.fmIndex.lerParam(id, 'tipo', '', arq);

  if tipo = 'anotacao' then
    edtAnotacao.Text := fmMenu.fmIndex.lerParam(id, 'subitem', '', arq)
  else
    edtAnotacao.Text := '';

  if tipo = 'site' then
    urlSite.Text := fmMenu.fmIndex.lerParam(id, 'url', '', arq)
  else
    urlSite.Text := '';

  if tipo = 'arquivo' then
  begin
    edtDiretorio.Text := fmMenu.fmIndex.lerParam(id, 'dir', '', arq);
    edtDiretorioInfo.Text := fmMenu.fmIndex.lerParam(id, 'dir_info', '', arq);
    edtDiretorio.SelStart := Length(edtDiretorio.Text);
  end
  else
  begin
    edtDiretorio.Text := '';
    edtDiretorioInfo.Text := '';
  end;

  opcHinosOpc1.Checked := (fmMenu.fmIndex.lerParam(id, 'escolha', '0', arq) = '1');
  txtItem.Text := fmMenu.fmIndex.lerParam(id, 'item', '', arq);
  csCor.Color := StringToColor(fmMenu.fmIndex.lerParam(id, 'cor', '$004F0000', arq));

  cbItens.ItemIndex := IndiceDoTipo(tipo);
  cbItensChange(Sender);

  if tipo = 'itensagendados' then
    SelecionaChave(dblItem, FIdsAgendados, fmMenu.fmIndex.lerParam(id, 'id', '', arq))
  else
    dblItem.ItemIndex := -1;

  SelecionaChave(dbLitHinoLista, FIdsHinos, fmMenu.fmIndex.lerParam(id, 'musica', '-1', arq));

  // Pre-preenchimento via arrastar arquivo para a liturgia
  if (Trim(arquivoInicial) <> '') and (Trim(id) = '') then
  begin
    cbItens.ItemIndex := 1;
    cbItensChange(nil);
    edtDiretorio.Text := arquivoInicial;
    edtDiretorioExit(nil);
    arquivoInicial := '';
    if txtItem.CanFocus then txtItem.SetFocus;
  end;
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

  pnlAnotacoes.Visible      := (idx = 0);
  pnlArquivo.Visible        := (idx = 1);
  pnlItensAgendados.Visible := (idx = 3);
  pnlHinos.Visible          := (idx = 4);
  pnlSite.Visible           := (idx = 5);

  // Itens Agendados escolhe o item na lista, entao nao tem nome proprio
  lblItem.Visible := not pnlItensAgendados.Visible;
  txtItem.Visible := not pnlItensAgendados.Visible;

  pnlHinosOpc1.Visible := not opcHinosOpc1.Checked;

  ajustaOpcoesArquivo;

  if pnlItensAgendados.Visible then
    CarregaItensAgendados
  else if pnlHinos.Visible then
    CarregaHinos;
end;

procedure TfLiturgia.opcHinosOpc1Click(Sender: TObject);
begin
  pnlHinosOpc1.Visible := not opcHinosOpc1.Checked;
end;

procedure TfLiturgia.csCorClick(Sender: TObject);
var
  dlg: TColorDialog;
begin
  dlg := TColorDialog.Create(Self);
  try
    dlg.Color := csCor.Color;
    if dlg.Execute then
      csCor.Color := dlg.Color;
  finally
    dlg.Free;
  end;
end;

procedure TfLiturgia.CarregaItensAgendados;
var
  atual: string;
begin
  atual := ChaveSelecionada(dblItem, FIdsAgendados);
  try
    if not DM.cdsCategoriasItensAgendados.Active then
    begin
      DM.cdsCategoriasItensAgendados.CreateDataSet;
      DM.cdsCategoriasItensAgendados.IndexName := '';
      DM.cdsCategoriasItensAgendados.IndexFieldNames := 'NOME';
      if FileExists(fmMenu.fmIndex.dir_dados + 'itensAgendadosCategorias.xml') then
        CarregaXML(DM.cdsCategoriasItensAgendados, fmMenu.fmIndex.dir_dados + 'itensAgendadosCategorias.xml');
      DM.cdsCategoriasItensAgendados.Open;
    end;

    dblItem.Items.Clear;
    FIdsAgendados.Clear;
    DM.cdsCategoriasItensAgendados.First;
    while not DM.cdsCategoriasItensAgendados.EOF do
    begin
      dblItem.Items.Add(DM.cdsCategoriasItensAgendados.FieldByName('NOME').AsString);
      FIdsAgendados.Add(DM.cdsCategoriasItensAgendados.FieldByName('ID').AsString);
      DM.cdsCategoriasItensAgendados.Next;
    end;
    SelecionaChave(dblItem, FIdsAgendados, atual);
  except
    // Silencioso: erro nas opcoes nao deve quebrar a janela
  end;
end;

procedure TfLiturgia.CarregaHinos;
var
  q: TSQLQuery;
  atual: string;
begin
  atual := ChaveSelecionada(dbLitHinoLista, FIdsHinos);
  dbLitHinoLista.Items.Clear;
  FIdsHinos.Clear;
  FSubHinos.Clear;
  try
    q := TSQLQuery.Create(nil);
    try
      q.DataBase := DM.ADO;
      q.Transaction := DM.trDados;
      q.SQL.Text := 'SELECT DISTINCT ID, NOME_COM AS NOME, TIPO_HASD, TIPO_JA ' +
                    'FROM LISTA_MUSICAS ORDER BY NOME_COM';
      q.Open;
      while not q.EOF do
      begin
        dbLitHinoLista.Items.Add(q.FieldByName('NOME').AsString);
        FIdsHinos.Add(q.FieldByName('ID').AsString);
        if q.FieldByName('TIPO_HASD').AsString = 'S' then
          FSubHinos.Add('hasd')
        else if q.FieldByName('TIPO_JA').AsString = 'S' then
          FSubHinos.Add('ja')
        else
          FSubHinos.Add('div');
        q.Next;
      end;
      q.Close;
    finally
      q.Free;
    end;
    SelecionaChave(dbLitHinoLista, FIdsHinos, atual);
  except
    // Silencioso: sem lista de hinos a janela continua funcionando
  end;
end;

procedure TfLiturgia.btBuscaMusicaClick(Sender: TObject);
begin
  fIniciando.AppCreateForm(TfBuscaMusica, fBuscaMusica);
  fBuscaMusica.ShowModal;
  if fBuscaMusica.id > 0 then
    SelecionaChave(dbLitHinoLista, FIdsHinos, IntToStr(fBuscaMusica.id));
end;

procedure TfLiturgia.btTestarLinkClick(Sender: TObject);
begin
  urlSite.Text := ValidaURL(urlSite.Text);
  fmMenu.fmIndex.abrirArquivo(urlSite.Text);
end;

procedure TfLiturgia.urlSiteExit(Sender: TObject);
begin
  if Trim(urlSite.Text) <> '' then
    urlSite.Text := ValidaURL(urlSite.Text);
end;

procedure TfLiturgia.edtDiretorioEnter(Sender: TObject);
begin
  edtDiretorio.Text := fmMenu.fmIndex.verificaURL(edtDiretorio.Text, edtDiretorioInfo, True);
end;

procedure TfLiturgia.edtDiretorioExit(Sender: TObject);
begin
  edtDiretorio.Text := fmMenu.fmIndex.verificaURL(edtDiretorio.Text, edtDiretorioInfo, False);
  edtDiretorio.SelStart := Length(edtDiretorio.Text);
end;

//Na guia Avulsa so arquivo: a liturgia mora dentro do .llja, e a
//sincronizacao copia para dentro do pacote o arquivo que o item aponta -- o
//que nao existe para diretorio. Aqui a opcao nem aparece.
procedure TfLiturgia.ajustaOpcoesArquivo;
var
  avulsa: Boolean;
begin
  avulsa := fmMenu.fmIndex.liturgiaAvulsaAberta;

  btDiretorioDlg.Visible := not avulsa;

  if avulsa
    then lblArquivo.Caption := 'Arquivo:'
    else lblArquivo.Caption := 'Arquivo/Diretório:';
end;

procedure TfLiturgia.btArquivoDlgClick(Sender: TObject);
var
  arq, inicial: string;
begin
  inicial := ExtractFilePath(edtDiretorio.Text);

  //Sem caminho digitado, a guia Avulsa abre o seletor nos arquivos do .llja.
  if (Trim(inicial) = '') then
    inicial := fmMenu.fmIndex.pastaInicialSeletorLiturgia;

  arq := fmMenu.fmIndex.openDialog('arquivo', '', 'Liturgia', False, inicial);
  if arq <> '' then edtDiretorio.Text := arq;
  edtDiretorioExit(Sender);
end;

procedure TfLiturgia.btDiretorioDlgClick(Sender: TObject);
var
  dir: string;
begin
  //O botao fica oculto na Avulsa; a guarda cobre o clique de outro caminho.
  if fmMenu.fmIndex.liturgiaAvulsaAberta then
  begin
    Aviso(AVISO_SEM_PASTA);
    Exit;
  end;

  dir := fmMenu.fmIndex.openDialog('pasta', '', 'Liturgia', False, edtDiretorio.Text);
  if dir <> '' then edtDiretorio.Text := dir;
  edtDiretorioExit(Sender);
end;

procedure TfLiturgia.btDelClick(Sender: TObject);
begin
  if MessageDlg('Deseja realmente excluir este item?', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  fmMenu.fmIndex.apagaItemLiturgia(id);
  Close;
end;

procedure TfLiturgia.btAddClick(Sender: TObject);
var
  tipo: string;
  subitem: string;
  param: string;
  idx: Integer;
  itens: array of fmMenu.TParamItem;

  procedure Add(const p, v: string);
  begin
    SetLength(itens, Length(itens) + 1);
    itens[High(itens)].Grupo := id;
    itens[High(itens)].Param := p;
    itens[High(itens)].Valor := v;
  end;
begin
  if cbItens.ItemIndex < 0 then
  begin
    Aviso('Escolha o tipo de item!');
    cbItens.SetFocus;
    Exit;
  end;

  if txtItem.Visible and (Trim(txtItem.Text) = '') then
  begin
    Aviso('Defina o nome do item!');
    txtItem.SetFocus;
    Exit;
  end;

  if pnlItensAgendados.Visible and (ChaveSelecionada(dblItem, FIdsAgendados) = '') then
  begin
    Aviso('Escolha o item!');
    dblItem.SetFocus;
    Exit;
  end;

  if Trim(id) = '' then
    id := 'item_' + FormatDateTime('yyyymmddhhnnsszzz', Now);

  tipo := '';
  case cbItens.ItemIndex of
    0: tipo := 'anotacao';
    1: tipo := 'arquivo';
    2: tipo := 'categoria';
    3: tipo := 'itensagendados';
    4: tipo := 'musica';
    5: tipo := 'site';
  end;

  Add('tipo', tipo);
  Add('item', txtItem.Text);
  Add('cor', ColorToString(csCor.Color));

  if pnlAnotacoes.Visible then
  begin
    Add('subitem', edtAnotacao.Text);
  end
  else if pnlItensAgendados.Visible then
  begin
    Add('item', dblItem.Text);
    Add('subitem', '');
    Add('id', ChaveSelecionada(dblItem, FIdsAgendados));
  end
  else if pnlSite.Visible then
  begin
    urlSite.Text := ValidaURL(urlSite.Text);
    Add('subitem', 'Site ' + urlSite.Text);
    Add('url', urlSite.Text);
  end
  else if pnlArquivo.Visible then
  begin
    edtDiretorio.Text := Trim(edtDiretorio.Text);
    if edtDiretorioInfo.Text = 'I' then
      param := ExtractFilePath(Application.ExeName) + edtDiretorio.Text
    else
      param := edtDiretorio.Text;

    //O botao de diretorio nao aparece na Avulsa, mas o caminho pode ter
    //sido digitado ou vir de um arrastar-e-soltar.
    if fmMenu.fmIndex.liturgiaAvulsaAberta and (param <> '') and
       ((param[Length(param)] in ['/', '\']) or DirectoryExists(param)) then
    begin
      Aviso(AVISO_SEM_PASTA);
      if edtDiretorio.CanFocus then edtDiretorio.SetFocus;
      Exit;
    end;

    if (param <> '') and (param[Length(param)] in ['/', '\']) then
    begin
      Add('subtipo', 'dir');
      Add('subitem', 'Pasta ' + edtDiretorio.Text);
    end
    else if FileExists(param) then
    begin
      Add('subtipo', 'arq');
      Add('subitem', 'Arquivo ' + edtDiretorio.Text);
    end
    else if DirectoryExists(param) then
    begin
      edtDiretorio.Text := IncludeTrailingPathDelimiter(edtDiretorio.Text);
      Add('subtipo', 'dir');
      Add('subitem', 'Pasta ' + edtDiretorio.Text);
    end
    else
    begin
      Add('subtipo', 'arq');
      Add('subitem', 'Arquivo ' + edtDiretorio.Text);
    end;

    Add('dir', edtDiretorio.Text);
    Add('dir_info', edtDiretorioInfo.Text);
  end
  else if pnlHinos.Visible then
  begin
    if ChaveSelecionada(dbLitHinoLista, FIdsHinos) = '' then
      opcHinosOpc1.Checked := True;

    if opcHinosOpc1.Checked then
    begin
      Add('escolha', '1');
      Add('musica', '-1');
      Add('subtipo', 'escolha');
      Add('subitem', 'Clique para escolher a música');
    end
    else
    begin
      idx := dbLitHinoLista.ItemIndex;
      Add('escolha', '0');
      Add('musica', FIdsHinos[idx]);
      Add('subtipo', FSubHinos[idx]);
      if FSubHinos[idx] = 'hasd' then
        subitem := 'Hino nº '
      else
        subitem := 'Música ';
      subitem := subitem + dbLitHinoLista.Text;
      Add('subitem', subitem);
    end;
  end;

  fmMenu.fmIndex.gravaParamLote(fmMenu.fmIndex.arq_liturgia, itens);

  if fmMenu.fmIndex.lbLiturgia.Items.IndexOf(id) < 0 then
  begin
    fmMenu.fmIndex.lbLiturgia.Items.Add(id);
    fmMenu.fmIndex.salvaItensLiturgia;
    fmMenu.fmIndex.carregaItemLiturgia(id, fmMenu.fmIndex.lbLiturgia.Items.Count);
  end
  else
    fmMenu.fmIndex.carregaItemLiturgia(id);

  Close;
end;

end.
