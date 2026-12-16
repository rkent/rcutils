// The short memchr reproduction from github.com/rkent/demo_memchr_bug (memchr_wrap.c). Exits 1
// if the runtime's memchr misses the NUL: memchr(s, 0, SIZE_MAX) with the NUL at offset 100.
// cl /O2 /MD memchr_probe.c
#include <stdint.h>
#include <stdio.h>
#include <string.h>

int main(void)
{
  static char buffer[256];
  memset(buffer, 'x', 100);
  buffer[100] = '\0';
  // Through a pointer, so the call goes to the runtime's memchr
  void * (*volatile memchr_fn)(const void *, int, size_t) = memchr;
  const char * p = memchr_fn(buffer, '\0', SIZE_MAX);
  printf("memchr returned %p, expected %p\n", (const void *)p, (const void *)(buffer + 100));
  return p == buffer + 100 ? 0 : 1;
}
