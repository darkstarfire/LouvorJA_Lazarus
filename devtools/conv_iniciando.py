#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""fmIniciando.dfm (Delphi) -> port_lazarus/fmIniciando.lfm (Lazarus/LCL).

DFM simples (TPanel/TImage/TLabel/TValueListEditor/TTimer): nao ha controles
bsSkin. Mantem blocos binarios (Icon.Data/Picture.Data) porque o TPicture.ReadData
do LCL entende o formato Delphi (09 + 'TPngImage' + PNG / .ico cru).
Cai so o que nao existe na LCL: ColWidths (colecao), Margins.*, AlignWithMargins,
TextHeight e Explicit*.
"""
import io, re, sys

SRC = '/home/logan/Downloads/src/desktop/fmIniciando.dfm'
DST = '/home/logan/Downloads/src/desktop/port_lazarus/fmIniciando.lfm'

DROP_LINE = re.compile(
    r'^\s*(ColWidths\s*=|TextHeight\s*=|Margins\.|AlignWithMargins\s*=|Explicit)'
)
BIN_START = re.compile(r'^\s*(Icon|Picture|Glyph|Data)\.Data\s*=\s*\{')

def main():
    lines = io.open(SRC, encoding='latin-1').read().split('\n')
    out = []
    i = 0
    n = len(lines)
    dropped_cols = dropped_bin = 0
    while i < n:
        l = lines[i]
        if BIN_START.match(l):
            # bloco binario: ate a linha que fecha a chave na mesma indentacao
            if l.rstrip().endswith('}'):
                i += 1
                continue
            indent = len(l) - len(l.lstrip())
            i += 1
            while i < n:
                cur = lines[i]
                if cur.strip() == '}' and (len(cur) - len(cur.lstrip())) == indent:
                    i += 1
                    break
                i += 1
            dropped_bin += 1
            continue
        if l.strip().startswith('ColWidths = ('):
            i += 1
            while i < n and lines[i].strip() != ')':
                i += 1
            i += 1  # consome ')'
            dropped_cols += 1
            continue
        if DROP_LINE.match(l):
            i += 1
            continue
        out.append(l)
        i += 1

    # sujeira gerada: linhas em branco duplicadas no fim de blocos
    text = '\n'.join(out)
    text = re.sub(r'\n{3,}', '\n\n', text)
    io.open(DST, 'w', encoding='latin-1').write(text)
    print('escrito %s (%d linhas) | ColWidths caiu=%d binarios caiu=%d'
          % (DST, text.count('\n') + 1, dropped_cols, dropped_bin))

main()
