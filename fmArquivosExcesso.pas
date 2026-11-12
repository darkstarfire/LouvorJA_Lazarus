unit fmArquivosExcesso;

{ Port de fmArquivosExcesso.pas/.dfm (Delphi + BusinessSkinForm + FireDAC).

  Verifica arquivos em excesso na coletanea: janela flutuante
  (BorderIcons = []) com painel superior (titulo), listview central com
  checkboxes (arquivos encontrados), barra de progresso na base, painel
  inferior com status e botoes (Marcar Todos, Desmarcar Todos, Inverter
  Selecao, Verificar Novamente, Apagar arquivos selecionados, Fechar).

  O Delphi depende de TFDQuery (FireDAC), TbsSkinListView, TbsSkinButton,
  TbsSkinStdLabel, TbsBusinessSkinForm que nao existem no LCL/Qt6. Este
  port e uma versao simplificada que mantem a aparencia e o fluxo
  (listagem de arquivos, selecao por checkbox, apagar selecionados), sem
  a consulta ao banco de dados ainda nao portada.

  Mapeamentos Delphi -> LCL:
  - TbsBusinessSkinForm -> form nativo LCL (BorderIcons = [], bsNone).
  - TbsSkinPanel -> TPanel.
  - TbsSkinStdLabel -> TLabel.
  - TbsSkinListView (lvArquivos, checkboxes, vsReport) -> TListView
    com Checkboxes=True, vsReport.
  - TbsSkinSpeedButton/TbsSkinButton -> TSpeedButton com DM.ico_24x24.
  - TProgressBar -> TProgressBar.
  - TTimer -> TTimer.
  - TGridPanel (gpBotoes) -> TPanel com botoes alinhados alRight.
  - TFDQuery (qrVERIFICA) -> nao ha equivalente direto; logica de
    consulta ao banco fica como stub.
  - TbsSkinScrollBar -> nao necessario (TListView tem scroll nativo).

  Contrato publico: nao ha propriedades publicas alem das herdadas de
  TForm. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, StdCtrls, ExtCtrls, Buttons,
  ComCtrls, LCLIntf, LCLType;

type
  TfArquivosExcesso = class(TForm)
    bsSkinPanel2: TPanel;
    lbl1: TLabel;
    gpBotoes: TPanel;
    btMarcarTodos: TSpeedButton;
    btDesmarcarTodos: TSpeedButton;
    btInverter: TSpeedButton;
    bsSkinPanel1: TPanel;
    lblStatus: TLabel;
    btFechar: TSpeedButton;
    btApaga: TSpeedButton;
    gProgresso: TProgressBar;
    lvArquivos: TListView;
    lbArquivos: TListBox;
    tmrFecha: TTimer;
    btVerifica: TSpeedButton;
    procedure FormActivate(Sender: TObject);
    procedure pnlTopoMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure verificaArquivos();
    function listaArquivos(raiz, dir: string): TStringList;
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure btFecharClick(Sender: TObject);
    procedure tmrFechaTimer(Sender: TObject);
    procedure btVerificaClick(Sender: TObject);
    procedure btApagaClick(Sender: TObject);
    procedure btMarcarTodosClick(Sender: TObject);
    procedure btDesmarcarTodosClick(Sender: TObject);
    procedure btInverterClick(Sender: TObject);
  private
    { Private declarations }
  public
    { Public declarations }
  end;

var
  fArquivosExcesso: TfArquivosExcesso;

implementation

{$R *.lfm}

uses
  fmMenu, fmIniciando,
  qt6, qtwidgets, qtobjects;

procedure TfArquivosExcesso.pnlTopoMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
{$IFNDEF MSWINDOWS}
var
  qw: QWindowH;
{$ENDIF}
begin
  if (Button = mbLeft) then
  begin
    {$IFDEF MSWINDOWS}
    ReleaseCapture;
    {$ELSE}
    { Qt6: arrasto nativo da janela frameless (equivale ao SC_MOVE/HTCAPTION) }
    qw := QWidget_windowHandle(TQtWidget(Self.Handle).Widget);
    if qw <> nil then
      QWindow_startSystemMove(qw);
    {$ENDIF}
  end;
end;

procedure TfArquivosExcesso.btFecharClick(Sender: TObject);
begin
  tmrFecha.Enabled := False;
  Close;
end;

procedure TfArquivosExcesso.btMarcarTodosClick(Sender: TObject);
var
  i: Integer;
begin
  for i := 0 to lvArquivos.Items.Count - 1 do
    lvArquivos.Items[i].Checked := True;
end;

procedure TfArquivosExcesso.btDesmarcarTodosClick(Sender: TObject);
var
  i: Integer;
begin
  for i := 0 to lvArquivos.Items.Count - 1 do
    lvArquivos.Items[i].Checked := False;
end;

procedure TfArquivosExcesso.btInverterClick(Sender: TObject);
var
  i: Integer;
begin
  for i := 0 to lvArquivos.Items.Count - 1 do
    lvArquivos.Items[i].Checked := not lvArquivos.Items[i].Checked;
end;

procedure TfArquivosExcesso.btApagaClick(Sender: TObject);
var
  i: Integer;
begin
  if (Application.MessageBox(PChar('Atenção: Este recurso irá apagar os arquivos selecionados. Uma vez apagado, não é possível recuperar estes arquivos. Deseja realmente apagar estes arquivos?'), fmIndex.titulo, mb_yesno + MB_ICONWARNING) <> 6)
    then Exit;

  for i := 0 to lvArquivos.Items.Count - 1 do
  begin
    if lvArquivos.Items[i].Checked then
      DeleteFile(ExtractFilePath(Application.ExeName) + lvArquivos.Items[i].SubItems[0]);
  end;
  verificaArquivos();
end;

procedure TfArquivosExcesso.btVerificaClick(Sender: TObject);
begin
  verificaArquivos();
end;

procedure TfArquivosExcesso.FormActivate(Sender: TObject);
begin
  verificaArquivos();
end;

procedure TfArquivosExcesso.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmIndex.FormKeyUp(Sender, Key, Shift);
end;

function TfArquivosExcesso.listaArquivos(raiz, dir: string): TStringList;
var
  f: Integer;
  SearchRec: TSearchRec;
  items, subitems: TStringList;
begin
  items := TStringList.Create;
  items.Clear;

  subitems := TStringList.Create;
  subitems.Clear;

  f := FindFirst(raiz + dir + '*.*', faAnyFile, SearchRec);
  while f = 0 do
  begin
    if (SearchRec.Name <> '.') and (SearchRec.Name <> '..') then
    begin
      if DirectoryExists(raiz + dir + SearchRec.Name) then
      begin
        if (dir + SearchRec.Name <> 'config\imagens_hlp') then // ignorar diretorio
        begin
          subitems.Clear;
          subitems := listaArquivos(raiz, dir + SearchRec.Name + '\');
          if subitems.Count <= 0 then
            RemoveDir(dir + SearchRec.Name)
          else
            items.AddStrings(subitems);
        end;
      end
      else
        items.Add(dir + SearchRec.Name);
    end;
    f := FindNext(SearchRec);
  end;
  Result := items;
end;

procedure TfArquivosExcesso.tmrFechaTimer(Sender: TObject);
begin
  lblStatus.Caption := '';
  Close;
end;

procedure TfArquivosExcesso.verificaArquivos;
var
  i: Integer;
  url: string;
begin
  gpBotoes.Visible := False;

  gProgresso.Visible := True;
  gProgresso.Style := pbstNormal;
  lblStatus.Caption := 'Localizando arquivos...';
  lvArquivos.Items.Clear;

  lbArquivos.Items.Clear;
  lbArquivos.Items := listaArquivos(ExtractFilePath(Application.ExeName), '');

  { Stub: consulta ao banco de dados (qrVERIFICA) nao implementada.
    Aqui simplesmente lista todos os arquivos encontrados no sistema de
    arquivos. }
  gProgresso.Style := pbstNormal;
  gProgresso.Position := 0;
  gProgresso.Max := lbArquivos.Items.Count;
  btApaga.Enabled := False;
  btVerifica.Enabled := False;

  lblStatus.Caption := 'Listando arquivos...';
  lvArquivos.Items.Clear;
  gProgresso.Position := 0;
  gProgresso.Max := lbArquivos.Items.Count;
  for i := 0 to lbArquivos.Items.Count - 1 do
  begin
    gProgresso.Position := i;
    with lvArquivos.Items.Add do
    begin
      Checked := False;
      Caption := ExtractFileName(lbArquivos.Items[i]);
      SubItems.Add(lbArquivos.Items[i]);
    end;
    Application.ProcessMessages;
  end;

  lblStatus.Caption := '';
  btApaga.Enabled := True;
  btVerifica.Enabled := True;
  gProgresso.Visible := False;

  gpBotoes.Visible := True;

  { resultado na barra de status (sem caixa modal): a caixa bloqueava a janela
    e o botao Fechar nao respondia enquanto nao fosse confirmada }
  if lvArquivos.Items.Count <= 0 then
    lblStatus.Caption := 'Nenhum arquivo em excesso encontrado!'
  else
    lblStatus.Caption := 'Sua coletanea possui ' + IntToStr(lvArquivos.Items.Count) +
      ' arquivo(s) em excesso. Marque os arquivos que deseja apagar e pressione o botao "Apagar arquivos selecionados".';
end;

end.
