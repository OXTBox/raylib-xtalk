script "textures_magnifying_glass"
-- ===========================================================================================
-- textures_magnifying_glass: our xTalk version of the raylib example "textures_magnifying_glass" (textures/textures_magnifying_glass.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a round magnifying glass that follows the mouse and shows hidden bunnies: the scene drawn zoomed into a render texture, cut round with a mask through a custom blend (rlSetBlendFactorsSeparate).
-- Keys: move the mouse.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py textures_magnifying_glass
--
-- Original example: raylib [textures] example "textures_magnifying_glass"
--   Copyright (c) 2026 Luke Vaughan (@badram), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib textures magnifying glass - Esc in the raylib window ends it"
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

local sBunny, sParrots, sMask, sGlass, sGlassTex, sCamera

on xtExSetup
   local tCircle
   xt3d_InitWindow 800, 450, "raylib [textures] example - magnifying glass (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_LoadTexture(xtExResource("raybunny.png")) into sBunny
   put xt3d_LoadTexture(xtExResource("parrots.png")) into sParrots
   put xt3d_GenImageColor(256, 256, 0, 0, 0, 0) into tCircle   -- BLANK
   xt3d_ImageDrawCircle tCircle, 128, 128, 128, 255,255,255,255
   put xt3d_LoadTextureFromImage(tCircle) into sMask
   xt3d_UnloadImage tCircle
   put xt3d_LoadRenderTexture(256, 256) into sGlass
   put xt3d_RenderTextureGetTexture(sGlass) into sGlassTex
   put xt3d_Camera2DCreate(128, 128, 0, 0, 0, 2) into sCamera   -- zoom 2, offset half the glass
end xtExSetup

on xtExUpdate
   local tMouse
   put xt3d_GetMousePosition() into tMouse
   xt3d_Camera2DSet sCamera, 128, 128, item 1 of tMouse, item 2 of tMouse, 0, 2   -- the glass looks at the mouse
end xtExUpdate

command xtScene
   xt3d_DrawTexture sParrots, 144, 33, 255,255,255,255
   xt3d_DrawText "Use the magnifying glass to find hidden bunnies!", 154, 6, 20, 0,0,0,255
end xtScene

on xtExDraw
   local tMouse, mx, my
   put xt3d_GetMousePosition() into tMouse
   put item 1 of tMouse into mx
   put item 2 of tMouse into my
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xtScene

   xt3d_BeginTextureMode sGlass
   xt3d_ClearBackground 245,245,245,255
   xt3d_BeginMode2D sCamera
   xtScene
   xt3d_BeginBlendMode 2   -- BLEND_MULTIPLIED: the bunnies only show in the glass
   xt3d_DrawTexture sBunny, 250, 350, 255,255,255,255
   xt3d_DrawTexture sBunny, 500, 100, 255,255,255,255
   xt3d_DrawTexture sBunny, 420, 300, 255,255,255,255
   xt3d_DrawTexture sBunny, 650, 10, 255,255,255,255
   xt3d_EndBlendMode
   xt3d_EndMode2D
   -- the round mask keeps the colours and takes its own alpha: outside the circle the glass is clear
   xt3d_BeginBlendMode 7   -- BLEND_CUSTOM_SEPARATE
   xt3d_rlSetBlendFactorsSeparate 0, 1, 1, 0, 32774, 32774   -- RL_ZERO, RL_ONE, RL_ONE, RL_ZERO, RL_FUNC_ADD (0x8006) x2
   xt3d_DrawTexture sMask, 0, 0, 255,255,255,255
   xt3d_EndBlendMode
   xt3d_EndTextureMode

   xt3d_DrawTextureRec sGlassTex, 0, 0, 256, -256, mx - 128, my - 128, 255,255,255,255   -- negative height: right way up
   xt3d_DrawRing mx, my, 126, 130, 0, 360, 64, 0,0,0,255   -- BLACK
   xt3d_DrawCircle trunc(mx - 64 * mx / 800) - 32, trunc(my - 64 * my / 800) - 32, 4, 255,255,255,127   -- a glint, ColorAlpha(WHITE, 0.5)
end xtExDraw

on xtExFree
   if sBunny > 0 then xt3d_UnloadTexture sBunny
   if sParrots > 0 then xt3d_UnloadTexture sParrots
   if sMask > 0 then xt3d_UnloadTexture sMask
   if sGlass > 0 then xt3d_UnloadRenderTexture sGlass
   if sCamera > 0 then xt3d_Camera2DFree sCamera
   put 0 into sBunny
   put 0 into sParrots
   put 0 into sMask
   put 0 into sGlass
   put 0 into sCamera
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
