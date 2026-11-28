script "shapes_ball_physics"
-- ===========================================================================================
-- shapes_ball_physics: our xTalk version of the raylib example "shapes_ball_physics" (shapes/shapes_ball_physics.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: balls with gravity, friction and bounce; grab one and throw it; moving the window shakes them.
-- Keys: left drag grabs and throws, right click adds a ball (hold Left Ctrl for many), middle click shakes, wheel = gravity.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_ball_physics
--
-- Original example: raylib [shapes] example "shapes_ball_physics"
--   Copyright (c) 2025 David Buzatto (@davidbuzatto), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes ball physics - Esc in the raylib window ends it"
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

constant kLeft = 0
constant kRight = 1
constant kMiddle = 2
constant kKeyLeftCtrl = 341
constant kMax = 5000

local sN, sX, sY, sVX, sVY, sPrevX, sPrevY, sR, sCol, sGrab   -- balls 1..sN; sGrab = the grabbed ball, 0 = none
local sOffX, sOffY, sGravity, sWinPos

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shapes] example - ball physics (xTalk)"
   xt3d_ClearWindowState 128
   put 1 into sN
   put xt3d_GetScreenWidth() / 2 into sX[1]
   put xt3d_GetScreenHeight() / 2 into sY[1]
   put 200 into sVX[1]
   put 200 into sVY[1]
   put 0 into sPrevX[1]
   put 0 into sPrevY[1]
   put 40 into sR[1]
   put "0,121,241,255" into sCol[1]   -- BLUE
   put 0 into sGrab
   put 0 into sOffX
   put 0 into sOffY
   put 100 into sGravity
   put xt3d_GetWindowPosition() into sWinPos
end xtExSetup

on xtExUpdate
   local i, tDt, tMX, tMY, tNow, tDX, tDY
   put xt3d_GetFrameTime() into tDt
   put xt3d_GetMouseX() into tMX
   put xt3d_GetMouseY() into tMY
   if xt3d_IsMouseButtonPressed(kLeft) then   -- the top ball under the mouse
      repeat with i = sN down to 1
         put tMX - sX[i] into sOffX
         put tMY - sY[i] into sOffY
         if sqrt(sOffX ^ 2 + sOffY ^ 2) <= sR[i] then
            put i into sGrab
            exit repeat
         end if
      end repeat
   end if
   if xt3d_IsMouseButtonReleased(kLeft) then put 0 into sGrab
   if (xt3d_IsMouseButtonPressed(kRight) or (xt3d_IsKeyDown(kKeyLeftCtrl) and xt3d_IsMouseButtonDown(kRight))) \
         and sN < kMax then
      add 1 to sN
      put tMX into sX[sN]
      put tMY into sY[sN]
      put xt3d_GetRandomValue(-300, 300) into sVX[sN]
      put xt3d_GetRandomValue(-300, 300) into sVY[sN]
      put 0 into sPrevX[sN]
      put 0 into sPrevY[sN]
      put 20 + xt3d_GetRandomValue(0, 30) into sR[sN]
      put xt3d_GetRandomValue(0, 255), xt3d_GetRandomValue(0, 255), xt3d_GetRandomValue(0, 255), 255 into sCol[sN]
   end if
   -- the window moved: the balls feel it
   put xt3d_GetWindowPosition() into tNow
   put item 1 of sWinPos - item 1 of tNow into tDX
   put item 2 of sWinPos - item 2 of tNow into tDY
   if sqrt(tDX ^ 2 + tDY ^ 2) > 5 then
      repeat with i = 1 to sN
         if i is not sGrab then
            add tDX * 10 to sVX[i]
            add tDY * 10 to sVY[i]
         end if
      end repeat
   end if
   if xt3d_IsMouseButtonPressed(kMiddle) then
      repeat with i = 1 to sN
         if i is not sGrab then
            put xt3d_GetRandomValue(-2000, 2000) into sVX[i]
            put xt3d_GetRandomValue(-2000, 2000) into sVY[i]
         end if
      end repeat
   end if
   add xt3d_GetMouseWheelMove() * 5 to sGravity
   repeat with i = 1 to sN
      if i is not sGrab then
         add sVX[i] * tDt to sX[i]
         add sVY[i] * tDt to sY[i]
         if sX[i] + sR[i] >= 800 then   -- a wall takes 10% of the speed (elasticity 0.9)
            put 800 - sR[i] into sX[i]
            put -sVX[i] * 0.9 into sVX[i]
         else if sX[i] - sR[i] <= 0 then
            put sR[i] into sX[i]
            put -sVX[i] * 0.9 into sVX[i]
         end if
         if sY[i] + sR[i] >= 450 then
            put 450 - sR[i] into sY[i]
            put -sVY[i] * 0.9 into sVY[i]
         else if sY[i] - sR[i] <= 0 then
            put sR[i] into sY[i]
            put -sVY[i] * 0.9 into sVY[i]
         end if
         put sVX[i] * 0.99 into sVX[i]   -- friction
         put sVY[i] * 0.99 + sGravity into sVY[i]
      else   -- held: follows the mouse; its speed is how fast it was moved (for the throw)
         put tMX - sOffX into sX[i]
         put tMY - sOffY into sY[i]
         put (sX[i] - sPrevX[i]) / tDt into sVX[i]
         put (sY[i] - sPrevY[i]) / tDt into sVY[i]
         put sX[i] into sPrevX[i]
         put sY[i] into sPrevY[i]
      end if
   end repeat
   put tNow into sWinPos
end xtExUpdate

on xtExDraw
   local i, tC
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   repeat with i = 1 to sN
      put sCol[i] into tC
      xt3d_DrawCircleV sX[i], sY[i], sR[i], item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC
      xt3d_DrawCircleLinesV sX[i], sY[i], sR[i], 0,0,0,255
   end repeat
   xt3d_DrawText "grab a ball by pressing with the mouse and throw it by releasing", 10, 10, 10, 80,80,80,255   -- DARKGRAY
   xt3d_DrawText "right click to create new balls (keep left control pressed to create a lot)", 10, 30, 10, 80,80,80,255
   xt3d_DrawText "use mouse wheel to change gravity", 10, 50, 10, 80,80,80,255
   xt3d_DrawText "middle click to shake", 10, 70, 10, 80,80,80,255
   xt3d_DrawText format("BALL COUNT: %d", sN), 10, xt3d_GetScreenHeight() - 70, 20, 0,0,0,255
   xt3d_DrawText format("GRAVITY: %.2f", sGravity), 10, xt3d_GetScreenHeight() - 40, 20, 0,0,0,255
end xtExDraw

on xtExFree
end xtExFree
