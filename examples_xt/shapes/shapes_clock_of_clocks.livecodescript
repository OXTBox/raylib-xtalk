script "shapes_clock_of_clocks"
-- ===========================================================================================
-- shapes_clock_of_clocks: our xTalk version of the raylib example "shapes_clock_of_clocks" (shapes/shapes_clock_of_clocks.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: the time as six big digits, each made of 24 small clocks whose hands swing into place every second.
-- Keys: Space switches between 24-hour and 12-hour.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_clock_of_clocks
--
-- Original example: raylib [shapes] example "shapes_clock_of_clocks"
--   Copyright (c) 2025 JP Mortiboys (@themushroompirates), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes clock of clocks - Esc in the raylib window ends it"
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

constant kFace = 24
constant kGap = 8
constant kSection = 16
constant kMove = 0.5   -- seconds the hands take
constant kKeySpace = 32

local sBg, sHands, sDigitA, sCurA, sSrcA, sDstA, sPrevSec, sTimer, sHourMode
-- sDigitA[n] = 24 cells of digit n, each a code: TL TR BR BL HH VV ZZ; sCurA[digit, cell] = "hand1,hand2" (degrees)

-- a code's two hand angles
function xtExAngles pCode
   switch pCode
      case "TL"
         return "0,90"
      case "TR"
         return "90,180"
      case "BR"
         return "180,270"
      case "BL"
         return "0,270"
      case "HH"
         return "0,180"
      case "VV"
         return "90,270"
   end switch
   return "135,135"   -- ZZ: not part of the digit
end xtExAngles

on xtExSetup
   local d, c
   xt3d_SetConfigFlags 32   -- FLAG_MSAA_4X_HINT (only before the window opens)
   xt3d_InitWindow 800, 450, "raylib [shapes] example - clock of clocks (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_ColorLerp(0,82,172,255, 0,0,0,255, 0.75) into sBg       -- DARKBLUE towards BLACK
   put xt3d_ColorLerp(253,249,0,255, 245,245,245,255, 0.25) into sHands   -- YELLOW towards RAYWHITE
   put "TL HH HH TR VV TL TR VV VV VV VV VV VV VV VV VV VV BL BR VV BL HH HH BR" into sDigitA[0]
   put "TL HH TR ZZ BL TR VV ZZ ZZ VV VV ZZ ZZ VV VV ZZ TL BR BL TR BL HH HH BR" into sDigitA[1]
   put "TL HH HH TR BL HH TR VV TL HH BR VV VV TL HH BR VV BL HH TR BL HH HH BR" into sDigitA[2]
   put "TL HH HH TR BL HH TR VV TL HH BR VV BL HH TR VV TL HH BR VV BL HH HH BR" into sDigitA[3]
   put "TL TR TL TR VV VV VV VV VV BL BR VV BL HH TR VV ZZ ZZ VV VV ZZ ZZ BL BR" into sDigitA[4]
   put "TL HH HH TR VV TL HH BR VV BL HH TR BL HH TR VV TL HH BR VV BL HH HH BR" into sDigitA[5]
   put "TL HH HH TR VV TL HH BR VV BL HH TR VV TL TR VV VV BL BR VV BL HH HH BR" into sDigitA[6]
   put "TL HH HH TR BL HH TR VV ZZ ZZ VV VV ZZ ZZ VV VV ZZ ZZ VV VV ZZ ZZ BL BR" into sDigitA[7]
   put "TL HH HH TR VV TL TR VV VV BL BR VV VV TL TR VV VV BL BR VV BL HH HH BR" into sDigitA[8]
   put "TL HH HH TR VV TL TR VV VV BL BR VV BL HH TR VV TL HH BR VV BL HH HH BR" into sDigitA[9]
   repeat with d = 0 to 5
      repeat with c = 0 to 23
         put "0,0" into sCurA[d, c]
      end repeat
   end repeat
   put -1 into sPrevSec
   put kMove into sTimer
   put 24 into sHourMode
end xtExSetup

on xtExUpdate
   local tNow, tDigits, d, c, tSrc, tDst, t, tA
   put the seconds into tNow
   convert tNow to dateItems   -- year,month,day,hour,minute,second,weekday
   if item 6 of tNow is not sPrevSec then
      put item 6 of tNow into sPrevSec
      put format("%02d%02d%02d", item 4 of tNow mod sHourMode, item 5 of tNow, item 6 of tNow) into tDigits
      repeat with d = 0 to 5
         repeat with c = 0 to 23
            put sCurA[d, c] into tSrc
            put xtExAngles(word c + 1 of sDigitA[char d + 1 of tDigits]) into tDst
            if d is 0 and sHourMode is 12 and char 1 of tDigits is "0" then put "135,135" into tDst
            -- the hands only turn one way: start a turn back when the target is smaller
            if item 1 of tSrc > item 1 of tDst then put item 1 of tSrc - 360 into item 1 of tSrc
            if item 2 of tSrc > item 2 of tDst then put item 2 of tSrc - 360 into item 2 of tSrc
            put tSrc into sSrcA[d, c]
            put tDst into sDstA[d, c]
         end repeat
      end repeat
      put -xt3d_GetFrameTime() into sTimer
   end if
   if sTimer < kMove then
      put max(0, min(kMove, sTimer + xt3d_GetFrameTime())) into sTimer
      put sTimer / kMove into t
      put t * t * (3 - 2 * t) into t   -- smoothstep
      repeat with d = 0 to 5
         repeat with c = 0 to 23
            put sSrcA[d, c] into tSrc
            put sDstA[d, c] into tDst
            put item 1 of tSrc + (item 1 of tDst - item 1 of tSrc) * t, \
                  item 2 of tSrc + (item 2 of tDst - item 2 of tSrc) * t into sCurA[d, c]
         end repeat
      end repeat
   end if
   if xt3d_IsKeyPressed(kKeySpace) then put 36 - sHourMode into sHourMode
end xtExUpdate

on xtExDraw
   local tX, d, tRow, tCol, tCX, tCY, tA
   xt3d_ClearBackground item 1 of sBg, item 2 of sBg, item 3 of sBg, item 4 of sBg
   xt3d_DrawText format("%d-h mode, space to change", sHourMode), 10, 30, 20, 245,245,245,255   -- RAYWHITE
   put 4 into tX
   repeat with d = 0 to 5
      repeat with tRow = 0 to 5
         repeat with tCol = 0 to 3
            put tX + tCol * (kFace + kGap) + kFace * 0.5 into tCX
            put 100 + tRow * (kFace + kGap) + kFace * 0.5 into tCY
            put sCurA[d, tRow * 4 + tCol] into tA
            xt3d_DrawRing tCX, tCY, kFace * 0.5 - 2, kFace * 0.5, 0, 360, 24, 80,80,80,255   -- DARKGRAY
            xt3d_DrawRectanglePro tCX, tCY, kFace * 0.5 + 4, 4, 2, 2, item 1 of tA, \
                  item 1 of sHands, item 2 of sHands, item 3 of sHands, item 4 of sHands
            xt3d_DrawRectanglePro tCX, tCY, kFace * 0.5 + 2, 4, 2, 2, item 2 of tA, \
                  item 1 of sHands, item 2 of sHands, item 3 of sHands, item 4 of sHands
         end repeat
      end repeat
      add (kFace + kGap) * 4 to tX
      if d mod 2 is 1 then   -- the colon after the hours and the minutes
         xt3d_DrawRing tX + 4, 160, 6, 8, 0, 360, 24, item 1 of sHands, item 2 of sHands, item 3 of sHands, item 4 of sHands
         xt3d_DrawRing tX + 4, 225, 6, 8, 0, 360, 24, item 1 of sHands, item 2 of sHands, item 3 of sHands, item 4 of sHands
         add kSection to tX
      end if
   end repeat
   xt3d_DrawFPS 10, 10
end xtExDraw

on xtExFree
end xtExFree
