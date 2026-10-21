import re, sys

TYPE_MAP = {
    'TbsSkinSpeedButton': 'TSpeedButton',
    'TbsSkinPanel': 'TPanel',
    'TbsSkinLabel': 'TLabel',
    'TbsSkinStdLabel': 'TLabel',
    'TbsSkinLinkLabel': 'TLabel',
    'TbsSkinEdit': 'TEdit',
    'TbsSkinNumericEdit': 'TEdit',
    'TbsSkinCheckBox': 'TCheckBox',
    'TbsSkinButton': 'TButton',
    'TbsSkinMaskEdit': 'TMaskEdit',
    'TbsSkinComboBox': 'TComboBox',
    'TbsSkinOfficeListBox': 'TListBox',
    'TGridPanel': 'TPanel',
}
DROP_TYPES = {'TbsRibbonDivider', 'TbsBusinessSkinForm'}
# property roots ported to LCL
KEEP = {
    'Left','Top','Width','Height','Align','AlignWithMargins','Caption','TabOrder',
    'TabStop','WordWrap','AutoSize','Layout','Alignment','BevelOuter','Color','Enabled',
    'Visible','Flat','NumGlyphs','ShowCaption','BorderStyle','ShowHint','Hint','Checked',
    'AllowGrayed','State','GroupIndex','Text','ReadOnly','ScrollBars','Sorted',
    'ItemIndex','Spacing','Transparent','ParentColor','ParentFont','OnClick','OnChange',
    'OnExit','OnEnter','OnKeyUp','OnActivate','OnShow','OnCreate','OnClose','OnDestroy',
    'BorderIcons','Position','KeyPreview','OldCreateOrder','Scaled','PixelsPerInch',
    'RowCount','ColumnCount','ShowLines','ExplicitLeft','ExplicitTop','ExplicitWidth',
    'ExplicitHeight','CharCase','MaxLength','PasswordChar','NumbersOnly',
    'Constraints','Filtered','Database','Transaction','Params','FieldDefs','OnCommandGet',
    'Bindings','DefaultPort','Active','Font','Lines','Items','MaxValue','MinValue','Value',
    'SQL','Connection','CommandText','ResourceOptions',
}

def parse(lines):
    """Return list of top-level node dicts: {type,name,props:[(key,rawblock)],children:[...]}"""
    pos = 0
    def parse_obj(pos):
        # lines[pos] is 'object NAME: TYPE'
        m = re.match(r'^(\s*)(object|inline) (\w+): ([\w.]+)$', lines[pos])
        indent, kw, name, typ = m.groups()
        node = {'type': typ, 'name': name, 'items': [], 'children': []}
        pos += 1
        while pos < len(lines):
            raw = lines[pos]
            s = raw.strip()
            if s == 'end':
                return node, pos+1
            mo = re.match(r'^\s*(object|inline) \w+: [\w.]+$', raw)
            if mo:
                child, pos = parse_obj(pos)
                node['children'].append(child)
                continue
            # property. Could be scalar, list (< ... >), or multiline (Strings = ( ... ))
            if s.endswith('= <'):
                block = [raw]; pos += 1
                while pos < len(lines) and lines[pos].strip() not in ('>','end>'):
                    block.append(lines[pos]); pos += 1
                if pos < len(lines):
                    block.append(lines[pos]); pos += 1
                node['items'].append(('list', s.split('=')[0].strip(), block))
                continue
            if s.endswith('= ('):
                block = [raw]; pos += 1
                while pos < len(lines) and not lines[pos].strip().endswith(')'):
                    block.append(lines[pos]); pos += 1
                if pos < len(lines):
                    block.append(lines[pos]); pos += 1
                node['items'].append(('strings', s.split('=')[0].strip(), block))
                continue
            if '=' in s:
                node['items'].append(('scalar', s.split('=')[0].strip(), raw))
                pos += 1
                continue
            # bare line
            node['items'].append(('scalar', '', raw))
            pos += 1
        return node, pos
    nodes = []
    while pos < len(lines):
        if re.match(r'^\s*(object|inline) \w+: [\w.]+$', lines[pos]):
            node, pos = parse_obj(pos)
            nodes.append(node)
        else:
            pos += 1
        # only top-level (2-space indent)
        # find next top-level after node ends handled by parse_obj
    return nodes

def keep_item(kind, key):
    root = key.split('.')[0]
    return root in KEEP

# props que so existem em certas classes LCL
COND = {
    'Checked': ('TCheckBox', 'TSpeedButton'),
    'AllowGrayed': ('TCheckBox',),
    'GroupIndex': ('TSpeedButton',),
    'State': ('TCheckBox', 'TComboBox'),
    'NumGlyphs': ('TSpeedButton',),
    'Spacing': ('TSpeedButton', 'TLabel'),
    'Transparent': ('TLabel', 'TSpeedButton'),
    'WordWrap': ('TLabel', 'TCheckBox', 'TMemo'),
    'Flat': ('TSpeedButton',),
    'Layout': ('TLabel',),
    'Alignment': ('TLabel',),
    'AutoSize': ('TLabel', 'TButton', 'TSpeedButton'),
    'BevelOuter': ('TPanel',),
    'TabStop': ('TEdit', 'TCheckBox', 'TButton', 'TSpeedButton', 'TMaskEdit'),
    'ScrollBars': ('TMemo',),
    'Sorted': ('TListBox',),
    'ItemIndex': ('TComboBox', 'TListBox'),
    'TabOrder': ('TForm', 'TPanel', 'TEdit', 'TCheckBox', 'TButton', 'TMaskEdit',
                 'TComboBox', 'TListBox', 'TMemo'),
    'Margins': ('TForm', 'TPanel', 'TEdit', 'TCheckBox', 'TButton', 'TLabel', 'TMaskEdit',
                'TComboBox', 'TListBox', 'TMemo'),
    'BorderStyle': ('TForm', 'TPanel', 'TEdit', 'TMemo', 'TMaskEdit'),
    'Color': ('TForm', 'TPanel', 'TEdit', 'TCheckBox', 'TButton', 'TMemo', 'TComboBox',
              'TListBox', 'TLabel', 'TMaskEdit'),
    'ParentColor': ('TForm', 'TPanel', 'TEdit', 'TCheckBox', 'TButton', 'TMemo', 'TComboBox',
                    'TListBox', 'TLabel', 'TMaskEdit'),
    'ParentFont': ('TForm', 'TPanel', 'TEdit', 'TCheckBox', 'TButton', 'TMemo', 'TComboBox',
                   'TListBox', 'TLabel', 'TMaskEdit', 'TSpeedButton'),
}

def emit(node, indent, out):
    typ = node['type']
    if typ in DROP_TYPES:
        return
    newtyp = TYPE_MAP.get(typ, typ)
    is_query = typ in ('TFDQuery', 'TFDQuery'.replace('FD', 'FD'))
    pad = ' ' * indent
    if typ == 'TFDQuery':
        newtyp = 'TSQLQuery'
    out.append('%sobject %s: %s' % (pad, node['name'], newtyp))
    q_props = []
    for kind, key, block in node['items']:
        if typ == 'TGridPanel' and key in ('ColumnCollection','ControlCollection','RowCollection','Caption','ShowCaption'):
            continue
        if not keep_item(kind, key):
            continue
        root = key.split('.')[0]
        if root in COND and newtyp not in COND[root]:
            continue
        if typ == 'TFDQuery' and key == 'Connection':
            if kind == 'scalar':
                val = block.split('=', 1)[1].strip()
                q_props.append(('scalar', 'Database', 'Database = ' + val))
            continue
        if typ == 'TFDQuery' and key == 'ParamData':
            continue
        if kind == 'scalar' and key == 'BorderStyle' and newtyp == 'TPanel' and 'bv' in block.split('=', 1)[1]:
            block = 'BorderStyle = ' + re.sub(r'\bbv\w+', 'bsNone', block.split('=', 1)[1].strip())
        if kind == 'scalar':
            q_props.append(('scalar', key, block.strip()))
        else:
            q_props.append((kind, key, block))
    for kind, key, block in q_props:
        if kind == 'scalar':
            out.append(' ' * (indent+2) + block)
        else:
            for b in block:
                out.append(' ' * (indent+2) + b.strip() if b.strip() else '')
    if typ == 'TFDQuery':
        out.append(' ' * (indent+2) + 'Transaction = DM.trDados')
    for child in node['children']:
        emit(child, indent+2, out)
    out.append('%send' % pad)

lines = open('fmTransmitir.dfm', encoding='utf-8', errors='replace').read().split('\n')
# strip BOM and blank-only lines inside handled by parser
nodes = parse(lines)
out = []
for nd in nodes:
    emit(nd, 0, out)
open('/tmp/opencode/fmTransmitir_clean.lfm','w',encoding='utf-8').write('\n'.join(out)+'\n')
print('emitted lines:', len(out))
