script "text_font_filters"
-- ===========================================================================================
-- text_font_filters: our xTalk version of the raylib example "text_font_filters" (text/text_font_filters.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: one TTF font made at 96 px (xt3d_LoadFontEx) with mipmaps on its atlas (xt3d_FontGetTexture + GenTextureMipmaps), drawn at any size with the three texture filters: point (blocky), bilinear and trilinear (smooth when small).
-- Keys: mouse wheel changes the size; 1 2 3 pick the filter; Left / Right move the text; drop a .ttf file on the raylib window to load it at the current size.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py text_font_filters
--
-- Original example: raylib [text] example "text_font_filters"
--   Copyright (c) 2015-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib text font filters - Esc in the raylib window ends it"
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

local sMsg, sFont, sFontTex, sFontSize, sX, sY, sFilter

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [text] example - font filters (xTalk)"
   xt3d_ClearWindowState 128
   put "Loaded Font" into sMsg
   put xt3d_LoadFontEx(xtExResource("KAISG.ttf"), 96, "") into sFont   -- "" = the default 95 characters
   put xt3d_FontGetTexture(sFont) into sFontTex   -- borrowed: freed with the font
   xt3d_GenTextureMipmaps sFontTex
   put item 1 of xt3d_FontInfo(sFont) into sFontSize
   put 40 into sX
   put 450 / 2 - 80 into sY
   xt3d_SetTextureFilter sFontTex, 0   -- TEXTURE_FILTER_POINT
   put 0 into sFilter
end xtExSetup

on xtExUpdate
   local tPath
   add xt3d_GetMouseWheelMove() * 4 to sFontSize
   if xt3d_IsKeyPressed(49) then   -- KEY_ONE
      xt3d_SetTextureFilter sFontTex, 0   -- POINT
      put 0 into sFilter
   else if xt3d_IsKeyPressed(50) then   -- KEY_TWO
      xt3d_SetTextureFilter sFontTex, 1   -- BILINEAR
      put 1 into sFilter
   else if xt3d_IsKeyPressed(51) then   -- KEY_THREE
      xt3d_SetTextureFilter sFontTex, 2   -- TRILINEAR (uses the mipmaps)
      put 2 into sFilter
   end if
   if xt3d_IsKeyDown(263) then   -- KEY_LEFT
      subtract 10 from sX
   else if xt3d_IsKeyDown(262) then   -- KEY_RIGHT
      add 10 to sX
   end if
   if xt3d_IsFileDropped() then
      put line 1 of xt3d_LoadDroppedFiles() into tPath   -- only the first file dropped, as raylib's C
      if xt3d_IsFileExtension(tPath, ".ttf") then
         xt3d_UnloadFont sFont
         put xt3d_LoadFontEx(tPath, trunc(sFontSize), "") into sFont
         put xt3d_FontGetTexture(sFont) into sFontTex   -- the new font's atlas (no mipmaps: raylib's C makes none either)
      end if
   end if
end xtExUpdate

on xtExDraw
   local tSize
   put xt3d_MeasureTextEx(sFont, sMsg, sFontSize, 0) into tSize
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawText "Use mouse wheel to change font size", 20, 20, 10, 130,130,130,255   -- GRAY
   xt3d_DrawText "Use KEY_RIGHT and KEY_LEFT to move text", 20, 40, 10, 130,130,130,255
   xt3d_DrawText "Use 1, 2, 3 to change texture filter", 20, 60, 10, 130,130,130,255
   xt3d_DrawText "Drop a new TTF font for dynamic loading", 20, 80, 10, 80,80,80,255   -- DARKGRAY
   xt3d_DrawTextEx sFont, sMsg, sX, sY, sFontSize, 0, 0,0,0,255   -- BLACK
   xt3d_DrawRectangle 0, 450 - 80, 800, 80, 200,200,200,255   -- LIGHTGRAY
   xt3d_DrawText format("Font size: %02.02f", sFontSize), 20, 450 - 50, 10, 80,80,80,255
   xt3d_DrawText format("Text size: [%02.02f, %02.02f]", item 1 of tSize, item 2 of tSize), 20, 450 - 30, 10, 80,80,80,255
   xt3d_DrawText "CURRENT TEXTURE FILTER:", 250, 400, 20, 130,130,130,255
   if sFilter is 0 then
      xt3d_DrawText "POINT", 570, 400, 20, 0,0,0,255
   else if sFilter is 1 then
      xt3d_DrawText "BILINEAR", 570, 400, 20, 0,0,0,255
   else
      xt3d_DrawText "TRILINEAR", 570, 400, 20, 0,0,0,255
   end if
end xtExDraw

on xtExFree
   if sFont > 0 then xt3d_UnloadFont sFont
   put 0 into sFont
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
