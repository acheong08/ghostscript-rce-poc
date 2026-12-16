# Ghostscript 10.08.1 remote code execution proof of concept

A crafted PostScript file can execute arbitrary commands with the privileges of the Ghostscript process. The reproducer targets GPL Ghostscript 10.08.1 (commit `2cde312f4554b42da25436671ac79ae75818363f`) on x86_64 Linux and runs with `-dSAFER` enabled.

## Impact

Ghostscript is used by document conversion and rendering services, print workflows, and desktop applications. A service that processes untrusted documents can be compromised by a single file. A user who opens a malicious document runs the command with their own privileges. `-dSAFER` does not prevent the exploit. Use a fixed Ghostscript release for untrusted documents.

## How it works

The exploit chains two memory-safety bugs.

The first is an uninitialized page buffer. Changing the page size while a page is open makes Ghostscript allocate a new buffer without clearing it. The rendered image therefore contains leftover memory contents, including addresses. The exploit reads its own rendered output and uses a leaked address to locate Ghostscript's code in memory, which defeats ASLR, the defense that randomizes where code is loaded.

The second is a use-after-free in the font cache. When a cache rebuild fails under memory pressure, Ghostscript keeps pointers to memory that has already been freed. The exploit forces that failure, reclaims the freed memory with data it controls, and triggers garbage collection. The collector follows the stale pointers into the controlled data and redirects execution through a short chain of existing code fragments to `/bin/sh -c <command>`.

The leak supplies the address for the control-flow step; the use-after-free supplies the control flow that runs the command.

## Run it

You need x86_64 Linux, Python 3, and Podman (or Docker). Build the vulnerable Ghostscript image:

    podman build --network=host -t gs-poc .

Generate the payload:

    python3 exploit.py --command 'id'

Run it:

    podman run --rm --network=none -v "$PWD/exploit.ps:/poc/exploit.ps:ro" gs-poc

The exploit prints leaked addresses, `PATCHED`, and the output of the command. With the default `id` command, the last line is `uid=0(root) gid=0(root) groups=0(root)`.

Inside the container the command runs as root. Rootless Podman maps that root identity to the unprivileged host user, so this demonstrates code execution in the Ghostscript process, not a container escape.

## Generator

`exploit.py` writes the PostScript payload to `exploit.ps`. The command is passed to `/bin/sh -c`. The default offsets match the binary built by the included `Dockerfile`. Run `python3 exploit.py --help` to see the offset options for another build.

## Files

- `Dockerfile`: builds Ghostscript 10.08.1 at the vulnerable commit.
- `exploit.py`: generates the PostScript payload.
- `run.sh`: starts Ghostscript with the address-space limit and flags the payload needs.
