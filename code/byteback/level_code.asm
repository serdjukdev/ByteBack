; Код лабиринта (буква сложности и номер): меню заставки, ввод кода, кнопки после игры.
; The same seed and difficulty build the same maze, things and places of the
; bugs. Lies with the launcher code: the game page is full. Title rows are on
; the tilemap, the screen of the end - in the ULA.

	module	LevelCode

ROW_CODE		equ	11		; заставка, ряд ULA: строка кода, 40 знаков в ряду
ROW_BUTTONS		equ	13		; PLAY и BACK во время ввода
ROW_OVER_CODE		equ	20		; экран конца игры, ряд ULA: код
ROW_OVER_BUTTONS	equ	22		; REPLAY, MAP, MENU
ATTR_CODE		equ	Difficulty.ATTR_STATS	; палитра строки кода
BLINK			equ	16		; кадров выбранный знак виден, столько же нет: 2, 4, 8, 16, 32, 64
BTN_ON			equ	INK_YELLOW + BRIGHT + 128	; выбранная кнопка мигает
BTN_OFF			equ	INK_WHITE
OVER_ATTR		equ	INK_GREEN + BRIGHT
	ASSERT	ROW_CODE >= Difficulty.ROW_DIFF + 2 && ROW_BUTTONS > ROW_CODE
	ASSERT	ROW_BUTTONS < Difficulty.ROW_STATS	; rows below are of 80 columns
	ASSERT	(BLINK & (BLINK - 1)) == 0 && BLINK >= 2 && BLINK <= 64

; frame: what to do on the title
MENU_NONE		equ	0
MENU_TIME		equ	1		; a key: the time to the help anew
MENU_PLAY		equ	2

CODE_LEN		equ	6		; letter, 5 digits
CUR_PLAY		equ	CODE_LEN	; cursor: 0..5 - chars of the code, then the buttons
CUR_BACK		equ	CODE_LEN + 1
CURS			equ	CODE_LEN + 2

BTN_REPLAY		equ	0		; over: the buttons in the order on the screen
BTN_MAP			equ	1
BTN_MENU		equ	2
BTNS			equ	3

; Title and help, once a frame after Input.scan. OUT: A - MENU_*. Kills all but IX, IY
frame:
	ld	a,(Difficulty.shown)
	or	a
	jr	nz,.title
	ld	a,(Input.pressed)	; the help: FIRE only
	and	Input.ACT_FIRE
	ret	z			; A = MENU_NONE
	ld	a,MENU_PLAY
	ret
.title:
	ld	a,(edit)
	or	a
	jr	nz,edit_frame
	ld	a,(Input.pressed)
	ld	c,a
	and	Input.ACT_FIRE
	jr	nz,.fire
	ld	a,c
	and	Input.ACT_UP | Input.ACT_DOWN
	jr	z,.sides
	ld	a,(row)			; two rows: the other one
	xor	1
	ld	(row),a
	call	Difficulty.arrows_place
	ld	a,MENU_TIME
	ret
.sides:
	ld	a,(row)
	or	a
	jr	nz,.none
	call	Difficulty.keys
	ld	a,MENU_TIME
	ret	nz
.none:
	xor	a
	ret
.fire:
	ld	a,(row)
	or	a
	jr	nz,.enter
	ld	(typed_on),a		; 0: a random maze
	ld	a,MENU_PLAY
	ret
.enter:
	ld	a,1
	ld	(edit),a
	xor	a
	ld	(cursor),a
; falls into redraw

; Both rows, the chosen one is seen first. OUT: A = MENU_TIME
redraw:
	xor	a
	ld	(blink),a
	call	draw
	ld	a,MENU_TIME
	ret

; The code is typed: the help does not come. OUT: A - MENU_*
edit_frame:
	ld	hl,blink
	inc	(hl)
	ld	a,(hl)
	and	BLINK - 1
	call	z,draw
	ld	a,(Input.pressed)
	ld	c,a
	and	Input.ACT_FIRE
	jr	nz,.fire
	bit	0,c			; ACT_LEFT
	jr	nz,.left
	bit	1,c			; ACT_RIGHT
	jr	nz,.right
	ld	a,c
	and	Input.ACT_UP | Input.ACT_DOWN
	jr	nz,.change
	ld	a,MENU_TIME
	ret

.fire:
	ld	a,(cursor)
	cp	CUR_PLAY
	jr	c,.right		; a char: the next one
	jr	z,.play
	xor	a			; BACK
	ld	(edit),a
	jr	redraw
.play:
	ld	a,1
	ld	(typed_on),a
	call	redraw
	ld	a,MENU_PLAY
	ret

.left:
	ld	a,(cursor)		; in a ring
	or	a
	jr	nz,.dec
	ld	a,CURS
.dec:
	dec	a
	jr	.moved
.right:
	ld	a,(cursor)
	inc	a
	cp	CURS
	jr	c,.moved
	xor	a
.moved:
	ld	(cursor),a
	cp	CUR_PLAY
	jp	c,redraw
	call	typed			; on the buttons: the number is set right
	ld	de,row_digits
	call	digits
	jp	redraw

.change:
	ld	b,a			; ACT_UP or ACT_DOWN
	ld	a,(cursor)
	cp	CUR_PLAY
	jp	nc,redraw
	or	a
	jr	z,.letter
	ld	hl,row_letter
	add	hl,a
	ld	a,(hl)
	bit	2,b			; ACT_UP
	jr	z,.minus
	inc	a
	cp	'9' + 1
	jr	c,.digit
	ld	a,'0'
	jr	.digit
.minus:
	dec	a
	cp	'0'
	jr	nc,.digit
	ld	a,'9'
.digit:
	ld	(hl),a
	jp	redraw
.letter:
	ld	hl,Save.difficulty
	ld	a,(hl)
	bit	2,b
	jr	z,.easier
	inc	a
	cp	Difficulty.DIFFS
	jr	c,.set
	xor	a
	jr	.set
.easier:
	or	a
	jr	nz,.down
	ld	a,Difficulty.DIFFS
.down:
	dec	a
.set:
	ld	(hl),a
	xor	a
	ld	(blink),a
	call	Difficulty.show		; the word, the score; calls draw
	ld	a,MENU_TIME
	ret

; The row of the code and, while it is typed, the buttons; the chosen one is
; hidden half of the time. Kills A, BC, DE, HL
draw:
	call	letter
	ld	(row_letter),a
	ld	hl,Difficulty.none
	ld	a,(edit)
	or	a
	jr	z,.buttons		; wiped
	ld	hl,txt_buttons
	ld	a,(blink)
	and	BLINK
	jr	z,.buttons
	ld	a,(cursor)
	cp	CUR_PLAY
	jr	c,.char
	ld	hl,txt_no_play
	jr	z,.buttons
	ld	hl,txt_no_back
.buttons:
	ld	b,ROW_BUTTONS + Tilemap.TM_BORDER
	ld	c,Difficulty.ATTR_DIFF
	call	Tilemap.print40
.code:
	ld	hl,row_text
	ld	b,ROW_CODE + Tilemap.TM_BORDER
	ld	c,ATTR_CODE
	jp	Tilemap.print40
.char:
	ld	hl,row_letter
	add	hl,a
	ld	a,(hl)
	push	hl
	push	af
	ld	(hl),' '
	ld	hl,txt_buttons
	call	.buttons
	pop	af
	pop	hl
	ld	(hl),a
	ret

; Help, the game: no rows. Kills A, BC, DE, HL
hide:
	ld	hl,Difficulty.none
	ld	b,ROW_CODE + Tilemap.TM_BORDER
	ld	c,0
	call	Tilemap.print40
	ld	hl,Difficulty.none
	ld	b,ROW_BUTTONS + Tilemap.TM_BORDER
	ld	c,0
	jp	Tilemap.print40

; After the title: the seed of the game, typed or random; the menu as at the
; start for the next time. Slot 6 = BBK_PAGE. Kills A, BC, DE, HL
choose:
	xor	a
	ld	(edit),a
	ld	(row),a
	ld	(button),a		; BTN_REPLAY
	ld	a,(typed_on)
	or	a
	jr	nz,.typed
	call	ByteBack.rnd_init
	ld	hl,(ByteBack.seed)
	ld	(level),hl
	ret
.typed:
	call	typed
	ld	(level),hl
; The same maze again. Kills A, HL
again:
	xor	a
	ld	(button),a		; BTN_REPLAY
	ld	hl,(level)
	ld	(ByteBack.seed),hl
	ret

; OUT: A - letter of the difficulty. Kills HL
letter:
	ld	a,(Save.difficulty)
	ld	hl,letters
	add	hl,a
	ld	a,(hl)
	ret

; OUT: HL - the number typed, 1..65535: more - 65535, 0 - 1. Kills A, BC, DE
typed:
	ld	hl,0
	ld	bc,row_digits
.digit:
	ld	d,h
	ld	e,l
	add	hl,hl
	add	hl,hl
	add	hl,de
	add	hl,hl			; * 10
	jr	c,.max
	ld	a,(bc)
	inc	bc
	sub	'0'
	ld	e,a
	ld	d,0
	add	hl,de
	jr	c,.max
	ld	a,(bc)
	or	a
	jr	nz,.digit
	ld	a,h
	or	l
	ret	nz
	inc	l
	ret
.max:
	ld	hl,65535
	ret

; HL - number, DE - where: 5 digits. OUT: DE - after them. Kills A, BC, HL
digits:
	ld	bc,-10000
	call	.digit
	ld	bc,-1000
	call	.digit
	ld	bc,-100
	call	.digit
	ld	bc,-10
	call	.digit
	ld	a,l
	add	a,'0'
	jr	.put
.digit:
	ld	a,'0' - 1
.sub:
	inc	a
	add	hl,bc
	jr	c,.sub
	sbc	hl,bc			; CF = 0 here: back
.put:
	ld	(de),a
	inc	de
	ret

; Screen of the end: the code of this maze and the buttons, the chosen one
; stays after the map; till FIRE is
; pressed and released; sounds go on. Slot 3 = BBK_GFX_PAGE (the font).
; OUT: A - BTN_*, interrupts on. Kills all but IY
over:
	ld	de,Difficulty.buf
	ld	hl,txt_code
	call	Difficulty.copy
	call	letter
	ld	(de),a
	inc	de
	ld	hl,(level)
	call	digits
	xor	a
	ld	(de),a
	ld	hl,Difficulty.buf
	ld	bc,ROW_OVER_CODE * 256 + OVER_ATTR
	call	ByteBack.print
	call	buttons
	ei
.frame:
	call	.tick
	ld	a,(Input.pressed)
	ld	c,a
	and	Input.ACT_FIRE
	jr	nz,.release
	ld	a,(button)
	bit	0,c			; ACT_LEFT
	jr	nz,.left
	bit	1,c			; ACT_RIGHT
	jr	z,.frame
	inc	a
	cp	BTNS
	jr	c,.set
	xor	a
	jr	.set
.left:
	or	a
	jr	nz,.dec
	ld	a,BTNS
.dec:
	dec	a
.set:
	ld	(button),a
	call	buttons
	jr	.frame
.release:				; or the next screen takes it too
	call	.tick
	ld	a,(Input.state)
	and	Input.ACT_FIRE
	jr	nz,.release
	ld	a,(button)
	ret
.tick:
	halt
	call	Sound.frame
	call	ByteBack.fx_mix
	call	Medals.frame
	jp	Input.scan
	ASSERT	Input.ACT_LEFT == 1 && Input.ACT_RIGHT == 2 && Input.ACT_UP == 4	; bit n,r

; REPLAY, MAP, MENU; (button) - the chosen one. Kills A, BC, DE, HL
buttons:
	ld	hl,txt_over
	ld	d,0			; D - BTN_*
.next:
	ld	e,(hl)			; column
	inc	hl
	ld	a,(button)
	cp	d
	ld	c,BTN_ON
	jr	z,.print
	ld	c,BTN_OFF
.print:
	ld	b,ROW_OVER_BUTTONS
	push	de
	call	ByteBack.print_at	; OUT: HL - after the text
	pop	de
	inc	d
	ld	a,d
	cp	BTNS
	jr	nz,.next
	ret

letters:	db	"ENH"		; easy, normal, hard
	ASSERT	$ - letters == Difficulty.DIFFS
txt_code:	db	"LEVEL CODE ",0
row_text:	db	"LEVEL CODE "
row_letter:	db	"E"
row_digits:	db	"00001",0	; the number typed last
ROW_LEN			equ	$ - row_text - 1	; chars of the row: the arrows stand by it
txt_buttons:	db	"PLAY     BACK",0
txt_no_play:	db	"         BACK",0
txt_no_back:	db	"PLAY         ",0
; column 0..31, text
txt_over:	db	5,"REPLAY",0
		db	15,"MAP",0
		db	22,"MENU",0

row:		db	0		; title: 0 - the difficulty, 1 - the code
edit:		db	0		; 1 - the code is being typed
cursor:		db	0		; 0..CURS - 1
blink:		db	0		; frames, bit BLINK: the chosen one is hidden
typed_on:	db	0		; 1 - play the typed code, 0 - a random maze
button:		db	0		; BTN_*
level:		dw	0		; seed of this game

	endmodule
