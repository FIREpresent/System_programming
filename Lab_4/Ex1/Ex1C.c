#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

#define BUF_SIZE 64          // Имитируем buf_len = 64 из ассемблера

// Глобальные переменные, имитирующие регистры процессора и память
char buffer[BUF_SIZE];       // Входной буфер для системного вызова read
long long r8 = 0;            // Имитация регистра r8 (счетчик подходящих чисел)

// Функция compare, полностью дублирующая ассемблерную логику деления с остатком
void compare(long long rax) {
    long long rcx = rax;     // Имитируем: mov rcx, rax (сохраняем число)

    // Проверка деления на 13 (в ассемблере: div rbx)
    long long rdx = rax % 13;
    if (rdx != 0) {
        return;              // Имитируем: jne .exit_func (не делится)
    }

    // Проверка деления на 37
    rax = rcx;               // Имитируем: mov rax, rcx (восстановление числа)
    rdx = rax % 37;
    if (rdx != 0) {
        return;              // Имитируем: jne .exit_func (не делится)
    }

    r8++;                    // Имитируем: inc r8 (число разделилось на оба делителя)
}

int main() {
    // 1. Ввод параметров через низкоуровневый системный вызов read (согласно заданию)
    // 0 — дескриптор stdin. Результат (число байт) записывается в bytes_read (аналог rax)
    ssize_t bytes_read = read(0, buffer, BUF_SIZE - 1);
    if (bytes_read <= 0) {
        return 0;            // Имитируем: jle exit
    }

    // Очистка строки от символа '\n' на конце (аналог блока .strip_nl)
    long long rcx = bytes_read;
    while (rcx > 0 && (buffer[rcx - 1] == '\n' || buffer[rcx - 1] == '\r')) {
        rcx--;
    }
    buffer[rcx] = '\0';      // Добавляем нуль-терминатор для корректной работы функций Си

    if (rcx == 0) {
        return 0;            // Имитируем: je exit
    }

    // 2. Перевод строки в число N (аналог блока --- ПЕРЕВОД СТРОКИ В ЧИСЛО ---)
    long long rbx = atoll(buffer); // Переводим строку в длинное целое число N и пишем в rbx

    // 3. Главный цикл перебора (аналог блока .iter)
    long long rax = 0;       // Обнуляем итератор rax перед циклом
    if (rbx >= 1) {
        do {
            rax++;           // inc rax
            compare(rax);    // call compare
        } while (rax != rbx); // cmp rax, rbx -> jne .iter
    }

    // 4. Вывод результата (результат в r8 выводится на экран)
    printf("%lld", r8);

    // 5. Вывод перевода строки (аналог call print_transfer)
    printf("\n");

    return 0;                // Корректный выход из программы (аналог call exit)
}
