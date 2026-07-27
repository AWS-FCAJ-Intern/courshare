# Hướng dẫn Setup và Chạy hệ thống CourShare

Dưới đây là hướng dẫn chi tiết các bước để setup hạ tầng, chạy các backend service (`identity-service`, `course-service`), chạy API Gateway và khởi chạy ứng dụng frontend.

---

## Bước 1: Khởi chạy Hạ tầng Docker Compose

Hạ tầng local (PostgreSQL & Redis) được quản lý thông qua Docker Compose tại thư mục `courshare`.

1. Mở terminal và di chuyển đến thư mục hạ tầng:
   ```bash
   cd d:\App\Code\CourShare\courshare
   docker compose up -d
   ```
2. Khởi chạy các container:
   ```bash
   docker compose up -d
   ```

---

## Bước 2: Setup Database & Chạy Identity Service

1. Di chuyển vào thư mục `identity-service`:
   ```bash
   cd d:\App\Code\CourShare\identity-service
   npm run db:deploy
   mvn spring-boot:run
   ```
2. Copy file môi trường `.env` nếu chưa có:
   ```bash
   copy .env.example .env
   ```
3. Chạy migration của Prisma để tạo bảng:
   ```bash
   npm run db:deploy
   ```
4. Khởi chạy service bằng Maven (port `8081`):
   ```bash
   mvn spring-boot:run
   ```
   *Khi khởi chạy thành công, service sẽ tự động seed dữ liệu các vai trò (`STUDENT`, `INSTRUCTOR`, `ADMIN`) và 3 tài khoản mặc định.*

---

## Bước 3: Setup Database & Chạy Course Service

1. Di chuyển vào thư mục `course-service`:
   ```bash
   cd d:\App\Code\CourShare\course-service
   npm run db:deploy
   mvn spring-boot:run
   ```
2. Copy file môi trường `.env` nếu chưa có:
   ```bash
   copy .env.example .env
   ```
3. Chạy migration của Prisma để tạo bảng:
   ```bash
   npm run db:deploy
   ```
4. Khởi chạy service bằng Maven (port `8082`):
   ```bash
   mvn spring-boot:run
   ```

---

## Bước 4: Chạy API Gateway

API Gateway là cổng kết nối duy nhất của frontend, chạy trên port `8080` để định tuyến các yêu cầu tới đúng service tương ứng.

1. Di chuyển vào thư mục `api-gateway`:
   ```bash
   cd d:\App\Code\CourShare\api-gateway
   mvn spring-boot:run
   ```
2. Khởi chạy Gateway:
   ```bash
   mvn spring-boot:run
   ```

---

## Bước 5: Cài đặt & Khởi chạy Frontend Web

1. Di chuyển vào thư mục `frontend-web`:
   ```bash
   cd d:\App\Code\CourShare\frontend-web
   pnpm dev
   ```
2. Cài đặt các thư viện:
   ```bash
   pnpm install
   ```
3. Khởi động môi trường phát triển (Vite dev server):
   ```bash
   pnpm dev
   ```
4. Truy cập giao diện tại địa chỉ hiển thị trong terminal (mặc định: `http://localhost:5173`).

---

## Tài khoản dùng thử mặc định (Seeded Accounts)

Bạn có thể sử dụng các tài khoản sau trên giao diện Auth của Frontend để đăng nhập và thử nghiệm các vai trò khác nhau:

| Vai trò | Email | Mật khẩu |
| :--- | :--- | :--- |
| **Student** | `student@courshare.io` | `password123` |
| **Instructor** | `instructor@courshare.io` | `password123` |
| **Admin** | `admin@courshare.io` | `password123` |


cd D:\App\Code\CourShare\api-gateway
docker build -t api-gateway .
docker run -d -p 8080:8080 --name api-gateway-app --network courshare-network api-gateway

cd D:\App\Code\CourShare\identity-service
docker build -t identity-service .
docker run -d -p 8081:8081 --name identity-service-app --network courshare-network identity-service

cd D:\App\Code\CourShare\course-service
docker build -t course-service .
docker run -d -p 8082:8082 --name course-service-app --network courshare-network course-service

cd D:\App\Code\CourShare\payment-service
docker build -t payment-service .
docker run -d -p 8083:8083 --name payment-service-app --network courshare-network payment-service

cd D:\App\Code\CourShare\enrollment-service
docker build -t enrollment-service .
docker run -d -p 8084:8084 --name enrollment-service-app --network courshare-network enrollment-service

cd D:\App\Code\CourShare\learning-service
docker build -t learning-service .
docker run -d -p 8085:8085 --name learning-service-app --network courshare-network learning-service

cd D:\App\Code\CourShare\frontend-web
docker build -t frontend-web .
docker run -d -p 3000:80 --name frontend-web-app --network courshare-network frontend-web

courshare-shared-db.c9ekmoesqqkt.ap-southeast-1.rds.amazonaws.com:5432