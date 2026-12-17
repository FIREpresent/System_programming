format ELF64
public _start

;;функции из libc для ввода порта до запуска графики
extrn printf
extrn scanf

include 'game.asm'

section '.data' writable
    ask_port_ru db 'Введите порт для сервера (например 8080): ', 0
    ask_port_en db 'Enter server port (e.g. 8080): ', 0
    fmt_int     db '%d', 0
    wait_msg_ru db 'Ожидание подключения второго игрока...', 0xa, 0
    wait_msg_en db 'Waiting for the second player to connect...', 0xa, 0

    ;;структура sockaddr_in (16 байт)
    addr_family dw 2            ;;AF_INET
    addr_port   dw 0
    addr_ip     dd 0
    addr_zero   dq 0

    optval      dd 1
    port_in     dd 0
    srv_fd      dq 0

section '.text' executable

_start:
    ;;проверяем аргумент языка от menu.asm (./server 0 или ./server 1)
    mov qword [lang], 0
    cmp qword [rsp], 2
    jl .lang_ready
    mov rax, [rsp + 16]         ;;argv[1]
    cmp byte [rax], '1'
    jne .lang_ready
    mov qword [lang], 1
.lang_ready:

    cmp qword [lang], 0
    je .ask_ru
    mov rdi, ask_port_en
    jmp .do_ask
.ask_ru:
    mov rdi, ask_port_ru
.do_ask:
    xor rax, rax
    call printf

    mov rdi, fmt_int
    mov rsi, port_in
    xor rax, rax
    call scanf

    ;;переводим порт в сетевой порядок байтов (big-endian)
    mov ax, word [port_in]
    xchg al, ah
    mov [addr_port], ax

    ;;создаем сокет (sys_socket = 41)
    mov rax, 41
    mov rdi, 2
    mov rsi, 1
    xor rdx, rdx
    syscall
    mov [srv_fd], rax

    ;;разрешаем быстрый перезапуск на том же порту (sys_setsockopt = 54)
    mov rax, 54
    mov rdi, [srv_fd]
    mov rsi, 1
    mov rdx, 2
    mov r10, optval
    mov r8, 4
    syscall

    ;;привязываем к порту (sys_bind = 49) и слушаем (sys_listen = 50)
    mov rax, 49
    mov rdi, [srv_fd]
    mov rsi, addr_family
    mov rdx, 16
    syscall

    mov rax, 50
    mov rdi, [srv_fd]
    mov rsi, 1
    syscall

    cmp qword [lang], 0
    je .wait_ru
    mov rdi, wait_msg_en
    jmp .do_wait
.wait_ru:
    mov rdi, wait_msg_ru
.do_wait:
    xor rax, rax
    call printf

    ;;принимаем подключение клиента (sys_accept = 43)
    mov rax, 43
    mov rdi, [srv_fd]
    xor rsi, rsi
    xor rdx, rdx
    syscall
    mov [net_fd], rax           ;;сохраняем сокет клиента для game.asm

    mov qword [my_turn], 1      ;;сервер ходит первым
    call start_game

    ;;закрываем сокеты и выходим
    mov rax, 3
    mov rdi, [net_fd]
    syscall
    mov rax, 3
    mov rdi, [srv_fd]
    syscall
    xor rdi, rdi
    call exit
