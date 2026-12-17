format ELF64
public _start

extrn printf

section '.data' writeable
    x_values    dq 0.1, 0.5, 1.0, 1.5, 2.5
    x_count     = ($ - x_values) / 8

    eps_values  dq 1.0e-3, 1.0e-6, 1.0e-9, 1.0e-12
    eps_count   = ($ - eps_values) / 8

    max_iter    dq 100

    header      db "+----------+------------+--------------+------------------+", 10
                db "|    x     |  Точность  | Членов дроби |  Вычисленный tan |", 10
                db "+----------+------------+--------------+------------------+", 10, 0
    row_fmt     db "| %8.2f | %10.1e | %12ld | %16.11f |", 10, 0
    footer      db "+----------+------------+--------------+------------------+", 10, 0

section '.bss' writeable
    cur_x       rq 1
    cur_eps     rq 1
    exact_tan   rq 1
    approx_tan  rq 1
    diff        rq 1
    temp_int    rq 1

section '.text' executable

_start:
    finit ;инициализируем сопроцессор

    mov rdi, header ;печатаем шапку
    xor rax, rax
    call printf

    xor r12, r12
.x_loop:
    cmp r12, x_count
    jge .exit

    mov rax, [x_values + r12*8]
    mov [cur_x], rax

    ;;считаем точный tan(x) через fptan
    fld qword [cur_x]
    fptan
    fstp st0 ;убираем единицу из вершины стека
    fstp qword [exact_tan]

    xor r13, r13
.eps_loop:
    cmp r13, eps_count
    jge .next_x

    mov rax, [eps_values + r13*8]
    mov [cur_eps], rax

    mov r14, 1 ;количество членов дроби
.iter_loop:
    mov rcx, r14
    call calc_continued_fraction

    ;;находим модуль разности
    fld qword [exact_tan]
    fld qword [approx_tan]
    fsub st0, st1
    fabs
    fstp qword [diff]
    ffree st0
    fincstp

    ;;сравниваем погрешность с заданной точностью
    movsd xmm0, [diff]
    cmpltsd xmm0, [cur_eps]
    movq rax, xmm0
    cmp rax, -1
    je .print_row

    inc r14
    cmp r14, [max_iter]
    jle .iter_loop

.print_row:
    mov rdi, row_fmt
    mov rsi, r14
    movq xmm0, [cur_x]
    movq xmm1, [cur_eps]
    movq xmm2, [approx_tan]
    mov rax, 3 ;передаем 3 вещественных числа в printf
    call printf

    inc r13
    jmp .eps_loop

.next_x:
    mov rdi, footer
    xor rax, rax
    call printf

    inc r12
    jmp .x_loop

.exit:
    mov rax, 60
    xor rdi, rdi
    syscall

;;вычисление цепной дроби снизу вверх
calc_continued_fraction:
    finit
    fldz ;начинаем с 0.0
    mov rax, rcx

.cf_step:
    mov rdx, rax
    shl rdx, 1
    dec rdx ;2*i - 1
    mov [temp_int], rdx

    fld qword [cur_x]
    fild qword [temp_int]
    fdiv st0, st1 ;(2*i - 1) / x
    fsub st0, st2 ;вычитаем предыдущий результат

    fld1
    fdiv st0, st1 ;делим 1 на знаменатель

    fstp qword [approx_tan] ;сохраняем и чистим стек
    finit
    fld qword [approx_tan]

    dec rax
    jnz .cf_step

    fstp qword [approx_tan]
    ret

