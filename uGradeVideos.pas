unit uGradeVideos;

{ Grade de vídeos da Coletânea On-line > Vídeos On-line.

  No Delphi a lista era um TbsSkinButtonGroup (BusinessSkinForm): botões de
  250x92 em grade, cada um com a miniatura de 120x90 (ImageList
  DM.ico_on_videos) e o título ao lado, um clique abria o vídeo. O port
  trocou por um TListBox só com os títulos: as miniaturas eram decodificadas
  para uma ImageList que ninguém desenhava.

  TGradeVideos desenha os mesmos cartões numa TDrawGrid:
  - o número de colunas acompanha a largura (OnResize) e a largura das
    colunas é dividida por igual, sem barra horizontal;
  - não há um controle por cartão: limpar e preencher de novo não deixa
    controles órfãos nem eventos pendentes apontando para objetos liberados;
  - as miniaturas vêm do banco (campo IMAGEM_64, base64 de JPEG/PNG). Os
    títulos aparecem na hora, com uma miniatura provisória, e as imagens são
    decodificadas aos poucos por um TTimer (poucas por vez, primeiro as que
    estão visíveis), então a tela não congela mesmo em playlists grandes.
    A decodificação fica na thread principal de propósito: o LCL não permite
    mexer em TBitmap fora dela com segurança, e cada miniatura leva poucos
    milissegundos;
  - formato não suportado (ex.: WebP) ou base64 inválido mantém a miniatura
    provisória, sem exceção;
  - clique, Enter ou espaço abrem o vídeo (OnAbreVideo); a roda do mouse rola
    a grade;
  - o mouse parado sobre um cartão por PRECARGA_MS dispara OnPreCarrega
    (o player resolve o link do vídeo antes do clique). }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Graphics, Controls, Grids, ExtCtrls, LCLType;

type
  TAbreVideoEvent = procedure(Sender: TObject; const VideoID, Titulo: string) of object;
  TPreCarregaEvent = procedure(Sender: TObject; const VideoID: string) of object;

  TItemVideo = record
    VideoID: string;
    Titulo: string;
    Imagem64: string;
    Miniatura: TBitmap;   { nil enquanto não decodificada ou se falhou }
    Processado: Boolean;  { já tentou decodificar }
  end;

  TGradeVideos = class(TCustomDrawGrid)
  private
    FItens: array of TItemVideo;
    FQtd: Integer;
    FTimer: TTimer;
    FProximo: Integer;    { próximo índice da carga sequencial }
    FHover: Integer;
    FCliqueIdx: Integer;
    FOnAbreVideo: TAbreVideoEvent;
    FOnPreCarrega: TPreCarregaEvent;
    FTimerPre: TTimer;
    procedure TimerPreTick(Sender: TObject);
    function Colunas: Integer;
    function IndiceDe(aCol, aRow: Integer): Integer;
    procedure Reorganiza;
    procedure TimerTick(Sender: TObject);
    function DecodificaItem(idx: Integer): Boolean;
    procedure InvalidaItem(idx: Integer);
    procedure AbreItem(idx: Integer);
    procedure DesenhaProvisoria(R: TRect);
  protected
    procedure DrawCell(aCol, aRow: Integer; aRect: TRect; aState: TGridDrawState); override;
    procedure DoOnResize; override;
    function SelectCell(aCol, aRow: Integer): Boolean; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Limpa;
    procedure Adiciona(const VideoID, Titulo, Imagem64: string);
    { chamar depois de adicionar os itens: monta a grade e inicia a carga
      das miniaturas }
    procedure Conclui;
    property Quantidade: Integer read FQtd;
    property OnAbreVideo: TAbreVideoEvent read FOnAbreVideo write FOnAbreVideo;
    property OnPreCarrega: TPreCarregaEvent read FOnPreCarrega write FOnPreCarrega;
  end;

{ Quebra o texto em linhas que cabem na largura, na ordem das palavras;
  passando de maxLinhas, a última termina com reticências. Também usada
  pelas listas de canais/playlists (fmMenu.bgOnlListaDrawItem). O chamador
  libera a lista. }
function QuebraLinhas(C: TCanvas; const txt: string; larg, maxLinhas: Integer): TStringList;

{ Comparação "natural": ignora espaços e pontuação e compara números pelo
  valor, para que "Hinário 1-100" venha antes de "Hinário - 101 - 200". }
function ComparaNatural(const a, b: string): Integer;

implementation

uses
  base64, Math, LazUTF8, LCLIntf, StdCtrls;

const
  PRECARGA_MS = 700;   { mouse parado sobre o cartão antes de pré-carregar }
  CARTAO_LARG = 250;   { largura mínima do cartão (ButtonWidth do Delphi) }
  CARTAO_ALT  = 92;    { ButtonHeight do Delphi }
  ESPACO      = 6;     { espaço entre cartões }
  MINI_LARG   = 120;
  MINI_ALT    = 90;
  POR_TICK    = 6;     { miniaturas decodificadas por vez }

{ ---------------------------------------------------------------------- }

constructor TGradeVideos.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FixedCols := 0;
  FixedRows := 0;
  ColCount := 1;
  RowCount := 0;
  DefaultRowHeight := CARTAO_ALT + ESPACO;
  GridLineWidth := 0;
  BorderStyle := bsNone;
  ScrollBars := ssAutoVertical;
  Options := [goSmoothScroll, goThumbTracking, goDontScrollPartCell];
  MouseWheelOption := mwGrid;
  AllowOutboundEvents := False;
  FocusRectVisible := False;
  DefaultDrawing := False;
  Color := RGB($F0, $F0, $F0);
  FHover := -1;
  FCliqueIdx := -1;
  FTimer := TTimer.Create(Self);
  FTimer.Enabled := False;
  FTimer.Interval := 15;
  FTimer.OnTimer := @TimerTick;
  FTimerPre := TTimer.Create(Self);
  FTimerPre.Enabled := False;
  FTimerPre.Interval := PRECARGA_MS;
  FTimerPre.OnTimer := @TimerPreTick;
end;

procedure TGradeVideos.TimerPreTick(Sender: TObject);
begin
  FTimerPre.Enabled := False;
  if (FHover >= 0) and (FHover < FQtd) and Assigned(FOnPreCarrega) then
    FOnPreCarrega(Self, FItens[FHover].VideoID);
end;

destructor TGradeVideos.Destroy;
begin
  FTimer.Enabled := False;
  FTimerPre.Enabled := False;
  Limpa;
  inherited Destroy;
end;

procedure TGradeVideos.Limpa;
var
  i: Integer;
begin
  FTimer.Enabled := False;
  for i := 0 to FQtd - 1 do
    FreeAndNil(FItens[i].Miniatura);
  SetLength(FItens, 0);
  FQtd := 0;
  FProximo := 0;
  FHover := -1;
  FCliqueIdx := -1;
  RowCount := 0;
  Invalidate;
end;

procedure TGradeVideos.Adiciona(const VideoID, Titulo, Imagem64: string);
begin
  if FQtd >= Length(FItens) then
    SetLength(FItens, Max(16, Length(FItens) * 2));
  FItens[FQtd].VideoID := VideoID;
  FItens[FQtd].Titulo := Titulo;
  FItens[FQtd].Imagem64 := Imagem64;
  FItens[FQtd].Miniatura := nil;
  FItens[FQtd].Processado := False;
  Inc(FQtd);
end;

procedure TGradeVideos.Conclui;
begin
  Reorganiza;
  TopRow := 0;
  if FQtd > 0 then
  begin
    Col := 0;
    Row := 0;
  end;
  FProximo := 0;
  FTimer.Enabled := FQtd > 0;
end;

{ ---------------------------------------------------------------------- }

function TGradeVideos.Colunas: Integer;
begin
  Result := Max(1, ClientWidth div CARTAO_LARG);
end;

function TGradeVideos.IndiceDe(aCol, aRow: Integer): Integer;
begin
  Result := aRow * ColCount + aCol;
  if (aCol < 0) or (aRow < 0) or (Result >= FQtd) then
    Result := -1;
end;

procedure TGradeVideos.Reorganiza;
var
  cols, larg, i, idxAtual: Integer;
begin
  if ClientWidth <= 0 then Exit;
  idxAtual := IndiceDe(Col, Row);
  cols := Colunas;
  BeginUpdate;
  try
    if ColCount <> cols then
      ColCount := cols;
    RowCount := (FQtd + cols - 1) div cols;
    larg := ClientWidth div cols;
    for i := 0 to cols - 1 do
      if i = cols - 1 then
        ColWidths[i] := ClientWidth - larg * (cols - 1)
      else
        ColWidths[i] := larg;
  finally
    EndUpdate;
  end;
  { mantém o mesmo vídeo selecionado depois de mudar o número de colunas }
  if (idxAtual >= 0) and (RowCount > 0) then
  begin
    Col := idxAtual mod cols;
    Row := idxAtual div cols;
  end;
end;

procedure TGradeVideos.DoOnResize;
begin
  inherited DoOnResize;
  Reorganiza;
end;

{ ---------------------------------------------------------------------- }

function TGradeVideos.DecodificaItem(idx: Integer): Boolean;
var
  s: string;
  p: Integer;
  bytes: TStringStream;
  pic: TPicture;
  bmp: TBitmap;
  w, h: Integer;
  esc: Double;
begin
  Result := False;
  FItens[idx].Processado := True;
  s := FItens[idx].Imagem64;
  FItens[idx].Imagem64 := '';  { libera a memória do texto }
  p := Pos('base64,', s);
  if p > 0 then
    Delete(s, 1, p + Length('base64,') - 1);
  s := Trim(s);
  if s = '' then Exit;

  bytes := nil;
  pic := nil;
  try
    try
      bytes := TStringStream.Create(DecodeStringBase64(s));
      if bytes.Size = 0 then Exit;
      pic := TPicture.Create;
      pic.LoadFromStream(bytes);  { detecta JPEG/PNG/BMP/GIF pelo conteúdo }
      if (pic.Width <= 0) or (pic.Height <= 0) then Exit;

      { reduz uma vez para o tamanho da miniatura, mantendo a proporção }
      esc := Min(MINI_LARG / pic.Width, MINI_ALT / pic.Height);
      w := Max(1, Round(pic.Width * esc));
      h := Max(1, Round(pic.Height * esc));
      bmp := TBitmap.Create;
      try
        bmp.SetSize(w, h);
        bmp.Canvas.StretchDraw(Rect(0, 0, w, h), pic.Graphic);
      except
        bmp.Free;
        raise;
      end;
      FItens[idx].Miniatura := bmp;
      Result := True;
    except
      { formato não suportado ou dados corrompidos: fica a provisória }
      Result := False;
    end;
  finally
    pic.Free;
    bytes.Free;
  end;
end;

procedure TGradeVideos.InvalidaItem(idx: Integer);
var
  cols: Integer;
begin
  cols := ColCount;
  if cols <= 0 then Exit;
  InvalidateCell(idx mod cols, idx div cols);
end;

procedure TGradeVideos.TimerTick(Sender: TObject);
var
  feitos, i, primeiro, ultimo: Integer;
begin
  feitos := 0;

  { 1. primeiro as que estão na tela }
  primeiro := TopRow * ColCount;
  ultimo := Min(FQtd - 1, (TopRow + VisibleRowCount + 1) * ColCount - 1);
  for i := primeiro to ultimo do
  begin
    if feitos >= POR_TICK then Break;
    if not FItens[i].Processado then
    begin
      DecodificaItem(i);
      InvalidaItem(i);
      Inc(feitos);
    end;
  end;

  { 2. depois o restante, em ordem }
  while (feitos < POR_TICK) and (FProximo < FQtd) do
  begin
    if not FItens[FProximo].Processado then
    begin
      DecodificaItem(FProximo);
      InvalidaItem(FProximo);
      Inc(feitos);
    end;
    Inc(FProximo);
  end;

  if (FProximo >= FQtd) and (feitos = 0) then
    FTimer.Enabled := False;
end;

{ ---------------------------------------------------------------------- }

procedure TGradeVideos.DesenhaProvisoria(R: TRect);
var
  cx, cy, t: Integer;
begin
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := RGB($D8, $D8, $D8);
  Canvas.Pen.Style := psClear;
  Canvas.FillRect(R);
  { triângulo de "play" }
  cx := (R.Left + R.Right) div 2;
  cy := (R.Top + R.Bottom) div 2;
  t := Min(R.Width, R.Height) div 5;
  Canvas.Brush.Color := RGB($A8, $A8, $A8);
  Canvas.Polygon([Point(cx - t div 2, cy - t), Point(cx - t div 2, cy + t),
    Point(cx + t, cy)]);
  Canvas.Pen.Style := psSolid;
end;

function QuebraLinhas(C: TCanvas; const txt: string; larg, maxLinhas: Integer): TStringList;
var
  palavras: TStringList;
  i: Integer;
  atual, tenta: string;
begin
  Result := TStringList.Create;
  palavras := TStringList.Create;
  try
    palavras.Delimiter := ' ';
    palavras.StrictDelimiter := True;
    palavras.DelimitedText := Trim(txt);
    atual := '';
    for i := 0 to palavras.Count - 1 do
    begin
      if palavras[i] = '' then Continue;
      if atual = '' then tenta := palavras[i] else tenta := atual + ' ' + palavras[i];
      if (atual = '') or (C.TextWidth(tenta) <= larg) then
        atual := tenta
      else
      begin
        Result.Add(atual);
        atual := palavras[i];
      end;
    end;
    if atual <> '' then
      Result.Add(atual);

    { limita o número de linhas e põe reticências na última }
    if maxLinhas < 1 then maxLinhas := 1;
    if Result.Count > maxLinhas then
    begin
      while Result.Count > maxLinhas do
        Result.Delete(Result.Count - 1);
      Result[maxLinhas - 1] := Result[maxLinhas - 1] + '…';
    end;
    for i := 0 to Result.Count - 1 do
      if C.TextWidth(Result[i]) > larg then
      begin
        atual := Result[i];
        while (Length(atual) > 1) and (C.TextWidth(atual + '…') > larg) do
          atual := UTF8Copy(atual, 1, UTF8Length(atual) - 1);
        Result[i] := atual + '…';
      end;
  finally
    palavras.Free;
  end;
end;

procedure TGradeVideos.DrawCell(aCol, aRow: Integer; aRect: TRect; aState: TGridDrawState);
var
  idx, i, alt, y, maxLin: Integer;
  card, mini, txtR: TRect;
  linhas: TStringList;
  sel: Boolean;
  bmp: TBitmap;
begin
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := Color;
  Canvas.FillRect(aRect);

  idx := IndiceDe(aCol, aRow);
  if idx < 0 then Exit;

  card := aRect;
  InflateRect(card, -ESPACO div 2, -ESPACO div 2);
  sel := (aCol = Col) and (aRow = Row) and Focused;

  { fundo e borda do cartão }
  if sel then
    Canvas.Brush.Color := RGB($CC, $E4, $F7)
  else if idx = FHover then
    Canvas.Brush.Color := RGB($E5, $F1, $FB)
  else
    Canvas.Brush.Color := clWhite;
  if sel then
    Canvas.Pen.Color := RGB($2B, $57, $9A)
  else
    Canvas.Pen.Color := RGB($C8, $C8, $C8);
  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Width := 1;
  Canvas.Rectangle(card);

  { miniatura 120x90 (ou provisória), centrada na vertical }
  mini := Rect(card.Left + 1, card.Top + 1, card.Left + 1 + MINI_LARG, card.Bottom - 1);
  mini.Top := card.Top + Max(1, (card.Height - MINI_ALT) div 2);
  mini.Bottom := Min(card.Bottom - 1, mini.Top + MINI_ALT);
  bmp := FItens[idx].Miniatura;
  if bmp <> nil then
  begin
    Canvas.Brush.Color := clBlack;
    Canvas.FillRect(mini);
    Canvas.Draw(mini.Left + (mini.Width - bmp.Width) div 2,
      mini.Top + (mini.Height - bmp.Height) div 2, bmp);
  end
  else
    DesenhaProvisoria(mini);

  { título, até 4 linhas }
  txtR := Rect(mini.Right + 8, card.Top + 4, card.Right - 6, card.Bottom - 4);
  Canvas.Brush.Style := bsClear;
  Canvas.Font.Name := 'Tahoma';
  Canvas.Font.Size := 9;
  Canvas.Font.Style := [];
  Canvas.Font.Color := RGB($1F, $1F, $1F);
  alt := Canvas.TextHeight('Ág');
  maxLin := Max(1, txtR.Height div Max(1, alt));
  if maxLin > 4 then maxLin := 4;
  linhas := QuebraLinhas(Canvas, FItens[idx].Titulo, txtR.Width, maxLin);
  try
    y := txtR.Top + (txtR.Height - linhas.Count * alt) div 2;
    for i := 0 to linhas.Count - 1 do
    begin
      Canvas.TextOut(txtR.Left, y, linhas[i]);
      Inc(y, alt);
    end;
  finally
    linhas.Free;
  end;
  Canvas.Brush.Style := bsSolid;
end;

function ComparaNatural(const a, b: string): Integer;
var
  i, j: Integer;
  na, nb: QWord;
  ca, cb: Char;

  function Relevante(c: Char): Boolean;
  begin
    { letras, dígitos e bytes de caracteres acentuados (UTF-8) }
    Result := (c in ['0'..'9', 'A'..'Z', 'a'..'z']) or (Ord(c) >= $80);
  end;

begin
  i := 1; j := 1;
  while True do
  begin
    while (i <= Length(a)) and not Relevante(a[i]) do Inc(i);
    while (j <= Length(b)) and not Relevante(b[j]) do Inc(j);
    if (i > Length(a)) or (j > Length(b)) then Break;
    if (a[i] in ['0'..'9']) and (b[j] in ['0'..'9']) then
    begin
      na := 0; nb := 0;
      while (i <= Length(a)) and (a[i] in ['0'..'9']) do
      begin na := na * 10 + Ord(a[i]) - 48; Inc(i); end;
      while (j <= Length(b)) and (b[j] in ['0'..'9']) do
      begin nb := nb * 10 + Ord(b[j]) - 48; Inc(j); end;
      if na <> nb then
        Exit(IfThen(na < nb, -1, 1));
    end
    else
    begin
      ca := LowerCase(a[i]); cb := LowerCase(b[j]);
      if ca <> cb then
        Exit(IfThen(ca < cb, -1, 1));
      Inc(i); Inc(j);
    end;
  end;
  { o que acabou primeiro vem antes }
  Result := IfThen(i > Length(a), 0, 1) - IfThen(j > Length(b), 0, 1);
end;

{ ---------------------------------------------------------------------- }

function TGradeVideos.SelectCell(aCol, aRow: Integer): Boolean;
begin
  { não deixa selecionar as células vazias da última linha }
  Result := IndiceDe(aCol, aRow) >= 0;
  if Result then
    Result := inherited SelectCell(aCol, aRow);
end;

procedure TGradeVideos.AbreItem(idx: Integer);
begin
  if (idx < 0) or (idx >= FQtd) then Exit;
  if Assigned(FOnAbreVideo) then
    FOnAbreVideo(Self, FItens[idx].VideoID, FItens[idx].Titulo);
end;

procedure TGradeVideos.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  c: TPoint;
begin
  inherited MouseDown(Button, Shift, X, Y);
  FCliqueIdx := -1;
  if Button <> mbLeft then Exit;
  c := MouseToCell(Point(X, Y));
  FCliqueIdx := IndiceDe(c.X, c.Y);
end;

procedure TGradeVideos.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  c: TPoint;
  idx: Integer;
begin
  inherited MouseUp(Button, Shift, X, Y);
  if Button <> mbLeft then Exit;
  c := MouseToCell(Point(X, Y));
  idx := IndiceDe(c.X, c.Y);
  { só abre se soltou no mesmo cartão em que clicou (não ao arrastar/rolar) }
  if (idx >= 0) and (idx = FCliqueIdx) then
  begin
    FCliqueIdx := -1;
    AbreItem(idx);
  end;
  FCliqueIdx := -1;
end;

procedure TGradeVideos.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  c: TPoint;
  idx, antes: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  c := MouseToCell(Point(X, Y));
  idx := IndiceDe(c.X, c.Y);
  if idx <> FHover then
  begin
    antes := FHover;
    FHover := idx;
    if antes >= 0 then InvalidaItem(antes);
    if idx >= 0 then InvalidaItem(idx);
    if idx >= 0 then Cursor := crHandPoint else Cursor := crDefault;
    //Recomeca a contagem: so pre-carrega se o mouse parar no cartao
    FTimerPre.Enabled := False;
    FTimerPre.Enabled := idx >= 0;
  end;
end;

procedure TGradeVideos.MouseLeave;
var
  antes: Integer;
begin
  inherited MouseLeave;
  antes := FHover;
  FHover := -1;
  FTimerPre.Enabled := False;
  Cursor := crDefault;
  if antes >= 0 then InvalidaItem(antes);
end;

procedure TGradeVideos.KeyDown(var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_RETURN) or (Key = VK_SPACE) then
  begin
    Key := 0;
    AbreItem(IndiceDe(Col, Row));
    Exit;
  end;
  inherited KeyDown(Key, Shift);
end;

end.
