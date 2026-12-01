script "models_point_rendering"
-- ===========================================================================================
-- models_point_rendering: our xTalk version of the raylib example "models_point_rendering" (models/models_point_rendering.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a ball-shaped cloud of coloured points (a mesh of points and colours, no triangles) drawn in one go in point mode, or one DrawPoint3D call a point; the camera circles a yellow unit sphere.
-- Keys: Up: ten times the points (up to 100,000; raylib: 10 million); Down: a tenth (down to 1000); Space: swap the two ways of drawing.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py models_point_rendering
--
-- Original example: raylib [models] example "models_point_rendering"
--   Copyright (c) 2024-2025 Reese Gallagher (@satchelfrost), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib models point rendering - Esc in the raylib window ends it"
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

constant kOrbital = 2
constant kMaxPoints = 100000   -- raylib's C goes to 10 million: the cloud is made in script here (see the README)
constant kMinPoints = 1000

local sCamera, sModel, sPoints, sNumPoints, sUseModelPoints

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [models] example - point rendering (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(3, 3, 3, 0, 0, 0, 0, 1, 0, 45, 0) into sCamera
   put true into sUseModelPoints
   put 1000 into sNumPoints
   put xt3d_LoadModelFromMesh(xtExMeshPoints(sNumPoints)) into sModel
end xtExSetup

-- raylib's GenMeshPoints: a spherical point cloud, a colour a point by its distance (ColorFromHSV(r*360, 1, 1));
-- the points are also kept here, one line a point (x,y,z,r,g,b,a), for the DrawPoint3D way
function xtExMeshPoints pCount
   local tV, tC, i, tTheta, tPhi, tR, tX, tY, tZ, tCol
   put empty into sPoints
   repeat with i = 1 to pCount
      put pi * xtExRand() into tTheta
      put 2 * pi * xtExRand() into tPhi
      put 10 * xtExRand() into tR
      put tR * sin(tTheta) * cos(tPhi) into tX
      put tR * sin(tTheta) * sin(tPhi) into tY
      put tR * cos(tTheta) into tZ
      put xtExHSV(tR * 360) into tCol
      put tX, tY, tZ, "" after tV
      put tCol, "" after tC
      put tX, tY, tZ, tCol & return after sPoints
   end repeat
   delete the last char of tV
   delete the last char of tC
   delete the last char of sPoints
   -- raylib: fill mesh.vertices and mesh.colors, then UploadMesh
   return xt3d_MeshFromArrays(tV, "", "", tC, "")
end xtExMeshPoints

-- rand()/RAND_MAX: 0 to 1
function xtExRand
   return (random(1000001) - 1) / 1000000
end xtExRand

-- raylib's ColorFromHSV(pHue, 1, 1) worked out here: a bridge call a point would be 100,000 calls
function xtExHSV pHue
   return xtExHSVChannel(5, pHue), xtExHSVChannel(3, pHue), xtExHSVChannel(1, pHue), 255
end xtExHSV

function xtExHSVChannel pBase, pHue
   local k
   put pBase + pHue / 60 into k
   put k - 6 * trunc(k / 6) into k   -- fmodf(k, 6)
   put min(k, 4 - k, 1) into k
   put max(k, 0) into k
   return trunc((1 - k) * 255)
end xtExHSVChannel

on xtExUpdate
   local tChanged
   put false into tChanged
   xt3d_UpdateCamera sCamera, kOrbital
   if xt3d_IsKeyPressed(32) then put not sUseModelPoints into sUseModelPoints   -- KEY_SPACE
   if xt3d_IsKeyPressed(265) then   -- KEY_UP
      put min(sNumPoints * 10, kMaxPoints) into sNumPoints
      put true into tChanged
   end if
   if xt3d_IsKeyPressed(264) then   -- KEY_DOWN
      put max(sNumPoints div 10, kMinPoints) into sNumPoints
      put true into tChanged
   end if
   -- upload a different point cloud size
   if tChanged then
      xt3d_UnloadModel sModel
      put xt3d_LoadModelFromMesh(xtExMeshPoints(sNumPoints)) into sModel
   end if
end xtExUpdate

on xtExDraw
   local tP
   xt3d_ClearBackground 0,0,0,255   -- BLACK
   xt3d_BeginMode3D sCamera
   if sUseModelPoints then
      -- the new way: the points went up to the GPU once (DrawModelPoints)
      xt3d_rlEnablePointMode
      xt3d_rlDisableBackfaceCulling
      xt3d_DrawModel sModel, 0, 0, 0, 1, 255,255,255,255
      xt3d_rlEnableBackfaceCulling
      xt3d_rlDisablePointMode
   else
      -- the old way: every point drawn again each frame
      repeat for each line tP in sPoints
         xt3d_DrawPoint3D item 1 of tP, item 2 of tP, item 3 of tP, item 4 of tP, item 5 of tP, item 6 of tP, item 7 of tP
      end repeat
   end if
   -- a unit sphere for reference
   xt3d_DrawSphereWires 0, 0, 0, 1, 10, 10, 253,249,0,255   -- YELLOW
   xt3d_EndMode3D
   xt3d_DrawText "Point Count: " & sNumPoints, 10, 450 - 50, 40, 255,255,255,255
   xt3d_DrawText "UP - Increase points", 10, 40, 20, 255,255,255,255
   xt3d_DrawText "DOWN - Decrease points", 10, 70, 20, 255,255,255,255
   xt3d_DrawText "SPACE - Drawing function", 10, 100, 20, 255,255,255,255
   if sUseModelPoints then
      xt3d_DrawText "Using: DrawModelPoints()", 10, 130, 20, 0,228,48,255   -- GREEN
   else
      xt3d_DrawText "Using: DrawPoint3D()", 10, 130, 20, 230,41,55,255   -- RED
   end if
   xt3d_DrawFPS 10, 10
end xtExDraw

on xtExFree
   if sModel > 0 then xt3d_UnloadModel sModel
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sModel
   put 0 into sCamera
   put empty into sPoints
end xtExFree
