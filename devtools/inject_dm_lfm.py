#!/usr/bin/env python3
"""Injeta os 5 objetos TbsPngImageList (282 PNGs) do dmComponentes.dfm
dentro do dmComponentes.lfm, mantendo apenas props suportadas pelo stub:

  object <nome>: TbsPngImageList
    PngWidth = N      (ANTES das imagens, para dar o tamanho a lista)
    PngHeight = N
    PngImages = <
      item ...
        PngImage.Data = { hex }
      end>
  end

Exclui: Bitmap (formato VCL, LCL nao tem a propriedade), Left/Top
(TImageList nao publica), ColorDepth.
Reordena PngWidth/PngHeight antes de PngImages (no DFM vem depois).
"""
import re
import sys

DFM = '/home/logan/Downloads/src/desktop/dmComponentes.dfm'
LFM = '/home/logan/Downloads/src/desktop/port_lazarus/dmComponentes.lfm'
NAMES = ['ico_16x16', 'ico_24x24', 'ico_40x40', 'ico_64x64', 'ico_flags']

dfm = open(DFM, encoding='utf-8', errors='replace').read().split('\n')
text = open(LFM, encoding='utf-8', errors='replace').read()
lfm = text.split('\n')

# idempotencia
if any(f'object {n}: TbsPngImageList' in l for l in lfm for n in NAMES):
    print('ja injetado, saindo')
    sys.exit(0)

objs = []
for name in NAMES:
    s = next(k for k, l in enumerate(dfm) if l == f'  object {name}: TbsPngImageList')
    e = next(k for k in range(s + 1, len(dfm))
             if re.match(r'^  object \w+: \w+$', dfm[k]) or dfm[k] == 'end')
    b = dfm[s:e]
    pw = next(l.strip() for l in b if l.strip().startswith('PngWidth ='))
    ph = next(l.strip() for l in b if l.strip().startswith('PngHeight ='))
    ci = next(i for i, l in enumerate(b) if l.rstrip().endswith('= <'))
    ce = next(i for i, l in enumerate(b) if l.strip() == 'end>')
    coll = b[ci:ce + 1]
    n_items = sum(1 for l in coll if l.strip() == 'item')
    objs.append(f'  object {name}: TbsPngImageList')
    objs.append(f'    {pw}')
    objs.append(f'    {ph}')
    objs.extend(coll)
    objs.append('  end')
    print(f'{name}: {n_items} itens, {len(coll)} linhas de colecao')

# insere antes do 'end' raiz (ultima linha nao-vazia)
last = len(lfm) - 1
while last > 0 and lfm[last].strip() == '':
    last -= 1
assert lfm[last].strip() == 'end', f'linha {last} nao e end raiz: {lfm[last]!r}'
lfm = lfm[:last] + objs + lfm[last:]
out = '\n'.join(lfm)
if text.endswith('\n'):
    out += '\n'
open(LFM, 'w', encoding='utf-8').write(out)
print(f'injetados {len(objs)} linhas; LFM agora com {len(lfm)} linhas')
