script "models_animation_gpu_skinning"
-- ===========================================================================================
-- models_animation_gpu_skinning: our xTalk version of the raylib example "models_animation_gpu_skinning" (models/models_animation_gpu_skinning.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: an animated glTF man whose bones are applied on the graphics card (a skinning shader on his material) instead of in memory.
-- Keys: Left/Right switch the animation.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py models_animation_gpu_skinning
--
-- Original example: raylib [models] example "models_animation_gpu_skinning"
--   Copyright (c) 2024-2025 Daniel Holden (@orangeduck), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib models animation gpu skinning - Esc in the raylib window ends it"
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

constant kOrbital = 2

local sCamera, sModel, sShader, sFirst, sCount, sIndex, sFrame

on xtExSetup
   local tAnims
   xt3d_InitWindow 800, 450, "raylib [models] example - animation gpu skinning (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(5, 5, 5, 0, 1, 0, 0, 1, 0, 45, 0) into sCamera
   put xt3d_LoadModel(xtExResource("models/gltf/greenman.glb")) into sModel
   put xt3d_LoadShader(xtExResource("shaders/glsl330/skinning.vs"), xtExResource("shaders/glsl330/skinning.fs")) into sShader
   xt3d_ModelSetMaterialShader sModel, 1, sShader   -- materials[1]
   put xt3d_LoadModelAnimations(xtExResource("models/gltf/greenman.glb")) into tAnims   -- first handle, count
   put item 1 of tAnims into sFirst
   put item 2 of tAnims into sCount
   put 0 into sIndex
   put 0 into sFrame
end xtExSetup

on xtExUpdate
   local tAnim
   xt3d_UpdateCamera sCamera, kOrbital
   if sCount < 1 then exit xtExUpdate
   if xt3d_IsKeyPressed(262) then   -- KEY_RIGHT
      put (sIndex + 1) mod sCount into sIndex
   else if xt3d_IsKeyPressed(263) then   -- KEY_LEFT
      put (sIndex + sCount - 1) mod sCount into sIndex
   end if
   put sFirst + sIndex into tAnim
   put (sFrame + 1) mod max(1, item -1 of xt3d_ModelAnimationInfo(tAnim)) into sFrame   -- name,bones,keyframes
   xt3d_UpdateModelAnimation sModel, tAnim, sFrame
end xtExUpdate

on xtExDraw
   local tName
   if sCount > 0 then put item 1 of xt3d_ModelAnimationInfo(sFirst + sIndex) into tName
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xt3d_DrawModel sModel, 0, 0, 0, 1, 255,255,255,255
   xt3d_DrawGrid 10, 1
   xt3d_EndMode3D
   xt3d_DrawText "Current animation: " & tName, 10, 40, 20, 190,33,55,255   -- MAROON
   xt3d_DrawText "Use the LEFT/RIGHT keys to switch animation", 10, 10, 20, 130,130,130,255   -- GRAY
end xtExDraw

on xtExFree
   if sCount > 0 then xt3d_UnloadModelAnimations sFirst
   if sModel > 0 then xt3d_UnloadModel sModel
   if sShader > 0 then xt3d_UnloadShader sShader
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sCount
   put 0 into sModel
   put 0 into sShader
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
