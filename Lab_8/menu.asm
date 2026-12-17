format ELF64
public _start

extrn printf
extrn scanf
extrn getchar
extrn system
extrn setlocale
extrn fflush
extrn exit

section '.data' writable
    empty_str       db 0
    fmt_int         db '%d', 0

    ; Русское главное меню
    title_ru        db 10, 27, '[1;36m', '========================================', 10
                    db '              МОРСКОЙ БОЙ', 10
                    db '========================================', 27, '[0m', 10, 0
    menu_ru         db '  1. Подключиться к серверу', 10
                    db '  2. Создать игру', 10
                    db '  3. Настройки', 10
                    db '  0. Выход', 10, 10
                    db 'Выберите действие: ', 0
    settings_ru     db 10, 27, '[1;36m', '=============== НАСТРОЙКИ ===============', 27, '[0m', 10
                    db '  1. Русский язык', 10
                    db '  2. English language', 10
                    db '  0. Назад', 10, 10
                    db 'Выберите язык: ', 0

    ; Английское главное меню
    title_en        db 10, 27, '[1;36m', '========================================', 10
                    db '               BATTLESHIP', 10
                    db '========================================', 27, '[0m', 10, 0
    menu_en         db '  1. Connect to server', 10
                    db '  2. Create game', 10
                    db '  3. Settings', 10
                    db '  0. Exit', 10, 10
                    db 'Choose an option: ', 0
    settings_en     db 10, 27, '[1;36m', '================ SETTINGS =================', 27, '[0m', 10
                    db '  1. Russian language', 10
                    db '  2. English language', 10
                    db '  0. Back', 10, 10
                    db 'Choose language: ', 0

    msg_bad_ru      db 'Неверный ввод. Выберите пункт из меню.', 10, 0
    msg_bad_en      db 'Invalid input. Choose an option from the menu.', 10, 0
    msg_lang_ru     db 'Язык меню изменён на русский.', 10, 0
    msg_lang_en     db 'Menu language changed to English.', 10, 0
    msg_start_ru    db 10, 'Запуск...', 10, 0
    msg_start_en    db 10, 'Starting...', 10, 0

    client_cmd_ru   db './client 0', 0
    client_cmd_en   db './client 1', 0
    server_cmd_ru   db './server 0', 0
    server_cmd_en   db './server 1', 0

section '.bss' writable
    choice          rd 1
    language        rd 1       ; 0 = русский, 1 = English

section '.text' executable

_start:

    ; Устанавливаем локаль, чтобы русский текст корректно отображался.
    mov rdi, 6                  ; LC_ALL
    mov rsi, empty_str          ; системная локаль из окружения
    call setlocale

    mov dword [language], 0     ; по умолчанию русский язык

.menu_loop:
    cmp dword [language], 0
    jne .show_menu_en

    mov rdi, title_ru
    xor eax, eax
    call printf
    mov rdi, menu_ru
    xor eax, eax
    call printf
    jmp .read_menu

.show_menu_en:
    mov rdi, title_en
    xor eax, eax
    call printf
    mov rdi, menu_en
    xor eax, eax
    call printf

.read_menu:
    mov dword [choice], -1
    mov rdi, fmt_int
    mov rsi, choice
    xor eax, eax
    call scanf

    cmp eax, 1
    je .menu_choice_ready
    cmp eax, -1               ; EOF: завершаем программу
    je .quit
    call flush_input_line
    call print_bad_input
    jmp .menu_loop

.menu_choice_ready:
    mov eax, [choice]
    cmp eax, 1
    je .connect_game
    cmp eax, 2
    je .create_game
    cmp eax, 3
    je .settings
    cmp eax, 0
    je .quit
    call print_bad_input
    jmp .menu_loop

.connect_game:
    cmp dword [language], 0
    jne .connect_en
    mov rdi, msg_start_ru
    xor eax, eax
    call printf
    xor edi, edi
    call fflush               ; выводим меню до запуска дочерней программы
    mov rdi, client_cmd_ru
    call system
    jmp .menu_loop
.connect_en:
    mov rdi, msg_start_en
    xor eax, eax
    call printf
    xor edi, edi
    call fflush
    mov rdi, client_cmd_en
    call system
    jmp .menu_loop

.create_game:
    cmp dword [language], 0
    jne .create_en
    mov rdi, msg_start_ru
    xor eax, eax
    call printf
    xor edi, edi
    call fflush
    mov rdi, server_cmd_ru
    call system
    jmp .menu_loop
.create_en:
    mov rdi, msg_start_en
    xor eax, eax
    call printf
    xor edi, edi
    call fflush
    mov rdi, server_cmd_en
    call system
    jmp .menu_loop

.settings:
    cmp dword [language], 0
    jne .show_settings_en
    mov rdi, settings_ru
    xor eax, eax
    call printf
    jmp .read_settings
.show_settings_en:
    mov rdi, settings_en
    xor eax, eax
    call printf

.read_settings:
    mov dword [choice], -1
    mov rdi, fmt_int
    mov rsi, choice
    xor eax, eax
    call scanf
    cmp eax, 1
    je .settings_choice_ready
    cmp eax, -1
    je .quit
    call flush_input_line
    call print_bad_input
    jmp .settings

.settings_choice_ready:
    mov eax, [choice]
    cmp eax, 1
    je .set_russian
    cmp eax, 2
    je .set_english
    cmp eax, 0
    je .menu_loop
    call print_bad_input
    jmp .settings

.set_russian:
    mov dword [language], 0
    mov rdi, msg_lang_ru
    xor eax, eax
    call printf
    jmp .menu_loop

.set_english:
    mov dword [language], 1
    mov rdi, msg_lang_en
    xor eax, eax
    call printf
    jmp .menu_loop

.quit:
    xor edi, edi
    call exit

; Удаляет остаток ошибочной строки ввода до Enter.
flush_input_line:
    push rbp                  ; выравниваем стек перед вызовами libc
.flush_loop:
    call getchar
    cmp eax, 10
    je .flush_done
    cmp eax, -1
    jne .flush_loop
.flush_done:
    pop rbp
    ret

print_bad_input:
    push rbp                  ; выравниваем стек перед вызовами libc
    cmp dword [language], 0
    jne .bad_en
    mov rdi, msg_bad_ru
    xor eax, eax
    call printf
    pop rbp
    ret
.bad_en:
    mov rdi, msg_bad_en
    xor eax, eax
    call printf
    pop rbp
    ret
