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
## Prefix FaceKit. (not Face.: the Play.Face card already owns Face.*)
######################################################################################

constant kFaceW = 48, kFaceH = 26
constant kFaceCX = 24        -- symmetric parts are drawn at columns kFaceCX - d and kFaceCX + 1 + d
constant kFaceCY = 15        -- the centre row of the head
constant kFaceExpressions = "calm,happy,angry,sad,surprised,blink,shout1,shout2"
constant kFaceTops = "none,hair,cap,campaign,antenna"

local sFaceGrid              -- [row] = 48 chars while a face is drawn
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
   put "ears=" & (FaceKit.Rand(2) - 1) after tR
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
   put FaceKit.Clamp(tA["headW"], 13, 19, 16) into tA["headW"]
   put FaceKit.Clamp(tA["headH"], 9, 11, 10) into tA["headH"]
   put FaceKit.Clamp(tA["eyeSize"], 1, 3, 2) into tA["eyeSize"]
   -- the eye and its brow stay inside the head
   put FaceKit.Clamp(tA["eyeGap"], 4, min(9, tA["headW"] - tA["eyeSize"] - 4), 6) into tA["eyeGap"]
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
   local tY, tG, tS, tDy
   put kFaceCY + pA["eyeY"] into tY
   put pA["eyeGap"] into tG
   put pA["eyeSize"] into tS
   switch pExpr
      case "blink"
         FaceKit.SymRun tY, tG - tS, tG + tS
         break
      case "happy"
         -- closed and smiling: an upside-down V
         FaceKit.SymRun tY - 1, tG - tS + 1, tG + tS - 1
         FaceKit.Sym tY, tG - tS
         FaceKit.Sym tY, tG + tS
         break
      case "surprised"
         FaceKit.SymBox tY - tS, tY + tS, tG - tS - 1, tG + tS + 1
         FaceKit.Sym tY, tG
         break
      case "angry"
      case "shout1"
      case "shout2"
         -- narrowed: one row, the outer half hooded
         FaceKit.SymRun tY, tG - tS, tG + tS
         FaceKit.SymRun tY - 1, tG, tG + tS
         break
      default
         if pA["kind"] is "robot" then
            FaceKit.SymBox tY - 1, tY + max(0, tS - 1), tG - tS, tG + tS
         else
            repeat with tDy = 0 to max(0, tS - 2)
               FaceKit.SymRun tY + tDy, tG - tS + 1, tG + tS - 1
            end repeat
         end if
   end switch
end FaceKit.DrawEyes

-- the top row the eye takes in this expression (DrawEyes draws it)
function FaceKit.EyeTop pA, pExpr
   local tY
   put kFaceCY + pA["eyeY"] into tY
   switch pExpr
      case "blink"
         return tY
      case "surprised"
         return tY - pA["eyeSize"]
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
   put pA["eyeGap"] - pA["eyeSize"] - 1 into tIn
   put pA["eyeGap"] + pA["eyeSize"] + 1 into tOut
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
      put tY - tLift + round(tTilt * (tOut - tD) / (tOut - tIn)) - tTilt into tRow
      FaceKit.Sym max(tMinRow, tRow), tD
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
         FaceKit.SymRun tY, 0, tW - 1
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
