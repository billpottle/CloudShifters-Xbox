# Project Spark level format notes

These notes document facts recovered from the four Cloud Shifters `.lvl` files.
They are an interoperability record for the remake, not an attempt to emulate
the Project Spark runtime.

## Container layer

- Files contain big-endian tagged chunks and end with a `LOOK` directory.
- The authored level is the `LEVL` chunk: a `BSPZ` header followed by zlib data.
- `DSTI` contains a UTF-16LE string table used for titles, dialogue, labels, and
  other authored text.

## Object stream

The decompressed `OBJS` stream contains 1,538 objects in Glade. Each top-level
object has this stable preamble:

```text
0d 10 <8-byte big-endian URID> 0c <container marker> <four-byte kind>
```

The observed top-level kinds are:

- `PROP` — asset-backed props and effects.
- `CHAR` — characters.
- `ASMB` — explicit assembly/group records.

Glade contains 1,390 `PROP`, 58 `CHAR`, and 90 `ASMB` records. Their total
matches the 1,538 serialized `GAMO` records exactly.

## Transforms

- `TRAN` is type `0x0b` followed by sixteen big-endian floats.
- `DTRAN` carries the same matrix representation on some assembly records.
- Translation is stored in matrix values 12–14.
- `SCAL` is type `0x02` followed by one big-endian float.

Ordinary object transforms can be local to an assembly. They must not all be
interpreted as world positions. `ASMB` records include `GRPD` and `COUN` fields.

Microsoft's built-in `champion_picker_assembly/objects.ass` provides an
independent control sample. It contains 14 `PROP` leaves and one `ASMB` whose
`COUN` is 14. The assembly marker occurs before the final leaf, proving that:

- `COUN` counts leaf objects, not serialized records.
- Assembly membership is a contiguous leaf run.
- The `ASMB` marker can close before or after its final member.

The extractor partitions grouped assemblies with an unassigned-leaf queue. A
`GRPD` assembly consumes the most recent `COUN` leaves immediately, or remains
pending until enough following leaves arrive. This rule resolves without an
underflow, collision, or unfinished group in all four Cloud Shifters files.

The extractor therefore assigns these confidence labels:

- `world_anchor` for grouped assembly roots.
- `resolved_group_leaf` for members composed with those roots.
- `unresolved_member_or_world` for remaining standalone or nested records.

The Glade stream resolves into 38 grouped roots and 354 assigned leaves. Of
those, 292 carry spatial transforms and are composed into the playable runtime
layout. The detailed manifest retains every matrix and byte offset so later work
can resolve remaining standalone and nested records without repeating discovery.
