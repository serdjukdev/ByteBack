; Конденсатор: толкнул - все жуки замирают и проходимы, потом он заряжается заново.
; Stands in a wall and stays there: MZ_CAP charged, MZ_CAP_EMPTY not. Each has
; its own charge time. Frozen bugs: mobs_frame asks (frozen) and (pic). Lies
; with the launcher code: the game page is full. How many - difficulty.asm.

	module	Capacitor

CAP_FREEZE		equ	250		; жуки стоят, кадров (50 = 1 секунда), 1..255
CAP_WARN		equ	50		; последние кадры: жук мигает своим цветом, сейчас очнётся
CAP_CHARGE		equ	500		; от толчка до новой зарядки, кадров
CAP_APART		equ	28		; друг от друга, клеток хотя бы по одной оси, чётное; не нашлось места - на 2 меньше
CAP_TRIES		equ	64		; столько случайных мест пробует, прежде чем уменьшить
CAPS_MAX		equ	16		; мест, не меньше, чем на любой сложности
	ASSERT	CAP_FREEZE >= 1 && CAP_FREEZE <= 255 && CAP_WARN <= CAP_FREEZE
	ASSERT	Difficulty.DIFF_EASY_CAPS <= CAPS_MAX && Difficulty.DIFF_NORMAL_CAPS <= CAPS_MAX && Difficulty.DIFF_HARD_CAPS <= CAPS_MAX
	ASSERT	ByteBack.MOB_ICE_FRAMES == 4
	ASSERT	CAP_APART % 2 == 0 && CAP_APART <= 32

; New game. Kills A, B, HL
reset:
	ld	hl,vars
	ld	b,vars_end - vars
	xor	a
.zero:
	ld	(hl),a
	inc	hl
	djnz	.zero
	nextreg	#4A,0			; no flash
	ret

; From build, the last of the things: (cap_count) of them into closed walls
; between two nodes, as far from each other as they fit. Slot 3 =
; BBK_MAP_PAGE. Kills A, BC, DE, HL
place:
	ld	a,CAP_APART
	ld	(apart),a
	xor	a
	ld	(placed),a
.next:
	ld	b,CAP_TRIES
.try:
	push	bc
	call	ByteBack.rnd_node
	call	ByteBack.rnd
	and	3
	ld	c,a
	call	ByteBack.wall_cell
	ld	a,(hl)
	or	a			; MZ_WALL
	jr	nz,.bad
	ld	a,l			; HL - #6000 = y * 64 + x
	and	63
	ld	e,a
	ld	a,h
	and	#0F
	add	a,a
	add	a,a
	ld	d,a
	ld	a,l
	rlca
	rlca
	and	3
	or	d
	ld	d,a			; E - x, D - y
	call	near
	jr	nc,.put
.bad:
	pop	bc
	djnz	.try
	ld	a,(apart)		; no room: nearer
	sub	2
	jr	c,.next
	ld	(apart),a
	jr	.next
.put:
	pop	bc
	ld	(hl),ByteBack.MZ_CAP
	ld	a,(placed)
	add	a,a
	ld	hl,places
	add	hl,a
	ld	(hl),e
	inc	hl
	ld	(hl),d
	ld	hl,placed
	inc	(hl)
	ld	a,(ByteBack.cap_count)
	cp	(hl)
	jr	nz,.next
	ret

; E, D - x, y. OUT: CF = 1 - nearer than (apart) to one of the placed ones.
; Keeps DE, HL. Kills A, BC
near:
	push	hl
	ld	a,(placed)
	or	a
	jr	z,.end			; CF = 0
	ld	b,a
	ld	hl,places
.other:
	ld	a,(hl)
	inc	hl
	sub	e
	call	ByteBack.wrap_abs
	ld	c,a
	ld	a,(hl)
	inc	hl
	sub	d
	call	ByteBack.wrap_abs
	cp	c
	jr	nc,.max
	ld	a,c
.max:
	push	hl
	ld	hl,apart
	cp	(hl)
	pop	hl
	jr	c,.end
	djnz	.other
	or	a
.end:
	pop	hl
	ret

; From use_item: A - MZ_CAP or MZ_CAP_EMPTY, HL - its cell in BBK_MAP.
; Kills A, BC, DE, HL
use:
	cp	ByteBack.MZ_CAP
	ret	nz			; not charged yet
	ld	(hl),ByteBack.MZ_CAP_EMPTY
	ex	de,hl			; DE - the cell
	ld	hl,timers
.find:					; a free place: there are no more of them than CAPS_MAX
	ld	a,(hl)
	inc	hl
	or	(hl)
	jr	z,.free
	inc	hl
	inc	hl
	inc	hl
	jr	.find
.free:
	ld	(hl),high CAP_CHARGE
	dec	hl
	ld	(hl),low CAP_CHARGE
	inc	hl
	inc	hl
	ld	(hl),e
	inc	hl
	ld	(hl),d
	ld	a,CAP_FREEZE
	ld	(frozen),a
	ld	a,FLASHES
	ld	(flash),a
	ld	a,ByteBack.FX_ZAP
	call	Score.take		; to the log of the route
	jp	ByteBack.fx_play

; Once a game frame: flash, picture of the bugs, charging. Slot 3 =
; BBK_MAP_PAGE. ~1500 T. Kills A, BC, DE, HL
frame:
	ld	hl,flash
	ld	a,(hl)
	or	a
	jr	z,.freeze
	dec	(hl)
	ld	a,(hl)
	ld	hl,flash_colours
	add	hl,a
	ld	a,(hl)
	nextreg	#4A,a
.freeze:
	ld	hl,frozen
	ld	a,(hl)
	or	a
	jr	z,.pic
	dec	(hl)
	ld	a,(hl)
	or	a
	jr	z,.pic
	cp	CAP_WARN
	jr	nc,.ice
	bit	3,a			; 8 frames its own picture, 8 frozen
	jr	z,.ice
	xor	a
	jr	.pic
.ice:
	rrca				; a picture in 4 frames
	rrca
	and	3
	add	a,ByteBack.PAT_MOB_ICE
.pic:
	ld	(pic),a
	ld	hl,timers
	ld	b,CAPS_MAX
.next:
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	ld	a,d
	or	e
	jr	z,.skip
	dec	de
	ld	(hl),d
	dec	hl
	ld	(hl),e
	inc	hl
	ld	a,d
	or	e
	jr	nz,.skip
	push	hl			; charged
	inc	hl
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	ex	de,hl
	ld	(hl),ByteBack.MZ_CAP
	pop	hl
.skip:
	inc	hl
	inc	hl
	inc	hl
	djnz	.next
	ret

; Вспышка: цвет фона по кадрам с конца, RRRGGGBB; первый - чёрный
flash_colours:	db	#00, #01, #02, #03, #27, #4B, #93
FLASHES			equ	$ - flash_colours

vars:
frozen:		db	0		; frames the bugs still stand, 0 - they walk
pic:		db	0		; pattern of every bug now, 0 - its own
flash:		db	0		; frames of the flash left
timers:		ds	CAPS_MAX * 4	; frames to the charge (0 - free place), cell in BBK_MAP: words
vars_end:
apart:		db	0		; place: cells between them now
placed:		db	0		; how many stand already
places:		ds	CAPS_MAX * 2	; their x, y

	endmodule
