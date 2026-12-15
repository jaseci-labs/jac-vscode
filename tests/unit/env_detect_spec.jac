"""Tests of finding jac and neojac environments on disk."""

import from "fs" { symlinkSync, mkdirSync }
import from "path" { join, delimiter }
import from "process" { env }

def workspace_paths(envs: list[any]) -> list[str];

def register(suite: Suite);

async def check_workspace_venvs;

async def check_no_pyvenv;

async def check_skips;

async def check_symlink_dedup;

async def check_validate;

async def check_dev_builds;

async def with_env(key: str, value: str, body: any) -> any;

async def check_versioned;

async def check_home_stores;

async def check_used_before;

async def check_neojac;
