# Como compilar o LouvorJA (port Lazarus/LCL)

Este guia leva de uma máquina sem nada até o executável `LouvorJA` rodando.
Ele foi conferido no ambiente de desenvolvimento do port (Linux x86_64,
Slackware 15.0+/current, Qt 6.11, X11 e Wayland via XWayland), por último em
2026-12-16 (commit `9dbfb51`, build completo com os mesmos 60 avisos). Em
outras distribuições os nomes dos pacotes de sistema mudam, mas os passos são
os mesmos.

## 1. O que é necessário

| Item | Versão usada no port | Observação |
|---|---|---|
| Free Pascal (FPC) | 3.2.3 (fixes 3.2) | 3.2.2 também compila |
| Lazarus | 4.8 | 4.4 ou mais novo |
| Widgetset do LCL | **qt6** | o projeto não é testado com GTK2/GTK3 |
| Pacote Lazarus `indylaz` | Indy 10 | servidor HTTP/WebSocket da transmissão |
| `libQt6Pas` | 6.2.10 | ponte entre o LCL e o Qt6, precisa ser da mesma versão das units qt6 do Lazarus |
| Qt 6 (Core, Gui, Widgets, PrintSupport, DBus) | 6.11.3 | biblioteca do sistema |
| `libbass.so` e `libbassopus.so` | já estão no repositório | áudio (BASS); o executável procura na própria pasta (`rpath=$ORIGIN`) |
| `libsqlite3` | do sistema | banco `config/database.db` (carregada em tempo de execução) |
| OpenSSL 3 | do sistema | HTTPS (TFPHTTPClient + opensslsockets) |
| `mpv` | 0.41 (testado) | vídeo: player de arquivos (vídeo local, `.webm`) e Vídeos On-line, em tela cheia no monitor configurado. Sem ele, o áudio funciona, mas nenhum vídeo abre (o programa avisa em português) |
| `yt-dlp` | 2026.11.23 (testado) | só para os Vídeos On-line (YouTube). Pode vir da distribuição ou ser baixado pelo próprio programa (Opções > Vídeos On-line > Baixar/Atualizar suporte ao YouTube) para `~/.local/share/LouvorJA/bin/`; essa cópia tem preferência |

### Instalação mais simples: fpcupdeluxe

O port é desenvolvido com o [fpcupdeluxe](https://github.com/LongDirtyAnimAlf/fpcupdeluxe),
que baixa e compila o FPC e o Lazarus numa pasta própria, sem mexer no sistema:

1. Rode o fpcupdeluxe e instale **FPC fixes-3.2** e **Lazarus 4.x** numa pasta,
   por exemplo `~/fpcupdeluxe`.
2. Na aba **Modules**, instale o **indy** (gera `ccr/indy/Lib/indylaz.lpk`
   e registra o pacote no Lazarus).
3. Na aba **Cross** não é preciso nada para Linux x86_64.

Com instalação pelo gerenciador de pacotes da distribuição, garanta o
Lazarus 4.x e instale o Indy pelo **Online Package Manager** do Lazarus
(Pacote → Online Package Manager → *Indy10* → Instalar).

### libQt6Pas

O LCL qt6 conversa com o Qt através da `libQt6Pas`. Ela precisa existir no
sistema (`/usr/lib64/libQt6Pas.so.6` ou `/usr/lib/...`):

- Pacote da distribuição (`libqt6pas`, `qt6pas`, `libqt6pas-dev`, conforme a distro), ou
- Compilar a partir de `lazarus/lcl/interfaces/qt6/cbindings/`
  (`qmake6 && make && sudo make install`).

Se a versão da `libQt6Pas` for mais antiga que as units qt6 do Lazarus, o
programa abre e fecha com erro de símbolo não encontrado (`undefined symbol`).

## 2. Obter o código

```bash
git clone https://github.com/darkstarfire/LouvorJA_Lazarus.git
cd LouvorJA_Lazarus
```

O repositório **não** traz a pasta `config/` (banco de dados, músicas,
imagens, capas, fontes). Ela é dados do LouvorJA, não código. Copie a pasta
`config/` de uma instalação existente do LouvorJA (a pasta de instalação do
programa no Windows) para dentro da pasta do projeto, ao lado do executável.

As páginas do controle remoto e da API ficam em `server/` e são servidas a
partir de `config/server`. Copie-as depois de ter a pasta `config/`:

```bash
mkdir -p config/server/file
cp server/*.html config/server/
```

Repita a cópia quando as páginas mudarem. O pacote do `install.sh` já faz isso.
O `config/server/file/file.ja` é criado pelo programa ao ligar o servidor.

## 3. Compilar pela linha de comando (lazbuild)

Com o Lazarus do fpcupdeluxe em `~/fpcupdeluxe`:

```bash
L=~/fpcupdeluxe/lazarus
$L/lazbuild --ws=qt6 \
  --lazarusdir=$L \
  --primary-config-path=~/fpcupdeluxe/config_lazarus \
  LouvorJA.lpi
```

- `--ws=qt6` escolhe o widgetset. Sem ele o lazbuild usa o padrão (GTK2) e
  o resultado não é o testado.
- `--primary-config-path` aponta para a configuração onde o `indylaz` está
  registrado. Com o Lazarus do sistema, omita (usa `~/.lazarus`).
- Modo de build: o padrão é `Default` (com depuração). Para um executável
  otimizado e menor, acrescente `--bm=Release`.
- Recompilar tudo do zero: acrescente `-B`.

Se o `indylaz` não estiver registrado na configuração usada, registre uma vez:

```bash
$L/lazbuild --primary-config-path=~/fpcupdeluxe/config_lazarus \
  --add-package-link ~/fpcupdeluxe/ccr/indy/Lib/indylaz.lpk
```

Saída esperada no fim:

```
(9015) Linking .../LouvorJA_Lazarus/LouvorJA
```

O executável `LouvorJA` fica na raiz do projeto; as units compiladas ficam
em `lib/x86_64-linux/`.

### Avisos conhecidos

O build completo (`-B`) termina sem erros e com **60 avisos conhecidos**
(eram 63 até a pergunta única de arquivos em falta, de 2026-12-14, que tirou 3
conversões implícitas do `abreArquivoMusica`). Toda alteração é conferida contra essa lista, e um
aviso novo é tratado como defeito.

| Quantidade | Aviso | Onde |
|---|---|---|
| 35 | 4104 conversão implícita `AnsiString` → `UnicodeString`/`WideString` | 32 no `fmMenu.pas` (literais com acento numa unit com BOM UTF-8); `fmArquivosFalta`, `fmQRCode`, `uArquivosWeb` |
| 12 | 4105 conversão implícita com possível perda | 11 no `fmMenu.pas`; `fmArquivosFalta` |
| 6 | 5036/5089/5093 variável ou resultado sem inicialização aparente | `fmMenu.pas`, `fmTransmitir.pas`, `DelphiZXingQRCode.pas` |
| 1 | 3057 método herdado oculto (`ScrollBy`) | `dbcardgrid.pas` |
| 1 | 5044 símbolo não portável (`faSymLink`) | `fmMenu.pas` |
| 1 | 2005 comentário aninhado | `fmNovaVersao.pas` |
| 4 | 4046 classe com método abstrato (`TCustomDictionaryEnumerator`) | especialização de `TDictionary<Pointer, TCoresOrig>` no `fmMenu.pas`; o compilador atribui à `generics.collections` (o nome com `$crc…` muda quando muda a lista de units) |

Por arquivo: 46 no `fmMenu.pas`, 4 atribuídos à `generics.collections` e 10 espalhados (`DelphiZXingQRCode`,
`fmArquivosFalta` e `fmTransmitir` com 2 cada; `dbcardgrid`,
`fmNovaVersao`, `fmQRCode` e `uArquivosWeb` com 1 cada).

Para comparar com a lista anterior, sem os números de linha:

```bash
grep -o "[a-zA-Z]*\.pas.*Warning.*" build.txt | sed 's/([0-9,]*)//' | sort > avisos.txt
```

### Quando só um .lfm mudou

O lazbuild não percebe mudança apenas no `.lfm` (o formulário vai embutido no
`.ppu` da unit). Toque o `.pas` correspondente antes de compilar:

```bash
touch fmMenu.pas && $L/lazbuild --ws=qt6 ... LouvorJA.lpi
```

## 4. Compilar pela IDE do Lazarus

1. Abra o Lazarus e use **Projeto → Abrir projeto...** → `LouvorJA.lpi`.
2. **Projeto → Opções do projeto → Opções do compilador → Configuração e destino**:
   em *Widgetset do LCL*, escolha **qt6**.
3. Confira em **Projeto → Inspetor do projeto → Pacotes requeridos** que
   `LCL` e `indylaz` aparecem sem aviso. Se o `indylaz` estiver marcado
   como ausente, instale o Indy (seção 1).
4. **Executar → Construir** (Shift+F9). Para rodar pela IDE, **Executar → Executar** (F9).

## 5. Executar

```bash
./LouvorJA
```

O programa procura:

- `config/` ao lado do executável (banco, músicas, imagens);
- `libbass.so` e `libbassopus.so` ao lado do executável;
- `fontes/` e `fundo_letra.png`, que já vêm no repositório, na mesma pasta;
- dados do usuário (configurações `.ja`, liturgia, log) em
  `$XDG_DATA_HOME/LouvorJA/` ou, sem essa variável, `~/.local/share/LouvorJA/`.

Funciona em X11 e em Wayland. Numa sessão Wayland o programa usa o XWayland
(plataforma `xcb`) sempre que ele estiver disponível: no Wayland nativo o programa
não escolhe em qual monitor cada janela abre, e as telas de projeção (letra,
retorno, Bíblia, vídeo...) iriam todas para o mesmo monitor. Para escolher
o modo nativo, sem escolha de monitor, só para teste:
`LOUVORJA_WAYLAND=1 QT_QPA_PLATFORM=wayland ./LouvorJA`. O valor `wayland`
sozinho não basta, porque há sessões que o exportam para todos os programas
(caso da "Plasma (Full Wayland)").

### Variáveis de ambiente úteis

| Variável | Efeito |
|---|---|
| `LOUVORJA_DIR_CONFIG` | usa outra pasta no lugar de `config/` |
| `LOUVORJA_DIR_DADOS` | usa outra pasta de dados do usuário (bom para testar sem mexer na sua configuração) |
| `LOUVORJA_DIR_TEMP` | pasta temporária |
| `LOUVORJA_WAYLAND=1` | não troca o Wayland nativo pelo XWayland (só para teste: a projeção não escolhe o monitor) |
| `LOUVORJA_TEMA=sistema` | segue o tema do desktop (o mesmo que "Tema do sistema" em Opções), com prioridade sobre o `interface.ja`; aceita também `padrao`, `kvantum` e `escuro` (Fusion com paleta escura, só para testes) |
| `LOUVORJA_OPEN=<tela>` | ganchos de teste: abre uma tela direto ao iniciar (ver `fmIniciando.pas`) |

## 6. Gerar o pacote para distribuir

`install.sh` monta um `.tar.gz` com o executável, BASS, SQLite (`libsqlite3.so`
e `libsqlite3.so.0` ao lado do executável), `libQt6Pas`, os
plugins do Qt6 e as bibliotecas dependentes, ajustando o `rpath` com
`patchelf`. Rode na raiz do projeto depois de compilar (de preferência com
`--bm=Release`), com `config/`, `fontes/` e `server/` presentes. A pasta
`config/musicas` não entra no pacote (vai vazia; o programa baixa as músicas):

```bash
bash install.sh
```

O script usa caminhos do Slackware (`/usr/lib64/qt6/plugins`,
`/usr/lib64/libQt6Pas.so.6`). Em outra distribuição, ajuste `QT6_PLUGINS`
o caminho da `libQt6Pas` e, no começo do script, `SQLITE_LIB`.

## 7. Problemas comuns

| Sintoma | Causa provável | O que fazer |
|---|---|---|
| `Cannot find package indylaz` | Indy não instalado/registrado | instale o Indy (seção 1) ou use `--add-package-link` |
| `Can't find unit qt6` / `qtwidgets` | lazbuild sem `--ws=qt6`, ou Lazarus sem o widgetset qt6 | passe `--ws=qt6`; confira `lazarus/lcl/interfaces/qt6` |
| Linker: `cannot find -lQt6Pas` | `libQt6Pas` ausente | instale a `libQt6Pas` (seção 1) |
| Abre e fecha com `undefined symbol` | `libQt6Pas` de versão diferente das units qt6 | recompile a `libQt6Pas` a partir do Lazarus instalado |
| `error while loading shared libraries: libbass.so` | executável fora da pasta do projeto | mantenha `libbass.so`/`libbassopus.so` ao lado do executável |
| Controle remoto abre "página não encontrada" | faltam as páginas em `config/server` | copie `server/*.html` (seção 2) |
| Erro ao abrir o banco / telas vazias | falta `config/` (ou `database.db`) | copie `config/` de uma instalação do LouvorJA |
| Sem som | BASS sem dispositivo de áudio | confira o PulseAudio/PipeWire/ALSA; o log em `~/.local/share/LouvorJA/louvorja.log` mostra o erro do BASS |
| HTTPS falha (atualizações, coletâneas online) | OpenSSL 3 ausente | instale `openssl`/`libssl3` |
| Vídeo não abre e o programa avisa que falta o `mpv` | `mpv` não instalado | instale o `mpv` pela distribuição |
| Vídeos On-line: "yt-dlp instalado mas não funciona" ou erro do YouTube | `yt-dlp` desatualizado | Opções > Vídeos On-line > Baixar/Atualizar suporte ao YouTube |
| Caixa de mensagem mostrando só a primeira letra ("P", "A") | `PChar(...)` sobre texto acentuado + variável numa unit com BOM | use `PChar(string(...))` |
| Tela do formulário não muda depois de editar o `.lfm` | lazbuild não recompilou a unit | `touch` no `.pas` do formulário (seção 3) |
| `Fields cannot appear after a method` | regra do FPC dentro de uma seção da classe | declare campos antes dos métodos, ou abra nova seção `private`/`public` |
