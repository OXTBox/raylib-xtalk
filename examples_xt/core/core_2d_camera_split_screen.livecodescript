script "core_2d_camera_split_screen"
-- ===========================================================================================
-- core_2d_camera_split_screen: our xTalk version of the raylib example "core_2d_camera_split_screen" (core/core_2d_camera_split_screen.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: two 2D cameras, each following its own player, side by side in render textures.
-- Keys: W A S D move player 1 (red); arrow keys move player 2 (blue).
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_2d_camera_split_screen
--
-- Original example: raylib [core] example "core_2d_camera_split_screen"
--   Copyright (c) 2023-2025 Gabriel dos Santos Sanches (@gabrielssanches), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core 2d camera split screen - Esc in the raylib window ends it"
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

constant kSize = 40   -- PLAYER_SIZE
constant kKeyW = 87
constant kKeyA = 65
constant kKeyS = 83
constant kKeyD = 68
constant kKeyRight = 262
constant kKeyLeft = 263
constant kKeyDown = 264
constant kKeyUp = 265

local sP1X, sP1Y, sP2X, sP2Y, sCam1, sCam2, sRT1, sRT2, sTex1, sTex2

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [core] example - 2d camera split screen (xTalk)"
   xt3d_ClearWindowState 128
   put 200 into sP1X
   put 200 into sP1Y
   put 250 into sP2X
   put 200 into sP2Y
   put xt3d_Camera2DCreate(200, 200, sP1X, sP1Y, 0, 1) into sCam1   -- offset, target, rotation, zoom
   put xt3d_Camera2DCreate(200, 200, sP2X, sP2Y, 0, 1) into sCam2
   put xt3d_LoadRenderTexture(400, 450) into sRT1
   put xt3d_LoadRenderTexture(400, 450) into sRT2
   put xt3d_RenderTextureGetTexture(sRT1) into sTex1
   put xt3d_RenderTextureGetTexture(sRT2) into sTex2
end xtExSetup

on xtExUpdate
   if xt3d_IsKeyDown(kKeyS) then
      add 3 to sP1Y
   else if xt3d_IsKeyDown(kKeyW) then
      subtract 3 from sP1Y
   end if
   if xt3d_IsKeyDown(kKeyD) then
      add 3 to sP1X
   else if xt3d_IsKeyDown(kKeyA) then
      subtract 3 from sP1X
   end if
   if xt3d_IsKeyDown(kKeyUp) then
      subtract 3 from sP2Y
   else if xt3d_IsKeyDown(kKeyDown) then
      add 3 to sP2Y
   end if
   if xt3d_IsKeyDown(kKeyRight) then
      add 3 to sP2X
   else if xt3d_IsKeyDown(kKeyLeft) then
      subtract 3 from sP2X
   end if
   xt3d_Camera2DSet sCam1, 200, 200, sP1X, sP1Y, 0, 1
   xt3d_Camera2DSet sCam2, 200, 200, sP2X, sP2Y, 0, 1
   xtExDrawView sRT1, sCam1, "PLAYER1: W/S/A/D to move", "190,33,55,255"   -- MAROON
   xtExDrawView sRT2, sCam2, "PLAYER2: UP/DOWN/LEFT/RIGHT to move", "0,82,172,255"   -- DARKBLUE
end xtExUpdate

-- one player's half: the grid with its cell names, both players, the label
command xtExDrawView pRT, pCam, pLabel, pColor
   local i, j
   xt3d_BeginTextureMode pRT
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode2D pCam
   repeat with i = 0 to 800 div kSize
      xt3d_DrawLineV kSize * i, 0, kSize * i, 450, 200,200,200,255   -- LIGHTGRAY
   end repeat
   repeat with i = 0 to 450 div kSize
      xt3d_DrawLineV 0, kSize * i, 800, kSize * i, 200,200,200,255
   end repeat
   repeat with i = 0 to 800 div kSize - 1
      repeat with j = 0 to 450 div kSize - 1
         xt3d_DrawText "[" & i & "," & j & "]", 10 + kSize * i, 15 + kSize * j, 10, 200,200,200,255
      end repeat
   end repeat
   xt3d_DrawRectangleRec sP1X, sP1Y, kSize, kSize, 230,41,55,255   -- RED
   xt3d_DrawRectangleRec sP2X, sP2Y, kSize, kSize, 0,121,241,255   -- BLUE
   xt3d_EndMode2D
   xt3d_DrawRectangle 0, 0, 400, 30, 245,245,245,153   -- Fade(RAYWHITE, 0.6)
   xt3d_DrawText pLabel, 10, 10, 10, item 1 of pColor, item 2 of pColor, item 3 of pColor, item 4 of pColor
   xt3d_EndTextureMode
end xtExDrawView

on xtExDraw
   xt3d_ClearBackground 0,0,0,255   -- BLACK
   xt3d_DrawTextureRec sTex1, 0, 0, 400, -450, 0, 0, 255,255,255,255
   xt3d_DrawTextureRec sTex2, 0, 0, 400, -450, 400, 0, 255,255,255,255
   xt3d_DrawRectangle 400 - 2, 0, 4, 450, 200,200,200,255   -- LIGHTGRAY
end xtExDraw

on xtExFree
   if sRT1 > 0 then xt3d_UnloadRenderTexture sRT1
   if sRT2 > 0 then xt3d_UnloadRenderTexture sRT2
   if sCam1 > 0 then xt3d_Camera2DFree sCam1
   if sCam2 > 0 then xt3d_Camera2DFree sCam2
   put 0 into sRT1
   put 0 into sRT2
   put 0 into sCam1
   put 0 into sCam2
end xtExFree
