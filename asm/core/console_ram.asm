; console_ram.asm - RAM for the console, on every target
; Included in the target's RAM section at the end of its marvin.asm

    PUBLIC CONSOLE_COLUMNS

CONSOLE_COLUMNS:    DEFS 1                  ; console width in characters; 0 = no limit (USB)
