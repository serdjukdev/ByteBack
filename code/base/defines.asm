; Общие константы: слоты, страницы памяти, регистры Next, цвета ULA.

SLOT_0:			equ	#50
SLOT_1:			equ	#51
SLOT_2:			equ	#52
SLOT_3:			equ	#53
SLOT_6:			equ	#56
SLOT_7:			equ	#57

; Страницы по 8K. Next 1 МБ: #00-#5F. Код запуска - #8100, страницы #04-#05 (слоты 4-5).
ROM0_PAGE:		equ	#06	; 2 стр: RAM в слотах 0-1: векторы, буферы звука (rom0.asm)
ULA_PAGE:		equ	#0E	; 1 стр: экран ULA (банк 7), слот 2
BBK_PAGE:		equ	#10	; 1 стр: код игры (byteback/byteback.asm), слот 6
BBK_MAP_PAGE:		equ	#11	; 1 стр: лабиринт (maze.asm), слот 3
BBK_GFX_PAGE:		equ	#12	; 1 стр: заставка, шрифт, тексты описания (title.asm), слот 3
BBK_PIC_PAGE:		equ	#13	; 2 стр: спрайты, слот 3; в конце второй - звуки (fx.asm), слот 7
BBK_MUS_PAGE:		equ	#15	; 1 стр: музыка заставки и её буферы (music.asm), слот 7
TILES_PAGE:		equ	#16	; 1 стр: шрифт тайлмапа (data/byteback/tiles.bin), при запуске копируется в банк 5
LOG_PAGE:		equ	#17	; 1 стр: путь героя за партию (byteback/route.asm), слот 3 на время записи
ROUTE_L2_PAGE:		equ	#18	; 6 стр, #18-#1D: слой 2 для карты пути после игры, слот 2 на время рисования
MEDALS_L2_PAGE:		equ	#1E	; 10 стр, #1E-#27: слой 2 для медалей, 320x256, слот 2 на время рисования
MEDALS_PAGE:		equ	#28	; 3 стр, #28-#2A: картинки медалей (data/byteback/medals.bin), слот 3 на время рисования
; дальше, с #2B по #5F, свободно

LAYER_ORDER:		equ	#15		; nextreg: sprites, layers order, sprite clip
LAYERS_GAME:		equ	%00101011	; S U L, sprites on and clipped over the border; bit 6 = 0: later sprite on top

; --- цвета ULA: INK_* + PAPER_* (+ BRIGHT) ---
INK_BLACK:		equ	0
INK_BLUE:		equ	1
INK_RED:		equ	2
INK_MAGENTA:		equ	3
INK_GREEN:		equ	4
INK_CYAN:		equ	5
INK_YELLOW:		equ	6
INK_WHITE:		equ	7
PAPER_BLACK:		equ	0 * 8
PAPER_BLUE:		equ	1 * 8
PAPER_RED:		equ	2 * 8
PAPER_MAGENTA:		equ	3 * 8
PAPER_GREEN:		equ	4 * 8
PAPER_CYAN:		equ	5 * 8
PAPER_YELLOW:		equ	6 * 8
PAPER_WHITE:		equ	7 * 8
BRIGHT:			equ	64
