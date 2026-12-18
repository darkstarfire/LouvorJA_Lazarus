> Esta é a documentação técnica. A página de apresentação está em [README.md](../README.md).

# LouvorJA — port Lazarus/LCL (Qt6): documentação técnica

Port do [LouvorJA](https://github.com/louvorja/desktop), feito originalmente em
Delphi/VCL e só para Windows, para Free Pascal/Lazarus. O objetivo é rodar
nativamente no Linux (X11 e Wayland) com o mesmo comportamento do original. O
código específico de Windows fica separado por `{$IFDEF}`.

**Estágio:** o port já é usado no Linux para as funções do dia a dia de um
culto (coletâneas, Bíblia, liturgia, projeção, áudio, vídeo e controle
remoto). Todos os formulários do Delphi foram portados, a interface foi
auditada tela a tela contra os `.dfm` (2026-12-07) e ajustada para os
estilos Fusion, Kvantum e Breeze (2026-12-08). A versão acompanhada do
oficial é a 27.2.0.0 (`39213cc`, dezembro de 2026), sem commits do oficial
por portar; o pacote do `install.sh` sai como 27.2.188 (número do banco).
Documentação conferida com o código em 2026-12-16 (commit `9dbfb51`). O que
ainda difere ou precisa de conferência no ambiente real está em
[Limitações conhecidas](#limitações-conhecidas). Só o Linux x86_64 com o
widgetset Qt6 é testado. O código para Windows existe, mas não é validado.

| Documento | Conteúdo |
|---|---|
| [docs/COMPILACAO.md](COMPILACAO.md) | como instalar as dependências, compilar, executar e empacotar |
| [docs/PARIDADE.md](PARIDADE.md) | situação de cada módulo em relação ao Delphi, métricas de memória e pendências |
| [docs/ARQUITETURA_E_ROTINAS.md](ARQUITETURA_E_ROTINAS.md) | **comece por aqui para mexer no código:** camadas, mapa das units, fluxos, threads e o propósito e o uso de cada rotina |
| [docs/ROTINAS_FMMENU.md](ROTINAS_FMMENU.md) | o mesmo inventário para a janela principal (`fmMenu`), por assunto |
| [docs/REFERENCIA_PORT_QT6.md](REFERENCIA_PORT_QT6.md) | por que o port difere do Delphi: motivo de cada adaptação, fluxos críticos e armadilhas do Qt6/Linux |
| [ANDAMENTO.md](../ANDAMENTO.md) | diário do port: decisões, armadilhas do FPC/LCL e histórico por etapa |
| [devtools/README.md](../devtools/README.md) | ferramentas de conversão `.dfm` → `.lfm` |
| [docs/patches/](patches/) | alterações testadas e guardadas sem aplicar (ex.: aba contextual na barra de título) |

## Módulos

| Módulo | Situação no port |
|---|---|
| Coletâneas, Hinário, Músicas por Categorias, Localizar Músicas, Busca Rápida | em paridade; "Reproduzir Todas" avança os slides em todas as músicas do álbum (2026-12-15) |
| Projeção de músicas: slides, Tela do Operador, tela de Retorno, playback, áudio (BASS) | em paridade |
| Bíblia e Busca Bíblica: projeção, busca com acentos, troca de versão | em paridade; blocos de livros, capítulos e versículos no tamanho do Delphi e títulos dos painéis (2026-12-15); Busca Bíblica abre como no Delphi e sem gasto de CPU depois de uma busca (2026-12-16) |
| Liturgia semanal e Avulsa: marcação do dia, Copiar Selecionados, Anotações em RTF, pacotes `.llja` | em paridade |
| Utilitários: cronômetros, relógio, sorteio, painel dinâmico, Texto Interativo com formatação | em paridade |
| Player de arquivos (áudio no BASS; vídeo local e `.webm` no `mpv`, em tela cheia no monitor escolhido) | funcionando, com outro motor (o Delphi usa o MCI do Windows) |
| Vídeos On-line e Coletâneas On-line (`mpv` + `yt-dlp`, com pré-carregamento) | funcionando, com outro motor; a mais que o Delphi, mostra o tempo do vídeo e trata transmissões ao vivo |
| Transmitir e controle remoto (servidor HTTP/WebSocket via Indy, API v1/v2) | em paridade |
| Favoritos, Configurações (Opções), Identificar Monitores, vários monitores | em paridade; Opções com o layout do Delphi e a escolha "Tema do sistema" (estilo e cores do desktop, 2026-12-15) |
| Editor de Slides (criar/editar slides de músicas) | portado por completo (edição, formatação, áudio com gravação dos tempos, importar texto, `.slja` compatível com o Delphi, projeção); teste prático e troca de `.slja` com o Delphi no Windows pendentes |
| Itens Agendados (lista e editor) | em paridade: salvar, excluir, seletor de arquivo, XML compatível com o Delphi e calendários como no original |
| Verificar arquivos em excesso / em falta | em paridade: consulta o banco (`qrVERIFICA`), com proteções extras para não apagar o banco |
| Interface (layout e textos) | auditada contra os `.dfm`: faixas de botões como os `TGridPanel` do Delphi, textos e acentos restaurados; sem corte nem sobreposição no Fusion, Kvantum e Breeze; abas unidas ao conteúdo em todas as telas (2026-12-15); botões pequenos do ribbon e barras de status como no Delphi (2026-12-16) |
| Barra de título | em paridade, com uma diferença deliberada: o título fica sempre no meio da janela e o rótulo de aba contextual do Delphi não é exibido (o nome da aba já está no título; a implementação ficou guardada em [`docs/patches/`](patches/aba_contextual.patch)) |

"Em paridade" quer dizer que o módulo foi comparado rotina a rotina com o
Delphi e testado no programa. O detalhamento, com a data e o commit de cada
validação, está em [docs/PARIDADE.md](PARIDADE.md).

## Compilar e executar (resumo)

Precisa de FPC 3.2.x, Lazarus 4.x com o widgetset **qt6**, o pacote `indylaz`
e a `libQt6Pas`. O guia completo está em [docs/COMPILACAO.md](COMPILACAO.md).

```bash
git clone https://github.com/darkstarfire/LouvorJA_Lazarus.git
cd LouvorJA_Lazarus
# copie para cá a pasta config/ de uma instalação do LouvorJA (banco, músicas, imagens)
lazbuild --ws=qt6 LouvorJA.lpi
./LouvorJA
```

Para tocar vídeos é preciso ter o `mpv`. O `yt-dlp` também é necessário para
os vídeos do YouTube, e o próprio programa pode baixá-lo pela tela de Opções.
O áudio usa o BASS (`libbass.so` e `libbassopus.so`, que já estão no
repositório).

## Limitações conhecidas

A lista completa, em ordem de impacto, está em
[docs/PARIDADE.md](PARIDADE.md#pendências-registradas). As principais:

- **Editor de Slides:** faltam os testes manuais e a ida e volta de um
  `.slja` com o Delphi no Windows.
- **Conferência no KDE real:** parte do roteiro da auditoria visual já foi
  conferida pelo usuário com o Kvantum; o resto foi validado no Xvfb nos três
  estilos ([roteiro](PARIDADE.md#conferência-visual-pendente-no-kde-real)).
- Em janela muito estreita, o título da barra é cortado sem "…" (o Qt6 não
  desenha a reticência do `TextRect`).
- O calendário da Liturgia não mostra em negrito os dias com eventos (o
  `TCalendar` do LCL não tem `BoldDays`).
- O `install.sh` não registra o tipo de arquivo `.llja` no sistema.
- Diferenças visuais pequenas: botões grandes do ribbon com texto longo não
  quebram em duas linhas e detalhes das Opções
  ([lista](PARIDADE.md#pendências-registradas)).
- "Atualizar Coletânea" procura sem mostrar andamento, e a janela de nova
  versão baixa o instalador do Windows; no Linux, atualize pelo pacote do
  `install.sh`.
- As rotinas sem uso herdadas do Delphi saíram em 2026-12-15; as poucas que
  ficaram têm o motivo [registrado](ARQUITETURA_E_ROTINAS.md#7-rotinas-sem-uso-atual).
- O `fmMenu.pas` não tem mais `TODO UNIX`: o que é limitação de plataforma
  está explicado em notas `{ Port: ... }`. Restam 3 marcações em outras units
  ([lista](REFERENCIA_PORT_QT6.md#92-pontos-em-aberto-todo-unix)).

## Peculiaridades do port

O detalhamento, com o motivo de cada adaptação, está em
[docs/REFERENCIA_PORT_QT6.md](REFERENCIA_PORT_QT6.md). Em resumo:

- **Altura dos controles depende do estilo do Qt.** No Delphi campos e combos
  tinham 19–20 px; no Qt6 o combo tem 23 px no Fusion, 28 px no Kvantum e
  32 px no Breeze. Os painéis que eram de posição fixa recalculam o layout no
  redimensionamento (`uGradeDelphi`, `OrganizaLinhas`). Toda mudança de
  interface é testada nos três estilos.
- **Tema:** por padrão o programa usa o Fusion com paleta própria; em
  Opções dá para escolher o Kvantum ou o "Tema do sistema" (estilo e cores
  do desktop). Vale ao reiniciar.
- **Barra de título própria:** a janela não tem borda do sistema; a barra,
  os botões e o título são desenhados pelo programa.
- **Vídeo no `mpv`** no lugar do MCI do Windows, controlado por socket IPC
  numa thread. O encerramento roda em segundo plano (`TEncerraMpv`) para a
  tela não travar ao fechar o vídeo.
- **Heap do FPC entre threads:** memória liberada por outra thread espera
  numa fila do heap da thread principal. Por isso o heap em uso parece
  crescer ~4 kB a cada vídeo fechado, sem acumular nem aparecer no
  `heaptrc`.
- **Transmissão ao vivo:** o `mpv` informa como duração a janela de DVR do
  YouTube; o programa detecta a duração que muda sozinha e mostra "Ao vivo".
- **Procedimentos anônimos** do Delphi (o FPC 3.2 não tem) viraram classes
  `TJob_<rotina>_<n>`.
- **Bibliotecas:** `libbass.so`/`libbassopus.so` vêm no repositório; a
  `libQt6Pas` precisa ser da mesma versão das units qt6 do Lazarus e vai no
  pacote do `install.sh` junto com as dependências do Qt6 e, se instalado, o
  Kvantum e a `libsqlite3`; OpenSSL 3, `mpv` e `yt-dlp` vêm do sistema (o
  `yt-dlp` também pode ser baixado pelo programa).
- **Wayland:** o programa roda pelo XWayland, porque no Wayland nativo não
  pode posicionar as janelas de projeção.

## Estrutura

Os fontes ficam todos na raiz, como no projeto Delphi, com os mesmos nomes de
unit do original.

| Arquivos | Papel |
|---|---|
| `LouvorJA.lpr`, `LouvorJA.lpi` | programa e projeto Lazarus |
| `fmIniciando` | tela de abertura: lê a configuração, cria os formulários e traz os ganchos de teste (`LOUVORJA_OPEN`) |
| `fmMenu` | janela principal (`TfmIndex`): menu, abas e quase toda a lógica herdada do Delphi |
| `dmComponentes` | data module (`TDM`): SQLite (SQLdb), consultas, listas de imagens |
| `fmMusica`, `fmMusicaOperador`, `fmMusicaRetorno` | projeção da música, Tela do Operador e tela de Retorno |
| `fmLiturgia`, `fmCopiaLiturgiaDia`, `uLiturgia*` | liturgia: modelo, JSON, cópia entre dias e pacote `.llja` |
| `fmMonitor*` | telas de projeção (Bíblia, cronômetros, relógio, sorteio, texto interativo...) |
| `fmPlayer`, `fmVideoOn`, `uAtualizaYtDlp`, `uBaixaCatalogo`, `uGradeVideos` | player de arquivos e vídeos on-line (`mpv`/`yt-dlp`) |
| `fmTransmitir` | servidor de transmissão e controle remoto (Indy) |
| `uTextoRico` | formatação rica (RTF compatível com o Delphi) nos editores Qt6 |
| `uAreaUtil`, `uPlataformaQt` | monitores, área útil e escolha de X11/XWayland |
| `uRede`, `uHttpClient`, `uArquivosWeb` | conexão, HTTP(S) e caminhos de arquivos baixados |
| `dbcardgrid` | `TDBCardGrid`, substituto do `TDBCtrlGrid` (grade de cartões) |
| `uMediaPlayer`, `bass.pas` | substituto do `TMediaPlayer` (MCI) sobre o BASS |
| `uMensagens`, `uTraducaoLCL` | perguntas Sim/Não e textos do LCL/Qt em português |
| `uTema`, `uContraste`, `uCamposEstilo` | tema padrão, Kvantum ou do sistema, contraste dos textos e campos na medida do layout em qualquer estilo |
| `uControlesDelphi`, `uRibbonRolagem`, `uPainelFormatar` | ribbon, setas de rolagem e painéis "Formatar..." com o desenho do Delphi |
| `uAbasSemJanela` | evita a janela provisória que o LCL abria ao medir as abas |
| `uProgressoLongo` | janela de andamento dos pacotes `.llja` grandes |
| `uGradeDelphi` | refaz o layout dos `TGridPanel` do Delphi (linhas e colunas em pixels ou porcentagem) |
| `uInstanciaUnica` | impede duas instâncias abertas |
| `fmStubs` | tipo `TDiasArray` e um esboço antigo do `fmIndex`, hoje sem uso |
| `server/` | páginas do controle remoto, do espelho e da API, servidas a partir de `config/server` |
| `fontes/` | fontes D-DIN usadas nos slides |
| `install.sh` | gera o pacote `.tar.gz` para distribuir |
| `devtools/` | scripts da conversão Delphi → Lazarus |

Não vão para o repositório: `config/` (dados do LouvorJA), `lib/` (units
compiladas), o executável e os arquivos `*.db-journal`.

## Convenções do port

- Comentários `{ Port: ... }` explicam onde e por que o código diverge do
  Delphi. `TODO UNIX` marca o que ainda não tem equivalente.
- O código de plataforma fica em `{$IFDEF MSWINDOWS}`/`{$IFNDEF MSWINDOWS}`.
  Nada é escrito só para X11 ou só para Wayland.
- Caminhos usam `PathDelim`. Os caminhos vindos do banco (com `\` do
  Windows) passam por `caminhoDoSistema`.
- Perguntas Sim/Não usam `PerguntaSimNao`. Em mensagens com texto acentuado
  mais uma variável, use `PChar(string(...))`: o `fmMenu.pas` tem BOM UTF-8 e,
  sem a conversão, a caixa mostra só a primeira letra.
- Regra de trabalho: só se altera o que for comprovadamente melhor; sem
  vazamentos de memória nem processos residuais; build limpo, sem avisos
  novos além dos conhecidos.
- Commits: título `AAAA-MM-DD HH:MM — Resumo` e corpo em português com
  Problema / Causa / Correção / Testes.

## Licença das fontes

As fontes D-DIN em `fontes/` estão sob a OFL (`fontes/LICENCA-D-DIN-OFL.txt`).
