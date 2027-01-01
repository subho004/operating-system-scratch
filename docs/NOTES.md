# OS Tutorial Notes

Notes from following [cfenollosa/os-tutorial](https://github.com/cfenollosa/os-tutorial).  
Updated as questions come up in the course.

---

## Progress

- [x] 00 — Environment (tools installed: NASM, QEMU via Homebrew)
- [x] 01 — Boot sector barebones (`boot_sect_simple.asm`)
- [x] 02 — Boot sector print (`boot_sect_hello.asm`)
- [x] 03 — Boot sector memory (`boot_sect_memory.asm`, `boot_sect_memory_org.asm`)
- [x] 04 — Boot sector stack (`boot_sect_stack.asm`)
- [x] 05 — Functions & strings (`boot_sect_main.asm`, `boot_sect_print.asm`, `boot_sect_print_hex.asm`)
- [x] 06 — Segmentation (`boot_sect_segmentation.asm`)
- [x] 07 — Disk (`boot_sect_main.asm`, `boot_sect_disk.asm` + print includes)
- [x] 08 — 32-bit print (`32bit-print.asm`) — not runnable alone yet
- [x] 09 — GDT (`32bit-gdt.asm`) — data only; not runnable alone
- [x] 10 — Enter PM (`32bit-main.asm`, `32bit-switch.asm` + gdt/print includes)
- [x] 11 — Cross-compiler via Homebrew (`i686-elf-gcc` / `i686-elf-ld`) — verified
- [x] 12 — Kernel C (`function.c`, `localvars.c`, `functioncalls.c`, `pointers.c`)
- [x] 13 — Barebones kernel (`bootsect.asm`, `kernel.c`, `kernel_entry.asm`, `Makefile`)
- [x] 14 — Checkpoint (`14-checkpoint/` tree + `make run` / `make debug`)
- [x] 15 — Video I/O ports (`drivers/ports.c` + cursor write in `kernel.c`)
- [x] 16 — Video driver (`drivers/screen.c`, `kprint` / `kprint_at`)
- [x] 17 — Video scroll (`memory_copy` + scroll in `print_char`)
- [x] 18 — Interrupts (IDT/ISR in `14-checkpoint/cpu/`)
- [x] 19 — IRQs / PIC (`isr` remap + `irq` stubs)
- [x] 20 — Timer + keyboard (`timer.c`, `keyboard.c`, `sti`)
- [x] 21 — Shell (`libc/`, `user_input`, ports → `cpu/`)
- [x] 22 — malloc (`kmalloc` bump allocator in `libc/mem.c`)
- [x] 23 — Fixes (freestanding, `stdint`, ISR pointer ABI)
- [x] 24 — El Capitan / Mac toolchain note (Homebrew `i686-elf-*` already OK)

---

## Environment & tools

### Linux / Mac

- **Linux** — preferred for OS work; tools pack well with the package manager.
- **Mac** — works fine with Homebrew. Later lessons may need a **cross-compiler** (`i386-elf-gcc`) because Apple’s compiler targets macOS, not bare metal.

### Terminal

Text command interface (`zsh` on Mac). Used to assemble code and run QEMU. The whole tutorial is CLI-driven.

### Compiler

Turns source into machine code.

- Early lessons: **assembler** (NASM) is enough.
- Later: C compiler, usually a custom `i386-elf-gcc` that does not assume a normal OS.

### Emulator

Software that pretends to be a whole PC. Run your OS inside it instead of on real hardware.

### NASM (Netwide Assembler)

Assembler for Intel-syntax x86 assembly → raw machine bytes.

```bash
nasm -f bin boot_sect_simple.asm -o boot_sect_simple.bin
```

`-f bin` = plain binary (no ELF/Mach-O wrapper).  
On Mac: `brew install nasm`. Prefer Homebrew’s NASM over Xcode’s.

### QEMU

Emulator used to boot the binary. There is **no** bare `qemu` command on modern Homebrew installs.

```bash
qemu-system-i386 boot_sect_simple.bin
# or
qemu-system-x86_64 boot_sect_simple.bin
```

Silence the raw-format warning:

```bash
qemu-system-x86_64 -drive format=raw,file=boot_sect_simple.bin
# or
qemu-system-x86_64 -fda boot_sect_simple.bin
```

Quit: `Ctrl+C`. In `-nographic` mode: `Ctrl-A` then `X`.

**Install (Mac):**

```bash
brew install qemu nasm
```

**Pipeline:**

```
write .asm  →  NASM  →  .bin  →  QEMU  →  fake PC boots your code
```

---

## Assembler

Tool that turns **assembly** into **raw machine bytes**.

- **Compiler** (GCC): high-level → machine code (many steps).
- **Assembler** (NASM): almost 1:1 — each instruction → opcodes.

Language of `.asm` files: **x86 assembly** (Intel syntax), for NASM.

---

## BIOS (Basic Input/Output System)

Firmware that runs **first** at power-on, before any OS.

What it does for the boot sector:

1. POST (basic hardware check)
2. Finds a bootable disk
3. Loads first **512 bytes** into memory at **`0x7C00`**
4. Checks bytes 511–512 are **`0xAA55`**
5. Jumps to `0x7C00` and runs your code

BIOS does not know your OS — only: load sector 0, verify magic, run it.

Later used via interrupts, e.g.:

- `int 0x10` — video / print
- `int 0x13` — disk
- `int 0x16` — keyboard

---

## CPU registers

Tiny, fast storage **inside the CPU**. Boot code passes arguments to BIOS through registers.

Main real-mode registers:

| Register | Size   | Split into  |
| -------- | ------ | ----------- |
| `ax`     | 16-bit | `ah` + `al` |
| `bx`     | 16-bit | `bh` + `bl` |
| `cx`     | 16-bit | `ch` + `cl` |
| `dx`     | 16-bit | `dh` + `dl` |

Also: `sp`/`bp` (stack), `si`/`di` (pointers), segments (`cs`, `ds`, `es`, `ss`).

```
ax = [ ah | al ]
       high  low
```

Writing `al` does not wipe `ah`, and vice versa.

---

## Interrupts

A request to jump to a predefined service, identified by a number.

**BIOS software interrupts** ≈ calling firmware library functions:

```nasm
int 0x10   ; video services
```

Which function? BIOS looks at **`ah`**.

Print one character (teletype):

| Register | Value      | Meaning         |
| -------- | ---------- | --------------- |
| `ah`     | `0x0e`     | TTY print       |
| `al`     | `'H'`      | character       |
| then     | `int 0x10` | call video BIOS |

Pattern:

1. Interrupt number = service family (`0x10` video, `0x13` disk, …)
2. `ah` = function
3. Other registers = arguments
4. `int …`
5. BIOS returns; next instruction continues

---

## Lesson 01 — `boot_sect_simple.asm`

```nasm
; A simple boot sector program that loops forever
loop:
    jmp loop

times 510-($-$$) db 0
dw 0xaa55
```

| Line                    | Meaning                                                                                                              |
| ----------------------- | -------------------------------------------------------------------------------------------------------------------- |
| `; ...`                 | Comment                                                                                                              |
| `loop:`                 | Label (name for this address)                                                                                        |
| `jmp loop`              | Jump to itself forever (infinite loop)                                                                               |
| `times 510-($-$$) db 0` | Pad with zeros so content before magic = 510 bytes. `$` = current addr, `$$` = section start, `db 0` = define byte 0 |
| `dw 0xaa55`             | Define word — BIOS boot signature (stored little-endian as `55 aa` on disk)                                          |

Result: exactly **512-byte** bootable sector. QEMU shows “Booting from Hard Disk…” then hangs — that hang **is** success.

Commands used:

```bash
nasm -f bin boot_sect_simple.asm -o boot_sect_simple.bin
qemu-system-x86_64 -drive format=raw,file=boot_sect_simple.bin
```

---

## Lesson 02 — `boot_sect_hello.asm`

Prints `Hello` using BIOS video interrupt, then hangs.

```nasm
mov ah, 0x0e ; tty mode
mov al, 'H'
int 0x10
mov al, 'e'
int 0x10
mov al, 'l'
int 0x10
int 0x10 ; 'l' is still on al, remember?
mov al, 'o'
int 0x10

jmp $ ; jump to current address = infinite loop

; padding and magic number
times 510 - ($-$$) db 0
dw 0xaa55
```

### Line-by-line

| Line                          | Meaning                                                                                                      |
| ----------------------------- | ------------------------------------------------------------------------------------------------------------ |
| `mov ah, 0x0e`                | Put function code **TTY print** into `ah`. BIOS `int 0x10` will use this. Set once; stays until overwritten. |
| `mov al, 'H'`                 | Put ASCII `'H'` into `al` (the character to print).                                                          |
| `int 0x10`                    | Call BIOS video services → prints whatever is in `al` (because `ah=0x0e`).                                   |
| `mov al, 'e'` then `int 0x10` | Same for `'e'`. `ah` is still `0x0e`, so no need to set it again.                                            |
| `mov al, 'l'` then `int 0x10` | Print first `'l'`.                                                                                           |
| `int 0x10` alone              | Print `'l'` **again** — `al` still holds `'l'`; registers keep their values until changed.                   |
| `mov al, 'o'` then `int 0x10` | Print `'o'`. Screen now shows `Hello`.                                                                       |
| `jmp $`                       | Jump to current address = infinite loop (same idea as `jmp loop`).                                           |
| `times 510-($-$$) db 0`       | Zero-pad to 510 bytes before magic.                                                                          |
| `dw 0xaa55`                   | Boot signature.                                                                                              |

### Key ideas

- **`mov`** = copy a value into a register.
- **`ah`** = which video function; **`al`** = the character.
- **`int 0x10`** = ask BIOS to do it (print in this case).
- Registers **persist** — that is why the second `'l'` needs no new `mov al, 'l'`.
- Still a valid **512-byte** boot sector (padding + `0xaa55`).

### Commands

```bash
nasm -f bin boot_sect_hello.asm -o boot_sect_hello.bin
qemu-system-x86_64 -drive format=raw,file=boot_sect_hello.bin
# optional: inspect bytes
xxd boot_sect_hello.bin
```

Expected: QEMU shows **`Hello`**, then hangs in the infinite loop.

---

## Memory offsets & pointers (lesson 03 concepts)

### Pointers

A **pointer** is a value that holds a **memory address**, not the data itself.

Analogy:

- Address `0x7C2D` = house number
- Byte stored there (`'X'`) = who lives inside

In assembly:

- `the_secret` (bare label) → the **address** (pointer value)
- `[the_secret]` → the **byte at that address** (dereference / “follow the pointer”)

```nasm
mov al, the_secret    ; al = address number (wrong for printing a char)
mov al, [the_secret]  ; al = contents at that address (the 'X')
```

Square brackets `[]` mean: **go to this address and read/write what’s there**.

### Memory offsets

An **offset** is “how far from a starting point.”

Your `.bin` is assembled as if it starts at address **0**:

- first instruction at offset `0`
- `'X'` might be at offset `0x2D` inside the file

But BIOS **loads** the boot sector into RAM at **`0x7C00`**, so real addresses are:

```
real address = file offset + 0x7C00
```

Example: if `'X'` is at offset `0x2D` in the binary → lives at `0x7C00 + 0x2D = 0x7C2D` in memory.

### Why this bites you

Without telling NASM about `0x7C00`:

- Label `the_secret` might assemble as `0x2D` (offset in the file)
- `[the_secret]` looks at address `0x2D` in RAM — **wrong place** (garbage)
- Correct: look at `[the_secret + 0x7C00]` or `[0x7C2D]`

### Tutorial’s four attempts (print `'X'`)

| #   | Idea                                            | Result                                             |
| --- | ----------------------------------------------- | -------------------------------------------------- |
| 1   | `mov al, the_secret`                            | Prints the **address number**, not `'X'`           |
| 2   | `mov al, [the_secret]`                          | Right idea (dereference), but wrong base → garbage |
| 3   | `bx = the_secret + 0x7C00`, then `mov al, [bx]` | Works — offset fixed                               |
| 4   | `mov al, [0x7C2D]`                              | Works, but brittle (must recount if code changes)  |

### The fix: `[org 0x7c00]`

Tells NASM: “pretend this code starts at `0x7C00`.”  
Then labels already include the BIOS load address, so `[the_secret]` works.

```nasm
[org 0x7c00]
; ...
mov al, [the_secret]  ; now correct
```

### Tiny memory picture

```
RAM:
0x0000  ...
0x7C00  ← boot sector starts here (BIOS put it here)
0x7C2D  ← e.g. where 'X' lives (0x7C00 + offset of X)
0x7E00  ← end of 512-byte boot sector
...
```

---

## Lesson 03 — `boot_sect_memory.asm` (no `org`)

Goal: try 4 ways to print the byte `'X'` stored at label `the_secret`.  
Each attempt first prints its number (`1`–`4`) so you can see which strategies worked.

Shared setup: `mov ah, 0x0e` (TTY print), data `the_secret: db "X"`, then pad + `0xaa55`.

| Attempt | Code idea                                       | Works?  | Why                                                                           |
| ------- | ----------------------------------------------- | ------- | ----------------------------------------------------------------------------- |
| 1       | `mov al, the_secret` then print                 | No      | Puts the **address** in `al`, not the `'X'`                                   |
| 2       | `mov al, [the_secret]`                          | No      | Right idea (dereference), but label is file-offset (~`0x2D`), not RAM address |
| 3       | `bx = the_secret + 0x7c00`, then `mov al, [bx]` | **Yes** | Adds BIOS load base, then dereferences                                        |
| 4       | `mov al, [0x7c2d]`                              | **Yes** | Hardcoded real address; brittle if code size changes                          |

Note on attempt 3: uses `bx` because you can’t do `mov al, [ax]` (same register as source and dest).

Expected screen (roughly): `1<garbage>2<garbage>3X4X`

```bash
nasm -f bin boot_sect_memory.asm -o boot_sect_memory.bin
qemu-system-x86_64 -drive format=raw,file=boot_sect_memory.bin
xxd boot_sect_memory.bin | head   # find where 'X' (0x58) sits; often at 0x2d
```

---

## Lesson 03 — `boot_sect_memory_org.asm` (with `[org 0x7c00]`)

Same four attempts, but first line is:

```nasm
[org 0x7c00]
```

So every label is already computed as if the code lives at `0x7C00`.

| Attempt | Works?  | Why                                                                                      |
| ------- | ------- | ---------------------------------------------------------------------------------------- |
| 1       | No      | Still using the pointer value itself, not `[...]`                                        |
| 2       | **Yes** | `[the_secret]` now points at the real RAM location — **canonical solution**              |
| 3       | No      | Adds `0x7C00` **twice** (once via `org`, once manually) → wrong address                  |
| 4       | **Yes** | Absolute `[0x7c2d]` ignores labels/`org`; still works if `'X'` is still at offset `0x2D` |

Expected screen (roughly): `1<garbage>2X3<garbage>4X`

```bash
nasm -f bin boot_sect_memory_org.asm -o boot_sect_memory_org.bin
qemu-system-x86_64 -drive format=raw,file=boot_sect_memory_org.bin
```

**Takeaway:** put `[org 0x7c00]` at the top and use `[label]` for data. Don’t also add `0x7C00` by hand.

---

## Stack (lesson 04 concepts)

A **stack** is temporary memory that works **LIFO** — Last In, First Out.  
Push puts something on top; pop takes from the top. Like a stack of plates.

### Key registers

| Register | Role                                               |
| -------- | -------------------------------------------------- |
| `bp`     | Base pointer — “bottom” / base of this stack frame |
| `sp`     | Stack pointer — current **top** of the stack       |

On x86, the stack **grows downwards** (toward lower addresses):

- Empty: `sp == bp`
- After a push: `sp` decreases
- After a pop: `sp` increases

### Setup in the tutorial

```nasm
mov bp, 0x8000   ; base far above boot sector at 0x7C00 (avoid overwrite)
mov sp, bp       ; empty stack: top == base
```

Boot sector is at `0x7C00`–`0x7DFF`. Stack at `0x8000` growing down stays clear of that.

### Push / pop

```nasm
push 'A'   ; store word on stack; sp -= 2
push 'B'
push 'C'   ; top is now 'C'

pop bx     ; take top into bx; sp += 2  → gets 'C' first
```

Important details:

- `push`/`pop` move **words** (2 bytes), even if you push a character.
- So after `push 'A'`, the char is typically in the **low** byte → use `bl` after `pop bx`.
- Order out is reverse of order in: push A,B,C → pop C,B,A.

### Picture after `push 'A'`, `'B'`, `'C'`

```
Address   Contents
0x8000    (base — empty marker; don't treat as top)
0x7FFE    'A'   ← first pushed (lower on stack)
0x7FFC    'B'
0x7FFA    'C'   ← top; sp points here
```

`sp` currently ≈ `0x7FFA`. Reading `[0x7FFE]` can still see `'A'` in memory, but the **proper** API is only `push`/`pop` at the top.

### Why stacks matter (later)

- Save registers before a call / restore after
- Pass arguments / return addresses (when you use `call`/`ret`)
- Nested function-like routines in the bootloader/kernel

### Lesson code sketch (`boot_sect_stack.asm`)

1. Set `bp`/`sp` to `0x8000`
2. Push `'A'`, `'B'`, `'C'`
3. Peek at `[0x7ffe]` (shows growth downward)
4. Pop and print → should print **`CBA`**
5. Hang + boot signature

---

## Lesson 04 — `boot_sect_stack.asm`

Demonstrates stack setup, downward growth, and LIFO pop order.

```nasm
mov ah, 0x0e
mov bp, 0x8000
mov sp, bp
push 'A'
push 'B'
push 'C'
; peek + pops + hang + padding...
```

### Walkthrough

| Step  | Code                                    | What happens                                                                    |
| ----- | --------------------------------------- | ------------------------------------------------------------------------------- |
| Setup | `mov ah, 0x0e`                          | BIOS TTY print mode                                                             |
| Setup | `mov bp, 0x8000` / `mov sp, bp`         | Empty stack at `0x8000`, safely above boot sector (`0x7C00`)                    |
| Push  | `push 'A'/'B'/'C'`                      | Each push stores a **word** and does `sp -= 2`. Top is `'C'`                    |
| Peek  | `mov al, [0x7ffe]` then `int 0x10`      | `0x8000 - 2` — where first push landed → prints **`A`** (shows growth downward) |
| Peek  | `mov al, [0x8000]` then `int 0x10`      | Base address — not the stack top; typically garbage / blank                     |
| Pop   | `pop bx` / `mov al, bl` / `int 0x10` ×3 | LIFO: prints **`C`**, then **`B`**, then **`A`**                                |
| After | `mov al, [0x8000]` again                | Stack emptied via pops; leftover memory is junk                                 |
| End   | `jmp $` + pad + `0xaa55`                | Hang; valid boot sector                                                         |

### Why `pop bx` then `bl`?

`push`/`pop` always move **16-bit words**. A char like `'C'` sits in the low byte → after `pop bx`, print with `bl`.

### Expected output (approx.)

`A` (from peek) + junk + **`CBA`** + maybe more junk → the clear part is **`CBA`** from the pops.

### Commands

```bash
nasm -f bin boot_sect_stack.asm -o boot_sect_stack.bin
qemu-system-x86_64 -drive format=raw,file=boot_sect_stack.bin
```

---

## Strings, control structures, function calling (lesson 05 concepts)

### Strings

In assembly, a string is just bytes ending with a **null byte** (`0`), like C:

```nasm
mystring:
    db 'Hello, World', 0
```

- Quoted text → ASCII bytes (`'H'`, `'e'`, …)
- Trailing `0` → `0x00` terminator so a loop knows when to stop

Convention in this tutorial: pass the string’s **address** in **`bx`**, then loop:

```
while ([bx] != 0) { print [bx]; bx++ }
```

Newline is two bytes: `0x0A` (line feed) + `0x0D` (carriage return).

---

### Control structures

You don’t get `if` / `while` keywords. You build them with **`cmp`** + **conditional jumps**.

Common jumps:

| Instruction              | Meaning                 |
| ------------------------ | ----------------------- |
| `jmp label`              | Always jump             |
| `je` / `jz`              | Jump if equal / zero    |
| `jne` / `jnz`            | Jump if not equal       |
| `jl`, `jg`, `jle`, `jge` | Less / greater (signed) |

Example (if / else shape):

```nasm
cmp ax, 4
je ax_is_four
jmp else

ax_is_four:
    ; ...
    jmp endif
else:
    ; ...
endif:
```

Loop shape (print string):

```nasm
start:
    mov al, [bx]
    cmp al, 0
    je done          ; if null → exit loop
    ; print al
    add bx, 1
    jmp start        ; else keep looping
done:
```

`jmp $` (infinite loop) is also a control structure — you’ve been using it to hang.

---

### Function calling

A “function” is just a **label** you jump to. Bad approach: hardcode `jmp print` / `jmp endprint` — only one caller works.

**Correct approach:**

| Instruction  | Role                                                              |
| ------------ | ----------------------------------------------------------------- |
| `call print` | CPU **pushes return address** on the stack, then jumps to `print` |
| `ret`        | **Pops** that address and jumps back — works for any caller       |
| `pusha`      | Save all general registers on the stack (caller’s state)          |
| `popa`       | Restore them after the function (no side effects)                 |

Calling convention used in lesson 05:

```nasm
mov bx, mystring   ; argument: pointer to string
call print         ; function uses bx, returns with ret
```

Typical function skeleton:

```nasm
print:
    pusha          ; save regs
    ; ... use bx, ax, etc. ...
    popa           ; restore regs
    ret            ; return to caller
```

**`%include "file.asm"`** — paste another asm file in (reuse `print`, `print_hex`, etc.).

Also coming: `print_hex` — argument in **`dx`**, converts a word to hex ASCII and calls `print`.

---

## Lesson 05 — functions & strings (3 files)

Assemble **only the main file** — it `%include`s the helpers.

### `boot_sect_main.asm` (entry point)

1. `[org 0x7c00]` — correct memory addressing
2. `mov bx, HELLO` / `call print` — print first string
3. `call print_nl` — newline
4. Same for `GOODBYE`
5. `mov dx, 0x12fe` / `call print_hex` — print hex word
6. `jmp $` — hang
7. `%include` print helpers **below** the hang (so CPU never falls into them accidentally as “main”)
8. String data + padding + `0xaa55`

Expected screen:

```
Hello, World
Goodbye
0x12FE
```

(hex letter case may vary; tutorial converts A–F)

### `boot_sect_print.asm`

**`print`** — arg: `bx` = address of null-terminated string

- `pusha` → loop: load `[bx]`, if 0 done, else `int 0x10` TTY, `bx++` → `popa` / `ret`

**`print_nl`** — prints `0x0A` then `0x0D` (LF + CR)

### `boot_sect_print_hex.asm`

**`print_hex`** — arg: `dx` = 16-bit value (e.g. `0x12fe`)

- Loop 4 times (`cx` = 0..3):
  1. Mask low nibble of `dx` (`and ax, 0x000f`)
  2. Convert to ASCII (`+0x30`; if >`'9'` add 7 for `A`–`F`)
  3. Write into `HEX_OUT` from the right (`'0x0000'`)
  4. `ror dx, 4` to bring next nibble
- Then `mov bx, HEX_OUT` / `call print`

### Commands

```bash
nasm -f bin boot_sect_main.asm -o boot_sect_main.bin
qemu-system-x86_64 -drive format=raw,file=boot_sect_main.bin
```

All three `.asm` files must be in the **same directory** (for `%include`).

---

## Segmentation (lesson 06 concepts)

In **16-bit real mode**, a full memory address is not just one number. It is:

```
physical address = (segment << 4) + offset
                 = segment * 16 + offset
```

Example: if `ds = 0x7C0` and you use offset `0x20`:

```
0x7C0 << 4 = 0x7C00
0x7C00 + 0x20 = 0x7C20
```

So `ds=0x7C0` is another way to express “base of the boot sector at `0x7C00`” — related to `[org 0x7c00]`, but done with hardware segment registers instead of only assembler labels.

### Segment registers

| Register | Typical use                                               |
| -------- | --------------------------------------------------------- |
| `cs`     | Code segment (where instructions are fetched)             |
| `ds`     | Data segment (default for `[...]` memory reads/writes)    |
| `ss`     | Stack segment (used with `sp`/`bp`)                       |
| `es`     | Extra segment (you choose; often for string/disk buffers) |

They are used **implicitly**. Once you set `ds`, almost every plain `[label]` or `[addr]` is offset by `ds`.

Explicit override example: `[es:the_secret]` uses `es` instead of `ds`.

### Important restrictions

You **cannot** do `mov ds, 0x7c0` directly.  
Move through a general register first:

```nasm
mov bx, 0x7c0
mov ds, bx
```

### How this ties to lesson 03

- Without `org` and with `ds=0`: `[the_secret]` looks near address `0` → wrong.
- With `[org 0x7c00]`: assembler bakes `0x7C00` into label offsets (assumes `ds=0`).
- With **segmentation**: set `ds=0x7C0`, leave labels as small offsets → physical = `0x7C00 + offset` → works.

### Lesson sketch (`boot_sect_segmentation.asm`)

1. `mov al, [the_secret]` — fails (wrong segment/base)
2. Set `ds = 0x7C0`, try again — **works** (prints `X`)
3. `[es:the_secret]` while `es` is still 0 — fails
4. Set `es = 0x7C0`, `[es:the_secret]` — **works**

You’ll typically see something like: garbage, `X`, garbage, `X`.

---

## Lesson 06 — `boot_sect_segmentation.asm`

No `[org 0x7c00]`. Shows fixing addresses with **segment registers** instead.

```nasm
mov ah, 0x0e

mov al, [the_secret]      ; attempt 1 — fails (ds still 0)
int 0x10

mov bx, 0x7c0
mov ds, bx                ; ds<<4 = 0x7C00
mov al, [the_secret]      ; attempt 2 — works
int 0x10

mov al, [es:the_secret]   ; attempt 3 — fails (es still 0)
int 0x10

mov bx, 0x7c0
mov es, bx
mov al, [es:the_secret]   ; attempt 4 — works
int 0x10

jmp $
the_secret: db "X"
times 510-($-$$) db 0
dw 0xaa55
```

### Walkthrough

| #   | Code                                 | Result  | Why                                                        |
| --- | ------------------------------------ | ------- | ---------------------------------------------------------- |
| 1   | `mov al, [the_secret]`               | Garbage | `ds` is 0 → looks near address 0, not where BIOS loaded us |
| 2   | `ds = 0x7C0`, then `[the_secret]`    | **`X`** | Physical = `0x7C00 + offset` of `the_secret`               |
| 3   | `[es:the_secret]`                    | Garbage | Explicit `es`, but `es` still 0                            |
| 4   | `es = 0x7C0`, then `[es:the_secret]` | **`X`** | Same math via `es` override                                |

Notes:

- After setting `ds`, **all** plain `[...]` uses `ds` until you change it.
- `[es:...]` forces the extra segment.
- Still no immediate `mov` into `ds`/`es` — go through `bx`.
- Contrast lesson 03’s `[org 0x7c00]`: that fixes labels in the assembler; this fixes the CPU’s segment base.

Expected screen (approx.): `<junk>X<junk>X`

### Commands

```bash
nasm -f bin boot_sect_segmentation.asm -o boot_sect_segmentation.bin
qemu-system-x86_64 -drive format=raw,file=boot_sect_segmentation.bin
```

---

## Hard disk, CHS & carry bit (lesson 07 concepts)

Why: the OS won’t fit in 512 bytes. The boot sector must **read more sectors from disk** (later: the kernel) via BIOS **`int 0x13`**.

### Hard disk

Persistent storage. BIOS can treat it (or a floppy image in QEMU) as a drive:

| `dl`   | Drive           |
| ------ | --------------- |
| `0x00` | Floppy A        |
| `0x80` | First hard disk |

BIOS sets **`dl`** to the boot drive before jumping to your bootloader — save it and reuse it for reads.

In QEMU, if disk reads fail oddly, try:

```bash
qemu-system-x86_64 -fda FILE.bin          # dl ≈ 0x00
# or
qemu-system-x86_64 FILE.bin -boot c       # dl ≈ 0x80
```

### Cylinder, Head, Sector (CHS)

Old disk addressing (what `int 0x13` AH=`0x02` uses). Think of a spinning platter:

| Term         | Meaning (mental model)                                                           |
| ------------ | -------------------------------------------------------------------------------- |
| **Cylinder** | Same track radius across platters — like a ring stack (`ch`, partly `cl`)        |
| **Head**     | Which side / platter surface (`dh`)                                              |
| **Sector**   | Slice of a track; usually **512 bytes**. Numbering starts at **1**, not 0 (`cl`) |

Your boot sector is:

```
cylinder 0, head 0, sector 1
```

Bytes **after** the first 512 in the image = **sector 2** (same cyl/head) — that’s where lesson 07 puts sample data to read back.

### Reading with BIOS (`int 0x13`, AH = `0x02`)

| Register | Meaning                           |
| -------- | --------------------------------- |
| `ah`     | `0x02` = read sectors             |
| `al`     | how many sectors to read          |
| `ch`     | cylinder                          |
| `cl`     | sector (1-based)                  |
| `dh`     | head                              |
| `dl`     | drive                             |
| `es:bx`  | buffer in memory where data lands |

### Carry bit (carry flag)

A **CPU flag** (not a normal register you `mov` into). Set when an operation overflows, or when BIOS signals **error**.

```nasm
mov ax, 0xFFFF
add ax, 1        ; ax = 0, carry flag = 1
```

After `int 0x13`:

- **Carry clear** → success
- **Carry set** → error → use **`jc disk_error`** (jump if carry)

Also check: BIOS sets **`al`** = sectors actually read — compare to what you asked for (`cmp` / `jne`).

### Big picture for lesson 07

```
boot sector (sector 1)  →  disk_load  →  read sector 2+ into RAM  →  print/use that data
```

### Lesson 07 files

**Note:** `boot_sect_main.asm` is now the **disk lesson** main (overwrote the lesson-05 hello/goodbye main). Print helpers stay as includes. `%include` paths must be **local** (same folder), not the tutorial’s `../05-...` paths.

---

## Lesson 07 — `boot_sect_main.asm` + `boot_sect_disk.asm`

### `boot_sect_main.asm` (driver)

1. `[org 0x7c00]`, stack at `0x8000`
2. `bx = 0x9000`, `dh = 2` → ask `disk_load` for **2 sectors** into `0x9000` (BIOS `dl` = boot drive)
3. Print word at `[0x9000]` → expect **`0xDADA`** (from sector 2)
4. Print word at `[0x9000 + 512]` → expect **`0xFACE`** (from sector 3)
5. Hang; include print + disk helpers
6. Pad to 512 + `0xaa55`
7. **After** the boot signature (past 512 bytes):
   - `times 256 dw 0xdada` → sector 2 (512 bytes)
   - `times 256 dw 0xface` → sector 3 (512 bytes)

So the `.bin` is **1536 bytes** = 3 sectors. BIOS only loads sector 1; your code reads 2 and 3.

### `boot_sect_disk.asm` — `disk_load`

**In:** `dh` = sector count, `dl` = drive, `es:bx` = buffer (here `es=0`, `bx=0x9000`)

1. `pusha` / `push dx` (save count — registers get clobbered)
2. Set up `int 0x13` AH=`0x02`: read from **sector 2**, cyl 0, head 0
3. `jc disk_error` if carry set
4. `cmp al, dh` — sectors read must match request → else `sectors_error`
5. On error: print message (+ hex error code for disk_error), then hang

### Commands

```bash
nasm -f bin boot_sect_main.asm -o boot_sect_main.bin
# Prefer floppy boot so dl matches tutorial expectations:
qemu-system-x86_64 -fda boot_sect_main.bin
# If that fails, try:
qemu-system-x86_64 -drive format=raw,file=boot_sect_main.bin -boot c
```

Expected: prints **`0xDADA`** then **`0xFACE`** (possibly with `0x` prefix from `print_hex`).

---

## 32-bit protected mode, VGA, video memory (lesson 08 concepts)

### 32-bit protected mode

So far you’ve been in **16-bit real mode**: BIOS interrupts work (`int 0x10`, `int 0x13`), segments are `segment<<4+offset`.

**Protected mode (32-bit)** unlocks:

- 32-bit registers (`eax`, `ebx`, …) and flatter addressing
- Memory protection, later paging / virtual memory

Tradeoffs (for now):

- **No BIOS interrupts** — can’t use `int 0x10` to print
- Need a **GDT** (Global Descriptor Table) to enter PM — lesson 09+
- Lesson 08 only writes the **print routine**; you can’t call it from the bootloader until you enter PM

NASM switch: `[bits 32]` means “assemble the following as 32-bit instructions.”

### VGA

**VGA** = the PC’s classic display hardware. In **text mode** (usually 80 columns × 25 rows) the screen is a grid of characters, not raw pixels — easier for early OS output.

### Video memory

Instead of asking BIOS to draw, you **write bytes into a fixed RAM region** that the VGA hardware displays.

- Text-mode buffer starts at **`0xb8000`**
- Each on-screen cell = **2 bytes**:
  1. ASCII character
  2. Attribute (colors) — e.g. `0x0f` = white on black

Address of character at `(row, col)`:

```
0xb8000 + 2 * (row * 80 + col)
```

Example: top-left `(0,0)` → `0xb8000`  
Next cell → `0xb8002` (skip 2 bytes)

```
Memory:  [ 'H' | 0x0f | 'i' | 0x0f | ... ]
Screen:    H (white)     i (white)
```

### Lesson 08 routine sketch (`print_string_pm`)

```nasm
[bits 32]
VIDEO_MEMORY equ 0xb8000
WHITE_ON_BLACK equ 0x0f

; ebx = pointer to null-terminated string
print_string_pm:
    ; edx = 0xb8000
    ; loop: al=[ebx], ah=color; if al==0 done
    ;       mov [edx], ax; ebx++; edx += 2
```

- Arg in **`ebx`** (32-bit cousin of `bx`)
- Writes starting at top-left; no cursor tracking yet
- `equ` = assemble-time constant (like `#define`)

You **cannot run this alone** yet — next lessons: GDT + switch to protected mode, then call it.

---

## Lesson 08 — `32bit-print.asm`

Protected-mode string print by writing VGA text memory. **Helper only** — no boot sector wrapper; do not expect a useful standalone QEMU run until lesson 09–10 enter PM and `call print_string_pm`.

```nasm
[bits 32]
VIDEO_MEMORY equ 0xb8000
WHITE_ON_BLACK equ 0x0f

print_string_pm:
    pusha
    mov edx, VIDEO_MEMORY
print_string_pm_loop:
    mov al, [ebx]
    mov ah, WHITE_ON_BLACK
    cmp al, 0
    je print_string_pm_done
    mov [edx], ax
    add ebx, 1
    add edx, 2
    jmp print_string_pm_loop
print_string_pm_done:
    popa
    ret
```

### Walkthrough

| Line / part               | Meaning                                                |
| ------------------------- | ------------------------------------------------------ |
| `[bits 32]`               | Assemble as 32-bit protected-mode code                 |
| `equ`                     | Named constants (`VIDEO_MEMORY`, color)                |
| `print_string_pm`         | Entry; caller passes string address in **`ebx`**       |
| `pusha` / `popa`          | Save/restore registers                                 |
| `edx = 0xb8000`           | Cursor into VGA buffer (starts top-left)               |
| `al = [ebx]`, `ah = 0x0f` | Char + white-on-black attribute in `ax`                |
| `cmp al, 0` / `je done`   | Null terminator ends the loop                          |
| `mov [edx], ax`           | Write both bytes into video memory → appears on screen |
| `ebx++`, `edx += 2`       | Next string char; next VGA cell (2 bytes each)         |
| `ret`                     | Return to caller                                       |

Always prints from the **top-left**; no newline/cursor logic yet.

### Commands

No standalone boot image for this file. Later (after GDT / PM switch) it will be `%include`d and called like:

```nasm
mov ebx, MSG
call print_string_pm
```

---

## GDT (lesson 09 concepts)

**GDT** = **Global Descriptor Table** — a table the CPU needs before it can run in **32-bit protected mode**.

### Why it exists

In real mode (lesson 06), segments were simple: `physical = segment<<4 + offset`.

In protected mode, a “segment register” value is no longer a raw paragraph. It becomes an **index into the GDT**. That GDT entry (a **segment descriptor**) says:

- **base** address (32-bit) — where the segment starts in memory
- **limit** / size (20-bit field in the descriptor)
- **flags** — code vs data, readable, privilege, 32-bit vs 16-bit, etc.

So: selector → look up descriptor in GDT → base + offset → real address.

### Minimal boot GDT (what the tutorial builds)

Three entries (each **8 bytes**):

| Entry | Purpose                                                                                  |
| ----- | ---------------------------------------------------------------------------------------- |
| 0     | **Null** descriptor — must be all zeros (safety / catch bugs)                            |
| 1     | **Code** segment — executable, base `0`, limit covers “all” memory for now               |
| 2     | **Data** segment — readable/writable, same base/limit (overlap = no real protection yet) |

Overlapping code+data with base 0 is fine to get PM working; real isolation comes later (and with paging).

### GDT descriptor (meta structure)

The CPU doesn’t take “address of GDT” alone. You load a small structure with **`lgdt`**:

```
gdt_descriptor:
  dw size_of_gdt - 1    ; 16-bit size (limit = size - 1)
  dd address_of_gdt     ; 32-bit linear address of gdt_start
```

```nasm
lgdt [gdt_descriptor]
```

### Selectors you’ll use later

Offsets into the GDT (not raw bases):

```nasm
CODE_SEG equ gdt_code - gdt_start   ; typically 0x08 (2nd entry)
DATA_SEG equ gdt_data - gdt_start   ; typically 0x10 (3rd entry)
```

After entering PM you’ll do things like `jmp CODE_SEG:init_pm` and set `ds`/`ss`/… to `DATA_SEG`.

### Flag bits (high level — don’t memorize every bit yet)

In the tutorial’s code you’ll see binary like `10011010b` / `11001111b`:

- present, privilege ring 0
- code vs data
- 32-bit segment (`DB` bit)
- granularity (limit in 4K pages so `0xfffff` ≈ 4GB)

Details: os-dev.pdf ~p.34–36 or OSDev/Wikipedia “Global Descriptor Table”.

### Lesson sketch (`32bit-gdt.asm`)

Data only — again **not runnable alone**:

1. `gdt_start` → null qword
2. `gdt_code` / `gdt_data` descriptors
3. `gdt_end`
4. `gdt_descriptor` for `lgdt`
5. `CODE_SEG` / `DATA_SEG` constants

**Next (lesson 10):** use `lgdt`, set CR0’s PE bit, far jump into 32-bit code, then `call print_string_pm`.

---

## Lesson 09 — `32bit-gdt.asm`

Defines the GDT + descriptor + selector constants. **No executable entry point** — `%include` later and `lgdt [gdt_descriptor]`.

### Structure

```
gdt_start
  ├─ null (8 bytes of 0)
  ├─ gdt_code (8 bytes)
  └─ gdt_data (8 bytes)
gdt_end

gdt_descriptor: { size-1, address of gdt_start }
CODE_SEG = offset of gdt_code   (= 0x08)
DATA_SEG = offset of gdt_data   (= 0x10)
```

### Null entry

```nasm
dd 0x0
dd 0x0
```

First entry must be zero.

### `gdt_code` (flat 4GB-ish code segment, base 0)

| Field                          | Value                        | Meaning                                                           |
| ------------------------------ | ---------------------------- | ----------------------------------------------------------------- |
| `dw 0xffff`                    | limit 0–15                   |                                                                   |
| `dw 0x0` / `db 0x0` / `db 0x0` | base split across descriptor | base = 0                                                          |
| `db 10011010b`                 | access byte                  | present, ring 0, code, executable, readable                       |
| `db 11001111b`                 | flags + limit 16–19          | 32-bit, 4K granularity, limit high nibble `0xF` → limit `0xFFFFF` |

Access `10011010b` roughly: `1 00 1 1 0 1 0` → P=1, DPL=00, S=1, type=code/exec/read.

### `gdt_data` (same base/limit, data flags)

Same layout; access byte **`10010010b`** → data, writable (not executable).

### `gdt_descriptor`

```nasm
dw gdt_end - gdt_start - 1   ; limit (size - 1)
dd gdt_start                 ; linear address of table
```

Loaded later with `lgdt [gdt_descriptor]`.

### Selectors

```nasm
CODE_SEG equ gdt_code - gdt_start  ; 8  (skip null)
DATA_SEG equ gdt_data - gdt_start  ; 16
```

Used as: `jmp CODE_SEG:label`, `mov ds, DATA_SEG`, etc.

### Commands

No QEMU run for this file alone. Assembled only when included by the PM-switch boot sector (lesson 10).

---

## Interrupts & pipelining (lesson 10 concepts — entering PM)

Lesson 10 **switches** from 16-bit real mode to 32-bit protected mode, then calls your VGA print. Two ideas matter for _why_ the switch code looks the way it does.

### Interrupts (here: turn them **off**)

You’ve used **software** interrupts before (`int 0x10`, `int 0x13`) — deliberate BIOS calls.

The CPU can also take **hardware** interrupts anytime (timer, keyboard, …). On an interrupt it jumps to a handler using the current mode’s interrupt tables.

While switching modes you briefly have:

- GDT loaded / CR0 PE bit flipping
- Segment registers still “wrong” for PM
- No proper protected-mode IDT yet

If an interrupt fires mid-switch → chaos. So step 1 of the switch is:

```nasm
cli    ; clear interrupt flag — disable maskable interrupts
```

(`sti` would turn them back on later, when you’re ready.)

### Pipelining

Modern CPUs **prefetch / pipeline** instructions: they fetch and partly decode the _next_ instructions before the current one finishes.

When you set the PE bit in **`cr0`**, the CPU enters protected mode — but instructions **already in the pipeline** may still have been fetched as **16-bit real-mode** code. That’s unsafe.

Fix: a **far jump** to a new code segment:

```nasm
jmp CODE_SEG:init_pm
```

Effects:

1. Loads **`cs`** with `CODE_SEG` (PM code selector from the GDT)
2. Jumps to `init_pm`
3. **Flushes the pipeline** — discard prefetched real-mode bytes; refetch as 32-bit

That’s why you don’t just “fall through” after setting `cr0`.

### Full switch recipe (lesson 10)

1. `cli` — disable interrupts
2. `lgdt [gdt_descriptor]` — load GDT
3. Set bit 0 of `cr0` (PE) — enter protected mode
4. `jmp CODE_SEG:init_pm` — far jump / flush pipeline
5. Load `ds,ss,es,fs,gs` with `DATA_SEG`
6. Set a 32-bit stack (`esp`)
7. `call BEGIN_PM` — your first real PM code (e.g. `print_string_pm`)

---

## Lesson 10 — `32bit-main.asm` + `32bit-switch.asm`

First bootable demo that **enters 32-bit protected mode** and prints with VGA.

**Include paths:** use same-folder files (`boot_sect_print.asm`, `32bit-gdt.asm`, `32bit-print.asm`, `32bit-switch.asm`) — not tutorial `../05-...` paths.

### `32bit-main.asm` (boot + both modes)

1. `[org 0x7c00]`, stack at `0x9000`
2. Real-mode: `call print` → `"Started in 16-bit real mode"` (BIOS `int 0x10`)
3. `call switch_to_pm` → never returns to the following `jmp $`
4. Includes: 16-bit print, GDT, 32-bit print, switch helper
5. `[bits 32]` / `BEGIN_PM`: `call print_string_pm` → `"Loaded 32-bit protected mode"` at top-left of VGA
6. Hang + boot signature

### `32bit-switch.asm`

| Step | Code                        | Why                                    |
| ---- | --------------------------- | -------------------------------------- |
| 1    | `cli`                       | No interrupts mid-switch               |
| 2    | `lgdt [gdt_descriptor]`     | Load GDT                               |
| 3    | `cr0 \|= 1`                 | Set PE → protected mode                |
| 4    | `jmp CODE_SEG:init_pm`      | Far jump; flush pipeline; load PM `cs` |
| 5    | `ds/ss/es/fs/gs = DATA_SEG` | Valid PM data selectors                |
| 6    | `esp = 0x90000`             | 32-bit stack                           |
| 7    | `call BEGIN_PM`             | Your PM entry (in main)                |

Note `[bits 16]` before `switch_to_pm`, `[bits 32]` at `init_pm`.

### Commands

```bash
nasm -f bin 32bit-main.asm -o 32bit-main.bin
qemu-system-x86_64 -drive format=raw,file=32bit-main.bin
```

Expected:

- BIOS TTY line: `Started in 16-bit real mode`
- Top-left VGA: `Loaded 32-bit protected mode` (may overwrite / sit on top of earlier text)

---

## Cross-compiler (lesson 11 concepts)

### What it is

A **cross-compiler** runs on one system (**host**) but produces code for another (**target**).

|        | This course                                               |
| ------ | --------------------------------------------------------- |
| Host   | Your Mac (darwin / Homebrew)                              |
| Target | Bare x86 PC / QEMU — **no OS**, freestanding (`i386-elf`) |

Tools are prefixed so they don’t clash with Apple’s compiler:

```
i386-elf-gcc    # C compiler for bare-metal i386
i386-elf-ld     # linker
i386-elf-objdump
…
```

### Why you need one

Your normal Mac compiler (`clang` / system `gcc`) assumes:

- macOS ABI / Mach-O binaries
- libc, system headers, runtime startup

Your kernel has **none of that**. A cross-compiler builds **freestanding** code: no host OS libs, ELF/`i386-elf` object format the tutorial links into a flat binary.

OSDev: [Why do I need a Cross Compiler?](https://wiki.osdev.org/Why_do_I_need_a_Cross_Compiler%3F)

### What the tutorial builds

1. **binutils** for `i386-elf` (`as`, `ld`, `objcopy`, …)
2. **GCC** for `i386-elf` (C only, `--without-headers`)  
   Installed under something like `/usr/local/i386elfgcc`, then:

```bash
export PREFIX="/usr/local/i386elfgcc"
export TARGET=i386-elf
export PATH="$PREFIX/bin:$PATH"
```

Deps (Mac): `brew install gmp mpfr libmpc gcc` — need real GCC to _build_ the cross GCC (not only Clang).

### This Mac (checked Dec 8, 2026)

**Installed (lesson 11 deps — ready to build OR use brew cross packages):**

| Package                   | Version / path                                                |
| ------------------------- | ------------------------------------------------------------- |
| Homebrew `gcc`            | **16.2.0** → `/opt/homebrew/bin/gcc-16` (real GCC, not Clang) |
| `gmp` / `mpfr` / `libmpc` | installed                                                     |
| `/usr/bin/gcc`            | **Apple Clang** — do **not** use this as `CC`                 |

**Source build of binutils-2.42 failed** on this Mac (empty `PREFIX` → install to `/lib`; bundled zlib vs GCC 16/macOS SDK). Abandoned in favor of Homebrew.

### Installed & verified (Homebrew)

```bash
brew install i686-elf-binutils i686-elf-gcc
```

| Tool           | Path                                | Version       |
| -------------- | ----------------------------------- | ------------- |
| `i686-elf-gcc` | `/opt/homebrew/bin/i686-elf-gcc`    | 16.2.0        |
| `i686-elf-ld`  | `/opt/homebrew/bin/i686-elf-ld`     | Binutils 2.47 |
| also           | `i686-elf-as`, `objcopy`, `objdump` | on PATH       |

Smoke test: `i686-elf-gcc -ffreestanding -c` produced **ELF32 i386** object — good.

**Naming:** tutorial says `i386-elf-*`; on this machine use **`i686-elf-*`** (same role for the course).

### Where this fits

```
lesson 10: boot → protected mode (asm)
lesson 11: install i386-elf toolchain   ← you are here
lesson 12: write / compile C kernel pieces
lesson 13: bootloader loads the C kernel
```

No new `.asm` for lesson 11 — it’s environment setup only.

---

## Lesson 12 — Kernel C (compile / link / disassemble)

**Concepts:** C, object code (`.o`), linker, disassemble.  
**Goal:** see that C becomes the same kind of machine code you wrote by hand in asm.  
On this Mac use **`i686-elf-*`** (tutorial says `i386-elf-*`).

### Pipeline

```
.c  --(-ffreestanding -c)-->  .o (ELF object)  --(ld -Ttext --oformat binary)-->  .bin (raw machine code)
```

- **`-ffreestanding`**: no hosted libc assumptions (kernel-style).
- **`-c`**: compile only → object file (still has symbols/relocations).
- **Linker**: assigns addresses; `--oformat binary` strips ELF → plain bytes.

### Files

| File              | Idea                                             |
| ----------------- | ------------------------------------------------ |
| `function.c`      | `return 0xbaba` → `mov eax, 0xbaba; ret`         |
| `localvars.c`     | local on stack (`sub esp` / `[ebp-4]`)           |
| `functioncalls.c` | `push` arg, `call`, callee reads `[ebp+8]`       |
| `pointers.c`      | `"Hello"` lives in **`.rodata`**, not in `.text` |

`functioncalls.c` has a small **prototype** added — GCC 16 errors on implicit declarations (tutorial omitted it).

### Commands (main example)

```bash
# compile
i686-elf-gcc -ffreestanding -c function.c -o function.o

# disassemble object
i686-elf-objdump -d function.o

# link to raw binary at address 0 (ignore "_start" warning)
i686-elf-ld -o function.bin -Ttext 0x0 --oformat binary function.o

# compare: .o has ELF header; .bin is pure code
xxd function.o | head
xxd function.bin

# disassemble flat binary
ndisasm -b 32 function.bin
```

Expected `function.bin` machine code ≈:

```
55 89 e5 b8 ba ba 00 00 5d c3
push ebp / mov ebp,esp / mov eax,0xbaba / pop ebp / ret
```

### Extra examples

```bash
i686-elf-gcc -ffreestanding -c localvars.c -o localvars.o
i686-elf-objdump -d localvars.o

i686-elf-gcc -ffreestanding -c functioncalls.c -o functioncalls.o
i686-elf-objdump -d functioncalls.o

i686-elf-gcc -ffreestanding -c pointers.c -o pointers.o
i686-elf-objdump -d pointers.o
i686-elf-objdump -s pointers.o   # show .rodata
```

### Why `pointers.c` disassembly looks “wrong”

`.text` only has something like “store address into local” — before link the immediate may be **`0`** (relocation).  
ASCII **`Hello`** = `48 65 6c 6c 6f 00` is in **`.rodata`**, visible with `objdump -s`, not inside the instruction stream.

This lesson does **not** run in QEMU — inspect with `objdump` / `xxd` / `ndisasm` only.

---

## Kernel, ELF, Makefile (lesson 13 concepts)

### Kernel

The **kernel** is the core OS program that runs after the bootloader hands off control.

So far: boot sector did everything (print, disk, enter PM).  
From lesson 13: bootloader’s job shrinks to **load the kernel from disk → enter PM → jump to it**. The kernel (mostly C) does the real work — first demo just writes **`X`** to VGA.

Flow:

```
BIOS → bootsect.bin (512 B)
         → reads kernel.bin into RAM at 0x1000
         → switch to 32-bit PM
         → jump to 0x1000
              → kernel_entry.asm calls main()
              → kernel.c runs
```

Disk image is simply:

```
os-image.bin = bootsect.bin + kernel.bin   (cat them together)
```

### ELF format

**ELF** = Executable and Linkable Format — the usual object/executable format on Linux-like toolchains (what `i686-elf-gcc` emits).

| Format             | Role in this course                                                               |
| ------------------ | --------------------------------------------------------------------------------- |
| **ELF `.o`**       | Relocatable object: code + symbols + relocations (from `gcc -c` or `nasm -f elf`) |
| **ELF executable** | Linked ELF with addresses (optional; used later for debug symbols)                |
| **raw `.bin`**     | Flat machine code only (`ld --oformat binary`) — what we actually boot/load       |

Why ELF matters in lesson 13:

- Compile `kernel.c` → `kernel.o` (ELF)
- Assemble `kernel_entry.asm` with **`nasm -f elf`** → `kernel_entry.o` (ELF, not `-f bin`)
- Linker merges them, resolves `extern main` / calls, places code at **`0x1000`**, then can emit **`kernel.bin`**

```bash
nasm kernel_entry.asm -f elf -o kernel_entry.o
i686-elf-gcc -ffreestanding -c kernel.c -o kernel.o
i686-elf-ld -o kernel.bin -Ttext 0x1000 kernel_entry.o kernel.o --oformat binary
```

`-f bin` boot sectors stay raw; **kernel pieces use ELF so the linker can stitch them**.

You already saw ELF magic: `xxd` on a `.o` starts with `7f 45 4c 46` (`.ELF`).

### Makefile

A **Makefile** lists **targets**, **dependencies**, and **recipes** so `make` rebuilds only what’s needed.

```make
# $@ = target name
# $< = first dependency
# $^ = all dependencies

kernel.o: kernel.c
	i686-elf-gcc -ffreestanding -c $< -o $@

kernel.bin: kernel_entry.o kernel.o
	i686-elf-ld -o $@ -Ttext 0x1000 $^ --oformat binary

os-image.bin: bootsect.bin kernel.bin
	cat $^ > $@

run: os-image.bin
	qemu-system-x86_64 -fda $<
```

| Idea           | Meaning                                      |
| -------------- | -------------------------------------------- |
| `target: deps` | Build target from deps                       |
| Recipe lines   | Must start with a **tab**                    |
| `make run`     | Build whatever `run` needs, then launch QEMU |
| `make clean`   | Delete `*.o` / `*.bin`                       |

Lesson 13 adds a Makefile so you stop retyping the whole compile chain.

---

## Lesson 13 — barebones kernel (files added)

### Pieces

| File               | Role                                                                                           |
| ------------------ | ---------------------------------------------------------------------------------------------- |
| `kernel.c`         | `main()` writes `'X'` to `0xb8000`; `dummy_test_entrypoint` so entry ≠ byte 0 of C object      |
| `kernel_entry.asm` | `[bits 32]` + `[extern main]` + `call main` + hang                                             |
| `bootsect.asm`     | Print → `disk_load` kernel to `0x1000` → `switch_to_pm` → `BEGIN_PM` prints then `call 0x1000` |
| `Makefile`         | Build chain + `make run` (uses **`i686-elf-*`**, `nasm -f elf32`, `qemu-system-x86_64`)        |

Includes in `bootsect.asm` are **local** (same folder), not tutorial `../05-...` paths.

### Build graph

```
kernel_entry.asm -f elf32 → kernel_entry.o ─┐
kernel.c -ffreestanding -c → kernel.o ──────┼─ ld -Ttext 0x1000 → kernel.bin
bootsect.asm -f bin → bootsect.bin ─────────┴─ cat → os-image.bin → qemu -fda
```

Kernel linked at **`0x1000`**; bootsect reads **2 sectors** from sector 2 into that address (`dh=2`).

### Commands

```bash
# easiest
make run
# or build only:
make os-image.bin

# manual equivalent
nasm kernel_entry.asm -f elf32 -o kernel_entry.o
i686-elf-gcc -ffreestanding -c kernel.c -o kernel.o
i686-elf-ld -o kernel.bin -Ttext 0x1000 kernel_entry.o kernel.o --oformat binary
nasm bootsect.asm -f bin -o bootsect.bin
cat bootsect.bin kernel.bin > os-image.bin
qemu-system-x86_64 -fda os-image.bin

make clean   # removes lesson-13 build products only
```

Ignore linker warning about missing `_start`.

### Expected on screen

1. `Started in 16-bit Real Mode` (BIOS TTY)
2. `Loading kernel into memory`
3. Top-left: `Landed in 32-bit Protected Mode` (VGA)
4. Top-left overwritten with **`X`** (kernel)

If disk errors: try `qemu-system-x86_64 -drive format=raw,file=os-image.bin -boot a` or ensure floppy boot (`-fda`).

---

## Monolithic vs microkernel, debugger, gdb (lesson 14 concepts)

Lesson 14 is a **checkpoint**: reorganize folders/Makefile, choose a kernel style, and learn to **debug** with QEMU + GDB.

### Monolithic kernel

One big kernel program in privileged mode: drivers, FS, scheduler, syscalls, etc. often live **inside** the same address space.

| Pros                                                   | Cons                                 |
| ------------------------------------------------------ | ------------------------------------ |
| Simpler to start; fast calls (function calls, not IPC) | Bug in one driver can crash whole OS |
| Matches many teaching kernels / classic Linux style    | Harder to isolate components         |

**This tutorial aims for monolithic** — easier for a first OS.

### Microkernel

Kernel stays tiny (IPC, scheduling, basic memory). Drivers/FS often run as **user-space servers** talking via messages.

| Pros                                | Cons                              |
| ----------------------------------- | --------------------------------- |
| Better isolation / crash resilience | More complex design; IPC overhead |
| Cleaner privilege separation        | Harder as a first project         |

Tutorial mentions a possible future “15-b” microkernel lesson — not the main path.

### Debugger

A **debugger** lets you pause a program, inspect registers/memory/variables, set **breakpoints**, and step line-by-line — instead of only guessing from screen output.

For kernels you can’t just run `lldb ./kernel` on macOS like a normal app: the kernel runs **inside QEMU**. So QEMU exposes a debug stub; the debugger attaches **remotely**.

### GDB (GNU Debugger)

**GDB** is the usual debugger for this workflow. Apple’s **LLDB** (and stock macOS tools) are awkward with **ELF** kernel symbols — hence a cross GDB.

On your Mac, prefer Homebrew over building ancient gdb-7.8:

```bash
brew install i386-elf-gdb
```

Typical lesson-14 debug loop:

1. Build **`kernel.elf`** with **`-g`** (symbols), plus the usual `os-image.bin`
2. Start QEMU frozen, listening for GDB:
   ```bash
   qemu-system-x86_64 -s -S -fda os-image.bin
   # -s = gdb stub on :1234
   # -S = don’t start CPU until gdb continues
   ```
3. In another terminal:
   ```bash
   i386-elf-gdb
   (gdb) target remote localhost:1234
   (gdb) symbol-file kernel.elf
   (gdb) break main
   (gdb) continue
   (gdb) next
   (gdb) print video_memory
   (gdb) print *video_memory
   (gdb) info registers
   ```

Tutorial walkthrough idea: break at `main`, step until just before writing `'X'`, inspect VGA memory (often still `'L'` from “Landed…”), then `next` and see `'X'`.

Also useful: `strings kernel.elf` to see symbol/debug strings in the ELF.

---

## Lesson 14 — checkpoint (files in `14-checkpoint/`)

Reorganized project + GDB debugging. Earlier lessons stay at repo root; **work from this folder** going forward for the kernel.

### Layout

```
14-checkpoint/
  Makefile
  boot/           # bootloader + asm helpers
    bootsect.asm
    kernel_entry.asm
    print.asm, print_hex.asm, disk.asm
    gdt.asm, 32bit_print.asm, switch_pm.asm
  kernel/
    kernel.c      # main() writes 'X'
  drivers/        # empty for now (Makefile already wildcards it)
```

### Makefile highlights (Mac-adapted)

| Variable / target  | Meaning                                                 |
| ------------------ | ------------------------------------------------------- |
| `CC=i686-elf-gcc`  | Cross C compiler                                        |
| `GDB=i386-elf-gdb` | Cross debugger (`brew install i386-elf-gdb`)            |
| `CFLAGS=-g`        | Debug symbols                                           |
| `kernel.bin`       | Flat kernel at `0x1000`                                 |
| `kernel.elf`       | Same link **with symbols** for GDB                      |
| `os-image.bin`     | bootsect + kernel, **padded** to 1+16 sectors (`dh=16`) |
| `make run`         | QEMU                                                    |
| `make debug`       | QEMU `-s -S` + attach GDB                               |

### Commands

```bash
cd /Users/subhajithait/Documents/testing/os/14-checkpoint   # important — not repo root

make run          # boot OS (expect Real Mode / Loading / PM / X)

make debug        # then in gdb:
#   break main
#   continue
#   next
#   print video_memory
#   print *video_memory
#   info registers
#   quit  (also kill the background qemu if needed)

strings kernel.elf | head   # see symbol names
make clean
```

Installed on this machine: **`i386-elf-gdb`** via Homebrew.

### GDB tip

`make debug` starts QEMU in the background with `-S` (paused). After `quit` in gdb, if QEMU is still running: `pkill qemu-system-x86_64` (or close its window).

---

## I/O ports (lesson 15 concepts)

### What they are

**I/O ports** are numbered channels the CPU uses to talk to hardware (VGA, keyboard, PIC, disks, …) via special instructions:

| Instruction | Meaning                          |
| ----------- | -------------------------------- |
| `in`        | read from a port into a register |
| `out`       | write a register to a port       |

This is **not** the same as writing RAM at `0xb8000` (memory-mapped VGA text). Cursor control uses **port I/O**; characters still go to video memory.

### From C: inline asm

NASM order is `op dest, src`. GCC inline asm often uses **AT&T** order: `op src, dest`, and registers need `%%`.

```c
unsigned char port_byte_in(unsigned short port) {
    unsigned char result;
    __asm__("in %%dx, %%al" : "=a"(result) : "d"(port));
    return result;
}

void port_byte_out(unsigned short port, unsigned char data) {
    __asm__("out %%al, %%dx" : : "a"(data), "d"(port));
}
```

- `"=a"(result)` — output: put `al`/`ax` into C var `result`
- `"d"(port)` — input: put `port` into `dx`
- Port number always in **`dx`**; data in **`al`** (byte) or **`ax`** (word)

### VGA cursor example (lesson 15)

| Port    | Role                           |
| ------- | ------------------------------ |
| `0x3d4` | VGA **index/command** register |
| `0x3d5` | VGA **data** register          |

Read cursor cell index (0 … 80×25−1):

1. `out 0x3d4, 14` → ask for high byte
2. `in 0x3d5` → high byte
3. `out 0x3d4, 15` → ask for low byte
4. `in 0x3d5` → low byte
5. `position = (high << 8) | low`
6. Byte offset in text buffer: `offset = position * 2` (char + attribute)

Then write at current cursor:

```c
vga[offset] = 'X';
vga[offset + 1] = 0x0f;  // white on black
```

Use **`make debug`** / `print position` — still no string printf in the kernel.

---

## Lesson 15 — video ports (in `14-checkpoint/`)

### Files

| File              | Role                                                          |
| ----------------- | ------------------------------------------------------------- |
| `drivers/ports.h` | Declarations                                                  |
| `drivers/ports.c` | `port_byte_in/out`, `port_word_in/out` via inline `in`/`out`  |
| `kernel/kernel.c` | Read VGA cursor via `0x3d4`/`0x3d5`, write `'X'` at that cell |

Makefile already compiles `drivers/*.c` — no Makefile change needed.

### `kernel.c` flow

1. `port_byte_out(0x3d4, 14)` / `port_byte_in(0x3d5)` → cursor high byte
2. Same with `15` → low byte
3. `position = (high << 8) | low`
4. `offset = position * 2`
5. `vga[offset] = 'X'; vga[offset+1] = 0x0f`

### Commands

```bash
cd /Users/subhajithait/Documents/testing/os/14-checkpoint
make run
```

Expect: boot messages, then **`X`** at the **current cursor** (not necessarily top-left).

Debug cursor math:

```bash
make debug
# gdb:
#   break main
#   continue
#   next   (step until after offset_from_vga is set)
#   print position
#   print offset_from_vga
```

---

## VGA character cells & screen offset (lesson 16 concepts)

### VGA character cell

Text mode (80×25) is a **grid of cells**, not raw pixels. Each cell is **2 bytes** in memory at `0xb8000`:

| Byte | Meaning                                           |
| ---- | ------------------------------------------------- |
| 0    | ASCII character                                   |
| 1    | Attribute (colors) — e.g. `0x0f` = white on black |

```
Memory:  [ 'H' | attr | 'i' | attr | ... ]
Screen:    H           i
```

80 columns × 25 rows = **2000 cells** = **4000 bytes** of text buffer.

### Screen offset

**Offset** = byte index into the VGA buffer from `0xb8000`.

Cell index (like the cursor port value) counts cells: `0 … 1999`.  
Byte offset doubles that because each cell is 2 bytes:

```
offset_bytes = 2 * (row * 80 + col)
```

Examples (`MAX_COLS = 80`):

| Position     | Cell index | Byte offset |
| ------------ | ---------- | ----------- |
| row 0, col 0 | 0          | 0           |
| row 0, col 1 | 1          | 2           |
| row 1, col 0 | 80         | 160         |
| row 2, col 5 | 165        | 330         |

Helpers you’ll see in `screen.c`:

```c
get_offset(col, row)     → 2 * (row * 80 + col)
get_offset_row(offset)   → offset / (2 * 80)
get_offset_col(offset)   → ... remainder ...
```

**Hardware cursor** (ports `0x3d4`/`0x3d5`) stores the **cell index**. Convert:

- read cursor → `offset_bytes = cell_index * 2`
- set cursor ← `cell_index = offset_bytes / 2`

### How lesson 16 uses this

- `print_char` — write one cell (or handle `\n` → col 0, next row), advance offset by 2, update cursor
- `kprint_at` / `kprint` — loop chars; `-1,-1` means “at current cursor”
- `clear_screen` — fill all cells with space + attribute, cursor to `(0,0)`
- Writing past the last cell → error marker (tutorial prints a red `'E'`); **scrolling** is lesson 17

---

## Lesson 16 — video driver (in `14-checkpoint/`)

### Files

| File               | Role                                                     |
| ------------------ | -------------------------------------------------------- |
| `drivers/screen.h` | Constants + `clear_screen` / `kprint` / `kprint_at`      |
| `drivers/screen.c` | Offset helpers, cursor get/set, `print_char`, string API |
| `kernel/kernel.c`  | Demo: clear, positioned prints, newlines, overflow       |

### API

- `kprint_at(msg, col, row)` — `-1,-1` = current cursor
- `kprint(msg)` — wrapper for current cursor
- `print_char` — one cell or `\n`; returns next byte offset
- OOB coords → red **`E`** in last cell (no scroll yet)

### Commands

```bash
cd /Users/subhajithait/Documents/testing/os/14-checkpoint
make run
```

Expect a cleared screen with test strings (wrap/`\n`), and a red **`E`** from the last `kprint_at` that runs off the bottom.

---

## Lesson 17 — scroll (in `14-checkpoint/`)

### Idea

When the next write would go past the last cell, **copy each row up one**, blank the bottom row, and move the cursor up one line.

### Files

| File                       | Role                                                               |
| -------------------------- | ------------------------------------------------------------------ |
| `kernel/util.c` / `util.h` | `memory_copy`, `int_to_ascii` (digits reversed on purpose for now) |
| `drivers/screen.c`         | After `print_char`, if `offset >= 25*80*2` → scroll                |
| `kernel/kernel.c`          | Print rows 0–23, then text that forces two scrolls                 |

### Commands

```bash
cd /Users/subhajithait/Documents/testing/os/14-checkpoint
make run
```

Expect: line numbers 0–23, then scroll so row 0 (then 1) disappear as more text is printed. Multi-digit numbers may look reversed (`01` for 10) — tutorial TODO.

---

## C types/structs, guards, packed/extern/volatile, exceptions (lesson 18 concepts)

Lesson 18 builds the **IDT** (Interrupt Descriptor Table) and first **ISRs**. These C features exist so the hardware layout matches what the CPU expects.

### Fixed-width C types (`cpu/types.h`)

Instead of vague `int`/`char` sizes:

| Typedef | Meaning         |
| ------- | --------------- |
| `u8`    | unsigned 8-bit  |
| `u16`   | unsigned 16-bit |
| `u32`   | unsigned 32-bit |

Used for IDT fields, ports, etc., so structures have **exact sizes** on x86.

### Structs

Group related fields (like an IDT gate: handler offset pieces, selector, flags). Similar idea to the GDT descriptor, but filled from C.

### Include guards

```c
#ifndef IDT_H
#define IDT_H
/* ... declarations ... */
#endif
```

Stops a header from being processed twice if included from multiple files (avoids redefinition errors).

### `__attribute__((packed))`

Tells GCC: **no padding** between struct members.

CPU tables (IDT gate, `lidt` pointer) must match the **exact binary layout**. Without `packed`, the compiler may insert unused bytes for alignment and `lidt` would load garbage.

### `extern`

```c
extern void isr0();
```

“This symbol exists, defined elsewhere” — here, in **`interrupt.asm`**. C declares them; asm provides `global isr0` stubs that jump into a common handler.

### `volatile` (and `__asm__ __volatile__`)

- **`volatile`** on a variable: “may change outside this code” — don’t optimize away reads/writes (device registers, shared flags).
- **`__asm__ __volatile__(...)`**: don’t delete/reorder this inline asm; it has side effects (e.g. `lidtl` loading the IDT).

### Exceptions (CPU interrupts 0–31)

**Exceptions** = CPU-raised interrupts for faults:

| Examples                 |
| ------------------------ |
| Divide by zero           |
| Invalid opcode           |
| General protection fault |
| Page fault               |

x86 reserves **ISR 0–31** for these. Lesson 18 installs handlers for all 32: print a message via `kprint`, optionally halt.

Flow:

```
CPU exception → IDT[n] → asm stub (save regs) → isr_handler() in C → message
```

**IDT** = 256 gates (must exist even if unused). **`lidt`** loads a small register struct `{limit, base}` pointing at the table — like `lgdt` for the GDT.

### Coming layout → done in `14-checkpoint/cpu/`

```
cpu/types.h, idt.h/c, isr.h/c, interrupt.asm
```

---

## Lesson 18 — IDT & CPU exception ISRs

Active tree: **`14-checkpoint/`** (added `cpu/`). Tutorial: [18-interrupts](https://github.com/cfenollosa/os-tutorial/tree/master/18-interrupts).

### What we built

| Piece                 | Role                                                           |
| --------------------- | -------------------------------------------------------------- |
| `cpu/types.h`         | `u8`/`u16`/`u32`, `low_16`/`high_16`                           |
| `cpu/idt.h` / `idt.c` | Packed IDT gate + `lidt` register; `set_idt_gate` / `set_idt`  |
| `cpu/isr.h` / `isr.c` | `extern isr0`…`isr31`, `isr_install`, `isr_handler` + messages |
| `cpu/interrupt.asm`   | Per-vector stubs → `isr_common_stub` → C handler               |
| `kernel/kernel.c`     | `isr_install()` then `int $2` / `int $3` to test               |
| Drivers / util        | Include guards; ports use `u8`/`u16`; `memory_set` added       |

### Flow

```
main → isr_install → set_idt_gate(0..31) → lidt
int $2 → IDT[2] → isr2 (asm) → isr_common_stub → isr_handler (C) → kprint
```

### IDT gate (8 bytes, packed)

| Field                        | Meaning                                         |
| ---------------------------- | ----------------------------------------------- |
| `low_offset` / `high_offset` | Handler address split                           |
| `sel`                        | `KERNEL_CS` (`0x08`) — same code segment as GDT |
| `flags`                      | `0x8E` = present, ring 0, 32-bit interrupt gate |
| `always0`                    | Must be 0                                       |

Need **256** gates in the table (unused stay zero) or the CPU may fault on `lidt`.

### `interrupt.asm` ideas

- Stubs that **don’t** get a CPU error code push a dummy `0`, then the vector number — so the stack layout always matches `registers_t`.
- `isr_common_stub`: `pusha`, save/`0x10` data segments, `call isr_handler`, restore, `add esp, 8`, `iret`.
- `registers_t` mirrors that push order (segments + `pusha` + int/err + CPU-pushed `eip/cs/eflags/...`).

### Mac / modern-toolchain notes

- Keep **`i686-elf-*`**, `nasm -f elf32`, `qemu-system-x86_64`, image pad.
- Tutorial put `idt[]` / `idt_reg` **definitions** in the header; GCC 10+ defaults to **`-fno-common`**, so we use `extern` in `idt.h` and define them once in `idt.c`.
- `screen.c` needs `(char *)` casts around `VIDEO_ADDRESS + offset` for current GCC.
- Makefile: `OBJ = ${C_SOURCES:.c=.o} cpu/interrupt.o` (tutorial’s substitution string listed `interrupt.o` once per `.c`).

### Commands

```bash
cd /Users/subhajithait/Documents/testing/os/14-checkpoint
make run
```

Expect something like:

```
received interrupt: 2
Non Maskable Interrupt
received interrupt: 3
Breakpoint
```

(`int_to_ascii` still doesn’t reverse digits — fine for single-digit vectors.)

---

## IRQs, PIC, polling (lesson 19 concepts)

Lesson 19 finishes interrupt plumbing so **hardware devices** (timer, keyboard, …) can interrupt the CPU. No visible demo in this lesson’s `kernel.c` — effects show up in **20** (timer).

### Polling vs interrupts

| Style          | Idea                                                     | Downside                                        |
| -------------- | -------------------------------------------------------- | ----------------------------------------------- |
| **Polling**    | Kernel loops reading a device status port (“ready yet?”) | Wastes CPU; hard to react to many devices       |
| **Interrupts** | Device raises a line → CPU jumps to a handler            | Needs PIC + IDT setup; handlers must be careful |

We used polling-ish ideas earlier (e.g. cursor ports). IRQs are the proper path for “something happened.”

### IRQ (Interrupt Request)

**IRQ** = a hardware interrupt line from a device (timer, keyboard, disk, …), not a CPU exception.

Classic PC has **16 IRQs** (0–15), wired through the **PIC**.

| IRQ   | Typical device       |
| ----- | -------------------- |
| 0     | PIT timer            |
| 1     | Keyboard             |
| 2     | Cascade to slave PIC |
| 8     | RTC                  |
| 12    | PS/2 mouse           |
| 14/15 | IDE disks            |

### PIC (Programmable Interrupt Controller)

Two chips (master + slave) sit between devices and the CPU:

- Master: command port **`0x20`**, data **`0x21`**
- Slave: command **`0xA0`**, data **`0xA1`**

At boot, the BIOS maps:

- IRQs 0–7 → CPU ints **`0x08`–`0x0F`**
- IRQs 8–15 → CPU ints **`0x70`–`0x77`**

That **overlaps** our exception ISRs **0–31** (lesson 18). Standard fix: **remap** the PIC so IRQs land on ints **32–47** (`0x20`–`0x2F`).

```
device → PIC (IRQ n) → remapped to IDT[32+n] → irq stub → irq_handler
```

### After remap (what the code will do)

1. In `isr_install`: remap PIC, then `set_idt_gate(32..47, irq0..irq15)`.
2. `interrupt.asm`: `irq0`…`irq15` stubs → `irq_common_stub` (like ISR stub) → C `irq_handler`.
3. `irq_handler`: send **EOI** (end of interrupt) to the PIC(s), then call a registered C callback from an `interrupt_handlers[]` array.
4. Later lessons: `register_interrupt_handler(IRQ0, timer_callback)` etc.

EOI matters: without it, the PIC won’t deliver further IRQs of that priority.

### Coming layout → done

```
cpu/isr.c/.h  — remap PIC, irq_handler, register_interrupt_handler
cpu/interrupt.asm — irq stubs + irq_common_stub
```

---

## Lesson 19 — IRQs & PIC remap

Active tree: **`14-checkpoint/`**. Tutorial: [19-interrupts-irqs](https://github.com/cfenollosa/os-tutorial/tree/master/19-interrupts-irqs).

### What changed

| File                | Change                                                                               |
| ------------------- | ------------------------------------------------------------------------------------ |
| `cpu/isr.c`         | Remap PIC; IDT gates 32–47; `irq_handler` + EOI; `interrupt_handlers[]`              |
| `cpu/isr.h`         | `extern irq0`…`irq15`; `IRQ0`…`IRQ15` macros; `isr_t` + `register_interrupt_handler` |
| `cpu/interrupt.asm` | `irq_common_stub`; IRQ stubs pushing vector 32–47                                    |
| `kernel/kernel.c`   | Unchanged (still tests `int $2` / `int $3`)                                          |

### PIC remap (in `isr_install`)

Ports: master `0x20`/`0x21`, slave `0xA0`/`0xA1`. After the init sequence, IRQs map to CPU interrupts **32–47** (avoids clash with exceptions 0–31).

| IRQ          | IDT entry | Macro   |
| ------------ | --------- | ------- |
| 0 (timer)    | 32        | `IRQ0`  |
| 1 (keyboard) | 33        | `IRQ1`  |
| …            | …         | …       |
| 15           | 47        | `IRQ15` |

### `irq_handler`

1. If vector ≥ 40 (slave IRQs), EOI to slave (`out 0xA0, 0x20`).
2. Always EOI to master (`out 0x20, 0x20`).
3. If `interrupt_handlers[int_no]` is set, call it.

Register later with `register_interrupt_handler(IRQ0, my_fn)`.

### Commands

```bash
cd /Users/subhajithait/Documents/testing/os/14-checkpoint
make run
```

Same visible output as lesson 18 (software ints 2 & 3). IRQs are wired but unused until lesson **20** (timer).

---

## CPU timer, keyboard interrupts, scancode (lesson 20 concepts)

Lesson 20 is the first **real** use of IRQs from lesson 19: PIT timer (IRQ0) and PS/2 keyboard (IRQ1).

### CPU timer (PIT)

The **Programmable Interval Timer** (Intel 8253/8254) ticks at a hardware rate (~1.193182 MHz). You program a **divisor** so it fires IRQ0 at a chosen frequency (e.g. 50 Hz):

```
divisor = PIT_input_clock / desired_hz
```

Then write the divisor (low byte, high byte) to PIT ports and register a handler on **`IRQ0`** (IDT 32).

Also need **`sti`** after `isr_install()` — interrupts were left off from the PM switch / `cli` path; without `sti`, IRQs never run.

Tutorial also fixes `int_to_ascii` with **`reverse`** / **`strlen`** so tick counts print correctly.

### Keyboard interrupts

Keyboard controller raises **IRQ1** (IDT 33) on key activity. Handler reads a byte from port **`0x60`**.

Unlike BIOS `int 0x16`, you do **not** get ASCII directly from the IRQ — you get a **scancode**.

### Scancode

**Scancode** = raw key identity from the keyboard hardware:

| Idea       | Detail                                                                           |
| ---------- | -------------------------------------------------------------------------------- |
| Make code  | Key **down** (e.g. `0x1E` = A on set-1)                                          |
| Break code | Key **up** (often make \| `0x80`, e.g. `0x9E` = A released)                      |
| Not ASCII  | Same physical key can mean different chars with Shift; layout is OS/table-driven |

`drivers/keyboard.c` keeps a small **scancode → ASCII** table (US subset), ignores releases / unknowns, `kprint`s the character. `init_keyboard()` does `register_interrupt_handler(IRQ1, …)`.

```
key press → PIC IRQ1 → irq1 stub → irq_handler → keyboard callback
                → in 0x60 (scancode) → table → ASCII → kprint
```

### Coming layout → done

```
cpu/timer.h / timer.c     — init_timer(freq)
drivers/keyboard.h / .c   — init_keyboard + scancode table
kernel/util.c             — strlen, reverse; fix int_to_ascii
kernel/kernel.c           — sti; init_timer; init_keyboard
```

---

## Lesson 20 — Timer & keyboard IRQs

Active tree: **`14-checkpoint/`**. Tutorial: [20-interrupts-timer](https://github.com/cfenollosa/os-tutorial/tree/master/20-interrupts-timer).

### What we added

| File                        | Role                                                             |
| --------------------------- | ---------------------------------------------------------------- |
| `cpu/timer.c` / `timer.h`   | `init_timer(freq)` — PIT divisor, `IRQ0` → print `Tick: N`       |
| `drivers/keyboard.c` / `.h` | `init_keyboard()` — `IRQ1`, read `0x60`, print scancode + letter |
| `kernel/util.c`             | `strlen`, `reverse`; `int_to_ascii` now correct order            |
| `kernel/kernel.c`           | `isr_install()` → `sti` → `init_timer(50)` → `init_keyboard()`   |

### Timer setup

```
divisor = 1193180 / freq
out 0x43, 0x36
out 0x40, low / high
register_interrupt_handler(IRQ0, timer_callback)
```

### Keyboard

`port_byte_in(0x60)` → scancode → `print_letter` switch (US subset). Key-up = make + `0x80`.

### Mac / tutorial fixes

- `timer.c` must `#include` `ports.h` (uses `port_byte_out`).
- Tutorial `keyboard.c` used an uninitialized `char *sc_ascii` — use a stack buffer; include `util.h`; prototype `print_letter`.

### Commands

```bash
cd /Users/subhajithait/Documents/testing/os/14-checkpoint
make run
```

Expect: rapid `Tick: 1`, `Tick: 2`, … and keyboard lines when you type in the QEMU window.  
Tip: comment out `init_timer(50);` temporarily if ticks drown out key messages.

---

## Lesson 21 — Simple shell + cleanup

Active tree: **`14-checkpoint/`**. Tutorial: [21-shell](https://github.com/cfenollosa/os-tutorial/tree/master/21-shell).

### Restructuring

| Change                                           | Why                                           |
| ------------------------------------------------ | --------------------------------------------- |
| `kernel/util.*` → `libc/mem.*` + `libc/string.*` | Mini libc (strings grow)                      |
| `drivers/ports.*` → `cpu/ports.*`                | CPU I/O, not a “driver”                       |
| `irq_install()` in `isr.c`                       | One call: `sti` + timer + keyboard            |
| Timer callback silent                            | Stops flooding the screen                     |
| `libc/function.h` `UNUSED(x)`                    | Satisfy `-Werror` on unused params            |
| Stricter `CFLAGS`                                | `-Wall -Wextra -Werror -nostdlib -nostdinc …` |

### Shell behavior

1. Prompt: `Type something…` / `Type END to halt` / `> `
2. Key make codes → ASCII via `sc_ascii[]` → `append` to `key_buffer` + echo
3. Backspace → `backspace()` + `kprint_backspace()` (print `0x08` without advancing)
4. Enter → `user_input(key_buffer)`
5. If input is `"END"` → message + `hlt`; else echo `You said: …` and new prompt

```
key → IRQ1 → keyboard_callback → buffer / user_input(kernel)
```

### Key files

| File                           | Role                                          |
| ------------------------------ | --------------------------------------------- |
| `kernel/kernel.c` / `kernel.h` | `main`, `user_input`                          |
| `drivers/keyboard.c`           | Buffer + enter/backspace                      |
| `drivers/screen.c`             | `kprint_backspace`, backspace in `print_char` |
| `libc/string.c`                | `strcmp`, `append`, `backspace`, …            |
| `cpu/isr.c`                    | `irq_install()`                               |

### Commands

```bash
cd /Users/subhajithait/Documents/testing/os/14-checkpoint
make run
```

Type in the QEMU window; try `END` to halt. (Scancode table is uppercase US subset — no shift.)

### Mac notes

- Keep `i686-elf-*`, `elf32`, image pad, `qemu-system-x86_64`
- Skip tutorial’s `-m32` (cross-compiler is already 32-bit)
- IDT globals still `extern` in header / defined in `idt.c` (`-fno-common`)

---

## malloc (lesson 22 concepts)

In userland C, **`malloc`/`free`** carve chunks from a heap managed by the libc. In this bare kernel we don’t have that — lesson 22 adds a tiny **`kmalloc`**: bump a free pointer upward. No free-list, no reuse.

### What the tutorial builds

| Piece                                | Role                                                                      |
| ------------------------------------ | ------------------------------------------------------------------------- |
| `kmalloc(size, align, phys_addr)`    | Hand out the next free region; optional **page align** (4 KiB / `0x1000`) |
| Free pointer starts at **`0x10000`** | Hardcoded “heap” base (above kernel/low memory)                           |
| `phys` out-param                     | Store the physical address for later (paging-minded API)                  |
| `hex_to_ascii`                       | Print addresses nicely in the shell test                                  |

### Bump allocator

```
free_mem_addr ──► [ used ][ used ][ .... free .... ]
                     ↑
            each kmalloc advances the pointer
```

1. If `align`: round `free_mem_addr` up to next `0x1000`.
2. Optionally write current address into `*phys`.
3. Return current address, then add `size` to the free pointer.

Demo: several `kmalloc(0x1000, 1, …)` → `0x10000`, `0x11000`, `0x12000`, …

### Limits (on purpose)

- No **`kfree`** — memory is never returned.
- No bounds check vs real RAM size.
- Fine for learning; not a real heap.

Also: tutorial renames `types.h` → `type.h` (cosmetic).

### Coming layout → done

```
libc/mem.c     — kmalloc + free_mem_addr
libc/string.c  — hex_to_ascii
kernel/kernel.c — PAGE command demos kmalloc
cpu/type.h     — renamed from types.h
```

---

## Lesson 22 — kmalloc (bump allocator)

Active tree: **`14-checkpoint/`**. Tutorial: [22-malloc](https://github.com/cfenollosa/os-tutorial/tree/master/22-malloc).

### What we added

| Piece                         | Role                                               |
| ----------------------------- | -------------------------------------------------- |
| `u32 free_mem_addr = 0x10000` | Heap bump pointer (above kernel at `0x1000`)       |
| `kmalloc(size, align, phys)`  | Optional 4K align; fill `*phys`; advance pointer   |
| `hex_to_ascii`                | Print `0x…` addresses                              |
| `types.h` → `type.h`          | Cosmetic rename (all includes updated)             |
| Shell command `PAGE`          | Allocates ~1000 aligned bytes and prints virt/phys |

### Align check (Mac note)

Tutorial used `(free_mem_addr & 0xFFFFF000)` which is almost always true and skipped the first `0x10000` page. We use **`(free_mem_addr & 0xFFF)`** so “not page-aligned” is correct. First `PAGE` → `0x10000`, then after size advance the next aligned request lands on a later 4K boundary.

Also fixed `hex_to_ascii` digit test to `>= 0xA`.

### Commands

```bash
cd /Users/subhajithait/Documents/testing/os/14-checkpoint
make run
```

At the prompt type `PAGE` (then Enter) a few times; expect addresses like `0x10000`, then higher. `END` still halts.

---

## freestanding, uint32_t, size_t (lesson 23 concepts)

Lesson 23 is a **cleanup / bugfix** pass (OSDev “James Molloy known bugs”), not a new feature. The Google terms are the C/toolchain ideas behind those fixes.

### Freestanding

| Mode             | Meaning                                                                |
| ---------------- | ---------------------------------------------------------------------- |
| **Hosted**       | Normal C program: full standard library, `main`, OS underneath         |
| **Freestanding** | Bare metal / kernel: **no** guarantee of libc; you bring what you need |

`-ffreestanding` tells GCC: don’t assume a hosted environment (no magic `main`, don’t pull in libc helpers). Cross-compiling a kernel is freestanding work.

Related flag cleanup in this lesson:

- Keep **`-ffreestanding`**
- Drop **`-nostdlib`** at link time so **libgcc** can be linked when needed
- Drop **`-nostdinc`** so freestanding headers like `<stdint.h>` / `<stddef.h>` are visible

### `uint32_t` (and friends)

C99 fixed-width types from **`<stdint.h>`**:

| Prefer                              | Instead of our old   |
| ----------------------------------- | -------------------- |
| `uint8_t` / `uint16_t` / `uint32_t` | `u8` / `u16` / `u32` |
| `int8_t` / …                        | `s8` / …             |

Exact width, portable spelling. Available even with `-ffreestanding` when the cross-compiler provides those headers. Lesson 23 deletes homemade `type.h` typedefs and switches the tree over.

Also: plain `asm volatile` is fine (no need for `__asm__` / `__volatile__` spellings here).

### `size_t`

From **`<stddef.h>`**: unsigned type for **sizes and counts** (object sizes, array lengths, `kmalloc`’s size argument). Never negative — better than `u32`/`int` for “how many bytes.”

### Other fixes in the same lesson (preview)

| Fix                                            | Idea                                                                            |
| ---------------------------------------------- | ------------------------------------------------------------------------------- |
| `main` → `kernel_main`                         | `main` is special to GCC                                                        |
| `_start` in `kernel_entry.asm`                 | Silences ld “no entry symbol” warning                                           |
| IRQ/`registers_t` as **pointer**               | Pass `registers_t *`; `push esp` before C call (ABI)                            |
| Rename `esp`/`useresp` in struct               | Saved `esp` from `pusha` is useless; real interrupted ESP is the CPU-pushed one |
| Drop redundant `cli`/`sti` in stubs; add `cld` | Gate flags + `iret` handle IF; DF cleared for C                                 |
| `kmalloc` always page-aligned for now          | Simpler until a real allocator                                                  |

### Coming layout → done

Wide rename `u32`→`uint32_t`, Makefile/flag tweaks, `kernel_entry`/`isr`/`interrupt.asm` ABI fixes.

---

## Lesson 23 — Fixes (OSDev / Molloy bugs)

Active tree: **`14-checkpoint/`**. Tutorial: [23-fixes](https://github.com/cfenollosa/os-tutorial/tree/master/23-fixes).

### Applied changes

| Area          | Change                                                                                  |
| ------------- | --------------------------------------------------------------------------------------- |
| Makefile      | `-ffreestanding -Wall -Wextra`; drop `-nostdlib`/`-nostdinc`                            |
| Entry         | `global _start` / `_start:`; call `kernel_main` (not `main`)                            |
| Types         | `u8`/`u16`/`u32` → `uint8_t`/… via `<stdint.h>`; `type.h` only keeps `low_16`/`high_16` |
| `kmalloc`     | Size arg is `size_t` (`<stddef.h>`)                                                     |
| Asm           | `asm volatile` (no `__` spellings)                                                      |
| ISR ABI       | Handlers take `registers_t *`; stubs `push esp` + `cld`; double-pop after call          |
| `registers_t` | `pusha`’s esp → `useless`; CPU-pushed esp kept as `esp`                                 |
| Stubs         | Removed redundant `cli`/`sti`                                                           |

### Mac notes

- Still `i686-elf-*`, `nasm -f elf32`, image pad, `qemu-system-x86_64`
- No `-m32`; kept `-fno-stack-protector`
- IDT arrays remain `extern` in header / defined in `idt.c`
- Kept `kmalloc` align check as `& 0xFFF`

### Commands

```bash
cd /Users/subhajithait/Documents/testing/os/14-checkpoint
make run
```

Expect software ints 2 & 3 messages, then the shell prompt (`END` / `PAGE` still work). Ld should no longer warn about missing `_start`.

---

## Lesson 24 — El Capitan (Mac toolchain)

Tutorial: [24-el-capitan](https://github.com/cfenollosa/os-tutorial/tree/master/24-el-capitan).

**No new kernel code.** This folder only helps people whose **from-source** `i386-elf-gcc` broke after upgrading to OS X **El Capitan** (rebuild binutils/gcc with a Homebrew `gcc-5` as host `CC`).

### What we do on this Mac instead

Already settled in lesson **11**:

```bash
brew install i686-elf-gcc i686-elf-binutils  # and qemu, nasm as needed
which i686-elf-gcc i686-elf-ld
```

| Tutorial (2015-ish)                             | This project                                                 |
| ----------------------------------------------- | ------------------------------------------------------------ |
| Build `i386-elf-*` into `/usr/local/i386elfgcc` | Homebrew **`i686-elf-gcc` / `i686-elf-ld`**                  |
| Host `gcc-5` + long configure/make              | Skip — bottle provides the cross toolchain                   |
| El Capitan-specific breakage                    | Modern `darwin` + Homebrew; `make` in `14-checkpoint/` works |

README: _“Otherwise, move on to the next lesson.”_ — for us that means: **toolchain is fine; lesson 24 is done.**

### End of numbered tutorial

Upstream repo stops at **24** (project is abandoned; see course README warning). Planned-but-unwritten ideas included better malloc, filesystem, usermode, scheduling. Further work would be your own or another tutorial (OSDev wiki, little book about OS development, etc.).

### Commands (sanity check)

```bash
cd /Users/subhajithait/Documents/testing/os/14-checkpoint
make clean && make run
```

---

## Boot sector checklist

- Exactly **512 bytes**
- Ends with **`0xAA55`**
- First sector of the disk
- Loaded by BIOS at **`0x7C00`**

---

## Handy commands (cheat sheet)

General pattern:

```bash
nasm -f bin FILE.asm -o FILE.bin
qemu-system-x86_64 -drive format=raw,file=FILE.bin
xxd FILE.bin          # optional: inspect bytes
```

Quit QEMU: `Ctrl+C`. Prefer `qemu-system-x86_64` / `qemu-system-i386` (not bare `qemu`).

### Per-lesson run commands

```bash
# 00 — install tools (Mac)
brew install qemu nasm

# 01 — infinite-loop boot sector
nasm -f bin boot_sect_simple.asm -o boot_sect_simple.bin
qemu-system-x86_64 -drive format=raw,file=boot_sect_simple.bin

# 02 — print "Hello"
nasm -f bin boot_sect_hello.asm -o boot_sect_hello.bin
qemu-system-x86_64 -drive format=raw,file=boot_sect_hello.bin

# 03a — memory offsets (no org) → expect ...3X4X
nasm -f bin boot_sect_memory.asm -o boot_sect_memory.bin
qemu-system-x86_64 -drive format=raw,file=boot_sect_memory.bin
xxd boot_sect_memory.bin | head

# 03b — memory with [org 0x7c00] → expect ...2X...4X
nasm -f bin boot_sect_memory_org.asm -o boot_sect_memory_org.bin
qemu-system-x86_64 -drive format=raw,file=boot_sect_memory_org.bin

# 04 — stack → expect CBA from pops
nasm -f bin boot_sect_stack.asm -o boot_sect_stack.bin
qemu-system-x86_64 -drive format=raw,file=boot_sect_stack.bin

# 05 — print helpers only (old hello main was replaced by lesson 07's main)
# boot_sect_print.asm / boot_sect_print_hex.asm are %include'd by later mains

# 06 — segmentation → expect junk, X, junk, X
nasm -f bin boot_sect_segmentation.asm -o boot_sect_segmentation.bin
qemu-system-x86_64 -drive format=raw,file=boot_sect_segmentation.bin

# 07 — disk load → expect 0xDADA then 0xFACE (bin is 1536 bytes)
nasm -f bin boot_sect_main.asm -o boot_sect_main.bin
qemu-system-x86_64 -fda boot_sect_main.bin

# 08 — 32bit-print.asm is a library only (included by lesson 10)
# 09 — 32bit-gdt.asm is data only (included by lesson 10)

# 10 — enter protected mode → real-mode msg + PM VGA msg
nasm -f bin 32bit-main.asm -o 32bit-main.bin
qemu-system-x86_64 -drive format=raw,file=32bit-main.bin

# 11 — cross-compiler (Homebrew i686-elf = tutorial i386-elf)
i686-elf-gcc --version
i686-elf-ld --version

# 12 — C → object → flat binary (no qemu)
i686-elf-gcc -ffreestanding -c function.c -o function.o
i686-elf-objdump -d function.o
i686-elf-ld -o function.bin -Ttext 0x0 --oformat binary function.o
xxd function.bin
ndisasm -b 32 function.bin

# 13 — bootloader + kernel (repo root Makefile still works)
make run

# 14–18 — organized tree (work in 14-checkpoint/)
cd 14-checkpoint
make run
make debug    # needs i386-elf-gdb; qemu -s -S
# 18/19: software ints 2 and 3; PIC remapped
# 20: sti + timer ticks + keyboard scancodes
# 21: shell prompt; type text / END (in QEMU window)
# 22: type PAGE to kmalloc; watch 0x10000-aligned addresses
# 23: same shell; also int 2/3 on boot; no ld _start warning
# 24: no new code — confirm i686-elf-gcc / make still work
```

---

## Glossary (quick)

| Term               | One-liner                                           |
| ------------------ | --------------------------------------------------- |
| Assembly           | Low-level language; near 1:1 with CPU instructions  |
| NASM               | Assembler we use                                    |
| BIOS               | Firmware that loads and starts the boot sector      |
| Boot sector        | First 512 bytes of disk; must end in `0xAA55`       |
| Register           | Tiny CPU storage used as instruction args           |
| Interrupt          | Call into a numbered service (often BIOS)           |
| QEMU               | Emulator that boots our `.bin`                      |
| `0x7C00`           | Memory address where BIOS loads the boot sector     |
| Cross-compiler     | Compiles on host Mac for bare `i386-elf`/`i686-elf` |
| Freestanding       | Code with no host OS libc / headers                 |
| Object file (`.o`) | ELF with code + symbols + relocations               |
| Linker             | Assigns addresses; can emit raw `.bin`              |
