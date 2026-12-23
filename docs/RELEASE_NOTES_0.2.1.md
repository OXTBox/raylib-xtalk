# raylib-xtalk 0.2.1: the camera starts where it should

A fix release: raylib 6.2 called straight from xTalk, the same 718 calls and 227 examples as 0.2.0.

**Download:** `raylib-xtalk-0.2.1-win64.zip` (Windows 64-bit). Install steps are in its `README.txt`.
**Had 0.2.0 or 0.1.0?** Uninstall it first (Tools > Extension Manager) and start the IDE again. Your scripts need no change.

## Fixed

- **The view no longer swings away when an example starts.** In examples where the mouse looks around, the camera turned by itself: first
  because taking hold of the mouse was read as a movement, then towards wherever the pointer was (the button you clicked in the IDE).
  Examples such as core_3d_camera_free, core_3d_camera_first_person, models_first_person_maze and shaders_raymarching_rendering now start
  looking at their scene. It is fixed in the extension, so your own scripts with `xt3d_DisableCursor`, `xt3d_UpdateCamera` or
  `xt3d_GetMouseDelta` get it too.

Everything else is as in 0.2.0: `docs/RELEASE_NOTES_0.2.0.md` in the repository.

## Licence

raylib-xtalk: GPL-3.0; the source is this repository at tag v0.2.1. raylib: zlib/libpng, (c) Ramon Santamaria and contributors.
msf_gif by Miles Fogle: MIT or public domain. Thank you, raysan5 and the raylib community.
