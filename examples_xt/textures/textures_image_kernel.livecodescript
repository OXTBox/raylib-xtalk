script "textures_image_kernel"
-- ===========================================================================================
-- textures_image_kernel: our xTalk version of the raylib example "textures_image_kernel" (textures/textures_image_kernel.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a cat picture four ways: sharpened, edges (Sobel), blurred (Gaussian six times) and as it is, each made with ImageKernelConvolution and a 3x3 kernel.
-- Keys: none.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py textures_image_kernel
--
-- Original example: raylib [textures] example "textures_image_kernel"
--   Copyright (c) 2015-2025 Karim Salem (@kimo-s), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib textures image kernel - Esc in the raylib window ends it"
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

local sTexCat, sTexSharpened, sTexSobel, sTexGaussian

-- a kernel divided by its sum, so the picture keeps its brightness (a sum of 0 is left as it is)
function normalizeKernel pKernel
   local tSum, tOut
   put 0 into tSum
   repeat for each item tK in pKernel
      add tK to tSum
   end repeat
   if tSum is 0 then return pKernel
   repeat for each item tK in pKernel
      put tK / tSum & comma after tOut
   end repeat
   delete the last char of tOut
   return tOut
end normalizeKernel

on xtExSetup
   local tCat, tGaussianKernel, tSobelKernel, tSharpenKernel, tSharpened, tSobel, tGaussian
   xt3d_InitWindow 800, 450, "raylib [textures] example - image kernel (xTalk)"
   put xt3d_LoadImage(xtExResource("cat.png")) into tCat   -- in CPU memory (RAM)
   put normalizeKernel("1,2,1, 2,4,2, 1,2,1") into tGaussianKernel
   put normalizeKernel("1,0,-1, 2,0,-2, 1,0,-1") into tSobelKernel
   put normalizeKernel("0,-1,0, -1,5,-1, 0,-1,0") into tSharpenKernel
   put xt3d_ImageCopy(tCat) into tSharpened
   xt3d_ImageKernelConvolution tSharpened, tSharpenKernel
   put xt3d_ImageCopy(tCat) into tSobel
   xt3d_ImageKernelConvolution tSobel, tSobelKernel
   put xt3d_ImageCopy(tCat) into tGaussian
   repeat 6 times
      xt3d_ImageKernelConvolution tGaussian, tGaussianKernel
   end repeat
   xt3d_ImageCrop tCat, 0, 0, 200, 450
   xt3d_ImageCrop tGaussian, 0, 0, 200, 450
   xt3d_ImageCrop tSobel, 0, 0, 200, 450
   xt3d_ImageCrop tSharpened, 0, 0, 200, 450
   -- to textures (GPU memory); then the images can go
   put xt3d_LoadTextureFromImage(tCat) into sTexCat
   put xt3d_LoadTextureFromImage(tSharpened) into sTexSharpened
   put xt3d_LoadTextureFromImage(tSobel) into sTexSobel
   put xt3d_LoadTextureFromImage(tGaussian) into sTexGaussian
   xt3d_UnloadImage tCat
   xt3d_UnloadImage tGaussian
   xt3d_UnloadImage tSobel
   xt3d_UnloadImage tSharpened
end xtExSetup

on xtExUpdate
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawTexture sTexSharpened, 0, 0, 255,255,255,255
   xt3d_DrawTexture sTexSobel, 200, 0, 255,255,255,255
   xt3d_DrawTexture sTexGaussian, 400, 0, 255,255,255,255
   xt3d_DrawTexture sTexCat, 600, 0, 255,255,255,255
end xtExDraw

on xtExFree
   if sTexCat > 0 then xt3d_UnloadTexture sTexCat
   if sTexGaussian > 0 then xt3d_UnloadTexture sTexGaussian
   if sTexSobel > 0 then xt3d_UnloadTexture sTexSobel
   if sTexSharpened > 0 then xt3d_UnloadTexture sTexSharpened
   put 0 into sTexCat
   put 0 into sTexGaussian
   put 0 into sTexSobel
   put 0 into sTexSharpened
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
