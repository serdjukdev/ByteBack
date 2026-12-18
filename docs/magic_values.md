# Magic values

| Name | Value | Where | Meaning |
|---|---|---|---|
| START_PROG | #8100 | launcher.asm | start code, pages #04-#05; stack below it |
| ROM0_PAGE | #06, #07 | base/defines.asm | RAM in slots 0-1: IM1 handler #0038, frame_tick #0100, sound buffers |
| ULA_PAGE | #0E | base/defines.asm | ULA screen (bank 7), slot 2 |
| BBK_PAGE | #10 | base/defines.asm | game code, slot 6, 8K at most |
| BBK_MAP_PAGE | #11 | base/defines.asm | maze page, slot 3: BBK_MAP #6000 (64x64 cells), BBK_STEPS #7000, BBK_DIRS #7400 (32x32 nodes), BBK_QUEUE #7800 |
| BBK_GFX_PAGE | #12 | base/defines.asm | title page, slot 3: BBK_TITLE #6000 (.scr, 6912), BBK_FONT #7B00 (chars 32..127), BBK_HELP #7E00 (help_text.asm, to #7FFF) |
| BBK_PIC_PAGE / BBK_PICS | #13, #14 / #6000 | base/defines.asm, byteback/sprites.asm | sprites.bin, slot 3, only while sprites_init sends them; end of the second page - fx.asm |
| BBK_MUS_PAGE | #15 | base/defines.asm | title music and its buffers, slot 7 |
| free pages | #2B..#5F | base/defines.asm | Next 1MB (768K for programs) |
| LAYERS_GAME | %00101011 | base/defines.asm | nextreg #15: S U L, sprites over the border, later sprite on top |
| nextreg #69 | %01000000 | base/layers.asm | layer 2 off, ULA shows the shadow screen |
| SND_RATE / SND_PRESCALER / SND_FRAME | 16000 / 55 / 317 | base/sound.asm | sounds in the game: bytes a second, DMA divider, bytes a frame |
| SND_PORT / SND_SILENCE | #DF / #80 | base/sound.asm | DAC A+D / middle of 8 bit |
| sprite palette | colour = its number (RRRGGGBB) | byteback/sprites.asm | 8 bit sprites, #E3 transparent |
| MUS_RATE, MUS_PRESCALER, MUS_FRAME | 43750, 20, 872 | byteback/_music.asm, music.asm | title music: samples a second, DMA divider, bytes a frame (19.93 ms) |
| MUS_LEVEL | 48 | byteback/music.asm | DAC step of one of 4 voices, 63 at most |
| mus_buf_a / mus_buf_b | #F930 / #FC98 | byteback/music.asm | its 2 buffers, end of BBK_MUS_PAGE in slot 7 |
| FX_LEVEL | 48 | byteback/fx.asm | DAC step of the sounds around SND_SILENCE, 1..127 |
| FX_OFFSET | #3800 | byteback/byteback.asm | fx.asm in BBK_PIC_PAGE, 2K, #F800 in slot 7; at most 56 patterns before it |
| FX_NOISE / FX_REST | 0 / 255 | byteback/fx.asm, make_sounds.py | fx_width: noise / silence; 1..128 = pulse width |
| fx_random ^ #2D | 16 bit | byteback/fx.asm | noise register, shift left, x^16+x^5+x^3+x^2+1; never 0 |
| ROW_CREDIT / BBK_CREDIT_TIME / CREDITS | 23 / 125 / 4 | byteback/title.asm, help_text.asm | ULA row of the authors line (tilemap) / frames of one text / texts, 33 bytes each |
| BBK_TITLE_TIME, BBK_HELP_TIME | 500, 500 | byteback/help.asm | frames: the title waits, then the help is shown |
| BBK_PILOT / BBK_TAPE_BITS | 75 / 1 | byteback/title.asm | pilot: * 32 pulses, 75 = 1.5 s / border stripes a screen byte, 1 = 5 s for the screen |
| TAPE_PILOT / TAPE_0 / TAPE_1 | 667 / 263 / 526 | byteback/title.asm | ROM loader pulses 2168 / 855 / 1710 T * 8 (28 MHz) / 26 T of the loop |
| TAPE_FLIP | %00010111 | byteback/title.asm | port #FE: red-cyan or blue-yellow, speaker bit 4 |
| BBK_LOOPS_STEP | 4 | byteback/maze.asm | fewer walls opened on every retry. Simulated with 100 nodes: 20 walls = 1.1 tries on average, 40 = 2.9, 60 = 19 |
| DIFF_EASY/NORMAL/HARD_LOOPS | 60 / 40 / 20 | byteback/difficulty.asm | walls opened for loops |
| DIFF_EASY/NORMAL/HARD_NODES | 50 / 70 / 100 | byteback/difficulty.asm | node steps from the start room to the treasure room at least, 1 node = 2 moves; min_steps = + 1 |
| DIFF_START / DIFFS | 1 / 3 | byteback/difficulty.asm | difficulty without a save file (normal) / how many |
| ROW_DIFF / ROW_STATS | 9 / 14 | byteback/difficulty.asm | ULA rows of the difficulty word (40 columns) and the first score line (80 columns) |
| ROW_CODE / ROW_BUTTONS | 11 / 13 | byteback/level_code.asm | title, ULA rows on the tilemap: level code; PLAY and BACK while it is typed; above ROW_STATS |
| ROW_OVER_CODE / ROW_OVER_BUTTONS | 20 / 22 | byteback/level_code.asm | screen of the end, ULA rows: level code; REPLAY, MAP, MENU |
| BLINK | 16 | byteback/level_code.asm | frames the chosen char or button of the title is seen, then hidden; a power of 2, up to 64 |
| level code | E / N / H + 5 digits | byteback/level_code.asm | difficulty and seed 1..65535; typed more - 65535, 0 - 1 |
| MENU_* | 0 none, 1 time, 2 play | byteback/level_code.asm | LevelCode.frame: nothing, a key (time to the help anew), start |
| BTN_* | 0 replay, 1 map, 2 menu | byteback/level_code.asm | LevelCode.over: the button pressed |
| STATS_COL / STATS_ROWS | 0 / 6 | byteback/difficulty.asm | score column of 80 (0 = tilemap edge in the border, 8 = picture edge) / lines: name, won, lost, rate, best, streak |
| STATS_WIDTH | 16 | byteback/difficulty.asm | cells of 80 a score line fills, empty after the text: printed with no wipe, no flicker |
| MEDALS_X / MEDALS_Y / MEDALS_STEP / MEDAL_SPEED | 288 / 55 / 38 / 8 | byteback/medals.asm | column of medals on the title, 320x256 pixels / frames a picture, 2..16 |
| OVER_Y / ROW_NEW / OVER_HALF | 48 / 7 / 20 | byteback/medals.asm | new medals on the end screen: y, row of NEW MEDAL, half of the step |
| MEDAL_EASY/NORMAL/HARD_TIME | 60 / 90 / 180 | byteback/medals.asm | seconds, a win must be quicker |
| Save.medal bits | 0..3 | byteback/medals.asm | no iron, no lamps, no batteries, quick |
| Medals.offered | %1111 / %1111 / %1011 | byteback/medals.asm | medals of EASY / NORMAL / HARD, bits of Save.medal: no battery medal on HARD |
| MEDALS_L2_PAGE | #1E..#27 | base/defines.asm | layer 2 320x256 for the medals, a page = 32 columns |
| MEDALS_PAGE | #28..#2A | base/defines.asm | medals.bin: 20 pictures of 1024 bytes, by columns |
| ROW_OVER_STATS | 15 | byteback/score.asm | game over screen: time, moves, bugs, NEW BEST rows |
| TIME_FRAMES | 50 | byteback/score.asm | frames a second: time M:SS; time is a word, stops at 65535 (21:50) |
| POINTER_DIFF / NEAR_X / NEAR_Y | 0 / 4 / 3 | byteback/pointer.asm | difficulty with the pointer / cells: goal in the window, no pointer |
| GLIDE_PX | 4 | byteback/pointer.asm | px a frame along the ring at most: 1012 / 4 = 253 frames a circle |
| SPR_POINTER | 127 | byteback/pointer.asm | sprite of the pointer: on top of all, over the energy bar |
| SPR_EDGE / EDGES | SPR_HERO + 3 = 67 / 24 | byteback/pointer.asm | black covers 32x32 around the window on EASY: columns x 4 and 284 from y 4, row y 220 |
| RING_X / RING_Y | 160 / 128 | byteback/pointer.asm | centre of the ring = the hero's sprite centre |
| RING_L / R / T / B | 16 / 304 / BBK_HUD_Y + 8 / 240 | byteback/pointer.asm | centre of the pointer on the ring, sprite px; RING_P = 1012 along it, top from the left clockwise |
| sx, sy < 128 | | byteback/pointer.asm | goal - hero halved till both fit 7 bit: the crossing with the ring by mul and Score.div8 |
| ways | 0 right, 4 up, 8 left, 12 down | byteback/pointer.asm | way 0..15 from the centre through the pointer, tan thresholds 0.2, 0.67, 1.5, 5; pictures pointer_0..90 and MIRROR_X %1000, MIRROR_Y %100 |
| ARROW_GAP / ARROW_SWING | 4 / 6 | byteback/difficulty.asm | px between the word and an arrow / px the arrows swing, swing table 64 frames, 255 * (1 - cos) / 2 |
| SPR_ARROW | HELP_PICS = 6, 7 | byteback/difficulty.asm | sprites of the arrows, after the help pictures; left one X mirrored |
| ATTR_DIFF / ATTR_STATS | 8 * 16 / 9 * 16 | byteback/difficulty.asm | tilemap attribute: palette offset = number in colours |
| colours | 10 colours RRRGGGBB | byteback/difficulty.asm | tilemap letters: 0..7 credit line, 8 word, 9 score; #E3 is transparent |
| percent: 655 | | byteback/difficulty.asm | won and lost halved till the sum < 655: won * 100 fits 16 bit |
| byteback.sav | 34 bytes, OLD_SIZE 13 | base/save.asm | difficulty; won, lost; best time (0 = none); streak; longest streak - words; medal bits; each for 3 difficulties |
| TILES_PAGE | #16 | base/defines.asm | tiles.bin, copied to bank 5 by Tilemap.init |
| TM_PAGE / TM_ADDR | #0A / #4000 | base/tilemap.asm | bank 5, written through SLOT_2 |
| TM_MAP40 / TM_TILES / TM_BASE80 | #0000 / #0A00 / after the tiles | base/tilemap.asm | offsets in bank 5: map 32 x 40 x 2, 96 tiles x 32, base of the 80 rows so their data (STATS_ROWS x 160) lies after the tiles |
| TM_BORDER | 4 | base/tilemap.asm | tilemap rows / columns of 8 px in the border: ULA row + 4 |
| TM_ON_40 / TM_ON_80 | %10000001 / %11000001 | base/tilemap.asm | nextreg #6B: on, 40 / 80 columns, attributes, over the ULA |
| TM_COPPER_X | 39 | base/tilemap.asm | copper waits for x * 8 px on the line before: right border passed |
| tile colours | 0 / 1 / 2 | base/tilemap.asm, convert.py | transparent (#4C = 0) / outline black / letter |
| copper #62 | %11000000 | base/tilemap.asm | from the start of the list at every frame; 0 = stopped (Layers.off, Tilemap.off) |
| CREDIT_AT | | byteback/title.asm | credit line in the tilemap: row ROW_CREDIT + 4, column 4 |
| Esxdos ERR_IY / MODE_WRITE | #5C3A / #0A | base/esxdos.asm | IY for the ROM / write over the old file, create if none |
| MZ_WALL / FLOOR / START / TREASURE / SWORD / FOOD / PRISONER / CAP / CAP_EMPTY / PATH_PIC | 0 .. 9 | byteback/maze.asm | cells of BBK_MAP, order of cell_gfx; from MZ_ITEMS (3) not walked, taken by a push |
| swords / foods / prisoners | mob_count / food_count / lamp_count | byteback/maze.asm | items in the maze, set by build from Difficulty.table: a sword for every monster |
| DIFF_EASY/NORMAL/HARD_FOODS | 36 / 28 / 24 | byteback/difficulty.asm | batteries |
| DIFF_EASY/NORMAL/HARD_LAMPS | 18 / 12 / 12 | byteback/difficulty.asm | lamps |
| BBK_ENERGY_MAX / _MOVES / BBK_FOOD_ENERGY | 224 / 336 / 72 | byteback/hero.asm | full energy = bar px; moves a full bar lasts (> 224); food = 72 px = 108 moves |
| ENERGY_STEP | 224 * 256 / 336 = 170 | byteback/hero.asm | energy a move in 1/256, taken from energy_frac |
| MZ_PATH_A / MZ_PATH_B / MZ_TYPE | #20 / #40 / #0F | byteback/maze.asm | bits of a floor cell: the new and the old way of the prisoners, in turn / mask of the cell type without marks |
| BBK_PATH_LIST | #7000, #7200 | byteback/path.asm | cells (x, y) of both ways, up to 255 each; in BBK_STEPS, free after the maze is made |
| BBK_WIPE_STEP / BBK_WIPE_FAST | 1 / 8 | byteback/path.asm | frames a cell: the way is wiped from its start / cells a frame when a third way is asked: 250 cells in 32 frames, as long as the longest wave |
| PATH_IDLE / WAVE / READY / MARK / SHOW | 0..4 | byteback/path.asm | path_state |
| WAY_NONE / WAY_LAST | #FF / 4 | byteback/path.asm | BBK_DIRS in the game: not reached / + DIR: the goal is next to this node |
| BBK_PATH_TIME | 500 | byteback/path.asm | frames the way is shown, from the start of drawing |
| BBK_WAVE_NODES | 32 | byteback/path.asm | wave: nodes a frame, ~2200 T each |
| BBK_PATH_STEP | 2 | byteback/path.asm | frames a cell: the way grows from the hero |
| ATTR_PATH | PAPER_YELLOW + INK_BLUE | byteback/path.asm | attribute of the way, field and view |
| FRAME_X / FRAME_Y | 36 / 10 | byteback/sprites.asm | frame 24x24 of the carried thing: 4 sprites, the thing at + 4 |
| VIEW_W / VIEW_H / VIEW_ROWS | 31 / 23 / 4 | byteback/view.asm | view: cells 8x8 seen / rows drawn a frame while dark (6 frames) |
| ULA scroll in the view | 252, 188 | byteback/view.asm | -BBK_MARGIN: char 0, 0 at the window corner |
| 85 | * LEFT / 256 | byteback/view.asm | px of a step / 3: cell 24 -> 8 |
| MZ_ON_FLOOR | #10 | byteback/maze.asm | bit 4 of an item cell: floor under it (treasure room), else a wall |
| CELL_PATH | 3 | byteback/gfx.asm | picture of the way in cell_gfx, after wall, floor, start |
| MZ_MOB | #80 | byteback/maze.asm | bit 7 of a BBK_MAP cell: a monster stands there or comes; mask it off before comparing |
| BBK_MOBS / BBK_MOB_SPEED | 48 / 2 | byteback/mobs.asm | places for monsters, >= every DIFF_*_MOBS (sprite = number, <= 64) / px per frame |
| DIFF_EASY/NORMAL/HARD_MOBS | 32 / 40 / 48 | byteback/difficulty.asm | monsters of a game, into mob_count by build; the rest of the places off |
| DIFF_NAME / DIFF_SIZE | 6 / 8 | byteback/difficulty.asm | table: loops, nodes + 1, mobs, foods, lamps, capacitors, name word |
| DIFF_EASY/NORMAL/HARD_CAPS | 16 / 12 / 6 | byteback/difficulty.asm | capacitors, CAPS_MAX = 16 at most |
| CAP_FREEZE / CAP_WARN / CAP_CHARGE | 250 / 50 / 500 | byteback/capacitor.asm | frames: bugs stand / the last of them, they blink / from the push to the next charge |
| CAP_APART / CAP_TRIES | 28 / 64 | byteback/capacitor.asm | cells between capacitors on one axis at least / random places tried, then 2 cells less |
| flash_colours | 7 colours RRRGGGBB | byteback/capacitor.asm | fallback colour #4A a frame each, from the last one to black |
| BBK_MOB_APART | 6 | byteback/mobs.asm | cells between monsters at the start on one axis at least; 256 tries, then anywhere |
| BBK_MOB_WAIT / _BORED / _SPAN | 250 / 500 / 6 | byteback/mobs.asm | frames near the hero without getting farther than SPAN cells, then frames it does not see him; counted in steps of MOB_STEP = 12 frames |
| BBK_MOB_FREE / _SEE / _LAZY | 10 / 7 / 64 | byteback/mobs.asm | node steps from the start room at least / cells on each axis they hunt from / of 256: random move near the hero |
| MOB_REACH | 15 | byteback/mobs.asm | px on both axes: the fight starts |
| BBK_LUCK | 64 | byteback/fight.asm | of 256: win without a sword |
| BBK_FIGHT_SWORD / _HANDS / _SIT | 50 / 100 / 25 | byteback/fight.asm | frames of a fight |
| BBK_FIGHT_LOST / BBK_FIGHT_PULL | 25 / 4 | byteback/fight.asm | frames the monster alone is shown after a lost fight / px a frame it is pulled to the hero |
| FIGHT_LOST | #FF | byteback/fight.asm | fight_won: the fight is lost, the monster is shown |
| BBK_COST_SWORD / _HANDS | 8 / 16 | byteback/fight.asm | energy of a fight |
| BBK_SIT | 250 | byteback/hero.asm | idle frames till he sits; idle == BBK_SIT = sits |
| BBK_HUD_TOP / BBK_HUD_Y | 8 / 14 | byteback/sprites.asm | sprite Y: first line seen / HUD icons |
| SPR_HERO / SPR_COVER / SPR_BAR / SPR_FRAME / SPR_CARRY | 64 / 100..107 / 108..121 / 122..125 / 126 | byteback/sprites.asm | sprites, later = on top; 0..63 SPR_POOL; 65, 66 - fight (fight_attrs); cover = black 32x32 over the window top |
| #68 bit 7, #15 bit 0 | 1, 0 | byteback/byteback.asm screen_off | ULA and sprites not shown while a maze is made; new_maze turns both on after halt |
| PAT_*, *_FRAMES, PATS_FILE | | byteback/_pics.asm (written by assets/byteback/convert.py) | patterns in the order of sprites.bin and frames of each; then PAT_BAR_PART, PAT_BLACK; 64 at most |
| SPEED_* | 4..25 | byteback/anim.asm | game frames a picture frame stays |
| SPEED_BOB, bob_table | 8, -1 0 1 0 | byteback/anim.asm | items on walls sway by code: game frames a step, px down |
| SPR_POOL | 64 | byteback/anim.asm | sprites 0..63 for items and monsters in the window, given in turn every frame; at most 12 items (simulated) + 48 monsters |
| ITEMS_W / ITEMS_H | 12 / 9 | byteback/anim.asm | cells looked at for items, parts of cells too |
| BACK_FREE / DIR + 1 / BACK_FIRST | 0 / 1..4 / 5 | byteback/maze.asm | BBK_DIRS while carving: not carved, way back, first node; opposite way = DIR xor 2 |
| STEPS_NONE / STEPS_MAX | #FF / #FE | byteback/maze.asm | BBK_STEPS: not reached / steps stop growing |
| xorshift 7, 9, 8 | | byteback/maze.asm rnd | 16 bit random, period 65535, seed never 0 |
| BBK_SCR / BBK_ATTR / BBK_SCR_END | #4000 / #5800 / #5B00 | byteback/byteback.asm | ULA screen (ULA_PAGE) in slot 2; BBK_SCR_END: end of the attributes |
| BBK_PLAYING / ByteBack.result | #FF, 0, 1 | byteback/byteback.asm | game goes on / lost / won |
| BBK_SPEED | 3 | byteback/hero.asm | hero px per frame; BBK_CELL must divide by it, <= 8 (one new strip a frame) |
| BBK_MARGIN | 4 | byteback/field.asm | px cut on every side of the ULA screen by #1A and #19 (sprites: top from BBK_HUD_TOP); window 248x184 |
| BBK_CELL / BBK_WORLD / BBK_WORLD_T | 24 / 1536 / 192 | byteback/field.asm | cell px, maze px (#600: only the high byte wraps), maze chars (divides by 32 and by 24) |
| BBK_MID_X / BBK_MID_Y | 112 / 80 | byteback/field.asm | hero's cell in the window, px; multiples of 8 |
| STRIP_NONE / _COL / _ROW | 0 / 1 / 2 | byteback/field.asm | strip to draw right after the next halt |
| CELL_SIZE | 81 | byteback/gfx.asm | cell picture: 9 chars * 8 bytes + 9 attributes |
| MOB_HUNT_BIT | 1 | byteback/mobs.asm | bit of MOB_ON: the monster hunts the hero, sprite PAT_MOB_HUNT; bit 0 - alive |
| FX_STATE / fx2_state | 16 | byteback/fx.asm | voice state fx_on .. fx_part_end; voice 2 kept in fx2_state, fx_swap exchanges them |
| voice 2 mix | a + b - #80 | byteback/fx.asm | voice 2 (fx_buf) added to voice 1; FX_LEVEL 48: 32..224, no overflow |
| LOW_ENERGY / LOW_BLINK | 67 / 16 | byteback/score.asm | energy below it (30% of 224): the bar blinks, frames shown / hidden (attr4 = 1: Y + 256, energy_show writes attr3 only); FX_TICK when shown |
| LOG_PAGE / LOG_ADDR / LOG_SIZE | #17 / #6000 / #2000 | byteback/route.asm | log of the game in slot 3 for a moment: a byte an entry |
| log entry | 0..3 DIR_*, 4 LOG_IRON, 5 LOG_HANDS, 6..25 LOG_TAKE.. | byteback/route.asm | a step, a fight won with the iron / bare-handed, took a thing: LOG_TAKE + kind * 4 + DIR_* from the hero; kind 0..4 iron, battery, lamp, byte, capacitor (FX_TAKE..) |
| ROUTE_L2_PAGE | #18 (bank #0C) | base/defines.asm | layer 2 of the map, pages #18-#1D, written through slot 2 |
| CELL_PX / MAP_X | 3 / 4 | byteback/route.asm | map: px a cell, left edge; 64 * 3 = 192 lines |
| TEXT_X / TEXT_Y / TEXT_STEP / FIRE_Y | 204 / 8 / 14 / 176 | byteback/route.asm | legend on the right, layer 2 px |
| ROUTE_SHIFT / FAST | 7 / 255 | byteback/route.asm | entries a frame by itself: len / 2^7 + 1; after FIRE |
| HOLD_SLOW / HOLD_FAST / HOLD_STEPS | 25 / 100 / 4 | byteback/route.asm | LEFT / RIGHT held: a step every 2nd frame, then every frame, then 4 a frame |
| WALKED | BBK_STEPS = #7000 | byteback/route.asm | 1 - the route is on the cell, 64 * 64, in the maze page: free after the game |
| LOG_FIRST_BIT | 7 | byteback/route.asm | bit of a step or a thing in the log, set by the map: the first time in its cell, going back wipes it there |
| HEAD_SPR / HEAD_OFS | 0 / 29 | byteback/route.asm | sprite of the hero's dot (PAT_HERO_DOT, 8x8 at the top left of its pattern) / map px -> sprite px |
| KEYS_Y | 160 | byteback/route.asm | line of "<WALK>" in the legend |
| C_* | #49 #1C #F4 #1F #FC #E7 #93 #9C #FF #E0 #FF | byteback/route.asm | wall, start, byte, path, fight iron, fight hands, took iron (C_T_IRON), battery (C_T_FOOD), lamp (C_T_LAMP), lost, text; RRRGGGBB, not #E3 |
| port #123B | %10 / 0 | byteback/route.asm | layer 2 shown / hidden by the old port, besides nextreg #69 bit 7 |
