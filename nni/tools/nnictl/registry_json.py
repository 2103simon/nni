# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.

"""Plain interoperable JSON for the experiment registry only."""

import json
import math
import re

import nni


# json-tricks 3.17.3 and NNI decoder triggers, including inactive bytes/slice
# formats. Review this inventory when the serializer/dependency changes.
_RESERVED_KEYS = frozenset({
    '__pathlib__', '__pandas_dataframe__', '__pandas_series__', '__ndarray__',
    '__enum__', '__date__', '__time__', '__datetime__', '__timedelta__',
    '__complex__', '__set__', '__decimal__', '__fraction__', '__symbol__',
    '__instance_type__', '__nni_type__', '__nni_obj__', '__bytes_b64__',
    '__bytes_utf8__', '__slice__', '__proto__', 'constructor', 'prototype',
})
_MAX_SAFE_INTEGER = 9007199254740991
_NUMBER = re.compile(r'(-?)([0-9]+)(?:\.([0-9]+))?(?:[eE]([+-]?[0-9]+))?\Z')


class RegistryDataError(ValueError):
    """Registry data cannot be safely represented by both runtimes."""


def _decimal_token(token):
    """Compare decimal value, not spelling or exact binary expansion."""
    match = _NUMBER.fullmatch(token)
    if match is None:
        raise RegistryDataError('Invalid registry number')
    sign, whole, fraction, exponent = match.groups()
    fraction = fraction or ''
    digits = (whole + fraction).lstrip('0')
    if not digits:
        return ('', '0', 0)
    exponent = exponent or '0'
    # A nonzero finite token cannot need an exponent beyond the practical
    # maximum input string length. Strip leading zeros before conversion.
    magnitude = exponent.lstrip('+-').lstrip('0') or '0'
    if len(magnitude) > 10:
        raise RegistryDataError('Unsupported registry number exponent')
    power = int(magnitude) * (-1 if exponent.startswith('-') else 1)
    trimmed = digits.rstrip('0')
    return (sign, trimmed, power - len(fraction) + len(digits) - len(trimmed))


def _check_number(value):
    if type(value) is int:
        if abs(value) > _MAX_SAFE_INTEGER:
            raise RegistryDataError('Unsafe registry integer')
    elif not math.isfinite(value) or (value == 0 and math.copysign(1, value) < 0):
        raise RegistryDataError('Nonfinite or negative-zero registry number')
    elif value.is_integer() and abs(value) > _MAX_SAFE_INTEGER:
        raise RegistryDataError('Unsafe registry integer')


def _parse_number(token, integer=False):
    value = float(token)
    _check_number(value)
    if _decimal_token(token) != _decimal_token(repr(value)):
        raise RegistryDataError('Lossy registry number')
    return int(token) if integer else value


def _reject_constant(_token):
    raise RegistryDataError('Nonfinite registry number')


def _check_string(value):
    # Strict encoding detects unpaired surrogates, including escaped ones.
    try:
        value.encode('utf-8', errors='strict')
    except UnicodeError as error:
        raise RegistryDataError('Invalid registry Unicode string') from error


def _check_key(key):
    if type(key) is not str:
        raise RegistryDataError('Registry keys must be strings')
    _check_string(key)
    if key in _RESERVED_KEYS:
        raise RegistryDataError('Reserved registry key')


def _pairs(items):
    result = {}
    for key, value in items:
        _check_key(key)
        if key in result:
            raise RegistryDataError('Duplicate registry key')
        result[key] = value
    return result


def _check_plain(value, ancestors):
    kind = type(value)
    if value is None or kind is bool:
        return
    if kind is str:
        _check_string(value)
        return
    if kind is int or kind is float:
        _check_number(value)
        return
    if kind is not dict and kind is not list:
        raise RegistryDataError('Unsupported registry value type')
    identity = id(value)
    if identity in ancestors:
        raise RegistryDataError('Cyclic registry value')
    ancestors.add(identity)
    try:
        if kind is dict:
            for key, item in value.items():
                _check_key(key)
                _check_plain(item, ancestors)
        else:
            for item in value:
                _check_plain(item, ancestors)
    finally:
        ancestors.remove(identity)


def _validate_mapping(value):
    if type(value) is not dict:
        raise RegistryDataError('Registry root must be an object')
    _check_plain(value, set())


def _preflight(raw):
    try:
        text = raw.decode('utf-8', errors='strict')
        value = json.loads(text, object_pairs_hook=_pairs,
                           parse_int=lambda token: _parse_number(token, integer=True),
                           parse_float=_parse_number, parse_constant=_reject_constant)
        _validate_mapping(value)
        return text, value
    except RegistryDataError:
        raise
    except (UnicodeError, ValueError, RecursionError, OverflowError) as error:
        raise RegistryDataError('Invalid registry JSON') from error


def _same_plain_data(left, right):
    # Type-sensitive comparison (bool is not a number); ordering is irrelevant.
    return json.dumps(left, sort_keys=True, allow_nan=False) == json.dumps(right, sort_keys=True, allow_nan=False)


def parse_registry(raw: bytes) -> dict:
    """Validate complete raw bytes before invoking the existing NNI decoder."""
    text, checked = _preflight(raw)
    value = nni.load(text, ignore_comments=False, allow_duplicates=False)
    _validate_mapping(value)
    if not _same_plain_data(value, checked):
        raise RegistryDataError('Registry decoder changed plain data')
    return value


def serialize_registry(value: dict) -> bytes:
    """Reject non-plain input before encoding; verify output before publication."""
    _validate_mapping(value)
    raw = nni.dump(value, indent=4, allow_nan=False).encode('utf-8')
    _, checked = _preflight(raw)
    if not _same_plain_data(value, checked):
        raise RegistryDataError('Registry encoder changed plain data')
    return raw
