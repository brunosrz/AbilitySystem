"""Refresh the engine-module projection from the AbilitySystem master source."""

from __future__ import annotations

import argparse
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path


def run_git(repo: Path, *args: str, check: bool = True) -> str:
    result = subprocess.run(
        ["git", *args],
        cwd=repo,
        check=check,
        capture_output=True,
        text=True,
    )
    if check and result.returncode != 0:
        command = " ".join(["git", *args])
        raise RuntimeError(f"{command} failed:\n{result.stderr.strip()}")
    return result.stdout.strip()


def ignore_projection_metadata(_: str, names: list[str]) -> set[str]:
    return {
        name
        for name in names
        if name == ".git" or "pycache" in name.lower() or name.endswith(".pyc")
    }


def clear_projection_root(path: Path) -> None:
    for entry in path.iterdir():
        if entry.name == ".git":
            continue
        if entry.is_dir() and not entry.is_symlink():
            shutil.rmtree(entry)
        else:
            entry.unlink()


def copy_module_source(source: Path, destination: Path) -> None:
    clear_projection_root(destination)
    shutil.copytree(
        source,
        destination,
        dirs_exist_ok=True,
        ignore=ignore_projection_metadata,
        symlinks=True,
    )

    blackboard_editor = destination / "limboai/editor/blackboard_plan_editor.cpp"
    if blackboard_editor.is_file():
        content = blackboard_editor.read_text(encoding="utf-8")
        content = content.replace("InputClassEnums::", "Input::")
        blackboard_editor.write_text(content, encoding="utf-8")


def run_pre_commit(source_worktree: Path) -> None:
    print("Validating master source with all pre-commit hooks...")
    subprocess.run(
        [sys.executable, "-m", "pre_commit", "run", "--all-files"],
        cwd=source_worktree,
        check=True,
    )

    changed = run_git(source_worktree, "status", "--porcelain")
    if changed:
        raise RuntimeError(
            "Pre-commit changed the checked-out master source. Commit those "
            "formatting fixes to master before regenerating the projection."
        )


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description=(
            "Project AbilitySystem/src into the root of the engine-module-src branch."
        )
    )
    parser.add_argument("--remote", default="origin", help="Git remote to use")
    parser.add_argument(
        "--source-branch", default="master", help="Branch containing the source tree"
    )
    parser.add_argument(
        "--projection-branch",
        default="engine-module-src",
        help="Branch that receives the projected source tree",
    )
    parser.add_argument(
        "--push",
        action="store_true",
        help="Push the refreshed projection branch to the remote",
    )
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    repo = Path(run_git(Path.cwd(), "rev-parse", "--show-toplevel"))

    run_git(repo, "fetch", args.remote, args.source_branch, args.projection_branch)
    source_ref = f"refs/remotes/{args.remote}/{args.source_branch}"
    projection_ref = f"refs/remotes/{args.remote}/{args.projection_branch}"
    source_commit = run_git(repo, "rev-parse", source_ref)

    with tempfile.TemporaryDirectory(prefix="ability-system-projection-") as temp:
        temp_root = Path(temp)
        source_worktree = temp_root / "source"
        projection_worktree = temp_root / "projection"

        run_git(repo, "worktree", "add", "--detach", str(source_worktree), source_ref)
        try:
            run_git(
                source_worktree,
                "submodule",
                "update",
                "--init",
                "--recursive",
                "--",
                "src/limboai",
            )
            run_pre_commit(source_worktree)

            source_tree = source_worktree / "src"
            if not (source_tree / "SCsub").is_file():
                raise RuntimeError(f"{source_tree} is missing the engine module SCsub")

            run_git(
                repo,
                "worktree",
                "add",
                "-B",
                args.projection_branch,
                str(projection_worktree),
                projection_ref,
            )
            try:
                copy_module_source(source_tree, projection_worktree)
                run_git(projection_worktree, "add", "--all")
                staged_diff = subprocess.run(
                    ["git", "diff", "--cached", "--quiet"],
                    cwd=projection_worktree,
                    check=False,
                )
                if staged_diff.returncode == 0:
                    print(
                        f"{args.projection_branch} already matches "
                        f"{args.source_branch} src at {source_commit[:12]}"
                    )
                    return 0

                empty_hooks = temp_root / "empty-hooks"
                empty_hooks.mkdir()
                # The full hook suite just ran on master; this projection tree
                # does not contain the repository-wide pre-commit config.
                run_git(
                    projection_worktree,
                    "-c",
                    f"core.hooksPath={empty_hooks}",
                    "commit",
                    "-m",
                    f"build: project src from {args.source_branch}@{source_commit[:12]}",
                )
                projection_commit = run_git(projection_worktree, "rev-parse", "HEAD")

                if args.push:
                    run_git(
                        projection_worktree,
                        "push",
                        args.remote,
                        f"HEAD:refs/heads/{args.projection_branch}",
                    )

                print(f"Source: {args.source_branch} {source_commit}")
                print(f"Projection: {args.projection_branch} {projection_commit}")
                if not args.push:
                    print(
                        "Projection was committed locally; pass --push to publish it."
                    )
            finally:
                run_git(repo, "worktree", "remove", "--force", str(projection_worktree))
        finally:
            run_git(repo, "worktree", "remove", "--force", str(source_worktree))

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
