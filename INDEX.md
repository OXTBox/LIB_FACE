# LIB_FACE index: every face we have

Started 26 Nov 2026. `faces/` holds **copies**. Each original stays where its game loads it,
so editing a copy here does not change the game; the Source column says which file to
change for that.

## Grid faces (0/1 rows; 1 = lit cell / raised block)

| File | Size | Who | Source (the original) | Used by |
|---|---|---|---|---|
| `faces/claude_hi.txt` | 48 x 26 | Claude, the smiling "I" of "HI!" | `LIB_MCP/assets/claude_face_bits.txt` | Play.Face card, LIB_MCP "connected" card |
| `faces/sarge_shout1.txt`, `sarge_shout2.txt` | 48 x 26, 2 frames | The Sarge, campaign hat, V brows, shouting | `LIB_GAMES/Vibecode3D_Games/Thrmnlra/Data/Faces/` | Thrmnlra angry close-ups (`Thrm.MakeFaces`) |
| `faces/ttrpg_wren.txt` | 16 x 16 | Wren: wiry traveller, patched grey cloak (colour 140,210,160) | `cPartyText` of `LIB_TTRPG/client/TTRPG_Client.oxtstack` | TTRPG Studio party strip (`Client.DrawFace`, 3 px a cell) |
| `faces/ttrpg_brakka.txt` | 16 x 16 | Brakka: dwarf, dented helm, braided beard (230,170,90) | same | same |
| `faces/ttrpg_sela.txt` | 16 x 16 | Sela: tall elf, long silver hair (170,180,250) | same | same |
| `faces/ttrpg_mott.txt` | 16 x 16 | Mott: curly-haired halfling (240,220,120) | same | same |

## 3D faces

| File | What | Used by |
|---|---|---|
| `xt3D_Raylib_Livecode_Bridge/demos/xt3d_face.livecodescript` | Wire face on a 36 x 22 depth surface (sockets, brows, nose, lips, chin), mouth open/smile, rendered to PNG | xt3d demo, LIB_PUBLIC screens |

## Face makers

| File | What |
|---|---|
| `livecode/lib_face.livecodescript` (FaceKit) | 48 x 26 human or robot face from a seed or name, 8 expressions; see PLAN.md |

## Not yet looked at

- `LIB_BIN/igame3d_last_working_Livecode_6_version/Data/WTF/avatarp1.wtf` (old iGame3D avatar model)
- Meadow Marsh / Dead Days figures (`Fig.Make`): the heads are wire rings, no faces yet
