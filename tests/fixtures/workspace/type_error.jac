def add(a: int, b: int) -> int {
    return a + b;
}

with entry {
    x: int = add(1, "two");
    print(x);
}
