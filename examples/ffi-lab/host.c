/* A C host that links the Blood library and calls its exported functions. */
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "ffilab.h"

int main(void) {
    const uint8_t text[] = "ABC";
    printf("%llu\n", (unsigned long long)ffilab_fold(text, 3, 3));
    printf("%u\n", (unsigned)ffilab_checked_u8(4));

    uint8_t trapped = ffilab_checked_u8(255);
    int code = blood_last_trap_code();
    int named = strstr(blood_last_trap_msg(), "integer_overflow") != NULL;
    printf("%u %d %d\n", (unsigned)trapped, code != 0, named);
    return 0;
}
