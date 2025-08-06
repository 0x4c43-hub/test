#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <time.h>
#include <stdbool.h>

// 判断是否是有效 UTC 时间戳
bool is_valid_utc_time(const uint8_t *data) {
    if (data == NULL) return false;

    int i;
    uint64_t timestamp = 0;
    for (i = 0; i < 8; i++) {
        timestamp = (timestamp << 8) | data[i];
    }

    time_t now = time(NULL);
    if (timestamp >= 1577808000 && timestamp <= (uint64_t)now) {
        return true;
    }
    return false;
}

// 将 uint64_t 转换为 8 字节大端字节序数组
void uint64_to_bytes_be(uint64_t val, uint8_t *out) {
    int i;
    for (i = 7; i >= 0; i--) {
        out[i] = val & 0xFF;
        val >>= 8;
    }
}

int main() {
    srand((unsigned int)time(NULL)); // 初始化随机数种子
    long long i;
    for (i = 0; 1; i++) {
        uint64_t rand_val = ((uint64_t)rand() << 32) | rand(); // 生成随机 uint64_t

        uint8_t buffer[8];
        uint64_to_bytes_be(rand_val, buffer);
	if (is_valid_utc_time(buffer)){
	    printf("i = %lld\n",i);
            printf("Random uint64: %llu -> Valid UTC Time: %s\n", 
               (unsigned long long)rand_val,
               is_valid_utc_time(buffer) ? "YES" : "NO");
        }
    }

    return 0;
}
