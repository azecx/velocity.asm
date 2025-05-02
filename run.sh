nasm -f elf64 -o velocity.o velocity.asm
ld -o velocity velocity.o
./velocity