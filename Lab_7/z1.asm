format elf64
public _start

include 'func.asm'

section '.data' writable
    lbl_letters db 'number of letters:', 0
    lbl_digits  db 'number of digits:', 0
    newline     db 0xA

    in_fd       dq ?
    out_fd      dq ?
    letters     dq 0
    digits      dq 0

    buffer      rb 4096
    out_buf     rb 30

section '.text' executable
_start:
    pop rcx
    cmp rcx, 3
    jl .err_exit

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
    jle .write_results

    mov rcx, rax
    mov rsi, buffer
.parse_loop:
    mov al, byte [rsi]
    cmp al, '0'
    jl .check_letters
    cmp al, '9'
    jg .check_letters
    inc qword [digits]
    jmp .next_char

.check_letters:
    cmp al, 'A'
    jl .next_char
    cmp al, 'Z'
    jg .check_lower
    inc qword [letters]
    jmp .next_char

.check_lower:
    cmp al, 'a'
    jl .next_char
    cmp al, 'z'
    jg .next_char
    inc qword [letters]

.next_char:
    inc rsi
    dec rcx
    jnz .parse_loop
    jmp .read_loop

.write_results:
    mov rsi, lbl_letters
    call .write_string
    mov rax, [letters]
    mov rsi, out_buf
    call number_str
    mov rsi, out_buf
    call .write_string
    mov rsi, newline
    call .write_char

    mov rsi, lbl_digits
    call .write_string
    mov rax, [digits]
    mov rsi, out_buf
    call number_str
    mov rsi, out_buf
    call .write_string
    mov rsi, newline
    call .write_char

    mov rdi, [out_fd]
    mov rax, 3
    syscall

.close_in_exit:
    mov rdi, [in_fd]
    mov rax, 3
    syscall

.err_exit:
    call exit

.write_string:
    push rax
    push rdi
    push rsi
    push rdx
    mov rax, rsi
    call len_str
    mov rdx, rax
    mov rdi, [out_fd]
    mov rax, 1
    syscall
    pop rdx
    pop rsi
    pop rdi
    pop rax
    ret

.write_char:
    push rax
    push rdi
    push rdx
    mov rax, 1
    mov rdi, [out_fd]
    mov rdx, 1
    syscall
    pop rdx
    pop rdi
    pop rax
    ret
