# devtools — pipeline do port Delphi -> Lazarus

Scripts que sustentam o port em edição in-place (`port_lazarus/`). Eram
executados de `/tmp/opencode/`; versionados aqui para reprodutibilidade.
Notas completas da fase: `../ANDAMENTO.md`.

> **Histórico.** Hoje o repositório tem só o port, na raiz, e o envio ao
> GitHub é feito direto com `git push origin main`. Por isso:
> - Onde este guia diz `port_lazarus/`, leia "raiz do repositório".
> - O `push_port.sh` (subtree split + push forçado) é da fase em que o port
>   vivia dentro do repositório do Delphi. **Não use mais**: ele reescreveria
>   o histórico remoto.
> - O build atual está em `../docs/COMPILACAO.md`.
> - A arquitetura e as rotinas do programa estão em
>   `../docs/ARQUITETURA_E_ROTINAS.md`.

## Pipeline de um form (forms futuros)

Ordem obrigatória para converter `<form>` (.dfm Delphi -> .lfm Lazarus):

1. **Conversor por form** (gera o `.lfm` a partir do `.dfm` original na raiz):
   - `conv_fmMenu.py`, `conv_transmitir.py`, `conv_iniciando.py`
   - Novos forms: copiar um deles como base; as tabelas de props
     (KEEP_ROOTS, PROP_RENAME, PER_TYPE_DROP) já estão atualizadas com o que
     o LCL/qt6 aceita (ver cabeçalho de `conv_fmMenu.py`).
2. **`inject_fm.py`** — injeta props/bloco binário por NOME de objeto,
   posição = antes do primeiro filho, idempotente (whitelist de tipos).
3. **`fix_lfm_layout.py`** — pós-processamento: remove `Align` dos filhos de
   `TGridPanel` (no Delphi o Align era relativo à célula; na LCL sobreporia
   os irmãos) e captions ocultos/junk (`bsSkinPanel1`, `GridPanel55`).
4. `touch` nos `.pas` do form — o lazbuild **não** recompila quando só o
   `.lfm` mudou (resource embutido no `.ppu`).
5. Build + run + screenshot (comandos abaixo).

Regra LFM: props e binários de um objeto vêm **antes** dos filhos
(`object`/`inline`); injetar depois do último filho estoura o parser de
`lresources.pp`.

### dmComponentes (ícones)

`inject_dm_lfm.py` injeta os 5 `TbsPngImageList` no `dmComponentes.lfm`
(idempotente; `PngWidth/PngHeight` antes de `PngImages`).

### Fases mecânicas grandes (já aplicadas)

- `port_phase_a.py` — conversão mecânica Delphi->Lazarus re-executável do
  original da raiz (`fmTransmitir.pas`).
- `port_phase_b.py` — refator de procedures anônimos em classes `TJob_*`
  (usa `--report`; gera os corpos ANTES de editar offsets).

### Auditoria de perdas

- `loss_report.py` + `loss_report.txt` — inventário do que se perde na
  conversão DFM->LFM (referência ao revisar cada form).
- `parse_dfm.py`, `lfm2pas.py` — parser/validador do .dfm e do .lfm
  (usados para conferir estrutura antes do build).

## Teste

```sh
# build (rodar em port_lazarus/)
/home/logan/fpcupdeluxe/lazarus/lazbuild --ws=qt6 \
  --lazarusdir=/home/logan/fpcupdeluxe/lazarus \
  --primary-config-path=/home/logan/fpcupdeluxe/config_lazarus LouvorJA.lpi

# run (precisa de DISPLAY; setsid evita a shell matar o app ao expirar)
rm -f .louvorja.lock database.db-journal \
      /tmp/opencode/ljcfg2/database.db-journal   # journal do dir_config!
setsid env LOUVORJA_DIR_CONFIG=/tmp/opencode/ljcfg2/ \
  LOUVORJA_DIR_DADOS=/tmp/opencode/ljdados2/ \
  LOUVORJA_DIR_TEMP=/tmp/opencode/ljtmp2/ \
  DISPLAY=:0 ./LouvorJA > /tmp/opencode/run.log 2>&1 < /dev/null & disown

# estabilidade (N runs seguidos, mata o que sobrar)
RUNS=8 bash devtools/crashloop.sh
```

Gotchas de teste: `pkill -x LouvorJA` (nunca `-f` com o nome no mesmo
comando da shell); instância zumbi viva segura o SQLite e dá
`ADO : database is locked` no arranque seguinte; API v2 em
`http://127.0.0.1:7070/api/v2/...&token=<de configPT.ja [Servidor]>`.
