#!/usr/bin/env bash
# Set up a repository for the beads workflow. See the script it runs for options:
#   ./init-project.sh -h
exec "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/skills/setup-matt-pocock-skills/scripts/init-beads-project.sh" "$@"
