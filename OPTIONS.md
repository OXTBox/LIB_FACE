# LIB_FACE options: everything a user can set

The owner, 27 Nov 2026: every option should be one the user can reach. "These should be pure face
controls: eye width, distance, slant, and mouth features will be important." This is the list:
**done** means it is in FaceKit and the Face Studio has a control for it; **planned** is the list
to work into the system next.

## Where the face comes from (SOURCE)

| Source | Options | |
|---|---|---|
| Library | any face in `faces/` and `samples/` | done |
| Maker | seed (number or name), kind human/robot, top (none, hair, cap, campaign hat, antenna), expression (8), and the face controls below | done |
| Depth | xt3d's 3D face: mouth open, smile | done |
| Things | house, moon, socket, cloud, car, mug, tree, blob; seed; expression (5) | done |
| Presets | a saved mix of source + face + look + settings, one click | done |

## Face controls (Maker; `recipe.tsv` builds the Studio's sliders)

| Control | Range | |
|---|---|---|
| head width / height | headW 9-19, headH 9-11 | done |
| chin (how much the jaw narrows) | 0-1 | done |
| eye distance | eyeGap 3-9 | done |
| eye width | eyeW 1-4 | done |
| eye height | eyeH 1-4 | done |
| eye slant | -2 (outer corners down) .. 2 (up) | done |
| eye height on the face | eyeY -4..-2 | done |
| nose | none, line, dot | done |
| mouth width | mouthW 3-8 | done |
| mouth height on the face | mouthY 3-7 | done |
| lips | a line, thin (a dip in the top lip), full | done |
| ears | off / on | done |
| eye shape | almond, round, square, narrow | planned |
| pupils / irises | none, dot, ring | planned |
| eyelids | a lid line over the eye, heavy or light | planned |
| brows | thickness, arch, length, angle of their own (not only from the expression) | planned |
| nose | width, length, nostrils, bridge | planned |
| mouth | open amount and smile amount as sliders (between the 8 expressions) | planned |
| lips | top and bottom thickness apart | planned |
| cheekbones, jaw width, forehead height | | planned |
| asymmetry | one side different (a wink, a scar, a raised brow) | planned |
| face only | crop a library face to the face: no shoulders, no neck (the TTRPG portraits have them) | planned |
| bigger grids | 64 x 64 and up for fine faces | planned |

## Looks (every look answers line segments; `looks.tsv` + `opts.tsv` build the sliders)

| Look | Its settings | |
|---|---|---|
| mesh | level, step (cells between grid lines), rings (1-3 outlines round the head and every feature), gap (between those outlines), bulge, curve, jitter, mirror | done |
| blocks, stitch, plus | level, size, jitter, mirror | done |
| lean, scan, columns, hatch, joins | level, jitter, mirror | done |
| smooth | level, bands (a contour map), jitter, mirror | done |
| halftone | size, jitter, mirror | done |
| ridges | rise, jitter, mirror | done |
| mirror (every look) | off, the left half, the right half | done |
| joins: thin first | shrink thick parts to one-cell strokes before joining | planned |
| glyphs | a character a cell | planned |
| circles | a ring a cell | planned |
| isometric | the face lifted into 3D steps | planned |
| find a face | the eyes-and-mouth triangle found in noise or a level map | planned |

## Drawing (Studio only)

Colour (green, cyan, amber, magenta, white), glow, line width 1-4. Done.
