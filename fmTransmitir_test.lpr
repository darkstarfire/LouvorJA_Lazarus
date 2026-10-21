program fmTransmitir_test;
{$mode objfpc}{$H+}

uses
  cthreads,
  Interfaces,
  Forms,
  ExtCtrls,
  SysUtils,
  qt6,
  fmTransmitir,
  dmComponentes,
  fmStubs;

type
  TAutoExit = class
    procedure OnTimer(Sender: TObject);
  end;

var
  Transmitir: TfTransmitir;

procedure TAutoExit.OnTimer(Sender: TObject);
begin
  if Sender is TTimer then
    TTimer(Sender).Enabled := False;
  Transmitir.Close;
end;

var
  AutoExit: TAutoExit;
  AutoExitTimer: TTimer;

begin
  RequireDerivedFormResource := True;
  Application.Initialize;
  // DM precisa existir antes da criacao do form: o .lfm de qrBUSCA referencia
  // DM.ADO durante o streaming (Connection = DM.ADO).
  DM := TDM.Create(nil);
  DM.ADO.DatabaseName := fmIndex.dir_dados + 'louvorja.db';
  Application.CreateForm(TfTransmitir, Transmitir);
  // Os jobs (TJob_*) e o TThreadDownloadExt acessam o form por esta variavel.
  fTransmitir := Transmitir;
  // Sobe o servidor na primeira execucao (porta 7070, token em config.ja).
  Transmitir.btServidorClick(nil);
  // Teste: encerra sozinho apos 4s (mesmo caminho do botao Fechar).
  if GetEnvironmentVariable('LOUVORJA_AUTOEXIT') <> '' then
  begin
    AutoExit := TAutoExit.Create;
    AutoExitTimer := TTimer.Create(nil);
    AutoExitTimer.Interval := 4000;
    AutoExitTimer.OnTimer := @AutoExit.OnTimer;
    AutoExitTimer.Enabled := True;
  end;
  Application.Run;
  // Teste: libera a Application antes do exit do RTL (finalization normal
  // da unit Forms faria o mesmo, mas so durante os exit handlers).
  if GetEnvironmentVariable('LOUVORJA_FREEAPP') <> '' then
  begin
    Application.Free;
    Application := nil;
  end;
  // Teste: destrói o QApplication (o LCL qt6 nunca o libera - vaza até o
  // atexit do libQt6Core, que aí processa timers/eventos restantes com o
  // estado já meio destruído e estoura no estilo breeze6).
  if GetEnvironmentVariable('LOUVORJA_DESTROYQAPP') <> '' then
    QApplication_Destroy(QApplicationH(QCoreApplication_instance()));
end.
