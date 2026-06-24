# CourShare

Nền tảng bán khóa học — kiến trúc Microservice (Spring Boot + React + AWS).

## Cấu trúc Polyrepo

```
CourShare/
├── identity-service/     :8081
├── course-service/       :8082
├── payment-service/      :8083
├── enrollment-service/   :8084
├── learning-service/     :8085
├── api-gateway/          :8080
├── frontend-web/         :5173
├── docs/
└── docker-compose.yml
```

## Yêu cầu

- Java 21
- Maven 3.9+
- Node.js 20+ (Prisma migrations)
- Docker Desktop

## Chạy local (Phase 0)

```bash
# 1. Infrastructure
docker compose up -d

# 2. Prisma migrations (trong từng service Postgres)
cd identity-service && npm install && npm run db:deploy
cd ../course-service && npm install && npm run db:deploy
# ... lặp cho payment, enrollment, learning

# 3. Chạy service (mỗi terminal)
cd identity-service && mvn spring-boot:run
cd course-service && mvn spring-boot:run
# ...

# 4. Frontend
cd frontend-web && npm install && npm run dev
```

## Branch strategy

- `main` — stable
- `develop` — integration
- `feature/*` — feature branches

## Commit convention

`feat:` | `fix:` | `chore:` | `docs:`
