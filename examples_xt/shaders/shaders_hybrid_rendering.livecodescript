script "shaders_hybrid_rendering"
-- ===========================================================================================
-- shaders_hybrid_rendering: our xTalk version of the raylib example "shaders_hybrid_rendering" (shaders/shaders_hybrid_rendering.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: ray marching and ordinary drawing in one picture: a shader ray-marches shapes over the whole screen and writes their depth, then cubes and a grid are drawn into the same depth buffer and cut into them correctly (a render texture with a depth TEXTURE built from rlgl calls; rlEnableDepthTest by hand).
-- Keys: none: the camera circles by itself.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shaders_hybrid_rendering
--
-- Original example: raylib [shaders] example "shaders_hybrid_rendering"
--   Copyright (c) 2022-2025 Buğra Alptekin Sarı (@BugraAlptekinSari), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shaders hybrid rendering - Esc in the raylib window ends it"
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

local sCamera, sTarget, sTexture, sMarch, sRaster, sCamPosLoc, sCamDirLoc, sCamDist

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shaders] example - hybrid rendering (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_LoadShader("", xtExResource("shaders/glsl330/hybrid_raymarch.fs")) into sMarch
   put xt3d_LoadShader("", xtExResource("shaders/glsl330/hybrid_raster.fs")) into sRaster
   put xt3d_GetShaderLocation(sMarch, "camPos") into sCamPosLoc
   put xt3d_GetShaderLocation(sMarch, "camDir") into sCamDirLoc
   xt3d_SetShaderValueFloats sMarch, xt3d_GetShaderLocation(sMarch, "screenCenter"), 2, 400, 225, 0, 0
   put xtLoadRenderTextureDepthTex(800, 450) into sTarget
   put xt3d_RenderTextureGetTexture(sTarget) into sTexture   -- borrowed: freed with the render texture
   put xt3d_CameraCreate(0.5, 1, 1.5, 0, 0.5, 0, 0, 1, 0, 45, 0) into sCamera
   put 1 / tan(45 * 0.5 * pi / 180) into sCamDist   -- 1 / tan(fovy / 2)
end xtExSetup

-- raylib's LoadRenderTextureDepthTex: a framebuffer with a colour texture and a depth TEXTURE (raylib's own
-- LoadRenderTexture gives a depth renderbuffer, which a shader cannot read or write as a texture)
function xtLoadRenderTextureDepthTex pW, pH
   local tFbo, tColor, tDepth
   put xt3d_rlLoadFramebuffer() into tFbo   -- an empty framebuffer
   if tFbo is 0 then return 0
   xt3d_rlEnableFramebuffer tFbo
   put xt3d_rlLoadTexture(pW, pH, 7, 1) into tColor   -- PIXELFORMAT_UNCOMPRESSED_R8G8B8A8, no data
   put xt3d_rlLoadTextureDepth(pW, pH, false) into tDepth   -- a texture, not a renderbuffer
   xt3d_rlFramebufferAttach tFbo, tColor, 0, 100, 0   -- RL_ATTACHMENT_COLOR_CHANNEL0, RL_ATTACHMENT_TEXTURE2D
   xt3d_rlFramebufferAttach tFbo, tDepth, 100, 100, 0   -- RL_ATTACHMENT_DEPTH, RL_ATTACHMENT_TEXTURE2D
   get xt3d_rlFramebufferComplete(tFbo)   -- raylib only logs the answer
   xt3d_rlDisableFramebuffer
   -- one handle for the three GL ids; xt3d_UnloadRenderTexture frees all of them (raylib's
   -- UnloadRenderTextureDepthTex: rlUnloadTexture colour, depth, rlUnloadFramebuffer)
   return xt3d_RenderTextureFromIds(tFbo, tColor, tDepth, pW, pH)
end xtLoadRenderTextureDepthTex

on xtExUpdate
   local tCam, tDX, tDY, tDZ, tLen
   xt3d_UpdateCamera sCamera, kOrbital
   put xt3d_CameraGet(sCamera) into tCam   -- px,py,pz,tx,ty,tz,...
   xt3d_SetShaderValueFloats sMarch, sCamPosLoc, 3, item 1 of tCam, item 2 of tCam, item 3 of tCam, 0
   -- camDir = Vector3Scale(Vector3Normalize(target - position), camDist)
   put item 4 of tCam - item 1 of tCam into tDX
   put item 5 of tCam - item 2 of tCam into tDY
   put item 6 of tCam - item 3 of tCam into tDZ
   put sqrt(tDX * tDX + tDY * tDY + tDZ * tDZ) into tLen
   if tLen > 0 then
      xt3d_SetShaderValueFloats sMarch, sCamDirLoc, 3, tDX / tLen * sCamDist, tDY / tLen * sCamDist, tDZ / tLen * sCamDist, 0
   end if

   xt3d_BeginTextureMode sTarget
   xt3d_ClearBackground 255,255,255,255   -- WHITE
   xt3d_rlEnableDepthTest   -- by hand: two ways of drawing share one depth buffer
   xt3d_BeginShaderMode sMarch
   xt3d_DrawRectangleRec 0, 0, 800, 450, 255,255,255,255
   xt3d_EndShaderMode
   xt3d_BeginMode3D sCamera
   xt3d_BeginShaderMode sRaster
   xt3d_DrawCubeWiresV 0, 0.5, 1, 1, 1, 1, 230,41,55,255   -- RED
   xt3d_DrawCubeV 0, 0.5, 1, 1, 1, 1, 200,122,255,255   -- PURPLE
   xt3d_DrawCubeWiresV 0, 0.5, -1, 1, 1, 1, 0,117,44,255   -- DARKGREEN
   xt3d_DrawCubeV 0, 0.5, -1, 1, 1, 1, 253,249,0,255   -- YELLOW
   xt3d_DrawGrid 10, 1
   xt3d_EndShaderMode
   xt3d_EndMode3D
   xt3d_EndTextureMode
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawTextureRec sTexture, 0, 0, 800, -450, 0, 0, 255,255,255,255   -- upright: negative source height
   xt3d_DrawFPS 10, 10
end xtExDraw

on xtExFree
   if sTarget > 0 then xt3d_UnloadRenderTexture sTarget
   if sMarch > 0 then xt3d_UnloadShader sMarch
   if sRaster > 0 then xt3d_UnloadShader sRaster
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sTarget
   put 0 into sMarch
   put 0 into sRaster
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
