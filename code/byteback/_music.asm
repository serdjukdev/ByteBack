; Пишет assets/byteback/music/make_music.py, руками не править.
; Ноты и таблицы музыки заставки, читает music.asm.

MUS_RATE	equ	43750
MUS_ROW	equ	5	; frames a row, 16 rows a bar
MUS_BARS	equ	20

mus_song:	; bar: bass, drums, chord
	dw	mus_bass_hold, mus_drums_0, mus_chord_Em
	dw	mus_bass_hold, mus_drums_1, mus_chord_Em
	dw	mus_bass_drive, mus_drums_2, mus_chord_Em
	dw	mus_bass_drive, mus_drums_2, mus_chord_C
	dw	mus_bass_drive, mus_drums_2, mus_chord_D
	dw	mus_bass_drive, mus_drums_3, mus_chord_B
	dw	mus_bass_drive, mus_drums_2, mus_chord_Em
	dw	mus_bass_drive, mus_drums_2, mus_chord_C
	dw	mus_bass_drive, mus_drums_2, mus_chord_G
	dw	mus_bass_drive, mus_drums_3, mus_chord_D
	dw	mus_bass_drive, mus_drums_2, mus_chord_Em
	dw	mus_bass_drive, mus_drums_2, mus_chord_C
	dw	mus_bass_drive, mus_drums_2, mus_chord_Am
	dw	mus_bass_drive, mus_drums_3, mus_chord_B
	dw	mus_bass_jump, mus_drums_2, mus_chord_Em
	dw	mus_bass_jump, mus_drums_2, mus_chord_C
	dw	mus_bass_jump, mus_drums_2, mus_chord_Am
	dw	mus_bass_jump, mus_drums_3, mus_chord_B
	dw	mus_bass_drive, mus_drums_2, mus_chord_Em
	dw	mus_bass_drive, mus_drums_3, mus_chord_Em
; chord: 4 notes of the arpeggio; bass - root, octave, fifth
mus_chord_Em:
	dw	#01EE, #024B, #02E4, #03DC, #007B, #00F7, #00B9
mus_chord_C:
	dw	#0188, #01EE, #024B, #0310, #0062, #00C4, #0093
mus_chord_G:
	dw	#01B8, #024B, #02E4, #0370, #0093, #0126, #00DC
mus_chord_D:
	dw	#01B8, #022A, #0293, #0370, #006E, #00DC, #00A5
mus_chord_Am:
	dw	#0188, #01EE, #0293, #0310, #00A5, #014A, #00F7
mus_chord_B:
	dw	#01D2, #022A, #02E4, #03A4, #00B9, #0172, #0115
; 16 rows: 0 - nothing, 1 root, 2 octave, 3 fifth, 4 - root held
mus_bass_hold:
	db	4, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
mus_bass_drive:
	db	1, 0, 1, 2, 1, 0, 1, 2, 1, 0, 1, 2, 1, 2, 3, 2
mus_bass_jump:
	db	1, 2, 0, 1, 2, 0, 1, 2, 1, 2, 0, 1, 2, 0, 3, 2
; 16 rows: 0 - nothing, 1 kick, 2 snare, 3 hat
mus_drums_0:
	db	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
mus_drums_1:
	db	0, 0, 0, 0, 0, 0, 0, 0, 3, 0, 3, 0, 3, 3, 3, 3
mus_drums_2:
	db	1, 0, 3, 0, 2, 0, 3, 0, 1, 0, 1, 0, 2, 0, 3, 3
mus_drums_3:
	db	1, 0, 3, 0, 2, 0, 3, 0, 1, 0, 2, 0, 2, 2, 2, 2
; pulse widths by frames, #FF = the one before stays
mus_width_drive:
	db	128, 116, 105, 93, 82, 70, 59, 47, 36, 31, 0, 255
mus_width_hold:
	db	77, 255
mus_width_arp:
	db	44, 39, 35, 31, 27, 23, 19, 15, 11, 8
; the tune: width, width of its echo
mus_width_long:
	db	87, 33, 84, 32, 81, 31, 79, 30, 76, 29, 73, 28, 70, 27, 67, 26
	db	65, 25, 62, 23, 59, 22, 56, 21, 53, 20, 50, 19, 48, 18, 45, 17
	db	42, 16, 39, 15, 36, 14, 34, 13, 31, 12, 28, 11, 25, 10, 23, 9
	db	255
mus_width_short:
	db	67, 25, 64, 24, 61, 23, 58, 22, 55, 21, 255
MUS_LAST_WIDTH	equ	8
MUS_LAST_ECHO	equ	3
mus_tune:	; frames, phase step or a list of them; step 0 - rest
	db	5
	dw	#03DC
	db	5
	dw	#05C8
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#05C8
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#05C8
	db	5
	dw	#03DC
	db	5
	dw	#05C8
	db	5
	dw	#05C8
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#05C8
	db	5
	dw	#03DC
	db	5
	dw	#05C8
	db	5
	dw	#03DC
	db	5
	dw	#05C8
	db	5
	dw	#03DC
	db	5
	dw	#05C8
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#05C8
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#05C8
	db	5
	dw	#03DC
	db	5
	dw	#05C8
	db	5
	dw	#03DC
	db	5
	dw	#07B7
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#07B7
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#07B7
	db	5
	dw	#03DC
	db	5
	dw	#07B7
	db	5
	dw	#07B7
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#07B7
	db	5
	dw	#03DC
	db	5
	dw	#07B7
	db	5
	dw	#03DC
	db	5
	dw	#07B7
	db	5
	dw	#03DC
	db	5
	dw	#07B7
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#07B7
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#07B7
	db	5
	dw	#03DC
	db	5
	dw	#07B7
	db	5
	dw	#0454
	db	5
	dw	#08A9
	db	5
	dw	#0454
	db	5
	dw	#0454
	db	5
	dw	#0454
	db	5
	dw	#0454
	db	5
	dw	#08A9
	db	5
	dw	#0454
	db	5
	dw	#0454
	db	5
	dw	#08A9
	db	5
	dw	#0454
	db	5
	dw	#08A9
	db	5
	dw	#08A9
	db	5
	dw	#0454
	db	5
	dw	#0454
	db	5
	dw	#08A9
	db	5
	dw	#0454
	db	5
	dw	#08A9
	db	5
	dw	#0454
	db	5
	dw	#08A9
	db	5
	dw	#0454
	db	5
	dw	#08A9
	db	5
	dw	#0454
	db	5
	dw	#0454
	db	5
	dw	#0454
	db	5
	dw	#08A9
	db	5
	dw	#0454
	db	5
	dw	#0454
	db	5
	dw	#0454
	db	5
	dw	#08A9
	db	5
	dw	#0454
	db	5
	dw	#08A9
	db	15
	dw	mus_strip_0
	db	5
	dw	#0454
	db	10
	dw	#0496
	db	10
	dw	#0454
	db	10
	dw	#03DC
	db	10
	dw	#0370
	db	20
	dw	mus_strip_1
	db	15
	dw	mus_strip_2
	db	5
	dw	#0370
	db	10
	dw	#03DC
	db	10
	dw	#0496
	db	30
	dw	mus_strip_3
	db	10
	dw	#0000
	db	15
	dw	mus_strip_4
	db	5
	dw	#03DC
	db	10
	dw	#0496
	db	10
	dw	#0526
	db	20
	dw	mus_strip_5
	db	10
	dw	#0526
	db	10
	dw	#0496
	db	30
	dw	mus_strip_6
	db	10
	dw	#0454
	db	20
	dw	mus_strip_7
	db	10
	dw	#03DC
	db	10
	dw	#0454
	db	15
	dw	mus_strip_8
	db	5
	dw	#0454
	db	10
	dw	#0496
	db	10
	dw	#0526
	db	10
	dw	#05C8
	db	10
	dw	#0526
	db	20
	dw	mus_strip_9
	db	15
	dw	mus_strip_0
	db	5
	dw	#0496
	db	20
	dw	mus_strip_10
	db	10
	dw	#05C8
	db	10
	dw	#0526
	db	20
	dw	mus_strip_11
	db	15
	dw	mus_strip_6
	db	5
	dw	#05C8
	db	10
	dw	#0620
	db	10
	dw	#05C8
	db	10
	dw	#0526
	db	10
	dw	#0496
	db	20
	dw	mus_strip_12
	db	20
	dw	mus_strip_13
	db	10
	dw	#03A4
	db	10
	dw	#0454
	db	30
	dw	mus_strip_14
	db	10
	dw	#0000
	db	5
	dw	#03DC
	db	5
	dw	#0496
	db	5
	dw	#05C8
	db	5
	dw	#07B7
	db	5
	dw	#05C8
	db	5
	dw	#0496
	db	5
	dw	#03DC
	db	5
	dw	#0496
	db	5
	dw	#05C8
	db	5
	dw	#07B7
	db	5
	dw	#092D
	db	5
	dw	#07B7
	db	5
	dw	#05C8
	db	5
	dw	#0496
	db	5
	dw	#0454
	db	5
	dw	#0496
	db	5
	dw	#0310
	db	5
	dw	#03DC
	db	5
	dw	#0496
	db	5
	dw	#0620
	db	5
	dw	#0496
	db	5
	dw	#03DC
	db	5
	dw	#0310
	db	5
	dw	#03DC
	db	5
	dw	#0496
	db	5
	dw	#0620
	db	5
	dw	#07B7
	db	5
	dw	#0620
	db	5
	dw	#0496
	db	5
	dw	#03DC
	db	5
	dw	#0370
	db	5
	dw	#03DC
	db	5
	dw	#0526
	db	5
	dw	#0620
	db	5
	dw	#07B7
	db	5
	dw	#0A4C
	db	5
	dw	#07B7
	db	5
	dw	#0620
	db	5
	dw	#0526
	db	5
	dw	#05C8
	db	5
	dw	#0620
	db	5
	dw	#05C8
	db	5
	dw	#0526
	db	5
	dw	#0496
	db	5
	dw	#03DC
	db	5
	dw	#0496
	db	5
	dw	#0526
	db	5
	dw	#05C8
	db	5
	dw	#05C8
	db	5
	dw	#0454
	db	5
	dw	#03A4
	db	5
	dw	#02E4
	db	5
	dw	#03A4
	db	5
	dw	#0454
	db	5
	dw	#05C8
	db	5
	dw	#0748
	db	5
	dw	#08A9
	db	5
	dw	#0748
	db	5
	dw	#05C8
	db	5
	dw	#0454
	db	5
	dw	#0526
	db	5
	dw	#0496
	db	5
	dw	#0454
	db	5
	dw	#03A4
	db	5
	dw	#03DC
	db	5
	dw	#0B8F
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#0B8F
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#0B8F
	db	5
	dw	#03DC
	db	5
	dw	#0B8F
	db	5
	dw	#0B8F
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#0B8F
	db	5
	dw	#03DC
	db	5
	dw	#0B8F
	db	5
	dw	#03DC
	db	5
	dw	#0B8F
	db	5
	dw	#03DC
	db	5
	dw	#0B8F
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#0B8F
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#03DC
	db	5
	dw	#0B8F
	db	5
	dw	#03DC
	db	5
	dw	#0B8F
mus_strip_0:
	dw	#03DC, #03DC, #03DC, #03DC, #03DC, #03DC, #03DC, #03DC, #03DC, #03DC, #03E6, #03EC
	dw	#03E8, #03DE, #03D2
mus_strip_1:
	dw	#02E4, #02E4, #02E4, #02E4, #02E4, #02E4, #02E4, #02E4, #02E4, #02E4, #02EC, #02F0
	dw	#02ED, #02E6, #02DD, #02D8, #02DA, #02E0, #02E9, #02EF
mus_strip_2:
	dw	#0310, #0310, #0310, #0310, #0310, #0310, #0310, #0310, #0310, #0310, #0319, #031D
	dw	#031A, #0312, #0309
mus_strip_3:
	dw	#046E, #0448, #0422, #03FE, #03DC, #03DC, #03DC, #03DC, #03DC, #03DC, #03E6, #03EC
	dw	#03E8, #03DE, #03D2, #03CC, #03CE, #03D7, #03E3, #03EB, #03EA, #03E2, #03D6, #03CE
	dw	#03CC, #03D3, #03DE, #03E8, #03EC, #03E6
mus_strip_4:
	dw	#0370, #0370, #0370, #0370, #0370, #0370, #0370, #0370, #0370, #0370, #037A, #037E
	dw	#037B, #0372, #0368
mus_strip_5:
	dw	#0545, #0565, #0585, #05A6, #05C8, #05C8, #05C8, #05C8, #05C8, #05C8, #05D8, #05E0
	dw	#05DA, #05CB, #05BA, #05B0, #05B3, #05C1, #05D2, #05DE
mus_strip_6:
	dw	#0526, #0526, #0526, #0526, #0526, #0526, #0526, #0526, #0526, #0526, #0535, #053C
	dw	#0537, #0529, #051A, #0512, #0514, #0520, #0530, #053A, #053A, #052F, #051F, #0514
	dw	#0512, #051B, #052A, #0537, #053C, #0534
mus_strip_7:
	dw	#0370, #0370, #0370, #0370, #0370, #0370, #0370, #0370, #0370, #0370, #037A, #037E
	dw	#037B, #0372, #0368, #0362, #0364, #036C, #0376, #037D
mus_strip_8:
	dw	#0496, #0496, #0496, #0496, #0496, #0496, #0496, #0496, #0496, #0496, #04A3, #04A9
	dw	#04A5, #0499, #048C
mus_strip_9:
	dw	#0508, #04EB, #04CE, #04B2, #0496, #0496, #0496, #0496, #0496, #0496, #04A3, #04A9
	dw	#04A5, #0499, #048C, #0484, #0486, #0491, #049F, #04A8
mus_strip_10:
	dw	#04DC, #0526, #0575, #05C8, #0620, #0620, #0620, #0620, #0620, #0620, #0631, #0639
	dw	#0633, #0623, #0611, #0607, #060A, #0619, #062B, #0638
mus_strip_11:
	dw	#0496, #0496, #0496, #0496, #0496, #0496, #0496, #0496, #0496, #0496, #04A3, #04A9
	dw	#04A5, #0499, #048C, #0484, #0486, #0491, #049F, #04A8
mus_strip_12:
	dw	#03DC, #03DC, #03DC, #03DC, #03DC, #03DC, #03DC, #03DC, #03DC, #03DC, #03E6, #03EC
	dw	#03E8, #03DE, #03D2, #03CC, #03CE, #03D7, #03E3, #03EB
mus_strip_13:
	dw	#0454, #0454, #0454, #0454, #0454, #0454, #0454, #0454, #0454, #0454, #0461, #0467
	dw	#0463, #0457, #044A, #0443, #0445, #044F, #045D, #0465
mus_strip_14:
	dw	#0496, #04DC, #0526, #0575, #05C8, #05C8, #05C8, #05C8, #05C8, #05C8, #05D8, #05E0
	dw	#05DA, #05CB, #05BA, #05B0, #05B3, #05C1, #05D2, #05DE, #05DE, #05D2, #05C0, #05B3
	dw	#05B1, #05BB, #05CC, #05DB, #05E0, #05D7
mus_hits:	; address, bytes
	dw	mus_hit_k, 273
	dw	mus_hit_s, 246
	dw	mus_hit_h, 54
mus_hit_k:
	db	255, 255, 255, 255, 255, 255, 255, 255, 255, 192, 0, 0, 0, 0, 0, 0
	db	0, 0, 0, 63, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 224, 0
	db	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 3, 255, 255, 255, 255, 255
	db	255, 255, 255, 255, 255, 255, 255, 255, 240, 0, 0, 0, 0, 0, 0, 0
	db	0, 0, 0, 0, 0, 0, 0, 1, 255, 255, 255, 255, 255, 255, 255, 255
	db	255, 255, 255, 255, 255, 255, 255, 255, 255, 240, 0, 0, 0, 0, 0, 0
	db	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 3, 255, 255
	db	255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255
	db	255, 255, 255, 255, 255, 128, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	db	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	db	15, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255
	db	255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255
	db	224, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	db	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	db	0, 0, 0, 0, 0, 31, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255
	db	255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255
	db	255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 240
	db	0
mus_hit_s:
	db	227, 254, 7, 255, 241, 199, 252, 113, 255, 224, 14, 0, 252, 127, 207, 252
	db	15, 192, 31, 240, 63, 0, 1, 248, 28, 112, 7, 3, 241, 192, 252, 127
	db	255, 252, 112, 63, 227, 254, 63, 31, 143, 199, 224, 78, 63, 224, 0, 0
	db	252, 1, 248, 224, 14, 56, 28, 1, 248, 228, 113, 255, 3, 254, 56, 252
	db	127, 255, 224, 15, 255, 0, 126, 7, 31, 143, 192, 28, 127, 192, 224, 113
	db	255, 3, 142, 56, 252, 113, 199, 28, 126, 56, 31, 128, 0, 0, 0, 63
	db	224, 14, 56, 0, 0, 0, 3, 128, 7, 31, 143, 199, 31, 142, 0, 28
	db	14, 56, 3, 129, 192, 224, 1, 248, 3, 128, 0, 0, 0, 0, 3, 128
	db	0, 28, 1, 248, 252, 112, 0, 224, 0, 0, 0, 0, 0, 227, 129, 192
	db	28, 0, 56, 0, 0, 56, 227, 240, 56, 0, 126, 0, 31, 128, 0, 224
	db	0, 7, 0, 1, 248, 28, 1, 248, 31, 142, 0, 0, 1, 248, 0, 0
	db	0, 0, 0, 0, 28, 126, 0, 224, 113, 192, 0, 14, 0, 227, 128, 0
	db	0, 0, 0, 3, 128, 56, 0, 112, 0, 28, 0, 0, 0, 0, 0, 0
	db	1, 192, 0, 112, 0, 224, 0, 56, 0, 0, 0, 28, 14, 0, 0, 0
	db	0, 28, 0, 0, 0, 0, 0, 28, 14, 56, 0, 0, 0, 0, 0, 0
	db	0, 0, 0, 0, 0, 0
mus_hit_h:
	db	42, 30, 223, 155, 146, 166, 26, 57, 14, 131, 49, 17, 38, 168, 129, 253
	db	66, 176, 10, 64, 8, 145, 85, 98, 35, 52, 128, 165, 193, 0, 0, 192
	db	4, 72, 40, 0, 135, 0, 0, 0, 0, 2, 0, 12, 16, 0, 0, 128
	db	192, 0, 128, 16, 0, 8
