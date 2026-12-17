format ELF64
public _start

;;функции из libc для ввода IP/порта и перевода адреса
extrn printf
extrn scanf
extrn inet_addr

include 'game.asm'

section '.data' writable
    ask_ip_ru   db 'Введите IP-адрес сервера (например 127.0.0.1): ', 0
    ask_ip_en   db 'Enter server IP address (e.g. 127.0.0.1): ', 0
    ask_port_ru db 'Введите порт сервера (например 8080): ', 0
    ask_port_en db 'Enter server port (e.g. 8080): ', 0
    fmt_str     db '%s', 0
    fmt_int     db '%d', 0
    err_conn_ru db 'Не удалось подключиться к серверу!', 0xa, 0
    err_conn_en db 'Failed to connect to the server!', 0xa, 0

    addr_family dw 2            ;;AF_INET
    addr_port   dw 0
    addr_ip     dd 0
    addr_zero   dq 0

    port_in     dd 0

section '.bss' writable
    ip_str      rb 32

section '.text' executable

_start:
    ;;проверяем аргумент языка от menu.asm (./client 0 или ./client 1)
    mov qword [lang], 0
    cmp qword [rsp], 2
    jl .lang_ready
    mov rax, [rsp + 16]         ;;argv[1]
    cmp byte [rax], '1'
    jne .lang_ready
    mov qword [lang], 1
.lang_ready:

    cmp qword [lang], 0
    je .ip_ru
    mov rdi, ask_ip_en
    jmp .do_ip
.ip_ru:
    mov rdi, ask_ip_ru
.do_ip:
    xor rax, rax
    call printf

    mov rdi, fmt_str
    mov rsi, ip_str
    xor rax, rax
    call scanf

    cmp qword [lang], 0
    je .port_ru
    mov rdi, ask_port_en
    jmp .do_port
.port_ru:
    mov rdi, ask_port_ru
.do_port:
    xor rax, rax
    call printf

    mov rdi, fmt_int
    mov rsi, port_in
    xor rax, rax
    call scanf

    ;;переводим строку IP в число через функцию Си inet_addr
    mov rdi, ip_str
    call inet_addr
    mov [addr_ip], eax

    mov ax, word [port_in]
    xchg al, ah
    mov [addr_port], ax

    ;;создаем сокет (sys_socket = 41) и подключаемся (sys_connect = 42)
    mov rax, 41
    mov rdi, 2
    mov rsi, 1
    xor rdx, rdx
    syscall
    mov [net_fd], rax

    mov rax, 42
    mov rdi, [net_fd]
    mov rsi, addr_family
    mov rdx, 16
    syscall
    cmp rax, 0
    jl .conn_fail

    mov qword [my_turn], 0      ;;клиент ждет первый ход от сервера
    call start_game

    mov rax, 3
    mov rdi, [net_fd]
    syscall
    xor rdi, rdi
    call exit

.conn_fail:
    cmp qword [lang], 0
    je .err_ru
    mov rdi, err_conn_en
    jmp .do_err
.err_ru:
    mov rdi, err_conn_ru
.do_err:
    xor rax, rax
    call printf
    xor rdi, rdi
    call exit
