!cpu w65c02
!src "../cx16stuff/cx16.inc"
+SYS_LINE main

devid:	!byte	8

main:
	stz	bufcnt
	lda	#cl-command	; Length of string ($=L)
	ldx	#<command	; Low address of string
	ldy	#>command	; High address of string
	jsr	SETNAM
	lda	#$20		; Filenumber
	ldx	devid		; Device number
	ldy	#0		; Command number
	jsr	SETLFS
	jsr	OPEN		; Carry set if error (no device)
	bcs	@nodrive

	ldx	#$20		; Open channel 15 for input
	jsr	CHKIN
	
	ldx	#0
@readloop:
	jsr	CHRIN		; Read char

	tay			; Save the char while reading status
	jsr	READST
	and	#64
	bne	@end		; if eof, close file and exit
	tya			; Restore char

	jsr	add2buffer

	jsr	print_hex	; Print char as hex number
	lda	#' '
	jsr	CHROUT
	inx
	cpx	#8		; Do an extra space when 8 chars are processed
	bne	+
	jsr	CHROUT
+	cpx	#16		; Write a total of 16 hex numbers
	bne	@readloop
	jsr	print_buffer	; Write content of buffer
	ldx	#0		; Reset bufcnt
	stx	bufcnt
	bra	@readloop

@end:
	; Fill remainder of current line with spaces
-	lda	#' '
	jsr	add2buffer
	jsr	print_hex
	lda	#' '
	jsr	CHROUT
	inx
	cpx	#8
	bne	+
	jsr	CHROUT
+	cpx	#16
	bne	-
	jsr	print_buffer
@nodrive:
	lda	#15		; Close Filenumber 15
	jsr	CLOSE
	jsr	CLRCHN		; Restore IO channels to default
	rts

print_buffer:
	lda	#' '		; Make a couple of spaces between hex output and
	jsr	CHROUT		; buffer output
	jsr	CHROUT
	ldy	#0
-	lda	buffer,y	; Write content of buffer
	jsr	CHROUT
	iny
	cpy	bufcnt
	bne	-
	lda	#13		; Newline
	jsr	CHROUT
	rts

; Convert character to printable petscii
makepetscii:
	cmp	#$20
	bcs	+		; If value >= $20 it may be useable
	lda	#' '		; Otherwise make it a space
	rts
+	cmp	#$40
	bcc	@end		; If value is <$40 it's a number, put it in buffer
	cmp	#$80
	bcc	+		; If value is <$80 it's a useable char
	lda	#' '		; Otherwise make it a space
	rts
	; Here value must be between $40 and $80
+	and	#$DF		; Convert $6x and $7x to $4x and $5x
				; Making the letters PETSCII
@end	rts

; Put single char in buffer
add2buffer:
	pha
	jsr	makepetscii
	ldy	bufcnt
	sta	buffer,y
	iny
	sty	bufcnt
	pla
	rts

print_hex:
        pha                     ; Save Value in A
        lsr
        lsr
        lsr
        lsr
        tay                     ; Print high nibble
        jsr     @print_digit
        pla                     ; Get value back in A
        and     #$0F
        tay                     ; Print low nibble
@print_digit:
        lda     hextbl,y
        jmp     CHROUT

hextbl:	!pet    "0123456789abcdef"
;command: !pet "$"
command: !pet "$=l"
cl:

buffer:	!pet	"                "
bufcnt:	!byte	0

