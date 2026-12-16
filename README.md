# AxolotlLauncher

A Minecraft launcher with an original pink-and-purple visual identity.

## Windows preview

Download the latest Windows installer from the [Releases page](https://github.com/bucketstarrrYT/Axolotllauncher/releases).

## Build locally

Requirements: Windows 10/11 x64, Bun, Rust stable/MSVC build tools, Python 3 and Pillow.

~~~powershell
bun install --frozen-lockfile
bun run typecheck
bun run build:web
python -m pip install pillow
python scripts/generate-axolotl-icons.py
bun run tauri build --bundles nsis
~~~

The installer is written to src-tauri/target/release/bundle/nsis/.

## Privacy and security notes

- Launcher usage telemetry and hardware reporting are disabled.
- Uninstall reporting is disabled.
- The inherited updater and background updater are disabled. Updates must be installed manually from a verified release until AxolotlLauncher has its own signed update channel.
- The upstream Microsoft OAuth client ID is not reused. Microsoft account login stays unavailable until the publisher configures its own AXOLOTL_MS_CLIENT_ID.
- Minecraft downloads use Mojang/Microsoft endpoints; mod discovery uses upstream providers where supported.

This does not constitute a malware-free or security-certified guarantee. Review the source, dependencies and each release artifact before installing. A GitHub-hosted build is not equivalent to an independent security audit.

## License

This project is based on code distributed under GPL-3.0-only. The original license and third-party notices are retained in this repository. Modified versions must preserve applicable GPL notices and provide corresponding source code.
