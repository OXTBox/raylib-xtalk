script "core_input_mouse"
-- ===========================================================================================
-- core_input_mouse: our xTalk version of the raylib example "core_input_mouse" (core/core_input_mouse.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: reading the mouse: a ball follows the pointer; each mouse button gives it another colour.
-- Keys: move the mouse; left / middle / right (and side) buttons change the colour; H hides or shows the pointer.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
--
-- Original example: raylib [core] example "core_input_mouse"
--   Copyright (c) 2014-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to Ramon Santamaria and the raylib
--   contributors: raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core input mouse - Esc in the raylib window ends it"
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

constant kKeyH = 72

local sBallX, sBallY, sBallColor

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [core] example - input mouse (xTalk)"
   xt3d_ClearWindowState 128
   put -100 into sBallX
   put -100 into sBallY
   put "0,82,172,255" into sBallColor   -- DARKBLUE
end xtExSetup

on xtExUpdate
   local tPos
   if xt3d_IsKeyPressed(kKeyH) then
      if xt3d_IsCursorHidden() then
         xt3d_ShowCursor
      else
         xt3d_HideCursor
      end if
   end if

   put xt3d_GetMousePosition() into tPos   -- "x,y"
   put item 1 of tPos into sBallX
   put item 2 of tPos into sBallY

   -- mouse buttons: 0 left, 1 right, 2 middle, 3 side, 4 extra, 5 forward, 6 back
   if xt3d_IsMouseButtonPressed(0) then
      put "190,33,55,255" into sBallColor    -- MAROON
   else if xt3d_IsMouseButtonPressed(2) then
      put "0,158,47,255" into sBallColor     -- LIME
   else if xt3d_IsMouseButtonPressed(1) then
      put "0,82,172,255" into sBallColor     -- DARKBLUE
   else if xt3d_IsMouseButtonPressed(3) then
      put "200,122,255,255" into sBallColor  -- PURPLE
   else if xt3d_IsMouseButtonPressed(4) then
      put "253,249,0,255" into sBallColor    -- YELLOW
   else if xt3d_IsMouseButtonPressed(5) then
      put "255,161,0,255" into sBallColor    -- ORANGE
   else if xt3d_IsMouseButtonPressed(6) then
      put "211,176,131,255" into sBallColor  -- BEIGE
   end if
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawCircleV sBallX, sBallY, 40, item 1 of sBallColor, item 2 of sBallColor, item 3 of sBallColor, item 4 of sBallColor
   xt3d_DrawText "move ball with mouse and click mouse button to change color", 10, 10, 20, 80,80,80,255   -- DARKGRAY
   xt3d_DrawText "Press 'H' to toggle cursor visibility", 10, 30, 20, 80,80,80,255
   if xt3d_IsCursorHidden() then
      xt3d_DrawText "CURSOR HIDDEN", 20, 60, 20, 230,41,55,255   -- RED
   else
      xt3d_DrawText "CURSOR VISIBLE", 20, 60, 20, 0,158,47,255   -- LIME
   end if
end xtExDraw

on xtExFree
   xt3d_ShowCursor
end xtExFree
