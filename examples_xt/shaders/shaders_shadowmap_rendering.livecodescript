script "shaders_shadowmap_rendering"
-- ===========================================================================================
-- shaders_shadowmap_rendering: our xTalk version of the raylib example "shaders_shadowmap_rendering" (shaders/shaders_shadowmap_rendering.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: real-time shadows with a shadow map: the scene is drawn once from the light into a depth-only framebuffer (built from rlgl calls), then from the camera with a shader that reads that depth texture on texture slot 10; a walking robot and a cube throw shadows on a blue floor.
-- Keys: arrow keys turn the light; F saves a screenshot; the camera circles by itself.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shaders_shadowmap_rendering
--
-- Original example: raylib [shaders] example "shaders_shadowmap_rendering"
--   Copyright (c) 2023-2025 TheManTheMythTheGameDev (@TheManTheMythTheGameDev), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shaders shadowmap rendering - Esc in the raylib window ends it"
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
constant kRes = 1024   -- SHADOWMAP_RESOLUTION
constant kSlot = 10   -- texture slot for the shadow map (0 is taken by raylib's own textures)

local sCamera, sLightCam, sShader, sCube, sRobot, sAnims, sAnimFrames, sShadowMap, sShadowDepthId
local sLightDir, sLightDirLoc, sLightVPLoc, sShadowMapLoc, sViewLoc, sFrame

on xtExSetup
   local tLoc, tMats, i, tInfo
   xt3d_SetConfigFlags 32   -- FLAG_MSAA_4X_HINT
   xt3d_InitWindow 800, 450, "raylib [shaders] example - shadowmap rendering (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(10, 10, 10, 0, 0, 0, 0, 1, 0, 45, 0) into sCamera

   put xt3d_LoadShader(xtExResource("shaders/glsl330/shadowmap.vs"), xtExResource("shaders/glsl330/shadowmap.fs")) into sShader
   put xt3d_GetShaderLocation(sShader, "viewPos") into sViewLoc
   xt3d_ShaderSetLocation sShader, 11, sViewLoc   -- SHADER_LOC_VECTOR_VIEW
   put xtNormalize("0.35,-1,-0.35") into sLightDir
   put xt3d_GetShaderLocation(sShader, "lightDir") into sLightDirLoc
   xt3d_SetShaderValueFloats sShader, sLightDirLoc, 3, item 1 of sLightDir, item 2 of sLightDir, item 3 of sLightDir, 0
   xt3d_SetShaderValueFloats sShader, xt3d_GetShaderLocation(sShader, "lightColor"), 4, 1, 1, 1, 1   -- ColorNormalize(WHITE)
   xt3d_SetShaderValueFloats sShader, xt3d_GetShaderLocation(sShader, "ambient"), 4, 0.1, 0.1, 0.1, 1
   put xt3d_GetShaderLocation(sShader, "lightVP") into sLightVPLoc
   put xt3d_GetShaderLocation(sShader, "shadowMap") into sShadowMapLoc
   xt3d_SetShaderValueInt sShader, xt3d_GetShaderLocation(sShader, "shadowMapResolution"), kRes

   put xt3d_LoadModelFromMesh(xt3d_GenMeshCube(1, 1, 1)) into sCube
   xt3d_ModelSetMaterialShader sCube, 0, sShader
   put xt3d_LoadModel(xtExResource("models/robot.glb")) into sRobot
   put xt3d_ModelInfo(sRobot) into tInfo   -- meshCount,materialCount,boneCount
   repeat with i = 0 to item 2 of tInfo - 1
      xt3d_ModelSetMaterialShader sRobot, i, sShader
   end repeat
   put item 1 of xt3d_LoadModelAnimations(xtExResource("models/robot.glb")) into sAnims   -- the first animation
   put item 3 of xt3d_ModelAnimationInfo(sAnims) into sAnimFrames   -- keyframeCount

   put xtLoadShadowmapRenderTexture(kRes, kRes) into sShadowMap
   put item 1 of xt3d_TextureInfo(xt3d_RenderTextureGetDepth(sShadowMap)) into sShadowDepthId   -- shadowMap.depth.id

   -- an orthographic camera for a directional light
   put xt3d_CameraCreate(-15 * item 1 of sLightDir, -15 * item 2 of sLightDir, -15 * item 3 of sLightDir, \
         0, 0, 0, 0, 1, 0, 20, 1) into sLightCam   -- CAMERA_ORTHOGRAPHIC
   put 0 into sFrame
end xtExSetup

-- raylib's LoadShadowmapRenderTexture: a framebuffer with only a depth TEXTURE (no colour); texture.width and
-- height are still set, BeginTextureMode takes the viewport from them
function xtLoadShadowmapRenderTexture pW, pH
   local tFbo, tDepth
   put xt3d_rlLoadFramebuffer() into tFbo
   if tFbo is 0 then return 0
   xt3d_rlEnableFramebuffer tFbo
   put xt3d_rlLoadTextureDepth(pW, pH, false) into tDepth
   xt3d_rlFramebufferAttach tFbo, tDepth, 100, 100, 0   -- RL_ATTACHMENT_DEPTH, RL_ATTACHMENT_TEXTURE2D
   get xt3d_rlFramebufferComplete(tFbo)   -- raylib only logs the answer
   xt3d_rlDisableFramebuffer
   -- xt3d_UnloadRenderTexture: rlUnloadFramebuffer, which deletes the attached depth texture too
   return xt3d_RenderTextureFromIds(tFbo, 0, tDepth, pW, pH)
end xtLoadShadowmapRenderTexture

function xtNormalize pV
   local tLen
   put sqrt(item 1 of pV ^ 2 + item 2 of pV ^ 2 + item 3 of pV ^ 2) into tLen
   if tLen is 0 then return pV
   return item 1 of pV / tLen & "," & item 2 of pV / tLen & "," & item 3 of pV / tLen
end xtNormalize

-- raymath's MatrixMultiply(left, right): the 16 numbers m0..m15 as rows of 4 (m0 m1 m2 m3 / m4 ...)
function xtMatMul pL, pR
   local i, j, k, tSum, tOut
   repeat with i = 0 to 3
      repeat with j = 0 to 3
         put 0 into tSum
         repeat with k = 0 to 3
            add item (i * 4 + k + 1) of pL * item (k * 4 + j + 1) of pR to tSum
         end repeat
         put tSum & "," after tOut
      end repeat
   end repeat
   delete char -1 of tOut
   return tOut
end xtMatMul

on xtDrawScene
   xt3d_DrawModelEx sCube, 0, 0, 0, 0, 1, 0, 0, 10, 1, 10, 0,121,241,255   -- BLUE floor
   xt3d_DrawModelEx sCube, 1.5, 1, -1.5, 0, 1, 0, 0, 1, 1, 1, 255,255,255,255   -- WHITE
   xt3d_DrawModelEx sRobot, 0, 0.5, 0, 0, 1, 0, 0, 1, 1, 1, 230,41,55,255   -- RED
end xtDrawScene

on xtExUpdate
   local tDt, tCam, tView, tProj, m
   put xt3d_GetFrameTime() into tDt
   xt3d_UpdateCamera sCamera, kOrbital
   put xt3d_CameraGet(sCamera) into tCam
   xt3d_SetShaderValueFloats sShader, sViewLoc, 3, item 1 of tCam, item 2 of tCam, item 3 of tCam, 0

   add 1 to sFrame
   if sAnimFrames > 0 then put sFrame mod sAnimFrames into sFrame
   xt3d_UpdateModelAnimation sRobot, sAnims, sFrame

   -- 0.05 * 60 * deltaTime a frame, while the light stays within 0.6 of straight down
   if xt3d_IsKeyDown(263) and item 1 of sLightDir < 0.6 then add 3 * tDt to item 1 of sLightDir   -- KEY_LEFT
   if xt3d_IsKeyDown(262) and item 1 of sLightDir > -0.6 then subtract 3 * tDt from item 1 of sLightDir   -- KEY_RIGHT
   if xt3d_IsKeyDown(265) and item 3 of sLightDir < 0.6 then add 3 * tDt to item 3 of sLightDir   -- KEY_UP
   if xt3d_IsKeyDown(264) and item 3 of sLightDir > -0.6 then subtract 3 * tDt from item 3 of sLightDir   -- KEY_DOWN
   put xtNormalize(sLightDir) into sLightDir
   xt3d_CameraSet sLightCam, -15 * item 1 of sLightDir, -15 * item 2 of sLightDir, -15 * item 3 of sLightDir, \
         0, 0, 0, 0, 1, 0, 20, 1
   xt3d_SetShaderValueFloats sShader, sLightDirLoc, 3, item 1 of sLightDir, item 2 of sLightDir, item 3 of sLightDir, 0

   -- the scene seen from the light, depth only
   xt3d_BeginTextureMode sShadowMap
   xt3d_ClearBackground 255,255,255,255   -- WHITE
   xt3d_BeginMode3D sLightCam
   put xt3d_rlGetMatrixModelview() into tView
   put xt3d_rlGetMatrixProjection() into tProj
   xtDrawScene
   xt3d_EndMode3D
   xt3d_EndTextureMode
   put xtMatMul(tView, tProj) into m   -- lightViewProj
   xt3d_SetShaderValueMatrix sShader, sLightVPLoc, item 1 of m, item 2 of m, item 3 of m, item 4 of m, item 5 of m, \
         item 6 of m, item 7 of m, item 8 of m, item 9 of m, item 10 of m, item 11 of m, item 12 of m, item 13 of m, \
         item 14 of m, item 15 of m, item 16 of m
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   -- the shadow map's depth texture on slot 10, told to the shader's sampler shadowMap
   xt3d_rlEnableShader xt3d_ShaderGetId(sShader)
   xt3d_rlActiveTextureSlot kSlot
   xt3d_rlEnableTexture sShadowDepthId
   xt3d_rlSetUniform sShadowMapLoc, kSlot, 4   -- SHADER_UNIFORM_INT, count 1
   xt3d_BeginMode3D sCamera
   xtDrawScene
   xt3d_EndMode3D
   xt3d_rlActiveTextureSlot kSlot
   xt3d_rlDisableTexture
   xt3d_DrawText "Use the arrow keys to rotate the light!", 10, 10, 30, 230,41,55,255   -- RED
   xt3d_DrawText "Shadows in raylib using the shadowmapping algorithm!", 800 - 280, 450 - 20, 10, 130,130,130,255   -- GRAY
   if xt3d_IsKeyPressed(70) then xt3d_TakeScreenshot "shaders_shadowmap.png"   -- KEY_F
end xtExDraw

on xtExFree
   if sAnims > 0 then xt3d_UnloadModelAnimations sAnims
   if sShader > 0 then xt3d_UnloadShader sShader
   if sCube > 0 then xt3d_UnloadModel sCube
   if sRobot > 0 then xt3d_UnloadModel sRobot
   if sShadowMap > 0 then xt3d_UnloadRenderTexture sShadowMap
   if sCamera > 0 then xt3d_CameraFree sCamera
   if sLightCam > 0 then xt3d_CameraFree sLightCam
   put 0 into sAnims
   put 0 into sShader
   put 0 into sCube
   put 0 into sRobot
   put 0 into sShadowMap
   put 0 into sCamera
   put 0 into sLightCam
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
