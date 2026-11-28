script "shapes_easings_ball"
-- ===========================================================================================
-- shapes_easings_ball: our xTalk version of the raylib example "shapes_easings_ball" (shapes/shapes_easings_ball.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: easing curves: the ball springs in (elastic out), swells (elastic in), then fades (cubic out).
-- Keys: Enter plays it again at the end; R restarts the step it is on.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_easings_ball
--
-- Original example: raylib [shapes] example "shapes_easings_ball"
--   Copyright (c) 2014-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes easings ball - Esc in the raylib window ends it"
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
constant kKeyR = 82

local sBallX, sRadius, sAlpha, sState, sFrames

-- raylib's reasings.h, the three this example uses: pT = time, pB = start, pC = change, pD = duration
function xtExElasticOut pT, pB, pC, pD
   local tP, tS
   if pT = 0 then return pB
   put pT / pD into pT
   if pT = 1 then return pB + pC
   put pD * 0.3 into tP
   put tP / 4 into tS
   return pC * 2 ^ (-10 * pT) * sin((pT * pD - tS) * (2 * pi) / tP) + pC + pB
end xtExElasticOut

function xtExElasticIn pT, pB, pC, pD
   local tP, tS, tPost
   if pT = 0 then return pB
   put pT / pD into pT
   if pT = 1 then return pB + pC
   put pD * 0.3 into tP
   put tP / 4 into tS
   subtract 1 from pT
   put pC * 2 ^ (10 * pT) into tPost
   return -(tPost * sin((pT * pD - tS) * (2 * pi) / tP)) + pB
end xtExElasticIn

function xtExCubicOut pT, pB, pC, pD
   put pT / pD - 1 into pT
   return pC * (pT * pT * pT + 1) + pB
end xtExCubicOut

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shapes] example - easings ball (xTalk)"
   xt3d_ClearWindowState 128
   xtExReset
end xtExSetup

command xtExReset
   put -100 into sBallX
   put 20 into sRadius
   put 0 into sAlpha
   put 0 into sState
   put 0 into sFrames
end xtExReset

on xtExUpdate
   switch sState
      case 0   -- the ball comes in
         add 1 to sFrames
         put trunc(xtExElasticOut(sFrames, -100, 800 / 2 + 100, 120)) into sBallX
         if sFrames >= 120 then
            put 0 into sFrames
            put 1 into sState
         end if
         break
      case 1   -- it grows
         add 1 to sFrames
         put trunc(xtExElasticIn(sFrames, 20, 500, 200)) into sRadius
         if sFrames >= 200 then
            put 0 into sFrames
            put 2 into sState
         end if
         break
      case 2   -- it fades into the green
         add 1 to sFrames
         put xtExCubicOut(sFrames, 0, 1, 200) into sAlpha
         if sFrames >= 200 then
            put 0 into sFrames
            put 3 into sState
         end if
         break
      case 3
         if xt3d_IsKeyPressed(kKeyEnter) then xtExReset
         break
   end switch
   if xt3d_IsKeyPressed(kKeyR) then put 0 into sFrames
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   if sState >= 2 then xt3d_DrawRectangle 0, 0, 800, 450, 0,228,48,255   -- GREEN
   -- Fade(RED, 1 - alpha); a radius below 0 draws nothing in raylib, so it is kept at 0 or more
   xt3d_DrawCircle sBallX, 200, max(0, sRadius), 230,41,55, trunc(255 * max(0, min(1, 1 - sAlpha)))
   if sState is 3 then xt3d_DrawText "PRESS [ENTER] TO PLAY AGAIN!", 240, 200, 20, 0,0,0,255
end xtExDraw

on xtExFree
end xtExFree
