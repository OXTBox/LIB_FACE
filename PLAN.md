# LIB_FACE plan

26 Nov 2026, Opus. Started from `About_LIB_FACE.txt`: "all our human/robot face making
procedural systems, editors and library of faces in bitmap, vector, and/or 3D formats."

**TWO ENGINES:** Vibecode3D (XT) is pure xTalk, and xRay (xt3d) is the raylib bridge.
`vibe_engine_xt3d` is a GENERATED Engine-1 script, so never edit it by hand. A face here
is plain data (a grid of 0/1), so both engines draw it through LIB_MAP's `Map.BlockEdges`,
as they already draw the Claude face and the Sarge.

## What already exists (not moved, games load these by path)

| Face | Where | Format |
|---|---|---|
| Claude "HI!" face | `LIB_MCP/assets/claude_face_bits.txt` | 48 x 26 one-bit grid |
| The Sarge, two shout frames | `LIB_GAMES/Vibecode3D_Games/Thrmnlra/Data/Faces/sarge_shout1/2.txt` | 48 x 26, frames swapped for the shout |
| Play.Face card | `LIB_GAMES/Vibecode3D_Games/Vibecode3D_Play_Face.livecodescript` | grid -> `Map.BlockEdges` -> wire mesh, sways |
| xt3d face demo | `xt3D_Raylib_Livecode_Bridge/demos/xt3d_face.livecodescript` | a different kind: a real 3D wire face (36 x 22 depth surface built from smooth bumps: sockets, brows, nose, lips, chin), mouth open/smile controls, rendered to PNG by raylib. The starting point for the 3D form |
| 웃 person | LIB_UNICODE | stick body with bones, the head a ball |

So we have two kinds: **flat faces (a 48 x 26 grid of 0/1**, where an expression or an
animation frame is just another grid) and the xt3d **depth face**. FaceKit makes flat faces;
step 5 joins a recipe to the depth face.

## Done today: FaceKit (`lib_face.livecodescript`)

- A **recipe** (a few `key=value` lines) says what the face is like: human or robot head,
  head size, eye gap/size/height, nose, mouth width/height, a top (hair, cap, campaign hat,
  antenna) and ears. `FaceKit.Recipe(seed)` makes a recipe from any number or word, so
  `FaceKit.Recipe("Sarge")` is the same face every time, on both engines, because it uses
  our own random numbers and not the engine's.
- `FaceKit.Grid(recipe, expression)` draws it. There are 8 expressions: calm, happy,
  angry, sad, surprised, blink, shout1, shout2 (shout1 and shout2 are the two frames of
  the Sarge's shout).
- `FaceKit.Sheet(recipe)` gives all 8 expressions, and `FaceKit.Preview(grid)` gives
  `#` and `.` to read.
- Test: `tests/t01_facekit.txt`. Run it with
  `python3 -I OXT-BEYOND/tests/oxt_headless.py --engine both LIB_FACE/tests/t01_facekit.txt`.
  All 7 checks pass on both test engines, with the same results on both: 40 seeds x 8
  expressions, every grid 26 x 48 and mirror-symmetric, seeds repeatable.
- `tests/t02_blockedges.txt`: generated faces go through LIB_MAP's `Map.BlockEdges`
  like the real Sarge file. The generated sergeant gives 1381 segments and the Sarge file
  1146. 15 seeds x 8 expressions all draw, on both engines (4/4 pass).
- Samples in `samples/`: a hand-written sergeant (two shout frames, a drop-in for the
  Thrmnlra files: same format, not yet tried in the game), a robot sheet, `contact_sheet.txt` (every top on human and robot, plus all 8 expressions), and sheets for the seeds Sarge, Claude, Vector, 1, 2 and 3.
- Not seen in a game window yet.

## Roadmap (owner, 26 Nov: library first; organise the methods with GUI controls;
## "everything can be a face", and raw lines are only the first look)

0. **Library**: INDEX.md + `faces/` (done 26 Nov). Keep adding every face we find.
0b. **Looks** (done 26 Nov, main): 10 line looks (blocks, lean, smooth + contour bands, scan,
    columns, stitch, plus, halftone, hatch, ridges) + jitter; faces may hold levels 0-9;
    **pareidolia** (house, moon, socket, cloud, car, mug, tree, blob with a face cut in);
    xt3d's **depth face** as a source. Tables `looks.tsv`, `opts.tsv`.
0c. **Face Studio** (done 26 Nov, branch face-studio, waits for his look): one window, a
    control set per source and per look, built from the tables; seen in OXT-Beyond.
0c2. **mesh look** (27 Nov, owner's reference `LIB_LLMOUT/Read/LIB_FACE/gridhead1.png`): the skin a
    grid of clean lines, features cut out with their own outlines, bulge; plus **mirror** (every
    look) and **joins** (pixel art as points + edges). Next for mesh: a taller head shape for the
    maker, double outlines round features, a finer grid on 48 x 26 faces, "thin first" for joins.
0d. Next looks to try: glyphs (characters as cells), circles, isometric lift, mirrored
    halves (wild symmetry), "find a face" in noise or in a level map; faces on 3D objects.
1. **Face Lab card** in Vibecode3D_Games (next): seed field, Random button, expression
   keys 1-8, the face as raised blocks like Play.Face, and Save, which writes a `.recipe` and
   its grids. Same card later on xt3d.
2. **Talking and blinking**: a face plays a little `.seq` clip (blink every few seconds,
   shout1/shout2 on each word), using the Sequencer we already have. Thrmnlra's Sarge can
   then come from a recipe.
3. **Face library**: `faces/<name>.recipe` plus the grids made from it, and an INDEX. The
   Claude face and the Sarge are listed as references, not copied.
4. **Vector form**: the grid becomes clean outline lines (`Lean.GridSegments` in
   LIB_BIT's lib_lean already does this for grids), for the 1983 arcade look and for HUD portraits.
5. **3D form**: a recipe drives the xt3d depth face (eye gap, mouth, brows -> its bumps),
   or the face sits on the 웃 person's head; and bitmap PNGs for 2D games
   (Meadow Marsh portraits, TTRPG character cards).
6. **More parts**: beards, glasses, scars, visors, cheeks; asymmetric parts (wink, eye
   patch); then bigger grids (96 x 52) for close-ups.

## Choices that are the owner's (my default in **bold**)

- Human or robot first: **both, from one recipe**, as built.
- Order: **library first (owner), then the Face Studio window**.
- Which game gets generated faces first: **Thrmnlra (the Sarge from a recipe)**, then
  Meadow Marsh NPC portraits.
- LIB_FACE is not on git yet. **Make it a repo on main locally**; putting it on OXTBox
  public waits for his word.

## Known looks to tune

- The outer end of a brow can touch the oval on narrow heads.
- Robots with hair or a cap look like they're wearing a wig; maybe robots only get antenna/none.
