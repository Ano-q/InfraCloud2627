FROM python:3.12-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY flask_app_login.py seed.py ./
ENV LOGIN_DB=/data/login.db
VOLUME /data
EXPOSE 5555
CMD ["sh", "-c", "mkdir -p /data && python seed.py && python flask_app_login.py"]
