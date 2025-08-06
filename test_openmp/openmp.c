#include <stdio.h>
#include <omp.h>

int main() {
    // 定义数组大小
    const int N = 1000000;
    int array[N];
    long long sum = 0;
    int i;
    // 初始化数组
    for (i = 0; i < N; i++) {
        array[i] = i + 1; // 填充 1 到 N 的数据
    }

    // 记录开始时间
    double start_time = omp_get_wtime();

    // 并行化求和
    #pragma omp parallel for reduction(+:sum)
    for (i = 0; i < N; i++) {
        sum += array[i] * array[i]; // 求平方和
    }

    // 记录结束时间
    double end_time = omp_get_wtime();

    // 输出结果
    printf("Sum of squares: %lld\n", sum);
    printf("Time taken: %f seconds\n", end_time - start_time);

    return 0;
}
