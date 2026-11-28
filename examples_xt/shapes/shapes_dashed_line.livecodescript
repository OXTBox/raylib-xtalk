script "shapes_dashed_line"
-- ===========================================================================================
-- shapes_dashed_line: our xTalk version of the raylib example "shapes_dashed_line" (shapes/shapes_dashed_line.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a dashed line from a corner to the mouse, dash and gap lengths you set.
-- Keys: Up/Down dash length, Left/Right gap length, C next colour; move the mouse.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_dashed_line
--
-- Original example: raylib [shapes] example "shapes_dashed_line"
--   Copyright (c) 2025 Luís Almeida (@luis605), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes dashed line - Esc in the raylib window ends it"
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

constant kKeyRight = 262
constant kKeyLeft = 263
constant kKeyDown = 264
constant kKeyUp = 265
constant kKeyC = 67

local sEndX, sEndY, sDash, sGap, sColorA, sColor

on xtExSetup
   local i, tList
   xt3d_InitWindow 800, 450, "raylib [shapes] example - dashed line (xTalk)"
   xt3d_ClearWindowState 128
   put 780 into sEndX
   put 400 into sEndY
   put 25 into sDash
   put 15 into sGap
   -- RED ORANGE GOLD GREEN BLUE VIOLET PINK BLACK
   put "230,41,55|255,161,0|255,203,0|0,228,48|0,121,241|135,60,190|255,109,194|0,0,0" into tList
   set the itemDelimiter to "|"
   repeat with i = 1 to 8
      put item i of tList & ",255" into sColorA[i - 1]
   end repeat
   set the itemDelimiter to ","
   put 0 into sColor
end xtExSetup

on xtExUpdate
   put xt3d_GetMouseX() into sEndX
   put xt3d_GetMouseY() into sEndY
   if xt3d_IsKeyDown(kKeyUp) then add 1 to sDash
   if xt3d_IsKeyDown(kKeyDown) and sDash > 1 then subtract 1 from sDash
   if xt3d_IsKeyDown(kKeyRight) then add 1 to sGap
   if xt3d_IsKeyDown(kKeyLeft) and sGap > 1 then subtract 1 from sGap
   if xt3d_IsKeyPressed(kKeyC) then put (sColor + 1) mod 8 into sColor
end xtExUpdate

on xtExDraw
   local tC
   put sColorA[sColor] into tC
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawLineDashed 20, 50, sEndX, sEndY, trunc(sDash), trunc(sGap), item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC
   xt3d_DrawRectangle 5, 5, 265, 95, 102,191,255,127   -- Fade(SKYBLUE, 0.5)
   xt3d_DrawRectangleLines 5, 5, 265, 95, 0,121,241,255   -- BLUE
   xt3d_DrawText "CONTROLS:", 15, 15, 10, 0,0,0,255
   xt3d_DrawText "UP/DOWN: Change Dash Length", 15, 35, 10, 0,0,0,255
   xt3d_DrawText "LEFT/RIGHT: Change Space Length", 15, 55, 10, 0,0,0,255
   xt3d_DrawText "C: Cycle Color", 15, 75, 10, 0,0,0,255
   xt3d_DrawText format("Dash: %.0f | Space: %.0f", sDash, sGap), 15, 115, 10, 80,80,80,255   -- DARKGRAY
   xt3d_DrawFPS 800 - 80, 10
end xtExDraw

on xtExFree
end xtExFree
