script "core_2d_camera_mouse_zoom"
-- ===========================================================================================
-- core_2d_camera_mouse_zoom: our xTalk version of the raylib example "core_2d_camera_mouse_zoom" (core/core_2d_camera_mouse_zoom.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a 2D camera that zooms toward the mouse; the background grid is raylib's 3D grid turned flat with rlgl's matrix calls (rlPushMatrix, rlTranslatef, rlRotatef).
-- Keys: 1 / 2 choose the zoom: the mouse wheel, or hold the right button and move left/right; left button drags the view.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_2d_camera_mouse_zoom
--
-- Original example: raylib [core] example "core_2d_camera_mouse_zoom"
--   Copyright (c) 2022-2025 Jeffery Myers (@JeffM2501), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core 2d camera mouse zoom - Esc in the raylib window ends it"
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

local sCamera, sMode, sOffX, sOffY, sTargetX, sTargetY, sZoom, sFont

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [core] example - 2d camera mouse zoom (xTalk)"
   xt3d_ClearWindowState 128
   put 0 into sOffX
   put 0 into sOffY
   put 0 into sTargetX
   put 0 into sTargetY
   put 1 into sZoom
   put xt3d_Camera2DCreate(0, 0, 0, 0, 0, 1) into sCamera
   put 0 into sMode
   put xt3d_GetFontDefault() into sFont   -- once: every call makes a new handle (ISSUES 0038)
end xtExSetup

-- the camera's offset goes to the mouse and its target to the world point under it, so the zoom centres there
command xtZoomAtMouse
   local tMouse, tWorld, sx, sy
   put xt3d_GetMousePosition() into tMouse
   put xt3d_GetScreenToWorld2D(item 1 of tMouse, item 2 of tMouse, sCamera) into tWorld
   put xt3d_GetRenderWidth() / xt3d_GetScreenWidth() into sx   -- renderScale (high-DPI screens)
   put xt3d_GetRenderHeight() / xt3d_GetScreenHeight() into sy
   put item 1 of tMouse * sx into sOffX
   put item 2 of tMouse * sy into sOffY
   put item 1 of tWorld into sTargetX
   put item 2 of tWorld into sTargetY
end xtZoomAtMouse

on xtExUpdate
   local tDelta, tWheel
   if xt3d_IsKeyPressed(49) then          -- KEY_ONE
      put 0 into sMode
   else if xt3d_IsKeyPressed(50) then     -- KEY_TWO
      put 1 into sMode
   end if
   if xt3d_IsMouseButtonDown(0) then
      put xt3d_GetMouseDelta() into tDelta
      subtract item 1 of tDelta / sZoom from sTargetX
      subtract item 2 of tDelta / sZoom from sTargetY
   end if
   if sMode = 0 then
      put xt3d_GetMouseWheelMove() into tWheel
      if tWheel <> 0 then
         xt3d_Camera2DSet sCamera, sOffX, sOffY, sTargetX, sTargetY, 0, sZoom
         xtZoomAtMouse
         put max(0.125, min(64, exp(ln(sZoom) + 0.2 * tWheel))) into sZoom
      end if
   else
      if xt3d_IsMouseButtonPressed(1) then   -- MOUSE_BUTTON_RIGHT
         xt3d_Camera2DSet sCamera, sOffX, sOffY, sTargetX, sTargetY, 0, sZoom
         xtZoomAtMouse
      end if
      if xt3d_IsMouseButtonDown(1) then
         put max(0.125, min(64, exp(ln(sZoom) + 0.005 * item 1 of xt3d_GetMouseDelta()))) into sZoom
      end if
   end if
   xt3d_Camera2DSet sCamera, sOffX, sOffY, sTargetX, sTargetY, 0, sZoom
end xtExUpdate

on xtExDraw
   local tMouse
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode2D sCamera
   -- the 3D grid laid flat: moved down 25 cells, turned 90 degrees about x
   xt3d_rlPushMatrix
   xt3d_rlTranslatef 0, 25 * 50, 0
   xt3d_rlRotatef 90, 1, 0, 0
   xt3d_DrawGrid 100, 50
   xt3d_rlPopMatrix
   xt3d_DrawCircle xt3d_GetScreenWidth() div 2, xt3d_GetScreenHeight() div 2, 50, 190,33,55,255   -- MAROON
   xt3d_EndMode2D
   put xt3d_GetMousePosition() into tMouse
   xt3d_DrawCircleV item 1 of tMouse, item 2 of tMouse, 4, 80,80,80,255   -- DARKGRAY
   xt3d_DrawTextEx sFont, "[" & xt3d_GetMouseX() & ", " & xt3d_GetMouseY() & "]", item 1 of tMouse - 44, item 2 of tMouse - 24, 20, 2, 0,0,0,255
   xt3d_DrawText "[1][2] Select mouse zoom mode (Wheel or Move)", 20, 20, 20, 80,80,80,255
   if sMode = 0 then
      xt3d_DrawText "Mouse left button drag to move, mouse wheel to zoom", 20, 50, 20, 80,80,80,255
   else
      xt3d_DrawText "Mouse left button drag to move, mouse press and move to zoom", 20, 50, 20, 80,80,80,255
   end if
end xtExDraw

on xtExFree
   if sCamera > 0 then xt3d_Camera2DFree sCamera
   put 0 into sCamera
   put 0 into sFont   -- the default font belongs to raylib
end xtExFree
