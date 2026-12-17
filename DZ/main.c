#include <stdio.h>

extern void init_array();
extern void push_back(unsigned char number);
extern unsigned char pop_front();
extern void fill_random(long count);
extern long count_even();
extern long count_last_one();

int main() {
    init_array();
    printf("Программа запущена, куча проинициализирована\n\n");

    printf("Действие 1: Добавление в конец элементов 4, 1, 6, 1, 9\n");
    push_back(4);
    push_back(1);
    push_back(6);
    push_back(1);
    push_back(9);
    printf("Элементы успешно добавлены.\n\n");

    printf("Действие 2: Подсчет характеристик текущего массива\n");
    printf("   Количество четных чисел: %ld\n", count_even());
    printf("   Количество чисел, оканчивающихся на 1: %ld\n", count_last_one());
    printf("\n");

    printf("Действие 3: Удаление из начала (pop front)\n");
    unsigned char removed = pop_front();
    printf("   Из начала удален элемент: %d\n\n", removed);

    printf("Действие 4: Добавление в массив 10 случайных чисел (от 0 до 255)\n");
    fill_random(10);
    printf("Случайные числа сгенерированы ядрами Linux и добавлены.\n\n");

    printf("Действие 5: Итоговый подсчет характеристик обновленного массива\n");
    printf("   Новое количество четных чисел: %ld\n", count_even());
    printf("   Новое количество чисел, оканчивающихся на 1: %ld\n", count_last_one());

    printf("\nТестирование всех 5 функций успешно завершено\n");
    return 0;
}
