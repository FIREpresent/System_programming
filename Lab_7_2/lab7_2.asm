format elf64
public _start

include 'func.asm'

COUNT       = 501
ARRAY_BYTES = COUNT * 8
STACK_SIZE  = 16384

CLONE_VM      = 0x00000100
CLONE_FS      = 0x00000200
CLONE_FILES   = 0x00000400
CLONE_SIGHAND = 0x00000800
CLONE_THREAD  = 0x00010000
CLONE_SYSVSEM = 0x00040000
THREAD_FLAGS  = CLONE_VM or CLONE_FS or CLONE_FILES or CLONE_SIGHAND or CLONE_THREAD or CLONE_SYSVSEM

section '.data' writable
    msg_arr     db 'Сгенерированный массив: ', 0
    msg_space   db ' ', 0
    msg_nl      db 0xa, 0

    msg_t1      db '[Поток 1] Среднее арифметическое (округл.): ', 0
    msg_t2      db '[Поток 2] Третье после максимального: ', 0
    msg_t3      db '[Поток 3] Наиболее частая цифра: ', 0
    msg_t4      db '[Поток 4] Кол-во чисел с суммой цифр кратной 3: ', 0
    msg_done    db 'Все дочерние потоки завершили работу.', 0xa, 0

    array_ptr   dq 0
    sorted_ptr  dq 0
    print_lock  dq 0
    active_cnt  dd 4

section '.bss' writable
    num_buf     rb 32

section '.text' executable

_start:
    mov rax, 12
    xor rdi, rdi
    syscall
    mov [array_ptr], rax

    mov rdi, rax
    add rdi, ARRAY_BYTES * 2 + STACK_SIZE * 4
    mov rax, 12
    syscall

    mov rax, [array_ptr]
    add rax, ARRAY_BYTES
    mov [sorted_ptr], rax

    mov rdi, [array_ptr]
    mov rsi, ARRAY_BYTES
    xor rdx, rdx
    mov rax, 318
    syscall

    mov rsi, [array_ptr]
    mov rcx, COUNT
    mov rbx, 1000
.norm_loop:
    mov rax, [rsi]
    xor rdx, rdx
    div rbx
    mov [rsi], rdx
    add rsi, 8
    loop .norm_loop

    mov rsi, msg_arr
    call print_str
    mov rsi, [array_ptr]
    mov rcx, 501
.preview_loop:
    push rcx
    push rsi
    mov rax, [rsi]
    mov rsi, num_buf
    call number_str
    call print_str
    mov rsi, msg_space
    call print_str
    pop rsi
    pop rcx
    add rsi, 8
    loop .preview_loop
    mov rsi, msg_nl
    call print_str

    mov rbx, [sorted_ptr]
    add rbx, ARRAY_BYTES

    add rbx, STACK_SIZE
    mov rdi, thread1_avg
    mov rsi, rbx
    call spawn_thread

    add rbx, STACK_SIZE
    mov rdi, thread2_third_max
    mov rsi, rbx
    call spawn_thread

    add rbx, STACK_SIZE
    mov rdi, thread3_freq_digit
    mov rsi, rbx
    call spawn_thread

    add rbx, STACK_SIZE
    mov rdi, thread4_sum_div3
    mov rsi, rbx
    call spawn_thread

.wait_threads:
    mov eax, [active_cnt]
    test eax, eax
    jz .all_finished
    mov rax, 24
    syscall
    jmp .wait_threads

.all_finished:
    mov rsi, msg_done
    call print_str
    call exit

spawn_thread:
    sub rsi, 8
    mov [rsi], rdi

    mov rdi, THREAD_FLAGS
    xor rdx, rdx
    xor r10, r10
    xor r8, r8
    mov rax, 56
    syscall

    test rax, rax
    jz .in_child_thread
    ret

.in_child_thread:
    pop rax
    jmp rax

thread_exit:
    lock dec dword [active_cnt]
    xor rdi, rdi
    mov rax, 60
    syscall

print_result_safe:
    push rax
    push rdi

.acquire:
    mov rcx, 1
    xchg rcx, [print_lock]
    test rcx, rcx
    jnz .acquire

    pop rsi
    call print_str

    pop rax
    mov rsi, num_buf
    call number_str
    call print_str

    mov rsi, msg_nl
    call print_str

    mov qword [print_lock], 0
    ret

thread1_avg:
    mov rsi, [array_ptr]
    mov rcx, COUNT
    xor rax, rax

.sum_loop:
    add rax, [rsi]
    add rsi, 8
    loop .sum_loop

    add rax, COUNT / 2
    xor rdx, rdx
    mov rbx, COUNT
    div rbx

    mov rdi, msg_t1
    call print_result_safe
    jmp thread_exit

thread2_third_max:
    mov rsi, [array_ptr]
    mov rdi, [sorted_ptr]
    mov rcx, COUNT
    rep movsq

    mov rcx, COUNT - 1
.outer:
    mov rdx, rcx
    mov rsi, [sorted_ptr]
.inner:
    mov rax, [rsi]
    mov rbx, [rsi + 8]
    cmp rax, rbx
    jge .no_swap
    mov [rsi], rbx
    mov [rsi + 8], rax
.no_swap:
    add rsi, 8
    dec rdx
    jnz .inner
    loop .outer

    mov rsi, [sorted_ptr]
    mov rbx, [rsi]
    xor rdx, rdx
    mov rcx, COUNT - 1
    add rsi, 8

.find_loop:
    mov rax, [rsi]
    cmp rax, rbx
    je .next_elem
    mov rbx, rax
    inc rdx
    cmp rdx, 3
    je .found
.next_elem:
    add rsi, 8
    loop .find_loop

.found:
    mov rax, rbx
    mov rdi, msg_t2
    call print_result_safe
    jmp thread_exit

thread3_freq_digit:
    sub rsp, 80
    mov rdi, rsp
    xor rax, rax
    mov rcx, 10
    rep stosq

    mov rsi, [array_ptr]
    mov rcx, COUNT
    mov rbx, 10

.num_loop:
    mov rax, [rsi]
    test rax, rax
    jnz .digit_loop
    inc qword [rsp]
    jmp .next_num

.digit_loop:
    test rax, rax
    jz .next_num
    xor rdx, rdx
    div rbx
    inc qword [rsp + rdx*8]
    jmp .digit_loop

.next_num:
    add rsi, 8
    loop .num_loop

    xor rcx, rcx
    xor rax, rax
    mov rbx, -1

.max_digit_loop:
    mov rdx, [rsp + rcx*8]
    cmp rdx, rbx
    jle .skip_digit
    mov rbx, rdx
    mov rax, rcx
.skip_digit:
    inc rcx
    cmp rcx, 10
    jl .max_digit_loop

    add rsp, 80
    mov rdi, msg_t3
    call print_result_safe
    jmp thread_exit

thread4_sum_div3:
    mov rsi, [array_ptr]
    mov rcx, COUNT
    xor r8, r8
    mov rbx, 10

.check_loop:
    mov rax, [rsi]
    xor r9, r9

.digits:
    test rax, rax
    jz .check_div3
    xor rdx, rdx
    div rbx
    add r9, rdx
    jmp .digits

.check_div3:
    mov rax, r9
    xor rdx, rdx
    mov r10, 3
    div r10
    test rdx, rdx
    jnz .next
    inc r8

.next:
    add rsi, 8
    loop .check_loop

    mov rax, r8
    mov rdi, msg_t4
    call print_result_safe
    jmp thread_exit
