#include <stdio.h>

int main() {
    fprintf(stderr, "stderr is visible under -O3\n");
    return 0;
}
