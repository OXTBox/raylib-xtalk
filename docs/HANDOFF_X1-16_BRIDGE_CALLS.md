# Handoff: the raylib examples, next phase (new bridge calls)

Monday, November 30, 2026, late afternoon. Written by Claude (Opus 5.5) for the next session.
Tube bubble **x1-16** ("the whole raylib Examples folder demonstrated"), now at the top of the Priority Tube.

## Where it stands

- raylib ships **227 examples**. **132 are built** as xTalk scripts in `examples_xt/<category>/`, all on `master`
  (batch 6 merged 29 Nov). The public release **v0.1.0** (OXTBox/raylib-xtalk, 28 Nov) holds 119 of them.
- `examples_xt/ExamplesBrowser.livecodescript` lists all 227 and runs a built one in xt3d or in the Python engine.
  Open it with `examples_xt/ExamplesBrowser_Launcher.livecode` (the owner's launcher pattern).
- The plan, the per-example table and the "what unlocks the most" list:
  `reference/raylib_examples/PLAN_OUR_EXAMPLES.md`. Regenerate the counts with `tools/raylib_examples_survey.py`.
- Every built example passes `tools/check_examples_xt.py` (compile, call check, stand-in run) and was run hidden in the
  Python engine with pictures looked at (`xtalk_py/tools/run_example_xt.py NAME`, or `--all`).

**TWO ENGINES** (put this in every brief): the pure-xTalk Vibecode3D engine (XT) and the xt3d raylib bridge (xRay).
These examples belong to xRay, and the Python runtime (`xtalk_py/xtalk/xt3d/helpers.py`) must answer every
xt3d call the examples use, so a new bridge call means **two** edits: the C bridge here and the Python helper there.

## What is left: 95 examples

1. **11 that need no new bridge call, but need the owner or a real screen** (do these WITH him, no rebuild):
   core_input_gamepad (his gamepad), core_input_multitouch, core_input_gestures, core_input_gestures_testbed
   (touch / a shown window), core_highdpi_testbed, core_highdpi_demo, core_monitor_detector (his monitors),
   core_keyboard_testbed, core_window_flags (a shown window), core_custom_frame_control (needs a special raylib
   build: probably stays "not possible"), textures_clipboard_image (an image on his clipboard).
2. **84 that need something the bridge does not have yet.** Rounds below, cheapest first.

## The rounds (each round = ONE rebuild on his side)

Counts are examples that become doable, added up, from the plan's table (28 Nov night):

| round | add to the bridge | examples unlocked (running total) |
|---|---|---|
| 1 | `xt3d_ShaderSetLocation shader, locIndex, location` (sets `shader.locs[]`); `xt3d_FontInfo(font)` -> baseSize,glyphCount,padding; `xt3d_SetShaderValueV shader, loc, type, numberList` (uniform arrays) | 6, 12, **14** |
| 2 | rlgl immediate mode, about 14 flat wrappers: rlBegin/rlEnd, rlVertex2f/3f, rlTexCoord2f, rlColor4ub, rlNormal3f, rlSetTexture, rlPushMatrix/rlPopMatrix, rlTranslatef/Rotatef/Scalef | about 23 |
| 3 | the rest of rlgl (framebuffers, depth textures) | **33** |
| 4 | `LoadFontEx` with codepoints as a text list + glyph recs | 39 |
| 5 | image pixels in and out (`LoadImageColors`, `UpdateTexture`, like `RenderTextureToImageData`) | 46 |
| 6 | mesh vertex arrays read/write | 51 |
| 7 | dropped files as lines | 56 |
| later | skeleton poses, audio streams (callbacks cannot reach xTalk), VR, automation events, splines | the rest, one by one |

**Start with round 1.** Ask the owner first: new bridge calls change the extension and need his rebuild
(his rule; nothing of this round is built yet). Default if he says "go": round 1 exactly as in the table.

## How to add a call (from this repo's CLAUDE.md; read it, the rules there each cost a crash)

1. The C helper in `xt3d_shim.c`. Text results go through `xt_set()`, never a returned C string. Start every helper
   that touches render state with `if (!IsWindowReady()) return ...;`.
2. Its entry in the `EXTRA` list in `gen_xt3d.py` (name, return code, parameters, description); then
   `python3 gen_xt3d.py <raylib.h>` writes `xt3d_generated.inc`, `xt3d.lcb`, the manifest. Never edit those three by hand.
3. Check what can be checked from here: `gcc -std=c99 -Wall -Wextra -fsyntax-only xt3d_shim.c` (with raylib.h + rlgl.h
   copied beside it from `/mnt/c/xt3d/raylib-6.2_win64_msvc16/include/`). Say plainly that Windows did not build it yet.
4. The same call in the Python engine: `xtalk_py/xtalk/xt3d/helpers.py` (Python raylib 6.2 has the C functions).
5. Write the examples the round unlocks: own part + `tools/make_example_xt.py PART`; then `tools/check_examples_xt.py`
   and the hidden Python run with pictures, each picture looked at against what the C example draws.
6. Mark the rows `built` in the plan table and update its counts; update `examples_xt/README.md`.
7. Branch per round in this repo (e.g. `bridge-calls-1`); merge only on his word, push only when he says push.

## His steps for each round (Windows; plain words in the request)

1. Quit OXT-Beyond (a running copy keeps the old DLL: the copy silently fails).
2. Double-click `build.bat`. It builds xt3d.dll and puts it with `xt3d.lcb` in `C:\xt3d\extension`.
3. In OXT-Beyond: Tools > Extension Builder > open `C:\xt3d\extension\xt3d.lcb` > Test (or Install).
   A new `.lcb` with an old DLL says "Unable to bind foreign handler": then step 2 did not finish.
4. Open the Examples browser and run the new examples. Report anything that looks different from raylib's picture.

Optional, new since 30 Nov: an **ExamplesBrowser.exe** with no IDE. Copy the built `Script_Launcher.exe` (LIB_DEV) into
`examples_xt`, rename it `ExamplesBrowser.exe`. xt3d needs nothing packed: every example loads it at run time
from `C:\xt3d\extension` (`xtExLoadXt3d`). Not tried yet.

## Traps already met (more in memory and the plan's batch notes)

- Variable names that spell keywords: `tExt` (text), `pI` (pi), `tO` (to); and `sb`, `btn`, `fld` are refused as names.
- `repeat with ... step` runs one step past its end; `item 1 of v ^ 2` is `(item 1 of v) ^ 2`.
- `SetShaderValueFloats` needs all 4 numbers. Cap `GetCharPressed` loops (the stand-in never answers 0).
- raylib text is UTF-8: non-ASCII through `textEncode(x, "UTF-8")`.
- raylib's own pictures, models and sounds are never committed (their licences vary): examples find them via
  `xtExResource` in `examples_xt/raylib_examples` or the raylib folder in LIB_BIN.

## Later, his word only

A **v0.2.0** release once a round or two have landed and he has run them (`tools/make_release.py`,
`docs/RELEASE_PREP.md`). Public text: xTalk / OXT-Beyond wording.
