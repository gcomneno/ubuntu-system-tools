# Localization contract

This is the initial documentation and acceptance slice for [issue #48](https://github.com/gcomneno/ubuntu-system-tools/issues/48). It does not change any command, install a provider, or introduce a language option.

## Source and derived material

English (`en`) is canonical. Italian documentation is a derived presentation; if a pair disagrees, fix the English source first and then bring the Italian version into agreement. Keep all existing pairs:

- `README.md` and `README.it.md`
- `docs/kernel-health.md` and `docs/kernel-health.it.md`
- `docs/linux-release-package.md` and `docs/linux-release-package.it.md`
- `docs/pdf2epub.md` and `docs/pdf2epub.it.md`
- `docs/security-clamav-scan.md` and `docs/security-clamav-scan.it.md`
- `docs/storage.md` and `docs/storage.it.md`
- `docs/weekly-health.md` and `docs/weekly-health.it.md`

| Material | Rule |
| --- | --- |
| Static human-facing help and labels | Use reviewed, deterministic catalogs. Missing or unsupported presentation language falls back to English; disclose fallback in a human-facing channel only. |
| Free-form explanatory material | Use the [GiadaWare AI Translation Contract](https://github.com/gcomneno/giadaware-ai/blob/daa07b14bfd38ec049619881ea53546f44b2f27c/docs/TRANSLATION-CONTRACT.md) only if a dynamic use case and a qualified backend exist. Keep the source unchanged and visibly show the English source on failure. |
| Authoritative CLI and system data | Do not translate options, fields, structured outputs (including error values), identifiers, source logs, file names, or values consumed by scripts. Presentation never changes validation, exits, writes, or privileges. |

## CLI pilot contract

Do not reuse `audio-transcribe --language CODE`: it selects the audio transcription language (`auto` delegates detection), not the language of help or output labels. This option, default and meaning stay unchanged in every locale.

Qualify any future CLI selector first on a bounded `who-uses` help-only slice. Installation, scan semantics and output are out of scope. Use fixture directories and a fake or isolated scan source, never personal directories. Compare default/English/Italian/fallback settings:

- Help exits successfully and renders known catalog text; missing Italian entries visibly fall back to English in help.
- Run a fixed corpus with one dependency hit, no hit and an invalid pattern or scan failure. Compare `scan --json` stdout byte for byte, including error payloads; compare stderr and exit statuses (1, 0 and 2 respectively).
- Confirm identical default behavior for existing invocations and require no network or AI provider.

There is no new presentation selector or localized GUI in this slice. A future GUI should use the same presentation-only semantics.
