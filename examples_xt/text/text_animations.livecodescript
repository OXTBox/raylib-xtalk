script "text_animations"
-- ===========================================================================================
-- text_animations: our xTalk version of the raylib example "text_animations" (text/text_animations.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a line of text animated glyph by glyph (waving, flashing, shaking) with easing curves; the default font at three times its own size (font.baseSize from xt3d_FontInfo).
-- Keys: Q / E change the animation, A / D its duration, W / S its strength (delta), Z / X the delay between glyphs.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py text_animations
--
-- Original example: raylib [text] example "text_animations"
--   Copyright (c) 2026 Gabriel Piangers (@gabriel-piangers), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib text animations - Esc in the raylib window ends it"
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

constant kText = "This is an animated text!"
constant kSpacing = 4

local sFont, sBaseSize, sAnim, sDelta, sOffset, sDuration, sFrame, sPosX, sPosY, sAlpha, sDX, sDY

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [text] example - animations (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_GetFontDefault() into sFont   -- once: every call makes a new handle
   put item 1 of xt3d_FontInfo(sFont) into sBaseSize
   put 0 into sAnim
   put 24 into sDelta
   put 6 into sOffset
   put 60 into sDuration
   put 0 into sFrame
   put empty into sDX
   put empty into sDY
end xtExSetup

-- raylib's reasings.h: t time, b start, c change, d duration
function xtSineIn t, b, c, d
   return -c * cos(t / d * (pi / 2)) + c + b
end xtSineIn

function xtSineOut t, b, c, d
   return c * sin(t / d * (pi / 2)) + b
end xtSineOut

function xtSineInOut t, b, c, d
   return -c / 2 * (cos(pi * t / d) - 1) + b
end xtSineInOut

function xtLinear t, b, c, d
   return c * t / d + b
end xtLinear

function xtClamp v, lo, hi
   return max(lo, min(hi, v))
end xtClamp

on xtExUpdate
   local i, tOffX, tTime, tN, tLimit
   add 1 to sFrame
   if xt3d_IsKeyPressed(83) then          -- S
      put xtClamp(sDelta - 2, 10, 60) into sDelta
   else if xt3d_IsKeyPressed(87) then     -- W
      put xtClamp(sDelta + 2, 10, 60) into sDelta
   end if
   if xt3d_IsKeyPressed(65) then          -- A
      put xtClamp(sDuration - 5, 10, 120) into sDuration
   else if xt3d_IsKeyPressed(68) then     -- D
      put xtClamp(sDuration + 5, 10, 120) into sDuration
   end if
   if xt3d_IsKeyPressed(90) then          -- Z
      put xtClamp(sOffset - 1, 0, 15) into sOffset
   else if xt3d_IsKeyPressed(88) then     -- X
      put xtClamp(sOffset + 1, 0, 15) into sOffset
   end if
   if xt3d_IsKeyPressed(81) then          -- Q
      put (sAnim + 2) mod 3 into sAnim
   else if xt3d_IsKeyPressed(69) then     -- E
      put (sAnim + 1) mod 3 into sAnim
   end if

   put length(kText) into tN
   put 0 into tOffX
   repeat with i = 1 to tN
      put 200 + tOffX into sPosX[i]
      put 250 into sPosY[i]
      put 255 into sAlpha[i]
      add xt3d_MeasureText(char i of kText, 30) + kSpacing to tOffX
   end repeat

   put trunc(sDelta / 10) into tLimit
   repeat with i = 1 to tN
      put trunc(sFrame + (i - 1) * sOffset) mod trunc(sDuration) into tTime
      switch sAnim
         case 0   -- waving
            if tTime < sDuration / 2 then
               put xtSineIn(tTime, 250, sDelta, sDuration) into sPosY[i]
            else
               put xtSineOut(tTime, 250 + sDelta, -sDelta, sDuration) into sPosY[i]
            end if
            break
         case 1   -- flashing
            put trunc(xtSineInOut(tTime, 255, -255, sDuration)) into sAlpha[i]
            break
         case 2   -- shaking
            if tTime <= 1 then
               put xt3d_GetRandomValue(-tLimit, tLimit) into sDX[i]
               put xt3d_GetRandomValue(-tLimit, tLimit) into sDY[i]
            end if
            if tTime < sDuration / 2 then
               put xtLinear(tTime, sPosX[i], sDX[i] + 0, sDuration / 2) into sPosX[i]
               put xtLinear(tTime, 250, sDY[i] + 0, sDuration / 2) into sPosY[i]
            else
               put xtLinear(tTime - sDuration / 2, sPosX[i] + sDX[i], -(sDX[i] + 0), sDuration / 2) into sPosX[i]
               put xtLinear(tTime - sDuration / 2, 250 + sDY[i], -(sDY[i] + 0), sDuration / 2) into sPosY[i]
            end if
            break
      end switch
   end repeat
end xtExUpdate

on xtExDraw
   local i
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawText "Duration (A | D):" && trunc(sDuration), 20, 20, 20, 130,130,130,255   -- GRAY
   xt3d_DrawText format("Delta (W | S): %.1f", sDelta), 20, 50, 20, 130,130,130,255
   xt3d_DrawText format("Offset (Z | X): %.1f", sOffset), 20, 80, 20, 130,130,130,255
   xt3d_DrawText "Current Animation (Q | E):" && item (sAnim + 1) of "Waving,Flashing,Shaking", 20, 110, 20, 130,130,130,255
   repeat with i = 1 to length(kText)
      -- glyph by glyph, so the spacing is not used
      xt3d_DrawTextEx sFont, char i of kText, sPosX[i], sPosY[i], sBaseSize * 3, 0, 200,122,255,sAlpha[i]
   end repeat
end xtExDraw

on xtExFree
   put 0 into sFont   -- the default font belongs to raylib: never unloaded
end xtExFree
