# LouvorJA — port Lazarus/LCL (Qt6)

Port do [LouvorJA](https://github.com/louvorja/desktop), feito originalmente em
Delphi/VCL e só para Windows, para Free Pascal/Lazarus. O objetivo é rodar
nativamente no Linux (X11 e Wayland) com o mesmo comportamento do original. O
código específico de Windows fica separado por `{$IFDEF}`.

**Estágio:** o port já é usado no Linux para as funções do dia a dia de um
culto (coletâneas, Bíblia, liturgia, projeção, áudio, vídeo e controle
remoto). Ainda **não é um substituto completo** do original em Delphi: o
Editor de Slides e alguns diálogos secundários continuam simplificados (veja
[Limitações conhecidas](#limitações-conhecidas)). Só o Linux x86_64 com o
widgetset Qt6 é testado. O código para Windows existe, mas não é validado.

| Documento | Conteúdo |
|---|---|
| [docs/COMPILACAO.md](docs/COMPILACAO.md) | como instalar as dependências, compilar, executar e empacotar |
| [docs/PARIDADE.md](docs/PARIDADE.md) | situação de cada módulo em relação ao Delphi, métricas de memória e pendências |
| [ANDAMENTO.md](ANDAMENTO.md) | diário do port: decisões, armadilhas do FPC/LCL e histórico por etapa |
| [devtools/README.md](devtools/README.md) | ferramentas de conversão `.dfm` → `.lfm` |

## Módulos

| Módulo | Situação no port |
|---|---|
| Coletâneas, Hinário, Músicas por Categorias, Localizar Músicas, Busca Rápida | em paridade |
| Projeção de músicas: slides, Tela do Operador, tela de Retorno, playback, áudio (BASS) | em paridade |
| Bíblia: projeção, busca com acentos, troca de versão | em paridade |
| Liturgia semanal e Avulsa: marcação do dia, Copiar Selecionados, Anotações em RTF, pacotes `.llja` | em paridade |
| Utilitários: cronômetros, relógio, sorteio, painel dinâmico, Texto Interativo com formatação | em paridade |
| Player de arquivos (áudio no BASS; vídeo local e `.webm` no `mpv`, em tela cheia no monitor escolhido) | funcionando, com outro motor (o Delphi usa o MCI do Windows) |
| Vídeos On-line e Coletâneas On-line (`mpv` + `yt-dlp`, com pré-carregamento) | funcionando, com outro motor |
| Transmitir e controle remoto (servidor HTTP/WebSocket via Indy, API v1/v2) | em paridade |
| Favoritos, Configurações (Opções), Identificar Monitores, vários monitores | em paridade |
| Editor de Slides (criar/editar slides de músicas) | **simplificado**: abre e projeta, mas sem áudio, sem importar/exportar e sem a maior parte da edição |
| Editor de Itens Agendados | **simplificado**: a janela abre, mas Salvar e Excluir só fecham |
| Verificar arquivos em excesso | **simplificado**: lista e apaga, mas não consulta o banco |

"Em paridade" quer dizer que o módulo foi comparado rotina a rotina com o
Delphi e testado no programa. O detalhamento, com a data e o commit de cada
validação, está em [docs/PARIDADE.md](docs/PARIDADE.md).

## Compilar e executar (resumo)

Precisa de FPC 3.2.x, Lazarus 4.x com o widgetset **qt6**, o pacote `indylaz`
e a `libQt6Pas`. O guia completo está em [docs/COMPILACAO.md](docs/COMPILACAO.md).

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

- **Editor de Slides** (`fmEditorSlides`): 17 das 58 rotinas do Delphi. O
  áudio, o zip de importação/exportação e os datasets de edição ainda não foram
  portados. É a principal pendência do port.
- **Itens Agendados** (`fmItensAgendados`): a lista na tela principal
  funciona, mas o editor de um item ou de uma categoria ainda não salva nem
  exclui.
- **Arquivos em excesso** (`fmArquivosExcesso`): não consulta o banco antes de
  listar os arquivos.
- Algumas faixas de botões de outras abas (Hinário, Busca de Música, Texto
  Interativo, Cronômetro, Sorteio, Crono Culto) ainda passam um pouco da
  altura do grupo no Qt6.
- O calendário da Liturgia não mostra em negrito os dias com eventos (o
  `TCalendar` do LCL não tem `BoldDays`).
- O `install.sh` não registra o tipo de arquivo `.llja` no sistema.
- O `fmMenu.pas` ainda tem 65 marcações `TODO UNIX`. Algumas já estão
  superadas, como a formatação rica, que hoje é feita pelo `uTextoRico`, e
  precisam ser revisadas.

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
| `uTema`, `uContraste` | tema fixo ou Kvantum, e contraste dos textos |
| `uInstanciaUnica` | impede duas instâncias abertas |
| `fmStubs` | esboço do `fmIndex` usado pelo data module e pela transmissão |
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
