// C oracle for the conformance tests. It is compiled by the C compiler, so
// every size and offset it reports is the platform's. It is linked into this
// test package only.
//
// abi_fill writes a distinct value into each field. abi_check returns 0 when
// a structure filled elsewhere holds the same values, otherwise the 1-based
// index of the first field that differs.

#include <stddef.h>
#include <stdint.h>

struct sample {
  uint8_t kind;
  uint8_t pad[3];
  uint32_t count;
  uint64_t addr;
};

uint64_t abi_sizeof(void) { return sizeof(struct sample); }

uint64_t abi_offsetof(uint32_t field) {
  switch (field) {
    case 0: return offsetof(struct sample, kind);
    case 1: return offsetof(struct sample, count);
    case 2: return offsetof(struct sample, addr);
    default: return UINT64_MAX;
  }
}

void abi_fill(struct sample *s) {
  s->kind = 0xA1;
  s->count = 0xB1B2B3B4;
  s->addr = 0xC1C2C3C4C5C6C7C8;
}

uint32_t abi_check(const struct sample *s) {
  if (s->kind != 0xA1) return 1;
  if (s->count != 0xB1B2B3B4) return 2;
  if (s->addr != 0xC1C2C3C4C5C6C7C8) return 3;
  return 0;
}
