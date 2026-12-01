; monitor_ram.asm - RAM for the monitor
; Included last in the target's RAM section at the end of its marvin.asm

    PUBLIC COMMAND_BUFFER

    IFDEF INCLUDE_BASIC
_BASIC_MAGIC:       DEFS 2                  ; magic number: BASIC has been cold-started (monitor.asm, _command_basic)
    ENDIF

COMMAND_BUFFER_LEN      equ 256             ; up to 255 characters and a null, as a BBC BASIC line

COMMAND_BUFFER:     DEFS COMMAND_BUFFER_LEN ; command buffer (monitor.asm line input, BASIC OSCLI)
