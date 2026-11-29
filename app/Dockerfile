# Atlas-11: Multi-stage Dockerfile — vendor approach, non-root

FROM python:3.12-slim AS builder
WORKDIR /build
COPY wheels/ /build/wheels/
RUN pip install --no-cache-dir --no-index --find-links=/build/wheels/ \
    fastapi uvicorn[standard] prometheus-client psutil

FROM python:3.12-slim AS runtime
RUN groupadd -r appgroup && useradd -r -g appgroup -d /app -s /sbin/nologin appuser
WORKDIR /app
COPY --from=builder /usr/local/lib/python3.12/site-packages /usr/local/lib/python3.12/site-packages
COPY --from=builder /usr/local/bin/uvicorn /usr/local/bin/uvicorn
COPY src/ /app/app/
RUN touch /app/app/__init__.py
RUN mkdir -p /mnt/secrets && chown appuser:appgroup /mnt/secrets
RUN mkdir -p /tmp && chown appuser:appgroup /tmp
USER appuser
EXPOSE 8000
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8000/health')" || exit 1
ENTRYPOINT ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]