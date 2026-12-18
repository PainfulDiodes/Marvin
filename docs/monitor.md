# Marvin Z80 monitor program
Marvin is a simple monitor program designed to work with the [BeanZee](https://github.com/PainfulDiodes/BeanZee) Z80 development board. It will also work with my [Z80 breadboard computer](https://github.com/PainfulDiodes/z80-breadboard-computer), and should be easy to adapt for other Z80 homebrew designs.  

BeanZee is a board for experimentation and learning. The primary function of Marvin is to be able to load and run programs on BeanZee that have been written and cross-assembled or cross-compiled on a host computer.

Example programs to run on BeanZee are provided in [BeanZeeBytes](https://github.com/PainfulDiodes/BeanZeeBytes)

## Building Marvin
See the main [readme](../README.md)

## Marvin and BeanZee

The BeanZee board has 32k RAM and 8k / 32k ROM. Marvin (and other potential firmware) is loaded into the ROM. The top 4k of the RAM is reserved for system use (stack, buffers etc), but the remainder of the RAM is available for user programs.  

BeanZee has an FTDI UM245R USB interface for communication with a host computer using a terminal emulator.

Memory map:  
0000 - 7FFF : 32k ROM  
8000 - FFFF : 32k RAM  

Stack starts at top of RAM (FFFF) (working down)  
System RAM starts from F000

8000-EFFF is available for user progams.

Marvin expects to find an [FTDI UM245R USB to Parallel FIFO Development Module](https://ftdichip.com/wp-content/uploads/2020/08/DS_UM245R.pdf) at ports 0 and 1:

Port 0 : status (read only)  
Port 1 : data (read / write)

Status byte:  
Bit 0 : device ready for data to be written (active low)  
Bit 1 : data available in read buffer (active low)  

## Marvin and BeanBoard
In addition, with the BeanBoard build, additional ports are defined:

Port 2 / 3 : keyboard  
Port 4 : LCD control port  
Port 5 : LCD data port
Port 6 / 7 : GPIO  

## Basic interaction
When BeanZee is reset it responds with a Marvin welcome message and a prompt, similar to:

    MARVIN 1.5 20261217
    Z80 homebrew monitor program
    (c) Stephen Willcock 2024
    https://github.com/PainfulDiodes
    ]

*Using BeanBoard, either the BeanZee USB or the BeanBoard keyboard and display can be used for the console. The default console input/output for BeanBoard is the keyboard and LCD display. Holding down the BeanBoard Shift key when resetting BeanZee will switch to using the USB for the console, and holding down Ctrl will switch to using the BeanBoard keyboard/display. Resetting without either key keeps the console that was in use before the reset; after power-up it is the BeanBoard keyboard/display.*

*On BeanBoard and BeanDeck, caps lock is on after power-up and after a reset, since BASIC keywords must be typed in capitals; monitor commands work in either case. On BeanDeck the cursor is a block while caps lock is on and an underline while it is off.*

Marvin interprets inputs character-by-character, echoing each character back to the console, and waits for a carriage return character (\r) before processing a command. 

Newline (\n) characters are also interpreted as an end-of-command, and so a \r\n combination will result in an additional empty command. This is harmless, but will be visible as an additional prompt line.

When sending responses back to the console, Marvin will terminate lines with \r\n.

This behaviour has been found to work with VT100/ANSI terminal emulation, e.g. GNU screen.

If the terminal emulator is opened after a reset to USB, the welcome message may be cut short, with no prompt. Marvin sends the message without waiting for a terminal, so it is probably held in the UM245R until the port is opened, when all but the first USB packet (62 characters) is lost. Marvin is running normally: press Enter to get a prompt. To see the whole message, open the terminal emulator before resetting.

A command line can be up to 255 characters long. Characters typed after that are ignored and not echoed, but backspace, escape and carriage return still work.

Backspace for correcting a command is supported - back to the start of the current line. Hitting the escape key (\e) will cause everything on the current line to be ignored, and move to a new line and new prompt.

Spaces between a command and its arguments are optional. This allows for very compact commands, or for commands to be spaced out to make them easier to read.

The monitor is case insensitive: commands, values, file names and answers to confirmations can be typed in either case, so `r0040` and `R0040` are the same command.

Values are entered in hexadecimal (no prefix or suffix). Addresses and lengths are 16-bit values of 1 to 4 digits, ended by a space or the end of the line, so `200` and `0200` are the same address. Data bytes are always 2 digits, and spaces between them are optional.

There are a handful of commands, and most of them use a single letter.

## r command

The (r)ead command will read 16 bytes from memory and output the values to the console, 8 to a line:

    ]r
    0000: 31 FF FF C3 D7 00 00 00 
    0008: C3 00 00 00 00 00 00 00 

The r command uses a memory cursor which is initially reset to zero – so the first “r” after a reset will start reading from address zero – where Marvin is located.

The cursor will move forward with subsequent reads:

    ]r
    0000: 31 FF FF C3 D7 00 00 00 
    0008: C3 00 00 00 00 00 00 00 
    ]r
    0010: C3 00 00 00 00 00 00 00 
    0018: C3 00 00 00 00 00 00 00 
    ]r
    0020: C3 00 00 00 00 00 00 00 
    0028: C3 00 00 00 00 00 00 00 
    ]

You can also specify a memory location as a parameter after the r command, this will move the cursor to the address you provide:

    ]r001a
    001A: 00 00 00 00 00 00 C3 00 
    0022: 00 00 00 00 00 00 C3 00 
    ]r
    002A: 00 00 00 00 00 00 C3 00 
    0032: 00 00 00 00 00 00 C3 00 
    ]

As whitespace is ignored – “r001a” and “r 001a” are treated the same.

Leading zeros can be left out:

    ]r200
    0200: F8 FE 00 C8 23 FE 41 38 
    0208: 06 FE 5B 30 02 F6 20 FE 
    ]

## x command

The e(x)ecute command causes the CPU to jump to and continue executing from a given address. In the example, the command is to execute from address zero, which is where Marvin starts, so Marvin initialises:

    ]r0
    0000: 31 FF FF C3 D7 00 00 00 
    0008: C3 00 00 00 00 00 00 00 
    ]x0000
    MARVIN 1.5 20261217
    Z80 homebrew monitor program
    (c) Stephen Willcock 2024
    https://github.com/PainfulDiodes
    ]

Doing an e(x)ecute Without an address will execute from the bottom of user RAM (0x8000).

## w command

The (w)rite command will write a number of bytes from the console into a given memory location.
The start (hex) address has to be provided after the w and then subsequent hex pairs are interpreted as a sequence of values to be written to consecutive addresses. The command

    w 8000 3e 0a d3 01 3e

will write

    Addr Value
    ---- -----
    8000 3e
    8001 0a
    8002 d3
    8003 01
    8004 3e

An entire program could be entered into memory using this command.

## : command

The Marvin load (:) command accepts data in Intel HEX format. Each command (line / record) is treated independently and like the w command it will write data to memory.

Intel HEX uses a colon to mark the beginning of a record and so we use the colon character to specify the load command.

A sample Intel HEX file:

    :109000003E0AD3013E48D3013E65D3013E6CD301F5
    :109010003E6CD3013E6FD3013E21D3013E0AD30102
    :05902000D301C30000B4
    :00000001FF

Taking the first line:  

* 10 is the number of data bytes being sent (in hex) – 16 bytes in this case
* 9000 is the load address (in hex)  
* 00 is the record type – which is “data”  
* 3E0AD3013E48D3013E65D3013E6CD301 is the actual data to be loaded (in hex)  
* F5 is a checksum that can be used to test the integrity of the data  

A program prepared as an Intel HEX format file may be loaded into memory by sending the file via a terminal emulator, and then it can be executed using the x command. Each line of the file is taken as a command, and hence the prompt “]” appears as each line is processed:

    MARVIN 1.5 20261217
    Z80 homebrew monitor program
    (c) Stephen Willcock 2024
    https://github.com/PainfulDiodes

    ]:109000003E0AD3013E48D3013E65D3013E6CD301F5
    ]:109010003E6CD3013E6FD3013E21D3013E0AD30102
    ]:05902000D301C30000B4
    ]:00000001FF
    ]x 9000

    Hello!
    MARVIN 1.5 20261217
    Z80 homebrew monitor program
    (c) Stephen Willcock 2024
    https://github.com/PainfulDiodes
    ]

This program ends by jumping to address zero, which restarts Marvin.

Marvin only supports a subset of the Intel HEX specification. For example:  

* Marvin does not accept anything before the “:” on a line (apart from whitespace which is ignored)
* Only the Intel HEX “data” record type is recognised
* The Intel HEX format uses a checksum for validating data integrity – this is ignored by Marvin
* As the command is interpreted and executed without checksum validation, if a record is truncated, then any complete bytes of data already received will be written to memory

## b command

The `b` command launches BBC BASIC. The first time after power-up it does a cold start, clearing variables and any program:

    ]b

    BBC BASIC (Z80) Version 5.00
    (C) Copyright R.T.Russell 2025
    >

After that, `b` does a warm start, resuming the existing program and variables, for example after `QUIT` or a reset:

    ]b

    >

`b*` always does a cold start. Use it if memory used by BASIC has been overwritten, for example by running your own program at 0x8000, as a warm start would then fail.

On BeanBoard and BeanDeck, `b` also turns caps lock on, in case it has been switched off, since BASIC keywords must be typed in capitals. Returning to the monitor leaves caps lock as it is.

## m command

BeanDeck only. The `m` command sets the size of the text on the TFT display: `m 1` for normal size (100 columns, 30 rows) or `m 2` for double size (50 columns, 15 rows). The screen is cleared, and the prompt starts at the top left. The colours, and the cursor's colour, are kept.

    ]m 2

Anything other than 1 or 2 gives an error, as does `m` when the console is USB rather than the TFT. A reset returns to double size.

## ? command

The `?` command lists the commands available in the current build.

## ; command

Anything on a line after `;` at the start is ignored, so it can be used for comments, for example in a file of commands sent from a terminal emulator:

    ]; this is a comment
    ]

## File commands

BeanDeck only. These commands work with files on flash storage cartridges, using the BeanDeck File System (BDFS).

There are six drives, A to F, one for each cartridge slot. At startup Marvin selects the first drive that has a cartridge, and the prompt shows the selected drive's letter, e.g. `A]`. With no cartridge fitted the prompt is just `]`.

File names have up to 8 characters, optionally followed by a dot and an extension of up to 3. Longer names are cut to fit, and letters are converted to upper case. File sizes are shown in hexadecimal.

### @ command

Selects a drive. The letter follows the `@` with no space between them:

    A]@b
    B]

The cartridge isn't checked until the drive is used, so selecting an empty slot only gives an error ("No device in slot") on the next file command.

### f command

(F)ormats the selected drive, **removing all its files**, after asking for confirmation. Type `y` to go ahead; any other key cancels, and `Cancelled` is shown.

    A]f games
    Format A? y/n y
    Formatting drive A
    W25Q16 2MB [EF4015]
    Format ok - GAMES
    A]

The volume name is optional, up to 11 characters, and is converted to upper case. Without one, the drive is named after its letter, e.g. `BDFS-A`.

### d command

Lists the (d)irectory of the selected drive: the cartridge type, the volume name, then each file with its size. If there are deleted files, they are counted at the end:

    A]d
    W25Q16 2MB [EF4015]
    GAMES
      HELLO    BIN 0025
      DATA         1000
    2 file(s)
    1 deleted
    A]

`d*` lists the deleted files too, each marked `(deleted)`.

### s command

(S)aves an area of memory to a file. The parameters are the file name, the start address and the length:

    A]s hello.bin 9000 25
    Saved HELLO.BIN 9000 0025
    A]

Without a length, 0x1000 bytes (4k) are saved, and without an address, they are saved from 0x8000. The largest file is 0xF000 bytes. An existing file isn't replaced: saving with the same name gives a "File exists" error, so delete the old file first.

### l command

(L)oads a file into memory at the given address, or at 0x8000 without one. The address it was saved from isn't stored with the file.

    A]l hello.bin 9000
    Loaded HELLO.BIN 9000 0025
    A]

### e command

(E)rases a file, after asking for confirmation in the same way as `f`:

    A]e hello.bin
    Delete hello.bin? y/n y
    Deleted HELLO.BIN
    A]

The file is only marked as deleted. New files are stored after the last remaining file, so space freed before that file can't be used again until the drive is formatted.

## BeanZeeBytes
Example programs that can be loaded and run on BeanZee can be found in [BeanZeeBytes](https://github.com/PainfulDiodes/BeanZeeBytes).
