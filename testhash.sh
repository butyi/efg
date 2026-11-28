#!/bin/bash

set -e

if [ -z "$1" ]; then
    echo "Checkout an older commit, build all, download."
    echo "Purpose is to find last working commit, when I commit changes without test on real hardware, only on naked devboard."
    echo "Usage: $0 <commit-hash>"
    exit 1
fi

echo "Checkout: $1"

git reset --hard HEAD
git checkout "$1"

echo "Build..."
c

echo "Program..."
p

echo "Done."
