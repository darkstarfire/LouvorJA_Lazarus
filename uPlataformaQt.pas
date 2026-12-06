unit uPlataformaQt;

{ Sessao Wayland: usa o Qt pelo XWayland (plataforma xcb).

  O LouvorJA abre cada tela de projecao (letra, retorno, operador, Biblia,
  cronometro, video...) no monitor escolhido em Opcoes, posicionando a
  janela nas coordenadas daquele monitor. No Wayland nativo o programa nao
  escolhe a posicao das proprias janelas: o compositor decide, e todas as
  telas abriam no mesmo monitor (medido no KWin com duas saidas: as janelas
  de "Identificar Monitores" caiam as duas no mesmo monitor; pelo XWayland,
  uma em cada). GNOME, KDE e os demais ambientes Wayland trazem o XWayland.

  Regras:
  - so age se QT_QPA_PLATFORM nao estiver definida (quem definir manda, por
    exemplo QT_QPA_PLATFORM=wayland para testar o modo nativo);
  - so em sessao Wayland (WAYLAND_DISPLAY) com XWayland disponivel
    (DISPLAY); sem XWayland o Qt segue no Wayland nativo.

  Precisa rodar antes de o Qt ser iniciado: o widgetset do LCL cria o
  QApplication na inicializacao da unit Interfaces. Por isso esta unit nao
  usa nada do LCL e vem antes de Interfaces no LouvorJA.lpr. }

{$mode objfpc}{$H+}

interface

implementation

{$IF DEFINED(UNIX) AND NOT DEFINED(DARWIN)}
uses
  ctypes;

function setenv(name, value: PChar; overwrite: cint): cint; cdecl; external 'c';
function getenv(name: PChar): PChar; cdecl; external 'c';

function Definida(const nome: string): Boolean;
var
  v: PChar;
begin
  v := getenv(PChar(nome));
  Result := (v <> nil) and (v^ <> #0);
end;

initialization
  if (not Definida('QT_QPA_PLATFORM')) and Definida('WAYLAND_DISPLAY') and
     Definida('DISPLAY') then
    setenv('QT_QPA_PLATFORM', 'xcb', 0);
{$ENDIF}

end.
