script "shapes_digital_clock"
-- ===========================================================================================
-- shapes_digital_clock: our xTalk version of the raylib example "shapes_digital_clock" (shapes/shapes_digital_clock.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: the time on a seven-segment clock whose segments are six-point triangle strips (DrawTriangleStrip), or on an analogue clock face.
-- Keys: Space switches between the digital and the analogue clock.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_digital_clock
--
-- Original example: raylib [shapes] example "shapes_digital_clock"
--   Copyright (c) 2025 Hamza RAHAL (@hmz-rhl) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes digital clock - Esc in the raylib window ends it"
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

local sMode, sH, sM, sS, sHourA, sMinA, sSecA

on xtExSetup
   xt3d_SetConfigFlags 32   -- FLAG_MSAA_4X_HINT
   xt3d_InitWindow 800, 450, "raylib [shapes] example - digital clock (xTalk)"
   xt3d_ClearWindowState 128
   put "digital" into sMode
end xtExSetup

on xtExUpdate
   local tD
   if xt3d_IsKeyPressed(32) then   -- KEY_SPACE
      if sMode is "digital" then put "analog" into sMode
      else put "digital" into sMode
   end if
   -- UpdateClock: the local time (dateItems: year,month,day,hour,minute,second,weekday)
   put the seconds into tD
   convert tD to dateItems
   put item 4 of tD into sH
   put item 5 of tD into sM
   put item 6 of tD into sS
   put (sH mod 12) * 30 + sM * 30 / 60 - 90 into sHourA
   put sM * 6 + sS * 6 / 60 - 90 into sMinA
   put sS * 6 - 90 into sSecA
end xtExUpdate

on xtExDraw
   local tTime
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   if sMode is "analog" then
      xtExClockAnalog 400, 240
   else
      xtExClockDigital 30, 60
      put format("%02d:%02d:%02d", sH, sM, sS) into tTime
      xt3d_DrawText tTime, xt3d_GetScreenWidth() / 2 - xt3d_MeasureText(tTime, 150) / 2, 300, 150, 0,0,0,255
   end if
   if sMode is "digital" then put "DIGITAL CLOCK" into tTime
   else put "ANALOGUE CLOCK" into tTime
   xt3d_DrawText "Press [SPACE] to switch clock mode: " & tTime, 10, 10, 20, 80,80,80,255   -- DARKGRAY
end xtExDraw

command xtExClockAnalog pX, pY
   local i, tA, tIn, tW
   xt3d_DrawCircleV pX, pY, 140 + 40, 200,200,200,255   -- LIGHTGRAY
   xt3d_DrawCircleV pX, pY, 12, 130,130,130,255           -- GRAY
   repeat with i = 0 to 59
      put (6 * i - 90) * pi / 180 into tA
      if i mod 5 is 0 then
         put 6 into tIn
         put 3 into tW
      else
         put 10 into tIn
         put 1 into tW
      end if
      xt3d_DrawLineEx pX + (140 + tIn) * cos(tA), pY + (140 + tIn) * sin(tA), pX + 160 * cos(tA), pY + 160 * sin(tA), tW, 80,80,80,255
   end repeat
   -- the hands: seconds (maroon), minutes (dark grey), hours (black)
   xt3d_DrawRectanglePro pX, pY, 140, 3, 0, 1.5, sSecA, 190,33,55,255
   xt3d_DrawRectanglePro pX, pY, 130, 7, 0, 3.5, sMinA, 80,80,80,255
   xt3d_DrawRectanglePro pX, pY, 100, 7, 0, 3.5, sHourA, 0,0,0,255
end xtExClockAnalog

command xtExClockDigital pX, pY
   local tDot
   put "200,200,200,76" into tDot   -- Fade(LIGHTGRAY, 0.3)
   if sS mod 2 is 1 then put "230,41,55,255" into tDot   -- RED
   xtExDisplayValue pX, pY, sH div 10
   xtExDisplayValue pX + 120, pY, sH mod 10
   xt3d_DrawCircle pX + 240, pY + 70, 12, item 1 of tDot, item 2 of tDot, item 3 of tDot, item 4 of tDot
   xt3d_DrawCircle pX + 240, pY + 150, 12, item 1 of tDot, item 2 of tDot, item 3 of tDot, item 4 of tDot
   xtExDisplayValue pX + 260, pY, sM div 10
   xtExDisplayValue pX + 380, pY, sM mod 10
   xt3d_DrawCircle pX + 500, pY + 70, 12, item 1 of tDot, item 2 of tDot, item 3 of tDot, item 4 of tDot
   xt3d_DrawCircle pX + 500, pY + 150, 12, item 1 of tDot, item 2 of tDot, item 3 of tDot, item 4 of tDot
   xtExDisplayValue pX + 520, pY, sS div 10
   xtExDisplayValue pX + 640, pY, sS mod 10
end xtExClockDigital

-- DrawDisplayValue: the segments a digit lights, as raylib's bit patterns (bit 0 = segment A .. bit 6 = G)
command xtExDisplayValue pX, pY, pValue
   local tBits
   put item pValue + 1 of "63,6,91,79,102,109,125,7,127,111" into tBits
   xtEx7SDisplay pX, pY, tBits
end xtExDisplayValue

-- Draw7SDisplay: seven segments, each on (red) or off (faded light grey)
command xtEx7SDisplay pX, pY, pBits
   local tLen, tThick, tAdj, tBit, i, tCX, tCY, tV, tSegs
   put 60 into tLen
   put 20 into tThick
   put tThick * 0.3 into tAdj   -- raylib's offsetYAdjust
   -- centre x, centre y, vertical: segments A to G
   put pX + tThick + tLen / 2 & "," & pY + tThick & ",false" into line 1 of tSegs
   put pX + tThick + tLen + tThick / 2 & "," & pY + 2 * tThick + tLen / 2 - tAdj & ",true" into line 2 of tSegs
   put pX + tThick + tLen + tThick / 2 & "," & pY + 4 * tThick + tLen + tLen / 2 - 3 * tAdj & ",true" into line 3 of tSegs
   put pX + tThick + tLen / 2 & "," & pY + 5 * tThick + 2 * tLen - 4 * tAdj & ",false" into line 4 of tSegs
   put pX + tThick / 2 & "," & pY + 4 * tThick + tLen + tLen / 2 - 3 * tAdj & ",true" into line 5 of tSegs
   put pX + tThick / 2 & "," & pY + 2 * tThick + tLen / 2 - tAdj & ",true" into line 6 of tSegs
   put pX + tThick + tLen / 2 & "," & pY + 3 * tThick + tLen - 2 * tAdj & ",false" into line 7 of tSegs
   put 1 into tBit
   repeat with i = 1 to 7
      put line i of tSegs into tV
      if (pBits bitAnd tBit) <> 0 then
         xtExSegment item 1 of tV, item 2 of tV, tLen, tThick, item 3 of tV, "230,41,55,255"
      else
         xtExSegment item 1 of tV, item 2 of tV, tLen, tThick, item 3 of tV, "200,200,200,76"
      end if
      put tBit * 2 into tBit
   end repeat
end xtEx7SDisplay

-- DrawDisplaySegment: one six-point triangle strip, a long hexagon
command xtExSegment pX, pY, pLen, pThick, pVertical, pColor
   local tL, tT, tPts
   put pLen / 2 into tL
   put pThick / 2 into tT
   if pVertical then
      put pX & "," & pY - tL - tT & "," & pX - tT & "," & pY - tL & "," & pX + tT & "," & pY - tL & "," & \
            pX - tT & "," & pY + tL & "," & pX + tT & "," & pY + tL & "," & pX & "," & pY + tL + tT into tPts
   else
      put pX - tL - tT & "," & pY & "," & pX - tL & "," & pY + tT & "," & pX - tL & "," & pY - tT & "," & \
            pX + tL & "," & pY + tT & "," & pX + tL & "," & pY - tT & "," & pX + tL + tT & "," & pY into tPts
   end if
   xt3d_DrawTriangleStrip tPts, item 1 of pColor, item 2 of pColor, item 3 of pColor, item 4 of pColor
end xtExSegment

on xtExFree
end xtExFree
