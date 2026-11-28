script "models_orthographic_projection"
-- ===========================================================================================
-- models_orthographic_projection: our xTalk version of the raylib example "models_orthographic_projection" (models/models_orthographic_projection.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: the same 3D shapes seen with a perspective camera and with an orthographic (flat) one.
-- Keys: Space switches the camera between perspective and orthographic.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py models_orthographic_projection
--
-- Original example: raylib [models] example "models_orthographic_projection"
--   Copyright (c) 2018-2025 Max Danielsson (@autious) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib models orthographic projection - Esc in the raylib window ends it"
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

constant kKeySpace = 32
constant kFovyPerspective = 45
constant kWidthOrtho = 10

local sCamera, sOrtho

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [models] example - orthographic projection (xTalk)"
   xt3d_ClearWindowState 128
   put false into sOrtho
   put xt3d_CameraCreate(0, 10, 10, 0, 0, 0, 0, 1, 0, kFovyPerspective, 0) into sCamera   -- 0 = CAMERA_PERSPECTIVE
end xtExSetup

on xtExUpdate
   if xt3d_IsKeyPressed(kKeySpace) then
      put not sOrtho into sOrtho
      if sOrtho then
         xt3d_CameraSet sCamera, 0, 10, 10, 0, 0, 0, 0, 1, 0, kWidthOrtho, 1   -- 1 = CAMERA_ORTHOGRAPHIC
      else
         xt3d_CameraSet sCamera, 0, 10, 10, 0, 0, 0, 0, 1, 0, kFovyPerspective, 0
      end if
   end if
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xt3d_DrawCube -4, 0, 2, 2, 5, 2, 230,41,55,255   -- RED
   xt3d_DrawCubeWires -4, 0, 2, 2, 5, 2, 255,203,0,255   -- GOLD
   xt3d_DrawCubeWires -4, 0, -2, 3, 6, 2, 190,33,55,255   -- MAROON
   xt3d_DrawSphere -1, 0, -2, 1, 0,228,48,255   -- GREEN
   xt3d_DrawSphereWires 1, 0, 2, 2, 16, 16, 0,158,47,255   -- LIME
   xt3d_DrawCylinder 4, 0, -2, 1, 2, 3, 4, 102,191,255,255   -- SKYBLUE
   xt3d_DrawCylinderWires 4, 0, -2, 1, 2, 3, 4, 0,82,172,255   -- DARKBLUE
   xt3d_DrawCylinderWires 4.5, -1, 2, 1, 1, 2, 6, 127,106,79,255   -- BROWN
   xt3d_DrawCylinder 1, 0, -4, 0, 1.5, 3, 8, 255,203,0,255   -- GOLD
   xt3d_DrawCylinderWires 1, 0, -4, 0, 1.5, 3, 8, 255,109,194,255   -- PINK
   xt3d_DrawGrid 10, 1
   xt3d_EndMode3D
   xt3d_DrawText "Press Spacebar to switch camera type", 10, xt3d_GetScreenHeight() - 30, 20, 80,80,80,255   -- DARKGRAY
   if sOrtho then
      xt3d_DrawText "ORTHOGRAPHIC", 10, 40, 20, 0,0,0,255   -- BLACK
   else
      xt3d_DrawText "PERSPECTIVE", 10, 40, 20, 0,0,0,255
   end if
   xt3d_DrawFPS 10, 10
end xtExDraw

on xtExFree
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sCamera
end xtExFree
