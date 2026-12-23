# raylib-xtalk 0.2.0: all 227 raylib examples in xTalk

raylib 6.2 called straight from xTalk, the HyperCard family of languages. Every raylib function keeps its name with an `xt3d_`
prefix (`DrawCube` is `xt3d_DrawCube`), so raylib's docs, cheatsheet and examples read straight across. Early access: please say what breaks.

**Download:** `raylib-xtalk-0.2.0-win64.zip` (Windows 64-bit). Install steps are in its `README.txt`.
**Had 0.1.0?** Uninstall it first (Tools > Extension Manager) and start the IDE again. Your scripts need no change.

## New since 0.1.0

- **All 227 of raylib's official examples in xTalk** (0.1.0 had 119), in one Examples browser.
- **718 calls** (0.1.0 had 536):
  - 73 of rlgl's: drawing vertex by vertex, matrices, framebuffers, depth textures, vertex arrays, compute shaders
  - pixels, mesh points and number lists in and out; fonts with the characters you choose
  - skeletons and animation blending, drawing one mesh many times, shader values as lists
  - audio streams, looping music, files dropped on the window, recorded input, stereo (VR) views, saving a GIF

## Fixed

- Text drawn into a picture closed the whole IDE when the font's file was missing, the text was empty, or its size was 0.
- `xt3d_WaitTime` with no window open froze the IDE.
- `xt3d_GetFontDefault()` made a new handle at every call. It is now always the same one, also after the window was closed and opened.
- Examples no longer stop when raylib's own pictures, models or fonts are not there.

## Good to know

- Windows 64-bit only. Needs the Microsoft Visual C++ Redistributable (x64), which most PCs have.
- 78 examples load raylib's own pictures, models, sounds or fonts. Those are not in the zip (their licences vary): copy raylib's
  `examples` folders into `examples_xt/raylib_examples`. Without them these examples run, but show less.
- One raylib window at a time.
- Compute shaders need a graphics card with OpenGL 4.3.
- Not included: raymath, raygui, and functions that need raw pointers, callbacks or variable arguments. `xt3d_raylib_manifest.json`
  lists every function and why any is left out. What is proven, and how: `docs/STATUS.md` in the repository.

## Licence

raylib-xtalk: GPL-3.0; the source is this repository at tag v0.2.0. raylib: zlib/libpng, (c) Ramon Santamaria and contributors.
msf_gif by Miles Fogle: MIT or public domain. Thank you, raysan5 and the raylib community.
