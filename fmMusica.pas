unit fmMusica;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Variants, Classes, Graphics, Controls, Forms, Dialogs,
  StdCtrls, ExtCtrls, DB, DBGrids, Grids, DBCtrls, ComCtrls,
  Bass, dmComponentes, fmMenu, fmIniciando;

type
  TfMusica = class(TForm)
    pnlLetra: TPanel;
    imgFundo: TImage;
    lblLetra: TLabel;
    tmrTempo: TTimer;
    pnlAdm: TPanel;
    pnGrid: TPanel;
    dbGrid: TDBGrid;
    ScrollBar1: TScrollBar;
    imgFundoTexto: TImage;
    lblLetra_aux: TLabel;
    lbTempos: TListBox;
    DBGrid1: TDBGrid;
    Button1: TButton;
    Edit1: TEdit;
    btProxGrava: TButton;
    btGravaA: TButton;
    btGravaR: TButton;
    btRefresh: TButton;
    Edit2: TMemo;
    Edit3: TEdit;
    Button2: TButton;
    Button3: TButton;
    Button4: TButton;
    DBMemo1: TDBMemo;
    lbLetras: TListBox;
    tmrTempo: TTimer;
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure ajustaTexto();
    procedure FormResize(Sender: TObject);
    procedure carregaImagem(dir: string);
    procedure FormActivate(Sender: TObject);
    procedure acaoSlide(acao: string; setPosicao: Boolean = True; ac_album: Boolean = True);
    procedure acaoAlbum(acao: string);
    procedure acaoArquivo(acao: string);
    procedure defineFila(lista: TStringList; indice: Integer);
    procedure irSlide(num: integer);
    procedure slide(setPosicao: Boolean = True);
    procedure btGravaRClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure Error(msg: string);
    procedure tmrTempoTimer(Sender: TObject);
    procedure pauseplay();
    procedure btProxGravaClick(Sender: TObject);
    procedure dbGridDrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure btGravaAClick(Sender: TObject);
    procedure refresh();
    procedure Button1Click(Sender: TObject);
    procedure carregaTempos();
    procedure carregaSlides();
    procedure carregaMusica();
    procedure carregaAlbum();
    procedure converteTempos();
    procedure Button2Click(Sender: TObject);
    procedure Button3Click(Sender: TObject);
    procedure Button4Click(Sender: TObject);
    procedure slideInfo(p: string);
    procedure cursor();
    function IsNumeric(const str: string): Boolean;
  private
    bass_musica: HSAMPLE;
    bass_channel: HCHANNEL;
    next_time: Integer;
    pause: Boolean;
    letraID: Integer;
    uslide: integer;
    pcTexto: Integer;
    pcTexto_aux: Integer;
    uImagem: string;
    uPosicao: Integer;
    imgPosicao: Integer;
    procedure CreateParams(var Params: TCreateParams); override;
  public
    musicaID, albumID: Integer;
    inicio: Boolean;
    filaArquivos: TStringList;
    filaIndice: Integer;
    audio: Boolean;
    fecharSlides, fecharSlidesRetorno: Boolean;
    tipo, param: string;
    nslide: integer;
    nslideOrdem: integer;
    monitor: integer;
    ult_format: string;
  end;

var
  fMusica: TfMusica;

implementation

{$R *.lfm}

uses fmMenu, fmIniciando;

{ TfMusica }

procedure TfMusica.acaoAlbum(acao: string);
begin
  if (acao = 'prox') then
    DM.qrSLIDE_MUSICA_ALBUM.Next
  else if (acao = 'ant') then
    DM.qrSLIDE_MUSICA_ALBUM.Prior;

  if (audio) then
  begin
    BASS_MusicFree(bass_musica);
    BASS_Free();
  end;
  uslide := -1;
  musicaID := DM.qrSLIDE_MUSICA_ALBUM.FieldByName('ID').AsInteger;
  carregaMusica;
end;

procedure TfMusica.defineFila(lista: TStringList; indice: Integer);
begin
  if (filaArquivos = nil) then
    filaArquivos := TStringList.Create;

  filaArquivos.Assign(lista);
  filaIndice := indice;
end;

procedure TfMusica.acaoArquivo(acao: string);
var
  pronto: string;
  temAudio: Boolean;
  lista: TStringList;
begin
  if (filaArquivos = nil) then Exit;

  repeat
    if (acao = 'prox') and (filaIndice < filaArquivos.Count - 1) then
      Inc(filaIndice)
    else if (acao = 'ant') and (filaIndice > 0) then
      Dec(filaIndice)
    else
      Exit;

    pronto := fmIndex.preparaArquivoSlides(filaArquivos[filaIndice], temAudio);
  until (pronto <> '');

  if (audio) then
  begin
    BASS_MusicFree(bass_musica);
    BASS_Free();
  end;

  uslide := -1;
  tipo := 'EXT';
  param := pronto;
  audio := temAudio;
  carregaMusica;
end;

procedure TfMusica.acaoSlide(acao: string; setPosicao: Boolean; ac_album: Boolean);
var
  tempo, rec: integer;
begin
  DM.cdsSLIDE_MUSICA.RecNo := nslide;

  if ((acao = 'pri') or (acao = 'ant'))
     and (DM.cdsSLIDE_MUSICA.RecNo <= 1) then
  begin
    if (ac_album = true) and (albumID > 0) and (DM.qrSLIDE_MUSICA_ALBUM.RecNo > 1) then
    begin
      acaoAlbum('ant');
      Exit;
    end
    else if (ac_album = true) and (filaArquivos <> nil) and (filaIndice > 0) then
    begin
      acaoArquivo('ant');
      Exit;
    end
    else
      uslide := -1;
  end;

  if ((acao = 'ult') or (acao = 'prox'))
     and (DM.cdsSLIDE_MUSICA.RecNo >= DM.cdsSLIDE_MUSICA.RecordCount) then
  begin
    if (ac_album = true) and (albumID > 0) and (DM.qrSLIDE_MUSICA_ALBUM.RecNo < DM.qrSLIDE_MUSICA_ALBUM.RecordCount) then
    begin
      acaoAlbum('prox');
      Exit;
    end
    else if (ac_album = true) and (filaArquivos <> nil) and
            (filaIndice < filaArquivos.Count - 1) then
    begin
      acaoArquivo('prox');
      Exit;
    end
    else
      setPosicao := false;
  end;

  if (acao = 'pri') then DM.cdsSLIDE_MUSICA.First
  else if (acao = 'ult') then DM.cdsSLIDE_MUSICA.Last
  else if (acao = 'prox') then DM.cdsSLIDE_MUSICA.Next
  else if (acao = 'ant') then DM.cdsSLIDE_MUSICA.Prior
  else if (acao = 'prox_grava') then
  begin
    if not pnGrid.Visible then Exit;

    tempo := BASS_ChannelGetPosition(bass_channel, BASS_POS_BYTE);
    acaoSlide('prox', false);
    DM.qrSLIDE_MUSICA_GRAVA.ParamByName('MUSICA_ID').Value := letraID;
    DM.qrSLIDE_MUSICA_GRAVA.ParamByName('TEMPO').Value := tempo;
    DM.qrSLIDE_MUSICA_GRAVA.ExecSQL;

    rec := DM.cdsSLIDE_MUSICA.RecNo;
    lbTempos.Items[rec-1] := IntToStr(tempo);
    DM.cdsSLIDE_MUSICA.Close;
    DM.cdsSLIDE_MUSICA.Open;
    DM.cdsSLIDE_MUSICA.RecNo := rec;
    // Note: qrLETRA_MUSICA would need to be handled similarly
  end;

  if (acao <> 'prox_grava') then
    slide(setPosicao);
end;

procedure TfMusica.ajustaTexto();
var
  vTop: Real;
begin
  lblLetra.Font.Height := Trunc((Height/100)*pcTexto);
  lblLetra.Top := Height;
  lblLetra.Left := Width;
  lblLetra.AutoSize := False;
  lblLetra.Height := 1;
  lblLetra.Width := Width;
  lblLetra.AutoSize := True;
  lblLetra.Refresh;
  vTop := 0.5;
  if (inicio) then
  begin
    if fmIndex.sbAlinhMusica.ItemIndex = 0 then vTop := 0.25
    else if fmIndex.sbAlinhMusica.ItemIndex = 2 then vTop := 0.75;
    lblLetra.Top := Trunc((pnlLetra.Height*vTop) - (lblLetra.Height/2));
    lblLetra.Left := Trunc((pnlLetra.Width/2) - (lblLetra.Width/2));
  end;
  imgFundoTexto.Top := lblLetra.Top - 5;
  imgFundoTexto.Left := lblLetra.Left - 10;
  imgFundoTexto.Width := lblLetra.Width + 20;
  imgFundoTexto.Height := lblLetra.Height + 10;

  if (Trim(lblLetra_aux.Caption) <> '') then
  begin
    lblLetra_aux.Font.Height := Trunc((Height/100)*pcTexto_aux);
    lblLetra_aux.AutoSize := False;
    lblLetra_aux.Height := 1;
    lblLetra_aux.Width := lblLetra.Width;
    lblLetra_aux.AutoSize := True;
    lblLetra_aux.Refresh;
    lblLetra_aux.Top := lblLetra.Top - lblLetra_aux.Height;
    lblLetra_aux.Left := lblLetra.Left;
    imgFundoTexto.Top := lblLetra_aux.Top - 5;
    imgFundoTexto.Height := lblLetra_aux.Height + lblLetra.Height + 10;
  end;
end;

procedure TfMusica.bsSkinDBGrid1DrawColumnCell(Sender: TObject; const Rect: TRect;
  DataCol: Integer; Column: TColumn; State: TGridDrawState);
begin
  // Draw column cell - use DBGrid default drawing for now
end;

procedure TfMusica.Button1Click(Sender: TObject);
begin
  pauseplay;
end;

procedure TfMusica.Button2Click(Sender: TObject);
begin
  lbTempos.Visible := not lbTempos.Visible;
end;

procedure TfMusica.Button3Click(Sender: TObject);
begin
  DBGrid1.Visible := not DBGrid1.Visible;
end;

procedure TfMusica.Button4Click(Sender: TObject);
begin
  DBMemo1.Visible := not DBMemo1.Visible;
end;

procedure TfMusica.btProxGravaClick(Sender: TObject);
begin
  if (fmIndex.pnlModDes.Visible) then
    acaoSlide('prox_grava');
end;

procedure TfMusica.btRefreshClick(Sender: TObject);
var
  reg: integer;
begin
  refresh;
  reg := DM.cdsSLIDE_MUSICA.RecNo;
  DM.cdsSLIDE_MUSICA.EmptyDataSet;
  carregaSlides;
  DM.cdsSLIDE_MUSICA.RecNo := reg;
  slide(false);
end;

procedure TfMusica.btGravaRClick(Sender: TObject);
var
  tempo, rec: integer;
begin
  if not (fmIndex.pnlModDes.Visible) then Exit;

  rec := DM.cdsSLIDE_MUSICA.RecNo;
  tempo := StrToInt(lbTempos.Items[rec-1]) - 100000;
  DM.qrSLIDE_MUSICA_GRAVA.ParamByName('MUSICA_ID').Value := letraID;
  DM.qrSLIDE_MUSICA_GRAVA.ParamByName('TEMPO').Value := tempo;
  DM.qrSLIDE_MUSICA_GRAVA.ExecSQL;

  lbTempos.Items[rec-1] := IntToStr(tempo);
  DM.cdsSLIDE_MUSICA.Close;
  DM.cdsSLIDE_MUSICA.Open;
  DM.cdsSLIDE_MUSICA.RecNo := rec;
  // Note: qrLETRA_MUSICA would need similar handling
  fmIndex.AjustaLarguraCamposDBGrid(dbGrid);
  BASS_ChannelSetPosition(bass_channel, tempo, BASS_POS_BYTE);
end;

procedure TfMusica.btGravaAClick(Sender: TObject);
var
  tempo, rec: integer;
begin
  if not (fmIndex.pnlModDes.Visible) then Exit;

  tempo := BASS_ChannelGetPosition(bass_channel, BASS_POS_BYTE);
  DM.qrSLIDE_MUSICA_GRAVA.ParamByName('MUSICA_ID').Value := letraID;
  DM.qrSLIDE_MUSICA_GRAVA.ParamByName('TEMPO').Value := tempo;
  DM.qrSLIDE_MUSICA_GRAVA.ExecSQL;
  rec := DM.cdsSLIDE_MUSICA.RecNo;
  lbTempos.Items[rec-1] := IntToStr(tempo);
  DM.cdsSLIDE_MUSICA.Close;
  DM.cdsSLIDE_MUSICA.Open;
  DM.cdsSLIDE_MUSICA.RecNo := rec;
  fmIndex.AjustaLarguraCamposDBGrid(dbGrid);
end;

procedure TfMusica.carregaAlbum;
begin
  DM.qrSLIDE_MUSICA_ALBUM.Close;
  DM.qrSLIDE_MUSICA_ALBUM.ParamByName('ID_ALBUM').Value := albumID;
  DM.qrSLIDE_MUSICA_ALBUM.Open;
  if musicaID <= 0 then
    DM.qrSLIDE_MUSICA_ALBUM.First
  else
    DM.qrSLIDE_MUSICA_ALBUM.Locate('ID', musicaID, []);
  musicaID := DM.qrSLIDE_MUSICA_ALBUM.FieldByName('ID').AsInteger;
  tipo := 'BD';
  carregaMusica;
end;

procedure TfMusica.carregaImagem(dir: string);
var
  Bitmap: TBitmap;
begin
  imgFundo.Visible := False;
  if not FileExists(dir) then
    imgFundo.Picture := nil
  else
  begin
    try
      imgFundo.Picture.LoadFromFile(dir);
    except
      imgFundo.Picture := nil;
    end;

    if imgFundo.Picture.Height <= 0 then
    begin
      imgFundo.Picture := nil;
      // Error handling would go here
    end
    else
    begin
      fmIndex.ajustaImagem(imgFundo, pnlLetra, imgPosicao);
      try
        Bitmap := TBitmap.Create;
        Bitmap.Assign(imgFundo.Picture.Graphic);
        try
          with Bitmap do
            Canvas.Draw(0, 0, Bitmap);
        finally
          Bitmap.Free;
        end;
      except
      end;
      imgFundo.Visible := True;
    end;
  end;
end;

procedure TfMusica.carregaMusica;
var
  f: PChar;
  musica: string;
  lista: TStringList;
begin
  carregaSlides();
  carregaTempos();

  if DM.tmrSair.Enabled = True then Exit;

  if (fmIndex.pnlModDes.Visible) then
  begin
    DM.qrLETRA_MUSICA.Close;
    DM.qrLETRA_MUSICA.ParamByName('MUSICA_ID').Value := musicaID;
    DM.qrLETRA_MUSICA.Open;
  end;

  nslide := 1;
  acaoSlide('pri', False, False);

  if (audio) then
  begin
    musica := DM.cdsSLIDE_MUSICA.FieldByName('URL_MUSICA').AsString;
    musica := StringReplace(musica, '*', ExtractFilePath(Application.ExeName), [rfIgnoreCase, rfReplaceAll]);
    if (musica <> '') and (musicaID > 0) then
      musica := fmIndex.dir_config + 'musicas\' + musica
    else if FileExists(ExtractFilePath(param) + '\' + musica) then
      musica := ExtractFilePath(param) + '\' + musica;

    musica := StringReplace(musica, '/', '\', [rfIgnoreCase, rfReplaceAll]);
    musica := StringReplace(musica, '\\', '\', [rfIgnoreCase, rfReplaceAll]);
    // opus fallback handled in fmIndex.audioComAlternativaMp3 if available
    if (Trim(musica) = '') then audio := False;

    if (audio) and not FileExists(musica) then
    begin
      if (musicaID <= 0) then
        audio := False
      else if (Application.MessageBox(PChar('Arquivo "' + musica + '" não encontrado! Deseja baixar este arquivo agora?'), fmIndex.titulo, mb_yesno + mb_iconerror) = mrYes) then
      begin
        lista := TStringList.Create;
        lista.Clear;
        lista.Add('config\musicas\' + StringReplace(DM.cdsSLIDE_MUSICA.FieldByName('URL_MUSICA').AsString, '/', '\', [rfIgnoreCase, rfReplaceAll]));

        // fAtualiza would need to be created
        audio := False;
      end
      else
        audio := False;
    end
    else
    begin
      if (HIWORD(BASS_GetVersion) <> BASSVERSION) then
      begin
        Application.MessageBox('A versão do seu arquivo "BASS.DLL" está incorreta!', fmIndex.titulo, MB_OK + MB_ICONERROR);
        audio := False;
      end;

      if not BASS_Init(-1, 44100, 0, Handle, nil) then
      begin
        Error('Erro ao iniciar áudio "' + musica + '"!');
        audio := False;
      end;

      f := PChar(musica);
      try
        fmIndex.carregaPluginsBass;
        bass_musica := BASS_SampleLoad(False, f, 0, 0, 3, BASS_SAMPLE_OVER_POS or BASS_UNICODE);
        bass_channel := BASS_SampleGetChannel(bass_musica, False);
        if not BASS_ChannelPlay(bass_channel, False) then
        begin
          Error('Erro ao reproduzir áudio "' + musica + '"!');
          audio := False;
        end;
      except
        Application.MessageBox(PChar('O programa travou ao tentar reproduzir áudio "' + musica + '"'), fmIndex.TITULO, MB_OK + MB_ICONERROR);
        audio := False;
      end;

      converteTempos();
      if (audio) then
        next_time := StrToInt(lbTempos.Items[DM.cdsSLIDE_MUSICA.RecNo]);

      tmrTempo.Enabled := audio;
    end;

    if not audio then
      slideInfo('SEM_AUDIO');
  end;
end;

procedure TfMusica.carregaSlides;
var
  i: integer;
  numHino: string;
  capaNum: boolean;
  tamTitulo: integer;
  info: string;
  aimg, uimg: string;
  apos, upos: string;
  uCor, uLetra: string;
begin
  DM.cdsSLIDE_MUSICA.Open;
  DM.cdsSLIDE_MUSICA.EmptyDataSet;
  lbLetras.Items.Clear;

  uimg := '';
  upos := '0';
  aimg := '';
  apos := '0';
  uCor := '';
  uLetra := '';
  info := '';
  if not audio then info := 'SEM_AUDIO' else info := 'COM_AUDIO';

  if (tipo = 'BD') then
  begin
    DM.qrSLIDE_MUSICA.Close;
    DM.qrSLIDE_MUSICA.ParamByName('MUSICA_ID').Value := musicaID;
    DM.qrSLIDE_MUSICA.Open;

    numHino := '';
    if (musicaID > 0) and fmIndex.ckMusicaNumeroHino.Checked then
    begin
      try
        DM.qrHINO_NUMERO.Close;
        DM.qrHINO_NUMERO.ParamByName('ID').Value := musicaID;
        DM.qrHINO_NUMERO.Open;
        if not DM.qrHINO_NUMERO.IsEmpty then
          numHino := Trim(DM.qrHINO_NUMERO.FieldByName('FAIXA').AsString);
        if (numHino <> '') then numHino := 'Hino ' + numHino;
        DM.qrHINO_NUMERO.Close;
      except
        numHino := '';
      end;
    end;

    while not DM.qrSLIDE_MUSICA.Eof do
    begin
      if (DM.qrSLIDE_MUSICA.RecNo <= 1) and (param = 'PB') and (DM.qrSLIDE_MUSICA.FieldByName('URL_MUSICA_PB').AsString = '') then
      begin
        Application.MessageBox(PChar('Esta música não possui playback. Será utilizado o áudio cantado!'), fmIndex.titulo, MB_OK + MB_ICONEXCLAMATION);
        param := '';
      end;

      if (audio) and (param = 'PB') then info := 'PB'
      else if (audio) then info := 'CANTADO';

      slideInfo(param);

      DM.cdsSLIDE_MUSICA.Append;
      DM.cdsSLIDE_MUSICA.FieldByName('LOCAL').Value := 'BD';
      DM.cdsSLIDE_MUSICA.FieldByName('TIPO').Value := DM.qrSLIDE_MUSICA.FieldByName('TIPO').AsString;
      DM.cdsSLIDE_MUSICA.FieldByName('MUSICA_ID').Value := DM.qrSLIDE_MUSICA.FieldByName('MUSICA_ID').AsInteger;
      DM.cdsSLIDE_MUSICA.FieldByName('LETRA_ID').Value := DM.qrSLIDE_MUSICA.FieldByName('LETRA_ID').AsInteger;
      if (param = 'PB') and (DM.qrSLIDE_MUSICA.FieldByName('URL_MUSICA_PB').AsString <> '')
        then DM.cdsSLIDE_MUSICA.FieldByName('URL_MUSICA').Value := DM.qrSLIDE_MUSICA.FieldByName('URL_MUSICA_PB').AsString
        else DM.cdsSLIDE_MUSICA.FieldByName('URL_MUSICA').Value := DM.qrSLIDE_MUSICA.FieldByName('URL_MUSICA').AsString;
      DM.cdsSLIDE_MUSICA.FieldByName('LETRA_UCASE').Value := AnsiUpperCase(DM.qrSLIDE_MUSICA.FieldByName('LETRA_UCASE').AsString);
      lbLetras.Items.Add(AnsiUpperCase(DM.qrSLIDE_MUSICA.FieldByName('LETRA_UCASE').AsString));

      capaNum := (numHino <> '') and
                 (DM.qrSLIDE_MUSICA.FieldByName('TIPO').AsString = 'CAPA') and
                 (Trim(DM.qrSLIDE_MUSICA.FieldByName('LETRA_AUX').AsString) = '');
      if capaNum then
        DM.cdsSLIDE_MUSICA.FieldByName('LETRA_AUX').Value := numHino
      else
        DM.cdsSLIDE_MUSICA.FieldByName('LETRA_AUX').Value := DM.qrSLIDE_MUSICA.FieldByName('LETRA_AUX').AsString;

      DM.cdsSLIDE_MUSICA.FieldByName('ORDEM').Value := DM.qrSLIDE_MUSICA.FieldByName('ORDEM').AsInteger;
      if (param = 'PB')
        then DM.cdsSLIDE_MUSICA.FieldByName('TEMPO').Value := DM.qrSLIDE_MUSICA.FieldByName('TEMPO_PB').AsString
        else DM.cdsSLIDE_MUSICA.FieldByName('TEMPO').Value := DM.qrSLIDE_MUSICA.FieldByName('TEMPO').AsString;

      // TODO: Add format perso options when settings are ported
      DM.cdsSLIDE_MUSICA.FieldByName('LETRA').Value := DM.qrSLIDE_MUSICA.FieldByName('LETRA').AsString;
      DM.cdsSLIDE_MUSICA.Post;

      DM.qrSLIDE_MUSICA.Next;
    end;
    DM.qrSLIDE_MUSICA.Close;
  end
  else if (tipo = 'EXT') then
  begin
    fmIndex.copiaArquivoParaSlides(param, DM.cdsSLIDE_MUSICA);
    lbTempos.Items.Clear;
    DM.cdsSLIDE_MUSICA.First;
    while not DM.cdsSLIDE_MUSICA.Eof do
    begin
      lbTempos.Items.Add('0' + DM.cdsSLIDE_MUSICA.FieldByName('TEMPO').AsString);
      lbLetras.Items.Add(DM.cdsSLIDE_MUSICA.FieldByName('LETRA_UCASE').AsString);
      DM.cdsSLIDE_MUSICA.Next;
    end;
    DM.cdsSLIDE_MUSICA.First;
  end
  else if (tipo = 'TXT') then
  begin
    fmIndex.copiaTextoParaSlides(param, DM.cdsSLIDE_MUSICA);
    lbTempos.Items.Clear;
    for i := 0 to DM.cdsSLIDE_MUSICA.RecordCount - 1 do
      lbTempos.Items.Add('0');
  end
  else if (tipo = 'CDS') then
  begin
    DM.cdsSLIDE_MUSICA.LoadFromFile(param);
    DeleteFile(param);
    lbTempos.Items.Clear;
    DM.cdsSLIDE_MUSICA.First;
    while not DM.cdsSLIDE_MUSICA.Eof do
    begin
      lbTempos.Items.Add('0' + DM.cdsSLIDE_MUSICA.FieldByName('TEMPO').AsString);
      DM.cdsSLIDE_MUSICA.Next;
    end;
    if lbTempos.Items.Count > 0 then lbTempos.Items[0] := '0';
    DM.cdsSLIDE_MUSICA.First;
  end;

  slideInfo(info);
end;

procedure TfMusica.carregaTempos;
var
  lista_img: TStringList;
  lista: TStringList;
begin
  if (tipo <> 'BD') then Exit;

  lista_img := TStringList.Create;
  lbTempos.Items.Clear;
  DM.qrSLIDE_MUSICA_TEMPOS.Close;
  DM.qrSLIDE_MUSICA_TEMPOS.ParamByName('MUSICA_ID').Value := musicaID;
  DM.qrSLIDE_MUSICA_TEMPOS.Open;
  while not DM.qrSLIDE_MUSICA_TEMPOS.Eof do
  begin
    lbTempos.Items.Add('0' + DM.qrSLIDE_MUSICA_TEMPOS.FieldByName('TEMPO').AsString);
    // Image checking skipped for now
    DM.qrSLIDE_MUSICA_TEMPOS.Next;
  end;
  DM.qrSLIDE_MUSICA_TEMPOS.Close;
end;

procedure TfMusica.converteTempos;
var
  i: Integer;
  tempo: string;
  txt: TStringList;
begin
  txt := TStringList.Create;
  for i := 0 to lbTempos.Items.Count - 1 do
  begin
    tempo := lbTempos.Items[i];
    if Pos(':', tempo) > 0 then
    begin
      txt.Clear;
      // Parse time format
      // Simplified for now
    end;
  end;
end;

procedure TfMusica.CreateParams(var Params: TCreateParams);
begin
  inherited;
  if (fmIndex.ckMesmaJanela.Checked = True) then Exit;
  if not FileExists(ParamStr(1)) then
    Params.WndParent := 0;
end;

procedure TfMusica.cursor;
begin
  // Cursor handling - disabled for now
end;

procedure TfMusica.dbGridDrawColumnCell(Sender: TObject; const Rect: TRect;
  DataCol: Integer; Column: TColumn; State: TGridDrawState);
begin
  // Default DBGrid drawing - customize as needed
end;

procedure TfMusica.Error(msg: string);
var
  s: string;
begin
  s := msg + #13#10 + 'Verifique se o dispositivo de áudio está conectado em seu computador.' + #13#10 + '(Código do Erro: ' + IntToStr(BASS_ErrorGetCode) + ')';
  Application.MessageBox(PChar(s), fmIndex.titulo, MB_OK + MB_ICONERROR);
end;

procedure TfMusica.FormActivate(Sender: TObject);
begin
  ult_format := '';

  if fmIndex.ckMusicaTopo.Checked then
    FormStyle := fsStayOnTop;
  fmIndex.desenvolvedor(fmIndex.pnlModDes.Visible);
  if not DM.cdsSLIDE_MUSICA.Active then
  begin
    DM.cdsSLIDE_MUSICA.CreateDataSet;
    DM.cdsSLIDE_MUSICA.IndexName := '';
    DM.cdsSLIDE_MUSICA.IndexFieldNames := 'ORDEM';
    DM.cdsSLIDE_MUSICA.LogChanges := False;
  end;

  if not inicio then
  begin
    slideInfo('');
    lblLetra.Font.Name := 'DIN Condensed';
    lblLetra_aux.Font.Name := 'DIN Condensed';

    Caption := '';
    uslide := 0;
    imgPosicao := 5;
    pcTexto := 0;
    pcTexto_aux := 0;
    fecharSlides := False;
    fecharSlidesRetorno := False;

    next_time := 0;
    pause := False;
    letraID := -1;
    lblLetra.Visible := False;
    lblLetra_aux.Visible := False;
    imgFundoTexto.Visible := False;
    imgFundo.Picture := nil;

    pnlLetra.DoubleBuffered := True;

    if fmIndex.ckSlideImgFormatPerso.Checked then
    begin
      if fmIndex.ckFundoTransparente.Checked then
      begin
        imgFundo.Visible := False;
        Color := 1;
        TransparentColor := True;
        TransparentColorValue := Color;
      end
      else
      begin
        Color := clBlack;
        imgFundo.Visible := True;
        TransparentColor := False;
      end;
    end
    else
    begin
      Color := clBlack;
      imgFundo.Visible := True;
      TransparentColor := False;
    end;

    if albumID > 0 then
      carregaAlbum()
    else
      carregaMusica();

    inicio := True;
  end;
end;

procedure TfMusica.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  FreeAndNil(filaArquivos);
  filaIndice := 0;

  if audio then
  begin
    BASS_MusicFree(bass_musica);
    BASS_Free();
  end;
  tmrTempo.Enabled := False;

  ShowCursor(True);

  DM.cdsSLIDE_MUSICA.Close;
  DM.qrSLIDE_MUSICA_ALBUM.Close;

  if (fmIndex.externo) then DM.tmrSair.Enabled := True;
end;

procedure TfMusica.FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  fmIndex.FormKeyUp(Sender, Key, Shift);
end;

procedure TfMusica.FormResize(Sender: TObject);
begin
  if imgFundo.Visible then
    fmIndex.ajustaImagem(imgFundo, pnlLetra, imgPosicao);

  ajustaTexto;

  pnlLetra.Refresh;
  pnlLetra.Repaint;
end;

procedure TfMusica.irSlide(num: integer);
begin
  nslide := DM.cdsSLIDE_MUSICA.RecNo;
  slide();
end;

function TfMusica.IsNumeric(const str: string): Boolean;
var
  tempValue: Double;
begin
  Result := TryStrToFloat(str, tempValue);
end;

procedure TfMusica.pauseplay;
begin
  if pause then
    BASS_ChannelPlay(bass_channel, False)
  else
    BASS_ChannelPause(bass_channel);

  pause := not pause;
  tmrTempo.Enabled := not pause;
end;

procedure TfMusica.refresh;
var
  rec: integer;
begin
  rec := DM.cdsSLIDE_MUSICA.RecNo;
  DM.cdsSLIDE_MUSICA.Close;
  DM.cdsSLIDE_MUSICA.Open;
  DM.cdsSLIDE_MUSICA.RecNo := rec;
  fmIndex.AjustaLarguraCamposDBGrid(dbGrid);

  lbTempos.Items.Clear;
  DM.qrSLIDE_MUSICA_TEMPOS.Close;
  DM.qrSLIDE_MUSICA_TEMPOS.ParamByName('MUSICA_ID').Value := musicaID;
  DM.qrSLIDE_MUSICA_TEMPOS.Open;
  while not DM.qrSLIDE_MUSICA_TEMPOS.Eof do
  begin
    lbTempos.Items.Add('0' + DM.qrSLIDE_MUSICA_TEMPOS.FieldByName('TEMPO').AsString);
    DM.qrSLIDE_MUSICA_TEMPOS.Next;
  end;
  DM.qrSLIDE_MUSICA_TEMPOS.Close;

  uslide := -1;
  slide(False);
end;

procedure TfMusica.slide(setPosicao: Boolean);
var
  img: string;
  letra, letra_aux: string;
  pos: integer;
  cor_letra, cor_letra_aux: TColor;
  format: string;
begin
  format := '';

  nslide := DM.cdsSLIDE_MUSICA.RecNo;
  if (DM.cdsSLIDE_MUSICA.RecNo = uslide) then Exit;
  uslide := DM.cdsSLIDE_MUSICA.RecNo;

  Edit1.Text := IntToStr(DM.cdsSLIDE_MUSICA.RecNo);
  if (lbTempos.Items.Count >= uslide) then
    pos := StrToInt(StringReplace(lbTempos.Items[uslide-1], ':', '', [rfIgnoreCase, rfReplaceAll]))
  else
    pos := 0;

  letraID := DM.cdsSLIDE_MUSICA.FieldByName('LETRA_ID').AsInteger;
  if ((DM.cdsSLIDE_MUSICA.FieldByName('TIPO').AsString = 'CAPA') and fmIndex.ckMusicaTituloSlide.Checked)
     or (DM.cdsSLIDE_MUSICA.FieldByName('TIPO').AsString <> 'CAPA') then
  begin
    letra := Trim(DM.cdsSLIDE_MUSICA.FieldByName('LETRA').AsString);
  end else begin
    letra := '';
  end;

  if (DM.cdsSLIDE_MUSICA.FieldByName('TAMANHO_LETRA').AsInteger > 0)
    then pcTexto := DM.cdsSLIDE_MUSICA.FieldByName('TAMANHO_LETRA').AsInteger
    else if (DM.cdsSLIDE_MUSICA.FieldByName('TIPO').AsString = 'CAPA') then pcTexto := 18
    else pcTexto := 14;

  pcTexto_aux := 10; // Default

  // Font colors
  cor_letra := clWhite;
  // TODO: Add cor_letra_aux

  if DM.cdsSLIDE_MUSICA.FieldByName('TIPO').AsString = 'CAPA' then
    Caption := DM.cdsSLIDE_MUSICA.FieldByName('LETRA').AsString;

  format := DM.cdsSLIDE_MUSICA.FieldByName('TIPO').AsString
            + '|' + IntToStr(pcTexto)
            + '|' + DM.cdsSLIDE_MUSICA.FieldByName('LETRA').AsString
            + '|' + ColorToString(clWhite)
            + '|' + DM.cdsSLIDE_MUSICA.FieldByName('IMAGEM').AsString;

  if (format = ult_format) then
  begin
    format := DM.cdsSLIDE_MUSICA.FieldByName('TIPO').AsString
              + '|' + IntToStr(pcTexto)
              + '|' + DM.cdsSLIDE_MUSICA.FieldByName('LETRA').AsString
              + '|' + ColorToString(clWhite)
              + '|' + DM.cdsSLIDE_MUSICA.FieldByName('IMAGEM').AsString;
  end;
  ult_format := format;

  // Set caption and colors
  lblLetra.Caption := AnsiUpperCase(Trim(DM.cdsSLIDE_MUSICA.FieldByName('LETRA').AsString));
  lblLetra.Font.Color := clWhite;
  lblLetra_aux.Caption := '';
  pnlLetra.Color := clBlack;

  if (trim(letra) <> '') or True then // always show for now
  begin
    ajustaTexto;
    lblLetra.Visible := True;
    imgFundoTexto.Visible := True;
  end;

  if (audio) then tmrTempo.Enabled := True;
end;

procedure TfMusica.slideInfo(p: string);
begin
  // Info panel - disabled for now
end;

procedure TfMusica.tmrTempoTimer(Sender: TObject);
var
  B: Boolean;
  pos, len: DWORD;
  nslide: Integer;
  next_time: Integer;
begin
  if not inicio then Exit;
  if not audio then
  begin
    tmrTempo.Enabled := False;
    Exit;
  end;

  B := BASS_ChannelIsActive(bass_channel) = BASS_ACTIVE_PLAYING;
  if B then
  begin
    pos := BASS_ChannelGetPosition(bass_channel, BASS_POS_BYTE);
    len := BASS_ChannelGetLength(bass_channel, BASS_POS_BYTE);

    nslide := DM.cdsSLIDE_MUSICA.RecNo;
    next_time := StrToInt(lbTempos.Items[nslide]);

    if (next_time > 0) and (BASS_ChannelGetPosition(bass_channel, BASS_POS_BYTE) >= next_time) then
    begin
      tmrTempo.Enabled := False;
      acaoSlide('prox', False);
    end;
  end
  else
  begin
    tmrTempo.Enabled := False;
    if not pause then
    begin
      if (albumID > 0) and (DM.qrSLIDE_MUSICA_ALBUM.RecNo < DM.qrSLIDE_MUSICA_ALBUM.RecordCount) then
        acaoAlbum('prox')
      else if (filaArquivos <> nil) and (filaIndice < filaArquivos.Count - 1) then
        acaoArquivo('prox')
      else
        Close;
    end;
  end;
end;

procedure TfMusica.Button1Click(Sender: TObject);
begin
  pauseplay;
end;

procedure TfMusica.Button2Click(Sender: TObject);
begin
  lbTempos.Visible := not lbTempos.Visible;
end;

procedure TfMusica.Button3Click(Sender: TObject);
begin
  DBGrid1.Visible := not DBGrid1.Visible;
end;

procedure TfMusica.Button4Click(Sender: TObject);
begin
  DBMemo1.Visible := not DBMemo1.Visible;
end;

procedure TfMusica.btProxGravaClick(Sender: TObject);
begin
  if fmIndex.pnlModDes.Visible then
    acaoSlide('prox_grava');
end;

procedure TfMusica.btGravaRClick(Sender: TObject);
var
  tempo, rec: integer;
begin
  if not (fmIndex.pnlModDes.Visible) then Exit;

  rec := DM.cdsSLIDE_MUSICA.RecNo;
  tempo := StrToInt(lbTempos.Items[rec-1]) - 100000;
  // DM.qrSLIDE_MUSICA_GRAVA would need to be executed
  lbTempos.Items[rec-1] := IntToStr(tempo);
  DM.cdsSLIDE_MUSICA.Close;
  DM.cdsSLIDE_MUSICA.Open;
  DM.cdsSLIDE_MUSICA.RecNo := rec;
  BASS_ChannelSetPosition(bass_channel, tempo, BASS_POS_BYTE);
end;

procedure TfMusica.btGravaAClick(Sender: TObject);
var
  tempo, rec: integer;
begin
  tempo := BASS_ChannelGetPosition(bass_channel, BASS_POS_BYTE);
  lbTempos.Items[rec-1] := IntToStr(tempo);
  DM.cdsSLIDE_MUSICA.Close;
  DM.cdsSLIDE_MUSICA.Open;
  DM.cdsSLIDE_MUSICA.RecNo := rec;
  fmIndex.AjustaLarguraCamposDBGrid(dbGrid);
end;

procedure TfMusica.carregaTempos;
var
  lista_img: TStringList;
begin
  if (tipo <> 'BD') then Exit;

  lbTempos.Items.Clear;
  DM.qrSLIDE_MUSICA_TEMPOS.Close;
  DM.qrSLIDE_MUSICA_TEMPOS.ParamByName('MUSICA_ID').Value := musicaID;
  DM.qrSLIDE_MUSICA_TEMPOS.Open;
  while not DM.qrSLIDE_MUSICA_TEMPOS.Eof do
  begin
    lbTempos.Items.Add('0' + DM.qrSLIDE_MUSICA_TEMPOS.FieldByName('TEMPO').AsString);
    DM.qrSLIDE_MUSICA_TEMPOS.Next;
  end;
  DM.qrSLIDE_MUSICA_TEMPOS.Close;
end;

procedure TfMusica.converteTempos;
var
  i: Integer;
  tempo: string;
  txt: TStringList;
begin
  txt := TStringList.Create;
  for i := 0 to lbTempos.Items.Count - 1 do
  begin
    tempo := lbTempos.Items[i];
    if Pos(':', tempo) > 0 then
    begin
      txt.Clear;
      // Parse time format
    end;
  end;
end;

procedure TfMusica.CreateParams(var Params: TCreateParams);
begin
  inherited;
  if fmIndex.ckMesmaJanela.Checked then Exit;
  if not FileExists(ParamStr(1)) then
    Params.WndParent := 0;
end;

procedure TfMusica.cursor;
begin
  // Cursor handling
end;

procedure TfMusica.Error(msg: string);
var
  s: string;
begin
  s := msg + #13#10 + 'Verifique se o dispositivo de áudio está conectado em seu computador.' + #13#10 + '(Código do Erro: ' + IntToStr(BASS_ErrorGetCode) + ')';
  Application.MessageBox(PChar(s), fmIndex.titulo, MB_OK + MB_ICONERROR);
end;

procedure TfMusica.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  FreeAndNil(filaArquivos);
  filaIndice := 0;

  if audio then
  begin
    BASS_MusicFree(bass_musica);
    BASS_Free();
  end;
  tmrTempo.Enabled := False;

  ShowCursor(True);

  DM.cdsSLIDE_MUSICA.Close;
  DM.qrSLIDE_MUSICA_ALBUM.Close;

  if fmIndex.externo then DM.tmrSair.Enabled := True;
end;

procedure TfMusica.FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  fmIndex.FormKeyUp(Sender, Key, Shift);
end;

procedure TfMusica.FormResize(Sender: TObject);
begin
  if imgFundo.Visible then
    fmIndex.ajustaImagem(imgFundo, pnlLetra, imgPosicao);

  // ajustaTexto would be called here
  pnlLetra.Refresh;
  pnlLetra.Repaint;
end;

procedure TfMusica.irSlide(num: integer);
begin
  nslide := DM.cdsSLIDE_MUSICA.RecNo;
  slide();
end;

function TfMusica.IsNumeric(const str: string): Boolean;
var
  tempValue: Double;
begin
  Result := TryStrToFloat(str, tempValue);
end;

procedure TfMusica.pauseplay;
begin
  if pause then
    BASS_ChannelPlay(bass_channel, False)
  else
    BASS_ChannelPause(bass_channel);

  pause := not pause;
  tmrTempo.Enabled := not pause;
end;

procedure TfMusica.refresh;
var
  rec: integer;
begin
  rec := DM.cdsSLIDE_MUSICA.RecNo;
  DM.cdsSLIDE_MUSICA.Close;
  DM.cdsSLIDE_MUSICA.Open;
  DM.cdsSLIDE_MUSICA.RecNo := rec;
  fmIndex.AjustaLarguraCamposDBGrid(dbGrid);

  lbTempos.Items.Clear;
  DM.qrSLIDE_MUSICA_TEMPOS.Close;
  DM.qrSLIDE_MUSICA_TEMPOS.ParamByName('MUSICA_ID').Value := musicaID;
  DM.qrSLIDE_MUSICA_TEMPOS.Open;
  while not DM.qrSLIDE_MUSICA_TEMPOS.Eof do
  begin
    lbTempos.Items.Add('0' + DM.qrSLIDE_MUSICA_TEMPOS.FieldByName('TEMPO').AsString);
    DM.qrSLIDE_MUSICA_TEMPOS.Next;
  end;
  DM.qrSLIDE_MUSICA_TEMPOS.Close;

  uslide := -1;
  slide(False);
end;

procedure TfMusica.slide(setPosicao: Boolean);
begin
  // Simplified slide implementation
  nslide := DM.cdsSLIDE_MUSICA.RecNo;
  if (DM.cdsSLIDE_MUSICA.RecNo = uslide) then Exit;
  uslide := DM.cdsSLIDE_MUSICA.RecNo;

  // Set caption and basic properties
  if DM.cdsSLIDE_MUSICA.RecordCount > 0 then
  begin
    lblLetra.Caption := AnsiUpperCase(Trim(DM.cdsSLIDE_MUSICA.FieldByName('LETRA').AsString));
    lblLetra.Visible := True;
  end;

  if setPosicao and audio then
    BASS_ChannelSetPosition(bass_channel, 0, BASS_POS_BYTE);
end;

procedure TfMusica.slideInfo(p: string);
begin
  // Info panel - stub
end;

procedure TfMusica.Button1Click(Sender: TObject);
begin
  pauseplay;
end;

procedure TfMusica.Button2Click(Sender: TObject);
begin
  lbTempos.Visible := not lbTempos.Visible;
end;

procedure TfMusica.Button3Click(Sender: TObject);
begin
  DBGrid1.Visible := not DBGrid1.Visible;
end;

procedure TfMusica.Button4Click(Sender: TObject);
begin
  DBMemo1.Visible := not DBMemo1.Visible;
end;

procedure TfMusica.btProxGravaClick(Sender: TObject);
begin
  if fmIndex.pnlModDes.Visible then
    acaoSlide('prox_grava');
end;

procedure TfMusica.btGravaRClick(Sender: TObject);
var
  tempo, rec: integer;
begin
  if not fmIndex.pnlModDes.Visible then Exit;

  rec := DM.cdsSLIDE_MUSICA.RecNo;
  tempo := StrToInt(lbTempos.Items[rec-1]) - 100000;
  lbTempos.Items[rec-1] := IntToStr(tempo);
  DM.cdsSLIDE_MUSICA.Close;
  DM.cdsSLIDE_MUSICA.Open;
  DM.cdsSLIDE_MUSICA.RecNo := rec;
  BASS_ChannelSetPosition(bass_channel, tempo, BASS_POS_BYTE);
end;

procedure TfMusica.btGravaAClick(Sender: TObject);
var
  tempo, rec: integer;
begin
  tempo := BASS_ChannelGetPosition(bass_channel, BASS_POS_BYTE);
  lbTempos.Items[rec-1] := IntToStr(tempo);
  DM.cdsSLIDE_MUSICA.Close;
  DM.cdsSLIDE_MUSICA.Open;
  DM.cdsSLIDE_MUSICA.RecNo := rec;
  fmIndex.AjustaLarguraCamposDBGrid(dbGrid);
end;

procedure TfMusica.carregaTempos;
begin
  if (tipo <> 'BD') then Exit;

  lbTempos.Items.Clear;
  DM.qrSLIDE_MUSICA_TEMPOS.Close;
  DM.qrSLIDE_MUSICA_TEMPOS.ParamByName('MUSICA_ID').Value := musicaID;
  DM.qrSLIDE_MUSICA_TEMPOS.Open;
  while not DM.qrSLIDE_MUSICA_TEMPOS.Eof do
  begin
    lbTempos.Items.Add('0' + DM.qrSLIDE_MUSICA_TEMPOS.FieldByName('TEMPO').AsString);
    DM.qrSLIDE_MUSICA_TEMPOS.Next;
  end;
  DM.qrSLIDE_MUSICA_TEMPOS.Close;
end;

procedure TfMusica.converteTempos;
var
  i: Integer;
  tempo: string;
  txt: TStringList;
begin
  txt := TStringList.Create;
  try
    for i := 0 to lbTempos.Items.Count - 1 do
    begin
      if Pos(':', lbTempos.Items[i]) > 0 then
      begin
        // Parse time format
      end;
    end;
  finally
    txt.Free;
  end;
end;

procedure TfMusica.CreateParams(var Params: TCreateParams);
begin
  inherited;
  if fmIndex.ckMesmaJanela.Checked then Exit;
  if not FileExists(ParamStr(1)) then
    Params.WndParent := 0;
end;

procedure TfMusica.cursor;
begin
end;

procedure TfMusica.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  FreeAndNil(filaArquivos);
  filaIndice := 0;

  if audio then
  begin
    BASS_MusicFree(bass_musica);
    BASS_Free();
  end;
  tmrTempo.Enabled := False;

  ShowCursor(True);

  DM.cdsSLIDE_MUSICA.Close;
  DM.qrSLIDE_MUSICA_ALBUM.Close;

  if fmIndex.externo then DM.tmrSair.Enabled := True;
end;

procedure TfMusica.FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  fmIndex.FormKeyUp(Sender, Key, Shift);
end;

procedure TfMusica.FormResize(Sender: TObject);
begin
  if imgFundo.Visible then
    fmIndex.ajustaImagem(imgFundo, pnlLetra, imgPosicao);

  pnlLetra.Refresh;
  pnlLetra.Repaint;
end;

procedure TfMusica.irSlide(num: integer);
begin
  nslide := DM.cdsSLIDE_MUSICA.RecNo;
  slide();
end.

