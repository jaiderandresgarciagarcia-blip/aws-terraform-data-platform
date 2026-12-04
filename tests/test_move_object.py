import boto3
import pytest
from moto import mock_aws

import move_object


@pytest.fixture
def s3(monkeypatch):
    monkeypatch.setenv("DEST_BUCKET", "processed")
    monkeypatch.setenv("DEST_PREFIX", "validated/")
    with mock_aws():
        client = boto3.client("s3", region_name="us-east-1")
        client.create_bucket(Bucket="raw")
        client.create_bucket(Bucket="processed")
        yield client


def test_copia_al_prefijo_destino(s3):
    s3.put_object(Bucket="raw", Key="trips/2024/sample.csv", Body=b"a,b\n1,2\n")

    result = move_object.handler({"bucket": "raw", "key": "trips/2024/sample.csv", "result": {}})

    assert result["destination"] == "s3://processed/validated/trips/2024/sample.csv"
    copied = s3.get_object(Bucket="processed", Key="validated/trips/2024/sample.csv")
    assert copied["Body"].read() == b"a,b\n1,2\n"
    # El original se conserva en raw.
    s3.head_object(Bucket="raw", Key="trips/2024/sample.csv")


@pytest.mark.parametrize(
    "key, prefix, expected",
    [
        ("a.csv", "validated/", "validated/a.csv"),
        ("/a.csv", "validated", "validated/a.csv"),
        ("x/a.csv", "", "x/a.csv"),
    ],
)
def test_destination_key(key, prefix, expected):
    assert move_object.destination_key(key, prefix) == expected
