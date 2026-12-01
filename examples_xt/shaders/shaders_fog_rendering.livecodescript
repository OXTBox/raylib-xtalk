script "shaders_fog_rendering"
-- ===========================================================================================
-- shaders_fog_rendering: our xTalk version of the raylib example "shaders_fog_rendering" (shaders/shaders_fog_rendering.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: fog in a lighting shader: a spinning torus, a cube, a sphere and a row of tori fading into grey with distance. raylib sends each model's own matrix to the shader through shader.locs[] (set here with xt3d_ShaderSetLocation).
-- Keys: Up / Down make the fog thicker or thinner; the camera circles by itself.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shaders_fog_rendering
--
-- Original example: raylib [shaders] example "shaders_fog_rendering"
--   Copyright (c) 2019-2025 Chris Camacho (@chriscamacho) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shaders fog rendering - Esc in the raylib window ends it"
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

local sCamera, sModelA, sModelB, sModelC, sTexture, sShader, sViewLoc, sFogLoc, sFog, sMatA

on xtExSetup
   local tLoc, i
   xt3d_SetConfigFlags 32   -- FLAG_MSAA_4X_HINT
   xt3d_InitWindow 800, 450, "raylib [shaders] example - fog rendering (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(2, 2, 6, 0, 0.5, 0, 0, 1, 0, 45, 0) into sCamera
   put xt3d_LoadModelFromMesh(xt3d_GenMeshTorus(0.4, 1, 16, 32)) into sModelA
   put xt3d_LoadModelFromMesh(xt3d_GenMeshCube(1, 1, 1)) into sModelB
   put xt3d_LoadModelFromMesh(xt3d_GenMeshSphere(0.5, 32, 32)) into sModelC
   put xt3d_LoadTexture(xtExResource("texel_checker.png")) into sTexture
   xt3d_ModelSetMaterialTexture sModelA, 0, 0, sTexture   -- MATERIAL_MAP_DIFFUSE
   xt3d_ModelSetMaterialTexture sModelB, 0, 0, sTexture
   xt3d_ModelSetMaterialTexture sModelC, 0, 0, sTexture

   put xt3d_LoadShader(xtExResource("shaders/glsl330/lighting.vs"), xtExResource("shaders/glsl330/fog.fs")) into sShader
   xt3d_ShaderSetLocation sShader, 9, xt3d_GetShaderLocation(sShader, "matModel")   -- SHADER_LOC_MATRIX_MODEL
   put xt3d_GetShaderLocation(sShader, "viewPos") into sViewLoc
   xt3d_ShaderSetLocation sShader, 11, sViewLoc                                     -- SHADER_LOC_VECTOR_VIEW

   put xt3d_GetShaderLocation(sShader, "ambient") into tLoc
   xt3d_SetShaderValueFloats sShader, tLoc, 4, 0.2, 0.2, 0.2, 1
   put xt3d_GetShaderLocation(sShader, "fogColor") into tLoc
   xt3d_SetShaderValueFloats sShader, tLoc, 4, 130 / 255, 130 / 255, 130 / 255, 1   -- ColorNormalize(GRAY)
   put 0.15 into sFog
   put xt3d_GetShaderLocation(sShader, "fogDensity") into sFogLoc
   xt3d_SetShaderValueFloats sShader, sFogLoc, 1, sFog, 0, 0, 0

   xt3d_ModelSetMaterialShader sModelA, 0, sShader
   xt3d_ModelSetMaterialShader sModelB, 0, sShader
   xt3d_ModelSetMaterialShader sModelC, 0, sShader

   xtLightsReset
   get xtLightCreate(1, "0,2,6", "0,0,0", "255,255,255,255", sShader)   -- LIGHT_POINT, WHITE
   put "1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1" into sMatA   -- modelA.transform (identity), m0..m15
end xtExSetup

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

function xtRotateX pA   -- MatrixRotateX
   return "1,0,0,0,0," & cos(pA) & "," & sin(pA) & ",0,0," & -sin(pA) & "," & cos(pA) & ",0,0,0,0,1"
end xtRotateX

function xtRotateZ pA   -- MatrixRotateZ
   return cos(pA) & "," & sin(pA) & ",0,0," & -sin(pA) & "," & cos(pA) & ",0,0,0,0,1,0,0,0,0,1"
end xtRotateZ

on xtExUpdate
   local tCam, m
   xt3d_UpdateCamera sCamera, kOrbital
   if xt3d_IsKeyDown(265) then put min(1, sFog + 0.001) into sFog   -- KEY_UP
   if xt3d_IsKeyDown(264) then put max(0, sFog - 0.001) into sFog   -- KEY_DOWN
   xt3d_SetShaderValueFloats sShader, sFogLoc, 1, sFog, 0, 0, 0
   put xtMatMul(sMatA, xtRotateX(-0.025)) into sMatA
   put xtMatMul(sMatA, xtRotateZ(0.012)) into sMatA
   put sMatA into m
   xt3d_ModelSetTransform sModelA, item 1 of m, item 2 of m, item 3 of m, item 4 of m, item 5 of m, item 6 of m, \
         item 7 of m, item 8 of m, item 9 of m, item 10 of m, item 11 of m, item 12 of m, item 13 of m, item 14 of m, \
         item 15 of m, item 16 of m
   put xt3d_CameraGet(sCamera) into tCam
   xt3d_SetShaderValueFloats sShader, sViewLoc, 3, item 1 of tCam, item 2 of tCam, item 3 of tCam, 0
end xtExUpdate

on xtExDraw
   local i
   xt3d_ClearBackground 130,130,130,255   -- GRAY
   xt3d_BeginMode3D sCamera
   xt3d_DrawModel sModelA, 0, 0, 0, 1, 255,255,255,255
   xt3d_DrawModel sModelB, -2.6, 0, 0, 1, 255,255,255,255
   xt3d_DrawModel sModelC, 2.6, 0, 0, 1, 255,255,255,255
   repeat with i = 0 to 19   -- x = -20, -18 ... 18 (a stepped repeat would run one step past its end)
      xt3d_DrawModel sModelA, -20 + 2 * i, 0, 2, 1, 255,255,255,255
   end repeat
   xt3d_EndMode3D
   xt3d_DrawText format("Use KEY_UP/KEY_DOWN to change fog density [%.2f]", sFog), 10, 10, 20, 245,245,245,255   -- RAYWHITE
end xtExDraw

on xtExFree
   if sModelA > 0 then xt3d_UnloadModel sModelA
   if sModelB > 0 then xt3d_UnloadModel sModelB
   if sModelC > 0 then xt3d_UnloadModel sModelC
   if sTexture > 0 then xt3d_UnloadTexture sTexture
   if sShader > 0 then xt3d_UnloadShader sShader
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sModelA
   put 0 into sModelB
   put 0 into sModelC
   put 0 into sTexture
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
