script "core_3d_picking"
-- ===========================================================================================
-- core_3d_picking: our xTalk version of the raylib example "core_3d_picking" (core/core_3d_picking.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: mouse picking in 3D: a ray from the pointer into the scene, tested against a box (GetScreenToWorldRay + GetRayCollisionBox).
-- Keys: left click the box to select it (click again to let go); right click turns first-person camera control on and off (mouse look + W A S D).
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
--
-- Original example: raylib [core] example "core_3d_picking"
--   Copyright (c) 2015-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to Ramon Santamaria and the raylib
--   contributors: raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core 3d picking - Esc in the raylib window ends it"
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

constant kCameraFirstPerson = 3

local sCamera, sRay, bHit   -- sRay = "px,py,pz,dx,dy,dz"

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [core] example - 3d picking (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(10,10,10, 0,0,0, 0,1,0, 45, 0) into sCamera
   put "0,0,0,0,0,0" into sRay
   put false into bHit
end xtExSetup

on xtExUpdate
   local tMouse, tHitInfo
   if xt3d_IsCursorHidden() then xt3d_UpdateCamera sCamera, kCameraFirstPerson

   -- right button: camera control on / off
   if xt3d_IsMouseButtonPressed(1) then
      if xt3d_IsCursorHidden() then
         xt3d_EnableCursor
      else
         xt3d_DisableCursor
      end if
   end if

   -- left button: pick (the cube is 2 x 2 x 2 at 0,1,0, so its box runs -1,0,-1 to 1,2,1)
   if xt3d_IsMouseButtonPressed(0) then
      if not bHit then
         put xt3d_GetMousePosition() into tMouse
         put xt3d_GetScreenToWorldRay(item 1 of tMouse, item 2 of tMouse, sCamera) into sRay
         put xt3d_GetRayCollisionBox(item 1 of sRay, item 2 of sRay, item 3 of sRay, \
               item 4 of sRay, item 5 of sRay, item 6 of sRay, -1,0,-1, 1,2,1) into tHitInfo
         put (item 1 of tHitInfo is 1) into bHit   -- hit,distance,px,py,pz,nx,ny,nz
      else
         put false into bHit
      end if
   end if
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   if bHit then
      xt3d_DrawCube 0,1,0, 2,2,2, 230,41,55,255              -- RED
      xt3d_DrawCubeWires 0,1,0, 2,2,2, 190,33,55,255         -- MAROON
      xt3d_DrawCubeWires 0,1,0, 2.2,2.2,2.2, 0,228,48,255    -- GREEN
   else
      xt3d_DrawCube 0,1,0, 2,2,2, 130,130,130,255            -- GRAY
      xt3d_DrawCubeWires 0,1,0, 2,2,2, 80,80,80,255          -- DARKGRAY
   end if
   xt3d_DrawRay item 1 of sRay, item 2 of sRay, item 3 of sRay, \
         item 4 of sRay, item 5 of sRay, item 6 of sRay, 190,33,55,255   -- MAROON
   xt3d_DrawGrid 10, 1
   xt3d_EndMode3D

   xt3d_DrawText "Try clicking on the box with your mouse!", 240, 10, 20, 80,80,80,255   -- DARKGRAY
   if bHit then
      xt3d_DrawText "BOX SELECTED", (800 - xt3d_MeasureText("BOX SELECTED", 30)) div 2, trunc(450 * 0.1), 30, 0,228,48,255
   end if
   xt3d_DrawText "Right click mouse to toggle camera controls", 10, 430, 10, 130,130,130,255   -- GRAY
   xt3d_DrawFPS 10, 10
end xtExDraw

on xtExFree
   xt3d_EnableCursor
   xt3d_CameraFree sCamera
end xtExFree
