script "text_words_alignment"
-- ===========================================================================================
-- text_words_alignment: our xTalk version of the raylib example "text_words_alignment" (text/text_words_alignment.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: one word a second, placed left/centre/right and top/middle/bottom in a box (MeasureTextEx + Lerp).
-- Keys: arrows = change the alignment.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py text_words_alignment
--
-- Original example: raylib [text] example "text_words_alignment"
--   Copyright (c) 2025 JP Mortiboys (@themushroompirates), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib text words alignment - Esc in the raylib window ends it"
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

constant kWords = "raylib is a simple and easy-to-use library to enjoy videogames programming"
constant kFontSize = 40
local sH, sV   -- 0 left/top, 1 centre/middle, 2 right/bottom

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [text] example - words alignment (xTalk)"
   xt3d_ClearWindowState 128   -- FLAG_WINDOW_HIDDEN off: make sure it shows
   put 1 into sH
   put 1 into sV
end xtExSetup

on xtExUpdate
   if xt3d_IsKeyPressed(263) and sH > 0 then subtract 1 from sH   -- KEY_LEFT
   if xt3d_IsKeyPressed(262) then put min(2, sH + 1) into sH        -- KEY_RIGHT
   if xt3d_IsKeyPressed(265) and sV > 0 then subtract 1 from sV   -- KEY_UP
   if xt3d_IsKeyPressed(264) then put min(2, sV + 1) into sV        -- KEY_DOWN
end xtExUpdate

on xtExDraw
   local tBoxX, tBoxY, tBoxW, tBoxH, tWord, tSize, tX, tY
   put 800/2 - 800/4 into tBoxX
   put 450/2 - 450/3 into tBoxY
   put 800/2 into tBoxW
   put 450*2/3 into tBoxH
   put word (trunc(xt3d_GetTime()) mod the number of words of kWords) + 1 of kWords into tWord

   xt3d_ClearBackground 0,82,172,255   -- DARKBLUE
   xt3d_DrawText "Use Arrow Keys to change the text alignment", 20, 20, 20, 200,200,200,255   -- LIGHTGRAY
   xt3d_DrawText "Alignment: Horizontal = " & item sH + 1 of "Left,Centre,Right" & \
         ", Vertical = " & item sV + 1 of "Top,Middle,Bottom", 20, 40, 20, 200,200,200,255
   xt3d_DrawRectangleRec tBoxX, tBoxY, tBoxW, tBoxH, 0,121,241,255   -- BLUE

   put xt3d_MeasureTextEx(xt3d_GetFontDefault(), tWord, kFontSize, kFontSize * 0.1) into tSize
   put tBoxX + (tBoxW - item 1 of tSize) * sH * 0.5 into tX   -- Lerp(0, room, align/2)
   put tBoxY + (tBoxH - item 2 of tSize) * sV * 0.5 into tY
   xt3d_DrawTextEx xt3d_GetFontDefault(), tWord, tX, tY, kFontSize, kFontSize * 0.1, 245,245,245,255   -- RAYWHITE
end xtExDraw

on xtExFree
end xtExFree
