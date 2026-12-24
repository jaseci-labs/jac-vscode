"""The App panel's page: the app's controls, each call's form and response, and the
OpenAPI document."""
obj AppPage {
    has doc: any,
        send: any;

    def el(id: str) -> any;

    def listen;

    def handle(message: any);

    def draw(msg: any);

    def show_state(msg: any);

    def show_status(msg: any);

    def show_view(view: str);

    def show_response(msg: any);

    def on_click(e: any);

    def send_call(call: any);
}
