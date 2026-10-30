unit uMediaPlayer;

{
  Substituto da Vcl.MPlayer (MCI), que no LCL nao existe.

  No Delphi o TMediaPlayer fala MCI (Windows) e toca audio e video. Aqui ele
  e implementado sobre o BASS (mesma lib do player interno, da projecao e da
  Escola Sabatina), preservando a superficie usada pelo fmMenu/fmPlayer:
  Position e Length em milissegundos (como no VCL), Play/Pause/Stop/Resume,
  Open/Close, FileName, Display, DeviceID e Error.

  Open falha com EMCIDeviceError e Error = codigo MCI (MCIERR_*), que e o
  contrato do fluxo de erro do fmMenu: o fmMenu classifica o codigo e cai no
  player externo. Formatos que o BASS nao decodifica (video, codecs de
  add-on ausentes) viram MCIERR_INTERNAL - o mesmo que o MCI original
  devolvia quando nao conseguia montar o grafo de decodificacao - e o
  arquivo inexistente vira MCIERR_FILE_NOT_FOUND.

  Display e aceito e ignorado: o BASS nao decodifica video, entao a janela
  do player (fPlayer) fica sem imagem; e o caminho que o fmMenu ja trata
  como "interno nao da conta" e abre o player externo.
}

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, BASS;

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
    FHandle: HSTREAM;      // stream do BASS (0 = fechado)
    FPosition: Integer;    // ms
    FLength: Integer;      // ms
    FMode: TMPMode;
    FFileName: string;
    FDeviceID: LongWord;
    FDisplay: TComponent;
    FError: Integer;
    FEnabled: Boolean;
    function GetPosition: Integer;
    procedure SetPosition(Value: Integer);
    function msAtual: Integer;
    procedure atualizaLength;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Play;
    procedure Pause;
    procedure Stop;
    procedure Resume;
    procedure Open;
    procedure Close;
    property Position: Integer read GetPosition write SetPosition;
    property Length: Integer read FLength;
    property Mode: TMPMode read FMode;
    property FileName: string read FFileName write FFileName;
    property DeviceID: LongWord read FDeviceID;
    property Display: TComponent read FDisplay write FDisplay;
    property Error: Integer read FError;
    property Enabled: Boolean read FEnabled write FEnabled;
  end;

implementation

{ Codigo do BASS -> codigo MCI que o fmMenu espera classificar. Qualquer
  falha que nao seja "arquivo inexistente" e tratada pelo fmMenu como
  codec ausente (mciErroDeCodec: lista de exclusao), igual ao MCI original. }
function erroBassParaMCI(err: Integer): Integer;
begin
  if err = BASS_ERROR_FILEOPEN then
    Result := MCIERR_FILE_NOT_FOUND
  else
    Result := MCIERR_INTERNAL;
end;

constructor TMediaPlayer.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FMode := mpNotReady;
  FEnabled := True;
end;

destructor TMediaPlayer.Destroy;
begin
  Close;
  inherited Destroy;
end;

function TMediaPlayer.msAtual: Integer;
var
  pos: QWORD;
begin
  Result := FPosition;
  if FHandle = 0 then
    Exit;
  pos := BASS_ChannelGetPosition(FHandle, BASS_POS_BYTE);
  if Int64(pos) <> QW_ERROR then
    Result := Round(BASS_ChannelBytes2Seconds(FHandle, pos) * 1000);
end;

procedure TMediaPlayer.atualizaLength;
var
  total: QWORD;
begin
  FLength := 0;
  if FHandle = 0 then
    Exit;
  total := BASS_ChannelGetLength(FHandle, BASS_POS_BYTE);
  if Int64(total) <> QW_ERROR then
    FLength := Round(BASS_ChannelBytes2Seconds(FHandle, total) * 1000);
end;

function TMediaPlayer.GetPosition: Integer;
begin
  Result := msAtual;
end;

procedure TMediaPlayer.SetPosition(Value: Integer);
begin
  FPosition := Value;
  if FHandle <> 0 then
    BASS_ChannelSetPosition(FHandle,
      BASS_ChannelSeconds2Bytes(FHandle, Value / 1000), BASS_POS_BYTE);
end;

procedure TMediaPlayer.Play;
begin
  //Sem device aberto nao ha o que tocar: os call sites do fmMenu so chegam
  //aqui com origemPlayer = 'MCI', e o fluxo de erro do Open ja cuidou dos
  //casos de falha. Ignorar evita excecao no meio de um click de botao.
  if FHandle = 0 then
    Exit;

  //No fim da faixa, Play recomeca do inicio (o BASS ficaria "preso" no fim)
  if (FLength > 0) and (msAtual >= FLength) then
    BASS_ChannelSetPosition(FHandle, 0, BASS_POS_BYTE);

  //restart = False: continua de onde parou (ou do inicio se recem-aberto)
  if BASS_ChannelPlay(FHandle, False) then
    FMode := mpPlaying;
end;

procedure TMediaPlayer.Pause;
begin
  if FHandle = 0 then
    Exit;
  if BASS_ChannelPause(FHandle) then
    FMode := mpPaused;
end;

procedure TMediaPlayer.Stop;
begin
  //Como no MCI: para sem rebobinar; Close/Open e que recolocam no inicio
  if FHandle = 0 then
    Exit;
  BASS_ChannelStop(FHandle);
  FMode := mpStopped;
end;

procedure TMediaPlayer.Resume;
begin
  if FHandle = 0 then
    Exit;
  if BASS_ChannelPlay(FHandle, False) then
    FMode := mpPlaying;
end;

procedure TMediaPlayer.Open;
begin
  Close;
  FError := 0;

  if trim(FFileName) = '' then
  begin
    FError := MCIERR_FILE_NOT_FOUND;
    raise EMCIDeviceError.Create('MCI Error: nenhum arquivo especificado');
  end;

  //Mesmo padrao dos call sites do fmMenu: win e ignorado pelo BASS em Linux
  try
    BASS_Init(-1, 44100, 0, 0, nil);
  except
  end;

  FHandle := BASS_StreamCreateFile(False, PChar(FFileName), 0, 0, BASS_UNICODE);
  if FHandle = 0 then
  begin
    FError := erroBassParaMCI(BASS_ErrorGetCode);
    raise EMCIDeviceError.Create('MCI Error: o BASS nao abriu ' + FFileName +
      ' (erro ' + IntToStr(BASS_ErrorGetCode) + ')');
  end;

  FDeviceID := 1;   //nao-zero = "device aberto" (btplFecharClick/fmPlayer checam)
  FMode := mpOpen;
  atualizaLength;
end;

procedure TMediaPlayer.Close;
begin
  if FHandle <> 0 then
  begin
    BASS_ChannelStop(FHandle);
    BASS_StreamFree(FHandle);
    FHandle := 0;
  end;
  FDeviceID := 0;
  FPosition := 0;
  FLength := 0;
  FMode := mpStopped;
end;

end.
