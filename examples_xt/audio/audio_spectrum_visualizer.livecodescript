script "audio_spectrum_visualizer"
-- ===========================================================================================
-- audio_spectrum_visualizer: our xTalk version of the raylib example "audio_spectrum_visualizer" (audio/audio_spectrum_visualizer.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: music fed to an audio stream by the script, 2048 samples at a time from the wave's own bytes, and its spectrum (512 bars) drawn by raylib's fft.fs shader from a 512 x 1 texture.
-- Keys: none.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py audio_spectrum_visualizer
--
-- Original example: raylib [audio] example "audio_spectrum_visualizer"
--   Copyright (c) 2025 IANN (@meisei4), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib audio spectrum visualizer - Esc in the raylib window ends it"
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

-- raylib's spectrum_visualizer: the wave (country.mp3 as 16-bit mono) is fed to a stream by the script, 2048
-- samples a refill, cut straight from the wave's bytes (xt3d_WaveData). Each frame the last 1024 samples are
-- weighted (Blackman window) and their spectrum taken: the FFT itself is the bridge's C (xt3d_FFTMagnitudes;
-- 1024 points in xTalk every frame would be too slow), the smoothing and the decibels are xTalk. raylib looks
-- 0.01 s back in a 2-second history, which is the newest spectrum at this frame rate: that one is drawn.
constant kRate = 44100, kWindow = 1024, kBins = 512, kChunk = 2048
local sShader, sTex, sTarget, sChannelLoc, sStream, sWave, sData, sFrames, sCursor, sSamples, sPrev, sBlackman, sTail

on xtExSetup
   local tLoc, i, x
   xt3d_InitWindow 800, 450, "raylib [audio] example - spectrum visualizer (xTalk)"
   put xt3d_GenImageColor(kBins, 1, 255,255,255,255) into tLoc
   put xt3d_LoadTextureFromImage(tLoc) into sTex
   xt3d_UnloadImage tLoc
   put xt3d_LoadRenderTexture(800, 450) into sTarget
   put xt3d_LoadShader("", xtExResource("shaders/glsl330/fft.fs")) into sShader
   put xt3d_GetShaderLocation(sShader, "iResolution") into tLoc
   put xt3d_GetShaderLocation(sShader, "iChannel0") into sChannelLoc
   xt3d_SetShaderValueFloats sShader, tLoc, 2, 800, 450, 0, 0
   xt3d_SetShaderValueTexture sShader, sChannelLoc, sTex
   xt3d_InitAudioDevice
   xt3d_SetAudioStreamBufferSizeDefault kChunk
   put xt3d_LoadWave(xtExResource("country.mp3")) into sWave
   xt3d_WaveFormat sWave, kRate, 16, 1   -- 16-bit mono
   put xt3d_WaveData(sWave) into sData   -- 2 bytes a sample
   put item 1 of xt3d_WaveInfo(sWave) into sFrames
   put xt3d_LoadAudioStream(kRate, 16, 1) into sStream
   xt3d_PlayAudioStream sStream
   put 0 into sCursor
   repeat with i = 0 to kWindow - 1
      put (2 * pi * i) / (kWindow - 1) into x
      put 0.42 - 0.5 * cos(x) + 0.08 * cos(2 * x) into sBlackman[i]
      put 0 into sSamples[i]
   end repeat
   repeat with i = 0 to kBins - 1
      put 0 into sPrev[i]
   end repeat
   put numToByte(0) & numToByte(0) & numToByte(0) into sTail   -- green, blue, alpha of each bar's pixel
end xtExSetup

on xtExUpdate
   local tChunk, tEnd, tS, i
   if sFrames < 1 then exit xtExUpdate
   repeat while xt3d_IsAudioStreamProcessed(sStream)
      put sCursor + kChunk into tEnd
      if tEnd <= sFrames then
         put byte sCursor * 2 + 1 to tEnd * 2 of sData into tChunk
      else   -- round the end of the wave back to its start
         put byte sCursor * 2 + 1 to sFrames * 2 of sData into tChunk
         put byte 1 to (tEnd - sFrames) * 2 of sData after tChunk
      end if
      put tEnd mod sFrames into sCursor
      xt3d_UpdateAudioStream sStream, tChunk, kChunk
      -- the window's samples: each the mean of two neighbours (as raylib's), -1..1
      put xt3d_DataToSamples(tChunk, 16) into tS
      split tS by comma
      repeat with i = 0 to kWindow - 1
         put (tS[2 * i + 1] + tS[2 * i + 2]) * 0.5 into sSamples[i]
      end repeat
   end repeat
   xtCaptureFrame
end xtExUpdate

-- raylib's CaptureFrame: windowed samples -> spectrum -> smoothed -> decibels -> 0..1 -> one row of pixels
command xtCaptureFrame
   local tList, i, tMag, tSmooth, tDb, tNorm, tRow
   repeat with i = 0 to kWindow - 1
      put sSamples[i] * sBlackman[i] & comma after tList
   end repeat
   put xt3d_FFTMagnitudes(tList) into tMag
   split tMag by comma
   repeat with i = 0 to kBins - 1
      put 0.8 * sPrev[i] + 0.2 * tMag[i + 1] into tSmooth
      put tSmooth into sPrev[i]
      put ln(max(tSmooth, 1e-40)) * (20 / ln(10)) into tDb
      put max(0, min(1, (tDb + 100) / 70)) into tNorm   -- -100..-30 dB
      put numToByte(round(tNorm * 255)) & sTail after tRow
   end repeat
   xt3d_UpdateTexture sTex, tRow
end xtCaptureFrame

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginShaderMode sShader
   xt3d_SetShaderValueTexture sShader, sChannelLoc, sTex
   xt3d_DrawTextureRec xt3d_RenderTextureGetTexture(sTarget), 0, 0, 800, -450, 0, 0, 255,255,255,255
   xt3d_EndShaderMode
end xtExDraw

on xtExFree
   if sShader > 0 then xt3d_UnloadShader sShader
   if sTarget > 0 then xt3d_UnloadRenderTexture sTarget
   if sTex > 0 then xt3d_UnloadTexture sTex
   if sStream > 0 then xt3d_UnloadAudioStream sStream
   if sWave > 0 then xt3d_UnloadWave sWave
   if sStream is not empty then xt3d_CloseAudioDevice
   put empty into sStream
   put empty into sData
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
