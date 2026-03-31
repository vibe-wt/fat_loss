# 🏗️ ARCHITECTURE — 系统架构设计

## 架构概览

本系统采用 **iOS 前端 + TypeScript 后端 + PostgreSQL 存储 + AI 服务** 的架构。

```
┌─────────────────────┐
│   iOS App (SwiftUI)  │
│  ┌───────┐ ┌──────┐ │
│  │Charts │ │Health│ │
│  │  UI   │ │ Kit  │ │
│  └───┬───┘ └──┬───┘ │
│      └────┬───┘     │
└───────────┼─────────┘
            │ HTTPS / REST API
            ▼
┌───────────────────────────────┐
│   TypeScript Backend (Fastify)│
│                               │
│  ┌──────────────────────────┐ │
│  │       API Layer          │ │
│  │  (Auth, Validation,      │ │
│  │   Rate Limiting)         │ │
│  └─────────┬────────────────┘ │
│            │                  │
│  ┌─────────┼────────────────┐ │
│  │    Service Layer         │ │
│  │                          │ │
│  │  ┌─────────────────────┐ │ │
│  │  │  Metabolic Engine   │ │ │
│  │  │  (BMR / TDEE)       │ │ │
│  │  └─────────────────────┘ │ │
│  │  ┌─────────────────────┐ │ │
│  │  │  Prediction Engine  │ │ │
│  │  │  (Weight Forecast)  │ │ │
│  │  └─────────────────────┘ │ │
│  │  ┌─────────────────────┐ │ │
│  │  │  AI Coach Service   │ │ │
│  │  │  (OpenAI API)       │ │ │
│  │  └─────────────────────┘ │ │
│  │  ┌─────────────────────┐ │ │
│  │  │  Data Service       │ │ │
│  │  │  (CRUD Operations)  │ │ │
│  │  └─────────────────────┘ │ │
│  └──────────────────────────┘ │
│            │                  │
│  ┌─────────┼────────────────┐ │
│  │    Data Layer (Prisma)   │ │
│  └─────────┼────────────────┘ │
└────────────┼──────────────────┘
             │
     ┌───────┴───────┐
     │               │
     ▼               ▼
┌─────────┐   ┌──────────┐
│PostgreSQL│   │  Redis   │
│ (主存储) │   │ (缓存)   │
└─────────┘   └──────────┘
```

---

## 后端模块职责

### 1. API Layer（API 层）

| 职责 | 说明 |
|------|------|
| 路由 | RESTful API 路由定义 |
| 认证 | JWT Token 认证 |
| 参数校验 | 使用 JSON Schema / Zod 校验请求参数 |
| 限流 | 防刷保护，按用户限流 |
| 错误处理 | 统一错误响应格式 |

### 2. Metabolic Engine（代谢模型引擎）

| 职责 | 说明 |
|------|------|
| BMR 计算 | Katch-McArdle / Mifflin-St Jeor 公式 |
| TDEE 计算 | BMR + TEF + NEAT + Exercise |
| 能量平衡 | Intake vs Expenditure 计算 |

**输入**：体重、体脂率、活动等级、饮食数据、运动数据

**输出**：BMR、TDEE、EnergyGap

### 3. Prediction Engine（体重预测引擎）

| 职责 | 说明 |
|------|------|
| 逐日模拟 | 基于能量平衡逐日推演体重变化 |
| 多场景预测 | 支持不同饮食/运动方案的假设分析 |
| 置信区间 | 基于数据波动估算预测的不确定性 |

**输入**：当前体重、体脂率、平均饮食、平均运动、预测天数

**输出**：每日预测体重、体脂率、BMR、TDEE 数组

### 4. AI Coach Service（AI 教练服务）

| 职责 | 说明 |
|------|------|
| 饮食分析 | 分析用户饮食结构，指出问题 |
| 减脂建议 | 生成个性化的减脂策略 |
| 周报生成 | 每周汇总用户数据，生成分析报告 |

**实现方式**：调用 OpenAI API，使用 system prompt 注入用户数据上下文。

### 5. Data Service（数据服务层）

| 职责 | 说明 |
|------|------|
| 用户管理 | 注册、登录、Profile 管理 |
| 数据 CRUD | 体重 / 饮食 / 运动数据的增删改查 |
| 数据聚合 | 按日 / 周 / 月聚合统计数据 |

---

## API 设计（核心端点）

### 认证

```
POST   /api/auth/register     # 注册
POST   /api/auth/login         # 登录
POST   /api/auth/refresh       # 刷新 Token
```

### 体重

```
POST   /api/weight             # 记录体重
GET    /api/weight?range=30d   # 获取体重历史
GET    /api/weight/trend       # 获取体重趋势统计
```

### 饮食

```
POST   /api/diet               # 记录饮食
GET    /api/diet?date=2025-01-01  # 获取当日饮食
GET    /api/diet/summary?range=7d # 获取饮食汇总
```

### 运动

```
POST   /api/exercise           # 记录运动
GET    /api/exercise?range=7d  # 获取运动历史
```

### 预测

```
POST   /api/prediction         # 生成体重预测
GET    /api/prediction/latest  # 获取最新预测结果
```

### AI 教练

```
POST   /api/coach/advice       # 获取 AI 建议
GET    /api/coach/weekly-report # 获取本周周报
```

---

## 数据模型（核心 Schema）

```prisma
model User {
  id            String   @id @default(uuid())
  email         String   @unique
  passwordHash  String
  name          String?
  gender        Gender
  birthDate     DateTime
  height        Float    // cm
  activityLevel ActivityLevel
  createdAt     DateTime @default(now())

  weights       Weight[]
  diets         Diet[]
  exercises     Exercise[]
  predictions   Prediction[]
}

model Weight {
  id        String   @id @default(uuid())
  userId    String
  user      User     @relation(fields: [userId], references: [id])
  weight    Float    // kg
  bodyFat   Float?   // %
  date      DateTime @default(now())
}

model Diet {
  id        String   @id @default(uuid())
  userId    String
  user      User     @relation(fields: [userId], references: [id])
  meal      MealType
  calories  Float    // kcal
  protein   Float    // g
  fat       Float    // g
  carbs     Float    // g
  date      DateTime @default(now())
}

model Exercise {
  id        String   @id @default(uuid())
  userId    String
  user      User     @relation(fields: [userId], references: [id])
  type      ExerciseType
  duration  Int      // minutes
  calories  Float    // kcal
  date      DateTime @default(now())
}

model Prediction {
  id        String   @id @default(uuid())
  userId    String
  user      User     @relation(fields: [userId], references: [id])
  data      Json     // 预测数据数组
  days      Int
  createdAt DateTime @default(now())
}

enum Gender {
  MALE
  FEMALE
}

enum MealType {
  BREAKFAST
  LUNCH
  DINNER
  SNACK
}

enum ExerciseType {
  RUNNING
  CYCLING
  STRENGTH
  SWIMMING
  HIIT
  OTHER
}

enum ActivityLevel {
  SEDENTARY
  LIGHT
  MODERATE
  ACTIVE
  VERY_ACTIVE
}
```

---

## 部署架构

```
┌──────────────┐
│   App Store   │   ← iOS App 分发
└──────┬───────┘
       │
       ▼
┌──────────────┐     ┌──────────────┐
│   Cloudflare  │────▶│   Railway /   │
│   (CDN/WAF)  │     │   Fly.io      │
└──────────────┘     │  (Backend)    │
                     └──────┬───────┘
                            │
                    ┌───────┴───────┐
                    │               │
                    ▼               ▼
              ┌──────────┐   ┌──────────┐
              │PostgreSQL │   │  Redis   │
              │(Supabase/ │   │(Upstash) │
              │ Neon)     │   │          │
              └──────────┘   └──────────┘
```

---

## 目录结构（建议）

```
fat_loss/
├── docs/
│   ├── PRD.md
│   ├── ALGORITHM.md
│   └── ARCHITECTURE.md
├── backend/
│   ├── src/
│   │   ├── routes/          # API 路由
│   │   ├── services/        # 业务逻辑
│   │   │   ├── metabolic.ts
│   │   │   ├── prediction.ts
│   │   │   ├── coach.ts
│   │   │   └── data.ts
│   │   ├── models/          # 数据模型
│   │   ├── utils/           # 工具函数
│   │   └── index.ts         # 入口
│   ├── prisma/
│   │   └── schema.prisma
│   ├── package.json
│   └── tsconfig.json
├── ios/
│   ├── FatLoss/
│   │   ├── Views/
│   │   ├── Models/
│   │   ├── Services/
│   │   └── FatLossApp.swift
│   └── FatLoss.xcodeproj
└── README_CN.md
```