format elf64                    ; Задаем формат выходного файла (64-битный ELF для Linux)
	public _start               ; Делаем метку _start видимой для линкера (точка входа)
	include 'func.asm'          ; Подключаем внешний файл с функциями ввода-вывода

section '.bss' writable         ; Секция для неинициализированных данных (доступна для записи)
	
	buffer_begin rq 1           ; Выделяем 8 байт (qword) для адреса начала нашего стека в куче
	buffer_end rq 1             ; Выделяем 8 байт (qword) для текущего адреса конца стека в куче
	buffer rb 100               ; Выделяем массив из 100 байт для ввода команд с клавиатуры
    output_buffer rb 100
    trash_buf rb 1 

section '.data' writable    ; Секция для инициализированных данных (констант и строк)
	push_word db "push", 0      ; Строка-шаблон "push" с нулем на конце для сравнения
	pop_front_word db "pop front", 0
    even_count_word db "even count", 0
    last_one_count_word db "last one count", 0
    end_word db "exit",0        ; Строка-шаблон "exit" с нулем на конце для сравнения
	fill_random_word db "fill random", 0
    
    msg_fill_count db "Enter count of random numbers: ", 0
    msg_error db 'kernel can not get memory',0xa,0 ; Сообщение об ошибке выделения памяти
    msg_last_one_output db 'Numbers ending with one count: ', 0
	msg_input db 'Enter value: ',0 ; Приглашение к вводу значения для стека
	msg_even_output db 'Even numbers count: ', 0
    msg_popped_front_output db 'Popped from front: ', 0
	msg_begin db 'Enter command: ',0 ; Главное приглашение к вводу команды

section '.text' executable      ; Секция с исполняемым кодом программы
	
_start:                         ; Точка входа в программу
	;; Получаем начальное значение адреса кучи
	xor rdi,rdi                 ; Обнуляем RDI (аргумент sys_brk: 0 означает "вернуть текущий конец")
	mov rax, 12                 ; Помещаем номер системного вызова sys_brk (12) в регистр RAX
	syscall                     ; Вызываем ядро Linux
	cmp rax, 0                  ; Сравниваем возвращенный адрес с нулем
	jl error                    ; Если адрес отрицательный (ошибка), прыгаем на метку error

	mov [buffer_begin], rax     ; Сохраняем начальный адрес кучи как дно нашего стека
	mov [buffer_end], rax       ; Инициализируем указатель конца стека этим же адресом
	
loop_main:                      ; Метка начала главного цикла программы
	mov rsi, msg_begin          ; Загружаем в RSI адрес строки "Enter command: "
	call print_str              ; Вызываем функцию печати строки на экран
loop_other:                     ; Метка внутреннего цикла (повторный ввод при ошибке)
	mov rsi, buffer             ; Загружаем в RSI адрес буфера для ввода строки
	call input_keyboard         ; Вызываем функцию чтения строки с клавиатуры

    mov rdi, even_count_word
	call equal_string     
	cmp rax,1                 
	je even_number_action

    mov rdi, last_one_count_word
	call equal_string     
	cmp rax,1                 
	je last_one_count_action    
	
    mov rdi, push_word          ; Загружаем в RDI адрес строки-эталона "push"
	call equal_string           ; Сравниваем ввод пользователя с "push"
	cmp rax,1                   ; Проверяем, вернула ли функция равенство (1)
	je push_action              ; Если строки равны, прыгаем на обработку команды push
	
    mov rdi, pop_front_word           ; Загружаем в RDI адрес строки-эталона "pop"
	call equal_string           ; Сравниваем ввод пользователя с "pop"
	cmp rax,1                   ; Проверяем, вернула ли функция равенство (1)
	je pop_front_action              ; Если строки равны, прыгаем на обработку команды pop
	
    mov rdi, end_word           ; Загружаем в RDI адрес строки-эталона "exit"
	call equal_string           ; Сравниваем ввод пользователя с "exit"
	cmp rax,1                   ; Проверяем, вернула ли функция равенство (1)
	je end_action               ; Если строки равны, прыгаем на выход из программы
	
    jmp loop_other              ; Если ни одна команда не подошла, идем на повторный ввод

pop_front_action:
    call new_line
    mov rax, [buffer_begin]
    cmp rax, [buffer_end]
    je loop_main

    mov rsi, msg_popped_front_output
    call print_str

    mov rax, 1
    mov rdi, 1
    mov rsi, [buffer_begin]
    mov rdx, 1
    syscall
    
    call new_line
    mov rsi, [buffer_begin]
    .shift_iter:
        mov rdi, rsi
        inc rsi

        cmp rsi, [buffer_end]
        je .shift_done

        mov dl, [rsi]
        mov [rdi], dl
        jmp .shift_iter

    .shift_done:
        mov rdi, [buffer_end]

        sub rdi, 1
        mov rax, 12
        syscall
        cmp rax, 0
        jl error
        mov [buffer_end], rax

        jmp loop_main

	
push_action:                    
	call new_line               
	mov rdi, [buffer_end]       
	add rdi, 1                  ; Расширяем кучу на 1 байт
	mov rax, 12                 
	syscall                     
	cmp rax, 0                  
	jl error                    
	
	mov rsi, msg_input          
	call print_str              
	
	; --- ИСПРАВЛЕНО: Вычисление адреса записи и очистка Enter ---
	mov rsi, [buffer_end]       ; Будем писать по старому адресу buffer_end (в выделенный байт)
	mov [buffer_end], rax       ; Сохраняем новый адрес конца кучи
	
	mov rdi, 0                  ; stdin
	mov rdx, 1                  ; Читаем 1 полезный байт (цифру)
	mov rax, 0                  ; sys_read
	syscall                     

	; Избавляемся от застрявшего в буфере переноса строки (\n)
	mov rdi, 0
	mov rsi, trash_buf          ; Считываем символ Enter в мусорный буфер
	mov rdx, 1
	mov rax, 0
	syscall

	jmp loop_main

even_number_action:
    call new_line

    mov rsi, msg_even_output
    call print_str
    
    xor rdx, rdx
    mov rsi, [buffer_begin]     ; Инициализируем итератор началом кучи

    .even_iter:
        cmp rsi, [buffer_end]       ; Проверяем, не дошли ли до конца (сначала проверка!)
        je .even_iter_done

        mov al, [rsi]               ; Читаем 1 байт из кучи

    ; Фильтр: убедимся, что это цифра (ASCII от '0' до '9')
        cmp al, '0'
        jl .continue
        cmp al, '9'
        jg .continue

        test al, 1                  ; Проверяем младший бит
        jnz .continue               ; Если бит установлен — число нечетное

        .is_even:
            inc rdx                     ; Если четное — увеличиваем счетчик

        .continue:
            inc rsi                     ; Переходим к следующему байту кучи
            jmp .even_iter

    .even_iter_done:
        mov rax, rdx
        mov rsi, output_buffer
        call number_str

        mov rsi, output_buffer
        call print_str
        call new_line
        jmp loop_main

last_one_count_action:
    call new_line

    mov rsi, msg_last_one_output
    call print_str

    xor rdx, rdx
    mov rsi, [buffer_begin]
    .iter:
	    cmp rsi, [buffer_end]       ; Проверяем, не уперлись ли в конец кучи
	    je .iter_done

	    mov al, [rsi]               ; Читаем 1 байт (текущую цифру) из кучи
	    cmp al, '1'                 ; Проверяем, равна ли она ASCII-символу '1'
	    jne .not_one                ; Если не равна, идем дальше

        .one:
	        inc rdx                     ; Если это символ '1', увеличиваем счетчик

        .not_one:
	        inc rsi                     ; Продвигаем итератор кучи строго на 1 байт вперед
	        jmp .iter

    .iter_done:
	    mov rax, rdx                ; Переносим итоговое число в RAX
	    mov rsi, output_buffer
	    call number_str             ; Конвертируем число в строку

	    mov rsi, output_buffer
	    call print_str              ; Выводим результат на экран
	    call new_line
	    jmp loop_main


    .not_found:
        jmp loop_main
        
fill_random_action:
    call new_line
    mov rsi, msg_fill_count     ; Выводим "Enter count of random numbers: "
    call print_str

    mov rsi, buffer             ; Читаем с клавиатуры, сколько чисел сгенерировать
    call input_keyboard         ; Например, пользователь ввел строку "5"
    
    mov rsi, buffer
    call str_number             ; Внешняя функция (из func.asm), переводит строку в число в RAX
    cmp rax, 0
    jle loop_main               ; Если ввели 0 или меньше, возвращаемся в меню
    
    mov rcx, rax                ; RCX будет счетчиком цикла (количество чисел)

.fill_loop:
    push rcx                    ; Сохраняем счетчик цикла, так как syscall его затрет

    ; --- 1. Выделяем 1 байт в куче под новое число ---
    mov rdi, [buffer_end]       
    add rdi, 1                  
    mov rax, 12                 ; sys_brk
    syscall                     
    cmp rax, 0                  
    jl error
    
    mov r8, [buffer_end]        ; R8 = адрес, куда запишем случайное число (старый buffer_end)
    mov [buffer_end], rax       ; Обновляем buffer_end на новое значение из RAX

    ; --- 2. Системный вызов sys_getrandom для получения 1 случайного байта ---
    mov rax, 318                ; Номер системного вызова sys_getrandom
    mov rsi, 0                  ; Флаги (0 — безопасный режим urandom)
    mov rdi, r8                 ; Куда записать случайный байт (прямо в нашу ячейку кучи!)
    mov rdx, 1                  ; Сколько байт запросить — 1 байт
    syscall

    ; --- 3. Превращаем случайный байт в ASCII-цифру от '0' до '9' ---
    movzx rax, byte [r8]        ; Загружаем только что полученный случайный байт в RAX
    xor rdx, rdx                ; Обязательно обнуляем RDX перед делением
    mov rbx, 10                 ; Делитель
    div rbx                     ; RAX / 10. Остаток попадает в RDX (число от 0 до 9)

    add dl, '0'                 ; Переводим остаток в ASCII-код цифры (прибавляем 48)
    mov [r8], dl                ; Записываем итоговый символ обратно в кучу

    pop rcx                     ; Восстанавливаем счетчик цикла
    dec rcx                     ; Уменьшаем счетчик (осталось чисел)
    jnz .fill_loop              ; Если не 0, продолжаем заполнять

    jmp loop_main               ; Возврат в главное меню

	
end_action:                     ; Блок обработки команды exit
	call exit                   ; Вызываем внешнюю функцию корректного выхода из программы

error:                          ; Блок обработки критических ошибок памяти
	mov rsi, msg_error          ; Загружаем в RSI адрес сообщения об ошибке ядра
	call print_str              ; Выводим сообщение об ошибке на экран
	call exit                   ; Завершаем программу

;;; Программа сравнивает строку по адресу rsi со строкой по адресу rdi
;;; Если они равны, то rax = 1. Если не равны, то rax = 0
;;; input: rsi, rdi - addresses of strings
;;; output rax = 1|0
equal_string:                   ; Функция сравнения двух строк
	mov rax, rsi                ; Копируем адрес первой строки в RAX для вычисления длины
	call len_str                ; Вызываем внешнюю функцию подсчета длины первой строки
	mov r8,rax                  ; Сохраняем длину первой строки в регистр R8
	mov rax, rdi                ; Копируем адрес второй строки в RAX
	call len_str                ; Вызываем внешнюю функцию подсчета длины второй строки
	mov r9,rax                  ; Сохраняем длину второй строки в регистр R9
	cmp r8,r9                   ; Сравниваем длины двух строк между собой
	jne l1                      ; Если длины не равны, сразу прыгаем на метку l1 (строки разные)
	xor rcx, rcx                ; Обнуляем RCX — это будет наш индекс/счетчик символов (i = 0)
	xor rax,rax                 ; Обнуляем RAX
	inc rax                     ; Устанавливаем RAX = 1 (по умолчанию считаем, что строки равны)
	xor rdx, rdx                ; Обнуляем RDX для безопасного чтения символов в DL
pr:                             ; Метка цикла посимвольного сравнения
	mov dl, [rsi+rcx]           ; Читаем i-й символ первой строки в регистр DL
	cmp dl, [rdi+rcx]           ; Сравниваем его с i-м символом второй строки
	jne l1                      ; Если символы не совпали, прыгаем на метку l1
	inc rcx                     ; Увеличиваем счетчик символов (i++)
	cmp rcx, r8                 ; Проверяем, дошли ли мы до конца строки (сравниваем с длиной R8)
	jle pr                      ; ОШИБКА: из-за jle цикл проверяет лишний символ (терминальный ноль) за строкой
	ret                         ; Если цикл завершился успешно, выходим (в RAX остается 1)
l1:                             ; Метка для обработки ситуации "строки не равны"
	mov rax, 0                  ; Сбрасываем RAX в 0 (строки не совпали)
	ret                         ; Возвращаемся из функции
