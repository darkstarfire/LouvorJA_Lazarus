program fmMenu_test;
{$mode objfpc}{$H+}

uses
  cthreads,
  Interfaces,
  Forms,
  ExtCtrls,
  SysUtils,
  LResources,
  qt6,
  uInstanciaUnica,
  fmStubs,
  dmComponentes,
  fmTransmitir,
  fmMenu,
  fmIniciando;

type
  TAutoExit = class
    procedure OnTimer(Sender: TObject);
    procedure OnException(Sender: TObject; E: Exception);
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
  Application.Initialize;
  AutoExit := TAutoExit.Create;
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
