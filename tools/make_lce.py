#!/usr/bin/env python3
"""make_lce.py: package the extension (.lce) from a finished build.bat work folder, without the IDE.

    python3 -I tools/make_lce.py [WORK]     WORK: build.bat's XT3D_WORK as WSL sees it (default /mnt/c/xt3d)

Writes WORK/extension/org.xtalk.raylibxtalk.<version>.lce: the same seven files the Extension Builder's Package button puts in,
made with the same compiler (LiveCode's own lc-compile). Checked 22 Dec 2026 against the owner's 0.1.0 package of that day: from the same
xt3d.lcb the manifest and the interface came out byte for byte the same, and so did the compiled module once compiled from the same path.
Here the module is compiled as plain "xt3d.lcb", so that the maker's folder is not written into it.
"""
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOOLCHAIN = Path("/mnt/c/Program Files/RunRev/LiveCode Community 9.6.3/Toolchain")
ID = "org.xtalk.raylibxtalk"


def win(p):
    return subprocess.run(["wslpath", "-w", str(p)], capture_output=True, text=True, check=True).stdout.strip()


def main():
    work = Path(sys.argv[1] if len(sys.argv) > 1 else "/mnt/c/xt3d")
    ext = work / "extension"
    lcb, dll = ext / "xt3d.lcb", ext / "code" / "x86_64-win32" / "xt3d.dll"
    if lcb.read_bytes() != (ROOT / "xt3d.lcb").read_bytes():
        sys.exit(f"make_lce: {lcb} is not this repository's xt3d.lcb: run build.bat first")
    version = re.search(r'metadata version is "([\d.]+)"', lcb.read_text()).group(1)
    if f"{version}\0".encode() not in dll.read_bytes():
        sys.exit(f"make_lce: {dll} does not say {version}: run build.bat first")
    tmp = Path(tempfile.mkdtemp(prefix="lce_", dir=work))
    try:
        shutil.copy(lcb, tmp / "xt3d.lcb")
        r = subprocess.run([str(TOOLCHAIN / "lc-compile.exe"), "--modulepath", win(tmp), "--modulepath", win(TOOLCHAIN / "modules/lci"),
                            "--manifest", "manifest.xml", "--output", "module.2.lcm", "xt3d.lcb"], cwd=tmp, capture_output=True, text=True)
        if r.returncode:
            sys.exit("make_lce: " + r.stdout + r.stderr)
        parts = [("xt3d.lcb", lcb.read_bytes()), ("module.2.lcm", (tmp / "module.2.lcm").read_bytes()),
                 ("manifest.xml", (tmp / "manifest.xml").read_bytes()),
                 ("api.lcdoc", f"Library: \n\nType: \n\nauthor: xAction\n\nversion: {version}\n\n".encode()),
                 ("code/x86_64-win32/xt3d.dll", dll.read_bytes()), (f"{ID}.lci", (tmp / f"{ID}.lci").read_bytes()),
                 ("support/defaultscript.livecodescript", (ROOT / "release/lce_defaultscript.livecodescript").read_bytes())]
    finally:
        shutil.rmtree(tmp)
    out = ext / f"{ID}.{version}.lce"
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        for name, data in parts:
            z.writestr(name, data)
    print(f"{out}: {len(parts)} files, {out.stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
