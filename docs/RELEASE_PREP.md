# raylib-xtalk (xt3d) public release: what the raylib custom asks, and where we stand

**0.2.1 PUBLISHED 22 Dec 2026** (owner: "it plays right, merge, push and publish 0.2.1"),
https://github.com/OXTBox/raylib-xtalk/releases/tag/v0.2.1: the camera no longer swings away at the start (LIB_SYSTEM ISSUES 0091).
Made as 0.2.0 below, in `C:\xt3d\release021`. Checked from the zip: 227 examples run in the Python engine; LiveCode 9.6.3 (standalone, hidden)
loads the package, camera stays on its target; `tests/mouse_start_dll.py` ALL OK (0.2.0's DLL fails 5); lcrun ok.
The owner played it in LiveCode. Not tried by him in OXT-Beyond.

**0.2.0 PUBLISHED 22 Dec 2026** (owner: "extension works in livecode and OXT-Beyond ... merge, push everything, publish"):
https://github.com/OXTBox/raylib-xtalk/releases/tag/v0.2.0. How to make it, no IDE needed:
1. `XT3D_WORK=C:\xt3d\release02` + build.bat (its own folder, so the installed 0.1.0 stays); 2. `tools/make_lce.py /mnt/c/xt3d/release02`
(the Package button's work; checked against the owner's own package); 3. `tools/make_release.py /mnt/c/xt3d/release02` -> `dist/`.
Checked from the unzipped zip: 227 examples compile and run in the Python engine; LiveCode 9.6.3 (a standalone, hidden window) loads
the packaged extension, says `xt3d 0.2.0 / raylib 6.2`, draws, closes, unloads. The owner installed it in LiveCode and OXT-Beyond.
Not checked: a PC that never had xt3d. The launcher in the zip is `release/`'s clean copy (the working one holds a build folder).
Text: `docs/RELEASE_NOTES_0.2.0.md`.

**PUBLISHED 28 Nov 2026** (owner: "Everything works! ... push, rename ... publish the release as a zip"):
https://github.com/OXTBox/raylib-xtalk/releases/tag/v0.1.0. raylib-examples merged into master (fast-forward),
pushed; repository renamed OXTBox/xt3D_Raylib_Livecode_Bridge -> OXTBox/raylib-xtalk (old address redirects);
default branch culling-settings -> master (so the page shows the new README); tag v0.1.0; the zip's download
checked byte for byte. "LiveCode 9" stays in the READMEs (his word: people must know where it applies).
BINDINGS.md: pull request https://github.com/raysan5/raylib/pull/6456 (his word, 28 Nov; fork Ifelsethendo/raylib, branch add-raylib-xtalk, one row after Wren). Discord and awesome-raylib: skipped (his word).
This folder keeps its local name xt3D_Raylib_Livecode_Bridge (many paths point at it).

## Owner's answers (28 Nov 2026)

- Name: **raylib-xtalk** (his word, after first saying keep xt3d: "rebrand ... consistent with everyone else").
  Name only: the handlers stay `xt3d_DrawCube`, nothing breaks. The repository rename on GitHub waits for his OK.
- Licence: stays GPL-3.0.
- Prepare a release on GitHub. He has seen almost all the examples: "everything that I saw runs exactly as expected".

## Prepared 28 Nov (branch raylib-examples; nothing sent anywhere)

- `tools/make_release.py` builds `dist/raylib-xtalk-0.1.0-win64.zip` (160 files, 1.8 MB) from a fixed list:
  the .lce + lcb + DLL, 119 examples + hello_raylib_readme + browser, shader resources, the plan the browser
  reads, the manifest, README.txt (`docs/RELEASE_README.txt`), GPL + raylib zlib licences.
  It stops if the .lce's DLL is not C:\xt3d\xt3d.dll (the DLL the examples ran on; the three .lce files in the
  repository are older and none holds it; `C:\xt3d\extension\org.xtalk.xtbridge.0.1.0.lce` of 15 Nov does), if an
  example calls a handler the .lcb lacks, or if a packaged file names the owner's machine.
  Packaged copies lose "FOR OWNER | " and point at README.txt instead of C:\xt3d; the repository files are unchanged.
- Checked: all 121 packaged scripts compile in LiveCode 9.6.3; all 536 bound functions are in the DLL.
- Examples now also look for raylib's files in `examples_xt/raylib_examples/` (a hidden run loads the logo from there).
- README front page: raylib-xtalk, raylib 6.2 line, install, the core_basic_window snippet (compiled, run hidden)
  and its picture (`docs/screenshots/core_basic_window.png`, drawn by the Python engine from the same script), examples,
  what is wrapped (raymath/rlgl/raygui not), origin. Build steps renumbered 1-4.
- Release text: `docs/RELEASE_NOTES_0.1.0.md`.
- The DLL needs VCRUNTIME140.dll (the Visual C++ runtime): said in README.txt.

## NOT checked yet (his test on V:, ~10 minutes)

The zip is at V:\Users\Public\Desktop\raylib-xtalk-0.1.0-win64.zip.
0. Close the IDE. Restart it WITHOUT loading C:\xt3d\extension\xt3d.lcb in the Extension Builder, and if
   Tools > Extension Manager already lists an "xtbridge" (packaged 12 or 15 Nov), remove it, so the test proves the zip.
1. Unzip on V:. Tools > Extension Manager > "+" > `extension\org.xtalk.xtbridge.0.1.0.lce`.
2. Message Box: `put xt3d_Version()` -> `xt3d 0.1.0 / raylib 6.2`.
3. Open `examples_xt\hello_raylib_readme.livecodescript` (the README snippet; never run on the real bridge yet:
   the real examples also call xt3d_ClearWindowState 128 "to make sure it shows"; does the window appear?).
4. Open `examples_xt\ExamplesBrowser.livecodescript`, run shapes_bouncing_ball; then textures_logo_raylib: with
   no raylib files it opens a window WITHOUT the logo (no error message; raylib's log says the file is missing).
   Copy raylib's examples folders into `examples_xt\raylib_examples`, run it again: the logo appears.

Checked here since: the DLL writes its log file only when a script asks (xt3d_SetTraceLogFile, only the bench demo
does; a failed open is handled), so a PC without C:\xt3d is fine. The leak check now reads every text file in the
zip, the .lcb and manifest inside the .lce, and the DLL's strings. The zip carries only the plan's 227 rows (the
browser reads nothing else), not our working notes.

## His V: test (28 Nov, afternoon)

- "the install works". Found: GUI edits in a .livecode he saved from the browser vanished on reopen (its stack
  script's openStack deleted every control and built them again). Fixed (fe10ae3): the card is built only when it
  has no field "Head". Zip rebuilt and copied to V: again.

## Extension id renamed (his word, 28 Nov): org.xtalk.raylibxtalk

Done here (d7490d3): generator + xt3d.lcb (library org.xtalk.raylibxtalk, title "raylib-xtalk (xt3d)", author
xAction), copied to C:\xt3d\extension\xt3d.lcb; all scripts accept both ids; xtalk_py answers the new id;
LIB_SFX cacophony demo on branch raylibxtalk-id. The DLL does not change.
His steps (Windows, ~5 minutes):
1. Tools > Extension Manager: uninstall "xtbridge" / "xt3d" if listed (old id; two would clash on every xt3d_ name).
2. Restart the IDE. Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test: `put xt3d_Version()`.
3. In the Extension Builder press Package: it writes org.xtalk.raylibxtalk.0.1.0.lce into C:\xt3d\extension.
DONE 28 Nov 16:29 (he packaged it). Zip built from it (sha256 01d6abdc..., 161 files; .lce = this lcb + C:\xt3d\xt3d.dll;
121 scripts compile) and put on V:\Users\Public\Desktop. Was: then I run tools/make_release.py (it checks the new .lce holds this lcb and C:\xt3d\xt3d.dll) and put the zip on V:.

## Questions for him

- README.md and README.txt name "LiveCode 9" (as an IDE that loads the extension) and "Built and tested with
  LiveCode 9.6.3" (in "Where it came from"). Keep, or say only OpenXTalk / OXT-Beyond?

## Waits for his word (outward-facing)

merge raylib-examples to main -> push -> rename the GitHub repository to raylib-xtalk (GitHub keeps the old
address working) -> tag v0.1.0 -> publish the release with the zip -> later, raylib's BINDINGS.md / Discord / awesome-raylib.


Source: the owner's note `RayLib_Public_Bindings_Release_Prep_From_Gemini.txt` (28 Nov 2026, now in
LIB_LLMOUT/Read/xt3d). Checked against this repository on 28 Nov 2026 (branch raylib-examples).
The repository is already public (github.com/OXTBox/xt3D_Raylib_Livecode_Bridge). Nothing below has
been sent anywhere. Listing it with raylib (step 6) is outward-facing and waits for the owner.

## The custom, row by row

| # | What raylib binding authors do | xt3d today | Gap |
|---|---|---|---|
| 1 | Name `raylib-<lang>` or a blend (`pyray`, `RayForth`) | `xt3d`, repo `xt3D_Raylib_Livecode_Bridge` | decided: raylib-xtalk |
| 2a | Binding code in `src/` or at the root | at the root: `xt3d.lcb`, `xt3d_shim.c`, `gen_xt3d.py` | none |
| 2b | `examples/` with core_basic_window, bouncing ball, bunnymark | `examples_xt/`: 119 of raylib's 227, all three included, plus a browser | none (the best thing we have) |
| 2c | raylib bundled: submodule or prebuilt binaries | raylib 6.2 headers+lib for MSVC committed; `extension/org.xtalk.xt3d.0.1.0.lce` and `xt3d.dll` committed | Windows 64-bit only; no macOS/Linux build |
| 3a | Version badge at the top ("Targets raylib 5.5") | "raylib 6.2" sits in the 5th paragraph | small README edit |
| 3b | One-command install | none: install = Extension Builder > open xt3d.lcb > Test, or the .lce | a release zip + 3 steps; prepared: release zip |
| 3c | core_basic_window code right under install | missing from the README (the example exists: `examples_xt/core/core_basic_window.livecodescript`) | README edit |
| 3d | Screenshot of that window near the top | none | needs a picture: **Decision D** |
| 4 | Say 1:1 or idiomatic | 1:1 (`xt3d_DrawCube` = `DrawCube`), already explained in "Calling conventions" | move one line up top |
| 5a | Zero-setup binaries | the .lce is committed, but no GitHub Release with a download | prepared: release zip |
| 5b | Say if raymath / rlgl / raygui are in | not said. Checked in the manifest: 493 of raylib.h's 619 functions wrapped + 43 helpers; raymath, rlgl and raygui are NOT wrapped (the examples do the raymath sums in xTalk, e.g. MatrixRotateXYZ, reasings) | README line: "raylib.h only; raymath/rlgl/raygui not included" |
| 6 | BINDINGS.md pull request to raysan5/raylib, Discord #bindings-and-ports, awesome-raylib | not done | owner's accounts, owner's word |

## Decisions for the owner

- **A. Name.** Keep `xt3d` (it is already in every handler name and in iGame3D XT / xRay), and give the
  README a subtitle like "xt3d: raylib for xTalk". The repository could be renamed `raylib-xtalk` (GitHub keeps
  the old address working). Suggested: keep xt3d, add the subtitle, rename the repository only if he likes it.
- **B. Licence.** The custom is zlib (raylib's own) so games can be sold without licence trouble. Our rule is
  GPL-3.0 for xTalk work, and xt3d is GPL-3.0 now. A game built with the free (Community) edition is GPL anyway, so
  GPL costs those users nothing; it would only matter to someone using a commercial xTalk engine. Options: stay
  GPL-3.0 (our rule) / zlib for the whole bridge / zlib for the DLL + .lcb, GPL for the rest. Owner's call; no
  change made.
- **C. Download.** A GitHub Release "xt3d 0.1.0 for raylib 6.2 (Windows 64-bit)" with the .lce, the examples
  folder and a 3-step "how to load it". Publishing a release is outward-facing: his word first.
- **D. Screenshot.** The rule is no screen grabs by me. Two clean ways: he takes one of core_basic_window, or
  the Python engine draws the same example hidden (`xtalk_py/tools/run_example_xt.py core_basic_window`, same
  script, raylib draws it) and that picture goes in. Suggested: the hidden picture now, his own later.

## Public wording (from the public-framing rule)

README headlines are public pages: they should say xTalk (the HyperCard family). Today the README says
"LiveCode Script" in its first line and "Tested with LiveCode Community 9.6.3" in its 4th, and the "Family"
section points at `~/projects/...` folders that a stranger does not have. LiveCode history may stay further
down as origin. To do in the README pass, with his look.

## Small things found (fixed on this branch)

- `extension/xt3d.lcb:Zone.Identifier` (a Windows download marker) was committed before .gitignore covered it:
  taken out of git.

Noticed, not fixed: the Build steps are numbered 1, 2, 4, 5 (no 3).

## Suggested order once he answers

1. README pass: subtitle + badge line, the core_basic_window snippet and picture, 1:1 line, raymath/rlgl/raygui
   line, xTalk wording, the Family section in public terms.
2. Release zip (C) after his first LiveCode look at the examples (still waiting: the browser and a few examples
   in xt3d on Windows, see xtalk_py/docs/HANDOFF_2026-11-28.md).
3. Listing (step 6) from his accounts, if he wants it.
