# 面试题：项目几十万行代码，AI 编程上下文不够怎么办？

---

## 一、问题本质

大模型的上下文窗口（Context Window）是有限的，即使 Claude 4 已支持 200K tokens，面对一个几十万行的真实项目：

```text
假设一个中型项目：
├── 代码行数：300,000 行
├── 平均每行 40 个字符 ≈ 15 tokens
├── 总 tokens：约 4,500,000 tokens
└── Claude 上下文窗口：200,000 tokens → 只能装下约 4.4% 的代码
```

**核心矛盾**：模型一次只能"看到"项目的一小部分，但很多任务（重构、排查 Bug、新增功能）需要跨文件理解。

---

## 二、解决方案全景图

```text
┌─────────────────────────────────────────────────────┐
│              大型项目 AI 上下文管理策略                 │
├──────────────┬──────────────┬───────────────────────┤
│   精准喂料    │   分层架构    │    工程化增强           │
│  (减少噪音)   │  (分治理解)   │   (工具链补位)          │
├──────────────┼──────────────┼───────────────────────┤
│ @file 精确引用 │ 项目地图文件  │ RAG 索引（@codebase） │
│ @folder 目录  │ 模块边界文档  │ .cursorrules 注入架构  │
│ @symbol 符号  │ 接口契约优先  │ Agent 子任务拆分       │
│ 手动摘要上下文 │ 分层提问策略  │ MCP 外部工具扩展       │
│ .cursorignore │ 洋葱式探索   │ 多轮对话状态管理        │
└──────────────┴──────────────┴───────────────────────┘
```

---

## 三、第一层：精准喂料 —— 只给模型看它需要的

### 3.1 使用 `@` 引用精确控制上下文

Cursor 提供了细粒度的上下文引用机制，**不要让模型自己猜，你来决定它看什么**：

| 引用方式 | 语法 | 适用场景 | Token 消耗 |
|----------|------|----------|-----------|
| **单文件** | `@file:src/auth/login.ts` | 修改/理解特定文件 | 低 |
| **目录** | `@folder:src/auth/` | 理解整个模块 | 中 |
| **符号** | `@symbol:UserService` | 只看某个类/函数定义 | 极低 |
| **代码库搜索** | `@codebase` | 让 AI 自行搜索相关代码 | 按需（RAG） |
| **文档** | `@docs:https://api.example.com` | 引用外部 API 文档 | 按需 |
| **Git 历史** | `@git` | 理解最近的变更上下文 | 低 |
| **终端输出** | `@terminal` | 把报错信息喂给 AI | 低 |

**黄金法则**：一次对话只引用 3-5 个最相关的文件，而不是把整个 `src/` 扔进去。

### 3.2 使用 `.cursorignore` 排除无关文件

在项目根目录创建 `.cursorignore`，让 Cursor 的索引和 AI 完全忽略无关内容：

```text
# .cursorignore

# 依赖和构建产物
node_modules/
dist/
build/
.next/
__pycache__/

# 自动生成的代码
src/generated/
src/graphql/__generated__/
*.pb.go
*_generated.ts

# 大型数据/资源文件
*.sql.bak
*.csv
public/assets/videos/

# 第三方/vendor 代码
vendor/
third_party/

# 测试快照（通常很大）
**/__snapshots__/

# 锁文件
package-lock.json
yarn.lock
pnpm-lock.yaml
poetry.lock
```

**效果**：一个 30 万行的项目，排除后可能只剩 8-10 万行有效代码需要索引，AI 搜索效率大幅提升。

### 3.3 手动摘要上下文

对于复杂任务，不要直接让 AI 读代码，而是**你先用自然语言概括**，再让它操作：

```text
# 差的做法 ❌
"帮我重构 @folder:src/ 下的所有代码"
→ 上下文爆炸，AI 不知道重点在哪

# 好的做法 ✅
"我们的项目使用 Next.js + Prisma + PostgreSQL 架构。
当前 src/services/orderService.ts 中的 createOrder 函数有 200 行，
它做了以下事情：1)库存校验 2)价格计算 3)支付调用 4)订单入库 5)消息通知。
我想把它拆分成独立的 service，请先看 @file:src/services/orderService.ts
和 @file:src/types/order.ts，然后给出拆分方案。"
→ AI 精准理解意图，只需要 2 个文件的上下文
```

---

## 四、第二层：分层架构 —— 让 AI 像人一样分层理解

### 4.1 创建项目地图文件（Architecture Map）

在项目根目录维护一个 `ARCHITECTURE.md`，作为 AI 理解项目的"导航地图"：

```markdown
# 项目架构地图

## 技术栈
- 前端：Next.js 14 (App Router) + TypeScript + Tailwind CSS
- 后端：Node.js + tRPC + Prisma
- 数据库：PostgreSQL + Redis
- 消息队列：BullMQ
- 部署：Docker + Kubernetes

## 核心目录结构
src/
├── app/              # 页面路由（Next.js App Router）
├── components/       # UI 组件（纯展示，无业务逻辑）
├── features/         # 业务功能模块（按领域划分）
│   ├── auth/         # 认证（登录、注册、JWT）
│   ├── order/        # 订单（创建、支付、退款）
│   ├── product/      # 商品（CRUD、搜索、分类）
│   └── notification/ # 通知（邮件、短信、站内信）
├── lib/              # 基础设施（数据库连接、缓存、日志）
├── server/           # tRPC 路由定义
└── types/            # 全局 TypeScript 类型

## 数据流
用户请求 → Next.js App Router → tRPC Router → Service → Repository → Prisma → PostgreSQL

## 关键约定
- Service 层包含业务逻辑，不直接操作数据库
- Repository 层只做数据访问，不含业务逻辑
- 所有 API 错误使用 AppError 类，统一 error code 体系
- 异步任务通过 BullMQ 队列处理（如发送邮件、生成报表）
```

然后在 `.cursor/rules/` 中创建规则，让 AI 每次对话都自动读取：

```yaml
---
description: 项目架构概览，帮助 AI 理解项目结构和约定
alwaysApply: true
---

开始任何任务前，先阅读 @file:ARCHITECTURE.md 了解项目整体架构。
根据用户的问题，定位到相关的 features/ 模块再深入代码。
```

### 4.2 模块边界文档（每个模块一个 README）

```text
src/features/order/
├── README.md              ← 模块说明文档
├── orderService.ts        # 订单业务逻辑
├── orderRepository.ts     # 订单数据访问
├── orderRouter.ts         # tRPC 路由定义
├── orderTypes.ts          # 类型定义
├── orderValidation.ts     # 参数校验
└── __tests__/
    └── orderService.test.ts
```

模块 README 示例：

```markdown
# Order 模块

## 职责
处理订单全生命周期：创建 → 支付 → 发货 → 完成/退款

## 对外接口
- `createOrder(params)`: 创建订单（会调用 Product 模块校验库存）
- `cancelOrder(orderId)`: 取消订单（会调用 Payment 模块退款）
- `getOrderList(userId, pagination)`: 分页查询订单

## 依赖关系
- 依赖 Product 模块：库存校验、价格查询
- 依赖 Payment 模块：支付发起、退款
- 依赖 Notification 模块：订单状态变更通知
- 被 Dashboard 模块依赖：订单统计数据
```

**效果**：AI 处理订单相关问题时，只需读取 `order/README.md`（20 行）就能理解模块全貌，而不用读完所有源文件（可能 2000+ 行）。

### 4.3 接口契约优先（Types as Context）

让 AI 先看类型定义，再看实现代码：

```text
# 好的提问策略 ✅

第一步："请先看 @file:src/types/order.ts 了解订单相关的所有类型定义"
第二步："现在看 @file:src/features/order/orderService.ts 中的 createOrder 方法"
第三步："帮我在 createOrder 中增加优惠券核销逻辑"

→ AI 通过类型定义理解了数据结构（100 行），再看具体实现（200 行）
→ 总共只用了 300 行上下文，但 AI 对数据流有完整理解
```

### 4.4 洋葱式探索策略

处理复杂问题时，引导 AI 从外到内、逐层深入：

```text
第 1 轮：宏观理解
"看 @file:ARCHITECTURE.md，告诉我这个项目的整体架构"

第 2 轮：定位模块
"用户反馈下单后没收到通知，这涉及哪些模块？请看 @folder:src/features/"

第 3 轮：聚焦代码
"请看 @file:src/features/order/orderService.ts 中下单成功后
 发送通知的逻辑，和 @file:src/features/notification/notificationService.ts"

第 4 轮：精确修改
"问题在 orderService.ts 的第 87 行，通知是同步调用，
 如果通知服务超时会阻塞下单。请改为通过 BullMQ 异步发送。"
```

每一轮只引入必要的上下文，累积起来 AI 有了完整的理解链路。

---

## 五、第三层：工程化增强 —— 用工具链弥补上下文限制

### 5.1 `@codebase` —— RAG 语义检索

Cursor 对项目建立了向量索引，使用 `@codebase` 可以让 AI 进行语义搜索：

```text
"@codebase 项目中哪里处理了用户权限校验？"
→ Cursor 通过 RAG 检索，自动找到最相关的 3-5 个代码片段注入上下文
→ 不需要你手动定位文件
```

**适合场景**：
- 不确定代码在哪个文件
- 跨模块追踪某个功能的实现
- 快速了解某个概念在项目中的使用方式

**局限**：
- 检索质量依赖索引质量（确保 `.cursorignore` 排除了噪音）
- 复杂的逻辑链路可能检索不完整

### 5.2 Agent 子任务拆分

面对大型任务，将其拆分为多个独立的子任务，每个子任务在独立的上下文中执行：

```text
# 大任务："给所有 API 接口添加请求限流"

# 拆分为子任务：
任务 1："看 @file:src/lib/middleware.ts，了解现有中间件结构，
        然后创建一个 rateLimiter 中间件"

任务 2（新对话）："看 @file:src/lib/middleware/rateLimiter.ts（刚才创建的），
        然后把它应用到 @file:src/server/authRouter.ts 的所有路由上"

任务 3（新对话）："参考 @file:src/server/authRouter.ts 中限流的用法，
        给 @file:src/server/orderRouter.ts 也加上相同的限流"
```

**关键技巧**：
- 每个新对话都是干净的上下文
- 通过引用前一步产生的文件来传递信息
- 复杂任务拆成 3-5 个子任务，比一次性扔进去效果好得多

### 5.3 Cursor 的 Notepad 功能

Cursor 提供了 Notepad（笔记本）功能，可以跨对话保留持久上下文：

```text
# 创建一个 Notepad："订单重构计划"

内容：
## 重构目标
将 orderService.ts 从 800 行拆分为 5 个独立 service

## 拆分方案
1. OrderCreationService - 订单创建（库存锁定、价格计算）
2. OrderPaymentService - 支付处理（发起支付、回调处理）
3. OrderFulfillmentService - 履约处理（发货、物流跟踪）
4. OrderRefundService - 退款处理（退款申请、退款执行）
5. OrderQueryService - 订单查询（列表、详情、统计）

## 当前进度
- [x] OrderCreationService 已完成
- [ ] OrderPaymentService 进行中
- [ ] 其余待开始
```

在每次对话中引用 `@Notepad:订单重构计划`，AI 就能接续上次的进度。

### 5.4 MCP 外部工具扩展

通过 MCP（Model Context Protocol）接入外部数据源，让 AI 按需查询而不是一次性加载：

```text
常用 MCP 工具：
├── Database MCP     → AI 可以直接查询数据库 schema，而非阅读所有 model 文件
├── GitHub MCP       → AI 可以查 PR、Issue 上下文
├── Jira MCP         → AI 可以读取需求描述
├── Sentry MCP       → AI 可以查看线上报错堆栈
└── Figma MCP        → AI 可以读取设计稿信息
```

**效果**：AI 不需要把所有信息装进上下文，而是像人一样"按需查阅"。

### 5.5 利用 Git Diff 而非全量代码

让 AI 基于**变更**而非**全量**理解代码：

```text
# 做 Code Review 时 ❌
"帮我审查 @folder:src/features/order/ 的代码质量"
→ 整个目录几千行全部注入

# 做 Code Review 时 ✅
"帮我审查这次 PR 的变更 @git:diff main...feature/coupon"
→ 只注入变更的几十到几百行
→ 同时 AI 可以通过 @codebase 按需查找相关上下文
```

---

## 六、实战操作模板

### 场景 1：修复一个跨模块的 Bug

```text
# 第 1 步：提供上下文摘要
"我们的电商系统中，用户下单后偶尔收不到短信通知。
 架构是：下单 → orderService → notificationService → smsProvider。
 请先看 @file:ARCHITECTURE.md 了解整体架构"

# 第 2 步：定位问题链路
"现在请看 @file:src/features/order/orderService.ts 中
 createOrder 方法调用通知的部分"

# 第 3 步：深入排查
"找到了，它调用了 notificationService.sendSms()。
 请看 @file:src/features/notification/notificationService.ts
 和 @file:src/features/notification/smsProvider.ts"

# 第 4 步：修复
"问题是 smsProvider.ts 没有重试机制，第三方接口偶尔超时就丢失了。
 请加上带退避的重试逻辑，最多重试 3 次。"
```

### 场景 2：给大型项目添加新功能

```text
# 第 1 步：全局架构
"看 @file:ARCHITECTURE.md，我需要给系统加一个优惠券功能"

# 第 2 步：参考现有模块
"看 @folder:src/features/order/ 的结构作为参考模板，
 帮我创建 src/features/coupon/ 的完整目录结构和文件骨架"

# 第 3 步：实现核心逻辑（新对话）
"看 @file:src/features/coupon/couponService.ts（骨架文件）
 和 @file:src/types/coupon.ts（类型定义），实现核心业务逻辑"

# 第 4 步：集成到下单流程（新对话）
"看 @file:src/features/order/orderService.ts 的 createOrder 方法，
 和 @file:src/features/coupon/couponService.ts，
 在下单时增加优惠券核销逻辑"
```

### 场景 3：大规模重构

```text
# 第 1 步：创建重构计划
"看 @file:src/services/legacyUserService.ts（800行），
 这是一个巨型 God Class，帮我制定拆分计划"

# 第 2 步：把计划写入 Notepad，后续每轮引用

# 第 3-7 步：每个新对话拆分一个子 Service
"参考 @Notepad:重构计划，现在拆分第 2 个：UserAuthService。
 请看 @file:src/services/legacyUserService.ts 中第 150-280 行
 的认证相关方法。"

# 最后：更新调用方
"@codebase 搜索所有使用 legacyUserService 的文件，
 我需要把它们迁移到新的拆分后的 Service"
```

---

## 七、上下文管理速查表

| 策略 | 做法 | Token 节省 | 适用阶段 |
|------|------|-----------|----------|
| `.cursorignore` | 排除无关文件 | **60-70%** | 项目配置时 |
| `ARCHITECTURE.md` | 项目地图文件 | **80%+**（避免读全量代码） | 项目初始化 |
| `@file` 精确引用 | 只引用 2-3 个相关文件 | **90%+** | 每次对话 |
| `@symbol` 符号引用 | 只看特定函数/类 | **95%+** | 精确修改 |
| `@codebase` RAG | 语义搜索按需取用 | **自适应** | 不确定位置时 |
| 模块 README | 20 行摘要替代 2000 行源码 | **90%+** | 跨模块理解 |
| 类型定义优先 | 先看 types 再看实现 | **50-70%** | 理解数据流 |
| 子任务拆分 | 大任务拆成 3-5 轮 | **每轮独立上下文** | 复杂任务 |
| Notepad | 跨对话保持计划/进度 | **避免重复说明** | 多轮协作 |
| Git Diff | 基于变更而非全量 | **80-95%** | Code Review |
| MCP 工具 | 按需查询外部数据 | **不占用上下文** | 需要外部信息时 |

---

## 八、面试回答话术

> 几十万行代码的项目，上下文窗口确实装不下全量代码，但我在实际工作中总结了一套**三层策略**来解决这个问题：
>
> **第一层是精准喂料**。通过 Cursor 的 `@file`、`@symbol` 精确引用，只给 AI 看当前任务需要的 2-3 个文件。同时配置 `.cursorignore` 排除 `node_modules`、生成代码、构建产物等噪音，通常能把有效代码量减少 60-70%。
>
> **第二层是分层架构文档**。我会在项目根目录维护一个 `ARCHITECTURE.md` 作为"项目地图"，记录技术栈、目录结构、数据流和核心约定。每个业务模块下也有一个 README 说明职责和依赖关系。AI 读 20 行摘要就能理解一个模块，不用读 2000 行源码。
>
> **第三层是工程化策略**。大任务拆分成多个子任务，每个在独立对话中完成。用 Notepad 跨对话保持重构计划。用 `@codebase` 做 RAG 语义检索。Code Review 时用 `@git:diff` 只看变更而非全量。还可以通过 MCP 接入数据库 Schema、Jira 需求等外部上下文，让 AI "按需查阅"而非"全量加载"。
>
> 核心思路就是一句话：**不要试图把所有代码塞进上下文，而是建立一套让 AI 能够"导航式"理解项目的体系**——先看地图，再看模块，最后看代码。

---

## 九、可能的追问

### Q1：`@codebase` 的 RAG 检索准确吗？能完全依赖它吗？

> 不能完全依赖。RAG 基于向量相似度检索，对语义相近的代码效果好，但对隐式依赖（如通过事件总线触发的逻辑）可能检索不到。我的做法是**结合使用**：先用 `@codebase` 快速定位，再用 `@file` 精确确认。对于关键链路，还是需要人工判断补充上下文。

### Q2：ARCHITECTURE.md 会过时吗？怎么维护？

> 会过时，所以我把"更新 ARCHITECTURE.md"作为架构变更 PR 的 checklist 必检项。同时可以写一个 Cursor Rule：当 AI 发现代码结构和 ARCHITECTURE.md 描述不一致时，主动提醒更新。此外，ARCHITECTURE.md 只记录**稳定的宏观架构**，不记录频繁变动的细节。

### Q3：子任务拆分后，AI 会不会丢失前面的上下文？

> 会丢失，这也是拆分的代价。解决方案：
> 1. **文件即上下文**：前一步的产出是代码文件，后一步直接 `@file` 引用
> 2. **Notepad 做接力棒**：把任务计划和当前进度写入 Notepad，每轮引用
> 3. **在新对话开头简短复述**：一两句话概括"我们在做什么，上一步完成了什么"

### Q4：有没有什么工具可以自动生成 ARCHITECTURE.md？

> 可以让 Cursor 自身来做。在一个新对话中说：
> `"@codebase 请分析整个项目的结构，生成一个 ARCHITECTURE.md，包含技术栈、目录结构、核心模块职责、数据流和关键约定。"`
> AI 通过 RAG 检索 + 文件遍历可以生成一个不错的初稿，你再人工修订即可。
