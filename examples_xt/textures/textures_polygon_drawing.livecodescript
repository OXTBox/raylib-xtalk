script "textures_polygon_drawing"
-- ===========================================================================================
-- textures_polygon_drawing: our xTalk version of the raylib example "textures_polygon_drawing" (textures/textures_polygon_drawing.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a cat picture cut to a ten-sided shape and spinning: each triangle of the fan is given its texture coordinates by hand with rlgl (raylib's DrawTexturePoly).
-- Keys: none.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py textures_polygon_drawing
--
-- Original example: raylib [textures] example "textures_polygon_drawing"
--   Copyright (c) 2021-2025 Chris Camacho (@chriscamacho) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib textures polygon drawing - Esc in the raylib window ends it"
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

local sTexture, sTexId, sTexcoords, sPoints, sAngle

on xtExSetup
   local i, tUV
   xt3d_InitWindow 800, 450, "raylib [textures] example - polygon drawing (xTalk)"
   xt3d_ClearWindowState 128
   -- 10 points and back to the start, as texture coordinates (0..1); the shape's points are the same, centred, 256 wide
   put "0.75,0" & cr & "0.25,0" & cr & "0,0.5" & cr & "0,0.75" & cr & "0.25,1" & cr & "0.375,0.875" & cr \
         & "0.625,0.875" & cr & "0.75,1" & cr & "1,0.75" & cr & "1,0.5" & cr & "0.75,0" into sTexcoords
   put empty into sPoints
   repeat with i = 1 to 11
      put line i of sTexcoords into tUV
      put (item 1 of tUV - 0.5) * 256 & "," & (item 2 of tUV - 0.5) * 256 & cr after sPoints
   end repeat
   delete char -1 of sPoints
   put xt3d_LoadTexture(xtExResource("cat.png")) into sTexture
   put item 1 of xt3d_TextureInfo(sTexture) into sTexId   -- texture.id, for rlSetTexture
   put 0 into sAngle
end xtExSetup

on xtExUpdate
   add 1 to sAngle
end xtExUpdate

-- raylib's DrawTexturePoly: a fan of triangles from the centre, each with its texture coordinates
command xtTexturePoly cx, cy, pPositions
   local i, a, b, ta, tb
   xt3d_rlSetTexture sTexId
   xt3d_rlBegin 4   -- RL_TRIANGLES
   xt3d_rlColor4ub 255, 255, 255, 255   -- tint WHITE
   repeat with i = 1 to 10
      put line i of pPositions into a
      put line i + 1 of pPositions into b
      put line i of sTexcoords into ta
      put line i + 1 of sTexcoords into tb
      xt3d_rlTexCoord2f 0.5, 0.5
      xt3d_rlVertex2f cx, cy
      xt3d_rlTexCoord2f item 1 of ta, item 2 of ta
      xt3d_rlVertex2f item 1 of a + cx, item 2 of a + cy
      xt3d_rlTexCoord2f item 1 of tb, item 2 of tb
      xt3d_rlVertex2f item 1 of b + cx, item 2 of b + cy
   end repeat
   xt3d_rlEnd
   xt3d_rlSetTexture 0
end xtTexturePoly

on xtExDraw
   local i, p, c, s, tPositions
   -- every point turned by the angle (raymath's Vector2Rotate)
   put cos(sAngle * pi / 180) into c
   put sin(sAngle * pi / 180) into s
   repeat with i = 1 to 11
      put line i of sPoints into p
      put item 1 of p * c - item 2 of p * s & "," & item 1 of p * s + item 2 of p * c & cr after tPositions
   end repeat
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawText "textured polygon", 20, 20, 20, 80,80,80,255   -- DARKGRAY
   xtTexturePoly xt3d_GetScreenWidth() / 2, xt3d_GetScreenHeight() / 2, tPositions
end xtExDraw

on xtExFree
   if sTexture > 0 then xt3d_UnloadTexture sTexture
   put 0 into sTexture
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
