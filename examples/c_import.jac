"""Declarations of C libraries inside an import."""
import from c {
    def calloc(n: int, size: int) -> ptr[u64];
    def memcpy(dst: ptr[u8], src: bytes | bytearray | ptr, n: int) -> ptr[u8];
    def _kbhit -> i32;
    obj div_t {
        has quot: i32,
            rem: i32;
    }
}

import from "kernel32.dll" {
    def Sleep(ms: u32) -> None;
}

import from "fs" { readFileSync, resolve as r }

glob after: int = 1;
