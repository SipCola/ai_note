# 面试题：在 Cursor 中使用过哪些自定义规则来让 Claude 进行规范的代码编写？

---

## 一、回答思路

面试官考察的是你对 **AI 辅助开发工具链的掌握深度**，不仅仅是"会用 Cursor"，而是能否通过规则系统驯服大模型，让它持续输出符合团队规范的代码。回答需要涵盖：**规则的载体形式 → 规则的配置方式 → 具体规则内容 → 实际效果**。

---

## 二、参考回答

### 1. Cursor 规则系统概览

Cursor 提供了三层规则定义机制，让 Claude 在生成代码时遵循团队规范：

| 层级 | 载体 | 作用域 | 说明 |
|------|------|--------|------|
| **全局用户规则** | `Settings → Rules → User Rules` | 所有项目生效 | 个人偏好，如"始终使用中文回复" |
| **项目级规则文件** | `.cursor/rules/*.mdc` | 当前项目生效 | 团队共享，可提交到 Git |
| **旧版规则文件** | `.cursorrules`（项目根目录） | 当前项目生效 | 单文件，已逐步被 `.mdc` 取代 |

### 2. 规则文件的格式（.mdc）

规则文件存放在 `.cursor/rules/` 目录下，使用 `.mdc` 扩展名，包含 YAML 前置元数据：

```yaml
---
description: 规则的简短描述（在规则选择器中展示）
globs: **/*.ts          # 文件匹配模式，仅匹配文件打开时生效
alwaysApply: false      # 是否始终应用
---

# 规则正文（Markdown 格式）
具体的编码规范内容...
```

**三个核心配置字段：**

- `description`：规则说明，帮助 Cursor 判断何时激活该规则
- `globs`：文件通配符，如 `**/*.tsx`、`backend/**/*.py`，实现按文件类型精准匹配
- `alwaysApply`：设为 `true` 则每次对话都注入该规则

### 3. 我实际使用过的规则示例

#### 3.1 全局用户规则（User Rules）

在 `Settings → Rules` 中配置的通用规则：

```text
- Always respond in Chinese-simplified
- 优先编辑现有文件，不要随意创建新文件
- 不要在代码中添加描述性注释，只保留解释非显而易见逻辑的注释
- 使用现有的依赖管理工具安装最新版本，不要自己编造版本号
```

#### 3.2 TypeScript/JavaScript 编码规范

```yaml
---
description: TypeScript 编码规范
globs: "**/*.{ts,tsx}"
alwaysApply: false
---

# TypeScript 规范

## 命名约定
- 接口名使用 `I` 前缀：`IUserService`
- 类型别名使用 `T` 前缀：`TApiResponse`
- 枚举使用 PascalCase，枚举值使用 UPPER_SNAKE_CASE
- 常量使用 UPPER_SNAKE_CASE

## 错误处理
所有异步操作必须有明确的错误处理，禁止空 catch：

// 错误示范
try {
  await fetchData();
} catch (e) {}

// 正确示范
try {
  await fetchData();
} catch (e) {
  logger.error('Failed to fetch data', { error: e });
  throw new AppError('DATA_FETCH_FAILED', { cause: e });
}

## 类型安全
- 禁止使用 `any`，用 `unknown` 替代后做类型收窄
- 函数返回值必须显式标注类型
- 使用 `as const` 替代 `as` 类型断言
```

#### 3.3 React 组件规范

```yaml
---
description: React 组件开发规范
globs: "**/*.tsx"
alwaysApply: false
---

# React 组件规范

- 只使用函数式组件 + Hooks，禁止 class 组件
- 组件文件使用 PascalCase 命名：`UserProfile.tsx`
- 可复用逻辑提取为自定义 Hook，以 `use` 开头
- Props 类型定义紧跟组件定义之前
- 使用 React.memo() 包裹纯展示组件
- 事件处理函数命名：`handleXxx`（如 `handleSubmit`）
- 状态管理优先级：useState → useReducer → Zustand → Redux
- 样式方案：Tailwind CSS 优先，避免内联 style
```

#### 3.4 Git 提交规范

```yaml
---
description: Git 提交信息规范
alwaysApply: true
---

# Git Commit 规范

使用 Conventional Commits 格式：

<type>(<scope>): <subject>

类型包括：
- feat: 新功能
- fix: 修复 bug
- docs: 文档变更
- style: 代码格式（不影响功能）
- refactor: 重构
- perf: 性能优化
- test: 测试相关
- chore: 构建/工具链变更

示例：
- feat(auth): 添加 JWT 刷新令牌机制
- fix(cart): 修复商品数量为 0 时未清除的问题
```

#### 3.5 后端 API 规范（Python/FastAPI）

```yaml
---
description: Python 后端 API 编码规范
globs: "backend/**/*.py"
alwaysApply: false
---

# Python API 规范

## 项目结构
遵循分层架构：router → service → repository → model

## 接口设计
- RESTful 风格，资源名使用复数：`/api/v1/users`
- 统一响应格式：{ code, message, data }
- 使用 Pydantic 做请求/响应模型校验
- 所有接口添加类型注解

## 异常处理
- 自定义业务异常类，统一异常处理中间件
- 禁止在 controller 层直接返回 500 错误
- 日志记录使用 structlog，包含请求 trace_id
```

#### 3.6 代码安全规范

```yaml
---
description: 代码安全检查规则
alwaysApply: true
---

# 安全规范

- 禁止提交包含密钥的文件（.env, credentials.json 等）
- SQL 查询必须使用参数化查询，禁止字符串拼接
- 用户输入必须做校验和转义
- 敏感数据（密码、token）禁止出现在日志中
- API 接口必须做鉴权和权限校验
```

### 4. 规则的组织策略

```text
.cursor/
└── rules/
    ├── global-standards.mdc        # alwaysApply: true  - 通用规范
    ├── git-commit.mdc              # alwaysApply: true  - 提交规范
    ├── security.mdc                # alwaysApply: true  - 安全规范
    ├── typescript-standards.mdc    # globs: **/*.ts     - TS 规范
    ├── react-patterns.mdc          # globs: **/*.tsx    - React 规范
    ├── python-backend.mdc          # globs: backend/**/*.py - 后端规范
    └── testing.mdc                 # globs: **/*.test.* - 测试规范
```

**组织原则：**

- **一个关注点一个规则文件**，保持每个文件 50 行以内，简洁聚焦
- **通用规则** 设为 `alwaysApply: true`，始终注入上下文
- **语言/框架规则** 通过 `globs` 按文件类型精准匹配，避免无关上下文干扰模型
- **规则文件纳入 Git 管理**，团队成员共享同一套规范

### 5. 实际效果与价值

| 方面 | 效果 |
|------|------|
| **代码一致性** | 团队不同成员用 Cursor 生成的代码风格统一，减少 Code Review 摩擦 |
| **减少返工** | Claude 首次生成即符合规范，不用反复修改提示词 |
| **知识沉淀** | 团队编码规范从"口头约定"变成"机器可执行的规则" |
| **新人上手** | 新成员安装项目后自动继承全部规范，降低学习成本 |

---

## 三、回答话术参考

> 我在 Cursor 中主要通过两个层面定义规则来规范 Claude 的代码输出：
>
> **第一层是全局用户规则**，在 Settings 里配置，比如要求中文回复、不添加冗余注释等通用偏好。
>
> **第二层是项目级的 `.mdc` 规则文件**，放在 `.cursor/rules/` 目录下，跟随项目代码一起提交到 Git。每个规则文件有 YAML 前置元数据，可以通过 `globs` 指定只对特定文件类型生效，也可以设为 `alwaysApply` 全局生效。
>
> 具体来说，我定义过的规则包括：TypeScript 编码规范（命名约定、禁用 any、错误处理模式）、React 组件规范（函数式组件、Hooks 优先级、命名规则）、Git Commit 规范（Conventional Commits 格式）、API 设计规范（RESTful、统一响应格式）、以及安全规范（禁止提交密钥、参数化查询等）。
>
> 组织上，我遵循"**一个关注点一个规则文件**"的原则，保持规则简洁可维护。通用规则始终生效，语言/框架相关的规则通过 globs 按需激活，避免无关上下文污染模型的输出质量。
>
> 这样做的最大价值是**把团队编码规范从文档变成了机器可执行的约束**，让 AI 生成的代码从一开始就符合团队标准。

---

## 四、可能的追问及应对

### Q1：`.cursorrules` 和 `.cursor/rules/*.mdc` 有什么区别？

> `.cursorrules` 是旧版方案，单文件，所有规则混在一起。`.mdc` 是新版方案，支持多文件、YAML 元数据、按 glob 模式精准匹配，更灵活也更易维护。官方推荐使用 `.mdc` 格式。

### Q2：规则写太多会不会影响 Claude 的表现？

> 会。规则本质是 System Prompt 的一部分，占用上下文窗口。所以要控制每个规则文件在 50 行以内，使用 `globs` 按需激活而不是全部 `alwaysApply`，避免无关规则消耗 token 和分散模型注意力。

### Q3：怎么验证规则确实生效了？

> 可以在 Cursor 的对话中观察 Claude 的输出是否遵循了规则。此外也可以在对话开始时直接问 Claude"你当前看到了哪些规则"来确认。另外在 Cursor 界面的规则面板中，可以看到当前激活的规则列表。

### Q4：除了规则，你还用 Cursor 的哪些功能来保证代码质量？

> 结合使用了：
> - **Agent Skills**（技能文件）：封装复杂的工作流，如创建规则、修改配置的标准流程
> - **@引用上下文**：通过 `@file`、`@folder`、`@codebase` 精确控制 Claude 参考的代码范围
> - **Composer（多文件编辑）**：让 Claude 在理解整体架构后做跨文件重构
> - **Linter 集成**：编辑后自动检查 lint 错误，确保生成代码无语法/风格问题

---

## 五、常见项目通用 Agent Skills 示例

### 什么是 Agent Skills？

Skills 是比 Rules 更强大的一层机制。Rules 是**声明式约束**（告诉 Claude "什么该做、什么不该做"），而 Skills 是**过程式工作流**（教 Claude "怎么一步一步完成某件事"）。

| 对比项 | Rules（`.mdc`） | Skills（`SKILL.md`） |
|--------|-----------------|---------------------|
| 存放位置 | `.cursor/rules/` | `.cursor/skills/` 或 `~/.cursor/skills/` |
| 格式 | `.mdc` 文件 + YAML 前置 | 目录 + `SKILL.md` 主文件 + 辅助文件 |
| 触发方式 | 自动（globs / alwaysApply） | 自动（根据 description 匹配意图） |
| 适用场景 | 编码规范、命名约定、禁忌项 | 复杂工作流、多步骤任务、带脚本的自动化 |
| 作用域 | 项目级 `.cursor/skills/`（团队共享）或个人级 `~/.cursor/skills/`（跨项目） |

### Skills 的文件结构

```text
.cursor/skills/
└── skill-name/
    ├── SKILL.md              # 必需 - 主指令文件
    ├── reference.md          # 可选 - 详细参考文档
    ├── examples.md           # 可选 - 使用示例
    └── scripts/              # 可选 - 工具脚本
        ├── validate.py
        └── helper.sh
```

### SKILL.md 的标准格式

```markdown
---
name: skill-name
description: 技能的简短描述，说明做什么、什么时候用。
---

# 技能名称

## Instructions
清晰的分步指令...

## Examples
具体的使用示例...
```

**元数据字段：**

| 字段 | 要求 | 作用 |
|------|------|------|
| `name` | 最长 64 字符，仅小写字母/数字/连字符 | 技能唯一标识 |
| `description` | 最长 1024 字符，包含"做什么"和"什么时候用" | 帮助 Agent 判断何时自动激活该技能 |

---

### Skill 1：代码审查（Code Review）

```markdown
---
name: code-review
description: Review code for quality, security, and maintainability following
  team standards. Use when reviewing pull requests, examining code changes,
  or when the user asks for a code review.
---

# Code Review

## 审查流程

1. 先通读变更的整体意图（PR 标题、描述）
2. 按文件逐一审查，关注以下维度：
   - 正确性：逻辑是否正确，边界情况是否覆盖
   - 安全性：有无注入、越权、敏感信息泄露
   - 可维护性：命名是否清晰，职责是否单一
   - 性能：有无 N+1 查询、不必要的重复计算
   - 测试：变更是否有对应的测试覆盖

## 输出格式

对每个问题按严重程度标记：

- **Critical** ：必须修复才能合并
- **Suggestion** ：建议改进，非阻塞
- **Nitpick** ：代码风格小问题，可选修复

## 示例输出

**文件：`src/services/userService.ts`**

- [Critical] L42: `password` 未经哈希直接存入数据库，应使用 bcrypt
- [Suggestion] L67: 此处 try-catch 捕获了所有异常但只记录了 message，
  建议保留完整 stack trace
- [Nitpick] L12: 变量名 `d` 语义不明，建议改为 `userData`
```

---

### Skill 2：组件脚手架生成（Component Scaffolding）

```markdown
---
name: component-scaffold
description: Generate React component boilerplate with TypeScript, tests,
  and stories. Use when the user asks to create a new component, page, or
  UI module.
---

# Component Scaffold

## 生成规则

当用户要求创建新组件时，按以下结构生成完整文件：

src/components/{ComponentName}/
├── index.ts                    # 导出入口
├── {ComponentName}.tsx         # 组件主体
├── {ComponentName}.test.tsx    # 单元测试
├── {ComponentName}.stories.tsx # Storybook 故事
└── {ComponentName}.module.css  # 样式文件（如使用 CSS Modules）

## 组件模板

### 主文件 `{ComponentName}.tsx`

import { FC } from 'react';
import styles from './{ComponentName}.module.css';

interface {ComponentName}Props {
  // props 定义
}

export const {ComponentName}: FC<{ComponentName}Props> = (props) => {
  return <div className={styles.root}>{/* 组件内容 */}</div>;
};

### 测试文件 `{ComponentName}.test.tsx`

import { render, screen } from '@testing-library/react';
import { {ComponentName} } from './{ComponentName}';

describe('{ComponentName}', () => {
  it('should render successfully', () => {
    render(<{ComponentName} />);
    expect(screen.getByRole('...')).toBeInTheDocument();
  });
});

### 导出文件 `index.ts`

export { {ComponentName} } from './{ComponentName}';
export type { {ComponentName}Props } from './{ComponentName}';

## 注意事项

- 组件名使用 PascalCase
- 每个组件必须有至少一个基础渲染测试
- Props 接口单独导出，方便外部引用
```

---

### Skill 3：数据库迁移（Database Migration）

```markdown
---
name: db-migration
description: Create and manage database migration files following project
  conventions. Use when the user needs to add/modify database tables, columns,
  indexes, or asks about schema changes or migrations.
---

# Database Migration

## 迁移文件命名

格式：`{timestamp}_{description}.sql`
示例：`20260401120000_add_user_roles_table.sql`

## 创建迁移的流程

1. **确认变更内容**：明确要修改的表、字段、索引
2. **生成迁移文件**：包含 UP（执行）和 DOWN（回滚）两段
3. **检查依赖**：确保依赖的表/字段已存在
4. **添加数据迁移**：如有存量数据需要处理，单独编写数据迁移脚本

## 迁移文件模板

-- Migration: {description}
-- Created: {timestamp}

-- UP
BEGIN;

CREATE TABLE IF NOT EXISTS user_roles (
    id          BIGSERIAL PRIMARY KEY,
    user_id     BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    role        VARCHAR(50) NOT NULL,
    granted_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    granted_by  BIGINT REFERENCES users(id),
    UNIQUE(user_id, role)
);

CREATE INDEX idx_user_roles_user_id ON user_roles(user_id);

COMMIT;

-- DOWN
BEGIN;
DROP TABLE IF EXISTS user_roles;
COMMIT;

## 规范要求

- 每次迁移只做一件事（单一职责）
- 必须提供可回滚的 DOWN 段
- 大表变更使用 `CONCURRENTLY` 避免锁表
- 字段添加使用 `IF NOT EXISTS` 保证幂等性
- 禁止在迁移中删除生产数据列，应先标记废弃再在下个版本清理
```

---

### Skill 4：API 接口文档生成（API Doc Generator）

```markdown
---
name: api-doc-generator
description: Generate API documentation from code or specifications. Use when
  the user asks to document an API, create endpoint docs, generate OpenAPI
  specs, or write API reference documentation.
---

# API Documentation Generator

## 文档结构

为每个接口生成以下标准文档：

### 模板

#### {HTTP_METHOD} {PATH}

**描述**：{接口功能一句话说明}

**鉴权**：Bearer Token / 无需鉴权 / API Key

**请求参数**：

| 参数名 | 位置 | 类型 | 必填 | 说明 |
|--------|------|------|------|------|
| id     | path | int  | 是   | 用户ID |

**请求体**（JSON）：

{
  "name": "string, 必填, 用户名称",
  "email": "string, 必填, 邮箱地址"
}

**响应**：

// 200 成功
{
  "code": 0,
  "message": "success",
  "data": {
    "id": 1,
    "name": "张三"
  }
}

// 400 参数错误
{
  "code": 40001,
  "message": "邮箱格式不正确",
  "data": null
}

**错误码**：

| 错误码 | 说明 |
|--------|------|
| 40001  | 参数校验失败 |
| 40301  | 无权限访问 |
| 50001  | 服务器内部错误 |

## 生成流程

1. 读取路由/控制器文件，提取接口定义
2. 读取请求/响应的类型定义或 Pydantic Model
3. 按上述模板生成文档
4. 补充错误码和边界说明
```

---

### Skill 5：Git Commit 智能生成（Smart Commit）

```markdown
---
name: smart-commit
description: Generate descriptive commit messages by analyzing git diffs and
  staged changes. Use when the user asks for help writing commit messages,
  reviewing staged changes, or wants to commit code.
---

# Smart Commit

## 工作流程

1. 运行 `git status` 查看未暂存文件
2. 运行 `git diff --staged` 查看已暂存的变更
3. 运行 `git log --oneline -10` 了解最近的提交风格
4. 分析变更内容，生成符合规范的提交信息

## Commit Message 规范

格式：Conventional Commits

<type>(<scope>): <subject>

<body>

### Type 选择逻辑

- 新增了文件/功能 → `feat`
- 修改了已有逻辑修复问题 → `fix`
- 只改了代码结构没改行为 → `refactor`
- 只改了测试 → `test`
- 只改了文档 → `docs`
- 只改了构建/CI → `chore`
- 只改了格式（空格、分号等） → `style`
- 做了性能优化 → `perf`

### Scope 推断规则

- 从变更文件的目录推断：`src/auth/` → scope 为 `auth`
- 多个目录变更取共同上级或最主要的模块
- 全局性变更可省略 scope

### Subject 编写要求

- 使用动词开头（add, fix, update, remove, refactor）
- 不超过 50 个字符
- 不加句号结尾
- 描述"做了什么"而非"怎么做的"

## 示例

输入：修改了 `src/auth/login.ts` 添加了 token 刷新逻辑
输出：

feat(auth): add JWT refresh token mechanism

Add automatic token refresh when access token expires within 5 minutes.
Refresh tokens are stored in httpOnly cookies for security.

## 安全检查

提交前检查：
- 是否包含 .env 或密钥文件 → 警告并排除
- 是否包含 node_modules 或构建产物 → 警告并排除
- 是否有未解决的合并冲突标记 → 阻止提交
```

---

### Skill 6：单元测试生成（Test Generator）

```markdown
---
name: test-generator
description: Generate unit tests for existing code with proper mocking and
  edge case coverage. Use when the user asks to write tests, add test coverage,
  or create test files for existing modules.
---

# Test Generator

## 分析阶段

在生成测试之前，先分析目标代码：

1. 识别所有公共函数/方法及其签名
2. 识别外部依赖（需要 mock 的部分）
3. 推断边界条件和异常路径

## 测试结构

describe('{ModuleName}', () => {
  describe('{functionName}', () => {
    it('should {正常路径行为描述}', () => {});
    it('should {边界条件描述}', () => {});
    it('should throw when {异常条件}', () => {});
  });
});

## 覆盖要求

每个函数至少包含：
- 1 个正常路径（happy path）测试
- 1 个边界条件测试（空值、零值、极大值）
- 1 个异常路径测试（无效输入、依赖失败）

## Mock 策略

- 外部 API 调用：使用 `jest.mock()` 或 `vi.mock()`
- 数据库操作：mock repository 层
- 时间相关：使用 `jest.useFakeTimers()`
- 文件系统：使用 `memfs` 或 mock `fs` 模块

## 命名规范

- 测试文件：`{source}.test.ts` 或 `{source}.spec.ts`
- describe：使用被测模块/函数名
- it/test：使用 "should {expected behavior} when {condition}" 格式

## 示例

// 源代码: calculateDiscount(price: number, level: 'gold'|'silver')
describe('calculateDiscount', () => {
  it('should apply 20% discount for gold members', () => {
    expect(calculateDiscount(100, 'gold')).toBe(80);
  });

  it('should apply 10% discount for silver members', () => {
    expect(calculateDiscount(100, 'silver')).toBe(90);
  });

  it('should return original price for zero amount', () => {
    expect(calculateDiscount(0, 'gold')).toBe(0);
  });

  it('should throw for negative price', () => {
    expect(() => calculateDiscount(-1, 'gold')).toThrow('Invalid price');
  });
});
```

---

### Skill 7：项目初始化（Project Bootstrapper）

```markdown
---
name: project-bootstrap
description: Initialize new projects with standard structure, configs, and
  tooling. Use when the user wants to create a new project, set up a repo
  from scratch, or bootstrap a new application.
---

# Project Bootstrapper

## 初始化流程

### Step 1：确认项目类型

向用户确认：
- 技术栈（React/Vue/Next.js/Node/Python/Go...）
- 包管理器（npm/pnpm/yarn/pip/poetry...）
- 是否需要 TypeScript
- 是否需要 ESLint + Prettier
- 是否需要 Docker 支持
- 是否需要 CI/CD 配置

### Step 2：生成项目结构

以 Next.js + TypeScript 项目为例：

project-name/
├── .cursor/
│   └── rules/                # Cursor 规则
├── .github/
│   └── workflows/
│       └── ci.yml            # GitHub Actions CI
├── .husky/
│   └── pre-commit            # Git Hooks
├── src/
│   ├── app/                  # App Router 页面
│   ├── components/           # 通用组件
│   ├── hooks/                # 自定义 Hooks
│   ├── lib/                  # 工具函数
│   ├── services/             # API 调用层
│   └── types/                # 全局类型定义
├── tests/                    # 测试文件
├── public/                   # 静态资源
├── .env.example              # 环境变量模板（不含真实值）
├── .eslintrc.json
├── .prettierrc
├── .gitignore
├── docker-compose.yml
├── Dockerfile
├── next.config.ts
├── tailwind.config.ts
├── tsconfig.json
├── package.json
└── README.md

### Step 3：配置开发工具链

- ESLint：代码质量检查
- Prettier：代码格式化
- Husky + lint-staged：提交前自动检查
- commitlint：提交信息格式校验

### Step 4：生成 README

包含：项目简介、技术栈、本地开发步骤、环境变量说明、部署指南
```

---

### Skill 8：性能排查（Performance Profiler）

```markdown
---
name: performance-profiler
description: Diagnose and optimize performance issues in web applications.
  Use when the user reports slow loading, lag, high memory usage, or asks
  to optimize application performance.
---

# Performance Profiler

## 排查流程

### Phase 1：定位瓶颈

1. 检查 Bundle 大小：
   - 运行 `npx next build` 或 `npx webpack-bundle-analyzer`
   - 识别超过 50KB 的依赖包

2. 检查渲染性能：
   - 搜索不必要的 re-render（缺少 memo/useMemo/useCallback）
   - 检查列表是否使用虚拟滚动（超过 100 条数据）

3. 检查网络请求：
   - 是否有瀑布式请求（应并行化）
   - 是否缺少缓存策略
   - 是否有 N+1 查询

### Phase 2：常见优化方案

| 问题 | 方案 |
|------|------|
| Bundle 过大 | 动态 import + 代码分割 |
| 图片加载慢 | next/image + WebP + 懒加载 |
| 列表卡顿 | react-virtualized / tanstack-virtual |
| 重复渲染 | React.memo + useMemo + useCallback |
| API 慢 | 请求并行化 + SWR/React Query 缓存 |
| 首屏白屏 | SSR/SSG + Streaming + Suspense |
| 状态更新卡 | 拆分 Context / 使用 Zustand 选择器 |

### Phase 3：输出报告

对每个发现的问题输出：
1. **问题描述**：现象 + 影响范围
2. **根因分析**：为什么慢
3. **优化方案**：具体代码改动建议
4. **预期收益**：优化后的预期提升（如 LCP 从 3s 降到 1.5s）
```

---

### Skills 的组织策略总览

```text
.cursor/skills/                        # 项目级（团队共享）
├── code-review/
│   └── SKILL.md                       # 代码审查工作流
├── component-scaffold/
│   └── SKILL.md                       # 组件脚手架生成
├── db-migration/
│   └── SKILL.md                       # 数据库迁移
├── api-doc-generator/
│   └── SKILL.md                       # API 文档生成
├── test-generator/
│   └── SKILL.md                       # 单元测试生成
└── project-bootstrap/
    └── SKILL.md                       # 项目初始化

~/.cursor/skills/                      # 个人级（跨项目通用）
├── smart-commit/
│   └── SKILL.md                       # Git 提交信息生成
└── performance-profiler/
    └── SKILL.md                       # 性能排查
```

### Rules vs Skills 选择指南

| 场景 | 选择 | 理由 |
|------|------|------|
| "函数命名用 camelCase" | **Rule** | 简单约束，一句话说清 |
| "禁止使用 any 类型" | **Rule** | 声明式禁忌项 |
| "创建新组件时生成完整目录结构" | **Skill** | 多步骤流程，需要模板 |
| "帮我写 commit message" | **Skill** | 需要分析 diff、推断 type/scope |
| "做一次代码审查" | **Skill** | 复杂工作流，多维度检查 |
| "API 响应统一用 { code, message, data }" | **Rule** | 格式约定 |
| "帮我从零搭建项目" | **Skill** | 多步骤交互式流程 |

> **一句话总结**：Rule 管"规范"，Skill 管"流程"。简单约束用 Rule，复杂工作流用 Skill。
