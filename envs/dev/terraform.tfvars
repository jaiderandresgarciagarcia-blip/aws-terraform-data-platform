environment = "dev"

required_columns = [
  "VendorID",
  "tpep_pickup_datetime",
  "tpep_dropoff_datetime",
  "passenger_count",
  "trip_distance",
  "total_amount",
]

max_file_size_mb    = 50
lambda_memory_mb    = 128
log_retention_days  = 3
sfn_log_level       = "ALL"
force_destroy       = true # dev se destruye seguido
raw_expiration_days = 7
