script "embedded_files_loading"
-- ===========================================================================================
-- embedded_files_loading: our xTalk version of the raylib example "embedded_files_loading" (others/embedded_files_loading.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a sound and a picture built from the bytes of raylib's two header files (C arrays) plus their numbers (a wave: frames, rate, sample size, channels; an image: size, pixel format), as raylib builds them from C arrays compiled into the program.
-- Keys: Space plays the sound.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py embedded_files_loading
--
-- Original example: raylib [others] example "embedded_files_loading"
--   Copyright (c) 2020-2025 Kristian Holmgren (@defutura) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib others embedded files loading - Esc in the raylib window ends it"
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

-- raylib's example compiles audio_data.h and image_data.h (C arrays made by ExportWaveAsCode / ExportImageAsCode)
-- into the program. A script has no C compiler: it reads the same two files from raylib's examples folder, turns
-- their "0x8e, 0xaa, ..." text into bytes (xtBytesFromHeader) and builds the wave
-- and the image with xt3d_WaveFromData / xt3d_ImageFromBytes; their numbers are the constants below, as the .h
-- files' defines. (A stack could keep the bytes in a custom property instead: no file for the player to lose.)
constant kFrames = 24367, kRate = 44100, kSampleSize = 32, kChannels = 1   -- audio_data.h
constant kWidth = 256, kHeight = 256, kFormat = 4   -- image_data.h (4 = R8G8B8, 3 bytes a pixel)
local sSound, sTexture

on xtExSetup
   local tWave, tImage
   xt3d_InitWindow 800, 450, "raylib [others] example - embedded files loading (xTalk)"
   xt3d_InitAudioDevice
   put xt3d_WaveFromData(xtBytesFromHeader(xtExResource("audio_data.h")), kFrames, kRate, kSampleSize, kChannels) into tWave
   put xt3d_LoadSoundFromWave(tWave) into sSound
   xt3d_UnloadWave tWave   -- the wave holds its own copy of the bytes: free it once the sound has them
   put xt3d_ImageFromBytes(kWidth, kHeight, kFormat, xtBytesFromHeader(xtExResource("image_data.h"))) into tImage
   put xt3d_LoadTextureFromImage(tImage) into sTexture
   xt3d_UnloadImage tImage
end xtExSetup

-- the bytes of the one C array in a header file: the text between { and }, "0x" numbers, a comma between;
-- each number looked up in a table of the 256 bytes (made once)
function xtBytesFromHeader pPath
   local tText, tBytes, tItem, tByte, i, tHex
   repeat with i = 0 to 255
      put numToByte(i) into tByte[i]
      put format("%x", i) into tHex
      put tByte[i] into tByte[tHex]
   end repeat
   put url ("file:" & pPath) into tText
   put char offset("{", tText) + 1 to offset("}", tText) - 1 of tText into tText
   replace "0x" with empty in tText
   replace space with empty in tText
   replace numToChar(13) with empty in tText
   replace numToChar(10) with empty in tText
   repeat for each item tItem in tText
      put tByte[tItem] after tBytes
   end repeat
   return tBytes
end xtBytesFromHeader

on xtExUpdate
   if xt3d_IsKeyPressed(32) then xt3d_PlaySound sSound   -- KEY_SPACE
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawTexture sTexture, 400 - kWidth div 2, 40, 255,255,255,255
   xt3d_DrawText "raylib logo and sound loaded from header files", 150, 320, 20, 200,200,200,255   -- LIGHTGRAY
   xt3d_DrawText "Press SPACE to PLAY the sound!", 220, 370, 20, 200,200,200,255
end xtExDraw

on xtExFree
   if sTexture > 0 then xt3d_UnloadTexture sTexture
   if sSound > 0 then xt3d_UnloadSound sSound
   if sSound is not empty then xt3d_CloseAudioDevice
   put empty into sSound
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
