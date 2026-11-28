FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    DOUBAO_WORK_HOST=0.0.0.0 \
    DOUBAO_WORK_PORT=18789

WORKDIR /app
COPY pyproject.toml README.md CHANGELOG.md ./
COPY THIRD_PARTY_NOTICES.md ./
COPY licenses ./licenses
COPY doubao_work2api ./doubao_work2api
RUN pip install --no-cache-dir .

RUN useradd --create-home --uid 10001 app \
    && mkdir -p /app/accounts /app/data \
    && chown -R app:app /app

# 兼容爱快 / NAS 的 bind mount：镜像内 /app/data、/app/accounts 属主是 uid 10001，
# 但宿主机挂载目录通常是 root:root 755，非 root 进程无法创建 .settings-*.tmp，
# 启动即失败并触发重启循环。entrypoint 以 root 修正挂载目录属主后再降权到 app。
COPY docker-entrypoint.py /usr/local/bin/docker-entrypoint.py
RUN chmod 755 /usr/local/bin/docker-entrypoint.py

EXPOSE 18789
# 不设 USER：entrypoint 需要 root 修正挂载目录属主；业务进程由它降权到 uid 10001。
ENTRYPOINT ["python", "/usr/local/bin/docker-entrypoint.py"]
CMD ["python", "-m", "doubao_work2api"]
