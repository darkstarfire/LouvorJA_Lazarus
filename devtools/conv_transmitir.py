import re

# Pipeline: conv -> inject_fm.py (props/binarios por nome: Images, Icon.Data,
# ClientWidth/Height...) -> fix_lfm_layout.py (Align de filhos de TGridPanel,
# Caption oculta no Delphi). Ver /home/logan/Andamento_port.

src = open('fmTransmitir.dfm', encoding='utf-8', errors='replace').read()
lines = src.split('\n')

type_map = {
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
}
drop_types = {'TbsRibbonDivider', 'TbsBusinessSkinForm'}

# Keep list: property names (may have dots) considered portable to LCL
keep_props = {
    'Left','Top','Width','Height','Align','AlignWithMargins','Caption','TabOrder',
    'TabStop','WordWrap','AutoSize','Layout','Alignment','BevelOuter','Color','Enabled',
    'Visible','Flat','NumGlyphs','ShowCaption','BorderStyle','ShowHint','Hint','Checked',
    'AllowGrayed','State','GroupIndex','Text','ReadOnly','Lines','ScrollBars','Sorted',
    'ItemIndex','Items','Spacing','Transparent','Style','ParentColor','ParentFont',
    'OnClick','OnChange','OnExit','OnEnter','OnKeyUp','OnActivate','OnShow','OnCreate',
    'OnClose','OnDestroy','BorderIcons','Position','KeyPreview','OldCreateOrder','Scaled',
    'PixelsPerInch','RowCount','ColumnCount','ShowLines','ExplicitLeft','ExplicitTop',
    'ExplicitWidth','ExplicitHeight','CharCase','MaxLength','PasswordChar','NumbersOnly',
    'Alignment','EllipsType','Constraints',
    # injecao de imagem/layout (LCL publica Images; VCL publica ImageList)
    'ImageList','Images','PngImageList','HotImages','DisabledImages',
    'Margin','Down','ImageIndex','ParentBackground','ColorValue',
    'ClientWidth','ClientHeight',
}

# VCL -> LCL: nomes de prop reescritos na linha mantida
prop_rename = {
    'ImageList': 'Images',
    'PngImageList': 'Images',
}

def is_kept(s):
    if '=' not in s:
        return True
    key = s.split('=')[0].strip()
    root = key.split('.')[0]
    return root in keep_props

def find_end(start):
    depth = 0
    listdepth = 0
    for i in range(start, len(lines)):
        s = lines[i].strip()
        if listdepth > 0:
            if s == '<': listdepth += 1
            elif s == '>': listdepth -= 1
            elif s == 'end>': listdepth -= 1
            continue
        if s.startswith('object ') or s.startswith('inline '):
            depth += 1
        elif s == 'end':
            depth -= 1
            if depth == 0:
                return i + 1
        elif s.endswith('= <'):
            listdepth = 1
    return len(lines)

out = []
i = 0
n = len(lines)
while i < n:
    line = lines[i]
    s = line.strip()
    m = re.match(r'^(\s*)(object|inline) (\w+): (\w+)$', line)
    if m:
        indent, kw, name, typ = m.group(1), m.group(2), m.group(3), m.group(4)
        if typ in drop_types:
            i = find_end(i)
            continue
        newtyp = type_map.get(typ, typ)
        # TGridPanel -> replace with TPanel to avoid LCL GridPanel complexity
        if typ == 'TGridPanel':
            newtyp = 'TPanel'
        out.append('%s%s %s: %s' % (indent, kw, name, newtyp))
        # if TGridPanel, skip its collection sub-blocks specially handled below
        i += 1
        # process body
        depth_local = 1
        skip_collections = (typ == 'TGridPanel')
        while i < n and depth_local > 0:
            l = lines[i]
            ss = l.strip()
            if ss.startswith('object ') or ss.startswith('inline '):
                depth_local += 1
                out.append(l); i += 1; continue
            if ss == 'end':
                depth_local -= 1
                out.append(l); i += 1; continue
            if skip_collections and re.match(r'^(ColumnCollection|ControlCollection|RowCollection) = <$', ss):
                # skip this collection block
                j = i + 1
                while j < n and lines[j].strip() not in ('>','end>'):
                    j += 1
                i = j + 1
                continue
            if (not skip_collections) and ss.endswith('= <'):
                # keep list blocks for TEdit(TStrings Lines), TListBox Items etc
                out.append(l); i += 1
                while i < n and lines[i].strip() not in ('>','end>'):
                    out.append(lines[i]); i += 1
                if i < n:
                    out.append(lines[i]); i += 1
                continue
            if is_kept(ss):
                rm = re.match(r'^(\s*)(ImageList|PngImageList) = (.*)$', l)
                if rm:
                    # LCL TButton nao publica Images: a prop cai
                    if newtyp == 'TButton':
                        i += 1; continue
                    l = '%s%s = %s' % (rm.group(1), prop_rename[rm.group(2)],
                                       rm.group(3))
                out.append(l)
            i += 1
        continue
    # component reference rewrites (SkinData = DM.x, Connection = DM.ADO etc.)
    if s.startswith('SkinData =') :
        i += 1; continue
    if 'DM.bsSkinData1' in s or 'DM.bsCompressedSkinList1' in s:
        i += 1; continue
    out.append(line)
    i += 1

# post-process: rename references, drop remaining DM.bs* refs, convert TFDQuery
text = '\n'.join(out)
text = text.replace('object fTransmitir: TfTransmitir', 'object fTransmitir: TfTransmitir')
open('/tmp/opencode/fmTransmitir_raw.lfm','w',encoding='utf-8').write(text)
print('raw generated, lines:', len(out))
