script "shapes_logo_raylib_anim"
-- ===========================================================================================
-- shapes_logo_raylib_anim: our xTalk version of the raylib example "shapes_logo_raylib_anim" (shapes/shapes_logo_raylib_anim.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: raylib's logo drawn as an animation: a blinking box, the sides growing, the letters one by one, a fade.
-- Keys: R plays it again at the end.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_logo_raylib_anim
--
-- Original example: raylib [shapes] example "shapes_logo_raylib_anim"
--   Copyright (c) 2014-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes logo raylib anim - Esc in the raylib window ends it"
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

constant kKeyR = 82

local sX, sY, sFrames, sLetters, sTop, sLeft, sBottom, sRight, sState, sAlpha

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shapes] example - logo raylib anim (xTalk)"
   xt3d_ClearWindowState 128
   put 400 - 128 into sX
   put 225 - 128 into sY
   xtExReset
end xtExSetup

command xtExReset
   put 0 into sFrames
   put 0 into sLetters
   put 16 into sTop
   put 16 into sLeft
   put 16 into sBottom
   put 16 into sRight
   put 1 into sAlpha
   put 0 into sState
end xtExReset

on xtExUpdate
   switch sState
      case 0   -- the small box blinks for two seconds
         add 1 to sFrames
         if sFrames is 120 then
            put 1 into sState
            put 0 into sFrames
         end if
         break
      case 1   -- top and left grow
         add 4 to sTop
         add 4 to sLeft
         if sTop is 256 then put 2 into sState
         break
      case 2   -- bottom and right grow
         add 4 to sBottom
         add 4 to sRight
         if sBottom is 256 then put 3 into sState
         break
      case 3   -- a letter every 12 frames, then everything fades
         add 1 to sFrames
         if sFrames div 12 is not 0 then
            add 1 to sLetters
            put 0 into sFrames
         end if
         if sLetters >= 10 then
            subtract 0.02 from sAlpha
            if sAlpha <= 0 then
               put 0 into sAlpha
               put 4 into sState
            end if
         end if
         break
      case 4
         if xt3d_IsKeyPressed(kKeyR) then xtExReset
         break
   end switch
end xtExUpdate

on xtExDraw
   local tA
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   put trunc(255 * sAlpha) into tA   -- Fade(colour, alpha)
   switch sState
      case 0
         if (sFrames div 15) mod 2 is 1 then xt3d_DrawRectangle sX, sY, 16, 16, 0,0,0,255
         break
      case 1
         xt3d_DrawRectangle sX, sY, sTop, 16, 0,0,0,255
         xt3d_DrawRectangle sX, sY, 16, sLeft, 0,0,0,255
         break
      case 2
         xt3d_DrawRectangle sX, sY, sTop, 16, 0,0,0,255
         xt3d_DrawRectangle sX, sY, 16, sLeft, 0,0,0,255
         xt3d_DrawRectangle sX + 240, sY, 16, sRight, 0,0,0,255
         xt3d_DrawRectangle sX, sY + 240, sBottom, 16, 0,0,0,255
         break
      case 3
         xt3d_DrawRectangle sX, sY, sTop, 16, 0,0,0,tA
         xt3d_DrawRectangle sX, sY + 16, 16, sLeft - 32, 0,0,0,tA
         xt3d_DrawRectangle sX + 240, sY + 16, 16, sRight - 32, 0,0,0,tA
         xt3d_DrawRectangle sX, sY + 240, sBottom, 16, 0,0,0,tA
         xt3d_DrawRectangle 400 - 112, 225 - 112, 224, 224, 245,245,245,tA
         xt3d_DrawText char 1 to sLetters of "raylib", 400 - 44, 225 + 48, 50, 0,0,0,tA   -- TextSubtext
         break
      case 4
         xt3d_DrawText "[R] REPLAY", 340, 200, 20, 130,130,130,255   -- GRAY
         break
   end switch
end xtExDraw

on xtExFree
end xtExFree
