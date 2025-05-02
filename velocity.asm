; refer to https://www.chromium.org/chromium-os/developer-library/reference/linux-constants/syscalls/

SYS_SOCKET    equ 41
SYS_CONNECT   equ 42
SYS_SEND      equ 44
SYS_CLOSE     equ 3
SYS_EXIT      equ 60
SYS_RECVFROM  equ 45
SYS_WRITE     equ 1
SYS_READ      equ 0
SYS_POLL      equ 7

STDIN         equ 0
STDOUT        equ 1

section .data
sockaddr_in:
    dw 2 ;inet family stuff
    dw 0x8813 ;port 5000
    dd 0x0100007F ; 127.0.0.1
    times 8 db 0 

section .bss
receive    resb 1024
input      resb 1024
pollfds    resb 16

section .text
global _start
_start:
    ;create the socket
    mov rax, SYS_SOCKET
    mov rdi, 2
    mov rsi, 1
    mov rdx, 0
    syscall
    mov r12, rax

    ;connect the socket
    mov rax, SYS_CONNECT
    mov rdi, r12
    mov rsi, sockaddr_in
    mov rdx, 16
    syscall

; main poll loop stuff
.poll_loop:
    ;fucking witchcraft poll shit (idk what's going on but it works, thanks stackoverflow.com)
    mov dword [pollfds], STDIN
    mov word [pollfds+4],  1
    mov word [pollfds+6],  0

    mov dword [pollfds+8], r12d
    mov word [pollfds+12], 1
    mov word [pollfds+14], 0

    mov rax, SYS_POLL
    lea rdi, [pollfds]
    mov rsi, 2
    mov rdx, -1
    syscall

    ; if server sent smth, print that
    movzx rax, word [pollfds+6]
    test rax, 1
    jz .check_socket

    ;read input
    mov rax, SYS_READ
    mov rdi, STDIN
    mov rsi, input
    mov rdx, 1024
    syscall
    cmp rax, 0
    je  .exit
    mov rcx, rax

    ;send input
    mov rax, SYS_SEND
    mov rdi, r12
    mov rsi, input
    mov rdx, rcx
    mov r10, 0
    syscall

.check_socket:
    movzx   rax, word [pollfds+14]
    test    rax, 1
    jz      .poll_loop

    ;get what server sent
    mov rax, SYS_RECVFROM
    mov rdi, r12
    mov rsi, receive
    mov rdx, 1024
    mov r10, 0
    mov r8,  0
    mov r9,  0
    syscall
    
    ;print what server sent
    mov rdx, rax
    mov rax, SYS_WRITE
    mov rdi, STDOUT
    mov rsi, receive
    syscall
    jmp .poll_loop

.exit:
    mov rax, SYS_EXIT
    xor rdi, rdi
    syscall