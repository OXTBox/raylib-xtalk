script "core_custom_logging"
-- ===========================================================================================
-- core_custom_logging: our xTalk version of the raylib example "core_custom_logging" (core/core_custom_logging.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: raylib's log lines caught by the program and written in its own format ([time] [INFO] : text) instead of raylib's. LiveCode has no console, so the lines are drawn in the window (the last 16) and put in the Message Box.
-- Keys: Space loads and unloads a small texture (raylib logs both; ours only: the C logs only while it starts and ends).
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_custom_logging
--
-- Original example: raylib [core] example "core_custom_logging"
--   Copyright (c) 2018-2025 Pablo Marcos Oltra (@pamarcos) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core custom logging - Esc in the raylib window ends it"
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

-- raylib calls the C's CustomTraceLog for every log line, with a printf-style text and its arguments. A script
-- cannot be called from C like that, so the bridge collects the lines (xt3d_TraceLogCapture, formatted by C) and
-- the script reads them each frame (xt3d_TraceLogLines: one per line, level TAB text) and formats them as the C's
-- CustomTraceLog does. Collecting starts before InitWindow, as the C sets its logger first: the start-up lines too.
-- The lines raylib writes while the window closes are not seen (the window closes after xtExFree).
constant kShown = 16
constant kKeySpace = 32

local sShown

on xtExSetup
   put empty into sShown
   xt3d_TraceLogCapture true
   xt3d_InitWindow 800, 450, "raylib [core] example - custom logging (xTalk)"
   xt3d_ClearWindowState 128
end xtExSetup

-- the C's CustomTraceLog: "[2026-12-02 14:06:00] [INFO] : text"
function xtLogLine pLevel, pText
   local tNow, tTag
   put the seconds into tNow
   convert tNow to dateItems
   switch pLevel
      case 3
         put "[INFO] : " into tTag
         break
      case 5
         put "[ERROR]: " into tTag
         break
      case 4
         put "[WARN] : " into tTag
         break
      case 2
         put "[DEBUG]: " into tTag
         break
      case -1
         put "[LOST] : " into tTag   -- ours: more than 200 lines between two frames
         break
      default
         put empty into tTag
   end switch
   return "[" & format("%04d-%02d-%02d %02d:%02d:%02d", item 1 of tNow, item 2 of tNow, item 3 of tNow, \
         item 4 of tNow, item 5 of tNow, item 6 of tNow) & "] " & tTag & pText
end xtLogLine

command xtLogRead
   local tLines, tLine, tOut
   put xt3d_TraceLogLines() into tLines
   if tLines is empty then exit xtLogRead
   set the itemDelimiter to tab
   repeat for each line tLine in tLines
      put xtLogLine(item 1 of tLine, item 2 to -1 of tLine) & return after tOut
   end repeat
   delete the last char of tOut
   put tOut & return after msg   -- the Message Box: the console a script has
   if sShown is empty then put tOut into sShown
   else put return & tOut after sShown
   if the number of lines of sShown > kShown then delete line 1 to -(kShown + 1) of sShown
end xtLogRead

on xtExUpdate
   local tImg, tTex
   if xt3d_IsKeyPressed(kKeySpace) then   -- ours: something for raylib to log while it runs
      put xt3d_GenImageColor(16, 16, 230, 41, 55, 255) into tImg
      put xt3d_LoadTextureFromImage(tImg) into tTex
      xt3d_UnloadImage tImg
      xt3d_UnloadTexture tTex
   end if
   xtLogRead
end xtExUpdate

on xtExDraw
   local tLine, tY
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawText "Check out the console output to see the custom logger in action!", 60, 30, 20, 200,200,200,255   -- LIGHTGRAY
   xt3d_DrawText "(the console here: the lines below, and the Message Box; Space logs more)", 60, 55, 10, 130,130,130,255   -- GRAY
   put 80 into tY
   repeat for each line tLine in sShown
      xt3d_DrawText tLine, 20, tY, 10, 80,80,80,255   -- DARKGRAY
      add 22 to tY
   end repeat
end xtExDraw

on xtExFree
   xtLogRead
   xt3d_TraceLogCapture false
end xtExFree
