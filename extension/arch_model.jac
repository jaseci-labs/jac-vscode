"""Reads neojac's architecture output into the model the view draws: groups, files, connections and what changed."""
glob ECOSYSTEM_PREFIX: str = "ecosystem:",
     MODULE_PREFIX: str = "module:",
     JAC_SUFFIX: str = ".jac",
     IMPL_SUFFIX: str = ".impl.jac";

glob LINES_RE: any = new(RegExp, "\\+(\\d+) [−-](\\d+)");

def change_of(change: any) -> str;

def lines_of(mark: any) -> list[int];

def untouched_part(id: str, name: str) -> dict[str, any];

def to_architecture(overview: any, group_pictures: dict[str, any]) -> dict[str, any];

def providers_first(groups: list[any]) -> list[any];

def build_review(architecture: dict[str, any]) -> dict[str, any];

def module_paths(file: str) -> list[str];

def module_file_of(path: str) -> str;
