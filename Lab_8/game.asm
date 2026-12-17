;;общие функции для server.asm и client.asm
;;используются функции из libc (setlocale, printf, scanf) и libncursesw

extrn setlocale
extrn initscr
extrn endwin
extrn start_color
extrn init_pair
extrn noecho
extrn cbreak
extrn keypad
extrn curs_set
extrn stdscr
extrn move
extrn addch
extrn printw
extrn refresh
extrn getch
extrn timeout
extrn clear
extrn exit

section '.data' writable
    empty_str       db 0
    cols_hdr        db 'A B C D E F G H I J', 0
    fmt_row         db '%2d', 0

    ;;Русские надписи
    title_my_ru     db 'МОЕ ПОЛЕ', 0
    title_en_ru     db 'ПОЛЕ ВРАГА', 0
    msg_place_ru    db 'Расстановка (%d палуб): стрелки, R - поворот, Enter - поставить, q - сдаться', 0
    msg_wait_r_ru   db 'Корабли расставлены! Ожидание готовности противника...                       ', 0
    msg_turn_ru     db 'Ваш ход! Стрелки - прицел, Enter - огонь, q - сдаться                        ', 0
    msg_wait_ru     db 'Ход противника... Ждите выстрела                                             ', 0
    msg_surr_ru     db 'Вы точно хотите сбежать с поля боя? (y/n)                                    ', 0
    msg_win_ru      db 'ПОБЕДА! Вы потопили все корабли! Нажмите любую клавишу...                    ', 0
    msg_win_sur_ru  db 'ПОБЕДА! Противник трусливо сбежал с поля боя! Нажмите клавишу...             ', 0
    msg_lose_ru     db 'ПОРАЖЕНИЕ! Все ваши корабли потоплены! Нажмите любую клавишу...              ', 0
    msg_disc_ru     db 'Противник покинул игру! Нажмите любую клавишу для выхода...                  ', 0

    ;;Английские надписи
    title_my_en     db 'MY BOARD', 0
    title_en_en     db 'ENEMY BOARD', 0
    msg_place_en    db 'Place (%d decks): arrows, R - rotate, Enter - place, q - surrender           ', 0
    msg_wait_r_en   db 'Ships placed! Waiting for opponent to be ready...                            ', 0
    msg_turn_en     db 'Your turn! Arrows - aim, Enter - fire, q - surrender                         ', 0
    msg_wait_en     db 'Opponent turn... Wait for shot                                               ', 0
    msg_surr_en     db 'Are you sure you want to flee the battlefield? (y/n)                         ', 0
    msg_win_en      db 'VICTORY! You sank all enemy ships! Press any key...                          ', 0
    msg_win_sur_en  db 'VICTORY! Opponent fled the battlefield! Press any key...                     ', 0
    msg_lose_en     db 'DEFEAT! All your ships were sunk! Press any key...                           ', 0
    msg_disc_en     db 'Opponent left the game! Press any key to exit...                             ', 0

    ships           db 4, 3, 3, 2, 2, 2, 1, 1, 1, 1

    lang            dq 0        ;;0 = русский, 1 = английский
    my_hp           dq 20
    cur_x           dq 0
    cur_y           dq 0
    ship_idx        dq 0
    ship_dir        dq 0
    placing         dq 1
    my_turn         dq 0
    net_fd          dq 0

    shake_off       dq 0
    flash_x         dq -1
    flash_y         dq -1

    ts_sec          dq 0
    ts_nsec         dq 55000000

section '.bss' writable
    my_board        rb 100
    en_board        rb 100
    pkt             rb 4

section '.text' executable

;;=== Вывод статусной строки (y=15, x=2) с учетом языка (rdi = ru, rsi = en) ===
show_status_msg:
    push rbp
    push rdi
    push rsi

    mov rdi, 15
    mov rsi, 2
    call move

    pop rsi
    pop rdi
    cmp qword [lang], 0
    je .use_ru
    mov rdi, rsi
.use_ru:
    xor rax, rax
    call printw
    call refresh
    pop rbp
    ret

;;=== Инициализация ncurses и запуск игры ===
start_game:
    push rbp

    mov rdi, 6                  ;;LC_ALL = 6 (поддержка кириллицы UTF-8)
    mov rsi, empty_str
    call setlocale

    call initscr
    call noecho
    call cbreak
    xor rdi, rdi
    call curs_set
    mov rdi, [stdscr]
    mov rsi, 1
    call keypad

    call start_color
    mov rdi, 1
    mov rsi, 2                  ;;зеленый (корабли)
    mov rdx, 0
    call init_pair
    mov rdi, 2
    mov rsi, 1                  ;;красный (попадания)
    mov rdx, 0
    call init_pair
    mov rdi, 3
    mov rsi, 6                  ;;голубой (промахи)
    mov rdx, 0
    call init_pair
    mov rdi, 4
    mov rsi, 3                  ;;желтый (предпросмотр корабля)
    mov rdx, 0
    call init_pair
    mov rdi, 5
    mov rsi, 7                  ;;белый на красном фоне (вспышка взрыва)
    mov rdx, 1
    call init_pair

    ;;этап 1: ручная расстановка кораблей
    call place_ships

    ;;показываем статус ожидания и обмениваемся 1 байтом готовности
    call draw_ui
    mov rdi, msg_wait_r_ru
    mov rsi, msg_wait_r_en
    call show_status_msg

    mov byte [pkt], 1
    mov rax, 1                  ;;sys_write (отправляем байт готовности)
    mov rdi, [net_fd]
    mov rsi, pkt
    mov rdx, 1
    syscall

.wait_ready_loop:
    mov rax, 45                 ;;sys_recvfrom (читаем 1 байт готовности от соперника)
    mov rdi, [net_fd]
    mov rsi, pkt
    mov rdx, 1
    mov r10, 0x40               ;;MSG_DONTWAIT
    xor r8, r8
    xor r9, r9
    syscall
    cmp rax, 0
    je .show_disc
    jg .check_ready_byte
    cmp rax, -11
    jne .show_disc

    call getch
    cmp rax, 'q'
    jne .wait_ready_loop
    call ask_surrender
    cmp rax, 1
    je .surrender_now
    jmp .wait_ready_loop

.check_ready_byte:
    cmp byte [pkt], 255
    je .enemy_surrendered

    mov qword [cur_x], 0
    mov qword [cur_y], 0

    ;;этап 2: основной игровой цикл
.game_loop:
    call draw_ui
    cmp qword [my_turn], 1
    je .our_move

    ;;--- ХОД ПРОТИВНИКА ---
.wait_enemy_shot:
    mov rax, 45                 ;;sys_recvfrom(net_fd, pkt, 2, MSG_DONTWAIT)
    mov rdi, [net_fd]
    mov rsi, pkt
    mov rdx, 2
    mov r10, 0x40
    xor r8, r8
    xor r9, r9
    syscall
    cmp rax, 0
    je .show_disc
    jg .process_enemy_pkt
    cmp rax, -11
    jne .show_disc

    call getch
    cmp rax, 'q'
    jne .wait_enemy_shot
    call ask_surrender
    cmp rax, 1
    je .surrender_now
    call draw_ui
    jmp .wait_enemy_shot

.process_enemy_pkt:
    cmp byte [pkt], 255         ;;код 255 = противник сдался
    je .enemy_surrendered

    movzx rax, byte [pkt]
    movzx rbx, byte [pkt + 1]
    mov [flash_y], rax
    mov [flash_x], rbx

    imul rax, 10
    add rax, rbx

    cmp byte [my_board + rax], 1
    je .got_hit

    cmp byte [my_board + rax], 0
    jne .send_miss
    mov byte [my_board + rax], 3
.send_miss:
    mov byte [pkt], 1
    mov byte [pkt + 1], 0
    mov rax, 1                  ;;sys_write
    mov rdi, [net_fd]
    mov rsi, pkt
    mov rdx, 2
    syscall
    mov qword [my_turn], 1
    jmp .game_loop

.got_hit:
    mov byte [my_board + rax], 2
    dec qword [my_hp]
    cmp qword [my_hp], 0
    je .we_lost

    mov byte [pkt], 2
    mov byte [pkt + 1], 0
    mov rax, 1
    mov rdi, [net_fd]
    mov rsi, pkt
    mov rdx, 2
    syscall

    mov rdi, 1
    call animate_hit
    jmp .game_loop

.we_lost:
    mov byte [pkt], 3
    mov byte [pkt + 1], 0
    mov rax, 1
    mov rdi, [net_fd]
    mov rsi, pkt
    mov rdx, 2
    syscall

    mov rdi, 1
    call animate_hit

    call draw_ui
    mov rdi, msg_lose_ru
    mov rsi, msg_lose_en
    call show_status_msg
    mov rdi, -1
    call timeout
    call getch
    jmp .game_exit

    ;;--- НАШ ХОД ---
.our_move:
    mov rax, 45
    mov rdi, [net_fd]
    mov rsi, pkt
    mov rdx, 2
    mov r10, 0x42               ;;MSG_PEEK | MSG_DONTWAIT
    xor r8, r8
    xor r9, r9
    syscall
    cmp rax, 0
    je .show_disc
    jg .enemy_surrendered
    cmp rax, -11
    jne .show_disc

    call getch
    cmp rax, -1
    je .our_move
    cmp rax, 'q'
    je .try_surrender
    cmp rax, 259                ;;KEY_UP
    je .up
    cmp rax, 258                ;;KEY_DOWN
    je .down
    cmp rax, 260                ;;KEY_LEFT
    je .left
    cmp rax, 261                ;;KEY_RIGHT
    je .right
    cmp rax, 10                 ;;Enter
    je .fire
    cmp rax, ' '                ;;Пробел
    je .fire
    jmp .our_move

.try_surrender:
    call ask_surrender
    cmp rax, 1
    je .surrender_now
    jmp .game_loop

.up:
    cmp qword [cur_y], 0
    je .our_move
    dec qword [cur_y]
    jmp .game_loop
.down:
    cmp qword [cur_y], 9
    je .our_move
    inc qword [cur_y]
    jmp .game_loop
.left:
    cmp qword [cur_x], 0
    je .our_move
    dec qword [cur_x]
    jmp .game_loop
.right:
    cmp qword [cur_x], 9
    je .our_move
    inc qword [cur_x]
    jmp .game_loop

.fire:
    mov rax, [cur_y]
    imul rax, 10
    add rax, [cur_x]
    cmp byte [en_board + rax], 0
    jne .our_move

    mov rbx, [cur_y]
    mov [pkt], bl
    mov [flash_y], rbx
    mov rbx, [cur_x]
    mov [pkt + 1], bl
    mov [flash_x], rbx

    mov rax, 1                  ;;sys_write
    mov rdi, [net_fd]
    mov rsi, pkt
    mov rdx, 2
    syscall

.wait_shot_res:
    mov rax, 45
    mov rdi, [net_fd]
    mov rsi, pkt
    mov rdx, 2
    mov r10, 0x40
    xor r8, r8
    xor r9, r9
    syscall
    cmp rax, 0
    je .show_disc
    jg .got_shot_res
    cmp rax, -11
    jne .show_disc
    jmp .wait_shot_res

.got_shot_res:
    cmp byte [pkt], 255
    je .enemy_surrendered

    mov rax, [cur_y]
    imul rax, 10
    add rax, [cur_x]

    cmp byte [pkt], 1
    je .our_miss
    cmp byte [pkt], 2
    je .our_hit
    cmp byte [pkt], 3
    je .we_won
    jmp .game_loop

.our_miss:
    mov byte [en_board + rax], 3
    mov qword [my_turn], 0
    jmp .game_loop

.our_hit:
    mov byte [en_board + rax], 2
    mov rdi, 2
    call animate_hit
    jmp .game_loop

.we_won:
    mov byte [en_board + rax], 2
    mov rdi, 2
    call animate_hit
    call draw_ui
    mov rdi, msg_win_ru
    mov rsi, msg_win_en
    call show_status_msg
    mov rdi, -1
    call timeout
    call getch
    jmp .game_exit

.surrender_now:
    mov byte [pkt], 255
    mov byte [pkt + 1], 0
    mov rax, 1
    mov rdi, [net_fd]
    mov rsi, pkt
    mov rdx, 2
    syscall
    jmp .game_exit

.enemy_surrendered:
    call draw_ui
    mov rdi, msg_win_sur_ru
    mov rsi, msg_win_sur_en
    call show_status_msg
    mov rdi, -1
    call timeout
    call getch
    jmp .game_exit

.show_disc:
    call draw_ui
    mov rdi, msg_disc_ru
    mov rsi, msg_disc_en
    call show_status_msg
    mov rdi, -1
    call timeout
    call getch

.game_exit:
    call endwin
    pop rbp
    ret
    
include 'place.asm'
include 'ui.asm'