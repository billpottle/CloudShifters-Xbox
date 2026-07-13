from __future__ import annotations

import importlib.util
import sys
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location(
    "project_spark_extract", ROOT / "tools" / "project_spark_extract.py"
)
assert SPEC and SPEC.loader
MODULE = importlib.util.module_from_spec(SPEC)
sys.modules[SPEC.name] = MODULE
SPEC.loader.exec_module(MODULE)


class ProjectSparkExtractTests(unittest.TestCase):
    EXPECTED = {
        "182738051.lvl": ("Cloud Shifters - GLADE", 16_382_354, 1_538, 38, 354, 292),
        "152759218.lvl": (
            "Cloud Shifters - GLADE HIGH SCHOOL",
            23_570_602,
            809,
            2,
            18,
            7,
        ),
        "153744148.lvl": (
            "Cloud Shifters - GLADE ATTACKED",
            14_252_294,
            1_382,
            31,
            295,
            225,
        ),
        "154329093.lvl": (
            "Cloud Shifters - TIBERIUS'S LAIR",
            15_308_238,
            966,
            31,
            526,
            470,
        ),
    }

    def test_real_levels_are_structured_and_decompress(self) -> None:
        placement_total = 0
        for filename, expected in self.EXPECTED.items():
            with self.subTest(filename=filename):
                (
                    title,
                    raw_size,
                    object_count,
                    group_count,
                    member_count,
                    resolved_count,
                ) = expected
                result = MODULE.extract_level(ROOT / filename, {})
                self.assertEqual(title, result["title"].strip())
                self.assertEqual(raw_size, result["decompressed_level_size"])
                self.assertEqual(
                    object_count,
                    result["serialized_counts"]["probable_game_objects"],
                )
                self.assertEqual(object_count, result["object_record_summary"]["count"])
                self.assertGreater(result["object_record_summary"]["kinds"]["ASMB"], 0)
                self.assertEqual(group_count, result["group_resolution_summary"]["group_count"])
                self.assertEqual(
                    member_count,
                    result["group_resolution_summary"]["member_count"],
                )
                self.assertEqual(
                    resolved_count,
                    result["group_resolution_summary"]["placement_count"],
                )
                self.assertEqual([], result["group_resolution_summary"]["warnings"])
                self.assertEqual("LOOK", result["chunks"][-1]["tag"])
                self.assertGreater(result["authored_string_count"], 400)
                placement_count = result["placement_candidate_summary"]["count"]
                self.assertGreater(placement_count, 100)
                placement_total += placement_count

        self.assertGreater(placement_total, 2_000)


if __name__ == "__main__":
    unittest.main()
