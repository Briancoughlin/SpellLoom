# Security Policy

## Supported versions
| Version | Supported |
|---|---|
| 0.3.x | Current |

## Reporting a vulnerability
Please do not open a public issue. Use **Security > Report a vulnerability** on
this repository, with the steps to reproduce and the possible impact.

## How changes get in
- Only the owner can write to this repository. Anyone else can only propose a
  pull request, which does nothing until the owner merges it.
- `main` takes changes only through a pull request whose checks pass. It cannot
  be force-pushed or deleted.
- Every pull request runs the linter, the tests and `tools/check_safety.py`,
  which rejects code that runs text as code, sends chat or mail, moves money or
  items, changes guild or group membership, or adds other file types to the addon.
- Edits to the checks themselves are flagged.

The scan catches obvious problems, not every one. Read a change before merging it.

## Design
- The addon makes no network or chat calls. Settings stay in your WoW folder.
- It changes or deletes only macros it made and you have not since edited.
