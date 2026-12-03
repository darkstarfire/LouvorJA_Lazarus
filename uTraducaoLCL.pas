unit uTraducaoLCL;

{ Dialogos sempre em portugues (PT-BR), em qualquer locale do sistema.

  No LCL, Application.MessageBox -> DefaultMessageBox -> MessageDlg ->
  WidgetSet.PromptUser: o TITULO padrao vem de rsMtWarning/rsMtError/
  rsMtInformation/rsMtConfirmation e o texto dos BOTOES de GetButtonCaption
  (rsMbYes, rsMbNo, rsMbCancel...), todos resourcestrings de LCLStrConsts
  que vem em ingles. MessageDlg, QuestionDlg, ShowMessage, InputBox/
  InputQuery e os titulos padrao dos dialogos de arquivo usam as mesmas
  constantes. O projeto nunca as traduzia: so o PerguntaSimNao escapava,
  por passar 'Sim'/'Nao' explicitos.

  TraduzLCL (chamado no .lpr antes de qualquer dialogo):
  1. traduz TODO o LCLStrConsts com o lclstrconsts.pt_BR.po oficial do
     Lazarus, EMBUTIDO no executavel (lclstrconsts_ptbr.lrs, gerado por
     lazres a partir de languages/lclstrconsts.pt_BR.po) - nao depende de
     arquivo ao lado do binario nem do locale (LANG/LC_MESSAGES);
  2. sobrepoe, por SetUnitResourceStrings, os botoes e titulos dos dialogos
     com os textos do LouvorJA - fallback garantido mesmo que o .po falhe.

  InstalaTraducaoQt (chamado depois de Application.Initialize): o que o
  proprio Qt desenha (botoes e rotulos internos do QFileDialog/QColorDialog,
  menu de contexto dos campos de texto) vem do catalogo do Qt, nao do LCL.
  Carrega qtbase_pt_BR.qm se existir (pasta translations/ ao lado do
  executavel, AppImage ou Qt do sistema); se nao achar, segue sem ele. }

{$mode objfpc}{$H+}

interface

procedure TraduzLCL;
procedure InstalaTraducaoQt;

implementation

uses
  Classes, SysUtils, LResources, Translations, LCLStrConsts
  {$IFNDEF MSWINDOWS}, qt6{$ENDIF};

const
  { Botoes e titulos dos dialogos (nome do resourcestring em minusculas). }
  TEXTOS: array[0..22] of array[0..1] of string = (
    ('rsmbyes',            '&Sim'),
    ('rsmbno',             '&Não'),
    ('rsmbok',             'OK'),
    ('rsmbcancel',         'Cancelar'),
    ('rsmbabort',          '&Anular'),
    ('rsmbretry',          '&Repetir'),
    ('rsmbignore',         '&Ignorar'),
    ('rsmball',            '&Todos'),
    ('rsmbnotoall',        'Não para todos'),
    ('rsmbyestoall',       'Sim para todos'),
    ('rsmbhelp',           'Ajuda'),
    ('rsmbclose',          'Fechar'),
    ('rsmbopen',           '&Abrir'),
    ('rsmbsave',           '&Salvar'),
    ('rsmbunlock',         '&Desbloquear'),
    ('rsmtwarning',        'Aviso'),
    ('rsmterror',          'Erro'),
    ('rsmtinformation',    'Informação'),
    ('rsmtconfirmation',   'Confirmação'),
    ('rsmtauthentication', 'Autenticação'),
    ('rsmtcustom',         'Personalizado'),
    ('rsfdopenfile',       'Abrir arquivo'),
    ('rsfdfilesaveas',     'Salvar arquivo como')
  );

{ Iterador de SetUnitResourceStrings: devolve o texto PT-BR dos nomes da
  tabela; '' mantem o valor atual (ja traduzido pelo .po). }
function SobrepoeTexto(Name, Value: AnsiString; Hash: Longint;
  arg: Pointer): AnsiString;
var
  chave: string;
  p, i: Integer;
begin
  Result := '';
  chave := LowerCase(Name);
  p := LastDelimiter('.', chave);
  if p > 0 then
    chave := Copy(chave, p + 1, MaxInt);
  for i := Low(TEXTOS) to High(TEXTOS) do
    if TEXTOS[i][0] = chave then
      Exit(TEXTOS[i][1]);
end;

procedure TraduzLCL;
var
  res: TLResource;
  ss: TStringStream;
  po: TPOFile;
begin
  { 1. catalogo completo embutido }
  res := LazarusResources.Find('LCLSTRCONSTS_PTBR');
  if res <> nil then
  try
    ss := TStringStream.Create(res.Value);
    try
      po := TPOFile.Create(ss, False);
      try
        TranslateUnitResourceStrings('LCLStrConsts', po);
      finally
        po.Free;
      end;
    finally
      ss.Free;
    end;
  except
    { segue para o fallback abaixo }
  end;

  { 2. botoes/titulos dos dialogos: sempre, por cima do .po }
  SetUnitResourceStrings('LCLStrConsts', @SobrepoeTexto, nil);
end;

procedure InstalaTraducaoQt;
{$IFNDEF MSWINDOWS}
var
  dirs: array of string;
  tr: QTranslatorH;
  arq, dir: WideString;
  appimg: string;
  i: Integer;
{$ENDIF}
begin
  {$IFNDEF MSWINDOWS}
  appimg := GetEnvironmentVariable('APPDIR');
  SetLength(dirs, 0);
  { ao lado do executavel (pacote/AppImage com a pasta translations/) }
  Insert(ExtractFilePath(ParamStr(0)) + 'translations', dirs, Length(dirs));
  if appimg <> '' then
  begin
    Insert(IncludeTrailingPathDelimiter(appimg) + 'usr/share/qt6/translations', dirs, Length(dirs));
    Insert(IncludeTrailingPathDelimiter(appimg) + 'usr/translations', dirs, Length(dirs));
  end;
  { Qt do sistema (caminhos usuais das distribuicoes) }
  Insert('/usr/share/qt6/translations', dirs, Length(dirs));
  Insert('/usr/lib64/qt6/translations', dirs, Length(dirs));
  Insert('/usr/lib/qt6/translations', dirs, Length(dirs));
  Insert('/usr/lib/x86_64-linux-gnu/qt6/translations', dirs, Length(dirs));

  for i := 0 to High(dirs) do
    if FileExists(IncludeTrailingPathDelimiter(dirs[i]) + 'qtbase_pt_BR.qm') then
    begin
      tr := QTranslator_Create(nil);
      arq := 'qtbase_pt_BR';
      dir := UTF8Decode(dirs[i]);
      if QTranslator_load(tr, @arq, @dir) then
        QCoreApplication_installTranslator(tr)
      else
        QTranslator_Destroy(tr);
      Exit;
    end;
  {$ENDIF}
end;

end.
