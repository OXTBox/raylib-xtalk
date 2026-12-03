# Handoff: the raylib examples, next phase (new bridge calls)

Monday, November 30, 2026, late afternoon; round 13 (the last three, 227 of 227) built Wednesday 2 Dec late; round 3 added Monday late night; rounds 6 to 10 Tuesday 1 Dec; round 11 (audio streams) built Wednesday 2 Dec.  START HERE section added 2 Dec evening (round 11 merged + pushed). Written by Claude (Opus 5.5) for the next session.
Tube bubble **x1-16** ("the whole raylib Examples folder demonstrated"), now at the top of the Priority Tube.

## Round 13: BUILT (2 Dec, late): the last three = **227 of 227**; branch `bridge-calls-13` here AND in `xtalk_py`, waits for his rebuild + look

His word (2 Dec late): "last 3 raylib examples go!". This folder is left on `bridge-calls-13` (build.bat builds it).

**His steps:** quit LiveCode AND OXT-Beyond, double-click THIS folder's build.bat,
`\\wsl$\Ubuntu\home\igame3d\projects\xt3D_Raylib_Livecode_Bridge\build.bat` (should say **exports 718** = 697 + 21),
Extension Builder Test, then in the Examples browser:
- others / raylib_opengl_interop: 1000 see-through red dots on white, each swinging left and right and growing /
  shrinking; the maroon box says "1000 particles in one vertex buffer".
- shaders / shaders_rlgl_compute: black window. Hold the LEFT mouse and draw: white cells appear when you let go,
  then grow and change by the Game of Life rules; RIGHT mouse clears; the wheel changes the red brush square.
  If the window shows red text "Compute shaders need OpenGL 4.3" instead, the text names his card's OpenGL: tell me.
- others / rlgl_standalone: a red cube with white edges on a grey grid, a dark bar at the top. Esc ends it.
Then the golden run from his DLL: new lines in xtalk_py tests/xt3d_cases.txt (NOT written yet: they are added
and answered after his build, as in round 12).

**Also checked in the real DLL (lc-run, runTest2):** one particle drawn with glDrawArrays + the particle shader: red
over white at its centre (255,146,146), white 20 pixels away; an rl-only frame (no BeginDrawing): the grey bar 127,
the background 245; SwapScreenBuffer + PollInputEvents ran. The compute example's "no compute" text was seen in a
hidden Python run with compute switched off.

**What was built (21 calls):**
- 6 generated rl calls: rlLoadVertexArray, rlUnloadVertexArray, rlUnloadVertexBuffer, rlColor3f, rlOrtho,
  rlSetMatrixModelview.
- 3 plain OpenGL 1.1 calls: `xt3d_glEnable cap`, `xt3d_glDisable cap`, `xt3d_glDrawArrays mode, first, count`.
- `xt3d_GLVersion()` (version / renderer / GLSL, one a line), `xt3d_ComputeSupported()`.
- Compute, written in the shim on GL functions fetched from the driver (`wglGetProcAddress`, once per GL context),
  because raylib 6.2's build is OpenGL 3.3 and its own rlLoadShaderBuffer / rlComputeShaderDispatch... only log
  "SSBO not enabled": `xt3d_rlLoadShader(code, type)`, `rlLoadShaderProgramCompute`, `rlUnloadShader`,
  `rlUnloadShaderProgram`, `rlComputeShaderDispatch` (+ a memory barrier after it, which raylib leaves out),
  `rlLoadShaderBuffer(size, usage)` (zero-filled), `rlUnloadShaderBuffer`, `rlBindShaderBuffer`,
  `rlUpdateShaderBufferUInts(id, numbers, offset)` / `rlReadShaderBufferUInts(id, count, offset)` (32-bit unsigned
  number lists; negatives wrap as in C). They work on a 4.3 window OR one with GL_ARB_compute_shader +
  GL_ARB_shader_storage_buffer_object; otherwise every call answers 0 / false / empty, nothing crashes.
- Python twins of all of it (`xtalk/xt3d/helpers.py`, GL functions through `glfwGetProcAddress`), generated.py
  regenerated; `tools/run_example_xt.py` also takes pictures at SwapScreenBuffer (rlgl_standalone has no EndDrawing).
- raylib's shaders copied (zlib): `examples_xt/shaders/resources/shaders/glsl430/gol*.glsl`,
  `examples_xt/others/resources/shaders/glsl330/point_particle.vs/.fs`.

**Honest notes on the three (in each header too):**
- rlgl_standalone: the C opens its own GLFW window and calls rlglInit; raylib has ONE rlgl state, so here raylib's
  InitWindow opens the window (rlglInit inside it) and from then on the frame is rlgl only (no BeginDrawing,
  DrawCube or Camera3D; matrices from raymath's formulas in xTalk), shown with SwapScreenBuffer + PollInputEvents.
- raylib_opengl_interop: the C's own glGenVertexArrays / glBufferData / glUniform... go through rlgl's thin
  wrappers of the same GL calls; glEnable / glDrawArrays are real plain GL calls of the bridge.
- shaders_rlgl_compute: about 60 generations a second (LiveCode's timer) instead of the C's uncapped run; the brush
  stays 1 or more (the C's unsigned size would wrap to 4 billion and hang the card).

**Checked here:** MSVC test build `C:\xt3d\msvc_test_r13`: 718 exports, no warnings. lc-run of the .lcb against it
(`C:\xt3d\r13test\t.lcb`), which ran on the laptop's **Intel UHD** (lc-run gets the Intel card; it answers a 3.3
request with exactly 3.3): first try said "not supported" and every call answered 0 safely; with the extension
check added: compute supported, a blinker stepped right on the card (0,1,1,1,0), the transfer shader drew a 4x4
square, -4 read back as 4294967292, a broken shader answered 0, the render shader showed live cells white and dead
black, VAO / glEnable / glDrawArrays / rlOrtho / rlColor3f / rlSetMatrixModelview ran; after CloseWindow the calls
answer 0. Python twins: the same answers on Mesa llvmpipe (4.5) and d3d12 on his RTX 3060 (4.6). The 3 examples:
LiveCode 9.6.3 compile + call check OK; hidden Python runs 0 errors, pictures looked at (dots; cube + grid + bar;
drawn squares growing by the rules).
**Not checked:** his rebuild, LiveCode's own window, compute on his NVIDIA under LiveCode on Windows (LiveCode may
run on the Intel or the NVIDIA card: both should work), the look of the 1000 dots at his scaling.

## Round 12: DONE (2 Dec): he rebuilt and tested all four ("all tested perfectly"); MERGED here (master) and in `xtalk_py` (main), PUSHED.
Left: the 3 examples raylib's own build can't give us (shaders_rlgl_compute, raylib_opengl_interop, rlgl_standalone), only on his word.

### Round 12 as built (history)

**His steps:** quit LiveCode AND OXT-Beyond, double-click THIS folder's build.bat,
`\\wsl$\Ubuntu\home\igame3d\projects\xt3D_Raylib_Livecode_Bridge\build.bat` (should say **exports 697**; the older copy in
`C:\xt3d` would compile C:\xt3d's old sources and has no msf_gif.h: 685 or "cannot open msf_gif.h" means that one ran),
Extension Builder Test, then in the Examples browser (click the raylib window first: the Message Box may take the keys):
- core / core_custom_logging: raylib's start-up lines appear in the window and the Message Box; Space adds two more.
- core / core_screen_recording: Ctrl+R, wait a few seconds, Ctrl+R: "Saved ...\Documents\screenrecording.gif"; open
  that GIF in a browser or viewer: the ball should move at the real speed, without the red "GIF RECORDING" line.
- core / core_vr_simulator: two lens-shaped views of the red cube; mouse looks, W A S D move; Esc ends it.
- others / gl_scissor_shapes: a blue circle (moving up and down) and an orange hexagon, nothing else coloured.
Then the golden run (5 new lines in xtalk_py tests/xt3d_cases.txt).

**What was built:** the 12 calls as planned below. The logging example shows the last 16 lines, adds Space (load +
unload a small texture, so raylib logs while it runs), and does not see the lines raylib writes while the window
closes (the window closes after xtExFree; capture is read once more and turned off there). One change to a call: `xt3d_GifFrame` is called at the END of the drawing,
before EndDrawing, and first draws what raylib still has queued. The C example grabs after EndDrawing; the lc-run test
showed that buffer holds an older frame there (frame 1 black, frame 3 background only), and raylib's own recorder
grabs inside EndDrawing before the swap. `build.bat` copies `msf_gif.h` too (MSF_GIF v2.2, MIT or public domain).
`tools/check_examples_xt.py` accepts an example's own Message Box lines before SMOKE OK (on the server `msg` prints).
Python twins: raylib's log lines ARE formatted in Python now (libc / ucrtbase `vsnprintf` through cffi), so
`xt3d_SetTraceLogFile` writes real lines in the Python engine too (it never did before); the GIF writer is our own
(3-3-2 colours: rougher than msf_gif); the stencil calls go through ctypes OpenGL.

**Checked here:** MSVC test build `C:\xt3d\msvc_test_r12`: 697 exports, no warnings. lc-run of the .lcb against it
(`C:\xt3d\r12test\t.lcb`): 39 start-up log lines collected before the window opened, an empty second read, nothing
after capture off; GIF begin/again (false)/3 frames/end = a 3-frame 320x200 GIF whose frames hold each frame's own
circle (decoded with raylib's LoadImageAnim), end when not recording -1, discard 0; VR config's 12 numbers equal
pyray's own LoadVrStereoConfig; stencil: inside blue, outside white, drawing after the end unclipped. The Python twins
give the same answers. 4 examples: LiveCode 9.6.3 compile, check_examples_xt **224/224** (one full run after the checker change), hidden Python runs 0 errors,
pictures looked at (VR: two barrel-distorted eye views; scissor: circle + hexagon; logging: start-up lines + the two
Space loads; recording: blink while recording, saved path after, 6 GIF frames without the blink). All xtalk_py tests
pass (interp 465, transpile 935, stack 203, native 6003, measured 80, xt3d 308, window 56, effects 91, xtpy 25).
**Not checked:** his rebuild, LiveCode's own window (stencil bits on his NVIDIA driver, the GIF at 125% scaling,
the mouse captured in the VR view, the Message Box filling).
Seen on the way, older than round 12: the Python twin of LoadShader passes "" for no vertex shader, so raylib warns
"FILEIO: [] Failed to open text file" and uses its default (harmless; every shader example with "" does it).

### The plan as it was written (kept)

His word (2 Dec): "plan the round for those four". The four of the 7 left that cost one rebuild together:
core_custom_logging, core_screen_recording, core_vr_simulator, others/gl_scissor_shapes. After it: **224 of 227**.
Left after that: shaders_rlgl_compute (OpenGL 4.3 build), raylib_opengl_interop, rlgl_standalone.

**In plain words for him:** 12 new bridge calls, one rebuild (`build.bat` should then say **exports 697** = 685 + 12),
then four examples to look at: a log shown in the window, a GIF you record with Ctrl+R, a two-eye VR view you walk
through, and two shapes cut out of colour.

Same pattern as round 11: branch `bridge-calls-12` here AND in `xtalk_py`; C at the end of `xt3d_shim.c`, `EXTRA`
entries in `gen_xt3d.py`, twins at the end of `xtalk_py/xtalk/xt3d/helpers.py`; gcc syntax check, MSVC test build
(`C:\xt3d\msvc_test_r12`, expect 697 exports, no warnings), lc-run of the .lcb against it (memory: lcb-lcrun-test),
golden lines for his DLL; then the examples, check_examples_xt, hidden Python runs with pictures, plan rows + README.

### 1. core / core_custom_logging (2 calls)
- `xt3d_TraceLogCapture on` (v, b): starts/stops collecting raylib's log lines. Works BEFORE InitWindow (the C sets its
  callback first, to catch the start-up lines; the example calls it first in xtExSetup).
- `xt3d_TraceLogLines()` (s): the lines collected since the last call, one per line as `level<TAB>text`, then emptied.
- raylib has ONE callback slot and `xt3d_SetTraceLogFile` holds it now: one shared callback feeds both the file and
  the collector, installed while either is on. It formats with `vsnprintf` and needs `va_copy` (it formats twice).
- Its own ring buffer (200 lines x 255 chars, oldest dropped, a count of dropped lines kept), never `xt_set`'s result
  buffer: TraceLog fires inside other xt3d calls, which may be filling that buffer.
- The example: xTalk adds the time stamp and `[INFO] : ` like the C's CustomTraceLog. LiveCode has no console, so the
  lines are DRAWN in the raylib window (the last 14 under the C's hint text) and put in the Message Box too: marked as
  ours. `xtExFree` turns capture off (after CloseWindow's lines, so those are seen once in the Message Box).
- Python twin: raylib hands the callback a C va_list. Try formatting it with libc `vsnprintf` through cffi first;
  if that fails, the twin collects the level and the UNformatted text (`%s` left in) and says so in its header note.

### 2. core / core_screen_recording (3 calls + msf_gif.h)
- `msf_gif.h` (MIT or public domain, by its header) copied beside the shim from LIB_BIN's raylib examples folder;
  `build.bat` copies only `xt3d_shim.c` and `xt3d_generated.inc` to the work folder now, so `msf_gif.h` joins that list.
  The shim defines `MSF_GIF_IMPL` once.
- `xt3d_GifBegin()` (b): starts a recording at the render size (`GetRenderWidth/Height`, which is exactly the size
  `LoadImageFromScreen` reads, checked in rtextures.c). False with no window or one already recording.
- `xt3d_GifFrame centiseconds` (b): grabs the screen and adds it. If the render size changed since GifBegin
  (resize, monitor move), the frame is skipped and it answers false: msf_gif trusts the size it began with.
- `xt3d_GifEnd(fileName)` (i): writes the GIF (empty name: throws it away), answers the bytes written (-1 on failure).
  Pixels never pass through xTalk.
- Differences, marked in the header: the C saves beside the program (`GetApplicationDirectory`, which under LiveCode
  is LiveCode's own folder); ours saves to Documents and draws the path on screen. The C's frame delay works out to 0
  centiseconds (integer division); ours gives 8 (5 frames at 60 fps), so the GIF plays at the real speed. The C's
  "GIF RECORDING" blink is commented out in raylib; ours shows it (it is the only sign recording is on).
- Order in the frame: grab before BeginDrawing as the C does (it reads the last frame shown).
- Python twin: no msf_gif and no Pillow (packages need his OK), so a small GIF writer of our own in the standard
  library (a 6x7x6 colour cube + LZW), checked by reading its file back: slow, but a hidden run only grabs every 6th frame.

### 3. core / core_vr_simulator (4 calls; EndVrStereoMode is already wrapped)
- `xt3d_LoadVrStereoConfig(hRes, vRes, hScreenSize, vScreenSize, eyeToScreen, lensSeparation, ipd, k0, k1, k2, k3,
  ca0, ca1, ca2, ca3)` (h): the device as 15 numbers; the config is kept in the shim (a small table, like the
  automation lists).
- `xt3d_VrStereoConfigInfo(config)` (s): leftLensCenter, rightLensCenter, leftScreenCenter, rightScreenCenter, scale,
  scaleIn as 12 numbers, so xTalk sets the distortion shader's uniforms with `xt3d_SetShaderValueFloats` as the C does.
- `xt3d_BeginVrStereoMode config`, `xt3d_UnloadVrStereoConfig config`.
- `distortion.fs` (glsl330, raylib's shader, zlib) copied to `examples_xt/core/resources/shaders/glsl330/`.
- Mouse: DisableCursor + first-person camera, like the other first-person examples; Esc ends it and frees the cursor.
- Python twin: pyray has all four. The lowest-risk of the four.

### 4. others / gl_scissor_shapes (3 calls)
- raylib's `BeginScissorMode` clips to a rectangle; this clips to any shape with the stencil buffer. The C passes a
  draw function; ours splits it into three flat calls, the mask drawn in xTalk between the first two:
  `xt3d_BeginStencilMask` (flush, clear stencil, colour writes off, every pixel drawn marks 1),
  `xt3d_BeginStencilClip` (flush, colour back on, draw only where marked), `xt3d_EndStencilClip` (flush, stencil off).
- Five GL 1.1 calls (glClear, glEnable/glDisable, glStencilMask, glStencilFunc, glStencilOp); `opengl32.lib` is
  already linked. No `windows.h` (it clashes with raylib): the example's APIENTRY/WINGDIAPI defines before
  `<GL/gl.h>`, so the WSL gcc check still passes.
- Stencil exists only on the window's own framebuffer (GLFW gives 8 bits by default), not in raylib render textures:
  said in the helpers' text, and no clipping when drawing into an image (the bench path).
- Python twin: the same GL calls through ctypes on the system OpenGL (libGL in WSL, opengl32 on Windows). Probed
  2 Dec in a hidden Python raylib window: a circle mask kept blue inside and white outside: it works.

### What will and will not be checked
- Here: gcc syntax, MSVC test build + export count, lc-run of every new call (log lines collected before and after
  a hidden window opens; a 3-frame GIF written and its header read back; a VR config's 12 numbers against Python's
  pyray; stencil calls run without error), the 4 examples compiled in 9.6.3 and run hidden in Python with pictures.
- Not here: his rebuild, the real LiveCode window (stencil on his NVIDIA driver, the GIF opened in a viewer, the VR
  view's look with the mouse captured).

## START HERE (2 Dec, later): the 11 hardware examples BUILT, no rebuild; 220 of 227; TRIED, MERGED + PUSHED

**Outcome (2 Dec):** he tried them on Windows: "everything i could test worked". His Examples browser fix (the stack
always shows on open: `show stack (the mainStack of me)` at the end of openStack) and his
`ExamplesBrowser_Launcher.livecode` were committed by his word, `hardware-examples` merged into master and pushed.
Next: the 7 that need new bridge calls (below). The Python side of all the examples still wants its own
review: tube bubble x1-20 "TOP TO BOTTOM TOTAL PYTHON REVIEW".

His word (2 Dec): "go all out and do all eleven without a rebuild of the extension". Done on branch
**`hardware-examples`** (this folder is left on it, so the Examples browser finds them; his uncommitted
`examples_xt/ExamplesBrowser_Launcher.livecode` change is untouched). **No bridge file changed** (shim, generator, .lcb,
DLL): his installed extension (685 exports) runs them as it is. **220 built = every example the bridge can do**;
the 7 left need new calls (list below, unchanged).

The 11 (parts in `examples_xt/_parts`, made with `tools/make_example_xt.py`), each "category / name" with what to try:
- core / core_input_gamepad: plug in his gamepad; Left/Right pick pad 0, 1...; sticks, triggers, buttons light up;
  click VIBRATE. Without a pad: "GP0: NOT DETECTED" over the Xbox picture (seen hidden).
- core / core_input_multitouch: raylib's Windows build counts no touch points (GetTouchPointCount is always 0 with
  GLFW; the C example shows no ball there either), so ours gives ball 0 to the held left mouse button (said in its header).
- core / core_input_gestures, core / core_input_gestures_testbed: tap, double tap, hold, drag, swipe with the mouse
  (raylib feeds its gesture detector from the mouse on Windows); pinch needs two touches (none on Windows GLFW).
  The hidden run cannot make gestures, so only the empty layouts were seen.
- core / core_highdpi_testbed (Space borderless, F full screen), core / core_highdpi_demo (N next monitor; resize):
  try at 125% / 150% Windows scaling and on each monitor. They ask SetConfigFlags HIGHDPI before InitWindow.
- core / core_monitor_detector: Enter moves the window to the next monitor; drag it by hand too.
- core / core_keyboard_testbed: Esc does NOT end it (SetExitKey 0, as the C); the close box does; Esc comes back in
  xtExFree. Last key code / typed character written at the bottom (the C writes them to its log). In the hidden run
  only the typed character showed: the runner does not feed GetKeyPressed, so the key-code line is not seen yet.
- core / core_window_flags: F R D H N M U T A V B. N (minimize 3 s): ours turns "always run" on for that time
  (ISSUES 0043: raylib waits for a window event inside EndDrawing while minimized, which would hold LiveCode); it
  turns it off again only after the window was seen minimized and is back. A hidden window never minimizes, so the
  hidden run (R, D, T, N, A pressed: no hang) could not show the minimize itself.
  F (full screen) and V (vsync) are the risky ones in a LiveCode-hosted window: worth trying, report what happens.
- textures / textures_clipboard_image: copy a picture anywhere, Ctrl+V over the raylib window; R clears. If the
  bridge's raylib has no clipboard-picture support a red line says "Could not retrieve image from clipboard".
- core / core_custom_frame_control: Space pause, Up/Down target fps (0 = as fast as it goes). No SwapScreenBuffer /
  PollInputEvents / WaitTime (raylib not built with SUPPORT_CUSTOM_FRAME_CONTROL; EndDrawing does both; WaitTime would
  hold LiveCode, ISSUES 0041): the script times its frames from GetTime and LiveCode's send timer does the waiting.
  Its own xtExFrame reads the part's locals, which in LiveCode only works BELOW the `local` line (ISSUES 0044,
  measured on the 9.6.3 server): `tools/make_example_xt.py` now leaves an own frame below its part.
  core / core_delta_time had that bug since 28 Nov (its frame rate never reached the timer in LiveCode): regenerated,
  only the handler's place changed. Hidden run at 60: "CURRENT FPS 59", 850 ms at frame 50, ball at 170 (right).
  Above about 62 fps the hidden runner (fake time per 16 ms tick) runs two frames in one tick, so its numbers mean
  nothing there; only LiveCode can show the faster targets.
- Also re-tried: core / core_delta_time (its fix, see above) is worth one look in LiveCode: wheel changes the frame rate.

**Checked here:** raylib 6.2 (Python) clears the config flags at CloseWindow (HIGHDPI on in one window, off in the
next), so the highdpi pair leaves nothing behind for the next example. All 220 pass `tools/check_examples_xt.py` (LiveCode 9.6.3 compile, bridge calls, stand-in run).
The 11 ran hidden in the Python engine, 0 script errors, pictures looked at against the C layouts (gamepad not
detected, keyboard with held A/Shift/Space/Esc lit, gesture testbed protractor, rulers, monitor box, flags list,
ball at 200 px/s, clipboard note, a mouse ball). **Not checked:** anything with his gamepad, touch, monitors, display
scaling, real keys or clipboard, in LiveCode's own raylib window.

**Next, his word only:** his try of the 11 (one at a time from the Examples browser, core category, then textures /
textures_clipboard_image); merge `hardware-examples` into `master` on his word; push only when he says push (to
`master`). After that: the 7 that need new calls (VR stereo + the C logger are the cheap two), or the v0.2.0 release.

## Before that: START HERE (written 2 Dec, evening, after round 11 was merged and pushed)

**Where it stands:** 209 of raylib's 227 examples are built as xTalk scripts. Rounds 1-11 are all merged to `master`
(here) and `main` (xtalk_py) and pushed. The owner rebuilt the bridge for round 11 (685 exports) and ran every example:
"works great, all examples passed". The public post is `LIB_PUBLIC/posts/2026-12-02_raylib_examples_sound.md`
(pushed). No round branch is open.

**Push target:** this repo's main line on GitHub is **`master`** (OXTBox/raylib-xtalk). `git push origin master`, never
`master:main` (that made a stray `main` branch on 2 Dec; it was deleted at once). xtalk_py and LIB_PUBLIC push `main`.

**Loose ends:**
- The 13 round-11 golden lines (`xtalk_py/tests/xt3d_cases.txt`) have not been answered by his real DLL yet: the
  golden run is still to do (his step, or `lc-run` against `C:\xt3d\extension` when LiveCode is closed).
- `examples_xt/ExamplesBrowser_Launcher.livecode` has his uncommitted change: leave it alone.
- ISSUES 0041 (raylib's `WaitTime` never returns with no window open) and 0042 (textures_textured_curve divide by
  zero, seen once) are open in `LIB_SYSTEM/ISSUES`. Nothing changed for either; ask him before guarding WaitTime.

**The 18 left** (list made 2 Dec from the plan's rows against the files in `examples_xt/`):

1. **11 need no new bridge call, but need him or his hardware**, so they are done WITH him, with no rebuild:
   - his gamepad: core / core_input_gamepad
   - touch or a shown window: core / core_input_multitouch, core / core_input_gestures,
     core / core_input_gestures_testbed
   - his monitors and display scaling: core / core_highdpi_testbed, core / core_highdpi_demo,
     core / core_monitor_detector
   - a shown window: core / core_keyboard_testbed, core / core_window_flags
   - an image on his clipboard: textures / textures_clipboard_image
   - core / core_custom_frame_control: needs raylib built with SUPPORT_CUSTOM_FRAME_CONTROL; probably stays
     "not possible" (and it calls WaitTime: see ISSUES 0041)
2. **7 need things the bridge does not have**, each its own decision for him:
   - core / core_screen_recording: a GIF writer (msf_gif; it could also be a GIF writer in xTalk or Python)
   - core / core_custom_logging: SetTraceLogCallback is a callback, the same story as audio. A C logger in
     the bridge that keeps the lines for the script to read is the obvious way.
   - core / core_vr_simulator: the VR stereo calls (Load/UnloadVrStereoConfig, Begin/EndVrStereoMode); plain
     wrappers plus a config helper, small.
   - others / gl_scissor_shapes, others / rlgl_standalone, others / raylib_opengl_interop: GLFW or OpenGL
     direct, outside raylib's API; likely "not possible" through the bridge.
   - shaders / shaders_rlgl_compute: compute shaders (needs an OpenGL 4.3 raylib build).

**Suggested next step (ask him first; every new call costs him a rebuild):** a round 12 of the cheap two, VR
stereo + the C logger, giving 2 more (211). Or do the 11 hardware ones in a sitting with him (no rebuild). Then
a v0.2.0 release (see "Later, his word only" at the bottom), on his word only.

**How a round goes:** "How to add a call" and "His steps for each round" further down. They worked unchanged for
rounds 1-11. Round 11's details follow here as the newest example.

## Round 11: MERGED + PUSHED 2 Dec (here AND in `xtalk_py`); he rebuilt (685 exports) and ran every example: all passed

His choice (2 Dec): **(a)**, the sound of raylib's callback examples made in C inside the bridge, xTalk turning the knobs
(raylib calls a callback from its own sound thread, which cannot call into xTalk). 209 of 227 built (plan: 220 doable).
- **13 helpers** (C at the end of `xt3d_shim.c`, `EXTRA` in `gen_xt3d.py`, twins at the end of `xtalk_py/xtalk/xt3d/helpers.py`):
  - bytes: `xt3d_UpdateAudioStream stream, data, frameCount` (refused when fewer bytes than frames x sample size x
    channels), `xt3d_AudioStreamInfo(stream)`, `xt3d_WaveInfo(wave)`, `xt3d_WaveData(wave)`,
    `xt3d_WaveFromData(data, frames, rate, size, channels)` (copied; UnloadWave frees).
  - numbers: `xt3d_SamplesToData(list, size)` / `xt3d_DataToSamples(data, size)` for 8/16/32-bit (binaryEncode "f*"
    in 9.6.3 encodes ONE number, and a comma list is an error: measured 2 Dec), `xt3d_FFTMagnitudes(list)` (power-of-two length; first half, magnitude / n).
  - sound made in C: `xt3d_AudioStreamGenerator stream, "sine|square|triangle|sawtooth" or "", freq` (one stream at a
    time, the stream's own format; `xt3d_AudioStreamGeneratorSamples(n)` = the last n made, to draw),
    `xt3d_MusicStreamEffect music, "lowpass|delay", on` (raylib's stream processors; one music each),
    `xt3d_AudioMixedProcessor on, exponent` + `xt3d_AudioMixedVolume()` (last 400). Guards: nothing without an audio
    device; a stale (unloaded) stream/music is never detached through (raylib would read a NULL buffer); the mixed
    processor stays attached in raylib through CloseAudioDevice, so examples turn it off first (off with no device = exponent 1).
- **7 examples:** audio_raw_stream, audio_amp_envelope (xTalk makes every sample), audio_spectrum_visualizer (script
  feeds 2048 samples from the wave's bytes; FFT in C, smoothing + dB in xTalk; fft.fs copied to audio/resources, zlib),
  audio_stream_callback, audio_stream_effects, audio_mixed_processor (sound in C, said so in each header),
  others/embedded_files_loading (reads raylib's own audio_data.h / image_data.h and decodes the "0x.." text in xTalk
  through a 256-byte table, 75 ms for the 192 KB picture in 9.6.3; not copied: those two files carry no licence line;
  `make_example_xt.py` takes `category:` for names without one).
- **xtalk_py:** `chunks.py` `char a to b` (and `byte`) is now a slice: on an 8 MB wave it built 8 million spans a call
  (the spectrum example hung). All tests pass (interp 465, transpile 935, stack 203, native 6003, measured 80,
  xt3d 308, window 56, effects 91, xtpy 25). 13 round-11 golden lines wait for his DLL.
- **Checked here:** MSVC test build (`C:\xt3d\msvc_test_r11`): 685 exports (672 + 13), no warnings. lc-run of the .lcb
  against it, REAL sound device: converters, FFT, wave from bytes, short/bad updates refused; the generator ran on
  raylib's thread (square/saw/triangle samples read back), moved to a 16-bit stereo stream and back after that one was
  unloaded; lowpass+delay attached/detached, moved, re-attached after its music was unloaded; mixed processor volume
  filled; every call with the device closed did nothing. (raylib's WaitTime never returns with no window: the test opens
  a hidden one.) Python twins played live in WSL too. 7 examples: LiveCode 9.6.3 compile OK, check_examples_xt 209/209,
  hidden Python runs 0 errors (spectrum matches raylib's picture). xTalk speed in 9.6.3: 4096 sines 4 ms, spectrum's
  xTalk part 3 ms a frame.
- raylib 6.2's own raudio.c (fetched 2 Dec) holds its lock while mixing, in SetAudioStreamCallback and in
  Attach/Detach, as 6.5 does: switching the generator or an effect cannot meet the sound thread halfway.
- **Not checked:** listening (his ears), his Extension Builder, the real frame loop in LiveCode with sound.
- Seen once in `run_example_xt.py --all`: textures_textured_curve divide by zero (a zero-length segment, depends on the
  mouse); not again in 3 runs, nor on main; not round 11.

**His steps:** quit LiveCode AND OXT-Beyond, `build.bat` (should say **exports 685**), Extension Builder Test, then in
the Examples browser (audio category) LISTEN: audio_stream_callback (Left/Right wave, Up/Down pitch), audio_stream_effects
(F lowpass, D delay), audio_mixed_processor (Left/Right distortion, Space coin), audio_raw_stream, audio_amp_envelope
(hold Space), audio_spectrum_visualizer, others/embedded_files_loading (Space). Then the golden run (13 new lines).

**Next after his word:** merge `bridge-calls-11` in both repos. Then 11 doable examples are not built yet (220 doable,
209 built), and 7 need calls the bridge lacks (VR, GLFW/OpenGL direct, compute shaders, custom logging = another
callback): see the plan's table (recounted from its rows 2 Dec: 59 xt3d only / 161 with xTalk / 7 missing).

## Round 10: MERGED + PUSHED (1 Dec night, his word: "merge ... then push that all up"; branch `bridge-calls-10` here AND in `xtalk_py`); golden 308/308 from his rebuilt DLL

His word (1 Dec, after round 9 merged): "carry on to the automation events".
- **9 helpers** (C at the end of `xt3d_shim.c`, `EXTRA` in `gen_xt3d.py`, Python twins at the end of
  `xtalk_py/xtalk/xt3d/helpers.py`), raylib's names; Start/StopAutomationEventRecording now helpers (replace the
  generated ones):
  - lists live in a fixed table in the shim (handles 1..16): raylib keeps a POINTER to the list it records into, so
    the list must never move. `xt3d_LoadAutomationEventList(file)` ("" = new empty), `Unload` (stops recording and
    unsets it first when it is the current list), `Export(list, file)`, `xt3d_SetAutomationEventList list` (0 = none).
  - `xt3d_StartAutomationEventRecording` only when a list is set (raylib writes through NULL at the next EndDrawing).
  - `xt3d_AutomationEventCount(list)`, `xt3d_AutomationEventInfo(list, index)` = frame,type,p0,p1,p2,p3.
  - `xt3d_PlayAutomationEvent list, index`: skipped when a key / button / gamepad / touch number is out of raylib's
    arrays (512 keys, 8 buttons, 4 gamepads x 32 buttons / 8 axes, 8 touch points): a hand-edited .rae could crash it.
- **1 new example** (202 of 227; plan 213 doable, 14 missing): core_automation_events. It saves automation.rae in
  LiveCode's temporary folder (specialFolderPath("temporary")/xt3d_examples), not the current folder (may not be writable).
- **xtalk_py harness:** `tools/run_example_xt.py` key queries now also read raylib's own key state (a hidden window gets
  no real keys, but PlayAutomationEvent sets it), so a dropped .rae plays in a hidden run. All 202 examples still run.
- **Checked here:** MSVC test build (`C:\xt3d\msvc_test_r10`, removed): 672 exports, no warnings. lc-run of the
  .lcb against it: recording with no list set and unloading the list being recorded both survive EndDrawing, a played
  key shows in IsKeyDown, the bad-key event is skipped, a short recording exports in raylib's format (frames from 180).
  202 examples pass the LiveCode 9.6.3 check. Hidden Python run with a hand-made .rae dropped at frame 1: the man walks
  right, jumps, the green PLAYING box counts; the bad key skipped; S twice saves the file.
- **Not checked:** recording real keys (only in his raylib window), his Extension Builder.
- **After his rebuild:** golden run done 1 Dec night: the 5 round-10 lines answered by his DLL, test_xt3d 308/308.

**His steps:** the four below (quit LiveCode AND OXT-Beyond, `build.bat` = "exports 672", Extension Builder Test,
Examples browser), then core / core_automation_events: S, move and jump a few seconds, S again; R; A plays it back
(it waits 3 seconds first, as raylib's: recording starts at frame 180). A .rae file can also be dropped on the window.

## Round 9: MERGED + PUSHED + TESTED (1 Dec; branch `bridge-calls-9` here AND in `xtalk_py`; he ran all three: "all three work, merge and push")

His word (1 Dec, after round 8 "ran perfectly"): "carry on to the skeleton poses".
- **6 helpers** (C at the end of `xt3d_shim.c`, `EXTRA` in `gen_xt3d.py`, Python twins at the end of
  `xtalk_py/xtalk/xt3d/helpers.py`; its `FUNCS` line moved to the very end so they are found):
  - `xt3d_ModelBones(model)`: a line a bone, `name,parent` (-1 for a root); bytes path (no 8 KB limit).
  - `xt3d_ModelBindPose(model, bone)`, `xt3d_ModelAnimationPose(anim, frame, bone)`: 10 numbers, translation x,y,z,
    rotation x,y,z,w, scale x,y,z; frame clamped to the keyframes; "" for a bad bone or no skeleton.
  - `xt3d_ModelAnimationPoses(anim, frame)`: every bone, a line each (bytes path).
  - `xt3d_ModelGetMaterial(model, index)`: a material handle copied from the model, for DrawMesh. Take it once
    (each call a new handle), again after changing that material's shader; never unload it.
  - `xt3d_ModelSetBoneMatrix model, bone, m0..m15`: model.boneMatrices[bone]; the next UpdateModelAnimation overwrites it.
- **Found on raylib 6.2:** a glTF mesh has no animVertices: 6.2 skins on the graphics card from model.boneMatrices,
  also through DrawMesh. So blend_custom's CPU half (rlUpdateVertexBuffer) skips itself in C too; we set bone matrices only.
  The DLL loads .m3d (cesium_man: 20 bones, 1 animation).
- **raymath in xTalk:** `examples_xt/_parts/_raymath.xtinc` (`xtMath...`: matrix multiply/invert/translate/scale,
  quaternion to-matrix/multiply/invert/normalize/from-axis-angle/slerp, Vector3Lerp, PoseMatrix); make_example_xt.py
  adds it to any example calling `xtMath`. Names refused by LiveCode met here: `ac`, `tAB` (= tab), `by`.
  MatrixInvert of a flat matrix gives the identity (LiveCode cannot divide by 0; raymath gives infinity).
- **3 new examples** (201 of 227; plan 212 doable, 15 missing): models_bone_socket, models_loading_m3d,
  models_animation_blend_custom.
- **Checked here:** MSVC test build (`C:\xt3d\msvc_test_r9`, removed after): 665 exports, no warnings. The new .lcb
  compiled and run with lc-run.exe against that DLL (bones, poses, clamped frame, bad bone, material handle, bone
  matrices): numbers equal to the Python twins digit for digit. All 201 examples pass the LiveCode 9.6.3
  compile/bridge/stand-in check. xTalk raymath = Python raymath to float precision (200 random cases a function).
  blend_custom's per-frame maths (12 bones, xTalk raymath) on the LiveCode 9.6.3 server: 2.5 ms a frame.
  The bench standalone started for the golden run was closed again (it holds C:\xt3d\extension's DLL).
  The 3 run hidden in Python, pictures looked at against raylib's (bone_socket also on the attack animation, T x3): socket gear on the man (and shield off with 3,
  turned with F), m3d man walking + red skeleton with Space, both blend modes posed. xtalk_py tests all pass (test_xt3d 275/275).
- **Not checked:** his Extension Builder with the new .lcb, the 3 in LiveCode's xt3d window; bone_socket's mouse look
  (DisableCursor + third-person camera, as raylib's C) only he can try.
- **Golden answers DONE** after his rebuild: 6 round-9 lines from the real bridge; test_xt3d 293/293.
- **His first rebuild trap (1 Dec):** a running LiveCode Community kept the old DLL, so the new .lcb said "Unable to
  bind foreign handler ... _xt3d_ModelGetMaterial"; quitting LiveCode and running build.bat again fixed it. The
  .lcb's modified time does not change on a build (Windows copy keeps the source's time): that is normal.

**His steps:** the four below (quit OXT-Beyond, `build.bat` = "exports 665", Extension Builder Test, Examples
browser), then models / models_bone_socket (T/G, F/H, 1 2 3, mouse; Esc ends), models_loading_m3d (hold Space,
Left/Right), models_animation_blend_custom (Space).

## Round 8: MERGED + PUSHED + TESTED (1 Dec late, his word: "super great! Merge and push!"; branch `bridge-calls-8` here AND in `xtalk_py`; he rebuilt and ran the 7: "the extension examples ran perfectly")

His pick (asked first, as this file says): the "cheap bundle" of the later row. This folder is back on
`master` (round 8 merged), so his `build.bat` builds round 8.
- **22 helpers** (C at the end of `xt3d_shim.c`, `EXTRA` in `gen_xt3d.py`, Python twins at the end of
  `xtalk_py/xtalk/xt3d/helpers.py`), most with raylib's own names:
  - point lists (a number list x,y,x,y...; too few points: nothing drawn): `xt3d_DrawSplineLinear`, `DrawSplineBasis`,
    `DrawSplineCatmullRom`, `DrawSplineBezierQuadratic`, `DrawSplineBezierCubic` (points, thick, r,g,b,a) and
    `xt3d_DrawLineStrip`, `DrawTriangleFan`, `DrawTriangleStrip` (points, r,g,b,a).
  - bytes in (type `D`, no window needed): `xt3d_ComputeCRC32(bytes)` a number; `xt3d_ComputeMD5` / `SHA1` / `SHA256`
    hex text, each 32-bit word `%08X` as raylib's own example prints them (so the MD5 text is NOT the usual MD5 byte
    order; SHA1 and SHA256 are); `xt3d_EncodeDataBase64(bytes)` ("" past about 6100 bytes: the 8 KB text buffer);
    `xt3d_DecodeDataBase64(text)` bytes out. Checked in Python against hashlib / base64.
  - `xt3d_MusicSetLooping music, bool`, `xt3d_MusicIsLooping(music)`.
  - `xt3d_ModelSetMaterialValue model, material, mapType, value`, `xt3d_MaterialSetValue material, mapType, value`.
  - instancing: `xt3d_LoadTransforms(numbers)` (16 numbers a matrix, m0..m15 as ModelSetTransform) -> a set handle
    1..256 (its own small table in the shim, not an XT_TABLE type, so HandleCount does not count it),
    `xt3d_TransformsCount(set)`, `xt3d_UnloadTransforms set`, `xt3d_DrawMeshInstanced mesh, material, set, instances`
    (instances <= 0: all). Why a set: 10000 matrices are 160000 numbers; read once, not every frame. raylib 6.2's
    LoadShader binds the `instanceTransform` attribute itself, so nothing else is needed.
- **7 new examples** (198 of 227; plan 209 doable, 18 missing): shapes_math_sine_cosine, shapes_splines_drawing,
  shapes_digital_clock, core_compute_hash, audio_module_playing, shaders_mesh_instancing, shaders_basic_pbr.
  Shader files lighting_instancing.vs, pbr.vs, pbr.fs copied into `examples_xt/shaders/resources` (zlib, as before).
- **Checked here:** MSVC test build with his Visual Studio into `C:\xt3d_tmp8` (659 exports, no warnings;
  `C:\xt3d` untouched; the temp folder is still there, a safety check stopped Claude deleting a top-level C: folder:
  he may delete it). All 198 examples pass the LiveCode 9.6.3 compile/bridge/stand-in check. All xtalk_py test files
  pass (test_xt3d 248/248). Each new example run hidden in Python with pictures looked at against the C:
  sine/cosine, splines (linear and Bezier), clock (digital and analogue), hashes after a click, module + circles,
  10000 lit cubes, the PBR car with four lights.
- **Not checked:** his Extension Builder with the new `.lcb`, and the 7 in LiveCode's xt3d window. Sound of the .xm
  module (the Python run plays it into a hidden device). Left out on purpose: raygui's GuiLock in splines_drawing
  (the controls sit away from the points).
- Golden answers DONE (1 Dec, on `bridge-calls-9` in xtalk_py): 9 round-8 lines in `xt3d_cases.txt` (hashes, Base64, transform sets) asked of the real bridge; test_xt3d 275/275.

**His steps:** the four below (quit OXT-Beyond, `build.bat` = "exports 659", Extension Builder Test, Examples
browser), then run the 7 above. Things to try: drag spline points and pick BEZIER; type a new text in compute hash and
press the button; Space on the clock; Up/Down in module playing; 1-4 in basic PBR.

## Round 7: DONE, MERGED + PUSHED (1 Dec; he tested it: "everything looks great"; dropped models keep the castle texture, as raylib's C, his word: leave it; branch `bridge-calls-7` here AND in `xtalk_py`)

His word: "Go on to round 7". Dropped files. This folder is left on `bridge-calls-7`, so his `build.bat` builds round 7.
- **1 helper** (C in `xt3d_shim.c`, Python twin in `xtalk_py/xtalk/xt3d/helpers.py`): `xt3d_LoadDroppedFiles()` =
  LoadDroppedFiles + UnloadDroppedFiles in one call. It answers the paths dropped on the **raylib window** since the
  last call, one a line, "" when none (or no window); the list is unloaded at once, so `xt3d_IsFileDropped()` is false
  again. Stops at a whole path before the 8 KB text buffer. Bytes are passed as the system gives them (UTF-8).
- **2 new examples** (191 of 227; plan 202 doable, 25 missing): core_drop_files, models_loading.
- **3 built examples now take the drop** (regenerated from their parts; diffed first: only the drop lines changed, his
  commented-out cursor calls in text_3d_drawing kept): text_font_filters (.ttf at the current size), text_3d_drawing
  (.ttf, or .fnt with its picture beside it), models_skybox_rendering (one .png or .bmp; H still swaps; raylib 6.2 as built reads no .tga, .jpg or .hdr).
- **Two raylib quirks kept or fixed, on purpose:** text_3d_drawing's C asks a dropped .ttf for `(int)0.8 = 0` pixels
  (an empty font): ours asks 32 (raylib's FONT_TTF_DEFAULT_SIZE) when the size is under 1. A dropped .fnt sets the
  size to the font's base size, as raylib's C, so the text is huge (Left shrinks it). models_loading keeps raylib's
  camera target at height 12, so a small model (robot.glb) ends below the view, as in C; the larger bridge.obj shows.
- **Checked here:** MSVC test build (`C:\xt3d\msvc_test_r7`, removed after): 637 exports. The 5 pass the LiveCode 9.6.3
  compile/bridge/stand-in check. Hidden Python runs WITH drops (new `run_example_xt.py --drop PATH:FRAME`), pictures
  looked at: 3 paths listed; castle, click box, bridge.obj + its texture dropped; pixantiqua.ttf in font filters; .ttf
  and .fnt in 3D text; skybox.png and a panorama in the skybox.
- **Not checked:** a real drop from Explorer onto the raylib window in LiveCode (only he can), and a path with letters
  outside Western European ones (each byte comes back as one char and goes out again as native text).
- Not done: core_automation_events (needs the automation event calls too: a later round).

**His steps:** the four below (quit OXT-Beyond, `build.bat` = "exports 637", Extension Builder Test, Examples browser).
Then drop files from Explorer on the **raylib window** (not on a LiveCode stack):
- core / core_drop_files: any files, several at once too
- models / models_loading: a .glb or .obj model, then a .png texture; click the castle
- text / text_font_filters: a .ttf font
- text / text_3d_drawing: a .ttf font (or a .fnt with its .png beside it)
- models / models_skybox_rendering: a cross-shaped sky .png (or, after H, a wide panorama .png)

## Round 6: DONE, MERGED + PUSHED (1 Dec, branch `bridge-calls-6` here AND in `xtalk_py`)

He rebuilt the extension and ran all 6 in LiveCode 9.6.3 (1 Dec): "all examples work without any noticeable issue ...
they look really good". He did not compare them with raylib's pictures (no unexpected behaviour seen). The 100,000-point
cap was "a good call": at that size it gets slow, especially with DrawPoint3D. Merged into master / main and pushed on his word.

His word: "Go". Mesh arrays as number lists (text), so a script reads a mesh and builds one the raylib way.
- **3 helpers** (C in `xt3d_shim.c`, Python twins in `xtalk_py/xtalk/xt3d/helpers.py`):
  - `xt3d_MeshGetArray(mesh, which)`: which = vertices, texcoords, texcoords2, normals, tangents, colors (0..255) or
    indices; a comma list, "" when the mesh has none. It returns through the round-5 bytes path (type `D`,
    `xt_bytes`), not the 8 KB text buffer: a 32x32 sphere is 228 KB. ASCII, so the script uses it as text (`split by comma`).
    The bytes buffer now keeps its own capacity (`xt_bytes_cap`), shared with LoadImageColors.
  - `xt3d_MeshFromArrays(vertices, texcoords, normals, colors, indices)`: raylib's "fill a Mesh struct, UploadMesh":
    exactly as given, nothing worked out (no normals unless given; `xt3d_MeshFromText` still computes them). Any
    vertex count (a point cloud need not be a multiple of 3); colours clamped 0..255; indexed at most 65535 vertices; 0 on bad input.
  - `xt3d_GetRayCollisionMeshTriangle(ray 6, mesh, transform 16)`: GetRayCollisionMesh's own loop, plus the hit
    triangle (0-based, -1 none) as a 9th item. Why: mesh_uv_painting calls GetRayCollisionTriangle for every
    triangle (2048 on the sphere) each frame the mouse is down; through the bridge with text results that is far over a frame.
- **4 rl calls generated** (`RLGL_WRAP`): rlSetBlendFactors, rlSetBlendMode, rlEnablePointMode, rlDisablePointMode
  (signatures checked in the 6.2 `rlgl.h`; BLEND_CUSTOM = 6, GL_MIN 0x8007, GL_MAX 0x8008).
- **Not added, on purpose:** writing into an existing mesh. No example of this round needs it, and a ModelGetMesh
  handle is a copy of the struct: reallocating its arrays would leave the model pointing at freed memory.
- **6 examples** (189 of 227; plan 197 doable, 30 missing): models_mesh_generation, models_point_rendering,
  shapes_top_down_lights, models_mesh_uv_painting, models_procedural_decals, models_decals. GenMeshDecal and the
  raymath it needs (LookAt, RotateZ, Multiply, Invert, Transform) are in xTalk in `examples_xt/_parts/_decals.xtinc`
  (make_example_xt.py adds it to any part that calls `xtDecal...`).
- **Checked here:** MSVC test build in `C:\xt3d\r6test` (636 exports, no warnings; `C:\xt3d` untouched; not deleted:
  he may delete it). **The .lcb compiled with OXT-Beyond's lc-compile and a test module RUN with lc-run against
  that DLL** (`C:\xt3d\r6test\lcrun\t.lcb`): cube arrays read back right (179 bytes = BytesLength, 72 numbers);
  sphere 227,970 bytes, 18,432 numbers (past 8 KB, whole); a triangle built and read back equal (vertices,
  texcoords, normals, indices); a 4-point colour mesh (300 -> 255, -5 -> 0, 7.9 -> 7); bad input refused; NULL
  arrays, unknown names and handle 0 give ""; ray hits name the right triangle, also through a moved transform; the
  4 rl calls run. Timed in real LiveCode 9.6.3 (WSL server, stand-in bridge): GenMeshDecal on the 4096-triangle torus
  165 ms a click; 100,000 cloud points made in 894 ms (10,000: 89 ms). All 189 examples pass the LiveCode
  compile/bridge/stand-in check and run hidden in Python. Pictures looked at against raylib's screenshots (the .png
  beside each .c): point_rendering, top_down_lights (also F1), procedural_decals (same 12288 / 4096 counts) and
  models_decals (same 4812 / 1604) match; mesh_generation checked on the custom triangle and cube (raylib's shows the
  knot); uv_painting painted on sphere, cube, cylinder (the moved one: dots land under the mouse) and torus; raylib's
  screenshot of it is older (960 x 580, gold toggles), ours follows the C now (800 x 450, raygui's default style).
  Also measured in LiveCode 9.6.3 (an LCB library returning Data, loaded on the WSL server): Data used as text works
  (item, split by comma with number keys, repeat for each item, sums, `is empty` on empty Data, back into a String
  parameter), so MeshGetArray's result needs no conversion in scripts.
  **Not checked:** the Extension Builder in OXT-Beyond/LiveCode and the 6 in his window.
- Deviations: point_rendering stops at 100,000 points (raylib 10 million: 9 s a million made in xTalk; the
  DrawPoint3D way is one bridge call a point, slow at 100,000 as raylib means it to be). top_down_lights draws
  DrawTriangleFan the way raylib does (RL_QUADS, centre/i/i+1/i+1) through rlVertexList, one call for all shadows.
  Decals: the model's meshes are read once into one triangle list; GetRayCollisionModel (nearest over all meshes)
  in place of the C's loop (whose last mesh wins).
- Traps met: `the number of elements of pV div 3` divides the array (brackets needed); LiveCode will not add booleans
  (`(d1 > 0) + (d2 > 0)`); `by` is reserved (again); one-line `if` before `else` (again); each `xt3d_ModelGetMesh`
  call makes a new handle, so ask once (the decal counts are kept from MeshInfo at creation).
- A mesh handle from ModelGetMesh shares the model's arrays: read it while the model is loaded (the examples read
  once after loading and never after unloading).

**His steps for round 6:** the same four: quit OXT-Beyond, build.bat (ends "exports 636 xt3d functions"),
Extension Builder > open `C:\xt3d\extension\xt3d.lcb` > Test (or Install), then the 6 in the Examples browser, best
in this order: models_mesh_generation (builds a mesh: the last model, "Custom (triangle)"), models_point_rendering
(colours, point mode; Up three times = 100,000), shapes_top_down_lights (blend calls), models_mesh_uv_painting (reads
arrays + the triangle ray), then the two decal examples. Also: delete the folder `C:\xt3d\r6test` (a test build with
its own xt3d.lcb: never open that one). The bridge folder is left on branch `bridge-calls-6`, so build.bat builds round 6.

## Round 5: DONE, MERGED + PUSHED (30 Nov night, branch `bridge-calls-5` here AND in `xtalk_py`)

He installed round 5 and tested the examples (30 Nov night). Merged into master / main and pushed on his word.

His word: "go go go!". Pixels in and out: **bytes cross as LiveCode Data** (a binary string in a script).
- **Generator:** a new type code `D` in `gen_xt3d.py`. As a parameter the C function takes two (`bytes, count`); the
  `.lcb` passes `MCDataGetBytePtr(pX), MCDataGetLength(pX)` (the engine's own calls, as OXT's sodium.lcb uses them; the
  pointer is good during the call only, so every helper copies or uploads at once). As a return the C function returns
  a pointer and `xt3d_BytesLength()` says how many bytes `MCDataCreateWithBytes` copies (as RenderTextureImageData).
- **9 helpers** (C in `xt3d_shim.c`, Python twins in `xtalk_py/xtalk/xt3d/helpers.py`):
  `xt3d_BytesLength()`, `xt3d_LoadImageColors(image)` (r,g,b,a bytes, top row first), `xt3d_ImageFromBytes(w, h,
  format, bytes)` (copied into MemAlloc memory: UnloadImage frees it), `xt3d_UpdateTexture texture, bytes`,
  `xt3d_UpdateTextureRec texture, x, y, w, h, bytes` (too few bytes or a rectangle outside the texture: nothing),
  `xt3d_UpdateTextureFromImage texture, image, frame`, `xt3d_UpdateTextureRecFromImage texture, x, y, image` (inside
  the DLL; the image's format converted to the texture's when they differ), `xt3d_LoadImageAnim(fileName)` ->
  image,frames (the image is the first frame; every frame stays in the bridge), `xt3d_ImageKernelConvolution image, numbers`.
- **Safety:** every handle table now gives each new handle a serial number (`xt_serial_<T>`). A GIF's frames live in
  the bridge's own record, kept while its handle lives (serial matches); the handle is an ordinary one-frame image.
  So nothing a script does to it can make a frame read past memory: an unloaded GIF whose slot is reused is refused
  frame 3, and `ImageFormat` to RGB and back still gives the real frame 3 (both tested in the DLL). (A first version
  compared data pointers; the advisor's review found that two Image calls can bring the old address back on a
  one-frame buffer, so it was changed before his rebuild.)
- **8 examples** (183 of 227): textures_gif_player, textures_image_kernel, textures_raw_data, models_first_person_maze,
  textures_image_processing (bytes out of the image and back into the texture through the script),
  textures_cellular_automata (the cells live in the script; 4 new lines a frame go up with UpdateTextureRec: raylib's
  way is 4 bridge calls a pixel), textures_screen_buffer (fire; only warm pixels are kept, rows built from ready-made
  black runs; xTalk random, not GetRandomValue a pixel), shaders_game_of_life (Random preset: 256 random rows made once,
  each tile built from rows picked at random, not 4 million GetRandomValue calls). Plan: 191 doable, 36 missing.
- **Python engine:** `numToByte` / `byteToNum` were missing; added (interp.py); `xtpy diff` agrees with LiveCode 9.6.3.
- **Checked here (new this round):** MSVC test build in `C:\xt3d\r5test` (629 exports, no warnings; `C:\xt3d` untouched;
  not deleted: he may delete it). **The new .lcb compiled with OXT-Beyond's own `Toolchain\lc-compile.exe`, and a test
  module RUN with its `lc-run.exe` against the r5test DLL** (in `C:\xt3d\r5test\lcrun`): 16 bytes in and out equal;
  too few / empty bytes refused; LoadImageAnim 6 frames; in a hidden window UpdateTexture reads back exact,
  UpdateTextureRec lands on the right pixels, an RGB image goes into an RGBA texture converted, frames switch, frame 6
  and outside rectangles refused, reused slot refused. All 183 examples pass the LiveCode compile/bridge/stand-in check;
  all 183 run hidden in Python with no script error; 10/10 xtalk_py test files pass; every new picture looked at against
  raylib's screenshots (the .png beside each .c). Also in real LiveCode 9.6.3 (WSL server, stand-in bridge): a
  script-built binary string (bytes 0, 128-159, 255, grown with `put after`) reaches an LCB `Data` parameter and comes
  back byte-exact through the same MCDataGetBytePtr / MCDataCreateWithBytes calls (a tiny LCB library compiled with
  OXT's lc-compile, loaded with `load extension`); the click-only branches ran there too (all 10 game-of-life presets,
  Random 19 ms, Draw mode; cellular automata preset and rule-bit clicks; the 8 image processes). Timed there (Linux,
  stand-in bridge, so not his machine): screen buffer 17 ms a frame, cellular automata 3.6 ms.
  **Not checked:** the Extension Builder in OXT-Beyond/LiveCode and the 8 in his window (lc-run is the same LCB VM, not the IDE).
- Not done: core_screen_recording (needs the msf_gif GIF writer: not raylib, not in the DLL). first_person_maze: the
  hidden run cannot walk (UpdateCamera reads the real keyboard); its wall map was checked by printing it from the bytes.
  It captures the mouse as raylib's does (DisableCursor; Esc ends the example and gives it back), unlike
  text_3d_drawing where he freed it: say if it should be free here too.
- Notes: game_of_life's Draw mode takes a borrowed texture handle each time the draw picture is made (a slot each;
  noted, like the other borrowed handles). Traps met: `bitAnd`/`bitXor` are operators (`a bitAnd b`), lower than `>`;
  `out` is reserved in LCB.

**His steps for round 5:** the same four: quit OXT-Beyond, build.bat (ends "exports 629 xt3d functions"),
Extension Builder > open `C:\xt3d\extension\xt3d.lcb` > Test (or Install), then the 8 in the Examples browser, best
in this order (each step tests one more piece): textures_gif_player and textures_image_kernel (handles only), then
textures_raw_data (bytes made in the script go in), then textures_image_processing (bytes out and back in), then the
rest. Also: delete the folder `C:\xt3d\r5test` (a test build with its own xt3d.lcb: never open that one).
The bridge folder is left on branch `bridge-calls-5`, so build.bat builds round 5.

## Round 4: DONE, MERGED + PUSHED (30 Nov late night, branch `bridge-calls-4` here AND in `xtalk_py`)

He built it and ran all 10 (30 Nov): "everything works". His one note, done: text_3d_drawing no longer locks the
mouse: after trying it, he commented out every cursor call, so the mouse is always free and visible (also in F3's
free camera). Found on the way: the Examples browser launcher does not re-read a script from disk when an example
is closed and opened again in the same session; restart the launcher to see a changed script.

Merged into master / main and pushed on his word.
- **6 helpers** (C in `xt3d_shim.c`, Python twins in `xtalk_py/xtalk/xt3d/helpers.py`; no new generated calls):
  `xt3d_LoadFontEx(fileName, fontSize, codepoints)` (number list, "" = the default 95; raylib's "NULL + count N" is the
  list 32..31+N, made in xTalk), `xt3d_LoadCodepoints(utf8Text)` (number list; the text result holds about 1100),
  `xt3d_FontGlyph(font, index)` (value,offsetX,offsetY,advanceX,recX,recY,recW,recH; index from GetGlyphIndex; ""
  outside the font), `xt3d_FontGetTexture(font)` (borrowed), `xt3d_LoadFontAtlas(fileName, fontSize, codepoints,
  fontType, padding, packMethod)` (LoadFileData + LoadFontData + GenImageFontAtlas + LoadTextureFromImage, glyphPadding 0
  as in raylib's SDF example), `xt3d_rlTexturedVertexList numbers` (rlTexCoord2f + rlVertex3f for every 5 numbers
  u,v,x,y,z: a string of 3D text is one call).
- **10 examples** (175 of 227): text_font_loading, textures_image_text, text_unicode_ranges, text_codepoints_loading,
  text_rectangle_bounds, text_inline_styling, text_unicode_emojis, text_font_sdf, text_font_filters, text_3d_drawing.
  Plan: 183 doable, 44 missing.
- **Why codepoint lists:** the Python engine has no `codepoint` chunk yet (LiveCode has); raylib's C steps through
  codepoints too, so the examples take `xt3d_LoadCodepoints` once and walk numbers. All non-ASCII text in the scripts is
  written as codepoint numbers (numToCodepoint + textEncode "UTF-8"), so the files stay plain ASCII.
- **Checked here:** MSVC test build in `C:\xt3d\r4test` (620 exports, no warnings; deleted after; `C:\xt3d` untouched).
  All 10 pass the LiveCode compile/bridge/stand-in check; all 175 examples run hidden in Python with no script error;
  9/9 xtalk_py test files pass; every picture looked at against raylib's (unicode ranges at range 2 is the same as
  raylib's screenshot, "?" where Noto Sans TC has no glyph). **Not checked:** the .lcb and the 10 in his xt3d window.
- Notes:
  - text_3d_drawing: about 480 glyph quads a frame. raylib's C spends ~15 rlgl calls a glyph; measured in the bench
    (LiveCode, round-3 DLL): 480 glyphs that way = 36 ms of bridge calls alone. So each string's quads are gathered as
    numbers and drawn with one xt3d_rlTexturedVertexList call (about 10 calls a string). Same picture (checked).
  - Checked in the real LiveCode bench too: UTF-8 bytes reach the DLL intact (GetCodepointCount of hiragana, an emoji
    and the Latin-1 letters whose UTF-8 bytes CP1252 lacks = 7, right).
  - .fnt fonts: raylib looks for the .fnt's picture beside it; xtExResource copies \\wsl$ files to the temporary
    folder one by one, so the examples fetch the picture first (text_font_loading, text_unicode_emojis).
  - text_font_filters and text_3d_drawing keep raylib's "drop a font file" line; dropped files come with round 7.
  - text_codepoints_loading: Left/Right move raylib's text pointer, which nothing on screen shows (the same in C).
  - Traps met: `tW` and `tw` are one variable (names ignore case); `by` is reserved; a one-line `if` before `else`.

**His steps for round 4:** the same four: quit OXT-Beyond, build.bat (ends "exports 620 xt3d functions"),
Extension Builder > open `C:\xt3d\extension\xt3d.lcb` > Test (or Install), then the 10 in the Examples browser.

## Round 3: DONE, MERGED + PUSHED (30 Nov late night; he built it and ran all 8: "all tests work!")

Branch `bridge-calls-3` here AND in `xtalk_py`, merged into master / main and pushed on his word.
- **38 more rl calls, generated** (added to `RLGL_WRAP` in `gen_xt3d.py`, exactly what the 8 examples call):
  framebuffers (rlLoadFramebuffer, rlEnable/DisableFramebuffer, rlFramebufferAttach, rlFramebufferComplete,
  rlUnloadFramebuffer, rlBindFramebuffer, rlBlitFramebuffer, rlActiveDrawBuffers), rlLoadTextureDepth, rlUnloadTexture,
  shaders (rlEnable/DisableShader, rlGetLocationUniform, rlSetUniformSampler, rlSetUniformMatrix), texture slots
  (rlActiveTextureSlot, rlEnable/DisableTexture), rlGetMatrixModelview/Projection, rlClearColor, rlClearScreenBuffers,
  rlEnable/DisableColorBlend, rlEnable/DisableDepthMask, rlViewport, rlGetFramebufferWidth/Height,
  rlGetCullDistanceNear/Far, rlLoadDrawQuad, rlLoadDrawCube, vertex arrays (rlEnable/DisableVertexArray,
  rlSetVertexAttribute, rlEnableVertexAttribute). Every signature checked in the 6.2 `rlgl.h`.
- **10 helpers** (C in `xt3d_shim.c`, Python twins in `xtalk_py/xtalk/xt3d/helpers.py`):
  - the four rl calls that take a data pointer: `xt3d_rlLoadTexture w, h, format, mipmaps` and
    `xt3d_rlLoadTextureCubemap size, format, mipmaps` (no data: what every example passes), `xt3d_rlSetUniform
    locIndex, numbers, uniformType`, `xt3d_rlLoadVertexBuffer numbers, dynamic`;
  - GL ids inside raylib's structs: `xt3d_ShaderGetId(shader)`, `xt3d_MeshGetVaoId(mesh)`, `xt3d_MeshSetVboId mesh,
    index, id`, `xt3d_RenderTextureFromIds(fbo, colourId, depthId, w, h)` (a render texture built by hand;
    UnloadRenderTexture frees the colour texture, the framebuffer and its depth attachment),
    `xt3d_RenderTextureGetDepth(target)` (borrowed, like RenderTextureGetTexture), `xt3d_TextureFromId(id, w, h,
    mipmaps, format)` (a view: UnloadTexture on it deletes the GL texture, so only for ids it should own).
- **8 examples** (165 of 227): shaders_vertex_displacement, shaders_depth_writing, shaders_depth_rendering,
  shaders_hybrid_rendering, shaders_shadowmap_rendering, shaders_deferred_rendering, shaders_lightmap_rendering,
  models_skybox_rendering. Plan: 175 doable now, 52 missing.
- **Checked here:** MSVC test build in `C:\xt3d_r3test` (614 exports, no warnings; `C:\xt3d` untouched; the temp
  folder could not be deleted from WSL, a safety rule: he deletes it). All 165 examples run hidden in the Python
  engine with no script error (`run_example_xt.py --all`). All 165 examples pass the LiveCode
  compile/bridge/stand-in check; all 9 xtalk_py test files pass; each new picture looked at against raylib's.
  Control runs with one call taken out: vertex displacement without rlSetUniformSampler loses the plane, shadowmap
  without rlEnableTexture is all shadow, lightmap without rlEnableVertexAttribute is one flat colour.
  **Not checked:** the .lcb in the Extension Builder and the 8 in his xt3d window.
- Deviations and findings:
  - depth_writing: the `depth_write.fs` raylib ships now writes `1 - blue` as depth (not `1 - depth`, as the C
    comment says), so purple is always in front; our picture follows the shader, raylib's screenshot is older.
  - hybrid_rendering: the C's camera orbits at the purple cube's top face (screenshot is from another camera).
  - lightmap: the extra buffer goes in `vboId[5]` (texcoords2); raylib's C writes slot 2, the normals buffer.
  - skybox: H swaps to the panorama path (raylib loads a dropped file: round 7). raylib 6.2 is built without HDR, so
    `dresden_square_2k.hdr` (CC0) is a 1024 x 512 PNG (`tools/hdr_to_png.py`); the panorama looks blocky up close
    (point filtering, as raylib's).
  - deferred: raylib's screenshot has a see-through background (clear colour 0,0,0,0); ours shows black.
  - Handle slots: the DLL outlives each example, and some handles are never released (the three deferred views,
    borrowed textures such as RenderTextureGetTexture/GetDepth, the lightmap's material: raylib's C does not unload
    it either). A few slots a run; noted, not fixed.
  - Not done: shaders_rlgl_compute (compute needs OpenGL 4.3, the 6.2 build is 3.3), models_point_rendering
    (mesh colour arrays: round 6).
- The survey (`tools/raylib_examples_survey.py`) now counts the four pointer helpers as covering their rl calls.

**His steps for round 3:** the same four: quit OXT-Beyond, build.bat (ends "exports 614 xt3d functions"),
Extension Builder > open `C:\xt3d\extension\xt3d.lcb` > Test (or Install in LiveCode and OXT-Beyond), then the 8
in the Examples browser. Also: delete the folder `C:\xt3d_r3test` (a test build).

## Round 2: DONE, MERGED + PUSHED (30 Nov night; he built it and tested all 11: "working flawlessly")

Branch `bridge-calls-2` in this repo AND in `xtalk_py` (not merged, not pushed; the bridge folder is left on it, so
build.bat builds round 2). His ExamplesBrowser_Launcher.exe and changed launcher stay uncommitted (files are added by
name, never with -A).
- **25 rlgl calls, generated** (not hand-written): `gen_xt3d.py` reads `rlgl.h` beside `raylib.h`, wraps only the
  names in `RLGL_WRAP` (exactly what the 11 examples call) and stops if one of them is not wrapped. `unsigned char` is
  now an int parameter (for rlColor4ub; it wrapped nothing else: 493 -> 518). Every signature is the same in the 6.2
  and 6.5 headers; mode numbers come from the 6.2 `rlgl.h` (RL_LINES 1, RL_TRIANGLES 4, RL_QUADS 7, RL_MODELVIEW
  5888, RL_PROJECTION 5889). Python side: `xtalk_py/tools/gen_xt3d_py.py` re-made `generated.py` (25 new).
- **Two helpers:** `xt3d_rlMultMatrixf m0..m15` (rlgl reads matf[k] as mk, checked in the 6.2 code) and
  `xt3d_rlVertexList dims, numbers` (many vertices in one call). Why: a bridge call costs 1 to 3.5 microseconds in
  LiveCode (measured in the bench with his round-1 DLL, 10,000 calls), and the xTalk maths per vertex costs more;
  shapes that never change are worked out once and drawn with one call (solar system: 1728 vertices a sphere;
  rectangle advanced: 20 -> 4 ms a frame in Python).
- **Checked here:** MSVC test build in a temp folder (566 exports, then deleted; C:\xt3d untouched). Python: a
  matrix-moved square drawn with rlMultMatrixf + rlVertexList; all 9 xtalk_py test files pass; all 157 examples pass
  the LiveCode compile/bridge/stand-in check and run hidden with no script error; each new picture looked at against
  the C (triangle drag, zoom toward the mouse, colour pick, cube faces checked corner by corner against both C
  functions, portal parallax from a side position, hot reload swapping shaders). **Not checked:** the .lcb and the 11
  in his xt3d window. raylib's own UpdateCamera (free camera in portal window) reads the real keyboard, so the hidden
  run cannot move it.
- Deviations: shaders_hot_reloading uses IsShaderValid (no shader id getter) and watches the file's text, not its
  date, so editing the file on \\wsl$ works; shapes_rectangle_advanced follows raylib's triangle path (the example
  is compiled without SUPPORT_QUADS_DRAW_MODE).
- Hidden-run trap: `--mouse` starts at 0,0; moving it onto a handle on the same frame the button goes down counts the
  whole jump as a drag. Place the mouse a few frames before pressing.

**His steps for round 2:** the same four: quit OXT-Beyond, build.bat (ends "exports 566 xt3d functions"), Extension
Builder > open `C:\xt3d\extension\xt3d.lcb` > Test (or Install, in both LiveCode and OXT-Beyond as he did for round 1),
then the 11 in the Examples browser.

Round 3 built 30 Nov late night (see the top).

## Round 1: DONE, MERGED + PUSHED (30 Nov late; he built it and tested all 14 in LiveCode and OXT-Beyond)

Branch `bridge-calls-1` in this repo AND in `xtalk_py` (not merged, not pushed). What is in it:
- **Three new calls** (C in `xt3d_shim.c` + `EXTRA` in `gen_xt3d.py`, generated files re-made; Python twins in
  `xtalk_py/xtalk/xt3d/helpers.py`): `xt3d_SetShaderValueV shader, loc, uniformType, numberList` (uniform arrays;
  count = numbers / components), `xt3d_ShaderSetLocation shader, locIndex, location` (sets `shader.locs[]`; never
  touches the default shader's table: the guard compares the `locs` pointer, because a shader that fails to load
  has id 0 and its own table), `xt3d_FontInfo(font)` -> baseSize,glyphCount,glyphPadding.
- **Checked here:** MSVC compiled the DLL with his Visual Studio into a temp folder (539 exports; `C:\xt3d` untouched;
  there is no gcc in WSL). Python: uniform arrays checked by drawing (vec3[4] + int[2]), the default-shader guard,
  FontInfo; all nine xtalk_py test files pass. **Not checked:** the `.lcb` loading in the Extension Builder and every
  example in LiveCode's xt3d window (his step). The Python engine runs raylib 6.5-dev, the DLL 6.2: a good Python
  picture is not proof for his build. Most likely to differ on 6.2: `LoadShader("", "")` as the default shader
  (cel shading's Z key) and `UpdateModelAnimationEx` (animation blending).
- **14 examples built** (146 of 227 now): text_font_spritefont, text_sprite_fonts, text_animations,
  textures_image_drawing, core_directory_files, shaders_basic_lighting, shaders_fog_rendering, shaders_simple_mask,
  shaders_palette_switch, shaders_cel_shading, shaders_normalmap_rendering, shaders_lights_bloom, models_loading_vox,
  models_animation_blending. Each: LiveCode 9.6.3 compile + bridge check + stand-in run, hidden Python run with the
  picture looked at against the C. All 146 pass both checks. New shared parts: `_parts/_lights.xtinc` (rlights.h),
  `xtGuiListView` and right-to-left progress bar in `_gui.xtinc`. Shader files copied into resources (zlib).
- **Proof that ShaderSetLocation works:** control runs with the call taken out: shaders_simple_mask loses its mask
  (solid plasma) and shaders_normalmap_rendering its lighting; with it both match raylib. shaders_fog_rendering looks
  the same either way (raylib already finds `matModel`/`viewPos` by their default names), so it proves nothing.
- **Fixed after the advisor's review:** LiveCode 9.6.3 shares a script local only with handlers BELOW its `local`
  line (measured; a handler above gets its own empty variable). `_lights.xtinc` now goes above the example's own
  part, and examples ask `xtGuiOpenBox()` instead of reading `sGuiOpen`. The Python engine shares them either way
  (logged in ISSUES). core_directory_files keeps paths with "/" (raylib answers `C:\...` on Windows).
- Noticed, not fixed: `text_words_alignment` and `core_text_file_loading` call `xt3d_GetFontDefault()` every frame,
  and each call makes a new handle (the table grows; the font is not copied on the GPU). The new examples take it once.
- After his rebuild: add the three calls to `xtalk_py/tests/xt3d_cases.txt` so they get golden answers from the real bridge.

**His steps for round 1** (plain words; the same four as below):
1. Quit OXT-Beyond.
2. Double-click `build.bat` (in this folder: `\\wsl$\Ubuntu\home\igame3d\projects\xt3D_Raylib_Livecode_Bridge\build.bat`).
   It should end with "OK ... exports 539 xt3d functions". It builds from this folder as it is; the folder was
   left on the round-1 branch (30 Nov evening), so it builds round 1 and the browser shows the 14 new examples.
3. OXT-Beyond: Tools > Extension Builder > open `C:\xt3d\extension\xt3d.lcb` > Test.
4. Examples browser: run the 14 above. Tell Claude anything that looks different from raylib's picture.

## Where it stood before round 1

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
| 7 | dropped files as lines (built 1 Dec: 2 new + 3 drops added; plan 202 doable) | 56 |
| 8 | point lists (splines, strips), hashes + Base64, music looping, DrawMeshInstanced (transform sets), material map values (merged + pushed 1 Dec) | plan 209 doable, 198 built |
| 9 | skeleton poses: bones, bind/keyframe poses, model material for DrawMesh, bone matrices (+ raymath in xTalk) (merged + pushed + tested 1 Dec) | plan 212 doable, 201 built |
| 10 | automation events: lists, record, export, play one event (built 1 Dec, branch) | plan 213 doable, 202 built |
| later | audio streams (callbacks cannot reach xTalk), VR | the rest, one by one |

**Rounds 1-6 are built, tested by him, merged and pushed (round 6: 1 Dec). Round 7 (dropped files) tested by him, merged + pushed 1 Dec. Round 8 (cheap bundle, his pick) built, merged + pushed 1 Dec, tested by him ("ran perfectly"). Round 9 = skeleton poses, tested by him, merged + pushed 1 Dec.** Next after it: the `later` row, one by one, asking him first. Ask the owner first: new bridge calls change the extension and need his rebuild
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
