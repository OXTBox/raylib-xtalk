script "models_animation_blending"
-- ===========================================================================================
-- models_animation_blending: our xTalk version of the raylib example "models_animation_blending" (models/models_animation_blending.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a glTF robot blending smoothly from one animation into another over two seconds (UpdateModelAnimationEx), skinned on the graphics card; both animations' frames as progress bars.
-- Keys: Space starts blending to the other animation, P pauses; the mouse: the two animation lists (top corners) and their speed sliders (raylib's raygui controls, drawn in xTalk).
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py models_animation_blending
--
-- Original example: raylib [models] example "models_animation_blending"
--   Copyright (c) 2024-2026 Kirandeep (@Kirandeep-Singh-Khehra) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib models animation blending - Esc in the raylib window ends it"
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

local sCamera, sModel, sSkin, sFirst, sCount, sNames, sCurrent, sNext, sTransition
local sIndex0, sFrame0, sSpeed0, sIndex1, sFrame1, sSpeed1, sBlend, sBlendTime, sBlendCounter, sPause, sBlendProgress

on xtExSetup
   local tAnims, i, tCount
   xt3d_InitWindow 800, 450, "raylib [models] example - animation blending (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(6, 6, 6, 0, 2, 0, 0, 1, 0, 45, 0) into sCamera
   put xt3d_LoadModel(xtExResource("models/gltf/robot.glb")) into sModel
   -- raylib is built with SUPPORT_GPU_SKINNING: the bones move on the graphics card
   put xt3d_LoadShader(xtExResource("shaders/glsl330/skinning.vs"), xtExResource("shaders/glsl330/skinning.fs")) into sSkin
   put item 2 of xt3d_ModelInfo(sModel) into tCount
   repeat with i = 0 to tCount - 1
      xt3d_ModelSetMaterialShader sModel, i, sSkin
   end repeat
   put xt3d_LoadModelAnimations(xtExResource("models/gltf/robot.glb")) into tAnims   -- first handle, count
   put item 1 of tAnims into sFirst
   put item 2 of tAnims into sCount
   put empty into sNames
   repeat with i = 0 to sCount - 1
      put item 1 of xt3d_ModelAnimationInfo(sFirst + i) & ";" after sNames   -- name,bones,keyframes
   end repeat
   delete char -1 of sNames
   put 0 into sCurrent
   put 1 into sNext
   put false into sTransition
   put 10 into sIndex0   -- walking
   put 0 into sFrame0
   put 0.5 into sSpeed0
   put 6 into sIndex1    -- running
   put 0 into sFrame1
   put 0.5 into sSpeed1
   put 0 into sBlend
   put 2 into sBlendTime   -- seconds
   put 0 into sBlendCounter
   put false into sPause
   put 0 into sBlendProgress
end xtExSetup

function xtKeyframes pIndex
   if pIndex >= sCount then return 1
   return item -1 of xt3d_ModelAnimationInfo(sFirst + pIndex)
end xtKeyframes

on xtExUpdate
   xt3d_UpdateCamera sCamera, kOrbital
   if xt3d_IsKeyPressed(80) then put not sPause into sPause   -- KEY_P
   if sPause or sCount = 0 then exit xtExUpdate              -- (animations could fail to load)
   if xt3d_IsKeyPressed(32) and not sTransition then         -- KEY_SPACE
      if sCurrent = 0 then
         put 1 into sNext
         put 0 into sFrame1
      else
         put 0 into sNext
         put 0 into sFrame0
      end if
      put true into sTransition
      put 0 into sBlendCounter
      put 0 into sBlend
   end if
   if sTransition then
      add sSpeed0 to sFrame0
      if sFrame0 >= xtKeyframes(sIndex0) then put 0 into sFrame0
      add sSpeed1 to sFrame1
      if sFrame1 >= xtKeyframes(sIndex1) then put 0 into sFrame1
      put sBlendCounter / sBlendTime into sBlend
      add xt3d_GetFrameTime() to sBlendCounter
      put sBlend into sBlendProgress
      if sNext = 1 then
         xt3d_UpdateModelAnimationEx sModel, sFirst + sIndex0, sFrame0, sFirst + sIndex1, sFrame1, sBlend
      else
         xt3d_UpdateModelAnimationEx sModel, sFirst + sIndex1, sFrame1, sFirst + sIndex0, sFrame0, sBlend
      end if
      if sBlend > 1 then
         if sCurrent = 0 then
            put 0 into sFrame0
         else
            put 0 into sFrame1
         end if
         put sNext into sCurrent
         put 0 into sBlend
         put false into sTransition
         put 0 into sBlendCounter
      end if
   else if sCurrent = 0 then
      add sSpeed0 to sFrame0
      if sFrame0 >= xtKeyframes(sIndex0) then put 0 into sFrame0
      xt3d_UpdateModelAnimation sModel, sFirst + sIndex0, sFrame0
   else
      add sSpeed1 to sFrame1
      if sFrame1 >= xtKeyframes(sIndex1) then put 0 into sFrame1
      xt3d_UpdateModelAnimation sModel, sFirst + sIndex1, sFrame1
   end if
end xtExUpdate

on xtExDraw
   local tW, tH, tKeys0, tKeys1, i
   put xt3d_GetScreenWidth() into tW
   put xt3d_GetScreenHeight() into tH
   put xtKeyframes(sIndex0) into tKeys0
   put xtKeyframes(sIndex1) into tKeys1
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xt3d_DrawModel sModel, 0, 0, 0, 1, 255,255,255,255
   xt3d_DrawGrid 10, 1
   xt3d_EndMode3D
   if sTransition then xt3d_DrawText "ANIM TRANSITION BLENDING!", 170, 50, 30, 0,121,241,255   -- BLUE

   -- a speed slider is disabled while the list above it is open (raylib's dropdownEditMode)
   if xtGuiOpenBox() is "10,10,160,24" then xtGuiDisable
   xtGuiSlider 10, 38, 160, 12, empty, format("x%.1f", sSpeed0), sSpeed0, 0.1, 2
   xtGuiEnable
   if xtGuiOpenBox() is (tW - 170) & ",10,160,24" then xtGuiDisable
   xtGuiSlider tW - 170, 38, 160, 12, format("%.1fx", sSpeed1), empty, sSpeed1, 0.1, 2
   xtGuiEnable

   xtGuiDropdownBox 10, 10, 160, 24, sNames, sIndex0, 1   -- DROPDOWN_ITEMS_SPACING 1
   xtGuiProgressBar 180, 14, 440, 16, empty, empty, sBlendProgress, 0, 1, (sNext <> 1)   -- right to left when blending back
   xtGuiDropdownBox tW - 170, 10, 160, 24, sNames, sIndex1, 1

   xtGuiSetTextSize 10 * 2   -- GuiGetFont().baseSize*2: raygui's font is 10 pixels
   xtGuiText "PRESS SPACE to START BLENDING", 0, tH - 100, tW, 40, "center", xtGuiLabelColor(0)
   xtGuiSetTextSize 10

   if sCount > 0 then
      xtGuiProgressBar 60, tH - 60, tW - 180, 20, "ANIM 0", format("FRAME: %.2f / %d", sFrame0, tKeys0), sFrame0, 0, tKeys0
      repeat with i = 0 to tKeys0 - 1
         xt3d_DrawRectangle 60 + trunc((tW - 180) / tKeys0 * i), tH - 60, 1, 20, 0,121,241,255   -- BLUE
      end repeat
      xtGuiProgressBar 60, tH - 30, tW - 180, 20, "ANIM 1", format("FRAME: %.2f / %d", sFrame1, tKeys1), sFrame1, 0, tKeys1
      repeat with i = 0 to tKeys1 - 1
         xt3d_DrawRectangle 60 + trunc((tW - 180) / tKeys1 * i), tH - 30, 1, 20, 0,121,241,255
      end repeat
   end if
end xtExDraw

on xtExFree
   if sCount > 0 then xt3d_UnloadModelAnimations sFirst
   if sModel > 0 then xt3d_UnloadModel sModel
   if sSkin > 0 then xt3d_UnloadShader sSkin
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sCount
   put 0 into sModel
   put 0 into sSkin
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

-------------------------------------------------------------------------- the raygui controls, in xTalk

-- raylib's examples draw their sliders, checkboxes and buttons with raygui (a separate library the xt3d
-- bridge does not have). These handlers draw the same controls with the bridge's own calls and read the
-- mouse the same way: raygui 5.1-dev's default style (its colours, 1-pixel borders, 10-pixel text), each control
-- drawn and answered in one call while drawing. A value raygui changes through a pointer (&value) is a
-- parameter passed by reference here (@pValue). Not copied: raygui's font (raylib's default font instead),
-- icons, tooltips, keyboard focus. tools/make_example_xt.py adds this part to an example that calls xtGui...
-- State numbers as raygui's: 0 normal, 1 focused (mouse over), 2 pressed, 3 disabled.

local sGuiDrag       -- the slider being dragged ("x,y,w,h"), empty when none (raygui's exclusive mode)
local sGuiDisabled   -- true between xtGuiDisable and xtGuiEnable
local sGuiOpen       -- the dropdown box open now ("x,y,w,h"), empty when none
local sGuiEdit       -- the text box being typed in ("x,y,w,h"), empty when none
local sGuiTextSize   -- raygui's TEXT_SIZE (10 when empty): xtGuiSetTextSize 20 = GuiSetStyle(DEFAULT, TEXT_SIZE, 20)

local sGuiLabel      -- GuiSetStyle(LABEL, TEXT_COLOR_NORMAL, ...): the names' colour when nothing is over them

command xtGuiSetLabelColor pColor
   put pColor into sGuiLabel
end xtGuiSetLabelColor

-- the colour of a control's name (slider, checkbox, label, spinner, progress bar): raygui draws them as labels
function xtGuiLabelColor pState
   if pState = 0 and sGuiLabel is not empty then return sGuiLabel
   return xtGuiColor("text", pState)
end xtGuiLabelColor

command xtGuiSetTextSize pSize
   put pSize into sGuiTextSize
end xtGuiSetTextSize

function xtGuiSize
   if sGuiTextSize is empty then return 10
   return sGuiTextSize
end xtGuiSize

-- raygui's default colours: border, base, text; one line a state (normal, focused, pressed, disabled)
function xtGuiColor pPart, pState
   local tLine
   switch pState
      case 1
         put "91,178,217,255|201,239,254,255|108,155,188,255" into tLine
         break
      case 2
         put "4,146,199,255|151,232,255,255|54,139,175,255" into tLine
         break
      case 3
         put "181,193,194,255|230,233,233,255|174,183,184,255" into tLine
         break
      default
         put "131,131,131,255|201,201,201,255|104,104,104,255" into tLine
   end switch
   set the itemDelimiter to "|"
   switch pPart
      case "border"
         return item 1 of tLine
      case "base"
         return item 2 of tLine
      default
         return item 3 of tLine
   end switch
end xtGuiColor

-- GuiDrawRectangle: the base filled, then a border pBW thick (pBase empty = no fill, pBorder empty = none)
command xtGuiRect pX, pY, pW, pH, pBW, pBorder, pBase
   put trunc(pX) into pX
   put trunc(pY) into pY
   put trunc(pW) into pW
   put trunc(pH) into pH
   if pBase is not empty then
      xt3d_DrawRectangle pX, pY, pW, pH, item 1 of pBase, item 2 of pBase, item 3 of pBase, item 4 of pBase
   end if
   if pBW > 0 and pBorder is not empty then
      xt3d_DrawRectangle pX, pY, pW, pBW, item 1 of pBorder, item 2 of pBorder, item 3 of pBorder, item 4 of pBorder
      xt3d_DrawRectangle pX, pY + pBW, pBW, pH - 2 * pBW, item 1 of pBorder, item 2 of pBorder, item 3 of pBorder, item 4 of pBorder
      xt3d_DrawRectangle pX + pW - pBW, pY + pBW, pBW, pH - 2 * pBW, item 1 of pBorder, item 2 of pBorder, item 3 of pBorder, item 4 of pBorder
      xt3d_DrawRectangle pX, pY + pH - pBW, pW, pBW, item 1 of pBorder, item 2 of pBorder, item 3 of pBorder, item 4 of pBorder
   end if
end xtGuiRect

-- GuiDrawText: 10-pixel text in a box, pAlign left / center / right, in the middle of the box's height
command xtGuiText pText, pX, pY, pW, pH, pAlign, pColor
   local tW, tX
   if pText is empty then exit xtGuiText
   put xt3d_MeasureText(pText, xtGuiSize()) into tW
   switch pAlign
      case "center"
         put pX + pW / 2 - tW / 2 into tX
         break
      case "right"
         put pX + pW - tW into tX
         break
      default
         put pX into tX
   end switch
   xt3d_DrawText pText, trunc(tX), trunc(pY + pH / 2 - xtGuiSize() / 2), xtGuiSize(), item 1 of pColor, item 2 of pColor, item 3 of pColor, item 4 of pColor
end xtGuiText

-- 3 (disabled) between xtGuiDisable and xtGuiEnable, else 0
function xtGuiOff
   if sGuiDisabled is true then return 3
   return 0
end xtGuiOff

function xtGuiOver pX, pY, pW, pH
   return xt3d_CheckCollisionPointRec(xt3d_GetMouseX(), xt3d_GetMouseY(), pX, pY, pW, pH)
end xtGuiOver

-- the state of a plain control (button, checkbox): normal, focused or pressed, from the mouse
function xtGuiState pX, pY, pW, pH
   if sGuiDisabled is true then return 3
   if sGuiDrag is not empty or sGuiOpen is not empty then return 0   -- another control holds the mouse
   if not xtGuiOver(pX, pY, pW, pH) then return 0
   if xt3d_IsMouseButtonDown(0) then return 2
   return 1
end xtGuiState

-- the dropdown box open now as "x,y,w,h" (raygui's dropdownEditMode), empty when none. Examples ask this
-- function: sGuiOpen is declared below their own handlers, and LiveCode would give them a variable of their own
function xtGuiOpenBox
   return sGuiOpen
end xtGuiOpenBox

command xtGuiDisable
   put true into sGuiDisabled
end xtGuiDisable

command xtGuiEnable
   put false into sGuiDisabled
end xtGuiEnable

-- GuiButton: answers true the frame the mouse button is let go over it
function xtGuiButton pX, pY, pW, pH, pText
   local tState
   put xtGuiState(pX, pY, pW, pH) into tState
   xtGuiRect pX, pY, pW, pH, 2, xtGuiColor("border", tState), xtGuiColor("base", tState)
   xtGuiText pText, pX, pY, pW, pH, "center", xtGuiColor("text", tState)
   return tState is among the items of "1,2" and xt3d_IsMouseButtonReleased(0)
end xtGuiButton

-- GuiLabel: text, left aligned
command xtGuiLabel pX, pY, pW, pH, pText
   xtGuiText pText, pX, pY, pW, pH, "left", xtGuiLabelColor(xtGuiOff())
end xtGuiLabel

-- GuiCheckBox: the box, its text on the right; a click on either flips pChecked
command xtGuiCheckBox pX, pY, pW, pH, pText, @pChecked
   local tTW, tState
   put 0 into tTW
   if pText is not empty then put xt3d_MeasureText(pText, xtGuiSize()) + 2 into tTW
   put xtGuiState(pX, pY, pW + tTW + 4, pH) into tState
   if tState is among the items of "1,2" and xt3d_IsMouseButtonReleased(0) then put not (pChecked is true) into pChecked
   xtGuiRect pX, pY, pW, pH, 1, xtGuiColor("border", tState), empty
   if pChecked is true then
      xtGuiRect pX + 2, pY + 2, pW - 4, pH - 4, 0, empty, xtGuiColor("text", tState)
   end if
   xtGuiText pText, pX + pW + 4, pY, tTW, pH, "left", xtGuiLabelColor(tState)
end xtGuiCheckBox

-- GuiSliderBar: a bar filled from the left to pValue (pMin..pMax), names left and right of it
command xtGuiSliderBar pX, pY, pW, pH, pLeft, pRight, @pValue, pMin, pMax
   put xtGuiSliderMove(pX, pY, pW, pH, pLeft, pRight, pValue, pMin, pMax, 0) into pValue
end xtGuiSliderBar

-- GuiSlider: the same with a 16-pixel knob in place of the bar
command xtGuiSlider pX, pY, pW, pH, pLeft, pRight, @pValue, pMin, pMax
   put xtGuiSliderMove(pX, pY, pW, pH, pLeft, pRight, pValue, pMin, pMax, 16) into pValue
end xtGuiSlider

-- raygui's GuiSlider: drag (keeps going outside the bar while the button is held), draw, answer the value
function xtGuiSliderMove pX, pY, pW, pH, pLeft, pRight, pValue, pMin, pMax, pKnob
   local tState, tId, tMX, tFill, tSX, tSW
   put 0 into tState
   put pX & "," & pY & "," & pW & "," & pH into tId
   put xt3d_GetMouseX() into tMX
   if sGuiDisabled is true then
      put 3 into tState
   else if sGuiDrag is not empty then
      if not xt3d_IsMouseButtonDown(0) then
         put empty into sGuiDrag
      else if sGuiDrag is tId then
         put 2 into tState
         put (pMax - pMin) * ((tMX - pX - pKnob / 2) / (pW - pKnob)) + pMin into pValue
      end if
   else if sGuiOpen is empty and xtGuiOver(pX, pY, pW, pH) then
      if xt3d_IsMouseButtonDown(0) then
         put 2 into tState
         put tId into sGuiDrag
         put (pMax - pMin) * ((tMX - pX - pKnob / 2) / (pW - pKnob)) + pMin into pValue
      else
         put 1 into tState
      end if
   end if
   if tState <> 3 then put max(pMin, min(pMax, pValue)) into pValue
   put ((pValue - pMin) / (pMax - pMin)) * (pW - pKnob - 2) into tFill
   if pKnob > 0 then
      put max(pX + 1, min(pX + pW - pKnob - 1, pX + tFill)) into tSX
      put pKnob into tSW
   else
      put pX + 1 into tSX
      put min(tFill, pW - 2) into tSW
   end if
   xtGuiRect pX, pY, pW, pH, 1, xtGuiColor("border", tState), xtGuiColor("base", xtGuiOff())
   if tState = 0 then
      xtGuiRect tSX, pY + 2, tSW, pH - 4, 0, empty, xtGuiColor("base", 2)
   else
      xtGuiRect tSX, pY + 2, tSW, pH - 4, 0, empty, xtGuiColor("text", tState)
   end if
   if pLeft is not empty then
      xtGuiText pLeft, pX - xt3d_MeasureText(pLeft, xtGuiSize()) - 4, pY, xt3d_MeasureText(pLeft, xtGuiSize()), pH, "right", xtGuiLabelColor(tState)
   end if
   if pRight is not empty then
      xtGuiText pRight, pX + pW + 4, pY, xt3d_MeasureText(pRight, xtGuiSize()), pH, "left", xtGuiLabelColor(tState)
   end if
   return pValue
end xtGuiSliderMove

-- GuiProgressBar: filled to pValue, no mouse
-- (pFromRight true: fills from the right, raygui's GuiSetStyle(PROGRESSBAR, PROGRESS_SIDE, 1))
command xtGuiProgressBar pX, pY, pW, pH, pLeft, pRight, pValue, pMin, pMax, pFromRight
   local tFill
   put max(0, min(1, (pValue - pMin) / (pMax - pMin))) * (pW - 2) into tFill
   xtGuiRect pX, pY, pW, pH, 1, xtGuiColor("border", 0), empty
   if pFromRight is true then
      xtGuiRect pX + pW - 1 - tFill, pY + 2, tFill, pH - 4, 0, empty, xtGuiColor("base", 2)
   else
      xtGuiRect pX + 1, pY + 2, tFill, pH - 4, 0, empty, xtGuiColor("base", 2)
   end if
   if pLeft is not empty then
      xtGuiText pLeft, pX - xt3d_MeasureText(pLeft, xtGuiSize()) - 4, pY, xt3d_MeasureText(pLeft, xtGuiSize()), pH, "right", xtGuiLabelColor(0)
   end if
   if pRight is not empty then
      xtGuiText pRight, pX + pW + 4, pY, xt3d_MeasureText(pRight, xtGuiSize()), pH, "left", xtGuiLabelColor(0)
   end if
end xtGuiProgressBar

-- GuiLine: a 1-pixel line across the middle of the box, with its text 12 pixels in
command xtGuiLine pX, pY, pW, pH, pText
   local tC, tTW, tMid
   if sGuiDisabled is true then put xtGuiColor("border", 3) into tC
   else put "144,171,181,255" into tC   -- LINE_COLOR
   put trunc(pY + pH / 2) into tMid
   if pText is empty then
      xtGuiRect pX, tMid, pW, 1, 0, empty, tC
      exit xtGuiLine
   end if
   put xt3d_MeasureText(pText, xtGuiSize()) + 2 into tTW
   xtGuiRect pX, tMid, 8, 1, 0, empty, tC
   xtGuiText pText, pX + 12, pY, tTW, pH, "left", tC
   xtGuiRect pX + 12 + tTW + 4, tMid, pW - tTW - 16, 1, 0, empty, tC
end xtGuiLine

-- GuiGroupBox: three sides drawn, the top is a GuiLine with the title
command xtGuiGroupBox pX, pY, pW, pH, pText
   local tC
   put xtGuiColor("border", xtGuiOff()) into tC
   if sGuiDisabled is not true then put "144,171,181,255" into tC   -- LINE_COLOR
   xtGuiRect pX, pY, 1, pH, 0, empty, tC
   xtGuiRect pX, pY + pH - 1, pW, 1, 0, empty, tC
   xtGuiRect pX + pW - 1, pY, 1, pH, 0, empty, tC
   xtGuiLine pX, pY - 5, pW, 10, pText
end xtGuiGroupBox

-- GuiToggleGroup: pText's names (";" between) side by side, each pW wide, 2 pixels apart; pActive = the one on
command xtGuiToggleGroup pX, pY, pW, pH, pText, @pActive
   local tState, i, tX
   set the itemDelimiter to ";"
   put pX into tX
   repeat with i = 1 to the number of items of pText
      put xtGuiState(tX, pY, pW, pH) into tState
      if tState is among the items of "1;2" and xt3d_IsMouseButtonReleased(0) then put i - 1 into pActive
      if i - 1 = pActive and tState <> 3 then put 2 into tState
      xtGuiRect tX, pY, pW, pH, 1, xtGuiColor("border", tState), xtGuiColor("base", tState)
      xtGuiText item i of pText, tX, pY, pW, pH, "center", xtGuiColor("text", tState)
      set the itemDelimiter to ";"
      add pW + 2 to tX
   end repeat
end xtGuiToggleGroup

-- GuiSpinner: [-] value [+] (24-pixel buttons, 2 apart), the name on the left; whole numbers pMin..pMax
command xtGuiSpinner pX, pY, pW, pH, pText, @pValue, pMin, pMax
   local tBoxX, tBoxW, tState
   put pX + 26 into tBoxX
   put pW - 52 into tBoxW
   if xtGuiButton(pX, pY, 24, pH, "<") then subtract 1 from pValue
   if xtGuiButton(pX + pW - 24, pY, 24, pH, ">") then add 1 to pValue
   put max(pMin, min(pMax, pValue)) into pValue
   put xtGuiOff() into tState
   xtGuiRect tBoxX, pY, tBoxW, pH, 1, xtGuiColor("border", tState), xtGuiColor("base", tState)
   xtGuiText pValue, tBoxX, pY, tBoxW, pH, "center", xtGuiColor("text", tState)
   if pText is not empty then
      xtGuiText pText, pX - xt3d_MeasureText(pText, xtGuiSize()) - 4, pY, xt3d_MeasureText(pText, xtGuiSize()), pH, "right", xtGuiLabelColor(tState)
   end if
end xtGuiSpinner

-- GuiDropdownBox: shows item pActive of pText (";" between); a click opens the list below, a click on a name picks it.
-- pSpacing: pixels between the names (raygui's DROPDOWN_ITEMS_SPACING, 2 when empty)
command xtGuiDropdownBox pX, pY, pW, pH, pText, @pActive, pSpacing
   local tId, tState, i, tY, tN
   if pSpacing is empty then put 2 into pSpacing
   put pX & "," & pY & "," & pW & "," & pH into tId
   set the itemDelimiter to ";"
   put the number of items of pText into tN
   if sGuiOpen is tId then
      xtGuiRect pX, pY, pW, pH * (tN + 1) + pSpacing * tN, 1, xtGuiColor("border", 2), xtGuiColor("base", 0)
      xtGuiText item pActive + 1 of pText, pX, pY, pW, pH, "center", xtGuiColor("text", 2)
      repeat with i = 1 to tN
         put pY + i * (pH + pSpacing) into tY
         put 0 into tState
         if xtGuiOver(pX, tY, pW, pH) then
            put 1 into tState
            if xt3d_IsMouseButtonReleased(0) then put i - 1 into pActive
         end if
         if i - 1 = pActive then put 2 into tState
         if tState > 0 then xtGuiRect pX, tY, pW, pH, 1, xtGuiColor("border", tState), xtGuiColor("base", tState)
         set the itemDelimiter to ";"
         xtGuiText item i of pText, pX, tY, pW, pH, "center", xtGuiColor("text", tState)
      end repeat
      if xt3d_IsMouseButtonReleased(0) then put empty into sGuiOpen
      exit xtGuiDropdownBox
   end if
   put xtGuiState(pX, pY, pW, pH) into tState
   if tState is among the items of "1;2" and xt3d_IsMouseButtonReleased(0) then put tId into sGuiOpen
   xtGuiRect pX, pY, pW, pH, 1, xtGuiColor("border", tState), xtGuiColor("base", tState)
   xtGuiText item pActive + 1 of pText, pX, pY, pW, pH, "center", xtGuiColor("text", tState)
   xtGuiText "v", pX + pW - 16, pY, 10, pH, "left", xtGuiColor("text", tState)
end xtGuiDropdownBox

-- GuiTextBox: a box of text; a click in it starts typing (characters from GetCharPressed, Backspace),
-- a click outside or Enter ends it. Answers true the frame typing ends (raygui's result), like raygui
function xtGuiTextBox pX, pY, pW, pH, @pText, pMax
   local tId, tState, tC, tEnded
   put pX & "," & pY & "," & pW & "," & pH into tId
   put false into tEnded
   if sGuiEdit is tId then
      put 2 into tState
      repeat 32 times   -- GetCharPressed answers 0 when the queue is empty (at most 32 a frame, like raylib's queue)
         put xt3d_GetCharPressed() into tC
         if tC is empty or tC = 0 then exit repeat
         if the number of chars of pText < pMax then put numToCodepoint(tC) after pText
      end repeat
      if xt3d_IsKeyPressed(259) or xt3d_IsKeyPressedRepeat(259) then delete char -1 of pText   -- KEY_BACKSPACE
      if xt3d_IsKeyPressed(257) or (xt3d_IsMouseButtonPressed(0) and not xtGuiOver(pX, pY, pW, pH)) then
         put empty into sGuiEdit
         put true into tEnded
      end if
   else
      put xtGuiState(pX, pY, pW, pH) into tState
      if tState = 2 and xt3d_IsMouseButtonPressed(0) then put tId into sGuiEdit
   end if
   if tState = 1 then
      xtGuiRect pX, pY, pW, pH, 1, xtGuiColor("border", 1), xtGuiColor("base", 0)
   else
      xtGuiRect pX, pY, pW, pH, 1, xtGuiColor("border", tState), xtGuiColor("base", tState)
   end if
   if sGuiEdit is tId then
      xtGuiText pText & "_", pX + 4, pY, pW - 8, pH, "left", xtGuiColor("text", 2)
   else
      xtGuiText pText, pX + 4, pY, pW - 8, pH, "left", xtGuiColor("text", tState)
   end if
   return tEnded
end xtGuiTextBox

-- GuiScrollPanel (vertical only): a box whose content (pContentH tall) scrolls with the mouse wheel or by
-- dragging the 12-pixel bar on the right; pOffY = the content's offset (0 or below); answers the view x,y,w,h
-- (the part of the box the content shows in: draw it inside BeginScissorMode, as raylib's example does)
function xtGuiScrollPanel pX, pY, pW, pH, pContentH, @pOffY
   local tVX, tVY, tVW, tVH, tBar, tRange, tThumbH, tThumbY, tId, tMY
   put pX + 1 into tVX
   put pY + 1 into tVY
   put pW - 2 into tVW
   put pH - 2 into tVH
   put pContentH > tVH into tBar
   if tBar then subtract 12 from tVW
   put max(0, pContentH - tVH) into tRange
   if sGuiDisabled is not true and xtGuiOver(pX, pY, pW, pH) then add xt3d_GetMouseWheelMove() * 12 to pOffY   -- SCROLL_SPEED
   put pX & "," & pY & "," & pW & "," & pH & ",bar" into tId
   if tBar then
      put max(16, tVH * tVH / pContentH) into tThumbH
      put xt3d_GetMouseY() into tMY
      if sGuiDrag is tId then
         if xt3d_IsMouseButtonDown(0) then put -((tMY - tVY - tThumbH / 2) / (tVH - tThumbH)) * tRange into pOffY
         else put empty into sGuiDrag
      else if sGuiDrag is empty and sGuiOpen is empty and xtGuiOver(tVX + tVW, tVY, 12, tVH) and xt3d_IsMouseButtonDown(0) then
         put tId into sGuiDrag
         put -((tMY - tVY - tThumbH / 2) / (tVH - tThumbH)) * tRange into pOffY
      end if
   end if
   put max(-tRange, min(0, pOffY)) into pOffY
   xtGuiRect pX, pY, pW, pH, 1, xtGuiColor("border", xtGuiOff()), "245,245,245,255"   -- BACKGROUND_COLOR
   if tBar then
      put tVY - pOffY / max(1, tRange) * (tVH - tThumbH) into tThumbY
      xtGuiRect tVX + tVW, tVY, 12, tVH, 0, empty, xtGuiColor("base", 3)
      xtGuiRect tVX + tVW + 1, tThumbY, 10, tThumbH, 0, empty, xtGuiColor("text", 0)
   end if
   return tVX & "," & tVY & "," & tVW & "," & tVH
end xtGuiScrollPanel

-- GuiListViewEx: pItems one a line; 28-pixel rows 2 apart (LIST_ITEMS_HEIGHT, LIST_ITEMS_SPACING), text pPadding
-- from the left (TEXT_PADDING; raygui's TEXT_ALIGNMENT left). pScroll = the first row shown, pActive = the row
-- clicked (-1 none; a second click unselects), pFocus = the row under the mouse; all 0-based as raygui's.
-- The wheel scrolls; the 12-pixel bar on the right (SCROLLBAR_WIDTH) can be dragged. Not copied: the bar's arrows.
command xtGuiListView pX, pY, pW, pH, pItems, @pScroll, @pActive, @pFocus, pPadding
   local tCount, tBar, tIX, tIY, tIW, tVisible, i, tState, tRow, tY, tId, tThumbH, tThumbY, tTrackH, tMY, tRange
   put the number of lines of pItems into tCount
   put (28 + 2) * tCount > pH into tBar
   put pX + 2 into tIX
   put pY + 2 + 1 into tIY
   put pW - 2 * 2 - 1 into tIW
   if tBar then subtract 12 from tIW
   put min(tCount, trunc(pH / (28 + 2))) into tVisible
   if pScroll < 0 or pScroll > tCount - tVisible then put 0 into pScroll
   put tCount - tVisible into tRange
   put xtGuiOff() into tState
   put pX & "," & pY & "," & pW & "," & pH & ",list" into tId
   if tState = 0 and sGuiOpen is empty and (sGuiDrag is empty or sGuiDrag is tId) then
      if xtGuiOver(pX, pY, pW, pH) then
         put 1 into tState
         repeat with i = 0 to tVisible - 1
            if xtGuiOver(tIX, tIY + i * 30, tIW, 28) then
               put pScroll + i into pFocus
               if xt3d_IsMouseButtonPressed(0) and sGuiDrag is empty then
                  if pActive = pScroll + i then put -1 into pActive
                  else put pScroll + i into pActive
               end if
               exit repeat
            end if
         end repeat
         if tBar then
            put max(0, min(tRange, pScroll - trunc(xt3d_GetMouseWheelMove()))) into pScroll
         end if
      else
         put -1 into pFocus
      end if
      -- dragging the bar
      if tBar then
         put pH - 2 into tTrackH
         put max(16, tTrackH * tVisible / tCount) into tThumbH
         put xt3d_GetMouseY() into tMY
         if sGuiDrag is tId then
            if xt3d_IsMouseButtonDown(0) then
               put max(0, min(tRange, round((tMY - pY - 1 - tThumbH / 2) / max(1, tTrackH - tThumbH) * tRange))) into pScroll
            else
               put empty into sGuiDrag
            end if
         else if sGuiDrag is empty and xtGuiOver(pX + pW - 1 - 12, pY + 1, 12, tTrackH) and xt3d_IsMouseButtonPressed(0) then
            put tId into sGuiDrag
         end if
      end if
   end if
   xtGuiRect pX, pY, pW, pH, 1, xtGuiColor("border", tState), "245,245,245,255"   -- BACKGROUND_COLOR
   repeat with i = 0 to tVisible - 1
      put pScroll + i into tRow
      put tIY + i * 30 into tY
      if tState = 3 then
         if tRow = pActive then xtGuiRect tIX, tY, tIW, 28, 1, xtGuiColor("border", 3), xtGuiColor("base", 3)
         xtGuiText line tRow + 1 of pItems, tIX + pPadding, tY, tIW - pPadding, 28, "left", xtGuiColor("text", 3)
      else if tRow = pActive then
         xtGuiRect tIX, tY, tIW, 28, 1, xtGuiColor("border", 2), xtGuiColor("base", 2)
         xtGuiText line tRow + 1 of pItems, tIX + pPadding, tY, tIW - pPadding, 28, "left", xtGuiColor("text", 2)
      else if tRow = pFocus then
         xtGuiRect tIX, tY, tIW, 28, 1, xtGuiColor("border", 1), xtGuiColor("base", 1)
         xtGuiText line tRow + 1 of pItems, tIX + pPadding, tY, tIW - pPadding, 28, "left", xtGuiColor("text", 1)
      else
         xtGuiText line tRow + 1 of pItems, tIX + pPadding, tY, tIW - pPadding, 28, "left", xtGuiColor("text", 0)
      end if
   end repeat
   if tBar then
      put pH - 2 into tTrackH
      put max(16, tTrackH * tVisible / tCount) into tThumbH
      put pY + 1 + pScroll / max(1, tRange) * (tTrackH - tThumbH) into tThumbY
      xtGuiRect pX + pW - 1 - 12, pY + 1, 12, tTrackH, 0, empty, xtGuiColor("base", 3)
      xtGuiRect pX + pW - 1 - 12 + 1, tThumbY, 10, tThumbH, 0, empty, xtGuiColor("text", 0)
   end if
end xtGuiListView
