script "core_3d_camera_fps"
-- ===========================================================================================
-- core_3d_camera_fps: our xTalk version of the raylib example "core_3d_camera_fps" (core/core_3d_camera_fps.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a first-person body with speed, friction, jumping, crouching, head bob and lean (raymath in xTalk).
-- Keys: mouse look, WASD, Space = jump, Left Ctrl = crouch.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_3d_camera_fps
--
-- Original example: raylib [core] example "core_3d_camera_fps"
--   Copyright (c) 2025 Agnis Aldiņš (@nezvers), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core 3d camera fps - Esc in the raylib window ends it"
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

constant kGravity = 32, kMaxSpeed = 20, kCrouchSpeed = 5, kJumpForce = 12, kMaxAccel = 150
constant kFriction = 0.86, kAirDrag = 0.98, kControl = 15
constant kCrouchHeight = 0, kStandHeight = 1, kBottomHeight = 0.5, kSensitivity = 0.001
local sCamera, sPos, sVel, sDir, sGrounded   -- the body: x,y,z lists
local sLookX, sLookY, sHeadTimer, sWalkLerp, sHeadLerp, sLeanX, sLeanY, sFovy
local sCamPos, sCamTarget, sCamUp

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [core] example - 3d camera fps (xTalk)"
   xt3d_ClearWindowState 128   -- FLAG_WINDOW_HIDDEN off: make sure it shows
   put "0,0,0" into sPos
   put "0,0,0" into sVel
   put "0,0,0" into sDir
   put false into sGrounded
   put 0 into sLookX
   put 0 into sLookY
   put 0 into sHeadTimer
   put 0 into sWalkLerp
   put kStandHeight into sHeadLerp
   put 0 into sLeanX
   put 0 into sLeanY
   put 60 into sFovy
   put item 1 of sPos, item 2 of sPos + kBottomHeight + sHeadLerp, item 3 of sPos into sCamPos
   xtExUpdateCameraFPS
   put xt3d_CameraCreate(item 1 of sCamPos, item 2 of sCamPos, item 3 of sCamPos, \
         item 1 of sCamTarget, item 2 of sCamTarget, item 3 of sCamTarget, \
         item 1 of sCamUp, item 2 of sCamUp, item 3 of sCamUp, sFovy, 0) into sCamera
   xt3d_DisableCursor
end xtExSetup

-------------------------------------------------------------------------- raymath, as much as this needs

function xtExLerp a, b, t
   return a + (b - a) * t
end xtExLerp

function xtExAdd a, b
   return (item 1 of a + item 1 of b), (item 2 of a + item 2 of b), (item 3 of a + item 3 of b)
end xtExAdd

function xtExScale a, s
   return item 1 of a * s, item 2 of a * s, item 3 of a * s
end xtExScale

function xtExDot a, b
   return item 1 of a * item 1 of b + item 2 of a * item 2 of b + item 3 of a * item 3 of b
end xtExDot

function xtExCross a, b
   return (item 2 of a * item 3 of b - item 3 of a * item 2 of b), \
         (item 3 of a * item 1 of b - item 1 of a * item 3 of b), \
         (item 1 of a * item 2 of b - item 2 of a * item 1 of b)
end xtExCross

function xtExLength a
   return sqrt(xtExDot(a, a))
end xtExLength

function xtExNormalize a
   local tL
   put xtExLength(a) into tL
   if tL = 0 then return a
   return xtExScale(a, 1 / tL)
end xtExNormalize

function xtExAngle a, b   -- Vector3Angle
   return atan2(xtExLength(xtExCross(a, b)), xtExDot(a, b))
end xtExAngle

-- Vector3RotateByAxisAngle: Euler-Rodrigues, as raymath writes it
function xtExRotate v, pAxis, pAngle
   local tA, tS, tW, tWv, tWwv
   put xtExNormalize(pAxis) into tA
   put sin(pAngle / 2) into tS
   put xtExScale(tA, tS) into tW   -- w = axis * sin(angle/2)
   put cos(pAngle / 2) into tS     -- a = cos(angle/2)
   put xtExCross(tW, v) into tWv
   put xtExCross(tW, tWv) into tWwv
   return xtExAdd(v, xtExAdd(xtExScale(tWv, 2 * tS), xtExScale(tWwv, 2)))
end xtExRotate

-------------------------------------------------------------------------- the body and the camera

on xtExUpdateBody pRot, pSide, pForward, pJump, pCrouch
   local tInX, tInY, tL, tDelta, tFront, tRight, tWant, tDecel, tH, tSpeed, tAccel
   put pSide into tInX
   put -pForward into tInY
   if pSide <> 0 and pForward <> 0 then   -- NORMALIZE_INPUT
      put sqrt(tInX^2 + tInY^2) into tL
      divide tInX by tL
      divide tInY by tL
   end if
   put xt3d_GetFrameTime() into tDelta
   if not sGrounded then subtract kGravity * tDelta from item 2 of sVel
   if sGrounded and pJump then
      put kJumpForce into item 2 of sVel
      put false into sGrounded
   end if
   put sin(pRot), 0, cos(pRot) into tFront
   put cos(-pRot), 0, sin(-pRot) into tRight
   put tInX * item 1 of tRight + tInY * item 1 of tFront, 0, tInX * item 3 of tRight + tInY * item 3 of tFront into tWant
   repeat with i = 1 to 3
      put xtExLerp(item i of sDir, item i of tWant, kControl * tDelta) into item i of sDir
   end repeat
   if sGrounded then put kFriction into tDecel
   else put kAirDrag into tDecel
   put item 1 of sVel * tDecel, 0, item 3 of sVel * tDecel into tH
   if xtExLength(tH) < kMaxSpeed * 0.01 then put "0,0,0" into tH
   put xtExDot(tH, sDir) into tSpeed
   if pCrouch then put kCrouchSpeed - tSpeed into tAccel
   else put kMaxSpeed - tSpeed into tAccel
   put max(0, min(kMaxAccel * tDelta, tAccel)) into tAccel   -- Clamp
   put item 1 of tH + item 1 of sDir * tAccel into item 1 of sVel
   put item 3 of tH + item 3 of sDir * tAccel into item 3 of sVel
   repeat with i = 1 to 3
      add item i of sVel * tDelta to item i of sPos
   end repeat
   if item 2 of sPos <= 0 then
      put 0 into item 2 of sPos
      put 0 into item 2 of sVel
      put true into sGrounded   -- may jump again
   end if
end xtExUpdateBody

on xtExUpdateCameraFPS
   local tUp, tYaw, tMax, tRight, tPitchAngle, tPitch, tSin, tCos, tBob
   put "0,1,0" into tUp
   put xtExRotate("0,0,-1", tUp, sLookX) into tYaw
   put xtExAngle(tUp, tYaw) - 0.001 into tMax   -- up to just under straight up
   if -sLookY > tMax then put -tMax into sLookY
   put -xtExAngle("0,-1,0", tYaw) + 0.001 into tMax   -- down
   if -sLookY < tMax then put -tMax into sLookY
   put xtExNormalize(xtExCross(tYaw, tUp)) into tRight
   put max(-pi/2 + 0.0001, min(pi/2 - 0.0001, -sLookY - sLeanY)) into tPitchAngle
   put xtExRotate(tYaw, tRight, tPitchAngle) into tPitch
   put sin(sHeadTimer * pi) into tSin
   put cos(sHeadTimer * pi) into tCos
   put xtExRotate(tUp, tPitch, tSin * 0.01 + sLeanX) into sCamUp   -- step rotation + lean
   put xtExScale(tRight, tSin * 0.1) into tBob   -- bob side
   put abs(tCos * 0.15) into item 2 of tBob      -- bob up
   put xtExAdd(sCamPos, xtExScale(tBob, sWalkLerp)) into sCamPos
   put xtExAdd(sCamPos, tPitch) into sCamTarget
end xtExUpdateCameraFPS

-- a held key as 1 or 0 (C adds bools; xTalk cannot subtract true from false)
function xtExKey pKey
   if xt3d_IsKeyDown(pKey) then return 1
   return 0
end xtExKey

on xtExUpdate
   local tMouse, tSide, tForward, tCrouch, tDelta
   put xt3d_GetMouseDelta() into tMouse
   subtract item 1 of tMouse * kSensitivity from sLookX
   add item 2 of tMouse * kSensitivity to sLookY

   put xtExKey(68) - xtExKey(65) into tSide      -- D - A
   put xtExKey(87) - xtExKey(83) into tForward   -- W - S
   put xt3d_IsKeyDown(341) into tCrouch   -- KEY_LEFT_CONTROL
   xtExUpdateBody sLookX, tSide, tForward, xt3d_IsKeyPressed(32), tCrouch

   put xt3d_GetFrameTime() into tDelta
   if tCrouch then put xtExLerp(sHeadLerp, kCrouchHeight, 20 * tDelta) into sHeadLerp
   else put xtExLerp(sHeadLerp, kStandHeight, 20 * tDelta) into sHeadLerp
   put item 1 of sPos, item 2 of sPos + kBottomHeight + sHeadLerp, item 3 of sPos into sCamPos

   if sGrounded and (tForward <> 0 or tSide <> 0) then
      add tDelta * 3 to sHeadTimer
      put xtExLerp(sWalkLerp, 1, 10 * tDelta) into sWalkLerp
      put xtExLerp(sFovy, 55, 5 * tDelta) into sFovy
   else
      put xtExLerp(sWalkLerp, 0, 10 * tDelta) into sWalkLerp
      put xtExLerp(sFovy, 60, 5 * tDelta) into sFovy
   end if
   put xtExLerp(sLeanX, tSide * 0.02, 10 * tDelta) into sLeanX
   put xtExLerp(sLeanY, tForward * 0.015, 10 * tDelta) into sLeanY

   xtExUpdateCameraFPS
   xt3d_CameraSet sCamera, item 1 of sCamPos, item 2 of sCamPos, item 3 of sCamPos, \
         item 1 of sCamTarget, item 2 of sCamTarget, item 3 of sCamTarget, \
         item 1 of sCamUp, item 2 of sCamUp, item 3 of sCamUp, sFovy, 0
end xtExUpdate

on xtExDrawLevel
   local tX, tZ
   repeat with y = -25 to 24   -- 5-unit tiles, a checker of two colours with gaps
      repeat with x = -25 to 24
         if (y mod 2 <> 0) and (x mod 2 <> 0) then
            xt3d_DrawPlane x * 5, 0, y * 5, 5, 5, 150,200,200,255
         else if (y mod 2 = 0) and (x mod 2 = 0) then
            xt3d_DrawPlane x * 5, 0, y * 5, 5, 5, 200,200,200,255   -- LIGHTGRAY
         end if
      end repeat
   end repeat
   repeat for each item tXZ in "16 16,-16 16,-16 -16,16 -16"   -- the four towers
      xt3d_DrawCubeV word 1 of tXZ, 16, word 2 of tXZ, 16, 32, 16, 150,200,200,255
      xt3d_DrawCubeWiresV word 1 of tXZ, 16, word 2 of tXZ, 16, 32, 16, 0,82,172,255   -- DARKBLUE
   end repeat
   xt3d_DrawSphere 300, 300, 0, 100, 255,0,0,255
end xtExDrawLevel

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xtExDrawLevel
   xt3d_EndMode3D
   xt3d_DrawRectangle 5, 5, 330, 75, 102,191,255,127   -- Fade(SKYBLUE, 0.5)
   xt3d_DrawRectangleLines 5, 5, 330, 75, 0,121,241,255   -- BLUE
   xt3d_DrawText "Camera controls:", 15, 15, 10, 0,0,0,255
   xt3d_DrawText "- Move keys: W, A, S, D, Space, Left-Ctrl", 15, 30, 10, 0,0,0,255
   xt3d_DrawText "- Look around: arrow keys or mouse", 15, 45, 10, 0,0,0,255
   xt3d_DrawText format("- Velocity Len: (%06.3f)", sqrt(item 1 of sVel ^ 2 + item 3 of sVel ^ 2)), 15, 60, 10, 0,0,0,255
end xtExDraw

on xtExFree
   if sCamera > 0 then xt3d_CameraFree sCamera
end xtExFree
