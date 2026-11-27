script "face_studio"
######################################################################################
## FACE STUDIO  (LIB_FACE, 26 Nov 2026, Claude Opus, from the owner's note:
## "organize and provide gui controls for our different methods ... EVERYTHING CAN BE A FACE")
##
## LEFT   SOURCE: where the face comes from
##          Library  every face in LIB_FACE/faces (and the FaceKit samples)
##          Maker    FaceKit's recipe: seed, human/robot, hat, 8 expressions
##          Depth    xt3d's 3D depth face: mouth open, smile (levels 0-9)
##          Things   pareidolia: a house, a moon, a socket ... with a face cut in
##          Presets  a saved mix of source, face, look and settings (LIB_FACE/presets + your own)
##        The Maker's face controls (head, chin, eye width/height/distance/slant, mouth, lips)
##        are sliders built from recipe.tsv
## MIDDLE the face, big, in the chosen LOOK
## RIGHT  LOOK: the 10 line looks (looks.tsv) and their settings (opts.tsv, sliders built from
##        the table), colour, glow, line width
## BOTTOM the same face in every look; click one to take it
##
## KEYS   R random (Maker, Things)   1-9, 0 pick a look   Left/Right previous/next expression
## SAVES  Documents/Data/Grids/Faces through LIB_DATA (else LIB_FACE/user): <name>.txt (the grid),
##        <name>.lines.txt (the segments of the look), <name>.face.txt (source, look, settings)
## NEEDS  livecode/lib_face.livecodescript (beside this file); xt3d's demos/xt3d_face.livecodescript
##        for the Depth source (found beside LIB_FACE; without it Depth says so)
## ENGINE plain xTalk graphics on a card: NOT Vibecode3D (Engine 1), NOT xRay (Engine 2). The
##        segments it draws are the same ones the engines can take (FaceKit.Segments).
######################################################################################

constant kW = 1200
constant kH = 720
constant kStageL = 240
constant kStageT = 30
constant kStageR = 900
constant kStageB = 520
constant kRightL = 910
constant kRightR = 1190
constant kThumbT = 532
constant kThumbB = 700
constant kSources = "Library,Maker,Depth,Things,Presets"
constant kColours = "124,255,124|64,224,255|255,190,64|255,90,220|235,235,240"
constant kColourNames = "green,cyan,amber,magenta,white"
constant kBg = "15,9,21"
constant kPanel = "34,34,42"
constant kText = "220,220,224"
constant kDim = "140,140,152"
constant kAccent = "64,224,255"
constant kBorder = "70,70,86"
constant kStage = "6,8,14"
constant kPick = "60,100,160"

local sBuilt, sSource, sLook, sOpts, sOptTable, sLookTable, sGrid, sName
local sSeed, sKind, sTop, sExpr, sThing, sThingSeed, sOpen, sSmile, sColour, sGlow, sWidth
local sThumbMsg, sHasDepth, sUserFolder, sRecipe, sRecipeTable

-------------------------------------------------------------------- open and close

on preOpenStack
   set the title of me to "FOR OWNER | Face Studio"
   set the rect of me to 200, 32, 200 + kW, 32 + kH
   set the backgroundColor of me to kBg
   if there is not a file (FS.Folder() & "/livecode/lib_face.livecodescript") then
      answer "Not found:" && FS.Folder() & "/livecode/lib_face.livecodescript"
      exit preOpenStack
   end if
   start using stack (FS.Folder() & "/livecode/lib_face.livecodescript")
   put false into sHasDepth
   if there is a file (FS.Projects() & "/xt3D_Raylib_Livecode_Bridge/demos/xt3d_face.livecodescript") then
      start using stack (FS.Projects() & "/xt3D_Raylib_Livecode_Bridge/demos/xt3d_face.livecodescript")
      put true into sHasDepth
   end if
   FS.UseData
   FS.ReadTables
   FS.Defaults
   if sBuilt is not true then FS.Build
   put true into sBuilt
   FS.ShowSource "Library"
end preOpenStack

on closeStackRequest
   if sThumbMsg is not empty then cancel sThumbMsg
   set the destroyStack of me to true
   close stack (the mainStack of me)
end closeStackRequest

-- the folder this file is in (LIB_FACE)
function FS.Folder
   local tF
   put the effective filename of me into tF
   set the itemDel to "/"
   delete the last item of tF
   return tF
end FS.Folder

-- the projects folder (the one LIB_FACE is in)
function FS.Projects
   local tF
   put FS.Folder() into tF
   set the itemDel to "/"
   delete the last item of tF
   return tF
end FS.Projects

-- saves go to the Data folder through LIB_DATA when it is there, else LIB_FACE/user
command FS.UseData
   local tData
   put FS.Projects() & "/LIB_DATA/livecode/lib_data.livecodescript" into tData
   put empty into sUserFolder
   if there is a file tData then
      try
         start using stack tData
         put Data.Folder("Grids", "Faces") into sUserFolder
      catch tErr
         put empty into sUserFolder
      end try
   end if
   if sUserFolder is empty then
      put FS.Folder() & "/user" into sUserFolder
      if there is not a folder sUserFolder then create folder sUserFolder
   end if
end FS.UseData

-- looks.tsv and opts.tsv: the controls are built from them
command FS.ReadTables
   local tLine
   put empty into sLookTable
   put empty into sOptTable
   set the itemDel to tab
   repeat for each line tLine in textDecode(url ("binfile:" & FS.Folder() & "/looks.tsv"), "UTF-8")
      replace numToChar(13) with empty in tLine
      if tLine is empty or item 1 of tLine is "look" then next repeat
      put item 2 of tLine into sLookTable[item 1 of tLine]["what"]
      put item 3 of tLine into sLookTable[item 1 of tLine]["opts"]
   end repeat
   repeat for each line tLine in textDecode(url ("binfile:" & FS.Folder() & "/opts.tsv"), "UTF-8")
      replace numToChar(13) with empty in tLine
      if tLine is empty or item 1 of tLine is "opt" then next repeat
      put item 2 of tLine into sOptTable[item 1 of tLine]["min"]
      put item 3 of tLine into sOptTable[item 1 of tLine]["max"]
      put item 4 of tLine into sOptTable[item 1 of tLine]["default"]
      put item 5 of tLine into sOptTable[item 1 of tLine]["what"]
      put item 1 of tLine & cr after sOptTable["_order"]
   end repeat
   put empty into sRecipeTable
   repeat for each line tLine in textDecode(url ("binfile:" & FS.Folder() & "/recipe.tsv"), "UTF-8")
      replace numToChar(13) with empty in tLine
      if tLine is empty or item 1 of tLine is "key" then next repeat
      put item 2 of tLine into sRecipeTable[item 1 of tLine]["min"]
      put item 3 of tLine into sRecipeTable[item 1 of tLine]["max"]
      put item 4 of tLine into sRecipeTable[item 1 of tLine]["what"]
      put item 1 of tLine & cr after sRecipeTable["_order"]
   end repeat
end FS.ReadTables

command FS.Defaults
   local tOpt
   put "mesh" into sLook
   put "Sarge" into sSeed
   put "human" into sKind
   put "campaign" into sTop
   FS.SeedRecipe
   put "angry" into sExpr
   put "house" into sThing
   put 1 into sThingSeed
   put 0.2 into sOpen
   put 0.5 into sSmile
   put 1 into sColour
   put true into sGlow
   put 2 into sWidth
   repeat for each line tOpt in sOptTable["_order"]
      put sOptTable[tOpt]["default"] into sOpts[tOpt]
   end repeat
   put 1 into sOpts["seed"]
end FS.Defaults

-------------------------------------------------------------------- building the window

-- colour a template before every create (the owner's rule)
command FS.Template pType
   switch pType
      case "button"
         reset the templateButton
         set the style of the templateButton to "rectangle"
         set the opaque of the templateButton to true
         set the threeD of the templateButton to false
         set the showBorder of the templateButton to true
         set the borderColor of the templateButton to kBorder
         set the backgroundColor of the templateButton to kPanel
         set the foregroundColor of the templateButton to kText
         set the textColor of the templateButton to kText
         set the hiliteColor of the templateButton to kPick
         set the textSize of the templateButton to 11
         break
      case "field"
         reset the templateField
         set the opaque of the templateField to true
         set the threeD of the templateField to false
         set the showBorder of the templateField to true
         set the borderColor of the templateField to kBorder
         set the backgroundColor of the templateField to "22,22,28"
         set the foregroundColor of the templateField to kText
         set the textColor of the templateField to kText
         set the hiliteColor of the templateField to kPick
         set the textSize of the templateField to 11
         set the margins of the templateField to "4,3,2,0"
         break
      case "graphic"
         reset the templateGraphic
         set the foregroundColor of the templateGraphic to kText
         set the backgroundColor of the templateGraphic to kStage
         set the borderColor of the templateGraphic to kBorder
         set the antialiased of the templateGraphic to true
         break
      case "scrollbar"
         reset the templateScrollbar
         set the style of the templateScrollbar to "scale"
         set the showValue of the templateScrollbar to false
         set the startValue of the templateScrollbar to 0
         set the endValue of the templateScrollbar to 1000
         set the backgroundColor of the templateScrollbar to kPanel
         set the foregroundColor of the templateScrollbar to kAccent
         break
      case "group"
         reset the templateGroup
         set the showBorder of the templateGroup to false
         set the opaque of the templateGroup to false
         break
   end switch
end FS.Template

function FS.Make pType, pName, pRect, pGroup
   FS.Template pType
   switch pType
      case "button"
         if pGroup is empty then
            create button pName
         else
            create button pName in group pGroup
         end if
         break
      case "field"
         if pGroup is empty then
            create field pName
         else
            create field pName in group pGroup
         end if
         break
      case "scrollbar"
         if pGroup is empty then
            create scrollbar pName
         else
            create scrollbar pName in group pGroup
         end if
         break
      default
         if pGroup is empty then
            create graphic pName
         else
            create graphic pName in group pGroup
         end if
   end switch
   set the rect of it to pRect
   return it
end FS.Make

function FS.Label pName, pText, pRect, pGroup, pColor
   local tF
   put FS.Make("field", pName, pRect, pGroup) into tF
   set the lockText of tF to true
   set the opaque of tF to false
   set the showBorder of tF to false
   set the traversalOn of tF to false
   if pColor is not empty then set the textColor of tF to pColor
   set the text of tF to pText
   return tF
end FS.Label

function FS.Button pName, pLabel, pRect, pGroup
   local tB
   put FS.Make("button", pName, pRect, pGroup) into tB
   set the label of tB to pLabel
   return tB
end FS.Button

function FS.List pName, pRect, pGroup
   local tF
   put FS.Make("field", pName, pRect, pGroup) into tF
   set the listBehavior of tF to true
   set the lockText of tF to true
   set the dontWrap of tF to true
   set the vScrollbar of tF to true
   set the textSize of tF to 12
   return tF
end FS.List

-- a new empty group to fill (create group makes one at once)
command FS.Group pName
   FS.Template "group"
   create group pName
   set the margins of group pName to 0
end FS.Group

command FS.Build
   local tI, tSrc, tX, tY, tLook, tW, tOpt
   lock screen
   lock messages
   repeat while the number of controls of this card > 0
      delete control 1 of this card
   end repeat
   get FS.Label("Title", "FACE STUDIO   everything can be a face", "10,4,600,26", "", kAccent)
   set the textStyle of it to "bold"
   set the textSize of it to 13
   -- the sources
   get FS.Label("SourceHead", "SOURCE", "10,30,228,48", "", kDim)
   put 0 into tI
   repeat for each item tSrc in kSources
      put 10 + (tI mod 3) * 73 into tX
      put 50 + (tI div 3) * 28 into tY
      get FS.Button("Src_" & tSrc, tSrc, tX & comma & tY & comma & (tX + 71) & comma & (tY + 24), "")
      add 1 to tI
   end repeat
   FS.BuildLibraryPanel
   FS.BuildMakerPanel
   FS.BuildDepthPanel
   FS.BuildThingsPanel
   FS.BuildPresetsPanel
   get FS.Button("SaveFace", "Save face", "10,528,80,552", "")
   set the tooltip of it to "the grid, its lines in this look and what made it, into Data/Grids/Faces"
   get FS.Button("SavePreset", "Preset +", "83,528,153,552", "")
   set the tooltip of it to "save everything as a preset (source, face, look, settings): one click to get it back"
   get FS.Button("CopyLines", "Copy lines", "156,528,228,552", "")
   set the tooltip of it to "the segments of this look (x1,y1,x2,y2 in cells) to the clipboard"
   get FS.Label("Status", FS.KeysText(), "10,558,228,700", "", kDim)
   set the dontWrap of it to false
   -- the stage
   get FS.Make("graphic", "StageBg", kStageL & comma & kStageT & comma & kStageR & comma & kStageB, "")
   set the style of it to "rectangle"
   set the opaque of it to true
   set the backgroundColor of it to kStage
   set the foregroundColor of it to kBorder
   get FS.Make("graphic", "FaceGlow", kStageL & comma & kStageT & comma & kStageR & comma & kStageB, "")
   set the style of it to "polygon"
   set the opaque of it to false
   get FS.Make("graphic", "FaceLines", kStageL & comma & kStageT & comma & kStageR & comma & kStageB, "")
   set the style of it to "polygon"
   set the opaque of it to false
   get FS.Label("StageInfo", "", kStageL & comma & (kStageB - 22) & comma & kStageR & comma & kStageB, "", kDim)
   -- the looks
   get FS.Label("LookHead", "LOOK  (keys 1-9, 0)", kRightL & ",30," & kRightR & ",48", "", kDim)
   get FS.List("LookList", kRightL & ",50," & kRightR & ",232", "")
   put empty into tW
   repeat for each item tLook in FaceKit.Looks()
      put tLook & cr after tW
   end repeat
   delete the last char of tW
   set the text of field "LookList" to tW
   get FS.Label("LookWhat", "", kRightL & ",236," & kRightR & ",272", "", kText)
   set the dontWrap of it to false
   put 280 into tY
   repeat for each line tOpt in sOptTable["_order"]
      get FS.Label("OptL_" & tOpt, tOpt, kRightL & comma & tY & comma & (kRightL + 88) & comma & (tY + 18), "", kText)
      set the tooltip of it to sOptTable[tOpt]["what"]
      get FS.Make("scrollbar", "Opt_" & tOpt, (kRightL + 90) & comma & (tY + 2) & comma & kRightR & comma & (tY + 18), "")
      set the tooltip of it to sOptTable[tOpt]["what"]
      add 34 to tY
   end repeat
   -- the sliders are placed per look (FS.PlaceOpts); the buttons stay under the most a look uses
   put 492 into tY
   get FS.Button("Colour", "Colour", kRightL & comma & tY & comma & (kRightL + 90) & comma & (tY + 24), "")
   get FS.Button("Glow", "Glow", (kRightL + 95) & comma & tY & comma & (kRightL + 185) & comma & (tY + 24), "")
   get FS.Button("Width", "Width", (kRightL + 190) & comma & tY & comma & kRightR & comma & (tY + 24), "")
   -- every look at once
   put 0 into tI
   put (kRightR - kStageL) / the number of items of FaceKit.Looks() into tW
   repeat for each item tLook in FaceKit.Looks()
      put round(kStageL + tI * tW) into tX
      get FS.Make("graphic", "ThumbBg_" & tLook, tX & comma & kThumbT & comma & (round(tX + tW) - 4) & comma & (kThumbB - 18), "")
      set the style of it to "rectangle"
      set the opaque of it to true
      set the backgroundColor of it to kStage
      set the foregroundColor of it to kBorder
      get FS.Make("graphic", "Thumb_" & tLook, tX & comma & kThumbT & comma & (round(tX + tW) - 4) & comma & (kThumbB - 18), "")
      set the style of it to "polygon"
      set the opaque of it to false
      get FS.Label("ThumbL_" & tLook, tLook, tX & comma & (kThumbB - 18) & comma & (round(tX + tW) - 4) & comma & kThumbB, "", kText)
      set the textAlign of it to "center"
      add 1 to tI
   end repeat
   unlock messages
   unlock screen
end FS.Build

command FS.BuildLibraryPanel
   FS.Group "P_Library"
   get FS.List("LibList", "10,112,228,520", "P_Library")
   set the text of it to FS.LibraryNames()
end FS.BuildLibraryPanel

command FS.BuildMakerPanel
   local tI, tExpr, tX, tY, tKey
   FS.Group "P_Maker"
   get FS.Label("SeedL", "seed (a number or a name)", "10,108,228,126", "P_Maker", kText)
   get FS.Make("field", "Seed", "10,126,160,148", "P_Maker")
   get FS.Button("Random", "Random", "164,126,228,148", "P_Maker")
   get FS.Button("Kind", "human", "10,152,118,174", "P_Maker")
   set the tooltip of it to "human (oval head) or robot (box head)"
   get FS.Button("Top", "campaign", "120,152,228,174", "P_Maker")
   set the tooltip of it to "on top of the head: none, hair, cap, campaign hat, antenna"
   put 0 into tI
   repeat for each item tExpr in FaceKit.Expressions()
      put 10 + (tI mod 4) * 55 into tX
      put 178 + (tI div 4) * 24 into tY
      get FS.Button("Expr_" & tExpr, tExpr, tX & comma & tY & comma & (tX + 53) & comma & (tY + 22), "P_Maker")
      set the textSize of it to 10
      add 1 to tI
   end repeat
   -- the face controls, one slider a key of recipe.tsv
   put 228 into tY
   repeat for each line tKey in sRecipeTable["_order"]
      get FS.Label("RL_" & tKey, tKey, "10," & tY & ",92," & (tY + 18), "P_Maker", kText)
      set the textSize of it to 10
      set the tooltip of it to sRecipeTable[tKey]["what"]
      get FS.Make("scrollbar", "R_" & tKey, "92," & (tY + 2) & ",228," & (tY + 16), "P_Maker")
      set the tooltip of it to sRecipeTable[tKey]["what"]
      add 22 to tY
   end repeat
end FS.BuildMakerPanel

command FS.BuildPresetsPanel
   FS.Group "P_Presets"
   get FS.List("PresetList", "10,112,228,440", "P_Presets")
   set the text of it to FS.PresetNames()
   get FS.Label("PresetNote", "Click a preset: it sets the source, the face, the look and its settings. Preset + saves yours (Documents/Data/Grids/Faces/presets). LIB_FACE/presets holds the shared ones.", "10,446,228,520", "P_Presets", kDim)
   set the dontWrap of it to false
end FS.BuildPresetsPanel

-- shared presets (LIB_FACE/presets), then the user's (mine/...)
function FS.PresetNames
   local tOut, tF
   repeat for each line tF in files(FS.Folder() & "/presets")
      if tF ends with ".preset.txt" then put char 1 to -12 of tF & cr after tOut
   end repeat
   if there is a folder (sUserFolder & "/presets") then
      repeat for each line tF in files(sUserFolder & "/presets")
         if tF ends with ".preset.txt" then put "mine/" & char 1 to -12 of tF & cr after tOut
      end repeat
   end if
   delete the last char of tOut
   return tOut
end FS.PresetNames

function FS.PresetPath pName
   if pName begins with "mine/" then return sUserFolder & "/presets/" & char 6 to -1 of pName & ".preset.txt"
   return FS.Folder() & "/presets/" & pName & ".preset.txt"
end FS.PresetPath

command FS.BuildDepthPanel
   FS.Group "P_Depth"
   get FS.Label("OpenL", "mouth open", "10,112,228,130", "P_Depth", kText)
   get FS.Make("scrollbar", "DepthOpen", "10,132,228,150", "P_Depth")
   get FS.Label("SmileL", "smile (left: frown)", "10,160,228,178", "P_Depth", kText)
   get FS.Make("scrollbar", "DepthSmile", "10,180,228,198", "P_Depth")
   get FS.Label("DepthNote", "", "10,210,228,520", "P_Depth", kDim)
   set the dontWrap of it to false
end FS.BuildDepthPanel

command FS.BuildThingsPanel
   local tI, tExpr, tX, tY, tT
   FS.Group "P_Things"
   get FS.List("ThingList", "10,112,228,268", "P_Things")
   put empty into tT
   repeat for each item tX in FaceKit.Things()
      put tX & cr after tT
   end repeat
   delete the last char of tT
   set the text of it to tT
   get FS.Label("TSeedL", "seed", "10,274,228,292", "P_Things", kText)
   get FS.Make("field", "TSeed", "10,294,160,318", "P_Things")
   get FS.Button("TRandom", "Random", "164,294,228,318", "P_Things")
   get FS.Label("TExprL", "expression", "10,326,228,344", "P_Things", kText)
   put 0 into tI
   repeat for each item tExpr in FaceKit.ThingExpressions()
      put 10 + (tI mod 2) * 110 into tX
      put 346 + (tI div 2) * 28 into tY
      get FS.Button("TExpr_" & tExpr, tExpr, tX & comma & tY & comma & (tX + 108) & comma & (tY + 24), "P_Things")
      add 1 to tI
   end repeat
end FS.BuildThingsPanel

function FS.KeysText
   return "Keys: 1-9, 0 pick a look. R random (Maker, Things). Left / Right: the expression. Click a look in the strip to take it."
end FS.KeysText

-- faces/*.txt, then the FaceKit samples that are single grids
function FS.LibraryNames
   local tOut, tF
   repeat for each line tF in files(FS.Folder() & "/faces")
      if tF ends with ".txt" then put "faces/" & tF & cr after tOut
   end repeat
   repeat for each line tF in files(FS.Folder() & "/samples")
      if tF ends with ".txt" and not (tF contains "sheet") then put "samples/" & tF & cr after tOut
   end repeat
   delete the last char of tOut
   sort lines of tOut
   return tOut
end FS.LibraryNames

-------------------------------------------------------------------- showing

command FS.ShowSource pSource
   local tSrc
   put pSource into sSource
   lock screen
   repeat for each item tSrc in kSources
      set the visible of group ("P_" & tSrc) to (tSrc is pSource)
      FS.Pick "Src_" & tSrc, (tSrc is pSource)
   end repeat
   FS.SyncControls
   unlock screen
   FS.Refresh
end FS.ShowSource

-- a picked button is lit
command FS.Pick pName, pOn
   if there is not a button pName then exit FS.Pick
   if pOn then
      set the backgroundColor of button pName to kPick
   else
      set the backgroundColor of button pName to kPanel
   end if
end FS.Pick

-- every control shows the current values (messages locked: no scrollbarDrag back)
command FS.SyncControls
   local tExpr, tOpt, tLine, tOn
   lock messages
   if the hilitedLine of field "LibList" is empty then set the hilitedLine of field "LibList" to 1
   put the text of field "Seed" into tLine
   if tLine is not sSeed then set the text of field "Seed" to sSeed
   set the label of button "Kind" to sKind
   set the label of button "Top" to sTop
   repeat for each line tLine in sRecipeTable["_order"]
      set the text of field ("RL_" & tLine) to tLine && sRecipe[tLine]
      set the thumbPosition of scrollbar ("R_" & tLine) to FS.RecipeToThumb(tLine, sRecipe[tLine])
   end repeat
   repeat for each item tExpr in FaceKit.Expressions()
      FS.Pick "Expr_" & tExpr, (tExpr is sExpr)
   end repeat
   set the hilitedLine of field "ThingList" to itemOffset(sThing, FaceKit.Things())
   set the text of field "TSeed" to sThingSeed
   repeat for each item tExpr in FaceKit.ThingExpressions()
      FS.Pick "TExpr_" & tExpr, (tExpr is sExpr)
   end repeat
   set the thumbPosition of scrollbar "DepthOpen" to round(sOpen * 1000)
   set the thumbPosition of scrollbar "DepthSmile" to round((sSmile + 1) * 500)
   set the hilitedLine of field "LookList" to itemOffset(sLook, FaceKit.Looks())
   set the text of field "LookWhat" to sLookTable[sLook]["what"]
   FS.PlaceOpts
   repeat for each line tOpt in sOptTable["_order"]
      set the thumbPosition of scrollbar ("Opt_" & tOpt) to FS.OptToThumb(tOpt, sOpts[tOpt])
      set the text of field ("OptL_" & tOpt) to tOpt && FS.Num(sOpts[tOpt])
   end repeat
   set the label of button "Colour" to item sColour of kColourNames
   FS.Pick "Glow", sGlow
   set the label of button "Width" to "line" && sWidth
   repeat for each item tExpr in FaceKit.Looks()
      if tExpr is sLook then
         set the foregroundColor of graphic ("ThumbBg_" & tExpr) to kAccent
      else
         set the foregroundColor of graphic ("ThumbBg_" & tExpr) to kBorder
      end if
   end repeat
   unlock messages
end FS.SyncControls

-- only the settings this look uses, one under another
command FS.PlaceOpts
   local tOpt, tY, tOn
   put 280 into tY
   repeat for each line tOpt in sOptTable["_order"]
      put (tOpt is among the items of sLookTable[sLook]["opts"]) into tOn
      set the visible of field ("OptL_" & tOpt) to tOn
      set the visible of scrollbar ("Opt_" & tOpt) to tOn
      if tOn then
         set the topLeft of field ("OptL_" & tOpt) to kRightL & comma & tY
         set the topLeft of scrollbar ("Opt_" & tOpt) to (kRightL + 90) & comma & (tY + 2)
         add 24 to tY
      end if
   end repeat
end FS.PlaceOpts

function FS.RecipeToThumb pKey, pV
   local tMin, tMax
   put sRecipeTable[pKey]["min"] into tMin
   put sRecipeTable[pKey]["max"] into tMax
   if tMax <= tMin or pV is not a number then return 0
   return round(1000 * (pV - tMin) / (tMax - tMin))
end FS.RecipeToThumb

function FS.Num pV
   if pV is not a number then return pV
   return format("%.2f", pV)
end FS.Num

function FS.OptToThumb pOpt, pV
   local tMin, tMax
   put sOptTable[pOpt]["min"] into tMin
   put sOptTable[pOpt]["max"] into tMax
   if tMax <= tMin then return 0
   return round(1000 * (pV - tMin) / (tMax - tMin))
end FS.OptToThumb

function FS.ThumbToOpt pOpt, pThumb
   local tMin, tMax
   put sOptTable[pOpt]["min"] into tMin
   put sOptTable[pOpt]["max"] into tMax
   return tMin + (tMax - tMin) * pThumb / 1000
end FS.ThumbToOpt

-- the grid of the current source
function FS.CurrentGrid
   local tLine, tRecipe
   switch sSource
      case "Library"
         put the hilitedLine of field "LibList" into tLine
         if tLine is empty then put 1 into tLine
         put line tLine of field "LibList" into sName
         return textDecode(url ("binfile:" & FS.Folder() & "/" & sName), "UTF-8")
      case "Maker"
         put FS.Recipe() into tRecipe
         put "maker_" & sSeed & "_" & sExpr into sName
         return FaceKit.Grid(tRecipe, sExpr)
      case "Presets"
         -- a preset sets another source; with none picked, the last face stays
         return sGrid
      case "Depth"
         put "depth_open" & round(sOpen * 100) & "_smile" & round(sSmile * 100) into sName
         if not sHasDepth then
            set the text of field "DepthNote" to "Not found: xt3D_Raylib_Livecode_Bridge/demos/xt3d_face.livecodescript"
            return empty
         end if
         set the text of field "DepthNote" to "xt3d's 3D face (smooth bumps: sockets, brows, nose, lips, chin) read as 26 rows of levels 0-9. Try the looks ridges, halftone and smooth."
         return FaceKit.FromDepth(sOpen, sSmile)
      case "Things"
         if sExpr is not among the items of FaceKit.ThingExpressions() then put "calm" into sExpr
         put sThing & "_" & sThingSeed & "_" & sExpr into sName
         return FaceKit.Pareidolia(sThing, sThingSeed, sExpr)
   end switch
   return empty
end FS.CurrentGrid

-- the maker's recipe: seed, kind, top and every face control as the sliders have it
function FS.Recipe
   local tOut, tKey
   put "seed=" & sSeed & cr & "kind=" & sKind & cr & "top=" & sTop & cr into tOut
   repeat for each line tKey in sRecipeTable["_order"]
      put tKey & "=" & sRecipe[tKey] & cr after tOut
   end repeat
   delete the last char of tOut
   return tOut
end FS.Recipe

-- a new seed: its face controls, kind and top (FaceKit.Recipe), every key filled in (FaceKit.Parse)
command FS.SeedRecipe
   put FaceKit.Parse(FaceKit.Recipe(sSeed)) into sRecipe
   put sRecipe["kind"] into sKind
   put sRecipe["top"] into sTop
end FS.SeedRecipe

-- everything on screen as a preset (and as the .face.txt beside a saved face)
function FS.PresetText
   local tOut, tOpt
   put "source=" & sSource & cr after tOut
   switch sSource
      case "Library"
         put "name=" & sName & cr after tOut
         break
      case "Maker"
         put "expression=" & sExpr & cr & FS.Recipe() & cr after tOut
         break
      case "Things"
         put "thing=" & sThing & cr & "seed=" & sThingSeed & cr & "expression=" & sExpr & cr after tOut
         break
      case "Depth"
         put "open=" & sOpen & cr & "smile=" & sSmile & cr after tOut
         break
   end switch
   put "look=" & sLook & cr after tOut
   repeat for each item tOpt in sLookTable[sLook]["opts"]
      put tOpt & "=" & sOpts[tOpt] & cr after tOut
   end repeat
   return tOut
end FS.PresetText

-- a preset back on screen: its source, face, look and settings
command FS.ApplyPreset pText
   local tA, tOpt, tKey, tLine
   put FaceKit.PresetValues(pText) into tA
   if tA["source"] is not among the items of kSources then exit FS.ApplyPreset
   switch tA["source"]
      case "Library"
         put lineOffset(tA["name"], field "LibList") into tLine
         if tLine > 0 then set the hilitedLine of field "LibList" to tLine
         break
      case "Maker"
         put tA["seed"] into sSeed
         put FaceKit.Parse(pText) into sRecipe
         put sRecipe["kind"] into sKind
         put sRecipe["top"] into sTop
         put tA["expression"] into sExpr
         break
      case "Things"
         put tA["thing"] into sThing
         put tA["seed"] into sThingSeed
         put tA["expression"] into sExpr
         break
      case "Depth"
         put tA["open"] into sOpen
         put tA["smile"] into sSmile
         break
   end switch
   if tA["look"] is among the items of FaceKit.Looks() then put tA["look"] into sLook
   repeat for each line tOpt in sOptTable["_order"]
      if tA[tOpt] is a number then put tA[tOpt] into sOpts[tOpt]
   end repeat
   FS.ShowSource tA["source"]
end FS.ApplyPreset

command FS.SavePreset
   local tName, tFolder
   ask "Name of the preset:" with sName
   if the result is "cancel" or it is empty then exit FS.SavePreset
   put it into tName
   replace "/" with "_" in tName
   replace " " with "_" in tName
   put sUserFolder & "/presets" into tFolder
   if there is not a folder tFolder then create folder tFolder
   put textEncode("# saved by the Face Studio" & cr & FS.PresetText(), "UTF-8") into url ("binfile:" & tFolder & "/" & tName & ".preset.txt")
   if the result is not empty then
      FS.Status "Preset not saved:" && the result
   else
      lock messages
      set the text of field "PresetList" to FS.PresetNames()
      unlock messages
      FS.Status "Preset saved: mine/" & tName
   end if
end FS.SavePreset

-- the whole picture again: the stage now, the strip of looks a moment later
command FS.Refresh
   put FS.CurrentGrid() into sGrid
   FS.DrawStage
   FS.LaterThumbs
end FS.Refresh

command FS.LaterThumbs
   if sThumbMsg is not empty then cancel sThumbMsg
   send "FS.DrawThumbs" to me in 250 milliseconds
   put the result into sThumbMsg
end FS.LaterThumbs

command FS.DrawStage
   local tSegs, tPts, tMS
   put the milliseconds into tMS
   put FaceKit.Segments(sGrid, sLook, sOpts) into tSegs
   put FS.Points(tSegs, sGrid, kStageL + 10, kStageT + 10, kStageR - 10, kStageB - 30) into tPts
   lock screen
   set the points of graphic "FaceLines" to tPts
   set the foregroundColor of graphic "FaceLines" to FS.Colour()
   set the lineSize of graphic "FaceLines" to sWidth
   set the visible of graphic "FaceGlow" to sGlow
   if sGlow then
      set the points of graphic "FaceGlow" to tPts
      set the foregroundColor of graphic "FaceGlow" to FS.Dark(FS.Colour())
      set the lineSize of graphic "FaceGlow" to sWidth + 5
   end if
   set the text of field "StageInfo" to sName & "   " & sLook & "   " & the number of lines of tSegs & " lines   " & (the milliseconds - tMS) & " ms"
   unlock screen
end FS.DrawStage

on FS.DrawThumbs
   local tLook, tR
   put empty into sThumbMsg
   lock screen
   repeat for each item tLook in FaceKit.Looks()
      put the rect of graphic ("ThumbBg_" & tLook) into tR
      set the points of graphic ("Thumb_" & tLook) to FS.Points(FaceKit.Segments(sGrid, tLook, sOpts), sGrid, item 1 of tR + 3, item 2 of tR + 3, item 3 of tR - 3, item 4 of tR - 3)
      set the foregroundColor of graphic ("Thumb_" & tLook) to FS.Colour()
   end repeat
   unlock screen
end FS.DrawThumbs

-- segments (in cells) to the points of one graphic: the grid fitted into the box, centred;
-- a blank line between segments lifts the pen
function FS.Points pSegs, pGrid, pL, pT, pR, pB
   local tRows, tCols, tLine, tCell, tX0, tY0, tOut
   put the number of lines of pGrid into tRows
   put 0 into tCols
   repeat for each line tLine in pGrid
      put max(tCols, the number of chars of tLine) into tCols
   end repeat
   if tRows = 0 or tCols = 0 then return empty
   put min((pR - pL) / tCols, (pB - pT) / tRows) into tCell
   put pL + ((pR - pL) - tCell * tCols) / 2 into tX0
   put pT + ((pB - pT) - tCell * tRows) / 2 into tY0
   repeat for each line tLine in pSegs
      put round(tX0 + item 1 of tLine * tCell) & comma & round(tY0 + item 2 of tLine * tCell) & cr & \
            round(tX0 + item 3 of tLine * tCell) & comma & round(tY0 + item 4 of tLine * tCell) & cr & cr after tOut
   end repeat
   return tOut
end FS.Points

function FS.Colour
   set the itemDel to "|"
   return item sColour of kColours
end FS.Colour

-- the glow: the colour at a third
function FS.Dark pColour
   return round(item 1 of pColour / 3) & comma & round(item 2 of pColour / 3) & comma & round(item 3 of pColour / 3)
end FS.Dark

-------------------------------------------------------------------- the user

on mouseUp
   local tName, tLine
   put the short name of the target into tName
   if tName begins with "Src_" then
      FS.ShowSource char 5 to -1 of tName
   else if tName begins with "Expr_" or tName begins with "TExpr_" then
      set the itemDel to "_"
      put item 2 of tName into sExpr
      FS.SyncControls
      FS.Refresh
   else if tName begins with "ThumbBg_" or tName begins with "Thumb_" or tName begins with "ThumbL_" then
      set the itemDel to "_"
      FS.SetLook item 2 of tName
   else
      switch tName
         case "LibList"
            FS.Refresh
            break
         case "ThingList"
            put the selectedText of field "ThingList" into tLine
            if tLine is not empty then put tLine into sThing
            FS.Refresh
            break
         case "LookList"
            FS.SetLook the selectedText of field "LookList"
            break
         case "Random"
            put random(99999) into sSeed
            FS.SeedRecipe
            FS.SyncControls
            FS.Refresh
            break
         case "TRandom"
            put random(99999) into sThingSeed
            FS.SyncControls
            FS.Refresh
            break
         case "Kind"
            if sKind is "human" then
               put "robot" into sKind
            else
               put "human" into sKind
            end if
            FS.SyncControls
            FS.Refresh
            break
         case "Top"
            put item (itemOffset(sTop, FaceKit.Tops()) mod the number of items of FaceKit.Tops()) + 1 of FaceKit.Tops() into sTop
            FS.SyncControls
            FS.Refresh
            break
         case "Colour"
            put sColour mod 5 + 1 into sColour
            FS.SyncControls
            FS.DrawStage
            FS.LaterThumbs
            break
         case "Glow"
            put not sGlow into sGlow
            FS.SyncControls
            FS.DrawStage
            break
         case "Width"
            put sWidth mod 4 + 1 into sWidth
            FS.SyncControls
            FS.DrawStage
            break
         case "PresetList"
            put the selectedText of field "PresetList" into tLine
            if tLine is not empty then FS.ApplyPreset url ("file:" & FS.PresetPath(tLine))
            break
         case "SavePreset"
            FS.SavePreset
            break
         case "SaveFace"
            FS.Save
            break
         case "CopyLines"
            set the clipboardData["text"] to FaceKit.Segments(sGrid, sLook, sOpts)
            FS.Status "Copied" && the number of lines of FaceKit.Segments(sGrid, sLook, sOpts) && "lines (x1,y1,x2,y2 in cells)."
            break
      end switch
   end if
   pass mouseUp
end mouseUp

command FS.SetLook pLook
   if pLook is not among the items of FaceKit.Looks() then exit FS.SetLook
   put pLook into sLook
   FS.SyncControls
   FS.DrawStage
end FS.SetLook

-- a typed seed counts when Return or Tab leaves the field
on closeField
   FS.TakeSeed
   pass closeField
end closeField

on returnInField
   FS.TakeSeed
end returnInField

command FS.TakeSeed
   switch the short name of the target
      case "Seed"
         put line 1 of the text of field "Seed" into sSeed
         FS.SeedRecipe
         FS.SyncControls
         FS.Refresh
         break
      case "TSeed"
         put line 1 of the text of field "TSeed" into sThingSeed
         FS.Refresh
         break
   end switch
end FS.TakeSeed

on scrollbarDrag pValue
   local tName, tOpt
   put the short name of the target into tName
   if tName begins with "Opt_" then
      put char 5 to -1 of tName into tOpt
      put FS.ThumbToOpt(tOpt, pValue) into sOpts[tOpt]
      set the text of field ("OptL_" & tOpt) to tOpt && FS.Num(sOpts[tOpt])
      FS.DrawStage
      FS.LaterThumbs
   else if tName begins with "R_" then
      FS.SetRecipe char 3 to -1 of tName, pValue
   else if tName is "DepthOpen" then
      put pValue / 1000 into sOpen
      FS.Refresh
   else if tName is "DepthSmile" then
      put pValue / 500 - 1 into sSmile
      FS.Refresh
   end if
end scrollbarDrag

-- a face control slider moved: whole numbers, the chin in twentieths; redraw only on a change
command FS.SetRecipe pKey, pThumb
   local tV, tMin, tMax
   put sRecipeTable[pKey]["min"] into tMin
   put sRecipeTable[pKey]["max"] into tMax
   put tMin + (tMax - tMin) * pThumb / 1000 into tV
   if pKey is "chin" then
      put round(tV * 20) / 20 into tV
   else
      put round(tV) into tV
   end if
   if tV = sRecipe[pKey] then exit FS.SetRecipe
   put tV into sRecipe[pKey]
   set the text of field ("RL_" & pKey) to pKey && tV
   FS.Refresh
end FS.SetRecipe

on keyDown pKey
   local tList, tI
   if the selectedField is not empty then
      if the short name of the selectedField is among the items of "Seed,TSeed" then pass keyDown
   end if
   if pKey is an integer then
      if pKey = 0 then put 10 into pKey
      FS.SetLook item pKey of FaceKit.Looks()
   else if toLower(pKey) is "r" then
      if sSource is "Things" then
         send "mouseUp" to button "TRandom"
      else
         send "mouseUp" to button "Random"
      end if
   else
      pass keyDown
   end if
end keyDown

on arrowKey pKey
   local tList, tI
   if pKey is not among the items of "left,right" then pass arrowKey
   if sSource is "Things" then
      put FaceKit.ThingExpressions() into tList
   else if sSource is "Maker" then
      put FaceKit.Expressions() into tList
   else
      pass arrowKey
   end if
   put itemOffset(sExpr, tList) into tI
   if pKey is "right" then
      put tI mod the number of items of tList + 1 into tI
   else
      put (tI + the number of items of tList - 2) mod the number of items of tList + 1 into tI
   end if
   put item tI of tList into sExpr
   FS.SyncControls
   FS.Refresh
end arrowKey

command FS.Status pText
   set the text of field "Status" to pText
end FS.Status

-- the grid, its lines in this look, and what made it
command FS.Save
   local tBase, tInfo, tOpt
   put sName into tBase
   replace "/" with "_" in tBase
   replace ".txt" with empty in tBase
   put sUserFolder & "/" & tBase into tBase
   put textEncode(sGrid, "UTF-8") into url ("binfile:" & tBase & ".txt")
   put textEncode(FaceKit.Segments(sGrid, sLook, sOpts), "UTF-8") into url ("binfile:" & tBase & ".lines.txt")
   put FS.PresetText() into tInfo
   put textEncode(tInfo, "UTF-8") into url ("binfile:" & tBase & ".face.txt")
   if the result is not empty then
      FS.Status "Not saved:" && the result
   else
      FS.Status "Saved" && tBase & ".txt (+ .lines.txt, .face.txt)"
   end if
end FS.Save
