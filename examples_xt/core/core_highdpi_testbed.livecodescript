script "core_highdpi_testbed"
-- ===========================================================================================
-- core_highdpi_testbed: our xTalk version of the raylib example "core_highdpi_testbed" (core/core_highdpi_testbed.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a pixel grid with the monitor, window position, screen size, render size and display scale written on it, and a cross-hair on the mouse: what Windows display scaling (125%, 150%...) does to a raylib window.
-- Keys: Space = borderless windowed on/off; F = full screen on/off; drag the window to another monitor; resize it. Best tried with Windows display scaling above 100% and on each monitor.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_highdpi_testbed
--
-- Original example: raylib [core] example "core_highdpi_testbed"
--   Copyright (c) 2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core highdpi testbed - Esc in the raylib window ends it"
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

constant kGrid = 40   -- grid spacing in pixels
constant kKeySpace = 32
constant kKeyF = 70

local sScale, sMouse, sMonitor, sWinPos

on xtExSetup
   -- FLAG_WINDOW_RESIZABLE (4) + FLAG_WINDOW_HIGHDPI (8192), before the window is made
   xt3d_SetConfigFlags 4 + 8192
   xt3d_InitWindow 800, 450, "raylib [core] example - highdpi testbed (xTalk)"
   xt3d_ClearWindowState 128
end xtExSetup

on xtExUpdate
   put xt3d_GetMousePosition() into sMouse
   put xt3d_GetCurrentMonitor() into sMonitor
   put xt3d_GetWindowScaleDPI() into sScale
   put xt3d_GetWindowPosition() into sWinPos
   if xt3d_IsKeyPressed(kKeySpace) then xt3d_ToggleBorderlessWindowed
   if xt3d_IsKeyPressed(kKeyF) then xt3d_ToggleFullscreen
end xtExUpdate

on xtExDraw
   local tW, tH, h, v, tMX, tMY, tLabelY
   put xt3d_GetScreenWidth() into tW
   put xt3d_GetScreenHeight() into tH
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   repeat with h = 0 to tH div kGrid
      xt3d_DrawText format("%02d", h * kGrid), 4, h * kGrid - 4, 10, 130,130,130,255   -- GRAY
      xt3d_DrawLine 24, h * kGrid, tW, h * kGrid, 200,200,200,255   -- LIGHTGRAY
   end repeat
   repeat with v = 0 to tW div kGrid
      xt3d_DrawText format("%02d", v * kGrid), v * kGrid - 10, 4, 10, 130,130,130,255
      xt3d_DrawLine v * kGrid, 20, v * kGrid, tH, 200,200,200,255
   end repeat

   xt3d_DrawText format("CURRENT MONITOR: %d/%d (%dx%d)", sMonitor + 1, xt3d_GetMonitorCount(), \
         xt3d_GetMonitorWidth(sMonitor), xt3d_GetMonitorHeight(sMonitor)), 50, 50, 20, 80,80,80,255   -- DARKGRAY
   xt3d_DrawText format("WINDOW POSITION: %dx%d", trunc(item 1 of sWinPos), trunc(item 2 of sWinPos)), 50, 90, 20, 80,80,80,255
   xt3d_DrawText format("SCREEN SIZE: %dx%d", tW, tH), 50, 130, 20, 80,80,80,255
   xt3d_DrawText format("RENDER SIZE: %dx%d", xt3d_GetRenderWidth(), xt3d_GetRenderHeight()), 50, 170, 20, 80,80,80,255
   xt3d_DrawText format("SCALE FACTOR: %.2fx%.2f", item 1 of sScale, item 2 of sScale), 50, 210, 20, 130,130,130,255

   -- the corners
   xt3d_DrawRectangle 0, 0, 30, 60, 230,41,55,255   -- RED
   xt3d_DrawRectangle tW - 30, tH - 60, 30, 60, 0,121,241,255   -- BLUE

   -- the mouse
   put item 1 of sMouse into tMX
   put item 2 of sMouse into tMY
   xt3d_DrawCircleV tMX, tMY, 20, 190,33,55,255   -- MAROON
   xt3d_DrawRectangle tMX - 25, tMY, 50, 2, 0,0,0,255
   xt3d_DrawRectangle tMX, tMY - 25, 2, 50, 0,0,0,255
   if tMY > tH - 60 then
      put trunc(tMY) - 46 into tLabelY
   else
      put trunc(tMY) + 30 into tLabelY
   end if
   xt3d_DrawText format("[%d,%d]", xt3d_GetMouseX(), xt3d_GetMouseY()), trunc(tMX) - 44, tLabelY, 20, 0,0,0,255
end xtExDraw

on xtExFree
end xtExFree
