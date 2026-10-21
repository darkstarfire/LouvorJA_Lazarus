program uInstanciaUnica_test;
{$mode objfpc}{$H+}

uses
  SysUtils, Interfaces, uInstanciaUnica;

begin
  if IniciaInstanciaUnica then
  begin
    Writeln('instancia unica reservada: ', IdInstanciaUnica);
    Sleep(4000);
    LiberaInstanciaUnica;
  end
  else
    Writeln('outra instancia ja esta aberta');
end.
