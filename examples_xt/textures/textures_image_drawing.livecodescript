script "textures_image_drawing"
-- ===========================================================================================
-- textures_image_drawing: our xTalk version of the raylib example "textures_image_drawing" (textures/textures_image_drawing.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: pictures composed on the CPU before upload: a cat cropped, flipped and resized onto the parrots, pixels and shapes drawn, text written with a sprite font at its own size (font.baseSize from xt3d_FontInfo), then one texture.
-- Keys: none.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py textures_image_drawing
--
-- Original example: raylib [textures] example "textures_image_drawing"
--   Copyright (c) 2016-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib textures image drawing - Esc in the raylib window ends it"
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

local sTexture, sW, sH

on xtExSetup
   local tCat, tParrots, tFont, tInfo, tCW, tCH
   xt3d_InitWindow 800, 450, "raylib [textures] example - image drawing (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_LoadImage(xtExResource("cat.png")) into tCat
   xt3d_ImageCrop tCat, 100, 10, 280, 380
   xt3d_ImageFlipHorizontal tCat
   xt3d_ImageResize tCat, 150, 200
   put xt3d_ImageInfo(tCat) into tInfo
   put item 1 of tInfo into tCW
   put item 2 of tInfo into tCH

   put xt3d_LoadImage(xtExResource("parrots.png")) into tParrots
   xt3d_ImageDrawImagePro tParrots, tCat, 0, 0, tCW, tCH, 30, 40, tCW * 1.5, tCH * 1.5, 0, 0, 0, 255,255,255,255   -- WHITE
   put xt3d_ImageInfo(tParrots) into tInfo
   xt3d_ImageCrop tParrots, 0, 50, item 1 of tInfo, item 2 of tInfo - 100

   xt3d_ImageDrawPixel tParrots, 10, 10, 245,245,245,255   -- RAYWHITE
   xt3d_ImageDrawCircleLines tParrots, 10, 10, 5, 245,245,245,255
   xt3d_ImageDrawRectangle tParrots, 5, 20, 10, 10, 245,245,245,255
   xt3d_UnloadImage tCat

   put xt3d_LoadFont(xtExResource("custom_jupiter_crash.png")) into tFont
   xt3d_ImageDrawTextEx tParrots, tFont, "PARROTS & CAT", 300, 230, item 1 of xt3d_FontInfo(tFont), -2, 255,255,255,255
   xt3d_UnloadFont tFont

   put xt3d_LoadTextureFromImage(tParrots) into sTexture
   xt3d_UnloadImage tParrots
   put xt3d_TextureInfo(sTexture) into tInfo
   put item 2 of tInfo into sW
   put item 3 of tInfo into sH
end xtExSetup

on xtExUpdate
end xtExUpdate

on xtExDraw
   local tX, tY
   put 800 div 2 - sW div 2 into tX
   put 450 div 2 - sH div 2 - 40 into tY
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawTexture sTexture, tX, tY, 255,255,255,255
   xt3d_DrawRectangleLines tX, tY, sW, sH, 80,80,80,255   -- DARKGRAY
   xt3d_DrawText "We are drawing only one texture from various images composed!", 240, 350, 10, 80,80,80,255
   xt3d_DrawText "Source images have been cropped, scaled, flipped and copied one over the other.", 190, 370, 10, 80,80,80,255
end xtExDraw

on xtExFree
   if sTexture > 0 then xt3d_UnloadTexture sTexture
   put 0 into sTexture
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
