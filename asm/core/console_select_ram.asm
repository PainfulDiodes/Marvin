; console_select_ram.asm - RAM for console selection
; Included first in the target's RAM section at the end of its marvin.asm, so that these
; stay at SYSTEM_RAMSTART whatever the other RAM files hold, and a build loaded into RAM
; finds the setting left by the ROM

    PUBLIC CONSOLE_STATUS

CONSOLE_STATUS:     DEFS 1                  ; active console (CONSOLE_STATUS_USB / CONSOLE_STATUS_BEANBOARD)
_CONSOLE_MAGIC:     DEFS 2                  ; magic number: CONSOLE_STATUS was set by an earlier boot (console_select.asm)
