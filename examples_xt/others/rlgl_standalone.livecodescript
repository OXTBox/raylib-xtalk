script "rlgl_standalone"
-- ===========================================================================================
-- rlgl_standalone: our xTalk version of the raylib example "rlgl_standalone" (others/rlgl_standalone.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a red cube with white edges on a grid and a dark bar, drawn with rlgl alone: no BeginDrawing, DrawCube or camera of raylib's, only rl calls (raylib's pseudo OpenGL 1.1 layer), matrices worked out in the script, and the frame shown with SwapScreenBuffer.
-- Keys: none.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py rlgl_standalone
--
-- Original example: raylib [others] example "rlgl_standalone"
--   Copyright (c) 2014-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib others rlgl standalone - Esc in the raylib window ends it"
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

-- (this example has its own xtExFrame: in its part below)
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

-- The C uses rlgl without the rest of raylib: it opens its own window with GLFW (glfwInit, glfwCreateWindow), then
-- rlLoadExtensions + rlglInit, and shows each frame with glfwSwapBuffers. The bridge lives inside raylib, and raylib
-- has ONE rlgl state: a second rlglInit would wreck raylib's own drawing. So here raylib's xt3d_InitWindow opens the
-- window (it runs rlLoadExtensions + rlglInit inside), and from there on the script does what the C does with rlgl
-- only: no BeginDrawing / EndDrawing, no DrawCube or DrawGrid (the C's own little versions, made of rlBegin /
-- rlVertex, are here in xTalk), no Camera3D (the matrices come from raymath's formulas in xTalk), and the frame is
-- shown with xt3d_SwapScreenBuffer + xt3d_PollInputEvents (glfwSwapBuffers + glfwPollEvents).
-- rlgl's numbers: RL_LINES 1, RL_TRIANGLES 4, RL_MODELVIEW 5888, RL_PROJECTION 5889.
constant kLines = 1
constant kTriangles = 4
constant kModelview = 5888
constant kProjection = 5889

local sCubeTris, sCubeLines

-- the frame of this example: rlgl only, then the swap (no EndDrawing)
on xtExFrame
   if sRunning is not true then exit xtExFrame
   if xt3d_WindowShouldClose() then
      xtExStop
      exit xtExFrame
   end if
   xtExUpdate
   xtExDraw
   xt3d_SwapScreenBuffer    -- glfwSwapBuffers
   xt3d_PollInputEvents     -- glfwPollEvents (Esc sets WindowShouldClose here)
   send "xtExFrame" to me in kFrameMS milliseconds
end xtExFrame

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [others] example - rlgl standalone (xTalk)"
   xt3d_ClearWindowState 128
   -- the C's rlgl set-up after rlglInit
   xt3d_rlViewport 0, 0, 800, 450
   xt3d_rlMatrixMode kProjection
   xt3d_rlLoadIdentity
   xt3d_rlOrtho 0, 800, 450, 0, 0.0, 1.0   -- top-left corner at 0,0
   xt3d_rlMatrixMode kModelview
   xt3d_rlLoadIdentity
   xt3d_rlClearColor 245, 245, 245, 255
   xt3d_rlEnableDepthTest
   put xtCubeTriangles(2, 2, 2) into sCubeTris
   put xtCubeLines(2, 2, 2) into sCubeLines
end xtExSetup

on xtExUpdate
end xtExUpdate

on xtExDraw
   local tProj, tView
   xt3d_rlClearScreenBuffers
   -- 3D: camera at 5,5,5 looking at 0,0,0, field of view 45 degrees
   put xtMatrixPerspective(45 * pi / 180, 800 / 450, 0.01, 1000) into tProj
   put xtMatrixLookAt("5,5,5", "0,0,0", "0,1,0") into tView
   xtSetModelview tView
   xtSetProjection tProj
   xtDrawCube "0,0,0", sCubeTris, 230, 41, 55, 255   -- RED
   xtDrawCube "0,0,0", sCubeLines, 245, 245, 245, 255   -- RAYWHITE (edges)
   xtDrawGrid 10, 1.0
   xt3d_rlDrawRenderBatchActive   -- draw the 3D batch with these matrices
   -- 2D: the matrices set by hand (the C's RLGL_SET_MATRIX_MANUALLY)
   xtSetProjection xtMatrixOrtho(0, 800, 450, 0, 0, 1)
   xtSetModelview "1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1"   -- MatrixIdentity
   xtDrawRectangleV 10, 10, 780, 20, 80, 80, 80, 255   -- DARKGRAY
   xt3d_rlDrawRenderBatchActive
end xtExDraw

on xtExFree
end xtExFree

-------------------------------------------------------------------------- the C's own drawing, in rlgl

command xtSetModelview m
   xt3d_rlSetMatrixModelview item 1 of m, item 2 of m, item 3 of m, item 4 of m, item 5 of m, item 6 of m, \
         item 7 of m, item 8 of m, item 9 of m, item 10 of m, item 11 of m, item 12 of m, item 13 of m, \
         item 14 of m, item 15 of m, item 16 of m
end xtSetModelview

command xtSetProjection m
   xt3d_rlSetMatrixProjection item 1 of m, item 2 of m, item 3 of m, item 4 of m, item 5 of m, item 6 of m, \
         item 7 of m, item 8 of m, item 9 of m, item 10 of m, item 11 of m, item 12 of m, item 13 of m, \
         item 14 of m, item 15 of m, item 16 of m
end xtSetProjection

-- the C's DrawRectangleV: two triangles
command xtDrawRectangleV pX, pY, pW, pH, r, g, b, a
   xt3d_rlBegin kTriangles
   xt3d_rlColor4ub r, g, b, a
   xt3d_rlVertexList 2, pX & "," & pY & "," & pX & "," & pY + pH & "," & pX + pW & "," & pY + pH & "," & \
         pX & "," & pY & "," & pX + pW & "," & pY + pH & "," & pX + pW & "," & pY
   xt3d_rlEnd
end xtDrawRectangleV

-- the C's DrawGrid: lines in two greys, the middle ones darker
command xtDrawGrid pSlices, pSpacing
   local tHalf, i, tA, tB
   put pSlices div 2 into tHalf
   xt3d_rlBegin kLines
   repeat with i = -tHalf to tHalf
      if i = 0 then
         xt3d_rlColor3f 0.5, 0.5, 0.5
      else
         xt3d_rlColor3f 0.75, 0.75, 0.75
      end if
      put i * pSpacing into tA
      put tHalf * pSpacing into tB
      xt3d_rlVertexList 3, tA & ",0," & -tB & "," & tA & ",0," & tB & "," & -tB & ",0," & tA & "," & tB & ",0," & tA
   end repeat
   xt3d_rlEnd
end xtDrawGrid

-- the C's DrawCube / DrawCubeWires: the vertex lists are worked out once (xtCubeTriangles / xtCubeLines)
command xtDrawCube pPos, pList, r, g, b, a
   xt3d_rlPushMatrix
   xt3d_rlTranslatef item 1 of pPos, item 2 of pPos, item 3 of pPos
   if the number of items of pList = 36 * 3 then
      xt3d_rlBegin kTriangles
   else
      xt3d_rlBegin kLines
   end if
   xt3d_rlColor4ub r, g, b, a
   xt3d_rlVertexList 3, pList
   xt3d_rlEnd
   xt3d_rlPopMatrix
end xtDrawCube

-- a corner of a w x h x l box: each of sx, sy, sz is -1 or 1
function xtCorner sx, sy, sz, w, h, l
   return sx * w / 2 & "," & sy * h / 2 & "," & sz * l / 2 & ","
end xtCorner

-- the C's 36 vertices, in its order (front, back, top, bottom, right, left)
function xtCubeTriangles w, h, l
   local tCorners, tOut, tC
   put "-1,-1,1 1,-1,1 -1,1,1  1,1,1 -1,1,1 1,-1,1  -1,-1,-1 -1,1,-1 1,-1,-1  1,1,-1 1,-1,-1 -1,1,-1  " & \
         "-1,1,-1 -1,1,1 1,1,1  1,1,-1 -1,1,-1 1,1,1  -1,-1,-1 1,-1,1 -1,-1,1  1,-1,-1 1,-1,1 -1,-1,-1  " & \
         "1,-1,-1 1,1,-1 1,1,1  1,-1,1 1,-1,-1 1,1,1  -1,-1,-1 -1,1,1 -1,1,-1  -1,-1,1 -1,1,1 -1,-1,-1" into tCorners
   repeat for each word tC in tCorners
      put xtCorner(item 1 of tC, item 2 of tC, item 3 of tC, w, h, l) after tOut
   end repeat
   delete char -1 of tOut
   return tOut
end xtCubeTriangles

-- the C's 24 line ends (12 edges)
function xtCubeLines w, h, l
   local tCorners, tOut, tC
   put "-1,-1,1 1,-1,1  1,-1,1 1,1,1  1,1,1 -1,1,1  -1,1,1 -1,-1,1  " & \
         "-1,-1,-1 1,-1,-1  1,-1,-1 1,1,-1  1,1,-1 -1,1,-1  -1,1,-1 -1,-1,-1  " & \
         "-1,1,1 -1,1,-1  1,1,1 1,1,-1  -1,-1,1 -1,-1,-1  1,-1,1 1,-1,-1" into tCorners
   repeat for each word tC in tCorners
      put xtCorner(item 1 of tC, item 2 of tC, item 3 of tC, w, h, l) after tOut
   end repeat
   delete char -1 of tOut
   return tOut
end xtCubeLines

-------------------------------------------------------------------------- raymath's matrices (16 numbers m0..m15)

-- MatrixPerspective(fovY in radians, aspect, near, far)
function xtMatrixPerspective pFovY, pAspect, pNear, pFar
   local tTop, tRight, m
   put pNear * tan(pFovY * 0.5) into tTop
   put tTop * pAspect into tRight
   put "0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0" into m
   put pNear * 2 / (tRight * 2) into item 1 of m   -- m0
   put pNear * 2 / (tTop * 2) into item 6 of m     -- m5
   put -(pFar + pNear) / (pFar - pNear) into item 11 of m   -- m10
   put -1 into item 12 of m                          -- m11
   put -(pFar * pNear * 2) / (pFar - pNear) into item 15 of m   -- m14
   return m
end xtMatrixPerspective

-- MatrixOrtho(left, right, bottom, top, near, far)
function xtMatrixOrtho pL, pR, pB, pT, pN, pF
   local m
   put "0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1" into m
   put 2 / (pR - pL) into item 1 of m
   put 2 / (pT - pB) into item 6 of m
   put -2 / (pF - pN) into item 11 of m
   put -(pL + pR) / (pR - pL) into item 13 of m
   put -(pT + pB) / (pT - pB) into item 14 of m
   put -(pF + pN) / (pF - pN) into item 15 of m
   return m
end xtMatrixOrtho

-- MatrixLookAt(eye, target, up)
function xtMatrixLookAt pEye, pTarget, pUp
   local vx, vy, vz
   put xtNormalize((item 1 of pEye) - (item 1 of pTarget), (item 2 of pEye) - (item 2 of pTarget), (item 3 of pEye) - (item 3 of pTarget)) into vz
   put xtCross(pUp, vz) into vx
   put xtNormalize(item 1 of vx, item 2 of vx, item 3 of vx) into vx
   put xtCross(vz, vx) into vy
   return item 1 of vx & "," & item 1 of vy & "," & item 1 of vz & ",0," & \
         item 2 of vx & "," & item 2 of vy & "," & item 2 of vz & ",0," & \
         item 3 of vx & "," & item 3 of vy & "," & item 3 of vz & ",0," & \
         -xtDot(vx, pEye) & "," & -xtDot(vy, pEye) & "," & -xtDot(vz, pEye) & ",1"
end xtMatrixLookAt

function xtNormalize x, y, z
   local tLen
   put sqrt(x * x + y * y + z * z) into tLen
   if tLen = 0 then return x & "," & y & "," & z
   return x / tLen & "," & y / tLen & "," & z / tLen
end xtNormalize

function xtCross pA, pB
   return (item 2 of pA) * (item 3 of pB) - (item 3 of pA) * (item 2 of pB) & "," & \
         (item 3 of pA) * (item 1 of pB) - (item 1 of pA) * (item 3 of pB) & "," & \
         (item 1 of pA) * (item 2 of pB) - (item 2 of pA) * (item 1 of pB)
end xtCross

function xtDot pA, pB
   return (item 1 of pA) * (item 1 of pB) + (item 2 of pA) * (item 2 of pB) + (item 3 of pA) * (item 3 of pB)
end xtDot
