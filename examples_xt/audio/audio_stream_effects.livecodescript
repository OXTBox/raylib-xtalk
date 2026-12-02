script "audio_stream_effects"
-- ===========================================================================================
-- audio_stream_effects: our xTalk version of the raylib example "audio_stream_effects" (audio/audio_stream_effects.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: music with two effects switched on and off: a 70 Hz lowpass filter and a one-second delay. The effects are made in C, in the bridge (xt3d_MusicStreamEffect): raylib runs them on its own sound thread as stream processors, which cannot call into xTalk. The script switches them and draws.
-- Keys: Space restarts, P pauses / resumes, F lowpass on/off, D delay on/off.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py audio_stream_effects
--
-- Original example: raylib [audio] example "audio_stream_effects"
--   Copyright (c) 2022-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib audio stream effects - Esc in the raylib window ends it"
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

-- raylib's audio_stream_effects attaches two C functions to the music's stream (AttachAudioStreamProcessor);
-- raylib's sound thread runs them on every piece of the music. They are the bridge's C, with raylib's numbers;
-- xt3d_MusicStreamEffect music, "lowpass" or "delay", true/false attaches or detaches them.
local sMusic, sPause, sLPF, sDelay

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [audio] example - stream effects (xTalk)"
   xt3d_InitAudioDevice
   put xt3d_LoadMusicStream(xtExResource("country.mp3")) into sMusic
   xt3d_PlayMusicStream sMusic
   put false into sPause
   put false into sLPF
   put false into sDelay
end xtExSetup

on xtExUpdate
   xt3d_UpdateMusicStream sMusic   -- feed the stream
   if xt3d_IsKeyPressed(32) then   -- KEY_SPACE
      xt3d_StopMusicStream sMusic
      xt3d_PlayMusicStream sMusic
   end if
   if xt3d_IsKeyPressed(80) then   -- KEY_P
      put not sPause into sPause
      if sPause then xt3d_PauseMusicStream sMusic
      else xt3d_ResumeMusicStream sMusic
   end if
   if xt3d_IsKeyPressed(70) then   -- KEY_F
      put not sLPF into sLPF
      xt3d_MusicStreamEffect sMusic, "lowpass", sLPF
   end if
   if xt3d_IsKeyPressed(68) then   -- KEY_D
      put not sDelay into sDelay
      xt3d_MusicStreamEffect sMusic, "delay", sDelay
   end if
end xtExUpdate

on xtExDraw
   local tPlayed
   put min(1, xt3d_GetMusicTimePlayed(sMusic) / max(0.001, xt3d_GetMusicTimeLength(sMusic))) into tPlayed
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawText "MUSIC SHOULD BE PLAYING!", 245, 150, 20, 200,200,200,255   -- LIGHTGRAY
   xt3d_DrawRectangle 200, 180, 400, 12, 200,200,200,255
   xt3d_DrawRectangle 200, 180, trunc(tPlayed * 400), 12, 190,33,55,255   -- MAROON
   xt3d_DrawRectangleLines 200, 180, 400, 12, 130,130,130,255   -- GRAY
   xt3d_DrawText "PRESS SPACE TO RESTART MUSIC", 215, 230, 20, 200,200,200,255
   xt3d_DrawText "PRESS P TO PAUSE/RESUME MUSIC", 208, 260, 20, 200,200,200,255
   xt3d_DrawText "PRESS F TO TOGGLE LPF EFFECT: " & xtOnOff(sLPF), 200, 320, 20, 130,130,130,255
   xt3d_DrawText "PRESS D TO TOGGLE DELAY EFFECT: " & xtOnOff(sDelay), 180, 350, 20, 130,130,130,255
end xtExDraw

function xtOnOff pFlag
   if pFlag then return "ON"
   return "OFF"
end xtOnOff

on xtExFree
   if sMusic > 0 then
      xt3d_MusicStreamEffect sMusic, "lowpass", false
      xt3d_MusicStreamEffect sMusic, "delay", false
      xt3d_StopMusicStream sMusic
      xt3d_UnloadMusicStream sMusic
   end if
   if sMusic is not empty then xt3d_CloseAudioDevice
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
