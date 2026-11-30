#!/usr/bin/env bash
# Repo-root helper. The real script lives with the other pack drivers.
# From the lex1dx-parallel-paper checkout:  bash run/collapse_threads.sh
# From replication/:                        bash run/collapse_threads.sh
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec bash "$HERE/../replication/run/collapse_threads.sh" "$@"
