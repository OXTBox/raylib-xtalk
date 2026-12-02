script "core_highdpi_demo"
-- ===========================================================================================
-- core_highdpi_demo: our xTalk version of the raylib example "core_highdpi_demo" (core/core_highdpi_demo.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: two rulers, one in "logical points" (what the script asks for) and one in "physical pixels" (what the screen gets), and the display scale, so Windows display scaling can be seen.
-- Keys: N moves the window to the next monitor (with more than one); resize the window (at least 450 x 450). Best tried with Windows display scaling above 100%.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_highdpi_demo
--
-- Original example: raylib [core] example "core_highdpi_demo"
--   Copyright (c) 2025 Jonathan Marler (@marler8997), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core highdpi demo - Esc in the raylib window ends it"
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

constant kCell = 50
constant kMinTextSpace = 30
constant kKeyN = 78

local sFont, sDpiX, sMonitor, sMonitors
local sDescY, sLabelY, sTop, sBottom, sPixTop, sPixBottom, sPixLabelY, sPixDescY

-- DrawTextCenter: text centred on x,y with the default font, spacing 3
command xtTextCenter pText, pX, pY, pSize, pR, pG, pB, pA
   local tSize
   put xt3d_MeasureTextEx(sFont, pText, pSize, 3) into tSize
   xt3d_DrawTextEx sFont, pText, pX - item 1 of tSize / 2, pY - item 2 of tSize / 2, pSize, 3, pR, pG, pB, pA
end xtTextCenter

on xtExSetup
   -- FLAG_WINDOW_HIGHDPI (8192) + FLAG_WINDOW_RESIZABLE (4), before the window is made
   xt3d_SetConfigFlags 8192 + 4
   xt3d_InitWindow 800, 450, "raylib [core] example - highdpi demo (xTalk)"
   xt3d_ClearWindowState 128
   xt3d_SetWindowMinSize 450, 450
   put xt3d_GetFontDefault() into sFont   -- once: each call makes a new handle (ISSUES 0038)
   put 120 into sDescY
   put sDescY + 30 into sLabelY
   put sLabelY + 30 into sTop
   put sTop + 80 into sBottom
   put sBottom - 20 into sPixTop
   put sPixTop + 80 into sPixBottom
   put sPixBottom + 30 into sPixLabelY
   put sPixLabelY + 30 into sPixDescY
end xtExSetup

on xtExUpdate
   put xt3d_GetMonitorCount() into sMonitors
   local tNext
   if sMonitors > 1 and xt3d_IsKeyPressed(kKeyN) then
      put (xt3d_GetCurrentMonitor() + 1) mod sMonitors into tNext
      xt3d_SetWindowMonitor tNext
   end if
   put xt3d_GetCurrentMonitor() into sMonitor
   put item 1 of xt3d_GetWindowScaleDPI() into sDpiX
   if sDpiX <= 0 then put 1 into sDpiX
end xtExUpdate

on xtExDraw
   local tW, tRW, tCenter, i, tOdd, tX, tLastTextX, tCellPx, tSize
   put xt3d_GetScreenWidth() into tW
   put xt3d_GetRenderWidth() into tRW
   put tW div 2 into tCenter
   put kCell / sDpiX into tCellPx
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xtTextCenter format("Dpi Scale: %f", sDpiX), tCenter, 30, 40, 80,80,80,255   -- DARKGRAY
   xtTextCenter format("Monitor: %d/%d ([N] next monitor)", sMonitor + 1, sMonitors), tCenter, 70, 20, 200,200,200,255   -- LIGHTGRAY
   xtTextCenter format("Window is %d " & quote & "logical points" & quote & " wide", tW), tCenter, sDescY, 20, 255,161,0,255   -- ORANGE

   put true into tOdd
   put kCell into i
   repeat while i < tW   -- (a stepped repeat with would run one step past its end)
      if tOdd then xt3d_DrawRectangle i, sTop, kCell, sBottom - sTop, 255,161,0,255
      xtTextCenter i, i, sLabelY, 10, 200,200,200,255
      xt3d_DrawLine i, sLabelY + 10, i, sBottom, 130,130,130,255   -- GRAY
      put not tOdd into tOdd
      add kCell to i
   end repeat

   put true into tOdd
   put -kMinTextSpace into tLastTextX
   put kCell into i
   repeat while i < tRW
      put trunc(i / sDpiX) into tX
      if tOdd then xt3d_DrawRectangle tX, sPixTop, trunc(tCellPx), sPixBottom - sPixTop, 0,121,241,100
      xt3d_DrawLine tX, sPixTop, trunc(i / sDpiX), sPixLabelY - 10, 130,130,130,255
      if tX - tLastTextX >= kMinTextSpace then
         xtTextCenter i, tX, sPixLabelY, 10, 200,200,200,255
         put tX into tLastTextX
      end if
      put not tOdd into tOdd
      add kCell to i
   end repeat

   xtTextCenter format("Window is %d " & quote & "physical pixels" & quote & " wide", tRW), tCenter, sPixDescY, 20, 0,121,241,255   -- BLUE

   put xt3d_MeasureTextEx(sFont, "Can you see this?", 20, 3) into tSize
   xt3d_DrawTextEx sFont, "Can you see this?", tW - item 1 of tSize - 5, xt3d_GetScreenHeight() - item 2 of tSize - 5, 20, 3, 200,200,200,255
end xtExDraw

on xtExFree
end xtExFree
