script "models_procedural_decals"
-- ===========================================================================================
-- models_procedural_decals: our xTalk version of the raylib example "models_procedural_decals" (models/models_procedural_decals.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: target decals stuck onto a checked torus where you click: the torus's triangles near the spot are cut out by a small box and made into a new mesh of their own (GenMeshDecal, in xTalk); a see-through green box shows where the next one goes.
-- Keys: left click on the torus: a decal; right drag: orbit the camera; Hide Model / Clear Decals buttons (raygui, drawn in xTalk).
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py models_procedural_decals
--
-- Original example: raylib [models] example "models_procedural_decals"
--   Copyright (c) 2025 PanicTitan (@PanicTitan), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib models procedural decals - Esc in the raylib window ends it"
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

constant kThirdPerson = 4
constant kMaxDecals = 256

local sCamera, sModel, sTexChecker, sCube, sTexDecal, sBox, sDecalSize, sShowModel, sDecals, sDecalCount
local sV, sIdx, sTriCount, sBaseInfo, sHit, sDecalInfo

on xtExSetup
   local tImage, tB, tMesh, tSize
   xt3d_SetConfigFlags 32   -- FLAG_MSAA_4X_HINT
   xt3d_InitWindow 800, 450, "raylib [models] example - procedural decals (xTalk)"
   xt3d_ClearWindowState 128
   -- the target: a torus with a checkerboard skin
   put xt3d_LoadModelFromMesh(xt3d_GenMeshTorus(0.8, 1.8, 32, 64)) into sModel
   put xt3d_GenImageChecked(512, 512, 32, 32, 200,200,200,255, 130,130,130,255) into tImage   -- LIGHTGRAY, GRAY
   put xt3d_LoadTextureFromImage(tImage) into sTexChecker
   xt3d_UnloadImage tImage
   xt3d_SetTextureFilter sTexChecker, 1   -- TEXTURE_FILTER_BILINEAR
   xt3d_ModelSetMaterialTexture sModel, 0, 0, sTexChecker
   put xt3d_ModelGetMesh(sModel, 0) into tMesh
   put xt3d_GetMeshBoundingBox(tMesh) into sBox
   put sBox into tB
   -- the mesh's arrays, read once (GenMeshDecal reads mesh.vertices / indices in place)
   put xt3d_MeshGetArray(tMesh, "vertices") into sV
   split sV by comma
   put xt3d_MeshGetArray(tMesh, "indices") into sIdx
   split sIdx by comma
   put xt3d_MeshInfo(tMesh) into sBaseInfo   -- vertexCount,triangleCount,indexed
   put item 2 of sBaseInfo into sTriCount
   put xt3d_CameraCreate(0, 2.5, 5, (item 1 of tB + item 4 of tB) / 2, (item 2 of tB + item 5 of tB) / 2, \
         (item 3 of tB + item 6 of tB) / 2, 0, 1, 0, 45, 0) into sCamera
   put min(abs(item 4 of tB - item 1 of tB), abs(item 5 of tB - item 2 of tB), abs(item 6 of tB - item 3 of tB)) into tSize
   put tSize * 0.35 into sDecalSize
   -- a see-through cube showing where the next decal lands
   put xt3d_LoadModelFromMesh(xt3d_GenMeshCube(sDecalSize, sDecalSize, sDecalSize)) into sCube
   xt3d_ModelSetMaterialColor sCube, 0, 0, 0,158,47,255   -- LIME
   -- the decal picture: a target, drawn here (no file)
   put xt3d_GenImageColor(128, 128, 0,0,0,0) into tImage   -- BLANK
   xt3d_ImageDrawCircle tImage, 64, 64, 60, 230,41,55,255   -- RED
   xt3d_ImageDrawCircle tImage, 64, 64, 45, 255,255,255,255   -- WHITE
   xt3d_ImageDrawCircle tImage, 64, 64, 30, 230,41,55,255
   xt3d_ImageDrawCircle tImage, 64, 64, 15, 253,249,0,255   -- YELLOW
   put xt3d_LoadTextureFromImage(tImage) into sTexDecal
   xt3d_UnloadImage tImage
   xt3d_SetTextureFilter sTexDecal, 1
   put true into sShowModel
   put 0 into sDecalCount
   put empty into sDecals
end xtExSetup

on xtExUpdate
   local tRay, tBox, tSplat, tMesh, tTarget
   if xt3d_IsMouseButtonDown(1) then xt3d_UpdateCamera sCamera, kThirdPerson   -- MOUSE_BUTTON_RIGHT
   -- the closest point the mouse ray hits on the model
   put "0" into sHit
   put xt3d_GetScreenToWorldRay(xt3d_GetMouseX(), xt3d_GetMouseY(), sCamera) into tRay
   put xt3d_GetRayCollisionBox(item 1 of tRay, item 2 of tRay, item 3 of tRay, item 4 of tRay, item 5 of tRay, item 6 of tRay, \
         item 1 of sBox, item 2 of sBox, item 3 of sBox, item 4 of sBox, item 5 of sBox, item 6 of sBox) into tBox
   if item 1 of tBox is 1 and sDecalCount < kMaxDecals then
      put xt3d_GetRayCollisionModel(item 1 of tRay, item 2 of tRay, item 3 of tRay, item 4 of tRay, item 5 of tRay, item 6 of tRay, sModel) into sHit
   end if
   -- a new decal at the hit point, facing along the surface normal, turned at random
   if item 1 of sHit is 1 and xt3d_IsMouseButtonPressed(0) and sDecalCount < kMaxDecals then
      put xtDecalAdd(item 3 to 5 of sHit, item 6 to 8 of sHit) into tTarget   -- point + normal
      put xtDecalLookAt(item 3 to 5 of sHit, tTarget, "0,1,0") into tSplat
      put xtDecalMatMul(tSplat, xtDecalRotateZ(xt3d_GetRandomValue(-180, 180))) into tSplat
      put xtDecalMesh(sV, sIdx, sTriCount, tSplat, sDecalSize, 0.01) into tMesh
      if tMesh > 0 then
         put xt3d_LoadModelFromMesh(tMesh) into sDecals[sDecalCount]
         xt3d_ModelSetMaterialTexture sDecals[sDecalCount], 0, 0, sTexDecal
         xt3d_ModelSetMaterialColor sDecals[sDecalCount], 0, 0, 245,245,245,255   -- RAYWHITE
         put xt3d_MeshInfo(tMesh) into sDecalInfo[sDecalCount]   -- (asked once: each ModelGetMesh makes a new handle)
         add 1 to sDecalCount
      end if
   end if
end xtExUpdate

on xtExDraw
   local i, tInv, tTarget, tVerts, tTris, tInfo, tStatX, tLabel
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   if sShowModel then xt3d_DrawModel sModel, 0, 0, 0, 1, 255,255,255,255
   repeat with i = 0 to sDecalCount - 1
      xt3d_DrawModel sDecals[i], 0, 0, 0, 1, 255,255,255,255
   end repeat
   -- the preview cube at the surface point under the mouse
   if item 1 of sHit is 1 then
      put xtDecalAdd(item 3 to 5 of sHit, item 6 to 8 of sHit) into tTarget
      put xtDecalInvert(xtDecalLookAt(item 3 to 5 of sHit, tTarget, "0,1,0")) into tInv
      xt3d_ModelSetTransform sCube, item 1 of tInv, item 2 of tInv, item 3 of tInv, item 4 of tInv, item 5 of tInv, item 6 of tInv, \
            item 7 of tInv, item 8 of tInv, item 9 of tInv, item 10 of tInv, item 11 of tInv, item 12 of tInv, \
            item 13 of tInv, item 14 of tInv, item 15 of tInv, item 16 of tInv
      xt3d_DrawModel sCube, 0, 0, 0, 1, 255,255,255,127   -- Fade(WHITE, 0.5)
   end if
   xt3d_DrawGrid 10, 1
   xt3d_EndMode3D
   -- vertex and triangle counts: the model, and the total with the decals
   put item 1 of sBaseInfo into tVerts
   put item 2 of sBaseInfo into tTris
   put 800 - 280 into tStatX
   xt3d_DrawText "Vertices", tStatX + 90, 10, 10, 0,158,47,255   -- LIME
   xt3d_DrawText "Triangles", tStatX + 180, 10, 10, 0,158,47,255
   xt3d_DrawText "Base Model", tStatX, 25, 10, 0,158,47,255
   xt3d_DrawText tVerts, tStatX + 90, 25, 10, 0,158,47,255
   xt3d_DrawText tTris, tStatX + 180, 25, 10, 0,158,47,255
   repeat with i = 0 to sDecalCount - 1
      put sDecalInfo[i] into tInfo
      add item 1 of tInfo to tVerts
      add item 2 of tInfo to tTris
   end repeat
   xt3d_DrawText "TOTAL", tStatX, 40, 10, 0,158,47,255
   xt3d_DrawText tVerts, tStatX + 90, 40, 10, 0,158,47,255
   xt3d_DrawText tTris, tStatX + 180, 40, 10, 0,158,47,255
   put "Show Model" into tLabel
   if sShowModel then put "Hide Model" into tLabel
   if xtGuiButton(10, 450 - 80, 100, 40, tLabel) then put not sShowModel into sShowModel
   if xtGuiButton(120, 450 - 80, 100, 40, "Clear Decals") then xtExClearDecals
   xt3d_DrawText "Left click: place decal   |   Right drag: orbit camera", 10, 450 - 25, 10, 80,80,80,255   -- DARKGRAY
   xt3d_DrawFPS 10, 10
end xtExDraw

command xtExClearDecals
   local i
   repeat with i = 0 to sDecalCount - 1
      xt3d_UnloadModel sDecals[i]
   end repeat
   put empty into sDecals
   put empty into sDecalInfo
   put 0 into sDecalCount
end xtExClearDecals

on xtExFree
   xtExClearDecals
   if sCube > 0 then xt3d_UnloadModel sCube
   if sTexDecal > 0 then xt3d_UnloadTexture sTexDecal
   if sTexChecker > 0 then xt3d_UnloadTexture sTexChecker
   if sModel > 0 then xt3d_UnloadModel sModel
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sCube
   put 0 into sTexDecal
   put 0 into sTexChecker
   put 0 into sModel
   put 0 into sCamera
   put empty into sV
   put empty into sIdx
end xtExFree


-------------------------------------------------------------------------- decals (shared part)

-- raylib's decal examples (models_decals, models_procedural_decals) in xTalk: GenMeshDecal and the raymath it needs.
-- Matrices are 16 numbers m0..m15 (raylib's field order, as xt3d_ModelGetTransform gives them); vectors x,y,z.
-- The model's arrays are read once (xt3d_MeshGetArray) and split into arrays: pV[1..] the vertex numbers,
-- pIdx[1..] the triangle indices (0-based; empty when the mesh has none).

-- raymath's MatrixLookAt
function xtDecalLookAt pEye, pTarget, pUp
   local vz, vx, vy
   put xtDecalNorm(xtDecalSub(pEye, pTarget)) into vz
   put xtDecalNorm(xtDecalCross(pUp, vz)) into vx
   put xtDecalCross(vz, vx) into vy
   return item 1 of vx, item 1 of vy, item 1 of vz, 0, \
         item 2 of vx, item 2 of vy, item 2 of vz, 0, \
         item 3 of vx, item 3 of vy, item 3 of vz, 0, \
         -xtDecalDot(vx, pEye), -xtDecalDot(vy, pEye), -xtDecalDot(vz, pEye), 1
end xtDecalLookAt

-- raymath's MatrixRotateZ (pDegrees * DEG2RAD)
function xtDecalRotateZ pDegrees
   local c, s
   put cos(pDegrees * pi / 180) into c
   put sin(pDegrees * pi / 180) into s
   return c, s, 0, 0, -s, c, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1
end xtDecalRotateZ

-- raymath's MatrixMultiply(left, right)
function xtDecalMatMul pL, pR
   local i, j, k, tSum, tOut
   repeat with i = 0 to 3
      repeat with j = 0 to 3
         put 0 into tSum
         repeat with k = 0 to 3
            add item (i * 4 + k + 1) of pL * item (k * 4 + j + 1) of pR to tSum
         end repeat
         put tSum & "," after tOut
      end repeat
   end repeat
   delete the last char of tOut
   return tOut
end xtDecalMatMul

-- raymath's MatrixInvert
function xtDecalInvert m
   local a00, a01, a02, a03, a10, a11, a12, a13, a20, a21, a22, a23, a30, a31, a32, a33
   local b00, b01, b02, b03, b04, b05, b06, b07, b08, b09, b10, b11, d
   put item 1 of m into a00
   put item 2 of m into a01
   put item 3 of m into a02
   put item 4 of m into a03
   put item 5 of m into a10
   put item 6 of m into a11
   put item 7 of m into a12
   put item 8 of m into a13
   put item 9 of m into a20
   put item 10 of m into a21
   put item 11 of m into a22
   put item 12 of m into a23
   put item 13 of m into a30
   put item 14 of m into a31
   put item 15 of m into a32
   put item 16 of m into a33
   put a00 * a11 - a01 * a10 into b00
   put a00 * a12 - a02 * a10 into b01
   put a00 * a13 - a03 * a10 into b02
   put a01 * a12 - a02 * a11 into b03
   put a01 * a13 - a03 * a11 into b04
   put a02 * a13 - a03 * a12 into b05
   put a20 * a31 - a21 * a30 into b06
   put a20 * a32 - a22 * a30 into b07
   put a20 * a33 - a23 * a30 into b08
   put a21 * a32 - a22 * a31 into b09
   put a21 * a33 - a23 * a31 into b10
   put a22 * a33 - a23 * a32 into b11
   put 1 / (b00 * b11 - b01 * b10 + b02 * b09 + b03 * b08 - b04 * b07 + b05 * b06) into d
   return (a11 * b11 - a12 * b10 + a13 * b09) * d, (-a01 * b11 + a02 * b10 - a03 * b09) * d, \
         (a31 * b05 - a32 * b04 + a33 * b03) * d, (-a21 * b05 + a22 * b04 - a23 * b03) * d, \
         (-a10 * b11 + a12 * b08 - a13 * b07) * d, (a00 * b11 - a02 * b08 + a03 * b07) * d, \
         (-a30 * b05 + a32 * b02 - a33 * b01) * d, (a20 * b05 - a22 * b02 + a23 * b01) * d, \
         (a10 * b10 - a11 * b08 + a13 * b06) * d, (-a00 * b10 + a01 * b08 - a03 * b06) * d, \
         (a30 * b04 - a31 * b02 + a33 * b00) * d, (-a20 * b04 + a21 * b02 - a23 * b00) * d, \
         (-a10 * b09 + a11 * b07 - a12 * b06) * d, (a00 * b09 - a01 * b07 + a02 * b06) * d, \
         (-a30 * b03 + a31 * b01 - a32 * b00) * d, (a20 * b03 - a21 * b01 + a22 * b00) * d
end xtDecalInvert

-- raymath's Vector3Transform
function xtDecalTransform x, y, z, m
   return (item 1 of m * x + item 5 of m * y + item 9 of m * z + item 13 of m), \
         (item 2 of m * x + item 6 of m * y + item 10 of m * z + item 14 of m), \
         (item 3 of m * x + item 7 of m * y + item 11 of m * z + item 15 of m)
end xtDecalTransform

function xtDecalAdd pA, pB
   return (item 1 of pA + item 1 of pB), (item 2 of pA + item 2 of pB), (item 3 of pA + item 3 of pB)
end xtDecalAdd

function xtDecalSub pA, pB
   return (item 1 of pA - item 1 of pB), (item 2 of pA - item 2 of pB), (item 3 of pA - item 3 of pB)
end xtDecalSub

function xtDecalDot pA, pB
   return item 1 of pA * item 1 of pB + item 2 of pA * item 2 of pB + item 3 of pA * item 3 of pB
end xtDecalDot

function xtDecalCross pA, pB
   return (item 2 of pA * item 3 of pB - item 3 of pA * item 2 of pB), \
         (item 3 of pA * item 1 of pB - item 1 of pA * item 3 of pB), \
         (item 1 of pA * item 2 of pB - item 2 of pA * item 1 of pB)
end xtDecalCross

-- raymath's Vector3Normalize (a zero vector stays zero)
function xtDecalNorm pV
   local tLen
   put sqrt(item 1 of pV ^ 2 + item 2 of pV ^ 2 + item 3 of pV ^ 2) into tLen
   if tLen = 0 then put 1 into tLen
   return (item 1 of pV / tLen), (item 2 of pV / tLen), (item 3 of pV / tLen)
end xtDecalNorm

-- raylib's ClipSegment against the plane: axis pAxis (1 x, 2 y, 3 z), pointing pSign (1 or -1), at s
function xtDecalClip pV0, pV1, pAxis, pSign, s
   local d0, d1, t
   put pSign * item pAxis of pV0 - s into d0
   put pSign * item pAxis of pV1 - s into d1
   put d0 / (d0 - d1) into t
   return (item 1 of pV0 + t * (item 1 of pV1 - item 1 of pV0)), \
         (item 2 of pV0 + t * (item 2 of pV1 - item 2 of pV0)), \
         (item 3 of pV0 + t * (item 3 of pV1 - item 3 of pV0))
end xtDecalClip

-- raylib's GenMeshDecal: the model's triangles moved into the decal's own space (pProj), clipped by a box
-- pSize wide, given texture points from where they land, moved back: a new mesh handle, or 0 when nothing is left.
-- A triangle is a line of 9 numbers here (raylib's MeshBuilder).
function xtDecalMesh @pV, @pIdx, pTriCount, pProj, pSize, pOffset
   local tInv, tCount, k, tVT, tIn, tOut, tFace, tAxis, tSign, s, tLine, a, b, c, d1, d2, d3, tOutside
   local n1, n2, n3, n4, tVerts, tUVs, i, tV
   put xtDecalInvert(pProj) into tInv
   -- the vertices into the decal's space, each once
   put (the number of elements of pV) div 3 into tCount
   repeat with k = 0 to tCount - 1
      put xtDecalTransform(pV[k * 3 + 1], pV[k * 3 + 2], pV[k * 3 + 3], pProj) into tVT[k]
   end repeat
   -- first pass: every triangle with a corner anywhere near the box (raylib's loose test); clipped below
   repeat with k = 0 to pTriCount - 1
      if pIdx is an array then
         put tVT[pIdx[k * 3 + 1]] into a
         put tVT[pIdx[k * 3 + 2]] into b
         put tVT[pIdx[k * 3 + 3]] into c
      else
         put tVT[k * 3] into a
         put tVT[k * 3 + 1] into b
         put tVT[k * 3 + 2] into c
      end if
      if xtDecalNear(a, pSize) or xtDecalNear(b, pSize) or xtDecalNear(c, pSize) then
         put a & "," & b & "," & c & return after tIn
      end if
   end repeat
   -- clip against the 6 faces of the box in turn: +x, -x, +y, -y, +z, -z
   put 0.5 * pSize into s
   repeat with tFace = 0 to 5
      put tFace div 2 + 1 into tAxis
      if tFace mod 2 = 0 then
         put 1 into tSign
      else
         put -1 into tSign
      end if
      put empty into tOut
      repeat for each line tLine in tIn
         put item 1 to 3 of tLine into a
         put item 4 to 6 of tLine into b
         put item 7 to 9 of tLine into c
         put tSign * item tAxis of a - s into d1
         put tSign * item tAxis of b - s into d2
         put tSign * item tAxis of c - s into d3
         put 0 into tOutside   -- how many corners lie outside this face
         if d1 > 0 then add 1 to tOutside
         if d2 > 0 then add 1 to tOutside
         if d3 > 0 then add 1 to tOutside
         switch tOutside
            case 0   -- all inside this face: kept as it is
               put tLine & return after tOut
               break
            case 1   -- one corner outside: cut off, the rest is a quad (two triangles)
               if d1 > 0 then
                  put b into n1
                  put c into n2
                  put xtDecalClip(a, n1, tAxis, tSign, s) into n3
                  put xtDecalClip(a, n2, tAxis, tSign, s) into n4
               else if d2 > 0 then
                  put a into n1
                  put c into n2
                  put xtDecalClip(b, n1, tAxis, tSign, s) into n3
                  put xtDecalClip(b, n2, tAxis, tSign, s) into n4
                  put n3 & "," & n2 & "," & n1 & return after tOut
                  put n2 & "," & n3 & "," & n4 & return after tOut
                  break
               else
                  put a into n1
                  put b into n2
                  put xtDecalClip(c, n1, tAxis, tSign, s) into n3
                  put xtDecalClip(c, n2, tAxis, tSign, s) into n4
               end if
               put n1 & "," & n2 & "," & n3 & return after tOut
               put n4 & "," & n3 & "," & n2 & return after tOut
               break
            case 2   -- two corners outside: only the corner by the one inside is left
               if d1 <= 0 then
                  put a & "," & xtDecalClip(a, b, tAxis, tSign, s) & "," & xtDecalClip(a, c, tAxis, tSign, s) & return after tOut
               end if
               if d2 <= 0 then
                  put b & "," & xtDecalClip(b, c, tAxis, tSign, s) & "," & xtDecalClip(b, a, tAxis, tSign, s) & return after tOut
               end if
               if d3 <= 0 then
                  put c & "," & xtDecalClip(c, a, tAxis, tSign, s) & "," & xtDecalClip(c, b, tAxis, tSign, s) & return after tOut
               end if
               break
         end switch
      end repeat
      put tOut into tIn
   end repeat
   if tIn is empty then return 0
   -- texture points from the box position (0..1), a nudge off the surface, back to world space
   repeat for each line tLine in tIn
      repeat with i = 0 to 2
         put item i * 3 + 1 to i * 3 + 3 of tLine into tV
         put (item 1 of tV / pSize + 0.5) & "," & (item 2 of tV / pSize + 0.5) & "," after tUVs
         put xtDecalTransform(item 1 of tV, item 2 of tV, item 3 of tV - pOffset, tInv) & "," after tVerts
      end repeat
   end repeat
   delete the last char of tVerts
   delete the last char of tUVs
   -- raylib's BuildMesh: vertices and texture points, no normals, then UploadMesh
   return xt3d_MeshFromArrays(tVerts, tUVs, "", "", "")
end xtDecalMesh

-- raylib's loose test for one corner: |x| < size or |y| <= size or |z| <= size
function xtDecalNear pV, pSize
   return abs(item 1 of pV) < pSize or abs(item 2 of pV) <= pSize or abs(item 3 of pV) <= pSize
end xtDecalNear

-------------------------------------------------------------------------- the raygui controls, in xTalk

-- raylib's examples draw their sliders, checkboxes and buttons with raygui (a separate library the xt3d
-- bridge does not have). These handlers draw the same controls with the bridge's own calls and read the
-- mouse the same way: raygui 5.1-dev's default style (its colours, 1-pixel borders, 10-pixel text), each control
-- drawn and answered in one call while drawing. A value raygui changes through a pointer (&value) is a
-- parameter passed by reference here (@pValue). Not copied: raygui's font (raylib's default font instead),
-- icons, tooltips, keyboard focus. tools/make_example_xt.py adds this part to an example that calls xtGui...
-- State numbers as raygui's: 0 normal, 1 focused (mouse over), 2 pressed, 3 disabled.

local sGuiDrag       -- the slider being dragged ("x,y,w,h"), empty when none (raygui's exclusive mode)
local sGuiDisabled   -- true between xtGuiDisable and xtGuiEnable
local sGuiOpen       -- the dropdown box open now ("x,y,w,h"), empty when none
local sGuiEdit       -- the text box being typed in ("x,y,w,h"), empty when none
local sGuiTextSize   -- raygui's TEXT_SIZE (10 when empty): xtGuiSetTextSize 20 = GuiSetStyle(DEFAULT, TEXT_SIZE, 20)

local sGuiLabel      -- GuiSetStyle(LABEL, TEXT_COLOR_NORMAL, ...): the names' colour when nothing is over them

command xtGuiSetLabelColor pColor
   put pColor into sGuiLabel
end xtGuiSetLabelColor

-- the colour of a control's name (slider, checkbox, label, spinner, progress bar): raygui draws them as labels
function xtGuiLabelColor pState
   if pState = 0 and sGuiLabel is not empty then return sGuiLabel
   return xtGuiColor("text", pState)
end xtGuiLabelColor

command xtGuiSetTextSize pSize
   put pSize into sGuiTextSize
end xtGuiSetTextSize

function xtGuiSize
   if sGuiTextSize is empty then return 10
   return sGuiTextSize
end xtGuiSize

-- raygui's default colours: border, base, text; one line a state (normal, focused, pressed, disabled)
function xtGuiColor pPart, pState
   local tLine
   switch pState
      case 1
         put "91,178,217,255|201,239,254,255|108,155,188,255" into tLine
         break
      case 2
         put "4,146,199,255|151,232,255,255|54,139,175,255" into tLine
         break
      case 3
         put "181,193,194,255|230,233,233,255|174,183,184,255" into tLine
         break
      default
         put "131,131,131,255|201,201,201,255|104,104,104,255" into tLine
   end switch
   set the itemDelimiter to "|"
   switch pPart
      case "border"
         return item 1 of tLine
      case "base"
         return item 2 of tLine
      default
         return item 3 of tLine
   end switch
end xtGuiColor

-- GuiDrawRectangle: the base filled, then a border pBW thick (pBase empty = no fill, pBorder empty = none)
command xtGuiRect pX, pY, pW, pH, pBW, pBorder, pBase
   put trunc(pX) into pX
   put trunc(pY) into pY
   put trunc(pW) into pW
   put trunc(pH) into pH
   if pBase is not empty then
      xt3d_DrawRectangle pX, pY, pW, pH, item 1 of pBase, item 2 of pBase, item 3 of pBase, item 4 of pBase
   end if
   if pBW > 0 and pBorder is not empty then
      xt3d_DrawRectangle pX, pY, pW, pBW, item 1 of pBorder, item 2 of pBorder, item 3 of pBorder, item 4 of pBorder
      xt3d_DrawRectangle pX, pY + pBW, pBW, pH - 2 * pBW, item 1 of pBorder, item 2 of pBorder, item 3 of pBorder, item 4 of pBorder
      xt3d_DrawRectangle pX + pW - pBW, pY + pBW, pBW, pH - 2 * pBW, item 1 of pBorder, item 2 of pBorder, item 3 of pBorder, item 4 of pBorder
      xt3d_DrawRectangle pX, pY + pH - pBW, pW, pBW, item 1 of pBorder, item 2 of pBorder, item 3 of pBorder, item 4 of pBorder
   end if
end xtGuiRect

-- GuiDrawText: 10-pixel text in a box, pAlign left / center / right, in the middle of the box's height
command xtGuiText pText, pX, pY, pW, pH, pAlign, pColor
   local tW, tX
   if pText is empty then exit xtGuiText
   put xt3d_MeasureText(pText, xtGuiSize()) into tW
   switch pAlign
      case "center"
         put pX + pW / 2 - tW / 2 into tX
         break
      case "right"
         put pX + pW - tW into tX
         break
      default
         put pX into tX
   end switch
   xt3d_DrawText pText, trunc(tX), trunc(pY + pH / 2 - xtGuiSize() / 2), xtGuiSize(), item 1 of pColor, item 2 of pColor, item 3 of pColor, item 4 of pColor
end xtGuiText

-- 3 (disabled) between xtGuiDisable and xtGuiEnable, else 0
function xtGuiOff
   if sGuiDisabled is true then return 3
   return 0
end xtGuiOff

function xtGuiOver pX, pY, pW, pH
   return xt3d_CheckCollisionPointRec(xt3d_GetMouseX(), xt3d_GetMouseY(), pX, pY, pW, pH)
end xtGuiOver

-- the state of a plain control (button, checkbox): normal, focused or pressed, from the mouse
function xtGuiState pX, pY, pW, pH
   if sGuiDisabled is true then return 3
   if sGuiDrag is not empty or sGuiOpen is not empty then return 0   -- another control holds the mouse
   if not xtGuiOver(pX, pY, pW, pH) then return 0
   if xt3d_IsMouseButtonDown(0) then return 2
   return 1
end xtGuiState

-- the dropdown box open now as "x,y,w,h" (raygui's dropdownEditMode), empty when none. Examples ask this
-- function: sGuiOpen is declared below their own handlers, and LiveCode would give them a variable of their own
function xtGuiOpenBox
   return sGuiOpen
end xtGuiOpenBox

command xtGuiDisable
   put true into sGuiDisabled
end xtGuiDisable

command xtGuiEnable
   put false into sGuiDisabled
end xtGuiEnable

-- GuiButton: answers true the frame the mouse button is let go over it
function xtGuiButton pX, pY, pW, pH, pText
   local tState
   put xtGuiState(pX, pY, pW, pH) into tState
   xtGuiRect pX, pY, pW, pH, 2, xtGuiColor("border", tState), xtGuiColor("base", tState)
   xtGuiText pText, pX, pY, pW, pH, "center", xtGuiColor("text", tState)
   return tState is among the items of "1,2" and xt3d_IsMouseButtonReleased(0)
end xtGuiButton

-- GuiLabel: text, left aligned
command xtGuiLabel pX, pY, pW, pH, pText
   xtGuiText pText, pX, pY, pW, pH, "left", xtGuiLabelColor(xtGuiOff())
end xtGuiLabel

-- GuiCheckBox: the box, its text on the right; a click on either flips pChecked
command xtGuiCheckBox pX, pY, pW, pH, pText, @pChecked
   local tTW, tState
   put 0 into tTW
   if pText is not empty then put xt3d_MeasureText(pText, xtGuiSize()) + 2 into tTW
   put xtGuiState(pX, pY, pW + tTW + 4, pH) into tState
   if tState is among the items of "1,2" and xt3d_IsMouseButtonReleased(0) then put not (pChecked is true) into pChecked
   xtGuiRect pX, pY, pW, pH, 1, xtGuiColor("border", tState), empty
   if pChecked is true then
      xtGuiRect pX + 2, pY + 2, pW - 4, pH - 4, 0, empty, xtGuiColor("text", tState)
   end if
   xtGuiText pText, pX + pW + 4, pY, tTW, pH, "left", xtGuiLabelColor(tState)
end xtGuiCheckBox

-- GuiSliderBar: a bar filled from the left to pValue (pMin..pMax), names left and right of it
command xtGuiSliderBar pX, pY, pW, pH, pLeft, pRight, @pValue, pMin, pMax
   put xtGuiSliderMove(pX, pY, pW, pH, pLeft, pRight, pValue, pMin, pMax, 0) into pValue
end xtGuiSliderBar

-- GuiSlider: the same with a 16-pixel knob in place of the bar
command xtGuiSlider pX, pY, pW, pH, pLeft, pRight, @pValue, pMin, pMax
   put xtGuiSliderMove(pX, pY, pW, pH, pLeft, pRight, pValue, pMin, pMax, 16) into pValue
end xtGuiSlider

-- raygui's GuiSlider: drag (keeps going outside the bar while the button is held), draw, answer the value
function xtGuiSliderMove pX, pY, pW, pH, pLeft, pRight, pValue, pMin, pMax, pKnob
   local tState, tId, tMX, tFill, tSX, tSW
   put 0 into tState
   put pX & "," & pY & "," & pW & "," & pH into tId
   put xt3d_GetMouseX() into tMX
   if sGuiDisabled is true then
      put 3 into tState
   else if sGuiDrag is not empty then
      if not xt3d_IsMouseButtonDown(0) then
         put empty into sGuiDrag
      else if sGuiDrag is tId then
         put 2 into tState
         put (pMax - pMin) * ((tMX - pX - pKnob / 2) / (pW - pKnob)) + pMin into pValue
      end if
   else if sGuiOpen is empty and xtGuiOver(pX, pY, pW, pH) then
      if xt3d_IsMouseButtonDown(0) then
         put 2 into tState
         put tId into sGuiDrag
         put (pMax - pMin) * ((tMX - pX - pKnob / 2) / (pW - pKnob)) + pMin into pValue
      else
         put 1 into tState
      end if
   end if
   if tState <> 3 then put max(pMin, min(pMax, pValue)) into pValue
   put ((pValue - pMin) / (pMax - pMin)) * (pW - pKnob - 2) into tFill
   if pKnob > 0 then
      put max(pX + 1, min(pX + pW - pKnob - 1, pX + tFill)) into tSX
      put pKnob into tSW
   else
      put pX + 1 into tSX
      put min(tFill, pW - 2) into tSW
   end if
   xtGuiRect pX, pY, pW, pH, 1, xtGuiColor("border", tState), xtGuiColor("base", xtGuiOff())
   if tState = 0 then
      xtGuiRect tSX, pY + 2, tSW, pH - 4, 0, empty, xtGuiColor("base", 2)
   else
      xtGuiRect tSX, pY + 2, tSW, pH - 4, 0, empty, xtGuiColor("text", tState)
   end if
   if pLeft is not empty then
      xtGuiText pLeft, pX - xt3d_MeasureText(pLeft, xtGuiSize()) - 4, pY, xt3d_MeasureText(pLeft, xtGuiSize()), pH, "right", xtGuiLabelColor(tState)
   end if
   if pRight is not empty then
      xtGuiText pRight, pX + pW + 4, pY, xt3d_MeasureText(pRight, xtGuiSize()), pH, "left", xtGuiLabelColor(tState)
   end if
   return pValue
end xtGuiSliderMove

-- GuiProgressBar: filled to pValue, no mouse
-- (pFromRight true: fills from the right, raygui's GuiSetStyle(PROGRESSBAR, PROGRESS_SIDE, 1))
command xtGuiProgressBar pX, pY, pW, pH, pLeft, pRight, pValue, pMin, pMax, pFromRight
   local tFill
   put max(0, min(1, (pValue - pMin) / (pMax - pMin))) * (pW - 2) into tFill
   xtGuiRect pX, pY, pW, pH, 1, xtGuiColor("border", 0), empty
   if pFromRight is true then
      xtGuiRect pX + pW - 1 - tFill, pY + 2, tFill, pH - 4, 0, empty, xtGuiColor("base", 2)
   else
      xtGuiRect pX + 1, pY + 2, tFill, pH - 4, 0, empty, xtGuiColor("base", 2)
   end if
   if pLeft is not empty then
      xtGuiText pLeft, pX - xt3d_MeasureText(pLeft, xtGuiSize()) - 4, pY, xt3d_MeasureText(pLeft, xtGuiSize()), pH, "right", xtGuiLabelColor(0)
   end if
   if pRight is not empty then
      xtGuiText pRight, pX + pW + 4, pY, xt3d_MeasureText(pRight, xtGuiSize()), pH, "left", xtGuiLabelColor(0)
   end if
end xtGuiProgressBar

-- GuiLine: a 1-pixel line across the middle of the box, with its text 12 pixels in
command xtGuiLine pX, pY, pW, pH, pText
   local tC, tTW, tMid
   if sGuiDisabled is true then put xtGuiColor("border", 3) into tC
   else put "144,171,181,255" into tC   -- LINE_COLOR
   put trunc(pY + pH / 2) into tMid
   if pText is empty then
      xtGuiRect pX, tMid, pW, 1, 0, empty, tC
      exit xtGuiLine
   end if
   put xt3d_MeasureText(pText, xtGuiSize()) + 2 into tTW
   xtGuiRect pX, tMid, 8, 1, 0, empty, tC
   xtGuiText pText, pX + 12, pY, tTW, pH, "left", tC
   xtGuiRect pX + 12 + tTW + 4, tMid, pW - tTW - 16, 1, 0, empty, tC
end xtGuiLine

-- GuiGroupBox: three sides drawn, the top is a GuiLine with the title
command xtGuiGroupBox pX, pY, pW, pH, pText
   local tC
   put xtGuiColor("border", xtGuiOff()) into tC
   if sGuiDisabled is not true then put "144,171,181,255" into tC   -- LINE_COLOR
   xtGuiRect pX, pY, 1, pH, 0, empty, tC
   xtGuiRect pX, pY + pH - 1, pW, 1, 0, empty, tC
   xtGuiRect pX + pW - 1, pY, 1, pH, 0, empty, tC
   xtGuiLine pX, pY - 5, pW, 10, pText
end xtGuiGroupBox

-- GuiToggleGroup: pText's names (";" between) side by side, each pW wide, 2 pixels apart; pActive = the one on
command xtGuiToggleGroup pX, pY, pW, pH, pText, @pActive
   local tState, i, tX
   set the itemDelimiter to ";"
   put pX into tX
   repeat with i = 1 to the number of items of pText
      put xtGuiState(tX, pY, pW, pH) into tState
      if tState is among the items of "1;2" and xt3d_IsMouseButtonReleased(0) then put i - 1 into pActive
      if i - 1 = pActive and tState <> 3 then put 2 into tState
      xtGuiRect tX, pY, pW, pH, 1, xtGuiColor("border", tState), xtGuiColor("base", tState)
      xtGuiText item i of pText, tX, pY, pW, pH, "center", xtGuiColor("text", tState)
      set the itemDelimiter to ";"
      add pW + 2 to tX
   end repeat
end xtGuiToggleGroup

-- GuiSpinner: [-] value [+] (24-pixel buttons, 2 apart), the name on the left; whole numbers pMin..pMax
command xtGuiSpinner pX, pY, pW, pH, pText, @pValue, pMin, pMax
   local tBoxX, tBoxW, tState
   put pX + 26 into tBoxX
   put pW - 52 into tBoxW
   if xtGuiButton(pX, pY, 24, pH, "<") then subtract 1 from pValue
   if xtGuiButton(pX + pW - 24, pY, 24, pH, ">") then add 1 to pValue
   put max(pMin, min(pMax, pValue)) into pValue
   put xtGuiOff() into tState
   xtGuiRect tBoxX, pY, tBoxW, pH, 1, xtGuiColor("border", tState), xtGuiColor("base", tState)
   xtGuiText pValue, tBoxX, pY, tBoxW, pH, "center", xtGuiColor("text", tState)
   if pText is not empty then
      xtGuiText pText, pX - xt3d_MeasureText(pText, xtGuiSize()) - 4, pY, xt3d_MeasureText(pText, xtGuiSize()), pH, "right", xtGuiLabelColor(tState)
   end if
end xtGuiSpinner

-- GuiDropdownBox: shows item pActive of pText (";" between); a click opens the list below, a click on a name picks it.
-- pSpacing: pixels between the names (raygui's DROPDOWN_ITEMS_SPACING, 2 when empty)
command xtGuiDropdownBox pX, pY, pW, pH, pText, @pActive, pSpacing
   local tId, tState, i, tY, tN
   if pSpacing is empty then put 2 into pSpacing
   put pX & "," & pY & "," & pW & "," & pH into tId
   set the itemDelimiter to ";"
   put the number of items of pText into tN
   if sGuiOpen is tId then
      xtGuiRect pX, pY, pW, pH * (tN + 1) + pSpacing * tN, 1, xtGuiColor("border", 2), xtGuiColor("base", 0)
      xtGuiText item pActive + 1 of pText, pX, pY, pW, pH, "center", xtGuiColor("text", 2)
      repeat with i = 1 to tN
         put pY + i * (pH + pSpacing) into tY
         put 0 into tState
         if xtGuiOver(pX, tY, pW, pH) then
            put 1 into tState
            if xt3d_IsMouseButtonReleased(0) then put i - 1 into pActive
         end if
         if i - 1 = pActive then put 2 into tState
         if tState > 0 then xtGuiRect pX, tY, pW, pH, 1, xtGuiColor("border", tState), xtGuiColor("base", tState)
         set the itemDelimiter to ";"
         xtGuiText item i of pText, pX, tY, pW, pH, "center", xtGuiColor("text", tState)
      end repeat
      if xt3d_IsMouseButtonReleased(0) then put empty into sGuiOpen
      exit xtGuiDropdownBox
   end if
   put xtGuiState(pX, pY, pW, pH) into tState
   if tState is among the items of "1;2" and xt3d_IsMouseButtonReleased(0) then put tId into sGuiOpen
   xtGuiRect pX, pY, pW, pH, 1, xtGuiColor("border", tState), xtGuiColor("base", tState)
   xtGuiText item pActive + 1 of pText, pX, pY, pW, pH, "center", xtGuiColor("text", tState)
   xtGuiText "v", pX + pW - 16, pY, 10, pH, "left", xtGuiColor("text", tState)
end xtGuiDropdownBox

-- GuiTextBox: a box of text; a click in it starts typing (characters from GetCharPressed, Backspace),
-- a click outside or Enter ends it. Answers true the frame typing ends (raygui's result), like raygui
function xtGuiTextBox pX, pY, pW, pH, @pText, pMax
   local tId, tState, tC, tEnded
   put pX & "," & pY & "," & pW & "," & pH into tId
   put false into tEnded
   if sGuiEdit is tId then
      put 2 into tState
      repeat 32 times   -- GetCharPressed answers 0 when the queue is empty (at most 32 a frame, like raylib's queue)
         put xt3d_GetCharPressed() into tC
         if tC is empty or tC = 0 then exit repeat
         if the number of chars of pText < pMax then put numToCodepoint(tC) after pText
      end repeat
      if xt3d_IsKeyPressed(259) or xt3d_IsKeyPressedRepeat(259) then delete char -1 of pText   -- KEY_BACKSPACE
      if xt3d_IsKeyPressed(257) or (xt3d_IsMouseButtonPressed(0) and not xtGuiOver(pX, pY, pW, pH)) then
         put empty into sGuiEdit
         put true into tEnded
      end if
   else
      put xtGuiState(pX, pY, pW, pH) into tState
      if tState = 2 and xt3d_IsMouseButtonPressed(0) then put tId into sGuiEdit
   end if
   if tState = 1 then
      xtGuiRect pX, pY, pW, pH, 1, xtGuiColor("border", 1), xtGuiColor("base", 0)
   else
      xtGuiRect pX, pY, pW, pH, 1, xtGuiColor("border", tState), xtGuiColor("base", tState)
   end if
   if sGuiEdit is tId then
      xtGuiText pText & "_", pX + 4, pY, pW - 8, pH, "left", xtGuiColor("text", 2)
   else
      xtGuiText pText, pX + 4, pY, pW - 8, pH, "left", xtGuiColor("text", tState)
   end if
   return tEnded
end xtGuiTextBox

-- GuiScrollPanel (vertical only): a box whose content (pContentH tall) scrolls with the mouse wheel or by
-- dragging the 12-pixel bar on the right; pOffY = the content's offset (0 or below); answers the view x,y,w,h
-- (the part of the box the content shows in: draw it inside BeginScissorMode, as raylib's example does)
function xtGuiScrollPanel pX, pY, pW, pH, pContentH, @pOffY
   local tVX, tVY, tVW, tVH, tBar, tRange, tThumbH, tThumbY, tId, tMY
   put pX + 1 into tVX
   put pY + 1 into tVY
   put pW - 2 into tVW
   put pH - 2 into tVH
   put pContentH > tVH into tBar
   if tBar then subtract 12 from tVW
   put max(0, pContentH - tVH) into tRange
   if sGuiDisabled is not true and xtGuiOver(pX, pY, pW, pH) then add xt3d_GetMouseWheelMove() * 12 to pOffY   -- SCROLL_SPEED
   put pX & "," & pY & "," & pW & "," & pH & ",bar" into tId
   if tBar then
      put max(16, tVH * tVH / pContentH) into tThumbH
      put xt3d_GetMouseY() into tMY
      if sGuiDrag is tId then
         if xt3d_IsMouseButtonDown(0) then put -((tMY - tVY - tThumbH / 2) / (tVH - tThumbH)) * tRange into pOffY
         else put empty into sGuiDrag
      else if sGuiDrag is empty and sGuiOpen is empty and xtGuiOver(tVX + tVW, tVY, 12, tVH) and xt3d_IsMouseButtonDown(0) then
         put tId into sGuiDrag
         put -((tMY - tVY - tThumbH / 2) / (tVH - tThumbH)) * tRange into pOffY
      end if
   end if
   put max(-tRange, min(0, pOffY)) into pOffY
   xtGuiRect pX, pY, pW, pH, 1, xtGuiColor("border", xtGuiOff()), "245,245,245,255"   -- BACKGROUND_COLOR
   if tBar then
      put tVY - pOffY / max(1, tRange) * (tVH - tThumbH) into tThumbY
      xtGuiRect tVX + tVW, tVY, 12, tVH, 0, empty, xtGuiColor("base", 3)
      xtGuiRect tVX + tVW + 1, tThumbY, 10, tThumbH, 0, empty, xtGuiColor("text", 0)
   end if
   return tVX & "," & tVY & "," & tVW & "," & tVH
end xtGuiScrollPanel

-- GuiListViewEx: pItems one a line; 28-pixel rows 2 apart (LIST_ITEMS_HEIGHT, LIST_ITEMS_SPACING), text pPadding
-- from the left (TEXT_PADDING; raygui's TEXT_ALIGNMENT left). pScroll = the first row shown, pActive = the row
-- clicked (-1 none; a second click unselects), pFocus = the row under the mouse; all 0-based as raygui's.
-- The wheel scrolls; the 12-pixel bar on the right (SCROLLBAR_WIDTH) can be dragged. Not copied: the bar's arrows.
command xtGuiListView pX, pY, pW, pH, pItems, @pScroll, @pActive, @pFocus, pPadding
   local tCount, tBar, tIX, tIY, tIW, tVisible, i, tState, tRow, tY, tId, tThumbH, tThumbY, tTrackH, tMY, tRange
   put the number of lines of pItems into tCount
   put (28 + 2) * tCount > pH into tBar
   put pX + 2 into tIX
   put pY + 2 + 1 into tIY
   put pW - 2 * 2 - 1 into tIW
   if tBar then subtract 12 from tIW
   put min(tCount, trunc(pH / (28 + 2))) into tVisible
   if pScroll < 0 or pScroll > tCount - tVisible then put 0 into pScroll
   put tCount - tVisible into tRange
   put xtGuiOff() into tState
   put pX & "," & pY & "," & pW & "," & pH & ",list" into tId
   if tState = 0 and sGuiOpen is empty and (sGuiDrag is empty or sGuiDrag is tId) then
      if xtGuiOver(pX, pY, pW, pH) then
         put 1 into tState
         repeat with i = 0 to tVisible - 1
            if xtGuiOver(tIX, tIY + i * 30, tIW, 28) then
               put pScroll + i into pFocus
               if xt3d_IsMouseButtonPressed(0) and sGuiDrag is empty then
                  if pActive = pScroll + i then put -1 into pActive
                  else put pScroll + i into pActive
               end if
               exit repeat
            end if
         end repeat
         if tBar then
            put max(0, min(tRange, pScroll - trunc(xt3d_GetMouseWheelMove()))) into pScroll
         end if
      else
         put -1 into pFocus
      end if
      -- dragging the bar
      if tBar then
         put pH - 2 into tTrackH
         put max(16, tTrackH * tVisible / tCount) into tThumbH
         put xt3d_GetMouseY() into tMY
         if sGuiDrag is tId then
            if xt3d_IsMouseButtonDown(0) then
               put max(0, min(tRange, round((tMY - pY - 1 - tThumbH / 2) / max(1, tTrackH - tThumbH) * tRange))) into pScroll
            else
               put empty into sGuiDrag
            end if
         else if sGuiDrag is empty and xtGuiOver(pX + pW - 1 - 12, pY + 1, 12, tTrackH) and xt3d_IsMouseButtonPressed(0) then
            put tId into sGuiDrag
         end if
      end if
   end if
   xtGuiRect pX, pY, pW, pH, 1, xtGuiColor("border", tState), "245,245,245,255"   -- BACKGROUND_COLOR
   repeat with i = 0 to tVisible - 1
      put pScroll + i into tRow
      put tIY + i * 30 into tY
      if tState = 3 then
         if tRow = pActive then xtGuiRect tIX, tY, tIW, 28, 1, xtGuiColor("border", 3), xtGuiColor("base", 3)
         xtGuiText line tRow + 1 of pItems, tIX + pPadding, tY, tIW - pPadding, 28, "left", xtGuiColor("text", 3)
      else if tRow = pActive then
         xtGuiRect tIX, tY, tIW, 28, 1, xtGuiColor("border", 2), xtGuiColor("base", 2)
         xtGuiText line tRow + 1 of pItems, tIX + pPadding, tY, tIW - pPadding, 28, "left", xtGuiColor("text", 2)
      else if tRow = pFocus then
         xtGuiRect tIX, tY, tIW, 28, 1, xtGuiColor("border", 1), xtGuiColor("base", 1)
         xtGuiText line tRow + 1 of pItems, tIX + pPadding, tY, tIW - pPadding, 28, "left", xtGuiColor("text", 1)
      else
         xtGuiText line tRow + 1 of pItems, tIX + pPadding, tY, tIW - pPadding, 28, "left", xtGuiColor("text", 0)
      end if
   end repeat
   if tBar then
      put pH - 2 into tTrackH
      put max(16, tTrackH * tVisible / tCount) into tThumbH
      put pY + 1 + pScroll / max(1, tRange) * (tTrackH - tThumbH) into tThumbY
      xtGuiRect pX + pW - 1 - 12, pY + 1, 12, tTrackH, 0, empty, xtGuiColor("base", 3)
      xtGuiRect pX + pW - 1 - 12 + 1, tThumbY, 10, tThumbH, 0, empty, xtGuiColor("text", 0)
   end if
end xtGuiListView
