unit uApagaPasta;

{$mode objfpc}{$H+}

{ Apaga o conteúdo de uma pasta temporária no Linux.

  O FindFirst do FPC no Linux corta o nome no '\' (zips feitos no Windows
  trazem entradas como 'audio\x.mp3', extraídas com esse nome literal) e o
  DeleteFile não acha o arquivo; '*.*' só acha nomes com ponto. Aqui os nomes
  vêm crus do diretório (readdir) e o link simbólico é apagado sem seguir
  para onde ele aponta.

  Fica numa unit própria porque a BaseUnix redefine TTime e outros nomes
  usados no fmMenu. }

interface

{ Apaga tudo dentro de "pasta"; com apagaPasta = True remove a pasta também. }
function ApagaConteudoPasta(const pasta: string; apagaPasta: Boolean): Boolean;

implementation

uses
  SysUtils
  {$IFNDEF MSWINDOWS}
  , BaseUnix
  {$ENDIF}
  ;

function ApagaConteudoPasta(const pasta: string; apagaPasta: Boolean): Boolean;
{$IFNDEF MSWINDOWS}
var
  dir, nome: string;
  dirp: pDir;
  ent: pDirent;
  st: Stat;
begin
  Result := False;
  dir := IncludeTrailingPathDelimiter(pasta);
  if not DirectoryExists(dir) then Exit;
  dirp := fpOpenDir(dir);
  if dirp <> nil then
  try
    repeat
      ent := fpReadDir(dirp^);
      if ent = nil then Break;
      nome := StrPas(PChar(@ent^.d_name[0]));
      if (nome = '.') or (nome = '..') or (nome = '') then Continue;
      st := Default(Stat);
      if fpLStat(dir + nome, st) <> 0 then Continue;
      if fpS_ISDIR(st.st_mode) then
        ApagaConteudoPasta(dir + nome, True)
      else
        fpUnlink(dir + nome);
    until False;
  finally
    fpCloseDir(dirp^);
  end;
  if apagaPasta then
    Result := RemoveDir(dir)
  else
    Result := True;
end;
{$ELSE}
begin
  { no Windows o RecursiveDelete do fmMenu já resolve }
  Result := False;
end;
{$ENDIF}

end.
