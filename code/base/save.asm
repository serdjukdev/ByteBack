; Сохранение BYTE BACK: сложность, счёт, лучшее время, серии и медали в файле byteback.sav.
; The file lies next to the .nex. Read once at the start, written when a game
; starts (the difficulty) and ends (the score). No file or a bad one: nothing
; won yet, Difficulty.DIFF_START. A file of OLD_SIZE (only the score): the
; rest from zero. Interrupts off, sound stopped (esxdos.asm).

	module	Save

; OUT: difficulty, the rest. Kills all but IY
load:
	ld	hl,name
	ld	de,data
	ld	bc,SAVE_SIZE
	call	Esxdos.load_file
	jr	c,.bad
	ld	hl,SAVE_SIZE
	or	a
	sbc	hl,bc
	jr	z,.check
	ld	hl,OLD_SIZE
	sbc	hl,bc			; CF = 0 here
	jr	nz,.bad			; short file
	ld	hl,best
	ld	de,best + 1
	ld	bc,SAVE_SIZE - OLD_SIZE - 1
	ld	(hl),0
	ldir
.check:
	ld	a,(difficulty)
	cp	Difficulty.DIFFS
	ret	c
.bad:
	ld	hl,data
	ld	de,data + 1
	ld	bc,SAVE_SIZE - 1
	ld	(hl),0
	ldir
	ld	a,Difficulty.DIFF_START
	ld	(difficulty),a
	ret

; OUT: CF = 1 not written. Kills all but IY
write:
	ld	hl,name
	ld	de,data
	ld	bc,SAVE_SIZE
	jp	Esxdos.save_file

name:		db	"byteback.sav",0

; Each difficulty has its place in every list: easy, normal, hard
data:
difficulty:	db	0		; 0 easy, 1 normal, 2 hard
stats:		ds	3 * 4		; won, lost - words
OLD_SIZE	equ	$ - data
best:		ds	3 * 2		; frames of the quickest win, 0 = none yet
streak:		ds	3 * 2		; wins in a row now
streak_best:	ds	3 * 2		; the longest row
medal:		ds	3		; bits, medals.asm: 0 no iron, 1 no lamps, 2 no batteries, 3 quick
SAVE_SIZE	equ	$ - data
	ASSERT	Difficulty.DIFFS == 3

	endmodule
