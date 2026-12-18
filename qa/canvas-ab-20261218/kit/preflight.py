#!/usr/bin/env python3
"""Allocate isolated destinations and safely materialize a trusted Git archive."""
import argparse
import os
from pathlib import Path, PurePosixPath
import secrets
import sys
import tarfile
import tempfile


def within(path, root):
    return path == root or root in path.parents


def canonical(path, *, strict=True):
    return Path(path).resolve(strict=strict)


def absolute_from_file(path, prefix=None):
    value = path.read_text().strip()
    if prefix:
        if not value.startswith(prefix):
            raise ValueError(f"Bad Git metadata pointer: {path}")
        value = value.removeprefix(prefix).strip()
    if not value or "\n" in value or "\0" in value:
        raise ValueError(f"Bad Git metadata pointer: {path}")
    return canonical(path.parent / value)


def protected_directories(kit, source):
    marker = source / ".git"
    gitdir = canonical(marker)
    if gitdir.is_file():
        gitdir = absolute_from_file(gitdir, "gitdir:")
    if not gitdir.is_dir():
        raise ValueError("A local checkout with an existing Git directory is required.")
    common_marker = gitdir / "commondir"
    common = absolute_from_file(common_marker) if common_marker.is_file() else gitdir
    objects = canonical(common / "objects")
    if not objects.is_dir():
        raise ValueError("Git object directory is not available.")
    return objects, {source, kit, marker, gitdir, common, objects}


def check_plan(kit, source, output, temp_parent):
    source, kit = canonical(source), canonical(kit)
    objects, protected = protected_directories(kit, source)
    temp_parent = canonical(temp_parent)
    output_raw = Path(output).absolute()
    if output_raw.exists() or output_raw.is_symlink() or output_raw.name in ("", ".", ".."):
        raise ValueError("Output must be a new directory, never a link or an existing path.")
    output = canonical(output_raw.parent) / output_raw.name
    if not output.parent.is_dir() or not temp_parent.is_dir():
        raise ValueError("Output parent and temporary parent must already exist.")
    for candidate in (output, temp_parent):
        if any(within(candidate, p) for p in protected):
            raise ValueError("Output or temporary parent resolves into source, Git metadata/objects, or kit.")
    if within(temp_parent, output):
        raise ValueError("Temporary parent cannot be inside the output.")
    return source, output, temp_parent, objects


def open_dir_without_links(path):
    flags = os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW
    fd = os.open("/", flags)
    try:
        for component in path.parts[1:]:
            next_fd = os.open(component, flags, dir_fd=fd)
            os.close(fd)
            fd = next_fd
        return fd
    except BaseException:
        os.close(fd)
        raise


def allocate(kit, source, output, temp_parent):
    source, output, temp_parent, objects = check_plan(kit, source, output, temp_parent)
    out_fd = open_dir_without_links(output.parent)
    try:
        temp_fd = open_dir_without_links(temp_parent)
        try:
            os.mkdir(output.name, 0o700, dir_fd=out_fd)
            try:
                for _ in range(32):
                    token = "scrapyard-ab." + secrets.token_hex(8)
                    try:
                        os.mkdir(token, 0o700, dir_fd=temp_fd)
                        break
                    except FileExistsError:
                        continue
                else:
                    raise RuntimeError("Could not allocate a private temporary directory.")
            except BaseException:
                os.rmdir(output.name, dir_fd=out_fd)
                raise
        finally:
            os.close(temp_fd)
    finally:
        os.close(out_fd)
    return source, output, temp_parent / token, objects


def extract(stream, destination):
    destination = canonical(destination)
    if any(destination.iterdir()):
        raise ValueError("Archive destination must be empty.")
    with tarfile.open(fileobj=stream, mode="r|*") as archive:
        for member in archive:
            part = PurePosixPath(member.name)
            if (part.is_absolute() or not part.parts or ".." in part.parts or
                    ".git" in part.parts or not (member.isdir() or member.isfile())):
                raise ValueError("Archive contains a nonportable path, link or special file.")
            target = destination.joinpath(*part.parts)
            if member.isdir():
                target.mkdir(parents=True, exist_ok=True)
            else:
                target.parent.mkdir(parents=True, exist_ok=True)
                payload = archive.extractfile(member)
                if payload is None:
                    raise ValueError("Archive file has no data.")
                with target.open("xb") as f:
                    while chunk := payload.read(1 << 20):
                        f.write(chunk)
                target.chmod(0o755 if member.mode & 0o111 else 0o644)


def selftest():
    from io import BytesIO
    with tempfile.TemporaryDirectory() as temporary:
        root = Path(temporary)
        source, kit, metadata, clean = [root / n for n in ("source", "kit", "external-git", "clean")]
        for d in (source, kit, metadata, clean):
            d.mkdir()
        (metadata / "objects").mkdir()
        (source / ".git").write_text("gitdir: "+str(metadata)+"\n")
        for protected in (source, kit, metadata, metadata/"objects"):
            alias = clean / ("alias-" + str(len(list(clean.iterdir()))))
            alias.symlink_to(protected, target_is_directory=True)
            for out, tmp in ((alias/"new",clean),(clean/"out",alias)):
                try:
                    allocate(kit,source,out,tmp)
                except ValueError:
                    pass
                else:
                    raise AssertionError("Protected symlink destination was accepted")
            assert not (protected/"new").exists() and not (clean/"out").exists()
        _, output, scratch, objects = allocate(kit,source,clean/"out",clean)
        assert objects==metadata/"objects" and output.exists() and scratch.exists()
        assert (output.stat().st_mode & 0o777)==0o700 and (scratch.stat().st_mode & 0o777)==0o700
        try:
            allocate(kit,source,clean/"out",clean)
        except ValueError:
            pass
        else:
            raise AssertionError("Existing output was accepted")
        for name, kind, expected in (("tools/safe.gd", tarfile.REGTYPE, True),
                                    ("../escape",tarfile.REGTYPE,False),
                                    ("link",tarfile.SYMTYPE,False),
                                    (".git/config",tarfile.REGTYPE,False)):
            data=BytesIO()
            with tarfile.open(fileobj=data,mode="w") as archive:
                entry=tarfile.TarInfo(name)
                entry.type=kind
                entry.linkname="/outside" if kind==tarfile.SYMTYPE else ""
                if kind==tarfile.REGTYPE:
                    entry.size=2
                    archive.addfile(entry,BytesIO(b"ok"))
                else:
                    archive.addfile(entry)
            data.seek(0)
            target=scratch/secrets.token_hex(3)
            target.mkdir()
            try:
                extract(data,target)
            except ValueError:
                assert not expected
            else:
                assert expected and (target/name).read_bytes()==b"ok"
        print("SYNTHETIC path/archive: symlink parents, Git-file/objects, private exclusive output, traversal and links PASS")


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    subs=parser.add_subparsers(dest="action",required=True)
    layout=subs.add_parser("prepare")
    for arg in ("kit","source","output","temp_parent"):
        layout.add_argument(arg)
    exporter=subs.add_parser("extract")
    exporter.add_argument("destination")
    subs.add_parser("selftest")
    args=parser.parse_args()
    try:
        if args.action=="prepare":
            paths=allocate(args.kit,args.source,args.output,args.temp_parent)
            sys.stdout.buffer.write(b"".join(os.fsencode(p)+b"\0" for p in paths))
        elif args.action=="extract":
            extract(sys.stdin.buffer,args.destination)
        else:
            selftest()
    except (OSError,ValueError,RuntimeError,tarfile.TarError) as e:
        print(f"Preflight refused: {e}",file=sys.stderr)
        sys.exit(2)
