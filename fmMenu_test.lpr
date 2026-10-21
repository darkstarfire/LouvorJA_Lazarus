program fmMenu_test;
{$mode objfpc}{$H+}

uses
  cthreads,
  Interfaces,
  Forms,
  ExtCtrls,
  SysUtils,
  qt6,
  fmStubs,
  dmComponentes,
  fmTransmitir,
  fmMenu;

type
  TAutoExit = class
    procedure OnTimer(Sender: TObject);
  end;

procedure TAutoExit.OnTimer(Sender: TObject);
begin
  if Sender is TTimer then
    TTimer(Sender).Enabled := False;
  fmMenu.fmIndex.Close;
end;

var
  AutoExit: TAutoExit;
  AutoExitTimer: TTimer;

begin
  try
  RequireDerivedFormResource := True;
  Application.Initialize;
  // DM precisa existir antes da criacao do form: o .lfm referencia DM.*
  // durante o streaming (Connection = DM.ADO, DataSource = DM.dsX).
  DM := TDM.Create(nil);
  // fmIndex do stub (criado na initialization com os dirs do ambiente);
  // o qualificado evita ambiguidade com o fmIndex do fmMenu.
  DM.ADO.DatabaseName := fmStubs.fmIndex.dir_dados + 'louvorja.db';
  // Variavel global da unit fmMenu e preenchida pelo CreateForm.
  Application.CreateForm(TfmIndex, fmMenu.fmIndex);
  // Teste: o fIniciando (ainda nao portado) faz configuracao inicial e o
  // fade-in do form; aqui apenas deixamos a janela visivel para inspecao.
  fmMenu.fmIndex.AlphaBlendValue := 255;
  fmMenu.fmIndex.bsRibbon1.Visible := True;
  fmMenu.fmIndex.Show;
  // Teste: encerra sozinho apos 4s.
  if GetEnvironmentVariable('LOUVORJA_AUTOEXIT') <> '' then
  begin
    AutoExit := TAutoExit.Create;
    AutoExitTimer := TTimer.Create(nil);
    AutoExitTimer.Interval := 4000;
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
  except
    on E: Exception do
    begin
      WriteLn(StdErr, 'UNHANDLED: ', E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
