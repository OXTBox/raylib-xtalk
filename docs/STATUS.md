# Status

Last updated 22 December 2026 (raylib 6.2, bridge 0.2.1; Windows 64-bit).

**In one line:** all of raylib's 227 official examples and 65 of our 67 games run through the bridge. The four crash and
freeze fixes of 22 December are in the downloads since 0.2.0. 0.2.1 also stops the camera from swinging away when an example takes the mouse.

## What "works" means here

Each line below says how it is known. From strongest to weakest:

| Mark | Meaning |
|---|---|
| **owner** | the owner played or ran it in a real window on Windows |
| **window** | a script ran it in the real window (IDE engine + xt3d.dll + raylib); pictures were looked at |
| **dll** | a test called the real xt3d.dll from the extension's own language, no IDE (`tests/lcrun/run.sh`) |
| **python** | the same xTalk script ran in our Python engine, which has its own raylib: proves the script, **not** xt3d.dll |

## The bridge

| What | How it is known |
|---|---|
| 564 of the 692 functions in `raylib.h` and the wrapped part of `rlgl.h`, plus 154 helpers (718 exports) | counted by `gen_xt3d.py`; `xt3d_raylib_manifest.json` gives the reason for each of the 128 left out |
| `build.bat` finds Visual Studio 2022, compiles, installs | owner (22 Dec) |
| The 0.2.0 download installs through the Extension Manager, in LiveCode 9 and in OXT-Beyond | owner (22 Dec) |
| 0.2.1: the camera stays on its scene when an example takes the mouse, and then follows the mouse | owner in LiveCode (22 Dec), `tests/mouse_start_dll.py` |
| Loads in the Extension Builder; numbers, booleans, text and bytes cross both ways | owner |
| raylib's own window beside the IDE; closing and opening it again | owner |
| Drawing hidden and copying each frame into an image on a card, controls on top | owner (the test bench), window (the games bench) |
| Calls before a window is open do nothing instead of crashing (362 of the 564 wrappers are guarded) | window: the bench's checks |
| Models OBJ, GLB, glTF, IQM, M3D, VOX; skinned animation; picking with the mouse | owner (examples), window |
| Textures, shaders, fonts, 2D shapes, sound, music and audio streams | owner (examples) |
| rlgl drawing, framebuffers, mesh and pixel data, skeleton poses, automation events, VR stereo, compute shaders | owner (examples, 30 Nov to 2 Dec); dll |
| The Python engine answers as the DLL does | 383 measured answers compared, all the same (2 Dec) |

## raylib's examples: 227 of 227 in xTalk

- Every one compiles, uses only calls the bridge has, and runs against stand-in calls (`tools/check_examples_xt.py`, 22 Dec: 227 of 227).
- Every one runs 40 frames in the Python engine with no script error, **with and without** raylib's own pictures, models and
  fonts beside it (22 Dec). Those files are not ours to ship: without them an example shows less, but does not stop.
- The owner ran them round by round in the real window (30 Nov to 2 Dec): "everything I could test worked". What needs hardware he
  may not have (touch, several monitors) is only known from python.

## Our games in the bench: 65 of 67

- **window**, 22 Dec: each of the 67 played by a script for about 10 seconds. 64 with no error; DotMazeLean was interrupted once
  and then ran three times. Speeds 12 to 31 frames a second. The list: `docs/XRAY_WINDOW_RUN.md`.
- The two that stop (Simple_Test2, demo) stop the same way in every engine: their own script uses a button that is gone.
  They stay as they are, on the owner's word.
- **owner**, 22 Dec: three games, "as expected". The softer menu glow made after that he has not seen yet.

## Fixed 22 December

Each was seen to fail with the DLL of 2 December and to pass with the one the owner built on the 22nd (dll).

| Ticket | Before | Now |
|---|---|---|
| 0038 | `xt3d_GetFontDefault()` made a new handle at every call (a call a frame filled the table), and `xt3d_UnloadFont` broke the handle | one handle, always the same; it also works after the window is closed and opened again |
| 0041 | `xt3d_WaitTime` with no window open never came back: the IDE froze | it returns at once |
| 0084 | text drawn into a picture crashed the IDE when the font's file was missing | raylib's default font is used, as raylib does on the screen |
| 0084 | text of size 0, or so small that it came out 0 pixels wide, crashed as a picture too | nothing is drawn; `xt3d_ImageText...` answers 0 |

Fixed in the examples (no rebuild needed): textured curve (ticket 0042), billboard, decals, textured cube, unicode ranges and
image text stopped or crashed when raylib's pictures were missing.

## Known limits

- **Windows 64-bit only.** Nothing has been built for macOS or Linux.
- One raylib window at a time.
- After `xt3d_CloseWindow`, textures, models and fonts you loaded are gone from the graphics card: load them again.
- raylib's text answers come back a byte at a time, one character a byte: use `textDecode(x, "UTF-8")` for anything beyond ASCII.
- raylib does not check everything it is given. The calls above are guarded; other wrong values can still crash the IDE.
- Not wrapped: calls that need callbacks, raw pointers or a changing number of arguments; raylib's text utilities (xTalk has its own); raymath; raygui.
- Two borrowed handles are still new at every call, so ask once and keep them: `xt3d_FontGetTexture`, `xt3d_RenderTextureGetTexture`.
- With the window hidden, raylib's own clock for frames and its mouse are idle: take both from xTalk.
- raylib's default shader has no light. The lighting examples (`shaders_basic_lighting`) show how to add it.
- Models exported by the old iGame3D have their triangles the other way round: they look inside out with culling on.

## Not known yet

- `xt3d_SetWireMode` and `xt3d_SetLineWidth`: called without error, the look never confirmed by a person.
- Some Khronos sample models showed only half of themselves in November; not looked at again.
- Whether it installs on a PC that never had xt3d on it (tg-10).
