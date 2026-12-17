;;=== Вопрос подтверждения сдачи (выход: rax = 1 да, 0 нет) ===
ask_surrender:
    push rbp
    mov rdi, msg_surr_ru
    mov rsi, msg_surr_en
    call show_status_msg

    mov rdi, -1
    call timeout
    call getch
    mov rbx, rax

    mov rdi, 100
    call timeout

    cmp rbx, 'y'
    je .yes
    cmp rbx, 'Y'
    je .yes
    xor rax, rax
    pop rbp
    ret
.yes:
    mov rax, 1
    pop rbp
    ret

;;=== Анимация тряски и вспышки при попадании ===
animate_hit:
    push rbp
    push r14
    push r15
    mov r14, rdi
    mov r15, 6

.shake_loop:
    test r15, 1
    jz .shift_right
    mov qword [shake_off], -1
    jmp .do_frame
.shift_right:
    mov qword [shake_off], 1

.do_frame:
    call draw_ui

    mov rdi, [flash_y]
    add rdi, 3
    mov rsi, [flash_x]
    shl rsi, 1
    add rsi, [shake_off]
    cmp r14, 1
    je .fl_my
    add rsi, 36
    jmp .fl_draw
.fl_my:
    add rsi, 8
.fl_draw:
    call move
    mov rdi, '@' or 0x500
    call addch
    call refresh

    mov rax, 35
    mov rdi, ts_sec
    xor rsi, rsi
    syscall

    dec r15
    jnz .shake_loop

    mov qword [shake_off], 0
    mov qword [flash_x], -1
    mov qword [flash_y], -1
    pop r15
    pop r14
    pop rbp
    ret

;;=== Отрисовка координатной сетки, двух полей и курсора ===
draw_ui:
    push rbp
    call clear

    ;;заголовок "МОЕ ПОЛЕ" / "MY BOARD"
    mov rdi, 1
    mov rsi, 8
    add rsi, [shake_off]
    call move
    cmp qword [lang], 0
    je .t_my_ru
    mov rdi, title_my_en
    jmp .t_my_pr
.t_my_ru:
    mov rdi, title_my_ru
.t_my_pr:
    xor rax, rax
    call printw

    ;;заголовок "ПОЛЕ ВРАГА" / "ENEMY BOARD"
    mov rdi, 1
    mov rsi, 36
    add rsi, [shake_off]
    call move
    cmp qword [lang], 0
    je .t_en_ru
    mov rdi, title_en_en
    jmp .t_en_pr
.t_en_ru:
    mov rdi, title_en_ru
.t_en_pr:
    xor rax, rax
    call printw

    ;;буквы столбцов A..J
    mov rdi, 2
    mov rsi, 8
    add rsi, [shake_off]
    call move
    mov rdi, cols_hdr
    xor rax, rax
    call printw

    mov rdi, 2
    mov rsi, 36
    add rsi, [shake_off]
    call move
    mov rdi, cols_hdr
    xor rax, rax
    call printw

    xor r12, r12
.row_loop:
    mov rdi, r12
    add rdi, 3
    mov rsi, 5
    add rsi, [shake_off]
    call move
    mov rdi, fmt_row
    mov rsi, r12
    inc rsi
    xor rax, rax
    call printw

    mov rdi, r12
    add rdi, 3
    mov rsi, 33
    add rsi, [shake_off]
    call move
    mov rdi, fmt_row
    mov rsi, r12
    inc rsi
    xor rax, rax
    call printw

    xor r13, r13
.col_loop:
    mov rdi, r12
    add rdi, 3
    mov rsi, r13
    shl rsi, 1
    add rsi, 8
    add rsi, [shake_off]
    call move

    mov rax, r12
    imul rax, 10
    add rax, r13
    movzx rbx, byte [my_board + rax]
    call cell_to_char
    call addch

    mov rdi, r12
    add rdi, 3
    mov rsi, r13
    shl rsi, 1
    add rsi, 36
    add rsi, [shake_off]
    call move

    mov rax, r12
    imul rax, 10
    add rax, r13
    movzx rbx, byte [en_board + rax]
    call cell_to_char
    call addch

    cmp qword [placing], 0
    jne .next_col
    cmp qword [my_turn], 1
    jne .next_col
    cmp r12, [cur_y]
    jne .next_col
    cmp r13, [cur_x]
    jne .next_col

    mov rdi, r12
    add rdi, 3
    mov rsi, r13
    shl rsi, 1
    add rsi, 35
    add rsi, [shake_off]
    call move
    mov rdi, '['
    call addch

    mov rdi, r12
    add rdi, 3
    mov rsi, r13
    shl rsi, 1
    add rsi, 37
    add rsi, [shake_off]
    call move
    mov rdi, ']'
    call addch

.next_col:
    inc r13
    cmp r13, 10
    jl .col_loop
    inc r12
    cmp r12, 10
    jl .row_loop

    cmp qword [placing], 1
    jne .draw_status

    call can_place
    mov r14, rax
    mov rax, [ship_idx]
    movzx r15, byte [ships + rax]
    mov r12, [cur_y]
    mov r13, [cur_x]

.prev_loop:
    mov rdi, r12
    add rdi, 3
    mov rsi, r13
    shl rsi, 1
    add rsi, 8
    add rsi, [shake_off]
    call move

    cmp r14, 1
    je .prev_ok
    mov rdi, 'X' or 0x200
    jmp .prev_draw
.prev_ok:
    mov rdi, '#' or 0x400
.prev_draw:
    call addch

    cmp qword [ship_dir], 0
    je .prev_h
    inc r12
    jmp .prev_next
.prev_h:
    inc r13
.prev_next:
    dec r15
    jnz .prev_loop

.draw_status:
    mov rdi, 15
    mov rsi, 2
    call move

    cmp qword [placing], 1
    je .st_place
    cmp qword [my_turn], 1
    je .st_turn

    cmp qword [lang], 0
    je .st_wait_ru
    mov rdi, msg_wait_en
    jmp .st_print
.st_wait_ru:
    mov rdi, msg_wait_ru
    jmp .st_print

.st_place:
    mov rax, [ship_idx]
    movzx rsi, byte [ships + rax]
    cmp qword [lang], 0
    je .st_pl_ru
    mov rdi, msg_place_en
    jmp .st_print
.st_pl_ru:
    mov rdi, msg_place_ru
    jmp .st_print

.st_turn:
    cmp qword [lang], 0
    je .st_turn_ru
    mov rdi, msg_turn_en
    jmp .st_print
.st_turn_ru:
    mov rdi, msg_turn_ru

.st_print:
    xor rax, rax
    call printw
    call refresh
    pop rbp
    ret

cell_to_char:
    cmp rbx, 1
    je .ship
    cmp rbx, 2
    je .hit
    cmp rbx, 3
    je .miss
    mov rdi, '.'
    ret
.ship:
    mov rdi, '#' or 0x100
    ret
.hit:
    mov rdi, 'X' or 0x200
    ret
.miss:
    mov rdi, '*' or 0x300
    ret
