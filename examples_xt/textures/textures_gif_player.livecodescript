script "textures_gif_player"
-- ===========================================================================================
-- textures_gif_player: our xTalk version of the raylib example "textures_gif_player" (textures/textures_gif_player.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: an animated GIF loaded as one image (LoadImageAnim: every frame one after another), each frame copied into one texture in turn.
-- Keys: Right / Left make the frames slower / faster.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py textures_gif_player
--
-- Original example: raylib [textures] example "textures_gif_player"
--   Copyright (c) 2021-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib textures gif player - Esc in the raylib window ends it"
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

constant kMaxFrameDelay = 20
constant kMinFrameDelay = 1

local sImAnim, sTexAnim, sAnimFrames, sFrameBytes, sCurrentFrame, sFrameDelay, sFrameCounter, sOffset

on xtExSetup
   local tAnim
   xt3d_InitWindow 800, 450, "raylib [textures] example - gif player (xTalk)"
   -- the GIF: raylib's C gets one image with every frame one after another in its data (always RGBA, 4 bytes
   -- a pixel); here the image is the first frame and the bridge keeps the others, picked by their number
   put xt3d_LoadImageAnim(xtExResource("scarfy_run.gif")) into tAnim
   put item 1 of tAnim into sImAnim
   put item 2 of tAnim into sAnimFrames
   -- the texture starts as the first frame; it is updated with the next frame when its turn comes
   put xt3d_LoadTextureFromImage(sImAnim) into sTexAnim
   put item 1 of xt3d_ImageInfo(sImAnim) * item 2 of xt3d_ImageInfo(sImAnim) * 4 into sFrameBytes
   put 0 into sOffset
   put 0 into sCurrentFrame
   put 8 into sFrameDelay
   put 0 into sFrameCounter
end xtExSetup

on xtExUpdate
   add 1 to sFrameCounter
   if sFrameCounter >= sFrameDelay then
      -- the next frame; after the last one, back to the first
      add 1 to sCurrentFrame
      if sCurrentFrame >= sAnimFrames then put 0 into sCurrentFrame
      -- where that frame starts in the image's data (raylib's C adds this to image.data)
      put sFrameBytes * sCurrentFrame into sOffset
      -- the texture gets that frame (UpdateTexture with image.data + offset in raylib's C)
      xt3d_UpdateTextureFromImage sTexAnim, sImAnim, sCurrentFrame
      put 0 into sFrameCounter
   end if
   if xt3d_IsKeyPressed(262) then   -- KEY_RIGHT
      add 1 to sFrameDelay
   else if xt3d_IsKeyPressed(263) then   -- KEY_LEFT
      subtract 1 from sFrameDelay
   end if
   if sFrameDelay > kMaxFrameDelay then
      put kMaxFrameDelay into sFrameDelay
   else if sFrameDelay < kMinFrameDelay then
      put kMinFrameDelay into sFrameDelay
   end if
end xtExUpdate

on xtExDraw
   local tW
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawText format("TOTAL GIF FRAMES:  %02d", sAnimFrames), 50, 30, 20, 200,200,200,255   -- LIGHTGRAY
   xt3d_DrawText format("CURRENT FRAME: %02d", sCurrentFrame), 50, 60, 20, 130,130,130,255   -- GRAY
   xt3d_DrawText format("CURRENT FRAME IMAGE.DATA OFFSET: %02d", sOffset), 50, 90, 20, 130,130,130,255
   xt3d_DrawText "FRAMES DELAY: ", 100, 305, 10, 80,80,80,255   -- DARKGRAY
   xt3d_DrawText format("%02d frames", sFrameDelay), 620, 305, 10, 80,80,80,255
   xt3d_DrawText "PRESS RIGHT/LEFT KEYS to CHANGE SPEED!", 290, 350, 10, 80,80,80,255
   repeat with i = 0 to kMaxFrameDelay - 1
      if i < sFrameDelay then xt3d_DrawRectangle 190 + 21 * i, 300, 20, 20, 230,41,55,255   -- RED
      xt3d_DrawRectangleLines 190 + 21 * i, 300, 20, 20, 190,33,55,255   -- MAROON
   end repeat
   put item 2 of xt3d_TextureInfo(sTexAnim) into tW
   xt3d_DrawTexture sTexAnim, xt3d_GetScreenWidth() div 2 - tW div 2, 140, 255,255,255,255
   xt3d_DrawText "(c) Scarfy sprite by Eiden Marsal", 800 - 200, 450 - 20, 10, 130,130,130,255
end xtExDraw

on xtExFree
   if sTexAnim > 0 then xt3d_UnloadTexture sTexAnim
   if sImAnim > 0 then xt3d_UnloadImage sImAnim   -- every frame
   put 0 into sTexAnim
   put 0 into sImAnim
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
