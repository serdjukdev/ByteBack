; Бой BYTE BACK: монстр дошёл до героя. Исход решён в начале, пока идёт драка - все стоят.
; The monster is pulled onto the hero, then both shake, flip and change places,
; the flash blinks over them. Lost: the monster alone is shown for a moment.
; Sword: always won, the sword is gone. No sword: longer, BBK_LUCK of 256.
; The hero sits: lost. Energy for a fight is taken at its start, not enough - lost.

BBK_LUCK		equ	64		; из 256: шанс победить без меча
BBK_FIGHT_SWORD		equ	50		; бой с мечом, кадров (50 = 1 секунда), 1..255
BBK_FIGHT_HANDS		equ	100		; бой без меча
BBK_FIGHT_SIT		equ	25		; монстр застал сидящего
BBK_FIGHT_LOST		equ	25		; проиграл: кадров виден один монстр, потом текст, 1..255
BBK_FIGHT_PULL		equ	4		; на столько пикселей за кадр монстра тянет к герою
BBK_COST_SWORD		equ	8		; энергии за бой с мечом
BBK_COST_HANDS		equ	16		; без меча

FIGHT_LOST		equ	#FF		; fight_won: over, the monster alone

; IX - monster, kept. Kills A, BC, DE, HL
fight_start:
	ld	(fight_mob),ix
	ld	a,(idle)
	cp	BBK_SIT
	ld	bc,BBK_FIGHT_SIT * 256 + 0	; B - frames, C - energy
	ld	d,0			; D - 1 won
	jr	z,.set
	ld	a,(carry)
	cp	MZ_SWORD
	ld	bc,BBK_FIGHT_SWORD * 256 + BBK_COST_SWORD
	ld	d,1
	jr	z,.set
	ld	bc,BBK_FIGHT_HANDS * 256 + BBK_COST_HANDS
	call	rnd
	cp	BBK_LUCK
	jr	c,.set
	ld	d,0
.set:
	ld	a,(energy)
	sub	c
	jr	z,.out
	jr	nc,.enough
.out:
	xor	a
	ld	d,a			; no energy left: lost
.enough:
	ld	(energy),a
	ld	a,b
	ld	(fight_left),a
	ld	a,d
	ld	(fight_won),a
	call	fight_calm
	call	energy_show
	ld	a,FX_FIGHT		; till the next one
	jp	fx_play

; Once a frame instead of the hero and monsters. Kills all but IY
fight_frame:
	ld	hl,fight_left
	dec	(hl)
	jr	z,.over
	call	anims_frame
	jp	hero_look
.over:
	ld	a,(fight_won)
	dec	a
	jr	z,.won
	inc	a
	jr	z,.lost
	xor	a			; the monster has been shown
	ld	(result),a
	ret
.lost:
	dec	a
	ld	(fight_won),a		; FIGHT_LOST
	ld	a,BBK_FIGHT_LOST
	ld	(fight_left),a
	call	fight_calm
	ld	a,FX_DEAD
	call	fx_play
	jp	hero_look
.won:
	ld	a,SPR_OFF
	ld	(fight_attrs + 3),a
	ld	(fight_attrs + 5 + 3),a
	call	hero_show		; as he was
	ld	a,FX_WON
	call	fx_play
	ld	ix,(fight_mob)
	ld	(ix + MOB_ON),0
	ld	e,(ix + MOB_X)
	ld	d,(ix + MOB_Y)
	call	cell_addr
	res	MZ_MOB_BIT,(hl)
	call	Score.kill		; before the sword is spent
	ld	a,(carry)
	cp	MZ_SWORD
	ret	nz
	xor	a			; the sword is spent
	ld	(carry),a
	jp	carry_show

; Both stand still, no flash; the next shake as soon as they are together.
; Kills A, BC, HL
fight_calm:
	ld	hl,fight_timer
	ld	(hl),1
	ld	b,fight_calm_end - fight_timer - 1
	xor	a
.clear:
	inc	hl
	ld	(hl),a
	djnz	.clear
	ret

; From mobs_frame while a fight goes on: IX - monster, DE, C - its sprite x, y.
; OUT: Z - it is the one that fights, its place is taken. Kills A
fight_place:
	ld	a,(fight_mob)
	cp	ixl
	ret	nz
	ld	a,(fight_mob + 1)
	cp	ixh
	ret	nz
	ld	a,e
	sub	HERO_X
	ld	(fight_dx),a
	ld	a,c
	sub	HERO_Y
	ld	(fight_dy),a
	xor	a
	ret

; Once a frame in a fight, from hero_look: the sprites of both and the flash.
; ~2000 T. Kills A, BC, DE, HL
fight_look:
	ld	a,(fight_won)
	inc	a
	jr	nz,.goes
	ld	a,SPR_OFF		; lost: the hero and the flash off
	ld	(hero_attrs + 3),a
	ld	(fight_attrs + 5 + 3),a
	ld	de,fight_attrs
	jp	.mob
.goes:
	ld	hl,fight_dx
	call	fight_pull
	ld	b,a
	inc	hl			; fight_dy
	call	fight_pull
	or	b
	jr	nz,.show		; not together yet
	ld	hl,fight_timer
	dec	(hl)
	jr	nz,.show
	ld	(hl),SPEED_FIGHT
	inc	hl			; fight_flash
	ld	a,(hl)
	xor	1
	ld	(hl),a
	ld	de,fight_mix
	ld	b,3
.random:
	call	rnd
	and	3
	add	a,a
	sub	3			; -3, -1, 1, 3
	ld	(de),a
	inc	de
	ld	a,l
	and	3
	add	a,a
	sub	3
	ld	(de),a
	inc	de
	ld	a,h
	and	%00001100		; attr2: mirror x, y
	ld	(de),a
	inc	de
	djnz	.random
	ld	a,l
	and	%00010000
	ld	(fight_top),a
.show:
	ld	a,(fight_flash)
	or	a
	ld	a,SPR_OFF
	jr	z,.no_flash
	ld	hl,fight_mix + 6
	ld	de,fight_attrs + 5
	ld	bc,HERO_X * 256 + HERO_Y
	ld	a,(anim_fight + ANIM_PAT)
	call	.put
	jr	.hero
.no_flash:
	ld	(fight_attrs + 5 + 3),a
.hero:
	ld	a,(fight_top)
	or	a
	ld	de,hero_attrs
	jr	z,.hero_place
	ld	de,fight_attrs		; over the monster
.hero_place:
	ld	a,(idle)
	cp	BBK_SIT
	ld	a,(anim_sit + ANIM_PAT)
	jr	z,.hero_pic
	ld	a,(anim_hero + ANIM_PAT)
.hero_pic:
	ld	hl,fight_mix
	ld	bc,HERO_X * 256 + HERO_Y
	call	.put
	ld	a,(fight_top)
	or	a
	ld	de,fight_attrs
	jr	z,.mob
	ld	de,hero_attrs
.mob:
	ld	a,(fight_dx)
	add	a,HERO_X
	ld	b,a
	ld	a,(fight_dy)
	add	a,HERO_Y
	ld	c,a
	ld	hl,fight_mix + 3
	ld	a,(anim_mob + ANIM_PAT)
; A - pattern, B, C - x, y, HL - its 3 bytes of fight_mix, DE - attributes
.put:
	push	af
	ld	a,(hl)
	inc	hl
	add	a,b
	ld	(de),a
	inc	de
	ld	a,(hl)
	inc	hl
	add	a,c
	ld	(de),a
	inc	de
	ld	a,(hl)
	ld	(de),a
	inc	de
	pop	af
	or	SPR_ON
	ld	(de),a
	inc	de
	xor	a
	ld	(de),a
	ret

; (HL) - signed px, nearer to 0 by BBK_FIGHT_PULL. OUT: A - the same
fight_pull:
	ld	a,(hl)
	bit	7,a
	jr	nz,.minus
	sub	BBK_FIGHT_PULL
	jr	nc,.set
	xor	a			; arrived
.set:
	ld	(hl),a
	ret
.minus:
	add	a,BBK_FIGHT_PULL
	jr	nc,.set
	xor	a
	jr	.set

fight_left:	db	0		; frames to the end of the fight, 0 = no fight
fight_won:	db	0		; 1 = the hero wins it, 0 = loses, FIGHT_LOST
fight_mob:	dw	0		; the monster
fight_dx:	db	0		; } from the hero to it, px, signed
fight_dy:	db	0		; }
fight_timer:	db	1		; } frames to the next shake; fight_calm clears from here
fight_flash:	db	0		; } 1 = the flash is seen
fight_top:	db	0		; } not 0 = the hero is over the monster
fight_mix:	block	3 * 3, 0	; } hero, monster, flash: shift x, y, attr2 (mirrors)
fight_calm_end:
