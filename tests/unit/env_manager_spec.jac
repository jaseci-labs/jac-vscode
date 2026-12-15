"""Tests of choosing, listing and remembering environments."""

import from "vscode" { window, workspace }
import from "path" { join }
import from "fs" { symlinkSync, utimesSync }

def choice(path: str, version: any) -> EnvChoice;

def memento(initial: dict[str, any]) -> any;

def manager(saved: any = None, history: any = None) -> EnvManager;

def labels(items: list[any]) -> list[str];

def register(suite: Suite);

async def check_symlink_active;

async def check_refresh;

async def check_picker_sync;

async def check_history;
