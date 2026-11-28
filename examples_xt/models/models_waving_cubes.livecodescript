script "models_waving_cubes"
-- ===========================================================================================
-- models_waving_cubes: our xTalk version of the raylib example "models_waving_cubes" (models/models_waving_cubes.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: 15 x 15 x 15 cubes in rainbow colours, waving and breathing while the camera circles them.
-- Keys: none. (3375 cubes a frame: in LiveCode this one runs slower than in C.)
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py models_waving_cubes
--
-- Original example: raylib [models] example "models_waving_cubes"
--   Copyright (c) 2019-2025 Codecat (@codecat) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib models waving cubes - Esc in the raylib window ends it"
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

constant kBlocks = 15

local sCamera, sHueA   -- sHueA[x+y+z] = the colour "r,g,b,a" (only 43 different sums, so made once)

on xtExSetup
   local i
   xt3d_InitWindow 800, 450, "raylib [models] example - waving cubes (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(30, 20, 30, 0, 0, 0, 0, 1, 0, 70, 0) into sCamera
   repeat with i = 0 to 3 * (kBlocks - 1)
      put xt3d_ColorFromHSV((i * 18) mod 360, 0.75, 0.9) into sHueA[i]
   end repeat
end xtExSetup

on xtExUpdate
   local tTime
   put xt3d_GetTime() * 0.3 into tTime
   xt3d_CameraSet sCamera, cos(tTime) * 40, 20, sin(tTime) * 40, 0, 0, 0, 0, 1, 0, 70, 0
end xtExUpdate

on xtExDraw
   local x, y, z, tTime, tScale, tBlock, tScatter, tSize, tC, tHalf, tPX, tPY, tPZ
   put xt3d_GetTime() into tTime
   put (2 + sin(tTime)) * 0.7 into tScale
   put kBlocks / 2 into tHalf
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xt3d_DrawGrid 10, 5
   repeat with x = 0 to kBlocks - 1
      repeat with y = 0 to kBlocks - 1
         repeat with z = 0 to kBlocks - 1
            put (x + y + z) / 30 into tBlock
            put sin(tBlock * 20 + tTime * 4) into tScatter
            put (2.4 - tScale) * tBlock into tSize
            put sHueA[x + y + z] into tC
            put (x - tHalf) * tScale * 3 + tScatter into tPX
            put (y - tHalf) * tScale * 2 + tScatter into tPY
            put (z - tHalf) * tScale * 3 + tScatter into tPZ
            xt3d_DrawCube tPX, tPY, tPZ, tSize, tSize, tSize, item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC
         end repeat
      end repeat
   end repeat
   xt3d_EndMode3D
   xt3d_DrawFPS 10, 10
end xtExDraw

on xtExFree
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sCamera
end xtExFree
