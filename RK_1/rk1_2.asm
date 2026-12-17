format ELF64

public _start

section '.data' writable
    tran db 0xA
    out_buf rb 32

section '.text' executable
_start:
    pop rax
    cmp rax, 1
    jle exit

    pop rax
    pop rsi

    xor rbx, rbx
.parse_loop:
    movzx rax, byte [rsi]
    test al, al
    jz .parse_done
    cmp al, '0'
    jl .parse_done
    cmp al, '9'
    jg .parse_done

    sub al, '0'
    imul rbx, 10
    add rbx, rax

    inc rsi
    jmp .parse_loop

.parse_done:
    cmp rbx, 1
    jl exit


    xor r8, r8
    mov rcx, 1

.calc_loop:
    add r8, rcx
    add rcx, 2
    cmp rcx, rbx
    jle .calc_loop

    mov rax, r8
    mov rbx, 10
    mov rdi, out_buf + 31
    xor rcx, rcx

.itoa_loop:
    xor rdx, rdx
    div rbx
    add dl, '0'
    dec rdi
    mov [rdi], dl
    inc rcx
    test rax, rax
    jnz .itoa_loop

    mov rax, 1
    mov rdi, 1
    mov rsi, out_buf + 31
    sub rsi, rcx
    mov rdx, rcx
    syscall

    call print_transfer
    call exit

print_transfer:
    mov rax, 1
    mov rdi, 1
    mov rsi, tran
    mov rdx, 1
    syscall
    ret

exit:
    mov rax, 60
    xor rdi, rdi
    syscall
