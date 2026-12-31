# Security

## How changes get in
Only the owner can write to this repository. Anyone else can only propose a
change as a pull request, which does nothing until the owner merges it.

Every pull request runs the tests and `tools/check_safety.py`, which rejects
code that runs text as code, sends chat or mail, moves money or items, changes
guild or group membership, or adds other file types to the addon.

The scan catches obvious problems, not every one. Read a change before merging
it, and be wary of one that edits the scan or the workflow itself.

## Reporting a problem
Use **Security > Report a vulnerability** on this repository.
