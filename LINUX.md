# NoodleS on Linux

This document collects Linux-specific setup steps, testing commands, and current workarounds while the main repository documentation stays focused on Windows.

## Requirements

- A writable checkout of NoodleS (avoid spaces in the checkout path if you plan to use the `.desktop` entry).
- Python 3.12 (reference setup; `pyproject.toml` requires Python >= 3.12).
- Serpentine3D installed separately for CAD scene integration.
- Optional desktop utilities for file associations: `xdg-mime`, `update-desktop-database`, and `update-mime-database`.

## Setup

### Using the helper script

Run from the repository root:

```bash
./Install_NoodleS.sh
```

What it does:
- Creates `.venv` using `python3` if it does not already have an executable interpreter.
- Installs `requirements.txt`.
- Installs `NoodleSBridge` into `~/.serpentine3d/plugins` (or `$SERP3D_PLUGIN_DIR`, or the path passed via `--destination`).

Current caveats with `Install_NoodleS.sh`:
- It uses `python3`, which may not be Python 3.12 on systems with another default Python.
- It skips `.noodles` file-association registration.

### Manual setup

To pin Python 3.12 and include desktop file association:

```bash
python3.12 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python -m noodles.install_bridge
.venv/bin/python -m noodles.install_file_association
```

Pass `--destination /path/to/plugins` to `noodles.install_bridge` (or set `SERP3D_PLUGIN_DIR`) if Serpentine3D uses a custom plugin directory.

## Launching NoodleS

From the repository root:

```bash
./Launch_NoodleS.sh
```

Current caveat: `Launch_NoodleS.sh` does not forward command-line arguments. To open a specific graph or pass flags such as `--empty`, invoke the virtual environment directly:

```bash
.venv/bin/python -m noodles "examples/First Graph.noodles"
```

You can also start NoodleS from Serpentine3D by entering `noodles` in its command line. On Linux, the bridge launches `.venv/bin/python -E NoodleS.pyw --bridge-session <id>` from the checkout recorded in `~/.serpentine3d/plugins/_noodles_core/editor-path.txt` and clears host Qt environment variables (`QT_PLUGIN_PATH`, `QT_QPA_PLATFORM_PLUGIN_PATH`, `QT_QPA_PLATFORM`).

## Desktop and `.noodles` file association

Running:

```bash
.venv/bin/python -m noodles.install_file_association
```

creates:
- `~/.local/share/applications/noodles.desktop`
- `~/.local/share/mime/packages/application-x-noodles-graph.xml`

Current workarounds:
- **MIME database refresh:** `noodles.install_file_association` currently calls `update-desktop-database` on the MIME packages directory instead of `update-mime-database`. If your file manager does not recognize `.noodles` files after installation, run this if `update-mime-database` is installed:
  ```bash
  update-mime-database ~/.local/share/mime
  ```
- **Spaces in the checkout path:** The generated `Exec=` line in `noodles.desktop` is not quoted. Keep the checkout in a path without spaces, or quote the interpreter and `NoodleS.pyw` paths manually in `~/.local/share/applications/noodles.desktop`.
- **Moving the checkout:** Rerun `.venv/bin/python -m noodles.install_file_association` and `.venv/bin/python -m noodles.install_bridge` from the new location.

## Uninstalling (workaround)

Save your work and close NoodleS and Serpentine3D first.

**Known issue:** `Uninstall_NoodleS.sh` currently exits without removing anything. It invokes `.venv/bin/python -m noodles.uninstall`, which refuses to run from inside the `.venv` it is meant to delete; because the script uses `set -e`, it stops before `rm -rf .venv`.

### Workaround

1. Remove the bridge registered to this checkout and its `.venv`. From the repository root, use system Python (deactivate `.venv` first if it is active):
   ```bash
   python3 -m noodles.uninstall
   ```
   Pass `--destination /path/to/plugins` (or set `SERP3D_PLUGIN_DIR`) if you installed the bridge to a custom directory.

2. `noodles.uninstall` does not remove Linux desktop integration. Check the `Exec=` line in `~/.local/share/applications/noodles.desktop` first: the entry and MIME definition are shared by all NoodleS checkouts for this user. If the entry points to another checkout, is missing, or you cannot confirm ownership, leave both files alone. If it points to the checkout you are removing and you no longer need the association, remove the two files and refresh the databases where available:
   ```bash
   rm -f "$HOME/.local/share/applications/noodles.desktop" \
         "$HOME/.local/share/mime/packages/application-x-noodles-graph.xml"
   if command -v update-desktop-database >/dev/null 2>&1 && [ -d "$HOME/.local/share/applications" ]; then
     update-desktop-database "$HOME/.local/share/applications"
   fi
   if command -v update-mime-database >/dev/null 2>&1 && [ -d "$HOME/.local/share/mime" ]; then
     update-mime-database "$HOME/.local/share/mime"
   fi
   ```
   This does not edit `mimeapps.list`. If the desktop still shows a stale default for `.noodles` files, change or clear that file type's default in your desktop settings, if supported.

## Running tests

### Standard Python and Qt suite

Run from the repository root with Qt's offscreen platform plugin:

```bash
QT_QPA_PLATFORM=offscreen .venv/bin/python -m unittest discover -s tests -v
```

Notes:
- Some tests bind loopback TCP sockets for the bridge.
- Windows registry tests (`AssociationUninstallTests`) are skipped on Linux; Linux desktop/MIME tests (`LinuxFileAssociationTests`) run on Linux.
- Native CAD tests are skipped unless `NOODLES_TEST_SERPENTINE_SOURCE` is set.
- `noodles/workbench.py` requests the `Segoe UI` font, and layout tests only load Windows font files when `WINDIR` is set. On Linux, Qt falls back to the system sans-serif font, which can cause font-metric differences in layout assertions if the fallback font is significantly wider.

### Native CAD tests

Use a separate Python 3.12 virtual environment and point `NOODLES_TEST_SERPENTINE_SOURCE` at the extracted Serpentine3D source root (the directory containing the `serpentine3d` package):

```bash
python3.12 -m venv .test-output/native-env
.test-output/native-env/bin/python -m pip install -r requirements.txt \
  "cadquery-ocp==7.9.3.1.1" "numpy>=1.26" "PyOpenGL>=3.1" "ezdxf>=1.1"
printf 'Path to the extracted Serpentine3D source root: '
IFS= read -r NOODLES_TEST_SERPENTINE_SOURCE
NOODLES_TEST_SERPENTINE_SOURCE="$NOODLES_TEST_SERPENTINE_SOURCE" \
  QT_QPA_PLATFORM=offscreen \
  .test-output/native-env/bin/python -m unittest discover -s tests -p test_point_native.py -v
```

Remove `-p test_point_native.py` to include the rest of the native CAD test suites.

### Viewport diagnostics

After creating the native test environment above, run these from the repository root in a live desktop session with OpenGL (without `QT_QPA_PLATFORM=offscreen`). All three tools need the Serpentine3D source root:

```bash
(
  printf 'Path to the extracted Serpentine3D source root: '
  IFS= read -r NOODLES_TEST_SERPENTINE_SOURCE
  export NOODLES_TEST_SERPENTINE_SOURCE
  unset QT_QPA_PLATFORM
  .test-output/native-env/bin/python tools/benchmark_grids.py --mode native
  .test-output/native-env/bin/python tools/verify_operations_render.py --surfaces
  .test-output/native-env/bin/python tools/verify_vector_preview.py
)
```

## Logs and runtime files

- Editor log: `.logs/noodles.log` inside the checkout.
- Serpentine3D plugin directory: `~/.serpentine3d/plugins` (`NoodleSBridge.py` and `_noodles_core/`).
- Bridge descriptors: `~/.serpentine3d/noodles/bridge.json` and `~/.serpentine3d/noodles/bridge.instances/` (these contain session tokens; omit them from bug reports).
