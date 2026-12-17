format ELF64
public _start

include 'func.asm'

section '.data' writable
    filename db 17 dup 0
    hex_table db '0123456789abcdef'

section '.bss' writable
    rand_bytes rb 8

section '.text' executable
_start:
    pop rcx
    cmp rcx, 3
    jne .error_exit

    pop rax             
    pop rdi

    mov r12, [rsp]

    mov rax, 80
    syscall
    cmp rax, 0
    jl .error_exit

    mov rsi, r12
    call str_number
    mov r13, rax
    cmp r13, 0
    jle .success_exit

.loop_create:
    mov rax, 318
    mov rdi, rand_bytes
    mov rsi, 8
    mov rdx, 0
    syscall
    cmp rax, 0
    jl .error_exit

    mov rsi, rand_bytes
    mov rdi, filename
    mov rcx, 8
.convert_hex:
    mov al, [rsi]
    inc rsi 
    mov rbx, rax
    
    shr al, 4
    movzx rax, al
    mov dl, [hex_table + rax]
    mov [rdi], dl
    inc rdi
    
    mov rax, rbx
    and al, 0x0F
    movzx rax, al
    mov dl, [hex_table + rax]
    mov [rdi], dl
    inc rdi
    
    loop .convert_hex
    
    mov byte [rdi], 0

    mov rax, 2
    mov rdi, filename
    mov rsi, 577
    mov rdx, 644o
    syscall
    cmp rax, 0
    jl .error_exit

    mov rdi, rax
    mov rax, 3
    syscall

    dec r13
    jnz .loop_create

.success_exit:
    call exit

.error_exit:
    mov rax, 60
    mov rdi, 1
    syscall
