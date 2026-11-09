unit fmFontes;

{$mode objfpc}{$H+}

{ Substitui fontes usadas no Delphi que nao existem no sistema.
  Ex.: 'DIN Condensed' cai para uma fonte bem mais larga no Linux e estoura
  a lista de slides e os rotulos da projecao. }

interface

uses
  Classes, Controls, Forms, Graphics, DBGrids;

procedure SubstituiFontesAusentes(C: TComponent);

implementation

const
  FONTE_CONDENSADA_ORIGINAL = 'DIN Condensed';
  FONTE_CONDENSADA_SUBSTITUTA = 'Arial Narrow';

procedure CorrigeFonte(F: TFont);
begin
  if (F = nil) or (F.Name <> FONTE_CONDENSADA_ORIGINAL) then Exit;
  if Screen.Fonts.IndexOf(FONTE_CONDENSADA_ORIGINAL) >= 0 then Exit;
  if Screen.Fonts.IndexOf(FONTE_CONDENSADA_SUBSTITUTA) < 0 then Exit;
  F.Name := FONTE_CONDENSADA_SUBSTITUTA;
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
