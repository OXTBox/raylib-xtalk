script "models_bone_socket"
-- ===========================================================================================
-- models_bone_socket: our xTalk version of the raylib example "models_bone_socket" (models/models_bone_socket.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: the glTF green man with a hat, a sword and a shield held on "socket" bones, so they follow his animation.
-- Keys: T/G switch the animation, F/H turn him, 1/2/3 show or hide the hat, sword and shield; the mouse looks around.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py models_bone_socket
--
-- Original example: raylib [models] example "models_bone_socket"
--   Copyright (c) 2024-2025 iP (@ipzaur), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib models bone socket - Esc in the raylib window ends it"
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

local sCamera, sChar, sCharMesh, sCharMat, sEquip, sEquipMesh, sEquipMat, sShow, sSocket, sBindRot
local sFirst, sCount, sIndex, sFrame, sAngle

on xtExSetup
   local tAnims, tBones, i, tNames
   xt3d_InitWindow 800, 450, "raylib [models] example - bone socket (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(5, 5, 5, 0, 2, 0, 0, 1, 0, 45, 0) into sCamera
   put xt3d_LoadModel(xtExResource("models/gltf/greenman.glb")) into sChar
   put xt3d_ModelGetMesh(sChar, 0) into sCharMesh        -- characterModel.meshes[0]
   put xt3d_ModelGetMaterial(sChar, 1) into sCharMat     -- characterModel.materials[1]
   put "hat,sword,shield" into tNames   -- index 1 hat (BONE_SOCKET_HAT), 2 right hand, 3 left hand
   repeat with i = 1 to 3
      put xt3d_LoadModel(xtExResource("models/gltf/greenman_" & item i of tNames & ".glb")) into sEquip[i]
      put xt3d_ModelGetMesh(sEquip[i], 0) into sEquipMesh[i]
      put xt3d_ModelGetMaterial(sEquip[i], 1) into sEquipMat[i]
      put true into sShow[i]
   end repeat
   put xt3d_LoadModelAnimations(xtExResource("models/gltf/greenman.glb")) into tAnims   -- first handle, count
   put item 1 of tAnims into sFirst
   put item 2 of tAnims into sCount
   put 0 into sIndex
   put 0 into sFrame
   put 0 into sAngle
   -- the bones of the sockets (0-based; -1 when the model has no such bone)
   put "socket_hat,socket_hand_R,socket_hand_L" into tNames
   put xt3d_ModelBones(sChar) into tBones   -- a line a bone: name,parent
   repeat with i = 1 to 3
      put -1 into sSocket[i]
      put "0,0,0,1" into sBindRot[i]
   end repeat
   repeat with i = 1 to the number of lines of tBones
      get itemOffset(item 1 of line i of tBones, tNames)
      if it > 0 and item 1 of line i of tBones is item it of tNames then
         put i - 1 into sSocket[it]
         put item 4 to 7 of xt3d_ModelBindPose(sChar, i - 1) into sBindRot[it]   -- skeleton.bindPose[bone].rotation
      end if
   end repeat
   xt3d_DisableCursor   -- limit the cursor to relative movement inside the window
end xtExSetup

on xtExUpdate
   xt3d_UpdateCamera sCamera, kThirdPerson
   -- rotate the character
   if xt3d_IsKeyDown(70) then   -- KEY_F
      put (sAngle + 1) mod 360 into sAngle
   else if xt3d_IsKeyDown(72) then   -- KEY_H
      put (360 + sAngle - 1) mod 360 into sAngle
   end if
   -- select the animation
   if sCount > 0 then
      if xt3d_IsKeyPressed(84) then   -- KEY_T
         put (sIndex + 1) mod sCount into sIndex
      else if xt3d_IsKeyPressed(71) then   -- KEY_G
         put (sIndex + sCount - 1) mod sCount into sIndex
      end if
   end if
   -- show or hide the equipment
   if xt3d_IsKeyPressed(49) then put not sShow[1] into sShow[1]   -- KEY_ONE: hat
   if xt3d_IsKeyPressed(50) then put not sShow[2] into sShow[2]   -- KEY_TWO: sword
   if xt3d_IsKeyPressed(51) then put not sShow[3] into sShow[3]   -- KEY_THREE: shield
   if sCount < 1 then exit xtExUpdate
   put (sFrame + 1) mod max(1, item -1 of xt3d_ModelAnimationInfo(sFirst + sIndex)) into sFrame   -- name,bones,keyframes
   xt3d_UpdateModelAnimation sChar, sFirst + sIndex, sFrame
end xtExUpdate

on xtExDraw
   local tChar, tPose, tRot, tM, i
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   -- the character, turned by sAngle about the up axis (its position is 0,0,0)
   put xtMathMatrixMultiply(xtMathQuaternionToMatrix(xtMathQuaternionFromAxisAngle("0,1,0", sAngle * pi / 180)), \
         xtMathMatrixTranslate(0, 0, 0)) into tChar
   xtExDrawMeshMatrix sCharMesh, sCharMat, tChar
   -- the equipment on its socket bones
   repeat with i = 1 to 3
      if not sShow[i] or sSocket[i] < 0 or sCount < 1 then next repeat
      put xt3d_ModelAnimationPose(sFirst + sIndex, sFrame, sSocket[i]) into tPose   -- keyframePoses[frame][bone]
      if tPose is empty then next repeat
      -- the socket's turn: the bone now against the same bone in the bind pose
      put xtMathQuaternionMultiply(item 4 to 7 of tPose, xtMathQuaternionInvert(sBindRot[i])) into tRot
      put xtMathQuaternionToMatrix(tRot) into tM
      -- moved to the socket's place in this frame, then by the character's own transform
      put xtMathMatrixMultiply(tM, xtMathMatrixTranslate(item 1 of tPose, item 2 of tPose, item 3 of tPose)) into tM
      put xtMathMatrixMultiply(tM, tChar) into tM
      xtExDrawMeshMatrix sEquipMesh[i], sEquipMat[i], tM
   end repeat
   xt3d_DrawGrid 10, 1
   xt3d_EndMode3D
   xt3d_DrawText "Use the T/G to switch animation", 10, 10, 20, 130,130,130,255   -- GRAY
   xt3d_DrawText "Use the F/H to rotate character left/right", 10, 35, 20, 130,130,130,255
   xt3d_DrawText "Use the 1,2,3 to toggle shown of hat, sword and shield", 10, 60, 20, 130,130,130,255
end xtExDraw

-- DrawMesh with a matrix held as 16 numbers m0..m15
on xtExDrawMeshMatrix pMesh, pMat, m
   xt3d_DrawMesh pMesh, pMat, item 1 of m, item 2 of m, item 3 of m, item 4 of m, item 5 of m, item 6 of m, \
         item 7 of m, item 8 of m, item 9 of m, item 10 of m, item 11 of m, item 12 of m, item 13 of m, \
         item 14 of m, item 15 of m, item 16 of m
end xtExDrawMeshMatrix

on xtExFree
   local i
   xt3d_EnableCursor
   if sCount > 0 then xt3d_UnloadModelAnimations sFirst
   if sChar > 0 then xt3d_UnloadModel sChar   -- the mesh and material handles were copies: not unloaded
   repeat with i = 1 to 3
      if sEquip[i] > 0 then xt3d_UnloadModel sEquip[i]
      put 0 into sEquip[i]
   end repeat
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sCount
   put 0 into sChar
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

-------------------------------------------------------------------------- raymath (shared part)

-- raylib's raymath.h, the pieces the skeleton examples need, in xTalk with raymath's own formulas.
-- Matrices are 16 numbers m0..m15 (raylib's field order, as xt3d_ModelGetTransform gives them and
-- xt3d_DrawMesh / xt3d_ModelSetBoneMatrix take them); quaternions x,y,z,w; vectors x,y,z.
-- tools/make_example_xt.py adds this part to an example that calls xtMath...

-- raymath's MatrixMultiply(left, right): left is applied first
function xtMathMatrixMultiply pL, pR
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
   delete char -1 of tOut
   return tOut
end xtMathMatrixMultiply

-- raymath's MatrixTranslate
function xtMathMatrixTranslate x, y, z
   return 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, x, y, z, 1
end xtMathMatrixTranslate

-- raymath's MatrixScale
function xtMathMatrixScale x, y, z
   return x, 0, 0, 0, 0, y, 0, 0, 0, 0, z, 0, 0, 0, 0, 1
end xtMathMatrixScale

-- raymath's MatrixInvert (the matrix as raylib keeps it)
function xtMathMatrixInvert m
   local a00, a01, a02, a03, a10, a11, a12, a13, a20, a21, a22, a23, a30, a31, a32, a33
   local b00, b01, b02, b03, b04, b05, b06, b07, b08, b09, b10, b11, tInv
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
   put b00 * b11 - b01 * b10 + b02 * b09 + b03 * b08 - b04 * b07 + b05 * b06 into tInv
   -- raymath divides anyway (infinity); LiveCode cannot divide by 0, so a flat matrix gives the identity
   if tInv = 0 then return 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1
   put 1 / tInv into tInv
   return (a11 * b11 - a12 * b10 + a13 * b09) * tInv, (-a01 * b11 + a02 * b10 - a03 * b09) * tInv, \
         (a31 * b05 - a32 * b04 + a33 * b03) * tInv, (-a21 * b05 + a22 * b04 - a23 * b03) * tInv, \
         (-a10 * b11 + a12 * b08 - a13 * b07) * tInv, (a00 * b11 - a02 * b08 + a03 * b07) * tInv, \
         (-a30 * b05 + a32 * b02 - a33 * b01) * tInv, (a20 * b05 - a22 * b02 + a23 * b01) * tInv, \
         (a10 * b10 - a11 * b08 + a13 * b06) * tInv, (-a00 * b10 + a01 * b08 - a03 * b06) * tInv, \
         (a30 * b04 - a31 * b02 + a33 * b00) * tInv, (-a20 * b04 + a21 * b02 - a23 * b00) * tInv, \
         (-a10 * b09 + a11 * b07 - a12 * b06) * tInv, (a00 * b09 - a01 * b07 + a02 * b06) * tInv, \
         (-a30 * b03 + a31 * b01 - a32 * b00) * tInv, (a20 * b03 - a21 * b01 + a22 * b00) * tInv
end xtMathMatrixInvert

-- raymath's QuaternionToMatrix
function xtMathQuaternionToMatrix q
   local x, y, z, w, qxx, qyy, qzz, qxz, qxy, qyz, qwx, qwy, qwz
   put item 1 of q into x
   put item 2 of q into y
   put item 3 of q into z
   put item 4 of q into w
   put x * x into qxx
   put y * y into qyy
   put z * z into qzz
   put x * z into qxz
   put x * y into qxy
   put y * z into qyz
   put w * x into qwx
   put w * y into qwy
   put w * z into qwz
   return 1 - 2 * (qyy + qzz), 2 * (qxy + qwz), 2 * (qxz - qwy), 0, \
         2 * (qxy - qwz), 1 - 2 * (qxx + qzz), 2 * (qyz + qwx), 0, \
         2 * (qxz + qwy), 2 * (qyz - qwx), 1 - 2 * (qxx + qyy), 0, \
         0, 0, 0, 1
end xtMathQuaternionToMatrix

-- raymath's QuaternionMultiply(q1, q2)
function xtMathQuaternionMultiply pA, pB
   local qax, qay, qaz, qaw, qbx, qby, qbz, qbw
   put item 1 of pA into qax
   put item 2 of pA into qay
   put item 3 of pA into qaz
   put item 4 of pA into qaw
   put item 1 of pB into qbx
   put item 2 of pB into qby
   put item 3 of pB into qbz
   put item 4 of pB into qbw
   return qax * qbw + qaw * qbx + qay * qbz - qaz * qby, qay * qbw + qaw * qby + qaz * qbx - qax * qbz, \
         qaz * qbw + qaw * qbz + qax * qby - qay * qbx, qaw * qbw - qax * qbx - qay * qby - qaz * qbz
end xtMathQuaternionMultiply

-- raymath's QuaternionInvert
function xtMathQuaternionInvert q
   local tLenSq, tInv
   put (item 1 of q) ^ 2 + (item 2 of q) ^ 2 + (item 3 of q) ^ 2 + (item 4 of q) ^ 2 into tLenSq
   if tLenSq = 0 then return q
   put 1 / tLenSq into tInv
   return -(item 1 of q) * tInv, -(item 2 of q) * tInv, -(item 3 of q) * tInv, (item 4 of q) * tInv
end xtMathQuaternionInvert

-- raymath's QuaternionNormalize
function xtMathQuaternionNormalize q
   local tLen
   put sqrt((item 1 of q) ^ 2 + (item 2 of q) ^ 2 + (item 3 of q) ^ 2 + (item 4 of q) ^ 2) into tLen
   if tLen = 0 then put 1 into tLen
   return (item 1 of q) / tLen, (item 2 of q) / tLen, (item 3 of q) / tLen, (item 4 of q) / tLen
end xtMathQuaternionNormalize

-- raymath's QuaternionFromAxisAngle (angle in radians)
function xtMathQuaternionFromAxisAngle pAxis, pAngle
   local tLen, s, c
   put sqrt((item 1 of pAxis) ^ 2 + (item 2 of pAxis) ^ 2 + (item 3 of pAxis) ^ 2) into tLen
   if tLen = 0 then return 0, 0, 0, 1
   put pAngle * 0.5 into pAngle
   put sin(pAngle) into s
   put cos(pAngle) into c
   return xtMathQuaternionNormalize((item 1 of pAxis) / tLen * s & "," & (item 2 of pAxis) / tLen * s & "," & \
         (item 3 of pAxis) / tLen * s & "," & c)
end xtMathQuaternionFromAxisAngle

-- raymath's QuaternionSlerp (QuaternionNlerp when the two are close)
function xtMathQuaternionSlerp pA, pB, pAmount
   local tCos, tHalf, tSin, tRa, tRb, i, tOut
   put (item 1 of pA) * (item 1 of pB) + (item 2 of pA) * (item 2 of pB) + \
         (item 3 of pA) * (item 3 of pB) + (item 4 of pA) * (item 4 of pB) into tCos
   if tCos < 0 then
      repeat with i = 1 to 4
         put -(item i of pB) into item i of pB
      end repeat
      put -tCos into tCos
   end if
   if abs(tCos) >= 1 then return pA
   if tCos > 0.95 then
      repeat with i = 1 to 4
         put (item i of pA) + pAmount * ((item i of pB) - (item i of pA)) & "," after tOut
      end repeat
      delete char -1 of tOut
      return xtMathQuaternionNormalize(tOut)
   end if
   put acos(tCos) into tHalf
   put sqrt(1 - tCos * tCos) into tSin
   if abs(tSin) < 0.000001 then
      put 0.5 into tRa
      put 0.5 into tRb
   else
      put sin((1 - pAmount) * tHalf) / tSin into tRa
      put sin(pAmount * tHalf) / tSin into tRb
   end if
   repeat with i = 1 to 4
      put (item i of pA) * tRa + (item i of pB) * tRb & "," after tOut
   end repeat
   delete char -1 of tOut
   return tOut
end xtMathQuaternionSlerp

-- raymath's Vector3Lerp
function xtMathVector3Lerp pA, pB, pAmount
   return (item 1 of pA) + pAmount * ((item 1 of pB) - (item 1 of pA)), \
         (item 2 of pA) + pAmount * ((item 2 of pB) - (item 2 of pA)), \
         (item 3 of pA) + pAmount * ((item 3 of pB) - (item 3 of pA))
end xtMathVector3Lerp

-- a pose (10 numbers: translation, rotation, scale, as xt3d_ModelBindPose gives) as a matrix:
-- MatrixScale * QuaternionToMatrix * MatrixTranslate, the order raylib builds a bone matrix in
function xtMathPoseMatrix pPose
   return xtMathMatrixMultiply(xtMathMatrixMultiply(xtMathMatrixScale(item 8 of pPose, item 9 of pPose, item 10 of pPose), \
         xtMathQuaternionToMatrix(item 4 to 7 of pPose)), xtMathMatrixTranslate(item 1 of pPose, item 2 of pPose, item 3 of pPose))
end xtMathPoseMatrix
