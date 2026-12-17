format elf64
public _start

include 'func.asm'

section '.data' writable
    in_fd   dq ?
    out_fd  dq ?
    k_val   dq ?
    counter dq 1
    buffer  rb 4096

section '.text' executable
_start:
    pop rcx
    cmp rcx, 4
    jl .err_exit

    mov rsi, [rsp + 24]
    call str_number
    cmp rax, 0
    jle .err_exit
    mov [k_val], rax

    mov rdi, [rsp + 8]
    mov rax, 2
    mov rsi, 0o
    syscall
    cmp rax, 0
    jl .err_exit
    mov [in_fd], rax

    mov rdi, [rsp + 16]
    mov rax, 2
    mov rsi, 577
    mov rdx, 644o
    syscall
    cmp rax, 0
    jl .close_in_exit
    mov [out_fd], rax

.read_loop:
    mov rax, 0
    mov rdi, [in_fd]
    mov rsi, buffer
    mov rdx, 4096
    syscall
    cmp rax, 0
    jle .done

    mov rbx, rax
    mov rsi, buffer
.parse_loop:
    mov rax, [counter]
    cmp rax, [k_val]
    jne .skip_write

    mov rax, 1
    mov rdi, [out_fd]
    mov rdx, 1
    syscall
    mov qword [counter], 0

.skip_write:
    inc qword [counter]
    inc rsi
    dec rbx
    jnz .parse_loop
    jmp .read_loop

.done:
    mov rdi, [out_fd]
    mov rax, 3
    syscall

.close_in_exit:
    mov rdi, [in_fd]
    mov rax, 3
    syscall

.err_exit:
    call exit
