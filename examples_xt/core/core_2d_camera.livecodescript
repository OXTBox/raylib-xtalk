script "core_2d_camera"
-- ===========================================================================================
-- core_2d_camera: our xTalk version of the raylib example "core_2d_camera" (core/core_2d_camera.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a 2D camera (BeginMode2D) following a player past a row of random buildings, with zoom and rotation.
-- Keys: Right / Left move the player; A / S rotate; mouse wheel zooms; R resets zoom and rotation.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
--
-- Original example: raylib [core] example "core_2d_camera"
--   Copyright (c) 2016-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to Ramon Santamaria and the raylib
--   contributors: raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core 2d camera - Esc in the raylib window ends it"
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

constant kMaxBuildings = 100
constant kScreenW = 800
constant kScreenH = 450
constant kKeyRight = 262
constant kKeyLeft = 263
constant kKeyA = 65
constant kKeyS = 83
constant kKeyR = 82

local sCamera, sPlayerX, sPlayerY, sRotation, sZoom
local sBuildingA, sColorA   -- [i] = "x,y,width,height" and "r,g,b,a"

on xtExSetup
   local i, tSpacing, tW, tH
   xt3d_InitWindow kScreenW, kScreenH, "raylib [core] example - 2d camera (xTalk)"
   xt3d_ClearWindowState 128
   put 400 into sPlayerX
   put 280 into sPlayerY
   put 0 into tSpacing
   repeat with i = 1 to kMaxBuildings
      put xt3d_GetRandomValue(50, 200) into tW
      put xt3d_GetRandomValue(100, 800) into tH
      put (-6000 + tSpacing) & "," & (kScreenH - 130 - tH) & "," & tW & "," & tH into sBuildingA[i]
      add tW to tSpacing
      put xt3d_GetRandomValue(200, 240) & "," & xt3d_GetRandomValue(200, 240) & "," & \
            xt3d_GetRandomValue(200, 250) & ",255" into sColorA[i]
   end repeat
   put 0 into sRotation
   put 1 into sZoom
   put xt3d_Camera2DCreate(xt3d_GetRenderWidth() / 2, xt3d_GetRenderHeight() / 2, \
         sPlayerX + 20, sPlayerY + 20, sRotation, sZoom) into sCamera
end xtExSetup

on xtExUpdate
   if xt3d_IsKeyDown(kKeyRight) then
      add 2 to sPlayerX
   else if xt3d_IsKeyDown(kKeyLeft) then
      subtract 2 from sPlayerX
   end if

   if xt3d_IsKeyDown(kKeyA) then
      subtract 1 from sRotation
   else if xt3d_IsKeyDown(kKeyS) then
      add 1 to sRotation
   end if
   put max(-40, min(40, sRotation)) into sRotation   -- limit rotation to -40..40 degrees

   -- log scaling gives an even zoom speed
   put exp(ln(sZoom) + xt3d_GetMouseWheelMove() * 0.1) into sZoom
   put max(0.1, min(3, sZoom)) into sZoom

   if xt3d_IsKeyPressed(kKeyR) then
      put 1 into sZoom
      put 0 into sRotation
   end if

   -- the camera target follows the player
   xt3d_Camera2DSet sCamera, xt3d_GetRenderWidth() / 2, xt3d_GetRenderHeight() / 2, \
         sPlayerX + 20, sPlayerY + 20, sRotation, sZoom
end xtExUpdate

on xtExDraw
   local i, tB, tC, tTX, tTY, tFade
   put sPlayerX + 20 into tTX
   put sPlayerY + 20 into tTY
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE

   xt3d_BeginMode2D sCamera
   xt3d_DrawRectangle -6000, 320, 13000, 8000, 80,80,80,255   -- DARKGRAY
   repeat with i = 1 to kMaxBuildings
      put sBuildingA[i] into tB
      put sColorA[i] into tC
      xt3d_DrawRectangleRec item 1 of tB, item 2 of tB, item 3 of tB, item 4 of tB, \
            item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC
   end repeat
   xt3d_DrawRectangleRec sPlayerX, sPlayerY, 40, 40, 230,41,55,255   -- RED
   xt3d_DrawLine trunc(tTX), -kScreenH * 10, trunc(tTX), kScreenH * 10, 0,228,48,255   -- GREEN
   xt3d_DrawLine -kScreenW * 10, trunc(tTY), kScreenW * 10, trunc(tTY), 0,228,48,255
   xt3d_EndMode2D

   xt3d_DrawText "SCREEN AREA", 640, 10, 20, 230,41,55,255   -- RED
   xt3d_DrawRectangle 0, 0, kScreenW, 5, 230,41,55,255
   xt3d_DrawRectangle 0, 5, 5, kScreenH - 10, 230,41,55,255
   xt3d_DrawRectangle kScreenW - 5, 5, 5, kScreenH - 10, 230,41,55,255
   xt3d_DrawRectangle 0, kScreenH - 5, kScreenW, 5, 230,41,55,255

   put xt3d_Fade(102,191,255,255, 0.5) into tFade   -- SKYBLUE at half strength
   xt3d_DrawRectangle 10, 10, 250, 113, item 1 of tFade, item 2 of tFade, item 3 of tFade, item 4 of tFade
   xt3d_DrawRectangleLines 10, 10, 250, 113, 0,121,241,255   -- BLUE
   xt3d_DrawText "Free 2D camera controls:", 20, 20, 10, 0,0,0,255   -- BLACK
   xt3d_DrawText "- Right/Left to move player", 40, 40, 10, 80,80,80,255   -- DARKGRAY
   xt3d_DrawText "- Mouse Wheel to Zoom in-out", 40, 60, 10, 80,80,80,255
   xt3d_DrawText "- A / S to Rotate", 40, 80, 10, 80,80,80,255
   xt3d_DrawText "- R to reset Zoom and Rotation", 40, 100, 10, 80,80,80,255
end xtExDraw

on xtExFree
   xt3d_Camera2DFree sCamera
end xtExFree
