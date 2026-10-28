unit fmLetra;

{ Port de fmLetra.pas/.dfm (Delphi 10.2/VCL + BusinessSkinForm).

  Janela "Letra da Musica", aberta por TfmIndex.abreLetra (duplo clique em
  musica, busca, hinario etc.). A esquerda lista todas as musicas; a direita
  mostra a letra da musica selecionada, os albuns em que ela aparece, e os
  botoes para abrir a musica como slide (com/sem audio) ou reportar erro.

  Mapeamentos Delphi->LCL:
  - TbsSkinRichEdit -> TMemo (o Localizar/formataTexto do fmMenu ja operam
    sobre TMemo no port; SelStart/SelLength existem);
  - TbsSkinDBLookupListBox -> TDBLookupListBox (KeyField/ListField/
    ListSource; o LCL nao publica RowCount, a altura vem do DFM);
  - TbsSkinDBText -> TDBText (DataField/DataSource);
  - TbsSkinSplitter -> TSplitter; TGridPanel -> TPanel com bounds gravados
    (mesmo criterio dos forms anteriores);
  - TbsSkinScrollBar8 descartado: o TMemo tem barra de rolagem propria;
  - TFDQuery -> TSQLQuery (Database=DM.ADO + Transaction=DM.trDados);
  - bsBusinessSkinForm1 descartado: form nativo LCL. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, DB, sqldb, DBCtrls, StdCtrls,
  ExtCtrls, Buttons;

type
  TfLetra = class(TForm)
    dbLista: TDBLookupListBox;
    sSplitter1: TSplitter;
    sPanel2: TPanel;
    Carregando: TDBText;
    reLetra: TMemo;
    GridPanel1: TPanel;
    txtLocaliz: TEdit;
    bsSkinStdLabel1: TLabel;
    GridPanel2: TPanel;
    tbSlideM: TSpeedButton;
    tbSlideSM: TSpeedButton;
    btErro: TSpeedButton;
    bsSkinPanel1: TPanel;
    bsSkinStdLabel2: TLabel;
    bsSkinDBLookupListBox1: TDBLookupListBox;
    qrBUSCA: TSQLQuery;
    dsBUSCA: TDataSource;
    qrLETRA: TSQLQuery;
    qrALBUNS: TSQLQuery;
    dsALBUNS: TDataSource;
    procedure FormActivate(Sender: TObject);
    procedure tbSlideMClick(Sender: TObject);
    procedure txtLocalizChange(Sender: TObject);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure dbListaClick(Sender: TObject);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure btErroClick(Sender: TObject);
  public
    mMusica_C, mMusica_I, mMusica_A: string;
    id_mus: Integer;
    u_id: integer;
    procedure abreLetra;
  end;

var
  fLetra: TfLetra;

implementation

{$R *.lfm}

uses
  LCLIntf, LCLType, fmMenu, fmIniciando;

procedure TfLetra.FormActivate(Sender: TObject);
begin
  reLetra.Lines.Clear;
  u_id := 0;

  qrBUSCA.Close;
  qrBUSCA.Open;

  { No VCL, KeyValue posiciona o dataset do lookup. No LCL ele apenas marca o
    ItemIndex; por isso posicionamos qrBUSCA explicitamente e, com
    ScrollListDataset, o clique na lista tambem move o dataset (sem isso
    abraLetra releria sempre a musica corrente). }
  if id_mus > 0 then
    qrBUSCA.Locate('ID', id_mus, []);
  dbLista.KeyValue := id_mus;

  abreLetra;
  txtLocaliz.SetFocus;
end;

procedure TfLetra.tbSlideMClick(Sender: TObject);
begin
  fmIndex.abreLetraMusica('BD', '', qrBUSCA.FieldByName('ID').AsInteger,
    (TComponent(Sender).Tag) = 0);
end;

procedure TfLetra.txtLocalizChange(Sender: TObject);
begin
  fmIndex.Localizar(txtLocaliz.Text, reLetra, True);
end;

procedure TfLetra.FormClose(Sender: TObject; var aAction: TCloseAction);
begin
  txtLocaliz.Text := '';
end;

procedure TfLetra.FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  fmIndex.FormKeyUp(Sender, Key, Shift);
end;

procedure TfLetra.abreLetra;
var
  letra: string;
  letra_t: TStringList;
  musicaID: Integer;
  i: Integer;
  igual: Boolean;
begin
  if qrBUSCA.IsEmpty then
    Exit;

  musicaID := qrBUSCA.FieldByName('ID').AsInteger;
  if (u_id = musicaID) then
    Exit;
  u_id := musicaID;

  qrALBUNS.Close;
  qrALBUNS.ParamByName('MUSICA').AsInteger := musicaID;
  qrALBUNS.Open;

  reLetra.Lines.Clear;
  letra_t := TStringList.Create;
  try
    qrLETRA.Close;
    qrLETRA.ParamByName('MUSICA').AsInteger := musicaID;
    qrLETRA.Open;
    while not qrLETRA.Eof do
    begin
      letra := '';
      if (qrLETRA.FieldByName('LETRA_AUX').AsString <> '') then
        letra := letra + '[' + qrLETRA.FieldByName('LETRA_AUX').AsString + '] ';

      letra := letra + qrLETRA.FieldByName('LETRA').AsString;
      letra := StringReplace(letra, #13#10, ' ', [rfIgnoreCase, rfReplaceAll]);
      letra_t.Add(letra);
      qrLETRA.Next;
    end;

    { Delphi comparava TStrings com <>; a LCL nao tem esse operador, entao a
      comparacao e feita linha a linha para nao reatribuir a letra a toa. }
    igual := (reLetra.Lines.Count = letra_t.Count);
    if igual then
      for i := 0 to letra_t.Count - 1 do
        if reLetra.Lines[i] <> letra_t[i] then
        begin
          igual := False;
          Break;
        end;
    if not igual then
      reLetra.Lines.Assign(letra_t);
  finally
    letra_t.Free;
  end;

  fmIndex.formataTexto(reLetra);
  txtLocalizChange(nil);
end;

procedure TfLetra.btErroClick(Sender: TObject);
var
  url: string;
begin
  url := fmIndex.param.Strings.Values['form' + fIniciando.LANG];
  if (url = '') then
    Application.MessageBox(PChar('Não foi possível acessar o formulário de contato! Acesse o formulário em https://louovorja.com.br!'), fmIndex.TITULO, MB_OK + MB_ICONINFORMATION)
  else
    OpenURL(url);
end;

procedure TfLetra.dbListaClick(Sender: TObject);
begin
  { Garante que o dataset acompanhe a selecao mesmo se o widgetset entregar
    o clique antes do SelectionChange do lookup. }
  if dbLista.ItemIndex >= 0 then
    qrBUSCA.Locate('ID', dbLista.KeyValue, []);
  abreLetra;
end;

end.
