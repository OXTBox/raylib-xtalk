script "models_first_person_maze"
-- ===========================================================================================
-- models_first_person_maze: our xTalk version of the raylib example "models_first_person_maze" (models/models_first_person_maze.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: walking inside a maze made from a small picture (GenMeshCubicmap); the picture's pixels (LoadImageColors, as bytes) say where the walls are, so you cannot walk through them.
-- Keys: mouse looks (the pointer is captured; Esc gives it back), W A S D / arrows walk.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py models_first_person_maze
--
-- Original example: raylib [models] example "models_first_person_maze"
--   Copyright (c) 2019-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib models first person maze - Esc in the raylib window ends it"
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

constant kFirstPerson = 3

local sCamera, sTexCubicmap, sTexAtlas, sModel, sMapW, sMapH, sWall, sCellX, sCellY

on xtExSetup
   local tImage, tPixels, tInfo
   xt3d_InitWindow 800, 450, "raylib [models] example - first person maze (xTalk)"
   put xt3d_CameraCreate(0.2, 0.4, 0.2, 0.185, 0.4, 0, 0, 1, 0, 45, 0) into sCamera   -- CAMERA_PERSPECTIVE
   put xt3d_LoadImage(xtExResource("cubicmap.png")) into tImage   -- cubicmap image (RAM)
   put xt3d_LoadTextureFromImage(tImage) into sTexCubicmap   -- to show it (VRAM)
   put xt3d_LoadModelFromMesh(xt3d_GenMeshCubicmap(tImage, 1, 1, 1)) into sModel
   -- by default each cube takes its part of the texture atlas
   put xt3d_LoadTexture(xtExResource("cubicmap_atlas.png")) into sTexAtlas
   xt3d_ModelSetMaterialTexture sModel, 0, 0, sTexAtlas   -- MATERIAL_MAP_DIFFUSE
   -- the map's pixels for collisions: 4 bytes r,g,b,a a pixel, top row first. raylib's C keeps the
   -- Color array; here the red byte of each pixel is read once into an array (255 = a wall)
   put xt3d_ImageInfo(tImage) into tInfo
   put item 1 of tInfo into sMapW
   put item 2 of tInfo into sMapH
   put xt3d_LoadImageColors(tImage) into tPixels
   repeat with y = 0 to sMapH - 1
      repeat with x = 0 to sMapW - 1
         put byteToNum(byte ((y * sMapW + x) * 4 + 1) of tPixels) is 255 into sWall[x, y]
      end repeat
   end repeat
   xt3d_UnloadImage tImage   -- the image leaves RAM
   put 0 into sCellX
   put 0 into sCellY
   xt3d_DisableCursor   -- the mouse turns the camera (Esc ends the example and gives the pointer back)
end xtExSetup

on xtExUpdate
   local tOld, tC, tPX, tPZ
   put xt3d_CameraGet(sCamera) into tOld   -- px,py,pz,tx,ty,tz,ux,uy,uz,fovy,projection
   xt3d_UpdateCamera sCamera, kFirstPerson
   -- player collision, simplified to 2D: a circle of radius 0.1 against the wall squares around it
   put xt3d_CameraGet(sCamera) into tC
   put item 1 of tC into tPX
   put item 3 of tC into tPZ
   -- the map sits at -16, 0, -8
   put trunc(tPX + 16 + 0.5) into sCellX
   put trunc(tPZ + 8 + 0.5) into sCellY
   -- out-of-limits check
   if sCellX < 0 then
      put 0 into sCellX
   else if sCellX >= sMapW then
      put sMapW - 1 into sCellX
   end if
   if sCellY < 0 then
      put 0 into sCellY
   else if sCellY >= sMapH then
      put sMapH - 1 into sCellY
   end if
   -- only the cells around the player; a white pixel (red 255) is a wall
   repeat with y = sCellY - 1 to sCellY + 1
      if y >= 0 and y < sMapH then
         repeat with x = sCellX - 1 to sCellX + 1
            if x >= 0 and x < sMapW then
               if sWall[x, y] and xt3d_CheckCollisionCircleRec(tPX, tPZ, 0.1, -16 - 0.5 + x, -8 - 0.5 + y, 1, 1) then
                  -- a wall: the camera goes back to where it was (raylib's C restores only the position)
                  xt3d_CameraSet sCamera, item 1 of tOld, item 2 of tOld, item 3 of tOld, item 4 of tC, item 5 of tC, \
                        item 6 of tC, item 7 of tC, item 8 of tC, item 9 of tC, item 10 of tC, item 11 of tC
               end if
            end if
         end repeat
      end if
   end repeat
end xtExUpdate

on xtExDraw
   local tSW
   put xt3d_GetScreenWidth() into tSW
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xt3d_DrawModel sModel, -16, 0, -8, 1, 255,255,255,255   -- the maze
   xt3d_EndMode3D
   xt3d_DrawTextureEx sTexCubicmap, tSW - sMapW * 4 - 20, 20, 0, 4, 255,255,255,255
   xt3d_DrawRectangleLines tSW - sMapW * 4 - 20, 20, sMapW * 4, sMapH * 4, 0,228,48,255   -- GREEN
   -- the player on the radar
   xt3d_DrawRectangle tSW - sMapW * 4 - 20 + sCellX * 4, 20 + sCellY * 4, 4, 4, 230,41,55,255   -- RED
   xt3d_DrawFPS 10, 10
end xtExDraw

on xtExFree
   xt3d_EnableCursor
   if sTexCubicmap > 0 then xt3d_UnloadTexture sTexCubicmap
   if sTexAtlas > 0 then xt3d_UnloadTexture sTexAtlas
   if sModel > 0 then xt3d_UnloadModel sModel
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sTexCubicmap
   put 0 into sTexAtlas
   put 0 into sModel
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
