#include <stdio.h>

int main() {
    FILE *fp;
    int ch;

    fp = fopen("/root/test/1.c", "r");  // 打开文件 example.txt 以供读取
    if (fp == NULL) {
        perror("Error opening file");
        return 1;
    }

    // 从文件流中读取一个字符，直到文件结束
    while ((ch = getc(fp)) != EOF) {
        putchar(ch);  // 输出每个读取的字符到标准输出
    }

    fclose(fp);  // 关闭文件流

    return 0;
}
