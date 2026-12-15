unit fmListaMusica;

{ Port de fmListaMusica.pas/.dfm (Delphi 10.2/VCL + BusinessSkinForm).

  Janela modal que lista as musicas de um album (DataSource=DM.dsMUSICAS) ou
  os arquivos de uma coletanea personalizada (DataSource=DM.dsArquivos).
  Cada linha tem a faixa, um icone, o nome e ate seis acoes (slide cantado,
  slide playback, slide sem musica, arquivo cantado, arquivo playback e
  letra); na pasta as acoes so aparecem para pacotes .slja/.lja.

  O LCL nao tem TDBCtrlGrid, entao o grid foi trocado por um TDBGrid de uma
  coluna (mantendo o nome DBCtrlGrid porque o fmMenu ajusta .DataSource)
  desenhado por OnDrawColumnCell com as mesmas medidas do painel do DFM
  (667x66). O clique e resolvido em OnCellClick, usando o X guardado em
  OnMouseDown, porque o evento do TDBGrid nao informa a coluna do mouse.

  Mapeamentos:
  - TbsPngImageView -> desenho direto de DM.ico_24x24 no canvas do grid
    (os botoes do DBCtrlGrid original eram um jogo unico reconfigurado a
    cada painel; aqui cada linha e desenhada com os seus proprios icones);
  - TbsSkinDBText -> Canvas.TextRect;
  - TGridPanel -> TPanel com bounds gravados (mesmo criterio dos outros
    forms); TbsBusinessSkinForm -> form nativo LCL;
  - TbsSkinSpeedButton/TbsSkinMenuSpeedButton -> TSpeedButton;
  - TFDQuery/TClientDataSet -> DM.qrMUSICAS / DM.cdsArquivos. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Graphics, Controls, Forms, DB, DBCtrls, Grids,
  DBGrids, StdCtrls, ExtCtrls, Buttons, sqldb;

type
  TBotoesItem = array[0..5] of Integer;

  TfListaMusica = class(TForm)
    Panel1: TPanel;
    imgCapa: TImage;
    lblTitulo: TLabel;
    lblSubtitulo: TLabel;
    pnlBotoes: TPanel;
    lblDicaPB: TLabel;
    bsSkinSpeedButton6: TSpeedButton;
    btExp_MenuMusicas: TSpeedButton;
    DBCtrlGrid: TDBGrid;
    procedure FormActivate(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure DBCtrlGridDrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure DBCtrlGridMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure DBCtrlGridCellClick(Column: TColumn);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure bsSkinSpeedButton6Click(Sender: TObject);
    procedure btExp_MenuMusicasClick(Sender: TObject);
    procedure btExp_MenuMusicasContextPopup(Sender: TObject; MousePos: TPoint;
      var Handled: Boolean);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure FormMouseWheelDown(Sender: TObject; Shift: TShiftState;
      MousePos: TPoint; var Handled: Boolean);
    procedure FormMouseWheelUp(Sender: TObject; Shift: TShiftState;
      MousePos: TPoint; var Handled: Boolean);
  private
    FMouseX: Integer;
    qrCapa: TSQLQuery;
    function BotoesDoItem(ds: TDataSet; out ntags: Integer): TBotoesItem;
    function TagNoX(ds: TDataSet; X: Integer): Integer;
    function LarguraLinha: Integer;
    procedure CliqueItem(aTag: Integer);
  public
    id_album: integer;
    dir: string;
    inicio: Boolean;
    { capa da Coletanea Personalizada (arquivo), mostrada no lugar da do album }
    capaPerso: string;
  end;

var
  fListaMusica: TfListaMusica;

implementation

{$R *.lfm}

uses
  fmMenu, dmComponentes;

const
  { Cores do painel do DBCtrlGrid no DFM. }
  COR_FUNDO = $232323;   { 2302755 }
  COR_SEPARADOR = $525252; { 5395026 }

procedure TfListaMusica.FormActivate(Sender: TObject);
var
  sr: TSearchRec;
  iRetorno, i, naoSlides, naFila, semAudio: integer;
  ext, nome, chave, arqCantado, arqPB, capa, caminho: string;
  ehPB, ehSlide, temAudio, temAudioPB: boolean;
  ordem, dados: TStringList;
begin
  if (inicio <> true) then
  begin
    inicio := True;

    fmIndex.monitor_bt_label(btExp_MenuMusicas);

    lblDicaPB.Visible := False;
    bsSkinSpeedButton6.Visible := (DBCtrlGrid.DataSource = DM.dsMUSICAS);
    btExp_MenuMusicas.Visible := (DBCtrlGrid.DataSource = DM.dsMUSICAS);

    if DBCtrlGrid.DataSource = DM.dsMUSICAS then
    begin
      DM.qrMUSICAS.Close;
      DM.qrMUSICAS.ParamByName('ID_ALBUM').Value := id_album;
      DM.qrMUSICAS.Open;

      { Capa do album: no Delphi o fmMenu copiava o bitmap do botao do album;
        no port os botoes sao TButton sem ImageList, entao a capa e lida do
        arquivo indicado em LISTA_COLETANEAS.IMAGEM. O Locate do TSQLQuery do
        FPC e um stub, por isso a consulta direta. }
      imgCapa.Picture.Clear;
      if qrCapa = nil then
      begin
        qrCapa := TSQLQuery.Create(Self);
        qrCapa.Database := DM.ADO;
        qrCapa.Transaction := DM.trDados;
      end;
      qrCapa.Close;
      qrCapa.SQL.Text :=
        'SELECT IMAGEM FROM LISTA_COLETANEAS WHERE ID_ALBUM = :ID_ALBUM';
      qrCapa.ParamByName('ID_ALBUM').AsInteger := id_album;
      qrCapa.Open;
      if not qrCapa.IsEmpty then
        capa := qrCapa.FieldByName('IMAGEM').AsString
      else
        capa := '';
      qrCapa.Close;
      if capa <> '' then
      begin
        caminho := IncludeTrailingPathDelimiter(fmIndex.dir_config) +
          'capas' + PathDelim + capa;
        if FileExists(caminho) then
          imgCapa.Picture.LoadFromFile(caminho);
      end;

      { O Delphi so chamava quando a janela do monitor de menu existia; no
        port o metodo ja ignora os monitores nulos. }
      fmIndex.copiaDadosTelaExtendida();
    end
    else
    begin
      imgCapa.Picture.Clear;
      if (capaPerso <> '') and FileExists(capaPerso) then
      try
        imgCapa.Picture.LoadFromFile(capaPerso);
      except
        imgCapa.Picture.Clear;
      end;
      DBCtrlGrid.Visible := False;
      if not DM.cdsArquivos.Active then
        DM.cdsArquivos.CreateDataSet;
      { O LCL nao tem EmptyDataSet; Close zera os registros do TBufDataset. }
      DM.cdsArquivos.Close;
      DM.cdsArquivos.Open;

      { No Delphi o separador e '\'; no Linux o caminho da coletanea e POSIX. }
      {$IFDEF MSWINDOWS}
      dir := dir + '\';
      dir := StringReplace(dir, '\\', '\', [rfIgnoreCase, rfReplaceAll]);
      {$ELSE}
      dir := IncludeTrailingPathDelimiter(dir);
      {$ENDIF}

      if not DirectoryExists(dir) then
        Exit;

      naoSlides := 0;
      naFila := 0;
      semAudio := 0;

      { Cada entrada de ordem e uma musica: a chave ordena e o objeto guarda
        [0] nome exibido, [1] arquivo cantado, [2] playback e [3] eh slide. }
      ordem := TStringList.Create;
      try
        {$IFDEF MSWINDOWS}
        iRetorno := FindFirst(dir + '*.*', faAnyFile, sr);
        {$ELSE}
        iRetorno := FindFirst(dir + '*', faAnyFile, sr);
        {$ENDIF}
        try
          while iRetorno = 0 do
          begin
            if (sr.Name <> '.') and (sr.Name <> '..') and
               ((sr.Attr and faDirectory) = 0) then
            begin
              ext := LowerCase(ExtractFileExt(sr.Name));

              { desktop.ini e controle do Windows, nao conteudo da pasta. }
              if (ext = '.ini') then
              begin
                iRetorno := FindNext(sr);
                Continue;
              end;

              nome := Trim(ChangeFileExt(sr.Name, ''));
              ehSlide := (ext = '.slja') or (ext = '.lja');

              if ehSlide then
              begin
                { Cantado e playback sao dois arquivos, mas uma musica so. O
                  fmMenu reconhece o sufixo -PB e devolve o nome sem ele. }
                ehPB := fmIndex.ehNomePlayback(nome);
                chave := LowerCase(nome);
              end
              else
              begin
                ehPB := False;
                chave := LowerCase(sr.Name);
              end;

              i := ordem.IndexOf(chave);
              if (i < 0) or not ehSlide then
              begin
                dados := TStringList.Create;
                dados.Add(nome);
                dados.Add('');
                dados.Add('');
                if ehSlide then
                  dados.Add('1')
                else
                  dados.Add('0');
                i := ordem.AddObject(chave, dados);
              end;

              dados := TStringList(ordem.Objects[i]);
              if ehPB then
                dados[2] := dir + sr.Name
              else
                dados[1] := dir + sr.Name;

              if not ehSlide then
                Inc(naoSlides);
            end;
            iRetorno := FindNext(sr);
          end;
        finally
          FindClose(sr);
        end;

        ordem.Sort;

        for i := 0 to ordem.Count - 1 do
        begin
          dados := TStringList(ordem.Objects[i]);
          ehSlide := (dados[3] = '1');
          arqCantado := dados[1];
          arqPB := dados[2];

          { Sem musica (ou com audio desligado nas opcoes) o pacote se
            comporta como slide sem musica. }
          temAudio := (arqCantado <> '') and fmIndex.slidesTemAudio(arqCantado);
          temAudioPB := (arqPB <> '') and fmIndex.slidesTemAudio(arqPB);

          if (arqCantado <> '') then
          begin
            Inc(naFila);
            if not temAudio then
              Inc(semAudio);
          end
          else if (arqPB <> '') then
          begin
            Inc(naFila);
            if not temAudioPB then
              Inc(semAudio);
          end;

          DM.cdsArquivos.Append;
          DM.cdsArquivos.FieldByName('FAIXA').Value := i + 1;
          DM.cdsArquivos.FieldByName('NOME').Value := dados[0];
          if (arqCantado <> '')
            then DM.cdsArquivos.FieldByName('DIR').Value := arqCantado
            else DM.cdsArquivos.FieldByName('DIR').Value := arqPB;
          DM.cdsArquivos.FieldByName('DIR_PB').Value := arqPB;
          DM.cdsArquivos.FieldByName('TEM_AUDIO').Value := temAudio;
          DM.cdsArquivos.FieldByName('TEM_AUDIO_PB').Value := temAudioPB;
          DM.cdsArquivos.FieldByName('EH_SLIDE').Value := ehSlide;
          DM.cdsArquivos.Post;
        end;
      finally
        for i := 0 to ordem.Count - 1 do
          ordem.Objects[i].Free;
        ordem.Free;
      end;

      DM.cdsArquivos.First;

      { Reproduzir todas so com uma pasta so de slides, todos com audio e
        alguma coisa na fila. }
      bsSkinSpeedButton6.Visible := (naoSlides = 0) and (semAudio = 0) and
                                    (naFila > 0);
      lblDicaPB.Visible := (naoSlides = 0) and (DM.cdsArquivos.RecordCount > 0);
      pnlBotoes.Visible := bsSkinSpeedButton6.Visible or lblDicaPB.Visible;
      DBCtrlGrid.Visible := True;
    end;

    FormResize(Sender);
  end;
end;

procedure TfListaMusica.FormResize(Sender: TObject);
begin
  { Uma unica coluna: acompanha a largura do grid (17px ficam para a barra
    de rolagem), mas nunca menos que os 667 do painel do DFM. }
  if (DBCtrlGrid.Columns.Count > 0) then
    DBCtrlGrid.Columns[0].Width := Max(667, DBCtrlGrid.ClientWidth - 18);
  DBCtrlGrid.Invalidate;
end;

function TfListaMusica.LarguraLinha: Integer;
begin
  if (DBCtrlGrid.Columns.Count > 0) then
    Result := DBCtrlGrid.Columns[0].Width
  else
    Result := 667;
end;

function TfListaMusica.BotoesDoItem(ds: TDataSet; out ntags: Integer): TBotoesItem;
var
  slide, temCantado, temPB, temAudio, temAudioPB, temLetra: Boolean;

  procedure Add(tag: Integer);
  begin
    Result[ntags] := tag;
    Inc(ntags);
  end;

begin
  ntags := 0;

  if (DBCtrlGrid.DataSource = DM.dsMUSICAS) then
  begin
    slide := True;
    temCantado := True;
    temPB := (ds.FieldByName('URL_INSTRUMENTAL').AsString <> '');
    temAudio := True;
    temAudioPB := temPB;
    temLetra := True;
  end
  else
  begin
    slide := ds.FieldByName('EH_SLIDE').AsBoolean;
    temPB := ds.FieldByName('DIR_PB').AsString <> '';
    { DIR aponta para a versao cantada; quando ela falta, repete o playback
      e o item e playback puro. }
    temCantado := ds.FieldByName('DIR').AsString <>
                  ds.FieldByName('DIR_PB').AsString;
    temAudio := ds.FieldByName('TEM_AUDIO').AsBoolean;
    temAudioPB := ds.FieldByName('TEM_AUDIO_PB').AsBoolean;
    { Letra sozinha exigiria outro form; nas personalizadas nao entra. }
    temLetra := False;
  end;

  if slide and temCantado then
    Add(1);
  if slide and temPB then
    Add(2);
  if slide then
    Add(3);
  if slide and temCantado and temAudio then
    Add(4);
  if slide and temPB and temAudioPB then
    Add(5);
  if slide and temLetra then
    Add(6);
end;

function TfListaMusica.TagNoX(ds: TDataSet; X: Integer): Integer;
var
  tags: TBotoesItem;
  ntags, base, i: Integer;
begin
  Result := 0;
  tags := BotoesDoItem(ds, ntags);
  base := LarguraLinha - ntags * 40;
  if (X >= base) and (X < base + ntags * 40) then
  begin
    i := (X - base) div 40;
    Result := tags[i];
  end;
end;

procedure TfListaMusica.DBCtrlGridDrawColumnCell(Sender: TObject;
  const Rect: TRect; DataCol: Integer; Column: TColumn; State: TGridDrawState);
var
  ds: TDataSet;
  tags: TBotoesItem;
  ntags, i, base, y, rowW: Integer;
  st: TTextStyle;
  r: TRect;
  texto: string;

  procedure Icone(indice, x: Integer);
  begin
    DM.ico_24x24.Draw(DBCtrlGrid.Canvas, x, y, indice);
  end;

begin
  if (DataCol <> 0) or (DBCtrlGrid.DataSource = nil) then
    Exit;
  ds := DBCtrlGrid.DataSource.DataSet;
  if (ds = nil) or (not ds.Active) or ds.IsEmpty then
    Exit;

  rowW := LarguraLinha;
  { O painel do DBCtrlGrid tem 65px e o separador ocupa o 66o. Os icones
    ficam centralizados nesses 65px, como no Center do DFM. }
  y := Rect.Top + 20;

  { Fundo do painel e o separador de 1px do Panel3. }
  DBCtrlGrid.Canvas.Brush.Color := COR_FUNDO;
  DBCtrlGrid.Canvas.FillRect(Rect.Left, Rect.Top, Rect.Left + rowW, Rect.Bottom);
  DBCtrlGrid.Canvas.Pen.Color := COR_SEPARADOR;
  DBCtrlGrid.Canvas.Line(Rect.Left, Rect.Bottom - 1, Rect.Left + rowW,
    Rect.Bottom - 1);

  { Icone generico da linha (PngImageList 74). }
  Icone(74, Rect.Left + 13);

  DBCtrlGrid.Canvas.Font.Name := 'Arial';
  DBCtrlGrid.Canvas.Font.Height := 20;
  DBCtrlGrid.Canvas.Font.Color := clWhite;
  DBCtrlGrid.Canvas.Brush.Style := bsClear;
  st := DBCtrlGrid.Canvas.TextStyle;
  st.Layout := tlCenter;
  st.SingleLine := True;
  st.Clipping := True;

  { Faixa, alinhada a direita na coluna de 30px. }
  st.Alignment := taRightJustify;
  r := Rect;
  r.Left := Rect.Left + 50;
  r.Right := Rect.Left + 80;
  texto := ds.FieldByName('FAIXA').AsString;
  DBCtrlGrid.Canvas.TextRect(r, r.Left, r.Top, texto, st);

  { Nome em negrito na coluna que sobra antes dos botoes. O WordWrap do
    label do DFM quebra nomes longos em duas linhas. }
  tags := BotoesDoItem(ds, ntags);
  base := rowW - ntags * 40;
  DBCtrlGrid.Canvas.Font.Style := [fsBold];
  st.Alignment := taLeftJustify;
  st.SingleLine := False;
  st.WordBreak := True;
  r := Rect;
  r.Left := Rect.Left + 90;
  r.Right := Rect.Left + base - 4;
  texto := ds.FieldByName('NOME').AsString;
  DBCtrlGrid.Canvas.TextRect(r, r.Left, r.Top, texto, st);
  DBCtrlGrid.Canvas.Font.Style := [];

  { Botoes do item, empacotados a direita (colunas de 40px), na mesma ordem
    das colunas 3..8 do TGridPanel do DFM. }
  for i := 0 to ntags - 1 do
  begin
    case tags[i] of
      1: Icone(76, Rect.Left + base + i * 40 + 8); { Slide Cantado }
      2: Icone(82, Rect.Left + base + i * 40 + 8); { Slide Playback }
      3: Icone(77, Rect.Left + base + i * 40 + 8); { Slide Sem Audio }
      4: Icone(75, Rect.Left + base + i * 40 + 8); { Arquivo Cantado }
      5: Icone(35, Rect.Left + base + i * 40 + 8); { Arquivo Playback }
      6: Icone(63, Rect.Left + base + i * 40 + 8); { Letra }
    end;
  end;

  DBCtrlGrid.Canvas.Brush.Style := bsSolid;
end;

procedure TfListaMusica.DBCtrlGridMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  { O OnCellClick do TDBGrid nao informa o X; guarda o do clique. }
  FMouseX := X;
end;

procedure TfListaMusica.DBCtrlGridCellClick(Column: TColumn);
var
  ds: TDataSet;
  nTag: Integer;
begin
  if (DBCtrlGrid.DataSource = nil) then
    Exit;
  ds := DBCtrlGrid.DataSource.DataSet;
  if (ds = nil) or (not ds.Active) or ds.IsEmpty then
    Exit;
  { Fora da largura do painel (barra de rolagem) nao ha item clicado. }
  if (FMouseX < 0) or (FMouseX >= LarguraLinha) then
    Exit;

  nTag := TagNoX(ds, FMouseX);
  CliqueItem(nTag);
end;

procedure TfListaMusica.CliqueItem(aTag: Integer);
var
  ds: TDataSet;
  c: TComponent;
begin
  if (DBCtrlGrid.DataSource = DM.dsMUSICAS) then
  begin
    { dbctrlMusicasClick le TComponent(Sender).Tag; o grid nao tem o Tag do
      icone clicado. }
    c := TComponent.Create(nil);
    try
      c.Tag := aTag;
      fmIndex.dbctrlMusicasClick(c);
    finally
      c.Free;
    end;
    Exit;
  end;

  ds := DBCtrlGrid.DataSource.DataSet;
  if (aTag < 1) or (aTag > 5) or not ds.FieldByName('EH_SLIDE').AsBoolean then
    fmIndex.abrirArquivo(ds.FieldByName('DIR').AsString)
  else
    fmIndex.abreSlidesArquivo(ds.FieldByName('DIR').AsString,
      ds.FieldByName('DIR_PB').AsString, aTag);
end;

procedure TfListaMusica.bsSkinSpeedButton6Click(Sender: TObject);
begin
  { Coletanea personalizada: a fila e a pasta, nao um album do banco. }
  if (DBCtrlGrid.DataSource <> DM.dsMUSICAS) then
    fmIndex.abreSlidesPasta(dir)
  else
    fmIndex.abreLetraMusicaAlbum(DM.qrMUSICAS.FieldByName('ID_ALBUM').AsInteger);
end;

procedure TfListaMusica.btExp_MenuMusicasClick(Sender: TObject);
begin
  fmIndex.expandirArea(Sender);
end;

procedure TfListaMusica.btExp_MenuMusicasContextPopup(Sender: TObject;
  MousePos: TPoint; var Handled: Boolean);
begin
  { Equivale ao ShowTrackMenu do bsSkinMenuSpeedButton: prepara o popup de
    monitores para este botao. }
  fmIndex.botao_trmenu := btExp_MenuMusicas;
  fmIndex.monitores(btExp_MenuMusicas.Tag);
  Handled := False;
end;

procedure TfListaMusica.FormClose(Sender: TObject; var aAction: TCloseAction);
begin
  { No Delphi o corpo estava comentado; nada a fazer. }
end;

procedure TfListaMusica.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmIndex.FormKeyUp(Sender, Key, Shift);
end;

procedure TfListaMusica.FormMouseWheelDown(Sender: TObject; Shift: TShiftState;
  MousePos: TPoint; var Handled: Boolean);
begin
  fmIndex.MouseWheel('Down', Sender, Shift, MousePos, Handled);
end;

procedure TfListaMusica.FormMouseWheelUp(Sender: TObject; Shift: TShiftState;
  MousePos: TPoint; var Handled: Boolean);
begin
  fmIndex.MouseWheel('Up', Sender, Shift, MousePos, Handled);
end;

end.
