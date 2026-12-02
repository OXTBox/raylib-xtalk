script "audio_stream_callback"
-- ===========================================================================================
-- audio_stream_callback: our xTalk version of the raylib example "audio_stream_callback" (audio/audio_stream_callback.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a wave made on raylib's sound thread by a callback (sine, square, triangle, sawtooth), its last 10 ms drawn. The sound itself is made in C, in the bridge (xt3d_AudioStreamGenerator): raylib calls a callback from its own sound thread, which cannot call into xTalk. The script only picks the wave and frequency, and draws.
-- Keys: Up/Down frequency, Left/Right wave type.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py audio_stream_callback
--
-- Original example: raylib [audio] example "audio_stream_callback"
--   Copyright (c) 2026 Dan Hoang (@dan-hoang), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib audio stream callback - Esc in the raylib window ends it"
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

-- raylib's audio_stream_callback hands raylib four C functions, one per wave; raylib's sound thread calls the
-- chosen one whenever the stream needs samples. A script cannot be called from that thread, so the four makers
-- are written in C inside the bridge and this script sets their knobs: xt3d_AudioStreamGenerator stream, wave,
-- frequency. A frequency change starts with the next wave, as in raylib's.
constant kRate = 44100
local sStream, sWave, sFreq, sWaves

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [audio] example - stream callback (xTalk)"
   xt3d_InitAudioDevice
   xt3d_SetAudioStreamBufferSizeDefault 4096
   put xt3d_LoadAudioStream(kRate, 32, 1) into sStream   -- 44100 Hz, 32-bit float, mono
   xt3d_PlayAudioStream sStream
   put "sine,square,triangle,sawtooth" into sWaves
   put 1 into sWave
   put 440 into sFreq
   xt3d_AudioStreamGenerator sStream, item sWave of sWaves, sFreq
end xtExSetup

-- raylib's example runs at 30 frames a second and steps 10 Hz; this loop runs at 60, so 5 Hz a frame
on xtExUpdate
   local tOld
   put sFreq into tOld
   if xt3d_IsKeyDown(265) then put min(12500, sFreq + 5) into sFreq   -- KEY_UP
   if xt3d_IsKeyDown(264) then put max(20, sFreq - 5) into sFreq   -- KEY_DOWN
   if xt3d_IsKeyPressed(263) then   -- KEY_LEFT
      put sWave - 1 into sWave
      if sWave < 1 then put 4 into sWave
      put 0 into tOld
   end if
   if xt3d_IsKeyPressed(262) then   -- KEY_RIGHT
      put sWave + 1 into sWave
      if sWave > 4 then put 1 into sWave
      put 0 into tOld
   end if
   if sFreq is not tOld then xt3d_AudioStreamGenerator sStream, item sWave of sWaves, sFreq
end xtExUpdate

on xtExDraw
   local tS, i, tY0, tY1, tN
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawText "frequency: " & sFreq, 580, 10, 20, 230,41,55,255   -- RED
   xt3d_DrawText "wave type: " & item sWave of sWaves, 580, 30, 20, 230,41,55,255
   xt3d_DrawText "Up/down to change frequency", 10, 10, 20, 80,80,80,255   -- DARKGRAY
   xt3d_DrawText "Left/right to change wave type", 10, 30, 20, 80,80,80,255
   -- the last 10 ms the sound thread made (441 samples) across the 800 pixels, as raylib draws them
   put xt3d_AudioStreamGeneratorSamples(kRate div 100) into tS
   split tS by comma
   put kRate div 100 into tN
   repeat with i = 0 to 798
      put tS[1 + (i * tN) div 800] into tY0
      put tS[1 + ((i + 1) * tN) div 800] into tY1
      xt3d_DrawLineV i, 250 - 50 * tY0, i + 1, 250 - 50 * tY1, 230,41,55,255
   end repeat
end xtExDraw

on xtExFree
   if sStream > 0 then
      xt3d_AudioStreamGenerator sStream, "", 0
      xt3d_UnloadAudioStream sStream
   end if
   if sStream is not empty then xt3d_CloseAudioDevice
   put empty into sStream
end xtExFree
