# GNU sed fleet port

Upstream: GNU sed 4.10 from `https://ftp.gnu.org/gnu/sed/sed-4.10.tar.xz`.

Port run: Codex in the exe.dev VM on 2026-06-10. Initial scouting and implementation took roughly 2 hours of wall-clock time.

Capability path: paved autotools/C path using `@hello_build//tools:autotools.bzl%configure_make` for the legacy side, a generated configure-header action for the native side, upstream inventory reconciliation, unchanged upstream shell tests, and parity tests.

What broke:

- The upstream release generates `config.h`, gnulib replacement headers, SELinux stub headers, and `sed/version.c` during configure/make. The native build has an explicit `generated_files` action that runs the same configure profile and copies those declared outputs.
- The upstream tests assume Automake's `TESTS_ENVIRONMENT` plus `testsuite/init.sh`; the driver supplies the expected `srcdir`, `abs_top_srcdir`, `abs_top_builddir`, and a `sed/sed` directory in the initial working directory so the unchanged scripts can run against either binary.
- Full `make check` also runs the gnulib test subtree. The task called out the sed `testsuite/` suite as the real validation target, so this port wires that suite and documents the gnulib subtree as out of scope.
- Locale-specific, Perl, valgrind, and SELinux tests need dependencies or host data outside the pinned baseline. They are excluded with reasons in `upstream_inventory_exclusions.txt`.

Review findings:

- The latest GNU sed release was verified from the GNU FTP index as 4.10, dated 2026-04-21, and the tarball SHA256 was verified locally as `b8e72182b2ec96a3574e2998c47b7aaa64cc20ce000d8e9ac313cc07cecf28c7`.
- Scout `./configure --disable-nls --without-selinux --without-libsmack && make V=1 && make check` passed with `TOTAL: 287`, `PASS: 217`, `SKIP: 70`, `FAIL: 0`.
- The sed-specific wired list has 62 scripts. `upstream_inventory_exclusions.txt` documents 13 excluded tests and 2 support scripts that match the inventory glob but are not Automake `TESTS` entries. The same `WIRED_TESTS` variable drives `legacy_test`, `bazel_test`, and `upstream_inventory_test`.
- The hand-written driver has both required guards: `suite_polarity_test` runs a real upstream script against `/bin/true`, and the driver fails a zero-pass run.

Residue:

- The native source list is transcribed from `make V=1` for GNU sed 4.10 and should be regenerated when the upstream version changes.
- The port does not model NLS, SELinux/SMACK, unpinned host locale databases, Perl tests, install artifacts, or the gnulib test subtree.

## Review (Claude, 2026-06-10, adversarial pass)

- No defects found — second consecutive clean review. Verified hands-on:
  77 testsuite files reconcile exactly (62 wired + 15 excluded); both
  spot-checked locale exclusions are real (the scripts reference
  en_US.UTF-8); the 6 runtime skips are upstream-legitimate
  require_valgrind_ self-skips, identical on both sides (62 run / 56
  pass / 6 skip / 0 fail); the unwire probe turns the inventory red.
- The driver carries the refuse-vacuous-green guard — the rule harvested
  from the gnu-hello review arrived here through the skill, which is the
  port->review->harvest loop doing exactly what it is for.
- Harvested to hello-build backlog: pinned locale data as a dependency
  class — 9 of the 15 exclusions are "host locale data is not pinned",
  the same host-data class as tmux's terminfo lesson.
