; Генератор лабиринта BYTE BACK: обход в глубину, кольца, комнаты старта и сокровища.
; Maze 64x64 cells, no edges: x and y wrap (and 63). Node = cell with odd x, y:
; 32x32 nodes, D = y, E = x (0..31); walls between them. A node step = 2 moves.
; Works in BBK_MAP_PAGE (SLOT_3). Directions DIR_*: opposite = xor 2.

; Сколько стен пробить и как далеко сокровище - по сложности: code/byteback/difficulty.asm
BBK_LOOPS_STEP		equ	4		; на сколько меньше стен, если места для сокровища не нашлось

; Сколько жуков (паяльников столько же), батареек и лампочек - тоже по сложности

BBK_MAP			equ	#6000		; cells, 64 * 64, MZ_*
BBK_STEPS		equ	#7000		; node: steps from the start room, STEPS_NONE = not reached; in the game - path.asm
BBK_DIRS		equ	#7400		; node: way back while carving, BACK_*; in the game - path.asm
BBK_QUEUE		equ	#7800		; nodes of the wave, 1024 * 2 bytes
	ASSERT	BBK_DIRS == BBK_STEPS + #400	; node_dirs: set 2,h

; Names in the code are the roles, what the player sees: treasure - the lost
; byte, sword - soldering iron, food - battery, prisoner - lamp, mob - bug,
; start - socket, wall - chip, floor - board.
MZ_WALL		equ	0
MZ_FLOOR		equ	1
MZ_START		equ	2		; centre of the start room; floor and this can be walked
MZ_ITEMS		equ	3		; from here: taken by a push, not walked
MZ_TREASURE		equ	3
MZ_SWORD		equ	4
MZ_FOOD			equ	5
MZ_PRISONER		equ	6
MZ_CAP			equ	7		; capacitor: pushed, but stays (capacitor.asm)
MZ_CAP_EMPTY		equ	8		; the same, not charged yet
MZ_PATH_PIC		equ	9		; not a cell: 8x8 picture of floor + MZ_PATHS (view)
MZ_TYPE			equ	#0F		; cell without the marks below
MZ_ON_FLOOR_BIT		equ	4
MZ_ON_FLOOR		equ	1 << MZ_ON_FLOOR_BIT	; + item: lies on the floor (treasure room), others - in a wall
MZ_PATH_A		equ	#20		; + floor: the way a prisoner shows, two ways at once
MZ_PATH_B		equ	#40
MZ_PATHS		equ	MZ_PATH_A | MZ_PATH_B
MZ_MOB_BIT		equ	7
MZ_MOB			equ	1 << MZ_MOB_BIT	; + floor: a monster stands here or comes
DIR_UP			equ	0
DIR_RIGHT		equ	1
DIR_DOWN		equ	2
DIR_LEFT		equ	3
BACK_FREE		equ	0		; node not carved yet; 1..4 = DIR_* + 1
BACK_FIRST		equ	5		; first node: carving ends here
STEPS_NONE		equ	#FF
STEPS_MAX		equ	#FE		; steps stop growing here

; New maze by (seed): the same seed and difficulty - the same maze, things and
; places of the mobs, so nothing else may call rnd before mobs_place. OUT: start_cell, treasure_at, treasure_steps.
; No place for the treasure: again with fewer loops. Kills all but IX, IY
build:
	call	Difficulty.params
	ld	a,(hl)
	ld	(loops_now),a
	inc	hl
	ld	a,(hl)
	ld	(min_steps),a
	inc	hl
	ld	de,mob_count
	ld	bc,4
	ldir				; mob_count, food_count, lamp_count, cap_count
.again:
	call	carve
	call	open_loops
	call	start_room
	call	wave
	call	treasure_room
	jr	c,place_items
	ld	a,(loops_now)
	sub	BBK_LOOPS_STEP
	jr	nc,.set
	xor	a
.set:
	ld	(loops_now),a
	jr	.again

; Swords, food, prisoners, capacitors into closed walls between two nodes: a passage on both sides.
; Kills A, BC, DE, HL
place_items:
	ld	a,(mob_count)		; a sword for every monster
	ld	b,a
	ld	a,MZ_SWORD
	call	.put
	ld	a,(food_count)
	ld	b,a
	ld	a,MZ_FOOD
	call	.put
	ld	a,(lamp_count)
	ld	b,a
	ld	a,MZ_PRISONER
	call	.put
	jp	Capacitor.place		; far from each other
; A - MZ_*, B - how many, not 0
.put:
	ld	(.type + 1),a
.next:
	call	rnd_node
	call	rnd
	and	3
	ld	c,a
	call	wall_cell
	ld	a,(hl)
	or	a			; MZ_WALL
	jr	nz,.next		; open or taken
.type:	ld	(hl),0			; patched
	djnz	.next
	ret

; Depth first: a random way while there is one, then back. Every node gets
; reached, so all the maze is one piece. Kills A, BC, DE, HL
carve:
	ld	hl,BBK_MAP
	ld	de,BBK_MAP + 1
	ld	bc,64 * 64 - 1
	ld	(hl),MZ_WALL
	ldir
	ld	hl,BBK_DIRS
	ld	de,BBK_DIRS + 1
	ld	bc,32 * 32 - 1
	ld	(hl),BACK_FREE
	ldir
	call	rnd_node
	ld	b,BACK_FIRST
.enter:					; DE - new node, B - its way back
	call	node_dirs
	ld	(hl),b
	call	node_cell
	ld	(hl),MZ_FLOOR
.look:
	call	rnd
	ld	b,1			; try the 4 ways clockwise or back
	bit	2,a
	jr	z,.turn_set
	ld	b,3
.turn_set:
	and	3
	ld	c,a			; first way
	ld	a,b
	ld	(.turn + 1),a
	ld	b,4
.try:
	push	de
	call	step_node
	call	node_dirs
	ld	a,(hl)
	or	a			; BACK_FREE
	jr	z,.free
	pop	de
	ld	a,c
.turn:	add	a,1			; patched: 1 / 3
	and	3
	ld	c,a
	djnz	.try
	call	node_dirs		; dead end: back
	ld	a,(hl)
	cp	BACK_FIRST
	ret	z
	dec	a
	ld	c,a
	call	step_node
	jr	.look
.free:
	pop	hl			; HL = old node, DE = new
	push	de
	ex	de,hl
	call	wall_cell
	ld	(hl),MZ_FLOOR
	pop	de
	ld	a,c
	xor	2
	inc	a
	ld	b,a			; way back
	jr	.enter

; (loops_now) random walls opened. Kills A, BC, DE, HL
open_loops:
	ld	a,(loops_now)
	or	a
	ret	z
	ld	b,a
.next:
	call	rnd_node
	call	rnd
	and	3
	ld	c,a
	call	wall_cell
	ld	a,(hl)
	or	a			; MZ_WALL
	jr	nz,.next		; open already
	ld	(hl),MZ_FLOOR
	djnz	.next
	ret

; Random room 3x3 for the start. OUT: start_node, start_cell (its centre)
start_room:
	call	rnd_node
	ld	(start_node),de
	call	stamp_room
	ld	(start_cell),de
	call	cell_addr
	ld	(hl),MZ_START
	ret

; Floor 3x3 over the nodes (D, E) .. (D + 1, E + 1). OUT: DE - its centre, cell.
; Kills A, BC, HL
stamp_room:
	call	node_to_cell
	ld	b,3
.row:
	push	bc
	push	de
	ld	b,3
	ld	c,DIR_RIGHT
.cell:
	call	cell_addr
	ld	(hl),MZ_FLOOR
	call	step_cell
	djnz	.cell
	pop	de
	ld	c,DIR_DOWN
	call	step_cell
	pop	bc
	djnz	.row
	ld	a,d			; 3 rows below the top -> centre
	sub	2
	and	63
	ld	d,a
	ld	c,DIR_RIGHT
	jp	step_cell

; Steps from the start room to every node (BBK_STEPS). Kills A, BC, DE, HL
wave:
	ld	hl,BBK_STEPS
	ld	de,BBK_STEPS + 1
	ld	bc,32 * 32 - 1
	ld	(hl),STEPS_NONE
	ldir
	ld	hl,BBK_QUEUE
	ld	(wave_rd),hl
	ld	(wave_wr),hl
	ld	de,(start_node)
	ld	bc,DIR_RIGHT		; B = 0 steps: the 4 nodes of the room
	call	.reach
	call	step_node
	call	.reach
	inc	c			; down
	call	step_node
	call	.reach
	inc	c			; left
	call	step_node
	call	.reach
.loop:
	ld	hl,(wave_rd)
	ld	de,(wave_wr)
	or	a
	sbc	hl,de
	ret	z			; queue empty
	ld	hl,(wave_rd)
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	(wave_rd),hl
	call	node_steps
	ld	a,(hl)
	cp	STEPS_MAX
	jr	nc,.max
	inc	a
.max:
	ld	b,a
	ld	c,DIR_UP
.dir:
	call	wall_cell
	ld	a,(hl)
	cp	MZ_FLOOR
	jr	nz,.closed
	push	de
	call	step_node
	call	.reach
	pop	de
.closed:
	inc	c
	bit	2,c
	jr	z,.dir
	jr	.loop
; DE - node, B - steps: into the queue if not reached yet. Kills A, HL
.reach:
	call	node_steps
	ld	a,(hl)
	inc	a			; STEPS_NONE
	ret	nz
	ld	(hl),b
; DE - node: to the end of the queue. Kills HL
queue_put:
	ld	hl,(wave_wr)
	ld	(hl),e
	inc	hl
	ld	(hl),d
	inc	hl
	ld	(wave_wr),hl
	ret

; Random room 3x3, all 4 nodes reached and min_steps - 1 away at least,
; treasure in its centre. OUT: CF = 1 done, 0 - no such place.
; Cutting it later cannot make the way to it shorter. Kills A, BC, DE, HL
treasure_room:
	ld	hl,#FFFF
	call	scan_rooms		; to the end: scan_left = #FFFF - count
	ld	hl,(scan_left)
	ld	a,h
	cpl
	ld	h,a
	ld	a,l
	cpl
	ld	l,a
	or	h
	ret	z			; none, CF = 0
	ex	de,hl			; DE = count
	call	rnd
	ld	a,h
	and	3
	ld	h,a			; 0..1023
	or	a
.mod:
	sbc	hl,de
	jr	nc,.mod
	add	hl,de			; 0..count - 1
	call	scan_rooms
	call	room_steps
	dec	a
	ld	(treasure_steps),a
	call	stamp_room
	ld	(treasure_at),de
	call	cell_addr
	ld	(hl),MZ_TREASURE | MZ_ON_FLOOR
	scf
	ret

; IN: HL - how many places to skip. OUT: DE - node of the next one, CF = 1;
; CF = 0 - fewer of them. Kills A, BC, HL
scan_rooms:
	ld	(scan_left),hl
	ld	de,0
.node:
	call	room_steps
	ld	hl,min_steps
	cp	(hl)
	jr	c,.next
	ld	hl,(scan_left)
	ld	a,h
	or	l
	scf
	ret	z
	dec	hl
	ld	(scan_left),hl
.next:
	inc	e
	bit	5,e
	jr	z,.node
	ld	e,0
	inc	d
	bit	5,d
	jr	z,.node
	or	a
	ret

; DE - node of a room. OUT: A - steps to its nearest node + 1, 0 - one of the
; 4 nodes is not reached. DE kept. Kills BC, HL
room_steps:
	push	de
	ld	b,#FF
	ld	c,DIR_RIGHT
	call	.node
	call	step_node
	call	.node
	inc	c			; down
	call	step_node
	call	.node
	inc	c			; left
	call	step_node
	call	.node
	pop	de
	ld	a,b
	ret
.node:
	call	node_steps
	ld	a,(hl)
	inc	a			; STEPS_NONE -> 0
	cp	b
	ret	nc
	ld	b,a
	ret

; --- addresses and steps; all keep BC ---

; DE - node. OUT: HL - its byte in BBK_STEPS. Kills A
node_steps:
	ld	a,d
	rrca
	rrca
	rrca				; D * 32
	ld	h,a
	and	#E0
	or	e
	ld	l,a
	ld	a,h
	and	3
	or	high BBK_STEPS
	ld	h,a
	ret

; The same in BBK_DIRS
node_dirs:
	call	node_steps
	set	2,h
	ret

; D, E - cell y, x (0..63). OUT: HL - its byte in BBK_MAP. Kills A
cell_addr:
	ld	a,d
	rrca
	rrca				; D * 64
	ld	h,a
	and	#C0
	or	e
	ld	l,a
	ld	a,h
	and	#0F
	or	high BBK_MAP
	ld	h,a
	ret

; DE - node. OUT: DE - its cell. Kills A
node_to_cell:
	ld	a,d
	add	a,a
	inc	a
	ld	d,a
	ld	a,e
	add	a,a
	inc	a
	ld	e,a
	ret

; DE - node, kept. OUT: HL - its cell in BBK_MAP. Kills A
node_cell:
	push	de
	call	node_to_cell
	call	cell_addr
	pop	de
	ret

; DE - node, kept, C - DIR_*. OUT: HL - cell between it and the next node. Kills A
wall_cell:
	push	de
	call	node_to_cell
	call	step_cell
	call	cell_addr
	pop	de
	ret

; DE - node, C - DIR_*. OUT: DE - the next node. Kills A
step_node:
	call	step_cell
	ld	a,d
	and	31
	ld	d,a
	ld	a,e
	and	31
	ld	e,a
	ret

; DE - cell, C - DIR_*. OUT: DE - the next cell. Kills A
step_cell:
	ld	a,c
	or	a
	jr	z,.up
	dec	a
	jr	z,.right
	dec	a
	jr	z,.down
	dec	e
	jr	.x
.right:
	inc	e
.x:
	ld	a,e
	and	63
	ld	e,a
	ret
.up:
	dec	d
	jr	.y
.down:
	inc	d
.y:
	ld	a,d
	and	63
	ld	d,a
	ret

; --- random: xorshift 16 bit, never 0 ---

; Seed: refresh register and game frames, other at every start. Kills A, HL
rnd_init:
	ld	a,r
	ld	l,a
	ld	a,(frame_tick)
	ld	h,a
	or	l
	jr	nz,.set
	inc	l
.set:
	ld	(seed),hl
	ret

; OUT: HL - random 1..#FFFF, A = H
rnd:
	ld	hl,(seed)
	ld	a,h
	rra
	ld	a,l
	rra
	xor	h
	ld	h,a
	ld	a,l
	rra
	ld	a,h
	rra
	xor	l
	ld	l,a
	xor	h
	ld	h,a
	ld	(seed),hl
	ret

; OUT: DE - random node. Kills A, HL
rnd_node:
	call	rnd
	and	31
	ld	d,a
	ld	a,l
	and	31
	ld	e,a
	ret

seed:		dw	1
loops_now:	db	0		; walls to open in this try
min_steps:	db	0		; room_steps of the treasure room at least: nodes + 1
mob_count:	db	0		; } this game, from Difficulty.table, in this order:
food_count:	db	0		; } monsters (the rest of mobs are off), food,
lamp_count:	db	0		; } prisoners,
cap_count:	db	0		; } capacitors
start_node:	dw	0		; top left node of the start room (x, y)
start_cell:	dw	0		; centre of the start room: x, y
treasure_at:	dw	0		; where the treasure lies now; not used while he carries it
treasure_steps:	db	0		; node steps between the rooms, up to STEPS_MAX
scan_left:	dw	0
wave_rd:	dw	0		; queue: next node to read
wave_wr:	dw	0		; next free place
