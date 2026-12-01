script "shaders_lightmap_rendering"
-- ===========================================================================================
-- shaders_lightmap_rendering: our xTalk version of the raylib example "shaders_lightmap_rendering" (shaders/shaders_lightmap_rendering.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a lightmap: three coloured glows are painted once into a small 16 x 16 render texture, and a textured floor is lit by it through a second set of texture coordinates (texcoords2), added to the mesh with rlgl vertex-buffer calls (rlLoadVertexBuffer, rlEnableVertexArray, rlSetVertexAttribute). The lightmap itself shows top right.
-- Keys: none: the camera circles by itself.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shaders_lightmap_rendering
--
-- Original example: raylib [shaders] example "shaders_lightmap_rendering"
--   Copyright (c) 2019-2025 Jussi Viitala (@nullstare) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shaders lightmap rendering - Esc in the raylib window ends it"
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
constant kMap = 16   -- MAP_SIZE

local sCamera, sMesh, sShader, sTexCubic, sTexLight, sLightmap, sLightTex, sMaterial

on xtExSetup
   local tVbo
   xt3d_SetConfigFlags 32   -- FLAG_MSAA_4X_HINT
   xt3d_InitWindow 800, 450, "raylib [shaders] example - lightmap rendering (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(4, 6, 8, 0, 0, 0, 0, 1, 0, 45, 0) into sCamera

   put xt3d_GenMeshPlane(kMap, kMap, 1, 1) into sMesh
   -- a second set of texture coordinates, one u,v per vertex, as a new vertex buffer on attribute 5
   -- (RL_DEFAULT_SHADER_ATTRIB_LOCATION_TEXCOORD2) of the mesh's vertex array
   put xt3d_rlLoadVertexBuffer("0,0, 1,0, 0,1, 1,1", false) into tVbo
   -- kept in mesh.vboId[5] so UnloadMesh frees it (raylib's C writes slot 2 here, where the normals buffer is)
   xt3d_MeshSetVboId sMesh, 5, tVbo
   get xt3d_rlEnableVertexArray(xt3d_MeshGetVaoId(sMesh))
   xt3d_rlSetVertexAttribute 5, 2, 5126, false, 0, 0   -- 2 floats a vertex, RL_FLOAT
   xt3d_rlEnableVertexAttribute 5
   xt3d_rlDisableVertexArray

   put xt3d_LoadShader(xtExResource("shaders/glsl330/lightmap.vs"), xtExResource("shaders/glsl330/lightmap.fs")) into sShader
   put xt3d_LoadTexture(xtExResource("cubicmap_atlas.png")) into sTexCubic
   put xt3d_LoadTexture(xtExResource("spark_flame.png")) into sTexLight
   xt3d_GenTextureMipmaps sTexCubic
   xt3d_SetTextureFilter sTexCubic, 2   -- TEXTURE_FILTER_TRILINEAR

   put xt3d_LoadRenderTexture(kMap, kMap) into sLightmap
   put xt3d_RenderTextureGetTexture(sLightmap) into sLightTex   -- borrowed: freed with the render texture
   put xt3d_LoadMaterialDefault() into sMaterial
   xt3d_MaterialSetShader sMaterial, sShader
   xt3d_SetMaterialTexture sMaterial, 0, sTexCubic   -- MATERIAL_MAP_ALBEDO
   xt3d_SetMaterialTexture sMaterial, 1, sLightTex   -- MATERIAL_MAP_METALNESS: the lightmap

   -- paint the lightmap once: three glows added together
   xt3d_BeginTextureMode sLightmap
   xt3d_ClearBackground 0,0,0,255   -- BLACK
   xt3d_BeginBlendMode 1   -- BLEND_ADDITIVE
   xtGlow 0, 0, 2 * kMap, 2 * kMap, kMap, kMap, "230,41,55,255"   -- RED
   xtGlow kMap * 0.8, kMap / 2, 2 * kMap, 2 * kMap, kMap, kMap, "0,121,241,255"   -- BLUE
   xtGlow kMap * 0.8, kMap * 0.8, kMap, kMap, kMap / 2, kMap / 2, "0,228,48,255"   -- GREEN
   xt3d_BeginBlendMode 0   -- BLEND_ALPHA
   xt3d_EndTextureMode
   xt3d_GenTextureMipmaps sLightTex
   xt3d_SetTextureFilter sLightTex, 2
end xtExSetup

-- the spark texture stretched over a rectangle, turning around its origin (DrawTexturePro, rotation 0)
on xtGlow pX, pY, pW, pH, pOX, pOY, pColor
   local tInfo
   put xt3d_TextureInfo(sTexLight) into tInfo   -- id,width,height,...
   xt3d_DrawTexturePro sTexLight, 0, 0, item 2 of tInfo, item 3 of tInfo, pX, pY, pW, pH, pOX, pOY, 0, \
         item 1 of pColor, item 2 of pColor, item 3 of pColor, item 4 of pColor
end xtGlow

on xtExUpdate
   xt3d_UpdateCamera sCamera, kOrbital
end xtExUpdate

on xtExDraw
   local tW
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xt3d_DrawMesh sMesh, sMaterial, 1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1   -- MatrixIdentity()
   xt3d_EndMode3D
   put xt3d_GetRenderWidth() into tW
   xt3d_DrawTexturePro sLightTex, 0, 0, -kMap, -kMap, tW - kMap * 8 - 10, 10, kMap * 8, kMap * 8, 0, 0, 0, \
         255,255,255,255
   xt3d_DrawText format("LIGHTMAP: %dx%d pixels", kMap, kMap), tW - 130, 20 + kMap * 8, 10, 0,228,48,255   -- GREEN
   xt3d_DrawFPS 10, 10
end xtExDraw

on xtExFree
   if sMesh > 0 then xt3d_UnloadMesh sMesh   -- frees the texcoords2 buffer too (vboId[5])
   if sShader > 0 then xt3d_UnloadShader sShader
   if sTexCubic > 0 then xt3d_UnloadTexture sTexCubic
   if sTexLight > 0 then xt3d_UnloadTexture sTexLight
   if sLightmap > 0 then xt3d_UnloadRenderTexture sLightmap
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sMesh
   put 0 into sShader
   put 0 into sTexCubic
   put 0 into sTexLight
   put 0 into sLightmap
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
