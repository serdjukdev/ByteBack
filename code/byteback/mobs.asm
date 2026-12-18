; Монстры BYTE BACK: ходят по лабиринту, рядом с героем идут на него напрямую.
; Its cell (the one a monster goes to) is marked in BBK_MAP by
; MZ_MOB, so two of them never stand in one. Not clever: the straight way to
; the hero or a random one. Sprites: spr_put (anim.asm), only those in the window.

BBK_MOBS		equ	48		; мест под монстров, 1..64: не меньше, чем на любой сложности; сколько их - difficulty.asm
BBK_MOB_SPEED		equ	2		; пикселей за кадр: 1, 2, 3, 4; герой - BBK_SPEED
BBK_MOB_FREE		equ	10		; при старте не ближе к герою, узлов (1 узел = 2 хода)
BBK_MOB_APART		equ	6		; при старте друг от друга, клеток хотя бы по одной оси
BBK_MOB_SEE		equ	7		; с какого расстояния чует героя, клеток по каждой оси, 0..31
BBK_MOB_LAZY		equ	64		; из 256: как часто рядом с героем всё же идёт куда попало
BBK_MOB_WAIT		equ	250		; топчется рядом и не достаёт героя: кадров, потом теряет его (50 = 1 секунда)
BBK_MOB_BORED		equ	500		; потерял: кадров бродит сам и героя не замечает
BBK_MOB_SPAN		equ	6		; топчется = за это время не ушёл дальше стольких клеток

MOB_STEP		equ	BBK_CELL / BBK_MOB_SPEED	; frames a cell
	ASSERT	BBK_MOB_WAIT / MOB_STEP >= 1 && BBK_MOB_WAIT / MOB_STEP < 256
	ASSERT	BBK_MOB_BORED / MOB_STEP >= 1 && BBK_MOB_BORED / MOB_STEP < 256

	ASSERT	BBK_MOBS >= 1 && BBK_MOBS <= SPR_POOL
	ASSERT	BBK_CELL % BBK_MOB_SPEED == 0
	ASSERT	BBK_MOB_SEE < 32

MOB_X			equ	0		; cell it stands on / goes to
MOB_Y			equ	1
MOB_DIR			equ	2		; DIR_* of its step
MOB_LEFT		equ	3		; px to the end of the step, 0 = stands
MOB_ON			equ	4		; 0 = gone; bit 0 - alive, bit MOB_HUNT_BIT - hunts the hero
MOB_HUNT_BIT		equ	1		; set by mob_choose: the sprite is PAT_MOB_HUNT
MOB_AX			equ	5		; cell it was at when MOB_WAIT was set
MOB_AY			equ	6
MOB_WAIT		equ	7		; hunting: steps left to get away from there
MOB_BORED		equ	8		; steps it does not see the hero, 0 = sees
MOB_SIZE		equ	9

MOB_REACH		equ	15		; fight: this px or nearer on both axes
MOB_OFS			equ	32 + BBK_MARGIN + (BBK_CELL - 16) / 2 - BBK_CELL	; window px + BBK_CELL -> sprite

; After build: mob_count of them to random nodes, BBK_MOB_APART from each other
; (256 tries, then anywhere). Kills A, BC, DE, HL, IX
mobs_place:
	ld	ix,mobs
	ld	hl,mobs
	ld	de,mobs + 1
	ld	bc,BBK_MOBS * MOB_SIZE - 1
	ld	(hl),0
	ldir
	ld	a,(mob_count)
	ld	b,a
.mob:
	xor	a
	ld	(place_tries),a
.next:
	call	rnd_node
	call	node_steps		; from the start room
	ld	a,(hl)
	cp	BBK_MOB_FREE
	jr	c,.next
	call	node_cell
	ld	a,(hl)
	cp	MZ_FLOOR
	jr	nz,.next		; another one is here
	push	hl
	call	node_to_cell
	call	.near
	pop	hl
	jr	nc,.put
	ld	a,(place_tries)
	inc	a
	ld	(place_tries),a
	jr	nz,.next
.put:
	set	MZ_MOB_BIT,(hl)
	ld	(ix + MOB_X),e
	ld	(ix + MOB_Y),d
	ld	(ix + MOB_LEFT),0
	ld	(ix + MOB_ON),1
	call	rnd
	and	3
	ld	(ix + MOB_DIR),a
	call	mob_anchor
	ld	de,MOB_SIZE
	add	ix,de
	djnz	.mob
	ret
; DE - cell: CF = 1 - one of the placed ones is too near. Keeps BC, DE, IX
.near:
	push	bc
	ld	hl,mobs
	ld	a,(mob_count)
	sub	b
	jr	z,.alone		; the first one, CF = 0
	ld	b,a
.other:
	ld	a,(hl)			; MOB_X
	inc	hl
	sub	e
	call	wrap_abs
	ld	c,a
	ld	a,(hl)			; MOB_Y
	sub	d
	call	wrap_abs
	cp	c
	jr	nc,.max
	ld	a,c
.max:
	cp	BBK_MOB_APART
	jr	c,.alone		; CF = 1
	ld	a,MOB_SIZE - 1
	add	hl,a
	djnz	.other
	or	a
.alone:
	pop	bc
	ret

; A - difference of two cell coordinates. OUT: A - distance 0..32, the maze wraps
wrap_abs:
	and	63
	cp	32
	ret	c
	neg
	add	a,64
	ret

; IX - monster: counts anew from its cell. Kills A
mob_anchor:
	ld	a,(ix + MOB_X)
	ld	(ix + MOB_AX),a
	ld	a,(ix + MOB_Y)
	ld	(ix + MOB_AY),a
	ld	(ix + MOB_WAIT),BBK_MOB_WAIT / MOB_STEP
	ret

; Once a frame after the hero: steps, sprites, fight with the one that
; reached him. Worst, all choose a way at once: ~3000 T each. Kills all but IY
mobs_frame:
	ld	ix,mobs
	ld	b,BBK_MOBS
.mob:
	push	bc
	ld	a,(ix + MOB_ON)
	or	a
	jp	z,.next
	ld	a,(Capacitor.frozen)
	or	a
	ld	a,(ix + MOB_LEFT)
	jr	nz,.place		; stands where it is
	or	a
	jr	nz,.walk
	call	mob_choose
	ld	a,(ix + MOB_LEFT)
	or	a
	jr	z,.place		; no way: stands
.walk:
	sub	BBK_MOB_SPEED
	ld	(ix + MOB_LEFT),a
.place:
	ld	b,a
	ld	c,(ix + MOB_DIR)
	ld	de,0			; px from its cell: E - x, D - y
	ld	a,c
	dec	a
	cp	2			; right, down: before the cell
	ld	a,b
	jr	nc,.after
	neg
.after:
	bit	0,c
	jr	z,.vertical
	ld	e,a
	jr	.offset
.vertical:
	ld	d,a
.offset:
	push	de
	ld	a,(ix + MOB_X)
	ld	c,e
	ld	hl,(win_x)
	call	mob_rel
	pop	de
	push	hl
	ld	a,(ix + MOB_Y)
	ld	c,d
	ld	hl,(win_y)
	call	mob_rel
	pop	de			; DE, HL - x, y in the window, signed
	add	hl,BBK_CELL
	ld	a,h
	or	a
	jr	nz,.next
	ld	a,l
	cp	BBK_WIN_H + BBK_CELL
	jr	nc,.next
	ld	c,a			; C = y + BBK_CELL
	ex	de,hl
	add	hl,BBK_CELL		; HL = x + BBK_CELL
	ld	de,BBK_WIN_W + BBK_CELL
	or	a
	sbc	hl,de
	add	hl,de
	jr	nc,.next
	ld	a,h			; near the hero on both axes?
	or	a
	jr	nz,.far
	ld	a,l
	sub	BBK_MID_X + BBK_CELL - MOB_REACH
	cp	MOB_REACH * 2 + 1
	jr	nc,.far
	ld	a,c
	sub	BBK_MID_Y + BBK_CELL - MOB_REACH
	cp	MOB_REACH * 2 + 1
	jr	nc,.far
	ld	a,(fight_left)
	or	a
	jr	nz,.far			; one at a time
	ld	a,(Capacitor.frozen)
	or	a
	jr	nz,.far			; the hero walks through it
	push	hl
	push	bc
	call	fight_start
	pop	bc
	pop	hl
.far:
	add	hl,MOB_OFS
	ex	de,hl			; DE = sprite x
	ld	a,c
	add	a,MOB_OFS
	ld	c,a
	ld	a,(fight_left)
	or	a
	jr	z,.sprite
	call	fight_place
	jr	z,.next			; fight_look shows this one
.sprite:
	ld	a,(Capacitor.pic)
	or	a
	jr	nz,.calm		; frozen
	ld	a,(anim_mob + ANIM_PAT)
	bit	MOB_HUNT_BIT,(ix + MOB_ON)
	jr	z,.calm
	add	a,PAT_MOB_HUNT - PAT_MOB
.calm:
	ld	b,a
	call	spr_put
.next:
	ld	bc,MOB_SIZE
	add	ix,bc
	pop	bc
	dec	b
	jp	nz,.mob
	ret

; A - cell, C - signed px from it, HL - window edge, world px. OUT: HL - px
; from the window edge, signed: -BBK_CELL .. BBK_WORLD - BBK_CELL - 1.
; Kills A, BC, DE
mob_rel:
	push	hl
	ld	e,a
	ld	d,BBK_CELL
	mul	d,e
	ld	a,c
	add	a,a
	sbc	a,a
	ld	b,a			; BC = signed
	ex	de,hl
	add	hl,bc
	pop	de
	or	a
	sbc	hl,de
	bit	7,h
	jr	z,.plus
	ld	a,h
	add	a,high BBK_WORLD
	ld	h,a
	bit	7,a
	ret	nz
.plus:
	ld	a,l
	sub	low (BBK_WORLD - BBK_CELL)
	ld	a,h
	sbc	a,high (BBK_WORLD - BBK_CELL)
	ret	c
	ld	a,h
	sub	high BBK_WORLD
	ld	h,a
	ret

; IX - monster on its cell: takes the next one. Kills A, BC, DE, HL
mob_choose:
	res	MOB_HUNT_BIT,(ix + MOB_ON)
	ld	a,(ix + MOB_BORED)
	or	a
	jr	z,.look
	dec	(ix + MOB_BORED)	; has lost him: on its own way
	call	mob_anchor
	jp	.wander
.look:
	ld	hl,(hero_cell)
	ld	a,l
	sub	(ix + MOB_X)
	and	63			; the maze wraps: the shorter side
	ld	c,DIR_RIGHT
	cp	32
	jr	c,.x
	neg
	add	a,64
	ld	c,DIR_LEFT
.x:
	ld	e,a			; E = cells by x, C = way
	ld	a,h
	sub	(ix + MOB_Y)
	and	63
	ld	b,DIR_DOWN
	cp	32
	jr	c,.y
	neg
	add	a,64
	ld	b,DIR_UP
.y:
	ld	d,a			; D = cells by y, B = way
	cp	BBK_MOB_SEE + 1
	jr	nc,.far
	ld	a,e
	cp	BBK_MOB_SEE + 1
	jr	nc,.far
	ld	a,(ix + MOB_X)		; does it get anywhere?
	sub	(ix + MOB_AX)
	call	wrap_abs
	ld	h,a
	ld	a,(ix + MOB_Y)
	sub	(ix + MOB_AY)
	call	wrap_abs
	add	a,h
	cp	BBK_MOB_SPAN + 1
	jr	nc,.moves
	dec	(ix + MOB_WAIT)
	jr	nz,.sees
	ld	(ix + MOB_BORED),BBK_MOB_BORED / MOB_STEP
	jr	.wander
.far:
	call	mob_anchor
	jr	.wander
.moves:
	call	mob_anchor
.sees:
	set	MOB_HUNT_BIT,(ix + MOB_ON)
	call	rnd
	cp	BBK_MOB_LAZY
	jr	c,.wander
	ld	a,d			; the longer side first
	cp	e
	jr	c,.hunt
	ld	a,b
	ld	b,c
	ld	c,a
	ld	a,d
	ld	d,e
	ld	e,a
.hunt:
	ld	a,e
	or	a
	jr	z,.wander		; in the hero's cell
	push	bc
	push	de
	call	mob_go
	pop	de
	pop	bc
	ret	c
	ld	a,d
	or	a
	jr	z,.wander
	ld	c,b
	call	mob_go
	ret	c
; A random way, back only from a dead end
.wander:
	call	rnd
	ld	a,l
	and	%00001100
	ld	hl,mob_ways
	add	hl,a
	ld	b,4
.way:
	push	bc
	push	hl
	ld	a,(hl)
	add	a,(ix + MOB_DIR)
	and	3
	ld	c,a
	call	mob_go
	pop	hl
	pop	bc
	ret	c
	inc	hl
	djnz	.way
	ret

; turns from MOB_DIR in the order to try: 0 straight, 1, 3 sides, 2 back
mob_ways:
	db	0, 1, 3, 2
	db	1, 0, 3, 2
	db	0, 3, 1, 2
	db	3, 0, 1, 2

; IX - monster, C - DIR_*: goes there if the cell is free. OUT: CF = 1 - goes.
; Kills A, DE, HL
mob_go:
	ld	e,(ix + MOB_X)
	ld	d,(ix + MOB_Y)
	push	de
	call	step_cell
	call	cell_addr
	ld	a,(hl)
	and	MZ_TYPE | MZ_MOB
	cp	MZ_FLOOR		; MZ_MOB there: not equal
	jr	z,.free
	cp	MZ_START
	jr	z,.free
	pop	de
	or	a
	ret
.free:
	set	MZ_MOB_BIT,(hl)
	ld	(ix + MOB_X),e
	ld	(ix + MOB_Y),d
	pop	de
	call	cell_addr
	res	MZ_MOB_BIT,(hl)
	ld	(ix + MOB_DIR),c
	ld	(ix + MOB_LEFT),BBK_CELL
	scf
	ret

place_tries:	db	0		; mobs_place: bad places for this one
mobs:		block	BBK_MOBS * MOB_SIZE, 0
