; Сохранение BYTE BACK: сложность и счёт побед и поражений в файле byteback.sav.
; The file lies next to the .nex. Read once at the start, written when a game
; starts (the difficulty) and ends (the score). No file or a bad one: nothing
; won yet, Difficulty.DIFF_START. Interrupts off, sound stopped (esxdos.asm).

	module	Save

; OUT: difficulty, stats. Kills all but IY
load:
	ld	hl,name
	ld	de,data
	ld	bc,SAVE_SIZE
	call	Esxdos.load_file
	jr	c,.bad
	ld	hl,SAVE_SIZE
	or	a
	sbc	hl,bc
	jr	nz,.bad			; short file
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

data:
difficulty:	db	0		; 0 easy, 1 normal, 2 hard
stats:		ds	3 * 4		; each difficulty: won, lost - words
	ASSERT	Difficulty.DIFFS == 3
SAVE_SIZE	equ	$ - data

	endmodule
