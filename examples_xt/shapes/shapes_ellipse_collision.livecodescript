script "shapes_ellipse_collision"
-- ===========================================================================================
-- shapes_ellipse_collision: our xTalk version of the raylib example "shapes_ellipse_collision" (shapes/shapes_ellipse_collision.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: two ellipses; the one you hold follows the mouse and both turn red when they touch.
-- Keys: A or B chooses which ellipse the mouse moves.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_ellipse_collision
--
-- Original example: raylib [shapes] example "shapes_ellipse_collision"
--   Copyright (c) 2025 Ziya (@Monjaris), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes ellipse collision - Esc in the raylib window ends it"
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

constant kKeyA = 65
constant kKeyB = 66

local sAX, sAY, sBX, sBY, sControlled, sCollide, sMouseInA, sMouseInB
-- A is 120 x 70 (radii), B is 90 x 140

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shapes] example - ellipse collision (xTalk)"
   xt3d_ClearWindowState 128
   put 800 / 4 into sAX
   put 450 / 2 into sAY
   put 800 * 3 / 4 into sBX
   put 450 / 2 into sBY
   put "A" into sControlled
end xtExSetup

function xtExPointInEllipse pX, pY, pCX, pCY, pRX, pRY
   local tDX, tDY
   put (pX - pCX) / pRX into tDX
   put (pY - pCY) / pRY into tDY
   return tDX * tDX + tDY * tDY <= 1
end xtExPointInEllipse

-- each ellipse's radius along the line between the centres, added: closer than that = touching
function xtExEllipsesTouch pX1, pY1, pRX1, pRY1, pX2, pY2, pRX2, pRY2
   local tDX, tDY, tDist, tTheta, tCos, tSin, tR1, tR2
   put pX2 - pX1 into tDX
   put pY2 - pY1 into tDY
   put sqrt(tDX * tDX + tDY * tDY) into tDist
   if tDist = 0 then return true
   put atan2(tDY, tDX) into tTheta
   put cos(tTheta) into tCos
   put sin(tTheta) into tSin
   put (pRX1 * pRY1) / sqrt((pRY1 * tCos) ^ 2 + (pRX1 * tSin) ^ 2) into tR1
   put (pRX2 * pRY2) / sqrt((pRY2 * tCos) ^ 2 + (pRX2 * tSin) ^ 2) into tR2
   return tDist <= tR1 + tR2
end xtExEllipsesTouch

on xtExUpdate
   local tMX, tMY
   if xt3d_IsKeyPressed(kKeyA) then put "A" into sControlled
   if xt3d_IsKeyPressed(kKeyB) then put "B" into sControlled
   put xt3d_GetMouseX() into tMX
   put xt3d_GetMouseY() into tMY
   if sControlled is "A" then
      put tMX into sAX
      put tMY into sAY
   else
      put tMX into sBX
      put tMY into sBY
   end if
   put xtExEllipsesTouch(sAX, sAY, 120, 70, sBX, sBY, 90, 140) into sCollide
   put xtExPointInEllipse(tMX, tMY, sAX, sAY, 120, 70) into sMouseInA
   put xtExPointInEllipse(tMX, tMY, sBX, sBY, 90, 140) into sMouseInB
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   if sCollide then
      xt3d_DrawEllipse trunc(sAX), trunc(sAY), 120, 70, 230,41,55,255   -- RED
      xt3d_DrawEllipse trunc(sBX), trunc(sBY), 90, 140, 230,41,55,255
   else
      xt3d_DrawEllipse trunc(sAX), trunc(sAY), 120, 70, 0,121,241,255   -- BLUE
      xt3d_DrawEllipse trunc(sBX), trunc(sBY), 90, 140, 0,228,48,255   -- GREEN
   end if
   xt3d_DrawEllipseLines trunc(sAX), trunc(sAY), 120, 70, 255,255,255,255   -- WHITE
   xt3d_DrawEllipseLines trunc(sBX), trunc(sBY), 90, 140, 255,255,255,255
   xt3d_DrawCircleV sAX, sAY, 4, 255,255,255,255
   xt3d_DrawCircleV sBX, sBY, 4, 255,255,255,255
   if sCollide then
      xt3d_DrawText "ELLIPSES COLLIDE", 400 - 120, 40, 28, 230,41,55,255   -- RED
   else
      xt3d_DrawText "NO COLLISION", 400 - 80, 40, 28, 80,80,80,255   -- DARKGRAY
   end if
   xt3d_DrawText "Controlling:" && sControlled, 20, 450 - 40, 20, 253,249,0,255   -- YELLOW
   if sMouseInA and sControlled is not "A" then xt3d_DrawText "Mouse inside ellipse A", 20, 450 - 70, 20, 0,121,241,255
   if sMouseInB and sControlled is not "B" then xt3d_DrawText "Mouse inside ellipse B", 20, 450 - 70, 20, 0,228,48,255
   xt3d_DrawText "Press [A] or [B] to switch control", 20, 20, 20, 130,130,130,255   -- GRAY
end xtExDraw

on xtExFree
end xtExFree
