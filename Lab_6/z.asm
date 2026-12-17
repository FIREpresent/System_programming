format ELF64

public _start

extrn initscr
extrn start_color
extrn init_pair
extrn getmaxx
extrn getmaxy
extrn noecho
extrn cbreak
;extrn keypad
extrn stdscr
extrn nodelay
extrn move
extrn timeout
extrn addch
extrn refresh
extrn getch
extrn endwin
extrn exit

section '.bss' writable
    xmax dq 1
    ymax dq 1
    palette1 dq 1
    palette2 dq 2

section '.data' writable
    speed dq 500

section '.text' executable
_start:
    call initscr

    xor rdi, rdi
    mov rdi, [stdscr]
    call getmaxx
    dec rax
    mov [xmax], rax
    call getmaxy
    mov [ymax], rax

    call start_color

    mov rdx, 1
    mov rsi, 1
    mov rdi, 1
    call init_pair

    mov rdx, 0
    mov rsi, 0
    mov rdi, 2
    call init_pair

    call refresh
    call noecho
    call cbreak
    
    mov rdi, [stdscr]
    mov rsi, 1
    call mkeypad

    mov rax, 0x20
    or rax, 0x100
    mov [palette1], rax

    mov rax, 0x20
    or rax, 0x200
    mov [palette2], rax

.start_point_red:
    xor r12, r12
    xor r13, r13
    xor r14, r14
    xor r15, r15

    .print_loop_red:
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
        mov rdi, [palette2]
        call process_movement_step
        
        cmp r15, 1
        je .start_point_red
        jmp .print_loop_black

leave_out:
    call endwin
    call exit

process_movement_step:
    sub rsp, 8

    mov rbp, rdi

    mov rdi, r12
    mov rsi, r13
    call move

    mov rdi, [speed]
    call timeout
    
    mov rdi, rbp
    call addch
    call refresh

    call getch
    
    cmp rax, -1
    je .calc_route
    
    cmp rax, 's'
    je leave_out
    
    cmp rax, 'y'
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
            add rsp, 8
            ret

vertical_flag_change:
    cmp r13, [xmax]
    je .screen_filled

    inc r13
    xor r14, 1
    ret

    .screen_filled:
        mov r15, 1
        ret

speed_change:
    push rax
    push rbx
    push rdx

    mov rax, [speed]
    cmp rax, 125
    jg .simple_div

    .start_value:
        mov rax, 500
        jmp .end_speed_change

    .simple_div:
        mov rbx, 2
        xor rdx, rdx
        div rbx

    .end_speed_change:
        mov [speed], rax

    pop rdx
    pop rbx
    pop rax
    ret

mkeypad:
    push rbp
    mov rbp, rsp

    call getch
    and rax, 0xFF
    cmp rax, 27 
    
    jne .done

    mov rdi, [stdscr]
    mov rsi, 1
    call nodelay

    call getch
    and rax, 0xFF
    cmp rax, '['
    jne .restore_esc

    call getch
    and rax, 0xFF
    push rax
    push rax


    mov rdi, [stdscr]
    xor rsi, rsi
    call nodelay

    pop rax
    pop rax

    cmp rax, 'A'
    je .up
    cmp rax, 'B'
    je .down
    cmp rax, 'C'
    je .right
    cmp rax, 'D'
    je .left
    jmp .done

.up:
    mov rax, 259
    jmp .done
.down:
    mov rax, 258
    jmp .done
.right:
    mov rax, 261
    jmp .done
.left:
    mov rax, 260
    jmp .done

.restore_esc:
    mov rdi, [stdscr]
    xor rsi, rsi
    call nodelay
    mov rax, 27

.done:
    pop rbp
    ret


