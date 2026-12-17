; Звук: DMA играет готовый буфер в ЦАП, следующий считают fx.asm и music.asm.
; Buffers are in base/rom0.asm: slots 0-1 never switch, DMA reads them all frame long.

SND_RATE		equ	16000		; Hz, bytes per second; assets/byteback/sounds/make_sounds.py must have the same
SND_PRESCALER		equ	(875000 + SND_RATE / 2) / SND_RATE	; DMA rate 875 kHz / prescaler ~ SND_RATE
SND_FRAME		equ	875000 / SND_PRESCALER * 312 / 15625	; bytes per frame, played in <= 19.97 ms (50 Hz)
	ASSERT	SND_PRESCALER >= 1 && SND_PRESCALER <= 255	; SND_RATE 3432..875000 Hz
SND_PORT		equ	#DF		; DAC A+D (Specdrum), nextreg #08 bit 3
SND_SILENCE		equ	#80		; middle of 8 bit unsigned

	module	DMA
DMA_PORT		equ	#6B
	endmodule

	module	Sound

; Once, at start: DACs on, the rest of #08 stays. Kills A, BC
init:
	ld	bc,#243B
	ld	a,#08
	out	(c),a
	inc	b			; #253B
	in	a,(c)
	or	%00001000		; bit 3: DACs on
	nextreg	#08,a
	ret

; Silence at once: DMA stopped, both buffers empty. Kills A, BC, DE, HL
stop:
	ld	a,#C3
	out	(DMA.DMA_PORT),a	; WR6 reset
	ld	hl,buf_a		; buf_b right after it (rom0.asm)
	ld	de,buf_a + 1
	ld	bc,SND_FRAME * 2 - 1
	ld	(hl),SND_SILENCE
	ldir
	ret

; Every game frame, first after halt: DMA on the ready buffer, so it starts
; at the same time every frame. ~400 T. Kills A, BC, DE, HL
frame:
	ld	hl,(ready)
	ld	(dma_prog.src),hl
	ld	hl,dma_prog
	ld	b,dma_prog_end - dma_prog
	ld	c,DMA.DMA_PORT
	otir
	ld	hl,(ready)		; DMA plays it now
	ld	de,(other)		; played last frame, free now
	ld	(ready),de		; mixed this frame, plays next frame
	ld	(other),hl
	ld	(dst),de
	ret

; DMA: buffer -> DAC port, one byte per prescaler tick, burst (bus free between)
dma_prog:
	db	#C3			; WR6 reset
	db	#7D			; WR0: A -> B, transfer, address + length follow
.src:
	dw	0			; buffer, set by frame
	dw	SND_FRAME
	db	#54, #02		; WR1: A = memory, increment, 2 cycles
	db	#68, #22, SND_PRESCALER	; WR2: B = I/O, fixed, 2 cycles + prescaler
	db	#CD			; WR4: burst, port B address follows
	dw	SND_PORT
	db	#82			; WR5: stop at the end
	db	#CF			; WR6 load
	db	#87			; WR6 enable
dma_prog_end:

ready:		dw	buf_a		; mixed, plays next frame
other:		dw	buf_b		; playing now
dst:		dw	0		; buffer to fill in this frame

	endmodule
