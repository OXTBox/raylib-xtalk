script "shaders_spotlight_rendering"
-- ===========================================================================================
-- shaders_spotlight_rendering: our xTalk version of the raylib example "shaders_spotlight_rendering" (shaders/shaders_spotlight_rendering.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: three spotlights cut out of a black overlay by a shader: one follows the mouse, two bounce around, over a starfield and sixteen raylib logos.
-- Keys: move the mouse.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shaders_spotlight_rendering
--
-- Original example: raylib [shaders] example "shaders_spotlight_rendering"
--   Copyright (c) 2019-2025 Chris Camacho (@chriscamacho) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shaders spotlight rendering - Esc in the raylib window ends it"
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

constant kStars = 400
constant kSpots = 3

local sTex, sSX, sSY, sVX, sVY, sFrames, sShader, sPosLoc, sPX, sPY, sPVX, sPVY

on xtExSetup
   local i, m
   xt3d_InitWindow 800, 450, "raylib [shaders] example - spotlight rendering (xTalk)"
   xt3d_ClearWindowState 128
   xt3d_HideCursor
   put xt3d_LoadTexture(xtExResource("raysan.png")) into sTex
   repeat with i = 1 to kStars
      xtExResetStar i
   end repeat
   -- run the stars for a while first (screenWidth / 2 steps), so they fill the screen: one star at a time, its
   -- 400 steps worked out in one go (the same as stepping all stars 400 times: they do not meet)
   repeat with i = 1 to kStars
      repeat with m = 1 to 400
         add sVX[i] to sSX[i]
         add sVY[i] to sSY[i]
         if sSX[i] < 0 or sSX[i] > 800 or sSY[i] < 0 or sSY[i] > 450 then xtExResetStar i
      end repeat
   end repeat
   put 0 into sFrames
   put xt3d_LoadShader("", xtExResource("shaders/glsl330/spotlight.fs")) into sShader
   xt3d_SetShaderValueFloats sShader, xt3d_GetShaderLocation(sShader, "screenWidth"), 1, xt3d_GetScreenWidth(), 0, 0, 0
   repeat with i = 0 to kSpots - 1
      put xt3d_GetShaderLocation(sShader, "spots[" & i & "].pos") into sPosLoc[i]
      put xt3d_GetRandomValue(64, 800 - 64) into sPX[i]
      put xt3d_GetRandomValue(64, 450 - 64) into sPY[i]
      put 0 into sPVX[i]
      put 0 into sPVY[i]
      repeat while abs(sPVX[i]) + abs(sPVY[i]) < 2
         put xt3d_GetRandomValue(-400, 40) / 25 into sPVX[i]
         put xt3d_GetRandomValue(-400, 40) / 25 into sPVY[i]
      end repeat
      xt3d_SetShaderValueFloats sShader, sPosLoc[i], 2, sPX[i], sPY[i], 0, 0
      xt3d_SetShaderValueFloats sShader, xt3d_GetShaderLocation(sShader, "spots[" & i & "].inner"), 1, 28 * (i + 1), 0, 0, 0
      xt3d_SetShaderValueFloats sShader, xt3d_GetShaderLocation(sShader, "spots[" & i & "].radius"), 1, 48 * (i + 1), 0, 0, 0
   end repeat
end xtExSetup

command xtExResetStar i
   local tFast
   put 400 into sSX[i]
   put 225 into sSY[i]
   -- a new speed until it moves (the C's test: |x| + (|y| > 1) must not be 0)
   repeat
      put xt3d_GetRandomValue(-1000, 1000) / 100 into sVX[i]
      put xt3d_GetRandomValue(-1000, 1000) / 100 into sVY[i]
      put 0 into tFast
      if abs(sVY[i]) > 1 then put 1 into tFast
      if abs(sVX[i]) + tFast is not 0 then exit repeat
   end repeat
   add sVX[i] * 8 to sSX[i]
   add sVY[i] * 8 to sSY[i]
end xtExResetStar

on xtExUpdate
   local i
   add 1 to sFrames
   repeat with i = 1 to kStars
      add sVX[i] to sSX[i]
      add sVY[i] to sSY[i]
      if sSX[i] < 0 or sSX[i] > 800 or sSY[i] < 0 or sSY[i] > 450 then xtExResetStar i
   end repeat
   repeat with i = 0 to kSpots - 1
      if i is 0 then   -- the shader counts y from the bottom
         put xt3d_GetMouseX() into sPX[i]
         put 450 - xt3d_GetMouseY() into sPY[i]
      else
         add sPVX[i] to sPX[i]
         add sPVY[i] to sPY[i]
         if sPX[i] < 64 then put -sPVX[i] into sPVX[i]
         if sPX[i] > 800 - 64 then put -sPVX[i] into sPVX[i]
         if sPY[i] < 64 then put -sPVY[i] into sPVY[i]
         if sPY[i] > 450 - 64 then put -sPVY[i] into sPVY[i]
      end if
      xt3d_SetShaderValueFloats sShader, sPosLoc[i], 2, sPX[i], sPY[i], 0, 0
   end repeat
end xtExUpdate

on xtExDraw
   local i
   xt3d_ClearBackground 0,82,172,255   -- DARKBLUE
   repeat with i = 1 to kStars
      xt3d_DrawRectangle trunc(sSX[i]), trunc(sSY[i]), 2, 2, 255,255,255,255
   end repeat
   repeat with i = 0 to 15
      xt3d_DrawTexture sTex, trunc(400 + cos((sFrames + i * 8) / 51.45) * (800 / 2.2) - 32), \
            trunc(225 + sin((sFrames + i * 8) / 17.87) * (450 / 4.2)), 255,255,255,255
   end repeat
   xt3d_BeginShaderMode sShader
   xt3d_DrawRectangle 0, 0, 800, 450, 255,255,255,255
   xt3d_EndShaderMode
   xt3d_DrawFPS 10, 10
   xt3d_DrawText "Move the mouse!", 10, 30, 20, 0,228,48,255   -- GREEN
   xt3d_DrawText "Pitch Black", trunc(800 * 0.2), 225, 20, 0,228,48,255
   xt3d_DrawText "Dark", trunc(800 * 0.66), 225, 20, 0,228,48,255
end xtExDraw

on xtExFree
   xt3d_ShowCursor
   if sTex > 0 then xt3d_UnloadTexture sTex
   if sShader > 0 then xt3d_UnloadShader sShader
   put 0 into sTex
   put 0 into sShader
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
