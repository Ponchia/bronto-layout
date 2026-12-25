# npm beta publication

Lifecycle: current

The intended package identity is `@ponchia/layout`, published by an authorized
owner of that npm scope from `Ponchia/bronto-layout`. Verify the live npm
identity and permission before the first write. First publication and subsequent
trusted-publisher releases have different authentication paths. The current
registry state must be checked live; a GitHub tag or release is not npm availability.

## Publisher — source-locked since 30 October 2026

The 24 October hold is lifted by the same publisher `@ponchia/ui` and
`@ponchia/annotations` already release with. Every OIDC-capable registry npm
(11.21.1 and 12.2.1) bundles Undici 6.29.0 with a high-severity advisory, and a
bundled dependency cannot be overridden, so the runner's npm never publishes.
The inventory and remediation evidence are in
[Bronto UI issue 234](https://github.com/Ponchia/bronto-ui/issues/234).

- `scripts/source-publisher.mjs` and `scripts/extract-publisher-source.py`
  download the **unchanged** npm 11.21.1 source, pinned by commit, byte count,
  SHA-512 and file inventory in `tooling/publisher/source.json`.
- Its production dependencies install from `tooling/publisher/package-lock.json`,
  which overrides `undici` 6.29.1 and `ip-address` 10.7.4, plus security-fixed
  `glob` 14.0.9, `minimatch` 11.0.12 and `tar` 8.1.7. These major versions intentionally
  replace the unchanged upstream ranges through exact, GHSA-referenced
  `reviewedDirectReplacements` in `source.json` and graph-wide overrides.
- `scripts/audit-publishing-tooling.mjs` audits the complete installed graph and
  fails on any high/critical finding. Nothing is repacked, no bundled metadata is
  edited and no advisory is waived.

The tag workflow's read-only `publisher-readiness` job prepares and audits it
before the privileged `publish-npm` job can start. That job sparse-checks out
only those publisher files (never package source), prepares and audits them
again, and publishes with `publisher-cli.cjs`. Both jobs test the pinned tar 8
adapter with local pack and publish dry runs. Only archive commands and
version checks use the adapter. Registry queries and tag management use
the original npm CLI. Run `npm run publisher:readiness` locally to test
the same policy and pack `@ponchia/layout` without publishing.

The library's dependency graph is separate from this publishing toolchain.

## First publication

Done on 30 October 2026 for 0.5.0-beta.2. It has no provenance, and npm also
pointed `latest` at it because a new package needs one; since 6 November 2026
the release workflow owns `latest` (see [dist-tags](#dist-tags)). The procedure remains for a fork or a newly scoped package. The
registry does not authorize a first release through OIDC. Qualify a new beta from reviewed main using the
[release gates](release-checklist.md). Use its exact built archive, not an old
tarball merely because it already exists. Publish it with the source-locked
publisher, not a locally installed npm, which bundles the same advisory. Keep its
login in a private throwaway config on a shared machine:

```sh
PUBLISHER="$(mktemp -d)"
node scripts/source-publisher.mjs prepare "$PUBLISHER/npm"
node scripts/source-publisher.mjs audit "$PUBLISHER/npm" "$PUBLISHER/audit.json"
node scripts/source-publisher.mjs compatibility "$PUBLISHER/npm" "$PUBLISHER/compatibility.tap"
NPM_CLI="$PUBLISHER/npm/source/bin/npm-cli.js"
export npm_config_userconfig="$PUBLISHER/npmrc"
node "$NPM_CLI" login --auth-type=web --registry=https://registry.npmjs.org
```

The following placeholders must come from that qualified candidate:

```sh
VERSION=0.5.0-beta.2
TARBALL="/absolute/path/ponchia-layout-$VERSION.tgz"
node "$NPM_CLI" whoami --registry=https://registry.npmjs.org
node "$NPM_CLI" view "@ponchia/layout@$VERSION" version --registry=https://registry.npmjs.org
sha256sum "$TARBALL"
```

A missing version is expected; an authorization, network or rate-limit error
is not proof of availability. Verify the expected SHA-256 and package identity,
then perform the separately authorized first release:

```sh
node "$PUBLISHER/npm/publisher-cli.cjs" publish "$TARBALL" --ignore-scripts --access public --tag latest \
  --provenance=false --registry=https://registry.npmjs.org
node "$NPM_CLI" logout --registry=https://registry.npmjs.org
rm -rf "$PUBLISHER"
```

Use normal npm login and 2FA. Complete browser/passkey challenges interactively;
never paste a password or token into an issue, transcript or repository.
`logout` revokes the session token before the throwaway config is deleted. Local
bootstrap cannot establish hosted OIDC provenance. Do not claim it does.

Immediately verify the exact public archive using the checked source tree:

```sh
node scripts/verify-registry-release.mjs --version "$VERSION" --tarball "$TARBALL"
```

Then install `@ponchia/layout@<exact-version>` in a fresh directory with
`--ignore-scripts`, exercise its installed binary/API, and run `npm audit signatures`.
Retain evidence outside the public source repository when it contains private paths.

## Configure the trusted publisher

Once the package exists, use npm package settings or `npm trust` with normal
interactive account authentication to set:

| Setting | Value |
| --- | --- |
| Provider | GitHub Actions |
| Organization/user | `Ponchia` |
| Repository | `bronto-layout` |
| Workflow | `npm-release.yml` |
| Environment | `npm-publish` |
| Allowed actions | Allow npm publish, Allow npm dist-tag |

Do not widen the trust to other repositories, remove environment review or
weaken npm account security. Keep the existing protected GitHub environment.
The first publisher needs an existing package; its identity is separate from
GitHub authentication. npm expires a new trusted publisher 48 hours after
creation unless a publish succeeds through it, so recreate it only when a
qualified beta can be tagged within that window. The Layout entry was recreated
on 6 November 2026 after the 30 October one expired unused.

## Later beta releases

A new `v<version>-beta.<number>` tag on reviewed main starts the full hosted CI
and macOS gates. Preflight builds and checks a single archive before approval.
The protected publish job receives only that archive and checksum. Apart from the
audited publisher files it has no source checkout, dependency install or
repository-script execution.

After npm accepts it, a **separate read-only job** checks the registry identity,
SHA-512 integrity, downloaded bytes, `latest` tag and provenance metadata. It
waits up to 20 minutes for each read, because npm scans a new version first. It
installs the exact version in a clean consumer and verifies signatures with npm.
Only that successful job permits the GitHub prerelease with matching bytes.
The verifier distinguishes advertised provenance from cryptographic verification.

## Dist-tags

The release publishes a beta directly as `latest`, because npm appears to take a
package's README and description only from a publish that sets `latest` itself. npm
does not document this. Riscontro's betas had no README on npm while they were
published under `beta`, and 0.2.0-beta.8, published as `latest`, had one. The
maintainer decided this on 25 December 2026. The price: people can install a version while `verify-registry`
still checks it. Preflight refuses a beta once a stable version exists, and any
version that is not newer than all published ones.

The maintainer decided on 6 November 2026 that the release workflow owns the
dist-tags, so nobody moves them by hand. After registry verification, the
separately approved `sync-dist-tags` job runs `scripts/sync-dist-tags.mjs` with
the same audited publisher, authenticated by the trusted publisher's
**Allow npm dist-tag** permission. It applies one policy:

- While the package has no stable version, `latest` follows the newest beta, so
  `npm install @ponchia/layout` receives it.
- `latest` never moves backwards, and never to a prerelease once a stable
  version exists.
- `beta` follows `latest` while that is a beta. Any other prerelease channel tag
  (`next`, `rc`, `alpha`, `canary`) below `latest` is removed. Other tags are
  never touched.

The job refuses a registry read that does not yet include the released version,
and confirms the resulting tags before it succeeds. It never publishes. Rerun it
alone to reapply the policy; a rerun with nothing to change is a no-op.
`--dry-run` prints the plan without changing anything.

## Recovery

A failed verification does not undo an accepted publication. Do not re-publish,
overwrite the version or change dist-tags to hide a failure. A failed
`sync-dist-tags` job leaves the publication intact; fix its cause and rerun that
job alone. Inspect the registry
and rerun only the read-only verifier/job against the original archive. A failed
GitHub announcement can be recovered separately after the same bytes are verified.
Network diagnostics never authorize a second irreversible write.

Sources: [npm trusted publishers](https://docs.npmjs.com/trusted-publishers/),
[npm 2FA](https://docs.npmjs.com/requiring-2fa-for-package-publishing-and-settings-modification/),
[signature verification](https://docs.npmjs.com/verifying-registry-signatures/).
