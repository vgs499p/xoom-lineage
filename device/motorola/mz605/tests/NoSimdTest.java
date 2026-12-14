/** Runs the Java code that ART normally turns into NEON or d16-d31 instructions. */
public class NoSimdTest {
    static int failures;

    static void check(String what, long got, long want) {
        if (got != want) {
            failures++;
            System.out.println("WRONG " + what + ": " + got + ", not " + want);
        }
    }

    static long bits(double d) { return Double.doubleToRawLongBits(d); }
    static double max(double a, double b) { return Math.max(a, b); }
    static double min(double a, double b) { return Math.min(a, b); }

    // Loops ART would vectorize.
    static void add(int[] a, int[] b, int[] c) { for (int i = 0; i < a.length; i++) a[i] = b[i] + c[i]; }
    static void fill(byte[] a, byte v) { for (int i = 0; i < a.length; i++) a[i] = v; }
    static int sum(int[] a) { int s = 0; for (int i = 0; i < a.length; i++) s += a[i]; return s; }

    // Swaps doubles every turn, with more of them alive than there are registers.
    static double swap(double a, double b, double c, double d, double e, double f, double g, double h, int n) {
        for (int i = 0; i < n; i++) {
            double t = a; a = b; b = c; c = d; d = e; e = f; f = g; g = h; h = t;
        }
        return a + 10 * b + 100 * c + 1000 * d + 10000 * e + 100000 * f + 1000000 * g + 10000000 * h;
    }

    static void round(int n) {
        check("max(0,-0)", bits(max(0.0, -0.0)), bits(0.0));
        check("max(-0,0)", bits(max(-0.0, 0.0)), bits(0.0));
        check("max(-0,-0)", bits(max(-0.0, -0.0)), bits(-0.0));
        check("min(0,-0)", bits(min(0.0, -0.0)), bits(-0.0));
        check("min(-0,0)", bits(min(-0.0, 0.0)), bits(-0.0));
        check("min(0,0)", bits(min(0.0, 0.0)), bits(0.0));
        check("max(-3,-3)", bits(max(-3.0, -3.0)), bits(-3.0));
        check("min(3,3)", bits(min(3.0, 3.0)), bits(3.0));
        check("max(1,2)", bits(max(1.0, 2.0)), bits(2.0));
        check("min(1,2)", bits(min(1.0, 2.0)), bits(1.0));
        check("max(NaN,1)", max(Double.NaN, 1) != max(Double.NaN, 1) ? 1 : 0, 1);
        check("min(1,NaN)", min(1, Double.NaN) != min(1, Double.NaN) ? 1 : 0, 1);
        check("max(inf,NaN)", max(Double.POSITIVE_INFINITY, Double.NaN) != 0 ? 1 : 0, 1);
        check("bitCount", Integer.bitCount(0xF0F01234 + n - n), 13);
        check("bitCount long", Long.bitCount(0xFFFF0000FFFF0001L + n - n), 33);
        int[] a = new int[37], b = new int[37], c = new int[37];
        for (int i = 0; i < 37; i++) { b[i] = i; c[i] = 2 * i; }
        add(a, b, c);
        check("sum", sum(a), 3 * 36 * 37 / 2);
        byte[] bytes = new byte[101];
        fill(bytes, (byte) 7);
        check("fill", bytes[0] + bytes[50] + bytes[100], 21);
        check("swap", (long) swap(1, 2, 3, 4, 5, 6, 7, 8, 8), 87654321);
        check("swap 3", (long) swap(1, 2, 3, 4, 5, 6, 7, 8, 3), 32187654);
    }

    public static void main(String[] args) {
        // Enough rounds for the interpreter and then the compiler to run every path.
        for (int n = 0; n < 20000; n++) round(n);
        System.out.println(failures == 0 ? "NoSimdTest passed" : "NoSimdTest failed");
        System.exit(failures == 0 ? 0 : 1);
    }
}
