unit uAbasSemJanela;

{ Abas sem janela-fantasma (X11).

  Para saber a área útil de um TPageControl/TTabControl cujo widget ainda não
  foi mapeado, o widgetset Qt6 do LCL (TQtWSCustomTabControl.
  GetDefaultClientRect, qtpagecontrol.inc) cria um QTabWidget SEM PAI e chama
  show() nele. No X11 isso é uma janela de topo de verdade: o gerenciador de
  janelas põe moldura e, com compositor (xfwm4), ela chega à tela por um
  quadro antes de ser destruída. Acontece várias vezes no arranque e a cada
  abertura do menu do programa (com o tamanho da área à direita da faixa
  azul), e é o "desenho em pedaços" que se via no XFCE.

  Mesma medição, com WA_DontShowOnScreen: o Qt faz o layout como se o widget
  estivesse visível, sem mapear janela nenhuma. Os demais casos seguem o LCL.

  A mesma classe corrige a troca de posição de uma aba (MovePage). O LCL do
  Qt6 usa como origem o PageIndex, que conta as abas escondidas
  (TabVisible = False) e não vale no QTabWidget: ao abrir uma aba, que vai
  para o fim, a ordem do Qt ficava diferente da do programa, e fechar uma aba
  removia do Qt a página de outra (conteúdo trocado ou em branco). A origem
  passa a ser a posição que a página ocupa no QTabWidget.

  Só depende do LCL e vem logo depois de Interfaces no LouvorJA.lpr: precisa
  valer antes do primeiro TPageControl (o fmStubs cria um na inicialização)
  sem mudar a ordem das units do projeto. }

{$mode objfpc}{$H+}

interface

implementation

{$IFNDEF MSWINDOWS}
uses
  Types, Math, SysUtils, Controls, ComCtrls, WSLCLClasses, qt6, qtwidgets,
  qtwscomctrls;

type
  TQtWSAbasSemJanela = class(TQtWSCustomTabControl)
  published
    class function GetDefaultClientRect(const AWinControl: TWinControl;
      const aLeft, aTop, aWidth, aHeight: integer; var aClientRect: TRect
      ): boolean; override;
    class procedure MovePage(const ATabControl: TCustomTabControl;
      const AChild: TCustomPage; const NewIndex: integer); override;
  end;

function MedeAreaUtilAbas(AWinControl: TWinControl): TRect;
const
  POSICAO: array[TTabPosition] of QTabWidgetTabPosition =
    (QTabWidgetNorth, QTabWidgetSouth, QTabWidgetWest, QTabWidgetEast);
var
  abas: QTabWidgetH;
  tc: TCustomTabControl;
  titulo, folha: WideString;
begin
  Result := Rect(0, 0, 0, 0);
  tc := TCustomTabControl(AWinControl);
  titulo := 'TabSheet1';
  abas := QTabWidget_Create(nil);
  QWidget_setAttribute(abas, QtWA_DontShowOnScreen, True);
  QWidget_setGeometry(abas, 0, 0, AWinControl.Width, AWinControl.Height);
  QTabWidget_setTabPosition(abas, POSICAO[tc.TabPosition]);
  QTabWidget_setTabsClosable(abas, nboShowCloseButtons in tc.Options);
  if (tc.TabWidth > 0) or (tc.TabHeight > 0) then
    folha := WideString(Format('QTabBar::tab { height: %dpx; width: %dpx; }',
      [Max(tc.TabHeight, 0), Max(tc.TabWidth, 0)]))
  else
    folha := '';
  QWidget_setStyleSheet(abas, @folha);
  QWidget_setVisible(QTabWidget_tabBar(abas), tc.ShowTabs);
  QTabWidget_addTab(abas, QWidget_Create(nil), @titulo);
  QTabWidget_setCurrentIndex(abas, 0);
  QWidget_show(abas);
  QWidget_contentsRect(QTabWidget_widget(abas, 0), @Result);
  QTabWidget_Destroy(abas);
end;

class function TQtWSAbasSemJanela.GetDefaultClientRect(
  const AWinControl: TWinControl; const aLeft, aTop, aWidth, aHeight: integer;
  var aClientRect: TRect): boolean;
var
  w: TQtWidget;
begin
  { mesmas condições em que o LCL mediria com a janela-fantasma }
  if AWinControl.HandleAllocated then
  begin
    w := TQtWidget(AWinControl.Handle);
    if (w.ChildOfComplexWidget <> ccwTTabControl) and
       (w.testAttribute(QtWA_PendingResizeEvent) or
        not w.testAttribute(QtWA_Mapped)) then
    begin
      aClientRect := MedeAreaUtilAbas(AWinControl);
      Exit(True);
    end;
  end
  else if not (AWinControl is TTabControl) then
  begin
    aClientRect := MedeAreaUtilAbas(AWinControl);
    Exit(True);
  end;
  Result := inherited GetDefaultClientRect(AWinControl, aLeft, aTop, aWidth,
    aHeight, aClientRect);
end;

class procedure TQtWSAbasSemJanela.MovePage(
  const ATabControl: TCustomTabControl; const AChild: TCustomPage;
  const NewIndex: integer);
var
  abas: TQtTabWidget;
  origem: Integer;
begin
  AChild.HandleNeeded;
  abas := TQtTabWidget(ATabControl.Handle);
  origem := QTabWidget_indexOf(QTabWidgetH(abas.Widget),
    TQtWidget(AChild.Handle).Widget);
  if (origem < 0) or (origem = NewIndex) then
    Exit;
  abas.BeginUpdate;
  abas.setUpdatesEnabled(False);
  QTabBar_moveTab(QTabBarH(abas.TabBar.Widget), origem, NewIndex);
  abas.setUpdatesEnabled(True);
  abas.EndUpdate;
end;

procedure TrocaMedicaoDasAbas;
var
  o: TObject;
begin
  { O registro do LCL é preguiçoso e tem de seguir a ordem das classes (pai
    antes de filho; registrar fora de ordem corrompe a tabela de classes):
    NewInstance dispara a cadeia normal de WSRegisterClass sem rodar o
    construtor nem criar widget. Depois disso o registro padrão tem trava e
    não volta a sobrescrever a troca. }
  o := TPageControl.NewInstance;
  o.FreeInstance;
  RegisterWSComponent(TCustomTabControl, TQtWSAbasSemJanela);
end;

initialization
  TrocaMedicaoDasAbas;
{$ENDIF}

end.
