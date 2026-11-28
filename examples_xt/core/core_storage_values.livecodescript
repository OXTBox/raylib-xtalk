script "core_storage_values"
-- ===========================================================================================
-- core_storage_values: our xTalk version of the raylib example "core_storage_values" (core/core_storage_values.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: two numbers saved to a file beside the stack and loaded back (raylib's storage.data; here one value a line, as text).
-- Keys: R = new random numbers, Enter = save, Space = load.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_storage_values
--
-- Original example: raylib [core] example "core_storage_values"
--   Copyright (c) 2015-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core storage values - Esc in the raylib window ends it"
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

-- raylib keeps the values as 4-byte numbers in storage.data; this keeps them as text, one a line
-- (line 1 the score, line 2 the hi-score), which xTalk reads and writes with put URL.
constant kScore = 1, kHiScore = 2
local sScore, sHiScore, sFrames

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [core] example - storage values (xTalk)"
   xt3d_ClearWindowState 128   -- FLAG_WINDOW_HIDDEN off: make sure it shows
   put 0 into sScore
   put 0 into sHiScore
   put 0 into sFrames
end xtExSetup

-- storage.data in the folder of this stack
function xtExStorageFile
   local tPath
   put the effective filename of me into tPath
   set the itemDelimiter to "/"
   put "storage.data" into item -1 of tPath
   return tPath
end xtExStorageFile

-- line pPosition of the file gets pValue; a missing file is made, missing lines are filled with 0
on xtExSaveValue pPosition, pValue
   local tData
   put xtExStorageFile() into tData
   if there is a file tData then
      put URL ("file:" & tData) into tData
   else
      put empty into tData
   end if
   repeat with i = the number of lines of tData + 1 to pPosition - 1
      put 0 into line i of tData
   end repeat
   put pValue into line pPosition of tData
   put tData into URL ("file:" & xtExStorageFile())
end xtExSaveValue

-- line pPosition of the file, 0 when the file or the line is missing
function xtExLoadValue pPosition
   local tData
   if there is not a file xtExStorageFile() then return 0
   put line pPosition of URL ("file:" & xtExStorageFile()) into tData
   if tData is not a number then return 0
   return tData
end xtExLoadValue

on xtExUpdate
   if xt3d_IsKeyPressed(82) then   -- KEY_R
      put xt3d_GetRandomValue(1000, 2000) into sScore
      put xt3d_GetRandomValue(2000, 4000) into sHiScore
   end if
   if xt3d_IsKeyPressed(257) then   -- KEY_ENTER
      xtExSaveValue kScore, sScore
      xtExSaveValue kHiScore, sHiScore
   else if xt3d_IsKeyPressed(32) then   -- KEY_SPACE
      put xtExLoadValue(kScore) into sScore
      put xtExLoadValue(kHiScore) into sHiScore
   end if
   add 1 to sFrames
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawText "SCORE:" && sScore, 280, 130, 40, 190,33,55,255   -- MAROON
   xt3d_DrawText "HI-SCORE:" && sHiScore, 210, 200, 50, 0,0,0,255
   xt3d_DrawText "frames:" && sFrames, 10, 10, 20, 0,158,47,255   -- LIME
   xt3d_DrawText "Press R to generate random numbers", 220, 40, 20, 200,200,200,255   -- LIGHTGRAY
   xt3d_DrawText "Press ENTER to SAVE values", 250, 310, 20, 200,200,200,255
   xt3d_DrawText "Press SPACE to LOAD values", 252, 350, 20, 200,200,200,255
end xtExDraw

on xtExFree
end xtExFree
