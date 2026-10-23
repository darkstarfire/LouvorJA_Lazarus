#!/bin/bash
# Envia o conteudo de port_lazarus/ para a raiz do repo novo do usuario.
#
# O repo novo (darkstarfire/LouvorJA_Lazarus) contem APENAS o port, com o
# conteudo de port_lazarus/ na raiz — por isso o push usa `git subtree split`
# (gera uma branch temporaria so com o prefixo) e FORCE push (a remota e
# sempre uma reconstrucao da mesma historia filtrada).
#
# Uso: ./devtools/push_port.sh   (rodar de qualquer lugar; repo e localizado)
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
REMOTE="${REMOTE:-meu}"
BRANCH="${BRANCH:-port_lazarus}"
WORK_BRANCH="port_lazarus_root"

cd "$REPO_DIR"

# 1. Branch temporaria: historia filtrada para o prefixo port_lazarus/,
#    com o conteudo dele na raiz.
echo ">> subtree split de port_lazarus/ (151+ commits, pode levar ~30s)..."
git subtree split --prefix=port_lazarus -b "$WORK_BRANCH" >/dev/null

# 2. Force push para a main do repo novo.
echo ">> push -f $WORK_BRANCH -> $REMOTE/main ..."
git push -f "$REMOTE" "$WORK_BRANCH:main"

# 3. Limpa a branch temporaria local (a remota ja tem o resultado).
git branch -D "$WORK_BRANCH"

echo ">> OK. https://github.com/darkstarfire/LouvorJA_Lazarus"
