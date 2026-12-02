script "audio_raw_stream"
-- ===========================================================================================
-- audio_raw_stream: our xTalk version of the raylib example "audio_raw_stream" (audio/audio_raw_stream.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a sine wave made in xTalk: whenever raylib has played a buffer, the script fills the next 4096 samples and hands them over (UpdateAudioStream); the same wave drawn moving.
-- Keys: Up/Down frequency, Left/Right pan.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py audio_raw_stream
--
-- Original example: raylib [audio] example "audio_raw_stream"
--   Copyright (c) 2015-2026 Ramon Santamaria (@raysan5) and James Hofmann (@triplefox), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib audio raw stream - Esc in the raylib window ends it"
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

-- Here the script itself makes every sample, as raylib's C does: when IsAudioStreamProcessed says a buffer has
-- been played, 4096 sines are put into a number list, turned into 32-bit float bytes (xt3d_SamplesToData) and
-- given to the stream (xt3d_UpdateAudioStream). A frame that runs very long can leave a gap in the sound.
constant kRate = 44100, kBuffer = 4096
local sStream, sPan, sFreq, sNewFreq, sIndex, sStart

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [audio] example - raw stream (xTalk)"
   xt3d_InitAudioDevice
   xt3d_SetAudioStreamBufferSizeDefault kBuffer
   put xt3d_LoadAudioStream(kRate, 32, 1) into sStream   -- 44100 Hz, 32-bit float, mono
   put 0 into sPan
   xt3d_SetAudioStreamPan sStream, sPan
   xt3d_PlayAudioStream sStream
   put 440 into sFreq
   put 440 into sNewFreq
   put 0 into sIndex
   put 0 into sStart
end xtExSetup

-- raylib's example runs at 30 frames a second (10 Hz and 0.01 pan a frame); this loop runs at 60, so half
on xtExUpdate
   local tWave, tList, i, tTwoPi
   if xt3d_IsKeyDown(265) then put min(12500, sNewFreq + 5) into sNewFreq   -- KEY_UP
   if xt3d_IsKeyDown(264) then put max(20, sNewFreq - 5) into sNewFreq   -- KEY_DOWN
   if xt3d_IsKeyDown(263) then   -- KEY_LEFT
      put max(-1, sPan - 0.005) into sPan
      xt3d_SetAudioStreamPan sStream, sPan
   end if
   if xt3d_IsKeyDown(262) then   -- KEY_RIGHT
      put min(1, sPan + 0.005) into sPan
      xt3d_SetAudioStreamPan sStream, sPan
   end if
   if xt3d_IsAudioStreamProcessed(sStream) then
      put 2 * pi into tTwoPi
      put kRate div sFreq into tWave
      repeat with i = 1 to kBuffer
         put sin(tTwoPi * sIndex / tWave) & comma after tList
         add 1 to sIndex
         if sIndex >= tWave then
            put sNewFreq into sFreq
            put kRate div sFreq into tWave
            put 0 into sIndex
            put xt3d_GetTime() into sStart
         end if
      end repeat
      xt3d_UpdateAudioStream sStream, xt3d_SamplesToData(tList, 32), kBuffer
   end if
end xtExUpdate

on xtExDraw
   local tStart, tSize, tWave, i, t0, t1, tTwoPi
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawText "sine frequency: " & sFreq, 580, 10, 20, 230,41,55,255   -- RED
   xt3d_DrawText "pan: " & format("%.2f", sPan), 580, 30, 20, 230,41,55,255
   xt3d_DrawText "Up/down to change frequency", 10, 10, 20, 80,80,80,255   -- DARKGRAY
   xt3d_DrawText "Left/right to pan", 10, 30, 20, 80,80,80,255
   -- a sine of the same frequency as the one sent to the stream, as raylib draws it
   put 2 * pi into tTwoPi
   put trunc((xt3d_GetTime() - sStart) * kRate) into tStart
   put kRate div 10 into tSize
   put kRate div sFreq into tWave
   repeat with i = 0 to 799
      put tStart + (i * tSize) div 800 into t0
      put tStart + ((i + 1) * tSize) div 800 into t1
      xt3d_DrawLineV i, 250 + 50 * sin(tTwoPi * t0 / tWave), i + 1, 250 + 50 * sin(tTwoPi * t1 / tWave), 230,41,55,255
   end repeat
end xtExDraw

on xtExFree
   if sStream > 0 then xt3d_UnloadAudioStream sStream
   if sStream is not empty then xt3d_CloseAudioDevice
   put empty into sStream
end xtExFree
