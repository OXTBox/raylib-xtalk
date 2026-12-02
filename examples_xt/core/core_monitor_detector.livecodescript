script "core_monitor_detector"
-- ===========================================================================================
-- core_monitor_detector: our xTalk version of the raylib example "core_monitor_detector" (core/core_monitor_detector.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: every monitor Windows reports, drawn to scale where they sit, with name, resolution, refresh rate, physical size and position; the current one is outlined red and the window is a green box on it.
-- Keys: Enter moves the window to the next monitor (with more than one); drag the window to another monitor by hand too.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_monitor_detector
--
-- Original example: raylib [core] example "core_monitor_detector"
--   Copyright (c) 2025 Maicon Santana (@maiconpintoabreu), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core monitor detector - Esc in the raylib window ends it"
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

constant kKeyEnter = 257
constant kW = 800
constant kH = 450

local sMon, sCount, sCurrent, sOffsetX, sScale

on xtExSetup
   xt3d_InitWindow kW, kH, "raylib [core] example - monitor detector (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_GetCurrentMonitor() into sCurrent
   put 0 into sCount
end xtExSetup

on xtExUpdate
   local tMaxW, tMaxH, i, tPos, tRight, tBottom
   put 1 into tMaxW
   put 1 into tMaxH
   put 0 into sOffsetX
   put empty into sMon
   put xt3d_GetMonitorCount() into sCount
   repeat with i = 0 to sCount - 1
      put xt3d_GetMonitorPosition(i) into tPos
      put item 1 of tPos into sMon[i]["x"]
      put item 2 of tPos into sMon[i]["y"]
      put xt3d_GetMonitorName(i) into sMon[i]["name"]
      put xt3d_GetMonitorWidth(i) into sMon[i]["w"]
      put xt3d_GetMonitorHeight(i) into sMon[i]["h"]
      put xt3d_GetMonitorPhysicalWidth(i) into sMon[i]["pw"]
      put xt3d_GetMonitorPhysicalHeight(i) into sMon[i]["ph"]
      put xt3d_GetMonitorRefreshRate(i) into sMon[i]["hz"]
      if sMon[i]["x"] < sOffsetX then put -trunc(sMon[i]["x"]) into sOffsetX
      put trunc(sMon[i]["x"]) + sMon[i]["w"] into tRight
      put trunc(sMon[i]["y"]) + sMon[i]["h"] into tBottom
      if tMaxW < tRight then put tRight into tMaxW
      if tMaxH < tBottom then put tBottom into tMaxH
   end repeat

   if xt3d_IsKeyPressed(kKeyEnter) and sCount > 1 then
      add 1 to sCurrent
      if sCurrent >= sCount then put 0 into sCurrent
      xt3d_SetWindowMonitor sCurrent   -- move the window to that monitor
   else
      put xt3d_GetCurrentMonitor() into sCurrent   -- moved by hand
   end if

   put 0.6 into sScale
   if tMaxH > tMaxW + sOffsetX then
      put sScale * (kH / tMaxH) into sScale
   else
      put sScale * (kW / (tMaxW + sOffsetX)) into sScale
   end if
end xtExUpdate

on xtExDraw
   local i, tX, tY, tW, tH, tInfo, tWin
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawText "Press [Enter] to move window to next monitor available", 20, 20, 20, 80,80,80,255   -- DARKGRAY
   xt3d_DrawRectangleLines 20, 60, kW - 40, kH - 100, 80,80,80,255
   repeat with i = 0 to sCount - 1
      put (sMon[i]["x"] + sOffsetX) * sScale + 140 into tX
      put sMon[i]["y"] * sScale + 80 into tY
      put sMon[i]["w"] * sScale into tW
      put sMon[i]["h"] * sScale into tH
      xt3d_DrawText format("[%d] %s", i, sMon[i]["name"]), trunc(tX) + 10, trunc(tY) + trunc(100 * sScale), trunc(120 * sScale), 0,121,241,255   -- BLUE
      put format("Resolution: [%dpx x %dpx]", sMon[i]["w"], sMon[i]["h"]) & return & \
            format("RefreshRate: [%dhz]", sMon[i]["hz"]) & return & \
            format("Physical Size: [%dmm x %dmm]", sMon[i]["pw"], sMon[i]["ph"]) & return & \
            format("Position: %3.0f x %3.0f", sMon[i]["x"], sMon[i]["y"]) into tInfo
      xt3d_DrawText tInfo, trunc(tX) + 10, trunc(tY) + trunc(200 * sScale), trunc(120 * sScale), 80,80,80,255
      if i is sCurrent then
         xt3d_DrawRectangleLinesEx tX, tY, tW, tH, 5, 230,41,55,255   -- RED
         put xt3d_GetWindowPosition() into tWin
         put (item 1 of tWin + sOffsetX) * sScale + 140 into tX
         put item 2 of tWin * sScale + 80 into tY
         xt3d_DrawRectangleV tX, tY, kW * sScale, kH * sScale, 0,228,48,127   -- Fade(GREEN, 0.5)
      else
         xt3d_DrawRectangleLinesEx tX, tY, tW, tH, 5, 130,130,130,255   -- GRAY
      end if
   end repeat
end xtExDraw

on xtExFree
end xtExFree
