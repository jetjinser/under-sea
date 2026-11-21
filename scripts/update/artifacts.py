"""Atomic installation helpers for generated update artifacts."""
import os
import tempfile
from pathlib import Path


def atomic_write_many(files):
    """Stage every file first and roll back replacements if an apply fails."""
    staged = []
    backups = []
    installed = []
    committed = False
    try:
        for target, text in files.items():
            target = Path(target)
            fd, temporary = tempfile.mkstemp(
                prefix=target.name + ".", suffix=".tmp", dir=target.parent)
            mode = target.stat().st_mode & 0o777 if target.exists() else 0o644
            with os.fdopen(fd, "w") as stream:
                stream.write(text)
                stream.flush()
                os.fsync(stream.fileno())
            os.chmod(temporary, mode)
            staged.append((target, temporary))
        for target, _ in staged:
            if target.exists():
                fd, backup = tempfile.mkstemp(
                    prefix=target.name + ".", suffix=".bak", dir=target.parent)
                os.close(fd)
                os.unlink(backup)
                os.replace(target, backup)
                backups.append((target, backup))
        for target, temporary in staged:
            os.replace(temporary, target)
            installed.append(target)
        committed = True
    except BaseException:
        for target in installed:
            target.unlink(missing_ok=True)
        for target, backup in reversed(backups):
            os.replace(backup, target)
        raise
    finally:
        for _, temporary in staged:
            Path(temporary).unlink(missing_ok=True)
        if committed:
            for _, backup in backups:
                Path(backup).unlink(missing_ok=True)
