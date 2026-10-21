import re, sys
path = sys.argv[1]
lines = open(path, encoding='utf-8').read().split('\n')

# Map LCL class -> unit
TYPE_UNIT = {
    'TForm': 'Forms', 'TPanel': 'ExtCtrls', 'TLabel': 'StdCtrls', 'TEdit': 'StdCtrls',
    'TCheckBox': 'StdCtrls', 'TButton': 'StdCtrls', 'TSpeedButton': 'Buttons',
    'TMemo': 'StdCtrls', 'TMaskEdit': 'MaskEdit', 'TComboBox': 'StdCtrls',
    'TListBox': 'StdCtrls', 'TImage': 'ExtCtrls', 'TBevel': 'ExtCtrls',
    'TSQLQuery': 'sqldb', 'TIdHTTPServer': 'IdHTTPServer',
}

def parse(lines):
    pos = 0
    def parse_obj(pos):
        m = re.match(r'^(\s*)(object|inline) (\w+): ([\w.]+)$', lines[pos])
        indent, kw, name, typ = m.groups()
        node = {'type': typ, 'name': name, 'children': [], 'events': []}
        pos += 1
        while pos < len(lines):
            raw = lines[pos]; s = raw.strip()
            if s == 'end':
                return node, pos+1
            if re.match(r'^\s*(object|inline) \w+: [\w.]+$', raw):
                c, pos = parse_obj(pos); node['children'].append(c); continue
            if '= <' in s and s.endswith('= <'):
                pos += 1
                while pos < len(lines) and lines[pos].strip() not in ('>','end>'): pos += 1
                pos += 1; continue
            if s.endswith('= ('):
                pos += 1
                while pos < len(lines) and not lines[pos].strip().endswith(')'): pos += 1
                pos += 1; continue
            mm = re.match(r'^On\w+ = (\w+)$', s)
            if mm and typ not in ('TSQLQuery',):
                node['events'].append(mm.group(1))
            pos += 1
        return node, pos
    nodes = []
    while pos < len(lines):
        if re.match(r'^\s*(object|inline) \w+: [\w.]+$', lines[pos]):
            node, pos = parse_obj(pos); nodes.append(node)
        else: pos += 1
    return nodes

nodes = parse(lines)
form = nodes[0]
formclass = form['name'][0].upper() + form['name'][1:]
unitname = 'fm' + form['name'][1:] if form['name'].startswith('f') else form['name']

def collect(n, fields, methods, root=False):
    if not root:
        fields.append((n['name'], n['type']))
    for e in n['events']:
        methods.append(e)
    for c in n['children']:
        collect(c, fields, methods)

fields, methods = [], []
collect(form, fields, methods, root=True)
# dedupe methods preserve order
seen=set(); uniq=[]
for m in methods:
    if m not in seen: seen.add(m); uniq.append(m)

units = set()
for _, t in fields:
    if t in TYPE_UNIT: units.add(TYPE_UNIT[t])
units.discard('TForm')
handlers = '\n'.join('procedure T%s.%s(Sender: TObject);\nbegin\nend;\n' % (formclass, m) for m in uniq)
decl = '\n'.join('    procedure %s(Sender: TObject);' % m for m in uniq)
pub = '\n'.join('    %s: %s;' % (n, t) for n, t in fields)

fixed = {'Classes','SysUtils','Forms','Controls','StdCtrls','ExtCtrls','Buttons','Dialogs'}
extra = sorted(u for u in units if u not in fixed)
uses_str = ', '.join(extra)
comma = ', ' if extra else ''
out = '''unit {unitname};

{{$mode objfpc}}{{$H+}}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Buttons, Dialogs{comma}{uses_str};

type
  T{cls} = class(TForm)
{pub}
{decl}
  end;

var
  {varname}: T{cls};

implementation

{{$R *.lfm}}

{handlers}
initialization
  {varname} := T{cls}.Create(nil);
end.
'''.format(unitname=unitname, varname=form['name'], cls=formclass, pub=pub, decl=decl, handlers=handlers, uses_str=uses_str, comma=comma)
open('/tmp/opencode/gen_%s.pas' % unitname, 'w').write(out)
print('fields:', len(fields), 'methods:', len(uniq))
print('uses:', uses_str)
print('wrote /tmp/opencode/gen_%s.pas' % unitname)
