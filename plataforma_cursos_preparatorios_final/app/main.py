from datetime import datetime, date, timedelta
import json
import os
import uuid
from fastapi import FastAPI, Depends, UploadFile, File, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import StreamingResponse, FileResponse
from pydantic import BaseModel
from sqlalchemy.orm import Session

from app.config import UPLOAD_DIR, CORS_ORIGINS
from app.database import Base, engine, SessionLocal, get_db
from app.models import (
    User, Program, Call, PrepCourse, Activity, Enrollment,
    EvidenceSubmission, FollowUp, AlertDispatch, NotificationLog, AuditLog
)
from app.security import (
    require_roles, get_current_user, create_access_token, hash_password, verify_password
)
from app.services.risk_engine import evaluate_risk
from app.services.reports import (
    generate_tracking_excel, generate_tracking_pdf,
    generate_traceability_excel, generate_traceability_pdf,
    generate_applicant_pdf,
)

ALERT_OFFSETS = (15, 10, 5, 3, 1)

app = FastAPI(
    title="Plataforma de Gestión y Seguimiento de Cursos Preparatorios de Maestrías",
    version="2.0.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=CORS_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ------------------------------------------------------------------
# Helpers: auditoría, notificaciones y recálculo de avance/riesgo
# ------------------------------------------------------------------
def log_audit(db: Session, actor_id: int | None, action: str, entity_type: str, entity_id: int | None, details: dict):
    db.add(AuditLog(
        actor_id=actor_id,
        action=action,
        entity_type=entity_type,
        entity_id=entity_id,
        details=json.dumps(details, ensure_ascii=False),
    ))

def notify_email(db: Session, recipient: str, subject: str, body: str, event_type: str):
    db.add(NotificationLog(
        recipient_email=recipient,
        subject=subject,
        body=body,
        event_type=event_type,
    ))

def recalculate_enrollment(db: Session, enrollment: Enrollment):
    courses = db.query(PrepCourse).filter(PrepCourse.call_id == enrollment.call_id).all()
    course_ids = [c.id for c in courses]
    activities = db.query(Activity).filter(Activity.course_id.in_(course_ids)).all() if course_ids else []
    total_weight = sum(a.weight_pct for a in activities) or 100.0
    approved_weight = 0.0
    overdue_unapproved = 0
    upcoming_days = []
    today = date.today()

    for act in activities:
        latest = (
            db.query(EvidenceSubmission)
            .filter(
                EvidenceSubmission.enrollment_id == enrollment.id,
                EvidenceSubmission.activity_id == act.id,
            )
            .order_by(EvidenceSubmission.uploaded_at.desc())
            .first()
        )
        if latest and latest.status == "approved":
            approved_weight += act.weight_pct
        else:
            delta = (act.due_date - today).days
            if delta < 0:
                overdue_unapproved += 1
            else:
                upcoming_days.append(delta)

    progress = round((approved_weight / total_weight) * 100.0, 2) if activities else 0.0
    unanswered = (
        db.query(FollowUp)
        .filter(
            FollowUp.enrollment_id == enrollment.id,
            FollowUp.applicant_response == "",
        )
        .count()
    )
    days_to_next = min(upcoming_days) if upcoming_days else None
    enrollment.progress_pct = progress
    enrollment.risk = evaluate_risk(progress, overdue_unapproved, unanswered, days_to_next)

    call = db.query(Call).filter(Call.id == enrollment.call_id).first()
    if call and progress >= call.min_approval_pct:
        enrollment.status = "approved"
    elif enrollment.risk == "high":
        enrollment.status = "at_risk"
    else:
        enrollment.status = "active"

def seed_initial_data():
    Base.metadata.create_all(bind=engine)
    db = SessionLocal()
    try:
        if db.query(User).count() == 0:
            admin = User(full_name="Administrador General", email="admin@uide.edu.ec", password_hash=hash_password("Admin123!"), role="admin")
            coord = User(full_name="Coordinador de Maestría", email="coordinador@uide.edu.ec", password_hash=hash_password("Coord123!"), role="coordinator")
            tutor = User(full_name="Carlos Gómez", email="tutor@uide.edu.ec", password_hash=hash_password("Tutor123!"), role="tutor")
            applicant = User(full_name="Ana Pérez", email="postulante@uide.edu.ec", password_hash=hash_password("Postulante123!"), role="applicant")
            db.add_all([admin, coord, tutor, applicant])
            db.flush()

            prog = Program(code="MCD-2026", name="Maestría en Ciencia de Datos", description="Programa de posgrado en analítica e IA", coordinator_id=coord.id)
            db.add(prog)
            db.flush()

            call = Call(
                program_id=prog.id,
                name="Convocatoria 2026-I",
                start_date=date.today() - timedelta(days=15),
                end_date=date.today() + timedelta(days=45),
                min_approval_pct=80.0,
            )
            db.add(call)
            db.flush()

            course = PrepCourse(call_id=call.id, code="PREP-101", name="Nivelación de Python y Estadística", min_approval_pct=80.0)
            db.add(course)
            db.flush()

            act1 = Activity(course_id=course.id, title="Certificado Módulo 1 (Python)", weight_pct=50.0, due_date=date.today() + timedelta(days=5))
            act2 = Activity(course_id=course.id, title="Proyecto Estadística Aplicada", weight_pct=50.0, due_date=date.today() + timedelta(days=15))
            db.add_all([act1, act2])
            db.flush()

            enr = Enrollment(applicant_id=applicant.id, call_id=call.id, tutor_id=tutor.id, status="active", progress_pct=0.0, risk="medium")
            db.add(enr)
            db.flush()

            fu = FollowUp(
                enrollment_id=enr.id,
                tutor_id=tutor.id,
                seq_number=1,
                channel="whatsapp",
                outcome="Contacto inicial exitoso",
                observations="Se explicaron las fechas límite.",
                commitments="Subir Certificado Módulo 1",
                next_action="Revisar entrega en 5 días",
                applicant_response="Confirmado",
                case_status="open",
            )
            db.add(fu)
            log_audit(db, admin.id, "seed_init", "system", None, {"message": "Datos iniciales cargados"})
            db.commit()
    finally:
        db.close()

@app.on_event("startup")
def on_startup():
    seed_initial_data()

# ------------------------------------------------------------------
# Schemas Pydantic
# ------------------------------------------------------------------
class LoginRequest(BaseModel):
    email: str
    password: str

class RegisterApplicantRequest(BaseModel):
    full_name: str
    email: str
    password: str
    phone: str = ""

class ProfileUpdateRequest(BaseModel):
    full_name: str
    phone: str = ""

class ProgramCreate(BaseModel):
    code: str
    name: str
    description: str = ""

class CallCreate(BaseModel):
    program_id: int
    name: str
    start_date: date
    end_date: date
    min_approval_pct: float = 80.0

class CourseCreate(BaseModel):
    call_id: int
    code: str
    name: str
    min_approval_pct: float = 80.0

class ActivityCreate(BaseModel):
    course_id: int
    title: str
    description: str = ""
    weight_pct: float
    due_date: date
    required: bool = True

class EnrollRequest(BaseModel):
    call_id: int
    tutor_id: int | None = None

class ReviewEvidenceRequest(BaseModel):
    status: str  # approved | rejected
    observations: str = ""

class FollowUpCreate(BaseModel):
    enrollment_id: int
    channel: str
    outcome: str
    observations: str = ""
    commitments: str = ""
    recommendations: str = ""
    next_action: str = ""
    applicant_response: str = ""
    case_status: str = "open"

# ------------------------------------------------------------------
# Health & Auth
# ------------------------------------------------------------------
@app.get("/health")
def health():
    return {"status": "ok"}

@app.post("/auth/register", status_code=201)
def register_applicant(payload: RegisterApplicantRequest, db: Session = Depends(get_db)):
    email = payload.email.strip().lower()
    if db.query(User).filter(User.email == email).first():
        raise HTTPException(status_code=400, detail="El correo ya está registrado")
    user = User(
        full_name=payload.full_name.strip(),
        email=email,
        password_hash=hash_password(payload.password),
        role="applicant",  # Forzado por seguridad
        phone=payload.phone.strip(),
    )
    db.add(user)
    db.flush()
    log_audit(db, user.id, "register_applicant", "user", user.id, {"email": email})
    notify_email(db, email, "Registro completado", "Tu cuenta de postulante ha sido creada.", "registration")
    db.commit()
    return {"id": user.id, "email": user.email, "role": user.role, "full_name": user.full_name}

@app.post("/auth/login")
def login(payload: LoginRequest, db: Session = Depends(get_db)):
    email = payload.email.strip().lower()
    user = db.query(User).filter(User.email == email, User.is_active == True).first()
    if not user or not verify_password(payload.password, user.password_hash):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Correo o contraseña incorrectos")
    token = create_access_token({"sub": str(user.id), "role": user.role, "email": user.email})
    log_audit(db, user.id, "login", "user", user.id, {"email": user.email, "role": user.role})
    db.commit()
    return {"access_token": token, "token_type": "bearer", "role": user.role, "full_name": user.full_name, "email": user.email}
@app.get("/users/me")
def get_me(user: dict = Depends(get_current_user), db: Session = Depends(get_db)):
    u = db.query(User).filter(User.id == user["id"]).first()
    return {"id": u.id, "full_name": u.full_name, "email": u.email, "role": u.role, "phone": u.phone}

@app.put("/users/me")
def update_me(payload: ProfileUpdateRequest, user: dict = Depends(get_current_user), db: Session = Depends(get_db)):
    u = db.query(User).filter(User.id == user["id"]).first()
    u.full_name = payload.full_name.strip()
    u.phone = payload.phone.strip()
    log_audit(db, u.id, "update_profile", "user", u.id, {"full_name": u.full_name})
    db.commit()
    return {"message": "Perfil actualizado"}

@app.get("/users")
def list_users(user: dict = Depends(require_roles("admin", "coordinator")), db: Session = Depends(get_db)):
    users = db.query(User).all()
    return [{"id": u.id, "full_name": u.full_name, "email": u.email, "role": u.role, "is_active": u.is_active} for u in users]

# ------------------------------------------------------------------
# Parte 1: Programas, Convocatorias, Cursos y Actividades
# ------------------------------------------------------------------
@app.get("/programs")
def list_programs(db: Session = Depends(get_db), user: dict = Depends(get_current_user)):
    programs = db.query(Program).all()
    return [{"id": p.id, "code": p.code, "name": p.name, "description": p.description} for p in programs]

@app.post("/programs", status_code=201)
def create_program(payload: ProgramCreate, db: Session = Depends(get_db), user: dict = Depends(require_roles("admin", "coordinator"))):
    prog = Program(code=payload.code, name=payload.name, description=payload.description, coordinator_id=user["id"])
    db.add(prog)
    db.flush()
    log_audit(db, user["id"], "create_program", "program", prog.id, {"code": prog.code})
    db.commit()
    return {"id": prog.id, "code": prog.code, "name": prog.name}

@app.get("/calls")
def list_calls(db: Session = Depends(get_db), user: dict = Depends(get_current_user)):
    calls = db.query(Call).all()
    return [
        {
            "id": c.id, "program_id": c.program_id, "name": c.name,
            "start_date": str(c.start_date), "end_date": str(c.end_date),
            "min_approval_pct": c.min_approval_pct, "is_open": c.is_open,
        }
        for c in calls
    ]

@app.post("/calls", status_code=201)
def create_call(payload: CallCreate, db: Session = Depends(get_db), user: dict = Depends(require_roles("admin", "coordinator"))):
    call = Call(**payload.model_dump())
    db.add(call)
    db.flush()
    log_audit(db, user["id"], "create_call", "call", call.id, {"name": call.name})
    db.commit()
    return {"id": call.id, "name": call.name}

@app.get("/courses")
def list_courses(db: Session = Depends(get_db), user: dict = Depends(get_current_user)):
    courses = db.query(PrepCourse).all()
    return [{"id": c.id, "call_id": c.call_id, "code": c.code, "name": c.name, "min_approval_pct": c.min_approval_pct} for c in courses]

@app.post("/courses", status_code=201)
def create_course(payload: CourseCreate, db: Session = Depends(get_db), user: dict = Depends(require_roles("admin", "coordinator"))):
    course = PrepCourse(**payload.model_dump())
    db.add(course)
    db.flush()
    log_audit(db, user["id"], "create_course", "prep_course", course.id, {"code": course.code})
    db.commit()
    return {"id": course.id, "name": course.name}

@app.get("/activities")
def list_activities(db: Session = Depends(get_db), user: dict = Depends(get_current_user)):
    acts = db.query(Activity).all()
    return [{"id": a.id, "course_id": a.course_id, "title": a.title, "weight_pct": a.weight_pct, "due_date": str(a.due_date)} for a in acts]

@app.post("/activities", status_code=201)
def create_activity(payload: ActivityCreate, db: Session = Depends(get_db), user: dict = Depends(require_roles("admin", "coordinator"))):
    act = Activity(**payload.model_dump())
    db.add(act)
    db.flush()
    log_audit(db, user["id"], "create_activity", "activity", act.id, {"title": act.title})
    db.commit()
    return {"id": act.id, "title": act.title}

# ------------------------------------------------------------------
# Parte 2: Inscripciones y Evidencias
# ------------------------------------------------------------------
@app.post("/enrollments", status_code=201)
def create_enrollment(payload: EnrollRequest, db: Session = Depends(get_db), user: dict = Depends(require_roles("applicant", "coordinator", "admin"))):
    applicant_id = user["id"]
    if db.query(Enrollment).filter(Enrollment.applicant_id == applicant_id, Enrollment.call_id == payload.call_id).first():
        raise HTTPException(status_code=400, detail="Ya existe una inscripción para esta convocatoria")
    enr = Enrollment(applicant_id=applicant_id, call_id=payload.call_id, tutor_id=payload.tutor_id)
    db.add(enr)
    db.flush()
    log_audit(db, user["id"], "create_enrollment", "enrollment", enr.id, {"call_id": payload.call_id})
    notify_email(db, user["email"], "Inscripción confirmada", f"Inscripción #{enr.id} registrada.", "enrollment")
    db.commit()
    return {"id": enr.id, "call_id": enr.call_id, "status": enr.status}

@app.get("/enrollments")
def list_enrollments(db: Session = Depends(get_db), user: dict = Depends(get_current_user)):
    q = db.query(Enrollment)
    if user["role"] == "applicant":
        q = q.filter(Enrollment.applicant_id == user["id"])
    elif user["role"] == "tutor":
        q = q.filter(Enrollment.tutor_id == user["id"])
    items = []
    for e in q.all():
        app_u = db.query(User).filter(User.id == e.applicant_id).first()
        tut_u = db.query(User).filter(User.id == e.tutor_id).first() if e.tutor_id else None
        call = db.query(Call).filter(Call.id == e.call_id).first()
        prog = db.query(Program).filter(Program.id == call.program_id).first() if call else None
        items.append({
            "id": e.id,
            "applicant_name": app_u.full_name if app_u else "",
            "applicant_email": app_u.email if app_u else "",
            "program_name": prog.name if prog else "",
            "call_name": call.name if call else "",
            "tutor_name": tut_u.full_name if tut_u else "Sin asignar",
            "status": e.status,
            "progress_pct": e.progress_pct,
            "risk": e.risk,
            "enrolled_at": e.enrolled_at.date().isoformat(),
        })
    return items

@app.post("/evidences/{activity_id}")
async def upload_evidence(
    activity_id: int,
    file: UploadFile = File(...),
    db: Session = Depends(get_db),
    user: dict = Depends(require_roles("applicant")),
):
    ext = os.path.splitext(file.filename or "")[1].lower()
    if ext not in {".pdf", ".docx", ".zip", ".png", ".jpg"}:
        raise HTTPException(status_code=400, detail="Tipo de archivo no permitido")
    enr = db.query(Enrollment).filter(Enrollment.applicant_id == user["id"]).first()
    if not enr:
        raise HTTPException(status_code=400, detail="El postulante no tiene una inscripción activa")
    storage_key = f"{uuid.uuid4().hex}{ext}"
    path = os.path.join(UPLOAD_DIR, storage_key)
    content = await file.read()
    with open(path, "wb") as f:
        f.write(content)
    ev = EvidenceSubmission(
        enrollment_id=enr.id,
        activity_id=activity_id,
        file_name=file.filename or storage_key,
        storage_key=storage_key,
        status="pending",
    )
    db.add(ev)
    db.flush()
    log_audit(db, user["id"], "upload_evidence", "evidence", ev.id, {"activity_id": activity_id, "file_name": ev.file_name})
    notify_email(db, user["email"], "Evidencia recibida", f"Se cargó {ev.file_name}.", "evidence_uploaded")
    db.commit()
    return {"id": ev.id, "activity_id": activity_id, "status": ev.status, "file_name": ev.file_name}

@app.get("/evidences")
def list_evidences(db: Session = Depends(get_db), user: dict = Depends(get_current_user)):
    q = db.query(EvidenceSubmission)
    if user["role"] == "applicant":
        enr_ids = [e.id for e in db.query(Enrollment).filter(Enrollment.applicant_id == user["id"]).all()]
        q = q.filter(EvidenceSubmission.enrollment_id.in_(enr_ids))
    elif user["role"] == "tutor":
        enr_ids = [e.id for e in db.query(Enrollment).filter(Enrollment.tutor_id == user["id"]).all()]
        q = q.filter(EvidenceSubmission.enrollment_id.in_(enr_ids))
    result = []
    for ev in q.order_by(EvidenceSubmission.uploaded_at.desc()).all():
        act = db.query(Activity).filter(Activity.id == ev.activity_id).first()
        result.append({
            "id": ev.id, "enrollment_id": ev.enrollment_id, "activity_id": ev.activity_id,
            "activity_title": act.title if act else "", "file_name": ev.file_name,
            "status": ev.status, "observations": ev.observations,
            "uploaded_at": ev.uploaded_at.isoformat(),
        })
    return result

@app.get("/evidences/{evidence_id}/download")
def download_evidence(evidence_id: int, db: Session = Depends(get_db), user: dict = Depends(get_current_user)):
    ev = db.query(EvidenceSubmission).filter(EvidenceSubmission.id == evidence_id).first()
    if not ev:
        raise HTTPException(status_code=404, detail="Evidencia no encontrada")
    enr = db.query(Enrollment).filter(Enrollment.id == ev.enrollment_id).first()
    if user["role"] == "applicant" and enr.applicant_id != user["id"]:
        raise HTTPException(status_code=403, detail="Acceso denegado")
    if user["role"] == "tutor" and enr.tutor_id != user["id"]:
        raise HTTPException(status_code=403, detail="Acceso denegado")
    path = os.path.join(UPLOAD_DIR, ev.storage_key)
    if not os.path.exists(path):
        raise HTTPException(status_code=404, detail="Archivo no disponible en disco")
    return FileResponse(path, filename=ev.file_name)

@app.patch("/evidences/{evidence_id}/review")
def review_evidence(
    evidence_id: int,
    payload: ReviewEvidenceRequest,
    db: Session = Depends(get_db),
    user: dict = Depends(require_roles("tutor", "coordinator", "admin")),
):
    if payload.status not in {"approved", "rejected"}:
        raise HTTPException(status_code=400, detail="Estado inválido (use approved o rejected)")
    ev = db.query(EvidenceSubmission).filter(EvidenceSubmission.id == evidence_id).first()
    if not ev:
        raise HTTPException(status_code=404, detail="Evidencia no encontrada")
    ev.status = payload.status
    ev.observations = payload.observations
    ev.reviewer_id = user["id"]
    ev.reviewed_at = datetime.utcnow()
    enr = db.query(Enrollment).filter(Enrollment.id == ev.enrollment_id).first()
    recalculate_enrollment(db, enr)
    applicant = db.query(User).filter(User.id == enr.applicant_id).first()
    log_audit(db, user["id"], "review_evidence", "evidence", ev.id, {"status": ev.status, "observations": ev.observations})
    notify_email(db, applicant.email, f"Evidencia {ev.status}", f"Tu evidencia '{ev.file_name}' fue {ev.status}.", "evidence_reviewed")
    db.commit()
    return {"id": ev.id, "status": ev.status, "progress_pct": enr.progress_pct, "risk": enr.risk}

# ------------------------------------------------------------------
# Parte 3: Seguimientos
# ------------------------------------------------------------------
@app.post("/follow-ups", status_code=201)
def create_follow_up(
    payload: FollowUpCreate,
    db: Session = Depends(get_db),
    user: dict = Depends(require_roles("tutor", "coordinator", "admin")),
):
    enr = db.query(Enrollment).filter(Enrollment.id == payload.enrollment_id).first()
    if not enr:
        raise HTTPException(status_code=404, detail="Inscripción no encontrada")
    last_seq = db.query(FollowUp).filter(FollowUp.enrollment_id == enr.id).count()
    fu = FollowUp(
        enrollment_id=enr.id,
        tutor_id=user["id"],
        seq_number=last_seq + 1,
        channel=payload.channel,
        outcome=payload.outcome,
        observations=payload.observations,
        commitments=payload.commitments,
        recommendations=payload.recommendations,
        next_action=payload.next_action,
        applicant_response=payload.applicant_response,
        case_status=payload.case_status,
    )
    db.add(fu)
    db.flush()
    recalculate_enrollment(db, enr)
    log_audit(db, user["id"], "create_follow_up", "follow_up", fu.id, {"channel": fu.channel, "seq": fu.seq_number})
    db.commit()
    return {"id": fu.id, "seq_number": fu.seq_number, "risk": enr.risk}

@app.get("/follow-ups")
def list_follow_ups(db: Session = Depends(get_db), user: dict = Depends(require_roles("tutor", "coordinator", "admin"))):
    q = db.query(FollowUp).order_by(FollowUp.contacted_at.desc())
    if user["role"] == "tutor":
        q = q.filter(FollowUp.tutor_id == user["id"])
    rows = []
    for f in q.all():
        t = db.query(User).filter(User.id == f.tutor_id).first()
        rows.append({
            "id": f.id, "enrollment_id": f.enrollment_id, "seq_number": f.seq_number,
            "tutor_name": t.full_name if t else "", "channel": f.channel,
            "outcome": f.outcome, "applicant_response": f.applicant_response,
            "next_action": f.next_action, "case_status": f.case_status,
            "contacted_at": f.contacted_at.isoformat(),
        })
    return rows

# ------------------------------------------------------------------
# Parte 4: Alertas y Riesgo
# ------------------------------------------------------------------
@app.get("/risk/evaluate")
def risk_preview(
    progress_pct: float,
    overdue_unapproved_count: int = 0,
    unanswered_follow_ups: int = 0,
    days_to_next_due: int | None = None,
    user: dict = Depends(require_roles("tutor", "coordinator", "admin")),
):
    return {"risk_level": evaluate_risk(progress_pct, overdue_unapproved_count, unanswered_follow_ups, days_to_next_due)}

@app.post("/alerts/run")
def trigger_alerts(db: Session = Depends(get_db), user: dict = Depends(require_roles("admin", "coordinator"))):
    today = date.today()
    dispatched = []
    for enr in db.query(Enrollment).all():
        applicant = db.query(User).filter(User.id == enr.applicant_id).first()
        courses = db.query(PrepCourse).filter(PrepCourse.call_id == enr.call_id).all()
        for c in courses:
            for act in db.query(Activity).filter(Activity.course_id == c.id).all():
                approved = (
                    db.query(EvidenceSubmission)
                    .filter(
                        EvidenceSubmission.enrollment_id == enr.id,
                        EvidenceSubmission.activity_id == act.id,
                        EvidenceSubmission.status == "approved",
                    )
                    .first()
                )
                if approved:
                    continue
                days_remaining = (act.due_date - today).days
                if days_remaining in ALERT_OFFSETS:
                    exists = (
                        db.query(AlertDispatch)
                        .filter(
                            AlertDispatch.enrollment_id == enr.id,
                            AlertDispatch.activity_id == act.id,
                            AlertDispatch.offset_days == days_remaining,
                            AlertDispatch.channel == "email",
                        )
                        .first()
                    )
                    if not exists:
                        db.add(AlertDispatch(enrollment_id=enr.id, activity_id=act.id, offset_days=days_remaining, channel="email"))
                        notify_email(db, applicant.email, f"Alerta: vence en {days_remaining} días", f"Actividad '{act.title}' vence pronto.", "deadline_alert")
                        dispatched.append({"email": applicant.email, "activity": act.title, "days_remaining": days_remaining})
    log_audit(db, user["id"], "run_alerts", "alert_job", None, {"dispatched": len(dispatched)})
    db.commit()
    return {"dispatched_count": len(dispatched), "dispatched": dispatched}

@app.get("/notifications")
def list_notifications(db: Session = Depends(get_db), user: dict = Depends(require_roles("admin", "coordinator"))):
    return [
        {"recipient_email": n.recipient_email, "subject": n.subject, "event_type": n.event_type, "sent_at": n.sent_at.isoformat()}
        for n in db.query(NotificationLog).order_by(NotificationLog.sent_at.desc()).limit(50).all()
    ]

# ------------------------------------------------------------------
# Parte 5: Dashboard Ejecutivo
# ------------------------------------------------------------------
@app.get("/dashboard/summary")
def dashboard_summary(db: Session = Depends(get_db), user: dict = Depends(get_current_user)):
    enrollments = db.query(Enrollment).all()
    total_applicants = len(enrollments)
    active_courses = db.query(PrepCourse).count()
    approved_count = sum(1 for e in enrollments if e.status == "approved")
    at_risk_count = sum(1 for e in enrollments if e.risk == "high")
    avg_progress = round(sum(e.progress_pct for e in enrollments) / total_applicants, 2) if total_applicants else 0.0
    total_followups = db.query(FollowUp).count()
    unanswered_followups = db.query(FollowUp).filter(FollowUp.applicant_response == "").count()
    pending_evidences = db.query(EvidenceSubmission).filter(EvidenceSubmission.status == "pending").count()
    risk_dist = {
        "low": sum(1 for e in enrollments if e.risk == "low"),
        "medium": sum(1 for e in enrollments if e.risk == "medium"),
        "high": sum(1 for e in enrollments if e.risk == "high"),
    }
    return {
        "total_applicants": total_applicants,
        "active_courses": active_courses,
        "approved_applicants": approved_count,
        "at_risk_applicants": at_risk_count,
        "avg_completion_pct": avg_progress,
        "pending_evidences": pending_evidences,
        "total_followups": total_followups,
        "unanswered_followups": unanswered_followups,
        "risk_distribution": risk_dist,
    }

# ------------------------------------------------------------------
# Parte 6: Reportes PDF y Excel
# ------------------------------------------------------------------
def _tracking_rows(db: Session) -> list[dict]:
    today = date.today()
    rows = []
    for e in db.query(Enrollment).all():
        app_u = db.query(User).filter(User.id == e.applicant_id).first()
        tut_u = db.query(User).filter(User.id == e.tutor_id).first() if e.tutor_id else None
        call = db.query(Call).filter(Call.id == e.call_id).first()
        prog = db.query(Program).filter(Program.id == call.program_id).first() if call else None
        days_rem = (call.end_date - today).days if call else 0
        fu_count = db.query(FollowUp).filter(FollowUp.enrollment_id == e.id).count()
        rows.append({
            "applicant_name": app_u.full_name if app_u else "",
            "program_name": prog.name if prog else "",
            "enrolled_at": e.enrolled_at.date().isoformat(),
            "progress_pct": e.progress_pct,
            "days_remaining": days_rem,
            "tutor_name": tut_u.full_name if tut_u else "Sin asignar",
            "follow_up_count": fu_count,
            "status": e.status,
            "risk": e.risk,
        })
    return rows

def _traceability_rows(db: Session) -> list[dict]:
    rows = []
    for f in db.query(FollowUp).order_by(FollowUp.contacted_at.desc()).all():
        t = db.query(User).filter(User.id == f.tutor_id).first()
        rows.append({
            "seq_number": f.seq_number,
            "contacted_at": f.contacted_at.date().isoformat(),
            "tutor_name": t.full_name if t else "",
            "channel": f.channel,
            "action": f.observations or f.outcome,
            "outcome": f.outcome,
            "applicant_response": f.applicant_response,
            "next_action": f.next_action,
            "case_status": f.case_status,
        })
    return rows

@app.get("/reports/tracking.xlsx")
def export_tracking_excel(db: Session = Depends(get_db), user: dict = Depends(require_roles("coordinator", "admin"))):
    buf = generate_tracking_excel(_tracking_rows(db))
    return StreamingResponse(buf, media_type="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", headers={"Content-Disposition": "attachment; filename=matriz_seguimiento.xlsx"})

@app.get("/reports/tracking.pdf")
def export_tracking_pdf(db: Session = Depends(get_db), user: dict = Depends(require_roles("coordinator", "admin"))):
    buf = generate_tracking_pdf(_tracking_rows(db))
    return StreamingResponse(buf, media_type="application/pdf", headers={"Content-Disposition": "attachment; filename=matriz_seguimiento.pdf"})

@app.get("/reports/traceability.xlsx")
def export_traceability_excel(db: Session = Depends(get_db), user: dict = Depends(require_roles("coordinator", "admin"))):
    buf = generate_traceability_excel(_traceability_rows(db))
    return StreamingResponse(buf, media_type="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", headers={"Content-Disposition": "attachment; filename=informe_trazabilidad.xlsx"})

@app.get("/reports/traceability.pdf")
def export_traceability_pdf(db: Session = Depends(get_db), user: dict = Depends(require_roles("coordinator", "admin"))):
    buf = generate_traceability_pdf(_traceability_rows(db))
    return StreamingResponse(buf, media_type="application/pdf", headers={"Content-Disposition": "attachment; filename=informe_trazabilidad.pdf"})

@app.get("/reports/applicant/{enrollment_id}.pdf")
def export_applicant_pdf(enrollment_id: int, db: Session = Depends(get_db), user: dict = Depends(require_roles("tutor", "coordinator", "admin"))):
    enr = db.query(Enrollment).filter(Enrollment.id == enrollment_id).first()
    if not enr:
        raise HTTPException(status_code=404, detail="Inscripción no encontrada")
    app_u = db.query(User).filter(User.id == enr.applicant_id).first()
    tut_u = db.query(User).filter(User.id == enr.tutor_id).first() if enr.tutor_id else None
    call = db.query(Call).filter(Call.id == enr.call_id).first()
    prog = db.query(Program).filter(Program.id == call.program_id).first() if call else None
    evidences = []
    for ev in db.query(EvidenceSubmission).filter(EvidenceSubmission.enrollment_id == enr.id).all():
        act = db.query(Activity).filter(Activity.id == ev.activity_id).first()
        evidences.append({"activity_title": act.title if act else "", "file_name": ev.file_name, "status": ev.status})
    follow_ups = [
        {"seq_number": f.seq_number, "channel": f.channel, "outcome": f.outcome, "case_status": f.case_status}
        for f in db.query(FollowUp).filter(FollowUp.enrollment_id == enr.id).all()
    ]
    buf = generate_applicant_pdf({
        "applicant_name": app_u.full_name if app_u else "",
        "applicant_email": app_u.email if app_u else "",
        "program_name": prog.name if prog else "",
        "call_name": call.name if call else "",
        "progress_pct": enr.progress_pct,
        "status": enr.status,
        "risk": enr.risk,
        "tutor_name": tut_u.full_name if tut_u else "Sin asignar",
        "follow_up_count": len(follow_ups),
        "evidences": evidences,
        "follow_ups": follow_ups,
    })
    return StreamingResponse(buf, media_type="application/pdf", headers={"Content-Disposition": f"attachment; filename=postulante_{enrollment_id}.pdf"})

# ------------------------------------------------------------------
# Auditoría
# ------------------------------------------------------------------
@app.get("/audit-logs")
def get_audit_logs(db: Session = Depends(get_db), user: dict = Depends(require_roles("admin", "coordinator"))):
    logs = db.query(AuditLog).order_by(AuditLog.created_at.desc()).limit(100).all()
    return [
        {"id": l.id, "actor_id": l.actor_id, "action": l.action, "entity_type": l.entity_type, "entity_id": l.entity_id, "details": l.details, "created_at": l.created_at.isoformat()}
        for l in logs
    ]

