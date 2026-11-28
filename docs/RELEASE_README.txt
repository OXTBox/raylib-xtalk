raylib-xtalk 0.1.0  (xt3d)
==========================

raylib for xTalk, the HyperCard family of languages: your xTalk scripts call raylib
(https://www.raylib.com) directly. Targets raylib 6.2. Windows 64-bit.

Every raylib function keeps its name with an xt3d_ prefix, so raylib's own docs and
examples read straight across:   DrawCube  ->  xt3d_DrawCube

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

(This is examples_xt\hello_raylib_readme.livecodescript. A timer drives the frames, so the IDE
stays free between them.)


INSTALL (once)
--------------
Needs: an xTalk IDE that loads LiveCode Builder extensions (OpenXTalk, OXT-Beyond, LiveCode 9),
64-bit, on Windows; and the Microsoft Visual C++ Redistributable (x64), which most Windows PCs
already have (if the extension says "unable to load foreign library", install it from
https://aka.ms/vs/17/release/vc_redist.x64.exe).

1. Unzip this folder somewhere on a local drive.
2. Tools > Extension Manager > "+" > choose extension\org.xtalk.raylibxtalk.0.1.0.lce
   (or: Tools > Extension Builder > open extension\xt3d.lcb > Test, for this session only).
3. In the Message Box:   put xt3d_Version()   answers   xt3d 0.1.0 / raylib 6.2


THE EXAMPLES
------------
examples_xt holds 119 of raylib's official examples rewritten in xTalk: same window, same keys,
same drawing. Start by opening examples_xt\ExamplesBrowser_Launcher.livecode (double-click it, or File > Open Stack);
it opens the browser, examples_xt\ExamplesBrowser.livecodescript:
all 227 raylib examples in one list, the built ones with what they show and their keys.
Pick one, press "Run in xt3d". Esc in the raylib window ends it. One raylib window at a time.
("Run in Python" is for the authors' own machine and stays greyed out.)

About 47 examples load raylib's pictures, models, sounds or fonts. Those files are raylib's
(each under its own licence, a few non-commercial), so they are not in this zip: copy raylib's
own examples folders into examples_xt\raylib_examples (see the note inside it). The shader
files the examples need ARE included (zlib, like raylib).

If the IDE asks to save an example when you close it, choose "Don't Save".


CALLING CONVENTIONS
-------------------
- Vectors, rectangles and matrices are spread into separate numbers; colours are four numbers 0-255.
- Images, textures, models, meshes, shaders, fonts, sounds, music and cameras are whole-number
  handles; 0 means it failed. xt3d_Unload... frees one.
- A function that returns a struct returns text: xt3d_GetMousePosition() gives 12.5,-3
- Cameras: xt3d_CameraCreate, then pass the handle.
- 493 of raylib.h's 619 functions are wrapped, plus 43 helpers. Not wrapped: functions that need raw
  pointers, arrays, callbacks or variable arguments, and raylib's string utilities. raymath, rlgl
  and raygui are not included (the examples do raymath's sums in xTalk).
  xt3d_raylib_manifest.json lists every function, its parameters, and the reason for each one left out.


LICENCE
-------
raylib-xtalk: GPL-3.0 (LICENSE).  raylib: zlib/libpng, Copyright (c) 2013-2026 Ramon Santamaria
and contributors (LICENSE_raylib.txt). Thanks to raysan5 and everyone who made raylib.

Source, build steps and issues: https://github.com/OXTBox/xt3D_Raylib_Livecode_Bridge
