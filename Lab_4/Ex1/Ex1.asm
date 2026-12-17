format ELF64 executable 3

entry _start

segment readable writeable
    tran db 0xA
    buffer rb 64
    buf_len = $ - buffer
    out_buf rb 32

segment readable executable
_start:
    call read
    cmp rax, 0
    jle exit

    mov rcx, rax
    .strip_nl:
        dec rcx
        js .start_parse
        cmp byte [buffer + rcx], 0xA
        je .strip_nl
        inc rcx

    .start_parse:
        cmp rcx, 0
        je exit

        xor rbx, rbx
        xor rsi, rsi

    .parse_loop:
        movzx rax, byte [buffer + rsi]
        cmp al, '0'
        jl .parse_done
        cmp al, '9'
        jg .parse_done

        sub al, '0'
        imul rbx, 10
        add rbx, rax

        inc rsi
        cmp rsi, rcx
        jl .parse_loop

    .parse_done:
        xor r8, r8
        xor rax, rax

    .iter:
        inc rax

        push rax
        push rbx

        call compare

        pop rbx
        pop rax

        cmp rax, rbx
        jne .iter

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

read:
    mov rax, 0
    mov rdi, 0
    mov rsi, buffer
    mov rdx, buf_len
    syscall
    ret

compare:
    mov rcx, rax

    xor rdx, rdx
    mov rbx, 13
    div rbx

    cmp rdx, 0
    jne .exit_func

    mov rax, rcx
    xor rdx, rdx
    mov rbx, 37
    ;div rbx
    push rcx
    xor rcx, rcx
    .iter5:
        sub rax, rbx
        cmp rax, 0
        jg .iter5
        

    cmp rdx, 0
    jne .exit_func

    inc r8
    ret

.exit_func:
    ret

print_transfer:
    mov rax, 1
    mov rdi, 1
    mov rsi, tran
    mov rdx, 1
    syscall
    ret

all_xor:
    xor rax, rax
    xor rbx, rbx
    xor rcx, rcx
    xor rdx, rdx
    ret

exit:
    mov rax, 60
    xor rdi, rdi
    syscall
