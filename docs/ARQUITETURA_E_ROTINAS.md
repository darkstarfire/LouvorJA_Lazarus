# Arquitetura e rotinas do LouvorJA (port Lazarus/LCL Qt6)

Referência de consulta do código atual: como o programa é organizado, o papel
de cada unit e, para cada rotina, **o que faz, por que existe e quem a usa**.
Situação do código: 2026-12-16, commit `9dbfb51` (versão 27.2.0.0).

| Para saber... | Veja |
|---|---|
| arquitetura, fluxos e rotinas de todas as units, menos o `fmMenu` | este documento |
| rotinas da janela principal (`fmMenu`), por assunto | [ROTINAS_FMMENU.md](ROTINAS_FMMENU.md) |
| por que cada parte difere do Delphi, armadilhas e fluxos detalhados | [REFERENCIA_PORT_QT6.md](REFERENCIA_PORT_QT6.md) |
| o que está em paridade e o que está pendente | [PARIDADE.md](PARIDADE.md) |
| compilar, executar e empacotar | [COMPILACAO.md](COMPILACAO.md) |
| histórico das decisões | [../ANDAMENTO.md](../ANDAMENTO.md) |

## Sumário

1. [Visão geral](#1-visão-geral)
2. [Mapa das units](#2-mapa-das-units)
3. [Fluxos principais](#3-fluxos-principais)
4. [Threads e thread da interface](#4-threads-e-thread-da-interface)
5. [O que é exclusivo do port](#5-o-que-é-exclusivo-do-port)
6. [Inventário por unit](#6-inventário-por-unit)
7. [Rotinas sem uso atual](#7-rotinas-sem-uso-atual)
8. [Como manter este documento](#8-como-manter-este-documento)

---

## 1. Visão geral

O programa segue a estrutura do Delphi: um data module, uma janela principal
que concentra a lógica e uma janela por tela de projeção ou diálogo. O port
acrescenta units de apoio (`u*.pas`, `dbcardgrid`, `fmFontes`) para o que o LCL
e o Linux não oferecem.

```
LouvorJA.lpr
  ├─ uPlataformaQt, uAbasSemJanela   antes de qualquer janela
  ├─ uTraducaoLCL, fmFontes, uTema   textos, fontes e tema
  ├─ uInstanciaUnica                 uma cópia por pasta do programa
  ├─ dmComponentes (TDM)             banco, datasets, ícones, temporizadores
  └─ fmIniciando (TfIniciando)       abertura: cria as demais janelas
       └─ fmMenu (TfmIndex)          janela principal
            ├─ projeção:   fmMusica, fmMusicaOperador, fmMusicaRetorno, fmMonitor*
            ├─ liturgia:   fmLiturgia, uLiturgia → uLiturgiaTroca, uLiturgiaLlja
            ├─ mídia:      fmVideoOn (mpv), uMediaPlayer (BASS), fmPlayer
            ├─ rede:       fmTransmitir (Indy), fmAtualiza, uHttpClient
            └─ aparência:  uTema, uContraste, uControlesDelphi, uCamposEstilo...
```

**Acoplamento.** Quase todas as janelas chamam o `fmMenu` pela variável global
`fmMenu.fmIndex` (parâmetros, caminhos, abrir arquivo, teclas). O `fmMenu`, por
sua vez, cria e comanda essas janelas. Essa dependência circular vem do Delphi
e foi mantida para o código continuar comparável ao original. As units `u*`
não dependem do `fmMenu`, com uma exceção: `uAtualizaYtDlp` usa o `fmIniciando`
para achar a pasta de dados.

**Três pontos por onde quase tudo passa:**

| Ponto | Papel |
|---|---|
| `TfIniciando.AppCreateForm` | cria cada janela uma só vez, ajusta campos ao estilo do Qt e traduz os textos |
| `TfmIndex.lerParam` / `gravaParam` | toda a configuração e a liturgia |
| `TfmIndex.FormKeyUp` | teclas globais; as outras janelas só repassam a tecla |

## 2. Mapa das units

Units próprias do programa, por camada. "Usada por" mostra o acoplamento
declarado na `uses`.

### Arranque, dados e base

| Unit | Papel | Usada por |
|---|---|---|
| [`LouvorJA`](#louvorja) | Programa principal (`.lpr`). Define a ordem de arranque e traz os ganchos de teste da classe `TAutoExit`. | — |
| [`fmIniciando`](#fminiciando) | Tela de abertura (`TfIniciando`). Define as pastas de dados, cria os formulários e aplica a configuração. | `LouvorJA`, `dmComponentes`, `fmArquivosExcesso`, `fmArquivosFalta`, `fmAtualiza` e mais 11 |
| [`dmComponentes`](#dmcomponentes) | Data module (`TDM`): banco SQLite, consultas, datasets em memória, listas de ícones e temporizadores compartilhados. | `LouvorJA`, `fmArquivosExcesso`, `fmArquivosFalta`, `fmAtualiza`, `fmBuscaMusica` e mais 12 |
| [`uInstanciaUnica`](#uinstanciaunica) | Impede duas cópias abertas da mesma pasta do programa e entrega à cópia aberta o arquivo do duplo clique. | `LouvorJA`, `fmMenu` |
| [`fmCommon`](#fmcommon) | Só tipos comuns (`TMonitorInfo`, `TParamItem`, `TSlideAction`, `TSlideType`). Não tem rotinas. | `fmMusicaOperador` |
| [`fmStubs`](#fmstubs) | Declara `TDiasArray` (em uso) e o `TfmIndexStub`, esboço da fase inicial do port. | `LouvorJA`, `dmComponentes`, `fmAtualiza`, `fmCopiaLiturgiaDia`, `fmIniciando` e mais 2 |
| [`fmFontes`](#fmfontes) | Carrega as fontes D-DIN da pasta `fontes/` e troca as fontes do Windows que não existem no Linux. | `LouvorJA`, `fmEditorSlides`, `fmMusica`, `fmMusicaOperador`, `fmMusicaRetorno` |
| [`uPlataformaQt`](#uplataformaqt) | Na sessão Wayland, escolhe o XWayland antes de o Qt iniciar. | `LouvorJA` |
| [`uAbasSemJanela`](#uabassemjanela) | Mede a área das abas sem abrir uma janela provisória. | `LouvorJA` |
| [`uTraducaoLCL`](#utraducaolcl) | Textos do LCL e dos diálogos do Qt em português. | `LouvorJA` |
| [`uMensagens`](#umensagens) | Perguntas Sim/Não e Sim/Não/Cancelar em português. | `fmArquivosExcesso`, `fmArquivosFalta`, `fmEditorSlides`, `fmIniciando`, `fmItensAgendados` e mais 4 |

### Aparência e controles

| Unit | Papel | Usada por |
|---|---|---|
| [`uTema`](#utema) | Tema da interface: Fusion com paleta própria (padrão), Kvantum ou o tema do sistema. | `LouvorJA`, `fmMenu` |
| [`uContraste`](#ucontraste) | Garante texto legível sobre o fundo (fórmula WCAG). | `fmMenu`, `uControlesDelphi` |
| [`uCamposEstilo`](#ucamposestilo) | Ajusta combos, campos numéricos e barras de progresso ao layout do Delphi em qualquer estilo do Qt. | `fmIniciando`, `fmItensAgendados`, `fmLiturgia`, `fmMenu`, `uProgressoLongo` |
| [`uControlesDelphi`](#ucontrolesdelphi) | Peças do ribbon: faixa de abas, grupos sem moldura, botões lisos e separadores. | `fmArquivosFalta`, `fmEditorSlides`, `fmMenu`, `fmTransmitir` |
| [`uPainelFormatar`](#upainelformatar) | Painéis "Formatar..." e da Bíblia com faixa de título, contorno e "x", e as misturas de cor usadas no ribbon. | `fmEditorSlides`, `fmMenu`, `uControlesDelphi` |
| [`uRibbonRolagem`](#uribbonrolagem) | Setas para rolar o ribbon quando os grupos não cabem. | `fmEditorSlides`, `fmMenu` |
| [`uGradeDelphi`](#ugradedelphi) | Refaz o layout do `TGridPanel` do Delphi, que o LCL não tem. | `fmMenu` |
| [`dbcardgrid`](#dbcardgrid) | `TDBCardGrid`: grade de cartões ligada a dataset, no lugar do `TDBCtrlGrid`. | `fmMenu` |
| [`uAreaUtil`](#uareautil) | Área útil de cada monitor, painéis do X11 e nome da saída de vídeo. | `fmMenu`, `fmVideoOn` |

### Janela principal

| Unit | Papel | Usada por |
|---|---|---|
| [`fmMenu`](ROTINAS_FMMENU.md) | Janela principal (`TfmIndex`): menu, abas e quase toda a lógica do programa. | `LouvorJA`, `dmComponentes`, `fmArquivosExcesso`, `fmArquivosFalta`, `fmAtualiza` e mais 25 |

### Músicas e projeção

| Unit | Papel | Usada por |
|---|---|---|
| [`fmMusica`](#fmmusica) | Janela de projeção da música: slides, áudio, sincronia e tela cheia. | `fmIniciando`, `fmMenu`, `fmMusicaOperador`, `fmMusicaRetorno`, `fmTransmitir` |
| [`fmMusicaOperador`](#fmmusicaoperador) | Tela do Operador: lista de slides, tempo, volume e controles. | `fmIniciando`, `fmMenu`, `fmMusica` |
| [`fmMusicaRetorno`](#fmmusicaretorno) | Tela de Retorno: letra atual e próxima para quem está no palco. | `fmIniciando`, `fmMenu`, `fmMusica` |
| [`fmListaMusica`](#fmlistamusica) | Lista das músicas de um álbum, com botões de slide, playback, áudio e letra. | `fmIniciando`, `fmMenu`, `fmMusica` |
| [`fmBuscaMusica`](#fmbuscamusica) | Busca de Músicas usada para escolher a música de um item da liturgia. | `fmIniciando`, `fmLiturgia`, `fmMenu` |
| [`fmLetra`](#fmletra) | Mostra a letra completa da música, com busca. | `fmIniciando`, `fmMenu` |
| [`fmEditorSlides`](#fmeditorslides) | Editor de apresentações `.slja`/`.lja`. | `dmComponentes`, `fmIniciando`, `fmMenu` |
| [`fmFavoritos`](#fmfavoritos) | Ordenação da lista de favoritos. | `fmMenu` |
| [`fmIdentificaMonitores`](#fmidentificamonitores) | Mostra o número de cada monitor. | `fmMenu` |

### Demais telas de projeção

| Unit | Papel | Usada por |
|---|---|---|
| [`fmMonitorBiblia`](#fmmonitorbiblia) | Projeção do versículo da Bíblia. | `dmComponentes`, `fmIniciando`, `fmMenu` |
| [`fmMonitorBibliaBusca`](#fmmonitorbibliabusca) | Projeção do resultado da Busca Bíblica. | `dmComponentes`, `fmIniciando`, `fmMenu` |
| [`fmMonitorCronometro`](#fmmonitorcronometro) | Projeção do Cronômetro. | `dmComponentes`, `fmIniciando`, `fmMenu` |
| [`fmMonitorCronometroCulto`](#fmmonitorcronometroculto) | Projeção do Crono Culto: relógio e contagem. | `dmComponentes`, `fmIniciando`, `fmMenu` |
| [`fmMonitorMenuMusicas`](#fmmonitormenumusicas) | Projeção da capa e da lista de músicas. | `dmComponentes`, `fmIniciando`, `fmMenu` |
| [`fmMonitorPainelDinamico`](#fmmonitorpaineldinamico) | Projeção do Painel Dinâmico. | `dmComponentes`, `fmIniciando`, `fmMenu` |
| [`fmMonitorRelogio`](#fmmonitorrelogio) | Projeção do Relógio. | `dmComponentes`, `fmIniciando`, `fmMenu` |
| [`fmMonitorSorteio`](#fmmonitorsorteio) | Projeção do Sorteio. | `dmComponentes`, `fmIniciando`, `fmMenu`, `fmTransmitir` |
| [`fmMonitorTextoInterativo`](#fmmonitortextointerativo) | Projeção do Texto Interativo. | `dmComponentes`, `fmIniciando`, `fmMenu` |

### Liturgia e Itens Agendados

| Unit | Papel | Usada por |
|---|---|---|
| [`fmLiturgia`](#fmliturgia) | Diálogo "Adicionar Item" e edição de item da liturgia. | `dmComponentes`, `fmIniciando`, `fmMenu` |
| [`fmCopiaLiturgiaDia`](#fmcopialiturgiadia) | Escolha dos dias para copiar itens da liturgia. | `fmMenu` |
| [`fmItensAgendados`](#fmitensagendados) | Editor de Itens Agendados e de suas categorias. | `dmComponentes`, `fmIniciando`, `fmMenu` |
| [`uLiturgia`](#uliturgia) | `TLiturgiaArq`: o arquivo de liturgia em INI ou JSON, visto pelo programa como um INI. | `fmMenu` |
| [`uLiturgiaTroca`](#uliturgiatroca) | Formato JSON de troca da liturgia: modelo, leitura, escrita e validação da versão. | `fmCopiaLiturgiaDia`, `fmMenu`, `fmTransmitir`, `uLiturgia` |
| [`uLiturgiaLlja`](#uliturgiallja) | Pacote `.llja`: liturgia de um dia com os arquivos dela, num zip. | `fmMenu` |
| [`uProgressoLongo`](#uprogressolongo) | Janela de andamento para pacotes acima de 50 MB. | `fmMenu` |
| [`uTextoRico`](#utextorico) | RTF compatível com o RichEdit do Windows nos editores Qt6. | `fmMenu` |
| [`uXMLClientDataSet`](#uxmlclientdataset) | Lê e grava o XML do `TClientDataSet` (Itens Agendados). | `dmComponentes`, `fmLiturgia`, `fmMenu` |

### Áudio e vídeo

| Unit | Papel | Usada por |
|---|---|---|
| [`bass`](#bass) | Cabeçalho da biblioteca de áudio BASS (terceiros). | `fmCommon`, `fmEditorSlides`, `fmMenu`, `fmMusica`, `uMediaPlayer` |
| [`uMediaPlayer`](#umediaplayer) | `TMediaPlayer` sobre o BASS, com a interface do VCL. | `fmMenu`, `fmPlayer`, `fmStubs`, `fmTransmitir` |
| [`fmPlayer`](#fmplayer) | Janela do player de arquivos, com fade. | `fmIniciando`, `fmMenu` |
| [`fmVideoOn`](#fmvideoon) | Vídeos on-line e locais no `mpv`, com links resolvidos pelo `yt-dlp`. | `dmComponentes`, `fmIniciando`, `fmMenu`, `fmTransmitir` |
| [`uAtualizaYtDlp`](#uatualizaytdlp) | Baixa e atualiza a cópia local do `yt-dlp`. | `fmVideoOn` |
| [`uGradeVideos`](#ugradevideos) | Grade de miniaturas dos vídeos on-line. | `fmMenu` |
| [`uBaixaCatalogo`](#ubaixacatalogo) | Thread que baixa o catálogo de vídeos on-line. | `fmMenu` |

### Rede, transmissão e arquivos

| Unit | Papel | Usada por |
|---|---|---|
| [`fmTransmitir`](#fmtransmitir) | Servidor HTTP (Indy), controle remoto e APIs v1 e v2. | `LouvorJA`, `dmComponentes`, `fmIniciando`, `fmMenu`, `fmMusica` |
| [`fmQRCode`](#fmqrcode) | Gera a imagem do QR Code dos links de transmissão. | `fmTransmitir` |
| [`uHttpClient`](#uhttpclient) | GET e POST por HTTPS. | `fmHelp`, `fmMenu`, `uBaixaCatalogo` |
| [`uRede`](#urede) | Teste real de conexão à internet. | `fmMenu` |
| [`fmAtualiza`](#fmatualiza) | Janela que baixa banco, músicas e demais arquivos. | `dmComponentes`, `fmArquivosFalta`, `fmIniciando`, `fmMenu`, `fmMusica` |
| [`fmNovaVersao`](#fmnovaversao) | Aviso de nova versão e download do instalador. | `fmMenu` |
| [`fmHelp`](#fmhelp) | Ajuda e novidades da versão. | `dmComponentes`, `fmIniciando`, `fmMenu` |
| [`uArquivosWeb`](#uarquivosweb) | Caminhos dos arquivos baixados e conversão das barras do banco. | `fmAtualiza`, `fmMenu` |
| [`fmArquivosFalta`](#fmarquivosfalta) | Verifica e baixa os arquivos que faltam. | `dmComponentes`, `fmIniciando`, `fmMenu` |
| [`fmArquivosExcesso`](#fmarquivosexcesso) | Verifica e apaga arquivos que o banco não conhece. | `dmComponentes`, `fmIniciando`, `fmMenu` |
| [`uApagaPasta`](#uapagapasta) | Apaga uma pasta sem seguir links simbólicos. | `fmMenu` |

De terceiros: `DelphiZXingQRCode` (gerador de QR Code, 130 rotinas, compilado em
`{$mode Delphi}` e usado só pela `fmQRCode`) e o cabeçalho `bass.pas`. As
rotinas da primeira não são listadas aqui, porque não são mantidas pelo projeto.

## 3. Fluxos principais

Resumo de quem chama quem. A explicação de cada passo está na
[REFERENCIA](REFERENCIA_PORT_QT6.md#8-fluxos-críticos).

| Fluxo | Sequência |
|---|---|
| Arranque | `LouvorJA.lpr` → `AplicaTemaInicial` → `IniciaInstanciaUnica` → `TDM` → `TfIniciando.Timer1Timer` → `Arranca` → `AppCreateForm(TfmIndex)` → `carregaParams` |
| Abrir arquivo com duplo clique | `IniciaInstanciaUnica` → `EnviaArquivoParaInstancia` (se já há cópia aberta) → `TfmIndex.processaArquivo` |
| Projetar música | `abreLetraMusica` → `abreLetraMusicaInterno` → `TfMusica` + `TfMusicaOperador` + `TfMusicaRetorno` |
| Projetar versículo | `DBCtrlGridBibliaVersiculoClick` → `TfMonitorBiblia` e transmissão |
| Vídeo on-line | `TGradeVideos` → `GradeVideosAbre` → `abreVideoOn` → `TfVideoOn.AbreVideo` → `IniciaMpv` |
| Liturgia do dia | `LiturgiaCalendarClick` → `carregaLiturgia` → `carregaItemLiturgia` → `lerParam` → `liturgiaParaLeitura` (cache) |
| Guardar a Avulsa | alteração → `pedeSincronizaAvulsa` → fila → `SincronizaAvulsaAsync` → `sincronizaAvulsaNoPacote` → `gravaLlja` (temporário e troca) |
| Pedido HTTP | `IdHTTPServer1CommandGet` → `trataApiV2` → `v2Despacha` → rotina `v2*` → `executaNaInterface` |
| Saída | `TfmIndex.FormDestroy` → `encerraSincronizaAvulsa` → `RecursiveDelete` do `dir_temp` → `LiberaInstanciaUnica` |

## 4. Threads e thread da interface

Só a thread da interface mexe em controles e no banco. O trabalho lento fica
fora dela para a tela não travar.

| Thread | Unit | Trabalho | Como termina |
|---|---|---|---|
| `TLeitorMpv` | `fmVideoOn` | lê estado e envia comandos ao `mpv` pelo socket | com o vídeo, pela `TEncerraMpv` |
| `TEncerraMpv` | `fmVideoOn` | encerra `mpv`, leitor e socket | sozinha; o programa espera as pendentes ao sair |
| `TResolvedorYt` | `fmVideoOn` | obtém o link pelo `yt-dlp` | `CancelaResolvedor` interrompe e espera |
| `TVersaoYtDlp` | `fmVideoOn` | testa se o `yt-dlp` funciona | sozinha |
| `TBaixaYtDlp` | `uAtualizaYtDlp` | baixa o `yt-dlp` | a janela de progresso espera o fim |
| `TBaixaCatalogo` | `uBaixaCatalogo` | baixa o catálogo de vídeos | encerrada no `FormDestroy` do `fmMenu` |
| `TThreadDownloadExt` | `fmTransmitir` | baixa `.slja` externo | sozinha; abre por `Synchronize` |
| conexões do Indy | `fmTransmitir` | uma por cliente HTTP | `DesligaServidor` |

Os pedidos HTTP que precisam da tela usam `executaNaInterface`: a rotina entra
na fila da interface e a conexão espera até 5 s (leitura) ou 15 s (comando).
No prazo estourado a resposta é 503 e o pedido é abandonado sem acessar
memória liberada. As classes `TJob_<rotina>_<n>` guardam os dados de cada
pedido, porque o FPC 3.2 não tem métodos anônimos.

## 5. O que é exclusivo do port

### 5.1 Pintura e contraste

| Área | Onde | Decisão |
|---|---|---|
| Abas de conteúdo | `CriaAbasConteudo`, `AbaConteudoPaint` (`fmMenu`) | faixa desenhada num `TPaintBox`; a aba nativa do Qt fica escondida; a ativa usa a cor do conteúdo (`CorSobAAba`) |
| Barra de letras A–Z | `CriaBarraLetras`, `LetrasPaint`, `LetraNoPonto` (`fmMenu`) | desenhada num controle só; repinta apenas quando o mouse muda de letra |
| Ribbon | `uControlesDelphi`, `uRibbonRolagem` | grupos sem moldura por filtro de evento do Qt, com divisória e título como no skin |
| Menu do programa | `CriaAppMenuItens`, `CorBotaoMenu`, `RealceBotaoMenuEntra`/`Sai` (`fmMenu`) | painéis próprios no lugar do `TbsAppMenu` |
| Painéis "Formatar..." | `uPainelFormatar` | cores derivadas do fundo, válidas em tema claro e escuro |
| Campos por estilo | `uCamposEstilo`, `OrganizaLinhas` | Fusion, Kvantum e Breeze pedem alturas diferentes; o layout é refeito pela altura real |
| Contraste | `uContraste` | só corrige texto com contraste insuficiente; respeita as cores do usuário |
| Tema | `uTema`, `AplicaTema`, `ReaplicaCoresFixas` | Fusion com paleta própria, Kvantum ou o tema do sistema (estilo e cores do desktop, opção "Tema do sistema" ou `LOUVORJA_TEMA=sistema`) |

### 5.2 Janelas e repintura no Qt6/KWin

- **Posição no monitor:** `uPlataformaQt` escolhe o XWayland, porque no
  Wayland nativo o programa não posiciona janelas.
- **Janela sem borda:** mover e redimensionar são pedidos ao gerenciador de
  janelas (`QWindow_startSystemMove`/`startSystemResize`).
- **Progresso longo (`uProgressoLongo`):** só aparece acima de 50 MB, pinta no
  máximo a cada 60 ms e usa `Repaint`, porque no Qt6 o `Update` apenas agenda a
  pintura. Não processa cliques: um clique durante a gravação geraria uma
  sincronização descartada. Fica acima das outras janelas (`fsStayOnTop`) e no
  monitor do operador, não sobre a projeção.
- **Liturgia sem repintura excessiva:** `carregaLiturgia` monta os itens com
  `DisableAutoSizing` e um só alinhamento no fim, lê o documento do cache e
  não grava nada ao montar.
- **Abas sem janela provisória:** `uAbasSemJanela`.
- **Janela perdida:** `JanelaExposta` e `TimerJanelaTimer` mostram de novo a
  janela que o gerenciador não chegou a expor.

### 5.3 UTF-8 (FPC) e UTF-16 (Delphi)

No Delphi cada posição do `string` é um caractere UTF-16; no FPC é um **byte**
UTF-8. "ç" ocupa dois. Consequências:

| Situação | Regra no port | Exemplo |
|---|---|---|
| Cortar texto | `UTF8Copy`, nunca `Copy` | `btAddSorteioNMClick` |
| Percorrer ou trocar letras | converter para `UnicodeString` | `RemoveAcento`, `AchaTexto` |
| Validar caracteres | testar o ponto de código | `itemSorteioValido` |
| Parâmetro de URL | `v2Param` decodifica com UTF-8 na origem e no destino | "coração", "Maria José" |
| Caixa de mensagem | `PChar(string(...))` em texto acentuado com variável | `fmMenu` (tem BOM) |
| Arquivo do Windows | ler e gravar cp1252 e `\` | `LjaEmUtf8`, `CaminhoLocal` (Editor de Slides) |
| Caminho vindo do banco | trocar `\` por `PathDelim` | `uArquivosWeb`, `caminhoArquivo` |
| Nome dentro do zip | marcar como UTF-8 | `gravaLlja` |

O Linux diferencia maiúsculas em nomes de arquivo; `mesmoNomeArquivo` segue a
regra de cada sistema.

### 5.4 Mídia e vídeo

- **Áudio:** BASS, por `uMediaPlayer` e `fmMusica`. `BASS_Free` nunca é
  chamado por uma tela, porque derrubaria o som das outras.
- **Vídeo:** processo `mpv` em tela cheia no monitor configurado, comandado
  pelo socket IPC. Sem `mpv`, o programa avisa e oferece o player do sistema.
- **YouTube:** o `yt-dlp` obtém os links fora da interface. Parar o mouse sobre
  um vídeo já começa a resolver o link, que fica em cache até expirar.
- **Sem resíduos:** fechar o vídeo entrega processo, thread e socket à
  `TEncerraMpv`. O `yt-dlp` em andamento é cancelado.

### 5.5 Servidor, API e pasta `server/`

O `fmTransmitir` atende na porta 7070 (configurável), nesta ordem: API v2, API
v1 e arquivos estáticos de `config/server`. Caminhos com `..` são recusados.

A pasta `server/` do repositório é a origem desses arquivos: `index.html`
(controle remoto), `mirror.html` (espelho), `api-v2.html` (manual da API),
`404.html` e `file/file.ja` (modelo do arquivo em que o programa publica a
letra e o versículo). O `install.sh` copia as páginas para `config/server`.
Para rodar a partir do fonte, a cópia é manual
([COMPILACAO.md](COMPILACAO.md#2-obter-o-código)).

Rotas da v2, sob `/api/v2`. Leitura é `GET`, comando é `POST`:

| Rota | `GET` | `POST` | Rotina |
|---|---|---|---|
| `/ping`, `/clock`, `/docs` | sem `action` | — | `v2Despacha`, `v2Clock`, `v2Docs` |
| `/search-songs` | `?q=` | — | `v2SearchSongs` |
| `/open-song` | — | `?id=` e `mode` | `v2OpenSong` |
| `/song-slides` | `status`, `slide` | `next`, `previous`, `close` | `v2SongSlides` |
| `/stopwatch` | `status` | `start`, `pause`, `reset`, `lap`, `set-mode` | `v2Stopwatch` |
| `/drawing` (ou `/drawing-number`) | `status`, `participants` | `draw`, `add`, `remove`, `clear`, `restart` | `v2DrawingNumber` |
| `/media` | `status` | `play`, `pause`, `seek`, `close` | `v2Media` |
| `/online-videos` | `channels`, `playlists`, `videos` | `open` | `v2OnlineVideos` |
| `/bible` | `status`, `versions`, `books`, `chapters`, `verses` | `show`, `next`, `previous` | `v2Bible` |
| `/liturgy` | `list` | `open` | `v2Liturgy` |
| `/keyboard` | — | tecla | `v2Keyboard` |

Toda resposta é JSON com `status`, `action`, `code` e `message`; o `code` é o
contrato estável. O token é exigido, exceto na página do próprio servidor
aberta no computador. Parâmetros e exemplos: `server/api-v2.html`, também em
`/api/v2/docs`.

### 5.6 Distribuição (`install.sh`)

Gera um `.tar.gz` com executável, BASS, `libQt6Pas`, plugins e bibliotecas do
Qt6, traduções, `fontes/` e `config/`. As bibliotecas do sistema (libc, OpenGL,
X11/XCB, ALSA, PulseAudio) ficam de fora; `patchelf` ajusta o `rpath`. O
`VERSION` do script e o `VersaoExe` do `fmMenu` mudam juntos. `mpv` e `yt-dlp`
não vão no pacote.

### 5.7 Arquivos do usuário e temporários

- Gravação sempre em temporário, com troca no fim (`SubstituiArquivo`,
  `GravaXML`, `gravaLlja`, `TBaixaYtDlp`). Uma queda não deixa arquivo pela
  metade.
- O `dir_temp` é apagado ao sair; links simbólicos são removidos sem tocar no
  destino (`uApagaPasta`).

### 5.8 Diferenças intencionais do Delphi

As razões estão na
[seção 3 da REFERENCIA](REFERENCIA_PORT_QT6.md#3-diferenças-estruturais-frente-ao-delphi);
o que falta em relação ao oficial está nas
[pendências da PARIDADE](PARIDADE.md#pendências-registradas).

## 6. Inventário por unit

São 1864 rotinas com corpo: 1076 nas units abaixo e 788 no
[`fmMenu`](ROTINAS_FMMENU.md).

**Como ler as tabelas.**

- **Rotina:** em ordem alfabética. `Classe.Método` só aparece quando o método
  não é da classe principal da unit. Rotinas locais entram pelo próprio nome.
- **Origem:** `D` existe no fonte oficial (`39213cc`) com o mesmo nome; `P` só
  existe no port.
- **Onde é usada:** quem chama ou referencia. `Controle.OnClick` é um evento
  ligado no `.lfm`; nome sem unit é da própria unit. "e mais N" resume o resto.
  "LCL/FPC" são métodos herdados que a biblioteca chama.

### Arranque, dados e base

#### LouvorJA

Programa principal (`.lpr`). Define a ordem de arranque e traz os ganchos de teste da classe `TAutoExit`. A ordem da `uses` importa: `cthreads` primeiro, `uPlataformaQt` antes de `Interfaces` e `uAbasSemJanela` logo depois.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `Lin` | P | Imprime posição/tamanho de um controle. | `OnAlturaTimer` |
| `OnAlturaTimer` | P | Imprime alturas da área de formatação (diagnóstico). | `(bloco principal)` |
| `OnException` | P | Exceção não tratada vai para o stderr (com *backtrace*) e para o `louvorja.log`; `ExitCode := 1`. Sem isso o Qt6 mostraria um diálogo e o erro se perderia fora do terminal. | `(bloco principal)` |
| `OnFocoMudou` | P | Registra cada troca de janela ativa. | `(bloco principal)` |
| `OnSmokeBassTimer` | P | Testa o áudio de ponta a ponta: chama `playerBass` e confere se o `tmrPlayer` foi ligado. | `(bloco principal)` |
| `OnSmokeMusicaTimer` | P | Abre a música `LOUVORJA_SMOKE_MUSICA` pelo caminho da busca (operador, retorno, projeção). | `(bloco principal)` |
| `OnTabTimer` | P | Abre as abas do menu listadas em `LOUVORJA_TAB`. | `(bloco principal)` |
| `OnTimer` | P | Encerra o programa depois de `LOUVORJA_AUTOEXIT_MS` (padrão 4 s). | `(bloco principal)` |

#### fmIniciando

Tela de abertura (`TfIniciando`). Define as pastas de dados, cria os formulários e aplica a configuração. Ponto único de criação de janelas (`AppCreateForm`) e de tradução (`TranslateForm`). O corpo do arranque roda dentro de `try/except`.

Classes: `TfIniciando` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `AppCreateForm` | D | Cria um formulário só se ainda não existir, ajusta combos e barras de progresso ao estilo e traduz; ponto único de criação. | `dmComponentes.tmrVersaoTimer`, `fmArquivosFalta.btBaixaClick`, `Arranca`, `fmLiturgia.btBuscaMusicaClick` e mais 29 |
| `Arranca` | P | Corpo do `Timer1Timer` do Delphi, protegido por `try/except` (mensagem em PT-BR, log, `ExitCode 1`). No Linux pula a ida e volta `bsSizeable`/`bsNone`. Mostra no rodapé o nome curto do computador em maiúsculas, como o `GetComputerName` do Windows. Contém os ganchos `LOUVORJA_OPEN` e as pastas `dir_dados`/`dir_temp`. | `Timer1Timer` |
| `ConectadoInternet` | P | No Linux assume conectado e deixa o download acusar a falha. | `Arranca` |
| `CorDe` | P | Cor do parâmetro, tolerante a valor inválido. | `Arranca` |
| `FormCreate` | D | Libera o arranque só depois de o LCL terminar de criar a janela; no Qt6 o temporizador disparava no meio da criação. | evento OnCreate |
| `FormShow` | P | Liga o `Timer1` que dispara o arranque. | `FormCreate` |
| `Timer1Timer` | D | Executa o `Arranca` e mostra qualquer exceção da abertura, que antes deixava o programa parado na tela inicial. | `Timer1.OnTimer` |
| `Translate` | D | Traduz um texto pelo arquivo de idioma; texto novo é guardado sem tradução. | `Timer1Timer`, `Arranca`, `TranslateForm`, `fmMenu.txtHinoChange` e mais 4 |
| `TranslateForm` | D | Traduz os textos de todos os componentes de um formulário. | `AppCreateForm` |
| `ZeraScroll` | P | Zera a rolagem gravada no `.lfm` ignorando "Handle not allocated". | `Arranca` |

#### dmComponentes

Data module (`TDM`): banco SQLite, consultas, datasets em memória, listas de ícones e temporizadores compartilhados. SQLdb e `TBufDataset` no lugar do FireDAC e do `TClientDataSet`. As classes `Tbs*` e `*Stub` existem para ler as imagens do skin no `.lfm` e manter o código herdado compilando.

Classes: `TPasswordDialogStub` (de `TComponent`), `TSkinStub` (de `TPersistent`), `TSkinCollectionStub` (de `TPersistent`), `TbsSkinDataStub` (de `TPersistent`), `TProgressDialogStub` (de `TComponent`), `TbsPngBinary` (de `TPersistent`), `TbsPngImageItem` (de `TCollectionItem`), `TbsPngImages` (de `TOwnedCollection`), `TbsPngImageList` (de `TImageList`), `TDM` (de `TDataModule`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `CategoriasAgendadosAfterOpen` | P | Esconde a coluna ID a cada reabertura. | `DataModuleCreate` |
| `ClientDataSetSaveToFile` | D | Grava no XML do usuário o dataset alterado (itens agendados, categorias, coletâneas, vídeos, favoritos). | evento AfterPost, evento AfterDelete |
| `CriaDataSet` | P | Abre o `TBufDataset` em memória. | `DataModuleCreate` |
| `DataModuleCreate` | P | Cria os esboços e os datasets. | evento OnCreate |
| `IdHTTP1Work` | D | Avança a janela de progresso durante um download. | `DataModuleCreate` |
| `IdHTTP1WorkBegin` | D | Define o total da janela de progresso. | `DataModuleCreate` |
| `ItensAgendadosAfterOpen` | P | Mostra a data como `dd/mm/aaaa`, porque o FPC usa outro formato padrão. | `DataModuleCreate` |
| `TbsPngBinary.DefineProperties` | P | Registra a propriedade binária do PNG no formato do skin. | LCL/FPC (redefinição de método herdado) |
| `TbsPngBinary.ReadData` | P | Lê o bloco PNG gravado no `.lfm` e avisa quem vai convertê-lo. | `DefineProperties` |
| `TbsPngBinary.WriteData` | P | Grava o bloco PNG de volta no `.lfm`. | `DefineProperties` |
| `TbsPngImageItem.CarregaPng` | P | Converte o PNG lido em imagem e a acrescenta à lista do LCL. | `Create` |
| `TbsPngImageItem.Create` | P | Cria o leitor do PNG e liga a conversão. | LCL/FPC (redefinição de método herdado) |
| `TbsPngImageItem.Destroy` | P | Libera o leitor do PNG. | LCL/FPC (redefinição de método herdado) |
| `TbsPngImageList.Create` | P | Cria a lista com a coleção de PNG do skin. | LCL/FPC (redefinição de método herdado) |
| `TbsPngImageList.Destroy` | P | Libera a coleção de PNG. | LCL/FPC (redefinição de método herdado) |
| `TbsPngImageList.SetPngHeight` | P | Aceita a propriedade do skin e ajusta a altura da lista. | propriedade `PngHeight` |
| `TbsPngImageList.SetPngWidth` | P | Aceita a propriedade do skin e ajusta a largura da lista. | propriedade `PngWidth` |
| `TbsPngImages.Create` | P | Cria a coleção ligada à lista de imagens. | `Create` |
| `TbsPngImages.GetItem` | P | Item da coleção de imagens. | propriedade `Items` |
| `TbsPngImages.SetItem` | P | Troca um item da coleção de imagens. | propriedade `Items` |
| `TbsSkinDataStub.Create` | P | Cria o esboço dos dados do skin, só para o código herdado compilar. | `DataModuleCreate` |
| `TbsSkinDataStub.Destroy` | P | Libera o esboço dos dados do skin. | LCL/FPC (redefinição de método herdado) |
| `tmrBuscaTimer` | D | Executa a busca de músicas depois da pausa na digitação. | evento OnTimer |
| `tmrCronoTimer` | D | Avança o Cronômetro, crescente ou decrescente, na tela e na projeção. | `tmrCrono.OnTimer` |
| `tmrMediaPlayerTimer` | D | Detecta o fim do áudio da Escola Sabatina e volta o botão a "Ouvir". | `tmrMediaPlayer.OnTimer` |
| `tmrPlayerTimer` | D | Atualiza tempo e barra do player e fecha no fim: estado do `mpv` para vídeo, posição do canal para áudio. | evento OnTimer |
| `tmrRelogioTimer` | D | A cada segundo atualiza data (`dd/mm/aaaa`, com as barras entre aspas no formato) e hora do rodapé, o Relógio e o Crono Culto, na tela e na projeção. | `fmMenu.tsCronoCultoShow`, `fmMenu.tsRelogioShow`, `fmMenu.btLigarClick`, `fmMenu.bsAddTClick`; `tmrRelogio.OnTimer` |
| `tmrSairTimer` | D | Encerra o programa. | `tmrSair.OnTimer` |
| `tmrSortearTimer` | D | Encerra a animação do sorteio, registra o sorteado e reabilita os botões. | `tmrSortear.OnTimer` |
| `tmrSorteioTimer` | D | Troca o item exibido durante a animação do sorteio. | `tmrSorteio.OnTimer` |
| `tmrVersaoTimer` | D | Tarefas depois da abertura: verifica nova versão e, quando a versão mudou, atualiza os álbuns, confere arquivos em falta e abre a Ajuda. | `tmrVersao.OnTimer` |
| `TPasswordDialogStub.Execute` | P | Pede a senha com o `InputQuery` do LCL (texto mascarado; título e pergunta do `.dfm`). Cancelar deixa a senha vazia. | `fmMenu.desenvolvedor`, bloqueio por senha da formatação no `fmMenu` |
| `TProgressDialogStub.Close` | P | Vazio, par do `Execute`. | `fmMenu.bsAppMenu1Items7Click` |
| `TProgressDialogStub.Execute` | P | Vazio: a janela de progresso do skin não foi portada (`TODO UNIX`), então a busca de atualizações roda sem indicação na tela. | `fmMenu.bsAppMenu1Items7Click` |
| `TSkinCollectionStub.Destroy` | P | Libera o esboço de skin. | LCL/FPC (redefinição de método herdado) |
| `TSkinCollectionStub.GetSkin` | P | Cria o esboço de skin no primeiro acesso. | propriedade `Skins` |

#### uInstanciaUnica

Impede duas cópias abertas da mesma pasta do programa e entrega à cópia aberta o arquivo do duplo clique. No Linux usa trava de arquivo (`flock` no `.louvorja.lock`) e socket Unix, ao lado do executável; no Delphi são *mutex* e mensagens de janela.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `AvisaJaAberto` | D | Avisa que já está aberto e chama a outra cópia; no Linux pelo terminal. | `IniciaInstanciaUnica` |
| `AvisaOutraInstancia` | P | Pede à instância aberta que apareça ou abra o arquivo, pelo socket Unix. | `ChamaInstanciaAberta`, `EnviaArquivoParaInstancia` |
| `CaminhoSocket` | P | Caminho do socket da instância, na pasta do executável. | `AvisaOutraInstancia` |
| `CarregaLang` | D | Lê o `.translate` antes de existir formulário. | `Texto`, `TituloPrograma` |
| `ChamaInstanciaAberta` | D | Pede à cópia aberta que apareça. | `AvisaJaAberto`, `IniciaInstanciaUnica` |
| `EnviaArquivoParaInstancia` | D | Entrega à cópia aberta o arquivo do duplo clique. | `IniciaInstanciaUnica` |
| `Hash32` | D | FNV-1a do caminho, para o identificador curto. | `IdInstanciaUnica` |
| `IdInstanciaUnica` | D | Identificador da instância, derivado da pasta de configuração; vai na mensagem à outra cópia. | `AvisaOutraInstancia` |
| `IniciaInstanciaUnica` | D | Decide se esta cópia continua ou entrega o arquivo e sai. | `LouvorJA.(bloco principal)` |
| `LiberaInstanciaUnica` | D | Solta a reserva ao fechar ou reabrir. | `LouvorJA.(bloco principal)`, `fmMenu.RestartApplication`, `fmMenu.verVersao`, `fmMenu.ImpExpClick` e mais 1 |
| `PastaConfig` | D | Pasta de configuração pela mesma regra do `fmIniciando`. | `IdInstanciaUnica` |
| `ReservaInstancia` | D | Reserva a instância: mutex no Windows, `flock` e socket Unix no Linux. | `IniciaInstanciaUnica` |
| `Texto` | D | Traduz um texto antes de existir formulário. | `AvisaJaAberto` |
| `TituloPrograma` | D | "Louvor JA" ou "Loor JA", conforme o idioma. | `AvisaJaAberto` |
| `TrazJanelaParaFrente` | D | Restaura e traz a janela para a frente. | `fmMenu.abreLljaExterno` |

#### fmCommon

Só tipos comuns (`TMonitorInfo`, `TParamItem`, `TSlideAction`, `TSlideType`). Não tem rotinas.

#### fmStubs

Declara `TDiasArray` (em uso) e o `TfmIndexStub`, esboço da fase inicial do port. A instância do esboço ainda é criada na inicialização da unit, mas nada chama seus métodos.

Classes: `TfmIndexStub` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `abreLetraMusica` | P | Esboços da fase de stubs. | sem uso atual |
| `abreVideoOn` | P | Esboços da fase de stubs. | sem uso atual |
| `btAddSorteioClick` | P | Esboços da fase de stubs. | sem uso atual |
| `btAddSorteioNMClick` | P | Esboços da fase de stubs. | sem uso atual |
| `btAnotTempoClick` | P | Esboços da fase de stubs. | sem uso atual |
| `btBibVersAntClick` | P | Esboços da fase de stubs. | sem uso atual |
| `btBibVersSegClick` | P | Esboços da fase de stubs. | sem uso atual |
| `btIniciarCronoClick` | P | Esboços da fase de stubs. | sem uso atual |
| `btplFecharClick` | P | Esboços da fase de stubs. | sem uso atual |
| `btplPauseClick` | P | Esboços da fase de stubs. | sem uso atual |
| `btplPlayClick` | P | Esboços da fase de stubs. | sem uso atual |
| `btSortearClick` | P | Esboços da fase de stubs. | sem uso atual |
| `btZerarCronoClick` | P | Esboços da fase de stubs. | sem uso atual |
| `buscaMusicas` | P | Esboços da fase de stubs. | sem uso atual |
| `carregaBiblia` | P | Esboços da fase de stubs. | sem uso atual |
| `carregaConfiguracoes` | P | Esboços da fase de stubs. | sem uso atual |
| `carregaLiturgia` | P | Esboços da fase de stubs. | sem uso atual |
| `CreateNew` | P | Título, pastas (`LOUVORJA_DIR_CONFIG`/`_DIR_DADOS`) e controles mínimos. | `fmIniciando.AppCreateForm`, `fmQRCode.mostraQRCode`, `(inicialização da unit)`, `uCamposEstilo.MedeEstilo` e mais 2 |
| `CriaControles` | P | Cria os controles mínimos do esboço. | `CreateNew` |
| `DBCtrlGridBibliaLivroClick` | P | Esboços da fase de stubs. | sem uso atual |
| `DBCtrlGridBibliaVersiculoClick` | P | Esboços da fase de stubs. | sem uso atual |
| `escSBTempo` | P | Esboços da fase de stubs. | sem uso atual |
| `FormKeyUp` | P | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | sem uso atual |
| `GetIP` | P | Cópias simplificadas das rotinas do `TfmIndex`. | sem uso atual |
| `gravaParam` | P | Cópias simplificadas das rotinas do `TfmIndex`. | sem uso atual |
| `inicializaBiblia` | P | Esboços da fase de stubs. | sem uso atual |
| `lerParam` | P | Cópias simplificadas das rotinas do `TfmIndex`. | sem uso atual |
| `lit_modItem_textoClick` | P | Esboços da fase de stubs. | sem uso atual |
| `NovoB` | P | Cria um botão com dono e pai. | `CriaControles` |
| `NovoBtn` | P | Cria um dos botões do esboço. | `CriaControles` |
| `NovoI` | P | Cria uma imagem com dono e pai. | `CriaControles` |
| `NovoL` | P | Cria um rótulo com dono e pai. | `CriaControles` |
| `NovoP` | P | Cria um painel com dono e pai. | `CriaControles` |
| `processaArquivo` | P | Esboços da fase de stubs. | sem uso atual |
| `RemoveAcento` | P | Cópias simplificadas das rotinas do `TfmIndex`. | `termo_busca` |
| `removeTagsHTML` | P | Cópias simplificadas das rotinas do `TfmIndex`. | sem uso atual |
| `SorteioContador` | P | Esboços da fase de stubs. | sem uso atual |
| `termo_busca` | P | Cópias simplificadas das rotinas do `TfmIndex`. | sem uso atual |
| `VersaoExe` | P | Cópias simplificadas das rotinas do `TfmIndex`. | sem uso atual |

#### fmFontes

Carrega as fontes D-DIN da pasta `fontes/` e troca as fontes do Windows que não existem no Linux. Registro pelo `QFontDatabase`, sem instalar nada no sistema.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `CarregaFontesEmbutidas` | P | Registra no Qt os `.otf` da pasta `fontes/` (D-DIN). | `LouvorJA.(bloco principal)` |
| `CorrigeFonte` | P | Troca a fonte ausente pela substituta. | `SubstituiFontesAusentes` |
| `FonteCondensadaSubstituta` | P | Escolhe a substituta da "DIN Condensed" do Delphi: D-DIN embutida, D-DIN instalada, Liberation Sans Narrow... | `CorrigeFonte` |
| `SubstituiFontesAusentes` | P | Percorre os componentes de um form e corrige as fontes. | `fmEditorSlides.FormActivate`, `fmMusica.ajustaTexto`, `fmMusica.FormActivate`, `fmMusicaOperador.FormActivate` e mais 1 |

#### uPlataformaQt

Na sessão Wayland, escolhe o XWayland antes de o Qt iniciar. O Wayland nativo não deixa o programa posicionar as janelas de projeção. O valor `wayland` herdado da sessão também é trocado; outros valores de `QT_QPA_PLATFORM` são respeitados, e `LOUVORJA_WAYLAND=1` mantém o Wayland nativo.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `Definida` | P | Diz se uma variável de ambiente existe e não está vazia. | (inicialização da unit) |
| `getenv` | P | Lê variável de ambiente pela `libc`, antes de o LCL existir. | `Definida` |
| `PlataformaTrocavel` | P | Diz se `QT_QPA_PLATFORM` está vazia ou pede o Wayland. | (inicialização da unit) |
| `setenv` | P | Define `QT_QPA_PLATFORM=xcb` pela `libc`, para o Qt enxergar. | (inicialização da unit) |

#### uAbasSemJanela

Mede a área das abas sem abrir uma janela provisória. O LCL Qt6 mostrava de fato um `QTabWidget` sem pai, que piscava no X11.

Classes: `TQtWSAbasSemJanela` (de `TQtWSCustomTabControl`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `GetDefaultClientRect` | P | Substitui a medição do LCL, que mostrava de fato um widget provisório: a janela-fantasma que piscava no X11. | LCL/FPC (redefinição de método herdado) |
| `MedeAreaUtilAbas` | P | Mede a área útil das abas num `QTabWidget` que nunca é mostrado. | `GetDefaultClientRect` |
| `TrocaMedicaoDasAbas` | P | Registra a medição própria antes de qualquer formulário. | `(inicialização da unit)` |

#### uTraducaoLCL

Textos do LCL e dos diálogos do Qt em português. Usa o catálogo embutido (`lclstrconsts_ptbr.lrs`) e o `qtbase_pt_BR.qm`.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `InstalaTraducaoQt` | P | Instala o `QTranslator` do Qt (`qtbase_pt_BR`) para os textos desenhados pelo próprio Qt (diálogos de arquivo e cor). | `LouvorJA.(bloco principal)` |
| `SobrepoeTexto` | P | Devolve o texto PT-BR de cada *resourcestring* do LCL a partir do catálogo `.po` embutido, com os botões e títulos fixos por cima. | `TraduzLCL` |
| `TraduzLCL` | P | Aplica o catálogo `lclstrconsts` pt_BR embutido em qualquer *locale*. | `LouvorJA.(bloco principal)` |

#### uMensagens

Perguntas Sim/Não e Sim/Não/Cancelar em português. O `MessageDlg` do LCL segue o idioma do sistema.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `PerguntaSimNao` | P | Pergunta com botões "Sim"/"Não" em português; `LOUVORJA_AUTO_YES=1` responde Sim nos testes. | `fmArquivosExcesso.btApagaClick`, `fmArquivosFalta.verificaArquivos`, `fmEditorSlides.btRemoveGrClick`, `fmIniciando.Arranca` e mais 29 |
| `PerguntaSimNaoCancelar` | P | "Sim"/"Não"/"Cancelar" (salvar antes de sair). | `fmEditorSlides.SalvarAntes` |
| `PerguntaArquivosFalta` | P | Três botões ("Verificar tudo", "Baixar esta", "Não baixar"); Esc vale como "Não baixar". `LOUVORJA_AUTO_YES=1` baixa. | `fmMenu.resolveArquivosFaltando` |

### Aparência e controles

#### uTema

Tema da interface: Fusion com paleta própria (padrão), Kvantum ou o tema do sistema. No padrão o programa ignora o estilo do desktop, para ter o mesmo visual em qualquer distribuição; no tema do sistema o Qt usa o estilo e as cores do desktop (no KDE, os das Configurações do Sistema). A escolha vale ao reiniciar.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `AplicaKvantum` | P | Ativa o estilo Kvantum. | `AplicaTemaInicial` |
| `AplicaPaleta` | P | Aplica o estilo Fusion com a paleta fixa do programa. | `AplicaTemaInicial` |
| `AplicaTemaInicial` | P | Aplica o tema salvo (ou o de `LOUVORJA_TEMA`: `sistema`, `padrao`, `kvantum`); sem Kvantum volta ao padrão; no `sistema` não aplica estilo nem paleta. | `LouvorJA.(bloco principal)` |
| `ArquivoTema` | P | Caminho do `interface.ja`. | `LeTemaSalvo`, `GravaTema` |
| `Cor` | P | Monta uma cor do Qt. | `Define` |
| `Define` | P | Define uma cor da paleta. | `AplicaPaleta` |
| `EstiloKvantumEmUso` | P | O estilo Qt em uso é o Kvantum (escolhido no programa ou pelo tema do sistema), pelo nome que o `QStyleFactory` dá ao estilo. | `fmMenu.MargemGruposKvantum` |
| `DirDados` | P | Pasta de dados (`LOUVORJA_DIR_DADOS` ou a padrão), antes de o `fIniciando` existir. | `ArquivoTema`, `GravaTema` |
| `GravaTema` | P | Grava a escolha. | `fmMenu.CbTemaChange` |
| `KvantumDisponivel` | P | O plugin de estilo "kvantum" está instalado no Qt. | `fmMenu.CriaOpcaoTema`, `fmMenu.CbTemaChange`, `AplicaKvantum` |
| `LeTemaSalvo` | P | Tema gravado (padrão se não houver). | `fmMenu.CriaOpcaoTema`, `fmMenu.CbTemaChange`, `AplicaTemaInicial` |

#### uContraste

Garante texto legível sobre o fundo (fórmula WCAG). Preserva as cores escolhidas pelo usuário e o vermelho da busca sem resultado.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `AjustaSinalMarcado` | P | Só no tema do sistema (Qt6): quando a cor do sinal de marcado (papel `Text` da paleta) não contrasta com a página, uma folha de estilo com a cor da fonte (tema do sistema escuro com aparência clara: o sinal sumia). | `PercorreControles` |
| `AjustaFonte` | P | Troca uma fonte ilegível sobre o fundo por preto ou branco; a legível fica como está. | `AjustaGrade` |
| `AjustaGrade` | P | Contraste nas grades: fonte das linhas, do título e de cada coluna (a cor fixa do "Nº" dos Hinários ficava preta nos temas escuros). | `PercorreControles` |
| `AjustaCorTexto` | P | Com contraste insuficiente, troca o texto por preto ou branco (o que contrastar mais). | `PercorreControles` |
| `ConteudoDoUsuario` | P | Preserva as cores escolhidas pelo usuário (rótulos `lmd*` e `RichEdit*`). | `PercorreControles` |
| `CorTexto` | P | Cor da fonte do controle. | `AjustaCorTexto` |
| `FundoReal` | P | Cor que fica atrás do controle (a do pai, nos controles transparentes). | `AjustaCorTexto` |
| `GarantirContrasteForm` | P | Corrige o contraste de um form inteiro. | `fmMenu.TimerContrasteTick`, `fmMenu.TelaAtivaMudou`, `fmMenu.FormCreate` |
| `Linear` | P | Componente de cor linearizado (fórmula WCAG). | `Luminancia` |
| `Luminancia` | P | Luminância relativa de uma cor. | `RazaoContraste` |
| `PercorreControles` | P | Aplica `AjustaCorTexto` (e `AjustaSinalMarcado` nas caixas de marcar e de opção, `AjustaGrade` nas grades) em todos os filhos, recursivamente. | `GarantirContrasteForm` |
| `RazaoContraste` | P | Razão de contraste (1 a 21). | `AjustaCorTexto`, `uControlesDelphi.Cores` |
| `SinalBuscaVazia` | P | Preserva o vermelho de "nada encontrado" nos campos de busca, que a correção de contraste trocaria. | `ConteudoDoUsuario` |

#### uCamposEstilo

Ajusta combos, campos numéricos e barras de progresso ao layout do Delphi em qualquer estilo do Qt. Só age onde o estilo passa da medida do layout.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `BarrasDeProgressoVerdes` | P | Percorre os controles e pinta, ou agenda, cada barra de progresso. | `fmIniciando.AppCreateForm`, `fmMenu.FormCreate`, `Mostrou`, `uProgressoLongo.cria` |
| `CombosNaAlturaDoEstilo` | P | Aplica essa altura aos combos, que no `.lfm` têm a do Windows e cortavam o texto. | `fmIniciando.AppCreateForm`, `fmMenu.FormCreate`, `fmMenu.identifica_monitores` |
| `JaTemGancho` | P | Evita instalar o gancho duas vezes no mesmo pai. | `RegistraGancho` |
| `LiberaGanchosVerdes` | P | Libera os ganchos no fim do programa. | `(inicialização da unit)` |
| `MedeEstilo` | P | Mede uma vez, num formulário oculto, a altura que o estilo pede para combo e campo. | `CombosNaAlturaDoEstilo` |
| `PainelCresceComFilhos` | P | Liga esse ajuste a um painel. | `fmItensAgendados.FormShow`, `fmLiturgia.FormCreate`, `fmMenu.CriaOpcaoTema` |
| `PintaBarraVerde` | P | Pinta de verde (#00B213) a barra de progresso, como no skin do Delphi. | `BarrasDeProgressoVerdes` |
| `RegistraGancho` | P | Guarda a barra que ainda não tem widget para pintar ao ser mostrada. | `BarrasDeProgressoVerdes` |
| `SpinsNaLarguraDoLayout` | P | Retira a largura mínima do Qt nos campos numéricos, que passavam do layout. | `fmMenu.TelaAtivaMudou`, `fmMenu.OrganizaLinhasAsync`, `fmMenu.SelecionaAppMenuItem`, `fmMenu.btFormatClick` |
| `TCrescePainel.FilhoResize` | P | Cresce o painel quando um filho passa da altura. | `PainelCresceComFilhos` |
| `TGanchoVerde.Mostrou` | P | Aplica o verde quando a página ou janela aparece. | `RegistraGancho` |

#### uControlesDelphi

Peças do ribbon: faixa de abas, grupos sem moldura, botões lisos e separadores. Declara classes com o mesmo nome das do LCL. Por isso deve ser a última unit da `uses` do formulário.

Classes: `TGroupBox` (de `StdCtrls.TGroupBox`), `TRadioGroup` (de `ExtCtrls.TRadioGroup`), `TCheckGroup` (de `ExtCtrls.TCheckGroup`), `TPageControl` (de `ComCtrls.TPageControl`), `TSpeedButton` (de `Buttons.TSpeedButton`), `TButton` (de `StdCtrls.TButton`), `TSeparador` (de `TGraphicControl`), `TfmFaixaAbas` (de `TGraphicControl`), `TfmAbasPagina` (de `TGraphicControl`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `AlargaGrupoPeloTexto` | P | Alarga o grupo quando o rótulo não cabe. | `RotulosDosGrupos` |
| `CorDe` | P | Cor real do controle, subindo pelos pais. | `Pinta`, `PaintWindow`, `PaintBackground`, `Paint` |
| `CorDivisoria` | P | Cor da linha entre grupos, derivada do fundo. | `Pinta`, `PaintWindow`, `Paint` |
| `CorRotulosGrupos` | P | Recolore os rótulos dos grupos na troca de tema. | `fmEditorSlides.FormCreate`, `fmMenu.AplicaTemaJanela` |
| `CorSobAAba` | P | Cor do que encosta na aba ativa (painel, lista, título de grade), para a aba continuar no conteúdo. | `TfmAbasPagina.Paint`, `fmMenu.AbaConteudoPaint`, `fmMenu.PainelDaJuncaoPaint` |
| `LinhaRibbon` | P | Linha de acabamento sob o ribbon. | `fmEditorSlides.FormCreate`, `fmMenu.CriaAbasRibbon` |
| `Percorre` | P | Aplica a aparência a cada controle, em profundidade. | `RibbonDelphi` |
| `Ret` | P | Preenche um retângulo com a cor dada. | `Pinta` |
| `RibbonDelphi` | P | Aplica a um ribbon inteiro a aparência do Delphi: grupos sem moldura, botões planos e rótulos embaixo. | `fmEditorSlides.FormCreate`, `fmMenu.CriaAbasRibbon` |
| `RotulosDosGrupos` | P | Passa o título dos grupos para um rótulo embaixo, como no ribbon do Delphi. | `fmEditorSlides.FormCreate`, `fmMenu.FormCreate`, `fmMenu.PaginaMenuAtiva` |
| `SeparadorAntes` | P | Cria a linha vertical antes de um controle. | `fmMenu.CriaAbasRibbon`, `Percorre` |
| `TButton.AplicaIcone` | P | Põe no botão o ícone da lista de imagens; o `TButton` do LCL não tem `Images`. | `InitializeWnd`, `Loaded` |
| `TButton.Create` | P | Prepara o botão com suporte a ícone de lista. | `fmCopiaLiturgiaDia.CreateDialog`, `fmMenu.fExibeColetaneasPerso`, `uAtualizaYtDlp.CriaPara`, `uRibbonRolagem.Cria` |
| `TButton.InitializeWnd` | P | Reaplica o ajuste quando o LCL recria o widget. | LCL/FPC (redefinição de método herdado) |
| `TButton.Loaded` | P | Aplica o ícone depois da carga do formulário. | LCL/FPC (redefinição de método herdado) |
| `TButton.Notification` | P | Esquece a lista de imagens quando ela é destruída. | LCL/FPC (redefinição de método herdado) |
| `TCheckGroup.Destroy` | P | Libera a pintura própria do grupo. | LCL/FPC (redefinição de método herdado) |
| `TCheckGroup.DestroyWnd` | P | Desliga o filtro antes de o widget ser destruído. | LCL/FPC (redefinição de método herdado) |
| `TCheckGroup.InitializeWnd` | P | Reaplica o ajuste quando o LCL recria o widget. | LCL/FPC (redefinição de método herdado) |
| `TCheckGroup.SemMoldura` | P | Tira a moldura do grupo e liga a pintura própria. | `Percorre` |
| `TfmAbasPagina.AbaEm` | P | Aba sob o mouse. | `MouseDown`, `MouseMove` |
| `TfmAbasPagina.Liga` | P | Esconde as abas nativas, tira a borda das listas do topo e põe a faixa acima das páginas. | `fmMenu.FormCreate` |
| `TfmAbasPagina.MouseDown` | P | Troca de página. | LCL/FPC (redefinição de método herdado) |
| `TfmAbasPagina.MouseLeave` | P | Tira o realce. | LCL/FPC (redefinição de método herdado) |
| `TfmAbasPagina.MouseMove` | P | Realce da aba sob o mouse. | LCL/FPC (redefinição de método herdado) |
| `TfmAbasPagina.Mudou` | P | Repinta a faixa quando a página muda. | `Liga` |
| `TfmAbasPagina.Organiza` | P | Calcula as abas em fileiras, com a da ativa embaixo; com mais de uma fileira, cada uma se estica até a largura toda (como no Windows e no Delphi); só refaz se a largura ou a aba mudou. | `Resize`, `Paint` |
| `TfmAbasPagina.Paint` | P | Desenha as abas, com a ativa aberta para a página; ícone e texto centralizados na aba. | LCL/FPC (redefinição de método herdado) |
| `TfmAbasPagina.Resize` | P | Refaz as fileiras na largura nova. | LCL/FPC (redefinição de método herdado) |
| `TfmFaixaAbas.AbaEm` | P | Página sob o mouse. | `MouseDown`, `MouseMove` |
| `TfmFaixaAbas.Cores` | P | Cores da faixa de abas, com contraste mínimo na aba ativa. | `fmEditorSlides.FormCreate`, `fmMenu.AplicaTemaJanela` |
| `TfmFaixaAbas.Create` | P | Cria a faixa de abas do ribbon. | `fmEditorSlides.FormCreate`, `fmMenu.CriaAbasRibbon` |
| `TfmFaixaAbas.Liga` | P | Associa a faixa ao controle de páginas. | `fmEditorSlides.FormCreate`, `fmMenu.CriaAbasRibbon` |
| `TfmFaixaAbas.Mostra` | P | Diz se a página aparece na faixa. | `AbaEm`, `Paint` |
| `TfmFaixaAbas.MouseDown` | P | Troca de página na faixa de abas. | LCL/FPC (redefinição de método herdado) |
| `TfmFaixaAbas.MouseLeave` | P | Tira o realce. | LCL/FPC (redefinição de método herdado) |
| `TfmFaixaAbas.MouseMove` | P | Realce da aba sob o mouse. | LCL/FPC (redefinição de método herdado) |
| `TfmFaixaAbas.Mudou` | P | Repinta a faixa quando a página muda. | `Liga` |
| `TfmFaixaAbas.Paint` | P | Desenha as abas como no skin do Delphi. | LCL/FPC (redefinição de método herdado) |
| `TfmFaixaAbas.PreparaFonte` | P | Fonte da faixa de abas. | `AbaEm`, `Paint` |
| `TGroupBox.Destroy` | P | Libera a pintura própria do grupo. | LCL/FPC (redefinição de método herdado) |
| `TGroupBox.DestroyWnd` | P | Desliga o filtro antes de o widget ser destruído. | LCL/FPC (redefinição de método herdado) |
| `TGroupBox.InitializeWnd` | P | Reaplica o ajuste quando o LCL recria o widget. | LCL/FPC (redefinição de método herdado) |
| `TGroupBox.PaintWindow` | P | Redesenha a divisória nos temas cuja área de botões a cobre. | LCL/FPC (redefinição de método herdado) |
| `TGroupBox.SemMoldura` | P | Tira a moldura do grupo e liga a pintura própria. | `Percorre` |
| `TPageControl.GetClientRect` | P | Área útil inteira quando as abas não têm quadro. | LCL/FPC (redefinição de método herdado) |
| `TPageControl.InitializeWnd` | P | Reaplica o ajuste quando o LCL recria o widget. | LCL/FPC (redefinição de método herdado) |
| `TPinturaGrupo.Create` | P | Liga a pintura própria a um grupo do ribbon. | `SemMoldura` |
| `TPinturaGrupo.Desliga` | P | Solta o filtro de eventos do Qt. | `Destroy`, `Liga`, `DestroyWnd` |
| `TPinturaGrupo.Destroy` | P | Desliga o filtro do Qt. | LCL/FPC (redefinição de método herdado) |
| `TPinturaGrupo.Filtro` | P | Intercepta a pintura do grupo e desenha sem a moldura do estilo. | `Liga` |
| `TPinturaGrupo.Liga` | P | Instala no widget o filtro que pinta no lugar do estilo. | `Create`, `InitializeWnd` |
| `TPinturaGrupo.Pinta` | P | Pinta o fundo e a divisória do grupo. | `Filtro` |
| `TRadioGroup.Destroy` | P | Libera a pintura própria do grupo. | LCL/FPC (redefinição de método herdado) |
| `TRadioGroup.DestroyWnd` | P | Desliga o filtro antes de o widget ser destruído. | LCL/FPC (redefinição de método herdado) |
| `TRadioGroup.InitializeWnd` | P | Reaplica o ajuste quando o LCL recria o widget. | LCL/FPC (redefinição de método herdado) |
| `TRadioGroup.SemMoldura` | P | Tira a moldura do grupo e liga a pintura própria. | `Percorre`, `fmMenu.CriaAbasConteudo` (opções dos Hinários) |
| `TSeparador.Paint` | P | Desenha a linha divisória do ribbon. | LCL/FPC (redefinição de método herdado) |
| `TSpeedButton.DrawGlyph` | P | Mantém o ícone colorido quando o botão está desabilitado. | LCL/FPC (redefinição de método herdado) |
| `TSpeedButton.Paint` | P | Desenha o botão liso, apagado quando desabilitado. | LCL/FPC (redefinição de método herdado) |
| `TSpeedButton.PaintBackground` | P | Fundo plano dos botões, com realce do mouse e de pressionado. | LCL/FPC (redefinição de método herdado) |

#### uPainelFormatar

Painéis "Formatar..." e os painéis Livros, Capítulos, Versículos e Histórico da Bíblia (o `TbsSkinExPanel` do Delphi) com faixa de título, contorno e "x", e as misturas de cor usadas no ribbon. As cores derivam do fundo, para valerem nos temas escuros.

Classes: `TfmPainelFormatar` (de `TPanel`), `TfmGrupoFormatar` (de `TPanel`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `AjustaCamposFormatar` | P | Altura dos campos e grupos dos painéis conforme o estilo. | `fmMenu.AjustaPaineisFormatar` |
| `CorContorno` | P | Cor do contorno, derivada do fundo. | `fmMenu.PintaBarra`, `DesenhaCaixa` |
| `CorFaixa` | P | Cor da faixa de título, derivada do fundo. | `DesenhaCaixa`, `Paint` |
| `CorFundo` | P | Fundo do controle já resolvido. | `fmEditorSlides.carregaSlide`, `fmEditorSlides.corFundoChangeColor`, `Paint` |
| `CorTextoSobre` | P | Preto ou branco conforme o fundo. | `fmEditorSlides.FormCreate`, `fmMenu.Seta`, `fmMenu.PintaBarra`, `fmMenu.AplicaTemaJanela` e mais 6 |
| `DesenhaCaixa` | P | Faixa de título e contorno dos painéis. | `Paint` |
| `IconeCampoArquivo` | P | Ícone do botão dos campos de arquivo. | `fmMenu.AjustaPaineisFormatar`, `Percorre` |
| `IconesPosicaoImagem` | P | Ícones no combo de posição da imagem. | `fmEditorSlides.bsRibbonPage4Show`, `fmMenu.btFormatClick` |
| `MedeCampo` | P | Altura de campo do estilo, medida uma vez. | `AjustaCamposFormatar` |
| `MisturaCor` | P | Mistura duas cores por porcentagem. | `fmEditorSlides.FormCreate`, `uControlesDelphi.CorDivisoria`, `uControlesDelphi.PaintBackground`, `uControlesDelphi.Paint` e mais 4 |
| `Percorre` | P | Ajuste em profundidade dos campos do painel. | `AjustaCamposFormatar` |
| `TfmGrupoFormatar.AdjustClientRect` | P | Reserva o espaço do título do grupo. | LCL/FPC (redefinição de método herdado) |
| `TfmGrupoFormatar.Paint` | P | Desenha o título e o contorno do grupo. | LCL/FPC (redefinição de método herdado) |
| `TfmGrupoFormatar.Topo` | P | Espaço do separador superior. | `AdjustClientRect` |
| `TfmPainelFormatar.AdjustClientRect` | P | Reserva o espaço da faixa de título do painel. | LCL/FPC (redefinição de método herdado) |
| `TfmPainelFormatar.AreaX` | P | Retângulo do botão fechar. | `RealcaX`, `Paint`, `MouseMove`, `MouseUp` |
| `TfmPainelFormatar.MouseLeave` | P | Tira o realce do "x". | LCL/FPC (redefinição de método herdado) |
| `TfmPainelFormatar.MouseMove` | P | Realça o "x", quando há `OnFechar`. | LCL/FPC (redefinição de método herdado) |
| `TfmPainelFormatar.MouseUp` | P | Fecha o painel ao soltar sobre o "x". | LCL/FPC (redefinição de método herdado) |
| `TfmPainelFormatar.Paint` | P | Desenha faixa, título, contorno e botão fechar (só com `OnFechar`: Livros, Capítulos e Versículos não têm "x"). | LCL/FPC (redefinição de método herdado) |
| `TfmPainelFormatar.RealcaX` | P | Realça o "x", repintando só a área dele. | `MouseMove`, `MouseLeave`, `MouseUp` |

#### uRibbonRolagem

Setas para rolar o ribbon quando os grupos não cabem. Depois de mudar a largura de um grupo, chame `RibbonRolagemAtualiza`.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `Atualiza` | P | Reposiciona os grupos e mostra as setas só quando não cabem. | `SetaClick`, `PaginaResize`, `PCResize`, `PaginaShow` e mais 2 |
| `Cria` | P | Recolhe os grupos da página e cria as setas. | `RibbonRolagemInstala` |
| `Destroy` | P | Libera a lista de grupos; as setas pertencem à página. | LCL/FPC (redefinição de método herdado) |
| `Grupo` | P | Grupo da lista pela posição. | `Cria`, `Atualiza` |
| `LiberaRolagens` | P | Libera os objetos no fim do programa. | `(inicialização da unit)` |
| `PaginaResize` | P | Chama o evento original da página e recalcula a rolagem. | `Cria` |
| `PaginaShow` | P | Chama o evento original e recalcula ao mostrar a página. | `Cria` |
| `PCResize` | P | Chama o evento original do controle de páginas e recalcula a rolagem. | `Cria` |
| `RibbonRolagemAtualiza` | P | Atualiza depois de mudança de tema ou de grupos. | `fmMenu.FormCreate`, `fmMenu.AjustaLarguraVersao` |
| `RibbonRolagemInstala` | P | Instala a rolagem em todas as páginas do ribbon. | `fmEditorSlides.FormCreate`, `fmMenu.CriaAbasRibbon` |
| `SetaClick` | P | Rola o ribbon para um lado. | `Cria` |

#### uGradeDelphi

Refaz o layout do `TGridPanel` do Delphi, que o LCL não tem. Recalcula a cada `OnResize`, com a especificação copiada do `.dfm`.

Classes: `TGradeDelphi` (de `TComponent`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `AplicaGradeDelphi` | P | Lê a especificação, cria um `TGradeDelphi` (dono: o painel), liga o `OnResize` e organiza. | `fmMenu.Duas`, `fmMenu.AjustaPaineisFormatar`, `fmMenu.AplicaGradesDelphi` |
| `LeFaixas` | P | Converte `p50,a19,...` em faixas. | `AplicaGradeDelphi` |
| `Tamanhos` | P | Tamanho em pixels de cada faixa, como o `TGridPanel`: absolutas primeiro, o resto entre as porcentagens, a última com o arredondamento. | `Organiza` |
| `TGradeDelphi.Notification` | P | Apaga a referência de um controle liberado (`FreeNotification`). | LCL/FPC (redefinição de método herdado) |
| `TGradeDelphi.Organiza` | P | Posiciona cada controle na célula (com mesclagem). Se o Qt impõe altura mínima (combo, spin) ou o rótulo é *autosize*, centraliza na vertical. Ignora painel em destruição ou sem tamanho. | `AplicaGradeDelphi`, `PainelResize` |
| `TGradeDelphi.PainelResize` | P | Reorganiza quando o painel muda de tamanho. | `AplicaGradeDelphi` |

#### dbcardgrid

`TDBCardGrid`: grade de cartões ligada a dataset, no lugar do `TDBCtrlGrid`. Desenha só os cartões visíveis a partir de um painel modelo.

Classes: `TLabelAcesso` (de `TCustomLabel`), `TCardDataLink` (de `TDataLink`), `TDBCardGrid` (de `TCustomControl`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `AtualizaScroll` | P | Sincroniza a barra com o total de linhas. | `SetColCount`, `SetRowCount`, `SetVScrollBar`, `DataChanged` e mais 4 |
| `BarraScroll` | P | Arraste da barra (setas, pista, polegar). | `SetVScrollBar` |
| `CelulaAltura` | P | Altura da célula, pela divisão em linhas ou pela altura do cartão. | `Paint`, `MouseDown` |
| `CelulaLargura` | P | Largura da célula, pela divisão em colunas ou pela largura do cartão. | `Paint`, `MouseDown` |
| `ColCountEfetivo` | P | Colunas em uso: o valor fixo ou quantas cabem pela largura do cartão. | `ColunasVisiveis`, `fmMenu.completaColunasGrade` |
| `ColunasVisiveis` | P | Colunas visíveis na área atual. | `AtualizaScroll`, `GarantirVisivel`, `ScrollBy`, `Paint` e mais 2 |
| `Create` | P | Cria a grade sem `csClickEvents`, porque o `OnClick` disparava duas vezes por clique. | LCL/FPC (redefinição de método herdado) |
| `DataChanged` | P | Reage a mudanças do dataset, ignorando as provocadas pela própria pintura (evita volta ao topo e laço de repintura). | `DataSetChanged`, `DataSetScrolled`, `LayoutChanged` |
| `DataSetAtivo` | P | Dataset ligado e aberto. | `BarraScroll`, `AtualizaScroll`, `GarantirVisivel`, `DataChanged` e mais 5 |
| `DesenhaMoldurasVazias` | P | Molduras das células sem registros (com `MoldurasSemDados`), como o `TDBCtrlGrid` do Delphi na Busca Bíblica antes da primeira busca. | `Paint` |
| `DesenhaControle` | P | Desenha um rótulo, imagem ou forma do modelo com os dados do registro. | `DesenhaModelo`, `DesenhaPainelInterno` |
| `DesenhaModelo` | P | Posiciona os filhos pelo `Align` dentro do cartão, como o `TDBCtrlGrid`. | `Paint`, `MouseDown` |
| `DesenhaPainelInterno` | P | Painel dentro do modelo (no Delphi, `TGridPanel` com colunas em porcentagem). | `DesenhaModelo` |
| `Destroy` | P | Libera o elo de dados. | LCL/FPC (redefinição de método herdado) |
| `DoMouseWheel` | P | Rola a grade; quando ela não rola mais, passa a roda para a área de fora. | LCL/FPC (redefinição de método herdado) |
| `GarantirVisivel` | P | Rola até o registro atual. | `DataChanged`, `MoverPara` |
| `GetDataSource` | P | Origem de dados ligada à grade. | propriedade `DataSource` |
| `KeyDown` | P | Navega pelos registros com setas, PageUp e PageDown. | LCL/FPC (redefinição de método herdado) |
| `LinhasVisiveis` | P | Linhas visíveis na área atual. | `BarraScroll`, `AtualizaScroll`, `GarantirVisivel`, `ScrollBy` e mais 3 |
| `Loaded` | P | Esconde o painel-modelo (só a grade desenha). | LCL/FPC (redefinição de método herdado) |
| `MouseDown` | P | Seleciona o cartão clicado e dispara o clique do controle que está sob o mouse dentro dele. | LCL/FPC (redefinição de método herdado) |
| `MoverPara` | P | Posiciona o dataset no registro. | `KeyDown` |
| `Paint` | P | Percorre as células visíveis: moldura cinza em todas (cheias ou vazias, como o `TDBCtrlGrid` do Delphi) e o cartão de cada registro; chama `OnPaintPanel`. Devolve o registro original ainda com `FPintando` ligado (depois dele, o aviso de dados pedia nova pintura e a grade se repintava sem parar). | LCL/FPC (redefinição de método herdado) |
| `QuebraLinhas` | P | Quebra por palavras pela largura medida. | `DesenhaControle` |
| `Resize` | P | Recalcula a barra. | LCL/FPC (redefinição de método herdado) |
| `RodaParaOPai` | P | Roda do mouse sobre grade que não rola: move a barra da área rolável acima, para a página não travar com o mouse sobre os cartões. | `DoMouseWheel` |
| `RowCountEfetivo` | P | Linhas em uso: o valor fixo ou quantas cabem pela altura do cartão. | `LinhasVisiveis` |
| `ScrollBy` | P | Rola por linhas. | `DoMouseWheel`, `fmIniciando.Arranca`, `fmMenu.carregaBiblia`, `fmMenu.dblBibVersao2Change` |
| `SetColCount` | P | Número fixo de colunas; 0 deixa a largura do cartão decidir. | propriedade `ColCount` |
| `SetDataSource` | P | Troca a origem de dados da grade. | propriedade `DataSource` |
| `SetPanelHeight` | P | Altura do cartão (mínimo 1), como no `TDBCtrlGrid`. | propriedade `PanelHeight` |
| `SetPanelWidth` | P | Largura do cartão (mínimo 1), como no `TDBCtrlGrid`. | propriedade `PanelWidth` |
| `SetRowCount` | P | Número fixo de linhas; 0 deixa a altura do cartão decidir. | propriedade `RowCount` |
| `SetVScrollBar` | P | Liga uma barra externa só como indicador. Sem `OnChange`, porque os eventos atrasados do Qt faziam a lista voltar ao topo. | propriedade `VScrollBar` |
| `TCardDataLink.ActiveChanged` | P | Avisa a grade que o dataset foi aberto ou fechado (Doxologia: troca de categoria fecha e reabre a consulta). | LCL/FPC (redefinição de método herdado) |
| `TCardDataLink.Create` | P | Liga o elo de dados à grade que ele avisa. | `Create` |
| `TCardDataLink.DataSetChanged` | P | Avisa a grade que os dados mudaram. | LCL/FPC (redefinição de método herdado) |
| `TCardDataLink.DataSetScrolled` | P | Avisa a grade que o registro corrente mudou. | LCL/FPC (redefinição de método herdado) |
| `TCardDataLink.LayoutChanged` | P | Avisa a grade que a estrutura do dataset mudou. | LCL/FPC (redefinição de método herdado) |
| `Template` | P | O painel-modelo. | `Paint`, `MouseDown` |
| `TLabelAcesso.AlinhamentoTexto` | P | Expõe o alinhamento do rótulo, que é protegido no `TCustomLabel`. | `DesenhaControle` |
| `TLabelAcesso.LayoutTexto` | P | Expõe a posição vertical do texto do rótulo. | `DesenhaControle` |
| `TLabelAcesso.QuebraTexto` | P | Expõe a quebra de linha do rótulo. | `DesenhaControle` |
| `TLabelAcesso.Transparente` | P | Expõe a transparência do rótulo. | `DesenhaControle` |

#### uAreaUtil

Área útil de cada monitor, painéis do X11 e nome da saída de vídeo. Lê `_NET_WM_STRUT` pela `libX11`, carregada em tempo de execução.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `AreaUtilDoMonitor` | P | Área útil do monitor (sem painéis); se a reserva for absurda, usa a do Qt. | `fmMenu.PreparaOperador`, `fmMenu.AplicaMaximizeFrameless`, `fmMenu.GaranteMaximizada`, `fmMenu.GaranteJanelaVisivel` e mais 1 |
| `AtualizaListaMonitores` | P | Refaz `Screen.Monitors` quando o Qt tem outro número de telas (monitor ligado ou desligado). | `fmMenu.lista_monitores`, `fmMenu.sTabSheet15Show`, `fmMenu.MonitorExiste`, `fmMenu.monitores` e mais 1 |
| `CarregaX11` | P | Carrega a `libX11.so.6` dinamicamente (sem dependência fixa). | `DescontaPaineisX11` |
| `Cruza` | P | Dois retângulos se cruzam. | `DescontaPaineisX11` |
| `DescontaPaineisX11` | P | Desconta da área os painéis (`_NET_WM_STRUT(_PARTIAL)`) que cobrem aquele monitor. | `AreaUtilDoMonitor` |
| `EscalaDoMonitor` | P | Fator de escala (DPI) da tela no Qt. | `AreaUtilDoMonitor` |
| `IgnoraErroX` | P | Ignora erros do X (janela fechada entre a lista e a leitura). | `DescontaPaineisX11` |
| `LePropriedade` | P | Lê uma propriedade de inteiros de 32 bits de uma janela. | `DescontaPaineisX11` |
| `MonitorDoRetangulo` | P | Monitor com a maior interseção com o retângulo. | `fmMenu.AplicaMaximizeFrameless` |
| `NomeSaidaDoMonitor` | P | Nome da saída (`HDMI-1`...) da tela que contém o retângulo, para o `--screen-name` do `mpv`. | `fmVideoOn.IniciaMpv` |

### Músicas e projeção

#### fmMusica

Janela de projeção da música: slides, áudio, sincronia e tela cheia. Quebra e tamanho da letra seguem a regra do VCL. Só uma projeção toca por vez.

Classes: `TfMusica` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `acaoAlbum` | D | Passa à música anterior ou seguinte do álbum, liberando o áudio atual; mantém `inicio`, para o `tmrTempo` seguir avançando os slides. | `acaoSlide`, `tmrTempoTimer` |
| `acaoArquivo` | D | Passa à apresentação anterior ou seguinte da fila, pulando as inválidas; mantém `inicio`, como `acaoAlbum`. | `acaoSlide`, `tmrTempoTimer` |
| `acaoSlide` | D | Navega pelos slides; no começo ou no fim passa para outra música do álbum ou da fila. | `fmIniciando.Arranca`, `fmMenu.FormKeyUp`, `btProxGravaClick`, `carregaMusica` e mais 6 |
| `AjustaRotuloQuebrado` | P | Aplica a quebra ao rótulo e acerta largura e altura. | `fmMenu.ajustaTexto`, `ajustaTexto` |
| `ajustaTexto` | D | Dimensiona a letra na projeção, no operador e no retorno. | `fmMenu.abreLetraMusicaInterno`, `fmMenu.abreLetraMusicaAlbum`, `FormResize`, `slide` e mais 1 |
| `atualizaTemposEditor` | P | Recarrega a lista de tempos mantendo a posição. | `btGravaRClick`, `btGravaAClick` |
| `BaseAlturaTexto` | P | Altura usada para calcular o tamanho da letra. | `ajustaTexto` |
| `btGravaAClick` | D | Modo desenvolvedor: grava o tempo atual no slide. | `fmMenu.FormKeyUp`; `btGravaA.OnClick` |
| `btGravaRClick` | D | Modo desenvolvedor: recua o tempo do slide e volta o áudio. | `fmMenu.FormKeyUp`; `btGravaR.OnClick` |
| `btProxGravaClick` | D | Modo desenvolvedor: grava o tempo e avança. | `fmMenu.FormKeyUp`; `btProxGrava.OnClick` |
| `btRefreshClick` | D | Modo desenvolvedor: recarrega os slides mantendo a posição. | `fmMenu.FormKeyUp`; `btRefresh.OnClick` |
| `Button1Click` | D | Repassa para `pauseplay`. | `Button1.OnClick` |
| `Button2Click` | D | Modo desenvolvedor: mostra os tempos. | `Button2.OnClick` |
| `Button3Click` | D | Modo desenvolvedor: mostra a grade de slides. | `Button3.OnClick` |
| `Button4Click` | D | Modo desenvolvedor: mostra o editor da letra. | `Button4.OnClick` |
| `caminhoArquivo` | P | Resolve `*` e as barras do Windows para o caminho local. | `caminhoAudio`, `slide` |
| `caminhoAudio` | D | Caminho completo do áudio da música aberta, com o `.mp3` antigo no lugar do `.opus` ausente. | `carregaMusica`, `verificaArquivosDaMusica` |
| `carregaAlbum` | D | Abre a lista do álbum e carrega a música inicial. | `FormActivate` |
| `CarregaFaixaLetra` | P | Faixa escura semitransparente atrás da letra. | `FormActivate` |
| `carregaImagem` | D | Carrega a imagem de fundo na projeção, no operador e no retorno. | `slide` |
| `carregaMusica` | D | Carrega slides e áudio, oferece baixar o que falta (uma pergunta só) e inicia a reprodução. | `acaoAlbum`, `acaoArquivo`, `carregaAlbum`, `FormActivate` |
| `carregaSlides` | D | Monta o dataset de slides a partir do banco ou de arquivo, com capa, número do hino e imagens. | `btRefreshClick`, `carregaMusica` |
| `carregaTempos` | D | Lê do banco o tempo de cada slide (cantado ou playback) e junta as imagens em falta, sem perguntar. | `carregaMusica` |
| `converteTempos` | D | Converte os tempos para a unidade do canal do BASS. | `carregaMusica` |
| `CreateParams` | D | Com a opção "mesma janela" desligada, cria a janela sem dona, para aparecer sozinha na barra de tarefas. | LCL/FPC (redefinição de método herdado) |
| `cursor` | D | Corpo vazio; mantido porque o evento ou a interface o exige. | `slide`, `tmrTempoTimer` |
| `dbGridDrawColumnCell` | D | Repassa para `fmIndex.DBGridDrawColumnCell(Sender, Rect, DataCol, Column, State)`. | `dbGrid.OnDrawColumnCell` |
| `defineFila` | D | Recebe uma cópia da fila de apresentações de uma pasta. | `fmMenu.abreSlidesPasta` |
| `Error` | D | Mensagem de erro do BASS com o código. | `carregaMusica` |
| `FormActivate` | D | Na primeira ativação inicia o BASS, carrega a música ou o álbum e mostra o primeiro slide. | `fmIniciando.Arranca`, `fmMenu.abreLetraMusicaInterno`, `fmMenu.abreLetraMusicaAlbum`; evento OnActivate |
| `FormClose` | D | Limpa a letra na transmissão, para o áudio e fecha operador e retorno; volta o foco à Lista de Músicas. | evento OnClose |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |
| `FormResize` | D | Reposiciona imagem e letra. | evento OnResize |
| `GetMonitor` | P | Monitor da projeção; propriedade, porque o nome colide com `TCustomForm.Monitor`. | propriedade `monitor` |
| `gravaTempoSlide` | P | Grava no banco o tempo do slide (modo de gravação). | `acaoSlide`, `btGravaRClick`, `btGravaAClick` |
| `irSlide` | D | Mostra o slide selecionado no dataset. | `fmMusicaOperador.DBGrid1CellClick` |
| `limpaSlides` | P | Esvazia a lista de slides em memória. | `carregaSlides` |
| `ParaAudio` | P | Para o áudio e libera o canal desta projeção, sem desligar o BASS. | `ParaOutrasProjecoes`, `FormClose` |
| `ParaOutrasProjecoes` | P | Para o áudio das outras projeções, para só uma música tocar. | `carregaMusica` |
| `pauseplay` | D | Pausa ou retoma o áudio e troca o ícone no operador. | `fmMenu.FormKeyUp`, `Button1Click`, `fmMusicaOperador.btPausePlayClick` |
| `QuebraTextoEmLinhas` | P | Quebra a letra em linhas, com a regra do VCL. | `AjustaRotuloQuebrado` |
| `ReajustaFundoOperador` | P | Fundo da Tela do Operador depois do redimensionamento. | `fmMenu.abreLetraMusicaInterno`, `fmMenu.abreLetraMusicaAlbum`, `fmMusicaOperador.FormResize` |
| `refresh` | D | Modo desenvolvedor: relê letra e tempos do banco. | `fmMenu.FormKeyUp`, `btRefreshClick` |
| `SetMonitor` | P | Guarda o monitor da projeção. | propriedade `monitor` |
| `slide` | D | Mostra o slide atual em todas as telas, na transmissão e na barra de tempo. | `acaoSlide`, `btRefreshClick`, `irSlide`, `refresh` |
| `slideInfo` | D | Faixa de informação do operador (playback, sem áudio…). | `carregaMusica`, `carregaSlides`, `FormActivate` |
| `tmrTempoTimer` | D | Acompanha o áudio e troca de slide no tempo certo; no fim avança ou fecha. | `tmrTempo.OnTimer` |
| `urlAudioBanco` | D | Lê o `URL_MUSICA` do primeiro slide (só a capa o tem) e devolve o cursor ao lugar. | `caminhoAudio`, `verificaArquivosDaMusica` |
| `verificaArquivosDaMusica` | D | Junta áudio e imagens em falta, pergunta uma vez e avisa uma vez do que não baixou. | `carregaMusica` |

#### fmMusicaOperador

Tela do Operador: lista de slides, tempo, volume e controles. Maximizada pela área útil do monitor.

Classes: `TfMusicaOperador` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `bsSkinSpeedButton1Click` | D | Repassa para `TfMusica(fMusica).acaoSlide('ant')`. | `fmIniciando.Arranca`; `bsSkinSpeedButton1.OnClick` |
| `bsSkinSpeedButton3Click` | D | Repassa para `TfMusica(fMusica).acaoSlide('prox')`. | `fmIniciando.Arranca`; `bsSkinSpeedButton3.OnClick` |
| `bsSkinSpeedButton4Click` | D | Repassa para `TfMusica(fMusica).acaoSlide('ult')`. | `fmIniciando.Arranca`; `bsSkinSpeedButton4.OnClick` |
| `bsSkinSpeedButton5Click` | D | Repassa para `TfMusica(fMusica).acaoSlide('pri')`. | `fmIniciando.Arranca`; `bsSkinSpeedButton5.OnClick` |
| `btPausePlayClick` | D | Pausa ou retoma a música. | `fmIniciando.Arranca`; `btPausePlay.OnClick` |
| `CreateParams` | D | Com a opção "mesma janela" desligada, cria a janela sem dona, para aparecer sozinha na barra de tarefas. | LCL/FPC (redefinição de método herdado) |
| `DBGrid1CellClick` | D | Vai ao slide clicado. | `fmIniciando.Arranca`; `DBGrid1.OnCellClick` |
| `DBGrid1DrawColumnCell` | D | Desenha a letra de cada slide com quebra de linha, destacando o atual. | `DBGrid1.OnDrawColumnCell` |
| `DBGrid1KeyDown` | D | Ignora as teclas na grade. | `DBGrid1.OnKeyDown`, `DBGrid1.OnKeyUp` |
| `DBGrid1KeyPress` | D | Impede a edição na grade. | `DBGrid1.OnKeyPress` |
| `FormActivate` | D | Troca as fontes ausentes e ajusta a grade. | evento OnActivate |
| `FormClose` | D | Confirma e fecha também os slides. | evento OnClose |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |
| `FormMouseWheelDown` | D | Repassa para `fmIndex.MouseWheel('Down', Sender, Shift, MousePos, Handled)`. | evento OnMouseWheelDown |
| `FormMouseWheelUp` | D | Repassa para `fmIndex.MouseWheel('Up', Sender, Shift, MousePos, Handled)`. | evento OnMouseWheelUp |
| `FormResize` | P | Coluna do texto na largura visível (sem rolagem horizontal). | evento OnResize |

#### fmMusicaRetorno

Tela de Retorno: letra atual e próxima para quem está no palco.

Classes: `TfMusicaRetorno` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `CreateParams` | D | Com a opção "mesma janela" desligada, cria a janela sem dona, para aparecer sozinha na barra de tarefas. | LCL/FPC (redefinição de método herdado) |
| `FormActivate` | D | Troca as fontes ausentes; com o retorno desligado, deixa a janela invisível. | evento OnActivate |
| `FormClose` | D | Confirma e fecha também os slides. | evento OnClose |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |

#### fmListaMusica

Lista das músicas de um álbum, com botões de slide, playback, áudio e letra. Os botões são desenhados num `TDBGrid`. A janela não usa `ShowModal` no Linux, para a projeção receber teclas.

Classes: `TfListaMusica` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `Add` | P | Acrescenta um botão à lista do item. | `BotoesDoItem` |
| `BotoesDoItem` | P | Define quais botões o item mostra: slide, playback, áudio e letra. | `TagNoX`, `DBCtrlGridDrawColumnCell` |
| `bsSkinSpeedButton6Click` | D | Reproduz todo o álbum, ou toda a pasta. | `bsSkinSpeedButton6.OnClick` |
| `btExp_MenuMusicasClick` | D | Repassa para `fmIndex.expandirArea(Sender)`. | `fmMenu.FormKeyUp`; `btExp_MenuMusicas.OnClick` |
| `btExp_MenuMusicasContextPopup` | P | Prepara o menu de escolha do monitor. | `btExp_MenuMusicas.OnContextPopup` |
| `CliqueItem` | P | Repassa a ação à rotina original, com o número do botão na `Tag`. | `DBCtrlGridCellClick` |
| `DBCtrlGridCellClick` | P | Executa o botão clicado. | `DBCtrlGrid.OnCellClick` |
| `DBCtrlGridDrawColumnCell` | P | Desenha o nome da música e os ícones de ação, no lugar dos controles do `TDBCtrlGrid`. | `DBCtrlGrid.OnDrawColumnCell` |
| `DBCtrlGridMouseDown` | P | Guarda a posição do clique. | `DBCtrlGrid.OnMouseDown` |
| `FormActivate` | D | Monta título, botões e lista do álbum ou da pasta na primeira vez, e atualiza a projeção do menu. A capa vem do álbum (`LISTA_COLETANEAS.IMAGEM`) ou, na coletânea personalizada, de `capaPerso`. | `fmIniciando.Arranca`, `fmMenu.MostraListaMusica`; evento OnActivate |
| `FormClose` | D | Sem ação, como no Delphi. | evento OnClose |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |
| `FormMouseWheelDown` | D | Repassa para `fmIndex.MouseWheel('Down', Sender, Shift, MousePos, Handled)`. | evento OnMouseWheelDown |
| `FormMouseWheelUp` | D | Repassa para `fmIndex.MouseWheel('Up', Sender, Shift, MousePos, Handled)`. | evento OnMouseWheelUp |
| `FormResize` | D | Uma coluna só, na largura da janela. | `FormActivate`; evento OnResize |
| `Icone` | P | Desenha um ícone da lista 24x24. | `DBCtrlGridDrawColumnCell` |
| `LarguraLinha` | P | Largura da linha da lista. | `TagNoX`, `DBCtrlGridDrawColumnCell`, `DBCtrlGridCellClick` |
| `TagNoX` | P | Descobre qual botão está sob o mouse. | `DBCtrlGridCellClick` |

#### fmBuscaMusica

Busca de Músicas usada para escolher a música de um item da liturgia.

Classes: `TfBuscaMusica` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `DBGrid1DblClick` | D | Devolve a música selecionada e fecha. | `FormKeyDown`, `txtBuscaKeyPress`, `DBGrid1KeyDown`; `DBGrid1.OnDblClick` |
| `DBGrid1DrawColumnCell` | D | Desenha os ícones de música da web e de playback. | `DBGrid1.OnDrawColumnCell` |
| `DBGrid1KeyDown` | P | Enter na lista escolhe a música. | `DBGrid1.OnKeyDown` |
| `dsBUSCADataChange` | P | Guarda o ID da música selecionada. | evento OnDataChange |
| `FormActivate` | D | Limpa a busca ao abrir. | evento OnActivate |
| `FormKeyDown` | P | Enter com um único resultado escolhe a música. | evento OnKeyDown |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |
| `FormResize` | D | Sem ação: a grade ajusta a coluna sozinha (`AutoFillColumns`). | evento OnResize |
| `txtBuscaChange` | D | Busca por número ou nome e seleciona o primeiro resultado; o foco continua no campo. | `FormActivate`; `txtBusca.OnChange` |
| `txtBuscaKeyDown` | D | Seta para baixo leva o foco à lista. No Delphi as setas navegam sem sair do campo (`930fe8a`). | `txtBusca.OnKeyDown` |
| `txtBuscaKeyPress` | D | Enter executa o resultado selecionado. | `txtBusca.OnKeyPress` |
| `txtBuscaKeyUp` | D | Repassa para `fmIndex.edtKeyUp(Sender, Key, Shift)`. | `txtBusca.OnKeyUp` |

#### fmLetra

Mostra a letra completa da música, com busca.

Classes: `TfLetra` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `abreLetra` | D | Mostra a letra e os álbuns da música selecionada; não recarrega a mesma. | `FormActivate`, `dbListaClick` |
| `btErroClick` | D | Abre o formulário de erros no navegador. | `btErro.OnClick` |
| `dbListaClick` | D | Mostra a letra da música clicada. | `dbLista.OnClick` |
| `FormActivate` | D | Abre a lista posicionada na música pedida. | `fmIniciando.Arranca`; evento OnActivate |
| `FormClose` | D | Limpa a busca. | evento OnClose |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |
| `tbSlideMClick` | D | Projeta a música escolhida; a `Tag` do botão diz se é cantada, playback ou sem áudio. | `tbSlideM.OnClick`, `tbSlideSM.OnClick` |
| `txtLocalizChange` | D | Repassa para `fmIndex.Localizar(txtLocaliz.Text, reLetra, True)`. | `abreLetra`, `fmMenu.abreLetra`; `txtLocaliz.OnChange` |

#### fmEditorSlides

Editor de apresentações `.slja`/`.lja`. Lê e grava no formato do Delphi (cp1252, caminhos com `\`).

Classes: `TfEditorSlides` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `AbreArquivo` | P | Abre um `.slja` ou `.lja` no formato do Delphi. | `btAbrirClick` |
| `acaoPauseplay` | D | Inicia ou pausa o áudio e troca os ícones. | `FormActivate`, `pauseplay` |
| `acaoSlide` | D | Navega entre slides ou grava o tempo e avança. | `btNovoSlideClick`, `bsSkinSpeedButton1Click`, `bsSkinSpeedButton3Click`, `bsSkinSpeedButton4Click` e mais 5 |
| `ajustaTexto` | D | Dimensiona letra e letra auxiliar na prévia, na proporção da tela. | `MostraTexto` |
| `brImportarClick` | D | Importa letra de um `.txt`. | `brImportar.OnClick` |
| `bsRibbonPage4Show` | P | Repassa para `IconesPosicaoImagem(bsRibbonPage4, DM.ico_16x16, 92)`. | `bsRibbonPage4.OnShow` |
| `bsSkinSpeedButton1Click` | D | Repassa para `acaoSlide('ant')`. | `bsSkinSpeedButton11.OnClick`, `bsSkinSpeedButton1.OnClick` |
| `bsSkinSpeedButton3Click` | D | Repassa para `acaoSlide('prox')`. | `bsSkinSpeedButton9.OnClick`, `bsSkinSpeedButton3.OnClick` |
| `bsSkinSpeedButton4Click` | D | Repassa para `acaoSlide('ult')`. | `bsSkinSpeedButton12.OnClick`, `bsSkinSpeedButton4.OnClick` |
| `bsSkinSpeedButton5Click` | D | Repassa para `acaoSlide('pri')`. | `bsSkinSpeedButton13.OnClick`, `bsSkinSpeedButton5.OnClick` |
| `bsSkinSpeedButton6Click` | D | Escolhe a imagem do slide. | `bsSkinSpeedButton6.OnClick` |
| `btAbrirClick` | D | Abre uma apresentação, oferecendo salvar a atual. | `fmMenu.FormKeyUp`; `btAbrir.OnClick` |
| `btAudioClick` | D | Escolhe o áudio da apresentação. | `btAudio.OnClick` |
| `btDivideSlideClick` | D | Divide o slide em um por linha da letra e renumera os seguintes. | `ImportaTexto`; `btDivideSlide.OnClick` |
| `btExcluiSlideClick` | D | Exclui o slide e renumera; o último é só esvaziado. | `btMesclaSlideClick`, `fmMenu.FormKeyUp`; `btExcluiSlide.OnClick` |
| `btGravaAClick` | D | Grava o tempo e avança para o próximo slide. | `fmMenu.FormKeyUp`; `btGravaA.OnClick` |
| `btGravaIClick` | D | Grava a posição atual do áudio como início do slide. | `btGravaI.OnClick` |
| `btGravaRClick` | D | Recua um pouco o tempo do slide e volta o áudio até ele. | `fmMenu.FormKeyUp`; `btGravaR.OnClick` |
| `btMesclaSlideClick` | D | Junta o slide com o próximo. | `btMesclaSlide.OnClick` |
| `btNovoClick` | D | Começa uma apresentação nova. | `FormActivate`, `fmMenu.FormKeyUp`; `btNovo.OnClick` |
| `btNovoSlideClick` | D | Insere um slide vazio ou duplicado e renumera os seguintes. | `ImportaTexto`, `fmMenu.FormKeyUp`; `btNovoSlide.OnClick`, `btDuplicaSlide.OnClick` |
| `btPausePlayClick` | D | Reproduz ou pausa, conferindo se há áudio. | `btPausePlay2.OnClick`, `btPausePlay.OnClick` |
| `btProjetaClick` | D | Projeta a apresentação aberta sem salvar, por um arquivo temporário. | `fmMenu.FormKeyUp`; `btProjeta.OnClick` |
| `btRemoveAudioClick` | D | Retira o áudio da apresentação. | `btRemoveAudio.OnClick` |
| `btRemoveGrClick` | D | Zera os tempos de todos os slides, com confirmação. | `btRemoveGr.OnClick` |
| `btRemoveImagemClick` | D | Repassa para `DefineImagem('')`. | `btRemoveImagem.OnClick` |
| `btRes0Click` | D | Muda a proporção da prévia (livre, 4:3 ou 16:9). | `FormResize`; `btRes0.OnClick`, `btRes43.OnClick` e mais 1 |
| `btSalvarClick` | D | Salva no arquivo aberto; sem `.slja` definido, chama "Salvar como". | `SalvarAntes`, `fmMenu.FormKeyUp`; `btSalvar.OnClick` |
| `btSalvarComoClick` | D | Salva em outro arquivo e volta ao anterior se a gravação falhar. | `btSalvarClick`; `btSalvarComo.OnClick` |
| `CaminhoLocal` | P | `*` = pasta do programa; aceita `\` dos arquivos do Windows. | `carregaMusica`, `carregaSlide` |
| `carregaImagem` | D | Carrega a imagem de fundo na prévia; imagem inválida fica vazia. | `carregaSlide` |
| `carregaMusica` | D | Abre o áudio no BASS para reprodução e gravação dos tempos. | `acaoPauseplay` |
| `carregaSlide` | D | Mostra o slide atual na prévia e nos campos. | `acaoSlide`, `replicaFormatacaoTexto`, `btRemoveAudioClick`, `DefineImagem` e mais 18 |
| `CDS2Text` | D | Grava o dataset no arquivo da apresentação. | `GravaArquivo` |
| `CopiaCamposGuardados` | P | Aplica a formatação guardada ao slide novo, mesclado ou dividido. | `btNovoSlideClick`, `btDivideSlideClick` |
| `CorDoCampo` | P | Cor do slide tolerante a valor inválido. | `carregaSlide` |
| `corFundoChangeColor` | D | Grava a cor de fundo do slide e atualiza a prévia. | `corFundo.OnChangeColor` |
| `corLetra_auxChangeColor` | D | Grava a cor da letra auxiliar e atualiza a prévia. | `corLetra_aux.OnChangeColor` |
| `corLetraChangeColor` | D | Grava a cor da letra e atualiza a prévia. | `corLetra.OnChangeColor` |
| `CreateParams` | D | Com a opção "mesma janela" desligada, cria a janela sem dona, para aparecer sozinha na barra de tarefas. | LCL/FPC (redefinição de método herdado) |
| `DBGrid1CellClick` | D | Vai ao slide clicado. | `DBGrid1.OnCellClick` |
| `DBGrid1DrawColumnCell` | D | Desenha número e letra do slide, destacando o atual. | `DBGrid1.OnDrawColumnCell` |
| `DBGrid1KeyDown` | D | Ignora as teclas na grade; a navegação é feita pelo formulário. | `DBGrid1.OnKeyDown`, `DBGrid1.OnKeyUp` |
| `DBGrid1KeyPress` | D | Impede a edição direta na grade. | `DBGrid1.OnKeyPress` |
| `dbGridDrawColumnCell` | D | Repassa para `fmIndex.DBGridDrawColumnCell(Sender, Rect, DataCol, Column, State)`. | `dbGrid.OnDrawColumnCell` |
| `DefineAudio` | P | Grava o áudio da música, que fica no primeiro slide. | `btAudioClick` |
| `DefineImagem` | P | Grava a imagem do slide atual e redesenha. | `bsSkinSpeedButton6Click`, `btRemoveImagemClick` |
| `Error` | D | Mensagem de erro do BASS com o código. | `carregaMusica` |
| `FormActivate` | D | Na primeira vez prepara a faixa, o áudio e uma apresentação nova. | `fmIniciando.Arranca`; evento OnActivate |
| `FormClose` | D | Oferece salvar, para o áudio e apaga os temporários. | evento OnClose |
| `FormCreate` | P | Monta a faixa de abas e o ribbon com a aparência do Delphi. | evento OnCreate |
| `FormDestroy` | P | Libera o áudio. | evento OnDestroy |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |
| `FormResize` | P | Reaplica a proporção escolhida (4:3 ou 16:9). | evento OnResize |
| `fundoTransparenteClick` | D | Liga o fundo atrás da letra. | `fundoTransparente.OnClick` |
| `GaugeFaixa` | P | Ajusta mínimo, máximo e valor juntos, porque o `TProgressBar` exige a ordem correta e o controle do skin não exigia. | `GaugeValor`, `GaugeMinimo`, `carregaSlide`, `tmrTempoTimer` |
| `GaugeMinimo` | P | Muda só o mínimo da barra. | `btGravaIClick`, `btGravaRClick`, `carregaSlide`, `tmrTempoTimer` |
| `GaugeValor` | P | Muda só o valor da barra, dentro da faixa. | `carregaSlide` |
| `geraTitulo` | D | Título da janela com o arquivo e o asterisco de alterado. | `AbreArquivo`, `btNovoClick`, `GravaArquivo`, `btSalvarClick` e mais 2 |
| `GravaArquivo` | P | Grava o `.slja` no formato do Delphi (cp1252, pastas `audio\` e `imagens\`). | `btSalvarClick`, `btSalvarComoClick` |
| `GuardaCampos` | P | Guarda a formatação do slide atual. | `btNovoSlideClick`, `btMesclaSlideClick`, `btDivideSlideClick` |
| `ImportaTexto` | P | Importa texto em slides. | `brImportarClick` |
| `LiberaAudio` | P | Para o canal e libera a amostra; **nunca** `BASS_Free`. | `carregaMusica`, `FormClose`, `FormDestroy`, `Text2CDS` |
| `LimpaExtracao` | P | Apaga só a pasta extraída do `.slja` anterior, dentro do `dir_temp`. | `FormClose`, `Text2CDS` |
| `MedeTexto` | P | Mede o texto do rótulo linha a linha, como o `AutoSize` do Delphi. | `ajustaTexto` |
| `modifica` | D | Marca a apresentação como alterada. | `acaoSlide`, `replicaFormatacaoTexto`, `btNovoSlideClick`, `btRemoveAudioClick` e mais 18 |
| `MostraTexto` | P | Mostra a letra e o fundo já posicionados. | `carregaSlide`, `FormResize`, `textoLetraAuxChange`, `textoLetraChange` |
| `pauseplay` | D | Alterna reprodução e pausa. | `btPausePlayClick`, `carregaSlide`, `FormClose`, `Text2CDS` e mais 2 |
| `posicaoFundoClick` | D | Grava a posição da imagem de fundo. | `posicaoFundo.OnChange` |
| `PosicionaSlide` | P | Leva o dataset ao slide em edição. | `acaoSlide`, `replicaFormatacaoTexto`, `btNovoSlideClick`, `ImportaTexto` e mais 20 |
| `replicaFormatacaoFundo` | D | Copia imagem, posição e cor de fundo para outros slides. | `bsSkinSpeedButton8.OnClick`, `bsSkinSpeedButton10.OnClick` e mais 1 |
| `replicaFormatacaoTexto` | D | Copia a formatação do texto para o próximo, os seguintes ou todos os slides. | `bsSkinSpeedButton18.OnClick`, `bsSkinSpeedButton23.OnClick` e mais 1 |
| `SalvarAntes` | P | Pergunta Sim/Não/Cancelar antes de trocar ou fechar. | `btAbrirClick`, `btNovoClick`, `FormClose` |
| `SlideAtual` | P | Número do slide em edição, limitado aos que existem. | `PosicionaSlide`, `replicaFormatacaoTexto`, `btMesclaSlideClick`, `btPausePlayClick` e mais 4 |
| `tamanhoLetra_auxChange` | D | Grava o tamanho da letra auxiliar. | `tamanhoLetra_aux.OnChange` |
| `tamanhoLetraChange` | D | Grava o tamanho da letra. | `tamanhoLetra.OnChange` |
| `TempoEmBytes` | P | Tempo `m:s`/`h:m:s` do slide em bytes, como o Delphi. | `carregaSlide`, `tmrTempoTimer` |
| `Text2CDS` | D | Carrega o arquivo no dataset, extraindo o `.slja`; sem arquivo, monta um modelo. | `AbreArquivo`, `btNovoClick` |
| `textoLetraAuxChange` | D | Grava a letra auxiliar e atualiza a prévia. | `textoLetraAux.OnChange` |
| `textoLetraChange` | D | Grava a letra do slide e atualiza a prévia. | `textoLetra.OnChange` |
| `tmrSlideCarregadoTimer` | D | Libera os eventos dos campos depois que o slide foi carregado. | evento OnTimer |
| `tmrTempoTimer` | D | Acompanha o áudio, move a barra e troca de slide nos tempos gravados. | evento OnTimer |

#### fmFavoritos

Ordenação da lista de favoritos.

Classes: `TfFavoritos` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |
| `Image1Click` | D | Remove o favorito da lista. | `Image1.OnClick` |
| `imgFavBtDownClick` | D | Desce o favorito uma posição. | `imgFavBtDown.OnClick` |
| `imgFavBtUpClick` | D | Sobe o favorito uma posição. | `imgFavBtUp.OnClick` |

#### fmIdentificaMonitores

Mostra o número de cada monitor.

Classes: `TfIdentificaMonitores` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `DoClose` | P | `caFree`: cada clique não acumula janelas (4 → 15 forms antes). | LCL/FPC (redefinição de método herdado) |
| `Timer1Timer` | D | Fecha a janela do número do monitor. | `Timer1.OnTimer` |

### Demais telas de projeção

#### fmMonitorBiblia

Projeção do versículo da Bíblia.

Classes: `TfMonitorBiblia` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `CreateParams` | D | Com a opção "mesma janela" desligada, cria a janela sem dona, para aparecer sozinha na barra de tarefas. | LCL/FPC (redefinição de método herdado) |
| `FormActivate` | D | Mostra no botão de projetar que a janela está aberta. | `fmIniciando.Arranca`; evento OnActivate |
| `FormClose` | D | Fecha com fade e volta o ícone do botão de projetar. | evento OnClose |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |

#### fmMonitorBibliaBusca

Projeção do resultado da Busca Bíblica.

Classes: `TfMonitorBibliaBusca` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `CreateParams` | D | Com a opção "mesma janela" desligada, cria a janela sem dona, para aparecer sozinha na barra de tarefas. | LCL/FPC (redefinição de método herdado) |
| `FormActivate` | D | Mostra no botão de projetar que a janela está aberta. | `fmIniciando.Arranca`; evento OnActivate |
| `FormClose` | D | Fecha com fade e volta o ícone do botão de projetar. | evento OnClose |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |

#### fmMonitorCronometro

Projeção do Cronômetro.

Classes: `TfMonitorCronometro` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `CreateParams` | D | Com a opção "mesma janela" desligada, cria a janela sem dona, para aparecer sozinha na barra de tarefas. | LCL/FPC (redefinição de método herdado) |
| `FormActivate` | D | Mostra no botão de projetar que a janela está aberta. | `fmIniciando.Arranca`; evento OnActivate |
| `FormClose` | D | Fecha com fade e volta o ícone do botão de projetar. | evento OnClose |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |

#### fmMonitorCronometroCulto

Projeção do Crono Culto: relógio e contagem.

Classes: `TfMonitorCronometroCulto` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `CreateParams` | D | Com a opção "mesma janela" desligada, cria a janela sem dona, para aparecer sozinha na barra de tarefas. | LCL/FPC (redefinição de método herdado) |
| `FormActivate` | D | Mostra no botão de projetar que a janela está aberta. | `fmIniciando.Arranca`; evento OnActivate |
| `FormClose` | D | Fecha com fade e volta o ícone do botão de projetar. | evento OnClose |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |
| `FormResize` | D | Divide a altura entre relógio e contagem. | evento OnResize |

#### fmMonitorMenuMusicas

Projeção da capa e da lista de músicas.

Classes: `TfMonitorMenuMusicas` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `CreateParams` | D | Com a opção "mesma janela" desligada, cria a janela sem dona, para aparecer sozinha na barra de tarefas. | LCL/FPC (redefinição de método herdado) |
| `FormActivate` | D | Corpo vazio; mantido porque o evento ou a interface o exige. | `fmIniciando.Arranca`; evento OnActivate |
| `FormClose` | D | Fecha com fade e volta o ícone do botão de projetar. | evento OnClose |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |

#### fmMonitorPainelDinamico

Projeção do Painel Dinâmico.

Classes: `TfMonitorPainelDinamico` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `CreateParams` | D | Com a opção "mesma janela" desligada, cria a janela sem dona, para aparecer sozinha na barra de tarefas. | LCL/FPC (redefinição de método herdado) |
| `FormActivate` | D | Mostra no botão de projetar que a janela está aberta. | `fmIniciando.Arranca`; evento OnActivate |
| `FormClose` | D | Fecha com fade e volta o ícone do botão de projetar. | evento OnClose |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |

#### fmMonitorRelogio

Projeção do Relógio.

Classes: `TfMonitorRelogio` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `CreateParams` | D | Com a opção "mesma janela" desligada, cria a janela sem dona, para aparecer sozinha na barra de tarefas. | LCL/FPC (redefinição de método herdado) |
| `FormActivate` | D | Mostra no botão de projetar que a janela está aberta. | `fmIniciando.Arranca`; evento OnActivate |
| `FormClose` | D | Fecha com fade e volta o ícone do botão de projetar. | evento OnClose |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |

#### fmMonitorSorteio

Projeção do Sorteio.

Classes: `TfMonitorSorteio` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `CreateParams` | D | Com a opção "mesma janela" desligada, cria a janela sem dona, para aparecer sozinha na barra de tarefas. | LCL/FPC (redefinição de método herdado) |
| `FormActivate` | D | Mostra no botão de projetar que a janela está aberta. | `fmIniciando.Arranca`; evento OnActivate |
| `FormClose` | D | Fecha com fade e volta o ícone do botão de projetar. | evento OnClose |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |
| `lbSorteioItemCheckClick` | D | Repassa a marcação à lista da janela principal. | `lbSorteio.OnClickCheck` |

#### fmMonitorTextoInterativo

Projeção do Texto Interativo.

Classes: `TfMonitorTextoInterativo` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `CreateParams` | D | Com a opção "mesma janela" desligada, cria a janela sem dona, para aparecer sozinha na barra de tarefas. | LCL/FPC (redefinição de método herdado) |
| `FormActivate` | D | Mostra no botão de projetar que a janela está aberta. | `fmIniciando.Arranca`; evento OnActivate |
| `FormClose` | D | Fecha com fade e volta o ícone do botão de projetar. | evento OnClose |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |

### Liturgia e Itens Agendados

#### fmLiturgia

Diálogo "Adicionar Item" e edição de item da liturgia. Combos com lista paralela de chaves, no lugar do `TDBLookupComboBox`.

Classes: `TfLiturgia` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `Add` | D | Acrescenta um parâmetro ao lote do item. | `btAddClick` |
| `ajustaOpcoesArquivo` | D | Na guia Avulsa só permite arquivo, porque pasta não cabe no pacote. | `cbItensChange` |
| `Aviso` | P | Mostra um aviso com o título do programa. | `btDiretorioDlgClick`, `btAddClick` |
| `btAddClick` | D | Valida e grava o item num lote único e atualiza a lista. | `fmMenu.btLitClipBoardClick`; `btAdd.OnClick` |
| `btArquivoDlgClick` | P | Escolhe o arquivo do item, partindo da pasta da liturgia. | `btArquivoDlg.OnClick` |
| `btBuscaMusicaClick` | P | Abre a Busca de Músicas e seleciona a escolhida. | `bsSkinSpeedButton1.OnClick` |
| `btDelClick` | D | Exclui o item, com confirmação. | `btDel.OnClick` |
| `btDiretorioDlgClick` | P | Escolhe a pasta do item; na Avulsa avisa que pastas não entram no pacote. | `btDiretorioDlg.OnClick` |
| `btTestarLinkClick` | P | Valida o endereço e o abre no navegador. | `btTestarLink.OnClick` |
| `CarregaHinos` | P | Preenche o combo de músicas e guarda o tipo de cada uma. | `cbItensChange` |
| `CarregaItensAgendados` | P | Preenche o combo com as categorias de Itens Agendados, mantendo a seleção. | `cbItensChange` |
| `cbItensChange` | D | Mostra os campos do tipo de item escolhido. | `FormActivate`; `cbItens.OnChange` |
| `ChaveSelecionada` | P | Chave do item escolhido no combo, guardada em lista paralela (o `TDBLookupComboBox` do Delphi). | `CarregaItensAgendados`, `CarregaHinos`, `btAddClick` |
| `ConfiguraIcone` | P | Põe um ícone da lista no botão. | `FormActivate` |
| `CreateParams` | P | Com a opção "mesma janela" desligada, cria a janela sem dona, para aparecer sozinha na barra de tarefas. | LCL/FPC (redefinição de método herdado) |
| `csCorClick` | P | Escolhe a cor do item. | `csCor.OnClick` |
| `edtDiretorioEnter` | D | Mostra o caminho completo durante a edição. | `edtDiretorio.OnEnter` |
| `edtDiretorioExit` | D | Volta o caminho à forma relativa. | `FormActivate`, `btArquivoDlgClick`, `btDiretorioDlgClick`; `edtDiretorio.OnExit` |
| `FormActivate` | D | Preenche os campos para adicionar ou alterar um item. | `fmIniciando.Arranca`; evento OnActivate |
| `FormClose` | P | Fecha com o efeito de fade. | evento OnClose |
| `FormCreate` | P | Preenche tipos e fontes e cria as listas de chaves. | evento OnCreate |
| `FormDestroy` | P | Libera as listas de chaves. | evento OnDestroy |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |
| `IndiceDoTipo` | P | Posição do tipo de item no combo. | `FormActivate` |
| `opcHinosOpc1Click` | D | Mostra a escolha da música quando ela é fixa. | `opcHinosOpc1.OnClick` |
| `SelecionaChave` | P | Seleciona no combo o item da chave dada. | `FormActivate`, `CarregaItensAgendados`, `CarregaHinos`, `btBuscaMusicaClick` |
| `urlSiteExit` | D | Completa o endereço digitado. | `urlSite.OnExit` |
| `ValidaURL` | D | Acrescenta `http://` quando falta o protocolo. | `btTestarLinkClick`, `urlSiteExit`, `btAddClick` |

#### fmCopiaLiturgiaDia

Escolha dos dias para copiar itens da liturgia.

Classes: `TfCopiaLiturgiaDia` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `CreateDialog` | D | Monta por código a janela que pergunta os dias de destino; `AutoSize` a adapta à fonte do estilo. | `fmMenu.btCopiaLitSelClick` |
| `GetDiasSelecionados` | D | Vetor com os dias marcados. | `fmMenu.btCopiaLitSelClick` |
| `GetSobrescrever` | D | Diz se os itens existentes devem ser substituídos. | `fmMenu.btCopiaLitSelClick` |

#### fmItensAgendados

Editor de Itens Agendados e de suas categorias.

Classes: `TfItensAgendados` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `Aviso` | P | Mostra o aviso e leva o foco ao campo; aceita a janela inativa, que o Qt recusava. | `btSaveClick` |
| `btDelClick` | D | Exclui o item, ou a categoria com todos os itens dela. | `btDel.OnClick` |
| `btSaveClick` | D | Valida e grava a categoria ou o item. | `btSave.OnClick` |
| `CreateParams` | P | Com a opção "mesma janela" desligada, cria a janela sem dona, para aparecer sozinha na barra de tarefas. | LCL/FPC (redefinição de método herdado) |
| `FormActivate` | D | Mostra os campos de categoria ou de item. | `fmIniciando.Arranca`; evento OnActivate |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |
| `FormShow` | P | Prepara a tela para item ou categoria e preenche os campos. | evento OnShow |
| `NormalizaArquivo` | P | Volta o caminho à forma relativa (`I`) ou absoluta (`E`), como no Delphi. | `txtArquivoExit`, `txtArquivoButtonClick`, `btSaveClick` |
| `txtArquivoButtonClick` | D | Escolhe o arquivo do item. | `btArquivo.OnClick` |
| `txtArquivoEnter` | D | Mostra o caminho completo durante a edição. | `txtArquivo.OnEnter` |
| `txtArquivoExit` | D | Repassa para `NormalizaArquivo`. | `txtArquivo.OnExit` |

#### uLiturgia

`TLiturgiaArq`: o arquivo de liturgia em INI ou JSON, visto pelo programa como um INI. O destrutor não grava, porque o `TMemIniFile` do FPC regravaria o arquivo só de ler.

Classes: `TLiturgiaArq` (de `TMemIniFile`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `carregaJson` | D | Lê o formato de troca e distribui os itens pelos dias. | `carregaTexto` |
| `carregaSecoesSoltas` | D | Recupera itens que ainda não pertencem a dia nenhum. | `carregaJson` |
| `carregaTexto` | D | Carrega JSON ou INI conforme o conteúdo. | `fmMenu.leLiturgiaJson` |
| `comoJson` | D | Conteúdo no formato de troca. | `gravaEm` |
| `copiaDe` | D | Copia todas as seções de outro documento. | `fmMenu.exportaArquivoLiturgia` |
| `criaPara` | D | Cria um documento vazio associado a um arquivo, sem carregá-lo. | `fmMenu.leLiturgiaJson`, `fmMenu.exportaArquivoLiturgia` |
| `Destroy` | P | Não regrava o JSON ao liberar documentos só lidos. | LCL/FPC (redefinição de método herdado) |
| `formatoDeTexto` | D | Reconhece JSON, INI ou vazio pelo primeiro caractere. | `carregaTexto` |
| `gravaEm` | D | Grava o JSON num arquivo. | `fmMenu.gravaLiturgiaJson`, `UpdateFile` |
| `secoesSoltasJson` | D | Grava esses itens no bloco `_secoes`, para não se perderem entre duas gravações. | `comoJson` |
| `UpdateFile` | D | Grava JSON em vez de INI para quem usa a interface do `TMemIniFile`. | `fmMenu.exportaArquivoLiturgia` |
| `valorComoTexto` | D | Valor do JSON como texto de INI. | `carregaSecoesSoltas` |

#### uLiturgiaTroca

Formato JSON de troca da liturgia: modelo, leitura, escrita e validação da versão. `fpjson` só na leitura; a escrita é texto montado, com os bytes UTF-8 preservados.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `agoraIso` | D | Data e hora UTC em ISO 8601. | `comoJson` |
| `aplicaColecaoEm` | D | Aplica a coleção ao documento, dia a dia. | `uLiturgia.carregaJson` |
| `colecaoDoArquivo` | D | Converte o documento inteiro em coleção. | `uLiturgia.comoJson` |
| `comSufixoAvulso` | D | Marca o id como da Avulsa, para não colidir com os da semana. | `marcaIdentsComoAvulso` |
| `confereSchema` | D | Recusa versão de formato desconhecida, com mensagem clara. | `leJsonTroca` |
| `CorParaHex` | D | Cor do Pascal para `#RRGGBB`. | `comoJson` |
| `diaDoJson` | D | Dia 0–6 para 1–7. | `diaDoVinculo` |
| `diaParaJson` | D | Dia 1–7 para 0–6. | `colecaoDoArquivo` |
| `escapaTextoJson` | D | Escapa texto para JSON. | `uLiturgia.secoesSoltasJson`, `jsonParTexto`, `jsonParBruto` |
| `estaEm` | D | Procura um texto numa lista, sem distinguir maiúsculas. | `comoJson`, `leItem` |
| `HexParaCor` | D | `#RRGGBB` para cor do Pascal, com padrão se inválida. | `HexParaCorIni` |
| `HexParaCorIni` | D | Cor no texto que o INI usa. | `leItem` |
| `identSeguro` | D | Reduz o id a caracteres aceitos como seção de INI. | `comSufixoAvulso`, `leItem` |
| `jsonBool` | D | Booleano em JSON. | `comoJson` |
| `jsonParBruto` | D | Par nome e valor já em JSON. | `comoJson`, `corpoJson` |
| `jsonParTexto` | D | Par nome e valor de texto. | `uLiturgia.secoesSoltasJson`, `comoJson`, `corpoJson` |
| `leItem` | D | Lê um item, mantendo tipos e campos desconhecidos. | `leLiturgia` |
| `leJsonTroca` | D | Lê e valida o arquivo de troca inteiro. | `fmMenu.carregaPacoteAvulsa`, `fmMenu.importaArquivoLiturgia`, `uLiturgia.carregaJson` |
| `leLiturgia` | D | Lê uma liturgia e seus itens. | `leJsonTroca` |
| `leVinculo` | D | Lê o dia a que a liturgia pertence, preservando o que não conhece. | `leLiturgia` |
| `liturgiaDoDia` | D | Extrai um dia do documento. | `fmMenu.sincronizaAvulsaNoPacote`, `fmMenu.exportaLiturgiaLlja`, `colecaoDoArquivo` |
| `normalizaMusica` | D | Corrige a combinação de padrões do formato que derrubaria a reprodução. | `leItem` |
| `parseJson` | P | Lê um texto JSON e devolve nil em erro, como no Delphi. | `leJsonTroca` |
| `TColecaoTroca.adiciona` | D | Acrescenta uma liturgia à coleção. | `leJsonTroca`, `colecaoDoArquivo` |
| `TColecaoTroca.comoJson` | D | Texto JSON da coleção. | `uLiturgia.comoJson` |
| `TColecaoTroca.Create` | D | Cria a coleção e a lista de liturgias. | `leJsonTroca`, `colecaoDoArquivo` |
| `TColecaoTroca.Destroy` | D | Libera as liturgias da coleção. | LCL/FPC (redefinição de método herdado) |
| `TColecaoTroca.liturgia` | D | Liturgia pela posição. | `fmMenu.carregaPacoteAvulsa`, `comoJson`, `aplicaColecaoEm` |
| `textoDoValor` | D | Valor do JSON como texto, com número sem notação local. | `confereSchema`, `leVinculo`, `leItem`, `leLiturgia` |
| `tipoDoJson` | D | Tipo do item no programa. | `leItem` |
| `tipoParaJson` | D | Tipo do item no formato de troca. | `comoJson` |
| `TItemTroca.comoJson` | D | Texto JSON do item. | `TLiturgiaTroca.comoJson` |
| `TItemTroca.Create` | D | Cria o item e suas listas. | `adicionaItem` |
| `TItemTroca.Destroy` | D | Libera as listas do item. | LCL/FPC (redefinição de método herdado) |
| `TItemTroca.ehBruto` | D | Diz se o campo está em JSON. | `comoJson` |
| `TItemTroca.poe` | D | Define um campo de texto do item. | `fmMenu.carregaPacoteAvulsa`, `fmMenu.sincronizaAvulsaNoPacote`, `fmMenu.converteItemAgendadoParaArquivo`, `fmMenu.exportaLiturgiaLlja` e mais 4 |
| `TItemTroca.poeBruto` | D | Define um campo que já está em JSON. | `leItem` |
| `TItemTroca.valor` | D | Valor de um campo do item. | `fmMenu.carregaPacoteAvulsa`, `fmMenu.sincronizaAvulsaNoPacote`, `fmMenu.converteItemAgendadoParaArquivo`, `fmMenu.exportaLiturgiaLlja` e mais 5 |
| `TLiturgiaTroca.adicionaItem` | D | Cria um item na liturgia. | `leItem`, `liturgiaDoDia` |
| `TLiturgiaTroca.aplicaEm` | D | Substitui um dia do documento pelos itens desta liturgia. | `fmMenu.carregaPacoteAvulsa`, `aplicaColecaoEm` |
| `TLiturgiaTroca.comoJson` | D | Texto JSON da liturgia. | `fmMenu.sincronizaAvulsaNoPacote`, `fmMenu.exportaLiturgiaLlja` |
| `TLiturgiaTroca.corpoJson` | D | Campos JSON da liturgia, com ou sem vínculo. | `comoJson` |
| `TLiturgiaTroca.Create` | D | Cria a liturgia e a lista de itens. | `leLiturgia`, `liturgiaDoDia` |
| `TLiturgiaTroca.Destroy` | D | Libera os itens da liturgia. | LCL/FPC (redefinição de método herdado) |
| `TLiturgiaTroca.diaDoVinculo` | D | Dia indicado pelo vínculo, inclusive a Avulsa. | `aplicaColecaoEm` |
| `TLiturgiaTroca.item` | D | Item pela posição. | `fmMenu.carregaPacoteAvulsa`, `fmMenu.sincronizaAvulsaNoPacote`, `fmMenu.exportaLiturgiaLlja`, `marcaIdentsComoAvulso` e mais 2 |
| `TLiturgiaTroca.marcaIdentsComoAvulso` | D | Aplica o sufixo da Avulsa a todos os ids e às referências entre itens. | `fmMenu.exportaLiturgiaLlja` |
| `umaLinha` | D | Retira quebras de linha, que invalidariam o INI. | `poe`, `poeBruto` |
| `valorDe` | P | Valor de uma chave do objeto JSON, sem exceção. | `confereSchema`, `leVinculo`, `leItem`, `leLiturgia` e mais 1 |

#### uLiturgiaLlja

Pacote `.llja`: liturgia de um dia com os arquivos dela, num zip. Nomes em UTF-8; todos são conferidos antes de extrair, contra caminhos que escapem da pasta.

Classes: `TFluxoProgresso` (de `TStream`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `abreLlja` | D | Extrai o pacote e devolve o manifesto, conferindo os nomes. | `fmMenu.carregaPacoteAvulsa` |
| `caminhoLocal` | D | Nome com o separador do sistema. | `CriaStream`, `repoeDoPacote`, `pastaDifereDoPacote`, `resolveDirDoPacote` |
| `comBarraNormal` | D | Nome com `/`, também em pacote feito no Windows. | `caminhoLocal`, `ehPastaNoPacote`, `nomeSeguroNoPacote`, `ehArquivoDoPacote` e mais 1 |
| `ehArquivoDoPacote` | P | Entrada válida dentro de `arquivos/`. | `repoeDoPacote`, `pastaDifereDoPacote` |
| `ehPastaNoPacote` | D | Entrada que é pasta. | `ehArquivoDoPacote`, `abreLlja` |
| `gravaLlja` | D | Grava o pacote (manifesto e arquivos), com progresso. | `fmMenu.sincronizaAvulsaNoPacote`, `fmMenu.exportaLiturgiaLlja` |
| `mesmoNomeArquivo` | P | Compara nomes com a regra do sistema; o Linux distingue maiúsculas. | `repoeDoPacote`, `pastaDifereDoPacote` |
| `nomeDentroDaPasta` | D | Nome do arquivo se ele estiver diretamente na pasta. | `fmMenu.arquivoFixo`, `fmMenu.carregaPacoteAvulsa`, `fmMenu.sincronizaAvulsaNoPacote` |
| `nomeLivreNoPacote` | D | Nome ainda não usado, numerando repetidos. | `fmMenu.sincronizaAvulsaNoPacote`, `fmMenu.exportaLiturgiaLlja` |
| `nomeSeguroNoPacote` | D | Recusa caminho absoluto ou com `..` (zip slip). | `ehArquivoDoPacote`, `CriaStream`, `abreLlja`, `resolveDirDoPacote` |
| `pastaDifereDoPacote` | D | Detecta arquivo novo ou editado na pasta, comparando nomes e tamanhos com o pacote. | `fmMenu.encerraSincronizaAvulsa` |
| `preparaExtrator` | P | Liga o extrator com progresso ao `TUnZipper`. | `abreLlja`, `repoeDoPacote` |
| `repoeDoPacote` | D | Extrai de novo só os arquivos que sumiram da pasta. | `fmMenu.sincronizaAvulsaNoPacote` |
| `resolveDirDoPacote` | D | Caminho real de um arquivo do pacote, preso à pasta dele. | `fmMenu.carregaPacoteAvulsa` |
| `seloDoArquivo` | P | Tamanho, inode e data com nanossegundos. | `fmMenu.seloLiturgia` |
| `tamanhoDoArquivo` | D | Tamanho do arquivo, ou zero. | `gravaLlja` |
| `textoUtf8` | D | Retira o BOM do manifesto. | `FimStream` |
| `TExtratorProgresso.CriaStream` | P | Cria o arquivo de destino com medição de andamento. | `preparaExtrator` |
| `TExtratorProgresso.FimStream` | P | Fecha o arquivo extraído. | `preparaExtrator` |
| `TFluxoProgresso.avisa` | D | Soma os bytes e informa o andamento. | `Read`, `Write` |
| `TFluxoProgresso.Create` | D | Envolve o fluxo original para medir o andamento. | `CriaStream`, `gravaLlja` |
| `TFluxoProgresso.Destroy` | P | Libera o fluxo envolvido. | LCL/FPC (redefinição de método herdado) |
| `TFluxoProgresso.GetSize` | P | Tamanho do fluxo original. | LCL/FPC (redefinição de método herdado) |
| `TFluxoProgresso.Read` | D | Lê e informa o andamento. | LCL/FPC (redefinição de método herdado) |
| `TFluxoProgresso.Seek` | D | Posiciona o fluxo original. | LCL/FPC (redefinição de método herdado) |
| `TFluxoProgresso.Write` | D | Grava e informa o andamento. | LCL/FPC (redefinição de método herdado) |
| `TLeitorManifesto.CriaStream` | P | Dá ao descompactador um destino em memória. | `abreLlja` |
| `TLeitorManifesto.FimStream` | P | Guarda o manifesto lido, convertido para UTF-8. | `abreLlja` |

#### uProgressoLongo

Janela de andamento para pacotes acima de 50 MB. Pinta com `Repaint` e não processa mensagens, para nenhum clique alterar a liturgia durante a gravação.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `anda` | D | Mostra o andamento; só abre acima de 50 MB e limita a frequência de pintura. | `fmMenu.carregaPacoteAvulsa`, `fmMenu.sincronizaAvulsaNoPacote`, `fmMenu.exportaLiturgiaLlja` |
| `Create` | D | Guarda o título; a janela só nasce se o volume justificar. | `fmMenu.carregaPacoteAvulsa`, `fmMenu.sincronizaAvulsaNoPacote`, `fmMenu.exportaLiturgiaLlja` |
| `cria` | D | Monta a janela, sem botão Cancelar, sempre à frente da projeção. | `anda` |
| `Destroy` | D | Fecha e libera a janela. | LCL/FPC (redefinição de método herdado) |
| `esperaExposta` | P | Atende a fila sem entrada do usuário até a janela estar visível, no máximo 500 ms. | `cria` |

#### uTextoRico

RTF compatível com o RichEdit do Windows nos editores Qt6. Converte RTF em HTML do `QTextEdit` e o documento de volta em RTF.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `BytesParaTexto` | P | Texto puro em UTF-8 ou ANSI do Windows. | `TRCarrega` |
| `CorDoPincel` | P | Cor de texto ou de fundo de um trecho do Qt. | `DocumentoParaRtf` |
| `CorHtml` | P | Cor no formato `#RRGGBB`. | `ComoHtml` |
| `Cp1252ParaUnicode` | P | 0x80–0x9F da cp1252 para Unicode. | `BytesParaTexto`, `TextoDeTabela`, `Le` |
| `DocumentoParaRtf` | P | Percorre blocos e fragmentos do documento e gera RTF. | `TRSalva` |
| `Editor` | P | *handle* Qt do memo (nil se não alocado). | `TextoRicoDisponivel`, `TRAlternaEstilo`, `TRAplicaFonte`, `TRAplicaTamanho` e mais 11 |
| `EhRtf` | P | Começa com `{\rtf`. | `TRCarrega` |
| `EmiteRun` | P | Fecha o trecho com formatação igual. | `DocumentoParaRtf` |
| `EscapaHtml` | P | Escapa os caracteres especiais do HTML. | `ComoHtml` |
| `EscapaRtf` | P | Texto para RTF de 7 bits (`\'hh` em Latin-1, `\uN?` no resto). | `Trecho`, `Resultado` |
| `FonteDoFormato` | P | Fonte e tamanho de um trecho do Qt. | `DocumentoParaRtf`, `TRLeEstado` |
| `FontePadrao` | P | Fonte padrão do documento. | `DocumentoParaRtf`, `TRLeEstado` |
| `GravaArquivo` | P | Grava num `.tmp` e troca: quem lê nunca vê o arquivo pela metade, e falta de espaço não destrói as anotações anteriores. | `TRSalva` |
| `LeArquivo` | P | Bytes do arquivo. | `TRCarrega` |
| `Liga` | P | Diz se o comando liga ou desliga o atributo. | `PalavraDeControle` |
| `MesmasProps` | P | Diz se dois formatos são iguais, para juntar trechos. | `Caractere` |
| `QCorParaTColor` | P | Cor do Qt para `TColor`. | `CorDoPincel`, `TRLeEstado` |
| `RtfParaHtml` | P | RTF para HTML e texto puro. | `TRCarrega` |
| `TColorParaQCor` | P | `TColor` para cor do Qt. | `TRAplicaCor`, `TRAplicaRealce` |
| `TextoPuroParaRtf` | P | Texto sem formatação em RTF. | `TRSalva` |
| `TextoRicoDisponivel` | P | O memo tem editor Qt. | `fmMenu.RichEditEnter`, `fmMenu.RichEditKeyDown`, `fmMenu.AnotacaoRica` |
| `TGravadorRtf.Create` | P | Prepara o gravador de RTF e suas tabelas. | `TextoPuroParaRtf`, `DocumentoParaRtf` |
| `TGravadorRtf.Destroy` | P | Libera as tabelas do gravador. | LCL/FPC (redefinição de método herdado) |
| `TGravadorRtf.FimParagrafo` | P | Fecha o parágrafo. | `TextoPuroParaRtf`, `DocumentoParaRtf` |
| `TGravadorRtf.IndiceCor` | P | Índice da cor na tabela, acrescentando se for nova. | `Trecho` |
| `TGravadorRtf.IndiceFonte` | P | Índice da fonte na tabela, acrescentando se for nova. | `Trecho`, `DocumentoParaRtf` |
| `TGravadorRtf.Paragrafo` | P | Abre um parágrafo com o alinhamento. | `TextoPuroParaRtf`, `DocumentoParaRtf` |
| `TGravadorRtf.Resultado` | P | Documento RTF completo, com cabeçalho e tabelas. | `TextoPuroParaRtf`, `DocumentoParaRtf` |
| `TGravadorRtf.Trecho` | P | Grava um trecho, repetindo o formato só quando muda. | `TextoPuroParaRtf`, `EmiteRun` |
| `TLeitorRtf.Caractere` | P | Acrescenta um caractere ao trecho ou à tabela em leitura. | `PalavraDeControle`, `Le` |
| `TLeitorRtf.ComoHtml` | P | Documento em HTML para o `QTextEdit`. | `RtfParaHtml` |
| `TLeitorRtf.ComoTexto` | P | Documento em texto puro. | `RtfParaHtml` |
| `TLeitorRtf.Create` | P | Prepara o leitor de RTF e suas tabelas. | `RtfParaHtml` |
| `TLeitorRtf.Desempilha` | P | Volta ao estado anterior ao fechar o grupo. | `Le` |
| `TLeitorRtf.Destroy` | P | Libera as tabelas do leitor. | LCL/FPC (redefinição de método herdado) |
| `TLeitorRtf.Empilha` | P | Guarda o estado ao abrir um grupo do RTF. | `Le` |
| `TLeitorRtf.FechaParagrafo` | P | Termina o parágrafo e abre o seguinte. | `PalavraDeControle`, `Le` |
| `TLeitorRtf.Le` | P | Analisador de RTF (grupos, palavras de controle, `\'hh`, `\uN`, tabelas de fonte e cor, parágrafos). | `RtfParaHtml` |
| `TLeitorRtf.NomeFonte` | P | Nome da fonte pelo índice da tabela. | `ComoHtml` |
| `TLeitorRtf.PalavraDeControle` | P | Interpreta um comando do RTF, inclusive os que devem ser ignorados. | `Le` |
| `TLeitorRtf.ParagrafoAtual` | P | Parágrafo em montagem; cria o primeiro se preciso. | `FechaParagrafo`, `Caractere` |
| `TLeitorRtf.TextoDeTabela` | P | Lê as tabelas de fontes e de cores. | `Caractere`, `Le` |
| `TRAlinha` | P | Alinhamento do parágrafo. | `fmMenu.RichEditKeyDown`, `fmMenu.bttaLeftJustifyClick`, `fmMenu.bttaRightJustifyClick`, `fmMenu.bttaCenterClick` |
| `TRAlternaEstilo` | P | Liga/desliga negrito, itálico, sublinhado ou riscado. | `fmMenu.RichEditKeyDown`, `fmMenu.btfsBoldClick`, `fmMenu.btfsItalicClick`, `fmMenu.btfsStrikeOutClick` e mais 1 |
| `TRDefineNegrito` | P | Liga ou desliga o negrito da seleção sem alternar (o `SelAttributes.Style := [fsBold]` do Delphi). | `fmMenu.formataTexto` |
| `TRApagaTudo` | P | Apaga como edição do usuário (entra no desfazer e marca modificado), para a anotação apagada ser gravada. | `fmMenu.bsSkinSpeedButton45Click` |
| `TRAplicaCor` | P | Aplica a cor do texto à seleção. | `fmMenu.cbColorTxtIChangeColor` |
| `TRAplicaFonte` | P | Aplica a fonte à seleção. | `fmMenu.fcTxtIChange` |
| `TRAplicaRealce` | P | Aplica a cor de realce à seleção. | `fmMenu.cbColorRTxtIChangeColor` |
| `TRAplicaTamanho` | P | Aplica o tamanho à seleção. | `fmMenu.seTxtITamanhoChange` |
| `TRCarrega` | P | Carrega RTF ou texto puro no editor. | `fmMenu.bsSkinSpeedButton38Click`, `fmMenu.LiturgiaCalendarClick` |
| `TRCopia` | P | Copia o documento formatado (tela estendida). | `fmMenu.copiaDadosTelaExtendida` |
| `TRLeEstado` | P | Formato onde está o cursor (o `SelAttributes`/`Paragraph` do Delphi). | `fmMenu.SincronizaBarraAnotacoes` |
| `TRLimpaFormatacao` | P | Volta ao formato padrão (o "Limpar Formatação" do Delphi). | `fmMenu.bsSkinSpeedButton44Click` |
| `TRModificado` | P | Houve alteração desde a carga. | `fmMenu.RichEdit1Exit` |
| `TRRefaz` | P | Refaz a última alteração (Ctrl+Y). | `fmMenu.RichEditKeyDown` |
| `TRSalva` | P | Grava RTF compatível com o Windows. | `fmMenu.bsSkinSpeedButton43Click`, `fmMenu.RichEdit1Exit` |

#### uXMLClientDataSet

Lê e grava o XML do `TClientDataSet` (Itens Agendados). Grava em temporário e troca; arquivo ilegível vira `.erro`.

Classes: `TXMLDatapacketReaderCDS` (de `TXMLDatapacketReader`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `CarregaXML` | P | Lê o XML no dataset mesmo aberto, preserva e refaz a ordenação. Com arquivo ilegível, deixa a lista vazia e guarda a cópia `<arquivo>.erro`. | `dmComponentes.ClientDataSetSaveToFile`, `fmLiturgia.CarregaItensAgendados`, `fmMenu.tsItensAgendadosShow`, `fmMenu.textoDoItemAgendado` e mais 2 |
| `GravaXML` | P | Grava no formato do Delphi num temporário e troca no fim. | `dmComponentes.ClientDataSetSaveToFile` |
| `GuardaCopia` | P | Copia o arquivo ilegível para `.erro` (só a primeira versão). | `CarregaXML` |
| `LeDataXML` | P | Aceita `aaaammdd` (Delphi, com ou sem hora) e o texto local antigo do port. | `RestoreRecord` |
| `LoadFieldDefs` | P | Lê as definições de campo, inclusive os subtipos do Delphi. | LCL/FPC (redefinição de método herdado) |
| `Maiuscula` | P | Renomeia o atributo para maiúsculas. | `StoreFieldDefs` |
| `RestoreRecord` | P | Lê a linha, aceitando a data do Delphi e a do formato antigo do port. | LCL/FPC (redefinição de método herdado) |
| `StoreFieldDefs` | P | Grava `WIDTH` e `SUBTYPE` em maiúsculas, como o Delphi. | LCL/FPC (redefinição de método herdado) |
| `StoreRecord` | P | Grava a linha com a data em `aaaammdd`. | LCL/FPC (redefinição de método herdado) |
| `TipoComSubtipo` | P | Traduz `fieldtype`+`SUBTYPE` do Delphi (`Text`, `Binary`...). | `LoadFieldDefs` |

### Áudio e vídeo

#### bass

Cabeçalho da biblioteca de áudio BASS (terceiros). Chamadas `cdecl` no Linux. As demais declarações são externas, sem corpo.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `BASS_MusicLoad` | P | Idem, para módulos de música. | sem uso atual |
| `BASS_PluginLoad` | P | Versões de passagem do port: retiram a opção `BASS_UNICODE` antes de chamar a biblioteca, porque no Linux o caminho é UTF-8. No Windows as funções são externas diretas. | `fmMenu.carregaPluginsBass` |
| `BASS_SampleLoad` | P | Idem, para amostras (projeção de música). | `fmEditorSlides.carregaMusica`, `fmMenu.bsSkinButton44Click`, `fmMusica.carregaMusica` |
| `BASS_SPEAKER_N` | P | Macro do BASS para escolher o par de alto-falantes. | sem uso atual |
| `BASS_StreamCreateFile` | P | Idem, para fluxo de arquivo. | `fmMenu.playerBass`, `fmMenu.tocaAudioES`, `fmMenu.copiaSlidesParaArquivo`, `uMediaPlayer.Open` |
| `BASS_StreamCreateURL` | P | Idem, para fluxo de URL. | sem uso atual |

#### uMediaPlayer

`TMediaPlayer` sobre o BASS, com a interface do VCL. Traduz erros do BASS em códigos do MCI. Não chama `BASS_Free`.

Classes: `TMediaPlayer` (de `TComponent`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `atualizaLength` | P | Lê a duração em milissegundos. | `Open` |
| `Close` | P | Para e libera o canal (`BASS_StreamFree`), sem `BASS_Free`. | `fmMenu.player`, `fmMenu.btplFecharClick`, `Destroy`, `Open` |
| `Create` | P | Estado inicial do player. | `fmStubs.CriaControles` |
| `Destroy` | P | Fecha o canal. | LCL/FPC (redefinição de método herdado) |
| `erroBassParaMCI` | P | Erro do BASS → código MCI (arquivo não encontrado ou interno). | `Open` |
| `GetPosition` | P | Posição em milissegundos, como no MCI. | propriedade `Position` |
| `msAtual` | P | Posição atual em milissegundos, lida do BASS. | `GetPosition`, `Play` |
| `Open` | P | `BASS_Init` (se preciso) + `BASS_StreamCreateFile`; erro em `Error`. | `fmMenu.player` |
| `Pause` | P | Pausa o canal. | `fmMenu.btplPauseClick` |
| `Play` | P | Toca; no fim do arquivo, recomeça. Sem arquivo aberto, é ignorado. | `fmMenu.pbPlayerMouseUp`, `fmMenu.player`, `fmMenu.btplPlayClick` |
| `Resume` | P | Retoma depois da pausa. | sem uso atual |
| `SetPosition` | P | Muda a posição em milissegundos. | propriedade `Position` |
| `Stop` | P | Para sem rebobinar, como o MCI. | `fmMenu.player`, `fmMenu.btplFecharClick` |

#### fmPlayer

Janela do player de arquivos, com fade. O vídeo é exibido pelo `mpv`, não por esta janela.

Classes: `TfPlayer` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `ajustaProporcao` | D | Sem ação: o vídeo é exibido pela janela do `mpv`, que cuida da proporção. | `fmIniciando.Arranca`, `fmMenu.player`, `FormResize` |
| `Aparece` | P | Mostra a janela, com fade ou direto. | `fmMenu.player` |
| `CreateParams` | D | Com a opção "mesma janela" desligada, cria a janela sem dona, para aparecer sozinha na barra de tarefas. | LCL/FPC (redefinição de método herdado) |
| `FadeLigado` | P | Diz se o efeito de fade está ligado nas Opções. | `Aparece`, `FormClose` |
| `FormClose` | D | Para o player, limpa o painel e fecha com fade. | evento OnClose |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |
| `FormResize` | D | Repassa para `ajustaProporcao`. | evento OnResize |
| `IniciaFade` | P | Começa a transição até a opacidade pedida. | `Aparece`, `FormClose` |
| `Prepara` | P | Deixa a janela transparente antes de aparecer. | `fmMenu.player` |
| `TmrFadeTimer` | P | Avança a transição pelo tempo decorrido. | `IniciaFade` |

#### fmVideoOn

Vídeos on-line e locais no `mpv`, com links resolvidos pelo `yt-dlp`. Quatro threads próprias; nenhuma espera na interface. Ver [Mídia](#54-mídia-e-vídeo).

Classes: `TLeitorMpv` (de `TThread`), `TfVideoOn` (de `TForm`), `TEncerraMpv` (de `TThread`), `TVersaoYtDlp` (de `TThread`), `TResolvedorYt` (de `TThread`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `AbreArquivo` | P | Toca um vídeo local no `mpv`, no monitor escolhido. | `fmMenu.abreVideoLocal` |
| `AbreNoNavegador` | P | Abre a URL no navegador; se nada abrir, copia o link e avisa. | `OfereceOpcoes` |
| `AbreVideo` | P | Abre um vídeo on-line (cache, resolvedor ou `mpv` direto). | `fmMenu.abreVideoOn`, `AutoTeste` |
| `AgoraUnix` | P | Hora atual em segundos Unix. | `GuardaNoCache`, `PegaDoCache` |
| `Ativo` | P | Diz se há vídeo abrindo ou tocando. | `dmComponentes.tmrPlayerTimer`, `fmMenu.FormKeyUp`, `fmMenu.player`, `fmMenu.bsSkinSpeedButton62Click` e mais 2 |
| `AtualizaSuporteYouTube` | P | Baixa/atualiza o `yt-dlp` (`uAtualizaYtDlp`) e limpa o cache. | `fmMenu.btSuporteYouTubeClick`, `OfereceOpcoes` |
| `AutoTeste` | P | Teste automático: abre, pausa, toca, busca e encerra (`LOUVORJA_OPEN=videoon`). | `fmIniciando.Arranca` |
| `buscaSegundos` | D | Vai para uma posição do vídeo. | `fmMenu.pbPlayerMouseUp`, `fmTransmitir.Executar`, `AutoTeste` |
| `CaminhoYtDlp` | P | Caminho do `yt-dlp`, guardado depois da primeira busca. | `PreCarregaVideo`, `AbreVideo` |
| `CancelaResolvedor` | P | Interrompe o `yt-dlp` e espera a thread. | `PreCarregaVideo`, `AbreVideo`, `Encerra`, `AtualizaSuporteYouTube` e mais 1 |
| `ClassificaFalha` | P | Traduz o erro do `mpv` ou do `yt-dlp` em mensagem em português. | `FinalizaComFalha` |
| `ColhePreCarga` | P | Guarda o resultado de uma pré-carga que terminou. | `PreCarregaVideo`, `AbreVideo` |
| `consultaEstado` | D | Lê a cópia do estado mantida pela thread leitora e detecta o fim. | `dmComponentes.tmrPlayerTimer`, `AutoTeste` |
| `Destroy` | P | Encerra o `mpv` ao liberar o formulário. | LCL/FPC (redefinição de método herdado) |
| `Encerra` | P | Encerra o vídeo, cancela a resolução e esconde o carregamento. | `fmMenu.FormKeyUp`, `fmMenu.player`, `fmMenu.btplFecharClick`, `fmMenu.bsSkinSpeedButton62Click` e mais 5 |
| `ErrosDoLog` | P | Lê os erros do log do `mpv`. | `consultaEstado` |
| `EscondeCarregando` | P | Esconde a tela de carregamento. | `FalhaAoIniciar`, `ResolucaoConcluida`, `TmrCargaTimer`, `Encerra` e mais 1 |
| `Espera` | P | Espera do teste automático, sem travar a interface. | `AutoTeste` |
| `ExpiraDaUrl` | P | Validade do link, lida do `expire` do YouTube. | `GuardaNoCache` |
| `FalhaAoIniciar` | P | Registra a falha de abertura e agenda a mensagem. | `ResolucaoConcluida`, `IniciaMpv` |
| `FinalizaComFalha` | P | Marca o fim com erro e monta a mensagem. | `ResolucaoConcluida`, `consultaEstado` |
| `FormActivate` | D | Sem ação: a janela fica oculta e só controla o `mpv`. | evento OnActivate |
| `FormataSegundos` | P | Número com ponto decimal para o comando do `mpv`. | `buscaSegundos` |
| `FormClose` | D | Encerra o vídeo. | evento OnClose |
| `FormCreate` | D | Zera o estado e cria o temporizador de carregamento. | evento OnCreate |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |
| `FormResize` | D | Sem ação: a janela fica oculta. | evento OnResize |
| `GuardaNoCache` | P | Guarda o link resolvido, com limite de itens e validade. | `ColhePreCarga`, `ResolucaoConcluida` |
| `IniciaMpv` | P | Inicia o `mpv` em tela cheia no monitor (`--screen-name`/`--fs-screen-name` com o nome da saída), com socket próprio. | `AbreVideo`, `AbreArquivo`, `ResolucaoConcluida`, `TmrCargaTimer` e mais 1 |
| `Le` | P | Lê o que o processo já escreveu. | `Execute` |
| `LiberaCache` | P | Esvazia o cache ao sair. | `AtualizaSuporteYouTube`, `(inicialização da unit)` |
| `LiberaMpv` | P | Pede o fim do `mpv` e entrega a limpeza à `TEncerraMpv`. | `IniciaMpv`, `Encerra` |
| `MostraCarregando` | P | Mostra "Carregando..." no monitor do vídeo. | `AbreVideo`, `AbreArquivo`, `consultaEstado` |
| `MsgFalhaArquivo` | P | Mensagem de falha para vídeo local. | `FinalizaComFalha` |
| `MsgYtDlpQuebrado` | P | Mensagem para `yt-dlp` instalado que não funciona. | `ResolucaoConcluida` |
| `NotificaFalha` | P | Mostra a falha pela fila, fora do timer, e oferece as saídas. | `FalhaAoIniciar`, `FinalizaComFalha` |
| `OfereceArquivoPadrao` | P | Oferece abrir o vídeo local no player do sistema. | `AbreArquivo`, `NotificaFalha` |
| `OfereceOpcoes` | P | Mensagem de falha com as saídas possíveis (abrir no navegador, atualizar o `yt-dlp`). | `AbreVideo`, `NotificaFalha` |
| `pausa` | D | Pausa o vídeo no `mpv`. | `fmMenu.btplPauseClick`, `AutoTeste` |
| `PegaDoCache` | P | Devolve o link do cache se ainda vale. | `PreCarregaVideo`, `AbreVideo` |
| `PreCarregaVideo` | P | Começa a resolver o link quando o mouse para sobre o vídeo. | `fmMenu.GradeVideosPreCarrega` |
| `ProcuraPrograma` | P | Procura no `PATH` e nas pastas padrão. | `AbreNoNavegador`, `ProcuraYtDlp`, `VerificaAmbiente`, `AbreArquivo` |
| `ProcuraYtDlp` | P | Procura o `yt-dlp`: a cópia do LouvorJA primeiro, depois a do sistema. | `VerificaAmbiente`, `CaminhoYtDlp`, `AtualizaSuporteYouTube` |
| `ReabreVideo` | P | Abre de novo o mesmo vídeo. | `AbreVideo`, `NotificaFalha` |
| `reproduz` | D | Retoma o vídeo no `mpv`. | `fmMenu.pbPlayerMouseUp`, `fmMenu.btplPlayClick`, `fmTransmitir.Executar`, `AutoTeste` |
| `ResolucaoConcluida` | P | Inicia o `mpv` com os links resolvidos ou trata o erro. | `TmrCargaTimer` |
| `Tem` | P | Procura um trecho no texto do erro. | `ClassificaFalha` |
| `TEncerraMpv.Create` | P | Recebe processo, leitor e socket para encerrar em segundo plano. | `LiberaMpv` |
| `TEncerraMpv.Execute` | P | Espera até 1 s, encerra o `mpv` e apaga o socket, sem travar a tela. | LCL/FPC (redefinição de método herdado) |
| `terminou` | D | Diz se o vídeo acabou. | `dmComponentes.tmrPlayerTimer`, `AutoTeste` |
| `TiraDoCache` | P | Remove um link do cache. | `GuardaNoCache`, `PegaDoCache`, `consultaEstado` |
| `TLeitorMpv.Comando` | D | Envia um comando JSON ao `mpv`. | `LiberaMpv`, `reproduz`, `pausa`, `buscaSegundos` |
| `TLeitorMpv.Conecta` | P | Conecta ao socket do `mpv`, com prazo de leitura. | `Execute` |
| `TLeitorMpv.Create` | P | Cria a thread que conversa com o `mpv` pelo socket. | `IniciaMpv` |
| `TLeitorMpv.Destroy` | P | Libera as travas e o estado. | LCL/FPC (redefinição de método herdado) |
| `TLeitorMpv.EnviaBruto` | P | Envia o texto inteiro ao socket, protegido por trava. | `Comando`, `Execute` |
| `TLeitorMpv.Estado` | P | Cópia segura do estado para a thread da interface. | `TmrCargaTimer`, `consultaEstado` |
| `TLeitorMpv.Execute` | P | Laço da thread: conecta, observa as propriedades e lê as respostas. | LCL/FPC (redefinição de método herdado) |
| `TLeitorMpv.TrataLinha` | P | Interpreta uma linha do `mpv`: posição, duração, pausa, fim ou erro. | `Execute` |
| `TmrCargaTimer` | P | Acompanha a resolução do link e o início do vídeo. | `FormCreate` |
| `tocando` | D | Diz se o vídeo está tocando ou carregando. | `dmComponentes.tmrPlayerTimer`, `fmTransmitir.Executar`, `AutoTeste` |
| `TResolvedorYt.Concluido` | P | Diz se a resolução terminou. | `ColhePreCarga`, `TmrCargaTimer` |
| `TResolvedorYt.Create` | P | Prepara a resolução do link de um vídeo. | `PreCarregaVideo`, `AbreVideo` |
| `TResolvedorYt.Execute` | P | Roda o `yt-dlp` e guarda os links de vídeo e áudio. | LCL/FPC (redefinição de método herdado) |
| `TVersaoYtDlp.Create` | P | Prepara o teste de versão do `yt-dlp`. | `VerificaAmbiente` |
| `TVersaoYtDlp.Execute` | P | Roda `yt-dlp --version` fora da interface. | LCL/FPC (redefinição de método herdado) |
| `UrlDoVideo` | P | Endereço do YouTube para o ID. | `PreCarregaVideo`, `AbreVideo` |
| `VerificaAmbiente` | P | `mpv` e `yt-dlp` existem (só procura os arquivos). | `AbreVideo` |
| `VersaoYtDlp` | P | Lê a versão do `yt-dlp` em segundo plano. | `ClassificaFalha` |

#### uAtualizaYtDlp

Baixa e atualiza a cópia local do `yt-dlp`. Só troca o arquivo depois de testar o novo.

Classes: `TBaixaYtDlp` (de `TThread`), `TJanelaProgresso` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `Avisa` | P | Mensagem final (no teste automático vai para a saída padrão). | `BaixaAtualizaYtDlp` |
| `BaixaAtualizaYtDlp` | P | Fluxo completo de baixar/atualizar, sem `sudo`. | `fmVideoOn.AtualizaSuporteYouTube` |
| `CabecalhoValido` | P | Os primeiros bytes são de um executável. | `Execute` |
| `CaminhoYtDlpLocal` | P | Caminho da cópia local do `yt-dlp`. | `YtDlpLocalUtilizavel`, `BaixaAtualizaYtDlp` |
| `Executavel` | P | Arquivo existe e tem permissão de execução. | `YtDlpLocalUtilizavel` |
| `Le` | P | Esvazia o *pipe* de saída. | `RodaVersao` |
| `PastaBinLocal` | P | Pasta `bin/` nos dados do usuário. | `CaminhoYtDlpLocal` |
| `RodaVersao` | P | Roda `--version` com prazo, lendo a saída sem travar. | `VersaoDoYtDlp`, `Execute` |
| `TBaixaYtDlp.Cancela` | P | Interrompe o download em curso. | `fmAtualiza.http_baixa`, `fmAtualiza.baixaArquivo`, `fmAtualiza.httpWork`, `CancelaClick` |
| `TBaixaYtDlp.Create` | P | Prepara a thread, o destino e o temporário. | `BaixaAtualizaYtDlp` |
| `TBaixaYtDlp.Destroy` | P | Espera a thread e libera a trava. | LCL/FPC (redefinição de método herdado) |
| `TBaixaYtDlp.Execute` | P | Baixa para um temporário, confere se é um executável válido, testa `--version` e só então troca o arquivo. | LCL/FPC (redefinição de método herdado) |
| `TBaixaYtDlp.Recebendo` | P | Atualiza o andamento. | `Execute` |
| `TJanelaProgresso.CancelaClick` | P | Cancela o download. | `CriaPara`, `Tick`, `FechaQuery` |
| `TJanelaProgresso.CriaPara` | P | Cria a janela de progresso do download. | `BaixaAtualizaYtDlp` |
| `TJanelaProgresso.FechaQuery` | P | Só deixa fechar com a thread terminada; antes disso, cancela. | `CriaPara` |
| `TJanelaProgresso.Tick` | P | Atualiza a barra e fecha quando a thread termina. | `CriaPara` |
| `VersaoDoYtDlp` | P | Versão instalada. | `BaixaAtualizaYtDlp` |
| `YtDlpLocalUtilizavel` | P | Caminho da cópia local, se utilizável. | `fmVideoOn.ProcuraYtDlp` |

#### uGradeVideos

Grade de miniaturas dos vídeos on-line. Decodifica poucas imagens por vez.

Classes: `TGradeVideos` (de `TCustomDrawGrid`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `AbreItem` | P | Avisa que o vídeo foi escolhido (`OnAbreVideo`). | `MouseUp`, `KeyDown` |
| `Adiciona` | P | Acrescenta um vídeo. | `fmMenu.lista_coletaneas_web` |
| `Colunas` | P | Quantas colunas cabem na largura. | `Reorganiza` |
| `ComparaNatural` | P | Ordem natural ("Parte 2" antes de "Parte 10"), ignorando pontuação. | `fmMenu.OrdenaNatural` |
| `Conclui` | P | Reorganiza, volta ao topo e liga a decodificação. | `fmMenu.lista_coletaneas_web` |
| `Create` | P | Prepara a grade e os temporizadores de miniaturas e de pré-carga. | `fmMenu.CriaGradeVideos` |
| `DecodificaItem` | P | Converte a miniatura em base64 e a reduz ao tamanho do cartão. | `TimerTick` |
| `DesenhaProvisoria` | P | Desenha o quadro cinza com o triângulo enquanto a miniatura não chega. | `DrawCell` |
| `Destroy` | P | Desliga os temporizadores e libera as miniaturas. | LCL/FPC (redefinição de método herdado) |
| `DoOnResize` | P | Reorganiza ao mudar de tamanho. | LCL/FPC (redefinição de método herdado) |
| `DrawCell` | P | Desenha o cartão: miniatura, título e destaque. | LCL/FPC (redefinição de método herdado) |
| `IndiceDe` | P | Item da célula, ou -1 se ela está vazia. | `Reorganiza`, `DrawCell`, `SelectCell`, `MouseDown` e mais 3 |
| `InvalidaItem` | P | Repinta só a célula do item. | `TimerTick`, `MouseMove`, `MouseLeave` |
| `KeyDown` | P | Enter ou Espaço abre o vídeo selecionado. | LCL/FPC (redefinição de método herdado) |
| `Limpa` | P | Apaga itens e miniaturas. | `fmMenu.bgOnlPlaylistsButtonClicked`, `fmMenu.lista_coletaneas_web`, `Destroy` |
| `MouseDown` | P | Guarda o cartão apertado. | LCL/FPC (redefinição de método herdado) |
| `MouseLeave` | P | Tira o realce e cancela a pré-carga. | LCL/FPC (redefinição de método herdado) |
| `MouseMove` | P | Realça o cartão e agenda a pré-carga. | LCL/FPC (redefinição de método herdado) |
| `MouseUp` | P | Abre o vídeo se o botão foi solto no mesmo cartão. | LCL/FPC (redefinição de método herdado) |
| `QuebraLinhas` | P | Quebra o título por largura, com "...". | `fmMenu.bgOnlListaDrawItem`, `DrawCell` |
| `Relevante` | P | Letra, dígito ou byte de caractere acentuado. | `ComparaNatural` |
| `Reorganiza` | P | Refaz linhas e colunas mantendo o item selecionado. | `Conclui`, `DoOnResize` |
| `SelectCell` | P | Impede a seleção de célula vazia. | LCL/FPC (redefinição de método herdado) |
| `TimerPreTick` | P | Dispara `OnPreCarrega` do cartão sob o mouse. | `Create` |
| `TimerTick` | P | Decodifica poucas miniaturas por vez, primeiro as visíveis, para não travar. | `Create` |

#### uBaixaCatalogo

Thread que baixa o catálogo de vídeos on-line.

Classes: `TBaixaCatalogo` (de `TThread`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `Create` | P | Thread (sem `FreeOnTerminate`) para baixar um catálogo, com URL alternativa. | `fmMenu.atualiza_coletaneas_web` |
| `Execute` | P | Baixa e entrega o resultado na thread principal (`QueueAsyncCall` → `TfmIndex.CatalogoBaixado`, que espera e libera a thread). | LCL/FPC (redefinição de método herdado) |

### Rede, transmissão e arquivos

#### fmTransmitir

Servidor HTTP (Indy), controle remoto e APIs v1 e v2. Toda ação na tela ou no banco passa pela thread da interface, com prazo.

Classes: `TfTransmitir` (de `TForm`), `TThreadDownloadExt` (de `TThread`), `TExecucaoInterface` (de `TInterfacedObject, IExecucaoInterface`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `bsSkinButton2Click` | D | Repassa para `close`. | `bsSkinButton2.OnClick` |
| `bsSkinSpeedButton1Click` | D | Gera e grava um token novo. | `bsSkinSpeedButton1.OnClick` |
| `btCopLinkBib1Click` | D | Copia o link da Bíblia. | `btCopLinkBib1.OnClick` |
| `btCopLinkClick` | D | Copia o link principal. | `btCopLink.OnClick` |
| `btCopLinkMus1Click` | D | Copia o link da música. | `btCopLinkMus1.OnClick` |
| `btCopLinkMus2Click` | D | Copia o segundo link da música. | `btCopLinkMus2.OnClick` |
| `btIPRedeClick` | D | Menu com os endereços de rede do computador. | `btIPRede.OnClick` |
| `btIPRedeItemClick` | P | Escolhe o IP da interface de rede no menu. | `btIPRedeClick` |
| `btQRCodeClick` | D | Mostra o QR Code do link ao lado do botão. | `btQRCodeMus1.OnClick`, `btQRCodeMus2.OnClick` e mais 2 |
| `btServidorClick` | D | Inicia ou para o servidor, tentando outro IP ou porta se a opção estiver ligada. | `dmComponentes.tmrVersaoTimer`; `btServidor.OnClick` |
| `CacheFileForUrl` | D | Arquivo de cache pelo MD5 da URL. | `IdHTTPServer1CommandGet`, `Execute`, `TJob_IdHTTPServer1CommandGet_3.Executar` |
| `ckSrvAltIPPortaClick` | D | Grava a opção de trocar IP ou porta em caso de falha. | `ckSrvAltIPPorta.OnClick` |
| `ckSrvConectarClick` | D | Grava a opção de iniciar o servidor com o programa. | `ckSrvConectar.OnClick` |
| `DesligaServidor` | P | Desliga o servidor sem esperar 15 s pelas conexões abertas (`FDesligando`). | `btServidorClick`, `Destroy` |
| `Destroy` | D | Desliga o servidor antes de liberar o formulário. | LCL/FPC (redefinição de método herdado) |
| `DownloadExternalSlja` | D | Baixa a apresentação externa com limite de tamanho e sem seguir redirecionamentos. | `Execute` |
| `DownloadWork` | P | Progresso do download de `.slja` externo. | `DownloadExternalSlja` |
| `EnumerarInterfaces` | D | Lista as redes IPv4 ativas com o comando `ip`, no lugar da `iphlpapi`. | `btIPRedeClick` |
| `EnviaTecla` | P | `keybd_event`: entrega a tecla a `TfmIndex.TeclaRemota`. | `TJob_IdHTTPServer1CommandGet_1.Executar`, `TJob_v2Keyboard_1.Executar` |
| `escapaJson` | D | Escapa aspas, barra invertida e controles para texto JSON. | `respondeV2Ok`, `respondeV2Erro`, `v2SongSlides`, `v2Stopwatch` e mais 17 |
| `executaNaInterface` | D | Executa uma rotina na thread da interface com prazo. `False` significa prazo estourado, e a rotina ainda pode rodar depois. | `v1NaInterface`, `v2SongSlides`, `v2Stopwatch`, `v2StopwatchModo` e mais 16 |
| `ExternalCacheDir` | D | Pasta do cache de apresentações externas, no `dir_temp`. | `CacheFileForUrl` |
| `FormActivate` | D | Zera a contagem de tentativas de conexão. | evento OnActivate |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |
| `geraToken` | D | Token aleatório de cinco caracteres. | `fmIniciando.Arranca`, `bsSkinSpeedButton1Click`, `btServidorClick` |
| `IdHTTPServer1CommandGet` | D | Entrada de toda requisição: tenta a API v2, depois a v1 e por fim os arquivos de `config/server`, recusando `..` no caminho. | `IdHTTPServer1.OnCommandGet` |
| `IdHTTPServer1CommandOther` | D | Repassa para `trataApiV2(AContext, ARequestInfo, AResponseInfo)`. | `btServidorClick` |
| `IdHTTPServer1ParseAuthentication` | D | Impede o Indy de recusar o esquema `Bearer`, que a v2 valida. | `btServidorClick` |
| `IsAllowedExternalSljaUrl` | D | Aceita só URL https de `.slja` em host público. | `IdHTTPServer1CommandGet` |
| `IsPublicHostname` | D | Recusa endereços locais ou privados no `open-external`, contra SSRF. | `IsAllowedExternalSljaUrl` |
| `itemSorteioValido` | D | Recusa item vazio ou com caractere que corrompe o mapa; no port o teste é por ponto de código UTF-8. | `v2DrawAdd` |
| `LeArquivoUtf8` | P | `TFile.ReadAllText`: bytes exatos do disco. | `v2Docs` |
| `refazMapaSorteio` | D | Refaz os mapas de disponíveis e sorteados depois de alterar a lista. | `TJob_v2DrawRemove_1.Executar`, `TJob_v2DrawLimpa_1.Executar` |
| `respondeV2AcaoInvalida` | D | Erro 400 `INVALID_ACTION`: `action` ausente ou desconhecida. | `v2SongSlides`, `v2Stopwatch`, `v2DrawingNumber`, `v2Media` e mais 3 |
| `respondeV2Erro` | D | Resposta de erro da v2 com o código HTTP correspondente (400, 401, 404, 409, 500, 503…). | `v2ExigeMetodo`, `respondeV2Ocupado`, `respondeV2AcaoInvalida`, `v2SongSlides` e mais 18 |
| `respondeV2Ocupado` | D | Erro 503 `UI_BUSY`: a interface não respondeu no prazo. | `v2SongSlides`, `v2Stopwatch`, `v2StopwatchModo`, `v2StopwatchComando` e mais 15 |
| `respondeV2Ok` | D | Resposta de sucesso da v2, com `code` estável. | `v2Clock`, `v2SongSlides`, `v2Stopwatch`, `v2StopwatchModo` e mais 17 |
| `seSrvTokenExit` | D | Repassa para `fmMenu.fmIndex.gravaParam('Servidor', 'Token', seSrvToken.Text)`. | `seSrvToken.OnExit` |
| `seSrvUrlExit` | D | Retira o protocolo do endereço digitado. | `seSrvUrl.OnExit` |
| `TExecucaoInterface.Abandona` | P | Prazo estourado: o job passa a ser liberado quando a rotina terminar, sem acesso a memória liberada. | `executaNaInterface` |
| `TExecucaoInterface.Create` | D | Guarda a rotina que vai rodar na thread da interface e cria o sinal de fim. | `executaNaInterface` |
| `TExecucaoInterface.Destroy` | D | Libera o sinal quando ninguém mais usa o pedido. | LCL/FPC (redefinição de método herdado) |
| `TExecucaoInterface.Erro` | D | Mensagem da exceção ocorrida na rotina. | `executaNaInterface` (pela interface `IExecucaoInterface`) |
| `TExecucaoInterface.Espera` | D | Aguarda o fim da rotina até o prazo. | `executaNaInterface` (pela interface `IExecucaoInterface`) |
| `TExecucaoInterface.Executa` | D | Roda a rotina na thread da interface e avisa quem espera. | `Executar` |
| `TFilaExecucao.Executar` | P | Executa a rotina enfileirada segurando as referências. | `executaNaInterface` |
| `TJob_IdHTTPServer1CommandGet_1.Executar` | P | Corpo de `IdHTTPServer1CommandGet` que roda na thread da interface; no Delphi era um método anônimo. | `IdHTTPServer1CommandGet` |
| `TJob_IdHTTPServer1CommandGet_2.Executar` | P | Corpo de `IdHTTPServer1CommandGet` que roda na thread da interface; no Delphi era um método anônimo. | `IdHTTPServer1CommandGet` |
| `TJob_IdHTTPServer1CommandGet_3.Executar` | P | Corpo de `IdHTTPServer1CommandGet` que roda na thread da interface; no Delphi era um método anônimo. | `IdHTTPServer1CommandGet` |
| `TJob_v2Bible_1.Executar` | P | Corpo de `v2Bible` que roda na thread da interface; no Delphi era um método anônimo. | `v2Bible` |
| `TJob_v2BibleExibe_1.Executar` | P | Corpo de `v2BibleExibe` que roda na thread da interface; no Delphi era um método anônimo. | `v2BibleExibe` |
| `TJob_v2BibleNavega_1.Executar` | P | Corpo de `v2BibleNavega` que roda na thread da interface; no Delphi era um método anônimo. | `v2BibleNavega` |
| `TJob_v2Draw_1.Executar` | P | Corpo de `v2Draw` que roda na thread da interface; no Delphi era um método anônimo. | `v2Draw` |
| `TJob_v2DrawAdd_1.Executar` | P | Corpo de `v2DrawAdd` que roda na thread da interface; no Delphi era um método anônimo. | `v2DrawAdd` |
| `TJob_v2DrawingNumber_1.Executar` | P | Corpo de `v2DrawingNumber` que roda na thread da interface; no Delphi era um método anônimo. | `v2DrawingNumber` |
| `TJob_v2DrawLimpa_1.Executar` | P | Corpo de `v2DrawLimpa` que roda na thread da interface; no Delphi era um método anônimo. | `v2DrawLimpa` |
| `TJob_v2DrawRemove_1.Executar` | P | Corpo de `v2DrawRemove` que roda na thread da interface; no Delphi era um método anônimo. | `v2DrawRemove` |
| `TJob_v2Keyboard_1.Executar` | P | Corpo de `v2Keyboard` que roda na thread da interface; no Delphi era um método anônimo. | `v2Keyboard` |
| `TJob_v2Liturgy_1.Executar` | P | Corpo de `v2Liturgy` que roda na thread da interface; no Delphi era um método anônimo. | `v2Liturgy` |
| `TJob_v2LiturgyAbre_1.Executar` | P | Corpo de `v2LiturgyAbre` que roda na thread da interface; no Delphi era um método anônimo. | `v2LiturgyAbre` |
| `TJob_v2Media_1.Executar` | P | Corpo de `v2Media` que roda na thread da interface; no Delphi era um método anônimo. | `v2Media` |
| `TJob_v2OnlineVideos_1.Executar` | P | Corpo de `v2OnlineVideos` que roda na thread da interface; no Delphi era um método anônimo. | `v2OnlineVideos` |
| `TJob_v2OnlineVideos_2.Executar` | P | Corpo de `v2OnlineVideos` que roda na thread da interface; no Delphi era um método anônimo. | `v2OnlineVideos` |
| `TJob_v2OpenSong_1.Executar` | P | Corpo de `v2OpenSong` que roda na thread da interface; no Delphi era um método anônimo. | `v2OpenSong` |
| `TJob_v2SearchSongs_1.Executar` | P | Corpo de `v2SearchSongs` que roda na thread da interface; no Delphi era um método anônimo. | `v2SearchSongs` |
| `TJob_v2SongSlides_1.Executar` | P | Corpo de `v2SongSlides` que roda na thread da interface; no Delphi era um método anônimo. | `v2SongSlides` |
| `TJob_v2SongSlides_2.Executar` | P | Corpo de `v2SongSlides` que roda na thread da interface; no Delphi era um método anônimo. | `v2SongSlides` |
| `TJob_v2Stopwatch_1.Executar` | P | Corpo de `v2Stopwatch` que roda na thread da interface; no Delphi era um método anônimo. | `v2Stopwatch` |
| `TJob_v2StopwatchComando_1.Executar` | P | Corpo de `v2StopwatchComando` que roda na thread da interface; no Delphi era um método anônimo. | `v2StopwatchComando` |
| `TJob_v2StopwatchModo_1.Executar` | P | Corpo de `v2StopwatchModo` que roda na thread da interface; no Delphi era um método anônimo. | `v2StopwatchModo` |
| `TJobV1Interface.Executar` | P | Executa a rotina enfileirada segurando as referências. | `v1NaInterface` |
| `trataApiV2` | D | Porta de entrada da v2: confere rota, CORS e token; devolve `True` se respondeu. | `IdHTTPServer1CommandGet`, `IdHTTPServer1CommandOther` |
| `TrazParaFrente` | P | `SetForegroundWindow`: traz a janela à frente pelo LCL. | `TJob_IdHTTPServer1CommandGet_1.Executar`, `TJob_v2Keyboard_1.Executar` |
| `TThreadDownloadExt.AbreNaUi` | P | Abre o arquivo baixado, na thread da interface. | `Execute` |
| `TThreadDownloadExt.Create` | D | Cria e inicia a thread que baixa uma apresentação externa. | `IdHTTPServer1CommandGet` |
| `TThreadDownloadExt.Execute` | P | Baixa o arquivo fora da interface. | LCL/FPC (redefinição de método herdado) |
| `v1NaInterface` | P | API v1 executada na thread da interface (antes mexia na tela pela thread do Indy). | `IdHTTPServer1CommandGet` |
| `v2Acao` | D | Parâmetro `action` normalizado. | `v2SongSlides`, `v2Stopwatch`, `v2DrawingNumber`, `v2Media` e mais 3 |
| `v2Bible` | D | Consulta versões, livros, capítulos e versículos direto no banco. | `v2Despacha` |
| `v2BibleExibe` | D | Projeta um versículo, preparando a Bíblia se a aba não foi aberta. | `v2Bible` |
| `v2BibleNavega` | D | Versículo anterior ou seguinte. | `v2Bible` |
| `v2Clock` | D | Data e hora; não passa pela interface. | `v2Despacha` |
| `v2Despacha` | D | Encaminha cada rota da v2 à sua rotina. | `trataApiV2` |
| `v2Docs` | D | Página de documentação da API, única rota que não responde JSON. | `v2Despacha` |
| `v2Draw` | D | Rota unificada do sorteio: lista, sorteia, adiciona, remove e limpa. | `v2DrawingNumber` |
| `v2DrawAdd` | D | Adiciona item ou intervalo ao sorteio. | `v2DrawingNumber` |
| `v2DrawingNumber` | D | Sorteio de números; informa `drawing` em vez de prender a thread. | `v2Despacha` |
| `v2DrawLimpa` | D | Reinicia ou esvazia o sorteio sem a confirmação da tela, que travaria a interface. | `v2DrawingNumber` |
| `v2DrawRemove` | D | Remove um item do sorteio; não existe na tela. | `v2DrawingNumber` |
| `v2ExigeMetodo` | D | Recusa método HTTP diferente do exigido; ações só por POST. | `v2SongSlides`, `v2Stopwatch`, `v2DrawingNumber`, `v2Docs` e mais 8 |
| `v2Keyboard` | D | Envia uma tecla ao programa. | `v2Despacha` |
| `v2Liturgy` | D | Consulta a liturgia de um dia, inclusive a Avulsa. | `v2Despacha` |
| `v2LiturgyAbre` | D | Abre um item pelo mesmo manipulador do clique do operador. | `v2Liturgy` |
| `v2LiturgyDiaDoItem` | D | Acha o dia de um item, incluindo a Avulsa. | `TJob_v2LiturgyAbre_1.Executar` |
| `v2Media` | D | Estado e comandos do player interno. | `v2Despacha` |
| `v2OnlineVideos` | D | Lista canais, playlists e vídeos e abre um vídeo. | `v2Despacha` |
| `v2OpenSong` | D | Abre uma música pelo id, com ou sem áudio. | `v2Despacha` |
| `v2PaginaInterna` | D | Reconhece a página do próprio servidor aberta no computador, dispensada do token; confere IP e `Origin`. | `trataApiV2` |
| `v2Param` | D | Lê o parâmetro da URL decodificando como UTF-8; com o padrão do Indy, "coração" chegava corrompido. | `IdHTTPServer1CommandGet`, `v2TokenValido`, `v2Acao`, `v2SongSlides` e mais 12 |
| `v2SearchSongs` | D | Busca músicas com consulta própria por requisição. | `v2Despacha` |
| `v2SongSlides` | D | Slide atual da música e os comandos próximo, anterior e fechar. | `v2Despacha` |
| `v2Stopwatch` | D | Estado e comandos do Cronômetro. | `v2Despacha` |
| `v2StopwatchComando` | D | Iniciar, pausar e zerar, sem alternar: repetir o comando não muda o estado. | `v2Stopwatch` |
| `v2StopwatchModo` | D | Troca entre contagem crescente e decrescente, zerando. | `v2Stopwatch` |
| `v2TokenValido` | D | Valida o token do cabeçalho `Bearer` ou do parâmetro. | `trataApiV2` |
| `versaoBiblia` | D | Versão da Bíblia em uso, ou a primeira do banco. | `TJob_v2Bible_1.Executar` |

#### fmQRCode

Gera a imagem do QR Code dos links de transmissão. Usa a `DelphiZXingQRCode`, de terceiros.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `desenhaQRCode` | D | Gera o QR Code em bitmap com a unit `DelphiZXingQRCode`. | `mostraQRCode` |
| `mostraQRCode` | D | Janela com o QR Code do endereço, montada por código. | `fmTransmitir.btQRCodeClick` |

#### uHttpClient

GET e POST por HTTPS. `TFPHTTPClient` com o OpenSSL 3 do sistema; o Indy só carrega o 1.0.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `AplicaToken` | P | Cabeçalhos `Api-Token` e `User-Agent` iguais aos do Indy do Delphi. | `HttpGet`, `HttpPostForm` |
| `HttpGet` | P | GET HTTPS com nova tentativa. | `fmHelp.tmrCarregaTimer`, `fmMenu.carregaParams`, `uBaixaCatalogo.Execute` |
| `HttpPostForm` | P | POST de formulário. | `fmMenu.carregaParams` |

#### uRede

Teste real de conexão à internet. Rota padrão e TCP com prazo, sem DNS; resultado guardado por 10 s.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `ConectaTcp` | P | Conexão TCP não bloqueante com prazo (`select`). | `TemConexaoInternet` |
| `TemConexaoInternet` | P | Rota padrão e TCP na porta 443 de 1.1.1.1, 8.8.8.8 ou 9.9.9.9 (pelo IP, sem DNS); resultado guardado por 10 s. | `fmMenu.InternetGetConnectedState` |
| `TemRotaPadrao` | P | Há rota padrão em `/proc/net/route`. | `TemConexaoInternet` |

#### fmAtualiza

Janela que baixa banco, músicas e demais arquivos. Cada arquivo é baixado em temporário e trocado no fim.

Classes: `TfAtualiza` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `baixaArquivo` | D | Baixa um arquivo por HTTPS, com duas tentativas e cancelamento. | `http_baixa` |
| `bancoTemUrlDownload` | D | Confere se o banco baixado tem `URL_DOWNLOAD` antes de aceitá-lo. | `http_baixa` |
| `BombaUI` | P | Processa mensagens no máximo a cada 50 ms durante o download. | `httpWork`, `httpPump` |
| `btCancelarClick` | P | Cancela o download e zera as barras. | `btCancelar.OnClick` |
| `CopiaArquivo` | P | Copia um arquivo, no lugar do `CopyFile` do Windows. | `http_baixa` |
| `EsperaComUI` | P | Espera alguns milissegundos sem travar a interface. | `baixaArquivo`, `IniciaDownload` |
| `FormActivate` | D | Inicia o download uma única vez, por chamada assíncrona, para a janela aparecer antes. | evento OnActivate |
| `FormClose` | D | Cancela o temporizador e as chamadas pendentes. | evento OnClose |
| `FormCreate` | D | Cria as listas de arquivos e de falhas, que os chamadores leem depois. | evento OnCreate |
| `getParametros` | P | Baixa os parâmetros publicados, por HTTPS com o OpenSSL 3 do sistema. | `IniciaDownload` |
| `http_baixa` | D | Baixa a lista de arquivos, um a um, com temporário e troca; registra as falhas. | `IniciaDownload` |
| `httpPump` | P | Evento do cliente HTTP; chama `BombaUI` a cada bloco recebido. | `getParametros` |
| `httpWork` | D | Atualiza a barra de progresso e mantém a tela viva durante o download. | `baixaArquivo` |
| `IniciaDownload` | P | Prepara a tela, busca os parâmetros e chama `http_baixa`; entra pela fila para não disparar ao fechar uma caixa de mensagem. | `FormActivate` |
| `tmrFechaTimer` | D | Repassa para `fAtualiza.Close`. | `tmrFecha.OnTimer` |
| `urlParaCaminhoLocal` | D | Traduz o caminho local pedido para a URL de download; o banco tem endereço próprio. | `http_baixa` |

#### fmNovaVersao

Aviso de nova versão e download do instalador. O caminho do instalador ainda é montado com `\` e o instalador é o do Windows: no Linux o download não tem uso prático.

Classes: `TfNovaVersao` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `bsSkinButton2Click` | D | Repassa para `close`. | `bsSkinButton2.OnClick` |
| `bsSkinButton3Click` | D | Começa o download da nova versão. | `bsSkinButton3.OnClick` |
| `FormActivate` | D | Estado inicial da janela. | evento OnActivate |
| `FormCreate` | D | Carrega o ícone e apaga instaladores antigos de `setup\Output`. | evento OnCreate |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |
| `InternetGetConnectedState` | P | Devolve `True` (`TODO UNIX`); o download acusa a falha. | `bsSkinButton3Click` |
| `Timer1Timer` | D | Baixa o instalador indicado pela web, abre-o e fecha o programa; é o fluxo do Windows. | `Timer1.OnTimer` |

#### fmHelp

Ajuda e novidades da versão. O HTML vira texto, porque o LCL não tem `TWebBrowser`.

Classes: `TfHelp` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `bsSkinButton1Click` | D | Repassa para `Close`. | `bsSkinButton1.OnClick` |
| `bsSkinButton2Click` | D | Abre a ajuda on-line no navegador. | `bsSkinButton2.OnClick` |
| `DecodificaEntidades` | P | Troca entidades HTML pelos caracteres. | `HtmlParaTexto` |
| `FormActivate` | D | Agenda o carregamento da ajuda na primeira abertura. | `fmIniciando.Arranca`; evento OnActivate |
| `FormKeyUp` | P | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |
| `HtmlParaTexto` | P | Converte a página de ajuda em texto, porque o LCL não tem o `TWebBrowser`. | `tmrCarregaTimer` |
| `Quebra` | P | Acrescenta uma quebra de linha ao texto convertido. | `HtmlParaTexto` |
| `RemoveBloco` | P | Remove um bloco inteiro do HTML, como `<script>`. | `HtmlParaTexto` |
| `tmrCarregaTimer` | P | Repassa as teclas ao `fmIndex`; carrega a página. | `tmrCarrega.OnTimer` |

#### uArquivosWeb

Caminhos dos arquivos baixados e conversão das barras do banco.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `caminhoDoSistema` | P | Caminho do banco (com `\`) para o separador local. | `fmAtualiza.http_baixa`, `fmMenu.abreArquivoMusica`, `fmMenu.bsSkinButton44Click` |
| `codificaCaminhoURL` | D | Codifica um caminho mantendo as barras. | `urlDoArquivo` |
| `codificaSegmentoURL` | D | Codifica um trecho de URL em UTF-8, byte a byte. | `codificaCaminhoURL` |
| `urlDoArquivo` | D | Junta base e caminho numa URL válida. | `fmAtualiza.urlParaCaminhoLocal` |

#### fmArquivosFalta

Verifica e baixa os arquivos que faltam.

Classes: `TfArquivosFalta` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `btBaixaClick` | D | Baixa os arquivos marcados pelo `fmAtualiza`. | `verificaArquivos`; `btBaixa.OnClick` |
| `btDesmarcarTodosClick` | P | Desmarca todos os arquivos. | `btDesmarcarTodos.OnClick` |
| `btFecharClick` | P | Fecha; durante a varredura, pede o cancelamento antes. | `btFechar.OnClick` |
| `btInverterClick` | P | Inverte a marcação. | `btInverter.OnClick` |
| `btMarcarTodosClick` | P | Marca todos os arquivos. | `btMarcarTodos.OnClick` |
| `btVerificaClick` | D | Repassa para `verificaArquivos()`. | `btVerifica.OnClick` |
| `dadosDoArquivo` | D | Existência e tamanho do arquivo com uma só chamada `stat`. | `verificaArquivos` |
| `FormActivate` | D | Verifica uma vez ao abrir; recuperar o foco não repete. | evento OnActivate |
| `FormClose` | P | Zera o estado da sessão e esvazia a lista, porque o formulário é reaproveitado. | evento OnClose |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |
| `InternetGetConnectedState` | P | Devolve `True` (`TODO UNIX`); o download acusa a falha. | `btBaixaClick` |
| `limpaLista` | P | Esvazia a lista com o controle escondido; visível, o Qt refaz o layout a cada item e a janela congela. | `btBaixaClick`, `FormClose`, `verificaArquivos` |
| `mostraProgresso` | D | Atualiza texto e barra durante a verificação. | `verificaArquivos` |
| `pnlTopoMouseDown` | P | Arrasta a janela sem borda (`QWindow_startSystemMove`). | `pnlTopo.OnMouseDown` |
| `QWidget_windowHandle` | P | Obtém a janela Qt do widget, direto da biblioteca, porque a ligação do Lazarus não a expõe. | `fmArquivosExcesso.pnlTopoMouseDown`, `pnlTopoMouseDown`, `fmMenu.IniciaRedimensionamento`, `fmMenu.pnlfmBarraTituloFormMouseDown` e mais 2 |
| `QWindow_startSystemMove` | P | Pede ao gerenciador de janelas que inicie o arraste da janela sem borda. | `fmArquivosExcesso.pnlTopoMouseDown`, `pnlTopoMouseDown`, `fmMenu.pnlfmBarraTituloFormMouseDown` |
| `tmrFechaTimer` | D | Fecha a janela quando não há nada em falta. | evento OnTimer |
| `verificaArquivos` | D | Compara `ARQUIVOS_SISTEMA` com o disco e lista os ausentes e os desatualizados; aceita `.mp3` no lugar de `.opus`. | `btVerificaClick`, `FormActivate` |

#### fmArquivosExcesso

Verifica e apaga arquivos que o banco não conhece.

Classes: `TfArquivosExcesso` (de `TForm`).

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `ArquivoProtegido` | P | Nunca oferece o banco (`database.db`, `-journal`...) nem o `file.ja` da transmissão. | `btApagaClick`, `listaArquivos` |
| `btApagaClick` | D | Apaga os arquivos marcados, com confirmação; nunca os protegidos nem os de fora da pasta de dados. | `btApaga.OnClick` |
| `btDesmarcarTodosClick` | P | Desmarca todos os arquivos. | `btDesmarcarTodos.OnClick` |
| `btFecharClick` | P | Fecha; durante a varredura, pede o cancelamento e fecha ao terminar. | `btFechar.OnClick` |
| `btInverterClick` | P | Inverte a marcação. | `btInverter.OnClick` |
| `btMarcarTodosClick` | P | Marca todos os arquivos. | `btMarcarTodos.OnClick` |
| `btVerificaClick` | D | Repassa para `verificaArquivos()`. | `btVerifica.OnClick` |
| `carregaReferenciados` | P | Monta a lista dos arquivos que o banco conhece, aceitando o `.mp3` no lugar do `.opus`. | `verificaArquivos` |
| `FormActivate` | D | Verifica uma vez ao abrir; recuperar o foco não repete. | `fmIniciando.Arranca`; evento OnActivate |
| `FormDestroy` | P | Libera a lista de caminhos. | evento OnDestroy |
| `FormKeyUp` | D | Repassa a tecla ao tratamento global de `TfmIndex.FormKeyUp`. | evento OnKeyUp |
| `FormShow` | P | Pede a varredura, que roda uma vez por abertura. | evento OnShow |
| `listaArquivos` | D | Percorre a pasta de dados com limite de profundidade e remove pastas vazias. | `verificaArquivos` |
| `pnlTopoMouseDown` | P | Arrasta a janela sem borda (`QWindow_startSystemMove`). | `bsSkinPanel2.OnMouseDown` |
| `Raiz` | P | Pasta `config/`, com barra final. | `btApagaClick`, `carregaReferenciados`, `verificaArquivos` |
| `Respira` | P | Processa mensagens a cada 200 passos, para a varredura não travar a tela. | `listaArquivos`, `carregaReferenciados` |
| `tmrFechaTimer` | D | Fecha a janela depois da mensagem final. | evento OnTimer |
| `verificaArquivos` | D | Compara o disco com `ARQUIVOS_SISTEMA` e lista o que o banco não conhece; pode ser cancelada. | `btApagaClick`, `btVerificaClick`, `FormActivate` |

#### uApagaPasta

Apaga uma pasta sem seguir links simbólicos. Evita apagar arquivos do usuário fora da pasta.

| Rotina | Origem | O que faz e por quê | Onde é usada |
|---|---|---|---|
| `ApagaConteudoPasta` | P | Apaga o conteúdo (e, se pedido, a pasta) usando `lstat`: um link simbólico é removido sem seguir o destino. | `fmMenu.RecursiveDelete` |

## 7. Rotinas sem uso atual

Em 15/12/2026 as rotinas mortas herdadas do Delphi saíram do código (27 do
`fmMenu`, as imitações `GetFileVersionInfoSize`, `GetFileVersionInfo`,
`VerQueryValue`, `InternetOpen` e `SystemParametersInfo`, e mais
`fmMusica.AplicaIconeJanela`, `DBGrid1DrawColumnCell`, `IsNumeric`,
`MedeQuebraTexto`, `uLiturgia.comoIni`, `TDBCardGrid.ScrollChanged` e
`fmAtualiza.InternetGetConnectedState`). Antes de cada remoção foi confirmado
que nada as chama, nem no `.lfm`, nem por nome (RTTI), nem em bloco
`{$IFDEF MSWINDOWS}`.

Ficaram, de propósito:

| Unit | Rotinas | Por que ficam |
|---|---|---|
| `bass` | `BASS_MusicLoad`, `BASS_SPEAKER_N`, `BASS_StreamCreateURL` | Declarações da biblioteca BASS: a unit espelha a API, não é código do programa. |
| `fmMenu` | `RolaSozinho` | Só o gancho de roda do Windows (`{$IFDEF MSWINDOWS}`) a usa. |
| `fmStubs` | todos os métodos de `TfmIndexStub`, exceto a criação | O `fmIndex` substituto ainda é criado e usado por outras units; mexer nisso vai além da limpeza. |
| `uMediaPlayer` | `Resume` | Faz parte da API pública do `TMediaPlayer` (como no VCL). |

## 8. Como manter este documento

- Rotina nova ou renomeada: acrescente a linha na tabela da unit, com propósito
  e chamadores. No `fmMenu`, use a seção do assunto.
- Unit nova: inclua no [mapa](#2-mapa-das-units) e abra uma seção no inventário.
- Diferença nova em relação ao Delphi: explique o motivo na
  [REFERENCIA](REFERENCIA_PORT_QT6.md), não aqui.
- Mudou a versão do oficial acompanhada: revise a coluna Origem e a
  [PARIDADE](PARIDADE.md).
