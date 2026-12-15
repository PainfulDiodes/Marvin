    PUBLIC con_getchar

    EXTERN CONSOLE_STATUS, CONSOLE_STATUS_USB, CONSOLE_STATUS_BEANBOARD
    PUBLIC con_readchar
    PUBLIC con_putchar
    PUBLIC con_puts

    INCLUDE "asm/ra8875.inc"

    EXTERN usb_readchar
    EXTERN usb_putchar
    EXTERN key_readchar
    EXTERN ra8875_console_putchar
    EXTERN ra8875_console_puts
    EXTERN ra8875_console_cursor_show
    EXTERN ra8875_console_cursor_hide
    EXTERN ra8875_console_set_cursor_shape
    EXTERN CAPS_LOCK_STATE, QWERTY_CAPS

; wait for a character and return in A, with the cursor on while waiting
con_getchar:
    call con_cursor_on
@wait:
    call con_readchar
    cp 0
    jr z,@wait
    jp con_cursor_off

; turn the console's cursor on, and off, around a blocking read
; only the TFT needs it, as it writes faster with its cursor hidden: a USB terminal shows its own cursor
; preserve all registers
con_cursor_on:
    push af
    ld a,(CONSOLE_STATUS)
    and CONSOLE_STATUS_BEANBOARD
    call nz,ra8875_console_cursor_show
    pop af
    ret
con_cursor_off:
    push af
    ld a,(CONSOLE_STATUS)
    and CONSOLE_STATUS_BEANBOARD
    call nz,ra8875_console_cursor_hide
    pop af
    ret

; read a character from the console and return in A - return 0 if there is no character
con_readchar:
    push hl
    ld hl,CONSOLE_STATUS
    ld a,CONSOLE_STATUS_BEANBOARD
    and (hl)
    jr nz,@keyboard
    ld a,CONSOLE_STATUS_USB
    and (hl)
    jr nz,@usb
    jr @end
@keyboard:
    call key_readchar
    cp QWERTY_CAPS
    jr nz,@end
    ; toggle caps lock state
    ld a,(CAPS_LOCK_STATE)
    xor 0x01
    ld (CAPS_LOCK_STATE),a
    ; set cursor shape to reflect new caps lock state
    or a                                ; test new value (flags survive the ld above)
    ld a,RA8875_CURSOR_BLOCK
    jr nz,@caps_shape                   ; caps on: block
    ld a,RA8875_CURSOR_UNDERLINE        ; caps off: underline
@caps_shape:
    call ra8875_console_set_cursor_shape
    xor a               ; return 0 (consume keypress)
    jr @end
@usb:
    call usb_readchar
@end:
    pop hl
    ret

; send character in A to console
con_putchar:
    push bc
    push hl
    ld b,a
    ld hl,CONSOLE_STATUS
    ld a,CONSOLE_STATUS_BEANBOARD
    and (hl)
    jr nz,@ra8875
    ld a,CONSOLE_STATUS_USB
    and (hl)
    jr nz,@usb
    jr @done
@ra8875:
    ld a,b
    call ra8875_console_putchar
    jr @done
@usb:
    ld a,b
    call usb_putchar
@done:
    ld a,b
    pop hl
    pop bc
    ret

; print a zero-terminated string pointed to by hl to the console
con_puts:
    push hl
@loop:
    ld a,(hl)
    cp 0
    jr z,@end
    call con_putchar
    inc hl
    jp @loop
@end:
    pop hl
    ret
