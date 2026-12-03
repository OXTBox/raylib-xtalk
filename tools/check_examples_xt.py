#!/usr/bin/env python3
"""check_examples_xt.py - check our xTalk raylib examples without Windows or a window.

    python3 -I tools/check_examples_xt.py [FILE.livecodescript ...]     (default: examples_xt/*/*)

Two checks for each script:
 1. COMPILE: the LiveCode 9.6.3 server in WSL (~/projects/LIB_BIN/livecode-server) sets the script
    on a throw-away stack and reports a compile error with its line. Nothing is shown on screen.
 2. BRIDGE: every xt3d_ call is checked against xt3d_raylib_manifest.json: the handler exists, it
    gets as many arguments as it has parameters, and it is used as a function xt3d_X(...) only
    when it answers something (and as a command only when it answers nothing).
LiveCode compiles a call to a handler it does not know, so check 2 is what catches a misspelt
xt3d_ name or a missing colour number. 3. SMOKE: the server runs the example's own handlers (xtExSetup, six frames of xtExUpdate +
    xtExDraw, xtExFree) against stand-in xt3d_ handlers that draw nothing and answer simple
    values (booleans false for three frames, then true). It catches run-time slips such as a
    wrong chunk or a bad number; it does not run raylib, so the look is not tested.
"""
import glob, json, os, re, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SERVER = os.path.join(os.environ.get('LIB_BIN', os.path.expanduser('~/projects/LIB_BIN')),
                      'livecode-server', '9.6.3-linux-x64', 'livecode-community-server')
RUNNER = """<?lc
create stack "xt_examples_check"
put url ("binfile:%s") into tScript
set the script of stack "xt_examples_check" to tScript
if the result is not empty then
  put "COMPILE ERROR: " & the result
else
  put "COMPILES OK"
end if
?>
"""


def compile_check(path):
    text = open(path, encoding='utf-8').read().replace('\r\n', '\n')
    lines = text.split('\n')
    if lines and lines[0].startswith('script '):
        lines[0] = ''          # keep the line numbers the same as the file's
    with tempfile.TemporaryDirectory() as tmp:
        b, r = os.path.join(tmp, 'body.txt'), os.path.join(tmp, 'run.lc')
        open(b, 'w', encoding='utf-8', newline='\n').write('\n'.join(lines))
        open(r, 'w', encoding='utf-8', newline='\n').write(RUNNER % b)
        out = subprocess.run([SERVER, r], capture_output=True, text=True, timeout=120)
    return (out.stdout + out.stderr).strip()


STUB_ANSWERS = {
    'xt3d_GetMousePosition': '"400,225"', 'xt3d_CameraGet': '"10,10,10,0,0,0,0,1,0,45,0"',
    'xt3d_Fade': '"102,191,255,128"', 'xt3d_ColorAlpha': '"102,191,255,128"',
    'xt3d_GetScreenToWorldRay': '"10,10,10,-0.5,-0.5,-0.5"', 'xt3d_GetRayCollisionBox': '"1,5,1,2,1,0,1,0"',
    'xt3d_GetScreenWidth': '800', 'xt3d_GetScreenHeight': '450', 'xt3d_GetRenderWidth': '800',
    'xt3d_GetRenderHeight': '450', 'xt3d_GetMouseWheelMove': '1', 'xt3d_GetFrameTime': '0.016',
    'xt3d_Version': '"xt3d stub"',
    'xt3d_TextureInfo': '"1,256,256,1,7"', 'xt3d_ImageInfo': '"256,256,1,7"',   # id,w,h,mipmaps,format: a real size
    'xt3d_FontInfo': '"32,95,0"',   # baseSize,glyphCount,glyphPadding: a real font
    'xt3d_LoadDroppedFiles': '"C:/stub/dropped.png"',   # one path, so the drop branches run here too (real drops: run_example_xt --drop)
}
SMOKE = """
global gXtStubTrue
function xtSmokeRun
   local tErr, i
   put false into gXtStubTrue
   try
      xtExSetup
      repeat with i = 1 to 6
         if i = 4 then put true into gXtStubTrue
         xtExUpdate
         xtExDraw
      end repeat
      xtExFree
   catch tErr
      return "SMOKE THREW: " & line 1 to 3 of tErr
   end try
   return "SMOKE OK"
end xtSmokeRun
"""


def stubs(man):
    out = ['global gXtStubTrue']
    for name, f in sorted(man.items()):
        if not f['returns']:
            out += ['on %s' % name, 'end %s' % name]
            continue
        if name.lower() == 'xt3d_getrandomvalue':   # a real random whole number, as raylib's: a loop that waits
            out += ['function %s pMin, pMax' % name,   # for a big enough value (spotlight speeds) must end
                    '   if pMax < pMin then return pMin',
                    '   return random(pMax - pMin + 1) + pMin - 1', 'end %s' % name]
            continue
        if name in STUB_ANSWERS:
            v = STUB_ANSWERS[name]
        elif f['returns'] == 'b':
            v = 'gXtStubTrue'
        elif f['returns'] == 's':
            v = '"0,0,0,0,0,0,0,0,0,0,0"'
        else:
            v = '1'
        out += ['function %s' % name, '   return %s' % v, 'end %s' % name]
    return '\n'.join(out)


SMOKE_RUNNER = """<?lc
create stack "xt_examples_smoke"
put url ("binfile:%s") into tScript
set the script of stack "xt_examples_smoke" to tScript
if the result is not empty then
  put "SMOKE COMPILE ERROR: " & the result
else
  put value("xtSmokeRun()", stack "xt_examples_smoke")
end if
?>
"""


def smoke_check(path, man):
    lines = open(path, encoding='utf-8').read().replace('\r\n', '\n').split('\n')
    if lines and lines[0].startswith('script '):
        lines = lines[1:]
    body = '\n'.join(lines) + '\n' + SMOKE + '\n' + stubs(man) + '\n'
    with tempfile.TemporaryDirectory() as tmp:
        b, r = os.path.join(tmp, 'body.txt'), os.path.join(tmp, 'run.lc')
        open(b, 'w', encoding='utf-8', newline='\n').write(body)
        open(r, 'w', encoding='utf-8', newline='\n').write(SMOKE_RUNNER % b)
        out = subprocess.run([SERVER, r], capture_output=True, text=True, timeout=120)
    return (out.stdout + out.stderr).strip()


def split_args(s):
    """top-level comma split (ignores commas inside brackets and quotes)"""
    out, depth, cur, q = [], 0, '', False
    for ch in s:
        if ch == '"':
            q = not q
        if not q and ch == '(':
            depth += 1
        if not q and ch == ')':
            depth -= 1
        if not q and depth == 0 and ch == ',':
            out.append(cur)
            cur = ''
        else:
            cur += ch
    if cur.strip():
        out.append(cur)
    return [a.strip() for a in out]


def statements(text):
    """code lines with comments cut and \\ continuations joined: (line number, text)"""
    res, buf, start = [], '', 0
    for i, raw in enumerate(text.split('\n'), 1):
        code = re.sub(r'--.*$', '', re.sub(r'"[^"]*"', lambda m: m.group(0).replace('-', '\x01'), raw))
        code = code.replace('\x01', '-').rstrip()
        if not buf:
            start = i
        if code.endswith('\\'):
            buf += code[:-1] + ' '
            continue
        res.append((start, buf + code))
        buf = ''
    return res


def bridge_check(path, man):
    probs = []
    for n, st in statements(open(path, encoding='utf-8').read()):
        # function calls: xt3d_X( ... )
        for m in re.finditer(r'\b(xt3d_\w+)\s*\(', st):
            name, i, depth = m.group(1), m.end(), 1
            j = i
            while j < len(st) and depth:
                depth += {'(': 1, ')': -1}.get(st[j], 0)
                j += 1
            args = split_args(st[i:j - 1])
            f = man.get(name)
            if not f:
                probs.append('%d: %s is not an xt3d handler' % (n, name))
                continue
            if not f['returns']:
                probs.append('%d: %s answers nothing: call it as a command, not %s()' % (n, name, name))
            if len(args) != len(f['params']):
                probs.append('%d: %s() has %d arguments, needs %d (%s)' % (n, name, len(args), len(f['params']),
                                                                           ', '.join(p['name'] for p in f['params'])))
        # commands: the statement (or the part after "then"/"else") starts with xt3d_X
        for m in re.finditer(r'(?:^\s*|\bthen\s+|\belse\s+)(xt3d_\w+)(?!\s*\()(.*)$', st):
            name, rest = m.group(1), m.group(2)
            f = man.get(name)
            if not f:
                probs.append('%d: %s is not an xt3d handler' % (n, name))
                continue
            args = split_args(rest)
            if len(args) != len(f['params']):
                probs.append('%d: %s has %d arguments, needs %d (%s)' % (n, name, len(args), len(f['params']),
                                                                       ', '.join(p['name'] for p in f['params'])))
    return probs


def main(argv):
    if argv and argv[0] in ('-h', '--help'):
        print(__doc__)
        return 0
    files = argv or sorted(glob.glob(os.path.join(ROOT, 'examples_xt', '*', '*.livecodescript')))
    man = {f['xt3d']: f for f in json.load(open(os.path.join(ROOT, 'xt3d_raylib_manifest.json')))['functions']
           if f.get('xt3d')}
    bad = 0
    for p in files:
        c = compile_check(p)
        probs = bridge_check(p, man)
        sm = smoke_check(p, man)
        if sm.endswith('SMOKE OK') and '\n' in sm and 'put' in open(p, encoding='utf-8').read() \
                and re.search(r'\bafter msg\b', open(p, encoding='utf-8').read()):
            sm = 'SMOKE OK'   # the example's own Message Box lines: on the server msg prints them first
        c = c + '; ' + sm
        ok = c == 'COMPILES OK; SMOKE OK' and not probs
        bad += not ok
        print('%-4s %s  [%s; bridge calls %s]' % ('ok' if ok else 'FAIL', os.path.relpath(p, ROOT), c,
                                                  'ok' if not probs else '%d problem(s)' % len(probs)))
        for x in probs:
            print('       ' + x)
    print('\n%d of %d passed' % (len(files) - bad, len(files)))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
