import unittest
from pathlib import Path

import pandas as pd

from src.ingestion import filter_monthly_trip_dates


class MonthlyTripDateFilterTests(unittest.TestCase):
    def assert_filter_result(self, filename, trips, expected):
        df = pd.DataFrame(
            {
                "tpep_pickup_datetime": [pickup for pickup, _ in trips],
                "tpep_dropoff_datetime": [dropoff for _, dropoff in trips],
            }
        )

        accepted, rejected_count = filter_monthly_trip_dates(
            df, Path(filename)
        )

        self.assertEqual(
            accepted.index.tolist(),
            [index for index, is_allowed in enumerate(expected) if is_allowed],
        )
        self.assertEqual(rejected_count, expected.count(False))

    def test_march_2026_month_and_boundary_rules(self):
        trips = [
            ("2026-03-10 10:00:00", "2026-03-12 11:00:00"),
            ("2026-02-28 23:58:00", "2026-03-01 00:15:00"),
            ("2026-03-31 23:58:00", "2026-04-01 00:15:00"),
            ("2026-02-27 23:58:00", "2026-03-01 00:15:00"),
            ("2026-02-28 23:58:00", "2026-03-02 00:15:00"),
            ("2026-03-30 23:58:00", "2026-04-01 00:15:00"),
            ("2026-03-31 23:58:00", "2026-04-02 00:15:00"),
            ("2026-04-02 10:00:00", "2026-04-03 11:00:00"),
        ]

        self.assert_filter_result(
            "yellow_tripdata_2026-03.parquet",
            trips,
            [True, True, True, False, False, False, False, False],
        )

    def test_january_file_year_transition(self):
        trips = [
            ("2025-12-31 23:59:00", "2026-01-01 00:05:00"),
            ("2026-01-31 23:59:00", "2026-02-01 00:05:00"),
            ("2025-12-30 23:59:00", "2026-01-01 00:05:00"),
            ("2026-01-31 23:59:00", "2026-02-02 00:05:00"),
        ]

        self.assert_filter_result(
            "yellow_tripdata_2026-01.parquet",
            trips,
            [True, True, False, False],
        )

    def test_february_leap_year(self):
        trips = [
            ("2024-01-31 23:59:00", "2024-02-01 00:05:00"),
            ("2024-02-29 23:59:00", "2024-03-01 00:05:00"),
            ("2024-02-28 23:59:00", "2024-03-01 00:05:00"),
        ]

        self.assert_filter_result(
            "yellow_tripdata_2024-02.parquet",
            trips,
            [True, True, False],
        )


if __name__ == "__main__":
    unittest.main()
