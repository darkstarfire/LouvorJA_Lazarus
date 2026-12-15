unit uContraste;

{$mode objfpc}{$H+}

{ Garante contraste legivel entre o texto e o fundo real de cada controle.

  O app segue o tema do desktop (ex.: Breeze Dark), mas varios textos tem cor
  fixa do projeto (ex.: branco ou preto). Quando o fundo que aparece atras do
  texto muda com o tema, a combinacao pode ficar ilegivel. Aqui o texto
  recebe preto ou branco, o que tiver melhor contraste, somente quando a
  razao de contraste estiver abaixo de 4.5:1 (recomendacao WCAG para texto
  normal). Quando ja esta legivel, nada muda. }

interface

uses
  Classes, SysUtils, Math, Controls, Forms, Graphics, StdCtrls, Buttons, ExtCtrls,
  DBGrids{$IFDEF LCLQt6}, qt6, qtwidgets{$ENDIF};

{ Ajusta todos os controles de texto do formulario (recursivo). }
procedure GarantirContrasteForm(F: TCustomForm);

{ Razao de contraste entre duas cores (1 = nenhum, 21 = maximo). }
function RazaoContraste(c1, c2: TColor): Double;

implementation

uses
  uTema;

function Linear(v: Double): Double;
begin
  v := v / 255;
  if v <= 0.03928 then
    Result := v / 12.92
  else
    Result := Power((v + 0.055) / 1.055, 2.4);
end;

function Luminancia(c: TColor): Double;
var
  rgb: TColor;
begin
  rgb := ColorToRGB(c);
  Result := 0.2126 * Linear(rgb and $FF)
          + 0.7152 * Linear((rgb shr 8) and $FF)
          + 0.0722 * Linear((rgb shr 16) and $FF);
end;

function RazaoContraste(c1, c2: TColor): Double;
var
  l1, l2: Double;
begin
  l1 := Luminancia(c1);
  l2 := Luminancia(c2);
  if l1 < l2 then
  begin
    Result := l1;
    l1 := l2;
    l2 := Result;
  end;
  Result := (l1 + 0.05) / (l2 + 0.05);
end;

{ Cor de fundo que aparece atras do controle. Controles de texto transparentes
  (rotulos, botoes de texto, caixas de marcar) mostram a cor do pai. }
function FundoReal(c: TControl): TColor;
var
  p: TWinControl;
begin
  if (c is TCustomEdit) or (c is TCustomMemo) or (c is TCustomComboBox)
     or (c is TButton) or (c is TGroupBox) then
  begin
    Result := c.Color;
    if Result = clDefault then
      Result := clBtnFace;
  end
  else
  begin
    p := c.Parent;
    while (p <> nil) and (p.Color = clDefault) do
      p := p.Parent;
    if p <> nil then
      Result := p.Color
    else
      Result := clWindow;
  end;
end;

{ Cor do texto: a propria cor da fonte. }
function CorTexto(c: TControl): TColor;
begin
  if c is TGraphicControl then
    Result := TGraphicControl(c).Font.Color
  else if c is TWinControl then
    Result := TWinControl(c).Font.Color
  else
    Result := clWindowText;
  { "cor padrao" do sistema: resolve para a cor de texto da paleta }
  if Result = clDefault then
    Result := clWindowText;
end;

procedure AjustaCorTexto(c: TControl);
var
  fundo, texto, preta, branca: TColor;
begin
  texto := ColorToRGB(CorTexto(c));
  fundo := ColorToRGB(FundoReal(c));
  if RazaoContraste(texto, fundo) >= 4.5 then
    Exit;

  preta := clBlack;
  branca := clWhite;
  if RazaoContraste(preta, fundo) >= RazaoContraste(branca, fundo) then
    texto := preta
  else
    texto := branca;

  if c is TGraphicControl then
    TGraphicControl(c).Font.Color := texto
  else if c is TWinControl then
    TWinControl(c).Font.Color := texto;
end;

{ Preto ou branco, o que contrastar mais com o fundo, so quando a fonte
  esta ilegivel nele. Nao mexe na fonte que ja esta legivel (sem repintura). }
procedure AjustaFonte(f: TFont; fundo: TColor);
var
  texto: TColor;
begin
  fundo := ColorToRGB(fundo);
  if RazaoContraste(ColorToRGB(f.Color), fundo) >= 4.5 then
    Exit;
  if RazaoContraste(clBlack, fundo) >= RazaoContraste(clWhite, fundo) then
    texto := clBlack
  else
    texto := clWhite;
  f.Color := texto;
end;

{ Grade: fonte das linhas, do titulo e de cada coluna. Colunas com cor fixa
  do .dfm (o "N" em negrito preto dos Hinarios) ficavam pretas sobre a
  grade escura nos temas escuros. }
procedure AjustaGrade(g: TCustomDBGrid);
var
  i: Integer;
  col: TColumn;
begin
  AjustaFonte(TDBGrid(g).Font, TDBGrid(g).Color);
  AjustaFonte(TDBGrid(g).TitleFont, TDBGrid(g).FixedColor);
  for i := 0 to TDBGrid(g).Columns.Count - 1 do
  begin
    col := TDBGrid(g).Columns[i];
    AjustaFonte(col.Font, col.Color);
    AjustaFonte(col.Title.Font, col.Title.Color);
  end;
end;

{ Campo de busca com texto vermelho: e o aviso "nada encontrado" do
  corCampoBusca (Hinario, Hinario 1996, Coletaneas...), como no Delphi.
  Vermelho sobre branco tem razao 4,0 (abaixo de 4,5): sem esta excecao o
  temporizador de contraste o trocava por preto em ate 1 s e o aviso sumia. }
function SinalBuscaVazia(c: TControl): Boolean;
begin
  Result := (c is TCustomEdit) and not (c is TCustomMemo) and
            (TCustomEdit(c).Font.Color = clRed);
end;

{ Conteudo que vai para o telao com as cores que o usuario escolheu: os
  rotulos lmd* (previa do Painel Dinamico, Relogio, Cronometro, Sorteio,
  Escola Sabatina e Biblia) e os editores ricos RichEdit* (Texto Interativo e
  Anotacoes). Trocar essas cores desfazia a escolha (vermelho sobre amarelo
  virava preto e ia assim para a projecao) e, no Texto Interativo com fundo
  preto, o editor mostrava texto branco enquanto o telao ficava preto sobre
  preto. No Delphi essas cores sao sempre as do usuario. }
function ConteudoDoUsuario(c: TControl): Boolean;
begin
  Result := (Pos('lmd', c.Name) = 1) or
            ((c is TCustomMemo) and (Pos('RichEdit', c.Name) = 1)) or
            SinalBuscaVazia(c);
end;

{$IFDEF LCLQt6}
{ Caixa de marcar e de opcao no Qt: o estilo (Breeze) desenha o sinal de
  marcado com o papel Text da paleta, que fica com a cor do tema do desktop;
  o LCL so passa a cor da fonte para o texto ao lado. Com o tema do sistema
  escuro e uma aparencia clara do programa, o sinal saia claro sobre a caixa
  clara e sumia. So quando Text nao contrasta com o fundo real: uma folha de
  estilo com a cor da fonte (ja legivel, AjustaCorTexto), que vale para o
  texto e o sinal e nao e desfeita quando o LCL recarrega a paleta. Sem
  conflito (tema e aparencia do mesmo lado) nada muda. So no tema do
  sistema: no Fusion (tema padrao) a caixa tem fundo branco proprio e o
  sinal deve continuar escuro mesmo numa pagina escura. }
procedure AjustaSinalMarcado(c: TWinControl);
var
  qc: TQColor;
  fundo, texto: TColor;
  ws: WideString;
begin
  if (TemaAtivo <> TEMA_SISTEMA) or not c.HandleAllocated then Exit;
  fundo := ColorToRGB(FundoReal(c));
  qc := QPalette_color(QWidget_palette(TQtWidget(c.Handle).Widget),
    QPaletteActive, QPaletteText)^;
  texto := RGBToColor(qc.r shr 8, qc.g shr 8, qc.b shr 8);
  if RazaoContraste(texto, fundo) >= 3 then Exit;
  texto := ColorToRGB(CorTexto(c));
  ws := WideString(Format('color: #%.2x%.2x%.2x;',
    [Red(texto), Green(texto), Blue(texto)]));
  QWidget_setStyleSheet(TQtWidget(c.Handle).Widget, @ws);
end;
{$ENDIF}

procedure PercorreControles(C: TWinControl);
var
  i: Integer;
  filho: TControl;
begin
  for i := 0 to C.ControlCount - 1 do
  begin
    filho := C.Controls[i];
    if ConteudoDoUsuario(filho) then
      Continue;
    if (filho is TLabel) or (filho is TCustomCheckBox) or (filho is TRadioButton)
       or (filho is TButton) or (filho is TSpeedButton) or (filho is TGroupBox)
       or (filho is TCustomEdit) or (filho is TCustomMemo) or (filho is TCustomComboBox) then
    begin
      AjustaCorTexto(filho);
      {$IFDEF LCLQt6}
      if (filho is TCustomCheckBox) or (filho is TRadioButton) then
        AjustaSinalMarcado(TWinControl(filho));
      {$ENDIF}
    end
    else if filho is TCustomDBGrid then
      AjustaGrade(TCustomDBGrid(filho));
    if filho is TWinControl then
      PercorreControles(TWinControl(filho));
  end;
end;

procedure GarantirContrasteForm(F: TCustomForm);
begin
  if F = nil then Exit;
  //Telas de projecao (fMonitor*): so mostram conteudo com as cores do usuario
  if Pos('fMonitor', F.Name) = 1 then Exit;
  PercorreControles(F);
end;

end.
