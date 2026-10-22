unit fmArquivosFalta;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Forms, Dialogs, Graphics, ExtCtrls, ComCtrls,
  StdCtrls, Buttons;

type
  TfArquivosFalta = class(TForm)
    pnlTopo: TPanel;
    lbl1: TLabel;
    gpBotoes: TPanel;
    btMarcarTodos: TSpeedButton;
    btDesmarcarTodos: TSpeedButton;
    btInverter: TSpeedButton;
    lvArquivos: TListView;
    gProgresso: TProgressBar;
    pnlBottom: TPanel;
    lblStatus: TLabel;
    btBaixa: TButton;
    btVerifica: TButton;
    btFechar: TButton;
    tmrFecha: TTimer;
    procedure FormActivate(Sender: TObject);
    procedure verificaArquivos();
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure btBaixaClick(Sender: TObject);
    procedure btFecharClick(Sender: TObject);
    procedure tmrFechaTimer(Sender: TObject);
    procedure btMarcarTodosClick(Sender: TObject);
    procedure btDesmarcarTodosClick(Sender: TObject);
    procedure btInverterClick(Sender: TObject);
    procedure btVerificaClick(Sender: TObject);
  private
    alerta: Boolean;
  public
  end;

var
  fArquivosFalta: TfArquivosFalta;

implementation

{$R *.lfm}

uses
  LCLType, fmMenu, dmComponentes, fmIniciando, fmStubs;

{$IFNDEF MSWINDOWS}
function InternetGetConnectedState(lpdwFlags: Pointer;
  dwReserved: Cardinal): Boolean;
begin
  Result := True; { TODO UNIX: checagem real de conexao }
end;
{$ENDIF}

procedure TfArquivosFalta.btVerificaClick(Sender: TObject);
begin
  verificaArquivos();
end;

procedure TfArquivosFalta.btFecharClick(Sender: TObject);
begin
  tmrFecha.Enabled := False;
  alerta := False;
  DM.qrARQUIVOS_SISTEMA.Last;
  tmrFecha.Enabled := True;
end;

procedure TfArquivosFalta.btMarcarTodosClick(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to lvArquivos.Items.Count - 1 do
    lvArquivos.Items[i].Checked := True;
end;

procedure TfArquivosFalta.btDesmarcarTodosClick(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to lvArquivos.Items.Count - 1 do
    lvArquivos.Items[i].Checked := False;
end;

procedure TfArquivosFalta.btInverterClick(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to lvArquivos.Items.Count - 1 do
    lvArquivos.Items[i].Checked := not lvArquivos.Items[i].Checked;
end;

procedure TfArquivosFalta.btBaixaClick(Sender: TObject);
var
  lista: TStringList;
  i: integer;
  Flags: Cardinal;
  Item: TListItem;
begin
  lista := TStringList.Create;
  for i := 0 to lvArquivos.Items.Count - 1 do
  begin
    if (lvArquivos.Items[i].Checked) then
      lista.Add(lvArquivos.Items[i].SubItems[0]);
  end;

  if (lista.Count <= 0) then
  begin
    application.MessageBox(PChar('Nenhum arquivo selecionado!'), fmMenu.fmIndex.titulo,
      mb_ok + MB_ICONEXCLAMATION);
    Exit;
  end;

  if not (InternetGetConnectedState(@Flags, 0)) then
  begin
    application.messagebox(
      PChar('Não foi possível conectar à internet! Verifique sua conexão e ' +
      'tente novamente.'), fmMenu.fmIndex.TITULO, MB_OK + mb_iconerror);
    Exit;
  end;

  fIniciando.AppCreateForm(TfAtualiza, fAtualiza);
  fAtualiza.cancela := False;
  fAtualiza.arquivos := lista;
  fAtualiza.ShowModal;

  lvArquivos.Items.Clear;
  if (fAtualiza.cancela = True) then
  begin
    application.MessageBox(PChar('Operação cancelada!'), fmMenu.fmIndex.titulo,
      mb_ok + MB_ICONEXCLAMATION);
    tmrFecha.Enabled := False;
    alerta := False;
    DM.qrARQUIVOS_SISTEMA.Last;
    tmrFecha.Enabled := True;
  end
  else if (fAtualiza.arquivos_falha.Count > 0) then
  begin
    gProgresso.Position := 0;
    lblStatus.Caption := '';

    gProgresso.Max := fAtualiza.arquivos_falha.Count;
    btBaixa.Enabled := False;
    btVerifica.Enabled := False;
    for i := 0 to fAtualiza.arquivos_falha.Count - 1 do
    begin
      lblStatus.Caption := 'Verificando falhas... ' +
        IntToStr(DM.qrARQUIVOS_SISTEMA.RecNo) + ' / ' +
        IntToStr(DM.qrARQUIVOS_SISTEMA.RecordCount);

      Item := lvArquivos.Items.Add;
      Item.Checked := True;
      Item.Caption := ExtractFileName(fAtualiza.arquivos_falha[i]);
      Item.SubItems.Add(fAtualiza.arquivos_falha[i]);
      Item.SubItems.Add('Falha no Download');

      gProgresso.Position := DM.qrARQUIVOS_SISTEMA.RecNo;
      Application.ProcessMessages;
    end;

    btBaixa.Enabled := True;
    btVerifica.Enabled := True;
    lblStatus.Caption := 'Falha no Download: ' +
      IntToStr(fAtualiza.arquivos_falha.Count);

    application.MessageBox(
      'Alguns arquivos não puderam ser baixados!' + #13#10 +
      'Pode ser que seu firewall ou antivírus esteja impedindo o download. ' +
      'Adicione este programa à lista de exceções ou desative temporariamente ' +
      'o firewall e antivírus, tente novamente.',
      fmMenu.fmIndex.titulo, mb_ok + MB_ICONINFORMATION);
  end
  else
  begin
    if (fAtualiza.erro <> True) then
      application.MessageBox(PChar('Arquivos atualizados com sucesso!'),
        fmMenu.fmIndex.titulo, mb_ok + mb_iconinformation);
    tmrFecha.Enabled := False;
    alerta := False;
    DM.qrARQUIVOS_SISTEMA.Last;
    tmrFecha.Enabled := True;
  end;
end;

procedure TfArquivosFalta.FormActivate(Sender: TObject);
begin
  { Harness de run automatizado (LOUVORJA_AUTOEXIT): o original stub
    auto-fechava; sem isto o MessageBox de verificaArquivos trava o
    ShowModal do tmrVersao e o run nunca termina. Producao nao seta a env. }
  if GetEnvironmentVariable('LOUVORJA_AUTOEXIT') = '1' then
  begin
    ModalResult := mrOk;
    Exit;
  end;
  verificaArquivos();
end;

procedure TfArquivosFalta.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  alerta := True;
  fmMenu.fmIndex.FormKeyUp(Sender, Key, Shift);
end;

procedure TfArquivosFalta.tmrFechaTimer(Sender: TObject);
begin
  lblStatus.Caption := '';
  Close;
end;

procedure TfArquivosFalta.verificaArquivos;
var
  Item: TListItem;
  existe: Boolean;
  a_sim, a_nao: Integer;
  tamanho: Int64;
  url, completo: string;
  usa_mp3: Boolean;
begin
  gpBotoes.Visible := False;

  alerta := True;
  gProgresso.Position := 0;
  lvArquivos.Items.Clear;
  lblStatus.Caption := '';
  a_sim := 0;
  a_nao := 0;

  DM.qrARQUIVOS_SISTEMA.Close;
  DM.qrARQUIVOS_SISTEMA.Open;
  DM.qrARQUIVOS_SISTEMA.First;
  gProgresso.Max := DM.qrARQUIVOS_SISTEMA.RecordCount;
  btBaixa.Enabled := False;
  btVerifica.Enabled := False;
  while not DM.qrARQUIVOS_SISTEMA.Eof do
  begin
    url := DM.qrARQUIVOS_SISTEMA.FieldByName('URL').AsString;
    if (fIniciando.paramexec.Strings.Values['dir_config'] <> '') then
      url := StringReplace(url, 'config' + PathDelim,
        fIniciando.paramexec.Strings.Values['dir_config'] + PathDelim,
        [rfIgnoreCase, rfReplaceAll]);
    { O banco grava URLs com \ (estilo Windows); normaliza para o SO. }
    url := StringReplace(url, '\', PathDelim, [rfReplaceAll]);
    lblStatus.Caption := 'Verificando... ' +
      IntToStr(DM.qrARQUIVOS_SISTEMA.RecNo) + ' / ' +
      IntToStr(DM.qrARQUIVOS_SISTEMA.RecordCount);
    completo := ExtractFilePath(Application.ExeName) + url;
    existe := FileExists(completo);

    { Transicao mp3 -> opus: quem ja tem o .mp3 de mesmo nome nao precisa
      baixar o .opus. O TAMANHO do registro e o do opus, entao nesse caso
      nao faz sentido conferir o tamanho do arquivo. }
    usa_mp3 := False;
    if not existe then
    begin
      usa_mp3 := (fmMenu.fmIndex.audioComAlternativaMp3(completo) <> completo);
      existe := usa_mp3;
    end;

    if not existe then
    begin
      Item := lvArquivos.Items.Add;
      Item.Checked := not existe;
      Item.Caption := DM.qrARQUIVOS_SISTEMA.FieldByName('ARQUIVO').AsString;
      Item.SubItems.Add(url);
      a_nao := a_nao + 1;
      Item.SubItems.Add('Não encontrado');
    end
    else if usa_mp3 then
      a_sim := a_sim + 1
    else if (DM.qrARQUIVOS_SISTEMA.FieldByName('TAMANHO').AsInteger > 0) then
    begin
      tamanho := fmMenu.fmIndex.FileSize(completo);

      if (tamanho >= 0) and
        (tamanho < DM.qrARQUIVOS_SISTEMA.FieldByName('TAMANHO').AsInteger) then
      begin
        Item := lvArquivos.Items.Add;
        Item.Checked := True;
        Item.Caption := DM.qrARQUIVOS_SISTEMA.FieldByName('ARQUIVO').AsString;
        Item.SubItems.Add(url);
        Item.SubItems.Add('Danificado');
        a_nao := a_nao + 1;
      end
      else
        a_sim := a_sim + 1;
    end
    else
      a_sim := a_sim + 1;

    gProgresso.Position := DM.qrARQUIVOS_SISTEMA.RecNo;
    Application.ProcessMessages;
    DM.qrARQUIVOS_SISTEMA.Next;
  end;

  btBaixa.Enabled := True;
  btVerifica.Enabled := True;
  lblStatus.Caption := 'Encontrados: ' + IntToStr(a_sim) + #13#10 +
    'Em falta/danificado(s): ' + IntToStr(a_nao);

  if (alerta) and (a_nao <= 0) then
  begin
    application.MessageBox(
      'Sua coletânea está completa! Nenhum arquivo está faltando.',
      fmMenu.fmIndex.titulo, mb_ok + MB_ICONINFORMATION);
  end
  else if (alerta) then
  begin
    if (application.MessageBox(
      PChar('Sua coletânea possui ' + IntToStr(a_nao) +
      ' arquivo(s) faltando ou danificado(s)!' + #13#10 +
      'Deseja baixar estes arquivos agora? (necessário conexão com a internet)'),
      fmMenu.fmIndex.titulo, mb_yesno + mb_iconquestion) = 6) then
      btBaixaClick(nil);
  end;

  gpBotoes.Visible := True;
end;

end.
