script "models_mesh_generation"
-- ===========================================================================================
-- models_mesh_generation: our xTalk version of the raylib example "models_mesh_generation" (models/models_mesh_generation.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: nine meshes made in code (plane, cube, sphere, hemisphere, cylinder, torus, knot, poly, and one triangle whose arrays the script writes itself), each with a red and green checked texture, the camera circling.
-- Keys: left click or Right: next model; Left: the one before.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py models_mesh_generation
--
-- Original example: raylib [models] example "models_mesh_generation"
--   Copyright (c) 2017-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib models mesh generation - Esc in the raylib window ends it"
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
constant kModels = 9

local sCamera, sTex, sModels, sCurrent

on xtExSetup
   local tImage, i
   xt3d_InitWindow 800, 450, "raylib [models] example - mesh generation (xTalk)"
   xt3d_ClearWindowState 128
   -- a checked picture for texturing
   put xt3d_GenImageChecked(2, 2, 1, 1, 230,41,55,255, 0,228,48,255) into tImage   -- RED, GREEN
   put xt3d_LoadTextureFromImage(tImage) into sTex
   xt3d_UnloadImage tImage
   put xt3d_LoadModelFromMesh(xt3d_GenMeshPlane(2, 2, 4, 3)) into sModels[0]
   put xt3d_LoadModelFromMesh(xt3d_GenMeshCube(2, 1, 2)) into sModels[1]
   put xt3d_LoadModelFromMesh(xt3d_GenMeshSphere(2, 32, 32)) into sModels[2]
   put xt3d_LoadModelFromMesh(xt3d_GenMeshHemiSphere(2, 16, 16)) into sModels[3]
   put xt3d_LoadModelFromMesh(xt3d_GenMeshCylinder(1, 2, 16)) into sModels[4]
   put xt3d_LoadModelFromMesh(xt3d_GenMeshTorus(0.25, 4, 16, 32)) into sModels[5]
   put xt3d_LoadModelFromMesh(xt3d_GenMeshKnot(1, 2, 16, 128)) into sModels[6]
   put xt3d_LoadModelFromMesh(xt3d_GenMeshPoly(5, 2)) into sModels[7]
   put xt3d_LoadModelFromMesh(xtExMeshCustom()) into sModels[8]
   repeat with i = 0 to kModels - 1
      xt3d_ModelSetMaterialTexture sModels[i], 0, 0, sTex   -- MATERIAL_MAP_DIFFUSE
   end repeat
   put xt3d_CameraCreate(5, 5, 5, 0, 0, 0, 0, 1, 0, 45, 0) into sCamera
   put 0 into sCurrent
end xtExSetup

-- raylib's GenMeshCustom: one triangle, its arrays filled one number at a time as the C does,
-- then built and uploaded (raylib: MemAlloc the arrays + UploadMesh; here: xt3d_MeshFromArrays)
function xtExMeshCustom
   local tV, tN, tT
   -- vertex at (0, 0, 0)
   put "0,0,0" into tV
   put "0,1,0" into tN
   put "0,0" into tT
   -- vertex at (1, 0, 2)
   put ",1,0,2" after tV
   put ",0,1,0" after tN
   put ",0.5,1" after tT
   -- vertex at (2, 0, 0)
   put ",2,0,0" after tV
   put ",0,1,0" after tN
   put ",1,0" after tT
   return xt3d_MeshFromArrays(tV, tT, tN, "", "")
end xtExMeshCustom

on xtExUpdate
   xt3d_UpdateCamera sCamera, kOrbital
   if xt3d_IsMouseButtonPressed(0) then   -- MOUSE_BUTTON_LEFT
      put (sCurrent + 1) mod kModels into sCurrent
   end if
   if xt3d_IsKeyPressed(262) then   -- KEY_RIGHT
      add 1 to sCurrent
      if sCurrent >= kModels then
         put 0 into sCurrent
      end if
   else if xt3d_IsKeyPressed(263) then   -- KEY_LEFT
      subtract 1 from sCurrent
      if sCurrent < 0 then put kModels - 1 into sCurrent
   end if
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xt3d_DrawModel sModels[sCurrent], 0, 0, 0, 1, 255,255,255,255
   xt3d_DrawGrid 10, 1
   xt3d_EndMode3D
   xt3d_DrawRectangle 30, 400, 310, 30, 102,191,255,127   -- Fade(SKYBLUE, 0.5)
   xt3d_DrawRectangleLines 30, 400, 310, 30, 0,82,172,127   -- Fade(DARKBLUE, 0.5)
   xt3d_DrawText "MOUSE LEFT BUTTON to CYCLE PROCEDURAL MODELS", 40, 410, 10, 0,121,241,255   -- BLUE
   switch sCurrent
      case 0
         xt3d_DrawText "PLANE", 680, 10, 20, 0,82,172,255   -- DARKBLUE
         break
      case 1
         xt3d_DrawText "CUBE", 680, 10, 20, 0,82,172,255
         break
      case 2
         xt3d_DrawText "SPHERE", 680, 10, 20, 0,82,172,255
         break
      case 3
         xt3d_DrawText "HEMISPHERE", 640, 10, 20, 0,82,172,255
         break
      case 4
         xt3d_DrawText "CYLINDER", 680, 10, 20, 0,82,172,255
         break
      case 5
         xt3d_DrawText "TORUS", 680, 10, 20, 0,82,172,255
         break
      case 6
         xt3d_DrawText "KNOT", 680, 10, 20, 0,82,172,255
         break
      case 7
         xt3d_DrawText "POLY", 680, 10, 20, 0,82,172,255
         break
      case 8
         xt3d_DrawText "Custom (triangle)", 580, 10, 20, 0,82,172,255
         break
   end switch
end xtExDraw

on xtExFree
   local i
   repeat with i = 0 to kModels - 1
      if sModels[i] > 0 then xt3d_UnloadModel sModels[i]
   end repeat
   if sTex > 0 then xt3d_UnloadTexture sTex
   if sCamera > 0 then xt3d_CameraFree sCamera
   put empty into sModels
   put 0 into sTex
   put 0 into sCamera
end xtExFree
