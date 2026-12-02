script "textures_clipboard_image"
-- ===========================================================================================
-- textures_clipboard_image: our xTalk version of the raylib example "textures_clipboard_image" (textures/textures_clipboard_image.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: pictures pasted from the Windows clipboard, each centred where the mouse was (up to 20).
-- Keys: copy a picture in any program (a screenshot, Paint, a browser picture: "Copy image"), then Ctrl+V over the raylib window; R clears them. When the clipboard holds no picture a short line says so (raylib's C writes that line to its log only).
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py textures_clipboard_image
--
-- Original example: raylib [textures] example "textures_clipboard_image"
--   Copyright (c) 2026 Maicon Santana (@maiconpintoabreu), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib textures clipboard image - Esc in the raylib window ends it"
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

constant kMax = 20   -- MAX_TEXTURE_COLLECTION
constant kKeyR = 82
constant kKeyV = 86
constant kKeyLeftControl = 341

local sCount, sTex, sPos, sNoteUntil

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [textures] example - clipboard image (xTalk)"
   xt3d_ClearWindowState 128
   put 0 into sCount
   put empty into sTex
   put empty into sPos
   put 0 into sNoteUntil
end xtExSetup

on xtExUpdate
   local i, tImage
   if xt3d_IsKeyPressed(kKeyR) then   -- clear the collection
      repeat with i = 0 to sCount - 1
         xt3d_UnloadTexture item 1 of sTex[i]
      end repeat
      put empty into sTex
      put 0 into sCount
   end if
   if xt3d_IsKeyDown(kKeyLeftControl) and xt3d_IsKeyPressed(kKeyV) and sCount < kMax then
      put xt3d_GetClipboardImage() into tImage
      if xt3d_IsImageValid(tImage) then
         put xt3d_LoadTextureFromImage(tImage) into sTex[sCount]
         put sTex[sCount] & comma & item 2 to 3 of xt3d_TextureInfo(sTex[sCount]) into sTex[sCount]   -- handle,width,height
         put xt3d_GetMousePosition() into sPos[sCount]
         add 1 to sCount
      else
         put the milliseconds + 2000 into sNoteUntil   -- "IMAGE: Could not retrieve image from clipboard"
      end if
      if tImage > 0 then xt3d_UnloadImage tImage   -- the handle is a slot even when the picture is empty
   end if
end xtExUpdate

on xtExDraw
   local i, tTex, tW, tH
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   repeat with i = 0 to sCount - 1
      put item 1 of sTex[i] into tTex
      put item 2 of sTex[i] into tW
      put item 3 of sTex[i] into tH
      if xt3d_IsTextureValid(tTex) then
         xt3d_DrawTexturePro tTex, 0, 0, tW, tH, item 1 of sPos[i], item 2 of sPos[i], tW, tH, tW * 0.5, tH * 0.5, 0, 255,255,255,255   -- WHITE
      end if
   end repeat
   xt3d_DrawRectangle 0, 0, 800, 40, 0,0,0,255   -- BLACK
   xt3d_DrawText "Clipboard Image - Ctrl+V to Paste and R to Reset ", 120, 10, 20, 200,200,200,255   -- LIGHTGRAY
   if the milliseconds < sNoteUntil then   -- ours: raylib's log line, on screen
      xt3d_DrawText "IMAGE: Could not retrieve image from clipboard", 10, 420, 20, 190,33,55,255   -- MAROON
   end if
end xtExDraw

on xtExFree
   local i
   repeat with i = 0 to sCount - 1
      xt3d_UnloadTexture item 1 of sTex[i]
   end repeat
   put empty into sTex
   put 0 into sCount
end xtExFree
