# AGENTS.md

ProDisk reads/writes Apple II ProDOS hard-disk images (`.hdv`). The repo contains two Lazarus/FPC programs that share a purpose but not code.

## Build and verify

There is no CI, lint or formatter config. Compilation and the FPCUnit suite are the verification steps.

```sh
lazbuild ProDisk/src/ProDisk.lpi       # CLI  -> ProDisk/target/ProDisk
lazbuild ProDiskGUI/src/ProDiskGUI.lpi # GUI  -> ProDiskGUI/target/ProDiskGUI
lazbuild tests/ProDiskTests.lpi        # tests -> tests/target/ProDiskTests
tests/target/ProDiskTests
```

- The tests cover only non-GUI units (`ProDos`, `ProDosFS`, `FileSys`, and CLI `uProDos`). Do not add form/LCL tests to that project.
- `lazbuild ProDisk.lpg` fails: Lazarus project groups are not buildable by `lazbuild`. Build each `.lpi` instead.
- Object files go to `<project>/target/$(TargetCPU)-$(TargetOS)`; `**/target` is ignored.
- Requires Lazarus/FPC with LCL (both projects list `LCL`).
- No sample `.hdv` images or fixtures are checked in. CLI smoke test: `ProDisk/target/ProDisk image.hdv`, then `help`, `dir`, `export`.

## Layout

- `ProDisk/` — console CLI, the complete/reference implementation.
  - `src/ProDisk.lpr` -> `lib/uProDisk.pas` (command interpreter) -> `lib/uProDos.pas` (flat procedural ProDOS image API).
- `ProDiskGUI/` — LCL GUI, still a skeleton. `gui/fmain.pas` only creates a `TProDosVolume`; many `TProDos*` methods in `lib/ProDosFS.pas` raise `N/A`.
  - `lib/FileSys.pas` = generic filesystem classes; `ProDos.pas` = on-disk structs/name helpers; `ProDosFS.pas` = volume/dir/file implementation; `ProDosUt.pas` = printing helpers.
- The two trees have **independent** ProDOS implementations with different names and APIs (`uProDos`/`uProDisk` vs `FileSys`/`ProDos`/`ProDosFS`). Changing one does not affect the other; port logic deliberately.
- `ProDisk.lpg` is only the Lazarus project group linking both `.lpi` files.

## Conventions and gotchas

- Compiler modes are mixed: CLI units and GUI library units use `{$MODE Delphi}`; the GUI `.lpr` and `gui/fmain.pas` use `{$mode objfpc}{$H+}`. Preserve each file's existing mode.
- The CLI project adds `-dBorland -dVer150 -dDelphi7 -dCompiler6_Up -dPUREPASCAL`. Keep conditional code compatible with these defines.
- Pascal sources and `.lfm` files use CRLF line endings. Preserve them.
- Add new units to the relevant `.lpi` `<Units>` list and search path (`lib` for CLI; `gui;lib;ext` for GUI).
- GUI forms are paired `.pas` + `.lfm`; keep component declarations and the LFM resource in sync. Unit `FMain` lives in `gui/fmain.pas`.
- `.lps` session files and `**/backup/` are gitignored. Do not edit or commit them; `ProDisk/src/backup/` contains stale project copies.
- Path handling is Windows/Delphi-inherited: ProDOS names are uppercase, max 15 chars; opening appends `.hdv` when the literal name is missing; export joins paths with `\` and directory import appends `\*.*`. On Linux, `export`, `exportdir`, and directory import are unreliable — use single-file `import` for smoke tests.
- ProDOS image basics: 512-byte blocks, root/volume block 2, file kinds 1/2/3 (seedling/sapling/tree), and a volume bitmap that must be written back on close.

## Documentation
If you need information about ProDos file system you can use this site: https://prodos8.com/docs/techref/file-organization/

