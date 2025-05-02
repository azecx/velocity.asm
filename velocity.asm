; refer to https://www.chromium.org/chromium-os/developer-library/reference/linux-constants/syscalls/

SYS_SOCKET equ 41
SYS_CONNECT equ 42
SYS_SEND equ 44
SYS_CLOSE equ 3
SYS_EXIT equ 60
SYS_RECVFROM equ 45
SYS_WRITE equ 1
SYS_READ equ 0
SYS_POLL equ 7

STDIN equ 0
STDOUT equ 1

section .data
sockaddr_in:
    dw 2 ; AF_INET
    dw 0x8813 ;port 5000
    dd 0x0100007F ; 127.0.0.1
    times 8 db 0

msg_prefix db "MSG"
msg_label  db "Message recieved!", 10
msg_len    equ $ - msg_label

section .bss
receive resb 4096
input   resb 4096
pollfds resb 16

section .text
global _start
_start:
    mov rax, SYS_SOCKET
    mov rdi, 2
    mov rsi, 1
    mov rdx, 0
    syscall
    mov r12, rax

    mov rax, SYS_CONNECT
    mov rdi, r12
    mov rsi, sockaddr_in
    mov rdx, 16
    syscall

.poll_loop:
    mov dword [pollfds], STDIN
    mov word  [pollfds+4], 1
    mov word  [pollfds+6], 0

    mov dword [pollfds+8], r12d
    mov word  [pollfds+12], 1
    mov word  [pollfds+14], 0

    mov rax, SYS_POLL
    lea rdi, [pollfds]
    mov rsi, 2
    mov rdx, -1
    syscall

    movzx rax, word [pollfds+6]
    test rax, 1
    jz .check_socket

    mov rax, SYS_READ
    mov rdi, STDIN
    mov rsi, input
    mov rdx, 4096
    syscall
    cmp rax, 0
    je exit
    mov rcx, rax

    mov rax, SYS_SEND
    mov rdi, r12
    mov rsi, input
    mov rdx, rcx
    mov r10, 0
    syscall

.check_socket:
    movzx rax, word [pollfds+14]
    test rax, 1
    jz .poll_loop

    mov rax, SYS_RECVFROM
    mov rdi, r12
    mov rsi, receive
    mov rdx, 4096
    mov r10, 0
    mov r8, 0
    mov r9, 0
    syscall
    mov rcx, rax

    ; TODO: more dynamic prefix checking for a command system supporting multiple different.
    mov al, byte [receive]
    cmp al, byte [msg_prefix]
    jne .print_recv
    mov al, byte [receive+1]
    cmp al, byte [msg_prefix+1]
    jne .print_recv
    mov al, byte [receive+2]
    cmp al, byte [msg_prefix+2]
    jne .print_recv

    call _handle_msg
    jmp .poll_loop

.print_recv:
    mov rdx, rcx
    mov rax, SYS_WRITE
    mov rdi, STDOUT
    mov rsi, receive
    syscall
    jmp .poll_loop

_handle_msg:
    ; TODO: proper string manipulation for it to print <USERNAME> :MESSAGE
    mov rax, SYS_WRITE
    mov rdi, STDOUT
    mov rsi, msg_label
    mov rdx, msg_len
    syscall
    ret

exit:
    mov rax, SYS_EXIT
    xor rdi, rdi
    syscall
