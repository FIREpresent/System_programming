format ELF64
public _start

include 'func.asm'

extrn setlocale
extrn initscr
extrn start_color
extrn init_pair
extrn getmaxx
extrn getmaxy
extrn noecho
extrn cbreak
extrn keypad
extrn stdscr
extrn move
extrn timeout
extrn addch
extrn addstr
extrn clrtoeol
extrn refresh
extrn getch
extrn endwin
extrn clear

CLONE_VM      = 0x00000100
CLONE_FS      = 0x00000200
CLONE_FILES   = 0x00000400
CLONE_SIGHAND = 0x00000800
CLONE_THREAD  = 0x00010000
CLONE_SYSVSEM = 0x00040000
THREAD_FLAGS  = CLONE_VM or CLONE_FS or CLONE_FILES or CLONE_SIGHAND or CLONE_THREAD or CLONE_SYSVSEM
STACK_SIZE    = 65536

section '.data' writable
    locale_str    db 'C.UTF-8', 0
    start_message db 'Введите команду (parallel N, ./prog или exit): ', 0
    err_fork      db 'Ошибка системного вызова fork', 0xa, 0
    err_exec      db 'Ошибка запуска программы', 0xa, 0
    cmd_exit      db 'exit', 0
    cmd_parallel  db 'parallel', 0

    msg1          db 'Дочерний процесс 1', 0
    msg2          db 'Дочерний процесс 2', 0
    msg_done      db 'Готово (нажмите s для выхода)', 0

    speed         dq 150
    ui_lock       dq 0
    stop_flag     dq 0
    active_cnt    dd 2

section '.bss' writable align 16
    input_buf     rb 512
    argv          rq 32
    envp          rq 1

    xmax          dq 1
    half_x        dq 1
    ymax          dq 1
    palette1      dq 1
    palette2      dq 2

    n_count       dq 1
    right_y       dq 1

    stack1        rb STACK_SIZE
    stack2        rb STACK_SIZE

section '.text' executable

_start:
    mov rax, [rsp]
    lea rbx, [rsp + rax*8 + 16]
    mov [envp], rbx
    and rsp, -16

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

    mov rsi, [argv]
    mov rdi, cmd_parallel
    call strcmp
    cmp rax, 0
    je .start_parallel_mode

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

.start_parallel_mode:
    mov rax, 5
    mov rsi, [argv + 8]
    test rsi, rsi
    jz .set_n
    call str_number
    cmp rax, 0
    jle .set_n
.set_n:
    mov [n_count], rax

    mov qword [stop_flag], 0
    mov dword [active_cnt], 2
    mov qword [right_y], 0

    mov rdi, 6
    mov rsi, locale_str
    call setlocale

    call initscr

    mov rdi, [stdscr]
    call getmaxx
    dec rax
    mov [xmax], rax

    shr rax, 1
    mov [half_x], rax

    mov rdi, [stdscr]
    call getmaxy
    mov [ymax], rax

    call start_color

    mov rdx, 1
    mov rsi, 7
    mov rdi, 1
    call init_pair

    mov rdx, 0
    mov rsi, 7
    mov rdi, 2
    call init_pair

    call clear
    call refresh
    call noecho
    call cbreak

    mov rdi, [stdscr]
    mov rsi, 1
    call keypad

    mov rax, 0x20
    or rax, 0x100
    mov [palette1], rax

    mov rax, 0x20
    or rax, 0x200
    mov [palette2], rax

    mov rdi, thread_snake
    lea rsi, [stack1 + STACK_SIZE]
    call spawn_thread

    mov rdi, thread_processes
    lea rsi, [stack2 + STACK_SIZE]
    call spawn_thread

.wait_threads:
    mov eax, [active_cnt]
    test eax, eax
    jz .parallel_done
    mov rax, 24
    syscall
    jmp .wait_threads

.parallel_done:
    call endwin
    jmp .main_loop

spawn_thread:
    and rsi, -16
    sub rsi, 16
    mov [rsi], rdi
    mov rdi, THREAD_FLAGS
    xor rdx, rdx
    xor r10, r10
    xor r8, r8
    mov rax, 56
    syscall
    test rax, rax
    jz .in_child
    ret
.in_child:
    mov rax, [rsp]
    add rsp, 16
    jmp rax

lock_ui:
    mov rcx, 1
    xchg rcx, [ui_lock]
    test rcx, rcx
    jnz lock_ui
    ret

unlock_ui:
    mov qword [ui_lock], 0
    ret

thread_snake:
    and rsp, -16
.start_point_red:
    xor r12, r12
    xor r13, r13
    xor r14, r14
    xor r15, r15

.print_loop_red:
    cmp qword [stop_flag], 1
    je .exit_snake
    mov rdi, [palette1]
    call process_movement_step
    cmp r15, 1
    je .start_point_black
    jmp .print_loop_red

.start_point_black:
    xor r12, r12
    xor r13, r13
    xor r14, r14
    xor r15, r15

.print_loop_black:
    cmp qword [stop_flag], 1
    je .exit_snake
    mov rdi, [palette2]
    call process_movement_step
    cmp r15, 1
    je .start_point_red
    jmp .print_loop_black

.exit_snake:
    lock dec dword [active_cnt]
    xor rdi, rdi
    mov rax, 60
    syscall

process_movement_step:
    push rbp
    mov rbp, rsp
    and rsp, -16
    push rdi
    sub rsp, 8

    call lock_ui

    mov rdi, r12
    mov rsi, r13
    call move

    mov rdi, 10
    call timeout

    mov rdi, [rsp + 8]
    call addch
    call refresh

    call getch
    mov rbx, rax

    call unlock_ui

    mov rdi, [speed]
    call sleep_ms

    cmp rbx, 's'
    jne .check_y
    mov qword [stop_flag], 1
    jmp .end_step

.check_y:
    cmp rbx, 'y'
    jne .calc_route
    call speed_change

.calc_route:
    cmp r14, 1
    je .go_up

.go_down:
    inc r12
    cmp r12, [ymax]
    jl .end_step
    dec r12
    call vertical_flag_change
    jmp .end_step

.go_up:
    sub r12, 1
    cmp r12, 0
    jge .end_step
    mov r12, 0
    call vertical_flag_change

.end_step:
    mov rsp, rbp
    pop rbp
    ret

vertical_flag_change:
    mov rax, [half_x]
    dec rax
    cmp r13, rax
    jge .screen_filled
    inc r13
    xor r14, 1
    ret
.screen_filled:
    mov r15, 1
    ret

speed_change:
    mov rax, [speed]
    cmp rax, 40
    jg .simple_div
    mov rax, 150
    jmp .end_speed
.simple_div:
    shr rax, 1
.end_speed:
    mov [speed], rax
    ret

sleep_ms:
    mov rax, rdi
    sub rsp, 24
    xor rdx, rdx
    mov rcx, 1000
    div rcx
    mov [rsp], rax
    imul rdx, 1000000
    mov [rsp + 8], rdx
    mov rdi, rsp
    xor rsi, rsi
    mov rax, 35
    syscall
    add rsp, 24
    ret

thread_processes:
    and rsp, -16
    mov r12, [n_count]

.proc_loop:
    cmp qword [stop_flag], 1
    je .exit_proc_thread

    mov rsi, msg1
    call print_right_half

    mov rdi, 300
    call sleep_ms

    cmp qword [stop_flag], 1
    je .exit_proc_thread

    mov rsi, msg2
    call print_right_half

    mov rdi, 300
    call sleep_ms

    dec r12
    jnz .proc_loop

    mov rsi, msg_done
    call print_right_half

.exit_proc_thread:
    lock dec dword [active_cnt]
    xor rdi, rdi
    mov rax, 60
    syscall

print_right_half:
    push rbp
    mov rbp, rsp
    and rsp, -16
    push rsi
    sub rsp, 8

    call lock_ui

    mov rdi, [right_y]
    mov rsi, [half_x]
    add rsi, 2
    call move
    call clrtoeol

    mov rdi, [rsp + 8]
    call addstr
    call refresh

    inc qword [right_y]
    mov rax, [right_y]
    cmp rax, [ymax]
    jl .unlock
    mov qword [right_y], 0

.unlock:
    call unlock_ui
    mov rsp, rbp
    pop rbp
    ret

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
