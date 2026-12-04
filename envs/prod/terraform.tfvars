environment = "prod"

required_columns = [
  "VendorID",
  "tpep_pickup_datetime",
  "tpep_dropoff_datetime",
  "passenger_count",
  "trip_distance",
  "total_amount",
]

max_file_size_mb    = 200
lambda_memory_mb    = 256
log_retention_days  = 30
sfn_log_level       = "ERROR"
force_destroy       = false # protege los datos: hay que vaciar los buckets antes de destruir
raw_expiration_days = 30
