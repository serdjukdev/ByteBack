; Слои: в игре только ULA и спрайты.

	module	Layers

; Layer 2, tilemap and copper off, ULA shows bank 7, all 128 sprites hidden. Kills A
off:
	nextreg	#69,%01000000		; layer 2 off, shadow screen
	nextreg	#62,0			; copper stopped: it turns the tilemap on
	nextreg	#6B,0			; tilemap off
	xor	a
.hide:
	nextreg	#34,a
	nextreg	#38,%01000000		; attr3: not visible, 5 bytes
	nextreg	#39,0			; attr4: not a relative
	inc	a
	cp	128
	jr	nz,.hide
	ret

	endmodule
