#!/usr/bin/env bash

# Build every firmware image. Run from the repo root.
# Usage: ./build-all.sh [ram]   (ROM images if not 'ram')

set -e

./build.sh beanzee basic $1
./build.sh beanzee minimal $1
./build.sh beanboard basic $1
./build.sh beanboard minimal $1
./build.sh beandeck basic $1
./build.sh beandeck minimal $1
./build.sh beandeck_reva basic $1
./build.sh beandeck_reva minimal $1
