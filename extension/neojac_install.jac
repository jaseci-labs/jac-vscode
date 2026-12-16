"""Installing neojac where it is missing, the way its own install.sh does.

The release's one file, checked against its checksum, goes to ~/.local/bin/neojac (or NEOJAC_BIN_DIR)
and follows the releases from then on."""

import from "vscode" { window, ProgressLocation, env as vsenv, Uri }
import from "crypto" { createHash }
import from "fs" { createReadStream, createWriteStream }
import from "fs/promises" { mkdir, rename, rm }
import from "path" { join }
import from "process" { env, arch, pid }
import from "stream" { Readable }
import from "stream/promises" { pipeline }
import from "zlib" { createGunzip }
import from js { js_global }

glob NEOJAC_RELEASES: str = "https://github.com/jaseci-labs/neojac/releases",
     NEOJAC_SITE: str = "https://neojac.dev/",
     NEOJAC_WINDOWS_SETUP: str = "https://neojac.dev/download/windows-x86_64",
     PROGRESS_STEP_BYTES: int = 2 * 1024 * 1024;

def release_asset(version: str, os_name: str, cpu: str) -> str;

def neojac_bin_dir -> str;

async def fetch_text(url: str) -> str;

obj Download {
    has on_progress: any,
        total: int = 0,
        received: int = 0,
        reported: int = 0,
        hash: any = None;

    def postinit;

    def take(chunk: any);
}

async def download_neojac(on_progress: any) -> str;

async def install_neojac -> str;
