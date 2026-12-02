script "ExamplesBrowser"
-- ===========================================================================================
-- ExamplesBrowser: every raylib example (227) and our xTalk versions of them, in one list (x1-16).
-- Pick one: what it shows, its keys, and whether our version is built. Built ones run two ways:
--   Run in xt3d     opens the example stack here (LiveCode + the xt3d extension: load it first,
--                   Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test)
--   Run in Python   the same xTalk file in the Python engine (xtalk_py), its own window at 200,32,
--                   started through WSL (tools/play_example_xt.sh). Works when this stack is opened
--                   from \\wsl$\Ubuntu\home\igame3d\projects\xt3D_Raylib_Livecode_Bridge\examples_xt\
-- Not built yet: the list says what each still needs (from reference/raylib_examples/PLAN_OUR_EXAMPLES.md).
-- Double-click a built one = Run in xt3d.
-- GPL-3.0, xAction 2026. The examples are raylib's (Ramon Santamaria and contributors, zlib/libpng).
-- ===========================================================================================

constant kW = 820
constant kH = 520

local sRowA      -- sRowA[name] = category|built(true/false)|xt3d today|missing|needs files|stars
local sNames     -- every example name in the plan's order
local sShown     -- the names in the list now, one a line

on openStack
   set the title of me to "FOR OWNER | raylib Examples (xTalk) - pick one, then Run"
   -- build the card only when it is empty: this script-only file always is; a stack saved from it (File > Save As
   -- .livecode) keeps the layout its owner made. The handlers find the controls by name (Head, Category, BuiltOnly...)
   if there is not a field "Head" of this card then
      set the rect of me to 200, 32, 200 + kW, 32 + kH
      set the resizable of me to false
      xbBuildCard
   end if
   xbLoadPlan
   xbFillList
   show stack (the mainStack of me)
end openStack

on closeStackRequest
   set the destroyStack of me to true
   close stack (the mainStack of me)
end closeStackRequest

-------------------------------------------------------------------------- where things are

-- this stack's folder (examples_xt), with a slash at the end
function xbFolder
   local tPath
   put the effective filename of me into tPath
   set the itemDelimiter to "/"
   delete item -1 of tPath
   return tPath & "/"
end xbFolder

-- the same folder as WSL sees it (/home/...), or empty when this is not a WSL path
function xbLinuxFolder
   local tPath, tAt
   put xbFolder() into tPath
   if the platform is not "Win32" then return tPath
   replace "\" with "/" in tPath
   -- //wsl$/Ubuntu/home/... or //wsl.localhost/Ubuntu/home/...
   if not (tPath begins with "//wsl") then return empty
   put offset("/home/", tPath) into tAt
   if tAt is 0 then return empty
   return char tAt to -1 of tPath
end xbLinuxFolder

-------------------------------------------------------------------------- the card

on xbBuildCard
   local tControl
   repeat with tControl = the number of controls of this card down to 1
      delete control tControl of this card
   end repeat
   set the backgroundColor of this card to 245,245,245   -- raylib's RAYWHITE

   -- colours first, then create (template colours: owner rule)
   set the textFont of the templateField to "Segoe UI"
   set the textSize of the templateField to 12
   set the backgroundColor of the templateField to 255,255,255
   set the foregroundColor of the templateField to 30,30,30
   set the borderColor of the templateField to 200,200,200
   set the backgroundColor of the templateButton to 0,121,241   -- BLUE
   -- button text: LiveCode draws its own button face here, so black reads; OXT-Beyond paints the blue, so white
   -- (owner, 28 Nov; OXT-Beyond's engine says "9.7.1-BeyondEngine" in the version)
   if the version contains "Beyond" then
      set the foregroundColor of the templateButton to 255,255,255
   else
      set the foregroundColor of the templateButton to 0,0,0
   end if
   set the hiliteColor of the templateButton to 0,82,172       -- DARKBLUE
   set the textFont of the templateButton to "Segoe UI"
   set the textSize of the templateButton to 12

   create field "Head"
   set the rect of field "Head" to 12, 10, kW - 12, 40
   set the lockText of field "Head" to true
   set the showBorder of field "Head" to false
   set the opaque of field "Head" to false
   set the textSize of field "Head" to 18
   set the textStyle of field "Head" to "bold"

   create button "Category"
   set the style of button "Category" to "menu"
   set the menuMode of button "Category" to "option"
   set the text of button "Category" to "All categories" & cr & "core" & cr & "shapes" & cr & "models" & cr & \
         "textures" & cr & "text" & cr & "shaders" & cr & "audio" & cr & "others"
   set the menuHistory of button "Category" to 1
   set the rect of button "Category" to 12, 48, 172, 72

   create button "BuiltOnly"
   set the style of button "BuiltOnly" to "checkbox"
   set the label of button "BuiltOnly" to "built only"
   set the foregroundColor of button "BuiltOnly" to 30,30,30
   set the opaque of button "BuiltOnly" to false
   set the hilite of button "BuiltOnly" to false
   set the rect of button "BuiltOnly" to 184, 48, 300, 72

   create field "List"
   set the rect of field "List" to 12, 80, 312, kH - 12
   set the lockText of field "List" to true
   set the listBehavior of field "List" to true
   set the dontWrap of field "List" to true
   set the vScrollbar of field "List" to true
   set the textFont of field "List" to "Consolas"

   create field "Info"
   set the rect of field "Info" to 324, 48, kW - 12, kH - 60
   set the lockText of field "Info" to true
   set the vScrollbar of field "Info" to true

   create button "Run in xt3d"
   set the rect of button "Run in xt3d" to 324, kH - 48, 494, kH - 16
   create button "Run in Python"
   set the rect of button "Run in Python" to 504, kH - 48, 674, kH - 16
   create button "Folder"
   set the label of button "Folder" to "Show folder"
   set the rect of button "Folder" to 684, kH - 48, kW - 12, kH - 16
   -- the templates back to LiveCode's own, so what the IDE makes next is not blue
   reset the templateButton
   reset the templateField
end xbBuildCard

-------------------------------------------------------------------------- the list

-- read the plan's table: | # | category | example | stars | lines | xt3d today | missing | xTalk does | needs files | calls | built |
on xbLoadPlan
   local tText, tLine, tName, tBuilt, tBuiltCount
   put empty into sRowA
   put empty into sNames
   put 0 into tBuiltCount
   put url ("file:" & xbFolder() & "../reference/raylib_examples/PLAN_OUR_EXAMPLES.md") into tText
   set the itemDelimiter to "|"
   repeat for each line tLine in tText
      if item 2 of tLine is not a number then next repeat
      put word 1 of item 4 of tLine into tName
      if tName is empty then next repeat
      -- a row counts as built when its script is really there (the plan may be behind)
      put there is a file (xbFolder() & word 1 of item 3 of tLine & "/" & tName & ".livecodescript") into tBuilt
      if tBuilt then add 1 to tBuiltCount
      put word 1 of item 3 of tLine & "|" & tBuilt & "|" & word 1 to -1 of item 7 of tLine & "|" & \
            word 1 to -1 of item 8 of tLine & "|" & word 1 to -1 of item 10 of tLine & "|" & \
            word 1 of item 5 of tLine into sRowA[tName]
      put tName & cr after sNames
   end repeat
   set the itemDelimiter to ","
   delete the last char of sNames
   put "raylib Examples in xTalk:" && tBuiltCount && "of" && the number of lines of sNames && "built" \
         into field "Head"
end xbLoadPlan

on xbFillList
   local tCat, tOnly, tName, tRow, tLines, tCount
   put the label of button "Category" into tCat
   put the hilite of button "BuiltOnly" into tOnly
   put empty into sShown
   put empty into tLines
   set the itemDelimiter to "|"
   repeat for each line tName in sNames
      put sRowA[tName] into tRow
      if tCat is not "All categories" and item 1 of tRow is not tCat then next repeat
      if tOnly and item 2 of tRow is not true then next repeat
      put tName & cr after sShown
      if item 2 of tRow is true then
         put "built  " & tName & cr after tLines
      else
         put "       " & tName & cr after tLines
      end if
   end repeat
   set the itemDelimiter to ","
   delete the last char of sShown
   delete the last char of tLines
   put tLines into field "List"
   -- the ones not built in grey
   repeat with tCount = 1 to the number of lines of sShown
      if not (char 1 to 5 of line tCount of field "List" is "built") then
         set the foregroundColor of line tCount of field "List" to 150,150,150
      end if
   end repeat
   if sShown is not empty then
      set the hilitedLine of field "List" to 1
   end if
   xbShowInfo
end xbFillList

function xbPicked
   local tLine
   put the hilitedLine of field "List" into tLine
   if tLine is empty or tLine is 0 then return empty
   return line tLine of sShown
end xbPicked

-- the header lines of a built example: What it shows / Keys
function xbHeader pPath, pWhat
   local tText, tLine, tRest
   put url ("file:" & pPath) into tText
   repeat for each line tLine in tText
      if tLine begins with ("-- " & pWhat & ":") then
         put char (length(pWhat) + 5) to -1 of tLine into tRest
         return word 1 to -1 of tRest
      end if
      if tLine begins with "constant" then exit repeat
   end repeat
   return empty
end xbHeader

on xbShowInfo
   local tName, tRow, tPath, tText
   put xbPicked() into tName
   if tName is empty then
      put empty into field "Info"
      xbEnableRun false
      exit xbShowInfo
   end if
   put sRowA[tName] into tRow
   set the itemDelimiter to "|"
   put xbFolder() & item 1 of tRow & "/" & tName & ".livecodescript" into tPath
   put tName & cr & "category " & item 1 of tRow & ", raylib stars " & item 6 of tRow & cr & cr into tText
   if item 2 of tRow is true then
      put "Shows: " & xbHeader(tPath, "What it shows") & cr & cr after tText
      put "Keys: " & xbHeader(tPath, "Keys") & cr & cr after tText
      put "Our xTalk version: examples_xt/" & item 1 of tRow & "/" & tName & ".livecodescript" after tText
      xbEnableRun true
   else
      put "Not built yet." & cr & cr after tText
      put "With xt3d as it is: " & item 3 of tRow & cr after tText
      if item 4 of tRow is not "-" and item 4 of tRow is not empty then
         put "The bridge still needs: " & item 4 of tRow & cr after tText
      end if
      if item 5 of tRow is not "-" and item 5 of tRow is not empty then
         put "Files it loads: " & item 5 of tRow & cr after tText
      end if
      xbEnableRun false
   end if
   set the itemDelimiter to ","
   put tText into field "Info"
   set the textStyle of line 1 of field "Info" to "bold"
   set the textSize of line 1 of field "Info" to 16
end xbShowInfo

on xbEnableRun pOn
   set the enabled of button "Run in xt3d" to pOn
   set the enabled of button "Run in Python" to (pOn and xbLinuxFolder() is not empty)
end xbEnableRun

-------------------------------------------------------------------------- running

on xbRunXt3d
   local tName, tRow, tPath
   put xbPicked() into tName
   put sRowA[tName] into tRow
   set the itemDelimiter to "|"
   if item 2 of tRow is not true then exit xbRunXt3d
   -- the example starts itself when it opens (and says so if xt3d is not loaded or another view is open);
   -- already open (stopped with Esc): opening sends nothing, so it is started again
   put xbFolder() & item 1 of tRow & "/" & tName & ".livecodescript" into tPath
   if there is a stack tName and the mode of stack tName > 0 then
      go stack tName
      send "xtExStart" to stack tName
   else
      open stack tPath
   end if
end xbRunXt3d

on xbRunPython
   local tName, tLinux, tScript, tCmd
   put xbPicked() into tName
   put xbLinuxFolder() into tLinux
   if tName is empty or tLinux is empty then exit xbRunPython
   -- examples_xt/ -> the projects folder -> xtalk_py/tools/play_example_xt.sh
   set the itemDelimiter to "/"
   put item 1 to -3 of tLinux & "/xtalk_py/tools/play_example_xt.sh" into tScript
   set the itemDelimiter to ","
   if the platform is "Win32" then
      set the hideConsoleWindows to true
      -- start ... /b: shell() comes back at once; the output goes to NUL so it has nothing to wait for
      put "start " & quote & quote & " /b wsl.exe -d Ubuntu -e sh " & tScript && tName & " > NUL 2>&1" into tCmd
   else
      put "sh " & quote & tScript & quote && tName && "> /dev/null 2>&1 &" into tCmd
   end if
   get shell(tCmd)
end xbRunPython

on xbShowFolder
   local tName, tRow, tPath
   put xbPicked() into tName
   put sRowA[tName] into tRow
   set the itemDelimiter to "|"
   put xbFolder() & item 1 of tRow into tPath
   set the itemDelimiter to ","
   if the platform is "Win32" then
      replace "/" with "\" in tPath
      launch document tPath
   end if
end xbShowFolder

-------------------------------------------------------------------------- what the controls send here

on mouseUp
   switch the short name of the target
      case "Run in xt3d"
         xbRunXt3d
         break
      case "Run in Python"
         xbRunPython
         break
      case "Folder"
         xbShowFolder
         break
      case "BuiltOnly"
         xbFillList
         break
      case "List"   -- (selectionChanged does this too; a click here as well, for every engine)
         xbShowInfo
         break
   end switch
end mouseUp

on mouseDoubleUp
   if the short name of the target is "List" and the enabled of button "Run in xt3d" then xbRunXt3d
end mouseDoubleUp

on menuPick pItem
   if the short name of the target is "Category" then xbFillList
end menuPick

on selectionChanged
   if the short name of the target is "List" then xbShowInfo
end selectionChanged
