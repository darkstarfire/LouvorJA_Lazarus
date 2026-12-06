unit fmCopiaLiturgiaDia;

{ Dialogo "Colar Itens em Outros Dias" do botao Copiar Selecionados da
  Liturgia (port do fmCopiaLiturgiaDia do Delphi).

  No port havia so um esboco em fmStubs: a janela abria vazia, sem os dias
  nem os botoes, e GetDiasSelecionados devolvia sempre nada - o Copiar
  Selecionados nunca copiava.

  Mesmo conteudo e comportamento do Delphi: os 7 dias marcados, o dia de
  origem desabilitado com "(origem)", a opcao de sobrescrever (desmarcada) e
  OK/Cancelar. O Delphi posiciona tudo em pixels fixos; aqui o layout segue
  o tamanho do texto (fontes do Qt sao maiores que as do Windows e o texto
  cortava). }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, StdCtrls, ExtCtrls, fmStubs;

type
  TfCopiaLiturgiaDia = class(TForm)
  private
    FDiaOrigem: Integer;
    FCbDias: array[1..7] of TCheckBox;
    FCbSobrescrever: TCheckBox;
  public
    constructor CreateDialog(AOwner: TComponent; ADiaOrigem: Integer);
    function GetDiasSelecionados: TDiasArray;
    function GetSobrescrever: Boolean;
  end;

implementation

uses
  //NOMES_DIAS vem de la: a liturgia exportada usa os mesmos nomes de dia
  uLiturgiaTroca;

constructor TfCopiaLiturgiaDia.CreateDialog(AOwner: TComponent; ADiaOrigem: Integer);
var
  lbl: TLabel;
  grp: TGroupBox;
  btn: TButton;
  i, largura: Integer;
  pnlBotoes: TPanel;
begin
  inherited CreateNew(AOwner);
  FDiaOrigem := ADiaOrigem;

  Caption := 'Colar Itens em Outros Dias';
  BorderStyle := bsDialog;
  Position := poOwnerFormCenter;
  //Largura do Delphi como minimo; a altura acompanha o conteudo
  Constraints.MinWidth := 330;
  AutoSize := True;
  ChildSizing.LeftRightSpacing := 12;
  ChildSizing.TopBottomSpacing := 12;
  ChildSizing.VerticalSpacing := 8;

  lbl := TLabel.Create(Self);
  lbl.Parent := Self;
  lbl.Align := alTop;
  lbl.WordWrap := True;
  lbl.Caption := 'Selecione os dias para colar os itens copiados:';

  grp := TGroupBox.Create(Self);
  grp.Parent := Self;
  grp.Align := alTop;
  grp.Top := 100;
  grp.AutoSize := True;
  grp.Caption := 'Dias da Semana';
  grp.ChildSizing.LeftRightSpacing := 16;
  grp.ChildSizing.TopBottomSpacing := 6;
  grp.ChildSizing.VerticalSpacing := 4;
  grp.ChildSizing.Layout := cclLeftToRightThenTopToBottom;
  grp.ChildSizing.ControlsPerLine := 1;
  grp.ChildSizing.EnlargeHorizontal := crsHomogenousChildResize;

  for i := 1 to 7 do
  begin
    FCbDias[i] := TCheckBox.Create(Self);
    FCbDias[i].Parent := grp;
    FCbDias[i].Caption := NOMES_DIAS[i];
    FCbDias[i].Tag := i;
    if i = ADiaOrigem then
    begin
      FCbDias[i].Checked := False;
      FCbDias[i].Enabled := False;
      FCbDias[i].Caption := NOMES_DIAS[i] + ' (origem)';
    end
    else
      FCbDias[i].Checked := True;
  end;

  FCbSobrescrever := TCheckBox.Create(Self);
  FCbSobrescrever.Parent := Self;
  FCbSobrescrever.Align := alTop;
  FCbSobrescrever.Top := 1000;
  FCbSobrescrever.Caption := 'Sobrescrever todo o conteúdo dos dias selecionados';
  FCbSobrescrever.Checked := False;

  pnlBotoes := TPanel.Create(Self);
  pnlBotoes.Parent := Self;
  pnlBotoes.Align := alTop;
  pnlBotoes.Top := 2000;
  pnlBotoes.BevelOuter := bvNone;
  pnlBotoes.AutoSize := True;
  pnlBotoes.BorderSpacing.Top := 4;

  //Ordem do Delphi: OK e Cancelar alinhados a direita
  btn := TButton.Create(Self);
  btn.Parent := pnlBotoes;
  btn.Align := alRight;
  btn.Caption := 'Cancelar';
  btn.Cancel := True;
  btn.ModalResult := mrCancel;
  btn.Constraints.MinWidth := 80;
  btn.AutoSize := True;

  btn := TButton.Create(Self);
  btn.Parent := pnlBotoes;
  btn.Align := alRight;
  btn.Left := 0;
  btn.Caption := 'OK';
  btn.Default := True;
  btn.ModalResult := mrOk;
  btn.Constraints.MinWidth := 80;
  btn.AutoSize := True;
  btn.BorderSpacing.Right := 8;

  //Largura pelo texto mais comprido, medido com a fonte real (o tamanho
  //automatico mede antes de a janela existir no Qt, com outra fonte, e o fim
  //de "Sobrescrever..." e de "Segunda-feira" ficava cortado)
  HandleNeeded;
  largura := Canvas.TextWidth(FCbSobrescrever.Caption) + 40;
  for i := 1 to 7 do
    largura := Max(largura, Canvas.TextWidth(FCbDias[i].Caption) + 40 +
      2 * grp.ChildSizing.LeftRightSpacing + 8);
  Constraints.MinWidth := Max(330, largura + 2 * ChildSizing.LeftRightSpacing);
end;

function TfCopiaLiturgiaDia.GetDiasSelecionados: TDiasArray;
var
  i, count: Integer;
begin
  Result := nil;
  count := 0;
  for i := 1 to 7 do
    if FCbDias[i].Enabled and FCbDias[i].Checked then
      Inc(count);

  SetLength(Result, count);
  count := 0;
  for i := 1 to 7 do
    if FCbDias[i].Enabled and FCbDias[i].Checked then
    begin
      Result[count] := i;
      Inc(count);
    end;
end;

function TfCopiaLiturgiaDia.GetSobrescrever: Boolean;
begin
  Result := FCbSobrescrever.Checked;
end;

end.
