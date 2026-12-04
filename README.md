# LouvorJA — port Lazarus/LCL

Port do [LouvorJA](https://github.com/louvorja/desktop) (Delphi/VCL, só
Windows) para Free Pascal/Lazarus, para rodar nativamente no Linux (X11 e
Wayland), com o mesmo código preparado para Windows por `{$IFDEF}`.

- **Como compilar:** [docs/COMPILACAO.md](docs/COMPILACAO.md)
- **Diário do port** (decisões, armadilhas do FPC/LCL, histórico por etapa): [ANDAMENTO.md](ANDAMENTO.md)
- **Ferramentas de conversão** `.dfm` → `.lfm`: [devtools/README.md](devtools/README.md)

## Estado atual

O port reproduz o programa Delphi tela a tela. Já funcionam, entre outros:

- inicialização, menu principal, abas e tema fixo (claro, com verificação de contraste);
- coletâneas, Músicas por Categorias (Doxologia, Músicas Infantis), Localizar Músicas, favoritos;
- projeção de músicas: slides, Tela do Operador, tela de Retorno, áudio (BASS), playback;
- Bíblia (projeção e busca), cronômetros, relógio, sorteio, painel dinâmico, texto interativo;
- liturgia (semanal e Avulsa), com importação/exportação de `.llja`
  compatível com o LouvorJA Delphi;
- transmissão (servidor HTTP/WebSocket via Indy), vídeos online, editor de slides.

Pendências conhecidas (ainda não portadas):

- Liturgia: **Copiar Selecionados** (o diálogo `fmCopiaLiturgiaDia` ainda é um esboço em `fmStubs.pas`);
- Liturgia: formatação de texto rico nas Anotações;
- associação do tipo de arquivo `.llja` no `install.sh`;
- itens marcados como `TODO UNIX` no código (recursos do VCL sem equivalente direto no LCL).

## Estrutura

Todos os fontes ficam na raiz (como no projeto Delphi), com os mesmos nomes
de unit do original:

| Arquivos | Papel |
|---|---|
| `LouvorJA.lpr`, `LouvorJA.lpi` | programa e projeto Lazarus |
| `fmIniciando` | tela de abertura; lê a configuração, cria os formulários, ganchos de teste (`LOUVORJA_OPEN`) |
| `fmMenu` | janela principal (`TfmIndex`): menu, abas e quase toda a lógica herdada do Delphi |
| `dmComponentes` | data module (`TDM`): conexão SQLite (SQLdb), consultas, listas de imagens |
| `fmMusica`, `fmMusicaOperador`, `fmMusicaRetorno` | projeção da música, Tela do Operador e tela de Retorno |
| `fmLiturgia`, `uLiturgia*` | liturgia: modelo, JSON, troca entre versões e pacote `.llja` |
| `fmMonitor*` | telas de projeção (Bíblia, cronômetro, relógio, sorteio...) |
| `fmTransmitir` | servidor de transmissão (Indy) |
| `dbcardgrid` | `TDBCardGrid`, substituto do `TDBCtrlGrid` do Delphi (grade de cartões) |
| `uMediaPlayer` | substituto do `TMediaPlayer` (MCI) sobre o BASS |
| `uHttpClient`, `uArquivosWeb` | HTTP(S) e caminhos de arquivos baixados |
| `uMensagens` | `PerguntaSimNao`: pergunta Sim/Não em português |
| `uTema`, `uContraste`, `uTraducaoLCL` | tema fixo, contraste de textos, tradução das strings do LCL |
| `uInstanciaUnica` | impede duas instâncias abertas |
| `fmStubs` | formulários ainda não portados (esboços) |
| `bass.pas`, `libbass.so`, `libbassopus.so` | áudio BASS |
| `fontes/` | fontes D-DIN usadas nos slides |
| `install.sh` | gera o pacote `.tar.gz` para distribuir |
| `devtools/` | scripts da conversão Delphi → Lazarus |

Pastas que **não** vão para o repositório: `config/` (banco, músicas,
imagens — dados do LouvorJA), `lib/` (units compiladas) e o executável.

## Convenções do port

- Comentários `{ Port: ... }` explicam onde e por que o código diverge do
  Delphi. `TODO UNIX` marca o que ainda não tem equivalente.
- Código específico de plataforma fica em `{$IFDEF MSWINDOWS}` /
  `{$IFNDEF MSWINDOWS}`; nada é escrito para um ambiente só (X11 ou Wayland).
- Caminhos usam `PathDelim`; caminhos vindos do banco (com `\` do Windows)
  passam por `caminhoDoSistema`.
- Perguntas Sim/Não usam `PerguntaSimNao` (o `MessageBox` do Qt6 mostra
  botões em inglês ou aparece vazio).
- Commits: título `AAAA-MM-DD HH:MM — Resumo`, corpo em português com
  Problema / Causa / Correção.

## Licença das fontes

As fontes D-DIN em `fontes/` estão sob a OFL (`fontes/LICENCA-D-DIN-OFL.txt`).
