# Testing

## Automated
| Command | Covers |
|---|---|
| `py -3.11 tests/run.py` | Macro text, DoT timing, spell list, saving, one-button stepping, icons, minimap maths, window actions |
| `py -3.11 tests/test_safety.py` | The safety scan passes the addon and catches risky code |
| `py -3.11 tools/check_safety.py` | Scans the addon |

The game API is faked (`tests/stubs.lua`), so these cannot show how the window
looks or how the real game behaves.

## In game, before a release
- [ ] No Lua errors at login
- [ ] Minimap button and `/smith` open the window; nothing overlaps on either tab
- [ ] Save, pick up and cast one macro of each type
- [ ] One-button advances in and out of combat, and its icon follows
- [ ] A hand-made macro with a clashing name is left alone
- [ ] One-button still works after `/reload`
- [ ] A saved DoT set adds its casts to a macro
