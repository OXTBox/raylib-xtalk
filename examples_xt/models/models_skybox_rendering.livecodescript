script "models_skybox_rendering"
-- ===========================================================================================
-- models_skybox_rendering: our xTalk version of the raylib example "models_skybox_rendering" (models/models_skybox_rendering.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a skybox: a cube drawn around the camera with a cubemap texture (a cross-shaped picture cut into 6 faces), back faces and depth writes turned off (rlDisableBackfaceCulling, rlDisableDepthMask). H swaps to a panorama photo turned into a cubemap on the GPU by rlgl calls: a framebuffer, rlLoadTextureCubemap, and one rlLoadDrawCube per face (raylib's useHDR path).
-- Keys: W A S D and the mouse walk and look (first person); H swaps between the cross skybox and the panorama; drop one .png or .bmp on the raylib window: a cross picture (or, after H, a panorama) becomes the sky.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py models_skybox_rendering
--
-- Original example: raylib [models] example "models_skybox_rendering"
--   Copyright (c) 2017-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib models skybox rendering - Esc in the raylib window ends it"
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

local sCamera, sSkybox, sSkyShader, sCubemapShader, sCubemap, sUseHDR, sFileName

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [models] example - skybox rendering (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(1, 1, 1, 4, 1, 4, 0, 1, 0, 45, 0) into sCamera
   put xt3d_LoadModelFromMesh(xt3d_GenMeshCube(1, 1, 1)) into sSkybox
   put xt3d_LoadShader(xtExResource("shaders/glsl330/skybox.vs"), xtExResource("shaders/glsl330/skybox.fs")) into sSkyShader
   xt3d_ModelSetMaterialShader sSkybox, 0, sSkyShader
   xt3d_SetShaderValueInt sSkyShader, xt3d_GetShaderLocation(sSkyShader, "environmentMap"), 7   -- MATERIAL_MAP_CUBEMAP
   put xt3d_LoadShader(xtExResource("shaders/glsl330/cubemap.vs"), xtExResource("shaders/glsl330/cubemap.fs")) into sCubemapShader
   xt3d_SetShaderValueInt sCubemapShader, xt3d_GetShaderLocation(sCubemapShader, "equirectangularMap"), 0
   put false into sUseHDR
   xtLoadSkybox
   --xt3d_DisableCursor   -- (owner, 1 Dec: the mouse stays free)
end xtExSetup

-- the cubemap for the current choice: a PNG cross cut into faces, or the HDR panorama rendered into 6 faces
-- pPath: a dropped picture; empty = this example's own picture for the mode (H)
on xtLoadSkybox pPath
   local tImage, tPanorama
   if sCubemap > 0 then xt3d_UnloadTexture sCubemap
   if sUseHDR then
      -- raylib's dresden_square_2k.hdr as an 8-bit PNG (resources/dresden_square_1k.png.txt): the raylib 6.2
      -- build reads no .hdr files
      if pPath is empty then
         put xtExResource("dresden_square_1k.png") into sFileName
      else
         put pPath into sFileName
      end if
      put xt3d_LoadTexture(sFileName) into tPanorama
      put xtGenTextureCubemap(sCubemapShader, tPanorama, 1024, 7) into sCubemap   -- PIXELFORMAT_UNCOMPRESSED_R8G8B8A8
      xt3d_UnloadTexture tPanorama
   else
      if pPath is empty then
         put xtExResource("skybox.png") into sFileName
      else
         put pPath into sFileName
      end if
      put xt3d_LoadImage(sFileName) into tImage
      put xt3d_LoadTextureCubemap(tImage, 0) into sCubemap   -- CUBEMAP_LAYOUT_AUTO_DETECT
      xt3d_UnloadImage tImage
   end if
   xt3d_ModelSetMaterialTexture sSkybox, 0, 7, sCubemap   -- MATERIAL_MAP_CUBEMAP
   -- the rendered cubemap comes out upside down (raylib sets vflipped); doGamma stays off, the PNG already has
   -- its gamma (raylib's .hdr is linear and sets doGamma too)
   xt3d_SetShaderValueInt sSkyShader, xt3d_GetShaderLocation(sSkyShader, "doGamma"), 0
   if sUseHDR then
      xt3d_SetShaderValueInt sSkyShader, xt3d_GetShaderLocation(sSkyShader, "vflipped"), 1
   else
      xt3d_SetShaderValueInt sSkyShader, xt3d_GetShaderLocation(sSkyShader, "vflipped"), 0
   end if
end xtLoadSkybox

-- raylib's GenTextureCubemap: draw the panorama 6 times, once into each cubemap face, with a shader that maps
-- each direction to its spot on the panorama. Answers a texture handle that owns the cubemap.
function xtGenTextureCubemap pShader, pPanorama, pSize, pFormat
   local tRbo, tCube, tFbo, tNear, tFar, tFN, tViewLoc, tTarget, tUp, i, m
   xt3d_rlDisableBackfaceCulling   -- we draw inside the cube
   put xt3d_rlLoadTextureDepth(pSize, pSize, true) into tRbo
   put xt3d_rlLoadTextureCubemap(pSize, pFormat, 1) into tCube
   put xt3d_rlLoadFramebuffer() into tFbo
   xt3d_rlFramebufferAttach tFbo, tRbo, 100, 200, 0   -- RL_ATTACHMENT_DEPTH, RL_ATTACHMENT_RENDERBUFFER
   xt3d_rlFramebufferAttach tFbo, tCube, 0, 0, 0   -- COLOR_CHANNEL0, RL_ATTACHMENT_CUBEMAP_POSITIVE_X
   get xt3d_rlFramebufferComplete(tFbo)   -- raylib only logs the answer

   xt3d_rlEnableShader xt3d_ShaderGetId(pShader)
   -- MatrixPerspective(90 degrees, aspect 1, near, far): top = right = near
   put xt3d_rlGetCullDistanceNear() into tNear
   put xt3d_rlGetCullDistanceFar() into tFar
   put tFar - tNear into tFN
   if tFN <= 0 then put 1 into tFN   -- 0 only with no window (raylib's are 0.05 and 4000)
   -- shader.locs[SHADER_LOC_MATRIX_PROJECTION] / [VIEW]: raylib found them as matProjection / matView
   xt3d_rlSetUniformMatrix xt3d_GetShaderLocation(pShader, "matProjection"), 1, 0, 0, 0, 0, 1, 0, 0, \
         0, 0, -(tFar + tNear) / tFN, -1, 0, 0, -(tFar * tNear * 2) / tFN, 0
   put xt3d_GetShaderLocation(pShader, "matView") into tViewLoc
   put "1,0,0|-1,0,0|0,1,0|0,-1,0|0,0,1|0,0,-1" into tTarget   -- +X -X +Y -Y +Z -Z
   put "0,-1,0|0,-1,0|0,0,1|0,0,-1|0,-1,0|0,-1,0" into tUp

   xt3d_rlViewport 0, 0, pSize, pSize
   xt3d_rlActiveTextureSlot 0
   xt3d_rlEnableTexture item 1 of xt3d_TextureInfo(pPanorama)   -- panorama.id
   set the itemDelimiter to "|"
   repeat with i = 1 to 6
      put xtLookAt("0,0,0", item i of tTarget, item i of tUp) into m
      xtSetViewMatrix tViewLoc, m
      -- this attach enables, attaches and disables the fbo, so it is enabled again after
      xt3d_rlFramebufferAttach tFbo, tCube, 0, i - 1, 0   -- the face RL_ATTACHMENT_CUBEMAP_POSITIVE_X + i
      xt3d_rlEnableFramebuffer tFbo
      xt3d_rlClearScreenBuffers
      xt3d_rlLoadDrawCube
   end repeat
   set the itemDelimiter to comma

   xt3d_rlDisableShader
   xt3d_rlDisableTexture
   xt3d_rlDisableFramebuffer
   xt3d_rlUnloadFramebuffer tFbo   -- and its depth renderbuffer
   xt3d_rlViewport 0, 0, xt3d_rlGetFramebufferWidth(), xt3d_rlGetFramebufferHeight()
   xt3d_rlEnableBackfaceCulling
   return xt3d_TextureFromId(tCube, pSize, pSize, 1, pFormat)   -- UnloadTexture frees the cubemap
end xtGenTextureCubemap

on xtSetViewMatrix pLoc, m
   set the itemDelimiter to comma
   xt3d_rlSetUniformMatrix pLoc, item 1 of m, item 2 of m, item 3 of m, item 4 of m, item 5 of m, item 6 of m, \
         item 7 of m, item 8 of m, item 9 of m, item 10 of m, item 11 of m, item 12 of m, item 13 of m, item 14 of m, \
         item 15 of m, item 16 of m
end xtSetViewMatrix

function xtSub a, b
   return item 1 of a - item 1 of b & "," & item 2 of a - item 2 of b & "," & item 3 of a - item 3 of b
end xtSub

function xtDot a, b
   return item 1 of a * item 1 of b + item 2 of a * item 2 of b + item 3 of a * item 3 of b
end xtDot

function xtNorm a
   local tLen
   put sqrt(xtDot(a, a)) into tLen
   if tLen = 0 then return a
   return item 1 of a / tLen & "," & item 2 of a / tLen & "," & item 3 of a / tLen
end xtNorm

function xtCross a, b
   return item 2 of a * item 3 of b - item 3 of a * item 2 of b & "," & \
          item 3 of a * item 1 of b - item 1 of a * item 3 of b & "," & \
          item 1 of a * item 2 of b - item 2 of a * item 1 of b
end xtCross

-- raymath's MatrixLookAt as m0..m15
function xtLookAt pEye, pAt, pUp
   local vz, vx, vy
   set the itemDelimiter to comma
   put xtNorm(xtSub(pEye, pAt)) into vz
   put xtNorm(xtCross(pUp, vz)) into vx
   put xtCross(vz, vx) into vy
   return item 1 of vx & "," & item 1 of vy & "," & item 1 of vz & ",0," & \
          item 2 of vx & "," & item 2 of vy & "," & item 2 of vz & ",0," & \
          item 3 of vx & "," & item 3 of vy & "," & item 3 of vz & ",0," & \
          -xtDot(vx, pEye) & "," & -xtDot(vy, pEye) & "," & -xtDot(vz, pEye) & ",1"
end xtLookAt

on xtExUpdate
   local tPaths
   xt3d_UpdateCamera sCamera, kFirstPerson
   if xt3d_IsKeyPressed(72) then   -- KEY_H
      put not sUseHDR into sUseHDR
      xtLoadSkybox
   end if
   if xt3d_IsFileDropped() then
      put xt3d_LoadDroppedFiles() into tPaths
      -- one file only, as raylib's C; its list is .png;.jpg;.hdr;.bmp;.tga, but raylib 6.2 as built (its default
      -- config) reads no .jpg, .hdr or .tga (measured 1 Dec: a .tga gives "Data format not supported")
      if the number of lines of tPaths = 1 and xt3d_IsFileExtension(tPaths, ".png;.bmp") then xtLoadSkybox tPaths
   end if
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   -- we are inside the cube: no back-face culling, and the sky writes no depth
   xt3d_rlDisableBackfaceCulling
   xt3d_rlDisableDepthMask
   xt3d_DrawModel sSkybox, 0, 0, 0, 1, 255,255,255,255
   xt3d_rlEnableBackfaceCulling
   xt3d_rlEnableDepthMask
   xt3d_DrawGrid 10, 1
   xt3d_EndMode3D
   if sUseHDR then
      xt3d_DrawText "Panorama image from hdrihaven.com: " & xt3d_GetFileName(sFileName), 10, 450 - 20, 10, 0,0,0,255
   else
      xt3d_DrawText ": " & xt3d_GetFileName(sFileName), 10, 450 - 20, 10, 0,0,0,255   -- BLACK
   end if
   xt3d_DrawFPS 10, 10
end xtExDraw

on xtExFree
   if sSkyShader > 0 then xt3d_UnloadShader sSkyShader
   if sCubemap > 0 then xt3d_UnloadTexture sCubemap
   if sSkybox > 0 then xt3d_UnloadModel sSkybox
   if sCubemapShader > 0 then xt3d_UnloadShader sCubemapShader
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sSkyShader
   put 0 into sCubemap
   put 0 into sSkybox
   put 0 into sCubemapShader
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
