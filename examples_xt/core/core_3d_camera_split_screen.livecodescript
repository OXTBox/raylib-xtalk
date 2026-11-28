script "core_3d_camera_split_screen"
-- ===========================================================================================
-- core_3d_camera_split_screen: our xTalk version of the raylib example "core_3d_camera_split_screen" (core/core_3d_camera_split_screen.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: two players, two cameras, one window: each camera draws into its own render texture, side by side.
-- Keys: W/S moves player 1 (red), Up/Down moves player 2 (blue).
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_3d_camera_split_screen
--
-- Original example: raylib [core] example "core_3d_camera_split_screen"
--   Copyright (c) 2021-2025 Jeffery Myers (@JeffM2501), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core 3d camera split screen - Esc in the raylib window ends it"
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

constant kKeyW = 87
constant kKeyS = 83
constant kKeyUp = 265
constant kKeyDown = 264
constant kCount = 5
constant kSpacing = 4

local sCam1, sCam2, sTarget1, sTarget2, sTex1, sTex2
local sP1Z, sP2X   -- player 1 moves along z, player 2 along x

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [core] example - 3d camera split screen (xTalk)"
   xt3d_ClearWindowState 128
   put -3 into sP1Z
   put -3 into sP2X
   -- position, target, up, fovy, projection 0 = perspective
   put xt3d_CameraCreate(0, 1, sP1Z, 0, 1, 0, 0, 1, 0, 45, 0) into sCam1
   put xt3d_CameraCreate(sP2X, 3, 0, 0, 3, 0, 0, 1, 0, 45, 0) into sCam2
   put xt3d_LoadRenderTexture(400, 450) into sTarget1
   put xt3d_LoadRenderTexture(400, 450) into sTarget2
   put xt3d_RenderTextureGetTexture(sTarget1) into sTex1
   put xt3d_RenderTextureGetTexture(sTarget2) into sTex2
end xtExSetup

on xtExUpdate
   local tStep
   put 10 * xt3d_GetFrameTime() into tStep
   if xt3d_IsKeyDown(kKeyW) then
      add tStep to sP1Z
   else if xt3d_IsKeyDown(kKeyS) then
      subtract tStep from sP1Z
   end if
   if xt3d_IsKeyDown(kKeyUp) then
      add tStep to sP2X
   else if xt3d_IsKeyDown(kKeyDown) then
      subtract tStep from sP2X
   end if
   -- the C moves position and target together: here every field is put back
   xt3d_CameraSet sCam1, 0, 1, sP1Z, 0, 1, sP1Z + 3, 0, 1, 0, 45, 0
   xt3d_CameraSet sCam2, sP2X, 3, 0, sP2X + 3, 3, 0, 0, 1, 0, 45, 0

   xtExDrawView sTarget1, sCam1, "PLAYER1: W/S to move", "190,33,55,255"   -- MAROON
   xtExDrawView sTarget2, sCam2, "PLAYER2: UP/DOWN to move", "0,82,172,255"   -- DARKBLUE
end xtExUpdate

-- one player's view of the world, into its render texture
command xtExDrawView pTarget, pCam, pLabel, pColor
   local x, z
   xt3d_BeginTextureMode pTarget
   xt3d_ClearBackground 102,191,255,255   -- SKYBLUE
   xt3d_BeginMode3D pCam
   xt3d_DrawPlane 0, 0, 0, 50, 50, 211,176,131,255   -- BEIGE
   repeat with x = -kCount * kSpacing to kCount * kSpacing step kSpacing
      repeat with z = -kCount * kSpacing to kCount * kSpacing step kSpacing
         xt3d_DrawCube x, 1.5, z, 1, 1, 1, 0,158,47,255   -- LIME
         xt3d_DrawCube x, 0.5, z, 0.25, 1, 0.25, 127,106,79,255   -- BROWN
      end repeat
   end repeat
   xt3d_DrawCube 0, 1, sP1Z, 1, 1, 1, 230,41,55,255   -- RED: player 1
   xt3d_DrawCube sP2X, 3, 0, 1, 1, 1, 0,121,241,255   -- BLUE: player 2
   xt3d_EndMode3D
   xt3d_DrawRectangle 0, 0, 400, 40, 245,245,245,204   -- Fade(RAYWHITE, 0.8)
   xt3d_DrawText pLabel, 10, 10, 20, item 1 of pColor, item 2 of pColor, item 3 of pColor, item 4 of pColor
   xt3d_EndTextureMode
end xtExDrawView

on xtExDraw
   xt3d_ClearBackground 0,0,0,255   -- BLACK
   -- a negative source height keeps a render texture upright
   xt3d_DrawTextureRec sTex1, 0, 0, 400, -450, 0, 0, 255,255,255,255
   xt3d_DrawTextureRec sTex2, 0, 0, 400, -450, 400, 0, 255,255,255,255
   xt3d_DrawRectangle 398, 0, 4, 450, 200,200,200,255   -- LIGHTGRAY
end xtExDraw

on xtExFree
   if sTarget1 > 0 then xt3d_UnloadRenderTexture sTarget1
   if sTarget2 > 0 then xt3d_UnloadRenderTexture sTarget2
   if sCam1 > 0 then xt3d_CameraFree sCam1
   if sCam2 > 0 then xt3d_CameraFree sCam2
   put 0 into sTarget1
   put 0 into sTarget2
   put 0 into sCam1
   put 0 into sCam2
end xtExFree
