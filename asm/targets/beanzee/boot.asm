; boot.asm - Boot sequence (BeanZee target)
;
; _boot is entered from the reset vector in asm/core/entry.asm, with SP set.
;
; BeanZee (USB only): boot to Marvin monitor
;
    EXTERN marvin_coldstart     ; monitor.asm - cold start
    EXTERN CONSOLE_COLUMNS      ; console_ram.asm - console width
;
_boot:
    ld bc,0x8000                ; power-up debounce delay (~100ms at 10MHz)
@powerup:
    nop
    dec bc
    ld a,b
    or c
    jr nz,@powerup
    xor a                       ; console width 0, no limit: USB is the only console
    ld (CONSOLE_COLUMNS),a
    jp marvin_coldstart
