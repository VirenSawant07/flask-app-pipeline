# Stage 1: install the runtime dependencies into a virtualenv
FROM python:3.15-slim AS build
RUN python -m venv /opt/venv
COPY requirements.txt .
RUN /opt/venv/bin/pip install --no-cache-dir -r requirements.txt \
    && /opt/venv/bin/pip uninstall -y pip

# Stage 2: runtime image with only the virtualenv and the app code
FROM python:3.15-slim
ENV PATH=/opt/venv/bin:$PATH \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    FLASK_ENV=production

# pip is only needed at build time; removing it drops its bundled packages (and their CVEs)
RUN python -m pip uninstall -y pip \
    && rm -rf /usr/local/lib/python3.*/ensurepip \
    && groupadd -r appuser && useradd -r -g appuser appuser

WORKDIR /app
COPY --from=build /opt/venv /opt/venv
COPY ./app ./app

USER appuser
EXPOSE 5000
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "3", "--access-logfile", "-", "app.main:app"]
