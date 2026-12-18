; Экран описания BYTE BACK: сам сменяет заставку, по FIRE или по времени - назад.
; Text: help_text.asm in BBK_GFX_PAGE (SLOT_3), after the font. Pictures:
; sprites 0..HELP_PICS - 1, animated as in the game.

BBK_TITLE_TIME		equ	500		; сколько кадров ждёт заставка до описания (50 = 1 секунда)
BBK_HELP_TIME		equ	500		; сколько кадров видно описание

HELP_X			equ	32 + 8		; sprite x of the pictures
HELP_Y			equ	32 + 1 * 8	; sprite y of the first one: text row 1
HELP_STEP		equ	3 * 8		; to the next one: 3 text rows

; Once before the title: patterns, the pictures on their places. Nothing of it
; is seen, the sprites are off. Kills A, BC, DE, HL, IX
help_init:
	call	screen_off
	call	field_clip		; for the sprites; text_screen opens the ULA again
	call	sprites_init
	xor	a			; all: monsters of the last game too; the game sets them again
.hide:
	nextreg	#34,a
	nextreg	#38,SPR_OFF
	inc	a
	cp	128
	jr	nz,.hide
	ld	a,HELP_PICS
	ld	c,HELP_Y + (HELP_PICS - 1) * HELP_STEP
	ld	de,HELP_X
	ld	b,PAT_HERO		; help_anim puts the right one
	ld	l,0
.pic:
	dec	a
	call	put_sprite
	push	af
	ld	a,c
	sub	HELP_STEP
	ld	c,a
	pop	af
	or	a
	jr	nz,.pic
	ret

; Till FIRE or the time is over. The screen is made in 3 frames, the music
; goes on. OUT: NZ - FIRE, Z - time. Kills all but IY
help:
	call	Difficulty.hide
	call	music_tick
	call	text_screen		; 1: black
	call	music_tick
	ld	hl,BBK_HELP		; 2: texts
.line:
	ld	b,(hl)			; row
	inc	b
	jr	z,.shown		; HELP_END
	dec	b
	inc	hl
	ld	e,(hl)			; column
	inc	hl
	ld	c,(hl)			; attribute
	inc	hl
	call	print_at
	jr	.line
.shown:
	call	credit_show
	call	music_tick
	nextreg	LAYER_ORDER,LAYERS_GAME	; 3: sprites
	ld	hl,BBK_HELP_TIME
; falls into wait_time

; HL - frames. OUT: NZ - play (help: FIRE), the button is released, Z - time is over.
; Interrupts on. Kills all but IY
wait_time:
	ld	(wait_left),hl
.frame:
	call	music_tick
	call	credit_show
	call	Input.scan
	call	LevelCode.frame		; the menu of the title; help - FIRE only
	or	a			; MENU_NONE
	jr	z,.count
	dec	a
	jr	nz,.release		; MENU_PLAY
	ld	hl,BBK_TITLE_TIME
	ld	(wait_left),hl
.count:
	ld	hl,(wait_left)
	dec	hl
	ld	(wait_left),hl
	ld	a,h
	or	l
	jr	nz,.frame
	ret
.release:				; or the next screen takes it too
	call	music_tick
	call	credit_show
	call	Input.scan
	ld	a,(Input.state)
	and	Input.ACT_FIRE
	jr	nz,.release
	or	1			; NZ
	ret

; Next frame: music, pictures of the help, arrows of the title. After it
; about 40% of the frame is free. Kills all but IY
music_tick:
	halt
	call	mus_frame
	call	help_anim
	call	Difficulty.arrows
	jp	mus_mix

; Next frames of the pictures; on the title they are hidden.
; Kills A, BC, DE, HL, IX
help_anim:
	call	anims_frame
	ld	c,SPR_ON
	ld	a,(Difficulty.shown)
	or	a
	jr	z,.seen
	ld	c,SPR_OFF
.seen:
	ld	hl,help_pics
	ld	b,0
.pic:
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	a,b
	nextreg	#34,a
	ld	a,(de)
	or	c
	nextreg	#38,a
	inc	b
	ld	a,b
	cp	HELP_PICS
	jr	nz,.pic
	ret

; In the order of the texts. anim_items: treasure, sword, food, prisoner, capacitor
help_pics:
	dw	anim_hero + ANIM_PAT
	dw	anim_items + ANIM_PAT
	dw	anim_mob + ANIM_PAT
	dw	anim_items + ANIM_SIZE + ANIM_PAT
	dw	anim_items + ANIM_SIZE * 2 + ANIM_PAT
	dw	anim_items + ANIM_SIZE * 3 + ANIM_PAT
	dw	anim_items + ANIM_SIZE * 4 + ANIM_PAT
HELP_PICS		equ	($ - help_pics) / 2

wait_left:	dw	0
