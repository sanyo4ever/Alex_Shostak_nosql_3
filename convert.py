import csv
import os
from pathlib import Path


RAW_DIR = Path(os.getenv("MOVIELENS_RAW_DIR", "downloads/ml-1m"))
IMPORT_DIR = Path("import")


def convert_file(source: str, target: str, header: list[str], keep_columns: int | None = None) -> None:
    with (RAW_DIR / source).open(encoding="latin-1") as f_in, (
        IMPORT_DIR / target
    ).open("w", newline="", encoding="utf-8") as f_out:
        writer = csv.writer(f_out)
        writer.writerow(header)
        for line in f_in:
            parts = line.rstrip("\n").split("::")
            writer.writerow(parts[:keep_columns] if keep_columns else parts)


def main() -> None:
    IMPORT_DIR.mkdir(exist_ok=True)
    required = ["movies.dat", "ratings.dat", "users.dat"]
    missing = [name for name in required if not (RAW_DIR / name).exists()]
    if missing:
        raise FileNotFoundError(f"Missing MovieLens files in {RAW_DIR}: {', '.join(missing)}")

    convert_file("movies.dat", "movies.csv", ["movieId", "title", "genres"])
    convert_file("ratings.dat", "ratings.csv", ["userId", "movieId", "rating", "timestamp"])
    convert_file("users.dat", "users.csv", ["userId", "gender", "age", "occupation"], keep_columns=4)

    for csv_path in sorted(IMPORT_DIR.glob("*.csv")):
        row_count = sum(1 for _ in csv_path.open(encoding="utf-8")) - 1
        print(f"{csv_path}: {row_count} rows")


if __name__ == "__main__":
    main()
