script "textures_image_processing"
-- ===========================================================================================
-- textures_image_processing: our xTalk version of the raylib example "textures_image_processing" (textures/textures_image_processing.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a picture changed on the CPU (grayscale, tint, invert, contrast, brightness, blur, flips); its pixels come back to the script as bytes (LoadImageColors) and go up into the texture again (UpdateTexture).
-- Keys: click a process, or Up / Down to step through them.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py textures_image_processing
--
-- Original example: raylib [textures] example "textures_image_processing"
--   Copyright (c) 2016-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib textures image processing - Esc in the raylib window ends it"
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

constant kProcesses = 9

local sImOrigin, sImCopy, sTexture, sCurrent, sReload, sHover, sNames

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [textures] example - image processing (xTalk)"
   put xt3d_LoadImage(xtExResource("parrots.png")) into sImOrigin   -- in CPU memory (RAM)
   xt3d_ImageFormat sImOrigin, 7   -- RGBA 32 bit (PIXELFORMAT_UNCOMPRESSED_R8G8B8A8): what the texture update needs
   put xt3d_LoadTextureFromImage(sImOrigin) into sTexture   -- to the GPU (VRAM)
   put xt3d_ImageCopy(sImOrigin) into sImCopy
   put "NO PROCESSING,COLOR GRAYSCALE,COLOR TINT,COLOR INVERT,COLOR CONTRAST,COLOR BRIGHTNESS,GAUSSIAN BLUR," & \
         "FLIP VERTICAL,FLIP HORIZONTAL" into sNames
   put 0 into sCurrent   -- NONE
   put false into sReload
   put -1 into sHover
end xtExSetup

on xtExUpdate
   local tMouse, tPixels
   -- the toggle group, by mouse: buttons 150 x 30 at 40, 50 + 32 * i
   put xt3d_GetMousePosition() into tMouse
   put -1 into sHover
   repeat with i = 0 to kProcesses - 1
      if xt3d_CheckCollisionPointRec(item 1 of tMouse, item 2 of tMouse, 40, 50 + 32 * i, 150, 30) then
         put i into sHover
         if xt3d_IsMouseButtonReleased(0) then   -- MOUSE_BUTTON_LEFT
            put i into sCurrent
            put true into sReload
         end if
         exit repeat
      end if
   end repeat
   -- and by keyboard
   if xt3d_IsKeyPressed(264) then   -- KEY_DOWN
      add 1 to sCurrent
      if sCurrent > kProcesses - 1 then put 0 into sCurrent
      put true into sReload
   else if xt3d_IsKeyPressed(265) then   -- KEY_UP
      subtract 1 from sCurrent
      if sCurrent < 0 then put kProcesses - 1 into sCurrent
      put true into sReload
   end if
   if sReload then
      xt3d_UnloadImage sImCopy   -- the old copy goes
      put xt3d_ImageCopy(sImOrigin) into sImCopy   -- a fresh copy of the original
      -- image processing on the CPU is costly; for every frame it belongs in a shader
      switch sCurrent
         case 1
            xt3d_ImageColorGrayscale sImCopy
            break
         case 2
            xt3d_ImageColorTint sImCopy, 0,228,48,255   -- GREEN
            break
         case 3
            xt3d_ImageColorInvert sImCopy
            break
         case 4
            xt3d_ImageColorContrast sImCopy, -40
            break
         case 5
            xt3d_ImageColorBrightness sImCopy, -80
            break
         case 6
            xt3d_ImageBlurGaussian sImCopy, 10
            break
         case 7
            xt3d_ImageFlipVertical sImCopy
            break
         case 8
            xt3d_ImageFlipHorizontal sImCopy
            break
      end switch
      put xt3d_LoadImageColors(sImCopy) into tPixels   -- the pixels as bytes, r,g,b,a (RGBA 32 bit)
      xt3d_UpdateTexture sTexture, tPixels   -- the texture gets them
      put false into sReload
   end if
end xtExUpdate

on xtExDraw
   local tName, tOn, tW, tH
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawText "IMAGE PROCESSING:", 40, 30, 10, 80,80,80,255   -- DARKGRAY
   repeat with i = 0 to kProcesses - 1
      put item i + 1 of sNames into tName
      put (i = sCurrent or i = sHover) into tOn
      if tOn then
         xt3d_DrawRectangle 40, 50 + 32 * i, 150, 30, 102,191,255,255   -- SKYBLUE
         xt3d_DrawRectangleLines 40, 50 + 32 * i, 150, 30, 0,121,241,255   -- BLUE
         xt3d_DrawText tName, trunc(40 + 150 / 2 - xt3d_MeasureText(tName, 10) / 2), 50 + 32 * i + 11, 10, 0,82,172,255   -- DARKBLUE
      else
         xt3d_DrawRectangle 40, 50 + 32 * i, 150, 30, 200,200,200,255   -- LIGHTGRAY
         xt3d_DrawRectangleLines 40, 50 + 32 * i, 150, 30, 130,130,130,255   -- GRAY
         xt3d_DrawText tName, trunc(40 + 150 / 2 - xt3d_MeasureText(tName, 10) / 2), 50 + 32 * i + 11, 10, 80,80,80,255   -- DARKGRAY
      end if
   end repeat
   put item 2 of xt3d_TextureInfo(sTexture) into tW
   put item 3 of xt3d_TextureInfo(sTexture) into tH
   xt3d_DrawTexture sTexture, 800 - tW - 60, 450 div 2 - tH div 2, 255,255,255,255
   xt3d_DrawRectangleLines 800 - tW - 60, 450 div 2 - tH div 2, tW, tH, 0,0,0,255   -- BLACK
end xtExDraw

on xtExFree
   if sTexture > 0 then xt3d_UnloadTexture sTexture
   if sImOrigin > 0 then xt3d_UnloadImage sImOrigin
   if sImCopy > 0 then xt3d_UnloadImage sImCopy
   put 0 into sTexture
   put 0 into sImOrigin
   put 0 into sImCopy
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
