script "core_input_gestures"
-- ===========================================================================================
-- core_input_gestures: our xTalk version of the raylib example "core_input_gestures" (core/core_input_gestures.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: raylib's gesture detector: tap, double tap, hold, drag, swipes and pinches inside the grey area are listed on the left as they happen (the newest in maroon).
-- Keys: in the test area, with the mouse (left button) or a touch screen: tap, double tap, hold, drag, swipe left/right/up/down; pinch needs two fingers (touch screen).
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_input_gestures
--
-- Original example: raylib [core] example "core_input_gestures"
--   Copyright (c) 2016-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core input gestures - Esc in the raylib window ends it"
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

constant kMaxStrings = 20   -- MAX_GESTURE_STRINGS
constant kNames = "1:GESTURE TAP|2:GESTURE DOUBLETAP|4:GESTURE HOLD|8:GESTURE DRAG|16:GESTURE SWIPE RIGHT|32:GESTURE SWIPE LEFT|64:GESTURE SWIPE UP|128:GESTURE SWIPE DOWN|256:GESTURE PINCH IN|512:GESTURE PINCH OUT"

local sTouchX, sTouchY, sCount, sStrings, sCurrent, sLast, sNameOf

on xtExSetup
   local tPair
   xt3d_InitWindow 800, 450, "raylib [core] example - input gestures (xTalk)"
   xt3d_ClearWindowState 128
   put 0 into sTouchX
   put 0 into sTouchY
   put 0 into sCount
   put empty into sStrings
   put 0 into sCurrent   -- GESTURE_NONE
   put 0 into sLast
   set the itemDelimiter to "|"
   repeat for each item tPair in kNames
      set the itemDelimiter to ":"
      put item 2 of tPair into sNameOf[item 1 of tPair]
      set the itemDelimiter to "|"
   end repeat
end xtExSetup

on xtExUpdate
   local tPos, i
   put sCurrent into sLast
   put xt3d_GetGestureDetected() into sCurrent
   put xt3d_GetTouchPosition(0) into tPos
   put item 1 of tPos into sTouchX
   put item 2 of tPos into sTouchY
   -- the touch area: 220, 10, 800 - 230, 450 - 20
   if xt3d_CheckCollisionPointRec(sTouchX, sTouchY, 220, 10, 570, 430) and sCurrent is not 0 then
      if sCurrent is not sLast then
         put sNameOf[sCurrent] into sStrings[sCount]   -- raylib's switch leaves an unknown one as it was
         add 1 to sCount
         if sCount >= kMaxStrings then
            put empty into sStrings
            put 0 into sCount
         end if
      end if
   end if
end xtExUpdate

on xtExDraw
   local i
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawRectangle 220, 10, 570, 430, 130,130,130,255   -- touchArea, GRAY
   xt3d_DrawRectangle 225, 15, 800 - 240, 450 - 30, 245,245,245,255
   xt3d_DrawText "GESTURES TEST AREA", 800 - 270, 450 - 40, 20, 130,130,130,127   -- Fade(GRAY, 0.5)
   repeat with i = 0 to sCount - 1
      if i mod 2 is 0 then
         xt3d_DrawRectangle 10, 30 + 20 * i, 200, 20, 200,200,200,127   -- Fade(LIGHTGRAY, 0.5)
      else
         xt3d_DrawRectangle 10, 30 + 20 * i, 200, 20, 200,200,200,76   -- Fade(LIGHTGRAY, 0.3)
      end if
      if i < sCount - 1 then
         xt3d_DrawText sStrings[i], 35, 36 + 20 * i, 10, 80,80,80,255   -- DARKGRAY
      else
         xt3d_DrawText sStrings[i], 35, 36 + 20 * i, 10, 190,33,55,255   -- MAROON
      end if
   end repeat
   xt3d_DrawRectangleLines 10, 29, 200, 450 - 50, 130,130,130,255
   xt3d_DrawText "DETECTED GESTURES", 50, 15, 10, 130,130,130,255
   if sCurrent is not 0 then xt3d_DrawCircleV sTouchX, sTouchY, 30, 190,33,55,255
end xtExDraw

on xtExFree
end xtExFree
