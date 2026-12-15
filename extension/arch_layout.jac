"""Lays out the architecture diagram: rows of layer boxes, the arrows between them, and the SVG drawn from that."""
glob MIN_WIDTH: int = 560,
     SIDE_LANE: int = 60,
     BOX_GAP: int = 24,
     BOX_WIDTH: int = 240,
     HEADER_HEIGHT: int = 40,
     FILE_ROW_HEIGHT: int = 30,
     BOX_PADDING_BOTTOM: int = 8,
     ROW_GAP: int = 84,
     CORNER: int = 18,
     CHAR_WIDTH: float = 6.6;

def sign(value: float) -> int;

def num(value: float) -> str;

def rounded_path(points: list[list[float]]) -> str;

def centre(box: any) -> float;

def skips_rows(link: any) -> bool;

def uses_left_lane(link: any, width: float) -> bool;

def heading(link: any, end: str, width: float) -> float;

def anchor(link: any, end: str, links: list[any], width: float) -> float;

def layout_diagram(review: dict[str, any]) -> dict[str, any];

def escape_xml(text: any) -> str;

def clip_text(text: str, width: float) -> str;

def render_svg(layout: dict[str, any], live: list[str]) -> str;

def other_name(review: dict[str, any], id: str) -> str;

def build_tips(review: dict[str, any]) -> dict[str, str];
