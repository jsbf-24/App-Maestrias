import os

DATABASE_URL = os.getenv("DATABASE_URL", "sqlite:///./prep_courses.db")
SECRET_KEY = os.getenv("SECRET_KEY", "dev-secret-key-change-me")
ALGORITHM = "HS256"
ACCESS_TOKEN_EXPIRE_MINUTES = int(os.getenv("ACCESS_TOKEN_EXPIRE_MINUTES", "120"))
UPLOAD_DIR = os.getenv("UPLOAD_DIR", "./storage/evidences")
CORS_ORIGINS = [
    origin.strip()
    for origin in os.getenv("CORS_ORIGINS", "http://localhost:5500,http://127.0.0.1:5500").split(",")
    if origin.strip()
]

os.makedirs(UPLOAD_DIR, exist_ok=True)
