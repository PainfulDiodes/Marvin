; mos_ram.asm - RAM for BBC BASIC's MOS layer (MOS.asm)
; Included in the target's RAM section at the end of its marvin.asm, in builds with BASIC

    PUBLIC BASIC_TRAP_COUNT, BASIC_FLAGS, BASIC_INKEY

BASIC_TRAP_COUNT:   DEFS 1                  ; calls of TRAP until the next escape poll
BASIC_FLAGS:        DEFS 1                  ; bit 7: escape pending, bit 6: escape disabled
BASIC_INKEY:        DEFS 1                  ; key read by the escape poll, for the next read; 0 = none
