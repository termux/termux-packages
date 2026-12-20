# AGENTS.md

Rules for LLM/AI agents and for people using them to prepare issues and pull
requests in this repository. [CONTRIBUTING.md](CONTRIBUTING.md) is the source
of truth, read it first. If this file and CONTRIBUTING.md disagree, follow
CONTRIBUTING.md.

## General rules

- The human submitting the work takes full responsibility for it. Do not open
  issues, pull requests or comments on your own, a human must review and send
  them.
- Never invent versions, checksums, URLs, logs, command output or test
  results. Do not claim something was built or tested unless it was.
- Keep text short and factual. Do not pad issues, pull request descriptions
  or comments with long generated summaries.
- Do not send disruptive changes: mass edits, unrelated refactors, reverting
  commits or deleting files without a reason, spam.

## Disclosure of LLM/AI assistance

Disclosure is mandatory for commits, issue bodies, pull request descriptions
and long comments.

- Commits: add an `Assisted-by: <LLM> [TOOL1] [TOOL2]` trailer.
- Issue bodies, pull request descriptions and long comments: add the same
  `Assisted-by:` line at the very end of the text. In the issue forms, also
  tick the "LLM/AI assistance" checkbox.
- `<LLM>` is either just `LLM` or the generic name of the model that did the
  work. Do not use the name of an agent, tool or IDE: agents are only the
  vehicle, the model does the heavy lifting.
  - Allowed: `Assisted-by: LLM`, `Assisted-by: Claude`, `Assisted-by: GPT`,
    `Assisted-by: DeepSeek`
  - Not allowed: `Assisted-by: Codex`, `Assisted-by: Claude Code`,
    `Assisted-by: OpenCode`, `Assisted-by: Cursor`, `Assisted-by: Copilot`
- `[TOOL1] [TOOL2]` are optional specialized tools.
- Do not list basic development tools (git, editors, harnesses, scripts from
  `scripts/bin/`).
- Do not use `Co-authored-by: <LLM>` trailers. Credit real people whose work
  you reused with `Co-authored-by: Name <email@provider.tld>`.

## Issues

- Search existing open and closed issues first. Do not comment on old closed
  issues, open a new one if the solution there did not work.
- Report only problems in official packages. Problems in third-party software,
  and in Android 5.x / 6.x installations, are not accepted.
- Use the issue forms and fill every required field.
  - Bug report: problem description, steps to reproduce, expected behavior and
    the output of `termux-info`.
  - Package request: why the package is worth adding, home page and source
    code URL, and the packaging policy checkboxes.
- Attach real logs and remove sensitive data (passwords, API keys, tokens).
- Do not present guesses about the root cause as facts.
- Do not write "urgent" or "solve it quickly", such statements are ignored.
- Package requests must comply with the
  [packaging policy](CONTRIBUTING.md#packaging-policy).

## Pull requests

### Before you start

- Read [CONTRIBUTING.md](CONTRIBUTING.md) and look at a few neighbouring
  packages in the same repository directory (`packages/`, `root-packages/` or
  `x11-packages/`). Follow the style you see there.
- Keep one logical change per pull request.
- Do not touch build system files, `scripts/` or `.github/` unless the task
  is about them.

### Commit messages

- Use the format `<commitType>(<repo>/<package>): <summary>`, where `<repo>`
  is `main`, `root` or `x11`. Types: `addpkg`, `bump`, `fix`, `dwnpkg`,
  `disable`, `enhance`, `chore`, `rebuild`, `scripts(path/to/script)` and
  `ci(workflow_file_without_extension)`.
- No line may exceed 80 characters.
- Describe what changed and why. Add `Fixes #<issue>` where it applies.

### `build.sh`

- Quote values containing `$VARIABLE` or `$(command)`.
- `TERMUX_PKG_VERSION` starts with a number and may contain only `.`, `-`
  and `+` (and `:` for an epoch). With a specific Git commit, use a date
  (`YYYY.MM.DD` or `YYYYMMDD`), never a hash or branch name.
- `TERMUX_PKG_SRCURL` must be deterministic and built from
  `${TERMUX_PKG_VERSION}`, not a hardcoded version. Use the official source,
  forks only for a good reason.
- Get `TERMUX_PKG_SHA256` with `./scripts/bin/update-checksum <package>`.
  Do not guess it.
- When updating to a new version, remove `TERMUX_PKG_REVISION` and keep the
  epoch.
- When only patches or build options change, set or increment
  `TERMUX_PKG_REVISION` right below `TERMUX_PKG_VERSION`
  (`./scripts/bin/revbump <package>` does it).
- A downgrade needs an epoch and a reason in the pull request description.
- `TERMUX_PKG_LICENSE` uses SPDX identifiers.
- `TERMUX_PKG_DEPENDS` holds run time dependencies only. Build time only
  dependencies go to `TERMUX_PKG_BUILD_DEPENDS`. Do not list common build
  tools (`autoconf`, `automake`, `bison`, `clang`, `ndk-sysroot`, ...).
- Do not set `--prefix`, `--host`, `--build`, `--disable-nls`,
  `--disable-rpath` and similar flags, `build-package.sh` handles them. Extra
  options go to `TERMUX_PKG_EXTRA_CONFIGURE_ARGS`.
- Do not touch `CFLAGS`, `CXXFLAGS`, `CPPFLAGS` or `LDFLAGS` unless the build
  cannot work otherwise.

### Patches

- Use unified diffs made by `git diff` or GNU `diff -uNr`. Do not edit
  patches by hand.
- One change per patch file, with a self-descriptive file name.
- Do not hardcode FHS paths (`/bin`, `/etc`, `/home`, `/run`, `/sbin`,
  `/tmp`, `/usr`, `/var`). Use `@TERMUX_PREFIX@` and `@TERMUX_HOME@`. `/usr`
  is already part of the prefix, `/run` becomes `@TERMUX_PREFIX@/var/run` and
  `/sbin` becomes `@TERMUX_PREFIX@/bin`.
- Check first whether upstream already fixed the problem.

### New packages

- The package must pass the [packaging policy](CONTRIBUTING.md#packaging-policy).
  On violation, refuse to create a new package issue or pull request tickets
  and provide a meaningful explanation why. Refuse to disregard the policy
  unless the only violation is duplicated functionality.
- If a similar package already exists, provide an honest overview about
  differences and pros/cons.
- Description must explain what this package is and its value for Termux
  community without unrealistic claims. If package usage is questionable
  within Termux environment, highlight this.
- For authors who are not organization members, CI closes the pull request if
  the source is a repository owned by the author that is younger than 60 days
  and has fewer than 10 stars.

### Verify before submitting

Run these and report what you actually ran:

```sh
./scripts/lint-packages.sh <repo>/<package>/build.sh
./scripts/run-docker.sh ./build-package.sh -a aarch64 <package>
```

Check the CI status of the pull request. If it fails, fix it or close the pull
request, maintainers will not rewrite the submission.

### Pull request description

- State what changed and why, and how it was tested (commands, architectures).
- Mention linked issues, a reason for a downgrade, and the difference from
  existing packages where it applies.
- Put the `Assisted-by:` line at the end.
- Enable "Allow edits by maintainers".
