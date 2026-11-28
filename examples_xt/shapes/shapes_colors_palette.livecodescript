script "shapes_colors_palette"
-- ===========================================================================================
-- shapes_colors_palette: our xTalk version of the raylib example "shapes_colors_palette" (shapes/shapes_colors_palette.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: raylib's 21 named colours as squares; the one under the mouse shows its name.
-- Keys: hold Space to see every name; move the mouse over a square.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_colors_palette
--
-- Original example: raylib [shapes] example "shapes_colors_palette"
--   Copyright (c) 2014-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes colors palette - Esc in the raylib window ends it"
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

constant kColors = 21
constant kKeySpace = 32

local sColorA, sNameA, sRecA, sHover   -- [i] = "r,g,b,a" / the name / "x,y" (each square is 100 x 100)

on xtExSetup
   local i, tList
   xt3d_InitWindow 800, 450, "raylib [shapes] example - colors palette (xTalk)"
   xt3d_ClearWindowState 128
   put "DARKGRAY 80,80,80|MAROON 190,33,55|ORANGE 255,161,0|DARKGREEN 0,117,44|DARKBLUE 0,82,172|" & \
         "DARKPURPLE 112,31,126|DARKBROWN 76,63,47|GRAY 130,130,130|RED 230,41,55|GOLD 255,203,0|" & \
         "LIME 0,158,47|BLUE 0,121,241|VIOLET 135,60,190|BROWN 127,106,79|LIGHTGRAY 200,200,200|" & \
         "PINK 255,109,194|YELLOW 253,249,0|GREEN 0,228,48|SKYBLUE 102,191,255|PURPLE 200,122,255|" & \
         "BEIGE 211,176,131" into tList
   set the itemDelimiter to "|"
   repeat with i = 1 to kColors
      put word 1 of item i of tList into sNameA[i]
      put word 2 of item i of tList & ",255" into sColorA[i]
   end repeat
   set the itemDelimiter to ","
   repeat with i = 0 to kColors - 1
      -- the C: x = 20 + 100*(i%7) + 10*(i%7); y = 80 + 100*(i/7 whole) + 10*(i/7 as a fraction)
      put 20 + 110 * (i mod 7), 80 + 100 * (i div 7) + 10 * (i / 7) into sRecA[i + 1]
   end repeat
end xtExSetup

on xtExUpdate
   local i, tMX, tMY
   put xt3d_GetMouseX() into tMX
   put xt3d_GetMouseY() into tMY
   repeat with i = 1 to kColors
      put xt3d_CheckCollisionPointRec(tMX, tMY, item 1 of sRecA[i], item 2 of sRecA[i], 100, 100) into sHover[i]
   end repeat
end xtExUpdate

on xtExDraw
   local i, tX, tY, tC, tAlpha, tAll
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawText "raylib colors palette", 28, 42, 20, 0,0,0,255   -- BLACK
   xt3d_DrawText "press SPACE to see all colors", xt3d_GetScreenWidth() - 180, xt3d_GetScreenHeight() - 40, 10, \
         130,130,130,255   -- GRAY
   put xt3d_IsKeyDown(kKeySpace) into tAll
   repeat with i = 1 to kColors
      put item 1 of sRecA[i] into tX
      put item 2 of sRecA[i] into tY
      put sColorA[i] into tC
      if sHover[i] then
         put 153 into tAlpha   -- Fade(colour, 0.6)
      else
         put 255 into tAlpha
      end if
      xt3d_DrawRectangleRec tX, tY, 100, 100, item 1 of tC, item 2 of tC, item 3 of tC, tAlpha
      if tAll or sHover[i] then
         xt3d_DrawRectangle trunc(tX), trunc(tY + 100 - 26), 100, 20, 0,0,0,255   -- BLACK
         xt3d_DrawRectangleLinesEx tX, tY, 100, 100, 6, 0,0,0,76   -- Fade(BLACK, 0.3)
         xt3d_DrawText sNameA[i], trunc(tX + 100 - xt3d_MeasureText(sNameA[i], 10) - 12), trunc(tY + 100 - 20), 10, \
               item 1 of tC, item 2 of tC, item 3 of tC, 255
      end if
   end repeat
end xtExDraw

on xtExFree
end xtExFree
