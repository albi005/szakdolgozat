#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
typst compile "$ROOT/main.typ" "$ROOT/thesis.pdf"
echo "Built: thesis.pdf"
