; Сложность: числа генератора, строка выбора на заставке со стрелками, счёт побед.
; Lies with the launcher code (pages #04-#05), not in the game page BBK_PAGE:
; that one is full. The word and the score - tilemap.asm, arrows - sprites,
; the choice and the score are kept by save.asm.

	module	Difficulty

; Сложность. LOOPS - сколько стен пробить ради кольцевых путей, 0..255:
; больше - больше обходов, путь до байта короче, легче.
; NODES - не ближе скольких узлов от старта лежит байт, 1..253 (1 узел = 2 хода):
; меньше - ближе, легче. Места на таком расстоянии нет - лабиринт строится заново,
; стен пробивается на BBK_LOOPS_STEP меньше (maze.asm); много колец и большое
; NODES - экран дольше чёрный.
; MOBS - жуков, 1..BBK_MOBS (mobs.asm, места под жуков); паяльников столько же.
; FOODS - батареек, LAMPS - лампочек, 1..255.
DIFF_EASY_LOOPS		equ	60
DIFF_EASY_NODES		equ	50
DIFF_EASY_MOBS		equ	32
DIFF_EASY_FOODS		equ	36
DIFF_EASY_LAMPS		equ	18
DIFF_NORMAL_LOOPS	equ	40
DIFF_NORMAL_NODES	equ	70
DIFF_NORMAL_MOBS	equ	40
DIFF_NORMAL_FOODS	equ	28
DIFF_NORMAL_LAMPS	equ	12
DIFF_HARD_LOOPS		equ	20
DIFF_HARD_NODES		equ	100
DIFF_HARD_MOBS		equ	48
DIFF_HARD_FOODS		equ	24
DIFF_HARD_LAMPS		equ	12
DIFF_START		equ	1		; 0 easy, 1 normal, 2 hard: пока нет файла сохранения
DIFFS			equ	3

ROW_DIFF		equ	9		; ряд ULA 0..23: слово сложности, 40 знаков в ряду
ROW_STATS		equ	14		; ряд ULA 1..20: первая строка счёта; узкие буквы, 80 знаков в ряду
STATS_COL		equ	0		; столбец счёта из 80: 0 - левый край тайлмапа (на бордюре), 8 - левый край картинки
STATS_ROWS		equ	6		; строк счёта: сложность, победы, поражения, процент, лучшее время, лучшая серия
STATS_WIDTH		equ	16		; ширина счёта, знаков из 80: самая длинная строка + 1 или больше
	ASSERT	STATS_COL + STATS_WIDTH <= 80
MEDAL_X			equ	(STATS_COL + 7) * 4	; медаль справа от названия сложности: x спрайта (0 - левый край бордюра)
MEDAL_Y			equ	32 + ROW_STATS * 8 - 4
MEDAL_SPEED		equ	8		; кадров на кадр медали: 2, 4, 8, 16
ARROW_GAP		equ	4		; пикселей между словом и стрелкой
ARROW_SWING		equ	6		; на сколько пикселей стрелки отходят от слова и назад, 0..15
ATTR_DIFF		equ	8 << 4		; палитра слова: номер в colours
ATTR_STATS		equ	9 << 4		; палитра счёта

SPR_ARROW		equ	ByteBack.HELP_PICS	; sprites: left arrow, right arrow, medal
SPR_MEDAL		equ	SPR_ARROW + 2
ARROW_Y			equ	32 + ROW_DIFF * 8 - 4	; у слова сложности; у кода - ниже, arrows_place
ARROW_MIRROR		equ	%00001000	; sprite attribute 2: X mirror
	ASSERT	SPR_MEDAL < ByteBack.SPR_POOL && ByteBack.MEDAL_FRAMES == 4
	ASSERT	MEDAL_SPEED == 2 || MEDAL_SPEED == 4 || MEDAL_SPEED == 8 || MEDAL_SPEED == 16
	ASSERT	ARROW_SWING <= 15 && ROW_DIFF <= 23
	ASSERT	DIFF_EASY_NODES >= 1 && DIFF_EASY_NODES < ByteBack.STEPS_MAX
	ASSERT	DIFF_NORMAL_NODES >= 1 && DIFF_NORMAL_NODES < ByteBack.STEPS_MAX
	ASSERT	DIFF_HARD_NODES >= 1 && DIFF_HARD_NODES < ByteBack.STEPS_MAX
	ASSERT	DIFF_EASY_MOBS >= 1 && DIFF_EASY_MOBS <= ByteBack.BBK_MOBS
	ASSERT	DIFF_NORMAL_MOBS >= 1 && DIFF_NORMAL_MOBS <= ByteBack.BBK_MOBS
	ASSERT	DIFF_HARD_MOBS >= 1 && DIFF_HARD_MOBS <= ByteBack.BBK_MOBS
	ASSERT	DIFF_EASY_FOODS >= 1 && DIFF_NORMAL_FOODS >= 1 && DIFF_HARD_FOODS >= 1
	ASSERT	DIFF_EASY_LAMPS >= 1 && DIFF_NORMAL_LAMPS >= 1 && DIFF_HARD_LAMPS >= 1

; OUT: HL - numbers of the chosen difficulty: loops, nodes + 1, mobs, foods,
; lamps, name. Kills A, B
params:
	ld	a,(Save.difficulty)
	ld	b,a
	add	a,a
	add	a,a
	add	a,a
	sub	b			; DIFF_SIZE
	ld	hl,table
	add	hl,a
	ret

; Title: the word, the code, the arrows, the score of this difficulty.
; Kills all but IX, IY
show:
	ld	a,1
	ld	(shown),a
	nextreg	#1C,%00000010		; sprite clip index reset: all the screen, the medal is in the border
	nextreg	#19,0
	nextreg	#19,159
	nextreg	#19,0
	nextreg	#19,255
	call	params
	add	hl,DIFF_NAME
	ld	a,(hl)
	inc	hl
	ld	h,(hl)
	ld	l,a
	ld	b,ROW_DIFF + Tilemap.TM_BORDER
	ld	c,ATTR_DIFF
	call	Tilemap.print40
	ld	(word_len),a
	call	LevelCode.draw
	call	arrows_place
	jp	stats_show

; The arrows to the chosen row of the menu: the word or the code. Kills A, BC, DE, HL
arrows_place:
	ld	a,(LevelCode.row)
	or	a
	ld	a,(word_len)
	ld	c,ARROW_Y
	jr	z,.set
	ld	a,LevelCode.ROW_LEN
	ld	c,ARROW_Y + (LevelCode.ROW_CODE - ROW_DIFF) * 8
.set:
	ld	b,a			; length
	ld	a,c
	ld	(arrow_y),a
	ld	a,32
	sub	b
	srl	a
	ld	e,a
	ld	d,8
	mul	d,e			; left of the word, px
	add	de,32 - ARROW_GAP - 16
	ld	(left_x),de
	ld	e,b
	ld	d,8
	mul	d,e
	ld	hl,(left_x)
	add	hl,de
	add	hl,16 + ARROW_GAP * 2
	ld	(right_x),hl
	ret

; Help, the game: no word, score, arrows. Kills all but IX, IY
hide:
	xor	a
	ld	(shown),a
	nextreg	#34,SPR_ARROW
	nextreg	#38,ByteBack.SPR_OFF
	nextreg	#34,SPR_ARROW + 1
	nextreg	#38,ByteBack.SPR_OFF
	nextreg	#34,SPR_MEDAL
	nextreg	#38,ByteBack.SPR_OFF
	ld	hl,none
	ld	b,ROW_DIFF + Tilemap.TM_BORDER
	ld	c,0
	call	Tilemap.print40
	call	LevelCode.hide
	jp	Tilemap.wipe80

; On the title, the row of the difficulty: left / right - the next difficulty, in a ring.
; OUT: NZ - changed. Kills all but IX, IY
keys:
	ld	a,(shown)
	or	a
	ret	z			; the help
	ld	a,(Input.pressed)
	and	Input.ACT_LEFT | Input.ACT_RIGHT
	ret	z
	ld	hl,Save.difficulty
	and	Input.ACT_LEFT
	ld	a,(hl)
	jr	z,.right
	or	a
	jr	nz,.down
	ld	a,DIFFS
.down:
	dec	a
	jr	.set
.right:
	inc	a
	cp	DIFFS
	jr	c,.set
	xor	a
.set:
	ld	(hl),a
	call	show
	or	1			; NZ
	ret

; Once a frame on the title: sprites on, the arrows go away from the word and
; back, the medal of this difficulty shines. Kills A, BC, DE, HL
arrows:
	ld	a,(shown)
	or	a
	ret	z
	nextreg	LAYER_ORDER,LAYERS_GAME
	ld	hl,phase
	inc	(hl)
	ld	a,(hl)
	and	63
	ld	hl,swing
	add	hl,a
	ld	d,(hl)
	ld	e,ARROW_SWING
	mul	d,e
	add	de,128
	ld	e,d
	ld	d,0			; DE - px
	ld	hl,(left_x)
	or	a
	sbc	hl,de
	ld	a,SPR_ARROW
	ld	c,ARROW_MIRROR
	call	arrow
	ld	hl,(right_x)
	add	hl,de
	ld	a,SPR_ARROW + 1
	ld	c,0
	call	arrow
	nextreg	#34,SPR_MEDAL
	ld	a,(Save.difficulty)
	ld	hl,Save.medal
	add	hl,a
	ld	a,(hl)
	or	a
	jr	nz,.medal
	nextreg	#38,ByteBack.SPR_OFF
	ret
.medal:
	nextreg	#35,low MEDAL_X
	nextreg	#36,MEDAL_Y
	nextreg	#37,high MEDAL_X
	ld	a,(phase)
	ld	e,a
	ld	d,256 / MEDAL_SPEED
	mul	d,e			; D = phase / MEDAL_SPEED
	ld	a,d
	and	ByteBack.MEDAL_FRAMES - 1
	add	a,ByteBack.PAT_MEDAL | ByteBack.SPR_ON
	nextreg	#38,a
	nextreg	#39,0
	ret

; A - sprite, HL - x, C - attribute 2. Kills A
arrow:
	nextreg	#34,a
	ld	a,l
	nextreg	#35,a
	ld	a,(arrow_y)
	nextreg	#36,a
	ld	a,h
	and	1
	or	c
	nextreg	#37,a
	nextreg	#38,ByteBack.PAT_ARROW | ByteBack.SPR_ON
	nextreg	#39,0
	ret

; Score of this difficulty at the left, a line each: its name, won, lost,
; won of all in per cent, the quickest win, the longest row of wins.
; Kills all but IX, IY
stats_show:
	call	params
	add	hl,DIFF_NAME
	ld	a,(hl)
	inc	hl
	ld	h,(hl)
	ld	l,a
	ld	b,0
	call	.line
	ld	a,(Save.difficulty)
	add	a,a
	add	a,a
	ld	hl,Save.stats
	add	hl,a
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	inc	hl
	ld	(won),de
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	ld	(lost),de
	ld	hl,txt_won
	ld	de,(won)
	ld	b,1
	call	.number
	ld	hl,txt_lost
	ld	de,(lost)
	ld	b,2
	call	.number
	ld	hl,(won)
	ld	de,(lost)
	call	percent
	push	af
	ld	de,buf
	ld	hl,txt_rate
	call	copy
	pop	af
	ld	l,a
	ld	h,0
	call	number
	ld	a,'%'
	ld	(de),a
	inc	de
	xor	a
	ld	(de),a
	ld	hl,buf
	ld	b,3
	call	.line
	ld	a,(Save.difficulty)
	add	a,a
	ld	hl,Save.best
	add	hl,a
	ld	a,(hl)
	inc	hl
	ld	h,(hl)
	ld	l,a
	ld	de,buf
	push	hl
	ld	hl,txt_best
	call	copy
	pop	hl
	ld	a,h
	or	l
	jr	z,.no_time
	call	Score.time_text
	jr	.time_end
.no_time:
	ld	hl,txt_none
	call	copy
.time_end:
	xor	a
	ld	(de),a
	ld	hl,buf
	ld	b,4
	call	.line
	ld	a,(Save.difficulty)
	add	a,a
	ld	hl,Save.streak_best
	add	hl,a
	ld	e,(hl)
	inc	hl
	ld	d,(hl)
	ld	hl,txt_streak
	ld	b,5
	jr	.number
; B - line, HL - text
.line:
	ld	e,STATS_COL
	ld	c,ATTR_STATS
	jp	Tilemap.print80
; HL - word, DE - number, B - line
.number:
	push	bc
	push	de
	ld	de,buf
	call	copy
	pop	hl
	call	number
	xor	a
	ld	(de),a
	pop	bc
	ld	hl,buf
	jr	.line

; HL - text, 0 at the end, DE - where. OUT: DE - after it. Kills A, HL
copy:
	ld	a,(hl)
	or	a
	ret	z
	ld	(de),a
	inc	hl
	inc	de
	jr	copy

; HL - number, DE - where: digits without leading zeros. OUT: DE - after
; them. Kills A, BC, HL
number:
	xor	a
	ld	(lead),a
	ld	bc,-10000
	call	.digit
	ld	bc,-1000
	call	.digit
	ld	bc,-100
	call	.digit
	ld	bc,-10
	call	.digit
	ld	a,l
	add	a,'0'
	ld	(de),a
	inc	de
	ret
.digit:
	ld	a,'0' - 1
.sub:
	inc	a
	add	hl,bc
	jr	c,.sub
	sbc	hl,bc			; CF = 0 here: back
	cp	'0'
	jr	nz,.put
	ld	a,(lead)
	or	a
	ret	z			; a leading zero
	ld	a,'0'
.put:
	ld	(de),a
	inc	de
	ld	a,1
	ld	(lead),a
	ret

; HL - won, DE - lost. OUT: A - won of all, per cent, rounded down; no
; games - 0. Big numbers are halved both till the sum < 655: won * 100 fits
; 16 bit. Kills BC, DE, HL
percent:
	push	hl
	add	hl,de
	jr	c,.halve
	ld	bc,655
	or	a
	sbc	hl,bc
	jr	nc,.halve
	add	hl,bc
	ld	b,h
	ld	c,l			; BC - all games
	pop	hl
	ld	a,b
	or	c
	ret	z
	add	hl,hl
	add	hl,hl			; 4 won
	push	hl
	add	hl,hl
	add	hl,hl
	add	hl,hl			; 32
	push	hl
	add	hl,hl			; 64
	pop	de
	add	hl,de
	pop	de
	add	hl,de			; 100
	ld	a,-1
.div:
	inc	a
	or	a
	sbc	hl,bc
	jr	nc,.div
	ret
.halve:
	pop	hl
	srl	h
	rr	l
	srl	d
	rr	e
	jr	percent

; loops, nodes + 1 (maze.asm compares with it), mobs, foods, lamps, name
DIFF_NAME		equ	5
DIFF_SIZE		equ	7
table:
	db	DIFF_EASY_LOOPS, DIFF_EASY_NODES + 1, DIFF_EASY_MOBS, DIFF_EASY_FOODS, DIFF_EASY_LAMPS
	dw	txt_easy
	db	DIFF_NORMAL_LOOPS, DIFF_NORMAL_NODES + 1, DIFF_NORMAL_MOBS, DIFF_NORMAL_FOODS, DIFF_NORMAL_LAMPS
	dw	txt_normal
	db	DIFF_HARD_LOOPS, DIFF_HARD_NODES + 1, DIFF_HARD_MOBS, DIFF_HARD_FOODS, DIFF_HARD_LAMPS
	dw	txt_hard
	ASSERT	$ - table == DIFFS * DIFF_SIZE

txt_easy:	db	"EASY",0
txt_normal:	db	"NORMAL",0
txt_hard:	db	"HARD",0
txt_won:	db	"WON ",0
txt_lost:	db	"LOST ",0
txt_rate:	db	"RATE ",0
txt_best:	db	"BEST ",0
txt_none:	db	"-:--",0
txt_streak:	db	"STREAK ",0
none:		db	0

; Цвета букв тайлмапа, RRRGGGBB (#E3 - прозрачный, нельзя). Номер в списке -
; палитра: 0..7 бегут по нижней строке, дальше ATTR_DIFF, ATTR_STATS.
colours:
	db	#FF, #FC, #1C, #1F, #FF, #1F, #C3, #FC
	db	#FC			; 8: слово сложности
	db	#FF			; 9: счёт
COLOURS		equ	$ - colours

; 64 frames: 255 * (1 - cos) / 2
swing:
	db	0, 1, 2, 5, 10, 15, 21, 29, 37, 47, 57, 67, 79, 90, 103, 115
	db	127, 140, 152, 165, 176, 188, 198, 208, 218, 226, 234, 240, 245, 250, 253, 254
	db	255, 254, 253, 250, 245, 240, 234, 226, 218, 208, 198, 188, 176, 165, 152, 140
	db	128, 115, 103, 90, 79, 67, 57, 47, 37, 29, 21, 15, 10, 5, 2, 1

shown:		db	0		; 1: the title is seen, keys and arrows work
phase:		db	0
word_len:	db	0		; chars of the difficulty word
arrow_y:	db	0		; sprite y of the arrows
left_x:		dw	0		; sprite x of the arrows next to the row
right_x:	dw	0
lead:		db	0		; number: a digit was written
won:		dw	0
lost:		dw	0
buf:		ds	32

	endmodule
