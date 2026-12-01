#!/usr/bin/env bash

# Build every firmware image. Run from the repo root.

set -e

./build.sh beanzee
./build.sh beanzee minimal
./build.sh beanboard
./build.sh beanboard minimal
./build.sh beandeck
./build.sh beandeck minimal
./build.sh beandeck_reva
./build.sh beandeck_reva minimal
