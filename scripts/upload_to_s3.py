"""Upload local parquet data files to S3 with partitioned prefix structure.

Reads parquet files from data/ and uploads them to the configured S3 bucket
using the pattern: s3://<raw-bucket>/<source>/<dataset>/dt=YYYY-MM-DD/filename.parquet

Bucket name is read from the S3_BUCKET environment variable.
"""

import os
from datetime import date
from typing import List

import boto3
from botocore.exceptions import ClientError

DATA_DIR: str = "data"
S3_BUCKET: str = os.environ.get("S3_BUCKET", "raw-philgeps-data")
SOURCE_NAME: str = "philgeps"


def build_s3_key(source: str, dataset: str, dt: str, filename: str) -> str:
    """Build an S3 key following the partitioned prefix structure.

    Returns a key in the format:
        <source>/<dataset>/dt=YYYY-MM-DD/<filename>
    """
    return f"{source}/{dataset}/dt={dt}/{filename}"


def upload_parquet(file_path: str, bucket: str, key: str) -> None:
    """Upload a parquet file to S3."""
    s3 = boto3.client("s3")
    try:
        s3.upload_file(file_path, bucket, key)
        print(f"Uploaded {file_path} -> s3://{bucket}/{key}")
    except ClientError as e:
        print(f"S3 upload failed for {file_path}: {e}")
        raise


def list_parquet_files(directory: str) -> List[str]:
    """Return sorted list of .parquet files in the given directory."""
    return sorted(
        f for f in os.listdir(directory) if f.endswith(".parquet")
    )


def derive_dataset(filename: str) -> str:
    """Derive dataset name from a parquet filename.

    Example: awardees.parquet -> awardees
    """
    return os.path.splitext(filename)[0]


def main() -> None:
    today = date.today().isoformat()
    parquet_files: List[str] = list_parquet_files(DATA_DIR)
    if not parquet_files:
        print(f"No parquet files found in {DATA_DIR}/")
        return

    for filename in parquet_files:
        dataset = derive_dataset(filename)
        file_path: str = os.path.join(DATA_DIR, filename)
        key: str = build_s3_key(SOURCE_NAME, dataset, today, filename)
        upload_parquet(file_path, S3_BUCKET, key)


if __name__ == "__main__":
    main()