# Lessons 14–23 — checkpoint tree (fixes: freestanding, stdint, ISR ABI)
# On this Mac: Homebrew i686-elf-gcc / i386-elf-gdb (tutorial used i386-elf-*)

C_SOURCES = $(wildcard kernel/*.c drivers/*.c cpu/*.c libc/*.c)
HEADERS = $(wildcard kernel/*.h drivers/*.h cpu/*.h libc/*.h)
OBJ = ${C_SOURCES:.c=.o} cpu/interrupt.o

CC = i686-elf-gcc
LD = i686-elf-ld
GDB = i386-elf-gdb

# Lesson 23: freestanding; allow stdint/stddef; no -nostdlib/-nostdinc.
# Skip -m32 (i686-elf is already 32-bit). Keep -fno-stack-protector for bare metal.
CFLAGS = -g -ffreestanding -Wall -Wextra -fno-exceptions -fno-stack-protector

# First rule is run by default
os-image.bin: boot/bootsect.bin kernel.bin
	cat $^ > os-image.bin
	# bootsect asks disk_load for 16 sectors; pad so the read succeeds
	@python3 -c "p='os-image.bin'; n=512+16*512; import os; os.truncate(p, max(os.path.getsize(p), n))"

# '--oformat binary' strips symbols; kernel.elf keeps them for gdb
kernel.bin: boot/kernel_entry.o ${OBJ}
	${LD} -o $@ -Ttext 0x1000 $^ --oformat binary

kernel.elf: boot/kernel_entry.o ${OBJ}
	${LD} -o $@ -Ttext 0x1000 $^

run: os-image.bin
	qemu-system-x86_64 -drive format=raw,file=os-image.bin,if=floppy

# QEMU gdb stub on :1234; -S waits until gdb continues
debug: os-image.bin kernel.elf
	qemu-system-x86_64 -s -S -drive format=raw,file=os-image.bin,if=floppy &
	${GDB} -ex "target remote localhost:1234" -ex "symbol-file kernel.elf"

%.o: %.c ${HEADERS}
	${CC} ${CFLAGS} -c $< -o $@

%.o: %.asm
	nasm $< -f elf32 -o $@

%.bin: %.asm
	nasm $< -f bin -o $@

clean:
	rm -rf *.bin *.dis *.o os-image.bin *.elf
	rm -rf kernel/*.o boot/*.bin boot/*.o drivers/*.o cpu/*.o libc/*.o
