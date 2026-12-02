# Lecture 15 Lab: Containerized Django To-Do Application

## 1. Application Description
A full-stack **Django** To-Do web application (`todo_project`) that supports full CRUD operations (Create, View, Update/Toggle, Delete) using Django's ORM and SQLite, along with an external REST API endpoint (`/api/external/<post_id>/`).

The application is containerized using **Docker** with persistent SQLite storage mapped to the local `docker-data/` directory so tasks are preserved across container stops, removals, and recreations.

---

## 2. Technologies Used
- **Language:** Python 3.13
- **Web Framework:** Django 6.1.2
- **Database:** SQLite3 (persisted via Docker volume)
- **HTTP Client:** Requests 2.34.2
- **Frontend:** Django HTML Templates & CSS
- **Containerization:** Docker (`python:3.13-slim`)

---

## 3. Project Structure

```text
Experiment-15/
├── Dockerfile                          # Docker image build instructions
├── .dockerignore                       # Files excluded from Docker build context
├── requirements.txt                    # Python dependencies (Django, requests)
├── README.md                           # Project & Docker documentation
├── manage.py                           # Django management CLI
├── pyproject.toml                      # Project metadata
├── docker-data/                        # Host directory mounted to /app/data in container
│   └── db.sqlite3                      # Persistent SQLite database (created at runtime)
├── todo_project/                       # Django project configuration
│   ├── __init__.py
│   ├── settings.py                     # Configured with DB_PATH & ALLOWED_HOSTS
│   ├── urls.py                         # Root URL dispatcher
│   ├── wsgi.py
│   └── asgi.py
├── todo/                               # Django Todo application
│   ├── __init__.py
│   ├── models.py                       # Task model (title, completed, created_at)
│   ├── views.py                        # CRUD views + external API view
│   ├── urls.py                         # App URL routes
│   ├── admin.py
│   ├── apps.py
│   ├── utils.py                        # JSONPlaceholder API helper
│   ├── tests.py
│   ├── migrations/
│   │   ├── __init__.py
│   │   └── 0001_initial.py
│   ├── templates/
│   │   ├── partials/navbar.html
│   │   └── todo/
│   │       ├── base.html
│   │       ├── task_list.html
│   │       └── add_task.html
│   └── static/todo/css/style.css
└── src/lecture_15/__init__.py
```

---

## 4. Local Setup Instructions (Without Docker)

Run in Windows PowerShell from `Lab/Experiment-15`:

```powershell
cd "Lab/Experiment-15"

# Create and activate virtual environment
python -m venv venv
.\venv\Scripts\Activate.ps1

# Install dependencies
pip install -r requirements.txt

# Apply database migrations
python manage.py migrate

# Start local development server
python manage.py runserver
```

Local URL: `http://127.0.0.1:8000/`

---

## 5. Dockerfile Explanation

```dockerfile
FROM python:3.13-slim

ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1
ENV PORT=8000
ENV DB_PATH=/app/data/db.sqlite3

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY . .

RUN mkdir -p /app/data

EXPOSE 8000

CMD ["sh", "-c", "python manage.py migrate --noinput && python manage.py runserver 0.0.0.0:8000"]
```

- **`FROM python:3.13-slim`**: Lightweight official Python base image.
- **`ENV DB_PATH=/app/data/db.sqlite3`**: Configures `settings.py` to store the SQLite database inside `/app/data`.
- **`WORKDIR /app`**: Sets `/app` as the working directory inside the container.
- **`COPY requirements.txt .` & `RUN pip install ...`**: Copies dependencies first for Docker layer caching and installs them.
- **`COPY . .`**: Copies the application source code (excluding files listed in `.dockerignore`).
- **`RUN mkdir -p /app/data`**: Ensures the mount point directory exists.
- **`EXPOSE 8000`**: Documents that the container listens on port `8000`.
- **`CMD [...]`**: Runs database migrations on startup and starts Django bound to `0.0.0.0:8000` (accessible from outside the container).

---

## 6. Docker Image Build Command

Run in Windows PowerShell inside `Lab/Experiment-15`:

```powershell
docker build -t todo-app:v1 .
```

Verify the image:

```powershell
docker images
```

---

## 7. Docker Container Run Command

Ensure `docker-data/` exists, then run:

```powershell
docker run -d `
  --name todo-app `
  -p 8080:8000 `
  -v "${PWD}/docker-data:/app/data" `
  todo-app:v1
```

---

## 8. Application URL
Open the application in your browser at:

- **App Home (Task List):** `http://localhost:8080/`
- **Add Task:** `http://localhost:8080/add/`

---

## 9. Port Mapping Explanation
`-p 8080:8000` maps **host port `8080`** to **container port `8000`**:
- Inside the container, Django listens on `0.0.0.0:8000`.
- On your Windows host machine, you access the app via `http://localhost:8080`.

---

## 10. Volume Mapping Explanation
`-v "${PWD}/docker-data:/app/data"` mounts the local `docker-data/` folder on your host machine to `/app/data` inside the container:
- `todo_project/settings.py` reads `DB_PATH=/app/data/db.sqlite3`.
- All tasks created, updated, or deleted in the container are written directly to `docker-data/db.sqlite3` on the host.
- Because the database lives on the host filesystem, deleting the container does **not** delete your data.

---

## 11. Data Persistence Demonstration Steps

1. **Start the container:**
   ```powershell
   docker run -d --name todo-app -p 8080:8000 -v "${PWD}/docker-data:/app/data" todo-app:v1
   ```
2. **Create records:** Open `http://localhost:8080/` in your browser, go to **Add Task**, and create at least two tasks.
3. **Verify host storage:** Confirm `db.sqlite3` is created inside `docker-data/`:
   ```powershell
   Get-ChildItem .\docker-data
   ```
4. **Stop and remove the container:**
   ```powershell
   docker stop todo-app
   docker rm todo-app
   ```
5. **Recreate the container with the same volume mapping:**
   ```powershell
   docker run -d --name todo-app -p 8080:8000 -v "${PWD}/docker-data:/app/data" todo-app:v1
   ```
6. **Verify persistence:** Refresh `http://localhost:8080/` — all previously created tasks are still visible.

---

## 12. All Required Docker Commands (Windows PowerShell)

```powershell
# 1. Build image
docker build -t todo-app:v1 .

# 2. Verify image
docker images

# 3. Run container with port and volume mapping
docker run -d --name todo-app -p 8080:8000 -v "${PWD}/docker-data:/app/data" todo-app:v1

# 4. Verify running container
docker ps

# 5. View container logs
docker logs todo-app

# 6. Access container shell
docker exec -it todo-app sh

# 7. Stop container
docker stop todo-app

# 8. Remove container
docker rm todo-app
```
