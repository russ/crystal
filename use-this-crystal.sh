#!/bin/bash
# Source this file to use the modified Crystal compiler
# Usage: source ~/Projects/crystal-patched/use-this-crystal.sh

export PATH="$HOME/Projects/crystal-patched/bin:$PATH"

echo "✅ Crystal compiler path updated!"
echo "   Using: $(which crystal)"
echo ""
crystal --version
echo ""
echo "Now you can use:"
echo "  crystal build --release src/yourapp.cr    # Fast parallel compilation"
echo "  crystal build --release --single-module src/yourapp.cr    # Old behavior"
