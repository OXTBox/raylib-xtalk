script "core_screen_recording"
-- ===========================================================================================
-- core_screen_recording: our xTalk version of the raylib example "core_screen_recording" (core/core_screen_recording.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: the window recorded as an animated GIF while a ball rides a sine wave. The GIF is made in the bridge (msf_gif, in C): the pixels never pass through the script.
-- Keys: Ctrl+R starts recording, Ctrl+R again stops and saves screenrecording.gif in your Documents folder (the path is drawn on screen).
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_screen_recording
--
-- Original example: raylib [core] example "core_screen_recording"
--   Copyright (c) 2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core screen recording - Esc in the raylib window ends it"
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

-- Marked differences from the C:
-- * the C saves beside the program (GetApplicationDirectory, under LiveCode that is LiveCode's own folder): ours
--   saves in Documents and says where;
-- * the C's frame delay works out to 0 (an integer division): ours gives 8 hundredths of a second, so the GIF plays
--   at the real speed (a frame kept every 6th frame at 60 a second = 0.1 s; 8 as the C meant: 5 frames);
-- * the C grabs the screen after EndDrawing; there the buffer holds an older frame (measured), so ours adds the
--   frame at the end of xtExDraw, before EndDrawing, as raylib's own recorder does;
-- * the C's "GIF RECORDING" blink is commented out in raylib; ours shows it (drawn after the grab, so it is not in
--   the GIF), the only sign that recording is on.
constant kRecordEvery = 5   -- a frame every N frames (the C's GIF_RECORD_FRAMERATE)
constant kPoints = 256
constant kKeyLeftCtrl = 341
constant kKeyRightCtrl = 345
constant kKeyR = 82

local sSineX, sSineY, sCircleX, sCircleY, sTime, sRecording, sCount, sPath, sNote, sNoteUntil

on xtExSetup
   local i
   xt3d_InitWindow 800, 450, "raylib [core] example - screen recording (xTalk)"
   xt3d_ClearWindowState 128
   put specialFolderPath("documents") & "/screenrecording.gif" into sPath
   put false into sRecording
   put 0 into sCount
   put 0 into sCircleX
   put 450 / 2 into sCircleY
   put 0 into sTime
   put empty into sNote
   put 0 into i
   repeat while i < kPoints
      put i * xt3d_GetScreenWidth() / 180 into sSineX[i]
      put 450 / 2 + 150 * sin((2 * pi / 1.5) * (1 / 60) * i) into sSineY[i]   -- worked out for 60 frames a second
      add 1 to i
   end repeat
end xtExSetup

on xtExUpdate
   local tBytes
   add xt3d_GetFrameTime() to sTime
   add xt3d_GetScreenWidth() / 180 to sCircleX
   put 450 / 2 + 150 * sin((2 * pi / 1.5) * sTime) into sCircleY
   if sCircleX > 800 then
      put 0 into sCircleX
      put 450 / 2 into sCircleY
      put 0 into sTime
   end if
   if (xt3d_IsKeyDown(kKeyLeftCtrl) or xt3d_IsKeyDown(kKeyRightCtrl)) and xt3d_IsKeyPressed(kKeyR) then
      if sRecording then
         put false into sRecording
         put xt3d_GifEnd(sPath) into tBytes
         if tBytes > 0 then put "Saved " & sPath & " (" & tBytes & " bytes)" into sNote
         else put "Could not write " & sPath into sNote
         put xt3d_GetTime() + 5 into sNoteUntil
      else
         put xt3d_GifBegin() into sRecording
         put 0 into sCount
         put empty into sNote
      end if
   end if
end xtExUpdate

on xtExDraw
   local i
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   put 0 into i
   repeat while i < kPoints - 1
      xt3d_DrawLineV sSineX[i], sSineY[i], sSineX[i + 1], sSineY[i + 1], 190,33,55,255   -- MAROON
      xt3d_DrawCircleV sSineX[i], sSineY[i], 3, 190,33,55,255   -- MAROON
      add 1 to i
   end repeat
   xt3d_DrawCircleV sCircleX, sCircleY, 30, 230,41,55,255   -- RED
   xt3d_DrawFPS 10, 10
   if sRecording then
      add 1 to sCount
      if sCount > kRecordEvery then
         get xt3d_GifFrame(8)   -- the screen so far, before EndDrawing
         put 0 into sCount
      end if
      if trunc(xt3d_GetTime() / 0.5) mod 2 is 1 then
         xt3d_DrawCircle 30, xt3d_GetScreenHeight() - 20, 10, 190,33,55,255   -- MAROON
         xt3d_DrawText "GIF RECORDING", 50, xt3d_GetScreenHeight() - 25, 10, 230,41,55,255   -- RED
      end if
   else if sNote is not empty and xt3d_GetTime() < sNoteUntil then
      xt3d_DrawText sNote, 10, xt3d_GetScreenHeight() - 25, 10, 80,80,80,255   -- DARKGRAY
   else
      xt3d_DrawText "Ctrl+R: record a GIF", 10, xt3d_GetScreenHeight() - 25, 10, 130,130,130,255   -- GRAY (ours)
   end if
end xtExDraw

on xtExFree
   if sRecording then get xt3d_GifEnd("")   -- still recording: thrown away, as the C
   put false into sRecording
end xtExFree
