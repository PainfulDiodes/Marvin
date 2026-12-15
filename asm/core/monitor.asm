    INCLUDE "asm/core/chars.inc"

    EXTERN RAMSTART

    ; RAM variables: monitor_ram.asm
    EXTERN STACK

    PUBLIC marvin_coldstart
    PUBLIC marvin_warmstart
    PUBLIC monitor_dispatch

    EXTERN con_puts
    EXTERN con_putchar
    EXTERN con_getchar
    EXTERN hex_byte_val
    EXTERN hex_word_val
    EXTERN con_putchar_hex
    EXTERN WELCOME_MSG
    EXTERN BAD_CMD_MSG
    EXTERN CMD_W_NULL_MSG
    EXTERN HELP_MSG
    IFDEF INCLUDE_BASIC
    EXTERN BASIC_PROMPT_MSG
    EXTERN START
    EXTERN WARM
    IFDEF HAS_RA8875
    EXTERN ra8875_console_set_cursor_shape
    ENDIF
    ENDIF
    IFDEF HAS_RA8875
    EXTERN ra8875_console_set_text_size
    EXTERN ra8875_console_get_columns
    EXTERN CONSOLE_COLUMNS
    EXTERN CMD_M_SIZE_MSG
    EXTERN CMD_M_CONSOLE_MSG
    ENDIF
    IFDEF HAS_FLASH
    EXTERN bdfs_init
    EXTERN bdfs_get_drive
    EXTERN monitor_bdfs_format
    EXTERN monitor_bdfs_dir
    EXTERN monitor_bdfs_drive
    EXTERN monitor_bdfs_save
    EXTERN monitor_bdfs_load
    EXTERN monitor_bdfs_delete
    ENDIF

; ****************************************************
; *  Marvin - a Z80 homebrew monitor program
; * (c) Stephen Willcock 2024
; * https://github.com/PainfulDiodes
; ****************************************************

; ENTRY POINTS
; initialisation, then fall through into the main loop

marvin_coldstart:
    ld hl,WELCOME_MSG
    call con_puts
    IFDEF HAS_FLASH
    call bdfs_init
    ENDIF

marvin_warmstart:
    ld sp, STACK
    ; point DE to zero - this is the default address argument for commands
    ld de,0x0000

; MAIN PROGRAM LOOP
; prompt, read a command line, dispatch it, repeat

_monitor_loop:
    ; point HL to the beginning of the input buffer
    ld hl,COMMAND_BUFFER
    IFDEF HAS_FLASH
    call bdfs_get_drive
    jr nz, @no_drive
    call con_putchar            ; drive letter
@no_drive:
    ENDIF
    ld a,']'
    call con_putchar
@next_character:
    ; get character from console
    call con_getchar
    ; backspace? handle before echo (CHAR_BS or CHAR_DEL - Mac keyboard sends DEL)
    cp CHAR_BS
    jr z,@backspace
    cp CHAR_DEL
    jr z,@backspace
    ; CR or tab: echo, nothing stored
    cp CHAR_CR
    jr z,@echo
    cp CHAR_TAB
    jr z,@echo
    ; escape: echo, abandon the line
    cp CHAR_ESC
    jr z,@echo_escape
    ; end of line: echo, run the command
    cp CHAR_LF
    jr z,@echo_end
    ; buffer full? the last byte is kept for the terminator
    push hl
    ld bc,COMMAND_BUFFER+COMMAND_BUFFER_LEN-1
    or a                    ; clear carry flag (A unchanged)
    sbc hl,bc               ; sets Z if HL is at the last byte
    pop hl
    ; yes: ignore the character, without echoing it
    jr z,@next_character
    ; no: echo it and add it to the buffer
    call con_putchar
    ld (hl),a
    inc hl
    jr @next_character
@echo:
    call con_putchar
    jr @next_character
@echo_escape:
    call con_putchar
    jr @escape
@echo_end:
    call con_putchar
    jr @end
@backspace:
    ; don't move pointer back if already at start of buffer
    ld bc,COMMAND_BUFFER
    or a                    ; clear carry flag
    sbc hl,bc               ; HL - COMMAND_BUFFER; sets Z if at start
    jr z,@backspace_at_start  ; at start: don't echo, don't move
    dec hl                  ; move pointer back one position
    add hl,bc               ; restore HL
    ld a,CHAR_BS              ; BS: move cursor back
    call con_putchar
    ld a,' '                ; space: erase character
    call con_putchar
    ld a,CHAR_BS              ; BS: reposition cursor
    call con_putchar
    jr @next_character
@backspace_at_start:
    add hl,bc               ; restore HL (= COMMAND_BUFFER)
    jr @next_character
    ; do escape
@escape:
    ; new line
    ld a,CHAR_LF
    call con_putchar
    ; back to prompt
    jr _monitor_loop
@end:
    ; string terminator
    ld a,0
    ; add terminator to end of buffer
    ld(hl),a
    ld hl,COMMAND_BUFFER
    call monitor_dispatch
    jp _monitor_loop

; process command from buffer
; HL = pointer to command string
; out: Z = success, NZ = error
;
; Called from the main loop, and from BASIC's OSCLI for * commands.
; It has no ret of its own on the command paths: it jumps (jp, not
; call) to the command routine, and the command's ret returns
; directly to monitor_dispatch's caller. Each command therefore sets
; Z/NZ itself before its ret. Exceptions (which don't leak stack):
; - x hands control to the program: its ret returns to the caller,
;   or it can jump to MARVIN_WARMSTART, which resets SP
; - b enters BASIC, which sets its own SP (from HIMEM); BYE
;   returns via marvin_warmstart, which resets SP
monitor_dispatch:
@skip_space:
    ; load character from buffer
    ld a,(hl)
    ; skip leading spaces
    cp ' '
    jr nz,@check
    inc hl
    jr @skip_space
@check:
    ; end of string?
    cp 0
    ; yes - empty line - return to caller
    ret z
    ; advance the buffer pointer
    inc hl
    ; command letters work in either case: fold A-Z to a-z
    cp 'A'
    jr c,@dispatch
    cp 'Z'+1
    jr nc,@dispatch
    or 0b00100000                   ; set bit 5: A-Z to a-z
@dispatch:
    cp 'r'
    jr z,_command_read
    cp 'w'
    jp z,_command_write
    cp 'x'
    jp z,_command_execute
    IFDEF INCLUDE_BASIC
    cp 'b'
    jp z,_command_basic
    ENDIF
    IFDEF HAS_RA8875
    cp 'm'
    jp z,_command_text_mode
    ENDIF
    ; ':' = load from intel hex format
    cp ':'
    jp z,_command_load
    IFDEF HAS_FLASH
    cp 'f'
    jp z,monitor_bdfs_format
    cp 'd'
    jp z,monitor_bdfs_dir
    cp '@'
    jp z,monitor_bdfs_drive
    cp 's'
    jp z,monitor_bdfs_save
    cp 'l'
    jp z,monitor_bdfs_load
    cp 'e'
    jp z,monitor_bdfs_delete
    ENDIF
    cp ';'
    ret z
    cp '?'
    jp z,_command_help
@bad:
    ld hl,BAD_CMD_MSG
    call con_puts
    ld a,' '
    call con_putchar
    ld hl,COMMAND_BUFFER
    call con_puts
    ld a,CHAR_LF
    call con_putchar
    or 0FFh             ; NZ = error
    ret

; COMMANDS

; READ
; read bytes from memory and send hex values to console
_command_read:                   
    ; load character from buffer
    ld a,(hl)
    ; end of string?
    cp 0
    ; yes: no address argument, so skip to read rows
    jr z, @rows
    ; parse address (1-4 hex digits) into memory pointer
    call hex_word_val
@rows:
    ; 16 bytes as 2 rows of 8
    ld b,2
@row:
    ; initialise byte counter - each row will have this many bytes
    ld c,8
    ; print DE content: the read address
    ld a,d
    call con_putchar_hex
    ld a,e
    call con_putchar_hex
    ; separator between address and data
    ld a,':'
    call con_putchar
    ld a,' '
    call con_putchar
    ; get a byte
@byte:            
    ld a,(de)
    ; and print it
    call con_putchar_hex
    ; add space between bytes
    ld a,' '
    call con_putchar
    ; next address
    inc de
    ; reduce byte counter
    ; TODO djnz ?
    dec c
    ; repeat if the counter is not 0
    jr nz, @byte
    ; otherwise, new line
    ld a,CHAR_LF
    call con_putchar
    ; next row, if any
    djnz @row
    cp a                ; Z = success
    ret

; WRITE

; write bytes to memory interpreting hex values from console
_command_write:
    ; load character from buffer
    ld a,(hl)
    ; end of string?
    cp 0
    ; yes: no data
    jr z, @null
    ; parse address (1-4 hex digits) into memory pointer
    call hex_word_val
@data:
    ; load character from buffer
    ld a,(hl)
    ; end of string?
    cp 0
    ; yes: we're done
    jr z, @end
    ; parse data byte
    call hex_byte_val
    ; write byte to memory
    ld (de),a
    ; advance destination pointer
    inc de
    jr @data
@end:
    cp a                ; Z = success
    ret
    ; w with no data
@null:
    ld hl,CMD_W_NULL_MSG
    call con_puts
    cp a                ; Z = success
    ret

; EXECUTE

; start executing from given address
_command_execute:                
    ; load character from buffer
    ld a,(hl)
    ; end of string?
    cp 0
    ; yes - no data
    jp z, @default_address
    ; parse address (1-4 hex digits) into memory pointer
    call hex_word_val
    ex de,hl
    ; execute from address
    jp (hl)
    ; start executing from default address
@default_address:
    ld hl,RAMSTART
    ; execute from address
    jp (hl)

; LOAD

; load from INTEL HEX - records are read from the buffer
_command_load:
    ; load character from buffer
    ld a,(hl)
    ; end of string?
    cp 0
    ; yes: no data - quit
    jp z, @end
    ; parse first pair of characters - byte count
    call hex_byte_val
    cp 0 
    ; yes - zero byte count - quit 
    jp z, @end
    ; load byte count into C
    ld c,a
    ; parse address high
    call hex_byte_val
    ; load into upper byte of memory pointer
    ld d,a
    ; parse address low
    call hex_byte_val
    ; load into lower byte of memory pointer
    ld e,a
    ; parse record type
    call hex_byte_val
    ; record type zero?
    cp 0
    ; no: quit 
    jp nz, @end
@data:
    ; load character from buffer
    ld a,(hl)
    ; end of string?
    cp 0
    ; yes: we're done
    jr z, @end
    ; no:
    ; parse data byte
    call hex_byte_val
    ; write byte to memory
    ld (de),a
    ; advance destination pointer
    inc de
    ; decrement byte counter
    ; TODO djnz
    dec c
    ; if byte counter not zero then go again
    jr nz,@data
@end:
    cp a                ; Z = success
    ret

    IFDEF INCLUDE_BASIC

; BASIC

; b: BBC BASIC cold start, B: warm start
; b: start BBC BASIC - warm (resuming the program) if BASIC has been cold-started since
; power-up, otherwise cold; b* always cold
; _BASIC_MAGIC is set by the cold start and survives a reset, but not a power cycle
_BASIC_MAGIC_VALUE equ 0x4142           ; "BA" in memory

_command_basic:
    IFDEF HAS_KEYBOARD
    call _basic_caps_on
    ENDIF
@skip_space:
    ld a,(hl)
    cp ' '
    jr nz,@check_cold
    inc hl
    jr @skip_space                      ; skip spaces before an argument
@check_cold:
    cp '*'
    jr z,@cold                          ; b*: force a cold start
    ; no argument - has BASIC been cold-started since power-up?
    ld hl,(_BASIC_MAGIC)
    ld de,_BASIC_MAGIC_VALUE
    or a
    sbc hl,de
    jr nz,@cold
    ld a,CHAR_LF
    call con_putchar
    jp WARM
@cold:
    ld hl,_BASIC_MAGIC_VALUE
    ld (_BASIC_MAGIC),hl
    ld a,CHAR_LF
    call con_putchar
    jp START

    IFDEF HAS_KEYBOARD
; _basic_caps_on: turn caps lock on for BASIC, whose keywords must be typed in capitals,
; in case it has been switched off; on beandeck the cursor becomes a block to match
; destroys: AF
_basic_caps_on:
    ld a,1
    ld (CAPS_LOCK_STATE),a
    IFDEF HAS_RA8875
    ; only the local console shows the cursor; on USB the TFT isn't in use, and may have failed to start
    ld a,(CONSOLE_STATUS)
    cp CONSOLE_STATUS_BEANBOARD
    ret nz
    ld a,RA8875_CURSOR_BLOCK
    jp ra8875_console_set_cursor_shape ; preserves all registers
    ELSE
    ret
    ENDIF
    ENDIF

    ENDIF

    IFDEF HAS_RA8875

; TEXT SIZE

; m 1 or m 2: set the TFT's text size, normal or double, and the console's width
_command_text_mode:
    ld a,(CONSOLE_STATUS)
    cp CONSOLE_STATUS_BEANBOARD
    jr z,@skip_space
    ld hl,CMD_M_CONSOLE_MSG
    jr @error
@next:
    inc hl
@skip_space:
    ld a,(hl)
    cp ' '
    jr z,@next
    ; '1' or '2' to RA8875_TEXT_SIZE_NORMAL or RA8875_TEXT_SIZE_DOUBLE; 
    ; anything else gives a size that isn't known
    sub '1'
    ld c,a
    ; nothing but spaces after the digit?
@skip_trailing:
    inc hl
    ld a,(hl)
    cp ' '
    jr z,@skip_trailing
    cp 0
    jr nz,@unknown
    ld a,c
    call ra8875_console_set_text_size
    jr nz,@unknown
    call ra8875_console_get_columns
    ld (CONSOLE_COLUMNS),a
    cp a                            ; Z = success
    ret
@unknown:
    ld hl,CMD_M_SIZE_MSG
@error:
    call con_puts
    or 0xff                         ; NZ = error
    ret

    ENDIF

; HELP

; ? = show command summary
_command_help:
    ld hl, HELP_MSG             ; sections for optional features are built in only when present
    call con_puts
    cp a                ; Z = success
    ret