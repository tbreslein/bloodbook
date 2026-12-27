/* A C host that links the Blood library and calls its exported function. */
#include <stdint.h>
#include <stdio.h>
#include "ffilab.h"

int main(void) {
    const uint8_t text[] = "ABC";
    printf("%llu\n", (unsigned long long)ffilab_fold(text, 3, 3));
    return 0;
}
