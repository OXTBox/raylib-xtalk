script "raylib_opengl_interop"
-- ===========================================================================================
-- raylib_opengl_interop: our xTalk version of the raylib example "raylib_opengl_interop" (others/raylib_opengl_interop.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: raylib and plain OpenGL in one frame: 1000 red particles live in ONE vertex buffer and are drawn by a single glDrawArrays(GL_POINTS) call with raylib's camera matrix; each point swings left and right and changes size in its own shader.
-- Keys: none.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py raylib_opengl_interop
--
-- Original example: raylib [others] example "raylib_opengl_interop"
--   Copyright (c) 2021-2025 Stephan Soller (@arkanis) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib others raylib opengl interop - Esc in the raylib window ends it"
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

-- The C mixes raylib with plain OpenGL calls (glGenVertexArrays, glBufferData, glUseProgram, glUniform...,
-- glDrawArrays). A script cannot call OpenGL itself, so it goes through the bridge:
--   * rlgl's thin wrappers for the same GL calls: xt3d_rlLoadVertexArray / rlLoadVertexBuffer / rlSetVertexAttribute
--     (glGenVertexArrays, glBufferData, glVertexAttribPointer), xt3d_rlEnableShader (glUseProgram),
--     xt3d_rlSetUniform / rlSetUniformMatrix (glUniform1f, glUniform4fv, glUniformMatrix4fv)
--   * three plain OpenGL calls of the bridge (round 13): xt3d_glEnable / xt3d_glDisable / xt3d_glDrawArrays
-- As in the C: raylib's batch is flushed first (xt3d_rlDrawRenderBatchActive), then the GL work, then raylib again.
-- One difference: the C turns on attribute 0 (glEnableVertexAttribArray(0)), which works because vertexPosition
-- is usually attribute 0; here the shader's own location of vertexPosition is turned on.
constant kMaxParticles = 1000
constant kGlPoints = 0
constant kGlProgramPointSize = 34370   -- GL_PROGRAM_POINT_SIZE: the vertex shader sets each point's size
constant kRlFloat = 5126               -- RL_FLOAT (GL_FLOAT)
constant kUniformFloat = 0             -- SHADER_UNIFORM_FLOAT
constant kUniformVec4 = 3              -- SHADER_UNIFORM_VEC4

local sShader, sShaderId, sTimeLoc, sColorLoc, sMvpLoc, sPosLoc, sVao, sVbo, sColor

on xtExSetup
   local i, tData
   xt3d_InitWindow 800, 450, "raylib [others] example - OpenGL interoperatibility (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_LoadShader(xtExResource("shaders/glsl330/point_particle.vs"), xtExResource("shaders/glsl330/point_particle.fs")) into sShader
   put xt3d_ShaderGetId(sShader) into sShaderId
   put xt3d_GetShaderLocation(sShader, "currentTime") into sTimeLoc
   put xt3d_GetShaderLocation(sShader, "color") into sColorLoc
   put xt3d_GetShaderLocation(sShader, "mvp") into sMvpLoc   -- what LoadShader keeps in shader.locs[SHADER_LOC_MATRIX_MVP]
   put xt3d_GetShaderLocationAttrib(sShader, "vertexPosition") into sPosLoc
   -- every particle: x, y and its own period (packed into the 3 numbers of vertexPosition, as the C does)
   repeat with i = 1 to kMaxParticles
      put xt3d_GetRandomValue(20, 800 - 20) & "," & xt3d_GetRandomValue(50, 450 - 20) & "," & \
            xt3d_GetRandomValue(10, 30) / 10 & "," after tData
   end repeat
   delete char -1 of tData
   -- the vertex array: one buffer, one attribute of 3 floats
   put xt3d_rlLoadVertexArray() into sVao
   get xt3d_rlEnableVertexArray(sVao)
   put xt3d_rlLoadVertexBuffer(tData, false) into sVbo   -- static: the particles never change on the CPU
   xt3d_rlSetVertexAttribute sPosLoc, 3, kRlFloat, false, 0, 0
   xt3d_rlEnableVertexAttribute sPosLoc
   xt3d_rlDisableVertexArray
   put xt3d_ColorNormalize(255, 0, 0, 128) into sColor   -- red, half see-through, as 4 numbers 0..1
   xt3d_glEnable kGlProgramPointSize
   xt3d_SetTargetFPS 60
end xtExSetup

on xtExUpdate
end xtExUpdate

on xtExDraw
   local tMvp
   xt3d_ClearBackground 255,255,255,255   -- WHITE
   xt3d_DrawRectangle 10, 10, 210, 30, 190,33,55,255   -- MAROON
   xt3d_DrawText kMaxParticles && "particles in one vertex buffer", 20, 20, 10, 245,245,245,255   -- RAYWHITE
   xt3d_rlDrawRenderBatchActive   -- raylib draws what it has queued, so the GL work below comes after it

   -- plain OpenGL (through the bridge)
   xt3d_rlEnableShader sShaderId
   xt3d_rlSetUniform sTimeLoc, xt3d_GetTime(), kUniformFloat
   xt3d_rlSetUniform sColorLoc, sColor, kUniformVec4
   -- raylib's current modelview x projection, so raylib's cameras would move the particles too
   put xtMathMatrixMultiply(xt3d_rlGetMatrixModelview(), xt3d_rlGetMatrixProjection()) into tMvp
   xt3d_rlSetUniformMatrix sMvpLoc, item 1 of tMvp, item 2 of tMvp, item 3 of tMvp, item 4 of tMvp, \
         item 5 of tMvp, item 6 of tMvp, item 7 of tMvp, item 8 of tMvp, item 9 of tMvp, item 10 of tMvp, \
         item 11 of tMvp, item 12 of tMvp, item 13 of tMvp, item 14 of tMvp, item 15 of tMvp, item 16 of tMvp
   get xt3d_rlEnableVertexArray(sVao)
   xt3d_glDrawArrays kGlPoints, 0, kMaxParticles
   xt3d_rlDisableVertexArray
   xt3d_rlDisableShader

   xt3d_DrawFPS 800 - 100, 10
end xtExDraw

on xtExFree
   xt3d_glDisable kGlProgramPointSize
   xt3d_rlUnloadVertexBuffer sVbo
   xt3d_rlUnloadVertexArray sVao
   xt3d_UnloadShader sShader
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
