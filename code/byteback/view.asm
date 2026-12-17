; Обзор BYTE BACK: пока держишь FIRE, клетка 8x8, видно 31x23. Герой стоит, монстры ходят.
; In and out: ULA dark for VIEW_FRAMES frames while the screen is drawn, all
; stand.

VIEW_W			equ	31		; cells seen
VIEW_H			equ	23
VIEW_ROWS		equ	4		; rows a frame while dark; worst, the field: ~22400 T each
	ASSERT	VIEW_W * 8 == BBK_WIN_W && VIEW_H * 8 == BBK_WIN_H
	ASSERT	BBK_RING_H % VIEW_ROWS == 0

VIEW_HERO_X		equ	32 + BBK_MARGIN + VIEW_W / 2 * 8	; sprite
VIEW_HERO_Y		equ	32 + BBK_MARGIN + VIEW_H / 2 * 8
VIEW_OFS		equ	32 + BBK_MARGIN - 8	; window px + 8 -> sprite

; Right after halt: scroll, new strip, changed cells of the ways. Worst: a row,
; ~40000 T. Kills all but IY
screen_apply:
	ld	a,(dark_left)
	or	a
	jr	z,.shown
	nextreg	#68,%10000000		; ULA off
	ret
.shown:
	nextreg	#68,0
	ld	a,(view_on)
	or	a
	jr	nz,.view
	call	field_apply
	jp	path_paints
.view:
	nextreg	#26,256 - BBK_MARGIN	; chars from 0, 0 of the screen
	nextreg	#27,192 - BBK_MARGIN
	jp	path_paints

; A - row 0..23 of the ULA screen, field or view. Kills A, BC, DE, HL
paint_row:
	ld	b,a
	ld	a,(view_on)
	or	a
	jr	nz,view_row
	ld	a,(win_cy)
	ld	e,a
	ld	hl,ring_row
	add	hl,a
	ld	a,b
	sub	(hl)			; rows below the top one
	jr	nc,.below
	add	a,BBK_RING_H
.below:
	add	a,e
	cp	BBK_WORLD_T
	jr	c,.no_wrap
	sub	BBK_WORLD_T
.no_wrap:
	ld	d,a
	jp	draw_row

; B - row 0..23 of the view, 32 cells. ~14000 T. Kills A, BC, DE, HL
view_row:
	ld	a,(view_y)
	add	a,b
	and	63
	ld	d,a
	ld	a,(view_x)
	ld	e,a
	call	cell_addr		; HL = first cell
	ld	a,b
	and	#18
	or	high BBK_SCR
	ld	d,a
	ld	a,b
	and	7
	rrca
	rrca
	rrca
	ld	e,a			; DE = its place on the screen
	ld	b,BBK_RING_W
.cell:
	push	bc
	push	hl
	push	de
	ld	a,(hl)
	call	view_pic
	ld	c,a
	add	a,a
	add	a,a
	add	a,a
	ld	hl,view_gfx
	add	hl,a
	dup	8
	ld	a,(hl)
	ld	(de),a
	inc	hl
	inc	d
	edup
	ld	hl,view_attr
	ld	a,c
	add	hl,a
	pop	de
	push	de
	ld	a,d
	rrca
	rrca
	rrca
	and	3
	or	high BBK_ATTR
	ld	d,a
	ld	a,(hl)
	ld	(de),a
	pop	de
	inc	e
	pop	hl
	ld	a,l			; next x, wraps in bits 5..0
	inc	a
	xor	l
	and	63
	xor	l
	ld	l,a
	pop	bc
	djnz	.cell
	ret

; FIRE while he stands: the view opens. Kills A, B, DE, HL
view_open:
	ld	hl,(hero_cell)
	ld	a,l
	sub	VIEW_W / 2
	and	63
	ld	(view_x),a
	ld	a,h
	sub	VIEW_H / 2
	and	63
	ld	(view_y),a
	ld	a,1
	jr	view_turn
view_close:
	xor	a
view_turn:
	ld	(view_on),a
	ld	a,BBK_RING_H
	ld	(dark_left),a
	jp	sprites_hide		; till all is drawn

; Once a frame while dark, instead of the game. Kills all but IY
view_paint:
	ld	b,VIEW_ROWS
.row:
	push	bc
	ld	a,(dark_left)
	ld	b,a
	ld	a,BBK_RING_H
	sub	b
	call	paint_row
	ld	hl,dark_left
	dec	(hl)
	pop	bc
	djnz	.row
	ld	a,(dark_left)
	or	a
	ret	nz
	call	hero_show
	ld	a,(view_on)
	or	a
	jp	z,field_sprites
	jp	view_sprites

; Once a frame while the view is seen. Closes: FIRE released or a monster has
; come. Kills all but IY
view_frame:
	ld	a,(fight_left)
	or	a
	jr	nz,view_close
	ld	a,(Input.state)
	and	Input.ACT_FIRE
	jr	z,view_close
	call	idle_tick		; he stands: will sit down too
	call	path_frame
	call	anims_frame
	jp	view_sprites

; Sprites of the monsters in the view. ~400 T each. Kills all but IY
view_mobs:
	ld	ix,mobs
	ld	b,BBK_MOBS
.mob:
	push	bc
	ld	a,(ix + MOB_ON)
	or	a
	jr	z,.next
	ld	d,(ix + MOB_LEFT)
	ld	e,85
	mul	d,e			; D = px to the end of the step / 3
	ld	c,(ix + MOB_DIR)
	ld	a,c
	dec	a
	cp	2			; right, down: before the cell
	ld	a,d
	jr	nc,.after
	neg
.after:
	add	a,8
	ld	de,#0808		; D, E - y, x in the cell + 8
	bit	0,c
	jr	z,.vertical
	ld	e,a
	jr	.offset
.vertical:
	ld	d,a
.offset:
	ld	a,(view_y)
	ld	c,a
	ld	a,(ix + MOB_Y)
	sub	c
	call	.px
	jr	nz,.next
	ld	a,l
	cp	BBK_WIN_H + 8
	jr	nc,.next
	ld	b,a			; B = y + 8
	ld	d,e
	ld	a,(view_x)
	ld	c,a
	ld	a,(ix + MOB_X)
	sub	c
	call	.px
	jr	nz,.next
	ld	a,b
	add	a,VIEW_OFS
	ld	c,a			; C = sprite y
	ld	h,0
	add	hl,VIEW_OFS		; HL = x + 8, 0..255
	ex	de,hl
	ld	a,(anim_mob_dot + ANIM_PAT)
	ld	b,a
	call	spr_put
.next:
	ld	bc,MOB_SIZE
	add	ix,bc
	pop	bc
	dec	b
	jp	nz,.mob
	ret
; A - cells from the window edge, D - px in the cell + 8. OUT: L - px + 8 if Z,
; NZ - not in the window (the maze is 512 px here). Kills A, HL
.px:
	and	63
	ld	l,a
	ld	h,0
	add	hl,hl
	add	hl,hl
	add	hl,hl
	ld	a,d
	add	hl,a
	bit	0,h
	ret

view_on:	db	0		; 1 = the view, 0 = the field
view_x:		db	0		; its left column, cell
view_y:		db	0		; its top row
dark_left:	db	0		; rows to draw before the screen is shown, 0 = shown
