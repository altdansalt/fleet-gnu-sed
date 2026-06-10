#!/bin/sh
set -eu

if [ "$#" -lt 2 ]; then
  echo "usage: $0 SED TEST..." >&2
  exit 2
fi

sed_bin=$1
shift
case "$sed_bin" in
  /*) ;;
  *) sed_bin=$PWD/$sed_bin ;;
esac

srcroot=
for test_script in "$@"; do
  case "$test_script" in
    /*) abs_test=$test_script ;;
    *) abs_test=$PWD/$test_script ;;
  esac
  candidate=${abs_test%/testsuite/*}
  if [ "$candidate" != "$abs_test" ]; then
    srcroot=$candidate
    break
  fi
done

if [ -z "$srcroot" ] || [ ! -f "$srcroot/testsuite/init.sh" ]; then
  echo "could not determine upstream source root from test arguments" >&2
  exit 2
fi

passed=0
skipped=0
failed=0

mkdir -p "$TEST_TMPDIR/home"

for test_script in "$@"; do
  case "$test_script" in
    /*) ;;
    *) test_script=$PWD/$test_script ;;
  esac

  workdir=$(mktemp -d "$TEST_TMPDIR/sed-test.XXXXXX")
  mkdir -p "$workdir/sed"
  ln -s "$sed_bin" "$workdir/sed/sed"

  if (
    cd "$workdir"
    env -i \
      PATH=/usr/bin:/bin \
      HOME="$TEST_TMPDIR/home" \
      TMPDIR="$TEST_TMPDIR" \
      SHELL=/bin/sh \
      VERSION=4.10 \
      LC_ALL=C \
      LOCALE_FR=none \
      LOCALE_FR_UTF8=none \
      LOCALE_JA=none \
      AWK=awk \
      abs_top_builddir="$workdir" \
      abs_top_srcdir="$srcroot" \
      abs_srcdir="$srcroot" \
      built_programs=sed \
      srcdir="$srcroot" \
      top_srcdir="$srcroot" \
      CC=cc \
      CONFIG_HEADER=config.h \
      MAKE=make \
      MALLOC_PERTURB_=87 \
      PACKAGE_BUGREPORT=bug-sed@gnu.org \
      PACKAGE_VERSION=4.10 \
      PERL=perl \
      /bin/sh "$test_script"
  ); then
    echo "PASS: $test_script"
    passed=$((passed + 1))
  else
    status=$?
    if [ "$status" -eq 77 ]; then
      echo "SKIP: $test_script"
      skipped=$((skipped + 1))
    else
      echo "FAIL: $test_script status=$status" >&2
      failed=$((failed + 1))
    fi
  fi
done

echo "TOTAL: $((passed + skipped + failed)) PASS: $passed SKIP: $skipped FAIL: $failed"
if [ "$passed" -eq 0 ]; then
  echo "every test skipped or failed: nothing verified is not a pass" >&2
  exit 1
fi
test "$failed" -eq 0
