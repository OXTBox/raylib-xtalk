script "text_font_sdf"
-- ===========================================================================================
-- text_font_sdf: our xTalk version of the raylib example "text_font_sdf" (text/text_font_sdf.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a signed distance field font: the same 16-pixel font made two ways (xt3d_LoadFontAtlas: LoadFontData + GenImageFontAtlas, default and SDF), drawn big; the plain one goes blurry and blocky, the SDF one stays sharp through a small shader. Each font's atlas shows top left.
-- Keys: mouse wheel scales the text; hold Space for the SDF font.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py text_font_sdf
--
-- Original example: raylib [text] example "text_font_sdf"
--   Copyright (c) 2015-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib text font sdf - Esc in the raylib window ends it"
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

local sMsg, sDefault, sSDF, sDefaultTex, sSDFTex, sShader, sFontSize

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [text] example - font sdf (xTalk)"
   xt3d_ClearWindowState 128
   put "Signed Distance Fields" into sMsg
   -- 95 characters ("" = raylib's default set) at 16 px: padding 4, simple packing / no padding, skyline packing
   put xt3d_LoadFontAtlas(xtExResource("anonymous_pro_bold.ttf"), 16, "", 0, 4, 0) into sDefault   -- FONT_DEFAULT
   put xt3d_LoadFontAtlas(xtExResource("anonymous_pro_bold.ttf"), 16, "", 2, 0, 1) into sSDF   -- FONT_SDF
   put xt3d_FontGetTexture(sDefault) into sDefaultTex   -- borrowed: freed with the fonts
   put xt3d_FontGetTexture(sSDF) into sSDFTex
   put xt3d_LoadShader("", xtExResource("shaders/glsl330/sdf.fs")) into sShader
   xt3d_SetTextureFilter sSDFTex, 1   -- TEXTURE_FILTER_BILINEAR: needed for SDF
   put 16 into sFontSize
end xtExSetup

on xtExUpdate
   add xt3d_GetMouseWheelMove() * 8 to sFontSize
   if sFontSize < 6 then put 6 into sFontSize
end xtExUpdate

on xtExDraw
   local tSDF, tFont, tSize, tX, tY
   put xt3d_IsKeyDown(32) into tSDF   -- KEY_SPACE
   if tSDF then put sSDF into tFont else put sDefault into tFont
   put xt3d_MeasureTextEx(tFont, sMsg, sFontSize, 0) into tSize
   put xt3d_GetScreenWidth() / 2 - item 1 of tSize / 2 into tX
   put xt3d_GetScreenHeight() / 2 - item 2 of tSize / 2 + 80 into tY
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   if tSDF then
      xt3d_BeginShaderMode sShader   -- the SDF shader
      xt3d_DrawTextEx sSDF, sMsg, tX, tY, sFontSize, 0, 0,0,0,255
      xt3d_EndShaderMode
      xt3d_DrawTexture sSDFTex, 10, 10, 0,0,0,255
      xt3d_DrawText "SDF!", 320, 20, 80, 230,41,55,255   -- RED
   else
      xt3d_DrawTextEx sDefault, sMsg, tX, tY, sFontSize, 0, 0,0,0,255
      xt3d_DrawTexture sDefaultTex, 10, 10, 0,0,0,255
      xt3d_DrawText "default font", 315, 40, 30, 130,130,130,255   -- GRAY
   end if
   xt3d_DrawText "FONT SIZE: 16.0", xt3d_GetScreenWidth() - 240, 20, 20, 80,80,80,255   -- DARKGRAY
   xt3d_DrawText format("RENDER SIZE: %02.02f", sFontSize), xt3d_GetScreenWidth() - 240, 50, 20, 80,80,80,255
   xt3d_DrawText "Use MOUSE WHEEL to SCALE TEXT!", xt3d_GetScreenWidth() - 240, 90, 10, 80,80,80,255
   xt3d_DrawText "HOLD SPACE to USE SDF FONT VERSION!", 340, xt3d_GetScreenHeight() - 30, 20, 190,33,55,255   -- MAROON
end xtExDraw

on xtExFree
   if sDefault > 0 then xt3d_UnloadFont sDefault
   if sSDF > 0 then xt3d_UnloadFont sSDF
   if sShader > 0 then xt3d_UnloadShader sShader
   put 0 into sDefault
   put 0 into sSDF
   put 0 into sShader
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
