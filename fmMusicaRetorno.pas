unit fmMusicaRetorno;
{ Port de TfMusicaRetorno (Delphi/VCL) para Lazarus/LCL Qt6.

  Segunda tela de projecao ("Modo Retorno"): mostra a letra atual, a proxima
  letra e o progresso do audio. O fmMusica alimenta os labels/gauges em
  ajustaTexto/slide/tmrTempoTimer quando o parametro Musicas/ModoRetorno = 1.

  Diferencas do port:
  - TbsSkinStdLabel/TbsSkinLabel -> TLabel; TbsSkinGauge -> TProgressBar
    (Min/Max/Position em vez de MinValue/MaxValue/Value);
  - TGridPanel -> TPanel, com os filhos posicionados por Left/Top/Width/Height
    gravados no DFM (sem Align por celula);
  - TForm do LCL nao tem TransparentColor; AlphaBlend continua valendo. }

{$mode objfpc}{$H+}

interface

uses fmFontes,
  SysUtils, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls,
  ComCtrls, LCLType;

type
  TfMusicaRetorno = class(TForm)
    Panel: TPanel;
    pnlProgress: TPanel;
    gSlide: TProgressBar;
    gSlideTotal: TProgressBar;
    lblTempo: TLabel;
    Panel2: TPanel;
    lblSlides: TLabel;
    lblLetra_prox: TLabel;
    pnlLetra: TPanel;
    lblLetra: TLabel;
    lblLetra_aux: TLabel;
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormClose(Sender: TObject; var aAction: TCloseAction);
    procedure FormActivate(Sender: TObject);
  private
    procedure CreateParams(var Params: TCreateParams); override;
  public
    inicio: Boolean;
  end;

var
  fMusicaRetorno: TfMusicaRetorno;

implementation

{$R *.lfm}

uses fmMenu, fmMusica;

procedure TfMusicaRetorno.CreateParams(var Params: TCreateParams);
begin
  inherited;
  if (fmIndex.ckMesmaJanela.Checked = true) then Exit;
  if (fmIndex.lerParam('Musicas', 'ModoRetorno', '1') = '1') then
    Params.WndParent := 0;
end;

procedure TfMusicaRetorno.FormActivate(Sender: TObject);
begin
  SubstituiFontesAusentes(Self);
  { Delphi nao altera FormStyle aqui (ver fmMusica.FormActivate). }
  if (fmIndex.lerParam('Musicas', 'ModoRetorno', '1') <> '1') then
  begin
    fMusicaRetorno.AlphaBlend := True;
    fMusicaRetorno.AlphaBlendValue := 0;
  end;

  if (inicio <> true) then
  begin
    inicio := True;
    fMusicaRetorno.Tag := 1;
  end;
end;

procedure TfMusicaRetorno.FormClose(Sender: TObject; var aAction: TCloseAction);
begin
  if (fmIndex.lerParam('Musicas', 'ModoRetorno', '1') <> '1') then
  begin
    fMusicaRetorno.Tag := 0;
    if fMusica <> nil then
    begin
      fMusica.fecharSlidesRetorno := True;
      fMusica.Close;
    end;
  end
  else
  begin
    if fMusicaRetorno.Tag = 1 then
    begin
      if (Application.MessageBox(PChar('Ao fechar esta tela, os slides também serão fechados! Deseja fechar os slides?'), fmIndex.TITULO, mb_YesNo + mb_IconQuestion) <> IDYES) then
      begin
        Abort;
        Exit;
      end;
      fMusicaRetorno.Tag := 0;
    end;
    if fMusica <> nil then
    begin
      fMusica.fecharSlidesRetorno := True;
      fMusica.Close;
    end;
  end;
end;

procedure TfMusicaRetorno.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  fmIndex.FormKeyUp(Sender, Key, Shift);
end;

end.
