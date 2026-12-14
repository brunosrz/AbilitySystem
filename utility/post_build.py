#!/usr/bin/env python
import os
import shutil
import glob
import sys


def sync_addon_content(project_root, addons_dir):
    os.makedirs(addons_dir, exist_ok=True)

    # Copy the extension configuration and plugin metadata.
    config_src_dir = os.path.join(project_root, "gdextension")
    for file in ["ability_system.gdextension", "plugin.cfg"]:
        src_file = os.path.join(config_src_dir, file)
        if os.path.exists(src_file):
            shutil.copy2(src_file, addons_dir)
            print(f"[POST-BUILD] Synced {file} to {addons_dir}")

    # Keep the distributed addon documentation in sync with the repository root.
    for file in ["README.md", "README.pt.md", "release_note.md", "release_note.pt.md"]:
        src_file = os.path.join(project_root, file)
        if os.path.exists(src_file):
            shutil.copy2(src_file, addons_dir)

    # Copy Ability System and LimboAI editor icons from their source directories.
    addons_icons_dir = os.path.join(addons_dir, "icons")
    os.makedirs(addons_icons_dir, exist_ok=True)
    for relative_dir in ["src/icons", "src/limboai/icons"]:
        source_icons = os.path.join(project_root, relative_dir)
        if os.path.isdir(source_icons):
            for svg_file in glob.glob(os.path.join(source_icons, "*.svg")):
                shutil.copy2(svg_file, addons_icons_dir)


def sync_addons(library_path=None):
    src_dir = os.path.dirname(os.path.abspath(__file__))
    project_root = os.path.dirname(src_dir)

    root_addons = os.path.join(project_root, "addons", "ability_system")
    sync_addon_content(project_root, root_addons)

    demo_addons = os.path.join(project_root, "demo", "addons", "ability_system")
    if os.path.isdir(os.path.join(project_root, "demo")):
        sync_addon_content(project_root, demo_addons)

    # SCons links the extension into the root addon. Copy this build to the
    # consumer project as well so its GDExtension never loads a stale binary.
    if library_path:
        library_path = os.path.abspath(library_path)
        root_bin = os.path.join(root_addons, "bin")
        if os.path.dirname(library_path) == root_bin and os.path.isfile(library_path):
            demo_bin = os.path.join(demo_addons, "bin")
            os.makedirs(demo_bin, exist_ok=True)
            demo_library = os.path.join(demo_bin, os.path.basename(library_path))
            shutil.copy2(library_path, demo_library)
            print(
                f"[POST-BUILD] Synced {os.path.basename(library_path)} to demo/addons/ability_system/bin/"
            )


if __name__ == "__main__":
    sync_addons(sys.argv[1] if len(sys.argv) > 1 else None)
