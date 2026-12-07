unit fmIdentificaMonitores;

{ Port de fmIdentificaMonitores.pas/.dfm (Delphi).

  Janela flutuante (BorderStyle=bsNone, fundo preto) que exibe o numero
  e as dimensoes de cada monitor, usada para identificar os monitores
  disponiveis em ambiente multi-monitor. Fecha sozinha apos 5 segundos.

  Mapeamentos Delphi -> LCL:
  - Vcl.Forms -> Forms (LCL)
  - Vcl.StdCtrls -> StdCtrls
  - Vcl.ExtCtrls -> ExtCtrls
  - clBlack/clWhite -> clBlack/clWhite (LCL)
  - taCenter -> taCenter
  - alClient/alBottom -> alClient/alBottom
}

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls;

type
  TfIdentificaMonitores = class(TForm)
    rotulo: TLabel;
    Timer1: TTimer;
    detalhes: TLabel;
    procedure Timer1Timer(Sender: TObject);
  protected
    procedure DoClose(var CloseAction: TCloseAction); override;
  private
    { Private declarations }
  public
    { Public declarations }
  end;

var
  fIdentificaMonitores: TfIdentificaMonitores;

implementation

{$R *.lfm}

procedure TfIdentificaMonitores.Timer1Timer(Sender: TObject);
begin
  Timer1.Enabled := False;
  Close;
end;

{ Cada clique em "Identificar Monitores" cria uma janela por monitor (dona: a
  tela principal). O Close padrao so escondia: a janela e o timer continuavam
  vivos ate fechar o programa. Agora ela se libera ao fechar, pelo timer ou
  pelo usuario. }
procedure TfIdentificaMonitores.DoClose(var CloseAction: TCloseAction);
begin
  inherited DoClose(CloseAction);
  CloseAction := caFree;
end;

end.
