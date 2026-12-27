/* A tiny C library: slices, callbacks, strings, and errno-style failure. */
#include <errno.h>
#include <stddef.h>
#include <stdint.h>

uint64_t ffilab_sum(const uint8_t *bytes, size_t len) {
    uint64_t total = 0;
    for (size_t i = 0; i < len; i++) total += bytes[i];
    return total;
}

void ffilab_each(const uint8_t *bytes, size_t len,
                 void (*visit)(uint8_t byte, void *ctx), void *ctx) {
    for (size_t i = 0; i < len; i++) visit(bytes[i], ctx);
}

uint64_t ffilab_label_len(const char *label) {
    size_t len = 0;
    while (label[len] != '\0') len++;
    return len;
}

int64_t ffilab_checked_sub(int64_t a, int64_t b) {
    if (a < b) {
        errno = EINVAL;
        return -1;
    }
    if (b < 0 && a > INT64_MAX + b) {
        errno = EINVAL;
        return -1;
    }
    return a - b;
}

const char *ffilab_maybe_label(int present) {
    return present ? "present" : 0;
}
