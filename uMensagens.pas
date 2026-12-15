unit uMensagens;

{$mode objfpc}{$H+}

{ Perguntas Sim/Nao em portugues. O MessageBox nativo do Qt6 mostra
  Yes/No do sistema (locale C/en); QuestionDlg aceita caption propria. }

interface

uses
  Forms;

function PerguntaSimNao(const aMsg, aTitulo: string): Boolean;

{ Sim/Não/Cancelar (MessageBox MB_YESNOCANCEL do Delphi): devolve mrYes,
  mrNo ou mrCancel. Fechar a caixa vale como Cancelar. }
function PerguntaSimNaoCancelar(const aMsg, aTitulo: string): TModalResult;

{ Arquivos em falta de uma musica: devolve mrAll (Verificar tudo), mrYes
  (Baixar esta) ou mrNo (Nao baixar). Esc e fechar a caixa valem como Não
  baixar. Os rotulos vem prontos (traduzidos) de quem chama. }
function PerguntaArquivosFalta(const aMsg, aTitulo, aTudo, aEsta,
  aNao: string): TModalResult;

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

function PerguntaSimNaoCancelar(const aMsg, aTitulo: string): TModalResult;
begin
  { Harness automatizado: segue sem salvar (Sim abriria o dialogo de
    salvar, que nao tem resposta automatica). }
  if GetEnvironmentVariable('LOUVORJA_AUTO_YES') = '1' then
  begin
    Result := mrNo;
    Exit;
  end;
  Result := QuestionDlg(aTitulo, aMsg, mtConfirmation,
    [mrYes, 'Sim', 'isdefault', mrNo, 'Não', mrCancel, 'Cancelar', 'iscancel'], 0);
  if (Result <> mrYes) and (Result <> mrNo) then
    Result := mrCancel;
end;

function PerguntaArquivosFalta(const aMsg, aTitulo, aTudo, aEsta,
  aNao: string): TModalResult;
begin
  { Harness automatizado: baixa, como o Sim da pergunta antiga. }
  if GetEnvironmentVariable('LOUVORJA_AUTO_YES') = '1' then
  begin
    Result := mrYes;
    Exit;
  end;
  Result := QuestionDlg(aTitulo, aMsg, mtWarning,
    [mrAll, aTudo, 'isdefault', mrYes, aEsta, mrNo, aNao, 'iscancel'], 0);
  if (Result <> mrAll) and (Result <> mrYes) then
    Result := mrNo;
end;

end.
