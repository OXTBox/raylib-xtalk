script "core_window_flags"
-- ===========================================================================================
-- core_window_flags: our xTalk version of the raylib example "core_window_flags" (core/core_window_flags.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: raylib's window states switched on and off while a ball bounces: full screen, resizable, no frame, hidden, minimized, maximized, unfocused, always on top, always run, vsync, borderless; each line says on or off.
-- Keys: F full screen, R resizable, D no frame (undecorated), H hide for 3 seconds, N minimize for 3 seconds, M maximize / restore, U unfocused, T always on top, A always run, V vsync, B borderless windowed. N: raylib stops inside EndDrawing while its window is minimized (unless "always run" is on), which would hold LiveCode too; so ours turns "always run" on for those 3 seconds and off again after (the C example does not).
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_window_flags
--
-- Original example: raylib [core] example "core_window_flags"
--   Copyright (c) 2020-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core window flags - Esc in the raylib window ends it"
   set the rect of me to 200,32,700,92
   xtExStart
end openStack

on closeStack
   xtExStop
end closeStack

on closeStackRequest
   xtExStop
   set the destroyStack of me to true
   close stack (the mainStack of me)
end closeStackRequest

on xtExStart
   if sRunning is true then exit xtExStart
   if not xtExBridgeReady() then exit xtExStart
   xtExSetup
   put true into sRunning
   xtExFrame
end xtExStart

on xtExStop
   xtExCancelPending
   if sRunning is not true then exit xtExStop
   put false into sRunning
   xtExFree
   xt3d_CloseWindow
end xtExStop

on xtExFrame
   if sRunning is not true then exit xtExFrame
   if xt3d_WindowShouldClose() then
      xtExStop
      exit xtExFrame
   end if
   xtExUpdate
   xt3d_BeginDrawing
   xtExDraw
   xt3d_EndDrawing
   send "xtExFrame" to me in kFrameMS milliseconds
end xtExFrame

-- the xt3d extension is there, and no other raylib window is open
function xtExBridgeReady
   local tErr
   xtExLoadXt3d
   try
      get xt3d_Version()
   catch tErr
      answer "The xt3d extension is not loaded." & return & \
            "Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test, then open this stack again."
      return false
   end try
   if xt3d_IsWindowReady() then
      answer "An xt3d window is already open (the test bench view or another example)." & return & \
            "Stop it first, then type  xtExStart  in the Message Box."
      return false
   end if
   return true
end xtExBridgeReady

-- in a standalone, load xt3d from where build.bat installs it (the IDE's Extension Builder does it otherwise)
command xtExLoadXt3d
   local tErr
   if the environment is "development" then exit xtExLoadXt3d
   if the loadedExtensions contains "org.xtalk.raylibxtalk" or the loadedExtensions contains "org.xtalk.xtbridge" then exit xtExLoadXt3d
   try
      set the revLibraryMapping["xt3d"] to "C:/xt3d/extension/code/x86_64-win32/xt3d.dll"
      load extension from file "C:/xt3d/extension/module.2.lcm" with resource path "C:/xt3d/extension"
   catch tErr
   end try
end xtExLoadXt3d

-- cancel this stack's queued frames, so nothing keeps running after it stops
command xtExCancelPending
   local tLine, tLong
   put the long name of me into tLong
   repeat for each line tLine in the pendingMessages
      if item 4 to -1 of tLine contains tLong then cancel item 1 of tLine
   end repeat
end xtExCancelPending

-------------------------------------------------------------------------- this example

constant kRadius = 20
-- FLAG_ numbers
constant kFull = 2
constant kResizable = 4
constant kUndecorated = 8
constant kTransparent = 16
constant kMsaa = 32
constant kVsync = 64
constant kHidden = 128
constant kAlwaysRun = 256
constant kMinimized = 512
constant kMaximized = 1024
constant kUnfocused = 2048
constant kTopmost = 4096
constant kHighDpi = 8192
constant kBorderless = 32768

local sBallX, sBallY, sSpeedX, sSpeedY, sFrames, sRunForMin, sMinSeen

-- a flag on or off
command xtToggleState pFlag
   if xt3d_IsWindowState(pFlag) then
      xt3d_ClearWindowState pFlag
   else
      xt3d_SetWindowState pFlag
   end if
end xtToggleState

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [core] example - window flags (xTalk)"
   xt3d_ClearWindowState kHidden
   put xt3d_GetScreenWidth() / 2 into sBallX
   put xt3d_GetScreenHeight() / 2 into sBallY
   put 5 into sSpeedX
   put 4 into sSpeedY
   put 0 into sFrames
   put false into sRunForMin
   put false into sMinSeen
end xtExSetup

on xtExUpdate
   if xt3d_IsKeyPressed(70) then xt3d_ToggleFullscreen   -- F; changes the window size when scaling
   if xt3d_IsKeyPressed(82) then xtToggleState kResizable   -- R
   if xt3d_IsKeyPressed(68) then xtToggleState kUndecorated   -- D
   if xt3d_IsKeyPressed(72) then   -- H
      if not xt3d_IsWindowState(kHidden) then xt3d_SetWindowState kHidden
      put 0 into sFrames
   end if
   if xt3d_IsWindowState(kHidden) then
      add 1 to sFrames
      if sFrames >= 240 then xt3d_ClearWindowState kHidden   -- shows again after 3 seconds
   end if
   if xt3d_IsKeyPressed(78) then   -- N
      if not xt3d_IsWindowState(kMinimized) then
         -- ours: keep frames coming while minimized (else EndDrawing waits for a window event, and LiveCode with it)
         if not xt3d_IsWindowState(kAlwaysRun) then
            xt3d_SetWindowState kAlwaysRun
            put true into sRunForMin
         end if
         xt3d_MinimizeWindow
      end if
      put 0 into sFrames
   end if
   if xt3d_IsWindowState(kMinimized) then
      put true into sMinSeen
      add 1 to sFrames
      if sFrames >= 240 then
         xt3d_RestoreWindow   -- back after 3 seconds
         put 0 into sFrames
      end if
   else if sRunForMin and sMinSeen then
      -- only once the window WAS minimized and is back (the flag may come a frame after MinimizeWindow)
      xt3d_ClearWindowState kAlwaysRun   -- as it was before N
      put false into sRunForMin
      put false into sMinSeen
   end if
   if xt3d_IsKeyPressed(77) then   -- M
      if xt3d_IsWindowState(kMaximized) then
         xt3d_RestoreWindow
      else
         xt3d_MaximizeWindow
      end if
   end if
   if xt3d_IsKeyPressed(85) then xtToggleState kUnfocused   -- U
   if xt3d_IsKeyPressed(84) then xtToggleState kTopmost   -- T
   if xt3d_IsKeyPressed(65) then   -- A
      xtToggleState kAlwaysRun
      put false into sRunForMin   -- the user chose: N leaves it alone
      put false into sMinSeen
   end if
   if xt3d_IsKeyPressed(86) then xtToggleState kVsync   -- V
   if xt3d_IsKeyPressed(66) then xt3d_ToggleBorderlessWindowed   -- B

   add sSpeedX to sBallX
   add sSpeedY to sBallY
   if sBallX >= xt3d_GetScreenWidth() - kRadius or sBallX <= kRadius then multiply sSpeedX by -1
   if sBallY >= xt3d_GetScreenHeight() - kRadius or sBallY <= kRadius then multiply sSpeedY by -1
end xtExUpdate

-- one line of the list: lime when the flag is on, maroon when off
command xtFlagLine pFlag, pY, pOn, pOff
   if xt3d_IsWindowState(pFlag) then
      xt3d_DrawText pOn, 10, pY, 10, 0,158,47,255   -- LIME
   else
      xt3d_DrawText pOff, 10, pY, 10, 190,33,55,255   -- MAROON
   end if
end xtFlagLine

on xtExDraw
   local tMouse
   if xt3d_IsWindowState(kTransparent) then
      xt3d_ClearBackground 0,0,0,0   -- BLANK
   else
      xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   end if
   xt3d_DrawCircleV sBallX, sBallY, kRadius, 190,33,55,255   -- MAROON
   xt3d_DrawRectangleLinesEx 0, 0, xt3d_GetScreenWidth(), xt3d_GetScreenHeight(), 4, 245,245,245,255
   put xt3d_GetMousePosition() into tMouse
   xt3d_DrawCircleV item 1 of tMouse, item 2 of tMouse, 10, 0,82,172,255   -- DARKBLUE
   xt3d_DrawFPS 10, 10
   xt3d_DrawText format("Screen Size: [%d, %d]", xt3d_GetScreenWidth(), xt3d_GetScreenHeight()), 10, 40, 10, 0,228,48,255   -- GREEN

   xt3d_DrawText "Following flags can be set after window creation:", 10, 60, 10, 130,130,130,255   -- GRAY
   xtFlagLine kFull, 80, "[F] FLAG_FULLSCREEN_MODE: on", "[F] FLAG_FULLSCREEN_MODE: off"
   xtFlagLine kResizable, 100, "[R] FLAG_WINDOW_RESIZABLE: on", "[R] FLAG_WINDOW_RESIZABLE: off"
   xtFlagLine kUndecorated, 120, "[D] FLAG_WINDOW_UNDECORATED: on", "[D] FLAG_WINDOW_UNDECORATED: off"
   xtFlagLine kHidden, 140, "[H] FLAG_WINDOW_HIDDEN: on", "[H] FLAG_WINDOW_HIDDEN: off (hides for 3 seconds)"
   xtFlagLine kMinimized, 160, "[N] FLAG_WINDOW_MINIMIZED: on", "[N] FLAG_WINDOW_MINIMIZED: off (restores after 3 seconds)"
   xtFlagLine kMaximized, 180, "[M] FLAG_WINDOW_MAXIMIZED: on", "[M] FLAG_WINDOW_MAXIMIZED: off"
   xtFlagLine kUnfocused, 200, "[G] FLAG_WINDOW_UNFOCUSED: on", "[U] FLAG_WINDOW_UNFOCUSED: off"   -- [G]: as raylib's C
   xtFlagLine kTopmost, 220, "[T] FLAG_WINDOW_TOPMOST: on", "[T] FLAG_WINDOW_TOPMOST: off"
   xtFlagLine kAlwaysRun, 240, "[A] FLAG_WINDOW_ALWAYS_RUN: on", "[A] FLAG_WINDOW_ALWAYS_RUN: off"
   xtFlagLine kVsync, 260, "[V] FLAG_VSYNC_HINT: on", "[V] FLAG_VSYNC_HINT: off"
   xtFlagLine kBorderless, 280, "[B] FLAG_BORDERLESS_WINDOWED_MODE: on", "[B] FLAG_BORDERLESS_WINDOWED_MODE: off"

   xt3d_DrawText "Following flags can only be set before window creation:", 10, 320, 10, 130,130,130,255
   xtFlagLine kHighDpi, 340, "FLAG_WINDOW_HIGHDPI: on", "FLAG_WINDOW_HIGHDPI: off"
   xtFlagLine kTransparent, 360, "FLAG_WINDOW_TRANSPARENT: on", "FLAG_WINDOW_TRANSPARENT: off"
   xtFlagLine kMsaa, 380, "FLAG_MSAA_4X_HINT: on", "FLAG_MSAA_4X_HINT: off"
end xtExDraw

on xtExFree
end xtExFree
