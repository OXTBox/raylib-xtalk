script "shaders_normalmap_rendering"
-- ===========================================================================================
-- shaders_normalmap_rendering: our xTalk version of the raylib example "shaders_normalmap_rendering" (shaders/shaders_normalmap_rendering.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a normal map giving flat tiles bumps under a moving point light; the normal map reaches the shader through shader.locs[] (set with xt3d_ShaderSetLocation).
-- Keys: W A S D move the light, Up / Down change the specular exponent, N switches the normal map on and off.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shaders_normalmap_rendering
--
-- Original example: raylib [shaders] example "shaders_normalmap_rendering"
--   Copyright (c) 2025 Jeremy Montgomery (@Sir_Irk) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shaders normalmap rendering - Esc in the raylib window ends it"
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

local sCamera, sShader, sPlane, sDiffuse, sNormal, sViewLoc, sLightLoc, sSpecLoc, sUseLoc, sLight, sSpec, sUse

on xtExSetup
   xt3d_SetConfigFlags 32   -- FLAG_MSAA_4X_HINT
   xt3d_InitWindow 800, 450, "raylib [shaders] example - normalmap rendering (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(0, 2, -4, 0, 0, 0, 0, 1, 0, 45, 0) into sCamera
   put xt3d_LoadShader(xtExResource("shaders/glsl330/normalmap.vs"), xtExResource("shaders/glsl330/normalmap.fs")) into sShader
   xt3d_ShaderSetLocation sShader, 17, xt3d_GetShaderLocation(sShader, "normalMap")   -- SHADER_LOC_MAP_NORMAL
   put xt3d_GetShaderLocation(sShader, "viewPos") into sViewLoc
   xt3d_ShaderSetLocation sShader, 11, sViewLoc                                       -- SHADER_LOC_VECTOR_VIEW
   put "0,1,0" into sLight
   put xt3d_GetShaderLocation(sShader, "lightPos") into sLightLoc

   put xt3d_LoadModel(xtExResource("models/plane.glb")) into sPlane
   xt3d_ModelSetMaterialShader sPlane, 0, sShader
   put xt3d_LoadTexture(xtExResource("tiles_diffuse.png")) into sDiffuse
   put xt3d_LoadTexture(xtExResource("tiles_normal.png")) into sNormal
   xt3d_GenTextureMipmaps sDiffuse
   xt3d_GenTextureMipmaps sNormal
   xt3d_SetTextureFilter sDiffuse, 2   -- TEXTURE_FILTER_TRILINEAR
   xt3d_SetTextureFilter sNormal, 2
   xt3d_ModelSetMaterialTexture sPlane, 0, 0, sDiffuse   -- MATERIAL_MAP_DIFFUSE
   xt3d_ModelSetMaterialTexture sPlane, 0, 2, sNormal    -- MATERIAL_MAP_NORMAL

   put 8 into sSpec
   put xt3d_GetShaderLocation(sShader, "specularExponent") into sSpecLoc
   put 1 into sUse
   put xt3d_GetShaderLocation(sShader, "useNormalMap") into sUseLoc
end xtExSetup

on xtExUpdate
   local dx, dz, tLen, tStep, tCam, a, c, s
   put 0 into dx
   put 0 into dz
   if xt3d_IsKeyDown(87) then add 1 to dz        -- W
   if xt3d_IsKeyDown(83) then subtract 1 from dz -- S
   if xt3d_IsKeyDown(68) then subtract 1 from dx -- D
   if xt3d_IsKeyDown(65) then add 1 to dx        -- A
   put sqrt(dx * dx + dz * dz) into tLen         -- Vector3Normalize (a zero vector stays zero)
   if tLen > 0 then
      put xt3d_GetFrameTime() * 3 / tLen into tStep
      put item 1 of sLight + dx * tStep into item 1 of sLight
      put item 3 of sLight + dz * tStep into item 3 of sLight
   end if
   if xt3d_IsKeyDown(265) then put min(128, max(2, sSpec + 40 * xt3d_GetFrameTime())) into sSpec   -- KEY_UP
   if xt3d_IsKeyDown(264) then put min(128, max(2, sSpec - 40 * xt3d_GetFrameTime())) into sSpec   -- KEY_DOWN
   if xt3d_IsKeyPressed(78) then put 1 - sUse into sUse   -- N

   -- plane.transform = MatrixRotateY(GetTime()*0.5)
   put xt3d_GetTime() * 0.5 into a
   put cos(a) into c
   put sin(a) into s
   xt3d_ModelSetTransform sPlane, c, 0, -s, 0, 0, 1, 0, 0, s, 0, c, 0, 0, 0, 0, 1

   xt3d_SetShaderValueFloats sShader, sLightLoc, 3, item 1 of sLight, item 2 of sLight, item 3 of sLight, 0
   put xt3d_CameraGet(sCamera) into tCam
   xt3d_SetShaderValueFloats sShader, sViewLoc, 3, item 1 of tCam, item 2 of tCam, item 3 of tCam, 0
   xt3d_SetShaderValueFloats sShader, sSpecLoc, 1, sSpec, 0, 0, 0
   xt3d_SetShaderValueInt sShader, sUseLoc, sUse
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xt3d_BeginShaderMode sShader
   xt3d_DrawModel sPlane, 0, 0, 0, 2, 255,255,255,255
   xt3d_EndShaderMode
   xt3d_DrawSphereWires item 1 of sLight, item 2 of sLight, item 3 of sLight, 0.2, 8, 8, 255,161,0,255   -- ORANGE
   xt3d_EndMode3D
   if sUse = 1 then
      xt3d_DrawText "Use key [N] to toggle normal map: On", 10, 10, 10, 0,117,44,255   -- DARKGREEN
   else
      xt3d_DrawText "Use key [N] to toggle normal map: Off", 10, 10, 10, 230,41,55,255   -- RED
   end if
   xt3d_DrawText "Use keys [W][A][S][D] to move the light", 10, 10 + 24, 10, 0,0,0,255   -- BLACK
   xt3d_DrawText "Use keys [Up][Down] to change specular exponent", 10, 10 + 48, 10, 0,0,0,255
   xt3d_DrawText format("Specular Exponent: %.2f", sSpec), 10, 10 + 72, 10, 0,121,241,255   -- BLUE
   xt3d_DrawFPS 800 - 90, 10
end xtExDraw

on xtExFree
   if sPlane > 0 then xt3d_UnloadModel sPlane
   if sDiffuse > 0 then xt3d_UnloadTexture sDiffuse
   if sNormal > 0 then xt3d_UnloadTexture sNormal
   if sShader > 0 then xt3d_UnloadShader sShader
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sPlane
   put 0 into sDiffuse
   put 0 into sNormal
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
