; Музыка заставки и описания BYTE BACK: четыре голоса однобитными импульсами, барабаны.
; Sounds as a 1 bit beeper: a voice is a pulse, its width = volume. mus_mix
; makes the next MUS_FRAME bytes, the DMA plays them to the DAC all frame
; long, as Sound does: the screen can be drawn meanwhile, nothing stops.
; Own page (BBK_MUS_PAGE), runs in SLOT_7, the buffers too: nothing else may be
; mapped there while it plays.
; Notes: _music.asm, written by assets/byteback/music/make_music.py.

MUS_PRESCALER		equ	875000 / MUS_RATE	; DMA rate
MUS_FRAME		equ	872		; bytes a frame: 19.93 ms, by 8
MUS_LEVEL		equ	48		; DAC step of one voice, * 4 voices <= 255
	ASSERT	875000 % MUS_RATE == 0 && MUS_FRAME % 8 == 0 && MUS_FRAME <= MUS_RATE * 312 / 15625

MV_PHASE		equ	0		; voice: word
MV_INC			equ	2		; word
MV_WIDTH		equ	4		; pulse: high byte of the phase below it; 0 = silent
MV_SIZE			equ	5

MUS_ECHO		equ	3 * MUS_ROW	; frames the echo is late

; From the start, first frame is silence. Interrupts any. Kills A, BC, DE, HL
mus_start:
	ld	hl,mus_vars
	ld	de,mus_vars + 1
	ld	bc,mus_vars_end - mus_vars - 1
	ld	(hl),0
	ldir
	ld	hl,mus_buf_a
	ld	de,mus_buf_a + 1
	ld	bc,MUS_FRAME * 2 - 1
	ld	(hl),0
	ldir
	ld	hl,mus_buf_a
	ld	(mus_ready),hl
	ld	hl,mus_buf_b
	ld	(mus_other),hl
	ld	hl,mus_tune
	ld	(mus_tune_ptr),hl
	ret

; Right after halt: the DMA plays the ready buffer. ~500 T. Kills A, BC, DE, HL
mus_frame:
	ld	hl,(mus_ready)
	ld	(mus_dma.src),hl
	ld	hl,mus_dma
	ld	bc,DMA.DMA_PORT + 256 * (mus_dma_end - mus_dma)
	otir
	ld	hl,(mus_ready)
	ld	de,(mus_other)
	ld	(mus_ready),de		; mixed this frame, plays next frame
	ld	(mus_other),hl
	ret

; Once a frame after mus_frame: the next buffer. ~260000 T, half a frame.
; Kills all but IY
mus_mix:
	push	iy
	call	mus_seq
	ld	ix,mus_voices
	call	mus_first
	call	mus_add
	call	mus_add
	call	mus_add
	call	mus_drum
	pop	iy
	ret

; IX - voice: into the buffer. OUT: IX - next voice. Kills all
mus_first:
	call	mus_load
.loop:
	DUP	8
	add	hl,bc
	ld	a,h
	cp	ixl
	sbc	a,a
	and	MUS_LEVEL
	ld	(de),a
	inc	de
	EDUP
	dec	iyl
	jp	nz,.loop
	jr	mus_save

; The same, added to what is there
mus_add:
	call	mus_load
.loop:
	DUP	8
	add	hl,bc
	ld	a,h
	cp	ixl
	sbc	a,a
	and	MUS_LEVEL
	ex	de,hl
	add	a,(hl)
	ld	(hl),a
	inc	hl
	ex	de,hl
	EDUP
	dec	iyl
	jp	nz,.loop
; falls into mus_save

; HL - phase: kept. OUT: IX - next voice. Kills BC
mus_save:
	ld	ix,(mus_voice)
	ld	(ix + MV_PHASE),l
	ld	(ix + MV_PHASE + 1),h
	ld	bc,MV_SIZE
	add	ix,bc
	ret

; IX - voice. OUT: HL - phase, BC - step, IXL - width, DE - buffer, IYL - loops
mus_load:
	ld	(mus_voice),ix
	ld	l,(ix + MV_PHASE)
	ld	h,(ix + MV_PHASE + 1)
	ld	c,(ix + MV_INC)
	ld	b,(ix + MV_INC + 1)
	ld	a,(ix + MV_WIDTH)
	ld	ixl,a
	ld	de,(mus_ready)
	ld	iyl,MUS_FRAME / 8
	ret

; The drum takes all the sound while it lasts. 1 bit a sample. Kills A, BC, DE, HL
mus_drum:
	ld	hl,(mus_hit_left)
	ld	a,h
	or	l
	ret	z
	ld	b,MUS_FRAME / 8
	ld	a,h
	or	a
	jr	nz,.whole
	ld	a,l
	cp	b
	jr	nc,.whole
	ld	b,l			; the last of it
.whole:
	ld	e,b
	ld	d,0
	or	a
	sbc	hl,de
	ld	(mus_hit_left),hl
	ld	de,(mus_hit_ptr)
	ld	hl,(mus_ready)
.byte:
	ld	a,(de)
	inc	de
	ld	c,a
	DUP	8
	rlc	c
	sbc	a,a
	and	MUS_LEVEL * 4
	ld	(hl),a
	inc	hl
	EDUP
	djnz	.byte
	ld	(mus_hit_ptr),de
	ret

; Steps and widths of the voices for one frame. Kills all but IY
mus_seq:
	ld	a,(mus_tick)
	or	a
	call	z,mus_row
; bass
	ld	hl,(mus_bass_width)
	ld	a,h
	or	a
	jr	z,.arp			; before the first note
	ld	a,(hl)
	ld	(mus_bass + MV_WIDTH),a
	inc	hl
	ld	a,(hl)
	inc	a
	jr	z,.arp			; #FF: the width stays
	ld	(mus_bass_width),hl
; chord: every frame the next of its 4 notes
.arp:
	ld	a,(mus_bar_frame)
	and	3
	add	a,a
	ld	hl,(mus_chord)
	add	hl,a
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	ld	(mus_arp + MV_INC),de
	ld	a,(mus_bar)
	cp	2
	jr	nc,.beat
	ld	hl,mus_bar_frame	; two bars of the intro: slowly wider, 5..17
	ld	d,(hl)
	or	a
	jr	z,.ramp
	ld	a,d
	add	a,16 * MUS_ROW
	ld	d,a
.ramp:
	ld	e,21
	mul	d,e			; D = frame / 12
	ld	a,d
	add	a,5
	jr	.arp_width
.beat:
	ld	a,(mus_row_no)		; anew on every second row
	rra
	ld	a,(mus_tick)
	jr	nc,.even
	add	a,MUS_ROW
.even:
	ld	hl,mus_width_arp
	add	hl,a
	ld	a,(hl)
.arp_width:
	ld	(mus_arp + MV_WIDTH),a
	call	mus_lead_frame
; time
	ld	hl,mus_bar_frame
	inc	(hl)
	ld	hl,mus_tick
	inc	(hl)
	ld	a,(hl)
	cp	MUS_ROW
	ret	c
	ld	(hl),0
	ld	hl,mus_row_no
	inc	(hl)
	bit	4,(hl)
	ret	z
	ld	(hl),0
	xor	a
	ld	(mus_bar_frame),a
	ld	hl,mus_bar
	inc	(hl)
	ld	a,(hl)
	cp	MUS_BARS
	ret	c
	ld	(hl),0			; the song again
	ld	hl,mus_tune
	ld	(mus_tune_ptr),hl
	ret

; First frame of a row: bar, bass note, drum. Kills A, BC, DE, HL
mus_row:
	ld	a,(mus_row_no)
	or	a
	jr	nz,.same_bar
	ld	a,(mus_bar)
	ld	e,a
	ld	d,6
	mul	d,e
	ld	hl,mus_song
	add	hl,de
	ld	de,mus_bass_rows	; bass, drums, chord: 3 words in a row
	ld	bc,6
	ldir
.same_bar:
	ld	a,(mus_row_no)
	ld	hl,(mus_bass_rows)
	add	hl,a
	ld	a,(hl)
	or	a
	jr	z,.drum
	ld	de,mus_width_drive
	cp	4
	jr	nz,.note
	ld	de,mus_width_hold
	ld	a,1
.note:
	ld	(mus_bass_width),de
	add	a,a
	add	a,4 * 2 - 2		; after the 4 notes of the chord
	ld	hl,(mus_chord)
	add	hl,a
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	ld	(mus_bass + MV_INC),de
.drum:
	ld	a,(mus_row_no)
	ld	hl,(mus_drum_rows)
	add	hl,a
	ld	a,(hl)
	or	a
	ret	z
	dec	a
	add	a,a
	add	a,a
	ld	hl,mus_hits
	add	hl,a
	ld	de,mus_hit_ptr		; address, length: 2 words in a row
	ld	bc,4
	ldir
	ret

; The tune and its echo, one frame. Kills A, BC, DE, HL
mus_lead_frame:
	ld	a,(mus_note_left)
	or	a
	jr	nz,.goes
	ld	hl,(mus_tune_ptr)	; next note: frames, step or list
	ld	a,(hl)
	ld	(mus_note_left),a
	inc	hl
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	(mus_tune_ptr),hl
	ld	(mus_note),de
	ld	hl,mus_width_long
	cp	MUS_ROW + 1
	jr	nc,.long
	ld	hl,mus_width_short
.long:
	ld	(mus_note_width),hl
.goes:
	ld	de,(mus_note)
	bit	7,d
	jr	z,.step
	ex	de,hl			; list: its next step
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	(mus_note),hl
.step:
	ld	(mus_lead + MV_INC),de
	ld	hl,(mus_note_width)
	ld	c,(hl)			; C - width, B - of the echo
	inc	hl
	ld	b,(hl)
	inc	hl
	ld	a,(hl)
	inc	a
	jr	z,.stays		; #FF
	ld	(mus_note_width),hl
.stays:
	ld	hl,mus_note_left
	dec	(hl)
	jr	nz,.not_last
	ld	bc,MUS_LAST_ECHO * 256 + MUS_LAST_WIDTH
.not_last:
	ld	a,d
	or	e
	jr	nz,.sounds
	ld	bc,0			; rest
.sounds:
	ld	a,c
	ld	(mus_lead + MV_WIDTH),a
; ring of MUS_ECHO frames: the oldest goes to the echo, this one in its place
	push	de
	ld	a,(mus_ring_at)
	ld	e,a
	ld	d,3
	mul	d,e
	ld	hl,mus_ring
	add	hl,de
	pop	de
	inc	a
	cp	MUS_ECHO
	jr	c,.ring_set
	xor	a
.ring_set:
	ld	(mus_ring_at),a
	ld	a,(hl)
	ld	(mus_echo + MV_INC),a
	ld	(hl),e
	inc	hl
	ld	a,(hl)
	ld	(mus_echo + MV_INC + 1),a
	ld	(hl),d
	inc	hl
	ld	a,(hl)
	ld	(mus_echo + MV_WIDTH),a
	ld	(hl),b
	ld	hl,(mus_echo + MV_INC)	; a little lower: - 1/256
	ld	e,h
	ld	d,0
	or	a
	sbc	hl,de
	ld	(mus_echo + MV_INC),hl
	ret

; As Sound.dma_prog
mus_dma:
	db	#C3			; WR6 reset
	db	#7D			; WR0: A -> B, transfer, address + length follow
.src:
	dw	0			; buffer, set by mus_frame
	dw	MUS_FRAME
	db	#54, #02		; WR1: A = memory, increment, 2 cycles
	db	#68, #22, MUS_PRESCALER	; WR2: B = I/O, fixed, 2 cycles + prescaler
	db	#CD			; WR4: burst, port B address follows
	dw	SND_PORT
	db	#82			; WR5: stop at the end
	db	#CF			; WR6 load
	db	#87			; WR6 enable
mus_dma_end:

	include	"_music.asm"

mus_voice:	dw	0		; voice being mixed
mus_ready:	dw	0		; mus_frame: plays next; mus_mix writes it
mus_other:	dw	0		; plays now
mus_tune_ptr:	dw	0		; next note
; all 0 at the start
mus_vars:
mus_voices:				; MV_*
mus_bass:	block	MV_SIZE, 0
mus_arp:	block	MV_SIZE, 0
mus_lead:	block	MV_SIZE, 0
mus_echo:	block	MV_SIZE, 0
mus_tick:	db	0		; frame in the row
mus_row_no:	db	0		; row in the bar, 0..15
mus_bar:	db	0
mus_bar_frame:	db	0		; frame in the bar
mus_bass_rows:	dw	0		; } row of mus_song
mus_drum_rows:	dw	0		; }
mus_chord:	dw	0		; }
mus_bass_width:	dw	0		; width of this frame, 0 = no note yet
mus_hit_ptr:	dw	0		; } drum: next byte
mus_hit_left:	dw	0		; } bytes left
mus_note:	dw	0		; step of the note, or address of its next step
mus_note_left:	db	0		; frames
mus_note_width:	dw	0		; widths of this frame
mus_ring_at:	db	0
mus_ring:	block	MUS_ECHO * 3, 0	; step, width of the echo
mus_vars_end:
MUS_FILE_END		equ	$		; the rest is not in the file
mus_buf_a		equ	#10000 - MUS_FRAME * 2
mus_buf_b		equ	mus_buf_a + MUS_FRAME
	ASSERT	MUS_FILE_END <= mus_buf_a
