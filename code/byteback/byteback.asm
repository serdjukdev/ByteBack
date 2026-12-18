; BYTE BACK: заставка, игра, кадр; раскладка игры по страницам. План - docs/plan.md.
; After Maziacs (1983, Don Priestley). Code runs in SLOT_6 (BBK_PAGE), called
; again and again by launcher.asm: nothing is loaded anew, so all that changes
; in a game must be set at its start (new_maze).
; SLOT_2 = ULA screen (ULA_PAGE at #4000). SLOT_7 = title music (music.asm),
; then sounds (fx.asm).
; SLOT_3 = maze (BBK_MAP_PAGE); title and texts - BBK_GFX_PAGE.
; Order: title (tape loading), maze, game, text of the result; from there the
; map of the route, the same maze again or the title.

BBK_SCR			equ	#4000		; ULA screen in SLOT_2: pixels
BBK_ATTR		equ	#5800		; its attributes
BBK_SCR_END		equ	#5B00		; end of the attributes
FX_OFFSET		equ	#3800		; fx.asm in BBK_PIC_PAGE, pictures lie before it
BBK_PLAYING		equ	#FF		; ByteBack.result: the game goes on

	module	ByteBack

	mmu	6,BBK_PAGE
	org	#C000

; The whole game, own frame loop. Layers off, sound stopped, SLOT_6 = BBK_PAGE before.
; OUT: A - 1 won, 0 lost; interrupts off
run:
	nextreg	#4A,0			; fallback colour (paper 0 is transparent): black
	nextreg	SLOT_2,ULA_PAGE
	call	title
	call	LevelCode.choose	; the seed: typed or random
.play:
	call	screen_off
	nextreg	SLOT_3,BBK_MAP_PAGE
	ld	a,BBK_PLAYING
	ld	(result),a
	call	field_clip
	call	sprites_init
	call	new_maze		; interrupts on
.loop:
	halt
	call	frame
	call	Score.frame		; time, the pointer of EASY
	ld	a,(result)
	cp	BBK_PLAYING
	jr	z,.loop
	ld	a,(result)		; what is heard with the text
	or	a
	ld	a,FX_WIN
	jr	nz,.sound
	ld	a,(starved)
	or	a
	ld	a,FX_STARVED
	jr	z,.over			; a fight: heard already
.sound:
	call	fx_play
.over:
	ld	a,(result)
	call	Score.finish		; the score, before over_show shows NEW BEST
	di
	call	Sound.stop		; the file is written with the ROM in slots 0-1
	call	Save.write		; before the result is seen: switched off there, nothing is lost
	ei
.result:
	call	over_show
	cp	LevelCode.BTN_MAP
	jr	z,.map
	cp	LevelCode.BTN_MENU
	jr	z,.menu
	di				; REPLAY: the same seed, no title
	call	Sound.stop
	call	Layers.off
	call	LevelCode.again
	jp	.play
.map:
	call	Route.show		; the map of the route
	jr	.result
.menu:
	di				; the launcher stops the sound
	ld	a,(result)
	ret

; New maze, hero in its start room. Black while it is made, then all at once.
; OUT: interrupts on. Kills all but IY
new_maze:
	call	screen_off
	xor	a
	ld	(view_on),a
	ld	(dark_left),a
	ld	(starved),a
	ld	(fx_on),a		; the last sound of the game before
	ld	a,SPR_OFF
	ld	(fight_attrs + 3),a	; } a lost fight leaves them on
	ld	(fight_attrs + 5 + 3),a	; }
	call	path_reset
	call	Score.reset
	call	build
	call	mobs_place
	call	hero_start
	call	field_show
	call	field_sprites
	ei
	halt
	call	spr_flush
	nextreg	LAYER_ORDER,LAYERS_GAME
	nextreg	#68,0			; ULA on
	ret

; ULA and sprites not shown (layer 2 and tilemap are off): black
screen_off:
	nextreg	LAYER_ORDER,LAYERS_GAME & %11111110
	nextreg	#68,%10000000
	ret

; Once a frame, after halt. Game over: result = 0 / 1
frame:
	call	Sound.frame
	call	spr_flush		; } sprites and scroll of the last frame,
	call	screen_apply		; } before the beam
	call	fx_mix
	call	Input.scan
	ld	a,(dark_left)
	or	a
	jp	nz,view_paint
	ld	a,(view_on)
	or	a
	jp	nz,view_frame
	ld	a,(fight_left)
	or	a
	jp	nz,fight_frame
	ld	a,(Input.state)
	and	Input.ACT_FIRE
	jr	z,.play
	ld	a,(walk_left)
	or	a
	jp	z,view_open		; held while walking: at the end of the step
.play:
	call	hero_frame
	call	path_frame
	call	anims_frame
	jp	field_sprites		; after the window has moved

	include	"maze.asm"		; generator
	include	"field.asm"		; window, scroll, drawing
	include	"hero.asm"
	include	"_pics.asm"		; numbers of the pictures, written by convert.py
	include	"sprites.asm"
	include	"anim.asm"		; frames, sprites by turn
	include	"mobs.asm"
	include	"fight.asm"
	include	"path.asm"		; prisoners: the way
	include	"view.asm"
	include	"gfx.asm"
	include	"title.asm"		; tape loading, texts after the game
	include	"help.asm"		; what is what, shown in turn with the title

result:		db	0		; BBK_PLAYING, 0 lost, 1 won

	ASSERT	$ <= #E000		; 8K: one page BBK_PAGE
	display	"game code end: ",/A,$

	mmu	3,BBK_GFX_PAGE
	org	#6000
gfx_start:
	incbin	"../../data/byteback/title.scr"
	ASSERT	$ - gfx_start == BBK_FONT - BBK_TITLE
	incbin	"../../data/font/f_part_1.SpecCHR"
	ASSERT	$ - gfx_start == BBK_HELP - BBK_TITLE
	include	"help_text.asm"
	ASSERT	$ - gfx_start <= #2000	; one page BBK_GFX_PAGE

	mmu	6 7,BBK_PIC_PAGE
	org	#C000
pic_start:
	incbin	"../../data/byteback/sprites.bin"
	ASSERT	$ - pic_start == PATS_FILE * 256 && PATS_FILE * 256 <= FX_OFFSET

	org	#C000 + FX_OFFSET	; second page of the two, in SLOT_7
	include	"fx.asm"
	ASSERT	$ <= #FFFF		; 2K

	mmu	7,BBK_MUS_PAGE
	org	#E000
	include	"music.asm"		; title music

	endmodule
