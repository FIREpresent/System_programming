format elf64

public init_array
public push_back
public pop_front
public fill_random
public count_even
public count_last_one

section '.bss' writable
    buffer_begin rq 1
    buffer_end rq 1
    trash_buf rb 1

section '.text' executable

init_array:
    xor rdi,rdi
    mov rax,12
    syscall
    mov [buffer_begin],rax
    mov [buffer_end],rax
    ret

push_back:
    mov rax,rdi
    mov rsi,[buffer_end]
    mov [rsi],al

    mov rdi,[buffer_end]
    inc rdi
    mov rax,12
    syscall
    mov [buffer_end],rax
    ret

pop_front:
    mov rdx,[buffer_begin]
    cmp rdx,[buffer_end]
    je .empty

    movzx rax,byte [rdx]
    mov rsi,[buffer_begin]

    .shift_iter:
        mov rdi,rsi
        inc rsi
        cmp rsi,[buffer_end]
        je .shift_done
        mov cl,[rsi]
        mov [rdi],cl
        jmp .shift_iter

    .shift_done:
        mov rdi,[buffer_end]
        dec rdi
        push rax
        mov rax,12
        syscall
        mov [buffer_end],rax
        pop rax
        ret

    .empty:
        xor rax,rax
        ret

fill_random:
    push r12
    mov r12,rdi
    cmp r12,0
    jle .done

    .fill_loop:
        mov rax,318
        mov rdi,trash_buf
        mov rdx,1
        mov rsi,0
        syscall

        mov al,byte [trash_buf]

        mov rsi,[buffer_end]
        mov [rsi],al

        mov rdi,[buffer_end]
        inc rdi
        mov rax,12
        syscall
        mov [buffer_end],rax

        dec r12
        jnz .fill_loop

    .done:
        pop r12
        ret

count_even:
    xor rcx, rcx
    mov rsi, [buffer_begin]

    .even_iter:
        cmp rsi, [buffer_end]
        je .even_done
        mov al, [rsi]

        test al, 1
        jnz .continue
        inc rcx

    .continue:
        inc rsi
        jmp .even_iter

    .even_done:
        mov rax, rcx
        ret

count_last_one:
    xor rcx, rcx
    mov rsi, [buffer_begin]

    .iter:
        cmp rsi, [buffer_end]
        je .done

        mov al, byte [rsi]
        mov bl, 10
        xor ah, ah
        div bl

        cmp ah, 1
        jne .not_one
        inc rcx

    .not_one:
        inc rsi
        jmp .iter

    .done:
        mov rax, rcx
        ret

section '.note.GNU-stack'