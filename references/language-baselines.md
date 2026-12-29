# 语言生态参考（Language Baselines）

AI 初始化项目时，根据检测到的语言/框架/构建系统，从以下映射表选取对应的规范基线、常用命令、命名示例和标准目录结构。

> 由 `SKILL.md` 的「智能定制 `team-standard.md`」步骤引用，以减少 `SKILL.md` 的上下文体积。

## 语言 → 规范基线

| 检测到的语言 | 推荐的规范基线 |
|------------|-------------|
| Java / Kotlin | 《阿里巴巴 Java 开发手册》（p3c IDE 插件可实时提示） |
| Python | PEP 8 + Black（格式化）/ Ruff（lint） |
| TypeScript / JavaScript | Airbnb Style Guide 或 Standard JS |
| Go | Effective Go + `gofmt` / `go vet` |
| Rust | Rust API Guidelines + `rustfmt` / `clippy` |
| Ruby | Ruby Style Guide + RuboCop |
| C# | Microsoft C# Coding Conventions |
| C / C++ | 项目既有风格（`clang-format` 配置） |
| Elixir | Elixir Style Guide + `mix format` |

## 构建系统 → 常用命令

| 构建系统 | 构建 | 测试 | 启动 | Lint |
|---------|------|------|------|------|
| npm / yarn / pnpm | `npm run build` | `npm test` | `npm run dev` | `npm run lint` |
| Maven | `mvn compile` | `mvn test` | `mvn spring-boot:run` | `mvn checkstyle:check` |
| Gradle | `./gradlew build` | `./gradlew test` | `./gradlew bootRun` | `./gradlew check` |
| go mod | `go build` | `go test ./...` | `go run .` | `golangci-lint run` |
| Cargo | `cargo build` | `cargo test` | `cargo run` | `cargo clippy` |
| pip / poetry | — | `pytest` | `python -m <module>` | `ruff check` |

## 语言 → 命名示例

### Java / Kotlin
| 类型 | 示例 | 风格 |
|------|------|------|
| 类名 | `UserController`、`OrderServiceImpl` | PascalCase |
| 方法名 | `getUserById`、`createOrder` | camelCase |
| 常量 | `DEFAULT_PAGE_SIZE`、`MAX_RETRY_COUNT` | UPPER_SNAKE_CASE |
| 包名 | `com.company.project` | 小写点分隔 |

### Python
| 类型 | 示例 | 风格 |
|------|------|------|
| 类名 | `UserService`、`OrderRepository` | PascalCase |
| 函数 | `get_user_by_id`、`create_order` | snake_case |
| 常量 | `DEFAULT_TIMEOUT`、`MAX_CONNECTIONS` | UPPER_SNAKE_CASE |
| 模块 | `user_service`、`order_utils` | snake_case |

### TypeScript / JavaScript
| 类型 | 示例 | 风格 |
|------|------|------|
| 接口/组件 | `UserProfile`、`OrderList` | PascalCase |
| 函数 | `getUserById`、`fetchOrderList` | camelCase |
| 常量 | `API_BASE_URL`、`MAX_PAGE_SIZE` | UPPER_SNAKE_CASE |
| 文件名 | `UserProfile.tsx`、`useUserData.ts` | PascalCase（组件）/ camelCase（工具） |

### Go
| 类型 | 示例 | 风格 |
|------|------|------|
| 导出类型 | `UserService`、`OrderHandler` | PascalCase（首字母大写） |
| 非导出函数 | `parseRequest`、`validateInput` | camelCase（首字母小写） |
| 常量 | `maxRetries`、`defaultTimeout` | camelCase |
| 包名 | `userservice`、`orderutils` | 小写无分隔（简短） |

### Rust
| 类型 | 示例 | 风格 |
|------|------|------|
| 类型 | `UserService`、`OrderId` | PascalCase |
| 函数 | `get_user`、`create_order` | snake_case |
| 常量 | `MAX_RETRIES`、`DEFAULT_PORT` | UPPER_SNAKE_CASE |
| crate | `user_service`、`order_api` | snake_case |

### Ruby
| 类型 | 示例 | 风格 |
|------|------|------|
| 类/模块 | `UserService`、`OrderRepository` | PascalCase |
| 方法 | `find_by_id`、`create_order` | snake_case |
| 常量 | `MAX_RETRIES`、`DEFAULT_PORT` | UPPER_SNAKE_CASE |
| 文件名 | `user_service.rb`、`order_repository.rb` | snake_case |

### C#
| 类型 | 示例 | 风格 |
|------|------|------|
| 类/接口 | `UserService`、`IOrderRepository` | PascalCase（接口加 `I` 前缀） |
| 方法 | `GetById`、`CreateOrderAsync` | PascalCase |
| 常量 | `MaxRetries`、`DefaultTimeout` | PascalCase |
| 命名空间 | `Company.Project.Services` | PascalCase 点分隔 |

### C / C++
| 类型 | 示例 | 风格 |
|------|------|------|
| 函数 | `get_user_by_id`、`create_order` | snake_case |
| 类型/类 | `UserService`、`OrderRepository` | PascalCase |
| 常量/宏 | `MAX_RETRIES`、`DEFAULT_PORT` | UPPER_SNAKE_CASE |
| 文件名 | `user_service.h`、`order_repo.cpp` | snake_case |

### Elixir
| 类型 | 示例 | 风格 |
|------|------|------|
| 模块 | `UserService`、`OrderRepository` | PascalCase |
| 函数 | `get_user_by_id`、`create_order` | snake_case |
| 原子 | `:ok`、`:error`、`:not_found` | snake_case |
| 文件名 | `user_service.ex`、`order_repo.ex` | snake_case |

## 框架 → 标准目录结构

### Spring Boot (Java/Kotlin)
```
src/main/java/com/company/project/
├── controller/    ← REST 控制器
├── service/       ← 业务逻辑层
├── mapper/        ← 数据访问层（MyBatis）
├── config/        ← 配置类
└── model/         ← 实体/DTO
模块划分：*-api（接口定义）/ *-biz（业务实现）/ *-dal（数据访问）
```

### React (TypeScript)
```
src/
├── components/    ← 可复用组件
├── pages/         ← 页面级组件（路由入口）
├── hooks/         ← 自定义 Hook
├── services/      ← API 调用封装
├── stores/        ← 状态管理
├── types/         ← 类型定义
└── utils/         ← 工具函数
```

### Vue 3 (Composition API)
```
src/
├── components/    ← 可复用组件（.vue 单文件组件）
├── views/         ← 页面视图
├── composables/   ← 组合式函数
├── stores/        ← Pinia 状态管理
├── api/           ← API 调用封装
└── utils/         ← 工具函数
```

### Express / NestJS (Node.js)
```
src/
├── controllers/   ← 路由处理器
├── services/      ← 业务逻辑
├── middleware/     ← 中间件
├── routes/        ← 路由定义
└── models/        ← 数据模型
```

### Go（标准项目布局）
```
cmd/server/        ← 入口 main.go
internal/
├── handler/       ← HTTP/RPC 处理器
├── service/       ← 业务逻辑
├── repository/    ← 数据访问
└── model/         ← 数据模型
pkg/               ← 可被外部引用的公共库
```

### Django (Python)
```
project/
├── views/         ← 视图函数/类
├── models/        ← 数据模型
├── serializers/   ← DRF 序列化器
├── urls/          ← URL 路由配置
└── services/      ← 业务逻辑层
```

## 构建文件 → 语言生态

| 检测依据 | 判定的语言/生态 |
|---------|-------------|
| `pom.xml` / `build.gradle*` / `build.gradle.kts` | Java / Kotlin（JVM） |
| `package.json` | Node.js（检查 dependencies 区分前端/后端/全栈） |
| `go.mod` | Go |
| `Cargo.toml` | Rust |
| `requirements*.txt` / `pyproject.toml` / `setup.py` / `setup.cfg` | Python |
| `Gemfile` | Ruby |
| `CMakeLists.txt` / `Makefile` | C / C++ |
| `mix.exs` | Elixir |
| `*.csproj` / `*.sln` | C# (.NET) |

## 项目类型进一步确认

- `package.json` 含 `react`/`vue`/`angular`/`next`/`nuxt` 且无服务端框架 → **frontend**
- `package.json` 含 `express`/`koa`/`fastify`/`nestjs` → **backend**
- `package.json` 同时有前端框架 + 服务端框架 → **fullstack**
- `pom.xml` 含 `spring-boot-starter-web` → **backend**；含 `spring-boot-starter` 但无 web → 可能是 **library**
- `go.mod` 含 `gin`/`echo`/`fiber`/`chi` → **backend**；含 `cobra`/`cli` 相关 → **cli**
- 目录结构中同时含独立的前端和后端子目录 → **fullstack**（multi 模式）

## Monorepo 工具检测

| 文件 | 工具 |
|------|------|
| `nx.json` | Nx monorepo |
| `turbo.json` | Turborepo |
| `lerna.json` | Lerna |
| `pnpm-workspace.yaml` | pnpm workspace |