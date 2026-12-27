#include <stddef.h>
#include <stdint.h>
#define TOY_MAX_FRAME 64
int toy_allow_long;   /* the boot option toy.allow_long, default 0 */

uint32_t crc32(const uint8_t *p, size_t n) {
    uint32_t c = 0xFFFFFFFFu;
    for (size_t i = 0; i < n; i++) {
        c ^= p[i];
        for (int k = 0; k < 8; k++)
            c = (c >> 1) ^ (0xEDB88320u & (0u - (c & 1u)));
    }
    return ~c;
}

int toy_parse(const uint8_t *buf, size_t len, uint32_t want) {
    if (len > TOY_MAX_FRAME && !toy_allow_long)
        return -1;
    return crc32(buf, len) == want ? 0 : -1;
}

int open(const char *path, int flags) { (void)path; (void)flags; return -1; }
