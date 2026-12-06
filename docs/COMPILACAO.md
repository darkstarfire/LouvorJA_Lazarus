# Como compilar o LouvorJA (port Lazarus/LCL)

Este guia leva de uma máquina sem nada até o executável `LouvorJA` rodando.
Ele foi conferido no ambiente de desenvolvimento do port (Linux x86_64,
Slackware). Em outras distribuições os nomes dos pacotes de sistema mudam,
mas os passos são os mesmos.

## 1. O que é necessário

| Item | Versão usada no port | Observação |
|---|---|---|
| Free Pascal (FPC) | 3.2.3 (fixes 3.2) | 3.2.2 também compila |
| Lazarus | 4.8 | 4.4 ou mais novo |
| Widgetset do LCL | **qt6** | o projeto não é testado com GTK2/GTK3 |
| Pacote Lazarus `indylaz` | Indy 10 | servidor HTTP/WebSocket da transmissão |
| `libQt6Pas` | 6.2.x | ponte entre o LCL e o Qt6, precisa ser da mesma versão das units qt6 do Lazarus |
| Qt 6 (Core, Gui, Widgets, PrintSupport, DBus) | 6.x | biblioteca do sistema |
| `libbass.so` e `libbassopus.so` | já estão no repositório | áudio (BASS); o executável procura na própria pasta (`rpath=$ORIGIN`) |
| `libsqlite3` | do sistema | banco `config/database.db` (carregada em tempo de execução) |
| OpenSSL 3 | do sistema | HTTPS (TFPHTTPClient + opensslsockets) |
| `mpv` + `yt-dlp` (opcional) | qualquer | Vídeos Online (YouTube); sem eles só essa tela não funciona. O `yt-dlp` também pode ser baixado pelo próprio programa (Opções > Vídeos On-line > Baixar/Atualizar suporte ao YouTube), para `~/.local/share/LouvorJA/bin/` |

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
- dados do usuário (configurações `.ja`, liturgia, log) em
  `$XDG_DATA_HOME/LouvorJA/` ou, sem essa variável, `~/.local/share/LouvorJA/`.

Funciona em X11 e em Wayland. Numa sessão Wayland o programa usa o XWayland
(plataforma `xcb`) sempre que ele estiver disponível: no Wayland nativo o programa
não escolhe em qual monitor cada janela abre, e as telas de projeção (letra,
retorno, Bíblia, vídeo...) iriam todas para o mesmo monitor. Para escolher
manualmente: `QT_QPA_PLATFORM=xcb ./LouvorJA` (X11/XWayland) ou
`QT_QPA_PLATFORM=wayland ./LouvorJA` (nativo, sem escolha de monitor).

### Variáveis de ambiente úteis

| Variável | Efeito |
|---|---|
| `LOUVORJA_DIR_CONFIG` | usa outra pasta no lugar de `config/` |
| `LOUVORJA_DIR_DADOS` | usa outra pasta de dados do usuário (bom para testar sem mexer na sua configuração) |
| `LOUVORJA_DIR_TEMP` | pasta temporária |
| `LOUVORJA_TEMA=sistema` | segue o tema do desktop em vez do tema fixo do LouvorJA |
| `LOUVORJA_OPEN=<tela>` | ganchos de teste: abre uma tela direto ao iniciar (ver `fmIniciando.pas`) |

## 6. Gerar o pacote para distribuir

`install.sh` monta um `.tar.gz` com o executável, BASS, `libQt6Pas`, os
plugins do Qt6 e as bibliotecas dependentes, ajustando o `rpath` com
`patchelf`. Rode na raiz do projeto depois de compilar (de preferência com
`--bm=Release`), com `config/` e `fontes/` presentes:

```bash
./install.sh
```

O script usa caminhos do Slackware (`/usr/lib64/qt6/plugins`,
`/usr/lib64/libQt6Pas.so.6`). Em outra distribuição, ajuste `QT6_PLUGINS`
e o caminho da `libQt6Pas` no começo do script.

## 7. Problemas comuns

| Sintoma | Causa provável | O que fazer |
|---|---|---|
| `Cannot find package indylaz` | Indy não instalado/registrado | instale o Indy (seção 1) ou use `--add-package-link` |
| `Can't find unit qt6` / `qtwidgets` | lazbuild sem `--ws=qt6`, ou Lazarus sem o widgetset qt6 | passe `--ws=qt6`; confira `lazarus/lcl/interfaces/qt6` |
| Linker: `cannot find -lQt6Pas` | `libQt6Pas` ausente | instale a `libQt6Pas` (seção 1) |
| Abre e fecha com `undefined symbol` | `libQt6Pas` de versão diferente das units qt6 | recompile a `libQt6Pas` a partir do Lazarus instalado |
| `error while loading shared libraries: libbass.so` | executável fora da pasta do projeto | mantenha `libbass.so`/`libbassopus.so` ao lado do executável |
| Erro ao abrir o banco / telas vazias | falta `config/` (ou `database.db`) | copie `config/` de uma instalação do LouvorJA |
| Sem som | BASS sem dispositivo de áudio | confira o PulseAudio/PipeWire/ALSA; o log em `~/.local/share/LouvorJA/louvorja.log` mostra o erro do BASS |
| HTTPS falha (atualizações, coletâneas online) | OpenSSL 3 ausente | instale `openssl`/`libssl3` |
| Tela do formulário não muda depois de editar o `.lfm` | lazbuild não recompilou a unit | `touch` no `.pas` do formulário (seção 3) |
| `Fields cannot appear after a method` | regra do FPC dentro de uma seção da classe | declare campos antes dos métodos, ou abra nova seção `private`/`public` |
