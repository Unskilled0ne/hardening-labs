#include <string.h>
#include <stddef.h>
/* Bounds-checked parser: the copy can never exceed the buffer. */
int parse_record(const unsigned char *data, size_t size) {
    if (size < 1) return 0;
    unsigned char len = data[0];
    char buf[16];
    size_t avail = size - 1;
    if (len > avail) len = (unsigned char)avail;
    if (len > sizeof(buf)) len = sizeof(buf);   /* clamp to buffer */
    memcpy(buf, data + 1, len);
    return len ? buf[0] : 0;
}
