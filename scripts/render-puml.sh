#!/usr/bin/env bash
# Render all PlantUML diagrams in the repository to PNG next to their sources.
# Shared includes (_*.puml) are skipped.
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
find "$REPO_DIR" -type f -name '*.puml' ! -name '_*.puml' -exec plantuml -charset UTF-8 {} +
