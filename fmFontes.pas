unit fmFontes;

{$mode objfpc}{$H+}

{ Substitui fontes usadas no Delphi que nao existem no sistema.
  Ex.: 'DIN Condensed' cai para uma fonte bem mais larga no Linux e estoura
  a lista de slides e os rotulos da projecao.

  As fontes D-DIN Condensed (Datto, licenca SIL OFL 1.1) vem junto com o
  programa, na pasta fontes/ ao lado do executavel, e sao registradas no Qt
  em CarregaFontesEmbutidas. Veja fontes/LICENCA-D-DIN-OFL.txt. }

interface

uses
  Classes, Controls, Forms, Graphics, DBGrids;

procedure SubstituiFontesAusentes(C: TComponent);
procedure CarregaFontesEmbutidas;

implementation

uses
  SysUtils
  {$IFNDEF MSWINDOWS}
  , qt6
  {$ENDIF}
  ;

const
  FONTE_CONDENSADA_ORIGINAL = 'DIN Condensed';
  FONTE_EMBUTIDA = 'D-DIN Condensed';

var
  { True quando as fontes da pasta fontes/ foram registradas no Qt }
  FonteEmbutida: Boolean = False;

{ Registra os .otf de fontes/ no Qt. So funciona com o Qt (Linux); no Windows
  a fonte deve estar instalada no sistema. }
procedure CarregaFontesEmbutidas;
{$IFNDEF MSWINDOWS}
var
  dir, arq: string;
  sr: TSearchRec;
  nome: WideString;
  reg: Integer;
{$ENDIF}
begin
  {$IFNDEF MSWINDOWS}
  dir := ExtractFilePath(ParamStr(0)) + 'fontes' + PathDelim;
  if not DirectoryExists(dir) then Exit;
  if FindFirst(dir + '*.otf', faAnyFile, sr) = 0 then
  begin
    repeat
      arq := dir + sr.Name;
      nome := UTF8Decode(arq);
      reg := QFontDatabase_addApplicationFont(@nome);
      if reg >= 0 then
        FonteEmbutida := True;
      if GetEnvironmentVariable('LOUVORJA_DIAG_FONTES') = '1' then
        WriteLn(StdErr, 'FONTE EMBUTIDA: ', sr.Name, ' registro=', reg);
    until FindNext(sr) <> 0;
    FindClose(sr);
  end;
  {$ENDIF}
end;

{ Substituta condensada do DIN Condensed do Delphi: primeiro a D-DIN embutida
  (ou instalada), depois outras condensadas. Arial Narrow pode cair em Arial
  (largura normal) no Qt. }
function FonteCondensadaSubstituta: string;
begin
  if FonteEmbutida then
    Result := FONTE_EMBUTIDA
  else if Screen.Fonts.IndexOf(FONTE_EMBUTIDA) >= 0 then
    Result := FONTE_EMBUTIDA
  else if Screen.Fonts.IndexOf('Liberation Sans Narrow') >= 0 then
    Result := 'Liberation Sans Narrow'
  else if Screen.Fonts.IndexOf('Nimbus Sans Narrow') >= 0 then
    Result := 'Nimbus Sans Narrow'
  else
    Result := 'Arial Narrow';
end;

procedure CorrigeFonte(F: TFont);
var
  subst: string;
begin
  if (F = nil) or (F.Name <> FONTE_CONDENSADA_ORIGINAL) then Exit;
  if Screen.Fonts.IndexOf(FONTE_CONDENSADA_ORIGINAL) >= 0 then Exit;
  subst := FonteCondensadaSubstituta;
  if not FonteEmbutida and (Screen.Fonts.IndexOf(subst) < 0) then Exit;
  F.Name := subst;
end;

procedure SubstituiFontesAusentes(C: TComponent);
var
  i, j: Integer;
  filho: TComponent;
begin
  if C = nil then Exit;
  for i := 0 to C.ComponentCount - 1 do
  begin
    filho := C.Components[i];
    if filho is TGraphicControl then
      CorrigeFonte(TGraphicControl(filho).Font)
    else if filho is TWinControl then
      CorrigeFonte(TWinControl(filho).Font);
    if filho is TDBGrid then
      for j := 0 to TDBGrid(filho).Columns.Count - 1 do
        CorrigeFonte(TDBGrid(filho).Columns[j].Font);
    SubstituiFontesAusentes(filho);
  end;
end;

end.
