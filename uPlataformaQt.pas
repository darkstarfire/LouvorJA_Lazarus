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
  - so age com um servidor X disponivel (DISPLAY: X11 ou XWayland); sem ele
    o Qt segue no Wayland nativo;
  - QT_QPA_PLATFORM vazia ou "wayland..." vira xcb. O valor "wayland" costuma
    vir da sessao e nao de uma escolha do usuario: a "Plasma (Full Wayland)"
    o exporta para todos os programas, e a projecao abria no monitor do
    operador;
  - qualquer outro valor (xcb, offscreen, vnc...) e respeitado;
  - LOUVORJA_WAYLAND=1 mantem o Wayland nativo, para teste.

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

{ QT_QPA_PLATFORM vazia ou pedindo o Wayland ("wayland", "wayland-egl",
  "wayland;xcb") }
function PlataformaTrocavel: Boolean;
begin
  Result := (not Definida('QT_QPA_PLATFORM')) or
    (Pos('wayland', string(getenv('QT_QPA_PLATFORM'))) = 1);
end;

initialization
  if Definida('DISPLAY') and PlataformaTrocavel and
     (string(getenv('LOUVORJA_WAYLAND')) <> '1') then
    setenv('QT_QPA_PLATFORM', 'xcb', 1);
{$ENDIF}

end.
