    INCLUDE "asm/core/chars.inc"

    EXTERN KEYSCAN_OUT, KEYSCAN_IN

    ; RAM variables: keymatrix_ram.asm

    PUBLIC key_readchar
    PUBLIC key_modifiers
    PUBLIC MOD_KEY_SHIFT
    PUBLIC MOD_KEY_CONTROL
    PUBLIC QWERTY_CAPS

DEBOUNCE_DELAY  equ 0x4000

MOD_KEY_SHIFT   equ 0b00000001
MOD_KEY_FN      equ 0b00000010
MOD_KEY_CONTROL equ 0b00000100
MOD_KEY_ALT     equ 0b00001000
MOD_KEY_CMD     equ 0b00010000

; modifier key positions in the matrix: row strobe (KEYSCAN_OUT) and column bit (KEYSCAN_IN)
_SHIFT_ROW      equ 1 << 4
_SHIFT_COL      equ 1 << 0
_CTRL_ROW       equ 1 << 6
_CTRL_COL       equ 1 << 1

; return keyboard char value in A, or 0
; debounces after a key is returned or any key changes, as only a change can bounce; 
; with no change it returns straight away
key_readchar:
    push bc
    push de
    push hl
    ; initial row bit - only 1 bit is ever set at a time - it is shifted from bit 0 to bit 7
    ld b,0x01                    
    ; changed keys: each row's changed bits (pressed or released) are ORed into C,
    ; so C is non-zero after the loop if any key changed since the last scan
    ld c,0x00                    
    ; location of previous values
    ld hl,KEY_MATRIX_BUFFER
    call key_modifiers
    ; initialise map pointer
    ld de,_QWERTY_KEYMAP_L
    ; shift key down?
    and MOD_KEY_SHIFT
    jp z,@scan_loop
    ld de,_QWERTY_KEYMAP_U
@scan_loop:
    ; read this row: A = newly pressed keys, and the row's changed bits ORed into C
    call _key_row_scan
    ; ASCII returned in A, or 0
    call _key_column_scan
    cp 0
    jp z,@scan_loop_next        ; no key this row
    cp QWERTY_CAPS
    jp z,@end                   ; lock key: return 5 for console to handle
    ; apply caps lock to letters only
    ld b,a                      ; save char (B = row bit, safe to clobber as we exit loop)
    ld a,(CAPS_LOCK_STATE)
    or a
    jr z,@caps_done             ; caps off: pass through
    ld a,b
    cp 'a'
    jr c,@caps_done             ; below 'a'
    cp 'z'+1
    jr nc,@caps_done            ; above 'z': not a lowercase letter, pass through
    sub 0x20                    ; a-z -> A-Z
    ld b,a
@caps_done:
    ld a,b
    jp @end
@scan_loop_next:
    ; move the pointer of previous values to the next row slot
    inc hl
    ; clear the carry flag
    or a
    ; shift row bit left - when we've done all 8, it will move to the carry flag
    rl b
    ; loop if not done all rows
    jr nc,@scan_loop
    ; no new key: debounce only if C shows a key changed, e.g. was released
    ld a,c
    or a                        ; Z if C is 0: no change
    ld a,0                      ; return 0 (ld leaves the flags)
    jr z,@done
@end:
    ; debounce delay, restore state and return
    call _key_debounce_delay
@done:
    pop hl
    pop de
    pop bc
    ret

_key_debounce_delay:
    push af
    push de
    ld de,DEBOUNCE_DELAY
@loop:
    dec de
    nop
    ld a, d
    cp 0
    jr nz,@loop
@end:
    pop de
    pop af
    ret

; get row bitmap representing new keystrokes:  
; B contains row bit,
; C accumulates changed keys: the row's changed bits are ORed into it,
; HL contains a pointer to the old value.
; return value in A
_key_row_scan:                      
    ; preserve registers
    push de                     
    ; fetch previous value for comparison
    ld a,(hl)                   
    ; invert A - we want to check keys becoming closed - so zeroed bits on the previous value are significant
    cpl                         
    ; store inverted previous value
    ld d,a                      
    ; get the current row bit
    ld a,b                      
    ; output row strobe
    out (KEYSCAN_OUT),a            
    ; get column values
    in a,(KEYSCAN_IN)             
    ; store the new value
    ld (hl),a                   
    ld e,a
    ; newVal XOR ~oldVal is ~(newVal XOR oldVal): invert for the changed bits, pressed or released
    xor d
    cpl
    or c
    ld c,a
    ; newVal AND ~oldVal means bits are set only when the previous bit value was 0
    ld a,e
    and d                       
    ; restore registers
    pop de                      
    ret

; return bitmap representing modifier keys in A: MOD_KEY_SHIFT, MOD_KEY_CONTROL
key_modifiers:
    push bc
    ; no modifiers yet
    ld b,0
    ; output row strobe
    ld a,_SHIFT_ROW
    out (KEYSCAN_OUT),a
    ; get column values
    in a,(KEYSCAN_IN)
    and _SHIFT_COL
    jr z,@control
    ld b,MOD_KEY_SHIFT
@control:
    ; output row strobe
    ld a,_CTRL_ROW
    out (KEYSCAN_OUT),a
    ; get column values
    in a,(KEYSCAN_IN)
    and _CTRL_COL
    ld a,b
    jr z,@done
    or MOD_KEY_CONTROL
@done:
    pop bc
    ret

; A contains row bitmap representing new keystrokes,  
; DE contains a pointer to the ASCII map for the row - which is incremented in the subroutine
; first printable character returned in A
_key_column_scan:
    ; preserve registers
    push bc
    ; initialise col bit mask - only 1 bit is ever set at a time - it is shifted from bit 0 to bit 7
    ld c,0x01
    ; stash the bitmap
    ld b,a                    
@loop:
    ; reload the bitmap
    ld a,b
    ; mask the bitmap - use the column mask (C) over the bitmap value in A
    and c
    ; if zero then no keypress
    jr z,@loop_next
    ld a,(de)
    ; ASCII is 0?
    cp 0
    jr nz,@end
@loop_next:
    ; increment character map pointer
    inc de
    ; clear the carry flag
    or a                        
    ; shift row bit left - when we've done all 8, it will move to the carry flag
    rl c                        
    ; loop if not done all rows
    jr nc,@loop          
@end:
    ; restore registers 
    pop bc
    ret

; define values for control keys
; modifiers have zero value
QWERTY_SHIFT equ 0
QWERTY_FN equ 0
QWERTY_CTRL equ 0
QWERTY_ALT equ 0
QWERTY_CMD equ 0
QWERTY_CURS_UP equ 1
QWERTY_CURS_DOWN equ 2
QWERTY_CURS_LEFT equ 3
QWERTY_CURS_RIGHT equ 4
QWERTY_CAPS equ 5

_QWERTY_KEYMAP_L:
    db CHAR_ESC,'q','w','e','r','t','y','u','i','o','p',QWERTY_CAPS,CHAR_BS,'7','8','9'
    db CHAR_TAB,'a','s','d','f','g','h','j','k','l',';',CHAR_QUOTE,CHAR_LF,'4','5','6'
    db QWERTY_SHIFT,'z','x','c','v','b','n','m',',','.','/',CHAR_SLASH,QWERTY_CURS_UP,'1','2','3'
    db QWERTY_FN,QWERTY_CTRL,QWERTY_ALT,QWERTY_CMD,' ','[',']',' ','`','-','=',QWERTY_CURS_LEFT,QWERTY_CURS_DOWN,QWERTY_CURS_RIGHT,'0',CHAR_LF
_QWERTY_KEYMAP_U:
    db CHAR_ESC,'Q','W','E','R','T','Y','U','I','O','P',QWERTY_CAPS,CHAR_BS,'&','*','('
    db CHAR_TAB,'A','S','D','F','G','H','J','K','L',':','"',CHAR_LF,'$','%','^'
    db QWERTY_SHIFT,'Z','X','C','V','B','N','M','<','>','?',CHAR_SLASH,QWERTY_CURS_UP,'!','@','#'
    db QWERTY_FN,QWERTY_CTRL,QWERTY_ALT,QWERTY_CMD,' ','{','}',' ','~','_','+',QWERTY_CURS_LEFT,QWERTY_CURS_DOWN,QWERTY_CURS_RIGHT,')',CHAR_LF
