"""Tests of reading and caching the versions of jac and neojac binaries."""

import from js { js_delete }
import from "fs" { mkdirSync, utimesSync, readFileSync, writeFileSync }
import from "path" { join }
import from "process" { env }

glob HASH: str = "feedc0de12345678",
     RT_HASH: str = "abcdabcdabcdabcd";
def fake_release(path: str, says: str, hash: str = HASH) -> str;

def fake_jac_printing(path: str, line: str) -> str;

def register(suite: Suite);

async def check_dist_info;

async def check_no_venv;

async def check_binary;

async def check_cache;

async def check_dev_build;

async def check_trailer;

async def check_memo;

async def check_rt_cache;

async def check_memo_no_trailer;
