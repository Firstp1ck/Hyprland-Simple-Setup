#!/usr/bin/env python3
"""Update owned Waybar actions while preserving JSONC comments and other settings."""

import json
from pathlib import Path
import sys

# Use the same JSONC grammar as the installed Waybar launcher without writing
# bytecode into the source dotfiles tree during setup or dry-run.
sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'dotfiles/.config/waybar/scripts'))
from hss_jsonc import TOKENS, json_text

DECODER = json.JSONDecoder()


def skip_space(text, pos):
    while pos < len(text) and text[pos].isspace():
        pos += 1
    return pos


def object_members(text):
    clean = json_text(text)
    value = json.loads(clean)
    if not isinstance(value, dict):
        raise ValueError('Waybar module must be an object')
    pos = skip_space(clean, 0) + 1
    members = {}
    previous_comma = None
    while clean[skip_space(clean, pos)] != '}':
        start = skip_space(clean, pos)
        key, end = DECODER.raw_decode(clean, start)
        value_start = skip_space(clean, skip_space(clean, end) + 1)
        _, value_end = DECODER.raw_decode(clean, value_start)
        delimiter = skip_space(clean, value_end)
        comma = delimiter if clean[delimiter] == ',' or text[delimiter] == ',' else None
        # A trailing comma was blanked; find it in the original gap instead.
        if comma is None:
            gap = TOKENS.sub(lambda m: ' ' * len(m.group()) if not m.group().startswith('"') else m.group(), text[value_end:delimiter])
            offset = gap.find(',')
            if offset >= 0:
                comma = value_end + offset
        members[key] = (start, value_start, value_end, previous_comma, comma)
        previous_comma = comma
        pos = (comma + 1) if comma is not None else value_end
    return members, skip_space(clean, pos)


def apply_edits(text, edits):
    merged = []
    for start, end, replacement in sorted(edits):
        if merged and start < merged[-1][1]:
            prior = merged[-1]
            if replacement or prior[2]:
                raise ValueError('overlapping Waybar edits')
            merged[-1] = (prior[0], max(end, prior[1]), '')
        else:
            merged.append((start, end, replacement))
    for start, end, replacement in reversed(merged):
        text = text[:start] + replacement + text[end:]
    return text


def update_object(text, updates, removed=()):
    members, closing = object_members(text)
    edits = []
    additions = {}
    for key, value in updates.items():
        encoded = json.dumps(value, ensure_ascii=False)
        if key in members:
            _, start, end, _, _ = members[key]
            edits.append((start, end, encoded))
        else:
            additions[key] = value
    for key in removed:
        if key in members:
            start, _, end, before, after = members[key]
            edits.append((start if after is not None else (before if before is not None else start),
                          after + 1 if after is not None else end, ''))
    text = apply_edits(text, edits)
    if additions:
        members, closing = object_members(text)
        trailing = bool(members) and next(reversed(members.values()))[4] is not None
        prefix = ',' if members and not trailing else ''
        fields = ',\n'.join('  ' + json.dumps(key) + ': ' + json.dumps(value, ensure_ascii=False)
                            for key, value in additions.items())
        text = text[:closing] + prefix + '\n' + fields + '\n' + text[closing:]
    json.loads(json_text(text))
    return text


def add_quickshell_apps(text, apps):
    bar = json.loads(json_text(text))
    members, _ = object_members(text)
    launcher = '"$HOME/.config/waybar/scripts/quickshell_app.sh"'
    edits = []
    additions = {}
    if 'keybindings' in apps and isinstance(bar.get('custom/menu'), dict):
        menu = bar['custom/menu']
        actions = menu.get('menu-actions')
        if isinstance(actions, dict) and actions.get('keybinds') == '$HOME/.config/waybar/scripts/keybinds.py':
            _, start, end, _, _ = members['custom/menu']
            fields, _ = object_members(text[start:end])
            _, actions_start, actions_end, _, _ = fields['menu-actions']
            actions_start += start
            actions_end += start
            edits.append((actions_start, actions_end,
                          update_object(text[actions_start:actions_end], {'keybinds': f'{launcher} keybindings'})))

    sections = ('modules-left', 'modules-center', 'modules-right')
    module_lists = {section: bar[section] for section in sections if isinstance(bar.get(section), list)}
    configured = bar.keys() | {module for modules in module_lists.values()
                               for module in modules if isinstance(module, str)}
    if ('music' in apps and 'custom/music' not in configured
            and ('modules-center' not in bar or 'modules-center' in module_lists)):
        if 'modules-center' not in bar:
            additions['modules-center'] = ['custom/music']
        else:
            start = members['modules-center'][1] + 1
            edits.append((start, start, '"custom/music"' + (', ' if module_lists['modules-center'] else '')))
        music = f'{launcher} music'
        additions['custom/music'] = {
            'exec': f'{music} --bar', 'return-type': 'json', 'restart-interval': 10,
            'exec-on-event': False, 'escape': True, 'max-length': 34,
            'on-click': music, 'on-click-middle': f'{music} --control toggle',
            'on-scroll-up': f'{music} --volume-step 5', 'on-scroll-down': f'{music} --volume-step -5',
        }

    if 'calendar' in apps and 'custom/calendar' not in configured:
        calendar = f'{launcher} calendar'
        for section, modules in module_lists.items():
            if 'clock' not in modules:
                continue
            _, start, end, _, _ = members[section]
            for token in TOKENS.finditer(text, start, end):
                if token.group().startswith('"') and json.loads(token.group()) == 'clock':
                    edits.append((token.start(), token.end(), '"custom/calendar"'))
            additions['custom/calendar'] = {
                'exec': f'{calendar} --waybar', 'return-type': 'json', 'restart-interval': 3,
                'exec-on-event': False, 'on-click': calendar,
                'on-click-right': '"$HOME/.config/hypr/scripts/float_calendar.sh"',
            }
    result = apply_edits(text, edits)
    return update_object(result, additions) if additions else result


def update_bar(text, apps=()):
    actions = {
        'clock': {'on-click': '$HOME/.config/hypr/scripts/float_calendar.sh'},
        'pulseaudio': {'on-click': '$HOME/.config/waybar/scripts/audio_control.sh',
                      'on-click-right': '$HOME/.config/waybar/scripts/alsamixer.sh'},
        'bluetooth': {'on-click': '$HOME/.config/waybar/scripts/bluetooth_manager.sh'},
        'network': {'on-click': '$HOME/.config/waybar/scripts/nmtui-connect.sh',
                    'on-click-right': '$HOME/.config/waybar/scripts/nmtui.sh'},
        'custom/notification': {
            'exec': '$HOME/.config/waybar/scripts/notification_status.sh',
            'on-click': '$HOME/.config/hypr/scripts/notification_control.sh toggle',
            'on-click-right': '$HOME/.config/hypr/scripts/notification_control.sh dnd'},
    }
    members, _ = object_members(text)
    edits = []
    for module, updates in actions.items():
        if module not in members:
            continue
        _, start, end, _, _ = members[module]
        removed = ('interval', 'exec-if') if module == 'custom/notification' else ()
        edits.append((start, end, update_object(text[start:end], updates, removed)))
    result = apply_edits(text, edits)
    return add_quickshell_apps(result, apps) if apps else result


def update_document(text, apps=()):
    clean = json_text(text)
    parsed = json.loads(clean)
    if isinstance(parsed, dict):
        result = update_bar(text, apps)
    elif isinstance(parsed, list):
        edits = []
        pos = skip_space(clean, 0) + 1
        for _ in parsed:
            pos = skip_space(clean, pos)
            _, end = DECODER.raw_decode(clean, pos)
            edits.append((pos, end, update_bar(text[pos:end], apps)))
            pos = skip_space(clean, end)
            if clean[pos] == ',':
                pos += 1
        result = apply_edits(text, edits)
    else:
        raise ValueError('Waybar configuration must be an object or array of objects')
    json.loads(json_text(result))
    return result


if __name__ == '__main__':
    try:
        sys.stdout.write(update_document(Path(sys.argv[1]).read_text(), sys.argv[2:]))
    except (ValueError, OSError, IndexError) as error:
        print(f'Cannot update Waybar configuration: {error}', file=sys.stderr)
        sys.exit(1)
