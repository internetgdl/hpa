FROM python:3.11-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY main.py .

EXPOSE 8080

# 2 workers so the app can handle concurrent load + memory requests
CMD ["gunicorn", "--workers=2", "--bind=0.0.0.0:8080", "--timeout=30", "main:app"]
