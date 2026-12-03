unit fmMusicaOperador;

{$mode objfpc}{$H+}

interface

uses fmFontes,
  SysUtils, Variants, Classes, Graphics, Controls, Forms, Dialogs,
  StdCtrls, ExtCtrls, DB, DBGrids, Grids, ComCtrls, Buttons,
  LCLType, LCLIntf,
  fmCommon;

type
  TfMusicaOperador = class(TForm)
    Panel2: TPanel;
    DBGrid1: TDBGrid;
    ScrollBar1: TScrollBar;
    Panel: TPanel;
    pnlLetra: TPanel;
    imgFundo: TImage;
    imgFundoTexto: TImage;
    lblLetra: TLabel;
    lblLetra_aux: TLabel;
    pnlProgress: TPanel;
    gSlide: TProgressBar;
    Panel3: TPanel;
    gSlideTotal: TProgressBar;
    lblTempo: TLabel;
    GridPanel2: TPanel;
    bsSkinSpeedButton1: TSpeedButton;
    btPausePlay: TSpeedButton;
    bsSkinSpeedButton3: TSpeedButton;
    bsSkinSpeedButton4: TSpeedButton;
    bsSkinSpeedButton5: TSpeedButton;
    Panel1: TPanel;
    lblSlides: TLabel;
    pnlInfo: TPanel;
    pnlErroMsg: TPanel;
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormActivate(Sender: TObject);
    procedure DBGrid1KeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure DBGrid1KeyPress(Sender: TObject; var Key: Char);
    procedure DBGrid1DrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure DBGrid1CellClick(Column: TColumn);
    procedure FormResize(Sender: TObject);
    procedure bsSkinSpeedButton1Click(Sender: TObject);
    procedure btPausePlayClick(Sender: TObject);
    procedure bsSkinSpeedButton3Click(Sender: TObject);
    procedure bsSkinSpeedButton4Click(Sender: TObject);
    procedure bsSkinSpeedButton5Click(Sender: TObject);
    procedure FormMouseWheelDown(Sender: TObject; Shift: TShiftState;
      MousePos: TPoint; var Handled: Boolean);
    procedure FormMouseWheelUp(Sender: TObject; Shift: TShiftState;
      MousePos: TPoint; var Handled: Boolean);
  private
    procedure CreateParams(var Params: TCreateParams); override;
  public
    inicio: Boolean;
    recno: Integer;
  end;

var
  fMusicaOperador: TfMusicaOperador;

implementation

{$R *.lfm}

uses fmMusica, fmMenu, dmComponentes, fmIniciando;

{ TfMusicaOperador }

procedure TfMusicaOperador.bsSkinSpeedButton1Click(Sender: TObject);
begin
  TfMusica(fMusica).acaoSlide('ant');
end;

procedure TfMusicaOperador.btPausePlayClick(Sender: TObject);
begin
  TfMusica(fMusica).pauseplay;
end;

procedure TfMusicaOperador.bsSkinSpeedButton3Click(Sender: TObject);
begin
  TfMusica(fMusica).acaoSlide('prox');
end;

procedure TfMusicaOperador.bsSkinSpeedButton4Click(Sender: TObject);
begin
  TfMusica(fMusica).acaoSlide('ult');
end;

procedure TfMusicaOperador.bsSkinSpeedButton5Click(Sender: TObject);
begin
  TfMusica(fMusica).acaoSlide('pri');
end;

procedure TfMusicaOperador.CreateParams(var Params: TCreateParams);
begin
  inherited;
  if (fmIndex.ckMesmaJanela.Checked = True) then Exit;
  if (fmIndex.lerParam('Musicas', 'ModoOperador', '1') = '1') then
    Params.WndParent := 0;
end;

procedure TfMusicaOperador.DBGrid1CellClick(Column: TColumn);
begin
  if (fMusica = nil) then Exit;
  TfMusica(fMusica).irSlide(DM.cdsSLIDE_MUSICA.RecNo);
end;

procedure TfMusicaOperador.DBGrid1DrawColumnCell(Sender: TObject; const Rect: TRect;
  DataCol: Integer; Column: TColumn; State: TGridDrawState);
var
  R: TRect;
begin
  { O grid e pintado antes de o fmMusica existir (abreLetraMusica mostra o
    operador primeiro e cria a projecao depois). Sem esta guarda o acesso a
    fMusica.nslide derruba o abreLetraMusica e a musica nao carrega. }
  if (fMusica = nil) or (not DM.cdsSLIDE_MUSICA.Active)
    or (DM.cdsSLIDE_MUSICA.RecordCount = 0) then
    Exit;

  if DM.cdsSLIDE_MUSICA.RecNo = 1 then
    DBGrid1.Canvas.Font.Color := $02AC3F6;
  DBGrid1.Canvas.Brush.Color := $00353535;

  if DM.cdsSLIDE_MUSICA.RecNo = fMusica.nslide then
  begin
    DBGrid1.Canvas.Brush.Color := $00FFFFFF;
    DBGrid1.Canvas.Font.Color := $00353535;
  end;

  R := Rect;
  Dec(R.Bottom, 0);
  R.Top := R.Top + 10;
  R.Left := R.Left + 10;

  if Column.Index = 0 then
  begin
    DBGrid1.Canvas.FillRect(Rect);
    DrawText(DBGrid1.Canvas.Handle, PChar(IntToStr(DM.cdsSLIDE_MUSICA.RecNo)),
      Length(IntToStr(DM.cdsSLIDE_MUSICA.RecNo)), R, DT_WORDBREAK);
  end
  else if Column.Field = DM.cdsSLIDE_MUSICA.FieldByName('LETRA_UCASE') then
  begin
    DBGrid1.Canvas.FillRect(Rect);
    DrawText(DBGrid1.Canvas.Handle,
      PChar(DM.cdsSLIDE_MUSICA.FieldByName('LETRA_UCASE').AsString),
      Length(DM.cdsSLIDE_MUSICA.FieldByName('LETRA_UCASE').AsString), R, DT_WORDBREAK);
  end;
end;

{ A coluna do texto tinha 387px (como no Delphi), maior que a lista visivel
  (281px): aparecia uma rolagem horizontal. A coluna passa a ocupar a largura
  visivel e a lista rola so na vertical. }
procedure TfMusicaOperador.FormResize(Sender: TObject);
var
  largura: Integer;
begin
  if DBGrid1.Columns.Count < 2 then Exit;
  DBGrid1.ScrollBars := ssVertical;
  largura := DBGrid1.ClientWidth - DBGrid1.Columns[0].Width;
  if largura > 0 then
    DBGrid1.Columns[1].Width := largura;

  { O operador abre maximizado e o gerenciador de janelas aplica o tamanho
    de forma assincrona (e o usuario pode redimensionar): refaz o texto e o
    fundo com o tamanho atual. }
  if Visible and (fMusica <> nil) and TfMusica(fMusica).Visible then
  begin
    TfMusica(fMusica).ajustaTexto;
    TfMusica(fMusica).ReajustaFundoOperador;
  end;
end;

procedure TfMusicaOperador.DBGrid1KeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  Key := 0;
end;

procedure TfMusicaOperador.DBGrid1KeyPress(Sender: TObject; var Key: Char);
begin
  Key := #0;
end;

procedure TfMusicaOperador.FormActivate(Sender: TObject);
begin
  SubstituiFontesAusentes(Self);
  DBGrid1.GridLineColor := 5395026;
  if GetEnvironmentVariable('LOUVORJA_DIAG_TEXTO') = '1' then
    WriteLn(StdErr, 'DIAGOPER activate grid=', DBGrid1.Left, ',', DBGrid1.Top, ',',
      DBGrid1.Width, 'x', DBGrid1.Height, ' vis=', DBGrid1.Visible,
      ' ds_active=', (DBGrid1.DataSource <> nil) and (DBGrid1.DataSource.DataSet <> nil) and DBGrid1.DataSource.DataSet.Active,
      ' recs=', DM.dsSLIDE_MUSICA.DataSet.RecordCount, ' rowh=', DBGrid1.DefaultRowHeight,
      ' lblLetra=', lblLetra.Width, 'x', lblLetra.Height, ' fonte_grid=', DBGrid1.Font.Name, ' ', DBGrid1.Font.Height,
      ' DIN_no_sistema=', Screen.Fonts.IndexOf('DIN Condensed'), ' Arial_Narrow=', Screen.Fonts.IndexOf('Arial Narrow'));

  if (fmIndex.lerParam('Musicas', 'ModoOperador', '1') <> '1') then
  begin
    AlphaBlend := True;
    AlphaBlendValue := 0;
  end;

  if not inicio then
  begin
    inicio := True;
    recno := 0;
    Tag := 1;
  end;
end;

procedure TfMusicaOperador.FormClose(Sender: TObject; var aAction: TCloseAction);
begin
  if (fmIndex.lerParam('Musicas', 'ModoOperador', '1') <> '1') then
  begin
    Tag := 0;
    if fMusica <> nil then
    begin
      TfMusica(fMusica).fecharSlides := True;
      TfMusica(fMusica).Close;
    end;
  end
  else
  begin
    if Tag = 1 then
    begin
      if (Application.MessageBox(PChar('Ao fechar esta tela, os slides também serão fechados! Deseja fechar os slides?'), fmIndex.TITULO, MB_YESNO + MB_ICONQUESTION) <> mrYes) then
      begin
        Abort;
        Exit;
      end;
      Tag := 0;
    end;
    if fMusica <> nil then
    begin
      TfMusica(fMusica).fecharSlides := True;
      TfMusica(fMusica).Close;
    end;
  end;
end;

procedure TfMusicaOperador.FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  fmIndex.FormKeyUp(Sender, Key, Shift);
end;

procedure TfMusicaOperador.FormMouseWheelDown(Sender: TObject; Shift: TShiftState;
  MousePos: TPoint; var Handled: Boolean);
begin
  fmIndex.MouseWheel('Down', Sender, Shift, MousePos, Handled);
end;

procedure TfMusicaOperador.FormMouseWheelUp(Sender: TObject; Shift: TShiftState;
  MousePos: TPoint; var Handled: Boolean);
begin
  fmIndex.MouseWheel('Up', Sender, Shift, MousePos, Handled);
end;

end.
