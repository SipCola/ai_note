# 旧题 · Cursor 自定义规则与规范代码编写

> 来源：`real-exam-question/Cursor规则定义与规范代码编写.md`（原文件含完整参考答案）
> 说明：此处只收题干、考察点与追问；答案正文见原文件。

## 题干

> 面试题：在 Cursor 中使用过哪些自定义规则来让 Claude 进行规范的代码编写？

## 考察点（原文「回答思路」）

面试官考察的是对 **AI 辅助开发工具链的掌握深度**，不仅仅是「会用 Cursor」，而是能否通过规则系统驯服大模型，让它持续输出符合团队规范的代码。回答需要涵盖：**规则的载体形式 → 规则的配置方式 → 具体规则内容 → 实际效果**。

## 追问（原文「可能的追问」，仅列问题）

1. `.cursorrules` 和 `.cursor/rules/*.mdc` 有什么区别？
2. 规则写太多会不会影响 Claude 的表现？
3. 怎么验证规则确实生效了？
4. 除了规则，你还用 Cursor 的哪些功能来保证代码质量？

## 原文档章节（回答结构与追问方向）

- 二、参考回答
  - 1. Cursor 规则系统概览
  - 2. 规则文件的格式（`.mdc`）
  - 3. 我实际使用过的规则示例（TypeScript 规范 / React 组件规范 / Git Commit 规范 / Python API 规范 / 安全规范）
  - 4. 规则的组织策略
  - 5. 实际效果与价值
- 三、回答话术参考
- 五、常见项目通用 Agent Skills 示例（什么是 Agent Skills、文件结构、`SKILL.md` 标准格式）
  - Skill 1：代码审查（Code Review）
  - Skill 2：组件脚手架生成（Component Scaffolding）
  - Skill 3：数据库迁移（Database Migration）
  - Skill 4：API 接口文档生成（API Doc Generator）
  - Skill 5：Git Commit 智能生成（Smart Commit）
  - Skill 6：单元测试生成（Test Generator）
  - Skill 7：项目初始化（Project Bootstrapper）
  - Skill 8：性能排查（Performance Profiler）
  - Skills 的组织策略总览 / Rules vs Skills 选择指南
