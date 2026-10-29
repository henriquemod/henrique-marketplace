#!/bin/sh
exec python3 "$(dirname "$0")/commit-attribution.py" "$@"
