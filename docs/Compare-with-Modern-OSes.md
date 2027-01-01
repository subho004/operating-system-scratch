---
tags:
  - os/comparison
  - os/overview
date: 2026-12-08
prerequisites: ["[[NOTES]]"]
---

# My Toy OS vs Linux, Windows and macOS

This note compares the small kernel built in this repo (lessons 00–24 of [cfenollosa/os-tutorial](https://github.com/cfenollosa/os-tutorial)) with the three operating systems most people use. It answers three questions: what does each one do, how complex is each, and what is the gap between my kernel and theirs.

**Who this is for.** Three kinds of reader, in three parts.

- **Part A** is for a complete beginner. It assumes you know how to use a computer, and nothing about how one works inside.
- **Part B** is for someone who has programmed in C or used a Linux shell and wants the real mechanics: privilege levels, paging, system calls, schedulers, drivers.

- **Part C** is a researched deep dive into each real OS in turn (Linux, Windows, macOS), plus other OS families, trends, and a sources table showing how confident each fact is.

Read Part A first even if you are mid-level. Parts B and C reuse its vocabulary.

> [!info] How numbers are tagged in this note
> **(measured)** means I counted it myself. **(reported)** means a named source states it, listed in [[#C8. Sources and confidence]]. **(approx.)** means a rough figure from general knowledge. Windows and macOS are mostly closed source, so line counts for them are unreliable and I say so wherever they appear. Research was done on 2026-12-08, so version numbers reflect that date.

For the lesson-by-lesson walkthroughs of my own code, see [[NOTES]].

---

# Part A: The beginner's guide

## A1. What is an operating system?

A computer is a pile of hardware: a processor, memory, a screen, a keyboard, a disk. Without software, none of it cooperates. Programs would have to know how to draw every pixel and read every key themselves.

An **operating system (OS)** is the software that sits between programs and hardware. It does three jobs.

| Job | Plain meaning | Everyday analogy |
|---|---|---|
| **Share** the hardware | Many programs run at once without wrecking each other | A city hall booking rooms so two events never collide |
| **Hide** the hardware | A program says "save this file", not "move the disk head to sector 4,187" | A restaurant menu: you order a dish, you never talk to the stove |
| **Protect** | One broken program should not crash the machine or read another program's secrets | Apartment walls and locked doors |

The core of the OS is the **kernel**: the part that runs with full power over the hardware. Everything else (your browser, your text editor) is an ordinary program asking the kernel for help.

```mermaid
flowchart TD
    A["`**Applications**
    browser, editor, games`"] --> B["`**System libraries**
    ask the kernel for services`"]
    B --> C["`**Kernel**
    memory, processes, files, devices`"]
    C --> D["`**Drivers**
    speak each device's language`"]
    D --> E["`**Hardware**
    CPU, RAM, disk, screen, keyboard`"]
```

*Notice that* each layer only talks to its neighbours. An application never touches the disk directly. That separation is what makes the whole stack safe and replaceable.

## A2. What did I build in this repo?

I built a **very small kernel** that boots on a 32-bit PC, prints text, reacts to the keyboard and timer, and has a tiny command shell. It is a learning model of a real kernel, the way a model aircraft shows how wings work without carrying passengers.

Measured facts about the kernel in `14-checkpoint/`:

| Fact | Value |
|---|---|
| Source lines (asm, C, headers) | about 1,450 lines (measured) |
| Final disk image `os-image.bin` | 9,092 bytes, under 9 KB (measured) |
| Programs it can run at once | 1: the kernel itself |
| Files and folders | None: there is no filesystem |
| Screen | 80×25 text, written straight to video memory |
| Input | Keyboard only, via a hardware port |

Here is its life from power-on to a prompt:

```mermaid
flowchart TD
    P["Power on"] --> F["`**BIOS** firmware
    tests hardware`"]
    F --> L["`BIOS loads the first 512 bytes
    (boot sector) to 0x7C00`"]
    L --> R["`Boot sector reads the kernel
    from disk with int 0x13`"]
    R --> M["`Switch from 16-bit real mode
    to 32-bit protected mode`"]
    M --> K["`Jump into C:
    kernel_main`"]
    K --> I["`Set up IDT and IRQs,
    enable interrupts`"]
    I --> S["`Shell waits for keys
    and runs commands`"]
```

Each box is a lesson in [[NOTES]]: boot sector (01–07), protected mode (08–10), C kernel (11–14), screen (15–17), interrupts (18–20), shell and `malloc` (21–22).

## A3. Meet the big three

| | **Linux** | **Windows** | **macOS** |
|---|---|---|---|
| Who makes it | Community and companies, led by Linus Torvalds | Microsoft | Apple |
| First released | 1991 | 1985 (the modern NT line: 1993) | 2001 (built on NeXTSTEP, 1989) |
| Source code | Open (GPLv2) | Closed | Core (Darwin/XNU) open, the rest closed |
| Kernel name | Linux | NT (`ntoskrnl.exe`) | XNU |
| Runs on | Everything: phones, servers, routers, supercomputers, Raspberry Pis | PCs, servers, Xbox | Apple Macs only (Apple silicon, older Intel) |
| Typical user | Developers, servers, Android phones (Android uses the Linux kernel) | Desktops, gaming, offices | Creative work, developers |

Where each is strongest:

- **Linux** runs most of the internet's servers and every Android phone, and it is the kernel you can read, modify and rebuild.
- **Windows** has the widest desktop software and hardware support, built on decades of backward compatibility.
- **macOS** is tuned to Apple's own hardware, so power use, graphics and the app ecosystem are tightly integrated.

> [!note] Linux is a kernel, not a full OS
> Strictly, "Linux" is just the kernel. A distribution such as Ubuntu or Fedora adds the shell, the libraries, the desktop and the package manager. Windows and macOS ship the kernel and everything else as one product.

## A4. How big and complex are they, really?

Complexity is mostly **how many different jobs the OS does**, and how many kinds of hardware it supports.

| | **My kernel** | **Linux** | **Windows** | **macOS** |
|---|---|---|---|---|
| Size of source | ~1.5 thousand lines (measured) | over 40 million total lines, more than half drivers; Linux 7.2 reported above 43 million (reported) | no official figure; unofficial estimates run from about 35 to 55 million, and counting methods differ (unreliable) | not fully published (closed-source parts); Darwin/XNU is open |
| Hardware supported | One emulated PC | Thousands of devices, dozens of CPU families | Tens of thousands of device models | A limited set of Apple hardware |
| Developers | 1 learner | 2,478 developers contributed to Linux 7.1 alone, 530 of them first-timers (reported) | Employees and partners; no public count | Employees; no public count |
| Years of work | A weekend to a few weeks | 30+ years | 30+ years | 20+ years |

*Notice that* the gap is not "a bit more code". Linux's reported 43 million total lines against my 1,453 is a ratio of roughly 30,000× (both counts include blanks and comments, so the comparison is fair). That is more than four orders of magnitude. Most of the real OS is not clever algorithms. It is support for hardware, file formats, networks and edge cases, accumulated over decades.

```mermaid
flowchart LR
    A["`My kernel
    1,453 lines (measured)`"] --> B["`xv6-riscv kernel
    6,613 lines (measured)`"] --> C["`Linux 0.01, 1991
    10,239 lines (reported)`"] --> D["`Linux 7.2
    over 43 million (reported)`"]
```

## A5. What a real OS does that mine does not

This table is the heart of the comparison. Each row is a job a modern OS does. The right column says whether my kernel does it.

| Job | What it means | Mine |
|---|---|---|
| **Run many programs** | A scheduler gives each program short turns on the CPU | No. One program, the kernel |
| **Isolate programs** | Each gets its own private memory and cannot see the others | No. Everything shares one flat address space |
| **User mode** | Apps run with fewer rights than the kernel, so a bug in an app cannot wreck the machine | No. Everything runs with full kernel rights |
| **Virtual memory** | Each program sees its own 'fake' addresses, which the hardware maps to real RAM; also lets memory spill to disk | No. Segments are flat and paging is off |
| **Free memory** | Memory can be returned and reused | No. `kmalloc` only moves forward and never frees |
| **Filesystems** | Named files and folders on disk | No. Only raw sector reads in the boot code |
| **Many drivers** | USB, Wi-Fi, GPU, audio, storage | No. Screen, keyboard, timer only |
| **Networking** | TCP/IP stack, sockets | No |
| **Multiple CPU cores** | Spread work across cores | No. Boots on one core |
| **Security** | Users, permissions, sandboxes, encryption | No |
| **Power management** | Sleep, battery, CPU speed | No |
| **Graphical interface** | Windows, mouse, fonts, GPU drawing | No. 80×25 text |
| **Boot on modern hardware** | UEFI firmware, GPT disks, Secure Boot | No. Legacy BIOS only |

> [!tip] What I *did* learn that is genuinely real
> The pieces I built are the same ideas real kernels use: a boot chain, protected mode, a descriptor table (GDT), an interrupt table (IDT), interrupt handlers, a hardware timer, a device driver. Linux, Windows and macOS all do these on every boot. Mine just stops there.

## A6. Why can't I just add those features?

You can, one at a time. But each is large because of how the pieces depend on each other.

```mermaid
flowchart TD
    A["`Paging
    virtual memory`"] --> B["`Processes
    each with its own memory`"]
    B --> C["`Scheduler
    switching between them`"]
    A --> D["`User mode
    plus system calls`"]
    D --> C
    C --> E["`Filesystem
    and file system calls`"]
    E --> F["`Loading programs
    from disk`"]
    F --> G["`A real shell
    that starts other programs`"]
```

*Notice that* a real shell like `bash` needs almost everything above it. My shell is a loop inside the kernel that compares strings, which is why it is so small.

## A7. A short history

```mermaid
timeline
    title Where each system came from
    1969 : Unix begins at Bell Labs
    1985 : Windows 1.0
    1991 : Linux 0.01 released on 17 September
    1993 : Windows NT 3.1 released in July
    2001 : Mac OS X 10.0
    2006 : xv6 teaching kernel written at MIT
    2018 : the os-tutorial this repo follows
    2026 : Linux 7.x and macOS 27
```

Three stories worth knowing:

- **Linux** started as a hobby kernel. Version 0.01 had 10,239 lines in 88 files (reported). It was written to run Unix-like programs on a PC.
- **Windows NT** was a clean restart. Dave Cutler, who had led DEC's VMS, joined Microsoft in October 1988, and NT 3.1 shipped in 1993. It is a different codebase from the older DOS-based Windows 1.0 to 3.x line and from Windows 95 to Me.
- **macOS** came from NeXTSTEP via Apple's 1997 purchase of NeXT. Its kernel, XNU, combines the Mach microkernel from Carnegie Mellon with components derived from FreeBSD.

## A8. What happens when you double-click an app?

This one action touches almost every job the kernel does. Notice how many layers take part.

```mermaid
sequenceDiagram
    participant U as You
    participant D as Desktop
    participant K as Kernel
    participant F as Filesystem
    participant G as Graphics stack
    U->>D: double-click
    D->>K: create a process for this program
    K->>F: find and read the program file
    F-->>K: program bytes from the disk
    K->>K: give it private memory and a first thread
    K->>K: scheduler gives the thread a turn on a CPU
    K->>G: app asks to open a window
    G-->>U: window appears on the screen
    U->>G: you move the mouse or type
    G->>K: input arrives as an interrupt, then an event
    K-->>D: event delivered to the right app
```

*Notice that* my kernel can do exactly two of these steps in some form: react to input through an interrupt, and write pixels (characters) to the screen. Everything else in this diagram is missing from it.

## A9. Mini glossary

| Term | Meaning |
|---|---|
| **Kernel** | The privileged core of the OS |
| **Process** | A running program with its own private memory |
| **Thread** | One flow of execution inside a process; the unit the scheduler runs |
| **Scheduler** | Code that picks which thread runs next |
| **System call** | A controlled request from an app to the kernel |
| **Driver** | Kernel-side code that talks to one kind of device |
| **Interrupt** | A hardware signal that makes the CPU run a handler right now |
| **Virtual memory** | Each process sees its own private address space, mapped to real RAM by the hardware |
| **Page** | A fixed-size chunk of memory (commonly 4 KiB) that virtual memory moves and protects as a unit |
| **Filesystem** | The format that turns a disk into named files and folders |
| **Bootloader** | The small program that loads the kernel |
| **Firmware** | Software stored on the machine itself that starts it up (BIOS or UEFI) |
| **Hypervisor** | Software that runs whole virtual machines, each with its own OS |
| **Userland** | Everything that is not the kernel: shells, libraries, apps |
| **Monolithic and microkernel** | Two designs: most services inside the kernel, or only a tiny core with services outside |

## A10. Check yourself (beginner)

> [!question] Why does an app call the kernel instead of the disk directly?
> So that the kernel can check permissions, share the disk fairly, and keep one buggy app from corrupting everything.

> [!question] Is Linux an operating system?
> Strictly, it is the kernel. Distributions such as Ubuntu bundle the kernel with the rest of the OS.

> [!question] My kernel is under 9 KB. Is it an OS?
> It is a kernel: it boots, handles hardware events and talks to a screen and keyboard. It is not a complete general-purpose OS because it cannot run other programs.

---

# Part B: The mid-level guide

Part B assumes you can read C, know what a pointer and a process are, and have used a terminal. The goal is a mental map of how real systems work and where my kernel sits on it.

## B1. Kernel architectures

Operating systems differ most in **how much code runs in kernel mode**.

```mermaid
flowchart TD
    subgraph MONO["Monolithic: Linux"]
        direction TB
        M1["`Scheduler, memory, filesystems,
        network stack, drivers
        all in one kernel address space`"]
    end
    subgraph MICRO["Microkernel: Minix, seL4, QNX"]
        direction TB
        U1["`Tiny kernel:
        scheduling, IPC, basic memory`"]
        U2["`Drivers and filesystems
        run as separate user-mode servers`"]
        U2 --> U1
    end
    subgraph HYB["Hybrid: Windows NT, macOS XNU"]
        direction TB
        H1["`Microkernel-inspired structure,
        but many services still
        run in kernel mode for speed`"]
    end
```

| | Monolithic | Microkernel | Hybrid |
|---|---|---|---|
| Example | Linux | Minix, QNX, seL4 | Windows NT, macOS (XNU = Mach + BSD) |
| Speed | Fast: function calls inside the kernel | Slower: message passing between servers | Between the two |
| Fault isolation | Weak: a buggy driver can crash the kernel | Strong: a crashed driver restarts | Medium |
| Complexity | One large codebase | Small core, many cooperating parts | Layered |

**Where mine fits:** it is a tiny monolithic kernel, because the screen driver, keyboard driver and shell all live in one binary at the same privilege level. Note that Linux is monolithic but supports **loadable modules** (drivers added at runtime), and that "hybrid" is partly a marketing term. Real systems blend ideas.

## B2. The modern boot chain

My kernel uses the 1980s **BIOS** path. Modern machines use **UEFI**.

```mermaid
flowchart TD
    subgraph MINE["My kernel (legacy BIOS)"]
        direction TB
        A1["BIOS"] --> A2["`512-byte boot sector
        at 0x7C00`"] --> A3["`Kernel binary
        loaded by int 0x13`"]
    end
    subgraph LIN["Linux on a PC (UEFI)"]
        direction TB
        B1["UEFI firmware"] --> B2["`Bootloader
        GRUB or systemd-boot`"] --> B3["`Kernel +
        initramfs`"] --> B4["`init / systemd
        starts services`"]
    end
    subgraph WIN["Windows on a PC (UEFI)"]
        direction TB
        C1["UEFI firmware"] --> C2["Windows Boot Manager"] --> C3["`winload.efi
        loads the kernel`"] --> C4["`ntoskrnl.exe
        then session manager`"]
    end
    subgraph MAC["macOS on Apple silicon"]
        direction TB
        D1["Boot ROM"] --> D5["LLB"] --> D2["iBoot"] --> D3["`XNU kernel
        (Boot Kernel Collection)`"] --> D4["launchd"]
    end
```

Key differences:

- **Firmware.** BIOS runs in 16-bit real mode and offers `int 0x10` and `int 0x13` services. UEFI starts the CPU in 64-bit mode, understands filesystems, and loads bootloaders as normal executable files. Emulators like QEMU still ship a BIOS, which is why my boot sector runs.
- **Bootloader.** I wrote a 512-byte loader that blindly reads 16 sectors. Real bootloaders parse filesystems, show menus, load the kernel plus a **ramdisk** (initramfs) holding early drivers, and pass the kernel a **memory map** and command line.
- **Trust.** Secure Boot (PCs) and the Apple silicon boot chain verify a cryptographic signature at each step. My boot sector trusts whatever bytes are on disk.
- **First process.** After the kernel starts, it launches one user process: `systemd` or another `init` on Linux, the session manager on Windows, `launchd` on macOS. All other processes descend from it. Mine has no user processes.

## B3. The CPU's privilege model

Real kernels depend on the CPU to **enforce** the rules.

| Concept | x86 name | What it does | Mine |
|---|---|---|---|
| Privilege levels | Rings 0–3 (ring 0 = kernel, ring 3 = apps; most OSes skip 1 and 2) | Apps cannot run privileged instructions or touch kernel memory | Only ring 0 is used |
| Memory protection | Paging with permission bits | Per-page read/write/execute and user/supervisor flags | Paging is off |
| Entering the kernel | Interrupts, exceptions, `syscall` | The only controlled way from ring 3 into ring 0 | Interrupts only |
| Descriptor tables | GDT, IDT | Define segments and interrupt handlers | I built both |

ARM (including Apple silicon) uses the same idea with different names: exception levels EL0 for apps and EL1 for the kernel.

In 64-bit mode the GDT still exists but segmentation is mostly vestigial: the segments are flat and **paging** does the real protection work. So my lesson 09 GDT is still a real part of every x86 boot, just a much smaller part than it was in 1990.

## B4. Interrupts: mine versus real systems

This is the area where my kernel is closest to the real thing. When I press a key:

```mermaid
sequenceDiagram
    participant KB as Keyboard
    participant PIC as PIC
    participant CPU as CPU
    participant IDT as IDT entry 33
    participant H as keyboard_callback
    KB->>PIC: key pressed (IRQ1)
    PIC->>CPU: interrupt, remapped to vector 33
    CPU->>IDT: look up handler
    IDT->>H: run handler, read port 0x60
    H-->>CPU: send EOI to PIC, return with iret
```

Modern systems follow the same pattern with newer parts:

| My kernel | Modern equivalent |
|---|---|
| 8259 **PIC**, remapped to vectors 32–47 | **APIC** (local APIC per core plus I/O APIC), and **MSI/MSI-X** for PCIe devices; supports many cores |
| **PIT** timer on IRQ0 | Local APIC timer, TSC deadline, HPET |
| PS/2 keyboard at port `0x60` | USB HID (keyboard on a USB bus, handled by a USB host controller driver) |
| One handler runs to completion | Split into a short **top half** and deferred work (**bottom half**, softirq, DPC on Windows) so interrupts stay fast |
| Interrupts on one core | Interrupts routed and balanced across cores |

## B5. System calls: how apps ask the kernel

My shell runs inside the kernel, so there is no system call. In a real OS an app does something like this to read a file:

```mermaid
sequenceDiagram
    participant App as App (ring 3)
    participant Lib as C library
    participant CPU as CPU
    participant K as Kernel (ring 0)
    participant D as Disk driver
    App->>Lib: read(fd, buf, n)
    Lib->>CPU: put syscall number in a register, run syscall
    CPU->>K: switch to ring 0, jump to the kernel entry point
    K->>K: check arguments and permissions
    K->>D: request data from disk (or from the page cache)
    D-->>K: data ready
    K-->>CPU: return to ring 3
    CPU-->>App: read returns n bytes
```

| | Linux | Windows | macOS |
|---|---|---|---|
| Public API | POSIX and the C library; the syscall list is stable | The **Win32 API**; raw syscalls are undocumented and can change | POSIX plus Apple frameworks |
| Entry | `syscall` instruction | App calls `ntdll.dll`, which does the syscall | BSD syscalls and Mach traps |

> [!note] Why Windows hides its syscalls
> Windows treats the Win32 API (in DLLs) as the stable contract and the raw syscall numbers as internal. Linux treats the syscall numbers themselves as a permanent promise to apps, which is why old Linux binaries still run.

## B6. Memory: flat versus virtual

My kernel uses physical addresses directly. `kmalloc` hands out memory from `0x10000` upward and never takes it back.

```mermaid
flowchart LR
    subgraph MINE["My kernel"]
        direction TB
        P1["`Kernel code, data, heap, VGA memory
        all at real physical addresses`"]
    end
    subgraph REAL["Modern OS"]
        direction TB
        V1["`Process A
        sees 0 to N`"] --> PT1["Page table A"]
        V2["`Process B
        sees 0 to N`"] --> PT2["Page table B"]
        PT1 --> RAM["Physical RAM"]
        PT2 --> RAM
        PT1 -.-> DISK["`Swap or
        pagefile`"]
    end
```

**Virtual memory** gives each process its own address space. The CPU's memory management unit (MMU) translates every address using page tables the kernel maintains (typically 4 KiB pages). This buys four things:

1. **Isolation.** Process A cannot even name an address in process B.
2. **Overcommit and swap.** More memory can be promised than physically exists, with cold pages moved to disk.
3. **Shared memory.** Two processes can map the same physical page, which is how shared libraries are loaded once.
4. **Fine permissions.** A page can be read-only or non-executable, which blocks whole classes of attacks.

Allocation is also much richer. Mine is a bump pointer.

Linux layers a **buddy allocator** (whole pages) under a **slab allocator** (small kernel objects), and user programs get `malloc` built on `brk` and `mmap`. All of them can free memory.

## B7. Processes and scheduling

A **process** is a running program with its own address space, file handles and threads. A **scheduler** decides which thread runs on which core next.

```mermaid
stateDiagram-v2
    [*] --> Ready: created
    Ready --> Running: scheduler picks it
    Running --> Ready: timer interrupt, time slice used up
    Running --> Blocked: waits for disk, key or network
    Blocked --> Ready: event arrives
    Running --> [*]: exits
```

The **timer interrupt** is the engine of this. My lesson 20 timer fires a handler that prints a tick count. In a real kernel the same hardware event triggers the scheduler: it saves the current thread's registers, picks another thread and restores its registers (a **context switch**), which is what makes many programs appear to run at once on one core.

| | Linux | Windows | macOS |
|---|---|---|---|
| Scheduler | EEVDF (since Linux 6.6; previously CFS) | Priority-based, preemptive: priorities 0 to 31, dynamic boosts for priorities 0 to 15 only | Mach scheduler (in the XNU kernel) with quality-of-service classes (approx.) |
| Unit of scheduling | Thread (called a task) | Thread | Thread |

Schedulers are tuned in almost every release, so treat these names as a snapshot, not a permanent fact.

## B8. Drivers and filesystems

| | Mine | Linux | Windows | macOS |
|---|---|---|---|---|
| Driver model | Hand-coded functions in the kernel | In-kernel modules (`.ko`), plus the device model and sysfs | WDM and WDF; many drivers can run in user mode (UMDF) | **DriverKit** runs drivers in user space; Apple says kernel extensions are "no longer recommended" |
| Main filesystems | None | ext4, XFS, Btrfs, and many more | NTFS (also ReFS, exFAT) | APFS |
| Graphics | Text at `0xB8000` | DRM/KMS, Mesa, Vulkan | WDDM, DirectX | Metal |

The trend in all three is **moving drivers out of the kernel** because drivers cause most crashes and security bugs. That is the microkernel idea returning in practical form.

## B9. Security

| Mechanism | Purpose | Mine |
|---|---|---|
| User/kernel split | Contain app bugs | No |
| Users and permissions | Who may open which file | No |
| ASLR and NX pages | Make memory-corruption exploits harder | No |
| Sandboxing | Linux namespaces/seccomp, Windows AppContainer, macOS App Sandbox | No |
| Secure Boot and code signing | Only trusted code starts | No |
| Disk encryption | BitLocker, FileVault, LUKS | No |

My kernel sets `-fno-stack-protector` in the Makefile because the stack-protector runtime would need support code that does not exist in a freestanding kernel. Real kernels build it in.

## B10. Mapping every lesson to its real-world counterpart

| Lessons | What I built | What the real OS does instead |
|---|---|---|
| 01–07 | 512-byte BIOS boot sector, disk load | UEFI plus a full bootloader (GRUB, Windows Boot Manager, iBoot) |
| 08–10 | VGA text, GDT, enter 32-bit protected mode | UEFI starts in 64-bit; the GDT is minimal and paging provides protection |
| 11–14 | Cross-compiler, freestanding C kernel | Same idea: kernels are built freestanding, with their own toolchains and build systems (Kbuild, WDK, Xcode) |
| 15–17 | VGA ports and text scrolling | A framebuffer plus a GPU driver; text is drawn by a font renderer |
| 18–19 | IDT, ISRs, remapped PIC | IDT plus APIC |
| 20 | Timer and keyboard | APIC timer drives the scheduler; USB HID keyboards |
| 21 | In-kernel shell | A shell is a user program such as `bash`, `zsh` or PowerShell |
| 22 | Bump `kmalloc` | Page allocator, slab allocator, and a freeing `malloc` in user space |
| 23 | Freestanding fixes, `stdint` | The same hygiene in every kernel build |
| 24 | Toolchain note | Production kernels use GCC or Clang with large custom build systems |

## B11. Roadmap: how to close the gap

If you wanted to keep building, this order mirrors how teaching kernels such as xv6 are structured:

```mermaid
flowchart TD
    A["`1. Paging
    page tables, a page allocator`"] --> B["`2. A freeing allocator
    kmalloc with kfree`"]
    B --> C["`3. Processes
    context switch and a scheduler`"]
    C --> D["`4. User mode
    ring 3 plus syscalls`"]
    D --> E["`5. Filesystem
    block driver, then FAT or ext2`"]
    E --> F["`6. ELF loader
    run programs from disk`"]
    F --> G["`7. Optional
    64-bit long mode, UEFI, SMP, networking`"]
```

Where to learn each step:

- **[OSDev Wiki](https://wiki.osdev.org/)**: reference for nearly every hardware detail (GDT, IDT, APIC, paging).
- **[xv6-riscv](https://github.com/mit-pdos/xv6-riscv)** (included in this repo as the [`xv6-riscv/`](../xv6-riscv/) submodule) and its book: a small Unix-like teaching kernel with processes, a filesystem and user mode, used in MIT's 6.1810 course. Its kernel is about 6,600 lines (measured on the 2026-11-05 commit). It targets RISC-V, so run it in QEMU's RISC-V emulator.
- **[Operating Systems: Three Easy Pieces](https://pages.cs.wisc.edu/~remzi/OSTEP/)**: free textbook covering scheduling, virtual memory and filesystems; the current version is 1.10 (November 2023).
- **[Writing an OS in Rust](https://os.phil-opp.com/)** by Philipp Oppermann: a blog series that builds an x86-64 kernel in Rust, a good next step if you want to compare with this C kernel.
- **[Linux From Scratch](https://www.linuxfromscratch.org/lfs/)**: build a full Linux system by hand (LFS 13.1 was published 2026-09-01), which shows the userland that sits on top of a kernel.
- **Intel Software Developer's Manual, volume 3**: the authoritative reference on privilege levels, paging and interrupts.
- **Linux kernel source** (`kernel/`, `mm/`, `arch/x86/`): read the real thing once you know the vocabulary.

## B12. Check yourself (mid-level)

> [!question] Why do real kernels still have a GDT in 64-bit mode?
> The CPU architecture still requires segment descriptors to define code and data segments and the privilege level, even though they are set up flat. Protection between processes comes from paging instead.

> [!question] My timer handler prints a tick. What does a scheduler's timer handler do differently?
> It decides whether the running thread's time slice is over and, if so, performs a context switch to another thread. The hardware mechanism, an interrupt through the IDT, is the same as mine.

> [!question] Why is `kmalloc` in lesson 22 unsuitable for a real kernel?
> It never frees memory, it is not thread-safe, and it has no notion of page alignment or per-process memory.

> [!question] Which of my lessons does a hybrid kernel use that a pure microkernel would push out of the kernel?
> The driver code (screen and keyboard, lessons 16 and 20) would run as separate user-mode servers, and the kernel would only forward interrupts and messages.

## B13. Common misconceptions

| Misconception | Reality |
|---|---|
| "Linux, Windows and macOS are completely different" | They share the same foundations: privilege levels, paging, interrupts, syscalls, scheduling. They differ in structure, APIs and history. |
| "macOS is just Linux with a nice UI" | macOS descends from BSD Unix and Mach, not Linux. Both are Unix-like, so the shells feel similar, but the kernels are separate code. |
| "Windows is Linux's opposite" | Windows NT is a different design but solves the same problems. It has been 64-bit, preemptive and multi-user for decades. |
| "Writing an OS is mostly clever algorithms" | Most of the effort in real systems is hardware support, compatibility and security. |
| "My toy kernel is useless next to Linux" | The concepts are the same. Because the kernel is small, you can read all of it, which is not possible with Linux. |

---

# Part C: Deep dives, one OS at a time

This part collects researched facts about each real system.

Sources and confidence levels are in [[#C8. Sources and confidence]]. Where a source could not be checked, the fact is marked.

## C1. Linux in depth

| Fact | Value |
|---|---|
| First release | 17 September 1991 (version 0.01, 10,239 lines in 88 files) |
| Size today | Over 40 million total lines, more than half in drivers. Linux 7.2 was reported above 43 million. A `cloc` run on 7.0-rc1 counted about 29.6 million lines of actual code out of 39.2 million total |
| Biggest single driver | The AMD GPU driver at about 6 million lines, roughly 15% of the whole kernel (7.0) |
| Release rhythm | A two-week merge window, then weekly release candidates; a final release roughly every 2 to 3 months |
| Linux 7.1 (2026-06-14) | 15,849 non-merge changesets from 2,478 developers, 530 of them first-time |
| Scheduler | EEVDF, which replaced CFS in Linux 6.6 |
| Architectures | About 22 `arch/` directories in 7.1-rc2 (low-confidence count; x86 covers 32 and 64 bit) |
| Languages | C, plus Rust. Rust support merged in 6.1, and at the December 2025 Maintainers Summit it was declared no longer experimental |

**Where the code lives.** The source tree maps neatly onto the jobs of a kernel:

```mermaid
flowchart TD
    ROOT["`Linux source tree`"] --> ARCH["`arch/
    CPU-specific code:
    boot, syscall entry, paging`"]
    ROOT --> KERN["`kernel/
    scheduler, signals, core`"]
    ROOT --> MM["`mm/
    virtual memory, allocators`"]
    ROOT --> FS["`fs/
    VFS and filesystems`"]
    ROOT --> NET["`net/
    networking stack`"]
    ROOT --> DRV["`drivers/
    over half of all lines`"]
```

The directory list is standard knowledge; the size claims for `drivers/` come from Heise and a third-party analysis (low confidence for exact counts).

**Why drivers dominate.** Linux supports a huge range of hardware, and each device family needs code. That is why the driver share is so large: it is the cost of running everywhere from phones to supercomputers.

**Boot detail.** The kernel image on x86-64 is built as a PE/COFF executable (the **EFI stub**), so UEFI firmware can start it directly. In practice a bootloader such as GRUB or systemd-boot usually sits in between. The kernel then unpacks the **initramfs** (a small early filesystem with the drivers needed to find the real disk) and finally runs `init` as process 1.

**System calls.** The x86-64 syscall table lives in `arch/x86/entry/syscalls/syscall_64.tbl`, numbered from 0 (`read` is 0). The number of calls changes every version, so count the entries in the table of whatever version you use instead of trusting a figure from a blog. I counted the current `master` tree (version 7.4-rc6) myself: the file has 422 numbered entries, of which 386 belong to the 64-bit ABI (`common` or `64`) and 36 are the separate `x32` compatibility ABI (measured).

**Where Linux runs.**

| Domain | Figure | Source quality |
|---|---|---|
| Android phones | Android is about 72% of worldwide mobile OS share (StatCounter, November 2026), and Android runs on the Linux kernel | Good |
| Supercomputers | 100% of the TOP500 since November 2017 | Good for 2017 onward; not re-checked against the latest list |
| Websites | Linux is 61.7% of sites whose OS is known (W3Techs, August 2026) | Good, but measures websites, not all servers |
| "90% of the cloud" | Often quoted | Weak, skip |

**Android and the kernel.** Android's Generic Kernel Image moves vendor-specific hardware code out of the shared kernel into loadable modules. Before it, Google says phone vendors' out-of-tree changes could reach up to 50% of kernel code.

## C2. Windows NT in depth

| Fact | Value |
|---|---|
| Origin | Dave Cutler joined Microsoft in October 1988 after leading DEC's VMS; NT began as "NT OS/2" |
| First release | Windows NT 3.1, released to manufacturing in July 1993 (sources give 24, 26 or 27 July) |
| Kernel image | `ntoskrnl.exe` (executive plus kernel) with the hardware abstraction layer in `hal.dll` |
| Source size | No official figure. Wikipedia lists Windows XP at about 45 million lines, other sources say 35 to 40 million, and Windows 10 is commonly quoted at 50 to 55 million (one list says 80 million). A Microsoft Q&A answer says Microsoft has not disclosed a count. Treat all as rough |

**The layers.**

```mermaid
flowchart TD
    subgraph USER["User mode"]
        direction TB
        APP["Applications"] --> W32["`Win32 DLLs
        kernel32, user32`"]
        W32 --> NTD["`ntdll.dll
        system call stubs`"]
        CSRSS["csrss.exe"]
    end
    subgraph KERNEL["Kernel mode"]
        direction TB
        EXEC["`Executive:
        Object Manager, I/O Manager,
        Security Reference Monitor,
        memory and process management`"]
        KRN["`Kernel:
        scheduling, interrupts`"]
        DRVS["Device drivers"]
        HAL["`HAL
        hardware abstraction layer`"]
        EXEC --> KRN
        EXEC --> DRVS
        KRN --> HAL
        DRVS --> HAL
    end
    NTD --> EXEC
```

*Notice that* an app reaches the kernel only through `ntdll.dll`. Windows treats the Win32 API in DLLs as the public contract and the raw system call numbers as internal detail. (The names Memory Manager and Process Manager are standard NT executive components, but I did not find them in a fetched source.)

**A system call in Windows.** `CreateFile` in `kernel32` calls into `ntdll`, whose stub puts a service number in a register and runs the `syscall` instruction (`sysenter` on 32-bit x86). The kernel looks that number up in a service table (the SSDT) to find the routine. Service numbers differ between builds, which is a good reason that nobody should call them directly.

**Everything is an object.** The Object Manager hands out **handles** to kernel objects (files, processes, threads, events). That uniform handle idea is NT's counterpart to Linux's file descriptors.

**Boot on UEFI.**

```mermaid
flowchart TD
    A["UEFI firmware"] --> B["`bootmgfw.efi
    in the EFI System Partition`"]
    B --> C["`Boot Manager reads
    the boot configuration data`"]
    C --> D["winload.efi"]
    D --> E["`ntoskrnl.exe
    plus boot drivers`"]
    E --> F["smss.exe"]
    F --> G["`Session 0:
    csrss and wininit`"]
    F --> H["`Each user session:
    csrss and winlogon`"]
```

The step list comes from a Windows 7 era Microsoft article, so some details may differ on Windows 11. Microsoft's boot-configuration documentation gives the UEFI loader path as `\Windows\System32\Winload.efi`. Wikipedia also mentions a `\windows\system32\boot` location, which I could not find in any Microsoft page, so I do not rely on it.

**Scheduler.** Threads have priorities 0 to 31. Only the system's zero-page thread uses 0. The scheduler can temporarily boost threads with base priority 0 to 15 (for example after they finish waiting for input), but never the ones at 16 to 31. Foreground applications can receive longer time slices than background ones.

**Filesystems.**

| | NTFS | ReFS |
|---|---|---|
| Permissions | ACL-based, fine-grained | Same security model (as a modern Windows volume) |
| Extras | Compression, disk quotas, per-file encryption (EFS) | Always checksums metadata; file-data checksums (integrity streams) are not on by default; repair is possible on mirrored or parity Storage Spaces |
| Missing | n/a | No filesystem-level compression, encryption, transactions or quotas (per Microsoft's overview) |

**Drivers.** The old Windows Driver Model (WDM) is wrapped by the **Windows Driver Frameworks**: KMDF for kernel mode and UMDF for user mode. For graphics, **WDDM** splits drivers between user and kernel mode, adds a GPU scheduler and video memory manager (inside the `Dxgkrnl` component), and uses **TDR** (timeout detection and recovery) to reset a hung GPU instead of crashing the machine. WDDM 2.0 in Windows 10 added per-process GPU virtual address spaces.

**Windows 11 requirements.** A compatible 64-bit CPU with 2 or more cores at 1 GHz or faster, 4 GB RAM, 64 GB storage, UEFI with Secure Boot, TPM 2.0, DirectX 12 with a WDDM 2.0 driver, and a display of at least 9 inches at 720p.

**Windows on Arm.** The **Prism** emulator, introduced in Windows 11 24H2, translates x86 and x64 programs to Arm64 as they run. It covers user-mode code only, so drivers must be native Arm64.

**Is NT a "hybrid" kernel?** Microsoft's own papers describe NT as a "modified microkernel", but nearly all OS services run in kernel space, so critics call it effectively monolithic. Linus Torvalds is quoted as calling the label "just marketing" (a secondhand quote, so check the original). The microkernel versus monolithic argument itself dates back to the 1992 Tanenbaum-Torvalds debate.

## C3. macOS (XNU) in depth

| Fact | Value |
|---|---|
| Kernel | XNU, "X is Not Unix": Mach plus FreeBSD-derived BSD plus IOKit, running on x86-64 and ARM64 |
| Current version | macOS 27, marketed as "Golden Gate", released 2026-09-14 |
| Open source | Darwin and XNU are published by Apple (the `apple-oss-distributions` GitHub organisation, about 500 repositories) |
| Rosetta 2 | Apple says macOS 27 is the final release that supports Rosetta for Intel-only apps, with exceptions for older games |
| Intel Macs | macOS 27 requires Apple silicon. The last four Intel models on macOS 26 (Mac Pro 2019, 16-inch MacBook Pro 2019, 13-inch MacBook Pro 2020, 27-inch iMac 2020) do not get it, and are reported to keep receiving security updates for about two more years |

**Three layers in one kernel.** Apple's own documentation splits the work like this:

```mermaid
flowchart TD
    subgraph XNU["XNU kernel"]
        direction TB
        MACH["`Mach:
        scheduling, memory protection,
        message passing (IPC)`"]
        BSD["`BSD layer:
        filesystems, networking,
        system calls, process model, POSIX`"]
        IOK["`I/O Kit:
        driver framework in a
        restricted C++ subset`"]
    end
    DK["`DriverKit and system extensions
    run in user space`"] --> XNU
    LIBS["`Libraries and frameworks
    including Metal`"] --> XNU
```

**Boot chain on Apple silicon.** There is no BIOS or UEFI here. Each stage verifies the next with cryptographic signatures:

```mermaid
flowchart TD
    A["`Boot ROM
    immutable root of trust`"] --> B["`LLB
    verifies the LocalPolicy`"]
    B --> C["`iBoot
    loads firmware and kernel`"]
    C --> D["`Boot Kernel Collection
    plus optional Auxiliary Kernel Collection`"]
    D --> E["XNU starts"]
    E --> F["`launchd
    always process 1`"]
```

If verification fails at any step, the machine falls back to recoveryOS. iBoot also verifies the signed system volume.

**Boot chain on Intel Macs (now discontinued).** Apple's Platform Security guide describes two cases:

- **With a T2 chip:** the T2's own Boot ROM starts first. The Intel CPU then fetches UEFI firmware that the T2 has already verified, the firmware checks the signature of `boot.efi`, and `boot.efi` checks a file called `immutablekernel` (the set of kernel extensions needed to boot).
- **Without a T2:** there is no verified boot. UEFI firmware loads `boot.efi` from the filesystem unverified, and it loads the kernel (`prelinkedkernel`) unverified too. That is why Apple moved the firmware's root of trust into the T2.

**launchd.** It is the first process and replaces older init-style daemons. It starts services from property-list files, on demand, registering their sockets first so clients can connect before the service is running.

**Protection.** **System Integrity Protection (SIP)** limits even the root user: Apple says it protects `/System`, `/usr`, `/bin`, `/sbin`, `/var` and the built-in apps from modification by potentially malicious software.

**Drivers.** Apple says kernel extensions are "no longer recommended" because they risk system reliability. The replacements are **system extensions** and **DriverKit**, which run in user space with minimal privileges. On Apple silicon, any remaining kexts load through the Auxiliary Kernel Collection under a signed policy.

**Memory and graphics.** Apple silicon uses **unified memory**: the CPU and GPU draw on one pool of RAM, with no copy over a PCIe bus. Sharing is physical only: each device still gets its own mappings. Graphics and compute go through **Metal**, Apple's own API, instead of OpenGL or Vulkan.

**System calls.** The BSD layer provides POSIX-style calls. Mach adds message passing for communication between processes. (The shorthand "Mach traps" is common but I did not find it in Apple's own documentation.)

## C4. The same ideas, three vocabularies

| Concept | Linux | Windows NT | macOS (XNU) |
|---|---|---|---|
| Handle to a resource | File descriptor | Handle to a kernel object | File descriptor, plus Mach ports |
| Start a program | `fork` then `exec` | `CreateProcess` | `fork`, `exec`, or `posix_spawn` |
| First process | `init` (often systemd) | `smss.exe`, then `wininit` and `winlogon` | `launchd` |
| Dynamic code | Shared objects (`.so`) | DLLs | Dylibs and frameworks |
| Executable format | ELF | PE | Mach-O |
| Central configuration | Files in `/etc`, and sysfs | The registry | Property-list files |
| Kernel module | `.ko` loadable module | `.sys` driver | Kernel extension (discouraged), system extension |
| Graphics API | Vulkan, OpenGL (Mesa) | DirectX | Metal |
| Default filesystem | ext4 and many others | NTFS | APFS |

These rows are general knowledge (not individually researched), but they are stable features of each system.

## C5. Virtualization, containers and WSL

A **hypervisor** runs complete guest operating systems. A **container** shares one kernel but isolates processes. Windows Subsystem for Linux shows both ideas side by side:

```mermaid
flowchart TD
    subgraph W1["WSL 1"]
        direction TB
        L1["Linux program"] --> T1["`Translation layer:
        Linux calls become NT calls`"] --> N1["NT kernel"]
    end
    subgraph W2["WSL 2"]
        direction TB
        L2["Linux program"] --> K2["`Real Linux kernel
        in a lightweight VM`"] --> H2["`Windows
        with its hypervisor`"]
    end
```

- **WSL 1** translates Linux system calls into NT kernel calls.
- **WSL 2** runs an actual Linux kernel in a managed lightweight virtual machine. Microsoft builds that kernel from the latest stable kernel.org branch. It has full syscall compatibility, but file access across the Windows/Linux boundary is faster in WSL 1.

*Notice that* Microsoft chose to ship a second kernel inside Windows instead of perfecting a translation layer. That is a measure of how large the compatibility surface of Linux is.

## C6. Other operating-system families

| System | What it is | Notes |
|---|---|---|
| **Android** | Linux kernel plus the ART runtime, plus a hardware abstraction layer | Same kernel family as Linux servers, very different userland |
| **iOS and iPadOS** | Apple's phone and tablet systems | Apple's security guide says the boot chain loads "the iOS or iPadOS kernel"; that they use XNU is common knowledge but not sourced here |
| **FreeBSD** | A complete BSD Unix | Known for OpenZFS, jails and the bhyve hypervisor; latest production release 15.1 (15.2 in release-candidate state on 2026-12-06) |
| **OpenBSD** | BSD focused on security | Release 8.0 on 2026-10-20 |
| **FreeRTOS** | A tiny real-time kernel for microcontrollers | MIT license; 40+ architectures; long-term support maintained by AWS |
| **Zephyr** | Open-source real-time OS | Apache 2.0 license; over 1,000 supported boards |
| **seL4** | A high-assurance microkernel | Comes with a comprehensive formal verification; the proofs' exact scope is not stated on its About page |
| **Minix 3** | A very small microkernel with services as user-mode processes | The system that inspired Linux's early design debates |
| **Fuchsia** | Google's OS built on the Zircon kernel | Zircon provides syscalls for processes, threads, virtual memory and IPC |
| **Redox** | A Unix-like, microkernel-based OS written mostly in Rust, first published 20 April 2015 | MIT license; drivers and subsystems run as user-space processes so a failing driver can restart; described as pre-stable |

*Notice that* "operating system" covers a wide range. A real-time kernel for a thermostat and Linux on a supercomputer share the same vocabulary but have almost nothing else in common. My toy kernel is closest in spirit to the small embedded end.

## C7. Where things are heading

- **Rust in the kernel.** Linux merged Rust support in 6.1. At the December 2025 Maintainers Summit the consensus was that the experiment is over and Rust is a core part of the kernel; the amount of Rust code reportedly grew about fivefold in a year. Some build configurations remain experimental.
- **Drivers leaving the kernel.** DriverKit on macOS and UMDF on Windows both push drivers into user space. This is the microkernel idea returning, because drivers cause a large share of crashes and security holes.
- **Everything is Arm too.** Apple silicon is Arm64, and Windows 11 has Arm64 support with the Prism emulator. Linux already runs on both families.
- **Tighter boot trust.** Secure Boot and TPM 2.0 on Windows 11, signed system volumes on macOS, and the verified boot chain on Apple silicon all aim at the same goal as my lesson 10: control exactly which code gets to run first.
- **Compatibility layers shrinking.** Rosetta 2 is being phased out, while Windows invests in Prism. Each vendor decides how long to carry old software.

## C8. Sources and confidence

All research was done on 2026-12-08 by reading web pages and search results. A search excerpt is weaker evidence than a full page, so treat "reported" as "someone credible wrote it", not "I audited it".

| Topic | Source | Confidence |
|---|---|---|
| Linux size above 40M and driver share | Heise (heise.de/-10256571) | Medium |
| Linux 7.0-rc1 size, `cloc` count, AMD GPU driver | Phoronix (phoronix.com/news/AMD-Six-Million-Lines-Linux-7.0) | Medium |
| Linux 7.2 above 43M | Phoronix headline, Linux Magazine headline (page body not read) | Medium |
| Linux 7.0 and 7.1 contributors | LWN (lwn.net/Articles/1064670, 1077425) | High |
| Release cadence | kernel.org docs, process/2.Process | High |
| EEVDF in 6.6 | kernel.org scheduler docs; Linux Magazine | High |
| EFI stub | kernel.org admin guide, efi-stub | High |
| Linux 0.01 size | Linux Foundation history report via How-To Geek; 9,877 lines C and assembly per another source | Medium |
| Rust for Linux | LWN (Articles/1049831, 1050174) | High |
| Android share, GKI | StatCounter (November 2026); Android Open Source Project docs | High |
| TOP500 | Linux Foundation blog | Medium (not re-checked for latest list) |
| NT architecture and syscalls | University slides (Cambridge, FSU); Microsoft Learn | Medium (older material) |
| NT boot sequence | Microsoft TechNet wiki, Windows 7 article | Medium (verify for Windows 11) |
| NT scheduler priorities | Microsoft Learn, scheduling priorities and priority boosts | High |
| NTFS and ReFS | Microsoft Learn | High (journaling is only weakly sourced) |
| WDF and WDDM | Microsoft Learn | High (driver framework version numbers not confirmed) |
| Windows source size | Wikipedia, Microsoft Q&A, press | Low |
| Windows 11 requirements | Microsoft Support and Learn | High |
| Prism | Microsoft Learn, Arm app emulation | High |
| WSL 1 versus 2 | Microsoft Learn | High |
| XNU structure | Apple documentation and the `apple-oss-distributions` GitHub repository | High |
| Apple silicon boot, SIP, kexts | Apple Platform Security guide and support pages | High |
| macOS 27 and Rosetta | MacRumors; Apple developer news | Medium (macOS 27 release-notes page not readable) |
| Other OS families | Project home pages; Redox book and Wikipedia | Medium |
| Intel Mac boot chain | Apple Platform Security guide, boot process for Intel Macs | High |
| macOS 27 drops Intel Macs | TechRadar, Engadget, 9to5Mac, MacRumors, Tom's Guide and others agree | High (Apple's own release notes page was not readable) |
| Linux x86-64 syscall count | Counted from `arch/x86/entry/syscalls/syscall_64.tbl` on `master` (7.4-rc6) | High for that version only |
| `winload.efi` path | Microsoft Learn BCD documentation | Medium |
| xv6-riscv line count | Measured with `wc -l` on a shallow clone, commit of 2026-11-05: 6,613 kernel lines, 5,632 user-program lines, 12,200 total. That clone is now the `xv6-riscv/` submodule of this repo | High |
| xv6, OSTEP, LFS, Phil Opp | Project pages | High |

Still open: Apple's own macOS 27 release-notes page could not be read (the Intel cutoff rests on press reports that agree with each other), Redox's current release state was not checked, the exact Apple silicon cutoff for macOS 27 differs slightly between sources, and the Linux syscall count changes with every release.

---

## Summary

| | My kernel | Linux | Windows | macOS |
|---|---|---|---|---|
| Design | Tiny monolithic | Monolithic with modules | Hybrid (NT) | Hybrid (XNU) |
| Processes | None | Yes | Yes | Yes |
| Virtual memory | No | Yes | Yes | Yes |
| User mode | No | Yes | Yes | Yes |
| Filesystem | None | Many | NTFS and others | APFS |
| Size | 1,453 lines (measured) | Over 43 million total lines (Linux 7.2, reported) | Not published; unofficial 35 to 55 million (unreliable) | Not fully published |
| Boot | Legacy BIOS | UEFI, bootloader or EFI stub, initramfs, init | UEFI, `bootmgfw.efi`, `winload.efi`, `ntoskrnl.exe` | Boot ROM, LLB, iBoot, XNU, launchd |
| Scheduler | None | EEVDF (since 6.6) | Priorities 0 to 31 | Mach scheduler |
| Best for | Learning how it works | Servers, embedded, Android | Desktop compatibility | Apple hardware |

Everything real operating systems do is built on top of the foundation you just built: a boot chain, the CPU's modes, tables that route interrupts, and drivers that talk to hardware. What the real ones add is scale, safety and decades of hardware support.

Back to the lesson-by-lesson notes: [[NOTES]].
