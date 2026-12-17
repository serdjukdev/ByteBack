; Спрайты BYTE BACK: картинки в FPGA, герой, верхняя строка (энергия, предмет в руках).
; 8 bit sprites, palette: colour = its number (RRRGGGBB). Later number = on top.
; The line above the window: black cover over the sprites that leave the
; window, the HUD over it.

BBK_HUD_TOP		equ	8		; sprite Y: first line seen
BBK_HUD_Y		equ	14		; sprite Y of the HUD

; PAT_* of the files and PATS_FILE: _pics.asm
PAT_BAR_PART		equ	PATS_FILE	; written again when the energy changes
PAT_BLACK		equ	PATS_FILE + 1
	ASSERT	PATS_FILE + 2 <= 64	; patterns of 256 bytes in the hardware

SPR_HERO		equ	64		; below: SPR_POOL, items and monsters; 2 after it: a fight
SPR_COVER		equ	100		; COVERS sprites 32x32
COVERS			equ	8
SPR_BAR			equ	SPR_COVER + COVERS
BARS			equ	14		; BBK_ENERGY_MAX / 16: up to the right edge of the window
SPR_FRAME		equ	SPR_BAR + BARS	; 4 pieces, under the carried thing
SPR_CARRY		equ	SPR_FRAME + 4
	ASSERT	SPR_CARRY < 128 && BARS * 16 == BBK_ENERGY_MAX

SPR_ON			equ	%11000000	; attr3: visible, 5 bytes
SPR_OFF			equ	%01000000
SPR_X2			equ	%00001010	; attr4: 2 times bigger
SPR_TRANSPARENT		equ	#E3		; #4B; convert.py has the same
BBK_PICS		equ	#6000		; BBK_PIC_PAGE in SLOT_3: sprites.bin

HERO_X			equ	32 + BBK_MARGIN + BBK_MID_X + (BBK_CELL - 16) / 2
HERO_Y			equ	32 + BBK_MARGIN + BBK_MID_Y + (BBK_CELL - 16) / 2
FRAME_X			equ	32 + BBK_MARGIN		; frame 24x24
FRAME_Y			equ	BBK_HUD_Y - 4
CARRY_X			equ	FRAME_X + 4
BAR_X			equ	FRAME_X + 24
	ASSERT	BAR_X + BARS * 16 == 32 + BBK_MARGIN + BBK_WIN_W

; Palette, patterns, all sprites on their places. OUT: SLOT_3 = BBK_MAP_PAGE.
; Kills A, BC, DE, HL
sprites_init:
	nextreg	#09,%00010000		; nextreg #34 and port #303B: one sprite number
	nextreg	#4B,SPR_TRANSPARENT
	nextreg	#14,#E3			; transparent colour of the layers
	nextreg	#43,%00100000		; sprite first palette, auto increment
	nextreg	#40,0
	xor	a
.color:
	nextreg	#41,a
	inc	a
	jr	nz,.color
	nextreg	SLOT_3,BBK_PIC_PAGE
	xor	a			; PAT_HERO: the first
	call	pattern_select
	ld	hl,BBK_PICS
	ld	a,PATS_FILE
	ld	bc,#005B		; 256 bytes to port #5B
.file:
	otir
	bit	7,h
	jr	z,.same_page
	nextreg	SLOT_3,BBK_PIC_PAGE + 1
	ld	hl,BBK_PICS
.same_page:
	dec	a
	jr	nz,.file
	nextreg	SLOT_3,BBK_MAP_PAGE
	ld	a,PAT_BLACK
	call	pattern_select
	ld	b,0			; 256 pixels
	xor	a
.black:
	out	(#5B),a
	djnz	.black
	ld	l,0
	ld	a,SPR_FRAME
	ld	b,PAT_FRAME
	ld	c,FRAME_Y
	ld	de,FRAME_X
	call	put_sprite
	inc	a
	inc	b
	ld	de,FRAME_X + 16
	call	put_sprite
	inc	a
	inc	b
	ld	c,FRAME_Y + 16
	ld	de,FRAME_X
	call	put_sprite
	inc	a
	inc	b
	ld	de,FRAME_X + 16
	call	put_sprite
	ld	a,SPR_CARRY
	ld	b,PAT_SWORD
	ld	c,BBK_HUD_Y
	ld	de,CARRY_X
	call	put_sprite
	ld	a,SPR_BAR
	ld	b,PAT_BAR_EMPTY
	ld	de,BAR_X
	ld	h,BARS
.bar:
	call	put_sprite
	add	de,16
	inc	a
	dec	h
	jr	nz,.bar
	ld	a,SPR_COVER
	ld	b,PAT_BLACK
	ld	c,32 + BBK_MARGIN - 32	; down to the window
	ld	de,32 + BBK_MARGIN
	ld	l,SPR_X2
	ld	h,COVERS
.cover:
	call	put_sprite
	add	de,32
	inc	a
	dec	h
	jr	nz,.cover
	ret

; A - sprite, B - pattern, C - y, DE - x, L - attr4. Kills nothing
put_sprite:
	push	af
	nextreg	#34,a
	ld	a,e
	nextreg	#35,a
	ld	a,c
	nextreg	#36,a
	ld	a,d
	and	1
	nextreg	#37,a
	ld	a,b
	or	SPR_ON
	nextreg	#38,a
	ld	a,l
	nextreg	#39,a
	pop	af
	ret

; A - pattern: the next bytes to port #5B go there. Keeps all but BC
pattern_select:
	ld	bc,#303B
	out	(c),a
	ret

; C - columns 0..15 from the full bar, the rest from the empty one: to
; PAT_BAR_PART. Kills A, BC, DE, HL
bar_part:
	push	bc
	ld	a,PAT_BAR_PART
	call	pattern_select
	pop	bc
	ld	hl,bar_gfx
	ld	d,16			; lines
.line:
	ld	b,16
	ld	e,c
.pixel:
	ld	a,e
	or	a
	jr	z,.empty
	dec	e
	ld	a,(hl)
	jr	.put
.empty:
	inc	h			; the empty one lies 256 bytes after
	ld	a,(hl)
	dec	h
.put:
	out	(#5B),a
	inc	hl
	djnz	.pixel
	dec	d
	jr	nz,.line
	ret

; (energy) -> the bar. ~25000 T. Kills A, BC, DE, HL
energy_show:
	ld	a,(energy)
	and	15
	ld	c,a
	call	bar_part
	ld	a,(energy)
	ld	c,a
	ld	b,BARS
	ld	d,SPR_BAR
.bar:
	ld	a,d
	nextreg	#34,a
	inc	d
	ld	a,c
	sub	16
	jr	c,.part
	ld	c,a
	ld	a,SPR_ON | PAT_BAR_FULL
	jr	.put
.part:
	ld	a,c
	ld	c,0
	or	a
	ld	a,SPR_ON | PAT_BAR_EMPTY
	jr	z,.put
	ld	a,SPR_ON | PAT_BAR_PART
.put:
	nextreg	#38,a
	djnz	.bar
	ret

; (carry) -> its icon over the frame, animated and swaying as on the walls.
; Every frame from spr_flush. ~200 T. Kills A, HL
carry_show:
	nextreg	#34,SPR_CARRY
	ld	a,(carry)
	or	a
	jr	z,.off
	ld	hl,anim_items + ANIM_SIZE + ANIM_PAT	; sword: the second of anim_items
	cp	MZ_SWORD
	jr	z,.put
	ld	hl,anim_items + ANIM_PAT	; treasure
.put:
	ld	a,(bob_y)
	add	a,BBK_HUD_Y
	nextreg	#36,a
	ld	a,(hl)
	or	SPR_ON
	nextreg	#38,a
	ret
.off:
	nextreg	#38,SPR_OFF
	ret
