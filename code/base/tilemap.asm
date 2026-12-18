; Тайлмап поверх ULA: тексты заставки и описания шрифтом с обводкой.
; All in bank 5 (TM_PAGE): map of 40 columns, tiles = chars 32..127
; (data/byteback/tiles.bin, copied from TILES_PAGE), TM_ROWS80 rows of 80
; columns from TM_ROW80. Copper: 80 columns on these rows only, own map base there.
; Rows and columns count from the top left of the border: + TM_BORDER to the
; ULA ones. Written through SLOT_2, the ULA page goes back after.
; Pixel colours of a tile: 0 transparent, 1 outline, 2 letter; attribute =
; palette offset * 16: colour list of init.

	module	Tilemap

TM_PAGE		equ	#0A		; bank 5, first 8K
TM_ADDR		equ	#4000		; TM_PAGE in SLOT_2
TM_BORDER	equ	4		; 8 px chars of the border, left and top
TM_MAP40	equ	#0000		; offsets in bank 5: map, 2 bytes a char (tile, attribute)
TM_TILES	equ	#0A00		; 32 bytes a tile
TM_CHARS	equ	96		; chars 32..127: tile = char - 32
TM_FREE		equ	TM_TILES + TM_CHARS * 32
TM_ROW80	equ	Difficulty.ROW_STATS + TM_BORDER
TM_ROWS80	equ	Difficulty.STATS_ROWS
TM_BASE80	equ	(TM_FREE - TM_ROW80 * 160 + 255) / 256	; map base of the 80 rows: their data after the tiles
TM_AT80		equ	TM_BASE80 * 256 + TM_ROW80 * 160
TM_ON_40	equ	%10000001	; nextreg #6B: on, 40 columns, attributes, first palette, over the ULA
TM_ON_80	equ	%11000001	; the same, 80 columns
TM_EDGE		equ	1		; outline colour in a palette offset
TM_LINE80	equ	Difficulty.ROW_STATS * 8	; first raster line of the 80 rows (0 = top of the ULA picture)
TM_COPPER_X	equ	39		; copper waits for x * 8 px: right border passed
	ASSERT	TM_ROW80 * 160 <= TM_FREE && TM_AT80 + TM_ROWS80 * 160 <= #2000
	ASSERT	Difficulty.ROW_STATS >= 1 && Difficulty.ROW_STATS + TM_ROWS80 <= 24

; Once at the start: tiles, palette, clip. HL - colours RRRGGGBB, B - how many
; (palette offsets 0..). OUT: SLOT_2 = ULA_PAGE, SLOT_3 = TILES_PAGE. Kills A, BC, DE, HL
init:
	nextreg	#43,%00110000		; tilemap first palette, auto increment
	ld	c,TM_EDGE
.colour:
	ld	a,c
	nextreg	#40,a
	nextreg	#41,0			; outline: black
	ld	a,(hl)
	nextreg	#41,a			; letter
	inc	hl
	ld	a,c
	add	a,16
	ld	c,a
	djnz	.colour
	nextreg	#4C,0			; colour 0 transparent
	nextreg	#6C,0			; default attribute
	nextreg	#2F,0			; no scroll
	nextreg	#30,0
	nextreg	#31,0
	nextreg	#1C,%00001000		; tilemap clip index reset
	nextreg	#1B,0
	nextreg	#1B,159
	nextreg	#1B,0
	nextreg	#1B,255
	nextreg	#6F,high TM_TILES
	nextreg	SLOT_2,TM_PAGE
	nextreg	SLOT_3,TILES_PAGE
	ld	hl,#6000
	ld	de,TM_ADDR + TM_TILES
	ld	bc,TM_CHARS * 32
	ldir
	nextreg	SLOT_2,ULA_PAGE
	ret

; Empty map, 40 columns, the copper on. Kills A, BC, DE, HL
on:
	nextreg	SLOT_2,TM_PAGE
	ld	hl,TM_ADDR + TM_MAP40
	ld	de,TM_ADDR + TM_MAP40 + 1
	ld	bc,32 * 40 * 2 - 1
	ld	(hl),0
	ldir
	nextreg	SLOT_2,ULA_PAGE
	call	wipe80
	nextreg	#6E,high TM_MAP40
	nextreg	#6B,TM_ON_40
	nextreg	#62,0			; copper stopped, list from 0
	nextreg	#61,0
	ld	hl,copper
	ld	b,COPPER_LEN
.list:
	ld	a,(hl)
	nextreg	#60,a
	inc	hl
	djnz	.list
	nextreg	#62,%11000000		; from the start at every frame
	ret

; Tilemap and copper off. Kills nothing
off:
	nextreg	#62,0
	nextreg	#6B,0
	ret

; B - row 0..31 (of 40 columns), C - attribute, HL - text, 0 at the end: in the
; middle of the ULA columns, the rest of the row empty. Every cell is written
; once, at once what it will be: no flicker.
; OUT: A - length of the text. Kills BC, DE, HL
print40:
	push	hl
	ld	d,b
	ld	e,40 * 2
	mul	d,e
	add	de,TM_ADDR + TM_MAP40
	pop	hl
	call	length
	push	af
	neg
	add	a,32
	srl	a
	add	a,TM_BORDER
	ld	b,40
; A - empty cells before the text, B - all cells, DE - the first one, HL - text,
; shorter than the rest of them, C - attribute, length on the stack
line:
	nextreg	SLOT_2,TM_PAGE
	or	a
	jr	z,.char
	push	bc
	push	af
	ld	b,a
	xor	a
.before:
	ld	(de),a
	inc	de
	ld	(de),a
	inc	de
	djnz	.before
	pop	af
	pop	bc
	neg
	add	a,b
	ld	b,a			; cells left
.char:
	ld	a,(hl)
	or	a
	jr	z,.after
	inc	hl
	sub	32
	ld	(de),a
	inc	de
	ld	a,c
	ld	(de),a
	inc	de
	djnz	.char
	jr	.end
.after:					; A = 0
	ld	(de),a
	inc	de
	ld	(de),a
	inc	de
	djnz	.after
.end:
	nextreg	SLOT_2,ULA_PAGE
	pop	af
	ret

; All TM_ROWS80 rows of 80 columns empty. Kills A, BC, DE, HL
wipe80:
	nextreg	SLOT_2,TM_PAGE
	ld	hl,TM_ADDR + TM_AT80
	ld	de,TM_ADDR + TM_AT80 + 1
	ld	bc,TM_ROWS80 * 80 * 2 - 1
	ld	(hl),0
	ldir
	nextreg	SLOT_2,ULA_PAGE
	ret

; B - row of the 80 ones (0..TM_ROWS80 - 1), E - column, C - attribute, HL -
; text, 0 at the end: Difficulty.STATS_WIDTH cells, empty after the text.
; OUT: A - length of the text. Kills BC, DE, HL
print80:
	push	hl
	ld	a,e
	ld	d,b
	ld	e,80 * 2
	mul	d,e
	add	de,TM_ADDR + TM_AT80
	add	a,a
	add	de,a
	pop	hl
	call	length
	push	af
	xor	a
	ld	b,Difficulty.STATS_WIDTH
	jr	line

; HL - text, 0 at the end. OUT: A - its length. Kills B
length:
	push	hl
	ld	b,0
.char:
	ld	a,(hl)
	inc	hl
	or	a
	jr	z,.end
	inc	b
	jr	.char
.end:
	ld	a,b
	pop	hl
	ret

; WAIT line, x: 1 xxxxxx v8, v7..0. MOVE: register, value. #FFFF - wait for nothing more
copper:
	db	%10000000 | TM_COPPER_X << 1 | (TM_LINE80 - 1) >> 8, low (TM_LINE80 - 1)
	db	#6B, TM_ON_80
	db	#6E, TM_BASE80
	db	%10000000 | TM_COPPER_X << 1 | (TM_LINE80 + TM_ROWS80 * 8 - 1) >> 8, low (TM_LINE80 + TM_ROWS80 * 8 - 1)
	db	#6B, TM_ON_40
	db	#6E, high TM_MAP40
	db	#FF, #FF
COPPER_LEN	equ	$ - copper

	endmodule
