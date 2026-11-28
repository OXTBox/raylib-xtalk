script "shapes_mouse_trail"
-- ===========================================================================================
-- shapes_mouse_trail: our xTalk version of the raylib example "shapes_mouse_trail" (shapes/shapes_mouse_trail.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a trail of fading, shrinking circles behind the mouse.
-- Keys: move the mouse.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_mouse_trail
--
-- Original example: raylib [shapes] example "shapes_mouse_trail"
--   Copyright (c) 2025 Balamurugan R (@Bala050814), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes mouse trail - Esc in the raylib window ends it"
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

constant kTrail = 30

local sTrailA   -- sTrailA[1] is the newest position "x,y"; sTrailA[kTrail] the oldest

on xtExSetup
   local i
   xt3d_InitWindow 800, 450, "raylib [shapes] example - mouse trail (xTalk)"
   xt3d_ClearWindowState 128
   repeat with i = 1 to kTrail
      put "0,0" into sTrailA[i]
   end repeat
end xtExSetup

on xtExUpdate
   local i
   repeat with i = kTrail down to 2
      put sTrailA[i - 1] into sTrailA[i]
   end repeat
   put xt3d_GetMousePosition() into sTrailA[1]
end xtExUpdate

on xtExDraw
   local i, tP, tRatio, tMouse
   xt3d_ClearBackground 0,0,0,255   -- BLACK
   repeat with i = 1 to kTrail
      put sTrailA[i] into tP
      if item 1 of tP is not 0 or item 2 of tP is not 0 then
         put (kTrail - (i - 1)) / kTrail into tRatio
         -- Fade(SKYBLUE, ratio*0.5 + 0.5): SKYBLUE 102,191,255 with alpha cut to a whole number
         xt3d_DrawCircleV item 1 of tP, item 2 of tP, 15 * tRatio, 102,191,255, trunc(255 * (tRatio * 0.5 + 0.5))
      end if
   end repeat
   put xt3d_GetMousePosition() into tMouse
   xt3d_DrawCircleV item 1 of tMouse, item 2 of tMouse, 15, 255,255,255,255   -- WHITE
   xt3d_DrawText "Move the mouse to see the trail effect!", 10, 450 - 30, 20, 200,200,200,255   -- LIGHTGRAY
end xtExDraw

on xtExFree
end xtExFree
