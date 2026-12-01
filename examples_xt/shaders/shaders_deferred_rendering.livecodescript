script "shaders_deferred_rendering"
-- ===========================================================================================
-- shaders_deferred_rendering: our xTalk version of the raylib example "shaders_deferred_rendering" (shaders/shaders_deferred_rendering.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: deferred shading: the scene is drawn once into a G-buffer (three textures in one framebuffer, position, normal and colour, built from rlgl calls), then one full-screen quad lights it with four point lights; the depth is copied back with rlBlitFramebuffer so the light spheres sit in the scene. Keys 1-3 show the G-buffer textures themselves.
-- Keys: Y R G B turn the four lights on and off; 1 2 3 4 show position, normal, colour, final picture; the camera circles by itself.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shaders_deferred_rendering
--
-- Original example: raylib [shaders] example "shaders_deferred_rendering"
--   Copyright (c) 2023-2025 Justin Andreas Lacoste (@27justin), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shaders deferred rendering - Esc in the raylib window ends it"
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
-------------------------------------------------------------------------- raylib's rlights.h, in xTalk

-- raylib's lighting examples share rlights.h: up to four lights a shader reads as lights[0..3] (enabled, type,
-- position, target, colour). The same here: xtLightCreate answers the light's number (1..4, 0 when four exist);
-- change sLights[n]["enabled"] / ["position"] / ["target"] / ["color"] and call xtLightUpdate to send them.
-- Positions and targets are "x,y,z", colours "r,g,b,a" (0-255). Types: 0 directional, 1 point (LIGHT_...).
-- tools/make_example_xt.py adds this part to an example that calls xtLight...

local sLights, sLightCount

function xtLightCreate pType, pPos, pTarget, pColor, pShader
   local n
   if sLightCount is empty then put 0 into sLightCount
   if sLightCount >= 4 then return 0   -- MAX_LIGHTS
   put sLightCount + 1 into n
   put true into sLights[n]["enabled"]
   put pType into sLights[n]["type"]
   put pPos into sLights[n]["position"]
   put pTarget into sLights[n]["target"]
   put pColor into sLights[n]["color"]
   put xt3d_GetShaderLocation(pShader, "lights[" & sLightCount & "].enabled") into sLights[n]["enabledLoc"]
   put xt3d_GetShaderLocation(pShader, "lights[" & sLightCount & "].type") into sLights[n]["typeLoc"]
   put xt3d_GetShaderLocation(pShader, "lights[" & sLightCount & "].position") into sLights[n]["positionLoc"]
   put xt3d_GetShaderLocation(pShader, "lights[" & sLightCount & "].target") into sLights[n]["targetLoc"]
   put xt3d_GetShaderLocation(pShader, "lights[" & sLightCount & "].color") into sLights[n]["colorLoc"]
   xtLightUpdate pShader, n
   put n into sLightCount
   return n
end xtLightCreate

-- UpdateLightValues: send one light's values to the shader
command xtLightUpdate pShader, n
   local tP, tT, tC
   if sLights[n]["enabled"] is true then
      xt3d_SetShaderValueInt pShader, sLights[n]["enabledLoc"], 1
   else
      xt3d_SetShaderValueInt pShader, sLights[n]["enabledLoc"], 0
   end if
   xt3d_SetShaderValueInt pShader, sLights[n]["typeLoc"], sLights[n]["type"]
   put sLights[n]["position"] into tP
   xt3d_SetShaderValueFloats pShader, sLights[n]["positionLoc"], 3, item 1 of tP, item 2 of tP, item 3 of tP, 0
   put sLights[n]["target"] into tT
   xt3d_SetShaderValueFloats pShader, sLights[n]["targetLoc"], 3, item 1 of tT, item 2 of tT, item 3 of tT, 0
   put sLights[n]["color"] into tC
   xt3d_SetShaderValueFloats pShader, sLights[n]["colorLoc"], 4, item 1 of tC / 255, item 2 of tC / 255, item 3 of tC / 255, item 4 of tC / 255
end xtLightUpdate

-- a new run starts with no lights (raylib's lightsCount lives as long as the program)
command xtLightsReset
   put empty into sLights
   put 0 into sLightCount
end xtLightsReset


constant kOrbital = 2   -- CAMERA_ORBITAL
constant kW = 800
constant kH = 450
constant kCubes = 30   -- MAX_CUBES

local sCamera, sPlane, sCube, sGShader, sDShader, sViewLoc, sMode
local sFbo, sPosTex, sNormTex, sAlbedoTex, sPosView, sNormView, sAlbedoView, sCubePos, sCubeRot

on xtExSetup
   local i, tId
   xt3d_InitWindow kW, kH, "raylib [shaders] example - deferred rendering (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(5, 4, 5, 0, 1, 0, 0, 1, 0, 60, 0) into sCamera
   put xt3d_LoadModelFromMesh(xt3d_GenMeshPlane(10, 10, 3, 3)) into sPlane
   put xt3d_LoadModelFromMesh(xt3d_GenMeshCube(2, 2, 2)) into sCube
   put xt3d_LoadShader(xtExResource("shaders/glsl330/gbuffer.vs"), xtExResource("shaders/glsl330/gbuffer.fs")) into sGShader
   put xt3d_LoadShader(xtExResource("shaders/glsl330/deferred_shading.vs"), \
         xtExResource("shaders/glsl330/deferred_shading.fs")) into sDShader
   put xt3d_GetShaderLocation(sDShader, "viewPosition") into sViewLoc
   xt3d_ShaderSetLocation sDShader, 11, sViewLoc   -- SHADER_LOC_VECTOR_VIEW

   -- the G-buffer: one framebuffer, three colour textures and a depth renderbuffer
   put xt3d_rlLoadFramebuffer() into sFbo
   xt3d_rlEnableFramebuffer sFbo
   put xt3d_rlLoadTexture(kW, kH, 12, 1) into sPosTex   -- RL_PIXELFORMAT_UNCOMPRESSED_R16G16B16 (half floats)
   put xt3d_rlLoadTexture(kW, kH, 12, 1) into sNormTex
   put xt3d_rlLoadTexture(kW, kH, 7, 1) into sAlbedoTex   -- RL_PIXELFORMAT_UNCOMPRESSED_R8G8B8A8
   xt3d_rlActiveDrawBuffers 3
   xt3d_rlFramebufferAttach sFbo, sPosTex, 0, 100, 0   -- COLOR_CHANNEL0, TEXTURE2D
   xt3d_rlFramebufferAttach sFbo, sNormTex, 1, 100, 0   -- COLOR_CHANNEL1
   xt3d_rlFramebufferAttach sFbo, sAlbedoTex, 2, 100, 0   -- COLOR_CHANNEL2
   xt3d_rlFramebufferAttach sFbo, xt3d_rlLoadTextureDepth(kW, kH, true), 100, 200, 0   -- DEPTH, RENDERBUFFER
   get xt3d_rlFramebufferComplete(sFbo)   -- raylib only logs the answer

   -- the lighting shader reads the three textures from slots 0, 1, 2
   put xt3d_ShaderGetId(sDShader) into tId
   xt3d_rlEnableShader tId
   xt3d_SetShaderValueInt sDShader, xt3d_rlGetLocationUniform(tId, "gPosition"), 0
   xt3d_SetShaderValueInt sDShader, xt3d_rlGetLocationUniform(tId, "gNormal"), 1
   xt3d_SetShaderValueInt sDShader, xt3d_rlGetLocationUniform(tId, "gAlbedoSpec"), 2
   xt3d_rlDisableShader

   xt3d_ModelSetMaterialShader sPlane, 0, sGShader
   xt3d_ModelSetMaterialShader sCube, 0, sGShader

   -- texture handles that view the G-buffer ids, for keys 1-3 (rlUnloadTexture frees the ids)
   put xt3d_TextureFromId(sPosTex, kW, kH, 1, 12) into sPosView
   put xt3d_TextureFromId(sNormTex, kW, kH, 1, 12) into sNormView
   put xt3d_TextureFromId(sAlbedoTex, kW, kH, 1, 7) into sAlbedoView

   xtLightsReset
   get xtLightCreate(1, "-2,1,-2", "0,0,0", "253,249,0,255", sDShader)   -- LIGHT_POINT, YELLOW
   get xtLightCreate(1, "2,1,2", "0,0,0", "230,41,55,255", sDShader)   -- RED
   get xtLightCreate(1, "-2,1,2", "0,0,0", "0,228,48,255", sDShader)   -- GREEN
   get xtLightCreate(1, "2,1,-2", "0,0,0", "0,121,241,255", sDShader)   -- BLUE

   repeat with i = 1 to kCubes   -- C: rand()%10 - 5, rand()%5, rand()%10 - 5, rand()%360
      put (random(10) - 6) & "," & (random(5) - 1) & "," & (random(10) - 6) into sCubePos[i]
      put random(360) - 1 into sCubeRot[i]
   end repeat
   put 4 into sMode   -- DEFERRED_SHADING
   xt3d_rlEnableDepthTest
end xtExSetup

on xtExUpdate
   local tCam, n
   xt3d_UpdateCamera sCamera, kOrbital
   put xt3d_CameraGet(sCamera) into tCam
   xt3d_SetShaderValueFloats sDShader, sViewLoc, 3, item 1 of tCam, item 2 of tCam, item 3 of tCam, 0
   if xt3d_IsKeyPressed(89) then put not sLights[1]["enabled"] into sLights[1]["enabled"]   -- KEY_Y
   if xt3d_IsKeyPressed(82) then put not sLights[2]["enabled"] into sLights[2]["enabled"]   -- KEY_R
   if xt3d_IsKeyPressed(71) then put not sLights[3]["enabled"] into sLights[3]["enabled"]   -- KEY_G
   if xt3d_IsKeyPressed(66) then put not sLights[4]["enabled"] into sLights[4]["enabled"]   -- KEY_B
   repeat with n = 1 to 4   -- KEY_ONE .. KEY_FOUR
      if xt3d_IsKeyPressed(48 + n) then put n into sMode
   end repeat
   repeat with n = 1 to 4
      xtLightUpdate sDShader, n
   end repeat
end xtExUpdate

on xtExDraw
   local i, tP, tC
   -- 1. the geometry pass: the scene into the G-buffer, no blending
   xt3d_rlEnableFramebuffer sFbo
   xt3d_rlClearColor 0, 0, 0, 0
   xt3d_rlClearScreenBuffers
   xt3d_rlDisableColorBlend
   xt3d_BeginMode3D sCamera
   xt3d_rlEnableShader xt3d_ShaderGetId(sGShader)
   xt3d_DrawModel sPlane, 0, 0, 0, 1, 255,255,255,255
   xt3d_DrawModel sCube, 0, 1, 0, 1, 255,255,255,255
   repeat with i = 1 to kCubes
      put sCubePos[i] into tP
      xt3d_DrawModelEx sCube, item 1 of tP, item 2 of tP, item 3 of tP, 1, 1, 1, sCubeRot[i], 0.25, 0.25, 0.25, 255,255,255,255
   end repeat
   xt3d_rlDisableShader
   xt3d_EndMode3D
   xt3d_rlEnableColorBlend
   -- 2. back to the screen
   xt3d_rlDisableFramebuffer
   xt3d_rlClearScreenBuffers

   switch sMode
      case 4   -- DEFERRED_SHADING: light a full-screen quad from the three textures
         xt3d_BeginMode3D sCamera
         xt3d_rlDisableColorBlend
         xt3d_rlEnableShader xt3d_ShaderGetId(sDShader)
         xt3d_rlActiveTextureSlot 0
         xt3d_rlEnableTexture sPosTex
         xt3d_rlActiveTextureSlot 1
         xt3d_rlEnableTexture sNormTex
         xt3d_rlActiveTextureSlot 2
         xt3d_rlEnableTexture sAlbedoTex
         xt3d_rlLoadDrawQuad
         xt3d_rlDisableShader
         xt3d_rlEnableColorBlend
         xt3d_EndMode3D
         -- copy the G-buffer's depth to the screen, so the light spheres are hidden where they should be
         xt3d_rlBindFramebuffer 36008, sFbo   -- RL_READ_FRAMEBUFFER
         xt3d_rlBindFramebuffer 36009, 0   -- RL_DRAW_FRAMEBUFFER
         xt3d_rlBlitFramebuffer 0, 0, kW, kH, 0, 0, kW, kH, 256   -- GL_DEPTH_BUFFER_BIT
         xt3d_rlDisableFramebuffer
         xt3d_BeginMode3D sCamera
         xt3d_rlEnableShader xt3d_rlGetShaderIdDefault()
         repeat with i = 1 to 4
            put sLights[i]["position"] into tP
            put sLights[i]["color"] into tC
            if sLights[i]["enabled"] then
               xt3d_DrawSphereEx item 1 of tP, item 2 of tP, item 3 of tP, 0.2, 8, 8, item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC
            else
               put xt3d_ColorAlpha(item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC, 0.3) into tC
               xt3d_DrawSphereWires item 1 of tP, item 2 of tP, item 3 of tP, 0.2, 8, 8, item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC
            end if
         end repeat
         xt3d_rlDisableShader
         xt3d_EndMode3D
         xt3d_DrawText "FINAL RESULT", 10, kH - 30, 20, 0,117,44,255   -- DARKGREEN
         break
      case 1
         xt3d_DrawTextureRec sPosView, 0, 0, kW, -kH, 0, 0, 245,245,245,255   -- RAYWHITE
         xt3d_DrawText "POSITION TEXTURE", 10, kH - 30, 20, 0,117,44,255
         break
      case 2
         xt3d_DrawTextureRec sNormView, 0, 0, kW, -kH, 0, 0, 245,245,245,255
         xt3d_DrawText "NORMAL TEXTURE", 10, kH - 30, 20, 0,117,44,255
         break
      case 3
         xt3d_DrawTextureRec sAlbedoView, 0, 0, kW, -kH, 0, 0, 245,245,245,255
         xt3d_DrawText "ALBEDO TEXTURE", 10, kH - 30, 20, 0,117,44,255
         break
   end switch
   xt3d_DrawText "Toggle lights keys: [Y][R][G][B]", 10, 40, 20, 80,80,80,255   -- DARKGRAY
   xt3d_DrawText "Switch G-buffer textures: [1][2][3][4]", 10, 70, 20, 80,80,80,255
   xt3d_DrawFPS 10, 10
end xtExDraw

on xtExFree
   if sPlane > 0 then xt3d_UnloadModel sPlane
   if sCube > 0 then xt3d_UnloadModel sCube
   if sDShader > 0 then xt3d_UnloadShader sDShader
   if sGShader > 0 then xt3d_UnloadShader sGShader
   if sFbo > 0 then xt3d_rlUnloadFramebuffer sFbo   -- deletes the depth renderbuffer too
   if sPosTex > 0 then xt3d_rlUnloadTexture sPosTex
   if sNormTex > 0 then xt3d_rlUnloadTexture sNormTex
   if sAlbedoTex > 0 then xt3d_rlUnloadTexture sAlbedoTex
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sPlane
   put 0 into sCube
   put 0 into sDShader
   put 0 into sGShader
   put 0 into sFbo
   put 0 into sPosTex
   put 0 into sNormTex
   put 0 into sAlbedoTex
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
