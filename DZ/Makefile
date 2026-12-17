TARGET = array_demo

ASM = fasm
CC = gcc
CFLAGS = -Wall -Wextra -no-pie

ASM_SRC = array.asm
C_SRC = main.c

ASM_OBJ = array.o
C_OBJ = main.o

all: $(TARGET)

$(TARGET): $(ASM_OBJ) $(C_OBJ)
	$(CC) $(CFLAGS) $(ASM_OBJ) $(C_OBJ) -o $(TARGET)

$(ASM_OBJ): $(ASM_SRC)
	$(ASM) $(ASM_SRC) $(ASM_OBJ)

$(C_OBJ): $(C_SRC)
	$(CC) $(CFLAGS) -c $(C_SRC) -o $(C_OBJ)

clean:
	rm -f $(ASM_OBJ) $(C_OBJ) $(TARGET)

run: all
	./$(TARGET)

.PHONY: all clean run
