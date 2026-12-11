# The app as a container (a self-contained package that runs the same on any machine with Docker).
#
#   docker compose up --build              # easiest; see docker-compose.yml
#   docker build -t my-app . && docker run --rm -p 8200:8200 -v "$PWD/data:/app/data" my-app
#
# Keys and data are NOT put inside the image: keys come in as environment variables and data/ is
# mounted from this folder at runtime (see .dockerignore). Adapted from docent's setup.
FROM python:3.12-slim

ENV APP_HOST=0.0.0.0 \
    APP_PORT=8200 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

WORKDIR /app

# Install the Python packages first, so rebuilding after a code change is quick.
COPY requirements.txt .
RUN pip install -r requirements.txt

COPY . .

EXPOSE 8200
CMD ["python", "server.py"]
