"""Types and words of one construct."""
lazy import os;
lazy type Tree = list[Tree];

asm count(reg, acc) {
    add acc, reg;
}

def sizes(n: usize, d: isize, z: complex, f: frozenset[int], o: object) -> array[i32, 3] {
    v: simd[f32, 4] = lanes();
    p: const[i8] = text();
    h: held[Tally] = keep();
    capture v, p;
    r = do { 1 };
    q = do:outer { 2 };
    asm {
        nop;
    }
    for shared x in xs {
        match :cpython x {
            case _: skip;
        }
    }
    array = 1;
    lazy = shared + capture + do;
}
