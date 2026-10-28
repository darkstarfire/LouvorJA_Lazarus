unit fmMusica;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Variants, Classes, Graphics, Controls, Forms, Dialogs,
  StdCtrls, ExtCtrls, DB, DBGrids, Grids, DBCtrls, ComCtrls,
  LCLType, LCLIntf,
  Bass, dmComponentes, fmMenu;

type
  TfMusica = class(TForm)
    pnlLetra: TPanel;
    imgFundo: TImage;
    lblLetra: TLabel;
    tmrTempo: TTimer;
    pnlAdm: TPanel;
    pnGrid: TPanel;
    dbGrid: TDBGrid;
    ScrollBar1: TScrollBar;
    imgFundoTexto: TImage;
    lblLetra_aux: TLabel;
    lbTempos: TListBox;
    DBGrid1: TDBGrid;
    Button1: TButton;
    Edit1: TEdit;
    btProxGrava: TButton;
    btGravaA: TButton;
    btGravaR: TButton;
    btRefresh: TButton;
    Edit2: TMemo;
    Edit3: TEdit;
    Button2: TButton;
    Button3: TButton;
    Button4: TButton;
    DBMemo1: TDBMemo;
    lbLetras: TListBox;
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure ajustaTexto();
    procedure FormResize(Sender: TObject);
    procedure carregaImagem(dir: string);
    procedure FormActivate(Sender: TObject);
    procedure acaoSlide(acao: string; setPosicao: Boolean = True; ac_album: Boolean = True);
    procedure acaoAlbum(acao: string);
    procedure acaoArquivo(acao: string);
    procedure defineFila(lista: TStringList; indice: Integer);
    procedure irSlide(num: integer);
    procedure slide(setPosicao: Boolean = True);
    procedure btGravaRClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure Error(msg: string);
    procedure tmrTempoTimer(Sender: TObject);
    procedure pauseplay();
    procedure btProxGravaClick(Sender: TObject);
    procedure DBGrid1DrawColumnCell(Sender: TObject; const Rect: TRect;
      DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure btGravaAClick(Sender: TObject);
    procedure refresh();
    procedure carregaTempos();
    procedure carregaSlides();
    procedure carregaMusica();
    procedure carregaAlbum();
    procedure converteTempos();
    procedure slideInfo(p: string);
    procedure cursor();
    function IsNumeric(const str: string): Boolean;
    procedure AplicaIconeJanela(AForm: TCustomForm);
  private
    bass_musica: HSAMPLE;
    bass_channel: HCHANNEL;
    next_time: Integer;
    pause: Boolean;
    letraID: Integer;
    uslide: integer;
    pcTexto: Integer;
    pcTexto_aux: Integer;
    uImagem: string;
    uPosicao: Integer;
    imgPosicao: Integer;
    procedure CreateParams(var Params: TCreateParams); override;
  public
    musicaID, albumID: Integer;
    inicio: Boolean;
    filaArquivos: TStringList;
    filaIndice: Integer;
    audio: Boolean;
    fecharSlides, fecharSlidesRetorno: Boolean;
    tipo, param: string;
    nslide: integer;
    nslideOrdem: integer;
    fMonitor: Integer;
    ult_format: string;
  end;

var
  fMusica: TfMusica;

implementation

procedure TfMusica.acaoAlbum(acao: string);
begin
end;

procedure TfMusica.defineFila(lista: TStringList; indice: Integer);
begin
end;

procedure TfMusica.acaoArquivo(acao: string);
begin
end;

procedure TfMusica.acaoSlide(acao: string; setPosicao: Boolean; ac_album: Boolean);
begin
end;

procedure TfMusica.ajustaTexto();
begin
end;

procedure TfMusica.DBGrid1DrawColumnCell(Sender: TObject; const Rect: TRect;
  DataCol: Integer; Column: TColumn; State: TGridDrawState);
begin
end;

procedure TfMusica.Button1Click(Sender: TObject);
begin
end;

procedure TfMusica.Button2Click(Sender: TObject);
begin
end;

procedure TfMusica.Button3Click(Sender: TObject);
begin
end;

procedure TfMusica.Button4Click(Sender: TObject);
begin
end;

procedure TfMusica.btProxGravaClick(Sender: TObject);
begin
end;

procedure TfMusica.btRefreshClick(Sender: TObject);
begin
end;

procedure TfMusica.btGravaRClick(Sender: TObject);
begin
end;

procedure TfMusica.btGravaAClick(Sender: TObject);
begin
end;

procedure TfMusica.carregaAlbum;
begin
end;

procedure TfMusica.carregaImagem(dir: string);
begin
end;

procedure TfMusica.carregaMusica;
begin
end;

procedure TfMusica.carregaSlides;
begin
end;

procedure TfMusica.carregaTempos;
begin
end;

procedure TfMusica.converteTempos;
begin
end;

procedure TfMusica.CreateParams(var Params: TCreateParams);
begin
  inherited;
end;

procedure TfMusica.cursor;
begin
end;

procedure TfMusica.Error(msg: string);
begin
end;

procedure TfMusica.FormActivate(Sender: TObject);
begin
end;

procedure TfMusica.FormClose(Sender: TObject; var aAction: TCloseAction);
begin
end;

procedure TfMusica.FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
end;

procedure TfMusica.FormResize(Sender: TObject);
begin
end;

procedure TfMusica.irSlide(num: integer);
begin
end;

function TfMusica.IsNumeric(const str: string): Boolean;
begin
  Result := False;
end;

procedure TfMusica.pauseplay();
begin
end;

procedure TfMusica.refresh;
begin
end;

procedure TfMusica.slide(setPosicao: Boolean);
begin
end;

procedure TfMusica.slideInfo(p: string);
begin
end;

procedure TfMusica.tmrTempoTimer(Sender: TObject);
begin
end;

procedure TfMusica.AplicaIconeJanela(AForm: TCustomForm);
begin
end;

end.
