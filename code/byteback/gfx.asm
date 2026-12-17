; Картинки BYTE BACK из файлов data/byteback/*.bin. Рисунки - assets/byteback/*.png,
; в .bin их переводит assets/byteback/convert.bat.
; Cells for the ULA: field 24x24 - wall, floor, start; view 8x8 - all MZ_*. The
; way has no picture of its own: pixels of the floor, attribute ATTR_PATH.
; Sprites (sprites.bin) lie in BBK_PIC_PAGE, order of PAT_*; here only the bar.

CELL_SIZE		equ	9 * 8 + 9	; 9 chars (rows of 3, 8 bytes each), 9 attributes
CELL_PATH		equ	MZ_ITEMS	; in cell_gfx after the pictures of the file: the way
CELLS			equ	MZ_PATH_PIC	; pictures in view.bin

cell_gfx:
	incbin	"../../data/byteback/cells.bin"
	ASSERT	$ - cell_gfx == CELL_PATH * CELL_SIZE
	incbin	"../../data/byteback/cells.bin", MZ_FLOOR * CELL_SIZE, 9 * 8
	block	9, ATTR_PATH

view_gfx:
	incbin	"../../data/byteback/view.bin", 0, CELLS * 8
	incbin	"../../data/byteback/view.bin", MZ_FLOOR * 8, 8
view_attr:
	incbin	"../../data/byteback/view.bin", CELLS * 8, CELLS
	db	ATTR_PATH

; Energy bar 16x16, 8 bit: full, then empty; bar_part cuts a piece from both
bar_gfx:
	incbin	"../../data/byteback/sprites.bin", PAT_BAR_FULL * 256, 2 * 256
	ASSERT	PAT_BAR_EMPTY == PAT_BAR_FULL + 1
