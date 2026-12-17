; Страница RAM вместо ПЗУ в слотах 0-1: векторы прерываний, буферы звука.

		mmu	0 1,ROM0_PAGE
		org	#0000
		di
		jp	START_PROG		; reset / rst 0

		org	#0038
; IM1 interrupt, once a frame: wakes halt, counts frames
im1_handler:
		push	af
		ld	a,(frame_tick)
		inc	a
		ld	(frame_tick),a
		pop	af
		ei
		ret

		org	#0066
; NMI (Multiface button): ignore
		retn

		org	#0100
frame_tick:	db	0		; +1 a frame, seed of the maze (rnd_init)

	module	Sound
buf_a:		block	SND_FRAME, SND_SILENCE	; } DMA plays one, fx_mix fills the other
buf_b:		block	SND_FRAME, SND_SILENCE	; }
	endmodule
