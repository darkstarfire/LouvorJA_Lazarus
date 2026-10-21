#!/usr/bin/env python3
"""Injecao de props/binarios perdidos na conversao DFM -> LFM (por NOME de
objeto), com whitelist de tipos alvo publicados na LCL.

Regras por formulario:
  rename: (prop_dfm, prop_lfm, {tipos_lfm})   p.ex. ImageList -> Images
  same:   (prop, {tipos_lfm})                 prop com o mesmo nome
  bin:    blocos binarios `Prop.Data = { hex }` copiados verbatim
  root:   props simples da raiz ausentes (ex.: ClientHeight)

Idempotente: so injeta se a prop/alvo nao existir no LFM.
"""
import re

BASE = '/home/logan/Downloads/src/desktop/'
PORT = BASE + 'port_lazarus/'

CONFIGS = {
    'fmMenu': dict(
        rename=[
            ('ImageList', 'Images', {'TSpeedButton', 'TfmColorButton'}),
            ('PngImageList', 'Images', {'TImage'}),
            ('ParentBackground', 'ParentBackground', {'TPanel'}),
            ('ColorValue', 'ColorValue', {'TfmColorButton'}),
            ('Margin', 'Margin', {'TSpeedButton'}),
            ('ImageIndex', 'ImageIndex', {'TSpeedButton'}),
            ('Down', 'Down', {'TSpeedButton'}),
        ],
        same=[
            ('Images', {'TToolBar', 'TPageControl', 'TPopupMenu'}),
            ('HotImages', {'TToolBar'}),
            ('DisabledImages', {'TToolBar'}),
        ],
        bin=['Icon.Data', 'Picture.Data'],
        root=[],
    ),
    'fmIniciando': dict(
        rename=[],
        same=[],
        bin=['Icon.Data', 'Picture.Data'],
        root=[],
    ),
    'fmTransmitir': dict(
        rename=[
            ('ImageList', 'Images', {'TSpeedButton'}),
            ('ImageIndex', 'ImageIndex', {'TSpeedButton'}),
            ('Down', 'Down', {'TSpeedButton'}),
            ('Margin', 'Margin', {'TSpeedButton'}),
        ],
        same=[],
        bin=[],
        root=['ClientHeight', 'ClientWidth', 'Color'],
    ),
}

HDR = re.compile(r'^(object|inline) (\w+): (\w+)$')


def event(line):
    s = line.strip()
    if HDR.match(s):
        return ('push', 'obj')
    if s == 'item':
        return ('push', 'itm')
    if s.endswith('= <'):
        return ('push', 'col')
    if s.endswith('= ('):
        return ('push', 'par')
    if s == 'end':
        return ('pop', 'end')
    if s == 'end>':
        return ('pop', 'end>')
    if s == '>':
        return ('pop', '>')
    if s == ')':
        return ('pop', ')')
    return None


def pop_stack(stack, val):
    if val == 'end':
        stack.pop()
    elif val == 'end>':
        if stack and stack[-1] == 'itm':
            stack.pop()
        if stack and stack[-1] == 'col':
            stack.pop()
    else:  # '>' ou ')'
        stack.pop()


def step(stack, line):
    """Um passo de aninhamento; True se a linha foi tratada como evento."""
    ev = event(line)
    if ev:
        k, v = ev
        if k == 'push':
            stack.append(v)
        else:
            pop_stack(stack, v)
        return True
    # fecho de '... = (' pode vir embutido no fim de linha: `0)`
    if line.strip().endswith(')') and stack and stack[-1] == 'par':
        stack.pop()
        return True
    return False


def find_close(lines, i):
    """i = indice do header object/inline. Retorna indice da linha de fecho."""
    stack = ['obj']
    i += 1
    while i < len(lines):
        if step(stack, lines[i]) and not stack:
            return i
        i += 1
    raise RuntimeError('objeto nao fechado a partir de %d' % i)


def object_map(lines):
    """nome -> dict(type, start, close, props{nome: (indent, valor)},
    bins{nome: [linhas]}) para props diretas (profundidade 1)."""
    out = {}
    for i, line in enumerate(lines):
        m = HDR.match(line.strip())
        if not m:
            continue
        name = m.group(2)
        close = find_close(lines, i)
        obj = dict(type=m.group(3), start=i, close=close, props={}, bins={})
        stack = ['obj']
        j = i + 1
        while j < close:
            if len(stack) == 1:
                pm = re.match(r'^(\s+)([\w.]+) = ([^<{(].*)$', lines[j])
                if pm:
                    obj['props'][pm.group(2)] = (pm.group(1), pm.group(3))
                    j += 1
                    continue
                bm = re.match(r'^(\s+)([\w.]+) = \{$', lines[j])
                if bm:
                    blk = [lines[j]]
                    k = j + 1
                    while k < close and not blk[-1].rstrip().endswith('}'):
                        blk.append(lines[k])
                        k += 1
                    obj['bins'][bm.group(2)] = blk
                    j = k
                    continue
            step(stack, lines[j])
            j += 1
        out[name] = obj
    return out


def prop_pos(lines, obj):
    """Posicao de insercao de props/binarios: ANTES do primeiro filho
    (object/inline) — LFM nao aceita props depois dos filhos. Se nao houver
    filho, a linha de fecho."""
    stack = ['obj']
    j = obj['start'] + 1
    while j < obj['close']:
        if len(stack) == 1 and HDR.match(lines[j].strip()):
            return j
        step(stack, lines[j])
        j += 1
    return obj['close']


def run(form, dfm_path, lfm_path, cfg):
    dfm = open(dfm_path, encoding='utf-8', errors='replace').read().split('\n')
    text = open(lfm_path, encoding='utf-8', errors='replace').read()
    lfm = text.split('\n')
    dm = object_map(dfm)
    lm = object_map(lfm)
    root_name = HDR.match(lfm[0].strip()).group(2)
    inserts = []  # (idx, [linhas]) — aplicados em ordem desc. de idx
    stats = {}

    def bump(rule):
        stats[rule] = stats.get(rule, 0) + 1

    for name, lo in lm.items():
        dobj = dm.get(name)
        if dobj is None:
            continue
        pos = prop_pos(lfm, lo)
        for (dp, lp, types) in cfg['rename']:
            if lo['type'] not in types:
                continue
            if dp not in dobj['props'] or lp in lo['props']:
                continue
            ind, value = dobj['props'][dp]
            inserts.append((pos, ['%s%s = %s' % (ind, lp, value)]))
            bump('%s -> %s [%s]' % (dp, lp, lo['type']))
        for (p, types) in cfg['same']:
            if lo['type'] not in types:
                continue
            if p not in dobj['props'] or p in lo['props']:
                continue
            ind, value = dobj['props'][p]
            inserts.append((pos, ['%s%s = %s' % (ind, p, value)]))
            bump('%s [%s]' % (p, lo['type']))
        for b in cfg['bin']:
            if b in dobj['bins'] and b not in lo['bins'] and b not in lo['props']:
                inserts.append((pos, dobj['bins'][b]))
                bump('BIN %s [%s]' % (b, name))
        if name == root_name:
            for p in cfg['root']:
                if p in dobj['props'] and p not in lo['props']:
                    ind, value = dobj['props'][p]
                    inserts.append((pos, ['%s%s = %s' % (ind, p, value)]))
                    bump('ROOT %s' % p)

    inserts.sort(key=lambda t: -t[0])
    for idx, lns in inserts:
        lfm[idx:idx] = lns

    out = '\n'.join(lfm)
    if text.endswith('\n'):
        out += '\n'
    open(lfm_path, 'w', encoding='utf-8').write(out)
    print('== %s: %d insercoes (%d linhas)' % (
        form, len(inserts), sum(len(l) for _, l in inserts)))
    for k in sorted(stats, key=lambda x: -stats[x]):
        print('   %4d  %s' % (stats[k], k))


if __name__ == '__main__':
    for form, cfg in CONFIGS.items():
        run(form, BASE + form + '.dfm', PORT + form + '.lfm', cfg)
