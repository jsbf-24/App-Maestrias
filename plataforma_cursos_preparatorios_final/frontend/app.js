const API_BASE = "http://localhost:8000";
let state = { token: null, role: null, email: null };

function authHeaders(extra = {}) {
  return { Authorization: `Bearer ${state.token}`, ...extra };
}

function showOut(id, data) {
  const el = document.getElementById(id);
  el.textContent = typeof data === "string" ? data : JSON.stringify(data, null, 2);
  el.classList.remove("hidden");
}

// Switch Login / Register
document.getElementById("show-login").addEventListener("click", () => {
  document.getElementById("show-login").classList.add("active");
  document.getElementById("show-register").classList.remove("active");
  document.getElementById("login-form").classList.remove("hidden");
  document.getElementById("register-form").classList.add("hidden");
});
document.getElementById("show-register").addEventListener("click", () => {
  document.getElementById("show-register").classList.add("active");
  document.getElementById("show-login").classList.remove("active");
  document.getElementById("register-form").classList.remove("hidden");
  document.getElementById("login-form").classList.add("hidden");
});

// Register
document.getElementById("register-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const msg = document.getElementById("auth-msg");
  const err = document.getElementById("auth-error");
  msg.classList.add("hidden"); err.classList.add("hidden");
  const res = await fetch(`${API_BASE}/auth/register`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      full_name: document.getElementById("reg-name").value,
      email: document.getElementById("reg-email").value,
      phone: document.getElementById("reg-phone").value,
      password: document.getElementById("reg-password").value,
    }),
  });
  const data = await res.json();
  if (!res.ok) {
    err.textContent = data.detail || "No se pudo registrar";
    err.classList.remove("hidden");
  } else {
    msg.textContent = `Cuenta creada para ${data.email}. Ahora puedes iniciar sesión.`;
    msg.classList.remove("hidden");
    document.getElementById("show-login").click();
  }
});

// Login
document.getElementById("login-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const err = document.getElementById("auth-error");
  err.classList.add("hidden");
  const res = await fetch(`${API_BASE}/auth/login`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      email: document.getElementById("email").value,
      password: document.getElementById("password").value,
    }),
  });
  const data = await res.json();
  if (!res.ok) {
    err.textContent = data.detail || "Credenciales inválidas";
    err.classList.remove("hidden");
    return;
  }
  state = { token: data.access_token, role: data.role, email: data.email };
  document.getElementById("role-badge").textContent = state.role;
  document.getElementById("user-email").textContent = state.email;
  document.getElementById("auth-view").classList.add("hidden");
  document.getElementById("app-view").classList.remove("hidden");
  document.getElementById("user-info").classList.remove("hidden");
  document.getElementById("upload-evidence-card").classList.toggle("hidden", state.role !== "applicant");
  document.querySelectorAll("#nav-tabs .tab").forEach((tab) => {
    const roles = tab.dataset.roles;
    tab.classList.toggle("hidden", Boolean(roles && !roles.split(",").includes(state.role)));
  });
  loadDashboard();
});

document.getElementById("logout-btn").addEventListener("click", () => {
  state = { token: null, role: null, email: null };
  document.getElementById("auth-view").classList.remove("hidden");
  document.getElementById("app-view").classList.add("hidden");
  document.getElementById("user-info").classList.add("hidden");
});

// Tabs
document.querySelectorAll("#nav-tabs .tab").forEach((btn) => {
  btn.addEventListener("click", () => {
    document.querySelectorAll("#nav-tabs .tab").forEach((t) => t.classList.remove("active"));
    document.querySelectorAll(".tab-panel").forEach((p) => p.classList.remove("active"));
    btn.classList.add("active");
    document.getElementById(`tab-${btn.dataset.tab}`).classList.add("active");
    if (btn.dataset.tab === "dashboard") loadDashboard();
    if (btn.dataset.tab === "evidences") loadEvidences();
    if (btn.dataset.tab === "audit") loadAudit();
  });
});

async function loadDashboard() {
  const s = await (await fetch(`${API_BASE}/dashboard/summary`, { headers: authHeaders() })).json();
  document.getElementById("kpi-grid").innerHTML = `
    <div class="card kpi-card"><span class="kpi-label">Total postulantes</span><strong class="kpi-value">${s.total_applicants}</strong></div>
    <div class="card kpi-card"><span class="kpi-label">Cursos activos</span><strong class="kpi-value">${s.active_courses}</strong></div>
    <div class="card kpi-card"><span class="kpi-label">En riesgo alto</span><strong class="kpi-value">${s.at_risk_applicants}</strong></div>
    <div class="card kpi-card"><span class="kpi-label">Cumplimiento promedio</span><strong class="kpi-value">${s.avg_completion_pct}%</strong></div>
    <div class="card kpi-card"><span class="kpi-label">Seguimientos realizados</span><strong class="kpi-value">${s.total_followups}</strong></div>
  `;
  const rows = await (await fetch(`${API_BASE}/enrollments`, { headers: authHeaders() })).json();
  document.getElementById("enrollments-body").innerHTML = rows.map((r) => `
    <tr>
      <td>${r.id}</td><td>${r.applicant_name}</td><td>${r.program_name}</td>
      <td>${r.progress_pct}%</td><td>${r.tutor_name}</td><td>${r.status}</td>
      <td><span class="pill pill-${r.risk}">${r.risk}</span></td>
    </tr>
  `).join("");
}

document.getElementById("program-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const res = await fetch(`${API_BASE}/programs`, {
    method: "POST",
    headers: authHeaders({ "Content-Type": "application/json" }),
    body: JSON.stringify({ code: document.getElementById("prog-code").value, name: document.getElementById("prog-name").value }),
  });
  showOut("prog-result", await res.json());
});

document.getElementById("evidence-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const fd = new FormData();
  fd.append("file", document.getElementById("evidence-file").files[0]);
  const res = await fetch(`${API_BASE}/evidences/${document.getElementById("activity-id").value}`, {
    method: "POST", headers: authHeaders(), body: fd,
  });
  showOut("evidence-result", await res.json());
  loadEvidences();
});

async function loadEvidences() {
  const rows = await (await fetch(`${API_BASE}/evidences`, { headers: authHeaders() })).json();
  document.getElementById("evidences-body").innerHTML = rows.map((ev) => {
    const canReview = ["tutor", "coordinator", "admin"].includes(state.role) && ev.status === "pending";
    return `
      <tr>
        <td>${ev.id}</td><td>${ev.activity_title}</td><td>${ev.file_name}</td><td>${ev.status}</td>
        <td>
          ${canReview ? `<button class="btn btn-primary btn-sm" onclick="reviewEv(${ev.id},'approved')">Aprobar</button>
          <button class="btn btn-outline btn-sm" onclick="reviewEv(${ev.id},'rejected')">Rechazar</button>` : "-"}
        </td>
      </tr>
    `;
  }).join("");
}

window.reviewEv = async (id, status) => {
  await fetch(`${API_BASE}/evidences/${id}/review`, {
    method: "PATCH",
    headers: authHeaders({ "Content-Type": "application/json" }),
    body: JSON.stringify({ status, observations: `Revisado como ${status}` }),
  });
  loadEvidences();
  loadDashboard();
};

document.getElementById("followup-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const res = await fetch(`${API_BASE}/follow-ups`, {
    method: "POST",
    headers: authHeaders({ "Content-Type": "application/json" }),
    body: JSON.stringify({
      enrollment_id: Number(document.getElementById("fu-enrollment").value),
      channel: document.getElementById("fu-channel").value,
      outcome: document.getElementById("fu-outcome").value,
      applicant_response: document.getElementById("fu-response").value,
      observations: document.getElementById("fu-observations").value,
    }),
  });
  showOut("followup-result", await res.json());
  loadDashboard();
});

async function downloadReport(endpoint, filename) {
  const res = await fetch(`${API_BASE}${endpoint}`, { headers: authHeaders() });
  if (!res.ok) return showOut("reports-result", await res.json());
  const blob = await res.blob();
  const url = URL.createObjectURL(blob);
  const a = document.createElement("a");
  a.href = url; a.download = filename; document.body.appendChild(a); a.click(); a.remove();
  URL.revokeObjectURL(url);
  showOut("reports-result", `Descargado: ${filename}`);
}
document.getElementById("btn-track-xlsx").addEventListener("click", () => downloadReport("/reports/tracking.xlsx", "matriz_seguimiento.xlsx"));
document.getElementById("btn-track-pdf").addEventListener("click", () => downloadReport("/reports/tracking.pdf", "matriz_seguimiento.pdf"));
document.getElementById("btn-trace-xlsx").addEventListener("click", () => downloadReport("/reports/traceability.xlsx", "informe_trazabilidad.xlsx"));
document.getElementById("btn-trace-pdf").addEventListener("click", () => downloadReport("/reports/traceability.pdf", "informe_trazabilidad.pdf"));
document.getElementById("btn-app-pdf").addEventListener("click", () => downloadReport("/reports/applicant/1.pdf", "postulante_1.pdf"));
document.getElementById("btn-run-alerts").addEventListener("click", async () => {
  const res = await fetch(`${API_BASE}/alerts/run`, { method: "POST", headers: authHeaders() });
  showOut("reports-result", await res.json());
});

async function loadAudit() {
  const res = await fetch(`${API_BASE}/audit-logs`, { headers: authHeaders() });
  document.getElementById("audit-result").textContent = JSON.stringify(await res.json(), null, 2);
}
document.getElementById("btn-refresh-audit").addEventListener("click", loadAudit);
