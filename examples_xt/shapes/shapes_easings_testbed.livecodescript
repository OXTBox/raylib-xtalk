script "shapes_easings_testbed"
-- ===========================================================================================
-- shapes_easings_testbed: our xTalk version of the raylib example "shapes_easings_testbed" (shapes/shapes_easings_testbed.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: all 28 easings of raylib's reasings.h (written in xTalk), one for x and one for y, on a ball.
-- Keys: Left/Right = x easing, Up/Down = y easing, Enter = play/pause, Space = restart, Q/W and A/S = duration, T = stop at the end or not.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_easings_testbed
--
-- Original example: raylib [shapes] example "shapes_easings_testbed"
--   Copyright (c) 2019-2025 Juan Miguel López (@flashback-fx) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes easings testbed - Esc in the raylib window ends it"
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

constant kFont = 20
constant kNames = "EaseLinearNone,EaseLinearIn,EaseLinearOut,EaseLinearInOut,EaseSineIn,EaseSineOut,EaseSineInOut,EaseCircIn,EaseCircOut,EaseCircInOut,EaseCubicIn,EaseCubicOut,EaseCubicInOut,EaseQuadIn,EaseQuadOut,EaseQuadInOut,EaseExpoIn,EaseExpoOut,EaseExpoInOut,EaseBackIn,EaseBackOut,EaseBackInOut,EaseBounceOut,EaseBounceIn,EaseBounceInOut,EaseElasticIn,EaseElasticOut,EaseElasticInOut,None"
constant kNone = 28   -- EASING_NONE: the ball stays at its start
local sBallX, sBallY, sT, sD, sPaused, sBounded, sEaseX, sEaseY

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shapes] example - easings testbed (xTalk)"
   xt3d_ClearWindowState 128   -- FLAG_WINDOW_HIDDEN off: make sure it shows
   put 100 into sBallX
   put 100 into sBallY
   put 0 into sT
   put 300 into sD
   put true into sPaused
   put true into sBounded
   put kNone into sEaseX
   put kNone into sEaseY
end xtExSetup

-------------------------------------------------------------------------- reasings.h (t time, b start, c change, d duration)

function xtExBounceOut t, b, c, d
   put t / d into t
   if t < 1 / 2.75 then return c * (7.5625 * t * t) + b
   if t < 2 / 2.75 then
      subtract 1.5 / 2.75 from t
      return c * (7.5625 * t * t + 0.75) + b
   end if
   if t < 2.5 / 2.75 then
      subtract 2.25 / 2.75 from t
      return c * (7.5625 * t * t + 0.9375) + b
   end if
   subtract 2.625 / 2.75 from t
   return c * (7.5625 * t * t + 0.984375) + b
end xtExBounceOut

function xtExBounceIn t, b, c, d
   return c - xtExBounceOut(d - t, 0, c, d) + b
end xtExBounceIn

-- sqrt of a negative is NaN in C (the ball vanishes); here it is held at 0
function xtExRoot x
   return sqrt(max(0, x))
end xtExRoot

-- easing number pE (0..28, the order of kNames)
function xtExEase pE, t, b, c, d
   local s, p
   switch pE
      case 0
      case 1
      case 2
      case 3   -- the four linear ones
         return c * t / d + b
      case 4   -- SineIn
         return -c * cos(t / d * (pi / 2)) + c + b
      case 5   -- SineOut
         return c * sin(t / d * (pi / 2)) + b
      case 6   -- SineInOut
         return -c / 2 * (cos(pi * t / d) - 1) + b
      case 7   -- CircIn
         put t / d into t
         return -c * (xtExRoot(1 - t * t) - 1) + b
      case 8   -- CircOut
         put t / d - 1 into t
         return c * xtExRoot(1 - t * t) + b
      case 9   -- CircInOut
         put t / (d / 2) into t
         if t < 1 then return -c / 2 * (xtExRoot(1 - t * t) - 1) + b
         subtract 2 from t
         return c / 2 * (xtExRoot(1 - t * t) + 1) + b
      case 10   -- CubicIn
         put t / d into t
         return c * t * t * t + b
      case 11   -- CubicOut
         put t / d - 1 into t
         return c * (t * t * t + 1) + b
      case 12   -- CubicInOut
         put t / (d / 2) into t
         if t < 1 then return c / 2 * t * t * t + b
         subtract 2 from t
         return c / 2 * (t * t * t + 2) + b
      case 13   -- QuadIn
         put t / d into t
         return c * t * t + b
      case 14   -- QuadOut
         put t / d into t
         return -c * t * (t - 2) + b
      case 15   -- QuadInOut
         put t / (d / 2) into t
         if t < 1 then return c / 2 * t * t + b
         return -c / 2 * ((t - 1) * (t - 3) - 1) + b
      case 16   -- ExpoIn
         if t = 0 then return b
         return c * 2 ^ (10 * (t / d - 1)) + b
      case 17   -- ExpoOut
         if t = d then return b + c
         return c * (-(2 ^ (-10 * t / d)) + 1) + b
      case 18   -- ExpoInOut
         if t = 0 then return b
         if t = d then return b + c
         put t / (d / 2) into t
         if t < 1 then return c / 2 * 2 ^ (10 * (t - 1)) + b
         return c / 2 * (-(2 ^ (-10 * (t - 1))) + 2) + b
      case 19   -- BackIn
         put 1.70158 into s
         put t / d into t
         return c * t * t * ((s + 1) * t - s) + b
      case 20   -- BackOut
         put 1.70158 into s
         put t / d - 1 into t
         return c * (t * t * ((s + 1) * t + s) + 1) + b
      case 21   -- BackInOut
         put 1.70158 * 1.525 into s
         put t / (d / 2) into t
         if t < 1 then return c / 2 * (t * t * ((s + 1) * t - s)) + b
         subtract 2 from t
         return c / 2 * (t * t * ((s + 1) * t + s) + 2) + b
      case 22   -- BounceOut
         return xtExBounceOut(t, b, c, d)
      case 23   -- BounceIn
         return xtExBounceIn(t, b, c, d)
      case 24   -- BounceInOut
         if t < d / 2 then return xtExBounceIn(t * 2, 0, c, d) * 0.5 + b
         return xtExBounceOut(t * 2 - d, 0, c, d) * 0.5 + c * 0.5 + b
      case 25   -- ElasticIn
         if t = 0 then return b
         put t / d into t
         if t = 1 then return b + c
         put d * 0.3 into p
         subtract 1 from t
         return -(c * 2 ^ (10 * t) * sin((t * d - p / 4) * (2 * pi) / p)) + b
      case 26   -- ElasticOut
         if t = 0 then return b
         put t / d into t
         if t = 1 then return b + c
         put d * 0.3 into p
         return c * 2 ^ (-10 * t) * sin((t * d - p / 4) * (2 * pi) / p) + c + b
      case 27   -- ElasticInOut
         if t = 0 then return b
         put t / (d / 2) into t
         if t = 2 then return b + c
         put d * (0.3 * 1.5) into p
         subtract 1 from t
         if t < 0 then return -0.5 * (c * 2 ^ (10 * t) * sin((t * d - p / 4) * (2 * pi) / p)) + b
         return c * 2 ^ (-10 * t) * sin((t * d - p / 4) * (2 * pi) / p) * 0.5 + c + b
      default   -- None
         return b
   end switch
end xtExEase

-------------------------------------------------------------------------- the frame

on xtExUpdate
   local tRestart
   if xt3d_IsKeyPressed(84) then put not sBounded into sBounded   -- KEY_T
   if xt3d_IsKeyPressed(262) then   -- KEY_RIGHT
      add 1 to sEaseX
      if sEaseX > kNone then
         put 0 into sEaseX
      end if
   else if xt3d_IsKeyPressed(263) then   -- KEY_LEFT
      if sEaseX = 0 then
         put kNone into sEaseX
      else
         subtract 1 from sEaseX
      end if
   end if
   if xt3d_IsKeyPressed(264) then   -- KEY_DOWN
      add 1 to sEaseY
      if sEaseY > kNone then
         put 0 into sEaseY
      end if
   else if xt3d_IsKeyPressed(265) then   -- KEY_UP
      if sEaseY = 0 then
         put kNone into sEaseY
      else
         subtract 1 from sEaseY
      end if
   end if
   if xt3d_IsKeyPressed(87) and sD < 10000 - 20 then   -- W
      add 20 to sD
   else if xt3d_IsKeyPressed(81) and sD > 1 + 20 then   -- Q
      subtract 20 from sD
   end if
   if xt3d_IsKeyDown(83) and sD < 10000 - 2 then   -- S (held: fine steps)
      add 2 to sD
   else if xt3d_IsKeyDown(65) and sD > 1 + 2 then   -- A
      subtract 2 from sD
   end if

   put false into tRestart
   repeat for each item k in "32,84,262,263,264,265,87,81"   -- Space T arrows W Q
      if xt3d_IsKeyPressed(k) then put true into tRestart
   end repeat
   if xt3d_IsKeyDown(83) or xt3d_IsKeyDown(65) then put true into tRestart
   if xt3d_IsKeyPressed(257) and sBounded and sT >= sD then put true into tRestart   -- Enter at the end
   if tRestart then
      put 0 into sT
      put 100 into sBallX
      put 100 into sBallY
      put true into sPaused
   end if
   if xt3d_IsKeyPressed(257) then put not sPaused into sPaused   -- KEY_ENTER

   if not sPaused and ((sBounded and sT < sD) or not sBounded) then
      put xtExEase(sEaseX, sT, 100, 700 - 170, sD) into sBallX
      put xtExEase(sEaseY, sT, 100, 400 - 170, sD) into sBallY
      add 1 to sT
   end if
end xtExUpdate

on xtExDraw
   local tH, tB
   put xt3d_GetScreenHeight() into tH
   put "u" into tB
   if sBounded then put "b" into tB
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawText "Easing x:" && item sEaseX + 1 of kNames, 20, kFont, kFont, 200,200,200,255   -- LIGHTGRAY
   xt3d_DrawText "Easing y:" && item sEaseY + 1 of kNames, 20, kFont * 2, kFont, 200,200,200,255
   xt3d_DrawText format("t (%s) = %.2f d = %.2f", tB, sT, sD), 20, kFont * 3, kFont, 200,200,200,255
   xt3d_DrawText "Use ENTER to play or pause movement, use SPACE to restart", 20, tH - kFont * 2, kFont, 200,200,200,255
   xt3d_DrawText "Use Q and W or A and S keys to change duration", 20, tH - kFont * 3, kFont, 200,200,200,255
   xt3d_DrawText "Use LEFT or RIGHT keys to choose easing for the x axis", 20, tH - kFont * 4, kFont, 200,200,200,255
   xt3d_DrawText "Use UP or DOWN keys to choose easing for the y axis", 20, tH - kFont * 5, kFont, 200,200,200,255
   xt3d_DrawCircleV sBallX, sBallY, 16, 190,33,55,255   -- MAROON
end xtExDraw

on xtExFree
end xtExFree
