#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Conversor fmMenu.dfm (Delphi, controls bsSkin*) -> fmMenu.lfm (Lazarus/LCL).

Mesma filosofia do conv_transmitir.py, porem dirigido por tabela:
  - TYPE_MAP mapeia tipos bsSkin/TGridPanel/... para classes LCL; None = descarta
    o objeto (e todo o sub-arvore) e o field correspondente sai do PAS.
  - KEEP_ROOTS: whitelist de propriedades; qualquer 'On*' tambem entra.
  - Colecoes '= <' so sobrevivem para TDBGrid.Columns / TListView.Columns /
    TTabControl.Tabs; as demais (TGridPanel.*, TbsRibbon.Tabs, ...) caem.
  - Blocos binarios (Icon.Data, Picture.Data, Glyph...) saem.
  - Referencias a componentes do DM ausentes no port (bsSkinData1, ico_*) caem.
  - 'Items = <>' (colecao vazia) cai: nao perde nada e evita erro de streaming.

Gera tambem /tmp/opencode/fmMenu_lfm_props.txt (classe<TAB>prop<TAB>valor) para
o validador RTTI lfmvalidate.

Pipeline pos-Delphi 10.2 (lista completa em /home/logan/Andamento_port):
  1. este conversor   -> props/estrutura portaveis
  2. inject_fm.py     -> copia do DFM props/binarios ausentes por NOME de objeto
                         (ImageList->Images, PngImageList->Images, Icon.Data,
                         Picture.Data, ColorValue, Margin, Down, ImageIndex...)
  3. fix_lfm_layout.py -> (a) remove Align de filhos diretos de TGridPanel
                         (LCL nao tem TGridPanel: usa Left/Top/Width/Height);
                         (b) remove Caption de objetos com CaptionMode/ShowCaption
                         False no DFM e de TGridPanel (caption-lixo de designer).
  Depois: `touch` nos .pas do form e rebuild (lazbuild nao recompila so com LFM).
"""
import io, re, sys, collections

SRC = '/home/logan/Downloads/src/desktop/fmMenu.dfm'
DST = '/home/logan/Downloads/src/desktop/port_lazarus/fmMenu.lfm'
PROPS_TXT = '/tmp/opencode/fmMenu_lfm_props.txt'
DM_PAS = '/home/logan/Downloads/src/desktop/port_lazarus/dmComponentes.pas'

# ---------------------------------------------------------------- DM portado
dm_fields = set(re.findall(
    r'^\s{2,4}(\w+)\s*:\s*(TSQLQuery|TDataSource|TBufDataset|TTimer|TSQLite3Connection|'
    r'TSQLTransaction|TStringField|TIntegerField|TDateTimeField|TFloatField|TBCDField)',
    io.open(DM_PAS, encoding='utf-8', errors='replace').read(), re.M))
# todos os fields publicos do DM (para checar refs DM.x)
dm_fields = set(re.findall(r'^\s+(\w+)\s*:\s*T\w+;', io.open(DM_PAS, encoding='utf-8',
                  errors='replace').read(), re.M))

# ------------------------------------------------------------- mapa de tipos
TYPE_MAP = {
    # ribbon / abas
    'TbsRibbon':            'TPageControl',
    'TbsRibbonPage':        'TTabSheet',
    'TbsRibbonGroup':       'TGroupBox',
    'TbsRibbonDivider':     None,
    'TbsAppMenu':           'TPageControl',
    'TbsAppMenuPage':       'TTabSheet',
    'TbsSkinPageControl':   'TPageControl',
    'TbsSkinTabSheet':      'TTabSheet',
    'TbsSkinTabControl':    'TTabControl',
    'TbsSkinDivider':       None,
    'TbsBusinessSkinForm':  None,
    # paineis
    'TbsSkinPanel':         'TPanel',
    'TbsSkinExPanel':       'TPanel',
    'TbsSkinScrollPanel':   'TScrollBox',
    'TGridPanel':           'TPanel',
    'TbsSkinStatusPanel':   'TPanel',
    'TbsSkinStatusBar':     'TStatusBar',
    'TbsSkinToolBar':       'TToolBar',
    'TbsSkinGroupBox':      'TGroupBox',
    'TbsSkinButtonGroup':   'TListBox',
    'TbsSkinOfficeGallery': 'TListBox',
    'TbsSkinBevel':         'TBevel',
    'TbsSkinScrollBox':     'TScrollBox',
    'TbsSkinScrollBar':     'TScrollBar',
    'TbsSkinPopupMenu':     'TPopupMenu',
    # texto
    'TbsSkinStdLabel':      'TLabel',
    'TbsSkinLabel':         'TLabel',
    'TbsSkinLinkLabel':     'TLabel',
    'TbsPngImageView':      'TImage',
    'TbsSkinRichEdit':      'TMemo',
    'TbsSkinMemo':          'TMemo',
    'TbsSkinEdit':          'TEdit',
    'TbsSkinFileEdit':      'TFileNameEdit',
    'TbsSkinMaskEdit':      'TMaskEdit',
    'TbsSkinSpinEdit':      'TSpinEdit',
    # botoes / combos
    'TbsSkinSpeedButton':   'TSpeedButton',
    'TbsSkinMenuSpeedButton': 'TSpeedButton',
    'TbsSkinColorButton':   'TfmColorButton',   # classe propria (ColorValue)
    'TbsSkinButton':        'TButton',
    'TbsSkinButtonEx':      'TButton',
    'TbsSkinCheckBox':      'TCheckBox',
    'TbsSkinComboBox':      'TComboBox',
    'TbsSkinComboBoxEx':    'TComboBox',
    'TbsSkinFontComboBox':  'TComboBox',
    'TbsSkinCheckGroup':    'TCheckGroup',
    'TbsSkinRadioGroup':    'TRadioGroup',
    'TbsSkinCheckListBox':  'TCheckListBox',
    'TbsSkinListBox':       'TListBox',
    'TbsSkinOfficeListBox': 'TCheckListBox',
    'TbsSkinListView':      'TListView',
    'TbsSkinGauge':         'TProgressBar',
    'TMonthCalendar':       'TCalendar',
    # banco
    'TbsSkinDBGrid':        'TDBGrid',
    'TbsSkinDbGrid':        'TDBGrid',
    'TbsSkinCustomDBGrid':  'TDBGrid',
    'TbsSkinDBCtrlGrid':    'TDBGrid',
    'TDBCtrlGrid':          'TDBGrid',
    'TbsSkinDBText':        'TDBText',
    'TbsSkinDBLookupComboBox': 'TDBLookupComboBox',
    'TbsColumn':            'TColumn',
}

# propriedades mantidas (raiz antes do primeiro ponto)
KEEP_ROOTS = set('''
Left Top Width Height ClientWidth ClientHeight Align
Anchors TabOrder TabStop BorderWidth DockSite Color
Caption Text Enabled Visible ParentColor Font ParentFont Hint ShowHint
ParentShowHint Tag Cursor AutoSize WordWrap Alignment Layout BevelOuter
BevelInner BorderStyle BorderIcons Position WindowState KeyPreview Center
Stretch Transparent ReadOnly MaxLength CharCase PasswordChar Sorted ItemIndex
Items Lines ScrollBars HideSelection Style DropDownCount MultiSelect Checked
State GroupIndex Down Flat NumGlyphs Spacing ShowCaption ImageIndex DataSource
DataField ListSource KeyField ListField FieldName Options EditMask Date Value
Min Max Increment Kind SmallChange LargeChange PageSize DefaultDrawing RowSelect
Checkboxes ColumnClick GridLines ViewStyle AlphaBlend AlphaBlendValue
DoubleBuffered ParentDoubleBuffered ColWidths Strings TitleCaptions
HorzScrollBar VertScrollBar Columns ActivePage TabIndex
ImageList Images HotImages DisabledImages PngImageList
ParentBackground ColorValue Margin
'''.split())

# colecoes '= <' mantidas por classe ALVO
COLL_KEEP = {
    'TDBGrid':     {'Columns'},
    'TListView':   {'Columns'},
    'TTabControl': {'Tabs'},
}

# renomeia propriedade (raiz) por classe alvo
PROP_RENAME = {
    'TProgressBar': {'MinValue': 'Min', 'MaxValue': 'Max', 'Value': 'Position'},
    'TPanel':       {'BorderStyle': 'BevelOuter'},  # TbsSkinStatusPanel: bvFrame
    'TListBox':     {'OnItemClick': 'OnClick', 'OnButtonClicked': 'OnClick'},
    'TCalendar':    {'Date': 'DateTime'},
    'TDBGrid':      {'OnClick': 'OnCellClick'},  # LCL TDBGrid nao publica OnClick
    # imagem: VCL publica ImageList/PngImageList; LCL publica Images (TCustomImage,
    # TSpeedButton, TToolBar, TPopupMenu, TPageControl...)
    'TSpeedButton': {'ImageList': 'Images'},
    'TfmColorButton': {'ImageList': 'Images'},
    'TImage':       {'PngImageList': 'Images', 'ImageList': 'Images'},
}

# dropa prop mesmo que esteja na whitelist (uma entrada por classe!)
PER_TYPE_DROP = {
    'TPageControl':  {'Tabs', 'Items', 'OnChangePage', 'OnClose', 'OnClick'},
    'TTabControl':   {'OnClose'},
    'TTabSheet':     {'Align'},
    'TLabel':        {'BorderStyle', 'TabOrder'},  # TGraphicControl: sem TabOrder
    'TGroupBox':     {'BorderStyle', 'OnDialogButtonClick', 'Checked',
                      'Spacing', 'NumGlyphs'},
    'TRadioGroup':   {'BorderStyle', 'Checked', 'Spacing', 'NumGlyphs'},
    'TCheckGroup':   {'BorderStyle', 'Checked', 'Spacing', 'NumGlyphs'},
    'TStatusBar':    {'Caption', 'Checked', 'TabOrder', 'Spacing', 'NumGlyphs',
                      'BorderStyle'},
    'TToolBar':      {'Checked', 'Spacing', 'NumGlyphs', 'BorderStyle'},
    'TPanel':        {'OnClose', 'ShowCaption', 'NumGlyphs', 'Spacing', 'Checked',
                      'Transparent', 'ImageIndex'},
    'TButton':      {'NumGlyphs', 'Spacing', 'ImageIndex', 'GroupIndex', 'Down',
                      'Transparent', 'Layout', 'ImageList', 'Images'},
    'TComboBox':     {'HideSelection', 'AlphaBlend', 'AlphaBlendValue',
                      'ImageIndex'},
    'TCheckBox':     {'WordWrap', 'ImageIndex', 'GroupIndex', 'Flat'},
    'TDBText':       {'Caption'},
    'TImage':        {'DoubleBuffered'},
    'TMemo':         {'Transparent'},
    'TDBGrid':       {'OnPaintPanel', 'Transparent'},
    'TListBox':      {'OnItemClick', 'OnButtonClicked', 'OnListBoxClick',
                      'Spacing', 'NumGlyphs', 'ImageIndex'},
    'TCheckListBox': {'OnItemCheckClick', 'Spacing', 'NumGlyphs', 'ImageIndex'},
    'TSpeedButton':  {'OnShowTrackMenu'},
    'TfmColorButton': {'OnChangeColor'},
    'TCalendar':     {'OnGetMonthInfo'},   # LCL TCalendar nao tem
    'TPopupMenu':    {'Left'},             # Left e bs-specific
    'TSpinEdit':     {'MaxLength'},
    'TValueListEditor': {'ColWidths'},
}

# objetos totalmente ignorados nas props (componentes nao-visual/streaming)
DROP_ALL_PROPS = {'TMediaPlayer', 'TIdAntiFreeze'}

# eventos por classe alvo que devem virar OnClick (assina TNotifyEvent ja casa)
# (feito via PROP_RENAME acima)

# ------------------------------------------------------------------- parser
lines = io.open(SRC, encoding='utf-8', errors='replace').read().split('\n')
n = len(lines)

def parse():
    """Devolve lista de nos. No: dict(kind='obj'|'prop'|'raw', ...)."""
    root = {'kind': 'obj', 'name': None, 'type': None, 'children': [], 'raw': None}
    stack = [root]
    i = 0
    while i < n:
        raw = lines[i]
        s = raw.strip()
        m = re.match(r'^(\s*)(object|inline) (\w+)(?::\s*([\w.]+))?$', raw)
        if m:
            # 'object TbsSkinPanel' (sem ':') = objeto sem nome (Delphi aceita,
            # LResources.ProcessObject faz ObjectName=''), mantemos sem nome.
            if m.group(4) is None:
                nm, tp = '', m.group(3)
            else:
                nm, tp = m.group(3), m.group(4)
            node = {'kind': 'obj', 'name': nm, 'type': tp,
                    'children': [], 'props': [], 'indent': len(m.group(1))}
            stack[-1]['children'].append(node)
            stack.append(node)
            i += 1
            continue
        if s == 'end' or s == 'end>' or s == '>':
            if s == 'end':
                if len(stack) > 1:
                    stack.pop()
            i += 1
            continue
        if '=' in s:
            name = s.split('=')[0].strip()
            val = s.split('=', 1)[1].strip()
            entry = {'kind': 'prop', 'name': name, 'lines': [raw]}
            if val == '<' or val.endswith('= <'):
                depth = 1
                i += 1
                while i < n and depth > 0:
                    t = lines[i].strip()
                    if t.endswith('= <'):
                        depth += 1
                    elif t == '>' or t.endswith('end>'):
                        depth -= 1
                    entry['lines'].append(lines[i])
                    i += 1
                entry['coll'] = True
                stack[-1]['props'].append(entry)
                continue
            if val == '(' or val.endswith('= ('):
                i += 1
                while i < n:
                    entry['lines'].append(lines[i])
                    if lines[i].strip().endswith(')'):
                        break
                    i += 1
                entry['coll'] = False
                stack[-1]['props'].append(entry)
                i += 1
                continue
            if val == '{' or val.endswith('= {'):
                i += 1
                while i < n:
                    entry['lines'].append(lines[i])
                    if lines[i].strip().endswith('}'):
                        break
                    i += 1
                entry['binary'] = True
                stack[-1]['props'].append(entry)
                i += 1
                continue
            entry['coll'] = False
            entry['binary'] = False
            entry['value'] = val
            stack[-1]['props'].append(entry)
            i += 1
            continue
        i += 1
    return root

root = parse()
assert root['children'], 'parser nao achou objeto raiz'
form = root['children'][0]

# ------------------------------------------------------------- transformacao
stats = collections.Counter()
dropped_names = set()
all_names = set()

def collect_names(node):
    all_names.add(node['name'])
    for c in node['children']:
        collect_names(c)

collect_names(form)

out_lines = []
props_report = []

def value_refs_missing_dm(value):
    m = re.match(r'^DM\.(\w+)$', value)
    return bool(m) and m.group(1) not in dm_fields

def transform(node, parent_type):
    """Retorna (emitir?, novas linhas)."""
    typ = node['type']
    newtyp = TYPE_MAP.get(typ, typ)
    if typ in TYPE_MAP and TYPE_MAP[typ] is None:
        stats['obj_drop_' + typ] += 1
        dropped_names.add(node['name'])
        # desce para marcar filhos como dropped tambem
        def mark_all(nd):
            dropped_names.add(nd['name'])
            for c in nd['children']:
                mark_all(c)
        mark_all(node)
        return False, []
    stats['obj_keep_' + newtyp] += 1

    head_indent = ' ' * node.get('indent', 2)
    if node['name']:
        out = ['%sobject %s: %s' % (head_indent, node['name'], newtyp)]
    else:
        out = ['%sobject %s' % (head_indent, newtyp)]  # objeto sem nome
    drop_all = newtyp in DROP_ALL_PROPS
    drop_set = set(PER_TYPE_DROP.get(newtyp, set()))
    # Caption escondido no Delphi (CaptionMode/ShowCaption = False) nao pode
    # virar texto-lixo na LCL (TPanel/TGroupBox/TRadioGroup/TCheckGroup pintam
    # Caption; a LCL nao tem ShowCaption). TGridPanel: caption de designer.
    if typ == 'TGridPanel':
        drop_set.add('Caption')
    elif newtyp in {'TPanel', 'TGroupBox', 'TCheckGroup', 'TRadioGroup'} and any(
            p['name'] in ('ShowCaption', 'CaptionMode') and p.get('value') == 'False'
            for p in node['props']):
        drop_set.add('Caption')
    renames = PROP_RENAME.get(newtyp, {})

    for p in node['props']:
        name = p['name']
        rootname = name.split('.')[0]
        raw0 = p['lines'][0].strip()

        if p.get('binary'):
            stats['prop_binary'] += 1
            continue
        if drop_all:
            stats['prop_dropped_all'] += 1
            continue
        if p.get('coll'):
            # colecao: mantem so se permitida para a classe alvo
            if rootname in COLL_KEEP.get(newtyp, set()):
                out.extend(p['lines'])
                props_report.append((newtyp, rootname, '<coll>'))
            else:
                stats['prop_coll_drop_' + rootname] += 1
            continue

        value = p.get('value', '')
        if value == '<>':
            stats['prop_empty_coll'] += 1
            continue
        if rootname in renames:
            # reescreve a primeira linha com o novo nome
            first = p['lines'][0]
            p['lines'] = [first.replace('%s =' % name, '%s =' % renames[name], 1)] \
                        + p['lines'][1:]
            name = renames[rootname] if '.' not in name else \
                   renames[rootname] + name[len(rootname):]
            rootname = name.split('.')[0]
        if rootname in drop_set:
            stats['prop_dropset_' + rootname] += 1
            continue
        if value_refs_missing_dm(value):
            stats['prop_dm_missing'] += 1
            continue
        if value in dropped_names:
            stats['prop_ref_dropped'] += 1
            continue
        is_event = rootname.startswith('On')
        if not (rootname in KEEP_ROOTS or is_event):
            stats['prop_not_kept'] += 1
            continue
        out.extend(p['lines'])
        props_report.append((newtyp, name, value))

    for c in node['children']:
        ok, sub = transform(c, newtyp)
        if ok:
            out.extend(sub)
    out.append(head_indent + 'end')
    return True, out

ok, body = transform(form, None)
assert ok
out_lines = body

io.open(DST, 'w', encoding='utf-8').write('\n'.join(out_lines))
print('LFM gerado: %s (%d linhas)' % (DST, len(out_lines)))

with io.open(PROPS_TXT, 'w', encoding='utf-8') as f:
    for t, p, v in props_report:
        f.write('%s\t%s\t%s\n' % (t, p, v))
print('props para validacao: %d -> %s' % (len(props_report), PROPS_TXT))

print('\n--- estatisticas ---')
for k in sorted(stats):
    print('%-40s %d' % (k, stats[k]))
print('\n--- classes geradas ---')
cnt = collections.Counter(t for t, _, _ in props_report)
for t, c in sorted(cnt.items(), key=lambda kv: -kv[1]):
    print('%-24s %d objetos' % (t, c))
