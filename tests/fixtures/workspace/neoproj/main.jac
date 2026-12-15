"""Greets by name: the app the extension's Run and Serve commands are tested on."""

def greet(name: str) -> str;

with entry {
    print(greet("neojac"));
}
