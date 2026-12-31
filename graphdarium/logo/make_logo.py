#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Draw the GraphDarium mark: a G traced on a hexagon, a graph node at each end.

Writes the layers of Andarium/Andarium/Shared/GraphDarium.icon and
graphdarium/logo/graphdarium.svg. Needs shapely. The app draws the same
geometry live in Andarium/Andarium/Shared/StackMark.swift.
"""

import json
from math import cos, radians, sin
from pathlib import Path

from shapely.geometry import LineString, Point

ROOT = Path(__file__).resolve().parents[2]
ICON = ROOT / "Andarium/Andarium/Shared/GraphDarium.icon"
CENTRE, RADIUS, WIDTH, NODE, GAP = 512, 272, 62, 58, 26


def corner(degrees):
    return (CENTRE + RADIUS * cos(radians(degrees)), CENTRE + RADIUS * sin(radians(degrees)))


edge = CENTRE + RADIUS * cos(radians(30))
trace = [corner(a) for a in (-30, -90, -150, 150, 90, 30)] + [(edge, CENTRE), (CENTRE, CENTRE)]
ends = [trace[0], trace[-1]]
ring = LineString(trace).buffer(WIDTH / 2, join_style="round", cap_style="round")
for end in ends:
    ring = ring.difference(Point(end).buffer(NODE + GAP, 48))


def path(shape):
    parts = getattr(shape, "geoms", [shape])
    out = []
    for part in parts:
        for loop in (part.exterior, *part.interiors):
            out.append("M" + " L".join(f"{x:.2f},{y:.2f}" for x, y in loop.coords[:-1]) + " Z")
    return " ".join(out)


nodes = Point(ends[0]).buffer(NODE, 48).union(Point(ends[1]).buffer(NODE, 48))
HEAD = '<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">'


def layer(shape, fill="#FFFFFF"):
    return f'<path fill="{fill}" fill-rule="evenodd" d="{path(shape)}"/>'


def gradient(top, bottom):
    return [{"value": {"linear-gradient": [top, bottom]}}]


(ICON / "Assets").mkdir(parents=True, exist_ok=True)
(ICON / "Assets/trace.svg").write_text(f"{HEAD}{layer(ring)}</svg>\n")
(ICON / "Assets/nodes.svg").write_text(f"{HEAD}{layer(nodes)}</svg>\n")
document = {
    "fill-specializations": gradient("srgb:0.07843,0.08235,0.09020,1.00000", "srgb:0.00000,0.00000,0.00000,1.00000"),
    "groups": [
        {
            "name": "mark",
            "layers": [
                {
                    "name": name,
                    "image-name-specializations": [{"value": f"{name}.svg"}],
                    "fill-specializations": gradient(*fill),
                }
                for name, fill in (
                    ("nodes", ("srgb:0.62353,0.68627,0.74510,1.00000", "srgb:0.47843,0.54510,0.60784,1.00000")),
                    ("trace", ("srgb:1.00000,1.00000,1.00000,1.00000", "srgb:0.82353,0.84706,0.87059,1.00000")),
                )
            ],
            "shadow": {"kind": "neutral", "opacity": 0.5},
            "translucency": {"enabled": False, "value": 0.5},
        }
    ],
    "supported-platforms": {"circles": ["watchOS"], "squares": "shared"},
}
(ICON / "icon.json").write_text(json.dumps(document, indent=2) + "\n")
(ROOT / "graphdarium/logo/graphdarium.svg").write_text(
    f'{HEAD}<rect width="1024" height="1024" rx="230" fill="#000000"/>{layer(ring)}{layer(nodes, "#8F9DAA")}</svg>\n'
)
