script "text_inline_styling"
-- ===========================================================================================
-- text_inline_styling: our xTalk version of the raylib example "text_inline_styling" (text/text_inline_styling.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: colour codes inside the text: [cRRGGBBAA] sets the letter colour, [bRRGGBBAA] a background, [r] resets; each glyph measured from the font's glyph table (xt3d_FontGlyph) and drawn with DrawTextCodepoint; the last line changes colour three times a second and gets a box measured the same way.
-- Keys: none.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py text_inline_styling
--
-- Original example: raylib [text] example "text_inline_styling"
--   Copyright (c) 2025 Wagner Barongello (@SultansOfCode) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib text inline styling - Esc in the raylib window ends it"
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

local sFont, sBase, sGlyph, sFrame, sRandom

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [text] example - inline styling (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_GetFontDefault() into sFont   -- taken once (each call makes a new handle)
   put item 1 of xt3d_FontInfo(sFont) into sBase
   put "230,41,55,255" into sRandom   -- RED
   put 0 into sFrame
end xtExSetup

-- glyph fields of a character, asked once each: value,offsetX,offsetY,advanceX,recX,recY,recW,recH
function xtGlyph pCode
   if sGlyph[pCode] is empty then put xt3d_FontGlyph(sFont, xt3d_GetGlyphIndex(sFont, pCode)) into sGlyph[pCode]
   return sGlyph[pCode]
end xtGlyph

-- "RRGGBBAA" -> "r,g,b,a" (raylib's GetColor of the hex number); missing digits count as 0, as strtoul reads them
function xtHexColor pHex
   local tOut, k
   repeat while the number of chars of pHex < 8
      put "0" before pHex
   end repeat
   repeat with k = 0 to 3
      put baseConvert(char 2 * k + 1 to 2 * k + 2 of pHex, 16, 10) & "," after tOut
   end repeat
   delete char -1 of tOut
   return tOut
end xtHexColor

-- the hex digits from char pFrom on (stops at ] or anything else)
function xtHexAt pText, pFrom
   local tHex, c
   repeat while pFrom <= the number of chars of pText
      put char pFrom of pText into c
      if c is "]" or not (c is in "0123456789ABCDEFabcdef") then exit repeat
      put c after tHex
      add 1 to pFrom
   end repeat
   return tHex
end xtHexAt

-- raylib's DrawTextStyled (all ASCII here, so one char is one codepoint)
on xtDrawTextStyled pText, pX, pY, pSize, pSpacing, pColor
   local tFront, tBack, tScale, tOffX, tLen, i, c, cp, tHex, g, tInc
   put pColor into tFront
   put "0,0,0,0" into tBack   -- BLANK
   put pSize / sBase into tScale
   put 0 into tOffX
   put the number of chars of pText into tLen
   put 1 into i
   repeat while i <= tLen
      put char i of pText into c
      if c is "[" then
         if i + 2 <= tLen and char i + 1 of pText is "r" and char i + 2 of pText is "]" then
            put pColor into tFront
            put "0,0,0,0" into tBack
            add 3 to i
            next repeat
         else if i + 1 <= tLen and (char i + 1 of pText is "c" or char i + 1 of pText is "b") then
            put xtHexAt(pText, i + 2) into tHex
            if char i + 1 of pText is "c" then put xtHexColor(tHex) into tFront else put xtHexColor(tHex) into tBack
            add 2 + the number of chars of tHex + 1 to i   -- "[c", the digits, "]"
            next repeat
         end if
      end if
      put charToNum(c) into cp
      put xtGlyph(cp) into g
      if item 4 of g = 0 then put item 7 of g * tScale + pSpacing into tInc else put item 4 of g * tScale + pSpacing into tInc
      if item 4 of tBack > 0 then
         xt3d_DrawRectangleRec pX + tOffX, pY - 4, tInc, pSize + 8, item 1 of tBack, item 2 of tBack, item 3 of tBack, item 4 of tBack
      end if
      if cp is not 32 and cp is not 9 then
         xt3d_DrawTextCodepoint sFont, cp, pX + tOffX, pY, pSize, item 1 of tFront, item 2 of tFront, item 3 of tFront, item 4 of tFront
      end if
      add tInc to tOffX
      add 1 to i
   end repeat
end xtDrawTextStyled

-- raylib's MeasureTextStyled: width,height without the style codes
function xtMeasureTextStyled pText, pSize, pSpacing
   local tW, tCount, tLen, i, c, tHex, g
   put 0 into tW
   put 0 into tCount
   put the number of chars of pText into tLen
   put 1 into i
   repeat while i <= tLen
      put char i of pText into c
      if c is "[" and i + 2 <= tLen and char i + 1 of pText is "r" and char i + 2 of pText is "]" then
         add 3 to i
      else if c is "[" and i + 1 <= tLen and (char i + 1 of pText is "c" or char i + 1 of pText is "b") then
         put xtHexAt(pText, i + 2) into tHex
         add 2 + the number of chars of tHex + 1 to i
      else
         put xtGlyph(charToNum(c)) into g
         if item 4 of g > 0 then add item 4 of g to tW else add item 7 of g + item 2 of g to tW
         add 1 to tCount
         add 1 to i
      end if
   end repeat
   return tW * pSize / sBase + (tCount - 1) * pSpacing & "," & pSize
end xtMeasureTextStyled

on xtExUpdate
   add 1 to sFrame
   if sFrame mod 20 is 0 then
      put xt3d_GetRandomValue(0, 255) & "," & xt3d_GetRandomValue(0, 255) & "," & xt3d_GetRandomValue(0, 255) & ",255" into sRandom
   end if
end xtExUpdate

-- two hex digits, lower case like %02x
function xtHex2 n
   local h
   put toLower(baseConvert(n, 10, 16)) into h
   if the number of chars of h < 2 then put "0" before h
   return h
end xtHex2

on xtExDraw
   local tText, tSize
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xtDrawTextStyled "This changes the [cFF0000FF]foreground color[r] of provided text!!!", 100, 80, 20, 2, "0,0,0,255"
   xtDrawTextStyled "This changes the [bFF00FFFF]background color[r] of provided text!!!", 100, 120, 20, 2, "0,0,0,255"
   xtDrawTextStyled "This changes the [c00ff00ff][bff0000ff]foreground and background colors[r]!!!", 100, 160, 20, 2, "0,0,0,255"
   xtDrawTextStyled "This changes the [c00ff00ff]alpha[r] relative [cffffffff][b000000ff]from source[r] [cff000088]color[r]!!!", \
         100, 200, 20, 2, "0,0,0,100"
   put "Let's be [c" & xtHex2(item 1 of sRandom) & xtHex2(item 2 of sRandom) & xtHex2(item 3 of sRandom) & "FF]CREATIVE[r] !!!" into tText
   xtDrawTextStyled tText, 100, 240, 40, 2, "0,0,0,255"
   put xtMeasureTextStyled(tText, 40, 2) into tSize
   xt3d_DrawRectangleLines 100, 240, trunc(item 1 of tSize), trunc(item 2 of tSize), 0,228,48,255   -- GREEN
end xtExDraw

on xtExFree
   put 0 into sFont   -- the default font belongs to raylib
   put empty into sGlyph
end xtExFree
