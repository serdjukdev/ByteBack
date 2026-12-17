; Тексты экрана описания BYTE BACK. Только английский.
; Строка: db ряд 0..23, столбец 0..31, цвет, "текст", 0. Столбец + длина текста - не больше 32.
; Картинки слева, столбцы 1-2, ряды 2, 5, 8, 11, 14, 17; их порядок - help_pics в help.asm.

HELP_END		equ	#FF		; вместо ряда: текстов больше нет
HELP_NAME		equ	INK_YELLOW + BRIGHT
HELP_WHAT		equ	INK_WHITE + BRIGHT
HELP_KEYS		equ	INK_CYAN + BRIGHT

	db	0, 10, INK_GREEN + BRIGHT, "HOW TO PLAY", 0
	db	2, 5, HELP_NAME, "BIT - THIS IS YOU", 0
	db	3, 5, HELP_WHAT, "DO NOT FALL ASLEEP", 0
	db	5, 5, HELP_NAME, "LOST BYTE", 0
	db	6, 5, HELP_WHAT, "BRING IT TO THE GREEN PORT", 0
	db	8, 5, HELP_NAME, "BUG", 0
	db	9, 5, HELP_WHAT, "FIGHT IT OR RUN AWAY", 0
	db	11, 5, HELP_NAME, "SOLDERING IRON", 0
	db	12, 5, HELP_WHAT, "KILLS ONE BUG FOR SURE", 0
	db	14, 5, HELP_NAME, "BATTERY", 0
	db	15, 5, HELP_WHAT, "GIVES YOU ENERGY", 0
	db	17, 5, HELP_NAME, "LAMP", 0
	db	18, 5, HELP_WHAT, "LIGHTS UP THE WAY", 0
	db	20, 4, HELP_KEYS, "PUSH A THING TO TAKE IT", 0
	db	21, 1, HELP_KEYS, "YOU CARRY ONE THING AT A TIME", 0
	db	22, 4, HELP_KEYS, "HOLD FIRE TO SEE THE MAP", 0
	db	HELP_END

; Нижняя строка заставки и описания: тексты по очереди. Ровно 32 знака, лишнее - пробелы.
credit_texts:
	db	"      CREATED BY MR.CLAUDE      ", 0
	db	"  INSPIRED BY A CLASSIC GAME:   ", 0
	db	"  MAZIACS, DON PRIESTLEY, 1983  ", 0
	db	"     MUSIC: CARRY THE BYTE      ", 0
CREDITS			equ	($ - credit_texts) / 33
	ASSERT	CREDITS * 33 == $ - credit_texts	; 32 знака и 0 в каждой
