# LIB_FACE

Human, robot and "anything" faces for our games: a library of faces, the ways to make them, and
the looks to draw them in. Everything can be a face.

## What is here

| Path | What |
|---|---|
| `INDEX.md` | every face we have: size, who, where the original lives, which game uses it |
| `faces/` | copies of those faces (the originals stay in their games) |
| `livecode/lib_face.livecodescript` | `FaceKit.*`: the library (makers, looks); its API is in its header |
| `tests/` | headless checks, run with `OXT-BEYOND/tests/oxt_headless.py --engine both tests/<file>` |
| `samples/` | faces made by FaceKit (a sergeant, a robot, contact sheets) |
| `presets/` | shared presets: a source + face + look + settings, one name (`FaceKit.PresetSegments`) |
| `recipe.tsv` | the Maker's face controls (head, chin, eye width/height/distance/slant, mouth, lips) |
| `OPTIONS.md` | every option a user can set, done and planned |
| `face_studio.livecodescript` | **Face Studio**: open it in OXT-Beyond. Every source (Library, Maker, Depth, Things, Presets) in every look, with the settings as sliders |
| `looks.tsv`, `opts.tsv` | the looks and their settings; the Studio builds its controls from them (a new look = one row + one handler in lib_face) |
| `PLAN.md` | where LIB_FACE is going |

A game takes a preset in one line (same lines on both engines):

```
start using stack "<path>/LIB_FACE/livecode/lib_face.livecodescript"
put FaceKit.PresetSegments(url ("file:<path>/LIB_FACE/presets/mesh_wren.preset.txt"), "<path>/LIB_FACE") into tLines
-- tLines: x1,y1,x2,y2 in cells, one segment a line
```

## The face format

A flat face is rows of `0` and `1` (1 = a lit cell / raised block). Two sizes are in use:
16 x 16 portraits (TTRPG party strip) and 48 x 26 close-ups (Claude face, Thrmnlra's Sarge).
LIB_MAP's `Map.BlockEdges` turns any of them into a wire mesh on both engines.

**TWO ENGINES:** Vibecode3D (XT) is pure xTalk, and xRay (xt3d) is the raylib bridge.
`vibe_engine_xt3d` is a GENERATED Engine-1 script. FaceKit itself is plain xTalk maths, so
both engines can use it.

## Licence

GPL-3.0 (see `LICENSE`), because the xTalk work here is built on the GPL-licensed xTalk engine.
Copyright (c) 2026 xAction.
