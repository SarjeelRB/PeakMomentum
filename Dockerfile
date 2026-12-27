FROM python:3.12-slim

WORKDIR /app

# Copy only the server and web assets needed at runtime (no secrets, no mobile build artifacts)
COPY server.py app.html index.html manifest.json sw.js icon-192.png icon-512.png qrcode.html ./
COPY css ./css
COPY js ./js
COPY pages ./pages

ENV HOST=0.0.0.0
ENV PORT=8080
ENV DATA_DIR=/app/backend

EXPOSE 8080

CMD ["python3", "server.py"]
