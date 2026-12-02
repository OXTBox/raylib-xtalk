script "core_window_should_close"
-- ===========================================================================================
-- core_window_should_close: our xTalk version of the raylib example "core_window_should_close" (core/core_window_should_close.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: asking before closing: Esc or the close box asks "exit? [Y/N]" instead of closing at once.
-- Keys: Esc (or the close box) asks; Y closes, N goes back.
--       Esc or the close box asks first, Y ends it; closing this small stack ends it at once.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_window_should_close
--
-- Original example: raylib [core] example "core_window_should_close"
--   Copyright (c) 2013-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core window should close - Esc then Y in the raylib window ends it"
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

-- (this example has its own xtExFrame: in its part below)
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

constant kKeyEscape = 256
constant kKeyY = 89
constant kKeyN = 78

local sAsking

-- this example ends its own way (Y), so its frame replaces the shared one
on xtExFrame
   if sRunning is not true then exit xtExFrame
   xtExUpdate
   if sRunning is not true then exit xtExFrame   -- Y was pressed: stopped
   xt3d_BeginDrawing
   xtExDraw
   xt3d_EndDrawing
   send "xtExFrame" to me in kFrameMS milliseconds
end xtExFrame

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [core] example - window should close (xTalk)"
   xt3d_ClearWindowState 128
   xt3d_SetExitKey 0   -- KEY_NULL: Esc no longer closes the window, the close box still asks
   put false into sAsking
end xtExSetup

on xtExUpdate
   if xt3d_WindowShouldClose() or xt3d_IsKeyPressed(kKeyEscape) then put true into sAsking
   if sAsking then
      if xt3d_IsKeyPressed(kKeyY) then
         xtExStop
      else if xt3d_IsKeyPressed(kKeyN) then
         put false into sAsking
      end if
   end if
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   if sAsking then
      xt3d_DrawRectangle 0, 100, 800, 200, 0,0,0,255   -- BLACK
      xt3d_DrawText "Are you sure you want to exit program? [Y/N]", 40, 180, 30, 255,255,255,255   -- WHITE
   else
      xt3d_DrawText "Try to close the window to get confirmation message!", 120, 200, 20, 200,200,200,255   -- LIGHTGRAY
   end if
end xtExDraw

on xtExFree
   xt3d_SetExitKey 256   -- KEY_ESCAPE back, for whatever opens a raylib window next
end xtExFree
