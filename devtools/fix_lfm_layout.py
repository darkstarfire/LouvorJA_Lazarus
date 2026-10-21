#!/usr/bin/env python3
"""Correcoes pos-conversao DFM -> LFM (LCL):

1) Filhos diretos de objetos DFM `TGridPanel` (viraram TPanel na LCL, que nao
   tem TGridPanel): remove a prop Align — no Delphi ela valia relativo a celula
   da grid; na LCL valeria relativo ao panel inteiro, sobrepondo os irmaos.
   Usa a geometria estatica Left/Top/Width/Height (presente em todos os filos
   reais, = posicao calculada da celula no design time).

2) Objetos cujo DFM tem `CaptionMode = False` ou `ShowCaption = False` e cujo
   tipo LLM pinta Caption (TPanel/TGroupBox/TCheckGroup/TRadioGroup): remove a
   prop Caption (no Delphi nao era exibida; na LCL aparecia texto lixo tipo
   'bsSkinPanel1'/'GridPanel55').

Idempotente: so remove se a linha existir.
"""
import re
import sys

sys.path.insert(0, '/tmp/opencode')
from inject_fm import BASE, PORT, object_map

PAINTERS = {'TPanel', 'TGroupBox', 'TCheckGroup', 'TRadioGroup'}
GEOM = ('Left', 'Top', 'Width', 'Height')
HDR2 = re.compile(r'^(\s*)(object|inline) (\w+): (\w+)$')


def build_parent(lines):
    parent = {}
    stack = []  # (indent, name)
    for ln in lines:
        m = HDR2.match(ln)
        if m:
            ind = len(m.group(1))
            while stack and stack[-1][0] >= ind:
                stack.pop()
            parent[m.group(3)] = stack[-1][1] if stack else None
            stack.append((ind, m.group(3)))
    return parent


def prop_line(lines, obj, key):
    """Indice da linha `key = ...` de props diretas (profundidade 1)."""
    from inject_fm import HDR, step
    stack = ['obj']
    j = obj['start'] + 1
    while j < obj['close']:
        if len(stack) == 1:
            m = re.match(r'^(\s+)([\w.]+) = ', lines[j])
            if m and m.group(2) == key:
                return j
        step(stack, lines[j])
        j += 1
    return None


def process(form, dry=False):
    dfm_p = BASE + form + '.dfm'
    lfm_p = PORT + form + '.lfm'
    try:
        dlines = open(dfm_p, encoding='utf-8', errors='replace').read().split('\n')
    except FileNotFoundError:
        print('%s: sem DFM, pulando' % form)
        return
    llines = open(lfm_p, encoding='utf-8', errors='replace').read().split('\n')
    dm = object_map(dlines)
    lm = object_map(llines)
    parent = build_parent(llines)

    drop = {}  # indice -> motivo
    stats = {}

    def bump(k):
        stats[k] = stats.get(k, 0) + 1

    for name, lo in lm.items():
        # (1) filho de gridpanel -> remove Align
        p = parent.get(name)
        dobj = dm.get(p) if p else None
        if dobj is not None and dobj['type'] == 'TGridPanel' and 'Align' in lo['props']:
            if all(g in lo['props'] for g in GEOM):
                idx = prop_line(llines, lo, 'Align')
                if idx is not None and idx not in drop:
                    drop[idx] = 'align'
                    bump('align[%s]' % lo['props']['Align'][1])
            else:
                bump('align-SEM-GEOMETRIA[%s:%s]' % (name, lo['type']))

        d = dm.get(name)
        # (1b) restos de TGridPanel: caption de designer ('GridPanel55') nunca
        # e conteudo significativo; remove se sobrou no LFM.
        if d is not None and d['type'] == 'TGridPanel' and 'Caption' in lo['props']:
            idx = prop_line(llines, lo, 'Caption')
            if idx is not None and idx not in drop:
                drop[idx] = 'caption'
                bump('caption[TPanel/gp]')

        # (2) Caption oculta no Delphi
        if d is None or lo['type'] not in PAINTERS or 'Caption' not in lo['props']:
            continue
        cm = d['props'].get('CaptionMode', ('', ''))[1]
        sc = d['props'].get('ShowCaption', ('', ''))[1]
        if cm == 'False' or sc == 'False':
            idx = prop_line(llines, lo, 'Caption')
            if idx is not None and idx not in drop:
                drop[idx] = 'caption'
                bump('caption[%s/%s]' % (lo['type'], 'cm' if cm == 'False' else 'sc'))

    if not dry:
        for idx in sorted(drop, reverse=True):
            del llines[idx]
        open(lfm_p, 'w', encoding='utf-8').write('\n'.join(llines))

    n_a = sum(v for k, v in stats.items() if k.startswith('align'))
    n_c = sum(v for k, v in stats.items() if k.startswith('caption'))
    print('%s: removidos %d Align (filhos de grid) + %d Caption%s'
          % (form, n_a, n_c, '' if dry else ' -> salvo'))
    for k in sorted(stats):
        print('    %s: %d' % (k, stats[k]))


if __name__ == '__main__':
    dry = '--dry' in sys.argv
    for f in ('fmMenu', 'fmTransmitir', 'fmIniciando'):
        process(f, dry=dry)
