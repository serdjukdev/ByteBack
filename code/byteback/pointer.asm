; Стрелка к цели на EASY: плавно ездит по бордюру вокруг окна, смотрит на байт, с байтом в руках - на разъём.
; The ring: a rectangle in the border, the top one over the energy bar. The
; goal on it - where the line from the hero to the goal crosses it, px exact;
; the arrow goes there along the ring, GLIDE_PX a frame at most. It looks
; from the centre through its own place, 16 ways: arrowheads pointer_0, _22,
; _45, _67, _90 (degrees up from right), mirrored for the other quarters.
; On EASY the sprite clip is the whole screen: black covers around the window
; hide the monsters that leave it, as SPR_COVER does above it.
; Lies with the launcher code: Score.reset calls init, Score.frame - frame.

	module	Pointer

POINTER_DIFF		equ	0		; на какой сложности видна стрелка: 0 easy, 1 normal, 2 hard
NEAR_X			equ	4		; цель не дальше стольких клеток по x и по y - она в окне, стрелки нет
NEAR_Y			equ	3
GLIDE_PX		equ	4		; не больше стольких пикселей за кадр по бордюру: 4 - круг за 5 секунд

SPR_POINTER		equ	127		; on top of all, the HUD too
SPR_EDGE		equ	ByteBack.SPR_HERO + 3	; EDGES covers 32x32 around the window
EDGES			equ	24
	ASSERT	SPR_EDGE + EDGES <= ByteBack.SPR_COVER && ByteBack.SPR_CARRY < SPR_POINTER
EDGE_LEFT		equ	32 + ByteBack.BBK_MARGIN - 32
EDGE_RIGHT		equ	32 + ByteBack.BBK_MARGIN + ByteBack.BBK_WIN_W
EDGE_BOTTOM		equ	32 + ByteBack.BBK_MARGIN + ByteBack.BBK_WIN_H

; Ring of the arrow's centre, sprite px. Its centre is the hero's: 160, 128.
RING_X			equ	160
RING_Y			equ	128
RING_L			equ	16
RING_R			equ	304
RING_T			equ	ByteBack.BBK_HUD_Y + 8	; on the energy bar
RING_B			equ	240
RING_W			equ	RING_R - RING_L
RING_H			equ	RING_B - RING_T
RING_P			equ	(RING_W + RING_H) * 2	; along the ring: top from the left, right, bottom, left
RING_HX			equ	RING_R - RING_X		; from the centre to the sides
RING_HT			equ	RING_Y - RING_T		; to the top
RING_HB			equ	RING_B - RING_Y		; to the bottom
	ASSERT	ByteBack.HERO_X + 8 == RING_X && ByteBack.HERO_Y + 8 == RING_Y && RING_X - RING_L == RING_HX
	ASSERT	RING_HX < 256 && RING_HT < 128 && RING_HB < 128 && RING_B < 256
MIRROR_X		equ	%00001000	; sprite attribute 2
MIRROR_Y		equ	%00000100

; New game: on EASY the covers and the open clip; the first frame puts the
; arrow at once. Kills A, BC, DE, HL
init:
	xor	a
	ld	(gliding),a
	call	hide
	ld	a,(Save.difficulty)
	cp	POINTER_DIFF
	ret	nz
	nextreg	#1C,%00000010		; sprite clip index reset: all the screen
	nextreg	#19,0
	nextreg	#19,159
	nextreg	#19,0
	nextreg	#19,255
	ld	a,SPR_EDGE
	ld	b,ByteBack.PAT_BLACK
	ld	l,ByteBack.SPR_X2
	ld	c,EDGE_LEFT		; top of the columns: the corners too
	ld	h,8
.side:
	ld	de,EDGE_LEFT
	call	ByteBack.put_sprite
	inc	a
	ld	de,EDGE_RIGHT
	call	ByteBack.put_sprite
	inc	a
	push	af
	ld	a,c
	add	a,32
	ld	c,a
	pop	af
	dec	h
	jr	nz,.side
	ld	c,EDGE_BOTTOM
	ld	de,EDGE_RIGHT - 32 * 8
	ld	h,8
.bottom:
	call	ByteBack.put_sprite
	inc	a
	add	de,32
	dec	h
	jr	nz,.bottom
	ret

; Once a game frame. Kills all but IX, IY
frame:
	ld	a,(Save.difficulty)
	cp	POINTER_DIFF
	jp	nz,hide
	ld	a,(ByteBack.view_on)
	ld	hl,ByteBack.dark_left
	or	(hl)
	jp	nz,hide
	ld	hl,(ByteBack.treasure_at)
	ld	a,(ByteBack.carry)
	cp	ByteBack.MZ_TREASURE
	jr	nz,.aim
	ld	hl,(ByteBack.start_cell)
.aim:					; goal - hero, world px, the maze wraps
	ld	a,h
	ld	(vy),a
	ld	e,l
	ld	d,ByteBack.BBK_CELL
	mul	d,e
	ld	hl,(ByteBack.win_x)
	add	hl,ByteBack.BBK_MID_X
	ex	de,hl
	or	a
	sbc	hl,de
	call	wrap
	ld	(vx),hl
	ld	a,(vy)
	ld	e,a
	ld	d,ByteBack.BBK_CELL
	mul	d,e
	ld	hl,(ByteBack.win_y)
	add	hl,ByteBack.BBK_MID_Y
	ex	de,hl
	or	a
	sbc	hl,de
	call	wrap
	ld	(vy),hl
	call	abs16
	ld	(ay),hl
	ld	hl,(vx)
	call	abs16
	ld	(ax),hl
	ld	bc,NEAR_X * ByteBack.BBK_CELL + 1
	or	a
	sbc	hl,bc
	jr	nc,.far
	ld	hl,(ay)
	ld	bc,NEAR_Y * ByteBack.BBK_CELL + 1
	or	a
	sbc	hl,bc
	jp	c,hide			; the goal is in the window
.far:
	ld	hl,(ax)
	ld	de,(ay)
.scale:					; both < 128: the same way, 8 bit
	ld	a,h
	or	d
	jr	nz,.half
	ld	a,l
	or	e
	and	#80
	jr	z,.scaled
.half:
	srl	h
	rr	l
	srl	d
	rr	e
	jr	.scale
.scaled:
	ld	a,l
	ld	(sx),a
	ld	a,e
	ld	(sy),a
	ld	c,RING_HB
	ld	a,(vy + 1)
	bit	7,a
	jr	z,.down
	ld	c,RING_HT
.down:					; C - from the centre to the top or the bottom
	ld	d,RING_HX
	mul	d,e			; |y| * HX
	push	de
	ld	a,(sx)
	ld	d,a
	ld	e,c
	mul	d,e			; |x| * HY
	pop	hl
	or	a
	sbc	hl,de
	jr	z,.side
	jr	nc,.top_bottom
.side:					; crosses the left or the right side
	ld	a,(sy)
	ld	e,a
	ld	d,RING_HX
	mul	d,e
	ex	de,hl
	ld	a,(sx)
	ld	c,a
	call	Score.div8		; HL - y from the centre
	ld	a,(vy + 1)
	bit	7,a
	ld	a,l
	jr	z,.side_y
	neg
.side_y:
	add	a,RING_Y		; A - y on the ring
	ld	c,a
	ld	a,(vx + 1)
	bit	7,a
	jr	nz,.left
	ld	a,c
	sub	RING_T
	ld	hl,RING_W
	add	hl,a
	jr	.goal
.left:
	ld	a,RING_B
	sub	c
	ld	hl,RING_W * 2 + RING_H
	add	hl,a
	jr	.goal
.top_bottom:				; crosses the top or the bottom
	ld	a,(sx)
	ld	e,a
	ld	d,c
	mul	d,e
	ex	de,hl
	ld	a,(sy)
	ld	c,a
	call	Score.div8		; L - x from the centre
	ld	h,0
	ld	a,(vx + 1)
	bit	7,a
	jr	z,.right_x
	ex	de,hl
	ld	hl,0
	or	a
	sbc	hl,de
.right_x:
	ld	de,RING_X
	add	hl,de			; HL - x on the ring
	ld	a,(vy + 1)
	bit	7,a
	jr	z,.bottom
	ld	de,-RING_L
	add	hl,de
	jr	.goal
.bottom:
	ex	de,hl
	ld	hl,RING_W + RING_H + RING_R
	or	a
	sbc	hl,de
.goal:					; HL - the goal on the ring
	ld	a,(gliding)
	or	a
	jr	nz,.glide
	inc	a
	ld	(gliding),a
	jr	.store
.glide:
	ld	de,(place)
	or	a
	sbc	hl,de			; HL - to go
	bit	7,h
	jr	nz,.back
	push	hl
	ld	bc,RING_P / 2
	or	a
	sbc	hl,bc
	pop	hl
	jr	c,.limit		; less than half the ring
	ld	bc,-RING_P		; the other way round is shorter
	add	hl,bc
	jr	.limit
.back:
	push	hl
	ld	bc,RING_P / 2
	add	hl,bc
	pop	hl
	jr	c,.limit
	ld	bc,RING_P
	add	hl,bc
.limit:					; GLIDE_PX at most
	bit	7,h
	jr	nz,.limit_back
	push	hl
	ld	bc,GLIDE_PX
	or	a
	sbc	hl,bc
	pop	hl
	jr	c,.go
	ld	hl,GLIDE_PX
	jr	.go
.limit_back:
	push	hl
	ld	bc,GLIDE_PX
	add	hl,bc
	pop	hl
	jr	c,.go
	ld	hl,-GLIDE_PX
.go:
	add	hl,de
	bit	7,h
	jr	z,.not_below
	ld	bc,RING_P
	add	hl,bc
	jr	.store
.not_below:
	ld	bc,RING_P
	or	a
	sbc	hl,bc
	jr	nc,.store
	add	hl,bc
.store:
	ld	(place),hl
	ld	bc,RING_W		; place on the ring -> HL x, A y of the centre
	or	a
	sbc	hl,bc
	jr	nc,.on_right
	add	hl,bc
	ld	bc,RING_L
	add	hl,bc
	ld	a,RING_T
	jr	.xy
.on_right:
	ld	bc,RING_H
	or	a
	sbc	hl,bc
	jr	nc,.on_bottom
	add	hl,bc
	ld	a,l
	add	a,RING_T
	ld	hl,RING_R
	jr	.xy
.on_bottom:
	ld	bc,RING_W
	or	a
	sbc	hl,bc
	jr	nc,.on_left
	add	hl,bc
	ex	de,hl
	ld	hl,RING_R
	or	a
	sbc	hl,de
	ld	a,RING_B
	jr	.xy
.on_left:
	ld	a,RING_B
	sub	l
	ld	hl,RING_L
.xy:					; HL - x, A - y of the arrow's centre
	ld	(spr_x),hl
	ld	(spr_y),a
	sub	RING_Y
	ld	b,a			; B - y from the centre, down = more
	ld	de,-RING_X
	add	hl,de			; HL - x from the centre
	ld	c,0			; C: 1 - left
	bit	7,h
	jr	z,.x_right
	inc	c
	ex	de,hl
	ld	hl,0
	or	a
	sbc	hl,de
.x_right:
	srl	h
	rr	l
	srl	l
	ld	e,l			; E - |x| / 4
	ld	a,b
	call	_abs
	srl	a
	srl	a
	ld	d,a			; D - |y| / 4
	ld	l,0			; L - way in a quarter, 0 (along x) .. 4 (along y)
	ld	a,d
	add	a,a
	add	a,a
	add	a,d
	cp	e
	jr	c,.quarter		; 5 |y| < |x|: tan < 0.2
	inc	l
	ld	a,e
	add	a,a
	ld	h,a
	ld	a,d
	add	a,a
	add	a,d
	cp	h
	jr	c,.quarter		; 3 |y| < 2 |x|: tan < 0.67
	inc	l
	ld	a,e
	add	a,a
	add	a,e
	ld	h,a
	ld	a,d
	add	a,a
	cp	h
	jr	c,.quarter
	jr	z,.quarter		; 2 |y| <= 3 |x|: tan <= 1.5
	inc	l
	ld	a,e
	add	a,a
	add	a,a
	add	a,e
	ld	h,a
	ld	a,d
	cp	h
	jr	c,.quarter		; |y| < 5 |x|: tan < 5
	inc	l
.quarter:				; way 0..15: 0 right, 4 up, 8 left, 12 down
	ld	a,b
	or	a
	jp	m,.top
	jr	z,.top
	bit	0,c
	jr	nz,.down_left
	ld	a,16
	sub	l
	and	15
	jr	.way
.down_left:
	ld	a,8
	add	a,l
	jr	.way
.top:
	bit	0,c
	ld	a,l
	jr	z,.way
	ld	a,8
	sub	l
.way:
	add	a,a
	ld	de,ways
	add	de,a
	ld	hl,(spr_x)
	add	hl,-8
	nextreg	#34,SPR_POINTER
	ld	a,l
	nextreg	#35,a
	ld	a,(spr_y)
	sub	8
	nextreg	#36,a
	ld	a,h
	and	1
	ex	de,hl
	or	(hl)			; attribute 2
	nextreg	#37,a
	inc	hl
	ld	a,(hl)
	or	ByteBack.SPR_ON
	nextreg	#38,a
	nextreg	#39,0
	ret

; Kills nothing
hide:
	nextreg	#34,SPR_POINTER
	nextreg	#38,ByteBack.SPR_OFF
	ret

; HL - difference of world px. OUT: HL - signed, -768..767: the maze wraps.
; Kills BC
wrap:
	ld	bc,ByteBack.BBK_WORLD / 2
	bit	7,h
	jr	nz,.below
	or	a
	sbc	hl,bc
	jr	nc,.far_right
	add	hl,bc
	ret
.far_right:
	or	a
	sbc	hl,bc
	ret
.below:
	add	hl,bc
	jr	nc,.far_left
	or	a
	sbc	hl,bc
	ret
.far_left:
	add	hl,bc
	ret

; HL signed. OUT: HL - |HL|. Kills DE
abs16:
	bit	7,h
	ret	z
	ex	de,hl
	ld	hl,0
	or	a
	sbc	hl,de
	ret

; A signed. OUT: A - |A|
_abs:
	bit	7,a
	ret	z
	neg
	ret

; by way 0..15 (0 right, 4 up, 8 left, 12 down): attribute 2, pattern
ways:
	db	0, ByteBack.PAT_PTR_0
	db	0, ByteBack.PAT_PTR_22
	db	0, ByteBack.PAT_PTR_45
	db	0, ByteBack.PAT_PTR_67
	db	0, ByteBack.PAT_PTR_90
	db	MIRROR_X, ByteBack.PAT_PTR_67
	db	MIRROR_X, ByteBack.PAT_PTR_45
	db	MIRROR_X, ByteBack.PAT_PTR_22
	db	MIRROR_X, ByteBack.PAT_PTR_0
	db	MIRROR_X | MIRROR_Y, ByteBack.PAT_PTR_22
	db	MIRROR_X | MIRROR_Y, ByteBack.PAT_PTR_45
	db	MIRROR_X | MIRROR_Y, ByteBack.PAT_PTR_67
	db	MIRROR_Y, ByteBack.PAT_PTR_90
	db	MIRROR_Y, ByteBack.PAT_PTR_67
	db	MIRROR_Y, ByteBack.PAT_PTR_45
	db	MIRROR_Y, ByteBack.PAT_PTR_22

gliding:	db	0		; 0: the next frame puts the arrow at once
place:		dw	0		; on the ring, 0..RING_P - 1
vx:		dw	0		; goal - hero, world px
vy:		dw	0
ax:		dw	0		; |vx|, |vy|
ay:		dw	0
sx:		db	0		; the same, < 128
sy:		db	0
spr_x:		dw	0		; the arrow's centre
spr_y:		db	0

	endmodule
