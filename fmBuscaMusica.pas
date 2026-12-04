unit fmBuscaMusica;

{ Port de fmBuscaMusica.pas/.dfm (Delphi 10.2/VCL + BusinessSkinForm).

  Janela "Busca de Músicas" aberta pelo quick-access button "Busca Rápida"
  do ribbon (bsRibbon1Buttons0Click) e pelo Ctrl+F (fmMenu.pas). Ela devolve
  `id` da música selecionada; quem chamou abre a letra via abreLetraMusica.

  Mapeamentos Delphi->LCL:
  - TbsSkinEdit -> TEdit; TbsSkinStdLabel -> TLabel;
  - TbsSkinDBGrid -> TDBGrid (o LCL tem scrollbar proprio -> bsSkinScrollBar7
    descartado, mesmo criterio do fmArquivosFalta);
  - TbsSkinStatusBar/TbsSkinStatusPanel -> TPanel + TLabel (alRight + alClient);
  - TGridPanel -> TPanel: o LCL nao tem TGridPanel, e no Delphi o Align valia
    relativo a CELULA. Aqui as margens de 30px (colunas absolutas) foram
    preservadas com Left/Width gravados + Anchors akLeft/akRight (a coluna do
    meio era ssPercent = 100%, entao estica no resize);
  - TFDQuery -> TSQLQuery (Database=DM.ADO + Transaction=DM.trDados, padrao
    ja usado pelo qrBUSCA identico do fmTransmitir);
  - bsBusinessSkinForm1 descartado (form nativo LCL) -> Position=poScreenCenter
    (PositionInMonitor = bspScreenCenter);
  - TPngImage + DM.ico_16x16.PngImages[i].PngImage -> TBitmap +
    DM.ico_16x16.GetBitmap (padrao de DBGridDrawColumnCell do fmMenu). }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, DB, sqldb, Grids, DBGrids,
  ExtCtrls, StdCtrls;

type
  TfBuscaMusica = class(TForm)
    GridPanel3: TPanel;
    txtBusca: TEdit;
    bsSkinStdLabel5: TLabel;
    DBGrid1: TDBGrid;
    qrBUSCA: TSQLQuery;
    dsBUSCA: TDataSource;
    stBusca: TPanel;
    stBusca_0: TLabel;
    stBusca_1: TLabel;
    procedure txtBuscaChange(Sender: TObject);
    procedure FormActivate(Sender: TObject);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure txtBuscaKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure txtBuscaKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure DBGrid1DblClick(Sender: TObject);
    procedure txtBuscaKeyPress(Sender: TObject; var Key: Char);
    procedure DBGrid1KeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormResize(Sender: TObject);
    procedure DBGrid1DrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure dsBUSCADataChange(Sender: TObject; Field: TField);
  public
    id: integer;
    FIDSelecionado: Integer;
  end;

var
  fBuscaMusica: TfBuscaMusica;

implementation

{$R *.lfm}

uses
  LCLType, fmMenu, dmComponentes;

procedure TfBuscaMusica.DBGrid1DblClick(Sender: TObject);
begin
  if FIDSelecionado <> 0 then
  begin
    id := FIDSelecionado;
    close;
  end;
end;

procedure TfBuscaMusica.DBGrid1DrawColumnCell(Sender: TObject;
  const Rect: TRect; DataCol: Integer; Column: TColumn;
  State: TGridDrawState);
var
  icone: TBitmap;
  fixRect: TRect;
begin
  Canvas.Brush.Style := bsClear;
  if (qrBUSCA.fieldbyname('TIPO_WEB').AsString = 'S') and (Column.FieldName = 'ICONE1') then
  begin
    icone := TBitmap.Create;
    try
      DM.ico_16x16.GetBitmap(82, icone);
      fixRect := Rect;
      fixRect.Top := Rect.Top + 1;
      fixRect.Bottom := Rect.Top + 17;
      fixRect.Left := Rect.Left + 1;
      fixRect.Right := Rect.Left + 17;
      //TDBGrid(Sender).Canvas.CopyMode := cmMergeCopy;
      TDBGrid(Sender).Canvas.StretchDraw(fixRect, icone);
    except
      FreeAndNil(icone);
    end;
  end;
  if (qrBUSCA.fieldbyname('TIPO_PERSO').AsString = 'S') and (Column.FieldName = 'ICONE1') then
  begin
    icone := TBitmap.Create;
    try
      DM.ico_16x16.GetBitmap(37, icone);
      fixRect := Rect;
      fixRect.Top := Rect.Top + 1;
      fixRect.Bottom := Rect.Top + 17;
      fixRect.Left := Rect.Left + 1;
      fixRect.Right := Rect.Left + 17;
      //TDBGrid(Sender).Canvas.CopyMode := cmMergeCopy;
      TDBGrid(Sender).Canvas.StretchDraw(fixRect, icone);
    except
      FreeAndNil(icone);
    end;
  end;
  if (qrBUSCA.fieldbyname('URL_INSTRUMENTAL').AsString <> '') and (Column.FieldName = 'ICONE2') then
  begin
    icone := TBitmap.Create;
    try
      DM.ico_16x16.GetBitmap(103, icone);
      fixRect := Rect;
      fixRect.Top := Rect.Top + 1;
      fixRect.Bottom := Rect.Top + 17;
      fixRect.Left := Rect.Left + 1;
      fixRect.Right := Rect.Left + 17;
      //TDBGrid(Sender).Canvas.CopyMode := cmMergeCopy;
      TDBGrid(Sender).Canvas.StretchDraw(fixRect, icone);
    except
      FreeAndNil(icone);
    end;
  end;
end;

procedure TfBuscaMusica.FormActivate(Sender: TObject);
begin
  id := -1;
  FIDSelecionado := 0;
  txtBusca.Text := '';
  txtBuscaChange(Sender);
end;

procedure TfBuscaMusica.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  { Se houver um único resultado e apertar Enter em qualquer lugar do form,
    executar a seleção (comportamento do Delphi). }
  if (Key = 13) and (qrBUSCA.RecordCount = 1) then
  begin
    Key := 0;
    DBGrid1DblClick(Sender);
  end;
end;

procedure TfBuscaMusica.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmIndex.FormKeyUp(Sender, Key, Shift);
end;

procedure TfBuscaMusica.FormResize(Sender: TObject);
begin
  { Port: a coluna Musica preenche a largura pelo AutoFillColumns da grade
    (SizePriority no .lfm), que desconta a barra de rolagem vertical e as
    linhas de grade. A conta do Delphi (Width - demais colunas) usava a
    largura externa e empurrava a ultima coluna para fora da area visivel. }
end;

procedure TfBuscaMusica.txtBuscaChange(Sender: TObject);
var
  valor: string;
  nr: integer;
  c: integer;
begin
  { Port: a coluna Musica preenche a largura pelo AutoFillColumns da grade
    (SizePriority no .lfm), que desconta a barra de rolagem vertical e as
    linhas de grade. A conta do Delphi (Width - demais colunas) usava a
    largura externa e empurrava a ultima coluna para fora da area visivel. }
  valor := trim(txtBusca.Text);
  stBusca_0.caption := '';
  if trim(valor) <> '' then
  begin
    val(txtBusca.Text, nr, c);
    if c = 0 then
    begin
      stBusca_0.caption := 'Buscando hino n'#243': ' + valor;
    end
    else
    begin
      stBusca_0.caption := 'Buscando m'#250'sica nome: ''' + valor + '''';
    end;
  end;

  qrBUSCA.Close;
  qrBUSCA.ParamByName('VALOR').AsString := fmIndex.termo_busca(valor);
  qrBUSCA.Open;

  stBusca_1.caption := fmIndex.qtItens(qrBUSCA, 'm'#250'sica encontrada',
    'm'#250'sicas encontrados', 'Nenhuma m'#250'sica encontrado');
  fmIndex.corCampoBusca(qrBUSCA, txtBusca, DBGrid1);
  { Port: a coluna Musica preenche a largura pelo AutoFillColumns da grade
    (SizePriority no .lfm), que desconta a barra de rolagem vertical e as
    linhas de grade. A conta do Delphi (Width - demais colunas) usava a
    largura externa e empurrava a ultima coluna para fora da area visivel. }

  { Seleciona a primeira linha (FIDSelecionado via dsBUSCADataChange) para
    que Enter no campo execute o primeiro resultado. O foco FICA no campo:
    o dbGrid1.SetFocus que havia aqui (nao existe no Delphi) tirava o foco
    a cada tecla, ja no primeiro caractere. Para ir a lista: seta para
    baixo (txtBuscaKeyDown) ou Tab. }
  if qrBUSCA.RecordCount > 0 then
    qrBUSCA.First;
end;

procedure TfBuscaMusica.txtBuscaKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  { Seta para baixo no campo: leva o foco a lista (na linha selecionada,
    a primeira); dali as setas navegam e Enter executa. }
  if (Key = VK_DOWN) and (Shift = []) and qrBUSCA.Active and
     (qrBUSCA.RecordCount > 0) and dbGrid1.CanFocus then
  begin
    Key := 0;
    dbGrid1.SetFocus;
  end;
end;

procedure TfBuscaMusica.txtBuscaKeyPress(Sender: TObject; var Key: Char);
begin
  if Key = #13 then
  begin
    Key := #0;
    DBGrid1DblClick(Sender);
  end;
end;

procedure TfBuscaMusica.DBGrid1KeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key = 13 then
  begin
    Key := 0;
    DBGrid1DblClick(Sender);
  end;
end;

procedure TfBuscaMusica.txtBuscaKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmIndex.edtKeyUp(Sender, Key, Shift);
end;

procedure TfBuscaMusica.dsBUSCADataChange(Sender: TObject; Field: TField);
begin
  if (dsBUSCA.DataSet <> nil) and dsBUSCA.DataSet.Active then
    FIDSelecionado := dsBUSCA.DataSet.FieldByName('ID').AsInteger;
end;

end.
