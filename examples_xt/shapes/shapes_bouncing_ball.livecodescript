script "shapes_bouncing_ball"
-- ===========================================================================================
-- shapes_bouncing_ball: our xTalk version of the raylib example "shapes_bouncing_ball" (shapes/shapes_bouncing_ball.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a ball bouncing off the window edges, with gravity you can switch off, and a pause.
-- Keys: Space pauses; G turns gravity on and off.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
--
-- Original example: raylib [shapes] example "shapes_bouncing_ball"
--   Copyright (c) 2013-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to Ramon Santamaria and the raylib
--   contributors: raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes bouncing ball - Esc in the raylib window ends it"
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

constant kKeyG = 71
constant kKeySpace = 32
constant kRadius = 20
constant kGravity = 0.2

local sBallX, sBallY, sSpeedX, sSpeedY, bGravity, bPause, sFrames

on xtExSetup
   xt3d_SetConfigFlags 32   -- FLAG_MSAA_4X_HINT (smooth edges): before InitWindow
   xt3d_InitWindow 800, 450, "raylib [shapes] example - bouncing ball (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_GetScreenWidth() / 2 into sBallX
   put xt3d_GetScreenHeight() / 2 into sBallY
   put 5 into sSpeedX
   put 4 into sSpeedY
   put true into bGravity
   put false into bPause
   put 0 into sFrames
end xtExSetup

on xtExUpdate
   if xt3d_IsKeyPressed(kKeyG) then put not bGravity into bGravity
   if xt3d_IsKeyPressed(kKeySpace) then put not bPause into bPause

   if not bPause then
      add sSpeedX to sBallX
      add sSpeedY to sBallY
      if bGravity then add kGravity to sSpeedY
      -- walls: bounce
      if sBallX >= xt3d_GetScreenWidth() - kRadius or sBallX <= kRadius then
         put sSpeedX * -1 into sSpeedX
      end if
      if sBallY >= xt3d_GetScreenHeight() - kRadius or sBallY <= kRadius then
         put sSpeedY * -0.95 into sSpeedY
      end if
   else
      add 1 to sFrames
   end if
end xtExUpdate

on xtExDraw
   local tH
   put xt3d_GetScreenHeight() into tH
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawCircleV sBallX, sBallY, kRadius, 190,33,55,255   -- MAROON
   xt3d_DrawText "PRESS SPACE to PAUSE BALL MOVEMENT", 10, tH - 25, 20, 200,200,200,255   -- LIGHTGRAY
   if bGravity then
      xt3d_DrawText "GRAVITY: ON (Press G to disable)", 10, tH - 50, 20, 0,117,44,255   -- DARKGREEN
   else
      xt3d_DrawText "GRAVITY: OFF (Press G to enable)", 10, tH - 50, 20, 230,41,55,255   -- RED
   end if
   -- on pause, a blinking message
   if bPause and (sFrames div 30) mod 2 is 1 then
      xt3d_DrawText "PAUSED", 350, 200, 30, 130,130,130,255   -- GRAY
   end if
   xt3d_DrawFPS 10, 10
end xtExDraw

on xtExFree
end xtExFree
