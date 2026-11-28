script "shapes_vector_angle"
-- ===========================================================================================
-- shapes_vector_angle: our xTalk version of the raylib example "shapes_vector_angle" (shapes/shapes_vector_angle.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: the angle between two vectors (mode 0) or of one line against the horizontal (mode 1), as a green slice.
-- Keys: move the mouse (v2); right drag moves v1 in mode 0; Space switches mode.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_vector_angle
--
-- Original example: raylib [shapes] example "shapes_vector_angle"
--   Copyright (c) 2023-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes vector angle - Esc in the raylib window ends it"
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

constant kRight = 1
constant kKeySpace = 32

local sV1X, sV1Y, sV2X, sV2Y, sAngle, sMode, sStart   -- v0 is the middle of the window

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shapes] example - vector angle (xTalk)"
   xt3d_ClearWindowState 128
   put 400 + 100 into sV1X
   put 225 + 80 into sV1Y
   put 0 into sMode
end xtExSetup

-- raymath: Vector2LineAngle = -atan2(dy, dx); Vector2Angle = atan2(cross, dot)
function xtExLineAngle pX1, pY1, pX2, pY2
   return -atan2(pY2 - pY1, pX2 - pX1)
end xtExLineAngle

on xtExUpdate
   local tAX, tAY, tBX, tBY, tLen
   if sMode is 0 then
      put -xtExLineAngle(400, 225, sV1X, sV1Y) * 180 / pi into sStart
   else
      put 0 into sStart
   end if
   put xt3d_GetMouseX() into sV2X
   put xt3d_GetMouseY() into sV2Y
   if xt3d_IsKeyPressed(kKeySpace) then put 1 - sMode into sMode
   if sMode is 0 and xt3d_IsMouseButtonDown(kRight) then
      put sV2X into sV1X
      put sV2Y into sV1Y
   end if
   if sMode is 0 then
      put sV1X - 400 into tAX   -- both normalised (a zero vector stays zero, as in raymath)
      put sV1Y - 225 into tAY
      put sqrt(tAX ^ 2 + tAY ^ 2) into tLen
      if tLen > 0 then
         divide tAX by tLen
         divide tAY by tLen
      end if
      put sV2X - 400 into tBX
      put sV2Y - 225 into tBY
      put sqrt(tBX ^ 2 + tBY ^ 2) into tLen
      if tLen > 0 then
         divide tBX by tLen
         divide tBY by tLen
      end if
      put atan2(tAX * tBY - tAY * tBX, tAX * tBX + tAY * tBY) * 180 / pi into sAngle
   else
      put xtExLineAngle(400, 225, sV2X, sV2Y) * 180 / pi into sAngle
   end if
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   if sMode is 0 then
      xt3d_DrawText "MODE 0: Angle between V1 and V2", 10, 10, 20, 0,0,0,255
      xt3d_DrawText "Right Click to Move V2", 10, 30, 20, 80,80,80,255   -- DARKGRAY
      xt3d_DrawLineEx 400, 225, sV1X, sV1Y, 2, 0,0,0,255
      xt3d_DrawLineEx 400, 225, sV2X, sV2Y, 2, 230,41,55,255   -- RED
      xt3d_DrawCircleSector 400, 225, 40, sStart, sStart + sAngle, 32, 0,228,48,153   -- Fade(GREEN, 0.6)
   else
      xt3d_DrawText "MODE 1: Angle formed by line V1 to V2", 10, 10, 20, 0,0,0,255
      xt3d_DrawLine 0, 225, 800, 225, 200,200,200,255   -- LIGHTGRAY
      xt3d_DrawLineEx 400, 225, sV2X, sV2Y, 2, 230,41,55,255
      xt3d_DrawCircleSector 400, 225, 40, sStart, sStart - sAngle, 32, 0,228,48,153
   end if
   xt3d_DrawText "v0", 400, 225, 10, 80,80,80,255
   if sMode is 0 and 225 - sV1Y > 0 then xt3d_DrawText "v1", trunc(sV1X), trunc(sV1Y) - 10, 10, 80,80,80,255
   if sMode is 0 and 225 - sV1Y < 0 then xt3d_DrawText "v1", trunc(sV1X), trunc(sV1Y), 10, 80,80,80,255
   if sMode is 1 then xt3d_DrawText "v1", 400 + 40, 225, 10, 80,80,80,255
   xt3d_DrawText "v2", trunc(sV2X) - 10, trunc(sV2Y) - 10, 10, 80,80,80,255
   xt3d_DrawText "Press SPACE to change MODE", 460, 10, 20, 80,80,80,255
   xt3d_DrawText format("ANGLE: %2.2f", sAngle), 10, 70, 20, 0,158,47,255   -- LIME
end xtExDraw

on xtExFree
end xtExFree
