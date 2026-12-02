script "core_automation_events"
-- ===========================================================================================
-- core_automation_events: our xTalk version of the raylib example "core_automation_events" (core/core_automation_events.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a small platformer that records your keys (S) as raylib automation events and plays them back (A); the recording is saved as automation.rae in LiveCode's temporary folder, and a dropped .rae or .txt file plays at once.
-- Keys: Left/Right move, Space jumps, R resets; S starts/stops recording, A replays; the mouse wheel zooms; drop a .rae file.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_automation_events
--
-- Original example: raylib [core] example "core_automation_events"
--   Copyright (c) 2023-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core automation events - Esc in the raylib window ends it"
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

constant kGravity = 400
constant kJumpSpeed = 350
constant kMoveSpeed = 200

local sCamera, sPX, sPY, sSpeed, sCanJump, sZoom, sOffX, sOffY, sEnv
local sList, sRecording, sPlaying, sFrameCounter, sPlayFrameCounter, sCurrentPlayFrame

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [core] example - automation events (xTalk)"
   -- the environment: x,y,w,h, blocking, colour
   put "0,0,1000,400,0,200,200,200,255" into line 1 of sEnv   -- LIGHTGRAY
   put "0,400,1000,200,1,130,130,130,255" into line 2 of sEnv   -- GRAY
   put "300,200,400,10,1,130,130,130,255" into line 3 of sEnv
   put "250,300,100,10,1,130,130,130,255" into line 4 of sEnv
   put "650,300,100,10,1,130,130,130,255" into line 5 of sEnv
   put xt3d_Camera2DCreate(0, 0, 0, 0, 0, 1) into sCamera
   xtExResetGame
   put xt3d_LoadAutomationEventList("") into sList   -- a new empty list to record into
   xt3d_SetAutomationEventList sList
   put false into sRecording
   put false into sPlaying
   put 0 into sFrameCounter
   put 0 into sPlayFrameCounter
   put 0 into sCurrentPlayFrame
end xtExSetup

-- the player back at the start, the camera reset
on xtExResetGame
   put 400 into sPX
   put 280 into sPY
   put 0 into sSpeed
   put false into sCanJump
   put 1 into sZoom
   put xt3d_GetRenderWidth() / 2 into sOffX
   put xt3d_GetRenderHeight() / 2 into sOffY
end xtExResetGame

-- where the recording is saved (the raylib window runs where LiveCode does: the current folder may not be writable)
function xtExRaeFile
   local tFolder
   put specialFolderPath("temporary") & "/xt3d_examples" into tFolder
   if there is not a folder tFolder then create folder tFolder
   return tFolder & "/automation.rae"
end xtExRaeFile

on xtExUpdate
   local tDelta, tPath, tHit, i, e, tMinX, tMinY, tMaxX, tMaxY, tMin, tMax
   put 0.015 into tDelta   -- as the C: a fixed step, not GetFrameTime
   -- a dropped .rae or .txt file is played at once
   if xt3d_IsFileDropped() then
      put line 1 of xt3d_LoadDroppedFiles() into tPath
      if xt3d_IsFileExtension(tPath, ".txt;.rae") then
         xt3d_UnloadAutomationEventList sList
         put xt3d_LoadAutomationEventList(tPath) into sList
         xt3d_SetAutomationEventList sList
         put false into sRecording
         put xt3d_AutomationEventCount(sList) > 0 into sPlaying
         put 0 into sPlayFrameCounter
         put 0 into sCurrentPlayFrame
         xtExResetGame
      end if
   end if
   -- the player
   if xt3d_IsKeyDown(263) then subtract kMoveSpeed * tDelta from sPX   -- KEY_LEFT
   if xt3d_IsKeyDown(262) then add kMoveSpeed * tDelta to sPX   -- KEY_RIGHT
   if xt3d_IsKeyDown(32) and sCanJump then   -- KEY_SPACE
      put -kJumpSpeed into sSpeed
      put false into sCanJump
   end if
   put false into tHit
   repeat with i = 1 to 5
      put line i of sEnv into e
      if item 5 of e = 1 and item 1 of e <= sPX and item 1 of e + item 3 of e >= sPX and \
            item 2 of e >= sPY and item 2 of e <= sPY + sSpeed * tDelta then
         put true into tHit
         put 0 into sSpeed
         put item 2 of e into sPY
      end if
   end repeat
   if not tHit then
      add sSpeed * tDelta to sPY
      add kGravity * tDelta to sSpeed
      put false into sCanJump
   else
      put true into sCanJump
   end if
   if xt3d_IsKeyPressed(82) then xtExResetGame   -- KEY_R
   -- play the events whose frame has come
   if sPlaying then
      repeat while sPlayFrameCounter = item 1 of xt3d_AutomationEventInfo(sList, sCurrentPlayFrame)   -- frame,type,...
         xt3d_PlayAutomationEvent sList, sCurrentPlayFrame
         add 1 to sCurrentPlayFrame
         if sCurrentPlayFrame >= xt3d_AutomationEventCount(sList) then
            put false into sPlaying
            put 0 into sCurrentPlayFrame
            put 0 into sPlayFrameCounter
            exit repeat
         end if
      end repeat
      add 1 to sPlayFrameCounter
   end if
   -- the camera follows the player, zooms with the wheel and stays inside the environment
   put max(0.25, min(3, sZoom + xt3d_GetMouseWheelMove() * 0.05)) into sZoom
   put xt3d_GetRenderWidth() / 2 into sOffX
   put xt3d_GetRenderHeight() / 2 into sOffY
   put 1000 into tMinX
   put 1000 into tMinY
   put -1000 into tMaxX
   put -1000 into tMaxY
   repeat with i = 1 to 5
      put line i of sEnv into e
      put min(item 1 of e, tMinX) into tMinX
      put max(item 1 of e + item 3 of e, tMaxX) into tMaxX
      put min(item 2 of e, tMinY) into tMinY
      put max(item 2 of e + item 4 of e, tMaxY) into tMaxY
   end repeat
   xt3d_Camera2DSet sCamera, sOffX, sOffY, sPX, sPY, 0, sZoom
   put xt3d_GetWorldToScreen2D(tMaxX, tMaxY, sCamera) into tMax
   put xt3d_GetWorldToScreen2D(tMinX, tMinY, sCamera) into tMin
   if item 1 of tMax < 800 then put 800 - (item 1 of tMax - 800 / 2) into sOffX
   if item 2 of tMax < 450 then put 450 - (item 2 of tMax - 450 / 2) into sOffY
   if item 1 of tMin > 0 then put 800 / 2 - item 1 of tMin into sOffX
   if item 2 of tMin > 0 then put 450 / 2 - item 2 of tMin into sOffY
   xt3d_Camera2DSet sCamera, sOffX, sOffY, sPX, sPY, 0, sZoom
   -- S: start or stop recording; A: play the last recording (it starts next frame)
   if xt3d_IsKeyPressed(83) then   -- KEY_S
      if not sPlaying then
         if sRecording then
            xt3d_StopAutomationEventRecording
            put false into sRecording
            get xt3d_ExportAutomationEventList(sList, xtExRaeFile())
         else
            xt3d_SetAutomationEventBaseFrame 180
            xt3d_StartAutomationEventRecording
            put true into sRecording
         end if
      end if
   else if xt3d_IsKeyPressed(65) then   -- KEY_A
      if not sRecording and xt3d_AutomationEventCount(sList) > 0 then
         put true into sPlaying
         put 0 into sPlayFrameCounter
         put 0 into sCurrentPlayFrame
         xtExResetGame
      end if
   end if
   if sRecording or sPlaying then
      add 1 to sFrameCounter
   else
      put 0 into sFrameCounter
   end if
end xtExUpdate

on xtExDraw
   local i, e
   xt3d_ClearBackground 200,200,200,255   -- LIGHTGRAY
   xt3d_BeginMode2D sCamera
   repeat with i = 1 to 5
      put line i of sEnv into e
      xt3d_DrawRectangleRec item 1 of e, item 2 of e, item 3 of e, item 4 of e, item 6 of e, item 7 of e, item 8 of e, item 9 of e
   end repeat
   xt3d_DrawRectangleRec sPX - 20, sPY - 40, 40, 40, 230,41,55,255   -- RED
   xt3d_EndMode2D
   xt3d_DrawRectangle 10, 10, 290, 145, 102,191,255,127   -- Fade(SKYBLUE, 0.5)
   xt3d_DrawRectangleLines 10, 10, 290, 145, 0,121,241,204   -- Fade(BLUE, 0.8)
   xt3d_DrawText "Controls:", 20, 20, 10, 0,0,0,255   -- BLACK
   xt3d_DrawText "- RIGHT | LEFT: Player movement", 30, 40, 10, 80,80,80,255   -- DARKGRAY
   xt3d_DrawText "- SPACE: Player jump", 30, 60, 10, 80,80,80,255
   xt3d_DrawText "- R: Reset game state", 30, 80, 10, 80,80,80,255
   xt3d_DrawText "- S: START/STOP RECORDING INPUT EVENTS", 30, 110, 10, 0,0,0,255
   xt3d_DrawText "- A: REPLAY LAST RECORDED INPUT EVENTS", 30, 130, 10, 0,0,0,255
   if sRecording then
      xt3d_DrawRectangle 10, 160, 290, 30, 230,41,55,76   -- Fade(RED, 0.3)
      xt3d_DrawRectangleLines 10, 160, 290, 30, 190,33,55,204   -- Fade(MAROON, 0.8)
      xt3d_DrawCircle 30, 175, 10, 190,33,55,255   -- MAROON
      if (sFrameCounter div 15) mod 2 = 1 then
         xt3d_DrawText "RECORDING EVENTS... [" & xt3d_AutomationEventCount(sList) & "]", 50, 170, 10, 190,33,55,255
      end if
   else if sPlaying then
      xt3d_DrawRectangle 10, 160, 290, 30, 0,158,47,76   -- Fade(LIME, 0.3)
      xt3d_DrawRectangleLines 10, 160, 290, 30, 0,117,44,204   -- Fade(DARKGREEN, 0.8)
      xt3d_DrawTriangle 20, 165, 20, 185, 40, 175, 0,117,44,255   -- DARKGREEN
      if (sFrameCounter div 15) mod 2 = 1 then
         xt3d_DrawText "PLAYING RECORDED EVENTS... [" & sCurrentPlayFrame & "]", 50, 170, 10, 0,117,44,255
      end if
   end if
end xtExDraw

on xtExFree
   if sList > 0 then xt3d_UnloadAutomationEventList sList   -- also stops recording and unsets the list
   if sCamera > 0 then xt3d_Camera2DFree sCamera
   put 0 into sList
   put 0 into sCamera
end xtExFree
