script "text_unicode_ranges"
-- ===========================================================================================
-- text_unicode_ranges: our xTalk version of the raylib example "text_unicode_ranges" (text/text_unicode_ranges.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: one TTF font (Noto Sans TC) loaded again with more and more Unicode ranges (xt3d_LoadFontEx with a codepoint list): Latin, then Greek, Cyrillic, then Chinese, Japanese and Korean; the lines in those scripts appear as their glyphs arrive, and the atlas grows on the right.
-- Keys: 1 2 3 4 add more ranges; 0 goes back to plain ASCII.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py text_unicode_ranges
--
-- Original example: raylib [text] example "text_unicode_ranges"
--   Copyright (c) 2025 Vadim Gunko (@GuvaCode) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib text unicode ranges - Esc in the raylib window ends it"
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

constant kFile = "NotoSansTC-Regular.ttf"

local sFont, sFontTex, sRange, sPrevRange, sLines

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [text] example - unicode ranges (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_LoadFont(xtExResource(kFile)) into sFont   -- the default range: ASCII 32-126
   put xt3d_FontGetTexture(sFont) into sFontTex   -- borrowed: freed with the font
   xt3d_SetTextureFilter sFontTex, 1   -- TEXTURE_FILTER_BILINEAR
   put 0 into sRange
   put 0 into sPrevRange
   -- the lines as codepoint numbers (this file stays plain ASCII), sent to raylib as UTF-8
   put textEncode("> English: Hello World!", "UTF-8") into sLines[1]
   put xtU("62,32,69,115,112,97,241,111,108,58,32,72,111,108,97,32,109,117,110,100,111,33") into sLines[2]
   put xtU("62,32,917,955,955,951,957,953,954,940,58,32,915,949,953,940,32,963,959,965,32,954,972,963,956,949,33") into sLines[3]
   put xtU("62,32,1056,1091,1089,1089,1082,1080,1081,58,32,1055,1088,1080,1074,1077,1090,32,1084,1080,1088,33") into sLines[4]
   put xtU("62,32,20013,25991,58,32,20320,22909,19990,30028,33") into sLines[5]
   put xtU("62,32,26085,26412,35486,58,32,12371,12435,12395,12385,12399,19990,30028,33") into sLines[6]
end xtExSetup

function xtU pCodes
   local tText, n
   repeat for each item n in pCodes
      put numToCodepoint(n) after tText
   end repeat
   return textEncode(tText, "UTF-8")
end xtU

-- raylib's AddCodepointRange reloads the font once per range with the codepoints so far plus the new range;
-- here the whole list is made first and loaded once: the same codepoints in the same order, so the same font
command xtAddRange @pCodes, pStart, pStop
   local i
   repeat with i = pStart to pStop
      put "," & i after pCodes
   end repeat
end xtAddRange

on xtReloadFont
   local tCodes, i
   repeat with i = 32 to 126   -- what LoadFont gave: ASCII
      put "," & i after tCodes
   end repeat
   if sRange >= 4 then   -- CJK, Hiragana, Katakana, full width, Hangul
      xtAddRange tCodes, 19968, 40959   -- 0x4e00-0x9fff
      xtAddRange tCodes, 13312, 19903   -- 0x3400-0x4dbf
      xtAddRange tCodes, 12288, 12351   -- 0x3000-0x303f
      xtAddRange tCodes, 12352, 12447   -- 0x3040-0x309f
      xtAddRange tCodes, 12448, 12543   -- 0x30a0-0x30ff
      xtAddRange tCodes, 12784, 12799   -- 0x31f0-0x31ff
      xtAddRange tCodes, 65280, 65519   -- 0xff00-0xffef
      xtAddRange tCodes, 44032, 55215   -- 0xac00-0xd7af
      xtAddRange tCodes, 4352, 4607   -- 0x1100-0x11ff
   end if
   if sRange >= 3 then   -- Cyrillic
      xtAddRange tCodes, 1024, 1279   -- 0x400-0x4ff
      xtAddRange tCodes, 1280, 1327   -- 0x500-0x52f
      xtAddRange tCodes, 11744, 11775   -- 0x2de0-0x2dff
      xtAddRange tCodes, 42560, 42655   -- 0xa640-0xa69f
   end if
   if sRange >= 2 then   -- Greek
      xtAddRange tCodes, 880, 1023   -- 0x370-0x3ff
      xtAddRange tCodes, 7936, 8191   -- 0x1f00-0x1fff
   end if
   if sRange >= 1 then   -- Latin-1 supplement and Latin Extended
      xtAddRange tCodes, 192, 383   -- 0xc0-0x17f
      xtAddRange tCodes, 384, 591   -- 0x180-0x24f
   end if
   delete char 1 of tCodes
   xt3d_UnloadFont sFont
   if sRange is 0 then
      put xt3d_LoadFont(xtExResource(kFile)) into sFont
   else
      put xt3d_LoadFontEx(xtExResource(kFile), 32, tCodes) into sFont
   end if
   put xt3d_FontGetTexture(sFont) into sFontTex
   xt3d_SetTextureFilter sFontTex, 1   -- TEXTURE_FILTER_BILINEAR
end xtReloadFont

on xtExUpdate
   local n
   if sRange is not sPrevRange then
      xtReloadFont
      put sRange into sPrevRange
   end if
   repeat with n = 0 to 4   -- KEY_ZERO .. KEY_FOUR
      if xt3d_IsKeyPressed(48 + n) then put n into sRange
   end repeat
end xtExUpdate

on xtExDraw
   local i, tInfo, tScale, tW, tH
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawText "ADD CODEPOINTS: [1][2][3][4]", 20, 20, 20, 190,33,55,255   -- MAROON
   repeat with i = 1 to 6
      if i = 4 then
         xt3d_DrawTextEx sFont, sLines[i], 50, 20 + 50 * i, 32, 0, 80,80,80,255   -- DARKGRAY, spacing 0 (Russian)
      else
         xt3d_DrawTextEx sFont, sLines[i], 50, 20 + 50 * i, 32, 1, 80,80,80,255
      end if
   end repeat
   put xt3d_TextureInfo(sFontTex) into tInfo   -- id,width,height,...
   put 380 / max(1, item 2 of tInfo) into tScale   -- 0 when the font is not there
   put item 2 of tInfo * tScale into tW
   put item 3 of tInfo * tScale into tH
   xt3d_DrawRectangleRec 400, 16, tW, tH, 0,0,0,255   -- BLACK
   xt3d_DrawTexturePro sFontTex, 0, 0, item 2 of tInfo, item 3 of tInfo, 400, 16, tW, tH, 0, 0, 0, 255,255,255,255
   xt3d_DrawRectangleLines 400, 16, 380, 380, 230,41,55,255   -- RED
   xt3d_DrawText format("ATLAS SIZE: %dx%d px (x%02.2f)", item 2 of tInfo, item 3 of tInfo, tScale), 20, 380, 20, 0,121,241,255   -- BLUE
   xt3d_DrawText "CODEPOINTS GLYPHS LOADED: " & item 2 of xt3d_FontInfo(sFont), 20, 410, 20, 0,158,47,255   -- LIME
   xt3d_DrawText "Font: Noto Sans TC. License: SIL Open Font License 1.1", 800 - 300, 450 - 20, 10, 130,130,130,255   -- GRAY
   if sPrevRange is not sRange then
      xt3d_DrawRectangle 0, 0, 800, 450, 255,255,255,204   -- Fade(WHITE, 0.8)
      xt3d_DrawRectangle 0, 125, 800, 200, 130,130,130,255   -- GRAY
      xt3d_DrawText "GENERATING FONT ATLAS...", 120, 210, 40, 0,0,0,255   -- BLACK
   end if
end xtExDraw

on xtExFree
   if sFont > 0 then xt3d_UnloadFont sFont
   put 0 into sFont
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
