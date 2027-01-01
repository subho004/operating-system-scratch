# $@ = target file
# $< = first dependency
# $^ = all dependencies
#
# On this Mac: use i686-elf-* (Homebrew) where the tutorial says i386-elf-*

# First rule is the one executed when no parameters are fed to Make
all: run

kernel.bin: kernel_entry.o kernel.o
	i686-elf-ld -o $@ -Ttext 0x1000 $^ --oformat binary

kernel_entry.o: kernel_entry.asm
	nasm $< -f elf32 -o $@

kernel.o: kernel.c
	i686-elf-gcc -ffreestanding -c $< -o $@

# Rule to disassemble the kernel - may be useful to debug
kernel.dis: kernel.bin
	ndisasm -b 32 $< > $@

bootsect.bin: bootsect.asm
	nasm $< -f bin -o $@

os-image.bin: bootsect.bin kernel.bin
	cat $^ > $@

run: os-image.bin
	qemu-system-x86_64 -drive format=raw,file=$<,if=floppy

# Lesson 14 lives in a subfolder — use that for gdb
debug:
	@echo "Run from 14-checkpoint:  cd 14-checkpoint && make debug"
	@$(MAKE) -C 14-checkpoint debug

clean:
	rm -f bootsect.bin kernel.bin kernel.o kernel_entry.o os-image.bin kernel.dis
