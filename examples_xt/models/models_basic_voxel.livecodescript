script "models_basic_voxel"
-- ===========================================================================================
-- models_basic_voxel: our xTalk version of the raylib example "models_basic_voxel" (models/models_basic_voxel.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: an 8 x 8 x 8 block of voxels (cubes); click one to take it away, first-person camera.
-- Keys: mouse looks, W A S D moves, left click removes the voxel under the red dot.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py models_basic_voxel
--
-- Original example: raylib [models] example "models_basic_voxel"
--   Copyright (c) 2025 Tim Little (@timlittle), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib models basic voxel - Esc in the raylib window ends it"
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

constant kWorld = 8
constant kLeft = 0   -- MOUSE_BUTTON_LEFT
constant kFirstPerson = 3   -- CAMERA_FIRST_PERSON

local sCamera, sModel, sVoxA   -- sVoxA["x,y,z"] = true while that voxel is there

on xtExSetup
   local x, y, z
   xt3d_InitWindow 800, 450, "raylib [models] example - basic voxel (xTalk)"
   xt3d_ClearWindowState 128
   xt3d_DisableCursor   -- the pointer is held by the window, for mouse look
   put xt3d_CameraCreate(-2, 0, -2, 0, 0, 0, 0, 1, 0, 45, 0) into sCamera
   put xt3d_LoadModelFromMesh(xt3d_GenMeshCube(1, 1, 1)) into sModel   -- the model owns the mesh
   xt3d_ModelSetMaterialColor sModel, 0, 0, 211,176,131,255   -- material 0, MATERIAL_MAP_DIFFUSE = BEIGE (the
   -- tint in DrawModel multiplies it again: beige x beige, as the C draws it)
   repeat with x = 0 to kWorld - 1
      repeat with y = 0 to kWorld - 1
         repeat with z = 0 to kWorld - 1
            put true into sVoxA[x, y, z]
         end repeat
      end repeat
   end repeat
end xtExSetup

on xtExUpdate
   local tRay, tHit, tBest, tBestKey, tKey, x, y, z
   xt3d_UpdateCamera sCamera, kFirstPerson
   if not xt3d_IsMouseButtonPressed(kLeft) then exit xtExUpdate
   -- a ray from the middle of the screen; the nearest voxel it hits goes
   put xt3d_GetScreenToWorldRay(xt3d_GetScreenWidth() / 2, xt3d_GetScreenHeight() / 2, sCamera) into tRay
   put 99999 into tBest
   repeat for each key tKey in sVoxA
      put item 1 of tKey into x
      put item 2 of tKey into y
      put item 3 of tKey into z
      put xt3d_GetRayCollisionBox(item 1 of tRay, item 2 of tRay, item 3 of tRay, \
            item 4 of tRay, item 5 of tRay, item 6 of tRay, \
            x - 0.5, y - 0.5, z - 0.5, x + 0.5, y + 0.5, z + 0.5) into tHit   -- hit,distance,px,py,pz,nx,ny,nz
      if (item 1 of tHit is 1 or item 1 of tHit is true) and item 2 of tHit < tBest then
         put item 2 of tHit into tBest
         put tKey into tBestKey
      end if
   end repeat
   if tBestKey is not empty then delete variable sVoxA[tBestKey]
end xtExUpdate

on xtExDraw
   local tKey
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xt3d_DrawGrid 10, 1
   repeat for each key tKey in sVoxA
      xt3d_DrawModel sModel, item 1 of tKey, item 2 of tKey, item 3 of tKey, 1, 211,176,131,255   -- BEIGE
      xt3d_DrawCubeWires item 1 of tKey, item 2 of tKey, item 3 of tKey, 1, 1, 1, 0,0,0,255   -- BLACK
   end repeat
   xt3d_EndMode3D
   xt3d_DrawCircle xt3d_GetScreenWidth() div 2, xt3d_GetScreenHeight() div 2, 4, 230,41,55,255   -- RED
   xt3d_DrawText "Left-click a voxel to remove it!", 10, 10, 20, 80,80,80,255   -- DARKGRAY
   xt3d_DrawText "WASD to move, mouse to look around", 10, 35, 10, 130,130,130,255   -- GRAY
end xtExDraw

on xtExFree
   xt3d_EnableCursor
   if sModel > 0 then xt3d_UnloadModel sModel
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sModel
   put 0 into sCamera
end xtExFree
