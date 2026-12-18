; Медали: за что даются, столбик на заставке и новые на экране конца игры.
; Pictures 32x32 on layer 2 (320x256, a page = 32 columns), under the ULA: its
; black paper is transparent. One picture a frame at most. Lies with the
; launcher code: the game page is full.

	module	Medals

; Медаль на скорость: победа быстрее скольких секунд
MEDAL_EASY_TIME		equ	60
MEDAL_NORMAL_TIME	equ	90
MEDAL_HARD_TIME		equ	180

MEDALS_X		equ	288		; столбик на заставке: x, чётное, 0..288 (320 - правый край бордюра)
MEDALS_Y		equ	55		; y верхней, 0 - верх бордюра
MEDALS_STEP		equ	38		; от одной до следующей
MEDAL_SPEED		equ	8		; кадров на кадр блеска: 2, 4, 8, 16
OVER_Y			equ	48		; новые на экране конца игры, рядом, посередине
ROW_NEW			equ	7		; ряд ULA: NEW MEDAL
NEW_ATTR		equ	INK_YELLOW + BRIGHT + 128	; мигает

MEDALS			equ	4		; bits of Save.medal: no iron, no lamps, no batteries, quick
MEDAL_FRAMES		equ	4
MEDAL_DARK		equ	4		; after the frames: not won yet
MEDAL_PICS		equ	5		; pictures of a medal
MEDAL_SIZE		equ	32
OVER_HALF		equ	20		; half of the step between the new ones
ROUND			equ	MEDALS * MEDAL_FRAMES * MEDAL_SPEED	; all shine once
SLOT_BYTES		equ	4
SLOT_DARK		equ	0		; state of a slot
SLOT_WON		equ	1
SLOT_EMPTY		equ	2
SPR_EMPTY		equ	#E3		; transparent, as in convert.py
	ASSERT	MEDAL_SPEED == 2 || MEDAL_SPEED == 4 || MEDAL_SPEED == 8 || MEDAL_SPEED == 16
	ASSERT	MEDALS_X % 2 == 0 && MEDALS_X <= 320 - MEDAL_SIZE
	ASSERT	MEDALS_Y + MEDALS * MEDALS_STEP < 256
	ASSERT	MEDALS_L2_PAGE % 2 == 0

; Once at the start: layer 2 clear, its colour = its number. Interrupts off.
; OUT: SLOT_2 - changed. Kills A, BC, DE, HL
init:
	nextreg	#43,%00010000		; layer 2 first palette
	nextreg	#40,0
	xor	a
.palette:
	nextreg	#41,a
	inc	a
	jr	nz,.palette
	ld	a,MEDALS_L2_PAGE
.page:
	nextreg	SLOT_2,a
	ld	hl,#4000
	ld	de,#4001
	ld	bc,#1FFF
	ld	(hl),SPR_EMPTY
	ldir
	inc	a
	cp	MEDALS_L2_PAGE + 10
	jr	nz,.page
	ret

; A win: the medals of this game to Save.medal, the new ones to Score.new_medals.
; C - difficulty. Kills A, B, DE, HL
award:
	ld	b,0
	ld	a,(Score.sword_used)
	or	a
	jr	nz,.lamps
	set	0,b
.lamps:
	ld	a,(Score.lamps_used)
	or	a
	jr	nz,.foods
	set	1,b
.foods:
	ld	a,(Score.foods_used)
	or	a
	jr	nz,.time
	set	2,b
.time:
	ld	a,c
	add	a,a
	ld	hl,limits
	add	hl,a
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	ld	hl,(Score.time)
	or	a
	sbc	hl,de
	jr	nc,.save
	set	3,b
.save:
	ld	hl,offered
	ld	a,c
	add	hl,a
	ld	a,(hl)
	and	b
	ld	b,a
	ld	hl,Save.medal
	ld	a,c
	add	hl,a
	ld	a,(hl)
	cpl
	and	b
	ld	(Score.new_medals),a
	or	(hl)
	ld	(hl),a
	ret

; Title: the column of this difficulty, the ones not won yet are dark, the
; place of one that is not offered is empty. Kills A, BC, DE, HL
title_show:
	ld	a,(Save.difficulty)
	ld	c,a
	ld	hl,offered
	add	hl,a
	ld	b,(hl)			; B - offered
	ld	a,c
	ld	hl,Save.medal
	add	hl,a
	ld	c,(hl)			; C - won
	ld	de,order
	ld	hl,slots
	ld	a,MEDALS_Y
.next:
	ld	(hl),MEDALS_X / 2
	inc	hl
	ld	(hl),a
	inc	hl
	push	af
	ld	a,(de)
	ld	(hl),a			; picture
	inc	hl
	inc	de
	ld	a,(de)			; its bit
	inc	de
	push	de
	ld	e,a
	and	b
	ld	a,SLOT_EMPTY
	jr	z,.put
	ld	a,e
	and	c
	jr	z,.put			; A = SLOT_DARK
	ld	a,SLOT_WON
.put:
	ld	(hl),a
	inc	hl
	pop	de
	pop	af
	add	a,MEDALS_STEP
	cp	MEDALS_Y + MEDALS * MEDALS_STEP
	jr	nz,.next
	ld	hl,((MEDALS_X + MEDAL_SIZE - 1) / 2) * 256 + MEDALS_X / 2
	ld	(clip),hl
	ld	a,MEDALS
; A - how many slots to show
start:
	ld	(count),a
	ld	(todo),a
	xor	a
	ld	(phase),a
	ret

; Game over screen: the medals won just now in the middle, NEW MEDAL.
; SLOT_3 = BBK_GFX_PAGE. Kills A, BC, DE, HL
over_show:
	xor	a
	ld	(count),a
	ld	a,(Score.new_medals)
	or	a
	ret	z
	ld	c,a			; C - which
	ld	b,0			; B - how many
.count:
	srl	a
	jr	nc,.zero
	inc	b
.zero:
	or	a
	jr	nz,.count
	push	bc
	call	over_wipe
	pop	bc
	push	bc
	ld	hl,txt_new
	dec	b
	jr	z,.text
	ld	hl,txt_news
.text:
	ld	bc,ROW_NEW * 256 + NEW_ATTR
	call	ByteBack.print
	pop	bc
	ld	e,b
	ld	d,OVER_HALF
	mul	d,e			; E - half of their width with the gaps
	srl	e			; x / 2
	ld	a,160 / 2 + (OVER_HALF - MEDAL_SIZE / 2) / 2
	sub	e
	ld	(clip),a
	ld	d,a			; D - x / 2
	add	a,e
	add	a,e
	sub	(OVER_HALF * 2 - MEDAL_SIZE) / 2 + 1
	ld	(clip + 1),a
	ld	e,0			; E - picture
	ld	hl,slots
.slot:
	srl	c
	jr	nc,.skip
	ld	(hl),d
	inc	hl
	ld	(hl),OVER_Y
	inc	hl
	ld	(hl),e
	inc	hl
	ld	(hl),SLOT_WON
	inc	hl
	ld	a,d
	add	a,OVER_HALF
	ld	d,a
.skip:
	ld	a,e
	add	a,MEDAL_PICS
	ld	e,a
	ld	a,c
	or	a
	jr	nz,.slot
	ld	a,b
	jp	start

; The place of the new ones: the last time there may have been more.
; Kills A, BC, DE, HL
over_wipe:
	ld	hl,160 - MEDALS * OVER_HALF
	ld	bc,MEDALS * OVER_HALF * 2 * 256 + OVER_Y
; HL - x, C - y, B - columns: MEDAL_SIZE lines of them are empty
wipe:
	push	bc
	push	hl
	call	column
	ld	b,MEDAL_SIZE
.dot:
	ld	(hl),SPR_EMPTY
	inc	l
	djnz	.dot
	pop	hl
	pop	bc
	inc	hl
	djnz	wipe
	nextreg	SLOT_2,ULA_PAGE
	ret

; Nothing is shown. Kills A
hide:
	xor	a
	ld	(count),a
	nextreg	#69,%01000000		; layer 2 off
	ret

; Once a frame on the title and on the game over screen: one picture at most,
; ~27000 T. First all of them, then they shine by turn.
; SLOT_2 = ULA_PAGE, SLOT_3 = BBK_GFX_PAGE. Kills A, BC, DE, HL
frame:
	ld	a,(count)
	or	a
	ret	z
	ld	hl,todo
	ld	a,(hl)
	or	a
	jr	z,.shine
	dec	(hl)
	ld	a,(hl)
	or	a
	push	af			; Z - the last one
	call	slot
	cp	SLOT_EMPTY
	jr	z,.empty
	or	a			; SLOT_DARK
	ld	a,0
	jr	nz,.first
	ld	a,MEDAL_DARK
.first:
	call	draw
	jr	.drawn
.empty:
	ld	e,(hl)
	inc	hl
	ld	c,(hl)
	ld	d,0
	ex	de,hl
	add	hl,hl
	ld	b,MEDAL_SIZE
	call	wipe			; instead of the one of the last difficulty
.drawn:
	pop	af
	ret	nz			; not the last one
	jr	on
.shine:
	ld	hl,phase
	ld	a,(hl)
	inc	(hl)
	and	ROUND - 1
	ld	e,a
	and	MEDAL_SPEED - 1
	ret	nz
	ld	d,256 / MEDAL_SPEED
	mul	d,e			; D = phase / MEDAL_SPEED
	ld	a,d
	rrca
	rrca
	and	MEDALS - 1		; whose turn
	ld	hl,count
	cp	(hl)
	ret	nc
	push	de
	call	slot
	pop	de
	dec	a			; SLOT_WON
	ret	nz
	ld	a,d
	inc	a			; 1, 2, 3, 0: 0 - no shine
	and	MEDAL_FRAMES - 1
	jr	draw

; Layer 2 on, only the columns of (clip) are seen. Kills A, BC
on:
	nextreg	#12,MEDALS_L2_PAGE / 2
	nextreg	#70,%00010000		; 320 x 256
	nextreg	#16,0			; no scroll
	nextreg	#17,0
	nextreg	#71,0
	nextreg	#1C,%00000001		; layer 2 clip index reset
	ld	a,(clip)
	nextreg	#18,a
	ld	a,(clip + 1)
	nextreg	#18,a
	nextreg	#18,0
	nextreg	#18,255
	nextreg	#69,%11000000
	ld	bc,#123B		; } the same by the old port, as in route.asm
	ld	a,%00000010		; }
	out	(c),a			; }
	ret

; A - slot. OUT: HL - it, A - SLOT_DARK, SLOT_WON, SLOT_EMPTY. Kills DE
slot:
	add	a,a
	add	a,a
	ld	hl,slots
	add	hl,a
	push	hl
	ld	de,SLOT_BYTES - 1
	add	hl,de
	ld	a,(hl)
	pop	hl
	ret

; HL - slot, A - frame or MEDAL_DARK. Pictures lie by columns. Kills A, BC, DE, HL
draw:
	ld	b,(hl)			; x / 2
	inc	hl
	ld	c,(hl)			; y
	inc	hl
	add	a,(hl)			; picture, 8 in a page
	ld	e,a
	rrca
	rrca
	rrca
	and	31
	add	a,MEDALS_PAGE
	nextreg	SLOT_3,a
	ld	a,e
	and	7
	add	a,a
	add	a,a
	or	#60
	ld	d,a
	ld	e,0			; DE - the picture
	ld	l,b
	ld	h,0
	add	hl,hl			; x
	ld	b,MEDAL_SIZE
.column:
	push	bc
	push	hl
	call	column
	ex	de,hl
	ld	bc,MEDAL_SIZE
	ldir
	ex	de,hl			; DE - next column of the picture
	pop	hl
	pop	bc
	inc	hl
	djnz	.column
	nextreg	SLOT_2,ULA_PAGE
	nextreg	SLOT_3,BBK_GFX_PAGE
	ret

; HL - x 0..319, C - y. OUT: HL - its address, the page in SLOT_2. Kills A
column:
	ld	a,l
	rlca
	rlca
	rlca
	and	7
	bit	0,h
	jr	z,.page
	add	a,8
.page:
	add	a,MEDALS_L2_PAGE
	nextreg	SLOT_2,a
	ld	a,l
	and	31
	or	#40
	ld	h,a
	ld	l,c
	ret

txt_new:	db	"NEW MEDAL",0
txt_news:	db	"NEW MEDALS",0

; Какие медали есть на сложности, биты Save.medal. На HARD нет «без батареек»:
; одной зарядки на дорогу туда и обратно не хватает
offered:	db	%1111, %1111, %1011
; Column from the top: first picture, bit; no batteries - the last one
order:		db	0, 1
		db	MEDAL_PICS, 2
		db	3 * MEDAL_PICS, 8
		db	2 * MEDAL_PICS, 4
	ASSERT	$ - order == MEDALS * 2

; Each difficulty: frames
limits:
	dw	MEDAL_EASY_TIME * Score.TIME_FRAMES
	dw	MEDAL_NORMAL_TIME * Score.TIME_FRAMES
	dw	MEDAL_HARD_TIME * Score.TIME_FRAMES
	ASSERT	$ - limits == Difficulty.DIFFS * 2

count:		db	0		; slots in use, 0 - nothing is shown
todo:		db	0		; slots not drawn yet; layer 2 is turned on after the last
phase:		db	0
clip:		dw	0		; first and last column seen, x / 2
slots:		ds	MEDALS * SLOT_BYTES	; x / 2, y, first picture, SLOT_*

	endmodule
