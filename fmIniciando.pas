unit fmIniciando;
{ Port de TfIniciando (Delphi/VCL) para Lazarus/LCL.

  Arranque do programa (era o Application.MainForm do Delphi): monta os
  diretorios, cria o fmIndex, abre o banco, aplica as parametrizacoes e faz
  o fade-in da tela principal.

  Diferencas do port:
  - diretorios: APPDATA/TEMP no Windows, XDG_DATA_HOME/GetTempDir no POSIX;
    LOUVORJA_DIR_CONFIG/DADOS/TEMP sobrescrevem (usados nos testes);
  - InternetGetConnectedState (WinINet) nao existe fora do Windows:
    ConectadoInternet devolve True (o download falha com a propria mensagem);
  - DM.bsCompressedSkinList1 (bsPack) nao portado: o preenchimento do
    cbLayout fica comentado e o ItemIndex so e aplicado com itens;
  - banco: TSQLite3Connection ja e SQLite3 (sem DriverName) e o SQLdb
    autocomete a transacao na primeira consulta;
  - Timer1.Destroy dentro do OnTimer vira Enabled := False (destruir o timer
    no proprio OnTimer derruba o app no LCL);
  - TranslateForm: RTTI generico para Caption + tipos LCL; o original
    iterava fmIndex.ComponentCount e indexava Form.Components (bug). }

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, Graphics, Controls, Forms, Dialogs,
  StdCtrls, ExtCtrls, ComCtrls, ValEdit;

type
  TfIniciando = class(TForm)
    Timer1: TTimer;
    Panel2: TPanel;
    Panel1: TPanel;
    lblInfo: TLabel;
    Image1: TImage;
    vLang: TValueListEditor;
    paramexec: TValueListEditor;
    ImagePT: TImage;
    ImageES: TImage;
    procedure Timer1Timer(Sender: TObject);
    procedure AppCreateForm(InstanceClass: TComponentClass; var Reference);
    procedure TranslateForm(Form: TForm);
    function Translate(txt: string): string;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
  const
    arq_liturgia = 'liturgia.ja';
    senha_bd = 'bddbuscacdja';
    function ConectadoInternet: Boolean;
    function CorDe(const Valor, Padrao: string): TColor;
    procedure Arranca(Sender: TObject);
  public
    LANG: string;
    dir_dados: string;
    dir_temp: string;
    dir_config: string;
    url_params: string;
    api_token: string;
  end;

var
  fIniciando: TfIniciando;

implementation

{$R *.lfm}

uses
  LCLType, Menus, DBGrids, CheckLst, TypInfo,
{$IFDEF MSWINDOWS}
  WinInet,
{$ENDIF}
  fmMenu, fmStubs, dmComponentes, fmTransmitir, fmAtualiza, fmArquivosFalta,
  fmBuscaMusica, uMensagens, fmMusica, fmMusicaOperador, fmMusicaRetorno,
  fmLetra, fmListaMusica, fmHelp, fmVideoOn, fmPlayer, fmMonitorSorteio, fmMonitorRelogio, fmMonitorTextoInterativo, fmMonitorPainelDinamico, fmMonitorCronometro, fmMonitorCronometroCulto, fmMonitorBiblia, fmMonitorBibliaBusca, fmMonitorMenuMusicas, fmLiturgia, fmItensAgendados, fmArquivosExcesso, fmEditorSlides, uCamposEstilo;

function TfIniciando.ConectadoInternet: Boolean;
{$IFDEF MSWINDOWS}
var
  Flags: Cardinal;
begin
  Result := InternetGetConnectedState(@Flags, 0);
end;
{$ELSE}
begin
  { TODO(port): sem WinINet; assume conectado e deixa o proprio download
    acusar a falha com a mensagem de "nao foi possivel conectar". }
  Result := True;
end;
{$ENDIF}

function TfIniciando.CorDe(const Valor, Padrao: string): TColor;
begin
  try
    Result := StringToColor(Valor);
  except
    Result := StringToColor(Padrao);
  end;
end;

procedure TfIniciando.AppCreateForm(InstanceClass: TComponentClass;
  var Reference);
var
  p: PPointer;
  inst: TComponent;
begin
  p := PPointer(@Reference);
  if p^ <> nil then
    Exit;
  try
    Application.CreateForm(InstanceClass, Reference);
    { temas que pedem combos bem mais altos que um campo (uCamposEstilo) }
    if TObject(p^) is TWinControl then
      CombosNaAlturaDoEstilo(TWinControl(p^));
    if TObject(p^) is TWinControl then
      BarrasDeProgressoVerdes(TWinControl(p^));
  except
    on EResNotFound do
    begin
      { Stubs do port nao tem .lfm: cria via CreateNew, igual ao stub que
        este metodo substitui. }
      inst := TComponent(TCustomFormClass(InstanceClass).CreateNew(Application));
      p^ := inst;
    end;
  end;
  if (Trim(LANG) <> '') and (Trim(LANG) <> 'PT') and (p^ <> nil) then
    TranslateForm(TForm(p^));
end;

procedure TfIniciando.FormCreate(Sender: TObject);
var
  arq: string;
begin
  try
    DM.ADO.Connected := False;
  except
  end;

  { No Qt6 o CreateForm do MainForm gera o handle com um processEvents
    aninhado, que ja entrega o tick de 1ms do Timer1 e roda o arranque no
    meio da criacao do form. Guarda o timer e religa no Show (o Run mostra
    o splash), que e quando o Delphi comecava. }
  Timer1.Enabled := False;
  OnShow := @FormShow;

  vLang.Strings.Clear;
  LANG := 'PT';

  arq := ExtractFilePath(Application.ExeName) + '.translate';
  if FileExists(arq) then
  begin
    vLang.Strings.LoadFromFile(arq);
    LANG := vLang.Strings.Values['_'];
  end;
end;

procedure TfIniciando.FormShow(Sender: TObject);
begin
  Timer1.Enabled := True;
end;

{ Abertura do programa (o corpo e o Timer1Timer do Delphi, em Arranca).
  Uma excecao no meio da abertura deixava o programa parado sem aviso: o
  tratador global do port so escreve no terminal, entao o splash ficava preso
  na tela (sem borda, nao da para fechar) ou o fmIndex ficava pela metade,
  ainda com opacidade 0. Agora o erro e registrado, o usuario e avisado e o
  programa encerra por inteiro, sem processo sobrando. }
procedure TfIniciando.Timer1Timer(Sender: TObject);
begin
  Timer1.Enabled := False;
  try
    Arranca(Sender);
  except
    on E: Exception do
    begin
      WriteLn(StdErr, 'Erro na abertura: ', E.ClassName, ': ', E.Message);
      DumpExceptionBackTrace(StdErr);
      if (fmMenu.fmIndex <> nil) and (fmMenu.fmIndex.dir_dados <> '') then
        fmMenu.fmIndex.gravaLog('Erro na abertura: ' + E.ClassName + ': ' +
          E.Message);
      if GetEnvironmentVariable('LOUVORJA_AUTOEXIT') = '' then
        Application.MessageBox(PChar(string(Translate(
          'Não foi possível concluir a abertura do programa.') + #13#10 +
          E.Message)), 'Louvor JA', MB_OK + MB_ICONERROR);
      ExitCode := 1;
      Application.Terminate;
    end;
  end;
end;

procedure TfIniciando.Arranca(Sender: TObject);
var
  s: string;
  i: integer;
  lista: TStringList;
  externo: Boolean;
  llja: Boolean;
  TITULO: PChar;
  v: string;
  vezes: Integer;
  n, k: Integer;
  tEsp: QWord;

  procedure ZeraScroll(ABox: TScrollBox);
  begin
    { O .lfm guarda posicoes de projeto (ex.: ScrollBox5 = 1175) e o
      arranque zera tudo, como no Delphi. O SetPosition do LCL grava
      FPosition e so entao chama ScrollBy_WS, que levanta
      "Handle not allocated" antes do form existir; o valor ja fica
      gravado, entao a excecao e ignorada e o scrollbar nasce zerado. }
    try
      ABox.VertScrollBar.Position := 0;
    except
      on E: Exception do
        if Pos('Handle not allocated', E.Message) = 0 then
          raise;
    end;
  end;

begin
  Timer1.Enabled := False;
  externo := False;
  llja := False;

  paramexec.Strings.Text := StringReplace(ParamStr(2), ';', #13#10,
    [rfIgnoreCase, rfReplaceAll]);

  if (paramexec.Strings.Values['lang'] <> '') then
  begin
    vLang.Strings.LoadFromFile(ExtractFilePath(Application.ExeName) +
      'lang' + PathDelim + paramexec.Strings.Values['lang'] + '.txt');
    LANG := vLang.Strings.Values['_'];
  end;

  if LANG = 'ES' then
  begin
    TITULO := 'Loor JA';
    ImagePT.Visible := False;
    ImageES.Visible := True;
  end
  else
    TITULO := 'Louvor JA';

  lblInfo.Caption := Translate(lblInfo.Caption);
  Application.ProcessMessages;

  if (paramexec.Strings.Values['dir_config'] <> '') then
    dir_config := ExtractFilePath(Application.ExeName) +
      paramexec.Strings.Values['dir_config'] + PathDelim
  else
    dir_config := ExtractFilePath(Application.ExeName) + 'config' + PathDelim;

  { Override p/ testes do port (mesma familia de LOUVORJA_DIR_DADOS/TEMP) }
  v := GetEnvironmentVariable('LOUVORJA_DIR_CONFIG');
  if v <> '' then
    dir_config := IncludeTrailingPathDelimiter(v);

  if FileExists(ParamStr(1)) then
  begin
    lblInfo.Caption := Translate('Abrindo arquivo...');

    //Liturgia em arquivo (.llja) NAO e "abrir so para projetar": o usuario
    //vai trabalhar nela. Entao o programa inicia por inteiro e o arquivo e
    //aberto no fim, com a interface montada.
    llja := SameText(ExtractFileExt(ParamStr(1)), '.llja');
    externo := not llja;

    Application.ProcessMessages;
  end;

  //**CARREGA VARIAVEIS*********************************************************
{$IFDEF MSWINDOWS}
  dir_dados := GetEnvironmentVariable('APPDATA') + PathDelim + 'LouvorJA' +
    PathDelim;
  dir_temp := GetEnvironmentVariable('TEMP') + PathDelim + 'LouvorJA' +
    PathDelim;
{$ELSE}
  v := GetEnvironmentVariable('XDG_DATA_HOME');
  if v = '' then
    v := IncludeTrailingPathDelimiter(GetEnvironmentVariable('HOME')) +
      '.local' + PathDelim + 'share';
  dir_dados := IncludeTrailingPathDelimiter(v) + 'LouvorJA' + PathDelim;
  dir_temp := IncludeTrailingPathDelimiter(GetTempDir) + 'LouvorJA' +
    PathDelim;
{$ENDIF}
  url_params := 'https://api.louvorja.com.br/params?type=env';
  api_token := '02@v2nFB2Dc';

  v := GetEnvironmentVariable('LOUVORJA_DIR_DADOS');
  if v <> '' then
    dir_dados := IncludeTrailingPathDelimiter(v);
  v := GetEnvironmentVariable('LOUVORJA_DIR_TEMP');
  if v <> '' then
    dir_temp := IncludeTrailingPathDelimiter(v);

  if not DirectoryExists(dir_dados) then
    ForceDirectories(dir_dados);

  if not DirectoryExists(dir_temp) then
    ForceDirectories(dir_temp);

  if not DirectoryExists(dir_temp) then
    dir_temp := IncludeTrailingPathDelimiter(GetTempDir);

  if FileExists(dir_dados + 'config.ja') then
    RenameFile(dir_dados + 'config.ja', dir_dados + 'config' + LANG + '.ja');

  //**ATIVANDO PROGRAMA*********************************************************
  AppCreateForm(TfmIndex, fmMenu.fmIndex);
  //Depois da traducao do AppCreateForm, que procura pela legenda inteira
  fmMenu.fmIndex.QuebraLegendasRibbon;

  fmMenu.fmIndex.paramexec.Strings.Text := paramexec.Strings.Text;
  DM.PasswordDialog.Password := paramexec.Strings.Values['pwd'];

  fmMenu.fmIndex.TITULO := TITULO;
  fmMenu.fmIndex.arq_liturgia := arq_liturgia;
  fmMenu.fmIndex.senha_bd := senha_bd;
  fmMenu.fmIndex.dir_dados := dir_dados;
  fmMenu.fmIndex.dir_temp := dir_temp;
  fmMenu.fmIndex.dir_config := dir_config;
  fmMenu.fmIndex.externo := externo;
  fmMenu.fmIndex.url_params := url_params;
  fmMenu.fmIndex.api_token := api_token;

  //**CARREGA BANCO DE DADOS****************************************************
  if not FileExists(dir_config + 'database.db') then
  begin
    if not PerguntaSimNao(Translate(
      'Banco de Dados não localizado! Deseja se conectar para fazer o ' +
      'download do banco de dados?'), TITULO) then
    begin
      Application.Terminate;
      Exit;
    end
    else
    begin
      if not ConectadoInternet then
      begin
        Application.MessageBox(PChar(Translate(
          'Não foi possível conectar à internet! Verifique sua conexão e ' +
          'tente novamente.')), TITULO, MB_OK + MB_ICONERROR);
        Application.Terminate;
        Exit;
      end;

      lista := TStringList.Create;
      lista.Add('config' + PathDelim + 'database.db');

      AppCreateForm(TfAtualiza, fAtualiza);
      fAtualiza.arquivos := lista;
      fAtualiza.ShowModal;

      if not FileExists(dir_config + 'database.db') then
      begin
        Application.MessageBox(PChar(Translate(
          'Não foi possível baixar o Banco de Dados da internet. Favor, ' +
          'instale seu programa novamente!')), TITULO, MB_OK + MB_ICONERROR);
        Application.Terminate;
        Exit;
      end
      else
      begin
        fmMenu.fmIndex.RestartApplication;
        Exit;
      end;
    end;
    Exit;
  end;

  DM.ADO.Connected := False;
  DM.ADO.DatabaseName := dir_config + 'database.db';
  try
    DM.ADO.Connected := True;
  except
    on E: Exception do
    begin
      Application.MessageBox(PChar(Translate(
        'Não foi possível conectar ao Banco de Dados.') + #13#10 + E.Message),
        TITULO, MB_OK + MB_ICONERROR);
      Application.Terminate;
      { Port: o original seguia com o banco fechado e quebrava em seguida. }
      Exit;
    end;
  end;

  //DESATIVA RECURSOS "ES"
  if (LANG = 'ES') then
  begin
    fmMenu.fmIndex.bsRibbonGroup7.Visible := False;
    fmMenu.fmIndex.bsRibbonGroup9.Visible := False;
    fmMenu.fmIndex.btAbreHinosN.Visible := False;
    fmMenu.fmIndex.bsRibbonGroup21.Width := 110;

    fmMenu.fmIndex.imgImagemCapaModel.Picture :=
      fmMenu.fmIndex.imgImagemCapaModelES.Picture;
  end;

  fmMenu.fmIndex.desenvolvedor(paramexec.Strings.Values['des'] = '1');
  fmMenu.fmIndex.usaFontes(True);

  //**DETECTA MONITORES*********************************************************
  fmMenu.fmIndex.monitores;

  //**CARREGA SKIN**************************************************************
  { Lista de temas (Claro - Azul ... Escuro - Preto) vem do .lfm; o tema
    salvo no config e aplicado como no Delphi (bsSkinData1.SkinIndex). }
  fmMenu.fmIndex.cbLayout.ItemIndex :=
    StrToIntDef(fmMenu.fmIndex.lerParam('Config', 'Layout', '0'), 0);
  fmMenu.fmIndex.AplicaTema(fmMenu.fmIndex.cbLayout.ItemIndex);

  //**CARREGA CONFIGURAÇÕES GLOBAIS*********************************************
  fmMenu.fmIndex.ckMonitorJanela.Checked :=
    (fmMenu.fmIndex.lerParam('Config', 'MonitorTelaCheia', '1') = '1');
  fmMenu.fmIndex.ckFadeForm.Checked :=
    (fmMenu.fmIndex.lerParam('Config', 'FadeForm', '1') = '1');
  fmMenu.fmIndex.ckMesmaJanela.Checked := False;
  fmMenu.fmIndex.ckMusicaJanela.Checked :=
    (fmMenu.fmIndex.lerParam('Musicas', 'MonitorTelaCheia', '1') = '1');
  fmMenu.fmIndex.ckMusicaTopo.Checked :=
    (fmMenu.fmIndex.lerParam('Musicas', 'Topo', '1') = '1');
  fmMenu.fmIndex.ckMusicaOperador.Checked :=
    (fmMenu.fmIndex.lerParam('Musicas', 'ModoOperador', '1') = '1');
  fmMenu.fmIndex.ckMusicaRetorno.Checked :=
    (fmMenu.fmIndex.lerParam('Musicas', 'ModoRetorno', '0') = '1');
  fmMenu.fmIndex.ckMusicaTituloSlide.Checked :=
    (fmMenu.fmIndex.lerParam('Musicas', 'TituloSlide', '1') = '1');
  fmMenu.fmIndex.ckMusicaNumeroHino.Checked :=
    (fmMenu.fmIndex.lerParam('Musicas', 'NumeroHino', '1') = '1');
  fmMenu.fmIndex.ckVideoOnJanela.Checked :=
    (fmMenu.fmIndex.lerParam('Videos Online', 'MonitorTelaCheia', '1') = '1');
  fmMenu.fmIndex.sbVideoOnAbreLiturgia.ItemIndex :=
    StrToIntDef(fmMenu.fmIndex.lerParam('Videos Online', 'Player Liturgia',
      '1'), 1);
  fmMenu.fmIndex.sbAlinhMusica.ItemIndex :=
    StrToIntDef(fmMenu.fmIndex.lerParam('Musicas', 'Alinhamento', '1'), 1);
  fmMenu.fmIndex.ckPlayerTelaCheia.Checked :=
    (fmMenu.fmIndex.lerParam('Player', 'MonitorTelaCheia', '1') = '1');
  fmMenu.fmIndex.ckPlayerVideo.Checked :=
    (fmMenu.fmIndex.lerParam('Player', 'Video', '0') = '1');
  fmMenu.fmIndex.ckPlayerAudio.Checked :=
    (fmMenu.fmIndex.lerParam('Player', 'Audio', '0') = '1');
  fmMenu.fmIndex.ckSlideTxtFormatPerso.Checked :=
    (fmMenu.fmIndex.lerParam('Musicas', 'TextoPersonalizado', '0') = '1');
  fmMenu.fmIndex.ckSlideImgFormatPerso.Checked :=
    (fmMenu.fmIndex.lerParam('Musicas', 'FundoPersonalizado', '0') = '1');
  fmMenu.fmIndex.ckSlideFormatPersoExt.Checked :=
    (fmMenu.fmIndex.lerParam('Musicas', 'ExternoPersonalizado', '1') = '1');
  { Port: o TbsSkinCheckBox do Delphi chama o OnClick a cada Checked :=, mesmo
    sem mudar o valor; o TCheckBox do LCL so quando muda. Desmarcadas no
    config (como no .lfm), estas tres deixavam visiveis as linhas que mostram
    (Tamanho Texto do Retorno, cores e tamanhos, Cor Fundo/Imagem/Posicao).
    Os cliques so mostram ou escondem as linhas e regravam o mesmo valor. }
  fmMenu.fmIndex.ckMusicaRetornoClick(fmMenu.fmIndex.ckMusicaRetorno);
  fmMenu.fmIndex.ckSlideTxtFormatPersoClick(fmMenu.fmIndex.ckSlideTxtFormatPerso);
  fmMenu.fmIndex.ckSlideImgFormatPersoClick(fmMenu.fmIndex.ckSlideImgFormatPerso);
  fmMenu.fmIndex.corFundoMusica.ColorValue :=
    CorDe(fmMenu.fmIndex.lerParam('Musicas', 'Cor Fundo', '$0000000'),
      '$0000000');
  fmMenu.fmIndex.corTituloMusica.ColorValue :=
    CorDe(fmMenu.fmIndex.lerParam('Musicas', 'Cor Titulo', '$000b4ef'),
      '$000b4ef');
  fmMenu.fmIndex.corTextoMusica.ColorValue :=
    CorDe(fmMenu.fmIndex.lerParam('Musicas', 'Cor Texto', '$0FFFFFF'),
      '$0FFFFFF');
  fmMenu.fmIndex.corTextoRepetido.ColorValue :=
    CorDe(fmMenu.fmIndex.lerParam('Musicas', 'Cor Texto Repetido',
      '$000b4ef'), '$000b4ef');
  fmMenu.fmIndex.corTextoAuxMusica.ColorValue :=
    CorDe(fmMenu.fmIndex.lerParam('Musicas', 'Cor Texto Aux', '$000b4ef'),
      '$000b4ef');
  fmMenu.fmIndex.ckMusicaFundoTransparente.Checked :=
    (fmMenu.fmIndex.lerParam('Musicas', 'FundoTransparente', '0') = '1');
  fmMenu.fmIndex.ckFundoTransparente.Checked :=
    (fmMenu.fmIndex.lerParam('Musicas', 'FundoTelaTransparente', '0') = '1');
  fmMenu.fmIndex.bsFormatSlideImgPerso2.Visible :=
    (not fmMenu.fmIndex.ckFundoTransparente.Checked);
  fmMenu.fmIndex.seTamanhoTitulo.Text :=
    fmMenu.fmIndex.lerParam('Musicas', 'Tamanho Titulo', '18');
  fmMenu.fmIndex.seTamanhoTexto.Text :=
    fmMenu.fmIndex.lerParam('Musicas', 'Tamanho Texto', '14');
  fmMenu.fmIndex.seTamanhoTextoAux.Text :=
    fmMenu.fmIndex.lerParam('Musicas', 'Tamanho Texto Aux', '10');
  fmMenu.fmIndex.seTamanhoTextoRetorno.Text :=
    fmMenu.fmIndex.lerParam('Musicas', 'Tamanho Texto Retorno', '17');
  fmMenu.fmIndex.imgFundoMusica.Text :=
    fmMenu.fmIndex.lerParam('Musicas', 'Imagem Fundo', '');
  fmMenu.fmIndex.txtImgFundoMusicaInfo.Text :=
    fmMenu.fmIndex.lerParam('Musicas', 'Imagem Fundo Info', '');
  fmMenu.fmIndex.posicaoFundo.ItemIndex :=
    StrToIntDef(fmMenu.fmIndex.lerParam('Musicas', 'Imagem Fundo Posicao',
      '5'), 5) - 1;

  //**SERVIDOR****************************************
  AppCreateForm(TfTransmitir, fTransmitir);
  fTransmitir.seSrvUrl.Text :=
    fmMenu.fmIndex.lerParam('Servidor', 'URL', fmMenu.fmIndex.GetIP());
  fTransmitir.seSrvPorta.Text :=
    fmMenu.fmIndex.lerParam('Servidor', 'Porta', '7070');
  fTransmitir.seSrvToken.Text :=
    fmMenu.fmIndex.lerParam('Servidor', 'Token', fTransmitir.geraToken());
  fTransmitir.seSrvToken.OnExit(nil);
  fTransmitir.ckSrvConectar.Checked :=
    (fmMenu.fmIndex.lerParam('Servidor', 'Conectar', '0') = '1');
  fTransmitir.ckSrvAltIPPorta.Checked :=
    (fmMenu.fmIndex.lerParam('Servidor', 'AltPortaIP', '1') = '1');

  //**AJUSTA SCROLLBOX****************************************
  ZeraScroll(fmMenu.fmIndex.ScrollBox1);
  ZeraScroll(fmMenu.fmIndex.ScrollBox2);
  ZeraScroll(fmMenu.fmIndex.ScrollBox3);
  ZeraScroll(fmMenu.fmIndex.ScrollBox5);
  ZeraScroll(fmMenu.fmIndex.ScrollBox6);
  ZeraScroll(fmMenu.fmIndex.ScrollBox7);

  if externo then
  begin
    //**SE ARQUIVO EXTERNO, ABRE ARQUIVO****************************************
    fmMenu.fmIndex.processaArquivo(ParamStr(1), True);
    fIniciando.Visible := False;
  end
  else
  begin
    //**BORDAS E TAMANHO DO FORM************************************************
    fmMenu.fmIndex.carrega_opc := False;

    {$IFDEF MSWINDOWS}
    fmMenu.fmIndex.BorderStyle := bsSizeable;
    {$ELSE}
    { Linux/Qt6: o fmIndex ja esta visivel aqui (Visible no .lfm) e o
      btwsMaximizedClick logo abaixo volta para bsNone. Cada troca de borda
      com a janela visivel faz o Qt desmapear e remapear a janela nativa; se o
      gerenciador de janelas processa o desmapeamento depois do novo
      mapeamento (corrida que depende da carga da maquina), a janela fica
      fora da tela para sempre, com o LCL e o Qt achando que esta visivel: o
      splash some e o processo fica vivo sem janela. A borda ja e bsNone
      (.lfm), entao a ida e volta e pulada. }
    {$ENDIF}
    fmMenu.fmIndex.Width := Round(Screen.Width * 0.75);
    fmMenu.fmIndex.Height := Round(Screen.Height * 0.85);
    fmMenu.fmIndex.btwsMaximizedClick(Sender);
    if fmMenu.fmIndex.lerParam('Desenvolvedor', 'Width', '') <> '' then
      fmMenu.fmIndex.Width :=
        StrToIntDef(fmMenu.fmIndex.lerParam('Desenvolvedor', 'Width', ''), 0);
    if fmMenu.fmIndex.lerParam('Desenvolvedor', 'Height', '') <> '' then
      fmMenu.fmIndex.Height :=
        StrToIntDef(fmMenu.fmIndex.lerParam('Desenvolvedor', 'Height', ''), 0);

    //**MENUS E ABAS************************************************************
    // Delphi: bsAppMenu1.ItemIndex := 0 (pagina DESENVOLVEDOR selecionada
    // antes de desenvolvedor(false) esconder o item - ao abrir, o menu
    // avanca para o proximo item visivel: "Sobre...")
    fmMenu.fmIndex.SelecionaAppMenuItem(0);
    fmMenu.fmIndex.PaginaMenuAtiva(fmMenu.fmIndex.bsColetaneas);
    fmMenu.fmIndex.PageControl5.ActivePageIndex := 0;
    fmMenu.fmIndex.bsRibbon1.Visible := True;
    fmMenu.fmIndex.ScrollBox2.Top := 0;

    for i := 0 to fmMenu.fmIndex.PageControl1.PageCount - 1 do
      fmMenu.fmIndex.PageControl1.Pages[i].TabVisible := False;

    //**IMAGEM DE FUNDO*********************************************************
    fmMenu.fmIndex.pnlImagemCapa.Color :=
      CorDe(fmMenu.fmIndex.lerParam('Config', 'Cor Fundo',
        ColorToString(fmMenu.fmIndex.pnlImagemCapaModel.Color)),
        ColorToString(fmMenu.fmIndex.pnlImagemCapaModel.Color));
    fmMenu.fmIndex.corCapaPrograma.ColorValue :=
      fmMenu.fmIndex.pnlImagemCapa.Color;

    fmMenu.fmIndex.cbAlinhamentoCapaPrograma.ItemIndex :=
      StrToIntDef(fmMenu.fmIndex.lerParam('Config',
        'Alinhamento Imagem Fundo', '0'), 0);
    fmMenu.fmIndex.imgImagemCapa.Stretch :=
      (fmMenu.fmIndex.cbAlinhamentoCapaPrograma.ItemIndex = 1);

    fmMenu.fmIndex.imgCapaPrograma.Text :=
      fmMenu.fmIndex.lerParam('Config', 'Imagem Fundo', '');
    fmMenu.fmIndex.txtImgCapaProgramaInfo.Text :=
      fmMenu.fmIndex.lerParam('Config', 'Imagem Fundo Info', '');
    if Trim(fmMenu.fmIndex.imgCapaPrograma.Text) <> '' then
    begin
      try
        fmMenu.fmIndex.imgImagemCapa.Picture.LoadFromFile(
          fmMenu.fmIndex.imgCapaPrograma.Text);
      except
        fmMenu.fmIndex.imgImagemCapa.Picture :=
          fmMenu.fmIndex.imgImagemCapaModel.Picture;
      end;
    end
    else
      fmMenu.fmIndex.imgImagemCapa.Picture :=
        fmMenu.fmIndex.imgImagemCapaModel.Picture;

    //**CARREGA PARAMETROS DA WEB***********************************************
    fmMenu.fmIndex.carregaParams();

    //**CARREGA TÍTULOS DO PROGRAMA
    Application.Title := TITULO;
    fmMenu.fmIndex.Caption := TITULO;
    fmMenu.fmIndex.DefineTituloBarra(TITULO);

    //**CARGA INICIAL DAS VARIÁVEIS
    fmMenu.fmIndex.tCronoT := 0;

    //**CARREGA INFORMAÇÕES DO COMPUTADOR E RELÓGIO*****************************
    DM.tmrRelogio.Enabled := True;
    fmMenu.fmIndex.paramtemp.Lines.Clear;
    fmMenu.fmIndex.paramtemp.Text := fmMenu.fmIndex.GetComputerNameFunc;
    if fmMenu.fmIndex.paramtemp.Lines.Count > 0 then
      { como o GetComputerName do Windows: so o nome curto, em maiusculas
        ("MEDUSA", nao "medusa.pmp.intra") }
      fmMenu.fmIndex.spNomePC.Caption :=
        ' ' + UpperCase(Copy(Trim(fmMenu.fmIndex.paramtemp.Lines[0]), 1,
          Pos('.', Trim(fmMenu.fmIndex.paramtemp.Lines[0]) + '.') - 1));

    //**ATUALIZA BD COM COLETANEAS ATIVAS/INATIVAS******************************
    { Port: sincroniza a tabela _ALBUM_IGNORAR com a lista salva no config
      (IgnorarAlbuns) a cada inicio. O banco pode estar fora de sincronia:
      o port nao fazia commit dessa tabela (o album desativado voltava como
      ativo e nas buscas), e um banco recem-baixado vem com ela vazia. }
    try
      fmMenu.fmIndex.atualizaIgnoreAlbum;
    except
    end;
    DM.qrALBUM_ATIV.Close;
    DM.qrALBUM_ATIV.Open;
    DM.qrALBUM_INATIV.Close;
    DM.qrALBUM_INATIV.Open;

    //**ATUALIZA COLETANEAS PERSONALIZADAS**************************************
    fmMenu.fmIndex.importColetaneasPerso;

    //**MOSTRA FORM*************************************************************
    { o splash e o MainForm do LCL; sem isto o fmIndex sai com SKIP_TASKBAR
      e o KDE nao mostra a janela na barra de tarefas (so no alt+tab) }
    fmMenu.fmIndex.ShowInTaskBar := stAlways;
    fmMenu.fmIndex.Show;
    {$IFNDEF MSWINDOWS}
    { Qt6: reaplica a maximizacao apos a janela existir (o maximize pre-Show nao
      sobrevive a criacao do handle). GaranteMaximizada e idempotente e preserva
      o tamanho "restaurar" (75%/85%) definido la em cima. }
    fmMenu.fmIndex.GaranteMaximizada;
    { Icone da barra de tarefas: tem de vir DEPOIS do Show, porque o handle
      da janela do fmIndex e recriado nesse intervalo (ver AplicaIconeJanela). }
    fmMenu.AplicaIconeJanela(fmMenu.fmIndex);
    {$ENDIF}
    fmMenu.fmIndex.fadeJanela(fmMenu.fmIndex, 255);
    fmMenu.fmIndex.DumpAppButtonInfo('shown');

    { A janela principal tem de aparecer sempre: reconfere visibilidade,
      opacidade, geometria e frente assim que o laco de mensagens rodar e
      de novo ~1 s depois (ver TfmIndex.GaranteJanelaVisivel). }
    Application.QueueAsyncCall(@fmMenu.fmIndex.GaranteJanelaVisivel, 0);
    with TTimer.Create(fmMenu.fmIndex) do
    begin
      Interval := 1000;
      OnTimer := @fmMenu.fmIndex.TimerJanelaTimer;
      Enabled := True;
    end;

    { Diagnostico visual (LOUVORJA_DEBUGOPEN=1): abre o menu do programa sem
      clique - o ponteiro sintetico (xdotool/XTEST) nao atravessa o bloqueio
      de tela do ambiente de teste. }
    { LOUVORJA_DEBUGOPEN=<indice> abre o menu do programa ja numa pagina
      (1=Sobre, 2=Opcoes, 4=Importar/Exportar, 5=Sincronizar,
       8=Ativar/Desativar, 9=Doacao); '1' mantem o comportamento antigo. }
    s := GetEnvironmentVariable('LOUVORJA_DEBUGOPEN');
    if (s <> '') and (s <> '0') then
      fmMenu.fmIndex.MostraAppMenu(StrToIntDef(s, 1));

    { ABERTURA INTERATIVA: checagem de arquivos em falta p/ escolha manual. }
    if GetEnvironmentVariable('LOUVORJA_SELFTEST') = 'OPEN' then
    begin
      fIniciando.AppCreateForm(TfArquivosFalta, fArquivosFalta);
      fArquivosFalta.Show;
      while fArquivosFalta.Visible do
      begin
        Application.ProcessMessages;
        Sleep(50);
      end;
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=busca): abre um form portado direto,
      sem passar pela UI. O ponteiro sintetico (xdotool/XTEST) nao dispara
      clique nem tecla no Qt6, entao nao da para chegar nesses dialogos pelo
      caminho normal; aqui da para conferir que o .lfm carrega sem EReadError
      e conferir o layout. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'busca' then
    begin
      fIniciando.AppCreateForm(TfBuscaMusica, fBuscaMusica);
      fBuscaMusica.Show;
      while fBuscaMusica.Visible do
      begin
        Application.ProcessMessages;
        Sleep(50);
      end;
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=letra): abre a janela de letra direto
      numa musica do banco (LOUVORJA_MUSICA_ID, padrao 1573) e, se
      LOUVORJA_BUSCA vier preenchido, aplica a busca no campo Localizar. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'letra' then
    begin
      fIniciando.AppCreateForm(TfLetra, fLetra);
      fLetra.id_mus := StrToIntDef(GetEnvironmentVariable('LOUVORJA_MUSICA_ID'), 1573);
      fLetra.txtLocaliz.Text := GetEnvironmentVariable('LOUVORJA_BUSCA');
      fLetra.Show;
      { O Qt6 pode nao disparar OnActivate; garante a mesma carga do duplo
        clique no Delphi. }
      fLetra.FormActivate(nil);
      WriteLn('letra: id=', fLetra.u_id,
        ' nome=', fLetra.qrBUSCA.FieldByName('NOME').AsString,
        ' albuns=', fLetra.qrALBUNS.RecordCount,
        ' linhas=', fLetra.reLetra.Lines.Count,
        ' sel=', fLetra.reLetra.SelStart, ',', fLetra.reLetra.SelLength,
        ' seltext=', QuotedStr(fLetra.reLetra.SelText));
      while fLetra.Visible and (not Application.Terminated) do
      begin
        Application.ProcessMessages;
        Sleep(50);
      end;
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=lista): abre a lista de musicas de
      um album (LOUVORJA_ALBUM_ID, padrao 1) pelo mesmo caminho do fmMenu.
      Com LOUVORJA_DIR preenchido abre uma pasta de coletanea personalizada
      (DataSource=DM.dsArquivos) em vez do album. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'lista' then
    begin
      fIniciando.AppCreateForm(TfListaMusica, fListaMusica);
      fListaMusica.inicio := False;
      fListaMusica.id_album := StrToIntDef(GetEnvironmentVariable('LOUVORJA_ALBUM_ID'), 1);
      fListaMusica.dir := GetEnvironmentVariable('LOUVORJA_DIR');
      fListaMusica.lblTitulo.Caption := GetEnvironmentVariable('LOUVORJA_TITULO');
      if fListaMusica.lblTitulo.Caption = '' then
        fListaMusica.lblTitulo.Caption := 'Nosso Sol é Jesus';
      fListaMusica.lblSubtitulo.Caption := GetEnvironmentVariable('LOUVORJA_SUBTITULO');
      fListaMusica.Caption := fListaMusica.lblTitulo.Caption;
      if fListaMusica.dir = '' then
        fListaMusica.DBCtrlGrid.DataSource := DM.dsMUSICAS
      else
        fListaMusica.DBCtrlGrid.DataSource := DM.dsArquivos;
      fListaMusica.pnlBotoes.Visible := fListaMusica.dir = '';
      fListaMusica.Show;
      { O Qt6 pode nao disparar OnActivate; garante a carga como no ShowModal
        do fmMenu. }
      fListaMusica.FormActivate(nil);
      if GetEnvironmentVariable('LOUVORJA_LISTA_LAST') = '1' then
        fListaMusica.DBCtrlGrid.DataSource.DataSet.Last;
      if fListaMusica.DBCtrlGrid.DataSource = DM.dsMUSICAS then
        v := 'album'
      else
        v := 'pasta';
      WriteLn('lista: album=', fListaMusica.id_album,
        ' dir=', QuotedStr(fListaMusica.dir),
        ' modo=', v,
        ' registros=', fListaMusica.DBCtrlGrid.DataSource.DataSet.RecordCount,
        ' titulo=', QuotedStr(fListaMusica.lblTitulo.Caption),
        ' subtitulo=', QuotedStr(fListaMusica.lblSubtitulo.Caption));
      while fListaMusica.Visible and (not Application.Terminated) do
      begin
        Application.ProcessMessages;
        Sleep(50);
      end;
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=help): abre o "O que ha de novo?".
      O version_log e baixado pelo Timer1 do proprio form; espera a requisicao
      e registra as primeiras linhas do texto convertido. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'help' then
    begin
      fIniciando.AppCreateForm(TfHelp, fHelp);
      fHelp.Show;
      WriteLn('help: after Show Visible=', fHelp.Visible, ' Left=', fHelp.Left, ' Top=', fHelp.Top, ' Width=', fHelp.Width, ' Height=', fHelp.Height);
      fHelp.FormActivate(nil);
      WriteLn('help: version_log=',
        QuotedStr(fmMenu.fmIndex.param.Strings.Values['version_log']),
        ' help=', QuotedStr(fmMenu.fmIndex.param.Strings.Values['help' + LANG]));
      Sleep(300);
      Application.ProcessMessages;
      while fHelp.Visible and (not Application.Terminated) do
      begin
        Application.ProcessMessages;
        Sleep(50);
      end;
      WriteLn('help: linhas=', fHelp.wbNew.Lines.Count,
        ' texto=', QuotedStr(Copy(fHelp.wbNew.Text, 1, 200)));
      Application.Terminate;
    end;

    { Teste automatico do player de video online (LOUVORJA_OPEN=videoon).
      Usa LOUVORJA_VIDEO_URL (ex.: av://lavfi:testsrc=duration=60) no lugar do
      YouTube. Resultado: linhas "TESTE n ..." no stdout. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'videoon' then
    begin
      fIniciando.AppCreateForm(TfVideoOn, fVideoOn);
      fVideoOn.AutoTeste(GetEnvironmentVariable('LOUVORJA_VIDEO_ID'));
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=player): abre o player de arquivo local.
      Sem reproducao real (uMediaPlayer stub), valida criacao, exibicao, o
      Panel1 (Display do MediaPlayer1) e o encerramento limpo. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'player' then
    begin
      fIniciando.AppCreateForm(TfPlayer, fPlayer);
      fPlayer.Show;
      WriteLn('player: after Show Visible=', fPlayer.Visible,
        ' Left=', fPlayer.Left, ' Top=', fPlayer.Top,
        ' Width=', fPlayer.Width, ' Height=', fPlayer.Height,
        ' panel1=nil=', fPlayer.Panel1 = nil);
      fPlayer.Left := 100;
      fPlayer.Top := 100;
      fPlayer.Width := 640;
      fPlayer.Height := 360;
      fPlayer.ajustaProporcao;
      WriteLn('player: ajustaProporcao OK');
      Sleep(300);
      Application.ProcessMessages;
      fPlayer.Close;
      WriteLn('player: depois Close Visible=', fPlayer.Visible);
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=sorteio): abre o monitor de sorteio.
      Sem skins do Delphi, mantem a aparencia (painel central branco, listas
      laterais) e o contrato lido por fmMenu/dmComponentes (lmdSorteio,
      lbSorteio/lbSorteado, gSorteio). Valida criacao, exibicao e fechamento. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'sorteio' then
    begin
      fIniciando.AppCreateForm(TfMonitorSorteio, fMonitorSorteio);
      fMonitorSorteio.Show;
      WriteLn('sorteio: after Show Visible=', fMonitorSorteio.Visible,
        ' Left=', fMonitorSorteio.Left, ' Top=', fMonitorSorteio.Top,
        ' Width=', fMonitorSorteio.Width, ' Height=', fMonitorSorteio.Height,
        ' pnlSorteio=nil=', fMonitorSorteio.pnlSorteio = nil,
        ' lbSorteio=nil=', fMonitorSorteio.lbSorteio = nil,
        ' lbSorteado=nil=', fMonitorSorteio.lbSorteado = nil,
        ' gSorteio=nil=', fMonitorSorteio.gSorteio = nil);
      fMonitorSorteio.Left := 100;
      fMonitorSorteio.Top := 100;
      fMonitorSorteio.Width := 600;
      fMonitorSorteio.Height := 400;
      fMonitorSorteio.lmdSorteio.Caption := '0042';
      fMonitorSorteio.lbSorteio.Items.Add('Item 1');
      fMonitorSorteio.lbSorteio.Items.Add('Item 2');
      fMonitorSorteio.lbSorteio.ItemIndex := 0;
      fMonitorSorteio.lbSorteio.Checked[0] := True;
      fMonitorSorteio.lbSorteado.Items.Add('Sorteado A');
      fMonitorSorteio.gSorteio.Min := 0;
      fMonitorSorteio.gSorteio.Max := 100;
      fMonitorSorteio.gSorteio.Position := 42;
      fMonitorSorteio.pnlSorteio.DoubleBuffered := True;
      fMonitorSorteio.FormActivate(nil);
      WriteLn('sorteio: lmd=', fMonitorSorteio.lmdSorteio.Caption,
        ' itens=', fMonitorSorteio.lbSorteio.Items.Count,
        ' itemindex=', fMonitorSorteio.lbSorteio.ItemIndex,
        ' checked0=', fMonitorSorteio.lbSorteio.Checked[0],
        ' sorteados=', fMonitorSorteio.lbSorteado.Items.Count,
        ' gauge=', fMonitorSorteio.gSorteio.Position, '/',
        fMonitorSorteio.gSorteio.Max);
      Sleep(300);
      Application.ProcessMessages;
      fMonitorSorteio.Close;
      WriteLn('sorteio: depois Close Visible=', fMonitorSorteio.Visible);
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=relogio): abre o monitor de relogio.
      Sem skins do Delphi, mantem a aparencia (painel branco com horario
      grande centralizado). Valida criacao, exibicao, atualizacao de
      lmdRelogio.Caption (como faz DM.tmrRelogioTimer) e fechamento. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'relogio' then
    begin
      fIniciando.AppCreateForm(TfMonitorRelogio, fMonitorRelogio);
      fMonitorRelogio.Show;
      WriteLn('relogio: after Show Visible=', fMonitorRelogio.Visible,
        ' Left=', fMonitorRelogio.Left, ' Top=', fMonitorRelogio.Top,
        ' Width=', fMonitorRelogio.Width, ' Height=', fMonitorRelogio.Height,
        ' pnlRelogio=nil=', fMonitorRelogio.pnlRelogio = nil,
        ' lmdRelogio=nil=', fMonitorRelogio.lmdRelogio = nil,
        ' imgRelogio=nil=', fMonitorRelogio.imgRelogio = nil);
      fMonitorRelogio.Left := 100;
      fMonitorRelogio.Top := 100;
      fMonitorRelogio.Width := 600;
      fMonitorRelogio.Height := 400;
      fMonitorRelogio.lmdRelogio.Caption := '14:35:20';
      fMonitorRelogio.pnlRelogio.DoubleBuffered := True;
      fMonitorRelogio.FormActivate(nil);
      WriteLn('relogio: lmd=', fMonitorRelogio.lmdRelogio.Caption,
        ' doubleBuffered=', fMonitorRelogio.pnlRelogio.DoubleBuffered);
      Sleep(300);
      Application.ProcessMessages;
      fMonitorRelogio.Close;
      WriteLn('relogio: depois Close Visible=', fMonitorRelogio.Visible);
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=textointerativo): abre o monitor de
      texto interativo. Sem skins do Delphi, mantem a aparencia (TMemo
      somente-leitura preenchendo a tela). Valida criacao, exibicao, carga de
      texto em RichEdit0.Lines e mudanca de cor (como faz fmMenu), e fechamento. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'textointerativo' then
    begin
      fIniciando.AppCreateForm(TfMonitorTextoInterativo, fMonitorTextoInterativo);
      fMonitorTextoInterativo.Show;
      WriteLn('textointerativo: after Show Visible=', fMonitorTextoInterativo.Visible,
        ' Left=', fMonitorTextoInterativo.Left, ' Top=', fMonitorTextoInterativo.Top,
        ' Width=', fMonitorTextoInterativo.Width, ' Height=', fMonitorTextoInterativo.Height,
        ' RichEdit0=nil=', fMonitorTextoInterativo.RichEdit0 = nil);
      fMonitorTextoInterativo.Left := 100;
      fMonitorTextoInterativo.Top := 100;
      fMonitorTextoInterativo.Width := 600;
      fMonitorTextoInterativo.Height := 400;
      fMonitorTextoInterativo.RichEdit0.Lines.Add('Linha de teste do texto interativo');
      fMonitorTextoInterativo.RichEdit0.Color := clYellow;
      fMonitorTextoInterativo.FormActivate(nil);
      WriteLn('textointerativo: linhas=', fMonitorTextoInterativo.RichEdit0.Lines.Count,
        ' texto=', QuotedStr(fMonitorTextoInterativo.RichEdit0.Lines[0]),
        ' cor=', fMonitorTextoInterativo.RichEdit0.Color);
      Sleep(300);
      Application.ProcessMessages;
      fMonitorTextoInterativo.Close;
      WriteLn('textointerativo: depois Close Visible=', fMonitorTextoInterativo.Visible);
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=paneldinamico): abre o monitor de
      painel dinamico. Sem skins do Delphi, mantem a aparencia (painel branco
      com label centralizado). Valida criacao, exibicao, atualizacao de
      lmdTxtPainelD.Caption e fechamento. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'paneldinamico' then
    begin
      fIniciando.AppCreateForm(TfMonitorPainelDinamico, fMonitorPainelDinamico);
      fMonitorPainelDinamico.Show;
      WriteLn('paneldinamico: after Show Visible=', fMonitorPainelDinamico.Visible,
        ' Left=', fMonitorPainelDinamico.Left, ' Top=', fMonitorPainelDinamico.Top,
        ' Width=', fMonitorPainelDinamico.Width, ' Height=', fMonitorPainelDinamico.Height,
        ' pnlTxtPainelD=nil=', fMonitorPainelDinamico.pnlTxtPainelD = nil,
        ' lmdTxtPainelD=nil=', fMonitorPainelDinamico.lmdTxtPainelD = nil,
        ' imgTxtPainelD=nil=', fMonitorPainelDinamico.imgTxtPainelD = nil);
      fMonitorPainelDinamico.Left := 100;
      fMonitorPainelDinamico.Top := 100;
      fMonitorPainelDinamico.Width := 600;
      fMonitorPainelDinamico.Height := 400;
      fMonitorPainelDinamico.lmdTxtPainelD.Caption := 'Texto dinamico de teste';
      fMonitorPainelDinamico.pnlTxtPainelD.DoubleBuffered := True;
      fMonitorPainelDinamico.FormActivate(nil);
      WriteLn('paneldinamico: lmd=', fMonitorPainelDinamico.lmdTxtPainelD.Caption,
        ' doubleBuffered=', fMonitorPainelDinamico.pnlTxtPainelD.DoubleBuffered);
      Sleep(300);
      Application.ProcessMessages;
      fMonitorPainelDinamico.Close;
      WriteLn('paneldinamico: depois Close Visible=', fMonitorPainelDinamico.Visible);
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=cronometro): abre o monitor de
      cronometro. Sem skins do Delphi, mantem a aparencia (painel branco com
      label centralizado, barra de progresso na base e lista lateral de tempos
      gravados). Valida criacao, exibicao, atualizacao de lmdCrono.Caption e
      gCrono.Position, e fechamento. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'cronometro' then
    begin
      fIniciando.AppCreateForm(TfMonitorCronometro, fMonitorCronometro);
      fMonitorCronometro.Show;
      WriteLn('cronometro: after Show Visible=', fMonitorCronometro.Visible,
        ' Left=', fMonitorCronometro.Left, ' Top=', fMonitorCronometro.Top,
        ' Width=', fMonitorCronometro.Width, ' Height=', fMonitorCronometro.Height,
        ' pnlCrono=nil=', fMonitorCronometro.pnlCrono = nil,
        ' lmdCrono=nil=', fMonitorCronometro.lmdCrono = nil,
        ' imgCrono=nil=', fMonitorCronometro.imgCrono = nil,
        ' gCrono=nil=', fMonitorCronometro.gCrono = nil,
        ' pnlTempoGravado=nil=', fMonitorCronometro.pnlTempoGravado = nil,
        ' lbCrono=nil=', fMonitorCronometro.lbCrono = nil);
      fMonitorCronometro.Left := 100;
      fMonitorCronometro.Top := 100;
      fMonitorCronometro.Width := 600;
      fMonitorCronometro.Height := 400;
      fMonitorCronometro.lmdCrono.Caption := '00:05:30';
      fMonitorCronometro.gCrono.Min := 0;
      fMonitorCronometro.gCrono.Max := 600;
      fMonitorCronometro.gCrono.Position := 330;
      fMonitorCronometro.pnlCrono.DoubleBuffered := True;
      fMonitorCronometro.pnlTempoGravado.DoubleBuffered := True;
      fMonitorCronometro.lbCrono.Items.Add('Tempo gravado 1');
      fMonitorCronometro.lbCrono.Items.Add('Tempo gravado 2');
      fMonitorCronometro.FormActivate(nil);
      WriteLn('cronometro: lmd=', fMonitorCronometro.lmdCrono.Caption,
        ' gauge=', fMonitorCronometro.gCrono.Position, '/',
        fMonitorCronometro.gCrono.Max,
        ' tempos=', fMonitorCronometro.lbCrono.Items.Count);
      Sleep(300);
      Application.ProcessMessages;
      fMonitorCronometro.Close;
      WriteLn('cronometro: depois Close Visible=', fMonitorCronometro.Visible);
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=cronometroculto): abre o monitor de
      cronometro de culto. Sem skins do Delphi, mantem a aparencia (painel branco
      com dois labels de tempo centralizados e barra de progresso na base).
      Valida criacao, exibicao, atualizacao de lmdEscSb/lmdEscSbR.Caption e
      gEscSbR.Position, e fechamento. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'cronometroculto' then
    begin
      fIniciando.AppCreateForm(TfMonitorCronometroCulto, fMonitorCronometroCulto);
      fMonitorCronometroCulto.Show;
      WriteLn('cronometroculto: after Show Visible=', fMonitorCronometroCulto.Visible,
        ' Left=', fMonitorCronometroCulto.Left, ' Top=', fMonitorCronometroCulto.Top,
        ' Width=', fMonitorCronometroCulto.Width, ' Height=', fMonitorCronometroCulto.Height,
        ' pnlEscSB=nil=', fMonitorCronometroCulto.pnlEscSB = nil,
        ' imgEscSB=nil=', fMonitorCronometroCulto.imgEscSB = nil,
        ' lmdEscSb=nil=', fMonitorCronometroCulto.lmdEscSb = nil,
        ' lmdEscSbR=nil=', fMonitorCronometroCulto.lmdEscSbR = nil,
        ' gEscSbR=nil=', fMonitorCronometroCulto.gEscSbR = nil);
      fMonitorCronometroCulto.Left := 100;
      fMonitorCronometroCulto.Top := 100;
      fMonitorCronometroCulto.Width := 600;
      fMonitorCronometroCulto.Height := 400;
      fMonitorCronometroCulto.lmdEscSb.Caption := '00:10:00';
      fMonitorCronometroCulto.lmdEscSbR.Caption := '00:05:00';
      fMonitorCronometroCulto.gEscSbR.Min := 0;
      fMonitorCronometroCulto.gEscSbR.Max := 600;
      fMonitorCronometroCulto.gEscSbR.Position := 250;
      fMonitorCronometroCulto.pnlEscSB.DoubleBuffered := True;
      fMonitorCronometroCulto.FormActivate(nil);
      WriteLn('cronometroculto: lmdEscSb=', fMonitorCronometroCulto.lmdEscSb.Caption,
        ' lmdEscSbR=', fMonitorCronometroCulto.lmdEscSbR.Caption,
        ' gauge=', fMonitorCronometroCulto.gEscSbR.Position, '/',
        fMonitorCronometroCulto.gEscSbR.Max);
      Sleep(300);
      Application.ProcessMessages;
      fMonitorCronometroCulto.Close;
      WriteLn('cronometroculto: depois Close Visible=', fMonitorCronometroCulto.Visible);
      Application.Terminate;
    end;

    { Diagnostico (LOUVORJA_OPEN=fechatodas): abre uma aba e depois fecha todas }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'fechatodas' then
    begin
      tEsp := GetTickCount64 + 8000;
      while GetTickCount64 < tEsp do
      begin
        Application.ProcessMessages;
        Sleep(50);
      end;
      fmMenu.fmIndex.abrePagina(fmMenu.fmIndex.PageControl1.Pages[1]);
      if GetEnvironmentVariable('LOUVORJA_DUAS') = '1' then
        fmMenu.fmIndex.abrePagina(fmMenu.fmIndex.PageControl1.Pages[2]);
      tEsp := GetTickCount64 + 2000;
      while GetTickCount64 < tEsp do
      begin
        Application.ProcessMessages;
        Sleep(50);
      end;
      if GetEnvironmentVariable('LOUVORJA_FECHA') = 'um' then
      begin
        { fecha, pelo X de cada aba, todas as abas visiveis }
        i := 0;
        while i < fmMenu.fmIndex.PageControl1.PageCount do
        begin
          if fmMenu.fmIndex.PageControl1.Pages[i].TabVisible then
          begin
            fmMenu.fmIndex.FechaAbaConteudo(fmMenu.fmIndex.PageControl1.Pages[i]);
            i := 0;
          end
          else
            Inc(i);
        end;
      end
      else
        fmMenu.fmIndex.mnFechaTodasAbasClick(nil);
      tEsp := GetTickCount64 + QWord(StrToIntDef(GetEnvironmentVariable('LOUVORJA_HOLD_SEG'), 25)) * 1000;
      while GetTickCount64 < tEsp do
      begin
        Application.ProcessMessages;
        Sleep(50);
      end;
      Application.Terminate;
    end;
    { Diagnostico (LOUVORJA_OPEN=excesso): abre a janela Verificar arquivos em excesso }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'excesso' then
    begin
      tEsp := GetTickCount64 + 8000;
      while GetTickCount64 < tEsp do
      begin
        Application.ProcessMessages;
        Sleep(50);
      end;
      fmMenu.fmIndex.bsSkinButton36Click(nil);
    end;
    { Diagnostico (LOUVORJA_OPEN=menu): abre o menu do programa no item
      LOUVORJA_MENU_ITEM (ex.: Sobre, Opcoes) para conferir o contraste. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'menu' then
    begin
      tEsp := GetTickCount64 + 8000;
      while GetTickCount64 < tEsp do
      begin
        Application.ProcessMessages;
        Sleep(50);
      end;
      fmMenu.fmIndex.MostraAppMenu(StrToIntDef(GetEnvironmentVariable('LOUVORJA_MENU_ITEM'), 1));
      if (GetEnvironmentVariable('LOUVORJA_SOBRE_FIM') = '1') or (GetEnvironmentVariable('LOUVORJA_SOBRE_POS') <> '') then
      begin
        tEsp := GetTickCount64 + 2000;
        while GetTickCount64 < tEsp do
        begin
          Application.ProcessMessages;
          Sleep(50);
        end;
        if fmMenu.fmIndex.FindComponent('ScrollBox1') is TScrollBox then
          TScrollBox(fmMenu.fmIndex.FindComponent('ScrollBox1')).VertScrollBar.Position := StrToIntDef(GetEnvironmentVariable('LOUVORJA_SOBRE_POS'), 100000);
      end;
      tEsp := GetTickCount64 + QWord(StrToIntDef(GetEnvironmentVariable('LOUVORJA_HOLD_SEG'), 25)) * 1000;
      while GetTickCount64 < tEsp do
      begin
        Application.ProcessMessages;
        Sleep(50);
      end;
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=bibliatab): mostra a aba Biblia do
      programa principal (como o clique do usuario) para conferir o layout. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'bibliatab' then
    begin
      tEsp := GetTickCount64 + 6000;
      while GetTickCount64 < tEsp do
      begin
        Application.ProcessMessages;
        Sleep(50);
      end;
      fmMenu.fmIndex.bsRibbon1.ActivePage := fmMenu.fmIndex.bsConfBiblia;
      fmMenu.fmIndex.tsBibliaShow(nil);
      fmMenu.fmIndex.PageControl1.Visible := True;
      fmMenu.fmIndex.PageControl1.ActivePage := fmMenu.fmIndex.tsBiblia;
      fmMenu.fmIndex.AjustaGradeBiblia;
      if GetEnvironmentVariable('LOUVORJA_BIBLIA_TXT') <> '' then
      begin
        fmMenu.fmIndex.lmdBibliaTxt.Caption := GetEnvironmentVariable('LOUVORJA_BIBLIA_TXT');
        fmMenu.fmIndex.lmdBibliaInfo.Caption := GetEnvironmentVariable('LOUVORJA_BIBLIA_REF');
        fmMenu.fmIndex.ajustaTexto('BIBLIA', False);
      end;
      Application.ProcessMessages;
      { LOUVORJA_BIB_ROLA=N: rola N linhas na lista de livros (como a roda) e
        dispara um evento do dataset; a lista nao pode voltar ao topo }
      if StrToIntDef(GetEnvironmentVariable('LOUVORJA_BIB_ROLA'), 0) <> 0 then
      begin
        { espera a lista de livros ter registros (senao a rolagem nao acontece) }
        tEsp := GetTickCount64 + 20000;
        while (GetTickCount64 < tEsp) and not (fmMenu.fmIndex.DBCtrlGridBibliaLivro.DataSource.DataSet.Active
          and (fmMenu.fmIndex.DBCtrlGridBibliaLivro.DataSource.DataSet.RecordCount > 0)) do
        begin
          Application.ProcessMessages;
          Sleep(50);
        end;
        Application.ProcessMessages;
        fmMenu.fmIndex.DBCtrlGridBibliaLivro.ScrollBy(StrToIntDef(GetEnvironmentVariable('LOUVORJA_BIB_ROLA'), 0));
        Application.ProcessMessages;
        if GetEnvironmentVariable('LOUVORJA_BIB_REFRESH') = '1' then
        try
          fmMenu.fmIndex.DBCtrlGridBibliaLivro.DataSource.DataSet.Refresh;
        except
          on E: Exception do WriteLn('refresh: ', E.Message);
        end;
        Application.ProcessMessages;
      end;
      { LOUVORJA_BIB_ARRASTA=N: simula o arraste da barra (OnScroll, como o usuario) ate a posicao N }
      if StrToIntDef(GetEnvironmentVariable('LOUVORJA_BIB_ARRASTA'), -1) >= 0 then
      begin
        tEsp := GetTickCount64 + 20000;
        while (GetTickCount64 < tEsp) and not (fmMenu.fmIndex.DBCtrlGridBibliaLivro.DataSource.DataSet.Active
          and (fmMenu.fmIndex.DBCtrlGridBibliaLivro.DataSource.DataSet.RecordCount > 0)) do
        begin
          Application.ProcessMessages;
          Sleep(50);
        end;
        Application.ProcessMessages;
        k := StrToIntDef(GetEnvironmentVariable('LOUVORJA_BIB_ARRASTA'), 0);
        if Assigned(fmMenu.fmIndex.DBCtrlGridBibliaLivro.VScrollBar.OnScroll) then
          fmMenu.fmIndex.DBCtrlGridBibliaLivro.VScrollBar.OnScroll(
            fmMenu.fmIndex.DBCtrlGridBibliaLivro.VScrollBar, scTrack, k);
        Application.ProcessMessages;
      end;
      { LOUVORJA_BIB_VERSAO=SIGLA: troca a versao no combo e dispara a mudanca }
      if GetEnvironmentVariable('LOUVORJA_BIB_VERSAO') <> '' then
      begin
        tEsp := GetTickCount64 + 15000;
        while (GetTickCount64 < tEsp) and not (fmMenu.fmIndex.DBCtrlGridBibliaLivro.DataSource.DataSet.Active
          and (fmMenu.fmIndex.DBCtrlGridBibliaLivro.DataSource.DataSet.RecordCount > 0)) do
        begin
          Application.ProcessMessages;
          Sleep(50);
        end;
        fmMenu.fmIndex.dblBibVersao.KeyValue := GetEnvironmentVariable('LOUVORJA_BIB_VERSAO');
        fmMenu.fmIndex.dblBibVersaoChange(nil);
        Application.ProcessMessages;
        tEsp := GetTickCount64 + 3000;
        while GetTickCount64 < tEsp do
        begin
          Application.ProcessMessages;
          Sleep(50);
        end;
        WriteLn(StdErr, 'versiculos=', DM.qrBIBLIA_VERSICULOS.RecordCount, ' ativo=', DM.qrBIBLIA_VERSICULOS.Active);
        if DM.qrBIBLIA_VERSICULOS.Active and (DM.qrBIBLIA_VERSICULOS.RecordCount > 0) then
          fmMenu.fmIndex.DBCtrlGridBibliaVersiculoClick(nil);
        Application.ProcessMessages;
        WriteLn(StdErr, 'apos clique info=', fmMenu.fmIndex.lmdBibliaInfo.Caption, ' txt=', Copy(fmMenu.fmIndex.lmdBibliaTxt.Caption, 1, 60));
        WriteLn(StdErr, 'versao: combo=', string(fmMenu.fmIndex.dblBibVersao.KeyValue),
          ' loadCol=', fmMenu.fmIndex.loadCol.Strings.Values['BIBLIA_VERSAO'],
          ' info=', fmMenu.fmIndex.lmdBibliaInfo.Caption);
      end;
      tEsp := GetTickCount64 + QWord(StrToIntDef(GetEnvironmentVariable('LOUVORJA_HOLD_SEG'), 25)) * 1000;
      while GetTickCount64 < tEsp do
      begin
        Application.ProcessMessages;
        Sleep(50);
      end;
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=bibliaproj): abre a projecao da Biblia
      em tela cheia pelo mesmo caminho do app (texto copiado para o monitor e
      ajustaTexto('BIBLIA', True)). LOUVORJA_BIBLIA_TXT e LOUVORJA_BIBLIA_REF
      definem o versiculo. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'bibliaproj' then
    begin
      fIniciando.AppCreateForm(TfMonitorBiblia, fMonitorBiblia);
      fMonitorBiblia.Left := 0;
      fMonitorBiblia.Top := 0;
      fMonitorBiblia.Width := Screen.Width;
      fMonitorBiblia.Height := Screen.Height;
      fMonitorBiblia.Show;
      fMonitorBiblia.pnlBiblia.Color := clBlack;
      fMonitorBiblia.lmdBibliaTxt.Font.Name := 'Arial Rounded MT Bold';
      fMonitorBiblia.lmdBibliaTxt.Font.Height := Trunc((fMonitorBiblia.pnlBiblia.Height/100)*7);
      fMonitorBiblia.lmdBibliaTxt.Font.Color := clWhite;
      fMonitorBiblia.lmdBibliaInfo.Font.Name := 'Arial Rounded MT Bold';
      fMonitorBiblia.lmdBibliaInfo.Font.Height := Trunc((fMonitorBiblia.pnlBiblia.Height/100)*7);
      fMonitorBiblia.lmdBibliaInfo.Font.Color := TColor($000066FF);
      fMonitorBiblia.lmdBibliaTxt.Caption := GetEnvironmentVariable('LOUVORJA_BIBLIA_TXT');
      fMonitorBiblia.lmdBibliaInfo.Caption := GetEnvironmentVariable('LOUVORJA_BIBLIA_REF');
      Application.ProcessMessages;
      fmMenu.fmIndex.ajustaTexto('BIBLIA', True);
      Application.ProcessMessages;
      WriteLn('bibliaproj: txt_linhas=', fMonitorBiblia.lmdBibliaTxt.Caption);
      tEsp := GetTickCount64 + 25000;
      while GetTickCount64 < tEsp do
      begin
        Application.ProcessMessages;
        Sleep(50);
      end;
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=biblia): abre o monitor de biblia.
      Sem skins do Delphi, mantem a aparencia (painel branco com imagem de
      fundo e dois labels de texto). Valida criacao, exibicao, atualizacao de
      lmdBibliaTxt/lmdBibliaInfo.Caption e fechamento. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'biblia' then
    begin
      fIniciando.AppCreateForm(TfMonitorBiblia, fMonitorBiblia);
      fMonitorBiblia.Show;
      WriteLn('biblia: after Show Visible=', fMonitorBiblia.Visible,
        ' Left=', fMonitorBiblia.Left, ' Top=', fMonitorBiblia.Top,
        ' Width=', fMonitorBiblia.Width, ' Height=', fMonitorBiblia.Height,
        ' pnlBiblia=nil=', fMonitorBiblia.pnlBiblia = nil,
        ' imgBiblia=nil=', fMonitorBiblia.imgBiblia = nil,
        ' lmdBibliaTxt=nil=', fMonitorBiblia.lmdBibliaTxt = nil,
        ' lmdBibliaInfo=nil=', fMonitorBiblia.lmdBibliaInfo = nil);
      fMonitorBiblia.Left := 100;
      fMonitorBiblia.Top := 100;
      fMonitorBiblia.Width := 600;
      fMonitorBiblia.Height := 400;
      fMonitorBiblia.lmdBibliaTxt.Caption := 'Joao 3:16';
      fMonitorBiblia.lmdBibliaInfo.Caption := 'Porque Deus amou o mundo';
      fMonitorBiblia.pnlBiblia.DoubleBuffered := True;
      fMonitorBiblia.FormActivate(nil);
      WriteLn('biblia: txt=', fMonitorBiblia.lmdBibliaTxt.Caption,
        ' info=', fMonitorBiblia.lmdBibliaInfo.Caption,
        ' doubleBuffered=', fMonitorBiblia.pnlBiblia.DoubleBuffered);
      Sleep(300);
      Application.ProcessMessages;
      fMonitorBiblia.Close;
      WriteLn('biblia: depois Close Visible=', fMonitorBiblia.Visible);
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=bibliabusca): abre o monitor de
      busca biblica. Sem skins do Delphi, mantem a aparencia (painel branco
      com imagem de fundo e dois labels de texto). Valida criacao, exibicao,
      atualizacao de lmdBibliaBuscaTxt/lmdBibliaBuscaInfo.Caption e fechamento. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'bibliabusca' then
    begin
      fIniciando.AppCreateForm(TfMonitorBibliaBusca, fMonitorBibliaBusca);
      fMonitorBibliaBusca.Show;
      WriteLn('bibliabusca: after Show Visible=', fMonitorBibliaBusca.Visible,
        ' Left=', fMonitorBibliaBusca.Left, ' Top=', fMonitorBibliaBusca.Top,
        ' Width=', fMonitorBibliaBusca.Width, ' Height=', fMonitorBibliaBusca.Height,
        ' pnlBibliaBusca=nil=', fMonitorBibliaBusca.pnlBibliaBusca = nil,
        ' imgBibliaBusca=nil=', fMonitorBibliaBusca.imgBibliaBusca = nil,
        ' lmdBibliaBuscaTxt=nil=', fMonitorBibliaBusca.lmdBibliaBuscaTxt = nil,
        ' lmdBibliaBuscaInfo=nil=', fMonitorBibliaBusca.lmdBibliaBuscaInfo = nil);
      fMonitorBibliaBusca.Left := 100;
      fMonitorBibliaBusca.Top := 100;
      fMonitorBibliaBusca.Width := 600;
      fMonitorBibliaBusca.Height := 400;
      fMonitorBibliaBusca.lmdBibliaBuscaTxt.Caption := 'Salmo 23';
      fMonitorBibliaBusca.lmdBibliaBuscaInfo.Caption := 'O Senhor e o meu pastor';
      fMonitorBibliaBusca.pnlBibliaBusca.DoubleBuffered := True;
      fMonitorBibliaBusca.FormActivate(nil);
      WriteLn('bibliabusca: txt=', fMonitorBibliaBusca.lmdBibliaBuscaTxt.Caption,
        ' info=', fMonitorBibliaBusca.lmdBibliaBuscaInfo.Caption,
        ' doubleBuffered=', fMonitorBibliaBusca.pnlBibliaBusca.DoubleBuffered);
      Sleep(300);
      Application.ProcessMessages;
      fMonitorBibliaBusca.Close;
      WriteLn('bibliabusca: depois Close Visible=', fMonitorBibliaBusca.Visible);
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=menumusicas): abre o monitor de
      menu de musicas. Sem skins do Delphi, mantem a aparencia (painel
      superior com titulo/subtitulo/capa e grade de musicas abaixo).
      Valida criacao, exibicao, atualizacao de lblTitulo/lblSubtitulo.Caption
      e fechamento. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'menumusicas' then
    begin
      fIniciando.AppCreateForm(TfMonitorMenuMusicas, fMonitorMenuMusicas);
      fMonitorMenuMusicas.Show;
      WriteLn('menumusicas: after Show Visible=', fMonitorMenuMusicas.Visible,
        ' Left=', fMonitorMenuMusicas.Left, ' Top=', fMonitorMenuMusicas.Top,
        ' Width=', fMonitorMenuMusicas.Width, ' Height=', fMonitorMenuMusicas.Height,
        ' Panel1=nil=', fMonitorMenuMusicas.Panel1 = nil,
        ' DBCtrlGrid=nil=', fMonitorMenuMusicas.DBCtrlGrid = nil,
        ' Panel4=nil=', fMonitorMenuMusicas.Panel4 = nil,
        ' imgCapa=nil=', fMonitorMenuMusicas.imgCapa = nil,
        ' lblTitulo=nil=', fMonitorMenuMusicas.lblTitulo = nil,
        ' lblSubtitulo=nil=', fMonitorMenuMusicas.lblSubtitulo = nil);
      fMonitorMenuMusicas.Left := 100;
      fMonitorMenuMusicas.Top := 100;
      fMonitorMenuMusicas.Width := 600;
      fMonitorMenuMusicas.Height := 400;
      fMonitorMenuMusicas.lblTitulo.Caption := 'Nosso Sol e Jesus';
      fMonitorMenuMusicas.lblSubtitulo.Caption := '1992.bmp - 6 musicas';
      fMonitorMenuMusicas.Panel4.DoubleBuffered := True;
      fMonitorMenuMusicas.Panel1.DoubleBuffered := True;
      fMonitorMenuMusicas.FormActivate(nil);
      WriteLn('menumusicas: titulo=', fMonitorMenuMusicas.lblTitulo.Caption,
        ' subtitulo=', fMonitorMenuMusicas.lblSubtitulo.Caption);
      Sleep(300);
      Application.ProcessMessages;
      fMonitorMenuMusicas.Close;
      WriteLn('menumusicas: depois Close Visible=', fMonitorMenuMusicas.Visible);
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=liturgia): abre o editor de liturgia.
      Versao simplificada (sem datasets FireDAC/ADO): valida criacao,
      exibicao, mudanca de tipo de item via cbItens e fechamento. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'liturgia' then
    begin
      fIniciando.AppCreateForm(TfLiturgia, fLiturgia);
      fLiturgia.Show;
      WriteLn('liturgia: after Show Visible=', fLiturgia.Visible,
        ' Left=', fLiturgia.Left, ' Top=', fLiturgia.Top,
        ' Width=', fLiturgia.Width, ' Height=', fLiturgia.Height,
        ' Panel1=nil=', fLiturgia.Panel1 = nil,
        ' cbItens=nil=', fLiturgia.cbItens = nil,
        ' txtItem=nil=', fLiturgia.txtItem = nil,
        ' btAdd=nil=', fLiturgia.btAdd = nil,
        ' btDel=nil=', fLiturgia.btDel = nil,
        ' pnlAnotacoes=nil=', fLiturgia.pnlAnotacoes = nil,
        ' pnlArquivo=nil=', fLiturgia.pnlArquivo = nil,
        ' pnlSite=nil=', fLiturgia.pnlSite = nil,
        ' pnlItensAgendados=nil=', fLiturgia.pnlItensAgendados = nil,
        ' pnlHinos=nil=', fLiturgia.pnlHinos = nil,
        ' imgCapa=nil=', fLiturgia.imgCapa = nil,
        ' edtAnotacao=nil=', fLiturgia.edtAnotacao = nil,
        ' edtDiretorio=nil=', fLiturgia.edtDiretorio = nil,
        ' edtDiretorioInfo=nil=', fLiturgia.edtDiretorioInfo = nil,
        ' urlSite=nil=', fLiturgia.urlSite = nil,
        ' dblItem=nil=', fLiturgia.dblItem = nil);
      fLiturgia.Left := 100;
      fLiturgia.Top := 100;
      fLiturgia.Width := 600;
      fLiturgia.Height := 400;
      fLiturgia.id := 'item_teste';
      fLiturgia.arquivoInicial := '';
      fLiturgia.FormActivate(nil);
      WriteLn('liturgia: id=', fLiturgia.id,
        ' cbItensIndex=', fLiturgia.cbItens.ItemIndex,
        ' anotacoes_vis=', fLiturgia.pnlAnotacoes.Visible,
        ' arquivo_vis=', fLiturgia.pnlArquivo.Visible,
        ' site_vis=', fLiturgia.pnlSite.Visible,
        ' itensag_vis=', fLiturgia.pnlItensAgendados.Visible,
        ' hinos_vis=', fLiturgia.pnlHinos.Visible);
      Sleep(300);
      Application.ProcessMessages;
      fLiturgia.Close;
      WriteLn('liturgia: depois Close Visible=', fLiturgia.Visible);
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=itensagendados): abre o editor de
      itens agendados. Versao simplificada (sem datasets cdsItensAgendados/
      cdsCategoriasItensAgendados): valida criacao, exibicao, mudanca de
      tipo (categoria/item) e fechamento. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'itensagendados' then
    begin
      fIniciando.AppCreateForm(TfItensAgendados, fItensAgendados);
      fItensAgendados.Show;
      WriteLn('itensagendados: after Show Visible=', fItensAgendados.Visible,
        ' Left=', fItensAgendados.Left, ' Top=', fItensAgendados.Top,
        ' Width=', fItensAgendados.Width, ' Height=', fItensAgendados.Height,
        ' pnlCategoria=nil=', fItensAgendados.pnlCategoria = nil,
        ' pnlItem=nil=', fItensAgendados.pnlItem = nil,
        ' txtCategoria=nil=', fItensAgendados.txtCategoria = nil,
        ' txtArquivo=nil=', fItensAgendados.txtArquivo = nil,
        ' txtArquivoInfo=nil=', fItensAgendados.txtArquivoInfo = nil,
        ' btSave=nil=', fItensAgendados.btSave = nil,
        ' btDel=nil=', fItensAgendados.btDel = nil);
      fItensAgendados.Left := 100;
      fItensAgendados.Top := 100;
      fItensAgendados.Width := 518;
      fItensAgendados.Height := 140;
      fItensAgendados.id := 'item_teste';
      fItensAgendados.tipo := 'ITEM';
      fItensAgendados.FormActivate(nil);
      WriteLn('itensagendados: tipo=', fItensAgendados.tipo,
        ' caption=', fItensAgendados.Caption,
        ' categoria_vis=', fItensAgendados.pnlCategoria.Visible,
        ' item_vis=', fItensAgendados.pnlItem.Visible);
      Sleep(300);
      Application.ProcessMessages;
      fItensAgendados.Close;
      WriteLn('itensagendados: depois Close Visible=', fItensAgendados.Visible);
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=arquivosexcesso): abre o verificador
      de arquivos em excesso. Versao simplificada (sem consulta ao banco de
      dados via TFDQuery): valida criacao, exibicao, listagem de arquivos do
      sistema e fechamento. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'arquivosexcesso' then
    begin
      fIniciando.AppCreateForm(TfArquivosExcesso, fArquivosExcesso);
      fArquivosExcesso.Show;
      WriteLn('arquivosexcesso: after Show Visible=', fArquivosExcesso.Visible,
        ' Left=', fArquivosExcesso.Left, ' Top=', fArquivosExcesso.Top,
        ' Width=', fArquivosExcesso.Width, ' Height=', fArquivosExcesso.Height,
        ' bsSkinPanel2=nil=', fArquivosExcesso.bsSkinPanel2 = nil,
        ' lvArquivos=nil=', fArquivosExcesso.lvArquivos = nil,
        ' lbArquivos=nil=', fArquivosExcesso.lbArquivos = nil,
        ' gProgresso=nil=', fArquivosExcesso.gProgresso = nil,
        ' lblStatus=nil=', fArquivosExcesso.lblStatus = nil,
        ' btFechar=nil=', fArquivosExcesso.btFechar = nil,
        ' btApaga=nil=', fArquivosExcesso.btApaga = nil,
        ' btVerifica=nil=', fArquivosExcesso.btVerifica = nil,
        ' btMarcarTodos=nil=', fArquivosExcesso.btMarcarTodos = nil,
        ' btDesmarcarTodos=nil=', fArquivosExcesso.btDesmarcarTodos = nil,
        ' btInverter=nil=', fArquivosExcesso.btInverter = nil);
      fArquivosExcesso.Left := 100;
      fArquivosExcesso.Top := 100;
      fArquivosExcesso.Width := 673;
      fArquivosExcesso.Height := 316;
      fArquivosExcesso.FormActivate(nil);
      WriteLn('arquivosexcesso: itens=', fArquivosExcesso.lvArquivos.Items.Count,
        ' lblStatus=', fArquivosExcesso.lblStatus.Caption);
      Sleep(300);
      Application.ProcessMessages;
      fArquivosExcesso.Close;
      WriteLn('arquivosexcesso: depois Close Visible=', fArquivosExcesso.Visible);
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=editorslides): abre o editor de
      slides. Versao simplificada (sem datasets FireDAC/BASS): valida
      criacao, exibicao e fechamento. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'editorslides' then
    begin
      fIniciando.AppCreateForm(TfEditorSlides, fEditorSlides);
      fEditorSlides.Show;
      WriteLn('editorslides: after Show Visible=', fEditorSlides.Visible,
        ' Left=', fEditorSlides.Left, ' Top=', fEditorSlides.Top,
        ' Width=', fEditorSlides.Width, ' Height=', fEditorSlides.Height,
        ' Panel1=nil=', fEditorSlides.Panel1 = nil,
        ' dbGrid=nil=', fEditorSlides.dbGrid = nil,
        ' lblSlides=nil=', fEditorSlides.lblSlides = nil,
        ' lblLetra=nil=', fEditorSlides.lblLetra = nil,
        ' lblLetra_aux=nil=', fEditorSlides.lblLetra_aux = nil,
        ' textoLetra=nil=', fEditorSlides.textoLetra = nil,
        ' textoLetraAux=nil=', fEditorSlides.textoLetraAux = nil,
        ' imgFundo=nil=', fEditorSlides.imgFundo = nil,
        ' pnlLetra=nil=', fEditorSlides.pnlLetra = nil);
      fEditorSlides.Left := 100;
      fEditorSlides.Top := 100;
      fEditorSlides.Width := 800;
      fEditorSlides.Height := 600;
      fEditorSlides.FormActivate(nil);
      WriteLn('editorslides: lblSlides=', fEditorSlides.lblSlides.Caption,
        ' lblLetra=', fEditorSlides.lblLetra.Caption,
        ' lblLetra_aux=', fEditorSlides.lblLetra_aux.Caption,
        ' textoLetra=', fEditorSlides.textoLetra.Text);
      Sleep(300);
      Application.ProcessMessages;
      fEditorSlides.Close;
      WriteLn('editorslides: depois Close Visible=', fEditorSlides.Visible);
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=projecao): abre a projecao pelo mesmo
      caminho do menu (fmIndex.abreLetraMusica), sem clique. LOUVORJA_MUSICA_ID
      escolhe a musica (padrao 1573) e LOUVORJA_PROJ_SEG os segundos de espera
      (padrao 8) para captura de tela. LOUVORJA_PROJ_VEZES repete a abertura
      (para ver a primeira execucao x a segunda). }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'projecao' then
    begin
      vezes := StrToIntDef(GetEnvironmentVariable('LOUVORJA_PROJ_VEZES'), 1);
      for i := 1 to vezes do
      begin
        fmMenu.fmIndex.abreLetraMusica('BD', '',
          StrToIntDef(GetEnvironmentVariable('LOUVORJA_MUSICA_ID'), 1573),
          GetEnvironmentVariable('LOUVORJA_PROJ_AUDIO') = '1');
        { LOUVORJA_PROJ_SLIDE=N: avanca ate o slide N (como o botao proximo) }
        n := StrToIntDef(GetEnvironmentVariable('LOUVORJA_PROJ_SLIDE'), 1);
        Sleep(1500);
        Application.ProcessMessages;
        for k := 2 to n do
          if fmMusica.fMusica <> nil then
            fmMusica.fMusica.acaoSlide('prox');
        tEsp := GetTickCount64 + QWord(StrToIntDef(GetEnvironmentVariable('LOUVORJA_PROJ_SEG'), 8)) * 1000;
        while GetTickCount64 < tEsp do
        begin
          Application.ProcessMessages;
          Sleep(50);
        end;
        { LOUVORJA_PROJ_REACT=1: simula a troca de foco (nova ativacao da projecao)
          depois que os slides ja carregaram, e avanca um slide: nao pode dar
          "inactive dataset" nem deixar a janela sem slides }
        if (GetEnvironmentVariable('LOUVORJA_PROJ_REACT') = '1') and (fmMusica.fMusica <> nil) then
        begin
          fmMusica.fMusica.FormActivate(nil);
          fmMusica.fMusica.acaoSlide('prox');
          WriteLn('REACT: slides=', DM.cdsSLIDE_MUSICA.RecordCount, ' ativo=', DM.cdsSLIDE_MUSICA.Active);
          tEsp := GetTickCount64 + 3000;
          while GetTickCount64 < tEsp do
          begin
            Application.ProcessMessages;
            Sleep(50);
          end;
        end;
      end;
      Application.Terminate;
    end;

    { Diagnostico do port (LOUVORJA_OPEN=musica): constroi o fmMusica e roda o
      FormActivate com uma musica do banco, exercitando carregaMusica/
      carregaSlides/slide sem depender de clique. LOUVORJA_MUSICA_ID escolhe
      a musica (padrao 1573). }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'musica' then
    begin
      fIniciando.AppCreateForm(TfMusicaOperador, fMusicaOperador);
      fIniciando.AppCreateForm(TfMusicaRetorno, fMusicaRetorno);
      fIniciando.AppCreateForm(TfMusica, fMusica);

      fMusicaOperador.Show;
      fMusicaOperador.Width := 719;
      fMusicaOperador.Height := 367;
      Application.ProcessMessages;
      WriteLn('operador layout: painel2=', fMusicaOperador.Panel2.Width,
        ' grid=', fMusicaOperador.DBGrid1.Width, 'x', fMusicaOperador.DBGrid1.Height,
        ' vis=', fMusicaOperador.DBGrid1.Visible,
        ' cols=', fMusicaOperador.DBGrid1.Columns.Count,
        ' letra=', fMusicaOperador.pnlLetra.Width, 'x', fMusicaOperador.pnlLetra.Height,
        ' prog=', fMusicaOperador.pnlProgress.Top,
        ' botoes=', fMusicaOperador.Panel3.Top,
        ' erro=', fMusicaOperador.pnlErroMsg.Top,
        ' icone_bt=', fMusicaOperador.bsSkinSpeedButton3.ImageIndex);

      fMusica.musicaID := StrToIntDef(GetEnvironmentVariable('LOUVORJA_MUSICA_ID'), 1573);
      fMusica.tipo := 'BD';
      fMusica.audio := False;
      fMusica.FormActivate(nil);
      WriteLn('fmMusica self-test: slides=', DM.cdsSLIDE_MUSICA.RecordCount,
        ' atual=', fMusica.nslide,
        ' lbl=', fMusicaOperador.lblSlides.Caption);

      fMusicaOperador.bsSkinSpeedButton3Click(nil);
      WriteLn('operador prox: nslide=', fMusica.nslide,
        ' lbl=', fMusicaOperador.lblSlides.Caption);
      fMusicaOperador.bsSkinSpeedButton1Click(nil);
      WriteLn('operador ant: nslide=', fMusica.nslide);
      fMusicaOperador.bsSkinSpeedButton4Click(nil);
      WriteLn('operador ult: nslide=', fMusica.nslide);
      fMusicaOperador.bsSkinSpeedButton5Click(nil);
      WriteLn('operador pri: nslide=', fMusica.nslide);
      DM.cdsSLIDE_MUSICA.RecNo := 10;
      fMusicaOperador.DBGrid1CellClick(nil);
      WriteLn('operador clique 10: nslide=', fMusica.nslide,
        ' lbl=', fMusicaOperador.lblSlides.Caption);
      fMusicaOperador.btPausePlayClick(nil);
      WriteLn('operador pause: icone=', fMusicaOperador.btPausePlay.ImageIndex);
      fMusicaOperador.btPausePlayClick(nil);
      WriteLn('operador play: icone=', fMusicaOperador.btPausePlay.ImageIndex);

      fMusica.Close;
      FreeAndNil(fMusicaRetorno);
      FreeAndNil(fMusicaOperador);
    end;

    { Diagnostico do port (LOUVORJA_OPEN=operador): percorre o caminho real do
      fmMenu (abreLetraMusica), que cria operador/retorno/projecao e posiciona
      nas telas configuradas. }
    if GetEnvironmentVariable('LOUVORJA_OPEN') = 'operador' then
    begin
      fmMenu.fmIndex.abreLetraMusica('BD', '',
        StrToIntDef(GetEnvironmentVariable('LOUVORJA_MUSICA_ID'), 1573), False);
      Application.ProcessMessages;
      if (fMusicaOperador = nil) or (fMusica = nil) then
        WriteLn('operador real: FALHOU op=', PtrUInt(fMusicaOperador),
          ' mus=', PtrUInt(fMusica))
      else
      begin
        WriteLn('operador real: vis=', fMusicaOperador.Visible,
          ' grid=', fMusicaOperador.DBGrid1.Width, 'x', fMusicaOperador.DBGrid1.Height,
          ' cols=', fMusicaOperador.DBGrid1.Columns.Count,
          ' slides=', DM.cdsSLIDE_MUSICA.RecordCount,
          ' nslide=', fMusica.nslide,
          ' lbl=', fMusicaOperador.lblSlides.Caption,
          ' letra_vis=', fMusicaOperador.lblLetra.Visible,
          ' letra=', fMusicaOperador.lblLetra.Caption,
          ' painel=', fMusicaOperador.pnlLetra.Width, 'x', fMusicaOperador.pnlLetra.Height,
          ' info=', fMusicaOperador.pnlInfo.Visible, ':', fMusicaOperador.pnlInfo.Caption);
        fMusicaOperador.bsSkinSpeedButton3Click(nil);
        WriteLn('operador real prox: nslide=', fMusica.nslide,
          ' lbl=', fMusicaOperador.lblSlides.Caption);
        DM.cdsSLIDE_MUSICA.RecNo := 5;
        fMusicaOperador.DBGrid1CellClick(nil);
        WriteLn('operador real clique 5: nslide=', fMusica.nslide,
          ' lbl=', fMusicaOperador.lblSlides.Caption);
        if GetEnvironmentVariable('LOUVORJA_HOLD') = '1' then
        begin
          { Mantem o operador visivel para conferencia por screenshot; o
            modo normal continua fechando a projecao. }
          fMusica.Hide;
          if (fMusicaRetorno <> nil) then
            fMusicaRetorno.Hide;
          fMusicaOperador.pnlProgress.Visible := True;
          fMusicaOperador.btPausePlay.Visible := True;
          fMusicaOperador.gSlide.Max := 30;
          fMusicaOperador.gSlide.Position := 12;
          fMusicaOperador.gSlideTotal.Max := 71;
          fMusicaOperador.gSlideTotal.Position := 5;
          fMusicaOperador.lblTempo.Caption := '00:12 / 03:45';
          fMusicaOperador.BringToFront;
          fMusicaOperador.SetFocus;
        end
        else if GetEnvironmentVariable('LOUVORJA_HOLD') = 'projecao' then
        begin
          { Variante do diagnostico para conferir a tela de projecao. }
          fMusicaOperador.Hide;
          if (fMusicaRetorno <> nil) then
            fMusicaRetorno.Hide;
          fMusica.Show;
          fMusica.BringToFront;
        end
        else if GetEnvironmentVariable('LOUVORJA_HOLD') = 'retorno' then
        begin
          { Variante do diagnostico para conferir a tela de retorno. }
          fMusica.Hide;
          fMusicaOperador.Hide;
          fMusicaRetorno.Show;
          fMusicaRetorno.BringToFront;
        end
        else
          fMusica.Close;
      end;
    end;

    //**CHECA VERSÃO E NOVAS VERSÕES********************************************
    fmMenu.fmIndex.gravaParam('Config', 'VersaoExe', fmMenu.fmIndex.VersaoExe);
    DM.tmrVersao.Enabled := True;
    { No modo de conferencia por screenshot o dialogo de nova versao
      cobriria a tela do operador; o timer e desligado apenas nesse modo. }
    if GetEnvironmentVariable('LOUVORJA_HOLD') <> '' then
      DM.tmrVersao.Enabled := False;

    //**ABRE A LITURGIA RECEBIDA************************************************
    //Com a interface pronta. Arquivo ruim nao encerra o programa: aqui ha
    //uma sessao inteira para preservar, diferente do ramo externo.
    if llja then
      fmMenu.fmIndex.processaArquivo(ParamStr(1), False);

    fmMenu.fmIndex.carrega_opc := True;
  end;

  fIniciando.Visible := False;


  if DM.tmrSair.Enabled = True then
    Exit;
  { O original fazia aqui Timer1.Destroy; no LCL destruir o timer dentro do
    proprio OnTimer derruba o programa. Ja esta desabilitado no inicio e o
    form morre junto com o app. }
end;

function TfIniciando.Translate(txt: string): string;
var
  tra: string;
begin
  if Trim(LANG) = '' then
  begin
    Result := txt;
    Exit;
  end;

  if (Trim(txt) <> '') then
  begin
    tra := vLang.Strings.Values[txt];
    if (Trim(tra) <> '') then
      Result := tra
    else
    begin
      vLang.Strings.Values[txt] := txt;
      Result := txt;
      if (paramexec.Strings.Values['lang'] <> '') then
      begin
        if not DirectoryExists(ExtractFilePath(Application.ExeName) + 'lang' +
          PathDelim) then
          ForceDirectories(ExtractFilePath(Application.ExeName) + 'lang' +
            PathDelim);
        vLang.Strings.SaveToFile(ExtractFilePath(Application.ExeName) + 'lang' +
          PathDelim + paramexec.Strings.Values['lang'] + '.txt');
      end;
    end;
  end;
end;

procedure TfIniciando.TranslateForm(Form: TForm);
var
  i, j: integer;
  pi: PPropInfo;
  comp: TComponent;
begin
  Form.Caption := Translate(Form.Caption);
  for i := Form.ComponentCount - 1 downto 0 do
  begin
    comp := Form.Components[i];
    try
      if comp is TPageControl then
      begin
        for j := 0 to TPageControl(comp).PageCount - 1 do
          if Trim(TPageControl(comp).Pages[j].Caption) <> '' then
            TPageControl(comp).Pages[j].Caption :=
              Translate(TPageControl(comp).Pages[j].Caption);
      end
      else if comp is TPopupMenu then
      begin
        for j := 0 to TPopupMenu(comp).Items.Count - 1 do
          TPopupMenu(comp).Items[j].Caption :=
            Translate(TPopupMenu(comp).Items[j].Caption);
      end
      else if comp is TDBGrid then
      begin
        for j := 0 to TDBGrid(comp).Columns.Count - 1 do
          TDBGrid(comp).Columns[j].Title.Caption :=
            Translate(TDBGrid(comp).Columns[j].Title.Caption);
      end
      else if comp is TRadioGroup then
      begin
        for j := 0 to TRadioGroup(comp).Items.Count - 1 do
          TRadioGroup(comp).Items[j] :=
            Translate(TRadioGroup(comp).Items[j]);
      end
      else if comp is TCheckListBox then
      begin
        for j := 0 to TCheckListBox(comp).Items.Count - 1 do
          TCheckListBox(comp).Items[j] :=
            Translate(TCheckListBox(comp).Items[j]);
      end
      else if comp is TTabControl then
      begin
        for j := 0 to TTabControl(comp).Tabs.Count - 1 do
          TTabControl(comp).Tabs[j] := Translate(TTabControl(comp).Tabs[j]);
      end
      else
      begin
        pi := GetPropInfo(comp.ClassInfo, 'Caption');
        if (pi <> nil) and (Trim(GetStrProp(comp, pi)) <> '') then
          SetStrProp(comp, pi, Translate(GetStrProp(comp, pi)));
      end;
    except
      // componente sem a propriedade esperada: ignora (como no Delphi)
    end;
  end;
end;

end.
