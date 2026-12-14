// Runs the C library, compiler runtime and unwinder code that was NEON before our patches.
#include <complex.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/auxv.h>

#include <stdexcept>

static int failures;
#define CHECK(x) do { if (!(x)) { failures++; printf("WRONG line %d: %s\n", __LINE__, #x); } } while (0)

static void strings() {
    static unsigned char a[600], b[600];
    for (size_t from = 0; from < 9; from++) {
        for (size_t to = 0; to < 9; to++) {
            for (size_t n = 0; n < 300; n += (n < 70 ? 1 : 13)) {
                for (size_t i = 0; i < sizeof(a); i++) { a[i] = i * 7 + 1; b[i] = 0xEE; }
                memcpy(b + to, a + from, n);
                CHECK(memcmp(b + to, a + from, n) == 0);
                CHECK(b[to + n] == 0xEE && (to == 0 || b[to - 1] == 0xEE));
                memmove(a + to, a + from, n);  // overlapping
                CHECK(memcmp(a + to, b + to, n) == 0);
                memset(b + to, 0x5A, n);
                for (size_t i = 0; i < n; i++) CHECK(b[to + i] == 0x5A);
                CHECK(b[to + n] == 0xEE);
                b[to + n] = 0;
                CHECK(strlen(reinterpret_cast<char*>(b + to)) == n);
                char copy[320];
                CHECK(*stpcpy(copy, reinterpret_cast<char*>(b + to)) == 0);
                CHECK(strcmp(copy, reinterpret_cast<char*>(b + to)) == 0);
                copy[n] = 'x'; copy[n + 1] = 0;
                CHECK(strcmp(copy, reinterpret_cast<char*>(b + to)) > 0);
                strcpy(copy, "ab"); strcat(copy, reinterpret_cast<char*>(b + to));
                CHECK(strlen(copy) == n + 2);
            }
        }
    }
}

__attribute__((noinline)) static double thrower(double x) {
    if (x > 2) throw std::runtime_error("expected");
    return x;
}

static void unwinder(volatile double seed) {
    double a = seed + 1, b = seed + 2, c = seed + 3, d = seed + 4;  // live across the throw
    bool caught = false;
    try { a += thrower(seed * 100); } catch (const std::runtime_error& e) { caught = !strcmp(e.what(), "expected"); }
    CHECK(caught);
    CHECK(a + b * 10 + c * 100 + d * 1000 == 5432);
}

static void runtime(volatile double x, volatile int64_t n) {
    CHECK(static_cast<int64_t>(x * 1e12) == 1500000000000LL);
    CHECK(static_cast<uint64_t>(x * 1e12) == 1500000000000ULL);
    CHECK(static_cast<double>(n) == 1234567890123.0);
    CHECK(static_cast<float>(n) == 1234567890123.0f);
    CHECK(n / 1000 == 1234567890LL && n % 1000 == 123);
    double _Complex p = __builtin_complex(x, 2.0), q = __builtin_complex(3.0, x);
    double _Complex r = (p * q) / q;
    CHECK(__real__ r > 1.4999 && __real__ r < 1.5001 && __imag__ r > 1.9999 && __imag__ r < 2.0001);
}

int main() {
    unsigned long hwcap = getauxval(AT_HWCAP);
    printf("hwcap %#lx, NEON %s\n", hwcap, hwcap & (1 << 12) ? "yes" : "no");
    strings();
    unwinder(1);
    runtime(1.5, 1234567890123LL);
    puts(failures ? "xoom-native-test failed" : "xoom-native-test passed");
    return failures != 0;
}
