#!/bin/bash
# run.sh DLL [WORK] - compile xt3d.lcb and default_font_and_wait.lcb, run them against DLL with no IDE and no window shown.
# DLL: a test build (build.bat with XT3D_WORK set to its own folder), never needed from C:\xt3d\extension.
# Needs OXT-Beyond's Toolchain (XT_TOOLCHAIN). A test that hangs is ended after 20 seconds.
here="$(cd "$(dirname "$0")" && pwd)"; bridge="$(cd "$here/../.." && pwd)"
dll="$1"; work="${2:-/mnt/c/xt3d/lcruntest}"; tc="${XT_TOOLCHAIN:-/mnt/v/APPS/OXT-Beyond-0.2.7/Toolchain}"
[ -f "$dll" ] || { echo "no DLL: $dll"; exit 2; }
mkdir -p "$work" && cd "$work" || exit 2
cp "$dll" xt3d.dll && cp "$bridge/xt3d.lcb" . && cp "$here/default_font_and_wait.lcb" t.lcb || exit 2
W="$(wslpath -w "$work")"; L="$(wslpath -w "$tc/modules/lci")"; bad=0
"$tc/lc-compile.exe" --modulepath "$W" --modulepath "$L" --interface org.xtalk.raylibxtalk.lci --output xt3d.lcm xt3d.lcb || exit 2
"$tc/lc-compile.exe" --modulepath "$W" --modulepath "$L" --interface t.lci --output t.lcm t.lcb || exit 2
for h in runFont runNoLetters runNoText runWait; do
   out="$(timeout 20 "$tc/lc-run.exe" -l xt3d.lcm -H $h t.lcm </dev/null 2>&1 | tr -d '\r' | grep -E '^(ok|FAIL|font:|done|waiting|trying|.*[Ee]rror)')"
   echo "$out"
   grep -q '^done' <<<"$out" || { echo "FAIL $h did not finish (hung or stopped)"; bad=1; }
   grep -q '^FAIL' <<<"$out" && bad=1
done
exit $bad
