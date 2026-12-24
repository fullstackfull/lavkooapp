#!/usr/bin/env bash
#
# Carry the backend's recorded customer v1 answer shapes into this repository.
#
# The files under test/fixtures/customer_v1_shapes are NOT written here. They are written by
# tests/Feature/CustomerApi/AnswerShapesTest and ConfigAnswerShapeTest in fullstackfull/lavkoo, against
# a real database and a real engine, and copied across unchanged -- that is the whole point: the app's
# fixtures are the server's own rendering of its answers rather than a payload somebody captured by hand
# and pasted into a test.
#
# This is the customer half of tool/sync_seller_v3_shapes.sh in lavkooappseller, and it exists for the
# same reason: ApiSnapshotService on the server compares routes, methods, auth and request FIELDS and
# nothing about a response, and every *_test.dart here that parses a captured payload can only notice a
# change to THIS app. A key the server renamed was caught by neither.
#
# Usage, from the root of this repository:
#
#   tool/sync_customer_v1_shapes.sh /path/to/lavkoo
#
# Then run `flutter test test/customer_v1_answer_shapes_test.dart`. If it is red, the server has moved a
# key the app reads: fix the app, do not edit the fixture. If a key was ADDED, the test names it and you
# either read it or record the new contract deliberately.
#
# There is no step in this repository's CI that does this on its own: a cloud job here cannot read the
# backend repository without a cross-repository credential, which is an owner decision. Until there is
# one, this script is the carry-over, and the backend commit it ran against is written into
# test/fixtures/customer_v1_shapes/SOURCE.txt so a stale copy can at least be recognised.
set -euo pipefail

backend="${1:-}"
if [[ -z "$backend" ]]; then
  echo "usage: tool/sync_customer_v1_shapes.sh /path/to/a/lavkoo/checkout" >&2
  exit 64
fi

source_dir="$backend/docs/gcc/customer-v1-shapes"
if [[ ! -d "$source_dir" ]]; then
  echo "no $source_dir: is $backend a checkout of fullstackfull/lavkoo?" >&2
  exit 66
fi

target_dir="$(cd "$(dirname "$0")/.." && pwd)/test/fixtures/customer_v1_shapes"
mkdir -p "$target_dir"
rm -f "$target_dir"/*.json

cp "$source_dir"/*.json "$target_dir"/

# Two whole answers of a server that serves a market this app was not built for (ASeventhMarketIsToldToBothAppsTest).
seventh_dir="$(dirname "$target_dir")/a_seventh_market"
mkdir -p "$seventh_dir"
cp "$backend"/docs/gcc/a-seventh-market/{storefronts,deep-link}.json "$seventh_dir"/

{
  echo "The shapes in this folder were copied from fullstackfull/lavkoo by tool/sync_customer_v1_shapes.sh."
  echo "Do not edit them here: edit the answer, re-record them there, and run the script again."
  echo
  echo "backend branch: $(git -C "$backend" rev-parse --abbrev-ref HEAD)"
  echo "backend commit: $(git -C "$backend" rev-parse HEAD)"
  echo "copied files:   $(ls -1 "$target_dir"/*.json | grep -v '/MANIFEST.json$' | wc -l | tr -d ' ')"
} > "$target_dir/SOURCE.txt"

echo "copied $(ls -1 "$target_dir"/*.json | grep -v '/MANIFEST.json$' | wc -l | tr -d ' ') shapes and their manifest into test/fixtures/customer_v1_shapes"
echo "now run: flutter test test/customer_v1_answer_shapes_test.dart test/a_seventh_market_over_the_servers_answer_test.dart"
