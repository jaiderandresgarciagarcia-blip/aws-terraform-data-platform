"""Valida un CSV en S3: extensión, tamaño, encabezado y número de columnas por fila.

Entrada (desde Step Functions): {"bucket": "...", "key": "..."}
Salida: {"valid": bool, "rows": int, "columns": [...], "errors": [...]}

Un archivo inválido NO lanza excepción: devuelve valid=False para que la máquina
de estados decida (estado Choice). Las excepciones quedan para errores técnicos
(S3 caído, permisos), que Step Functions reintenta o captura.
"""

import csv
import io
import logging
import os

import boto3

logger = logging.getLogger()
logger.setLevel(logging.INFO)

MAX_ERRORS = 20


def _config() -> tuple[list[str], int]:
    required = [c.strip() for c in os.environ.get("REQUIRED_COLUMNS", "").split(",") if c.strip()]
    max_size = int(os.environ.get("MAX_FILE_SIZE_BYTES", str(50 * 1024 * 1024)))
    return required, max_size


def validate_lines(lines, required_columns: list[str]) -> dict:
    """Valida el contenido ya leído. Separado de S3 para poder probarlo sin AWS."""
    errors: list[str] = []
    reader = csv.reader(lines)

    header = next(reader, None)
    if not header:
        return {"valid": False, "rows": 0, "columns": [], "errors": ["El archivo está vacío"]}

    header = [h.strip().lstrip("﻿") for h in header]
    missing = [c for c in required_columns if c not in header]
    if missing:
        errors.append(f"Faltan columnas: {', '.join(missing)}")

    rows = 0
    for line_number, row in enumerate(reader, start=2):
        if not row:
            continue
        rows += 1
        if len(row) != len(header) and len(errors) < MAX_ERRORS:
            errors.append(f"Línea {line_number}: {len(row)} columnas, se esperaban {len(header)}")

    if rows == 0:
        errors.append("El archivo no tiene filas de datos")

    return {"valid": not errors, "rows": rows, "columns": header, "errors": errors}


def handler(event, context=None):
    bucket = event["bucket"]
    key = event["key"]
    required_columns, max_size = _config()
    logger.info("Validando s3://%s/%s", bucket, key)

    if not key.lower().endswith(".csv"):
        return {"valid": False, "rows": 0, "columns": [], "errors": ["La extensión debe ser .csv"]}

    s3 = boto3.client("s3")
    obj = s3.get_object(Bucket=bucket, Key=key)

    size = obj["ContentLength"]
    if size > max_size:
        obj["Body"].close()
        return {
            "valid": False,
            "rows": 0,
            "columns": [],
            "errors": [f"Tamaño {size} bytes supera el máximo de {max_size} bytes"],
        }

    # Lectura en streaming: no carga todo el archivo en memoria.
    text = io.TextIOWrapper(obj["Body"], encoding="utf-8", newline="")
    result = validate_lines(text, required_columns)
    result["size_bytes"] = size
    logger.info("Resultado: valid=%s rows=%s errors=%s", result["valid"], result["rows"], len(result["errors"]))
    return result
