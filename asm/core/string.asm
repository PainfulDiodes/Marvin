; string.asm - string and display utility functions

    PUBLIC con_putchar_dec
    PUBLIC hex_byte_val
    PUBLIC hex_word_val
    PUBLIC con_putchar_hex

    EXTERN con_putchar

; con_putchar_dec: print byte A as decimal digits (0-255), no leading zeros
; in:  A = value
; out: —
; destroys: AF, BC
con_putchar_dec:
    push af
    push bc
    ld b, 0                     ; hundreds digit
    ld c, 0                     ; tens digit
@hundreds:
    cp 100
    jr c, @tens
    sub 100
    inc b
    jr @hundreds
@tens:
    cp 10
    jr c, @units
    sub 10
    inc c
    jr @tens
@units:
    push af                     ; save units digit
    ld a, b
    or a
    jr z, @no_hundreds
    add a, '0'
    call con_putchar            ; hundreds
    ld a, c
    add a, '0'
    call con_putchar            ; tens (always printed if hundreds printed)
    jr @print_units
@no_hundreds:
    ld a, c
    or a
    jr z, @print_units
    add a, '0'
    call con_putchar            ; tens
@print_units:
    pop af
    add a, '0'
    call con_putchar            ; units
    pop bc
    pop af
    ret

; hex_byte_val: read 2 ASCII hex chars from memory at HL, return converted value in A and advance HL
; in:  HL = pointer to hex string
; out: A = byte value, HL advanced past the 2 chars (or unchanged on empty string)
; destroys: F
hex_byte_val:
    push bc
@skip_space:
    ld a, (hl)
    cp ' '
    jr nz, @read
    inc hl
    jr @skip_space
@read:
    cp 0
    jr z, @zero
    inc hl
    call _hex_value
    sla a
    sla a
    sla a
    sla a
    ld b, a
    ld a, (hl)
    cp 0
    jr z, @zero
    inc hl
    call _hex_value
    add a, b
    pop bc
    ret
@zero:
    ld a, 0
    pop bc
    ret

; hex_word_val: read a 16-bit value of 1-4 ASCII hex chars from memory at HL into DE, and advance HL
; Skips leading spaces, then reads digits up to a space, the end of the string, or 4 digits -
; so a value can be followed directly by more hex (e.g. w8000c3: address 8000, data c3)
; in:  HL = pointer to hex string
; out: DE = value (0 if there are no digits), HL advanced past the digits
; destroys: AF
hex_word_val:
    push bc
    ld de, 0
@skip_space:
    ld a, (hl)
    cp ' '
    jr nz, @start
    inc hl
    jr @skip_space
@start:
    ld b, 4                     ; at most 4 digits
@digit:
    ld a, (hl)
    or a
    jr z, @done                 ; end of string
    cp ' '
    jr z, @done                 ; end of value
    inc hl
    call _hex_value
    ; DE = DE * 16 + digit
    ex de, hl
    add hl, hl
    add hl, hl
    add hl, hl
    add hl, hl
    or l                        ; low nibble of L is 0 after the shift
    ld l, a
    ex de, hl
    djnz @digit
@done:
    pop bc
    ret

; _hex_value: convert ASCII hex char in A to a 4-bit nibble value
; in:  A = ASCII hex character ('0'-'9', 'a'-'f', 'A'-'F')
; out: A = nibble value (0-15)
; destroys: F
_hex_value:
    cp 'a'
    jr c, @upper_or_digit
    sub 'a'-0x0a
    ret
@upper_or_digit:
    cp 'A'
    jr c, @digit
    sub 'A'-0x0a
    ret
@digit:
    sub '0'
    ret

; con_putchar_hex: print byte A as two hex digits, A-F in upper case
; in:  A = value
; out: —
; destroys: AF, BC
con_putchar_hex:
    push af
    push bc
    ld b, a
    srl a
    srl a
    srl a
    srl a
    call _putchar_hex_digit
    ld a, b
    and 0x0F
    call _putchar_hex_digit
    pop bc
    pop af
    ret

_putchar_hex_digit:
    cp 0x0a
    jr c, @numeric
    add a, 'A'-0x0a
    call con_putchar
    ret
@numeric:
    add a, '0'
    call con_putchar
    ret
