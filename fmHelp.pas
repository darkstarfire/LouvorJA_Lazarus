unit fmHelp;

{ Port de fmHelp.pas/.dfm (Delphi 10.2/VCL + BusinessSkinForm).

  Dialogo "O que ha de novo?", aberto pelo botao de ajuda do ribbon
  (TfmIndex.bsRibbon1Buttons5Click). No Delphi o conteudo era a pagina
  version_log carregada num TWebBrowser (ActiveX/IE), que nao existe no LCL.
  Aqui a pagina e baixada por HttpGet e mostrada como texto num TMemo
  somente-leitura, com a mesma area branca e a barra inferior de botoes.

  Mapeamentos:
  - TWebBrowser -> TMemo (ReadOnly, sem borda, fundo branco). O HTML do
    version_log (titulo h1 + lista com <br>) e convertido para texto por
    HtmlParaTexto: remove head/style/script, troca as tags de bloco/quebra
    por fim de linha, decodifica as entidades comuns e compacta as linhas;
  - TbsSkinPanel -> TPanel com a cor do tema (#232323);
  - TbsSkinStdLabel -> TLabel; TbsSkinButton -> TSpeedButton com
    DM.ico_24x24 (ImageIndex 108 = Acessar Ajuda, 1 = Fechar);
  - TbsBusinessSkinForm -> form nativo LCL (Position=poScreenCenter).
  O download roda num TTimer curto para a janela aparecer antes da
  requisicao (o HttpGet e sincrono); FCarregado evita repetir a carga no
  OnActivate adiado do Qt6. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls, Buttons,
  LCLType;

type
  TfHelp = class(TForm)
    bsSkinPanel2: TPanel;
    bsSkinPanel1: TPanel;
    lblStatus: TLabel;
    wbNew: TMemo;
    bsSkinButton1: TSpeedButton;
    bsSkinButton2: TSpeedButton;
    tmrCarrega: TTimer;
    procedure FormActivate(Sender: TObject);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure bsSkinButton1Click(Sender: TObject);
    procedure bsSkinButton2Click(Sender: TObject);
    procedure tmrCarregaTimer(Sender: TObject);
  private
    FCarregado: Boolean;
  public
    tabPage: string;
  end;

var
  fHelp: TfHelp;

implementation

{$R *.lfm}

uses
  LCLIntf, StrUtils, fmMenu, fmIniciando, uHttpClient;

function RemoveBloco(const s, abre, fecha: string): string;
var
  p, q: Integer;
  lower: string;
begin
  Result := s;
  lower := LowerCase(Result);
  p := Pos(abre, lower);
  while (p > 0) do
  begin
    q := PosEx(fecha, lower, p + Length(abre));
    if (q = 0) then
      q := Length(Result) + 1
    else
      Inc(q, Length(fecha));
    Delete(Result, p, q - p);
    lower := LowerCase(Result);
    p := Pos(abre, lower);
  end;
end;

function DecodificaEntidades(const s: string): string;
var
  p, q, code: Integer;
  ent: string;
begin
  Result := '';
  p := 1;
  while (p <= Length(s)) do
  begin
    if (s[p] = '&') then
    begin
      q := PosEx(';', s, p + 1);
      if (q > 0) and (q - p <= 9) then
      begin
        ent := LowerCase(Copy(s, p, q - p + 1));
        if (ent = '&nbsp;') then
          Result := Result + ' '
        else if (ent = '&amp;') then
          Result := Result + '&'
        else if (ent = '&lt;') then
          Result := Result + '<'
        else if (ent = '&gt;') then
          Result := Result + '>'
        else if (ent = '&quot;') then
          Result := Result + '"'
        else if (ent = '&apos;') then
          Result := Result + ''''
        else if (Length(ent) > 3) and (ent[2] = '#') then
        begin
          code := StrToIntDef(Copy(ent, 3, Length(ent) - 3), -1);
          if (code >= 32) and (code < 127) then
            Result := Result + Chr(code)
          else
            Result := Result + Copy(s, p, q - p + 1);
        end
        else
          Result := Result + Copy(s, p, q - p + 1);
        p := q + 1;
        Continue;
      end;
    end;
    Result := Result + s[p];
    Inc(p);
  end;
end;

function HtmlParaTexto(const html: string): string;
var
  s, tag: string;
  i: Integer;
  dentro: Boolean;

  procedure Quebra;
  begin
    Result := Result + #10;
  end;

begin
  s := RemoveBloco(html, '<head', '</head>');
  s := RemoveBloco(s, '<script', '</script>');
  s := RemoveBloco(s, '<style', '</style>');

  Result := '';
  dentro := False;
  tag := '';
  i := 1;
  while (i <= Length(s)) do
  begin
    if (s[i] = '<') then
    begin
      dentro := True;
      tag := '';
    end
    else if (s[i] = '>') then
    begin
      dentro := False;
      tag := LowerCase(Trim(tag));
      if (tag <> '') and (tag[Length(tag)] = '/') then
        tag := Trim(Copy(tag, 1, Length(tag) - 1));
      if (tag <> '') and (tag[1] = '/') then
        tag := Copy(tag, 2, Length(tag));
      if (tag = 'br') or (tag = 'p') or (tag = 'div') or (tag = 'li') or
         (tag = 'tr') or (tag = 'table') or (tag = 'ul') or (tag = 'ol') or
         (tag = 'h1') or (tag = 'h2') or (tag = 'h3') or (tag = 'h4') or
         (tag = 'h5') or (tag = 'h6') then
        Quebra;
    end
    else if dentro then
      tag := tag + s[i]
    else
      Result := Result + s[i];
    Inc(i);
  end;

  Result := DecodificaEntidades(Result);
  { O HTML junta os \n do fonte ao <br>; compacta para uma linha por item. }
  Result := StringReplace(Result, #13#10, #10, [rfReplaceAll]);
  Result := StringReplace(Result, #13, #10, [rfReplaceAll]);
  while (Pos(#10#10, Result) > 0) do
    Result := StringReplace(Result, #10#10, #10, [rfReplaceAll]);
  Result := Trim(Result);
  Result := StringReplace(Result, #10, LineEnding, [rfReplaceAll]);
end;

procedure TfHelp.FormActivate(Sender: TObject);
begin
  if FCarregado then
    Exit;
  FCarregado := True;

  wbNew.Text := 'Carregando...';
  tmrCarrega.Enabled := True;
end;

procedure TfHelp.FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  fmIndex.FormKeyUp(Sender, Key, Shift);
end;

procedure TfHelp.bsSkinButton1Click(Sender: TObject);
begin
  Close;
end;

procedure TfHelp.bsSkinButton2Click(Sender: TObject);
var
  url: string;
begin
  url := fmIndex.param.Strings.Values['help' + fIniciando.LANG];
  if (url = '') then
    Application.MessageBox(
      PChar('Não foi possível acessar a ajuda! Acesse a ajuda em ' +
        'https://louvorja.com.br!'), fmIndex.TITULO,
      MB_OK + MB_ICONINFORMATION)
  else
    OpenURL(url);
end;

procedure TfHelp.tmrCarregaTimer(Sender: TObject);
var
  url, html: string;
begin
  tmrCarrega.Enabled := False;

  url := fmIndex.param.Strings.Values['version_log'];
  if (url = '') then
  begin
    wbNew.Text := 'Não foi possível obter os dados da versão.';
    Exit;
  end;

  url := url + '?lang=' + fIniciando.LANG + '&version=' +
    fmIndex.lblVersao.Caption;
  try
    html := HttpGet(url, fmIndex.api_token, 1);
    if (Trim(html) = '') then
      wbNew.Text := 'Não foi possível obter os dados da versão.'
    else
      wbNew.Text := HtmlParaTexto(html);
  except
    wbNew.Text :=
      'Não foi possível conectar à internet para obter dados da versão!';
  end;
  wbNew.SelStart := 0;
  wbNew.SelLength := 0;
end;

end.
