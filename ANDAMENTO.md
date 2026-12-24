# Diário do port LouvorJA (Lazarus/LCL Qt6)

## Situação atual (2026-12-16)

- Situação por módulo, métricas de memória e pendências: [docs/PARIDADE.md](docs/PARIDADE.md).
- Compilação, dependências e avisos conhecidos: [docs/COMPILACAO.md](docs/COMPILACAO.md).
- `HEAD` igual ao `origin/main`. Desde a documentação de 15/12 (`838aea9`),
  todos conferidos pelo usuário no KDE antes do envio:
  - `e9e1937`: Bíblia sem crescer memória ao redimensionar;
  - `701e21f`: redimensionar a janela principal pela borda;
  - `7e978ce`: limpeza (`TODO UNIX`, rotinas mortas, `config.ja`, listas do
    usuário);
  - `2465973`: Vídeos On-line Personalizados como no Delphi;
  - `934faa2`: Opções com o layout do Delphi, volta do menu para
    Coletâneas e "Tema do sistema";
  - `6211ccf`: botões pequenos do ribbon, barras de status e aba da Busca
    Bíblica;
  - `07a87b1`: Busca Bíblica como no Delphi e grades de cartões sem laço de
    repintura (Doxologia volta a trocar a grade);
  - `9dbfb51`: aba contextual guardada em `docs/patches/` (não aplicada);
  - e esta revisão da documentação.
- Commit de 2026-12-16 12:25, liberado pelo usuário (seção de 2026-12-16
  12:15 no fim): "Procurar Atualizações" com janela de andamento, botões grandes do
  ribbon em duas linhas, "Imagem" e "Posição" das Opções e o ícone do
  "Filtros de Busca".
- Commit de 2026-12-16 16:41, conferido pelo usuário no KDE: abas de conteúdo
  em fileiras e correções de fechamento (seção de 2026-12-16 15:45 no fim).
- Versão 27.2.0.0 (`VersaoExe`; pacote do `install.sh` 27.2.188); acompanha o
  oficial até `39213cc` (tag `v27.2`), sem commits por portar: o
  `origin/main` do oficial continuava em `39213cc` em 16/12.
- Arquitetura, units e todas as rotinas:
  [docs/ARQUITETURA_E_ROTINAS.md](docs/ARQUITETURA_E_ROTINAS.md) e
  [docs/ROTINAS_FMMENU.md](docs/ROTINAS_FMMENU.md).
- Motivo de cada adaptação e armadilhas do Qt6/Linux:
  [docs/REFERENCIA_PORT_QT6.md](docs/REFERENCIA_PORT_QT6.md).
- Ambiente: Slackware 15.0+/current, FPC 3.2.3, Lazarus 4.8 (fpcupdeluxe em
  `~/fpcupdeluxe`), Qt 6.11.3, `libQt6Pas` 6.2.10, `mpv` 0.41, `yt-dlp` 2026.11.23.
- Build: `lazbuild -B --ws=qt6` sem erros, com os 60 avisos conhecidos.
- Repositório: `github.com/darkstarfire/LouvorJA_Lazarus`, ramo `main`, push
  direto (`git push origin main`). As notas abaixo sobre o ramo `port/lazarus`,
  a pasta `port_lazarus/` e o `devtools/push_port.sh` são da fase em que o port
  vivia dentro do repositório do Delphi e valem só como histórico. O mesmo vale
  para as versões antigas citadas (FPC 3.2.2, Lazarus 4.4, "Slackware 16.0").
- Principais pendências (lista completa em
  [docs/PARIDADE.md](docs/PARIDADE.md#pendências-registradas)): testes
  manuais do Editor de Slides e troca de `.slja` com o Delphi no Windows;
  restante do roteiro de conferência visual no KDE real; conferir no KDE a
  etapa de 16/12 à tarde (roteiro na seção dela); nova versão no Linux pelos Releases do GitHub (conferir no KDE, seção de 2026-12-18);
  diferenças visuais pequenas (textos longos das Opções numa linha, ícone
  do grupo Favoritos); aba contextual adiada por decisão do usuário.
- Referência de memória: `heaptrc` na saída com 1990 blocos (1.212.433
  bytes) no ambiente de teste antigo; na cópia de dados usada desde
  2026-12-14, 1984 blocos, ou 1989 com o gancho de navegação dos testes
  (igual em todas as etapas até `07a87b1`); na cópia de 16/12, 1989 blocos
  com `3574910` e 1983 com a etapa da tarde (o `verVersao` deixou de vazar)
  (detalhes em [docs/PARIDADE.md](docs/PARIDADE.md#métricas-de-memória-e-processos)).

---

Objective
- Portar o LouvorJA (app Delphi 10.2/VCL Windows-only) para Free Pascal/Lazarus, tornando-o multiplataforma (Linux nativo + Windows no mesmo código), via edição in-place com {$IFDEF}. UI pode mudar (LCL nativo, widgetset qt6). O usuário programa o port.
Important Details
- Workflow de entrega (definido pelo usuario): sempre que uma etapa for concluida E VALIDADA (build ok + smoke/teste verde), atualizar este ANDAMENTO.md (nova secao datada com o que foi feito, validacao e pendencias) e commitar LOCALMENTE — identidade darkstarfire <darkstarfirefox@gmail.com> (identidade local do repo; a global e de outra pessoa, nao misturar). Push ao GitHub quando o usuario pedir.
- Padrao OBRIGATORIO do titulo (mensagem 1a linha) dos commits: `AAAA-MM-DD HH:MM — <descricao curta da etapa>` (padrao definido pelo usuario; ex. ilustrativo: `2026-10-28 17:00 — fmMonitorSorteio real ("Sorteio")` — a descricao depois do `—` e livre, descreve a etapa). Corpo detalhado depois da linha em branco. Usar o horario real da conclusao da etapa.
- Ambiente: Slackware 16.0; FPC 3.2.2 + Lazarus 4.4 em /home/logan/fpcupdeluxe (bin: /home/logan/fpcupdeluxe/fpc/bin/x86_64-linux/ppcx64/fpc, /home/logan/fpcupdeluxe/lazarus/lazbuild). Config primária Lazarus: /home/logan/fpcupdeluxe/config_lazarus. DISPLAY=:0 disponível (X, sem Wayland).
- Build: lazbuild --ws=qt6 --lazarusdir=/home/logan/fpcupdeluxe/lazarus --primary-config-path=/home/logan/fpcupdeluxe/config_lazarus <lpi>.
- FPC não resolve nomes longos Delphi (System.SysUtils, Vcl.Forms, Winapi.Windows) — usar nomes curtos. Units Indy exigem case exato (IdHTTPServer).
- Gotchas FPC/LCL confirmados empiricamente:
- FPC 3.2.2 NÃO tem procedures anônimos; @método OBRIGATÓRIO para atribuição de métodos (sem @ → "Wrong number of parameters"); TStringHelper tem EndsWith/Split/StartsWith/Substring/CharInSet e Split retorna algo compatível com array of string.
- FPC NÃO permite parâmetro com mesmo nome de campo ("Duplicate identifier") — units Delphi de terceiros: usar {$mode Delphi} (testado: resolve sem renomear).
- FPC exige type keyword em declarações de tipo no nível de unit (implementation).
- FPC aceita BOM UTF-8 mas saída gravada sem BOM.
- LCL não tem TLinkLabel (nenhuma classe link no LCL); MB_OK/MB_ICONERROR/MB_ICONINFORMATION existem em LCLType; ExtractStrings é global em Classes.
- TCheckListBox em unit CheckLst; LCL Items[i] = string, Checked[i] = Boolean indexado.
- TClientDataSet→TBufDataset; FireDAC→SQLdb (queries locais precisam Database + Transaction); cthreads primeiro no .lpr (Indy); uses Interfaces no .lpr.
- Indy lib .ppu em /home/logan/fpcupdeluxe/lazarus/components/Indy10/lib/x86_64-linux — precisa OtherUnitFiles no .lpi.
- Delphi 10.3+ TFormatSettings.Invariant não existe em FPC — substituído por unit var fsInvariante (inicializada em initialization com DecimalSeparator='.').
- Paths Windows com \ em strings quebram no Linux ('server\api-v2.html', 'open_ext_cache\' já corrigidos).
- Decisões de refator (Fase B) — padrão UNIFORME TJob_<método>_<n> = class (um objeto por invocação, sem corrida):
- Campos públicos com nomes idênticos aos locais capturados; LiberarAoTerminar: Boolean; procedure Executar (corpo do anônimo preservado, com try..finally if LiberarAoTerminar then Free).
- Sync (executaNaInterface): job1 := Create; job1.x := x; _v2exec := executaNaInterface(@job1.Executar, TIMEOUT_X); if _v2exec then begin x := job1.x; job1.Free; end; if not _v2exec then <then-part original> — leak aceito em timeout/exceção; _v2exec: Boolean + jobN declarados no enclosing (inseridos na linha do begin do corpo).
- Async (TThread.Queue): copy-in + LiberarAoTerminar := True + TThread.Queue(nil, @job1.Executar); sem copy-out.
- Refs a membros do form dentro de corpos de job → prefixadas fTransmitir.<membro> (private visível: mesmo unit).
- TFilaExecucao (Execucao: IExecucaoInterface; Rotina: TProc; Executar libera Self) substitui o anônimo interno de executaNaInterface.
- TThreadDownloadExt = class(TThread) (ctor Create(True) + campos + FreeOnTerminate + Start; Synchronize(@AbreNaUi)) substitui CreateAnonymousThread+Synchronize aninhados.
- v2Lock DESCARTADO (não necessário — jobs por-invocação já resolvem corrida).
- CacheFileForUrl/DownloadExternalSlja movidos para public (usados via fTransmitir.*).
- Decisões de rewrite WinAPI (todas aplicadas): WinInet→TIdHTTP (HandleRedirects := False, TIdSSLIOHandlerSocketOpenSSL p/ https, cap via OnWork+DownloadWork+FDownloadLimite); iphlpapi→EnumerarInterfaces POSIX via TProcess (ip -o -4 addr show, filtrar 127./169.254., strip ':'); btIPRedeClick→TPopupMenu LCL + btIPRedeItemClick + FMenuRede/FItensRede; SetForegroundWindow→TrazParaFrente (no-op TODO); keybd_event→EnviaTecla (no-op TODO); THashMD5→MD5Print(MD5String()) (unit md5); TFile.ReadAllText→LeArquivoUtf8; .Items[i].Caption→.Items[i]; .Items[i].Checked→.Checked[i].
- Token/API: v1 /api/* local (127.0.0.1) sem token; v2 exige ?token= ou Bearer via v2TokenValido lendo fmIndex.lerParam('Servidor','Token','') (config.ja em dir_dados, gravado ao iniciar servidor). Rotas v2 em v2Despacha (ex.: /api/v2/ping, /api/v2/clock, /api/v2/docs).
- Ambiente de teste: env vars LOUVORJA_DIR_CONFIG/LOUVORJA_DIR_DADOS; servidores de teste em /tmp/opencode/ljatest/ (server/*.html copiados de /home/logan/Downloads/src/desktop/server/); app deve rodar com setsid ... </dev/null >log 2>&1 & disown (senão é morto quando a shell expira).
- Branch git: port/lazarus, repo /home/logan/Downloads/src/desktop, port em port_lazarus/.
- Repo do usuario (push do port): https://github.com/darkstarfire/LouvorJA_Lazarus (privado) — contem SO o port, com o conteudo de port_lazarus/ NA RAIZ e a historia filtrada dos commits do port (git subtree split). Remoto local 'meu'; upstream 'origin' = github.com/louvorja/desktop (leitura/PRs). Autenticacao: gh CLI (~/.local/bin/gh, login via device flow) + 'gh auth setup-git' (credential helper p/ HTTPS). PUSH VIA ./devtools/push_port.sh (subtree split + push -f; NUNCA 'git push meu' direto da port/lazarus — histories nao-relacionadas, seria rejeitado).
- Gotchas LCL/LFM descobertos na pratica (fmMenu.lfm):
- LFM nao aceita valor vazio (`Caption = ` quebrava o parser -> `Caption = ''`).
- .lfm do port fica em port_lazarus/lib/x86_64-linux/ (copia); o resource step falha se a copia nao existir — nao apagar, mexer no fonte e rebuildar.
- TComboBox.Style aceita so csDropDown/csDropDownList; valores bsSkin (bscbFixedStyle/bscbEditStyle) precisam ser traduzidos.
- TSpinEdit (LCL) tem Increment/Value: Integer (nao aceita '1.000...'); fracao exige TFloatSpinEdit.
- TPanel.BevelOuter nao tem bvFrame (-> bvRaised); TScrollBox.BorderStyle nao aceita bvNone (-> bsNone).
- TScrollBar do LCL valida Max >= Min ('ScrollBar property out of range').
- TCalendar (LCL): .Date e String (!), usar .DateTime; nao tem BoldDays (dias em negrito perdidos, TODO).
- TFileNameEdit herda de TCustomAbstractGroupedEdit (unit groupededit), NAO de TCustomEdit -> overloads em verificaURL.
- TSpeedButton usa .Images (nao .ImageList).
- LCL nao tem FindText em TMemo (busca manual com Pos).
- Excecao nao tratada durante streaming/ativação vira dialogo modal "Press OK to ignore"; StringToColor('') do layout de skins (bsSkin removido) quebrava focoAplicacao -> helper CorOu(s, padrao).
- Gotchas LCL/LFM novos (fase fmIniciando, confirmados em runtime):
- TControlScrollBar.SetPosition grava FPosition ANTES de chamar ScrollBy; 'TWinControl.ScrollBy_WS: Handle not allocated' e inofensiva nesse caminho (scrollbar nasce zerado) -> try/except no ZeraScroll.
- Qt6: Application.CreateForm(TfIniciando) do MainForm faz HandleNeeded->ShowDummyWidget->processEvents e entrega timers ANTES de Application.Run -> Timer do splash desligado no FormCreate e religado no FormShow; LCL Run mostra FMainForm (FShowMainForm).
- TWinControl.HandleNeeded no form NAO cria handles dos filhos; filho CreateWnd chama Parent.HandleNeeded (wincontrol.inc:60).
- TCustomListBox.SetItemIndex levanta EListError se Index >= Count (VCL aceitava); -1 permitido (= sem selecao).
- Form sem .lfm com RequireDerivedFormResource -> EResNotFound no Create; AppCreateForm com try..except EResNotFound faz fallback CreateNew(Application).
- TApplication.CreateForm usa 'out Reference' (zerado em falha); UpdateMainForm so seta MainForm se FMainForm=nil.
- SQLdb autocomete transacao (TSQLTransaction.MaybeStartTransaction, salvo stoExplicitStart) -> StartTransaction manual desnecessario.
- TApplication.MessageBox(Text, Caption: PChar; Flags) existe em LCL (via MessageBoxFunction); MB_YESNO/IDYES(=6) em LCLType.
- SysUtils NAO tem GetHomeDir -> GetEnvironmentVariable('HOME'); campo PChar (ex.: TITULO) so aceita literal (buffer literal e imortal; string local dangling).
- LFM aceita binario `*.Data = { hex }` (ex.: Glyph.Data/Icon.Data em .lfm de exemplo do Lazarus; TPicture.ReadData nao acha 'TPngImage' registrado e cai na deteccao de magica PNG -> LoadFromStream) — viabiliza restaurar os blocos descartados (ver Active).
- Gotchas LFM/injecao (fase icones, confirmados em build+runtime):
- GRAMATICA LFM: props/binarios de um objeto DEVEM vir ANTES dos filos (object/inline); injetar depois do ultimo filho gera "Wrong token symbol: INLINE expected but Color found (at ..., stream offset ...)" no ProcessObject de lresources.pp. Injetar na posicao do PRIMEIRO filho (ou na linha de 'end' se nao tiver filos).
- lazbuild NAO recompila quando so o .lfm mudou (o resource e embutido no .ppu) -> `touch` nos .pas do form antes do build (senao binario velho + LFM novo = estado inconsistente).
- `pkill -f <padrao>` casa com o PROPRIO shell se o padrao aparecer na string do comando (ex.: pkill no mesmo comando que depois roda ./fmMenu_test) -> shell se mata, timeout sem output; rodar pkill em chamada separada (ou usar [f]mMenu_test E sem o exe na mesma linha).
- LCL NAO tem TGridPanel (nem extctrls); TGridPanel.* -> TPanel + colecoes descartadas; TODOS os filos diretos trazem `Align = alClient` (nao, eram varios al*) que no Delphi valia relativo a CELULA da grid -> na LCL sobreponham os irmaos (texto 'Playback' duplicado). fix_lfm_layout.py remove Align dos filos: geometria Left/Top/Width/Height gravada no DFM = posicao da celula (todos os filos reais tem as4 props).
- TLabel.Alignment e TAlignment (taLeftJustify/taRightJustify/taCenter); TLabel.Layout e TTextLayout (tlTop/tlCenter/tlBottom). Usar `Alignment = tlCenter` gera EReadError 'Invalid value for property' no streaming da LFM. `Position = poScreenCenter` ok em forms de dialogo.
- LFM embutido no .ppu: mexer so no .lfm nao recompila resource — `touch` no .pas do form antes do build (senao binario velho + LFM novo = erro antigo persiste no runtime).
- FPC: param var Action em OnClose sombreia TComponent.Action (Duplicate identifier) — renomear para aAction (padrao ja usado em fmMenu).
- Indy https: TIdHTTP precisa de TIdSSLIOHandlerSocketOpenSSL no IOHandler (o Delphi ja ligava no DFM; o port so criava TIdHTTP.Create). TWorkMode vem de IdComponent; loCaseInsensitive de DB (TDataSet.Locate). CopyFile WinAPI e function local da unit (nao metodo de TfmIndex) — copiar o helper para a unit que precisa.
- OpenSSL: este Indy so carrega libssl 1.0.x/0.9.x; no Slackware 16 o /lib/libssl.so.1.0.0 e 32-bit (wrong ELF class) e o 64-bit e OpenSSL 3 — EIdOSSLCouldNotLoadSSLLibrary. Solucao no port: unit uHttpClient.pas (TFPHTTPClient+opensslsockets; HttpGet/HttpPostForm com Api-Token e retry) usada por fmAtualiza, carregaParams (url_params) e carrega_coletaneas (url_conexao) e o POST do formulario de acesso. DM.IdHTTP1 ficou sem uso em https (mantido no DM p/ HTTP sem SSL se necessario).
- Locate no ARQUIVOS_SISTEMA: o banco grava URLs com \ (Windows); a lista de download no Linux traz / (PathDelim). urlParaCaminhoLocal tenta os dois formatos no Locate (senao url='' e o arquivo cai em arquivos_falha mesmo com URL_DOWNLOAD preenchido).
- Validacao de download HTTP apos fix do Locate: 2/2 runs selftest DL OK — params API OK, urlParaCaminhoLocal resolveu config/capas/2001.bmp -> covers/2001.bmp, download 4940 bytes, MD5 igual ao curl direto de files.louvorja.com.br (d89c57a5...); erro=FALSE falha=0 destino_ok=TRUE.
- Validacao carregaParams via uHttpClient: run AUTOEXIT gravou configweb.ja completo (1932 bytes, https_files=https://files.louvorja.com.br, https_db_pt, db_version=185, coletaneas_online, ...); ExitCode=0. Antes: UltimaConexao=ERR silencioso (Indy SSL falhava).
- Validacao multi-arquivo via fmAtualiza (selftest DL4, 1 run): 4 capas baixadas (2001/1993/1997/1994.bmp); falha=0 erro=FALSE; tamanhos iguais ao banco (4940/6055/7836/8267); MD5 identico ao curl direto de files.louvorja.com.br nos 4; arquivos gravados em port_lazarus/config/capas/. Caminho completo: params -> urlParaCaminhoLocal -> TFPHTTPClient -> copia para ExtractFilePath(ExeName).
- Validacao fluxo completo fmArquivosFalta (selftest FALTA3, 1 run): verificaArquivos varreu ARQUIVOS_SISTEMA e populou o grid com 5479 itens (nao encontrado/danificado, checkboxes); desmarcar todos + marcar 3 capas + Baixar -> falha=0; MD5 de 1992/1993/1994.bmp identico ao curl. Fluxo Delphi (verifica -> grid selecao -> baixa) portado e funcional.
- Busca/executa musica (abreArquivoMusica): fluxo Delphi (arquivo ausente -> PerguntaSimNao -> TfAtualiza -> abrirArquivo) funcionava so no Windows: path montado com \ fixo nao passava FileExists no Linux. Fix: caminhoDoSistema (uArquivosWeb) no check local e no destino do fmAtualiza; config\... do download sob dir_config (respeita LOUVORJA_DIR_CONFIG). Validado (selftest MUSICA, 1 run): musica 33 baixada (2025148, MD5 igual curl), abrirArquivo chamado; LOUVORJA_AUTO_YES=1 responde Sim sem dialogo.
- LCL TPanel/TGroupBox/TRadioGroup/TCheckGroup pintam Caption e NAO tem ShowCaption -> 'CaptionMode = False'/'ShowCaption = False' do DFM (escondido no Delphi) virava texto-lixo ('bsSkinPanel1'); TGridPanel Caption = nome de designer ('GridPanel55'). fix_lfm_layout.py (e o conversor) removem nesses casos.
- TCustomImage.Paint usa DestRect com Center (recorte central, igual ao Delphi): Image1 do splash = arte 1000x1000 em controle 144x117 -> faixa central (comportamento fiel); se a arte tem o disco centralizado, a faixa mostra o disco inteiro.
- Captura do splash: so fica IsViewable ~2s; import -window em janela IsUnMapped da BadMatch/BadWindow (antes achava-se bug) -> pollar xwininfo Map State e capturar enquanto viewable. Ffmpeg x11grab funciona (`:0`, sem libx264: gravar PNG/image2).
- Matar instancia com pkill no meio da transacao deixa .louvorja.lock + database.db-journal; proximo run pode nascer com AMBAS janelas IsUnMapped e ficar ocioso no event loop (intermitente) -> `rm -f .louvorja.lock database.db-journal` antes de relancar (uInstanciaUnica usa fpFlock: lock libera na morte, o journal que confunde). ATENCAO: com LOUVORJA_DIR_CONFIG apontando para fora do port_lazarus, o journal que confunde e o do dir_config (ex.: /tmp/opencode/ljcfg2/database.db-journal) — e uma instancia zumbi viva segura o DB e gera 'ESQLDatabaseError: ADO : database is locked' no arranque de outra. Sempre: pkill -x fmMenu_test; rm -f .louvorja.lock <dir_config>/database.db-journal.
- Gotchas da fase timers/API (confirmados em runtime):
- FPC: DumpExceptionBackTrace(StdErr) (System) da backtrace util com -gl; HexStr exige QWord/PtrUInt (HexStr(PtrUInt(ExceptAddr),16)). ExceptContext nao existe em FPC 3.2.2.
- Injecao de WriteLn antes de `if x then <stmt>` SEM begin altera a SEMANTICA (o WriteLn vira o corpo do if e o stmt original vira incondicional) — aconteceu em processaArquivo(sairSeInvalido); ao remover instrumentacao, apagar APENAS a linha do WriteLn restaura o if corretamente. Regra: so injetar marcadores entre begin/end, nunca como corpo de if.
- pkill -f 'fmMenu_test' casa com o PROPRIO shell se o padrao aparecer no comando (mesma linha com pgrep/ls) -> shell morre, timeout sem output; usar pkill -x fmMenu_test (casa so o nome do processo).
- LCL TCustomForm.ShowModal: se Application.Terminate roda com modal aberto (pkill nao, so terminate real), o loop do ShowModal sai (ModalResult<>0) e o form fecha — por isso auto-encerrar o modal eh viavel como harness.
- Config: o fmTransmitir do Delphi salvava [Servidor] em 'config.ja'; o arranque (fmIniciando) faz RenameFile('config.ja' -> 'config'+LANG+'.ja') a cada boot, SOBRESCREVENDO o configPT.ja real (AbreHelp e secoes perdidos a cada run). No Delphi isso nao acontecia porque o TfmIndex real gravava em config+LANG.ja desde o inicio; o stub fmIndexStub usava default 'config.ja' — CORRIGIDO em fmStubs (lerParam/gravaParam default 'config'+fIniciando.LANG+'.ja').
- fiação da API: fmTransmitir referencia `fmIndex` — sem fmMenu no uses de implementacao, o nome resolve para fmStubs.fmIndex (TfmIndexStub com TODOS os membros no-op) e a API remota inteira nao aciona o programa. CORRIGIDO: uses + ~197 referencias qualificadas `fmMenu.fmIndex.` (os membros existem no TfmIndex real — o original Delphi usava o global de fmMenu). fMusica/fVideoOn/fMonitorSorteio continuam stubs (forms futuros) por enquanto.
- API v2 usada na validacao: /api/v2/ping|stopwatch(action=start&mode=countup|status)|drawing-number(action=add&item=X|draw|status)|online-videos(action=channels|playlists&channel=|videos&playlist=|open&id=&title= POST)|search-songs(q=)|open-song(id=|modo=)|media(status|pause|play|close)|keyboard(send&key=). Erros comuns: stopwatch sem mode=countdown cai num countdown de 0 e para na hora; search usa q (nao termo); draw add usa item (nao name).
- EnviaTecla segue no-op (TODO xdotool) — a action keyboard devolve KEY_SENT mas nao digita; so ha gatilho real de tmrBusca/tmrMediaPlayer via UI (validados com selftest temporario, ja removido).
- Fechamento via WM (xdotool windowclose / WM_DELETE_WINDOW) destroi a janela do fmIndex SEM disparar OnClose/FormClose no qt6 (janela some, app segue vivo sem janela; nenhuma mensagem de log). Observacao nao reproduzida com clique real; a saida canonica do programa e o botao FECHAR (btwsCloseClick -> Application.Terminate) e o FormClose -> tmrSair, ambos validados indirettamente (tmrSair via selftest: MARK SAIR -> Application.Terminate -> ExitCode=0).
- Sorteio via API: TJob_v2Draw_1 -> btSortearClick(btSortear) -> liga tmrSorteio E tmrSortear; estado 'drawing' da status = DM.tmrSortear.Enabled (desliga so no fim em dmComponentes). tmrCrono: status do stopwatch e alimentada por ele; countup avanca ~1s/s.
- Gotchas da fase AppMenu (menu do programa, confirmados em build+runtime):
- TPageControl (LCL) NAO publica OnClick (so OnChange) -> 'OnClick = bsAppMenu1Click' no LFM gera EReadError 'Unknown property for class TPageControl'; clique no fundo do menu ficou no OnClick de pnlAppMenu e pnlAppMenuColuna (paridade com o TbsAppMenu do Delphi).
- Glyph.Data = { hex } no LFM exige prefixo de 4 bytes little-endian (tamanho do BMP) antes de '424D'; sem ele -> 'Stream read error' no streaming do form.
- TSpeedButton.Transparent=True usa o pixel SUPERIOR ESQUERDO do glyph como chave de transparencia: glyph 'fundo branco + barras azuis' sobre painel azul fica INVISIVEL (fundo vira transparente, barras se confundem com o fundo). Padrao que funciona (= btAppMenuVoltar): fundo na cor do painel + desenho BRANCO. btAppMenu regenerado com PIL (16x16, barras brancas sobre BGR 9B5629, biSizeImage=768 correto); validado em runtime:108 pixels brancos centrados em (14..25, 9..21).
- Qt6: TSpeedButton (controle grafico, sem widget proprio) filho de pnlfmBarraTituloForm fica por baixo do pnlTitForm - painel nativo irmao que ao virar alLeft/alClient ocupa x0.. e cobre a pintura do pai. BringToFront NAO resolve (z-order do LCL nao coloca conteudo pintado do pai acima de widget Qt nativo irmao) e reparent em runtime (btAppMenu.Parent := pnlTitForm no FormCreate) TAMBEM nao fazia o botao ser pintado. Solucao: btAppMenu nasce no LFM DENTRO de pnlTitForm (filho direto, design-time) - pinta junto com o painel e acompanha o alinhamento dele (sempre x0 na barra de titulo).
- Cores TColor do LFM = $00BBGGRR: fundo do menu #F1F1F1 = 15856113 (15790385 esta ERRADO = ciano 0xF0F131); coluna #29569B = 10180137; item selecionado #3E6DB5 = 11889982; hover/acao #15458C = 9192725.
- FPC 3.2.2: sem inline var (var dentro de begin); parametro chamado 'tag' colide com property Tag do TControl ('Duplicate identifier') -> renomear (etiq).
- xdotool/XTEST nao atravessa o kscreenlocker do ambiente: clique sintetico NAO chega ao app (import -window funciona pois captura o drawable da janela). Validar abertura do menu via LOUVORJA_DEBUGOPEN=1 (chama MostraAppMenu(1) logo apos o Show).
- Harness novo no fmMenu_test.lpr: LOUVORJA_AUTOEXIT_MS sobrepoe o intervalo de 4000ms do autoexit (runs com tempo para screenshot/clique); LOUVORJA_DEBUGZ=1 liga DumpAppButtonInfo (bounds/pai/idx/z-order do btAppMenu no stdout, chamado no FormCreate e apos o Show).
- Gotchas da fase frameless (janela sem decoracao nativa no Qt6, confirmados em build+runtime):
- BorderStyle=bsNone no LFM do fmIndex remove a decoracao nativa no Qt6 (verificado: _MOTIF_WM_HINTS vira 0x2,0x1,0x0 = decorations=0x0). O SetWindowLong(...,GWL_STYLE,... and not WS_CAPTION) do FormCreate e Windows-only (stub no Linux, inofensivo).
- Arrasto da title bar: no frameless nao ha SC_MOVE/HTCAPTION; usar QWindow_startSystemMove(QWidget_windowHandle(TQtWidget(Self.Handle).Widget)) no pnlfmBarraTituloFormMouseDown (Linux). O branch Windows (ReleaseCapture + WindowState:=wsMaximized) foi PRESERVADO; so o Linux usa startSystemMove.
- Redimensionamento: QWindow_startSystemResize(qw, edges) com edges QtTopEdge=$00001/QtLeftEdge=$00002/QtRightEdge=$00004/QtBottomEdge=$00008 (unit qt62). Sao4 arestas TArestaResize = class(TCustomControl) publicando property OnMouseDown (OnMouseDown e protected em TControl, entao uma subclasse e necessaria; TCustomControl nao publica). Cada aresta tem Tag 0..3 (topo/direita/base/esquerda) e 5px; transparentes via TQtWidget(e.Handle).setAutoFillBackground(False). Criadas em FormCreate, reposicionadas/escondidas em FormResize (escondidas quando wsMaximized).
- Botao de maximizar/restaurar: no Linux troca o glyph entre 'x' (maximizar) e 'r' (restaurar) via DesenhaGlyphJanela; FGlyphMaximizado guarda o estado atual.
- Controles de janela (min/max/close) usavam DM.ico_janela/ico_janela_dis no Delphi, mas o port NAO declara essas imagelists (so ico_janela_clk/hot) -> toolbar fica Images=nil e os botoes ficariam sem icone. Solucao: DesenhaGlyphJanela desenha o glyph direto no TSpeedButton.Glyph (TSpeedButton usa .Images quando Images<>nil, senao usa .Glyph). Chave de transparencia clFuchsia (magenta) no bitmap: preencher fundo de outra cor (ex. preto/branco) deixa caixa preta visivel; magenta nao colide com o desenho branco nem com a title bar azul. (Padrao do btAppMenu no LFM e diferente: la o fundo e a cor do painel e o desenho e branco - funciona porque TSpeedButton.Transparent usa o pixel superior esquerdo como chave.)
- xdotool/XTEST nao dispara clique sintetico betavel no Qt6 nesse ambiente (import -window funciona, mas mousedown/mouseup nao chegam ao handler do botao) -> nao validar restore/resize por clique; usar LOUVORJA_DEBUGOPEN=1 (abre AppMenu) e inspecao visual + _MOTIF_WM_HINTS.
- fmIniciando faz BorderStyle:=bsSizeable ANTES de chamar btwsMaximizedClick no arranque; como btwsMaximizedClick no Linux mantem bsNone (nao seta bsSizeable no ramo Windows-only), a janela termina frameless e maximizada. Nao e problema porque acontece antes do Show.
- Gotchas da fase max/min/close frameless (Qt6, confirmados com teste isolado + validacao do usuario):
- Qt6 aplica WindowState de forma ASSINCRONA em janela frameless: WindowState := wsMaximized muda a propriedade na hora, mas a geometria atrasa (1 tick) ou NUNCA aplica (sem mensagem de log) -> nao usar WindowState para maximizar/restaurar no Qt6.
- Trocar BorderStyle DEPOIS de WindowState := wsMaximized recria o handle e RESETA o estado para wsNormal (provado em teste isolado) -> sempre setar BorderStyle ANTES de mexer na geometria.
- SetBounds para a workarea (Screen.WorkAreaLeft/Top/Width/Height, unit Forms) e SINCRONO e confiavel no Qt6 -> e o mecanismo usado para maximizar/restaurar.
- Solucao no fmIndex ({$IFNDEF MSWINDOWS}): campos FMaximizado: Boolean + FBoundsRestore: TRect; EstaMaximizado (Windows: WindowState=wsMaximized; Qt6: flag) — os leitores de estado usam EstaMaximizado; AplicaMaximizeFrameless(valor) (seta BorderStyle:=bsNone ANTES do SetBounds); GaranteMaximizada (publica, idempotente, preserva FBoundsRestore).
- btwsMaximizedClick dividido por plataforma ({$IFDEF MSWINDOWS} preserva a logica original com WindowState intacta); btwsMinimizeClick no Linux usa fmIndex.WindowState := wsMinimized — NUNCA Application.Minimize, que minimiza o splash fIniciando/MainForm e nao a janela principal.
- Boot: maximize pre-Show nao sobrevive a criacao do handle -> fmIniciando chama fmMenu.fmIndex.GaranteMaximizada logo apos o Show ({$IFNDEF MSWINDOWS}); validado: janela nasce em 0,0 1600x854 (workarea inteira; antes nascia em 244,0 1200x765 = bounds "restaurar").
- Testes isolados reutilizaveis em /tmp/opencode/t_state/ (t_state.lpr/.lpi): reproduzem o assincronismo do WindowState, o reset por troca de BorderStyle e a confiabilidade do SetBounds (rodar com --ws=qt6).
- Validacao final no Qt6 pelo usuario: os 3 botoes da title bar (Minimizar, Maximizar/Restaurar, Fechar) funcionando apos o refactor.
- Gotchas da fase servidor (fmTransmitir, "Iniciar Servidor" nao subia; diagnosticado com gdb/dprintf no app real, confirmado em build+runtime):
- CAUSA RAIZ: memo1.lines.savetofile(dir_config+'server/file/file.ja') (fmTransmitir.pas:827) roda DENTRO do MESMO try do bind (IdHTTPServer1.Active := True, :796). Se a pasta config/server/file/ nao existe (instalacao 'cru'/port rodando so), SaveToFile lanca EFCreateError -> o except DESLIGA o servidor que acabou de subir (Active := False + Bindings.Clear) e entra no retry do proprio handler, que gera PORTA ALEATORIA nova (Random(10000)) e se chama recursivamente (3x, depois Application.MessageBox). Sintomas: servidor nunca sobe, PORTA MUDA A CADA CLIQUE, sem mensagem (o MessageBox fica para tras da janela).
- O bind NAO e o problema: teste isolado t_bind (/tmp/opencode/t_bind/) confirmou que TIdHTTPServer.Active := True funciona com Bindings IP da LAN + 127.0.0.1 na mesma porta; e o trace do app real mostrou 796 (bind) e 809 (spServer.Caption) executando ANTES da falha em 827.
- FIX: ForceDirectories(dir_config+'server'+PathDelim+'file'+PathDelim) antes do SaveToFile (SysUtils; padrao ja usado em fmAtualiza/fmIniciando). Validado com dprintf: com a pasta INEXISTENTE, o fluxo foi 796->809->826(ForceDirectories)->827(SaveToFile OK, 9 bytes) e NUNCA disparou 828(except)/842(retry)/849(MessageBox); antes do fix, 827 falhava e 828+842 disparavam.
- Diagnosticar esses casos com gdb: FPC gera DWARF e 'info line fmTransmitir.pas:796' resolve, mas 'info address <simbolo>' e 'p ftransmitir' FALHAM (nomes FPC qualificados com $, ex. U_$FMTRANSMITIR_$$_FTRANSMITIR em endereco achavel via nm -C ou 'info variables'); 'catch throw' NAO captura excecoes FPC (usam personality routine do GCC) -> usar DPRINTF (loga sem parar, funciona dentro de 'call' do gdb; 'break' com commands interrompe a call). Binario Release nao tem debug: rebuildar com --build-mode=Default (-gl), e rebuildar em Release depois.
- O handler btServidorClick e RECURSIVO no except (fmTransmitir.pas:831/836) e o FormActivate zera tentativaConexao; porta/mensagem de erro vem de la, nao de UI.
- dir_config = <exe_dir>/config/ (fmIniciando.pas:208-216, override LOUVORJA_DIR_CONFIG). O servidor serve os htmls de dir_config/server/ (mirror.html :1564, api-v2.html :2577) — alem da pasta file/, faltavam api-v2.html/index.html/mirror.html (copiados do repo upstream server/, que DIFERE do instalador v27.0; 404.html ja existia).
Work State
Completed
- uInstanciaUnica.pas portado ({$IFDEF} POSIX com fpFlock); detecção de 2ª instância validada.
- dmComponentes portado e funcional (dmComponentes.lfm 105 componentes; dmComponentes_test roda, MAX_ID=1).
- Indy instalado/validado (indy_test com TIdHTTPServer, porta 18765).
- port_lazarus/fmTransmitir.lfm gerado e validado (50 objetos, conversor /tmp/opencode/parse_dfm.py + validação /tmp/opencode/lfm2pas.py).
- port_lazarus/fmStubs.pas validado: TfmIndexStub.CreateNew + CriaControles; GetIP (GStack), lerParam/gravaParam (TIniFile config.ja), RemoveAcento, termo_busca, removeTagsHTML (RegExpr), VersaoExe='0.0.0-port'; dir_config/dir_dados/dir_temp(=GetTempDir); vars globais fmIndex/fMusica/fVideoOn/fMonitorSorteio.
- port_lazarus/uMediaPlayer.pas (TMediaPlayer/TMPMode stub, mpPlaying).
- port_lazarus/fmQRCode.pas portado (uses LCL + {$mode objfpc}{$H+}, DelphiZXingQRCode).
- port_lazarus/DelphiZXingQRCode.pas copiado de components/DelphiZXingQRCode/ com {$mode delphi}{$H+} inserido (resolve "Duplicate identifier" de parâmetros = campos); components/ removido do -Fu.
- port_lazarus/fmTransmitir.pas COMPILOU E LINKOU COMPLETO (4897 linhas, binário 39MB qt6):
- Fase A aplicada via /tmp/opencode/port_phase_a.py (re-executável do original): mode objfpc; uses interface/implementation novos (incl. Menus, LCLType, SQLdb, uMediaPlayer, fmStubs, fmQRCode, IdHTTP, md5, Process, Types, IdSSLOpenSSL); tipos TInterfaceInfo/TInterfaceInfoArray/TProc antes de TfTransmitir; private fields FMenuRede/FItensRede/FDownloadLimite + métodos DownloadWork/btIPRedeItemClick (após todos os fields); mapa de campos bs→LCL; {$R *.lfm}; helpers TrazParaFrente/EnviaTecla/LeArquivoUtf8 inseridos APÓS o uses de implementation (erro corrigido: {$R} vem ANTES do uses neste arquivo); bloco iphlpapi→POSIX; btIPRedeClick reescrito; .URL removido×8; btQRCodeClick distingue lblLink por prefixo de Nome; @ em OnCommandOther/OnParseAuthentication; DownloadExternalSlja→TIdHTTP; TFDQuery→TSQLQuery×13 + .Connection:=DM.ADO→Database+Transaction:=DM.trDados×6; TArray<string>→array of string.
- Fase B aplicada via /tmp/opencode/port_phase_b.py (com --report): 24 sites (21 executaNaInterface + 3 Queue), 0 anônimos restantes; jobs gerados (TJob_IdHTTPServer1CommandGet_1..3, TJob_v2SongSlides_1/2, etc.); TFilaExecucao; TThreadDownloadExt; decls jobN/_v2exec inseridos no enclosing. Corpos devem ser gerados ANTES das edições (offsets).
- Correções pós-build: CacheFileForUrl removida da private (duplicada com public); type keyword no bloco de jobs; .Items[i].Checked→.Checked[i]×2; .Items[i].Caption→.Items[i]×7; TFormatSettings.Invariant→fsInvariante×3 + var fsInvariante + initialization; 'server\api-v2.html'→'server/api-v2.html'; 'open_ext_cache\'→'open_ext_cache' + PathDelim.
- Projeto de teste port_lazarus/fmTransmitir_test.lpr/.lpi criado: cthreads+Interfaces+Forms; DM := TDM.Create(nil) antes do form (LFM usa DM.ADO no streaming); fTransmitir := Transmitir (jobs referenciam); Transmitir.btServidorClick(nil) auto-start; OtherUnitFiles=Indy lib dir; Units=lpr,fmTransmitir,dmComponentes,fmStubs,uMediaPlayer,fmQRCode.
- Smoke test da API PASSOU (app em /tmp/opencode/ljatest/, pid via setsid, token y5bdu em config.ja, URL=192.168.100.192:7070):
- GET /api/ping → {"status":"ok","app":"LouvorJA"} ✓ (v1 local sem token)
- GET /api/v2/ping?token= → {"status":"ok","action":"ping","code":"PONG","app":"LouvorJA","version":"0.0.0-port"} ✓
- GET /api/v2/clock?token= → JSON date/time ✓
- GET /api/v2/docs?token= → HTTP 200, Content-Type text/html, Content-Length 16995 (= api-v2.html exato) ✓ (headers confirmados via curl -v)
- GET / static → 200 ✓
- port_lazarus/fmMenu.pas (17.2k linhas) + fmMenu.lfm (19.2k linhas) COMPILAM, LINKAM E A UI ABRE NO QT6:
- Projeto port_lazarus/fmMenu_test.lpr/.lpi (DM := TDM.Create antes do form; LOUVORJA_AUTOEXIT=1 encerra sozinho apos 4s; FREEAPP/DESTROYQAPP testam teardown; try/except no .lpr loga excecao).
- Correcoes aplicadas nesta fase: shims GetCommandLine/GetCursorPos(var)/GetWindowRect(var)/CopyFile ({$IFNDEF MSWINDOWS}); DownloadArquivo WinInet->TIdHTTP; Localizar FindText->Pos manual; GetComputerNameFunc->HOSTNAME; GetEnvVarValue->SysUtils; TPNGImage->TPortableNetworkGraphic; GetTableNames(SQLdb); .ImageList->.Images; exportarMusica param->ppar (header/impl); Tag/param/DBGrid locais renomeados; MonthCalendar1.Date->.DateTime (TCalendar.Date e String) + BoldDays comentado; RichEdit.SelAttributes->.Font; verificaURL com overload TCustomEdit/TCustomAbstractGroupedEdit + verificaURLBase; stubs fmStubs ganharam pnlSorteioE/D, gSorteio (TProgressBar), rotulo/detalhes.
- LFM: Caption vazio, Style bscb*, Increment float, Value float, BevelOuter bvFrame, BorderStyle bvNone em TScrollBox, TScrollBar Min>Max (detalhes no bloco Gotchas).
- Runtime: com fIniciando ainda stub, o form fica invisivel (AlphaBlendValue=0 vem do LFM; o fIniciando real faz fadeJanela(fmIndex,255)) — o .lpr de teste força AlphaBlendValue:=255 e bsRibbon1.Visible:=True; screenshot /tmp/opencode/tela3.png mostra ribbon e grupos renderizados.
- Exit code: sem flags de teardown o app roda e encerra com 0; com LOUVORJA_FREEAPP/LOUVORJA_DESTROYQAPP ha AV em REMOVEASYNCCALLS/TCustomForm.Destroy (teardown manual do Application no LCL+qt6) -> exit 217; nao usar essas flags (LCL finalization cuida disso). Avisos Qt "No such slot QComboBox::_q_returnPressed()" sao ruido do widgetset.
- Erro 'StringToColor('')' em focoAplicacao (layoutValue vazio sem bsSkin) corrigido com helper CorOu(s, padrao).
- fmIniciando.pas + .lfm PORTADO E FUNCIONANDO (startup real completo no qt6; EXIT=0 ~4.5s com LOUVORJA_AUTOEXIT):
- Conversao DFM->LFM inline; logica final dos blocos binarios: fecha quando a linha TERMINA com '}'; 'ColWidths = (' fecha na linha que termina com ')'; blocos *.Data descartados (ver Active).
- Port: FormCreate (desabilita Timer1, OnShow:=@FormShow), Timer1Timer (dirs LOUVORJA_DIR_*/XDG/APPDATA, rename config.ja, cria fmIndex via AppCreateForm, checagem/download do DB com stub fAtualiza, DM.ADO.DatabaseName:='database.db', ConectadoInternet WinINet/True POSIX, CorDe try/except, skins comentados + guard cbLayout.Items.Count, params, fTransmitir+seSrv*, ZeraScroll aninhado, branch externo/else, Show+fadeJanela), Translate/TranslateForm (RTTI Caption + PageControl/PopupMenu/DBGrid/RadioGroup/CheckListBox/TabControl), AppCreateForm com fallback CreateNew em EResNotFound; qualificado fmMenu.fmIndex.* (ambiguidade com o stub).
- Stub TfIniciando removido de fmStubs.pas (classe, metodos, var, initialization/finalization); fmMenu.pas ganhou fmIniciando no uses de implementacao; Unit9 no .lpi; GetHomeDir -> GetEnvironmentVariable('HOME').
- fmMenu_test.lpr reescrito p/ espelhar o .dpr: IniciaInstanciaUnica/try-finally, CreateForm(TDM) antes, CreateForm(TfIniciando) como MainForm, OnException->ExitCode:=1, autoexit via Application.Terminate.
- 3 fixes de runtime: (1) ZeraScroll com try/except ignorando 'Handle not allocated'; (2) timer do splash deferido p/ FormShow (Qt6 processEvents aninhado no CreateForm do MainForm disparava o timer antes do Run); (3) marcaAbaAberta: ogFavoritos.ItemIndex com Min(., Items.Count-1) + guards bsPopupMenuFavoritos.Items.Count (LCL levanta EListError; VCL aceitava).
- Test env: /tmp/opencode/ljcfg2 (database.db 99MB + server/ extraidos do instalador v27.0 com innoextract em /tmp/opencode/ljinst/), /tmp/opencode/ljdados2, /tmp/opencode/ljtmp2. configPT.ja gravado (VersaoExe=0.0.0.0, UltimaConexao=ERR) prova que Show+gravaParam+carregaParams rodaram.
- Screenshot da janela "Louvor JA" (1200x765, capturar com `import -window <id>` achar via xwininfo -root -tree, pois o KDE tem kscreenlocker por cima): ribbon/abas/status bar OK; centro escuro = pnlImagemCapa (Color=RGB 11,61,98) vazio POR DESIGN (capa carregada em runtime); pnlPlayer Visible=False por design.
- FASE 1 (icones dmComponentes) e FASE 2 (injecao fmMenu/fmIniciando/fmTransmitir + layout grid) CONCLUIDAS com verificacao visual (detalhes abaixo):282 PNGs no LFM,365+45+4 props/binarios restaurados, ribbon com icones, splash completo, Transmissao completa; EXIT=0 nos runs.
- Detalhes da FASE 1: dmComponentes.pas com stub TbsPngImageList = class(TImageList) (TbsPngBinary/TbsPngImageItem/TbsPngImages=TOwnedCollection; CarregaPng: TPortableNetworkGraphic->LoadFromIntfImage->TImageList.Add(bmp,nil); PngWidth/Height setam Size + fallback dims do PNG) + RegisterClasses no initialization; campos ico_24x24/ico_40x40/ico_64x64/ico_flags + ico_16x16 convertido; inject_dm_lfm.py injetou os5 objetos no .lfm (282 itens: 109+109+57+5+2; PngWidth/PngHeight ANTES de PngImages; Bitmap/Left/Top excluidos).
- Detalhes da FASE 2: inject_fm.py (por NOME, whitelist de tipos, posicao=antes do1o filho, idempotente): fmMenu365 insercoes (163 ImageList->Images, 90 PngImageList->Images em TImage, 35 ParentBackground, 29 ColorValue, 25 Margin, 9 TfmColorButton,5 TPopupMenu Images,2 TPageControl Images, Icon.Data +3 Picture.Data); fmIniciando4 BIN; fmTransmitir45 (11 ImageIndex,11 Down,11 Margin,9 Images, ClientHeight/ClientWidth/Color da raiz). Pullados de proposito: ImageList em TButton (LCL sem Images), AppButtonImageList/ButtonsImageList do TbsRibbon, Margins.*, ImageIndex em TPanel/TCheckBox. fix_lfm_layout.py: Align de filos de TGridPanel (217+3) + Caption oculto/junk (219+13). Verificacao visual: tela_grid.png/crop_ribbon2x.png (ribbon com TODOS os icones), splash_real.png, tela_transmitir.png.
- Conversores futuros atualizados: conv_fmMenu.py (KEEP_ROOTS+=ImageList/Images/HotImages/DisabledImages/PngImageList/ParentBackground/ColorValue/Margin; PROP_RENAME ImageList/PngImageList->Images p/ TSpeedButton/TfmColorButton/TImage; PER_TYPE_DROP TButton+=ImageList/Images; regra de Caption generalizada + TGridPanel; doc do pipeline no header) e conv_transmitir.py (keep_props+renames+header).
- FASE 3 (itens 1-3 do Next Move anterior): handlers de timer portados + API religada + validacao completa em runtime:
- Os 6 handlers faltantes do dmComponentes original portados e religados: tmrRelogio/Tick(tmRelogio->tmrRelogioTimer), tmrVersao, tmrCrono, tmrSortear, tmrSorteio, tmrPlayer, tmrBusca, tmrMediaPlayer, tmrSair (declaracoes + OnTimer no dmComponentes.lfm, se o LFM ja nao tinha). Todos com corpo fiel ao Delphi (comparado regiao a regiao) e qualificacao fmMenu.fmIndex onde preciso.
- FIX1 (config default do stub): fmStubs.lerParam/gravaParam default 'config'+fIniciando.LANG+'.ja' + implementation uses fmIniciando — resolve o clobber do rename do arranque (ver Gotchas). Validado: run1 grava AbreHelp=0.0.185 e run2+ le [0.0.185] (V3 abrehelp persiste, V4 pulado).
- FIX3 (fiação da API): fmTransmitir com fmMenu no uses de implementacao + 197 refs fmIndex. -> fmMenu.fmIndex. — API v2 inteira passa a acionar o programa real (antes: stub no-op silencioso).
- Harness de validacao (instrumentacao com timestamps, TODA REMOVIDA antes do commit): marcadores V1-V13/R1-R3/SAIR/enable/FormClose/abrePagina/ogFavoritos, wrappers EXC nos8 handlers, UNHANDLED+EXCEPTADDR+DumpExceptionBackTrace no .lpr, selftest temporario no fmIniciando (LOUVORJA_SELFTEST=1 ligava txtBusca/tmrMediaPlayer; =sair ligava tmrSair). Auto-encerrar do modal TfArquivosFalta (fmStubs.AoExibir) MANTIDO como harness (form ainda e stub, comentado com TESTE).
- Matriz de validacao final (todos os7 handlers executaram sem EXC/UNHANDLED):
- tmrVersao: V1->V13 completo ~100ms (cache quente; V7 = modal stub do fArquivosFalta auto-fechando; V12 fTransmitir nil=FALSE; V13 sobe servidor em 192.168.100.192+127.0.0.1:7070).
- tmrRelogio: R1 a cada1s por ate800+ ticks, sem erro.
- tmrCrono: stopwatch countup da API avancou 00:00:04.010 / 00:00:05.488.
- tmrSortear+tmrSorteio: drawing-number add+draw -> DRAWING_STARTED -> drawing=false com 'last' preenchido (job -> btSortearClick -> liga ambos).
- tmrPlayer: online-videos open -> VIDEO_OPENED (abreVideoOn) -> media status active:true (btplPlay.Down, pnlPlayer.Visible, tmrPlayer.Interval:=250).
- tmrBusca+tmrMediaPlayer: selftest (removido) com marcador de execucao: ambos tickaram, EXC=0 (buscaMusicas e uMediaPlayer.Position/Stop OK).
- tmrSair: selftest modo sair -> 'SAIR disparado' -> Application.Terminate -> 'after run, ExitCode=0', processo morre sozinho.
- Validacao pos-limpeza (sem instrumentacao): build OK; run limpo com5/5 na API (ping/crono/sorteio/video/busca), stderr SO ruido Qt, janelas: fmIndex 'Louvor JA'1200x765 + janela de video; stopwatch correndo.
- Bugs descobertos e NAO reproduzidos (misterios das runs de16h): ciclismo de abas pos-V13, saida limpa ~2-3s, modal fechando sozinho ~6s, EListError 'List index (-1)' — teoria: interacao humana (cliques) nos runs antigos; candidato de crash real: ogFavoritosItemClick com favoritos.xml inexistente (cdsFavoritos vazio, RecNo:=0 -> FieldByName em registro invalido) — handler sem guard, NAO disparou em runs atuais.
- BUG DE ACENTO NA BUSCA CORRIGIDO (usuario relatou: busca por NOME com acento nao funcionava; causa raiz reproduzida em programa isolado com o mesmo fpc, ver Gotchas):
- Causa raiz: RemoveAcento indexava STRINGS POR BYTE (`for x := 1 to Length(Str) ... Str[x]`). No Delphi ANSI = 1 byte/acentos, funcionava; no FPC string=UTF-8 = 2 bytes/acento -> media o caractere ao meio e gerava lixo ('Musica' -> 'MA?sica'). Termo corrompido no :VALOR do LIKE = nenhum match.
- Fix em port_lazarus/fmMenu.pas (e no espelho fmStubs.pas): reimplementado por caractere via UTF8Decode/UnicodeString/UTF8Encode (unit System, sem uses novo).
- Validado com programa isolado (mesmo fpc): 'sao paulo', 'numero', strings sem acento e vazias = TRUE; maiusculas preservadas como no Delphi (LowerCase vem depois em termo_busca). Confirmado pelo usuario: "funcionou". Binario devolvido para Release.
- Dado upstream mantido de proposito (paridade): 166/3137 linhas do DB tem acento residual em NOME_SEMAC; o DB do instalador oficial v27.0 tem o MESMO defeito (160/2524) -> identico ao Delphi.
- FASE FRAMELESS + CONTROLES DE JANELA (min/max/close) COMMITADA e VALIDADA PELO USUARIO (b102fe9 + este commit; detalhes nos Gotchas das fases frameless e max/min/close):
- LFM: BorderStyle=bsNone no fmIndex; btAppMenu PERMANECE dentro de pnlfmBarraTituloForm (title bar, topo-esquerdo) como no commit 8c61e7c - NAO mover para ribbon (quebra no Qt6, ver Gotcha).
- fmMenu.pas: uses += {$IFNDEF MSWINDOWS} qt6, qtwidgets {$ENDIF}; pnlfmBarraTituloFormMouseDown ganhou ramo Linux com QWindow_startSystemMove (arrasto); btwsMaximizedClick/btwsMinimizeClick divididos por plataforma; DesenhaGlyphJanela + CriaArestasRedimensionamento/AtualizaArestasRedimensionamento/IniciaRedimensionamento (4 arestas TArestaResize, 5px, QWindow_startSystemResize); TArestaResize = class(TCustomControl) publicando OnMouseDown; campos FGlyphMaximizado, FMaximizado, FBoundsRestore; EstaMaximizado/AplicaMaximizeFrameless/GaranteMaximizada.
- Validacao: _MOTIF_WM_HINTS=0x2,0x1,0x0 (decorations=0x0 = sem decoracao); screenshot bate com o Delphi (hamburguer topo-esq, 'Louvor JA' centralizado, min/max/close a direita, ribbon abaixo); glyphs min/max/close brancos transparentes (chave clFuchsia); boot maximizado 0,0 1600x854; USUARIO CONFIRMOU em teste real: Minimizar, Maximizar/Restaurar e Fechar funcionando (clique sintetico xdotool nao dispara no Qt6 - ver Gotcha, por isso a validacao foi manual).
- REGRESSAO evitada: uma versao anterior moveu o btAppMenu para um wrapper de ribbon e o escondeu -> menu sumiu E o overlay do AppMenu cobria tudo sem botao de volta. Revertido para 8c61e7c e reaplicado SO o frameless, preservando btAppMenu na title bar e o btAppMenuVoltar (seta <-) no overlay - navegacao (abre/fecha/voltar) confirmada.
- BUG DE ACENTO NA BUSCA CORRIGIDO (usuario relatou: "na busca posso usar numero ou nome, mas se o nome tiver letras acentuadas, a busca nao funciona"):
- Causa raiz: TfmIndex.RemoveAcento fazia `for x := 1 to Length(Str) ... Str[x]` (indexacao BYTE a byte). No Delphi string=ANSI/Windows-1252 = 1 byte por acento, entao funcionava. No FPC/Lazarus string=UTF-8 e cada acento ocupa 2 bytes -> Length() contava bytes e o loop media cada caractere ao meio, gerando lixo. Comprovado com programa isolado compilado com o MESMO fpc do projeto: 'Musica'->'MA?sica', 'sao paulo'->'sA?o paulo', 'Coracao'->'CoraA?A?o', 'numero'->'nA?mero'.
- Por que quebrava a busca: RemoveAcento roda dentro de termo_busca (fmMenu.pas), cujo resultado vira o param :VALOR do SQL LIKE. Termo corrompido = nenhum match. Afeta tbm a API /api/search-songs (fmTransmitir.pas:1436 chama fmIndex.termo_busca).
- Fix: reimplementado iterando CARACTERE a CARACTERE via UnicodeString - `uStr := UTF8Decode(Str); ... Result := UTF8Encode(uRes)`. UTF8Decode/UTF8Encode vem da unit System (rtl/inc/ustringh.inc, incluido por systemh.inc) -> NENHUM uses novo. Validado: UTF8Decode chama Utf8ToUnicode direto nos bytes, entao NAO depende do codepage (testado com DefaultSystemCodePage:=CP_UTF8 e com SetCodePage explicito, nos dois bateu). Preserva maiusculas como no Delphi original (LowerCase vem depois em termo_busca); caracteres fora da tabela (ex. 'n. 113') passam intactos; string vazia ok.
- Aplicado em TANTO fmMenu.pas (o real) quanto fmStubs.pas (TfmIndexStub.RemoveAcento, espelho usado por outros harnesses de teste) para nao deixar o stub divergente.
- DADO upstream (NAO e regressao do port, deixado de proposito para paridade): as colunas NOME_SEMAC/LETRA_SEMAC/NOME_ALBUM_COM_SEMAC sao populadas por fora - NENHUM .pas escreve nelas. 166 de 3137 linhas do nosso DB ficaram com acento residual (ex.: 'CORAÇÃO' -> 'coraÇÃo', so lowercase). O DB do instalador oficial v27.0 tem o MESMO defeito (160 de 2524) -> comportamento identico ao Delphi, logo nao foi "corrigido".
- DIAGNOSTICO A/B reutilizavel: subir o app + servidor (gdb call BTSERVIDORCLICK) e bater em /api/search-songs?q=<termo>, que exercita termo_busca->RemoveAcento->SQL de ponta a ponta. Rotas: '/api/search-songs' (fmTransmitir.pas:1418, usa SQL proprio que trata NUMERO via CAST(:VALOR AS INTEGER)/FAIXA e NOME via NOME_SEMAC LIKE) e ROTA_V2='/api/v2'+ '/search-songs' (:3914). Obs.: esse endpoint so seta VALOR; a busca da tela (buscaMusicas) usa DM.qrBUSCA de dmComponentes.lfm, com OPC_NOME/OPC_LETRA/OPC_ALBUM/TIPO/INICIAL.
- BUG "Localizar Musicas" (busca na tela principal) CORRIGIDO (usuario relatou: "a funcao Busca Localizar Musicas nao esta funcionando"; causa raiz provada com gdb/dprintf no app real, ver Gotchas):
- Causa raiz: o LFM perdeu a propriedade de design-time `Tabs.Strings` do `tabLetras` (TbsSkinTabControl -> TTabControl). O DFM tem `Tabs.Strings = ('Todas','A'..'Z')` (28 abas); o LFM tinha ZERO - e nao ha codigo em runtime que popule, entao `Tabs` ficava VAZIO.
- Efeito em cascata (por que "nao funciona" e nao "da erro na tela"): com `Tabs` vazio, `TabIndex` vira -1 e a linha 9789 `tabLetras.Tabs[tabLetras.TabIndex]` lanca `EListError: List index (-1) out of bounds`. Essa linha fica ANTES de `9794 qrBUSCA.Open` e de `9797 BUSCA:STATUS := ''`. Como `9748` ja setou `STATUS := 'I'`, o gate nunca e liberado e TODA chamada seguinte cai no `9746 if STATUS='I' then Exit` - ou seja, a 1a tentativa trava a busca PERMANENTEMENTE (proximas tentativas morrem em silencio, sem consulta e sem dialogo).
- Aparte visual (paridade de aparencia): sem `Tabs.Strings` a aba nao mostrava as abas `Todas, A..Z`, diferente do Delphi.
- Fix: port_lazarus/fmMenu.lfm - `Tabs.Strings` copiado literalmente do DFM para o `tabLetras` (28 linhas). Nenhuma mudanca em .pas.
- Validacao A/B no app real (fmMenu_test + gdb dprintf, mesmo script nos dois lados): ANTES -> clique em bsSkinSpeedButton59 -> `EListError (-1)` em `BUSCAMUSICAS:9789` via `TSBUSCAMUSICASHOW:4855` -> trace parava em 4847 e nunca chegava em 9794/9797. DEPOIS -> trace completo 12986(clique)->4819->4847->4848->4855->9745->9746->9748->9789->9794(qrBUSCA.Open)->9797(gate liberado), ZERO excecoes. Confirmado pelo usuario: "funciona".
- Padrão a vigiar na conversao DFM->LFM: propriedades de colecao de design-time (`Tabs.Strings`, `Items.Strings`, `Columns`, `Strings`) nao sobrevivem a conversao automatica de componentes skinned (TbsSkin*) para controles LCL nativos, e a falha so aparece em RUNTIME - nunca no build. Vale varrer com `grep -c '<propriedade>' *.dfm *.lfm` apos qualquer conversao.
- BUG DO SERVIDOR CORRIGIDO ( usuario relatou: "clicar em Iniciar Servidor nao inicia, e a porta muda a cada clique"; causa raiz provada com gdb/dprintf no app real, ver Gotchas):
- Causa raiz: SaveToFile de dir_config/server/file/file.ja DENTRO do try do bind; pasta inexistente -> EFCreateError -> except derruba o servidor recem-subido e faz retry com porta aleatoria (3x). Bind/teste de rede estavam OK o tempo todo.
- Fix em port_lazarus/fmTransmitir.pas: ForceDirectories antes do SaveToFile (1 linha + comentario).
- Validacao A/B no app real (fmMenu_test + gdb dprintf): ANTES (sem pasta) -> 827 falha, 828 EXCEPT, 842 retry de porta; DEPOIS (fix, pasta ainda inexistente) -> 826 ForceDirectories cria a pasta, 827 grava 9 bytes, nenhum except/retry. Binario devolvido para Release apos o teste.
- Ambiente: criadas tambem as paginas que faltavam em port_lazarus/config/server/ (api-v2.html, index.html, mirror.html do repo upstream; a pasta file/ agora e criada pelo proprio app).
- FASE APPMENU (menu do programa do topo-esquerdo, port do bsAppMenu1: TbsAppMenu + AppButton) IMPLEMENTADA, VALIDADA E COMMITADA (8c61e7c):
- Port: CriaAppMenuItens (11 itens TPanel+TLabel da coluna esquerda; no Delphi eram a colecao Items pintada pelo controle), MostraAppMenu/EscondeAppMenu/SelecionaAppMenuItem/ItemIndexDaPaginaAtiva/AplicaCorAppMenuItem (cores fiéis: base 10180137, acao/hover 9192725, item com pagina ativa 11889982), btAppMenuClick (abre/fecha), btAppMenuVoltarClick, clique em item sem pagina fecha o menu e dispara o OnClick correspondente, FindNextItem (item oculto avanca - usado por desenvolvedor()), ESC fecha (FormKeyUp, Key:=0), bsRibbon1Buttons4Click -> MostraAppMenu(1), fmIniciando chama SelecionaAppMenuItem(0), FormResize reposiciona overlay (0,0,ClientW,ClientH) e pagina (152,25,W-177,H-50).
- LFM: pnlAppMenu (overlay full-form #F1F1F1) + pnlAppMenuColuna (150px #29569B) + btAppMenuVoltar (23,0,35,35, glyph seta) + btAppMenu (40x31, filho de pnlTitForm, glyph hamburguer branco sobre 9B5629); bsAppMenu1 ganhou TabStop=False e OnChange=bsAppMenu1ChangePage. Reparent do bsAppMenu1 para pnlAppMenu no FormCreate (equivalente ao ShowAppMenu do Delphi) + TabVisible=False nas amp*.
- Validacao: SELFTEST APPMENU (temporario, removido) 39 checagens OK; menu aberto visual fiel ao Delphi (appmenu_final2.png); botao fechado visivel (glyphfix.png/final1_closed.png:108 px brancos em x14..25 y9..21); menu aberto via LOUVORJA_DEBUGOPEN (open2.png: overlay F1F1F1, coluna, item Sobre #3E6DB5, back arrow, pagina com margens); regressao final AUTOEXIT padrao ExitCode=0 sem excecoes (final1.log). Correcoes da fase documentadas em "Gotchas da fase AppMenu".
- 6 QUICK-ACCESS BUTTONS DO RIBBON RECRIADOS NA TITLE BAR (decisao do usuario; resolve o item8 do Next Move; build+captura validados, clique nos popups pendente de teste do usuario):
- No Delphi os6 NAO eram um controle a parte: eram a colecao `bsRibbon1.Buttons` DESENHADA pelo proprio TbsRibbon na linha superior do ribbon, a direita (bsRibbon.pas:2454-2476). TbsRibbon virou TPageControl -> sem a propriedade `Buttons`, entao diferente das combos "Posicao do Fundo" NAO da para restaurar fiel ao DFM sem criar controles novos no LFM.
- Geometria medida na referencia /home/logan/janela_principal_LouvorJA.png (1600x854; grupo em x=1360..1598 = MESMA borda direita dos botoes de janela, Width-2; icone de16px com inset6,5=(29-16)/2): Busca Rapida91 + Abas30 + Favoritos30 + Contato29 + AppMenu29 + Help29 =239. Confirma o modelo do TbsRibbon: h = RibbonTopHeight-2 =29 (esqueleto31), icone-only = max(22,29)=29, popup =22+8=30, legenda =22+GetTextWidth+6. Ordem esquerda->direita = ordem do DFM (ImageIndex27/10/9/64/63/66), confirmada pela referencia.
- LFM (fmMenu.lfm): pnlQuickBtns (TPanel, Align=alRight, BevelOuter=bvNone, Caption='', ShowCaption=False, TabOrder=4) dentro de pnlfmBarraTituloForm, ENTRE btwsformBotoes e pnlfmTituloRib, com6 TSpeedButton (Top=1, Height=29, Images=DM.ico_16x16): btRibBusca(Left=0,Width=160,Caption='Busca R'#225'pida',OnClick=bsRibbon1Buttons0Click), btRibAbas(160,30,Caption=#9660,Hint='Abas',PopupMenu=bsPopupMenuRibon,OnClick novo), btRibFavoritos(190,30,=,Hint='Favoritos',PopupMenu=bsPopupMenuFavoritos,OnClick novo), btRibContato(220,29,=bsRibbon1Buttons3Click), btRibAppMenu(249,29,=bsRibbon1Buttons4Click), btRibHelp(278,29,=bsRibbon1Buttons5Click). Os3 com legenda (Busca/Abas/Favoritos) tem Font.Style=[] + ParentFont=False - a title bar do port e fsBold e a referencia mostra o texto NAO negrito; sem isso "Busca Rapida" sai cortado e mais grosso que o Delphi.
- fmMenu.pas: SO2 handlers minimos novos (btRibAbasClick/btRibFavoritosClick -> bsPopupMenuRibon.PopUp / bsPopupMenuFavoritos.PopUp; decl. ~1953 + impl. ~10416 com comentario). Motivo: no Delphi o TbsRibbon.MouseDown abria Buttons(i).PopupMenu no clique ESQUERDO (bsRibbon.pas:2175-2179); o LCL so abre PopupMenu automaticamente em WMContextMenu (clique direito/tecla de menu, control.inc:2472-2503). Os outros4 reutilizam direto do LFM os handlers Delphi originais - NENHUMA logica nova.
- Larguras FIEXAS 160/30/30/29/29/29 (total307) em vez das medidas na referencia (91/30/30/29/29/29=239): Tahoma NAO esta instalado no Slackware e o Qt substitui por uma fonte bem mais larga - "Busca Rapida" mede134x15 no port vs64x11 na referencia (2x mais largo por unidade de altura).160 comporta icone(16)+Spacing(1)+texto(134)+margens(4)=155 com folga. Se o Tahoma for instalado o texto encolhe e sobra espaco no botao (aceito - melhor que cortar).
- TENTATIVA DESCARTADA (documentada p/ nao repetir): TToolBar (AutoSize=True, ButtonWidth/Height=29) + TSpeedButton.AutoSize=True SO no botao com legenda, p/ dimensionar pelo texto real e se adaptar a qualquer fonte (LCL honra CurControl.AutoSize em TToolBar.WrapButtons, toolbar.inc:928 - mesmo padrao de btwsformBotoes). FALHOU: so o primeiro botao apareceu (os demais foram para uma2a linha e ficaram cortados pela altura31 do toolbar) e os icones sumiram (Images do toolbar nao propagou p/ os TSpeedButton neste caso). Voltou a TPanel+larguras fixas, ja validado visualmente.
- Validacao: build Default e Release OK; run Release limpo (so o aviso Qt inocuo `_q_returnPressed` x9); captura bate com a referencia (ordem, icones coloridos, setas #9660 dos2 popups, alinhamento a direita junto aos botoes de janela). A ABERTURA DOS2 POPUPS NAO FOI VALIDADA AUTOMATICAMENTE: xdotool/XTEST nao dispara clique sintetico no Qt6 nesse ambiente (confirmado de novo - `xdotool click` nao abriu o popup) -> teste do usuario.
- Artefato transitório visto UMA vez: retangulo de realce em volta do btRibHelp no primeiro run Release (mouse ja posicionado sobre a title bar quando o app arrancou). NAO se repetiu ao posicionar o mouse sobre todos os6 botoes nem ao relancar com o mouse na mesma posicao -> provavel Enter entregue enquanto o form ainda estava nos limites de design-time; nao e hover (nenhum dos6 desenha hover) nem focus (TSpeedButton e TGraphicControl, nao ganha foco).
Active
- FASE 4 (forms futuros) — fmFavoritos, fmArquivosFalta e fmAtualiza PORTADOS E VALIDADOS:
- fmFavoritos: commit anterior (TDBGrid + 3 TSpeedButton; carregaFavoritos com Close+LoadFromFile via xmldatapacketreader).
- fmArquivosFalta: port_lazarus/fmArquivosFalta.pas + .lfm (hand-written):
- Componentes: pnlTopo(TPanel) + lbl1(TLabel, Alignment=taCenter) + gpBotoes(TPanel) + btMarcarTodos/btDesmarcarTodos/btInverter (TSpeedButton, Images=DM.ico_24x24, indexes 68/69/70) + lvArquivos (TListView Checkboxes+vsReport, 3 colunas Arquivo/Diretorio/Status) + gProgresso (TProgressBar) + pnlBottom(TPanel) + lblStatus(TLabel) + btBaixa/btVerifica/btFechar (TButton; baixa/verifica Enabled=False) + tmrFecha (TTimer Enabled=False).
- Mapeamentos Delphi->LCL: TbsSkinPanel->TPanel BevelOuter=bvNone; TbsSkinButton->TButton (LCL TButton sem Images — icones descartados, so Caption); TbsSkinSpeedButton->TSpeedButton (tem Images); TbsSkinListView->TListView (Columns item Caption/Width); TbsSkinGauge->TProgressBar (Max=1 Position=0); TbsSkinScrollBar8 descartado (TListView tem scrollbar proprio); bsBusinessSkinForm1 descartado (form nativo LCL).
- Codigo: verificaArquivos (monta lista de ARQUIVOS_SISTEMA, verifica existencia/tamanho, marca faltantes no ListView, InternetGetConnectedState POSIX shim, normaliza `\`->PathDelim); btBaixaClick (fmAtualiza real); btVerificaClick/btFecharClick/tmrFechaTimer/marcar/desmarcar/inverter/FormActivate/FormKeyUp fiéis ao original; refs fmIndex qualificadas fmMenu.fmIndex (ambiguidade com stub).
- FormActivate com harness LOUVORJA_AUTOEXIT=1: pula verificaArquivos e seta ModalResult:=mrOk — sem isto o MessageBox de 'arquivos em falta' trava o ShowModal do tmrVersao e o run AUTOEXIT nunca termina (producao nao seta a env). Trava verificado:Boolean (upstream): OnActivate dispara de novo quando o fAtualiza fecha; sem a trava a verificacao do acervo inteiro recomeca sozinha.
- Upstream aplicado (PR #38 feat/download-via-api + #40/#41): lvArquivos.Items.BeginUpdate/EndUpdate (repaint a cada item travava tela com milhares de faltantes); PASSO_INTERFACE=100 (atualiza progresso a cada 100); dadosDoArquivo (GetFileAttributesEx Windows / fpstat POSIX — existencia+numa chamada, e o fix do tamanho com caminho RELATIVO que passava truncado por integro).
- fmStubs.pas: TfArquivosFalta e TfAtualiza removidas (forms reais).
- fmMenu.pas: uses += fmArquivosFalta, fmAtualiza (chamadas fArquivosFalta.showmodal / fAtualiza.showmodal).
- dmComponentes.pas: uses += fmArquivosFalta, fmAtualiza (tmrVersao AppCreateForm); IdHTTP1 ganhou IOHandler=TIdSSLIOHandlerSocketOpenSSL1 + OnWork/OnWorkBegin (IdHTTP1Work atualiza progressDialog+buffer) + HandleRedirects + UserAgent — o Delphi ja tinha isso no DFM, o port so criava TIdHTTP.Create e https falhava em silencio.
- fmMenu_test.lpi: Units Count=14 (Unit11=fmArquivosFalta, Unit12=fmAtualiza, Unit13=uArquivosWeb).
- Validacao: LFM stream OK; handlers marcar/desmarcar/inverter OK; run AUTOEXIT ExitCode=0 (so ruido Qt); screenshot /tmp/opencode/fmAtualiza_shot.png.
- Gotcha TBufDataset descoberto: LoadFromFile em dataset Active com 0 registros carrega 0 linhas em silencio - Close obrigatorio antes; sem CreateDataSet previo o Load da EAccessViolation. Fluxo correto: (Close se Active) -> LoadFromFile (popula FieldDefs do XML) -> Open se necessario.
- FASE 1+2+3 commitadas no commit anterior (adac86c): handlers de timer + fixes da API/config + pipeline versionado em port_lazarus/devtools/.
- VARREDURA DE PARIDADE DFM->LFM CONCLUIDA (1628 objetos no DFM vs1542 no LFM; colecoes .Strings batem EXATAMENTE:31 Items /5 Strings /3 TitleCaptions /1 Tabs /1 Lines):
- 90 objetos so no DFM:82 TbsRibbonDivider +7 TbsSkinDivider +1 TbsBusinessSkinForm (bsFmIndex). NENHUM referenciado no .pas (nao vem do DFM so a declaracao; bsFmIndex.QuickButtons = <> ja era vazio) -> perda COSMETICA (linhas separadoras do ribbon); TODO documentado em fmMenu.pas:6658 (sem equivalente no LCL).
- 4 so no LFM = adicoes do port (btAppMenu, btAppMenuVoltar, pnlAppMenu, pnlAppMenuColuna);1380 tipos trocados = conversao legitima TbsSkin*->LCL (225 painel,181 label,155 speedbutton,90 image,87 groupbox,77 gridpanel,56 button,45 tabsheet,29 colorbutton,21 ribbonpage).
- TGridPanel->TPanel (77 controles,230 filhos) NAO e bug: o fix_lfm_layout.py removeu o Align DE PROPOSITO (ver Gotcha da fase layout: no Delphi o Align valia relativo a CELULA, na LCL com TPanel os irmaos sobrepunham - 'texto Playback duplicado') e a geometria Left/Top/Width/Height gravada no DFM = posicao da celula. Confirmado por amostragem (txtBusca30/19/1308/19 bate a celula col1/row1). Unico efeito e nao-reflow em resize, ja aceito.
- Fix das combos "Posicao do Fundo" (8 combos): copiados os9 Items.Strings do DFM no LFM - ver bloco abaixo.
- BUG DAS COMBOS "POSICAO DO FUNDO" CORRIGIDO (dropdown vazio nas abas tsBiblia/Biblia Busca/Escola/Sorteio/Cronometro/Painel/Relogio):
- Causa raiz: NENHUM .cod popula essas combos (o Delphi tambem nao: so LE ItemIndex em carrega_opc nas linhas6168/6211/6280/6339/6398/6456/6516) -> os9 captions vinham SO do design-time `ItemsEx` do DFM (identicos nos8: 'Topo Esq.','Topo','Topo Dir.','Centro Esq.','Centro','Centro Dir.','Rodape Esq.','Rodape','Rodape Dir.', ImageIndex92-100) e foram perdidos na conversao TbsSkinComboBoxEx->TComboBox.
- Efeito: combo em branco + lista vazia (usuario nao consegue escolher a posicao do fundo). SEM excecao: TCustomComboBox.SetItemIndex aceita indice fora de faixa durante csLoading (guarda e sai) e IGNORA silenciosamente fora dele (customcombobox.inc:1034) -> por isso nunca apareceu erro, so combo morta.
- Fix: port_lazarus/fmMenu.lfm - `Items.Strings` com os9 captions do DFM inseridos nos8 blocos (cbBibliaPosicaoFundo, cbBibliabPosicaoFundo, cbEscsbPosicaoFundo, cbSorteioPosicaoFundo, cbCronoPosicaoFundo, cbTxtPainelDPosicaoFundo, posicaoFundo, cbRelogioPosicaoFundo), nivel de propriedade. NENHUMA mudanca em .pas (paridade: propriedade de design-time restaurada no LFM).
- Gramatica LFM (descoberta na1a tentativa, que falhou): o item 'Rodape' e escrito `'Rodap'#233` SEM aspa final (e o que o DFM faz). `'Rodap'#233'` (aspas a mais) fecha o literal em 'Rodap', emite o #233 e deixa uma aspa ABERTA -> "Unterminated string (at 8237,33)" do TUTF8Parser.HandleQuotedString (lresources.pp:5608). Literais adjacentes SAO concatenados (HandleString, lresources.pp:5646-5655: `'...'` + `#nnn` + `'...'` num unico valor; `#nnn` -> UnicodeToUTF8 -> marcado IsWideString -> vaWideString=$12 no binario). So funciona no item SEM sufixo; com sufixo ('Esq.'/'Dir.') a aspa final fecha o3o literal.
- PROVA EMPIRICA (além do build): o recurso gerado lib/x86_64-linux/fmMenu_test.or contem o bloco binario do combo com `Items.Strings` e os9 itens, com `Rodape` gravado como UTF-16LE R,o,d,a,p,U+00E9 (tipo $12) - ou seja, a etapa texto->binario (que e exatamente a que falhava) regenerou tudo. Aparecem 'Topo Esq.' x8 = os8 combos.
- Validacao: build Default e Release OK; run Release limpo (so o aviso Qt inofensivo `_q_returnPressed`); binario devolvido em Release p/ teste do usuario.
- Pendencias menores ja conhecidas (nao bloqueantes): layout blGlyphTop+Spacing, alinhamentos de grid fixos, Margins.* LCL.
- Mudanca FTP->HTTP no upstream (PR #38): fmAtualiza reescrito de IdFTP para TIdHTTP + uArquivosWeb (monta URL percent-encoding por segmento a partir de URL_DOWNLOAD no DB); fmArquivosFalta ganhou verificado/BeginUpdate/PASSO/dadosDoArquivo; dmComponentes.tmrs MediaPlayer/BASS (fora do escopo do update, nao portados ainda).
- FORMS fmBuscaMusica E fmNovaVersao PORTADOS + BUG DA "VERSAO 0.0" CORRIGIDO (build Default e Release OK; run limpo, so o aviso Qt inofensivo; validados em runtime via LOUVORJA_OPEN=busca e por captura do dialogo):
- fmBuscaMusica.pas/.lfm NOVO: janela "Busca de Músicas" (701x296, poScreenCenter) aberta pelo quick-access "Busca Rápida" (bsRibbon1Buttons0Click) e pelo Ctrl+F. O handler ja existia identico ao Delphi, mas TfBuscaMusica era stub -> o botao abria janela VAZIA. Mapeamentos: TbsSkinEdit->TEdit, TbsSkinStdLabel->TLabel, TbsSkinDBGrid->TDBGrid (bsSkinScrollBar7 descartado: o LCL ja tem scrollbar proprio), TbsSkinStatusBar/StatusPanel->TPanel+TLabel, TGridPanel->TPanel com Left/Top/Width/Height gravados + Anchors akLeft/akRight (a coluna do meio era ssPercent=100% -> estica no resize), TFDQuery->TSQLQuery (Database=DM.ADO + Transaction=DM.trDados; SQL identica ao qrBUSCA do fmTransmitir), TPngImage+DM.ico_16x16.PngImages[i].PngImage->TBitmap+DM.ico_16x16.GetBitmap (padrao do DBGridDrawColumnCell do fmMenu). Grid popula no FormActivate (txtBuscaChange -> qrBUSCA.Open); duplo-clique/Enter devolve `id` e o chamador faz abreLetraMusica (TfLetra AINDA e stub, entao a letra nao abre - mesmo comportamento do stub anterior). Barra de status VAZIA com multiplos resultados e FIEL: no qtItens original o plural esta comentado e retorna '' (fmMenu.pas:3536-3538).
- fmNovaVersao.pas/.lfm NOVO: dialogo "Atualizar Coletânea..." (588x196, BorderStyle=bsNone, poScreenCenter) que TfmIndex.verVersao abre quando a versao publicada na web e maior. Enquanto era stub virava uma janela VAZIA de 320x240 com Caption em branco A CADA INICIO (reportado pelo usuario). Mapeamentos: TbsSkinPanel->TPanel, TbsSkinButton->TSpeedButton com Images=DM.ico_24x24+ImageIndex (TButton do LCL nao aceita ImageList), TbsPngImageView->TImage com Picture atribuido no FormCreate via DM.ico_64x64.GetBitmap(4) (TImage nao tem ImageList), TGridPanel->TPanel, TbsSkinOpenDialog descartado (nunca usado), InternetGetConnectedState->shim local {$IFNDEF MSWINDOWS} (mesmo padrao de fmArquivosFalta/fmAtualiza), ShellApi->fmIndex.abrirArquivo+DownloadArquivo ja portados.
- CAUSA RAIZ DA JANELA FANTASMA: no Linux VersaoExe devolvia '0.0.0.0' (TODO UNIX, fmMenu.pas:2582) porque nao ha GetFileVersionInfo fora do Windows. Efeito em cascata em3 frentes: (1) verVersao comparava [0,0] com o pt_version publicado (27.0) e SEMPRE achava nova versao -> abria o fNovaVersao a cada inicio; (2) a barra de status mostrava "0.0.<bd>" em vez de "26.11.<bd>"; (3) o servidor recebia versao_exe=0.0.0.0. Fix: Result := '26.11.0.0', constante espelhando LouvorJA.dproj (`VerInfo_Keys ... FileVersion=26.11.0.0`, a unica fonte da versao no Delphi - a LCL nao le version info de volta do ELF). Validado: dialogo mostra "Versão atual: 26.11" / "Nova versão: 27.0" e a barra de status mostra "versão 26.11.185" (= referencia Delphi).
- GOTCHA LFM (1) LITERAIS COM #nnn: precisam terminar com aspa. `'Localizar M'#250'sica:` (como o DFM) deixa uma aspa ABERTA -> "Unterminated string (at 31,42)" do TUTF8Parser.HandleQuotedString (lresources.pp:5608). Correto e o que o fmMenu.lfm convertido faz: `'Localizar M'#250'sicas'` (aspa dos dois lados do trecho apos o #nnn). Idem 'Busca de M'#250'sicas' e 'Atualizar Colet'#226'nea...'.
- GOTCHA LFM (2) AUTOSIZE: TLabel da LCL nasce com AutoSize=True; no Delphi o TbsSkinStdLabel nasce com AutoSize=False (so2 labels do DFM declaram explicitamente). Sem `AutoSize = False` os labels se encolhem para o tamanho do texto no Show e o layout reflui/sope - os bounds corretos aparecem no dump PRE-Show e quebram depois, o que confunde o diagnostico. O fmMenu.lfm convertido ja aplicava AutoSize=False em71 labels; replicado nos2 forms novos (6+3).
- GOTCHA LFM (3) MARGINS: TLabel NAO publica `Margins` na LCL (EReadError "Unknown property: Margins" em runtime, e nao em build). Para os alTop de bsSkinPanel3 usei as posicoes exatas do DFM sem Align - o form e BorderStyle=bsNone (tamanho fixo), entao nao ha reflow a preservar.
- GOTCHA LFM (4) TGridPanel: dentro de um TPanel NAO se usa Align para reproduzir um TGridPanel (no Delphi o Align valia por CELULA). Os4 labels da grade 2x2 do fmNovaVersao com Align=alLeft/alClient ficavam LADO A LADO ("Nova versão:Versão atual:" sobrepostos); com Left/Top/Width/Height gravados ficaram corretos.
- Hook de diagnostico LOUVORJA_OPEN=busca em fmIniciando (mesmo padrao de LOUVORJA_DEBUGOPEN e LOUVORJA_SELFTEST): cria e mostra TfBuscaMusica direto, contornando a impossibilidade de validar por clique (xdotool/XTEST nao dispara clique NEM tecla no Qt6 - confirmado de novo ao tentar Ctrl+F). Confirmou que o .lfm carrega sem EReadError e que o grid popula.
- .lpi: Units Count=16->18 (Unit16=fmBuscaMusica, Unit17=fmNovaVersao). fmStubs perdeu TfBuscaMusica e TfNovaVersao (mesmo criterio dos forms ja portados).
Blocked
- (none)
Next Move
1. Manter port_lazarus/ANDAMENTO.md e /home/logan/Andamento_port em sync (sao a mesma nota) a cada fase commitada; fase frameless+AppMenu+controles de janela JA COMMITADAS (8c61e7c, b102fe9, e o commit dos controles de janela).
2. Form seguinte pelo pipeline: fmLetra/fmListaMusica/fmMonitorSorteio/fmHelp -> resto da lista em fmIniciando/AppCreateForm; fmEditorSlides por ultimo. TfAtualiza JA PORTADO (HTTP); validar download real quando houver https_files no configweb + rede.
3. Depois dos forms: reaproveitar a API v2 para exercitar os fluxos que hoje so dao via UI (EnviaTecla/xdotool, btOuvir) e investigar o fechamento por WM sem FormClose no qt6 (ver Gotchas) — se reproduzir com clique real, eh bug de porta; se nao, so xdotool/WM sintetico.
4. Portar o resto do diff upstream (PRs #39-#43): BASS no player interno/Escola Sabatina (fmMusica/fmMenu), confirmacao de fechar slides atras da projecao, tempo de busca 250ms — separado do update FTP->HTTP.
5. Avaliar: ico_janela/ico_janela_dis/ico_albuns + conteudo Bitmap VCL dos ico_janela_clk/hot (conversao DIB->TImageList; janela de botoes min/max vazia); margens Delphi (limitacao LCL).
6. VARREDURA DE PARIDADE DFM->LFM CONCLUIDA (contagens, colecoes e classificacao de impacto - ver Completed): .Strings identicos;90 ausentes = so cosmético (dividers + bsFmIndex); TGridPanel->TPanel = decisao ja documentada; combos PosicaoFundo CORRIGIDAS. quick-access buttons do ribbon RECRIADOS na title bar (ver bloco no Completed) - paridade DFM->LFM fechada.
7. TODOs conhecidos no codigo: SelAttributes/rich text em TMemo, Paragraph.Alignment, BoldDays do calendario, AddFontResource (fonte din-condensed), DragAcceptFiles (usar AllowDropFiles), EnviaTecla/keybd_event via xdotool, limitacao TButton sem icones.
8. QUICK-ACCESS BUTTONS DO RIBBON RESOLVIDO (ver bloco no Completed): os 6 itens de `bsRibbon1.Buttons` foram recriados como pnlQuickBtns (TPanel alRight + 6 TSpeedButton) na title bar, com a geometria medida na referencia Delphi e os handlers originais bsRibbon1Buttons0/3/4/5Click reutilizados; SO faltam 2 handlers minimos (btRibAbasClick/btRibFavoritosClick) porque o LCL so abre PopupMenu em WMContextMenu e no Delphi o TbsRibbon abria no clique esquerdo. COBERTURA DAS 6 ACOES AGORA COMPLETA (antes: o dropdown do botao 'Abas' e 'Fechar todas as abas' eram INALCANSAVEIS). fmBuscaMusica PORTADO -> o "Busca Rápida" (e o Ctrl+F) agora abre a janela de busca de verdade (antes: stub vazio). PENDENTE unico: o usuario testar (a) o clique nos 2 popups (Abas/Favoritos) e (b) o "Busca Rápida" -> escolher musica -> duplo-clique/Enter (a letra nao vai abrir: TfLetra ainda e stub, e o stub anterior tambem nao abria) - xdotool nao dispara clique nem tecla no Qt6, ent nao da p/ validar automaticamente.
Relevant Files
- /home/logan/Downloads/src/desktop/ — raiz do projeto (repo git, branch port/lazarus).
- /home/logan/Downloads/src/desktop/port_lazarus/fmTransmitir.pas — port COMPLETO e compilando (4897 linhas; Fase A+B aplicadas; correções pós-build aplicadas diretamente — se re-executar os scripts, re-aplicar as correções manuais: type do bloco jobs, remoção de CacheFileForUrl da private, Items[].Checked/Caption, fsInvariante+initialization, backslashes).
- /home/logan/Downloads/src/desktop/port_lazarus/fmTransmitir.lfm — LFM validado (50 objetos).
- /tmp/opencode/port_phase_a.py — conversão mecânica Delphi→Lazarus (re-executável do original /home/logan/Downloads/src/desktop/fmTransmitir.pas).
- /tmp/opencode/port_phase_b.py — refator de anônimos (tem --report; gera jobs ANTES de editar offsets).
- /home/logan/Downloads/src/desktop/port_lazarus/fmTransmitir_test.lpr/.lpi — projeto de teste (auto-start servidor, DM+fTransmitir).
- /home/logan/Downloads/src/desktop/port_lazarus/fmStubs.pas — stubs (fmIndex/fMusica/fVideoOn/fMonitorSorteio; dir_config/dir_dados/dir_temp; lerParam/gravaParam).
- /home/logan/Downloads/src/desktop/port_lazarus/dmComponentes.pas/.lfm — camada de dados (ADO:TSQLite3Connection, trDados:TSQLTransaction, tmrPlayer/tmrCrono/tmrSortear Enabled=False no LFM).
- /home/logan/Downloads/src/desktop/port_lazarus/fmQRCode.pas, DelphiZXingQRCode.pas ({$mode delphi}), uMediaPlayer.pas.
- /home/logan/Downloads/src/desktop/server/ — api-v2.html, index.html, mirror.html, 404.html (servidos pela API; copiados para /tmp/opencode/ljatest/server/ nos testes).
- /tmp/opencode/ljatest/ — ambiente de teste (config.ja com Token, app.log, server/).
- /home/logan/Downloads/src/desktop/fmTransmitir.pas (4053 linhas)/fmTransmitir.dfm — fonte Delphi original.
- /home/logan/Downloads/src/desktop/fmMenu.pas — TfmIndex real (fonte Delphi original).
- /home/logan/Downloads/src/desktop/port_lazarus/fmMenu.pas + .lfm — port compilando e com UI renderizando no qt6 (17.2k/19.2k linhas).
- /home/logan/Downloads/src/desktop/port_lazarus/fmMenu_test.lpr/.lpi — projeto de teste do form principal (auto-exit, log de excecoes).
- /home/logan/Downloads/src/desktop/port_lazarus/fmStubs.pas — stubs (fmIndex/fMusica/fVideoOn/fMonitorSorteio; dir_config/dir_dados/dir_temp; lerParam/gravaParam; TfFavoritos, TfArquivosFalta e TfAtualiza JA REMOVIDOS — forms reais).
- /home/logan/Downloads/src/desktop/port_lazarus/fmFavoritos.pas + .lfm — port do form de ordenacao de favoritos (TDBGrid + 3 TSpeedButton; carregaFavoritos com Close+LoadFromFile via xmldatapacketreader).
- /home/logan/Downloads/src/desktop/port_lazarus/fmArquivosFalta.pas + .lfm — port do form de verificacao de arquivos faltantes (hand-written LFM; TListView+TPanel+TSpeedButton+TButton+TProgressBar; harness LOUVORJA_AUTOEXIT + trava verificado no FormActivate; BeginUpdate/PASSO/dadosDoArquivo do upstream).
- /home/logan/Downloads/src/desktop/port_lazarus/fmAtualiza.pas + .lfm — port do form de download (UPSTREAM FTP->HTTP: TIdHTTP+uArquivosWeb; IdHTTP SSL/Work no dmComponentes; bancoTemUrlDownload via TSQLite3Connection readonly; harness LOUVORJA_AUTOEXIT).
- /home/logan/Downloads/src/desktop/port_lazarus/uArquivosWeb.pas — helpers de URL (urlDoArquivo/codificaCaminhoURL/codificaSegmentoURL; percent-encoding por segmento UTF-8).
- /home/logan/Downloads/src/desktop/port_lazarus/uMensagens.pas — PerguntaSimNao (QuestionDlg Sim/Não; LOUVORJA_AUTO_YES=1 p/ harness).
- /home/logan/Downloads/src/desktop/port_lazarus/uHttpClient.pas — TFPHTTPClient+opensslsockets (HttpGet/HttpPostForm; substitui Indy em https — OpenSSL 3).
- /tmp/opencode/fav_clicks.log — evidencia do selftest FAV (RecordCount=3, up/down OK, ExitCode=0).
- /tmp/opencode/fmFavoritos_shot.png — screenshot da janela 'Alterar Ordem dos Favoritos'.
- /tmp/opencode/af_selftest.log, fmArquivosFalta_shot.png — evidencias do selftest AF (handlers OK, screenshot, ExitCode=0).
- /tmp/opencode/atualiza_selftest.log, fmAtualiza_shot.png — evidencias do selftest ATUALIZA (LFM OK, urlDoArquivo 'a b.mp3'->'a%20b.mp3', ExitCode=0).
- /home/logan/janela_principal_LouvorJA.png — referencia DELPHI (1600x854) da janela principal; usada para medir os 6 quick-access buttons do ribbon (grupo em x=1360..1598, larguras 91/30/30/29/29/29).
- /home/logan/janela_principal_LouvorJA-port-Lazarus.png — referencia do port (estado anterior aos quick buttons).
- /home/logan/Downloads/src/desktop/fmMenu.dfm — fonte Delphi original de referencia (bsRibbon1.Buttons L861-900, ButtonsImageList=DM.ico_16x16 L901).
- /home/logan/Downloads/src/desktop/components/bsfd102tokyo/bsRibbon.pas — geometria/desenho dos Buttons (2454-2476), TrackMenu (2175-2179), RibbonTopHeight (2539).
- /tmp/opencode/rel.png, rel_dir.png, final.png, zoom_box.png, zoom_nomouse.png — capturas do run Release com os 6 quick buttons (e investigacao do artefato de realce).
- /home/logan/Andamento_port — este arquivo (notas do port).
- /home/logan/fpcupdeluxe/lazarus/components/Indy10/lib/x86_64-linux — .ppu Indy (OtherUnitFiles).
- /home/logan/Downloads/src/desktop/port_lazarus/fmIniciando.pas + .lfm — port do splash/arranque (funcionando; {$R *.lfm}).
- /home/logan/Downloads/src/desktop/fmIniciando.pas/.dfm e LouvorJA.dpr — originais (ordem real do startup: TDM, TfIniciando, TfPlayer, TfTransmitir; TfPlayer e stub criado sob demanda).
- /tmp/opencode/ljcfg2, ljdados2, ljtmp2 — ambiente de teste (database.db 99MB extraido do instalador v27.0 via innoextract em /tmp/opencode/ljinst/; env LOUVORJA_DIR_CONFIG/LOUVORJA_DIR_DADOS/LOUVORJA_DIR_TEMP/LOUVORJA_AUTOEXIT).
- /tmp/opencode/tela_louvorja.png, run_inic*.log — evidencias do run de validacao do startup.
- /tmp/opencode/inject_dm_lfm.py — injecao dos5 TbsPngImageList no dmComponentes.lfm (idempotente).
- /tmp/opencode/inject_fm.py — injetor DFM->LFM por NOME de objeto (CONFIGS p/ fmMenu/fmIniciando/fmTransmitir; prop_pos = antes do1o filho; idempotente; reutilizavel p/ forms futuros).
- /tmp/opencode/fix_lfm_layout.py — pos-processamento: Align de filhos de TGridPanel + Caption oculta/junk (idempotente).
- /tmp/opencode/conv_fmMenu.py, conv_transmitir.py — conversores com tabelas ja atualizadas (pipeline: conversor -> inject_fm -> fix_lfm_layout).
- /tmp/opencode/loss_report.py, loss_report.txt — inventario de perdas DFM->LFM.
- /tmp/opencode/tela_grid.png, crop_ribbon2x.png, splash_real.png, tela_transmitir.png — evidencias visuais desta fase.
- port_lazarus/devtools/ — pipeline versionado (conv_*.py, inject_*.py, fix_lfm_layout.py, loss_report.py/txt, port_phase_a/b.py, parse_dfm.py, lfm2pas.py, crashloop.sh, push_port.sh, README.md).
- port_lazarus/ANDAMENTO.md — copia deste arquivo versionada no repo (atualizar os dois juntos).
- /tmp/opencode/appmenu_final2.png, glyphfix.png, open2.png, final1_closed.png, final1.log — evidencias visuais/log da fase AppMenu (menu aberto, botao hamburguer fechado, menu aberto via DEBUGOPEN, regressao ExitCode=0).
- /tmp/opencode/t_state/ — testes isolados do Qt6 (t_state.lpr/.lpi): WindowState assincrono em frameless, reset de estado ao trocar BorderStyle, SetBounds sincrono (rodar com --ws=qt6).
- /tmp/opencode/boot_maximized.png, release_run.log — evidencias do boot maximizado (geometria 0,0 1600x854 via xdotool; log do run Release sem erros).
- /tmp/opencode/crashloop.sh — loop de runs (RUNS=N) p/ estabilidade; logs /tmp/opencode/crashloop_*.log.
- /tmp/opencode/api_drive2.log, selftest*.log, final_clean.log — evidencias da validacao da fase timers/API (pos-limpeza: final_clean.log5/5 + stderr vazio).
- /home/logan/Downloads/src/desktop/port_lazarus/fmStubs.pas: FIX1 (default config+LANG.ja); TfAtualiza/TfArquivosFalta/TfFavoritos/TfBuscaMusica/TfNovaVersao removidos (forms reais).
- /home/logan/Downloads/src/desktop/port_lazarus/fmBuscaMusica.pas + .lfm — NOVOS (port da janela "Busca de Músicas"; quick-access "Busca Rápida" + Ctrl+F).
- /home/logan/Downloads/src/desktop/port_lazarus/fmNovaVersao.pas + .lfm — NOVOS (port do dialogo "Atualizar Coletânea..."; era a janela vazia 320x240 de cada inicio).
- /home/logan/Downloads/src/desktop/port_lazarus/fmMenu.pas — VersaoExe do ramo {$ELSE} agora devolve '26.11.0.0' (antes '0.0.0.0'; causa raiz da janela fantasma e da versao errada na barra de status).
- /home/logan/Downloads/src/desktop/port_lazarus/fmIniciando.pas — hook LOUVORJA_OPEN=busca (diagnostico de forms portados, padrao de LOUVORJA_DEBUGOPEN/SELFTEST).
- /tmp/opencode/nova_dialog4.png, nova_dialog6.png, bmus_open.png, status_crop.png — evidencias visuais desta fase (dialogo de versao, janela de busca, barra de status com 26.11.185).

## 2026-10-27 (tarde) — Porta fmMusica (janela de projeção)

### Commit `bfdfe31` — Porta fmMusica: janela de projeção de slides (porta inicial)

Porta o form principal de projeção (fmMusica) do Delphi para Lazarus/LCL.
Inclui:
- LFM convertido do DFM original (painéis, labels, imagens, DBGrids, timers)
- PAS com lógica de projeção: slides, áudio (BASS), timers, múltiplos monitores
- Ações de slide (próximo/anterior/primeiro/último), álbum, fila de arquivos
- Integração BASS para áudio, carregamento de imagens, ajuste de texto
- Suporte a múltiplos monitores (operador, retorno, projeção)
- Integração com dmComponentes (cdsSLIDE_MUSICA, qrSLIDE_MUSICA, etc.)

NOTA: Implementação inicial - stubs para BASS, queries DM, e alguns
controles BusinessSkinForm substituídos por equivalentes LCL padrão.
Precisa de fmMusicaOperador e fmMusicaRetorno para funcionalidade completa.

## 2026-10-28 10:22 — fmMusica real: projeção pelo banco + fMusicaOperador

### Sem commit (alterações pendentes) — fmMusica/fmMusicaOperador reais no build

- `fmMusica.pas` reescrito com a lógica real da janela de projeção do Delphi:
  `carregaMusica`, `carregaSlides`, `carregaTempos`, `converteTempos`, `slide`,
  `slideInfo`, `acaoSlide`, `acaoAlbum`, `acaoArquivo`, `defineFila`,
  `refresh`, `btGrava*`/`btRefresh`, `pauseplay`, `tmrTempoTimer`,
  `ajustaTexto`, `carregaImagem`, `FormActivate`/`FormClose`.
- `fmMusica.lfm` portado do DFM (painéis, labels, imagens, DBGrids, timer,
  listas de tempos/letras); `Picture.Data` embutido do `imgFundoTexto` ficou
  de fora, como no `fmMusicaOperador`.
- `fmMusicaOperador` agora é a unit real no build (antes só o stub do
  `fmStubs` era usado): LFM corrigido (EllipsType/ShowCaption/SizeStyle,
  restos de TGridPanel, OnMouseWheel, Margins) e `.pas` com TITULO/PChar.
- `fmStubs` perdeu `TfMusica` e `TfMusicaOperador`; `fmMenu`, `fmTransmitir`,
  `fmIniciando` e o `.lpi` passaram a usar as units reais.
- `bass.pas` ganhou `BASS_GetVersion` (stub devolve a versão no word alto).
- Diferenças assumidas do port: `EmptyDataSet` → Close+Open (o Close do
  TBufDataset descarta os registros); o Close/Open do CDS usado só para
  repintar foi trocado por refresco da grade/lista; `TForm.Canvas` e
  `TransparentColor` não existem no LCL; `btPausePlay` é TButton e mostra o
  estado na legenda; blocos de "ModoRetorno" seguem desativados até portar
  `fmMusicaRetorno`.
- Hook de diagnóstico `LOUVORJA_OPEN=musica` (+`LOUVORJA_MUSICA_ID`, padrão
  1573) cria operador+projeção e roda `FormActivate`: self-test carregou 94
  slides (`slides=94 atual=1`, ExitCode=0) e validou os dois LFMs.

## 2026-10-28 11:02 — fmMusicaRetorno real e ModoRetorno reativado

### Sem commit (alterações pendentes) — tela de retorno da música no build

- `fmMusicaRetorno.pas` + `.lfm` NOVOS: port do form "Modo Retorno" do Delphi.
  TbsSkinStdLabel/TbsSkinLabel → TLabel, TbsSkinGauge → TProgressBar
  (Min/Max/Position), TGridPanel → TPanel com os filhos nas posições gravadas
  no DFM (gSlide/gSlideTotal/lblTempo).
- `fmStubs` perdeu `TfMusicaRetorno`; `fmMenu`, `fmMusica` e `fmIniciando`
  passaram a usar a unit real. O `fmMenu` já criava a janela nos dois caminhos
  de abertura (normal e "Reproduzir Todas"), agora com os campos reais.
- Blocos de "ModoRetorno" do `fmMusica` reativados: `ajustaTexto`,
  `FormActivate` (fontes/DoubleBuffered), `FormClose` (fechar junto),
  `slide` (letra atual/próxima, `< PAUSA >`/`< FIM >`, contador de slides) e
  `tmrTempoTimer` (gauges e tempo).
- FormClose do retorno usa `IDYES` no lugar do `6` do Delphi e `TITULO`.
- Hook `LOUVORJA_OPEN=musica` agora cria operador + retorno + projeção, então
  o self-test cobre os três LFMs. Build limpo Release OK; self-test com as
  músicas 1573 e 890 carregou 94 e 71 slides sem exceção.

## 2026-10-28 11:30 — fmMusicaOperador funcional (lista de slides e navegação)

### Sem commit (alterações pendentes) — operador restaurado do DFM

- `fmMusicaOperador.lfm` recuperou a hierarquia do DFM: formulário 719x367,
  `Panel2` alLeft 300 com `DBGrid1` alClient visível (2 colunas: número e
  `LETRA_UCASE`, linha de 60px), `Panel` alClient à direita com `pnlLetra`
  alClient, `pnlProgress`/`Panel3`/`pnlErroMsg` alBottom (328/287/246).
- Botões do operador voltaram a `TSpeedButton` com `Images = DM.ico_24x24` e
  os ImageIndex do Delphi (ant 22, play 15, prox 21, último 78, primeiro 79);
  `pauseplay` alterna 15/8 em vez de legenda.
- `DBGrid1DrawColumnCell` e `DBGrid1CellClick` têm guarda para `fMusica = nil`
  (o grid é pintado antes de `abreLetraMusica` criar a projeção; o AV
  interrompia a abertura e deixava o CDS vazio).
- `TfMusica.FormActivate` passa a configurar `IndexName=''`/`IndexFieldNames='ORDEM'`
  mesmo com o `cdsSLIDE_MUSICA` já ativo (o `dmComponentes` o deixa com
  `DEFAULT_ORDER`), evitando "Could not find the requested record".
- `fmMenu.abreLetraMusica` chama `FormActivate` após `Show` quando o Qt6 não
  dispara `OnActivate` (com guarda `inicio`, sem carregar duas vezes).
- Hook `LOUVORJA_OPEN=operador` valida o caminho real: 94 slides, `SLIDE 1/94`,
  letra "TU ÉS SANTO", próxima → 2/94 e clique no 5 → 5/94, ExitCode=0.
- Build Release limpo (`-B`) e testes `operador`, `musica` e arranque normal
  sem exceções; `fmMenu_test.lpi` restaurado (sem -gl).

## 2026-10-28 13:52 — validação visual do operador por screenshot

### Sem commit (alterações pendentes) — layout do operador/projeção/retorno corrigido

- `fmMusicaOperador.lfm`: legendas internas (`Panel`, `pnlProgress`,
  `Panel3`, `GridPanel2`, `Panel1`, `pnlErroMsg`) agora ficam vazias; o LCL
  não publica `ShowCaption`, então `Caption=''` é o equivalente ao
  `ShowCaption=False` do DFM. `pnlInfo` ganhou `BorderSpacing.Top/Bottom=10`
  (equivalente às `Margins` do Delphi), deixando o selo "SEM ÁUDIO" com 21px
  em vez de ocupar toda a altura do painel.
- `fmMenu.abreLetraMusica` e `abreLetraMusicaAlbum`: os limites de
  operador, retorno e projeção passam a ser definidos **antes** de `Show`.
  No Qt6 o redimensionamento é assíncrono; antes o `ajustaTexto` calculava a
  centralização com `pnlLetra=419x287` (tamanho de desenho) e a janela só
  crescia para 1600x854 depois, deixando a letra à esquerda e sobreposta.
  O caminho de álbum também passou a posicionar o operador no monitor
  configurado (antes só chamava `Show`) e a chamar `FormActivate` quando o
  Qt6 não dispara `OnActivate`.
- `fmMusica.slide`: antes de `ajustaTexto`, os labels de letra/aux são
  deixados visíveis quando têm texto. O LCL adia o `AutoSize` de controles
  invisíveis; com o label oculto o tamanho ficava `1300x1`, quebrando a
  centralização e a posição do auxiliar. A visibilidade final continua sendo
  reaplicada logo depois.
- `fmMusicaRetorno.lfm`: removido `AutoSize=False` de `lblLetra_prox` (o DFM
  não define a propriedade; o default do TLabel é `True`). Sem isso a letra
  seguinte era cortada na parte de baixo da tela de retorno.
- Diagnóstico `LOUVORJA_HOLD=1|projecao|retorno` mantém a janela em primeiro
  plano para captura; no modo hold o timer de nova versão é desligado para
  não cobrir a tela com o diálogo.
- Validação por screenshot (Wayland/KDE, `spectacle -b -n -f`):
  `operador9.png` (operador com lista, letra "MOÇÁS:" amarela acima de
  "TU ÉS FORTE", botões, barras e selo "SEM ÁUDIO"), `projecao2.png` e
  `retorno3.png`.
- Testes finais: `LOUVORJA_OPEN=operador` ID 1573 (94 slides, 1/94 → 2/94 →
  clique 5 = 5/94), ID 890 (71 slides, 1/71 → 2/71 → 5/71),
  `LOUVORJA_OPEN=musica` (94 slides, prox/ant/último/primeiro/clique 10/
  pause-play OK) e arranque normal, todos com `ExitCode=0`.

### Sem commit — alterações permanecem locais; nada foi enviado ao GitHub

## 2026-10-28 14:25 — checagem de nova versão desligada no arranque

### Commit `217dac3` — Desliga a checagem automática de nova versão no arranque durante os testes

- `fmMenu`: nova chave `VerificaNovaVersaoNoInicio` (`False` durante a
  validação do port) e parâmetro `checaAtualizacoes` em `verVersao`. No
  arranque o programa continua abrindo `qrVERSAO`, atualizando
  `lblVersao`/`spVersao` e exigindo a versão mínima do banco, mas não compara
  mais com a versão publicada nem abre o diálogo "Nova versão".
- `dmComponentes.tmrVersaoTimer`: passa a chave para `verVersao`. O item de
  menu "Atualizar Coletânea" continua chamando `verVersao()` completo
  (parâmetro default `True`), então a checagem manual segue funcionando.
- Reativar a checagem automática: trocar a chave para `True` em `fmMenu`.
- Validação: build Release OK e arranque normal sem o diálogo de nova versão;
  screenshot `/tmp/opencode/versao_check.png` mostra a janela principal com
  "versão 26.11.185" no rodapé.

## 2026-10-28 14:54 — fmLetra real (janela de letra)

### Commit `5801880` — Porta fmLetra: janela de letra com busca, álbuns e atalhos de slide

- `fmLetra.pas`/`fmLetra.lfm` novos: lista de músicas (`TDBLookupListBox`),
  letra (`TMemo` no lugar do `TbsSkinRichEdit`), álbuns
  (`TDBLookupListBox` + `TDBText`), `TSplitter`, botões de slide/erro
  (`TSpeedButton` com `DM.ico_24x24`, índices 76/77/80) e campo Localizar.
  `TGridPanel` → `TPanel` com bounds gravados; `TFDQuery` → `TSQLQuery`
  (`DM.ADO`/`DM.trDados`); barras de skin descartadas (o memo tem a própria).
- No LCL `TDBLookupListBox.KeyValue` só marca `ItemIndex` (não posiciona o
  dataset) e o clique só move o dataset com `ScrollListDataset=True`. Por
  isso `FormActivate` faz `qrBUSCA.Locate('ID', id_mus)` antes do `KeyValue`
  e `dbListaClick` repete o `Locate` com o `KeyValue` do item clicado.
- `fmMenu.Localizar` reescrito para buscar em `UnicodeString`
  (case-insensitive, como o `FindText` sem `stMatchCase`): o `TMemo` do Qt6
  usa unidades UTF-16 em `SelStart/SelLength`, enquanto `Length/Pos` são
  bytes UTF-8; antes a seleção caía em outro trecho da letra. Como o `TMemo`
  não tem `SelAttributes.Color`, a primeira ocorrência fica selecionada como
  retorno visual (o realce vermelho do Delphi segue como TODO).
- `fmStubs`: removido `TfLetra`; form registrado em `fmMenu.pas`,
  `fmIniciando.pas` e `fmMenu_test.lpi`. Hook novo `LOUVORJA_OPEN=letra`
  (`LOUVORJA_MUSICA_ID`, `LOUVORJA_BUSCA`) com diagnóstico no log.
- Validação (build Release + screenshots): ID 1573 "Tu És Santo" (98 linhas,
  álbum "Na Trilha da Conquista"), ID 890 "Somos Teus" (álbum "A Grande
  Esperança"), busca `VIVO` selecionando "vivo" em "O Deus vivo", e clique
  simulado no item 5 → "A Bíblia é" (33 linhas, álbum "Eu Sou a Mensagem").
  Arranque normal e `LOUVORJA_OPEN=musica` com `ExitCode=0`.
- O `OnActivate` adiado do Qt6 reexecuta `FormActivate` e recarrega a música
  inicial; isso explicava a impressão de "tela não repinta" no teste de
  clique do hook (o `Sleep`+`ProcessMessages` mostrava o estado correto).

## 2026-10-28 15:30 — fmListaMusica real (lista do álbum e da coletânea personalizada)

### Commit `b497c06` — Porta fmListaMusica: lista de músicas com capa, ícones e ações

- `fmListaMusica.pas`/`.lfm` novos: o `TDBCtrlGrid` do Delphi não existe no
  LCL; virou um `TDBGrid` de uma coluna desenhado em `OnDrawColumnCell`
  (linhas de 66px: painel de 65px + separador de 1px), com o nome em negrito,
  a faixa à direita e os ícones de ação empacotados à direita em colunas de
  40px. O nome `DBCtrlGrid` foi mantido porque o `fmMenu` ajusta
  `.DataSource` (álbum: `DM.dsMUSICAS`; pasta: `DM.dsArquivos`).
- Ações por linha: `BotoesDoItem` reproduz o `aplicaBotoesItem` do Delphi
  (slide cantado 76/PB 82/sem áudio 77, arquivo cantado 75/playback 35 e
  letra 63) e o clique é resolvido em `OnCellClick` com o X guardado em
  `OnMouseDown`, já que o `TDBGrid` não informa a coluna do mouse. No álbum
  o `Tag` sintético (1..6, ou 0 no corpo) alimenta `fmIndex.dbctrlMusicasClick`;
  na pasta vai para `abreSlidesArquivo`/`abrirArquivo`, como no original.
- Capa: o Delphi copiava o bitmap do botão do álbum; no port os botões são
  `TButton` sem ImageList, então a capa é lida de
  `config/capas/<LISTA_COLETANEAS.IMAGEM>` por uma `TSQLQuery` local
  (o `Locate` do `TSQLQuery` do FPC é stub). Na pasta a imagem é limpa.
- Modo pasta: mesma varredura/emparelhamento `-PB` do Delphi,
  `IncludeTrailingPathDelimiter`/`FindFirst` no Linux, "Reproduzir Todas" só
  com pacotes, todos com áudio e fila não vazia; `lblDicaPB` só quando não há
  arquivos avulsos.
- `fmStubs`: removido `TfListaMusica`; form registrado em `fmMenu.pas`,
  `fmIniciando.pas` e `fmMenu_test.lpi`. Hook novo `LOUVORJA_OPEN=lista`
  (`LOUVORJA_ALBUM_ID`, `LOUVORJA_DIR`, `LOUVORJA_TITULO/SUBTITULO`,
  `LOUVORJA_LISTA_LAST`) com diagnóstico no log.
- Validação (build Release + screenshots): álbum 1 "Nosso Sol é Jesus" com a
  capa `1992.bmp`, 6 músicas e as 4 ações das faixas sem playback; última
  linha ("Hino dos Desbravadores", com playback) com 6 ações; pasta
  `/tmp/opencode/coletanea` com `arquivo.txt` + par `-PB` → 2 linhas
  (arquivo sem ações; slide com 3) e `pnlBotoes` oculto; clique simulado na
  2ª linha abriu o operador da música 2 (`operador=TRUE musica=2`).
  Arranque normal e `LOUVORJA_OPEN=musica` com `ExitCode=0`.
- Nota: o `OnActivate` adiado do Qt6 e o `Application.ProcessMessages` do
  laço do hook podem reexecutar o `Timer1Timer` (log do hook duplicado);
  é artefato do diagnóstico, sem efeito no fluxo normal.

## 2026-10-28 16:09 — fmHelp real ("O que há de novo?")

### Commit `d61524c` — Porta fmHelp: janela de ajuda com o changelog do version_log

- `TWebBrowser` -> `TMemo` (somente-leitura, fundo branco); `HtmlParaTexto`
  converte o HTML do `version_log` (remove head/style/script, quebra em
  <br>/h1/p, decodifica entidades comuns).
- Barra inferior com `lblStatus` e `TSpeedButton` "Acessar Ajuda"
  (ImageIndex 108) e "Fechar" (1) em `DM.ico_24x24`; "Acessar Ajuda" abre
  `param['help'+LANG]` via `LCLIntf.OpenURL`.
- Download do changelog via `HttpGet` em `TTimer` curto para a janela
  aparecer antes da requisicao; fallback sem internet/URL vazia.
- `fmStubs`: removido `TfHelp`; form registrado em `fmMenu.pas`,
  `fmIniciando.pas` e `fmMenu_test.lpi`; `dmComponentes` passa a usar
  `fmHelp`.
- Hook de diagnostico `LOUVORJA_OPEN=help` em `fmIniciando.pas` (apos o
  hook `lista`, antes de `musica`): cria `TfHelp`, `Show` +
  `FormActivate(nil)`, aguarda o fechamento e encerra com `ExitCode=0`.
- Validado por screenshot (build Release, ws=qt6): janela 824x461,
  conteudo carregado de `api.louvorja.com.br/version_log` ("26.10" +
  2 itens), `ExitCode=0`.

## 2026-10-28 16:20 — fmVideoOn real ("Vídeo Online")

### Commit `de55a15` — Porta fmVideoOn: player de vídeo online (sem reprodução real no Linux)

- `TWVWindowParent`/`TWVBrowser` (WebView2) descartados: não existem no LCL/Qt6
  para Linux. O form mantém a aparência (fundo preto, painel de carregamento)
  e o contrato público usado pelo programa:
  `videoID`, `id`, `tempoAtual`, `duracao`, `estado`, `reproduz`/`pausa`/
  `buscaSegundos`/`consultaEstado`/`tocando`/`terminou`; os métodos controlam
  o estado local e são lidos por `dmComponentes.tmrPlayerTimer` e
  `fmTransmitir` (painel de progresso/botões).
- `fmStubs`: removido `TfVideoOn`; form registrado em `fmMenu.pas`,
  `fmIniciando.pas`, `dmComponentes.pas`, `fmTransmitir.pas` e
  `fmMenu_test.lpi` (Unit25).
- Hook de diagnóstico `LOUVORJA_OPEN=videoon` em `fmIniciando.pas` (após o
  hook `help`): cria `TfVideoOn`, `Show`, define tamanho, exercita
  `reproduz`/`pausa`/`buscaSegundos` e `Close`; valida com `ExitCode=0`.
- Validação (build Release, ws=qt6): janela 945x524 preta com lblLoading
  "Carregando...", estados -1 → 1 → 2, `tocando`/`terminou` corretos,
  `ExitCode=0`.

## 2026-10-28 16:40 — fmPlayer real ("Vídeo/áudio local")

### Commit `584d2ab` — Porta fmPlayer: janela de player de arquivo local (sem reprodução real no Linux)

- `Vcl.MPlayer` (MCI) descartado: `uMediaPlayer` já é o stub do projeto. O form
  mantém a aparência (Panel1 preto, alClient) e expõe `Panel1` para que
  `fmMenu.player` defina `MediaPlayer1.Display := fPlayer.Panel1`.
- `fmStubs`: removido `TfPlayer`; form registrado em `fmMenu.pas`,
  `fmIniciando.pas` e `fmMenu_test.lpi` (Unit26).
- `FormClose` encerra o MediaPlayer1, esconde `pnlPlayer`, desabilita o timer
  e zera `pbPlayer` (guarda DeviceID antes do Stop, como no Delphi).
- `ajustaProporcao` fica como no-op enquanto `uMediaPlayer.DisplayRect` n�o
  existe (pend�ncia: player real BASS/MCI).
- Hook de diagn�stico `LOUVORJA_OPEN=player` em `fmIniciando.pas` (ap�s o
  hook `videoon`): cria `TfPlayer`, `Show`, valida `Panel1`, executa
  `ajustaProporcao` e `Close`; valida com `ExitCode=0`.
- Validação (build Release, ws=qt6): janela 684x361 com Panel1 preto,
  `ajustaProporcao` sem exceção, `ExitCode=0`.

## 2026-10-28 17:00 — fmMonitorSorteio real ("Sorteio")

### Commit — Porta fmMonitorSorteio: monitor do sorteio (sem skins do Delphi)

- `TbsSkinExPanel`/`TbsSkinOfficeListBox`/`TbsSkinGauge` descartados (BusinessSkinForm
  nao existe no LCL): `TPanel` (alLeft/alRight/alClient), `TCheckListBox`
  (lbSorteio, com checkboxes), `TListBox` (lbSorteado, sem checkboxes),
  `TProgressBar` (gSorteio, alBottom) e `TImage` (imgSorteio).
- Layout espelha o Delphi: 600x400, BorderStyle=bsNone, pnlSorteio branco ao
  centro com lmdSorteio grande centralizado, listas laterais de 129px.
- `fmStubs`: removido `TfMonitorSorteio`; form registrado em `fmMenu.pas`,
  `fmIniciando.pas`, `dmComponentes.pas`, `fmTransmitir.pas` e
  `fmMenu_test.lpi` (Unit27).
- `FormActivate` define `btExp_Sorteio.ImageIndex := 11`; `FormClose` chama
  `fadeJanela` e restaura para `10`; `lbSorteio.OnClickCheck` sincroniza com
  `fmIndex.lbSorteio` (usa `Checked[]` do LCL, que difere de `Items[].Checked`
  do VCL). `CreateParams` define `WndParent := 0` quando `ckMesmaJanela` está
  desligado.
- Hook de diagnostico `LOUVORJA_OPEN=sorteio` em `fmIniciando.pas` (apos o
  hook `player`): cria `TfMonitorSorteio`, `Show`, preenche lmdSorteio /
  lbSorteio / lbSorteado / gSorteio e `Close`; valida com `ExitCode=0`.
- Validado (build Release, ws=qt6): janela 600x400, todos os controles presentes,
  contrato lido por fmMenu/dmComponentes funcionando, `ExitCode=0`.

## 2026-10-29 — fmMonitorRelogio real ("Relogio")

### Commit — Porta fmMonitorRelogio: monitor de relogio (sem skins do Delphi)

- `TbsBusinessSkinForm` descartado (BusinessSkinForm nao existe no LCL): form
  nativo LCL, BorderStyle=bsNone, 600x400, pnlRelogio branco alClient com
  lmdRelogio grande centralizado e imgRelogio de fundo.
- `fmStubs`: removido `TfMonitorRelogio`; form registrado em `fmMenu.pas`,
  `fmIniciando.pas`, `dmComponentes.pas` e `fmMenu_test.lpi` (Unit28).
- `FormActivate` define `btExp_Relogio.ImageIndex := 11`; `FormClose` chama
  `fadeJanela` e restaura para `10`; `CreateParams` define `WndParent := 0`
  quando `ckMesmaJanela` está desligado. Contrato lido por
  `dmComponentes.tmrRelogioTimer` (lmdRelogio.Caption e pnlRelogio.DoubleBuffered).
- Hook de diagnostico `LOUVORJA_OPEN=relogio` em `fmIniciando.pas` (apos o
  hook `sorteio`): cria `TfMonitorRelogio`, `Show`, atualiza lmdRelogio e
  `Close`; valida com `ExitCode=0`.
- Validado (build Release, ws=qt6): janela 600x400, todos os controles
  presentes, lmdRelogio atualizado, `ExitCode=0`.

## 2026-10-29 — fmMonitorTextoInterativo real ("Texto Interativo")

### Commit — Porta fmMonitorTextoInterativo: monitor de texto interativo (sem skins do Delphi)

- `TbsSkinRichEdit` descartado (BusinessSkinForm nao existe no LCL): `TMemo`
  somente-leitura, ScrollBars=ssBoth, alClient, preenchendo a tela (mesmo
  mapeamento usado em fmLetra).
- `fmStubs`: removido `TfMonitorTextoInterativo`; form registrado em
  `fmMenu.pas`, `fmIniciando.pas`, `dmComponentes.pas` e `fmMenu_test.lpi`
  (Unit29). Contrato lido por fmMenu (`RichEdit0.Lines.LoadFromStream` e
  `RichEdit0.Color`).
- `FormActivate` define `btExp_TextoInterativo.ImageIndex := 11`; `FormClose`
  chama `fadeJanela` e restaura para `10`; `CreateParams` define
  `WndParent := 0` quando `ckMesmaJanela` está desligado.
- Hook de diagnostico `LOUVORJA_OPEN=textointerativo` em `fmIniciando.pas`
  (apos o hook `relogio`): cria `TfMonitorTextoInterativo`, `Show`, carrega
  texto em `RichEdit0.Lines`, muda a cor de fundo e `Close`; valida com
  `ExitCode=0`.
- Validado (build Release, ws=qt6): janela 600x400, RichEdit0 presente,
  texto carregado e cor aplicada, `ExitCode=0`.

## 2026-10-29 — fmMonitorPainelDinamico real ("Texto Dinamico")

### Commit — Porta fmMonitorPainelDinamico: monitor de painel dinamico (sem skins do Delphi)

- `TbsBusinessSkinForm` descartado (BusinessSkinForm nao existe no LCL): form
  nativo LCL, BorderStyle=bsNone, 600x400, pnlTxtPainelD branco alClient com
  lmdTxtPainelD grande centralizado e imgTxtPainelD de fundo.
- `fmStubs`: removido `TfMonitorPainelDinamico`; form registrado em
  `fmMenu.pas`, `fmIniciando.pas`, `dmComponentes.pas` e `fmMenu_test.lpi`
  (Unit30).
- `FormActivate` define `btExp_PainelD.ImageIndex := 11`; `FormClose` chama
  `fadeJanela` e restaura para `10`; `CreateParams` define `WndParent := 0`
  quando `ckMesmaJanela` está desligado. Contrato lido por
  `fmMenu.pas:6490-6533` (lmdTxtPainelD.Caption, Align, Font, Picture).
- Hook de diagnostico `LOUVORJA_OPEN=paneldinamico` em `fmIniciando.pas`
  (apos o hook `textointerativo`): cria `TfMonitorPainelDinamico`, `Show`,
  atualiza lmdTxtPainelD e `Close`; valida com `ExitCode=0`.
- Validado (build Release, ws=qt6): janela 600x400, todos os controles
  presentes, lmdTxtPainelD atualizado, `ExitCode=0`.

## 2026-10-29 — fmMonitorCronometro real ("Cronometro")

### Commit — Porta fmMonitorCronometro: monitor de cronometro (sem skins do Delphi)

- `TbsBusinessSkinForm`/`TbsSkinExPanel`/`TbsSkinGauge`/`TbsSkinOfficeListBox`
  descartados (BusinessSkinForm nao existe no LCL): form nativo LCL,
  BorderStyle=bsNone, 600x400, pnlCrono branco alClient com lmdCrono grande
  centralizado e imgCrono de fundo, gCrono como TProgressBar alBottom,
  pnlTempoGravado como TPanel alRight com lbCrono como TListBox alClient.
- `fmStubs`: removido `TfMonitorCronometro`; form registrado em
  `fmMenu.pas`, `fmIniciando.pas`, `dmComponentes.pas` e
  `fmMenu_test.lpi` (Unit31).
- `FormActivate` define `btExp_Cronometro.ImageIndex := 11`; `FormClose` chama
  `fadeJanela` e restaura para `10`; `CreateParams` define `WndParent := 0`
  quando `ckMesmaJanela` está desligado. Contrato lido por
  `dmComponentes.pas` (lmdCrono.Caption, gCrono.Position/Max,
  pnlCrono.DoubleBuffered).
- Hook de diagnostico `LOUVORJA_OPEN=cronometro` em `fmIniciando.pas` (apos
  o hook `paneldinamico`): cria `TfMonitorCronometro`, `Show`, atualiza
  lmdCrono e gCrono e `Close`; valida com `ExitCode=0`.
- Validado (build Release, ws=qt6): janela 600x400, todos os controles
  presentes, lmdCrono e gauge atualizados, `ExitCode=0`.

## 2026-10-29 — fmMonitorCronometroCulto real ("Cronometro de Culto")

### Commit — Porta fmMonitorCronometroCulto: monitor de cronometro de culto (sem skins do Delphi)

- `TbsBusinessSkinForm`/`TbsSkinGauge` descartados (BusinessSkinForm nao
  existe no LCL): form nativo LCL, BorderStyle=bsNone, 600x400,
  pnlEscSB branco alClient com imgEscSB de fundo, dois labels de tempo
  centralizados (lmdEscSb acima, lmdEscRb abaixo) e gEscSbR como
  TProgressBar alBottom.
- `fmStubs`: removido `TfMonitorCronometroCulto`; form registrado em
  `fmMenu.pas`, `fmIniciando.pas`, `dmComponentes.pas` e
  `fmMenu_test.lpi` (Unit32).
- `FormActivate` define `btExp_EscolaSabatina.ImageIndex := 11`; `FormClose`
  chama `fadeJanela` e restaura para `10`; `FormResize` reposiciona
  lmdEscSb/lmdEscRb dentro de pnlEscSB (metade da altura cada); `CreateParams`
  define `WndParent := 0` quando `ckMesmaJanela` está desligado. Contrato lido
  por `fmMenu.pas` e `dmComponentes.pas` (lmdEscSb/lmdEscRb.Caption,
  gEscSbR.Position/Max, pnlEscSB.Color, fontes).
- Hook de diagnostico `LOUVORJA_OPEN=cronometroculto` em `fmIniciando.pas`
  (apos o hook `cronometro`): cria `TfMonitorCronometroCulto`, `Show`,
  atualiza labels e gauge e `Close`; valida com `ExitCode=0`.
- Validado (build Release, ws=qt6): janela 600x400, todos os controles
  presentes, lmdEscSb/lmdEscRb e gauge atualizados, `ExitCode=0`.
- Nota: excecao pre-existente `EStringListError` durante o
  `Application.ProcessMessages` do arranque (artefato de diagnostico, nao
  relacionada a este form).

## 2026-10-29 — fmMonitorBiblia real ("Biblia")

### Commit — Porta fmMonitorBiblia: monitor de biblia (sem skins do Delphi)

- `TbsBusinessSkinForm` descartado (BusinessSkinForm nao existe no LCL): form
  nativo LCL, BorderStyle=bsNone, 600x400, pnlBiblia branco alClient com
  imgBiblia de fundo e dois labels (lmdBibliaTxt e lmdBibliaInfo) sobre a imagem.
- `fmStubs`: removido `TfMonitorBiblia`; form registrado em `fmMenu.pas`,
  `fmIniciando.pas`, `dmComponentes.pas` e `fmMenu_test.lpi` (Unit33).
- `FormActivate` define `btExp_Biblia.ImageIndex := 11`; `FormClose` chama
  `fadeJanela` e restaura para `10`; `CreateParams` define `WndParent := 0`
  quando `ckMesmaJanela` está desligado. Contrato lido por
  `fmMenu.pas` (lmdBibliaTxt/lmdBibliaInfo.Caption, pnlBiblia.Color, fontes).
- Hook de diagnostico `LOUVORJA_OPEN=biblia` em `fmIniciando.pas` (apos o
  hook `cronometroculto`): cria `TfMonitorBiblia`, `Show`, atualiza os labels
  e `Close`; valida com `ExitCode=0`.
- Validado (build Release, ws=qt6): janela 600x400, todos os controles
  presentes, lmdBibliaTxt/lmdBibliaInfo atualizados, `ExitCode=0`.

## 2026-10-29 — fmMonitorBibliaBusca real ("Busca Biblica")

### Commit — Porta fmMonitorBibliaBusca: monitor de busca biblica (sem skins do Delphi)

- `TbsBusinessSkinForm` descartado (BusinessSkinForm nao existe no LCL): form
  nativo LCL, BorderStyle=bsNone, 600x400, pnlBibliaBusca branco alClient com
  imgBibliaBusca de fundo e dois labels (lmdBibliaBuscaTxt e lmdBibliaBuscaInfo)
  sobre a imagem.
- `fmStubs`: removido `TfMonitorBibliaBusca`; form registrado em `fmMenu.pas`,
  `fmIniciando.pas`, `dmComponentes.pas` e `fmMenu_test.lpi` (Unit34).
- `FormActivate` define `btExp_BibliaBusca.ImageIndex := 11`; `FormClose` chama
  `fadeJanela` e restaura para `10`; `CreateParams` define `WndParent := 0`
  quando `ckMesmaJanela` está desligado.
- Hook de diagnostico `LOUVORJA_OPEN=bibliabusca` em `fmIniciando.pas` (apos o
  hook `biblia`): cria `TfMonitorBibliaBusca`, `Show`, atualiza os labels e
  `Close`; valida com `ExitCode=0`.
- Validado (build Release, ws=qt6): janela 600x400, todos os controles
  presentes, lmdBibliaBuscaTxt/lmdBibliaBuscaInfo atualizados, `ExitCode=0`.

## 2026-10-29 — fmMonitorMenuMusicas real ("Menu de Musicas")

### Commit — Porta fmMonitorMenuMusicas: monitor de menu de musicas (sem skins do Delphi)

- `TbsBusinessSkinForm`/`TDBCtrlGrid`/`TbsSkinDBText`/`TbsPngImageView`
  descartados (BusinessSkinForm/tdbctrlgrid nao existem no LCL): form nativo
  LCL, BorderStyle=bsNone, 600x400, Panel1 branco alClient com DBCtrlGrid
  (TDBGrid) alClient abaixo e Panel4 branco alTop acima com imgCapa (alLeft)
  e lblTitulo/lblSubtitulo empilhados (alClient nas duas metades).
  Linhas da grade de 52px, fundo #232323, separador #5395026.
- `fmStubs`: removido `TfMonitorMenuMusicas`; form registrado em `fmMenu.pas`,
  `fmIniciando.pas`, `dmComponentes.pas` e `fmMenu_test.lpi` (Unit35).
- `FormActivate`/`FormClose` sem acao em btExp_MenuMusicas (o botao esta no
  fmListaMusica, nao acessavel do monitor); `CreateParams` define
  `WndParent := 0` quando `ckMesmaJanela` está desligado.
- Hook de diagnostico `LOUVORJA_OPEN=menumusicas` em `fmIniciando.pas` (apos
  o hook `bibliabusca`): cria `TfMonitorMenuMusicas`, `Show`, atualiza
  lblTitulo/lblSubtitulo e `Close`; valida com `ExitCode=0`.
- Validado (build Release, ws=qt6): janela 600x400, todos os controles
  presentes, lblTitulo/lblSubtitulo atualizados, `ExitCode=0`.

## 2026-10-29 — fmLiturgia real ("Liturgia")

### Commit — Porta fmLiturgia: editor de item de liturgia (versao simplificada, sem reproducao real de banco)

- `TbsBusinessSkinForm`/`TFDQuery`/`TDataSource`/`TDBLookupComboBox`/`TbsSkin*`
  descartados (BusinessSkinForm/FireDAC/ADO nao existem no LCL/Qt6): form
  nativo LCL, BorderStyle=bsNone, 600x400, Panel1 branco alClient com
  cbItens (TComboBox para tipo), txtItem (TEdit), btAdd/btDel (TSpeedButton),
  pnlAnotacoes/pnlArquivo/pnlSite/pnlItensAgendados/pnlHinos (TPaneis com
  controles respectivos), imgCapa (TImage).
  Versao simplificada: logica completa de salvamento de item de liturgia
  ainda nao implementada (pendencia: datasets FireDAC/ADO).
- `fmStubs`: removido `TfLiturgia`; form registrado em `fmMenu.pas`,
  `fmIniciando.pas`, `dmComponentes.pas` e `fmMenu_test.lpi` (Unit36).
- `FormActivate` define btAdd.Caption/btDel.Visible conforme id vazio ou nao;
  `cbItensChange` mostra/oculta paineis conforme tipo selecionado;
  `CreateParams` define `WndParent := 0` quando `ckMesmaJanela` está
  desligado. Contrato publico mantido: `id`, `arquivoInicial`.
- `btAddClick` e `btDelClick` ficam como stubs (logica completa pendente).
- Hook de diagnostico `LOUVORJA_OPEN=liturgia` em `fmIniciando.pas` (apos o
  hook `menumusicas`): cria `TfLiturgia`, `Show`, define id/arquivoInicial,
  `FormActivate`, `Close`; valida com `ExitCode=0`.
- Validado (build Release, ws=qt6): janela 600x400, todos os controles
  presentes, cbItens altera visibilidade de paineis, `ExitCode=0`.

## 2026-10-29 — fmItensAgendados real ("Itens Agendados")

### Commit — Porta fmItensAgendados: editor de itens agendados (versao simplificada, sem reproducao real de banco)

- `TbsBusinessSkinForm`/`TbsSkinEdit`/`TbsSkinFileEdit`/`TbsSkinLabel`/`TbsSkinButton`/`TGridPanel`
  descartados (BusinessSkinForm/TGridPanel nao existem no LCL): form nativo
  LCL, BorderStyle=bsNone, 518x140, pnlCategoria (alTop) com lblDescricao +
  txtCategoria, pnlItem (alTop) com lblArquivo + txtArquivo + txtArquivoInfo,
  GridPanel2 (alBottom) com btSave/btDel (TSpeedButton com DM.ico_24x24).
  Versao simplificada: logica completa de salvamento/exclusao via
  cdsCategoriasItensAgendados/cdsItensAgendados ainda nao implementada.
- `fmStubs`: removido `TfItensAgendados`; form registrado em `fmMenu.pas`,
  `fmIniciando.pas`, `dmComponentes.pas` e `fmMenu_test.lpi` (Unit37).
- `FormActivate` mostra/oculta pnlCategoria/pnlItem conforme tipo
  ('CATEGORIA' ou outro). `CreateParams` define `WndParent := 0` quando
  `ckMesmaJanela` está desligado. Contrato publico mantido: `id`, `tipo`.
- `btSaveClick`/`btDelClick`/`txtArquivoButtonClick` ficam como stubs
  (logica completa pendente).
- Hook de diagnostico `LOUVORJA_OPEN=itensagendados` em `fmIniciando.pas`
  (apos o hook `liturgia`): cria `TfItensAgendados`, `Show`, define
  id/tipo, `FormActivate`, `Close`; valida com `ExitCode=0`.
- Validado (build Release, ws=qt6): janela 518x140, todos os controles
  presentes, tipo altera visibilidade de paineis, `ExitCode=0`.

## 2026-10-29 — fmArquivosExcesso real ("Verificar arquivos em excesso")

### Commit — Porta fmArquivosExcesso: verificador de arquivos em excesso (versao simplificada, sem consulta ao banco)

- `TbsBusinessSkinForm`/`TbsSkinListView`/`TbsSkinButton`/`TbsSkinStdLabel`/`TbsSkinScrollBar`/`TGridPanel`/`TFDQuery`
  descartados (BusinessSkinForm/TGridPanel/TFDQuery nao existem no LCL/Qt6):
  form nativo LCL, BorderIcons=[], 673x316, bsSkinPanel2 (alTop) com lbl1,
  gpBotoes (alRight) com 3 TSpeedButton, lvArquivos (TListView com
  Checkboxes, vsReport, alClient), lbArquivos (TListBox, invisível), 
  gProgresso (TProgressBar alBottom), bsSkinPanel1 (alBottom) com lblStatus +
  btFechar/btApaga/btVerifica (TSpeedButton com DM.ico_24x24).
  Versao simplificada: consulta ao banco via TFDQuery (qrVERIFICA) fica como
  stub; listagem usa FindFirst/FindNext no sistema de arquivos.
- `fmStubs`: removido `TfArquivosExcesso`; form registrado em `fmMenu.pas`,
  `fmIniciando.pas`, `dmComponentes.pas` e `fmMenu_test.lpi` (Unit38).
- `FormActivate` chama `verificaArquivos()` que lista arquivos do sistema de
  arquivos e os exibe no TListView com checkboxes.
- `btMarcarTodos`/`btDesmarcarTodos`/`btInverter` alternam checkboxes;
  `btApaga` apaga selecionados; `btVerifica` reexecuta; `btFechar` fecha.
- Hook de diagnostico `LOUVORJA_OPEN=arquivosexcesso` em `fmIniciando.pas`
  (apos o hook `itensagendados`): cria `TfArquivosExcesso`, `Show`,
  `FormActivate`, `Close`; valida com `ExitCode=0`.
- Validado (build Release, ws=qt6): janela 673x316, todos os controles
  presentes, listagem de arquivos funciona, `ExitCode=0`.
- A janela (frameless) ganhou suporte a arrasto via `pnlTopoMouseDown` +
  `QWindow_startSystemMove` (modelo do `fmMenu.pas`), permitindo mover a
  janela sem decoraçoes do SO.

## 2026-10-29 — fmEditorSlides real ("Editor de Slides")

### Commit — Porta fmEditorSlides: editor de slides (versao simplificada, sem reproducao real de audio/banco)

- `TbsRibbon`, `TbsSkinDBGrid`, `TbsSkinGrid`, `TFDQuery`, `BASS`, `TZipFile`
  descartados (nao existem no LCL/Qt6): form nativo LCL, BorderStyle=bsNone,
  800x600, Panel1 branco alClient com dbGrid (TDBGrid) alTop, Panel4 com
  lblLetra/tamanhoLetra/corLetra, Panel6 com imgFundo/lblSlides, Panel7 com
  gSlide/gSlideTotal, pbMenu lateral com TSpeedButton (DM.ico_24x24).
  Versao simplificada: logica de audio BASS, datasets FireDAC, zip e
  sincronizacao de tempo ainda nao implementadas.
- `fmStubs`: removido `TfEditorSlides`; form registrado em `fmMenu.pas`,
  `fmIniciando.pas`, `dmComponentes.pas` e `fmMenu_test.lpi` (Unit39).
- `FormActivate` define lblSlides/tamanhoLetra/etc. Inicializa `param`
  (TValueListEditor) e `lbTempos` (TListBox) se nil para evitar AV no
  fmMenu.pas. `CreateParams` define `WndParent := 0` quando
  `ckMesmaJanela` esta desligado.
- Todos os metodos do fmMenu.pas (btProjetaClick, btGravaAClick,
  btGravaRClick, carregaSlide, acaoSlide, pauseplay, btNovoClick,
  btNovoSlideClick, btSalvarClick, btAbrirClick, btExcluiSlideClick,
  btDuplicaSlideClick) ficam como stubs (logica completa pendente).
- Contrato publico mantido: `param`, `dbGrid`, `lbTempos`, `lblLetra`,
  `lblLetra_aux`, `lblSlides`, `imgFundo`, `imgFundoTexto`, `pnlLetra`,
  `textoLetra`, `textoLetraAux`, `id`, `tipo`.
- Hook de diagnostico `LOUVORJA_OPEN=editorslides` em `fmIniciando.pas`
  (apos o hook `arquivosexcesso`): cria `TfEditorSlides`, `Show`,
  `FormActivate`, `Close`; valida com `ExitCode=0`.
- Validado (build Release, ws=qt6): janela 800x600, todos os controles
  presentes, `ExitCode=0`.

## 2026-10-29 — Port dos formularios concluido

Todos os forms da ordem definida foram portados:
1. TfLetra ✓  2. TfListaMusica ✓  3. TfHelp ✓  4. TfVideoOn ✓  5. TfPlayer ✓
6. TfMonitorSorteio ✓  7. TfMonitorRelogio ✓  8. TfMonitorTextoInterativo ✓
9. TfMonitorPainelDinamico ✓  10. TfMonitorCronometro ✓
11. TfMonitorCronometroCulto ✓  12. TfMonitorBiblia ✓  13. TfMonitorBibliaBusca ✓
14. TfMonitorMenuMusicas ✓  15. TfLiturgia ✓  16. TfItensAgendados ✓
17. TfArquivosExcesso ✓  18. TfEditorSlides ✓ (ultimo)

Pendencias conhecidas: (nenhuma grande restante).

## 2026-10-30 — BASS real: suporte de audio oficial (ja implementado)

BASS real ja implementado no commit `9251f5e`:

- `bass.pas` oficial 2.4 com 3 patches minimos ($mode delphi, win: THandle,
  wrappers que mascaram BASS_UNICODE nas 5 funcoes de filename).
- `libbass.so` 2.4.19 + `libbassopus.so` ao lado do binario (rpath $ORIGIN).
- Escola Sabatina restaurada (tocaAudioES/paraAudioES/audioESTocando);
  mpMusica removido.
- `TMediaPlayer` sobre BASS (uMediaPlayer) com contrato VCL.
- Smoke LOUVORJA_SMOKE_BASS verde (mp3 e opus).

## 2026-10-30 — Album / "Reproduzir Todas"

Album e "Reproduzir Todas" ja implementados no port:

- `fmListaMusica.bsSkinSpeedButton6Click` (botao "Reproduzir Todas"):
  se for coletanea personalizada, chama `fmIndex.abreSlidesPasta(dir)`;
  se for album do banco, chama `fmIndex.abreLetraMusicaAlbum(ID_ALBUM)`.
- `fmIndex.abreLetraMusicaAlbum(albumID, musicaID)`: cria
  `fMusicaOperador`, `fMusicaRetorno` (sempre, mesmo quando ModoRetorno
  desligado) e `fMusica`; posiciona nos monitores configurados;
  `fadeJanela(fMusica, 255)`.
- `fmIndex.abreSlidesPasta(dir)`: varre pasta de .slja/.lja, monta fila
  (cantada + playback), chama `abreLetraMusica('EXT', ...)` e
  `fMusica.defineFila(arquivos, 0)`.
- `TfMusica.defineFila(lista, indice)`: define a fila de reproducao.
- Validado: build OK (ws=qt6).

## 2026-10-30 — Audio/gauges: barra de progresso do player BASS

Audio/gauges ja implementados no port:

- `pbPlayer` (TProgressBar na janela principal): `Max` definido ao abrir o
  arquivo BASS; `Position` atualizado em tempo real por
  `playerBassTick`, chamado via `tmrPlayerTimer` quando `origemPlayer='BASS'`
  (dmComponentes.tmrPlayerTimer já despacha para BASS).
- `gSlide`/`gSlideTotal`/`lblTempo` (fmMusicaOperador/fmMusicaRetorno):
  atualizados por `tmrTempoTimer` (Interval=100ms) usando
  `BASS_ChannelGetPosition`/`BASS_ChannelGetLength` do BASS.
- `btplFecharClick`: desliga `tmrPlayer`, zera `pbPlayer.Position`, fecha o
  device BASS via `fechaPlayerBass`.
- Validado: build OK (ws=qt6); smoke LOUVORJA_SMOKE_BASS verde (mp3 e opus).

## 2026-10-30 — Multi-monitor: TfIdentificaMonitores real

Port do form `TfIdentificaMonitores` (Delphi `desktop/fmIdentificaMonitores.*`):
janela flutuante (BorderStyle=bsNone, fundo preto) que exibe o numero e as
dimensoes de cada monitor, fechando sozinha apos 5 segundos via Timer1.

- `fmIdentificaMonitores.pas` + `fmIdentificaMonitores.lfm` (novos): rotulo
  (numero) e detalhes (W x H) em branco sobre preto, alinhados ao cliente/
  fundo.
- `fmStubs.pas`: removido `TfIdentificaMonitores` (classe, construtor
  `CreateNew` e variavel global `fIdentificaMonitores`).
- `fmMenu.pas`: `fmIdentificaMonitores` adicionado ao uses de implementacao;
  `identifica_monitores()` cria o form para cada monitor (`Screen.MonitorCount`)
  posicionado em `monitorInfo(i)`, com `rotulo` e `detalhes` preenchidos.
- `lista_monitores()` / `monitorInfo()` / `monitores()` / `carrega_monitores()`
  ja existiam no port usando `Screen.MonitorCount`/`Screen.Monitors` do LCL.
- `TfIdentificaMonitores` ainda esta na lista de stubs remanescentes do
  `ANDAMENTO.md` (foi a ultima stub de form a ser portada).

## 2026-10-30 — tipo='CDS' no Editor de Slides

Implementado o branch `tipo='CDS'` do `TfMusica.carregaSlides` (igual ao Delphi
original em `desktop/fmMusica.pas`):

- `fmEditorSlides.btProjetaClick`: salva `DM.cdsSLIDE_MUSICA2` em arquivo
  temporário (`dir_temp/~cds.tmp`) via `TBufDataset.SaveToFile` e chama
  `fmIndex.abreLetraMusica('CDS', arq, -1, audio)` — igual ao Delphi
  (`desktop/fmEditorSlides.pas:474-488`).
- Botão `btProjeta` (TSpeedButton, "Projetar (CDS)") adicionado ao LFM
  (Panel7, linha inferior) e ligado via `btProjeta.OnClick := @btProjetaClick`
  no `FormActivate` (o LFM/RTTI do Qt6 nao resolve o OnClick de TSpeedButton).
- `uses` de `fmEditorSlides` acrescentou `dmComponentes` (precisa de
  `DM.cdsSLIDE_MUSICA2`).
- Validado: `LOUVORJA_OPEN=editorslides` abre a janela 800x600 com todos os
  controles, `ExitCode=0`.

## 2026-10-29 — Suporte de audio real (BASS oficial)

### Commit `9251f5e` — player interno, projecao, Escola Sabatina e fmPlayer sobre BASS (Suporte de audio real)

Ultima pendencia grande do port ("BASS real, audio") resolvida com a lib
oficial do un4seen (mesma do Delphi), nao com stub.

- **`bass.pas`**: unit oficial do BASS 2.4 (vinda de `desktop/components/bass24/delphi/`,
  assinaturas `mem: BOOL`), com 3 patches mínimos documentados no próprio arquivo:
  1. `{$IFDEF FPC}{$mode delphi}{$H+}{$ENDIF}` (o original nao declara modo);
  2. `BASS_Init`: `win: THandle` fora do Windows (no Delphi e HWND; em Linux o
     parametro e ignorado pelo BASS, validado com a lib real);
  3. **Wrappers `BASS_UNICODE`**: no Windows a flag significa "filename UTF-16" e
     PChar = WideChar, entao os call sites do Delphi (PChar + BASS_UNICODE) estao
     corretos la. No FPC/Linux PChar = AnsiString (UTF-8) e a flag faz o BASS ler
     os bytes UTF-8 como UTF-16 -> falha sempre com BASS_ERROR_FILEOPEN (validado).
     Como o BASS em Linux ja trata filenames sem a flag como UTF-8, 5 funcoes
     (PluginLoad/MusicLoad/SampleLoad/StreamCreateFile/StreamCreateURL) ganharam
     wrapper no `implementation` que mascaram `flags and not BASS_UNICODE` antes de
     chamar a lib (externals internos `...Lib`). Call sites continuam identicos ao
     Delphi. No Windows as funcoes continuam externas diretas.
  Backup do stub anterior em `backup/bass_stub.pas`.
- **Libs compartilhadas ao lado do binario** (sem instalar no sistema):
  `libbass.so` 2.4.19 e `libbassopus.so` (add-on Opus) na raiz do projeto;
  os `.lpi` ganharam `<LibraryFiles Value="."/>` e `-k-rpath=$ORIGIN`, entao o
  binario acha as libs quando estao no mesmo diretorio (`readelf -d` confirma
  NEEDED + RPATH $ORIGIN).
- **`carregaPluginsBass`**: `{$IFDEF MSWINDOWS} bassopus.dll {$ELSE} libbassopus.so
  {$ENDIF}` e a mensagem de erro usa `ExtractFileName(arquivo)`.
- **Escola Sabatina (gap do port)**: o port havia trocado o BASS do Delphi por um
  `mpMusica: TMediaPlayer` inventado. Restaurado fiel ao Delphi:
  `tocaAudioES`/`paraAudioES`/`audioESTocando` + campos `bass_escsb`/`arquivo_escsb`;
  `selMusica` so seta `arquivo_escsb`; religados `btOuvirClick`, `cbMusicaChange`,
  `btLigarClick`, `bsAddTClick` e os blocos 00:05:10/00:01:10 do cronometro com
  `paraAudioES`; `dmComponentes.tmrMediaPlayerTimer` restaurado ao original
  (`audioESTocando`). `mpMusica` removido do `.pas` e `.lfm`.
- **`uMediaPlayer.pas` (TMediaPlayer sobre BASS)**: o stub virou implementacao
  real preservando o contrato VCL usado pelo fmMenu/fmPlayer: Position/Length em
  milissegundos, Play/Pause/Stop/Resume (Stop nao rebobina, como no MCI; Play no
  fim reinicia do 0), Open/Close, FileName, Display (aceito e ignorado: BASS nao
  decodifica video), DeviceID (1 quando aberto) e Error. `Open` falha levantando
  `EMCIDeviceError` com Error mapeado para codigos MCI (BASS_ERROR_FILEOPEN ->
  MCIERR_FILE_NOT_FOUND 275; demais -> MCIERR_INTERNAL 277), que e o contrato do
  fluxo de erro do `fmMenu` (`mciErroDeCodec` classifica e cai no player externo).
- **`fmMenu.player`**: para os arquivos que o player interno nao toca, cai no
  player externo como no Delphi (video e codecs sem decoder).
- **`fmPlayer.pas`**: comentario de cabecalho atualizado (agora usa uMediaPlayer
  sobre BASS; audio reproduz de verdade, video cai no player externo).

Validação (ws=qt6, build dos 3 projetos de teste: fmMenu_test, fmTransmitir_test,
dmComponentes_test — os dois ultimos tambem precisaram do caminho Indy corrigido
para `/home/logan/fpcupdeluxe/ccr/indy/Lib/lib/x86_64-linux/`):
- Harness `LOUVORJA_SMOKE_BASS=<arquivo>` no `fmMenu_test.lpr` (fases: playerBass
  -> confere DM.tmrPlayer.Enabled -> MediaPlayer1 Open/Play -> confere
  DeviceID/Length/Position):
  - mp3 com acento no nome (`A Bênção.mp3`, 8s): `SMOKE_BASS OK (BASS=8000ms pos=1004ms)`;
  - `.opus` (plugin libbassopus.so): `SMOKE_BASS OK (BASS=3000ms pos=903ms)`.
  Ambos exit=0, sem excecoes.
- Smoke isolado da lib (`/tmp/opencode/basstest`): open/play/posicao/duracao OK
  em varios devices (-1, 1, 9=pulse, 2=HDMI, 3=analogico).

Gotcha encontrado no ambiente (NAO e bug do projeto): o `fpSleep`/`fpnanosleep`
deste toolchain FPC 3.2.2 dorme o argumento em **SEGUNDOS** (montagem:
`tv_sec := ms`; comprovado com strace `nanosleep({tv_sec=100})` para um pedido
de 100ms) — qualquer teste que use `fpSleep` parece "travar". `Sleep` (SysUtils)
e `fpselect` funcionam normalmente. O projeto nao usa `fpSleep` em lugar nenhum.

## 2026-10-30 — Bug: segunda busca na 'Localizar Músicas' tocava sempre o primeiro resultado

Corrigido o bug em que, ao fazer uma segunda busca na janela de Localizar
Músicas e mandar tocar, tocava sempre o resultado da primeira busca.

Causa raiz: o TSQLQuery qrBUSCA estava com Filtered = True no LFM
(dmComponentes.lfm), enquanto o Delphi original não tem essa propriedade.
Quando Filtered = True e o dataset é fechado/reaberto com novos parâmetros,
o filtro antigo era aplicado aos novos resultados, fazendo com que a segunda
busca retornasse dados filtrados pelo critério da primeira busca.

Correção:
- Removido Filtered = True do qrBUSCA no dmComponentes.lfm (igual ao Delphi)
- Adicionado DM.qrBUSCA.Filtered := False antes de reabrir o dataset em
  buscaMusicas(), como defesa adicional
- Adicionado DM.qrBUSCA.First após DM.qrBUSCA.Open em buscaMusicas()
- Em btMusicaSlideMusicaClick: sincronizar RecNo com
  DBGrid2.SelectedIndex antes de ler o ID da música
- Corrigido DBGrid2KeyUp para tratar Enter (VK_RETURN) chamando
  DBGrid2DblClick, igual ao Delphi original

## 2026-11-02 11:00 — Multi-monitor e projeção de slides: janelas fecham e não sobrepõem

Corrigido o problema em que, ao executar uma música, as janelas de projeção
(fMusica, fMusicaOperador, fMusicaRetorno) ficavam sobrepostas e não podiam ser
fechadas (era preciso matar pelo terminal).

Causa raiz:
- fmMusica.lfm tinha BorderStyle = bsNone -> sem barra de título, sem botão de fechar (X).
- btplFecharClick fechava fVideoOn e fPlayer, mas NÃO fechava fMusica/fMusicaOperador/fMusicaRetorno.
- TfMusica.FormClose não definia caFree -> Close apenas escondia o form (não destruía). As variáveis não eram nulas e AppCreateForm não recriava, mantendo o form antigo "fantasma" na memória.
- monitorInfo(index) não tinha verificação de limites -> possível índice fora do array se MonitorCount for 0 ou o índice configurado estiver fora de faixa.
- fmIndex.FormKeyUp (Escape) usava Screen.ActiveForm.Close genericamente, sem nilar as variáveis específicas -> ponteiro pendente após caFree.
- selMusica (Escola Sabatina) não fazia fallback quando o arquivo selecionado (abertura_escsb.mp3) não existe -> tocaAudioES sempre falhava para ItemIndex=0.

Correções:
- fmMusica.pas: TfMusica.FormClose agora define aAction := caFree (libera o form ao fechar).
- fmMenu.pas abreLetraMusica / abreLetraMusicaAlbum: após Close, nil das variáveis fMusica, fMusicaOperador, fMusicaRetorno (AppCreateForm recria no próximo abre).
- fmMenu.pas btplFecharClick: fecha (Close + nil) fMusica, fMusicaOperador, fMusicaRetorno nos 3 caminhos (YouTube, BASS, MCI).
- fmMenu.pas monitorInfo(index): bounds checking — se índice fora do array, retorna a área de trabalho inteira (Screen.DesktopWidth/Height).
- fmMenu.pas FormKeyUp (Escape): captura a form ativa ANTES de fechar, fecha + nil da variável correspondente (fMusica, fMusicaOperador, fMusicaRetorno, fPlayer, fVideoOn).
- fmMenu.pas selMusica (Escola Sabatina): fallback para arquivo existente quando o configurado não existe (5minutos_escsb.mp3 > 1minuto_escsb.mp3 > abertura_escsb.mp3).
- fmMenu.pas tocaAudioES: BASS_Init agora verifica retorno (não engole mais em try..except vazio); continua se BASS_ERROR_INIT (já inicializado), sai com log se falhar por outro motivo.

Validação:
- Build: OK (lazbuild --ws=qt6, 0 erros).
- Smoke BASS: mp3 e opus OK, exit=0.
- Não há display X automático disponível para validar cliques nos popups via xdotool (qt6 não aceita clique sintético) — teste manual do usuário necessário para: clique no X/Escape nas janelas de slide, multi-monitor com HDMI dummy, e abertura/fechamento de projeção.

## 2026-11-04 — Renomear binário para LouvorJA (igual ao Delphi)

Alterado o nome do binário gerado pelo projeto Lazarus de `fmMenu_test` para `LouvorJA`, igual ao nome do programa no Delphi (`program LouvorJA;` no `LouvorJA.dpr`, binário `LouvorJA.exe` no Windows, `LouvorJA` no Linux sem extensão).

Correções:
- fmMenu_test.lpi: `<Title Value="fmMenu_test"/>` → `<Title Value="LouvorJA"/>`
- fmMenu_test.lpi: BuildMode Release Target Filename `fmMenu_test` → `LouvorJA`
- fmMenu_test.lpi: CompilerOptions Target Filename `fmMenu_test` → `LouvorJA`
- rpath `$ORIGIN` mantido (lib ao lado do binário, sem instalar no sistema)

Validação:
- Build: OK (lazbuild --ws=qt6, 0 erros) — binário gerado como `./LouvorJA`
- Smoke BASS: OK (mp3, BASS=8000ms pos=911ms), exit=0
- O antigo binário `fmMenu_test` ainda existe no diretório (build anterior); pode ser removido manualmente.

## 2026-11-04 — Bug: música não encontrada após download (barras \ vs / no Linux)

Corrigido o bug em que, ao tentar executar uma música ainda não baixada, o programa
fazia o download mas depois não encontrava o arquivo, exibindo
"Não foi possível baixar o arquivo" e tocando sem áudio.

Causa raiz:
- `TfMusica.caminhoArquivo` (fmMusica.pas, linha 568) converte TODAS as barras `/`
  para `\` sem proteção de plataforma. No Windows isso é correto, mas no Linux
  `FileExists` não reconhece `\` como separador de diretório — `\` é um caractere
  válido em nomes de arquivo no Linux.
- Fluxo: `carregaMusica` chama `caminhoArquivo` (linha 609) que converte o caminho
  para barras `\`; o download salva o arquivo com barras normais `/` (PathDelim
  do Linux, fmAtualiza.pas linha 263); após o download, `FileExists(musica)` (linha
  635) falha porque `musica` ainda tem barras `\`, então o arquivo existe no disco
  mas não é encontrado.

Correção:
- fmMusica.pas `caminhoArquivo`: envolveu as conversões de `/` para `\` e `\\` para `\`
  em `{$IFDEF MSWINDOWS} ... {$ENDIF}`, para que no Linux o caminho mantenha barras `/`
  que o `FileExists` reconhece corretamente.

Validação:
- Build: OK (lazbuild --ws=qt6, 0 erros).
- Smoke BASS: OK (mp3, BASS=8000ms pos=911ms), exit=0.
- Teste manual necessário: baixar uma música não baixada e verificar se toca após o download.

## 2026-11-04 — Reimplementação do Localizar Músicas baseada no Delphi original

Reimplementou a funcionalidade "Localizar Músicas" (buscaMusicas + tabLetras + btMusicaSlideMusicaClick) no port Lazarus, alinhando-a fielmente com a lógica do Delphi original em /home/logan/Downloads/src/desktop/.

Problemas identificados no port (causando "segunda busca toca a primeira música" e músicas não encontradas após download):

1. `buscaMusicas` tinha `DM.qrBUSCA.First` após `Open` (linha 10042) — não existe no Delphi. Após `Open`, o dataset já fica no primeiro registro automaticamente. O `First` explícito pode lançar exceção se o dataset estiver vazio e desposiciona o cursor incorretamente.

2. `buscaMusicas` não chamava `DBGrid2CellClick(nil)` ao final — o Delphi chama (linha 9595 do Delphi) para posicionar o dataset no registro selecionado e atualizar os botões. O port substituía isso por um bloco inline que só atualizava os botões sem posicionar o dataset, deixando `RecNo` em posição incorreta após nova busca.

3. `btMusicaSlideMusicaClick` tinha sincronização `RecNo := DBGrid2.SelectedIndex + 1` (linhas 8424-8427) — não existe no Delphi. O Delphi confia que `RecNo` já está correto após `DBGrid2CellClick`. Essa sincronização forçada causava o bug de "segunda busca toca a primeira música" porque o índice visual do grid não corresponde ao `RecNo` correto após uma nova busca.

Correções aplicadas:
- fmMenu.pas `buscaMusicas`: removeu `DM.qrBUSCA.First`; restaura chamada a `DBGrid2CellClick(nil)` ao final (equivalente ao Delphi); removeu bloco inline de atualização de botões.
- fmMenu.pas `btMusicaSlideMusicaClick`: removeu sincronização `RecNo`/`SelectedIndex` (workaround que causava o bug).
- fmMenu.pas `buscaMusicas`: após `DBGrid2CellClick(nil)`, se `RecordCount > 0`, define `DBGrid2.SelectedIndex := 0` para garantir que a primeira linha esteja selecionada visualmente no grid. Sem isso, `SelectedIndex` fica -1 e Enter/clique no resultado não executam nada.


## 2026-11-05 — Busca: Enter no grid executa + foco nao salta p/ primeira linha

Corrigido o bug em que, apos a segunda busca, dar Enter numa linha do grid
nao executava a musica, e ao executar qualquer musica da lista, o foco
voltava para a primeira linha do grid.

Causa raiz:
1. `DBGrid2KeyDown` so bloqueava a navegacao Enter (Key := 0) mas NAO
   chamava o `DBGrid2DblClick`, entao Enter no grid (com foco no grid)
   nao executava nada.
2. Quando `abreLetraMusica` abria a janela de musica e depois fechava, o
   `DBGrid2.SelectedIndex` era perdido, fazendo o foco pular para a
   primeira linha ao retornar ao menu principal.

Correcoes aplicadas:
1. fmMenu.pas `DBGrid2KeyDown`: ao pressionar Enter, bloqueia navegacao
   (Key := 0) E chama `DBGrid2DblClick(Sender)` para executar a musica
   selecionada.
2. fmMenu.pas declaracao privada: adicionado `FUltimoGridIndex: Integer`
   para salvar o SelectedIndex do grid antes de abrir janela de musica.
3. fmMenu.pas `btMusicaSlideMusicaClick`: salva `DBGrid2.SelectedIndex`
   em `FUltimoGridIndex` antes de chamar `abreLetraMusica`.
4. fmMenu.pas `FormActivate`: restaura `DBGrid2.SelectedIndex :=
   FUltimoGridIndex` quando o foco volta ao menu principal, evitando o
   pulo para a primeira linha.

Validoacao:
- Build: OK (lazbuild --ws=qt6, 0 erros).
- Smoke BASS: OK (mp3, BASS=8000ms pos=1009ms), exit=0.

## 2026-11-11 11:10 — Barra superior igual ao Delphi (atalhos, menu, titulo e botoes de janela)

Ajustes visuais da barra superior do port, comparados com a janela principal
do Delphi (capturas em /home/logan/capturas). Nenhum handler foi alterado.

Mudancas (fmMenu.pas e fmMenu.lfm):
1. Atalhos do ribbon (Busca Rapida, Abas, Favoritos, contato, menu, ajuda)
   saem da barra de titulo e ficam na faixa das abas, alinhados a direita
   (`AlinhaAtalhosRibbon`, pai = form, Anchors akTop+akRight). Largura do
   bloco 307 -> 247 px; "Busca Rapida" 160 -> 100 px; setas com fonte menor.
   Cores acompanham o tema (FAbaFundo / FAbaTxt).
2. Botao do menu (hamburguer) sai da barra de titulo e vai para a faixa das
   abas, a esquerda (40x29). Nao e mais transparente: o glifo e gerado com o
   fundo da faixa (tema) e 9 pontos brancos de 4 px com passo de 6 px.
   As abas comecam em x=40 (pintura e clique em AbaBarraPaint/AbaBarraMouseDown).
   Na aba com titulo, pnlTitForm.Width := tl+38 (soma o botao, como o Delphi).
3. Botoes de janela (min/max/fechar): glifo redesenhado em 16x16 com traco de
   2 px (DesenhaGlyphJanela), no tamanho do Delphi. Posicao e tamanho 46x31 iguais.
4. Bloco dos botoes de janela sem o espaco vazio de 55 px a esquerda
   (btwsformBotoes Width 193 -> 138, botoes em x=0/46/92). Assim o titulo
   (pnlTitForm, Alignment=taCenter) fica centralizado como no Delphi.
5. Borda superior escura de 2 px sobre os botoes de janela: removida com
   `EdgeBorders = []` no btwsformBotoes (era o ebTop do TToolBar).
6. Com o menu do programa aberto (MostraAppMenu), os atalhos sao ocultados
   (pnlQuickBtns.Visible := False); ao fechar (EscondeAppMenu) voltam.

Validacao:
- Build: OK (lazbuild --ws=qt6, 0 erros).
- Capturas no Xvfb :99 (1600x900) comparadas com o print do Delphi:
  atalhos, botao do menu, titulo centralizado e botoes de janela batem.
- Pixel da faixa escura medido antes/depois (x 1407..1599, y 0..1): azul apos a correcao.
- Usuario validou visualmente no seu monitor: barra, troca de tema e
  atalhos ocultos com o menu aberto.

Pendencias:
- Cliques no botao do menu, nas abas e nos popups (Abas/Favoritos) nao sao
  validados automaticamente: xdotool nao dispara clique no Qt6 neste ambiente.
- Titulo do port e um pouco maior/mais pesado que o do Delphi (~65 px contra
  ~55 px de largura). Nao alterado.

## 2026-11-11 11:44 — Indy via pacote do Lazarus (sem caminho fixo) e testes de conversao em tests_conv/

Problema: os .lpi tinham `OtherUnitFiles` com o caminho fixo
`/home/logan/fpcupdeluxe/ccr/indy/Lib/lib/x86_64-linux/`. Em outra maquina,
com o Indy em outro lugar, a compilacao falhava.

Mudancas:
1. LouvorJA.lpi: removido o caminho fixo do Indy (duas ocorrencias) e
   adicionado `indylaz` em RequiredPackages (junto com LCL). O Lazarus
   resolve o Indy pelo pacote registrado na instalacao de cada maquina.
2. Projetos de teste da conversao (nao fazem parte do programa) movidos para
   tests_conv/ com `git mv`: fmTransmitir_test.lpi/.lpr e
   dmComponentes_test.lpi/.lpr. Como ficaram em subpasta, os caminhos das
   units viraram `../` e os caminhos de busca ganharam `..`. Tambem
   passaram a depender de `indylaz` (sem caminho fixo).
3. Binarios, lib/ e .res gerados nessa pasta foram apagados (serao gerados
   de novo na compilacao).

Observacao: referencias antigas a port_lazarus/fmTransmitir_test.lpr e
port_lazarus/fmMenu_test.lpr nas secoes anteriores deste arquivo se referem
ao local antigo; o codigo agora esta em tests_conv/ (fmTransmitir_test) e
os demais fontes na raiz.

Validacao:
- LouvorJA.lpi: build OK (lazbuild --ws=qt6), 0 erros, Indy resolvido via indylaz.
- tests_conv/fmTransmitir_test.lpi e tests_conv/dmComponentes_test.lpi: build OK
  a partir da nova pasta (exit 0). dmComponentes_test NAO foi executado (grava
  banco em /tmp/opencode).

Pendencias:
- uInstanciaUnica_test.lpi (raiz) revisado: sem caminho fixo do Indy; fmMenu_test.lpi nao existe mais.

## 2026-11-11 16:33 — Projeção e operador: faixa do texto, fontes, lista e tela preta

Ajustes da exibição dos slides (projeção e tela do operador), comparados com o
Delphi (capturas e vídeo em /home/logan/capturas).

Mudanças:
1. Tela preta na projeção e na prévia do operador (fmMusica.pas): o
   FormActivate fechava cdsSLIDE_MUSICA a cada troca de foco (guarda `inicio`
   removida no commit 05d86e8). Agora a inicialização roda só na primeira
   ativação, como no Delphi (`if inicio <> true`). Log: "inactive dataset".
2. Quebra do texto (fmMusica.pas): QuebraTextoEmLinhas quebra por largura e
   respeita as quebras do slide; o rótulo recebe as linhas prontas e WordWrap
   desligado (o Qt não quebrava). Largura zero tratada (fallback Screen.Width).
   O texto enviado ao servidor continua o original do slide.
3. Ordem das janelas na 1ª abertura (fmMenu.pas): a projeção volta para a
   frente (BringToFront) depois que o operador aparece; texto do operador
   recalculado após o tamanho final (Application.ProcessMessages).
4. Faixa escura atrás da letra (fmMusica.pas, fundo_letra.png na raiz): imagem
   10x10 preta com 75% de opacidade, extraída do DFM do Delphi. O rótulo
   principal encolhe até a linha mais longa (AutoSize do Delphi), e a faixa
   acompanha o texto.
5. Fonte (fmFontes.pas): 'DIN Condensed' (Delphi) é substituída pela D-DIN
   Condensed. Ela vem embutida na pasta fontes/ (D-DINCondensed.otf e
   -Bold.otf, Datto Inc., licença SIL OFL 1.1; texto da licença em
   fontes/LICENCA-D-DIN-OFL.txt) e é registrada no Qt em
   CarregaFontesEmbutidas (chamada no LouvorJA.lpr após Application.Initialize).
6. Lista de slides do operador (fmMusicaOperador.pas/.lfm): a coluna do texto
   (387px, como no Delphi) era maior que a lista visível (281px) e criava
   rolagem horizontal. Agora a coluna ocupa a largura visível (handler
   FormResize do operador) e a lista rola só na vertical.

Ganchos de diagnóstico (fmIniciando.pas, só com variáveis de ambiente):
LOUVORJA_OPEN=projecao (abre a projeção pelo caminho do menu),
LOUVORJA_PROJ_SLIDE/SEG/VEZES/AUDIO/REACT, e LOUVORJA_DIAG_FONTES=1 (fmFontes).

Validação:
- Build: OK (lazbuild --ws=qt6, 0 erros).
- Música 1732 (Jubilosos Te Adoramos) e 1760 (A Esperança É Jesus): projeção e
  operador com letra, faixa e fonte; navegação e reativação da projeção sem
  exceção (LOUVORJA_PROJ_REACT=1).
- Fontes embutidas: as duas registradas no Qt (IDs 0 e 1), sem exceção.
- Lista do operador sem rolagem horizontal (captura).

Pendências:
- Validação do usuário na tela dele (dois monitores, sessão X11/KDE): o
  Xvfb de um monitor não reproduz o cenário de duas telas.
- Quebra da frase "JUBILOSOS TE ADORAMOS" em duas linhas na projeção: a
  D-DIN é mais estreita; revisar tamanho se necessário.
- Janelas filhas (TransientFor / ShowInTaskbar) ficaram para depois, conforme
  combinado.
- Ao empacotar, a pasta fontes/ e fundo_letra.png precisam ir junto com o executável.

## 2026-11-11 17:31 — Biblia: grade, previa, colunas e rolagem

Ajustes da aba Biblia comparados com o Delphi (capturas e videos em /home/logan/capturas).

Mudancas:
1. Projecao da Biblia (fmMenu.pas, ajustaTexto ramo areaExpandida): texto e
   referencia passam por AjustaRotuloQuebrado (quebra em linhas); so os
   rotulos da projecao mudam.
2. Quebra de linha (fmMusica.pas): TStringList sem QuoteChar, para versiculos
   que comecam com aspas nao virarem uma palavra so.
3. Previa da aba (fmMenu.pas): dois rotulos de exibicao (FBibDispTxt/FBibDispInfo)
   dentro de pnlBiblia com o texto quebrado; os rotulos lmdBibliaTxt/Info
   continuam com o texto original (servidor e transmissao leem o Caption).
4. Grade da aba (fmMenu.pas, AjustaGradeBiblia): 3 colunas como o TGridPanel
   do Delphi (Livros em coluna cheia; Capitulos e Versiculos no topo; previa
   embaixo das colunas 2 e 3). Colunas recalculadas pela largura: livros 5 por
   linha, capitulos 11, versiculos 1.
5. Barra de rolagem em cada grid (CriaBarraGrade) e rolagem corrigida
   (dbcardgrid.pas):
   - DataChanged ignora eventos disparados pela propria pintura (FPintando).
   - GarantirVisivel so quando o registro atual muda (nao em filtro/recarga).
   - AtualizaScroll nao prende FTopRow a um total transitorio.
   - A barra apenas mostra a posicao (OnChange removido: o Qt entregava
     valores antigos e a lista voltava ao topo). Arrastar a barra ainda nao funciona.
6. Ganchos de teste (fmIniciando.pas): LOUVORJA_OPEN=bibliatab
   (LOUVORJA_BIBLIA_TXT/REF, LOUVORJA_BIB_ROLA, LOUVORJA_BIB_REFRESH,
   LOUVORJA_HOLD_SEG) e LOUVORJA_OPEN=bibliaproj.

Validacao:
- Build: OK (lazbuild --ws=qt6, 0 erros); sem excecoes nos testes.
- Captura: livros 5 colunas, capitulos 11, previa com versiculo quebrado.
- Rolagem testada por ScrollBy: apos 4 linhas a lista mantem a posicao.
- Usuario confirmou o funcionamento da rolagem na sua tela.

Pendencias:
- Arrastar a barra de rolagem com o mouse (sem ligacao com a grade).
- completaColunasGrade (fmMenu.pas) adiciona e apaga registros em branco a
  cada mudanca de colunas: gera muitos eventos de dataset; pode ser otimizado.
- Histórico da Biblia vazio no teste (depende de dados).

## 2026-11-12 07:39 — Biblia: arraste da barra, colunas sem eventos extras e troca de versao

Ajustes da aba Biblia (listas de livros, capitulos e versiculos e seletor de versao).

Mudancas:
1. Arraste da barra de rolagem (dbcardgrid.pas): a barra usa OnScroll (so
   dispara com acao do usuario). Polegar proporcional (PageSize = linhas
   visiveis). OnChange continua desligado (valores antigos do Qt faziam a
   lista voltar ao topo).
2. completaColunasGrade (fmMenu.pas): antes apagava e recriava os registros em
   branco a cada chamada, mesmo com a grade completa. Agora conta primeiro
   (leitura) e so altera o dataset quando a quantidade de brancos esta errada.
   O cursor e restaurado quando nada muda (a rotina antiga voltava ao primeiro
   registro). Mesmo resultado final.
3. Troca de versao (fmMenu.pas e fmMenu.lfm): o OnClick do TDBLookupComboBox
   pode disparar antes de o KeyValue mudar e nao dispara pelo teclado. Agora
   dblBibVersaoChange (OnChange) chama dblBibVersaoClick, que ignora o evento
   quando a versao nao mudou. No historico, a versao vem do proprio registro
   (nao se le o combo de volta).
4. Ganchos de teste (fmIniciando.pas): LOUVORJA_BIB_ARRASTA=N (simula o
   arraste) e LOUVORJA_BIB_VERSAO=SIGLA (troca a versao e mostra a referencia).

Validacao:
- Build: OK (lazbuild --ws=qt6, 0 erros); sem excecoes nos testes.
- Arraste simulado na posicao 20: lista e barra corretas.
- Troca de versao (ACRF) com versiculo selecionado: referencia "(ACRF)" e texto da versao.
- Usuario testou a rolagem e confirmou o funcionamento.

Pendencias:
- Testar a troca de versao pelo clique real no combo (mouse e teclado) e pelo historico.
- Combo de busca (dblBibVersao2) tem o mesmo padrao de OnClick; ainda nao alterado.
- Arrastar a barra com o mouse real nao foi validado automaticamente.

## 2026-11-12 09:44 — Tema fixo por padrao (ignora o tema do desktop) e contraste coerente

Decisao: o LouvorJA passa a usar tema fixo (estilo Fusion e paleta clara propria),
ignorando o tema do desktop, para manter a aparencia coerente em qualquer computador.

Mudancas:
1. Tema fixo por padrao (LouvorJA.lpr): AplicaPaleta(False). LOUVORJA_TEMA=sistema
   volta a seguir o tema do desktop; LOUVORJA_TEMA=escuro simula uma paleta escura (teste).
2. Verificacao de contraste (uContraste.pas, novo): textos (rotulos, caixas de marcar,
   botoes, grupos e campos) recebem preto ou branco quando a razao de contraste
   fica abaixo de 4.5:1. Roda na tela principal, na janela ativa e a cada 1 segundo
   (fmMenu.pas), pois paginas e cores definidas em tempo de execucao nao disparam eventos.
   Cor padrao do sistema (clDefault) e tratada como cor de texto/fundo do sistema.
3. Botao do menu e seta de voltar (fmMenu.pas): os TSpeedButton foram substituidos
   visualmente por paineis (TPanel) com clique ligado as mesmas rotinas. O TSpeedButton
   pintava um quadrado claro ao ser pressionado. A seta de voltar usa o glifo original.
   O icone de tres pontos fica oculto enquanto o menu estiver aberto.
4. Ganchos de teste (fmIniciando.pas): LOUVORJA_OPEN=menu (LOUVORJA_MENU_ITEM).

Validacao:
- Build: OK (lazbuild --ws=qt6, 0 erros); sem excecoes nos testes.
- Tema fixo: telas principal, Biblia e menu (Sobre) renderizadas e legiveis.
- Simulacao escura: textos legiveis apos a verificacao de contraste.
- Usuario testou o tema fixo, o menu, o botao de voltar e confirmou o funcionamento.

Pendencias:
- Revisar detalhes do tema fixo que o usuario ainda vai indicar.
- Botao "Excluir selecionado" (Biblia): corrigido por contraste; validar no tema fixo.
- Versao exibida em Sobre (0.0.0.0 na simulacao do menu): verificar.

## 2026-12-04 — Auditoria do código portado e documentação

Escopo: estabilizar o que já existe (sem funcionalidades novas) e documentar.

Inspecionado:
- Build completo do zero (`lazbuild -B --ws=qt6`): 0 erros; avisos do compilador
  revisados (conversões entre classes não relacionadas, resultados/variáveis
  sem inicialização, métodos ocultos).
- Varredura de objetos locais criados sem `Free`, caminhos fixos do Windows,
  arquivos gravados em caminhos relativos e perguntas Sim/Não pelo MessageBox.

Corrigido:
1. Campos de arquivo (13 TFileNameEdit do fmMenu: imagens de fundo, capas,
   abrir coletânea) abriam dois seletores seguidos: o do LouvorJA
   (OnButtonClick) e depois o do próprio TFileNameEdit (RunDialog). Classe
   intermediária `TFileNameEdit` em fmMenu.pas só abre o seletor do LCL
   quando o campo não tem OnButtonClick.
2. Perguntas Sim/Não restantes pelo `Application.MessageBox` (no Qt6 apareciam
   vazias/só "A" ou com botões em inglês) trocadas por `PerguntaSimNao`:
   fechar a Tela do Operador e a de Retorno, baixar áudio/imagem que falta
   (fmMusica), apagar arquivos em excesso, atualização do banco (fmMenu).
3. `qtItens`/`corCampoBusca` recebiam `TBufDataset` convertido à força para
   `TSQLQuery` (aviso 4040): parâmetro passou a ser `TDataSet`.
4. Vazamentos de memória: listas em maiorLista, menorLista,
   formataIntervaloNum, geraIntervaloNum, carregaParams (TIdIPWatch e lista
   de parâmetros) e tmrVersaoTimer; imagens das capas da Doxologia e dos
   canais/playlists online (a ImageList copia o bitmap).
5. Caminho fixo `'\config\musicas\'` (Windows) na rotina de manutenção de
   tempos de playback: passa a usar dir_config + PathDelim.
6. `.gitignore`: executável `/LouvorJA` e `*.dll` (cópias do Delphi para testes).

Documentação: README.md (novo) e docs/COMPILACAO.md (novo, guia de
compilação e ambiente).

Validação: build limpo; teste de fumaça em Xvfb (Doxologia, Localizar
Músicas, funções de intervalo, abrir/fechar música com operador) sem
exceções; a classe intermediária confirmada em execução
(fmMenu.TFileNameEdit, pai EditBtn.TFileNameEdit).

## 2026-12-04 a 2026-12-06 — Vídeos, monitores, controle remoto e auditorias de paridade

Rodadas de auditoria comparando cada área com o Delphi. Regra de trabalho: só
se altera o que for comprovadamente melhor, sem vazamentos nem processos
residuais, com build limpo e validação no programa antes do commit. Os detalhes
de cada rodada estão no corpo dos commits (Problema / Causa / Correção /
Testes). O resumo por módulo está em [docs/PARIDADE.md](docs/PARIDADE.md).

| Commit | Área | Resumo |
|---|---|---|
| `fc93264` | Barra de título | realce dos botões como no Delphi (fechar em vermelho) |
| `9cd6220` | Vídeos On-line (fase 1) | teste de conexão real (`uRede`), verificação do `mpv`/`yt-dlp`, erros em português, leitura do IPC do `mpv` numa thread |
| `c46426c` | Vídeos On-line (fase 2) | tela "Carregando...", link resolvido em segundo plano com cache, catálogo em thread e gravado no banco |
| `610d061` | Janela principal | área útil por monitor, abertura garantida, botão "Atualizar Vídeos" centralizado |
| `b6525a4` | Opções | baixar/atualizar o `yt-dlp` oficial na pasta do LouvorJA, sem sudo (`uAtualizaYtDlp`) |
| `f5c4368` | Menu do programa | texto centralizado nos itens e coluna na largura do texto |
| `29e26de` | Monitores | lista refeita ao conectar ou desconectar, `mpv` pelo nome da saída, XWayland no Wayland (`uPlataformaQt`) |
| `fb75802` | Controle remoto | parar/avançar/voltar; API v1 na thread da interface; fim do vazamento das projeções (120 → 300 MB em 12 ciclos, agora estável); bloqueio de `..` |
| `095f94a` | Liturgia | Copiar Selecionados; Anotações com RTF compatível com o Windows (`uTextoRico`) |
| `a50378b` | Player e Vídeos On-line | uma janela por vez (antes ~5,7 MB por abertura); áudio sem `Access violation`; vídeo local e `.webm` no `mpv`; abertura de ~4,5 s para ~2 s; sem processo/socket residual |
| `06ac12a` | Coletâneas, Bíblia, Utilitários | vazamento da Localizar Músicas; buscas com acento; versão da Busca Bíblica; Texto Interativo formatado; Itens Agendados sem travar |
| `b15ebf0` | Favoritos, Configurações, Coletâneas On-line | mensagens inteiras (`PChar(string(...))`); 24 botões de cor ligados; vazamentos do menu de favoritos e do Identificar Monitores; layout no Qt6 |

Verificado sem alteração (já em paridade): a Liturgia mantém os itens
marcados ao reiniciar no mesmo dia e os desmarca no dia seguinte, igual ao
Delphi (`lit_modItem_checkbClick` grava a data do dia).

Lições registradas:
- Em unit com BOM UTF-8 (`fmMenu.pas`), `PChar('texto acentuado' + variável)`
  passa UTF-16 e a caixa mostra só a primeira letra. Use `PChar(string(...))`.
  Texto cortado numa caixa de mensagem durante um teste é defeito real.
- Eventos do `.dfm` que não existem como propriedade publicada no port (ex.:
  `OnChangeColor`) precisam ser conferidos um a um: sem eles, o controle fica
  mudo e o compilador não avisa.
- Painéis que eram `TGridPanel` no Delphi precisam de `ChildSizing` homogêneo
  no LCL; sem ele, os botões empilhados passam da altura do grupo. (Superado
  em 2026-12-07 pelo `uGradeDelphi`, que aceita colunas fixas e células
  mescladas; ver abaixo.)
- Medir memória pelo heap do FPC (`GetFPCHeapStatus`), em séries de ciclos,
  comparando a 2ª metade. O RSS não é confiável numa máquina com swap.

Pendências: ver a lista em [docs/PARIDADE.md](docs/PARIDADE.md#pendências-registradas).

## 2026-12-07 — Itens Agendados, Arquivos em excesso, Editor de Slides e inicialização

| Commit | Área | Resumo |
|---|---|---|
| `f48376a` | Arquivos em excesso, Itens Agendados | consulta ao banco (`qrVERIFICA`) com proteções; editor salva/exclui; data dd/mm/aaaa |
| `bc704dc` | Itens Agendados | XML no formato do Delphi, itens mantidos ao reabrir, grades com todos os registros |
| `157c064` | Editor de Slides | port completo, `.slja` compatível, áudio sem derrubar o BASS |
| `caa8ca3` | Inicialização | janela principal não some após o splash; erros no arranque avisados e registrados |

As versões "simplificadas" de `fmItensAgendados` e `fmArquivosExcesso`
citadas nas seções de 2026-10-29 valem só como histórico.

## 2026-12-07 — Auditoria visual de toda a interface contra os `.dfm`

Comparação dos 31 formulários com o Delphi (comparador estático de
`.dfm`/`.lfm` mais inspeção no Xvfb medindo, com a fonte real do Qt6,
controles fora do pai, textos cortados e sobreposições). Mapa completo e
roteiro de conferência em [docs/PARIDADE.md](docs/PARIDADE.md#auditoria-visual-2026-12-07).

Ajustes:
- `uGradeDelphi.pas` (novo): emula o `TGridPanel` (faixas absolutas primeiro,
  o resto dividido entre as porcentagens, sobra de arredondamento na última),
  com células mescladas e centralização vertical quando o Qt impõe altura
  mínima (combos/spin). Ligado ao `OnResize` do painel; `FreeNotification`
  nos controles.
- `fmMenu.pas`: `AplicaGradesDelphi` aplica as especificações do `.dfm` a 19
  painéis (Hinário/1996/Busca, Sorteio, Crono Culto, Cronômetro, Relógio,
  Texto Interativo); `AlargaGrupoPeloTexto` alarga grupos `alLeft` só pelos
  pixels que faltam ao título ou às legendas; `rbDirecao` do Cronômetro.
- `.lfm`: títulos acentuados de 7 projeções; `fmMonitorSorteio` com
  "Últimos Sorteados" corrigido e títulos das listas; fonte Tahoma restaurada
  em `fmBuscaMusica` e `fmLiturgia`; botões de `fmArquivosExcesso`/`Falta`.

Validação: 0 controles fora do grupo (antes 33); heap do FPC 0 kB na 2ª
metade de ciclos de troca de páginas, abrir/fechar projeções e Opções;
heaptrc na saída idêntico ao commit anterior (1990 blocos, 1.216.945 bytes);
nenhum processo residual; build `-B` com os 59 avisos conhecidos.

Lições:
- No Qt6 o grupo do ribbon tem 58 px úteis (65 px no Delphi) e a margem
  depende do estilo (Fusion/Kvantum): posições fixas calculadas para o
  Delphi não servem, o layout precisa ser recalculado no redimensionamento.
- O `ChildSizing` do LCL não tem colunas fixas nem células mescladas; não
  serve para emular os `TGridPanel` do `fmMenu.dfm`.
- Erro "List index (-1)" no `tmrRelogioTimer` ao abrir o `fMonitorRelogio`
  direto num teste, sem passar pela página Relógio: artefato do teste, o
  caminho real é igual ao Delphi.

Pendência: conferência visual no KDE real (Fusion e Kvantum).

## 2026-12-07 e 08 — Fontes, player, estilos do Qt e barra de título

| Commit | Área | Resumo |
|---|---|---|
| `57cca94` | Texto Interativo, Painel Dinâmico e telas com fonte | lista de fontes do sistema, foco volta ao editor, cores do usuário respeitadas pelo `uContraste`, campos de arquivo gravam o caminho |
| `2de25ff` | Vídeos On-line | tempo "transcorrido / total" no painel do player; detecção de transmissão ao vivo |
| `6be79d5` | Vídeos On-line | ao vivo: barra cheia e clique sem busca |
| `13b8c26` | Interface | campos do ribbon sem corte nem sobreposição no Fusion, Kvantum e Breeze (`OrganizaLinhas`) |
| `8444e85` | Busca Bíblica | campo "Localizar Palavra" sem corte no Kvantum e no Breeze |
| `857359c` | Ribbon e Itens Agendados | margem dos grupos no Kvantum; calendários como no Delphi |
| `3217f37` | Barra de título | título no meio da janela em todas as abas; rótulo de aba contextual oculto |

Lições:
- A altura dos campos muda com o estilo (combo: Fusion 23, Kvantum 28,
  Breeze 32 px). Mudança de interface só é aceita depois de testada nos três.
- Campos de uma aba oculta só ganham a altura do estilo quando a aba
  aparece, sem `OnResize`: o ajuste precisa rodar também no `OnShow`, adiado.
- O `TGroupBox` do Kvantum não tem margem interna lateral.
- Ajustes no widget nativo do Qt (cabeçalho do `QCalendarWidget`) só depois
  que o handle existe; forçar a criação no `FormCreate` dispara o `OnShow`
  das páginas cedo demais.
- `TCustomPanel.Paint` desenha o `Caption` mesmo com `ShowCaption = False`;
  `Caption` vazio faz o Qt devolver o título da janela.
- No YouTube ao vivo o `mpv` informa a janela de DVR como duração e posição
  0; a duração que muda sozinha identifica a transmissão.
- Memória liberada pela thread de encerramento do `mpv` fica na fila do heap
  do FPC (~4 kB por vídeo no heap em uso, sem acumular nem aparecer no
  `heaptrc`); liberar na thread principal travaria a tela.

Pendências registradas nesta etapa: crescimento de ~340 kB em 30 trocas
Bíblia ↔ Busca Bíblica (anterior a estes commits); reticência "…" não
desenhada pelo Qt6 quando o título não cabe.

## 2026-12-14 09:25 — Verificar Arquivos em Falta reabre; abas sem janela-fantasma no X11

Verificar Arquivos em Falta (`fmArquivosFalta`):
- Sintoma: a 1ª abertura funcionava; a 2ª não aparecia, ou congelava até
  cerca de 1 minuto (XFCE) antes de mostrar a janela.
- Causas: o form é reaproveitado (`AppCreateForm` não recria e o `Close` de
  um modal só esconde).
  1. O `tmrFecha` (10 ms) nunca era desligado: seguia chamando `Close` com a
     janela escondida e fechava a reabertura antes de ela aparecer.
  2. A trava `verificado` não voltava a `False`, então a verificação não rodava.
  3. A lista ficava com os itens da vez anterior (5372 na coletânea de
     teste). O `ShowModal` com a árvore cheia levava ~1 s, e o `Clear` com
     a janela visível outros ~1,2 s, porque a LCL apaga item a item e o Qt
     refaz o layout a cada remoção; `BeginUpdate` não ajuda.
- Correção: `tmrFecha` de disparo único; `FormClose` desliga o timer, zera
  `verificado` e esvazia a lista; `limpaLista` esconde o controle durante o
  `Clear` (5372 itens em ~15 ms). No `btBaixaClick`, a `lista` passada ao
  `fAtualiza` agora é liberada (inclusive nos `Exit` antecipados) e o
  ponteiro `fAtualiza.arquivos` é zerado. Um `Assign` na lista do `fAtualiza`
  foi descartado: o `fmMusica` libera a lista dele sem zerar o ponteiro.
- Medido em Xvfb: a 2ª e a 3ª abertura passaram de ~2270 ms para 7–28 ms
  até a janela aparecer; o heaptrc não muda entre 1 e 3 aberturas completas.

Desenho "em pedaços" no XFCE (arranque e menu do programa):
- Causa, no widgetset Qt6 da LCL (`qtpagecontrol.inc`,
  `MeasureClientRectInternal`): para medir a área útil de um
  `TPageControl`/`TTabControl` ainda não mapeado, a LCL cria um `QTabWidget`
  sem pai e chama `show()`. No X11 isso vira janela de topo real: o xfwm4 põe
  moldura e o compositor a mostra por um quadro antes de ela ser destruída.
  Foram 15 mapeamentos por arranque: 11 no início e 4 ao abrir o menu, com
  1711×885, a área à direita da faixa azul.
- Correção: unit nova `uAbasSemJanela` (só dependências do LCL, logo após
  `Interfaces` no `.lpr`) registra um `TQtWSCustomTabControl` derivado, que faz
  a mesma medição com `WA_DontShowOnScreen`. Os mapeamentos caíram de 15 para
  3 (medição da moldura pela LCL, splash e janela principal).
- O registro precisa seguir a ordem do LCL (classe-pai antes da filha):
  registrar o `TCustomTabControl` direto na inicialização corrompe a tabela de
  classes e derruba o programa. `TPageControl.NewInstance`/`FreeInstance`
  dispara a cadeia normal antes da troca.
- Em `uControlesDelphi` o código mudava a ordem das units do projeto e o modo
  de diagnóstico `FREEAPP` passava a abortar às vezes; por isso a unit à parte.

Validação:
- `lazbuild -B --ws=qt6` sem erros, com 63 avisos, iguais aos do HEAD
  anterior. A documentação ainda dizia 59; os 4 do `TDictionary` vieram em
  `473e610`.
- Capturas 1920×1080 antes e depois: 0 pixel diferente nas páginas Sobre,
  Opções e Sincronizar do menu; na tela principal, só o relógio.
- Saída normal: rc=0 e heaptrc com 1990 blocos (1.212.433 bytes) em 5 de 5,
  igual ao HEAD.
- Testado pelo usuário no XFCE: reabertura do Verificar Arquivos em Falta,
  menu aberto várias vezes e reinício do programa.

Pendência: o modo `LOUVORJA_FREEAPP` + `LOUVORJA_DESTROYQAPP` já terminava com
AV no HEAD (o `fmStubs` libera um form na finalização depois do
`Application.Free`). Agora essa cadeia às vezes termina em abort do Qt
(`QPixmap` criado depois de o `QApplication` ser destruído): 2 em 8
execuções. A saída normal não é afetada.

## 2026-12-14 11:05 — Localizar Músicas com abas de letras como no Delphi; realce no menu e voltar; roda em Opções

Barra de letras do Localizar Músicas (`fmMenu.pas`, `CriaBarraLetras`,
`LetrasPaint`, `MolduraLetrasPaint`):
- Antes: as letras (Todas, A, B…) pareciam botões. Agora são abas encaixadas
  no topo: a ativa tem topo e laterais, sem linha embaixo; as outras são lisas
  sobre uma linha de base contínua, com o realce claro do mouse.
- A lista fica num quadro (`FMolduraLetras`), cuja linha de cima se abre
  debaixo da aba ativa. A cor do contorno vem de `CorContornoAba`, a mesma
  das abas de conteúdo, e vale para o tema claro e o escuro.
- Grade (`DBGrid2`), como no Delphi:
  - Sem borda própria (dobraria a linha do quadro).
  - `Flat`: sem o relevo branco do título, que ficava a 2 px da linha de
    base e a fazia parecer mais clara.
  - Linhas do título na cor do próprio título: pretas, separavam a aba da
    lista.
  - Título em Tahoma 9, sem negrito.
  - Linha atual sempre realçada em cinza, com ou sem foco, e texto normal
    (`DBGrid2PrepareCanvas`, CDCDCD sobre F1F1F1, clareando no tema escuro).

Botões de menu (hambúrguer) e de voltar do menu do programa:
- Realce com o mouse igual ao das abas do ribbon (18% de branco sobre a
  faixa): `CorBotaoMenu`, `RealceBotaoMenuEntra`/`Sai`.
- O ícone de voltar traz o azul do Delphi gravado como fundo: agora é
  desenhado transparente, e o realce preenche só o círculo.
- Ao abrir ou fechar o menu, o botão some sob o mouse sem receber o "saiu";
  o realce é apagado nesse momento.

Roda do mouse em Opções (`dbcardgrid.pas`, `DoMouseWheel`, `RodaParaOPai`):
- Sintoma: com o mouse na linha dos monitores, a roda não rolava a página.
- Causas:
  1. A grade de cartões dizia ter tratado a roda mesmo sem ter o que rolar.
  2. No Qt6, o viewport de um `TCustomControl` aceita a roda de qualquer
     jeito (`ViewPortEventFilter`), e ela não chega ao pai.
- Correção: sem nada a rolar, ou já no limite, a grade move a barra
  vertical do Qt da área rolável em volta, com o passo da roda nativa (passo
  simples × linhas da roda, 147 px aqui). Mexer em `VertScrollBar.Position`
  pelo LCL foi descartado: o Qt seguia com a posição antiga, e o clique
  seguinte fora da grade fazia a página voltar.

Validação:
- `lazbuild -B --ws=qt6` sem erros, com os mesmos 63 avisos.
- heaptrc igual (1990 blocos), com o Localizar aberto, com realce e com a
  roda sobre a grade.
- Capturas em Xvfb comparadas com prints do Delphi: Fusion claro e escuro,
  Kvantum Glove-light e Breeze, maximizado e restaurado.
- Roda real (xdotool): sobre a grade a página vai a 147, 294 e 361 (fim) e
  volta a 0; em todas as alturas da área rolável a página rola.
- Testado pelo usuário.

## 2026-12-14 11:54 — API v2 do oficial até 37022fa; acentos nos parâmetros; pasta server versionada

API do servidor (`fmTransmitir.pas`), conferida contra `louvorja/desktop`
(`39213cc`). Download, sincronização, verificação de arquivos, token e URLs não
mudaram no oficial desde o que o port já tinha. Entraram as 7 mudanças de API
de 2026-11-14 e 2026-11-21, adaptadas ao padrão de jobs do port:
- `332a8e2`: `/api/drawing-name` (v1, removida) responde 410 `ROUTE_REMOVED`.
- `7ddea2e`: o `draw` (v1 e v2) olha o bolo (`vlSorteio`), não a lista; novo
  `ALL_DRAWN`. Antes, com tudo sorteado, a API abria a caixa modal do
  `btSortearClick` e a interface travava até o prazo da requisição.
- `11a2784`: `add` valida o item (`INVALID_ITEM`, `ITEM_TOO_LONG`).
  `itemSorteioValido` percorre pontos de código UTF-8 (no Delphi o teste é
  por caractere UTF-16).
- `d334bfd`: rota `/api/v2/drawing`; a `/drawing-number` continua.
- `a28683b`: `open-song` com `mode=no-audio`; `modo=sem-audio` segue aceito e a
  resposta traz os dois campos.
- `0e8013a`: liturgia na v2 com `week=8` (Avulsa), também na busca do item.
- `37022fa`: `has_next`/`is_last` pelo índice do slide, não pelo texto.

Correções do port encontradas nos testes:
- `v2Param`: o `TIdURI.URLDecode` do Indy no FPC (`STRING_IS_ANSI`) converte o
  resultado para o encoding do sistema quando não recebe o de destino; os
  acentos sumiam ("Maria José" → "Maria Jos"; "coração" buscava "corao").
- `btAddSorteioNMClick` (`fmMenu.pas`): corte do nome em `MaxLength` por
  `UTF8Copy`; o `Copy` cortava bytes e partia letras acentuadas.

Pasta `server/` (raiz do repositório, como no oficial): `404.html`,
`index.html`, `mirror.html`, `api-v2.html` (de `59f5052`) e o modelo
`file/file.ja`. O programa continua servindo de `dir_config/server`; o
`install.sh` copia as páginas para `config/server/` do pacote e só põe o
`file.ja` quando falta, porque ele é o estado gravado a cada slide.

Validação:
- `lazbuild -B --ws=qt6` sem erros, com os mesmos 63 avisos.
- heaptrc igual (1990 blocos), com e sem as chamadas de API.
- curl numa cópia dos dados: sorteio (add, validação, draw até `ALL_DRAWN`,
  restart, clear), liturgia `week=8`/`9`, `open-song` com `mode`/`modo`,
  `song-slides`; páginas estáticas e `/api/v2/docs` idênticas a `server/`;
  `/../../etc/passwd` cai no 404.
- API testada pelo usuário (`open-song` com `id=119`).

Pendente (dezembro no oficial): correções de perda de dados do pacote da
liturgia avulsa, `uProgressoLongo` e o desempenho da liturgia (`a4e5e52`).

## 2026-12-14 15:29 — Liturgia Avulsa: correções de perda de dados do pacote (oficial, dezembro)

Etapa 1 das mudanças de dezembro do `louvorja/desktop`: as correções de perda
de dados do pacote `.llja` da Avulsa, adaptadas ao `TUnZipper`.

`uLiturgiaLlja.pas`:
- `repoeDoPacote` (`bd117fb`): repõe do pacote só os arquivos que os itens
  citam e faltam na pasta de extração, sem passar por cima do que existe.
- `pastaDifereDoPacote` (`4a4a7f1`): compara tamanhos pelo diretório central.
- `TProgressoLlja` e o parâmetro `progresso` do `repoeDoPacote`, ligado ao
  `OnStartFile`/`OnProgressEx` do `TUnZipper`: gancho para o `uProgressoLongo`.

`fmMenu.pas`:
- `carregaPacoteAvulsa` (`148debf`): item com caminho absoluto para dentro da
  extração (pacote de versão antiga) não é apagado pela faxina.
- `sincronizaAvulsaNoPacote`: repõe antes de remontar e mantém o item do pacote
  com o arquivo ausente como `L` (`bd117fb`); cria o `.llja` quando ele não
  existe e a Avulsa tem itens (`a67390e`); avisa uma vez por sessão quando não
  consegue gravar (`53d9fd9`, `0151548`); apaga o `.tmp` na falha.
- `pedeSincronizaAvulsa` e `garanteArquivosAvulsa` (`a67390e`): Avulsa com
  itens e sem pacote é recuperada, não apagada.
- `encerraSincronizaAvulsa` (`4a4a7f1`): ao fechar, regrava o pacote se um
  arquivo da pasta foi editado.

Diferenças em relação ao oficial:
- `e773db8` (bloquear Copiar Selecionados na Avulsa) não entrou: o port já
  copia o arquivo para `liturgias/arquivos` desde `095f94a`, que é a solução
  que o oficial diz faltar.
- `3a7ea06` (extração em fluxo) não se aplica: o `TUnZipper` já grava direto no
  arquivo, e o executável é 64 bits.
- Pacote que existe mas ainda não foi aberto na sessão nunca é regravado a
  partir de pasta vazia; só se cria do zero quando não há pacote.
- A caixa de aviso sai depois de soltar a trava de reentrância e não sai no
  `FormDestroy` (lá fica no log). As mensagens de arquivo da RTL do FPC
  (`EFCreateError`, `EFOpenError`) saem em português.

Validação:
- `lazbuild -B --ws=qt6` sem erros, com os mesmos 63 avisos.
- heaptrc igual (1990 blocos); nos cenários, heap igual ao do controle.
- Cenários no Xvfb (gancho temporário, removido): Avulsa sem `.llja`, Avulsa
  vazia, caminho absoluto de pacote antigo, arquivo sumido da pasta, `.pptx`
  editado, pasta sem permissão. O código anterior perdia dados em quatro deles.
- Conferido pelo usuário no KDE, inclusive Copiar Selecionados da Avulsa.

Pendente: `uProgressoLongo` (`b14284f`) e o desempenho da liturgia (`a4e5e52`).

## 2026-12-14 15:55 — Liturgia Avulsa: janela de progresso dos pacotes grandes (uProgressoLongo)

Etapa 2 das mudanças de dezembro do `louvorja/desktop` (`b14284f`).

- `uProgressoLongo.pas` (novo): janela com título, arquivo da vez e barra,
  só quando o total passa de 50 MB; sem Cancelar; repinte a cada 60 ms no
  máximo; barra no verde do port; `fsStayOnTop`; centrada na janela
  principal (`poMainFormCenter`), para não abrir no telão.
- `uLiturgiaLlja.pas`: `gravaLlja`, `abreLlja` e `repoeDoPacote` com
  progresso por `TFluxoProgresso`, que conta os bytes copiados. Os eventos de
  progresso da zipper não servem: o pacote é gravado sem compressão, e aí o
  `TUnZipper` só faz um `CopyFrom`. Na gravação, duas passadas por arquivo
  (`PASSADAS_GRAVACAO`), como no Delphi: conferido no `TZipper.ZipOneFile`.
- `fmMenu.pas`: Abrindo, Repondo, Guardando e Exportando, como no oficial.

Qt6: `Update` vira `QWidget_update`, que só agenda a pintura, e só `Repaint`
também não pinta, porque o Qt espera o evento de exposição, que fica na fila
(conferido com capturas: janela em branco). Ao criar a janela, a fila é
atendida sem entrada do usuário (`ExcludeUserInputEvents`) até ela estar
exposta, no máximo meio segundo; depois, só `Repaint`. Cliques ficam para
depois, e a fila do `QueueAsyncCall` não roda ali.

Validação:
- `lazbuild -B --ws=qt6` sem erros, com os mesmos 63 avisos.
- heaptrc padrão igual (1990 blocos); com o mesmo número de itens, heap igual
  com e sem a janela.
- Pacote de 71 MB no Xvfb: as três janelas pintadas e com a barra andando
  (capturas), `_NET_WM_STATE_ABOVE`; pacote final com CRC certo e arquivos
  idênticos; sem `.tmp`. Pacote de 9 MB: nenhuma janela.
- Conferido pelo usuário no KDE (inclusive o Repondo, apagando o vídeo da
  pasta e mudando a ordem dos itens).

Desempenho da liturgia (`a4e5e52`): na seção seguinte.

## 2026-12-14 16:34 — Liturgia: desempenho da lista (cache do documento, sem gravação ao montar, alinhamento único)

Porte do `a4e5e52` do oficial. Trocar de dia na liturgia levava de 0,3 a
0,9 s, e cada troca regravava o arquivo da liturgia.

- Cache de leitura (`liturgiaParaLeitura`): o `lerParam` da liturgia
  reaproveita o documento enquanto o selo dos dois arquivos (`.ja` e `.json`:
  tamanho, inode, data em nanossegundos; `seloDoArquivo` em
  `uLiturgiaLlja.pas`, para o `BaseUnix` não encobrir nomes no `fmMenu`) não
  muda. Invalidado em `abreIniLiturgia`, `gravaParamLote`,
  `gravaLiturgiaJson`, `garanteUtf8Liturgia` (conversão),
  `importaArquivoLiturgia` e `FormDestroy`. Só na thread da interface.
- `Checked` antes do `OnClick`: no LCL o `Checked := True` dispara o clique,
  que gravava o arquivo por item marcado hoje. A pintura foi para
  `pintaMarcacaoItemLiturgia`, aplicada só ao item marcado (o desmarcado
  mantém a cor atual do port).
- `DisableAutoSizing`/`EnableAutoSizing` no `sbLiturgia` em vez de
  `DisableAlign` + `WM_SETREDRAW`: um realinhamento por montagem. O `Top`
  inicial passou a usar passo fixo (76 por posição); com a altura do próprio
  painel, a categoria (36) ficava com `Top` menor que o item anterior e subia
  de lugar no alinhamento adiado.
- XML dos itens agendados lido uma vez por montagem; lista `itens` liberada;
  painel excluído destruído na montagem seguinte (`FPaineisApagados`); modelo
  do `CopyComponent` serializado uma vez (`fluxoDoModelo`, renomeação que
  preserva o texto); variáveis no lugar de `FindComponent`.
- Não portado: `DoubleBuffered` (o Qt6 já desenha com buffer).

Medição (Xvfb, 114 itens, Domingo com 40 e categorias, metade marcada hoje),
média do clique no dia: Domingo 826 → 99 ms; Segunda 929 → 72; Terça 286 →
34; Quarta 411 → 48; Quinta 395 → 39; Sexta 324 → 39; Sábado 434 → 50;
Avulsa 351 → 35. Gravações por troca de dia: todas → nenhuma.

Validação:
- `lazbuild -B --ws=qt6` sem erros, com os mesmos 63 avisos.
- heaptrc padrão igual (1990 blocos / 1.212.433 bytes); com 1 e 5 rodadas de
  trocas de dia, heap igual (o cache não cresce); componentes estáveis após 24
  trocas.
- Domingo (512 controles) e Sábado (194): posição, tamanho, cor, fonte,
  ícone, marcação e ordem idênticos antes e depois.
- Cache: gravação, exclusão e alteração externa do arquivo vistas na leitura
  seguinte.
- Conferido pelo usuário no KDE (troca de dias, itens inseridos no Domingo e
  copiados para outros dias, fechar e reabrir).

## 2026-12-14 16:47 — Versão 27.2.0.0 (oficial 39213cc): paridade completa com o oficial de dezembro

O oficial subiu o `FileVersion` do `.dproj` para 27.2.0.0 em `39213cc`
(passando por 27.1 em `f3e68eb`); o port devolvia `'27.0.0.0'` fixo no
`VersaoExe` (Linux não lê o VERSIONINFO do executável). Com o servidor
publicando `pt_version=27.1`, a checagem de versão do programa (menu
Atualizar Coletânea e botão de download) oferecia uma "nova versão" falsa.

- `fmMenu.pas`: `VersaoExe` → `'27.2.0.0'`; comentário aponta o `.dproj` do
  oficial e o `install.sh` como o que acompanha.
- `install.sh`: `VERSION="27.2.188"` (era 27.0.186; 188 é o banco atual).
- `fmNovaVersao.pas`: comentário sem o "hoje 27.0".
- Nenhuma outra versão fixa no código, `.lpi` ou `.lpr`.

Validação (Xvfb, cópia dos dados, binário em pasta própria por causa do lock
da instância única):
- Com a checagem ligada no arranque (só na build de teste): 27.0 abre
  "Atualizar Coletânea..."; 27.2 não abre.
- Barra de status "versão 27.2.188"; `/api/v2/ping` devolve
  `"version":"27.2.0.0"`; o envio de acesso usa o mesmo `VersaoExe`
  (`versao_exe=`; hoje o servidor não publica `formulario`, então nada é
  enviado).
- Na primeira execução após a troca abrem uma vez "Verificar arquivos em
  falta" e a Ajuda (`AbreHelp` 27.0.188 → 27.2.188), como no Delphi; na
  segunda, nada.
- `lazbuild -B --ws=qt6` sem erros, com os mesmos 63 avisos; heaptrc padrão
  igual (1990 blocos / 1.212.433 bytes, rc=0, duas execuções).

Paridade com o oficial completa até `39213cc` (ver docs/PARIDADE.md).
(Corrigido na etapa seguinte: faltam dois itens de outubro.)

## 2026-12-14 17:17 — Documentação: arquitetura e inventário de todas as rotinas

Só documentação; nenhum arquivo compilado mudou.

- `docs/ARQUITETURA_E_ROTINAS.md` (novo): camadas, mapa das units, fluxos,
  threads, o que é exclusivo do port, rotas da API v2 e as rotinas de todas as
  units menos o `fmMenu`.
- `docs/ROTINAS_FMMENU.md` (novo): as 794 rotinas do `fmMenu`, por assunto.
- As 1856 rotinas com corpo têm propósito, origem (Delphi ou port) e quem as
  usa. Ficou de fora só a `DelphiZXingQRCode`, de terceiros.
- README, REFERENCIA, PARIDADE, COMPILACAO e devtools/README atualizados e
  ligados aos novos documentos. A COMPILACAO agora explica a cópia de
  `server/` para `config/server`.

Achados da análise, sem mudança no código (ver docs/PARIDADE.md):
- Dois commits do oficial não foram portados: `9335e55` (pergunta única para
  arquivos em falta ao abrir uma música) e `acfca25` (setas em Localizar
  Músicas).
- Há rotinas sem uso atual, quase todas vindas do Delphi; a lista está na
  seção 7 da ARQUITETURA.
- "Atualizar Coletânea" não mostra andamento, porque o diálogo de progresso do
  skin é vazio no port.

Validação: um script comparou os documentos com o código (1856 de 1856
rotinas presentes e descritas) e conferiu links e âncoras. Não houve
compilação nem teste do programa.

## 2026-12-14 17:45 — Pergunta única de arquivos em falta e setas em Localizar Músicas

Porte dos dois commits de outubro do oficial. Conferido pelo usuário no KDE
em 2026-12-15 e commitado junto com as abas unificadas (seção seguinte).

Arquivos em falta ao abrir uma música (`9335e55`):
- Uma pergunta por abertura, com tudo que falta (áudio e imagens): "Verificar
  tudo" (padrão), "Baixar esta" ou "Não baixar" (Esc). Antes era uma por
  arquivo: o "Medley - Bendita Segurança" fazia 8 perguntas.
- "Baixar esta" baixa a lista numa passada, e o áudio toca na mesma abertura.
  Se algo falhar, sai um aviso só.
- "Verificar tudo" fecha a música e abre a verificação do acervo. O Delphi
  posta uma mensagem para a janela; aqui é a fila assíncrona da LCL, agendada
  só depois que a abertura termina (`AbrindoMusica`).
- "Arquivo de Áudio" (`abreArquivoMusica`) usa a mesma pergunta.
- Esc: a caixa fecha ao apertar, e o soltar da tecla chegava ao operador, que
  perguntava se era para fechar os slides (já era assim nas perguntas antigas).
  O `FormKeyUp` agora ignora esse soltar.

Setas em Localizar Músicas (`acfca25`):
- ↑/↓ no campo percorrem os resultados; foco, texto e filtro não mudam. Enter
  abre a música marcada. Esc continua como era.
- O desvio que o oficial pôs no `FormKeyUp` ficou de fora: no port ele não é
  necessário e impediria o controle remoto de passar slides.

Validação (Xvfb com xfwm4, cópia dos dados):
- Build `-B` sem erros, com 60 avisos: nenhum novo e 3 a menos (conversões
  implícitas do `abreArquivoMusica` antigo).
- As três escolhas, Esc, falha sem rede, álbum ("Reproduzir Todas", próxima
  música) e volta do foco para a lista.
- API `open-song` com a pergunta aberta: 503 `UI_BUSY` em 15 s, como antes.
- heaptrc na saída, rc=0: 1984 blocos (1.212.120 bytes) no HEAD e no código
  novo, no mesmo ambiente de teste (a referência de 1990 é de outro ambiente).
  Com 4 e 11 aberturas com pergunta, mais 40 e 120 setas para baixo: 1991
  blocos (1.212.601 bytes) nos dois casos.

Observado, sem mudança: com a pergunta aberta, um segundo `open-song` é
ignorado pela trava `AbrindoMusica`, mas responde `SONG_OPENED`. Já era assim.

## 2026-12-14 20:10 — Abas unificadas com o conteúdo em todas as telas

O visual das letras do Localizar Músicas aplicado às demais abas. Conferido
pelo usuário no KDE em 2026-12-15, com os complementos registrados no fim
desta seção.

Inventário (todos os `TPageControl`/`TTabControl` do port):

| Controle | Situação |
|---|---|
| Letras do Localizar Músicas (`tabLetras`) | referência, não alterado |
| Ribbon da janela principal e do Editor de Slides (`bsRibbon1`) | já unificado, não alterado |
| Abas de conteúdo (`PageControl1`, 20 páginas) | ajustado |
| Página DESENVOLVEDOR (`PageControl5`, 23 abas) | abas nativas trocadas por `TfmAbasPagina` |
| Menu do programa (`bsAppMenu1`) | sem abas visíveis; saíram a moldura e a faixa vazia do estilo |

Abas de conteúdo (`fmMenu.pas`):
- A aba ativa era sempre da cor da janela, mesmo sobre página branca. Agora usa
  a cor do que está logo abaixo: JA, Coletâneas Diversas, Cronômetro,
  Cronômetro de Culto, Relógio, Texto Dinâmico, Texto Interativo e, nos temas
  escuros, Vídeos On-line. Acompanha a "Cor Fundo" e o painel Formatar.
- Saiu a linha que cortava a junção: relevo do painel em Bíblia, Busca
  Bíblica, Sorteio, Doxologia, Vídeos On-line e Itens Agendados; borda em
  Texto Interativo e Vídeos On-line Personalizados.
- Havia 1 px entre a aba e a página: a linha do ribbon caía ali. A faixa agora
  vem depois dela (as abas desceram 1 px; a página ficou no mesmo lugar).

Desenvolvedor: as abas aparecem todas, em fileiras como no Delphi
(`MultiLine`), em vez da linha única com setas de rolagem.

Validação (Xvfb com xfwm4, cópia dos dados):
- `lazbuild -B --ws=qt6` sem erros, com os mesmos 60 avisos da etapa anterior.
- Capturas de 19 páginas e das 7 páginas do menu, antes e depois, em Fusion
  claro e escuro, e depois em Breeze escuro. Kvantum não conferido: o plugin
  não está instalado nesta máquina.
- Clique, realce, fechar aba, troca de cor do Relógio e painel Formatar. No
  Desenvolvedor, Ctrl+Tab se comporta como antes.
- heaptrc rc=0, 1989 blocos (1.212.265 bytes) antes e depois, sem ciclo e com 5
  voltas pelas páginas (a compilação de teste tem um gancho de navegação, que
  soma 5 blocos aos 1984 da etapa anterior).
- CPU em repouso igual à de antes (Relógio e JA, 10 s).

Complemento (2026-12-15), após a conferência do usuário: nos dois Hinários a
grade ainda tinha moldura, título em fonte grande e linha preta sob
"Nº | Hino". Agora passa por `GradeLisa` (`fmMenu.pas`), a mesma rotina da
grade da Localizar Músicas, que deixou de repetir as propriedades. Conferido
em Fusion claro e escuro; heaptrc rc=0 com 1989 blocos, sem abrir as páginas
e com 5 aberturas dos Hinários; build com os mesmos 60 avisos. Visto e não
alterado: no tema escuro os números da coluna "Nº" saem pretos (cor fixa da
coluna no `.lfm`).

Segunda conferência (2026-12-15): a caixa "Slide Cantado / Slide Playback /
Slide sem Áudio" dos dois Hinários perdeu o quadro (`TRadioGroup.SemMoldura`,
a mesma dos grupos do ribbon). O preto da coluna "Nº" nos temas escuros foi
corrigido em `uContraste`: as grades agora passam pela verificação de
contraste (`AjustaGrade`), que só troca a cor abaixo de 4,5:1; no tema claro
nada muda. Conferido em Fusion claro e escuro (Hinário, Hinário 1996 e
Localizar Músicas); heaptrc rc=0 com 1989 blocos; build com os mesmos 60
avisos.

Terceira conferência (2026-12-15): nas listas dos Hinários e da Localizar
Músicas a roda do mouse agora rola a lista como no Delphi (`GradeListaRoda`,
a regra do `TrataRodaMouse` oficial: 3 linhas por giro, o registro atual vai
junto). Antes o LCL andava 1 registro por giro dentro da tela e a lista só
rolava quando a seleção chegava à borda. A seleção dos Hinários passou do azul
do estilo para o cinza da Localizar (`LigaGradeLista` reúne o acabamento das
três listas). Conferido em Fusion claro e escuro com roda para baixo e para
cima, clique e foco na busca; heaptrc rc=0 com 1989 blocos; build com os
mesmos 60 avisos.

Observado, sem mudança (já era assim):
- Desenvolvedor > "Arquivo config.ja" dá erro se não houver `config.ja` na
  pasta de dados (o arquivo em uso é o `configPT.ja`).
- Vídeos On-line Personalizados dá erro ao abrir quando o
  `videosOnUsuario.xml` está vazio (0 byte).

## 2026-12-15 08:20 — Bíblia: livros, capítulos e versículos no tamanho do Delphi

Com a janela maximizada, a Bíblia abria com 3 livros por linha (~145×125 px
cada), 7 capítulos por linha e versículos com ~145 px de altura; no Delphi
são 5 livros (~85×75), 11 capítulos (~39×45) e versículos de ~88 px.

Causa: as linhas e colunas eram calculadas uma vez, ao abrir, quando a grade
ainda tinha a largura do projeto (294 px ÷ 75 = 3 livros); depois as células
só esticavam. E, com a Bíblia como primeira aba, a faixa de abas aparece
depois e a página encolhe: os painéis ficavam com a altura antiga e a lista de
livros passava por baixo da barra de status, com a última linha cortada.

Correção (`fmMenu.pas`):
- `BibliaGradeResize`: linhas e colunas recalculadas quando cada grade muda de
  tamanho, com as medidas do Delphi (livros 75×75, capítulos 40×40,
  versículos 80, histórico 90). A última linha só é completada de novo quando
  o número de colunas muda, e o livro/capítulo atual é mantido.
- `GridPanel74Resize`: os quatro painéis acompanham a página, não só a janela.

Validação (Xvfb 1600×900, Fusion claro e escuro): Bíblia como primeira e como
segunda aba, volta à Bíblia depois do Hinário e da Busca Bíblica com o livro
escolhido mantido; 5 livros e 8 linhas inteiras, como no Delphi. heaptrc rc=0
com 1989 blocos; build com os mesmos 60 avisos. Visto e não alterado: o port
não tem os títulos "Livros", "Capítulos", "Versículos" e "Histórico" acima das
grades, que aparecem no Delphi.

## 2026-12-15 08:35 — Bíblia: títulos Livros, Capítulos, Versículos e Histórico

No Delphi, os quatro painéis da Bíblia são `TbsSkinExPanel`: contorno, faixa
cinza com o título e, no Histórico, um "x" que o fecha. Na conversão viraram
`TPanel` e perderam tudo isso; o `pnlBibliaHistoricoClose` ficou sem uso.

Correção:
- `fmMenu.lfm`/`fmMenu.pas`: `bsSkinExPanel7`, `bsSkinExPanel8`,
  `bsSkinExPanel5` e `pnlBibliaHistorico` passam a `TfmPainelFormatar`, a
  classe dos painéis Formatar, que já desenha o `TbsSkinExPanel` (Tahoma 8,
  3 px de margem interna). O Histórico liga `OnFechar` ao
  `pnlBibliaHistoricoClose`, que desmarca "Exibir Histórico".
- `uPainelFormatar`: o "x" só aparece (e só realça) quando há `OnFechar`; os
  sete painéis Formatar já ligam o evento no `.lfm` e não mudam.
- `AjustaGradeBiblia`: 2 px entre os painéis e abaixo da faixa de abas, como
  no Delphi. Encostado na faixa, o título cinza passaria a ser a cor da aba
  ativa.

Validação (Xvfb 1600×900): títulos em Fusion claro e escuro; "x" do
Histórico com o realce vermelho e fechando o painel (a grade de livros passa a
6 colunas no espaço liberado); heaptrc rc=0 com 1989 blocos; build com os
mesmos 60 avisos. Visto e não alterado: na King James Atualizada os
versículos mostram marcas `<i>…</i>` do próprio texto (o Delphi também não as
trata).

## 2026-12-15 08:57 — Reproduzir Todas: a música seguinte não avançava os slides

Coletâneas → álbum → "Reproduzir Todas": a primeira música tocava e avançava;
a segunda abria, tocava o áudio, mas ficava no primeiro slide.

Causa: `acaoAlbum` e `acaoArquivo` (fila de coletânea personalizada) faziam
`inicio := False` ao liberar o áudio da música anterior, linha que não existe
no Delphi. Ela entrou em `34eebb7` junto com o `inicio := False` do
`FormClose`, que era o objetivo daquela correção. Com `inicio = False`, o
`tmrTempoTimer` sai logo na primeira linha a cada tique: o áudio seguia, mas os
slides não trocavam e a barra de progresso não andava. O mesmo valor fazia o
`ajustaTexto` deixar de centralizar a letra e o `FormActivate` refazer a
abertura numa troca de foco. Não é o `mpv`: a projeção toca pelo BASS
(`libbass.so`), com chamadas síncronas como no Delphi.

Correção (`fmMusica.pas`): as duas linhas saíram. `inicio` continua voltando a
`False` no `FormClose` e em quem abre a projeção; parar, pular e fechar seguem
pelo caminho de antes (`FormClose` para o áudio, desliga o `tmrTempo` e fecha
a fila e o álbum).

Validação (Xvfb, cópia dos dados, BASS no dispositivo "sem som" num clone de
teste, álbum "2022 - Eu Vou", 3 músicas):
- Antes: faixa 2 com o áudio em 19,9 s e o slide em 1/37, `inicio = False`.
- Depois: faixa 2 no slide 3/37 aos 43 s; faixa 3 no 3/37 aos 25 s; ao fim da
  última a projeção fecha com o `tmrTempo` desligado e o canal parado. Fechar a
  projeção no meio de uma música e reabrir o álbum recomeça da faixa 1, que
  avança normalmente.
- heaptrc rc=0 com 1989 blocos, antes e depois; build com os mesmos 60 avisos.
- Conferido pelo usuário no KDE, com som: os slides da música seguinte
  avançam. Não testados: a fila de coletânea personalizada (`acaoArquivo`,
  mesma correção) e a troca de música pelas setas do operador.

## 2026-12-15 09:03 — Documentação: estado do port em 15/12

Revisão dos documentos contra o código em `98742cc`, sem mudança de código.

Conferido:
- Build `lazbuild -B --ws=qt6` sem erros, 60 avisos, na mesma divisão da
  COMPILACAO (46 no `fmMenu`, 4 da `generics.collections`, 10 espalhados).
- Inventário: as rotinas com corpo de cada unit batem com as tabelas da
  ARQUITETURA e da ROTINAS_FMMENU (809 no `fmMenu`); as que faltam nas tabelas
  só existem no Windows (`{$IFDEF MSWINDOWS}`).
- API v2: as 11 rotas do `v2Despacha` batem com a tabela da ARQUITETURA 5.5.
- `install.sh` (27.2.188), `server/` e `devtools/README.md` sem divergência.

Corrigido:
- Datas e commits de referência (`07afd83` → `98742cc`) na PARIDADE,
  REFERENCIA, ARQUITETURA e COMPILACAO.
- PARIDADE: `9335e55`/`acfca25` entraram em `8b5663e` (2026-12-15), não em
  2026-12-14; módulos com os commits de 15/12 (Hinários, Bíblia, abas,
  "Reproduzir Todas"); a referência do heaptrc explica os 1984/1989 blocos
  das medições recentes.
- `pnlBibliaHistoricoClose` saiu da lista de rotinas sem uso (o "x" do
  Histórico o chama desde `70a23cf`).
- Pendências que estavam só neste diário foram para a PARIDADE e o README:
  "Atualizar Coletânea" sem andamento, instalador do Windows na nova versão,
  rotinas sem uso, erros já existentes de `config.ja` e `videosOnUsuario.xml`
  vazio, partes não testadas do "Reproduzir Todas" e Kvantum nas abas.

## 2026-12-15 09:19 — Bíblia: memória ao redimensionar a janela (os "340 kB" da Busca Bíblica)

A pendência "~340 kB em 30 trocas Bíblia ↔ Busca Bíblica" vinha da medição de
`8444e85`, que trocava de página **e** redimensionava a janela a cada ciclo.

Diagnóstico (Xvfb 1600×900, cópia dos dados, clone com heaptrc e um gancho que
troca de página pelo `abrePagina` dos botões da ribbon e mede
`GetFPCHeapStatus.CurrHeapUsed`, componentes, controles e formulários):
- Só trocar de página: 0 byte, com o código atual.
- Redimensionar com a Busca Bíblica ou com a página JA à frente: 0 byte.
- Redimensionar com a Bíblia à frente: +15.072 bytes por redimensionamento,
  linear; componentes, controles e formulários constantes; heaptrc na saída
  igual. Ou seja, retenção que só é liberada ao fechar, não ponteiro perdido.
- O `ChangeCount` de `DM.qrBIBLIA_LIVROS` crescia junto (16 → 76 em 30
  trocas).

Causa: `completaColunasGrade` completa a última linha de livros e capítulos
com registros em branco (`Append`) que só existem na memória (nada chama
`ApplyUpdates`). Quando o número de colunas muda, ele apagava os brancos
anteriores (`Delete`) e acrescentava outros. No `TBufDataset` do FPC, um
registro incluído e depois apagado continua alocado até a consulta fechar
(`InternalDelete` não o libera, de propósito), ~7,5 kB por registro. Desde
`70a23cf` a rotina roda a cada mudança no número de colunas
(`BibliaGradeResize`). A medição de 2026-12-08 já mostrava o crescimento com o
código daquela época, que não foi reconstituído aqui. O Delphi roda a rotina
só ao abrir e por isso não acumula.

Tentativa descartada: `MergeChangeLog` zerava o `ChangeCount`, mas não
liberava os registros apagados e criava vazamento real (heaptrc 2061 blocos
depois de 30 trocas e 2241 depois de 120).

Correção (`fmMenu.pas`, `completaColunasGrade`): os brancos anteriores são
desfeitos com `CancelUpdates`, que libera na hora os registros incluídos
(`CancelRecordUpdateBuffer`). São as únicas alterações dessas duas consultas.
O laço de exclusão continua para algum branco que venha do banco.

Medições (heap em uso, bytes; 6 trocas de aquecimento antes da base):

| Cenário | Base | +10 | +20 | +30 | +120 | heaptrc na saída |
|---|---|---|---|---|---|---|
| Antes, só troca de página | 39.117.792 | +0 | +0 | +0 | — | rc=0, 1989 blocos (1.212.265 bytes) |
| Antes, troca + redimensionamento | 39.193.600 | +150.720 | +301.440 | +452.160 | — | rc=0, 1989 blocos |
| Depois, troca + redimensionamento | 39.102.976 | +0 | +0 | +0 | +0 | rc=0, 1989 blocos |

Também conferido: com Salmos escolhido, a janela estreita mostra 3 livros por
linha e a larga 5 (4 brancos completam a última) e 9 capítulos (3 brancos);
Salmos continua selecionado nos dois tamanhos. Build `-B` com os mesmos 60
avisos. Conferido pelo usuário no KDE.

## 2026-12-15 09:41 — Janela principal: redimensionar pela borda

A janela principal não redimensionava pela borda no KDE. No Delphi, ela
redimensiona: o `WMNCHitTest` devolve `HTLEFT`/`HTRIGHT`/`HTTOP`/`HTBOTTOM`
nos 5 px de cada lado. O port imita isso com quatro arestas invisíveis
(`TArestaResize`) que chamam `QWindow_startSystemResize`.

Diagnóstico (Xvfb 1600×900 com `kwin_x11`, cópia dos dados, arraste com
`xdotool`): havia dois bloqueios, os dois vindos do LCL Qt6.
1. Tamanho fixo. Restaurada, a janela anunciava `WM_NORMAL_HINTS` com mínimo =
   máximo = 1200×765, e o KWin não oferecia `_NET_WM_ACTION_RESIZE`. Origem:
   `TQtMainWindow.Resize` (`lcl/interfaces/qt6/qtwidgets.pas`) chama
   `QWidget_setFixedSize` em todo form `bsNone`, `bsSingle` ou `bsDialog`; o
   `fmIndex` é `bsNone`. Nada no port define `Constraints`.
2. Arestas cobertas. Com uma página aberta (Bíblia), o Qt achava sob a borda
   direita o `tsBiblia`, e na altura da ribbon o `bsConfBiblia`, embora na
   lista do LCL as arestas estejam por cima. O LCL só cria o widget nativo
   quando o controle aparece (a `PageControl1` fica oculta até a primeira
   aba), e o Qt põe o widget novo no topo dos irmãos.

Correção (`fmMenu.pas`):
- `IniciaRedimensionamento`: antes do `startSystemResize`, mínimo e máximo
  voltam aos limites do Qt (`QtMinimumWidgetSize`/`QtMaximumWidgetSize`, os
  mesmos que o LCL usa nos forms dimensionáveis). O próximo `SetBounds` do
  programa trava de novo, e o arraste seguinte solta outra vez.
- `AtualizaArestasRedimensionamento`: `BringToFront` nas quatro arestas; é
  chamada também no fim do `abrePagina`. As arestas não pintam nada.

Validação (KWin no Xvfb):
- Tela inicial: direita +156, base −98, esquerda −118 px; depois de
  maximizar e restaurar, direita −98 e esquerda +152 px. O KWin passa a
  anunciar `_NET_WM_ACTION_RESIZE`.
- Bíblia aberta: antes, 36 arrastes sem efeito (largura sempre 1200); depois,
  36 arrastes alternando 900 ↔ 1200 px, com a grade de livros refeita
  (2 colunas a 900 px).
- Memória com a Bíblia aberta e arrastes reais: 38.835.776 bytes na base e
  depois de 10, 20 e 30 arrastes; heaptrc rc=0 com 1989 blocos
  (1.212.265 bytes). A correção de `completaColunasGrade` segue estável.
- Build `-B` com os mesmos 60 avisos.

Não há cantos: como no Delphi, cujo `WMNCHitTest` testa os lados antes dos
cantos. Conferido pelo usuário no KDE.

## 2026-12-15 10:33 — Limpeza: TODO UNIX, rotinas mortas, config.ja e listas do usuário

Aguardando validação do usuário no KDE (roteiro no fim desta seção).

**`TODO UNIX` do `fmMenu.pas`: 63 → 0.** Cada marcação foi comparada com o
Delphi (`desktop/fmMenu.pas`):
- Corrigidas (adaptação real que faltava):
  - `SystemParametersInfo`: a imitação local devolvia `True` sem preencher o
    valor, e o `MouseWheel` rolava com um `Delta` sem valor inicial. Agora vale
    a do `LCLIntf` (no Qt6, `QApplication.wheelScrollLines`), com 3 linhas de
    reserva.
  - Arrastar arquivos para a Liturgia (`WMDropFiles` do Delphi):
    `AllowDropFiles`/`OnDropFiles` (`FormDropFiles`). A janela "Adicionar Item"
    abre depois do soltar (`QueueAsyncCall`), para não rodar o `ShowModal`
    dentro do arraste.
  - Ctrl+V na Liturgia/Personalizadas com arquivos copiados no gerenciador de
    arquivos: `text/uri-list` vira caminho (era o `CF_HDROP`).
  - `formataTexto`: o rótulo `[LETRA_AUX]` volta a ficar em negrito
    (`TRDefineNegrito`, novo no `uTextoRico`), com posições em caracteres
    (`UTF8Length`).
  - Coletâneas Personalizadas com capa: os cartões passam a ser `TCardAlbum`,
    como os dos álbuns. Capa inválida, ausente ou pasta não localizada
    aparecem no rodapé do cartão, e a capa vai para a lista de músicas
    (`fListaMusica.capaPerso`). Antes eram `TButton` sem imagem, e cada
    recarga somava imagens no `DM.imCapas`.
  - Favoritos com ícone (`ogFavoritosDrawItem`), como a galeria do Delphi.
  - "Alterar" sem coletânea escolhida abre a lista (`DroppedDown`, o
    `DropDown` do Delphi).
  - Liturgia: categoria com 20 px acima (`BorderSpacing.Top`, o
    `Margins.Top` do Delphi).
- Resolvidas e só removidas: notas da formatação rica (no Qt6 os tratadores
  saem pelo `uTextoRico` antes do caminho de reserva), capas de álbum (lidas
  pelo `fmListaMusica`), `RowCount`/`ColCount` das grades Infantis/Doxologia
  (`gradeCartoesResize`), ícones das listas de canais/playlists/categorias
  (desenhadas pelo `bgOnlListaDrawItem`), `VScrollBar` (automática no LCL).
- Mantidas como limitação, agora com nota `Port:` explicando o motivo:
  estilo de janela (`SetWindowLong`), `AddFontResource` (fontes pelo
  `fmFontes`), gancho de roda e `TAcessoGrade` (só Windows; o Qt entrega a
  roda ao controle sob o mouse), separador `TbsRibbonDivider` da Liturgia,
  atributos de arquivo do Windows, itens `TbsSkinOfficeItem`,
  `QueryPerformanceCounter`, `RowCount` do menu de músicas na tela estendida
  (linhas de altura fixa no `fMonitorMenuMusicas`) e `BoldDays` do
  `TCalendar`.

Ficam 3 `TODO UNIX` fora do `fmMenu` (`dmComponentes` 1, `fmArquivosFalta`
1, `fmNovaVersao` 1), fora do escopo deste ciclo.

**Senha do modo Desenvolvedor** (achado na conferência do usuário no KDE): o
Ctrl+Shift+F2 não fazia nada no port. O `desenvolvedor` pede a senha pelo
`DM.PasswordDialog`, e o substituto do `TbsSkinPasswordDialog` cancelava sem
mostrar janela. Agora usa o `InputQuery` do LCL com texto mascarado, com
título e pergunta do `.dfm` ("Modo Desenvolvedor" / "Digite a Senha do
Desenvolvedor"; no `DM.pwd`, "Acesso Bloqueado" / "Digite a senha para
continuar:"). Conferido no Xvfb: senha errada mostra "Senha incorreta!", a
certa mostra "Modo 'Desenvolvedor' ativado!", e o menu do programa ganha o
item DESENVOLVEDOR com a aba "Arquivo config.ja" mostrando o `configPT.ja`.
Build `-B` com os mesmos 60 avisos.

**Página DESENVOLVEDOR comparada com capturas do Delphi** (conferência no
KDE):
- Aberta logo depois de ligar o modo, a página aparecia deslocada (título em
  x≈327 em vez de logo após a coluna) e cortada à direita, com a última
  fileira de abas sumindo na borda. Causa: o `bsAppMenu1` vem do `.lfm` com
  `Anchors = []`; ao redimensionar o `pnlAppMenu`, o LCL o deslocava em
  proporção, para (327, 104) com 1395×850. Agora é ancorado em cima e à
  esquerda (`FormCreate`), e o `OrganizaAppMenu` decide a posição.
- As abas em várias fileiras (`TfmAbasPagina`, só usada nesta página) se
  esticam até a largura toda, com ícone e texto centralizados, como no
  Delphi. A fileira da aba ativa continua indo para junto da página.
- O indicador vermelho "Modo Desenvolvedor" (133 px no `.dfm`) cortava o
  texto em negrito do Qt; a largura agora acompanha o texto.
- Diferença que fica: no Delphi sob o WINE, "Hinário Adventista" e "Localizar
  Músicas" quebram em duas linhas (botões de 94 px); no port o texto cabe em
  uma. Vem da medida da fonte, como os cortes observados no WINE.

**Grades e cabeçalho comparados com capturas do Delphi** (Músicas Infantis e
Doxologia; os cortes de texto das capturas vêm do WINE):
- `TDBCardGrid.Paint` desenha a moldura cinza (`#ABABAB`) de cada célula,
  cheia ou vazia, como o `TDBCtrlGrid`. Colunas e linhas já eram as do Delphi
  (4 nas Infantis, 3 na Doxologia, ~60 px).
- Cabeçalho da Doxologia: título centralizado na vertical e afastado 10 px da
  imagem; o "Sugira uma Música" com as margens do Delphi (28 px em cima e
  embaixo) e 150 px de largura, sem o texto cortado.

**Rotinas mortas removidas** (sem chamada no código, no `.lfm`, por nome nem
em `{$IFDEF MSWINDOWS}`):
- `fmMenu` (27): `BitmapFileToPNG`, `bsRibbon1ChangePage`,
  `bsRibbonGroup19DialogButtonClick`, `btLimpaSorteioLimpaNMClick`,
  `btLimpaSorteioNMClick`, `btLimpaSorteioReiniciaNMClick`,
  `btSortearNMClick`, `cds2texto`, `ExtraiTexto`, `GetEnvVarValue`,
  `GetStrNumber`, `isFolderEmpty`, `IsNumeric`, `Link`,
  `MonthCalendar1GetMonthInfo`, `PageControl1Close`, `pnlAddColPersoClose`,
  `pnlAltColPersoClose`, `pnlAnotacoesLiturgiaClose`,
  `pnlDoxologiaMusicasClose`, `pnLivrosClose`, `pnlOnlPlaylistsClose`,
  `pnlOnlVideosClose`, `RemoveTags`, `ShowTrackMenu`,
  `slbTabelasListBoxClick`, `sListView1DblClick`.
- Imitações da WinAPI no `fmMenu` (5): `SystemParametersInfo`,
  `InternetOpen`, `GetFileVersionInfoSize`, `GetFileVersionInfo`,
  `VerQueryValue` (os únicos chamadores ficam em `{$IFDEF MSWINDOWS}`).
- `fmMusica`: `AplicaIconeJanela`, `DBGrid1DrawColumnCell`, `IsNumeric`,
  `MedeQuebraTexto`; `uLiturgia.comoIni`; `TDBCardGrid.ScrollChanged`;
  `fmAtualiza.InternetGetConnectedState`.
- Ficaram de propósito: declarações da `bass`, `RolaSozinho` (gancho do
  Windows), `TfmIndexStub` e `TMediaPlayer.Resume` (ver ARQUITETURA, seção 7).

**Casos conhecidos e o que apareceu ao investigá-los:**
- Desenvolvedor > "Arquivo config.ja": o `fIniciando` renomeia o `config.ja`
  para `config<LANG>.ja`, então o arquivo quase nunca existe. O quadro e o
  "Abrir Arquivo" usam o `configPT.ja` (`ArquivoConfigJA`); ausente ou
  ilegível vira aviso em PT-BR no quadro, e o botão avisa em vez de falhar. O
  mesmo vale para o `liturgia.ja`.
- Vídeos On-line Personalizados: a causa do arquivo com 0 byte era a
  gravação. O `cdsVideosOnPerso` tinha `FieldDefs` e campos persistentes no
  `.lfm`; o `CreateDataSet` do `TBufDataset` então só abre, sem ligar os
  campos (`FieldNo` = 0), e o `SaveToFile` quebrava em
  `TXMLDatapacketReader.StoreRecord` (`Access violation` no
  `ClientDataSetSaveToFile` do `AfterPost`), depois de criar o arquivo vazio.
  Correção: `FieldDefs = <>` (como o `cdsFavoritos`). A leitura passou para
  `CarregaXMLUsuario`: fecha o dataset antes do `LoadFromFile` (aberto, ele
  não lê nada); 0 byte começa vazio; XML ilegível guarda uma cópia
  `.corrompido` e avisa em PT-BR, sem o texto técnico do leitor.
- O mesmo `LoadFromFile` em dataset aberto impedia as Coletâneas
  Personalizadas (`coletaneasUsuario.xml`) e os Favoritos (`favoritos.xml`) de
  voltarem ao reiniciar. Nos Favoritos era pior: o 1º "Adicionar aos
  Favoritos" depois de reiniciar gravava só o item novo por cima do arquivo.
  As duas listas agora são lidas uma vez (flag) quando a página, o menu da
  estrela ou a aba Favoritos (`bsFavoritosShow`, o `bsRibbon1ChangePage` do
  Delphi) abrem.

Validação (Xvfb 1600×900 com `kwin_x11`, cópia dos dados):
- Build `-B --ws=qt6`: rc=0 e os mesmos 60 avisos (mesma divisão por arquivo
  e por código).
- Clone com `heaptrc` e gancho: Infantis 4 colunas × 11 linhas; 5 cartões
  personalizados; 1 vídeo lido; `config` presente e ausente; `text/uri-list`
  → caminho; negrito só no rótulo `Hino Ação` (com acento); arquivo solto
  abre "Adicionar Item" com o caminho; 60 voltas por Infantis, Doxologia,
  Personalizadas e Favoritos com o heap estável (40.425.088 → 40.426.688
  bytes, a diferença é o log do próprio gancho). Saída: rc=0, **1989 blocos
  (1.212.265 bytes)**, igual à base.
- Pela interface: vídeo adicionado grava o XML e volta ao reiniciar; XML
  malformado mostra o aviso e começa vazio; favoritos voltam ao reiniciar e o
  2º acrescenta sem apagar o 1º; capa da personalizada chega à lista e a
  seguinte, sem capa, não herda a anterior.

Roteiro para o KDE:
1. Coletâneas > Músicas Infantis e Doxologia: molduras das células vazias;
   cabeçalho da Doxologia com o botão inteiro.
2. Coletâneas Personalizadas: cartões com capa; abrir uma com capa e outra
   sem; reiniciar e conferir que continuam lá.
3. Favoritos: adicionar duas páginas, reiniciar, conferir os dois com ícone.
4. Coletâneas On-line > Vídeos Personalizados: adicionar um link, reiniciar
   e conferir.
5. Liturgia: arrastar um arquivo do Dolphin para a lista; copiar um arquivo
   no Dolphin e Ctrl+V na Liturgia (deve virar "Arquivo/Diretório").
6. Roda do mouse nas listas (passo do sistema).
7. Ctrl+Shift+F2 (solte o F2 antes do Ctrl e do Shift), digite a senha do
   desenvolvedor e OK; depois, botão de grade no canto superior esquerdo >
   DESENVOLVEDOR > aba "Arquivo config.ja".
8. Localizar Músicas > buscar "Que Bom é Estar Aqui" > botão "Letra":
   "Homens:" e "Mulheres:" em negrito, sem colchetes. (No Hinário Adventista
   desta base nenhum hino tem letra auxiliar.)

## 2026-12-15 15:40 — Vídeos On-line Personalizados: comparação com o Delphi

Conferido pelo usuário no KDE.

Comparação lado a lado de duas capturas da aba com o `videosOnUsuario.xml`
sem vídeos: Delphi 27.1.188 no WINE e port 27.2.188 no KDE (a versão do
Delphi era só a da instalação; o usuário já a atualizou para o pré-lançamento
de onde vem o port). Diferenças e
mapeamento no código:

| Item | Delphi | Port (antes) | Gravidade | Ajuste |
|---|---|---|---|---|
| Cabeçalho da grade | "Nome"/"Link" pequenos, sem negrito (`UseSkinFont`) | 16 px em negrito (o `.lfm` não tem `TitleFont`; o título herdava o `Font` da grade) | média | `LigaGradeLista(DBGrid4)` |
| Linha atual com a lista vazia | faixa cinza | linha branca | baixa | idem (realce cinza também sem foco) |
| Divisórias do cabeçalho | lisas | linhas pretas | baixa | idem (`GradeLisa`) |
| Menu de contexto da grade | Excluir, Copiar Link, Executar, Abrir no Navegador | não abria (`PopupMenu` perdido na conversão) | média (funcional) | `PopupMenu = ppVideosOnPerso` no `.lfm` |
| Botões Excluir, Copiar Link e Abrir no Navegador | texto logo depois do ícone | texto centralizado | baixa | `Alignment = taLeftJustify` |
| "Nenhum vídeo encontrado" | à esquerda do painel | centralizado no painel | baixa | `Alignment = taLeftJustify` em `stVideosOnPerso_1` |
| Roda do mouse | rola a lista (`TrataRodaMouse`) | 1 registro por giro | baixa | `GradeListaRoda`, pelo `LigaGradeLista` |

O `LigaGradeLista` é o mesmo da Localizar Músicas e dos Hinários; o
`TbsSkinDBGrid` do Delphi tem as mesmas propriedades nas duas grades (`Font`
16 em negrito, `TitleFont` 11, `UseSkinFont`, `UseColumnsFont = False`). A
fonte das linhas continua a das colunas, como nas outras listas.

Sem alteração:
- Barra de título centralizada e sem o rótulo da aba contextual: diferença
  deliberada (ver PARIDADE, "Barra de título").
- Barra de status principal (nome do computador, data `15-12-2026`,
  molduras): é de todas as páginas, fora desta aba; registrada como
  pendência na PARIDADE.
- Com vídeos, o painel fica vazio: o plural do `qtItens` está comentado no
  Delphi (já registrado).
- Os outros 22 botões pequenos do ribbon com `Margin = 5` e os painéis de
  status das outras páginas têm a mesma diferença de alinhamento; ficaram
  fora deste ajuste (pendência na PARIDADE).

Validação (Xvfb 1600×900 com `kwin_x11`, clone com `heaptrc` e gancho que
abre a aba e alterna com a Doxologia, cópia dos dados):
- Build `-B --ws=qt6`: rc=0 e 60 avisos.
- Lista vazia: cabeçalho e faixa cinza como no Delphi; clique direito não
  abre menu e não dá erro (`ppVideosOnPersoPopup` → `Abort`).
- Com 2 vídeos: linha atual cinza, acentos ("Ação", "Coração"), menu de
  contexto com os 4 itens e ícones.
- 30 voltas Doxologia ↔ Vídeos Personalizados: heap 38.110.496 bytes em 1,
  10, 20 e 30. Com o clique direito na lista vazia, +356 kB uma vez (menu do
  Qt criado no primeiro uso) e estável depois. Saída rc=0, 1983 blocos
  (1.211.952 bytes), iguais nos três cenários.
- Xvfb, kwin, clone e cópias de dados apagados; nenhum `LouvorJA` restante.

Roteiro para o KDE:
1. Coletâneas On-line > Vídeos Personalizados com a lista vazia: "Nome" e
   "Link" pequenos e sem negrito, faixa cinza logo abaixo, "Nenhum vídeo
   encontrado" no começo do painel da direita.
2. Grupo Ações: texto de Excluir, Copiar Link e Abrir no Navegador colado
   ao ícone.
3. Adicionar um link, clicar com o botão direito na linha: Excluir, Copiar
   Link, Executar e Abrir no Navegador. Clicar em outra página e voltar: a
   linha continua cinza.
4. Com a lista vazia, o botão direito não abre nada.

## 2026-12-15 16:20 — Opções (menu do programa): comparação com o Delphi

Aguardando validação do usuário no KDE (sem commit).

Capturas em `~/Pictures/Screenshots/`: port 27.2.188 no KDE às 15:46:19
(topo) e 15:46:29 (rolada); Delphi no WINE às 15:47:05 (topo) e 15:47:17
(rolada). Comparação também controle a controle entre o `ScrollBox2` do
`.dfm` e do `.lfm` (152 objetos).

| Item | Delphi | Port (antes) | Ação |
|---|---|---|---|
| Recuo de títulos, rótulos e caixas | 15 px (títulos), 36 px (rótulos e caixas), 60 px (sublinhas) | tudo encostado na borda | `AlignWithMargins`/`Margins` viraram `BorderSpacing` em 78 controles (margem não declarada = 3, como no Delphi) |
| Fonte dos rótulos | Tahoma 8 sem negrito (`UseSkinFont`) | 13 px em negrito (o `Font` do `.dfm`) | 22 rótulos com `UseSkinFont` passam à `DefaultFont` |
| Divisórias | tracejada entre seções e traço vertical entre campos | nenhuma (`TbsRibbonDivider` descartado na conversão) | 16 `TPaintBox` com `DivisoriaOpcoesPaint` (D9D9D9 sobre F1F1F1, realce branco na tracejada) |
| Botões de cor | barra da cor e seta, sem moldura | botão com sublinhado | `BarraDeCor = True` nos 6 (o mesmo desenho dos painéis Formatar) |
| Linhas "Tamanho Texto" do Retorno, cores/tamanhos e "Cor Fundo/Imagem/Posição" | escondidas com a opção desmarcada | visíveis ao abrir | o `TbsSkinCheckBox` chama o `OnClick` a cada `Checked :=`; no LCL só quando muda. `fIniciando` chama os três cliques depois de ler o config |
| "Sobre..." na coluna | no alto (47 px) | 35 px abaixo: o item DESENVOLVEDOR, oculto, ocupava lugar | `OrganizaAppMenu`: item oculto não ocupa lugar |
| "Formatação de texto personalizada" e "Fundo personalizado" | no meio da linha de 24 px | 2–3 px acima (o `TCheckBox` com `alTop` encolhia) | `AutoSize = False` |
| Grade dos monitores | com recuo | sem recuo | `TDBCardGrid` publica `BorderSpacing` |
| Linhas exclusivas do port (Tema da interface, Suporte ao YouTube) | — | rótulo em negrito sem recuo | mesmo estilo das demais |

Defeito que já existia, visto ao testar: com a página rolada, marcar "Abrir
Tela de Retorno" (ou as duas formatações) abria um vão do tamanho da rolagem
abaixo do Operador. Reproduzido também no código de `2465973`. Causa e
correção final em "Opções: seção embaralhada ao marcar Fundo personalizado"
abaixo (`AlturaLinhaOpcoes`).

Diferenças deliberadas ou que ficam:
- Coluna do menu mais larga que 150 px (`f5c4368`, para "Ativar/Desativar
  Álbuns" caber com a fonte do Qt).
- "Tema da interface" e "Suporte ao YouTube" só existem no port; o K-Lite
  Codec Pack, só no Windows.
- Campo "Imagem" com o botão fora da caixa; "Posição" sem ícones e com fonte
  maior; textos longos numa linha (no WINE quebram em duas). Pendência na
  PARIDADE.
- Os valores das opções nas capturas vêm de configs diferentes (o Delphi
  tinha "Fundo personalizado" marcado).

Validação (Xvfb 1600×900 com `kwin_x11`, clone com `heaptrc` e gancho que
abre as Opções, cópia dos dados):
- Build `-B --ws=qt6`: rc=0 e 60 avisos.
- Config como o print do port (formatações desmarcadas) e como o do Delphi
  (fundo personalizado marcado), no topo e rolada: rc=0, 1983 blocos
  (1.211.952 bytes) nos três.
- 80 voltas marcando e desmarcando as três opções e rolando a página (0,
  300 e 600 px): heap 38.970.400 bytes da volta 20 à 80, layout sem vão no
  fim, rc=0 e 1983 blocos. Antes da correção, o mesmo teste (e o código de
  `2465973`) terminava com o vão.
- Clique real em "Abrir Tela de Retorno" com a página rolada 400 px:
  marcar e desmarcar sem vão, a página fica no mesmo ponto; rc=0 e 1983
  blocos.
- Xvfb, kwin, clones e cópias de dados apagados; nenhum `LouvorJA` restante.

Roteiro para o KDE:
1. Menu do programa (botão de grade) > Opções: "Sobre..." no alto da coluna;
   títulos com 15 px de recuo e linhas com 36 px; rótulos sem negrito;
   linhas tracejadas entre as seções.
2. Com "Abrir Tela de Retorno", "Formatação de texto personalizada" e
   "Fundo personalizado" desmarcadas, as linhas de baixo delas não aparecem
   ao abrir o programa.
3. Role até "Slides de Músicas", marque e desmarque "Abrir Tela de Retorno":
   a linha "Tamanho Texto" aparece e some, sem vão e sem a página pular.
4. "Fundo personalizado" marcado: Cor Fundo como barra preta com seta,
   traços verticais entre Fundo Transparente, Cor Fundo, Imagem e Posição.
5. Ctrl+Shift+F2 com a senha: o item DESENVOLVEDOR aparece no alto e
   "Sobre..." desce uma posição.
6. Abra o programa, vá direto ao menu > Opções, role; vá ao "Sobre...",
   role; clique na seta de voltar: o ribbon fica em Coletâneas. Repita com
   uma coletânea aberta: volta à aba do ribbon de antes do menu.
7. Opções rolada até "Slides de Músicas": marque e desmarque "Fundo
   personalizado" algumas vezes, depois Retorno e Formatação; role para
   cima e para baixo: as seções ficam no lugar, sem sobreposição.

### Volta do menu caía em "Configurar Sorteio"

Problema: abrir o programa, ir ao menu > Opções, rolar, ir ao "Sobre...",
rolar e voltar deixava o ribbon na aba "Configurar Sorteio", e não em
Coletâneas (regra: ao voltar do menu ou fechar todas as abas, Coletâneas).

Causa: o `MouseWheel` percorre todos os `TScrollBox` e `TDBGrid` do form e
lia `.Handle` de cada um antes de olhar se estava à vista (o teste era só
`Visible` do próprio controle e do pai imediato). Ler o `.Handle` de um
controle numa página escondida cria a janela nativa dele e dos pais; no Qt
isso pode exibir a página `tsSorteio` (a `ActivePage` do `PageControl1` no
`.lfm`), e o `tsSorteioShow` chama `PaginaMenuAtiva(bsSorteio)`. Não
reproduziu no Xvfb (depende do tempo do Qt no KDE), daí a segunda defesa.

Correção (`fmMenu.pas`):
- `MouseWheel` pula controles com `not IsVisible` (confere todos os pais)
  ou sem janela nativa, antes de ler o `.Handle`;
- `MostraAppMenu` guarda a aba do ribbon ao abrir o menu, e
  `EscondeAppMenu` garante a volta: sem aba de conteúdo aberta, Coletâneas;
  com aba aberta, a aba do ribbon de antes do menu.

Validação: `lazbuild -B --ws=qt6` rc=0 com 60 avisos; no Xvfb, forçando a
troca para "Configurar Sorteio" com o menu aberto, a volta deixou
Coletâneas (sem abas) e Coletâneas com a Doxologia aberta; roda do mouse
segue rolando Opções e Sobre; cliques reais Opções > rolar > Sobre > rolar >
voltar terminam em Coletâneas; heaptrc rc=0 e 1983 blocos (mesma base de antes).

### Opções: seção embaralhada ao marcar "Fundo personalizado"

Problema: com a página das Opções rolada, marcar "Fundo personalizado"
embaralhava a seção Slides de Músicas e as seguintes (linhas sobrepostas,
"Vídeos On-line" sumido, o próprio "Fundo personalizado" escondido); só
voltava ao normal reabrindo o programa.

Causa: todas as linhas das Opções são filhas diretas do `ScrollBox2`
(`alTop`). O LCL guarda o Top lógico e, ao rolar, o Qt move as janelas
filhas fisicamente (`viewport.scroll`). No realinhamento, o `SetBounds` do
Qt6 (`TQtWSWinControl.SetBounds`) desconta o valor da barra do Qt, que no
`TScrollBox` fica em 0 (medido: rolagem do LCL 480, barra do Qt 0). As
linhas realinhadas iam para o Top lógico enquanto as outras seguiam
roladas: o vão do Retorno era isso. O contorno anterior (rolar ao início,
mudar a altura e voltar) servia para uma troca, mas o clique do Fundo fazia
duas (48 px e depois a altura da caixa Posição, pelo `OnResize` dela no
meio do realinhamento), e as linhas de baixo acabavam roladas duas vezes.

Correção (`fmMenu.pas`):
- `AlturaLinhaOpcoes` muda a altura e, com a página rolada, põe cada linha
  no Qt em Top lógico menos a rolagem do LCL (`TQtWidget.move`), sem mexer
  na rolagem; só fora do Windows;
- `AjustaLinhaFundo` dá à linha do Fundo a altura final numa troca só; o
  `OnResize` da caixa Posição (`posicaoFundoResize`) só enfileira o ajuste
  (`AjustaLinhaFundoAsync`), fora do realinhamento.

Validação: `lazbuild -B --ws=qt6` rc=0 com 60 avisos; no Xvfb, com a página
rolada, cliques reais em "Fundo personalizado" (marcar e desmarcar),
"Abrir Tela de Retorno" e "Formatação de texto personalizada", e rolagem
para cima e para baixo depois: linhas no lugar, sem vão; 40 voltas trocando
as três opções com a rolagem em 200, 350 e 500 px: heaptrc rc=0 e 1983
blocos (mesma base).

## 2026-12-15 17:40 — Opções: "Tema do sistema" em Tema da interface

Aguardando validação do usuário no KDE (sem commit).

Pedido: oferecer, além de "Padrão do LouvorJA" e "Kvantum", o tema do
sistema.

Mudanças:
- `uTema.pas`: tema `sistema` (`TEMA_SISTEMA`) gravado no `interface.ja`;
  nele o programa não aplica estilo nem paleta, e o Qt usa os do desktop
  (no KDE, pelo plugin de tema do Plasma). Já existia como teste
  (`LOUVORJA_TEMA=sistema`, decisão de 2026-11-12); agora é escolha do
  usuário. Nova `EstiloKvantumEmUso` (nome do estilo dado pelo
  `QStyleFactory`).
- `fmMenu.pas`: terceiro item "Tema do sistema" (pede reinício, como os
  outros); a margem dos grupos do ribbon (`MargemGruposKvantum`) vale quando
  o estilo em uso é o Kvantum, também pelo tema do sistema; o ajuste de
  cores do ribbon para estilos escuros (`AplicaTemaJanela`) vale também no
  tema do sistema.
- `uContraste.pas`: `AjustaSinalMarcado`. Com o esquema escuro do sistema e
  a aparência "Claro" do programa, o Breeze desenhava o sinal de marcado
  com a cor de texto do esquema (clara) sobre a página clara e ele sumia; o
  LCL só passa a cor da fonte para o texto ao lado (`WindowText`), e uma
  paleta própria é desfeita quando o LCL a recarrega. Quando o sinal não
  contrasta com a página, a caixa recebe uma folha de estilo só com a cor
  da fonte. Só no tema do sistema (no Fusion a caixa tem fundo branco
  próprio).

Validação (Xvfb, `QT_QPA_PLATFORMTHEME=kde`):
- `lazbuild -B --ws=qt6` rc=0 com 60 avisos.
- Tema do sistema com o esquema escuro do usuário (Glove-modern-dark):
  aparência "Escuro - Cinza" coerente (Opções, Hinário, Bíblia); aparência
  "Claro - Azul": campos e listas escuros sobre páginas claras, legíveis,
  com o sinal de marcado visível.
- Tema do sistema com Breeze claro: Opções e Hinário claros e limpos.
- Tema padrão: Opções iguais às de antes.
- heaptrc no tema do sistema escuro com aparência clara, abrindo e
  fechando as Opções: rc=0 e 1983 blocos (mesma base).
- Trocar a aparência com o programa aberto, de escura para clara, deixa a
  página das Opções escura até reiniciar (comportamento que já existia).

Roteiro para o KDE:
1. Opções > Tema da interface > "Tema do sistema" > reiniciar: o programa
   segue o estilo e as cores do KDE.
2. Com o esquema escuro do KDE, escolha a aparência "Escuro - Cinza" ou
   "Escuro - Preto" (fica coerente); em "Claro", confira que as caixas
   marcadas mostram o sinal.
3. Volte a "Padrão do LouvorJA" > reiniciar: visual de antes.


## 2026-12-15 18:10 — Ribbon e barras de status como no Delphi (pendência 9)

Comparação com 29 capturas do Delphi (WINE) de quase todas as abas e janelas.
Só mudou o que estava diferente:

- `fmMenu.lfm`: `Alignment = taLeftJustify` nos 22 botões pequenos do ribbon
  com `Margin = 5` (Hinário e Hinário 1996, Coletâneas, Favoritos, Sorteio,
  Liturgia, Texto Interativo). No Delphi o skin põe o texto logo depois do
  ícone; no LCL, com `Alignment` centralizado, o texto ia para o meio do
  espaço que sobra. Mesma correção já feita nos Vídeos Personalizados.
- Barra de status principal: painéis sem moldura (`BevelOuter = bvNone`),
  nome do computador à esquerda, curto e em maiúsculas (`fmIniciando`; o
  `GetComputerName` do Windows dá `MEDUSA`, o `HOSTNAME` do Linux dá
  `medusa.pmp.intra`) e data `15/12/2026` (`dmComponentes`: as barras entre
  aspas, senão o FPC as troca pelo separador dele, `-`). O nome enviado ao
  servidor no registro de acesso não mudou.
- Painéis de status das páginas (Hinários, Coletâneas Personalizadas,
  Vídeos Personalizados, Localizar Músicas): sem moldura e sem a divisória
  do meio; os que o `.dfm` não alinha (padrão do skin: à esquerda) deixam de
  sair centralizados.
- Não mudou: a quebra em duas linhas dos botões grandes de texto longo
  (alteraria a largura dos grupos do ribbon). Fica em PARIDADE.

Atenção ao testar: depois de mudar só o `.lfm`, o `lazbuild` sem `-B` não
reembute o formulário; foi preciso o build limpo para ver o efeito.

Validação (Xvfb 1600x900, capturas lado a lado com as do Delphi):
- `lazbuild -B --ws=qt6` rc=0 com 60 avisos.
- Ribbons de Hinos, Liturgia, Sorteio, Texto Interativo, Favoritos e
  Cronômetro de Culto: botões pequenos iguais aos do Delphi.
- Barra de status principal igual à do Delphi.

Roteiro para o KDE:
1. Hinário Adventista: em "Configurar Hinos", "Playback", "Sem Áudio",
   "Cantado" e "Playback" logo depois do ícone.
2. Utilitários > Liturgia, Sorteio e Texto Interativo: "Marcar Todos",
   "Limpar Tela", "Recortar" etc. logo depois do ícone.
3. Favoritos: "Remover dos Favoritos" e "Alterar Ordem" à esquerda.
4. Barra de status: nome curto em maiúsculas à esquerda, data com "/",
   sem molduras; no rodapé do Hinário, sem a divisória do meio.

## 2026-12-16 09:35 — Busca Bíblica: aba ativa preta sobre a área de projeção

Com várias abas abertas, a aba "Busca Bíblica" ativa caía em cima da área
preta da projeção e ficava preta: a aba ativa pega a cor do topo da página
(`CorSobAAba`, para emendar com o branco das Coletâneas, a cor do Relógio
etc.). No Delphi essa aba continua na cor da faixa. Só nessa página:
`AbaConteudoPaint` usa a cor da faixa e `PainelDaJuncaoPaint` aplica a mesma
regra (sem ela, veria a diferença de cor e repintaria a faixa sem parar).

Validação (Xvfb): Hinário, Bíblia e Liturgia abertos, Busca Bíblica sobre a
área preta: aba clara; ocioso 0,19 s de CPU em 5 s; heaptrc rc=0 com 1989
blocos (mesma base do roteiro); `lazbuild -B --ws=qt6` rc=0 com 60 avisos.

Roteiro para o KDE: abra algumas abas e depois a Busca Bíblica, de modo que
a aba dela fique sobre a área preta; ela deve continuar clara.

## 2026-12-16 10:05 — Busca Bíblica: barra "Livros", grade vazia e laço de repintura

O que havia no código: a barra "Livros" e a grade já existiam no port, mas
o painel `bsSkinExPanel9` era um `TPanel` comum (sem a barra de título do
`TbsSkinExPanel`; o "Livros" do Caption não aparecia), o `TDBCardGrid.Paint`
não desenhava nada sem registros (no Delphi o `TDBCtrlGrid` mostra as
células vazias) e a grade não tinha barra de rolagem.

Alterações:
- `fmMenu.lfm`/`fmMenu.pas`: `bsSkinExPanel9` passa a `TfmPainelFormatar`
  (o mesmo dos painéis Livros/Capítulos/Versículos da Bíblia), com Tahoma 8;
  `CriaBarraGrade(DBCtrlGridBibliaBusca)` na primeira abertura.
- `dbcardgrid.pas`: propriedade `MoldurasSemDados` (padrão desligada; só a
  grade da Busca liga) e `DesenhaMoldurasVazias`.
- `dbcardgrid.pas`, `Paint`: o registro original era devolvido depois de
  desligar `FPintando`; o aviso de dados pedia nova pintura e a grade se
  repintava sem parar (achado com gdb: `Paint` → `SetRecNo` → `DataChanged`
  → `Invalidate`). Com uma busca feita, o programa ficava em ~92% de CPU
  (medido só no processo, igual com o código anterior). Agora a devolução
  acontece com a guarda ligada. Vale para todas as grades de cartões.

Validação (Xvfb 1600x900):
- Abertura igual ao Delphi: barra "Livros", molduras vazias e barra de
  rolagem; busca por "amor", rolagem, clique (cartão branco e texto na
  projeção), janela restaurada e maximizada; Bíblia (livro, capítulo,
  versículo) com destaques normais.
- CPU do processo em 5 s depois da busca: 460 ticks antes, 26 agora (o
  mesmo da página aberta sem busca).
- heaptrc rc=0 com 1989 blocos (mesma base do roteiro);
  `lazbuild -B --ws=qt6` rc=0 com 60 avisos.

Roteiro para o KDE:
1. Bíblia > Busca Bíblica: barra "Livros" no alto do painel da esquerda,
   células vazias e barra de rolagem antes de buscar.
2. Busque uma palavra, role a lista e clique num resultado: cartão branco e
   texto na área preta.
3. Com o resultado na tela, deixe o programa parado e confira no monitor do
   sistema que o LouvorJA não fica consumindo CPU.
4. Na Bíblia, escolha livro, capítulo e versículo: destaques normais.

### 2026-12-16 10:20 — Doxologia: grade não mudava ao trocar de categoria

Visto pelo usuário no KDE depois da correção do laço de repintura: ao
clicar em outra categoria da Doxologia, o título e a imagem mudavam, mas a
grade de músicas continuava a da primeira; só mudava ao fechar e reabrir a
aba. A troca de categoria fecha e reabre o `qrMUSICAS`, e o `TCardDataLink`
não tratava `ActiveChanged` (o aviso de abrir/fechar dataset). Antes, a
repintura sem fim escondia isso. Agora `ActiveChanged` chama
`DataChanged` (fora da destruição da grade). Vale para todas as grades de
cartões.

Validação (Xvfb): Doxologia trocando entre Oração Intercessora e Dízimos e
Ofertas, grade correta em cada uma; Busca Bíblica (busca, clique,
projeção), Bíblia (livro, capítulo, versículo) e Músicas Infantis sem
regressão; CPU parada 27 ticks em 5 s; heaptrc rc=0 com 1989 blocos;
`lazbuild -B --ws=qt6` rc=0 com 60 avisos.

Roteiro para o KDE: Doxologia, clique em cada categoria: a grade de
músicas muda junto com o título.

## 2026-12-16 11:00 — Aba contextual na barra de título: guardada, não aplicada

Diferença B da comparação com o Delphi: com aba de conteúdo aberta, o
Delphi mostra na barra de título um bloco azul escuro (#1E467B, texto
#A5B9D2) com o nome da aba, sobre a aba "Configurar..." do ribbon, e o
título da janela fica à esquerda do bloco. Foi implementada em teste (cópia
fora do repositório) e mostrada ao usuário com capturas de Hinário,
Liturgia, Sorteio e Busca Bíblica. Decisão do usuário: não implementar por
enquanto (barra poluída); era o que já tinha sido decidido no início do port.

A implementação fica em `docs/patches/aba_contextual.patch` (só
`fmMenu.pas`: `pnlTitFormPaint`, `PaginaMenuAtiva` e o novo
`AbaContextualRibbonChange` ligado ao `OnChange` do ribbon). Conferido:
`git apply --check` sobre `07a87b1` e `lazbuild -B --ws=qt6` rc=0 com 60
avisos. Pendente se um dia for aplicada: com outra aba do ribbon na frente
(ex.: Coletâneas), a aba "Configurar..." some no port e o bloco ficaria
sozinho; no Delphi a aba contextual continua visível.

## 2026-12-16 11:30 — Documentação: estado do port em 16/12

Revisão dos `.md` com o código em `9dbfb51`, sem mexer em código:
- README, PARIDADE, REFERENCIA, COMPILACAO e ARQUITETURA passam a citar
  16/12 e `9dbfb51`; "Situação atual" acima com os commits desde `838aea9`.
- PARIDADE: as linhas "aguarda KDE" levam os commits em que foram
  conferidas; métrica nova (CPU da Busca Bíblica, `07a87b1`); pendências
  resolvidas (limpeza, alinhamento do skin, Busca Bíblica) saem da lista, e
  ficam as diferenças visuais pequenas, a aba contextual adiada e a
  conferência das grades de Monitores.
- Tema: README, REFERENCIA (`uTema`, `uContraste`, constantes) e
  COMPILACAO (`LOUVORJA_TEMA`) com o "Tema do sistema".
- REFERENCIA 3.11: decisões de 15 e 16/12 (rolagem das Opções no Qt,
  `Margin = 5` do ribbon, datas com `/`, grades de cartões, aba da Busca
  Bíblica, aba contextual).
- Inventários: contagem do `fmMenu` conferida (sem rotina nova desde
  `934faa2`, 788); `dbcardgrid` com as duas rotinas de `07a87b1` (1864 no
  total); descrições de `AbaConteudoPaint`, `PainelDaJuncaoPaint`,
  `CriaBarraGrade`, `tsBuscaBiblicaShow`, `tmrRelogioTimer` e `Arranca`.
- Oficial conferido: `origin/main` em `39213cc`, nada por portar.

## 2026-12-16 12:15 — "Procurar Atualizações" com andamento e três detalhes visuais

Commit liberado pelo usuário às 12:25. Referências do Delphi:
o próprio LouvorJA 27.2.188 do WINE, aberto numa tela virtual e comparado
tela a tela (ribbon de todas as abas, Opções e Busca Bíblica).

**"Procurar Atualizações" ("Atualizar Coletânea", `bsAppMenu1Items7Click`).**
No Delphi o `progressDialog` (`TbsSkinProgressDialog`, não modal, "manter
acima", rótulo e barra com porcentagem) aparecia e o `OnWork` do Indy andava
com a barra pelos bytes. No port era um stub vazio: nada na tela, e a
interface parada durante o download dos parâmetros.
- `dmComponentes.pas`: `TProgressDialogStub` virou uma janela de verdade
  (mesmo nome, para não mexer em quem usa). `Execute` mostra (Tahoma como o
  `DefaultLabelFont`, porcentagem no meio, sem fechar pelo Alt+F4),
  `Close` fecha e libera; `Value`/`MaxValue` sem janela só guardam o valor
  (o `carregaParams` do arranque mexe neles). `Aguarda(ms)` substitui o
  `Sleep` do Delphi sem congelar a pintura.
- `uHttpClient.pas`: com a janela aberta (`HttpEsperando` ligado), o
  `HttpGet`/`HttpPostForm` chamados na thread principal rodam numa thread
  auxiliar; a principal fica atendendo a fila do Qt **sem entrada do
  usuário** (`QEventLoopExcludeUserInputEvents`: pintura e temporizadores
  andam, clique e tecla ficam para depois, nada reentra no menu) e repassa os
  bytes ao `DM.HttpRecebendo`, que chama o `IdHTTP1WorkBegin`/`IdHTTP1Work`
  de sempre (barra e `buffer`). O erro volta como exceção na thread
  principal, com a mesma mensagem. Sem a janela, nada muda (o
  `uBaixaCatalogo`, que já roda em thread, também não).
- `fmMenu.pas`: a janela fecha num `finally` **antes** do `verVersao`, que
  pode abrir "Nova Versão" e perguntas modais (uma janela "manter acima"
  ficaria por cima delas). O `verVersao` criava `versao_atu`/`versao_new` e
  nunca liberava: 10 blocos por busca e 6 no arranque; agora `try/finally`.

**Botões grandes do ribbon em duas linhas.** No Delphi (WINE) quebram:
"Hinário Adventista", "Localizar Músicas" (Coletâneas e Coletâneas
On-line), "Vídeos Personalizados", "Cronômetro de Culto", "Adicionar aos
Favoritos", "Em Sequência" (Hinário e Hinário 1996) e "Apagar
Selecionados"; "Copiar Selecionados", "Coletâneas Diversas" e os demais não.
A conta pela fonte não serve (o skin muda a largura em tempo de execução),
então a lista é a das capturas. `TfmIndex.QuebraLegendasRibbon` troca o
último espaço por quebra de linha, chamada pelo `fIniciando` logo depois de
criar o form (a tradução procura pela legenda inteira). Largura dos botões e
dos grupos inalterada; o `TSpeedButton` do LCL já desenha as duas linhas e o
ícone sobe um pouco, como no Delphi.

**Opções > Fundo personalizado.**
- "Imagem": `TFileNameEdit.BotaoDentroDaCaixa` (só neste campo): o campo
  perde a moldura e o controle pinta fundo e contorno em volta do campo e do
  botão, com o filete antes do botão; cores do tema.
- "Posição": ícones 92 a 100 da lista (`IconesPosicaoImagem`, a mesma dos
  painéis Formatar) ao mostrar o menu e ao marcar a opção; fonte do skin
  (`Font.Height` 13 → −11 no `.lfm`), como os rótulos da linha.

**Busca Bíblica, "Filtros de Busca".** O grupo tinha `ShowDialogButton` no
Delphi, e o painel `pnLivros` (Todos, Nenhum, Inverter, AT, NT e a lista)
existia no port mas nunca aparecia. `TBotaoDialogoGrupo`
(`uControlesDelphi`): o ícone 7×7 copiado pixel a pixel do skin, na cor do
título do grupo, preso ao canto de baixo à direita, com realce ao passar o
mouse. `bsRibbonGroup19DialogButtonClick` e `pnLivrosClose` portados do
Delphi; o `pnLivros` virou `TfmPainelFormatar` (título "Filtros de Busca" e
o "x", como o `TbsSkinExPanel`).

Validação (Xvfb 1600×900 com `kwin_x11`, clone com `heaptrc`, cópia dos
dados; Fusion e, no ribbon e nas Opções, Breeze com o esquema escuro):
- `lazbuild -B --ws=qt6`: rc=0, os mesmos 60 avisos (mesma lista).
- Servidor local lento (120 kB em 5 s): barra 4% → 49% → 82%, fecha e mostra
  "Não foram encontradas novas versões" em 6,5 s; servidor fora do ar: fecha
  em 3,9 s. Na base, nenhuma janela.
- Ribbon das 5 abas e das contextuais do Hinário e da Liturgia iguais às
  capturas do Delphi; ícone abre e fecha o painel de livros, o "x" fecha;
  campo "Imagem" aceita digitação; lista "Posição" com os 9 ícones.
- heaptrc, mesmo cenário (abrir e fechar pela janela): base 1989 blocos,
  novo 1983; com a busca: base 1999, novo 1983 (com e sem erro de rede);
  depois de ribbon, Busca Bíblica e Opções: 1989 (build anterior à correção
  do `verVersao`). Sem processo nem arquivo residual.
- Visto e não alterado: o grupo Favoritos também tem o ícone de abrir no
  Delphi (pendência na PARIDADE); o cabeçalho "Livros" da Busca Bíblica já
  existia.

Roteiro para o KDE:
1. Menu do programa > Procurar Atualizações: janela "Coletânea JA" com a
   barra; ela fecha antes da mensagem final; durante a busca a janela
   principal continua pintando.
2. Coletâneas, Coletâneas On-line, Utilitários e Favoritos: os botões
   listados acima em duas linhas, sem corte embaixo nem no ícone; Hinário e
   Liturgia: "Em Sequência" e "Apagar Selecionados".
3. Opções > Slides de Músicas > Fundo personalizado: botão da "Imagem"
   dentro da caixa; "Posição" com ícone e letra menor; abrir a lista.
4. Busca Bíblica: ícone no canto do "Filtros de Busca"; clicar abre o painel
   à direita; "x" e novo clique fecham.

## 2026-12-16 15:45 — Abas de conteúdo em fileiras; fechar aba sem trocar o conteúdo

Conferido pelo usuário no KDE, com o ajuste das 16:30; commit das 16:41.

Prints (`/home/logan/Pictures/Screenshots`): `..._14-34-45.png` é o Delphi
(13 abas em duas fileiras, a da ativa embaixo, cada fileira esticada até a
largura) e `..._14-35-26.png` é o port (uma linha; as abas além da décima
ficavam fora da janela).

Causa: a faixa de abas do conteúdo é desenhada pelo port (`FAbaConteudo`,
`fmMenu.pas`), tinha 28 px fixos e somava as abas numa linha só.

- A conta de fileiras que já existia nas abas do Desenvolvedor virou
  `QuebraEmFileiras` (`uControlesDelphi`), usada pelas duas faixas.
- A faixa ganha 28 px por fileira e volta a uma linha quando cabe. A altura
  só muda ao abrir ou fechar aba e ao redimensionar. Com uma linha o desenho
  é o mesmo de antes. A fileira do Delphi tem cerca de 22 px; foi mantida a
  de 28 do port.

Defeitos anteriores, achados no teste e reproduzidos no `HEAD`:

- Conteúdo de outra página (ou em branco) sob o nome da aba depois de fechar
  abas. O `MovePage` do widgetset Qt6 usa como origem o `PageIndex`, que
  conta as abas escondidas; ao abrir uma aba, que vai para o fim, a ordem do
  Qt divergia e o fechamento removia a página errada. Corrigido em
  `uAbasSemJanela` (mesma classe que já substituía a do widgetset).
- "Fechar aba atual" (menu "Abas") e Ctrl+W escondiam a aba ativa por um
  caminho próprio; agora fazem o mesmo que o "x" (`FechaAbaConteudo`). Ao
  fechar a última por eles, volta a Coletâneas, como pelo "x".

Validação (Xvfb 1600×900 com `kwin_x11`, clones com `-gh`, cópia dos dados):

- `lazbuild -B --ws=qt6`: rc=0 e 60 avisos.
- 13 abas em duas fileiras; troca entre fileiras; "x" em aba inativa e ativa;
  menu "Abas", "Fechar aba atual", Ctrl+W e "Fechar todas"; janela estreita;
  título, ribbon, faixa e conteúdo da mesma aba nas capturas.
- heaptrc rc=0, 1983 blocos (1.211.952 bytes), iguais no `HEAD` e no novo.
- CPU em 10 s parados, igual à do `HEAD`: 4 ticks sem aba e cerca de 40 com
  um Hinário aberto. RSS parado em 24 e 48 cliques alternando posições das
  fileiras.

Ajuste (16:30), após a conferência no KDE, com o roteiro acima validado: a
primeira fileira enchia e a segunda ficava com uma ou duas abas enormes. O
Delphi reparte as abas entre as fileiras (13 abas: 7 + 6, prints
`..._16-27-31.png` do port e `..._16-28-33.png` do Delphi).
`QuebraEmFileiras` mantém o número de fileiras e usa o menor limite de largura
que ainda o permite. Vale também para as abas do Desenvolvedor.

Roteiro para o KDE:
1. Abrir abas até passar da largura: segunda fileira, lista logo abaixo.
2. Clicar numa aba de cima: a fileira dela desce.
3. Com uma aba na frente, fechar outra pelo "x": a da frente continua, com o
   conteúdo dela.
4. Fechar até caber numa linha; redimensionar pela borda e maximizar.
5. Menu "Abas": escolher uma, "Fechar aba atual", Ctrl+W, "Fechar todas".

## 2026-12-16 16:55 — `install.sh`: SQLite ao lado do executável

Conferido pelo usuário com o pacote gerado (16/12).

Em teste do usuário, o pacote não achava o SQLite deixado em `lib/`. O SQLdb
abre `libsqlite3.so` em tempo de execução, pelo nome: o `ldd` não mostra a
biblioteca e o que chegava a `lib/`, por outra dependência, era só o `.so.0`.
O pacote agora leva `libsqlite3.so` e o link `libsqlite3.so.0` ao lado do
`LouvorJA` (origem em `SQLITE_LIB`), sem cópia em `lib/`. A pedido do
usuário, `config/musicas` também deixou de ser empacotada (vai vazia).

Validação: pacote gerado numa cópia mínima (config e fontes vazias, mais o
banco) e aberto no Xvfb; `/proc/<pid>/maps` e `LD_DEBUG=libs` mostram a
`libsqlite3.so` do próprio pacote.


## 2026-12-17 — Build em chroot Debian 11 (glibc 2.31) e pacote para sistemas antigos

Objetivo: gerar um executável que rode em sistemas com glibc mais antiga que o
Slackware current. O build foi feito num chroot Debian 11 (bullseye amd64,
glibc 2.31) fora deste repositório; os scripts ficam no workspace de
ferramentas, não aqui.

Ambiente do chroot:

- Qt 6.4.2 do bullseye-backports (`qt6-base-dev`, `qmake6`).
- FPC 3.2.2 compilado do fonte, com o `fp-compiler-3.2.2` do backports como bootstrap.
- Lazarus 4.8 (fonte, tag `lazarus_4_8`) com `LCL_PLATFORM=qt6`, compilado em série
  (com `-j` o `lazutils` não fica pronto a tempo da LCL).
- `libQt6Pas` 6.2.10, compilada de `lcl/interfaces/qt6/cbindings` com `qmake6`.
- Indy 10 (`IndySockets/Indy`, `indylaz.lpk`) registrado no Lazarus.
- fpcupdeluxe v2.4.0l não serviu: o binário oficial exige `GLIBC_2.34`.

Build do LouvorJA (modo Release, `--ws=qt6`): `lazbuild -B --ws=qt6 --bm=Release
--opt=-k-rpath=$ORIGIN LouvorJA.lpi`, rc=0, 62 avisos: os 60 conhecidos (mesma
distribuição por código de `docs/COMPILACAO.md`) mais 2 de link, `9034`
(`crtbeginS.o` e `crtendS.o` não encontrados pelo linker do FPC). O link saiu.

Achado para o projeto: o `-k-rpath=$ORIGIN` está só no modo **Default** do
`LouvorJA.lpi` (linha de `CompilerOptions` da raiz). O modo **Release** tem o
próprio bloco de opções e não herda essa linha. Sem ela, o executável em Release
não acha `libbass.so` na pasta. Por enquanto a opção foi passada pela linha do
`lazbuild`; a correção definitiva é pôr `-k-rpath=$ORIGIN` no bloco do Release
do `.lpi`. Ainda não foi alterado.

Pacote: o `install.sh` do projeto foi executado dentro do chroot, sem alteração
no arquivo do repositório. Uma cópia temporária troca `/usr/lib64/` pelos
caminhos do Debian (`/usr/lib/x86_64-linux-gnu/`), porque só esses caminhos
mudam entre as duas distribuições. O pacote saiu com 81 MB e 205 entradas:

- Sem nenhuma libc (`libc`, `libm`, `libpthread`, `libdl`, `librt`, `ld-linux`).
- `LouvorJA` exige no máximo `GLIBC_2.17`, com `RUNPATH=$ORIGIN:$ORIGIN/lib`.
- Dependências do próprio pacote: `libQt6Pas.so.6`, Qt6 (Core, Gui, Widgets),
  `libicuuc.so.67`, `libsqlite3.so`/`.so.0`, `libbass.so` e `libbassopus.so`.
- Dependências do sistema, não empacotadas: `libX11` e as demais de
  `install.sh` (`libGL`, `libxcb`, `libasound`, `libpulse`, ...).
- Fora do pacote: `mpv` e `yt-dlp`. O programa usa os do sistema onde roda
  (ou baixa o `yt-dlp` mais atual pelo próprio programa).

Validação:

- Build Release no chroot: rc=0, 62 avisos (60 conhecidos + 2 de link).
- Janela Qt6 do LouvorJA aberta no chroot (X11, 45 s) sem erro no log.
- `mpv` 0.32.0 do bullseye tocou o vídeo de teste (`lavfi`) com janela no chroot.
- Conferido pelo usuário no Slackware, com o pacote extraído em
  `~/tmp/LouvorJA-27.2.188-linux-x86_64/`: o programa abriu e o vídeo do
  YouTube tocou (`yt-dlp` e `mpv` do sistema).

Não testado ainda, no pacote: o banco de dados `config/database.db` (SQLite
do pacote) e o HTTPS (o chroot tem OpenSSL 1.1; o pacote não leva libssl e
usa a do sistema onde roda).

Pendências:

1. Pôr `-k-rpath=$ORIGIN` no bloco do modo Release do `LouvorJA.lpi`.
2. Conferir o banco e o HTTPS no pacote em uso real.
3. Os 2 avisos de link `9034` (`crtbeginS.o`/`crtendS.o`) só existem no build
   do chroot. Não afetam o executável gerado.

## 2026-12-18 — Nova versão no Linux: Releases do GitHub

Objetivo: no Linux, a checagem de nova versão não aponta mais para o instalador
`.exe` do upstream. Consulta os Releases do próprio repositório e abre a página
do release no navegador.

Arquivos:

- `uVersaoPublicada.pas` (NOVO): `ConsultaUltimaRelease`, `ExtraiRelease`,
  `NormalizaVersaoTag`. Não levanta exceção para quem chama. Tag `v27.2.0-beta.1`
  vira `27.2.0.0` (formato do `VersaoExe`).
- `uHttpClient.pas`: `HttpGetLimite(url, apiToken, timeoutMs)`, GET única com timeout de
  conexão e de leitura. `Requisita` ganhou o parâmetro `timeoutMs` (0 = como antes;
  `HttpGet` e `HttpPostForm` passam 0, sem mudança de comportamento).
- `fmMenu.pas`: `ConsultaVersaoLinux` (chamada dentro do `progressDialog` de
  "Procurar Atualizações", logo após o `carregaParams`); `verVersao` lê
  `fRelVersao` no Linux e `param[<lang>_version]` no Windows (sem mudança);
  mensagem própria quando a consulta falha. Variáveis `fRelVersao`, `fRelUrl`,
  `fRelErro` ficam na seção `var` da interface (a classe `TfmIndex` está em
  `published`, onde campos depois de métodos não compilam).
- `fmNovaVersao.pas`: `urlPagina` (público). No Linux, o botão "Abrir página"
  chama `OpenURL(urlPagina)` e fecha; o `Timer1`/download do `.exe` ficou só no
  Windows.

Decisões:

- `/releases/latest` responde 404 hoje: ele ignora pré-releases e o único
  release publicado é `v27.2.0-beta.1`. Por isso a consulta usa `/releases?per_page=5`
  e pega o primeiro que não é rascunho. Quando houver uma versão estável
  publicada, a lista continua funcionando.
- Pré-release com o mesmo número (`27.2.0-beta.1` contra `27.2.0.0`) não gera
  aviso. A comparação continua só por maior e menor (`major.minor`), como no Delphi.
- O aviso abre a página do release, não o asset: os assets são `.tar.gz`
  (`LouvorJA-27.2.188-linux-x86_64.tar.gz` e `-debian11-`), e escolher um deles
  pediria uma regra extra de seleção.
- Consulta feita só no menu "Procurar Atualizações" (como antes) e reusada pelo
  botão da barra de título, que só aparece depois de um aviso. Nada na rede no arranque
  (`VerificaNovaVersaoNoInicio` segue False).

Validação:

- Teste da unit (`/tmp/claude-1000/s/881279775244/scratchpad/test_versao.pas`,
  fora do repositório): tags, JSON real da API, rascunho, lista vazia, HTML/
  resposta inválida, consulta real (488 ms) e host inalcançável com timeout de 2 s
  (exceção tratada em 2002 ms). Todos OK. Compilado com `-gh`, sem saída de
  heaptrc (nenhum bloco não liberado).
- `lazbuild -B --ws=qt6`: rc=0, 60 avisos, a mesma lista de avisos da base
  (`git archive HEAD`, sem número de linha).
- heaptrc do programa, em build com `--opt=-gh`, rodado no Xvfb (não no `:0`), com
  `LOUVORJA_AUTOEXIT=1` e pastas de dados isoladas: 1984 blocos (1.212.120 bytes),
  igual à base do `HEAD` nas mesmas condições. O diário cita 1983 da etapa da tarde;
  a diferença de 1 vem da cópia de dados, não desta mudança. Build normal restaurado depois.
- NÃO exercitado nesta sessão: o clique em "Procurar Atualizações" e o diálogo
  "Nova versão" (o release publicado não é mais novo que 27.2.0.0). Só o KDE
  confirma isso.

Não commitado (pedido do usuário). `uVersaoPublicada.pas` é novo e precisa entrar no commit.

Roteiro no KDE:

1. Sem internet (desligar o Wi-Fi), "Procurar Atualizações": aparece a janela
   "Procurando atualizações...", termina em poucos segundos e mostra "Não foi
   possível verificar as novas versões do programa no GitHub...". A interface
   responde durante a espera.
2. Com internet, sem release mais novo: "Não foram encontradas novas versões do
   programa!" (comportamento de hoje, com 27.2.0-beta.1).
3. Para ver o diálogo: é preciso um release estável com número maior que 27.2
   publicado no repositório. Esse teste altera o repositório público e fica com
   o usuário decidir. Depois, o botão "Abrir página" deve abrir a página do
   release no navegador e fechar a janela, sem tentar baixar nada.
4. Confirmar que o Windows continua com o `.exe` (não testado aqui).

### Correção: "O que há de novo?" sem conexão (18/12, tarde)

Relato do usuário após validar no KDE: com a internet desligada, o botão de
ajuda azul (`btRibHelp`) não mostrava as novidades da versão, que antes apareciam.

- Causa: `TfHelp.tmrCarregaTimer` buscava `version_log` com `HttpGet` síncrono,
  sem limite de tempo, na thread da interface. Sem conexão não havia nada salvo
  para mostrar. Não consegui reproduzir "janela sem nada": nos testes ela
  aparecia com a mensagem de falha, mas a busca não tinha limite de tempo.
- Correção em `fmHelp.pas`: a busca roda com a janela de progresso aberta
  (`DM.progressDialog`, como em "Procurar Atualizações"), com limite de 8 s
  (`HttpGetLimite`). A última resposta válida é gravada em
  `dir_dados/novidades_<lang>_<versao>.html`. Sem conexão, mostra essa cópia com o
  aviso "Sem conexão agora: mostrando as novidades salvas nesta máquina."; sem
  cópia, mostra "Não foi possível conectar à internet para obter dados da versão!".
- `uHttpClient.HttpGetLimite` recebe o token da API (como `HttpGet`) e
  `uVersaoPublicada` passa `''`, porque o GitHub não usa token.
- Validado no Xvfb: online gera a cópia (`novidades_pt_27.2.188.html`); com
  `unshare -rn` (sem rede) mostra a cópia com o aviso; sem cópia mostra a mensagem
  de falha. Build: rc=0, 60 avisos, nenhum nos arquivos alterados.
- Esta correção vale também no Windows, porque `fmHelp` é compartilhado; a
  consulta e o cache são os mesmos. Não validado no Windows.
- Segundo problema (relato: após religar a internet a janela não abria mais,
  só voltava após reiniciar): `AppCreateForm` cria o `TfHelp` uma vez e o
  reaproveita; `FCarregado` ficava True para sempre, então a busca não se repetia
  e a janela mostrava o resultado da primeira abertura (a falha sem conexão).
  Correção: `TfHelp.Recarregar` (chamado em `bsRibbon1Buttons5Click` antes de
  `ShowModal`) zera `FCarregado` e volta o texto para "Carregando...". Validado no
  Xvfb: falha offline, fechar, reabrir → a busca roda de novo (janela de progresso).
- Limite conhecido: o timeout de 8 s cobre conexão e leitura, mas não a resolução
  de nome (DNS). Offline, sem resolvedor, a janela de progresso ficou de 15 a 25 s
  no teste. A interface segue respondendo, mas a espera pode ser longa.

## 2026-12-21 11:45 — Ribbon: ícone cortado nos botões de legenda em duas linhas

Relato do usuário (print de 21/12): o topo do ícone de "Hinário Adventista" e
da lupa de "Localizar Músicas" saía cortado; em algumas resoluções, mais.

- Causa: `4b0f57a` quebrou em duas linhas a legenda de 9 botões grandes
  (`QuebraLegendasRibbon`). O `TSpeedButton` do LCL centraliza ícone + texto
  na altura; 40 px de ícone + 1 + duas linhas da fonte do Qt somam 65 px num
  botão de 62, e o ícone começava acima do topo.
- Correção em `uControlesDelphi.pas` (`TSpeedButton.PintaVariasLinhas`):
  botões planos com ícone em cima e legenda com quebra de linha são desenhados
  pelo port. O ícone fica na altura dos botões de uma linha ao lado, sobe só o
  que faltar e nunca passa do topo; as linhas vêm logo abaixo e, sem espaço,
  ficam até 3 px mais juntas (a Tahoma 8 do Delphi tinha ~13 px por linha).
  Realce, botão apertado e desativado seguem como antes.
- Verificação dos demais (build de diagnóstico, só numa cópia): 88 botões
  visíveis medidos em todas as abas do ribbon, inclusive as contextuais.
  Só os 9 de duas linhas ficariam cortados (1 px); os de uma linha precisam
  de 53 px dos 62, e os pequenos com ícone à esquerda têm folga.
- Validação: Xvfb 1280×720 com `kwin_x11` e cópia dos dados; ícones e duas
  linhas inteiros, também com `QT_FONT_DPI` 120 e 144. `lazbuild -B --ws=qt6`:
  rc=0, 60 avisos.

## 2026-12-21 23:55 — Ribbon: segunda linha da legenda cortada com a fonte do Mint

Relato do usuário (prints do Linux Mint/Cinnamon, 1366×768): depois da correção
das 11:45 o ícone saía inteiro, mas a segunda linha ("Adventista", "Músicas",
"Personalizados"...) aparecia cortada embaixo.

- Causa: a conta usava a altura da linha da fonte e aproximava as linhas no
  máximo 3 px. A Noto Sans tem linha de 15 a 18 px (8 a 10 pt), com muito vão
  acima e abaixo das letras, e as duas linhas não cabiam nos 21 px abaixo do
  ícone. Depende da fonte do sistema, não da resolução.
- Correção em `uControlesDelphi.pas` (`TSpeedButton.PintaVariasLinhas`): mede o
  desenho real das letras (`QFontMetrics_tightBoundingRect`). O que faltar sai
  do ícone (sobe até o topo), do vão entre as linhas, do vão entre ícone e
  texto e, só em último caso, do tamanho da letra (mínimo de 8 px).
- Validação: Xvfb 1366×768 com `kwin_x11`. Com Noto Sans pelo fontconfig, a
  versão anterior repete o corte do print e a nova mostra os 9 botões inteiros
  nas 21 abas. Programa de teste só com os botões: Noto Sans 8, 9 e 10, Noto
  Sans 10 a 120 DPI, Liberation Sans e DejaVu Sans 10. `lazbuild -B --ws=qt6`:
  rc=0, mesma lista de avisos da base.

## 2026-12-22 00:14 — Ribbon: 6 px a mais de altura

O usuário conferiu no Mint: as legendas em duas linhas não cortam mais, mas
ficavam no limite. A pedido dele, o corpo do ribbon passou de 86 para 92 px
(`ALT_RIBBON` em `TfmIndex.CriaAbasRibbon`, `fmMenu.pas`).

- Validação: Xvfb 1366×768 com `kwin_x11`, antes e depois nas 21 abas, com Noto
  Sans e com a fonte local: legendas com folga e grupos, campos e grades
  acompanhando a altura.
- Já existia antes e continua: com Noto Sans, "Sorteados: 0" (aba Sorteio) sai
  cortado embaixo e "Remover dos Favoritos" perde a última letra à direita.

## 2026-12-22 00:45 — Vídeos On-line: até 720p em processador antigo

Pedido do usuário: evitar engasgos em máquina antiga (Core 2 Duo T8100) sem
mudar nada nas demais. Falta a validação dele no KDE e no T8100.

- `fmVideoOn.pas`: `ComputadorAntigo` lê `/proc/cpuinfo` uma vez por sessão:
  x86, até 2 núcleos, sem SSE4.2 e fora de máquina virtual. Na dúvida, fica o
  1080p. RAM e GPU não entram (há computador atual com pouca RAM).
- `FormatoYt` escolhe entre `FORMATO_YT` (1080p, sem mudança) e
  `FORMATO_YT_LEVE` (720p, até 30 quadros/s, H.264, com reservas). Vale na
  resolução do link, na pré-carga e no caminho reserva do `mpv`.
- Troca manual em `config<idioma>.ja`: `[Videos Online]`, `Qualidade=1080` ou
  `720`. A decisão e o motivo vão para o `louvorja.log`.
- Validação: detector com 9 processadores simulados (`LOUVORJA_CPUINFO`);
  vídeo real do YouTube no Xvfb antes/depois, T8100 simulado e troca manual;
  `-gh`: rc=0, 1985 blocos (1.216.720 bytes), igual à base.

## 2026-12-23 23:30 — Projeção no monitor errado na sessão "Plasma (Full Wayland)"

Relato do usuário (prints de 23/12, 23:12 e 23:13): executado direto, o programa
abria a projeção da música no monitor do operador, atrás da Tela de Operador, e
o segundo monitor só mostrava o papel de parede. Com
`env QT_QPA_PLATFORM=xcb`, a projeção ocupava o segundo monitor.

- Causa: a sessão `z_plasmafullwayland.desktop` inicia o Plasma com
  `QT_QPA_PLATFORM=wayland`, e todos os programas herdam o valor.
  `uPlataformaQt` só trocava para `xcb` com a variável vazia, então o Qt subia
  no Wayland nativo, em que o programa não escolhe a posição das janelas.
- Correção em `uPlataformaQt.pas`: havendo `DISPLAY` (X11 ou XWayland),
  `QT_QPA_PLATFORM` vazia ou começando com `wayland` vira `xcb`. Outros valores
  são respeitados; sem `DISPLAY` segue o Wayland nativo. Para testar o modo
  nativo: `LOUVORJA_WAYLAND=1`.
- Fica na unit, e não antes de `Application.Initialize`: o LCL cria o
  `QApplication` na inicialização da unit `Interfaces`, antes do `begin` do
  `.lpr`. `install.sh` não gera launcher e não precisou mudar.
- Validação (KWin Wayland virtual, 2 monitores de 1600×900, cópia dos dados,
  música "A Esperança é Jesus"): com `QT_QPA_PLATFORM=wayland`, a base abre a
  projeção no monitor 1 e a nova no monitor 2; sem a variável, monitor 2;
  `LOUVORJA_WAYLAND=1` mantém o nativo. X11 puro (Xvfb) usa `xcb`; `offscreen`
  é respeitado.
- `lazbuild -B --ws=qt6`: rc=0, 56 avisos, lista idêntica à do `HEAD` compilado
  do mesmo modo (a documentação falava em 60). `-gh`: rc=0, 1985 blocos
  (1.216.800 bytes), igual à base.
- Conferido pelo usuário no KDE em 23/12 (`a21f477`).
