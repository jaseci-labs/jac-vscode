"""Paths and executables across Linux, macOS and Windows."""

import from "os" { homedir }
import from "process" { env, platform }
import from "path" { join, delimiter, isAbsolute, sep }
import from "fs/promises" { access, realpath, stat }

def is_windows -> bool;

def is_mac -> bool;

def jac_exe_name -> str;

def neojac_exe_name -> str;

def python_exe_name -> str;

def env_bin_dir -> str;

def home_dir -> str;

def path_dirs -> list[str];

def expand_home(p: str) -> str;

def is_absolute_path(p: str) -> bool;

def tildify(p: str) -> str;

async def file_exists(p: str) -> bool;
async def is_file(p: str) -> bool;

async def real_path(p: str) -> str;
def command_names(name: str) -> list[str];
async def which(name: str) -> str | None;
