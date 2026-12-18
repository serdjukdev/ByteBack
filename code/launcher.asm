; Точка входа BYTE BACK: железо, бесконечный круг "заставка - игра", сборка .nex.

		device	ZXSPECTRUMNEXT

		include	"base/defines.asm"
START_PROG:	equ	#8100

		org	START_PROG
		di
		ld	sp,START_PROG
		nextreg	SLOT_0,ROM0_PAGE	; RAM in slots 0-1, own IM1 handler at #0038
		nextreg	SLOT_1,ROM0_PAGE + 1
		im	1
		; бит 2 в новом ядре правильно эмулирует такты (NOP = 4t)
		nextreg	#07,%00000111		; 28 MHz
		nextreg	LAYER_ORDER,LAYERS_GAME
		nextreg	#43,%00000000		; ULA 1st palette
		nextreg	#40,0
		nextreg	#41,#E3			; ink 0 transparent
		nextreg	#40,16
		nextreg	#41,#E3			; paper 0 transparent: fallback colour #4A, black
		call	Sound.init		; DACs on
		call	Input.init
		nextreg	SLOT_6,BBK_PAGE
		ld	hl,Difficulty.colours
		ld	b,Difficulty.COLOURS
		call	Tilemap.init
		call	Save.load		; interrupts are still off
		call	Medals.init		; SLOT_2 changed, run sets it
.game:
		di
		call	Sound.stop
		call	Layers.off
		call	ByteBack.run		; title, game, text of the result
		jr	.game
		db	"Serdjuk 18/12/26"
		include	"base/layers.asm"
		include	"base/input.asm"
		include	"base/sound.asm"
		include	"base/esxdos.asm"
		include	"base/tilemap.asm"
		include	"base/save.asm"
		include	"byteback/difficulty.asm"	; game code too: the game page is full
		include	"byteback/score.asm"
		include	"byteback/pointer.asm"
		include	"byteback/route.asm"
		include	"byteback/level_code.asm"
		include	"byteback/capacitor.asm"
		include	"byteback/medals.asm"
		display	"end code: ",/A,$
		ASSERT	$ <= #C000

		include	"base/rom0.asm"		; vectors, sound buffers: slots 0-1
		include	"byteback/byteback.asm"	; the game, own pages

		mmu	3,TILES_PAGE
		org	#6000
		incbin	"../data/byteback/tiles.bin"	; Tilemap.init copies it to bank 5
		ASSERT	$ - #6000 == Tilemap.TM_CHARS * 32

		mmu	3,MEDALS_PAGE
		org	#6000
		incbin	"../data/byteback/medals.bin",0,#2000
		mmu	3,MEDALS_PAGE + 1
		org	#6000
		incbin	"../data/byteback/medals.bin",#2000,#2000
		mmu	3,MEDALS_PAGE + 2
		org	#6000
		incbin	"../data/byteback/medals.bin",#4000
		ASSERT	$ - #6000 == Medals.MEDALS * Medals.MEDAL_PICS * 1024 - #4000

		SAVENEX	OPEN "C:/ZX/other/cspect-next-2gb/2gb/next-sd/ByteBack/ByteBack.nex",START_PROG
		SAVENEX	CORE 2,0,0		; Next core 2.0.0 minimum required
		SAVENEX	CFG 0,0,0,0		; border, file handle in BC, reset NextRegs, last: 1 = 2MB required
		SAVENEX	AUTO
		SAVENEX	CLOSE
		CSPECTMAP "C:/ZX/other/cspect-next-2gb/2gb/next-sd/ByteBack/ByteBack.labels"	; labels for the debugger (tasks.json -l)
