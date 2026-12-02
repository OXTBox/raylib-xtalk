script "audio_module_playing"
-- ===========================================================================================
-- audio_module_playing: our xTalk version of the raylib example "audio_module_playing" (audio/audio_module_playing.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a tracker module (.xm) streamed once through (music.looping = false, MusicSetLooping), with fading coloured circles and a time bar.
-- Keys: Space restarts, P pauses / resumes, Up/Down change the speed (pitch).
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py audio_module_playing
--
-- Original example: raylib [audio] example "audio_module_playing"
--   Copyright (c) 2016-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib audio module playing - Esc in the raylib window ends it"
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

constant kMaxCircles = 64

local sMusic, sPitch, sPause, sCircles, sColors

on xtExSetup
   local i
   xt3d_SetConfigFlags 32   -- FLAG_MSAA_4X_HINT
   xt3d_InitWindow 800, 450, "raylib [audio] example - module playing (xTalk)"
   xt3d_ClearWindowState 128
   xt3d_InitAudioDevice
   -- ORANGE, RED, GOLD, LIME, BLUE, VIOLET, BROWN, LIGHTGRAY, PINK, YELLOW, GREEN, SKYBLUE, PURPLE, BEIGE
   put "255,161,0|230,41,55|255,203,0|0,158,47|0,121,241|135,60,190|127,106,79|200,200,200|255,109,194|253,249,0|0,228,48|102,191,255|200,122,255|211,176,131" into sColors
   repeat with i = kMaxCircles down to 1
      xtExNewCircle i
   end repeat
   put xt3d_LoadMusicStream(xtExResource("mini1111.xm")) into sMusic
   xt3d_MusicSetLooping sMusic, false   -- music.looping = false: it plays once
   put 1 into sPitch
   xt3d_PlayMusicStream sMusic
   put false into sPause
end xtExSetup

-- a circle with a new place, size, speed and colour (alpha 0)
command xtExNewCircle i
   local tR
   put xt3d_GetRandomValue(10, 40) into tR
   put 0 into sCircles[i]["alpha"]
   put tR into sCircles[i]["radius"]
   put xt3d_GetRandomValue(tR, 800 - tR) into sCircles[i]["x"]
   put xt3d_GetRandomValue(tR, 450 - tR) into sCircles[i]["y"]
   put xt3d_GetRandomValue(1, 100) / 2000 into sCircles[i]["speed"]
   set the itemDelimiter to "|"
   put item xt3d_GetRandomValue(1, 14) of sColors into sCircles[i]["color"]
end xtExNewCircle

on xtExUpdate
   local i
   xt3d_UpdateMusicStream sMusic   -- feed the stream
   if xt3d_IsKeyPressed(32) then   -- KEY_SPACE: restart
      xt3d_StopMusicStream sMusic
      xt3d_PlayMusicStream sMusic
      put false into sPause
   end if
   if xt3d_IsKeyPressed(80) then   -- KEY_P
      put not sPause into sPause
      if sPause then
         xt3d_PauseMusicStream sMusic
      else
         xt3d_ResumeMusicStream sMusic
      end if
   end if
   if xt3d_IsKeyDown(264) then   -- KEY_DOWN
      subtract 0.01 from sPitch
   else if xt3d_IsKeyDown(265) then   -- KEY_UP
      add 0.01 to sPitch
   end if
   xt3d_SetMusicPitch sMusic, sPitch
   if sPause then exit xtExUpdate
   repeat with i = kMaxCircles down to 1
      add sCircles[i]["speed"] to sCircles[i]["alpha"]
      add sCircles[i]["speed"] * 10 to sCircles[i]["radius"]
      if sCircles[i]["alpha"] > 1 then put -sCircles[i]["speed"] into sCircles[i]["speed"]
      if sCircles[i]["alpha"] <= 0 then xtExNewCircle i
   end repeat
end xtExUpdate

on xtExDraw
   local i, tC, tLen, tPlayed
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   repeat with i = kMaxCircles down to 1
      put sCircles[i]["color"] into tC
      xt3d_DrawCircleV sCircles[i]["x"], sCircles[i]["y"], sCircles[i]["radius"], item 1 of tC, item 2 of tC, item 3 of tC, round(255 * max(0, min(1, sCircles[i]["alpha"])))
   end repeat
   -- the time bar
   put xt3d_GetMusicTimeLength(sMusic) into tLen
   put 0 into tPlayed
   if tLen > 0 then put xt3d_GetMusicTimePlayed(sMusic) / tLen * (800 - 40) into tPlayed
   xt3d_DrawRectangle 20, 450 - 20 - 12, 800 - 40, 12, 200,200,200,255   -- LIGHTGRAY
   xt3d_DrawRectangle 20, 450 - 20 - 12, trunc(tPlayed), 12, 190,33,55,255   -- MAROON
   xt3d_DrawRectangleLines 20, 450 - 20 - 12, 800 - 40, 12, 130,130,130,255   -- GRAY
   -- help
   xt3d_DrawRectangle 20, 20, 425, 145, 255,255,255,255
   xt3d_DrawRectangleLines 20, 20, 425, 145, 130,130,130,255
   xt3d_DrawText "PRESS SPACE TO RESTART MUSIC", 40, 40, 20, 0,0,0,255
   xt3d_DrawText "PRESS P TO PAUSE/RESUME", 40, 70, 20, 0,0,0,255
   xt3d_DrawText "PRESS UP/DOWN TO CHANGE SPEED", 40, 100, 20, 0,0,0,255
   xt3d_DrawText "SPEED: " & format("%f", sPitch), 40, 130, 20, 190,33,55,255
end xtExDraw

on xtExFree
   if sMusic > 0 then xt3d_UnloadMusicStream sMusic
   put 0 into sMusic
   xt3d_CloseAudioDevice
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
