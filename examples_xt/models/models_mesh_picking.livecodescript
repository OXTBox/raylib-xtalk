script "models_mesh_picking"
-- ===========================================================================================
-- models_mesh_picking: our xTalk version of the raylib example "models_mesh_picking" (models/models_mesh_picking.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a ray from the mouse tested against the ground, a triangle, a sphere, a turret's box and then its mesh: the nearest hit gets a cube and its normal.
-- Keys: mouse points; right click toggles the first-person camera (mouse look, WASD).
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py models_mesh_picking
--
-- Original example: raylib [models] example "models_mesh_picking"
--   Copyright (c) 2017-2025 Joel Davis (@joeld42) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib models mesh picking - Esc in the raylib window ends it"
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

constant kFirstPerson = 3

local sCamera, sTower, sTex, sBox, sTA, sTB, sTC, sSP, sR, sRay, sHit, sHitName, sCursor, sBoxHit, sBary, sTriHit

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [models] example - mesh picking (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(20, 20, 20, 0, 8, 0, 0, 1.6, 0, 45, 0) into sCamera
   put xt3d_LoadModel(xtExResource("models/obj/turret.obj")) into sTower   -- (c) Alberto Cano
   put xt3d_LoadTexture(xtExResource("models/obj/turret_diffuse.png")) into sTex
   xt3d_ModelSetMaterialTexture sTower, 0, 0, sTex   -- MATERIAL_MAP_DIFFUSE
   put xt3d_GetMeshBoundingBox(xt3d_ModelGetMesh(sTower, 0)) into sBox   -- min x,y,z, max x,y,z
   put "-25,0.5,0" into sTA
   put "-4,2.5,1" into sTB
   put "-8,6.5,0" into sTC
   put "-30,5,5" into sSP
   put 4 into sR
   put "0,0,0" into sBary
end xtExSetup

on xtExUpdate
   local tR, tHit, m, tMesh, tMeshHit, tT
   if xt3d_IsCursorHidden() then xt3d_UpdateCamera sCamera, kFirstPerson
   if xt3d_IsMouseButtonPressed(1) then   -- MOUSE_BUTTON_RIGHT
      if xt3d_IsCursorHidden() then
         xt3d_EnableCursor
      else
         xt3d_DisableCursor
      end if
   end if
   put "0," & 1e30 into sHit   -- hit,distance,px,py,pz,nx,ny,nz
   put "None" into sHitName
   put "255,255,255,255" into sCursor   -- WHITE
   put xt3d_GetScreenToWorldRay(xt3d_GetMouseX(), xt3d_GetMouseY(), sCamera) into sRay
   put item 1 to 6 of sRay into tR
   -- the ground
   put xt3d_GetRayCollisionQuad(item 1 of tR, item 2 of tR, item 3 of tR, item 4 of tR, item 5 of tR, item 6 of tR, \
         -50,0,-50, -50,0,50, 50,0,50, 50,0,-50) into tHit
   if xtExNearer(tHit) then xtExTake tHit, "Ground", "0,228,48,255"   -- GREEN
   -- the triangle
   put xt3d_GetRayCollisionTriangle(item 1 of tR, item 2 of tR, item 3 of tR, item 4 of tR, item 5 of tR, item 6 of tR, \
         item 1 of sTA, item 2 of sTA, item 3 of sTA, item 1 of sTB, item 2 of sTB, item 3 of sTB, \
         item 1 of sTC, item 2 of sTC, item 3 of sTC) into tHit
   put (item 1 of tHit is 1) into sTriHit
   if xtExNearer(tHit) then
      xtExTake tHit, "Triangle", "200,122,255,255"   -- PURPLE
      put xtExBarycenter(item 3 to 5 of sHit, sTA, sTB, sTC) into sBary
   end if
   -- the sphere
   put xt3d_GetRayCollisionSphere(item 1 of tR, item 2 of tR, item 3 of tR, item 4 of tR, item 5 of tR, item 6 of tR, \
         item 1 of sSP, item 2 of sSP, item 3 of sSP, sR) into tHit
   if xtExNearer(tHit) then xtExTake tHit, "Sphere", "255,161,0,255"   -- ORANGE
   -- the tower: its box first, then its meshes
   put xt3d_GetRayCollisionBox(item 1 of tR, item 2 of tR, item 3 of tR, item 4 of tR, item 5 of tR, item 6 of tR, \
         item 1 of sBox, item 2 of sBox, item 3 of sBox, item 4 of sBox, item 5 of sBox, item 6 of sBox) into tHit
   put (item 1 of tHit is 1) into sBoxHit
   if xtExNearer(tHit) then
      xtExTake tHit, "Box", "255,161,0,255"
      put xt3d_ModelGetTransform(sTower) into tT
      put "0" into tMeshHit
      repeat with m = 0 to item 1 of xt3d_ModelInfo(sTower) - 1   -- meshCount,materialCount,boneCount
         put xt3d_ModelGetMesh(sTower, m) into tMesh
         put xt3d_GetRayCollisionMesh(item 1 of tR, item 2 of tR, item 3 of tR, item 4 of tR, item 5 of tR, item 6 of tR, tMesh, \
               item 1 of tT, item 2 of tT, item 3 of tT, item 4 of tT, item 5 of tT, item 6 of tT, item 7 of tT, item 8 of tT, \
               item 9 of tT, item 10 of tT, item 11 of tT, item 12 of tT, item 13 of tT, item 14 of tT, item 15 of tT, item 16 of tT) into tMeshHit
         if item 1 of tMeshHit is 1 then exit repeat
      end repeat
      if item 1 of tMeshHit is 1 then xtExTake tMeshHit, "Mesh", "255,161,0,255"
   end if
end xtExUpdate

function xtExNearer pHit
   return item 1 of pHit is 1 and item 2 of pHit < item 2 of sHit
end xtExNearer

command xtExTake pHit, pName, pColour
   put pHit into sHit
   put pName into sHitName
   put pColour into sCursor
end xtExTake

-- raymath's Vector3Barycenter
function xtExBarycenter p, a, b, c
   local v0, v1, v2, d00, d01, d11, d20, d21, tDenom, ty, tz
   put xtExSub(b, a) into v0
   put xtExSub(c, a) into v1
   put xtExSub(p, a) into v2
   put xtExDot(v0, v0) into d00
   put xtExDot(v0, v1) into d01
   put xtExDot(v1, v1) into d11
   put xtExDot(v2, v0) into d20
   put xtExDot(v2, v1) into d21
   put d00 * d11 - d01 * d01 into tDenom
   put (d11 * d20 - d01 * d21) / tDenom into ty
   put (d00 * d21 - d01 * d20) / tDenom into tz
   return (1 - (tz + ty)), ty, tz
end xtExBarycenter

function xtExSub pA, pB
   return (item 1 of pA - item 1 of pB), (item 2 of pA - item 2 of pB), (item 3 of pA - item 3 of pB)
end xtExSub

function xtExDot pA, pB
   return item 1 of pA * item 1 of pB + item 2 of pA * item 2 of pB + item 3 of pA * item 3 of pB
end xtExDot

on xtExDraw
   local tP, tN
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xt3d_DrawModel sTower, 0, 0, 0, 1, 255,255,255,255
   xtExLine sTA, sTB
   xtExLine sTB, sTC
   xtExLine sTC, sTA
   xt3d_DrawSphereWires item 1 of sSP, item 2 of sSP, item 3 of sSP, sR, 8, 8, 200,122,255,255   -- PURPLE
   if sBoxHit then xt3d_DrawBoundingBox item 1 of sBox, item 2 of sBox, item 3 of sBox, item 4 of sBox, item 5 of sBox, item 6 of sBox, 0,158,47,255   -- LIME
   if item 1 of sHit is 1 then
      put item 3 to 5 of sHit into tP
      put item 6 to 8 of sHit into tN
      xt3d_DrawCube item 1 of tP, item 2 of tP, item 3 of tP, 0.3, 0.3, 0.3, item 1 of sCursor, item 2 of sCursor, item 3 of sCursor, item 4 of sCursor
      xt3d_DrawCubeWires item 1 of tP, item 2 of tP, item 3 of tP, 0.3, 0.3, 0.3, 230,41,55,255   -- RED
      xt3d_DrawLine3D item 1 of tP, item 2 of tP, item 3 of tP, item 1 of tP + item 1 of tN, item 2 of tP + item 2 of tN, item 3 of tP + item 3 of tN, 230,41,55,255
   end if
   xt3d_DrawRay item 1 of sRay, item 2 of sRay, item 3 of sRay, item 4 of sRay, item 5 of sRay, item 6 of sRay, 190,33,55,255   -- MAROON
   xt3d_DrawGrid 10, 10
   xt3d_EndMode3D
   xt3d_DrawText "Hit Object: " & sHitName, 10, 50, 10, 0,0,0,255
   if item 1 of sHit is 1 then
      xt3d_DrawText format("Distance: %3.2f", item 2 of sHit), 10, 70, 10, 0,0,0,255
      xt3d_DrawText format("Hit Pos: %3.2f %3.2f %3.2f", item 3 of sHit, item 4 of sHit, item 5 of sHit), 10, 85, 10, 0,0,0,255
      xt3d_DrawText format("Hit Norm: %3.2f %3.2f %3.2f", item 6 of sHit, item 7 of sHit, item 8 of sHit), 10, 100, 10, 0,0,0,255
      if sTriHit and sHitName is "Triangle" then
         xt3d_DrawText format("Barycenter: %3.2f %3.2f %3.2f", item 1 of sBary, item 2 of sBary, item 3 of sBary), 10, 115, 10, 0,0,0,255
      end if
   end if
   xt3d_DrawText "Right click mouse to toggle camera controls", 10, 430, 10, 130,130,130,255   -- GRAY
   xt3d_DrawText "(c) Turret 3D model by Alberto Cano", 800 - 200, 450 - 20, 10, 130,130,130,255
   xt3d_DrawFPS 10, 10
end xtExDraw

command xtExLine pA, pB
   xt3d_DrawLine3D item 1 of pA, item 2 of pA, item 3 of pA, item 1 of pB, item 2 of pB, item 3 of pB, 200,122,255,255   -- PURPLE
end xtExLine

on xtExFree
   xt3d_EnableCursor
   if sTower > 0 then xt3d_UnloadModel sTower
   if sTex > 0 then xt3d_UnloadTexture sTex
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sTower
   put 0 into sTex
   put 0 into sCamera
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
