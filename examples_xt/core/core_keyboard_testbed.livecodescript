script "core_keyboard_testbed"
-- ===========================================================================================
-- core_keyboard_testbed: our xTalk version of the raylib example "core_keyboard_testbed" (core/core_keyboard_testbed.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a US keyboard drawn key by key: each key lights maroon while raylib sees it held; the mouse highlights the key under it. The last key code and typed character are written at the bottom (raylib's C writes them to its log, which LiveCode does not show).
-- Keys: every key on the keyboard (Esc too: it does not end this one).
--       Esc is a key here, so the raylib window's close box ends it (or closing this small stack).
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_keyboard_testbed
--
-- Original example: raylib [core] example "core_keyboard_testbed"
--   Copyright (c) 2026 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core keyboard testbed - the raylib window's close box ends it"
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

constant kSpacing = 4   -- KEY_REC_SPACING
constant kOffX = 26     -- keyboardOffset
constant kOffY = 80
-- each row: key code:width, ... (0 = KEY_NULL, an empty key)
constant kRow1 = "256:45,290:45,291:45,292:45,293:45,294:45,295:45,296:45,297:45,298:45,299:45,300:45,301:45,283:62,284:45"
constant kRow2 = "96:25,49:45,50:45,51:45,52:45,53:45,54:45,55:45,56:45,57:45,48:45,45:45,61:45,259:82,261:45"
constant kRow3 = "258:50,81:45,87:45,69:45,82:45,84:45,89:45,85:45,73:45,79:45,80:45,91:45,93:45,92:57,260:45"
constant kRow4 = "280:68,65:45,83:45,68:45,70:45,71:45,72:45,74:45,75:45,76:45,59:45,39:45,257:88,266:45"
constant kRow5 = "340:80,90:45,88:45,67:45,86:45,66:45,78:45,77:45,44:45,46:45,47:45,344:76,265:45,267:45"
constant kRow6 = "341:80,343:45,342:45,32:208,346:45,162:45,0:45,345:60,263:45,264:45,262:45"
-- GetKeyText: code:text
constant kKeyText = "39:'|44:,|45:-|46:.|47:/|48:0|49:1|50:2|51:3|52:4|53:5|54:6|55:7|56:8|57:9|59:;|61:=|91:[|92:\|93:]|96:`|32:SPACE|256:ESC|257:ENTER|258:TAB|259:BACK|260:INS|261:DEL|262:RIGHT|263:LEFT|264:DOWN|265:UP|266:PGUP|267:PGDOWN|268:HOME|269:END|280:CAPS|281:LOCK|282:NUMLOCK|283:PRINTSCR|284:PAUSE|290:F1|291:F2|292:F3|293:F4|294:F5|295:F6|296:F7|297:F8|298:F9|299:F10|300:F11|301:F12|340:LSHIFT|341:LCTRL|342:LALT|343:WIN|344:RSHIFT|345:RCTRL|346:ALTGR|347:RSUPER|348:KBMENU|320:KP0|321:KP1|322:KP2|323:KP3|324:KP4|325:KP5|326:KP6|327:KP7|328:KP8|329:KP9|330:KPDEC|331:KPDIV|332:KPMUL|333:KPSUB|334:KPADD|335:KPENTER|336:KPEQU"

local sText, sRows, sHeights, sLastKey, sLastChar, sMouse

on xtExSetup
   local tPair, i
   xt3d_InitWindow 800, 450, "raylib [core] example - keyboard testbed (xTalk)"
   xt3d_ClearWindowState 128
   xt3d_SetExitKey 0   -- KEY_NULL: Esc does not end it (xtExFree gives Esc back)
   set the itemDelimiter to "|"
   repeat for each item tPair in kKeyText
      put char offset(":", tPair) + 1 to -1 of tPair into sText[char 1 to offset(":", tPair) - 1 of tPair]
   end repeat
   repeat with i = 65 to 90   -- A..Z
      put numToChar(i) into sText[i]
   end repeat
   set the itemDelimiter to comma
   put kRow1 into sRows[1]
   put kRow2 into sRows[2]
   put kRow3 into sRows[3]
   put kRow4 into sRows[4]
   put kRow5 into sRows[5]
   put kRow6 into sRows[6]
   put 30 into sHeights[1]
   repeat with i = 2 to 6
      put 38 into sHeights[i]
   end repeat
   put empty into sLastKey
   put empty into sLastChar
end xtExSetup

on xtExUpdate
   local tKey, tChar
   put xt3d_GetKeyPressed() into tKey   -- the key code
   if tKey > 0 then put format("KEY PRESSED: %d", tKey) into sLastKey
   put xt3d_GetCharPressed() into tChar   -- the character, by the system's keyboard layout
   if tChar > 0 then put "CHAR PRESSED: " & numToCodepoint(tChar) & " (" & tChar & ")" into sLastChar
   put xt3d_GetMousePosition() into sMouse
end xtExUpdate

-- GuiKeyboardKey
command xtKey pX, pY, pW, pH, pKey
   local tText
   if pKey is 0 then
      xt3d_DrawRectangleLinesEx pX, pY, pW, pH, 2, 200,200,200,255   -- LIGHTGRAY
   else
      put sText[pKey] into tText
      if xt3d_IsKeyDown(pKey) then
         xt3d_DrawRectangleLinesEx pX, pY, pW, pH, 2, 190,33,55,255   -- MAROON
         xt3d_DrawText tText, trunc(pX + 4), trunc(pY + 4), 10, 190,33,55,255
      else
         xt3d_DrawRectangleLinesEx pX, pY, pW, pH, 2, 80,80,80,255   -- DARKGRAY
         xt3d_DrawText tText, trunc(pX + 4), trunc(pY + 4), 10, 80,80,80,255
      end if
   end if
   if xt3d_CheckCollisionPointRec(item 1 of sMouse, item 2 of sMouse, pX, pY, pW, pH) then
      xt3d_DrawRectangle pX, pY, pW, pH, 230,41,55,51   -- Fade(RED, 0.2)
      xt3d_DrawRectangleLinesEx pX, pY, pW, pH, 3, 230,41,55,255   -- RED
   end if
end xtKey

on xtExDraw
   local tRow, tY, tX, tPair, tCode, tWidth
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawText "KEYBOARD LAYOUT: ENG-US", 26, 38, 20, 200,200,200,255
   put kOffY into tY
   repeat with tRow = 1 to 6
      put 0 into tX
      repeat for each item tPair in sRows[tRow]
         put char 1 to offset(":", tPair) - 1 of tPair into tCode
         put char offset(":", tPair) + 1 to -1 of tPair into tWidth
         xtKey kOffX + tX, tY, tWidth, sHeights[tRow], tCode
         add tWidth + kSpacing to tX
      end repeat
      add sHeights[tRow] + kSpacing to tY
   end repeat
   -- ours: what raylib's C sends to its log
   xt3d_DrawText sLastKey, 26, 400, 20, 130,130,130,255   -- GRAY
   xt3d_DrawText sLastChar, 300, 400, 20, 130,130,130,255
end xtExDraw

on xtExFree
   if xt3d_IsWindowReady() then xt3d_SetExitKey 256   -- Esc ends the next example again
end xtExFree
