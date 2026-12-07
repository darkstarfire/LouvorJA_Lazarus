unit uGradeDelphi;

{ Grade de celulas no lugar do TGridPanel do Delphi.

  O LCL nao tem TGridPanel. Na conversao, as faixas de botoes dos grupos do
  ribbon viraram TPanel com os filhos em posicoes fixas, calculadas para os
  65 px de altura que o grupo tinha no Delphi. No Qt6 o grupo tem menos
  altura util (a moldura do estilo come alguns pixels e muda conforme o tema:
  Fusion ou Kvantum), entao a segunda linha de botoes ficava cortada embaixo e
  combos/caixas passavam da borda.

  Aqui a grade do .dfm e refeita como o Delphi faz: colunas e linhas de
  tamanho absoluto primeiro, o espaco que sobra dividido entre as de
  porcentagem, e cada controle ocupando a sua celula (alClient no Delphi),
  com mesclagem de linhas/colunas. A grade e refeita sempre que o painel muda
  de tamanho, entao acompanha qualquer tema.

  Especificacao (copiada do ColumnCollection/RowCollection/ControlCollection
  do .dfm):
    'C=p50,a45,...;R=p25,a19,...;controle:col,lin[,colspan,linspan];...'
  p = porcentagem, a = absoluto (px), u = automatico (sem controles: 0). }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Controls, ExtCtrls;

{ Liga a grade ao painel. O objeto da grade pertence ao painel (liberado
  junto com ele) e usa o OnResize do painel. }
procedure AplicaGradeDelphi(Painel: TCustomPanel; const Spec: string);

implementation

type
  TFaixa = record
    Absoluta: Boolean;
    Valor: Double;
  end;
  TFaixas = array of TFaixa;

  TCelula = record
    Controle: TControl;
    Col, Lin, ColSpan, LinSpan: Integer;
  end;

  { TGradeDelphi }

  TGradeDelphi = class(TComponent)
  private
    FPainel: TCustomPanel;
    FCols, FLins: TFaixas;
    FCelulas: array of TCelula;
    procedure PainelResize(Sender: TObject);
  protected
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
  public
    procedure Organiza;
  end;

  THackPainel = class(TCustomPanel);

function LeFaixas(const s: string): TFaixas;
var
  partes: TStringList;
  i: Integer;
  t: string;
  fs: TFormatSettings;
begin
  Result := nil;
  fs := DefaultFormatSettings;
  fs.DecimalSeparator := '.';
  partes := TStringList.Create;
  try
    partes.Delimiter := ',';
    partes.StrictDelimiter := True;
    partes.DelimitedText := s;
    SetLength(Result, partes.Count);
    for i := 0 to partes.Count - 1 do
    begin
      t := Trim(partes[i]);
      Result[i].Absoluta := (t <> '') and (t[1] in ['a', 'u']);
      Result[i].Valor := StrToFloatDef(Copy(t, 2, MaxInt), 0, fs);
      { automatico sem controle na faixa: o Delphi da tamanho 0 }
      if (t <> '') and (t[1] = 'u') then
        Result[i].Valor := 0;
    end;
  finally
    partes.Free;
  end;
end;

{ Tamanho de cada faixa em pixels, como o TGridPanel: absolutas primeiro, o
  resto dividido entre as de porcentagem (a ultima fica com o arredondamento). }
function Tamanhos(const f: TFaixas; total: Integer): TIntegerDynArray;
var
  i, resto, usado, ultima: Integer;
  soma: Double;
begin
  Result := nil;
  SetLength(Result, Length(f));
  resto := total;
  soma := 0;
  ultima := -1;
  for i := 0 to High(f) do
    if f[i].Absoluta then
    begin
      Result[i] := Round(f[i].Valor);
      Dec(resto, Result[i]);
    end
    else
    begin
      soma := soma + f[i].Valor;
      ultima := i;
    end;
  if resto < 0 then
    resto := 0;
  usado := 0;
  for i := 0 to High(f) do
    if not f[i].Absoluta then
    begin
      if soma > 0 then
        Result[i] := Trunc(resto * f[i].Valor / soma)
      else
        Result[i] := 0;
      Inc(usado, Result[i]);
    end;
  if ultima >= 0 then
    Inc(Result[ultima], resto - usado);
end;

procedure AplicaGradeDelphi(Painel: TCustomPanel; const Spec: string);
var
  g: TGradeDelphi;
  partes, nums: TStringList;
  i, p: Integer;
  t, nome: string;
  c: TComponent;
  cel: TCelula;
begin
  g := TGradeDelphi.Create(Painel);
  g.FPainel := Painel;
  partes := TStringList.Create;
  nums := TStringList.Create;
  try
    partes.Delimiter := ';';
    partes.StrictDelimiter := True;
    partes.DelimitedText := Spec;
    nums.Delimiter := ',';
    nums.StrictDelimiter := True;
    for i := 0 to partes.Count - 1 do
    begin
      t := Trim(partes[i]);
      if Copy(t, 1, 2) = 'C=' then
        g.FCols := LeFaixas(Copy(t, 3, MaxInt))
      else if Copy(t, 1, 2) = 'R=' then
        g.FLins := LeFaixas(Copy(t, 3, MaxInt))
      else
      begin
        p := Pos(':', t);
        if p = 0 then
          Continue;
        nome := Copy(t, 1, p - 1);
        c := Painel.Owner.FindComponent(nome);
        if not (c is TControl) or (TControl(c).Parent <> Painel) then
          Continue;
        nums.DelimitedText := Copy(t, p + 1, MaxInt);
        cel.Controle := TControl(c);
        cel.Col := StrToIntDef(nums[0], 0);
        cel.Lin := StrToIntDef(nums[1], 0);
        cel.ColSpan := 1;
        cel.LinSpan := 1;
        if nums.Count >= 4 then
        begin
          cel.ColSpan := StrToIntDef(nums[2], 1);
          cel.LinSpan := StrToIntDef(nums[3], 1);
        end;
        SetLength(g.FCelulas, Length(g.FCelulas) + 1);
        g.FCelulas[High(g.FCelulas)] := cel;
        { os controles pertencem ao form e podem ser liberados antes do
          painel na saida: a grade esquece o controle liberado }
        cel.Controle.FreeNotification(g);
      end;
    end;
  finally
    nums.Free;
    partes.Free;
  end;
  THackPainel(Painel).OnResize := @g.PainelResize;
  g.Organiza;
end;

{ TGradeDelphi }

procedure TGradeDelphi.Notification(AComponent: TComponent;
  Operation: TOperation);
var
  i: Integer;
begin
  inherited Notification(AComponent, Operation);
  if Operation = opRemove then
    for i := 0 to High(FCelulas) do
      if FCelulas[i].Controle = AComponent then
        FCelulas[i].Controle := nil;
end;

procedure TGradeDelphi.PainelResize(Sender: TObject);
begin
  Organiza;
end;

procedure TGradeDelphi.Organiza;
var
  lc, ll: TIntegerDynArray;
  i, j, x, y, w, h: Integer;
  c: TControl;
begin
  if (Length(FCols) = 0) or (Length(FLins) = 0) then
    Exit;
  if (csDestroying in FPainel.ComponentState) or
     (FPainel.ClientWidth <= 0) or (FPainel.ClientHeight <= 0) then
    Exit;
  lc := Tamanhos(FCols, FPainel.ClientWidth);
  ll := Tamanhos(FLins, FPainel.ClientHeight);
  FPainel.DisableAlign;
  try
    for i := 0 to High(FCelulas) do
    begin
      c := FCelulas[i].Controle;
      if c = nil then
        Continue;
      x := 0;
      for j := 0 to FCelulas[i].Col - 1 do
        if j <= High(lc) then
          Inc(x, lc[j]);
      y := 0;
      for j := 0 to FCelulas[i].Lin - 1 do
        if j <= High(ll) then
          Inc(y, ll[j]);
      w := 0;
      for j := FCelulas[i].Col to FCelulas[i].Col + FCelulas[i].ColSpan - 1 do
        if j <= High(lc) then
          Inc(w, lc[j]);
      h := 0;
      for j := FCelulas[i].Lin to FCelulas[i].Lin + FCelulas[i].LinSpan - 1 do
        if j <= High(ll) then
          Inc(h, ll[j]);
      c.SetBounds(x, y, w, h);
      { o Qt impoe altura minima a combos e caixas de numero (mais alta que a
        linha de 19 px do skin do Delphi), e rotulos com AutoSize ficam na
        altura do texto: nesses casos o controle fica centralizado na celula,
        como o texto alClient com Layout tlCenter do Delphi }
      if c.Height <> h then
        c.Top := y + (h - c.Height) div 2;
    end;
  finally
    FPainel.EnableAlign;
  end;
end;

end.
