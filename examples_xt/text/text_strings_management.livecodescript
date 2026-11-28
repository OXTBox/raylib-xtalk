script "text_strings_management"
-- ===========================================================================================
-- text_strings_management: our xTalk version of the raylib example "text_strings_management" (text/text_strings_management.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: text pieces to grab and throw, slice in half, shatter into letters, glue together, or split at a typed letter (raylib's text functions as xTalk chunks).
-- Keys: left drag = grab and throw, right click = slice, Shift + right click = shatter, Ctrl while dragging = glue, middle click = scatter, 1-6 = start again (upper, lower, Pascal, snake, camel case), a letter = split the one piece at that letter.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py text_strings_management
--
-- Original example: raylib [text] example "text_strings_management"
--   Copyright (c) 2025 David Buzatto (@davidbuzatto), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib text strings management - Esc in the raylib window ends it"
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

constant kFont = 30, kMaxParticles = 100, kStart = "raylib => fun videogames programming!"
local sP, sCount   -- sP[i]["text" / "x" / "y" / "w" / "h" / "vx" / "vy" / "px" / "py" / "color" / "grabbed"], i = 1..sCount
local sGrabbed, sOffX, sOffY   -- the index of the grabbed piece (0: none) and where it was taken

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [text] example - strings management (xTalk)"
   xt3d_ClearWindowState 128   -- FLAG_WINDOW_HIDDEN off: make sure it shows
   put 0 into sGrabbed
   xtExFirst kStart
end xtExSetup

-------------------------------------------------------------------------- the pieces

-- a new piece at the end of the list
on xtExAdd pText, pX, pY, pColor
   local tP
   put pText into tP["text"]
   put pX into tP["x"]
   put pY into tP["y"]
   put xt3d_MeasureText(pText, kFont) + 5 * 2 into tP["w"]   -- padding 5 each side
   put kFont + 5 * 2 into tP["h"]
   put xt3d_GetRandomValue(-200, 200) into tP["vx"]
   put xt3d_GetRandomValue(-200, 200) into tP["vy"]
   put 0 into tP["px"]
   put 0 into tP["py"]
   put pColor into tP["color"]
   put false into tP["grabbed"]
   add 1 to sCount
   put tP into sP[sCount]
end xtExAdd

-- take piece pPos out, the later ones move down one (raylib's RealocateTextParticles)
on xtExRemove pPos
   repeat with i = pPos + 1 to sCount
      put sP[i] into sP[i - 1]
   end repeat
   delete variable sP[sCount]
   subtract 1 from sCount
   if sGrabbed = pPos then
      put 0 into sGrabbed
   else if sGrabbed > pPos then
      subtract 1 from sGrabbed
   end if
end xtExRemove

function xtExRandomColor
   return xt3d_GetRandomValue(0, 255), xt3d_GetRandomValue(0, 255), xt3d_GetRandomValue(0, 255)
end xtExRandomColor

on xtExFirst pText
   delete variable sP
   put 0 into sCount
   put 0 into sGrabbed
   xtExAdd pText, xt3d_GetScreenWidth() / 2, xt3d_GetScreenHeight() / 2, "245,245,245"   -- RAYWHITE
end xtExFirst

-- piece pPos cut into pieces of pLength characters (1 = shatter into letters)
on xtExSlice pPos, pLength
   local tText, tLen, tX, tY, tW, i
   put sP[pPos]["text"] into tText
   put the number of chars of tText into tLen
   if tLen <= 1 or sCount + tLen >= kMaxParticles then exit xtExSlice
   put sP[pPos]["x"] into tX
   put sP[pPos]["y"] into tY
   put sP[pPos]["w"] into tW
   put 0 into i
   repeat while i < tLen   -- not "repeat with ... step": LiveCode runs one step past the end
      xtExAdd char i + 1 to i + pLength of tText, tX + i * tW / tLen, tY, xtExRandomColor()
      add pLength to i
   end repeat
   xtExRemove pPos
end xtExSlice

-- the one piece split at every pChar (case counts, as in C): the pChar letters and the parts between
on xtExSliceByChar pChar
   local tText, tCode, tTokens, tToken, tCount, tX, tY, tW, tLen
   put sP[1]["text"] into tText
   put charToNum(pChar) into tCode
   put 1 into tCount
   put empty into tTokens[1]
   repeat for each char c in tText   -- raylib's TextSplit, compared by character code
      if charToNum(c) = tCode then
         add 1 to tCount
         put empty into tTokens[tCount]
      else
         put c after tTokens[tCount]
      end if
   end repeat
   if tCount < 2 then exit xtExSliceByChar
   put sP[1]["x"] into tX
   put sP[1]["y"] into tY
   put sP[1]["w"] into tW
   repeat for each char c in tText
      if charToNum(c) = tCode then xtExAdd pChar, tX, tY, xtExRandomColor()
   end repeat
   repeat with i = 0 to tCount - 1
      put tTokens[i + 1] into tToken
      put the number of chars of tToken into tLen
      if tLen = 0 then   -- C divides by 0 here (an empty part lands at no place); here it stays at x
         xtExAdd tToken, tX, tY, xtExRandomColor()
      else
         xtExAdd tToken, tX + i * tW / tLen, tY, xtExRandomColor()
      end if
   end repeat
   xtExRemove 1
end xtExSliceByChar

-- the grabbed piece and pTarget become one piece (grabbed text first), still held
on xtExGlue pTarget
   local tFirst, tSecond
   xtExAdd sP[sGrabbed]["text"] & sP[pTarget]["text"], sP[sGrabbed]["x"], sP[sGrabbed]["y"], "245,245,245"
   put true into sP[sCount]["grabbed"]
   put max(sGrabbed, pTarget) into tFirst   -- the later one first, so the other keeps its place
   put min(sGrabbed, pTarget) into tSecond
   put 0 into sGrabbed
   xtExRemove tFirst
   xtExRemove tSecond
   put sCount into sGrabbed
end xtExGlue

-------------------------------------------------------------------------- case changes (raylib's TextToPascal, TextToSnake, TextToCamel)

-- Pascal (pCamel false) or camel case: each "_" dropped and the letter after it made a capital
function xtExFromSnake pText, pCamel
   local tOut, tUp
   if pCamel then put toLower(char 1 of pText) into tOut
   else put toUpper(char 1 of pText) into tOut
   repeat with i = 2 to the number of chars of pText
      if char i of pText is "_" then
         put true into tUp
      else if tUp then
         put toUpper(char i of pText) after tOut
         put false into tUp
      else
         put char i of pText after tOut
      end if
   end repeat
   return tOut
end xtExFromSnake

function xtExToSnake pText
   local tOut, tCode
   put toLower(char 1 of pText) into tOut
   repeat with i = 2 to the number of chars of pText
      put charToNum(char i of pText) into tCode
      if tCode >= 65 and tCode <= 90 then   -- A..Z
         put "_" & toLower(char i of pText) after tOut
      else
         put char i of pText after tOut
      end if
   end repeat
   return tOut
end xtExToSnake

-------------------------------------------------------------------------- the frame

function xtExHit pWhich, pX, pY
   return pX >= sP[pWhich]["x"] and pX < sP[pWhich]["x"] + sP[pWhich]["w"] and pY >= sP[pWhich]["y"] and pY < sP[pWhich]["y"] + sP[pWhich]["h"]
end xtExHit

function xtExOverlap pA, pB   -- CheckCollisionRecs
   return sP[pA]["x"] < sP[pB]["x"] + sP[pB]["w"] and sP[pA]["x"] + sP[pA]["w"] > sP[pB]["x"] and \
         sP[pA]["y"] < sP[pB]["y"] + sP[pB]["h"] and sP[pA]["y"] + sP[pA]["h"] > sP[pB]["y"]
end xtExOverlap

on xtExUpdate
   local tDelta, tMX, tMY, tKey, j
   put xt3d_GetFrameTime() into tDelta
   put xt3d_GetMouseX() into tMX
   put xt3d_GetMouseY() into tMY

   if xt3d_IsMouseButtonPressed(0) then   -- LEFT: grab the top piece under the mouse
      repeat with i = sCount down to 1
         put tMX - sP[i]["x"] into sOffX
         put tMY - sP[i]["y"] into sOffY
         if xtExHit(i, tMX, tMY) then
            put true into sP[i]["grabbed"]
            put i into sGrabbed
            exit repeat
         end if
      end repeat
   end if
   if xt3d_IsMouseButtonReleased(0) and sGrabbed > 0 then
      put false into sP[sGrabbed]["grabbed"]
      put 0 into sGrabbed
   end if
   if xt3d_IsMouseButtonPressed(1) then   -- RIGHT: slice (Shift: shatter) the top piece under the mouse
      repeat with i = sCount down to 1
         if xtExHit(i, tMX, tMY) then
            if xt3d_IsKeyDown(340) then   -- KEY_LEFT_SHIFT
               xtExSlice i, 1
            else
               xtExSlice i, the number of chars of sP[i]["text"] div 2
            end if
            exit repeat
         end if
      end repeat
   end if
   if xt3d_IsMouseButtonPressed(2) then   -- MIDDLE: scatter
      repeat with i = 1 to sCount
         if not sP[i]["grabbed"] then
            put xt3d_GetRandomValue(-2000, 2000) into sP[i]["vx"]
            put xt3d_GetRandomValue(-2000, 2000) into sP[i]["vy"]
         end if
      end repeat
   end if

   if xt3d_IsKeyPressed(49) then xtExFirst kStart   -- 1..6
   if xt3d_IsKeyPressed(50) then xtExFirst toUpper(kStart)
   if xt3d_IsKeyPressed(51) then xtExFirst toLower(kStart)
   if xt3d_IsKeyPressed(52) then xtExFirst xtExFromSnake("raylib_fun_videogames_programming", false)
   if xt3d_IsKeyPressed(53) then xtExFirst xtExToSnake("RaylibFunVideogamesProgramming")
   if xt3d_IsKeyPressed(54) then xtExFirst xtExFromSnake("raylib_fun_videogames_programming", true)

   put xt3d_GetCharPressed() into tKey
   if tKey >= 65 and tKey <= 122 and sCount = 1 then xtExSliceByChar numToChar(tKey)   -- 'A'..'z'

   repeat with i = 1 to sCount
      if not sP[i]["grabbed"] then   -- fly, bounce off the edges (losing 10%), slow down
         add sP[i]["vx"] * tDelta to sP[i]["x"]
         add sP[i]["vy"] * tDelta to sP[i]["y"]
         if sP[i]["x"] + sP[i]["w"] >= 800 then
            put 800 - sP[i]["w"] into sP[i]["x"]
            put -sP[i]["vx"] * 0.9 into sP[i]["vx"]
         else if sP[i]["x"] <= 0 then
            put 0 into sP[i]["x"]
            put -sP[i]["vx"] * 0.9 into sP[i]["vx"]
         end if
         if sP[i]["y"] + sP[i]["h"] >= 450 then
            put 450 - sP[i]["h"] into sP[i]["y"]
            put -sP[i]["vy"] * 0.9 into sP[i]["vy"]
         else if sP[i]["y"] <= 0 then
            put 0 into sP[i]["y"]
            put -sP[i]["vy"] * 0.9 into sP[i]["vy"]
         end if
         multiply sP[i]["vx"] by 0.99
         multiply sP[i]["vy"] by 0.99
      else   -- held: follows the mouse; its speed is how far it moved this frame (a throw on release)
         put tMX - sOffX into sP[i]["x"]
         put tMY - sOffY into sP[i]["y"]
         put (sP[i]["x"] - sP[i]["px"]) / tDelta into sP[i]["vx"]
         put (sP[i]["y"] - sP[i]["py"]) / tDelta into sP[i]["vy"]
         put sP[i]["x"] into sP[i]["px"]
         put sP[i]["y"] into sP[i]["py"]
         if xt3d_IsKeyDown(341) and sGrabbed > 0 then   -- KEY_LEFT_CONTROL: glue what it touches
            put 1 into j
            repeat while j <= sCount
               if j <> sGrabbed and xtExOverlap(sGrabbed, j) then xtExGlue j
               add 1 to j
            end repeat
         end if
      end if
      if i >= sCount then exit repeat   -- a glue made the list shorter
   end repeat
end xtExUpdate

on xtExDraw
   local tC
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   repeat with i = 1 to sCount
      put sP[i]["color"] into tC
      xt3d_DrawRectangleRec sP[i]["x"] - 5, sP[i]["y"] - 5, sP[i]["w"] + 10, sP[i]["h"] + 10, 0,0,0,255   -- border 5
      xt3d_DrawRectangleRec sP[i]["x"], sP[i]["y"], sP[i]["w"], sP[i]["h"], item 1 of tC, item 2 of tC, item 3 of tC, 255
      xt3d_DrawText sP[i]["text"], trunc(sP[i]["x"] + 5), trunc(sP[i]["y"] + 5), kFont, 0,0,0,255
   end repeat
   xt3d_DrawText "grab a text particle by pressing with the mouse and throw it by releasing", 10, 10, 10, 80,80,80,255
   xt3d_DrawText "slice a text particle by pressing it with the mouse right button", 10, 30, 10, 80,80,80,255
   xt3d_DrawText "shatter a text particle keeping left shift pressed and pressing it with the mouse right button", 10, 50, 10, 80,80,80,255
   xt3d_DrawText "glue text particles by grabbing than and keeping left control pressed", 10, 70, 10, 80,80,80,255
   xt3d_DrawText "1 to 6 to reset", 10, 90, 10, 80,80,80,255
   xt3d_DrawText "when you have only one text particle, you can slice it by pressing a char", 10, 110, 10, 80,80,80,255
   xt3d_DrawText "TEXT PARTICLE COUNT:" && sCount, 10, xt3d_GetScreenHeight() - 30, 20, 0,0,0,255
end xtExDraw

on xtExFree
end xtExFree
