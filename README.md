# GNU sed 4.10

## Targets

- `legacy_build` runs upstream `./configure --disable-nls --without-selinux --without-libsmack && make` from the official GNU sed 4.10 release tarball.
- `legacy_binary` exposes the resulting `sed`.
- `legacy_test` runs the wired upstream `testsuite/` scripts against `legacy_binary`.
- `bazel_build` and `bazel_binary` build `sed` with native `cc_binary` from the same release sources.
- `bazel_test` runs the same wired upstream `testsuite/` scripts against `bazel_binary`.
- `parity_test` compares curated CLI cases byte-for-byte between the legacy and Bazel binaries.

## Build Profile

The legacy profile is the upstream default configure profile with `--disable-nls`, `--without-selinux`, and `--without-libsmack`.
`--disable-nls` keeps gettext catalogs and translated diagnostics out of the parity surface. `--without-selinux` and `--without-libsmack` keep optional host security-label libraries and labels out of the build and test surface; sed's regular file-editing behavior remains covered by the wired suite.

The native build mirrors the observed `make V=1` profile from that configure invocation: generated `config.h`, gnulib replacement headers, and `sed/version.c` come from the same configure/make generation step; source files match the observed `lib/libsed.a`, `sed/libver.a`, and `sed/sed` link inputs; compile flags include upstream's default `-g -O2`, `-DHAVE_CONFIG_H`, `-DLOCALEDIR="/usr/local/share/locale"`, and warning suppressions. No global Bazel `-c opt` transition is used.

## Upstream Suite

GNU sed 4.10's sed-specific upstream suite is the Automake `TESTS` list in `testsuite/local.mk`.
`legacy_test` and `bazel_test` run the same `WIRED_TESTS` list of unchanged shell scripts through a small driver that supplies `srcdir`, `abs_top_srcdir`, `abs_top_builddir`, `built_programs=sed`, and a `sed/sed` path entry matching what `testsuite/init.sh` expects. The driver preserves exit-77 skips, fails if any script fails, and rejects a run with zero passes.

Wired coverage is 62 upstream shell tests; on this host that suite reports 56 passes, 6 upstream skips, and 0 failures for both binaries. Excluded tests are documented in `upstream_inventory_exclusions.txt`: two Perl tests, locale-specific multibyte tests requiring unpinned host locale data, the valgrind/Japanese-locale UMR test, and the SELinux label test disabled by the build profile. The same file also records two support scripts that match the inventory glob but are not Automake `TESTS` entries. `upstream_inventory_test` reconciles the wired list and exclusions against `@gnu_sed_src//:tests_tree`, and `suite_polarity_test` proves the driver fails when a real upstream test runs against `/bin/true`.

## Parity Evidence

The strongest evidence is suite parity: the same 62 wired upstream `testsuite/` scripts run against both the autotools-built and Bazel-built binaries. `parity_test` adds byte-identical checks for stdin substitution, quiet printing, extended regular expressions, multiple expressions, `--version`, `--help`, and an invalid command case. No output normalization is applied.

## Known Gaps

This port models the Linux host profile produced by `./configure --disable-nls --without-selinux --without-libsmack`.
It does not model translated output, SELinux/SMACK integration, locale-specific multibyte behavior that depends on host locale databases, Perl harness tests, install artifacts, or the separate gnulib test subtree run by full `make check`.
