unit uRibbonRolagem;

{ Rolagem horizontal do ribbon quando os grupos nao cabem na largura da pagina,
  como o TbsRibbonPage com CanScroll = True do Delphi: aparece uma faixa fina
  com uma seta em cada extremidade e cada clique rola os grupos.

  Os grupos (controles com Align = alLeft na instalacao) deixam o alLeft e
  passam a ter Left calculado: a posicao natural (soma das larguras anteriores,
  na mesma ordem do alLeft) menos o deslocamento da pagina. Os demais filhos
  da pagina (botoes e campos avulsos, Align = alNone) nao se movem.

  A seta so aparece quando ha o que rolar: a esquerda com deslocamento > 0 e a
  direita enquanto o ultimo grupo nao estiver a vista. }

{$mode objfpc}{$H+}

interface

uses
  Classes, Controls, ComCtrls, StdCtrls, Forms, Math;

procedure RibbonRolagemInstala(pc: TPageControl);
{ Refaz as posicoes depois de mudar a largura de um grupo }
procedure RibbonRolagemAtualiza(pc: TPageControl);

implementation

const
  LARG_SETA = 16;
  SETA_ESQ = #$E2#$80#$B9; { U+2039 }
  SETA_DIR = #$E2#$80#$BA; { U+203A }

type
  TRolagemPagina = class
  private
    FPagina: TTabSheet;
    FPC: TPageControl;   { a aba pode ser mais larga que o ribbon (1368 px fixos) }
    FGrupos: TList;   { TControl: grupos que rolam, na ordem do alLeft }
    FOffset: Integer;
    FEsq, FDir: TButton;   { botao nativo: os grupos sao widgets nativos e cobririam um controle grafico }
    FOldResize, FOldShow, FOldPCResize: TNotifyEvent;
    procedure SetaClick(Sender: TObject);
    procedure PaginaResize(Sender: TObject);
    procedure PCResize(Sender: TObject);
    procedure PaginaShow(Sender: TObject);
  public
    constructor Cria(pg: TTabSheet);
    destructor Destroy; override;
    procedure Atualiza;
  end;

var
  Rolagens: TList = nil;

function Grupo(lista: TList; i: Integer): TControl;
begin
  Result := TControl(lista[i]);
end;

constructor TRolagemPagina.Cria(pg: TTabSheet);
var
  i, j: Integer;
  c: TControl;
begin
  inherited Create;
  FPagina := pg;
  FPC := TPageControl(pg.Parent);
  FGrupos := TList.Create;
  for i := 0 to pg.ControlCount - 1 do
  begin
    c := pg.Controls[i];
    if c.Align = alLeft then
      FGrupos.Add(c);
  end;
  { o alLeft ordena pelo Left do .lfm, nao pela ordem dos controles }
  for i := 1 to FGrupos.Count - 1 do
    for j := i downto 1 do
      if Grupo(FGrupos, j).Left < Grupo(FGrupos, j - 1).Left then
        FGrupos.Exchange(j, j - 1)
      else
        Break;
  for i := 0 to FGrupos.Count - 1 do
    Grupo(FGrupos, i).Align := alNone;

  FEsq := TButton.Create(pg);
  FEsq.Parent := pg;
  FEsq.Caption := SETA_ESQ;
  FEsq.Cursor := crHandPoint;
  FEsq.Visible := False;
  FEsq.OnClick := @SetaClick;

  FDir := TButton.Create(pg);
  FDir.Parent := pg;
  FDir.Caption := SETA_DIR;
  FDir.Cursor := crHandPoint;
  FDir.Visible := False;
  FDir.OnClick := @SetaClick;

  FOldResize := pg.OnResize;
  pg.OnResize := @PaginaResize;
  FOldShow := pg.OnShow;
  pg.OnShow := @PaginaShow;
  { a aba mantem a largura fixa: quem encolhe e o ribbon (PageControl) }
  FOldPCResize := FPC.OnResize;
  FPC.OnResize := @PCResize;
end;

destructor TRolagemPagina.Destroy;
begin
  FGrupos.Free;
  inherited Destroy;
end;

procedure TRolagemPagina.Atualiza;
var
  i, x, total, maxOff, larg, alt: Integer;
  c: TControl;
begin
  { largura visivel: a aba pode ser mais larga que o ribbon na janela }
  larg := Min(FPagina.ClientWidth, FPC.ClientWidth - FPagina.Left);
  if larg < 0 then larg := 0;
  alt := FPagina.ClientHeight;

  total := 0;
  for i := 0 to FGrupos.Count - 1 do
  begin
    c := Grupo(FGrupos, i);
    if c.Visible then
      Inc(total, c.Width);
  end;

  maxOff := Max(0, total - larg);
  FOffset := EnsureRange(FOffset, 0, maxOff);

  x := 0;
  for i := 0 to FGrupos.Count - 1 do
  begin
    c := Grupo(FGrupos, i);
    c.SetBounds(x - FOffset, 0, c.Width, alt);
    if c.Visible then
      Inc(x, c.Width);
  end;

  FEsq.SetBounds(0, 0, LARG_SETA, alt);
  FDir.SetBounds(larg - LARG_SETA, 0, LARG_SETA, alt);
  FEsq.Visible := (total > larg) and (FOffset > 0);
  FDir.Visible := (total > larg) and (FOffset < maxOff);
end;

procedure TRolagemPagina.SetaClick(Sender: TObject);
var
  passo: Integer;
begin
  passo := Max(60, Min(FPagina.ClientWidth, FPC.ClientWidth - FPagina.Left) div 3);
  if Sender = FEsq then
    Dec(FOffset, passo)
  else
    Inc(FOffset, passo);
  Atualiza;
end;

procedure TRolagemPagina.PaginaResize(Sender: TObject);
begin
  if Assigned(FOldResize) then
    FOldResize(Sender);
  Atualiza;
end;

procedure TRolagemPagina.PCResize(Sender: TObject);
begin
  if Assigned(FOldPCResize) then
    FOldPCResize(Sender);
  Atualiza;
end;

procedure TRolagemPagina.PaginaShow(Sender: TObject);
begin
  if Assigned(FOldShow) then
    FOldShow(Sender);
  Atualiza;
end;

procedure RibbonRolagemInstala(pc: TPageControl);
var
  i: Integer;
  r: TRolagemPagina;
begin
  if Rolagens = nil then
    Rolagens := TList.Create;
  for i := 0 to pc.PageCount - 1 do
  begin
    r := TRolagemPagina.Cria(pc.Pages[i]);
    Rolagens.Add(r);
    r.Atualiza;
  end;
end;

procedure RibbonRolagemAtualiza(pc: TPageControl);
var
  i: Integer;
begin
  if Rolagens = nil then Exit;
  for i := 0 to Rolagens.Count - 1 do
    if TRolagemPagina(Rolagens[i]).FPC = pc then
      TRolagemPagina(Rolagens[i]).Atualiza;
end;

procedure LiberaRolagens;
var
  i: Integer;
begin
  if Rolagens = nil then Exit;
  for i := 0 to Rolagens.Count - 1 do
    TObject(Rolagens[i]).Free;
  Rolagens.Free;
  Rolagens := nil;
end;

finalization
  LiberaRolagens;

end.
