script "shapes_lines_bezier"
-- ===========================================================================================
-- shapes_lines_bezier: our xTalk version of the raylib example "shapes_lines_bezier" (shapes/shapes_lines_bezier.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a bezier curve between two points you can drag.
-- Keys: drag either end point with the left mouse button.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_lines_bezier
--
-- Original example: raylib [shapes] example "shapes_lines_bezier"
--   Copyright (c) 2017-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes lines bezier - Esc in the raylib window ends it"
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

constant kLeft = 0   -- MOUSE_BUTTON_LEFT

local sStartX, sStartY, sEndX, sEndY, sMoveStart, sMoveEnd, sMouseX, sMouseY

on xtExSetup
   xt3d_SetConfigFlags 32   -- FLAG_MSAA_4X_HINT (only before the window opens)
   xt3d_InitWindow 800, 450, "raylib [shapes] example - lines bezier (xTalk)"
   xt3d_ClearWindowState 128
   put 30 into sStartX
   put 30 into sStartY
   put 800 - 30 into sEndX
   put 450 - 30 into sEndY
   put false into sMoveStart
   put false into sMoveEnd
end xtExSetup

on xtExUpdate
   local tDown
   put xt3d_GetMouseX() into sMouseX
   put xt3d_GetMouseY() into sMouseY
   put xt3d_IsMouseButtonDown(kLeft) into tDown
   if xt3d_CheckCollisionPointCircle(sMouseX, sMouseY, sStartX, sStartY, 10) and tDown then
      put true into sMoveStart
   else if xt3d_CheckCollisionPointCircle(sMouseX, sMouseY, sEndX, sEndY, 10) and tDown then
      put true into sMoveEnd
   end if
   if sMoveStart then
      put sMouseX into sStartX
      put sMouseY into sStartY
      if xt3d_IsMouseButtonReleased(kLeft) then put false into sMoveStart
   end if
   if sMoveEnd then
      put sMouseX into sEndX
      put sMouseY into sEndY
      if xt3d_IsMouseButtonReleased(kLeft) then put false into sMoveEnd
   end if
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawText "MOVE START-END POINTS WITH MOUSE", 15, 20, 20, 130,130,130,255   -- GRAY
   xt3d_DrawLineBezier sStartX, sStartY, sEndX, sEndY, 4, 0,121,241,255   -- BLUE
   xtExDrawEnd sStartX, sStartY, sMoveStart
   xtExDrawEnd sEndX, sEndY, sMoveEnd
end xtExDraw

-- an end point: bigger under the mouse, red while dragged
command xtExDrawEnd pX, pY, pMoving
   local tRadius
   if xt3d_CheckCollisionPointCircle(sMouseX, sMouseY, pX, pY, 10) then
      put 14 into tRadius
   else
      put 8 into tRadius
   end if
   if pMoving then
      xt3d_DrawCircleV pX, pY, tRadius, 230,41,55,255   -- RED
   else
      xt3d_DrawCircleV pX, pY, tRadius, 0,121,241,255   -- BLUE
   end if
end xtExDrawEnd

on xtExFree
end xtExFree
