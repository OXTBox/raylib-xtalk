script "audio_mixed_processor"
-- ===========================================================================================
-- audio_mixed_processor: our xTalk version of the raylib example "audio_mixed_processor" (audio/audio_mixed_processor.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: everything the sound device plays bent by a power (distortion), with the average volume drawn as it goes. The processing is made in C, in the bridge (xt3d_AudioMixedProcessor): raylib runs it on its own sound thread, which cannot call into xTalk. The script sets the exponent, plays the coin and draws the volume.
-- Keys: Left/Right change the exponent, Space plays a coin sound.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py audio_mixed_processor
--
-- Original example: raylib [audio] example "audio_mixed_processor"
--   Copyright (c) 2023-2025 hkc (@hatkidchan), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib audio mixed processor - Esc in the raylib window ends it"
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

-- raylib's audio_mixed_processor attaches one C function to everything the device mixes
-- (AttachAudioMixedProcessor): each sample raised to the exponent, the average volume of each pass kept.
-- That function is the bridge's C; xt3d_AudioMixedProcessor on/off, exponent sets it and
-- xt3d_AudioMixedVolume() gives the last 400 averages. It must be taken off before the audio device closes.
local sMusic, sSound, sExp

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [audio] example - mixed processor (xTalk)"
   xt3d_InitAudioDevice
   put 1 into sExp
   xt3d_AudioMixedProcessor true, sExp
   put xt3d_LoadMusicStream(xtExResource("country.mp3")) into sMusic
   put xt3d_LoadSound(xtExResource("coin.wav")) into sSound
   xt3d_PlayMusicStream sMusic
end xtExSetup

on xtExUpdate
   local tOld
   xt3d_UpdateMusicStream sMusic   -- feed the stream
   put sExp into tOld
   if xt3d_IsKeyPressed(263) then subtract 0.05 from sExp   -- KEY_LEFT
   if xt3d_IsKeyPressed(262) then add 0.05 to sExp   -- KEY_RIGHT
   put max(0.5, min(3, sExp)) into sExp
   if sExp is not tOld then xt3d_AudioMixedProcessor true, sExp
   if xt3d_IsKeyPressed(32) then xt3d_PlaySound sSound   -- KEY_SPACE
end xtExUpdate

on xtExDraw
   local tV, i
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawText "MUSIC SHOULD BE PLAYING!", 255, 150, 20, 200,200,200,255   -- LIGHTGRAY
   xt3d_DrawText "EXPONENT = " & format("%.2f", sExp), 215, 180, 20, 200,200,200,255
   xt3d_DrawRectangle 199, 199, 402, 34, 200,200,200,255
   put xt3d_AudioMixedVolume() into tV
   split tV by comma
   repeat with i = 0 to 399
      xt3d_DrawLine 201 + i, 232 - trunc(tV[i + 1] * 32), 201 + i, 232, 190,33,55,255   -- MAROON
   end repeat
   xt3d_DrawRectangleLines 199, 199, 402, 34, 130,130,130,255   -- GRAY
   xt3d_DrawText "PRESS SPACE TO PLAY OTHER SOUND", 200, 250, 20, 200,200,200,255
   xt3d_DrawText "USE LEFT AND RIGHT ARROWS TO ALTER DISTORTION", 140, 280, 20, 200,200,200,255
end xtExDraw

on xtExFree
   if sMusic is not empty then
      xt3d_AudioMixedProcessor false, 1   -- before CloseAudioDevice: raylib keeps it on every sound until then
      if sMusic > 0 then
         xt3d_StopMusicStream sMusic
         xt3d_UnloadMusicStream sMusic
      end if
      if sSound > 0 then xt3d_UnloadSound sSound
      xt3d_CloseAudioDevice
   end if
   put empty into sMusic
end xtExFree

-------------------------------------------------------------------------- its files

-- a file of this example, as a path raylib can open: first resources/ beside it (the shader files, zlib like
-- raylib), else raylib's own examples folder in LIB_BIN (its pictures and models: some are CC-BY-NC or of unknown
-- licence, so they are not copied into this public repository). On Windows, when the file sits on \\wsl$\...
-- (or any \\server path), it is copied once into LiveCode's temporary folder first: LiveCode reads such paths,
-- the raylib DLL may not.
function xtExResource pRel
   local tFolder, tPath, tLocal, tCat
   put the effective filename of me into tFolder
   set the itemDelimiter to "/"
   delete item -1 of tFolder
   put item -1 of tFolder into tCat   -- core, shapes, shaders...
   put tFolder & "/resources/" & pRel into tPath
   if there is not a file tPath then
      -- a downloaded copy: raylib's own "examples" folder put in examples_xt/raylib_examples (see examples_xt/README)
      put item 1 to -2 of tFolder & "/raylib_examples/" & tCat & "/resources/" & pRel into tPath
   end if
   if there is not a file tPath then
      -- examples_xt/<category> -> xt3D_Raylib_Livecode_Bridge -> projects/LIB_BIN/raylib/6.5-dev-master/examples
      put item 1 to -4 of tFolder & "/LIB_BIN/raylib/6.5-dev-master/examples/" & tCat & "/resources/" & pRel into tPath
   end if
   if the platform is not "Win32" or not (tPath begins with "//") then return tPath
   put specialFolderPath("temporary") & "/xt3d_examples/" & pRel into tLocal
   if there is not a file tLocal then
      xtExMakeFolders item 1 to -2 of tLocal
      put url ("binfile:" & tPath) into url ("binfile:" & tLocal)
   end if
   return tLocal
end xtExResource

command xtExMakeFolders pFolder
   local i, tSoFar
   set the itemDelimiter to "/"
   repeat with i = 1 to the number of items of pFolder
      put item 1 to i of pFolder into tSoFar
      if tSoFar is not empty and tSoFar is not "C:" and there is not a folder tSoFar then create folder tSoFar
   end repeat
end xtExMakeFolders
