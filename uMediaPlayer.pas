unit uMediaPlayer;

{
  Substituto da Vcl.MPlayer (MCI), que no LCL nao existe.

  Mantem a superficie usada pelo fmMenu (Position, Length, Mode, Play,
  FileName, Display, DeviceID, Error, Enabled): enquanto o player real nao
  for plugado (BASS em Linux), os comandos apenas guardam estado, o que
  basta para o form carregar e para o fluxo de audio cair no caminho de
  erro ja tratado.
}

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TMPMode = (mpNotReady, mpStopped, mpPlaying, mpSeeking, mpPaused, mpOpen,
             mpRecording, mpNotAtTop, mpStopAll);

  { Equivalente a EMCIDeviceError do Vcl.MPlayer: levantada quando o MCI
    recusa o Open (arquivo inexistente, formato sem codec, etc). }
  EMCIDeviceError = class(Exception);

{$IFNDEF MSWINDOWS}
const
  { Codigos MCI do WinAPI (mmsystem.h: MCIERR_BASE = 256), usados pelo fmMenu
    para classificar TMediaPlayer.Error. No Windows eles vem de MMSystem. }
  MCIERR_OUT_OF_MEMORY  = 256 + 8;   { 264 }
  MCIERR_FILE_NOT_FOUND = 256 + 19;  { 275 }
  MCIERR_INTERNAL       = 256 + 21;  { 277 }
  MCIERR_INVALID_FILE   = 256 + 40;  { 296 }
{$ENDIF}

type
  TMediaPlayer = class(TComponent)
  private
    FPosition: Integer;
    FLength: Integer;
    FMode: TMPMode;
    FFileName: string;
    FDeviceID: LongWord;
    FDisplay: TComponent;
    FError: Integer;
    FEnabled: Boolean;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Play;
    procedure Pause;
    procedure Stop;
    procedure Resume;
    procedure Open;
    procedure Close;
    property Position: Integer read FPosition write FPosition;
    property Length: Integer read FLength write FLength;
    property Mode: TMPMode read FMode write FMode;
    property FileName: string read FFileName write FFileName;
    property DeviceID: LongWord read FDeviceID;
    property Display: TComponent read FDisplay write FDisplay;
    property Error: Integer read FError;
    property Enabled: Boolean read FEnabled write FEnabled;
  end;

implementation

constructor TMediaPlayer.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FMode := mpNotReady;
  FEnabled := True;
end;

procedure TMediaPlayer.Play;
begin
  FMode := mpPlaying;
end;

procedure TMediaPlayer.Pause;
begin
  if FMode = mpPlaying then
    FMode := mpPaused;
end;

procedure TMediaPlayer.Stop;
begin
  FMode := mpStopped;
  FPosition := 0;
end;

procedure TMediaPlayer.Resume;
begin
  if FMode = mpPaused then
    FMode := mpPlaying;
end;

procedure TMediaPlayer.Open;
begin
  FMode := mpOpen;
end;

procedure TMediaPlayer.Close;
begin
  FMode := mpStopped;
  FPosition := 0;
  FLength := 0;
end;

end.
