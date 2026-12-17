; Поле BYTE BACK: лабиринт клетками 24x24 на экране ULA с аппаратным скролом.
; The maze is 192x192 chars (3 a cell) and wraps; the ULA screen is a ring of
; 32x24 chars: world char (x, y) always lies at (x and 31, y mod 24).
; Window = what is seen, 248x184 px in the middle of the ULA screen; the rest
; is cut by the clip window, so a new column / row appears already drawn.

BBK_MARGIN		equ	4		; px cut on every side
BBK_WIN_W		equ	256 - BBK_MARGIN * 2
BBK_WIN_H		equ	192 - BBK_MARGIN * 2
BBK_CELL		equ	24		; cell, px
BBK_WORLD		equ	64 * BBK_CELL	; maze, px: 1536 = #600
BBK_WORLD_T		equ	64 * 3		; maze, chars
BBK_RING_W		equ	32		; ULA screen, chars
BBK_RING_H		equ	24
BBK_MID_X		equ	(BBK_WIN_W - BBK_CELL) / 2	; hero in the window, px
BBK_MID_Y		equ	(BBK_WIN_H - BBK_CELL) / 2
	ASSERT	BBK_MID_X % 8 == 0 && BBK_MID_Y % 8 == 0	; standing = on whole chars
	ASSERT	low BBK_WORLD == 0		; window_add wraps the high byte only

STRIP_NONE		equ	0
STRIP_COL		equ	1
STRIP_ROW		equ	2

; Clip windows of the ULA and sprites = the window. Kills nothing
field_clip:
	nextreg	#1C,%00000110		; ULA and sprite clip index reset
	nextreg	#1A,BBK_MARGIN
	nextreg	#1A,255 - BBK_MARGIN
	nextreg	#1A,BBK_MARGIN
	nextreg	#1A,191 - BBK_MARGIN
	nextreg	#19,(32 + BBK_MARGIN) / 2	; sprites: from the border, X in 2 px
	nextreg	#19,(32 + 255 - BBK_MARGIN) / 2
	nextreg	#19,BBK_HUD_TOP		; the HUD is above the window
	nextreg	#19,32 + 191 - BBK_MARGIN
	ret

; Window around the hero's cell, all of it drawn. Kills A, BC, DE, HL
field_show:
	ld	de,(hero_cell)		; E = x, D = y
	push	de
	ld	d,BBK_CELL
	mul	d,e
	ex	de,hl
	ld	bc,-BBK_MID_X
	call	window_add
	ld	(win_x),hl
	call	px_char
	ld	(win_cx),a
	pop	de
	ld	e,BBK_CELL
	mul	d,e
	ex	de,hl
	ld	bc,-BBK_MID_Y
	call	window_add
	ld	(win_y),hl
	call	px_char
	ld	(win_cy),a
	ld	d,a
	ld	b,BBK_RING_H
.row:
	push	bc
	push	de
	call	draw_row
	pop	de
	pop	bc
	call	next_row
	djnz	.row
	xor	a			; STRIP_NONE
	ld	(strip),a
; falls into field_apply: scroll

; Right after halt: scroll and the new strip of the last window_move, before
; the beam comes. Worst: a row, 32 chars * ~700 T. Kills A, BC, DE, HL
field_apply:
	ld	a,(win_x)
	sub	BBK_MARGIN
	nextreg	#26,a			; ULA X scroll
	ld	a,(win_cy)
	ld	hl,ring_row
	add	hl,a
	ld	a,(win_y)
	and	7
	ld	b,a
	ld	a,(hl)
	add	a,a
	add	a,a
	add	a,a
	add	a,b			; win_y mod 192
	sub	BBK_MARGIN
	jr	nc,.scroll_y
	add	a,192
.scroll_y:
	nextreg	#27,a			; ULA Y scroll, 0..191
	ld	a,(strip)
	or	a
	ret	z
	ld	b,a
	xor	a
	ld	(strip),a
	ld	a,(strip_pos)
	djnz	.is_row			; STRIP_COL = 1
	ld	e,a
	ld	a,(win_cy)
	ld	d,a
	jr	draw_col
.is_row:
	ld	d,a
; falls into draw_row

; D - world char row: its 32 chars of the window. Kills A, BC, DE, HL
draw_row:
	ld	a,(win_cx)
	ld	e,a
	ld	b,BBK_RING_W
.char:
	push	bc
	push	de
	call	put_char
	pop	de
	pop	bc
	inc	e
	ld	a,e
	cp	BBK_WORLD_T
	jr	nz,.no_wrap
	ld	e,0
.no_wrap:
	djnz	.char
	ret

; E - world char column, D - first row: 24 chars. Kills A, BC, DE, HL
draw_col:
	ld	b,BBK_RING_H
.char:
	push	bc
	push	de
	call	put_char
	pop	de
	pop	bc
	call	next_row
	djnz	.char
	ret

; D - world char row -> the next one. Kills A
next_row:
	inc	d
	ld	a,d
	cp	BBK_WORLD_T
	ret	nz
	ld	d,0
	ret

; One char of the maze to its place in the ring. D, E - world char y, x
; (0..191). Kills A, BC, DE, HL
put_char:
	ld	hl,div3
	ld	a,d
	add	hl,a
	ld	b,(hl)			; bits 5..0 cell y, 7..6 char row in it
	ld	hl,div3
	ld	a,e
	add	hl,a
	ld	c,(hl)			; the same for x
	push	de
	ld	a,b
	and	63
	ld	d,a
	ld	a,c
	and	63
	ld	e,a
	call	cell_addr
	ld	a,(hl)
	call	cell_pic
	ld	e,a
	ld	d,CELL_SIZE
	mul	d,e
	add	de,cell_gfx		; picture of the cell
	ld	a,b
	rlca
	rlca
	and	3
	ld	l,a
	add	a,a
	add	a,l			; char row * 3
	ld	l,a
	ld	a,c
	rlca
	rlca
	and	3
	add	a,l
	ld	l,a			; L = char 0..8
	push	de
	add	a,9 * 8
	add	de,a
	ld	a,(de)
	ld	c,a			; C = attribute
	pop	de
	ld	a,l
	add	a,a
	add	a,a
	add	a,a
	add	de,a			; DE = its 8 bytes
	pop	hl			; H, L - world char
	ld	a,l
	and	BBK_RING_W - 1
	ld	b,a			; B = screen column
	ld	a,h
	ld	hl,ring_row
	add	hl,a
	ld	a,(hl)			; screen row 0..23
	ld	l,a
	and	#18
	or	high BBK_SCR
	ld	h,a
	ld	a,l
	and	7
	rrca
	rrca
	rrca
	or	b
	ld	l,a
	push	hl
	dup	8
	ld	a,(de)
	ld	(hl),a
	inc	de
	inc	h
	edup
	pop	hl
	ld	a,h
	rrca
	rrca
	rrca
	and	3
	or	high BBK_ATTR
	ld	h,a
	ld	(hl),c
	ret

; A - cell of BBK_MAP. OUT: A - its picture in cell_gfx; items are sprites, under
; them a wall or the floor
cell_pic:
	bit	5,a			; MZ_PATH_A
	jr	nz,.path
	bit	6,a			; MZ_PATH_B
	jr	nz,.path
	bit	MZ_ON_FLOOR_BIT,a
	jr	nz,.floor
	and	MZ_TYPE
	cp	MZ_ITEMS
	ret	c
	xor	a			; MZ_WALL
	ret
.floor:
	ld	a,MZ_FLOOR
	ret
.path:
	ld	a,CELL_PATH
	ret

; The same for the view: A - picture in view_gfx, items too
view_pic:
	bit	5,a
	jr	nz,.path
	bit	6,a
	jr	nz,.path
	and	MZ_TYPE
	ret
.path:
	ld	a,MZ_PATH_PIC
	ret

; Window BBK_SPEED px the way A - DIR_*; a new char column / row in it goes to
; strip for field_apply. Kills A, BC, DE, HL
window_move:
	ld	c,a			; C = DIR_*
	rra
	jr	nc,.vertical
	ld	hl,(win_x)
	ld	a,c
	cp	DIR_RIGHT
	call	.add
	ld	(win_x),hl
	call	px_char
	ld	hl,win_cx
	cp	(hl)
	ret	z
	ld	(hl),a
	ld	b,a
	ld	a,c
	cp	DIR_RIGHT
	ld	a,b
	jr	nz,.col
	add	a,BBK_RING_W - 1	; the far side
	call	.wrap
.col:
	ld	(strip_pos),a
	ld	a,STRIP_COL
	ld	(strip),a
	ret
.vertical:
	ld	hl,(win_y)
	ld	a,c
	cp	DIR_DOWN
	call	.add
	ld	(win_y),hl
	call	px_char
	ld	hl,win_cy
	cp	(hl)
	ret	z
	ld	(hl),a
	ld	b,a
	ld	a,c
	cp	DIR_DOWN
	ld	a,b
	jr	nz,.row
	add	a,BBK_RING_H - 1
	call	.wrap
.row:
	ld	(strip_pos),a
	ld	a,STRIP_ROW
	ld	(strip),a
	ret
; Z - HL + BBK_SPEED, NZ - HL - BBK_SPEED. Keeps BC
.add:
	push	bc
	ld	bc,BBK_SPEED
	jr	z,.go
	ld	bc,-BBK_SPEED
.go:
	call	window_add
	pop	bc
	ret
.wrap:
	cp	BBK_WORLD_T
	ret	c
	sub	BBK_WORLD_T
	ret

; HL - world px 0..BBK_WORLD - 1, BC - signed. OUT: HL - sum, wrapped. Kills A
window_add:
	add	hl,bc
	ld	a,h
	bit	7,a
	jr	nz,.minus
	cp	high BBK_WORLD
	ret	c
	sub	high BBK_WORLD
	ld	h,a
	ret
.minus:
	add	a,high BBK_WORLD
	ld	h,a
	ret

; HL - world px. OUT: A - its world char (HL / 8). Kills DE, HL; keeps BC
px_char:
	push	bc
	ex	de,hl
	ld	b,3
	bsrl	de,b
	ld	a,e
	pop	bc
	ret

; world char -> cell (bits 5..0) and char in the cell (bits 7..6)
div3:
_n = 0
	dup	BBK_WORLD_T
	db	(_n / 3) | ((_n % 3) << 6)
_n = _n + 1
	edup

; world char row -> row of the ULA screen
ring_row:
_n = 0
	dup	BBK_WORLD_T
	db	_n % BBK_RING_H
_n = _n + 1
	edup

win_x:		dw	0		; left edge of the window, world px 0..1535
win_y:		dw	0		; top edge
win_cx:		db	0		; win_x / 8: first drawn char column
win_cy:		db	0		; win_y / 8
strip:		db	0		; STRIP_*: to draw in the next field_apply
strip_pos:	db	0		; its world char column / row
