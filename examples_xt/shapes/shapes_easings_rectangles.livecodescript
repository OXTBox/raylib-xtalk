script "shapes_easings_rectangles"
-- ===========================================================================================
-- shapes_easings_rectangles: our xTalk version of the raylib example "shapes_easings_rectangles" (shapes/shapes_easings_rectangles.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a grid of squares shrinking (circular ease out) while turning once (linear), all together.
-- Keys: Space plays it again at the end.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_easings_rectangles
--
-- Original example: raylib [shapes] example "shapes_easings_rectangles"
--   Copyright (c) 2014-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes easings rectangles - Esc in the raylib window ends it"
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

constant kSize = 50
constant kPlay = 240   -- frames: 4 seconds
constant kKeySpace = 32

local sFrames, sState, sW, sH, sRotation   -- every square has the same size, so one width and height do

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shapes] example - easings rectangles (xTalk)"
   xt3d_ClearWindowState 128
   put 0 into sFrames
   put 0 into sState
   put kSize into sW
   put kSize into sH
   put 0 into sRotation
end xtExSetup

-- reasings.h: circular ease out and linear (pT time, pB start, pC change, pD duration)
function xtExCircOut pT, pB, pC, pD
   put pT / pD - 1 into pT
   return pC * sqrt(max(0, 1 - pT * pT)) + pB
end xtExCircOut

on xtExUpdate
   if sState is 0 then
      add 1 to sFrames
      put max(0, xtExCircOut(sFrames, kSize, -kSize, kPlay)) into sH
      put max(0, xtExCircOut(sFrames, kSize, -kSize, kPlay)) into sW
      if sH = 0 and sW = 0 then put 1 into sState
      put 360 * sFrames / kPlay into sRotation   -- EaseLinearIn
   else if sState is 1 and xt3d_IsKeyPressed(kKeySpace) then
      put 0 into sFrames
      put kSize into sW
      put kSize into sH
      put 0 into sState
   end if
end xtExUpdate

on xtExDraw
   local x, y
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   if sState is 0 then
      repeat with y = 0 to 450 div kSize - 1
         repeat with x = 0 to 800 div kSize - 1
            xt3d_DrawRectanglePro kSize / 2 + kSize * x, kSize / 2 + kSize * y, sW, sH, sW / 2, sH / 2, sRotation, \
                  230,41,55,255   -- RED
         end repeat
      end repeat
   else
      xt3d_DrawText "PRESS [SPACE] TO PLAY AGAIN!", 240, 200, 20, 130,130,130,255   -- GRAY
   end if
end xtExDraw

on xtExFree
end xtExFree
