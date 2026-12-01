script "text_codepoints_loading"
-- ===========================================================================================
-- text_codepoints_loading: our xTalk version of the raylib example "text_codepoints_loading" (text/text_codepoints_loading.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a font made with only the characters a text needs: the iroha poem in Japanese is cut into codepoints (xt3d_LoadCodepoints), the duplicates are taken out, and the font is loaded with just those (xt3d_LoadFontEx); Space shows that small atlas.
-- Keys: Space toggles the font atlas; Left / Right step through the text (nothing on screen shows it, as in raylib's C).
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py text_codepoints_loading
--
-- Original example: raylib [text] example "text_codepoints_loading"
--   Copyright (c) 2022-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib text codepoints loading - Esc in the raylib window ends it"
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

local sText, sFont, sFontTex, sCount, sNoDupsCount, sShowAtlas, sPos

on xtExSetup
   local tCodes, tNoDups, tSeen, c, tWords
   xt3d_InitWindow 800, 450, "raylib [text] example - codepoints loading (xTalk)"
   xt3d_ClearWindowState 128
   -- the poem as codepoint numbers (this file stays plain ASCII; 10 = line break, 12288 = ideographic space)
   put "12356,12429,12399,12395,12411,12408,12392,12288,12385,12426,12396,12427,12434,10," & \
         "12431,12363,12424,12383,12428,12381,12288,12388,12397,12394,12425,12416,10," & \
         "12358,12432,12398,12362,12367,12420,12414,12288,12369,12405,12371,12360,12390,10," & \
         "12354,12373,12365,12422,12417,12415,12375,12288,12433,12402,12418,12379,12377" into tWords
   repeat for each item c in tWords
      put numToCodepoint(c) after sText
   end repeat
   put textEncode(sText, "UTF-8") into sText   -- raylib reads UTF-8

   put xt3d_LoadCodepoints(sText) into tCodes
   put the number of items of tCodes into sCount
   -- CodepointRemoveDuplicates: keep the first of each, in order
   repeat for each item c in tCodes
      if tSeen[c] is empty then
         put true into tSeen[c]
         put c & "," after tNoDups
      end if
   end repeat
   delete char -1 of tNoDups
   put the number of items of tNoDups into sNoDupsCount

   put xt3d_LoadFontEx(xtExResource("DotGothic16-Regular.ttf"), 36, tNoDups) into sFont
   put xt3d_FontGetTexture(sFont) into sFontTex   -- borrowed: freed with the font
   xt3d_SetTextureFilter sFontTex, 1   -- TEXTURE_FILTER_BILINEAR
   xt3d_SetTextLineSpacing 20
   put false into sShowAtlas
   put 1 into sPos   -- raylib's ptr into the text, here a codepoint number
end xtExSetup

on xtExUpdate
   if xt3d_IsKeyPressed(32) then put not sShowAtlas into sShowAtlas   -- KEY_SPACE
   -- GetCodepointNext / GetCodepointPrevious move raylib's pointer one codepoint (it walks past the ends too)
   if xt3d_IsKeyPressed(262) then   -- KEY_RIGHT
      add 1 to sPos
   else if xt3d_IsKeyPressed(263) then   -- KEY_LEFT
      subtract 1 from sPos
   end if
end xtExUpdate

on xtExDraw
   local tInfo
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawRectangle 0, 0, xt3d_GetScreenWidth(), 70, 0,0,0,255   -- BLACK
   xt3d_DrawText "Total codepoints contained in provided text: " & sCount, 10, 10, 20, 0,228,48,255   -- GREEN
   xt3d_DrawText "Total codepoints required for font atlas (duplicates excluded): " & sNoDupsCount, 10, 40, 20, 0,228,48,255
   if sShowAtlas then
      put xt3d_TextureInfo(sFontTex) into tInfo   -- id,width,height,...
      xt3d_DrawTexture sFontTex, 150, 100, 0,0,0,255
      xt3d_DrawRectangleLines 150, 100, item 2 of tInfo, item 3 of tInfo, 0,0,0,255
   else
      xt3d_DrawTextEx sFont, sText, 160, 110, 48, 5, 0,0,0,255
   end if
   xt3d_DrawText "Press SPACE to toggle font atlas view!", 10, xt3d_GetScreenHeight() - 30, 20, 130,130,130,255   -- GRAY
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
