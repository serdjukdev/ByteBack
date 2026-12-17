; Ввод: клавиатура (W A S D, Space) и джойстик 1 (MD или Kempston) -> биты ACT_*.

	module	Input

ACT_LEFT:   equ 1
ACT_RIGHT:  equ 2
ACT_UP:     equ 4
ACT_DOWN:   equ 8
ACT_JUMP:   equ 16
ACT_FIRE:   equ 32
ACT_FIRE2:  equ 64
ACT_START:  equ 128

ACT_COUNT:  equ 8		; сколько действий в keymap / joymap
JOY1_PORT:  equ #1F		; MD 1 / Kempston 1, 1 = нажато
state:      db 0    ; текущий кадр, бит = 1 если действие активно
state_prev: db 0    ; прошлый кадр
pressed:    db 0    ; только что нажато (edge): state & ~prev
released:   db 0    ; только что отпущено:      ~state & prev

; порядок строк обеих таблиц = порядок бит в state, ACT_LEFT первый
keymap:
	db	#FD, %00000001    ; ACT_LEFT
	db	#FD, %00000100    ; ACT_RIGHT
	db	#FB, %00000010    ; ACT_UP
	db	#FD, %00000010    ; ACT_DOWN
	db	#7F, %00000010    ; ACT_JUMP  - Symbol Shift (no jump in the game)
	db	#7F, %00000001    ; ACT_FIRE  - Space
	db	#7F, %00000100    ; ACT_FIRE2 - M
	db	#BF, %00000001    ; ACT_START - Enter

; маски бит в JOY1_PORT
joymap:
	db	%00000010         ; ACT_LEFT
	db	%00000001         ; ACT_RIGHT
	db	%00001000         ; ACT_UP
	db	%00000100         ; ACT_DOWN
	db	%00100000         ; ACT_JUMP  - C (no jump in the game)
	db	%00010000         ; ACT_FIRE  - B, fire 1
	db	%01000000         ; ACT_FIRE2 - A
	db	%10000000         ; ACT_START - Start

; + выставить джою 1 режим MD, прочие биты nextreg 0x05 не трогая
init:
	ld	bc,#243B
	ld	a,#05
	out	(c),a
	inc	b			; bc = #253B, данные регистра
	in	a,(c)
	and	%00110111		; свои биты - 7:6 и 3
	or	%01001000		; MD 1 = %101
	out	(c),a
	ret

; Once a frame: state, pressed, released. Kills A, BC, DE, HL
scan:
	ld	a,(state)
	ld	(state_prev),a
	xor	a
	ld	(state),a
	ld	c,1              ; C = текущий бит
	ld	hl,keymap
	ld	b,ACT_COUNT
.loop:
	push	bc
	ld	b,(hl)           ; PORT
	inc	hl
	ld	c,#FE           
	in	a,(c)
	and	(hl)           ; BIT_MASK
	inc	hl
	pop	bc
	jr	nz,.not_pressed
	; нажато — установить соответствующий бит в state
	ld	a,(state)
	or	c
	ld	(state),a
.not_pressed:
	rlc	c
	djnz	.loop

	call	scan_joy

	ld	a,(state)
	ld	b,a
	ld	a,(state_prev)
	cpl
	and	b
	ld	(pressed),a     ; state & ~prev

	ld	a,(state_prev)
	ld	b,a
	ld	a,(state)
	cpl
	and	b
	ld	(released),a   ; ~state & prev
	ret

; + долить в state биты джойстика
scan_joy:
	ld	bc,JOY1_PORT
	in	a,(c)
	ld	e,a
	ld	a,(state)
	ld	d,a
	ld	hl,joymap
	ld	c,1              ; C = текущий бит
	ld	b,ACT_COUNT
.loop:
	ld	a,(hl)
	inc	hl
	and	e
	jr	z,.not_pressed
	ld	a,d
	or	c
	ld	d,a
.not_pressed:
	rlc	c
	djnz	.loop
	ld	a,d
	ld	(state),a
	ret

	endmodule
