script "core_delta_time"
-- ===========================================================================================
-- core_delta_time: our xTalk version of the raylib example "core_delta_time" (core/core_delta_time.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: moving by frame time (red) against moving a fixed step a frame (blue), at a frame rate you choose.
-- Keys: mouse wheel changes the frame rate (0 = as fast as it goes), R puts both circles back.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_delta_time
--
-- Original example: raylib [core] example "core_delta_time"
--   Copyright (c) 2025 Robin (@RobinsAviary), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core delta time - Esc in the raylib window ends it"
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

-- (this example has its own xtExFrame: in its part below)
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

constant kSpeed = 10
constant kRadius = 32
constant kKeyR = 82

local sFps, sFrameMS, sDeltaX, sFrameX

-- the frame rate is this loop's send interval here (raylib's SetTargetFPS would wait inside EndDrawing and
-- hold LiveCode), so this example's frame replaces the shared one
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
   send "xtExFrame" to me in sFrameMS milliseconds
end xtExFrame

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [core] example - delta time (xTalk)"
   xt3d_ClearWindowState 128
   put 60 into sFps
   put 1000 div sFps into sFrameMS
   put 0 into sDeltaX
   put 0 into sFrameX
end xtExSetup

on xtExUpdate
   local tWheel
   put xt3d_GetMouseWheelMove() into tWheel
   if tWheel is not 0 then
      put max(0, sFps + trunc(tWheel)) into sFps
      if sFps is 0 then
         put 0 into sFrameMS
      else
         put 1000 div sFps into sFrameMS
      end if
   end if
   add xt3d_GetFrameTime() * 6 * kSpeed to sDeltaX   -- the same speed whatever the frame rate
   add 0.1 * kSpeed to sFrameX                       -- faster with more frames
   if sDeltaX > 800 then put 0 into sDeltaX
   if sFrameX > 800 then put 0 into sFrameX
   if xt3d_IsKeyPressed(kKeyR) then
      put 0 into sDeltaX
      put 0 into sFrameX
   end if
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawCircleV sDeltaX, 450 / 3, kRadius, 230,41,55,255   -- RED
   xt3d_DrawCircleV sFrameX, 450 * 2 / 3, kRadius, 0,121,241,255   -- BLUE
   if sFps <= 0 then
      xt3d_DrawText format("FPS: unlimited (%i)", xt3d_GetFPS()), 10, 10, 20, 80,80,80,255   -- DARKGRAY
   else
      xt3d_DrawText format("FPS: %i (target: %i)", xt3d_GetFPS(), sFps), 10, 10, 20, 80,80,80,255
   end if
   xt3d_DrawText format("Frame time: %02.02f ms", xt3d_GetFrameTime() * 1000), 10, 30, 20, 80,80,80,255
   xt3d_DrawText "Use the scroll wheel to change the fps limit, r to reset", 10, 50, 20, 80,80,80,255
   xt3d_DrawText "FUNC: x += GetFrameTime()*speed", 10, 90, 20, 230,41,55,255
   xt3d_DrawText "FUNC: x += speed", 10, 240, 20, 0,121,241,255
end xtExDraw

on xtExFree
end xtExFree
