# Security Policy

## Supported Versions

This repository has no long-term support branches. It ships three independently
versioned artifacts (`install.sh`, `skill.md`, `rules.md`), each following SemVer in
its own header. Only the **latest released version of each artifact** receives
security fixes. There is no backporting to older MINOR or PATCH releases.

| Artifact    | Supported          |
| ----------- | ------------------- |
| `install.sh` (latest) | :white_check_mark: |
| `skill.md` (latest)   | :white_check_mark: |
| `rules.md` (latest)   | :white_check_mark: |
| Any older tagged version | :x: |

If you are pinning to an older version in your own tooling, upgrade before reporting,
the fix will land in the current release, not in a backport.

## Reporting a Vulnerability

Email **help@catu.dev**. Do not open a public issue for anything that could be
exploited before a fix ships (arbitrary file write, code execution via
`install.sh`, credential exposure, injection through the marker parsing).

What to include: the artifact and version affected, the platform/shell you ran it
on, and the smallest input that reproduces the issue.

This project is maintained by one person. You can expect:
- An acknowledgment within **5 business days**.
- A decision (accepted / declined, with reasoning) within **10 business days** of
  acknowledgment.
- If accepted, a fix released as a PATCH or MINOR version per the SemVer policy
  above, with credit in the changelog entry unless you ask to stay anonymous.
- If declined, an explanation of why it is considered out of scope or not
  exploitable in the intended usage.

There is no bug bounty. Coordinated disclosure is appreciated: please allow a fix
to ship before any public write-up.

## Scope

In scope: `install.sh` (file writes to `~/.claude/`, `~/.codex/`, `~/.cursor/`,
`~/.catu/`, `~/.aider.conf.yml`), the marker-based block extraction and replacement
logic, and the integrity of the block served at `https://catu.dev/skill.md`.

Out of scope: the security of third-party harnesses (Claude Code, Codex, Cursor,
Aider) themselves, and vulnerabilities in the `catu.dev` platform unrelated to this
installer (report those separately to help@catu.dev with the same address, but
they are tracked outside this repository).
