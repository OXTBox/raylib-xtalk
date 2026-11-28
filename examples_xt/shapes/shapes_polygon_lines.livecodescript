script "shapes_polygon_lines"
-- ===========================================================================================
-- shapes_polygon_lines: our xTalk version of the raylib example "shapes_polygon_lines" (shapes/shapes_polygon_lines.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: outlines of rectangles, circles and polygons with 3 to 10 sides at any thickness: they should line up.
-- Keys: Up/Down make the lines thicker or thinner.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_polygon_lines
--
-- Original example: raylib [shapes] example "shapes_polygon_lines"
--   Copyright (c) 2026 Matthew Roush (@MatthewRoush), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes polygon lines - Esc in the raylib window ends it"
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

constant kKeyUp = 265
constant kKeyDown = 264

local sThick, sRotation

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shapes] example - polygon lines (xTalk)"
   xt3d_ClearWindowState 128
   put 2 into sThick
   put 0 into sRotation
end xtExSetup

on xtExUpdate
   if xt3d_IsKeyPressed(kKeyUp) then add 1 to sThick
   if xt3d_IsKeyPressed(kKeyDown) then subtract 1 from sThick
   put max(1, min(60, sThick)) into sThick
   add (360 / 10) * xt3d_GetFrameTime() to sRotation   -- a turn in 10 seconds
end xtExUpdate

on xtExDraw
   local tSides, tX, tY
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawText format("thick = %d", sThick), 10, 280, 20, 0,158,47,255   -- LIME
   xt3d_DrawText "These should look identical!", 10, 10, 20, 190,33,55,255   -- MAROON
   xt3d_DrawRectangle 10, 40, 50, 50, 200,200,200,255   -- LIGHTGRAY
   xt3d_DrawRectangleLinesEx 10, 40, 50, 50, sThick, 230,41,55,255   -- RED
   xt3d_DrawCircle 95, 65, 25, 200,200,200,255
   xt3d_DrawCircleLinesEx 95, 65, 25, sThick, 230,41,55,255
   xt3d_DrawText "DrawRectangleLinesEx() and DrawCircleLinesEx()", 130, 60, 10, 0,0,0,255
   xt3d_DrawPoly 35, 125, 4, 35.355, 45, 200,200,200,255
   xt3d_DrawPolyLinesEx 35, 125, 4, 35.355, 45, sThick, 230,41,55,255
   xt3d_DrawPoly 95, 125, 36, 25, 0, 200,200,200,255
   xt3d_DrawPolyLinesEx 95, 125, 36, 25, 0, sThick, 230,41,55,255
   xt3d_DrawText "DrawPolyLinesEx()", 130, 120, 10, 0,0,0,255
   repeat with tSides = 3 to 10   -- two rows of four, turning
      put 290 + ((tSides - 3) mod 4) * 140 into tX
      put 220 + ((tSides - 3) div 4) * 140 into tY
      xt3d_DrawPoly tX, tY, tSides, 60, sRotation, 200,200,200,255
      xt3d_DrawPolyLinesEx tX, tY, tSides, 60, sRotation, sThick, 0,121,241,255   -- BLUE
   end repeat
end xtExDraw

on xtExFree
end xtExFree
