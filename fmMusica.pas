unit fmMusica;
{ Port de TfMusica (Delphi/VCL) para Lazarus/LCL Qt6.

  Janela de projecao dos slides de uma musica. O fluxo e o mesmo do original:
  os slides vem de MUSICAS_SLIDE (carregaSlides/carregaTempos), sao copiados
  para o TBufDataset DM.cdsSLIDE_MUSICA e o slide atual e desenhado em
  lblLetra/lblLetra_aux sobre imgFundo. O audio (BASS) avanca os slides pelo
  tmrTempo e grava os tempos na tabela MUSICAS_LETRA.

  Diferencas do port:
  - TBufDataset do FPC nao tem EmptyDataSet/LogChanges: limpar os slides e
    Close+Open (o Close do FPC descarta os registros);
  - o Delphi reabria o CDS so para repintar a grade depois de gravar TEMPO.
    Aqui os campos ja estao no buffer, entao basta atualizar lbTempos e
    repintar o DBGrid;
  - TForm do LCL nao tem Canvas/TransparentColor: o desenho do fundo no
    Canvas do form e a transparencia da janela ficam de fora por enquanto. }

{$mode objfpc}{$H+}

interface

uses fmFontes,
  SysUtils, Variants, Classes, Graphics, Controls, Forms, Dialogs,
  StdCtrls, ExtCtrls, DB, DBGrids, Grids, DBCtrls, ComCtrls,
  LCLType, LCLIntf,
  Bass, dmComponentes, fmMenu;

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
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure Error(msg: string);
    procedure tmrTempoTimer(Sender: TObject);
    procedure pauseplay();
    procedure btProxGravaClick(Sender: TObject);
    procedure DBGrid1DrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure dbGridDrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure btGravaAClick(Sender: TObject);
    procedure btRefreshClick(Sender: TObject);
    procedure refresh();
    procedure Button1Click(Sender: TObject);
    procedure Button2Click(Sender: TObject);
    procedure Button3Click(Sender: TObject);
    procedure Button4Click(Sender: TObject);
    procedure carregaTempos();
    procedure carregaSlides();
    procedure carregaMusica();
    procedure carregaAlbum();
    procedure converteTempos();
    procedure slideInfo(p: string);
    procedure cursor();
    function IsNumeric(const str: string): Boolean;
    procedure AplicaIconeJanela(AForm: TCustomForm);
  private
    bass_musica: HSAMPLE;
    bass_channel: HCHANNEL;
    next_time: Integer;
    pause: Boolean;
    letraID: Integer;
    uslide: integer;
    pcTexto: Integer;
    pcTexto_aux: Integer;
    ultima_musica_id: Integer;
    uImagem: string;
    uPosicao: Integer;
    imgPosicao: Integer;
    // Imagens de slide que faltam nesta musica, juntadas no carregaTempos
    // para uma pergunta so. Ver verificaArquivosDaMusica.
    imagensFaltando: TStringList;

    // 'Monitor' tambem e propriedade do TCustomForm do LCL: o campo publico
    // do Delphi vira propriedade com storage propria, que esconde a herdada.
    Fmonitor: Integer;
    function GetMonitor: Integer;
    procedure SetMonitor(AValue: Integer);

    procedure limpaSlides;
    procedure gravaTempoSlide(tempo: Integer; const rec: Integer);
    procedure atualizaTemposEditor;
    function caminhoArquivo(const arq: string): string;
    function urlAudioBanco: string;
    function caminhoAudio: string;
    procedure verificaArquivosDaMusica;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure ParaOutrasProjecoes;
  public
    //Para o audio desta projecao, se houver canal tocando (independe da flag
    //audio, que pode ter mudado depois de o canal comecar a tocar).
    procedure ParaAudio;
  public
    musicaID, albumID: Integer;
    inicio: Boolean;
    // Fila de arquivos de slides de uma coletanea personalizada. Vazia
    // quando a exibicao veio de album ou de arquivo avulso.
    filaArquivos: TStringList;
    filaIndice: Integer;
    audio: Boolean;
    fecharSlides, fecharSlidesRetorno: Boolean;
    // "Verificar tudo" escolhido: ver TfmIndex.fechaMusicaEVerifica.
    fecharPorVerificacao: Boolean;
    tipo, param: string;
    nslide: integer;
    nslideOrdem: integer;
    ult_format: string;
    { Reajusta a imagem de fundo do operador ao tamanho final da janela. }
    procedure ReajustaFundoOperador;
    property monitor: Integer read GetMonitor write SetMonitor;
  end;

var
  fMusica: TfMusica;

{ Faixa escura semitransparente atras da letra (ver CarregaFaixaLetra). }
procedure CarregaFaixaLetra(img: TImage);

{ Medicao de rotulos com quebra de linha (usado tambem pela Biblia). }
procedure MedeQuebraTexto(cv: TCanvas; const txt: string; largura: Integer;
  out maxLinha, nLinhas: Integer);
function AjustaRotuloQuebrado(lbl: TLabel; largura: Integer; encolhe: Boolean;
  out maxLinhaOut: Integer): Integer;

implementation

{$R *.lfm}

uses fmMusicaOperador, fmMusicaRetorno, fmTransmitir, fmListaMusica;

{ TfMusica }

function TfMusica.GetMonitor: Integer;
begin
  Result := Fmonitor;
end;

procedure TfMusica.SetMonitor(AValue: Integer);
begin
  Fmonitor := AValue;
end;

procedure TfMusica.acaoAlbum(acao: string);
begin
  if (acao = 'prox')
    then DM.qrSLIDE_MUSICA_ALBUM.Next
  else if (acao = 'ant')
    then DM.qrSLIDE_MUSICA_ALBUM.Prior;

  if (audio) then
  begin
    // Parar o canal antes de liberar (evita que o BASS fique travado
    // com o sample da música anterior quando uma nova e carregada)
    if (bass_channel <> 0) then
      BASS_ChannelStop(bass_channel);
    if (bass_musica <> 0) then
      BASS_SampleFree(bass_musica);
    bass_channel := 0;
    bass_musica := 0;
    ultima_musica_id := 0;
    { inicio continua True (como no Delphi): a janela segue aberta. Com
      False, o tmrTempo saia logo no inicio de cada tique e a proxima musica
      da fila (Reproduzir Todas) ficava parada no primeiro slide; o
      FormActivate tambem refaria a abertura a cada troca de foco. }
    // Nao chamar BASS_Free() aqui: ele libera todo o dispositivo BASS
    // e pode quebrar outras instancias do player no mesmo processo.
  end;
  uslide := -1;
  musicaID := DM.qrSLIDE_MUSICA_ALBUM.FieldByName('ID').AsInteger;
  carregaMusica;
end;

{ Assume a fila de arquivos de uma coletanea personalizada.

  A lista e copiada: quem chamou a libera logo em seguida. }
procedure TfMusica.defineFila(lista: TStringList; indice: Integer);
begin
  if (filaArquivos = nil) then
    filaArquivos := TStringList.Create;

  filaArquivos.Assign(lista);
  filaIndice := indice;
end;

{ Troca de arquivo dentro da fila, como acaoAlbum faz dentro do album.

  O .slja precisa ser extraido a cada troca, e o parametro de audio vale por
  arquivo - por isso passa de novo por preparaArquivoSlides. }
procedure TfMusica.acaoArquivo(acao: string);
var
  pronto: string;
  temAudio: Boolean;
begin
  if (filaArquivos = nil) then
    Exit;

  // Um arquivo invalido nao pode parar a fila: segue procurando no mesmo sentido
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
    // Parar o canal antes de liberar (evita que o BASS fique travado
    // com o sample da música anterior quando uma nova e carregada)
    if (bass_channel <> 0) then
      BASS_ChannelStop(bass_channel);
    if (bass_musica <> 0) then
      BASS_SampleFree(bass_musica);
    bass_channel := 0;
    bass_musica := 0;
    ultima_musica_id := 0;
    { inicio continua True (como no Delphi): a janela segue aberta. Com
      False, o tmrTempo saia logo no inicio de cada tique e a proxima musica
      da fila (Reproduzir Todas) ficava parada no primeiro slide; o
      FormActivate tambem refaria a abertura a cada troca de foco. }
    // Nao chamar BASS_Free() aqui: ele libera todo o dispositivo BASS
    // e pode quebrar outras instancias do player no mesmo processo.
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
      exit;
    end
    else if (ac_album = true) and (filaArquivos <> nil) and (filaIndice > 0) then
    begin
      acaoArquivo('ant');
      exit;
    end
    else uslide := -1;
  end;

  if ((acao = 'ult') or (acao = 'prox'))
     and (DM.cdsSLIDE_MUSICA.RecNo >= DM.cdsSLIDE_MUSICA.RecordCount) then
  begin
    if (ac_album = true) and (albumID > 0) and (DM.qrSLIDE_MUSICA_ALBUM.RecNo < DM.qrSLIDE_MUSICA_ALBUM.RecordCount) then
    begin
      acaoAlbum('prox');
      exit;
    end
    else if (ac_album = true) and (filaArquivos <> nil) and
            (filaIndice < filaArquivos.Count - 1) then
    begin
      acaoArquivo('prox');
      exit;
    end
    else setPosicao := false;
  end;

  if (acao = 'pri') then DM.cdsSLIDE_MUSICA.First
  else if (acao = 'ult') then DM.cdsSLIDE_MUSICA.Last
  else if (acao = 'prox') then DM.cdsSLIDE_MUSICA.Next
  else if (acao = 'ant') then DM.cdsSLIDE_MUSICA.Prior
  else if (acao = 'prox_grava') then
  begin
    if pnGrid.Visible = false then Exit;

    tempo := Integer(BASS_ChannelGetPosition(bass_channel, BASS_POS_BYTE));
    acaoSlide('prox', false);
    rec := DM.cdsSLIDE_MUSICA.RecNo;
    gravaTempoSlide(tempo, rec);
    Exit;
  end;

  if (acao <> 'prox_grava') then
    slide(setPosicao);
end;

{ Faixa escura semitransparente atras da letra (como no Delphi, que embute
  uma imagem 10x10 preta com 75% de opacidade). Arquivo fundo_letra.png fica
  na pasta do executavel; sem o arquivo a faixa simplesmente nao aparece. }
procedure CarregaFaixaLetra(img: TImage);
var
  arq: string;
begin
  if img = nil then Exit;
  img.Stretch := True;
  if img.Picture.Graphic <> nil then Exit;
  arq := ExtractFilePath(ParamStr(0)) + 'fundo_letra.png';
  if FileExists(arq) then
    try
      img.Picture.LoadFromFile(arq);
    except
      { sem faixa: a letra continua aparecendo }
    end;
end;

{ Quebra o texto em palavras dentro de 'largura' usando TextWidth do canvas.
  O DrawText/CALCRECT do Qt6 devolve sempre a largura inteira, por isso a
  quebra e feita aqui. Devolve a largura da linha mais longa e o numero de
  linhas. }
procedure MedeQuebraTexto(cv: TCanvas; const txt: string; largura: Integer;
  out maxLinha, nLinhas: Integer);
var
  palavras: TStringList;
  i: Integer;
  atual, cand: string;
begin
  maxLinha := 0;
  nLinhas := 0;
  if Trim(txt) = '' then Exit;
  { Margem de seguranca: o Qt desenha o texto alguns pixels mais largo que o
    TextWidth; sem a margem a linha longa ultrapassa a janela e sai cortada. }
  largura := largura - largura div 12;
  palavras := TStringList.Create;
  try
    palavras.Delimiter := ' ';
    palavras.StrictDelimiter := True;
    palavras.QuoteChar := #0; { aspas no texto (ex.: versiculo) nao agrupam palavras }
    palavras.DelimitedText := Trim(txt);
    atual := '';
    for i := 0 to palavras.Count - 1 do
    begin
      if palavras[i] = '' then Continue;
      if atual = '' then
        cand := palavras[i]
      else
        cand := atual + ' ' + palavras[i];
      if (atual = '') or (cv.TextWidth(cand) <= largura) then
        atual := cand
      else
      begin
        if cv.TextWidth(atual) > maxLinha then maxLinha := cv.TextWidth(atual);
        Inc(nLinhas);
        atual := palavras[i];
      end;
    end;
    if atual <> '' then
    begin
      if cv.TextWidth(atual) > maxLinha then maxLinha := cv.TextWidth(atual);
      Inc(nLinhas);
    end;
  finally
    palavras.Free;
  end;
end;

{ Quebra o texto em linhas que cabem em 'largura' e devolve o texto ja com as
  quebras de linha (LineEnding). Respeita as quebras que vem do slide (cada
  linha do slide e um paragrafo) e quebra cada paragrafo por palavras. O Qt
  nao quebra o texto de um TLabel com WordWrap nesta janela (a linha passa da
  tela), por isso a quebra e feita aqui e o rotulo recebe linhas prontas.
  Chamar de novo com o texto ja quebrado e idempotente (as linhas ja cabem). }
function QuebraTextoEmLinhas(cv: TCanvas; const txt: string; largura: Integer;
  out maxLinha, nLinhas: Integer): string;
var
  paras, palavras, linhas: TStringList;
  i, j: Integer;
  atual, cand, s: string;
  lw: Integer;
begin
  maxLinha := 0;
  nLinhas := 0;
  Result := '';
  if Trim(txt) = '' then Exit;
  { mesma margem de seguranca de MedeQuebraTexto }
  lw := largura - largura div 12;
  s := StringReplace(txt, #13#10, #10, [rfReplaceAll]);
  s := StringReplace(s, #13, #10, [rfReplaceAll]);
  paras := TStringList.Create;
  palavras := TStringList.Create;
  linhas := TStringList.Create;
  try
    paras.Text := s;
    while (paras.Count > 0) and (Trim(paras[paras.Count - 1]) = '') do
      paras.Delete(paras.Count - 1);
    palavras.Delimiter := ' ';
    palavras.StrictDelimiter := True;
    palavras.QuoteChar := #0; { aspas no texto (ex.: versiculo) nao agrupam palavras }
    for i := 0 to paras.Count - 1 do
    begin
      if Trim(paras[i]) = '' then
      begin
        linhas.Add('');
        Continue;
      end;
      palavras.DelimitedText := Trim(paras[i]);
      atual := '';
      for j := 0 to palavras.Count - 1 do
      begin
        if palavras[j] = '' then Continue;
        if atual = '' then cand := palavras[j]
        else cand := atual + ' ' + palavras[j];
        if (atual = '') or (cv.TextWidth(cand) <= lw) then
          atual := cand
        else
        begin
          linhas.Add(atual);
          atual := palavras[j];
        end;
      end;
      if atual <> '' then linhas.Add(atual);
    end;
    nLinhas := linhas.Count;
    for i := 0 to linhas.Count - 1 do
    begin
      if cv.TextWidth(linhas[i]) > maxLinha then
        maxLinha := cv.TextWidth(linhas[i]);
      if i > 0 then Result := Result + LineEnding;
      Result := Result + linhas[i];
    end;
  finally
    linhas.Free;
    palavras.Free;
    paras.Free;
  end;
end;

{ Ajusta o rotulo como o AutoSize+WordWrap do VCL: a largura passa a ser a da
  linha mais longa (nunca maior que a area disponivel) e a altura e o numero
  de linhas vezes a altura da fonte. Assim o bloco fica encolhido ao texto e
  um rotulo auxiliar posicionado em Left do principal comeca alinhado com a
  primeira palavra. }
function AjustaRotuloQuebrado(lbl: TLabel; largura: Integer; encolhe: Boolean;
  out maxLinhaOut: Integer): Integer;
var
  bmp: TBitmap;
  txt: string;
  maxLinha, nLinhas, alturaLinha: Integer;
begin
  { Largura zero (painel ainda sem tamanho no Qt) deixaria o rotulo com largura
    0 e o texto invisivel. Usa a largura da tela como referencia. }
  if largura <= 0 then
    largura := Screen.Width;
  lbl.AutoSize := False;
  txt := lbl.Caption;
  bmp := TBitmap.Create;
  try
    bmp.Canvas.Font.Assign(lbl.Font);
    alturaLinha := bmp.Canvas.TextHeight('Ag');
    txt := QuebraTextoEmLinhas(bmp.Canvas, txt, largura, maxLinha, nLinhas);
    { o Qt nao quebra este rotulo sozinho: o texto ja vem com as quebras }
    lbl.WordWrap := False;
    if lbl.Caption <> txt then
      lbl.Caption := txt;
    if GetEnvironmentVariable('LOUVORJA_DIAG_TEXTO') = '1' then
      WriteLn(StdErr, 'DIAGTXT ', lbl.Name, ' largura=', largura, ' fonte=', lbl.Font.Name,
        ' fh=', lbl.Font.Height, ' linhas=', nLinhas, ' maxLinha=', maxLinha,
        ' altLinha=', alturaLinha, ' txt=', Copy(txt, 1, 30));
    if (nLinhas <= 0) or (alturaLinha <= 0) then
    begin
      { Sem texto medivel: mantem uma altura estimada, nunca zero. }
      lbl.Width := largura;
      maxLinhaOut := largura;
      lbl.Height := Abs(lbl.Font.Height) * 2;
      if lbl.Height <= 0 then lbl.Height := 40;
    end
    else
    begin
      if encolhe and (maxLinha > 0) and (maxLinha < largura) then
        lbl.Width := maxLinha
      else
        lbl.Width := largura;
      maxLinhaOut := maxLinha;
      lbl.Height := nLinhas * alturaLinha;
    end;
  finally
    bmp.Free;
  end;
  Result := lbl.Height;
end;

{ Base para o tamanho da fonte da operador/retorno: o painel de letra pode
  estar zerado enquanto a janela ainda nao foi dimensionada (fonte com altura
  0 deixa o texto invisivel). Usa a altura da janela nesse caso. }
function BaseAlturaTexto(p: TPanel; f: TForm): Integer;
begin
  if (p <> nil) and (p.Height > 0) then
    Result := p.Height
  else if (f <> nil) and (f.Height > 0) then
    Result := f.Height
  else
    Result := 768;
end;

procedure TfMusica.ajustaTexto();
var
  vTop: Real;
  mxLetra, mxOper, mxRet, mxAux: Integer;
begin
  { Trocar a fonte ausente ANTES de medir o texto (senao as larguras usam
    a fonte substituta e o rotulo fica com o tamanho errado). }
  SubstituiFontesAusentes(Self);
  if fMusicaOperador <> nil then SubstituiFontesAusentes(fMusicaOperador);
  { pcTexto e zerado durante a troca de slide (ver pcTexto := 0); com 0 a
    fonte do rotulo fica com altura 0 e o texto some. Usa os mesmos padroes
    do carregamento do slide. }
  if pcTexto <= 0 then pcTexto := 14;
  if pcTexto_aux <= 0 then pcTexto_aux := 10;
  if fMusicaRetorno <> nil then SubstituiFontesAusentes(fMusicaRetorno);
  lblLetra.Font.Height := Trunc((Self.Height / 100) * pcTexto);
  lblLetra.Top := Self.Height;
  lblLetra.Left := Self.Width;
  { encolhe: a largura passa a ser a da linha mais longa (como o AutoSize do
    Delphi), e a faixa de fundo acompanha o texto }
  AjustaRotuloQuebrado(lblLetra, Self.Width, True, mxLetra);
  vTop := 0.5;
  if (inicio) then
  begin
    if fmIndex.sbAlinhMusica.ItemIndex = 0 then vTop := 0.25
    else if fmIndex.sbAlinhMusica.ItemIndex = 2 then vTop := 0.75;
    lblLetra.Top := Trunc((pnlLetra.Height * vTop) - (lblLetra.Height / 2));
    lblLetra.Left := Trunc((pnlLetra.Width / 2) - (lblLetra.Width / 2));
  end;
  imgFundoTexto.Top := lblLetra.Top - 5;
  imgFundoTexto.Left := lblLetra.Left - 10;
  imgFundoTexto.Width := lblLetra.Width + 20;
  imgFundoTexto.Height := lblLetra.Height + 10;

  if (Trim(lblLetra_aux.Caption) <> '') then
  begin
    lblLetra_aux.Font.Height := Trunc((Self.Height / 100) * pcTexto_aux);

    AjustaRotuloQuebrado(lblLetra_aux, lblLetra.Width, True, mxAux);

    lblLetra_aux.Top := lblLetra.Top - lblLetra_aux.Height;
    lblLetra_aux.Left := lblLetra.Left + (lblLetra.Width - mxLetra) div 2;

    imgFundoTexto.Top := lblLetra_aux.Top - 5;
    imgFundoTexto.Height := lblLetra_aux.Height + lblLetra.Height + 10;
  end;

  if (fmIndex.lerParam('Musicas', 'ModoOperador', '1') = '1') then
  begin
    fMusicaOperador.lblLetra.Font.Height := Trunc((BaseAlturaTexto(fMusicaOperador.pnlLetra, fMusicaOperador) / 100) * pcTexto);
    fMusicaOperador.lblLetra.Top := fMusicaOperador.pnlLetra.Height;
    fMusicaOperador.lblLetra.Left := fMusicaOperador.pnlLetra.Width;
    AjustaRotuloQuebrado(fMusicaOperador.lblLetra, fMusicaOperador.pnlLetra.Width, True, mxOper);
    if (inicio) then
    begin
      fMusicaOperador.lblLetra.Top := Trunc((fMusicaOperador.pnlLetra.Height * vTop) - (fMusicaOperador.lblLetra.Height / 2));
      fMusicaOperador.lblLetra.Left := Trunc((fMusicaOperador.pnlLetra.Width / 2) - (fMusicaOperador.lblLetra.Width / 2));
    end;
    fMusicaOperador.imgFundoTexto.Top := fMusicaOperador.lblLetra.Top - 5;
    fMusicaOperador.imgFundoTexto.Left := fMusicaOperador.lblLetra.Left - 10;
    fMusicaOperador.imgFundoTexto.Width := fMusicaOperador.lblLetra.Width + 20;
    fMusicaOperador.imgFundoTexto.Height := fMusicaOperador.lblLetra.Height + 10;

    if (Trim(fMusicaOperador.lblLetra_aux.Caption) <> '') then
    begin
      fMusicaOperador.lblLetra_aux.Font.Height := Trunc((BaseAlturaTexto(fMusicaOperador.pnlLetra, fMusicaOperador) / 100) * pcTexto_aux);

      AjustaRotuloQuebrado(fMusicaOperador.lblLetra_aux, fMusicaOperador.lblLetra.Width, True, mxAux);

      fMusicaOperador.lblLetra_aux.Top := fMusicaOperador.lblLetra.Top - fMusicaOperador.lblLetra_aux.Height;
      fMusicaOperador.lblLetra_aux.Left := fMusicaOperador.lblLetra.Left + (fMusicaOperador.lblLetra.Width - mxOper) div 2;

      fMusicaOperador.imgFundoTexto.Top := fMusicaOperador.lblLetra_aux.Top - 5;
      fMusicaOperador.imgFundoTexto.Height := fMusicaOperador.lblLetra_aux.Height + fMusicaOperador.lblLetra.Height + 10;
    end;
  end;

  if (fmIndex.lerParam('Musicas', 'ModoRetorno', '1') = '1') then
  begin
    fMusicaRetorno.lblLetra.Font.Height := Trunc((fMusicaRetorno.Height / 100) * StrToInt(fmIndex.seTamanhoTextoRetorno.Text));
    fMusicaRetorno.lblLetra.Top := fMusicaRetorno.Height;
    fMusicaRetorno.lblLetra.Left := fMusicaRetorno.Width;
    AjustaRotuloQuebrado(fMusicaRetorno.lblLetra, fMusicaRetorno.Width, False, mxRet);
    if (inicio) then
    begin
      fMusicaRetorno.lblLetra.Top := Trunc((fMusicaRetorno.pnlLetra.Height * vTop) - (fMusicaRetorno.lblLetra.Height / 2));
      fMusicaRetorno.lblLetra.Left := Trunc((fMusicaRetorno.pnlLetra.Width / 2) - (fMusicaRetorno.lblLetra.Width / 2));
    end;

    if (Trim(fMusicaRetorno.lblLetra_aux.Caption) <> '') then
    begin
      fMusicaRetorno.lblLetra_aux.Font.Height := Trunc((fMusicaRetorno.Height / 100) * 10);

      AjustaRotuloQuebrado(fMusicaRetorno.lblLetra_aux, fMusicaRetorno.lblLetra.Width, True, mxAux);

      fMusicaRetorno.lblLetra_aux.Top := fMusicaRetorno.lblLetra.Top - fMusicaRetorno.lblLetra_aux.Height;
      fMusicaRetorno.lblLetra_aux.Left := fMusicaRetorno.lblLetra.Left + (fMusicaRetorno.lblLetra.Width - mxRet) div 2;
    end;

    fMusicaRetorno.lblLetra_prox.Font.Height := Trunc((fMusicaRetorno.Height / 100) * 12);
    fMusicaRetorno.lblLetra_prox.Top := 0;
    fMusicaRetorno.lblLetra_prox.Refresh;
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
  if (fmIndex.pnlModDes.Visible) then
    acaoSlide('prox_grava');
end;

procedure TfMusica.btRefreshClick(Sender: TObject);
var
  reg: integer;
begin
  refresh;
  reg := DM.cdsSLIDE_MUSICA.RecNo;
  carregaSlides;
  if (reg > 0) and (reg <= DM.cdsSLIDE_MUSICA.RecordCount) then
    DM.cdsSLIDE_MUSICA.RecNo := reg;
  slide(false);
end;

procedure TfMusica.gravaTempoSlide(tempo: Integer; const rec: Integer);
begin
  DM.qrSLIDE_MUSICA_GRAVA.ParamByName('MUSICA_ID').Value := letraID;
  DM.qrSLIDE_MUSICA_GRAVA.ParamByName('TEMPO').Value := tempo;
  DM.qrSLIDE_MUSICA_GRAVA.ExecSQL;
  if (rec > 0) and (rec <= lbTempos.Items.Count) then
    lbTempos.Items[rec - 1] := IntToStr(tempo);
end;

procedure TfMusica.atualizaTemposEditor;
var
  rec: Integer;
begin
  rec := DM.qrLETRA_MUSICA.RecNo;
  DM.qrLETRA_MUSICA.Close;
  DM.qrLETRA_MUSICA.Open;
  DM.qrLETRA_MUSICA.RecNo := rec;
  fmIndex.AjustaLarguraCamposDBGrid(dbGrid);
  dbGrid.Refresh;
end;

procedure TfMusica.btGravaRClick(Sender: TObject);
var
  tempo, rec: integer;
begin
  if not (fmIndex.pnlModDes.Visible) then Exit;

  rec := DM.cdsSLIDE_MUSICA.RecNo;

  tempo := StrToInt(lbTempos.Items[rec - 1]) - 100000;
  gravaTempoSlide(tempo, rec);
  atualizaTemposEditor;
  BASS_ChannelSetPosition(bass_channel, QWORD(tempo), BASS_POS_BYTE);
end;

procedure TfMusica.btGravaAClick(Sender: TObject);
var
  tempo, rec: integer;
begin
  if not (fmIndex.pnlModDes.Visible) then Exit;

  tempo := Integer(BASS_ChannelGetPosition(bass_channel, BASS_POS_BYTE));
  rec := DM.cdsSLIDE_MUSICA.RecNo;
  gravaTempoSlide(tempo, rec);
  atualizaTemposEditor;
end;

procedure TfMusica.carregaAlbum;
begin
  DM.qrSLIDE_MUSICA_ALBUM.Close;
  DM.qrSLIDE_MUSICA_ALBUM.ParamByName('ID_ALBUM').Value := albumID;
  DM.qrSLIDE_MUSICA_ALBUM.Open;
  if musicaID <= 0
    then DM.qrSLIDE_MUSICA_ALBUM.First
    else DM.qrSLIDE_MUSICA_ALBUM.Locate('ID', musicaID, []);
  musicaID := DM.qrSLIDE_MUSICA_ALBUM.FieldByName('ID').AsInteger;
  tipo := 'BD';
  carregaMusica;
end;

procedure TfMusica.ReajustaFundoOperador;
begin
  if (fMusicaOperador = nil) then Exit;
  if (fMusicaOperador.imgFundo.Picture.Graphic = nil) then Exit;
  if (fMusicaOperador.imgFundo.Picture.Height <= 0) then Exit;
  fmIndex.ajustaImagem(fMusicaOperador.imgFundo, fMusicaOperador.pnlLetra, imgPosicao);
end;

procedure TfMusica.carregaImagem(dir: string);
begin
  imgFundo.Visible := false;
  if not (FileExists(dir))
    then imgFundo.Picture := nil
  else
  begin
    try
      imgFundo.Picture.LoadFromFile(dir);
    except
      imgFundo.Picture := nil;
    end;

    if (imgFundo.Picture.Height <= 0) then
    begin
      imgFundo.Picture := nil;
      if (fmIndex.lerParam('Musicas', 'ModoOperador', '1') = '1') then
      begin
        fMusicaOperador.imgFundo.Picture := nil;
        fMusicaOperador.pnlErroMsg.Caption := 'Imagem de fundo "' + dir + '" danificada!';
        fMusicaOperador.pnlErroMsg.Visible := True;
      end;
    end
    else
    begin
      fmIndex.ajustaImagem(imgFundo, pnlLetra, imgPosicao);

      if (fmIndex.lerParam('Musicas', 'ModoOperador', '1') = '1') then
      begin
        try
          fMusicaOperador.imgFundo.Picture.LoadFromFile(dir);
        except
          fMusicaOperador.imgFundo.Picture := nil;
        end;
        fmIndex.ajustaImagem(fMusicaOperador.imgFundo, fMusicaOperador.pnlLetra, imgPosicao);
      end;

      { O Delphi copiava o bitmap para o Canvas do form. O TForm do LCL nao
        expoe Canvas; a imagem ja esta no TImage (imgFundo). }
    end;

    imgFundo.Visible := true;
  end;
end;

procedure TfMusica.limpaSlides;
begin
  if DM.cdsSLIDE_MUSICA.Active then
    DM.cdsSLIDE_MUSICA.Close;
  DM.cdsSLIDE_MUSICA.Open;
end;

function TfMusica.caminhoArquivo(const arq: string): string;
begin
  Result := StringReplace(arq, '*', ExtractFilePath(Application.ExeName), [rfIgnoreCase, rfReplaceAll]);
  { O banco guarda caminhos do Windows (\). No Linux o FileExists falhava e o
    fundo nunca era carregado: converte para o separador do sistema. }
  Result := StringReplace(Result, '\', PathDelim, [rfIgnoreCase, rfReplaceAll]);
  {$IFDEF MSWINDOWS}
  Result := StringReplace(Result, '/', '\', [rfIgnoreCase, rfReplaceAll]);
  Result := StringReplace(Result, '\\', '\', [rfIgnoreCase, rfReplaceAll]);
  {$ENDIF}
  if FileExists(ExtractFilePath(param) + PathDelim + Result) then
    Result := ExtractFilePath(param) + PathDelim + Result;
end;

procedure TfMusica.ParaAudio;
begin
  if (bass_channel <> 0) then
    BASS_ChannelStop(bass_channel);
  if (bass_musica <> 0) then
    BASS_SampleFree(bass_musica);
  bass_channel := 0;
  bass_musica := 0;
  ultima_musica_id := 0;
end;

//So uma projecao de musica toca por vez. Uma janela de musica que ficou para
//tras (ex.: aberta duas vezes por um clique duplicado, com o ponteiro global
//fMusica ja apontando para a nova) continuaria tocando escondida, e o ESC so
//fecha a projecao atual. Aqui toda outra TfMusica para o audio dela.
procedure TfMusica.ParaOutrasProjecoes;
var
  i: Integer;
begin
  for i := 0 to Screen.FormCount - 1 do
    if (Screen.Forms[i] <> Self) and (Screen.Forms[i] is TfMusica) then
      TfMusica(Screen.Forms[i]).ParaAudio;
end;

{ O URL_MUSICA so vem preenchido no slide de capa, o primeiro, e o
  carregaSlides deixa o cursor no ultimo: le sempre do primeiro e devolve o
  cursor para onde estava. }
function TfMusica.urlAudioBanco: string;
var
  marca: TBookmark;
begin
  Result := '';
  if (not DM.cdsSLIDE_MUSICA.Active) or DM.cdsSLIDE_MUSICA.IsEmpty then
    Exit;

  marca := DM.cdsSLIDE_MUSICA.GetBookmark;
  DM.cdsSLIDE_MUSICA.DisableControls;
  try
    DM.cdsSLIDE_MUSICA.First;
    Result := DM.cdsSLIDE_MUSICA.FieldByName('URL_MUSICA').AsString;
  finally
    if DM.cdsSLIDE_MUSICA.BookmarkValid(marca) then
      DM.cdsSLIDE_MUSICA.GotoBookmark(marca);
    DM.cdsSLIDE_MUSICA.EnableControls;
  end;
end;

function TfMusica.caminhoAudio: string;
begin
  Result := caminhoArquivo(urlAudioBanco);
  if (Result <> '') and (musicaID > 0) then
    Result := fmIndex.dir_config + 'musicas' + PathDelim + Result;

  // Transicao mp3 -> opus: se o .opus ainda nao foi baixado mas existe o
  // .mp3 de mesmo nome, toca o mp3
  Result := fmIndex.audioComAlternativaMp3(Result);
end;

{ Junta tudo que falta nesta musica - imagens dos slides e audio - e pergunta
  uma vez so. Antes era uma pergunta por arquivo: uma musica com audio e duas
  imagens em falta rendia tres perguntas e tres downloads. }
procedure TfMusica.verificaArquivosDaMusica;
var
  lista: TStringList;
  i, falhas: Integer;
  escolha: TModalResult;
  musica: string;
  faltaAudio, faltaImagem: Boolean;
begin
  if (imagensFaltando = nil) then
    Exit;

  try
    lista := TStringList.Create;
    try
      for i := 0 to imagensFaltando.Count - 1 do
        lista.Add('config' + PathDelim + 'imagens' + PathDelim + imagensFaltando[i]);

      faltaAudio := False;
      if (audio) and (musicaID > 0) then
      begin
        musica := caminhoAudio;
        if (Trim(musica) <> '') and (not FileExists(musica)) then
        begin
          faltaAudio := True;
          lista.Add('config' + PathDelim + 'musicas' + PathDelim + StringReplace(urlAudioBanco, '/', PathDelim, [rfIgnoreCase, rfReplaceAll]));
        end;
      end;

      if (lista.Count <= 0) then
        Exit;

      escolha := fmIndex.resolveArquivosFaltando(lista, Ord(faltaAudio), imagensFaltando.Count);
    finally
      lista.Free;
    end;

    // Quem fecha a musica e abre a verificacao e o fechaMusicaEVerifica
    if (escolha = mrAll) then
    begin
      fecharPorVerificacao := True;
      Exit;
    end;

    // Quem escolheu abrir sem baixar nao precisa de aviso: foi escolha dele
    if (escolha <> mrYes) then
      Exit;

    falhas := 0;
    faltaImagem := False;
    for i := 0 to imagensFaltando.Count - 1 do
      if not FileExists(fmIndex.dir_config + 'imagens' + PathDelim + imagensFaltando[i]) then
      begin
        faltaImagem := True;
        Inc(falhas);
      end;

    if faltaAudio then
    begin
      faltaAudio := not FileExists(caminhoAudio);
      if faltaAudio then
        Inc(falhas);
    end;

    fmIndex.avisaArquivosNaoBaixados(falhas, faltaAudio, faltaImagem);
  finally
    FreeAndNil(imagensFaltando);
  end;
end;

procedure TfMusica.carregaMusica;
var
  musica: string;
begin
  fmIndex.gravaLog('carregaMusica: entrada musicaID=' + IntToStr(musicaID) + ' ultima_musica_id=' + IntToStr(ultima_musica_id) + ' audio=' + BoolToStr(audio));

  // Se a mesma musica ja esta carregada, nao recarrega o BASS (evita
  // BASS_ERROR_ALREADY e sobreposicao de amostras de audio)
  if (musicaID = ultima_musica_id) and (ultima_musica_id > 0) then
  begin
    fmIndex.gravaLog('carregaMusica: mesma musica ja carregada, pulando BASS');
    Exit;
  end;

  fecharPorVerificacao := False;
  FreeAndNil(imagensFaltando);
  imagensFaltando := TStringList.Create;

  carregaSlides();
  carregaTempos();
  verificaArquivosDaMusica();

  // Verificar tudo varre o acervo inteiro e demora: nao faz sentido deixar a
  // musica esperando por ela
  if fecharPorVerificacao then
  begin
    fmIndex.agendaVerificacaoArquivos;
    Exit;
  end;

  if DM.tmrSair.Enabled = true then Exit;

  if (fmIndex.pnlModDes.Visible) then
  begin
    DM.qrLETRA_MUSICA.Close;
    DM.qrLETRA_MUSICA.ParamByName('MUSICA_ID').Value := musicaID;
    DM.qrLETRA_MUSICA.Open;
  end;

  nslide := 1;
  acaoSlide('pri', False, False);

  fmIndex.AjustaLarguraCamposDBGrid(dbGrid);

  if (audio) then
  begin
    musica := caminhoAudio;
    if (Trim(musica) = '') then audio := false;

    fmIndex.gravaLog('carregaMusica: musicaID=' + IntToStr(musicaID) + ' musica=' + musica + ' audio=' + BoolToStr(audio));

    // A pergunta de download ja foi feita no verificaArquivosDaMusica, com
    // todos os arquivos da musica de uma vez
    if (audio) and not (FileExists(musica)) then
      audio := False;

    // Dois ifs no lugar de if/else: baixado agora, o audio toca nesta mesma
    // abertura em vez de so na proxima
    if (audio) then
    begin
      // check the correct BASS was loaded
      if ((BASS_GetVersion shr 16) <> BASSVERSION) then
      begin
        Application.MessageBox(PChar('A versão do seu arquivo "BASS.DLL" está incorreta!'), fmIndex.TITULO, mb_OK + mb_IconError);
        audio := false;
      end;

      ParaOutrasProjecoes;

      // Libera recursos do BASS da música anterior antes de carregar a nova
      if (bass_channel <> 0) then
        BASS_ChannelStop(bass_channel);
      if (bass_musica <> 0) then
        BASS_SampleFree(bass_musica);
      bass_channel := 0;
      bass_musica := 0;

      // Initialize audio - default device, 44100hz, stereo, 16 bits
      try
        BASS_Init(-1, 44100, 0, Handle, nil);
      except
        //
      end;
      fmIndex.gravaLog('carregaMusica: BASS_Init done, error=' + IntToStr(BASS_ErrorGetCode));

      try
        fmIndex.carregaPluginsBass;
        bass_musica := BASS_SampleLoad(False, PChar(musica), 0, 0, 3, BASS_SAMPLE_OVER_POS or BASS_UNICODE);
        bass_channel := BASS_SampleGetChannel(bass_musica, False);
        fmIndex.gravaLog('carregaMusica: BASS_SampleLoad bass_musica=' + IntToStr(Integer(bass_musica)) + ' error=' + IntToStr(BASS_ErrorGetCode));
        if not BASS_ChannelPlay(bass_channel, False) then
        begin
          Error('Erro ao reproduzir áudio "' + musica + '"!');
          audio := false;
          fmIndex.gravaLog('carregaMusica: BASS_ChannelPlay FAILED error=' + IntToStr(BASS_ErrorGetCode));
        end
        else
          fmIndex.gravaLog('carregaMusica: BASS_ChannelPlay OK');
      except
        Application.MessageBox(PChar('O programa travou ao tentar reproduzir áudio "' + musica + '"'), fmIndex.TITULO, MB_OK + MB_IconError);
        audio := false;
      end;

    ultima_musica_id := musicaID;

    converteTempos();
      if (audio) then
        next_time := StrToInt(lbTempos.Items[DM.cdsSLIDE_MUSICA.RecNo]);

      tmrTempo.Enabled := audio;
    end;

    if not audio then
    begin
      slideInfo('SEM_AUDIO');
      if (fmIndex.lerParam('Musicas', 'ModoOperador', '1') = '1') then
      begin
        fMusicaOperador.pnlProgress.Visible := audio;
        fMusicaOperador.btPausePlay.Visible := audio;
      end;
    end;
  end;
end;

procedure TfMusica.carregaSlides;
var
  i: integer;
  numHino: string;
  capaNum: boolean;
  tamTitulo: integer;
  tempo: string;
  info: string;
  aimg, uimg: string;
  apos, upos: string;
  uCor, uLetra: string;
begin
  limpaSlides;
  lbLetras.Items.Clear;

  uimg := '';
  upos := '0';
  aimg := '';
  apos := '0';
  uCor := '';
  uLetra := '';
  info := '';
  if not audio
    then info := 'SEM_AUDIO'
    else info := 'COM_AUDIO';

  if (tipo = 'BD') then
  begin
    DM.qrSLIDE_MUSICA.Close;
    DM.qrSLIDE_MUSICA.ParamByName('MUSICA_ID').Value := musicaID;
    DM.qrSLIDE_MUSICA.Open;

    // O numero so existe para o Hinario Adventista; consultar a tabela dele ja
    // deixa de fora o Hinario 1996 e qualquer outra colecao
    numHino := '';
    if (musicaID > 0) and (fmIndex.ckMusicaNumeroHino.Checked) then
    begin
      try
        DM.qrHINO_NUMERO.Close;
        DM.qrHINO_NUMERO.ParamByName('ID').Value := musicaID;
        DM.qrHINO_NUMERO.Open;
        if not DM.qrHINO_NUMERO.IsEmpty then
          numHino := Trim(DM.qrHINO_NUMERO.FieldByName('FAIXA').AsString);
        if (numHino <> '') then
          numHino := 'Hino ' + numHino;
        DM.qrHINO_NUMERO.Close;
      except
        numHino := '';
      end;
    end;

    while not DM.qrSLIDE_MUSICA.eof do
    begin
      if (DM.qrSLIDE_MUSICA.RecNo <= 1) and (param = 'PB') and (DM.qrSLIDE_MUSICA.FieldByName('URL_MUSICA_PB').AsString = '') then
      begin
        Application.MessageBox(PChar('Esta música não possui playback. Será utilizado o áudio cantado!'), fmIndex.TITULO, mb_OK + MB_IconExclamation);
        param := '';
      end;

      if (audio) and (param = 'PB')
        then info := 'PB'
      else if (audio) then
        info := 'CANTADO';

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
      // Numero do hino sobre o titulo. Vai no texto auxiliar, que a transmissao
      // nao envia (so o lblLetra segue para o servidor), entao nao interfere nela.
      // Nao sobrescreve um auxiliar que a musica ja tenha.
      capaNum := (numHino <> '') and
                 (DM.qrSLIDE_MUSICA.FieldByName('TIPO').AsString = 'CAPA') and
                 (Trim(DM.qrSLIDE_MUSICA.FieldByName('LETRA_AUX').AsString) = '');
      if capaNum
        then DM.cdsSLIDE_MUSICA.FieldByName('LETRA_AUX').Value := numHino
        else DM.cdsSLIDE_MUSICA.FieldByName('LETRA_AUX').Value := DM.qrSLIDE_MUSICA.FieldByName('LETRA_AUX').AsString;
      DM.cdsSLIDE_MUSICA.FieldByName('ORDEM').Value := DM.qrSLIDE_MUSICA.FieldByName('ORDEM').AsInteger;
      if (param = 'PB')
        then DM.cdsSLIDE_MUSICA.FieldByName('TEMPO').Value := DM.qrSLIDE_MUSICA.FieldByName('TEMPO_PB').AsString
        else DM.cdsSLIDE_MUSICA.FieldByName('TEMPO').Value := DM.qrSLIDE_MUSICA.FieldByName('TEMPO').AsString;

      if fmIndex.ckSlideTxtFormatPerso.Checked then
      begin
        DM.cdsSLIDE_MUSICA.FieldByName('FUNDO_LETRA').Value := not fmIndex.ckMusicaFundoTransparente.Checked;
        if DM.qrSLIDE_MUSICA.RecNo = 1 then
        begin
          DM.cdsSLIDE_MUSICA.FieldByName('TAMANHO_LETRA').Value := fmIndex.seTamanhoTitulo.Text;
          DM.cdsSLIDE_MUSICA.FieldByName('COR_LETRA').Value := ColorToString(fmIndex.corTituloMusica.ColorValue);
        end
        else
        begin
          DM.cdsSLIDE_MUSICA.FieldByName('TAMANHO_LETRA').Value := fmIndex.seTamanhoTexto.Text;
          if (uLetra <> '') and (Trim(uLetra) = Trim(DM.qrSLIDE_MUSICA.FieldByName('LETRA').AsString)) then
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
          uLetra := DM.qrSLIDE_MUSICA.FieldByName('LETRA').AsString;
        end;
        DM.cdsSLIDE_MUSICA.FieldByName('TAMANHO_LETRA_AUX').Value := fmIndex.seTamanhoTextoAux.Text;
        DM.cdsSLIDE_MUSICA.FieldByName('COR_LETRA_AUX').Value := ColorToString(fmIndex.corTextoRepetido.ColorValue);
      end
      else
      begin
        DM.cdsSLIDE_MUSICA.FieldByName('FUNDO_LETRA').Value := (DM.qrSLIDE_MUSICA.FieldByName('FUNDO_LETRA').AsInteger = 1);
        DM.cdsSLIDE_MUSICA.FieldByName('TAMANHO_LETRA').Value := DM.qrSLIDE_MUSICA.FieldByName('TAMANHO_LETRA').AsInteger;
        DM.cdsSLIDE_MUSICA.FieldByName('COR_LETRA').Value := DM.qrSLIDE_MUSICA.FieldByName('COR_LETRA').AsString;
        DM.cdsSLIDE_MUSICA.FieldByName('TAMANHO_LETRA_AUX').Value := DM.qrSLIDE_MUSICA.FieldByName('TAMANHO_LETRA_AUX').AsInteger;
        DM.cdsSLIDE_MUSICA.FieldByName('COR_LETRA_AUX').Value := DM.qrSLIDE_MUSICA.FieldByName('COR_LETRA_AUX').AsString;
      end;

      // O numero do hino fica com metade da altura do titulo. Calculado a partir
      // do tamanho que este slide vai usar, para acompanhar se o titulo mudar
      if capaNum then
      begin
        tamTitulo := DM.cdsSLIDE_MUSICA.FieldByName('TAMANHO_LETRA').AsInteger;
        // Mesmo padrao que o acaoSlide adota na capa quando nada foi definido
        if (tamTitulo <= 0) then
          tamTitulo := 18;
        if (tamTitulo < 2) then
          tamTitulo := 2;
        DM.cdsSLIDE_MUSICA.FieldByName('TAMANHO_LETRA_AUX').Value := tamTitulo div 2;
      end;
      if fmIndex.ckSlideImgFormatPerso.Checked then
      begin
        if (fmIndex.ckFundoTransparente.Checked) then
        begin
          DM.cdsSLIDE_MUSICA.FieldByName('COR_FUNDO').Value := Self.Color;
          DM.cdsSLIDE_MUSICA.FieldByName('IMAGEM').Value := '';
          DM.cdsSLIDE_MUSICA.FieldByName('IMAGEM_POSICAO').Value := fmIndex.posicaoFundo.ItemIndex + 1;
        end
        else
        begin
          DM.cdsSLIDE_MUSICA.FieldByName('COR_FUNDO').Value := ColorToString(fmIndex.corFundoMusica.ColorValue);
          DM.cdsSLIDE_MUSICA.FieldByName('IMAGEM').Value := fmIndex.imgFundoMusica.Text;
          DM.cdsSLIDE_MUSICA.FieldByName('IMAGEM_POSICAO').Value := fmIndex.posicaoFundo.ItemIndex + 1;
        end;
      end
      else
      begin
        DM.cdsSLIDE_MUSICA.FieldByName('COR_FUNDO').Value := '$0000000';
        aimg := DM.qrSLIDE_MUSICA.FieldByName('IMAGEM').AsString;
        apos := DM.qrSLIDE_MUSICA.FieldByName('IMAGEM_POSICAO').AsString;
        if aimg = '' then
        begin
          aimg := uimg;
          apos := upos;
        end
        else
        begin
          uimg := aimg;
          upos := apos;
        end;
        DM.cdsSLIDE_MUSICA.FieldByName('IMAGEM').Value := fmIndex.dir_config + 'imagens' + PathDelim + aimg;
        DM.cdsSLIDE_MUSICA.FieldByName('IMAGEM_POSICAO').Value := '0' + apos;
      end;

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
      tempo := '0' + DM.cdsSLIDE_MUSICA.FieldByName('TEMPO').AsString;
      lbTempos.Items.Add(tempo);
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
    { Port: com o dataset aberto (limpaSlides) o LoadFromFile do FPC nao
      carrega nada e a projecao do Editor de Musicas saia vazia }
    DM.cdsSLIDE_MUSICA.Close;
    DM.cdsSLIDE_MUSICA.LoadFromFile(param);
    DeleteFile(param);
    lbTempos.Items.Clear;
    DM.cdsSLIDE_MUSICA.First;
    while not DM.cdsSLIDE_MUSICA.Eof do
    begin
      tempo := '0' + DM.cdsSLIDE_MUSICA.FieldByName('TEMPO').AsString;
      lbTempos.Items.Add(tempo);
      DM.cdsSLIDE_MUSICA.Next;
    end;
    if lbTempos.Items.Count > 0 then lbTempos.Items[0] := '0';
    DM.cdsSLIDE_MUSICA.First;
  end;

  slideInfo(info);
end;

procedure TfMusica.carregaTempos;
var
  imagem: string;
begin
  if (tipo <> 'BD') then Exit;

  lbTempos.Items.Clear;
  DM.qrSLIDE_MUSICA_TEMPOS.Close;
  DM.qrSLIDE_MUSICA_TEMPOS.ParamByName('MUSICA_ID').Value := musicaID;
  DM.qrSLIDE_MUSICA_TEMPOS.Open;
  while not DM.qrSLIDE_MUSICA_TEMPOS.eof do
  begin
    if (param = 'PB')
      then lbTempos.Items.Add('0' + DM.qrSLIDE_MUSICA_TEMPOS.FieldByName('TEMPO_PB').AsString)
      else lbTempos.Items.Add('0' + DM.qrSLIDE_MUSICA_TEMPOS.FieldByName('TEMPO').AsString);

    // Nada de perguntar aqui: so junta o que falta, uma vez por imagem. Quem
    // pergunta, para tudo de uma vez, e o verificaArquivosDaMusica.
    imagem := DM.qrSLIDE_MUSICA_TEMPOS.FieldByName('IMAGEM').AsString;
    if (imagensFaltando <> nil) and (imagem <> '')
    and (not FileExists(fmIndex.dir_config + 'imagens' + PathDelim + imagem))
    and (imagensFaltando.IndexOf(imagem) = -1) then
      imagensFaltando.Add(imagem);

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
      txt.Clear;
      tempo := lbTempos.Items[i];
      if Pos(':', tempo) > 0 then
      begin
        ExtractStrings([':'], [], PChar(tempo), txt);
        if (txt.Count) = 3 then
          tempo := IntToStr((StrToInt('0' + txt[0]) * 60 * 60) + (StrToInt('0' + txt[1]) * 60) + StrToInt('0' + txt[2]))
        else
          tempo := IntToStr((StrToInt('0' + txt[0]) * 60) + StrToInt('0' + txt[1]));

        tempo := IntToStr(BASS_ChannelSeconds2Bytes(bass_channel, StrToFloat(tempo)));
        lbTempos.Items[i] := tempo;
      end;
    end;
  finally
    txt.Free;
  end;
end;

procedure TfMusica.CreateParams(var Params: TCreateParams);
begin
  inherited;
  if (fmIndex.ckMesmaJanela.Checked = true) then Exit;
  if not FileExists(ParamStr(1))
    then Params.WndParent := 0;
end;

procedure TfMusica.cursor;
begin
  // O Delphi escondia/mostrava o cursor conforme a posicao do mouse. Fica
  // sem efeito no port ate o reposicionamento da janela ser revisto.
end;

procedure TfMusica.DBGrid1DrawColumnCell(Sender: TObject; const Rect: TRect;
  DataCol: Integer; Column: TColumn; State: TGridDrawState);
begin
  fmIndex.DBGridDrawColumnCell(Sender, Rect, DataCol, Column, State);
end;

procedure TfMusica.dbGridDrawColumnCell(Sender: TObject; const Rect: TRect;
  DataCol: Integer; Column: TColumn; State: TGridDrawState);
begin
  fmIndex.DBGridDrawColumnCell(Sender, Rect, DataCol, Column, State);
end;

procedure TfMusica.Error(msg: string);
var
  s: string;
begin
  s := msg + #13#10 + 'Verifique se o dispositivo de áudio está conectado em seu computador.' + #13#10 + '(Código do Erro: ' + IntToStr(BASS_ErrorGetCode) + ')';
  Application.MessageBox(PChar(s), fmIndex.TITULO, mb_OK + mb_IconError);
end;

procedure TfMusica.FormActivate(Sender: TObject);
begin
  SubstituiFontesAusentes(Self);
  fmIndex.gravaLog('FormActivate: INICIO inicio=' + BoolToStr(inicio) + ' musicaID=' + IntToStr(musicaID) + ' albumID=' + IntToStr(albumID));
  ult_format := '';

  { Delphi nao altera FormStyle aqui: a opcao Topo apenas grava o parametro.
    Deixar a janela de projecao em fsStayOnTop no Qt6/KWin gera troca de foco
    a cada ativacao. }
  fmIndex.desenvolvedor(fmIndex.pnlModDes.Visible);
  fmIndex.gravaLog('FormActivate: apos desenvolvedor');
  if not DM.cdsSLIDE_MUSICA.Active then
  begin
    fmIndex.gravaLog('FormActivate: antes CreateDataSet');
    DM.cdsSLIDE_MUSICA.CreateDataSet;
    fmIndex.gravaLog('FormActivate: apos CreateDataSet');
  end
  else
    fmIndex.gravaLog('FormActivate: cdsSLIDE_MUSICA ja ativo');

  { O dmComponentes deixa o cdsSLIDE_MUSICA ativo com o indice padrao do
    TBufDataset (DEFAULT_ORDER). No caminho real do operador isso fazia o
    DBGrid/RecNo falhar com "Could not find the requested record", porque o
    FormActivate antigo so configurava o indice quando o dataset estava
    inativo. A projecao sempre usa ORDEM. }
  { Delphi (if inicio <> true): a inicializacao (reabrir os slides e a letra)
    so roda na primeira ativacao da janela. Sem esta guarda, cada troca de foco
    entre projecao e operador fechava cdsSLIDE_MUSICA e o operador passava a
    dar "inactive dataset" (tela preta). }
  if inicio then
    Exit;
  fmIndex.gravaLog('FormActivate: apos CreateDataSet');
  if DM.cdsSLIDE_MUSICA.Active then
    DM.cdsSLIDE_MUSICA.Close;
  fmIndex.gravaLog('FormActivate: antes IndexName');
  try
    DM.cdsSLIDE_MUSICA.IndexName := '';
  except
    fmIndex.gravaLog('FormActivate: excecao em IndexName');
  end;
  fmIndex.gravaLog('FormActivate: apos IndexName');
  try
    DM.cdsSLIDE_MUSICA.IndexFieldNames := 'ORDEM';
  except
    fmIndex.gravaLog('FormActivate: excecao em IndexFieldNames');
  end;
  fmIndex.gravaLog('FormActivate: apos IndexFieldNames');

    slideInfo('');
    lblLetra.Font.Name := 'DIN Condensed';
    lblLetra_aux.Font.Name := 'DIN Condensed';

    Self.Caption := '';
    uslide := 0;
    imgPosicao := 5;
    pcTexto := 0;
    pcTexto_aux := 0;
    fecharSlides := False;
    fecharSlidesRetorno := False;

    next_time := 0;
    pause := false;
    letraID := -1;
    lblLetra.Visible := False;
    lblLetra_aux.Visible := False;
    imgFundoTexto.Visible := False;
    { faixa escura atras da letra (Delphi: imagem embutida no DFM) }
    CarregaFaixaLetra(imgFundoTexto);
    if fMusicaOperador <> nil then
      CarregaFaixaLetra(fMusicaOperador.imgFundoTexto);
    imgFundo.Picture := nil;

    pnlLetra.DoubleBuffered := True;

    if fmIndex.ckSlideImgFormatPerso.Checked then
    begin
      if (fmIndex.ckFundoTransparente.Checked) then
      begin
        imgFundo.Visible := False;
        Self.Color := 1;
        { TransparentColor/TransparentColorValue nao existem no TForm do LCL. }
      end
      else
      begin
        Self.Color := clBlack;
        imgFundo.Visible := true;
      end;
    end
    else
    begin
      Self.Color := clBlack;
      imgFundo.Visible := true;
    end;

    if (fmIndex.lerParam('Musicas', 'ModoOperador', '1') = '1') then
    begin
      fMusicaOperador.Caption := Self.Caption;
      fMusicaOperador.lblLetra.Font.Name := lblLetra.Font.Name;
      fMusicaOperador.lblLetra_aux.Font.Name := lblLetra_aux.Font.Name;
      fMusicaOperador.lblLetra.Visible := lblLetra.Visible;
      fMusicaOperador.lblLetra_aux.Visible := lblLetra_aux.Visible;
      fMusicaOperador.imgFundoTexto.Visible := imgFundoTexto.Visible;
      fMusicaOperador.imgFundo.Picture := imgFundo.Picture;
      fMusicaOperador.pnlLetra.DoubleBuffered := pnlLetra.DoubleBuffered;
    end;

    if (fmIndex.lerParam('Musicas', 'ModoRetorno', '1') = '1') then
    begin
      fMusicaRetorno.Caption := Self.Caption;
      fMusicaRetorno.lblLetra.Font.Name := lblLetra.Font.Name;
      fMusicaRetorno.lblLetra_aux.Font.Name := lblLetra_aux.Font.Name;
      fMusicaRetorno.lblLetra_prox.Font.Name := lblLetra.Font.Name;
      fMusicaRetorno.pnlLetra.DoubleBuffered := pnlLetra.DoubleBuffered;
    end;

    fmIndex.gravaLog('FormActivate: chama carregaMusica, musicaID=' + IntToStr(musicaID) + ' audio=' + BoolToStr(audio));
    if (albumID > 0)
      then carregaAlbum()
      else carregaMusica();

    inicio := True;
end;

procedure TfMusica.FormClose(Sender: TObject; var aAction: TCloseAction);
begin
  // A fila so vale para esta exibicao: some junto com a janela
  FreeAndNil(filaArquivos);
  filaIndice := 0;
  { So esconde (regra do port): o ponteiro global fMusica continua valido;
    com caFree ele apontava para um form destruido e o proximo Close da
    abreLetraMusica dava Access Violation. }
  aAction := caHide;

  if (fTransmitir.btServidor.ImageIndex <> 8) then
  begin
    fmIndex.gravaParamServer('MUSICA', 'letra', '');
    fmIndex.gravaParamServer('MUSICA', 'letra_prox', '');
  end;

  fmIndex.fadeJanela(Self, 0);

  // Para o audio sempre que houver canal, e nao so quando a flag audio esta
  // ligada: a flag pode ter sido desligada depois de o canal comecar a tocar,
  // e o ESC fechava o slide com a musica continuando.
  // Nao chamar BASS_Free() aqui: ele libera todo o dispositivo BASS
  // e pode quebrar outras instancias do player no mesmo processo.
  ParaAudio;
  if (audio) then
    inicio := False;
  tmrTempo.Enabled := False;

  Screen.Cursor := crDefault;

  DM.cdsSLIDE_MUSICA.Close;
  DM.qrSLIDE_MUSICA_ALBUM.Close;
  DM.qrLETRA_MUSICA.Close;

  if (fMusicaOperador <> nil) and (fecharSlides <> True) then
  begin
    fMusicaOperador.Tag := 0;
    fMusicaOperador.Close;
  end;

  if (fMusicaRetorno <> nil) and (fecharSlidesRetorno <> True) then
  begin
    fMusicaRetorno.Tag := 0;
    fMusicaRetorno.Close;
  end;

  if (fmIndex.externo) then DM.tmrSair.Enabled := True;

  { Projecao aberta a partir da lista de musicas: ao fechar o slide o foco
    volta para a lista (a janela principal fica desativada enquanto ela
    estiver aberta - ver TfmIndex.MostraListaMusica). Adiado: o operador
    ainda vai ser escondido depois deste FormClose. }
  if (fListaMusica <> nil) and fListaMusica.Visible then
    fmIndex.FocaListaMusica;
end;

procedure TfMusica.FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  fmIndex.FormKeyUp(Sender, Key, Shift);
end;

procedure TfMusica.FormResize(Sender: TObject);
begin
  if (imgFundo.Visible) then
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
  if (pause) then
  begin
    BASS_ChannelPlay(bass_channel, False);
    if (fmIndex.lerParam('Musicas', 'ModoOperador', '1') = '1') then
      fMusicaOperador.btPausePlay.ImageIndex := 15;
  end
  else
  begin
    BASS_ChannelPause(bass_channel);
    if (fmIndex.lerParam('Musicas', 'ModoOperador', '1') = '1') then
      fMusicaOperador.btPausePlay.ImageIndex := 8;
  end;

  pause := not pause;
  tmrTempo.Enabled := not pause;
end;

procedure TfMusica.refresh;
var
  rec: integer;
begin
  { No Delphi o CDS era fechado/aberto para repintar. O TBufDataset do FPC
    descarta os registros no Close, entao recarrega so o editor (qrLETRA) e
    os tempos, mantendo os slides que ja estao no buffer. }
  rec := DM.qrLETRA_MUSICA.RecNo;
  DM.qrLETRA_MUSICA.Close;
  DM.qrLETRA_MUSICA.Open;
  DM.qrLETRA_MUSICA.RecNo := rec;
  fmIndex.AjustaLarguraCamposDBGrid(dbGrid);
  dbGrid.Refresh;

  lbTempos.Items.Clear;
  DM.qrSLIDE_MUSICA_TEMPOS.Close;
  DM.qrSLIDE_MUSICA_TEMPOS.ParamByName('MUSICA_ID').Value := musicaID;
  DM.qrSLIDE_MUSICA_TEMPOS.Open;
  while not DM.qrSLIDE_MUSICA_TEMPOS.eof do
  begin
    lbTempos.Items.Add('0' + DM.qrSLIDE_MUSICA_TEMPOS.FieldByName('TEMPO').AsString);
    DM.qrSLIDE_MUSICA_TEMPOS.Next;
  end;
  DM.qrSLIDE_MUSICA_TEMPOS.Close;

  uslide := -1;
  slide(false);
end;

procedure TfMusica.slide(setPosicao: boolean);
var
  img: string;
  letra, letra_aux: string;
  pos, recno, total: integer;
  cor_letra, cor_letra_aux: TColor;
  format: string;
begin
  format := '';

  nslide := DM.cdsSLIDE_MUSICA.RecNo;
  recno := DM.cdsSLIDE_MUSICA.RecNo;
  total := DM.cdsSLIDE_MUSICA.RecordCount;
  if (fMusicaOperador <> nil) then
    fMusicaOperador.DBGrid1.Refresh;
  if (recno = uslide) then exit;
  uslide := recno;

  Edit1.Text := IntToStr(recno);
  if (lbTempos.Items.count >= uslide)
    then pos := StrToInt(StringReplace(lbTempos.Items[uslide - 1], ':', '', [rfIgnoreCase, rfReplaceAll]))
    else pos := 0;

  letraID := DM.cdsSLIDE_MUSICA.FieldByName('LETRA_ID').AsInteger;
  if ((DM.cdsSLIDE_MUSICA.FieldByName('TIPO').AsString = 'CAPA') and
     (fmIndex.ckMusicaTituloSlide.Checked))
     or
     (DM.cdsSLIDE_MUSICA.FieldByName('TIPO').AsString <> 'CAPA')
  then
  begin
    letra := Trim(DM.cdsSLIDE_MUSICA.FieldByName('LETRA').AsString);
    letra_aux := Trim(DM.cdsSLIDE_MUSICA.FieldByName('LETRA_AUX').AsString);
  end
  else
  begin
    letra := '';
    letra_aux := '';
  end;

  if (DM.cdsSLIDE_MUSICA.FieldByName('TAMANHO_LETRA').AsInteger > 0)
    then pcTexto := DM.cdsSLIDE_MUSICA.FieldByName('TAMANHO_LETRA').AsInteger
  else if (DM.cdsSLIDE_MUSICA.FieldByName('TIPO').AsString = 'CAPA')
    then pcTexto := 18
  else if (DM.cdsSLIDE_MUSICA.FieldByName('TIPO').AsString <> 'CAPA') and (fmIndex.pnlModDes.Visible)
    then pcTexto := 15
    else pcTexto := 14;

  if (DM.cdsSLIDE_MUSICA.FieldByName('TAMANHO_LETRA_AUX').AsInteger > 0)
    then pcTexto_aux := DM.cdsSLIDE_MUSICA.FieldByName('TAMANHO_LETRA_AUX').AsInteger
    else pcTexto_aux := 10;

  if (DM.cdsSLIDE_MUSICA.FieldByName('COR_LETRA').AsString <> '')
    then cor_letra := StringToColor(DM.cdsSLIDE_MUSICA.FieldByName('COR_LETRA').AsString)
  else if (DM.cdsSLIDE_MUSICA.FieldByName('TIPO').AsString = 'CAPA')
    then cor_letra := $000B4EF
    else cor_letra := clWhite;

  if (DM.cdsSLIDE_MUSICA.FieldByName('COR_LETRA_AUX').AsString <> '')
    then cor_letra_aux := StringToColor(DM.cdsSLIDE_MUSICA.FieldByName('COR_LETRA_AUX').AsString)
    else cor_letra_aux := $000B4EF;

  if (DM.cdsSLIDE_MUSICA.FieldByName('TIPO').AsString = 'CAPA')
    then Self.Caption := letra;

  if (DM.qrLETRA_MUSICA.Active) then
    DM.qrLETRA_MUSICA.Locate('ID', letraID, []);

  format := DM.cdsSLIDE_MUSICA.FieldByName('TIPO').AsString
            + '|' + IntToStr(pcTexto)
            + '|' + letra
            + '|' + ColorToString(cor_letra)
            + '|' + DM.cdsSLIDE_MUSICA.FieldByName('IMAGEM').AsString;

  if (format = ult_format) then
  begin
    cor_letra := $000B4EF;
    format := DM.cdsSLIDE_MUSICA.FieldByName('TIPO').AsString
              + '|' + IntToStr(pcTexto)
              + '|' + letra
              + '|' + ColorToString(cor_letra)
              + '|' + DM.cdsSLIDE_MUSICA.FieldByName('IMAGEM').AsString;
  end;
  ult_format := format;

  lblLetra.Visible := False;
  lblLetra_aux.Visible := False;
  imgFundoTexto.Visible := False;
  lblLetra.Caption := AnsiUpperCase(letra);
  lblLetra.Font.Color := cor_letra;
  lblLetra_aux.Caption := AnsiUpperCase(letra_aux);
  lblLetra_aux.Font.Color := cor_letra_aux;
  pnlLetra.Color := StringToColor(DM.cdsSLIDE_MUSICA.FieldByName('COR_FUNDO').AsString);

  if (fTransmitir.btServidor.ImageIndex <> 8) then
  begin
    { texto original do slide (o rotulo pode estar com quebras de tela) }
    fmIndex.gravaParamServer('MUSICA', 'letra', AnsiUpperCase(letra));
    fmIndex.gravaParamServer('MUSICA', 'class', AnsiLowerCase(DM.cdsSLIDE_MUSICA.FieldByName('TIPO').AsString));
    if (lbLetras.Items.Count > nslide + 1) then
      fmIndex.gravaParamServer('MUSICA', 'letra_prox', lbLetras.Items[nslide])
    else
      fmIndex.gravaParamServer('MUSICA', 'letra_prox', '');
  end;

  if (fmIndex.lerParam('Musicas', 'ModoOperador', '1') = '1') then
  begin
    if (DM.cdsSLIDE_MUSICA.FieldByName('TIPO').AsString = 'CAPA')
      then fMusicaOperador.Caption := 'Tela de Operador - ' + Self.Caption;
    fMusicaOperador.lblLetra.Visible := False;
    fMusicaOperador.lblLetra_aux.Visible := False;
    fMusicaOperador.imgFundoTexto.Visible := False;
    fMusicaOperador.lblLetra.Caption := AnsiUpperCase(letra);
    fMusicaOperador.lblLetra.Font.Color := cor_letra;
    fMusicaOperador.lblLetra_aux.Caption := AnsiUpperCase(letra_aux);
    fMusicaOperador.lblLetra_aux.Font.Color := cor_letra_aux;
    fMusicaOperador.pnlLetra.Color := pnlLetra.Color;
    fMusicaOperador.lblSlides.Caption := 'SLIDE    ' + IntToStr(recno) + ' / ' + IntToStr(total);
  end;

  if (fmIndex.lerParam('Musicas', 'ModoRetorno', '1') = '1') then
  begin
    if (DM.cdsSLIDE_MUSICA.FieldByName('TIPO').AsString = 'CAPA') then
    begin
      fMusicaRetorno.Caption := 'Tela de Retorno - ' + Self.Caption;
      fMusicaRetorno.lblLetra.Font.Color := $000B4EF;
    end
    else
    begin
      fMusicaRetorno.lblLetra.Font.Color := clWhite;
    end;
    fMusicaRetorno.lblLetra.Caption := AnsiUpperCase(letra);
    fMusicaRetorno.lblLetra_aux.Caption := AnsiUpperCase(letra_aux);
    fMusicaRetorno.lblLetra_aux.Font.Color := $000B4EF;
    if (Trim(fMusicaRetorno.lblLetra.Caption) = '') then
    begin
      if (DM.cdsSLIDE_MUSICA.RecNo = DM.cdsSLIDE_MUSICA.RecordCount)
        then fMusicaRetorno.lblLetra.Caption := '< FIM >'
        else fMusicaRetorno.lblLetra.Caption := '< PAUSA >';
    end;
    if (lbLetras.Items.Count > nslide + 1) then
    begin
      fMusicaRetorno.lblLetra_prox.Caption := lbLetras.Items[nslide];
      if Trim(fMusicaRetorno.lblLetra_prox.Caption) = '' then
        fMusicaRetorno.lblLetra_prox.Caption := '< PAUSA >';
    end
    else
      fMusicaRetorno.lblLetra_prox.Caption := '< FIM >';
    fMusicaRetorno.lblSlides.Caption := IntToStr(DM.cdsSLIDE_MUSICA.RecNo) + ' / ' + IntToStr(DM.cdsSLIDE_MUSICA.RecordCount);
  end;

  if (Trim(lblLetra.Caption) <> '') or (fmIndex.lerParam('Musicas', 'ModoRetorno', '1') = '1') then
  begin
    { O LCL adia o AutoSize de controles invisiveis; se ajustaTexto rodar
      com o label oculto a largura/altura ficam 1300x1 e a centralizacao
      quebra. Deixa visivel apenas durante o calculo; a visibilidade final
      e reaplicada logo abaixo. }
    lblLetra.Visible := Trim(lblLetra.Caption) <> '';
    lblLetra_aux.Visible := Trim(lblLetra_aux.Caption) <> '';
    fMusicaOperador.lblLetra.Visible := Trim(fMusicaOperador.lblLetra.Caption) <> '';
    fMusicaOperador.lblLetra_aux.Visible := Trim(fMusicaOperador.lblLetra_aux.Caption) <> '';
    fMusicaRetorno.lblLetra.Visible := Trim(fMusicaRetorno.lblLetra.Caption) <> '';
    fMusicaRetorno.lblLetra_aux.Visible := Trim(fMusicaRetorno.lblLetra_aux.Caption) <> '';

    ajustaTexto;
    if Trim(lblLetra.Caption) <> '' then
    begin
      lblLetra.Visible := True;
      imgFundoTexto.Visible := DM.cdsSLIDE_MUSICA.FieldByName('FUNDO_LETRA').AsBoolean;
    end;
    if Trim(lblLetra_aux.Caption) <> '' then
      lblLetra_aux.Visible := True;

    if (fmIndex.lerParam('Musicas', 'ModoOperador', '1') = '1') then
    begin
      fMusicaOperador.lblLetra.Visible := lblLetra.Visible;
      fMusicaOperador.imgFundoTexto.Visible := imgFundoTexto.Visible;
      fMusicaOperador.lblLetra_aux.Visible := lblLetra_aux.Visible;
    end;
  end;

  if (setPosicao) and (audio) then
  begin
    BASS_ChannelSetPosition(bass_channel, QWORD(pos), BASS_POS_BYTE);
  end;

  img := DM.cdsSLIDE_MUSICA.FieldByName('IMAGEM').AsString;
  if (img <> '') then
  begin
    imgPosicao := DM.cdsSLIDE_MUSICA.FieldByName('IMAGEM_POSICAO').AsInteger;
    if (imgPosicao <= 0) then imgPosicao := 5;

    if (img <> uImagem) then
    begin
      uImagem := img;
      uPosicao := imgPosicao;
      img := caminhoArquivo(img);
      carregaImagem(img);
    end
    else if uPosicao <> imgPosicao then
    begin
      uPosicao := imgPosicao;
      fmIndex.ajustaImagem(imgFundo, pnlLetra, imgPosicao);
      if (fmIndex.lerParam('Musicas', 'ModoOperador', '1') = '1') then
      begin
        fmIndex.ajustaImagem(fMusicaOperador.imgFundo, fMusicaOperador.pnlLetra, imgPosicao);
      end;
    end;
  end;

  pnlLetra.Refresh;
  pnlLetra.Repaint;

  if (fmIndex.lerParam('Musicas', 'ModoOperador', '1') = '1') then
  begin
    if (recno >= 1) and (recno <= lbTempos.Items.Count) then
      fMusicaOperador.gSlide.Min := StrToInt(StringReplace(lbTempos.Items[recno - 1], ':', '', [rfIgnoreCase, rfReplaceAll]));
  end;

  if (audio) and (recno < total) then
  begin
    next_time := StrToInt(StringReplace(lbTempos.Items[recno], ':', '', [rfIgnoreCase, rfReplaceAll]));
    Edit2.Text := 'TEMPO ATUAL: ' + IntToStr(pos) + #13#10 + 'PROX. TEMPO: ' + IntToStr(next_time);

    if (fmIndex.lerParam('Musicas', 'ModoOperador', '1') = '1') then
      fMusicaOperador.gSlide.Max := next_time;
  end
  else
  begin
    next_time := -1;
    Edit2.Text := '-1';
    if (fmIndex.lerParam('Musicas', 'ModoOperador', '1') = '1') then
      fMusicaOperador.gSlide.Max := fMusicaOperador.gSlide.Min + 1;
  end;

  if (fmIndex.lerParam('Musicas', 'ModoOperador', '1') = '1') then
  begin
    fMusicaOperador.gSlide.Position := fMusicaOperador.gSlide.Min;
    fMusicaOperador.gSlideTotal.Position := fMusicaOperador.gSlide.Min;
    if (Trim(fMusicaOperador.lblTempo.Caption) <> '') then
      fMusicaOperador.lblTempo.Caption := fmIndex.SegundosToTime(Trunc(BASS_ChannelBytes2Seconds(bass_channel, BASS_ChannelGetPosition(bass_channel, BASS_POS_BYTE))))
                                       + ' / '
                                       + fmIndex.SegundosToTime(Trunc(BASS_ChannelBytes2Seconds(bass_channel, BASS_ChannelGetLength(bass_channel, BASS_POS_BYTE))));
  end;

  if (audio) then tmrTempo.Enabled := True;
  cursor();
end;

procedure TfMusica.slideInfo(p: string);
begin
  if (fmIndex.lerParam('Musicas', 'ModoOperador', '1') = '1') then
  begin
    fMusicaOperador.pnlInfo.Visible := False;

    if (p = 'PB') then
    begin
      fMusicaOperador.pnlInfo.Caption := 'PLAYBACK';
      fMusicaOperador.pnlInfo.Color := $006F3700;
    end
    else if (p = 'SEM_AUDIO') then
    begin
      fMusicaOperador.pnlInfo.Caption := 'SEM ÁUDIO';
      fMusicaOperador.pnlInfo.Color := clRed;
    end
    else if (p = 'COM_AUDIO') then
    begin
      fMusicaOperador.pnlInfo.Caption := 'COM ÁUDIO';
      fMusicaOperador.pnlInfo.Color := clNavy;
    end
    else if (p = 'CANTADO') then
    begin
      fMusicaOperador.pnlInfo.Caption := 'CANTADO';
      fMusicaOperador.pnlInfo.Color := clGreen;
    end
    else
    begin
      fMusicaOperador.pnlInfo.Caption := p;
      fMusicaOperador.pnlInfo.Color := clSilver;
    end;

    fMusicaOperador.pnlInfo.Visible := (p <> '');
  end;
end;

procedure TfMusica.tmrTempoTimer(Sender: TObject);
var
  B: Boolean;
  pos, len: QWORD;
  mon: TMonitorInfo;
begin
  if (inicio <> true) then Exit;
  if (audio <> true) then
  begin
    tmrTempo.Enabled := false;
    exit;
  end;

  B := BASS_ChannelIsActive(bass_channel) = BASS_ACTIVE_PLAYING;
  if B then
  begin
    pos := BASS_ChannelGetPosition(bass_channel, BASS_POS_BYTE);
    len := BASS_ChannelGetLength(bass_channel, BASS_POS_BYTE);

    if (fmIndex.lerParam('Musicas', 'ModoOperador', '1') = '1') then
    begin
      if next_time < 0
        then fMusicaOperador.gSlide.Max := Integer(len)
        else fMusicaOperador.gSlide.Max := next_time;
      fMusicaOperador.gSlide.Position := Integer(pos);
      fMusicaOperador.gSlideTotal.Max := Integer(len);
      fMusicaOperador.gSlideTotal.Position := Integer(pos);
      fMusicaOperador.lblTempo.Caption := fmIndex.SegundosToTime(Trunc(BASS_ChannelBytes2Seconds(bass_channel, pos)))
                                       + ' / '
                                       + fmIndex.SegundosToTime(Trunc(BASS_ChannelBytes2Seconds(bass_channel, len)));
    end;
    if (fmIndex.lerParam('Musicas', 'ModoRetorno', '1') = '1') then
    begin
      if next_time < 0
        then fMusicaRetorno.gSlide.Max := Integer(len)
        else fMusicaRetorno.gSlide.Max := next_time;
      fMusicaRetorno.gSlide.Position := Integer(pos);
      fMusicaRetorno.gSlideTotal.Max := Integer(len);
      fMusicaRetorno.gSlideTotal.Position := Integer(pos);
      fMusicaRetorno.lblTempo.Caption := fmIndex.SegundosToTime(Trunc(BASS_ChannelBytes2Seconds(bass_channel, pos)))
                                       + ' / '
                                       + fmIndex.SegundosToTime(Trunc(BASS_ChannelBytes2Seconds(bass_channel, len)));
    end;
    Edit3.Text := IntToStr(pos) + ' / ' + IntToStr(len);

    if (next_time > 0) and (pos >= QWORD(next_time)) then
    begin
      fMusicaOperador.gSlide.Min := next_time;
      tmrTempo.Enabled := False;
      acaoSlide('prox', False);
    end;
  end
  else
  begin
    tmrTempo.Enabled := False;
    if not (pause) then
    begin
      // Fim do audio: encadeia a proxima musica da fila. Album vem do banco;
      // coletanea personalizada vem da lista de arquivos montada pelo fmIndex
      if (albumID > 0) and (DM.qrSLIDE_MUSICA_ALBUM.RecNo < DM.qrSLIDE_MUSICA_ALBUM.RecordCount) then
        acaoAlbum('prox')
      else if (filaArquivos <> nil) and (filaIndice < filaArquivos.Count - 1) then
        acaoArquivo('prox')
      else
        Close;
    end;
  end;

  if fmIndex.ckMusicaJanela.Checked then
  begin
    if monitor <= Screen.MonitorCount - 1 then
      mon := fmIndex.monitorInfo(monitor)
    else
      mon := fmIndex.monitorInfo(0);

    if (Self.Left <> mon.Left) then Self.Left := mon.Left;
    if (Self.Top <> mon.Top) then Self.Top := mon.Top;
    if (Self.Width <> mon.Width) then Self.Width := mon.Width;
    if (Self.Height <> mon.Height) then Self.Height := mon.Height;
  end;

  cursor();
end;

procedure TfMusica.AplicaIconeJanela(AForm: TCustomForm);
begin
  fmMenu.AplicaIconeJanela(AForm);
end;

end.
