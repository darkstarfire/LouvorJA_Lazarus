unit uTextoRico;

{ Texto formatado (RTF) num TMemo -- o editor de Anotacoes da Liturgia.

  No Delphi o editor era um TbsSkinRichEdit: negrito, italico, sublinhado,
  riscado, fonte, tamanho, cor, realce e alinhamento, gravados em
  AnotacoesLiturgia_N.rtf. No port ele virou TMemo e toda a formatacao ficou
  em TODO; pior, o .rtf vindo do Windows aparecia como codigo RTF cru
  e era regravado como texto puro.

  No Qt6 o TMemo e um QTextEdit, que ja e um editor de texto formatado
  completo (com desfazer/refazer da formatacao). Esta unit:
  - aplica e le a formatacao pelo QTextEdit (mesma semantica do
    SelAttributes do RichEdit: vale para a selecao, ou para o que for
    digitado a seguir quando nao ha selecao);
  - le RTF (o que o RichEdit do Windows grava) e converte para o HTML que o
    QTextEdit entende;
  - grava RTF a partir do documento do QTextEdit, legivel pelo RichEdit do
    Delphi (o arquivo continua indo e voltando entre Windows e Linux).

  Fora do Qt6 (LCL do Windows) o TMemo e texto puro: o RTF e lido como texto
  e gravado como RTF simples, sem corromper acentos. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, StdCtrls;

type
  TAlinhamentoTexto = (atEsquerda, atCentro, atDireita, atJustificado);

  TEstadoTexto = record
    Negrito, Italico, Sublinhado, Riscado: Boolean;
    Fonte: string;
    Tamanho: Integer;
    Cor: TColor;
    Alinhamento: TAlinhamentoTexto;
  end;

//Formatacao rica disponivel neste memo (Qt6 com o widget ja criado)
function TextoRicoDisponivel(m: TCustomMemo): Boolean;

procedure TRAlternaEstilo(m: TCustomMemo; estilo: TFontStyle);
//Negrito ligado ou desligado na selecao, sem alternar (SelAttributes.Style
//:= [fsBold] do Delphi)
procedure TRDefineNegrito(m: TCustomMemo; ligado: Boolean);
procedure TRAplicaFonte(m: TCustomMemo; const nome: string);
procedure TRAplicaTamanho(m: TCustomMemo; tamanho: Integer);
procedure TRAplicaCor(m: TCustomMemo; cor: TColor);
procedure TRAplicaRealce(m: TCustomMemo; cor: TColor);
procedure TRAlinha(m: TCustomMemo; a: TAlinhamentoTexto);
procedure TRLimpaFormatacao(m: TCustomMemo);
procedure TRApagaTudo(m: TCustomMemo);
//Refazer (Ctrl+Y do RichEdit do Windows; o QTextEdit so tem Ctrl+Shift+Z)
procedure TRRefaz(m: TCustomMemo);
function TRLeEstado(m: TCustomMemo; out e: TEstadoTexto): Boolean;

procedure TRCarrega(m: TCustomMemo; const arquivo: string);
function TRModificado(m: TCustomMemo): Boolean;
//Grava (atomico: temporario + troca) e zera o "modificado"
procedure TRSalva(m: TCustomMemo; const arquivo: string);
//Copia o texto com a formatacao (tela de projecao do Texto Interativo)
procedure TRCopia(origem, destino: TCustomMemo);

//Conversoes puras (sem widget)
function EhRtf(const dados: RawByteString): Boolean;
function RtfParaHtml(const rtf: RawByteString; out textoPuro: string): string;
function TextoPuroParaRtf(const texto, fonte: string; tamanho: Integer): RawByteString;
function BytesParaTexto(const dados: RawByteString): string;

implementation

uses
  Math, LazUTF8
  {$IFDEF LCLQt6}, LCLType, qt6, qtwidgets, qtobjects{$ENDIF};

{ ---------------------------------------------------------------------------
  Utilitarios de texto
  --------------------------------------------------------------------------- }

const
  //0x80..0x9F da code page 1252 (o resto do 0x80..0xFF e igual ao Latin-1)
  CP1252_80: array[$80..$9F] of Word = (
    $20AC, $0081, $201A, $0192, $201E, $2026, $2020, $2021,
    $02C6, $2030, $0160, $2039, $0152, $008D, $017D, $008F,
    $0090, $2018, $2019, $201C, $201D, $2022, $2013, $2014,
    $02DC, $2122, $0161, $203A, $0153, $009D, $017E, $0178);

function Cp1252ParaUnicode(b: Byte): WideChar;
begin
  if (b >= $80) and (b <= $9F) then
    Result := WideChar(CP1252_80[b])
  else
    Result := WideChar(b);
end;

//Arquivo de texto puro: UTF-8 (o que o port gravava) ou ANSI do Windows
function BytesParaTexto(const dados: RawByteString): string;
var
  s: RawByteString;
  w: UnicodeString;
  i: Integer;
begin
  w := '';
  s := dados;
  if (Length(s) >= 3) and (s[1] = #$EF) and (s[2] = #$BB) and (s[3] = #$BF) then
    Delete(s, 1, 3);

  if (FindInvalidUTF8Codepoint(PChar(s), Length(s)) < 0) then
  begin
    Result := s;
    SetCodePage(RawByteString(Result), CP_UTF8, False);
    Exit;
  end;

  SetLength(w, Length(s));
  for i := 1 to Length(s) do
    w[i] := Cp1252ParaUnicode(Ord(s[i]));
  Result := UTF8Encode(w);
end;

function EhRtf(const dados: RawByteString): Boolean;
var
  i: Integer;
begin
  i := 1;
  //BOM ou espacos antes do {\rtf nao sao comuns, mas nao custam
  if (Length(dados) >= 3) and (dados[1] = #$EF) and (dados[2] = #$BB) then
    i := 4;
  while (i <= Length(dados)) and (dados[i] in [' ', #9, #13, #10]) do
    Inc(i);
  Result := Copy(dados, i, 5) = '{\rtf';
end;

function CorHtml(c: TColor): string;
var
  rgb: LongInt;
begin
  rgb := ColorToRGB(c);
  Result := Format('#%.2x%.2x%.2x', [Red(rgb), Green(rgb), Blue(rgb)]);
end;

function EscapaHtml(const w: UnicodeString): UnicodeString;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Length(w) do
    case w[i] of
      '&': Result := Result + '&amp;';
      '<': Result := Result + '&lt;';
      '>': Result := Result + '&gt;';
      '"': Result := Result + '&quot;';
      #$2028: Result := Result + '<br />';
    else
      Result := Result + w[i];
    end;
end;

{ ---------------------------------------------------------------------------
  Leitura de RTF
  --------------------------------------------------------------------------- }

type
  TPropsChar = record
    Fonte: Integer;
    Tamanho2: Integer;        //meios-pontos (\fs)
    Negrito, Italico, Sublinhado, Riscado: Boolean;
    Cor, Realce: Integer;     //indices da tabela de cores (0 = automatico)
  end;

  TEstadoGrupo = record
    Chr: TPropsChar;
    Alinh: TAlinhamentoTexto;
    Destino: (dTexto, dIgnora, dFontes, dCores);
    Uc: Integer;
  end;

  TTrecho = record
    Props: TPropsChar;
    Texto: UnicodeString;
  end;

  TParagrafo = record
    Alinh: TAlinhamentoTexto;
    Trechos: array of TTrecho;
  end;

  TLeitorRtf = class
  private
    FDados: RawByteString;
    FPos: Integer;
    FPilha: array of TEstadoGrupo;
    FEst: TEstadoGrupo;
    FFontes: TStringList;          //indice \fN -> nome (Objects = N)
    FFonteAtual, FPadraoFonte: Integer;
    FCores: array of TColor;       //clNone = automatico
    FCorR, FCorG, FCorB: Integer;
    FCorTemValor: Boolean;
    FParags: array of TParagrafo;
    FPularBytes: Integer;
    procedure Empilha;
    procedure Desempilha;
    procedure PalavraDeControle(const palavra: string; temNum: Boolean; num: Integer);
    procedure Caractere(c: WideChar);
    procedure TextoDeTabela(c: AnsiChar);
    procedure FechaParagrafo;
    function ParagrafoAtual: Integer;
    function NomeFonte(idx: Integer): string;
  public
    constructor Create(const dados: RawByteString);
    destructor Destroy; override;
    procedure Le;
    function ComoHtml: string;
    function ComoTexto: string;
  end;

constructor TLeitorRtf.Create(const dados: RawByteString);
begin
  inherited Create;
  FDados := dados;
  FFontes := TStringList.Create;
  FPos := 1;
  FEst.Chr.Fonte := 0;
  FEst.Chr.Tamanho2 := 24;
  FEst.Alinh := atEsquerda;
  FEst.Destino := dTexto;
  FEst.Uc := 1;
  FFonteAtual := -1;
end;

destructor TLeitorRtf.Destroy;
begin
  FFontes.Free;
  inherited Destroy;
end;

procedure TLeitorRtf.Empilha;
begin
  SetLength(FPilha, Length(FPilha) + 1);
  FPilha[High(FPilha)] := FEst;
end;

procedure TLeitorRtf.Desempilha;
begin
  if Length(FPilha) = 0 then
    Exit;
  //Fim de uma entrada da tabela de fontes sem ';' (alguns geradores)
  if (FEst.Destino = dFontes) then
    FFonteAtual := -1;
  FEst := FPilha[High(FPilha)];
  SetLength(FPilha, Length(FPilha) - 1);
end;

function TLeitorRtf.ParagrafoAtual: Integer;
begin
  if Length(FParags) = 0 then
  begin
    SetLength(FParags, 1);
    FParags[0].Alinh := FEst.Alinh;
  end;
  Result := High(FParags);
end;

procedure TLeitorRtf.FechaParagrafo;
var
  p: Integer;
begin
  p := ParagrafoAtual;
  //Alinhamento do paragrafo e o que vale na marca de paragrafo
  FParags[p].Alinh := FEst.Alinh;
  SetLength(FParags, Length(FParags) + 1);
  FParags[High(FParags)].Alinh := FEst.Alinh;
end;

function MesmasProps(const a, b: TPropsChar): Boolean;
begin
  Result := (a.Fonte = b.Fonte) and (a.Tamanho2 = b.Tamanho2) and
    (a.Negrito = b.Negrito) and (a.Italico = b.Italico) and
    (a.Sublinhado = b.Sublinhado) and (a.Riscado = b.Riscado) and
    (a.Cor = b.Cor) and (a.Realce = b.Realce);
end;

procedure TLeitorRtf.Caractere(c: WideChar);
var
  p, t: Integer;
begin
  if FPularBytes > 0 then
  begin
    Dec(FPularBytes);
    Exit;
  end;

  case FEst.Destino of
    dIgnora, dCores: Exit;
    dFontes:
      begin
        TextoDeTabela(AnsiChar(Ord(c) and $FF));
        Exit;
      end;
  end;

  p := ParagrafoAtual;
  t := High(FParags[p].Trechos);
  if (t < 0) or not MesmasProps(FParags[p].Trechos[t].Props, FEst.Chr) then
  begin
    SetLength(FParags[p].Trechos, Length(FParags[p].Trechos) + 1);
    t := High(FParags[p].Trechos);
    FParags[p].Trechos[t].Props := FEst.Chr;
    FParags[p].Trechos[t].Texto := '';
  end;
  FParags[p].Trechos[t].Texto := FParags[p].Trechos[t].Texto + c;
end;

procedure TLeitorRtf.TextoDeTabela(c: AnsiChar);
var
  k: Integer;
begin
  if (FEst.Destino = dFontes) then
  begin
    if FFonteAtual < 0 then
      Exit;
    k := FFontes.IndexOfObject(TObject(PtrInt(FFonteAtual)));
    if k < 0 then
      k := FFontes.AddObject('', TObject(PtrInt(FFonteAtual)));
    if c = ';' then
      FFonteAtual := -1
    else
      FFontes[k] := FFontes[k] + UTF8Encode(UnicodeString(Cp1252ParaUnicode(Ord(c))));
  end
  else if (FEst.Destino = dCores) and (c = ';') then
  begin
    SetLength(FCores, Length(FCores) + 1);
    if FCorTemValor then
      FCores[High(FCores)] := RGBToColor(FCorR, FCorG, FCorB)
    else
      FCores[High(FCores)] := clNone;
    FCorR := 0; FCorG := 0; FCorB := 0;
    FCorTemValor := False;
  end;
end;

procedure TLeitorRtf.PalavraDeControle(const palavra: string; temNum: Boolean;
  num: Integer);

  function Liga: Boolean;
  begin
    Result := (not temNum) or (num <> 0);
  end;

const
  //Destinos que nao sao texto do documento
  IGNORADOS: array[0..27] of string = (
    'stylesheet', 'info', 'pict', 'header', 'headerl', 'headerr', 'headerf',
    'footer', 'footerl', 'footerr', 'footerf', 'footnote', 'object',
    'listtable', 'listoverridetable', 'rsidtbl', 'generator', 'themedata',
    'colorschememapping', 'latentstyles', 'datastore', 'xmlnstbl', 'fldinst',
    'filetbl', 'revtbl', 'pgdsctbl', 'mmathPr', 'nonshppict');
var
  i: Integer;
begin
  for i := Low(IGNORADOS) to High(IGNORADOS) do
    if palavra = IGNORADOS[i] then
    begin
      FEst.Destino := dIgnora;
      Exit;
    end;

  if FEst.Destino = dIgnora then
    Exit;

  if palavra = 'fonttbl' then FEst.Destino := dFontes
  else if palavra = 'colortbl' then
  begin
    FEst.Destino := dCores;
    FCorTemValor := False;
  end
  else if FEst.Destino = dCores then
  begin
    if palavra = 'red' then begin FCorR := num; FCorTemValor := True; end
    else if palavra = 'green' then begin FCorG := num; FCorTemValor := True; end
    else if palavra = 'blue' then begin FCorB := num; FCorTemValor := True; end;
  end
  else if FEst.Destino = dFontes then
  begin
    if palavra = 'f' then
      FFonteAtual := num;
  end
  else if palavra = 'deff' then FPadraoFonte := num
  else if palavra = 'uc' then FEst.Uc := num
  else if palavra = 'u' then
  begin
    if num < 0 then
      Inc(num, 65536);
    Caractere(WideChar(num));
    FPularBytes := FEst.Uc;
  end
  else if palavra = 'par' then FechaParagrafo
  else if palavra = 'line' then Caractere(#$2028)
  else if palavra = 'tab' then Caractere(#9)
  else if palavra = 'emdash' then Caractere(#$2014)
  else if palavra = 'endash' then Caractere(#$2013)
  else if palavra = 'bullet' then Caractere(#$2022)
  else if palavra = 'lquote' then Caractere(#$2018)
  else if palavra = 'rquote' then Caractere(#$2019)
  else if palavra = 'ldblquote' then Caractere(#$201C)
  else if palavra = 'rdblquote' then Caractere(#$201D)
  else if palavra = 'pard' then FEst.Alinh := atEsquerda
  else if palavra = 'ql' then FEst.Alinh := atEsquerda
  else if palavra = 'qc' then FEst.Alinh := atCentro
  else if palavra = 'qr' then FEst.Alinh := atDireita
  else if palavra = 'qj' then FEst.Alinh := atJustificado
  else if palavra = 'plain' then
  begin
    FEst.Chr.Fonte := FPadraoFonte;
    FEst.Chr.Tamanho2 := 24;
    FEst.Chr.Negrito := False;
    FEst.Chr.Italico := False;
    FEst.Chr.Sublinhado := False;
    FEst.Chr.Riscado := False;
    FEst.Chr.Cor := 0;
    FEst.Chr.Realce := 0;
  end
  else if palavra = 'b' then FEst.Chr.Negrito := Liga
  else if palavra = 'i' then FEst.Chr.Italico := Liga
  else if (palavra = 'ul') or (palavra = 'uld') or (palavra = 'uldb') or
          (palavra = 'ulw') or (palavra = 'uldash') or (palavra = 'ulth') or
          (palavra = 'ulwave') then FEst.Chr.Sublinhado := Liga
  else if palavra = 'ulnone' then FEst.Chr.Sublinhado := False
  else if (palavra = 'strike') or (palavra = 'striked') then FEst.Chr.Riscado := Liga
  else if palavra = 'f' then FEst.Chr.Fonte := num
  else if palavra = 'fs' then
  begin
    if num > 0 then
      FEst.Chr.Tamanho2 := num;
  end
  else if palavra = 'cf' then FEst.Chr.Cor := num
  else if (palavra = 'highlight') or (palavra = 'cb') or (palavra = 'chcbpat') then
    FEst.Chr.Realce := num;
end;

procedure TLeitorRtf.Le;
var
  c: AnsiChar;
  palavra, numTxt: string;
  num: Integer;
  ignoraProximo: Boolean;
begin
  ignoraProximo := False;
  while FPos <= Length(FDados) do
  begin
    c := FDados[FPos];
    Inc(FPos);
    case c of
      '{':
        begin
          Empilha;
          FPularBytes := 0;
        end;
      '}':
        begin
          Desempilha;
          FPularBytes := 0;
        end;
      #13, #10: ;
      '\':
        begin
          if FPos > Length(FDados) then
            Break;
          c := FDados[FPos];
          if c in ['a'..'z', 'A'..'Z'] then
          begin
            palavra := '';
            while (FPos <= Length(FDados)) and (FDados[FPos] in ['a'..'z', 'A'..'Z']) do
            begin
              palavra := palavra + FDados[FPos];
              Inc(FPos);
            end;
            numTxt := '';
            if (FPos <= Length(FDados)) and (FDados[FPos] = '-') then
            begin
              numTxt := '-';
              Inc(FPos);
            end;
            while (FPos <= Length(FDados)) and (FDados[FPos] in ['0'..'9']) do
            begin
              numTxt := numTxt + FDados[FPos];
              Inc(FPos);
            end;
            if (FPos <= Length(FDados)) and (FDados[FPos] = ' ') then
              Inc(FPos);
            num := StrToIntDef(numTxt, 0);

            if ignoraProximo then
            begin
              //{\*\destino ...}: destino opcional que nao conhecemos
              ignoraProximo := False;
              if (palavra <> 'fldinst') then
              begin
                FEst.Destino := dIgnora;
                Continue;
              end;
            end;

            //Palavra de controle conta como um caractere do \ucN
            if (FPularBytes > 0) and (palavra <> 'u') then
            begin
              Dec(FPularBytes);
              Continue;
            end;
            PalavraDeControle(palavra, (numTxt <> '') and (numTxt <> '-'), num);
          end
          else
          begin
            Inc(FPos);
            case c of
              '*': ignoraProximo := True;
              '''':
                begin
                  num := StrToIntDef('$' + Copy(FDados, FPos, 2), -1);
                  Inc(FPos, 2);
                  if num >= 0 then
                  begin
                    if FEst.Destino = dFontes then
                      TextoDeTabela(AnsiChar(num))
                    else
                      Caractere(Cp1252ParaUnicode(num));
                  end;
                end;
              '\', '{', '}':
                if FEst.Destino in [dFontes, dCores] then
                  TextoDeTabela(c)
                else
                  Caractere(WideChar(Ord(c)));
              '~': Caractere(#$00A0);
              '_': Caractere('-');
              '-': ;
              #13, #10: FechaParagrafo;
            end;
          end;
        end;
    else
      if FEst.Destino in [dFontes, dCores] then
        TextoDeTabela(c)
      else
        Caractere(Cp1252ParaUnicode(Ord(c)));
    end;
  end;

  //O RichEdit termina com \par: o paragrafo vazio depois dele nao existe
  if (Length(FParags) > 1) and (Length(FParags[High(FParags)].Trechos) = 0) then
    SetLength(FParags, Length(FParags) - 1);
end;

function TLeitorRtf.NomeFonte(idx: Integer): string;
var
  k: Integer;
begin
  k := FFontes.IndexOfObject(TObject(PtrInt(idx)));
  if k < 0 then
    k := FFontes.IndexOfObject(TObject(PtrInt(FPadraoFonte)));
  if k < 0 then
    Exit('');
  Result := Trim(FFontes[k]);
end;

function TLeitorRtf.ComoHtml: string;
const
  ALINH: array[TAlinhamentoTexto] of string = ('left', 'center', 'right', 'justify');
var
  p, t: Integer;
  w, estilo, deco: UnicodeString;
  pr: TPropsChar;
  nome: string;
  ponto: TFormatSettings;
begin
  //Tamanho no CSS e sempre com ponto, qualquer que seja o idioma do sistema
  ponto := DefaultFormatSettings;
  ponto.DecimalSeparator := '.';
  w := '<html><body>';
  for p := 0 to High(FParags) do
  begin
    //Paragrafo vazio: marcado como o proprio Qt marca, senao o importador
    //de HTML junta ele ao vizinho e a linha em branco some
    w := w + '<p align="' + UnicodeString(ALINH[FParags[p].Alinh]) + '" style="';
    if Length(FParags[p].Trechos) = 0 then
      w := w + '-qt-paragraph-type:empty; ';
    w := w + 'margin:0px; white-space:pre-wrap;">';
    if Length(FParags[p].Trechos) = 0 then
      w := w + '<br />';
    for t := 0 to High(FParags[p].Trechos) do
    begin
      pr := FParags[p].Trechos[t].Props;
      estilo := '';
      nome := NomeFonte(pr.Fonte);
      if nome <> '' then
        estilo := estilo + 'font-family:''' + UnicodeString(nome) + '''; ';
      estilo := estilo + UnicodeString(Format('font-size:%gpt; ', [pr.Tamanho2 / 2], ponto));
      if pr.Negrito then estilo := estilo + 'font-weight:700; ';
      if pr.Italico then estilo := estilo + 'font-style:italic; ';
      deco := '';
      if pr.Sublinhado then deco := deco + ' underline';
      if pr.Riscado then deco := deco + ' line-through';
      if deco <> '' then
        estilo := estilo + 'text-decoration:' + deco + '; ';
      if (pr.Cor > 0) and (pr.Cor <= High(FCores)) and (FCores[pr.Cor] <> clNone) then
        estilo := estilo + 'color:' + UnicodeString(CorHtml(FCores[pr.Cor])) + '; ';
      if (pr.Realce > 0) and (pr.Realce <= High(FCores)) and (FCores[pr.Realce] <> clNone) then
        estilo := estilo + 'background-color:' + UnicodeString(CorHtml(FCores[pr.Realce])) + '; ';
      w := w + '<span style="' + EscapaHtml(estilo) + '">' +
        EscapaHtml(FParags[p].Trechos[t].Texto) + '</span>';
    end;
    w := w + '</p>';
  end;
  w := w + '</body></html>';
  Result := UTF8Encode(w);
end;

function TLeitorRtf.ComoTexto: string;
var
  p, t: Integer;
  w: UnicodeString;
begin
  w := '';
  for p := 0 to High(FParags) do
  begin
    if p > 0 then
      w := w + LineEnding;
    for t := 0 to High(FParags[p].Trechos) do
      w := w + FParags[p].Trechos[t].Texto;
  end;
  w := UnicodeStringReplace(w, #$2028, LineEnding, [rfReplaceAll]);
  Result := UTF8Encode(w);
end;

function RtfParaHtml(const rtf: RawByteString; out textoPuro: string): string;
var
  leitor: TLeitorRtf;
begin
  leitor := TLeitorRtf.Create(rtf);
  try
    leitor.Le;
    Result := leitor.ComoHtml;
    textoPuro := leitor.ComoTexto;
  finally
    leitor.Free;
  end;
end;

{ ---------------------------------------------------------------------------
  Gravacao de RTF
  --------------------------------------------------------------------------- }

//Texto para RTF 7 bits: Latin-1 vai como \'hh (o RichEdit le na 1252) e o
//resto como \uN? (com '?' para quem nao entende \u).
function EscapaRtf(const w: UnicodeString): RawByteString;
var
  i, n: Integer;
  c: WideChar;
begin
  Result := '';
  for i := 1 to Length(w) do
  begin
    c := w[i];
    case c of
      '\', '{', '}': Result := Result + '\' + AnsiChar(Ord(c));
      #9: Result := Result + '\tab ';
      #$2028: Result := Result + '\line ';
      #$FFFC, #13, #10: ;
    else
      if Ord(c) < $80 then
        Result := Result + AnsiChar(Ord(c))
      else if (Ord(c) >= $A0) and (Ord(c) <= $FF) then
        Result := Result + '\''' + LowerCase(IntToHex(Ord(c), 2))
      else
      begin
        n := Ord(c);
        if n > 32767 then
          Dec(n, 65536);
        Result := Result + '\u' + IntToStr(n) + '?';
      end;
    end;
  end;
end;

type
  TGravadorRtf = class
  private
    FFontes: TStringList;
    FCores: array of TColor;
    FCorpo: RawByteString;
    FUlt: string;
  public
    constructor Create;
    destructor Destroy; override;
    function IndiceFonte(const nome: string): Integer;
    function IndiceCor(c: TColor): Integer;
    procedure Paragrafo(a: TAlinhamentoTexto);
    procedure FimParagrafo;
    procedure Trecho(const fonte: string; tamanhoPt: Double; negrito, italico,
      sublinhado, riscado: Boolean; cor, realce: TColor; const texto: UnicodeString);
    function Resultado: RawByteString;
  end;

constructor TGravadorRtf.Create;
begin
  inherited Create;
  FFontes := TStringList.Create;
  //Indice 0 da tabela de cores e o "automatico"
  SetLength(FCores, 0);
end;

destructor TGravadorRtf.Destroy;
begin
  FFontes.Free;
  inherited Destroy;
end;

function TGravadorRtf.IndiceFonte(const nome: string): Integer;
begin
  Result := FFontes.IndexOf(nome);
  if Result < 0 then
    Result := FFontes.Add(nome);
end;

function TGravadorRtf.IndiceCor(c: TColor): Integer;
var
  i: Integer;
begin
  if c = clNone then
    Exit(0);
  c := ColorToRGB(c);
  for i := 0 to High(FCores) do
    if FCores[i] = c then
      Exit(i + 1);
  SetLength(FCores, Length(FCores) + 1);
  FCores[High(FCores)] := c;
  Result := Length(FCores);
end;

procedure TGravadorRtf.Paragrafo(a: TAlinhamentoTexto);
const
  ALINH: array[TAlinhamentoTexto] of string = ('\ql', '\qc', '\qr', '\qj');
begin
  FCorpo := FCorpo + '\pard' + ALINH[a];
  FUlt := '';
end;

procedure TGravadorRtf.FimParagrafo;
begin
  FCorpo := FCorpo + '\par' + #13#10;
end;

procedure TGravadorRtf.Trecho(const fonte: string; tamanhoPt: Double; negrito,
  italico, sublinhado, riscado: Boolean; cor, realce: TColor;
  const texto: UnicodeString);
var
  fmt: string;
begin
  fmt := '\plain\f' + IntToStr(IndiceFonte(fonte)) +
         '\fs' + IntToStr(Max(2, Round(tamanhoPt * 2)));
  if negrito then fmt := fmt + '\b';
  if italico then fmt := fmt + '\i';
  if sublinhado then fmt := fmt + '\ul';
  if riscado then fmt := fmt + '\strike';
  if cor <> clNone then fmt := fmt + '\cf' + IntToStr(IndiceCor(cor));
  if realce <> clNone then fmt := fmt + '\highlight' + IntToStr(IndiceCor(realce));
  if fmt <> FUlt then
  begin
    FCorpo := FCorpo + fmt + ' ';
    FUlt := fmt;
  end;
  FCorpo := FCorpo + EscapaRtf(texto);
end;

function TGravadorRtf.Resultado: RawByteString;
var
  i: Integer;
  cab: RawByteString;
  rgb: LongInt;
begin
  if FFontes.Count = 0 then
    FFontes.Add('Tahoma');
  cab := '{\rtf1\ansi\ansicpg1252\deff0\uc1{\fonttbl';
  for i := 0 to FFontes.Count - 1 do
    cab := cab + '{\f' + IntToStr(i) + '\fnil\fcharset0 ' +
      EscapaRtf(UTF8Decode(FFontes[i])) + ';}';
  cab := cab + '}' + #13#10 + '{\colortbl ;';
  for i := 0 to High(FCores) do
  begin
    rgb := FCores[i];
    cab := cab + '\red' + IntToStr(Red(rgb)) + '\green' + IntToStr(Green(rgb)) +
      '\blue' + IntToStr(Blue(rgb)) + ';';
  end;
  cab := cab + '}' + #13#10 + '\viewkind4' + #13#10;
  Result := cab + FCorpo + '}' + #13#10;
end;

function TextoPuroParaRtf(const texto, fonte: string; tamanho: Integer): RawByteString;
var
  g: TGravadorRtf;
  linhas: TStringList;
  i: Integer;
begin
  g := TGravadorRtf.Create;
  linhas := TStringList.Create;
  try
    linhas.Text := texto;
    for i := 0 to linhas.Count - 1 do
    begin
      g.Paragrafo(atEsquerda);
      if linhas[i] <> '' then
        g.Trecho(fonte, tamanho, False, False, False, False, clNone, clNone,
          UTF8Decode(linhas[i]));
      g.FimParagrafo;
    end;
    Result := g.Resultado;
  finally
    linhas.Free;
    g.Free;
  end;
end;

{ ---------------------------------------------------------------------------
  Arquivo
  --------------------------------------------------------------------------- }

function LeArquivo(const arquivo: string): RawByteString;
var
  fs: TFileStream;
begin
  Result := '';
  fs := TFileStream.Create(arquivo, fmOpenRead or fmShareDenyNone);
  try
    SetLength(Result, fs.Size);
    if fs.Size > 0 then
      fs.ReadBuffer(Result[1], fs.Size);
  finally
    fs.Free;
  end;
end;

//Temporario + troca: quem estiver lendo nunca ve o arquivo pela metade, e
//falta de espaco nao destroi as anotacoes anteriores
procedure GravaArquivo(const arquivo: string; const dados: RawByteString);
var
  fs: TFileStream;
  temp: string;
begin
  temp := arquivo + '.tmp';
  fs := TFileStream.Create(temp, fmCreate);
  try
    if Length(dados) > 0 then
      fs.WriteBuffer(dados[1], Length(dados));
  finally
    fs.Free;
  end;
  {$IFDEF MSWINDOWS}
  if FileExists(arquivo) then
    DeleteFile(arquivo);
  {$ENDIF}
  if not RenameFile(temp, arquivo) then
  begin
    DeleteFile(temp);
    raise EInOutError.Create('Não foi possível gravar ' + arquivo);
  end;
end;

{ ---------------------------------------------------------------------------
  Qt6
  --------------------------------------------------------------------------- }

{$IFDEF LCLQt6}
const
  //QTextFormat::FontFamilies (Qt6; ausente nas constantes do binding)
  PROP_FONT_FAMILIES = $1FE7;

function Editor(m: TCustomMemo): QTextEditH;
begin
  Result := nil;
  if (m <> nil) and m.HandleAllocated then
    Result := QTextEditH(TQtTextEdit(m.Handle).Widget);
end;

function QCorParaTColor(const qc: TQColor): TColor;
var
  ref: TColorRef;
begin
  TQColorToColorRef(qc, ref);
  Result := TColor(ref);
end;

function TColorParaQCor(c: TColor): TQColor;
begin
  Result := Default(TQColor);
  ColorRefToTQColor(ColorToRGB(c), Result);
end;

function FonteDoFormato(f: QTextCharFormatH; const padrao: string): string;
var
  qf: QFontH;
  w: WideString;
begin
  if not (QTextFormat_hasProperty(f, PROP_FONT_FAMILIES) or
          QTextFormat_hasProperty(f, QTextFormatFontFamily)) then
    Exit(padrao);
  qf := QFont_Create();
  try
    QTextCharFormat_font(f, qf);
    w := '';
    QFont_family(qf, @w);
    Result := UTF8Encode(w);
    if Result = '' then
      Result := padrao;
  finally
    QFont_Destroy(qf);
  end;
end;

function CorDoPincel(f: QTextFormatH; prop: Integer): TColor;
var
  br: QBrushH;
begin
  if not QTextFormat_hasProperty(f, prop) then
    Exit(clNone);
  br := QBrush_Create();
  try
    if prop = QTextFormatBackgroundBrush then
      QTextFormat_background(f, br)
    else
      QTextFormat_foreground(f, br);
    if QBrush_style(br) = QtNoBrush then
      Result := clNone
    else
      Result := QCorParaTColor(QBrush_color(br)^);
  finally
    QBrush_Destroy(br);
  end;
end;

procedure FontePadrao(doc: QTextDocumentH; out nome: string; out tamanho: Double);
var
  qf: QFontH;
  w: WideString;
begin
  qf := QFont_Create();
  try
    QTextDocument_defaultFont(doc, qf);
    w := '';
    QFont_family(qf, @w);
    nome := UTF8Encode(w);
    tamanho := QFont_pointSizeF(qf);
    //Fonte do TMemo com Font.Height negativo (o -19 do .lfm) vira tamanho
    //em pixels no Qt e o pointSizeF volta -1: converte como o Font.Size da
    //VCL (19 px -> 14 pt), senao a barra mostrava 12 e o RTF gravava 12
    if (tamanho <= 0) and (QFont_pixelSize(qf) > 0) then
      tamanho := Round(QFont_pixelSize(qf) * 72 / Max(1, ScreenInfo.PixelsPerInchY));
    if tamanho <= 0 then
      tamanho := 12;
  finally
    QFont_Destroy(qf);
  end;
end;

function DocumentoParaRtf(te: QTextEditH): RawByteString;
var
  doc: QTextDocumentH;
  blk, prox: QTextBlockH;
  bf: QTextBlockFormatH;
  cur: QTextCursorH;
  fmt: QTextCharFormatH;
  g: TGravadorRtf;
  w, run: UnicodeString;
  pos0, i: Integer;
  al: TAlinhamentoTexto;
  fonte, fontePad, chave, chaveRun: string;
  tamPad, tam: Double;
  neg, ita, sub, ris: Boolean;
  cor, realce: TColor;
  rFonte: string; rTam: Double; rNeg, rIta, rSub, rRis: Boolean; rCor, rRealce: TColor;

  procedure EmiteRun;
  begin
    if run <> '' then
      g.Trecho(rFonte, rTam, rNeg, rIta, rSub, rRis, rCor, rRealce, run);
    run := '';
  end;

begin
  doc := QTextEdit_document(te);
  FontePadrao(doc, fontePad, tamPad);
  g := TGravadorRtf.Create;
  blk := QTextBlock_Create();
  prox := QTextBlock_Create();
  bf := QTextBlockFormat_Create();
  cur := QTextCursor_Create(doc);
  fmt := QTextCharFormat_Create();
  try
    g.IndiceFonte(fontePad);
    QTextDocument_begin(doc, blk);
    while QTextBlock_isValid(blk) do
    begin
      QTextBlock_blockFormat(blk, bf);
      case QTextBlockFormat_alignment(bf) and $0F of
        QtAlignHCenter: al := atCentro;
        QtAlignRight: al := atDireita;
        QtAlignJustify: al := atJustificado;
      else
        al := atEsquerda;
      end;
      g.Paragrafo(al);

      w := '';
      QTextBlock_text(blk, @w);
      pos0 := QTextBlock_position(blk);
      run := '';
      chaveRun := '';
      for i := 1 to Length(w) do
      begin
        //Formato do caractere i do bloco = formato a esquerda da posicao i
        QTextCursor_setPosition(cur, pos0 + i);
        QTextCursor_charFormat(cur, fmt);
        fonte := FonteDoFormato(fmt, fontePad);
        tam := QTextCharFormat_fontPointSize(fmt);
        if tam <= 0 then
          tam := tamPad;
        neg := QTextCharFormat_fontWeight(fmt) >= 600;
        ita := QTextCharFormat_fontItalic(fmt);
        sub := QTextCharFormat_fontUnderline(fmt);
        ris := QTextCharFormat_fontStrikeOut(fmt);
        cor := CorDoPincel(fmt, QTextFormatForegroundBrush);
        realce := CorDoPincel(fmt, QTextFormatBackgroundBrush);
        chave := Format('%s|%g|%d%d%d%d|%d|%d',
          [fonte, tam, Ord(neg), Ord(ita), Ord(sub), Ord(ris), cor, realce]);
        if chave <> chaveRun then
        begin
          EmiteRun;
          chaveRun := chave;
          rFonte := fonte; rTam := tam; rNeg := neg; rIta := ita;
          rSub := sub; rRis := ris; rCor := cor; rRealce := realce;
        end;
        run := run + w[i];
      end;
      EmiteRun;
      g.FimParagrafo;

      QTextBlock_next(blk, prox);
      QTextBlock_Destroy(blk);
      blk := prox;
      prox := QTextBlock_Create();
    end;
    Result := g.Resultado;
  finally
    QTextCharFormat_Destroy(fmt);
    QTextCursor_Destroy(cur);
    QTextBlockFormat_Destroy(bf);
    QTextBlock_Destroy(prox);
    QTextBlock_Destroy(blk);
    g.Free;
  end;
end;
{$ENDIF}

{ ---------------------------------------------------------------------------
  API
  --------------------------------------------------------------------------- }

function TextoRicoDisponivel(m: TCustomMemo): Boolean;
begin
  {$IFDEF LCLQt6}
  Result := Editor(m) <> nil;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

procedure TRAlternaEstilo(m: TCustomMemo; estilo: TFontStyle);
{$IFDEF LCLQt6}
var
  te: QTextEditH;
  fmt: QTextCharFormatH;
begin
  te := Editor(m);
  if te = nil then
    Exit;
  case estilo of
    fsBold:
      if QTextEdit_fontWeight(te) >= 600
        then QTextEdit_setFontWeight(te, 400)
        else QTextEdit_setFontWeight(te, 700);
    fsItalic: QTextEdit_setFontItalic(te, not QTextEdit_fontItalic(te));
    fsUnderline: QTextEdit_setFontUnderline(te, not QTextEdit_fontUnderline(te));
    fsStrikeOut:
      begin
        fmt := QTextCharFormat_Create();
        try
          QTextEdit_currentCharFormat(te, fmt);
          QTextCharFormat_setFontStrikeOut(fmt, not QTextCharFormat_fontStrikeOut(fmt));
          QTextEdit_mergeCurrentCharFormat(te, fmt);
        finally
          QTextCharFormat_Destroy(fmt);
        end;
      end;
  end;
end;
{$ELSE}
begin
end;
{$ENDIF}

procedure TRDefineNegrito(m: TCustomMemo; ligado: Boolean);
{$IFDEF LCLQt6}
var
  te: QTextEditH;
begin
  te := Editor(m);
  if te = nil then
    Exit;
  if ligado
    then QTextEdit_setFontWeight(te, 700)
    else QTextEdit_setFontWeight(te, 400);
end;
{$ELSE}
begin
end;
{$ENDIF}

procedure TRAplicaFonte(m: TCustomMemo; const nome: string);
{$IFDEF LCLQt6}
var
  te: QTextEditH;
  w: WideString;
begin
  te := Editor(m);
  if (te = nil) or (Trim(nome) = '') then
    Exit;
  w := UTF8Decode(nome);
  QTextEdit_setFontFamily(te, @w);
end;
{$ELSE}
begin
end;
{$ENDIF}

procedure TRAplicaTamanho(m: TCustomMemo; tamanho: Integer);
{$IFDEF LCLQt6}
var
  te: QTextEditH;
begin
  te := Editor(m);
  if (te = nil) or (tamanho < 1) or (tamanho > 1638) then
    Exit;
  QTextEdit_setFontPointSize(te, tamanho);
end;
{$ELSE}
begin
end;
{$ENDIF}

procedure TRAplicaCor(m: TCustomMemo; cor: TColor);
{$IFDEF LCLQt6}
var
  te: QTextEditH;
  qc: TQColor;
begin
  te := Editor(m);
  if te = nil then
    Exit;
  qc := TColorParaQCor(cor);
  QTextEdit_setTextColor(te, @qc);
end;
{$ELSE}
begin
end;
{$ENDIF}

procedure TRAplicaRealce(m: TCustomMemo; cor: TColor);
{$IFDEF LCLQt6}
var
  te: QTextEditH;
  qc: TQColor;
begin
  te := Editor(m);
  if te = nil then
    Exit;
  qc := TColorParaQCor(cor);
  QTextEdit_setTextBackgroundColor(te, @qc);
end;
{$ELSE}
begin
end;
{$ENDIF}

procedure TRAlinha(m: TCustomMemo; a: TAlinhamentoTexto);
{$IFDEF LCLQt6}
const
  QA: array[TAlinhamentoTexto] of QtAlignment =
    (QtAlignLeft, QtAlignHCenter, QtAlignRight, QtAlignJustify);
var
  te: QTextEditH;
begin
  te := Editor(m);
  if te <> nil then
    QTextEdit_setAlignment(te, QA[a]);
end;
{$ELSE}
begin
end;
{$ENDIF}

//Volta a selecao (ou o que for digitado) ao formato padrao do editor:
//mesmo efeito do "Limpar Formatacao" do Delphi (DefaultFont e fundo branco)
procedure TRLimpaFormatacao(m: TCustomMemo);
{$IFDEF LCLQt6}
var
  te: QTextEditH;
  cur: QTextCursorH;
  fmt: QTextCharFormatH;
begin
  te := Editor(m);
  if te = nil then
    Exit;
  fmt := QTextCharFormat_Create();
  cur := QTextCursor_Create();
  try
    QTextEdit_textCursor(te, cur);
    if QTextCursor_hasSelection(cur) then
      QTextCursor_setCharFormat(cur, fmt);
    QTextEdit_setCurrentCharFormat(te, fmt);
  finally
    QTextCursor_Destroy(cur);
    QTextCharFormat_Destroy(fmt);
  end;
end;
{$ELSE}
begin
end;
{$ENDIF}

//Apaga o texto como edicao do usuario: entra no desfazer e conta como
//modificacao (Lines.Clear zeraria os dois e a anotacao apagada nao seria
//gravada)
procedure TRApagaTudo(m: TCustomMemo);
{$IFDEF LCLQt6}
var
  te: QTextEditH;
  cur: QTextCursorH;
  fmt: QTextCharFormatH;
begin
  te := Editor(m);
  if te = nil then
  begin
    m.Clear;
    m.Modified := True;
    Exit;
  end;
  cur := QTextCursor_Create();
  fmt := QTextCharFormat_Create();
  try
    QTextEdit_textCursor(te, cur);
    QTextCursor_select(cur, QTextCursorDocument);
    QTextCursor_removeSelectedText(cur);
    QTextCursor_setBlockCharFormat(cur, fmt);
    QTextEdit_setTextCursor(te, cur);
    QTextEdit_setCurrentCharFormat(te, fmt);
  finally
    QTextCharFormat_Destroy(fmt);
    QTextCursor_Destroy(cur);
  end;
end;
{$ELSE}
begin
  m.Clear;
  m.Modified := True;
end;
{$ENDIF}

procedure TRRefaz(m: TCustomMemo);
{$IFDEF LCLQt6}
var
  te: QTextEditH;
begin
  te := Editor(m);
  if te <> nil then
    QTextEdit_redo(te);
end;
{$ELSE}
begin
end;
{$ENDIF}

function TRLeEstado(m: TCustomMemo; out e: TEstadoTexto): Boolean;
{$IFDEF LCLQt6}
var
  te: QTextEditH;
  fmt: QTextCharFormatH;
  qc: TQColor;
  pad: string;
  tamPad: Double;
begin
  e := Default(TEstadoTexto);
  te := Editor(m);
  Result := te <> nil;
  if not Result then
    Exit;
  FontePadrao(QTextEdit_document(te), pad, tamPad);
  fmt := QTextCharFormat_Create();
  try
    QTextEdit_currentCharFormat(te, fmt);
    e.Negrito := QTextCharFormat_fontWeight(fmt) >= 600;
    e.Italico := QTextCharFormat_fontItalic(fmt);
    e.Sublinhado := QTextCharFormat_fontUnderline(fmt);
    e.Riscado := QTextCharFormat_fontStrikeOut(fmt);
    e.Fonte := FonteDoFormato(fmt, pad);
    e.Tamanho := Round(QTextCharFormat_fontPointSize(fmt));
    if e.Tamanho <= 0 then
      e.Tamanho := Round(tamPad);
  finally
    QTextCharFormat_Destroy(fmt);
  end;
  QTextEdit_textColor(te, @qc);
  e.Cor := QCorParaTColor(qc);
  case QTextEdit_alignment(te) and $0F of
    QtAlignHCenter: e.Alinhamento := atCentro;
    QtAlignRight: e.Alinhamento := atDireita;
    QtAlignJustify: e.Alinhamento := atJustificado;
  else
    e.Alinhamento := atEsquerda;
  end;
end;
{$ELSE}
begin
  e := Default(TEstadoTexto);
  Result := False;
end;
{$ENDIF}

procedure TRCarrega(m: TCustomMemo; const arquivo: string);
var
  dados: RawByteString;
  html, texto: string;
  {$IFDEF LCLQt6}
  te: QTextEditH;
  w: WideString;
  {$ENDIF}
begin
  dados := '';
  if FileExists(arquivo) then
    dados := LeArquivo(arquivo);

  if EhRtf(dados) then
    html := RtfParaHtml(dados, texto)
  else
  begin
    html := '';
    texto := BytesParaTexto(dados);
  end;

  {$IFDEF LCLQt6}
  te := Editor(m);
  if te <> nil then
  begin
    if html <> '' then
    begin
      w := UTF8Decode(html);
      QTextEdit_setHtml(te, @w);
    end
    else
    begin
      w := UTF8Decode(texto);
      QTextEdit_setPlainText(te, @w);
    end;
    QTextDocument_setModified(QTextEdit_document(te), False);
    Exit;
  end;
  {$ENDIF}

  m.Text := texto;
  m.Modified := False;
end;

procedure TRCopia(origem, destino: TCustomMemo);
{$IFDEF LCLQt6}
var
  te1, te2: QTextEditH;
  w: WideString;
{$ENDIF}
begin
  {$IFDEF LCLQt6}
  te1 := Editor(origem);
  te2 := Editor(destino);
  if (te1 <> nil) and (te2 <> nil) then
  begin
    w := '';
    QTextEdit_toHtml(te1, @w);
    QTextEdit_setHtml(te2, @w);
    Exit;
  end;
  {$ENDIF}
  destino.Text := origem.Text;
end;

function TRModificado(m: TCustomMemo): Boolean;
{$IFDEF LCLQt6}
var
  te: QTextEditH;
{$ENDIF}
begin
  {$IFDEF LCLQt6}
  te := Editor(m);
  if te <> nil then
    Exit(QTextDocument_isModified(QTextEdit_document(te)));
  {$ENDIF}
  Result := m.Modified;
end;

procedure TRSalva(m: TCustomMemo; const arquivo: string);
var
  dados: RawByteString;
  {$IFDEF LCLQt6}
  te: QTextEditH;
  {$ENDIF}
begin
  {$IFDEF LCLQt6}
  te := Editor(m);
  if te <> nil then
  begin
    dados := DocumentoParaRtf(te);
    GravaArquivo(arquivo, dados);
    QTextDocument_setModified(QTextEdit_document(te), False);
    Exit;
  end;
  {$ENDIF}
  dados := TextoPuroParaRtf(m.Text, m.Font.Name, Max(1, m.Font.Size));
  GravaArquivo(arquivo, dados);
  m.Modified := False;
end;

end.
