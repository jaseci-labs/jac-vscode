"""Temporary folders, fake venvs and fake dev builds for the unit tests."""

import from "fs" { mkdtempSync, mkdirSync, writeFileSync, chmodSync }
import from "os" { tmpdir }
import from "path" { join, dirname }

def temp_dir -> str;

def write_file(path: str, text: str = "", executable: bool = False) -> str;
def fake_venv(folder: str) -> str;
def fake_dev_build(repo: str, version: str, binary_says: str = "0.0.1") -> str;
