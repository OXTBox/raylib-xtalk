script "shapes_easings_box"
-- ===========================================================================================
-- shapes_easings_box: our xTalk version of the raylib example "shapes_easings_box" (shapes/shapes_easings_box.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: five easing curves in a row on one box: it drops in, flattens to a bar, turns, fills the screen, fades.
-- Keys: Space starts it again.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_easings_box
--
-- Original example: raylib [shapes] example "shapes_easings_box"
--   Copyright (c) 2014-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes easings box - Esc in the raylib window ends it"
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

constant kKeySpace = 32

local sX, sY, sW, sH, sRotation, sAlpha, sState, sFrames

-- raylib's reasings.h (pT time, pB start, pC change, pD duration)
function xtExElasticOut pT, pB, pC, pD
   local tP, tS
   if pT = 0 then return pB
   put pT / pD into pT
   if pT = 1 then return pB + pC
   put pD * 0.3 into tP
   put tP / 4 into tS
   return pC * 2 ^ (-10 * pT) * sin((pT * pD - tS) * (2 * pi) / tP) + pC + pB
end xtExElasticOut

function xtExBounceOut pT, pB, pC, pD
   put pT / pD into pT
   if pT < 1 / 2.75 then return pC * (7.5625 * pT * pT) + pB
   if pT < 2 / 2.75 then
      subtract 1.5 / 2.75 from pT
      return pC * (7.5625 * pT * pT + 0.75) + pB
   end if
   if pT < 2.5 / 2.75 then
      subtract 2.25 / 2.75 from pT
      return pC * (7.5625 * pT * pT + 0.9375) + pB
   end if
   subtract 2.625 / 2.75 from pT
   return pC * (7.5625 * pT * pT + 0.984375) + pB
end xtExBounceOut

function xtExQuadOut pT, pB, pC, pD
   put pT / pD into pT
   return -pC * pT * (pT - 2) + pB
end xtExQuadOut

function xtExCircOut pT, pB, pC, pD
   put pT / pD - 1 into pT
   return pC * sqrt(max(0, 1 - pT * pT)) + pB
end xtExCircOut

function xtExSineOut pT, pB, pC, pD
   return pC * sin(pT / pD * (pi / 2)) + pB
end xtExSineOut

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shapes] example - easings box (xTalk)"
   xt3d_ClearWindowState 128
   xtExReset
end xtExSetup

command xtExReset
   put xt3d_GetScreenWidth() / 2 into sX
   put -100 into sY
   put 100 into sW
   put 100 into sH
   put 0 into sRotation
   put 1 into sAlpha
   put 0 into sState
   put 0 into sFrames
end xtExReset

on xtExUpdate
   switch sState
      case 0   -- drop to the middle
         add 1 to sFrames
         put xtExElasticOut(sFrames, -100, xt3d_GetScreenHeight() / 2 + 100, 120) into sY
         if sFrames >= 120 then xtExNext
         break
      case 1   -- squash into a bar
         add 1 to sFrames
         put xtExBounceOut(sFrames, 100, -90, 120) into sH
         put xtExBounceOut(sFrames, 100, xt3d_GetScreenWidth(), 120) into sW
         if sFrames >= 120 then xtExNext
         break
      case 2   -- turn
         add 1 to sFrames
         put xtExQuadOut(sFrames, 0, 270, 240) into sRotation
         if sFrames >= 240 then xtExNext
         break
      case 3   -- grow to fill the screen
         add 1 to sFrames
         put xtExCircOut(sFrames, 10, xt3d_GetScreenWidth(), 120) into sH
         if sFrames >= 120 then xtExNext
         break
      case 4   -- fade out
         add 1 to sFrames
         put xtExSineOut(sFrames, 1, -1, 160) into sAlpha
         if sFrames >= 160 then xtExNext
         break
   end switch
   if xt3d_IsKeyPressed(kKeySpace) then xtExReset
end xtExUpdate

command xtExNext
   put 0 into sFrames
   add 1 to sState
end xtExNext

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawRectanglePro sX, sY, sW, sH, sW / 2, sH / 2, sRotation, 0,0,0, trunc(255 * max(0, min(1, sAlpha)))   -- Fade(BLACK, alpha)
   xt3d_DrawText "PRESS [SPACE] TO RESET BOX ANIMATION!", 10, xt3d_GetScreenHeight() - 25, 20, 200,200,200,255   -- LIGHTGRAY
end xtExDraw

on xtExFree
end xtExFree
