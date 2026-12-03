#!/usr/bin/env bash
set -euo pipefail

# Run from the root of viral-black-cat-flutter-prototype in GitHub Codespaces.
# The source Unity repository is private, so authenticate with the GitHub CLI.
command -v gh >/dev/null || { echo "GitHub CLI (gh) is required." >&2; exit 1; }
gh auth status >/dev/null || { echo "Run 'gh auth login' first." >&2; exit 1; }

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

gh auth setup-git
git clone --depth 1 --branch game \
  https://github.com/bhargav-vagadiya/viral-black-cat.git \
  "$tmp_dir/unity-source"

mkdir -p assets/videos
cp "$tmp_dir/unity-source/Assets/bonking_cat.mp4" assets/videos/
cp "$tmp_dir/unity-source/Assets/clapping_cat.mp4" assets/videos/

echo "Copied both source clips into assets/videos/."
echo "Next run: git add assets/videos/*.mp4 && git commit -m 'Add original cat video test assets' && git push"
