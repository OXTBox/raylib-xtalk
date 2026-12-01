script "shaders_lights_bloom"
-- ===========================================================================================
-- shaders_lights_bloom: our xTalk version of the raylib example "shaders_lights_bloom" (shaders/shaders_lights_bloom.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: eight coloured lights circling a cube, rendered into a texture, then drawn through a bloom and tone-mapping shader; the lights' positions and colours go to the shader as vec3 arrays with xt3d_SetShaderValueV.
-- Keys: none (the camera circles by itself).
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shaders_lights_bloom
--
-- Original example: raylib [shaders] example "shaders_lights_bloom"
--   Copyright (c) 2025 PanicTitan (@PanicTitan), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shaders lights bloom - Esc in the raylib window ends it"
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

constant kOrbital = 2   -- CAMERA_ORBITAL

local sCamera, sTarget, sView, sLight, sBloom, sCube, sFloor, sPosLoc, sColLoc, sViewLoc, sColors, sPositions

on xtExSetup
   xt3d_SetConfigFlags 32 + 64   -- FLAG_MSAA_4X_HINT | FLAG_VSYNC_HINT
   xt3d_InitWindow 800, 450, "raylib [shaders] example - lights bloom (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(0, 5, 9, 0, 0.5, 0, 0, 1, 0, 45, 0) into sCamera
   put xt3d_LoadRenderTexture(800, 450) into sTarget
   put xt3d_RenderTextureGetTexture(sTarget) into sView
   put xt3d_LoadShader(xtExResource("shaders/glsl330/lights_bloom.vs"), xtExResource("shaders/glsl330/lights_bloom.fs")) into sLight
   put xt3d_LoadShader("", xtExResource("shaders/glsl330/lights_bloom_post.fs")) into sBloom
   put xt3d_LoadModelFromMesh(xt3d_GenMeshCube(2, 2, 2)) into sCube
   put xt3d_LoadModelFromMesh(xt3d_GenMeshPlane(14, 14, 1, 1)) into sFloor
   xt3d_ModelSetMaterialShader sCube, 0, sLight
   xt3d_ModelSetMaterialShader sFloor, 0, sLight
   put xt3d_GetShaderLocation(sLight, "lightPositions") into sPosLoc
   put xt3d_GetShaderLocation(sLight, "lightColors") into sColLoc
   put xt3d_GetShaderLocation(sLight, "viewPos") into sViewLoc
   -- red, green, blue, yellow, magenta, cyan, orange, purple: one line a light, r,g,b from 0 to 1
   put "1,0.2,0.2" & cr & "0.2,1,0.3" & cr & "0.2,0.5,1" & cr & "1,0.8,0.1" & cr & "1,0.1,0.8" & cr \
         & "0.1,1,1" & cr & "1,0.4,0.1" & cr & "0.7,0.2,1" into sColors
   xt3d_SetShaderValueV sLight, sColLoc, 2, sColors   -- SHADER_UNIFORM_VEC3, 8 of them
end xtExSetup

on xtExUpdate
   local t, i, tAngle, tRadius, tHeight, tCam
   xt3d_UpdateCamera sCamera, kOrbital
   put xt3d_GetTime() into t
   put empty into sPositions
   repeat with i = 0 to 7
      put i / 8 * 2 * pi + t * 0.6 into tAngle
      put 4.2 + sin(t * 1.2 + i) * 0.4 into tRadius
      put 1 + sin(t * 1.8 + i) * 0.6 into tHeight
      put sin(tAngle) * tRadius & "," & tHeight & "," & cos(tAngle) * tRadius & cr after sPositions
   end repeat
   delete char -1 of sPositions
   xt3d_SetShaderValueV sLight, sPosLoc, 2, sPositions
   put xt3d_CameraGet(sCamera) into tCam
   xt3d_SetShaderValueFloats sLight, sViewLoc, 3, item 1 of tCam, item 2 of tCam, item 3 of tCam, 0
end xtExUpdate

on xtExDraw
   local i, tP, tC
   xt3d_BeginTextureMode sTarget
   xt3d_ClearBackground 12,12,18,255
   xt3d_BeginMode3D sCamera
   xt3d_DrawModel sCube, 0, 1, 0, 1, 130,130,130,255   -- GRAY
   xt3d_DrawModel sFloor, 0, 0, 0, 1, 80,80,80,255     -- DARKGRAY
   xt3d_DrawGrid 10, 1
   repeat with i = 1 to 8
      put line i of sPositions into tP
      put line i of sColors into tC
      xt3d_DrawSphere item 1 of tP, item 2 of tP, item 3 of tP, 0.15, \
            trunc(item 1 of tC * 255), trunc(item 2 of tC * 255), trunc(item 3 of tC * 255), 255
   end repeat
   xt3d_EndMode3D
   xt3d_EndTextureMode

   xt3d_ClearBackground 0,0,0,255   -- BLACK
   xt3d_BeginShaderMode sBloom
   xt3d_DrawTextureRec sView, 0, 0, 800, -450, 0, 0, 255,255,255,255   -- negative height: the right way up
   xt3d_EndShaderMode
   xt3d_DrawText "BALANCED MULTI-LIGHT + REINHARD TONE MAPPED BLOOM", 20, 20, 20, 0,228,48,255   -- GREEN
end xtExDraw

on xtExFree
   if sCube > 0 then xt3d_UnloadModel sCube
   if sFloor > 0 then xt3d_UnloadModel sFloor
   if sLight > 0 then xt3d_UnloadShader sLight
   if sBloom > 0 then xt3d_UnloadShader sBloom
   if sTarget > 0 then xt3d_UnloadRenderTexture sTarget
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sCube
   put 0 into sFloor
   put 0 into sLight
   put 0 into sBloom
   put 0 into sTarget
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
