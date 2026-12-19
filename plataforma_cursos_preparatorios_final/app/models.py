from datetime import datetime, date
from sqlalchemy import (
    Column, Integer, String, Text, Boolean, Date, DateTime, Float,
    ForeignKey, UniqueConstraint
)
from sqlalchemy.orm import relationship
from app.database import Base

class User(Base):
    __tablename__ = "users"
    id = Column(Integer, primary_key=True, index=True)
    full_name = Column(String(150), nullable=False)
    email = Column(String(150), unique=True, index=True, nullable=False)
    password_hash = Column(Text, nullable=False)
    role = Column(String(30), nullable=False, default="applicant")  # admin, coordinator, tutor, applicant
    phone = Column(String(40), default="")
    is_active = Column(Boolean, default=True, nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)

class Program(Base):
    __tablename__ = "programs"
    id = Column(Integer, primary_key=True, index=True)
    code = Column(String(30), unique=True, nullable=False)
    name = Column(String(180), nullable=False)
    description = Column(Text, default="")
    coordinator_id = Column(Integer, ForeignKey("users.id"), nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)

    calls = relationship("Call", back_populates="program", cascade="all, delete-orphan")

class Call(Base):
    __tablename__ = "calls"
    id = Column(Integer, primary_key=True, index=True)
    program_id = Column(Integer, ForeignKey("programs.id", ondelete="CASCADE"), nullable=False)
    name = Column(String(120), nullable=False)
    start_date = Column(Date, nullable=False)
    end_date = Column(Date, nullable=False)
    min_approval_pct = Column(Float, default=80.0, nullable=False)
    is_open = Column(Boolean, default=True, nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)

    program = relationship("Program", back_populates="calls")
    courses = relationship("PrepCourse", back_populates="call", cascade="all, delete-orphan")

class PrepCourse(Base):
    __tablename__ = "prep_courses"
    id = Column(Integer, primary_key=True, index=True)
    call_id = Column(Integer, ForeignKey("calls.id", ondelete="CASCADE"), nullable=False)
    code = Column(String(30), nullable=False)
    name = Column(String(180), nullable=False)
    min_approval_pct = Column(Float, default=80.0, nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)

    call = relationship("Call", back_populates="courses")
    activities = relationship("Activity", back_populates="course", cascade="all, delete-orphan")

class Activity(Base):
    __tablename__ = "activities"
    id = Column(Integer, primary_key=True, index=True)
    course_id = Column(Integer, ForeignKey("prep_courses.id", ondelete="CASCADE"), nullable=False)
    title = Column(String(180), nullable=False)
    description = Column(Text, default="")
    weight_pct = Column(Float, nullable=False)
    due_date = Column(Date, nullable=False)
    required = Column(Boolean, default=True, nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)

    course = relationship("PrepCourse", back_populates="activities")

class Enrollment(Base):
    __tablename__ = "enrollments"
    __table_args__ = (UniqueConstraint("applicant_id", "call_id", name="uq_applicant_call"),)

    id = Column(Integer, primary_key=True, index=True)
    applicant_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    call_id = Column(Integer, ForeignKey("calls.id"), nullable=False)
    tutor_id = Column(Integer, ForeignKey("users.id"), nullable=True)
    status = Column(String(30), default="active", nullable=False)  # active, approved, withdrawn, at_risk
    progress_pct = Column(Float, default=0.0, nullable=False)
    risk = Column(String(20), default="low", nullable=False)  # low, medium, high
    enrolled_at = Column(DateTime, default=datetime.utcnow, nullable=False)

class EvidenceSubmission(Base):
    __tablename__ = "evidence_submissions"
    id = Column(Integer, primary_key=True, index=True)
    enrollment_id = Column(Integer, ForeignKey("enrollments.id", ondelete="CASCADE"), nullable=False)
    activity_id = Column(Integer, ForeignKey("activities.id", ondelete="CASCADE"), nullable=False)
    file_name = Column(String(255), nullable=False)
    storage_key = Column(String(255), nullable=False)
    status = Column(String(20), default="pending", nullable=False)  # pending, approved, rejected
    observations = Column(Text, default="")
    reviewer_id = Column(Integer, ForeignKey("users.id"), nullable=True)
    uploaded_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    reviewed_at = Column(DateTime, nullable=True)

class FollowUp(Base):
    __tablename__ = "follow_ups"
    __table_args__ = (UniqueConstraint("enrollment_id", "seq_number", name="uq_enrollment_seq"),)

    id = Column(Integer, primary_key=True, index=True)
    enrollment_id = Column(Integer, ForeignKey("enrollments.id", ondelete="CASCADE"), nullable=False)
    tutor_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    seq_number = Column(Integer, nullable=False)
    channel = Column(String(30), nullable=False)  # phone, email, whatsapp, video_call, in_person
    outcome = Column(Text, nullable=False)
    observations = Column(Text, default="")
    commitments = Column(Text, default="")
    recommendations = Column(Text, default="")
    next_action = Column(Text, default="")
    applicant_response = Column(Text, default="")
    case_status = Column(String(50), default="open", nullable=False)
    contacted_at = Column(DateTime, default=datetime.utcnow, nullable=False)

class AlertDispatch(Base):
    __tablename__ = "alert_dispatches"
    __table_args__ = (
        UniqueConstraint("enrollment_id", "activity_id", "offset_days", "channel", name="uq_alert_dedup"),
    )
    id = Column(Integer, primary_key=True, index=True)
    enrollment_id = Column(Integer, ForeignKey("enrollments.id", ondelete="CASCADE"), nullable=False)
    activity_id = Column(Integer, ForeignKey("activities.id", ondelete="CASCADE"), nullable=False)
    offset_days = Column(Integer, nullable=False)
    channel = Column(String(20), default="email", nullable=False)
    sent_at = Column(DateTime, default=datetime.utcnow, nullable=False)

class NotificationLog(Base):
    __tablename__ = "notification_logs"
    id = Column(Integer, primary_key=True, index=True)
    recipient_email = Column(String(150), nullable=False)
    subject = Column(String(200), nullable=False)
    body = Column(Text, nullable=False)
    event_type = Column(String(80), nullable=False)
    sent_at = Column(DateTime, default=datetime.utcnow, nullable=False)

class AuditLog(Base):
    __tablename__ = "audit_logs"
    id = Column(Integer, primary_key=True, index=True)
    actor_id = Column(Integer, ForeignKey("users.id"), nullable=True)
    action = Column(String(100), nullable=False)
    entity_type = Column(String(80), nullable=False)
    entity_id = Column(Integer, nullable=True)
    details = Column(Text, default="{}")
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
