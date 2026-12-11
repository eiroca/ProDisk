# ProDisk

ProDisk reads and writes Apple II ProDOS hard-disk images (`*.hdv`), such as the
images used by the ApplePC emulator. It can inspect ProDOS directories, import
DOS/Windows files, and export ProDOS files.

The repository contains two Lazarus / Free Pascal projects:

| Project | Description |
| --- | --- |
| `ProDisk` | Console command-line tool; the complete implementation. |
| `ProDiskGUI` | LCL graphical application; volume browser with import/export and settings. |

## Requirements

- Lazarus / Free Pascal with LCL support
- Linux, Windows, or another platform supported by Lazarus

The original ProDisk 1.0 documentation is available in
[`ProDisk/README.TXT`](ProDisk/README.TXT) (English) and
[`ProDisk/LEGGIMI.TXT`](ProDisk/LEGGIMI.TXT) (Italian). It describes the
original Windows/Delphi build and older command set; use the commands below for
the current Lazarus version.

## Build

Build each project with `lazbuild`:

```sh
lazbuild ProDisk/src/ProDisk.lpi        # CLI -> ProDisk/target/ProDisk
lazbuild ProDiskGUI/src/ProDiskGUI.lpi  # GUI -> ProDiskGUI/target/ProDiskGUI
lazbuild tests/ProDiskTests.lpi         # tests -> tests/target/ProDiskTests
```

`ProDisk.lpg` is a Lazarus project group and cannot be built directly by
`lazbuild`. Compiled units and binaries are written to each project's `target/`
directory, which is not tracked by Git.

## Tests

The FPCUnit suite in `tests/` covers the non-GUI units only (no forms, no LCL).
It exercises name/date/kind helpers, volume creation and reopening, directory
listing (including empty directories), file read/write/seek, tree files,
import/export, rename/delete, free-block accounting, the 65536-block maximum,
and interoperability with the CLI's `uProDos` unit.

```sh
lazbuild tests/ProDiskTests.lpi
tests/target/ProDiskTests
```

The runner prints a per-test summary and exits non-zero if any test fails.

## CLI usage

Run the CLI, optionally passing the image to open:

```sh
ProDisk/target/ProDisk disk.hdv
```

Without arguments it starts at the interactive prompt. Commands are
case-insensitive:

| Command | Description |
| --- | --- |
| `open <image[.hdv]>` | Open a ProDOS image (`.hdv` is appended if needed). |
| `close` | Close the current image. |
| `dir`, `cat`, `ls`, `catalog` | List the current ProDOS directory. |
| `cd <dir> \| .. \| /` | Change the ProDOS directory. |
| `prefix [<dir> \| .. \| /]` | Show or change the ProDOS prefix. |
| `stat` | Show volume bitmap statistics. |
| `import <file-or-pattern>` | Import one or more files from the host filesystem. |
| `export <prodos-file> [host-file]` | Export a ProDOS file. |
| `exportdir` | Export the current ProDOS directory. |
| `help` | Show the available commands. |
| `exit`, `quit` | Close the image and exit. |

A bare directory name acts as `cd`; a bare ProDOS filename acts as `export`.

Example session:

```text
Command: open disk.hdv
Command: dir
Command: cd MYDIR
Command: import /tmp/foo.txt
Command: quit
```

### Path handling notes

Path handling is inherited from the original Windows/Delphi code. ProDOS names
are uppercase and limited to 15 characters. The exporter constructs host paths
with `\`, so `export` and `exportdir` may behave incorrectly on Linux; fixing
cross-platform path handling is a known limitation. Single-file `import` works
with normal host paths.

## GUI usage

The LCL GUI (`ProDiskGUI`) is an MDI application with a main window (`TfmMain`)
and a volume browser (`TfmVol`).

### Main window (`gui/fmain.pas`)

Menu **File**: *Open…* (open an `.hdv`, `.po` or `.2mg` image),
*New image…* (create a new ProDOS image: file, block count/volume size and
volume name), *Settings…* (directory/file colors, persisted to
`ProDiskGUI.ini`), *About* (GPL notice) and *Exit*.

The **New image** dialog accepts 1–65536 blocks (512 bytes each). **Max blocks**
fills in 65536 (32 MiB), and a label next to the block count shows the resulting
size in KiB or MiB. ProDOS stores the block count in a 16-bit field where `$FFFF`
denotes 65536 blocks.

### Volume browser (`gui/fvol.pas`)

Shows the current ProDOS directory in a `TListView` with columns Name, Type,
Access, Size, Blocks, Created, Modified and Aux. **Aux** is shown as a
four-digit hexadecimal value for files. Empty directories still display the
`..` row so the parent can be reached. Buttons/menu items: **Up**, **Refresh**,
**New folder…**, **Rename…**, **Delete**, **Info…**, **View…**,
**Import files…**, **Import directory…**, **Export selected…** and
**Export all…**.


## License

ProDisk is distributed under the GNU General Public License, version 3 or
later. See [`COPYING`](COPYING) for the full text.
