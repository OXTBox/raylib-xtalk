script "textures_portal_window"
-- ===========================================================================================
-- textures_portal_window: our xTalk version of the raylib example "textures_portal_window" (textures/textures_portal_window.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a golden arch that is a window into another place 60 units away: that place is drawn into a texture with an off-centre projection built for the arch (rlgl's projection and modelview matrices), then laid on the arch as a quad.
-- Keys: mouse looks around, W A S D move (free camera; the pointer is captured, Esc gives it back).
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py textures_portal_window
--
-- Original example: raylib [textures] example "textures_portal_window"
--   Copyright (c) 2025 PanicTitan (@PanicTitan), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib textures portal window - Esc in the raylib window ends it"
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

constant kFree = 1   -- CAMERA_FREE

local sCamera, sPortal, sPortalTex, sPortalId

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [textures] example - portal window (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(0, 2.5, 7, 0, 1.8, 0, 0, 1, 0, 45, 0) into sCamera
   put xt3d_LoadRenderTexture(480, 640) into sPortal
   put xt3d_RenderTextureGetTexture(sPortal) into sPortalTex
   put item 1 of xt3d_TextureInfo(sPortalTex) into sPortalId   -- texture.id, for rlSetTexture
   xt3d_DisableCursor
end xtExSetup

-- small raymath pieces on "x,y,z" vectors
function xtSub a, b
   return item 1 of a - item 1 of b & "," & item 2 of a - item 2 of b & "," & item 3 of a - item 3 of b
end xtSub

function xtAdd a, b
   return item 1 of a + item 1 of b & "," & item 2 of a + item 2 of b & "," & item 3 of a + item 3 of b
end xtAdd

function xtDot a, b
   return item 1 of a * item 1 of b + item 2 of a * item 2 of b + item 3 of a * item 3 of b
end xtDot

function xtNorm a
   local tLen
   put sqrt(xtDot(a, a)) into tLen
   if tLen = 0 then return a
   return item 1 of a / tLen & "," & item 2 of a / tLen & "," & item 3 of a / tLen
end xtNorm

function xtCross a, b
   return item 2 of a * item 3 of b - item 3 of a * item 2 of b & "," & \
          item 3 of a * item 1 of b - item 1 of a * item 3 of b & "," & \
          item 1 of a * item 2 of b - item 2 of a * item 1 of b
end xtCross

-- raymath's MatrixLookAt as m0..m15
function xtLookAt pEye, pAt, pUp
   local vz, vx, vy
   put xtNorm(xtSub(pEye, pAt)) into vz
   put xtNorm(xtCross(pUp, vz)) into vx
   put xtCross(vz, vx) into vy
   return item 1 of vx & "," & item 1 of vy & "," & item 1 of vz & ",0," & \
          item 2 of vx & "," & item 2 of vy & "," & item 2 of vz & ",0," & \
          item 3 of vx & "," & item 3 of vy & "," & item 3 of vz & ",0," & \
          -xtDot(vx, pEye) & "," & -xtDot(vy, pEye) & "," & -xtDot(vz, pEye) & ",1"
end xtLookAt

-- raylib's BeginPortalMode3D: a projection whose frustum passes through the window's corners (an off-centre
-- frustum, as if the window were the screen), and a camera looking straight through the window's plane
command xtBeginPortal eye, bl, br, tl, pNear, pFar
   local tRight, tUp, tNormal, toBL, toBR, toTL, tDist, s, l, r, b, t, rl, tb, fn, m
   put xtNorm(xtSub(br, bl)) into tRight
   put xtNorm(xtSub(tl, bl)) into tUp
   put xtNorm(xtCross(tRight, tUp)) into tNormal
   put xtSub(bl, eye) into toBL
   put xtSub(br, eye) into toBR
   put xtSub(tl, eye) into toTL
   put max(0.01, -xtDot(toBL, tNormal)) into tDist   -- keep the eye from crossing the window plane
   put pNear / tDist into s
   put xtDot(tRight, toBL) * s into l
   put xtDot(tRight, toBR) * s into r
   put xtDot(tUp, toBL) * s into b
   put xtDot(tUp, toTL) * s into t
   xt3d_rlDrawRenderBatchActive
   xt3d_rlMatrixMode 5889   -- RL_PROJECTION (0x1701)
   xt3d_rlPushMatrix
   -- raymath's MatrixFrustum(l, r, b, t, near, far), m0..m15
   put r - l into rl
   put t - b into tb
   put pFar - pNear into fn
   xt3d_rlSetMatrixProjection pNear * 2 / rl, 0, 0, 0, 0, pNear * 2 / tb, 0, 0, \
         (r + l) / rl, (t + b) / tb, -(pFar + pNear) / fn, -1, 0, 0, -(pFar * pNear * 2) / fn, 0
   xt3d_rlMatrixMode 5888   -- RL_MODELVIEW (0x1700)
   xt3d_rlLoadIdentity
   put xtLookAt(eye, xtSub(eye, tNormal), tUp) into m
   xt3d_rlMultMatrixf item 1 of m, item 2 of m, item 3 of m, item 4 of m, item 5 of m, item 6 of m, item 7 of m, \
         item 8 of m, item 9 of m, item 10 of m, item 11 of m, item 12 of m, item 13 of m, item 14 of m, item 15 of m, item 16 of m
   xt3d_rlEnableDepthTest
end xtBeginPortal

command xtEndPortal
   xt3d_rlDrawRenderBatchActive
   xt3d_rlMatrixMode 5889   -- RL_PROJECTION
   xt3d_rlPopMatrix
   xt3d_rlMatrixMode 5888   -- RL_MODELVIEW
   xt3d_rlLoadIdentity
   xt3d_rlDisableDepthTest
end xtEndPortal

on xtExUpdate
   xt3d_UpdateCamera sCamera, kFree
end xtExUpdate

on xtExDraw
   local t, tCam, tOffset, tCore, i, a, p
   put xt3d_GetTime() into t
   put xt3d_CameraGet(sCamera) into tCam
   put "0,0,-60" into tOffset   -- portal B minus portal A
   -- dimension B, seen through the arch from where the camera stands (moved by the offset)
   xt3d_BeginTextureMode sPortal
   xt3d_ClearBackground 10,5,20,255
   xtBeginPortal xtAdd(item 1 to 3 of tCam, tOffset), xtAdd("-1.5,0,0", tOffset), xtAdd("1.5,0,0", tOffset), \
         xtAdd("-1.5,4,0", tOffset), 0.05, 100
   xt3d_DrawGrid 30, 0.8
   put xtAdd("0,0,-60", "0," & 2 + sin(t * 2.5) * 0.4 & ",-4") into tCore
   xt3d_DrawSphere item 1 of tCore, item 2 of tCore, item 3 of tCore, 1.2, 200,122,255,255   -- PURPLE
   xt3d_DrawSphereWires item 1 of tCore, item 2 of tCore, item 3 of tCore, 1.25, 16, 16, 255,0,255,255   -- MAGENTA
   repeat with i = 0 to 3
      put t * 1.5 + i * (pi / 2) into a
      put xtAdd("0,0,-60", sin(a) * 2.5 & "," & 2 + cos(t * 3 + i) * 0.5 & "," & -4 + cos(a) * 2.5) into p
      xt3d_DrawCube item 1 of p, item 2 of p, item 3 of p, 0.5, 0.5, 0.5, 0,158,47,255   -- LIME
      xt3d_DrawCubeWires item 1 of p, item 2 of p, item 3 of p, 0.52, 0.52, 0.52, 0,117,44,255   -- DARKGREEN
   end repeat
   xtEndPortal
   xt3d_EndTextureMode

   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xt3d_DrawGrid 20, 1
   xt3d_DrawCube -3.5, 2, 0, 0.8, 4, 0.8, 80,80,80,255        -- DARKGRAY pillars, ORANGE edges
   xt3d_DrawCubeWires -3.5, 2, 0, 0.8, 4, 0.8, 255,161,0,255
   xt3d_DrawCube 3.5, 2, 0, 0.8, 4, 0.8, 80,80,80,255
   xt3d_DrawCubeWires 3.5, 2, 0, 0.8, 4, 0.8, 255,161,0,255
   xt3d_DrawCubeWires 0, 2, 0, 3.2, 4.2, 0.2, 255,203,0,255     -- GOLD arch
   xt3d_DrawCube 0, 0.05, 0, 3.4, 0.1, 0.6, 190,33,55,255       -- MAROON step
   xt3d_DrawCube 0, 2, -0.05, 3.1, 4.1, 0.05, 190,33,55,255     -- MAROON back of the window
   -- the window: dimension B's picture on a quad in the arch
   xt3d_rlSetTexture sPortalId
   xt3d_rlBegin 7   -- RL_QUADS
   xt3d_rlColor4ub 255, 255, 255, 255
   xt3d_rlNormal3f 0, 0, 1
   xt3d_rlTexCoord2f 0, 0
   xt3d_rlVertex3f -1.5, 0, 0
   xt3d_rlTexCoord2f 1, 0
   xt3d_rlVertex3f 1.5, 0, 0
   xt3d_rlTexCoord2f 1, 1
   xt3d_rlVertex3f 1.5, 4, 0
   xt3d_rlTexCoord2f 0, 1
   xt3d_rlVertex3f -1.5, 4, 0
   xt3d_rlEnd
   xt3d_rlSetTexture 0
   xt3d_EndMode3D
   xt3d_DrawRectangle 15, 15, 520, 100, 0,0,0,191   -- Fade(BLACK, 0.75)
   xt3d_DrawRectangleLines 15, 15, 520, 100, 255,203,0,255
   xt3d_DrawText "PORTAL WINDOW", 28, 25, 20, 255,203,0,255
   xt3d_DrawText "Look through the golden arch into Dimension B", 28, 52, 20, 245,245,245,255
   xt3d_DrawText "Controls: Mouse to look | WASD to move", 28, 80, 20, 130,130,130,255
end xtExDraw

on xtExFree
   xt3d_EnableCursor
   if sPortal > 0 then xt3d_UnloadRenderTexture sPortal
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sPortal
   put 0 into sCamera
end xtExFree
