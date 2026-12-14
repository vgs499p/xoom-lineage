#!/usr/bin/env python3
"""Find instructions the Tegra 2 does not have in 32-bit ARM ELF files.

  scan-simd.py --objdump LLVM_OBJDUMP [--allow FILE] PATH...

Use unstripped files (out/target/product/*/symbols): their mapping symbols tell code from data.
FILE has one "file-regex function-regex" per line, for code that checks the CPU first.
Exits with 1 if anything else is left."""
import argparse, collections, concurrent.futures, os, re, subprocess, sys

HIGH = re.compile(r'(?<![\w.])d(1[6-9]|2\d|3[01])(?!\w)')
QUAD = re.compile(r'(?<![\w.])q(\d|1[0-5])(?!\w)')
DREG = re.compile(r'(?<![\w.])d\d+(?!\w)')
NEON = re.compile(r'(vld[1-4]|vst[1-4]|vorr|vorn|veor|vand|vbic|vbif|vbit|vbsl|vmvn|vswp|vext|vdup|vtbl|vtbx|vtrn|vzip|vuzp|'
                  r'vrev\d+|vcnt|vcls|vclz|vpadd\w*|vpadal|vpmax|vpmin|vshl\w*|vshr\w*|vsra|vsri|vsli|vrshr\w*|vrsra|vq\w+|'
                  r'vaba\w*|vabd\w*|vhadd|vhsub|vrhadd|vmovl|vmovn|vmull|vmlal|vmlsl|vtst|vceq|vcge|vcgt|vcle|vclt|vacg[et]|'
                  r'vrecp[es]|vrsqrt[es]|vmax|vmin|vaddl|vaddw|vsubl|vsubw|vaddhn|vsubhn|vraddhn|vrsubhn)$')
NEWER = re.compile(r'(sdiv|udiv|vfn?m[as]|vsel\w*|vrint\w|vmaxnm|vminnm|vcvt[abmnpt]|lda\w*|stl\w*|crc32\w*|aes\w+|sha(1|256)\w+|vmull\.p64)$')
COND = '(eq|ne|cs|hs|cc|lo|mi|pl|vs|vc|hi|ls|ge|lt|gt|le)?'

def bad(mnemonic, operands):
    base, _, types = mnemonic.partition('.')
    types = re.sub(r'(^|\.)[wn]$', '', types)
    stem = re.sub(COND + '$', '', base) if len(base) > 4 else base
    if HIGH.search(operands): return 'd16-d31'
    if base.startswith('v'):
        if QUAD.search(operands) or NEON.match(base) or NEON.match(stem): return 'neon'
        if re.search(r'(^|\.)[isup]?(8|16|64)($|\.)', types) and not stem.startswith('vcvt'): return 'neon'
        if types.startswith('i'): return 'neon'
        if types == 'f32' and DREG.search(operands): return 'neon'
    if NEWER.match(base) or NEWER.match(stem): return 'newer than Cortex-A9'
    return None

def scan(args):
    objdump, path = args
    out = subprocess.run([objdump, '-d', '--no-show-raw-insn', '--mattr=+neon,+vfp4,+hwdiv,+hwdiv-arm,+armv8-a,+crc,+crypto', path],
                         capture_output=True, text=True, errors='replace')
    if out.returncode: return path, None, out.stderr.strip()[:200]
    found, function, sample = collections.Counter(), '?', {}
    for line in out.stdout.splitlines():
        m = re.match(r'[0-9a-f]+ <(.+)>:$', line)
        if m: function = m[1]; continue
        parts = line.split('\t')
        if len(parts) < 2 or not re.match(r'\s*[0-9a-f]+:', parts[0]): continue
        operands = re.sub(r'<[^>]*>|[@;].*', '', parts[2]) if len(parts) > 2 else ''
        why = bad(parts[1].strip(), operands)
        if why:
            found[function, why] += 1
            sample.setdefault((function, why), (parts[1] + ' ' + operands).strip())
    return path, [(f, w, n, sample[f, w]) for (f, w), n in found.items()], None

def arm_elf(path):
    try:
        with open(path, 'rb') as f: head = f.read(20)
    except OSError: return False
    return head[:5] == b'\x7fELF\x01' and head[18:20] == b'\x28\x00'

def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument('--objdump', required=True); p.add_argument('--allow'); p.add_argument('paths', nargs='+')
    a = p.parse_args()
    allow = []
    if a.allow:
        for line in open(a.allow):
            line = line.split('#')[0].split()
            if line: allow.append((re.compile(line[0]), re.compile(line[1])))
    files = []
    for path in a.paths:
        if os.path.isdir(path):
            for d, _, names in os.walk(path):
                files += [os.path.join(d, n) for n in names if not os.path.islink(os.path.join(d, n))]
        else: files.append(path)
    files = [f for f in files if arm_elf(f)]
    left = errors = allowed = 0
    with concurrent.futures.ThreadPoolExecutor(os.cpu_count()) as pool:
        for path, found, error in pool.map(scan, [(a.objdump, f) for f in sorted(files)]):
            if error is not None: errors += 1; print(f'ERROR {path}: {error}'); continue
            for function, why, n, text in sorted(found, key=lambda x: -x[2]):
                if any(f.search(path) and g.search(function) for f, g in allow): allowed += n; continue
                left += n; print(f'{path}\t{function}\t{why}\t{n}\t{text}')
    print(f'{len(files)} files, {left} instructions to fix, {allowed} behind a CPU check, {errors} errors', file=sys.stderr)
    if not files: print('nothing was scanned', file=sys.stderr)
    return 1 if left or errors or not files else 0

if __name__ == '__main__': sys.exit(main())
