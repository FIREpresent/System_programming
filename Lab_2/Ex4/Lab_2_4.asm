format ELF64
public _start

section '.data' writable
    n       dq 5447175926
    res_buf db 0, 0, 0xA

section '.text' executable
_start:
    mov rax, [n]
    mov rbx, 10
    mov rcx, 0

    .loop_digits:
        xor rdx, rdx
        div rbx 
        add rcx, rdx 
        cmp rax, 0  
        jne .loop_digits

    mov rax, rcx
    xor rdx, rdx
    div rbx
    
    add al, '0'
    add dl, '0'
    mov [res_buf], al
    mov [res_buf+1], dl

    mov rax, 1
    mov rdi, 1
    mov rsi, res_buf
    mov rdx, 3
    syscall

    mov rax, 60
    mov rdi, 0
    syscall
