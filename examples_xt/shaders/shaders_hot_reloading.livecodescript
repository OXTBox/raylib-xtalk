script "shaders_hot_reloading"
-- ===========================================================================================
-- shaders_hot_reloading: our xTalk version of the raylib example "shaders_hot_reloading" (shaders/shaders_hot_reloading.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a shader reloaded while the example runs: edit examples_xt/shaders/resources/shaders/glsl330/reload.fs, save, click (or switch on automatic) and the picture changes; a shader that does not compile is ignored.
-- Keys: left click reloads the shader if its file changed; A switches automatic reloading on/off; move the mouse.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shaders_hot_reloading
--
-- Original example: raylib [shaders] example "shaders_hot_reloading"
--   Copyright (c) 2020-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shaders hot reloading - Esc in the raylib window ends it"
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

local sShader, sResLoc, sMouseLoc, sTimeLoc, sTime, sAuto, sSource, sLocal, sText, sWhen

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shaders] example - hot reloading (xTalk)"
   xt3d_ClearWindowState 128
   -- the file to edit (beside this script), and the copy raylib reads: the same file, except on \\wsl$ where
   -- xtExResource copies it to LiveCode's temporary folder (the raylib DLL may not open \\wsl$ paths)
   put the effective filename of me into sSource
   set the itemDelimiter to "/"
   put item 1 to -2 of sSource & "/resources/shaders/glsl330/reload.fs" into sSource
   set the itemDelimiter to ","
   put xtExResource("shaders/glsl330/reload.fs") into sLocal
   put url ("file:" & sSource) into sText
   put the long time into sWhen
   put xt3d_LoadShader("", sLocal) into sShader
   xtFindLocations
   put 0 into sTime
   put false into sAuto
end xtExSetup

command xtFindLocations
   put xt3d_GetShaderLocation(sShader, "resolution") into sResLoc
   put xt3d_GetShaderLocation(sShader, "mouse") into sMouseLoc
   put xt3d_GetShaderLocation(sShader, "time") into sTimeLoc
   xt3d_SetShaderValueFloats sShader, sResLoc, 2, 800, 450, 0, 0
end xtFindLocations

-- raylib compares the file's modification time; here the file's text (the same test, and it works on \\wsl$ too)
command xtReloadIfChanged
   local tText, tNew
   put url ("file:" & sSource) into tText
   if tText is sText or tText is empty then exit xtReloadIfChanged
   put tText into sText
   put the long time into sWhen
   if sLocal is not sSource then put tText into url ("file:" & sLocal)   -- refresh the copy raylib reads
   put xt3d_LoadShader("", sLocal) into tNew
   -- raylib's example checks updatedShader.id != rlGetShaderIdDefault(); the bridge has no shader id getter,
   -- and IsShaderValid answers the same question: did it compile?
   if xt3d_IsShaderValid(tNew) then
      xt3d_UnloadShader sShader
      put tNew into sShader
      xtFindLocations
   else
      xt3d_UnloadShader tNew
   end if
end xtReloadIfChanged

on xtExUpdate
   local tMouse
   add xt3d_GetFrameTime() to sTime
   put xt3d_GetMousePosition() into tMouse
   xt3d_SetShaderValueFloats sShader, sTimeLoc, 1, sTime, 0, 0, 0
   xt3d_SetShaderValueFloats sShader, sMouseLoc, 2, item 1 of tMouse, item 2 of tMouse, 0, 0
   if sAuto or xt3d_IsMouseButtonPressed(0) then xtReloadIfChanged
   if xt3d_IsKeyPressed(65) then put not sAuto into sAuto   -- KEY_A
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginShaderMode sShader
   xt3d_DrawRectangle 0, 0, 800, 450, 255,255,255,255
   xt3d_EndShaderMode
   if sAuto then
      xt3d_DrawText "PRESS [A] to TOGGLE SHADER AUTOLOADING: AUTO", 10, 10, 10, 230,41,55,255   -- RED
   else
      xt3d_DrawText "PRESS [A] to TOGGLE SHADER AUTOLOADING: MANUAL", 10, 10, 10, 0,0,0,255
      xt3d_DrawText "MOUSE CLICK to SHADER RE-LOADING", 10, 30, 10, 0,0,0,255
   end if
   xt3d_DrawText "Shader last change seen:" && sWhen, 10, 430, 10, 0,0,0,255
end xtExDraw

on xtExFree
   if sShader > 0 then xt3d_UnloadShader sShader
   put 0 into sShader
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
