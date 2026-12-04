# aws-terraform-data-platform

[![CI](https://github.com/jaiderandresgarciagarcia-blip/aws-terraform-data-platform/actions/workflows/ci.yml/badge.svg)](https://github.com/jaiderandresgarciagarcia-blip/aws-terraform-data-platform/actions/workflows/ci.yml)

Base de Terraform reutilizable para plataformas de datos en AWS: módulos para **S3**, **Lambda**, **IAM de mínimo privilegio** y **Step Functions**, con **estado remoto en S3 y bloqueo con DynamoDB**, y ambientes **dev**, **qa** y **prod** separados.

Para probar los módulos de punta a punta, el repo despliega un flujo pequeño: una máquina de estados valida un CSV que llega al bucket `raw` y, si es válido, lo copia al bucket `processed`.

> Proyecto 1 de una serie de portafolio de Data Engineering en AWS. Usa solo datos públicos o de ejemplo.

## Qué demuestra

- **IaC con módulos**: cada servicio es un módulo con variables validadas, salidas y valores seguros por defecto.
- **Estado remoto**: estado en S3 (versionado y cifrado) con bloqueo en DynamoDB, creado con un `bootstrap` separado.
- **Ambientes dev/qa/prod**: una carpeta por ambiente, cada una con su propio estado y sus `tfvars`.
- **Flujo de ramas**: `feature/*` → `dev` → `qa` → `main` con Pull Requests, CI en cada PR y ramas protegidas.
- **Mínimo privilegio**: cada rol de IAM recibe solo las acciones y los ARN que necesita. El módulo rechaza políticas con acción `"*"`.
- **Orquestación con manejo de errores**: Step Functions con `Retry` (backoff exponencial), `Catch` y estados `Fail` explícitos.
- **Calidad**: pruebas con `pytest` + `moto` y CI en GitHub Actions con `terraform fmt` y `terraform validate`.

## Arquitectura

```mermaid
flowchart LR
    subgraph bootstrap["bootstrap (una vez por cuenta)"]
        TS[(S3<br/>tfstate)]
        TL[(DynamoDB<br/>tflock)]
        BU[AWS Budgets<br/>alerta mensual]
    end

    subgraph env["envs/dev · envs/qa · envs/prod"]
        RAW[(S3 raw)]
        SFN{{Step Functions<br/>csv-pipeline}}
        V[Lambda<br/>validate-csv]
        M[Lambda<br/>move-object]
        PROC[(S3 processed<br/>validated/)]
        CW[CloudWatch Logs]
    end

    U([Usuario / CLI]) -- "start-execution<br/>{bucket, key}" --> SFN
    SFN -- 1. invoca --> V
    V -- GetObject --> RAW
    SFN -- "2. si valid = true" --> M
    M -- CopyObject --> PROC
    RAW -. lee .-> M
    V & M & SFN -.-> CW
    env -. estado .-> TS
    env -. bloqueo .-> TL
```

Flujo de la máquina de estados:

```mermaid
stateDiagram-v2
    [*] --> ValidateCsv
    ValidateCsv --> IsValid
    ValidateCsv --> PipelineFailed: error tras 3 reintentos
    IsValid --> MoveToProcessed: valid = true
    IsValid --> InvalidFile: valid = false
    MoveToProcessed --> [*]
    MoveToProcessed --> PipelineFailed: error tras 3 reintentos
    InvalidFile --> [*]
    PipelineFailed --> [*]
```

## Estructura

```
.
├── bootstrap/               # Bucket de estado, tabla de bloqueo y presupuesto (estado local)
├── envs/
│   ├── dev/                 # Raíz de dev: backend parcial + tfvars de dev
│   ├── qa/                  # Raíz de qa (calidad): mismos límites que prod
│   └── prod/                # Raíz de prod: backend parcial + tfvars de prod
├── modules/
│   ├── s3_bucket/           # Bucket privado, cifrado, versionado, solo TLS, lifecycle
│   ├── iam_role/            # Rol con trust policy y política inline de mínimo privilegio
│   ├── lambda_function/     # Empaquetado zip, log group con retención y rol propio
│   ├── step_function/       # Máquina de estados con logs y permiso solo a sus Lambdas
│   └── csv_pipeline/        # Composición de los módulos anteriores (el flujo de ejemplo)
├── src/lambdas/             # Código Python de las Lambdas
├── tests/                   # pytest + moto (sin tocar AWS)
└── data/                    # CSV de ejemplo (válido e inválido)
```

## Módulos

| Módulo | Qué crea | Valores por defecto seguros |
|---|---|---|
| `s3_bucket` | Bucket, bloqueo público, ownership, versionado, cifrado, lifecycle, política | Público bloqueado, ACLs desactivadas, SSE-S3, solo HTTPS, limpia versiones viejas y multipart incompletos |
| `iam_role` | Rol + política inline | Trust solo a servicios `*.amazonaws.com`; rechaza acción `"*"` |
| `lambda_function` | Zip, log group, rol, función | arm64 (más barata), retención de logs, permiso de logs solo a su log group |
| `step_function` | Log group, rol, máquina de estados | Solo puede invocar las Lambdas que se le pasan; logs en nivel `ERROR` |
| `csv_pipeline` | 2 buckets, 2 Lambdas, 1 máquina de estados | Nombres con ID de cuenta para que sean únicos |

## Decisiones técnicas

| Decisión | Alternativas | Por qué |
|---|---|---|
| Una carpeta por ambiente (`envs/dev`, `envs/qa`, `envs/prod`) | Workspaces, Terragrunt | Cada ambiente tiene estado, backend y variables explícitos; un `apply` en dev no puede tocar qa ni prod por error. |
| Bloqueo con DynamoDB | `use_lockfile` de S3 (Terraform ≥ 1.10) | Es el patrón más extendido en empresas. Terraform ya marca `dynamodb_table` como obsoleto a favor de `use_lockfile`; cambiarlo es una línea en `backend.hcl`. |
| Backend parcial (`backend "s3" {}` + `backend.hcl`) | Valores fijos en el código | El ID de la cuenta no queda en el repo y el mismo código sirve en otra cuenta. |
| Composición en `modules/csv_pipeline` | Repetir recursos en cada ambiente | dev, qa y prod usan exactamente el mismo código; solo cambian los `tfvars`. |
| Lambdas en arm64 | x86_64 | Cerca de 20 % más barato por GB-segundo. |
| Un CSV inválido devuelve `valid: false` en vez de lanzar excepción | Lanzar error | Separa errores de negocio (estado `InvalidFile`) de errores técnicos (reintentos + `PipelineFailed`). |

### Diferencias entre ambientes

| Variable | dev | qa | prod |
|---|---|---|---|
| `force_destroy` | `true` | `true` | `false` (protege los datos) |
| `max_file_size_mb` | 50 | 200 | 200 |
| `lambda_memory_mb` | 128 | 256 | 256 |
| `log_retention_days` | 3 | 7 | 30 |
| `sfn_log_level` | `ALL` | `ALL` | `ERROR` |
| `raw_expiration_days` | 7 | 7 | 30 |

qa usa los mismos límites y memoria que prod para probar en condiciones reales, pero se puede destruir completo entre ciclos de pruebas.

## Flujo de ramas

```mermaid
gitGraph
    commit id: "chore: estructura inicial"
    branch dev
    branch qa
    checkout dev
    branch feature-x
    commit id: "feat: ..."
    commit id: "test: ..."
    checkout dev
    merge feature-x id: "PR feature → dev"
    checkout qa
    merge dev id: "PR dev → qa"
    checkout main
    merge qa id: "PR qa → main" tag: "v1.0.0"
```

| Rama | Ambiente | Cómo llega el código | Protección |
|---|---|---|---|
| `feature/*`, `docs/*` | — | Commits del desarrollador | — |
| `dev` | `envs/dev` | PR desde `feature/*` | CI debe pasar |
| `qa` | `envs/qa` | PR de promoción desde `dev` | PR obligatorio + CI en verde |
| `main` | `envs/prod` | PR de promoción desde `qa` + tag de versión | PR obligatorio + CI en verde |

- Los mensajes siguen [Conventional Commits](https://www.conventionalcommits.org/es/) (`feat`, `fix`, `test`, `ci`, `docs`, `chore`).
- Los PR se fusionan con *merge commit* (no squash) para que `dev`, `qa` y `main` compartan la misma historia y cada promoción sea un avance limpio.
- Cada versión en `main` lleva un tag semántico (`v1.0.0`) y un release en GitHub.

## Cómo correrlo

### Requisitos

- Terraform ≥ 1.10 (probado con 1.17)
- AWS CLI v2 con un perfil configurado (`aws configure`)
- Python 3.12 para las pruebas

### 1. Bootstrap (una sola vez)

```bash
cd bootstrap
cp terraform.tfvars.example terraform.tfvars   # pon tu correo para las alertas
terraform init
terraform apply
terraform output -raw backend_hcl
```

### 2. Desplegar dev

```bash
cd ../envs/dev
cp backend.hcl.example backend.hcl             # pega los valores del paso anterior
terraform init -backend-config=backend.hcl
terraform plan -out=tfplan
terraform apply tfplan
```

### 3. Probar el flujo

```bash
RAW=$(terraform output -raw raw_bucket)
SFN=$(terraform output -raw state_machine_arn)

aws s3 cp ../../data/sample_trips.csv s3://$RAW/trips/sample_trips.csv
aws stepfunctions start-execution --state-machine-arn $SFN \
  --input "{\"bucket\":\"$RAW\",\"key\":\"trips/sample_trips.csv\"}"

# Caso inválido: termina en el estado InvalidFile
aws s3 cp ../../data/bad_trips.csv s3://$RAW/trips/bad_trips.csv
aws stepfunctions start-execution --state-machine-arn $SFN \
  --input "{\"bucket\":\"$RAW\",\"key\":\"trips/bad_trips.csv\"}"
```

Para qa y prod es igual, en `envs/qa` o `envs/prod` y con su propia `key` en `backend.hcl`.

## Pruebas

```bash
python -m venv .venv && source .venv/bin/activate   # Windows: .venv\Scripts\activate
pip install -r requirements-dev.txt
pytest -v
```

| Archivo | Qué prueba |
|---|---|
| `test_validate_csv.py` | CSV válido, columnas faltantes, filas incompletas, extensión, tamaño, archivo vacío, BOM, objeto inexistente |
| `test_move_object.py` | Copia al prefijo `validated/`, conserva el original, construcción de la key de destino |
| `test_state_machine_definition.py` | La definición ASL es JSON válido, todos los estados son alcanzables, cada `Task` tiene `Retry` y `Catch` |

El CI (`.github/workflows/ci.yml`) corre `pytest` y `terraform fmt -check` + `terraform validate` en `bootstrap`, `envs/dev`, `envs/qa` y `envs/prod` en cada push y pull request hacia `dev`, `qa` y `main`.

## Costos

Todo cabe en la capa gratuita de AWS con un uso de prueba:

| Servicio | Uso de prueba | Capa gratuita |
|---|---|---|
| Lambda | Unas pocas invocaciones de 128 MB | 1 M invocaciones/mes (siempre gratis) |
| Step Functions (Standard) | ~5 transiciones por ejecución | 4.000 transiciones/mes (siempre gratis) |
| S3 | KB de datos y estado | 5 GB (12 meses) |
| DynamoDB (on-demand) | Unas lecturas/escrituras por `apply` | 25 GB de almacenamiento (siempre gratis) |
| CloudWatch Logs | Pocos KB | 5 GB/mes |
| AWS Budgets | 1 presupuesto | Los primeros 2 son gratis |

El `bootstrap` crea un presupuesto mensual (5 USD por defecto) que avisa por correo al 80 % del gasto real y al 100 % del gasto proyectado.

## Resultados

> Pendiente: completar con los números del primer despliegue.

| Métrica | dev |
|---|---|
| Recursos creados (`terraform apply`) | — |
| Tiempo de `apply` desde cero | — |
| Tiempo de `destroy` | — |
| Duración de una ejecución de Step Functions (CSV de ejemplo) | — |
| Costo del mes (Cost Explorer) | — |

## Destruir todo

Destruye en orden inverso: primero los ambientes, al final el bootstrap.

```bash
# 1. Ambientes
cd envs/dev  && terraform destroy
cd ../qa     && terraform destroy
cd ../prod   && terraform destroy   # prod tiene force_destroy = false: vacía antes los buckets
                                     # aws s3 rm s3://<bucket> --recursive  (y sus versiones)

# 2. Bootstrap: permite borrar el bucket de estado con sus versiones
cd ../../bootstrap
terraform apply -var="force_destroy=true"
terraform destroy -var="force_destroy=true"
```

Después revisa en la consola que no queden log groups `/aws/lambda/tfdp-*` ni `/aws/vendedlogs/states/tfdp-*`.

---

## English summary

Reusable Terraform base for AWS data platforms: modules for S3, Lambda, least-privilege IAM and Step Functions, remote state in S3 with DynamoDB locking, and separate `dev`/`qa`/`prod` environment folders, promoted through `feature/*` → `dev` → `qa` → `main` pull requests with protected branches. A small demo pipeline (Step Functions → validate CSV Lambda → copy to processed bucket) exercises every module. Includes `pytest` + `moto` tests, a GitHub Actions workflow running `terraform fmt`/`validate`, an AWS Budgets alert, and documented teardown.

## Licencia

[MIT](LICENSE)
