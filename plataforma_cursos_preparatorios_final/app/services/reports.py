import io
from openpyxl import Workbook
from reportlab.lib.pagesizes import letter, landscape
from reportlab.pdfgen import canvas

def generate_tracking_excel(rows: list[dict]) -> io.BytesIO:
    wb = Workbook()
    ws = wb.active
    ws.title = "Matriz de Seguimiento"
    headers = [
        "Nombre del postulante", "Programa", "Fecha de inscripción",
        "Porcentaje de avance", "Días pendientes", "Tutor asignado",
        "Número de seguimientos", "Estado", "Nivel de riesgo"
    ]
    ws.append(headers)
    for r in rows:
        ws.append([
            r.get("applicant_name"), r.get("program_name"), r.get("enrolled_at"),
            r.get("progress_pct"), r.get("days_remaining"), r.get("tutor_name"),
            r.get("follow_up_count"), r.get("status"), r.get("risk")
        ])
    buf = io.BytesIO()
    wb.save(buf)
    buf.seek(0)
    return buf

def generate_tracking_pdf(rows: list[dict]) -> io.BytesIO:
    buf = io.BytesIO()
    c = canvas.Canvas(buf, pagesize=landscape(letter))
    c.setFont("Helvetica-Bold", 14)
    c.drawString(40, 560, "Matriz Consolidada de Seguimiento")
    c.setFont("Helvetica", 9)
    y = 530
    c.drawString(40, y, "Postulante | Programa | Avance | Días Rest. | Tutor | Seguimientos | Estado | Riesgo")
    y -= 18
    for r in rows:
        line = (
            f"{r.get('applicant_name','')} | {r.get('program_name','')[:24]} | "
            f"{r.get('progress_pct',0)}% | {r.get('days_remaining','N/A')} | "
            f"{r.get('tutor_name','Sin asignar')} | {r.get('follow_up_count',0)} | "
            f"{r.get('status','')} | {r.get('risk','')}"
        )
        c.drawString(40, y, line)
        y -= 16
        if y < 50:
            c.showPage()
            c.setFont("Helvetica", 9)
            y = 550
    c.save()
    buf.seek(0)
    return buf

def generate_traceability_excel(rows: list[dict]) -> io.BytesIO:
    wb = Workbook()
    ws = wb.active
    ws.title = "Informe de Trazabilidad"
    headers = [
        "Número de seguimiento", "Fecha", "Responsable", "Tipo de contacto",
        "Acción realizada", "Resultado", "Respuesta del postulante",
        "Próxima acción", "Estado final"
    ]
    ws.append(headers)
    for r in rows:
        ws.append([
            r.get("seq_number"), r.get("contacted_at"), r.get("tutor_name"),
            r.get("channel"), r.get("action"), r.get("outcome"),
            r.get("applicant_response"), r.get("next_action"), r.get("case_status")
        ])
    buf = io.BytesIO()
    wb.save(buf)
    buf.seek(0)
    return buf

def generate_traceability_pdf(rows: list[dict]) -> io.BytesIO:
    buf = io.BytesIO()
    c = canvas.Canvas(buf, pagesize=landscape(letter))
    c.setFont("Helvetica-Bold", 14)
    c.drawString(40, 560, "Informe de Trazabilidad")
    c.setFont("Helvetica", 9)
    y = 530
    for r in rows:
        line = (
            f"#{r.get('seq_number')} | {r.get('contacted_at','')} | {r.get('tutor_name','')} | "
            f"{r.get('channel','')} | {r.get('outcome','')[:30]} | {r.get('case_status','')}"
        )
        c.drawString(40, y, line)
        y -= 16
        if y < 50:
            c.showPage()
            c.setFont("Helvetica", 9)
            y = 550
    c.save()
    buf.seek(0)
    return buf

def generate_applicant_pdf(data: dict) -> io.BytesIO:
    buf = io.BytesIO()
    c = canvas.Canvas(buf, pagesize=letter)
    c.setFont("Helvetica-Bold", 14)
    c.drawString(50, 750, "Reporte Individual del Postulante")
    c.setFont("Helvetica", 11)
    y = 720
    fields = [
        ("Nombre", data.get("applicant_name", "")),
        ("Correo", data.get("applicant_email", "")),
        ("Programa", data.get("program_name", "")),
        ("Convocatoria", data.get("call_name", "")),
        ("Avance (%)", f"{data.get('progress_pct', 0)}%"),
        ("Estado", data.get("status", "")),
        ("Nivel de riesgo", data.get("risk", "")),
        ("Tutor asignado", data.get("tutor_name", "Sin asignar")),
        ("Seguimientos realizados", str(data.get("follow_up_count", 0))),
    ]
    for label, value in fields:
        c.drawString(50, y, f"{label}: {value}")
        y -= 20
    y -= 10
    c.setFont("Helvetica-Bold", 12)
    c.drawString(50, y, "Evidencias entregadas:")
    y -= 18
    c.setFont("Helvetica", 10)
    for ev in data.get("evidences", []):
        c.drawString(60, y, f"- {ev['activity_title']} | {ev['file_name']} | Estado: {ev['status']}")
        y -= 15
    y -= 10
    c.setFont("Helvetica-Bold", 12)
    c.drawString(50, y, "Seguimientos:")
    y -= 18
    c.setFont("Helvetica", 10)
    for fu in data.get("follow_ups", []):
        c.drawString(60, y, f"- #{fu['seq_number']} ({fu['channel']}): {fu['outcome']} [{fu['case_status']}]")
        y -= 15
    c.save()
    buf.seek(0)
    return buf
