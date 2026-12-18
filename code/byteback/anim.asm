; Анимация и раздача спрайтов BYTE BACK. Сколько кадров у картинки, говорит её ширина:
; _pics.asm пишет assets/byteback/convert.py. Скорость - здесь.
; All pictures of one kind show the same frame. Sprites: what is on the screen
; takes the next place of SPR_POOL, the rest are hidden.
; Attributes go to spr_attrs, spr_flush sends them after halt.

; сколько кадров игры (50 = 1 секунда) держится кадр картинки, 1..255
SPEED_HERO		equ	6		; ходьба
SPEED_SIT		equ	25
SPEED_FIGHT		equ	4		; драка: столько видна вспышка, столько не видна; с той же частотой всё дёргается
SPEED_MOB		equ	8
SPEED_TREASURE		equ	12
SPEED_SWORD		equ	12
SPEED_FOOD		equ	12
SPEED_PRISONER		equ	12
SPEED_CAP		equ	4		; искры на конденсаторе
SPEED_VIEW		equ	12		; герой и монстр в обзоре

; Предметы качаются вверх-вниз кодом (узник и конденсатор - нет): кадров игры на один шаг bob_table
SPEED_BOB		equ	8

SPR_POOL		equ	SPR_HERO	; places for items and monsters: 0..63
ITEMS_W			equ	12		; cells of the window, parts of them too
ITEMS_H			equ	9
	ASSERT	BBK_WIN_W <= (ITEMS_W - 1) * BBK_CELL && BBK_WIN_H <= (ITEMS_H - 1) * BBK_CELL

ANIM_BASE		equ	0		; first pattern
ANIM_COUNT		equ	1
ANIM_SPEED		equ	2
ANIM_TIMER		equ	3
ANIM_FRAME		equ	4
ANIM_PAT		equ	5		; pattern now
ANIM_SIZE		equ	6

	macro	BBK_ANIM aBase, aCount, aSpeed
	db	aBase, aCount, aSpeed, aSpeed, 0, aBase
	endm

; Once a frame: the next frames of all pictures, items sway. ~1600 T.
; Kills A, B, DE, HL, IX
anims_frame:
	ld	ix,anims
	ld	b,ANIMS
	ld	de,ANIM_SIZE
.next:
	dec	(ix + ANIM_TIMER)
	jr	nz,.same
	ld	a,(ix + ANIM_SPEED)
	ld	(ix + ANIM_TIMER),a
	ld	a,(ix + ANIM_FRAME)
	inc	a
	cp	(ix + ANIM_COUNT)
	jr	c,.set
	xor	a
.set:
	ld	(ix + ANIM_FRAME),a
	add	a,(ix + ANIM_BASE)
	ld	(ix + ANIM_PAT),a
.same:
	add	ix,de
	djnz	.next
	ld	hl,bob_timer
	dec	(hl)
	ret	nz
	ld	(hl),SPEED_BOB
	ld	hl,bob_step
	ld	a,(hl)
	inc	a
	and	BOB_STEPS - 1
	ld	(hl),a
	ld	hl,bob_table
	add	hl,a
	ld	a,(hl)
	ld	(bob_y),a
	ret

; Field: sprites of items and monsters, the monsters walk, the hero's picture.
; Kills all but IY
field_sprites:
	call	spr_begin
	call	items_frame
	call	mobs_frame
	call	hero_look
	jr	spr_end

; The same for the view: items are in the ULA there. Kills all but IY
view_sprites:
	call	spr_begin
	call	mobs_frame		; they walk; its sprites are dropped
	call	spr_begin
	call	view_mobs
	call	hero_look
; falls into spr_end

; The places not taken: hidden. Kills A, B, DE, HL
spr_end:
	ld	a,(spr_left)
	or	a
	ret	z
	ld	b,a
	ld	hl,(attr_ptr)
	add	hl,3
	ld	de,5
.next:
	ld	(hl),SPR_OFF
	add	hl,de
	djnz	.next
	ret

; All places free. Kills A, HL
spr_begin:
	ld	hl,spr_attrs
	ld	(attr_ptr),hl
	ld	a,SPR_POOL
	ld	(spr_left),a
	ret

; Next place: DE - x, C - y, B - pattern. None left: nothing. Kills A
spr_put:
	ld	a,(spr_left)
	dec	a
	ret	m
	ld	(spr_left),a
	push	hl
	ld	hl,(attr_ptr)
	ld	(hl),e
	inc	hl
	ld	(hl),c
	inc	hl
	ld	(hl),d			; x bit 8
	inc	hl
	ld	a,b
	or	SPR_ON
	ld	(hl),a
	inc	hl
	ld	(hl),0
	inc	hl
	ld	(attr_ptr),hl
	pop	hl
	ret

; Right after halt: sprites 0..SPR_HERO + 2, the carried item. 21 T a byte.
; Kills A, BC, HL
spr_flush:
	nextreg	#34,0
	ld	hl,spr_attrs
	ld	bc,#0057
	otir				; 256 bytes
	ld	b,(SPR_POOL + 3) * 5 - 256
	otir
	jp	carry_show
	ASSERT	hero_attrs == spr_attrs + SPR_HERO * 5

; Items of the cells in the window. ~8000 T + ~250 an item. Kills A, BC, DE, HL
items_frame:
	ld	a,(win_cy)
	call	.cell_of
	ld	d,c			; D = first cell row
	ld	a,(win_y)
	call	.first
	ld	(.y),a
	ld	a,(win_cx)
	call	.cell_of
	ld	e,c
	ld	a,(win_x)
	call	.first
	ld	(.x),a
	call	cell_addr
	ld	b,ITEMS_H
.row:
	push	bc
	push	hl
	ld	b,ITEMS_W
	ld	a,(.x)
	ld	e,a
	ld	d,0
.cell:
	ld	a,(hl)
	and	MZ_TYPE
	cp	MZ_ITEMS
	call	nc,.item
	add	de,BBK_CELL
	ld	a,l			; next x, wraps in bits 5..0
	inc	a
	xor	l
	and	63
	xor	l
	ld	l,a
	djnz	.cell
	ld	a,(.y)
	add	a,BBK_CELL
	ld	(.y),a
	pop	hl
	ld	a,l			; next row, wraps too
	add	a,64
	ld	l,a
	jr	nc,.same_page
	ld	a,h
	inc	a
	and	#0F
	or	high BBK_MAP
	ld	h,a
.same_page:
	pop	bc
	djnz	.row
	ret
; A - MZ_*, DE - x: its sprite. Kills A
.item:
	push	bc
	push	hl
	ld	c,a
	cp	MZ_PRISONER
	ld	a,(.y)
	jr	nc,.still		; and the capacitors
	ld	hl,bob_y
	add	a,(hl)
.still:
	ld	b,a			; B = sprite y
	ld	a,c
	sub	MZ_ITEMS
	ld	l,a
	add	a,a
	add	a,l
	add	a,a			; * ANIM_SIZE
	ld	hl,anim_items + ANIM_PAT
	add	hl,a
	ld	c,b
	ld	b,(hl)
	call	spr_put
	pop	hl
	pop	bc
	ret
	ASSERT	ANIM_SIZE == 6
; A - world char of the window edge. OUT: C - its cell, B - px of the char in it
.cell_of:
	ld	hl,div3
	add	hl,a
	ld	a,(hl)
	and	63
	ld	c,a
	ld	a,(hl)
	rlca
	rlca
	and	3
	add	a,a
	add	a,a
	add	a,a
	ld	b,a
	ret
; A - low byte of the window edge, B. OUT: A - sprite coordinate of the first cell
.first:
	and	7
	add	a,b			; px of the cell cut off
	neg
	add	a,32 + BBK_MARGIN + (BBK_CELL - 16) / 2
	ret
.x:	db	0
.y:	db	0

; Picture of the hero: view, fight, sits, walks, stands. Kills A, BC, DE, HL
hero_look:
	ld	a,(view_on)
	or	a
	ld	hl,anim_hero_dot + ANIM_PAT
	jr	nz,.set
	ld	a,(fight_left)
	or	a
	jp	nz,fight_look
	ld	a,(idle)
	cp	BBK_SIT
	ld	hl,anim_sit + ANIM_PAT
	jr	z,.set
	ld	hl,anim_hero + ANIM_PAT
	ld	a,(hero_walks)
	or	a
	jr	nz,.set
	ld	(hl),PAT_HERO		; stands: the first frame, walking begins with it
	xor	a
	ld	(anim_hero + ANIM_FRAME),a
	ld	a,SPEED_HERO
	ld	(anim_hero + ANIM_TIMER),a
.set:
	ld	a,(hl)
	or	SPR_ON
	ld	(hero_attrs + 3),a
	ret

; His place: field or view; then his picture. Kills A, BC, DE, HL
hero_show:
	ld	a,(view_on)
	or	a
	ld	hl,HERO_Y * 256 + HERO_X
	jr	z,.put
	ld	hl,VIEW_HERO_Y * 256 + VIEW_HERO_X
.put:
	ld	(hero_attrs),hl		; x, y
	ld	hl,0
	ld	(hero_attrs + 2),hl
	xor	a
	ld	(hero_attrs + 4),a
	jr	hero_look
	ASSERT	HERO_X < 256 && VIEW_HERO_X < 256

; All of them off till the next field_sprites / view_sprites. Kills A, B, DE, HL
sprites_hide:
	ld	a,SPR_OFF
	ld	(hero_attrs + 3),a
	call	spr_begin
	jp	spr_end

anims:
anim_hero:	BBK_ANIM PAT_HERO, HERO_FRAMES, SPEED_HERO
anim_sit:	BBK_ANIM PAT_SIT, SIT_FRAMES, SPEED_SIT
anim_fight:	BBK_ANIM PAT_FIGHT, FIGHT_FRAMES, SPEED_FIGHT * 2	; every flash - the next frame
anim_mob:	BBK_ANIM PAT_MOB, MOB_FRAMES, SPEED_MOB
anim_items:				; in the order of MZ_*, from MZ_ITEMS
		BBK_ANIM PAT_TREASURE, TREASURE_FRAMES, SPEED_TREASURE
		BBK_ANIM PAT_SWORD, SWORD_FRAMES, SPEED_SWORD
		BBK_ANIM PAT_FOOD, FOOD_FRAMES, SPEED_FOOD
		BBK_ANIM PAT_PRISONER, PRISONER_FRAMES, SPEED_PRISONER
		BBK_ANIM PAT_CAP, CAP_FRAMES, SPEED_CAP
		BBK_ANIM PAT_CAP_EMPTY, CAP_EMPTY_FRAMES, SPEED_CAP
anim_hero_dot:	BBK_ANIM PAT_HERO_DOT, HERO_DOT_FRAMES, SPEED_VIEW
anim_mob_dot:	BBK_ANIM PAT_MOB_DOT, MOB_DOT_FRAMES, SPEED_VIEW
ANIMS		equ	($ - anims) / ANIM_SIZE

bob_table:	db	-1, 0, 1, 0	; px down, по кругу
BOB_STEPS	equ	$ - bob_table
	ASSERT	BOB_STEPS == 4		; степень двойки: and BOB_STEPS - 1
bob_timer:	db	SPEED_BOB
bob_step:	db	0
bob_y:		db	0		; now

attr_ptr:	dw	0		; next place in spr_attrs
spr_left:	db	0		; places left
spr_attrs:	block	SPR_POOL * 5, 0	; x, y, attr2, attr3, attr4
hero_attrs:	block	5, 0		; SPR_HERO
fight_attrs:	db	0, 0, 0, SPR_OFF, 0	; the next one: monster in a fight (or the hero, hero_attrs is the monster then)
		db	0, 0, 0, SPR_OFF, 0	; and the flash
