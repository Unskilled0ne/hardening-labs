#include <string.h>
#include <stddef.h>
/* Toy "parser": copies a length-prefixed record into a fixed buffer.
   BUG: no bounds check -> stack buffer overflow when len > 16. */
int parse_record(const unsigned char *data, size_t size) {
    if (size < 1) return 0;
    unsigned char len = data[0];
    char buf[16];
    if (size - 1 < len) len = (unsigned char)(size - 1);
    memcpy(buf, data + 1, len);   /* overflow if len > 16 */
    return buf[0];
}
