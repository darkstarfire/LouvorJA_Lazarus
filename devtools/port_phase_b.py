#!/usr/bin/env python3
"""Fase B - elimina os procedimentos anonimos de fmTransmitir.pas (Lazarus).

Padrao escolhido (uniforme para os 24 sites automaticos):

  TJob_<metodo>_<n> = class          // um objeto POR INVOCACAO - sem corrida
    field...                          // nomes identicos aos locais capturados
    LiberarAoTerminar: Boolean;       // Queue: libera sozinho ao terminar
    procedure Executar;               // corpo do anonimo, texto preservado
  end;

  sync (executaNaInterface):
    job1 := TJob_x_1.Create;
    job1.a := a;                      // copia-para
    _v2exec := executaNaInterface(@job1.Executar, TIMEOUT_X);
    if _v2exec then begin a := job1.a; job1.Free; end;   // copia-de-volta
    if not _v2exec then <then-part original>

  async (TThread.Queue):
    job1 := TJob_x_1.Create; job1.a := a;
    job1.LiberarAoTerminar := True;
    TThread.Queue(nil, @job1.Executar);

O corpo referencia locais/parametros do enclosing como campos de mesmo nome e
membros do formulario como fTransmitir.<membro> (rewriting consciente de
strings/comentarios).

Uso:  python3 port_phase_b.py [--report]
"""
import re, sys, io, collections

PATH = "/home/logan/Downloads/src/desktop/port_lazarus/fmTransmitir.pas"
REPORT = "--report" in sys.argv

src = io.open(PATH, encoding="utf-8").read()
orig = src

# ---------------------------------------------------------------------------
# tokenizador / varredor (strings, comentarios, direcionais)
# ---------------------------------------------------------------------------
def scan_tokens(s, start=0, end=None, collect_idents=True):
    """Retorna lista de (ident, pos) fora de strings/comentarios, e posicoes
    de fim de comentario sao ignoradas. Tambem usado p/ achar keywords."""
    if end is None:
        end = len(s)
    out = []
    i = start
    while i < end:
        c = s[i]
        if c == "'":
            i += 1
            while i < end:
                if s[i] == "'":
                    if i + 1 < end and s[i + 1] == "'":
                        i += 2
                        continue
                    i += 1
                    break
                i += 1
        elif c == '{':
            j = s.find('}', i, end)
            i = end if j < 0 else j + 1
        elif c == '(' and i + 1 < end and s[i + 1] == '*':
            j = s.find('*)', i + 2, end)
            i = end if j < 0 else j + 2
        elif c == '/' and i + 1 < end and s[i + 1] == '/':
            j = s.find('\n', i, end)
            i = end if j < 0 else j
        elif c == '/' and i + 1 < end and s[i + 1] == '=':
            j = s.find('\n', i, end)
            i = end if j < 0 else j
        elif c.isalpha() or c == '_':
            j = i
            while j < end and (s[j].isalnum() or s[j] == '_'):
                j += 1
            if collect_idents:
                out.append((s[i:j], i, j))
            i = j
        else:
            i += 1
    return out

def idents_outside_strings(s, start, end):
    """Idents nao precedidos por '.' (nao-sao-membros)."""
    toks = scan_tokens(s, start, end)
    res = []
    for name, a, b in toks:
        # precedido por '.'? (sem espaco: token '.' imediatamente antes)
        k = a - 1
        while k >= start and s[k] in ' \t\r\n':
            k -= 1
        if k >= start and s[k] == '.':
            continue
        res.append((name, a, b))
    return res

def find_token(s, word, start, end):
    """Posicao de `word` como token (fora de strings/coment)."""
    for name, a, b in scan_tokens(s, start, end):
        if name == word:
            return a
    return -1

# ---------------------------------------------------------------------------
# parse de blocos de declaracao (var/const) num intervalo
# ---------------------------------------------------------------------------
DECL_SECTIONS = ("var", "const", "type")

def match_semi(s, pos, end):
    """pos aponta para inicio de uma declaracao; devolve pos do ';' de nivel 0."""
    depth = 0
    i = pos
    while i < end:
        c = s[i]
        if c == "'":
            i += 1
            while i < end:
                if s[i] == "'":
                    if i + 1 < end and s[i + 1] == "'":
                        i += 2
                        continue
                    i += 1
                    break
                i += 1
            continue
        if c in '([':
            depth += 1
        elif c in ')]':
            depth -= 1
        elif c == ';' and depth == 0:
            return i
        i += 1
    return -1

def parse_decl_sections(s, start, end):
    """Devolve (vars:{nome:(tipo,idx)}, consts:{nome:valor}, last_section, endpos)
    para os blocos var/const/type em [start,end). endpos = fim do ultimo bloco."""
    vars_ = {}
    consts = {}
    last = None
    pos = start
    while pos < end:
        # acha proxima keyword de secao como token
        nxt = None
        for name, a, b in scan_tokens(s, pos, end):
            if name in DECL_SECTIONS:
                nxt = (name, a, b)
                break
        if nxt is None:
            break
        kw, ka, kb = nxt
        # so conta se estiver no nivel de decl (sempre aqui)
        last = kw
        pos = kb
        # consome decls ate proxima keyword ou fim
        while pos < end:
            # proxima keyword?
            kw2 = None
            for name, a, b in scan_tokens(s, pos, end):
                if name in DECL_SECTIONS or name in ("begin", "procedure", "function"):
                    kw2 = (name, a, b)
                    break
            stop = kw2[1] if kw2 else end
            if kw == "var":
                p = pos
                while p < stop:
                    semi = match_semi(s, p, stop)
                    if semi < 0:
                        p = stop
                        break
                    decl = s[p:semi]
                    mm = re.match(r"\s*([A-Za-z_]\w*(?:\s*,\s*[A-Za-z_]\w*)*)\s*:\s*(.+)",
                                  decl, re.S)
                    if mm:
                        typ = re.sub(r"\s+", " ", mm.group(2)).strip()
                        for nm in [x.strip() for x in mm.group(1).split(',')]:
                            vars_[nm] = typ
                    p = semi + 1
            elif kw == "const":
                p = pos
                while p < stop:
                    semi = match_semi(s, p, stop)
                    if semi < 0:
                        p = stop
                        break
                    decl = s[p:semi]
                    mm = re.match(r"\s*([A-Za-z_]\w*)\s*=\s*(.+)", decl, re.S)
                    if mm:
                        consts[mm.group(1)] = re.sub(r"\s+", " ", mm.group(2)).strip()
                    p = semi + 1
            else:  # type: nao interessa p/ captura de valores, mas desloca
                p = pos
                while p < stop:
                    semi = match_semi(s, p, stop)
                    if semi < 0:
                        p = stop
                        break
                    p = semi + 1
            if kw2 is None:
                pos = end
                break
            if kw2[1] > stop:
                pos = stop
            else:
                pos = kw2[1]  # keyword de nova secao (loop externo processa)
                break
    return vars_, consts, last

def parse_params(header):
    """header = '(...)' texto entre parens; devolve {nome:(tipo,direcao)}."""
    params = {}
    if header is None:
        return params
    parts = []
    depth = 0
    cur = ""
    for ch in header:
        if ch in "([":
            depth += 1
        elif ch in ")]":
            depth -= 1
        if ch == ';' and depth == 0:
            parts.append(cur)
            cur = ""
        else:
            cur += ch
    parts.append(cur)
    for part in parts:
        part = part.strip()
        if not part:
            continue
        direc = ""
        m = re.match(r"(const|var|out|in)\s+", part)
        if m:
            direc = m.group(1)
            part = part[m.end():]
        if ':' not in part:
            continue
        names, typ = part.split(':', 1)
        typ = re.sub(r"\s+", " ", typ).strip()
        typ = re.sub(r"^array\s+of\s+", "array of ", typ)  # no-op, so limpa
        for nm in [x.strip() for x in names.split(',')]:
            if nm:
                params[nm] = (typ, direc)
    return params

# ---------------------------------------------------------------------------
# localizar sites
# ---------------------------------------------------------------------------
# --- 21 sites executaNaInterface + 3 sites Queue ---
exec_sites = []
for m in re.finditer(r"if not executaNaInterface\(\s*\n\s*procedure", src):
    exec_sites.append(m.start())
queue_sites = []
for m in re.finditer(r"TThread\.Queue\(nil,\s*\n\s*procedure", src):
    # exclui o Queue INTERNO de executaNaInterface (dentro da funcao) - mao
    window = src[max(0, m.start() - 4000):m.start()]
    if re.search(r"(?m)^function TfTransmitir\.executaNaInterface\(", window):
        continue
    queue_sites.append(m.start())

print("sites executaNaInterface:", len(exec_sites), " sites Queue:", len(queue_sites))
if len(exec_sites) != 21 or len(queue_sites) != 3:
    print("!!! contagem inesperada")
    if REPORT:
        sys.exit(1)

# ---------------------------------------------------------------------------
# analise de um site
# ---------------------------------------------------------------------------
CLASS_DECL_RE = re.compile(r"(?m)^(procedure|function) TfTransmitir\.(\w+)")

def enclosing_of(pos):
    best = None
    for m in CLASS_DECL_RE.finditer(src, 0, pos):
        best = m
    if best is None:
        return None
    name = best.group(2)
    header_start = src.index('(', best.end())
    # matching ')' do header
    depth = 0
    i = header_start
    while i < len(src):
        c = src[i]
        if c == "'":
            i += 1
            while i < len(src) and src[i] != "'":
                i += 1
        elif c == '(':
            depth += 1
        elif c == ')':
            depth -= 1
            if depth == 0:
                break
        i += 1
    header = src[header_start + 1:i]
    hdr_close = i
    after = i + 1  # pos apos ')'
    if src[after:after + 1] == ';':
        after += 1
    # corpo begin (token) apos decls
    body_begin = find_token(src, "begin", after, len(src))
    # decl region = after..body_begin
    decl_region = (after, body_begin)
    params = parse_params(header)
    return dict(name=name, is_function=best.group(1) == "function",
                header=header, hdr_close=hdr_close, params=params,
                decl_region=decl_region, body_begin=body_begin, match=best)

def functype(enc):
    if not enc["is_function"]:
        return None
    m = re.match(r"\s*:\s*([^;]+);", src[enc["hdr_close"] + 1:
                                            enc["hdr_close"] + 200], re.S)
    return re.sub(r"\s+", " ", m.group(1)).strip() if m else None

def anon_extent(pos_start):
    """pos_start aponta para 'procedure' do anonimo. Devolve dict."""
    p = src.index("procedure", pos_start) + len("procedure")
    # secoes proprias
    own_vars, own_consts, _ = None, None, None
    # localiza begin do anonimo
    beg = find_token(src, "begin", p, len(src))
    # decls proprias entre p e beg
    ov, oc, _ = parse_decl_sections(src, p, beg)
    # corpo: begin..end com balanceamento
    i = beg + len("begin")
    depth = 1
    body_start = i
    toks = scan_tokens(src, i, len(src))
    pos = i
    for name, a, b in toks:
        if name in ("begin", "try", "case", "record", "class", "object"):
            depth += 1
        elif name == "end":
            depth -= 1
            if depth == 0:
                pos = a
                break
    return dict(start=pos_start, anon_proc=src.index("procedure", pos_start),
                begin=beg, body_start=body_start, body_end=pos,
                end=pos + len("end"),
                own_vars=ov, own_consts=oc)

def class_members():
    ms = set()
    m0 = re.search(r"(?m)^  TfTransmitir = class\(TForm\)", src)
    m1 = re.search(r"(?m)^  end;", src[m0.start():])
    region = src[m0.start():m0.start() + m1.start()]
    for m in re.finditer(r"(?m)^    (procedure|function)\s+([A-Za-z_]\w*)", region):
        ms.add(m.group(2))
    for m in re.finditer(r"(?m)^    ([A-Za-z_]\w*)\s*:", region):
        ms.add(m.group(1))
    ms.discard("class")
    return ms

MEMBERS = class_members()

def analyze(site_pos, kind):
    if kind == "exec":
        call_start = site_pos
        anon_start = src.index("procedure", site_pos)
    else:
        call_start = site_pos
        anon_start = src.index("procedure", site_pos)
    enc = enclosing_of(anon_start)
    anon = anon_extent(anon_start)
    # timeout expr (exec)
    timeout = None
    call_end = None
    if kind == "exec":
        m = re.match(r"\s*,\s*([A-Za-z_][A-Za-z_0-9\.]*)\s*\)\s*then",
                     src[anon["end"]:anon["end"] + 200], re.S)
        if not m:
            print("!! timeout nao achado em", site_pos)
            sys.exit(1)
        timeout = m.group(1)
        call_end = anon["end"] + m.end()   # pos logo apos ') then'
    else:
        m = re.match(r"\s*\)\s*;", src[anon["end"]:])
        assert m, "fim do Queue nao achado"
        call_end = anon["end"] + m.end()
    # refs do corpo (fora de strings/comentarios, sem '.' anterior)
    refs = idents_outside_strings(src, anon["body_start"], anon["body_end"])
    own = set(anon["own_vars"]) | set(anon["own_consts"])
    # decls do enclosing (params + var/const antes do corpo)
    dv, dc, _ = parse_decl_sections(src, enc["decl_region"][0], enc["decl_region"][1])
    encvars = dict(dv)             # nome -> tipo
    encconsts = set(dc)
    encparams = enc["params"]      # nome -> (tipo, dir)

    captured = collections.OrderedDict()   # nome -> (tipo, dir, kind)
    member_refs = collections.OrderedDict()
    unres = []
    for name, a, b in refs:
        if name in own:
            continue
        if name in captured or name in member_refs:
            continue
        if name in encparams:
            t, d = encparams[name]
            captured[name] = (t, d, "param")
        elif name in encvars:
            captured[name] = (encvars[name], "", "var")
        elif name in encconsts:
            captured[name] = ("", "", "const")   # tipo nao usado p/ const
        elif name == "Result" and enc["is_function"]:
            captured[name] = (functype(enc), "", "result")
        elif name in MEMBERS:
            member_refs[name] = True
        # senao: global/unidade - nao faz nada
    return dict(kind=kind, call_start=call_start, call_end=call_end,
                enc=enc, anon=anon, timeout=timeout, captured=captured,
                member_refs=member_refs, own=own, refs=refs)

# ---------------------------------------------------------------------------
# relatorio
# ---------------------------------------------------------------------------
print("\n=== membros de TfTransmitir detectados: %d ===" % len(MEMBERS))

sites = []
for p in exec_sites:
    sites.append(analyze(p, "exec"))
for p in queue_sites:
    sites.append(analyze(p, "queue"))

# aninhamento? (site cujo anon comeca dentro do anon anterior)
sites.sort(key=lambda s: s["anon"]["start"])
for i in range(1, len(sites)):
    if sites[i]["anon"]["start"] < sites[i - 1]["anon"]["end"]:
        print("!!! NESTED em", sites[i]["call_start"])

per_enc = collections.defaultdict(int)
for s in sites:
    enc = s["enc"]
    per_enc[enc["name"]] += 1
    n = per_enc[enc["name"]]
    s["n"] = n
    s["jobname"] = "TJob_%s_%d" % (enc["name"], n)
    cap = s["captured"]
    print("%-28s #%d %-5s %-28s cap=%s mem=%s%s" % (
        enc["name"], n, s["kind"], s["jobname"],
        ",".join(cap) or "-",
        ",".join(s["member_refs"]) or "-",
        (" timeout=" + s["timeout"]) if s["timeout"] else ""))

print("\nenclosing com >1 site:", [k for k, v in per_enc.items() if v > 1])

if REPORT:
    sys.exit(0)

# ---------------------------------------------------------------------------
# geracao do codigo
# ---------------------------------------------------------------------------
def field_decls(captured):
    out = []
    for nm, (t, d, k) in captured.items():
        if k == "const":
            t = "string"      # valor nao tipado p/ const: usa string p/ segurar
        out.append("    %s: %s;" % (nm, t))
    return "\n".join(out)

def job_class_decl(s):
    return """  %s = class
  public
%s
    //Queue: o job se libera ao terminar; executaNaInterface: quem chama libera.
    LiberarAoTerminar: Boolean;
    procedure Executar;
  end;
""" % (s["jobname"], field_decls(s["captured"]) if s["captured"] else
       "    // sem captura de contexto")

def job_class_impl(s):
    anon = s["anon"]
    # corpo com membros do form prefixados
    body = src[anon["body_start"]:anon["body_end"]]
    # rewriting consciente de strings/comentarios
    if s["member_refs"]:
        out = []
        last = 0
        for name, a, b in idents_outside_strings(src, anon["body_start"],
                                                 anon["body_end"]):
            if name in s["member_refs"]:
                out.append(body[last:a - anon["body_start"]])
                out.append("fTransmitir." + name)
                last = b - anon["body_start"]
        out.append(body[last:])
        body = "".join(out)
    # secoes proprias (const/var do anonimo), por token
    const_sec = ""
    var_sec = ""
    seg = src[anon["anon_proc"]:anon["begin"]]
    cpos = find_token(seg, "const", 0, len(seg))
    vpos = find_token(seg, "var", 0, len(seg))
    if cpos >= 0:
        cend = vpos if 0 <= vpos < len(seg) else len(seg)
        ctext = seg[cpos + len("const"):cend]
        if ctext.strip():
            const_sec = "const\n" + ctext.rstrip() + "\n"
    if vpos >= 0:
        vtext = seg[vpos + len("var"):]
        if vtext.strip():
            var_sec = "var\n" + vtext.rstrip() + "\n"
    free = ("    finally\n"
            "      if LiberarAoTerminar then\n"
            "        Free;\n"
            "    end;\n")
    return """procedure %s.Executar;
%s%sbegin
  try
%s  %s
end;

""" % (s["jobname"], const_sec, var_sec, body, free)

def copy_in_lines(s, indent):
    out = []
    for nm in s["captured"]:
        out.append("%sjob%d.%s := %s;" % (indent, s["n"], nm, nm))
    return out

def copy_back_lines(s, indent):
    out = []
    for nm, (t, d, k) in s["captured"].items():
        if d == "const" or k == "const":
            continue
        out.append("%s%s := job%d.%s;" % (indent, nm, s["n"], nm))
    return out

# ---------------------------------------------------------------------------
# aplicacao (back-to-front)
# ---------------------------------------------------------------------------
edits = []   # (start, end, newtext)

for s in sites:
    enc = s["enc"]
    ls = src.rfind("\n", 0, s["call_start"]) + 1
    indent = src[ls:s["call_start"]] or "  "
    jn = s["jobname"]
    n = s["n"]

    # decls a acrescentar no enclosing
    decls = ["  job%d: %s;" % (n, jn)]
    if s["kind"] == "exec":
        decls.append("  _v2exec: Boolean;")

    if s["kind"] == "exec":
        call_end = s["call_end"]
        new = []
        new.append("%sjob%d := %s.Create;" % (indent, n, jn))
        new.extend(copy_in_lines(s, indent))
        new.append("%s_v2exec := executaNaInterface(@job%d.Executar, %s);"
                   % (indent, n, s["timeout"]))
        if s["captured"]:
            back = copy_back_lines(s, indent + "  ")
            new.append("%sif _v2exec then" % indent)
            new.append("%sbegin" % indent)
            new.extend(back)
            new.append("%s  job%d.Free;" % (indent, n))
            new.append("%send;" % indent)
        else:
            new.append("%sif _v2exec then" % indent)
            new.append("%s  job%d.Free;" % (indent, n))
        new.append("%sif not _v2exec then" % indent)
        edits.append((s["call_start"], call_end, "\n".join(new)))
    else:  # queue
        call_end = s["call_end"]
        new = []
        new.append("%sjob%d := %s.Create;" % (indent, n, jn))
        new.extend(copy_in_lines(s, indent))
        new.append("%sjob%d.LiberarAoTerminar := True;" % (indent, n))
        new.append("%sTThread.Queue(nil, @job%d.Executar);" % (indent, n))
        edits.append((s["call_start"], call_end, "\n".join(new)))

    # insercao de decls no enclosing: na linha do 'begin' do corpo
    dr = enc["decl_region"]
    dv, dc, last_sec = parse_decl_sections(src, dr[0], dr[1])
    ins_at = src.rfind("\n", 0, dr[1]) + 1   # inicio da linha do begin
    extra = "" if last_sec == "var" else "  var\n"
    s["_decl_insert"] = (ins_at, extra + "\n".join(decls) + "\n",
                         last_sec == "var")

# agrupa insercoes de decl por posicao
decl_group = collections.defaultdict(list)
for s in sites:
    pos, txt, _ = s["_decl_insert"]
    decl_group[pos].append(txt)

for pos, lst in decl_group.items():
    lines = []
    for t in lst:
        for ln in t.split("\n"):
            if ln.strip() and ln.strip() != "var" and ln not in lines:
                lines.append(ln)
            elif not ln.strip() or ln.strip() == "var":
                continue
    new = "".join(ln + "\n" for ln in lines)
    edits.append((pos, pos, new))   # insercao

# corpo dos jobs PRECISA ser gerado antes das edicoes (offsets originais)
impls_block = "\n// --- Corpos dos jobs (gerados da Fase B) ---\n\n"
for s_ in sites:
    impls_block += job_class_impl(s_)

# aplica back-to-front
edits.sort(key=lambda e: (e[0], e[1]), reverse=True)
for a, b, new in edits:
    src = src[:a] + new + src[b:]

# ---------------------------------------------------------------------------
# bloco de classes de job (inserido apos os helpers, ancora estavel)
# ---------------------------------------------------------------------------
anchor = "// ── Enumeração de interfaces de rede (POSIX: comando ip) ─────────────────────"
assert anchor in src
decls_block = "\n// --- Jobs: substituem os procedimentos anonimos (FPC 3.2 nao os tem) ---\n\n"
for s in sites:
    decls_block += job_class_decl(s) + "\n"

src = src.replace(anchor, decls_block + anchor, 1)

# impls antes do 'end.' final
final = src.rfind("\nend.")
assert final > 0
src = src[:final] + "\n" + impls_block + src[final:]

# ---------------------------------------------------------------------------
# TFilaExecucao (refactor do Queue interno de executaNaInterface)
# ---------------------------------------------------------------------------
old_queue = """  TThread.Queue(nil,
    procedure
    begin
      execucao.Executa(rotina);
    end);"""
new_queue = """  fila := TFilaExecucao.Create;
  fila.Execucao := execucao;
  fila.Rotina := rotina;
  TThread.Queue(nil, @fila.Executar);"""
assert src.count(old_queue) == 1, "Queue interno nao achado"
src = src.replace(old_queue, new_queue, 1)

# var fila na executaNaInterface
old_var = """function TfTransmitir.executaNaInterface(const rotina: TProc;
  timeoutMs: Integer): Boolean;
var
  execucao: IExecucaoInterface;"""
new_var = """function TfTransmitir.executaNaInterface(const rotina: TProc;
  timeoutMs: Integer): Boolean;
var
  execucao: IExecucaoInterface;
  fila: TFilaExecucao;"""
assert src.count(old_var) == 1
src = src.replace(old_var, new_var, 1)

fila_class = """  // Enfileira a execucao na UI segurando as referencias que a rotina
  // precisa (substitui o procedure anonimo dentro de executaNaInterface).
  TFilaExecucao = class
  public
    Execucao: IExecucaoInterface;
    Rotina: TProc;
    procedure Executar;
  end;

"""
anchor2 = "  TExecucaoInterface = class(TInterfacedObject, IExecucaoInterface)"
assert anchor2 in src
src = src.replace(anchor2, fila_class + anchor2, 1)

fila_impl = """procedure TFilaExecucao.Executar;
begin
  try
    Execucao.Executa(Rotina);
  finally
    Free;
  end;
end;

"""
src = src.replace(anchor, fila_impl + anchor, 1) if False else src
# impl da fila: antes do ctor de TExecucaoInterface
ctor = "constructor TExecucaoInterface.Create;"
assert ctor in src
src = src.replace(ctor, fila_impl + ctor, 1)

# ---------------------------------------------------------------------------
# TThreadDownloadExt (substitui CreateAnonymousThread + Synchronize)
# ---------------------------------------------------------------------------
# 1) classe (inserida junto das demais)
dl_class = """  // Download de .slja externo fora da UI, com abertura na UI via Synchronize
  // (substitui TThread.CreateAnonymousThread + Synchronize do Delphi).
  TThreadDownloadExt = class(TThread)
  private
    FExternalUrl: string;
    FDest: string;
    procedure AbreNaUi;
  protected
    procedure Execute; override;
  public
    constructor Create(const AUrl: string);
  end;

"""
src = src.replace(anchor, dl_class + anchor, 1)

# 2) caller
old_caller = re.search(
    r"        TThread\.CreateAnonymousThread\(\s*\n.*?\n        \)\.Start;",
    src, re.S)
assert old_caller, "caller do CreateAnonymousThread nao achado"
src = src[:old_caller.start()] + \
    "        TThreadDownloadExt.Create(externalUrl);" + \
    src[old_caller.end():]

dl_impl = """constructor TThreadDownloadExt.Create(const AUrl: string);
begin
  inherited Create(True);   // suspensa: campos preenchidos antes de rodar
  FExternalUrl := AUrl;
  FreeOnTerminate := True;
  Start;
end;

procedure TThreadDownloadExt.Execute;
const
  MaxBytes = 50 * 1024 * 1024; // 50 MB
var
  tmp: string;
  ok: Boolean;
begin
  if not Assigned(fmIndex) then
    Exit;

  FDest := fTransmitir.CacheFileForUrl(FExternalUrl);
  // Keep a .slja extension: processaArquivo rejects non-.slja/.lja names
  tmp := FDest + '.' + FormatDateTime('yyyymmddhhnnsszzz', Now) +
    '-' + IntToStr(Random(MaxInt)) + '.slja';

  ok := False;
  try
    ok := fTransmitir.DownloadExternalSlja(FExternalUrl, tmp, MaxBytes);
  except
    ok := False;
  end;

  if ok and FileExists(tmp) then
  begin
    if FileExists(FDest) then
      DeleteFile(FDest);
    if not RenameFile(tmp, FDest) then
      FDest := tmp; // fallback if rename fails (file locked)

    // Synchronize (not Queue): keep dest alive until UI open finishes
    Synchronize(@AbreNaUi);
  end
  else if FileExists(tmp) then
    DeleteFile(tmp);
end;

procedure TThreadDownloadExt.AbreNaUi;
begin
  if Assigned(fmIndex) and FileExists(FDest) then
    fmIndex.processaArquivo(FDest);
end;

"""
src = src.replace(ctor, dl_impl + ctor, 1)

# ---------------------------------------------------------------------------
# CacheFileForUrl/DownloadExternalSlja -> public (usados por fTransmitir.*)
# ---------------------------------------------------------------------------
priv = """    function DownloadExternalSlja(const AUrl, ADest: string;
      MaxBytes: Int64): Boolean;
    procedure DownloadWork(ASender: TObject; AWorkMode: TWorkMode;
      AWorkCount: Int64);
    procedure btIPRedeItemClick(Sender: TObject);"""
assert src.count(priv) == 1
src = src.replace(priv, """    procedure DownloadWork(ASender: TObject; AWorkMode: TWorkMode;
      AWorkCount: Int64);
    procedure btIPRedeItemClick(Sender: TObject);""", 1)

pub = """  public
    { Public declarations }"""
assert src.count(pub) == 1
src = src.replace(pub, """  public
    { Public declarations }
    // Tambem usados fora do form (TJob_* e TThreadDownloadExt).
    function CacheFileForUrl(const AUrl: string): string;
    function DownloadExternalSlja(const AUrl, ADest: string;
      MaxBytes: Int64): Boolean;""", 1)

# ---------------------------------------------------------------------------
# verificações finais
# ---------------------------------------------------------------------------
rest = len(re.findall(r"(?m)^\s*procedure\s*$", src))
print("procs anonimos restantes:", rest)

io.open(PATH, "w").write(src)
print("OK Phase B aplicada (%d -> %d bytes)" % (len(orig), len(src)))
