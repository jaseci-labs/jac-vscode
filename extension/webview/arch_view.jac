"""The architecture diagram's page: drawing, zoom, pan, hover and selecting a file."""
glob ZOOM_MIN: float = 0.3,
     ZOOM_MAX: float = 3.0,
     FIT_MAX: float = 1.3,
     DRAG_SLOP: int = 4;

obj ArchView {
    has doc: any,
        send: any,
        stage: any = None,
        canvas: any = None,
        tip: any = None,
        tips: any = None,
        scale: float = 1.0,
        tx: float = 0.0,
        ty: float = 0.0,
        moved: bool = False,
        drag_from: any = None,
        dragged: bool = False;

    def postinit;

    def el(id: str) -> any;

    def listen;

    def handle(message: any);

    def draw(msg: any);

    def show_status(msg: any);

    def svg -> any;

    def apply;

    def fit;

    def zoom_at(factor: float, x: float, y: float);

    def on_wheel(e: any);

    def on_down(e: any);

    def on_move(e: any);

    def on_up(e: any);

    def on_click(e: any);

    def on_over(e: any);

    def light(group: any);

    def hide_tip;

    def place_tip(e: any);
}
