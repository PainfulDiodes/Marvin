; monitor_ram.asm - RAM for the monitor
; Included last in the target's RAM section at the end of its marvin.asm:
; the command buffer has no fixed size and grows toward the stack

    PUBLIC CMD_BUFFER

    IFDEF INCLUDE_BASIC
_BASIC_MAGIC:       DEFS 2                  ; magic number: BASIC has been cold-started (monitor.asm, _cmd_basic)
    ENDIF

CMD_BUFFER:                                 ; command buffer
