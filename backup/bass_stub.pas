unit BASS;

{
  Stub da API BASS para Linux (port do fmMenu).

  O binding oficial (components/bass24/delphi/bass.pas) declara external
  'libbass.so', o que exige libbass em runtime e no link. Sem a lib no
  sistema, este stub mantem o form compilavel e o audio inerte: toda
  chamada retorna falha/zero, que e o caminho que o fmMenu ja trata
  (mensagem de erro + player parado).

  Para plugar o BASS de verdade: instalar libbass.so, trocar este arquivo
  pelo bass.pas oficial (unit name identica) e ajustar o caminho do projeto.
}

{$mode objfpc}{$H+}

interface

const
  BASSVERSION = $204;
  BASS_OK = 0;
  BASS_ERROR_MEM = 1;
  BASS_ERROR_FILEOPEN = 2;
  BASS_ERROR_DRIVER = 3;
  BASS_ERROR_BUFLOST = 4;
  BASS_ERROR_HANDLE = 5;
  BASS_ERROR_FORMAT = 6;
  BASS_ERROR_POSITION = 7;
  BASS_ERROR_INIT = 8;
  BASS_ERROR_START = 9;

  BASS_SAMPLE_OVER_POS = $20000;
  BASS_UNICODE = $80000000;
  BASS_ACTIVE_STOPPED = 0;
  BASS_ACTIVE_PLAYING = 1;
  BASS_ACTIVE_STALLED = 2;
  BASS_ACTIVE_PAUSED = 3;
  BASS_POS_BYTE = 0;

type
  DWORD = LongWord;
  BOOL = LongBool;
  HMUSIC = DWORD;
  HSAMPLE = DWORD;
  HSTREAM = DWORD;
  HCHANNEL = DWORD;

function BASS_Init(device: LongInt; freq, flags: DWORD; win: THandle;
  clsid: Pointer): BOOL;
function BASS_GetVersion: DWORD;
function BASS_Free: BOOL;
function BASS_ErrorGetCode: Integer;
function BASS_StreamCreateFile(user: BOOL; fname: PChar; offset, length: QWORD;
  flags: DWORD): HSTREAM;
function BASS_StreamFree(handle: HSTREAM): BOOL;
function BASS_ChannelGetLength(handle: DWORD; mode: DWORD): QWORD;
function BASS_ChannelBytes2Seconds(handle: DWORD; pos: QWORD): Double;
function BASS_ChannelSeconds2Bytes(handle: DWORD; pos: Double): QWORD;
function BASS_ChannelPlay(handle: DWORD; restart: BOOL): BOOL;
function BASS_ChannelPause(handle: DWORD): BOOL;
function BASS_ChannelStop(handle: DWORD): BOOL;
function BASS_ChannelGetPosition(handle: DWORD; mode: DWORD): QWORD;
function BASS_ChannelSetPosition(handle: DWORD; pos: QWORD; mode: DWORD): BOOL;
function BASS_ChannelIsActive(handle: DWORD): DWORD;
function BASS_SampleLoad(user: BOOL; fname: PChar; offset, length, max,
  flags: DWORD): HSAMPLE;
function BASS_SampleGetChannel(handle: DWORD; onlynew: BOOL): DWORD;
function BASS_MusicFree(handle: DWORD): BOOL;
function BASS_PluginLoad(fname: PChar; flags: DWORD): DWORD;

implementation

function BASS_GetVersion: DWORD;
begin
  { Mesmo formato do BASS real: versao no word alto (HIWORD). }
  Result := DWORD(BASSVERSION) shl 16;
end;

function BASS_Init(device: LongInt; freq, flags: DWORD; win: THandle;
  clsid: Pointer): BOOL;
begin
  Result := False;
end;

function BASS_Free: BOOL;
begin
  Result := True;
end;

function BASS_ErrorGetCode: Integer;
begin
  Result := BASS_ERROR_INIT; { stub sem lib: "BASS_Init not called" }
end;

function BASS_StreamCreateFile(user: BOOL; fname: PChar; offset, length: QWORD;
  flags: DWORD): HSTREAM;
begin
  Result := 0;
end;

function BASS_StreamFree(handle: HSTREAM): BOOL;
begin
  Result := True;
end;

function BASS_ChannelGetLength(handle: DWORD; mode: DWORD): QWORD;
begin
  Result := 0;
end;

function BASS_ChannelBytes2Seconds(handle: DWORD; pos: QWORD): Double;
begin
  Result := 0;
end;

function BASS_ChannelSeconds2Bytes(handle: DWORD; pos: Double): QWORD;
begin
  Result := 0;
end;

function BASS_ChannelPlay(handle: DWORD; restart: BOOL): BOOL;
begin
  Result := False;
end;

function BASS_ChannelPause(handle: DWORD): BOOL;
begin
  Result := False;
end;

function BASS_ChannelStop(handle: DWORD): BOOL;
begin
  Result := True;
end;

function BASS_ChannelGetPosition(handle: DWORD; mode: DWORD): QWORD;
begin
  Result := 0;
end;

function BASS_ChannelSetPosition(handle: DWORD; pos: QWORD; mode: DWORD): BOOL;
begin
  Result := False;
end;

function BASS_ChannelIsActive(handle: DWORD): DWORD;
begin
  Result := BASS_ACTIVE_STOPPED;
end;

function BASS_SampleLoad(user: BOOL; fname: PChar; offset, length, max,
  flags: DWORD): HSAMPLE;
begin
  Result := 0;
end;

function BASS_SampleGetChannel(handle: DWORD; onlynew: BOOL): DWORD;
begin
  Result := 0;
end;

function BASS_MusicFree(handle: DWORD): BOOL;
begin
  Result := True;
end;

function BASS_PluginLoad(fname: PChar; flags: DWORD): DWORD;
begin
  Result := 0;
end;

end.
