# Paridade com o Delphi e confiabilidade

Situação de cada módulo do port em relação ao LouvorJA Delphi (fonte de
referência: `louvorja/desktop`, versão 27.2.0.0), conferida até
2026-12-16 (commit `9dbfb51`). Tudo o que está commitado foi conferido pelo
usuário no KDE antes do envio. As alterações da tarde de 16/12 ("Procurar
Atualizações" com andamento e três detalhes visuais) foram validadas no Xvfb
e commitadas às 12:25, com o commit liberado pelo usuário.

Sincronia com o oficial: acompanha até `39213cc` (2026-12-13, versão
27.2.0.0, tag `v27.2`), sem commits por portar (o `origin/main` do oficial
continuava em `39213cc` em 2026-12-16). As duas melhorias de outubro que faltavam
entraram em `8b5663e` (2026-12-15): pergunta única para arquivos em falta ao
abrir uma música (`9335e55`) e setas em Localizar Músicas (`acfca25`),
conferidas pelo usuário no KDE. Dezembro está completo: pacote
da Avulsa (`cb50323`), janela de progresso (`cbc3bab`), desempenho da
liturgia (`43856d0`), API v2 até `37022fa` (`711a25b`) e a versão do
executável. `3a7ea06` foi descartado (o `TUnZipper` já extrai direto para
arquivo) e `e773db8` não foi preciso (o Copiar Selecionados do port já copia
o arquivo para `liturgias/arquivos`).

Os módulos marcados como **em paridade** foram comparados rotina a rotina com
o Delphi e testados no programa:

- **Teste isolado:** Xvfb com cópias dos dados, sem tocar na configuração real
  do usuário.
- **Teste real:** feito pelo usuário no programa com os dados de verdade.

Quando o comportamento difere do Delphi por limitação do Linux/Qt6, a
diferença está escrita na linha do módulo.

## Legenda

| Situação | Significado |
|---|---|
| **em paridade** | mesmo comportamento do Delphi, validado |
| **outro motor** | mesmo resultado para o usuário, por outro caminho técnico (ex.: `mpv` no lugar do MCI do Windows) |
| **simplificado** | a tela existe, mas parte da lógica ainda não foi portada |

## Módulos

| Módulo | Situação | Validação (commit) | Observações |
|---|---|---|---|
| Coletâneas, Hinário, Hinário 1996, Músicas por Categorias | em paridade | `06ac12a`, `8b5663e`, `98742cc` | barra de rolagem duplicada removida; ESC durante a projeção; listas dos Hinários como no Delphi (sem moldura, seleção cinza, roda do mouse rola a lista); "Reproduzir Todas" avança os slides da 2ª música em diante (`98742cc`, conferido pelo usuário no KDE) |
| Localizar Músicas e Busca Rápida | em paridade | `06ac12a`, `8b5663e` | buscas com acento ("ção", "CORAÇÃO"); vazamento do ícone PB corrigido; setas ↑/↓ no campo percorrem os resultados (oficial `acfca25`) |
| Arquivos em falta ao abrir uma música | em paridade | `8b5663e` | uma pergunta por abertura: "Verificar tudo", "Baixar esta" ou "Não baixar" (oficial `9335e55`); pela API, `open-song` responde `UI_BUSY` enquanto o operador não decide |
| Coletâneas Personalizadas | em paridade | `06ac12a`, `7e978ce` | filtros do `TBufDataset` refeitos com `OnFilterRecord` (o FPC não aceita `LIKE`); cartões com capa (`TCardAlbum`) e capa na lista de músicas; a lista gravada volta ao reiniciar (antes o `LoadFromFile` do dataset aberto não lia nada) |
| Projeção de música, Tela do Operador, tela de Retorno | em paridade | `fb75802` | memória estável em 12 ciclos de abrir/fechar (antes, 120 → 300 MB) |
| Bíblia e Busca Bíblica | em paridade | `06ac12a`, `8444e85`, `70a23cf`, `e9e1937`, `07a87b1` | Busca Bíblica abre como no Delphi (barra "Livros", células vazias e barra de rolagem) e a aba ativa não fica preta sobre a projeção; grades de cartões sem repintura contínua depois de uma busca; ícone de abrir no canto do grupo "Filtros de Busca" (`ShowDialogButton` do Delphi), que mostra e esconde o painel de livros com título e "x" (16/12 12:25); livros, capítulos e versículos no tamanho do Delphi em qualquer largura; títulos Livros, Capítulos, Versículos e Histórico, com o "x" do Histórico; busca com acento e apóstrofo ("d'água"); a troca de versão vale para a busca (ACF/NTLH/ARIB conferidas); campo "Localizar Palavra" sem corte no Kvantum e no Breeze. Pendência de memória: ver [Pendências](#pendências-registradas) |
| Liturgia semanal e Avulsa | em paridade | `095f94a`, `b15ebf0`; correções do pacote avulso do oficial de 2026-12 | Copiar Selecionados; Anotações em RTF compatível com o Windows; pacotes `.llja` sem perda de arquivo (repor, edição ao fechar, criação, aviso de falha); janela de progresso a partir de 50 MB (`uProgressoLongo`); troca de dia ~8× mais rápida, sem gravar ao montar (`a4e5e52`) |
| Liturgia: itens marcados ao reiniciar | em paridade | `b15ebf0` (auditoria) | a marcação vale só para o dia, como no Delphi: grava a data e volta desmarcada no dia seguinte |
| Itens Agendados (lista na tela principal) | em paridade | `06ac12a`, `857359c` | o laço que travava o programa foi corrigido; calendários como no Delphi: 4 meses na largura da coluna, 3 px entre eles, cabeçalho compacto e "Hoje: dd/mm/aaaa" |
| Editor de Itens Agendados (`fmItensAgendados`) | em paridade | `f48376a`, `bc704dc` | salvar, excluir e seletor de arquivo; XML gravado no formato do Delphi e relido ao reabrir; excluir categoria apaga todos os itens dela (o Delphi apagava só o primeiro) |
| Utilitários: Cronômetro, Crono Culto, Relógio, Sorteio, Painel Dinâmico | em paridade | `06ac12a` | memória estável em ciclos de abrir/fechar a projeção |
| Texto Interativo | em paridade | `06ac12a`, `57cca94` | formatação (negrito, fonte, cores, alinhamento) na edição e na projeção; `.rtf` compatível com o Delphi; troca de fonte e tamanho sem perder o foco, Ctrl+Y e Ctrl+L/E/R/J; validado pelo usuário no KDE |
| Escolha de fonte e imagem de fundo (Painel Dinâmico, Relógio, Cronômetro, Sorteio, Escola Sabatina, Bíblia, Busca Bíblica) | em paridade | `57cca94` | lista de fontes do sistema; cores do usuário mantidas na prévia e na projeção; caminho de arquivo escolhido é gravado e aplicado |
| Player de arquivos: áudio | em paridade | `a50378b` | BASS; sem o `Access violation` ao tocar MP3 sem ter aberto vídeo antes |
| Player de arquivos: vídeo local | outro motor | `a50378b` | `mpv` em tela cheia no monitor configurado (inclui `.webm`); o Delphi usa o MCI e o K-Lite Codec Pack |
| Vídeos On-line | outro motor | `9cd6220`, `c46426c`, `a50378b`, `2de25ff`, `6be79d5` | `mpv` + `yt-dlp`, até 1080p por https (prefere H.264, depois VP9), pré-carregamento e cache do link; ao fechar não sobra processo, socket nem thread. Exclusivo do port: tempo "transcorrido / total" no painel; em transmissão ao vivo mostra "Ao vivo", barra cheia e clique sem efeito |
| Coletâneas On-line (canais, listas, Personalizados) | em paridade | `b15ebf0`, `7e978ce`, `2465973` | grade sem barra duplicada; Copiar Link validado pelo usuário; Vídeos Personalizados voltam a gravar (o `Access violation` ao adicionar deixava o `videosOnUsuario.xml` com 0 byte) e a ler; XML ilegível vira aviso com cópia `.corrompido`; grade dos Vídeos Personalizados como a da Localizar Músicas (título sem negrito, linha cinza), menu de contexto da grade e textos à esquerda nas Ações e na barra de status (comparação com captura do Delphi, conferido pelo usuário no KDE) |
| Suporte ao YouTube (`yt-dlp`) | exclusivo do port | `b6525a4` | Opções baixa o `yt-dlp` oficial para `~/.local/share/LouvorJA/bin`, sem sudo |
| Transmitir e controle remoto | em paridade | `fb75802`; API do oficial até `37022fa` | parar/avançar/voltar; API v1 na thread da interface; bloqueio de `..` nos caminhos; UTF-8 correto, inclusive nos parâmetros da URL; páginas do servidor versionadas em `server/` |
| Favoritos | em paridade | `b15ebf0`, `7e978ce`, `6211ccf` | adicionar/remover habilitados conforme a página, como no Delphi; mensagens com o texto inteiro; ícone de cada favorito; o `favoritos.xml` volta ao reiniciar (antes não era lido, e o 1º favorito novo gravava por cima dos antigos) |
| Configurações (Opções) | em paridade | `b15ebf0`, `934faa2` | 42 opções gravam e são relidas; os 24 botões de cor abrem o seletor; textos restaurados do `.dfm`; layout comparado com capturas do Delphi: recuos do `AlignWithMargins` (`BorderSpacing`), rótulos em Tahoma 8 sem negrito (`UseSkinFont`), 16 divisórias, botões de cor só com a barra e a seta, e as linhas de Retorno, cores/tamanhos e fundo escondidas quando a opção está desmarcada ao abrir; marcar essas opções com a página rolada não abre mais um vão (defeito anterior) nem embaralha a seção ("Fundo personalizado"); campo "Imagem" com o botão dentro da caixa e "Posição" com o ícone de cada posição e a fonte do skin (Tahoma 8), como no Delphi (16/12 12:25) |
| Monitores e Identificar Monitores | em paridade | `29e26de`, `b15ebf0` | lista refeita ao conectar ou desconectar; `mpv` pelo nome da saída (HDMI-1...); XWayland no Wayland, também quando a sessão exporta `QT_QPA_PLATFORM=wayland` ("Plasma (Full Wayland)"): a projeção abria no monitor do operador (23/12, conferido pelo usuário no KDE) |
| Menu do programa (Sobre, Sincronizar, Ativar Álbuns, Doação) | em paridade | `f5c4368`, `b15ebf0`, `934faa2` | item oculto (DESENVOLVEDOR fora do modo) não ocupa lugar: "Sobre..." no alto da coluna, como no Delphi; ao voltar do menu sem aba aberta, sempre Coletâneas (rolar Opções e Sobre e voltar caía em Configurar Sorteio); coluna mais larga que os 150 px do Delphi, de propósito, para "Ativar/Desativar Álbuns" caber com a fonte do Qt |
| Editor de Slides (`fmEditorSlides`) | em paridade no código, teste prático pendente | `157c064` | todas as rotinas do Delphi; áudio pelo BASS (sem `BASS_Free`); `.slja` lido e gravado como o Delphi (cp1252, caminhos `audio\`/`imagens\`); pastas temporárias apagadas ao trocar de arquivo e ao fechar |
| Verificar arquivos em excesso (`fmArquivosExcesso`) | em paridade | `f48376a` | consulta o banco (`qrVERIFICA`) como o Delphi; por segurança, nunca lista o banco nem o `file.ja` da transmissão e só apaga dentro da pasta de dados |
| Interface: layout e textos de todas as telas | em paridade | auditoria 2026-12-07, `13b8c26`, `857359c`, `8b5663e`, `6211ccf` | botões grandes do ribbon que o Delphi mostra em duas linhas ("Hinário / Adventista", "Localizar / Músicas" ×2, "Vídeos / Personalizados", "Cronômetro de / Culto", "Adicionar aos / Favoritos", "Em / Sequência" ×2, "Apagar / Selecionados") quebram igual, sem mudar a largura dos botões e dos grupos (16/12 12:25, conferido contra o Delphi no WINE); botões pequenos do ribbon com o texto logo depois do ícone e barras de status sem moldura, com data `dd/mm/aaaa` e nome curto do computador (2026-12-16); abas unidas ao conteúdo em todas as telas, conferidas pelo usuário no KDE; contraste também nas grades (`uContraste`); ver [Auditoria visual](#auditoria-visual-2026-12-07) e [Estilos Fusion, Kvantum e Breeze](#estilos-fusion-kvantum-e-breeze-2026-12-07-e-08) |
| Redimensionar a janela principal pela borda | em paridade | `701e21f` | como o `WMNCHitTest` do Delphi: 5 px em cada lado; antes não funcionava no Linux (tamanho fixo do LCL Qt6 e arestas cobertas pelas páginas); conferido pelo usuário no KDE |
| Abas de conteúdo abertas | em paridade | 16/12 16:41, conferido pelo usuário no KDE | quando não cabem numa linha quebram em fileiras como no Delphi, repartidas entre elas, a da ativa junto da página; fechar aba (também por "Fechar aba atual" e Ctrl+W) não troca mais a ativa nem mostra o conteúdo de outra página; fileira de 28 px (no Delphi, cerca de 22) |
| Barra de título | em paridade, com diferença deliberada | `fc93264`, `3217f37` | título sempre centralizado no meio da janela, no mesmo ponto em todas as abas (o Delphi mudava a posição com aba de ferramentas aberta); o rótulo de aba contextual não é exibido, por decisão do usuário, porque repetia o nome que já está no título; a implementação do rótulo ficou guardada em [`patches/aba_contextual.patch`](patches/aba_contextual.patch) (decisão de 2026-12-16) |
| Procurar Atualizações ("Atualizar Coletânea", menu do programa) | em paridade | 16/12 12:25 | a janela de andamento do skin (`progressDialog`) era vazia: agora mostra "Procurando atualizações... aguarde..." e a barra com porcentagem, que anda pelos bytes recebidos; a busca na rede roda numa thread auxiliar e a interface continua pintando, sem aceitar clique no meio; a janela fecha (também em erro) antes das perguntas de nova versão. O `verVersao` deixou de vazar 10 blocos a cada busca e 6 no arranque |
| Nova versão (`fmNovaVersao`) | em paridade, com ressalva | — | no Linux, a versão publicada vem dos Releases do GitHub (`uVersaoPublicada`) e o botão abre a página do release no navegador, sem baixar instalador; no Windows, segue o parâmetro do servidor e o `.exe`. A checagem de conexão dessa janela ainda responde "conectado" (`TODO UNIX`) (ver pendências) |

O `fmFormatacao` do Delphi não foi portado: ele está no `.dpr`, mas nenhuma
outra unit do original o usa.

## Métricas de memória e processos

Medidas com o heap do FPC (`GetFPCHeapStatus.CurrHeapUsed`), comparando a 2ª
metade de cada série de ciclos (depois do aquecimento). O RSS não serve de
referência na máquina de testes, porque ela usa swap.

| Cenário | Antes | Depois | Commit |
|---|---|---|---|
| Abrir/fechar música, 12 ciclos | 120 → 300 MB | estável | `fb75802` |
| Player e Vídeo On-line: ESC | ~5,7 MB e uma janela escondida por abertura | 1 janela, 0 `mpv` e 0 socket residuais | `a50378b` |
| Localizar Músicas, 60 entradas na tela | +13.688 kB | +4 kB | `06ac12a` |
| Volta pelas 12 telas principais (540 trocas) | +1.182 kB a cada 15 voltas | heap parado | `06ac12a` |
| Troca de versão da Bíblia, 80× | — | 0 kB | `06ac12a` |
| Liturgia, 600 trocas de dia | — | sem acúmulo | `095f94a` |
| Favoritos: recarregar a lista, 20× | menu 7 → 107 componentes, +27 kB | 4 → 4 componentes | `b15ebf0` |
| Identificar Monitores, 11 cliques | 4 → 15 formulários, +84 kB | 4 → 4, 0 kB | `b15ebf0` |
| Menu do programa 20×, Alterar Ordem 16×, troca de abas 30× | — | 0 kB | `b15ebf0` |
| Faixas `uGradeDelphi`: troca de 8 páginas 20×, abrir/fechar projeções e Busca 20×, Opções 20× | — | 0 kB; heaptrc na saída igual ao commit anterior (1990 blocos) | auditoria 2026-12-07 |
| Texto Interativo: 120 ciclos de formatação; Painel Dinâmico: 60 ciclos | — | estável; heaptrc 1983 blocos | `57cca94` |
| Ribbon: 8 voltas pelas 21 abas com redimensionamento (Kvantum e Breeze) | — | estável (25.329 kB) | `13b8c26` |
| Calendários de Itens Agendados: 40 redimensionamentos | — | estável | `857359c` |
| Barra de título: 5 e 25 voltas pelas abas | — | 38.920 kB nas duas séries | `3217f37` |
| Vídeo no `mpv`: abrir, tocar e fechar | ~4 kB por ciclo no heap em uso | não acumula (ver abaixo); heaptrc igual | `6be79d5` |
| Alternar Bíblia ↔ Busca Bíblica, 30 trocas, sem redimensionar | — | 0 kB (o crescimento não vinha da troca de página) | `e9e1937` |
| Bíblia aberta, 30 arrastes reais da borda no KWin (900 ↔ 1200 px) | — | 0 kB; heaptrc 1989 blocos, rc=0 | `701e21f` |
| Alternar Bíblia ↔ Busca Bíblica redimensionando a janela, 30 trocas | +452 kB (15 kB por troca, linear) | 0 kB em 30 e em 120 trocas; heaptrc igual (1989 blocos) | `e9e1937`, `completaColunasGrade`
| Infantis, Doxologia, Personalizadas (cartões refeitos) e Favoritos, 60 voltas | — | estável (+1,6 kB, o log do gancho); heaptrc 1989 blocos, rc=0 | `7e978ce` |
| Busca Bíblica com resultado na tela, programa parado: CPU do processo em 5 s | ~4,6 s (≈92%, repintura sem fim da grade) | 0,26 s, o mesmo da página sem busca; heaptrc 1989 blocos | `07a87b1` | |
| Procurar Atualizações com servidor local lento (120 kB em 5 s) e com servidor fora do ar | nenhuma janela durante a busca; heaptrc 1999 blocos (+10 do `verVersao`) | janela com a barra andando (4% → 49% → 82%), mensagem final em 6,5 s (3,9 s com erro); heaptrc 1983 blocos, igual à rodada sem busca | 16/12 12:25 |

A referência do `heaptrc` na saída do programa é **1990 blocos**
(1.212.433 bytes), no ambiente de teste usado até `07afd83`. Até a fase de
`57cca94` eram 1983 blocos (1.216.464 bytes). Desde 2026-12-14 os testes usam
outra cópia dos dados, em que o mesmo código dá 1984 blocos (1.212.120 bytes),
e 1989 com o gancho de navegação dos testes. Todas as etapas de `8b5663e` a
`07a87b1` mediram 1989 blocos antes e depois, com rc=0. Em 16/12 (tarde),
com uma cópia nova dos dados, o código de `3574910` dá 1989 blocos
(1.212.265 bytes) sem gancho e o desta etapa dá **1983 blocos (1.211.952
bytes)**: são os 6 blocos que o `verVersao` deixava no arranque. O que vale é
a comparação antes/depois no mesmo ambiente.

Os ~4 kB por vídeo são blocos liberados pela thread que encerra o `mpv`
(`TEncerraMpv`): no heap do FPC, memória liberada por outra thread espera
numa fila até a thread dona voltar a alocar. Esvaziando as listas livres, o
crescimento fica em +1 kB fixo em 20 ciclos. Liberar na thread principal
traria de volta a tela travada ao fechar o vídeo.

Os Vídeos On-line e o player encerram o `mpv`, o socket IPC e a thread leitora
ao fechar o vídeo, quando ele termina sozinho e quando o usuário aperta ESC
dentro do `mpv` (`a50378b`).

## Compilação

O build completo (`lazbuild -B --ws=qt6`) termina sem erros e com **60 avisos
conhecidos** (eram 63; as 3 conversões implícitas do `abreArquivoMusica`
saíram com a pergunta única, em 2026-12-14). Toda mudança é conferida
contra essa lista: nenhum aviso novo é aceito. A divisão dos avisos está em
[COMPILACAO.md](COMPILACAO.md#avisos-conhecidos).

## Pendências registradas

Em ordem de impacto para o usuário:

1. **Editor de Slides:** o port está completo no código (`157c064`), mas os
   testes manuais (mouse e teclado, gravação dos tempos do áudio) e a ida e
   volta de um `.slja` com o Delphi no Windows ainda não foram feitos.
2. **Conferência no KDE real do restante do roteiro** abaixo. Já foram
   conferidos pelo usuário no KDE, com o Kvantum: Texto Interativo, Sorteio
   (Opções), calendários de Itens Agendados e barra de título. Os demais
   ajustes de 2026-12-07 e 08 foram validados no Xvfb nos três estilos.
3. Barra de título em janela muito estreita: o texto é cortado sem "…"
   (`EndEllipsis` não funciona no Qt6). Só acontece quando o título não cabe
   entre a borda e os botões da janela.
4. Calendário da Liturgia sem os dias com eventos em negrito (o `TCalendar`
   do LCL não tem `BoldDays`).
5. `install.sh`: registrar o tipo `.llja` (MIME e abrir com o LouvorJA).
6. Verificação de nova versão no Linux: a consulta passou a ser feita nos
   Releases do GitHub (`darkstarfire/LouvorJA_Lazarus`, via `/releases`, com
   limite de 8 s e sem travar a janela de progresso). Em vez do instalador, o
   aviso abre a página do release no navegador. Falta conferir no KDE com um
   release mais novo publicado: hoje o único release é o pré-release
   `v27.2.0-beta.1`, que não gera aviso para 27.2.0.0. No Windows, o fluxo do
   instalador (`setup_name`) não mudou.
7. Diferenças visuais pequenas que ficam:
   - Opções: os textos longos ("Abrir Tela do Operador | Abrir no
     monitor:") cabem numa linha, enquanto no WINE quebram em duas.
   - Favoritos, grupo "Favoritos": no Delphi o grupo também tem o ícone de
     abrir no canto (abre "Alterar Ordem"); no port não. Visto ao comparar
     em 16/12; ficou de fora porque não estava no pedido.
   - Resolvidas em 16/12 12:25: botões grandes do
     ribbon em duas linhas, campo "Imagem" e "Posição" das Opções e o ícone
     do "Filtros de Busca".
8. "Procurar Atualizações" ("Atualizar Coletânea"): validado no Xvfb com
   servidor local lento e fora do ar (16/12); falta a conferência no KDE com
   a rede real.
9. Aba contextual na barra de título: adiada por decisão do usuário
   (2026-12-16, barra poluída). No Delphi, com aba de conteúdo aberta, a
   barra mostra um bloco azul escuro com o nome dessa aba sobre a aba
   "Configurar..." do ribbon, e o título vai para a esquerda dele. A
   implementação testada está em
   [`docs/patches/aba_contextual.patch`](patches/aba_contextual.patch)
   (`git apply`; compila com os 60 avisos sobre `07a87b1`). Se for aplicada,
   falta decidir o caso de outra aba do ribbon na frente: no port a aba
   "Configurar..." some, no Delphi continua visível.
10. "Reproduzir Todas" (`98742cc`): nas Coletâneas, conferido pelo usuário
    no KDE em 2026-12-16 (as músicas do álbum seguem em sequência). Ainda sem
    teste específico: a fila de coletânea personalizada (`acaoArquivo`, mesma
    correção) e a troca de música pelas setas do operador.
11. Grades de cartões (`07a87b1`): a correção da repintura e o aviso de
    abrir/fechar dataset valem para todas; Busca Bíblica, Bíblia, Doxologia
    e Músicas Infantis foram conferidas, Monitores (Opções) não.
12. Abas unificadas (`8b5663e`): o Kvantum não foi conferido no Xvfb (o
    plugin não está na máquina de testes).
13. Windows: o código está preparado por `{$IFDEF}`, mas não foi compilado nem
    testado nessa plataforma.

## Estilos Fusion, Kvantum e Breeze (2026-12-07 e 08)

Em 2026-12-15 (`934faa2`, conferido no KDE) entrou a opção "Tema do sistema" em Opções > Tema da interface: o Qt usa o estilo e as cores do desktop. Conferido no Xvfb com o Breeze claro e com o esquema escuro do usuário (Glove-modern-dark). Com o esquema escuro, a aparência do programa "Escuro" fica coerente; com "Claro", campos e listas seguem escuros sobre páginas claras (mistura esperada), e o sinal de marcado das caixas, que sumia, recebe a cor do texto (`uContraste.AjustaSinalMarcado`).

O LouvorJA usa o Fusion com paleta própria (padrão) ou o Kvantum (Opções >
"Tema da interface"). O Breeze entra nos testes porque é o estilo do KDE e
mede maior. A diferença de altura dos campos é a principal causa de corte e
sobreposição:

| Controle | Delphi | Fusion | Kvantum | Breeze |
|---|---|---|---|---|
| `TComboBox` | 19–20 px | 23 px | 28 px | 32 px |
| `TEdit` (Busca Bíblica) | 19 px | 22 px | 24 px | 28 px |
| Painel do ribbon | 65 px | 58 px | 58 px | 67 px |

| Commit | Ajuste |
|---|---|
| `13b8c26` | `OrganizaLinhas` nos painéis de duas linhas (Sorteio, Relógio, Cronômetro, Crono Culto, Texto Interativo, Anotações); URL do YouTube e Vídeos Personalizados; varredura das 21 abas sem campo passando da borda |
| `8444e85` | Busca Bíblica: painel do campo cresce só o que falta; lupa na altura do campo |
| `857359c` | Kvantum: 3 px de margem lateral nos grupos do ribbon (o `TGroupBox` do Kvantum não tem margem interna); calendários de Itens Agendados com altura mínima do estilo (118 px no Fusion/Kvantum, 174 px no Breeze) |
| `3217f37` | barra de título centralizada no meio da janela nos três estilos e em qualquer largura |

## Auditoria visual (2026-12-07)

Os 31 formulários foram comparados com os `.dfm` do Delphi de duas formas:
um comparador de textos, visibilidade, fontes e componentes (incluindo os 77
`TGridPanel`), e uma inspeção no Xvfb que abriu cada aba, página e janela e
mediu, com a fonte real do Qt6, controles fora do pai, textos cortados e
sobreposições. Resultado: 33 controles fora do grupo antes, 0 depois.

| Tela / aba | Situação |
|---|---|
| Barra de título, abas do ribbon, atalhos, 20 páginas de conteúdo, Liturgia, Bíblia, Vídeos On-line, menu do programa | já fiel (não alterado) |
| Editor de Slides (5 abas), Letra, Lista de Músicas, Ajuda, Nova Versão, Itens Agendados, Operador, Retorno, Player, Transmitir, demais projeções | já fiel (não alterado) |
| Ribbon: Hinário, Hinário 1996, Busca de Música, Texto Interativo, Cronômetro, Crono Culto, Sorteio, Relógio | ajustado: 19 faixas que eram `TGridPanel` passavam da altura do grupo (58 px no Qt6, contra 65 px no Delphi) |
| Ribbon: Coletâneas, Coletâneas On-line, Favoritos | ajustado: grupos alargados só o necessário para o título/legenda caber |
| Cronômetro: Direção | ajustado: "Crescente/Decrescente" cortados |
| Busca de Músicas, Liturgia ("Adicionar Item") | ajustado: fonte do formulário (Tahoma) restaurada do `.dfm` |
| Arquivos em Excesso / em Falta | ajustado: "Desmarcar Todos" cortado; faixa de 377 para 395 px, mantendo as três colunas iguais |
| Projeção do Sorteio | ajustado: "Últimos Sorteados" com caractere quebrado; títulos das duas listas, como no Delphi |
| Títulos das 7 janelas de projeção | ajustado: acentos restaurados (Bíblia, Busca Bíblica, Cronômetro, Cronômetro de Culto, Lista de Músicas, Texto Dinâmico, Relógio) |

Como foi feito: a unit `uGradeDelphi` refaz o cálculo do `TGridPanel` (linhas
e colunas em pixels ou porcentagem, células mescladas) e reposiciona os
controles a cada redimensionamento, então se adapta à altura do grupo em
qualquer estilo. As especificações foram copiadas do `fmMenu.dfm` e só as 19
faixas com defeito comprovado passaram a usá-la.

Observações, sem alteração:
- No Editor de Slides, a aba inativa "Áudio/Gravação" aparece sem o acento no
  Fusion do Xvfb; o texto do `.lfm` está correto.
- A prévia da Bíblia fica vazia até clicar num versículo, como no Delphi.

### Conferência visual pendente no KDE real

Roteiro da auditoria de 2026-12-07, validado no Xvfb (Fusion; depois de
`13b8c26` também Kvantum e Breeze). Os itens 2 e 5 já foram conferidos pelo
usuário no KDE com o Kvantum. Conferir os demais no desktop do usuário:

1. Hinário, Hinário 1996, Localizar Músicas: "Playback"/"Sem Áudio" e
   "Cantado"/"Playback" inteiros, um embaixo do outro.
2. Texto Interativo: Recortar/Copiar/Colar; botões de cor e de estilo
   (N, I, S, abc) sem corte embaixo; alinhamentos em Parágrafo.
3. Cronômetro: "Crescente" e "Decrescente" inteiros; combo de formato dentro
   do grupo.
4. Crono Culto: campo de duração inteiro; +1/+5/+10 e −1/−5/−10 em duas
   linhas; combo "Abertura" e "Ouvir"; combos Hora e Tempo dentro do grupo.
5. Sorteio: "Reiniciar Sorteio", "Limpar Tudo" e "Tempo de animação".
6. Relógio: combo de formato dentro do grupo.
7. Coletâneas e Coletâneas On-line: "Localizar Músicas", "Coletâneas
   Diversas" e "Vídeos Personalizados" com folga nas bordas.
8. Busca de Músicas e Liturgia ("Adicionar Item"): rótulos na mesma fonte do
   resto.
9. Arquivos em Excesso e Sincronizar (Arquivos em Falta): "Desmarcar Todos"
   inteiro.
10. Projeção do Sorteio: "Itens do Sorteio" e "Últimos Sorteados" acima das
    listas.
11. Projeções: títulos com acento na barra de tarefas e no Alt+Tab.
12. Editor de Slides: aba "Áudio/Gravação" com acento.
