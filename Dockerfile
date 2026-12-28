FROM python:3.12-slim

WORKDIR /app

COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt

COPY server.py ./

ENV HOST=0.0.0.0
ENV PORT=8080
ENV PUBLIC_MODE=true
ENV FIREBASE_PROJECT_ID=peakmomentum-194c9
ENV GEMINI_MODEL=gemini-3.5-flash-lite

EXPOSE 8080

CMD ["python3", "server.py"]
