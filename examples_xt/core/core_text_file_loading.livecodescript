script "core_text_file_loading"
-- ===========================================================================================
-- core_text_file_loading: our xTalk version of the raylib example "core_text_file_loading" (core/core_text_file_loading.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a text file read and word-wrapped to the window width (MeasureText in xTalk), scrolled through a 2D camera, with a scroll bar.
-- Keys: mouse wheel scrolls.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_text_file_loading
--
-- Original example: raylib [core] example "core_text_file_loading"
--   Copyright (c) 0 Aanjishnu Bhattacharyya (@NimComPoo-04), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core text file loading - Esc in the raylib window ends it"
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

constant kFont = 20

local sLines, sCount, sTextTop, sTextHeight, sCam, sCamY, sBarH, sFileName

on xtExSetup
   local tText, i, tLine
   xt3d_InitWindow 800, 450, "raylib [core] example - text file loading (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_Camera2DCreate(0, 0, 0, 0, 0, 1) into sCam
   put 0 into sCamY
   put "resources/text_file.txt" into sFileName
   put url ("file:" & xtExResource("text_file.txt")) into tText   -- LoadFileText
   put 0 into sCount
   repeat for each line tLine in tText   -- LoadTextLines
      add 1 to sCount
      put xtExWrap(tLine, 800 - 20) into sLines[sCount]
   end repeat
   put 25 + kFont into sTextTop
   put 0 into sTextHeight
   repeat with i = 1 to sCount
      add trunc(item 2 of xt3d_MeasureTextEx(xt3d_GetFontDefault(), sLines[i], kFont, 2)) + 10 to sTextHeight
   end repeat
   put 450 * 100 / (sTextHeight - 450) into sBarH
end xtExSetup

-- a space becomes a line break where the words so far are wider than pWidth (raylib's own loop)
function xtExWrap pLine, pWidth
   local j, tLastSpace, tStart, tLen
   put the number of chars of pLine into tLen
   put 0 into tLastSpace
   put 1 into tStart
   repeat with j = 1 to tLen + 1
      if j > tLen or char j of pLine is space then
         if xt3d_MeasureText(char tStart to j - 1 of pLine, kFont) > pWidth and tLastSpace > 0 then
            put return into char tLastSpace of pLine
            put tLastSpace + 1 into tStart
         end if
         put j into tLastSpace
      end if
   end repeat
   return pLine
end xtExWrap

on xtExUpdate
   subtract xt3d_GetMouseWheelMove() * kFont * 1.5 from sCamY
   if sCamY > sTextHeight - 450 + sTextTop then put sTextHeight - 450 + sTextTop into sCamY
   if sCamY < 0 then put 0 into sCamY
   xt3d_Camera2DSet sCam, 0, 0, 0, sCamY, 0, 1
end xtExUpdate

on xtExDraw
   local i, t, tLine, tBarY
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode2D sCam
   put sTextTop into t
   repeat with i = 1 to sCount
      put sLines[i] into tLine
      xt3d_DrawText tLine, 10, t, kFont, 230,41,55,255   -- RED
      if tLine is empty then put space into tLine
      add trunc(item 2 of xt3d_MeasureTextEx(xt3d_GetFontDefault(), tLine, kFont, 2)) + 10 to t
   end repeat
   xt3d_EndMode2D
   xt3d_DrawRectangle 0, 0, 800, sTextTop - 10, 211,176,131,255   -- BEIGE
   xt3d_DrawText "File: " & sFileName, 10, 10, kFont, 190,33,55,255   -- MAROON
   -- Lerp(textTop, height - bar, (camera y - textTop) / (textHeight - height))
   put sTextTop + (450 - sBarH - sTextTop) * (sCamY - sTextTop) / (sTextHeight - 450) into tBarY
   xt3d_DrawRectangleRec 800 - 5, tBarY, 5, sBarH, 190,33,55,255
end xtExDraw

on xtExFree
   if sCam > 0 then xt3d_Camera2DFree sCam
   put 0 into sCam
   put empty into sLines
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
