script "lib_face"
######################################################################################
## LIBRARY: lib_face   FACEKIT  (26 Nov 2026)
## Procedural human and robot faces as 48 x 26 one-bit grids: the same format as
## LIB_MCP's assets/claude_face_bits.txt and Thrmnlra's Data/Faces/sarge_shout1.txt,
## so LIB_MAP's Map.BlockEdges turns any of them into a wire mesh on either engine.
##
## A face is a RECIPE (key=value lines, made from a seed or written by hand) drawn in
## an EXPRESSION. Same recipe + same expression = the same grid, on every engine
## (the random numbers are our own, not the engine's).
##
##   put FaceKit.Recipe(42) into tRecipe          -- or FaceKit.Recipe("Sarge")
##   put FaceKit.Grid(tRecipe, "angry") into tBits -- 26 lines of 48 "0"/"1"
##   put FaceKit.Preview(tBits) into field 1       -- "#" and "." to look at
##
## Recipe keys (missing ones take a default, out-of-range ones are clamped):
##   kind     human | robot          head outline oval | box
##   headW    13..19  half width     headH    9..11  half height
##   eyeGap   4..9    centre to eye  eyeSize  1..3   eyeY  -4..-2 (rows from centre)
##   nose     0 none | 1 line | 2 dot
##   mouthW   3..8    half width     mouthY   3..7   (rows below centre, at most headH-5)
##   top      none | hair | cap | campaign | antenna
##   ears     0 | 1
##   chin     0..1    how much the jaw narrows (0 = an oval, 1 = a mask's narrow chin)
##   eyeW     1..4    eye half width     eyeH  1..4  eye height (both default to eyeSize)
##   slant    -2..2   the outer corner of each eye up (+) or down (-), in rows
##   lips     0 a line | 1 thin lips (a dip in the top lip) | 2 full lips
##
## LEVELS: a face grid may hold digits 0-9, not only 0/1 (the depth face is 0-9). Every look
## reads a cell as its digit / the grid's highest digit (0..1); "lit" = at least pOpts["level"].
##
## LOOKS (raw lines; every look answers line segments, so any engine can draw them):
##   FaceKit.Looks()                       blocks,lean,smooth,scan,columns,stitch,plus,halftone,hatch,ridges,joins
##     (joins = every lit cell a point, joined to its lit neighbours: pixel art as strokes)
##     (mesh = the skin as a grid of clean lines, eyes/nose/mouth cut out with their own outlines,
##      the head one smooth outline; step = cells between grid lines, bulge = rounded like a head)
##   FaceKit.Segments(grid, look, opts)    one segment a line: x1,y1,x2,y2 in cells (0,0 = top left, y down)
##     opts (array, all optional): level 0.05..1 (0.5)  size 0.1..1 (0.8)  jitter 0..0.5 (0)
##                                 rise 0..3 (1.2, ridges)  bands 1..8 (1, smooth)  seed (any; the jitter's)
##                                 mirror 0 off | 1 the left half, mirrored | 2 the right half, mirrored
##                                 step 1..4 (2, mesh)  bulge 0..1 (0.5, mesh)  curve 0..1 (0.4, mesh)
##                                 rings 1..3 (1, mesh: outlines round the head and every feature)
##                                 gap 0.2..1.5 (0.45, mesh: cells between those outlines)
##   FaceKit.Mirror(grid, side)            side left | right: that half copied onto the other, flipped
##   The table looks.tsv (beside livecode/) says what each look is and which opts it uses.
##
## SOURCES (where a face comes from): a file of faces/ (any size), FaceKit.Grid (the maker),
##   FaceKit.FromDepth(open, smile, detail) (xt3d's depth face as levels; needs its script in use),
##   FaceKit.Pareidolia(thing, seed, expression): EVERYTHING CAN BE A FACE: a house, a moon,
##   a socket, a cloud, a car, a mug, a tree or a random blob, with two eyes and a mouth cut in.
######################################################################################

constant kFaceW = 48, kFaceH = 26
constant kFaceCX = 24        -- symmetric parts are drawn at columns kFaceCX - d and kFaceCX + 1 + d
constant kFaceCY = 15        -- the centre row of the head
constant kFaceExpressions = "calm,happy,angry,sad,surprised,blink,shout1,shout2"
constant kFaceTops = "none,hair,cap,campaign,antenna"

constant kFaceLooks = "mesh,blocks,lean,smooth,scan,columns,stitch,plus,halftone,hatch,ridges,joins"
constant kFaceThings = "house,moon,socket,cloud,car,mug,tree,blob"
constant kFaceThingExpr = "calm,happy,sad,surprised,angry"

local sFaceGrid              -- [row] = 48 chars while a face is drawn
local sSlant, sSlantG, sSlantW   -- the eyes' slant while they are drawn
local sFaceSeed

function FaceKit.Expressions
   return kFaceExpressions
end FaceKit.Expressions

function FaceKit.Tops
   return kFaceTops
end FaceKit.Tops

-- a recipe from a seed: a number or any word (a name gives the same face every time)
function FaceKit.Recipe pSeed
   local tR, tTop
   FaceKit.SeedRand pSeed
   put "seed=" & pSeed & cr into tR
   if FaceKit.Rand(3) = 1 then
      put "kind=robot" & cr after tR
   else
      put "kind=human" & cr after tR
   end if
   put "headW=" & (12 + FaceKit.Rand(7)) & cr after tR
   put "headH=" & (8 + FaceKit.Rand(3)) & cr after tR
   put "eyeGap=" & (3 + FaceKit.Rand(6)) & cr after tR
   put "eyeSize=" & FaceKit.Rand(3) & cr after tR
   put "eyeY=" & (-1 - FaceKit.Rand(3)) & cr after tR
   put "nose=" & (FaceKit.Rand(3) - 1) & cr after tR
   put "mouthW=" & (2 + FaceKit.Rand(6)) & cr after tR
   put "mouthY=" & (3 + FaceKit.Rand(4)) & cr after tR
   put item FaceKit.Rand(the number of items of kFaceTops) of kFaceTops into tTop
   put "top=" & tTop & cr after tR
   put "ears=" & (FaceKit.Rand(2) - 1) & cr after tR
   put "chin=" & ((FaceKit.Rand(5) - 1) / 10) & cr after tR
   put "slant=" & (FaceKit.Rand(3) - 2) & cr after tR
   put "lips=" & (FaceKit.Rand(3) - 1) after tR
   return tR
end FaceKit.Recipe

-- the recipe as an array, every key present and inside its range
function FaceKit.Parse pRecipe
   local tA, tLine, tKey, tVal
   put "human" into tA["kind"]
   put 16 into tA["headW"]
   put 10 into tA["headH"]
   put 6 into tA["eyeGap"]
   put 2 into tA["eyeSize"]
   put -3 into tA["eyeY"]
   put 1 into tA["nose"]
   put 5 into tA["mouthW"]
   put 5 into tA["mouthY"]
   put "none" into tA["top"]
   put 0 into tA["ears"]
   put 0 into tA["chin"]
   put 0 into tA["slant"]
   put 0 into tA["lips"]
   repeat for each line tLine in pRecipe
      set the itemDelimiter to "="
      put word 1 to -1 of item 1 of tLine into tKey
      put word 1 to -1 of item 2 to -1 of tLine into tVal
      set the itemDelimiter to comma
      if tKey is empty or tVal is empty then next repeat
      put tVal into tA[tKey]
   end repeat
   if tA["kind"] is not "robot" then put "human" into tA["kind"]
   if tA["top"] is not among the items of kFaceTops then put "none" into tA["top"]
   put FaceKit.Clamp(tA["headW"], 9, 19, 16) into tA["headW"]
   put FaceKit.Clamp(tA["headH"], 9, 11, 10) into tA["headH"]
   put FaceKit.Clamp(tA["eyeSize"], 1, 3, 2) into tA["eyeSize"]
   put FaceKit.Clamp(tA["eyeW"], 1, 4, tA["eyeSize"]) into tA["eyeW"]
   put FaceKit.Clamp(tA["eyeH"], 1, 4, tA["eyeSize"]) into tA["eyeH"]
   put FaceKit.Clamp(tA["slant"], -2, 2, 0) into tA["slant"]
   put FaceKit.Clamp(tA["lips"], 0, 2, 0) into tA["lips"]
   if tA["chin"] is a number then
      put max(0, min(1, tA["chin"])) into tA["chin"]
   else
      put 0 into tA["chin"]
   end if
   -- the eye and its brow stay inside the head
   put FaceKit.Clamp(tA["eyeGap"], 3, max(3, min(9, tA["headW"] - tA["eyeW"] - 4)), 6) into tA["eyeGap"]
   put FaceKit.Clamp(tA["eyeY"], -4, -2, -3) into tA["eyeY"]
   put FaceKit.Clamp(tA["nose"], 0, 2, 1) into tA["nose"]
   put FaceKit.Clamp(tA["mouthW"], 3, min(8, tA["headW"] - 5), 5) into tA["mouthW"]
   -- the open shouting mouth (2 rows below) stays clear of the chin
   put FaceKit.Clamp(tA["mouthY"], 3, min(7, tA["headH"] - 5), 5) into tA["mouthY"]
   put FaceKit.Clamp(tA["ears"], 0, 1, 0) into tA["ears"]
   return tA
end FaceKit.Parse

function FaceKit.Clamp pV, pMin, pMax, pDefault
   if pV is not a number then return pDefault
   return max(pMin, min(pMax, round(pV)))
end FaceKit.Clamp

-- the face: 26 lines of 48 characters, "1" = raised block
function FaceKit.Grid pRecipe, pExpression
   local tA, tOut, tRow
   put FaceKit.Parse(pRecipe) into tA
   if pExpression is not among the items of kFaceExpressions then put "calm" into pExpression
   FaceKit.Clear
   FaceKit.DrawHead tA
   FaceKit.DrawTop tA
   FaceKit.DrawEyes tA, pExpression
   FaceKit.DrawBrows tA, pExpression
   FaceKit.DrawNose tA
   FaceKit.DrawMouth tA, pExpression
   repeat with tRow = 1 to kFaceH
      put sFaceGrid[tRow] & cr after tOut
   end repeat
   delete the last char of tOut
   return tOut
end FaceKit.Grid

-- every expression of one recipe: "expression" lines, each followed by its 26 rows
function FaceKit.Sheet pRecipe
   local tOut, tExpr
   repeat for each item tExpr in kFaceExpressions
      put "# " & tExpr & cr & FaceKit.Grid(pRecipe, tExpr) & cr after tOut
   end repeat
   delete the last char of tOut
   return tOut
end FaceKit.Sheet

-- a grid to look at: "#" for 1, "." for 0
function FaceKit.Preview pBits
   replace "0" with "." in pBits
   replace "1" with "#" in pBits
   return pBits
end FaceKit.Preview

---------------------------------------------------------------------------- parts

on FaceKit.DrawHead pA
   local tW, tH, tDy, tDx, tPrev, tTop, tBottom
   put pA["headW"] into tW
   put pA["headH"] into tH
   put kFaceCY - tH into tTop
   put kFaceCY + tH into tBottom
   if pA["kind"] is "robot" then
      FaceKit.SymRun tTop, 0, tW - 1
      FaceKit.SymRun tBottom, 0, tW - 1
      repeat with tDy = tTop + 1 to tBottom - 1
         FaceKit.Sym tDy, tW
      end repeat
      -- bolts at the temples
      FaceKit.Sym kFaceCY - 1, tW + 1
      FaceKit.Sym kFaceCY + 1, tW + 1
   else
      -- oval: each row joins the widths of its neighbour so the outline has no gaps
      put -1 into tPrev
      repeat with tDy = -tH to tH
         put min(tW - 1, round((tW - 0.5) * sqrt(max(0, 1 - (tDy / (tH + 0.5)) ^ 2)))) into tDx
         -- the chin narrows the jaw below the middle
         if tDy > 0 then put round(tDx * (1 - pA["chin"] * 0.45 * tDy / tH)) into tDx
         if tPrev < 0 then
            FaceKit.SymRun kFaceCY + tDy, 0, tDx
         else if tDy <= 0 then
            FaceKit.SymRun kFaceCY + tDy, tPrev, tDx
         else
            FaceKit.SymRun kFaceCY + tDy - 1, tDx, tPrev
            FaceKit.Sym kFaceCY + tDy, tDx
         end if
         put tDx into tPrev
      end repeat
      FaceKit.SymRun tBottom, 0, tPrev
      if pA["ears"] = 1 then
         repeat with tDy = pA["eyeY"] to pA["eyeY"] + 3
            FaceKit.Sym kFaceCY + tDy, tW   -- the oval is at most tW - 1 wide
         end repeat
      end if
   end if
end FaceKit.DrawHead

on FaceKit.DrawTop pA
   local tTop, tW
   put kFaceCY - pA["headH"] into tTop
   put pA["headW"] into tW
   switch pA["top"]
      case "hair"
         -- one solid mass over the top of the head (it replaces the outline's top line)
         FaceKit.ClearRow tTop
         FaceKit.SymRun tTop - 1, 0, tW - 7
         FaceKit.SymRun tTop, 0, tW - 4
         FaceKit.SymRun tTop + 1, 0, tW - 2
         -- a fringe that hangs a little at the sides
         FaceKit.Sym tTop + 2, tW - 2
         FaceKit.Sym tTop + 3, tW - 1
         break
      case "cap"
         -- a hat sits on the head: its crown replaces the top of the outline
         FaceKit.ClearRow tTop
         FaceKit.SymRun tTop, 0, tW - 4
         FaceKit.SymRun tTop - 1, 0, tW - 6
         FaceKit.SymRun tTop + 1, 0, tW + 2   -- the peak
         break
      case "campaign"
         -- the drill sergeant's hat: dented crown and a wide flat brim
         FaceKit.ClearRow tTop
         FaceKit.SymRun tTop - 2, 2, 6
         FaceKit.SymRun tTop - 1, 0, 8
         FaceKit.SymRun tTop, 0, 9
         FaceKit.SymRun tTop + 1, 0, tW + 4
         break
      case "antenna"
         FaceKit.Sym tTop - 1, 0
         FaceKit.Sym tTop - 2, 0
         FaceKit.SymRun tTop - 3, 0, 1
         break
   end switch
end FaceKit.DrawTop

on FaceKit.DrawEyes pA, pExpr
   local tY, tG, tW, tH, tDy
   put kFaceCY + pA["eyeY"] into tY
   put pA["eyeGap"] into tG
   put pA["eyeW"] into tW
   put pA["eyeH"] into tH
   put pA["slant"] into sSlant
   put tG into sSlantG
   put tW into sSlantW
   switch pExpr
      case "blink"
         FaceKit.EyeRun tY, tG - tW, tG + tW
         break
      case "happy"
         -- closed and smiling: an upside-down V
         FaceKit.EyeRun tY - 1, tG - tW + 1, tG + tW - 1
         FaceKit.EyeRun tY, tG - tW, tG - tW
         FaceKit.EyeRun tY, tG + tW, tG + tW
         break
      case "surprised"
         FaceKit.EyeBox tY - tH, tY + tH, tG - tW - 1, tG + tW + 1
         FaceKit.EyeRun tY, tG, tG
         break
      case "angry"
      case "shout1"
      case "shout2"
         -- narrowed: one row, the outer half hooded
         FaceKit.EyeRun tY, tG - tW, tG + tW
         FaceKit.EyeRun tY - 1, tG, tG + tW
         break
      default
         if pA["kind"] is "robot" then
            FaceKit.EyeBox tY - 1, tY + max(0, tH - 1), tG - tW, tG + tW
         else
            repeat with tDy = 0 to max(0, tH - 2)
               FaceKit.EyeRun tY + tDy, tG - tW + 1, tG + tW - 1
            end repeat
         end if
   end switch
   put 0 into sSlant
end FaceKit.DrawEyes

-- a mirrored run of eye cells, each column lifted by the slant (outer corner up when > 0)
on FaceKit.EyeRun pRow, pFrom, pTo
   local tD
   repeat with tD = min(pFrom, pTo) to max(pFrom, pTo)
      FaceKit.Sym pRow + FaceKit.SlantOff(tD), tD
   end repeat
end FaceKit.EyeRun

on FaceKit.EyeBox pTop, pBottom, pFrom, pTo
   local tY
   FaceKit.EyeRun pTop, pFrom, pTo
   FaceKit.EyeRun pBottom, pFrom, pTo
   repeat with tY = pTop + 1 to pBottom - 1
      FaceKit.EyeRun tY, pFrom, pFrom
      FaceKit.EyeRun tY, pTo, pTo
   end repeat
end FaceKit.EyeBox

function FaceKit.SlantOff pD
   if sSlant is not a number or sSlantW is not a number then return 0
   if sSlant = 0 or sSlantW = 0 then return 0
   return -round(sSlant * (pD - sSlantG) / sSlantW)
end FaceKit.SlantOff

-- how far the head's outline is from the middle on a row (in cells, as DrawHead draws it)
function FaceKit.HeadHalf pA, pRow
   local tDy, tDx
   if pA["kind"] is "robot" then return pA["headW"] - 1
   put pRow - kFaceCY into tDy
   if abs(tDy) > pA["headH"] then return 0
   put min(pA["headW"] - 1, round((pA["headW"] - 0.5) * sqrt(max(0, 1 - (tDy / (pA["headH"] + 0.5)) ^ 2)))) into tDx
   if tDy > 0 then put round(tDx * (1 - pA["chin"] * 0.45 * tDy / pA["headH"])) into tDx
   return tDx
end FaceKit.HeadHalf

-- the top row the eye takes in this expression (DrawEyes draws it)
function FaceKit.EyeTop pA, pExpr
   local tY
   put kFaceCY + pA["eyeY"] - abs(pA["slant"]) into tY
   switch pExpr
      case "blink"
         return tY
      case "surprised"
         return tY - pA["eyeH"]
      case "happy"
      case "angry"
      case "shout1"
      case "shout2"
         return tY - 1
      default
         if pA["kind"] is "robot" then return tY - 1
         return tY
   end switch
end FaceKit.EyeTop

-- brows: a run from the inner end (near the nose) to the outer end; the expression
-- tilts it (inner end down = angry, inner end up = sad) or lifts it (surprised)
on FaceKit.DrawBrows pA, pExpr
   local tY, tIn, tOut, tTilt, tLift, tD, tRow, tMinRow
   put pA["eyeGap"] - pA["eyeW"] - 1 into tIn
   put pA["eyeGap"] + pA["eyeW"] + 1 into tOut
   put 0 into tTilt
   put 0 into tLift
   switch pExpr
      case "angry"
      case "shout1"
      case "shout2"
         put 2 into tTilt
         break
      case "sad"
         put -2 into tTilt
         break
      case "surprised"
      case "happy"
         put 1 into tLift
         break
   end switch
   -- the lowest brow cell sits two rows above the top of the eye (one clear row)
   put FaceKit.EyeTop(pA, pExpr) - 2 - max(0, -tTilt) into tY
   put kFaceCY - pA["headH"] + 2 into tMinRow
   if pA["top"] is among the items of "hair,cap,campaign" then add 1 to tMinRow
   repeat with tD = tIn to tOut
      -- tilt 2 = inner end 2 rows lower than the outer end
      put max(tMinRow, tY - tLift + round(tTilt * (tOut - tD) / (tOut - tIn)) - tTilt) into tRow
      -- a brow stays two cells clear of the head's side, so it never joins the outline
      -- (an outline row also covers the widths of the row above it, so look two rows up)
      if tD <= min(FaceKit.HeadHalf(pA, tRow - 2), FaceKit.HeadHalf(pA, tRow - 1), FaceKit.HeadHalf(pA, tRow), FaceKit.HeadHalf(pA, tRow + 1)) - 2 then FaceKit.Sym tRow, tD
   end repeat
end FaceKit.DrawBrows

on FaceKit.DrawNose pA
   local tTop, tBottom, tY
   put kFaceCY + pA["eyeY"] + 1 into tTop
   put kFaceCY + pA["mouthY"] - 3 into tBottom
   switch pA["nose"]
      case 1
         repeat with tY = tTop to tBottom
            FaceKit.Sym tY, 0
         end repeat
         FaceKit.SymRun tBottom, 0, 1
         break
      case 2
         FaceKit.Sym tBottom, 0
         break
   end switch
end FaceKit.DrawNose

on FaceKit.DrawMouth pA, pExpr
   local tY, tW
   put kFaceCY + pA["mouthY"] into tY
   put pA["mouthW"] into tW
   switch pExpr
      case "happy"
         FaceKit.SymRun tY, 0, tW - 2
         FaceKit.SymRun tY - 1, tW - 1, tW
         break
      case "sad"
         FaceKit.SymRun tY - 1, 0, tW - 2
         FaceKit.SymRun tY, tW - 1, tW
         break
      case "angry"
         FaceKit.SymRun tY, 0, tW - 1
         FaceKit.Sym tY + 1, tW - 1
         break
      case "surprised"
         FaceKit.SymBox tY - 1, tY + 1, 0, 1
         break
      case "shout1"
         FaceKit.SymBox tY - 1, tY + 1, 0, tW - 1
         if pA["kind"] is "robot" then FaceKit.Teeth tY - 1, tY + 1, tW - 1
         break
      case "shout2"
         FaceKit.SymBox tY - 2, tY + 2, 0, tW
         if pA["kind"] is "robot" then FaceKit.Teeth tY - 2, tY + 2, tW
         break
      default
         switch pA["lips"]
            case 1
               -- thin lips: a dip in the middle of the top lip
               FaceKit.SymRun tY - 1, 1, tW - 2
               FaceKit.SymRun tY, 0, tW
               FaceKit.SymRun tY + 1, 0, tW - 2
               break
            case 2
               FaceKit.SymRun tY - 1, 0, tW - 1
               FaceKit.SymRun tY, 0, tW
               FaceKit.SymRun tY + 1, 0, tW - 1
               FaceKit.SymRun tY + 2, 0, max(0, tW - 3)
               break
            default
               FaceKit.SymRun tY, 0, tW - 1
         end switch
   end switch
end FaceKit.DrawMouth

-- a robot's open mouth is a grille
on FaceKit.Teeth pTop, pBottom, pDx
   local tD, tY
   repeat with tD = 1 to pDx - 1 step 2
      repeat with tY = pTop to pBottom
         FaceKit.Sym tY, tD
      end repeat
   end repeat
end FaceKit.Teeth

---------------------------------------------------------------------------- drawing

on FaceKit.Clear
   local tRow, tBlank
   put empty into sFaceGrid
   repeat kFaceW times
      put "0" after tBlank
   end repeat
   repeat with tRow = 1 to kFaceH
      put tBlank into sFaceGrid[tRow]
   end repeat
end FaceKit.Clear

-- one cell (row 1 = top, column 1 = left); off the grid is quietly skipped
on FaceKit.ClearRow pRow
   if pRow < 1 or pRow > kFaceH then exit FaceKit.ClearRow
   replace "1" with "0" in sFaceGrid[pRow]
end FaceKit.ClearRow

on FaceKit.Plot pRow, pCol
   if pRow < 1 or pRow > kFaceH or pCol < 1 or pCol > kFaceW then exit FaceKit.Plot
   put "1" into char pCol of sFaceGrid[pRow]
end FaceKit.Plot

-- a mirrored pair: pDx = 0 are the two middle columns
on FaceKit.Sym pRow, pDx
   FaceKit.Plot pRow, kFaceCX - pDx
   FaceKit.Plot pRow, kFaceCX + 1 + pDx
end FaceKit.Sym

on FaceKit.SymRun pRow, pFrom, pTo
   local tD
   repeat with tD = min(pFrom, pTo) to max(pFrom, pTo)
      FaceKit.Sym pRow, tD
   end repeat
end FaceKit.SymRun

-- a hollow box, mirrored (pFrom 0 = one box across the middle)
on FaceKit.SymBox pTop, pBottom, pFrom, pTo
   local tY
   FaceKit.SymRun pTop, pFrom, pTo
   FaceKit.SymRun pBottom, pFrom, pTo
   repeat with tY = pTop + 1 to pBottom - 1
      -- from the middle (0) the box is one wide shape: no inner sides
      if pFrom > 0 then FaceKit.Sym tY, pFrom
      FaceKit.Sym tY, pTo
   end repeat
end FaceKit.SymBox

---------------------------------------------------------------------------- random

-- our own numbers (Park-Miller), so a seed gives the same face on every engine
on FaceKit.SeedRand pSeed
   local tSum, tI
   if pSeed is an integer then
      put abs(pSeed) into tSum
   else
      put 0 into tSum
      repeat with tI = 1 to the number of chars of pSeed
         put (tSum * 31 + charToNum(char tI of pSeed)) mod 2147483647 into tSum
      end repeat
   end if
   put (tSum mod 2147483646) + 1 into sFaceSeed
end FaceKit.SeedRand

-- 1 .. pN
function FaceKit.Rand pN
   put (sFaceSeed * 16807) mod 2147483647 into sFaceSeed
   return (sFaceSeed mod pN) + 1
end FaceKit.Rand

---------------------------------------------------------------------------- pareidolia

function FaceKit.Things
   return kFaceThings
end FaceKit.Things

function FaceKit.ThingExpressions
   return kFaceThingExpr
end FaceKit.ThingExpressions

-- a thing with a face: its features are cut out of it (or drawn where it is empty)
function FaceKit.Pareidolia pThing, pSeed, pExpr
   local tBox, tOut, tRow
   if pThing is not among the items of kFaceThings then put "blob" into pThing
   if pExpr is not among the items of kFaceThingExpr then put "calm" into pExpr
   FaceKit.SeedRand pThing & pSeed
   FaceKit.Clear
   put FaceKit.DrawThing(pThing) into tBox
   FaceKit.CutFace tBox, pExpr
   repeat with tRow = 1 to kFaceH
      put sFaceGrid[tRow] & cr after tOut
   end repeat
   delete the last char of tOut
   return tOut
end FaceKit.Pareidolia

-- draws the thing; answers the box its face goes in: top,left,bottom,right (rows, columns)
function FaceKit.DrawThing pThing
   local tR, tC, tI, tW, tH
   switch pThing
      case "house"
         put 10 + FaceKit.Rand(4) into tW
         FaceKit.FillRect 12, 24 - tW, 24, 25 + tW
         repeat with tR = 0 to 9
            FaceKit.FillRect 11 - tR, 24 - tW - 1 + round(tR * (tW + 1) / 10), 11 - tR, 25 + tW + 1 - round(tR * (tW + 1) / 10)
         end repeat
         FaceKit.FillRect 3, 30, 7, 32   -- the chimney
         return FaceKit.Box(13, 24 - tW + 1, 24, 25 + tW - 1)
      case "moon"
         put 10 + FaceKit.Rand(2) into tR
         FaceKit.FillCircle 13.5, 24.5, tR
         return FaceKit.Box(13 - tR + 2, 24 - tR + 3, 13 + tR - 1, 25 + tR - 3)
      case "socket"
         FaceKit.FillRect 4, 14, 23, 35
         FaceKit.ClearCell 4, 14
         FaceKit.ClearCell 4, 35
         FaceKit.ClearCell 23, 14
         FaceKit.ClearCell 23, 35
         return FaceKit.Box(6, 15, 22, 34)
      case "cloud"
         FaceKit.FillCircle 15, 14, 6 + FaceKit.Rand(2)
         FaceKit.FillCircle 11, 22, 7 + FaceKit.Rand(2)
         FaceKit.FillCircle 12, 31, 6 + FaceKit.Rand(2)
         FaceKit.FillCircle 16, 37, 5
         FaceKit.FillRect 15, 12, 21, 40
         return FaceKit.Box(9, 14, 21, 36)
      case "car"
         FaceKit.FillRect 10, 7, 20, 42
         FaceKit.FillRect 5, 13, 10, 36
         FaceKit.FillRect 21, 9, 23, 14
         FaceKit.FillRect 21, 35, 23, 40
         return FaceKit.Box(10, 8, 20, 41)
      case "mug"
         FaceKit.FillRect 5, 12, 23, 33
         repeat with tR = 9 to 19
            FaceKit.Plot tR, 37
         end repeat
         FaceKit.FillRect 8, 34, 9, 36
         FaceKit.FillRect 19, 34, 20, 36
         return FaceKit.Box(7, 13, 22, 32)
      case "tree"
         repeat with tR = 0 to 16
            FaceKit.FillRect 2 + tR, 24 - round(tR * 0.9), 2 + tR, 25 + round(tR * 0.9)
         end repeat
         FaceKit.FillRect 19, 22, 25, 27
         return FaceKit.Box(7, 14, 18, 35)
      default
         -- a blob: a few random lumps
         repeat 6 times
            FaceKit.FillCircle 8 + FaceKit.Rand(10), 12 + FaceKit.Rand(24), 4 + FaceKit.Rand(4)
         end repeat
         FaceKit.FillCircle 13.5, 24.5, 7
         return FaceKit.Box(6, 14, 21, 35)
   end switch
end FaceKit.DrawThing

function FaceKit.Box pTop, pLeft, pBottom, pRight
   return pTop & comma & pLeft & comma & pBottom & comma & pRight
end FaceKit.Box

-- two eyes and a mouth inside the box (pBox: top,left,bottom,right), flipped into the thing
on FaceKit.CutFace pBox, pExpr
   local tTop, tLeft, tBottom, tRight, tW, tH, tEyeR, tEyeL, tEyeR2, tEyeW, tEyeH, tMouthR, tMouthW, tMid, tD, tR
   put item 1 of pBox into tTop
   put item 2 of pBox into tLeft
   put item 3 of pBox into tBottom
   put item 4 of pBox into tRight
   put tRight - tLeft + 1 into tW
   put tBottom - tTop + 1 into tH
   put (tLeft + tRight) / 2 into tMid
   put max(1, round(tW / 8)) into tEyeW
   put max(1, round(tH / 6)) into tEyeH
   put tTop + round(tH * 0.25) into tEyeR
   put max(tEyeW + 3, round(tW * 0.2)) into tD
   put round(tMid - tD) into tEyeL
   put round(tMid + tD) into tEyeR2
   switch pExpr
      case "surprised"
         FaceKit.FlipRect tEyeR - 1, tEyeL - tEyeW, tEyeR + tEyeH, tEyeL + tEyeW
         FaceKit.FlipRect tEyeR - 1, tEyeR2 - tEyeW, tEyeR + tEyeH, tEyeR2 + tEyeW
         break
      case "angry"
         repeat with tR = 0 to tEyeH
            FaceKit.FlipRect tEyeR + tR, tEyeL - tEyeW + max(0, tEyeH - tR - 1), tEyeR + tR, tEyeL + tEyeW
            FaceKit.FlipRect tEyeR + tR, tEyeR2 - tEyeW, tEyeR + tR, tEyeR2 + tEyeW - max(0, tEyeH - tR - 1)
         end repeat
         break
      default
         FaceKit.FlipRect tEyeR, tEyeL - tEyeW + 1, tEyeR + tEyeH, tEyeL + tEyeW - 1
         FaceKit.FlipRect tEyeR, tEyeR2 - tEyeW + 1, tEyeR + tEyeH, tEyeR2 + tEyeW - 1
   end switch
   put tTop + round(tH * 0.68) into tMouthR
   put max(2, round(tW * 0.22)) into tMouthW
   switch pExpr
      case "happy"
         FaceKit.FlipRect tMouthR + 1, round(tMid - tMouthW + 2), tMouthR + 1, round(tMid + tMouthW - 2)
         FaceKit.FlipRect tMouthR, round(tMid - tMouthW), tMouthR, round(tMid - tMouthW + 1)
         FaceKit.FlipRect tMouthR, round(tMid + tMouthW - 1), tMouthR, round(tMid + tMouthW)
         break
      case "sad"
         FaceKit.FlipRect tMouthR, round(tMid - tMouthW + 2), tMouthR, round(tMid + tMouthW - 2)
         FaceKit.FlipRect tMouthR + 1, round(tMid - tMouthW), tMouthR + 1, round(tMid - tMouthW + 1)
         FaceKit.FlipRect tMouthR + 1, round(tMid + tMouthW - 1), tMouthR + 1, round(tMid + tMouthW)
         break
      case "surprised"
         FaceKit.FlipRect tMouthR - 1, round(tMid - 1), tMouthR + 1, round(tMid + 1)
         break
      default
         FaceKit.FlipRect tMouthR, round(tMid - tMouthW), tMouthR, round(tMid + tMouthW)
   end switch
end FaceKit.CutFace

on FaceKit.FillRect pTop, pLeft, pBottom, pRight
   local tR, tC
   repeat with tR = min(pTop, pBottom) to max(pTop, pBottom)
      repeat with tC = min(pLeft, pRight) to max(pLeft, pRight)
         FaceKit.Plot tR, tC
      end repeat
   end repeat
end FaceKit.FillRect

-- a filled circle, centre in rows/columns (halves allowed), radius in cells
on FaceKit.FillCircle pRow, pCol, pRadius
   local tR, tC
   repeat with tR = floor(pRow - pRadius) to ceiling(pRow + pRadius)
      repeat with tC = floor(pCol - pRadius) to ceiling(pCol + pRadius)
         if (tR - pRow) ^ 2 + (tC - pCol) ^ 2 <= pRadius ^ 2 then FaceKit.Plot tR, tC
      end repeat
   end repeat
end FaceKit.FillCircle

on FaceKit.ClearCell pRow, pCol
   if pRow < 1 or pRow > kFaceH or pCol < 1 or pCol > kFaceW then exit FaceKit.ClearCell
   put "0" into char pCol of sFaceGrid[pRow]
end FaceKit.ClearCell

-- a solid cell becomes a hole, an empty one becomes lit
on FaceKit.FlipRect pTop, pLeft, pBottom, pRight
   local tR, tC
   repeat with tR = min(pTop, pBottom) to max(pTop, pBottom)
      repeat with tC = min(pLeft, pRight) to max(pLeft, pRight)
         if tR < 1 or tR > kFaceH or tC < 1 or tC > kFaceW then next repeat
         if char tC of sFaceGrid[tR] is "1" then
            put "0" into char tC of sFaceGrid[tR]
         else
            put "1" into char tC of sFaceGrid[tR]
         end if
      end repeat
   end repeat
end FaceKit.FlipRect

---------------------------------------------------------------------------- the depth face

-- xt3d's depth face (demos/xt3d_face.livecodescript, Face.Depth) as a 48 x 26 grid of levels 0-9.
-- pDetail 0..1 (default 0.85): how much of the head's big round shape is taken away so the
-- features (sockets, brows, nose, lips) stand out: the depth minus pDetail x a blurred copy.
-- Needs that script in use; answers empty when it is not.
function FaceKit.FromDepth pOpen, pSmile, pDetail
   local tR, tC, tX, tY, tZ, tMin, tMax, tA, tB, tOut, tRow, tDR, tDC, tSum, tN
   if pOpen is not a number then put 0 into pOpen
   if pSmile is not a number then put 0 into pSmile
   if pDetail is not a number then put 0.85 into pDetail
   try
      repeat with tR = 1 to kFaceH
         put 1 - 2 * (tR - 0.5) / kFaceH into tY
         repeat with tC = 1 to kFaceW
            put -1.6 + 3.2 * (tC - 0.5) / kFaceW into tX
            put Face.Depth(tX, tY, pOpen, pSmile) into tA[tR][tC]
         end repeat
      end repeat
   catch tErr
      return empty
   end try
   put 1000000 into tMin
   put -1000000 into tMax
   repeat with tR = 1 to kFaceH
      repeat with tC = 1 to kFaceW
         -- a 7 x 7 blur, cut at the edges
         put 0 into tSum
         put 0 into tN
         repeat with tDR = max(1, tR - 3) to min(kFaceH, tR + 3)
            repeat with tDC = max(1, tC - 3) to min(kFaceW, tC + 3)
               add tA[tDR][tDC] to tSum
               add 1 to tN
            end repeat
         end repeat
         put tA[tR][tC] - pDetail * tSum / tN into tZ
         put tZ into tB[tR][tC]
         put min(tMin, tZ) into tMin
         put max(tMax, tZ) into tMax
      end repeat
   end repeat
   if tMax <= tMin then put tMin + 1 into tMax
   repeat with tR = 1 to kFaceH
      put empty into tRow
      repeat with tC = 1 to kFaceW
         put round(9 * (tB[tR][tC] - tMin) / (tMax - tMin)) after tRow
      end repeat
      put tRow & cr after tOut
   end repeat
   delete the last char of tOut
   return tOut
end FaceKit.FromDepth

---------------------------------------------------------------------------- looks

function FaceKit.Looks
   return kFaceLooks
end FaceKit.Looks

-- the face in a look: one segment a line, x1,y1,x2,y2 in cells (0,0 = the grid's top left, y down)
function FaceKit.Segments pGrid, pLook, pOpts
   local tV, tRows, tCols, tLevel, tSize, tOut, tBands, tK
   switch round(FaceKit.Opt(pOpts, "mirror", 0, 2, 0))
      case 1
         put FaceKit.Mirror(pGrid, "left") into pGrid
         break
      case 2
         put FaceKit.Mirror(pGrid, "right") into pGrid
         break
   end switch
   put FaceKit.Values(pGrid, tRows, tCols) into tV
   put FaceKit.Opt(pOpts, "level", 0.05, 1, 0.5) into tLevel
   put FaceKit.Opt(pOpts, "size", 0.1, 1, 0.8) into tSize
   switch pLook
      case "lean"
         put FaceKit.LookLean(tV, tRows, tCols, tLevel) into tOut
         break
      case "smooth"
         -- bands > 1: several outlines, at level x 1/bands, 2/bands .. 1 (a contour map)
         put round(FaceKit.Opt(pOpts, "bands", 1, 8, 1)) into tBands
         repeat with tK = 1 to tBands
            put FaceKit.LookSmooth(tV, tRows, tCols, max(0.05, tLevel * tK / tBands)) after tOut
         end repeat
         break
      case "scan"
         put FaceKit.LookRuns(tV, tRows, tCols, tLevel, "rows") into tOut
         break
      case "columns"
         put FaceKit.LookRuns(tV, tRows, tCols, tLevel, "columns") into tOut
         break
      case "mesh"
         put FaceKit.LookMesh(tV, tRows, tCols, tLevel, round(FaceKit.Opt(pOpts, "step", 1, 4, 2)), FaceKit.Opt(pOpts, "bulge", 0, 1, 0.5), \
               round(FaceKit.Opt(pOpts, "rings", 1, 3, 1)), FaceKit.Opt(pOpts, "gap", 0.2, 1.5, 0.45), FaceKit.Opt(pOpts, "curve", 0, 1, 0.4)) into tOut
         break
      case "joins"
         put FaceKit.LookJoins(tV, tRows, tCols, tLevel) into tOut
         break
      case "ridges"
         put FaceKit.LookRidges(tV, tRows, tCols, FaceKit.Opt(pOpts, "rise", 0, 3, 1.2)) into tOut
         break
      default
         if pLook is not among the items of kFaceLooks then put "blocks" into pLook
         put FaceKit.LookCells(tV, tRows, tCols, tLevel, tSize, pLook) into tOut
   end switch
   if FaceKit.Opt(pOpts, "jitter", 0, 0.5, 0) > 0 then
      put FaceKit.Jitter(tOut, FaceKit.Opt(pOpts, "jitter", 0, 0.5, 0), pOpts["seed"]) into tOut
   end if
   return tOut
end FaceKit.Segments

function FaceKit.Opt pOpts, pKey, pMin, pMax, pDefault
   if pOpts is not an array then return pDefault
   if pOpts[pKey] is not a number then return pDefault
   return max(pMin, min(pMax, pOpts[pKey]))
end FaceKit.Opt

-- the grid as values 0..1 ([row][col]); rows and columns counted into the @ parameters
function FaceKit.Values pGrid, @xRows, @xCols
   local tLine, tR, tC, tMax, tChar, tA
   put 0 into xRows
   put 0 into xCols
   put 0 into tMax
   replace numToChar(13) with empty in pGrid
   repeat for each line tLine in pGrid
      if tLine is empty then next repeat
      add 1 to xRows
      put max(xCols, the number of chars of tLine) into xCols
      put 0 into tC
      repeat for each char tChar in tLine
         add 1 to tC
         if tChar is an integer then
            put tChar into tA[xRows][tC]
            put max(tMax, tChar) into tMax
         else if tChar is "#" then
            put 1 into tA[xRows][tC]
            put max(tMax, 1) into tMax
         end if
      end repeat
   end repeat
   if tMax = 0 then put 1 into tMax
   repeat for each key tR in tA
      repeat for each key tC in tA[tR]
         put tA[tR][tC] / tMax into tA[tR][tC]
      end repeat
   end repeat
   return tA
end FaceKit.Values

function FaceKit.Lit pV, pR, pC, pLevel
   if pV[pR][pC] is not a number then return false
   return pV[pR][pC] >= pLevel
end FaceKit.Lit

function FaceKit.Seg pX1, pY1, pX2, pY2
   return pX1 & comma & pY1 & comma & pX2 & comma & pY2 & cr
end FaceKit.Seg

-- one mark a cell: blocks (a square), stitch (an X), plus, halftone (a diamond as big as the
-- value), hatch (one or two diagonals)
function FaceKit.LookCells pV, pRows, pCols, pLevel, pSize, pLook
   local tR, tC, tX, tY, tH, tOut, tVal
   repeat with tR = 1 to pRows
      repeat with tC = 1 to pCols
         put pV[tR][tC] into tVal
         if tVal is not a number then next repeat
         put tC - 0.5 into tX
         put tR - 0.5 into tY
         if pLook is "halftone" then
            if tVal < 0.05 then next repeat
            put tVal * pSize * 0.5 into tH
            put FaceKit.Seg(tX - tH, tY, tX, tY - tH) & FaceKit.Seg(tX, tY - tH, tX + tH, tY) & \
                  FaceKit.Seg(tX + tH, tY, tX, tY + tH) & FaceKit.Seg(tX, tY + tH, tX - tH, tY) after tOut
            next repeat
         end if
         if tVal < pLevel then next repeat
         put pSize / 2 into tH
         switch pLook
            case "stitch"
               put FaceKit.Seg(tX - tH, tY - tH, tX + tH, tY + tH) & FaceKit.Seg(tX - tH, tY + tH, tX + tH, tY - tH) after tOut
               break
            case "plus"
               put FaceKit.Seg(tX - tH, tY, tX + tH, tY) & FaceKit.Seg(tX, tY - tH, tX, tY + tH) after tOut
               break
            case "hatch"
               put FaceKit.Seg(tX - 0.5, tY + 0.5, tX + 0.5, tY - 0.5) after tOut
               if tVal >= 0.66 then put FaceKit.Seg(tX - 0.5, tY, tX, tY - 0.5) after tOut
               break
            default
               put FaceKit.Seg(tX - tH, tY - tH, tX + tH, tY - tH) & FaceKit.Seg(tX + tH, tY - tH, tX + tH, tY + tH) & \
                     FaceKit.Seg(tX + tH, tY + tH, tX - tH, tY + tH) & FaceKit.Seg(tX - tH, tY + tH, tX - tH, tY - tH) after tOut
         end switch
      end repeat
   end repeat
   return tOut
end FaceKit.LookCells

-- only where lit meets dark, straight runs joined (the lean style of LIB_BIT's lib_lean, flat)
function FaceKit.LookLean pV, pRows, pCols, pLevel
   local tR, tC, tStart, tEdge, tOut
   -- across: the line under row tR (0 = the top edge)
   repeat with tR = 0 to pRows
      put empty into tStart
      repeat with tC = 1 to pCols + 1
         put (tC <= pCols) and (FaceKit.Lit(pV, tR, tC, pLevel) is not FaceKit.Lit(pV, tR + 1, tC, pLevel)) into tEdge
         if tEdge and tStart is empty then put tC - 1 into tStart
         if not tEdge and tStart is not empty then
            put FaceKit.Seg(tStart, tR, tC - 1, tR) after tOut
            put empty into tStart
         end if
      end repeat
   end repeat
   -- down: the line right of column tC
   repeat with tC = 0 to pCols
      put empty into tStart
      repeat with tR = 1 to pRows + 1
         put (tR <= pRows) and (FaceKit.Lit(pV, tR, tC, pLevel) is not FaceKit.Lit(pV, tR, tC + 1, pLevel)) into tEdge
         if tEdge and tStart is empty then put tR - 1 into tStart
         if not tEdge and tStart is not empty then
            put FaceKit.Seg(tC, tStart, tC, tR - 1) after tOut
            put empty into tStart
         end if
      end repeat
   end repeat
   return tOut
end FaceKit.LookLean

-- marching squares through the cell centres: a smooth outline at the level (levels interpolate)
function FaceKit.LookSmooth pV, pRows, pCols, pLevel
   local tR, tC, tA, tB, tCc, tD, tPts, tOut, tN
   repeat with tR = 0 to pRows
      repeat with tC = 0 to pCols
         -- corners: a top left, b top right, c bottom right, d bottom left (cell centres)
         put FaceKit.Val(pV, tR, tC) into tA
         put FaceKit.Val(pV, tR, tC + 1) into tB
         put FaceKit.Val(pV, tR + 1, tC + 1) into tCc
         put FaceKit.Val(pV, tR + 1, tC) into tD
         put empty into tPts
         if (tA >= pLevel) is not (tB >= pLevel) then put FaceKit.Cross(tC, tR, tC + 1, tR, tA, tB, pLevel) & cr after tPts
         if (tB >= pLevel) is not (tCc >= pLevel) then put FaceKit.Cross(tC + 1, tR, tC + 1, tR + 1, tB, tCc, pLevel) & cr after tPts
         if (tCc >= pLevel) is not (tD >= pLevel) then put FaceKit.Cross(tC + 1, tR + 1, tC, tR + 1, tCc, tD, pLevel) & cr after tPts
         if (tD >= pLevel) is not (tA >= pLevel) then put FaceKit.Cross(tC, tR + 1, tC, tR, tD, tA, pLevel) & cr after tPts
         put the number of lines of tPts into tN
         if tN >= 2 then put line 1 of tPts & comma & line 2 of tPts & cr after tOut
         if tN = 4 then put line 3 of tPts & comma & line 4 of tPts & cr after tOut
      end repeat
   end repeat
   return tOut
end FaceKit.LookSmooth

-- a value at a cell centre (row/column 0 and past the end are 0); centres sit at col - 0.5
function FaceKit.Val pV, pR, pC
   if pV[pR][pC] is a number then return pV[pR][pC]
   return 0
end FaceKit.Val

-- where the level crosses between two cell centres (given as grid corners pC1,pR1 .. pC2,pR2)
function FaceKit.Cross pC1, pR1, pC2, pR2, pV1, pV2, pLevel
   local tT
   put (pLevel - pV1) / (pV2 - pV1) into tT
   return (pC1 - 0.5 + tT * (pC2 - pC1)) & comma & (pR1 - 0.5 + tT * (pR2 - pR1))
end FaceKit.Cross

-- runs of lit cells as one line each, along the rows (scan lines) or down the columns
function FaceKit.LookRuns pV, pRows, pCols, pLevel, pWay
   local tI, tJ, tStart, tLit, tOut, tN, tM
   if pWay is "rows" then
      put pRows into tN
      put pCols into tM
   else
      put pCols into tN
      put pRows into tM
   end if
   repeat with tI = 1 to tN
      put empty into tStart
      repeat with tJ = 1 to tM + 1
         if tJ > tM then
            put false into tLit
         else if pWay is "rows" then
            put FaceKit.Lit(pV, tI, tJ, pLevel) into tLit
         else
            put FaceKit.Lit(pV, tJ, tI, pLevel) into tLit
         end if
         if tLit and tStart is empty then put tJ into tStart
         if not tLit and tStart is not empty then
            if pWay is "rows" then
               put FaceKit.Seg(tStart - 0.85, tI - 0.5, tJ - 1.15, tI - 0.5) after tOut
            else
               put FaceKit.Seg(tI - 0.5, tStart - 0.85, tI - 0.5, tJ - 1.15) after tOut
            end if
            put empty into tStart
         end if
      end repeat
   end repeat
   return tOut
end FaceKit.LookRuns

-- one line a row across the whole grid, lifted by each cell's value (a ridge plot)
function FaceKit.LookRidges pV, pRows, pCols, pRise
   local tR, tC, tY1, tY2, tOut
   repeat with tR = 1 to pRows
      repeat with tC = 1 to pCols - 1
         put tR - 0.5 - FaceKit.Val(pV, tR, tC) * pRise into tY1
         put tR - 0.5 - FaceKit.Val(pV, tR, tC + 1) * pRise into tY2
         put FaceKit.Seg(tC - 0.5, tY1, tC + 0.5, tY2) after tOut
      end repeat
   end repeat
   return tOut
end FaceKit.LookRidges

-- every end of every segment moved a little (hand drawn); the same seed moves it the same way
function FaceKit.Jitter pSegs, pAmount, pSeed
   local tLine, tOut, tI, tLine2
   FaceKit.SeedRand "jitter" & pSeed
   repeat for each line tLine in pSegs
      put empty into tLine2
      repeat with tI = 1 to 4
         put (item tI of tLine) + pAmount * (FaceKit.Rand(2001) - 1001) / 1000 & comma after tLine2
      end repeat
      delete the last char of tLine2
      put tLine2 & cr after tOut
   end repeat
   return tOut
end FaceKit.Jitter

-- every lit cell is a point at its centre, joined to its lit neighbours (right, down, and the
-- diagonals where no square corner already joins them): thin pixel art becomes strokes
function FaceKit.LookJoins pV, pRows, pCols, pLevel
   local tR, tC, tOut, tX, tY
   repeat with tR = 1 to pRows
      repeat with tC = 1 to pCols
         if not FaceKit.Lit(pV, tR, tC, pLevel) then next repeat
         put tC - 0.5 into tX
         put tR - 0.5 into tY
         if FaceKit.Lit(pV, tR, tC + 1, pLevel) then put FaceKit.Seg(tX, tY, tX + 1, tY) after tOut
         if FaceKit.Lit(pV, tR + 1, tC, pLevel) then put FaceKit.Seg(tX, tY, tX, tY + 1) after tOut
         if FaceKit.Lit(pV, tR + 1, tC + 1, pLevel) then
            if not FaceKit.Lit(pV, tR, tC + 1, pLevel) and not FaceKit.Lit(pV, tR + 1, tC, pLevel) then put FaceKit.Seg(tX, tY, tX + 1, tY + 1) after tOut
         end if
         if FaceKit.Lit(pV, tR + 1, tC - 1, pLevel) then
            if not FaceKit.Lit(pV, tR, tC - 1, pLevel) and not FaceKit.Lit(pV, tR + 1, tC, pLevel) then put FaceKit.Seg(tX, tY, tX - 1, tY + 1) after tOut
         end if
         -- a lone point: a tiny cross so it shows
         if not (FaceKit.Lit(pV, tR, tC - 1, pLevel) or FaceKit.Lit(pV, tR - 1, tC, pLevel) or FaceKit.Lit(pV, tR - 1, tC - 1, pLevel) or FaceKit.Lit(pV, tR - 1, tC + 1, pLevel) or FaceKit.Lit(pV, tR + 1, tC - 1, pLevel) or FaceKit.Lit(pV, tR + 1, tC + 1, pLevel) or FaceKit.Lit(pV, tR, tC + 1, pLevel) or FaceKit.Lit(pV, tR + 1, tC, pLevel)) then
            put FaceKit.Seg(tX - 0.2, tY, tX + 0.2, tY) & FaceKit.Seg(tX, tY - 0.2, tX, tY + 0.2) after tOut
         end if
      end repeat
   end repeat
   return tOut
end FaceKit.LookJoins

-- one half copied onto the other, flipped: a face from any half (pSide left | right)
function FaceKit.Mirror pGrid, pSide
   local tLine, tOut, tN, tHalf, tI, tRow
   replace numToChar(13) with empty in pGrid
   repeat for each line tLine in pGrid
      put the number of chars of tLine into tN
      put tN div 2 into tHalf
      put tLine into tRow
      repeat with tI = 1 to tHalf
         if pSide is "right" then
            put char (tN + 1 - tI) of tLine into char tI of tRow
         else
            put char tI of tLine into char (tN + 1 - tI) of tRow
         end if
      end repeat
      put tRow & cr after tOut
   end repeat
   delete the last char of tOut
   return tOut
end FaceKit.Mirror

---------------------------------------------------------------------------- the mesh look

-- The face's SKIN as a grid of lines; its FEATURES (eyes, brows, nose, mouth) cut out, each with
-- its own smooth outline; the head one smooth outline. Which cells are skin:
--   inside = every cell the outside cannot reach through unlit cells (the outside starts at the
--            grid's edge).
--   skin   = the RIM (the lit cells against the outside and every lit cell joined to them: an
--            outline, hair, a hat, a solid thing) and the biggest unlit area inside (bare skin).
--   features = every other piece inside: eyes, nose, mouth drawn in an outline face, holes cut
--            into a solid thing. (A feature drawn touching the outline joins the rim.)
-- Grid lines run through the cell centres every pStep cells and stop where the outlines cross
-- (halfway to the next cell), so lines and outlines meet cleanly.
function FaceKit.LookMesh pV, pRows, pCols, pLevel, pStep, pBulge, pRings, pGap, pCurve
   local tLit, tOut, tR, tC, tQ, tI, tCell, tNR, tNC, tD, tInside, tRim, tSkin, tFeat, tNLit, tNDark, tSkinLit
   local tSegs, tMinR, tMaxR, tMinC, tMaxC, tLine, tLitRim, tHead, tFace, tK, tHIn, tFOut
   if pRings is not a number then put 1 into pRings
   if pGap is not a number then put 0.45 into pGap
   if pCurve is not a number then put 0 into pCurve
   -- lit cells, and the outside: flood from the edge through unlit cells
   repeat with tR = 1 to pRows
      repeat with tC = 1 to pCols
         put FaceKit.Lit(pV, tR, tC, pLevel) into tLit[tR][tC]
         if (tR = 1 or tR = pRows or tC = 1 or tC = pCols) and not tLit[tR][tC] then
            put true into tOut[tR][tC]
            put tR & comma & tC & cr after tQ
         end if
      end repeat
   end repeat
   put 1 into tI
   repeat while tI <= the number of lines of tQ
      put line tI of tQ into tCell
      add 1 to tI
      repeat for each item tD in "-1 0,1 0,0 -1,0 1"
         put item 1 of tCell + word 1 of tD into tNR
         put item 2 of tCell + word 2 of tD into tNC
         if tNR < 1 or tNR > pRows or tNC < 1 or tNC > pCols then next repeat
         if tOut[tNR][tNC] is true or tLit[tNR][tNC] then next repeat
         put true into tOut[tNR][tNC]
         put tNR & comma & tNC & cr after tQ
      end repeat
   end repeat
   -- the rim: lit cells right against the outside, and every lit cell joined to them
   put empty into tQ
   repeat with tR = 1 to pRows
      repeat with tC = 1 to pCols
         if not tLit[tR][tC] then next repeat
         if FaceKit.MeshTouchesOut(tOut, tR, tC, pRows, pCols) then
            put true into tLitRim[tR][tC]
            put tR & comma & tC & cr after tQ
         end if
      end repeat
   end repeat
   put FaceKit.MeshFlood(tQ, tLitRim, tLit, true, pRows, pCols) into tLitRim
   -- the bare skin: the biggest unlit area inside
   put FaceKit.MeshBiggestDark(tLit, tOut, pRows, pCols) into tSkinLit
   put 1000 into tMinR
   put 0 into tMaxR
   put 1000 into tMinC
   put 0 into tMaxC
   repeat with tR = 1 to pRows
      repeat with tC = 1 to pCols
         if tOut[tR][tC] is true then
            put 0 into tInside[tR][tC]
            put 0 into tFeat[tR][tC]
            put false into tSkin[tR][tC]
            next repeat
         end if
         put 1 into tInside[tR][tC]
         put min(tMinR, tR) into tMinR
         put max(tMaxR, tR) into tMaxR
         put min(tMinC, tC) into tMinC
         put max(tMaxC, tC) into tMaxC
         if tLitRim[tR][tC] is true or tSkinLit[tR][tC] is true then
            put true into tSkin[tR][tC]
            put 0 into tFeat[tR][tC]
         else
            put false into tSkin[tR][tC]
            put 1 into tFeat[tR][tC]
         end if
      end repeat
   end repeat
   if tMaxR = 0 then return empty
   -- distance fields in cells: above 0 inside the head / inside a feature, 0 on its outline
   put FaceKit.Signed(tInside, pRows, pCols) into tHead
   put FaceKit.Signed(tFeat, pRows, pCols) into tFace
   -- the outlines: the head's rings go inward, every feature's rings go outward
   repeat with tK = 0 to pRings - 1
      put FaceKit.LookSmooth(tHead, pRows, pCols, tK * pGap) after tSegs
      put FaceKit.LookSmooth(tFace, pRows, pCols, -tK * pGap) after tSegs
   end repeat
   put (pRings - 1) * pGap into tHIn
   put -(pRings - 1) * pGap into tFOut
   -- the grid through the cell centres, a piece between two centres at a time, cut where it
   -- meets the innermost head ring or the outermost feature ring
   repeat with tR = 1 to pRows
      if (tR - tMinR) mod pStep is not 0 then next repeat
      repeat with tC = 0 to pCols
         put FaceKit.MeshPiece(tHead, tFace, tHIn, tFOut, tR, tC, tR, tC + 1) after tSegs
      end repeat
   end repeat
   repeat with tC = 1 to pCols
      if (tC - tMinC) mod pStep is not 0 then next repeat
      repeat with tR = 0 to pRows
         put FaceKit.MeshPiece(tHead, tFace, tHIn, tFOut, tR, tC, tR + 1, tC) after tSegs
      end repeat
   end repeat
   if pBulge > 0 or pCurve > 0 then
      put FaceKit.Bulge(tSegs, (tMinC + tMaxC - 1) / 2, (tMinR + tMaxR - 1) / 2, (tMaxC - tMinC + 1) / 2, (tMaxR - tMinR + 1) / 2, pBulge, pCurve) into tSegs
   end if
   return tSegs
end FaceKit.LookMesh

function FaceKit.MeshTouchesOut pOut, pR, pC, pRows, pCols
   if pR = 1 or pR = pRows or pC = 1 or pC = pCols then return true
   return pOut[pR - 1][pC] is true or pOut[pR + 1][pC] is true or pOut[pR][pC - 1] is true or pOut[pR][pC + 1] is true
end FaceKit.MeshTouchesOut

-- bends the drawing as if it lay on a rounded head. pAmount 0..1 (bulge): the middle swells and
-- the sides crowd. pCurve 0..1: the lines across bend toward the middle line at the sides (the
-- upper ones droop, the lower ones lift) and the lines down bow out, as on a ball.
function FaceKit.Bulge pSegs, pCX, pCY, pHW, pHH, pAmount, pCurve
   local tLine, tOut
   if pCurve is not a number then put 0 into pCurve
   repeat for each line tLine in pSegs
      put FaceKit.BulgePoint(item 1 of tLine, item 2 of tLine, pCX, pCY, pHW, pHH, pAmount, pCurve) & comma & \
            FaceKit.BulgePoint(item 3 of tLine, item 4 of tLine, pCX, pCY, pHW, pHH, pAmount, pCurve) & cr after tOut
   end repeat
   return tOut
end FaceKit.Bulge

function FaceKit.BulgePoint pX, pY, pCX, pCY, pHW, pHH, pAmount, pCurve
   local tU, tV, tU2, tV2
   put max(-1, min(1, (pX - pCX) / pHW)) into tU
   put max(-1, min(1, (pY - pCY) / pHH)) into tV
   put (1 - pAmount) * tU + pAmount * sin(tU * pi / 2) into tU2
   put (1 - pAmount) * tV + pAmount * sin(tV * pi / 2) into tV2
   put tV2 * (1 - pCurve * 0.35 * tU2 * tU2) into tV2
   put tU2 * (1 - pCurve * 0.12 * tV2 * tV2) into tU2
   return (pCX + tU2 * pHW) & comma & (pCY + tV2 * pHH)
end FaceKit.BulgePoint

-- grows pMarked (true cells) from the queue through cells whose pLit is pWant (4 neighbours)
function FaceKit.MeshFlood pQ, pMarked, pLit, pWant, pRows, pCols
   local tI, tCell, tD, tNR, tNC
   put 1 into tI
   repeat while tI <= the number of lines of pQ
      put line tI of pQ into tCell
      add 1 to tI
      repeat for each item tD in "-1 0,1 0,0 -1,0 1"
         put item 1 of tCell + word 1 of tD into tNR
         put item 2 of tCell + word 2 of tD into tNC
         if tNR < 1 or tNR > pRows or tNC < 1 or tNC > pCols then next repeat
         if pMarked[tNR][tNC] is true then next repeat
         if pLit[tNR][tNC] is not pWant then next repeat
         put true into pMarked[tNR][tNC]
         put tNR & comma & tNC & cr after pQ
      end repeat
   end repeat
   return pMarked
end FaceKit.MeshFlood

-- the biggest piece of unlit cells inside (not outside): [row][col] = true
function FaceKit.MeshBiggestDark pLit, pOut, pRows, pCols
   local tSeen, tBest, tBestN, tR, tC, tPiece, tN, tKey, tC2
   put 0 into tBestN
   repeat with tR = 1 to pRows
      repeat with tC = 1 to pCols
         if pLit[tR][tC] or pOut[tR][tC] is true or tSeen[tR][tC] is true then next repeat
         put empty into tPiece
         put true into tPiece[tR][tC]
         put FaceKit.MeshFlood(tR & comma & tC & cr, tPiece, pLit, false, pRows, pCols) into tPiece
         put 0 into tN
         repeat for each key tKey in tPiece
            add the number of lines of the keys of tPiece[tKey] to tN
            repeat for each key tC2 in tPiece[tKey]
               put true into tSeen[tKey][tC2]
            end repeat
         end repeat
         if tN > tBestN then
            put tN into tBestN
            put tPiece into tBest
         end if
      end repeat
   end repeat
   return tBest
end FaceKit.MeshBiggestDark

-- one grid piece between two cell centres, cut where it crosses an outline (empty: none)
function FaceKit.MeshPiece pHead, pFace, pHIn, pFOut, pR1, pC1, pR2, pC2
   local tH1, tH2, tF1, tF2, tA, tB, tT0, tT1, tT
   put pHead[pR1][pC1] into tH1
   put pHead[pR2][pC2] into tH2
   put pFace[pR1][pC1] into tF1
   put pFace[pR2][pC2] into tF2
   if tH1 is not a number or tH2 is not a number then return empty
   put (tH1 >= pHIn) and (tF1 < pFOut) into tA
   put (tH2 >= pHIn) and (tF2 < pFOut) into tB
   if not tA and not tB then return empty
   put 0 into tT0
   put 1 into tT1
   if (tH1 >= pHIn) is not (tH2 >= pHIn) then
      put (pHIn - tH1) / (tH2 - tH1) into tT
      if tA then
         put min(tT1, tT) into tT1
      else
         put max(tT0, tT) into tT0
      end if
   end if
   if (tF1 < pFOut) is not (tF2 < pFOut) then
      put (pFOut - tF1) / (tF2 - tF1) into tT
      if tA then
         put min(tT1, tT) into tT1
      else
         put max(tT0, tT) into tT0
      end if
   end if
   if tT1 <= tT0 then return empty
   return FaceKit.Seg(pC1 - 0.5 + tT0 * (pC2 - pC1), pR1 - 0.5 + tT0 * (pR2 - pR1), \
         pC1 - 0.5 + tT1 * (pC2 - pC1), pR1 - 0.5 + tT1 * (pR2 - pR1))
end FaceKit.MeshPiece

-- a signed distance field of a 0/1 mask ([row][col], rows 0..pRows+1 and columns 0..pCols+1):
-- inside (1) it is the distance to the nearest 0 cell less a half, outside it is a half less the
-- distance to the nearest 1 cell, so the 0 line runs halfway between the two
function FaceKit.Signed pMask, pRows, pCols
   local tIn, tOut, tR, tC, tS
   put FaceKit.Chamfer(pMask, pRows, pCols, 0) into tIn
   put FaceKit.Chamfer(pMask, pRows, pCols, 1) into tOut
   repeat with tR = 0 to pRows + 1
      repeat with tC = 0 to pCols + 1
         if pMask[tR][tC] = 1 then
            put tIn[tR][tC] - 0.5 into tS[tR][tC]
         else
            put 0.5 - tOut[tR][tC] into tS[tR][tC]
         end if
      end repeat
   end repeat
   return tS
end FaceKit.Signed

-- distance (in cells, 1 and 1.414 steps) from every cell to the nearest cell whose mask is pWant
function FaceKit.Chamfer pMask, pRows, pCols, pWant
   local tD, tR, tC, tV, tBit
   repeat with tR = 0 to pRows + 1
      repeat with tC = 0 to pCols + 1
         put 0 into tBit
         if pMask[tR][tC] = 1 then put 1 into tBit
         if tBit = pWant then
            put 0 into tD[tR][tC]
         else
            put 100000 into tD[tR][tC]
         end if
      end repeat
   end repeat
   repeat with tR = 0 to pRows + 1
      repeat with tC = 0 to pCols + 1
         put tD[tR][tC] into tV
         if tC > 0 then put min(tV, tD[tR][tC - 1] + 1) into tV
         if tR > 0 then
            put min(tV, tD[tR - 1][tC] + 1) into tV
            if tC > 0 then put min(tV, tD[tR - 1][tC - 1] + 1.4142) into tV
            if tC <= pCols then put min(tV, tD[tR - 1][tC + 1] + 1.4142) into tV
         end if
         put tV into tD[tR][tC]
      end repeat
   end repeat
   repeat with tR = pRows + 1 down to 0
      repeat with tC = pCols + 1 down to 0
         put tD[tR][tC] into tV
         if tC <= pCols then put min(tV, tD[tR][tC + 1] + 1) into tV
         if tR <= pRows then
            put min(tV, tD[tR + 1][tC] + 1) into tV
            if tC <= pCols then put min(tV, tD[tR + 1][tC + 1] + 1.4142) into tV
            if tC > 0 then put min(tV, tD[tR + 1][tC - 1] + 1.4142) into tV
         end if
         put tV into tD[tR][tC]
      end repeat
   end repeat
   return tD
end FaceKit.Chamfer

---------------------------------------------------------------------------- presets

-- A PRESET is key=value lines: where a face comes from and how it is drawn (the Face Studio
-- saves them; LIB_FACE/presets holds the shared ones). source= Library | Maker | Depth | Things:
--   Library  name=faces/ttrpg_wren.txt (inside pFolder, the LIB_FACE folder)
--   Maker    expression= and the recipe's keys (seed=, kind=, headW= ...)
--   Things   thing=, seed=, expression=        Depth  open=, smile= (xt3d's face in use)
-- then look= and that look's settings (level=, step=, rings= ...).
--   put FaceKit.PresetSegments(url ("file:" & tPath), tLibFace) into tLines
function FaceKit.PresetValues pText
   local tA, tLine, tKey
   replace numToChar(13) with empty in pText
   set the itemDelimiter to "="
   repeat for each line tLine in pText
      put word 1 to -1 of item 1 of tLine into tKey
      if tKey is empty or char 1 of tKey is "#" then next repeat
      put word 1 to -1 of item 2 to -1 of tLine into tA[tKey]
   end repeat
   return tA
end FaceKit.PresetValues

function FaceKit.PresetGrid pText, pFolder
   local tA
   put FaceKit.PresetValues(pText) into tA
   switch tA["source"]
      case "Library"
         return textDecode(url ("binfile:" & pFolder & "/" & tA["name"]), "UTF-8")
      case "Maker"
         return FaceKit.Grid(pText, tA["expression"])
      case "Things"
         return FaceKit.Pareidolia(tA["thing"], tA["seed"], tA["expression"])
      case "Depth"
         return FaceKit.FromDepth(tA["open"], tA["smile"])
   end switch
   return empty
end FaceKit.PresetGrid

-- the preset's face in its look: one segment a line (x1,y1,x2,y2 in cells)
function FaceKit.PresetSegments pText, pFolder
   local tA
   put FaceKit.PresetValues(pText) into tA
   return FaceKit.Segments(FaceKit.PresetGrid(pText, pFolder), tA["look"], tA)
end FaceKit.PresetSegments
