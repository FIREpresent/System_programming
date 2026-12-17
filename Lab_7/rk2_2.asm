format ELF64
public _start

include 'func.asm'

section '.data' writable
    msg1 db 'Дочерний процесс 1', 0xa, 0
    msg2 db 'Дочерний процесс 2', 0xa, 0

section '.bss' writable
    n rq 1 ;;сколько раз выводить сообщение
    p1 rq 1 ;;pid первого ребенка
    p2 rq 1 ;;pid второго ребенка
    status rq 1 ;;статус для wait4

section '.text' executable

_start:
    pop rcx ;;количество аргументов командной строки
    cmp rcx, 2
    jl .exit ;;если N не передали, то сразу на выход

    mov rsi, [rsp + 8] ;;беру первый параметр N
    call str_number ;;перевожу строку в число
    cmp rax, 0
    jle .exit
    mov [n], rax

    ;;создание первого ребенка через fork
    mov rax, 57
    syscall
    cmp rax, 0
    jl .exit
    je .child1 ;;у ребенка rax = 0, потому прыгаем в ветку child1
    mov [p1], rax ;;в родителе сохраняем pid первого ребенка

    ;;создаем второго ребенка через fork
    mov rax, 57 ;;sys_fork
    syscall
    cmp rax, 0
    jl .exit
    je .child2 ;;у второго ребенка тоже rax = 0
    mov [p2], rax ;;сохраняем pid второго ребенка

    ;;тут надо подождать, пока оба ребенка дойдут до паузы на старте
    mov rdi, [p1]
    mov rsi, status
    mov rdx, 2 ;;флаг WUNTRACED, чтобы wait4 реагировал на остановку процесса
    xor r10, r10
    mov rax, 61 ;;системный вызов wait4
    syscall ;;родитель засыпает, пока первый ребенок не дойдет до SIGSTOP

    mov rdi, [p2]
    mov rsi, status
    mov rdx, 2
    xor r10, r10
    mov rax, 61
    syscall

    mov rcx, [n] ;;запускаем цикл на N повторений
.main_loop:
    push rcx ;;сохраняем счетчик, потому что syscall затирает rcx

    ;;будим первого ребенка сигналом 18 (SIGCONT)
    mov rdi, [p1]
    mov rsi, 18 ;;SIGCONT
    mov rax, 62 ;;системный вызов kill
    syscall

    ;;ждем пока первый выведет строку и снова сам себя остановит
    mov rdi, [p1]
    mov rsi, status
    mov rdx, 2 ;;флаг WUNTRACED, ждать остановки по SIGSTOP
    xor r10, r10
    mov rax, 61 ;;sys_wait4
    syscall

    ;;теперь будим второго ребенка сигналом 18 (SIGCONT)
    mov rdi, [p2]
    mov rsi, 18
    mov rax, 62
    syscall

    ;;ждем пока второй выведет строку и снова встанет на паузу
    mov rdi, [p2]
    mov rsi, status
    mov rdx, 2
    xor r10, r10
    mov rax, 61
    syscall

    pop rcx
    loop .main_loop

.exit:
    call exit

.child1:
    mov rcx, [n]
.loop1:
    push rcx

    ;;узнаем свой pid через getpid и стопаем сами себя сигналом 19 (SIGSTOP)
    mov rax, 39 ;;sys_getpid
    syscall
    mov rdi, rax
    mov rsi, 19 ;;SIGSTOP
    mov rax, 62 ;;sys_kill
    syscall ;;здесь ребенок замирает и ждет, пока родитель не пришлет SIGCONT (18)

    ;;когда родитель разбудит через SIGCONT, печатаем сообщение
    mov rsi, msg1
    call print_str

    pop rcx
    loop .loop1
    call exit

.child2:
    mov rcx, [n]
.loop2:
    push rcx
    
    ;;узнаем свой pid через getpid и стопаем сами себя сигналом 19 (SIGSTOP)
    mov rax, 39
    syscall
    mov rdi, rax
    mov rsi, 19
    mov rax, 62
    syscall

    ;;когда родитель разбудит через SIGCONT, печатаем сообщение
    mov rsi, msg2
    call print_str

    pop rcx
    loop .loop2
    call exit
