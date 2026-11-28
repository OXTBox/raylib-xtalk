script "core_3d_camera_free"
-- ===========================================================================================
-- core_3d_camera_free: our xTalk version of the raylib example "core_3d_camera_free" (core/core_3d_camera_free.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: raylib's built-in free camera (UpdateCamera with CAMERA_FREE): fly around a cube with mouse and keys.
-- Keys: mouse looks around (the pointer is captured: Esc gives it back); W A S D move; mouse wheel zooms; Z looks back at 0,0,0.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
--
-- Original example: raylib [core] example "core_3d_camera_free"
--   Copyright (c) 2015-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to Ramon Santamaria and the raylib
--   contributors: raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core 3d camera free - Esc in the raylib window ends it"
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

constant kKeyZ = 90
constant kCameraFree = 1

local sCamera

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [core] example - 3d camera free (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(10,10,10, 0,0,0, 0,1,0, 45, 0) into sCamera
   xt3d_DisableCursor   -- the pointer is held by the window, for mouse look
end xtExSetup

on xtExUpdate
   local tCam
   xt3d_UpdateCamera sCamera, kCameraFree
   if xt3d_IsKeyPressed(kKeyZ) then
      -- camera.target = 0,0,0: read every field, put back with a new target
      put xt3d_CameraGet(sCamera) into tCam   -- px,py,pz,tx,ty,tz,ux,uy,uz,fovy,projection
      xt3d_CameraSet sCamera, item 1 of tCam, item 2 of tCam, item 3 of tCam, 0,0,0, \
            item 7 of tCam, item 8 of tCam, item 9 of tCam, item 10 of tCam, item 11 of tCam
   end if
end xtExUpdate

on xtExDraw
   local tFade
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xt3d_DrawCube 0,0,0, 2,2,2, 230,41,55,255        -- RED
   xt3d_DrawCubeWires 0,0,0, 2,2,2, 190,33,55,255   -- MAROON
   xt3d_DrawGrid 10, 1
   xt3d_EndMode3D

   put xt3d_Fade(102,191,255,255, 0.5) into tFade   -- SKYBLUE at half strength: "r,g,b,a"
   xt3d_DrawRectangle 10, 10, 320, 93, item 1 of tFade, item 2 of tFade, item 3 of tFade, item 4 of tFade
   xt3d_DrawRectangleLines 10, 10, 320, 93, 0,121,241,255   -- BLUE
   xt3d_DrawText "Free camera default controls:", 20, 20, 10, 0,0,0,255   -- BLACK
   xt3d_DrawText "- Mouse Wheel to Zoom in-out", 40, 40, 10, 80,80,80,255   -- DARKGRAY
   xt3d_DrawText "- Mouse Wheel Pressed to Pan", 40, 60, 10, 80,80,80,255
   xt3d_DrawText "- Z to zoom to (0, 0, 0)", 40, 80, 10, 80,80,80,255
end xtExDraw

on xtExFree
   xt3d_EnableCursor
   xt3d_CameraFree sCamera
end xtExFree
