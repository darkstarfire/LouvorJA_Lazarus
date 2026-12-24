# Referência técnica do port Lazarus/LCL (Qt6)

Este documento descreve **o que o port acrescentou ou mudou** em relação ao
LouvorJA original em Delphi/VCL e **por quê**: as diferenças estruturais, o
motivo de cada adaptação, os fluxos críticos e as armadilhas do Qt6/Linux.

A lista completa das rotinas do programa, com o propósito e quem usa cada uma,
está em [ARQUITETURA_E_ROTINAS.md](ARQUITETURA_E_ROTINAS.md) e
[ROTINAS_FMMENU.md](ROTINAS_FMMENU.md). Os inventários das seções 4 e 5 daqui
acrescentam parâmetros e o motivo da adaptação. Se os dois divergirem sobre
quem usa uma rotina, vale a ARQUITETURA, gerada a partir do código.

Os outros documentos tratam de outros assuntos:

| Documento | Assunto |
|---|---|
| [ARQUITETURA_E_ROTINAS.md](ARQUITETURA_E_ROTINAS.md) | mapa das units, threads, fluxos e todas as rotinas |
| [ROTINAS_FMMENU.md](ROTINAS_FMMENU.md) | rotinas da janela principal, por assunto |
| [PARIDADE.md](PARIDADE.md) | situação de cada módulo frente ao Delphi, métricas e pendências |
| [COMPILACAO.md](COMPILACAO.md) | dependências, compilação, avisos conhecidos e empacotamento |
| [../ANDAMENTO.md](../ANDAMENTO.md) | diário do port, decisões e armadilhas, em ordem cronológica |

Situação conferida em 2026-12-16 (commit `9dbfb51`). As tabelas das
seções 4 e 5 são de 2026-12-08; as rotinas e units posteriores estão na
ARQUITETURA, e as decisões delas, na seção 3.11.

## Sumário

1. [Como ler o inventário](#1-como-ler-o-inventário)
2. [Visão geral da arquitetura](#2-visão-geral-da-arquitetura)
3. [Diferenças estruturais frente ao Delphi](#3-diferenças-estruturais-frente-ao-delphi)
4. [Inventário: units próprias do port](#4-inventário-units-próprias-do-port)
5. [Inventário: rotinas do port nas units vindas do Delphi](#5-inventário-rotinas-do-port-nas-units-vindas-do-delphi)
6. [Constantes, tipos e classes auxiliares](#6-constantes-tipos-e-classes-auxiliares)
7. [Variáveis de ambiente (testes e diagnóstico)](#7-variáveis-de-ambiente-testes-e-diagnóstico)
8. [Fluxos críticos](#8-fluxos-críticos)
9. [Particularidades do Qt6/Linux e manutenção futura](#9-particularidades-do-qt6linux-e-manutenção-futura)

---

## 1. Como ler o inventário

**O que entra.** Entram as rotinas das units criadas para o port até
2026-12-08 e, nas units que vieram do Delphi, as rotinas que **não existem** no `.pas`
original. A comparação foi feita nome a nome contra o fonte do Delphi
(`louvorja/desktop`, cp1252). Rotinas do Delphi que só receberam ajustes
internos não são listadas uma a uma. Os pontos onde o código diverge do
original estão marcados no fonte com `{ Port: ... }` ou `TODO UNIX`, e as
adaptações mais importantes estão resumidas nas seções 3 e 8.

**Colunas das tabelas.**

| Coluna | Conteúdo |
|---|---|
| Rotina | nome e parâmetros principais. `Classe.Metodo` para métodos |
| Tipo | função, procedimento, método, evento (ligado no `.lfm` ou em código), construtor/destrutor, aninhada (declarada dentro de outra rotina) |
| Motivo | **Paridade** (reproduz o Delphi), **Linux/Qt6** (substitui algo que só existe no Windows/VCL ou contorna o Qt), **Correção** (defeito encontrado no port ou no próprio Delphi), **Segurança** (protege dados/arquivos do usuário), **Teste** (diagnóstico e testes automatizados) |
| O que faz | descrição objetiva |
| Onde é usada | rotinas, eventos ou units que chamam ou referenciam |

"Interna" na última coluna quer dizer que só a própria unit usa a rotina.

---

## 2. Visão geral da arquitetura

### 2.1 Camadas

```
LouvorJA.lpr ─ ordem de arranque, tradução, fontes, tema, instância única
   │
   ├─ uPlataformaQt (antes de Interfaces: escolhe XWayland no Wayland)
   ├─ Interfaces (LCL Qt6)  ─ cria o QApplication
   │
   ├─ dmComponentes (TDM)   ─ SQLite/SQLdb, TBufDataset, listas de imagens
   ├─ fmIniciando           ─ splash, leitura da configuração, criação dos forms (Arranca)
   └─ fmMenu (TfmIndex)     ─ janela principal e quase toda a lógica herdada
        ├─ projeções: fmMusica, fmMusicaOperador, fmMusicaRetorno, fmMonitor*
        ├─ diálogos: fmLiturgia, fmItensAgendados, fmArquivosExcesso/Falta, fmBuscaMusica, ...
        ├─ fmEditorSlides, fmPlayer, fmVideoOn, fmTransmitir (Indy)
        └─ units de apoio do port (u*.pas, dbcardgrid, fmFontes, fmStubs)
```

### 2.2 Units próprias do port

| Unit | Papel | Substitui no Delphi |
|---|---|---|
| `uPlataformaQt` | define `QT_QPA_PLATFORM=xcb` numa sessão Wayland com XWayland | — (o Windows posiciona as janelas livremente) |
| `uTraducaoLCL` | textos do LCL e dos diálogos do Qt em PT-BR | os textos em português do VCL |
| `fmFontes` | registra as fontes D-DIN embutidas e substitui a "DIN Condensed" | fonte instalada no Windows |
| `uTema` | tema padrão (Fusion e paleta própria), Kvantum ou o do sistema | skin bsSkin |
| `uContraste` | garante contraste entre texto e fundo quando o tema do sistema muda a paleta | skin bsSkin |
| `uGradeDelphi` | emula o `TGridPanel` | `TGridPanel` (não existe no LCL) |
| `dbcardgrid` | `TDBCardGrid`, grade de cartões ligada a dataset | `TDBCtrlGrid` |
| `uGradeVideos` | grade de miniaturas dos vídeos on-line | `TbsSkinButtonGroup` com listas de texto |
| `uXMLClientDataSet` | lê e grava XML no formato do `TClientDataSet` | `TClientDataSet.LoadFromFile`/`SaveToFile` |
| `uTextoRico` | RTF compatível com o RichEdit do Windows nos editores Qt6 | `TRichEdit` (VCL) |
| `uMediaPlayer` | `TMediaPlayer` sobre o BASS | `TMediaPlayer` (MCI do Windows) |
| `uAreaUtil` | área útil por monitor, painéis do X11, nome da saída de vídeo | `SystemParametersInfo`/`Screen.WorkArea` |
| `uRede` | teste real de conexão (rota padrão e TCP com prazo) | `InternetGetConnectedState` (WinINet) |
| `uHttpClient` | GET/POST HTTPS com `TFPHTTPClient` (OpenSSL 3 do sistema) | Indy HTTP com OpenSSL 1.0 |
| `uBaixaCatalogo` | thread que baixa o catálogo on-line | `TThread.CreateAnonymousThread` |
| `uAtualizaYtDlp` | baixa e atualiza o `yt-dlp` na pasta do LouvorJA | — (exclusivo do port) |
| `uApagaPasta` | apaga pasta sem seguir links simbólicos | `TDirectory.Delete` |
| `uMensagens` | perguntas Sim/Não(/Cancelar) em português | `MessageDlg` do VCL |
| `uControlesDelphi` | ribbon: faixa de abas, grupos sem moldura, botões lisos e separadores | componentes do skin |
| `uRibbonRolagem` | setas de rolagem do ribbon | `TbsRibbonPage` com `CanScroll` |
| `uPainelFormatar` | painéis "Formatar..." | `TbsSkinExPanel`, `TbsSkinGroupBox` |
| `uCamposEstilo` | campos e barras de progresso na medida do layout | skin bsSkin |
| `uAbasSemJanela` | mede as abas sem abrir janela provisória | — |
| `fmStubs` | `TDiasArray` e o `TfmIndexStub`, esboço do `fmIndex` da fase de stubs (hoje sem chamada ativa; ver 4.17) | — |
| `fmCommon` | tipos comuns (`TMonitorInfo`, `TParamItem`, `TSlideAction`...) | tipos espalhados pelo Delphi |
| `bass.pas` | cabeçalho do BASS com `cdecl` no Linux | o mesmo cabeçalho com `stdcall` |
| `DelphiZXingQRCode` | gerador de QR Code (componente de terceiros, compilado em `{$mode Delphi}`) | o mesmo componente |

### 2.3 Units vindas do Delphi

Todas as outras units (`fm*.pas`, `dmComponentes`, `uLiturgia*`,
`uInstanciaUnica`, `uArquivosWeb`, `uProgressoLongo`) mantêm o nome, os eventos e a lógica do
original. As mudanças estão em `{$IFDEF}`, em comentários `Port:` e nas
rotinas novas listadas na seção 5. Os `.lfm` foram convertidos dos `.dfm`
pelos scripts de `devtools/` e depois corrigidos à mão.

---

## 3. Diferenças estruturais frente ao Delphi

### 3.1 Arquivos `.slja` (Editor de Slides) e `.lja`

- O Delphi grava o `slides.lja` interno em **cp1252** e os caminhos com `\`
  (`audio\x.mp3`, `imagens\x.jpg`). O port lê e grava nesse mesmo formato,
  para que um `.slja` feito no Windows abra no Linux e vice-versa.
  - `fmEditorSlides`: `CaminhoLocal`, `GravaArquivo`, `AbreArquivo`.
  - `fmMenu`: `LjaEmUtf8` e `CaminhoDoLja`.
- O `TIniFile` do FPC lê bytes UTF-8. O `.lja` em cp1252 é convertido para
  uma cópia temporária em UTF-8 antes de ser lido (`LjaEmUtf8`).
- Pastas extraídas de um `.slja` ficam dentro do `dir_temp`. O editor apaga a
  extração anterior ao trocar de arquivo e ao fechar (`LimpaExtracao`), e o
  `dir_temp` inteiro é apagado ao fechar o programa (`RecursiveDelete`, sobre
  `uApagaPasta`).

### 3.2 XML e datasets

- `TClientDataSet` virou `TBufDataset` e FireDAC virou SQLdb (`TSQLQuery`).
- O `TBufDataset.LoadFromFile` não relê um dataset aberto e grava a data no
  formato local do FPC. `uXMLClientDataSet` (`CarregaXML`/`GravaXML`) lê e
  grava no formato do Delphi (`DATA="aaaammdd"`, `WIDTH`, `SUBTYPE`). Também
  lê o formato antigo do port e guarda uma cópia `.erro` de arquivo ilegível.
  A gravação usa um arquivo temporário trocado no fim, para nunca deixar o
  arquivo pela metade.
- `EmptyDataSet` não existe no `TBufDataset`: `EsvaziaDataset` fecha e reabre.
- O FPC não aceita `LIKE` em `Filter`. Os filtros viraram `OnFilterRecord`
  (ex.: `FiltraColetPerso`).

### 3.3 Áudio (BASS) e `TMediaPlayer`

- O MCI do Windows não existe. `uMediaPlayer.TMediaPlayer` mantém a interface
  usada pelo `fmMenu` (`Open`, `Play`, `Pause`, `Stop`, `Position`, `Mode`,
  `Error`) e toca pelo BASS, traduzindo os erros do BASS para códigos MCI
  (`erroBassParaMCI`), para que o tratamento de erro do Delphi continue
  igual.
- `bass.pas` declara as funções como `cdecl` no Linux (`stdcall` no Windows).
- Nenhuma tela chama `BASS_Free`: o BASS é um só para o programa inteiro, e
  liberá-lo numa janela derrubava o áudio das outras. O Editor de Slides só
  para o canal e libera a amostra (`LiberaAudio`).
- O `fMusica` não é liberado ao fechar, só escondido. Por isso `inicio`
  (abertura já feita) volta a `False` no `FormClose` e em quem abre a
  projeção, e só ali. Na troca de música dentro da janela aberta
  (`acaoAlbum`, `acaoArquivo`, "Reproduzir Todas") ele continua `True`, como
  no Delphi: com `False`, o `tmrTempo` saía no começo de cada tique e a
  música seguinte tocava parada no primeiro slide.

### 3.4 Projeções e janelas

- Cada janela de projeção é posicionada no monitor configurado. No Wayland
  nativo o programa não escolhe a posição das janelas, por isso
  `uPlataformaQt` força o XWayland (plataforma `xcb`) quando ele existe.
- `IndiceMonitor` converte o número configurado em índice do `Screen`. Um
  monitor que não existe (projetor desligado) cai no principal, em vez de
  virar a área de trabalho inteira.
- `DescartaForm` libera uma projeção fechada com `Application.ReleaseComponent`
  e zera o ponteiro global. Antes, cada abertura de música deixava a anterior
  viva (120 → 300 MB em 12 ciclos).
- `TfMusica.ParaOutrasProjecoes` garante que só uma projeção de música toque
  por vez.
- A janela principal é *frameless*: a barra de título, o arraste
  (`QWindow_startSystemMove`), o redimensionamento pelas arestas
  (`QWindow_startSystemResize`) e o maximizar (`AplicaMaximizeFrameless`) são
  do port.
- Redimensionar pela borda depende de duas coisas que o LCL Qt6 atrapalha:
  - o LCL fixa o tamanho de todo form `bsNone` (`TQtMainWindow.Resize` chama
    `QWidget_setFixedSize`), e com mínimo = máximo o KWin recusa o arraste. O
    `IniciaRedimensionamento` volta os limites aos do Qt
    (`QtMinimumWidgetSize`/`QtMaximumWidgetSize`) antes do
    `startSystemResize`; o Delphi também não tem limite;
  - o LCL só cria o widget nativo de um controle quando ele aparece, e o Qt
    põe o widget novo por cima dos irmãos. As arestas voltam ao topo em
    `AtualizaArestasRedimensionamento`, chamada também no fim do
    `abrePagina`.

### 3.5 Temporários

- No Linux o `dir_temp` é `<pasta temporária do sistema>/LouvorJA/` (ou
  `LOUVORJA_DIR_TEMP`) e o `dir_dados` é `$XDG_DATA_HOME/LouvorJA/` (padrão
  `~/.local/share/LouvorJA/`), definidos em `TfIniciando.Arranca`. O
  `dir_temp` é apagado ao fechar (`TfmIndex.FormDestroy` → `RecursiveDelete` →
  `ApagaConteudoPasta`).
- Antes de apagar, um pedido pendente de sincronização da Avulsa é atendido
  (`encerraSincronizaAvulsa`), senão a última alteração se perderia.
- `ApagaConteudoPasta` usa `lstat`: um link simbólico dentro da pasta é
  removido como link, sem apagar o destino.
- Itens da Avulsa copiados para um dia da semana recebem uma cópia fixa do
  arquivo (`arquivoFixo`), porque a extração do pacote mora no `dir_temp`.

### 3.6 Layout no Qt6

- O LCL não tem `TGridPanel`. `uGradeDelphi.AplicaGradeDelphi` refaz o
  cálculo do Delphi (faixas em pixels primeiro, depois as porcentagens; a
  última leva a sobra do arredondamento) e reposiciona os controles a cada
  `OnResize`. `TfmIndex.AplicaGradesDelphi` liga as 19 faixas do ribbon que
  não cabiam.
- O grupo do ribbon tem 58 px úteis no Qt6, contra 65 px no Delphi, e a
  margem muda com o estilo (Fusion ou Kvantum). As fontes do Qt são mais
  largas que a Tahoma do skin. Por isso `AlargaGrupoPeloTexto` e
  `AjustaTextosCortados` medem o texto real e alargam só o necessário.
- Outros painéis que eram `TGridPanel` têm o `OnResize` próprio
  (`GridPanel7Resize`, `GridPanel23Resize`, `gpSobreResize`).
- As abas de conteúdo são desenhadas num `TPaintBox` (`CriaAbasConteudo`) e as
  do ribbon num `TfmFaixaAbas` (`uControlesDelphi`), porque o `TPageControl` do
  Qt não reproduz o visual do skin.
- **Ribbon (`uControlesDelphi`).** Vale para a janela principal e o Editor de
  Slides: `RibbonDelphi` tira a moldura dos grupos (filtro de evento do Qt que
  pinta só o fundo e a divisória) e deixa os botões lisos; `SeparadorAntes`
  recria o `TbsRibbonDivider`. A unit declara classes com o mesmo nome das da
  LCL (`TGroupBox`, `TSpeedButton`, `TButton` com `Images`/`ImageIndex`…) e
  por isso precisa ser a **última** da `uses` da interface do formulário.
- **Grupos que rolam (`uRibbonRolagem`).** Os grupos deixam de ser `alLeft`:
  depois de mudar a largura de um deles, chamar `RibbonRolagemAtualiza`.
- **Caixas de marcar sem contorno no Fusion.** Com o KDE em esquema escuro, o
  Fusion do Qt 6.11 pinta o contorno em branco, invisível na paleta clara do
  tema padrão. O plugin do KDE ignora `QStyleHints::setColorScheme`, então não
  há correção no programa.
- **Altura dos campos por estilo.** No Delphi, campos e combos tinham 19–20 px
  em posições fixas do `.dfm`. No Qt o `AutoSize` leva cada um à altura
  pedida pelo estilo, e os painéis do ribbon têm 58 px (67 px no Breeze):

  | Controle | Delphi | Fusion (padrão) | Kvantum | Breeze |
  |---|---|---|---|---|
  | `TComboBox` | 19–20 | 23 | 28 | 32 |
  | `TEdit` (Busca Bíblica) | 19 | 22 | 24 | 28 |
  | mês do `TCalendar` (altura mínima) | — | 118 | 118 | 174 |

  Por isso o layout desses painéis é recalculado no redimensionamento em vez
  de usar as posições do `.dfm`:
  - `OrganizaLinhas` (registrada por `RegistraLinhas`/`RegistraLinhasRibbon`
    para Sorteio, Relógio, Cronômetro, Cronômetro do Culto, Texto Interativo
    e Anotações da Liturgia) só age quando o layout do `.dfm` não cabe:
    centra as duas linhas na altura do painel, com até 4 px entre elas; se
    nem assim couber, encolhe os botões da segunda linha. Roda no `OnResize`
    do painel e dos campos e, adiada (`QueueAsyncCall`), no `OnShow` da aba,
    porque os campos de uma aba oculta só ganham a altura do estilo quando
    ela aparece, sem disparar `OnResize`.
  - Campos isolados têm ajuste próprio: URL do YouTube ancorada na base do
    painel, `GridPanel84Resize` (Vídeos Personalizados) e
    `txtBibLocalizaResize` (Busca Bíblica, que cresce o painel só o que falta).
  - No Kvantum o `TGroupBox` não tem margem lateral interna;
    `MargemGruposKvantum` põe 3 px (`ChildSizing.LeftRightSpacing`) nos grupos
    do ribbon só nesse tema.
- **Barra de título.** A janela não tem borda do sistema; a barra é o
  `pnlfmBarraTituloForm`. O texto é desenhado por `pnlTitFormPaint`,
  centralizado no meio da janela (o mesmo centro em todas as abas) e, em
  janela estreita, o mais perto do meio sem passar da folga de 12 px da borda
  e dos botões. O `Caption` do painel fica `' '` de propósito: o
  `TCustomPanel.Paint` desenha o `Caption` mesmo com `ShowCaption = False`, e
  com `Caption` vazio o Qt devolve o título da janela. O rótulo de aba
  contextual do Delphi (`pnlfmTituloRib`) não é exibido: o nome da aba já
  está no título ("Aba - Louvor JA").
- **Calendários de Itens Agendados.** O `TMonthCalendar` do Delphi mostra
  vários meses num controle só; o port empilha quatro `TCalendar`
  (`QCalendarWidget`) na largura da coluna, com o cabeçalho compactado para
  20 px (`CompactaCabecalhoCalendario`, depois que os widgets Qt existem) e
  o rodapé "Hoje: dd/mm/aaaa" (`HojeAgendaClick`).

### 3.7 Exceções e mapeamento da janela

- O corpo do arranque (`TfIniciando.Arranca`) é protegido por
  `try/except`. Um erro na abertura vai para o stderr e para o
  `louvorja.log`, o usuário recebe uma mensagem em PT-BR e o programa
  encerra com código 1, sem ficar preso invisível.
- No Linux não se faz a ida e volta `bsSizeable`/`bsNone` do Delphi com a
  janela visível. No Qt6 isso desmapeia e remapeia a janela nativa, e sob
  carga o gerenciador de janelas podia deixá-la fora da tela.
- `TimerJanelaTimer` e `JanelaExposta` formam a rede de segurança. Se a janela
  está visível para o LCL mas não exposta no Qt, ela é mostrada de novo (até 3
  vezes) e o fato é registrado.
- `LouvorJA.lpr` (`TAutoExit.OnException`) manda exceções não tratadas para o stderr com o *backtrace* e
  para o `louvorja.log` da pasta de dados.

### 3.8 Rede, vídeo e transmissão

- **HTTPS:** o Indy só carrega o OpenSSL 1.0. As chamadas HTTPS do cliente
  usam `TFPHTTPClient` com o OpenSSL 3 do sistema (`uHttpClient`,
  `fmAtualiza.getParametros`).
- **Conexão:** `InternetGetConnectedState` foi reimplementada sobre
  `uRede.TemConexaoInternet` no `fmMenu`, com cache curto do resultado.
- **Vídeos:** os vídeos (on-line e locais) tocam no `mpv` em tela cheia no
  monitor escolhido, com o link do YouTube resolvido pelo `yt-dlp` numa thread
  (`TResolvedorYt`). O estado é lido pelo socket IPC do `mpv` noutra thread
  (`TLeitorMpv`), e o encerramento é feito em segundo plano (`TEncerraMpv`),
  sem deixar processo, socket ou thread para trás.
- **Tempo e transmissão ao vivo:** o painel do player mostra
  "transcorrido / total" (`AtualizaTempoPlayer`, chamado pelo
  `DM.tmrPlayer`). No YouTube ao vivo o `mpv` informa como duração a janela
  de DVR (~1 h, crescendo de 5 em 5 s) e a posição fica em 0. Uma duração
  que muda sozinha duas vezes marca o vídeo como ao vivo (`PlayerAoVivo`):
  o painel mostra "Ao vivo", a barra fica cheia e o clique nela é ignorado.
- **Heap do FPC e liberação em outra thread:** os blocos liberados pela
  `TEncerraMpv` vão para a fila de espera do heap da thread principal. O
  heap em uso parece crescer ~4 kB por vídeo aberto e fechado, mas não
  acumula (volta a +1 kB fixo em 20 ciclos quando as listas são esvaziadas)
  e o `heaptrc` na saída não muda. Liberar na thread principal traria de
  volta a tela travada ao fechar o vídeo, por isso fica assim.
- **Transmissão:** os procedimentos anônimos do Delphi (que o FPC 3.2 não tem)
  viraram classes `TJob_<rotina>_<n>` com o método `Executar`. Os campos
  dessas classes têm os mesmos nomes das variáveis capturadas. A ponte com a
  thread da interface é `TExecucaoInterface`: ela vive por contagem de
  referência, para que um pedido abandonado por prazo não sinalize memória já
  liberada.

### 3.9 Texto rico

O Qt6 não tem o RTF do RichEdit. `uTextoRico` faz três coisas:

- lê RTF (incluindo o cp1252 e o `\uN` do Windows) e o converte para HTML do
  `QTextEdit`;
- converte o documento do `QTextEdit` de volta em RTF de 7 bits que o
  RichEdit do Windows lê;
- aplica negrito, fonte, cor, realce e alinhamento pela API do `QTextCursor`.

Assim as Anotações da Liturgia e o Texto Interativo continuam trocáveis entre
Windows e Linux.

### 3.10 Chamadas da WinAPI

O `fmMenu` declara, só fora do Windows, substitutos com o mesmo nome das
chamadas da WinAPI usadas pelo Delphi (`ShellExecute`, `CopyFile`,
`GetCommandLine`, `SetWindowLong`...). Assim o corpo das rotinas do Delphi
ficou igual. A tabela da seção 5.1 diz o que cada um faz no Linux.

### 3.11 Decisões de dezembro de 2026

- **Barra de letras A–Z** (`CriaBarraLetras`): um único controle desenhado no
  lugar do `TTabControl`, que muda de forma em cada estilo do Qt. Só repinta
  quando o mouse passa para outra letra.
- **Abas unificadas com o conteúdo** (`CorSobAAba`, `TfmAbasPagina`,
  `PainelDaJuncaoPaint`): o padrão do Localizar Músicas em todas as abas de
  página. Regras:
  - A faixa e as abas inativas têm a cor da janela, sobre uma linha de base. A
    ativa tem contorno em cima e nas laterais e nenhuma linha embaixo.
  - A ativa é pintada com a cor do que encosta nela (`CorSobAAba`): branco nas
    Coletâneas, a "Cor Fundo" do Relógio, o título da grade, o painel lateral.
    O texto e o "x" clareiam ou escurecem conforme essa cor.
  - Nada pode riscar a junção. O relevo de um `TPanel` encostado na faixa tem
    a linha de cima coberta em `PainelDaJuncaoPaint` (ligado a todos os
    painéis das páginas, até 3 níveis); lista, grade ou memorando no topo fica
    com `BorderStyle = bsNone`. Grade com título no topo (Localizar Músicas,
    Hinário e Hinário 1996) passa por `GradeLisa`: plana, sem borda, título
    em Tahoma 9 e linhas do título na cor dele (pretas, separavam a aba da
    lista). As opções Cantado/Playback/sem Áudio dos Hinários usam
    `TRadioGroup.SemMoldura`, como os grupos do ribbon.
- **Listas de músicas e hinos** (`LigaGradeLista`: Localizar Músicas, Hinário,
  Hinário 1996 e Vídeos Personalizados, em que o título também deixa de
  herdar os 16 px em negrito da grade): seleção cinza sempre visível, como no Delphi (no Qt era o
  azul do estilo), e roda do mouse do `TrataRodaMouse` do Delphi
  (`GradeListaRoda`): cada giro leva o registro atual 3 linhas além da parte
  visível e a lista rola; o LCL andava 1 registro dentro da tela.
- **Contraste nas grades** (`uContraste.AjustaGrade`): a fonte das linhas, do
  título e de cada coluna passa pela mesma regra dos rótulos (só muda abaixo
  de 4,5:1). A coluna "Nº" dos Hinários, preta fixa no `.lfm`, fica branca
  nos temas escuros e continua preta no claro.
  - `PainelDaJuncaoPaint` também pede a repintura da faixa quando a cor sob a
    aba muda (cor nova, painel Formatar aberto). Só nesse caso: não há timer
    nem repintura contínua.
  - Um `TPageControl` novo com abas visíveis usa `TfmAbasPagina.Liga`, antes
    de o widget existir. Se as abas não cabem numa linha, quebram em fileiras
    (o `MultiLine` do Delphi), com a fileira da ativa embaixo.
  - A faixa de conteúdo vem depois da `FLinhaRibbon`: antes dela, o 1 px da
    linha ficava entre a aba e a página.
- **Botão do menu do programa** (`CorBotaoMenu`, `RealceBotaoMenuEntra`/`Sai`):
  a cor do realce sai da cor da barra, para valer em todos os temas.
- **Roda do mouse** (`TDBCardGrid.RodaParaOPai`): a grade que não tem o que
  rolar passa a roda para a página, que antes travava sob o mouse.
- **Pacote da Avulsa** (`repoeDoPacote`, `pastaDifereDoPacote`): os arquivos
  que sumiram da pasta voltam do pacote antes de ele ser regravado, e a saída
  só regrava se nomes ou tamanhos mudaram. Evita perda de dados.
- **Andamento dos pacotes grandes** (`uProgressoLongo`, `TFluxoProgresso`):
  um fluxo intermediário conta os bytes, porque a unit `zipper` não avisa o
  andamento de entradas sem compressão. A janela usa `Repaint` e não processa
  mensagens: um clique no meio da gravação seria perdido.
- **Liturgia** (`liturgiaParaLeitura`, `seloDoArquivo`,
  `pintaMarcacaoItemLiturgia`): o documento fica em cache enquanto tamanho,
  inode e data do arquivo não mudam. Montar a lista não grava nada, porque no
  LCL marcar uma caixa por código dispara o `OnClick`.
- **API** (`v2Param`, `itemSorteioValido`): no FPC o `URLDecode` precisa da
  codificação de destino, senão os acentos somem; a validação dos itens do
  sorteio é por ponto de código UTF-8.
- **Tema do sistema** (`TEMA_SISTEMA`, 2026-12-15): não aplica estilo nem
  paleta, e o Qt segue o desktop. Caixas cujo sinal de marcado sumiria
  recebem uma folha de estilo só com a cor (`AjustaSinalMarcado`).
- **Rolagem das Opções** (`AlturaLinhaOpcoes`): no Qt6 o `TScrollBox` rola
  movendo os filhos, e o `SetBounds` do LCL não desconta essa rolagem (a
  barra do Qt fica em 0). Uma linha que muda de altura com a página rolada
  faz o `move` do Qt de cada filho para `Top - posição`; sem isso a seção se
  embaralhava.
- **Botões pequenos do ribbon** (`Margin = 5` no `.dfm`): no skin do Delphi o
  texto vem logo depois do ícone; no LCL precisa de
  `Alignment = taLeftJustify` (centralizado, o texto ia para o meio do espaço
  que sobra). Painéis de status: sem moldura e à esquerda quando o `.dfm` não
  define alinhamento.
- **Datas com `/` no texto** (`'dd"/"mm"/"yyyy'`): sem `clocale`, o FPC no
  Linux troca a barra pelo separador dele (`-`).
- **Grades de cartões** (`TDBCardGrid`, 2026-12-16): o `Paint` move o
  `RecNo` para desenhar cada cartão e devolve o original ainda com
  `FPintando` ligado; devolvê-lo depois disparava `DataChanged` →
  `Invalidate` e a grade se repintava sem parar (~92% de CPU na Busca
  Bíblica). `TCardDataLink.ActiveChanged` avisa a grade quando o dataset é
  fechado e reaberto (troca de categoria da Doxologia). `MoldurasSemDados`
  desenha as células vazias antes da primeira busca, como o `TDBCtrlGrid`.
- **Aba ativa da Busca Bíblica**: fica na cor da faixa, e não na do topo da
  página (`CorSobAAba` daria o preto da projeção), como no Delphi.
- **Aba contextual na barra de título**: não exibida, por decisão do
  usuário; a implementação testada está em
  [`patches/aba_contextual.patch`](patches/aba_contextual.patch).

---

## 4. Inventário: units próprias do port

### 4.1 `LouvorJA.lpr` — programa

Ordem do arranque: `{$I mainicon.lrs}` (ícone), `{$I lclstrconsts_ptbr.lrs}`
+ `TraduzLCL`, `Application.Initialize`, `InstalaTraducaoQt`,
`CarregaFontesEmbutidas`, `AplicaTemaInicial`, `IniciaInstanciaUnica`,
criação de `TDM` e `TfIniciando`, ganchos de teste e `Application.Run`. A unit
`uPlataformaQt` aparece no `uses` antes de `Interfaces`.

A classe `TAutoExit` reúne os ganchos de teste. Todos dependem de uma variável
`LOUVORJA_*` (seção 7) e não fazem nada no uso normal, exceto `OnException`.

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `TAutoExit.OnTimer(Sender)` | evento de timer | Teste | encerra o programa depois de `LOUVORJA_AUTOEXIT_MS` (padrão 4 s) | timer criado no programa principal com `LOUVORJA_AUTOEXIT` |
| `TAutoExit.OnSmokeBassTimer(Sender)` | evento de timer | Teste | testa o áudio de ponta a ponta: chama `playerBass` e confere se o `tmrPlayer` foi ligado | `LOUVORJA_SMOKE_BASS` |
| `TAutoExit.OnSmokeMusicaTimer(Sender)` | evento de timer | Teste | abre a música `LOUVORJA_SMOKE_MUSICA` pelo caminho da busca (operador, retorno, projeção) | `LOUVORJA_SMOKE_MUSICA`/`_MUSICA2` |
| `TAutoExit.OnAlturaTimer(Sender)` | evento de timer | Teste | imprime alturas da área de formatação (diagnóstico) | `LOUVORJA_DIAG_ALTURA=1` |
| `Lin(n, c)` | aninhada | Teste | imprime posição/tamanho de um controle | `OnAlturaTimer` |
| `TAutoExit.OnTabTimer(Sender)` | evento de timer | Teste | abre as abas do menu listadas em `LOUVORJA_TAB` | `LOUVORJA_TAB` |
| `TAutoExit.OnFocoMudou(Sender)` | evento | Teste | registra cada troca de janela ativa | `Screen.OnActiveFormChange` (só imprime com `LOUVORJA_DIAG_FOCO=1`) |
| `TAutoExit.OnException(Sender, E)` | evento | Linux/Qt6, Correção | exceção não tratada vai para o stderr (com *backtrace*) e para o `louvorja.log`; `ExitCode := 1`. Sem isso o Qt6 mostraria um diálogo e o erro se perderia fora do terminal | `Application.OnException` |

### 4.2 `uPlataformaQt`

Sem interface pública: a lógica está na seção `initialization`. Se houver
servidor X (`DISPLAY`: X11 ou XWayland) e `QT_QPA_PLATFORM` estiver vazia ou
começar com `wayland` (valor que a própria sessão pode exportar), define
`QT_QPA_PLATFORM=xcb`. Outros valores são respeitados, e `LOUVORJA_WAYLAND=1`
mantém o Wayland nativo. Precisa rodar antes de o LCL criar o `QApplication`.

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `setenv`, `getenv` | funções externas (libc) | Linux/Qt6 | acesso direto ao ambiente do processo, sem depender do LCL | interna |
| `Definida(nome): Boolean` | função | Linux/Qt6 | variável de ambiente definida e não vazia | `initialization` |
| `PlataformaTrocavel: Boolean` | função | Linux/Qt6 | `QT_QPA_PLATFORM` vazia ou pedindo o Wayland | `initialization` |

### 4.3 `uTraducaoLCL`

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `SobrepoeTexto(Name, Value, Hash, arg): AnsiString` | função (iterador) | Linux/Qt6 | devolve o texto PT-BR de cada *resourcestring* do LCL a partir do catálogo `.po` embutido, com os botões e títulos fixos por cima | `TraduzLCL` (via `SetUnitResourceStrings`) |
| `TraduzLCL` | procedimento | Linux/Qt6 | aplica o catálogo `lclstrconsts` pt_BR embutido em qualquer *locale* | `LouvorJA.lpr` |
| `InstalaTraducaoQt` | procedimento | Linux/Qt6 | instala o `QTranslator` do Qt (`qtbase_pt_BR`) para os textos desenhados pelo próprio Qt (diálogos de arquivo e cor) | `LouvorJA.lpr` |

### 4.4 `fmFontes`

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `CarregaFontesEmbutidas` | procedimento | Linux/Qt6 | registra no Qt os `.otf` da pasta `fontes/` (D-DIN) | `LouvorJA.lpr` |
| `FonteCondensadaSubstituta: string` | função | Linux/Qt6 | escolhe a substituta da "DIN Condensed" do Delphi: D-DIN embutida, D-DIN instalada, Liberation Sans Narrow... | `CorrigeFonte` |
| `CorrigeFonte(F: TFont)` | procedimento | Linux/Qt6 | troca a fonte ausente pela substituta | `SubstituiFontesAusentes` |
| `SubstituiFontesAusentes(C: TComponent)` | procedimento | Linux/Qt6 | percorre os componentes de um form e corrige as fontes | `fmMusica`, `fmMusicaOperador`, `fmMusicaRetorno`, `fmEditorSlides` (criação dos forms) |

### 4.5 `uTema`

Constantes: `TEMA_PADRAO = 'padrao'`, `TEMA_KVANTUM = 'kvantum'`,
`TEMA_SISTEMA = 'sistema'`. A escolha fica em `interface.ja`, na pasta de
dados (`[Interface] Tema=`).

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `DirDados: string` | função | Linux/Qt6 | pasta de dados (`LOUVORJA_DIR_DADOS` ou a padrão), antes de o `fIniciando` existir | `ArquivoTema`, `GravaTema` |
| `ArquivoTema: string` | função | Linux/Qt6 | caminho do `interface.ja` | `LeTemaSalvo`, `GravaTema` |
| `LeTemaSalvo: string` | função | Linux/Qt6 | tema gravado (padrão se não houver) | `AplicaTemaInicial`; `fmMenu`: `CriaOpcaoTema`, `CbTemaChange` |
| `GravaTema(tema)` | procedimento | Linux/Qt6 | grava a escolha | `fmMenu.CbTemaChange` |
| `KvantumDisponivel: Boolean` | função | Linux/Qt6 | o plugin de estilo "kvantum" está instalado no Qt | `AplicaKvantum`; `fmMenu`: `CriaOpcaoTema`, `CbTemaChange` |
| `EstiloKvantumEmUso: Boolean` | função | Linux/Qt6 | o estilo em uso é o Kvantum (escolhido no programa ou vindo do tema do sistema), pelo nome do estilo do Qt | `fmMenu.MargemGruposKvantum` |
| `AplicaKvantum: Boolean` | função | Linux/Qt6 | ativa o estilo Kvantum | `AplicaTemaInicial` |
| `AplicaPaleta(escuro)` | procedimento | Linux/Qt6 | aplica o estilo Fusion com a paleta fixa do programa | `AplicaTemaInicial` |
| `Cor(r, g, b): TQColor` | aninhada | Linux/Qt6 | monta uma cor do Qt | `AplicaPaleta` |
| `Define(role, r, g, b)` | aninhada | Linux/Qt6 | define uma cor da paleta | `AplicaPaleta` |
| `AplicaTemaInicial` | procedimento | Linux/Qt6 | aplica o tema salvo (ou o de `LOUVORJA_TEMA`: `sistema`, `padrao`, `kvantum`, `escuro`); sem Kvantum volta ao padrão. Com `sistema` não aplica estilo nem paleta: o Qt usa os do desktop | `LouvorJA.lpr` |

### 4.6 `uContraste`

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `Linear(v): Double` | função | Linux/Qt6 | componente de cor linearizado (fórmula WCAG) | `Luminancia` |
| `Luminancia(c): Double` | função | Linux/Qt6 | luminância relativa de uma cor | `RazaoContraste`, `AjustaCorTexto` |
| `RazaoContraste(c1, c2): Double` | função | Linux/Qt6 | razão de contraste (1 a 21) | `AjustaCorTexto`; exportada |
| `FundoReal(c): TColor` | função | Linux/Qt6 | cor que fica atrás do controle (a do pai, nos controles transparentes) | `AjustaCorTexto` |
| `CorTexto(c): TColor` | função | Linux/Qt6 | cor da fonte do controle | `AjustaCorTexto` |
| `AjustaCorTexto(c)` | procedimento | Linux/Qt6 | com contraste insuficiente, troca o texto por preto ou branco (o que contrastar mais) | `PercorreControles` |
| `AjustaSinalMarcado(c)` | procedimento | Linux/Qt6 | só no tema do sistema: se o sinal de marcado (papel `Text` da paleta) não contrasta com o fundo, a caixa recebe uma folha de estilo com a cor da fonte (a paleta própria seria desfeita pelo LCL) | `PercorreControles` |
| `PercorreControles(C)` | procedimento | Linux/Qt6 | aplica `AjustaCorTexto` em todos os filhos, recursivamente (e `AjustaSinalMarcado` nas caixas de marcar e de opção) | `GarantirContrasteForm` |
| `GarantirContrasteForm(F)` | procedimento | Linux/Qt6 | corrige o contraste de um form inteiro | `fmMenu`: `FormCreate`, `TimerContrasteTick`, `TelaAtivaMudou` |

### 4.7 `uGradeDelphi`

Especificação (`Spec`), copiada do `fmMenu.dfm`:
`'C=p50,a45;R=p25,a19,...;controle:col,lin[,colspan,linspan];...'`.
`p` é porcentagem, `a` é pixels absolutos e `u` é automático (tratado como 0).

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `AplicaGradeDelphi(Painel, Spec)` | procedimento | Paridade, Linux/Qt6 | lê a especificação, cria um `TGradeDelphi` (dono: o painel), liga o `OnResize` e organiza | `TfmIndex.AplicaGradesDelphi` (19 painéis) |
| `LeFaixas(s): TFaixas` | função | Paridade | converte `p50,a19,...` em faixas | `AplicaGradeDelphi` |
| `Tamanhos(f, total): TIntegerDynArray` | função | Paridade | tamanho em pixels de cada faixa, como o `TGridPanel`: absolutas primeiro, o resto entre as porcentagens, a última com o arredondamento | `TGradeDelphi.Organiza` |
| `TGradeDelphi.PainelResize(Sender)` | evento | Paridade | reorganiza quando o painel muda de tamanho | `OnResize` do painel |
| `TGradeDelphi.Organiza` | método | Paridade, Linux/Qt6 | posiciona cada controle na célula (com mesclagem). Se o Qt impõe altura mínima (combo, spin) ou o rótulo é *autosize*, centraliza na vertical. Ignora painel em destruição ou sem tamanho | `PainelResize`, `AplicaGradeDelphi` |
| `TGradeDelphi.Notification(AComponent, Operation)` | método | Correção | apaga a referência de um controle liberado (`FreeNotification`) | LCL |

### 4.8 `dbcardgrid` — `TDBCardGrid`

Substitui o `TDBCtrlGrid`. Um painel-modelo, filho do componente, é desenhado
uma vez por registro. Os filhos do modelo (rótulos, imagens, painéis internos)
são pintados com os dados do registro, e não são controles vivos.

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `TLabelAcesso.AlinhamentoTexto`, `LayoutTexto`, `QuebraTexto`, `Transparente` | métodos | Linux/Qt6 | expõem propriedades protegidas do `TCustomLabel` | `DesenhaControle` |
| `TCardDataLink.Create(AGrid)` | construtor | Linux/Qt6 | *data link* ligado à grade | `TDBCardGrid.Create` |
| `TCardDataLink.DataSetChanged`, `DataSetScrolled`, `LayoutChanged` | métodos | Linux/Qt6 | avisam a grade (`DataChanged`) | LCL (`TDataLink`) |
| `TDBCardGrid.Create`, `Destroy` | construtor/destrutor | Linux/Qt6, Correção | sem `csClickEvents`: o `OnClick` disparava duas vezes por clique | `fmMenu` (`.lfm`: Bíblia, Infantis, Doxologia...) |
| `GetDataSource`, `SetDataSource`, `SetPanelWidth`, `SetPanelHeight`, `SetColCount`, `SetRowCount` | métodos de propriedade | Paridade | mesmas propriedades do `TDBCtrlGrid` | `.lfm` e `fmMenu` |
| `SetVScrollBar(AValue)` | método de propriedade | Linux/Qt6, Correção | liga uma barra externa só como indicador. Sem `OnChange`, porque os eventos atrasados do Qt faziam a lista voltar ao topo | `TfmIndex.CriaBarraGrade` |
| `BarraScroll(Sender, ScrollCode, ScrollPos)` | evento | Linux/Qt6 | arraste da barra (setas, pista, polegar) | `OnScroll` da barra |
| `Template: TPanel` | função | Linux/Qt6 | o painel-modelo | `Paint`, `Loaded` |
| `ColCountEfetivo`, `RowCountEfetivo`, `ColunasVisiveis`, `LinhasVisiveis`, `CelulaLargura`, `CelulaAltura` | funções | Paridade | geometria das células como no `TDBCtrlGrid` (por `ColCount`/`RowCount` ou por `PanelWidth`/`PanelHeight`) | interna; `ColCountEfetivo` também em `fmMenu` |
| `DataSetAtivo: Boolean` | função | Linux/Qt6 | dataset ligado e aberto | interna |
| `AtualizaScroll` | método | Linux/Qt6 | sincroniza a barra com o total de linhas | `Resize`, `DataChanged`, setters |
| `GarantirVisivel` | método | Paridade | rola até o registro atual | `DataChanged` |
| `DataChanged` | método | Correção | reage a mudanças do dataset, ignorando as provocadas pela própria pintura (evita volta ao topo e laço de repintura) | `TCardDataLink` |
| `ScrollBy(Linhas)` | método | Linux/Qt6 | rola por linhas | `DoMouseWheel`, `KeyDown`; `fmMenu` |
| `MoverPara(Registro)` | método | Paridade | posiciona o dataset no registro | `MouseDown`, `KeyDown` |
| `Loaded` | método | Linux/Qt6 | esconde o painel-modelo (só a grade desenha) | LCL |
| `Resize` | método | Linux/Qt6 | recalcula a barra | LCL |
| `QuebraLinhas(Texto, Largura): TStringList` | função | Linux/Qt6 | quebra por palavras pela largura medida | `DesenhaControle` |
| `DesenhaControle(C, R)` | método | Paridade | desenha um rótulo, imagem ou forma do modelo com os dados do registro | `DesenhaModelo`, `DesenhaPainelInterno` |
| `DesenhaModelo(Cartao, Modelo)` | método | Paridade | posiciona os filhos pelo `Align` dentro do cartão, como o `TDBCtrlGrid` | `Paint` |
| `DesenhaPainelInterno(P, R)` | método | Paridade | painel dentro do modelo (no Delphi, `TGridPanel` com colunas em porcentagem) | `DesenhaModelo` |
| `Paint` | método | Paridade | percorre os registros visíveis e desenha cada cartão; chama `OnPaintPanel` | LCL |
| `MouseDown`, `KeyDown`, `DoMouseWheel` | métodos | Paridade | seleção por clique, setas/PageUp/PageDown e roda do mouse | LCL |

### 4.9 `uGradeVideos` — `TGradeVideos`

Grade de miniaturas da Coletânea On-line > Vídeos (`TCustomDrawGrid`). As
miniaturas chegam em base64 e são decodificadas aos poucos por um timer.

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `TGradeVideos.Create`, `Destroy` | construtor/destrutor | Linux/Qt6 | cria os timers de decodificação e de pré-carga; o destrutor desliga os timers e libera as miniaturas | `TfmIndex.CriaGradeVideos` |
| `Limpa` | método | Linux/Qt6 | apaga itens e miniaturas | `fmMenu` (`lista_coletaneas_web`, troca de canal/lista) |
| `Adiciona(VideoID, Titulo, Imagem64)` | método | Linux/Qt6 | acrescenta um vídeo | `fmMenu.lista_coletaneas_web` |
| `Conclui` | método | Linux/Qt6 | reorganiza, volta ao topo e liga a decodificação | `fmMenu.lista_coletaneas_web` |
| `Colunas`, `IndiceDe(aCol, aRow)`, `Reorganiza`, `DoOnResize` | métodos | Linux/Qt6 | número de colunas pela largura e índice do item na célula | interna |
| `DecodificaItem(idx)`, `TimerTick(Sender)` | métodos | Linux/Qt6 | decodifica as miniaturas, primeiro as visíveis, poucas por vez, sem travar a interface | interna |
| `InvalidaItem(idx)`, `DesenhaProvisoria(R)`, `DrawCell(...)` | métodos | Linux/Qt6 | pintura do cartão (miniatura ou provisória, título em até N linhas, destaque) | LCL |
| `QuebraLinhas(C, txt, larg, maxLinhas)` | função | Linux/Qt6 | quebra o título por largura, com "..." | `DrawCell`; `fmMenu.bgOnlListaDrawItem` |
| `ComparaNatural(a, b): Integer` | função | Paridade | ordem natural ("Parte 2" antes de "Parte 10"), ignorando pontuação | `fmMenu.OrdenaNatural` |
| `Relevante(c)` | aninhada | Paridade | letra, dígito ou byte de caractere acentuado | `ComparaNatural` |
| `SelectCell`, `AbreItem(idx)` | métodos | Linux/Qt6 | não seleciona célula vazia; abre o vídeo (`OnAbreVideo`) | interna |
| `MouseDown`, `MouseUp`, `MouseMove`, `MouseLeave`, `KeyDown` | métodos | Linux/Qt6 | clique abre (só se o botão for solto no mesmo cartão); Enter/Espaço abrem; parar o mouse sobre um cartão agenda a pré-carga | LCL |
| `TimerPreTick(Sender)` | evento | Linux/Qt6 | dispara `OnPreCarrega` do cartão sob o mouse | timer interno → `TfmIndex.GradeVideosPreCarrega` |

### 4.10 `uXMLClientDataSet`

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `CarregaXML(ds, arquivo): Boolean` | função | Paridade, Correção | lê o XML no dataset mesmo aberto, preserva e refaz a ordenação. Com arquivo ilegível, deixa a lista vazia e guarda a cópia `<arquivo>.erro` | `dmComponentes`; `fmMenu` e `fmLiturgia` (8 cargas de XML) |
| `GravaXML(ds, arquivo)` | procedimento | Paridade, Segurança | grava no formato do Delphi num temporário e troca no fim | `dmComponentes` (Itens Agendados, categorias) |
| `LeDataXML(s, out data): Boolean` | função | Paridade | aceita `aaaammdd` (Delphi, com ou sem hora) e o texto local antigo do port | `RestoreRecord` |
| `TipoComSubtipo(tipo, subtipo, out ft)` | função | Paridade | traduz `fieldtype`+`SUBTYPE` do Delphi (`Text`, `Binary`...) | `LoadFieldDefs` |
| `TXMLDatapacketReaderCDS.LoadFieldDefs`, `StoreFieldDefs` | métodos | Paridade | lê e grava as definições com `WIDTH`/`SUBTYPE` em maiúsculas | leitor/escritor do `TBufDataset` |
| `Maiuscula(nome)` | aninhada | Paridade | renomeia o atributo para maiúsculas | `StoreFieldDefs` |
| `TXMLDatapacketReaderCDS.StoreRecord`, `RestoreRecord` | métodos | Paridade | grava e lê cada linha com a data no formato do Delphi | leitor/escritor do `TBufDataset` |
| `GuardaCopia(arquivo)` | procedimento | Segurança | copia o arquivo ilegível para `.erro` (só a primeira versão) | `CarregaXML` |

### 4.11 `uTextoRico`

Tipos: `TAlinhamentoTexto = (atEsquerda, atCentro, atDireita, atJustificado)`;
`TEstadoTexto` (negrito, itálico, sublinhado, riscado, fonte, tamanho, cor,
realce, alinhamento onde está o cursor).

**Conversões (independentes do Qt):**

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `Cp1252ParaUnicode(b)` | função | Paridade | 0x80–0x9F da cp1252 para Unicode | interna |
| `BytesParaTexto(dados): string` | função | Paridade | texto puro em UTF-8 ou ANSI do Windows | `TRCarrega`; `fmMenu.bsSkinSpeedButton38Click` |
| `EhRtf(dados): Boolean` | função | Paridade | começa com `{\rtf` | `TRCarrega` |
| `CorHtml(c)`, `EscapaHtml(w)` | funções | Linux/Qt6 | cor e texto para HTML | `TLeitorRtf.ComoHtml` |
| `TLeitorRtf.Create`, `Destroy`, `Le` | classe interna | Paridade | analisador de RTF (grupos, palavras de controle, `\'hh`, `\uN`, tabelas de fonte e cor, parágrafos) | `RtfParaHtml` |
| `Empilha`, `Desempilha`, `PalavraDeControle`, `Liga`, `Caractere`, `TextoDeTabela`, `ParagrafoAtual`, `FechaParagrafo`, `NomeFonte`, `MesmasProps` | métodos e funções auxiliares | Paridade | estado de formatação por grupo, *runs* de texto e parágrafos | `TLeitorRtf.Le` |
| `TLeitorRtf.ComoHtml`, `ComoTexto` | métodos | Linux/Qt6 | documento em HTML do `QTextEdit`, ou em texto puro | `RtfParaHtml` |
| `RtfParaHtml(rtf, out textoPuro): string` | função | Linux/Qt6 | RTF para HTML e texto puro | `TRCarrega` |
| `EscapaRtf(w): RawByteString` | função | Paridade | texto para RTF de 7 bits (`\'hh` em Latin-1, `\uN?` no resto) | `TGravadorRtf` |
| `TGravadorRtf.Create`, `Destroy`, `IndiceFonte`, `IndiceCor`, `Paragrafo`, `FimParagrafo`, `Trecho`, `Resultado` | classe interna | Paridade | monta RTF compatível com o RichEdit (tabelas de fonte e cor, `\ql/\qc/\qr/\qj`, `\b`, `\i`, `\ul`, `\strike`, `\cf`, `\highlight`) | `TextoPuroParaRtf`, `DocumentoParaRtf` |
| `TextoPuroParaRtf(texto, fonte, tamanho)` | função | Paridade | texto sem formatação em RTF | `TRSalva` (sem Qt) |
| `LeArquivo(arquivo)` | função | Linux/Qt6 | bytes do arquivo | `TRCarrega` |
| `GravaArquivo(arquivo, dados)` | procedimento | Segurança | grava num `.tmp` e troca: quem lê nunca vê o arquivo pela metade, e falta de espaço não destrói as anotações anteriores | `TRSalva` |

**Ponte com o `QTextEdit` (só com `LCLQt6`):**

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `Editor(m): QTextEditH` | função | Linux/Qt6 | *handle* Qt do memo (nil se não alocado) | todas as `TR*` |
| `QCorParaTColor`, `TColorParaQCor` | funções | Linux/Qt6 | conversão de cores | `TRAplicaCor`, `TRAplicaRealce`, `TRLeEstado`, `CorDoPincel` |
| `FonteDoFormato(f, padrao)`, `CorDoPincel(f, prop)`, `FontePadrao(doc, out nome, out tamanho)` | funções | Linux/Qt6 | leitura do formato de um trecho | `DocumentoParaRtf`, `TRLeEstado` |
| `DocumentoParaRtf(te)` | função | Paridade | percorre blocos e fragmentos do documento e gera RTF | `TRSalva` |
| `EmiteRun` | aninhada | Paridade | fecha o trecho com formatação igual | `DocumentoParaRtf` |
| `TextoRicoDisponivel(m)` | função | Linux/Qt6 | o memo tem editor Qt | `fmMenu`: `AnotacaoRica`, `RichEditEnter`, `RichEditKeyDown` |
| `TRAlternaEstilo(m, estilo)` | procedimento | Paridade | liga/desliga negrito, itálico, sublinhado ou riscado | `fmMenu`: `btfsBoldClick`, `btfsItalicClick`, `btfsUnderlineClick`, `btfsStrikeOutClick`, `RichEditKeyDown` |
| `TRAplicaFonte`, `TRAplicaTamanho`, `TRAplicaCor`, `TRAplicaRealce` | procedimentos | Paridade | fonte, tamanho, cor do texto e realce | `fmMenu`: `fcTxtIChange`, `seTxtITamanhoChange`, `cbColorTxtIChangeColor`, `cbColorRTxtIChangeColor` |
| `TRAlinha(m, a)` | procedimento | Paridade | alinhamento do parágrafo | `fmMenu`: `bttaLeftJustifyClick`, `bttaCenterClick`, `bttaRightJustifyClick` |
| `TRLimpaFormatacao(m)` | procedimento | Paridade | volta ao formato padrão (o "Limpar Formatação" do Delphi) | `fmMenu.bsSkinSpeedButton44Click` |
| `TRApagaTudo(m)` | procedimento | Correção | apaga como edição do usuário (entra no desfazer e marca modificado), para a anotação apagada ser gravada | `fmMenu.bsSkinSpeedButton45Click` |
| `TRLeEstado(m, out e)` | função | Paridade | formato onde está o cursor (o `SelAttributes`/`Paragraph` do Delphi) | `fmMenu.SincronizaBarraAnotacoes` |
| `TRCarrega(m, arquivo)` | procedimento | Paridade | carrega RTF ou texto puro no editor | `fmMenu`: `LiturgiaCalendarClick`, `bsSkinSpeedButton38Click` |
| `TRCopia(origem, destino)` | procedimento | Paridade | copia o documento formatado (tela estendida) | `fmMenu.copiaDadosTelaExtendida` |
| `TRModificado(m)` | função | Paridade | houve alteração desde a carga | `fmMenu.RichEdit1Exit` |
| `TRSalva(m, arquivo)` | procedimento | Paridade, Segurança | grava RTF compatível com o Windows | `fmMenu`: `RichEdit1Exit`, `bsSkinSpeedButton43Click` |

### 4.12 `uMediaPlayer` — `TMediaPlayer`

Constantes `MCIERR_*` (264, 275, 277, 296) e `TMPMode`, como no VCL.

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `erroBassParaMCI(err)` | função | Paridade | erro do BASS → código MCI (arquivo não encontrado ou interno) | `Open` |
| `Create`, `Destroy` | construtor/destrutor | Linux/Qt6 | estado inicial; o destrutor fecha o canal | `fmMenu` (`MediaPlayer1`), `fmStubs` |
| `msAtual`, `atualizaLength`, `GetPosition`, `SetPosition` | métodos | Paridade | posição e duração em ms, como o MCI | propriedade `Position`; `fmMenu` (barra do player) |
| `Open` | método | Paridade | `BASS_Init` (se preciso) + `BASS_StreamCreateFile`; erro em `Error` | `fmMenu.player`/`abrirArquivo` |
| `Play`, `Pause`, `Stop`, `Resume` | métodos | Paridade | como o MCI: `Stop` não rebobina; `Play` sem arquivo aberto é ignorado | `fmMenu` (botões do player, controle remoto) |
| `Close` | método | Paridade | para e libera o canal (`BASS_StreamFree`), sem `BASS_Free` | `Open`, `Destroy`, `fmMenu` |

### 4.13 `uAreaUtil`

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `CarregaX11: Boolean` | função | Linux/Qt6 | carrega a `libX11.so.6` dinamicamente (sem dependência fixa) | `DescontaPaineisX11` |
| `IgnoraErroX(d, ev)` | função | Linux/Qt6 | ignora erros do X (janela fechada entre a lista e a leitura) | `DescontaPaineisX11` |
| `LePropriedade(...)` | função | Linux/Qt6 | lê uma propriedade de inteiros de 32 bits de uma janela | `DescontaPaineisX11` |
| `Cruza(a, b): Boolean` | função | Linux/Qt6 | dois retângulos se cruzam | `DescontaPaineisX11` |
| `DescontaPaineisX11(var r): Boolean` | função | Linux/Qt6 | desconta da área os painéis (`_NET_WM_STRUT(_PARTIAL)`) que cobrem aquele monitor | `AreaUtilDoMonitor` |
| `EscalaDoMonitor(mon): Double` | função | Linux/Qt6 | fator de escala (DPI) da tela no Qt | `AreaUtilDoMonitor` |
| `AtualizaListaMonitores` | procedimento | Correção | refaz `Screen.Monitors` quando o Qt tem outro número de telas (monitor ligado ou desligado) | `MonitorDoRetangulo`; `fmMenu`: `lista_monitores`, `monitores`, `MonitorExiste`, `sTabSheet15Show` |
| `NomeSaidaDoMonitor(r): string` | função | Linux/Qt6 | nome da saída (`HDMI-1`...) da tela que contém o retângulo, para o `--screen-name` do `mpv` | `fmVideoOn.IniciaMpv` |
| `AreaUtilDoMonitor(mon): TRect` | função | Linux/Qt6 | área útil do monitor (sem painéis); se a reserva for absurda, usa a do Qt | `fmMenu`: `AplicaMaximizeFrameless`, `GaranteMaximizada`, `GaranteJanelaVisivel`, `TimerJanelaTimer`, `PreparaOperador` |
| `MonitorDoRetangulo(r): TMonitor` | função | Linux/Qt6 | monitor com a maior interseção com o retângulo | `fmMenu.AplicaMaximizeFrameless` |

### 4.14 `uRede`, `uHttpClient`, `uBaixaCatalogo`

| Rotina | Unit | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|---|
| `TemRotaPadrao: Boolean` | `uRede` | função | Linux/Qt6 | há rota padrão em `/proc/net/route` | `TemConexaoInternet` |
| `ConectaTcp(ip, porta, timeoutMs)` | `uRede` | função | Linux/Qt6 | conexão TCP não bloqueante com prazo (`select`) | `TemConexaoInternet` |
| `TemConexaoInternet(TimeoutMs = 1500)` | `uRede` | função | Linux/Qt6 | rota padrão e TCP na porta 443 de 1.1.1.1, 8.8.8.8 ou 9.9.9.9 (pelo IP, sem DNS); resultado guardado por 10 s | `fmMenu.InternetGetConnectedState` |
| `AplicaToken(http, apiToken)` | `uHttpClient` | procedimento | Paridade | cabeçalhos `Api-Token` e `User-Agent` iguais aos do Indy do Delphi | `HttpGet`, `HttpPostForm` |
| `HttpGet(url, apiToken, tentativas)` | `uHttpClient` | função | Linux/Qt6 | GET HTTPS com nova tentativa | `fmMenu` (parâmetros e API), `fmHelp`, `uBaixaCatalogo` |
| `HttpPostForm(url, formData, apiToken, tentativas)` | `uHttpClient` | função | Linux/Qt6 | POST de formulário | `fmMenu` (envio de formulário da API) |
| `TBaixaCatalogo.Create(...)` | `uBaixaCatalogo` | construtor | Linux/Qt6 | thread (sem `FreeOnTerminate`) para baixar um catálogo, com URL alternativa | `fmMenu.atualiza_coletaneas_web` |
| `TBaixaCatalogo.Execute` | `uBaixaCatalogo` | método | Linux/Qt6 | baixa e entrega o resultado na thread principal (`QueueAsyncCall` → `TfmIndex.CatalogoBaixado`, que espera e libera a thread) | thread |

### 4.15 `uAtualizaYtDlp`

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `PastaBinLocal`, `CaminhoYtDlpLocal` | funções | Linux/Qt6 | `<dir_dados>/bin/yt-dlp` | interna |
| `Executavel(caminho)` | função | Linux/Qt6 | arquivo existe e tem permissão de execução | `YtDlpLocalUtilizavel` |
| `YtDlpLocalUtilizavel: string` | função | Linux/Qt6 | caminho da cópia local, se utilizável | `fmVideoOn.ProcuraYtDlp` |
| `RodaVersao(caminho, limiteMs, paraInterface, cancelado, out detalhe)` | função | Linux/Qt6 | roda `--version` com prazo, lendo a saída sem travar | `VersaoDoYtDlp`, `TBaixaYtDlp.Execute` |
| `Le` | aninhada | Linux/Qt6 | esvazia o *pipe* de saída | `RodaVersao` |
| `VersaoDoYtDlp(caminho)` | função | Linux/Qt6 | versão instalada | `BaixaAtualizaYtDlp` |
| `TBaixaYtDlp.Create`, `Destroy`, `Recebendo`, `Cancela`, `Execute` | thread | Linux/Qt6, Segurança | baixa o binário oficial para um temporário, valida o cabeçalho (ELF no Linux, MZ no Windows; não uma página de erro), testa `--version` e só então troca o arquivo | `BaixaAtualizaYtDlp` |
| `CabecalhoValido(arq, out motivo)` | função | Segurança | os primeiros bytes são de um executável | `TBaixaYtDlp.Execute` |
| `TJanelaProgresso.CriaPara`, `Tick`, `CancelaClick`, `FechaQuery` | form criado em código | Linux/Qt6 | progresso com Cancelar; fechar a janela cancela e espera a thread terminar | `BaixaAtualizaYtDlp` |
| `Avisa(texto, tipo)` | procedimento | Linux/Qt6 | mensagem final (no teste automático vai para a saída padrão) | `BaixaAtualizaYtDlp` |
| `BaixaAtualizaYtDlp(caminhoAtual): Boolean` | função | Linux/Qt6 | fluxo completo de baixar/atualizar, sem `sudo` | `fmVideoOn.AtualizaSuporteYouTube` |

### 4.16 `uApagaPasta`, `uMensagens`

| Rotina | Unit | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|---|
| `ApagaConteudoPasta(pasta, apagaPasta): Boolean` | `uApagaPasta` | função | Segurança | apaga o conteúdo (e, se pedido, a pasta) usando `lstat`: um link simbólico é removido sem seguir o destino | `fmMenu.RecursiveDelete` |
| `PerguntaSimNao(aMsg, aTitulo): Boolean` | `uMensagens` | função | Paridade | pergunta com botões "Sim"/"Não" em português; `LOUVORJA_AUTO_YES=1` responde Sim nos testes | `fmMenu`, `fmMusica`, `fmMusicaOperador`, `fmMusicaRetorno`, `fmEditorSlides`, `fmItensAgendados`, `fmArquivosExcesso`, `fmArquivosFalta`, `fmIniciando` |
| `PerguntaSimNaoCancelar(aMsg, aTitulo): TModalResult` | `uMensagens` | função | Paridade | "Sim"/"Não"/"Cancelar" (salvar antes de sair) | `fmEditorSlides.SalvarAntes` |

### 4.17 `fmStubs` — `TfmIndexStub`

Legado da fase em que os forms ainda não tinham sido portados. A unit declara
`TDiasArray` (usado por `fmCopiaLiturgiaDia` e `fmMenu`) e a classe
`TfmIndexStub`, uma versão mínima do `fmIndex`. A instância
`fmStubs.fmIndex` é criada na `initialization` da unit e liberada na
`finalization`. **O `TfmIndex` real não herda do stub**, e todo o código atual
chama o form verdadeiro de forma qualificada (`fmMenu.fmIndex`), inclusive o
`dmComponentes` e o `fmTransmitir`. Por isso as rotinas abaixo não têm chamada
ativa. Ficaram como esboço e podem ser removidas numa limpeza futura, com
teste.

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `NovoL`, `NovoP`, `NovoI`, `NovoB` | funções | Linux/Qt6 | criam rótulo, painel, imagem e botão com dono e pai | `CriaControles` |
| `TfmIndexStub.CreateNew(AOwner)` | construtor | Linux/Qt6 | título, pastas (`LOUVORJA_DIR_CONFIG`/`_DIR_DADOS`) e controles mínimos | `initialization` da própria unit |
| `CriaControles`, `NovoBtn` | método e aninhada | Linux/Qt6 | cria `MediaPlayer1` e os botões que o código antigo tocava | `CreateNew` |
| `GetIP`, `VersaoExe` (`'0.0.0-port'`), `lerParam`, `gravaParam`, `removeTagsHTML`, `RemoveAcento`, `termo_busca` | métodos | Paridade | cópias simplificadas das rotinas do `TfmIndex` | sem chamada ativa (o real está em `fmMenu`) |
| `buscaMusicas`, `SorteioContador`, `escSBTempo`, `abreLetraMusica`, `abreVideoOn`, `carregaBiblia`, `carregaConfiguracoes`, `carregaLiturgia`, `inicializaBiblia`, `processaArquivo`, `DBCtrlGridBibliaLivroClick`, `DBCtrlGridBibliaVersiculoClick`, `FormKeyUp`, `btAddSorteioClick`, `btAddSorteioNMClick`, `btAnotTempoClick`, `btBibVersAntClick`, `btBibVersSegClick`, `btIniciarCronoClick`, `btSortearClick`, `btZerarCronoClick`, `btplFecharClick`, `btplPauseClick`, `btplPlayClick`, `lit_modItem_textoClick` | métodos vazios | Linux/Qt6 | esboços da fase de stubs | sem chamada ativa |

### 4.18 `fmCommon`

Só tipos, sem rotinas: `TBaseForm`, `TBaseDBGrid`, `TMonitorInfo` e
`TMonitorInfoArray`, `TParamItem`, `TSlideAction = (saPri, saUlt, saProx,
saAnt, saProxGrava)`, `TSlideType = (stCapa, stLetra, stMidia)`.

---

## 5. Inventário: rotinas do port nas units vindas do Delphi

As tabelas listam só as rotinas que **não existem** no `.pas` do Delphi.

### 5.1 `fmMenu` (`TfmIndex`, janela principal)

**Substitutos da WinAPI** (declarados só fora do Windows, com o mesmo nome e
assinatura, para o corpo das rotinas do Delphi não mudar):

| Rotina | Tipo | Motivo | O que faz no Linux | Onde é usada |
|---|---|---|---|---|
| `ShellExecute(...)` | função | Linux/Qt6 | abre o arquivo ou URL com `OpenURL`; devolve 33 (sucesso da WinAPI) | `abrirArquivo`, `RestartApplication`, `btRestaurarCapaProgramaClick`, `ReabrePrograma` |
| `InternetGetConnectedState(...)` | função | Linux/Qt6 | teste real por `uRede.TemConexaoInternet` | `abreVideoOn`, `atualiza_coletaneas_web`, `verVersao`, `Button2Click`, `bsAppMenu1Items7Click` |
| `SetWindowLong`, `GetWindowLong` | funções | Linux/Qt6 | sem efeito; o estilo da janela é tratado pelo LCL/Qt | `FormCreate`, `btwsMaximizedClick` |
| `GetWindowRect`, `GetCursorPos` | funções | Linux/Qt6 | repassam ao `LCLIntf` (que devolve `Integer`, convertido para `Boolean`) | `MouseWheel` |
| `GetCommandLine: string` | função | Linux/Qt6 | linha de comando montada com `ParamStr` | `carregaParams`, `sTabSheet16Show` |
| `CopyFile(origem, destino, bFailIfExists)` | função | Linux/Qt6 | cópia por `TFileStream` (também usada pelo `fmAtualiza`) | `arquivoFixo`, `carregaPacoteAvulsa`, `sincronizaAvulsaNoPacote`, `importaArquivoLiturgia` |
| `AddFontResource`, `RemoveFontResource` | funções | Linux/Qt6 | sem efeito: as fontes vêm do `fmFontes` | `usaFontes` |

`SystemParametersInfo` não é imitada: vale a do `LCLIntf`, que no Qt6 lê `QApplication.wheelScrollLines` (`SPI_GETWHEELSCROLLLINES`) e a área útil da tela (`SPI_GETWORKAREA`). As imitações `InternetOpen`, `GetFileVersionInfoSize`, `GetFileVersionInfo` e `VerQueryValue` saíram em 15/12/2026: os únicos chamadores ficam em `{$IFDEF MSWINDOWS}`, onde vale a API real.
| `DragAcceptFiles(...)` | procedimento | Linux/Qt6 | sem efeito: os arquivos soltos chegam por `AllowDropFiles`/`OnDropFiles` (`FormDropFiles`) | `FormCreate`, `FormDestroy` |
| `HlinkNavigateString(...)` | função | Linux/Qt6 | abre a URL com `OpenURL` | — |

**Utilitários de unit:**

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `DescartaForm(var f)` | procedimento | Correção | libera uma projeção já fechada (`ReleaseComponent`) e zera o ponteiro global; fim do vazamento de 120 → 300 MB | `FormKeyUp`, `abreLetraMusicaInterno`, `abreLetraMusicaAlbum`, `btplFecharClick` |
| `Lumi(c)`, `ContrasteComFundo(c)` | funções | Linux/Qt6 | luminância aproximada; texto preto ou branco conforme o fundo | `AplicaCorAppMenuItem`, `AplicaTemaJanela`, `ReaplicaCoresFixas` |
| `AplicaIconeJanela(AForm)` | procedimento | Linux/Qt6 | põe o ícone do programa na janela e na barra de tarefas | `fmIniciando.Arranca`, `verVersao`, `TfMusica.AplicaIconeJanela` |
| `CorOu(s, def)` | função | Correção | `StringToColor` tolerante (vazio ou inválido → padrão) | `corCampoBusca`, `focoAplicacao`, `pnlfmSubTituloRib*`, `AplicaTema` |
| `LerBytesArquivo(arq): TBytes` | função | Linux/Qt6 | arquivo inteiro em bytes (substitui a leitura de entrada de zip do Delphi) | `leGeralSlides` |
| `EsvaziaDataset(ds)` | procedimento | Linux/Qt6 | `EmptyDataSet` do `TClientDataSet`: fecha e reabre o `TBufDataset` | `Button1Click`, `carrega_monitores`, `ExcluirTodas1Click` |
| `AnexarTextoUtf8(caminho, texto)` | procedimento | Linux/Qt6 | `TFile.AppendAllText` | `gravaLog` (`louvorja.log`) |
| `SubstituiArquivo(origem, destino)` | função | Linux/Qt6, Segurança | `MoveFileEx(REPLACE_EXISTING)`: `rename` atômico | `gravaLiturgiaJson`, `gravaParamLote`, `sincronizaAvulsaNoPacote` |
| `JuntaIdsLiturgia(lista)` | função | Correção | ids de um dia da liturgia no formato `id1;id2;` (os outros itens sumiam ao trocar de dia) | `salvaItensLiturgia`, `btCopiaLitSelClick` |
| `LarguraAba(pc, indice)` | função | Linux/Qt6 | largura estimada da aba pelo texto (no LCL `TTabSheet.Width` é a do cliente) | `PaginaMenuAtiva` |
| `LiberaComFilhos(c)` | procedimento | Correção | libera o painel **e** os filhos (no LCL os filhos com dono no form sobreviviam e davam "Duplicate name" ao voltar a um dia da liturgia) | `carregaItemLiturgia`, `carregaLiturgia` |
| `OrdenaNatural(List, Index1, Index2)` | função | Paridade | `CustomSort` com `ComparaNatural` | `lista_coletaneas_web` |
| `AchaTexto(Sub, Texto, Inicio)` | aninhada | Linux/Qt6 | busca sem diferenciar maiúsculas em `UnicodeString` (o `FindText` do Delphi) | `Localizar` (realce do termo no texto) |
| `arquivoFixo(caminho)` | aninhada | Correção | dá cópia permanente ao arquivo de um item da Avulsa copiado para outro dia (o original está no `dir_temp`) | `btCopiaLitSelClick` (Copiar Selecionados) |
| `LjaEmUtf8(arq)` | função | Paridade | cópia UTF-8 do `slides.lja` gravado em cp1252, para o `TIniFile` | abertura de `.slja` |
| `CaminhoDoLja(s)`, `CaminhoOrigem(s)` | aninhadas | Paridade | caminhos `audio\x`/`imagens\x` e `*` (pasta do programa) para o disco local | abertura e gravação de `.slja` |
| `arquivosDaPasta(pasta)` | função | Linux/Qt6 | `TDirectory.GetFiles` (só arquivos) | `carregaPacoteAvulsa`, `sincronizaAvulsaNoPacote` |
| `apagaPastaInteira(pasta)` | procedimento | Linux/Qt6 | `TDirectory.Delete` recursivo | `limpaExtracaoAvulsa` |
| `CliqueNoLapis(g)` | função | Paridade | clique na coluna do lápis edita; no resto da linha, executa | `dbctrlCategoriasItensAgendadosCellClick`, `dbctrlItensAgendadosCellClick` |
| `Clareia(c, peso)` | função | Linux/Qt6 | mistura a cor com branco | `TBotaoJanela.Paint` |
| `ReiniciaEstadoBotao(b)` | procedimento | Correção | devolve o `TSpeedButton` ao estado normal quando o overlay do menu "roubou" o `MouseUp` | `btAppMenuClick`, `btAppMenuVoltarClick` |

**Classes auxiliares declaradas no `fmMenu`:**

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `TfmColorButton.SetColorValue`, `Paint`, `Click` | métodos | Paridade | substitui o `TbsSkinColorButton`: mostra a cor e abre o seletor (`OnChangeColor`) | os 24 botões de cor de Opções; cores do Texto Interativo |
| `TCardAlbum.Create`, `Destroy`, `CarregaCapa`, `Paint` | métodos | Paridade | cartão de álbum com capa (imagem inválida = cartão sem capa) | `fExibeColetaneas` |
| `TBotaoJanela.Create`, `Paint` | métodos | Paridade | botões minimizar/maximizar/fechar com realce (fechar em vermelho) | barra de título |
| `TFileNameEdit.RunDialog` | método | Linux/Qt6 | não abre o diálogo padrão quando há `OnButtonClick` (usa o seletor do programa) | campos de arquivo de Opções |

**Janela *frameless*, monitores e arranque:**

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `DesenhaGlyphJanela(btn, tipo)` | método | Linux/Qt6 | desenha o ícone de minimizar/maximizar/restaurar/fechar | `FormCreate`, `btwsMaximizedClick` |
| `CriaArestasRedimensionamento`, `ConfigAresta(...)`, `AtualizaArestasRedimensionamento`, `IniciaRedimensionamento(...)` | métodos | Linux/Qt6 | arestas invisíveis de 5 px que iniciam o redimensionamento nativo (`QWindow_startSystemResize`); somem com a janela maximizada, voltam ao topo dos irmãos a cada página aberta e soltam o tamanho fixo que o LCL impõe ao form `bsNone` | `FormCreate`, `FormResize`, `abrePagina` |
| `EstaMaximizado: Boolean` | método | Linux/Qt6 | maximizado pela geometria (o `WindowState` no Qt é assíncrono) | arestas, barra de título |
| `AplicaMaximizeFrameless(valor)` | método | Linux/Qt6 | maximiza/restaura por `SetBounds` na área útil do monitor e guarda o tamanho anterior | `btwsMaximizedClick` |
| `GaranteMaximizada` | método | Linux/Qt6 | confirma a geometria maximizada depois do `Show` | `fmIniciando.Arranca` |
| `AplicaGeometria(r)` | método | Linux/Qt6 | força a geometria mesmo que o LCL ache que já está nela | `AplicaMaximizeFrameless`, `GaranteMaximizada`, `GaranteJanelaVisivel`, `TimerJanelaTimer` |
| `GaranteJanelaVisivel(Data)` | método (fila) | Correção | reaplica visibilidade, geometria e frente depois do arranque | `fmIniciando.Arranca`, `TimerJanelaTimer` |
| `JanelaExposta(f): Boolean` | função | Correção | a janela nativa está mesmo na tela (`QWidget_windowHandle` + `isExposed`) | `TimerJanelaTimer` |
| `TimerJanelaTimer(Sender)` | evento | Correção | rede de segurança do arranque: até 3 tentativas de mostrar a janela retirada pelo gerenciador de janelas; registra "Janela principal fora da tela" | timer criado no arranque |
| `MonitorExiste(cfg)`, `IndiceMonitor(cfg)` | métodos | Correção | monitor configurado que não existe vai para o principal | abertura de música, vídeo, player; `fmVideoOn` |
| `PreparaOperador(idxMonitor)` | método | Correção | Tela do Operador maximizada com borda, como no Delphi: posiciona na área útil do monitor escolhido, mostra e então maximiza (o port antigo a abria em tela cheia sem borda) | `abreLetraMusicaInterno`, `abreLetraMusicaAlbum` |
| `TimerContrasteTick(Sender)`, `TelaAtivaMudou(Sender)` | eventos | Linux/Qt6 | verificam o contraste periodicamente e a cada troca de janela ativa (`uContraste`) | `FormCreate` |
| `DumpAppButtonInfo(etiq)` | método | Teste | diagnóstico do botão do menu (`LOUVORJA_DEBUGZ=1`) | `FormCreate`, `fmIniciando` |

**Teclado e controle remoto:**

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `FormAtiva`, `EstaAtiva(f)` | métodos | Paridade | janela alvo das teclas, como o Delphi via a janela ativa | `FormKeyUp` |
| `ControleLivre: Boolean` | método | Correção | campo com `Tag = 9999` fica com as setas | `FormKeyUp` |
| `DigitandoTexto: Boolean` | método | Correção | com foco num campo de texto, Ctrl+V e outros atalhos são do campo | `FormKeyUp` |
| `TeclaRemota(tecla)` | método | Correção | tecla do controle remoto entregue ao tratamento de teclas (antes o `keybd_event` era vazio no Linux) | `fmTransmitir.EnviaTecla` |

**Música, lista e player:**

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `abreLetraMusicaInterno(tipo, ppar, musicaID, audio)` | método | Correção | corpo do `abreLetraMusica` do Delphi; o público ganhou uma guarda (`AbrindoMusica`) contra abertura dupla | `abreLetraMusica` |
| `MostraListaMusica`, `FocaListaMusica`, `TimerFocoListaTick` | métodos | Correção | devolve o foco à lista de músicas depois que todas as projeções fecham | `sbClick`, `btMusicaSlideMusicaClick`, `TfMusica.FormClose` |
| `abreVideoLocal(url)` | método | Linux/Qt6 | vídeo local do player de arquivos vai para o `mpv` (`fmVideoOn.AbreArquivo`) | `player` |
| `DBGrid2KeyDown(...)` | evento | Paridade | Enter/setas na grade da Localizar Músicas | `.lfm` (`DBGrid2.OnKeyDown`) |
| `FiltraColetPerso(DataSet, Accept)` | evento | Linux/Qt6 | filtro das Coletâneas Personalizadas (o FPC não aceita `LIKE` em `Filter`) | `tsPersonalizadasShow`, `bsSkinButton1Click` |
| `ckgColetaneasItemClick`, `ckgFiltrosItemClick` | eventos | Linux/Qt6 | o `TCheckGroup` do LCL avisa por item; repassam aos `OnClick` do Delphi | `.lfm` |
| `MoveAlbunsSelecionados(gDB, desativar)` | método | Correção | ativa/desativa álbuns com `CommitRetaining` (a mudança se perdia ao fechar) | `gridAlbAtDblClick`, `gridAlbInatDblClick` |
| `gradeCartoesResize`, `CarregaIconesCartoes` | métodos | Paridade | colunas/linhas e ícones das grades de Infantis e Doxologia | `FormCreate`, `tsMusicasInfantisShow`, `tsDoxologiaShow` |

**Coletâneas On-line:**

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `IndicaAtualizacaoCatalogo(p, ativo)` | método | Linux/Qt6 | status discreto e botões desabilitados durante o download | `atualiza_coletaneas_web`, `CatalogoBaixado` |
| `CatalogoBaixado(Data)` | método (fila) | Linux/Qt6 | aplica o SQL do catálogo na thread principal e libera a thread | `TBaixaCatalogo` |
| `bgOnlListaDrawItem(...)` | evento | Paridade | item da lista de canais/listas com miniatura e nome | `lista_coletaneas_web` |
| `CriaGradeVideos`, `GradeVideosPreCarrega`, `GradeVideosAbre` | métodos | Linux/Qt6 | cria a `TGradeVideos`; pré-carga do link ao parar o mouse; abre o vídeo | `FormCreate`, `bgOnlVideosButtonClicked` |

**Anotações (texto rico):**

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `RichEdit1KeyUp`, `RichEdit1MouseUp` | eventos | Paridade | atualizam a barra de formatação depois que o cursor anda | `.lfm` |
| `AnotacaoRica(Sender): Boolean` | método | Linux/Qt6 | o editor ativo tem formatação rica disponível | botões de formatação |
| `SincronizaBarraAnotacoes`, `Baixa(nome, valor)` | método e aninhada | Paridade | estado da barra pelo formato do cursor (`TRLeEstado`) | `RichEditEnter`, botões de estilo |
| `arqAnotacoesLiturgia(dia)` | método | Paridade | caminho do `.rtf` das anotações do dia | `LiturgiaCalendarClick`, `RichEdit1Exit` |

**Bíblia:**

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `termo_busca_biblia(campo, busca)` | método | Correção | busca sem acento na Bíblia (que não tem coluna sem acento) e apóstrofo dobrado no SQL | `carregaBiblia` |
| `dblBibVersao2Change`, `dblBibVersaoChange` | eventos | Correção | troca de versão pelo `KeyValue` (o `OnClick` do LCL lia o registro parado) e refaz a busca na nova versão | `.lfm` |
| `AjustaLarguraVersao(cb)` | método | Linux/Qt6 | largura do combo pelo nome da versão com a fonte do Qt | `carregaBiblia` |
| `GarantePreviaBiblia` | método | Paridade | cria os rótulos da prévia dentro do `pnlBiblia` | `ajustaTexto` |
| `CriaBarraGrade(g)`, `AjustaGradeBiblia` | métodos | Linux/Qt6 | barra de rolagem e geometria das grades de livros, capítulos e versículos | `tsBibliaShow`, `FormResize`, `fmIniciando`, `GridPanel74Resize` |
| `bsSkinExPanel7/8/5`, `pnlBibliaHistorico` (`TfmPainelFormatar`) | .lfm | Linux/Qt6 | eram `TbsSkinExPanel` no Delphi; convertidos em `TPanel`, perderam o título "Livros", "Capítulos", "Versículos" e "Histórico" e o "x" do Histórico. Usam a classe dos painéis Formatar (sem `OnFechar` não há "x"), com 3 px de margem interna e respiro de 2 px entre eles e abaixo da faixa de abas | `AjustaGradeBiblia`, `pnlBibliaHistoricoClose` |
| `BibliaGradeResize` | método | Linux/Qt6 | o Delphi calcula linhas e colunas uma vez, ao abrir, já no tamanho final; no port a grade ainda tinha a largura do projeto (3 livros de ~145×125 px na janela maximizada). Recalcula a cada mudança de tamanho da grade, com as medidas do Delphi | `OnResize` das grades da Bíblia |

**Menu do programa, ribbon e abas:**

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `CriaAppMenuItens`, `OrganizaAppMenu`, `AplicaCorAppMenuItem`, `SelecionaAppMenuItem`, `ItemIndexDaPaginaAtiva`, `MostraAppMenu`, `EscondeAppMenu` | métodos | Paridade | menu do programa (o `TbsAppMenu` do skin): coluna de itens com margens de 25 px, item ativo destacado | `FormCreate`, `btAppMenuClick`, `FormKeyUp`, `FormResize` |
| `btAppMenuClick`, `btAppMenuVoltarClick`, `btAppMenuItemClick`, `btAppMenuItemEnter`, `btAppMenuItemLeave` | eventos | Paridade | abrir, voltar, escolher item e realce ao passar o mouse | `.lfm` e itens criados em código |
| `PintaIconeMenu`, `PintaSetaVoltar`, `CliqueIconeMenu`, `CliqueSetaVoltar`, `GarantePaineisMenu` | métodos | Correção | painéis que desenham os ícones do menu sem o quadrado claro do `TSpeedButton` pressionado | `AlinhaAtalhosRibbon` |
| `CriaGlyphMenuApp` | método | Paridade | ícone de grade 3×3 do botão do menu | `FormCreate`, `AlinhaAtalhosRibbon` |
| `AjustaPaginaSobre`, `gpSobreResize` | métodos | Paridade | as duas colunas de 50% da página Sobre (`TGridPanel` no Delphi) | `FormCreate`, `bsAppMenu1Items1Click` |
| `CriaAbasRibbon` | método | Linux/Qt6 | cria a faixa azul (`TfmFaixaAbas`), a linha de base, os separadores e a rolagem do ribbon | `FormCreate` |
| `AlinhaAtalhosRibbon` | método | Paridade | atalhos (Busca Rápida, Abas, Favoritos, contato, menu, ajuda) presos à borda direita | `CriaAbasRibbon`, `AplicaTemaJanela` |
| `btRibAbasClick`, `btRibFavoritosClick` | eventos | Paridade | atalhos do ribbon (os itens de `bsRibbon1.Buttons`) | `.lfm` |
| `CriaAbasConteudo`, `PageControl1MudouAba`, `RestauraAbaFrente`, `AbaConteudoLargura`, `FechaAbaConteudo`, `AbaConteudoPaint`, `AbaConteudoMouseDown` | métodos | Linux/Qt6 | faixa de abas do conteúdo (Coletâneas, Sorteio, Bíblia...) com ícone e "x" para fechar | `FormCreate` |
| `LigaPaineisDaJuncao`, `PainelDaJuncaoPaint` | métodos | Linux/Qt6 | tiram o relevo do painel encostado na faixa e repintam a faixa quando a cor sob a aba ativa muda (ver 3.11) | `CriaAbasConteudo` |
| `RotulosDosGrupos(pai)` | `uControlesDelphi` | Linux/Qt6 | move o título do grupo para um rótulo cinza de 16 px na base, como o skin | `FormCreate`, `PaginaMenuAtiva`, Editor de Slides |
| `AlargaGrupoPeloTexto(g, titulo)` | `uControlesDelphi` | Linux/Qt6 | alarga o grupo só pelos pixels que faltam ao título ou às legendas dos botões grandes | `RotulosDosGrupos` |
| `AjustaTextosCortados` | método | Linux/Qt6 | caixas de marcar, botões estreitos e `rbDirecao` com a largura do texto real | `FormCreate` |
| `AplicaGradesDelphi` | método | Paridade, Linux/Qt6 | aplica `uGradeDelphi` às 19 faixas do ribbon que não cabiam (especificações do `fmMenu.dfm`) | `FormCreate` |
| `GridPanel7Resize`, `GridPanel23Resize` | eventos | Paridade | layout dos álbuns e dos 8 dias da liturgia (com Avulsa) como os `TGridPanel` | `.lfm` |
| `dbctrlAgendadosDrawColumnCell`, `dbctrlCategoriasItensAgendadosCellClick`, `dbctrlItensAgendadosCellClick` | eventos | Paridade | as grades de Itens Agendados desenham cada linha como o painel do `TDBCtrlGrid` | `.lfm` |
| `CriaCalendariosAgenda` | método | Paridade | coluna escura com os meses empilhados (medidas do Delphi) | `FormCreate` |
| `Panel36Resize`, `CompactaCabecalhoCalendario`, `CompactaAgendaAsync`, `HojeAgendaClick` | métodos | Paridade, Linux/Qt6 | 4 meses na altura livre (nunca abaixo da altura mínima do estilo), cabeçalho de 20 px, rodapé "Hoje:" que volta ao mês atual | `.lfm`, `categoriasItensAgendadosClick` |
| `RegistraLinhas`, `RegistraLinhasRibbon`, `OrganizaLinhas`, `OrganizaLinhasAsync`, `LinhasResize`, `AbaLinhasShow` | métodos | Linux/Qt6 | painéis de duas linhas do ribbon com a altura de campo do estilo (ver 3.6) | `FormCreate`, `OnResize`, `OnShow` das abas |
| `GridPanel84Resize`, `txtBibLocalizaResize` | eventos | Linux/Qt6 | Vídeos Personalizados (Nome e Link) e campo da Busca Bíblica sem corte | `.lfm` |
| `MargemGruposKvantum` | método | Linux/Qt6 | 3 px de margem lateral nos grupos do ribbon, só no Kvantum; o grupo cresce os mesmos 6 px | `FormCreate` (o tema só muda ao reiniciar) |
| `pnlTitFormPaint`, `DefineTituloBarra`, `pnlTitFormResize` | métodos | Paridade, Linux/Qt6 | título da barra centralizado no meio da janela, igual em todas as abas; só repinta quando o texto muda | `marcaAbaAberta`, `fmIniciando`, `.lfm` |

**Tema e Opções:**

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `AplicaTema(idx)`, `Valor(chave, def)` | método e aninhada | Paridade | cores dos temas Cinza e Preto | `cbLayoutChange` |
| `AplicaTemaJanela`, `AplicaTemaPagina`, `ReaplicaCoresFixas(W)` | métodos | Linux/Qt6 | cores do ribbon, da barra de status e das páginas; reaplica as cores fixas que o Qt sobrescreve com a paleta do sistema | `AplicaTema`, `bsAppMenu1ChangePage` |
| `CriaOpcaoTema`, `CbTemaChange` | métodos | Linux/Qt6 | Opções > "Tema da interface" (padrão ou Kvantum) | `FormCreate` |
| `btSuporteYouTubeClick` | evento | Linux/Qt6 | Opções > baixar/atualizar o suporte ao YouTube | `.lfm` |
| `defineFonteCombo(cb, nome)` | método | Paridade | enche o combo com `Screen.Fonts` e seleciona a fonte salva (o `TbsSkinFontComboBox` fazia isso sozinho) | `carregaConfiguracoes` (7 telas com escolha de fonte) |
| `TxtIComboCloseUp`, `TxtIComboKeyDown`, `VoltaFocoEditorRico` | métodos | Correção | devolvem o foco ao editor depois de escolher fonte ou tamanho (Texto Interativo e Anotações) | `.lfm` |
| `EntraCampoArquivo`, `SaiCampoArquivo` | métodos | Paridade | o botão do `TFileNameEdit` não recebe foco; chamam `OnEnter`/`OnExit` em volta do seletor, como o `TbsSkinFileEdit` | `inputOpenDialog`, `inputOpenPictureDialog` |

**Player (painel de vídeo):**

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `AtualizaTempoPlayer(posicao, total)` | método | Exclusivo do port | "mm:ss / mm:ss" (ou com horas); só troca o texto quando o exibido muda; a duração aparece depois de 7 s estável | `DM.tmrPlayerTimer` |
| `PlayerAoVivo`, `LimpaTempoPlayer` | métodos | Correção | detecção de transmissão ao vivo (barra cheia, clique ignorado) e limpeza ao abrir/fechar | `tmrPlayerTimer`, `pbPlayerMouseUp`, abertura de vídeo |
| `pnlPlayerResize` | evento | Linux/Qt6 | em janela estreita o tempo vai para depois do Fechar, sem cobrir os botões | `.lfm` |

**Liturgia, Avulsa, sincronização e outros:**

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `SincronizaAvulsaAsync(Data)` | método (fila) | Correção | grava a Avulsa no pacote fora do evento que pediu; um pedido ainda pendente ao fechar é atendido por `encerraSincronizaAvulsa` antes de o `dir_temp` ser apagado | `pedeSincronizaAvulsa` (pela fila) |
| `ReabrePrograma(repassaParametros)` | método | Linux/Qt6 | relança o programa (banco novo baixado) e encerra esta cópia | `RestartApplication`, `verVersao`, `ImpExpClick` |
| `verificaURLBase(url, flag, reverso)` | método | Linux/Qt6 | `GetTableNames` do FireDAC pelo SQLdb | `verificaURL` |

### 5.2 `fmIniciando`

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `ConectadoInternet: Boolean` | método | Linux/Qt6 | no Linux assume conectado e deixa o download acusar a falha | `Arranca` |
| `CorDe(Valor, Padrao)` | método | Correção | cor do parâmetro, tolerante a valor inválido | `Arranca` |
| `FormShow(Sender)` | evento | Linux/Qt6 | liga o `Timer1` que dispara o arranque | `.lfm` |
| `Arranca(Sender)` | método | Correção | corpo do `Timer1Timer` do Delphi, protegido por `try/except` (mensagem em PT-BR, log, `ExitCode 1`). No Linux pula a ida e volta `bsSizeable`/`bsNone`. Contém os ganchos `LOUVORJA_OPEN` e as pastas `dir_dados`/`dir_temp` | `Timer1Timer` |
| `ZeraScroll(ABox)` | aninhada | Linux/Qt6 | zera a rolagem gravada no `.lfm` ignorando "Handle not allocated" | `Arranca` |

### 5.3 `fmTransmitir` (transmissão e controle remoto)

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `TrazParaFrente(AHandle)` | procedimento | Linux/Qt6 | `SetForegroundWindow`: traz a janela à frente pelo LCL | job de "foco" |
| `EnviaTecla(tecla)` | procedimento | Correção | `keybd_event`: entrega a tecla a `TfmIndex.TeclaRemota` | `TJobV1Interface`, `TJob_v2Keyboard_1` |
| `LeArquivoUtf8(caminho)` | função | Linux/Qt6 | `TFile.ReadAllText`: bytes exatos do disco | respostas do servidor |
| `btIPRedeItemClick(Sender)` | evento | Linux/Qt6 | escolhe o IP da interface de rede no menu | `btIPRedeClick` |
| `DesligaServidor` | método | Correção | desliga o servidor sem esperar 15 s pelas conexões abertas (`FDesligando`) | `btServidorClick`, `Destroy` |
| `Destroy` | destrutor | Correção | mesma regra ao fechar o programa | LCL |
| `DownloadWork(...)` | evento | Paridade | progresso do download de `.slja` externo | `DownloadExternalSlja` |
| `TThreadDownloadExt.Create`, `Execute`, `AbreNaUi` | thread | Linux/Qt6 | baixa um `.slja` externo fora da interface e abre com `Synchronize` (o `CreateAnonymousThread` do Delphi) | `DownloadExternalSlja` |
| `TFilaExecucao.Executar` | método | Linux/Qt6 | executa a rotina enfileirada segurando as referências | `executaNaInterface` |
| `TExecucaoInterface.Abandona(dono)` | método | Correção | prazo estourado: o job passa a ser liberado quando a rotina terminar, sem acesso a memória liberada | `executaNaInterface` |
| `v1NaInterface(comando, termo, AResponseInfo)` | método | Correção | API v1 executada na thread da interface (antes mexia na tela pela thread do Indy) | `IdHTTPServer1CommandGet` |

**Jobs (procedimentos anônimos do Delphi convertidos em classes).** Cada
`TJob_<rotina>_<n>` guarda nos campos as variáveis que o anônimo capturava, e
`Executar` traz o corpo original (com `LiberarAoTerminar`). O nome diz de qual
rotina do Delphi veio.

| Job | Origem | O que faz |
|---|---|---|
| `TJobV1Interface` | API v1 | comandos `slides-get/check/next/previous/close`, `search`, `sw-start/stop/get-time/note` (cronômetro) e `draw`, `draw-get-last`, `draw-participants` (sorteio), na thread da interface |
| `TJob_IdHTTPServer1CommandGet_1` | `IdHTTPServer1CommandGet` | traz a projeção (ou a janela principal) para a frente |
| `TJob_IdHTTPServer1CommandGet_2` | `IdHTTPServer1CommandGet` | abre uma música pelo id (`abreLetraMusica`) |
| `TJob_IdHTTPServer1CommandGet_3` | `IdHTTPServer1CommandGet` | abre o `.slja` externo já baixado (`processaArquivo`) |
| `TJob_v2SongSlides_1` / `_2` | `v2SongSlides` | próximo/anterior/fechar; slide atual, total e próximo |
| `TJob_v2Stopwatch_1`, `TJob_v2StopwatchModo_1`, `TJob_v2StopwatchComando_1` | `v2Stopwatch*` | estado, modo e comandos do cronômetro |
| `TJob_v2DrawingNumber_1`, `TJob_v2DrawAdd_1`, `TJob_v2DrawRemove_1`, `TJob_v2DrawLimpa_1`, `TJob_v2Draw_1` | `v2Draw*` | sorteio: número, incluir, remover, limpar e sortear |
| `TJob_v2Media_1` | `v2Media` | controle do player de mídia |
| `TJob_v2OnlineVideos_1` / `_2` | `v2OnlineVideos` | abre um vídeo (com o título do cadastro); lista canais e listas |
| `TJob_v2Bible_1`, `TJob_v2BibleExibe_1`, `TJob_v2BibleNavega_1` | `v2Bible*` | consulta, projeção e navegação na Bíblia |
| `TJob_v2Liturgy_1`, `TJob_v2LiturgyAbre_1` | `v2Liturgy*` | lista e abre itens da liturgia |
| `TJob_v2Keyboard_1` | `v2Keyboard` | tecla remota |
| `TJob_v2OpenSong_1`, `TJob_v2SearchSongs_1` | `v2OpenSong`, `v2SearchSongs` | abre música; busca músicas |

### 5.4 `fmVideoOn` (vídeos no `mpv`)

O `fmVideoOn` do Delphi usava outro motor. No port ele foi reescrito em volta
do `mpv` e do `yt-dlp`, mantendo os nomes públicos que o `fmMenu` chama.

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `TEncerraMpv.Create`, `Execute` | thread | Correção | em segundo plano: dá 1 s para o `mpv` sair (depois do `quit`), encerra o processo se preciso, espera a leitora e apaga o socket; o fim do programa espera por ela | `LiberaMpv` |
| `ProcuraPrograma(nome)` | função | Linux/Qt6 | procura no `PATH` e nas pastas padrão | `VerificaAmbiente`, `AbreNoNavegador`, `ProcuraYtDlp` |
| `AbreNoNavegador(url)` | procedimento | Linux/Qt6 | abre a URL no navegador; se nada abrir, copia o link e avisa | `OfereceOpcoes` |
| `FormataSegundos(v)`, `UrlDoVideo(aVideoID)` | funções | Linux/Qt6 | número para o comando do `mpv`; URL do YouTube | `buscaSegundos`, `AbreVideo`, `PreCarregaVideo` |
| `OfereceOpcoes(msg, url, ehYtDlp)` | função | Linux/Qt6 | mensagem de falha com as saídas possíveis (abrir no navegador, atualizar o `yt-dlp`) | `AbreVideo`, `NotificaFalha` |
| `ProcuraYtDlp`, `CaminhoYtDlp` | funções | Linux/Qt6 | cópia local do LouvorJA primeiro, depois a do sistema | `VerificaAmbiente`, `AbreVideo`, `PreCarregaVideo` |
| `TVersaoYtDlp.Create`, `Execute`, `VersaoYtDlp` | thread e função | Linux/Qt6 | lê a versão do `yt-dlp` em segundo plano | mensagens de erro |
| `VerificaAmbiente(out msg, out ehYtDlp)` | função | Linux/Qt6 | `mpv` e `yt-dlp` existem (só procura os arquivos) | `AbreVideo` |
| `MsgYtDlpQuebrado(detalhe)`, `ClassificaFalha(detalhes, out ehYtDlp)`, `Tem(s)` | funções | Linux/Qt6 | mensagens de erro do `mpv`/`yt-dlp` em português | `ResolucaoConcluida`, `consultaEstado` |
| `TResolvedorYt.Create`, `Concluido`, `Execute`, `Le` | thread | Linux/Qt6 | roda `yt-dlp --no-playlist -f <formato> -g` e guarda os links de vídeo e áudio | `AbreVideo`, `PreCarregaVideo` |
| `AgoraUnix`, `ExpiraDaUrl`, `TiraDoCache`, `GuardaNoCache`, `PegaDoCache`, `LiberaCache` | funções | Linux/Qt6 | cache dos links resolvidos até o `expire=` do YouTube | `AbreVideo`, `PreCarregaVideo`, `AtualizaSuporteYouTube` |
| `CancelaResolvedor`, `ColhePreCarga`, `PreCarregaVideo(aVideoID)` | procedimentos | Linux/Qt6 | pré-carga ao parar o mouse sobre um vídeo; cancela o `yt-dlp` em andamento | `TfmIndex.GradeVideosPreCarrega`, `AbreVideo` |
| `TLeitorMpv.Create`, `Destroy`, `Conecta`, `EnviaBruto`, `Comando`, `Estado`, `TrataLinha`, `Execute` | thread | Linux/Qt6 | lê o socket IPC do `mpv` (posição, duração, pausa, fim, erros) e envia comandos | `IniciaMpv`, `reproduz`, `pausa`, `buscaSegundos`, `consultaEstado` |
| `TfVideoOn.Destroy`, `Ativo` | métodos | Correção | encerra o `mpv` ao liberar o form; há vídeo em andamento | `fmMenu` (`player`, `FormKeyUp`), `fmTransmitir`, `dmComponentes.tmrPlayerTimer` |
| `MostraCarregando`, `EscondeCarregando` | métodos | Linux/Qt6 | tela "Carregando..." no monitor do vídeo | `AbreVideo`, `AbreArquivo`, `consultaEstado` |
| `AbreVideo(aVideoID, aTitulo, indiceMonitor)` | método | Linux/Qt6 | abre um vídeo on-line (cache, resolvedor ou `mpv` direto) | `TfmIndex.abreVideoOn` |
| `AbreArquivo(aArquivo, indiceMonitor)`, `OfereceArquivoPadrao(msg, arquivo)` | método e procedimento | Linux/Qt6 | vídeo local no `mpv`; em falha oferece o player do sistema | `TfmIndex.abreVideoLocal` |
| `ResolucaoConcluida`, `TmrCargaTimer` | métodos | Linux/Qt6 | acompanha o resolvedor e inicia o `mpv` com os links | timer do form |
| `IniciaMpv(url, audio, direto)` | método | Linux/Qt6 | inicia o `mpv` em tela cheia no monitor (`--screen-name`/`--fs-screen-name` com o nome da saída), com socket próprio | `AbreVideo`, `AbreArquivo`, `ResolucaoConcluida` |
| `LiberaMpv`, `Encerra` | métodos | Correção | fecham `mpv`, thread e socket; sem processo residual | `FormClose`, `Destroy`, `fmMenu` |
| `ErrosDoLog`, `MsgFalhaArquivo`, `FalhaAoIniciar`, `FinalizaComFalha`, `NotificaFalha`, `ReabreVideo` | métodos e funções | Linux/Qt6 | tratamento de falha fora do timer (mensagem modal pela fila) e reabertura depois de atualizar o `yt-dlp` | fluxo de erro |
| `AutoTeste(aVideoID)`, `Espera(ms)` | método e aninhada | Teste | abre, pausa, toca, busca e encerra imprimindo cada etapa (`LOUVORJA_OPEN=videoon`) | `fmIniciando.Arranca` |
| `AtualizaSuporteYouTube: Boolean` | função | Linux/Qt6 | baixa/atualiza o `yt-dlp` (`uAtualizaYtDlp`) e limpa o cache | `TfmIndex.btSuporteYouTubeClick`, `OfereceOpcoes` |

### 5.5 `fmEditorSlides`

| Rotina | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|
| `CaminhoLocal(s)` | função | Paridade | `*` = pasta do programa; aceita `\` dos arquivos do Windows | `carregaMusica`, `carregaSlide` |
| `CorDoCampo(s, padrao)` | função | Correção | cor do slide tolerante a valor inválido | `carregaSlide` |
| `SlideAtual`, `PosicionaSlide` | métodos | Paridade | número do slide e `RecNo` correspondente | ações de slide, `ImportaTexto`, `btProjetaClick` |
| `GuardaCampos`, `CopiaCamposGuardados(copiaTexto)` | métodos | Paridade | copia formatação ao criar, mesclar e dividir slides | `btNovoSlideClick`, `btMesclaSlideClick`, `btDivideSlideClick` |
| `GaugeFaixa`, `GaugeValor`, `GaugeMinimo` | métodos | Linux/Qt6 | o `TProgressBar` exige `Min ≤ Position ≤ Max` (o `TbsSkinGauge` aceitava qualquer ordem) | `carregaSlide`, `tmrTempoTimer`, gravação de tempos |
| `MedeTexto(lbl, out largura, out altura)`, `MostraTexto` | métodos | Paridade | mede o rótulo como o `AutoSize` do Delphi e mostra a letra | `ajustaTexto`, `carregaSlide`, `FormResize` |
| `ImportaTexto(arquivo)` | método | Paridade | importa texto em slides | `brImportarClick` |
| `DefineImagem(arquivo)`, `DefineAudio(arquivo)` | métodos | Paridade | imagem e áudio do slide/música | botões de imagem e áudio |
| `SalvarAntes: Boolean` | método | Paridade | pergunta Sim/Não/Cancelar antes de trocar ou fechar | `btAbrirClick`, `btNovoClick`, `FormClose` |
| `AbreArquivo(arquivo)`, `GravaArquivo(arquivo)` | métodos | Paridade | abre e grava `.slja` no formato do Delphi (cp1252, `audio\`/`imagens\`) | `btAbrirClick`, `btSalvarClick`, `btSalvarComoClick`, `fmMenu.abreVideoLocal` |
| `LiberaAudio` | método | Correção | para o canal e libera a amostra; **nunca** `BASS_Free` | `carregaMusica`, `FormClose`, `FormDestroy` |
| `TempoEmBytes(nslide, formatoH)` | método | Paridade | tempo `m:s`/`h:m:s` do slide em bytes, como o Delphi | `carregaSlide`, `tmrTempoTimer` |
| `FormDestroy`, `FormResize` | eventos | Correção | libera o áudio; reaplica a proporção escolhida | `.lfm` |
| `LimpaExtracao` | método | Segurança | apaga só a pasta extraída do `.slja` anterior, dentro do `dir_temp` | `FormClose`, `Text2CDS` |

### 5.6 `fmMusica`, `fmMusicaOperador`, `fmPlayer`

| Rotina | Unit | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|---|
| `GetMonitor`, `SetMonitor` | `fmMusica` | métodos | Linux/Qt6 | o campo `monitor` do Delphi virou propriedade (o nome colide com `TCustomForm.Monitor` no LCL) | `fmMenu` (`abreLetraMusicaInterno`, `abreLetraMusicaAlbum`) |
| `CarregaFaixaLetra(img)` | `fmMusica` | procedimento | Paridade | faixa escura semitransparente atrás da letra | `FormActivate` |
| `QuebraTextoEmLinhas`, `AjustaRotuloQuebrado`, `BaseAlturaTexto` | `fmMusica` | funções | Paridade | quebra e tamanho da letra como o `AutoSize`+`WordWrap` do VCL | `ajustaTexto` (`fmMusica` e `fmMenu`) |
| `gravaTempoSlide`, `atualizaTemposEditor` | `fmMusica` | métodos | Paridade | grava o tempo do slide e atualiza o editor | `acaoSlide`, `btGravaRClick`, `btGravaAClick` |
| `ReajustaFundoOperador` | `fmMusica` | método | Linux/Qt6 | fundo da Tela do Operador depois do redimensionamento | `fmMenu.abreLetraMusica*`, `TfMusicaOperador.FormResize` |
| `limpaSlides`, `caminhoArquivo(arq)` | `fmMusica` | métodos | Paridade | esvazia os slides; `*` → pasta do programa | `carregaSlides`, `carregaMusica` |
| `ParaAudio`, `ParaOutrasProjecoes` | `fmMusica` | métodos | Correção | só uma projeção de música toca por vez; libera o canal ao fechar | `carregaMusica`, `FormClose` |
| `DBGrid1DrawColumnCell(...)` | `fmMusica` | evento | Paridade | desenho da lista de slides (usado também pelo operador) | `TfMusicaOperador.DBGrid1DrawColumnCell` |
| `AplicaIconeJanela(AForm)` | `fmMusica` | método | Linux/Qt6 | repassa ao `fmMenu.AplicaIconeJanela` | criação das projeções |
| `FormResize(Sender)` | `fmMusicaOperador` | evento | Correção | coluna do texto na largura visível (sem rolagem horizontal) | `.lfm` |
| `FadeLigado`, `IniciaFade(alvo)`, `TmrFadeTimer`, `Prepara`, `Aparece` | `fmPlayer` | métodos | Linux/Qt6 | entrada e saída suaves do player por `AlphaBlendValue`, com timer próprio | `fmMenu` (`player`, abertura de música e vídeo) |

### 5.7 Diálogos e formulários menores

| Rotina | Unit | Tipo | Motivo | O que faz | Onde é usada |
|---|---|---|---|---|---|
| `pnlTopoMouseDown(...)` | `fmArquivosExcesso`, `fmArquivosFalta` | evento | Linux/Qt6 | arrasta a janela sem borda (`QWindow_startSystemMove`) | `.lfm` |
| `QWidget_windowHandle`, `QWindow_startSystemMove` | `fmArquivosFalta` | funções externas | Linux/Qt6 | acesso direto à `libQt6Gui` (também usadas pelo `fmMenu`) | arraste e redimensionamento |
| `InternetGetConnectedState` | `fmArquivosFalta`, `fmNovaVersao` | função | Linux/Qt6 | devolve `True` (`TODO UNIX`); o download acusa a falha | botões de download |
| `FormShow`, `FormDestroy`, `Raiz`, `Respira`, `carregaReferenciados(ref)` | `fmArquivosExcesso` | métodos | Paridade, Correção | varre uma vez por abertura; consulta `qrVERIFICA` (arquivos que o banco conhece); `ProcessMessages` a cada 200 passos | `.lfm`, `verificaArquivos` |
| `ArquivoProtegido(nome)` | `fmArquivosExcesso` | função | Segurança | nunca oferece o banco (`database.db`, `-journal`...) nem o `file.ja` da transmissão | `listaArquivos`, `btApagaClick` |
| `btFecharClick`, `btMarcarTodosClick`, `btDesmarcarTodosClick`, `btInverterClick` | `fmArquivosExcesso`, `fmArquivosFalta` | eventos | Paridade | fechar (interrompe a varredura com segurança) e marcação | `.lfm` |
| `EsperaComUI(ms)`, `CopiaArquivo(...)` | `fmAtualiza` | procedimento e função | Linux/Qt6 | espera sem travar a interface; `CopyFile` | `baixaArquivo`, `IniciaDownload` |
| `BombaUI`, `httpPump`, `getParametros(url, out corpo)` | `fmAtualiza` | métodos | Linux/Qt6 | download síncrono com `TFPHTTPClient` (OpenSSL 3) mantendo a janela viva | `IniciaDownload` |
| `btCancelarClick`, `IniciaDownload(Data)` | `fmAtualiza` | evento e método | Correção | cancela; inicia o download pela fila (não dispara ao fechar uma `MessageBox`) | `.lfm`, `FormActivate` |
| `FormKeyDown`, `DBGrid1KeyDown`, `dsBUSCADataChange` | `fmBuscaMusica` | eventos | Paridade | teclado e seleção da Busca de Músicas | `.lfm` |
| `RemoveBloco`, `DecodificaEntidades`, `HtmlParaTexto`, `Quebra` | `fmHelp` | funções | Linux/Qt6 | o `TWebBrowser` (IE) não existe no LCL: o HTML vira texto num `TMemo` | `tmrCarregaTimer` |
| `FormKeyUp`, `tmrCarregaTimer` | `fmHelp` | eventos | Paridade | repassa as teclas ao `fmIndex`; carrega a página | `.lfm` |
| `DoClose(CloseAction)` | `fmIdentificaMonitores` | método | Correção | `caFree`: cada clique não acumula janelas (4 → 15 forms antes) | LCL |
| `CreateParams`, `Aviso(texto, campo)`, `FormShow`, `NormalizaArquivo` | `fmItensAgendados` | métodos | Paridade, Correção | janela própria na barra de tarefas (exceto com "Mesma janela" marcado); aviso e foco no campo (o Qt recusava focar janela inativa); caminho relativo `I` / absoluto `E` como o Delphi | `btSaveClick`, `txtArquivo*` |
| `LarguraLinha`, `BotoesDoItem`, `Add`, `TagNoX`, `Icone`, `DBCtrlGridDrawColumnCell`, `DBCtrlGridMouseDown`, `DBCtrlGridCellClick`, `CliqueItem`, `btExp_MenuMusicasContextPopup` | `fmListaMusica` | métodos e eventos | Linux/Qt6 | a lista de músicas (`TDBCtrlGrid` no Delphi) desenhada num `TDBGrid` com os ícones de ação clicáveis | `.lfm` |
| `ChaveSelecionada`, `SelecionaChave`, `Aviso`, `IndiceDoTipo` | `fmLiturgia` | funções | Linux/Qt6 | combos com chave paralela (o `TDBLookupComboBox` do Delphi) | `CarregaItensAgendados`, `CarregaHinos` |
| `CreateParams`, `FormCreate`, `FormDestroy`, `ConfiguraIcone`, `FormClose`, `csCorClick`, `CarregaItensAgendados`, `CarregaHinos`, `btBuscaMusicaClick`, `btTestarLinkClick`, `btArquivoDlgClick`, `btDiretorioDlgClick` | `fmLiturgia` | métodos e eventos | Paridade | diálogo "Adicionar Item" com listas carregadas por SQLdb e seletores do programa | `.lfm` |
| `CriaStream`, `FimStream` (`TLeitorManifesto`) | `uLiturgiaLlja` | métodos | Linux/Qt6 | lê o manifesto do `.llja` em memória pelo `TUnZipper` | leitura de pacotes `.llja` |
| `parseJson(texto)`, `valorDe(obj, chave)` | `uLiturgiaTroca` | funções | Linux/Qt6 | `GetJSON` sem exceção (nil como no Delphi); `Find` da chave | troca de liturgia |
| `TLiturgiaArq.Destroy` | `uLiturgia` | destrutor | Correção | não regrava o JSON ao liberar documentos só lidos | `fmMenu` |
| `CaminhoSocket`, `AvisaOutraInstancia(enviandoArquivo)` | `uInstanciaUnica` | funções | Linux/Qt6 | socket Unix (`.louvorja.sock`) para a segunda cópia pedir "RESTAURA" ou abrir um arquivo na primeira (o Delphi usa *mutex* e mensagem de janela) | `IniciaInstanciaUnica` |
| `caminhoDoSistema(rel)` | `uArquivosWeb` | função | Linux/Qt6 | caminho do banco (com `\`) para o separador local | `fmMenu`, `fmAtualiza` |
| `TbsPngBinary.ReadData`/`WriteData`/`DefineProperties`, `TbsPngImageItem.Create`/`Destroy`/`CarregaPng`, `TbsPngImages.Create`/`GetItem`/`SetItem`, `TbsPngImageList.Create`/`Destroy`/`SetPngWidth`/`SetPngHeight` | `dmComponentes` | classes | Linux/Qt6 | lê as listas de PNG do skin gravadas em binário no `.lfm` e as converte em imagens do LCL | `.lfm` do DM e do `fmMenu` |
| `TProgressDialogStub.Execute`/`Close`, `TPasswordDialogStub.Execute`, `TSkinCollectionStub.GetSkin`/`Destroy`, `TbsSkinDataStub.Create`/`Destroy` | `dmComponentes` | classes | Linux/Qt6 | esboços dos componentes do skin (`TODO UNIX`); a senha usa o `InputQuery` do LCL com texto mascarado | `fmArquivosExcesso`, `fmArquivosFalta`, `fmAtualiza` |
| `CriaDataSet(cds)` | `dmComponentes` | método | Linux/Qt6 | abre o `TBufDataset` em memória | `DataModuleCreate`, `fmMenu.carregaFavoritos` |
| `DataModuleCreate` | `dmComponentes` | evento | Linux/Qt6 | cria os esboços e os datasets | `.lfm` |
| `ItensAgendadosAfterOpen`, `CategoriasAgendadosAfterOpen` | `dmComponentes` | eventos | Paridade | data `dd/mm/aaaa` na grade; esconde o ID das categorias a cada reabertura | `DataModuleCreate` |

Os forms `fmLetra`, `fmFavoritos`, `fmCopiaLiturgiaDia`, `fmQRCode`,
`fmMusicaRetorno` e os `fmMonitor*` não têm rotinas novas: as diferenças estão
no `.lfm` e em trechos `{$IFDEF}`/`Port:` dentro das rotinas do Delphi.

---

## 6. Constantes, tipos e classes auxiliares

### 6.1 Constantes

| Constante | Unit | Valor | Uso |
|---|---|---|---|
| `TEMA_PADRAO`, `TEMA_KVANTUM`, `TEMA_SISTEMA` | `uTema` | `'padrao'`, `'kvantum'`, `'sistema'` | tema gravado no `interface.ja` |
| `VALIDADE_CACHE_MS` | `uRede` | 10000 | tempo em que o resultado do teste de conexão vale |
| `DESTINOS` | `uRede` | `1.1.1.1`, `8.8.8.8`, `9.9.9.9` | alvos do teste TCP (porta 443, sem DNS) |
| `MCIERR_OUT_OF_MEMORY`, `MCIERR_FILE_NOT_FOUND`, `MCIERR_INTERNAL`, `MCIERR_INVALID_FILE` | `uMediaPlayer` | 264, 275, 277, 296 | códigos de erro do MCI que o `fmMenu` classifica |
| `FORMATO_YT` | `fmVideoOn` | seletor do `yt-dlp` | até 1080p, preferindo H.264 por https, depois VP9; HLS só em último caso |
| `VALIDADE_CACHE`, `MARGEM_EXPIRA`, `LIMITE_RESOLUCAO_MS` | `fmVideoOn` | 50 min, 5 min, 45 s | cache dos links e prazo do `yt-dlp` |
| `URL_BASE`, `NOME_LOCAL` | `uAtualizaYtDlp` | release oficial no GitHub; `yt-dlp` (`yt-dlp.exe` no Windows) | download do `yt-dlp` |
| `FONTE_CONDENSADA_ORIGINAL`, `FONTE_EMBUTIDA` | `fmFontes` | `'DIN Condensed'`, `'D-DIN Condensed'` | substituição da fonte dos slides |
| `CARTAO_LARG`, `CARTAO_ALT` | `uGradeVideos` | 250, 92 | tamanho do cartão (o `ButtonWidth`/`ButtonHeight` do Delphi) |
| `NIVEL_MAXIMO`, `ARQUIVO_TRANSMISSAO` | `fmArquivosExcesso` | 32; `server/file/file.ja` | profundidade máxima da varredura (proteção contra laço de links); arquivo protegido |

### 6.2 Tipos e registros

| Tipo | Unit | Conteúdo |
|---|---|---|
| `TAlinhamentoTexto`, `TEstadoTexto` | `uTextoRico` | alinhamento e formato onde está o cursor |
| `TItemVideo`, `TAbreVideoEvent`, `TPreCarregaEvent` | `uGradeVideos` | item da grade (id, título, miniatura em base64 e decodificada) e eventos |
| `TDBCardPaintEvent` | `dbcardgrid` | evento de pintura de cada cartão (`OnPaintPanel`) |
| `TFaixas`, `TGradeDelphi` | `uGradeDelphi` | faixas (tipo e valor) e organizador ligado ao painel |
| `TMPMode` | `uMediaPlayer` | estados do player, como no VCL |
| `TEstadoMpv` | `fmVideoOn` | posição, duração, pausa, fim e erro lidos do `mpv` |
| `TMonitorInfo`, `TParamItem`, `TSlideAction`, `TSlideType` | `fmCommon` | monitores, parâmetros e ações de slide |
| `TDiasArray` | `fmStubs` | dias selecionados na cópia de liturgia |
| `IExecucaoInterface` | `fmTransmitir` | ponte por contagem de referência entre a thread do Indy e a interface |

### 6.3 Classes auxiliares (resumo)

| Classe | Unit | Base | Papel |
|---|---|---|---|
| `TDBCardGrid`, `TCardDataLink`, `TLabelAcesso` | `dbcardgrid` | `TCustomControl`, `TDataLink`, `TCustomLabel` | grade de cartões |
| `TGradeVideos` | `uGradeVideos` | `TCustomDrawGrid` | miniaturas dos vídeos |
| `TGradeDelphi` | `uGradeDelphi` | `TComponent` | emulação do `TGridPanel` |
| `TXMLDatapacketReaderCDS` | `uXMLClientDataSet` | `TXMLDatapacketReader` | XML no formato do `TClientDataSet` |
| `TLeitorRtf`, `TGravadorRtf` | `uTextoRico` | `TObject` | leitura e escrita de RTF |
| `TMediaPlayer` | `uMediaPlayer` | `TComponent` | player MCI sobre o BASS |
| `TBaixaCatalogo` | `uBaixaCatalogo` | `TThread` | download do catálogo |
| `TBaixaYtDlp`, `TJanelaProgresso` | `uAtualizaYtDlp` | `TThread`, `TForm` | download do `yt-dlp` com progresso |
| `TResolvedorYt`, `TVersaoYtDlp`, `TLeitorMpv`, `TEncerraMpv` | `fmVideoOn` | `TThread` | resolução do link, versão, leitura do IPC, encerramento |
| `TThreadDownloadExt`, `TFilaExecucao`, `TExecucaoInterface`, `TJob_*`, `TJobV1Interface` | `fmTransmitir` | `TThread`, `TObject`, `TInterfacedObject` | servidor de transmissão |
| `TfmColorButton`, `TCardAlbum`, `TBotaoJanela`, `TFileNameEdit` | `fmMenu` | `TSpeedButton`/`TGraphicControl`/`EditBtn.TFileNameEdit` | componentes do skin substituídos |
| `TbsPngImageList` e afins, `T*Stub` | `dmComponentes` | `TComponent`/`TCollection` | leitura das listas de PNG do skin e esboços |
| `TAutoExit` | `LouvorJA.lpr` | `TObject` | ganchos de teste e tratador global de exceções |

---

## 7. Variáveis de ambiente (testes e diagnóstico)

Nenhuma é necessária no uso normal. As de **configuração** mudam o
comportamento de propósito. As outras só servem a testes automatizados (Xvfb
com cópia dos dados) e não fazem nada se não estiverem definidas.

**Configuração:**

| Variável | Onde | Efeito |
|---|---|---|
| `LOUVORJA_TEMA` | `uTema` | `sistema`, `padrao` ou `kvantum`, por cima da opção salva |
| `LOUVORJA_DIR_DADOS`, `LOUVORJA_DIR_TEMP`, `LOUVORJA_DIR_CONFIG`, `LOUVORJA_DIR` | `fmIniciando`, `uTema`, `fmStubs` | trocam as pastas de dados, temporária e de configuração (testes isolados usam cópias) |
| `QT_QPA_PLATFORM` | `uPlataformaQt` | vazia ou `wayland...` vira `xcb` quando há `DISPLAY`; outros valores são respeitados |
| `LOUVORJA_WAYLAND` | `uPlataformaQt` | `1` mantém o Wayland nativo (teste) |

**Testes e diagnóstico:**

| Variável | Onde | Efeito |
|---|---|---|
| `LOUVORJA_AUTOEXIT`, `LOUVORJA_AUTOEXIT_MS` | `LouvorJA.lpr`, `fmIniciando`, `fmAtualiza`, `fmArquivosFalta` | encerra sozinho depois do prazo (padrão 4 s) |
| `LOUVORJA_AUTO_YES` | `uMensagens`, `uAtualizaYtDlp`, `fmVideoOn` | responde Sim às perguntas e manda os avisos para a saída padrão |
| `LOUVORJA_OPEN` | `fmIniciando`, `fmVideoOn` | abre uma tela direto no arranque: `arquivosexcesso`/`excesso`, `biblia`, `bibliabusca`, `bibliaproj`, `bibliatab`, `busca`, `cronometro`, `cronometroculto`, `editorslides`, `fechatodas`, `help`, `itensagendados`, `letra`, `lista`, `liturgia`, `menu`, `menumusicas`, `musica`, `operador`, `paneldinamico`, `player`, `projecao`, `relogio`, `sorteio`, `textointerativo`, `videoon` |
| `LOUVORJA_MUSICA_ID`, `LOUVORJA_ALBUM_ID`, `LOUVORJA_VIDEO_ID`, `LOUVORJA_VIDEO_URL`, `LOUVORJA_BUSCA`, `LOUVORJA_TITULO`, `LOUVORJA_SUBTITULO`, `LOUVORJA_LISTA_LAST`, `LOUVORJA_MENU_ITEM`, `LOUVORJA_SOBRE_POS`, `LOUVORJA_SOBRE_FIM` | `fmIniciando` | parâmetros dos ganchos de `LOUVORJA_OPEN` |
| `LOUVORJA_BIBLIA_REF`, `LOUVORJA_BIBLIA_TXT`, `LOUVORJA_BIB_VERSAO`, `LOUVORJA_BIB_ROLA`, `LOUVORJA_BIB_ARRASTA`, `LOUVORJA_BIB_REFRESH` | `fmIniciando` | roteiros de teste da Bíblia |
| `LOUVORJA_PROJ_VEZES`, `LOUVORJA_PROJ_SLIDE`, `LOUVORJA_PROJ_SEG`, `LOUVORJA_PROJ_REACT`, `LOUVORJA_PROJ_AUDIO`, `LOUVORJA_HOLD`, `LOUVORJA_HOLD_SEG`, `LOUVORJA_DUAS`, `LOUVORJA_FECHA` | `fmIniciando` | ciclos de projeção (memória, áudio, duas projeções) |
| `LOUVORJA_SMOKE_BASS`, `LOUVORJA_SMOKE_MUSICA`, `LOUVORJA_SMOKE_MUSICA2`, `LOUVORJA_TAB` | `LouvorJA.lpr` | testes de fumaça do áudio, da música e das abas |
| `LOUVORJA_SELFTEST`, `LOUVORJA_DEBUGOPEN`, `LOUVORJA_DEBUGZ` | `fmIniciando`, `fmMenu` | autoteste do menu do programa e diagnóstico do botão do menu |
| `LOUVORJA_DIAG_ALTURA`, `LOUVORJA_DIAG_FOCO`, `LOUVORJA_DIAG_TEXTO`, `LOUVORJA_DIAG_FONTES` | `LouvorJA.lpr`, `fmMusica`, `fmMusicaOperador`, `fmFontes` | impressões de diagnóstico no stderr |
| `LOUVORJA_FREEAPP`, `LOUVORJA_DESTROYQAPP` | `LouvorJA.lpr` | liberação explícita da aplicação no fim (medição de vazamentos com `heaptrc`) |
| `LOUVORJA_RESTAURA`, `LOUVORJA_ABRE_ARQUIVO` | `fmMenu`, `uInstanciaUnica` | simulam o pedido de uma segunda cópia do programa |
| `LOUVORJA_YTDLP_URL`, `LOUVORJA_YTDLP_CANCELA_MS` | `uAtualizaYtDlp` | outro endereço de download e cancelamento automático (teste) |

---

## 8. Fluxos críticos

### 8.1 Arranque

1. `uPlataformaQt` (`initialization`) escolhe o XWayland numa sessão Wayland.
2. `LouvorJA.lpr` aplica a tradução, inicializa a aplicação, carrega as fontes
   e o tema e confere a instância única (`IniciaInstanciaUnica`). Uma segunda
   cópia avisa a primeira pelo socket e sai.
3. São criados `TDM` (banco SQLite e datasets) e `TfIniciando` (splash).
4. `TfIniciando.FormShow` liga o timer, e `Timer1Timer` → `Arranca`:
   - define `dir_dados`/`dir_temp`;
   - baixa os parâmetros e o banco se for preciso;
   - cria o `fmIndex` e os forms;
   - aplica a configuração;
   - mostra a janela principal.

   Tudo isso dentro de `try/except`.
5. No `fmMenu`, ao criar:
   - `FormCreate` monta o que é do port: arestas de redimensionamento, abas
     desenhadas, menu do programa, `AjustaTextosCortados`,
     `AplicaGradesDelphi`, tema, contraste e grade de vídeos;
   - `GaranteJanelaVisivel` (pela fila) e `TimerJanelaTimer` (até 3 vezes)
     confirmam que a janela está mesmo na tela.

### 8.2 Abrir e fechar uma música

1. `abreLetraMusica` usa a guarda contra abertura dupla e chama
   `abreLetraMusicaInterno`.
2. `IndiceMonitor` escolhe os monitores da projeção, do retorno e do operador
   (o que não existe cai no principal).
3. `DescartaForm` libera a projeção anterior que já foi fechada, e
   `TfMusica.ParaOutrasProjecoes` para outra música que ainda esteja tocando.
4. A projeção é posicionada por monitor, e `PreparaOperador` maximiza a Tela
   do Operador.
5. Ao fechar:
   - `TfMusica.ParaAudio` libera o canal BASS;
   - `FocaListaMusica` → `TimerFocoListaTick` devolve o foco à lista;
   - a próxima abertura libera o form (`DescartaForm`).

### 8.3 Vídeo on-line

1. Ao parar o mouse sobre um cartão, `TGradeVideos.TimerPreTick` →
   `GradeVideosPreCarrega` → `PreCarregaVideo` resolve o link em segundo plano
   (`TResolvedorYt`) e guarda no cache.
2. O clique chama `GradeVideosAbre` → `TfmIndex.abreVideoOn` →
   `TfVideoOn.AbreVideo`:
   - mostra "Carregando...";
   - pega o link do cache ou espera o resolvedor;
   - chama `IniciaMpv` em tela cheia no monitor configurado.
3. `TLeitorMpv` acompanha o estado pelo socket. Em erro, `ClassificaFalha`
   monta a mensagem em português e `OfereceOpcoes` mostra as saídas
   possíveis.
4. ESC, fim do vídeo ou fechar: `Encerra` → `LiberaMpv` → `TEncerraMpv`. Não
   sobra processo, socket nem thread.

### 8.4 Itens Agendados (XML)

1. `CarregaXML` relê `itensAgendados.xml` e `itensAgendadosCategorias.xml` com
   o dataset aberto, mantendo a ordem por nome/data.
2. O editor (`fmItensAgendados`) valida e grava. `GravaXML` grava no formato
   do Delphi, num temporário trocado no fim.
3. Um XML ilegível abre a lista vazia e guarda `<arquivo>.erro`, sem perder
   o original.

### 8.5 Encerramento

1. `TfmIndex.FormDestroy` atende a sincronização pendente da Avulsa
   (`encerraSincronizaAvulsa`) e apaga o `dir_temp` (`RecursiveDelete` →
   `ApagaConteudoPasta`, sem seguir links).
2. Projeções, editor de slides, vídeo (`TEncerraMpv`) e servidor de
   transmissão (`DesligaServidor`, sem esperar as conexões) são liberados.
3. O programa espera os encerramentos do `mpv` em andamento antes de sair.

---

## 9. Particularidades do Qt6/Linux e manutenção futura

### 9.1 Armadilhas conhecidas

- **`.lfm` sozinho não recompila:** depois de alterar só o `.lfm`, faça
  `touch` no `.pas` correspondente ou use `lazbuild -B`.
- **Escapes `#NNN` no `.lfm`** são pontos de código Unicode (`#218` = "Ú").
  Texto colado com a codificação errada vira U+FFFD.
- **BOM e `PChar`:** o `fmMenu.pas` tem BOM UTF-8. `PChar('texto acentuado'
  + variável)` vira UTF-16 e a caixa de mensagem mostra só a primeira letra.
  Use `PChar(string(...))`.
- **Eventos do `.dfm` sem propriedade no LCL** (ex.: `OnChangeColor`) somem
  sem aviso do compilador. Confira cada evento ao portar um controle.
- **Altura mínima do Qt:** combos e *spin edits* têm no mínimo 23 px no
  Fusion, 28 px no Kvantum e 32 px no Breeze (o skin usava 19 px). Layouts
  fixos calculados para o Delphi passam da borda: teste sempre nos três
  estilos (seção 3.6).
- **Widgets Qt criados tarde:** ajustes que dependem do widget nativo (ex.:
  cabeçalho do `QCalendarWidget`) só podem rodar depois que o handle existe.
  Forçar a criação no `FormCreate` dispara o `OnShow` das páginas antes da
  hora ("Impossível focar uma janela inativa ou invisível").
- **`TCustomPanel.Paint`** desenha o `Caption` mesmo com `ShowCaption = False`,
  e um `Caption` vazio faz o Qt devolver o título da janela.
- **`EndEllipsis`** do `TextRect` não desenha "…" no Qt6: o texto só é cortado.
- **Grupo do ribbon:** 58 px úteis no Qt6 contra 65 px no Delphi, e a margem
  depende do estilo. Use `uGradeDelphi` (com o `Spec` copiado do `.dfm`) em
  vez de posições fixas.
- **`ChildSizing` do LCL** não tem colunas fixas nem células mescladas, e não
  serve para emular `TGridPanel`.
- **Troca de `BorderStyle` com a janela visível** desmapeia e remapeia a
  janela no Qt6, o que abre uma corrida com o gerenciador de janelas.
- **`TBufDataset`:** não relê um dataset aberto (use `CarregaXML`), não tem
  `EmptyDataSet` e não aceita `LIKE` em `Filter`.
- **Formato de data:** o programa não usa a unit `clocale`, então o FPC não
  segue o formato de data do sistema (o padrão dele é `d-m-yy`). A exibição em
  `dd/mm/aaaa` é feita explicitamente (`ItensAgendadosAfterOpen`), e a
  gravação usa o formato do Delphi (`LeDataXML`/`GravaXML`).
- **`BASS_Free`** nunca deve ser chamado por uma tela: o BASS é um só para o
  programa inteiro.
- **Wayland nativo:** o programa não escolhe a posição das janelas.
  `uPlataformaQt` força o XWayland; `LOUVORJA_WAYLAND=1` mantém o nativo.
- **Medição de memória:** use o heap do FPC (`GetFPCHeapStatus`) em séries de
  ciclos, comparando a segunda metade. O RSS não é confiável com swap.
- **`xdotool`/XTEST** não entregam clique sintético aos botões do Qt6 no Xvfb.
  Para testar, use os ganchos `LOUVORJA_OPEN`/`LOUVORJA_DEBUGOPEN`.

### 9.2 Pontos em aberto (`TODO UNIX`)

O `fmMenu.pas` não tem mais marcações `TODO UNIX`: em 2026-12-15 cada uma foi
corrigida, removida por já estar resolvida, ou trocada por uma nota
`{ Port: ... }` com o motivo da limitação (estilo de janela, fontes do
sistema, gancho de roda, atributos de arquivo do Windows, itens do skin,
`BoldDays`). Restam 1 no `dmComponentes` e 1 em cada um de `fmArquivosFalta` e
`fmNovaVersao`:

| Ponto | Situação |
|---|---|
| `InternetGetConnectedState` de `fmArquivosFalta` e `fmNovaVersao` | sempre "conectado"; só o `fmMenu` faz o teste real (a do `fmAtualiza` não era chamada e saiu) |
| Esboços de skin no `dmComponentes` | diálogo de progresso do skin não portado (o de senha virou `InputQuery` em 2026-12-15) |

### 9.3 Recomendações para manutenção

- **Rotina nova do Delphi:** porte com o mesmo nome e o mesmo corpo. Ponha o
  que é de plataforma em `{$IFDEF MSWINDOWS}` e registre a diferença com
  `{ Port: ... }`.
- **Procedimento anônimo:** vira `TJob_<rotina>_<n>`, com campos de mesmo
  nome das variáveis capturadas e o corpo em `Executar`.
- **`TGridPanel` do `.dfm`:** use `AplicaGradeDelphi` com a especificação do
  `.dfm`, e só para faixas com defeito comprovado.
- **Diálogos Sim/Não:** use `PerguntaSimNao`/`PerguntaSimNaoCancelar`.
- **Arquivos do usuário:** grave por temporário e troca (`GravaXML`,
  `GravaArquivo`, `SubstituiArquivo`). Nunca apague fora do `dir_temp` ou da
  pasta de dados.
- **Antes do commit:**
  - `lazbuild -B --ws=qt6` com os mesmos 60 avisos
    ([COMPILACAO.md](COMPILACAO.md#avisos-conhecidos));
  - ciclos de heap e `heaptrc` sem crescimento;
  - nenhum processo `mpv`/`LouvorJA` sobrando.
- **Limpeza futura:** os esboços do `fmStubs` (seção 4.17) e os substitutos
  vazios da WinAPI podem ser removidos, mas só com teste completo.
