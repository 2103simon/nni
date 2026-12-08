# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.

"""Cleanup of an owned manager process after a failed launch."""

from subprocess import Popen


_WAIT_TIMEOUT = 5


def _cleanup_failed_launch(process: Popen, primary: BaseException) -> None:
    """Kill and reap only this child; preserve the primary launch failure."""
    try:
        process.kill()
    except BaseException as error:
        primary.add_note(f'Failed to kill spawned NNI manager: {error!r}')
    try:
        process.wait(timeout=_WAIT_TIMEOUT)
    except BaseException as error:
        primary.add_note(f'Failed to reap spawned NNI manager: {error!r}')
