script "models_box_collisions"
-- ===========================================================================================
-- models_box_collisions: our xTalk version of the raylib example "models_box_collisions" (models/models_box_collisions.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a player box that turns red when it touches the grey box or the grey sphere.
-- Keys: arrow keys move the player.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py models_box_collisions
--
-- Original example: raylib [models] example "models_box_collisions"
--   Copyright (c) 2015-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib models box collisions - Esc in the raylib window ends it"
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

constant kKeyRight = 262
constant kKeyLeft = 263
constant kKeyDown = 264
constant kKeyUp = 265

local sCamera, sPX, sPY, sPZ, sHit   -- the player is 1 x 2 x 1

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [models] example - box collisions (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(0, 10, 10, 0, 0, 0, 0, 1, 0, 45, 0) into sCamera
   put 0 into sPX
   put 1 into sPY
   put 2 into sPZ
end xtExSetup

on xtExUpdate
   if xt3d_IsKeyDown(kKeyRight) then
      add 0.2 to sPX
   else if xt3d_IsKeyDown(kKeyLeft) then
      subtract 0.2 from sPX
   else if xt3d_IsKeyDown(kKeyDown) then
      add 0.2 to sPZ
   else if xt3d_IsKeyDown(kKeyUp) then
      subtract 0.2 from sPZ
   end if
   -- the player's box: min corner, max corner; the enemy box is 2 x 2 x 2 at -4,1,0; the sphere r 1.5 at 4,0,0
   put xt3d_CheckCollisionBoxes(sPX - 0.5, sPY - 1, sPZ - 0.5, sPX + 0.5, sPY + 1, sPZ + 0.5, \
         -5, 0, -1, -3, 2, 1) into sHit
   if xt3d_CheckCollisionBoxSphere(sPX - 0.5, sPY - 1, sPZ - 0.5, sPX + 0.5, sPY + 1, sPZ + 0.5, 4, 0, 0, 1.5) then
      put true into sHit
   end if
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xt3d_DrawCube -4, 1, 0, 2, 2, 2, 130,130,130,255   -- GRAY
   xt3d_DrawCubeWires -4, 1, 0, 2, 2, 2, 80,80,80,255   -- DARKGRAY
   xt3d_DrawSphere 4, 0, 0, 1.5, 130,130,130,255
   xt3d_DrawSphereWires 4, 0, 0, 1.5, 16, 16, 80,80,80,255
   if sHit then
      xt3d_DrawCubeV sPX, sPY, sPZ, 1, 2, 1, 230,41,55,255   -- RED
   else
      xt3d_DrawCubeV sPX, sPY, sPZ, 1, 2, 1, 0,228,48,255   -- GREEN
   end if
   xt3d_DrawGrid 10, 1
   xt3d_EndMode3D
   xt3d_DrawText "Move player with arrow keys to collide", 220, 40, 20, 130,130,130,255   -- GRAY
   xt3d_DrawFPS 10, 10
end xtExDraw

on xtExFree
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sCamera
end xtExFree
