#!/usr/bin/env python3
"""Inject pinned Google Filament artifacts into the generated Android app module."""
from pathlib import Path
import re

candidates = [Path('android/app/build.gradle.kts'), Path('android/app/build.gradle')]
gradle_file = next((path for path in candidates if path.is_file()), None)
if gradle_file is None:
    raise SystemExit('Flutter did not generate android/app/build.gradle(.kts)')

text = gradle_file.read_text(encoding='utf-8')
artifacts = [
    '    implementation("com.google.android.filament:filament-android:1.81.0")',
    '    implementation("com.google.android.filament:gltfio-android:1.81.0")',
    '    implementation("com.google.android.filament:filament-utils-android:1.81.0")',
    '    implementation("com.google.android.filament:filamat-android:1.81.0")',
]
if all(line.strip() in text for line in artifacts):
    print(f'Filament 1.81.0 already configured in {gradle_file}')
    raise SystemExit(0)

match = re.search(r'(?m)^dependencies\s*\{', text)
if not match:
    raise SystemExit(f'No dependencies {{}} block found in {gradle_file}')
open_brace = text.find('{', match.start())
depth = 0
close_brace = None
for index in range(open_brace, len(text)):
    if text[index] == '{':
        depth += 1
    elif text[index] == '}':
        depth -= 1
        if depth == 0:
            close_brace = index
            break
if close_brace is None:
    raise SystemExit(f'Unclosed dependencies block in {gradle_file}')

addition = '\n' + '\n'.join(artifacts) + '\n'
text = text[:close_brace] + addition + text[close_brace:]
gradle_file.write_text(text, encoding='utf-8')
print(f'Added Filament 1.81.0 dependencies to {gradle_file}')