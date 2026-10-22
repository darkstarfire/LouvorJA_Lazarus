unit fmFavoritos;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, DBGrids, ExtCtrls, Buttons;

type
  TfFavoritos = class(TForm)
    dbFavoritos: TDBGrid;
    pnlBotoes: TPanel;
    Image1: TSpeedButton;
    imgFavBtDown: TSpeedButton;
    imgFavBtUp: TSpeedButton;
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure Image1Click(Sender: TObject);
    procedure imgFavBtUpClick(Sender: TObject);
    procedure imgFavBtDownClick(Sender: TObject);
  end;

var
  fFavoritos: TfFavoritos;

implementation

{$R *.lfm}

uses
  LCLType, fmMenu, dmComponentes;

procedure TfFavoritos.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmIndex.FormKeyUp(Sender, Key, Shift);
end;

procedure TfFavoritos.Image1Click(Sender: TObject);
var
  nome: string;
begin
  if DM.cdsFavoritos.RecordCount <= 0 then
    Exit;

  nome := DM.cdsFavoritos.FieldByName('NOME').AsString;

  DM.cdsFavoritos.Delete;

  fmIndex.carregaFavoritos();
  application.messagebox(PChar('Página ''' + nome +
    ''' removida com sucesso dos favoritos!'), fmIndex.TITULO,
    MB_OK + MB_ICONINFORMATION);
end;

procedure TfFavoritos.imgFavBtDownClick(Sender: TObject);
var
  id, nid: string;
  ordem, nordem: integer;
begin
  if DM.cdsFavoritos.RecordCount <= 0 then
    Exit;
  if DM.cdsFavoritos.RecNo >= DM.cdsFavoritos.RecordCount then
    Exit;

  id := DM.cdsFavoritos.FieldByName('ID').AsString;
  ordem := DM.cdsFavoritos.fieldbyname('ORDEM').AsInteger;

  DM.cdsFavoritos.Next;
  nid := DM.cdsFavoritos.fieldbyname('ID').AsString;
  nordem := DM.cdsFavoritos.fieldbyname('ORDEM').AsInteger;

  DM.cdsFavoritos.Edit;
  DM.cdsFavoritos.FieldByName('ORDEM').Value := ordem;
  DM.cdsFavoritos.Post;

  DM.cdsFavoritos.Locate('ID', id, []);
  DM.cdsFavoritos.Edit;
  DM.cdsFavoritos.FieldByName('ORDEM').Value := nordem;
  DM.cdsFavoritos.Post;

  fmIndex.carregaFavoritos();
end;

procedure TfFavoritos.imgFavBtUpClick(Sender: TObject);
var
  id, nid: string;
  ordem, nordem: integer;
begin
  if DM.cdsFavoritos.RecordCount <= 0 then
    Exit;
  if DM.cdsFavoritos.RecNo <= 1 then
    Exit;

  id := DM.cdsFavoritos.FieldByName('ID').AsString;
  ordem := DM.cdsFavoritos.fieldbyname('ORDEM').AsInteger;

  DM.cdsFavoritos.Prior;
  nid := DM.cdsFavoritos.fieldbyname('ID').AsString;
  nordem := DM.cdsFavoritos.fieldbyname('ORDEM').AsInteger;

  DM.cdsFavoritos.Edit;
  DM.cdsFavoritos.FieldByName('ORDEM').Value := ordem;
  DM.cdsFavoritos.Post;

  DM.cdsFavoritos.Locate('ID', id, []);
  DM.cdsFavoritos.Edit;
  DM.cdsFavoritos.FieldByName('ORDEM').Value := nordem;
  DM.cdsFavoritos.Post;

  fmIndex.carregaFavoritos();
end;

end.
