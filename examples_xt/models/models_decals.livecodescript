script "models_decals"
-- ===========================================================================================
-- models_decals: our xTalk version of the raylib example "models_decals" (models/models_decals.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: raylib logos stuck onto a character model where you click: the triangles near the spot are cut out by a small box and made into a mesh of their own (GenMeshDecal, in xTalk); a see-through green box shows where the next one goes; the vertex and triangle count of every decal on the right.
-- Keys: left click on the model: a decal; right drag: orbit the camera; Hide Model / Clear Decals buttons.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py models_decals
--
-- Original example: raylib [models] example "models_decals"
--   Copyright (c) 2025 JP Mortiboys (@themushroompirates) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib models decals - Esc in the raylib window ends it"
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

local sCamera, sModel, sTexture, sCube, sTexDecal, sBox, sDecalSize, sShowModel, sDecals, sDecalCount, sDecalInfo
local sV, sNoIdx, sTriCount, sBaseVerts, sBaseTris, sHit

on xtExSetup
   local tImage, tB, tSize, tInfo
   xt3d_SetConfigFlags 32   -- FLAG_MSAA_4X_HINT
   xt3d_InitWindow 800, 450, "raylib [models] example - decals (xTalk)"
   xt3d_ClearWindowState 128
   -- the character and its skin
   put xt3d_LoadModel(xtExResource("models/obj/character.obj")) into sModel   -- kenney.nl
   put xt3d_LoadTexture(xtExResource("models/obj/character_diffuse.png")) into sTexture
   xt3d_SetTextureFilter sTexture, 1   -- TEXTURE_FILTER_BILINEAR
   xt3d_ModelSetMaterialTexture sModel, 0, 0, sTexture
   put xt3d_GetMeshBoundingBox(xt3d_ModelGetMesh(sModel, 0)) into sBox
   put sBox into tB
   xtExReadModel
   put min(abs(item 4 of tB - item 1 of tB), abs(item 5 of tB - item 2 of tB), abs(item 6 of tB - item 3 of tB)) into tSize
   if tSize = 0 then put 1 into tSize   -- the model is not there: keep the camera off its target
   put xt3d_CameraCreate(0, item 5 of tB * 1.2, tSize * 3, (item 1 of tB + item 4 of tB) / 2, (item 2 of tB + item 5 of tB) / 2, \
         (item 3 of tB + item 6 of tB) / 2, 0, 1.6, 0, 45, 0) into sCamera
   put tSize * 0.25 into sDecalSize
   put xt3d_LoadModelFromMesh(xt3d_GenMeshCube(sDecalSize, sDecalSize, sDecalSize)) into sCube
   xt3d_ModelSetMaterialColor sCube, 0, 0, 0,158,47,255   -- LIME
   -- the decal picture: raylib's logo at a quarter size
   put xt3d_LoadImage(xtExResource("raylib_logo.png")) into tImage
   put xt3d_ImageInfo(tImage) into tInfo   -- width,height,mipmaps,format
   xt3d_ImageResizeNN tImage, item 1 of tInfo div 4, item 2 of tInfo div 4
   put xt3d_LoadTextureFromImage(tImage) into sTexDecal
   xt3d_UnloadImage tImage
   xt3d_SetTextureFilter sTexDecal, 1
   put true into sShowModel
   put 0 into sDecalCount
end xtExSetup

-- every mesh of the model as one list of triangles (raylib's GenMeshDecal walks every mesh), read once
command xtExReadModel
   local m, tMesh, tInfo, tV, tIdx, tAll, k, n, i
   put 0 into sBaseVerts
   put 0 into sBaseTris
   put 0 into n
   repeat with m = 0 to item 1 of xt3d_ModelInfo(sModel) - 1   -- meshCount,materialCount,boneCount
      put xt3d_ModelGetMesh(sModel, m) into tMesh
      put xt3d_MeshInfo(tMesh) into tInfo   -- vertexCount,triangleCount,indexed
      add item 1 of tInfo to sBaseVerts
      add item 2 of tInfo to sBaseTris
      put xt3d_MeshGetArray(tMesh, "vertices") into tV
      split tV by comma
      if item 3 of tInfo is 1 then
         -- indexed: each triangle's corners written out
         put xt3d_MeshGetArray(tMesh, "indices") into tIdx
         repeat for each item k in tIdx
            repeat with i = 1 to 3
               add 1 to n
               put tV[k * 3 + i] into tAll[n]
            end repeat
         end repeat
      else
         repeat with k = 1 to item 1 of tInfo * 3
            add 1 to n
            put tV[k] into tAll[n]
         end repeat
      end if
   end repeat
   put tAll into sV
   put n div 9 into sTriCount
   put empty into sNoIdx
end xtExReadModel

on xtExUpdate
   local tRay, tBox, tSplat, tMesh
   if xt3d_IsMouseButtonDown(1) then xt3d_UpdateCamera sCamera, kThirdPerson   -- MOUSE_BUTTON_RIGHT
   -- the closest point the mouse ray hits on the model (the box first, then the meshes)
   put "0" into sHit
   put xt3d_GetScreenToWorldRay(xt3d_GetMouseX(), xt3d_GetMouseY(), sCamera) into tRay
   put xt3d_GetRayCollisionBox(item 1 of tRay, item 2 of tRay, item 3 of tRay, item 4 of tRay, item 5 of tRay, item 6 of tRay, \
         item 1 of sBox, item 2 of sBox, item 3 of sBox, item 4 of sBox, item 5 of sBox, item 6 of sBox) into tBox
   if item 1 of tBox is 1 and sDecalCount < kMaxDecals then
      put xt3d_GetRayCollisionModel(item 1 of tRay, item 2 of tRay, item 3 of tRay, item 4 of tRay, item 5 of tRay, item 6 of tRay, sModel) into sHit
   end if
   -- a decal at the hit point
   if item 1 of sHit is 1 and xt3d_IsMouseButtonPressed(0) and sDecalCount < kMaxDecals then
      -- the transformation that projects the decal, spun around a bit
      put xtDecalLookAt(item 3 to 5 of sHit, xtDecalAdd(item 3 to 5 of sHit, item 6 to 8 of sHit), "0,1,0") into tSplat
      put xtDecalMatMul(tSplat, xtDecalRotateZ(xt3d_GetRandomValue(-180, 180))) into tSplat
      put xtDecalMesh(sV, sNoIdx, sTriCount, tSplat, sDecalSize, 0.01) into tMesh
      if tMesh > 0 then
         put xt3d_LoadModelFromMesh(tMesh) into sDecals[sDecalCount]
         xt3d_ModelSetMaterialTexture sDecals[sDecalCount], 0, 0, sTexDecal
         xt3d_ModelSetMaterialColor sDecals[sDecalCount], 0, 0, 245,245,245,255   -- RAYWHITE
         put xt3d_MeshInfo(tMesh) into sDecalInfo[sDecalCount]   -- (asked once: each ModelGetMesh makes a new handle)
         add 1 to sDecalCount
      end if
   end if
end xtExUpdate

-- this example's own button: grey, light grey under the mouse, true the frame it is clicked
function xtExButton pX, pY, pW, pH, pLabel
   local tOver, tW
   put xt3d_CheckCollisionPointRec(xt3d_GetMouseX(), xt3d_GetMouseY(), pX, pY, pW, pH) into tOver
   if tOver then
      xt3d_DrawRectangle pX, pY, pW, pH, 200,200,200,255   -- LIGHTGRAY
   else
      xt3d_DrawRectangle pX, pY, pW, pH, 130,130,130,255   -- GRAY
   end if
   xt3d_DrawRectangleLinesEx pX, pY, pW, pH, 2, 80,80,80,255   -- DARKGRAY
   put xt3d_MeasureText(pLabel, 10) into tW
   xt3d_DrawText pLabel, trunc(pX + pW * 0.5 - tW * 0.5), trunc(pY + pH * 0.5 - 5), 10, 80,80,80,255
   return tOver and xt3d_IsMouseButtonPressed(0)
end xtExButton

on xtExDraw
   local i, tInv, y, x0, x1, x2, tVerts, tTris, tLabel
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   if sShowModel then xt3d_DrawModel sModel, 0, 0, 0, 1, 255,255,255,255
   repeat with i = 0 to sDecalCount - 1
      xt3d_DrawModel sDecals[i], 0, 0, 0, 1, 255,255,255,255
   end repeat
   -- the box for the decal, where the mouse is
   if item 1 of sHit is 1 then
      put xtDecalInvert(xtDecalLookAt(item 3 to 5 of sHit, xtDecalAdd(item 3 to 5 of sHit, item 6 to 8 of sHit), "0,1,0")) into tInv
      xt3d_ModelSetTransform sCube, item 1 of tInv, item 2 of tInv, item 3 of tInv, item 4 of tInv, item 5 of tInv, item 6 of tInv, \
            item 7 of tInv, item 8 of tInv, item 9 of tInv, item 10 of tInv, item 11 of tInv, item 12 of tInv, \
            item 13 of tInv, item 14 of tInv, item 15 of tInv, item 16 of tInv
      xt3d_DrawModel sCube, 0, 0, 0, 1, 255,255,255,127   -- Fade(WHITE, 0.5)
   end if
   xt3d_DrawGrid 10, 10
   xt3d_EndMode3D
   -- the counts
   put 10 into y
   put 800 - 300 into x0
   put x0 + 100 into x1
   put x1 + 100 into x2
   xt3d_DrawText "Vertices", x1, y, 10, 0,158,47,255   -- LIME
   xt3d_DrawText "Triangles", x2, y, 10, 0,158,47,255
   add 15 to y
   put sBaseVerts into tVerts
   put sBaseTris into tTris
   xt3d_DrawText "Main model", x0, y, 10, 0,158,47,255
   xt3d_DrawText tVerts, x1, y, 10, 0,158,47,255
   xt3d_DrawText tTris, x2, y, 10, 0,158,47,255
   add 15 to y
   repeat with i = 0 to sDecalCount - 1
      if i = 20 then
         xt3d_DrawText "...", x0, y, 10, 0,158,47,255
         add 15 to y
      end if
      if i < 20 then
         xt3d_DrawText "Decal #" & i + 1, x0, y, 10, 0,158,47,255
         xt3d_DrawText item 1 of sDecalInfo[i], x1, y, 10, 0,158,47,255
         xt3d_DrawText item 2 of sDecalInfo[i], x2, y, 10, 0,158,47,255
         add 15 to y
      end if
      add item 1 of sDecalInfo[i] to tVerts
      add item 2 of sDecalInfo[i] to tTris
   end repeat
   xt3d_DrawText "TOTAL", x0, y, 10, 0,158,47,255
   xt3d_DrawText tVerts, x1, y, 10, 0,158,47,255
   xt3d_DrawText tTris, x2, y, 10, 0,158,47,255
   xt3d_DrawText "Hold RMB to move camera", 10, 430, 10, 130,130,130,255   -- GRAY
   xt3d_DrawText "(c) Character model and texture from kenney.nl", 800 - 260, 450 - 20, 10, 130,130,130,255
   -- the buttons
   put "Show Model" into tLabel
   if sShowModel then put "Hide Model" into tLabel
   if xtExButton(10, 450 - 100, 100, 60, tLabel) then put not sShowModel into sShowModel
   if xtExButton(10 + 110, 450 - 100, 100, 60, "Clear Decals") then xtExClearDecals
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
   if sTexture > 0 then xt3d_UnloadTexture sTexture
   if sModel > 0 then xt3d_UnloadModel sModel
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sCube
   put 0 into sTexDecal
   put 0 into sTexture
   put 0 into sModel
   put 0 into sCamera
   put empty into sV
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
