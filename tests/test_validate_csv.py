import boto3
import pytest
from moto import mock_aws

import validate_csv

REQUIRED = "VendorID,tpep_pickup_datetime,tpep_dropoff_datetime,passenger_count,trip_distance,total_amount"


@pytest.fixture
def s3(monkeypatch):
    monkeypatch.setenv("REQUIRED_COLUMNS", REQUIRED)
    monkeypatch.setenv("MAX_FILE_SIZE_BYTES", "1048576")
    with mock_aws():
        client = boto3.client("s3", region_name="us-east-1")
        client.create_bucket(Bucket="raw")
        yield client


def test_archivo_valido(s3, data_dir):
    s3.put_object(Bucket="raw", Key="trips/sample.csv", Body=(data_dir / "sample_trips.csv").read_bytes())

    result = validate_csv.handler({"bucket": "raw", "key": "trips/sample.csv"})

    assert result["valid"] is True
    assert result["rows"] == 5
    assert result["errors"] == []


def test_faltan_columnas_y_fila_incompleta(s3, data_dir):
    s3.put_object(Bucket="raw", Key="bad.csv", Body=(data_dir / "bad_trips.csv").read_bytes())

    result = validate_csv.handler({"bucket": "raw", "key": "bad.csv"})

    assert result["valid"] is False
    assert any("Faltan columnas" in e for e in result["errors"])
    assert any("Línea 3" in e for e in result["errors"])


def test_extension_invalida(s3):
    result = validate_csv.handler({"bucket": "raw", "key": "datos.json"})
    assert result["valid"] is False
    assert "extensión" in result["errors"][0]


def test_archivo_demasiado_grande(s3, monkeypatch):
    monkeypatch.setenv("MAX_FILE_SIZE_BYTES", "10")
    s3.put_object(Bucket="raw", Key="big.csv", Body=b"a,b\n1,2\n3,4\n")

    result = validate_csv.handler({"bucket": "raw", "key": "big.csv"})

    assert result["valid"] is False
    assert "supera el máximo" in result["errors"][0]


def test_objeto_inexistente_lanza_error(s3):
    # Error técnico: debe propagarse para que Step Functions lo capture.
    with pytest.raises(s3.exceptions.NoSuchKey):
        validate_csv.handler({"bucket": "raw", "key": "no-existe.csv"})


@pytest.mark.parametrize(
    "content, expected_error",
    [
        ("", "vacío"),
        ("VendorID\n", "no tiene filas"),
    ],
)
def test_validate_lines_casos_borde(content, expected_error):
    result = validate_csv.validate_lines(content.splitlines(), ["VendorID"])
    assert result["valid"] is False
    assert expected_error in result["errors"][0]


def test_encabezado_con_bom():
    result = validate_csv.validate_lines(["﻿VendorID,x", "1,2"], ["VendorID"])
    assert result["valid"] is True
