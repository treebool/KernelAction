#!/bin/sh
set -eu

echo "Rename Official Local Version String for SukiSU-Nova"
sed -i 's/-MoonWake-\([0-9.]\+\)/-MoonWake-SukiSU-Nova-\1/' localversion-moon
