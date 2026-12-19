# Plataforma de Gestión y Seguimiento de Cursos Preparatorios de Maestrías

Proyecto completo e integrado (**FastAPI + SQLAlchemy + SQLite/PostgreSQL + HTML/CSS/JS**).

## Usuarios precargados (se crean automáticamente al iniciar)
| Rol | Correo | Contraseña |
|---|---|---|
| Administrador (`admin`) | `admin@uide.edu.ec` | `Admin123!` |
| Coordinador (`coordinator`) | `coordinador@uide.edu.ec` | `Coord123!` |
| Tutor (`tutor`) | `tutor@uide.edu.ec` | `Tutor123!` |
| Postulante (`applicant`) | `postulante@uide.edu.ec` | `Postulante123!` |

Los nuevos postulantes también pueden crear su propia cuenta desde **"Crear cuenta (Postulante)"** (`POST /auth/register`, con rol forzado a `applicant`).

## Ejecución rápida en Windows (PowerShell)
```powershell
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
uvicorn app.main:app --reload
```
En otra terminal:
```powershell
cd frontend
python -m http.server 5500
```
Abre `http://localhost:5500` (y la documentación Swagger en `http://localhost:8000/docs`).

## Ejecución con PostgreSQL en Docker
```bash
cp .env.example .env
docker compose up --build
```
