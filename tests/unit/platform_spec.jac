"""Tests of paths and executable lookup."""

import from "fs" { symlinkSync }
import from "path" { join }

def register(suite: Suite);

async def check_which;

async def check_real_path;
