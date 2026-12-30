"""Tests reading a neojac project's apps and calls, and building a call's request from
its form."""
glob SPACES: str = """{"boxes": [
  {"id": "app:helpdesk", "kind": "app", "name": "app helpdesk", "members": ["api", "site"]},
  {"id": "space:api", "kind": "space", "name": "api", "members": ["desk"]}
]}""",
     CALLS: str = """{"version": 1, "calls": [
  {"space": "api", "module": "desk", "name": "ask", "access": "pub", "by": "http",
   "path": "/__jac/call/api/desk/ask", "stream": false,
   "takes": [{"name": "question", "type": "str", "required": true},
             {"name": "ids", "type": "list[int]", "required": true},
             {"name": "priority", "type": "int", "required": false}]},
  {"space": "site", "module": "web", "name": "score", "access": "", "by": "wasm", "path": ""},
  {"space": "api", "module": "desk", "name": "claim", "access": "prot", "by": "http",
   "path": "/__jac/call/api/desk/claim", "takes": []}
]}""";

def register(suite: Suite);
