#!/usr/bin/env python3
"""make_release.py: build the raylib-xtalk release zip (Windows 64-bit) from an explicit list of files.

    python3 -I tools/make_release.py [WORK]     -> dist/raylib-xtalk-<version>-win64.zip
    WORK: build.bat's work folder (default /mnt/c/xt3d); first build.bat, then tools/make_lce.py WORK

What goes in (nothing else: the repository also holds the owner's bench stacks and working notes):
  extension/org.xtalk.raylibxtalk.<version>.lce    one-file install (Tools > Extension Manager), from C:\\xt3d\\extension
  extension/xt3d.lcb + code/x86_64-win32/xt3d.dll  the same pair, for Tools > Extension Builder > Test
  examples_xt/   every built example + ExamplesBrowser + their resources/ (shaders, zlib), no _parts
  examples_xt/raylib_examples/PUT_RAYLIB_EXAMPLES_HERE.txt
  reference/raylib_examples/PLAN_OUR_EXAMPLES.md   (the browser reads it)
  xt3d_raylib_manifest.json   every handler, its raylib name and parameters
  README.txt, LICENSE (GPL-3.0), LICENSE_raylib.txt (zlib), LICENSE_msf_gif.txt (the GIF writer in the DLL: MIT or public domain)

Checks before writing (the build stops on any):
  - the .lce's DLL is byte-for-byte C:\\xt3d\\xt3d.dll and its .lcb is this repository's xt3d.lcb
    (the pair the examples were run with; a stale pair fails with "Unable to bind foreign handler")
  - every xt3d_ handler the examples call is in that .lcb
  - no packaged text names the owner's machine (igame3d, wsl, /home/, C:\\xt3d, FOR OWNER)

Packaged copies of the examples are changed in two ways only: the title loses "FOR OWNER | " (a stack
title convention for the owner's own screen), and the header's load line points at README.txt.
"""
import hashlib
import io
import re
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
VERSION = "0.2.1"
NAME = f"raylib-xtalk-{VERSION}"
WORK = Path(sys.argv[1] if len(sys.argv) > 1 else "/mnt/c/xt3d")   # build.bat's work folder
C_EXT = WORK / "extension"
C_DLL = WORK / "xt3d.dll"
LCE = C_EXT / f"org.xtalk.raylibxtalk.{VERSION}.lce"
RAYLIB_LICENSE = ROOT / "raylib-6.2_win64_msvc16" / "LICENSE"
# a packaged text file must not contain these (the owner's machine and our own conventions)
LEAKS = re.compile(r"igame3d|wsl|/home/|C:\\xt3d|FOR OWNER", re.I)
# ... except these exact pieces of code, which name our own folder layout only as a fallback
ALLOWED = ("LIB_BIN/raylib/6.5-dev-master/examples", "when the file sits on \\\\wsl$\\...",
           # comments in three examples about files on a WSL share
           "the same file, except on \\\\wsl$ where", "(the raylib DLL may not open \\\\wsl$ paths)",
           "it works on \\\\wsl$ too", "(xtExResource copies \\\\wsl$ files to the temporary folder)")
# the browser's "Run in Python" works only beside the authors' WSL folder (greyed out elsewhere): its code may say wsl
BROWSER_ALLOWED = re.compile(r"wsl|/home/", re.I)
# packaged copies only: the owner's install path in messages and headers -> the release README
REWRITES = (
    ("Extension Builder > open C:\\xt3d\\extension\\xt3d.lcb > Test, then open this stack again.",
     "Install raylib-xtalk (README.txt beside examples_xt), then open this stack again."),
    ("Tools > Extension Builder > open C:\\xt3d\\extension\\xt3d.lcb > Test)", "README.txt: Install)"),
    ("\\\\wsl$\\Ubuntu\\home\\igame3d\\projects\\xt3D_Raylib_Livecode_Bridge\\examples_xt\\",
     "the authors' WSL copy of examples_xt"),
)

# the owner's launcher stack (28 Nov): opening it opens ExamplesBrowser.livecodescript beside it, then closes itself
LAUNCHERS = ("ExamplesBrowser_Launcher.livecode",)

LOAD_LINE = re.compile(r"^--( +)\d\. Load xt3d once: Tools > Extension Builder > open C:\\xt3d\\extension\\xt3d\.lcb > Test\.$", re.M)


def die(msg):
    sys.exit("make_release: " + msg)


def package_script(text):
    text = text.replace('"FOR OWNER | ', '"')
    for old, new in REWRITES:
        text = text.replace(old, new)
    text = LOAD_LINE.sub(r"--\g<1>1. Install raylib-xtalk once (README.txt beside the examples_xt folder).", text)
    return text


def leaks(name, text):
    t = text
    for a in ALLOWED:
        t = t.replace(a, "")
    if name == "ExamplesBrowser.livecodescript":
        t = BROWSER_ALLOWED.sub("", t)
    found = sorted({m.group(0) for m in LEAKS.finditer(t)})
    return [f"{name}: {', '.join(found)}"] if found else []


def main():
    if not LCE.exists() or not C_DLL.exists():
        die(f"needs {LCE} and {C_DLL} (the Windows build folder)")
    lce = zipfile.ZipFile(LCE)
    lce_dll = lce.read("code/x86_64-win32/xt3d.dll")
    lce_lcb = lce.read("xt3d.lcb")
    if lce_dll != C_DLL.read_bytes():
        die("the .lce's xt3d.dll is not C:\\xt3d\\xt3d.dll: package again in the Extension Builder")
    if f'"{VERSION}"' not in (ROOT / "xt3d_shim.c").read_text() or f"{VERSION}\0".encode() not in lce_dll:
        die(f"the DLL or xt3d_shim.c does not say {VERSION}")
    if lce_lcb != (ROOT / "xt3d.lcb").read_bytes():
        die("the .lce's xt3d.lcb is not this repository's xt3d.lcb: build.bat + package again")
    public = {h.lower() for h in re.findall(r"public handler (xt3d_\w+)", lce_lcb.decode("utf-8", "replace"))}

    files = {}   # path in zip -> bytes
    problems = []
    ex = ROOT / "examples_xt"
    for p in sorted(ex.rglob("*")):
        rel = p.relative_to(ex)
        if p.is_dir() or rel.parts[0] in ("_parts", "raylib_examples") or p.name == "README.md":
            continue
        if ":Zone.Identifier" in p.name:
            continue   # Windows download markers
        if p.suffix != ".livecodescript" and "resources" not in rel.parts and p.name not in LAUNCHERS:
            continue   # only scripts and resources/: never a file an example wrote beside itself
        data = p.read_bytes()
        if p.suffix == ".livecodescript":
            if data.startswith(b"\xef\xbb\xbf"):
                problems.append(f"{rel}: starts with a BOM (saved by an IDE? compare with git)")
            if len(rel.parts) > 1 and b"on xtExSetup" not in data:   # the examples, not the browser or hello
                problems.append(f"{rel}: no xtExSetup handler (emptied by an IDE save? 28 Nov the spotlight one was)")
            text = package_script(data.decode("utf-8"))
            for call in set(re.findall(r"\b(xt3d_[A-Za-z]\w*)\s*\(", text)) | set(re.findall(r"^\s*(xt3d_\w+)", text, re.M)):
                if call.lower() not in public:
                    problems.append(f"{rel}: calls {call}, not in the .lcb")
            problems += leaks(str(rel), text)
            data = text.encode("utf-8")
        if p.name in LAUNCHERS:   # the owner's copy holds his standalone settings (his folders): ship the clean one
            data = (ROOT / "release" / p.name).read_bytes()
        files[f"examples_xt/{rel.as_posix()}"] = data

    files["examples_xt/raylib_examples/PUT_RAYLIB_EXAMPLES_HERE.txt"] = (
        "The examples that load pictures, models, sounds or fonts look for them here.\r\n\r\n"
        "1. Download raylib's source code: https://github.com/raysan5/raylib (Code > Download ZIP).\r\n"
        "2. Copy the folders INSIDE its \"examples\" folder (audio, core, models, shaders, shapes, text, textures)\r\n"
        "   into this folder, so that for example this file exists:\r\n"
        "   examples_xt\\raylib_examples\\textures\\resources\\raylib_logo.png\r\n\r\n"
        "These files are raylib's, each under its own licence (see each resources\\LICENSE.md):\r\n"
        "some are CC0, some need a credit, a few are non-commercial. That is why they are not in this zip.\r\n").encode()
    # the browser reads only the numbered rows of the plan's big table: ship those (the rest is our working notes)
    plan = (ROOT / "reference/raylib_examples/PLAN_OUR_EXAMPLES.md").read_text(encoding="utf-8").splitlines()
    head = next(l for l in plan if l.startswith("| # | category | example |"))
    rows = [l for l in plan if l.count("|") > 2 and l.split("|")[1].strip().isdigit()]
    if len(rows) != 227:
        die(f"the plan has {len(rows)} numbered rows, expected 227")
    files["reference/raylib_examples/PLAN_OUR_EXAMPLES.md"] = "\n".join(
        ["# raylib's 227 examples and our xTalk versions (read by examples_xt/ExamplesBrowser)", "", head,
         "|" + "---|" * (head.count("|") - 1)] + rows + [""]).encode("utf-8")
    files["xt3d_raylib_manifest.json"] = (ROOT / "xt3d_raylib_manifest.json").read_bytes()
    files[f"extension/org.xtalk.raylibxtalk.{VERSION}.lce"] = LCE.read_bytes()
    files["extension/xt3d.lcb"] = lce_lcb
    files["extension/code/x86_64-win32/xt3d.dll"] = lce_dll
    files["LICENSE"] = (ROOT / "LICENSE").read_bytes()
    files["LICENSE_raylib.txt"] = RAYLIB_LICENSE.read_bytes()
    # msf_gif.h (round 12) is compiled into xt3d.dll: its licence text travels with the DLL
    gif = (ROOT / "msf_gif.h").read_text(encoding="utf-8")
    files["LICENSE_msf_gif.txt"] = ("msf_gif 2.2 by Miles Fogle, compiled into xt3d.dll (xt3d_GifBegin/Frame/End).\n\n"
                                    + gif[gif.index("This software is available under 2 licenses"):gif.rindex("*/")].rstrip()
                                    + "\n").encode("utf-8")
    readme = (ROOT / "docs/RELEASE_README.txt").read_text(encoding="utf-8")
    problems += leaks("README.txt", readme)
    files["README.txt"] = readme.replace("\r\n", "\n").replace("\n", "\r\n").encode("utf-8")

    for path, data in files.items():
        if path.endswith(LAUNCHERS):   # a binary stack: its readable strings
            problems += leaks(path, " ".join(m.decode() for m in re.findall(rb"[ -~]{4,}", data)))
    for path, data in list(files.items()):   # every text file in the zip, and the .lcb and manifest inside the .lce
        if path.endswith((".livecodescript", ".dll", ".lce", ".png") + LAUNCHERS):
            continue   # scripts were checked above; the DLL's strings and the .lce are checked below
        problems += leaks(path, data.decode("utf-8", "replace"))
    for inner in lce.namelist():
        if not inner.endswith(".dll"):
            problems += leaks(f"{LCE.name}:{inner}", lce.read(inner).decode("utf-8", "replace"))
    problems += leaks("xt3d.dll strings", " ".join(m.decode() for m in re.findall(rb"[ -~]{6,}", lce_dll)))
    if problems:
        die("not built:\n  " + "\n  ".join(problems))

    out = ROOT / "dist" / f"{NAME}-win64.zip"
    out.parent.mkdir(exist_ok=True)
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED) as z:
        for path in sorted(files):
            info = zipfile.ZipInfo(f"{NAME}/{path}", date_time=(2026, 12, 22, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(info, files[path])
    out.write_bytes(buf.getvalue())
    n_ex = sum(1 for p in files if p.endswith(".livecodescript") and "ExamplesBrowser" not in p)
    print(f"{out.relative_to(ROOT)}: {len(files)} files, {n_ex} examples + browser, "
          f"{len(buf.getvalue()) // 1024} KB, sha256 {hashlib.sha256(buf.getvalue()).hexdigest()[:16]}")


if __name__ == "__main__":
    main()
