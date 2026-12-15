"""Validate Conventional Commit subjects and pull request titles."""

from __future__ import annotations

import os
import re
import subprocess
import sys


CONVENTIONAL_SUBJECT = re.compile(r"^[a-z][a-z0-9-]*(?:\([^)]+\))?!?:\s+\S.*$")


def is_conventional_subject(subject: str) -> bool:
    return CONVENTIONAL_SUBJECT.fullmatch(subject) is not None


def main() -> int:
    title = os.environ.get("PR_TITLE", "")
    base_sha = os.environ.get("PR_BASE_SHA", "")
    head_sha = os.environ.get("PR_HEAD_SHA", "")
    if not title or not base_sha or not head_sha:
        print("PR_TITLE, PR_BASE_SHA and PR_HEAD_SHA must be set", file=sys.stderr)
        return 2

    try:
        output = subprocess.check_output(
            [
                "git",
                "log",
                "--no-merges",
                "--format=%s",
                f"{base_sha}..{head_sha}",
            ],
            text=True,
        )
    except subprocess.CalledProcessError as error:
        print(f"Could not read pull request commit subjects: {error}", file=sys.stderr)
        return 2

    subjects = output.splitlines()
    if not is_conventional_subject(title):
        print(f"Pull request title is not Conventional Commits: {title!r}")

    invalid_subjects = [
        subject for subject in subjects if not is_conventional_subject(subject)
    ]
    for subject in invalid_subjects:
        print(f"Commit subject is not Conventional Commits: {subject!r}")

    if not subjects:
        print("No commits found between the pull request base and head")
        return 1
    if invalid_subjects or not is_conventional_subject(title):
        return 1

    print(
        f"Conventional Commit check passed for PR title and {len(subjects)} commit(s)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
