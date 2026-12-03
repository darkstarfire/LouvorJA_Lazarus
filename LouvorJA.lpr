program LouvorJA;
{$mode objfpc}{$H+}

uses
  cthreads,
  Interfaces,
  Forms,
  ExtCtrls,
  Controls,
  SysUtils,
  LResources,
  qt6,
  uInstanciaUnica,
  fmStubs,
  dmComponentes,
  fmTransmitir,
  fmMenu,
  fmIniciando,
  fmFontes,
  uTraducaoLCL;



// Tema fixo (teste): LOUVORJA_TEMA=fixo usa o estilo Fusion e uma paleta clara
// propria, independente do tema do desktop (ex.: Breeze Dark). Sem a variavel,
// o app segue o tema do sistema como antes.
procedure AplicaPaleta(escuro: Boolean);
var
  ws: WideString;
  st: QStyleH;
  pal: QPaletteH;
  c: TQColor;

  function Cor(r, g, b: Word): TQColor;
  begin
    Result.ColorSpec := 1;      // Qt::Rgb
    Result.Alpha := $FFFF;
    Result.r := r * 257;
    Result.g := g * 257;
    Result.b := b * 257;
    Result.Pad := 0;
  end;

  procedure Define(role: QPaletteColorRole; r, g, b: Word);
  begin
    c := Cor(r, g, b);
    QPalette_setColor(pal, role, @c);
  end;

begin
  ws := 'Fusion';
  st := QStyleFactory_create(@ws);
  if st <> nil then
    QApplication_setStyle(st);

  pal := QPalette_Create();
  if escuro then
  begin
    { paleta escura parecida com a do Breeze Dark (teste) }
    Define(0, 239, 240, 241);    // WindowText
    Define(1, 49, 54, 59);       // Button
    Define(2, 70, 75, 80);       // Light
    Define(4, 20, 22, 24);       // Dark
    Define(5, 40, 44, 48);       // Mid
    Define(6, 239, 240, 241);    // Text
    Define(8, 239, 240, 241);    // ButtonText
    Define(9, 35, 38, 41);       // Base
    Define(10, 49, 54, 59);      // Window
    Define(12, 61, 174, 233);    // Highlight
    Define(13, 0, 0, 0);         // HighlightedText
    Define(16, 42, 46, 50);      // AlternateBase
    Define(18, 49, 54, 59);      // ToolTipBase
    Define(19, 239, 240, 241);   // ToolTipText
  end
  else
  begin
    Define(0, 0, 0, 0);          // WindowText
    Define(1, 240, 240, 240);    // Button
    Define(2, 255, 255, 255);    // Light
    Define(4, 160, 160, 160);    // Dark
    Define(5, 176, 176, 176);    // Mid
    Define(6, 0, 0, 0);          // Text
    Define(8, 0, 0, 0);          // ButtonText
    Define(9, 255, 255, 255);    // Base
    Define(10, 240, 240, 240);   // Window
    Define(12, 43, 87, 154);     // Highlight (azul do app)
    Define(13, 255, 255, 255);   // HighlightedText
    Define(16, 245, 245, 245);   // AlternateBase
    Define(18, 255, 255, 225);   // ToolTipBase
    Define(19, 0, 0, 0);         // ToolTipText
  end;
  QApplication_setPalette(pal, nil);
end;

type
  TAutoExit = class
    FaseBass: Integer;
    FaseMusica: Integer;
    procedure OnTabTimer(Sender: TObject);
    procedure OnAlturaTimer(Sender: TObject);
    procedure OnTimer(Sender: TObject);
    procedure OnSmokeBassTimer(Sender: TObject);
    procedure OnSmokeMusicaTimer(Sender: TObject);
    procedure OnException(Sender: TObject; E: Exception);
    procedure OnFocoMudou(Sender: TObject);
  end;

procedure TAutoExit.OnTimer(Sender: TObject);
begin
  if Sender is TTimer then
    TTimer(Sender).Enabled := False;
  // O arranque real esconde o fIniciando e mostra o fmIndex; fechar o
  // fmIndex nao encerra o app (o MainForm continua sendo o fIniciando),
  // entao o teste termina o loop direto.
  Application.Terminate;
end;

// LOUVORJA_SMOKE_BASS=<arquivo>: valida o audio de ponta a ponta no app real.
// Fase 1 chama playerBass (mesmo caminho do .opus em abrirArquivo); fase 2
// confere se o tmrPlayer foi ligado, que so acontece quando BASS_Init +
// StreamCreateFile + ChannelPlay deram certo. Fases 3 e 4 fazem o mesmo com
// o TMediaPlayer sobre BASS (uMediaPlayer), usado pelo player de arquivo.
procedure TAutoExit.OnSmokeBassTimer(Sender: TObject);
var
  T: TTimer;
  arq: string;
begin
  T := TTimer(Sender);
  T.Enabled := False;
  Inc(FaseBass);
  arq := GetEnvironmentVariable('LOUVORJA_SMOKE_BASS');
  if FaseBass = 1 then
  begin
    // fmIndex nasce no arranque do fIniciando: se ainda nao existe, reagenda
    if fmIndex = nil then
    begin
      Dec(FaseBass);
      T.Enabled := True;
      Exit;
    end;
    fmIndex.playerBass(arq);
    T.Interval := 1200;
    T.Enabled := True;
    Exit;
  end;
  if FaseBass = 2 then
  begin
    if not ((fmIndex <> nil) and DM.tmrPlayer.Enabled) then
    begin
      WriteLn(StdErr, 'SMOKE_BASS FAIL (playerBass)');
      Flush(StdErr);
      ExitCode := 1;
      Application.Terminate;
      Exit;
    end;
    fmIndex.fechaPlayerBass;
    DM.tmrPlayer.Enabled := False;
    // TMediaPlayer sobre BASS: mesmo contrato do VCL (abre, toca, mede)
    try
      fmIndex.MediaPlayer1.FileName := arq;
      fmIndex.MediaPlayer1.Open;
      fmIndex.MediaPlayer1.Play;
    except
      on E: Exception do
      begin
        WriteLn(StdErr, 'SMOKE_BASS FAIL (MediaPlayer1): ', E.ClassName, ': ',
          E.Message);
        Flush(StdErr);
        ExitCode := 1;
        Application.Terminate;
        Exit;
      end;
    end;
    T.Interval := 1000;
    T.Enabled := True;
    Exit;
  end;
  // Fase 3: stream aberto, tocando e avancando (tudo em ms, como no VCL)
  if (fmIndex <> nil) and (fmIndex.MediaPlayer1.DeviceID <> 0) and
     (fmIndex.MediaPlayer1.Length > 0) and (fmIndex.MediaPlayer1.Position > 0)
  then
  begin
    WriteLn('SMOKE_BASS OK (BASS=', fmIndex.MediaPlayer1.Length, 'ms pos=',
      fmIndex.MediaPlayer1.Position, 'ms)');
    Flush(Output);
    fmIndex.MediaPlayer1.Close;
    ExitCode := 0;
  end
  else
  begin
    WriteLn(StdErr, 'SMOKE_BASS FAIL (MediaPlayer1 pos/length)');
    Flush(StdErr);
    ExitCode := 1;
  end;
  Application.Terminate;
end;

// LOUVORJA_SMOKE_MUSICA=<ID>: abre a apresentacao da musica <ID> pelo mesmo
// caminho da busca (abreLetraMusica: operador, retorno e janela de musica),
// para inspecionar a projecao/multi-monitor com captura de tela.
procedure TAutoExit.OnSmokeMusicaTimer(Sender: TObject);
var
  T: TTimer;
  id: Integer;
  c2: Integer;
begin
  T := TTimer(Sender);
  T.Enabled := False;
  if fmIndex = nil then
  begin
    T.Enabled := True;
    Exit;
  end;
  { Fase 1: primeira musica (LOUVORJA_SMOKE_MUSICA). Fase 2 (opcional):
    segunda musica (LOUVORJA_SMOKE_MUSICA2), 8 s depois. }
  if FaseMusica = 0 then
  begin
    Val(GetEnvironmentVariable('LOUVORJA_SMOKE_MUSICA'), id, c2);
    if c2 <> 0 then Exit;
    FaseMusica := 1;
    fmIndex.abreLetraMusica('BD', '', id, True);
    if GetEnvironmentVariable('LOUVORJA_SMOKE_MUSICA2') <> '' then
    begin
      T.Interval := 8000;
      T.Enabled := True;
    end;
    Exit;
  end;
  if FaseMusica = 1 then
  begin
    FaseMusica := 2;
    Val(GetEnvironmentVariable('LOUVORJA_SMOKE_MUSICA2'), id, c2);
    if c2 = 0 then fmIndex.abreLetraMusica('BD', '', id, True);
  end;
end;

{ DIAG temporario (LOUVORJA_DIAG_ALTURA=1): alturas da area de formatacao. }
procedure TAutoExit.OnAlturaTimer(Sender: TObject);
  procedure Lin(n: string; c: TControl);
  begin
    WriteLn(StdErr, 'ALTURA ', n, ' top=', c.Top, ' h=', c.Height, ' w=', c.Width,
      ' vis=', c.Visible, ' parent=', c.Parent.Name, ' ph=', c.Parent.Height);
  end;
begin
  TTimer(Sender).Enabled := False;
  if fmIndex = nil then Exit;
  Lin('bsFormatSlPerso', fmIndex.bsFormatSlPerso);
  Lin('ckSlideTxtFormatPerso', fmIndex.ckSlideTxtFormatPerso);
  Lin('bsFormatSlidePerso', fmIndex.bsFormatSlidePerso);
  Lin('bsFormatSlImgPerso', fmIndex.bsFormatSlImgPerso);
  Lin('bsFormatSlideImgPerso', fmIndex.bsFormatSlideImgPerso);
  Lin('ampOpcoes', fmIndex.ampOpcoes);
  Flush(StdErr);
end;

{ Teste: LOUVORJA_TAB=biblia|buscabiblica abre a aba correspondente do menu. }
var
  TabIdxTeste: Integer = -1;

procedure TAutoExit.OnTabTimer(Sender: TObject);
var
  T: TTimer;
  lista, nome: string;
  i, j, k: Integer;
begin
  T := TTimer(Sender);
  T.Enabled := False;
  if fmIndex = nil then
  begin
    T.Enabled := True;
    Exit;
  end;
  if GetEnvironmentVariable('LOUVORJA_TAB') = 'biblia' then
    fmIndex.abrePagina(fmIndex.tsBiblia)
  else if GetEnvironmentVariable('LOUVORJA_TAB') = 'buscabiblica' then
    fmIndex.abrePagina(fmIndex.tsBuscaBiblica)
  else if GetEnvironmentVariable('LOUVORJA_TAB') = 'ja' then
    fmIndex.abrePagina(fmIndex.tsJA)
  else if GetEnvironmentVariable('LOUVORJA_TAB') <> '' then
  begin
    { TESTE: abre uma lista de abas (LOUVORJA_TAB=ja,div,dox,inf,lit,per,hin,bus) com 5 s entre elas }
    if TabIdxTeste < 0 then TabIdxTeste := 0;
    lista := GetEnvironmentVariable('LOUVORJA_TAB');
    k := 0; i := 1;
    while i <= Length(lista) do
    begin
      j := i;
      while (j <= Length(lista)) and (lista[j] <> ',') do Inc(j);
      if k = TabIdxTeste then
      begin
        nome := Copy(lista, i, j - i);
        if nome = 'ja' then fmIndex.abrePagina(fmIndex.tsJA)
        else if nome = 'div' then fmIndex.abrePagina(fmIndex.tsDiversas)
        else if nome = 'dox' then fmIndex.abrePagina(fmIndex.tsDoxologia)
        else if nome = 'inf' then fmIndex.abrePagina(fmIndex.tsMusicasInfantis)
        else if nome = 'lit' then fmIndex.abrePagina(fmIndex.tsLiturgia)
        else if nome = 'per' then fmIndex.abrePagina(fmIndex.tsPersonalizadas)
        else if nome = 'hin' then fmIndex.abrePagina(fmIndex.tsHinario)
        else if nome = 'bus' then fmIndex.abrePagina(fmIndex.tsBuscaMusica)
        else if nome = 'onl' then fmIndex.abrePagina(fmIndex.tsColetaneasOnline)
        else if nome = 'onlp' then fmIndex.abrePagina(fmIndex.tsColetaneasOnlinePerso);
        Inc(TabIdxTeste);
        if i <= Length(lista) then
        begin
          T.Interval := 5000;
          T.Enabled := True;
        end;
        Exit;
      end;
      Inc(k);
      i := j + 1;
    end;
  end
end;

{ DIAG temporario (LOUVORJA_DIAG_FOCO=1): registra cada troca de janela ativa. }
procedure TAutoExit.OnFocoMudou(Sender: TObject);
var
  nome: string;
begin
  if GetEnvironmentVariable('LOUVORJA_DIAG_FOCO') <> '1' then Exit;
  if Screen.ActiveForm <> nil then nome := Screen.ActiveForm.Name + ' cap=' + Copy(Screen.ActiveForm.Caption, 1, 30)
  else nome := '(nenhuma)';
  WriteLn(StdErr, 'FOCO ', FormatDateTime('hh:nn:ss.zzz', Now), ' ativo=', nome);
  Flush(StdErr);
end;

procedure TAutoExit.OnException(Sender: TObject; E: Exception);
begin
  // Excecoes fora do try/except principal (ex.: dentro do OnTimer do
  // arranque) viram dialogo no Qt6 e travam o teste.
  WriteLn(StdErr, 'EXCEPTION: ', E.ClassName, ': ', E.Message);
  Flush(StdErr);
  DumpExceptionBackTrace(StdErr);
  ExitCode := 1;
end;

var
  AutoExit: TAutoExit;
  AutoExitTimer: TTimer;
  SmokeBassTimer: TTimer;
  SmokeMusicaTimer: TTimer;
  TabTimer: TTimer;
  AlturaTimer: TTimer;
  ms, c: Integer;

begin
  try
  RequireDerivedFormResource := True;
  { Icone da janela/taskbar: a LCL carrega o recurso MAINICON em
    TApplication.Initialize (application.inc: 'if LazarusResources.Find
    ('MAINICON') <> nil then Icon.LoadFromLazarusResource'), que dispara
    IconChanged -> Widgetset.AppSetIcon -> QApplication_setWindowIcon. Sem
    isto o Linux ficava sem icone na taskbar (o Delphi pegava do recurso
    VERSIONINFO/icone do .exe, cf. LouvorJA.dproj Icon_MainIcon=
    LouvorJA_Icon3.ico). O .lrs e gerado por lazres a partir de mainicon.ico,
    copia byte a byte do LouvorJA_Icon3.ico (16/32/64px, 32bpp). }
  {$I mainicon.lrs}
  { Dialogos em PT-BR em qualquer locale: catalogo pt_BR do LCL embutido
    (lclstrconsts_ptbr.lrs) + botoes/titulos fixos; ver uTraducaoLCL. }
  {$I lclstrconsts_ptbr.lrs}
  TraduzLCL;
  Application.Initialize;
  { textos desenhados pelo proprio Qt (dialogos de arquivo/cor etc.) }
  InstalaTraducaoQt;
  { fontes embutidas (pasta fontes/): antes de qualquer lista de fontes }
  CarregaFontesEmbutidas;
  { tema fixo por padrao; LOUVORJA_TEMA=sistema usa o tema do desktop;
    LOUVORJA_TEMA=escuro simula uma paleta escura (teste) }
  if GetEnvironmentVariable('LOUVORJA_TEMA') = 'sistema' then
    // segue o tema do sistema
  else if GetEnvironmentVariable('LOUVORJA_TEMA') = 'escuro' then
    AplicaPaleta(True)
  else
    AplicaPaleta(False);
  AutoExit := TAutoExit.Create;
  Screen.OnActiveFormChange := @AutoExit.OnFocoMudou;
  Application.OnException := @AutoExit.OnException;
  // Mesma ordem do LouvorJA.dpr (DM, arranque e o resto criado pelo proprio
  // fIniciando). O TfPlayer do .dpr e stub no port: o fmMenu o cria sob
  // demanda via fIniciando.AppCreateForm.
  if IniciaInstanciaUnica then
  try
    Application.CreateForm(TDM, DM);
    Application.CreateForm(TfIniciando, fIniciando);
    // Teste: encerra sozinho apos 4s (LOUVORJA_AUTOEXIT_MS sobrepoe).
    if GetEnvironmentVariable('LOUVORJA_AUTOEXIT') <> '' then
    begin
      AutoExitTimer := TTimer.Create(nil);
      ms := 4000;
      Val(GetEnvironmentVariable('LOUVORJA_AUTOEXIT_MS'), ms, c);
      if c <> 0 then ms := 4000;
      AutoExitTimer.Interval := ms;
      AutoExitTimer.OnTimer := @AutoExit.OnTimer;
      AutoExitTimer.Enabled := True;
    end;
    // Smoke test do player interno (BASS): dispara depois do arranque, quando
    // o fmIndex ja existe.
    if GetEnvironmentVariable('LOUVORJA_SMOKE_BASS') <> '' then
    begin
      SmokeBassTimer := TTimer.Create(nil);
      SmokeBassTimer.Interval := 2500;
      SmokeBassTimer.OnTimer := @AutoExit.OnSmokeBassTimer;
      SmokeBassTimer.Enabled := True;
    end;
    if GetEnvironmentVariable('LOUVORJA_DIAG_ALTURA') = '1' then
    begin
      AlturaTimer := TTimer.Create(nil);
      AlturaTimer.Interval := 10000;
      AlturaTimer.OnTimer := @AutoExit.OnAlturaTimer;
      AlturaTimer.Enabled := True;
    end;
    if GetEnvironmentVariable('LOUVORJA_TAB') <> '' then
    begin
      TabTimer := TTimer.Create(nil);
      TabTimer.Interval := 4000;
      TabTimer.OnTimer := @AutoExit.OnTabTimer;
      TabTimer.Enabled := True;
    end;
    if GetEnvironmentVariable('LOUVORJA_SMOKE_MUSICA') <> '' then
    begin
      SmokeMusicaTimer := TTimer.Create(nil);
      SmokeMusicaTimer.Interval := 3000;
      SmokeMusicaTimer.OnTimer := @AutoExit.OnSmokeMusicaTimer;
      SmokeMusicaTimer.Enabled := True;
    end;
    Application.Run;
    WriteLn('after run, ExitCode=', ExitCode);
    if GetEnvironmentVariable('LOUVORJA_FREEAPP') <> '' then
    begin
      Application.Free;
      Application := nil;
    end;
    if GetEnvironmentVariable('LOUVORJA_DESTROYQAPP') <> '' then
      QApplication_Destroy(QApplicationH(QCoreApplication_instance()));
  finally
    LiberaInstanciaUnica;
  end;
  except
    on E: Exception do
    begin
      ExitCode := 1;
      DumpExceptionBackTrace(StdErr);
    end;
  end;
end.
