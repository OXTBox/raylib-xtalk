script "shapes_math_angle_rotation"
-- ===========================================================================================
-- shapes_math_angle_rotation: our xTalk version of the raylib example "shapes_math_angle_rotation" (shapes/shapes_math_angle_rotation.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: lines at 0, 30, 60 and 90 degrees (y points down, so angles turn clockwise), and one turning line.
-- Keys: none.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_math_angle_rotation
--
-- Original example: raylib [shapes] example "shapes_math_angle_rotation"
--   Copyright (c) 2025 Kris (@krispy-snacc), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes math angle rotation - Esc in the raylib window ends it"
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

constant kLength = 150

local sAngle

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shapes] example - math angle rotation (xTalk)"
   xt3d_ClearWindowState 128
   put 0 into sAngle
end xtExSetup

on xtExUpdate
   add 1 to sAngle   -- a degree a frame
   if sAngle >= 360 then subtract 360 from sAngle
end xtExUpdate

on xtExDraw
   local i, tDeg, tRad, tC, tColors, tAnim
   -- GREEN, ORANGE, BLUE, MAGENTA
   put "0,228,48,255|255,161,0,255|0,121,241,255|255,0,255,255" into tColors
   xt3d_ClearBackground 255,255,255,255   -- WHITE
   xt3d_DrawText "Fixed angles + rotating line", 10, 10, 20, 200,200,200,255   -- LIGHTGRAY
   repeat with i = 1 to 4
      put (i - 1) * 30 into tDeg
      put tDeg * pi / 180 into tRad
      set the itemDelimiter to "|"
      put item i of tColors into tC
      set the itemDelimiter to ","
      xt3d_DrawLineEx 400, 225, 400 + cos(tRad) * kLength, 225 + sin(tRad) * kLength, 5, \
            item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC
      -- raylib reads text as UTF-8: the degree sign goes as its two UTF-8 bytes
      xt3d_DrawText tDeg & textEncode(numToCodepoint(176), "UTF-8"), trunc(400 + cos(tRad) * (kLength + 20)), \
            trunc(225 + sin(tRad) * (kLength + 20)), 20, item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC
   end repeat
   put sAngle * pi / 180 into tRad
   put xt3d_ColorFromHSV(sAngle mod 360, 0.8, 0.9) into tAnim
   xt3d_DrawLineEx 400, 225, 400 + cos(tRad) * kLength, 225 + sin(tRad) * kLength, 5, \
         item 1 of tAnim, item 2 of tAnim, item 3 of tAnim, item 4 of tAnim
end xtExDraw

on xtExFree
end xtExFree
