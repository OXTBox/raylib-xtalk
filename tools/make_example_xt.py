"""Make one of our xTalk raylib examples from its own part (x1-16, PLAN_OUR_EXAMPLES.md).

    python3 -I tools/make_example_xt.py PART.xtpart [...]

A part file:
    name: core_scissor_test
    shows: what it shows, one line
    keys: the keys, one line ("none." when none)
    ends: (optional) how it ends, when not on Esc; title_end: (optional) the same, short, for the stack title
    category: (optional) the category folder, when the name does not start with it (others: embedded_files_loading)
    raylib: the folder of raylib's examples (default ~/projects/LIB_BIN/raylib/6.5-dev-master/examples)
    ---
    constant ... / local ... / on xtExSetup ... on xtExUpdate ... on xtExDraw ... on xtExFree ...

The header (credit line read from the raylib .c), the frame loop (copied from core_basic_window, the first
example) and the stack title are written around it: examples_xt/<category>/<name>.livecodescript.
A part may give its own `on xtExFrame` (an example with its own way to end): it then replaces the shared one.
"""
import os, re, sys

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EX = os.path.join(HERE, 'examples_xt')
FIRST = os.path.join(EX, 'core', 'core_basic_window.livecodescript')
MARK = '-------------------------------------------------------------------------- this example'


RESOURCE = """
-------------------------------------------------------------------------- its files

-- a file of this example, as a path raylib can open: first resources/ beside it (the shader files, zlib like
-- raylib), else raylib's own examples folder in LIB_BIN (its pictures and models: some are CC-BY-NC or of unknown
-- licence, so they are not copied into this public repository). On Windows, when the file sits on \\\\wsl$\\...
-- (or any \\\\server path), it is copied once into LiveCode's temporary folder first: LiveCode reads such paths,
-- the raylib DLL may not.
function xtExResource pRel
   local tFolder, tPath, tLocal, tCat
   put the effective filename of me into tFolder
   set the itemDelimiter to "/"
   delete item -1 of tFolder
   put item -1 of tFolder into tCat   -- core, shapes, shaders...
   put tFolder & "/resources/" & pRel into tPath
   if there is not a file tPath then
      -- a downloaded copy: raylib's own "examples" folder put in examples_xt/raylib_examples (see examples_xt/README)
      put item 1 to -2 of tFolder & "/raylib_examples/" & tCat & "/resources/" & pRel into tPath
   end if
   if there is not a file tPath then
      -- examples_xt/<category> -> xt3D_Raylib_Livecode_Bridge -> projects/LIB_BIN/raylib/6.5-dev-master/examples
      put item 1 to -4 of tFolder & "/LIB_BIN/raylib/6.5-dev-master/examples/" & tCat & "/resources/" & pRel into tPath
   end if
   if the platform is not "Win32" or not (tPath begins with "//") then return tPath
   put specialFolderPath("temporary") & "/xt3d_examples/" & pRel into tLocal
   if there is not a file tLocal then
      xtExMakeFolders item 1 to -2 of tLocal
      put url ("binfile:" & tPath) into url ("binfile:" & tLocal)
   end if
   return tLocal
end xtExResource

command xtExMakeFolders pFolder
   local i, tSoFar
   set the itemDelimiter to "/"
   repeat with i = 1 to the number of items of pFolder
      put item 1 to i of pFolder into tSoFar
      if tSoFar is not empty and tSoFar is not "C:" and there is not a folder tSoFar then create folder tSoFar
   end repeat
end xtExMakeFolders
"""


def loop_part():
    text = open(FIRST, encoding='utf-8').read()
    start = text.index('constant kFrameMS')
    end = text.index(MARK) + len(MARK)
    return text[start:end]


def handler(text, name):
    m = re.search(r'(?ms)^on %s\b.*?^end %s\s*$' % (name, name), text)
    return m.group(0) if m else None


def make(part_path):
    raw = open(part_path, encoding='utf-8').read()
    head, _, body = raw.partition('\n---\n')
    meta, last = {}, None
    for line in head.splitlines():          # an indented line goes on with the line above it
        if line[:1] in (' ', '\t') and last is not None:
            meta[last] += ' ' + line.strip()
        elif ':' in line:
            last, v = line.split(':', 1)
            last = last.strip()
            meta[last] = v.strip()
    name = meta['name']
    cat = meta.get('category') or name.split('_')[0]   # raylib's "others" names have no category word
    src_dir = os.path.expanduser(meta.get('raylib', '~/projects/LIB_BIN/raylib/6.5-dev-master/examples'))
    c = open(os.path.join(src_dir, cat, name + '.c'), encoding='utf-8', errors='replace').read()
    cr = re.search(r'Copyright \(c\)[^\n]*', c)
    credit = cr.group(0).strip() if cr else 'Copyright (c) Ramon Santamaria (@raysan5)'
    words = (name if meta.get('category') else name.split('_', 1)[1]).replace('_', ' ')
    title = 'raylib %s %s' % (cat, words)
    loop = loop_part()
    own_frame = handler(body, 'xtExFrame')
    if own_frame:
        # the part's own frame goes BELOW the part (it stays where the part wrote it): a handler above a `local`
        # line does not share that script local in LiveCode 9.6.3 (it gets its own empty variable; measured 2 Dec,
        # ISSUES 0044), and an own frame reads the part's locals (sFrameMS, sTargetFps...)
        loop = loop.replace(handler(loop, 'xtExFrame'),
                            '-- (this example has its own xtExFrame: in its part below)')
    out = '''script "%(name)s"
-- ===========================================================================================
-- %(name)s: our xTalk version of the raylib example "%(name)s" (%(cat)s/%(name)s.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: %(shows)s
-- Keys: %(keys)s
--       %(ends)s
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\\xt3d\\extension\\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py %(name)s
--
-- Original example: raylib [%(cat)s] example "%(name)s"
--   %(credit)s, zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

''' % dict(name=name, cat=cat, shows=meta.get('shows', ''), keys=meta.get('keys', 'none.'), credit=credit,
           ends=meta.get('ends', "Esc or the raylib window's close box ends it; closing this small stack ends it too."))
    loop = loop.replace('raylib core basic window', title)
    out += loop.replace('"FOR OWNER | raylib core basic window', '"FOR OWNER | ' + title)
    if re.search(r'\bxtLight', body):           # raylib's rlights.h, in xTalk (_parts/_lights.xtinc); ABOVE the
        # example's own part: the part reads sLights, and LiveCode only shares a script local with the handlers
        # below its `local` line (a handler above it gets its own empty variable; measured on 9.6.3, 30 Nov)
        out += open(os.path.join(EX, '_parts', '_lights.xtinc'), encoding='utf-8').read()
    out += '\n\n' + body.strip('\n') + '\n'
    if 'xtExResource(' in body:                 # an example with files: the helper that finds them
        out += RESOURCE
    if re.search(r'\bxtDecal', body):           # raylib's GenMeshDecal + the raymath it needs (_parts/_decals.xtinc)
        out += open(os.path.join(EX, '_parts', '_decals.xtinc'), encoding='utf-8').read()
    if re.search(r'\bxtGui', body):             # raylib's raygui controls, drawn in xTalk (_parts/_gui.xtinc)
        out += open(os.path.join(EX, '_parts', '_gui.xtinc'), encoding='utf-8').read()
    if re.search(r'\bxtMath', body):            # raylib's raymath, the matrix + quaternion part (_parts/_raymath.xtinc)
        out += open(os.path.join(EX, '_parts', '_raymath.xtinc'), encoding='utf-8').read()
    out = out.replace('set the title of me to "FOR OWNER | raylib core basic window',
                      'set the title of me to "FOR OWNER | ' + title)
    if meta.get('title_end'):                  # an example that does not end on Esc says how it ends
        out = out.replace(title + ' - Esc in the raylib window ends it"', title + ' - ' + meta['title_end'] + '"')
    dest = os.path.join(EX, cat, name + '.livecodescript')
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    open(dest, 'w', encoding='utf-8', newline='\n').write(out)
    print('wrote', os.path.relpath(dest, HERE))


if __name__ == '__main__':
    for p in sys.argv[1:]:
        make(p)
