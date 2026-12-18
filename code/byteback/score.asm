; Счёт партии: время, ходы, убитые жуки; итог в сохранение, строки на экране конца игры; мало энергии - полоса мигает.
; Lies with the launcher code, like difficulty.asm: the game page only calls it
; (new_maze, the frame loop, spend, a fight won, over_show, run). Steps and
; fights go to the log of Route.

	module	Score

ROW_OVER_STATS		equ	15		; ряд ULA первой строки на экране конца игры: время, ходы, жуки, NEW BEST
OVER_ATTR		equ	INK_WHITE + BRIGHT
BEST_ATTR		equ	INK_YELLOW + BRIGHT + 128	; NEW BEST мигает
TIME_FRAMES		equ	50		; кадров в секунде
BEST_AT			equ	ROW_OVER_STATS * 256 + 3 * 256 + BEST_ATTR
LOW_ENERGY		equ	67		; энергия меньше этой (полная - 224, 67 - 30%): полоса мигает и тикает
LOW_BLINK		equ	16		; кадров полоса видна, столько же нет; 2, 4, 8, 16, 32
	ASSERT	(LOW_BLINK & (LOW_BLINK - 1)) == 0
	ASSERT	ROW_OVER_STATS + 3 < LevelCode.ROW_OVER_CODE

; New game: all from zero, voice 2 silent, the log empty, the pointer of EASY
; ready. Kills A, BC, DE, HL
reset:
	ld	hl,time
	ld	b,vars_end - time
	xor	a
.zero:
	ld	(hl),a
	inc	hl
	djnz	.zero
	ld	(ByteBack.fx2_state),a	; fx_on of voice 2
	call	Route.reset
	call	Capacitor.reset
	jp	Pointer.init

; Once a game frame: + a frame of time, low energy, the pointer. Kills all but IY
frame:
	ld	hl,(time)
	ld	a,h
	or	l
	call	z,Route.begin		; the first frame: the byte is in place
	ld	hl,time
	call	inc_word
	call	low_energy
	call	Capacitor.frame
	jp	Pointer.frame

; Energy below LOW_ENERGY: the bar blinks, voice 2 ticks when it comes back.
; Hidden by Y bit 8 in attr4: energy_show writes attr3 only. Not in the view.
; ~1000 T. Kills all but IY
low_energy:
	ld	a,(ByteBack.view_on)
	ld	hl,ByteBack.dark_left
	or	(hl)
	ret	nz
	ld	a,(ByteBack.energy)
	cp	LOW_ENERGY
	ld	c,0			; C - attr4: shown
	jr	nc,.bar			; enough: shown
	ld	hl,blink
	inc	(hl)
	ld	a,(hl)
	and	LOW_BLINK * 2 - 1
	jr	nz,.phase
	ld	a,ByteBack.FX_TICK	; it comes back
	call	ByteBack.fx_play2
	ld	a,(blink)
	and	LOW_BLINK * 2 - 1
.phase:
	cp	LOW_BLINK
	ld	c,0
	jr	c,.bar
	inc	c			; Y + 256: below all the screen
.bar:
	ld	a,ByteBack.SPR_BAR
	ld	b,ByteBack.BARS
.sprite:
	nextreg	#34,a
	push	af
	ld	a,c
	nextreg	#39,a
	pop	af
	inc	a
	djnz	.sprite
	ret

; A step: + a move, its way to the log. Kills A, DE, HL
move:
	ld	hl,moves
	call	inc_word
	ld	a,(ByteBack.walk_dir)
	jp	Route.log

; A - FX_* of a thing taken (FX_TAKE..FX_ZAP): to the log, LOG_TAKE +
; kind * 4 + take_dir; batteries and lamps are counted for the medals. Keeps A. Kills DE, HL
take:
	ld	hl,foods_used
	cp	ByteBack.FX_FOOD
	jr	z,.count
	inc	hl			; lamps_used
	cp	ByteBack.FX_LAMP
	jr	nz,.log
.count:
	inc	(hl)
.log:
	push	af
	sub	ByteBack.FX_TAKE
	add	a,a
	add	a,a
	ld	hl,take_dir
	add	a,(hl)
	add	a,Route.LOG_TAKE
	call	Route.log
	pop	af
	ret

; A fight won: + a bug, to the log; with the soldering iron - no medal for it
; this game. Kills A, DE, HL
kill:
	ld	hl,bugs
	call	inc_word
	ld	a,(ByteBack.carry)
	cp	ByteBack.MZ_SWORD
	ld	a,Route.LOG_HANDS
	jp	nz,Route.log
	ld	(sword_used),a
	ld	a,Route.LOG_IRON
	jp	Route.log

; HL - word: + 1, 65535 stays. OUT: DE - the new value, HL kept. Kills A
inc_word:
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	de
	ld	a,d
	or	e
	jr	nz,.put
	dec	de
.put:
	ld	(hl),d
	dec	hl
	ld	(hl),e
	ret

; A - 1 won, 0 lost: the score of this difficulty in Save (written later, with
; the sound off), new_best. Kills all but IX, IY
finish:
	nextreg	#4A,0			; the flash of a capacitor may be on
	ld	b,a
	ld	a,(Save.difficulty)
	ld	c,a
	ld	a,b
	or	a
	jr	z,.lost
	ld	a,c
	add	a,a
	add	a,a
	ld	hl,Save.stats		; won
	add	hl,a
	call	inc_word
	ld	a,c
	add	a,a
	ld	hl,Save.streak
	add	hl,a
	call	inc_word		; DE - wins in a row
	ld	a,c
	add	a,a
	ld	hl,Save.streak_best
	add	hl,a
	ld	a,(hl)
	inc	hl
	push	hl
	ld	h,(hl)
	ld	l,a
	or	a
	sbc	hl,de
	pop	hl
	jr	nc,.time		; the longest is not shorter
	ld	(hl),d
	dec	hl
	ld	(hl),e
.time:
	ld	a,c
	add	a,a
	ld	hl,Save.best
	add	hl,a
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	ld	a,d
	or	e
	jr	z,.better		; none yet
	push	hl
	ld	hl,(time)
	or	a
	sbc	hl,de
	pop	hl
	jr	nc,.medal
.better:
	ld	de,(time)
	ld	(hl),d
	dec	hl
	ld	(hl),e
	ld	a,1
	ld	(new_best),a
.medal:
	jp	Medals.award
.lost:
	ld	a,c
	add	a,a
	add	a,a
	ld	hl,Save.stats + 2	; lost
	add	hl,a
	call	inc_word
	ld	a,c
	add	a,a
	ld	hl,Save.streak
	add	hl,a
	xor	a
	ld	(hl),a
	inc	hl
	ld	(hl),a
	ret

; Game over screen: new medals, time, moves, bugs, NEW BEST, under the text of the end.
; Slot 3 = BBK_GFX_PAGE (the font). Kills all but IX, IY
over_text:
	call	Medals.over_show
	ld	de,Difficulty.buf
	ld	hl,txt_time
	call	Difficulty.copy
	ld	hl,(time)
	call	time_text
	ld	b,ROW_OVER_STATS
	call	.line
	ld	de,Difficulty.buf
	ld	hl,txt_moves
	call	Difficulty.copy
	ld	hl,(moves)
	call	Difficulty.number
	ld	b,ROW_OVER_STATS + 1
	call	.line
	ld	de,Difficulty.buf
	ld	hl,txt_bugs
	call	Difficulty.copy
	ld	hl,(bugs)
	call	Difficulty.number
	ld	b,ROW_OVER_STATS + 2
	call	.line
	ld	a,(new_best)
	or	a
	ret	z
	ld	hl,txt_best
	ld	bc,BEST_AT
	jp	ByteBack.print
; DE - end of the text in buf, B - row
.line:
	xor	a
	ld	(de),a
	ld	hl,Difficulty.buf
	ld	c,OVER_ATTR
	jp	ByteBack.print

; HL - frames, DE - where: "M:SS". OUT: DE - after it. Kills A, BC, HL
time_text:
	ld	c,TIME_FRAMES
	call	div8
	ld	c,60
	call	div8			; HL - minutes, A - seconds
	push	af
	call	Difficulty.number
	ld	a,':'
	ld	(de),a
	inc	de
	pop	af
	ld	b,'0' - 1
.tens:
	inc	b
	sub	10
	jr	nc,.tens
	add	a,'0' + 10
	ex	de,hl
	ld	(hl),b
	inc	hl
	ld	(hl),a
	inc	hl
	ex	de,hl
	ret

; HL / C (C < 128). OUT: HL - quotient, A - remainder. Kills B
div8:
	xor	a
	ld	b,16
.bit:
	add	hl,hl
	rla
	cp	c
	jr	c,.next
	sub	c
	inc	l
.next:
	djnz	.bit
	ret

txt_time:	db	"TIME ",0
txt_moves:	db	"MOVES ",0
txt_bugs:	db	"BUGS ",0
txt_best:	db	"NEW BEST",0

time:		dw	0		; frames of this game
moves:		dw	0
bugs:		dw	0
sword_used:	db	0		; a fight won with the soldering iron
foods_used:	db	0		; } batteries, lamps; in this order
lamps_used:	db	0		; }
new_medals:	db	0		; won for the first time now, bits of Save.medal
new_best:	db	0		; this win is the quickest
blink:		db	0		; frames of low energy
vars_end:
take_dir:	db	0		; use_item: DIR_* from the hero to the thing

	endmodule
