unit fmPlayer;

{ Port de fmPlayer.pas/.dfm (Delphi + Vcl.MPlayer/MCI).

  O player de arquivo local exibe o video num TPanel (Display do MediaPlayer1)
  preservando a proporcao original. No port o MediaPlayer1 e o uMediaPlayer
  implementado sobre o BASS: audio (mp3 etc) reproduz de verdade; video nao tem
  decoder no player interno, entao o Open falha, o fmMenu classifica o erro e
  cai no player externo. O form mantem o painel preto e expoe o Panel1 para
  que fmMenu.player defina MediaPlayer1.Display := fPlayer.Panel1.
  ajustaProporcao continua no-op (sem video interno a ajustar). }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, ExtCtrls, LCLType;

type
  TfPlayer = class(TForm)
    Panel1: TPanel;
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormResize(Sender: TObject);
  private
    //Fade por timer: o fade em laco (Sleep na thread da interface) travava
    //o programa ~250 ms ao abrir e ao fechar, e no Qt a janela nem chegava a
    //mostrar os passos intermediarios
    FTmrFade: TTimer;
    FFadeDe, FFadeAlvo: Integer;
    FFadeInicio: QWord;
    procedure TmrFadeTimer(Sender: TObject);
    procedure IniciaFade(alvo: Integer);
    function FadeLigado: Boolean;
    procedure CreateParams(var Params: TCreateParams); override;
  public
    procedure ajustaProporcao;
    //Antes de mostrar: invisivel e sem fade pendente
    procedure Prepara;
    //Depois que o arquivo abriu: aparece (com fade, se ligado)
    procedure Aparece;
  end;

var
  fPlayer: TfPlayer;

implementation

{$R *.lfm}

uses
  fmMenu, dmComponentes, uMediaPlayer;

procedure TfPlayer.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  Params.WndParent := 0;
end;

function TfPlayer.FadeLigado: Boolean;
begin
  Result := fmIndex.ckFadeForm.Checked and (fade_ms > 0);
end;

procedure TfPlayer.IniciaFade(alvo: Integer);
begin
  if FTmrFade = nil then
  begin
    FTmrFade := TTimer.Create(Self);
    FTmrFade.Enabled := False;
    FTmrFade.Interval := 15;
    FTmrFade.OnTimer := @TmrFadeTimer;
  end;
  FFadeDe := AlphaBlendValue;
  FFadeAlvo := alvo;
  FFadeInicio := GetTickCount64;
  FTmrFade.Enabled := True;
end;

procedure TfPlayer.TmrFadeTimer(Sender: TObject);
var
  decorrido: QWord;
  valor: Integer;
begin
  decorrido := GetTickCount64 - FFadeInicio;
  if decorrido >= QWord(fade_ms) then
    valor := FFadeAlvo
  else
    valor := FFadeDe + Round((FFadeAlvo - FFadeDe) * decorrido / fade_ms);
  AlphaBlendValue := valor;
  if valor = FFadeAlvo then
  begin
    FTmrFade.Enabled := False;
    //Fim do fade de saida: so agora a janela some
    if FFadeAlvo = 0 then
      Hide;
  end;
end;

procedure TfPlayer.Prepara;
begin
  if FTmrFade <> nil then
    FTmrFade.Enabled := False;
  AlphaBlend := True;
  AlphaBlendValue := 0;
end;

procedure TfPlayer.Aparece;
begin
  if FadeLigado then
    IniciaFade(255)
  else
  begin
    if FTmrFade <> nil then
      FTmrFade.Enabled := False;
    AlphaBlendValue := 255;
  end;
end;

procedure TfPlayer.FormClose(Sender: TObject; var aAction: TCloseAction);
begin

  //Stop exige o device aberto; sem a guarda ele levanta exceção sempre que
  //o Open falhou antes (o stub uMediaPlayer n�o levanta, mas guarda-se a
  //seguran�a do Delphi)
  if (fmIndex.MediaPlayer1.DeviceID <> 0) then
    fmIndex.MediaPlayer1.Stop;
  fmIndex.MediaPlayer1.Close;
  fmIndex.MediaPlayer1.FileName := '';
  fmIndex.pnlPlayer.Visible := False;
  fmIndex.lblPlayer.Caption := '';
  DM.tmrPlayer.Enabled := False;
  fmIndex.pbPlayer.Position := 0;

  //Fade de saida sem travar: a janela continua na tela ate o fade acabar
  //(TmrFadeTimer esconde). Ainda invisivel (o arquivo nem abriu): some ja.
  if FadeLigado and Visible and (AlphaBlendValue > 0) then
  begin
    aAction := caNone;
    IniciaFade(0);
  end
  else if FTmrFade <> nil then
    FTmrFade.Enabled := False;
end;

procedure TfPlayer.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmIndex.FormKeyUp(Sender, Key, Shift);
end;

//Encaixa o v�deo na area preservando a proporcao original. Preencher a area
//inteira, como era feito antes, distorce qualquer v�deo cuja propor��o n�o
//seja a mesma da tela. As sobras ficam pretas, cor do Panel1.
procedure TfPlayer.ajustaProporcao;
begin
  { Sem uMediaPlayer.DisplayRect no stub: nada a reposicionar ainda. Quando o
    player real for integrado, ajustar MediaPlayer1.DisplayRect dentro de
    Panel1.ClientRect preservando a proporcao (veja fmPlayer.dfm do Delphi). }
end;

procedure TfPlayer.FormResize(Sender: TObject);
begin
  ajustaProporcao;
end;

end.
