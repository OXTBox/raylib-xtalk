<!-- Draft body for the GitHub release "raylib-xtalk 0.1.0" (tag v0.1.0). Not published: waits for the owner's word. -->

# raylib-xtalk 0.1.0: raylib for xTalk

The first release of **raylib-xtalk** (xt3d): raylib 6.2 called straight from xTalk, the HyperCard family of
languages. Every raylib function keeps its name with an `xt3d_` prefix (`DrawCube` is `xt3d_DrawCube`), so
raylib's docs, cheatsheet and examples read straight across.

**Download:** `raylib-xtalk-0.1.0-win64.zip` (Windows 64-bit)

## What's inside

- **The extension**: `extension/org.xtalk.raylibxtalk.0.1.0.lce` (install once with Tools > Extension Manager),
  plus `xt3d.lcb` + `xt3d.dll` for the Extension Builder.
- **119 of raylib's official examples in xTalk**: core, shapes, text, textures, models, shaders (all 12
  post-processing looks, raymarching, Julia/Mandelbrot, GPU skinning) and audio, with an **Examples browser**
  listing all 227.
- **xt3d_raylib_manifest.json**: every function, its parameters, and why any is left out.

## Coverage

493 of the 619 functions in `raylib.h` + 43 helpers. Not included: raymath, rlgl, raygui, and functions that need
raw pointers, callbacks or variable arguments.

## Good to know

- Windows 64-bit only for now. Needs the Microsoft Visual C++ Redistributable (x64).
- Examples that load raylib's pictures, models and sounds need raylib's own `examples` folder copied into
  `examples_xt/raylib_examples` (their licences vary, so they are not bundled). Shader files are included.
- The examples were written against raylib's current examples (6.5-dev); the bridge itself is raylib 6.2.
- One raylib window at a time.

## Licence

raylib-xtalk: GPL-3.0. raylib: zlib/libpng, (c) Ramon Santamaria and contributors. Thank you, raysan5 and the
raylib community.
