# Contributing
Thanks for your interest in contributing!

## Development setup
Requirements (typical Ubuntu):
- bash
- `shellcheck`
- `pre-commit`
- `ripgrep` (`rg`)
- `python3` (used by `who-uses --json`)

Optional for manual real-world testing of the ebook converter:
- **Calibre** (`ebook-convert`) — required on the host for real conversions; CI selftests use a fake `ebook-convert` and do not need Calibre installed

```bash
sudo apt install -y calibre   # only if you want to run real ebook conversions locally
ebook-convert --version
```

Run checks locally:

```bash
shellcheck -x bin/who-uses
pre-commit run -a
```

## Project principles
Safety-first tools: default behavior must be non-destructive.
If a tool supports destructive actions, they must be:
- explicitly opt-in (e.g. `--apply`)
- dry-run by default
- clearly documented (README + `--help` / `--help-md`)
- scoped to safe targets (regenerable artifacts only)

No leaks: output must never print personal absolute paths or secrets.

Deterministic output when possible (especially for --json).

Prefer small patches over refactors.

## Pull requests
- Keep changes focused (one feature or fix at a time).
- Update the README or other relevant documentation when behavior changes.
- Before opening a PR, run the local checks above and `make check`.

The [CI workflow](.github/workflows/ci.yml) runs on every pull request, including
documentation-only changes. Before merging into `main`, wait for all four jobs
to pass: `pre-commit`, `ShellCheck`, `make check (ubuntu 22.04)`, and
`make check (ubuntu 24.04)`.

### CI tool versions

The CI workflow runs with a read-only repository token and does not persist
checkout credentials. External Actions are pinned to full upstream commits;
their adjacent comments identify the corresponding releases.

Pre-commit's direct version is fixed in
[`.github/requirements/pre-commit.txt`](.github/requirements/pre-commit.txt)
and printed by CI. Review updates to that requirement in a PR that passes
all four checks. This pins the direct tool, not its transitive dependencies
or the GitHub-hosted runner image. CI also reports GNU grep's version and
checks that the `no-leaks` hook fails closed on missing tools or scan errors.
The hook reports matched file names without printing the matching content.

ShellCheck stays on the lint runner's Ubuntu APT channel so it follows the
distribution's package updates. That version is intentionally not pinned;
CI logs the installed Debian package version and the tool version, so a
lint change can be traced to the runner package. The separate `make check`
jobs still exercise Ubuntu 22.04 and 24.04.

## Reporting issues
Use GitHub Issues for bugs and feature requests.

For security issues, see SECURITY.md.
