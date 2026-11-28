script "shapes_rectangle_scaling"
-- ===========================================================================================
-- shapes_rectangle_scaling: our xTalk version of the raylib example "shapes_rectangle_scaling" (shapes/shapes_rectangle_scaling.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: resizing a rectangle by dragging its bottom-right corner.
-- Keys: drag the corner mark with the left mouse button.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_rectangle_scaling
--
-- Original example: raylib [shapes] example "shapes_rectangle_scaling"
--   Copyright (c) 2018-2025 Vlad Adrian (@demizdor) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes rectangle scaling - Esc in the raylib window ends it"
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

constant kMark = 12   -- MOUSE_SCALE_MARK_SIZE
constant kLeft = 0    -- MOUSE_BUTTON_LEFT

local sRecX, sRecY, sRecW, sRecH, sReady, sScaling

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shapes] example - rectangle scaling (xTalk)"
   xt3d_ClearWindowState 128
   put 100 into sRecX
   put 100 into sRecY
   put 200 into sRecW
   put 80 into sRecH
   put false into sReady
   put false into sScaling
end xtExSetup

on xtExUpdate
   local tMX, tMY
   put xt3d_GetMouseX() into tMX
   put xt3d_GetMouseY() into tMY
   if xt3d_CheckCollisionPointRec(tMX, tMY, sRecX + sRecW - kMark, sRecY + sRecH - kMark, kMark, kMark) then
      put true into sReady
      if xt3d_IsMouseButtonPressed(kLeft) then
         put true into sScaling
      end if
   else
      put false into sReady
   end if
   if sScaling then
      put true into sReady
      put tMX - sRecX into sRecW
      put tMY - sRecY into sRecH
      if sRecW < kMark then put kMark into sRecW
      if sRecH < kMark then put kMark into sRecH
      if sRecW > xt3d_GetScreenWidth() - sRecX then put xt3d_GetScreenWidth() - sRecX into sRecW
      if sRecH > xt3d_GetScreenHeight() - sRecY then put xt3d_GetScreenHeight() - sRecY into sRecH
      if xt3d_IsMouseButtonReleased(kLeft) then put false into sScaling
   end if
end xtExUpdate

on xtExDraw
   local tR, tB
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawText "Scale rectangle dragging from bottom-right corner!", 10, 10, 20, 130,130,130,255   -- GRAY
   xt3d_DrawRectangleRec sRecX, sRecY, sRecW, sRecH, 0,228,48,127   -- Fade(GREEN, 0.5)
   if sReady then
      put sRecX + sRecW into tR
      put sRecY + sRecH into tB
      xt3d_DrawRectangleLinesEx sRecX, sRecY, sRecW, sRecH, 1, 230,41,55,255   -- RED
      xt3d_DrawTriangle tR - kMark, tB, tR, tB, tR, tB - kMark, 230,41,55,255   -- RED
   end if
end xtExDraw

on xtExFree
end xtExFree
