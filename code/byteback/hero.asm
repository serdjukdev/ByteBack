; Герой BYTE BACK: ходьба по клеткам, предметы, энергия, победа на старте.
; He walks from cell to cell; the window moves, his sprite stands still.
; Items are taken by a push: he stands and a key is pressed towards them.

BBK_SPEED		equ	3		; пикселей за кадр: 1, 2, 3, 4, 6 или 8
BBK_ENERGY_MAX		equ	224		; полная энергия = длина полосы в пикселях
BBK_ENERGY_MOVES	equ	336		; на сколько ходов хватает полной полосы, больше BBK_ENERGY_MAX
BBK_FOOD_ENERGY		equ	72		; сколько энергии (пикселей полосы) даёт еда
ENERGY_STEP		equ	BBK_ENERGY_MAX * 256 / BBK_ENERGY_MOVES	; energy a move, 1/256
	ASSERT	ENERGY_STEP >= 1 && ENERGY_STEP < 256

BBK_SIT			equ	250		; кадров стоит без дела, потом садится (50 = 1 секунда), 1..255

	ASSERT	BBK_CELL % BBK_SPEED == 0 && BBK_SPEED <= 8	; 8: one new strip a frame at most

; Hero into the start room, standing, nothing in his hands, full of energy.
; Kills A, BC, DE, HL
hero_start:
	ld	hl,(start_cell)
	ld	(hero_cell),hl
	xor	a
	ld	(walk_left),a
	ld	(use_lock),a
	ld	(carry),a
	ld	(idle),a
	ld	(hero_walks),a
	ld	(fight_left),a
	ld	a,BBK_ENERGY_MAX
	ld	(energy),a
	ld	a,255
	ld	(energy_frac),a
	call	energy_show
	call	carry_show
	jp	hero_show

; Once a frame after Input.scan: a step goes on; done - the next one at once
; while a key is held. Kills A, BC, DE, HL
hero_frame:
	ld	hl,use_lock
	ld	a,(Input.state)
	and	(hl)
	ld	(hl),a			; a released key takes items again
	ld	a,(walk_left)
	or	a
	jr	nz,.step
	call	.choose
	jr	nc,.stand
	call	stand_up
	ld	(hero_cell),de		; his cell = where he goes
	ld	(use_lock),a		; A = 0 (stand_up): a held key takes items in the new cell
	ld	a,c
	ld	(walk_dir),a
	call	spend
	ld	hl,step_fx
	ld	a,(hl)
	xor	FX_STEP_1 ^ FX_STEP_2	; the other foot
	ld	(hl),a
	call	fx_play
	ld	a,BBK_CELL
.step:
	sub	BBK_SPEED
	ld	(walk_left),a
	ld	a,1
	ld	(hero_walks),a
	ld	a,(walk_dir)
	call	window_move
	ld	a,(walk_left)
	or	a
	ret	nz
	ld	a,(carry)		; arrived: home with the treasure?
	cp	MZ_TREASURE
	ret	nz
	ld	hl,(hero_cell)
	ld	de,(start_cell)
	or	a
	sbc	hl,de
	ret	nz
	ld	a,1			; won
	ld	(result),a
	ret

.stand:
	xor	a
	ld	(hero_walks),a
	ld	a,(Input.state)
	and	Input.ACT_UP | Input.ACT_RIGHT | Input.ACT_DOWN | Input.ACT_LEFT
	jp	nz,stand_up		; pushes something: not idle
	jr	idle_tick

; Held keys: a turn first, then straight on, then back.
; OUT: CF = 1 - C = DIR_*, DE = next cell; CF = 0 - stands
.choose:
	ld	a,(walk_dir)
	xor	1
	call	.try
	ret	c
	ld	a,(walk_dir)
	xor	3
	call	.try
	ret	c
	ld	a,(walk_dir)
	call	.try
	ret	c
	ld	a,(walk_dir)
	xor	2
; A - DIR_*: its key is held and the cell there is free -> CF = 1, C, DE.
; An item there: used, once a press in one cell, CF = 0
.try:
	ld	c,a
	ld	hl,walk_keys
	add	hl,a
	ld	b,(hl)
	ld	a,(Input.state)
	and	b
	ret	z			; CF = 0
	ld	de,(hero_cell)
	call	step_cell
	call	cell_addr
	ld	a,(hl)
	and	MZ_TYPE			; into a monster: the fight starts by itself
	cp	MZ_ITEMS
	jr	nc,.use
	cp	MZ_FLOOR		; wall: CF = 1
	ccf
	ret
.use:
	ld	a,(use_lock)
	and	b
	ret	nz			; this press took one already, CF = 0
	ld	a,(use_lock)
	or	b
	ld	(use_lock),a
	call	use_item
	or	a
	ret

; One more frame without moving, BBK_SIT of them - sits down. Kills A, DE, HL
idle_tick:
	ld	hl,idle
	ld	a,(hl)
	cp	BBK_SIT
	ret	z			; sits already
	inc	(hl)
	cp	BBK_SIT - 1
	ret	nz
	ld	a,FX_SLEEP		; sits down now
	jp	fx_play

; Not idle any more, on his feet. Kills A
stand_up:
	xor	a
	ld	(idle),a
	ret

; Hero pushes an item: food is eaten, sword / treasure taken or swapped with
; the one in his hands, a prisoner shows the way and is gone. HL - its cell in BBK_MAP, DE - cell, C - DIR_* to it. Kills all but IX, IY
use_item:
	ld	a,c
	ld	(Score.take_dir),a	; for the map of the route
	ld	a,(hl)
	and	MZ_TYPE
	cp	MZ_PRISONER
	jr	nz,.item
	ld	a,FX_LAMP
	ld	(use_sound),a
	push	hl
	call	path_ask
	pop	hl
	jp	.empty
.item:
	cp	MZ_CAP
	jp	nc,Capacitor.use	; charged or not, it stays
	cp	MZ_TREASURE
	ld	b,FX_BYTE
	jr	z,.sound
	cp	MZ_FOOD
	ld	b,FX_FOOD
	jr	z,.sound
	ld	b,FX_TAKE
.sound:
	ld	a,b
	ld	(use_sound),a
	ld	a,(hl)
	and	MZ_TYPE
	cp	MZ_FOOD
	jr	z,.food
	ld	c,a
	ld	a,(carry)
	cp	c
	ret	z			; the same already
	ld	b,a
	ld	a,c
	ld	(carry),a
	ld	a,b
	or	a
	jr	z,.empty
	cp	MZ_TREASURE		; swap: the old one stays here
	jr	nz,.put
	ld	(treasure_at),de
	jr	.put
.food:
	ld	a,(energy)
	cp	BBK_ENERGY_MAX
	ret	z			; full: the food stays
	add	a,BBK_FOOD_ENERGY
	jr	c,.full
	cp	BBK_ENERGY_MAX
	jr	c,.eat
.full:
	ld	a,BBK_ENERGY_MAX
.eat:
	ld	(energy),a
.empty:
	ld	a,MZ_WALL		; a wall again, in the treasure room - floor
	bit	MZ_ON_FLOOR_BIT,(hl)
	ld	(hl),a
	jr	z,.done
	ld	(hl),MZ_FLOOR
	jr	.done
.put:
	ld	b,a
	ld	a,(hl)
	and	MZ_ON_FLOOR		; what is under the item stays
	or	b
	ld	(hl),a
.done:
	call	carry_show
	call	energy_show
	ld	a,(use_sound)
	call	Score.take		; to the log of the route
	jp	fx_play

; A step costs energy; none left - lost. Kills A, BC, DE, HL
spend:
	call	Score.move
	ld	hl,energy_frac
	ld	a,(hl)
	sub	ENERGY_STEP
	ld	(hl),a
	ret	nc
	ld	hl,energy
	dec	(hl)
	jp	nz,energy_show
	ld	a,1
	ld	(starved),a
	xor	a			; lost
	ld	(result),a
	jp	energy_show

walk_keys:	db	Input.ACT_UP, Input.ACT_RIGHT, Input.ACT_DOWN, Input.ACT_LEFT	; by DIR_*
hero_cell:	dw	0		; x, y; walking - the cell he goes to
walk_dir:	db	0		; DIR_* of the last step
walk_left:	db	0		; px to the end of the step, 0 = stands
use_lock:	db	0		; Input.ACT_* took an item: no other till released or the next step
use_sound:	db	0		; FX_* of the item being taken
step_fx:	db	FX_STEP_1	; FX_STEP_1 or FX_STEP_2
hero_walks:	db	0		; 1 = walks now: his picture moves
idle:		db	0		; frames he stands with no key, BBK_SIT = he sits
carry:		db	0		; in his hands: 0, MZ_SWORD, MZ_TREASURE
energy:		db	0		; 0..BBK_ENERGY_MAX
energy_frac:	db	0		; its 1/256 parts
