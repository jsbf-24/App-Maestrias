# Base de Datos — Plataforma de Cursos Preparatorios de Maestrías

Esta carpeta contiene los scripts SQL para **PostgreSQL 16+** alineados con `app/models.py` y `docker-compose.yml`:

- `schema.sql`: definición de las 11 tablas del modelo relacional (`users`, `programs`, `calls`, `prep_courses`, `activities`, `enrollments`, `evidence_submissions`, `follow_ups`, `alert_dispatches`, `notification_logs`, `audit_logs`).
- `datosUso.sql`: datos de uso realistas con **37 usuarios** (4 base + 5 nombrados + 28 postulantes adicionales = **31 postulantes totales**, es decir, Ana Pérez + 30 postulantes agregados), **3 programas de maestría**, **3 convocatorias**, **4 cursos preparatorios**, **12 actividades**, **31 inscripciones**, evidencias, seguimientos, alertas históricas, notificaciones y auditoría.

---

## 1. ¿Cómo funciona la base de datos en el proyecto?

Al revisar el código de la aplicación (`app/config.py`, `app/database.py`, `app/security.py`, `app/main.py` y `docker-compose.yml`):

1. **Motor de base de datos (`app/config.py` y `docker-compose.yml`)**:
   - En **Docker** (`docker-compose.yml`), la API usa **PostgreSQL 16** (`postgres:16-alpine`) con contenedor `prep_courses_db`, usuario `admin`, contraseña `adminpassword` y base de datos `prep_courses`.
   - En el arranque inicial de Docker (cuando el volumen `pgdata` está vacío), PostgreSQL ejecuta automáticamente en orden alfabético:
     1. `db/schema.sql` (`/docker-entrypoint-initdb.d/01_schema.sql`)
     2. `db/datosUso.sql` (`/docker-entrypoint-initdb.d/02_datosUso.sql`)
   - Además, el contenedor `db` cuenta con un `healthcheck` (`pg_isready -h localhost`) para que la API (`prep_courses_api`) espere a que ambos scripts terminen antes de iniciar.
   - En ejecución local sin Docker, si no se define `DATABASE_URL`, la aplicación usa por defecto SQLite (`sqlite:///./prep_courses.db`). **Importante:** tanto `schema.sql` como `datosUso.sql` están escritos para **PostgreSQL** (`SERIAL`, `pgcrypto`, `TRUNCATE ... RESTART IDENTITY CASCADE`, `setval`). Para usarlos con el backend local, configura `DATABASE_URL=postgresql://admin:adminpassword@localhost:5432/prep_courses` en tu `.env` o ejecuta el stack con Docker Compose.
2. **Seed automático de FastAPI (`seed_initial_data()` en `app/main.py`)**:
   - Al iniciar la API (`@app.on_event("startup")`), si la tabla `users` está vacía (`count() == 0`), FastAPI crea automáticamente solo los 4 usuarios base y 1 inscripción de ejemplo.
   - Si ejecutas `datosUso.sql` **después** de que la API haya arrancado, no hay problema: el script limpia las tablas mediante `TRUNCATE ... RESTART IDENTITY CASCADE` dentro de una transacción (`BEGIN ... COMMIT`) y vuelve a insertar todos los datos (manteniendo a los 4 usuarios base) y sincroniza las secuencias `SERIAL` con `setval(...)` para que nuevos registros desde la web (`/auth/register`, programas, evidencias, seguimientos) no generen colisiones de ID.
   - Si ejecutas `datosUso.sql` **antes** de que arranque la API, `seed_initial_data()` detectará que ya existen usuarios y omitirá el seed mínimo.
3. **Autenticación y contraseñas (`app/security.py`)**:
   - El login (`POST /auth/login`) normaliza el correo a minúsculas y verifica la contraseña con **`passlib[bcrypt]`** (`bcrypt==4.1.3`).
   - Por esta razón, `datosUso.sql` habilita la extensión nativa **`pgcrypto`** de PostgreSQL y cifra cada contraseña con `crypt('<clave>', gen_salt('bf', 10))`, generando hashes bcrypt reales compatibles con `verify_password()`.
4. **Cálculo de avance, riesgo y alertas (`app/main.py` y `app/services/risk_engine.py`)**:
   - Las fechas de convocatorias y actividades usan `CURRENT_DATE` (fechas relativas) para que, sin importar el día en que ejecutes `datosUso.sql`, existan actividades vencidas (riesgo `high`) y actividades con vencimientos exactos en **1, 3, 5, 10 y 15 días**, permitiendo probar el botón **"Ejecutar Alertas (15/10/5/3/1)"** (`POST /alerts/run`) de inmediato.
   - El porcentaje `progress_pct`, el nivel `risk` (`low`, `medium`, `high`) y el `status` (`active`, `approved`, `at_risk`) de las 31 inscripciones están calculados de forma coherente con `recalculate_enrollment()` y `evaluate_risk()`.

---

## 2. Cómo ejecutar `datosUso.sql`

### Opción A: Carga automática al levantar Docker Compose — *Recomendada*

Al estar montados `01_schema.sql` y `02_datosUso.sql` en `docker-compose.yml`, los 37 usuarios y todos los datos se crean **automáticamente** la primera vez que se inicializa el volumen `pgdata`:

```powershell
# Desde la carpeta plataforma_cursos_preparatorios_final
docker compose up -d --build
```

> **Si ya habías levantado el contenedor anteriormente:** el volumen `pgdata` ya existe y PostgreSQL omite `/docker-entrypoint-initdb.d/`. Para reiniciar la base desde cero y disparar la carga automática, ejecuta:
> ```powershell
> docker compose down -v
> docker compose up -d --build
> ```

### Opción B: Recargar `datosUso.sql` manualmente en un contenedor ya activo

Si no quieres borrar el volumen con `down -v` y solo deseas recargar los datos en caliente:

**Windows (PowerShell):**
```powershell
Get-Content .\db\datosUso.sql -Raw -Encoding UTF8 | docker exec -i prep_courses_db psql -U admin -d prep_courses
```

**Linux / macOS / Git Bash:**
```bash
docker exec -i prep_courses_db psql -U admin -d prep_courses < db/datosUso.sql
```

### Opción C: Con PostgreSQL local instalado (`psql`)

Asegúrate de tener creada la base de datos `prep_courses` y el usuario configurado en tu variable `DATABASE_URL`:

```powershell
psql -h localhost -p 5432 -U admin -d prep_courses -f .\db\schema.sql
psql -h localhost -p 5432 -U admin -d prep_courses -f .\db\datosUso.sql
```

### Verificación rápida tras la ejecución

Comprueba la cantidad de registros cargados ejecutando:

```powershell
docker exec -i prep_courses_db psql -U admin -d prep_courses -c "SELECT role, COUNT(*) FROM users GROUP BY role ORDER BY role;"
```

Resultado esperado:

| `role` | `count` |
|---|---|
| `admin` | 2 |
| `applicant` | 31 *(Ana Pérez + 30 postulantes agregados)* |
| `coordinator` | 2 |
| `tutor` | 2 |

También puedes verificar las inscripciones y su distribución de riesgo:

```powershell
docker exec -i prep_courses_db psql -U admin -d prep_courses -c "SELECT status, risk, COUNT(*) FROM enrollments GROUP BY status, risk ORDER BY status, risk;"
```

---

## 3. Usuarios registrados en `datosUso.sql`

### 3.1. Usuarios base del sistema (mantenidos)

| ID | Rol | Nombre | Correo | Contraseña |
|---|---|---|---|---|
| 1 | Administrador (`admin`) | Administrador General | `admin@uide.edu.ec` | `Admin123!` |
| 2 | Coordinador de Programa (`coordinator`) | Coordinador de Maestría | `coordinador@uide.edu.ec` | `Coord123!` |
| 3 | Tutor (`tutor`) | Carlos Gómez | `tutor@uide.edu.ec` | `Tutor123!` |
| 4 | Postulante (`applicant`) | Ana Pérez | `postulante@uide.edu.ec` | `Postulante123!` |

### 3.2. Usuarios nombrados del equipo

| ID | Rol | Nombre | Correo | Contraseña | Observación |
|---|---|---|---|---|---|
| 5 | Administrador (`admin`) | Juan Baez | `juan.baez@uide.edu.ec` | `Juan123!` | Acceso completo al sistema y auditoría |
| 6 | Coordinador de Programa (`coordinator`) | Anthony Romo | `anthony.romo@uide.edu.ec` | `Anthony123!` | Coordinador de `MCN-2026` y `MCB-2026` |
| 7 | Tutor (`tutor`) | Nicolas Velasco | `nicolas.velasco@uide.edu.ec` | `Nicolas123!` | Tutor asignado a 15 postulantes |
| 8 | Postulante (`applicant`) | Steven Cazar | `steven.cazar@uide.edu.ec` | `Steven123!` | Inscrito en `MCN-2026` (75% avance, riesgo `low`, 1 evidencia pendiente) |
| 9 | Postulante (`applicant`) | Daniel Icaza | `daniel.icaza@uide.edu.ec` | `Daniel123!` | Inscrito en `MCD-2026` (75% avance, riesgo `low`, 1 evidencia pendiente) |

### 3.3. Postulantes adicionales (28 usuarios; junto con Steven Cazar y Daniel Icaza = 30 postulantes agregados)

Todos los postulantes de esta tabla tienen rol **`applicant`** y contraseña **`Postulante123!`**.

| ID Usuario | ID Inscripción | Nombre | Correo | Programa | Tutor asignado | Avance | Estado | Riesgo |
|---|---|---|---|---|---|---|---|---|
| 10 | 3 | Diego Fernando Andrade | `diego.andrade@uide.edu.ec` | Maestría en Ciencia de Datos (`MCD-2026`) | Carlos Gómez | 100% | `approved` | `low` |
| 11 | 4 | Camila Alejandra Torres | `camila.torres@uide.edu.ec` | Maestría en Ciencia de Datos (`MCD-2026`) | Carlos Gómez | 75% | `active` | `low` |
| 12 | 5 | Sebastián David Paredes | `sebastian.paredes@uide.edu.ec` | Maestría en Ciencia de Datos (`MCD-2026`) | Carlos Gómez | 50% | `active` | `low` |
| 13 | 6 | Valeria Sofía Castillo | `valeria.castillo@uide.edu.ec` | Maestría en Ciencia de Datos (`MCD-2026`) | Carlos Gómez | 50% | `active` | `low` |
| 14 | 7 | Andrés Felipe Herrera | `andres.herrera@uide.edu.ec` | Maestría en Ciencia de Datos (`MCD-2026`) | Carlos Gómez | 25% | `active` | `medium` |
| 15 | 8 | Gabriela Estefanía León | `gabriela.leon@uide.edu.ec` | Maestría en Ciencia de Datos (`MCD-2026`) | Carlos Gómez | 25% | `active` | `medium` |
| 16 | 9 | Mateo Alejandro Vargas | `mateo.vargas@uide.edu.ec` | Maestría en Ciencia de Datos (`MCD-2026`) | Carlos Gómez | 0% | `at_risk` | `high` |
| 17 | 10 | Paula Andrea Mendoza | `paula.mendoza@uide.edu.ec` | Maestría en Ciencia de Datos (`MCD-2026`) | Nicolas Velasco | 0% | `at_risk` | `high` |
| 18 | 11 | Jorge Luis Benítez | `jorge.benitez@uide.edu.ec` | Maestría en Ciencia de Datos (`MCD-2026`) | Nicolas Velasco | 25% | `at_risk` | `high` |
| 19 | 13 | Sofía Carolina Salazar | `sofia.salazar@uide.edu.ec` | Maestría en Computación en la Nube (`MCN-2026`) | Nicolas Velasco | 100% | `approved` | `low` |
| 20 | 14 | Luis Fernando Ortiz | `luis.ortiz@uide.edu.ec` | Maestría en Computación en la Nube (`MCN-2026`) | Nicolas Velasco | 100% | `approved` | `low` |
| 21 | 15 | Daniela Belén Ríos | `daniela.rios@uide.edu.ec` | Maestría en Computación en la Nube (`MCN-2026`) | Nicolas Velasco | 75% | `active` | `low` |
| 22 | 16 | Ricardo Javier Espinoza | `ricardo.espinoza@uide.edu.ec` | Maestría en Computación en la Nube (`MCN-2026`) | Nicolas Velasco | 50% | `active` | `low` |
| 23 | 17 | Andrea Patricia Zambrano | `andrea.zambrano@uide.edu.ec` | Maestría en Computación en la Nube (`MCN-2026`) | Nicolas Velasco | 50% | `active` | `low` |
| 24 | 18 | Esteban Patricio Molina | `esteban.molina@uide.edu.ec` | Maestría en Computación en la Nube (`MCN-2026`) | Nicolas Velasco | 25% | `active` | `medium` |
| 25 | 19 | Natalia Cristina Cordero | `natalia.cordero@uide.edu.ec` | Maestría en Computación en la Nube (`MCN-2026`) | Carlos Gómez | 25% | `active` | `medium` |
| 26 | 20 | Kevin Alexander Suárez | `kevin.suarez@uide.edu.ec` | Maestría en Computación en la Nube (`MCN-2026`) | Carlos Gómez | 0% | `at_risk` | `high` |
| 27 | 21 | Melissa Fernanda Navarro | `melissa.navarro@uide.edu.ec` | Maestría en Computación en la Nube (`MCN-2026`) | Nicolas Velasco | 0% | `at_risk` | `high` |
| 28 | 22 | Cristian Eduardo Peña | `cristian.pena@uide.edu.ec` | Maestría en Computación en la Nube (`MCN-2026`) | Nicolas Velasco | 100% | `approved` | `low` |
| 29 | 23 | Carolina Isabel Aguirre | `carolina.aguirre@uide.edu.ec` | Maestría en Ciberseguridad (`MCB-2026`) | Carlos Gómez | 100% | `approved` | `low` |
| 30 | 24 | Fernando José Cevallos | `fernando.cevallos@uide.edu.ec` | Maestría en Ciberseguridad (`MCB-2026`) | Carlos Gómez | 100% | `approved` | `low` |
| 31 | 25 | Karla Gabriela Proaño | `karla.proano@uide.edu.ec` | Maestría en Ciberseguridad (`MCB-2026`) | Carlos Gómez | 75% | `active` | `low` |
| 32 | 26 | David Alejandro Jaramillo | `david.jaramillo@uide.edu.ec` | Maestría en Ciberseguridad (`MCB-2026`) | Carlos Gómez | 75% | `active` | `low` |
| 33 | 27 | Verónica Lucía Delgado | `veronica.delgado@uide.edu.ec` | Maestría en Ciberseguridad (`MCB-2026`) | Nicolas Velasco | 50% | `active` | `medium` |
| 34 | 28 | Pablo Andrés Guerrero | `pablo.guerrero@uide.edu.ec` | Maestría en Ciberseguridad (`MCB-2026`) | Nicolas Velasco | 25% | `active` | `medium` |
| 35 | 29 | Adriana Raquel Maldonado | `adriana.maldonado@uide.edu.ec` | Maestría en Ciberseguridad (`MCB-2026`) | Nicolas Velasco | 25% | `active` | `medium` |
| 36 | 30 | Jonathan Mauricio Cabrera | `jonathan.cabrera@uide.edu.ec` | Maestría en Ciberseguridad (`MCB-2026`) | Carlos Gómez | 0% | `at_risk` | `high` |
| 37 | 31 | Lorena Beatriz Villacís | `lorena.villacis@uide.edu.ec` | Maestría en Ciberseguridad (`MCB-2026`) | Nicolas Velasco | 0% | `at_risk` | `high` |

---

## 4. Resumen de datos cargados y pruebas sugeridas

- **Programas (3):**
  1. `MCD-2026` — Maestría en Ciencia de Datos (11 inscritos, curso `PREP-101`, actividades ID `1..4`)
  2. `MCN-2026` — Maestría en Computación en la Nube (11 inscritos, cursos `PREP-201` y `PREP-202`, actividades ID `5..8`)
  3. `MCB-2026` — Maestría en Ciberseguridad (9 inscritos, curso `PREP-301`, actividades ID `9..12`)
- **Indicadores iniciales esperados en el Dashboard (`/dashboard/summary`):**
  - Total postulantes: **31**
  - Cursos activos: **4**
  - Aprobados: **6**
  - En riesgo alto: **7**
  - Distribución de riesgo: `low = 16`, `medium = 8`, `high = 7`
  - Evidencias pendientes de revisión: **13** (de un total de 77 evidencias, listas para aprobar/rechazar desde la pestaña *Evidencias* con cualquier `admin`, `coordinator` o `tutor`)
  - Seguimientos registrados: **24** (incluyendo 8 sin respuesta del postulante y casos escalados)
- **Flujos de prueba rápidos en la interfaz (`http://localhost:5500`):**
  - **Como `admin` o `coordinator`** (`juan.baez@uide.edu.ec` / `anthony.romo@uide.edu.ec`): ver KPIs consolidados, exportar Excel/PDF en *Reportes y Alertas*, presionar **Ejecutar Alertas (15/10/5/3/1)** y revisar *Auditoría*.
  - **Como `tutor`** (`nicolas.velasco@uide.edu.ec` / `tutor@uide.edu.ec`): ver únicamente sus postulantes asignados, aprobar/rechazar evidencias pendientes (recalcula avance y riesgo automáticamente) y registrar nuevos seguimientos.
  - **Como `applicant`** (`daniel.icaza@uide.edu.ec` / `steven.cazar@uide.edu.ec` / `postulante@uide.edu.ec`): consultar su inscripción y cargar una nueva evidencia (por ejemplo, `ID Actividad = 4` para Daniel Icaza, `ID Actividad = 8` para Steven Cazar o `ID Actividad = 2` para Ana Pérez).
