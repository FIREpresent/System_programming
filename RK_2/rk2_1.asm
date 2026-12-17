format ELF64
public _start

extrn initscr
extrn start_color
extrn init_pair
extrn getmaxx
extrn getmaxy
extrn noecho
extrn cbreak
extrn curs_set
extrn stdscr
extrn move
extrn timeout
extrn addch
extrn refresh
extrn getch
extrn endwin
extrn exit

section '.data' writable
    xmax dq 80
    ymax dq 24
    y_mid dq 12
    amp dq 8 ;;амплитуда волны A
    half_period dq 8 ;;половина периода T/2 (T = 16)
    step_in_hp dq 4 ;;счетчик шагов внутри полупериода, то есть старт с середины, чтобы конец был из y_mid
    dir_y dq -1 ;;направление по вертикали, -1 - это вверх, +1 - это вниз,
    cur_x dq 0
    cur_y dq 12
    palette dq 0

section '.text' executable

_start:
    call initscr
    call noecho
    call cbreak

    xor rdi, rdi
    call curs_set ;;скрываем системный курсор для чистоты отрисовки

    mov rdi, [stdscr] ;;размеры окна терминала
    call getmaxx
    mov [xmax], rax

    mov rdi, [stdscr]
    call getmaxy
    mov [ymax], rax

    xor rdx, rdx ;;тут надо вычислить центральную линию экрана y_mid = ymax / 2
    mov rcx, 2
    div rcx
    mov [y_mid], rax
    mov [cur_y], rax

    call start_color ;;цвет следа, то есть палитра 1: зеленый фон, белый символ
    mov rdi, 1 ;;номер палитры = 1
    mov rsi, 7 ;;COLOR_WHITE = 7
    mov rdx, 2 ;;COLOR_GREEN = 2
    call init_pair

    mov rax, 0x20
    or rax, 0x100
    mov [palette], rax ;;символ пробела с палитрой 1

    ;;задержка опроса клавиатуры 100 мс
    mov rdi, 100
    call timeout

.main_loop:
    mov rdi, [cur_y]
    mov rsi, [cur_x]
    call move

    mov rdi, [palette]
    call addch  ;;цветной пробел и обновление экрана
    call refresh

    call getch
    cmp rax, 'q' ;;чисто для себя релизую выход по нажатию кнопки q
    je .finish

    ;;движение по x вправо
    inc qword [cur_x]
    mov rax, [cur_x]
    cmp rax, [xmax]
    jl .move_y

    ;;если упёрся в край правый, то начинаю заново с левого края
    mov qword [cur_x], 0
    mov rax, [y_mid]
    mov [cur_y], rax
    mov qword [step_in_hp], 4
    mov qword [dir_y], -1
    jmp .main_loop

.move_y:
    ;;сдвиг координаты y на +1 или -1, чтобы делать треугольник
    mov rax, [cur_y]
    add rax, [dir_y]

    ;;защита от выхода за верхнюю и нижнюю границы экрана
    cmp rax, 0
    jl .top
    mov rbx, [ymax]
    dec rbx
    cmp rax, rbx
    jg .bottom
    jmp .save_y

.top: ;;если вышел за пределы экрана, что y < 0, то нужно занулить его координату (y = 0) и закинуть в save_y для сохранения
    xor rax, rax
    jmp .save_y
.bottom: 
    mov rax, rbx ;;такая же ситуация, но тут уже делаем чтобы тогда y был равен высоте экрана

.save_y:
    mov [cur_y], rax ;;сохранение итоговой координаты

    ;;каждые T/2 шагов нужно проверять с мену направления амплитуды волны
    inc qword [step_in_hp]
    mov rax, [step_in_hp]
    cmp rax, [half_period]
    jl .main_loop

    mov qword [step_in_hp], 0
    neg qword [dir_y] ;;смена направления с -1 на +1 и наоборот
    jmp .main_loop

.finish:
    call endwin
    xor rdi, rdi
    call exit
