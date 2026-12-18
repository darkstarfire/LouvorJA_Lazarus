unit fmNovaVersao;

{ Port de fmNovaVersao.pas/.dfm (Delphi 10.2/VCL + BusinessSkinForm).

  Dialogo "Atualizar Coletanea..." exibido por TfmIndex.verVersao quando a
  versao publicada na web (param 'pt_version') e maior que a do
  executavel. Enquanto este form era stub, o Linux abria uma janela VAZIA de
  320x240 com Caption em branco a cada inicio do programa: o stub so criava
  os dois labels (lblVAtu/lblVNova) e o form ficava sem nenhum conteudo.

  Mapeamentos Delphi->LCL:
  - TbsSkinPanel -> TPanel; TbsSkinStdLabel -> TLabel;
  - TbsSkinButton -> TSpeedButton: no Delphi o botao desenhava icone via
    ImageList=DM.ico_24x24 + ImageIndex, e TButton do LCL nao aceita ImageList;
  - TbsPngImageView (PngImageList=DM.ico_64x64, ImageIndex=4, Center=True) ->
    TImage com o Picture atribuido no FormCreate via DM.ico_64x64.GetBitmap,
    porque TImage nao tem propriedade ImageList;
  - TGridPanel -> TPanel: o LCL nao tem TGridPanel, e no Delphi o Align valia
    relativo a CELULA (col0=110px absoluto, col1=100%). As 4 celulas viraram
    Left/Width gravados + Align alLeft/alClient, criterio ja adotado no
    fmBuscaMusica;
  - TbsSkinOpenDialog descartado (nunca era usado pelo codigo);
  - bsBusinessSkinForm1 descartado (form nativo LCL) -> Position=poScreenCenter
    (PositionInMonitor=bspScreenCenter). A moldura/titulo vinham da skin;
    sem ela, bsNone sem Color/Font deixava a janela TRANSPARENTE em alguns
    compositores (e fonte monoespacada) -> bsDialog + Color=clBtnFace +
    Tahoma, paineis com ParentBackground=False (mesmo padrao do fAtualiza);
  - InternetGetConnectedState (WinINet) -> shim {$IFNDEF MSWINDOWS} local, o
    mesmo padrao de fmArquivosFalta/fmAtualiza;
  - ShellApi (baixa o setup e executa) -> DownloadArquivo + abrirArquivo do
    fmIndex, ja portados.

  Nota de ordem dos controles alTop: no DFM do Delphi os filhos de
  bsSkinPanel3 vem como lbl1, lblMsg, GridPanel4, mas as posicoes Top
  gravadas (15, 43, 103) mostram a ordem visual lbl1, GridPanel4, lblMsg.
  A LCL alinha em ordem de declaracao, entao o .lfm declara nessa ordem. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, Forms, ExtCtrls, ComCtrls, StdCtrls,
  Buttons;

type
  TfNovaVersao = class(TForm)
    bsSkinPanel1: TPanel;
    bsSkinButton2: TSpeedButton;
    bsSkinButton3: TSpeedButton;
    bsSkinPanel2: TPanel;
    Image1: TImage;
    bsSkinPanel3: TPanel;
    lbl1: TLabel;
    GridPanel4: TPanel;
    lbl2: TLabel;
    lblVAtu: TLabel;
    lbl3: TLabel;
    lblVNova: TLabel;
    lblMsg: TLabel;
    progress: TProgressBar;
    Timer1: TTimer;
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure bsSkinButton2Click(Sender: TObject);
    procedure bsSkinButton3Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormActivate(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
  public
    { Linux: pagina do release (GitHub), aberta no navegador no lugar do
      instalador .exe, que so existe no Windows. Preenchida por TfmIndex. }
    urlPagina: string;
  private
    setup_dir: string;
  end;

var
  fNovaVersao: TfNovaVersao;

implementation

{$R *.lfm}

uses
  LCLType, LCLIntf, fmMenu, fmIniciando, dmComponentes;

{$IFNDEF MSWINDOWS}
function InternetGetConnectedState(lpdwFlags: Pointer;
  dwReserved: Cardinal): Boolean;
begin
  Result := True; { TODO UNIX: checagem real de conexao }
end;
{$ENDIF}

procedure TfNovaVersao.bsSkinButton2Click(Sender: TObject);
begin
  close;
end;

procedure TfNovaVersao.bsSkinButton3Click(Sender: TObject);
var
  Flags: Cardinal;
begin
{$IFNDEF MSWINDOWS}
  { Linux: nao ha instalador .exe para baixar. Abre a pagina do release no
    navegador padrao e fecha o dialogo. }
  if (urlPagina <> '') then
    OpenURL(urlPagina);
  close;
  Exit;
{$ENDIF}
  if not (InternetGetConnectedState(@Flags, 0)) then
  begin
    Application.MessageBox(
      PChar('Não foi possível conectar à internet! Verifique sua conexão e ' +
        'tente novamente.'), fmIndex.TITULO, MB_OK + MB_ICONERROR);
    Exit;
  end;

  progress.Visible := true;
  bsSkinButton3.Enabled := false;
  bsSkinButton2.Enabled := false;
  lbl1.Caption := 'Aguarde... atualizando o programa...';

  timer1.Enabled := true;
end;

procedure TfNovaVersao.FormActivate(Sender: TObject);
begin
  progress.Visible := false;
  bsSkinButton3.Enabled := true;
  bsSkinButton2.Enabled := true;
  lbl1.Caption := 'Há uma nova versão disponível de sua coletânea.';
end;

procedure TfNovaVersao.FormCreate(Sender: TObject);
var
  Result: Integer;
  SearchRec: TSearchRec;
  bmp: TBitmap;
begin
  { Icone centralizado: Delphi usava TbsPngImageView (PngImageList=
    DM.ico_64x64, ImageIndex=4, Center=True); TImage do LCL nao tem
    ImageList, entao o bitmap e atribuido uma vez. }
  bmp := TBitmap.Create;
  try
    DM.ico_64x64.GetBitmap(4, bmp);
    Image1.Picture.Assign(bmp);
  finally
    bmp.Free;
  end;

{$IFNDEF MSWINDOWS}
  { Linux: o botao abre a pagina do release, nao baixa o instalador. }
  bsSkinButton3.Caption := ' Abrir página';
{$ENDIF}

  if (DirectoryExists(ExtractFilePath(application.ExeName) + 'setup\Output'))
  then
  begin
    result := FindFirst(ExtractFilePath(application.ExeName) +
      'setup\Output\*.*', faAnyFile, SearchRec);
    While Result = 0 do
    begin
      DeleteFile(ExtractFilePath(application.ExeName) + 'setup\Output\' +
        SearchRec.Name);
      Result := FindNext(SearchRec);
    end;
  end;
end;

procedure TfNovaVersao.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmIndex.FormKeyUp(Sender, Key, Shift);
end;

procedure TfNovaVersao.Timer1Timer(Sender: TObject);
var
  arquivo: string;
  baixado: Boolean;
begin
  timer1.Enabled := false;

  arquivo := fmIndex.dir_temp + '\' + LowerCase(fIniciando.LANG) + '_' +
    fmIndex.param.Strings.Values['setup_name'];
  baixado := fmIndex.DownloadArquivo(
    fmIndex.param.Strings.Values[LowerCase(fIniciando.LANG) + '_download'] +
    '?lang=' + fIniciando.LANG, arquivo);

  if (not FileExists(arquivo)) or (baixado = false) then
  begin
    Application.MessageBox(
      PChar('Não foi possível baixar/executar a atualização do menu!' +
        #13#10 + 'Favor, acesse o site https://louvorja.com.br/ e efetue a ' +
        'instalação manual da nova versão.'),
      fmIndex.TITULO, mb_ok + mb_iconerror);
    Exit;
  end
  else
  begin
    fmIndex.abrirArquivo(arquivo);
    DM.tmrSair.enabled := true;
    Application.Terminate;
  end;
end;

end.
