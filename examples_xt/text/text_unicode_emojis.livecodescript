script "text_unicode_emojis"
-- ===========================================================================================
-- text_unicode_emojis: our xTalk version of the raylib example "text_unicode_emojis" (text/text_unicode_emojis.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: 32 emojis from a symbol font (each one a Unicode character drawn with DrawTextEx, not a picture); click one and it says something in one of 13 languages, in a speech bubble whose text wraps inside it, glyph by glyph (xt3d_FontGlyph); Space shuffles.
-- Keys: click an emoji; Space for new ones.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py text_unicode_emojis
--
-- Original example: raylib [text] example "text_unicode_emojis"
--   Copyright (c) 2019-2025 Vlad Adrian (@demizdor) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib text unicode emojis - Esc in the raylib window ends it"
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

constant kPerWidth = 8

local sFontDefault, sFontAsian, sFontEmoji, sEmojiSize, sEmojiCodes, sMessages, sEmoji, sHovered, sSelected
local sHoveredPos, sSelectedPos, sGlyph, sRaylibFont

on xtExSetup
   local tLine, n
   xt3d_SetConfigFlags 32 + 64   -- FLAG_MSAA_4X_HINT | FLAG_VSYNC_HINT
   xt3d_InitWindow 800, 450, "raylib [text] example - unicode emojis (xTalk)"
   xt3d_ClearWindowState 128
   -- each .fnt names its picture and raylib looks beside the .fnt: fetch the pictures first, so that copies made on
   -- Windows (xtExResource copies \\wsl$ files to the temporary folder) have them beside them too
   get xtExResource("dejavu.png")
   get xtExResource("noto_cjk.png")
   get xtExResource("symbola.png")
   put xt3d_LoadFont(xtExResource("dejavu.fnt")) into sFontDefault
   put xt3d_LoadFont(xtExResource("noto_cjk.fnt")) into sFontAsian
   put xt3d_LoadFont(xtExResource("symbola.fnt")) into sFontEmoji
   put item 1 of xt3d_FontInfo(sFontEmoji) into sEmojiSize
   put xt3d_GetFontDefault() into sRaylibFont   -- taken once (each call makes a new handle)
   -- raylib's 180 emoji codepoints and 47 messages, as codepoint numbers (this file stays plain ASCII)
   put "127744,128512,128514,129315,128515,128518,128521,128523,128526,128525,128536,128535,128537,128538,128578,129303,129321,129300,129320,128528" & "," & \
         "128529,128566,128580,128527,128547,128549,128558,129296,128559,128554,128555,128564,128524,128539,128541,129316,128530,128533,128579,129297" & "," & \
         "128562,128577,128534,128542,128543,128548,128546,128557,128550,128553,129327,128556,128560,128561,128563,129322,128565,128545,128544,129324" & "," & \
         "128567,129298,129301,129314,129326,129319,128519,129312,129323,129325,129488,129299,128520,128127,128121,128122,128128,128123,128125,128126" & "," & \
         "129302,128169,128570,128568,128569,128571,128573,128576,128575,127806,127807,127808,127811,127815,127827,129373,127813,129381,129361,127814" & "," & \
         "129364,129365,127805,127798,129362,129382,127812,129372,127792,127838,129360,129366,129384,129374,129472,127830,127831,129385,129363,127828" & "," & \
         "127839,127829,127789,129386,127790,127791,129369,129370,127859,129368,127858,129379,129367,127871,129387,127857,127832,127837,127840,127842" & "," & \
         "127845,127841,129375,129377,127846,127850,127874,127856,129383,127851,127855,127868,129371,127861,127862,127870,127863,127867,129346,129347" & "," & \
         "129380,129378,128065,128069,128068,128139,128152,128147,128151,128153,128155,129505,128156,128420,128157,128159,128140,128164,128162,128163" into sEmojiCodes
   put 0 into n
   repeat for each line tLine in xtMessageData()
      set the itemDelimiter to "|"   -- a line: language|codepoints
      put item 1 of tLine into sMessages[n]["language"]
      put xtU(item 2 of tLine) into sMessages[n]["text"]
      set the itemDelimiter to comma
      add 1 to n
   end repeat
   put "0,0" into sHoveredPos
   put "0,0" into sSelectedPos
   xtRandomizeEmoji
end xtExSetup

function xtMessageData
   local tOut
   put "German|70,97,108,115,99,104,101,115,32,220,98,101,110,32,118,111,110,32,88,121,108,111,112,104,111,110,109,117,115,105,107,32,113,117,228,108,116,32,106,101,100,101,110,32,103,114,246,223,101,114,101,110,32,90,119,101,114,103" & return after tOut
   put "German|66,101,105,223,32,110,105,99,104,116,32,105,110,32,100,105,101,32,72,97,110,100,44,32,100,105,101,32,100,105,99,104,32,102,252,116,116,101,114,116,46" & return after tOut
   put "German|65,117,223,101,114,111,114,100,101,110,116,108,105,99,104,101,32,220,98,101,108,32,101,114,102,111,114,100,101,114,110,32,97,117,223,101,114,111,114,100,101,110,116,108,105,99,104,101,32,77,105,116,116,101,108,46" & return after tOut
   put "Armenian|1343,1408,1398,1377,1396,32,1377,1402,1377,1391,1387,32,1400,1410,1407,1381,1388,32,1415,32,1387,1398,1390,1387,32,1377,1398,1392,1377,1398,1379,1387,1405,1407,32,1401,1384,1398,1381,1408" & return after tOut
   put "Armenian|1333,1408,1378,32,1400,1408,32,1391,1377,1409,1387,1398,1384,32,1381,1391,1377,1410,32,1377,1398,1407,1377,1404,44,32,1390,1377,1404,1381,1408,1384,32,1377,1405,1377,1409,1387,1398,46,46,46,32,171,1343,1400,1407,1384,32,1396,1381,1408,1400,1398,1409,1387,1409,32,1383,58,187" & return after tOut
   put "Armenian|1331,1377,1404,1384,1373,32,1379,1377,1408,1398,1377,1398,44,32,1393,1387,1410,1398,1384,1373,32,1393,1396,1404,1377,1398" & return after tOut
   put "Polish|74,101,380,117,32,107,108,261,116,119,44,32,115,112,322,243,100,378,32,70,105,110,111,109,32,99,122,281,347,263,32,103,114,121,32,104,97,324,98,33" & return after tOut
   put "Polish|68,111,98,114,121,109,105,32,99,104,281,99,105,97,109,105,32,106,101,115,116,32,112,105,101,107,322,111,32,119,121,98,114,117,107,111,119,97,110,101,46" & return after tOut
   put "Romanian|206,539,105,32,109,117,108,539,117,109,101,115,99,32,99,259,32,97,105,32,97,108,101,115,32,114,97,121,108,105,98,46,10,536,105,32,115,112,101,114,32,115,259,32,97,105,32,111,32,122,105,32,98,117,110,259,33" & return after tOut
   put "Russian|1069,1093,44,32,1095,1091,1078,1072,1082,44,32,1086,1073,1097,1080,1081,32,1089,1098,1105,1084,32,1094,1077,1085,32,1096,1083,1103,1087,32,40,1102,1092,1090,1100,41,32,1074,1076,1088,1099,1079,1075,33" & return after tOut
   put "Russian|1071,32,1083,1102,1073,1083,1102,32,114,97,121,108,105,98,33" & return after tOut
   put "Russian|1052,1086,1083,1095,1080,44,32,1089,1082,1088,1099,1074,1072,1081,1089,1103,32,1080,32,1090,1072,1080,10,1048,32,1095,1091,1074,1089,1090,1074,1072,32,1080,32,1084,1077,1095,1090,1099,32,1089,1074,1086,1080,32,8211,10,1055,1091,1089,1082,1072,1081,32,1074,32,1076,1091,1096,1077,1074,1085,1086,1081,32,1075,1083,1091,1073,1080,1085,1077,10,1048,32,1074,1089,1093,1086,1076,1103,1090,32,1080,32,1079,1072,1081,1076,1091,1090,32,1086,1085,1077,10,1050,1072,1082,32,1079,1074,1077,1079,1076,1099,32,1103,1089,1085,1099,1077,32,1074,32,1085,1086,1095,1080,45,10,1051,1102,1073,1091,1081,1089,1103,32,1080,1084,1080,32,8211,32,1080,32,1084,1086,1083,1095,1080,46" & return after tOut
   put "French|86,111,105,120,32,97,109,98,105,103,117,235,32,100,8217,117,110,32,99,339,117,114,32,113,117,105,32,97,117,32,122,233,112,104,121,114,32,112,114,233,102,232,114,101,32,108,101,115,32,106,97,116,116,101,115,32,100,101,32,107,105,119,105" & return after tOut
   put "Spanish|66,101,110,106,97,109,237,110,32,112,105,100,105,243,32,117,110,97,32,98,101,98,105,100,97,32,100,101,32,107,105,119,105,32,121,32,102,114,101,115,97,59,32,78,111,233,44,32,115,105,110,32,118,101,114,103,252,101,110,122,97,44,32,108,97,32,109,225,115,32,101,120,113,117,105,115,105,116,97,32,99,104,97,109,112,97,241,97,32,100,101,108,32,109,101,110,250,46" & return after tOut
   put "Greek|932,945,967,943,963,964,951,32,945,955,974,960,951,958,32,946,945,966,942,962,32,968,951,956,941,957,951,32,947,951,44,32,948,961,945,963,954,949,955,943,950,949,953,32,965,960,941,961,32,957,969,952,961,959,973,32,954,965,957,972,962" & return after tOut
   put "Greek|919,32,954,945,955,973,964,949,961,951,32,940,956,965,957,945,32,949,943,957,945,953,32,951,32,949,960,943,952,949,963,951,46" & return after tOut
   put "Greek|935,961,972,957,953,945,32,954,945,953,32,950,945,956,940,957,953,945,33" & return after tOut
   put "Greek|928,974,962,32,964,945,32,960,945,962,32,963,942,956,949,961,945,59" & return after tOut
   put "Chinese|25105,33021,21534,19979,29627,29827,32780,19981,20260,36523,20307,12290" & return after tOut
   put "Chinese|20320,21507,20102,21527,65311" & return after tOut
   put "Chinese|19981,20316,19981,27515,12290" & return after tOut
   put "Chinese|26368,36817,22909,21527,65311" & return after tOut
   put "Chinese|22622,32705,22833,39532,65292,28937,30693,38750,31119,12290" & return after tOut
   put "Chinese|21315,20891,26131,24471,44,32,19968,23558,38590,27714" & return after tOut
   put "Chinese|19975,20107,24320,22836,38590,12290" & return after tOut
   put "Chinese|39118,26080,24120,39034,65292,20853,26080,24120,32988,12290" & return after tOut
   put "Chinese|27963,21040,32769,65292,23398,21040,32769,12290" & return after tOut
   put "Chinese|19968,35328,26082,20986,65292,39543,39532,38590,36861,12290" & return after tOut
   put "Chinese|36335,36965,30693,39532,21147,65292,26085,20037,35265,20154,24515" & return after tOut
   put "Chinese|26377,29702,36208,36941,22825,19979,65292,26080,29702,23544,27493,38590,34892,12290" & return after tOut
   put "Japanese|29503,12418,26408,12363,12425,33853,12385,12427" & return after tOut
   put "Japanese|20096,12398,30002,12424,12426,24180,12398,21151" & return after tOut
   put "Japanese|12358,12425,12420,12414,12375,32,32,24605,12402,20999,12427,26178,32,32,29483,12398,24651" & return after tOut
   put "Japanese|34382,31348,12395,20837,12425,12378,12435,12400,34382,23376,12434,24471,12378,12290" & return after tOut
   put "Japanese|20108,20814,12434,36861,12358,32773,12399,19968,20814,12434,12418,24471,12378,12290" & return after tOut
   put "Japanese|39340,40575,12399,27515,12394,12394,12365,12419,27835,12425,12394,12356,12290" & return after tOut
   put "Japanese|26543,37326,36335,12395,12288,24433,12363,12373,12394,12426,12390,12288,12431,12363,12428,12369,12426" & return after tOut
   put "Japanese|32368,12426,36820,12375,40614,12398,30045,32299,12405,32993,34678,21705" & return after tOut
   put "Korean|50500,46301,54620,32,48148,45796,32,50948,50640,32,44040,47588,44592,32,46160,50631,32,45216,50500,32,46024,45796,46,10,45320,54988,45320,54988,32,49884,47484,32,50420,45796,46,32,47784,47476,45716,32,45208,46972,32,44544,51088,45796,46,10,45328,46384,46976,32,54616,45720,32,48373,54032,50640,32,45208,46020,32,44057,51060,32,49884,47484,32,50420,45796,46" & return after tOut
   put "Korean|51228,32,45576,50640,32,50504,44221,51060,45796" & return after tOut
   put "Korean|45033,32,47673,44256,32,50508,32,47673,45716,45796" & return after tOut
   put "Korean|47196,47560,45716,32,54616,47336,50500,52840,50640,32,51060,47336,50612,51652,32,44163,51060,32,50500,45768,45796" & return after tOut
   put "Korean|44256,49373,32,45149,50640,32,45209,51060,32,50728,45796" & return after tOut
   put "Korean|44060,52380,50640,49436,32,50857,32,45212,45796" & return after tOut
   put "Korean|50504,45397,54616,49464,50836,63" & return after tOut
   put "Korean|47564,45208,49436,32,48152,44049,49845,45768,45796" & return after tOut
   put "Korean|54620,44397,47568,32,54616,49892,32,51460,32,50500,49464,50836,63" & return after tOut
   return tOut
end xtMessageData

-- codepoint numbers -> UTF-8 text for raylib
function xtU pCodes
   local tText, n
   repeat for each item n in pCodes
      put numToCodepoint(n) after tText
   end repeat
   return textEncode(tText, "UTF-8")
end xtU

on xtRandomizeEmoji
   local tStart, i, c
   put -1 into sHovered
   put -1 into sSelected
   put xt3d_GetRandomValue(45, 360) into tStart
   repeat with i = 0 to 31
      put xt3d_GetRandomValue(0, 179) into sEmoji[i]["index"]
      put xt3d_ColorFromHSV((tStart * (i + 1)) mod 360, 0.6, 0.85) into c
      put item 1 to 3 of c & "," & trunc(255 * 0.8) into sEmoji[i]["color"]   -- Fade(..., 0.8)
      put xt3d_GetRandomValue(0, 46) into sEmoji[i]["message"]
   end repeat
end xtRandomizeEmoji

-- glyph fields of a font's character, asked once: value,offsetX,offsetY,advanceX,recX,recY,recW,recH
function xtGlyph pFont, pCode
   if sGlyph[pFont][pCode] is empty then put xt3d_FontGlyph(pFont, xt3d_GetGlyphIndex(pFont, pCode)) into sGlyph[pFont][pCode]
   return sGlyph[pFont][pCode]
end xtGlyph

-- raylib's DrawTextBoxed with word wrap, over the text's codepoints (raylib counts bytes; one step a codepoint
-- here measures and breaks the same lines)
on xtDrawTextBoxed pFont, pText, pX, pY, pW, pH, pSize, pSpacing, pR, pG, pB, pA
   local tCodes, tLen, tBase, tScale, tState, tStart, tEnd, i, cp, g, tGlyphW, tOffX, tOffY, tLineH, c
   put 0 into tLen
   repeat for each item c in xt3d_LoadCodepoints(pText)
      put c into tCodes[tLen]
      add 1 to tLen
   end repeat
   put item 1 of xt3d_FontInfo(pFont) into tBase
   put pSize / tBase into tScale
   put (tBase + tBase / 2) * tScale into tLineH
   put 0 into tState
   put -1 into tStart
   put -1 into tEnd
   put 0 into tOffX
   put 0 into tOffY
   put 0 into i
   repeat while i < tLen
      put tCodes[i] into cp
      put 0 into tGlyphW
      if cp is not 10 then
         put xtGlyph(pFont, cp) into g
         if item 4 of g = 0 then put item 7 of g * tScale into tGlyphW else put item 4 of g * tScale into tGlyphW
         if i + 1 < tLen then add pSpacing to tGlyphW
      end if
      if tState is 0 then
         if cp is 32 or cp is 9 or cp is 10 then put i into tEnd
         if tOffX + tGlyphW > pW then
            if tEnd < 1 then put i into tEnd
            if i = tEnd then subtract 1 from tEnd
            if tStart + 1 = tEnd then put i - 1 into tEnd
            put 1 into tState
         else if i + 1 = tLen then
            put i into tEnd
            put 1 into tState
         else if cp is 10 then
            put 1 into tState
         end if
         if tState is 1 then
            put 0 into tOffX
            put tStart into i
            put 0 into tGlyphW
         end if
      else
         if cp is not 10 then
            if tOffY + tBase * tScale > pH then exit repeat
            if cp is not 32 and cp is not 9 then
               xt3d_DrawTextCodepoint pFont, cp, pX + tOffX, pY + tOffY, pSize, pR, pG, pB, pA
            end if
         end if
         if i = tEnd then
            add tLineH to tOffY
            put 0 into tOffX
            put tEnd into tStart
            put -1 into tEnd
            put 0 into tGlyphW
            put 0 into tState
         end if
      end if
      if tOffX is not 0 or cp is not 32 then add tGlyphW to tOffX
      add 1 to i
   end repeat
end xtDrawTextBoxed

on xtExUpdate
   if xt3d_IsKeyPressed(32) then xtRandomizeEmoji   -- KEY_SPACE
   if xt3d_IsMouseButtonPressed(0) and sHovered is not -1 and sHovered is not sSelected then
      put sHovered into sSelected
      put sHoveredPos into sSelectedPos
   end if
end xtExUpdate

on xtExDraw
   local tMouse, tX, tY, i, c, tMsg, tFont, tSize, tW, tH, tRX, tRY, tRW, tRH, tAX, tAY, tBX, tBY, tCX, tCY, t, tInfo, tLang
   put xt3d_GetMousePosition() into tMouse
   put 28.8 into tX
   put 10 into tY
   put -1 into sHovered
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   repeat with i = 0 to 31
      put xtU(item sEmoji[i]["index"] + 1 of sEmojiCodes) into t
      if not xt3d_CheckCollisionPointRec(item 1 of tMouse, item 2 of tMouse, tX, tY, sEmojiSize, sEmojiSize) then
         if sSelected = i then put sEmoji[i]["color"] into c else put "200,200,200,102" into c   -- Fade(LIGHTGRAY, 0.4)
      else
         put sEmoji[i]["color"] into c
         put i into sHovered
         put tX & "," & tY into sHoveredPos
      end if
      xt3d_DrawTextEx sFontEmoji, t, tX, tY, sEmojiSize, 1, item 1 of c, item 2 of c, item 3 of c, item 4 of c
      if i is not 0 and i mod kPerWidth is 0 then
         add sEmojiSize + 24.25 to tY
         put 28.8 into tX
      else
         add sEmojiSize + 28.8 to tX
      end if
   end repeat

   if sSelected is not -1 then
      put sEmoji[sSelected]["message"] into tMsg
      put sMessages[tMsg]["language"] into tLang
      if tLang is among the items of "Chinese,Korean,Japanese" then put sFontAsian into tFont else put sFontDefault into tFont
      put item 1 of xt3d_FontInfo(tFont) into tSize
      put xt3d_MeasureTextEx(tFont, sMessages[tMsg]["text"], tSize, 1) into t
      put item 1 of t into tW
      put item 2 of t into tH
      if tW > 300 then
         put tH * tW / 300 into tH
         put 300 into tW
      else if tW < 160 then
         put 160 into tW
      end if
      put item 1 of sSelectedPos - 38.8 into tRX
      put 2 * 20 + tW into tRW
      put 2 * 30 + tH into tRH
      put item 2 of sSelectedPos - tRH into tRY
      put item 1 of sSelectedPos into tAX
      put tRY + tRH into tAY
      put tAX + 8 into tBX
      put tAY + 10 into tBY
      put tAX + 10 into tCX
      put tAY into tCY
      if tRX < 10 then add 28 to tRX
      if tRY < 10 then   -- no room above: the bubble goes below, its point turned up
         put item 2 of sSelectedPos + 84 into tRY
         put tRY into tAY
         put tAY into tCY
         put tAY - 10 into tBY
         put tAX into t
         put tBX into tAX
         put t into tBX
         put tAY into t
         put tBY into tAY
         put t into tBY
      end if
      if tRX + tRW > 800 then subtract (tRX + tRW) - 800 + 10 from tRX
      put sEmoji[sSelected]["color"] into c
      xt3d_DrawRectangleRec tRX, tRY, tRW, tRH, item 1 of c, item 2 of c, item 3 of c, item 4 of c
      xt3d_DrawTriangle tAX, tAY, tBX, tBY, tCX, tCY, item 1 of c, item 2 of c, item 3 of c, item 4 of c
      xtDrawTextBoxed tFont, sMessages[tMsg]["text"], tRX + 10, tRY + 15, tRW - 20, tRH, tSize, 1, 255,255,255,255   -- WHITE
      put tLang && xt3d_GetCodepointCount(sMessages[tMsg]["text"]) && "characters" && \
            the number of chars of sMessages[tMsg]["text"] && "bytes" into tInfo
      put xt3d_MeasureTextEx(sRaylibFont, tInfo, 10, 1) into t
      xt3d_DrawText tInfo, trunc(tRX + 10 + tRW - 20 - item 1 of t), trunc(tRY + tRH - item 2 of t - 2), 10, 245,245,245,255   -- RAYWHITE
   end if
   xt3d_DrawText "These emojis have something to tell you, click each to find out!", (800 - 650) / 2, 450 - 40, 20, 130,130,130,255   -- GRAY
   xt3d_DrawText "Each emoji is a unicode character from a font, not a texture... Press [SPACEBAR] to refresh", \
         (800 - 484) / 2, 450 - 16, 10, 130,130,130,255
end xtExDraw

on xtExFree
   if sFontDefault > 0 then xt3d_UnloadFont sFontDefault
   if sFontAsian > 0 then xt3d_UnloadFont sFontAsian
   if sFontEmoji > 0 then xt3d_UnloadFont sFontEmoji
   put 0 into sFontDefault
   put 0 into sFontAsian
   put 0 into sFontEmoji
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
