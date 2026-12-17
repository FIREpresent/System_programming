format elf64
public _start

include 'func.asm'

section '.data' writable
    start_message db 'Введите команду (например: ./lab5_1(2) in.txt out.txt (2) или ./lab6, exit для выхода): ', 0
    err_fork db 'Ошибка системного вызова fork', 0xa, 0
    err_exec db 'Ошибка запуска программы (проверьте имя файла)', 0xa, 0
    cmd_exit db 'exit', 0

section '.bss' writable
    input_buf rb 512
    argv rq 32
    envp rq 1

section '.text' executable

_start:
    mov rax, [rsp]
    lea rbx, [rsp + rax*8 + 16]
    mov [envp], rbx

.main_loop:
    mov rsi, start_message 
    call print_str

    mov rsi, input_buf
    call input_keyboard

    cmp byte [input_buf], 0
    je .main_loop

    mov rsi, input_buf
    mov rdi, cmd_exit
    call strcmp
    cmp rax, 0
    je .finish

    mov rsi, input_buf
    mov rdi, argv
    call parse_args

    cmp qword [argv], 0
    je .main_loop

    mov rax, 57
    syscall

    cmp rax, 0
    jl .fork_error
    je .child_process

    mov rdi, rax
    xor rsi, rsi
    xor rdx, rdx
    xor r10, r10
    mov rax, 61
    syscall

    jmp .main_loop

.child_process:
    mov rdi, [argv]
    mov rsi, argv
    mov rdx, [envp]
    mov rax, 59
    syscall

    mov rsi, err_exec
    call print_str
    call exit

.fork_error:
    mov rsi, err_fork
    call print_str
    jmp .main_loop

.finish:
    call exit

parse_args:
    xor rcx, rcx
.skip_spaces:
    mov al, [rsi]
    cmp al, 0
    je .end_parse
    cmp al, ' '
    jne .token_found
    inc rsi
    jmp .skip_spaces

.token_found:
    mov [rdi + rcx*8], rsi
    inc rcx
    cmp rcx, 31
    jge .end_parse

.find_space:
    mov al, [rsi]
    cmp al, 0
    je .end_parse
    cmp al, ' '
    je .terminate_token
    inc rsi
    jmp .find_space

.terminate_token:
    mov byte [rsi], 0
    inc rsi
    jmp .skip_spaces

.end_parse:
    mov qword [rdi + rcx*8], 0
    ret

strcmp:
.loop:
    mov al, [rsi]
    mov bl, [rdi]
    cmp al, bl
    jne .not_equal
    test al, al
    jz .equal
    inc rsi
    inc rdi
    jmp .loop
.not_equal:
    mov rax, 1
    ret
.equal:
    xor rax, rax
    ret
