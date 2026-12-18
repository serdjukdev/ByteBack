; esxDOS: чтение и запись файла целиком на SD.
; rst 8 works only with the ROM in slots 0-1: ROM in, call, our page back.
; Interrupts off; sound DMA stopped (it reads slots 0-1). IY = #5C3A while
; the ROM works (it writes its variables through IY). Name and buffer -
; #4000..#BFE0 (NextZXOS_and_esxDOS_APIs).

	module	Esxdos

F_OPEN:		equ	#9A
F_CLOSE:	equ	#9B
F_READ:		equ	#9D
F_WRITE:	equ	#9E
MODE_READ:	equ	#01
MODE_WRITE:	equ	#0A		; write over the old file from its start, create if none
DRIVE:		equ	'*'		; current drive
ERR_IY:		equ	#5C3A		; ERR_NR: the ROM looks there through IY

; HL - name, DE - where, BC - how many. OUT: CF = 1 no file or error,
; BC - bytes read
load_file:
	push	de
	push	bc
	ld	b,MODE_READ
	call	open
	pop	bc
	pop	hl
	ret	c
	ld	a,F_READ
	call	data
	jr	close_cf

; HL - name, DE - from, BC - how many: over the old file, it is not deleted or cut. OUT: CF = 1 error
save_file:
	push	de
	push	bc
	ld	b,MODE_WRITE
	call	open
	pop	bc
	pop	hl
	ret	c
	ld	a,F_WRITE
	call	data
; close, CF, A and BC as they were
close_cf:
	push	af
	push	bc
	push	iy
	ld	iy,ERR_IY
	call	rom_on
	ld	a,(handle)
	rst	#08
	db	F_CLOSE
	call	rom_off
	pop	iy
	pop	bc
	pop	af
	ret

; HL - name, B - mode. OUT: CF = 1 error
open:
	push	ix
	push	iy
	push	hl
	pop	ix
	ld	iy,ERR_IY
	call	rom_on
	ld	a,DRIVE
	rst	#08
	db	F_OPEN
	call	rom_off			; nextreg keeps the flags
	ld	(handle),a
	pop	iy
	pop	ix
	ret

; A - F_READ or F_WRITE, HL - buffer, BC - how many. OUT: CF = 1 error, BC - done
data:
	ld	(.cmd),a
	push	ix
	push	iy
	push	hl
	pop	ix
	ld	iy,ERR_IY
	call	rom_on
	ld	a,(handle)
	rst	#08
.cmd:	db	F_READ
	call	rom_off
	pop	iy
	pop	ix
	ret

rom_on:
	nextreg	SLOT_0,#FF
	nextreg	SLOT_1,#FF
	ret

rom_off:
	nextreg	SLOT_0,ROM0_PAGE
	nextreg	SLOT_1,ROM0_PAGE + 1
	ret

handle:		db	0

	endmodule
