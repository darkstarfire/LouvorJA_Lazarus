#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Compara DFM x LFM por caminho de objeto e reporta objetos/props perdidos."""
import re, io, sys, collections

PAIRS = [
    ('fmMenu', '/home/logan/Downloads/src/desktop/fmMenu.dfm',
     '/home/logan/Downloads/src/desktop/port_lazarus/fmMenu.lfm'),
    ('fmIniciando', '/home/logan/Downloads/src/desktop/fmIniciando.dfm',
     '/home/logan/Downloads/src/desktop/port_lazarus/fmIniciando.lfm'),
    ('fmTransmitir', '/home/logan/Downloads/src/desktop/fmTransmitir.dfm',
     '/home/logan/Downloads/src/desktop/port_lazarus/fmTransmitir.lfm'),
    ('dmComponentes', '/home/logan/Downloads/src/desktop/dmComponentes.dfm',
     '/home/logan/Downloads/src/desktop/port_lazarus/dmComponentes.lfm'),
]

def parse(path):
    lines = io.open(path, encoding='utf-8', errors='replace').read().split('\n')
    n = len(lines)
    root = {'kind': 'obj', 'name': None, 'type': None, 'children': [],
            'props': {}, 'raw': {}, 'indent': -1}
    stack = [root]
    i = 0
    while i < n:
        raw = lines[i]
        s = raw.strip()
        m = re.match(r'^(\s*)(object|inline) (\w+)(?::\s*([\w.]+))?$', raw)
        if m:
            nm, tp = (m.group(3), m.group(4)) if m.group(4) else ('', m.group(3))
            node = {'kind': 'obj', 'name': nm, 'type': tp, 'children': [],
                    'props': {}, 'raw': {}, 'indent': len(m.group(1))}
            stack[-1]['children'].append(node)
            stack.append(node)
            i += 1
            continue
        if s in ('end', 'end>', '>'):
            if s == 'end' and len(stack) > 1:
                stack.pop()
            i += 1
            continue
        if '=' in s:
            name = s.split('=')[0].strip()
            val = s.split('=', 1)[1].strip()
            block = [raw]
            kind = 'simple'
            if val == '<' or val.endswith('= <'):
                kind = 'coll'; depth = 1; i += 1
                while i < n and depth > 0:
                    t = lines[i].strip()
                    if t.endswith('= <'): depth += 1
                    elif t == '>' or t.endswith('end>'): depth -= 1
                    block.append(lines[i]); i += 1
                stack[-1]['props'][name] = (kind, '')
                stack[-1]['raw'][name] = block
                continue  # i ja aponta p/ proxima linha
            if val == '(' or val.endswith('= ('):
                kind = 'paren'; i += 1
                while i < n:
                    block.append(lines[i])
                    if lines[i].strip().endswith(')'): break
                    i += 1
                i += 1
            elif val == '{' or val.endswith('= {'):
                kind = 'bin'; i += 1
                while i < n:
                    block.append(lines[i])
                    if lines[i].strip().endswith('}'): break
                    i += 1
                i += 1
            else:
                i += 1
            stack[-1]['props'][name] = (kind, val if kind == 'simple' else '')
            stack[-1]['raw'][name] = block
            continue
        i += 1
        continue
        i += 1
    return root

def index(root, path=()):
    """map path(tuple de nomes desde a raiz) -> node (nomes unicos por pai)"""
    d = {}
    def walk(node, pref, sib):
        ident = node['name'] or ('#%d' % sib)
        key = pref + (ident,)
        d[key] = node
        for idx, c in enumerate(node['children']):
            walk(c, key, idx)
    if root['children']:
        walk(root['children'][0], (), 0)
    return d

RENAMES = {}  # preenchido por report com inversas conhecidas

for label, dfm_path, lfm_path in PAIRS:
    D = parse(dfm_path); L = parse(lfm_path)
    di = index(D); li = index(L)
    print('=' * 70)
    print(label)
    missing_objs = [k for k in di if k not in li and k[-1].split('/')[0]]
    if missing_objs:
        print('  OBJETOS ausentes no LFM (%d):' % len(missing_objs))
        cnt = collections.Counter(di[k]['type'] for k in missing_objs)
        for t, c in cnt.most_common(20):
            print('    %-32s %d' % (t, c))
    # props por objeto casado por caminho
    prop_loss = collections.Counter()   # (dfmtype, lfmtype, prop) -> n
    bin_loss = collections.Counter()
    for k, dn in di.items():
        ln = li.get(k)
        if ln is None:
            continue
        for pname, (kind, val) in dn['props'].items():
            if pname in ln['props']:
                continue
            if kind == 'bin':
                bin_loss[(dn['type'], pname)] += 1
            else:
                prop_loss[(dn['type'], ln['type'], pname)] += 1
    if bin_loss:
        print('  BLOCO BINARIO perdido:')
        for (t, p), c in bin_loss.most_common(20):
            print('    %-40s %-14s %d' % (t, p, c))
    if prop_loss:
        print('  PROPS perdidas (tipoDFM -> tipoLFM | prop):')
        for (t, lt, p), c in prop_loss.most_common():
            same = '' if t == lt else ' (->%s)' % lt
            print('    %-34s %-16s %-24s %d' % (t, same, p, c))
