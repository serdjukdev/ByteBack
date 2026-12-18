; Заставка BYTE BACK: загрузка с ленты (бордюр, треск, экран .scr), тексты после игры.
; SLOT_3 = BBK_GFX_PAGE: BBK_TITLE - the picture, BBK_FONT - font,
; ASCII only: the game speaks English. After the loading music plays
; (music.asm in SLOT_7), the tilemap shows the difficulty, the score and the
; line at the bottom; sprites - only the arrows (difficulty.asm). Waits too
; long - the help (help.asm), then the title again.

BBK_TITLE		equ	#6000		; data/byteback/title.scr
BBK_FONT		equ	BBK_TITLE + 6912	; chars 32..127
BBK_FONT_LEN		equ	96 * 8
BBK_HELP		equ	BBK_FONT + BBK_FONT_LEN	; help_text.asm

BBK_CREDITS		equ	BBK_TITLE + (credit_texts - gfx_start)	; help_text.asm

BBK_PILOT		equ	75		; красно-голубые полосы: 75 = около 1.5 секунды, 1..255
BBK_TAPE_BITS		equ	1		; полос на байт экрана: 1 = рисуется около 5 секунд, 2 = 10, ... 8 = как в жизни

TAPE_PILOT		equ	667		; pulses of the ROM loader at 28 MHz, 26 T each
TAPE_0			equ	263
TAPE_1			equ	526
TAPE_FLIP		equ	%00010111	; the other colour of the pair and the speaker
TAPE_RED		equ	2		; with cyan
TAPE_BLUE		equ	1		; with yellow

FLASH_BIT		equ	128		; attribute: flash

ROW_PRESS		equ	7		; text rows
ROW_OVER		equ	9
ROW_OVER_2		equ	12
ROW_OVER_PRESS		equ	20
ROW_CREDIT		equ	23		; title and help
BBK_CREDIT_TIME		equ	125		; сколько кадров виден один текст нижней строки (50 = 1 секунда), 1..255
CREDIT_AT		equ	Tilemap.TM_ADDR + Tilemap.TM_MAP40 + ((ROW_CREDIT + Tilemap.TM_BORDER) * 40 + Tilemap.TM_BORDER) * 2

; First time loads like a tape, FIRE skips to the whole picture; then waits for FIRE.
; IN, OUT: interrupts off. Kills all but IX, IY
title:
	call	help_init
	call	text_screen
	call	Input.scan		; FIRE held since the last game is not a press
	call	Input.scan
	ld	a,(tape_done)
	or	a
	jr	nz,.whole		; loads only once, at the start
	ld	a,TAPE_RED
	ld	(tape_out),a
	ld	b,BBK_PILOT
.pilot:
	push	bc
	ld	b,32
.wave:
	ld	de,TAPE_PILOT
	call	tape_pulse
	djnz	.wave
	call	fire_pressed
	pop	bc
	jr	nz,.whole
	djnz	.pilot
	ld	a,TAPE_BLUE
	ld	(tape_out),a
	ld	hl,BBK_TITLE
	ld	de,BBK_SCR
	ld	bc,6912
.byte:
	push	bc
	push	de
	ld	a,(hl)
	ld	(de),a
	ld	c,a
	ld	b,BBK_TAPE_BITS
.bit:
	ld	de,TAPE_0
	rlc	c
	jr	nc,.length
	ld	de,TAPE_1
.length:
	push	de
	call	tape_pulse
	pop	de
	call	tape_pulse
	djnz	.bit
	ld	a,l
	and	31			; keys once in 32 bytes
	jr	z,.keys
	xor	a			; Z: not pressed
	jr	.pressed
.keys:
	push	hl
	call	fire_pressed
	pop	hl
.pressed:
	pop	de
	pop	bc
	jr	nz,.whole
	inc	hl
	inc	de
	dec	bc
	ld	a,b
	or	c
	jr	nz,.byte
.whole:
	ld	a,1
	ld	(tape_done),a
	xor	a
	out	(#FE),a			; border off
	nextreg	SLOT_7,BBK_MUS_PAGE
	call	mus_start
	call	Tilemap.on
	ei
.again:
	call	music_tick		; a new frame: all of this fits into what is left of it
	nextreg	LAYER_ORDER,LAYERS_GAME & %11111110	; sprites of the help off; Difficulty.arrows turns them on
	ld	hl,BBK_TITLE
	ld	de,BBK_SCR
	ld	bc,6912
	ldir
	ld	hl,txt_press
	ld	bc,ROW_PRESS * 256 + INK_WHITE + BRIGHT + FLASH_BIT
	call	print
	call	Difficulty.show
	ld	hl,BBK_TITLE_TIME
	call	wait_time
	jr	nz,.play
	call	help
	jr	.again
.play:
	di
	call	Sound.stop		; DMA off: the music page leaves SLOT_7
	call	Difficulty.hide
	call	Tilemap.off
	call	Save.write		; the difficulty
	nextreg	SLOT_7,BBK_PIC_PAGE + 1	; fx.asm, till the end of the game
	ret

; The game is over: what happened, waits for FIRE. OUT: interrupts on.
; Kills all but IY
over_show:
	call	text_screen
	ld	hl,txt_won
	ld	a,(result)
	or	a
	jr	nz,.text
	ld	hl,txt_starved
	ld	a,(starved)
	or	a
	jr	nz,.text
	ld	hl,txt_killed
.text:
	ld	bc,ROW_OVER * 256 + INK_YELLOW + BRIGHT
	call	print
	ld	bc,ROW_OVER_2 * 256 + INK_CYAN + BRIGHT
	call	print			; the second line lies after the first
	call	Score.over_text
	ld	hl,txt_press
	ld	bc,ROW_OVER_PRESS * 256 + INK_WHITE + BRIGHT + FLASH_BIT
	call	print
; falls into wait_fire

; Till FIRE is pressed and released; sounds go on. OUT: interrupts on. Kills all but IY
wait_fire:
	ei
.frame:
	halt
	call	Sound.frame
	call	fx_mix
	call	fire_pressed
	jr	z,.frame
.release:				; or the view opens at once
	halt
	call	Sound.frame
	call	fx_mix
	call	Input.scan
	ld	a,(Input.state)
	and	Input.ACT_FIRE
	jr	nz,.release
	ret

; OUT: NZ - FIRE was pressed just now. Kills A, BC, HL
fire_pressed:
	call	Input.scan
	ld	a,(Input.pressed)
	and	Input.ACT_FIRE
	ret

; Border and speaker flip, then a pause. DE - its length, 26 T each.
; Kills A, DE
tape_pulse:
	ld	a,(tape_out)
	xor	TAPE_FLIP
	ld	(tape_out),a
	out	(#FE),a
.wait:
	dec	de
	ld	a,d
	or	e
	jr	nz,.wait
	ret

; Once a frame: the line at the bottom on the tilemap, the next text in turn,
; colours run along it (palette offsets 0..7, Difficulty.colours). Kills A, BC, DE, HL
credit_show:
	ld	hl,credit_left
	dec	(hl)
	jr	nz,.same
	ld	(hl),BBK_CREDIT_TIME
	inc	hl			; credit_no
	inc	(hl)
	ld	a,(hl)
	cp	CREDITS
	jr	c,.same
	ld	(hl),0
.same:
	ld	hl,credit_wave
	inc	(hl)
	ld	c,(hl)
	srl	c			; a column in 2 frames
	ld	a,(credit_no)
	ld	e,a
	ld	d,33
	mul	d,e
	ld	hl,BBK_CREDITS
	add	hl,de
	ld	de,CREDIT_AT
	ld	b,32
	nextreg	SLOT_2,Tilemap.TM_PAGE
.char:
	ld	a,(hl)
	inc	hl
	sub	32
	ld	(de),a			; tile
	inc	de
	ld	a,c
	srl	a			; 2 columns of a colour
	and	7
	swapnib
	ld	(de),a			; palette offset
	inc	de
	inc	c
	djnz	.char
	nextreg	SLOT_2,ULA_PAGE
	ret

; Black ULA screen with white ink, no scroll, whole, no sprites; picture and
; font in SLOT_3. Kills A, BC, DE, HL
text_screen:
	call	screen_off
	nextreg	SLOT_3,BBK_GFX_PAGE
	nextreg	#26,0
	nextreg	#27,0
	nextreg	#1C,%00000100		; ULA clip index reset
	nextreg	#1A,0
	nextreg	#1A,255
	nextreg	#1A,0
	nextreg	#1A,191
	ld	hl,BBK_SCR
	ld	de,BBK_SCR + 1
	ld	bc,BBK_ATTR - BBK_SCR - 1
	ld	(hl),0
	ldir
	ld	hl,BBK_ATTR
	ld	de,BBK_ATTR + 1
	ld	bc,BBK_SCR_END - BBK_ATTR - 1
	ld	(hl),INK_WHITE
	ldir
	nextreg	#68,0			; ULA on
	ret

; HL - text, 0 at the end, B - row 0..23, C - attribute: in the middle of the
; row. OUT: HL - after the text. Kills A, BC, DE
print:
	push	hl
	ld	d,0
.length:
	ld	a,(hl)
	inc	hl
	or	a
	jr	z,.place
	inc	d
	jr	.length
.place:
	pop	hl
	ld	a,32
	sub	d
	srl	a
	ld	e,a			; column
; The same, E - column 0..31
print_at:
	ld	a,b
	and	7
	rrca
	rrca
	rrca
	or	e
	ld	e,a
	ld	a,b
	and	#18
	or	high BBK_SCR
	ld	d,a			; DE = its place on the screen
.char:
	ld	a,(hl)
	inc	hl
	or	a
	ret	z
	push	hl
	push	de
	sub	32
	ld	l,a
	ld	h,0
	add	hl,hl
	add	hl,hl
	add	hl,hl
	add	hl,BBK_FONT
	ld	b,8
.line:
	ld	a,(hl)
	ld	(de),a
	inc	hl
	inc	d
	djnz	.line
	pop	de
	push	de
	ld	a,d
	rrca
	rrca
	rrca
	and	3
	or	high BBK_ATTR
	ld	d,a
	ld	a,c
	ld	(de),a
	pop	de
	inc	e
	pop	hl
	jr	.char

txt_press:	db	"PRESS FIRE",0
txt_won:	db	"THE BYTE IS BACK",0
		db	"PROGRAM LOADED",0
txt_killed:	db	"A BUG GOT YOU",0
		db	"PROGRAM CRASHED",0
txt_starved:	db	"BATTERY IS DEAD",0
		db	"POWER OFF",0

credit_left:	db	BBK_CREDIT_TIME	; } frames to the next text
credit_no:	db	0		; } in this order
credit_wave:	db	0

tape_out:	db	0		; last byte sent to port #FE
tape_done:	db	0		; 1: loaded once, the title comes at once; never reset
starved:	db	0		; 1 = lost because the energy is over
