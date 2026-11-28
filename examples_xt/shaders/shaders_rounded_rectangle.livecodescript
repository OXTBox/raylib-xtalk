script "shaders_rounded_rectangle"
-- ===========================================================================================
-- shaders_rounded_rectangle: our xTalk version of the raylib example "shaders_rounded_rectangle" (shaders/shaders_rounded_rectangle.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: rounded rectangles, their soft shadows and borders, all drawn by one shader (a signed distance field by Inigo Quilez, MIT): the look of a LiveCode roundRect with a dropShadow, in one pass.
-- Keys: none.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shaders_rounded_rectangle
--
-- Original example: raylib [shaders] example "shaders_rounded_rectangle"
--   Copyright (c) 2025 Anstro Pleuton (@anstropleuton), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shaders rounded rectangle - Esc in the raylib window ends it"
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

local sShader, sRectLoc, sColorLoc, sShadowColorLoc, sBorderColorLoc

on xtExSetup
   local tRadiusLoc
   xt3d_InitWindow 800, 450, "raylib [shaders] example - rounded rectangle (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_LoadShader(xtExResource("shaders/glsl330/base.vs"), xtExResource("shaders/glsl330/rounded_rectangle.fs")) \
         into sShader
   put xt3d_GetShaderLocation(sShader, "rectangle") into sRectLoc
   put xt3d_GetShaderLocation(sShader, "color") into sColorLoc
   put xt3d_GetShaderLocation(sShader, "shadowColor") into sShadowColorLoc
   put xt3d_GetShaderLocation(sShader, "borderColor") into sBorderColorLoc
   -- corner radii (top-left, top-right, bottom-left, bottom-right), shadow radius / offset / scale, border thickness
   xt3d_SetShaderValueFloats sShader, xt3d_GetShaderLocation(sShader, "radius"), 4, 5, 10, 15, 20
   xt3d_SetShaderValueFloats sShader, xt3d_GetShaderLocation(sShader, "shadowRadius"), 1, 20, 0, 0, 0
   xt3d_SetShaderValueFloats sShader, xt3d_GetShaderLocation(sShader, "shadowOffset"), 2, 0, -5, 0, 0
   xt3d_SetShaderValueFloats sShader, xt3d_GetShaderLocation(sShader, "shadowScale"), 1, 0.95, 0, 0, 0
   xt3d_SetShaderValueFloats sShader, xt3d_GetShaderLocation(sShader, "borderThickness"), 1, 5, 0, 0, 0
end xtExSetup

on xtExUpdate
end xtExUpdate

-- one rectangle through the shader: pFill / pShadow / pBorder say which parts show (BLUE, DARKBLUE, SKYBLUE)
command xtExRounded pX, pY, pW, pH, pFill, pShadow, pBorder
   xt3d_SetShaderValueFloats sShader, sRectLoc, 4, pX, 450 - pY - pH, pW, pH   -- the shader counts y from the bottom
   if pFill then
      xt3d_SetShaderValueFloats sShader, sColorLoc, 4, 0, 121 / 255, 241 / 255, 1
   else
      xt3d_SetShaderValueFloats sShader, sColorLoc, 4, 0, 0, 0, 0
   end if
   if pShadow then
      xt3d_SetShaderValueFloats sShader, sShadowColorLoc, 4, 0, 82 / 255, 172 / 255, 1
   else
      xt3d_SetShaderValueFloats sShader, sShadowColorLoc, 4, 0, 0, 0, 0
   end if
   if pBorder then
      xt3d_SetShaderValueFloats sShader, sBorderColorLoc, 4, 102 / 255, 191 / 255, 1, 1
   else
      xt3d_SetShaderValueFloats sShader, sBorderColorLoc, 4, 0, 0, 0, 0
   end if
   xt3d_BeginShaderMode sShader
   xt3d_DrawRectangle 0, 0, 800, 450, 255,255,255,255
   xt3d_EndShaderMode
end xtExRounded

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawRectangleLines 50 - 20, 70 - 20, 110 + 40, 60 + 40, 80,80,80,255   -- DARKGRAY
   xt3d_DrawText "Rounded rectangle", 50 - 20, 70 - 35, 10, 80,80,80,255
   xtExRounded 50, 70, 110, 60, true, false, false
   xt3d_DrawRectangleLines 50 - 20, 200 - 20, 110 + 40, 60 + 40, 80,80,80,255
   xt3d_DrawText "Rounded rectangle shadow", 50 - 20, 200 - 35, 10, 80,80,80,255
   xtExRounded 50, 200, 110, 60, false, true, false
   xt3d_DrawRectangleLines 50 - 20, 330 - 20, 110 + 40, 60 + 40, 80,80,80,255
   xt3d_DrawText "Rounded rectangle border", 50 - 20, 330 - 35, 10, 80,80,80,255
   xtExRounded 50, 330, 110, 60, false, false, true
   xt3d_DrawRectangleLines 240 - 30, 80 - 30, 500 + 60, 300 + 60, 80,80,80,255
   xt3d_DrawText "Rectangle with all three combined", 240 - 30, 80 - 45, 10, 80,80,80,255
   xtExRounded 240, 80, 500, 300, true, true, true
   xt3d_DrawText textEncode("(c) Rounded rectangle SDF by I" & numToCodepoint(241) & "igo Quilez. MIT License.", "UTF-8"), \
         800 - 300, 450 - 20, 10, 0,0,0,255
end xtExDraw

on xtExFree
   if sShader > 0 then xt3d_UnloadShader sShader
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
