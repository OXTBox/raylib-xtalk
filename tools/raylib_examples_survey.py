#!/usr/bin/env python3
"""raylib_examples_survey.py - which official raylib examples xt3d can already do.

    python3 -I tools/raylib_examples_survey.py RAYLIB_EXAMPLES_DIR [--tsv OUT.tsv] [--table OUT.md]

--table writes the markdown table used in reference/raylib_examples/PLAN_OUR_EXAMPLES.md
(an example already in examples_xt/<category>/ is marked built).

RAYLIB_EXAMPLES_DIR is raylib's `examples` folder (core/, shapes/, ... and examples_list.txt).
For every example .c file it lists the calls it makes, sorts them into
  ok          an xt3d_ handler (or an xt3d helper) does it
  xtalk       plain xTalk does it: raymath / easings / rcamera maths, text and file utilities
  missing     needs a new bridge call (or a whole library: rlgl, raygui, GLFW)
and looks at struct fields the C code pokes (shader.locs[], mesh.vertices, font.glyphs...),
because xt3d passes handles, not structs. Re-run after new bridge calls are added.
"""
import json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CATS = ['core', 'shapes', 'models', 'textures', 'text', 'others', 'shaders', 'audio']

# rlgl calls the xt3d helpers already cover
RLGL_COVERED = {
    'rlEnableBackfaceCulling': 'xt3d_SetBackfaceCulling', 'rlDisableBackfaceCulling': 'xt3d_SetBackfaceCulling',
    'rlSetCullFace': 'xt3d_SetCullFace', 'rlMultMatrixf': 'xt3d_rlMultMatrixf (16 numbers)', 'rlEnableWireMode': 'xt3d_SetWireMode', 'rlDisableWireMode': 'xt3d_SetWireMode',
    'rlLoadTexture': 'xt3d_rlLoadTexture (no data)', 'rlLoadTextureCubemap': 'xt3d_rlLoadTextureCubemap (no data)',
    'rlSetUniform': 'xt3d_rlSetUniform (number list)', 'rlLoadVertexBuffer': 'xt3d_rlLoadVertexBuffer (number list)',
    'rlEnableDepthTest': 'xt3d_SetDepthTest', 'rlDisableDepthTest': 'xt3d_SetDepthTest', 'rlSetLineWidth': 'xt3d_SetLineWidth',
}
# skipped raylib calls that LiveCode does by itself
LIVECODE_DOES = {
    'TextFormat': 'format()', 'TextSubtext': 'char x to y', 'TextLength': 'the length', 'TextIsEqual': '=',
    'TextToInteger': 'number', 'TextToFloat': 'number', 'TextToUpper': 'toUpper', 'TextToLower': 'toLower',
    'TextCopy': 'put', 'TextJoin': 'combine', 'TextSplit': 'split', 'TextAppend': 'put after', 'TextFindIndex': 'offset',
    'TextReplace': 'replace', 'TextReplaceAlloc': 'replace', 'TextInsert': 'put before', 'TextInsertAlloc': 'put before',
    'TextToPascal': 'script', 'TextToSnake': 'script', 'TextToCamel': 'script', 'TextRemoveSpaces': 'replace',
    'TraceLog': 'put / log', 'LoadFileText': 'url "file:"', 'UnloadFileText': '-', 'SaveFileText': 'put into url',
    'LoadDirectoryFiles': 'files()', 'LoadDirectoryFilesEx': 'files()', 'UnloadDirectoryFiles': '-',
    'MemAlloc': '-', 'MemFree': '-', 'MemRealloc': '-', 'LoadRandomSequence': 'random()', 'UnloadRandomSequence': '-',
    'SetShaderValue': 'xt3d_SetShaderValueFloats / Int', 'LoadModelAnimations': 'xt3d helper',
    'UnloadModelAnimations': 'xt3d helper', 'DrawLineStrip': 'loop of DrawLine', 'LoadFileData': 'url "binfile:"',
    'UnloadFileData': '-', 'SaveFileData': 'put into url "binfile:"', 'GetTextBetween': 'offset',
    'LoadTextLines': 'lines of', 'UnloadTextLines': '-', 'ComputeMD5': 'md5Digest', 'ComputeSHA1': 'sha1Digest',
    'EncodeDataBase64': 'base64Encode', 'DecodeDataBase64': 'base64Decode', 'CompressData': 'compress',
    'DecompressData': 'decompress', 'SetShaderValueV': 'xt3d_SetShaderValueV (number list)',
    # round 4 (30 Nov): fonts with chosen characters
    'LoadFontEx': 'xt3d_LoadFontEx (codepoint list)', 'LoadCodepoints': 'xt3d_LoadCodepoints', 'UnloadCodepoints': '-',
    'GetCodepoint': 'a codepoint list (xt3d_LoadCodepoints)', 'GetCodepointNext': 'a codepoint list (xt3d_LoadCodepoints)',
    'GetCodepointPrevious': 'a codepoint list (xt3d_LoadCodepoints)', 'LoadFontData': 'xt3d_LoadFontAtlas',
    'GenImageFontAtlas': 'xt3d_LoadFontAtlas', 'UnloadFontData': '-',
    # round 5 (30 Nov): pixels in and out, as bytes (LiveCode Data)
    'LoadImageColors': 'xt3d_LoadImageColors (bytes)', 'UnloadImageColors': '-', 'UpdateTexture': 'xt3d_UpdateTexture (bytes) / FromImage',
    'UpdateTextureRec': 'xt3d_UpdateTextureRec (bytes) / RecFromImage', 'LoadImageAnim': 'xt3d_LoadImageAnim (image,frames)',
    'ImageKernelConvolution': 'xt3d_ImageKernelConvolution (number list)',
    # round 6 (1 Dec): mesh arrays as number lists
    'UploadMesh': 'xt3d_MeshFromArrays (number lists)',
    # round 8 (1 Dec): point lists, hashes, Base64, instancing: helpers of raylib's own names
    **{n: 'xt3d_%s (number list x,y,...)' % n for n in ('DrawSplineLinear', 'DrawSplineBasis', 'DrawSplineCatmullRom',
       'DrawSplineBezierQuadratic', 'DrawSplineBezierCubic', 'DrawLineStrip', 'DrawTriangleFan', 'DrawTriangleStrip')},
    **{n: 'xt3d_%s (bytes in)' % n for n in ('ComputeCRC32', 'ComputeMD5', 'ComputeSHA1', 'ComputeSHA256', 'EncodeDataBase64')},
    'DecodeDataBase64': 'xt3d_DecodeDataBase64 (bytes out)', 'MemFree': '-',
    'DrawMeshInstanced': 'xt3d_DrawMeshInstanced (a transform set from xt3d_LoadTransforms)',
    # round 7 (1 Dec): dropped files as lines
    'LoadDroppedFiles': 'xt3d_LoadDroppedFiles (paths as lines)', 'UnloadDroppedFiles': '-',
}
C_STD = set('''printf sprintf snprintf fprintf puts malloc calloc realloc free memcpy memset memmove strcpy strncpy strcat
strlen strcmp strncmp strstr strchr strtok atoi atof sinf cosf tanf sqrtf powf fabsf fabs floorf ceilf roundf fmodf
atan2f atan2 asinf acosf atanf expf logf log10f sin cos tan sqrt pow floor ceil round fmod exp log abs rand srand time
sizeof return if while for switch main fopen fclose fread fwrite fgets fscanf sscanf isdigit isalpha toupper tolower
exit assert va_start va_end vsprintf qsort RL_MALLOC RL_CALLOC RL_FREE RL_REALLOC CLITERAL TextFormat2 defined
memcmp strtof strtol clock min max fminf fmaxf truncf hypotf getchar isspace'''.split())

FIELDS = [  # (regex on the code, label, verdict)
    (r'\.locs\s*\[', 'shader.locs[] (ShaderSetLocation)', 'ok'),
    (r'\.(?:vertices|texcoords|normals|indices|colors|tangents)\b', 'mesh vertex arrays (MeshGetArray / MeshFromArrays)', 'ok'),
    (r'\.(?:animVertices|animNormals|boneIds|boneWeights)\b', 'mesh animation arrays', 'missing'),
    (r'\.(?:glyphs|recs)\b', 'font glyphs / recs (FontGlyph)', 'ok'),
    (r'\.baseSize\b', 'font.baseSize (FontInfo)', 'ok'),
    (r'\b(?:image|img|im|screen|canvas|pixels)\w*\.data\b|\(\s*Color\s*\*\s*\)', 'image pixel data (bytes: LoadImageColors, ImageFromBytes, UpdateTexture)', 'ok'),
    (r'\.maps\s*\[[^\]]*\]\s*\.value\b', 'material map value (ModelSetMaterialValue)', 'ok'),
    (r'\.(?:bones|framePoses|bindPose)\b', 'skeleton bones / poses', 'missing'),
    (r'\.looping\b', 'music.looping (MusicSetLooping)', 'ok'),
    (r'\.(?:stream|sampleRate|sampleSize|channels|frameCount)\b', 'audio stream fields', 'missing'),
    (r'\.materials\s*\[[^\]]*\]\s*\.shader\b|\.shader\s*=', 'material shader (ModelSetMaterialShader)', 'ok'),
    (r'\.maps\s*\[[^\]]*\]\s*\.(?:texture|color)\b', 'material map texture/colour (ModelSetMaterialTexture/Color)', 'ok'),
    (r'\.transform\b', 'model.transform (ModelSetTransform)', 'ok'),
]


def load_names(path, pattern):
    if not os.path.exists(path):
        return set()
    return set(re.findall(pattern, open(path, encoding='utf-8', errors='replace').read(), re.M))


def strip_c(src):
    src = re.sub(r'/\*.*?\*/', ' ', src, flags=re.S)
    src = re.sub(r'//[^\n]*', ' ', src)
    return re.sub(r'"(?:\\.|[^"\\])*"', '""', src)


def main(argv):
    if not argv or argv[0] in ('-h', '--help'):
        print(__doc__)
        return 0
    ex = os.path.abspath(argv[0])
    out_tsv = argv[argv.index('--tsv') + 1] if '--tsv' in argv else None
    out_md = argv[argv.index('--table') + 1] if '--table' in argv else None
    src = os.path.join(os.path.dirname(ex), 'src')
    man = json.load(open(os.path.join(ROOT, 'xt3d_raylib_manifest.json')))
    api = {f['raylib']: f for f in man['functions'] if f.get('raylib') and f['status'] != 'helper'}
    raymath = load_names(os.path.join(src, 'raymath.h'), r'^RMAPI\s+[\w\s\*]*?\b(\w+)\s*\(')
    rlgl = load_names(os.path.join(src, 'rlgl.h'), r'^RLAPI\s+[\w\s\*]*?\b(rl\w+)\s*\(')
    rcam = load_names(os.path.join(src, 'rcamera.h'), r'^RLAPI\s+[\w\s\*]*?\b(\w+)\s*\(')
    master = load_names(os.path.join(src, 'raylib.h'), r'^RLAPI\s+[\w\s\*]*?\b(\w+)\s*\(')
    easings = load_names(os.path.join(ex, 'shapes', 'reasings.h'), r'^\s*EASEDEF\s+[\w\s\*]*?\b(\w+)\s*\(')
    raygui = load_names(os.path.join(ex, 'core', 'raygui.h'), r'^RAYGUIAPI\s+[\w\s\*]*?\b(\w+)\s*\(')
    rlights = {'CreateLight', 'UpdateLightValues'}

    meta = {}
    lst = os.path.join(ex, 'examples_list.txt')
    for line in open(lst, encoding='utf-8'):
        if line.startswith('#') or ';' not in line:
            continue
        p = line.strip().split(';')
        meta[p[1]] = {'stars': p[2].count('★'), 'author': p[7].strip('"')}

    rows = []
    for cat in CATS:
        d = os.path.join(ex, cat)
        for fn in sorted(os.listdir(d)):
            if not fn.endswith('.c'):
                continue
            raw = open(os.path.join(d, fn), encoding='utf-8', errors='replace').read()
            name = fn[:-2]
            files = sorted(set(re.findall(r'"(resources/[^"]+)"', raw)))
            code = strip_c(raw)
            body_lines = [l for l in code.split('\n') if l.strip()]
            defined = set(re.findall(r'^[A-Za-z_][\w\s\*]*?\b(\w+)\s*\([^;{]*\)\s*(?:\{|$)', code, re.M))
            defined |= set(re.findall(r'^(?:static\s+)?[A-Za-z_][\w\s\*]*?\b(\w+)\s*\([^;{]*\)\s*;', code, re.M))
            defined |= set(re.findall(r'#define\s+(\w+)\s*\(', code))
            calls = set(re.findall(r'\b([A-Za-z_]\w*)\s*\(', code)) - defined - C_STD
            ok, xtalk, missing, unknown = set(), set(), {}, set()
            for c in calls:
                if c in api and api[c]['status'] == 'wrapped':
                    ok.add(c)
                elif c in LIVECODE_DOES:
                    xtalk.add(c)
                elif c in api:
                    missing[c] = 'skipped: ' + api[c].get('reason', '')
                elif c in master:
                    missing[c] = 'newer than raylib 6.2'
                elif c in RLGL_COVERED:
                    ok.add(c)
                elif c in rlgl:
                    missing[c] = 'rlgl'
                elif c in raymath or c in easings:
                    xtalk.add(c)
                elif c in rcam:
                    xtalk.add(c)
                elif c in rlights:
                    xtalk.add(c)
                elif c in raygui or c.startswith('Gui'):
                    xtalk.add('raygui (examples_xt/_parts/_gui.xtinc)')   # drawn in xTalk since 28 Nov (batch 6)
                elif c.startswith('glfw') or c.startswith('gl') and c[2:3].isupper():
                    missing[c] = 'GLFW / OpenGL direct'
                elif c[0].isupper() and c not in ('Vector2', 'Vector3', 'Vector4', 'Color', 'Rectangle', 'Camera', 'Camera3D', 'Camera2D', 'Matrix', 'Quaternion'):
                    unknown.add(c)
            fields_ok, fields_missing = [], []
            for rx, label, verdict in FIELDS:
                if re.search(rx, code):
                    (fields_ok if verdict == 'ok' else fields_missing).append(label)
            for f in fields_missing:
                missing['field: ' + f] = 'struct field'
            if re.search(r'\bmsf_gif_', code):   # a GIF writer bundled beside the example, not raylib: not in the DLL
                missing['msf_gif (GIF writer library)'] = 'library'
            n = len(body_lines)
            size = 'S' if n < 70 else 'M' if n < 150 else 'L' if n < 300 else 'XL'
            tier = 'missing' if missing else ('xtalk' if xtalk else 'yes')
            have = [f for f in files if os.path.exists(os.path.join(d, f))]
            rows.append({'cat': cat, 'name': name, 'lines': n, 'size': size, 'tier': tier,
                         'ok': sorted(ok), 'xtalk': sorted(xtalk), 'missing': missing, 'unknown': sorted(unknown),
                         'files': files, 'files_in_inbox': len(have) == len(files),
                         'stars': meta.get(name, {}).get('stars', 0), 'author': meta.get(name, {}).get('author', '?'),
                         'fields_ok': fields_ok})
    tier_rank = {'yes': 0, 'xtalk': 1, 'missing': 2}
    rows.sort(key=lambda r: (tier_rank[r['tier']] if r['tier'] != 'missing' else 2, CATS.index(r['cat']),
                             bool(r['files']), r['stars'], r['lines']))
    for i, r in enumerate(rows, 1):
        r['order'] = i

    # what each missing thing unblocks
    group = {}
    for r in rows:
        keys = set()
        for m, why in r['missing'].items():
            k = 'rlgl calls' if why == 'rlgl' else 'GLFW / OpenGL direct' if why.startswith('GLFW') else m
            keys.add(k)
        r['missing_keys'] = sorted(keys)
        for k in keys:
            g = group.setdefault(k, {'total': 0, 'alone': 0})
            g['total'] += 1
            if len(keys) == 1:
                g['alone'] += 1

    if out_tsv:
        with open(out_tsv, 'w', encoding='utf-8') as f:
            f.write('order\tcategory\tname\tstars\tlines\tsize\tsupported\tmissing\tfiles\txtalk_work\n')
            for r in rows:
                f.write('\t'.join(map(str, [r['order'], r['cat'], r['name'], r['stars'], r['lines'], r['size'], r['tier'],
                                            '; '.join(r['missing_keys']), '; '.join(r['files']), '; '.join(r['xtalk'])])) + '\n')
    report(rows, group, out_md)
    return 0


def report(rows, group, out_md):
    from collections import Counter
    tiers = Counter(r['tier'] for r in rows)
    lines = ['TOTAL %d  yes %d  xtalk %d  missing %d' % (len(rows), tiers['yes'], tiers['xtalk'], tiers['missing'])]
    for cat in CATS:
        c = Counter(r['tier'] for r in rows if r['cat'] == cat)
        lines.append('  %-9s yes %2d  xtalk %2d  missing %2d' % (cat, c['yes'], c['xtalk'], c['missing']))
    lines.append('MISSING (alone = examples it unblocks by itself, total = examples that use it):')
    for k, g in sorted(group.items(), key=lambda kv: (-kv[1]['alone'], -kv[1]['total'])):
        lines.append('  alone %3d  total %3d  %s' % (g['alone'], g['total'], k))
    unk = Counter(u for r in rows for u in r['unknown'])
    lines.append('UNKNOWN NAMES (not raylib, not defined in the file): ' + ', '.join('%s %d' % kv for kv in unk.most_common()))
    print('\n'.join(lines))
    if out_md:
        word = {'yes': 'yes', 'xtalk': 'yes + xTalk', 'missing': 'missing'}
        t = ['| # | category | example | stars | lines | xt3d today | missing (bridge) | xTalk does | needs files | raylib calls it makes | built |',
             '|---|---|---|---|---|---|---|---|---|---|---|']
        for r in rows:
            built = os.path.exists(os.path.join(ROOT, 'examples_xt', r['cat'], r['name'] + '.livecodescript'))
            files = '%d file%s' % (len(r['files']), '' if len(r['files']) == 1 else 's') if r['files'] else '-'
            t.append('| %d | %s | %s | %d | %d %s | %s | %s | %s | %s | %s | %s |' % (
                r['order'], r['cat'], r['name'], r['stars'], r['lines'], r['size'], word[r['tier']],
                ', '.join(('rlgl: ' + ' '.join(sorted(m for m, w in r['missing'].items() if w == 'rlgl')))
                          if k == 'rlgl calls' else k for k in r['missing_keys']) or '-', ', '.join(r['xtalk']) or '-', files,
                ' '.join(r['ok']) or '-', 'built' if built else ''))
        open(out_md, 'w', encoding='utf-8').write('\n'.join(t) + '\n')


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
