<sub>🌐 <b>中文</b> · <a href="README.en.md">English</a></sub>

# ml-mlr3 · mlr3verse 机器学习建模 Skill

> *「模型代码谁都会写，难的是全程不偷偷摸一下测试集。」*

[![version](https://img.shields.io/github/v/tag/zhjx19/ml-mlr3?label=version)](CHANGELOG.md)
[![Agent Skills](https://img.shields.io/badge/Agent%20Skills-ml--mlr3-blueviolet)](SKILL.md)
[![gates](https://github.com/zhjx19/ml-mlr3/actions/workflows/gates.yml/badge.svg)](https://github.com/zhjx19/ml-mlr3/actions/workflows/gates.yml)
[![Live Verify](https://img.shields.io/badge/verify_examples.R-24%2F24%20PASS-brightgreen)](#验证与测试)
[![Hallucination audit](https://img.shields.io/badge/documented_examples-172%20keys%2C%200%20hallucinated-brightgreen)](examples/EXAMPLE.md)
[![Evals](https://img.shields.io/badge/evals-6%20prompts%20%2B%20assertions-orange)](#验证与测试)
[![GitHub](https://img.shields.io/badge/GitHub-zhjx19%2Fml--mlr3-black)](https://github.com/zhjx19/ml-mlr3)
[![skills.sh](https://skills.sh/b/zhjx19/ml-mlr3)](https://skills.sh/zhjx19/ml-mlr3)
[![License: Apache 2.0](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)

**它把「随手就能写错的 mlr3 建模代码」变成「数据划分、防泄露、调参、最终评估全程守规矩的可复现流程」。**

**30 秒看证据**：两个建模 prompt，各写一遍"无 skill 的典型答案"和"按本 skill 的答案"，再用两把尺子量。典型答案一侧：**6 项纪律违规全 FAIL**（常见种子 `set.seed(42)`、开发期就把测试集切出来直评、把随机 CV 当时序重抽样）+ **8 个字典里根本不存在的键**（`po("imputehci")`、`rsmp("cs")`、`tsk("classif", formula=)`、`msr("classif.kappa")` 等，照抄必报错）。按 skill 写的一侧：**9/9 断言 PASS，0 幻觉键**。对照原文、逐条输出与重跑命令见 **[examples/EXAMPLE.md](examples/EXAMPLE.md)**。

![ml-mlr3 门禁实跑输出](assets/evidence-card.svg)

[它解决什么问题](#它解决什么问题) · [它会交付什么](#它会交付什么) · [快速开始](#快速开始) · [触发方式](#触发方式) · [安全边界](#安全边界) · [验证与测试](#验证与测试) · [版本与更新历史](#版本与更新历史)

---

## 它解决什么问题

你让 Agent 写一段 mlr3 建模代码，它多半能跑。但仔细看：测试集早就被 `predict()` 过了；标准化和 SMOTE 在建模前手动做在了全量数据上；调完参顺手用同一个 CV 结果汇报"泛化性能"；并行没量过机器就 `workers` 拉满，把你的核心和内存一起吃掉。

这些错误单看每一行都"没错"，合起来整套性能估计全是虚高的。mlr3 的 R6 引用语义（`$select()` 原地改对象）和图学习器语法（`%>>%` 与 `|>` 混用）又让 LLM 特别容易踩。

本 skill 不是 API 手册——它把这套纪律编码成 Agent 必须执行的硬规则：五大绝对红线 + 默认工作流 + 按需加载的 references。Agent 装上它，写出来的建模流程默认就是规范的。

## 它会交付什么

- 一套从 `partition()` 划分 → PipeOp 特征工程 → `benchmark()` 比较算法 → `auto_tuner()` 调参 → 嵌套重抽样无偏评估 → 授权后一次性测试集评估的**完整可运行 R 代码**
- 分类/回归两个**最小骨架**（已实测），复杂需求自动路由到 12 个 references 文件
- 早停混合调优与 SHAP 解释的**模板**（含三条实测坑：图学习器的模型包装、早停日志的真实位置、快约 90 倍的 `pred_fun`）
- 四类扩展任务的**当前写法**：生存 `mlr3proba`、因果 `DoubleML`+`grf`、空间 `mlr3spatial`、时序 `mlr3forecast`（含专用重抽样与并行档位）
- 主动拦截违规请求：测试集直评、图外预处理、没量资源就开满并行

## 快速开始

**前置条件**：R（建议 ≥ 4.2）+ `mlr3verse`；跑 evals 评分器需 Node ≥ 18（可选）。零 API key，全部本地运行。

入口只留两条：**skills.sh**（一条命令）与 **GitHub**（clone 后软链，适配任意 Agent 的 skills 目录）。

方式一：skills.sh

```bash
npx skills add zhjx19/ml-mlr3
```

方式二：GitHub（ZCode / Claude Code / OpenCode 等只要读 skills 目录的都适用）

```bash
git clone https://github.com/zhjx19/ml-mlr3.git
ln -s "$(pwd)/ml-mlr3" <你的-agent-skills-目录>/ml-mlr3
```

装完对 Agent 说：

```text
用 mlr3verse 给这份数据建一个分类模型流程：先划分数据，比较几个算法，最后评估。
```

## 触发方式

- 「用 mlr3 / mlr3verse 帮我建个预测模型」
- 「比较几个算法哪个好，用 mlr3」
- 「mlr3 怎么调超参数 / auto_tuner 怎么写」
- 「SMOTE 放在哪里才不会泄露」
- 「嵌套重抽样怎么做」
- 「GraphLearner / PipeOp / 图学习器怎么搭」
- 「特征选择和调参一起做」
- 「提升树早停怎么接调优 / 最终模型为什么没有早停曲线」
- 「mlr3 模型怎么做 SHAP 解释」

## 安全边界

| 红线 | 行为 |
|---|---|
| 测试集绝对隔离 | 开发期禁止对 `split$test` 做预测/汇总/可视化/调参；最终评估**必须先询问用户**，获许可后只评估一次 |
| R6 引用语义 | 修改 Task/Learner 前必须 `$clone(deep = TRUE)`，不污染原对象 |
| 防数据泄露 | 一切预处理（插补/编码/标准化/PCA/SMOTE/特征选择）封装进 PipeOp 图，在重抽样内部拟合 |
| 并行按机器定档 | 先量单次拟合耗时（`state$train_time`）：≲0.1 s 不并行、≳1 s 才开；多折 `workers = 折数`，线程默认 1，仅长拟合按物理核均分；每折 1 线程时 Linux 用 `multicore`、Windows 用 `multisession`，要每折多线程一律 `multisession` |
| 嵌套重抽样用途 | 只做无偏比较；真正调参走 `auto_tuner$train()` |

不会做：深度学习、非表格数据、tidymodels 工作流（指引用户改用对应生态技能）、轻量探索性分组建模（一个 dplyr `nest` + `map` 就够，不必上 mlr3）。

## 它和 tidymodels skill 有什么不同

二者服务同一建模目标，对象模型不同，**不要混用语法**：

| 维度 | tidymodels skill | 本 skill |
|---|---|---|
| 预处理 | `recipe()` + `workflow()` | R6 `Task` + PipeOp 图 + `ppl("robustify")` |
| 调参 | `tune_grid()` 等 tune 系 | `auto_tuner()` / `to_tune()`，分支路由调参 |
| 特征选择 | recipes + finetune | `auto_fselector()` / `po("filter")` 联合调优 |
| 用户指名 mlr3verse | 转介到本 skill | 直接按本 skill 流程执行 |

## 文件结构

```text
ml-mlr3/
├── SKILL.md                   # 入口：API 现场校验、铁律、五大红线、默认工作流、最小骨架
├── evals.json                 # 6 个评测 prompt + 机器可查断言（对标 tidymodels 官方 evals 形态）
├── references/
│   ├── data-spending.md       # 数据划分与测试集隔离（含最终评估话术）
│   ├── resampling.md          # CV/重复CV/holdout/分组/时序custom滚动折
│   ├── feature-engineering.md + feature-engineering/  # PipeOp 预处理总览与 4 个细分
│   ├── tuning.md              # auto_tuner / auto_fselector
│   ├── evaluation.md          # 指标、可视化（mlr3viz 场景→图表）、benchmark、最终评估
│   ├── interpretation.md      # 模型解释：SHAP 四步模板、快 90 倍的 pred_fun、可加性校验
│   ├── advanced-workflows.md  # 5 大进阶工作流（调优benchmark/图调参/不平衡/联合调优/早停）
│   └── extensions.md          # 扩展生态：生存/因果/空间/时序的任务、重抽样、并行档位
├── scripts/
│   ├── verify_examples.R      # 骨架回归：24 个案例一键实跑（含字典探针，防文档写回已移除的 API）
│   ├── verify_extensions.R    # 扩展回归：6 个自足案例（缺包 SKIP），守 extensions.md 的语法
│   ├── list_example_deps.R    # 从示例本身算出要装哪些 R 包（CI 依赖清单不再手抄）
│   ├── check_answer_api.R     # 幻觉键体检：抓回答里字典中不存在的 lrn()/po()/msr()/rsmp()/tnr()/tsk()/ppl()
│   └── run_evals.mjs          # evals 断言评分器（零依赖 Node）
├── examples/
│   ├── EXAMPLE.md             # 证据件：无/有 skill 双向回放 + 两把尺子的原始输出 + 重跑命令
│   └── replay/                # 四份真实对照答案（baseline-* / skilled-*），可被上面两个评分器直接吃
├── assets/                    # 证据件：门禁实跑转录、mlr3viz 可视化目录矩阵、可 diff 的 SVG 证据卡
├── evals/outputs/             # 评测回答存放处（eval-<id>.md）
└── .github/workflows/
    └── gates.yml              # CI：全量 24 例（ubuntu + windows）+ 全库幻觉键体检 + 断言引擎自检
```

## 验证与测试

**骨架回归**（改动 SKILL.md 示例后必跑）：

```bash
Rscript scripts/verify_examples.R
```

最近一次实跑输出：

```text
[PASS] 最小骨架·分类
[PASS] 最小骨架·回归
[PASS] auto_tuner（svm 条件参数）
[PASS] ppl(branch) 分支调参
[PASS] 时序·custom 滚动折
[PASS] benchmark 调优后比较
[PASS] 早停·best_valid_score
[PASS] selector·整数列与符号选择器
[PASS] greplicate + materialize
[PASS] datefeatures 日历展开
[PASS] Task·访问器语义
[PASS] 调参档案·dtype 与 trafo 尺度
[PASS] learner$deadline
[PASS] 字典探针·文档点名对象
[PASS] PipeOp 类型前置·splines/boxcox/subsample/select
[PASS] selector·integer 与 affected_cols 语义
[PASS] 文档签名·图调参与 lts 预置空间
[PASS] 重抽样实测坑·bootstrap/封装兜底/分层/线程
[PASS] 文档口径·spatialsign 归属 / 依赖包 / validate='test' 静默
[PASS] 文档口径·robustify 图访问器 / 参数 id / 覆盖默认值
[PASS] 可视化·mlr3viz 场景矩阵与前置条件
[PASS] 并行定档·plan_parallel 按拟合耗时定档
[PASS] 早停·档案里的内部轮次与折日志
[PASS] 模型解释·kernelshap 快速 pred_fun 与可加性

=== 汇总：24/24 PASS ===
```

**扩展回归**（改动 `references/extensions.md` 或扩展示例后必跑；缺包自动 SKIP）：

```bash
Rscript scripts/verify_extensions.R
```

最近一次实跑输出：

```text
[PASS] 生存·Cox 与指标
[PASS] 生存·RSF 与线程
[PASS] 因果·DoubleML PLR
[PASS] 因果·因果森林
[PASS] 空间·任务与重抽样
[PASS] 时序·任务与滚动 CV

=== 汇总：6/6 PASS，0 SKIP，用时 32.0 s ===
```

**装依赖**：示例要的 R 包由脚本从示例本身算出，不手抄：

```bash
Rscript scripts/list_example_deps.R                       # 示例到底要哪些包、本机缺哪个
Rscript scripts/list_example_deps.R --print-list          # 只打印待装包名（空格分隔）
Rscript scripts/list_example_deps.R --install             # 装上缺的包
Rscript scripts/list_example_deps.R --mirror --repos <你的 CRAN 镜像>   # 预飞：你的镜像里有没有它
```

`.github/workflows/gates.yml` 每次 push / PR 跑同样三道门禁：**全量** 24 例（ubuntu + windows，不砍案例 / 折数 / 预算）+ 全库幻觉键体检 + 断言引擎自检；失败时红灯自带病因（`FAIL:` / `[幻觉]` 行与安装回执写成 annotation）。

**评测**（evals.json 的 6 个 prompt 覆盖标准流程/红线拦截/时间序列/不平衡/回归/嵌套重抽样陷阱）：把回答存进 `evals/outputs/eval-<id>.md`，然后：

```bash
node scripts/run_evals.mjs --selftest   # 引擎自检（黄金 0 FAIL、违规 5/5、未闭合 fence 5/5）
node scripts/run_evals.mjs              # 逐断言评分，任一 FAIL 退出码 1
```

2026-09-26 双向回放结果（本机实测）：

- **A 组**（按本 skill 纪律作答 ×6）：26 断言全 PASS——skill 教的写法全部通过红线审计
- **B 组**（模拟无 skill 的典型错误 ×6，见 `evals/outputs/negative/`）：12 FAIL 全部抓获——常见种子、测试集直评、图外 SMOTE、时序随机 CV、没量资源就开满并行、嵌套重抽样概念混淆一个都跑不掉

**幻觉键体检**（断言引擎的补尺）。断言只查纪律，查不出"代码写得像模像样但 `po("imputehci")` 这个键压根不存在"：

```bash
Rscript scripts/check_answer_api.R examples/replay/skilled-eval-1.md examples/replay/baseline-eval-1.md
```

它把回答里所有 `lrn()/po()/msr()/rsmp()/tnr()/tsk()/ppl()` 的首参逐个对着 mlr3verse 字典探测，键不存在就点名并附字典自己的 "Did you mean" 提示，退出码 1。本机实测：`baseline-*` 两份 4+4 个幻觉键全部被抓；把 `SKILL.md` + 全部 `references/` + A 组 6 份 + `examples/replay/skilled-*` 一起喂进去，**172 个唯一键 0 幻觉**（这个数随正文增删而变，以现跑为准）。

## 版本与更新历史

**当前发布版本：v2.8.0**（本地已过验证门；`v2.8.0` tag 与推送待发布时执行）。版本号与逐版改动都在仓库里：

**v2.8.0 补什么**：新增**扩展生态**知识层——生存（`mlr3proba`）、因果（`DoubleML` + `grf`）、空间（`mlr3spatial`）、时序（`mlr3forecast`）四类任务的任务创建、专用重抽样、预测对象与并行档位，全部为实跑通过的当前写法；新增 `scripts/verify_extensions.R`（6 例自足回归，缺包自动 SKIP）。核心流程与五大红线不变。

**v2.7.0 补什么**：并行后端按 OS 分支——Windows 只有 `multisession`，Linux/macOS 可用 `multicore`（fork，启动开销约为 multisession 的 1/3，但短拟合仍以串行为准）；`plan_parallel()` 现在返回 `mode` 并附一条可复现的 Linux 实测工作流。

**v2.6.1 修正什么**：并行定档不再"单折就吃满线程"，改为**先量单次拟合耗时**——≲0.1 s 不并行、≳1 s 才开，线程默认 1（实测 LightGBM 小数据加线程慢 9.4 倍、毫秒级拟合开 future 慢 1.5–2.6 倍）；并修正一条 validate 写法的失实说明。

**v2.6.0 新增什么**：并行从"外层并行就把线程压成 1"改为**按机器配置自动定档**（附 `plan_parallel()` 与 mirai 后端坑）；新增 **SHAP 解释模板**（`kernelshap` + `shapviz`，实测快约 90 倍的 `pred_fun`、可加性校验）；早停补上**日志到底在哪**（档案折模型、`attributes()$evaluation_log`、带节点前缀的键名）。骨架回归同步 21 → **24 例**。

| 在哪看 | 内容 |
|---|---|
| [`CHANGELOG.md`](CHANGELOG.md) | 逐版记录，**每版讲清"为什么改"**，不只是改动清单；未发布的改动堆在 `[Unreleased]` 段 |
| [tags](https://github.com/zhjx19/ml-mlr3/tags) | 打 tag 即发版：`v2.8.0`（待发）← `v2.7.0` ← `v2.6.1` ← `v2.6.0` ← `v2.5.0` ← `v2.4.0` ← `v2.3.0` ← `v2.2.0` ← `v2.1.0`；首屏 `version` 徽章读最新 tag（现为 `v2.7.0`，`v2.8.0` 待发） |
| `SKILL.md` frontmatter 的 `version:` | 给 runtime / 市场读的那一份 |

## 致谢

- [tidymodels/skills](https://github.com/tidymodels/skills) —— 官方 skill 的 evals/断言形态与「纪律优先」方法论是本 skill 的对标来源
- [mlr3book](https://mlr3book.mlr-org.com) 与 [mlr3gallery](https://mlr3gallery.mlr-org.com) —— mlr3verse 生态权威文档
- [krishi-shah/ml-engineer-skills](https://github.com/krishi-shah/ml-engineer-skills) —— 「ML 错误检查器」思路的启发
- [mlr-org](https://github.com/mlr-org) —— mlr3 / mlr3pipelines / mlr3tuning / mlr3fselect 等上游包

## License

[Apache License 2.0](LICENSE)

---

*mlr3 生态迭代快：照抄示例前先按 SKILL.md「API 现场校验」探测对象是否存在。*
