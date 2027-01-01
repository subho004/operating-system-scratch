# AGENTS.md — OS tutorial learning project

Instructions for any AI agent continuing this project in a new session.

---

## What this project is

The learner is working through **[cfenollosa/os-tutorial](https://github.com/cfenollosa/os-tutorial)** (“How to create an OS from scratch”) on a **Mac** (`darwin`, shell: `zsh`).

- Workspace: `/Users/subhajithait/Documents/testing/os`
- Entry pointer: `Readme.md` → `https://github.com/cfenollosa/os-tutorial`
- Study notes live in **`docs/NOTES.md`** (source of truth for concepts + progress)
- Code is mostly NASM x86 real-mode boot-sector assembly (`.asm` → `.bin` via NASM, run in QEMU)

This is a **learning / tutoring** workflow, not a production codebase. Prefer teaching clarity over refactors or unsolicited file rewrites.

---

## How the learner works with the agent

Typical request patterns — follow them:

1. **“Tell me about X”** (concepts from the next lesson README, e.g. stack, segmentation)
   - Explain clearly in the tutorial’s context.
   - **Append** the explanation to `docs/NOTES.md`.
   - Mark progress as “concepts noted; code next” if they haven’t added the lesson files yet.

2. **“I added new files / explain this file”**
   - Read the files.
   - Explain line-by-line or by section.
   - Give **assemble + run commands**.
   - Update `docs/NOTES.md` (lesson section + progress checklist + **Handy commands cheat sheet**).

3. **Command failures** (e.g. `qemu: command not found`)
   - Diagnose on this Mac: use `qemu-system-x86_64` / `qemu-system-i386`, not bare `qemu`.
   - Prefer `-drive format=raw,file=FILE.bin` to avoid QEMU raw-format warnings.

4. **Keep asking questions throughout the course**
   - Continuously maintain `docs/NOTES.md`. Never let notes fall behind the conversation.

Do **not** jump ahead and write entire future lessons unless asked. Do **not** commit unless the user explicitly asks.

---

## Always maintain `docs/NOTES.md`

`docs/NOTES.md` must stay up to date. When adding material:

| Update              | Where                                                               |
| ------------------- | ------------------------------------------------------------------- |
| Progress checkboxes | Top `## Progress`                                                   |
| Concept write-ups   | Dedicated section for that topic/lesson                             |
| File walkthroughs   | `## Lesson NN — ...` with tables / key ideas                        |
| Run commands        | In that lesson section **and** in `## Handy commands (cheat sheet)` |
| Glossary            | Only if a lasting new term appears                                  |

Style for notes: concise, tables OK, include copy-pasteable bash. Match existing structure.

---

## Environment (Mac)

Tools installed via Homebrew:

```bash
brew install qemu nasm
# binaries typically under /opt/homebrew/bin/
```

| Tool                                       | Use                                       |
| ------------------------------------------ | ----------------------------------------- |
| `nasm`                                     | Assembler (`-f bin` for raw boot sectors) |
| `qemu-system-x86_64` or `qemu-system-i386` | Emulator (no `qemu` alias)                |
| `xxd`                                      | Inspect `.bin` bytes                      |

Standard run pattern:

```bash
nasm -f bin FILE.asm -o FILE.bin
qemu-system-x86_64 -drive format=raw,file=FILE.bin
```

- Quit QEMU: `Ctrl+C`
- Multi-file lessons: assemble the **main** file only if it `%include`s others (e.g. lesson 05 → `boot_sect_main.asm`)
- All `%include`d files must sit in the **same directory**

---

## Technical conventions learned so far

- Boot sector = **512 bytes**, ends with **`dw 0xaa55`** (on disk `55 aa`)
- BIOS loads boot sector at **`0x7C00`**
- Prefer **`[org 0x7c00]`** for correct label addresses (or set segment registers — lesson 06)
- Print via BIOS: `ah=0x0e`, char in `al`, `int 0x10`
- Strings: null-terminated (`db 'text', 0`); pass address in **`bx`** to `print`
- Hex print: value in **`dx`**, `call print_hex`
- Functions: `call` / `ret`, wrap with `pusha` / `popa`
- Stack grows **down**; `bp`/`sp`; tutorial demo stack at `0x8000`
- Real-mode address: **`physical = (segment << 4) + offset`**
- Cannot `mov` immediates into `ds`/`es`/… — use a GP register first

Language of `.asm` files: **x86 assembly, Intel syntax, NASM**.

Lesson 18+: `cpu/` has IDT/ISRs; IDT globals live in `idt.c` (`extern` in header — modern GCC `-fno-common`).
Lesson 19+: PIC remapped so IRQs use IDT **32–47**; `register_interrupt_handler` for device callbacks.
Lesson 20: `sti` + PIT (`IRQ0`) + keyboard (`IRQ1`, port `0x60` scancodes).
Lesson 21: `libc/`, ports in `cpu/`, `irq_install()`, shell via `user_input` / `END`.
Lesson 22: bump `kmalloc` from `0x10000`; shell `PAGE`; `types.h` → `type.h`.
Lesson 23: `<stdint.h>`/`size_t`, `kernel_main` + `_start`, ISR handlers take `registers_t *`.
Lesson 24: El Capitan rebuild guide only — we keep Homebrew `i686-elf-*` (no source rebuild).
Makefile: `-ffreestanding -Wall -Wextra` (no `-nostdlib`/`-nostdinc`).

---

## Progress (keep in sync with `docs/NOTES.md`)

Update both places when a lesson is finished.

- [x] 00 — Environment (NASM, QEMU)
- [x] 01 — `boot_sect_simple.asm` (infinite loop boot sector)
- [x] 02 — `boot_sect_hello.asm` (print Hello)
- [x] 03 — `boot_sect_memory.asm`, `boot_sect_memory_org.asm` (offsets / pointers / `org`)
- [x] 04 — `boot_sect_stack.asm`
- [x] 05 — functions/strings (`boot_sect_print.asm`, `boot_sect_print_hex.asm`; old main replaced by 07)
- [x] 06 — `boot_sect_segmentation.asm`
- [x] 07 — Disk (`boot_sect_main.asm` + `boot_sect_disk.asm`; print helpers included)
- [x] 08 — `32bit-print.asm` (PM VGA print helper; not runnable alone)
- [x] 09 — `32bit-gdt.asm` (GDT data; not runnable alone)
- [x] 10 — Enter PM (`32bit-main.asm`, `32bit-switch.asm`)
- [x] 11 — Cross-compiler: Homebrew `i686-elf-gcc` / `i686-elf-ld` (use instead of tutorial `i386-elf-*`)
- [x] 12 — Kernel C (`function.c`, `localvars.c`, `functioncalls.c`, `pointers.c`)
- [x] 13 — Barebones kernel (`bootsect.asm`, `kernel.c`, `kernel_entry.asm`, `Makefile`)
- [x] 14 — Checkpoint (`14-checkpoint/` + GDB debug)
- [x] 15 — Video I/O ports (`14-checkpoint/drivers/ports.*`, updated `kernel.c`)
- [x] 16 — Video driver (`screen.c` / `kprint` in `14-checkpoint/`)
- [x] 17 — Video scroll (`util.c` + scroll in `screen.c`)
- [x] 18 — Interrupts (`14-checkpoint/cpu/` IDT/ISR)
- [x] 19 — IRQs / PIC (remap + irq stubs in `14-checkpoint/cpu/`)
- [x] 20 — Timer + keyboard (`cpu/timer.*`, `drivers/keyboard.*`)
- [x] 21 — Shell (`libc/`, `user_input`, ports in `cpu/`)
- [x] 22 — malloc (`kmalloc` in `libc/mem.c`)
- [x] 23 — Fixes (freestanding, stdint, `kernel_main`, ISR pointer ABI)
- [x] 24 — El Capitan note (use Homebrew `i686-elf-*`; no code change)
- [ ] Beyond tutorial — FS / usermode / etc. (upstream ends at 24)

Tutorial rule: go folder-by-folder; don’t skip prerequisites.

---

## Current files in the workspace

| File                                                               | Lesson                                            |
| ------------------------------------------------------------------ | ------------------------------------------------- |
| `Readme.md`                                                        | Link to tutorial                                  |
| `docs/NOTES.md` | Full study notes + command cheat sheet (moved from repo root) |
| `docs/Compare-with-Modern-OSes.md` | Beginner + mid-level + deep-dive comparison with Linux/Windows/macOS |
| `os-tutorial/` / `xv6-riscv/` | Git submodules (upstream tutorial; MIT xv6 for comparison) |
| `AGENTS.md`                                                        | This file — agent handoff                         |
| `boot_sect_simple.asm`                                             | 01                                                |
| `boot_sect_hello.asm`                                              | 02                                                |
| `boot_sect_memory.asm`                                             | 03                                                |
| `boot_sect_memory_org.asm`                                         | 03                                                |
| `boot_sect_stack.asm`                                              | 04                                                |
| `boot_sect_print.asm`                                              | 05 include (still used by 07)                     |
| `boot_sect_print_hex.asm`                                          | 05 include (still used by 07)                     |
| `boot_sect_segmentation.asm`                                       | 06                                                |
| `boot_sect_main.asm`                                               | **07** main (disk; replaced old 05 main)          |
| `boot_sect_disk.asm`                                               | 07 `disk_load`                                    |
| `32bit-print.asm`                                                  | 08 PM VGA print (`print_string_pm`)               |
| `32bit-gdt.asm`                                                    | 09 GDT + descriptor + CODE_SEG/DATA_SEG           |
| `32bit-main.asm`                                                   | **10** PM boot main                               |
| `32bit-switch.asm`                                                 | 10 `switch_to_pm`                                 |
| `function.c` / `localvars.c` / `functioncalls.c` / `pointers.c`    | 12 C → asm exploration                            |
| `bootsect.asm` / `kernel.c` / `kernel_entry.asm` / root `Makefile` | **13** (legacy flat)                              |
| `14-checkpoint/`                                                   | **14–24** active tree (`make run` / `make debug`) |
| `14-checkpoint/cpu/`                                               | IDT/IRQ, timer, ports, `type.h`, fixed interrupts |
| `14-checkpoint/drivers/keyboard.*`                                 | Keyboard + shell line buffer                      |
| `14-checkpoint/libc/`                                              | mem (`kmalloc`/`size_t`) + string                 |
| `14-checkpoint/boot/kernel_entry.asm`                              | `_start` → `kernel_main`                          |
| `*.bin` / `*.o`                                                    | Built artifacts (regenerate; safe to overwrite)   |

No `.github/` docs in this repo currently. If `.github/**/*.md` appears later, read those too.

---

## Communication preferences

- Direct, concise explanations; expand when teaching a new concept.
- Use code citations when referring to existing project files.
- Prefer pointed answers; don’t dump unrelated theory.
- Bold sparingly.
- When explaining asm: tables for registers/attempts are welcome.
- Always give **working Mac commands** (`qemu-system-x86_64`, Homebrew paths as needed).
- Check/update markdown under `.github` if that folder exists (user preference).

---

## Git

- Only commit when the user explicitly asks.
- Never force-push, amend shared history, or skip hooks unless they request it.
- Don’t commit secrets; this project shouldn’t have any.

---

## Session start checklist

1. Read **`docs/NOTES.md`** progress + latest lesson section.
2. List `*.asm` in the workspace vs progress (detect newly added files).
3. Numbered tutorial is complete through **24**. Further work is open-ended (or another resource).
   Note: `boot_sect_main.asm` is the **lesson 07** disk main (not the old lesson-05 hello main).
   Note: use `i686-elf-gcc` / `i686-elf-ld` where the tutorial writes `i386-elf-*`.
   Note: active kernel tree is **`14-checkpoint/`**; entry is `kernel_main` via `_start`; types are `uint*_t`.
4. After any teaching or new file explanation → update **`docs/NOTES.md`** (and this progress list if lessons advance).

---

## Useful tutorial links

- Course root: https://github.com/cfenollosa/os-tutorial
- Numbered lessons end at **24**; upstream is abandoned beyond that
- Inspired by: “Writing a Simple Operating System — from Scratch” (Birmingham PDF referenced in the tutorial)
