unit uBaixaCatalogo;

{ Download do catalogo dos Videos On-line (canais, listas de reproducao,
  videos) em segundo plano.

  A thread so baixa o texto da API (comandos SQL separados por "|"). Os
  comandos sao aplicados na thread principal (fmMenu.CatalogoBaixado), onde
  fica a conexao SQLite: a conexao nao e compartilhada entre threads.

  Ao terminar, a thread chama AoConcluir pela fila de mensagens do programa
  (Application.QueueAsyncCall, que pode ser usada de outra thread), com a
  propria thread em Data. Se a thread for cancelada (Terminate), nao chama. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms;

type
  TBaixaCatalogo = class(TThread)
  private
    FUrl: string;
    FUrlAlternativa: string;
    FToken: string;
    FAoConcluir: TDataEvent;
  protected
    procedure Execute; override;
  public
    Tipo: string;      //canais, playlists, videos ou tudo
    Id: string;        //canal ou lista de reproducao
    Ok: Boolean;
    Resposta: string;
    Erro: string;
    { aUrl: endereco normal; aUrlAlternativa: tentado se o primeiro falhar
      (no Delphi: o mesmo endereco por http, para firewall/antivirus) }
    constructor Create(const aTipo, aId, aUrl, aUrlAlternativa, aToken: string;
      aAoConcluir: TDataEvent);
  end;

implementation

uses
  uHttpClient;

constructor TBaixaCatalogo.Create(const aTipo, aId, aUrl, aUrlAlternativa,
  aToken: string; aAoConcluir: TDataEvent);
begin
  Tipo := aTipo;
  Id := aId;
  FUrl := aUrl;
  FUrlAlternativa := aUrlAlternativa;
  FToken := aToken;
  FAoConcluir := aAoConcluir;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TBaixaCatalogo.Execute;
begin
  Ok := False;
  try
    Resposta := HttpGet(FUrl, FToken, 1);
    Ok := True;
  except
    on E: Exception do
    begin
      Erro := E.Message;
      if (not Terminated) and (FUrlAlternativa <> '') then
      try
        Resposta := HttpGet(FUrlAlternativa, FToken, 1);
        Ok := True;
        Erro := '';
      except
        on E2: Exception do
          Erro := E2.Message;
      end;
    end;
  end;

  if (not Terminated) and Assigned(FAoConcluir) then
    Application.QueueAsyncCall(FAoConcluir, PtrInt(Self));
end;

end.
