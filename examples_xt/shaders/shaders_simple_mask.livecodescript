script "shaders_simple_mask"
-- ===========================================================================================
-- shaders_simple_mask: our xTalk version of the raylib example "shaders_simple_mask" (shaders/shaders_simple_mask.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a mask texture cutting a plasma texture on a spinning torus and a cube; the mask goes to the shader as the material's emission map, through shader.locs[] (set with xt3d_ShaderSetLocation).
-- Keys: mouse looks around, W A S D move (first-person camera; the pointer is captured, Esc gives it back).
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shaders_simple_mask
--
-- Original example: raylib [shaders] example "shaders_simple_mask"
--   Copyright (c) 2019-2025 Chris Camacho (@chriscamacho) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shaders simple mask - Esc in the raylib window ends it"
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

constant kFirstPerson = 3   -- CAMERA_FIRST_PERSON

local sCamera, sTorus, sCube, sSphere, sShader, sDiffuse, sMask, sFrameLoc, sFrames, sRotX, sRotY, sRotZ

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shaders] example - simple mask (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(0, 1, 2, 0, 0, 0, 0, 1, 0, 45, 0) into sCamera
   put xt3d_LoadModelFromMesh(xt3d_GenMeshTorus(0.3, 1, 16, 32)) into sTorus
   put xt3d_LoadModelFromMesh(xt3d_GenMeshCube(0.8, 0.8, 0.8)) into sCube
   put xt3d_LoadModelFromMesh(xt3d_GenMeshSphere(1, 16, 16)) into sSphere
   put xt3d_LoadShader("", xtExResource("shaders/glsl330/mask.fs")) into sShader

   put xt3d_LoadTexture(xtExResource("plasma.png")) into sDiffuse
   xt3d_ModelSetMaterialTexture sTorus, 0, 0, sDiffuse   -- MATERIAL_MAP_DIFFUSE
   xt3d_ModelSetMaterialTexture sCube, 0, 0, sDiffuse
   put xt3d_LoadTexture(xtExResource("mask.png")) into sMask
   xt3d_ModelSetMaterialTexture sTorus, 0, 5, sMask      -- MATERIAL_MAP_EMISSION
   xt3d_ModelSetMaterialTexture sCube, 0, 5, sMask
   xt3d_ShaderSetLocation sShader, 20, xt3d_GetShaderLocation(sShader, "mask")   -- SHADER_LOC_MAP_EMISSION

   put xt3d_GetShaderLocation(sShader, "frame") into sFrameLoc
   xt3d_ModelSetMaterialShader sTorus, 0, sShader
   xt3d_ModelSetMaterialShader sCube, 0, sShader
   put 0 into sFrames
   put 0 into sRotX
   put 0 into sRotY
   put 0 into sRotZ
   xt3d_DisableCursor
end xtExSetup

on xtExUpdate
   local cz, sz, cy, sy, cx, sx
   xt3d_UpdateCamera sCamera, kFirstPerson
   add 1 to sFrames
   add 0.01 to sRotX
   add 0.005 to sRotY
   subtract 0.0025 from sRotZ
   xt3d_SetShaderValueInt sShader, sFrameLoc, sFrames
   -- modelTorus.transform = MatrixRotateXYZ(rotation), raymath's, field by field m0..m15
   put cos(-sRotZ) into cz
   put sin(-sRotZ) into sz
   put cos(-sRotY) into cy
   put sin(-sRotY) into sy
   put cos(-sRotX) into cx
   put sin(-sRotX) into sx
   xt3d_ModelSetTransform sTorus, cz * cy, cz * sy * sx - sz * cx, cz * sy * cx + sz * sx, 0, \
         sz * cy, sz * sy * sx + cz * cx, sz * sy * cx - cz * sx, 0, \
         -sy, cy * sx, cy * cx, 0, \
         0, 0, 0, 1
end xtExUpdate

on xtExDraw
   local tText
   xt3d_ClearBackground 0,82,172,255   -- DARKBLUE
   xt3d_BeginMode3D sCamera
   xt3d_DrawModel sTorus, 0.5, 0, 0, 1, 255,255,255,255
   xt3d_DrawModelEx sCube, -0.5, 0, 0, 1, 1, 0, 50, 1, 1, 1, 255,255,255,255
   xt3d_DrawModel sSphere, 0, 0, -1.5, 1, 255,255,255,255
   xt3d_DrawGrid 10, 1
   xt3d_EndMode3D
   put "Frame:" && sFrames into tText
   -- raylib draws this at y 700, below its 450-pixel window: kept as it is
   xt3d_DrawRectangle 16, 698, xt3d_MeasureText(tText, 20) + 8, 42, 0,121,241,255   -- BLUE
   xt3d_DrawText tText, 20, 700, 20, 255,255,255,255
   xt3d_DrawFPS 10, 10
end xtExDraw

on xtExFree
   xt3d_EnableCursor
   if sTorus > 0 then xt3d_UnloadModel sTorus
   if sCube > 0 then xt3d_UnloadModel sCube
   if sSphere > 0 then xt3d_UnloadModel sSphere
   if sDiffuse > 0 then xt3d_UnloadTexture sDiffuse
   if sMask > 0 then xt3d_UnloadTexture sMask
   if sShader > 0 then xt3d_UnloadShader sShader
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sTorus
   put 0 into sCube
   put 0 into sSphere
   put 0 into sDiffuse
   put 0 into sMask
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
