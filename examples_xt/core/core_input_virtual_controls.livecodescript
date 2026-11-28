script "core_input_virtual_controls"
-- ===========================================================================================
-- core_input_virtual_controls: our xTalk version of the raylib example "core_input_virtual_controls" (core/core_input_virtual_controls.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: an on-screen D-pad: touch or click its buttons to move the player.
-- Keys: hold the left mouse button (or touch) on a D-pad arrow.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_input_virtual_controls
--
-- Original example: raylib [core] example "core_input_virtual_controls"
--   Copyright (c) 2024-2025 GreenSnakeLinux (@GreenSnakeLinux) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core input virtual controls - Esc in the raylib window ends it"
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

constant kR = 30   -- button radius
local sPlayerX, sPlayerY, sBtn   -- sBtn[i] = x,y of button i (0 up, 1 left, 2 right, 3 down)

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [core] example - input virtual controls (xTalk)"
   xt3d_ClearWindowState 128   -- FLAG_WINDOW_HIDDEN off: make sure it shows
   put 100, 350 - kR * 1.5 into sBtn[0]   -- the pad's centre is 100,350
   put 100 - kR * 1.5, 350 into sBtn[1]
   put 100 + kR * 1.5, 350 into sBtn[2]
   put 100, 350 + kR * 1.5 into sBtn[3]
   put 800 / 2 into sPlayerX
   put 450 / 2 into sPlayerY
end xtExSetup

-- the button under the touch or the held mouse, -1 for none (the C's diamond test: |dx| + |dy| < radius)
function xtExPressed
   local tX, tY, tTouch
   put xt3d_GetTouchPointCount() > 0 into tTouch
   if tTouch then
      put xt3d_GetTouchX() into tX
      put xt3d_GetTouchY() into tY
   else
      if not xt3d_IsMouseButtonDown(0) then return -1   -- MOUSE_BUTTON_LEFT
      put xt3d_GetMouseX() into tX
      put xt3d_GetMouseY() into tY
   end if
   repeat with i = 0 to 3
      if abs(item 1 of sBtn[i] - tX) + abs(item 2 of sBtn[i] - tY) < kR then return i
   end repeat
   return -1
end xtExPressed

on xtExUpdate
   local tStep
   put 75 * xt3d_GetFrameTime() into tStep
   switch xtExPressed()
      case 0
         subtract tStep from sPlayerY
         break
      case 1
         subtract tStep from sPlayerX
         break
      case 2
         add tStep to sPlayerX
         break
      case 3
         add tStep to sPlayerY
         break
   end switch
end xtExUpdate

-- the arrow triangle on button pWhich (corners counter-clockwise, as raylib draws them)
on xtExArrow pWhich, pR, pG, pB
   local x, y
   put item 1 of sBtn[pWhich] into x
   put item 2 of sBtn[pWhich] into y
   switch pWhich
      case 0
         xt3d_DrawTriangle x, y - 12, x - 9, y + 9, x + 9, y + 9, pR, pG, pB, 255
         break
      case 1
         xt3d_DrawTriangle x + 9, y - 9, x - 12, y, x + 9, y + 9, pR, pG, pB, 255
         break
      case 2
         xt3d_DrawTriangle x + 12, y, x - 9, y - 9, x - 9, y + 9, pR, pG, pB, 255
         break
      case 3
         xt3d_DrawTriangle x - 9, y - 9, x, y + 12, x + 9, y - 9, pR, pG, pB, 255
         break
   end switch
end xtExArrow

on xtExDraw
   local tPressed
   put xtExPressed() into tPressed
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawCircleV sPlayerX, sPlayerY, 50, 190,33,55,255   -- MAROON
   repeat with i = 0 to 3
      if i = tPressed then
         xt3d_DrawCircleV item 1 of sBtn[i], item 2 of sBtn[i], kR, 80,80,80,255   -- DARKGRAY
      else
         xt3d_DrawCircleV item 1 of sBtn[i], item 2 of sBtn[i], kR, 0,0,0,255
      end if
   end repeat
   xtExArrow 0, 253,249,0   -- YELLOW
   xtExArrow 1, 0,121,241   -- BLUE
   xtExArrow 2, 230,41,55   -- RED
   xtExArrow 3, 0,228,48    -- GREEN
   xt3d_DrawText "move the player with D-Pad buttons", 10, 10, 20, 80,80,80,255
end xtExDraw

on xtExFree
end xtExFree
