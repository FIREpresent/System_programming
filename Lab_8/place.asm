;;=== Ручная расстановка 10 кораблей ===
place_ships:
    push rbp
    mov rdi, 100
    call timeout

.pl_redraw:
    cmp qword [ship_idx], 10
    jge .pl_done
    call draw_ui

.pl_loop:
    mov rax, 45
    mov rdi, [net_fd]
    mov rsi, pkt
    mov rdx, 1
    mov r10, 0x42               ;;MSG_PEEK | MSG_DONTWAIT
    xor r8, r8
    xor r9, r9
    syscall

    cmp rax, 0
    je .pl_disc
    jg .pl_enemy_ready
    cmp rax, -11
    jne .pl_disc
    jmp .pl_input

.pl_enemy_ready:
    cmp byte [pkt], 255
    je .pl_enemy_surr

.pl_input:
    call getch
    cmp rax, -1
    je .pl_loop
    cmp rax, 'q'
    je .pl_ask_surr
    cmp rax, 'r'
    je .rotate
    cmp rax, 'R'
    je .rotate
    cmp rax, 259
    je .p_up
    cmp rax, 258
    je .p_down
    cmp rax, 260
    je .p_left
    cmp rax, 261
    je .p_right
    cmp rax, 10
    je .try_put
    cmp rax, ' '
    je .try_put
    jmp .pl_loop

.pl_ask_surr:
    call ask_surrender
    cmp rax, 1
    jne .pl_redraw
    mov byte [pkt], 255
    mov rax, 1
    mov rdi, [net_fd]
    mov rsi, pkt
    mov rdx, 1
    syscall
    call endwin
    xor rdi, rdi
    call exit

.pl_enemy_surr:
    call draw_ui
    mov rdi, msg_win_sur_ru
    mov rsi, msg_win_sur_en
    call show_status_msg
    mov rdi, -1
    call timeout
    call getch
    call endwin
    xor rdi, rdi
    call exit

.pl_disc:
    call draw_ui
    mov rdi, msg_disc_ru
    mov rsi, msg_disc_en
    call show_status_msg
    mov rdi, -1
    call timeout
    call getch
    call endwin
    xor rdi, rdi
    call exit

.rotate:
    xor qword [ship_dir], 1
    call clamp_cursor
    jmp .pl_redraw

.p_up:
    cmp qword [cur_y], 0
    je .pl_loop
    dec qword [cur_y]
    jmp .pl_redraw

.p_down:
    mov rax, [ship_idx]
    movzx rbx, byte [ships + rax]
    mov rcx, 9
    cmp qword [ship_dir], 1
    jne .chk_y
    mov rcx, 10
    sub rcx, rbx
.chk_y:
    cmp [cur_y], rcx
    jge .pl_loop
    inc qword [cur_y]
    jmp .pl_redraw

.p_left:
    cmp qword [cur_x], 0
    je .pl_loop
    dec qword [cur_x]
    jmp .pl_redraw

.p_right:
    mov rax, [ship_idx]
    movzx rbx, byte [ships + rax]
    mov rcx, 9
    cmp qword [ship_dir], 0
    jne .chk_x
    mov rcx, 10
    sub rcx, rbx
.chk_x:
    cmp [cur_x], rcx
    jge .pl_loop
    inc qword [cur_x]
    jmp .pl_redraw

.try_put:
    call can_place
    cmp rax, 1
    jne .pl_loop

    mov rax, [ship_idx]
    movzx rcx, byte [ships + rax]
    mov r8, [cur_x]
    mov r9, [cur_y]
.put_seg:
    mov rax, r9
    imul rax, 10
    add rax, r8
    mov byte [my_board + rax], 1
    cmp qword [ship_dir], 0
    je .put_h
    inc r9
    jmp .put_next
.put_h:
    inc r8
.put_next:
    loop .put_seg

    inc qword [ship_idx]
    mov qword [cur_x], 0
    mov qword [cur_y], 0
    jmp .pl_redraw

.pl_done:
    mov qword [placing], 0
    pop rbp
    ret

;;=== Поправка координат при повороте корабля у края поля ===
clamp_cursor:
    mov rax, [ship_idx]
    movzx rbx, byte [ships + rax]
    mov rcx, 10
    sub rcx, rbx
    cmp qword [ship_dir], 0
    je .cl_h
    cmp [cur_y], rcx
    jle .cl_ret
    mov [cur_y], rcx
    ret
.cl_h:
    cmp [cur_x], rcx
    jle .cl_ret
    mov [cur_x], rcx
.cl_ret:
    ret

;;=== Проверка: можно ли поставить текущий корабль ===
can_place:
    mov rax, [ship_idx]
    movzx rcx, byte [ships + rax]
    mov r8, [cur_x]
    mov r9, [cur_y]

.seg_loop:
    mov r10, -1
.dy_loop:
    mov r11, -1
.dx_loop:
    mov rax, r9
    add rax, r10
    cmp rax, 0
    jl .next_dx
    cmp rax, 9
    jg .next_dx

    mov rdx, r8
    add rdx, r11
    cmp rdx, 0
    jl .next_dx
    cmp rdx, 9
    jg .next_dx

    imul rax, 10
    add rax, rdx
    cmp byte [my_board + rax], 0
    jne .bad_place

.next_dx:
    inc r11
    cmp r11, 1
    jle .dx_loop
    inc r10
    cmp r10, 1
    jle .dy_loop

    cmp qword [ship_dir], 0
    je .cp_h
    inc r9
    jmp .cp_next
.cp_h:
    inc r8
.cp_next:
    loop .seg_loop

    mov rax, 1
    ret
.bad_place:
    xor rax, rax
    ret
