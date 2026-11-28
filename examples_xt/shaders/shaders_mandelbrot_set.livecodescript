script "shaders_mandelbrot_set"
-- ===========================================================================================
-- shaders_mandelbrot_set: our xTalk version of the raylib example "shaders_mandelbrot_set" (shaders/shaders_mandelbrot_set.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: the Mandelbrot set drawn by a shader, with six deep zooms to jump to; xTalk sends zoom, offset and iterations.
-- Keys: 1-6 points of interest, Up/Down more/fewer iterations, hold left/right mouse to zoom in/out towards the pointer, R recentres, F1 hides the help.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shaders_mandelbrot_set
--
-- Original example: raylib [shaders] example "shaders_mandelbrot_set"
--   Copyright (c) 2025 Jordi Santonja (@JordSant), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shaders mandelbrot set - Esc in the raylib window ends it"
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

constant kZoomSpeed = 1.01
constant kOffsetMul = 2
constant kStartZoom = 0.6
constant kLeft = 0
constant kRight = 1
constant kKeyR = 82
constant kKeyF1 = 290
constant kKeyUp = 265
constant kKeyDown = 264

local sShader, sTarget, sTex, sOffX, sOffY, sZoom, sIter, sIterMul, sZoomLoc, sOffLoc, sIterLoc, sHelp, sPoints

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shaders] example - mandelbrot set (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_LoadShader("", xtExResource("shaders/glsl330/mandelbrot_set.fs")) into sShader
   put xt3d_LoadRenderTexture(xt3d_GetScreenWidth(), xt3d_GetScreenHeight()) into sTarget
   put xt3d_RenderTextureGetTexture(sTarget) into sTex
   -- x, y, zoom
   put "-1.76826775,-0.00422996283,28435.9238" & cr & "0.322004497,-0.0357099883,56499.7266" & cr & \
         "-0.748880744,-0.0562955774,9237.59082" & cr & "-1.78385007,-0.0156200649,14599.5283" & cr & \
         "-0.0985441282,-0.924688697,26259.8535" & cr & "0.317785531,-0.0322612226,29297.9258" into sPoints
   put -0.5 into sOffX
   put 0 into sOffY
   put kStartZoom into sZoom
   put 333 into sIter      -- the desktop values
   put 166.5 into sIterMul
   put xt3d_GetShaderLocation(sShader, "zoom") into sZoomLoc
   put xt3d_GetShaderLocation(sShader, "offset") into sOffLoc
   put xt3d_GetShaderLocation(sShader, "maxIterations") into sIterLoc
   xtExSend
   put true into sHelp
end xtExSetup

command xtExSend
   xt3d_SetShaderValueFloats sShader, sZoomLoc, 1, sZoom, 0, 0, 0
   xt3d_SetShaderValueFloats sShader, sOffLoc, 2, sOffX, sOffY, 0, 0
   xt3d_SetShaderValueInt sShader, sIterLoc, sIter
end xtExSend

on xtExUpdate
   local i, tChanged, tMX, tMY
   put false into tChanged
   repeat with i = 1 to 6
      if xt3d_IsKeyPressed(48 + i) then
         put item 1 of line i of sPoints into sOffX
         put item 2 of line i of sPoints into sOffY
         put item 3 of line i of sPoints into sZoom
         put true into tChanged
         exit repeat
      end if
   end repeat
   if xt3d_IsKeyPressed(kKeyR) then
      put -0.5 into sOffX
      put 0 into sOffY
      put kStartZoom into sZoom
      put true into tChanged
   end if
   if xt3d_IsKeyPressed(kKeyF1) then put not sHelp into sHelp
   if xt3d_IsKeyPressed(kKeyUp) then
      put sIterMul * 1.4 into sIterMul
      put true into tChanged
   else if xt3d_IsKeyPressed(kKeyDown) then
      put sIterMul / 1.4 into sIterMul
      put true into tChanged
   end if
   if xt3d_IsMouseButtonDown(kLeft) or xt3d_IsMouseButtonDown(kRight) then
      if xt3d_IsMouseButtonDown(kLeft) then
         put sZoom * kZoomSpeed into sZoom
      else
         put sZoom / kZoomSpeed into sZoom
      end if
      put xt3d_GetMouseX() into tMX
      put xt3d_GetMouseY() into tMY
      add xt3d_GetFrameTime() * (tMX / 800 - 0.5) * kOffsetMul / sZoom to sOffX
      add xt3d_GetFrameTime() * (tMY / 450 - 0.5) * kOffsetMul / sZoom to sOffY
      put true into tChanged
   end if
   if tChanged then
      put trunc(sqrt(2 * sqrt(abs(1 - sqrt(37.5 * sZoom)))) * sIterMul) into sIter
      xtExSend
   end if
   xt3d_BeginTextureMode sTarget
   xt3d_ClearBackground 0,0,0,255
   xt3d_DrawRectangle 0, 0, xt3d_GetScreenWidth(), xt3d_GetScreenHeight(), 0,0,0,255
   xt3d_EndTextureMode
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 0,0,0,255
   xt3d_BeginShaderMode sShader
   xt3d_DrawTextureEx sTex, 0, 0, 0, 1, 255,255,255,255
   xt3d_EndShaderMode
   if sHelp then
      xt3d_DrawText "Press Mouse buttons right/left to zoom in/out and move", 10, 15, 10, 245,245,245,255
      xt3d_DrawText "Press F1 to toggle these controls", 10, 30, 10, 245,245,245,255
      xt3d_DrawText "Press [1 - 6] to change point of interest", 10, 45, 10, 245,245,245,255
      xt3d_DrawText "Press UP | DOWN to change number of iterations", 10, 60, 10, 245,245,245,255
      xt3d_DrawText "Press R to recenter the camera", 10, 75, 10, 245,245,245,255
   end if
end xtExDraw

on xtExFree
   if sShader > 0 then xt3d_UnloadShader sShader
   if sTarget > 0 then xt3d_UnloadRenderTexture sTarget
   put 0 into sShader
   put 0 into sTarget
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
