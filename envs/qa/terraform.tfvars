environment = "qa"

required_columns = [
  "VendorID",
  "tpep_pickup_datetime",
  "tpep_dropoff_datetime",
  "passenger_count",
  "trip_distance",
  "total_amount",
]

# Igual que prod en límites y memoria, para probar con condiciones reales,
# pero se puede destruir completo entre ciclos de pruebas.
max_file_size_mb    = 200
lambda_memory_mb    = 256
log_retention_days  = 7
sfn_log_level       = "ALL"
force_destroy       = true
raw_expiration_days = 7
