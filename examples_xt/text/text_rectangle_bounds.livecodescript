script "text_rectangle_bounds"
-- ===========================================================================================
-- text_rectangle_bounds: our xTalk version of the raylib example "text_rectangle_bounds" (text/text_rectangle_bounds.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: text kept inside a box you can resize, with word wrap on or off; each glyph is measured from the font's own glyph table (xt3d_FontGlyph: advanceX, rec width) and drawn one by one with DrawTextCodepoint.
-- Keys: Space toggles word wrap; drag the small square at the box's bottom right corner to resize it.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py text_rectangle_bounds
--
-- Original example: raylib [text] example "text_rectangle_bounds"
--   Copyright (c) 2018-2025 Vlad Adrian (@demizdor) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib text rectangle bounds - Esc in the raylib window ends it"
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

local sFont, sBase, sCodes, sLen, sWrap, sResizing, sBox, sLastMouse, sBorder, sWidthOf

on xtExSetup
   local tText, c, n
   xt3d_InitWindow 800, 450, "raylib [text] example - rectangle bounds (xTalk)"
   xt3d_ClearWindowState 128
   put "Text cannot escape" & tab & "this container" & tab & "...word wrap also works when active so here's " & \
         "a long text for testing." & return & return & "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod " & \
         "tempor incididunt ut labore et dolore magna aliqua. Nec ullamcorper sit amet risus nullam eget felis eget." into tText
   -- the text as codepoints, 0-based like the C loop (all ASCII here: one byte, one codepoint)
   put xt3d_LoadCodepoints(tText) into c
   put 0 into n
   repeat for each item c in c
      put c into sCodes[n]
      add 1 to n
   end repeat
   put n into sLen
   put true into sWrap
   put false into sResizing
   put "25,25," & 800 - 50 & "," & 450 - 250 into sBox   -- x,y,width,height
   put "0,0" into sLastMouse
   put xt3d_GetFontDefault() into sFont
   put item 1 of xt3d_FontInfo(sFont) into sBase
end xtExSetup

-- a glyph's width before scaling: advanceX, or its rectangle's width when advanceX is 0 (asked once a codepoint)
function xtGlyphWidth pCode
   local g
   if sWidthOf[pCode] is empty then
      put xt3d_FontGlyph(sFont, xt3d_GetGlyphIndex(sFont, pCode)) into g   -- value,offsetX,offsetY,advanceX,recX,recY,recW,recH
      if item 4 of g = 0 then put item 7 of g into sWidthOf[pCode] else put item 4 of g into sWidthOf[pCode]
   end if
   return sWidthOf[pCode]
end xtGlyphWidth

-- raylib's DrawTextBoxed (DrawTextBoxedSelectable with nothing selected). Word wrap measures a line first
-- (state 0), then goes back to its start and draws it (state 1).
on xtDrawTextBoxed pX, pY, pW, pH, pSize, pSpacing, pWrap, pR, pG, pB, pA
   local tScale, tState, tStart, tEnd, i, cp, tGlyphW, tOffX, tOffY, tLineH
   put pSize / sBase into tScale
   put (sBase + sBase / 2) * tScale into tLineH
   if pWrap then put 0 into tState else put 1 into tState
   put -1 into tStart
   put -1 into tEnd
   put 0 into tOffX
   put 0 into tOffY
   put 0 into i
   repeat while i < sLen
      put sCodes[i] into cp
      put 0 into tGlyphW
      if cp is not 10 then
         put xtGlyphWidth(cp) * tScale into tGlyphW
         if i + 1 < sLen then add pSpacing to tGlyphW
      end if
      if tState is 0 then   -- measuring: where does this line end?
         if cp is 32 or cp is 9 or cp is 10 then put i into tEnd
         if tOffX + tGlyphW > pW then
            if tEnd < 1 then put i into tEnd
            if i = tEnd then subtract 1 from tEnd
            if tStart + 1 = tEnd then put i - 1 into tEnd
            put 1 into tState
         else if i + 1 = sLen then
            put i into tEnd
            put 1 into tState
         else if cp is 10 then
            put 1 into tState
         end if
         if tState is 1 then   -- back to the line's start, to draw it
            put 0 into tOffX
            put tStart into i
            put 0 into tGlyphW
         end if
      else   -- drawing
         if cp is 10 then
            if not pWrap then
               add tLineH to tOffY
               put 0 into tOffX
            end if
         else
            if not pWrap and tOffX + tGlyphW > pW then
               add tLineH to tOffY
               put 0 into tOffX
            end if
            if tOffY + sBase * tScale > pH then exit repeat
            if cp is not 32 and cp is not 9 then
               xt3d_DrawTextCodepoint sFont, cp, pX + tOffX, pY + tOffY, pSize, pR, pG, pB, pA
            end if
         end if
         if pWrap and i = tEnd then
            add tLineH to tOffY
            put 0 into tOffX
            put tEnd into tStart
            put -1 into tEnd
            put 0 into tGlyphW
            put 0 into tState
         end if
      end if
      if tOffX is not 0 or cp is not 32 then add tGlyphW to tOffX   -- no leading spaces
      add 1 to i
   end repeat
end xtDrawTextBoxed

on xtExUpdate
   local tMouse, tW, tH
   if xt3d_IsKeyPressed(32) then put not sWrap into sWrap   -- KEY_SPACE
   put xt3d_GetMousePosition() into tMouse
   if xt3d_CheckCollisionPointRec(item 1 of tMouse, item 2 of tMouse, item 1 of sBox, item 2 of sBox, item 3 of sBox, item 4 of sBox) then
      put "190,33,55,102" into sBorder   -- Fade(MAROON, 0.4)
   else if not sResizing then
      put "190,33,55,255" into sBorder   -- MAROON
   end if
   if sResizing then
      if xt3d_IsMouseButtonReleased(0) then put false into sResizing   -- MOUSE_BUTTON_LEFT
      put item 3 of sBox + (item 1 of tMouse - item 1 of sLastMouse) into tW
      put max(60, min(800 - 50, tW)) into item 3 of sBox
      put item 4 of sBox + (item 2 of tMouse - item 2 of sLastMouse) into tH
      put max(60, min(450 - 160, tH)) into item 4 of sBox
   else
      if xt3d_IsMouseButtonDown(0) and xt3d_CheckCollisionPointRec(item 1 of tMouse, item 2 of tMouse, \
            item 1 of sBox + item 3 of sBox - 17, item 2 of sBox + item 4 of sBox - 17, 14, 14) then put true into sResizing
   end if
   put tMouse into sLastMouse
end xtExUpdate

on xtExDraw
   local b
   put sBorder into b
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawRectangleLinesEx item 1 of sBox, item 2 of sBox, item 3 of sBox, item 4 of sBox, 3, item 1 of b, item 2 of b, item 3 of b, item 4 of b
   xtDrawTextBoxed item 1 of sBox + 4, item 2 of sBox + 4, item 3 of sBox - 4, item 4 of sBox - 4, 20, 2, sWrap, 130,130,130,255   -- GRAY
   xt3d_DrawRectangleRec item 1 of sBox + item 3 of sBox - 17, item 2 of sBox + item 4 of sBox - 17, 14, 14, item 1 of b, item 2 of b, item 3 of b, item 4 of b
   xt3d_DrawRectangle 0, 450 - 54, 800, 54, 130,130,130,255   -- GRAY
   xt3d_DrawRectangleRec 382, 450 - 34, 12, 12, 190,33,55,255   -- MAROON
   xt3d_DrawText "Word Wrap: ", 313, 450 - 115, 20, 0,0,0,255   -- BLACK
   if sWrap then
      xt3d_DrawText "ON", 447, 450 - 115, 20, 230,41,55,255   -- RED
   else
      xt3d_DrawText "OFF", 447, 450 - 115, 20, 0,0,0,255
   end if
   xt3d_DrawText "Press [SPACE] to toggle word wrap", 218, 450 - 86, 20, 130,130,130,255
   xt3d_DrawText "Click hold & drag the    to resize the container", 155, 450 - 38, 20, 245,245,245,255   -- RAYWHITE
end xtExDraw

on xtExFree
   put 0 into sFont   -- the default font belongs to raylib
   put empty into sWidthOf
end xtExFree
