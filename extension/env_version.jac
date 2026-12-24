"""The version of a jac or neojac binary, read from its files where possible and cached
by its hash."""

import from "path" { join, dirname, basename }
import from "process" { env }
import from "node:buffer" { Buffer }
import from "fs/promises" { readdir, stat, readFile, writeFile, mkdir, open }
import from js { js_global }

glob DIST_PREFIX: str = "jaclang-",
     DIST_SUFFIX: str = ".dist-info",
     TOML_VERSION_RE: any = new(RegExp, "^version\\s*=\\s*\"([^\"]+)\"", "m"),
     TRAILER_SIZE: int = 80,
     TRAILER_MAGIC: str = "JACBIN01",
     VERSION_TIMEOUT_MS: int = 30000;

glob version_cache: dict[str, any] = {};

glob memo: any = None;

def dist_info_version(entries: list[str]) -> any;

async def list_dir(p: str) -> list[str];
async def version_from_dist_info(jac_path: str) -> any;

async def version_from_binary(jac_path: str) -> any;
def is_neojac(jac_path: str) -> bool;
def dev_build_root(jac_path: str) -> any;
async def version_from_jac_toml(repo: str) -> any;
async def binary_hash(jac_path: str) -> any;

def memo_file -> str;

async def load_memo -> any;

async def remember(hash: str, version: str);
def jac_cache_roots -> list[str];
async def version_from_rt_cache(hash: str) -> any;
async def release_version(jac_path: str) -> any;

async def mtime_of(p: str) -> float;

async def get_jac_version(jac_path: str) -> any;

def clear_version_cache;
