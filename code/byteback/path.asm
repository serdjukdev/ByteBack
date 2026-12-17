; Путь от пленника BYTE BACK: волна от цели, жёлтый фон клеток растёт от героя, через время
; стирается от своего начала к концу.
; Goal = the treasure where it lies now; it is in his hands - the start room.
; Two ways at once: the new one (path_state: WAVE from the goal, READY, MARK the
; cells, SHOW) and the old one, being wiped. A third asked: the rest of the old
; one goes fast, while the wave looks for the third, then the second is the old. Each has its bit in BBK_MAP and its list
; of cells, so cells of both stay yellow till the last of them is gone.
; A cell changes only its attributes. Uses BBK_DIRS (way to the goal) and
; BBK_QUEUE; the lists lie in BBK_STEPS: all free after the maze is made.

BBK_PATH_TIME		equ	500		; сколько виден путь, кадров (50 = 1 секунда), с начала рисования
BBK_PATH_STEP		equ	2		; путь растёт от героя: кадров на клетку, 1 - быстрее всего
BBK_WIPE_STEP		equ	1		; путь стирается от начала: кадров на клетку, 1 - быстрее всего
BBK_WIPE_FAST		equ	8		; спросили третьего: остаток самого старого пути - клеток за кадр
ATTR_PATH		equ	PAPER_YELLOW + INK_BLUE	; цвет клеток пути
BBK_WAVE_NODES		equ	32		; волна: узлов за кадр, весь лабиринт - 1024

PATH_IDLE		equ	0
PATH_WAVE		equ	1
PATH_READY		equ	2		; found, waits till the list is free
PATH_MARK		equ	3
PATH_SHOW		equ	4

BBK_PATH_LIST		equ	BBK_STEPS	; way MZ_PATH_A: cells x, y; MZ_PATH_B: + 512
	ASSERT	BBK_PATH_TIME / BBK_PATH_STEP < 255	; cells in a list, counted in a byte

WAY_NONE		equ	#FF		; BBK_DIRS: not reached; 0..3 = DIR_* to the goal
WAY_LAST_BIT		equ	2		; the goal is next to this node
WAY_LAST		equ	1 << WAY_LAST_BIT

; New maze: no ways. Kills A
path_reset:
	xor	a
	ld	(path_state),a
	ld	(path_again),a
	ld	(old_count),a
	ld	(new_count),a
	ld	(paint_new),a
	ld	(paint_count),a
	ld	a,MZ_PATH_A
	ld	(new_mask),a
	ret

; The hero stands at a prisoner: show the way from here. Kills A, HL
path_ask:
	ld	hl,(hero_cell)		; next to a prisoner - always a node
	srl	l
	srl	h
	ld	(path_from),hl
	ld	a,1
	ld	(path_again),a
	ret

; Once a frame, not in a fight. Worst: wave, ~2200 T * BBK_WAVE_NODES.
; Kills A, BC, DE, HL
path_frame:
	call	path_wipe
	ld	a,(path_again)
	or	a
	jr	z,.run
	xor	a
	ld	(path_again),a
	ld	a,(new_count)
	or	a
	jr	z,.begin		; nothing is shown
	ld	a,(old_count)
	or	a
	jr	nz,.hurry
	call	path_old
	jr	.begin
.hurry:
	ld	a,BBK_WIPE_FAST
	ld	(wipe_cells),a
	ld	a,1
	ld	(old_wait),a
.begin:
	ld	hl,BBK_DIRS
	ld	de,BBK_DIRS + 1
	ld	bc,32 * 32 - 1
	ld	(hl),WAY_NONE
	ldir
	ld	hl,BBK_QUEUE
	ld	(wave_rd),hl
	ld	(wave_wr),hl
	ld	a,PATH_WAVE
	ld	(path_state),a
	ld	hl,(start_cell)
	ld	a,(carry)
	cp	MZ_TREASURE
	jp	z,path_goal
	ld	hl,(treasure_at)
	jp	path_goal

.run:
	ld	a,(path_state)
	or	a
	ret	z
	dec	a
	jr	z,.wave
	dec	a
	jp	z,.ready
	ld	b,a			; 1 - PATH_MARK, 2 - PATH_SHOW: time goes
	ld	hl,(path_left)
	dec	hl
	ld	a,h
	or	l
	jr	z,.over
	ld	(path_left),hl
	dec	b
	ret	nz
	jp	.mark
.over:					; the far end may be not drawn yet
	ld	a,(old_count)
	or	a
	ret	nz			; the old one first, again next frame
	jp	path_old

.wave:
	ld	b,BBK_WAVE_NODES
.node:
	push	bc
	ld	hl,(wave_rd)
	ld	de,(wave_wr)
	or	a
	sbc	hl,de
	jr	z,.none			; never: all nodes are one piece
	add	hl,de
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	(wave_rd),hl
	ld	hl,(path_from)
	or	a
	sbc	hl,de
	jr	z,.reached
	ld	c,DIR_UP
.dir:
	call	wall_cell
	ld	a,(hl)
	and	MZ_TYPE
	cp	MZ_FLOOR
	jr	nz,.closed
	push	de
	call	step_node
	ld	a,c
	xor	2
	ld	b,a			; way back = to the goal
	call	path_reach
	pop	de
.closed:
	inc	c
	bit	2,c
	jr	z,.dir
	pop	bc
	djnz	.node
	ret
.none:
	pop	bc
	xor	a			; PATH_IDLE
	ld	(path_state),a
	ret
.reached:
	pop	bc
	ld	(path_node),de
	ld	a,PATH_READY
	ld	(path_state),a
.ready:
	ld	a,(new_count)
	or	a
	jr	z,.first
	ld	a,(old_count)		; the one before is still shown
	or	a
	ret	nz
	call	path_old
.first:
	ld	hl,BBK_PATH_TIME
	ld	(path_left),hl
	call	new_list
	ld	(new_ptr),hl
	xor	a
	ld	(new_count),a
	ld	(path_half),a
	inc	a
	ld	(path_wait),a
	ld	a,PATH_MARK
	ld	(path_state),a
	ret

.mark:
	ld	hl,path_wait
	dec	(hl)
	ret	nz
	ld	(hl),BBK_PATH_STEP
	ld	de,(path_node)
	ld	hl,path_half
	ld	a,(hl)
	xor	1
	ld	(hl),a
	jr	z,.between
	call	node_to_cell
	jr	.cell
.between:
	call	node_dirs
	ld	a,(hl)
	ld	c,a
	res	WAY_LAST_BIT,c
	bit	WAY_LAST_BIT,a
	jr	z,.next
	ld	a,PATH_SHOW		; room: middle of its side; item: not marked
	ld	(path_state),a
	jr	.move
.next:
	push	de
	call	step_node
	ld	(path_node),de
	pop	de
.move:
	call	node_to_cell
	call	step_cell
.cell:					; DE - cell: marked if it is floor
	call	cell_addr
	ld	a,(hl)
	and	MZ_TYPE
	cp	MZ_FLOOR
	ret	nz
	ld	a,(new_mask)
	or	(hl)
	ld	(hl),a
	ld	hl,(new_ptr)
	ld	(hl),e
	inc	hl
	ld	(hl),d
	inc	hl
	ld	(new_ptr),hl
	ld	hl,new_count
	inc	(hl)
	ld	(paint_new + 1),de
	ld	a,1
	ld	(paint_new),a
	ret

; The new way becomes the old one: will be wiped; its place is free for the
; next. Only when old_count = 0. Kills A, HL
path_old:
	call	new_list
	ld	(old_ptr),hl
	ld	a,(new_count)
	ld	(old_count),a
	ld	a,1
	ld	(old_wait),a
	ld	(wipe_cells),a
	ld	a,(new_mask)
	ld	(old_mask),a
	xor	MZ_PATHS
	ld	(new_mask),a
	xor	a			; PATH_IDLE
	ld	(path_state),a
	ld	(new_count),a
	ret

; OUT: HL - list of the new way. Kills A
new_list:
	ld	hl,BBK_PATH_LIST
	ld	a,(new_mask)
	and	MZ_PATH_A
	ret	nz
	inc	h
	inc	h
	ret

; Once a frame: the next (wipe_cells) cells of the old way lose their marks.
; Kills A, BC, DE, HL
path_wipe:
	ld	a,(old_count)
	or	a
	ret	z
	ld	hl,old_wait
	dec	(hl)
	ret	nz
	ld	(hl),BBK_WIPE_STEP
	ld	a,(wipe_cells)
	ld	b,a
	dec	a
	jr	z,.slow
	ld	(hl),1			; in a hurry: every frame
.slow:
	ld	c,0			; C = wiped now
	ld	hl,(old_ptr)
	ld	(paint_ptr),hl
.cell:
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	push	hl
	call	cell_addr
	ld	a,(old_mask)
	cpl
	and	(hl)			; the bit of the other way stays
	ld	(hl),a
	inc	c
	ld	hl,old_count
	dec	(hl)
	pop	hl
	jr	z,.end
	djnz	.cell
.end:
	ld	(old_ptr),hl
	ld	a,c
	ld	(paint_count),a
	ret

; Right after halt: cells marked and wiped in the last frame. Worst:
; (BBK_WIPE_FAST + 1) * ~1800 T. Kills A, BC, DE, HL, IX
path_paints:
	ld	hl,paint_new
	ld	a,(hl)
	or	a
	jr	z,.old
	ld	(hl),0
	ld	de,(paint_new + 1)
	call	path_paint
.old:
	ld	hl,paint_count
	ld	b,(hl)
	ld	(hl),0
	ld	a,b
	or	a
	ret	z
	ld	hl,(paint_ptr)		; still in the list
.cell:
	push	bc
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	push	hl
	call	path_paint
	pop	hl
	pop	bc
	djnz	.cell
	ret

; E, D - cell x, y: attributes of its picture as the map says now, the part on
; the screen; field or view. Kills A, BC, DE, HL, IX
path_paint:
	call	cell_addr
	ld	a,(view_on)
	or	a
	ld	a,(hl)
	jr	nz,.view
	call	cell_pic
	ld	c,a
	push	de
	ld	d,CELL_SIZE
	ld	e,c
	mul	d,e
	add	de,cell_gfx + 9 * 8
	push	de
	pop	ix			; IX = its 9 attributes
	pop	de
	ld	a,d
	add	a,a
	add	a,d
	ld	d,a
	ld	a,e
	add	a,a
	add	a,e
	ld	e,a			; world char
	ld	b,3
.row:
	push	bc
	push	de
	ld	a,(win_cy)
	ld	c,a
	ld	a,d
	sub	c
	jr	nc,.y
	add	a,BBK_WORLD_T
.y:
	cp	BBK_RING_H
	jr	nc,.skip
	ld	hl,ring_row
	ld	a,d
	add	hl,a
	ld	a,(hl)
	call	attr_row
	ld	b,3
.char:
	ld	a,(win_cx)
	ld	c,a
	ld	a,e
	sub	c
	jr	nc,.x
	add	a,BBK_WORLD_T
.x:
	cp	BBK_RING_W
	jr	nc,.hidden
	ld	a,e
	and	BBK_RING_W - 1
	push	hl
	add	hl,a
	ld	a,(ix + 0)
	ld	(hl),a
	pop	hl
.hidden:
	inc	ix
	inc	e
	djnz	.char
	jr	.row_done
.skip:
	ld	bc,3
	add	ix,bc
.row_done:
	pop	de
	pop	bc
	inc	d
	djnz	.row
	ret
.view:
	call	view_pic
	ld	hl,view_attr
	add	hl,a
	ld	b,(hl)			; B = attribute
	ld	a,(view_y)
	ld	c,a
	ld	a,d
	sub	c
	and	63
	cp	BBK_RING_H
	ret	nc
	call	attr_row
	ld	a,(view_x)
	ld	c,a
	ld	a,e
	sub	c
	and	63
	cp	BBK_RING_W
	ret	nc
	add	hl,a
	ld	(hl),b
	ret

; A - screen row 0..23. OUT: HL - its attributes. Kills A
attr_row:
	ld	l,a
	rrca
	rrca
	rrca
	and	3
	or	high BBK_ATTR
	ld	h,a
	ld	a,l
	and	7
	rrca
	rrca
	rrca
	ld	l,a
	ret

; L, H - x, y of the goal cell: nodes next to it into the queue. Between two
; nodes (a wall) - 2 of them, centre of a room - 4. Kills A, B, DE, HL
path_goal:
	ld	a,h
	dec	a
	and	63
	srl	a
	ld	d,a			; upper node
	bit	0,l
	jr	nz,.vertical
	call	.row
	ld	a,h
	srl	a
	ld	d,a			; lower one; h odd: the same, not taken twice
.row:
	ld	a,l
	dec	a
	and	63
	srl	a
	ld	e,a
	ld	b,DIR_RIGHT + WAY_LAST
	call	path_reach
	ld	a,l
	srl	a
	ld	e,a
	ld	b,DIR_LEFT + WAY_LAST
	jr	path_reach
.vertical:
	ld	a,l
	srl	a
	ld	e,a
	ld	b,DIR_DOWN + WAY_LAST
	call	path_reach
	ld	a,h
	srl	a
	ld	d,a
	ld	b,DIR_UP + WAY_LAST
; falls into path_reach

; DE - node, B - way to the goal: into the queue if not reached yet. Kills A
path_reach:
	push	hl
	call	node_dirs
	ld	a,(hl)
	inc	a			; WAY_NONE
	jr	nz,.old
	ld	(hl),b
	call	queue_put
.old:
	pop	hl
	ret

path_state:	db	0		; PATH_* of the new way
path_again:	db	0		; 1 = asked, not begun yet
path_from:	dw	0		; node where he asked: x, y
path_node:	dw	0		; MARK: next node
path_left:	dw	0		; MARK, SHOW: frames left
path_wait:	db	0		; MARK: frames till the next cell
path_half:	db	0		; MARK: 0 - cell of path_node is next, 1 - the one after it
new_mask:	db	MZ_PATH_A	; bit of the new way: MZ_PATH_A, MZ_PATH_B
new_ptr:	dw	0		; next place in its list
new_count:	db	0		; cells in it
old_mask:	db	0		; the way being wiped
old_ptr:	dw	0		; its next cell
old_count:	db	0		; cells left, 0 = nothing to wipe
old_wait:	db	0		; frames till the next one
wipe_cells:	db	1		; cells at once: 1 or BBK_WIPE_FAST
paint_new:	db	0, 0, 0		; 1 = waits for path_paints; cell x, y
paint_ptr:	dw	0		; wiped cells for path_paints: in the list
paint_count:	db	0		; how many
