# ubuntu-system-tools

**English** | [Italiano](README.it.md)

English is the canonical source. See the [localization contract](docs/localization.md).

A small collection of **paranoid, safety-first system utilities**
for Ubuntu and Linux.

The project focuses on **inspection, diagnostics and developer-oriented
maintenance**, following a conservative philosophy:

-   **Read-only by default**
-   **Explicit opt-in for state-changing operations**
-   **Minimal dependencies**
-   **Predictable CLI behaviour**

The goal is to provide tools that solve everyday Linux problems without
becoming a full system management framework.

------------------------------------------------------------------------

## Philosophy

This repository intentionally favors **small, composable utilities**
over large automation suites.

Core principles:

-   Safety first
-   Read-only whenever possible
-   Explicit confirmation before destructive actions
-   Deterministic behaviour
-   No hidden privilege escalation
-   User-controlled scope

If a command changes system state, it should do so only after an
explicit user request.

------------------------------------------------------------------------

## Install

Clone the repository:

```bash
git clone https://github.com/gcomneno/ubuntu-system-tools
cd ubuntu-system-tools
```

The recommended development installation creates symbolic links in
`~/.local/bin`, keeping the repository as the canonical source:

```bash
make install PREFIX=$HOME/.local
```

Moving or deleting the cloned repository will break those links.

For autonomous executable copies instead:

```bash
make install-copy PREFIX=$HOME/.local
```

System-wide installation always uses copies rather than links into a
user checkout:

```bash
make install-system
```

Uninstall a user-local installation:

```bash
make uninstall PREFIX=$HOME/.local
```

The installer refuses to replace or remove unrelated files. `FORCE=1`
is available only for an explicitly verified copy installation or
uninstallation.

------------------------------------------------------------------------

## Quick Examples

Inspect recent security-related events:

``` bash
security-health --since "24 hours ago"
```

Run the local ClamAV scan against the usual personal directories:

``` bash
security-clamav-scan --yes
```

Run the weekly read-only health orchestration:

``` bash
weekly-health
```

Transcribe a local audio message:

``` bash
audio-transcribe --doctor
audio-transcribe --language it --allow-download message.ogg
```

By default, model downloads are disabled. Once the selected model is available
locally, subsequent transcriptions do not require `--allow-download`.

Find where a dependency or identifier is used:

``` bash
who-uses scan requests
```

Preview regenerable developer artifacts:

``` bash
hdd_cleanup
```

Audit removable development artifacts without deleting anything:

``` bash
garbage-collector ~/Progetti --max-depth 4
```

Inspect storage health, project elephants and optional growth against a checkpoint:

``` bash
storage-check
storage-check --save-checkpoint "$HOME/.cache/ubuntu-system-tools/storage.env"
storage-check --checkpoint "$HOME/.cache/ubuntu-system-tools/storage.env"
storage-check --docker --ddev
storage-cleanup image IMAGE_REF_OR_ID
storage-cleanup volume VOLUME_NAME
storage-cleanup-proposal
```

Diagnose a CUPS printer queue:

``` bash
printer-doctor doctor
```

List configured CUPS printers:

``` bash
printer-doctor list
```

Recover a disabled CUPS queue:

``` bash
printer-doctor repair
```

Preview a controlled package removal without changing the system:

``` bash
safe-uninstall purge anydesk
```

------------------------------------------------------------------------

## Configuration

Create a local configuration:

``` bash
make init-config
nano ~/.config/ubuntu-system-tools/config.env
```

Load it:

``` bash
set -a
source ~/.config/ubuntu-system-tools/config.env
set +a
```

------------------------------------------------------------------------

## Included tools

### `safe-uninstall`

Inspect and remove Ubuntu/Debian APT/dpkg packages with a complete, read-only
plan before any mutation. Version 1 does not manage Snap, Flatpak, AppImage,
Docker, language package managers, or manually installed software.

-   `inspect` and `purge` are read-only unless `--apply` is explicitly supplied
-   applied purges require root; the tool never invokes `sudo` internally
-   generic discoveries are candidate-only and are never deleted or terminated
-   exact residual cleanup and process/service handling require a trusted profile
-   AnyDesk is the single trusted application profile in version 1
-   `apt autoremove` is never run automatically

Inspect AnyDesk and preview its full removal plan:

``` bash
safe-uninstall inspect anydesk
safe-uninstall purge anydesk
```

Apply that reviewed plan, using `SUDO_USER` as the target configuration owner:

``` bash
sudo safe-uninstall purge anydesk --apply
```

Root can select another configuration owner explicitly with
`--target-user USER`.

### `hdd_cleanup`

Safely identifies regenerable developer artifacts such as
`node_modules/`, `.venv/`, `target/` and common caches.

-   Dry-run by default
-   `--apply` required for deletion
-   Intended for developer workspaces

### `garbage-collector`

Read-only scanner for removable development artifacts such as `.venv/`,
`node_modules/`, `target/`, Python caches and build output.

-   Audit-only
-   No deletion mode
-   Reports size per artifact
-   Prints total potentially reclaimable space

### `storage-check`

See the complete bilingual workflow guide: [Storage workflow](docs/storage.md).

The storage orchestrator remains read-only by default. Optional `--docker` and
`--ddev` flags delegate to the dedicated `storage-docker-audit` and
`storage-ddev-audit` tools. Those audits classify evidence conservatively as
`ACTIVE`, `INACTIVE_PROTECTED`, `STALE_CANDIDATE`, or `UNKNOWN`; the
Docker-only and DDEV-only layers never promote an artifact to
`STALE_CONFIRMED`.

`storage-docker-audit` inspects Docker storage, container/image/volume
references, and BuildKit cache without running prune/remove operations.
`storage-ddev-audit` correlates the DDEV registry, project roots, Git worktree
evidence, and generated approot metadata. A stale generated path is reported
as `DDEV_METADATA_STATE=STALE_PATH`; it is not deletion authority.

### `storage-cleanup`

`storage-cleanup` is a separate safe-by-default controlled-action tool. It does
not consume `STALE_CANDIDATE` as deletion authority and is intentionally not a
mutation mode of `storage-check`.

It accepts exactly one Docker image or volume target. The default invocation is
a read-only preview. Mutation requires the same exact target plus `--apply`.

Before an applied removal it resolves the target, rejects both running and
stopped container references, and repeats the reference check immediately
before invoking Docker. After a successful Docker removal it verifies that the
exact target is absent.

Supported operations:

    storage-cleanup image IMAGE_REF_OR_ID
    storage-cleanup image IMAGE_REF_OR_ID --apply

    storage-cleanup volume VOLUME_NAME
    storage-cleanup volume VOLUME_NAME --apply

The tool does not run prune commands, remove containers, clear BuildKit cache,
perform DDEV deletion, invoke `sudo`, or infer mutation authority from an audit
classification.

### `storage-cleanup-proposal`

`storage-cleanup-proposal` is a read-only bridge between Docker audit evidence
and explicit human review. It consumes only Docker `STALE_CANDIDATE` image and
volume records and produces a deterministic proposal manifest.

The proposal layer does not grant deletion authority:

    STALE_CANDIDATE != STALE_CONFIRMED
    PROPOSAL != AUTHORITY

For image candidates, the proposal uses the immutable Docker image ID rather
than a mutable tag. Volume candidates use the exact volume name.

Each proposal includes only a preview command such as:

    storage-cleanup image IMAGE_ID
    storage-cleanup volume VOLUME_NAME

The proposal tool never emits `--apply`, never performs Docker or DDEV mutation,
never proposes BuildKit cache, and fails closed unless its Docker audit source
explicitly reports both `STALE_CONFIRMED_COUNT=0` and
`AUTOMATIC_DELETION=NO`.

Its manifest always reports:

    REVIEW_REQUIRED=YES
    AUTHORITY=NO
    AUTOMATIC_DELETION=NO

The tool runs as the current user, never invokes `sudo`, and requires the
`storage-docker-audit` helper plus standard `sort`, `awk`, and `grep` commands.
The delegated audit requires the user's normal Docker access.

Local Docker references and volume names may appear in diagnostic output, so
proposal output should be reviewed before publication.


Read-only storage health and growth attribution for the local Ubuntu host.

-   reports root filesystem usage and available space
-   measures `$HOME`, `/var` and the configured project root when fully readable
-   reports large project directories using configurable size/depth thresholds
-   compares the current snapshot with an explicit checkpoint
-   `--save-checkpoint` writes only the explicitly selected checkpoint file
-   incomplete directory measurements are reported as `UNAVAILABLE`
-   never deletes storage or performs automatic cleanup

The default project root is `$PROJECTS_DIR` when set, otherwise `$HOME/Progetti`.
Optional environment overrides are:

```text
STORAGE_ROOT_WARN_PERCENT
STORAGE_PROJECT_ELEPHANT_MIN_BYTES
STORAGE_PROJECT_ELEPHANT_MAX_DEPTH
```

Exit status `1` means the inspection completed but root usage reached the
configured warning threshold. Exit status `2` means invalid input, malformed
checkpoint or operational failure.

### `who-uses`

Find where a package, dependency, binary or identifier is referenced.

For Italian terminal help, run `WHO_USES_HELP_LANGUAGE=it who-uses --help`.
The setting affects explicit terminal help only, not scans, JSON, or exit codes.

Features:

-   project scanning
-   dependency inspection
-   optional system inspection
-   JSON output
-   read-only operation

### `security-health`

Inspect recent security-related events from the local system journal.

Features:

-   sudo activity
-   login/logout events
-   kernel warnings
-   optional output redaction

### `security-clamav-scan`

Safety-first ClamAV scanning for local, user-owned directories or an explicit
full-system scan.

Features:

-   read-only recursive scanning only
-   default targets: `Downloads`, `Desktop` or `Scrivania`, and `Documents`
-   explicit `--full` mode for `/`, with a prominent long-scan warning
-   per-user nonblocking lock to refuse concurrent scans cleanly
-   user-controlled log location under XDG state by default
-   no quarantine, deletion, freshclam, or automatic package management

### `weekly-health`

Portable weekly orchestration for `security-health`, `kernel-health`, and
`security-clamav-scan --yes`.

Features:

-   strict helper resolution with fail-closed ambiguity handling
-   preserves component exit codes in the summary
-   reports aggregate status `0`, `1`, `2`, `130`, or `143`
-   does not duplicate the owned logic of the component tools

### `printer-doctor`

Vendor-agnostic diagnostics and recovery for CUPS printer queues.

Features:

-   inspect CUPS scheduler
-   list configured printers
-   inspect configured printers
-   inspect queues
-   detect disabled queues
-   list pending jobs
-   recover queues explicitly
-   optional cancellation of stuck jobs after confirmation

Non-goals:

-   cartridge cleaning
-   nozzle checks
-   vendor-specific maintenance
-   proprietary driver management

------------------------------------------------------------------------

### `audio-transcribe`

Locally transcribe audio and voice messages through `faster-whisper`.

-   Audio processing is local
-   Model downloads are disabled by default
-   `--allow-download` is required to retrieve a missing model
-   Dependencies are never installed automatically
-   Output is written to standard output unless `--output FILE` is supplied
-   `--doctor` reports the selected Python runtime and dependency availability

Check the runtime:

``` bash
audio-transcribe --doctor
```

Transcribe an Italian voice message using an already cached model:

``` bash
audio-transcribe --language it message.ogg
```

Explicitly permit the first model download:

``` bash
audio-transcribe --model small --language it --allow-download message.ogg
```

Write the transcription to a file:

``` bash
audio-transcribe --language it --output message.txt message.ogg
```

A dedicated environment can be prepared manually under
`~/.local/share/ubuntu-system-tools/audio-transcribe/.venv`. See
`audio-transcribe --help-md` for the exact commands.

The transcription may contain sensitive personal information. Review it before
sharing or publishing it.

------------------------------------------------------------------------

### `bulk-epub-to-azw3`

Bulk-convert ebook files for Kindle and other targets using Calibre's `ebook-convert`.

**Calibre is required for real conversion.** This tool is a safety-first wrapper around Calibre; it does not ship or install Calibre. Install it on the host before running a real conversion (not needed for `--dry-run` or `--preflight`):

```bash
sudo apt update
sudo apt install -y calibre
ebook-convert --version
```

By default, the source format is EPUB, the target format is AZW3, the source directory is the current working directory, and the output directory is `./azw3`.

The same converter is also available as `bulk-ebook-convert`, which accepts explicit `--from` and `--to` format options.

Dry-run from a directory containing EPUB files:

```bash
bin/bulk-epub-to-azw3 --dry-run
bin/bulk-ebook-convert --from epub --to azw3 --dry-run
```

Run the real conversion:

```bash
bin/bulk-epub-to-azw3
bin/bulk-ebook-convert --from mobi --to epub --src ./mobi
```

Use explicit source and output directories:

```bash
bin/bulk-epub-to-azw3 --src ./epub --out ./kindle --dry-run
bin/bulk-epub-to-azw3 --src ./epub --out ./kindle
bin/bulk-ebook-convert --from docx --to epub --src ./manuscripts --out ./epub
```

When `--out` is omitted, the output directory defaults to `./<to>` (for example `./epub` or `./azw3`).

Supported input formats: `epub`, `mobi`, `azw`, `azw3`, `pdf`, `djvu`, `docx`, `doc`, `txt`, `html`, `htm`, `cbz`, `cbr`.

Supported output formats: `azw3`, `epub`, `mobi`, `pdf`, `txt`, `docx`, `kepub`.

Curated conversion targets:

```bash
bin/bulk-ebook-convert --target kindle --src ./epub
bin/bulk-ebook-convert --target kobo --src ./epub
bin/bulk-ebook-convert --target archive --src ./mixed --out ./archive
bin/bulk-ebook-convert --target text --src ./epub
```

Target mapping: `kindle` → `azw3`, `kobo` → `kepub`, `archive` → `epub`, `text` → `txt`. `--target` cannot be combined with `--to`.

Export one library to multiple formats in a single run:

```bash
bin/bulk-ebook-convert --from epub --to azw3,epub,txt --src ./epub
bin/bulk-ebook-convert --from epub --to azw3,epub --src ./epub --out ./export
```

With multiple `--to` formats, each target gets its own output tree (`./azw3`, `./epub`, ... or `OUT/azw3`, `OUT/epub`, ...).

Unsupported formats are rejected before scanning. `pdf` and `djvu` sources emit quality warnings before conversion.

The tool validates EPUB files before conversion, preserves subdirectories, skips existing output files by default, and supports `--force` to overwrite existing output files.

Preflight EPUB metadata without converting:

```bash
bin/bulk-epub-to-azw3 --preflight
```

The preflight report includes the OPF package path, title, creator, language, identifier, cover detection, spine item count, and basic warnings for missing metadata.

Write a JSONL conversion manifest with checksums and tool versions:

```bash
bin/bulk-epub-to-azw3 --src ./epub --out ./kindle --manifest
bin/bulk-epub-to-azw3 --src ./epub --out ./kindle --dry-run --manifest ./reports/plan.jsonl
```

Each manifest line records the source and output paths, status (`converted`, `skipped`, `invalid`, `failed`, or `planned` during dry-run), file sizes, SHA-256 checksums, timestamp, `ebook-convert` version, and skip or failure reasons when applicable.

Quarantine invalid or failed EPUB files for review without moving the originals:

```bash
bin/bulk-epub-to-azw3 --src ./epub --out ./kindle --quarantine ./review
bin/bulk-epub-to-azw3 --src ./epub --out ./kindle --quarantine ./review --quarantine-copy
```

Each quarantined item is recorded under `review/invalid/...` or `review/failed/...` with a reason file, source path, optional symlink to the original EPUB, and conversion logs for failures.

Export Calibre debug-pipeline artifacts for failed conversions:

```bash
bin/bulk-epub-to-azw3 --src ./epub --out ./kindle --debug-failed ./debug
```

On failure, the tool reruns `ebook-convert` with `--debug-pipeline` and writes per-book debug output under `./debug/...`.

Control Kindle cover handling during conversion:

```bash
bin/bulk-epub-to-azw3 --src ./epub --out ./kindle --cover-policy prefer-metadata --dry-run
bin/bulk-epub-to-azw3 --src ./epub --out ./kindle --cover-policy remove-first-image
```

Policies: `keep` (default), `prefer-metadata` (`--prefer-metadata-cover`), `remove-first-image` (`--remove-first-image`).

Choose a Kindle conversion profile for device-specific Calibre tuning:

```bash
bin/bulk-epub-to-azw3 --src ./epub --out ./kindle --profile kindle-paperwhite --dry-run
bin/bulk-epub-to-azw3 --src ./epub --out ./kindle --profile kindle-scribe
```

Profiles: `generic` (default, no extra flags), `kindle` (`--output-profile kindle`), `kindle-paperwhite` (`kindle_pw3`), `kindle-scribe` (`kindle_scribe`), `kindle-legacy` (`kindle` + `--mobi-file-type both`). `--profile` controls Calibre output tuning; `--target kindle` selects the azw3 export format.

Enable conservative typography cleanup for messy EPUB HTML:

```bash
bin/bulk-epub-to-azw3 --src ./epub --out ./kindle --cleanup conservative --dry-run
```

Modes: `off` (default), `conservative` (`--enable-heuristics`). Opt-in only because heuristics can alter book structure.

Inject custom CSS for repeatable Kindle typography tweaks:

```bash
bin/bulk-epub-to-azw3 --src ./epub --out ./kindle --extra-css ./kindle.css --dry-run
```

The CSS file must exist before conversion starts. Paths with spaces are quoted in dry-run output.

Combine advanced options as needed (`--profile`, `--cover-policy`, `--cleanup`, `--extra-css`, `--manifest`, `--quarantine`, `--debug-failed`). Dry-run shows the resolved Calibre flags for each file.

**Dependencies for `bulk-epub-to-azw3` / `bulk-ebook-convert`:**

| Dependency | When required | Install / verify |
| --- | --- | --- |
| **Calibre (`ebook-convert`)** | Real conversion only | `sudo apt install -y calibre` then `ebook-convert --version` |
| `unzip`, `grep` | EPUB preflight and EPUB validation | `sudo apt install -y unzip` |
| `python3`, `sha256sum`, `date` | `--manifest` | Usually preinstalled on Ubuntu |

Calibre is **not** required for `--dry-run` (planning output) or `--preflight` (metadata audit). The repository intentionally does not install system packages for you; see [What this repository does NOT do](#what-this-repository-does-not-do).

```bash
sudo apt update
sudo apt install -y calibre unzip
ebook-convert --version
```


### `pdf2epub`

Convert a text-based PDF into EPUB using the safer two-step pipeline already formalized in `docs/pdf2epub.md`.

- extracts text with `pdftotext -layout`
- cleans the flow and promotes obvious headings
- delegates the final EPUB and table-of-contents generation to Calibre's `ebook-convert`

```bash
pdf2epub "Document.pdf"
pdf2epub "Document.pdf" "Document-smart.epub"
```

See the English guide in `docs/pdf2epub.md` and the Italian guide in `docs/pdf2epub.it.md`.


## Requirements

-   Bash
-   ripgrep (`rg`)
-   python3
-   **Calibre (`ebook-convert`)** — required for real ebook conversion with `bulk-epub-to-azw3` / `bulk-ebook-convert` (not bundled; install separately)
-   `unzip` — required for EPUB preflight/validation in the ebook converter
-   `faster-whisper` — required only for `audio-transcribe`; install it manually in a dedicated Python virtual environment
-   systemd (optional)
-   CUPS (only for `printer-doctor`)

------------------------------------------------------------------------

## Design goals

Every utility should be:

-   small
-   understandable
-   scriptable
-   deterministic
-   safe by default

Whenever practical, tools expose self-contained documentation via
`--help-md`.

------------------------------------------------------------------------

## What this repository does NOT do

-   No automatic installs
-   No destructive actions by default
-   No broad or unattended service orchestration
-   No hidden privilege escalation
-   No unsafe system modifications

If you are looking for an automation framework, this is intentionally
not it.

------------------------------------------------------------------------

## Status

Stable, intentionally small, and evolving slowly.

Contributions are welcome if they preserve the project's safety,
simplicity and determinism.

------------------------------------------------------------------------

## JSON output (who-uses)

`who-uses scan <term> --json` emits deterministic JSON with:

-   no absolute paths
-   no matched text
-   projects-only scanning
-   stable ordering

Exit codes:

-   `0` = no hits
-   `1` = hits found
-   `2` = operational error

------------------------------------------------------------------------

## Security note

These tools perform only local operations.

Some commands may display sensitive local information (usernames,
hostnames, IP addresses, service names). Review output before sharing it
publicly.

------------------------------------------------------------------------

## Policy

See `POLICY.md`.
