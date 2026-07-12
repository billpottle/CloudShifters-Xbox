#!/usr/bin/env python3
"""Extract durable metadata from Cloud Shifters Project Spark level files.

This tool does not execute Project Spark. It reads the authored `.lvl` files,
optionally extracts the SQLite asset catalogs from an external 7z archive, and
writes a deterministic JSON manifest suitable for the new game's content
pipeline.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import re
import shutil
import sqlite3
import struct
import subprocess
import tempfile
import zlib
from collections import Counter
from dataclasses import dataclass
from pathlib import Path
from typing import Iterable


MASK_64 = (1 << 64) - 1
CATALOG_MEMBERS = (
    "Project Spark/Assets/c9e5f84f41d092f2.assetdb",
    "Project Spark/Assets/dlc/merged.assetdb",
)


@dataclass(frozen=True)
class Chunk:
    tag: str
    offset: int
    size: int
    payload: bytes


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def parse_chunks(data: bytes) -> list[Chunk]:
    chunks: list[Chunk] = []
    offset = 0
    while offset + 8 <= len(data):
        size = struct.unpack_from(">I", data, offset)[0]
        tag_bytes = data[offset + 4 : offset + 8]
        if size < 8 or offset + size > len(data):
            raise ValueError(f"invalid chunk at 0x{offset:x}: size={size}")
        try:
            tag = tag_bytes.decode("ascii")
        except UnicodeDecodeError as error:
            raise ValueError(f"invalid chunk tag at 0x{offset:x}") from error
        chunks.append(Chunk(tag, offset, size, data[offset + 8 : offset + size]))
        offset += size
        if tag == "LOOK":
            break
    if not chunks or chunks[-1].tag != "LOOK":
        raise ValueError("level does not end in a LOOK directory")
    if offset != len(data):
        raise ValueError(f"{len(data) - offset} trailing bytes after LOOK chunk")
    return chunks


def decompress_level(chunks: Iterable[Chunk]) -> bytes:
    chunk = next((item for item in chunks if item.tag == "LEVL"), None)
    if chunk is None:
        raise ValueError("missing LEVL chunk")
    payload = chunk.payload
    if len(payload) < 18 or payload[:4] != b"BSPZ":
        raise ValueError("LEVL is not a BSPZ payload")
    advertised_size = struct.unpack_from(">I", payload, 4)[0]
    raw = zlib.decompress(payload[16:])
    if len(raw) != advertised_size:
        raise ValueError(
            f"LEVL size mismatch: expected {advertised_size}, got {len(raw)}"
        )
    return raw


def parse_string_table(chunks: Iterable[Chunk]) -> dict[str, str]:
    chunk = next((item for item in chunks if item.tag == "DSTI"), None)
    if chunk is None:
        return {}
    payload = chunk.payload
    bom = payload.find(b"\xff\xfe")
    if bom < 0:
        return {}
    text = payload[bom + 2 :].decode("utf-16le", errors="replace")
    values: dict[str, str] = {}
    line_pattern = re.compile(r'^([^=\r\n]+?)\s*=\s*"(.*)"\s*$')
    for line in text.splitlines():
        match = line_pattern.match(line)
        if match:
            values[match.group(1).strip()] = match.group(2)
    return values


def infer_world_number(title: str, description: str) -> int:
    match = re.search(r"(?:world|level)\s*(\d)\s*(?:of|/)\s*4", description, re.I)
    if match:
        return int(match.group(1))
    normalized = title.lower()
    if "high school" in normalized:
        return 2
    if "attacked" in normalized:
        return 3
    if "tiberius" in normalized:
        return 4
    return 1


def extract_catalogs(archive: Path, destination: Path) -> list[Path]:
    archiver = shutil.which("bsdtar") or shutil.which("7zz") or shutil.which("7z")
    if archiver is None:
        raise RuntimeError("reading --archive requires bsdtar, 7zz, or 7z")
    if Path(archiver).name == "bsdtar":
        command = [archiver, "-xf", str(archive), "-C", str(destination), *CATALOG_MEMBERS]
    else:
        command = [archiver, "x", f"-o{destination}", str(archive), *CATALOG_MEMBERS]
    subprocess.run(command, check=True)
    return [destination / member for member in CATALOG_MEMBERS]


def load_asset_catalog(databases: Iterable[Path]) -> dict[int, str]:
    urls: dict[int, str] = {}
    for database in databases:
        connection = sqlite3.connect(database)
        try:
            for urid, url in connection.execute("SELECT Urid, Url FROM UridToUrl"):
                urls[int(urid) & MASK_64] = str(url)
        finally:
            connection.close()
    return urls


def asset_category(url: str) -> str:
    parts = url.strip("/").split("/")
    return parts[1] if len(parts) > 1 else "unknown"


def extract_placement_candidates(
    raw_level: bytes, asset_urls: dict[int, str]
) -> list[dict[str, object]]:
    """Recover asset/transform pairs surrounding serialized PROP containers.

    These records are intentionally called candidates. Project Spark assemblies
    can nest objects, so a matrix may be relative to an assembly parent rather
    than directly usable as a world-space transform. Keeping the raw matrix and
    provenance allows a later hierarchy parser to resolve it without losing the
    useful information available now.
    """

    prop_offsets = [match.start() for match in re.finditer(b"PROP", raw_level)]
    candidates: list[dict[str, object]] = []
    for index, prop_offset in enumerate(prop_offsets):
        record_end = (
            prop_offsets[index + 1] if index + 1 < len(prop_offsets) else len(raw_level)
        )
        asset_urid: int | None = None
        for marker in range(max(0, prop_offset - 40), prop_offset):
            if raw_level[marker] != 0x10 or marker + 9 > prop_offset:
                continue
            possible_urid = int.from_bytes(raw_level[marker + 1 : marker + 9], "big")
            if possible_urid in asset_urls:
                asset_urid = possible_urid

        transform_offset = raw_level.find(b"TRAN\x0b", prop_offset, record_end)
        scale_offset = raw_level.find(b"SCAL\x02", prop_offset, record_end)
        if transform_offset < 0 or transform_offset + 69 > record_end:
            continue
        matrix = list(
            struct.unpack(">16f", raw_level[transform_offset + 5 : transform_offset + 69])
        )
        if not all(math.isfinite(value) for value in matrix):
            continue
        scale = 1.0
        if scale_offset >= 0 and scale_offset + 9 <= record_end:
            scale = struct.unpack(">f", raw_level[scale_offset + 5 : scale_offset + 9])[0]
        source_url = asset_urls.get(asset_urid) if asset_urid is not None else None
        candidates.append(
            {
                "record_offset": prop_offset,
                "asset_urid": f"0x{asset_urid:016x}" if asset_urid is not None else None,
                "source_url": source_url,
                "replacement_asset": None,
                "position": [matrix[12], matrix[13], matrix[14]],
                "uniform_scale": scale,
                "matrix_row_major": matrix,
                "space": "unresolved_local_or_world",
            }
        )
    return candidates


def extract_level(path: Path, asset_urls: dict[int, str]) -> dict[str, object]:
    data = path.read_bytes()
    chunks = parse_chunks(data)
    raw_level = decompress_level(chunks)
    strings = parse_string_table(chunks)
    title = strings.get("IDS_LevelTitle", path.stem)
    description = strings.get("IDS_LevelDescription", "")

    urid_occurrences = [
        int.from_bytes(match.group(1), "big")
        for match in re.finditer(b"URID\x10(.{8})", raw_level, re.DOTALL)
    ]
    unique_urids = sorted(set(urid_occurrences))
    references = [
        {
            "urid": f"0x{urid:016x}",
            "source_url": asset_urls.get(urid),
            "replacement_asset": None,
        }
        for urid in unique_urids
    ]
    mapped_urls = [asset_urls[urid] for urid in unique_urids if urid in asset_urls]
    categories = Counter(asset_category(url) for url in mapped_urls)
    placement_candidates = extract_placement_candidates(raw_level, asset_urls)

    serialized_counts = {
        "probable_game_objects": raw_level.count(b"GAMO"),
        "scale_records": raw_level.count(b"SCAL"),
        "transform_records": raw_level.count(b"TRAN"),
        "terrain_flen_records": raw_level.count(b"FLEN"),
        "brain_line_records": raw_level.count(b"LINE"),
        "trigger_records": raw_level.count(b"TRIG"),
        "property_records": raw_level.count(b"PROP"),
    }

    return {
        "world_number": infer_world_number(title, description),
        "source_file": path.name,
        "source_sha256": sha256(path),
        "title": title,
        "description": description,
        "file_size": len(data),
        "decompressed_level_size": len(raw_level),
        "chunks": [
            {"tag": chunk.tag, "offset": chunk.offset, "size": chunk.size}
            for chunk in chunks
        ],
        "serialized_counts": serialized_counts,
        "authored_string_count": len(strings),
        "strings": dict(sorted(strings.items())),
        "asset_references": references,
        "asset_reference_summary": {
            "occurrences": len(urid_occurrences),
            "unique": len(unique_urids),
            "mapped": len(mapped_urls),
            "unmapped": len(unique_urids) - len(mapped_urls),
            "mapped_categories": dict(sorted(categories.items())),
        },
        "placement_candidates": placement_candidates,
        "placement_candidate_summary": {
            "count": len(placement_candidates),
            "mapped_assets": sum(
                1 for placement in placement_candidates if placement["source_url"]
            ),
            "coordinate_space": "mixed; nested assembly hierarchy is not yet resolved",
        },
    }


def build_manifest(level_paths: Iterable[Path], asset_urls: dict[int, str]) -> dict[str, object]:
    levels = [extract_level(path, asset_urls) for path in level_paths]
    levels.sort(key=lambda level: (int(level["world_number"]), str(level["source_file"])))
    union: set[str] = set()
    mapped = 0
    for level in levels:
        for reference in level["asset_references"]:  # type: ignore[index]
            union.add(reference["urid"])
    for urid_text in union:
        if int(urid_text, 16) in asset_urls:
            mapped += 1
    return {
        "schema_version": 1,
        "campaign": {
            "title": "Cloud Shifters",
            "structure": "one_coherent_campaign",
            "source_region_count": len(levels),
        },
        "asset_catalog": {
            "available": bool(asset_urls),
            "catalog_url_count": len(asset_urls),
            "unique_referenced_urids": len(union),
            "mapped_unique_urids": mapped,
            "unmapped_unique_urids": len(union) - mapped,
        },
        "source_regions": levels,
    }


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("levels", nargs="+", type=Path, help="Project Spark .lvl files")
    parser.add_argument("--archive", type=Path, help="external Project Spark 7z archive")
    parser.add_argument(
        "--assetdb",
        type=Path,
        action="append",
        default=[],
        help="extracted SQLite asset database; may be repeated",
    )
    parser.add_argument("--output", required=True, type=Path, help="JSON manifest path")
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    databases = list(args.assetdb)
    with tempfile.TemporaryDirectory(prefix="cloud-shifters-catalog-") as temp_dir:
        if args.archive:
            databases.extend(extract_catalogs(args.archive, Path(temp_dir)))
        asset_urls = load_asset_catalog(databases) if databases else {}
        manifest = build_manifest(args.levels, asset_urls)
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(
            json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
        )
    print(
        f"wrote {args.output}: {len(manifest['source_regions'])} regions, "
        f"{manifest['asset_catalog']['mapped_unique_urids']}/"
        f"{manifest['asset_catalog']['unique_referenced_urids']} URIDs mapped"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
