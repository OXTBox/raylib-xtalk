script "core_random_sequence"
-- ===========================================================================================
-- core_random_sequence: our xTalk version of the raylib example "core_random_sequence" (core/core_random_sequence.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: bars of every height once, in random order and colours; shuffle them or change how many (LoadRandomSequence in xTalk).
-- Keys: Space = shuffle, Up/Down = one bar more/less.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_random_sequence
--
-- Original example: raylib [core] example "core_random_sequence"
--   Copyright (c) 2023-2025 Dalton Overmyer (@REDl3east), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core random sequence - Esc in the raylib window ends it"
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

local sCount, sRects   -- sRects[i] = x,y,w,h,r,g,b

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [core] example - random sequence (xTalk)"
   xt3d_ClearWindowState 128   -- FLAG_WINDOW_HIDDEN off: make sure it shows
   put 20 into sCount
   xtExMakeBars
end xtExSetup

-- n different whole numbers from pMin to pMax in random order (raylib's LoadRandomSequence when the
-- range holds exactly n numbers, as here): a Fisher-Yates shuffle with GetRandomValue
function xtExRandomSequence pCount, pMin
   local tSeq, j, tSwap
   repeat with i = 1 to pCount
      put pMin + i - 1 into tSeq[i]
   end repeat
   repeat with i = pCount down to 2
      put xt3d_GetRandomValue(1, i) into j
      put tSeq[i] into tSwap
      put tSeq[j] into tSeq[i]
      put tSwap into tSeq[j]
   end repeat
   return tSeq
end xtExRandomSequence

on xtExMakeBars
   local tSeq, tW, tStartX, tH, tFloor
   put 800 / sCount into tW
   put 0.75 * 450 into tFloor
   put (800 - sCount * tW) * 0.5 into tStartX
   put xtExRandomSequence(sCount, 0) into tSeq
   delete local sRects
   repeat with i = 1 to sCount
      put trunc(tSeq[i] / (sCount - 1) * tFloor) into tH   -- Remap(seq, 0, count-1, 0, floor)
      put tStartX + (i - 1) * tW, tFloor - tH, tW, tH, \
            xt3d_GetRandomValue(0, 255), xt3d_GetRandomValue(0, 255), xt3d_GetRandomValue(0, 255) into sRects[i]
   end repeat
end xtExMakeBars

-- swap each bar's height and colour with a bar picked by a random sequence (its place stays)
on xtExShuffle
   local tSeq, j, tSwap
   put xtExRandomSequence(sCount, 1) into tSeq
   repeat with i = 1 to sCount
      put tSeq[i] into j
      put sRects[i] into tSwap
      put item 1 of tSwap & "," & item 2 to 4 of sRects[j] & "," & item 5 to 7 of sRects[j] into sRects[i]
      put item 1 of sRects[j] & "," & item 2 to 4 of tSwap & "," & item 5 to 7 of tSwap into sRects[j]
   end repeat
end xtExShuffle

on xtExUpdate
   if xt3d_IsKeyPressed(32) then xtExShuffle   -- KEY_SPACE
   if xt3d_IsKeyPressed(265) then   -- KEY_UP
      add 1 to sCount
      xtExMakeBars
   end if
   if xt3d_IsKeyPressed(264) and sCount >= 4 then   -- KEY_DOWN
      subtract 1 from sCount
      xtExMakeBars
   end if
end xtExUpdate

on xtExDraw
   local tR
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   repeat with i = 1 to sCount
      put sRects[i] into tR
      xt3d_DrawRectangleRec item 1 of tR, item 2 of tR, item 3 of tR, item 4 of tR, \
            item 5 of tR, item 6 of tR, item 7 of tR, 255
   end repeat
   xt3d_DrawText "Press SPACE to shuffle the current sequence", 10, 450 - 96, 20, 0,0,0,255
   xt3d_DrawText "Press UP to add a rectangle and generate a new sequence", 10, 450 - 64, 20, 0,0,0,255
   xt3d_DrawText "Press DOWN to remove a rectangle and generate a new sequence", 10, 450 - 32, 20, 0,0,0,255
   xt3d_DrawText "Count:" && sCount && "rectangles", 10, 10, 20, 190,33,55,255   -- MAROON
   xt3d_DrawFPS 800 - 80, 10
end xtExDraw

on xtExFree
end xtExFree
