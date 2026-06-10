#!/bin/sh
set -eu

runner=$1
test_script=$2

case "$runner" in
  /*) ;;
  *) runner=$PWD/$runner ;;
esac
case "$test_script" in
  /*) ;;
  *) test_script=$PWD/$test_script ;;
esac

if "$runner" /bin/true "$test_script"; then
  echo "suite unexpectedly passed with /bin/true" >&2
  exit 1
fi
