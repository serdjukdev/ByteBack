; Путь героя: запись шагов за партию и карта после игры на слое 2, где путь растёт, как герой ходил.
; Log: a byte an entry in LOG_PAGE: a step (DIR_*), a fight won, a thing
; taken. The map: all 64 x 64 cells, CELL_PX px each, the start in the
; middle, legend on the right; the hero's dot on the route. Fights are marked
; on the hero's cell, things taken - on their wall cell. The route grows by
; itself; LEFT / RIGHT - the player walks it back and forth. Going back wipes
; a cell only at the step that came to it first (LOG_FIRST), however many times
; it was walked. Lies with the launcher code:
; Score calls reset, begin, log; run calls show after the text of the end.

	module	Route

LOG_ADDR		equ	#6000		; LOG_PAGE in SLOT_3
LOG_SIZE		equ	#2000		; entries; more are not written
LOG_IRON		equ	4		; a fight won with the soldering iron
LOG_HANDS		equ	5		; won bare-handed
LOG_TAKE		equ	6		; 6..25: took a thing, + kind * 4 + DIR_* from the hero; kind: iron, battery, lamp, byte, capacitor (FX_TAKE..)
LOG_FIRST_BIT		equ	7		; + a step or a thing, set by the map: the first time in its cell
	ASSERT	ByteBack.FX_FOOD == ByteBack.FX_TAKE + 1 && LOG_TAKE + 20 <= 1 << LOG_FIRST_BIT
	ASSERT	ByteBack.FX_LAMP == ByteBack.FX_TAKE + 2 && ByteBack.FX_BYTE == ByteBack.FX_TAKE + 3 && ByteBack.FX_ZAP == ByteBack.FX_TAKE + 4
WALKED			equ	ByteBack.BBK_STEPS	; 64 * 64, 1 - the route is on the cell; BBK_MAP_PAGE: free after the game
	ASSERT	WALKED + 64 * 64 <= #8000

L2_PAGE			equ	ROUTE_L2_PAGE	; 6 pages: layer 2, 256 x 192
	ASSERT	L2_PAGE % 2 == 0
CELL_PX			equ	3		; клетка лабиринта на карте, пикселей
MAP_X			equ	4		; левый край карты, пикселей
TEXT_X			equ	204		; подписи справа от карты
TEXT_Y			equ	8
TEXT_STEP		equ	14		; между строками подписей
KEYS_Y			equ	160		; строка "<WALK>"
FIRE_Y			equ	176
	ASSERT	MAP_X + 64 * CELL_PX <= TEXT_X && TEXT_X + 6 * 8 <= 256
ROUTE_SHIFT		equ	7		; сам путь вырастает примерно за 2^7 = 128 кадров
FAST			equ	255		; FIRE: столько шагов за кадр, до конца
HOLD_SLOW		equ	25		; влево/вправо: столько кадров шаг через кадр,
HOLD_FAST		equ	100		; потом по шагу за кадр, с этого кадра -
HOLD_STEPS		equ	4		; по столько шагов за кадр
HEAD_SPR		equ	0		; спрайт точки героя на пути
HEAD_OFS		equ	32 + 1 - 4	; px of the map -> sprite: the 8x8 dot on the cell's middle

; RRRGGGBB, not #E3 (transparent)
C_WALL			equ	%01001001
C_START			equ	%00011100
C_BYTE			equ	%11110100
C_PATH			equ	%00011111
C_IRON			equ	%11111100	; fight with the iron
C_HANDS			equ	%11100111	; fight won bare-handed
C_T_IRON		equ	%10010011	; took: the iron
C_T_FOOD		equ	%10011100	; a battery
C_T_LAMP		equ	%11111111	; a lamp; the byte - C_BYTE
C_T_CAP			equ	%01001111	; used a capacitor
C_LOST			equ	%11100000
C_TEXT			equ	%11111111

; New game: the log is empty. Kills HL
reset:
	ld	hl,0
	ld	(len),hl
	ret

; The first frame of the game: where the byte lies. Kills HL
begin:
	ld	hl,(ByteBack.treasure_at)
	ld	(byte_home),hl
	ret

; A - entry: into the log, if there is room. Swapped the iron and the byte and
; at once back, on the same side: nothing changed, the first swap leaves the
; log - swapping on the spot never fills it. The same capacitor again and
; again - one entry. Slot 3 = BBK_MAP_PAGE. Kills DE, HL
log:
	cp	LOG_TAKE
	jr	c,.put
	push	af
	ld	hl,(len)
	ld	a,h
	or	l
	jr	z,.new
	dec	hl
	push	hl
	call	entry			; A - the last one
	pop	hl
	cp	LOG_TAKE
	jr	c,.new
	pop	de			; D - the new one
	push	de
	cp	d
	jr	z,.same			; a capacitor
	xor	d
	and	3			; the side: low 2 bits of both
	jr	nz,.new
	ld	(len),hl		; the last one is undone
.same:
	pop	af
	ret
.new:
	pop	af
.put:
	ld	hl,(len)
	ld	de,LOG_SIZE
	or	a
	sbc	hl,de
	ret	nc			; full
	add	hl,de
	ex	de,hl
	ld	hl,LOG_ADDR
	add	hl,de
	nextreg	SLOT_3,LOG_PAGE
	ld	(hl),a
	nextreg	SLOT_3,BBK_MAP_PAGE
	inc	de
	ld	(len),de
	ret

; After the text of the end: the map. The route grows by itself; LEFT / RIGHT
; - walked by hand; FIRE - to the end, FIRE at the end - out. Interrupts on.
; OUT: SLOT_2 = ULA_PAGE, SLOT_3 = BBK_MAP_PAGE, layer 2 and sprites off, ULA
; off (the title turns it on). Kills all but IY
show:
	call	Layers.off		; sprites hidden
	nextreg	#68,%10000000		; ULA off
	nextreg	#43,%00010000		; layer 2 first palette: colour = its number
	nextreg	#40,0
	xor	a
.palette:
	nextreg	#41,a
	inc	a
	jr	nz,.palette
	nextreg	#12,L2_PAGE / 2
	nextreg	#70,0			; 256 x 192
	nextreg	#16,0			; no scroll
	nextreg	#17,0
	nextreg	#1C,%00000011		; layer 2 and sprite clip index reset
	nextreg	#18,0
	nextreg	#18,255
	nextreg	#18,0
	nextreg	#18,191
	nextreg	#19,0
	nextreg	#19,159
	nextreg	#19,0
	nextreg	#19,255
	ld	c,L2_PAGE		; black, a page a frame
.clear:
	push	bc
	call	tick
	pop	bc
	ld	a,c
	nextreg	SLOT_2,a
	push	bc
	ld	hl,#4000
	ld	de,#4001
	ld	bc,#1FFF
	ld	(hl),0
	ldir				; BC = 0
	pop	bc
	inc	c
	ld	a,c
	cp	L2_PAGE + 6
	jr	nz,.clear
	nextreg	#69,%11000000		; layer 2 on
	ld	bc,#123B		; } the same by the old port: bit 1 - shown
	ld	a,%00000010		; }
	out	(c),a			; }
	nextreg	SLOT_3,BBK_MAP_PAGE
	ld	d,0			; the maze, 8 rows a frame
.rows:
	ld	a,d
	and	7
	jr	nz,.row
	push	de
	call	tick
	pop	de
.row:
	call	maze_row
	inc	d
	ld	a,d
	cp	64
	jr	nz,.rows
	nextreg	SLOT_3,BBK_GFX_PAGE	; the font
	ld	hl,legend
	ld	d,TEXT_Y
.legend:
	ld	a,(hl)			; colour, 0 - end
	inc	hl
	or	a
	jr	z,.lost
	ld	c,a
	ld	e,TEXT_X
	call	text
	ld	a,d
	add	a,TEXT_STEP
	ld	d,a
	jr	.legend
.lost:
	ld	a,(ByteBack.result)
	or	a
	jr	nz,.keys_text
	ld	hl,txt_lost
	ld	c,C_LOST
	ld	e,TEXT_X
	call	text
.keys_text:
	ld	hl,txt_keys
	ld	c,C_TEXT
	ld	de,KEYS_Y * 256 + TEXT_X
	call	text
	ld	hl,txt_fire
	ld	de,FIRE_Y * 256 + TEXT_X
	call	text
	nextreg	SLOT_3,BBK_MAP_PAGE	; WALKED
	ld	hl,WALKED
	ld	de,WALKED + 1
	ld	bc,64 * 64 - 1
	ld	(hl),0
	ldir
	ld	hl,(byte_home)
	call	to_map
	ld	a,C_BYTE
	call	plot
	ld	hl,(ByteBack.start_cell)
	ld	(pos),hl
	call	walk_pos
	ld	(hl),1
	ld	hl,(len)		; by itself: len / 2^ROUTE_SHIFT + 1 a frame
	add	hl,hl
	ld	a,h
	inc	a
	ld	(per_frame),a
	xor	a
	ld	(manual),a
	ld	(hold),a
	ld	hl,0
	ld	(done),hl
	nextreg	LAYER_ORDER,LAYERS_GAME	; sprites on: the hero's dot
.frame:
	call	tick
	call	head
	ld	a,(Input.pressed)
	and	Input.ACT_FIRE
	jr	z,.keys
	call	at_end
	jr	z,.out
	xor	a			; to the end, by itself
	ld	(manual),a
	ld	a,FAST
	ld	(per_frame),a
.keys:
	ld	a,(Input.state)
	and	Input.ACT_LEFT | Input.ACT_RIGHT
	jr	z,.no_key
	ld	a,1
	ld	(manual),a
	ld	hl,hold
	inc	(hl)
	jr	nz,.held
	dec	(hl)			; stays 255
.held:
	ld	a,(hl)
	cp	HOLD_SLOW
	jr	nc,.medium
	and	1
	jr	z,.frame		; slow: every second frame
	ld	b,1
	jr	.walk
.medium:
	ld	b,1
	cp	HOLD_FAST
	jr	c,.walk
	ld	b,HOLD_STEPS
.walk:
	ld	a,(Input.state)
	and	Input.ACT_RIGHT
	jr	nz,.forward
.backward:
	push	bc
	call	back
	pop	bc
	jr	c,.frame		; at the start
	djnz	.backward
	jr	.frame
.no_key:
	xor	a
	ld	(hold),a
	ld	a,(manual)
	or	a
	jr	nz,.frame		; stands where the player left it
	ld	a,(per_frame)
	ld	b,a
.forward:
	push	bc
	call	step
	pop	bc
	jr	c,.frame		; at the end
	djnz	.forward
	jr	.frame
.out:
	nextreg	#34,HEAD_SPR
	nextreg	#38,ByteBack.SPR_OFF
	nextreg	#69,%01000000		; layer 2 off
	ld	bc,#123B
	xor	a
	out	(c),a
	nextreg	SLOT_2,ULA_PAGE
	nextreg	SLOT_3,BBK_MAP_PAGE
	ret

; A frame: halt, sound, keys. Kills all but IY
tick:
	halt
	call	Sound.frame
	call	ByteBack.fx_mix
	jp	Input.scan

; The hero's dot on (pos). Kills A, DE, HL
head:
	ld	hl,(pos)
	call	to_map
	nextreg	#34,HEAD_SPR
	ld	a,e
	add	a,a
	add	a,e
	add	a,MAP_X + HEAD_OFS
	nextreg	#35,a
	ld	a,d
	add	a,a
	add	a,d
	add	a,HEAD_OFS
	nextreg	#36,a
	nextreg	#37,0
	nextreg	#38,ByteBack.SPR_ON | ByteBack.PAT_HERO_DOT
	nextreg	#39,0
	ret

; D - row 0..63 of the map: its walls and the start. Slot 3 = BBK_MAP_PAGE.
; Keeps D. Kills A, BC, E, HL
maze_row:
	ld	a,(ByteBack.start_cell + 1)
	add	a,d
	sub	32
	and	63
	ld	b,a			; B - y in the maze
	ld	e,0
.cell:
	ld	a,(ByteBack.start_cell)
	add	a,e
	sub	32
	and	63
	ld	l,a
	ld	a,b
	rrca
	rrca
	and	#C0
	or	l
	ld	l,a
	ld	a,b
	srl	a
	srl	a
	add	a,high ByteBack.BBK_MAP
	ld	h,a			; HL - the cell
	ld	a,(hl)
	and	ByteBack.MZ_TYPE
	ld	c,C_WALL
	jr	z,.put
	ld	c,C_START
	cp	ByteBack.MZ_START
	jr	z,.put
	cp	ByteBack.MZ_ITEMS
	jr	c,.next			; floor: black
	bit	ByteBack.MZ_ON_FLOOR_BIT,(hl)
	jr	nz,.next		; an item on the floor
	ld	c,C_WALL		; an item in a wall
.put:
	ld	a,c
	push	bc
	call	plot
	pop	bc
.next:
	inc	e
	ld	a,e
	cp	64
	jr	nz,.cell
	ret

; One entry forward: a step - the route, a fight or a thing - its mark. At
; the end, lost - its mark. Slot 3 = BBK_MAP_PAGE.
; OUT: CF = 1 - it was at the end. Kills all but IY
step:
	call	at_end
	scf
	ret	z
	ld	hl,(done)
	inc	hl
	ld	(done),hl
	dec	hl
	call	entry
	and	(1 << LOG_FIRST_BIT) - 1
	cp	LOG_IRON
	jr	nc,.event
	ld	hl,(pos)
	call	go
	ld	(pos),hl
	call	walk_pos
	ld	a,(hl)
	or	a
	jr	nz,.walked
	inc	(hl)
	call	note_first
.walked:
	ld	hl,(pos)
	call	to_map
	call	peek
	call	is_mark
	jr	z,.last			; the marks stay
	ld	a,C_PATH
	call	plot
	jr	.last
.event:
	cp	LOG_TAKE
	jr	c,.fight
	call	thing			; A - colour, DE - its wall cell on the map
	ld	c,a
	call	peek
	cp	c
	jr	z,.last			; marked already
	ld	a,c
	call	plot
	call	note_first
	jr	.last
.fight:
	ld	c,C_IRON
	cp	LOG_IRON
	jr	z,.mark
	ld	c,C_HANDS
.mark:
	ld	hl,(pos)
	call	to_map
	ld	a,c
	call	plot
.last:
	call	at_end
	jr	nz,.goes
	ld	a,(ByteBack.result)
	or	a
	jr	nz,.goes
	ld	hl,(pos)		; lost here
	call	to_map
	ld	a,C_LOST
	call	plot
.goes:
	or	a
	ret

; The entry drawn last: LOG_FIRST_BIT set. Kills DE, HL
note_first:
	ld	hl,(done)
	ld	de,LOG_ADDR - 1
	add	hl,de
	nextreg	SLOT_3,LOG_PAGE
	set	LOG_FIRST_BIT,(hl)
	nextreg	SLOT_3,BBK_MAP_PAGE
	ret

; One entry back: a step - its cell wiped if it was the first time there, a fight or a
; thing (the first mark there) - its mark wiped. Slot 3 = BBK_MAP_PAGE. OUT: CF = 1 - it was at the start.
; Kills all but IY
back:
	ld	hl,(done)
	ld	a,h
	or	l
	scf
	ret	z
	call	at_end
	jr	nz,.inside
	ld	a,(ByteBack.result)
	or	a
	call	z,fix_pos		; the mark of the loss goes
.inside:
	ld	hl,(done)
	dec	hl
	ld	(done),hl
	call	entry
	ld	c,a
	and	(1 << LOG_FIRST_BIT) - 1
	cp	LOG_TAKE
	jr	nc,.thing
	cp	LOG_IRON
	jr	nc,.event
	bit	LOG_FIRST_BIT,c
	jr	z,.known
	push	af
	call	walk_pos
	ld	(hl),0
	call	fix_pos			; not walked before
	pop	af
.known:
	xor	2			; the way back
	ld	hl,(pos)
	call	go
	ld	(pos),hl
	or	a
	ret
.event:
	call	fix_pos			; the mark of the fight goes
	or	a
	ret
.thing:
	bit	LOG_FIRST_BIT,c
	ret	z			; marked before too; CF = 0
	call	thing			; HL - its cell
	ld	a,C_WALL		; mostly it lay in a wall
	call	fix_cell
	or	a
	ret

; A - entry LOG_TAKE.. OUT: A - colour of the mark, HL - the thing's cell,
; DE - it on the map. Kills BC
thing:
	sub	LOG_TAKE
	ld	c,a
	and	3			; DIR_* from the hero
	ld	hl,(pos)
	call	go
	push	hl
	call	to_map
	ld	a,c
	rrca
	rrca
	and	7			; kind
	ld	hl,thing_colours
	add	hl,a
	ld	a,(hl)
	pop	hl
	ret

; The colour of (pos) by what is known: start, byte, route or floor.
; Slot 3 = BBK_MAP_PAGE. Kills A, BC, DE, HL
fix_pos:
	ld	hl,(pos)
	xor	a			; else floor
; HL - cell, A - its colour if nothing else is known. Kills A, BC, DE, HL
fix_cell:
	ld	(.else),a
	ld	(.cell),hl
	call	to_map
	ld	bc,(ByteBack.start_cell)
	ld	a,C_START
	call	.is
	jr	z,.put
	ld	bc,(byte_home)
	ld	a,C_BYTE
	call	.is
	jr	z,.put
	ld	hl,(.cell)
	call	walk_at
	ld	a,(hl)
	or	a
	ld	a,C_PATH
	jr	nz,.put
	ld	a,(.else)
.put:
	jp	plot
; BC - a cell. OUT: Z - it is (.cell). Keeps A, DE. Kills HL
.is:
	ld	hl,(.cell)
	or	a
	sbc	hl,bc
	ret
.cell:	dw	0
.else:	db	0

; OUT: HL - WALKED of (pos). Kills A
walk_pos:
	ld	hl,(pos)
; HL - cell: L - x, H - y. OUT: HL - its WALKED. Kills A
walk_at:
	ld	a,h
	rrca
	rrca
	and	#C0
	or	l
	ld	l,a
	ld	a,h
	srl	a
	srl	a
	add	a,high WALKED
	ld	h,a
	ret

; HL - number of the entry. OUT: A - the entry. Slot 3 back to BBK_MAP_PAGE.
; Kills DE, HL
entry:
	ld	de,LOG_ADDR
	add	hl,de
	nextreg	SLOT_3,LOG_PAGE
	ld	a,(hl)
	nextreg	SLOT_3,BBK_MAP_PAGE
	ret

; A - DIR_*, HL - cell: L - x, H - y. OUT: HL - the next cell that way, the
; maze wraps. Keeps A
go:
	or	a
	jr	nz,.right
	dec	h			; DIR_UP
.right:
	cp	ByteBack.DIR_RIGHT
	jr	nz,.down
	inc	l
.down:
	cp	ByteBack.DIR_DOWN
	jr	nz,.left
	inc	h
.left:
	cp	ByteBack.DIR_LEFT
	jr	nz,.wrap
	dec	l
.wrap:
	push	af
	ld	a,l
	and	63
	ld	l,a
	ld	a,h
	and	63
	ld	h,a
	pop	af
	ret

; OUT: Z - all the log is drawn. Keeps A. Kills DE, HL
at_end:
	ld	hl,(done)
	ld	de,(len)
	or	a
	sbc	hl,de
	ret

; A - colour. OUT: Z - a mark, the route does not paint over it. Kills B, HL
is_mark:
	ld	hl,marks
	ld	b,MARKS
.mark:
	cp	(hl)
	ret	z
	inc	hl
	djnz	.mark
	ret				; NZ from the last cp

; L - x, H - y of a cell. OUT: E - column, D - row of the map, the start in
; the middle. Kills A
to_map:
	ld	a,(ByteBack.start_cell)
	neg
	add	a,l
	add	a,32
	and	63
	ld	e,a
	ld	a,(ByteBack.start_cell + 1)
	neg
	add	a,h
	add	a,32
	and	63
	ld	d,a
	ret

; A - colour, E - column, D - row of the map: the cell. Keeps DE. Kills A, BC, HL
plot:
	ld	c,a
	ld	a,e
	add	a,a
	add	a,e
	add	a,MAP_X
	ld	l,a
	ld	a,d
	add	a,a
	add	a,d
	ld	b,CELL_PX
.line:
	call	line_at
	ld	(hl),c
	inc	l
	ld	(hl),c
	inc	l
	ld	(hl),c
	dec	l
	dec	l
	inc	a
	djnz	.line
	ret

; E - column, D - row of the map. OUT: A - colour of the cell's middle. Kills HL
peek:
	ld	a,e
	add	a,a
	add	a,e
	add	a,MAP_X + 1
	ld	l,a
	ld	a,d
	add	a,a
	add	a,d
	inc	a
	call	line_at
	ld	a,(hl)
	ret

; A - line 0..191 of layer 2: its page to SLOT_2. OUT: H - high byte of the
; line. Keeps A, BC, DE, L
line_at:
	push	af
	rlca
	rlca
	rlca
	and	7
	add	a,L2_PAGE
	nextreg	SLOT_2,a
	pop	af
	push	af
	and	31
	add	a,#40
	ld	h,a
	pop	af
	ret

; HL - text, 0 at the end; E - x, D - y of its top; C - colour. Slot 3 =
; BBK_GFX_PAGE. OUT: HL - after the 0. Keeps C, D. Kills A, B, E, IX
text:
	ld	a,(hl)
	inc	hl
	or	a
	ret	z
	push	hl
	sub	32
	ld	l,a
	ld	h,0
	add	hl,hl
	add	hl,hl
	add	hl,hl
	add	hl,ByteBack.BBK_FONT
	push	hl
	pop	ix
	ld	a,d
	ld	b,8
.row:
	call	line_at
	ld	l,e
	push	af
	push	bc
	ld	a,(ix + 0)
	inc	ix
	ld	b,8
.pixel:
	rla
	jr	nc,.dark
	ld	(hl),c
.dark:
	inc	l
	djnz	.pixel
	pop	bc
	pop	af
	inc	a
	djnz	.row
	pop	hl
	ld	a,e
	add	a,8
	ld	e,a
	jr	text

; colour, text; 0 - end
legend:
	db	C_START, "START", 0
	db	C_BYTE, "BYTE", 0
	db	C_PATH, "PATH", 0
	db	C_IRON, "FIGHT", 0
	db	C_HANDS, "HANDS", 0
	db	C_T_IRON, "IRON", 0
	db	C_T_FOOD, "BATT", 0
	db	C_T_LAMP, "LAMP", 0
	db	C_T_CAP, "CAP", 0
	db	0
txt_lost:	db	"LOST", 0
txt_keys:	db	"<WALK>", 0
txt_fire:	db	"FIRE", 0

; the route does not paint over these
marks:		db	C_START, C_BYTE, C_IRON, C_HANDS, C_T_IRON, C_T_FOOD, C_T_LAMP, C_T_CAP
MARKS			equ	$ - marks
; by kind of the thing taken
thing_colours:	db	C_T_IRON, C_T_FOOD, C_T_LAMP, C_BYTE, C_T_CAP

len:		dw	0		; entries in the log
byte_home:	dw	0		; where the byte lay at the start: x, y
done:		dw	0		; entries drawn
pos:		dw	0		; the hero's cell now: x, y
per_frame:	db	0		; entries a frame by itself
manual:		db	0		; 1 - LEFT / RIGHT was pressed: grows no more by itself
hold:		db	0		; frames LEFT / RIGHT are held, 255 at most

	endmodule
