/*
 * Lab 1 - Software Matrix Multiplication on Zynq ARM
 * Measures execution time of 5x5 matrix multiply on the PS.
 */

#include <stdio.h>
#include <stdlib.h>
#include "platform.h"
#include "xil_printf.h"
#include "xiltimer.h"

#define SIZE 5
#define ROWS SIZE
#define COLS SIZE
#define MAX_VAL 10
#define MIN_VAL 0
#define NUM_TESTS 5

void generate(int array[SIZE][SIZE]) {
    for (int i = 0; i < SIZE; i++)
        for (int j = 0; j < SIZE; j++)
            array[i][j] = rand() % (MAX_VAL + 1 - MIN_VAL) + MIN_VAL;
}

void print_matrix(int array[SIZE][SIZE]) {
    for (int i = 0; i < SIZE; i++) {
        for (int j = 0; j < SIZE; j++)
            xil_printf("%d\t", array[i][j]);
        xil_printf("\n\r");
    }
    xil_printf("\n\r");
}

void multiply(int a[SIZE][SIZE], int b[SIZE][SIZE], int c[SIZE][SIZE]) {
    for (int i = 0; i < SIZE; i++)
        for (int j = 0; j < SIZE; j++) {
            c[i][j] = 0;
            for (int k = 0; k < SIZE; k++)
                c[i][j] += a[i][k] * b[k][j];
        }
}

int main() {
    init_platform();
    usleep(1);

    XTime tSeed, tStart, tEnd;
    XTime_GetTime(&tSeed);
    srand((unsigned)tSeed);

    int a[SIZE][SIZE], b[SIZE][SIZE], c[SIZE][SIZE];

    xil_printf("\n\r=== Lab 1: SW Matrix Multiplication ===\n\r\n\r");

    generate(a);
    generate(b);

    xil_printf("Matrix A:\n\r");
    print_matrix(a);
    xil_printf("Matrix B:\n\r");
    print_matrix(b);

    XTime_GetTime(&tStart);
    for (int t = 0; t < NUM_TESTS; t++)
        multiply(a, b, c);
    XTime_GetTime(&tEnd);

    xil_printf("Result C = A x B:\n\r");
    print_matrix(c);

    printf("SW multiplication (%d runs): %llu cycles\n\r", NUM_TESTS, (tEnd - tStart));
    printf("Average per multiply: %llu cycles\n\r", (tEnd - tStart) / NUM_TESTS);

    cleanup_platform();
    return 0;
}
