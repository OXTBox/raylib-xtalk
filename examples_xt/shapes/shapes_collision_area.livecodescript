script "shapes_collision_area"
-- ===========================================================================================
-- shapes_collision_area: our xTalk version of the raylib example "shapes_collision_area" (shapes/shapes_collision_area.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: two boxes and the rectangle where they overlap, with its area.
-- Keys: the mouse moves the blue box; Space pauses the gold one.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_collision_area
--
-- Original example: raylib [shapes] example "shapes_collision_area"
--   Copyright (c) 2013-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes collision area - Esc in the raylib window ends it"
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

constant kTop = 40   -- the bar at the top
constant kKeySpace = 32

local sAX, sAY, sSpeed, sBX, sBY, sPause, sHit, sHitRec

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shapes] example - collision area (xTalk)"
   xt3d_ClearWindowState 128
   put 10 into sAX   -- box A is 200 x 100, box B 60 x 60
   put xt3d_GetScreenHeight() / 2 - 50 into sAY
   put 4 into sSpeed
   put false into sPause
end xtExSetup

on xtExUpdate
   if not sPause then add sSpeed to sAX
   if sAX + 200 >= xt3d_GetScreenWidth() or sAX <= 0 then put -sSpeed into sSpeed
   put xt3d_GetMouseX() - 30 into sBX
   put xt3d_GetMouseY() - 30 into sBY
   if sBX + 60 >= xt3d_GetScreenWidth() then
      put xt3d_GetScreenWidth() - 60 into sBX
   else if sBX <= 0 then
      put 0 into sBX
   end if
   if sBY + 60 >= xt3d_GetScreenHeight() then
      put xt3d_GetScreenHeight() - 60 into sBY
   else if sBY <= kTop then
      put kTop into sBY
   end if
   put xt3d_CheckCollisionRecs(sAX, sAY, 200, 100, sBX, sBY, 60, 60) into sHit
   if sHit then put xt3d_GetCollisionRec(sAX, sAY, 200, 100, sBX, sBY, 60, 60) into sHitRec   -- x,y,width,height
   if xt3d_IsKeyPressed(kKeySpace) then put not sPause into sPause
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   if sHit then
      xt3d_DrawRectangle 0, 0, 800, kTop, 230,41,55,255   -- RED
   else
      xt3d_DrawRectangle 0, 0, 800, kTop, 0,0,0,255   -- BLACK
   end if
   xt3d_DrawRectangleRec sAX, sAY, 200, 100, 255,203,0,255   -- GOLD
   xt3d_DrawRectangleRec sBX, sBY, 60, 60, 0,121,241,255   -- BLUE
   if sHit then
      xt3d_DrawRectangleRec item 1 of sHitRec, item 2 of sHitRec, item 3 of sHitRec, item 4 of sHitRec, 0,158,47,255   -- LIME
      xt3d_DrawText "COLLISION!", xt3d_GetScreenWidth() div 2 - xt3d_MeasureText("COLLISION!", 20) div 2, kTop div 2 - 10, \
            20, 0,0,0,255
      xt3d_DrawText format("Collision Area: %i", trunc(item 3 of sHitRec) * trunc(item 4 of sHitRec)), \
            xt3d_GetScreenWidth() div 2 - 100, kTop + 10, 20, 0,0,0,255
   end if
   xt3d_DrawText "Press SPACE to PAUSE/RESUME", 20, 450 - 35, 20, 200,200,200,255   -- LIGHTGRAY
   xt3d_DrawFPS 10, 10
end xtExDraw

on xtExFree
end xtExFree
