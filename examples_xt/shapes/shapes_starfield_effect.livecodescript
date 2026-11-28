script "shapes_starfield_effect"
-- ===========================================================================================
-- shapes_starfield_effect: our xTalk version of the raylib example "shapes_starfield_effect" (shapes/shapes_starfield_effect.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: 420 stars rushing towards you, drawn as streaks or as dots.
-- Keys: mouse wheel changes the speed; Space switches lines and circles.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_starfield_effect
--
-- Original example: raylib [shapes] example "shapes_starfield_effect"
--   Copyright (c) 2025 JP Mortiboys (@themushroompirates), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes starfield effect - Esc in the raylib window ends it"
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

constant kStars = 420
constant kKeySpace = 32

local sBg, sSpeed, sLines, sSX, sSY, sSZ, sPX, sPY   -- star i: sSX[i], sSY[i], sSZ[i]; on screen sPX[i], sPY[i]

on xtExSetup
   local i
   xt3d_InitWindow 800, 450, "raylib [shapes] example - starfield effect (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_ColorLerp(0,82,172,255, 0,0,0,255, 0.69) into sBg   -- DARKBLUE towards BLACK
   put 10 / 9 into sSpeed
   put true into sLines
   repeat with i = 1 to kStars
      xtExNewStar i
   end repeat
end xtExSetup

command xtExNewStar i
   put xt3d_GetRandomValue(-400, 400) into sSX[i]
   put xt3d_GetRandomValue(-225, 225) into sSY[i]
   put 1 into sSZ[i]
end xtExNewStar

on xtExUpdate
   local i, tWheel, tDt
   put xt3d_GetMouseWheelMove() into tWheel
   if trunc(tWheel) is not 0 then add 2 * tWheel / 9 to sSpeed
   if sSpeed < 0 then
      put 0.1 into sSpeed
   else if sSpeed > 2 then
      put 2 into sSpeed
   end if
   if xt3d_IsKeyPressed(kKeySpace) then put not sLines into sLines
   put xt3d_GetFrameTime() into tDt
   repeat with i = 1 to kStars
      subtract tDt * sSpeed from sSZ[i]
      if sSZ[i] > 0 then   -- (the C divides by z first and tests after; z at or below 0 means a new star anyway)
         put 400 + sSX[i] / sSZ[i] into sPX[i]
         put 225 + sSY[i] / sSZ[i] into sPY[i]
      end if
      if sSZ[i] <= 0 or sPX[i] < 0 or sPY[i] < 0 or sPX[i] > 800 or sPY[i] > 450 then
         xtExNewStar i
         put 400 + sSX[i] into sPX[i]
         put 225 + sSY[i] into sPY[i]
      end if
   end repeat
end xtExUpdate

on xtExDraw
   local i, t
   xt3d_ClearBackground item 1 of sBg, item 2 of sBg, item 3 of sBg, item 4 of sBg
   repeat with i = 1 to kStars
      if sLines then
         put max(0, min(1, sSZ[i] + 1 / 32)) into t   -- Clamp
         if t - sSZ[i] > 0.001 then
            xt3d_DrawLineV 400 + sSX[i] / t, 225 + sSY[i] / t, sPX[i], sPY[i], 245,245,245,255   -- RAYWHITE
         end if
      else
         xt3d_DrawCircleV sPX[i], sPY[i], sSZ[i] + 5 * (1 - sSZ[i]), 245,245,245,255   -- Lerp(z, 1, 5) = z + 5 * (1 - z)
      end if
   end repeat
   xt3d_DrawText format("[MOUSE WHEEL] Current Speed: %.0f", 9 * sSpeed / 2), 10, 40, 20, 245,245,245,255
   if sLines then
      xt3d_DrawText "[SPACE] Current draw mode: Lines", 10, 70, 20, 245,245,245,255
   else
      xt3d_DrawText "[SPACE] Current draw mode: Circles", 10, 70, 20, 245,245,245,255
   end if
   xt3d_DrawFPS 10, 10
end xtExDraw

on xtExFree
end xtExFree
