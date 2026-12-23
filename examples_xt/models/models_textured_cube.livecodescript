script "models_textured_cube"
-- ===========================================================================================
-- models_textured_cube: our xTalk version of the raylib example "models_textured_cube" (models/models_textured_cube.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: two cubes built face by face with rlgl quads: one with the whole picture on every face, one with a quarter of the picture (a source rectangle), as raylib's DrawCubeTexture / DrawCubeTextureRec.
-- Keys: none.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py models_textured_cube
--
-- Original example: raylib [models] example "models_textured_cube"
--   Copyright (c) 2022-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib models textured cube - Esc in the raylib window ends it"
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

local sCamera, sTexture, sTexId, sTexW, sTexH

on xtExSetup
   local tInfo
   xt3d_InitWindow 800, 450, "raylib [models] example - textured cube (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(0, 10, 10, 0, 0, 0, 0, 1, 0, 45, 0) into sCamera
   put xt3d_LoadTexture(xtExResource("cubicmap_atlas.png")) into sTexture
   put xt3d_TextureInfo(sTexture) into tInfo   -- id,width,height,mipmaps,format
   put item 1 of tInfo into sTexId
   put max(1, item 2 of tInfo) into sTexW   -- 0 when the picture is not there: it divides below
   put max(1, item 3 of tInfo) into sTexH
end xtExSetup

on xtExUpdate
end xtExUpdate

-- The six faces as raylib writes them: "n" lines give the face's normal; the other lines are one corner each:
-- texture corner (u, v as 0 = left/top of the source, 1 = right/bottom ... see pFlipV), then the corner's side of
-- the cube in x, y, z (-1 or 1 = minus or plus half the size).
function xtCubeFaces
   return "n,0,0,1|0,0,-1,-1,1|1,0,1,-1,1|1,1,1,1,1|0,1,-1,1,1" & cr & \
          "n,0,0,-1|1,0,-1,-1,-1|1,1,-1,1,-1|0,1,1,1,-1|0,0,1,-1,-1" & cr & \
          "n,0,1,0|0,1,-1,1,-1|0,0,-1,1,1|1,0,1,1,1|1,1,1,1,-1" & cr & \
          "n,0,-1,0|1,1,-1,-1,-1|0,1,1,-1,-1|0,0,1,-1,1|1,0,-1,-1,1" & cr & \
          "n,1,0,0|1,0,1,-1,-1|1,1,1,1,-1|0,1,1,1,1|0,0,1,-1,1" & cr & \
          "n,-1,0,0|0,0,-1,-1,-1|1,0,-1,-1,1|1,1,-1,1,1|0,1,-1,1,-1"
end xtCubeFaces

-- one cube: pU0,pV0 .. pU1,pV1 = the part of the picture (0..1); raylib's two functions differ only in that
-- DrawCubeTextureRec reads its source rectangle upside down (v from the bottom of the rectangle), so pFlipV
command xtTexturedCube x, y, z, w, h, l, pU0, pV0, pU1, pV1, pFlipV
   local tFace, tCorner, i, u, v, c
   xt3d_rlSetTexture sTexId
   xt3d_rlBegin 7   -- RL_QUADS
   xt3d_rlColor4ub 255, 255, 255, 255   -- WHITE
   set the itemDelimiter to "|"
   repeat for each line tFace in xtCubeFaces()
      repeat with i = 1 to 5
         put item i of tFace into c
         set the itemDelimiter to ","
         if i = 1 then
            xt3d_rlNormal3f item 2 of c, item 3 of c, item 4 of c
         else
            put pU0 + item 1 of c * (pU1 - pU0) into u
            if pFlipV then
               put pV1 - item 2 of c * (pV1 - pV0) into v
            else
               put pV0 + item 2 of c * (pV1 - pV0) into v
            end if
            xt3d_rlTexCoord2f u, v
            xt3d_rlVertex3f x + item 3 of c * w / 2, y + item 4 of c * h / 2, z + item 5 of c * l / 2
         end if
         set the itemDelimiter to "|"
      end repeat
   end repeat
   set the itemDelimiter to ","
   xt3d_rlEnd
   xt3d_rlSetTexture 0
end xtTexturedCube

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   -- DrawCubeTexture: the whole picture
   xtTexturedCube -2, 2, 0, 2, 4, 2, 0, 0, 1, 1, false
   -- DrawCubeTextureRec, source rectangle 0, height/2, width/2, height/2: the lower left quarter
   xtTexturedCube 2, 1, 0, 2, 2, 2, 0, (sTexH / 2) / sTexH, (sTexW / 2) / sTexW, sTexH / sTexH, true
   xt3d_DrawGrid 10, 1
   xt3d_EndMode3D
   xt3d_DrawFPS 10, 10
end xtExDraw

on xtExFree
   if sTexture > 0 then xt3d_UnloadTexture sTexture
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sTexture
   put 0 into sCamera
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
