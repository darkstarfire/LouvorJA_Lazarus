unit fmVideoOn;

{ Port de fmVideoOn.pas/.dfm (Delphi + WebView4Delphi/WebView2).

  O player de vídeo online usava WebView2 (Chromium/Edge), que n�o existe no
  LCL/Qt6 para Linux. Nesta porta a janela mant�e a apar�ncia (preto, com o
  painel de carregamento) e o contrato p�blico usado pelo restante do
  programa (videoID, tempoAtual, duracao, estado, reproduz/pausa/
  buscaSegundos/consultaEstado/tocando/terminou), mas sem reprodu��o real de
  v�deo: os m�todos controlam o estado local, e a barra de progresso do painel
  n�o andar at� que um player real seja integrado. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls, LCLType;

const
  //Estados do player (mesmos valores do Delphi, para compatibilidade)
  YT_ENCERRADO   = 0;
  YT_REPRODUZIDO = 1;
  YT_PAUSADO     = 2;
  YT_BUFFER      = 3;

type
  TfVideoOn = class(TForm)
    pnlLoading: TPanel;
    lblLoading: TLabel;
    procedure FormActivate(Sender: TObject);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
  private
    FEncerrando: Boolean;
  public
    videoID: string;
    id: string;

    //Estado do v�deo, alimentado pelos m�todos de controle local. Cache: quem
    //l� aqui vede o ltimo valor definido, sem consulta a navegador.
    tempoAtual: Double;
    duracao: Double;
    estado: Integer;

    procedure reproduz;
    procedure pausa;
    procedure buscaSegundos(segundos: Double);
    procedure consultaEstado;
    function tocando: Boolean;
    function terminou: Boolean;
  end;

var
  fVideoOn: TfVideoOn;

implementation

{$R *.lfm}

uses
  fmMenu, fmIniciando;

procedure TfVideoOn.FormCreate(Sender: TObject);
begin
  estado := -1; //nenhum estado at� o primeiro carregamento
  tempoAtual := 0;
  duracao := 0;
  FEncerrando := False;
end;

procedure TfVideoOn.FormActivate(Sender: TObject);
begin
  if (Trim(videoID) = '') then
    Exit;

  id := videoID;
  videoID := '';
  FEncerrando := False;

  //V�deo novo: o estado do anterior n�o vale mais
  tempoAtual := 0;
  duracao := 0;
  estado := -1;

  pnlLoading.Visible := True;
  pnlLoading.BringToFront;
  lblLoading.Caption := 'Carregando...';
end;

procedure TfVideoOn.FormClose(Sender: TObject; var aAction: TCloseAction);
begin
  FEncerrando := True;
end;

procedure TfVideoOn.FormResize(Sender: TObject);
begin
  { Sem navegador embutido: nada a redimensionar. }
end;

procedure TfVideoOn.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmIndex.FormKeyUp(Sender, Key, Shift);
end;

procedure TfVideoOn.reproduz;
begin
  estado := YT_REPRODUZIDO;
end;

procedure TfVideoOn.pausa;
begin
  estado := YT_PAUSADO;
end;

procedure TfVideoOn.buscaSegundos(segundos: Double);
begin
  if (segundos < 0) then
    segundos := 0;
  tempoAtual := segundos;
end;

procedure TfVideoOn.consultaEstado;
begin
  { Sem navegador: o estado � definido localmente por reproduz/pausa e
    lido diretamente pelos controles do painel. }
end;

function TfVideoOn.tocando: Boolean;
begin
  Result := (estado = YT_REPRODUZIDO) or (estado = YT_BUFFER);
end;

function TfVideoOn.terminou: Boolean;
begin
  Result := (estado = YT_ENCERRADO);
end;

end.
