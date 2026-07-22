---
name: CourShare Project Plan
overview: "Kế hoạch triển khai CourShare theo hướng code-first: Polyrepo (mỗi service là project độc lập trong folder CourShare), Prisma cho DB migration, phát triển local với Docker Compose, AWS ở cuối."
todos:
  - id: phase-0-scaffold
    content: "Phase 0: Tạo Polyrepo structure (mỗi service 1 folder độc lập), Prisma init, docker-compose cơ bản (Postgres + Redis)"
    status: completed
  - id: phase-1-design
    content: "Phase 1: Viết BRD, Bounded Context, ERD từng service, OpenAPI specs, event schemas trong docs/"
    status: pending
  - id: phase-2-local-infra
    content: "Phase 2: Docker Compose đầy đủ (LocalStack SQS, api-gateway routing, Prisma migrate cho 4 Postgres DBs)"
    status: pending
  - id: phase-3-identity
    content: "Phase 3: Identity Service — auth APIs, JWT, RBAC, Redis refresh token blacklist"
    status: completed
  - id: phase-4-course
    content: "Phase 4: Course Service — CRUD course/category/section/lesson, publish flow"
    status: completed
  - id: phase-5-payment
    content: "Phase 5: Payment Service — Stripe checkout, webhook, publish course.purchased event"
    status: pending
  - id: phase-6-enrollment
    content: "Phase 6: Enrollment Service — consume payment event, enrollment APIs, publish enrollment.created"
    status: pending
  - id: phase-7-learning
    content: "Phase 7: Learning Service — progress tracking, consume enrollment event"
    status: pending
  - id: phase-8-frontend
    content: "Phase 8: React SPA — student/instructor/admin portals với role-based routing"
    status: pending
  - id: phase-9-testing
    content: "Phase 9: Unit + integration tests (Testcontainers), security tests, Postman collection"
    status: pending
  - id: phase-10-aws
    content: "Phase 10 (cuối): AWS — IAM, ECR, ECS Fargate, RDS, SQS, API Gateway, CloudFront, CI/CD, CloudWatch"
    status: pending
isProject: false
---

# Kế hoạch dự án CourShare

Dựa trên [planning.md](d:\App\Code\CourShare\planning.md), dự án hiện **chưa có code** — chỉ có tài liệu planning. Kế hoạch dưới đây **đảo thứ tự Epic 2/3 (AWS) xuống cuối**, ưu tiên hiểu kiến trúc và xây dựng services trên local trước khi deploy.

---

## Nguyên tắc triển khai

| Nguyên tắc | Giải thích |
|---|---|
| **Local-first** | Mọi service chạy được trên máy dev trước khi lên AWS |
| **Polyrepo** | Mỗi service là **project độc lập** (own `pom.xml`, Dockerfile, CI) trong folder con của `CourShare/` — có thể tách thành GitHub repo riêng sau |
| **Prisma migrations** | Schema DB quản lý bằng Prisma Migrate; Spring Boot dùng JPA đọc/ghi DB (entity mirror schema Prisma) |
| **Database per service** | Mỗi service có Postgres DB riêng (Learning: Postgres local → DynamoDB trên AWS) |
| **AWS cuối cùng** | Chỉ wire SQS, RDS, ECS, API Gateway khi business flow đã chạy local |
| **MVP trước** | Student flow: register → browse → pay → learn; Instructor: tạo/publish course |

---

## Kiến trúc tổng thể

```mermaid
flowchart TB
    subgraph clients [Clients]
        WebApp["React SPA\nStudent / Instructor / Admin"]
    end

    subgraph gateway_layer [Gateway Layer]
        LocalGW["Local: Spring Cloud Gateway\nPort 8080"]
        AWSGW["Production: AWS HTTP API Gateway\n+ Lambda Authorizer"]
    end

    subgraph services [Microservices - Spring Boot]
        Identity["Identity Service\n:8081"]
        Course["Course Service\n:8082"]
        Payment["Payment Service\n:8083"]
        Enrollment["Enrollment Service\n:8084"]
        Learning["Learning Service\n:8085"]
    end

    subgraph infra_local [Local Infra - Docker Compose]
        PG["PostgreSQL\n5 databases"]
        Redis["Redis"]
        LocalStack["LocalStack\nSQS/SNS optional"]
    end

    subgraph infra_aws [AWS - Phase cuối]
        ECS["ECS Fargate"]
        RDS["RDS PostgreSQL"]
        SQS["SQS + DLQ"]
        S3["S3 + CloudFront"]
        DDB["DynamoDB"]
        CW["CloudWatch"]
    end

    WebApp --> LocalGW
    WebApp --> AWSGW
    LocalGW --> Identity
    LocalGW --> Course
    LocalGW --> Payment
    LocalGW --> Enrollment
    LocalGW --> Learning

    AWSGW --> ECS
    Identity --> PG
    Course --> PG
    Payment --> PG
    Enrollment --> PG
    Learning --> DDB

    Payment -->|"course.purchased"| SQS
    SQS --> Enrollment
    Enrollment -->|"enrollment.created"| SQS
    SQS --> Learning
```

---

## Event flow (async giữa services)

```mermaid
sequenceDiagram
    participant User
    participant Payment as PaymentService
    participant SQS
    participant Enrollment as EnrollmentService
    participant Learning as LearningService

    User->>Payment: POST /checkout/session
    Payment->>User: Stripe Checkout URL
    Note over Payment: Stripe webhook
    Payment->>SQS: course.purchased
    SQS->>Enrollment: consume event
    Enrollment->>Enrollment: create enrollment record
    Enrollment->>SQS: enrollment.created
    SQS->>Learning: consume event
    Learning->>Learning: init progress record
```

**Local:** dùng [LocalStack](https://localstack.cloud/) hoặc RabbitMQ thay SQS. **Production:** SQS + DLQ như mô tả Epic 6/7 trong planning.

---

## Cấu trúc codebase — Polyrepo trong folder CourShare

`CourShare/` là **workspace container** — orchestrate local dev qua `docker-compose.yml` và docs chung. Mỗi service/gateway/frontend là **repo độc lập** (build, test, deploy riêng).

```
CourShare/                         # Workspace folder (meta-repo hoặc folder cha)
├── docker-compose.yml             # Orchestration local — reference từng service
├── docker-compose.override.yml
├── docs/                          # Tài liệu thiết kế chung (Epic 1)
│   ├── brd/
│   ├── architecture/
│   ├── api/                       # OpenAPI specs từng service
│   └── adr/
├── planning.md
├── README.md                      # Hướng dẫn clone + chạy toàn bộ stack
│
├── identity-service/              # ← Project độc lập #1
├── course-service/                # ← Project độc lập #2
├── payment-service/               # ← Project độc lập #3
├── enrollment-service/            # ← Project độc lập #4
├── learning-service/              # ← Project độc lập #5
├── api-gateway/                   # ← Project độc lập #6
└── frontend-web/                  # ← Project độc lập #7 (React)
```

### Quản lý Polyrepo

| Khía cạnh | Cách làm |
|---|---|
| **Git** | Mỗi folder có `.git` riêng (7 repos) HOẶC dùng **git submodules** trong meta-repo `CourShare` |
| **Build** | Mỗi service: `mvn package` độc lập trong folder của nó |
| **CI/CD** | Mỗi repo có pipeline riêng (Phase 10) — chỉ build/deploy service thay đổi |
| **Shared code** | Event schema: copy Java record vào từng service, hoặc publish Maven artifact `courshare-events` lên GitHub Packages |
| **Local dev** | Root `docker-compose.yml` build context trỏ vào `./identity-service`, `./course-service`, ... |

### Cấu trúc mỗi Spring service (ví dụ identity-service)

```
identity-service/
├── prisma/
│   ├── schema.prisma              # Source of truth cho DB schema
│   └── migrations/                # Prisma Migrate history
├── package.json                   # Chỉ chứa Prisma CLI (dev dependency)
├── src/main/java/com/courshare/identity/
│   ├── IdentityServiceApplication.java
│   ├── config/                    # Security, JWT, Redis, JPA
│   ├── domain/                    # JPA Entity + Repository
│   ├── application/               # Business logic
│   ├── api/                       # Controller, DTO, mapper
│   └── infrastructure/            # SQS, external HTTP clients
├── src/main/resources/
│   ├── application.yml
│   └── application-local.yml
├── src/test/java/...
├── Dockerfile
├── pom.xml                        # Dependencies riêng — không inherit parent POM chung
└── README.md
```

### Prisma + Spring Boot — workflow migration

Prisma **không có Java Client** — dùng làm **migration tool**, Spring JPA làm data access.

```mermaid
flowchart LR
    PrismaSchema["prisma/schema.prisma\n(source of truth)"]
    PrismaMigrate["npx prisma migrate dev"]
    PostgresDB["PostgreSQL\n(identity_db, ...)"]
    JPAEntities["JPA Entity classes\n(mirror Prisma models)"]
    SpringBoot["Spring Boot Service"]

    PrismaSchema --> PrismaMigrate --> PostgresDB
    PrismaSchema -.->|"manual sync hoặc doc"| JPAEntities
    JPAEntities --> SpringBoot
    SpringBoot --> PostgresDB
```

**Quy trình khi thay đổi schema:**

1. Sửa `prisma/schema.prisma` trong service tương ứng
2. Chạy `npx prisma migrate dev --name <ten_migration>` trong folder service
3. Cập nhật JPA Entity trong `domain/` cho khớp schema mới
4. Commit cả `prisma/migrations/` và Java entity changes

**package.json tối thiểu mỗi service (Postgres):**

```json
{
  "devDependencies": {
    "prisma": "^6.0.0"
  },
  "scripts": {
    "db:migrate": "prisma migrate dev",
    "db:deploy": "prisma migrate deploy",
    "db:studio": "prisma studio"
  }
}
```

**schema.prisma mẫu (identity-service):**

```prisma
generator client {
  provider = "prisma-client-js"   // Bắt buộc khai báo, không dùng trong Java
}

datasource db {
  provider = "postgresql"
  url      = env("DATABASE_URL")  // identity_db connection string
}

model User {
  id           String   @id @default(uuid())
  email        String   @unique
  passwordHash String   @map("password_hash")
  createdAt    DateTime @default(now()) @map("created_at")
  userRoles    UserRole[]
  @@map("users")
}
// ... Role, Permission, UserRole
```

**Lưu ý Learning Service:** Prisma không hỗ trợ DynamoDB. Local dùng Postgres + Prisma; khi lên AWS Phase 10 chuyển sang DynamoDB với AWS SDK (schema quản lý bằng CloudFormation/Terraform, không qua Prisma).

### Frontend: 1 app, 3 portal theo role

`frontend-web/` là project React độc lập — route guard theo role (`STUDENT`, `INSTRUCTOR`, `ADMIN`).

### Shared events (cross-service)

Không có shared Maven module trong Polyrepo. Mỗi service copy Java record event vào `domain/event/` hoặc publish artifact `courshare-events` lên registry khi schema ổn định.

---

## Spring dependencies theo từng service

Stack chung: **Java 21**, **Spring Boot 3.4.x**, **Maven**, **PostgreSQL**.

### Bảng dependency cơ bản (tất cả services)

| Dependency | Artifact | Mục đích |
|---|---|---|
| Web | `spring-boot-starter-web` | REST API |
| Validation | `spring-boot-starter-validation` | Bean validation (`@Valid`) |
| Actuator | `spring-boot-starter-actuator` | Health check `/actuator/health` |
| JPA | `spring-boot-starter-data-jpa` | ORM truy cập DB (mirror Prisma schema) |
| PostgreSQL | `org.postgresql:postgresql` | JDBC driver |
| OpenAPI | `org.springdoc:springdoc-openapi-starter-webmvc-ui:2.x` | Swagger UI |
| Lombok | `org.projectlombok:lombok` (optional) | Giảm boilerplate |
| Test | `spring-boot-starter-test` | JUnit 5, MockMvc |
| Testcontainers | `org.testcontainers:postgresql`, `org.testcontainers:junit-jupiter` | Integration test |

---

### 1. identity-service

| Dependency | Artifact | Mục đích |
|---|---|---|
| Security | `spring-boot-starter-security` | Auth filter, password encoder |
| Redis | `spring-boot-starter-data-redis` | Refresh token blacklist, session cache |
| JWT | `io.jsonwebtoken:jjwt-api:0.12.x` + `jjwt-impl` + `jjwt-jackson` | Access/refresh token |
| BCrypt | (built-in Spring Security) | Hash password |

**Java packages gợi ý:**

```
com.courshare.identity
├── config          SecurityConfig, JwtConfig, RedisConfig
├── domain          User, Role, Permission + JpaRepository
├── application     AuthService, ProfileService, TokenService
├── api             AuthController, ProfileController, DTO
└── infrastructure  (none hoặc email sender sau)
```

---

### 2. course-service

| Dependency | Artifact | Mục đích |
|---|---|---|
| Security | `spring-boot-starter-security` | JWT filter — đọc `X-User-Id`, `X-User-Role` từ gateway |
| WebClient | `spring-boot-starter-webflux` (optional) | Gọi Identity service nếu cần validate |

**Java packages:**

```
com.courshare.course
├── config          SecurityConfig, JpaConfig
├── domain          Course, Category, Section, Lesson + Repository
├── application     CourseService, CategoryService, LessonService
├── api             CourseController, CategoryController, DTO
└── infrastructure  (S3 presigned URL upload — Phase 10)
```

---

### 3. payment-service

| Dependency | Artifact | Mục đích |
|---|---|---|
| Security | `spring-boot-starter-security` | JWT filter + webhook endpoint public |
| Stripe | `com.stripe:stripe-java:24.x` | Checkout Session, webhook verify |
| AWS SQS | `io.awspring.cloud:spring-cloud-aws-starter-sqs:3.x` | Publish `course.purchased` event |
| AWS BOM | `io.awspring.cloud:spring-cloud-aws-dependencies:3.x` (import) | Version alignment |

**Java packages:**

```
com.courshare.payment
├── config          SecurityConfig, StripeConfig, SqsConfig
├── domain          Transaction + Repository
├── application     CheckoutService, TransactionService, WebhookService
├── api             CheckoutController, WebhookController, DTO
└── infrastructure  SqsEventPublisher, StripeClient
```

---

### 4. enrollment-service

| Dependency | Artifact | Mục đích |
|---|---|---|
| Security | `spring-boot-starter-security` | JWT filter |
| AWS SQS | `spring-cloud-aws-starter-sqs` | Consume `course.purchased`, publish `enrollment.created` |

**Java packages:**

```
com.courshare.enrollment
├── config          SecurityConfig, SqsConfig
├── domain          Enrollment + Repository
├── application     EnrollmentService
├── api             EnrollmentController, DTO
└── infrastructure  SqsEventConsumer, SqsEventPublisher
```

---

### 5. learning-service

| Dependency | Artifact | Mục đích |
|---|---|---|
| Security | `spring-boot-starter-security` | JWT filter |
| AWS SQS | `spring-cloud-aws-starter-sqs` | Consume `enrollment.created` |
| AWS DynamoDB | `io.awspring.cloud:spring-cloud-aws-starter-dynamodb:3.x` | Progress storage — **chỉ AWS phase** |
| JPA + Postgres | (local dev) | Progress storage local với Prisma |

**Java packages:**

```
com.courshare.learning
├── config          SecurityConfig, SqsConfig, DynamoDbConfig (AWS)
├── domain          LessonProgress, CourseProgress + Repository
├── application     ProgressService, CompletionService
├── api             ProgressController, LearningController, DTO
└── infrastructure  SqsEventConsumer, DynamoDbRepository (AWS)
```

---

### 6. api-gateway

| Dependency | Artifact | Mục đích |
|---|---|---|
| Gateway | `org.springframework.cloud:spring-cloud-starter-gateway` | Route, filter, load balance |
| Actuator | `spring-boot-starter-actuator` | Health check |
| Cloud BOM | `org.springframework.cloud:spring-cloud-dependencies:2024.0.x` (import) | Version alignment |

**Không cần:** JPA, PostgreSQL, Prisma — gateway chỉ route, không có DB.

**Java packages:**

```
com.courshare.gateway
├── config          RouteConfig, CorsConfig
├── filter          JwtForwardFilter, LoggingFilter
└── ApiGatewayApplication
```

**Route config (`application.yml`):**

```yaml
spring:
  cloud:
    gateway:
      routes:
        - id: identity
          uri: http://identity-service:8081
          predicates: [Path=/auth/**, /profile/**]
        - id: course
          uri: http://course-service:8082
          predicates: [Path=/courses/**, /categories/**]
        # ... payment, enrollment, learning
```

---

### pom.xml — dependencyManagement chung (copy vào mỗi service)

Mỗi service tự quản lý `pom.xml`, không dùng parent multi-module. Copy block sau để version nhất quán:

```xml
<properties>
  <java.version>21</java.version>
  <spring-boot.version>3.4.1</spring-boot.version>
  <spring-cloud.version>2024.0.0</spring-cloud.version>
  <spring-cloud-aws.version>3.3.0</spring-cloud-aws.version>
  <jjwt.version>0.12.6</jjwt.version>
  <stripe.version>24.16.0</stripe.version>
</properties>
```

---

## Lộ trình theo Phase (AWS ở cuối)

### Phase 0 — Khởi tạo Polyrepo skeleton (1–2 ngày)

- Tạo 7 folder project độc lập trong `CourShare/` (5 services + gateway + frontend)
- Mỗi Spring service: `pom.xml` riêng, `prisma init`, `package.json` cho Prisma CLI
- Root `docker-compose.yml` + `README.md` hướng dẫn chạy stack
- Branch strategy mỗi repo: `main` / `develop` / `feature/*`
- PR template, commit convention `feat|fix|chore|docs`

**Deliverable:** `docker compose up postgres redis` chạy được; mỗi service bootstrap Spring Boot + Prisma connect thành công.

---

### Phase 1 — Business Analysis & System Design (Epic 1)

Theo [planning.md Epic 1](d:\App\Code\CourShare\planning.md):

- **1.1 Requirements:** user roles (Student, Instructor, Admin), user stories, MVP scope
- **1.2 System Design:**
  - Bounded Context map cho 5 services
  - ERD riêng từng service (không shared tables)
  - OpenAPI contract draft trong `docs/api/`
  - Event schema JSON — copy vào từng service cần publish/consume

**MVP scope đề xuất (v1):**

| Có | Chưa (v2) |
|---|---|
| Register/Login/JWT | Forgot password email |
| CRUD course + publish | Course moderation workflow |
| Stripe test checkout | Refund |
| Enrollment sau payment | Certificate |
| Progress tracking cơ bản | Reviews/ratings |
| Student + Instructor UI | Admin analytics nâng cao |

**Deliverable:** `docs/brd/`, diagram trong `docs/architecture/`, OpenAPI specs.

---

### Phase 2 — Local Infrastructure (thay Epic 2.4 trước AWS)

**Docker Compose services:**

| Container | Port | Mục đích |
|---|---|---|
| postgres | 5432 | DB: `identity_db`, `course_db`, `payment_db`, `enrollment_db` |
| redis | 6379 | Session/cache (Identity) |
| localstack | 4566 | SQS/SNS mock |
| api-gateway | 8080 | Route tới services |
| identity-service | 8081 | |
| course-service | 8082 | |
| payment-service | 8083 | |
| enrollment-service | 8084 | |
| learning-service | 8085 | DynamoDB local hoặc in-memory trước |

**Gateway routing (local):**

```
/auth/**          → identity-service:8081
/courses/**       → course-service:8082
/checkout/**      → payment-service:8083
/enrollments/**   → enrollment-service:8084
/progress/**      → learning-service:8085
```

**Deliverable:** `docker-compose.yml`, Prisma migrations (`prisma migrate dev`) cho identity/course/payment/enrollment DBs, health check `/actuator/health` mỗi service.

---

### Phase 3 — Identity Service (Epic 4) — Nền tảng

Implement theo planning:

- Tables: `users`, `roles`, `permissions`, `user_roles`
- APIs: register, login, refresh, logout, profile
- JWT access (15m) + refresh (7d), bcrypt password
- RBAC middleware; expose `GET /auth/validate` cho gateway
- Redis: refresh token blacklist

**Tại sao làm trước:** mọi service khác cần JWT validation và user context header (`X-User-Id`, `X-User-Role`).

---

### Phase 4 — Course Service (Epic 5)

- CRUD course, category, section, lesson
- Publish/unpublish; filter + pagination
- Instructor-only mutations; public read cho published courses
- Stats cơ bản (`GET /courses/:id/stats`) — có thể aggregate từ Enrollment sau

---

### Phase 5 — Payment Service (Epic 7)

- Stripe Checkout Session (test mode — miễn phí)
- Webhook verify signature
- Transaction table
- Publish `course.purchased` event (LocalStack SQS local)

**Thứ tự:** Payment trước Enrollment vì enrollment được trigger bởi payment event.

---

### Phase 6 — Enrollment Service (Epic 6)

- Consumer `course.purchased` → tạo enrollment
- APIs: `GET /enrollments/me`, check enrolled
- Publish `enrollment.created`
- DLQ pattern (config LocalStack trước, AWS sau)

---

### Phase 7 — Learning Service (Epic 8)

- Consumer `enrollment.created` → khởi tạo progress
- APIs: save progress, continue learning, mark complete
- **Local:** lưu progress trong Postgres hoặc in-memory
- **AWS phase:** migrate sang DynamoDB (on-demand, chi phí thấp khi ít traffic)

---

### Phase 8 — Frontend (Epic 9–11)

Stack: **React + Vite + TypeScript + React Router + TanStack Query**

| Feature | Route gợi ý | Service |
|---|---|---|
| Auth | `/login`, `/register` | Identity |
| Home/Search | `/`, `/courses` | Course |
| Course detail | `/courses/:id` | Course + Enrollment check |
| Checkout | redirect Stripe | Payment |
| Learning | `/learn/:courseId` | Learning + Course |
| Instructor dashboard | `/instructor/*` | Course |
| Admin | `/admin/*` | Identity + Course |

- API client gọi qua gateway `localhost:8080`
- Lưu JWT trong httpOnly cookie hoặc memory + refresh flow

---

### Phase 9 — Testing (Epic 12)

Song song mỗi phase, tích lũy ở đây:

- **Unit:** JUnit 5 + Mockito cho `application/` layer
- **Integration:** Testcontainers (Postgres, LocalStack SQS)
- **API:** Postman/Newman collection từ OpenAPI
- **Security:** JWT expired/tampered, RBAC unauthorized
- **Performance (optional):** k6 script — 100 concurrent users

Target coverage >80% ở business logic layer (không cần 80% toàn repo).

---

### Phase 10 — AWS Infrastructure & Production (Epic 2, 3, 13) — CUỐI CÙNG

Chỉ bắt đầu khi **toàn bộ flow chạy ổn trên Docker Compose**.

#### 10.1 AWS Account & Cost Control (Epic 2.1)

- IAM user/role least privilege, ECS Task Roles
- Budget alerts $10 / $30 / $50
- Billing alert qua SNS + email

#### 10.2 Containerization & Registry (Epic 2.4)

- Multi-stage Dockerfile mỗi service
- Push lên ECR (Free Tier 500MB)

#### 10.3 Network & Compute

```mermaid
flowchart LR
    subgraph vpc [VPC]
        subgraph public_subnet [Public Subnet]
            ALB["ALB / API Gateway VPC Link"]
        end
        subgraph private_subnet [Private Subnet]
            ECS["ECS Fargate Tasks"]
            RDS["RDS PostgreSQL\nMulti-DB hoặc 1 instance nhiều schema"]
        end
    end

    Internet --> CloudFront
    CloudFront --> S3["S3 - Frontend static"]
    Internet --> APIGW["HTTP API Gateway"]
    APIGW --> ALB
    ALB --> ECS
    ECS --> RDS
    ECS --> SQS
    ECS --> DDB["DynamoDB"]
```

- **ECS Fargate Spot** để giảm chi phí (~$5–15/tháng theo planning)
- RDS `db.t3.micro` Single-AZ (Free Tier 12 tháng)
- Redis: tạm chạy trên EC2 t3.micro thay ElastiCache để tiết kiệm

#### 10.4 API Gateway (Epic 3)

- HTTP API (rẻ hơn REST API ~70%)
- Lambda Authorizer validate JWT từ Identity Service
- CORS, throttling, VPC Link tới private ECS
- Route 53 custom domain + ACM certificate

#### 10.4 CI/CD (Epic 2.3)

- CodePipeline + CodeBuild: lint → test → build image → push ECR → deploy ECS
- `buildspec.yml` trong `infra/`
- Rollback: ECS task definition revision trước

#### 10.5 Observability (Epic 2.5 + 13.3)

- CloudWatch Logs từng service
- Alarms: CPU, memory, 5xx rate
- X-Ray tracing (Free Tier 100k traces/tháng)
- Secrets Manager: DB password, Stripe keys

#### 10.6 Frontend production

- Build React → S3 bucket
- CloudFront CDN (Free Tier 1TB transfer)
- HTTPS qua ACM

**Ước tính chi phí:** ~$20–50/tháng dev/learning như bảng trong planning.md. **Tắt ECS tasks/RDS khi không học.**

---

## Thứ tự ưu tiên học kiến trúc

```mermaid
gantt
    title CourShare Learning Roadmap
    dateFormat YYYY-MM-DD
    section Design
    Epic1_SystemDesign           :e1, 2026-06-23, 5d
    section Codebase
    Phase0_RepoStructure         :p0, after e1, 2d
    section LocalDev
    Phase2_DockerCompose         :p2, after p0, 3d
    Phase3_Identity              :p3, after p2, 5d
    Phase4_Course                :p4, after p3, 5d
    Phase5_Payment               :p5, after p4, 4d
    Phase6_Enrollment            :p6, after p5, 3d
    Phase7_Learning              :p7, after p6, 3d
    section Frontend
    Phase8_Frontend              :p8, after p4, 10d
    section Quality
    Phase9_Testing               :p9, after p7, 5d
    section AWS
    Phase10_AWS_Deploy           :p10, after p9, 10d
```

---

## Quyết định kiến trúc quan trọng (ADR nên ghi lại)

1. **Polyrepo vs Monorepo** → Polyrepo: mỗi service folder độc lập trong `CourShare/`, CI/CD riêng
2. **DB Migration:** Prisma Migrate (schema source of truth) + Spring JPA (data access)
3. **Local gateway:** Spring Cloud Gateway; **Production:** AWS HTTP API Gateway + Lambda Authorizer
4. **DB Learning:** Postgres + Prisma local → DynamoDB trên AWS (Phase 10)
5. **Payment:** Stripe test mode (không dùng AWS Payment services)
6. **Message bus:** LocalStack SQS local → AWS SQS production
7. **Frontend:** 1 SPA 3 role (`frontend-web/`) thay vì 3 app riêng (MVP)

---

## Bước tiếp theo ngay sau khi approve plan

1. Scaffold 7 folder Polyrepo trong `CourShare/` (Phase 0)
2. Viết BRD + Bounded Context diagram (Phase 1)
3. Tạo `docker-compose.yml` với Postgres + Redis
4. Bootstrap `identity-service`: Spring Boot + Prisma schema + migration đầu tiên
