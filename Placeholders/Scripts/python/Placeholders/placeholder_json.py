"""JSON codec and Basic-compatible adapter for Placeholder configuration.

This module runs inside LibreOffice's embedded Python runtime. It uses only
Python's standard library and exposes flat string-array interchange functions
so LibreOffice Basic does not need to handle nested Python dictionaries.
"""

import json


_CONFIG_VERSION = 1


def _reject_duplicate_keys(pairs):
    """Reject duplicate keys instead of silently accepting the last value."""
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError("Duplicate JSON object key: {!r}".format(key))
        result[key] = value
    return result


def _reject_non_json_constant(value):
    """Reject NaN and Infinity, which are not valid JSON values."""
    raise ValueError("Invalid JSON constant: {}".format(value))


def _require_object(value, description):
    if not isinstance(value, dict):
        raise ValueError("{} must be a JSON object".format(description))
    return value


def _require_string(value, description):
    if not isinstance(value, str):
        raise ValueError("{} must be a JSON string".format(description))
    return value


def decode_config_to_fields(json_text):
    """Decode Version 1 JSON into a flat tuple of strings for Basic.

    Field order:
      version, template_count,
      for each template:
        Template, OutputDirectory, OutputFilenamePattern, DisplayName,
        placeholder_count,
        for each placeholder:
          Name, ValueColumn, SrcPath, SrcRange

    Raises ValueError for malformed JSON or an unsupported schema shape.
    """
    if not isinstance(json_text, str):
        raise ValueError("JSON input must be a string")

    try:
        config = json.loads(
            json_text,
            object_pairs_hook=_reject_duplicate_keys,
            parse_constant=_reject_non_json_constant,
        )
    except (json.JSONDecodeError, TypeError) as exc:
        raise ValueError("Invalid configuration JSON: {}".format(exc)) from exc

    config = _require_object(config, "Configuration")
    version = config.get("Version")
    if isinstance(version, bool) or version != _CONFIG_VERSION:
        raise ValueError("Unsupported configuration Version: {!r}".format(version))

    templates = config.get("Templates")
    if not isinstance(templates, list):
        raise ValueError("Templates must be a JSON array")

    fields = [str(_CONFIG_VERSION), str(len(templates))]
    for template_index, item in enumerate(templates):
        prefix = "Templates[{}]".format(template_index)
        item = _require_object(item, prefix)

        for key in (
            "Template",
            "OutputDirectory",
            "OutputFilenamePattern",
            "DisplayName",
        ):
            fields.append(_require_string(item.get(key), "{}.{}".format(prefix, key)))

        placeholders = item.get("Placeholders")
        if not isinstance(placeholders, list):
            raise ValueError("{}.Placeholders must be a JSON array".format(prefix))

        fields.append(str(len(placeholders)))
        for placeholder_index, placeholder in enumerate(placeholders):
            placeholder_prefix = "{}.Placeholders[{}]".format(prefix, placeholder_index)
            placeholder = _require_object(placeholder, placeholder_prefix)
            for key in ("Name", "ValueColumn", "SrcPath", "SrcRange"):
                fields.append(
                    _require_string(
                        placeholder.get(key),
                        "{}.{}".format(placeholder_prefix, key),
                    )
                )

    return tuple(fields)


def encode_config_from_fields(fields):
    """Encode a flat Basic string array using the Version 1 JSON schema."""
    if not isinstance(fields, (tuple, list)):
        raise ValueError("Configuration fields must be an array")

    values = list(fields)
    index = 0

    def take_string(description):
        nonlocal index
        if index >= len(values):
            raise ValueError("Missing field: {}".format(description))
        value = values[index]
        index += 1
        if not isinstance(value, str):
            raise ValueError("{} must be a string".format(description))
        return value

    def take_count(description):
        raw_value = take_string(description)
        try:
            count = int(raw_value)
        except ValueError as exc:
            raise ValueError("{} must be a non-negative integer".format(description)) from exc
        if count < 0:
            raise ValueError("{} must be a non-negative integer".format(description))
        return count

    version = take_count("Version")
    if version != _CONFIG_VERSION:
        raise ValueError("Unsupported configuration Version: {}".format(version))

    template_count = take_count("Templates count")
    templates = []

    for template_index in range(template_count):
        prefix = "Templates[{}]".format(template_index)
        template = {
            "Template": take_string("{}.Template".format(prefix)),
            "OutputDirectory": take_string("{}.OutputDirectory".format(prefix)),
            "OutputFilenamePattern": take_string("{}.OutputFilenamePattern".format(prefix)),
            "DisplayName": take_string("{}.DisplayName".format(prefix)),
        }

        placeholder_count = take_count("{}.Placeholders count".format(prefix))
        placeholders = []
        for placeholder_index in range(placeholder_count):
            placeholder_prefix = "{}.Placeholders[{}]".format(prefix, placeholder_index)
            placeholders.append({
                "Name": take_string("{}.Name".format(placeholder_prefix)),
                "ValueColumn": take_string("{}.ValueColumn".format(placeholder_prefix)),
                "SrcPath": take_string("{}.SrcPath".format(placeholder_prefix)),
                "SrcRange": take_string("{}.SrcRange".format(placeholder_prefix)),
            })

        template["Placeholders"] = placeholders
        templates.append(template)

    if index != len(values):
        raise ValueError("Unexpected trailing configuration fields")

    config = {"Version": _CONFIG_VERSION, "Templates": templates}
    return json.dumps(config, ensure_ascii=False, indent=2, allow_nan=False)
