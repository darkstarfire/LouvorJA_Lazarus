# Paridade com o Delphi e confiabilidade

Situação de cada módulo do port em relação ao LouvorJA Delphi (fonte de
referência: `louvorja/desktop`, versão 27.0.186), conferida até o commit
`b15ebf0` (2026-12-06).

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
| Coletâneas, Hinário, Hinário 1996, Músicas por Categorias | em paridade | `06ac12a` | barra de rolagem duplicada removida; ESC durante a projeção |
| Localizar Músicas e Busca Rápida | em paridade | `06ac12a` | buscas com acento ("ção", "CORAÇÃO"); vazamento do ícone PB corrigido |
| Coletâneas Personalizadas | em paridade | `06ac12a` | filtros do `TBufDataset` refeitos com `OnFilterRecord` (o FPC não aceita `LIKE`) |
| Projeção de música, Tela do Operador, tela de Retorno | em paridade | `fb75802` | memória estável em 12 ciclos de abrir/fechar (antes, 120 → 300 MB) |
| Bíblia e Busca Bíblica | em paridade | `06ac12a` | busca com acento e apóstrofo ("d'água"); a troca de versão vale para a busca (ACF/NTLH/ARIB conferidas) |
| Liturgia semanal e Avulsa | em paridade | `095f94a`, `b15ebf0` | Copiar Selecionados; Anotações em RTF compatível com o Windows; pacotes `.llja` |
| Liturgia: itens marcados ao reiniciar | em paridade | `b15ebf0` (auditoria) | a marcação vale só para o dia, como no Delphi: grava a data e volta desmarcada no dia seguinte |
| Itens Agendados (lista na tela principal) | em paridade | `06ac12a` | o laço que travava o programa foi corrigido |
| Editor de Itens Agendados (`fmItensAgendados`) | **simplificado** | — | Salvar e Excluir só fecham a janela; a escolha de arquivo não faz nada |
| Utilitários: Cronômetro, Crono Culto, Relógio, Sorteio, Painel Dinâmico | em paridade | `06ac12a` | memória estável em ciclos de abrir/fechar a projeção |
| Texto Interativo | em paridade | `06ac12a` | formatação (negrito, fonte, cores, alinhamento) na edição e na projeção; `.rtf` compatível com o Delphi |
| Player de arquivos: áudio | em paridade | `a50378b` | BASS; sem o `Access violation` ao tocar MP3 sem ter aberto vídeo antes |
| Player de arquivos: vídeo local | outro motor | `a50378b` | `mpv` em tela cheia no monitor configurado (inclui `.webm`); o Delphi usa o MCI e o K-Lite Codec Pack |
| Vídeos On-line | outro motor | `9cd6220`, `c46426c`, `a50378b` | `mpv` + `yt-dlp`, até 1080p por https (prefere H.264, depois VP9), pré-carregamento e cache do link; ao fechar não sobra processo, socket nem thread |
| Coletâneas On-line (canais, listas, Personalizados) | em paridade | `b15ebf0` | grade sem barra duplicada; Copiar Link validado pelo usuário |
| Suporte ao YouTube (`yt-dlp`) | exclusivo do port | `b6525a4` | Opções baixa o `yt-dlp` oficial para `~/.local/share/LouvorJA/bin`, sem sudo |
| Transmitir e controle remoto | em paridade | `fb75802` | parar/avançar/voltar; API v1 na thread da interface; bloqueio de `..` nos caminhos; UTF-8 correto |
| Favoritos | em paridade | `b15ebf0` | adicionar/remover habilitados conforme a página, como no Delphi; mensagens com o texto inteiro |
| Configurações (Opções) | em paridade | `b15ebf0` | 42 opções gravam e são relidas; os 24 botões de cor abrem o seletor; textos restaurados do `.dfm` |
| Monitores e Identificar Monitores | em paridade | `29e26de`, `b15ebf0` | lista refeita ao conectar ou desconectar; `mpv` pelo nome da saída (HDMI-1...); XWayland no Wayland |
| Menu do programa (Sobre, Sincronizar, Ativar Álbuns, Doação) | em paridade | `f5c4368`, `b15ebf0` | — |
| Editor de Slides (`fmEditorSlides`) | **simplificado** | `e5cf631` | 17 de 58 rotinas: abre, salva e projeta; faltam áudio (BASS), zip de importação/exportação e a edição completa |
| Verificar arquivos em excesso (`fmArquivosExcesso`) | **simplificado** | `932a45d` | lista e apaga, mas não consulta o banco (`qrVERIFICA`) |
| Nova versão (`fmNovaVersao`) | em paridade, com ressalva | — | a checagem de conexão dessa janela sempre responde "conectado" (`TODO UNIX`) |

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

Os Vídeos On-line e o player encerram o `mpv`, o socket IPC e a thread leitora
ao fechar o vídeo, quando ele termina sozinho e quando o usuário aperta ESC
dentro do `mpv` (`a50378b`).

## Compilação

O build completo (`lazbuild -B --ws=qt6`) termina sem erros e com **59 avisos
conhecidos**, que não mudaram nas últimas rodadas. Toda mudança é conferida
contra essa lista: nenhum aviso novo é aceito. A divisão dos avisos está em
[COMPILACAO.md](COMPILACAO.md#avisos-conhecidos).

## Pendências registradas

Em ordem de impacto para o usuário:

1. **Editor de Slides** (`fmEditorSlides`): portar áudio (BASS), importar/
   exportar (zip) e os datasets de edição.
2. **Editor de Itens Agendados** (`fmItensAgendados`): Salvar, Excluir e a
   escolha de arquivo.
3. **Arquivos em excesso**: a consulta `qrVERIFICA` ao banco.
4. Faixas de botões que passam da altura do grupo no Qt6, encontradas pela
   varredura de 2026-12-06: Hinário e Hinário 1996, Busca de Música, Texto
   Interativo, Cronômetro, Sorteio e Crono Culto. Favoritos e Personalizados
   já foram corrigidos.
5. Calendário da Liturgia sem os dias com eventos em negrito (o `TCalendar`
   do LCL não tem `BoldDays`).
6. `install.sh`: registrar o tipo `.llja` (MIME e abrir com o LouvorJA).
7. Revisar as 65 marcações `TODO UNIX` do `fmMenu.pas`. Parte delas está
   superada, por exemplo as de `SelAttributes`/`Paragraph`, que hoje passam
   pelo `uTextoRico`.
8. Windows: o código está preparado por `{$IFDEF}`, mas não foi compilado nem
   testado nessa plataforma.
