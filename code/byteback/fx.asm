; Звуки BYTE BACK, как у биппера: два голоса по одному биту, считаются кодом каждый кадр.
; Fills the next buffer, Sound.frame plays it by the DMA. No samples.
; Voice 1 (fx_play): the game sounds, a more important one is not cut.
; Voice 2 (fx_play2): signals, e.g. FX_TICK; added to voice 1. Both always
; computed: the frame price is fixed.
; Runs in SLOT_7 (end of BBK_PIC_PAGE + 1) all the game long.
; Sounds: _fx.asm, written by assets/byteback/sounds/make_sounds.py.

FX_LEVEL		equ	48		; громкость, 1..127

FX_NOISE		equ	0		; fx_width: noise
FX_REST			equ	255		; silence; the rest - pulse width
FX_LOOPS		equ	256 * ((SND_FRAME + 255) / 256) + SND_FRAME % 256	; high, low byte - loops for SND_FRAME bytes

; A - FX_*. A more important one (bigger number) is not cut. Kills A, DE, HL
fx_play:
	ld	hl,fx_on
	cp	(hl)
	ret	c
	ld	(hl),a
	add	a,a
	ld	hl,fx_table - 2
	add	hl,a
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	ld	(fx_start),de
	ld	(fx_ptr),de
	xor	a
	ld	(fx_left),a
	ret

; A - FX_*: on voice 2, as fx_play. Kills A, BC, DE, HL
fx_play2:
	push	af
	call	fx_swap
	pop	af
	call	fx_play
	jr	fx_swap

; Once a frame, any time after Sound.frame: the next buffer, both voices.
; Worst, both noise: ~2 * 35000 + 16000 T. Kills all but IY
fx_mix:
	ld	hl,(Sound.dst)
	ld	(fx_out),hl
	call	fx_voice
	call	fx_swap
	ld	hl,fx_buf
	ld	(fx_out),hl
	call	fx_voice
	call	fx_swap
	ld	hl,fx_buf		; voice 2 added: a + b - silence
	ld	de,(Sound.dst)
	ld	bc,SND_FRAME
.mix:
	ld	a,(de)
	add	a,(hl)
	sub	SND_SILENCE
	ld	(de),a
	inc	hl
	inc	de
	dec	bc
	ld	a,b
	or	c
	jr	nz,.mix
	ret

; Voice 1 and voice 2 change places: fx_on .. fx_part_end and fx2_state.
; Kills A, BC, DE, HL
fx_swap:
	ld	hl,fx_on
	ld	de,fx2_state
	ld	b,FX_STATE
.byte:
	ld	a,(de)
	ld	c,(hl)
	ld	(hl),a
	ld	a,c
	ld	(de),a
	inc	hl
	inc	de
	djnz	.byte
	ret

; The voice of fx_on .. fx_part_end -> SND_FRAME bytes to (fx_out). Worst,
; noise: ~110 T * SND_FRAME = 35000 T. Kills all but IY
fx_voice:
	ld	a,(fx_on)
	or	a
	jr	z,.silence
	ld	a,(fx_left)
	or	a
	jr	nz,.goes
.next:
	ld	hl,(fx_ptr)
	ld	a,(hl)
	or	a
	jr	z,.end
	inc	a
	jr	z,.again
	ld	de,fx_left		; frames, step, its change, width, its change
	ld	bc,fx_part_end - fx_left
	ldir
	ld	(fx_ptr),hl
	jr	.goes
.again:
	ld	hl,(fx_start)
	ld	(fx_ptr),hl
	jr	.next
.end:
	xor	a
	ld	(fx_on),a
.silence:
	ld	hl,(fx_out)
	ld	e,l
	ld	d,h
	inc	de
	ld	bc,SND_FRAME - 1
	ld	(hl),SND_SILENCE
	ldir
	ret

.goes:
	ld	hl,fx_left
	dec	(hl)
	ld	hl,(fx_inc)
	ld	c,l			; BC - step of this frame
	ld	b,h
	ld	de,(fx_slide)
	add	hl,de
	ld	(fx_inc),hl
	ld	hl,fx_width
	ld	a,(hl)
	cp	FX_REST
	jr	z,.silence
	ld	e,a			; width of this frame
	inc	hl
	add	a,(hl)
	dec	hl
	ld	(hl),a
	push	iy
	ld	iy,FX_LOOPS
	ld	a,e
	ld	hl,(fx_phase)
	ld	de,(fx_out)
	or	a
	jr	z,.noise
	ld	ixl,a
.pulse:
	add	hl,bc
	ld	a,h
	cp	ixl
	sbc	a,a
	and	FX_LEVEL * 2
	add	a,SND_SILENCE - FX_LEVEL
	ld	(de),a
	inc	de
	dec	iyl
	jr	nz,.pulse
	dec	iyh
	jr	nz,.pulse
	jr	.done
.noise:					; a new random bit every time the phase wraps
	ld	ix,(fx_random)
	ld	a,SND_SILENCE - FX_LEVEL
.sample:
	add	hl,bc
	jr	nc,.same
	add	ix,ix
	ld	a,SND_SILENCE - FX_LEVEL
	jr	nc,.same
	ld	a,ixl
	xor	#2D
	ld	ixl,a
	ld	a,SND_SILENCE + FX_LEVEL
.same:
	ld	(de),a
	inc	de
	dec	iyl
	jr	nz,.sample
	dec	iyh
	jr	nz,.sample
	ld	(fx_random),ix
.done:
	ld	(fx_phase),hl
	pop	iy
	ret

	include	"_fx.asm"

fx_on:		db	0		; FX_* that plays, 0 = silence
fx_start:	dw	0		; its first part
fx_ptr:		dw	0		; its next part
fx_phase:	dw	0
fx_random:	dw	1		; never 0
; the part that plays, as in _fx.asm
fx_left:	db	0		; frames
fx_inc:		dw	0		; phase step
fx_slide:	dw	0		; added to it every frame
fx_width:	db	0		; FX_NOISE, FX_REST, pulse: high byte of the phase below it
fx_width_add:	db	0
fx_part_end:
FX_STATE	equ	fx_part_end - fx_on
fx2_state:			; voice 2 while voice 1 plays, the same order
	db	0
	dw	0, 0, 0, 1
	db	0
	dw	0, 0
	db	0, 0
	ASSERT	$ - fx2_state == FX_STATE
fx_out:		dw	0		; buffer the voice is written to
fx_buf:		ds	SND_FRAME	; voice 2 of this frame
