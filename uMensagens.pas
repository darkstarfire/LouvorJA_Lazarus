unit uMensagens;

{$mode objfpc}{$H+}

{ Perguntas Sim/Nao em portugues. O MessageBox nativo do Qt6 mostra
  Yes/No do sistema (locale C/en); QuestionDlg aceita caption propria. }

interface

function PerguntaSimNao(const aMsg, aTitulo: string): Boolean;

implementation

uses
  SysUtils, Dialogs, Controls;

function PerguntaSimNao(const aMsg, aTitulo: string): Boolean;
begin
  { Harness de run automatizado: responde Sim sem abrir dialogo. }
  if GetEnvironmentVariable('LOUVORJA_AUTO_YES') = '1' then
  begin
    Result := True;
    Exit;
  end;
  Result := QuestionDlg(aTitulo, aMsg, mtConfirmation,
    [mrYes, 'Sim', 'isdefault', mrNo, 'Não'], 0) = mrYes;
end;

end.
