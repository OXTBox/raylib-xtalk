# raylib-xtalk

Call the [raylib](https://www.raylib.com) graphics library straight from xTalk, the HyperCard family of languages: windows, 2D, 3D, shaders and sound, with raylib's own function names.

<!-- PICTURE SLOT: the Examples browser beside one 3D example running in its raylib window -->

**You need:** Windows 64-bit; a 64-bit xTalk IDE that loads extensions, such as OXT-Beyond; the [Microsoft Visual C++ Redistributable (x64)](https://aka.ms/vs/17/release/vc_redist.x64.exe), which most PCs already have. No other OXTBox repo.

**Start it:**
1. Download `raylib-xtalk-0.2.1-win64.zip` from [Releases](https://github.com/OXTBox/raylib-xtalk/releases) and unzip it on a local drive. (Had an older version? Uninstall it in the Extension Manager and restart the IDE first.)
2. In the IDE: Tools > Extension Manager > "+" > choose `extension/org.xtalk.raylibxtalk.0.2.1.lce`. Then type `put xt3d_Version()` in the Message Box: it answers `xt3d 0.2.1 / raylib 6.2`.
3. Open `examples_xt/ExamplesBrowser_Launcher.livecode`, pick one of the 227 examples and press **Run in xt3d**. Esc ends it.

**Ask or report:** [Issues](https://github.com/OXTBox/raylib-xtalk/issues) for bugs, [Discussions](https://github.com/orgs/OXTBox/discussions) for questions.

---

## More about this project

**raylib for xTalk**, the HyperCard family of languages: your scripts call [raylib](https://www.raylib.com) directly.

**Targets raylib 6.2** · Windows 64-bit · 1:1 with raylib's C API (`DrawCube` is `xt3d_DrawCube`) · GPL-3.0 (raylib itself: zlib)

![raylib core_basic_window, written in xTalk](docs/screenshots/core_basic_window.png)

## Install

Download `raylib-xtalk-<version>-win64.zip` from [Releases](../../releases), unzip it on a local drive, then
Tools > Extension Manager > "+" > `extension/org.xtalk.raylibxtalk.<version>.lce`. Check in the Message Box:
`put xt3d_Version()` answers `xt3d 0.2.1 / raylib 6.2`. Needs an xTalk IDE that loads LiveCode Builder
extensions (OpenXTalk, OXT-Beyond, LiveCode 9), 64-bit, and the Microsoft Visual C++ Redistributable (x64).
To build it yourself, see [Build (Windows)](#build-windows).

## Quick start (`core_basic_window`)

```
on openStack
   xt3d_InitWindow 800, 450, "raylib [core] example - basic window"
   send "frame" to me in 16 milliseconds
end openStack

on frame
   if xt3d_WindowShouldClose() then
      xt3d_CloseWindow
      exit frame
   end if
   xt3d_BeginDrawing
   xt3d_ClearBackground 245, 245, 245, 255   -- RAYWHITE
   xt3d_DrawText "Congrats! You created your first window!", 190, 200, 20, 200, 200, 200, 255   -- LIGHTGRAY
   xt3d_EndDrawing
   send "frame" to me in 16 milliseconds
end frame
```

(`examples_xt/hello_raylib_readme.livecodescript`. A timer drives the frames, so the IDE stays free between them.)

## Examples

`examples_xt/` holds **all 227 of raylib's official examples** rewritten in xTalk (same window, keys and drawing),
including the shader, model, texture and audio ones. Open `examples_xt/ExamplesBrowser_Launcher.livecode`, which opens the browser (`examples_xt/ExamplesBrowser.livecodescript`): one list,
with what each example shows and its keys, and one button to run. Examples that
load raylib's pictures, models or sounds find them in `examples_xt/raylib_examples/` (copy raylib's own `examples`
folders there: those files are raylib's, under their own licences, so they are not in this repository).

## What is wrapped

491 of the 619 functions in `raylib.h` and 73 of `rlgl.h`, plus 154 helpers for what raylib does through pointers and
arrays. Not wrapped: functions that need raw pointers, callbacks or variable arguments, and raylib's string utilities.
**raymath and raygui are not included** (the examples do raymath's sums in xTalk). `xt3d_raylib_manifest.json` lists every function, its parameters,
and the reason for each one left out.

## Where it came from

xt3d grew out of iGame3D, a 2007 Revolution/LiveCode 3D engine and editor. The `ig3d_` external commands of that
project are the ancestor of the `xt3d_` handlers here; the goal now is a thin, modern bridge that the xTalk
community and their AI agents can build on, not a rebuild of the old editor. The game logic stays in xTalk; raylib
draws either in its own window or into an image inside a stack, where ordinary controls can sit on top of it.

Built and tested with LiveCode 9.6.3 (64-bit, Windows) and raylib 6.2.

Sibling projects (github.com/OXTBox): LIB_MCP (drive the IDE from tools and AI models), LIB_XTJSON (stacks <-> JSON),
LIB_BIT (1-bit grids), LIB_TRACE (outline tracing, grid to 3D map), Vibecode3D (a vector 3D engine) and xtalk_py
(a Python runtime for xTalk, which runs these same examples unchanged).

## How it fits together

```
LiveCode Script  ──calls──▶  xt3d.lcb  ──binds to──▶  xt3d.dll  ──statically links──▶  raylib
 (your stacks)               LiveCode Builder          xt3d_shim.c +
                             library                   xt3d_generated.inc
```

- `gen_xt3d.py` reads `raylib.h` and writes `xt3d_generated.inc`, `xt3d.lcb` and `xt3d_raylib_manifest.json`. Those three are generated; change the generator, not the output.
- `xt3d_shim.c` is hand-written: handle tables, the text-result buffer, helpers for things raylib exposes only through struct fields or pointers, and the conversion of a rendered frame into LiveCode `imageData`.

## Layout

| Path | What it is |
| --- | --- |
| `gen_xt3d.py` | Generator. `python3 gen_xt3d.py path/to/raylib.h` |
| `xt3d_shim.c` | Hand-written C side of the bridge |
| `msf_gif.h` | msf_gif 2.2 by Miles Fogle (MIT or public domain): the GIF writer behind `xt3d_GifBegin/Frame/End`, compiled into the shim |
| `xt3d_generated.inc` | Generated: one flat C wrapper per wrapped function (564) |
| `xt3d.lcb` | Generated: LiveCode Builder library, one public `xt3d_` handler per wrapper and helper |
| `xt3d_raylib_manifest.json` | Generated: every raylib function with its `xt3d_` name, parameters, return shape and description, the reason for each skipped one, plus raylib's enums and colours |
| `build.bat` | Windows build and install into the extension folder |
| `testbench/xt3d_testbench.livecodescript` | Test bench: a script-only stack (File > Open Stack) with model browser, orbit camera, render switches, animation controls and a "Run checks" self-test |
| (sibling) `~/projects/LIB_MCP` | Optional. Dev server, compile checks, error log, MCP server: lets Claude Code or a local model drive LiveCode. The bench starts it when present. |
| `mcp/xt3d_tools.py` | xt3d tool pack for LIB_MCP's MCP server: handler search, load models, bench checks |
| `demos/xt3d_view_demo.livecodescript` | Model viewer rendered into a LiveCode image |
| `demos/xt3d_window_demo.livecodescript` | Same scene in raylib's own window |
| `examples_xt/` | Our xTalk versions of the official raylib examples (plan: `reference/raylib_examples/PLAN_OUR_EXAMPLES.md`; check: `tools/check_examples_xt.py`) |
| `demos/xt3d_diagnostic.livecodescript` | Step-by-step self-test that logs before each call |
| `tools/make_skinned_test.py` | Blender script that builds `test_models/skinned_bend.glb`, a small skinned, animated test model |
| `tools/fbx_to_glb.py` | Blender script: rigged FBX (e.g. Mixamo) to a GLB raylib can animate, with the armature transform baked in |
| `test_models/` | Test assets |
| `3DModels/` | Sample models by format, for import testing |
| `reference/ig3d_2007_api_manifest.json` | The 176 original iGame3D external handlers, for reference |
| `docs/STATUS.md` | What is proven, known issues, next steps |
| `CLAUDE.md` | Working notes for Claude Code in this repository |

## Calling conventions

- Handler names are raylib's with an `xt3d_` prefix: `DrawCube` is `xt3d_DrawCube`.
- Vectors, rectangles and matrices are spread into separate numbers. Colours are four integers 0-255.
- Images, textures, render textures, models, meshes, materials, shaders, fonts, sounds, music and cameras are positive integer handles; 0 means invalid. `xt3d_Unload...` releases the handle.
- Functions that return a struct return a comma-separated string: `xt3d_GetMousePosition()` gives `12.5,-3`.
- Cameras are created with `xt3d_CameraCreate` and passed by handle.
- 128 functions are not wrapped as they are (37 of them have a helper instead): those needing raw pointers, arrays, callbacks or variable arguments, and raylib's string utilities. The manifest lists each with the reason.

## Build (Windows)

Requirements: Visual Studio 2022 with "Desktop development with C++", and a prebuilt raylib for MSVC (for example `raylib-6.2_win64_msvc16`) unpacked at `C:\xt3d\raylib-6.2_win64_msvc16`.

1. Close LiveCode.
2. Double-click `build.bat` (this folder's copy, or one placed in `C:\xt3d`). It finds Visual Studio by itself, copies the sources to `C:\xt3d` (from the WSL project folder when run from `C:\xt3d`), compiles `xt3d.dll`, and installs the DLL and `xt3d.lcb` into `C:\xt3d\extension`. The window stays open so you can read the result.
3. In LiveCode: Tools → Extension Builder → open `C:\xt3d\extension\xt3d.lcb` → Test.
4. In the message box: `put xt3d_Version()` should answer `xt3d 0.2.1 / raylib 6.2`.

Set `XT3D_SRC`, `XT3D_WORK` or `XT3D_RAYLIB` before running `build.bat` to use other folders. The DLL must match LiveCode's bitness (`put the processor`).

The compile command, for reference:

```
cl /nologo /O2 /MD /LD /TC xt3d_shim.c /I <raylib>\include /Fe:xt3d.dll /link <raylib>\lib\raylib.lib opengl32.lib gdi32.lib winmm.lib user32.lib shell32.lib
```

## Running the demos

Paste a demo file into the card script of a new stack, click Apply, and type its start command in the message box.

| Demo | Start | Stop |
| --- | --- | --- |
| View demo | `xt3dStart` (asks for a model file) | `xt3dStop` |
| Window demo | `xt3dWinStart` | `xt3dWinStop` |
| Diagnostic | `xt3dDiag2` | runs once; log in `C:\xt3d\diag_log.txt` |

Stop one demo before starting another.

## Rules that will save you a crash

- Call `xt3d_InitWindow` or `xt3d_InitHidden` before anything that draws or loads GPU resources. Most of raylib crashes if called without a window.
- Make every call from LiveCode's main thread (normal script execution does).
- A handle is only valid until it is unloaded or the window is closed.
- On displays scaled above 100%, set the stack's `scaleFactor` to `1 / the screenPixelScale` and size the view in real pixels, as the view demo does. Otherwise LiveCode stretches the image and edges look rough.

## Licence

GPL-3.0 (see `LICENSE`), because the xTalk work here is built on the GPL-licensed LiveCode Community 9 engine. Copyright (c) 2026 xAction.

The Python files (`.py`) and other material that is not xTalk are also offered under the MIT licence, Copyright (c) 2026 xAction: you may use them under either licence.
