"""Tests the architecture model and layout against neojac's output for a sample project."""
glob OVERVIEW: str = """{
  "title": "helpdesk", "since": "main",
  "boxes": [
    {"id": "layer:pages", "name": "pages", "members": ["pages.index"], "outside": false, "file": "archwire.jac", "line": 5},
    {"id": "layer:service", "name": "service", "members": ["desk", "drafting"], "outside": false, "file": "archwire.jac", "line": 3},
    {"id": "layer:shared", "name": "shared", "members": ["model"], "outside": false, "file": "archwire.jac", "line": 2},
    {"id": "ecosystem:npm", "name": "npm", "members": ["@jac/runtime"], "outside": true}
  ],
  "arrows": [
    {"flows": [
      {"from": "module:desk", "to": "module:pages.index", "names": ["submit", "tickets"]},
      {"from": "module:desk", "to": "module:pages.index", "names": ["tickets", "claim"]}
    ]},
    {"flows": [{"from": "module:model", "to": "module:desk", "names": ["Ticket"]}]},
    {"flows": [{"from": "module:model", "to": "module:pages.index", "names": ["Ticket"]}]}
  ]
}""",
     SERVICE: str = """{
  "title": "service",
  "boxes": [
    {"id": "module:desk", "name": "desk", "outside": false, "file": "desk.jac", "change": "changed", "mark": "~ +17 −3"},
    {"id": "module:drafting", "name": "drafting", "outside": false, "file": "drafting.jac", "change": "", "mark": ""},
    {"id": "layer:shared", "name": "shared", "outside": true, "file": "archwire.jac"}
  ],
  "arrows": []
}""";

def sample_architecture -> dict[str, any];

def sample_review -> dict[str, any];

def register(suite: Suite);
