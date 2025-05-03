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
newline db 0x0A

section .bss
receive resb 4096
input   resb 4096
pollfds resb 16

section .text
global _start
_start:
    ;create socket
    mov rax, SYS_SOCKET
    mov rdi, 2
    mov rsi, 1
    mov rdx, 0
    syscall
    mov r12, rax

    ;connect socket
    mov rax, SYS_CONNECT
    mov rdi, r12
    mov rsi, sockaddr_in
    mov rdx, 16
    syscall

;main sync loop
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

    ;check socket for recieve buffer
    movzx rax, word [pollfds+6]
    test rax, 1
    jz .check_socket

    ;check for input
    mov rax, SYS_READ
    mov rdi, STDIN
    mov rsi, input
    mov rdx, 4096
    syscall
    cmp rax, 0
    je exit
    mov rcx, rax

    ;send input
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

    xor rdi, rdi
.clear_buf:
    mov qword [receive + rdi], 0
    add rdi, 8
    cmp rdi, 4096
    jne .clear_buf

    mov rax, SYS_RECVFROM
    mov rdi, r12
    mov rsi, receive
    mov rdx, 4096
    mov r10, 0
    mov r8,  0
    mov r9,  0
    syscall
    mov rcx, rax

    ;if it matches MSG call _handle_msg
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
    ;print what we recieved
    mov rdx, rcx
    mov rax, SYS_WRITE
    mov rdi, STDOUT
    mov rsi, receive
    syscall

    ;print newline
    mov rax, SYS_WRITE
    mov rdi, STDOUT
    mov rsi, newline
    mov rdx, 1
    syscall

    jmp .poll_loop

;handle the msg
_handle_msg:
    lea rsi, [receive + 4]
    xor rcx, rcx

;string manipulation username: message
.find_space:
    mov al, [rsi + rcx]
    cmp al, ' '
    je .space_found
    inc rcx
    jmp .find_space

.space_found:
    mov byte [rsi + rcx], ':'
    mov rdx, rcx

.find_end:
    mov al, [rsi + rdx]
    cmp al, 0
    je .got_end
    inc rdx
    jmp .find_end

.got_end:
    dec rdx
.shift_loop:
    mov al, [rsi + rdx]
    mov [rsi + rdx + 1], al
    dec rdx
    cmp rdx, rcx
    jne .shift_loop

    mov byte [rsi + rcx + 1], ' '

    xor rbx, rbx
.find_new_len:
    mov al, [rsi + rbx]
    cmp al, 0
    je .print_msg
    inc rbx
    jmp .find_new_len

;actually print the message
.print_msg:
    mov rax, SYS_WRITE
    mov rdi, STDOUT
    mov rdx, rbx
    syscall

    mov rax, SYS_WRITE
    mov rdi, STDOUT
    mov rsi, newline
    mov rdx, 1
    syscall
    ret

exit:
    mov rax, SYS_EXIT
    xor rdi, rdi
    syscall
