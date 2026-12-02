script "shaders_basic_pbr"
-- ===========================================================================================
-- shaders_basic_pbr: our xTalk version of the raylib example "shaders_basic_pbr" (shaders/shaders_basic_pbr.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: an old car on a road lit by four coloured point lights through a physically based shader (albedo, metalness-roughness-occlusion, normal and emission maps; metalness and roughness set as material map values with ModelSetMaterialValue); the camera circles.
-- Keys: 1, 2, 3, 4 switch the red, green, blue and yellow light on and off.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shaders_basic_pbr
--
-- Original example: raylib [shaders] example "shaders_basic_pbr"
--   Copyright (c) 2023-2025 Afan OLOVCIC (@_DevDad), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shaders basic pbr - Esc in the raylib window ends it"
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
constant kMaxLights = 4

local sCamera, sShader, sDefault, sCar, sFloor, sViewLoc, sMetalLoc, sRoughLoc, sEmPowerLoc, sEmColorLoc, sTilingLoc
local sPbr   -- the lights: sPbr[i]["enabled" / "position" / "color" / "intensity" / ...Loc] (raylib's own Light of this example: with intensity)

on xtExSetup
   local tLoc
   xt3d_SetConfigFlags 32   -- FLAG_MSAA_4X_HINT
   xt3d_InitWindow 800, 450, "raylib [shaders] example - basic pbr (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(2, 2, 6, 0, 0.5, 0, 0, 1, 0, 45, 0) into sCamera
   put xt3d_LoadShader(xtExResource("shaders/glsl330/pbr.vs"), xtExResource("shaders/glsl330/pbr.fs")) into sShader
   put xt3d_LoadShader("", "") into sDefault   -- raylib's default shader: handed back to the models before they unload
   xt3d_ShaderSetLocation sShader, 15, xt3d_GetShaderLocation(sShader, "albedoMap")     -- SHADER_LOC_MAP_ALBEDO
   xt3d_ShaderSetLocation sShader, 16, xt3d_GetShaderLocation(sShader, "mraMap")        -- SHADER_LOC_MAP_METALNESS
   xt3d_ShaderSetLocation sShader, 17, xt3d_GetShaderLocation(sShader, "normalMap")     -- SHADER_LOC_MAP_NORMAL
   xt3d_ShaderSetLocation sShader, 20, xt3d_GetShaderLocation(sShader, "emissiveMap")   -- SHADER_LOC_MAP_EMISSION
   xt3d_ShaderSetLocation sShader, 12, xt3d_GetShaderLocation(sShader, "albedoColor")   -- SHADER_LOC_COLOR_DIFFUSE
   put xt3d_GetShaderLocation(sShader, "viewPos") into sViewLoc
   xt3d_ShaderSetLocation sShader, 11, sViewLoc   -- SHADER_LOC_VECTOR_VIEW
   xt3d_SetShaderValueInt sShader, xt3d_GetShaderLocation(sShader, "numOfLights"), kMaxLights
   -- ambient: colour 26,32,135 normalized, intensity 0.02
   xt3d_SetShaderValueFloats sShader, xt3d_GetShaderLocation(sShader, "ambientColor"), 3, 26/255, 32/255, 135/255, 0
   xt3d_SetShaderValueFloats sShader, xt3d_GetShaderLocation(sShader, "ambient"), 1, 0.02, 0, 0, 0
   put xt3d_GetShaderLocation(sShader, "metallicValue") into sMetalLoc
   put xt3d_GetShaderLocation(sShader, "roughnessValue") into sRoughLoc
   put xt3d_GetShaderLocation(sShader, "emissivePower") into sEmPowerLoc
   put xt3d_GetShaderLocation(sShader, "emissiveColor") into sEmColorLoc
   put xt3d_GetShaderLocation(sShader, "tiling") into sTilingLoc

   -- the car: map types 0 albedo, 1 metalness, 2 normal, 3 roughness, 4 occlusion, 5 emission
   put xt3d_LoadModel(xtExResource("models/old_car_new.glb")) into sCar
   xt3d_ModelSetMaterialShader sCar, 0, sShader
   xt3d_ModelSetMaterialColor sCar, 0, 0, 255,255,255,255   -- WHITE
   xt3d_ModelSetMaterialValue sCar, 0, 1, 1
   xt3d_ModelSetMaterialValue sCar, 0, 3, 0
   xt3d_ModelSetMaterialValue sCar, 0, 4, 1
   xt3d_ModelSetMaterialColor sCar, 0, 5, 255,162,0,255
   xt3d_ModelSetMaterialTexture sCar, 0, 0, xt3d_LoadTexture(xtExResource("old_car_d.png"))
   xt3d_ModelSetMaterialTexture sCar, 0, 1, xt3d_LoadTexture(xtExResource("old_car_mra.png"))
   xt3d_ModelSetMaterialTexture sCar, 0, 2, xt3d_LoadTexture(xtExResource("old_car_n.png"))
   xt3d_ModelSetMaterialTexture sCar, 0, 5, xt3d_LoadTexture(xtExResource("old_car_e.png"))
   -- the floor
   put xt3d_LoadModel(xtExResource("models/plane.glb")) into sFloor
   xt3d_ModelSetMaterialShader sFloor, 0, sShader
   xt3d_ModelSetMaterialColor sFloor, 0, 0, 255,255,255,255
   xt3d_ModelSetMaterialValue sFloor, 0, 1, 0.8
   xt3d_ModelSetMaterialValue sFloor, 0, 3, 0.1
   xt3d_ModelSetMaterialValue sFloor, 0, 4, 1
   xt3d_ModelSetMaterialColor sFloor, 0, 5, 0,0,0,255   -- BLACK
   xt3d_ModelSetMaterialTexture sFloor, 0, 0, xt3d_LoadTexture(xtExResource("road_a.png"))
   xt3d_ModelSetMaterialTexture sFloor, 0, 1, xt3d_LoadTexture(xtExResource("road_mra.png"))
   xt3d_ModelSetMaterialTexture sFloor, 0, 2, xt3d_LoadTexture(xtExResource("road_n.png"))

   put empty into sPbr
   xtExLightCreate 1, "-1,1,-2", "253,249,0,255", 4     -- LIGHT_POINT, YELLOW
   xtExLightCreate 2, "2,1,1", "0,228,48,255", 3.3       -- GREEN
   xtExLightCreate 3, "-2,1,1", "230,41,55,255", 8.3     -- RED
   xtExLightCreate 4, "1,1,-2", "0,121,241,255", 2       -- BLUE
   xt3d_SetShaderValueInt sShader, xt3d_GetShaderLocation(sShader, "useTexAlbedo"), 1
   xt3d_SetShaderValueInt sShader, xt3d_GetShaderLocation(sShader, "useTexNormal"), 1
   xt3d_SetShaderValueInt sShader, xt3d_GetShaderLocation(sShader, "useTexMRA"), 1
   xt3d_SetShaderValueInt sShader, xt3d_GetShaderLocation(sShader, "useTexEmissive"), 1
end xtExSetup

-- CreateLight of this example (lights[n - 1] in the shader; a point light aimed at 0,0,0)
command xtExLightCreate n, pPos, pColor, pIntensity
   local tName
   put "lights[" & n - 1 & "]." into tName
   put true into sPbr[n]["enabled"]
   put pPos into sPbr[n]["position"]
   put pColor into sPbr[n]["color"]
   put pIntensity into sPbr[n]["intensity"]
   put xt3d_GetShaderLocation(sShader, tName & "enabled") into sPbr[n]["enabledLoc"]
   put xt3d_GetShaderLocation(sShader, tName & "type") into sPbr[n]["typeLoc"]
   put xt3d_GetShaderLocation(sShader, tName & "position") into sPbr[n]["positionLoc"]
   put xt3d_GetShaderLocation(sShader, tName & "target") into sPbr[n]["targetLoc"]
   put xt3d_GetShaderLocation(sShader, tName & "color") into sPbr[n]["colorLoc"]
   put xt3d_GetShaderLocation(sShader, tName & "intensity") into sPbr[n]["intensityLoc"]
   xtExLightUpdate n
end xtExLightCreate

-- UpdateLight
command xtExLightUpdate n
   local tP, tC
   if sPbr[n]["enabled"] then
      xt3d_SetShaderValueInt sShader, sPbr[n]["enabledLoc"], 1
   else
      xt3d_SetShaderValueInt sShader, sPbr[n]["enabledLoc"], 0
   end if
   xt3d_SetShaderValueInt sShader, sPbr[n]["typeLoc"], 1   -- LIGHT_POINT
   put sPbr[n]["position"] into tP
   xt3d_SetShaderValueFloats sShader, sPbr[n]["positionLoc"], 3, item 1 of tP, item 2 of tP, item 3 of tP, 0
   xt3d_SetShaderValueFloats sShader, sPbr[n]["targetLoc"], 3, 0, 0, 0, 0
   put sPbr[n]["color"] into tC
   xt3d_SetShaderValueFloats sShader, sPbr[n]["colorLoc"], 4, item 1 of tC / 255, item 2 of tC / 255, item 3 of tC / 255, item 4 of tC / 255
   xt3d_SetShaderValueFloats sShader, sPbr[n]["intensityLoc"], 1, sPbr[n]["intensity"], 0, 0, 0
end xtExLightUpdate

on xtExUpdate
   local tCam, i
   xt3d_UpdateCamera sCamera, kOrbital
   put xt3d_CameraGet(sCamera) into tCam
   xt3d_SetShaderValueFloats sShader, sViewLoc, 3, item 1 of tCam, item 2 of tCam, item 3 of tCam, 0
   if xt3d_IsKeyPressed(49) then put not sPbr[3]["enabled"] into sPbr[3]["enabled"]   -- KEY_ONE: red
   if xt3d_IsKeyPressed(50) then put not sPbr[2]["enabled"] into sPbr[2]["enabled"]   -- KEY_TWO: green
   if xt3d_IsKeyPressed(51) then put not sPbr[4]["enabled"] into sPbr[4]["enabled"]   -- KEY_THREE: blue
   if xt3d_IsKeyPressed(52) then put not sPbr[1]["enabled"] into sPbr[1]["enabled"]   -- KEY_FOUR: yellow
   repeat with i = 1 to kMaxLights
      xtExLightUpdate i
   end repeat
end xtExUpdate

on xtExDraw
   local i, tP, tC
   xt3d_ClearBackground 0,0,0,255   -- BLACK
   xt3d_BeginMode3D sCamera
   -- the floor: tiling 0.5, emission black, metalness 0.8, roughness 0.1 (its material map values)
   xt3d_SetShaderValueFloats sShader, sTilingLoc, 2, 0.5, 0.5, 0, 0
   xt3d_SetShaderValueFloats sShader, sEmColorLoc, 4, 0, 0, 0, 1
   xt3d_SetShaderValueFloats sShader, sMetalLoc, 1, 0.8, 0, 0, 0
   xt3d_SetShaderValueFloats sShader, sRoughLoc, 1, 0.1, 0, 0, 0
   xt3d_DrawModel sFloor, 0, 0, 0, 5, 255,255,255,255
   -- the car: emission 255,162,0 at power 0.01, metalness 1, roughness 0
   xt3d_SetShaderValueFloats sShader, sTilingLoc, 2, 0.5, 0.5, 0, 0
   xt3d_SetShaderValueFloats sShader, sEmColorLoc, 4, 1, 162/255, 0, 1
   xt3d_SetShaderValueFloats sShader, sEmPowerLoc, 1, 0.01, 0, 0, 0
   xt3d_SetShaderValueFloats sShader, sMetalLoc, 1, 1, 0, 0, 0
   xt3d_SetShaderValueFloats sShader, sRoughLoc, 1, 0, 0, 0, 0
   xt3d_DrawModel sCar, 0, 0, 0, 0.25, 255,255,255,255
   repeat with i = 1 to kMaxLights
      put sPbr[i]["position"] into tP
      put sPbr[i]["color"] into tC
      if sPbr[i]["enabled"] then
         xt3d_DrawSphereEx item 1 of tP, item 2 of tP, item 3 of tP, 0.2, 8, 8, item 1 of tC, item 2 of tC, item 3 of tC, 255
      else
         xt3d_DrawSphereWires item 1 of tP, item 2 of tP, item 3 of tP, 0.2, 8, 8, item 1 of tC, item 2 of tC, item 3 of tC, 76   -- ColorAlpha(color, 0.3)
      end if
   end repeat
   xt3d_EndMode3D
   xt3d_DrawText "Toggle lights: [1][2][3][4]", 10, 40, 20, 200,200,200,255   -- LIGHTGRAY
   xt3d_DrawText "(c) Old Rusty Car model by Renafox (https://skfb.ly/LxRy)", 800 - 320, 450 - 20, 10, 200,200,200,255
   xt3d_DrawFPS 10, 10
end xtExDraw

on xtExFree
   -- the shared PBR shader is unloaded once, by itself: the models get the default shader back first
   if sCar > 0 then
      xt3d_ModelSetMaterialShader sCar, 0, sDefault
      xt3d_UnloadModel sCar
   end if
   if sFloor > 0 then
      xt3d_ModelSetMaterialShader sFloor, 0, sDefault
      xt3d_UnloadModel sFloor
   end if
   if sShader > 0 then xt3d_UnloadShader sShader
   if sDefault > 0 then xt3d_UnloadShader sDefault
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sCar
   put 0 into sFloor
   put 0 into sShader
   put 0 into sDefault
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
