FROM python:3.12-slim

WORKDIR /app
COPY server.py /app/server.py

ENV HOST=0.0.0.0
ENV PORT=8787
ENV QADAM_DB_PATH=/data/qadam.sqlite3
ENV QADAM_SEED_DEMO=false
ENV KINDRED_BASE_URL=https://www.kindredoo.com/api/v1

RUN mkdir -p /data
VOLUME ["/data"]
EXPOSE 8787

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD python3 -c "import os, urllib.request; urllib.request.urlopen(f'http://127.0.0.1:{os.environ.get(\"PORT\", 8787)}/api/health', timeout=3)" || exit 1

CMD ["python3", "-u", "/app/server.py"]
