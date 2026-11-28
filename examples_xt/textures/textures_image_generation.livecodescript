script "textures_image_generation"
-- ===========================================================================================
-- textures_image_generation: our xTalk version of the raylib example "textures_image_generation" (textures/textures_image_generation.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: nine pictures made by raylib with no file: gradients, a chequerboard, white noise, Perlin noise, cells.
-- Keys: left click or Right arrow shows the next picture.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py textures_image_generation
--
-- Original example: raylib [textures] example "textures_image_generation"
--   Copyright (c) 2017-2025 Wilhem Barbier (@nounoursheureux) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib textures image generation - Esc in the raylib window ends it"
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

constant kCount = 9
constant kLeft = 0   -- MOUSE_BUTTON_LEFT
constant kKeyRight = 262

local sTexA, sCurrent   -- sTexA[0..8] = texture handles

on xtExSetup
   local i, tImageA
   xt3d_InitWindow 800, 450, "raylib [textures] example - image generation (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_GenImageGradientLinear(800, 450, 0, 230,41,55,255, 0,121,241,255) into tImageA[0]    -- RED to BLUE
   put xt3d_GenImageGradientLinear(800, 450, 90, 230,41,55,255, 0,121,241,255) into tImageA[1]
   put xt3d_GenImageGradientLinear(800, 450, 45, 230,41,55,255, 0,121,241,255) into tImageA[2]
   put xt3d_GenImageGradientRadial(800, 450, 0, 255,255,255,255, 0,0,0,255) into tImageA[3]       -- WHITE to BLACK
   put xt3d_GenImageGradientSquare(800, 450, 0, 255,255,255,255, 0,0,0,255) into tImageA[4]
   put xt3d_GenImageChecked(800, 450, 32, 32, 230,41,55,255, 0,121,241,255) into tImageA[5]
   put xt3d_GenImageWhiteNoise(800, 450, 0.5) into tImageA[6]
   put xt3d_GenImagePerlinNoise(800, 450, 50, 50, 4) into tImageA[7]
   put xt3d_GenImageCellular(800, 450, 32) into tImageA[8]
   repeat with i = 0 to kCount - 1
      put xt3d_LoadTextureFromImage(tImageA[i]) into sTexA[i]
      xt3d_UnloadImage tImageA[i]
   end repeat
   put 0 into sCurrent
end xtExSetup

on xtExUpdate
   if xt3d_IsMouseButtonPressed(kLeft) or xt3d_IsKeyPressed(kKeyRight) then
      put (sCurrent + 1) mod kCount into sCurrent
   end if
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawTexture sTexA[sCurrent], 0, 0, 255,255,255,255
   xt3d_DrawRectangle 30, 400, 325, 30, 102,191,255,127   -- Fade(SKYBLUE, 0.5)
   xt3d_DrawRectangleLines 30, 400, 325, 30, 255,255,255,127   -- Fade(WHITE, 0.5)
   xt3d_DrawText "MOUSE LEFT BUTTON to CYCLE PROCEDURAL TEXTURES", 40, 410, 10, 255,255,255,255
   switch sCurrent
      case 0
         xt3d_DrawText "VERTICAL GRADIENT", 560, 10, 20, 245,245,245,255   -- RAYWHITE
         break
      case 1
         xt3d_DrawText "HORIZONTAL GRADIENT", 540, 10, 20, 245,245,245,255
         break
      case 2
         xt3d_DrawText "DIAGONAL GRADIENT", 540, 10, 20, 245,245,245,255
         break
      case 3
         xt3d_DrawText "RADIAL GRADIENT", 580, 10, 20, 200,200,200,255   -- LIGHTGRAY
         break
      case 4
         xt3d_DrawText "SQUARE GRADIENT", 580, 10, 20, 200,200,200,255
         break
      case 5
         xt3d_DrawText "CHECKED", 680, 10, 20, 245,245,245,255
         break
      case 6
         xt3d_DrawText "WHITE NOISE", 640, 10, 20, 230,41,55,255   -- RED
         break
      case 7
         xt3d_DrawText "PERLIN NOISE", 640, 10, 20, 230,41,55,255
         break
      case 8
         xt3d_DrawText "CELLULAR", 670, 10, 20, 245,245,245,255
         break
   end switch
end xtExDraw

on xtExFree
   local i
   repeat with i = 0 to kCount - 1
      if sTexA[i] > 0 then xt3d_UnloadTexture sTexA[i]
   end repeat
   put empty into sTexA
end xtExFree
