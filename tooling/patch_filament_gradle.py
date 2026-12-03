#!/usr/bin/env python3
"""Inject pinned Google Filament artifacts into the generated Android app module.

Flutter currently generates Kotlin DSL (build.gradle.kts), while older projects
may still use Groovy DSL (build.gradle). Keep this patcher compatible with both.
"""
from pathlib import Path
import re

candidates = [Path("android/app/build.gradle.kts"), Path("android/app/build.gradle")]
gradle_file = next((path for path in candidates if path.is_file()), None)
if gradle_file is None:
    raise SystemExit("Flutter did not generate android/app/build.gradle(.kts)")

content = gradle_file.read_text(encoding="utf-8")
is_kotlin = gradle_file.suffix == ".kts"

if is_kotlin:
    artifacts = [
        '    implementation("com.google.android.filament:filament-android:1.81.0")',
        '    implementation("com.google.android.filament:gltfio-android:1.81.0")',
        '    implementation("com.google.android.filament:filament-utils-android:1.81.0")',
        '    implementation("com.google.android.filament:filamat-android:1.81.0")',
    ]
else:
    artifacts = [
        "    implementation 'com.google.android.filament:filament-android:1.81.0'",
        "    implementation 'com.google.android.filament:gltfio-android:1.81.0'",
        "    implementation 'com.google.android.filament:filament-utils-android:1.81.0'",
        "    implementation 'com.google.android.filament:filamat-android:1.81.0'",
    ]

if all(line.strip() in content for line in artifacts):
    print(f"Filament 1.81.0 already configured in {gradle_file}")
    raise SystemExit(0)

# Flutter's generated Kotlin DSL uses an indented dependencies block:
#     dependencies {
#     }
# Accept leading whitespace and either DSL's ordinary block syntax.
match = re.search(r"(?m)^([ \t]*)dependencies[ \t]*\\{", content)
if not match:
    raise SystemExit(f"No dependencies {{}} block found in {gradle_file}")

open_brace = content.find("{", match.start())
depth = 0
close_brace = None
for index in range(open_brace, len(content)):
    if content[index] == "{":
        depth += 1
    elif content[index] == "}":
        depth -= 1
        if depth == 0:
            close_brace = index
            break

if close_brace is None:
    raise SystemExit(f"Unclosed dependencies block in {gradle_file}")

indent = match.group(1) + "    "
artifacts = [indent + line.strip() for line in artifacts]
addition = "\\n" + "\\n".join(artifacts) + "\\n" + match.group(1)
content = content[:close_brace] + addition + content[close_brace:]
gradle_file.write_text(content, encoding="utf-8")
print(f"Added Filament 1.81.0 dependencies to {gradle_file}")
