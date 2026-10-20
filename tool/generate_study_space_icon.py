#!/usr/bin/env python3
"""Compile the local SVG to Dart drawing commands; no runtime SVG dependency.

Run with --check in validation, or without it after editing the SVG. This small
compiler intentionally supports only this icon's rect and absolute M/L/Q path.
"""

import argparse
from pathlib import Path
import re
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "assets/icons/study_space.svg"
OUTPUT = ROOT / "lib/ui/generated/study_space_vector.dart"


def generate():
    svg = ET.parse(SOURCE).getroot()
    assert svg.attrib["viewBox"] == "0 0 24 24"
    assert svg.attrib["fill"] == "none"
    assert svg.attrib["stroke"] == "currentColor"
    commands = []
    for element in svg:
        kind = element.tag.rsplit("}", 1)[-1]
        if kind == "rect":
            a = element.attrib
            commands.append(
                "canvas.drawRRect(RRect.fromRectAndRadius("
                f"const Rect.fromLTWH({a['x']}, {a['y']}, {a['width']}, {a['height']}), "
                f"const Radius.circular({a['rx']})), paint);"
            )
        elif kind == "path":
            tokens = re.findall(r"[A-Za-z]|-?\d+(?:\.\d+)?", element.attrib["d"])
            methods = {
                "M": ("moveTo", 2),
                "L": ("lineTo", 2),
                "Q": ("quadraticBezierTo", 4),
            }
            path = "final path = Path()"
            while tokens:
                method, count = methods[tokens.pop(0)]
                args = tokens[:count]
                del tokens[:count]
                assert len(args) == count
                path += f"..{method}({', '.join(args)})"
            commands.extend([path + ";", "canvas.drawPath(path, paint);"])
        else:
            raise ValueError(f"Unsupported SVG element: {kind}")
    return (
        """// GENERATED from assets/icons/study_space.svg. Do not edit by hand.
// Regenerate: python3 tool/generate_study_space_icon.py
import 'package:flutter/material.dart';

void drawStudySpaceVector(Canvas canvas, Color color) {
  final paint = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = """
        + svg.attrib["stroke-width"]
        + """
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  """
        + "\n  ".join(commands)
        + "\n}\n"
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    content = generate()
    if args.check:
        # Ignore formatting so `dart format` can run normally on generated code.
        normalize = lambda text: re.sub(r"\s+", "", text).replace(",)", ")")
        if not OUTPUT.exists() or normalize(OUTPUT.read_text()) != normalize(content):
            raise SystemExit(
                "Generated icon is stale. Run python3 tool/generate_study_space_icon.py"
            )
        print("Compiled study-space icon matches SVG source.")
    else:
        OUTPUT.parent.mkdir(parents=True, exist_ok=True)
        OUTPUT.write_text(content)


if __name__ == "__main__":
    main()
