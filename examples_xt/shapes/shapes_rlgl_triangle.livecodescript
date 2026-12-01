script "shapes_rlgl_triangle"
-- ===========================================================================================
-- shapes_rlgl_triangle: our xTalk version of the raylib example "shapes_rlgl_triangle" (shapes/shapes_rlgl_triangle.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a triangle drawn vertex by vertex with rlgl (raylib's low-level layer): one colour per corner, blended across; drag the corners.
-- Keys: mouse drags a corner; Space lines / filled; Left / Right back-face culling on / off (turn the triangle over to see it vanish); R resets.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_rlgl_triangle
--
-- Original example: raylib [shapes] example "shapes_rlgl_triangle"
--   Copyright (c) 2025 Robin (@RobinsAviary), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes rlgl triangle - Esc in the raylib window ends it"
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

local sStart, sPos, sIndex, sLines

on xtExSetup
   xt3d_SetConfigFlags 32   -- FLAG_MSAA_4X_HINT
   xt3d_InitWindow 800, 450, "raylib [shapes] example - rlgl triangle (xTalk)"
   xt3d_ClearWindowState 128
   put "400,150" & cr & "300,300" & cr & "500,300" into sStart
   put sStart into sPos   -- one corner a line: x,y
   put -1 into sIndex
   put false into sLines
end xtExSetup

on xtExUpdate
   local i, tMouse, tDelta, tP
   if xt3d_IsKeyPressed(32) then put not sLines into sLines   -- KEY_SPACE
   put xt3d_GetMousePosition() into tMouse
   repeat with i = 1 to 3
      put line i of sPos into tP
      if xt3d_CheckCollisionPointCircle(item 1 of tMouse, item 2 of tMouse, item 1 of tP, item 2 of tP, 8) \
            and xt3d_IsMouseButtonDown(0) then
         put i - 1 into sIndex
         exit repeat
      end if
   end repeat
   if sIndex <> -1 then
      put xt3d_GetMouseDelta() into tDelta
      put line sIndex + 1 of sPos into tP
      put (item 1 of tP + item 1 of tDelta) & "," & (item 2 of tP + item 2 of tDelta) into line sIndex + 1 of sPos
   end if
   if xt3d_IsMouseButtonReleased(0) then put -1 into sIndex
   if xt3d_IsKeyPressed(263) then xt3d_rlEnableBackfaceCulling    -- KEY_LEFT
   if xt3d_IsKeyPressed(262) then xt3d_rlDisableBackfaceCulling   -- KEY_RIGHT
   if xt3d_IsKeyPressed(82) then                                  -- KEY_R
      put sStart into sPos
      xt3d_rlEnableBackfaceCulling
   end if
end xtExUpdate

-- one corner: its colour, then its vertex
command xtCorner i, r, g, b
   xt3d_rlColor4ub r, g, b, 255
   xt3d_rlVertex2f item 1 of line i of sPos, item 2 of line i of sPos
end xtCorner

on xtExDraw
   local i, tMouse, tP
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   if sLines then
      xt3d_rlBegin 1   -- RL_LINES: two vertices a line
      xtCorner 1, 255, 0, 0
      xtCorner 2, 0, 255, 0
      xtCorner 2, 0, 255, 0
      xtCorner 3, 0, 0, 255
      xtCorner 3, 0, 0, 255
      xtCorner 1, 255, 0, 0
      xt3d_rlEnd
   else
      xt3d_rlBegin 4   -- RL_TRIANGLES
      xtCorner 1, 255, 0, 0
      xtCorner 2, 0, 255, 0
      xtCorner 3, 0, 0, 255
      xt3d_rlEnd
   end if
   put xt3d_GetMousePosition() into tMouse
   repeat with i = 1 to 3
      put line i of sPos into tP
      if xt3d_CheckCollisionPointCircle(item 1 of tMouse, item 2 of tMouse, item 1 of tP, item 2 of tP, 8) then
         xt3d_DrawCircleV item 1 of tP, item 2 of tP, 8, 80,80,80,127   -- ColorAlpha(DARKGRAY, 0.5)
      end if
      if i - 1 = sIndex then xt3d_DrawCircleV item 1 of tP, item 2 of tP, 8, 80,80,80,255   -- DARKGRAY
      xt3d_DrawCircleLinesV item 1 of tP, item 2 of tP, 8, 0,0,0,255   -- BLACK
   end repeat
   xt3d_DrawText "SPACE: Toggle lines mode", 10, 10, 20, 80,80,80,255
   xt3d_DrawText "LEFT-RIGHT: Toggle backface culling", 10, 40, 20, 80,80,80,255
   xt3d_DrawText "MOUSE: Click and drag vertex points", 10, 70, 20, 80,80,80,255
   xt3d_DrawText "R: Reset triangle to start positions", 10, 100, 20, 80,80,80,255
end xtExDraw

on xtExFree
   xt3d_rlEnableBackfaceCulling   -- raylib's default, for whatever runs next in this window
end xtExFree
