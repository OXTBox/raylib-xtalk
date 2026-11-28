script "core_2d_camera_platformer"
-- ===========================================================================================
-- core_2d_camera_platformer: our xTalk version of the raylib example "core_2d_camera_platformer" (core/core_2d_camera_platformer.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a small platformer and five ways a 2D camera can follow the player (centre, clamped to the map, smooth, even out on landing, pushed at the edges).
-- Keys: Left/Right move, Space jumps, wheel zooms, R resets, C changes the camera mode.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_2d_camera_platformer
--
-- Original example: raylib [core] example "core_2d_camera_platformer"
--   Copyright (c) 2019-2025 arvyy (@arvyy), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core 2d camera platformer - Esc in the raylib window ends it"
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

constant kG = 400
constant kJump = 350
constant kHor = 200
constant kKeyRight = 262
constant kKeyLeft = 263
constant kKeySpace = 32
constant kKeyR = 82
constant kKeyC = 67

local sPX, sPY, sSpeed, sCanJump, sEnv   -- sEnv: a line each "x,y,w,h,blocking,r,g,b,a"
local sCamera, sOffX, sOffY, sTX, sTY, sZoom, sOption, sEvening, sEvenTarget

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [core] example - 2d camera platformer (xTalk)"
   xt3d_ClearWindowState 128
   put 400 into sPX
   put 280 into sPY
   put 0 into sSpeed
   put false into sCanJump
   put "0,0,1000,400,0,200,200,200,255" & cr & \
         "0,400,1000,200,1,130,130,130,255" & cr & \
         "300,200,400,10,1,130,130,130,255" & cr & \
         "250,300,100,10,1,130,130,130,255" & cr & \
         "650,300,100,10,1,130,130,130,255" into sEnv   -- LIGHTGRAY sky, GRAY floor and ledges
   put sPX into sTX
   put sPY into sTY
   put xt3d_GetRenderWidth() / 2 into sOffX
   put xt3d_GetRenderHeight() / 2 into sOffY
   put 1 into sZoom
   put 0 into sOption
   put false into sEvening
   put xt3d_Camera2DCreate(sOffX, sOffY, sTX, sTY, 0, sZoom) into sCamera
end xtExSetup

command xtExCamera   -- our numbers into the camera (before asking it where things are on screen)
   xt3d_Camera2DSet sCamera, sOffX, sOffY, sTX, sTY, 0, sZoom
end xtExCamera

on xtExUpdate
   local tDt, tE, tHit
   put xt3d_GetFrameTime() into tDt
   -- the player
   if xt3d_IsKeyDown(kKeyLeft) then subtract kHor * tDt from sPX
   if xt3d_IsKeyDown(kKeyRight) then add kHor * tDt to sPX
   if xt3d_IsKeyDown(kKeySpace) and sCanJump then
      put -kJump into sSpeed
      put false into sCanJump
   end if
   put false into tHit
   repeat for each line tE in sEnv   -- landing on something solid this frame
      if item 5 of tE is 1 and item 1 of tE <= sPX and item 1 of tE + item 3 of tE >= sPX \
            and item 2 of tE >= sPY and item 2 of tE <= sPY + sSpeed * tDt then
         put true into tHit
         put 0 into sSpeed
         put item 2 of tE into sPY
         exit repeat
      end if
   end repeat
   if not tHit then
      add sSpeed * tDt to sPY
      add kG * tDt to sSpeed
      put false into sCanJump
   else
      put true into sCanJump
   end if

   put max(0.25, min(3, sZoom + xt3d_GetMouseWheelMove() * 0.05)) into sZoom
   if xt3d_IsKeyPressed(kKeyR) then
      put 1 into sZoom
      put 400 into sPX
      put 280 into sPY
   end if
   if xt3d_IsKeyPressed(kKeyC) then put (sOption + 1) mod 5 into sOption
   switch sOption
      case 0
         xtExCamCenter
         break
      case 1
         xtExCamInsideMap
         break
      case 2
         xtExCamSmooth tDt
         break
      case 3
         xtExCamEvenOut tDt
         break
      case 4
         xtExCamPush
         break
   end switch
   xtExCamera
end xtExUpdate

command xtExCamCenter
   put 400 into sOffX
   put 225 into sOffY
   put sPX into sTX
   put sPY into sTY
end xtExCamCenter

command xtExCamInsideMap
   local tE, tMinX, tMinY, tMaxX, tMaxY, tMax, tMin
   put sPX into sTX
   put sPY into sTY
   put 400 into sOffX
   put 225 into sOffY
   put 1000 into tMinX
   put 1000 into tMinY
   put -1000 into tMaxX
   put -1000 into tMaxY
   repeat for each line tE in sEnv
      put min(item 1 of tE, tMinX) into tMinX
      put max(item 1 of tE + item 3 of tE, tMaxX) into tMaxX
      put min(item 2 of tE, tMinY) into tMinY
      put max(item 2 of tE + item 4 of tE, tMaxY) into tMaxY
   end repeat
   xtExCamera
   put xt3d_GetWorldToScreen2D(tMaxX, tMaxY, sCamera) into tMax
   put xt3d_GetWorldToScreen2D(tMinX, tMinY, sCamera) into tMin
   if item 1 of tMax < 800 then put 800 - (item 1 of tMax - 400) into sOffX
   if item 2 of tMax < 450 then put 450 - (item 2 of tMax - 225) into sOffY
   if item 1 of tMin > 0 then put 400 - item 1 of tMin into sOffX
   if item 2 of tMin > 0 then put 225 - item 2 of tMin into sOffY
end xtExCamInsideMap

command xtExCamSmooth pDt
   local tDX, tDY, tLen, tSpeed
   put 400 into sOffX
   put 225 into sOffY
   put sPX - sTX into tDX
   put sPY - sTY into tDY
   put sqrt(tDX ^ 2 + tDY ^ 2) into tLen
   if tLen > 10 then   -- minEffectLength
      put max(0.8 * tLen, 30) into tSpeed   -- fractionSpeed, minSpeed
      add tDX * tSpeed * pDt / tLen to sTX
      add tDY * tSpeed * pDt / tLen to sTY
   end if
end xtExCamSmooth

command xtExCamEvenOut pDt
   put 400 into sOffX
   put 225 into sOffY
   put sPX into sTX
   if sEvening then
      if sEvenTarget > sTY then
         add 700 * pDt to sTY
         if sTY > sEvenTarget then
            put sEvenTarget into sTY
            put false into sEvening
         end if
      else
         subtract 700 * pDt from sTY
         if sTY < sEvenTarget then
            put sEvenTarget into sTY
            put false into sEvening
         end if
      end if
   else if sCanJump and sSpeed = 0 and sPY is not sTY then
      put true into sEvening
      put sPY into sEvenTarget
   end if
end xtExCamEvenOut

command xtExCamPush
   local tMin, tMax
   xtExCamera
   put xt3d_GetScreenToWorld2D(0.4 * 800, 0.4 * 450, sCamera) into tMin   -- the box is the middle 20%
   put xt3d_GetScreenToWorld2D(0.6 * 800, 0.6 * 450, sCamera) into tMax
   put 0.4 * 800 into sOffX
   put 0.4 * 450 into sOffY
   if sPX < item 1 of tMin then put sPX into sTX
   if sPY < item 2 of tMin then put sPY into sTY
   if sPX > item 1 of tMax then put item 1 of tMin + (sPX - item 1 of tMax) into sTX
   if sPY > item 2 of tMax then put item 2 of tMin + (sPY - item 2 of tMax) into sTY
end xtExCamPush

on xtExDraw
   local tE
   xt3d_ClearBackground 200,200,200,255   -- LIGHTGRAY
   xt3d_BeginMode2D sCamera
   repeat for each line tE in sEnv
      xt3d_DrawRectangleRec item 1 of tE, item 2 of tE, item 3 of tE, item 4 of tE, \
            item 6 of tE, item 7 of tE, item 8 of tE, item 9 of tE
   end repeat
   xt3d_DrawRectangleRec sPX - 20, sPY - 40, 40, 40, 230,41,55,255   -- RED
   xt3d_DrawCircleV sPX, sPY, 5, 255,203,0,255   -- GOLD
   xt3d_EndMode2D
   xt3d_DrawText "Controls:", 20, 20, 10, 0,0,0,255
   xt3d_DrawText "- Right/Left to move", 40, 40, 10, 80,80,80,255
   xt3d_DrawText "- Space to jump", 40, 60, 10, 80,80,80,255
   xt3d_DrawText "- Mouse Wheel to Zoom in-out", 40, 80, 10, 80,80,80,255
   xt3d_DrawText "- R to reset position + zoom", 40, 100, 10, 80,80,80,255
   xt3d_DrawText "- C to change camera mode", 40, 120, 10, 80,80,80,255
   xt3d_DrawText "Current camera mode:", 20, 140, 10, 0,0,0,255
   set the itemDelimiter to "|"
   xt3d_DrawText item sOption + 1 of ("Follow player center|Follow player center, but clamp to map edges|" & \
         "Follow player center; smoothed|Follow player center horizontally; update player center vertically after landing|" & \
         "Player push camera on getting too close to screen edge"), 40, 160, 10, 80,80,80,255
   set the itemDelimiter to ","
end xtExDraw

on xtExFree
   if sCamera > 0 then xt3d_Camera2DFree sCamera
   put 0 into sCamera
end xtExFree
