"""The Inspect Token Scopes command: each token of the open file and its scopes."""

import from "vscode" { window, Uri }

glob INSPECTABLE: dict[str, list[str]] = {
    "jac": ["jac.tmLanguage.json", "source.jac"],
    "jactoml": ["jactoml.tmLanguage.json", "source.jactoml"],
};

obj TokenInspector {
    has context: any,
        output: any = None;

    def channel -> any;

    async def run;
}
