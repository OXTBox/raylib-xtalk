script "shaders_palette_switch"
-- ===========================================================================================
-- shaders_palette_switch: our xTalk version of the raylib example "shaders_palette_switch" (shaders/shaders_palette_switch.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: one grey picture shown through three colour palettes: the shader reads each grey level as a palette index; the palette (8 colours of 3 numbers) goes to it as a uniform array with xt3d_SetShaderValueV.
-- Keys: Left / Right change the palette.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shaders_palette_switch
--
-- Original example: raylib [shaders] example "shaders_palette_switch"
--   Copyright (c) 2019-2025 Marco Lizza (@MarcoLizza) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shaders palette switch - Esc in the raylib window ends it"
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

local sShader, sPaletteLoc, sCurrent

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shaders] example - palette switch (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_LoadShader("", xtExResource("shaders/glsl330/palette_switch.fs")) into sShader
   put xt3d_GetShaderLocation(sShader, "palette") into sPaletteLoc
   put 0 into sCurrent
end xtExSetup

-- the three palettes, 8 colours of r g b (0-255) each
function xtPalette p
   switch p
      case 0   -- 3-BIT RGB
         return "0,0,0, 255,0,0, 0,255,0, 0,0,255, 0,255,255, 255,0,255, 255,255,0, 255,255,255"
      case 1   -- AMMO-8 (GameBoy-like)
         return "4,12,6, 17,35,24, 30,58,41, 48,93,66, 77,128,97, 137,162,87, 190,220,127, 238,255,204"
      default  -- RKBV (2-strip film)
         return "21,25,26, 138,76,88, 217,98,117, 230,184,193, 69,107,115, 75,151,166, 165,189,194, 255,245,247"
   end switch
end xtPalette

on xtExUpdate
   if xt3d_IsKeyPressed(262) then        -- KEY_RIGHT
      add 1 to sCurrent
   else if xt3d_IsKeyPressed(263) then   -- KEY_LEFT
      subtract 1 from sCurrent
   end if
   if sCurrent >= 3 then
      put 0 into sCurrent
   else if sCurrent < 0 then
      put 2 into sCurrent
   end if
   xt3d_SetShaderValueV sShader, sPaletteLoc, 6, xtPalette(sCurrent)   -- SHADER_UNIFORM_IVEC3, 8 of them
end xtExUpdate

on xtExDraw
   local i, tLine
   put 450 div 8 into tLine
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginShaderMode sShader
   repeat with i = 0 to 7
      xt3d_DrawRectangle 0, tLine * i, xt3d_GetScreenWidth(), tLine, i, i, i, 255   -- grey level i = palette index i
   end repeat
   xt3d_EndShaderMode
   xt3d_DrawText "< >", 10, 10, 30, 0,82,172,255   -- DARKBLUE
   xt3d_DrawText "CURRENT PALETTE:", 60, 15, 20, 245,245,245,255   -- RAYWHITE
   xt3d_DrawText line (sCurrent + 1) of ("3-BIT RGB" & cr & "AMMO-8 (GameBoy-like)" & cr & "RKBV (2-strip film)"), 300, 15, 20, 230,41,55,255   -- RED
   xt3d_DrawFPS 700, 15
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
