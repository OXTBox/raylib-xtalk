script "shapes_lines_drawing"
-- ===========================================================================================
-- shapes_lines_drawing: our xTalk version of the raylib example "shapes_lines_drawing" (shapes/shapes_lines_drawing.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: drawing smooth lines with the mouse, the colour running through the rainbow as you move.
-- Keys: left drag draws, right drag erases, middle click clears, mouse wheel = line thickness.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_lines_drawing
--
-- Original example: raylib [shapes] example "shapes_lines_drawing"
--   Copyright (c) 2025 Robin (@RobinsAviary), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes lines drawing - Esc in the raylib window ends it"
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

constant kLeft = 0
constant kRight = 1
constant kMiddle = 2

local sStartText, sPrevX, sPrevY, sCanvas, sTexture, sThick, sHue, sLeftDown

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shapes] example - lines drawing (xTalk)"
   xt3d_ClearWindowState 128
   put true into sStartText
   put xt3d_GetMouseX() into sPrevX
   put xt3d_GetMouseY() into sPrevY
   put xt3d_LoadRenderTexture(800, 450) into sCanvas
   put xt3d_RenderTextureGetTexture(sCanvas) into sTexture
   put 8 into sThick
   put 0 into sHue
   xtExClear
end xtExSetup

command xtExClear
   xt3d_BeginTextureMode sCanvas
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_EndTextureMode
end xtExClear

on xtExUpdate
   local tRightDown, tMX, tMY, tC
   put xt3d_GetMouseX() into tMX
   put xt3d_GetMouseY() into tMY
   if xt3d_IsMouseButtonPressed(kLeft) and sStartText then put false into sStartText
   if xt3d_IsMouseButtonPressed(kMiddle) then xtExClear
   put xt3d_IsMouseButtonDown(kLeft) into sLeftDown
   put xt3d_IsMouseButtonDown(kRight) into tRightDown
   if sLeftDown or tRightDown then
      if sLeftDown then
         -- the hue moves with the distance the mouse went (Vector2Distance / 3)
         add sqrt((tMX - sPrevX) ^ 2 + (tMY - sPrevY) ^ 2) / 3 to sHue
         repeat while sHue >= 360
            subtract 360 from sHue
         end repeat
         put xt3d_ColorFromHSV(sHue, 1, 1) into tC
      else
         put "245,245,245,255" into tC   -- RAYWHITE: the eraser
      end if
      xt3d_BeginTextureMode sCanvas
      xt3d_DrawCircleV sPrevX, sPrevY, sThick / 2, item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC
      xt3d_DrawCircleV tMX, tMY, sThick / 2, item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC
      xt3d_DrawLineEx sPrevX, sPrevY, tMX, tMY, sThick, item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC
      xt3d_EndTextureMode
   end if
   put max(1, min(500, sThick + xt3d_GetMouseWheelMove())) into sThick   -- Clamp
   put tMX into sPrevX
   put tMY into sPrevY
end xtExUpdate

on xtExDraw
   xt3d_DrawTextureRec sTexture, 0, 0, 800, -450, 0, 0, 255,255,255,255   -- the canvas, upright
   if not sLeftDown then xt3d_DrawCircleLinesV xt3d_GetMouseX(), xt3d_GetMouseY(), sThick / 2, 127,127,127,127
   if sStartText then xt3d_DrawText "try clicking and dragging!", 275, 215, 20, 200,200,200,255   -- LIGHTGRAY
end xtExDraw

on xtExFree
   if sCanvas > 0 then xt3d_UnloadRenderTexture sCanvas
   put 0 into sCanvas
end xtExFree
