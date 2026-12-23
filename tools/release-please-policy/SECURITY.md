# Release Policy Dependency Review

This package is isolated release-policy tooling. Production application code
does not depend on it.

## yargs 17.7.3 review

Socket reported the transitive `release-please -> yargs@17.7.3` dependency as
likely obfuscated. The flagged `build/index.cjs` is the package's documented
Rollup-generated CommonJS bundle, not hidden source. Review on 2026-08-30 found:

- npm integrity
  `sha512-GZtjxm/J/4TSxuL3FNYjCmLktBTnIw/rVmKSIyKeYAZpmJB2ig9VauCC5xsa82GNKVKDAqpOn3KVzNt0zmrU0g==`
  matches this lockfile;
- npm `gitHead` `2f7df4db9630f8d1e4c1d7cbae8e69753cb79185` matches
  the official upstream `v17.7.3` tag;
- the upstream release contains one entry-point compatibility fix; and
- npm reports a registry signature for the published package.

`release-please` is intentionally a dev dependency used by the pinned
policy harness and the isolated read-only Release Please eligibility job.
Credential-adjacent release, nightly, and recovery jobs install with
`npm ci --omit=dev --ignore-scripts`, so neither Release Please nor yargs is
installed in credential-adjacent jobs. The all-dependencies harness and
eligibility job use `--ignore-scripts` and run with read-only repository
credentials and no protected environment secret. Eligibility passes only a
boolean and its inspected source SHA to the protected job; it does not pass
dependencies or executable artifacts. The protected job rejects a changed
`main` before minting the App token.

The exact yargs version and integrity are asserted by the offline policy tests.
Changing either requires a new source and supply-chain review.

## glob 14.0.6 override

`npm audit --audit-level=moderate` fails on GHSA-c6wh-w8c3-cv3g because
pinned `release-please` 17.6.0 depends on `code-suggester` 5.0.1, and that
package declares `glob` ^7.1.6. `code-suggester` is transitive through the
harness's `release-please` dev dependency. `release-please` lists it under
`dependencies`, not as its own dev dependency. The published
`code-suggester` 5.0.1 build does not import `glob`. `release-please` stays
17.6.0 so the harness still matches pinned `release-please-action` v5.0.0,
and the reviewed `yargs` 17.7.3 integrity is unchanged.

The package override installs `glob` 14.0.6, the first patched release for
that advisory. Credential-adjacent jobs still install with `--omit=dev`, so
this transitive dev dependency is not present there.

## Release planner transitive packages

The Node 24.20.0 harness keeps Release Please 17.6.0 aligned with the
pinned action. Its HTML parser uses css-select 5.2.2, whose declared
css-what range stops before the fixes in 8.1.0. A scoped override selects
8.1.0 for that parser. It also selects domutils 4.1.2 because css-select
5.2.2 accepts only domutils 3, which has no patched release for
GHSA-42h4-gpjh-8xhf and the five advisories published with it. That moves the
parser's own dom-serializer, domhandler, domelementtype and entities copies to
their matching majors. Revisit both overrides when the planner's dependency
chain can resolve a patched version directly. Check the CommonJS parser
under the pinned Node version and run the release eligibility fixtures.

The lock also updates both semver lines to 5.7.3 and 7.8.6 within their
declared ranges. All of these updates are confined to the development tree.
Keep the moderate audit threshold and verify a clean install with and
without dev dependencies when updating these pins.

## AJV advisory

The same review found GitHub advisory `GHSA-2g4f-4pwh-qvx6` against the former
AJV 8.17.1 pin. These validators never enable AJV's affected `$data` option,
but the direct dependency was upgraded to patched AJV 8.20.0. A clean npm audit
is required as rollout evidence whenever this lockfile changes.
