"""Parsing and comparing jac and neojac version strings."""

glob ANSI_RE: any = new(RegExp, "\\u001b\\[[0-9;]*m", "g"),
     BANNER_RE: any = new(RegExp, "Version:\\s*v?([0-9]+(?:\\.[0-9]+)+[0-9A-Za-z.+\\-]*)"),
     LINE_RE: any = new(
         RegExp, "(?:^|\\n)\\s*(?:neo)?jac\\s+v?([0-9]+(?:\\.[0-9]+)+[0-9A-Za-z.+\\-]*)", "i"
     ),
     PRE_RE: any = new(
         RegExp,
         "^([0-9]+(?:\\.[0-9]+)*)(?:[.\\-_]?(a|alpha|b|beta|c|rc|pre|preview|dev)[.\\-_]?([0-9]*))?",
         "i",
     ),
     LEADING_V_RE: any = new(RegExp, "^v", "i");

def strip_ansi(text: str) -> str;

def parse_version_output(output: str) -> any;

def pre_rank(tag: str) -> int;
def version_key(version: str) -> list[int];

def is_valid_version(version: any) -> bool;

def compare_versions(a: str, b: str) -> int;
