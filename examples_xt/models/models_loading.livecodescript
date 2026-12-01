script "models_loading"
-- ===========================================================================================
-- models_loading: our xTalk version of the raylib example "models_loading" (models/models_loading.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: the castle (OBJ + its diffuse picture) turning on a grid; click it for its bounding box; drop a model or a .png to swap it.
-- Keys: left click on the castle selects it (green box); drop a .obj .gltf .glb .vox .iqm .m3d (new model) or a .png (new texture) on the raylib window.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py models_loading
--
-- Original example: raylib [models] example "models_loading"
--   Copyright (c) 2014-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib models loading - Esc in the raylib window ends it"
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

constant kOrbital = 2, kMapDiffuse = 0

local sCamera, sModel, sTexture, sBounds, sSelected

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [models] example - loading (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(50, 50, 50, 0, 12, 0, 0, 1, 0, 45, 0) into sCamera
   put xt3d_LoadModel(xtExResource("models/obj/castle.obj")) into sModel
   put xt3d_LoadTexture(xtExResource("models/obj/castle_diffuse.png")) into sTexture
   xt3d_ModelSetMaterialTexture sModel, 0, kMapDiffuse, sTexture
   xtBounds
   put false into sSelected
end xtExSetup

-- GetMeshBoundingBox(model.meshes[0]): min x,y,z, max x,y,z; asked once per model (each ModelGetMesh is a new handle)
command xtBounds
   put xt3d_GetMeshBoundingBox(xt3d_ModelGetMesh(sModel, 0)) into sBounds
end xtBounds

on xtExUpdate
   local tPaths, tPath, tCam, tRay, tHit
   xt3d_UpdateCamera sCamera, kOrbital
   if xt3d_IsFileDropped() then
      put xt3d_LoadDroppedFiles() into tPaths
      if the number of lines of tPaths = 1 then   -- only one file dropped is supported, as raylib's C
         put line 1 of tPaths into tPath
         if xt3d_IsFileExtension(tPath, ".obj") or xt3d_IsFileExtension(tPath, ".gltf") or \
               xt3d_IsFileExtension(tPath, ".glb") or xt3d_IsFileExtension(tPath, ".vox") or \
               xt3d_IsFileExtension(tPath, ".iqm") or xt3d_IsFileExtension(tPath, ".m3d") then
            xt3d_UnloadModel sModel
            put xt3d_LoadModel(tPath) into sModel
            xt3d_ModelSetMaterialTexture sModel, 0, kMapDiffuse, sTexture
            xtBounds
            -- move the camera back from its target far enough to see the whole model
            put xt3d_CameraGet(sCamera) into tCam   -- px,py,pz,tx,ty,tz,ux,uy,uz,fovy,projection
            put item 4 of sBounds + 10 into item 1 of tCam
            put item 5 of sBounds + 10 into item 2 of tCam
            put item 6 of sBounds + 10 into item 3 of tCam
            xt3d_CameraSet sCamera, item 1 of tCam, item 2 of tCam, item 3 of tCam, item 4 of tCam, item 5 of tCam, \
                  item 6 of tCam, item 7 of tCam, item 8 of tCam, item 9 of tCam, item 10 of tCam, item 11 of tCam
         else if xt3d_IsFileExtension(tPath, ".png") then
            xt3d_UnloadTexture sTexture
            put xt3d_LoadTexture(tPath) into sTexture
            xt3d_ModelSetMaterialTexture sModel, 0, kMapDiffuse, sTexture
         end if
      end if
   end if
   if xt3d_IsMouseButtonPressed(0) then   -- MOUSE_BUTTON_LEFT
      put xt3d_GetScreenToWorldRay(xt3d_GetMouseX(), xt3d_GetMouseY(), sCamera) into tRay
      put xt3d_GetRayCollisionBox(item 1 of tRay, item 2 of tRay, item 3 of tRay, item 4 of tRay, item 5 of tRay, \
            item 6 of tRay, item 1 of sBounds, item 2 of sBounds, item 3 of sBounds, item 4 of sBounds, \
            item 5 of sBounds, item 6 of sBounds) into tHit
      if item 1 of tHit is 1 then
         put not sSelected into sSelected
      else
         put false into sSelected
      end if
   end if
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xt3d_DrawModel sModel, 0, 0, 0, 1, 255,255,255,255
   xt3d_DrawGrid 20, 10
   if sSelected then xt3d_DrawBoundingBox item 1 of sBounds, item 2 of sBounds, item 3 of sBounds, \
         item 4 of sBounds, item 5 of sBounds, item 6 of sBounds, 0,228,48,255   -- GREEN
   xt3d_EndMode3D
   xt3d_DrawText "Drag & drop model to load mesh/texture.", 10, xt3d_GetScreenHeight() - 20, 10, 80,80,80,255   -- DARKGRAY
   if sSelected then xt3d_DrawText "MODEL SELECTED", xt3d_GetScreenWidth() - 110, 10, 10, 0,228,48,255
   xt3d_DrawText "(c) Castle 3D model by Alberto Cano", 800 - 200, 450 - 20, 10, 130,130,130,255   -- GRAY
   xt3d_DrawFPS 10, 10
end xtExDraw

on xtExFree
   if sModel > 0 then xt3d_UnloadModel sModel
   if sTexture > 0 then xt3d_UnloadTexture sTexture
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sModel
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
