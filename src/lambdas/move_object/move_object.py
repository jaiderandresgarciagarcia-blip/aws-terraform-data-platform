"""Copia un objeto validado del bucket raw al bucket processed.

Entrada (desde Step Functions): {"bucket": "...", "key": "...", ...}
Salida: {"source": "s3://...", "destination": "s3://...", "etag": "..."}

Solo copia (no borra el original): raw queda como fuente de verdad y su
lifecycle se encarga de expirarlo.
"""

import logging
import os

import boto3

logger = logging.getLogger()
logger.setLevel(logging.INFO)


def destination_key(key: str, prefix: str) -> str:
    prefix = prefix.strip("/")
    return f"{prefix}/{key.lstrip('/')}" if prefix else key.lstrip("/")


def handler(event, context=None):
    source_bucket = event["bucket"]
    key = event["key"]
    dest_bucket = os.environ["DEST_BUCKET"]
    dest_key = destination_key(key, os.environ.get("DEST_PREFIX", ""))

    s3 = boto3.client("s3")
    response = s3.copy_object(
        Bucket=dest_bucket,
        Key=dest_key,
        CopySource={"Bucket": source_bucket, "Key": key},
    )

    logger.info("Copiado s3://%s/%s -> s3://%s/%s", source_bucket, key, dest_bucket, dest_key)
    return {
        "source": f"s3://{source_bucket}/{key}",
        "destination": f"s3://{dest_bucket}/{dest_key}",
        "etag": response["CopyObjectResult"]["ETag"].strip('"'),
    }
