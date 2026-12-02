script "core_input_gestures_testbed"
-- ===========================================================================================
-- core_input_gestures_testbed: our xTalk version of the raylib example "core_input_gestures_testbed" (core/core_input_gestures_testbed.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: every gesture raylib detects, as a picture: the last swipe / tap / drag / pinch lights up, a log of the last 20, the drag or pinch angle on a protractor, and where the fingers (or the mouse) are.
-- Keys: in the raylib window, with the mouse (left button) or a touch screen: tap, double tap, hold, drag, swipe; pinch needs two fingers. The two buttons at the top left choose what the log hides (repeats, holds).
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_input_gestures_testbed
--
-- Original example: raylib [core] example "core_input_gestures_testbed"
--   Copyright (c) 2023-2025 ubkp (@ubkp), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core input gestures testbed - Esc in the raylib window ends it"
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

constant kLogSize = 20      -- GESTURE_LOG_SIZE
constant kMaxTouch = 32     -- MAX_TOUCH_COUNT
constant kMsgX = 160        -- messagePosition
constant kMsgY = 7
constant kLastX = 165       -- lastGesturePosition
constant kLastY = 130
constant kLogX = 10         -- gestureLogPosition
constant kLogY = 10
constant kProX = 266        -- protractorPosition
constant kProY = 315
constant kAngleLength = 90

local sLastGesture, sLog, sLogIndex, sPrevious, sLogMode, sColor, sAngle, sFinalX, sFinalY
local sCurrent, sTouchCount, sTouch, sMouse

-- GetGestureName: the text raylib writes for a gesture value (its log keeps 11 characters)
function xtGestureName pGesture
   switch pGesture
      case 0
         return "None"
      case 1
         return "Tap"
      case 2
         return "Double Tap"
      case 4
         return "Hold"
      case 8
         return "Drag"
      case 16
         return "Swipe Right"
      case 32
         return "Swipe Left"
      case 64
         return "Swipe Up"
      case 128
         return "Swipe Down"
      case 256
         return "Pinch In"
      case 512
         return "Pinch Out"
   end switch
   return "Unknown"
end xtGestureName

-- GetGestureColor, as r,g,b,a
function xtGestureColor pGesture
   switch pGesture
      case 1
         return "0,121,241,255"   -- BLUE
      case 2
         return "102,191,255,255"   -- SKYBLUE
      case 8
         return "0,158,47,255"   -- LIME
      case 16
      case 32
      case 64
      case 128
         return "230,41,55,255"   -- RED
      case 256
         return "135,60,190,255"   -- VIOLET
      case 512
         return "255,161,0,255"   -- ORANGE
   end switch
   return "0,0,0,255"   -- BLACK (none, hold, unknown)
end xtGestureColor

-- a shape colour: pOn when the last gesture is pWanted, LIGHTGRAY otherwise
function xtLit pWanted, pOn
   if sLastGesture is pWanted then return pOn
   return "200,200,200,255"
end xtLit

on xtExSetup
   local i
   xt3d_InitWindow 800, 450, "raylib [core] example - input gestures testbed (xTalk)"
   xt3d_ClearWindowState 128
   put 0 into sLastGesture
   repeat with i = 0 to kLogSize - 1
      put empty into sLog[i]
   end repeat
   put 0 into sLogIndex
   put 0 into sPrevious
   put 1 into sLogMode
   put "0,0,0,255" into sColor
   put 0 into sAngle
   put 0 into sFinalX
   put 0 into sFinalY
end xtExSetup

on xtExUpdate
   local tDrag, tPinch, tMouse, tFill, tRad, i
   put xt3d_GetGestureDetected() into sCurrent
   put xt3d_GetGestureDragAngle() into tDrag
   put xt3d_GetGesturePinchAngle() into tPinch
   put xt3d_GetTouchPointCount() into sTouchCount

   -- the meaningful gestures (1, 2, 8 to 512) for the picture
   if sCurrent is not 0 and sCurrent is not 4 and sCurrent is not sPrevious then put sCurrent into sLastGesture

   if xt3d_IsMouseButtonReleased(0) then
      put xt3d_GetMousePosition() into tMouse
      if xt3d_CheckCollisionPointRec(item 1 of tMouse, item 2 of tMouse, 53, 7, 48, 26) then   -- logButton1
         switch sLogMode
            case 3
               put 2 into sLogMode
               break
            case 2
               put 3 into sLogMode
               break
            case 1
               put 0 into sLogMode
               break
            default
               put 1 into sLogMode
         end switch
      else if xt3d_CheckCollisionPointRec(item 1 of tMouse, item 2 of tMouse, 108, 7, 36, 26) then   -- logButton2
         switch sLogMode
            case 3
               put 1 into sLogMode
               break
            case 2
               put 0 into sLogMode
               break
            case 1
               put 3 into sLogMode
               break
            default
               put 2 into sLogMode
         end switch
      end if
   end if

   put false into tFill
   if sCurrent is not 0 then
      -- (each test on its own lines: a one-line if before an else if would take that else)
      switch sLogMode
         case 3   -- hides repeats and holds
            put ((sCurrent is not 4 and sCurrent is not sPrevious) or sCurrent < 3) into tFill
            break
         case 2   -- shows repeats, hides holds
            put (sCurrent is not 4) into tFill
            break
         case 1   -- hides repeats
            put (sCurrent is not sPrevious) into tFill
            break
         default   -- shows everything
            put true into tFill
      end switch
   end if
   if tFill then
      put sCurrent into sPrevious
      put xtGestureColor(sCurrent) into sColor
      if sLogIndex <= 0 then put kLogSize into sLogIndex
      subtract 1 from sLogIndex
      put xtGestureName(sCurrent) into sLog[sLogIndex]
   end if

   if sCurrent > 255 then
      put tPinch into sAngle   -- pinch in / out
   else if sCurrent > 15 then
      put tDrag into sAngle   -- the swipes
   else if sCurrent > 0 then
      put 0 into sAngle   -- tap, double tap, hold, drag
   end if
   put (sAngle + 90) * pi / 180 into tRad
   put kAngleLength * sin(tRad) + kProX into sFinalX
   put kAngleLength * cos(tRad) + kProY into sFinalY

   put empty into sTouch
   put "0,0" into sMouse
   if sCurrent is not 0 then
      if sTouchCount is not 0 then
         repeat with i = 0 to min(sTouchCount, kMaxTouch) - 1
            put xt3d_GetTouchPosition(i) into sTouch[i]
         end repeat
      else
         put xt3d_GetMousePosition() into sMouse
      end if
   end if
end xtExUpdate

on xtExDraw
   local i, tIdx, tC, tS, tB1, tB2, tThick
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE

   xt3d_DrawText "*", kMsgX + 5, kMsgY + 5, 10, 0,0,0,255
   xt3d_DrawText "Example optimized for Web/HTML5" & return & "on Smartphones with Touch Screen.", kMsgX + 15, kMsgY + 5, 10, 0,0,0,255
   xt3d_DrawText "*", kMsgX + 5, kMsgY + 35, 10, 0,0,0,255
   xt3d_DrawText "While running on Desktop Web Browsers," & return & "inspect and turn on Touch Emulation.", kMsgX + 15, kMsgY + 35, 10, 0,0,0,255

   -- the last gesture
   xt3d_DrawText "Last gesture", kLastX + 33, kLastY - 47, 20, 0,0,0,255
   xt3d_DrawText "Swipe         Tap       Pinch  Touch", kLastX + 17, kLastY - 18, 10, 0,0,0,255
   put xtLit(64, "230,41,55,255") into tC
   xt3d_DrawRectangle kLastX + 20, kLastY, 20, 20, item 1 of tC, item 2 of tC, item 3 of tC, 255
   put xtLit(32, "230,41,55,255") into tC
   xt3d_DrawRectangle kLastX, kLastY + 20, 20, 20, item 1 of tC, item 2 of tC, item 3 of tC, 255
   put xtLit(16, "230,41,55,255") into tC
   xt3d_DrawRectangle kLastX + 40, kLastY + 20, 20, 20, item 1 of tC, item 2 of tC, item 3 of tC, 255
   put xtLit(128, "230,41,55,255") into tC
   xt3d_DrawRectangle kLastX + 20, kLastY + 40, 20, 20, item 1 of tC, item 2 of tC, item 3 of tC, 255
   put xtLit(1, "0,121,241,255") into tC   -- BLUE
   xt3d_DrawCircle kLastX + 80, kLastY + 16, 10, item 1 of tC, item 2 of tC, item 3 of tC, 255
   put xtLit(8, "0,158,47,255") into tC   -- LIME
   xt3d_DrawRing kLastX + 103, kLastY + 16, 6, 11, 0, 360, 0, item 1 of tC, item 2 of tC, item 3 of tC, 255
   put xtLit(2, "102,191,255,255") into tC   -- SKYBLUE
   xt3d_DrawCircle kLastX + 80, kLastY + 43, 10, item 1 of tC, item 2 of tC, item 3 of tC, 255
   xt3d_DrawCircle kLastX + 103, kLastY + 43, 10, item 1 of tC, item 2 of tC, item 3 of tC, 255
   put xtLit(512, "255,161,0,255") into tC   -- ORANGE
   xt3d_DrawTriangle kLastX + 122, kLastY + 16, kLastX + 137, kLastY + 26, kLastX + 137, kLastY + 6, item 1 of tC, item 2 of tC, item 3 of tC, 255
   xt3d_DrawTriangle kLastX + 147, kLastY + 6, kLastX + 147, kLastY + 26, kLastX + 162, kLastY + 16, item 1 of tC, item 2 of tC, item 3 of tC, 255
   put xtLit(256, "135,60,190,255") into tC   -- VIOLET
   xt3d_DrawTriangle kLastX + 125, kLastY + 33, kLastX + 125, kLastY + 53, kLastX + 140, kLastY + 43, item 1 of tC, item 2 of tC, item 3 of tC, 255
   xt3d_DrawTriangle kLastX + 144, kLastY + 43, kLastX + 159, kLastY + 53, kLastX + 159, kLastY + 33, item 1 of tC, item 2 of tC, item 3 of tC, 255
   repeat with i = 0 to 3
      if sTouchCount <= i then
         xt3d_DrawCircle kLastX + 180, kLastY + 7 + i * 15, 5, 200,200,200,255
      else
         xt3d_DrawCircle kLastX + 180, kLastY + 7 + i * 15, 5, item 1 of sColor, item 2 of sColor, item 3 of sColor, 255
      end if
   end repeat

   -- the log, newest at the bottom
   xt3d_DrawText "Log", kLogX, kLogY, 20, 0,0,0,255
   put sLogIndex into tIdx
   repeat with i = 0 to kLogSize - 1
      if i is 0 then
         xt3d_DrawText sLog[tIdx], kLogX, kLogY + 410 - i * 20, 20, item 1 of sColor, item 2 of sColor, item 3 of sColor, 255
      else
         xt3d_DrawText sLog[tIdx], kLogX, kLogY + 410 - i * 20, 20, 200,200,200,255
      end if
      put (tIdx + 1) mod kLogSize into tIdx
   end repeat
   switch sLogMode
      case 3
         put "190,33,55,255" into tB1   -- MAROON
         put "190,33,55,255" into tB2
         break
      case 2
         put "130,130,130,255" into tB1   -- GRAY
         put "190,33,55,255" into tB2
         break
      case 1
         put "190,33,55,255" into tB1
         put "130,130,130,255" into tB2
         break
      default
         put "130,130,130,255" into tB1
         put "130,130,130,255" into tB2
   end switch
   xt3d_DrawRectangle 53, 7, 48, 26, item 1 of tB1, item 2 of tB1, item 3 of tB1, 255
   xt3d_DrawText "Hide", 53 + 7, 7 + 3, 10, 255,255,255,255
   xt3d_DrawText "Repeat", 53 + 7, 7 + 13, 10, 255,255,255,255
   xt3d_DrawRectangle 108, 7, 36, 26, item 1 of tB2, item 2 of tB2, item 3 of tB2, 255
   xt3d_DrawText "Hide", 53 + 62, 7 + 3, 10, 255,255,255,255
   xt3d_DrawText "Hold", 53 + 62, 7 + 13, 10, 255,255,255,255

   -- the protractor
   xt3d_DrawText "Angle", kProX + 55, kProY + 76, 10, 0,0,0,255
   put format("%f", sAngle) into tS
   put char 1 to offset(".", tS) + 2 of tS into tS   -- TextSubtext up to two places after the dot
   xt3d_DrawText tS, kProX + 55, kProY + 92, 20, item 1 of sColor, item 2 of sColor, item 3 of sColor, 255
   xt3d_DrawCircleV kProX, kProY, 80, 255,255,255,255
   xt3d_DrawLineEx kProX - 90, kProY, kProX + 90, kProY, 3, 200,200,200,255
   xt3d_DrawLineEx kProX, kProY - 90, kProX, kProY + 90, 3, 200,200,200,255
   xt3d_DrawLineEx kProX - 80, kProY - 45, kProX + 80, kProY + 45, 3, 0,228,48,255   -- GREEN
   xt3d_DrawLineEx kProX - 80, kProY + 45, kProX + 80, kProY - 45, 3, 0,228,48,255
   xt3d_DrawText "0", kProX + 96, kProY - 9, 20, 0,0,0,255
   xt3d_DrawText "30", kProX + 74, kProY - 68, 20, 0,0,0,255
   xt3d_DrawText "90", kProX - 11, kProY - 110, 20, 0,0,0,255
   xt3d_DrawText "150", kProX - 100, kProY - 68, 20, 0,0,0,255
   xt3d_DrawText "180", kProX - 124, kProY - 9, 20, 0,0,0,255
   xt3d_DrawText "210", kProX - 100, kProY + 50, 20, 0,0,0,255
   xt3d_DrawText "270", kProX - 18, kProY + 92, 20, 0,0,0,255
   xt3d_DrawText "330", kProX + 72, kProY + 50, 20, 0,0,0,255
   if sAngle is not 0 then xt3d_DrawLineEx kProX, kProY, sFinalX, sFinalY, 3, item 1 of sColor, item 2 of sColor, item 3 of sColor, 255

   -- the fingers, or the mouse
   if sCurrent is not 0 then
      if sTouchCount is not 0 then
         repeat with i = 0 to min(sTouchCount, kMaxTouch) - 1
            xt3d_DrawCircleV item 1 of sTouch[i], item 2 of sTouch[i], 50, item 1 of sColor, item 2 of sColor, item 3 of sColor, 127   -- Fade(.., 0.5)
            xt3d_DrawCircleV item 1 of sTouch[i], item 2 of sTouch[i], 5, item 1 of sColor, item 2 of sColor, item 3 of sColor, 255
         end repeat
         if sTouchCount is 2 then
            if sCurrent is 512 then
               put 8 into tThick
            else
               put 12 into tThick
            end if
            xt3d_DrawLineEx item 1 of sTouch[0], item 2 of sTouch[0], item 1 of sTouch[1], item 2 of sTouch[1], tThick, item 1 of sColor, item 2 of sColor, item 3 of sColor, 255
         end if
      else
         xt3d_DrawCircleV item 1 of sMouse, item 2 of sMouse, 35, item 1 of sColor, item 2 of sColor, item 3 of sColor, 127
         xt3d_DrawCircleV item 1 of sMouse, item 2 of sMouse, 5, item 1 of sColor, item 2 of sColor, item 3 of sColor, 255
      end if
   end if
end xtExDraw

on xtExFree
end xtExFree
