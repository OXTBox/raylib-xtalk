script "models_yaw_pitch_roll"
-- ===========================================================================================
-- models_yaw_pitch_roll: our xTalk version of the raylib example "models_yaw_pitch_roll" (models/models_yaw_pitch_roll.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a WWI plane turned by pitch, yaw and roll (MatrixRotateXYZ worked out in xTalk and set as the model's transform); it levels out when you let go.
-- Keys: Up/Down pitch, Left/Right roll, A/S yaw.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py models_yaw_pitch_roll
--
-- Original example: raylib [models] example "models_yaw_pitch_roll"
--   Copyright (c) 2017-2025 Berni (@Berni8k) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib models yaw pitch roll - Esc in the raylib window ends it"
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

local sCamera, sModel, sTex, sPitch, sRoll, sYaw

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [models] example - yaw pitch roll (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(0, 50, -120, 0, 0, 0, 0, 1, 0, 30, 0) into sCamera
   put xt3d_LoadModel(xtExResource("models/obj/plane.obj")) into sModel   -- (c) GiaHanLam
   put xt3d_LoadTexture(xtExResource("models/obj/plane_diffuse.png")) into sTex
   xt3d_SetTextureWrap sTex, 0   -- TEXTURE_WRAP_REPEAT
   xt3d_ModelSetMaterialTexture sModel, 0, 0, sTex   -- MATERIAL_MAP_DIFFUSE
   put 0 into sPitch
   put 0 into sRoll
   put 0 into sYaw
end xtExSetup

on xtExUpdate
   if xt3d_IsKeyDown(264) then   -- KEY_DOWN
      add 0.6 to sPitch
   else if xt3d_IsKeyDown(265) then   -- KEY_UP
      subtract 0.6 from sPitch
   else if sPitch > 0.3 then
      subtract 0.3 from sPitch
   else if sPitch < -0.3 then
      add 0.3 to sPitch
   end if
   if xt3d_IsKeyDown(83) then   -- KEY_S
      subtract 1 from sYaw
   else if xt3d_IsKeyDown(65) then   -- KEY_A
      add 1 to sYaw
   else if sYaw > 0 then
      subtract 0.5 from sYaw
   else if sYaw < 0 then
      add 0.5 to sYaw
   end if
   if xt3d_IsKeyDown(263) then   -- KEY_LEFT
      subtract 1 from sRoll
   else if xt3d_IsKeyDown(262) then   -- KEY_RIGHT
      add 1 to sRoll
   else if sRoll > 0 then
      subtract 0.5 from sRoll
   else if sRoll < 0 then
      add 0.5 to sRoll
   end if
   xtExRotateXYZ sPitch * pi / 180, sYaw * pi / 180, sRoll * pi / 180
end xtExUpdate

-- raymath's MatrixRotateXYZ, written out; the 16 numbers go in raylib's field order m0..m15
command xtExRotateXYZ pX, pY, pZ
   local cz, sz, cy, sy, cx, sx
   put cos(-pZ) into cz
   put sin(-pZ) into sz
   put cos(-pY) into cy
   put sin(-pY) into sy
   put cos(-pX) into cx
   put sin(-pX) into sx
   xt3d_ModelSetTransform sModel, cz * cy, cz * sy * sx - sz * cx, cz * sy * cx + sz * sx, 0, \
         sz * cy, sz * sy * sx + cz * cx, sz * sy * cx - cz * sx, 0, \
         -sy, cy * sx, cy * cx, 0, \
         0, 0, 0, 1
end xtExRotateXYZ

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xt3d_DrawModel sModel, 0, -8, 0, 1, 255,255,255,255
   xt3d_DrawGrid 10, 10
   xt3d_EndMode3D
   xt3d_DrawRectangle 30, 370, 260, 70, 0,228,48,127   -- Fade(GREEN, 0.5)
   xt3d_DrawRectangleLines 30, 370, 260, 70, 0,117,44,127   -- Fade(DARKGREEN, 0.5)
   xt3d_DrawText "Pitch controlled with: KEY_UP / KEY_DOWN", 40, 380, 10, 80,80,80,255   -- DARKGRAY
   xt3d_DrawText "Roll controlled with: KEY_LEFT / KEY_RIGHT", 40, 400, 10, 80,80,80,255
   xt3d_DrawText "Yaw controlled with: KEY_A / KEY_S", 40, 420, 10, 80,80,80,255
   xt3d_DrawText "(c) WWI Plane Model created by GiaHanLam", 800 - 240, 450 - 20, 10, 80,80,80,255
end xtExDraw

on xtExFree
   if sModel > 0 then xt3d_UnloadModel sModel
   if sTex > 0 then xt3d_UnloadTexture sTex
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sModel
   put 0 into sTex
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
