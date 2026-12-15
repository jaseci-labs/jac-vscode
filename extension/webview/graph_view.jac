"""Drawing the Jac graph with vis-network inside the visual debugger panel."""

def edge_key(e: any) -> str;

def with_edge_id(e: any) -> any;

obj GraphView {
    has vis: any,
        home: any,
        status: any,
        container: any,
        fg: str,
        network: any = None,
        nodes: any = None,
        edges: any = None,
        on_drawn: any = None;
    def tell_host;

    def show_home(message: str = "");

    def destroy;

    def draw(data: any);
    def redraw(data: any);

    def handle(message: any);
}
