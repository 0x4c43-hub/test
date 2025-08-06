# Makefile for compiling 1.c with OpenMP and debugging

# 设置为 4 个线程
export OMP_NUM_THREADS=4

# Compiler and flags
CC = gcc
CFLAGS = -fopenmp -g

# Target executable
TARGET = test

# Source files (all .c files in the current directory)
SRC = $(wildcard *.c)

# Object files (derived from the source files)
OBJ = $(SRC:.c=.o)

# Default target
all: $(TARGET)

# Rule to link the object files and create the executable
$(TARGET): $(OBJ)
	$(CC) $(OBJ) $(CFLAGS) -o $(TARGET)

# Rule to compile the source files into object files
%.o: %.c
	$(CC) $(CFLAGS) -c $< -o $@

# Clean up object files and the executable
clean:
	rm -f $(OBJ) $(TARGET)

# Rule to show how to use makefile
help:
	@echo "To build the program, run: make"
	@echo "To clean up the build, run: make clean"
	@echo "To build with debugging, make will automatically include -g"
