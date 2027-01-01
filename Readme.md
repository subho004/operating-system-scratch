<div align="center">

# Writing an OS from Scratch

**A follow-along of [cfenollosa/os-tutorial](https://github.com/cfenollosa/os-tutorial), rebuilt on a modern macOS toolchain, with study notes.**

[![Tutorial](https://img.shields.io/badge/tutorial-cfenollosa%2Fos--tutorial-blue?logo=github)](https://github.com/cfenollosa/os-tutorial)
[![Lessons](https://img.shields.io/badge/lessons-00%E2%80%9324%20complete-brightgreen)](#progress)
[![Assembler](https://img.shields.io/badge/assembler-NASM-informational)](https://www.nasm.us/)
[![Language](https://img.shields.io/badge/language-C%20%2B%20x86%20asm-orange)](#whats-in-this-repo)
[![Emulator](https://img.shields.io/badge/emulator-QEMU-ff6600?logo=qemu&logoColor=white)](https://www.qemu.org/)
[![Platform](https://img.shields.io/badge/platform-macOS-lightgrey?logo=apple)](#prerequisites)
[![Target](https://img.shields.io/badge/target-i686%20(32--bit%20x86)-red)](#prerequisites)
[![Purpose](https://img.shields.io/badge/purpose-learning-yellow)](#about)

</div>

---

## About

This repository is my work through the excellent
[**os-tutorial**](https://github.com/cfenollosa/os-tutorial) by
[Carlos Fenollosa](https://github.com/cfenollosa): a step-by-step course that
takes you from a 512-byte boot sector to a small 32-bit kernel with a screen
driver, interrupts, a keyboard, a tiny shell and `malloc`.

I followed it lesson by lesson to learn how a computer boots and how an OS
works. Along the way I:

- typed out and ran every lesson's code myself,
- kept detailed study notes in [`docs/NOTES.md`](docs/NOTES.md),
- adjusted the code and tooling for **current versions of macOS, Homebrew, GCC and QEMU**, since the tutorial was written years ago (see [Changes from the original](#changes-from-the-original)).

> **This is a learning project, not a new OS.** All credit for the course design,
> lesson structure and original code belongs to the upstream author. If you want
> to learn this material, start with the original tutorial.

## Credits

- **Tutorial and original code:** [Carlos Fenollosa](https://github.com/cfenollosa) and the [os-tutorial contributors](https://github.com/cfenollosa/os-tutorial/graphs/contributors). The upstream repo is BSD 3-Clause licensed.
- **Inspiration for the tutorial:** *Writing a Simple Operating System from Scratch* by Nick Blundell (University of Birmingham), which the upstream README credits.

- **xv6-riscv:** MIT's teaching kernel, included as the `xv6-riscv/` submodule so you can compare a Unix-like kernel with processes and a filesystem to the one built here. See its own license in that folder.

The upstream tutorial is included here as a git submodule at
[`os-tutorial/`](os-tutorial/), pinned to a specific commit, so you can read the
original lesson READMEs next to my version.

## Progress

All lessons are done.

| #  | Lesson                              | #  | Lesson                           |
| -- | ----------------------------------- | -- | -------------------------------- |
| 00 | Environment (NASM, QEMU)            | 12 | Kernel C                         |
| 01 | Boot sector barebones               | 13 | Barebones kernel                 |
| 02 | Boot sector print                   | 14 | Checkpoint                       |
| 03 | Boot sector memory (`org`)          | 15 | Video I/O ports                  |
| 04 | Boot sector stack                   | 16 | Video driver                     |
| 05 | Functions and strings               | 17 | Video scroll                     |
| 06 | Segmentation                        | 18 | Interrupts (IDT / ISR)           |
| 07 | Disk loading (`int 0x13`)           | 19 | IRQs / PIC remap                 |
| 08 | 32-bit print (VGA)                  | 20 | Timer and keyboard               |
| 09 | GDT                                 | 21 | Shell                            |
| 10 | Enter 32-bit protected mode         | 22 | `malloc`                         |
| 11 | Cross-compiler                      | 23 | Fixes (freestanding, `stdint`)   |
|    |                                     | 24 | El Capitan / Mac toolchain note  |

## What's in this repo

```text
.
├── Readme.md                 # you are here
├── docs/
│   ├── NOTES.md              # my follow-along study notes (concepts, walkthroughs, cheat sheet)
│   └── Compare-with-Modern-OSes.md  # how this toy kernel compares to Linux, Windows, macOS
├── AGENTS.md                 # handoff notes for AI coding agents
├── os-tutorial/              # submodule: the upstream tutorial
├── xv6-riscv/                # submodule: MIT's xv6 teaching kernel, for comparison
│
├── boot_sect_*.asm           # lessons 01–07: real-mode boot sectors
├── 32bit-*.asm               # lessons 08–10: GDT and protected mode
├── function.c, ...           # lesson 12: C to assembly experiments
├── bootsect.asm, kernel*.{c,asm}, Makefile   # lesson 13: first kernel (flat layout)
│
└── 14-checkpoint/            # lessons 14–23: the full kernel
    ├── boot/                 # boot sector, GDT, disk, protected-mode switch
    ├── cpu/                  # IDT, ISRs, IRQs, timer, port I/O
    ├── drivers/              # VGA screen, keyboard
    ├── kernel/               # kernel_main, shell
    ├── libc/                 # mem (kmalloc), string helpers
    └── Makefile
```

## Prerequisites

Tested on macOS with [Homebrew](https://brew.sh/):

```bash
brew install qemu nasm
brew install i686-elf-gcc i686-elf-binutils   # cross-compiler (lesson 11)
brew install i386-elf-gdb                     # optional, for `make debug`
```

| Tool                                | Purpose                                       |
| ----------------------------------- | --------------------------------------------- |
| `nasm`                              | Assembles boot sectors and `elf32` objects    |
| `i686-elf-gcc` / `i686-elf-ld`      | Freestanding C compiler and linker            |
| `qemu-system-x86_64` (or `-i386`)   | Runs the resulting disk image                 |
| `i386-elf-gdb`                      | Debugging the kernel through QEMU's GDB stub  |

## Getting started

Clone with the submodule:

```bash
git clone --recurse-submodules <this-repo-url>
# already cloned without it?
git submodule update --init
```

### Run a single boot-sector lesson (01–07)

```bash
nasm -f bin boot_sect_hello.asm -o boot_sect_hello.bin
qemu-system-x86_64 -drive format=raw,file=boot_sect_hello.bin
```

Lessons that `%include` other files (05, 07, 10) are assembled from their main
file only, for example `boot_sect_main.asm` or `32bit-main.asm`.

### Build and run the full kernel (14–23)

```bash
cd 14-checkpoint
make run        # build os-image.bin and boot it in QEMU
make debug      # QEMU with a GDB stub on :1234, then attach i386-elf-gdb
make clean
```

Quit QEMU with `Ctrl+C` in the terminal.

## Changes from the original

The upstream tutorial targets older Linux and macOS setups. Here is what I changed
to make it work today:

| Upstream                          | This repo                                                                  |
| --------------------------------- | -------------------------------------------------------------------------- |
| `i386-elf-gcc` / `i386-elf-ld`    | Homebrew `i686-elf-gcc` / `i686-elf-ld` (already 32-bit, so no `-m32`)     |
| Bare `qemu` command               | `qemu-system-x86_64` with `-drive format=raw,file=...` (avoids the raw-format warning) |
| Hand-built toolchain (lesson 11, 24) | One `brew install` for the toolchain                                    |
| Older GCC defaults                | Globals shared across files are declared `extern` in headers, since GCC now defaults to `-fno-common` (IDT globals live in `idt.c`) |
| `types.h` with custom typedefs    | `<stdint.h>` / `size_t` (`uint8_t`, `uint32_t`, ...) as in lesson 23       |
| Kernel entry in `kernel.c`        | `_start` in `kernel_entry.asm` calls `kernel_main`                         |
| ISR handlers take a struct by value | Handlers take `registers_t *` (pointer ABI fix from lesson 23)          |
| Default flags                     | `-ffreestanding -Wall -Wextra -fno-exceptions -fno-stack-protector`        |
| Disk image size                   | `make` pads `os-image.bin` so the BIOS can read the 16 sectors the boot sector requests |

## Study notes

[`docs/NOTES.md`](docs/NOTES.md) is the main learning artifact here. It has:

- concept write-ups (BIOS, real mode, segmentation, the stack, CHS disk reads, protected mode, the GDT, interrupts, the PIC),
- line-by-line walkthroughs of every lesson's code,
- a **Handy commands cheat sheet** with copy-pasteable commands,
- a progress checklist.

There is also [`docs/Compare-with-Modern-OSes.md`](docs/Compare-with-Modern-OSes.md): a beginner, mid-level and deep-dive comparison of this kernel with Linux, Windows and macOS (architecture, boot chain, interrupts, system calls, virtual memory, scheduling), with Mermaid diagrams and a roadmap for closing the gap.

## Acknowledgements

Thank you to Carlos Fenollosa for writing and maintaining the tutorial, and to
everyone who has contributed fixes to it. If this repo is useful to you, give
[the original](https://github.com/cfenollosa/os-tutorial) a star.

## License

The upstream tutorial in `os-tutorial/` is © 2018 Carlos Fenollosa under the
[BSD 3-Clause License](os-tutorial/LICENSE). Code in this repo derives from that
tutorial, so please keep its copyright notice if you reuse it. My own notes
and modifications have no separate license file yet.
