#!/bin/bash
set -e

# === CONFIGURAÇÃO DO LOUVORJA ===
APP_TITLE="LouvorJA"
EXEC_NAME="LouvorJA"
VERSION="27.2.188"
DATA_DIR="config" # <-- MANTENHA O NOME DA PASTA COM AS SUBPASTAS QUE VOCÊ JÁ TINHA CONFIGURADO
FONTS_DIR="fontes"
# Páginas do servidor embutido (controle remoto, espelho, documentação da API
# em /api/v2/docs). Versionadas no repositório, como na pasta server/ do
# oficial; o programa as serve a partir de config/server.
SERVER_DIR="server"
BG_IMAGE="fundo_letra.png"
# O SQLite é aberto em tempo de execução pelo nome "libsqlite3.so" (SQLdb do
# FPC): o ldd não o mostra e só o .so.0 não basta. Vai ao lado do executável.
SQLITE_LIB="/usr/lib64/libsqlite3.so"
DIST_DIR="${APP_TITLE}-${VERSION}-linux-x86_64"
QT6_PLUGINS="/usr/lib64/qt6/plugins"
# Traduções do próprio Qt (textos dos diálogos de arquivo/cor desenhados pelo
# Qt). Os botões/títulos do LCL já vão embutidos no executável (uTraducaoLCL).
QT6_TRANSLATIONS=""
for d in /usr/share/qt6/translations /usr/lib64/qt6/translations /usr/lib/qt6/translations; do
    if [ -f "$d/qtbase_pt_BR.qm" ]; then QT6_TRANSLATIONS="$d"; break; fi
done
# ================================

echo "1. Verificando arquivos e pastas necessários..."
for req in "$EXEC_NAME" "libbass.so" "libbassopus.so" "$BG_IMAGE"; do
    if [ ! -f "$req" ]; then
        echo "ERRO: Arquivo '$req' não encontrado na pasta atual."
        exit 1
    fi
done

for dir in "$DATA_DIR" "$FONTS_DIR" "$SERVER_DIR"; do
    if [ ! -d "$dir" ]; then
        echo "ERRO: Pasta '$dir' não encontrada na pasta atual."
        exit 1
    fi
done

if [ ! -f "$SQLITE_LIB" ]; then
    echo "ERRO: Biblioteca '$SQLITE_LIB' não encontrada neste sistema."
    exit 1
fi

echo "2. Limpando e criando estrutura de diretórios..."
rm -rf "$DIST_DIR" "${DIST_DIR}.tar.gz"
mkdir -p "$DIST_DIR/lib" \
         "$DIST_DIR/plugins/platforms" \
         "$DIST_DIR/plugins/xcbglintegrations" \
         "$DIST_DIR/plugins/imageformats" \
         "$DIST_DIR/plugins/iconengines" \
         "$DIST_DIR/plugins/styles" \
         "$DIST_DIR/translations"

echo "3. Copiando executável, bibliotecas BASS e SQLite, recursos e libQt6Pas..."
cp "$EXEC_NAME" "$DIST_DIR/"
strip --strip-unneeded "$DIST_DIR/$EXEC_NAME"

# Copia libbass e libbassopus para a raiz e garante permissão de execução
cp -L "libbass.so" "$DIST_DIR/"
cp -L "libbassopus.so" "$DIST_DIR/"
# SQLite com os dois nomes: o que o programa abre e o que outras bibliotecas pedem
cp -L "$SQLITE_LIB" "$DIST_DIR/libsqlite3.so"
ln -s libsqlite3.so "$DIST_DIR/libsqlite3.so.0"
chmod +x "$DIST_DIR/"*.so

# Copia a imagem de fundo e as pastas de dados e fontes preservando permissões
cp -a "$BG_IMAGE" "$DIST_DIR/"
# Da pasta de dados ficam de fora as músicas (config/musicas): o programa as
# baixa quando o usuário pede. A pasta vai vazia.
mkdir -p "$DIST_DIR/$DATA_DIR"
tar -C "$DATA_DIR" --exclude=./musicas -cf - . | tar -C "$DIST_DIR/$DATA_DIR" -xpf -
mkdir -p "$DIST_DIR/$DATA_DIR/musicas"
cp -a "$FONTS_DIR" "$DIST_DIR/"

# Páginas do servidor: as versionadas substituem as da pasta de dados (são
# estáticas e acompanham a versão). O file/file.ja não: é o estado que o
# programa grava a cada slide, e só entra o modelo vazio quando faltar.
mkdir -p "$DIST_DIR/$DATA_DIR/server/file"
cp "$SERVER_DIR/"*.html "$DIST_DIR/$DATA_DIR/server/"
if [ ! -f "$DIST_DIR/$DATA_DIR/server/file/file.ja" ]; then
    cp "$SERVER_DIR/file/file.ja" "$DIST_DIR/$DATA_DIR/server/file/"
fi

# Copia a libQt6Pas do Slackware para a subpasta lib/
cp -L /usr/lib64/libQt6Pas.so.6 "$DIST_DIR/lib/"

echo "4. Copiando plugins essenciais do Qt6..."
cp "$QT6_PLUGINS/platforms/libqxcb.so" "$DIST_DIR/plugins/platforms/"
cp "$QT6_PLUGINS/platforms/libqwayland"*.so "$DIST_DIR/plugins/platforms/" 2>/dev/null || true
cp "$QT6_PLUGINS/xcbglintegrations/"*.so "$DIST_DIR/plugins/xcbglintegrations/" 2>/dev/null || true
cp "$QT6_PLUGINS/imageformats/"*.so "$DIST_DIR/plugins/imageformats/" 2>/dev/null || true
cp "$QT6_PLUGINS/iconengines/"*.so "$DIST_DIR/plugins/iconengines/" 2>/dev/null || true

# Estilo Kvantum (opção "Tema da interface" do LouvorJA). Opcional: sem ele o
# pacote funciona e a opção aparece como "Kvantum (não instalado)". O tema
# usado é o do Kvantum Manager de quem roda o programa (~/.config/Kvantum);
# sem configuração, o Kvantum usa o tema embutido dele.
if [ -f "$QT6_PLUGINS/styles/libkvantum.so" ]; then
    cp "$QT6_PLUGINS/styles/libkvantum.so" "$DIST_DIR/plugins/styles/"
    echo "   Kvantum incluído (plugins/styles/libkvantum.so)."
else
    echo "   AVISO: Kvantum para Qt6 não encontrado; o pacote sai sem a opção Kvantum."
fi

echo "4b. Copiando traduções do Qt em português (pt_BR)..."
if [ -n "$QT6_TRANSLATIONS" ]; then
    cp "$QT6_TRANSLATIONS/qtbase_pt_BR.qm" "$DIST_DIR/translations/"
    cp "$QT6_TRANSLATIONS/qt_pt_BR.qm" "$DIST_DIR/translations/" 2>/dev/null || true
    echo "   Traduções copiadas de $QT6_TRANSLATIONS."
else
    echo "   AVISO: qtbase_pt_BR.qm não encontrado; diálogos de arquivo/cor do Qt ficarão em inglês."
fi

echo "5. Coletando bibliotecas dependentes (Qt6, ICU, etc.)..."
collect_deps() {
    local target="$1"
    ldd "$target" | grep "=> /" | awk '{print $3}' | while read -r lib; do
        local base=$(basename "$lib")
        case "$base" in
            libc.so*|libm.so*|libdl.so*|librt.so*|libpthread.so*|ld-linux*|\
            libGL*.so*|libEGL*.so*|libdrm.so*|libX11.so*|libxcb.so*|libwayland-client.so*|\
            libasound.so*|libpulse*.so*|libbass*.so|libsqlite3.so*)
                continue
                ;;
        esac
        if [ ! -f "$DIST_DIR/lib/$base" ]; then
            cp -L "$lib" "$DIST_DIR/lib/"
        fi
    done
}

# Rastreia dependências do LouvorJA, libQt6Pas, bibliotecas BASS e plugins Qt6
collect_deps "$DIST_DIR/$EXEC_NAME"
collect_deps "$DIST_DIR/lib/libQt6Pas.so.6"
collect_deps "$DIST_DIR/libbass.so"
collect_deps "$DIST_DIR/libbassopus.so"
collect_deps "$DIST_DIR/libsqlite3.so"

for plugin in "$DIST_DIR/plugins/platforms/"*.so \
              "$DIST_DIR/plugins/imageformats/"*.so \
              "$DIST_DIR/plugins/iconengines/"*.so \
              "$DIST_DIR/plugins/styles/"*.so; do
    [ -f "$plugin" ] && collect_deps "$plugin"
done

# Segunda passagem para dependências indiretas dentro de lib/
for lib in "$DIST_DIR/lib/"*.so*; do
    collect_deps "$lib"
done

echo "6. Ajustando RPATH e criando qt.conf..."
cat <<EOF > "$DIST_DIR/qt.conf"
[Paths]
Plugins = plugins
Translations = translations
EOF

if command -v patchelf >/dev/null 2>&1; then
    patchelf --set-rpath '$ORIGIN:$ORIGIN/lib' "$DIST_DIR/$EXEC_NAME"
    patchelf --set-rpath '$ORIGIN' "$DIST_DIR/libbass.so"
    patchelf --set-rpath '$ORIGIN' "$DIST_DIR/libbassopus.so"
    patchelf --set-rpath '$ORIGIN:$ORIGIN/lib' "$DIST_DIR/libsqlite3.so"
    patchelf --set-rpath '$ORIGIN:$ORIGIN/..' "$DIST_DIR/lib/"*.so*
    patchelf --set-rpath '$ORIGIN/../../lib' "$DIST_DIR/plugins/platforms/"*.so
    patchelf --set-rpath '$ORIGIN/../../lib' "$DIST_DIR/plugins/xcbglintegrations/"*.so 2>/dev/null || true
    patchelf --set-rpath '$ORIGIN/../../lib' "$DIST_DIR/plugins/imageformats/"*.so 2>/dev/null || true
    patchelf --set-rpath '$ORIGIN/../../lib' "$DIST_DIR/plugins/iconengines/"*.so 2>/dev/null || true
    patchelf --set-rpath '$ORIGIN/../../lib' "$DIST_DIR/plugins/styles/"*.so 2>/dev/null || true
else
    echo "AVISO: patchelf não encontrado. Configure -k'-rpath=\$ORIGIN:\$ORIGIN/lib' nas opções do Lazarus."
fi

echo "7. Gerando arquivo .tar.gz e limpando pasta temporária..."
tar -czf "${DIST_DIR}.tar.gz" "$DIST_DIR"
rm -rf "$DIST_DIR"

echo "Concluído! Pacote gerado: ${DIST_DIR}.tar.gz"
