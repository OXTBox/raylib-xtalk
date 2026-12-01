script "text_3d_drawing"
-- ===========================================================================================
-- text_3d_drawing: our xTalk version of the raylib example "text_3d_drawing" (text/text_3d_drawing.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: text drawn as flat quads in the 3D world: each glyph's rectangle from the font atlas (xt3d_FontGlyph) becomes a textured quad with rlgl calls; "~~" makes part of the text wave, layers stack copies of it, and you can type new text. Clicking the cube picks new colours.
-- Keys: type to change the text (Backspace, Enter); Left/Right size, Up/Down spacing, PgUp/PgDn line spacing, Home/End layers, Insert/Delete layer distance, Tab multicolour, F1 letter boxes, F2 text box, F3 free camera (W A S D; the mouse is never locked); click the cube; drop a .ttf or .fnt font file on the raylib window to change the font.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py text_3d_drawing
--
-- Original example: raylib [text] example "text_3d_drawing"
--   Copyright (c) 2021-2025 Vlad Adrian (@demizdor), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib text 3d drawing - Esc in the raylib window ends it"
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

constant kMaxLayers = 32
constant kQuads = 7   -- RL_QUADS

local sCamera, sMode, sSpin, sMulti, sFont, sFontTex, sTexW, sTexH, sBase, sPad, sGlyph
local sFontSize, sFontSpacing, sLineSpacing, sText, sLayers, sLayerDist, sTime, sLight, sDark, sShader, sMultiColors
local sShowLetterBox, sShowTextBox, sQuads, sFront, sBack, sBoxes, sQuadCount, sOwnFont

on xtExSetup
   xt3d_SetConfigFlags 32 + 64   -- FLAG_MSAA_4X_HINT | FLAG_VSYNC_HINT
   xt3d_InitWindow 800, 450, "raylib [text] example - 3d drawing (xTalk)"
   xt3d_ClearWindowState 128
   put true into sSpin
   put false into sMulti
   put xt3d_CameraCreate(-10, 15, -10, 0, 0, 0, 0, 1, 0, 45, 0) into sCamera
   put 2 into sMode   -- CAMERA_ORBITAL
   put xt3d_GetFontDefault() into sFont   -- taken once (each call makes a new handle)
   put false into sOwnFont   -- the default font belongs to raylib
   xtFontFields
   put 0.8 into sFontSize
   put 0.05 into sFontSpacing
   put -0.1 into sLineSpacing
   put "Hello ~~World~~ in 3D!" into sText
   put 1 into sLayers
   put 0.01 into sLayerDist
   put 0 into sTime
   put "190,33,55,255" into sLight   -- MAROON
   put "230,41,55,255" into sDark   -- RED
   put xt3d_LoadShader("", xtExResource("shaders/glsl330/alpha_discard.fs")) into sShader
   put false into sShowLetterBox
   put false into sShowTextBox
   -- raylib's C locks the mouse here (DisableCursor). Owner, 30 Nov: the mouse stays free and visible all the time
   -- (to click the cube), so no cursor call here or at F3.
   --xt3d_EnableCursor
end xtExSetup

-- the fields of sFont the drawing needs, asked once a font: base size, padding, its atlas (GL id, size)
command xtFontFields
   local tInfo
   put item 1 of xt3d_FontInfo(sFont) into sBase
   put item 3 of xt3d_FontInfo(sFont) into sPad   -- glyphPadding
   put xt3d_TextureInfo(xt3d_FontGetTexture(sFont)) into tInfo   -- id,width,height
   put item 1 of tInfo into sFontTex
   put item 2 of tInfo into sTexW
   put item 3 of tInfo into sTexH
   put empty into sGlyph   -- the glyph fields of the old font are gone
end xtFontFields

-- a font file dropped on the window (only the first one, as raylib's C): .ttf at the current size, .fnt as it is
command xtDroppedFont
   local tPath, tNew
   put line 1 of xt3d_LoadDroppedFiles() into tPath
   if xt3d_IsFileExtension(tPath, ".ttf") then
      -- raylib's C asks for (int)fontSize = 0 pixels here (the size is 0.8 world units): an empty font. The TTF
      -- default size of raylib (FONT_TTF_DEFAULT_SIZE, 32) is used whenever the size is under 1
      if sFontSize < 1 then
         put xt3d_LoadFontEx(tPath, 32, "") into tNew
      else
         put xt3d_LoadFontEx(tPath, trunc(sFontSize), "") into tNew
      end if
   else if xt3d_IsFileExtension(tPath, ".fnt") then
      put xt3d_LoadFont(tPath) into tNew
   else
      exit xtDroppedFont
   end if
   if sOwnFont then xt3d_UnloadFont sFont
   put tNew into sFont
   put true into sOwnFont
   xtFontFields
   if xt3d_IsFileExtension(tPath, ".fnt") then put sBase into sFontSize   -- fontSize = font.baseSize, as raylib's C
end xtDroppedFont

-- a glyph's fields, asked once: value,offsetX,offsetY,advanceX,recX,recY,recW,recH
function xtGlyph pCode
   if sGlyph[pCode] is empty then put xt3d_FontGlyph(sFont, xt3d_GetGlyphIndex(sFont, pCode)) into sGlyph[pCode]
   return sGlyph[pCode]
end xtGlyph

function xtAdvance pCode, pScale
   local g
   put xtGlyph(pCode) into g
   if item 4 of g = 0 then return item 7 of g * pScale
   return item 4 of g * pScale
end xtAdvance

-- GenerateRandomColor: a hue stepped by the golden ratio
function xtRandomColor pS, pV
   local h
   put xt3d_GetRandomValue(0, 360) into h
   put (h + h * 0.618033988749895) mod 360 into h
   return xt3d_ColorFromHSV(h, pS, pV)
end xtRandomColor

-- DrawTextCodepoint3D: one glyph as a quad lying flat (y up), and its back face. raylib's C draws each glyph with
-- about fifteen rlgl calls; a bridge call costs a few microseconds in LiveCode (480 glyphs took 36 ms in the bench),
-- so here a string's quads are gathered as u,v,x,y,z numbers and drawn with one xt3d_rlTexturedVertexList call
-- (xtFlushQuads). The picture is the same.
on xtAddCodepoint3D pCode, pX, pY, pZ, pSize
   local g, tScale, tW, tH, tU0, tV0, tU1, tV1   -- names ignore case: tW and a texture "tw" would be one variable
   put xtGlyph(pCode) into g
   put pSize / sBase into tScale
   add (item 2 of g - sPad) * tScale to pX
   add (item 3 of g - sPad) * tScale to pZ
   put (item 7 of g + 2 * sPad) * tScale into tW
   put (item 8 of g + 2 * sPad) * tScale into tH
   put (item 5 of g - sPad) / sTexW into tU0
   put (item 6 of g - sPad) / sTexH into tV0
   put (item 5 of g + item 7 of g + sPad) / sTexW into tU1
   put (item 6 of g + item 8 of g + sPad) / sTexH into tV1
   if sShowLetterBox then put pX + tW / 2 & "," & pY & "," & pZ + tH / 2 & "," & tW & ",0.25," & tH & return after sBoxes
   -- front (normal up): top left, bottom left, bottom right, top right
   put tU0 & "," & tV0 & "," & pX & "," & pY & "," & pZ & "," & \
         tU0 & "," & tV1 & "," & pX & "," & pY & "," & pZ + tH & "," & \
         tU1 & "," & tV1 & "," & pX + tW & "," & pY & "," & pZ + tH & "," & \
         tU1 & "," & tV0 & "," & pX + tW & "," & pY & "," & pZ & "," after sFront
   -- back (normal down), the other way round
   put tU0 & "," & tV0 & "," & pX & "," & pY & "," & pZ & "," & \
         tU1 & "," & tV0 & "," & pX + tW & "," & pY & "," & pZ & "," & \
         tU1 & "," & tV1 & "," & pX + tW & "," & pY & "," & pZ + tH & "," & \
         tU0 & "," & tV1 & "," & pX & "," & pY & "," & pZ + tH & "," after sBack
   add 1 to sQuadCount
end xtAddCodepoint3D

on xtFlushQuads pBack, pTint
   local b
   if sQuadCount > 0 then
      if pBack then get xt3d_rlCheckRenderBatchLimit(8 * sQuadCount) else get xt3d_rlCheckRenderBatchLimit(4 * sQuadCount)
      xt3d_rlSetTexture sFontTex
      xt3d_rlBegin kQuads
      xt3d_rlColor4ub item 1 of pTint, item 2 of pTint, item 3 of pTint, item 4 of pTint
      xt3d_rlNormal3f 0, 1, 0   -- pointing up
      xt3d_rlTexturedVertexList sFront
      if pBack then
         xt3d_rlNormal3f 0, -1, 0   -- pointing down
         xt3d_rlTexturedVertexList sBack
      end if
      xt3d_rlEnd
      xt3d_rlSetTexture 0
   end if
   repeat for each line b in sBoxes   -- the letter boxes (F1), after the quads: lines cannot go inside rlBegin quads
      xt3d_DrawCubeWiresV item 1 of b, item 2 of b, item 3 of b, item 4 of b, item 5 of b, item 6 of b, 135,60,190,255   -- VIOLET
   end repeat
   put empty into sFront
   put empty into sBack
   put empty into sBoxes
   put 0 into sQuadCount
end xtFlushQuads

-- DrawText3D (ASCII text: one char, one codepoint)
on xtDrawText3D pText, pX, pY, pZ, pSize, pSpacing, pLineSpacing, pBack, pTint
   local tOffX, tOffY, tScale, c, cp
   put 0 into tOffX
   put 0 into tOffY
   put pSize / sBase into tScale
   repeat for each char c in pText
      put charToNum(c) into cp
      if cp is 10 or cp is 13 then
         add pSize + pLineSpacing to tOffY
         put 0 into tOffX
      else
         if cp is not 32 and cp is not 9 then xtAddCodepoint3D cp, pX + tOffX, pY, pZ + tOffY, pSize
         add xtAdvance(cp, tScale) + pSpacing to tOffX
      end if
   end repeat
   xtFlushQuads pBack, pTint
end xtDrawText3D

-- DrawTextWave3D: "~~" switches the wave on and off (a single ~ is skipped, as in the C)
on xtDrawTextWave3D pText, pX, pY, pZ, pSize, pSpacing, pLineSpacing, pBack, pTime, pTint
   local tOffX, tOffY, tScale, tWave, i, k, tLen, cp, wx, wy, wz
   put 0 into tOffX
   put 0 into tOffY
   put pSize / sBase into tScale
   put false into tWave
   put the number of chars of pText into tLen
   put 1 into i
   put 0 into k
   repeat while i <= tLen
      put charToNum(char i of pText) into cp
      if cp is 10 or cp is 13 then
         add pSize + pLineSpacing to tOffY
         put 0 into tOffX
         put -1 into k   -- the C sets k = 0 before its ++k
      else if cp is 126 then   -- ~
         if char i + 1 of pText is "~" then
            add 1 to i
            put not tWave into tWave
         end if
      else
         if cp is not 32 and cp is not 9 then
            put pX into wx
            put pY into wy
            put pZ into wz
            if tWave then   -- waveSpeed 3,3,0.5, waveOffset 0.35 each, waveRange 0.45 each
               add sin(pTime * 3 - k * 0.35) * 0.45 to wx
               add sin(pTime * 3 - k * 0.35) * 0.45 to wy
               add sin(pTime * 0.5 - k * 0.35) * 0.45 to wz
            end if
            xtAddCodepoint3D cp, wx + tOffX, wy, wz + tOffY, pSize
         end if
         add xtAdvance(cp, tScale) + pSpacing to tOffX
      end if
      add 1 to i
      add 1 to k
   end repeat
   xtFlushQuads pBack, pTint
end xtDrawTextWave3D

-- MeasureTextWave3D -> width,0.25,height
function xtMeasureTextWave3D pText, pSize, pSpacing, pLineSpacing
   local tScale, tMaxLen, tCount, tMaxW, tW, tH, i, tLen, cp, g
   put pSize / sBase into tScale
   put 0 into tMaxLen
   put 0 into tCount
   put 0 into tMaxW
   put 0 into tW
   put tScale into tH
   put the number of chars of pText into tLen
   put 1 into i
   repeat while i <= tLen
      put charToNum(char i of pText) into cp
      if cp is not 10 and cp is not 13 then
         if cp is 126 and char i + 1 of pText is "~" then
            add 1 to i
         else
            add 1 to tCount
            put xtGlyph(cp) into g
            if item 4 of g is not 0 then add item 4 of g * tScale to tW else add (item 7 of g + item 2 of g) * tScale to tW
         end if
      else
         if tMaxW < tW then put tW into tMaxW
         put 0 into tCount
         put 0 into tW
         add pSize + pLineSpacing to tH
      end if
      if tMaxLen < tCount then put tCount into tMaxLen
      add 1 to i
   end repeat
   if tMaxW < tW then put tW into tMaxW
   return tMaxW + (tMaxLen - 1) * pSpacing & ",0.25," & tH
end xtMeasureTextWave3D

on xtExUpdate
   local tRay, tHit, i, c, ch
   xt3d_UpdateCamera sCamera, sMode
   if xt3d_IsFileDropped() then xtDroppedFont
   if xt3d_IsKeyPressed(290) then put not sShowLetterBox into sShowLetterBox   -- KEY_F1
   if xt3d_IsKeyPressed(291) then put not sShowTextBox into sShowTextBox   -- KEY_F2
   if xt3d_IsKeyPressed(292) then   -- KEY_F3: orbit or free camera
      put not sSpin into sSpin
      if sSpin then
         xt3d_CameraSet sCamera, -10, 15, -10, 0, 0, 0, 0, 1, 0, 45, 0
         put 2 into sMode   -- CAMERA_ORBITAL
         --xt3d_EnableCursor   -- (owner: the mouse stays free)
      else
         xt3d_CameraSet sCamera, 10, 10, -10, 0, 0, 0, 0, 1, 0, 45, 0
         put 1 into sMode   -- CAMERA_FREE
         --xt3d_DisableCursor   -- (owner: no mouse lock for mouse look)
      end if
   end if
   if xt3d_IsMouseButtonPressed(0) then   -- MOUSE_BUTTON_LEFT: did the click hit the cube?
      put xt3d_GetMousePosition() into tRay
      put xt3d_GetScreenToWorldRay(item 1 of tRay, item 2 of tRay, sCamera) into tRay
      put xt3d_GetRayCollisionBox(item 1 of tRay, item 2 of tRay, item 3 of tRay, item 4 of tRay, item 5 of tRay, item 6 of tRay, \
            -1, 0, -1, 1, 2, 1) into tHit
      if item 1 of tHit is 1 or item 1 of tHit is true then
         put xtRandomColor(0.5, 0.78) into sLight
         put xtRandomColor(0.4, 0.58) into sDark
      end if
   end if
   if xt3d_IsKeyPressed(268) then   -- KEY_HOME
      if sLayers > 1 then
         subtract 1 from sLayers
      end if
   else if xt3d_IsKeyPressed(269) then   -- KEY_END
      if sLayers < kMaxLayers then
         add 1 to sLayers
      end if
   end if
   if xt3d_IsKeyPressed(263) then   -- KEY_LEFT
      subtract 0.5 from sFontSize
   else if xt3d_IsKeyPressed(262) then   -- KEY_RIGHT
      add 0.5 to sFontSize
   else if xt3d_IsKeyPressed(265) then   -- KEY_UP
      subtract 0.1 from sFontSpacing
   else if xt3d_IsKeyPressed(264) then   -- KEY_DOWN
      add 0.1 to sFontSpacing
   else if xt3d_IsKeyPressed(266) then   -- KEY_PAGE_UP
      subtract 0.1 from sLineSpacing
   else if xt3d_IsKeyPressed(267) then   -- KEY_PAGE_DOWN
      add 0.1 to sLineSpacing
   else if xt3d_IsKeyDown(260) then   -- KEY_INSERT
      subtract 0.001 from sLayerDist
   else if xt3d_IsKeyDown(261) then   -- KEY_DELETE
      add 0.001 to sLayerDist
   else if xt3d_IsKeyPressed(258) then   -- KEY_TAB
      put not sMulti into sMulti
      if sMulti then
         repeat with i = 1 to kMaxLayers
            put xtRandomColor(0.5, 0.8) into c
            put xt3d_GetRandomValue(0, 255) into item 4 of c
            put c into sMultiColors[i]
         end repeat
      end if
   end if
   -- typing: one character a frame, as the C reads it; the text holds 63 at most
   put xt3d_GetCharPressed() into ch
   if xt3d_IsKeyPressed(259) then   -- KEY_BACKSPACE
      if sText is not empty then
         delete char -1 of sText
      end if
   else if xt3d_IsKeyPressed(257) then   -- KEY_ENTER
      if the number of chars of sText < 63 then
         put return after sText
      end if
   else if ch > 31 and ch < 127 and the number of chars of sText < 63 then
      put numToChar(ch) after sText
   end if
   add xt3d_GetFrameTime() to sTime
end xtExUpdate

on xtExDraw
   local tBox, i, c, tOpt, m, tPX, tPZ, tSlb, tTmp
   put xtMeasureTextWave3D(sText, sFontSize, sFontSpacing, sLineSpacing) into tBox
   put 0 into sQuads
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xt3d_DrawCubeV 0, 1, 0, 2, 2, 2, item 1 of sDark, item 2 of sDark, item 3 of sDark, item 4 of sDark
   xt3d_DrawCubeWires 0, 1, 0, 2.1, 2.1, 2.1, item 1 of sLight, item 2 of sLight, item 3 of sLight, item 4 of sLight
   xt3d_DrawGrid 10, 2
   xt3d_BeginShaderMode sShader
   -- the typed text, standing up in front of the cube
   xt3d_rlPushMatrix
   xt3d_rlRotatef 90, 1, 0, 0
   xt3d_rlRotatef 90, 0, 0, -1
   repeat with i = 0 to sLayers - 1
      if sMulti then put sMultiColors[i + 1] into c else put sLight into c
      xtDrawTextWave3D sText, -item 1 of tBox / 2, sLayerDist * i, -4.5, sFontSize, sFontSpacing, sLineSpacing, true, sTime, c
   end repeat
   if sShowTextBox then
      xt3d_DrawCubeWiresV 0, 0, -4.5 + item 3 of tBox / 2, item 1 of tBox, item 2 of tBox, item 3 of tBox, \
            item 1 of sDark, item 2 of sDark, item 3 of sDark, item 4 of sDark
   end if
   xt3d_rlPopMatrix
   -- the settings, lying on the floor behind the cube
   put sShowLetterBox into tSlb
   put false into sShowLetterBox
   xt3d_rlPushMatrix
   xt3d_rlRotatef 180, 0, 1, 0
   put 2 into tPZ
   repeat with i = 1 to 6
      switch i
         case 1
            put format("< SIZE: %2.1f >", sFontSize) into tOpt
            put "0,121,241,255" into c   -- BLUE
            break
         case 2
            put format("< SPACING: %2.1f >", sFontSpacing) into tOpt
            break
         case 3
            put format("< LINE: %2.1f >", sLineSpacing) into tOpt
            break
         case 4
            if tSlb then put "< LBOX:  ON >" into tOpt else put "< LBOX: OFF >" into tOpt
            put "230,41,55,255" into c   -- RED
            break
         case 5
            if sShowTextBox then put "< TBOX:  ON >" into tOpt else put "< TBOX: OFF >" into tOpt
            break
         case 6
            put format("< LAYER DISTANCE: %.3f >", sLayerDist) into tOpt
            put "112,31,126,255" into c   -- DARKPURPLE
            break
      end switch
      add the number of chars of tOpt to sQuads
      put xt3d_MeasureTextEx(sFont, tOpt, 0.8, 0.1) into m
      xtDrawText3D tOpt, -item 1 of m / 2, 0.01, tPZ, 0.8, 0.1, 0, false, c
      add 0.5 + item 2 of m to tPZ
   end repeat
   xt3d_rlPopMatrix
   -- the help, lying on the floor in front
   put "All the text displayed here is in 3D" into tOpt
   add 36 to sQuads
   put xt3d_MeasureTextEx(sFont, tOpt, 1, 0.05) into m
   put 2 into tPZ
   xtDrawText3D tOpt, -item 1 of m / 2, 0.01, tPZ, 1, 0.05, 0, false, "0,82,172,255"   -- DARKBLUE
   add 1.5 + item 2 of m to tPZ
   repeat for each line tOpt in "press [Left]/[Right] to change the font size" & return & \
         "press [Up]/[Down] to change the font spacing" & return & "press [PgUp]/[PgDown] to change the line spacing" & return & \
         "press [F1] to toggle the letter boundary" & return & "press [F2] to toggle the text boundary"
      add the number of chars of tOpt to sQuads
      put xt3d_MeasureTextEx(sFont, tOpt, 0.6, 0.05) into m
      xtDrawText3D tOpt, -item 1 of m / 2, 0.01, tPZ, 0.6, 0.05, 0, false, "0,82,172,255"
      add 0.5 + item 2 of m to tPZ
   end repeat
   put tSlb into sShowLetterBox
   xt3d_EndShaderMode
   xt3d_EndMode3D

   xt3d_DrawText "Drag & drop a font file to change the font!" & return & "Type something, see what happens!" & return & return & \
         "Press [F3] to toggle the camera", 10, 35, 10, 0,0,0,255   -- BLACK
   add the number of chars of sText * 2 * sLayers to sQuads
   if sSpin then put "ORBITAL" into tTmp else put "FREE" into tTmp
   put format("%2d layer(s) | %s camera | %4d quads (%4d verts)", sLayers, tTmp, sQuads, sQuads * 4) into tTmp
   xt3d_DrawText tTmp, 800 - 20 - xt3d_MeasureText(tTmp, 10), 10, 10, 0,117,44,255   -- DARKGREEN
   put 25 into i
   repeat for each line tTmp in "[Home]/[End] to add/remove 3D text layers" & return & \
         "[Insert]/[Delete] to increase/decrease distance between layers" & return & \
         "click the [CUBE] for a random color" & return & "[Tab] to toggle multicolor mode"
      xt3d_DrawText tTmp, 800 - 20 - xt3d_MeasureText(tTmp, 10), i, 10, 80,80,80,255   -- DARKGRAY
      add 15 to i
   end repeat
   xt3d_DrawFPS 10, 10
end xtExDraw

on xtExFree
   if sShader > 0 then xt3d_UnloadShader sShader
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sShader
   put 0 into sCamera
   if sOwnFont then xt3d_UnloadFont sFont   -- a dropped font; the default font belongs to raylib
   put 0 into sFont
   put false into sOwnFont
   put empty into sGlyph
end xtExFree

-------------------------------------------------------------------------- its files

-- a file of this example, as a path raylib can open: first resources/ beside it (the shader files, zlib like
-- raylib), else raylib's own examples folder in LIB_BIN (its pictures and models: some are CC-BY-NC or of unknown
-- licence, so they are not copied into this public repository). On Windows, when the file sits on \\wsl$\...
-- (or any \\server path), it is copied once into LiveCode's temporary folder first: LiveCode reads such paths,
-- the raylib DLL may not.
function xtExResource pRel
   local tFolder, tPath, tLocal, tCat
   put the effective filename of me into tFolder
   set the itemDelimiter to "/"
   delete item -1 of tFolder
   put item -1 of tFolder into tCat   -- core, shapes, shaders...
   put tFolder & "/resources/" & pRel into tPath
   if there is not a file tPath then
      -- a downloaded copy: raylib's own "examples" folder put in examples_xt/raylib_examples (see examples_xt/README)
      put item 1 to -2 of tFolder & "/raylib_examples/" & tCat & "/resources/" & pRel into tPath
   end if
   if there is not a file tPath then
      -- examples_xt/<category> -> xt3D_Raylib_Livecode_Bridge -> projects/LIB_BIN/raylib/6.5-dev-master/examples
      put item 1 to -4 of tFolder & "/LIB_BIN/raylib/6.5-dev-master/examples/" & tCat & "/resources/" & pRel into tPath
   end if
   if the platform is not "Win32" or not (tPath begins with "//") then return tPath
   put specialFolderPath("temporary") & "/xt3d_examples/" & pRel into tLocal
   if there is not a file tLocal then
      xtExMakeFolders item 1 to -2 of tLocal
      put url ("binfile:" & tPath) into url ("binfile:" & tLocal)
   end if
   return tLocal
end xtExResource

command xtExMakeFolders pFolder
   local i, tSoFar
   set the itemDelimiter to "/"
   repeat with i = 1 to the number of items of pFolder
      put item 1 to i of pFolder into tSoFar
      if tSoFar is not empty and tSoFar is not "C:" and there is not a folder tSoFar then create folder tSoFar
   end repeat
end xtExMakeFolders
