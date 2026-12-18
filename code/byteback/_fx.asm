; Пишет assets/byteback/sounds/make_sounds.py, руками не править.
; Звуки BYTE BACK, играет fx.asm. Больше номер - важнее.

FX_STEP_1	equ	1	; шаг
FX_STEP_2	equ	2	; шаг другой ногой
FX_SLEEP	equ	3	; герой сел и заснул
FX_TAKE	equ	4	; взял паяльник
FX_FOOD	equ	5	; батарейка: зарядка
FX_LAMP	equ	6	; лампочка: щёлкнула и зажглась
FX_BYTE	equ	7	; взял байт
FX_ZAP	equ	8	; конденсатор: разряд, жуки замерли
FX_FIGHT	equ	9	; драка, пока идёт бой
FX_WON	equ	10	; жук побеждён
FX_DEAD	equ	11	; жук победил
FX_STARVED	equ	12	; батарейка села
FX_WIN	equ	13	; байт на месте, программа загрузилась
FX_TICK	equ	14	; энергия на исходе, тикает; только второй голос

fx_table:
	dw	fx_step_1
	dw	fx_step_2
	dw	fx_sleep
	dw	fx_take
	dw	fx_food
	dw	fx_lamp
	dw	fx_byte
	dw	fx_zap
	dw	fx_fight
	dw	fx_won
	dw	fx_dead
	dw	fx_starved
	dw	fx_win
	dw	fx_tick
; frames, phase step, its change a frame, width, its change; 0 - end, #FF - again
fx_step_1:
	db	1
	dw	#026A, #0000
	db	40, 0
	db	0
fx_step_2:
	db	1
	dw	#01CD, #0000
	db	40, 0
	db	0
fx_sleep:
	db	10
	dw	#04D4, #FFC9
	db	48, 253
	db	6
	dw	#0000, #0000
	db	255, 0
	db	14
	dw	#03DD, #FFD7
	db	40, 254
	db	0
fx_take:
	db	2
	dw	#0A9B, #0000
	db	96, 0
	db	2
	dw	#0FE6, #0000
	db	96, 0
	db	7
	dw	#153A, #0000
	db	80, 244
	db	0
fx_food:
	db	10
	dw	#0293, #01AE
	db	40, 7
	db	1
	dw	#0000, #0000
	db	255, 0
	db	2
	dw	#0FE6, #0000
	db	64, 0
	db	7
	dw	#153A, #0000
	db	80, 244
	db	0
fx_lamp:
	db	1
	dw	#70A4, #0000
	db	0, 0
	db	2
	dw	#0000, #0000
	db	255, 0
	db	2
	dw	#0FE6, #0000
	db	40, 0
	db	2
	dw	#153A, #0000
	db	48, 0
	db	14
	dw	#1FCC, #0000
	db	64, 252
	db	0
fx_byte:
	db	3
	dw	#0A9B, #0000
	db	96, 0
	db	3
	dw	#0C9E, #0000
	db	96, 0
	db	3
	dw	#0FE6, #0000
	db	96, 0
	db	2
	dw	#153A, #0000
	db	96, 0
	db	2
	dw	#0FE6, #0000
	db	96, 0
	db	2
	dw	#153A, #0000
	db	96, 0
	db	2
	dw	#193B, #0000
	db	96, 0
	db	12
	dw	#1FCC, #0000
	db	90, 249
	db	0
fx_zap:
	db	2
	dw	#90D3, #AF8B
	db	0, 0
	db	3
	dw	#29D7, #EF1B
	db	100, 236
	db	2
	dw	#70A4, #B797
	db	0, 0
	db	4
	dw	#1823, #F8EC
	db	90, 243
	db	1
	dw	#5075, #0000
	db	0, 0
	db	14
	dw	#0218, #FFEA
	db	60, 252
	db	0
fx_fight:
	db	2
	dw	#608D, #B796
	db	0, 0
	db	2
	dw	#0187, #FF70
	db	110, 0
	db	1
	dw	#90D3, #0000
	db	0, 0
	db	3
	dw	#06C2, #FD59
	db	80, 0
	db	2
	dw	#3046, #E309
	db	0, 0
	db	3
	dw	#0120, #007C
	db	100, 0
	db	1
	dw	#0B44, #0000
	db	40, 0
	db	2
	dw	#80BB, #A780
	db	0, 0
	db	2
	dw	#038A, #FD6D
	db	110, 0
	db	#FF
fx_won:
	db	3
	dw	#70A4, #CEEC
	db	0, 0
	db	3
	dw	#0C9E, #0000
	db	96, 0
	db	3
	dw	#0FE6, #0000
	db	96, 0
	db	2
	dw	#12E8, #0000
	db	96, 0
	db	10
	dw	#153A, #0000
	db	100, 246
	db	0
fx_dead:
	db	4
	dw	#90D3, #DD23
	db	0, 0
	db	7
	dw	#09FA, #FF25
	db	96, 0
	db	7
	dw	#0790, #FF4E
	db	96, 0
	db	7
	dw	#05A2, #FF69
	db	96, 0
	db	18
	dw	#042F, #FFCA
	db	120, 253
	db	14
	dw	#1823, #FE65
	db	0, 0
	db	0
fx_starved:
	db	45
	dw	#0C3B, #FFBD
	db	90, 0
	db	4
	dw	#0000, #0000
	db	255, 0
	db	1
	dw	#00F7, #0000
	db	96, 0
	db	7
	dw	#0000, #0000
	db	255, 0
	db	1
	dw	#00CE, #0000
	db	96, 0
	db	11
	dw	#0000, #0000
	db	255, 0
	db	1
	dw	#00AD, #0000
	db	96, 0
	db	0
fx_win:
	db	4
	dw	#07F3, #0000
	db	96, 0
	db	4
	dw	#0A9B, #0000
	db	96, 0
	db	4
	dw	#0C9E, #0000
	db	96, 0
	db	8
	dw	#0FE6, #0000
	db	110, 248
	db	4
	dw	#0E29, #0000
	db	96, 0
	db	4
	dw	#0FE6, #0000
	db	96, 0
	db	8
	dw	#12E8, #0000
	db	110, 248
	db	1
	dw	#0A9B, #0000
	db	110, 0
	db	1
	dw	#0D5F, #0000
	db	110, 0
	db	1
	dw	#0FE6, #0000
	db	110, 0
	db	1
	dw	#153A, #0000
	db	110, 0
	db	1
	dw	#0A9B, #0000
	db	80, 0
	db	1
	dw	#0D5F, #0000
	db	80, 0
	db	1
	dw	#0FE6, #0000
	db	80, 0
	db	1
	dw	#153A, #0000
	db	80, 0
	db	1
	dw	#0A9B, #0000
	db	55, 0
	db	1
	dw	#0D5F, #0000
	db	55, 0
	db	1
	dw	#0FE6, #0000
	db	55, 0
	db	1
	dw	#153A, #0000
	db	55, 0
	db	1
	dw	#0A9B, #0000
	db	35, 0
	db	1
	dw	#0D5F, #0000
	db	35, 0
	db	1
	dw	#0FE6, #0000
	db	35, 0
	db	1
	dw	#153A, #0000
	db	35, 0
	db	1
	dw	#0A9B, #0000
	db	20, 0
	db	1
	dw	#0D5F, #0000
	db	20, 0
	db	1
	dw	#0FE6, #0000
	db	20, 0
	db	1
	dw	#153A, #0000
	db	20, 0
	db	1
	dw	#0A9B, #0000
	db	10, 0
	db	1
	dw	#0D5F, #0000
	db	10, 0
	db	1
	dw	#0FE6, #0000
	db	10, 0
	db	1
	dw	#153A, #0000
	db	10, 0
	db	16
	dw	#153A, #0000
	db	60, 253
	db	0
fx_tick:
	db	1
	dw	#1CF7, #0000
	db	24, 0
	db	0
