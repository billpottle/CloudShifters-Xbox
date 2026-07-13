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
OBJECT_RECORD_PATTERN = re.compile(
    rb"\x0d\x10(?P<urid>.{8})"
    rb"\x0c(?:\x00){0,3}\xb0\xff\xb0(?P<record_type>.)"
    rb"(?P<kind>PROP|ASMB|CHAR)",
    re.DOTALL,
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


def _typed_uint(record: bytes, tag: bytes, value_type: int) -> int | None:
    offset = record.find(tag)
    if offset < 0 or offset + 9 > len(record) or record[offset + 4] != value_type:
        return None
    return int.from_bytes(record[offset + 5 : offset + 9], "big")


def extract_object_records(
    raw_level: bytes, asset_urls: dict[int, str]
) -> list[dict[str, object]]:
    """Decode the flat OBJS stream, including explicit assembly anchors.

    Every serialized game object has a stable URID preamble followed by one of
    PROP, ASMB, or CHAR. ASMB records expose a primary world anchor plus Spark's
    grouped/count fields. Child ordering still needs more reverse engineering,
    but these anchors are safe to visualize without treating local prop matrices
    as world-space positions.
    """

    matches = list(OBJECT_RECORD_PATTERN.finditer(raw_level))
    records: list[dict[str, object]] = []
    for index, match in enumerate(matches):
        start = match.start("kind")
        end = matches[index + 1].start() if index + 1 < len(matches) else len(raw_level)
        payload = raw_level[start:end]
        urid = int.from_bytes(match.group("urid"), "big")
        transforms: list[dict[str, object]] = []
        for transform_match in re.finditer(rb"(?P<tag>D?TRAN)\x0b", payload):
            matrix_offset = transform_match.end()
            if matrix_offset + 64 > len(payload):
                continue
            matrix = list(struct.unpack(">16f", payload[matrix_offset : matrix_offset + 64]))
            if not all(math.isfinite(value) for value in matrix):
                continue
            transforms.append(
                {
                    "tag": transform_match.group("tag").decode("ascii"),
                    "position": [matrix[12], matrix[13], matrix[14]],
                    "matrix_row_major": matrix,
                }
            )

        scale = 1.0
        scale_offset = payload.find(b"SCAL\x02")
        if scale_offset >= 0 and scale_offset + 9 <= len(payload):
            scale = struct.unpack(">f", payload[scale_offset + 5 : scale_offset + 9])[0]
        kind = match.group("kind").decode("ascii")
        source_url = asset_urls.get(urid)
        record: dict[str, object] = {
            "index": index,
            "record_offset": start,
            "kind": kind,
            "record_type": match.group("record_type")[0],
            "urid": f"0x{urid:016x}",
            "source_url": source_url,
            "replacement_asset": None,
            "uniform_scale": scale,
            "transforms": transforms,
            "coordinate_resolution": (
                "world_anchor" if kind == "ASMB" and transforms else "unresolved_member_or_world"
            ),
        }
        if kind == "ASMB":
            record["grouped"] = bool(_typed_uint(payload[:128], b"GRPD", 3))
            record["member_count"] = _typed_uint(payload[:128], b"COUN", 1) or 0
        records.append(record)
    return records


def _multiply_row_major(left: list[float], right: list[float]) -> list[float]:
    return [
        sum(left[row * 4 + inner] * right[inner * 4 + column] for inner in range(4))
        for row in range(4)
        for column in range(4)
    ]


def resolve_grouped_assembly_members(
    object_records: list[dict[str, object]],
) -> tuple[list[dict[str, object]], list[dict[str, object]], list[str]]:
    """Resolve disjoint leaf runs owned by GRPD assembly records.

    Microsoft's built-in ``objects.ass`` sample proves that COUN is the number
    of leaf objects and that the ASMB marker can occur before the last leaf.
    The stream is therefore partitioned with an unassigned-leaf queue. A root
    consumes the most recent COUN leaves, either immediately or after enough
    following leaves arrive. Nested, non-GRPD ASMB records do not consume a
    leaf slot.
    """

    available: list[dict[str, object]] = []
    groups: list[dict[str, object]] = []
    placements: list[dict[str, object]] = []
    warnings: list[str] = []
    pending: dict[str, object] | None = None

    def resolve(root: dict[str, object], mode: str) -> None:
        nonlocal available
        member_count = int(root["member_count"])
        members = available[-member_count:]
        del available[-member_count:]
        root_transforms = root["transforms"]
        if not root_transforms:
            warnings.append(f"assembly {root['index']} has no transform")
            return
        parent_matrix = root_transforms[0]["matrix_row_major"]
        parent_scale = float(root["uniform_scale"])
        resolved_indexes: list[int] = []
        for member in members:
            transforms = member["transforms"]
            if not transforms:
                continue
            local_matrix = list(transforms[0]["matrix_row_major"])
            local_matrix[12] *= parent_scale
            local_matrix[13] *= parent_scale
            local_matrix[14] *= parent_scale
            world_matrix = _multiply_row_major(local_matrix, parent_matrix)
            member["coordinate_resolution"] = "resolved_group_leaf"
            member["parent_assembly_index"] = root["index"]
            member["resolved_world_position"] = world_matrix[12:15]
            member["resolved_world_matrix_row_major"] = world_matrix
            member["resolved_uniform_scale"] = (
                float(member["uniform_scale"]) * parent_scale
            )
            resolved_indexes.append(int(member["index"]))
            placements.append(
                {
                    "object_index": member["index"],
                    "kind": member["kind"],
                    "source_url": member["source_url"],
                    "replacement_asset": None,
                    "parent_assembly_index": root["index"],
                    "position": world_matrix[12:15],
                    "uniform_scale": member["resolved_uniform_scale"],
                    "confidence": "resolved_group_leaf",
                }
            )
        groups.append(
            {
                "assembly_index": root["index"],
                "member_count": member_count,
                "resolved_member_count": len(resolved_indexes),
                "member_indexes": resolved_indexes,
                "marker_position": mode,
            }
        )

    for record in object_records:
        if record["kind"] != "ASMB":
            available.append(record)
            if pending is not None and len(available) >= int(pending["member_count"]):
                resolve(pending, "before_final_members")
                pending = None
            continue
        if not bool(record.get("grouped", False)):
            continue
        member_count = int(record.get("member_count", 0))
        if member_count <= 0:
            continue
        if pending is not None:
            warnings.append(
                f"assembly {record['index']} encountered while {pending['index']} was pending"
            )
            continue
        if len(available) >= member_count:
            resolve(record, "after_members")
        else:
            pending = record

    if pending is not None:
        warnings.append(
            f"assembly {pending['index']} ended with only {len(available)}/"
            f"{pending['member_count']} members available"
        )
    return groups, placements, warnings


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
    object_records = extract_object_records(raw_level, asset_urls)
    assembly_groups, resolved_placements, group_warnings = (
        resolve_grouped_assembly_members(object_records)
    )
    assembly_anchors = [
        {
            "object_index": record["index"],
            "record_offset": record["record_offset"],
            "position": record["transforms"][0]["position"],
            "matrix_row_major": record["transforms"][0]["matrix_row_major"],
            "transform_tag": record["transforms"][0]["tag"],
            "uniform_scale": record["uniform_scale"],
            "grouped": record["grouped"],
            "member_count": record["member_count"],
        }
        for record in object_records
        if record["kind"] == "ASMB"
        and record["transforms"]
        and bool(record.get("grouped", False))
    ]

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
        "object_records": object_records,
        "object_record_summary": {
            "count": len(object_records),
            "kinds": dict(sorted(Counter(record["kind"] for record in object_records).items())),
        },
        "assembly_anchors": assembly_anchors,
        "assembly_anchor_summary": {
            "count": len(assembly_anchors),
            "coordinate_space": "root anchors from explicit grouped ASMB records",
        },
        "resolved_assembly_groups": assembly_groups,
        "resolved_placements": resolved_placements,
        "group_resolution_summary": {
            "group_count": len(assembly_groups),
            "member_count": sum(
                int(group["member_count"]) for group in assembly_groups
            ),
            "placement_count": len(resolved_placements),
            "warnings": group_warnings,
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
        "schema_version": 2,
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


def build_runtime_layout(manifest: dict[str, object]) -> dict[str, object]:
    """Create the compact subset that ships with playable builds."""

    regions = []
    for level in manifest["source_regions"]:  # type: ignore[index]
        regions.append(
            {
                "source_file": level["source_file"],
                "title": level["title"],
                "source_sha256": level["source_sha256"],
                "assembly_anchors": [
                    {
                        "object_index": anchor["object_index"],
                        "position": anchor["position"],
                        "uniform_scale": anchor["uniform_scale"],
                        "grouped": anchor["grouped"],
                        "member_count": anchor["member_count"],
                    }
                    for anchor in level["assembly_anchors"]
                ],
                "resolved_placements": level["resolved_placements"],
            }
        )
    return {
        "schema_version": 1,
        "campaign": manifest["campaign"],
        "asset_catalog": manifest["asset_catalog"],
        "source_regions": regions,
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
    parser.add_argument(
        "--runtime-output",
        type=Path,
        help="optional compact JSON layout for inclusion in playable builds",
    )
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
        if args.runtime_output:
            runtime_layout = build_runtime_layout(manifest)
            args.runtime_output.parent.mkdir(parents=True, exist_ok=True)
            args.runtime_output.write_text(
                json.dumps(runtime_layout, indent=2, ensure_ascii=False) + "\n",
                encoding="utf-8",
            )
    print(
        f"wrote {args.output}: {len(manifest['source_regions'])} regions, "
        f"{manifest['asset_catalog']['mapped_unique_urids']}/"
        f"{manifest['asset_catalog']['unique_referenced_urids']} URIDs mapped"
    )
    if args.runtime_output:
        print(f"wrote compact runtime layout to {args.runtime_output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
