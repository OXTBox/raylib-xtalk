# xt3d public release: what the raylib custom asks, and where we stand

Source: the owner's note `RayLib_Public_Bindings_Release_Prep_From_Gemini.txt` (28 Nov 2026, now in
LIB_LLMOUT/Read/xt3d). Checked against this repository on 28 Nov 2026 (branch raylib-examples).
The repository is already public (github.com/OXTBox/xt3D_Raylib_Livecode_Bridge). Nothing below has
been sent anywhere. Listing it with raylib (step 6) is outward-facing and waits for the owner.

## The custom, row by row

| # | What raylib binding authors do | xt3d today | Gap |
|---|---|---|---|
| 1 | Name `raylib-<lang>` or a blend (`pyray`, `RayForth`) | `xt3d`, repo `xt3D_Raylib_Livecode_Bridge` | **Decision A** |
| 2a | Binding code in `src/` or at the root | at the root: `xt3d.lcb`, `xt3d_shim.c`, `gen_xt3d.py` | none |
| 2b | `examples/` with core_basic_window, bouncing ball, bunnymark | `examples_xt/`: 119 of raylib's 227, all three included, plus a browser | none (the best thing we have) |
| 2c | raylib bundled: submodule or prebuilt binaries | raylib 6.2 headers+lib for MSVC committed; `extension/org.xtalk.xt3d.0.1.0.lce` and `xt3d.dll` committed | Windows 64-bit only; no macOS/Linux build |
| 3a | Version badge at the top ("Targets raylib 5.5") | "raylib 6.2" sits in the 5th paragraph | small README edit |
| 3b | One-command install | none: install = Extension Builder > open xt3d.lcb > Test, or the .lce | a release zip + 3 steps; **Decision C** |
| 3c | core_basic_window code right under install | missing from the README (the example exists: `examples_xt/core/core_basic_window.livecodescript`) | README edit |
| 3d | Screenshot of that window near the top | none | needs a picture: **Decision D** |
| 4 | Say 1:1 or idiomatic | 1:1 (`xt3d_DrawCube` = `DrawCube`), already explained in "Calling conventions" | move one line up top |
| 5a | Zero-setup binaries | the .lce is committed, but no GitHub Release with a download | **Decision C** |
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
