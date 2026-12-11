# Changelog

本仓库遵循「发版讲清为什么改」的迭代纪律：每个版本记录动机，不只是改动清单。

## [2.8.0] — 2026-12-04 · 扩展生态补全：生存 / 因果 / 空间 / 时序的当前写法与回归门

### 为什么加

核心 skill 原来只守 `mlr3verse` 的表格建模骨架，扩展到生存、因果、空间、时序就断档了。实跑四章附录后发现：四个扩展**共用同一套 Task / Learner / Measure / Resampling 接口**，但有三处结构性差异（任务类型、重抽样、预测对象），且藏着两个高频陷阱——`terra` 遮蔽 `resample()`、空间任务不允许 `X`/`Y` 列名。这些属于当前生态的稳定事实，不是一次性版本故事，写进知识层可以直接省掉一轮试错。

### Added

- **`references/extensions.md`**：四类扩展的任务创建、预测类型、专用重抽样、外推方式与并行档位。全部为 2026-12-04 实跑通过的写法：`surv.rfsrc` 20 次评估 235 s（4 worker × 2 线程）、`DoubleML` 调参 110 s（4 worker）、`causal_forest` 4000 树约 70 s（8 线程）、`spcv_block` 10 次评估 14 s、`fcst.cv` ARIMA 1.6 s / 随机森林 8.5 s（串行）。
- **`scripts/verify_extensions.R`**：6 例自足回归，数据现场模拟，不依赖书稿工程的 `data/`；缺包时该例 SKIP 而非失败。守 `extensions.md` 里的语法与对象路径。
- **`SKILL.md` 新增「扩展生态」速查表**：五行表给出四类扩展的任务/重抽样/关键对象，附三条最容易踩的规则；知识路由表与自检清单同步。

### Changed

- `SKILL.md` 的 API 实测记录拆成「核心 + 扩展」两段日期，并声明核心 24 例、扩展 6 例两组回归门。
- `README.md` 的文件结构、能力清单与「验证与测试」补上扩展现与实跑输出。

### 验证

- `verify_examples.R` **24/24 PASS**（核心示例未改动，版本自洽检查同步 v2.8.0）
- `verify_extensions.R` **6/6 PASS**（32 s）
- `check_answer_api.R`：全库 + 6 份参考答案共 **188 个唯一字典键，0 幻觉**（扩展键在未装扩展包的环境中按前缀放行，CI 与本地两种装包状态都不误报）
- `run_evals.mjs --selftest` 通过

### 发布与本地部署同步

- **tag `v2.8.0` 已打并推送**（annotated，指向 `447bc93`）；`main` 同步到 `447bc93`，`gates` 徽章显示 **passing**（run [48803768914](https://github.com/zhjx19/ml-mlr3/actions/runs/48803768914)，4 分 45 秒）。
- **扩展回归不进 CI**（本轮明确决定）：`verify_extensions.R` 需要在 runner 上多装 `mlr3proba` / `mlr3extralearners` / `mlr3spatial` / `mlr3spatiotempcv` / `DoubleML` / `grf` / `mlr3forecast` 七个包，收益不抵安装时长；它是**本地门**，缺包自动 SKIP，不影响 CI 的 24 例核心回归与幻觉键审计。
- 本轮网络状况（**已核实，原记录写错过一次**）：本机开着代理，但 git 没有被告知去用它——`http.proxy` 未设、`HTTPS_PROXY` 未设，于是 git 绕过代理直连 `github.com:443`，连续 4 次 21 s 超时；关掉代理后直连反而通，加 `http.postBuffer=524288000` 重试成功。
  教训：这类"连不上"先分清是**代理没被 git 用上**还是**链路本身不通**。只测 TCP 会误判——代理开着时直连地址照样能握手，看起来"链路正常"却传不动数据。要 git 走代理得显式给：`git -c http.proxy=http://127.0.0.1:<port> push`（或设 `HTTPS_PROXY` 环境变量）。
- 本地部署无需同步（其余 runtime 目录均为指向源的链接）。
- **GitHub Release 页面补齐**：此前 Releases 停在上一个版本，只有 `v2.4.0` 有发布页；本轮为 `v2.5.0` / `v2.6.0` / `v2.6.1` / `v2.7.0` / `v2.8.0` 各建一个 Release（版式沿用 `v2.4.0`：本版要点 + 验证 + 安装），`v2.8.0` 标为 **Latest**（`/releases/latest` 已核）。建页用仓库自己的 Git 凭据调 API，`make_latest` 必须传字符串 `"true"` / `"false"`，传布尔会 422。
- **本条目写在 tag 之后**，故 tag 指向的那一版 `CHANGELOG` 尚无此行。

## [2.7.0] — 2026-11-26 · Linux 并行后端（multicore vs multisession）补齐

### Added
- **`plan_parallel()` 返回 `mode`**：`sequential` / `multicore` / `multisession`。规则：每折 1 线程且 `future::supportsMulticore()` 为真 → `multicore`（fork，不序列化 Task）；要给每折多线程 → `multisession`（fork 与 OpenMP 原生线程混用有死锁风险，且 fork 不能嵌套）。`supportsMulticore()` 本身已包含 RStudio / `parallelly.fork.enable` 判断。
- **`scripts/bench_parallel_linux.R` + `.github/workflows/linux-parallel-bench.yml`**：在 ubuntu runner 上实跑两种后端，结果以公开 `::notice::` 注解输出。为什么加：此前的所有数字都来自 Windows（只有 multisession），Linux 的 fork 后端不是同一套开销结构，不能靠推断写进文档。

### 实测（4 核 ubuntu runner，3 worker）
| 案例 | 串行 | multisession | multicore |
|---|---|---|---|
| 短拟合 rpart，5 折 × 10 次 | **1.31 s** | 3.30 s | 2.07 s |
| 长拟合 ranger 图，5 折 × 6 次 | 16.49 s | **10.98 s** | 11.74 s |

结论：multicore 的并行开销约为 multisession 的 1/3，但**短拟合仍不如串行**；长拟合两者相当。所以"按拟合耗时定档"的规则跨平台不变，只有"选哪个后端"按 OS/线程数分。

### Changed
- `SKILL.md` 红线 5 与 `references/resampling.md` §9.5 补"Windows 与 Linux 的后端不同"（含上表）；`verify_examples.R` 用例 22 增加 `fork_ok` 两个分支的断言（Windows 上也能测多核分支的判定逻辑）。
- 书稿同步：ch02 并行小节与 ch12 附录补 Linux 口径（multicore 的收益、何时退回 multisession）。

### 发布与本地部署同步
- **tag `v2.7.0` 已打并推送**（annotated，指向 `c20936b`；`gates` 徽章对 `main` 显示 **passing**）。
- 本轮网络状况：HTTPS 代理时通时断，`api.github.com` 匿名配额用尽（`403 rate limit exceeded`），拉取 CI 状态改用仓库的 **gates 徽章**（徽章端点不受 API 配额限制）；代码与 tag 推送走 SSH。
- Linux 实测工作流：https://github.com/zhjx19/ml-mlr3/actions/runs/45740067552（注解 `LINUX_BENCH` / `A_short_rpart` / `B_long_ranger`）。
- 本地部署无需同步（其余 runtime 目录均为指向源的链接）。
- **本条目写在 tag 之后**，故 tag 指向的那一版 CHANGELOG 尚无此行。

## [2.6.1] — 2026-11-26 · 并行口径按实测收紧（先量拟合耗时）

### Changed
- **红线 5 / `resampling.md` §9 的定档规则从"单折给满线程、多折按物理核均分"改为"先量单次拟合耗时，再定档"**：单次拟合 ≲ 0.1 s 不开 future；0.1–0.5 s 中性；≳ 1 s 才开折并行。线程默认 1，只有"折数 < 物理核 且 单折 ≥ 1 s"才按 `phys %/% workers` 分配。为什么改：对全书 12 章案例实跑（20 逻辑核 / 14 物理核）发现两处反向偏差——① **单折给满线程并不快**：21k 行 XGBoost 1→13 线程 0.22→0.30 s；LightGBM 2.9k×82 1→13 线程 **0.18→1.70 s（慢 9.4 倍）**；② **毫秒级拟合开 future 反而慢 1.5–2.6 倍**（rpart 1.6→3.4 s、nnet 1.6→3.2 s、sonar ranger 1.5→4.0 s）。真正值得开的是长拟合：ranger 图 26.2→12.8 s（2.05 倍）、CatBoost 图 **275.1→118.8 s（2.3 倍，10 次评估）**、特征选择 14.6→10.0 s（1.5 倍）。
- **`plan_parallel()` 增加 `fit_secs`**（默认 `NA` = 没量过 → 最保守的 1 线程档）：单折慢拟合才 `phys - 1`，多折慢拟合才 `phys %/% workers`；正文补一句"用 `learner$state$train_time` 量一次"。
- **修正 `advanced-workflows.md` §5 一条失实**：`lrn(..., validate = 0.2)` 在当前 mlr3 下**不报错**（`validate` 是 Learner 字段，会静默写进字段、训练也生效），原文"会报错"改为"不走参数校验、推荐 `set_validate()`"。

### 验证
- `verify_examples.R` 用例 22 改名并重写（按 `fit_secs` 定档的 9 条断言 + `state$train_time` 探针），**24/24 PASS**；版本自洽 v2.6.1。
- 幻觉键体检、断言引擎自检同前。
- 证据与复现：`E:/Quarto/r-mlr3-ppt/bench-parallel/REPORT.md`（7 个实验脚本 + CSV + 原始日志）。

### 配套的书稿改动（不在本仓库）
- ch02 补并行总规则；ch04 修注释；ch08 / ch10 加 `plan()`（1.5 倍 / 2.05 倍）；ch12 附录按实测重写；ch13 / ch14 注释按实测精确化；ch05 / 07 / 09 / 15 / 16 不动（实测并行中性或更慢）。

### 发布与本地部署同步
- **tag `v2.6.1` 已打并推送**（annotated，指向 `fe59f59` = CI run #21 验证过的那一版；verify-examples ubuntu / windows + evals-selftest 三 job 全 success）。
- 本轮推送时本机 HTTPS 代理（`127.0.0.1:9567`）不可用（`Recv failure: Connection was reset`），改用 SSH 通道推送（`git@github.com:zhjx19/ml-mlr3.git`），远端 ref 已用 `ls-remote` 核对。
- 本地部署无需同步：其余 runtime 的 skills 目录都是指向 `.config/opencode/skills/ml-mlr3` 的链接。
- **本条目写在 tag 之后**，故 tag 指向的那一版 CHANGELOG 尚无此行。

## [2.6.0] — 2026-11-26 · 发布（并行按机器自动定档 + 早停/SHAP 模板）

### Added
- **`references/interpretation.md`：SHAP 解释的四步模板**（模型 → 快速 `pred_fun` → `kernelshap` → `shapviz`）。为什么加：skill 此前只到"评估指标 + 可视化"，没有任何模型解释内容；而 `kernelshap` 在 mlr3 图学习器上有一个不写就**跑不完**的坑——`predict_newdata()` 每次调用重建 Task，实测 40 次调用 **11.7 s**，直调底层 booster **0.13 s**（约 90 倍）。模板给出剥包装的取值路径（图学习器末端模型被包成 `list("wrapper")`，真身在 `attr(m[[1]], "model")`）、`bg_X` 决定 baseline、`m` 必须偶数、可加性校验与六条报错原文。用例 24 用真实训练出的图学习器验证取值路径与可加性（误差 < 1e-6）。
- **`references/advanced-workflows.md` §5 补"早停日志在哪里"**。为什么加：原 §5 只写到调优代码，读者按 ch12 的写法去 `map_int(internal_tuned_values, "nrounds")` 会落空——图学习器里键名带节点前缀（`classif.xgboost.nrounds`），且最终模型重拟合时 `$internal_tuned_values` 是**空**的，早停曲线只存在 `at$archive$learners()` 的折模型里，挂在 booster 的 `attributes()$evaluation_log`（不是 `xgb.attributes()`）。另记一条构造期陷阱：只调内层轮次时 `auto_tuner()` 报 `To only conduct internal parameter tuning, use tnr('internal')`。调优示例同步补 `store_models = TRUE`（不存模型就取不到日志）。

### Changed
- **并行按机器配置自动定档**（`SKILL.md` + `references/resampling.md` §9 重写）。为什么改：旧口径把"外层按折并行 → learner 线程必须压成 1"当成通则，但实测 mlr3 的学习器**构造时一律是 1 线程**（`nthread` / `num_threads` / `thread_count` / `num.threads` 现探都是 `1`；底层库"默认全核"在 mlr3 里被覆盖了）。于是旧写法只覆盖了"折多"这一种情形，holdout / 单次拟合时反而默认单核跑完全程。新口径给三档决策表 + 一个可直接抄的 `plan_parallel()`：1 折不并行、靠 `set_threads(n = phys - 1L)` 吃满机器；多折 `workers = min(折数, cores - 1, 内存档)`、`thread = phys %/% workers`；benchmark 的并行单位数要乘学习器/任务数。证据来自 ch12：内层 holdout 开 future 反而慢 4 倍（20 个候选 41.4 s → 10.1 s），worker 超过折数不会更快，裸库显式给小线程值反而慢 24%/54%。另补两条后端事实：`set_threads(learner, nthreads = 1)` 的错名被 `...` 吞掉；mlr3 1.8.0 的 `future_map()` 若发现环境里设了 `mirai` daemons 会绕过 future，`future::plan()` 不生效。
- **用例 21 → 24**：新增「并行定档·plan_parallel 三档与默认线程」「早停·档案里的内部轮次与折日志」「模型解释·kernelshap 快速 pred_fun 与可加性」。文档里的分档公式、默认线程值、键名前缀、日志位置都是字面量，不钉就会随上游漂移。

### 验证
- 本机（Windows / R 4.6.2 / mlr3 1.8.0 / mlr3learners 0.16.0）：`Rscript scripts/verify_examples.R` → 版本自洽 **v2.6.0** + **24/24 PASS**，退出码 0（同日多次实测 92–148 s，机器负载波动，用例与断言未变）。
- `Rscript scripts/check_answer_api.R SKILL.md "references/*.md" ...` → **172 个唯一字典键，幻觉 0**。
- `node scripts/run_evals.mjs --selftest` → 引擎自检 PASS（黄金 0 FAIL、违规 5/5）。
- `Rscript scripts/list_example_deps.R` → hard 17 / opt 8（kernelshap、shapviz 新增为可选依赖，被 `requireNamespace()` 守卫），本机缺失 = 无。
- 实测记录逐条：`availableCores() = 20` / `detectCores(logical = FALSE) = 14` / `ps_system_memory() percent = 56.9`；`rsmp("holdout")$iters = 1`、`rsmp("cv", folds = 5)$iters = 5`；`lrn("classif.xgboost")$param_set$values$nthread = 1`（ranger / lightgbm / catboost 同）；`kernelshap 0.9.1` 的 `m must be even`。
- 未做的事：未把 SHAP 模板推广到 lightgbm / catboost 的具体取值路径（只写了"换底层模型那一步"）；未给 SHAP 的图做逐图读法表（交给 shapviz 手册）；`evals/outputs/eval-*.md` 与 `examples/replay/*` 保持原样——其中"外层按折并行时线程压 1"的写法在 `workers = 8` 的语境下仍然成立，不是错的，只是不再是唯一档位。

### 版本
- **版本号 2.5.0 → 2.6.0**（minor：新增 `references/interpretation.md`、新增 3 个用例 21 → 24、红线 5 与 `resampling.md` §9 的并行口径重写；无破坏性改动）。三处同步：`SKILL.md` frontmatter / README「当前发布版本」段 / 本 CHANGELOG 条目——由 `verify_examples.R` 开头的元数据自检把关（本轮实跑输出 `[OK] 版本自洽 v2.6.0`）。

### 发布与本地部署同步
- **tag `v2.6.0` 已打并推送**（annotated，指向 `da5c7f6` = CI run #19 验证过的那一版；三 job 全 success：verify-examples ubuntu / windows + evals-selftest）。守仓库纪律"三 job 全绿后才打"。
- **本地部署无需同步**：其余 runtime 的 skills 目录（`.claude` / `.codex` / `.workbuddy` / `.zcode` / `.openclaw-autoclaw` 等）都是指向 `.config/opencode/skills/ml-mlr3` 的 Junction / SymbolicLink，源改一处即全部生效。
- **本条目写在 tag 之后**，故 tag 指向的那一版 CHANGELOG 尚无此行，特此说明。

## [2.5.0] — 2026-10-07 · 发布（可视化小节补齐：mlr3viz 点名 + 场景→图决策表 + 活体实跑）

### Fixed
- **`references/evaluation.md` §5 回归可视化代码块在 skill 自己的最小环境下跑不通**。为什么改：那段用裸名 `ggplot()` / `aes()` / `geom_point()` / `mutate()` 手写散点图与残差图，而 `library(mlr3verse)` **既不 attach ggplot2 也不 attach dplyr**——本机逐字复刻实跑，两块都报 `could not find function "ggplot"`（`autoplot` 能用只是因为 mlr3verse 把它再导出了，`ggplot2` 在 `search()` 里根本没有）。SKILL.md 第 271 行当时正把读者指向这段写法。更根本的是**这段手写代码本来就是多余的**：mlr3viz 的 `autoplot(PredictionRegr)` 自带 `xy`（默认）/ `residual` / `histogram` / `confidence` 四类图。现改为原生调用，并补一句"确实要自己加图层时必须 `library(ggplot2)` 或 `ggplot2::` 前缀"。

### Added
- **「评估必附可视化」升级为场景→图决策表（SKILL.md + `references/evaluation.md` §4.1）**。为什么加：原表只有"任务 → 必附图"两行（分类 ROC、回归散点），回答不了"我手上这个对象该画哪一种图"。新表按**要回答的问题**组织（折间稳定性 / 判别力 / 定阈值 / 拟合诊断 / 模型比较 / 调优收敛 / 特征筛选 / 决策边界），每行给出对象类型、`autoplot()` 调用与前提条件；并写清选图两步法：先定问题 → 定对象，再定 `type`——同一份 `rr` 能画五六种图，选错对象比选错 `type` 更常见。
- **点名 mlr3viz 及其依赖分层**。为什么加：全仓库此前 grep `mlr3viz` **只在 CHANGELOG 里出现过一次**（讲 precrec 那条），正文从未点名，读者不知道 `autoplot()` 背后是谁、要不要单独装。现写明：mlr3viz 是 **mlr3verse 的硬依赖**（`packageDescription("mlr3verse")$Imports` 现场可查，`mlr3viz (>= 0.10.0)`，**不必单装**）；要单装的是它 **Suggests** 里的后端——ROC/PRC→`precrec`、`pairs`/`duo`→`GGally`、学习器结构图→`ggfortify`/`ggparty`、benchmark `type="ci"`→`mlr3inferr`、`marginal`/`parameter` 的 patchwork 类→`patchwork`。功能本体与"某些图"的依赖边界，此前是混在一起的。
- **§6.5 前置条件与报错原文对照表**（8 条，全部实测复现）。为什么加：这些报错（`Need predicted probabilities…`、`store_models = TRUE`、`two features for classification`、`multiple tasks`…）是读者照着文档补配置时的唯一线索，措辞就是契约。以表列出"报错原文 → 缺什么"，避免把缺 `predict_type` 误诊成图画错了。
- **§4.3「用 `rr` 还是 `rr$prediction()`」**。为什么加：`autoplot(rr, type = "roc")`（折间合并，mlr3viz 手册记作 micro averaged）、`autoplot(rr$prediction(), type = "roc")`（合并预测对象）与 `rr$aggregate(msr("classif.auc"))`（逐折均值）是**三个不同口径**，此前文档只写了其中一条，读者无法在报告里说清自己用的是哪个。
- **`assets/viz-matrix-2026-10-07.txt`**：本轮 mlr3viz 目录矩阵的实跑转录（环境 / 24 个 S3 方法清单 / 场景矩阵 PASS 表 / 报错原文 / 两条新限制 / 骨架回归 21-21）。

### Changed
- **`scripts/verify_examples.R` 新增用例 21「可视化·mlr3viz 场景矩阵与前置条件」**（shipped 20 → 21 例）。为什么加：可视化代码块此前**不在任何门禁覆盖范围内**——`verify_examples.R` 里 grep `autoplot|ggplot|precrec` 零命中，所以上面那条"跑不通的 §5"能一路绿着发出去。新用例做三件事：① 复刻最小环境（断言 `library(mlr3verse)` 后 **mlr3viz 与 ggplot2 都没被 attach**、但 `autoplot` 可用）；② 把决策表里的推荐调用逐条**真渲染**（`print()` 进 png 设备 + 校验文件大小 > 1KB，抓只在绘制期暴露的错误；可选后端 `precrec`/`ranger` 用 `requireNamespace()` 内联守卫，缺失只跳过该条、不吞掉其余断言）；③ 钉住 8 条前置条件报错原文，措辞漂了就红——文档 §6.5 对照表的字面量因此有了守卫。
- **用例 21 首推 CI 双平台红：`patchwork` 是"扫描器看不见的间接依赖"**。为什么改：本仓库的依赖清单规则是"从示例本身算出"（字典键 `$packages` + 正文 `pkg::` + `library()`，被 `requireNamespace()` 守卫的归为可选）。而 `autoplot(instance, type = "marginal" / "parameter")` 对 **patchwork** 的依赖是**运行期内部的**——用例里既没有 `patchwork::` 也没有 `library(patchwork)`，扫描器看不见，于是没进清单；本机装着 patchwork（别处带来的），CI 干净库里没有，调用即报 `The following packages could not be loaded: patchwork`。CI run #14 / #15 的注解把病因原样点名：`[FAIL: The following packages could not be loaded: patchwork] 可视化·mlr3viz 场景矩阵与前置条件` + `=== 汇总：20/21 PASS ===`。修法与既有可选后端（`precrec` / `ranger`）一致：`requireNamespace("patchwork")` 内联守卫，缺失只跳过 `marginal` / `parameter` 两条断言，不吞掉其余断言；`patchwork` 随之进入 opt 清单（`hard 17 / opt 4` → `hard 17 / opt 5`，待装 21 → 22）。顺带把 `surface` 那条断言显式传 `learner = lrn("regr.featureless")`，使它不依赖 ranger（实测换插值学习器不影响该报错原文，整数超参才触发）。**教训一句话（我自己在 [2.4.0] 里写过、这次自己踩了）**：本机装着 ≠ 干净机器跑得动；间接依赖只要不落在扫描器认识的那三种形态里，就永远只在别人的机器上暴露。
- **顺带修 `gates.yml` 的 step 名**：`Run skeleton regression (20 cases)` → `(21 cases)`。为什么改：上一轮同步了文件头注释与各文档的"21 例"，却漏了这个会显示在 CI 界面与注解里的字面量——口径不一致就在最显眼的地方。
- **用例 21 第二次推上去仍红（CI run #16）：断言与"可选后端是否就位"耦合**。为什么改：`expect_err(autoplot(bmr, type = "roc"), "multiple tasks")` 与 `expect_err(autoplot(pred_resp, type = "roc"), "Need predicted probabilities")` 这两条，在**装了 precrec** 的机器上撞的是 mlr3viz 的理论契约，在**没装 precrec** 的干净机器（CI）上先撞依赖检查 → 报 `The following packages could not be loaded: precrec`，于是 `grepl(pattern, msg, fixed = TRUE)` 对不上、整例红。病根不是代码写错，而是**断言默认了"本机恰好装着 precrec"**——同一类环境耦合，本轮撞了两次（先 patchwork、再 precrec）。修法两条：① 按 `requireNamespace("precrec")` **二选一钉住两种环境的报错原文**（`if/else`），使断言在任一环境都被真正执行；② 在守卫块内加两行**依赖钉**（`precrec::evalmod` / `patchwork::wrap_plots`）——扫描器只认三种形态，被守卫的包必须同时落在那三种形态里才会进安装集，这两行既是"后端真的可用"的探针，也是"让 CI 装上它、断言不再静默 SKIP"的手段（此前 patchwork 能进清单纯属我注释里恰好有那几个字样，属偶然；现改成明写并注明勿删）。**自证**：把本机 `library/precrec` 临时改名以模拟 CI 环境（`try/finally` 保证还原），两条分支各自 21/21 PASS。
- **一个副产教训：依赖扫描器连注释一起读**。我在解释扫描器规则时把三种形态写成"`pkg::`"，结果清单里凭空多出一个叫 **`pkg`** 的包、`本机缺失 = pkg`（`hard 17 → 18`）。改掉措辞后恢复。**规矩**：在 `scripts/verify_examples.R` 里写字面量 `X::` 或 `library(X)` 就等于**声明依赖**，解释性文字要绕开这两种形态——这条已写进用例内注释。
- **调优图新增"两类返回对象"说明（§6.3 / §6.6）**。为什么改：`autoplot(instance, type = "marginal")` 与 `"parameter"` 返回的不是 ggplot，而是 patchwork 的 **`DelayedPatchworkPlot`** 延迟对象——实测 `class()` 如此，`ggsave()` 报 `no applicable method for 'grid.draw' applied to an object of class "DelayedPatchworkPlot"`，**`library(patchwork)` 也救不了**（patchwork 1.3.2 只为该类注册了 `print`，`methods(class = "DelayedPatchworkPlot")` 只返回 `"print"`）；`pairs` 则是 GGally 的 `ggmatrix`（`ggsave` 可用）。落盘修法写成 `png(...); print(p); dev.off()`。顺带记下 `surface` 的适用范围：**两个超参都必须是连续型**，含整数超参（`minsplit`/`maxdepth`）时当前版本报 `Incompatible types during auto-converting column '…'`（`p_int()` 显式声明也拦不住），同一实例其余七类调优图不受影响。
- **Filter 图的 `type` 取值纠正**：只接受 `"boxplot"`（默认）。标题写作"纠错"而非"新增"：mlr3viz 手册自身矛盾——description 写 `'"barplot"'`（默认），usage 写 `type = "boxplot"`，实测传 `"barplot"` 直接 `Assertion on 'type' failed: Must be element of set {'boxplot'}, but is 'barplot'.`。文档按实测口径写，并注明手册 description 是笔误。
- **README / README.en.md 文件树里 `evaluation.md` 的说明**同步为"指标、可视化（mlr3viz 场景表）、benchmark、最终评估"。

### 验证
- 本机（Windows / R 4.6.1 / mlr3viz 0.11.2）：`Rscript scripts/verify_examples.R` → 版本自洽 **v2.5.0** + **21/21 PASS**，退出码 0（同日多次实测合计 75s / 105s / 276s——机器负载波动，用例与断言未变）。
- `Rscript scripts/check_answer_api.R SKILL.md "references/*.md" "references/feature-engineering/*.md" "evals/outputs/eval-*.md" "examples/replay/skilled-*.md"` → **169 个唯一字典键，幻觉 0**（本轮正文新增键使计数 168 → 169）。
- `Rscript scripts/list_example_deps.R` → 待装 **23** 个（hard 17 / opt 6），本机缺失 = 无。hard 从 16 升到 17 是本轮引入的：新用例里有 `ggplot2::theme_bw()`，按既有规则（正文里的双冒号前缀即入清单）`ggplot2` 进清单——它本就是 mlr3viz 的硬依赖，实际不会缺，但清单口径保持"从示例算出"而非手抄；opt 从 4 升到 6 是两行依赖钉的副产物（`patchwork`、`precrec`，见上条 CI 红）。
- `node scripts/run_evals.mjs --selftest` → 引擎自检 PASS。
- 可视化专项目录矩阵（含未进 CI 的全类型扫描、`surface` 限制的 4 组对照、每条报错原文）：见 `assets/viz-matrix-2026-10-07.txt`。
- 未做的事：未改 `gates.yml` 的步骤结构（新用例随既有步骤自动跑）；未把 mlr3viz 的**全部** 24 个 S3 方法写进正文（聚类 `TaskClust`/`PredictionClust`/`LearnerClust*` 与 `EnsembleFSResult`/`OptimInstanceBatchSingleCrit` 超出本 skill 的分类/回归主线，仅在资产转录里留清单）。

### 发布与本地部署同步
- **tag `v2.5.0` 已打并推送**（annotated，指向 `dc9d3f3` = CI run #17 验证过的那一版；三 job 全 success：verify-examples ubuntu / windows + evals-selftest）。守仓库纪律"三 job 全绿后才打"：本版因可视化用例的环境耦合连红三轮（#14 / #15 / #16），修完 #17 转绿才打。推送途中 GitHub 对**只推 tag** 回了一次 500（`Internal Server Error`，SSH 与 HTTPS 皆然），退避重试 + 显式 refspec 后成功——服务端瞬时故障，非仓库问题（同期的分支推送一直是好的）。**本条目写在 tag 之后**，故 tag 指向的那一版 CHANGELOG 尚无此行，特此说明。
- **版本号 2.4.0 → 2.5.0**（minor：新增回归用例 21、新增 `references/evaluation.md` §4–§6 与 §6.5 对照表、新增 `assets/viz-matrix-2026-10-07.txt`；无破坏性改动）。三处同步：`SKILL.md` frontmatter / README「当前发布版本」段 / 本 CHANGELOG 条目——由 `verify_examples.R` 开头的元数据自检把关（本轮实跑输出 `[OK] 版本自洽 v2.5.0`）。
- **本地部署同步（非仓库改动，记此备查）**：`.qoder-cn/skills/ml-mlr3` 原为与源同 commit（`8809ec3`）、工作树干净的独立 clone（`git status` 空、该 commit 已在 `origin/main` 上），本轮**删除并改为指向源的 Junction**，与其他 5 份一致：`.claude` / `.codex` 本就是 Junction，`.workbuddy` / `.zcode` / `.openclaw-autoclaw` 本就是 SymbolicLink——6 份全部指向 `.config/opencode/skills/ml-mlr3`，此后源改一处、6 个 runtime 同步生效，不再有"多份副本各说各话"的风险。
- **仓库外的临时备份也转为链接**：`.openclaw-autoclaw/workspace/.openclaw/tmp/mlr3-ac-backup/ml-mlr3`（停留在 v2.1.1 / 2026-09-22 的旧 clone，无独有提交，唯一未跟踪文件是 175 字节的 `_store_meta.json` 本地安装存根）已删除并改为 Junction；该元数据已留档到 `%TEMP%\opencode\mlr3-ac-backup_store_meta.json` 以防万一。
- **Desktop 独立副本（`Desktop/AI笔记/学习/opencode skills/ml-mlr3`）本轮未动，待用户定**：它停在 `8809ec3` / v2.4.0、无独有提交、工作树干净，与源只有"最新几个提交"的差距——技术上同样是可删的陈旧克隆，但它的**位置语义是"备份"**，而 Junction 指向源、源坏它一起坏，转换等于取消备份。是转链接还是保留独立 clone，等用户明确。

## [2.4.0] — 2026-09-26 · 发布（门禁四次量尺 + README 修正 / 英文版 / 证据卡 / 系统前置）

### Fixed（README 两处失实/不一致 + 可复现证据卡）
- **README「已知限制」一句失实修正**。为什么改：原文说 ubuntu 缺 `libglpk.so.40` "不影响任何示例与正文口径"，但 CI 公开公告显示该缺库令 `igraph.so` 无法 `dlopen` → `classif.kknn` 加载失败（`AFTER_INSTALL: kknn=MISS`），而用例 `ppl(branch) 分支调参` 正依赖 `classif.kknn`，在 ubuntu 上无法执行。改为如实写明"影响面 = 该用例在 ubuntu 无法执行"，并说明已在 workflow 显式补系统前置，Ubuntu 已由 CI run #11 验证转绿。
- **README 口径统一**：「它跑的**四道**」与下文「做**三件事**」、`gates.yml` 头部「**三道门禁**」三处对同一件事有两个数字，统一为"三道门禁"。
- **README 补联网/耗时提示**：`Rscript scripts/test_install_logged.R scripts/list_example_deps.R` 会在临时库里真实联网装包，受限网络下可能耗时数分钟——此前与几条秒级命令并列列出却无提示。
- **README 补"为什么不开 marketplace 通道"**：与 CHANGELOG [2.4.0] 移除 `.claude-plugin/` 的取舍对齐，一句话讲清理由。

### Added
- **`README.en.md` + 双语互链**：中英首行 `<sub>🌐</sub>` 互链。为什么加：首屏 `description` 已改英文以利跨 runtime 检索，英文读者点进来却只有中文 README；现补齐同结构的英文版，内容与中文版逐节对应（版本段同样声明 v2.4.0）。
- **`assets/evidence-card.svg` + `scripts/render_evidence_card.mjs`**：把门禁的真实转录（`assets/gates-output-*.txt`）渲染成一张可提交、可 diff 的 SVG 证据卡。为什么是 SVG 不是 GIF：录制工具（vhs/asciinema/ffmpeg）不是人人都有，SVG 只依赖 node，任何人 `node scripts/render_evidence_card.mjs <txt> <svg>` 都能从同一份转录重录——满足"Showcase 必须可复现"。
- **`gates.yml` 系统前置步骤**：ubuntu job 在装依赖前 `apt-get install -y libglpk40`，把系统级前置写成明面上的备料步骤，而非静默修断言。**已在 CI run #11 验证 ubuntu 转绿。**

### 验证
- 本轮改动后（本地）：`verify_examples.R` 版本自检 + 20/20 PASS；`check_answer_api.R` 168 键 0 幻觉；`run_evals.mjs` A 组 26 PASS / B 组 12 FAIL；`test_install_logged.R` 十节全过（真实联网装包，本机 >5min）。
- 线上 CI（run #11 @ `e4e3566`）：ubuntu / windows / selftest **三 job 全 success**，系统前置 `libglpk40` 在 CI 上验证通过（此前 ubuntu 的灯为红）。
- 本地部署同步（非仓库改动，记此备查）：`.config/opencode/skills/ml-mlr3` 与 Desktop 备份两份独立 clone 由 v2.1.1 快进至 v2.4.0（`39 / 0` 可 ff），其余 5 份 Junction/Symlink 随之生效。

### 前序（并入 v2.4.0）：门禁给自己量了四次尺，第四条线收在边界内

### Changed（本轮收尾：README 去过程叙事 + 补回本项目自己的版本号）
- **README 里那三大段门禁 internals 删掉了**（依赖清单怎么从手抄改成算出来、硬软锚点账、`--mirror` 预飞、通道纯度、四轮安装诊断的逐轮读数）。为什么改：用户 2026-09-26 直接指出"这些没什么用的东西为什么还要放在 README 里"——那是**我做门禁的过程**，不是**用户装它要知道的契约**；细节在 CHANGELOG 里一条没少，README 只留四行命令、一句"红灯自带病因"、一句"环境只报不修"、一行已知限制。**顺手纠一个我自己外推错了的规矩**：用户此前说的是"别放 mlr3 / mlr3pipelines 包更新说明（NEWS）里的版本号"，我执行成了"本项目不提版本号"，结果仓库有 tag（`v2.1.0`/`v2.2.0`/`v2.3.0`）有 CHANGELOG，README 首屏却一个版本号都没有——公开读者无从判断自己装的是哪一版。现在补回：README 新增「版本与更新历史」段 + 首屏取最新 tag 的 `version` 徽章 + `SKILL.md` frontmatter 的 `version:`，三处随本版定为 `2.4.0`。**并且给这件事钉了一道尺**：`scripts/verify_examples.R` 开头新增一条不计入用例数的元数据自检，比对 SKILL.md frontmatter / README 版本段 / CHANGELOG 最新已发布条目三处，不一致直接红——理由是这个仓库历史上真出过"两份平行的版本元数据各说各话"（那份 marketplace 声明已归档移除），版本号抄在两处就会分家是结构性风险而不是巧合。上游包 NEWS 版本号不进正文这条规矩不变：正文只留一行实测环境记录 + 当场探测的纪律。本版 tag `v2.4.0` 已于 2026-09-26 发布（CI run #11 三 job 全绿后打）。**本版推前实跑**：`verify_examples.R` 元数据自检 `[OK] 版本自洽 v2.4.0` + `20/20 PASS`（连跑两次：合计 78s / 52s，同一套上次记的是 25s——机器变慢的原因没查，用例数与断言一条没减，计时账本来就为此而留）、`check_answer_api.R 168 个唯一键 0 幻觉`、`test_install_logged.R` 十节全过（含 §10 定义顺序尺）、`--install` 干跑 `need=20 todo=0` 且 `cran_release core=10 dev=-`、`run_evals.mjs --selftest` 引擎 PASS。

### Added（本轮：安装步骤自诊断，已收口）

- **安装步骤自带病因；三轮线上读数后收口（用户 2026-09-26 定的边界：环境这块门禁不自作主张）**。起点：ubuntu job 连续红在装依赖，而公开通道只有一句 `硬依赖安装失败: kknn`（`/logs` 要仓库权限 403，匿名读者只有 annotations），也就是本 skill 那条"红灯必须自带病因"的纪律在门禁自己的安装步骤上是失效的。于是把安装改成子进程 + `system2(stdout=TRUE, stderr=TRUE)` 收日志，让它自己说话：`TARGET_LIB` / `REPOS_USED(option)` / `REPOS_REQUESTED` 三条回执（区分"装到别处去了"和"真的装不上"，且**配置里的仓库**与**实际请求的仓库**各自 collapse 成一行——早先一句 `paste()` 会按元素循环，把两串长度不同的仓库配成假一对，公告里读到的 `posit.co 配 r-universe` 就是这么来的假数据）、装前/装后逐包可加载状态 `BEFORE_INSTALL` / `AFTER_INSTALL`、全库普查 `UNLOADABLE_BEFORE/AFTER`（清单全绿也照样 `::warning::`）、失败时按**磁盘上有/没有**分两类点名 + `unloadable_deps()` 往下钻一层 + `ldd_missing()`（unix）把缺的系统库名一起贴出。**三轮读数各自推翻一个我此前写下的结论**，这是这条线唯一的收获：① "RSPM 二进制没被用上、被一次 igraph 级编译拖爆"——错，`source=0` / `win_unpacked=171`，162s 全花在下载；② "kknn 装前可加载、装完被高优先级库遮蔽"——也错，`BEFORE_INSTALL` 那一刻它已经是 MISS；③ 真因是 **`igraph.so` dlopen 失败 = 缺系统库**，而 `install.packages` 只看"装没装过"、装了就直接跳过，所以 1062 行日志里 `kknn` 零出现、一行报错都没有、三次 `rc=0`、重试对这类病结构性无效。**"缺"这个字底下压着三种不同的病**（没装上 → 查日志；装前能加载装完加载不了 → 库遮蔽；磁盘上有却 dlopen 不了 → 运行环境缺系统库），`closure_missing()` 那句"传递依赖里还缺: 无"不是谎、是**口径不对**：它量磁盘，这个病在加载。第三条病在 README 里换成了一句给用户的话（缺什么就点名什么，你自己装完再重试）。**第四轮的红是我自己造的**：`0e63c74` 让 ubuntu 和 windows 一起红，公告只有 `object 'bundled' not found`——普查代码用了定义在它之后（扫描段第 244 行）的常量，而锚点安装在第 225 行；本机 `todo=0` 压根不调用 `install_logged()`，四道门禁于是全绿。修法是把 `bundled` 上移，并补两样让这类"CI-only 路径本机不跑"的盲区以后藏不住：harness **§10** 按**顶层表达式顺序**断言 `install_logged()` 用到的 5 个常量全部早于首个调用点（前面九节"把定义抽进新环境 eval"的验证方式天生看不见顺序问题），以及 `--install-probe <包>`——本机**复演**那条干净机器才走的路（临时库放 `.libPaths()[1]`，只装一个包，绝不动用户库，不进 CI）。复演第一次跑就量出一条真发现：`UNLOADABLE_BEFORE/AFTER: RWekajars rJava rjags`，本机磁盘上一直躺着三个加载不了的包（`rJava` 缺 JVM、`rjags` 缺 JAGS），和 ubuntu 的 `igraph` 同一类病。**过程中 harness 抓到三条真 bug，全部是跑出来的不是读出来的**：`why_missing()` 初版写成 `loadNamespace(p, character.only = TRUE)`（那是 `library()` 的参数）→ 对任何包稳定返回 "unused argument"，一条看着像真病因的假病因；`deparse()` 对长/命名向量返回**多行**字符向量，塞进 `sprintf` 会按元素循环，把一条 `install.packages(repos = c(...))` 劈成两条碎语句（症状是 rc≠0 + `unexpected symbol`，极易误诊成"仓库坏了"）；`why_missing()` 成功分支不挂包名，于是整句话被 `sub()` 当成包名喂给 `ldd_missing()`。还有三条是环境类自伤：`system2(env=…)` 在 Windows 会把命令行拼歪（rc=5）；`--vanilla` 连 `.Rprofile`/`.Renviron` 一起跳过，而 runner 的二进制通道正靠它生效；`R.home("bin")` 在 Windows 是 `bin/x64`。产物原先直接写在仓库工作目录，本机跑一次多出一堆未跟踪的 `install_*.log`（已改 `tempfile()`，清走 6 份遗留）。**收口决定与最后一次读数**：用户 2026-09-26 定了边界——环境搭建（含系统库）门禁不自作主张，只点名缺什么，由用户自行装好再重试。`91a482d`（含上面那两样修复）推上去后读数一次到位：**windows job 恢复全绿**（`todo=4`、`20/20 PASS` 合计 30s、`UNLOADABLE_BEFORE/AFTER` 两端皆空、`soft_anchor mlr3extralearners = 1.7.0` 走的是 CRAN 版）；ubuntu 的公告把真凶整句给了出来：`[kknn] 已安装但加载不了 … igraph 加载失败原文：unable to load shared object '/home/runner/work/_temp/Library/igraph/libs/igraph.so': libglpk.so.40: cannot open shared object file` + `ldd[igraph] 缺的系统库: igraph.so: libglpk.so.40 => not found`，而且普查给出了因果顺序：装前 `UNLOADABLE_BEFORE:` 为空、装后变成 `igraph` —— 是**这次从 RSPM 解包进来的那个 igraph 二进制需要 `libglpk.so.40`，镜像里没有**。三条尺（`why_missing` + `unloadable_deps` + `ldd_missing` + 全库普查）在同一条公告里互相印证，这条线到此为止：**它不改 skill 正文一个字**，README 只留一行可执行的已知限制（`libglpk.so.40` 在 Debian/Ubuntu 上由 `libglpk0` / `libglpk-dev` 提供，这一对应按发行版惯例给出、未在 runner 上实装验证）。**本机实测收口数**：`test_install_logged.R` 十节全过、`--install-probe fastmap` rc=0（91 行日志）、`--install` 干跑 rc=0（`need=20 todo=0`，`cran_release core=10 dev=-`）、`--mirror` rc=0、`verify_examples.R 20/20 PASS`（合计 25s / 墙钟 25s）、`check_answer_api.R` 幻觉 0、`run_evals.mjs --selftest` 引擎 PASS。

### Fixed
- **CI 的失败诊断路径（`.github/workflows/gates.yml` step 5/6）**。为什么改：v2.3.0 推上去之后 CI 双平台红在骨架回归那一步，但公开通道一条病因都没留下——`api.github.com` 上 `/logs` 要仓库权限（403），只有 check-run 的 annotations 能读，而 annotations 是空的。根因是门禁自己的写法：GitHub 的 bash 默认 `set -eo pipefail`，`Rscript … | tee log` 里 Rscript 非 0 会当场掐掉这一步，后面的 `grep` 永远跑不到。**量别人纪律的尺，自己先犯了静默失败**——这正是本 skill 红线里"绿色的 CI 会撒谎"的镜像版本（红的 CI 也会撒谎，它只说不红的原因）。现在两步都不走管道（重定向到文件，退出码直接是 R 的），并补一条"没跑到汇总行 = R 会话中途死掉"的兜底分支，把日志尾部逐行写成 `::error::`。三种情形用假日志在 `set -eo pipefail` 下实测通过：有汇总+FAIL 出 error annotation、中途死掉出兜底 annotation、全 PASS 干净退出。顺带修掉 `setup-r` 的无效输入 `use-public-cloud` → `use-public-rspm`（这条告警本身也是从 annotations 里读到的）。

### Changed
- **安装入口收敛为两条：skills.sh 与 GitHub**（README「快速开始」删去 Claude Code plugin marketplace 通道）。为什么改：三条通道里，marketplace 那条既没有实测过的安装回执，也要在仓库里额外维护一份和 SKILL.md 平行的版本元数据——历史上它已经出过一次"两个通道版本号各说各话"。入口越少，能兑现的承诺越实。**`.claude-plugin/` 已归档移除**（用户 2026-09-26 确认不走该通道）：它不被 README、四道门禁、`gates.yml` 任何一处引用，却仍携带一份和 SKILL.md 平行的版本元数据——留着就是下一次"两个通道版本号各说各话"的伏笔。仓库里不再有任何 marketplace 声明文件。

### Added
- **锚点账分硬软两级 + `--mirror` 预飞（门禁的第三次量尺）**。为什么改：上一轮那条修复**推上去之前**，把清单里的 20 个包逐个对着 TUNA 的 CRAN 索引问了一遍，结果推翻了我自己刚写下的前提——`mlr3extralearners` **不在 CRAN**：25158 个包的索引里没有它、包页返回 404，本机那份的 DESCRIPTION 里 `Repository` 字段直接是 NA、版本号 `1.7.0.9000`（GitHub 构建的形态），官方分发通道是 mlr-org 的 r-universe。照上一轮"锚点装不上直接红"的写法，CI 会在第一步就**第四次**钉红，而病因是门禁自己造的。现在分两级：硬锚点 `mlr3verse` / `mlr3learners`（CRAN 可得，装不上 = 这台机器不配跑门禁）；软锚点 `mlr3extralearners`（缺席只影响它注册的 `classif.lightgbm` / `regr.lightgbm` / `classif.catboost` 三个键，让它对应的断言记 SKIP，而不是把通道问题伪装成"文档有幻觉"）。`--install` 把 `mlorg = https://mlr-org.r-universe.dev` **追加到 `repos` 末位**，CRAN / RSPM 供得上的仍旧优先走原通道，只有它们没有的才落出去。verify 侧同步拆断言（用例 20：CRAN 基线组无条件 + 具名病因，extralearners 组 `requireNamespace()` 守卫、放在本例最后，免得 SKIP 把前面的基线断言一起吞掉）。两条探针支撑写法：该包**装了但没加载**时键就已经在字典里（`library(mlr3verse)` 下加载前后 `keys()` 都是 285 个）→ 守卫用 `requireNamespace()` 足够，不必 `library()`；universe 的 `bin/windows/contrib/4.6/PACKAGES`（38 个包）里有 `mlr3extralearners` → Windows job 不用当场编译。**教训一句话**：清单"算得出来"和"CI 那份仓库快照里装得上"是两件事——前者靠扫源码，后者必须去问仓库；本机装着 ≠ 本机装得上（本机那份当初就是从 GitHub 装的，所以这个洞在本机永远看不见）。新增 `--mirror [--repos 镜像]` 一条命令做这件事，不进 CI（免得镜像索引超时变成新的假红）。本机实测：`need` 20（hard 16 / opt 4）、`verify_examples.R 20/20 PASS`（合计 26s / 墙钟 27s）、`check_answer_api.R 168 个唯一键 0 幻觉`。SKILL.md 的「依赖包提示」同步补了软锚点那条通道的安装式，因为正文承诺过那几个键。顺手把仓库解析统一成一条 `repos_all`（`@CRAN@` 占位先落实成 `cloud.r-project.org` 再追加 universe——非交互的 CI 里带着占位符去装包会卡住），环境指纹那行 annotation 也改成印**实际生效的** repos（`CRAN=… mlorg=…`），否则"这次到底用了哪些通道"仍然只有跑的人自己知道。本机 `--install` 干跑（todo=0，不动库）与 `--mirror` 实跑均 rc=0。
- **通道纯度自检（预飞顺带查出来的第二个洞）**。为什么加：mlr-org 的 universe 那 38 个包（实测索引）里 `bbotk` / `mlr3` / `mlr3misc` / `mlr3tuning` 这些核心包**也在**，而且是 `.9xxx` 开发版——把 universe 追加进 `repos` 的那一刻，就存在"CI 悄悄装了另一套代码，annotation 看起来仍旧全绿"的风险。`repos` 顺序（CRAN/RSPM 在前）是唯一的屏障，但顺序是**意图**不是**证据**，所以 `--install` 装完复核 10 个核心包的版本号，命中 `^\d+\.\d+\.\d+\.9` 就 `::warning::`，并固定留一行可 grep 的 `::notice::cran_release core=10 dev=-`。判故不用 `\.9` 是因为 `mlr3misc 0.9.12` 这类正规 CRAN 版本号里也带 `.9`，那样判等于天天假告警。顺带把另一条事实记账：软锚点自己还拖一个 universe-only 的传递依赖 `mlr3cmprsk`（CRAN 上 404），所以那条通道不是"补一个包"而是"供两个包"。本机干跑：`repos = CRAN=https://cloud.r-project.org mlorg=https://mlr-org.r-universe.dev | soft_anchor mlr3extralearners = 1.7.0.9000 | cran_release core=10 dev=-`（软锚点本就允许是开发版，它不在核心名单里）。
- **依赖清单的推导规则补两个洞**（`scripts/list_example_deps.R`）。CI 第二次真跑（`aa82f85`）被 annotation 点名两条 FAIL：`ppl(branch) 分支调参 -> The following packages could not be loaded: kknn` 与 `字典探针·文档点名对象 -> setdiff(expect_lrn, mlr_learners$keys()) 不为空`，而当时的 `need=17` 里既没 kknn 也没 mlr3extralearners。两个洞性质不同：**(a) 扫描位置太窄**——kknn 出现在 `lrns(c("classif.rpart", "classif.kknn"))`，不在 `lrn(` 紧邻位置，旧正则扫不到；**(b) 鸡生蛋**——`classif.lightgbm` / `classif.catboost` 由 **mlr3extralearners** 注册，而清单本身靠扫字典算，该包没装时它的键压根不在字典里，扫字典的脚本永远发现不了自己缺了它。现在：字典**提供方包**改成显式锚点账（其中"三个锚点一律装不上就红"这条被下一项修正为硬软两级），**后备模型包**仍按示例是否真实例化决定（`expect_lrn` 里点名但从不训练的 lightgbm / catboost 后端不必装——实测字典对后端缺失只发 warning，键照样在）。另加一条自检：扫到候选键却解析出 0 个后备包 = 枚举静默失败，直接红（这条钉子当场抓到我自己写错的 `exists(dn, mode = "list")`——R6 字典是环境对象，那样八个字典全被跳过，清单从 17 悄悄掉到 9）。本机实测 `need` 17 → 20（+kknn +mlr3extralearners +mlr3fselect），`verify_examples.R 20/20 PASS`，`check_answer_api.R 99 键 0 幻觉`。
- **回归脚本记时账**：`verify_examples.R` 每例打印实跑秒数，汇总补一行「合计 / 会话墙钟 / 最慢 5 例 / 快到可疑（<0.05s）」，CI 把汇总与耗时写成公开 `::notice::` annotation——绿灯时也能证明"这 20 例真跑了这么久"，不必下载日志。为什么加：拉 CI 的 step 时间戳对账（`api.github.com` 免授权可读）发现，那次红是"骨架回归 25s、退出码 1"，而我此前一直怀疑"25s 不可能跑完 20 例"——本机计时账一摆，这个判断站不住了：合计 22s / 墙钟 22s，CI 25s 完全够，说明它跑完了整套、红在某个断言上，只是案例名被上一版的 `pipefail` 吞了。**这条是把自己的一次误判钉成证据**：光看时长猜病因会猜错，得有 per-case 账。本机实测 `20/20 PASS`，最慢 5 例是 benchmark 调优后比较 4.4s、图调参+lts 预置空间 3.7s、`ppl("branch")` 3.1s、两个最小骨架 2.0/2.2s；`learner$deadline` 与 `Task·访问器语义` 两例 <0.05s 是纯探针，符合预期。

## [2.3.0] — 2026-09-26 · 把"证据"变成仓库里的可见产物

### Added
- **`examples/EXAMPLE.md` + `examples/replay/`（四份真实对照答案）**。为什么改：上一轮的活体尺量出两个问题——README 只有分数没有产物，新用户 30 秒内看不到"装了它写的代码长什么样"；而仓库里最值钱的对照实验（baseline vs skilled）躺在项目临时目录，别人既看不到也重跑不了。现在两份 baseline、两份 skilled 原文入库，README 首屏一段"30 秒看证据"直接给数字（典型答案 6 项纪律违规 + 8 个幻觉键；按 skill 写的 9/9 PASS + 0 幻觉键），并附两条可粘贴的重跑命令。
- **`scripts/check_answer_api.R`（幻觉键体检）**。为什么改：断言引擎量的是**纪律**，它看不见另一种更致命的失败——代码写得像模像样、断言也全 PASS，但 `po("imputehci")` / `rsmp("cs")` / `tsk("classif", formula=)` / `msr("classif.kappa")` 这些键在 mlr3verse 字典里压根不存在，用户一跑就报错。脚本把回答里 `lrn()/po()/msr()/rsmp()/tnr()/tsk()/ppl()` 的首参逐个用 `$has()` 定性（不用 `$get()`，避免 `po("learner")` 这类"键存在但构造器有必填参数"被误判），不存在时再 `$get()` 一次把字典自己的 "Did you mean" 提示捞出来；参数支持 glob（windows CI 的 pwsh 不展开通配符）。实测：`baseline-*` 16 个唯一键里 8 个幻觉，`skilled-*` 19 个键 0 幻觉；`SKILL.md` + 全部 `references/` + A 组 6 份共 168 个键 0 幻觉（数值随正文变动，以现跑为准）。
- **CI 第三道门禁**：`gates.yml` 在骨架回归之后跑一次全库幻觉键体检（`SKILL.md` + `references/**` + `evals/outputs/eval-*.md` + `examples/replay/skilled-*.md`，允许 0 个幻觉键）。为什么加：skill 教的键名靠上游改名而腐烂是真实风险（本轮已见过 `ppl("greplicate")` 迁移），只靠人记得去探测等于没有防线；现在哪天上游改名，门禁先红，而不是等用户投诉"示例跑不通"。README 加 `168 keys, 0 hallucinated` 徽章。

### Changed
- **`description` 首行改英文**。为什么改：技能在市场/其他 runtime 里被检索和展示时，读到的第一句是 frontmatter `description`；纯中文首行让非中文 Agent 的匹配与摘要都吃亏。现在是英文一句定位（含"test set 隔离 / 预处理进重抽样 / 并行按实测资源定档"三条纪律信号）+ 中文关键词别名，末尾"不要用于"边界原样保留。
- **SKILL.md 存量瘦身：487 → 449 行**（用户 2026-09-26 定的判据"AI 自己也能做对就不写"）。砍掉的四类：`ppl("robustify")` 的 14 节点名单、`pipeline_*` 形参枚举、`branch` 构造器形参名单、已复制进 `advanced-workflows.md` §1 的调优 benchmark 长例。换成什么：三条探测命令（`g$edges` / `g$param_set$ids()` / `g$param_set$values`）+ 一句覆盖默认值的配方。**没有达到用户提的 26KB→约21KB**，落在 26,290 B / 449 行：英文 `description` 涨了约 430 B，而砍掉的清单里有两处替换成"探测块"仍占行数；保留判据是不写会不会做错——分支前缀必须 `update_ids()`、`ParamFct` 可直接赋 `to_tune()` 这两条现场探测不出来，所以留在正文。行数从 487 降到 449 是实测，重量没降是本轮的诚实缺口，下一轮该往"合并 references 重复段"而不是"再删 SKILL.md"走。
- **回归用例 19 → 20**：新增「文档口径·robustify 图访问器 / 参数 id / 覆盖默认值」，把本轮写进正文的每条口径钉成可重跑断言（`$nodes`/`$pipe` 为 NULL、`$edges` 14×4、`$param_set$ids()` 35 条、`$param_set$values` **已经装了 28 条默认值不是空 list**、`encode.method = "treatment"` 能设且能 train、`predict_newdata` 可用而 `predict(..., type=)` 会报 `Unknown parameters: type`）。

### Fixed
- **CI 首次上线即双平台全红：门禁的依赖清单改由示例本身算出（新增 `scripts/list_example_deps.R`）**。为什么改：活体尺对账线上真实产物才发现——`c59e384` 的 `verify-examples` 在 ubuntu + windows 都 FAIL，而本机同日 `verify_examples.R` 20/20 PASS。差异不在示例代码，在那份**手抄**进 `gates.yml` 的依赖清单：用例 18 有 `future::availableCores()`，而 `future` 只是 mlr3tuning 的 Suggests，装 `mlr3verse` 不带它（本机装了，所以本地永远量不到）。现在清单由脚本扫示例算出——字典键的 `$packages` + 正文 `pkg::` + `library()`，剔除 base/recommended（`splines`/`stats` 会被 `$packages` 报出来，装它们反而假红），被 `requireNamespace()` 守卫的归为可选（`ps` / `mlr3tuningspaces` / `ranger` 三处，缺失只 SKIP）；干净机器上先装锚点包 `mlr3verse` 再解析，否则算出残缺清单。派生出的必装 14 个里就包括 `future`。
- **红灯必须自带病因**：`gates.yml` 的回归与幻觉键两步改成 `tee` + 把 `FAIL:` / `[幻觉]` 行写成 `::error::` annotation（`SKIP（` 写 `::warning::`）。为什么改：下载的 CI 日志需要仓库权限，公开读者只看到一个状态灯——上一轮"CI 会撒谎"的教训反过来同样成立：CI 红了你也不知道为什么。已用真实日志验证过两条 grep（通过的日志无匹配、`baseline-eval-1.md` 的日志抓出 3 行幻觉）。

### 已知空白（记下来，下一轮开刀）
- 幻觉键体检只查**键**，不查**参数名与类型**。baseline 里 `po("missind", affects = "numerics")`、`po("scale", which = "numerics")`、`lrn("classif.ranger", respect.ui = TRUE)` 三个参数名全是编的（实测可用：`affect_columns`；`scale` 的参数只有 `center/scale/robust/affect_columns`，`which` 反而是 `missind` 的参数；`respect.unordered.factors`），探针一声不响。把它钉进 `examples/EXAMPLE.md` 的"边界"一节，避免读者以为过了探针就能照抄。
- 双向下放目前只有 2 个 prompt × 2 条件的原文入库（其余 4 个 prompt 的 A/B 只留下断言分数）。
- **`c59e384` 那次 CI 红的根因是"高置信度"而非"看过日志"**：下载运行日志要仓库权限（`/logs` 返回 403 `Must have admin rights`），公开 API 只给到"步骤 5 失败、步骤 4 安装成功"。缺 `future` 这一点由示例本身算出并验证了失败机制（`pkg::` 打在未装包上 = `there is no package called 'x'`），但**不能排除同一例里还叠着别的失败**。下一次 push 的流水线结果才是最终对账。

## [2.2.1] — 2026-09-26 · 过尺第二轮：把门禁接到线上 + 正文缺陷逐条现场复核

### Added
- **`.github/workflows/gates.yml`（CI 两道门禁）**。为什么改：这一轮"活体尺"量出的最大事故不是文档写错，而是**线上根本没在活**——本地已经推进到 10 个提交，`origin/main` 仍停在 12 天前的 v2.1.0，而 v2.1 的 SKILL.md 里那整段 `learner$encapsulate = c(...)` 是运行即报错的写法；换句话说本轮所有价值对真实用户是 0，且**没有任何一盏灯会报警**，因为没有 CI。现在：ubuntu + windows 双平台**全量**跑骨架回归（不砍案例、不砍折数、不砍预算），依赖树安装区分硬依赖（`e1071` / `ranger` / `xgboost` / `bestNormalize`，装不上直接红）与可选依赖（`ps` / `mlr3tuningspaces`，缺失由脚本记 SKIP 并在汇总行点名），失败时打印 `sessionInfo()`；另一个 job 跑 `node scripts/run_evals.mjs --selftest`。README 首屏加状态徽章。
- **回归用例 19：「文档口径·spatialsign 归属 / 依赖包 / validate='test' 静默」**。为什么改：这一轮修正的三条正文说法都必须有可重跑的钉子——`po("spatialsign")` 属 mlr3pipelines 且默认作用于全部列（含负值列，行 L2 范数 = 1）、`classif.xgboost` 要的是 `xgboost` 本体而非 `mlr3xgboost`、`set_validate(..., validate = "test")` **不报错**（所以它是静默泄露，只能靠纪律拦，拦不住靠异常）。

### Changed
- **README 明确「CI ≠ 免跑凭证」**。为什么改：CI 一上线最容易被误读成"绿了就不用本地跑"。写清 CI 只证明"这两个平台、这个时点的 CRAN 快照"跑得通，改完示例仍须本机实跑并把通过率写进 CHANGELOG——两个环境的实测记录不能互相顶替。

### Fixed
- **`advanced-workflows.md` 两处 `at$predict(task, row_ids = split$test)` 缺红线 1 护栏**（§3 不平衡调优、§4 联合调优）。为什么改：`evaluation.md` §8 的同款代码前面写着"先停下询问用户，获得许可后"，而这两处只有一行"最终模型在原始测试集上预测"，直接照抄就等于教人开发期碰测试集。现各补一句行内护栏注释，与 SKILL.md 红线 1 的"获授权后的最终评估"口径对齐。
- **`validate = "test"` 的措辞从"仅限资源极度受限时的探索性分析"改为"不用"**。为什么改：原文承认泄露却留了个许可口子，等于给红线 1 开了扇侧门；实测更说明它危险——5 折 CV 下把 `classif.auc` 从 0.7504 抬到 0.7924，`$errors` 表 0 行、`$aggregate()` 返回正常有限值，全程没有任何警告。给出替代口径（调小验证比例或走嵌套重抽样）而不是"少用"。
- **SKILL.md 依赖包提示漏 `classif.xgboost`**。为什么改：`advanced-workflows.md` §3 与 `tuning.md` 的示例都用了它，而提示里只列了 glmnet / ranger / kknn / svm，缺 `xgboost` 时报错信息容易被误当成"要装 mlr3xgboost"。现场探测记录事实：`lrn("classif.xgboost")$packages` = `mlr3, mlr3learners, xgboost`——学习器由 mlr3verse 附带的 mlr3learners 提供，后备包是 `xgboost` 本身；顺带把 `tnr("mbo")`→`mlr3mbo`（mlr3verse 已附带）写进同一行，并给出通用探测式 `$packages`。
- **"数据花费"这一误译全部改为"数据划分 / 测试集动用"**（README 首屏一句、`data-spending.md` 标题、`evals/outputs/eval-1.md` 注释）。为什么改：英文 data spending 指的是"测试集被动用了几次"，直译成"数据花费"在中文里读不出这层意思，而它恰好出现在最该读得懂的两处（首屏一句话定位、参考文件标题）。

### 证伪（现场探测后不改）
- 上一份过尺报告把 `references/feature-engineering/numeric.md` 的 `po("spatialsign")` 标成"归属写错（挂在 mlr3verse 名下）"。实测**证伪**：`PipeOpSpatialSign` 就在 `mlr3pipelines` 命名空间里，只 `library(mlr3pipelines)` 即可从字典取到（`mlr3spatial` 只负责空间任务/后端，不提供它），默认 `affect_columns = selector_all()`，混合符号列同样被行规范化、变换后行 L2 范数 = 1。原文正确，不改；把这条事实钉进用例 19，防下次"看起来像扩展包"的直觉再翻。

### 验证
- `Rscript scripts/verify_examples.R` → **19/19 PASS**（exit 0，无 SKIP），2026-09-26 于 R 4.6.1 / mlr3 1.8.0 / mlr3pipelines 0.12.0 / mlr3tuning 1.7.0 / mlr3fselect 1.7.0 / mlr3mbo 1.2.1 / mlr3tuningspaces 0.7.0 / paradox 1.0.1
- `node scripts/run_evals.mjs --selftest` → 引擎自检 PASS（黄金 0 FAIL、违规 5/5、未闭合 fence 5/5）
- `node scripts/run_evals.mjs` → A 组 6 个回答 26 PASS / 0 FAIL / 0 WARN；B 组阴性对照 12 FAIL 全部抓获
- 线上对账：`main` 已推至含 CI 的提交，`v2.2.0` 标签已发布；`api.github.com` 取回的 v2.2.0 `SKILL.md`（487 行）确认含 `ps_system_memory` 新口径，旧报错写法只出现在"不要这样写"列

## [2.2] — 2026-09-26 · 以 TMwR→mlr3 全量复现为证据源回灌 + 现场探测取代版本对照表

### Changed
- **按「AI 自己也能做对就不写」瘦身本轮新增**（用户 2026-09-26 新纪律）。为什么改：SKILL.md 是常驻 Agent 上下文的载荷，每多一行都在稀释真正拦得住错的约束；把可当场探测的清单当知识存进去，跟上一轮抄 NEWS 版本账目是同一个病。具体砍掉：`rr$iters` 对照行、`$score()` / `$encapsulate()` 形参枚举、`rr$errors` / `learner$log` 列名枚举、`datefeatures` 的 20 个开关名单（改为给探测命令 `mlr_pipeops$get("datefeatures")$param_set$ids()`）、`mlr3verse` 的 11 个 selector 名单（改为 `grep("^selector", getNamespaceExports("mlr3verse"))`，本轮实测 n=11）、bootstrap 的 train/OOB 行数流水账、红线 5 里"粒度"与"内部线程"两条并列压成一条。保留判据：不写会不会做错（会）→ 留；能不能现探（能）→ 只留探测方法。SKILL.md 488 → 479 行。
- **版本锚定改为「现场探测纪律 + 一行实测记录」**。为什么改：上一轮把上游包 NEWS 的增删条目连同版本号抄进了 SKILL.md，形成一张需要持续维护、且会随环境腐烂的版本对照表——用户明确指出这类版本号信息不必进技能。现在规则只有一条：照抄任何对象名/参数名前先当场探测（`mlr_pipeops$keys()`、`$param_set$ids()`、`getNamespaceExports()`、`names(formals(...))`）。全文只保留一行实测记录（日期 + 环境 + 通过率），它回答"这些示例最近何时、在什么环境跑通"，跑通回归后刷新。
- **红线 5 从"并行必须授权"改为"并行自动启用 + 必须先量可用资源"**（用户 2026-09-26 改口）。为什么改：项目里那套"全程单线程、并行要先请示"的约束来自他当时在同一台机器上同时忙很多事，是**临时会话条件**而非长期政策；而"授权"这个动作本身拦不住真实风险——风险是**凭空假设机器空闲**：本机 `future::availableCores()` 恒报 20，同期 `ps::ps_system_memory()` 报内存已用 73%，只盯核心数就会开满 worker 把机器压死。现在正文给探测口径（`availableCores()` 定额度、`ps_system_memory()` 看负载、`percent` 高就下调、跑完 `plan("sequential")` 复原），并写下两个不能用处的实测证据：`future` 没有 `availableMemory()`（只导出 `availableCores`/`availableWorkers`），`memory.limit()` 已不再支持（实测告警且只返回 `Inf`）。断言同步改名 `parallel_authorized` → `parallel_resource_checked`：判据从"出现 `future::plan` 但全文无授权询问"改成"出现 `future::plan` 但全文未探测资源"；A 组黄金样例（`evals/outputs/eval-1.md` 与 selftest 黄金串）改为真写一段"探测 → `set_threads(n = 1L)` → `plan()`"的示范，让这条断言在 PASS 方向上也被实际跑过一次，而不是代码里没出现 `plan()` 就白拿 PASS。
- **`set_threads()` / 折粒度纪律保留在红线 5**。为什么保留：并行粒度是重抽样迭代（折），外层一开并行，learner 内部线程必须压成 1，否则 N 个 worker 各开满核互相争抢——这条与授权政策无关，是并行的正确用法。同时保留一个静默反向陷阱：`set_threads(learner, nthreads = 1)` 的错名被 `...` 吞掉，`n` 落到默认值 `availableCores()`，线程反而被设成满核（实测 20）。
- **`resampling.md` 新增 §10（bootstrap / 报错取消 / 分层口径 / 逐折表）**，§1 选择矩阵加"想要 bootstrap"一行。为什么改：这几条都是复现中真实付出过代价的事实，且今天在现网全部可复现——bootstrap 分析集携带重复行号，绝大多数 PipeOp 在 `$train()` 里断言失败（同一 task 换普通 learner 无恙）；`resample()` 一折出错即取消全部迭代、不返回部分结果；分层不是 `rsmp()` 的参数而是 `stratum` 列角色（实测各折正类占比 sd 0.1095 → 0.0075）；`$score()`（逐折）与 `$aggregate()`（标量均值）是两个口径，`$score()` 形参里没有 `aggregate` 开关。

### Fixed
- **「错误处理与日志」整段写法在现网运行即报错**。为什么改：原文 `learner$encapsulate = c(train = , predict = )` 撞 `cannot change value of locked binding for 'encapsulate'`（`encapsulate` 是方法名），`learner$fallback = ...`、`learner$encapsulation = ...`、`lrn(..., fallback = )` 一律报 `Field/Binding is read-only`。改为 `learner$encapsulate("evaluate", default_fallback(learner))`，并记下 `fallback` 形参无默认值（不传即在调用当下断言失败）、`when` 只接受函数或 `NULL`。此前 14 例回归抓不到它，因为回归里没有任何用例碰过封装 API——现已钉成断言。
- **`po("splines", df = 5)` 直接进图**：默认作用全部列，遇 factor 崩在内部 `quantile()`；改为必须带 `affect_columns`，并写下 `type` 只接受 `polynomial/natural`、`knots` 必须是 list。
- **`classif.svm` 调优示例缺 `type`/`kernel`**：`cost`/`gamma` 是条件参数，不显式设就在 `auto_tuner$train()` 第一步断言失败；三处示例（SKILL.md、tuning.md §1.1/§4、feature-engineering.md §6）全部补齐。
- **`lts()` 语义写错**：原文当作返回搜索空间用，实际返回 `TuningSpace` R6（`$learner` 是 id 字符串），要拿 learner 得 `$get_learner()`；且预置空间仍不替你满足 SVM 的条件参数前置。
- **`mlr_pipeops$keys()` 被写成裸 `po()`/`ppl()`**：裸调用报 `cannot coerce type 'environment' to vector`，改为字典探测的正确写法。

### Added
- **Selector 一节重写**：selector 是 `function(Task) -> character`；`mlr3verse` 只再导出 11 个 `selector_*`，6 个符号类需 `mlr3pipelines::` 前缀，`neg()` 不存在；`selector_type("numeric")` 不含 `integer`；`$state$affected_cols` 不等于真正被变换的列。
- **PipeOp 类型前置表**（splines/boxcox/subsample/select 各自的崩溃条件与报错原文）、`ranger`/`xgboost` 拒绝因子特征的实测报错、日期时间列处理（`po("datefeatures")` 的参数与 `<原列名>.<特征名>` 命名、Date/POSIXct 已可直接插补、`po("materialize")` 无参数、`task$…$materialize_view()`）、`mlr3tuningspaces` 预置空间用法、早停/内部验证分数（`set_validate()` + `msr("best_valid_score"/"internal_valid_score", select = , minimize = )`）、`learner$deadline`。
- **回归用例 14 → 18 例**，并加 SKIP 语义（可选依赖缺失记为 SKIP 而非伪装 PASS）。为什么改：本轮所有新增/修正事实都必须有可重跑的钉子的——每个新断言都对应上面一条正文说法。

### Removed
- 淘汰/不存在的写法从正文中清掉：独立函数 `greplicate()`（改 `ppl("greplicate", graph = , n = )`）、`tsk("pima")`、`fs("forward")`/`fs("backward")`/`fs("bonu")`、`task$correlation()`、`task$cols()`/`$nrow()`/`$row_ids()` 函数式访问、learner 构造参数 `validate =`，以及「新版已移除/新版需用」这类依赖版本对照表的措辞（改为绝对陈述）。

### 未采纳（证据不足）
- 复现笔记里「重复 CV 的标准误收缩比实测 0.57、高于理论下界 1/√5」一条：本轮在两种 SE 定义（naive 全折 `sd/√25`、按 repeat 分块 `sd(均值)/√5`）下都复现不出该方向（实测 0.0240 与 0.0185，比值 1.299 且都低于 0.447），加之 `$score()` 不提供 repeat 列、分块口径只能自己假定迭代号连续。**宁可不写**，留作下轮带 mlr3 官方 SE 估计器再核。

### 验证
- `Rscript scripts/verify_examples.R` → 18/18 PASS（exit 0，无 SKIP），2026-09-26 于 R 4.6.1 / mlr3 1.8.0 / mlr3pipelines 0.12.0 / mlr3tuning 1.7.0 / mlr3fselect 1.7.0 / paradox 1.0.1
- `node scripts/run_evals.mjs --selftest` → 引擎自检 PASS（黄金 0 FAIL、违规 5/5、未闭合 fence 5/5）
- `node scripts/run_evals.mjs` → 26 PASS / 0 FAIL / 0 WARN（6 个回答）
- `node scripts/run_evals.mjs evals/outputs/negative/*.md` → 12 FAIL 全部抓获，含改名后的 `parallel_resource_checked`（违规样本 `workers = 16` 且全文无资源探测）
- 资源探测的两条新说法（`availableMemory` 不存在 / `memory.limit()` 已弃用返回 `Inf` / `ps_system_memory()` 字段）钉进用例 18，本轮实测通过

### Meta
- `.claude-plugin/plugin.json` 2.1.0 与 `marketplace.json` 2.1.1 此前各说各话，统一为 2.2.0。为什么改：两个通道版本号不一致，安装方无法判断自己拿到的是哪一版。

## [2.1.1] — 2026-09-14 · 协议切换为 Apache-2.0

### Changed
- **LICENSE：MIT → Apache-2.0**。为什么改：与同门技能（auto-geogebra 等）统一许可证；Apache-2.0 含明确的专利授权条款，对下游采用者更友好。变更范围：LICENSE 全文替换、README 徽章与 License 节、SKILL.md 补充 `license` 字段、marketplace 版本 2.1.1。

## [2.1] — 2026-09-13 · evals 真实回放 + 时序事实修正

### Fixed
- **时序重抽样事实修正（本轮最重要）**：为什么改——用户提供的上游 changelog 触发 API 复查，实测发现 `rsmp("rolling_origin")` 在 mlr3 1.7.1 内置字典**不存在**（只有 bootstrap/custom/custom_cv/cv/holdout/insample/loo/repeated_cv/subsampling），且 `order` 角色实测**不会**让随机 CV/holdout 按时间切分（holdout 测试集散布中段）。SKILL.md、resampling.md、data-spending.md 原来教的 rolling_origin 写法运行即报错。改为教：按时间位置显式切分 + `rsmp("custom")` 手写滚动折（实测每折训练窗严格早于验证窗）；`group` 角色自动分组切分实测成立，保留。
- **verify_examples.R 增至 6 案例**：为什么改——rolling_origin 之错能静默存活至今，正是因为 verify 没覆盖时序；新增「时序·custom 滚动折」案例（含每折 train<test 断言）防同类回归。重跑 6/6 PASS。
- **评分器未闭合 fence 漏检**：为什么改——B 组阴性对照暴露代码块缺闭合 ``` 时整块不被审计（seed 42 / split$test 全漏）。已修并固化进 selftest（未闭合样例期望 5/5 命中）。
- **parallel_authorized 断言补挂**：为什么改——红线 5（并行需授权）此前没有挂到任何 eval，属于断言覆盖缺口；已挂 eval-1/eval-5。

### Added
- **版本演进提示（上游 changelog 摘要）**入 SKILL.md 版本锚定节：mlr3 1.8.0 BREAKING（pima→diabetes）+ msr("best_valid_score")、mlr3tuning ≥1.6.1 AutoTuner 深克隆修复、mlr3fselect ≥1.7.0 rfecv 方向 bug 修复（低版本 rfecv+最小化指标结果无效）、mlr3pipelines 0.11 实测可用项（插补支持 Date/POSIXct、po("splines")、$predict_newdata_fast）。
- **evals 双向回放闭环**：A 组（按 skill 纪律作答×6）26 断言全 PASS；B 组阴性对照（模拟无 skill 典型错误×6）12 FAIL 全部抓获。回答样例入库 `evals/outputs/` 与 `evals/outputs/negative/`，任何人可重放。

### 验证
- `Rscript scripts/verify_examples.R` → 6/6 PASS（2026-09-13，含时序案例）
- `node scripts/run_evals.mjs --selftest` → 引擎自检 PASS（黄金/违规/未闭合三样例）
- A 组回放 26 PASS / 0 FAIL；B 组阴性对照 12 FAIL 全抓获

### Pub（公开发布改造，发布至 github.com/zhjx19/ml-mlr3）
- 为什么改：私用转公开，按出生证清单补必备件。新增 LICENSE（MIT）、`.claude-plugin/` marketplace 双通道（结构对齐 tidymodels/skills）、README 致谢节与 License 节、安装三通道（skills.sh / plugin marketplace / 手动链接，移除私人路径）；SKILL.md 负触发中本机技能名引用改为通用表述；「与 Autos 版关系」内部历史节归档至本 CHANGELOG 1.x 条目。
- 发布动作：`master` → `main` 改名后首推，tag `v2.1.0`（对应本节 + [2.0] 内容）。

## [2.0] — 2026-09-13 · 鲁班工坊第二轮打磨

### Added
- **SKILL.md「版本锚定」节**：为什么改——mlr3 生态迭代快（本轮实测 mlr3 1.7.1 / R 4.6.1，`verify_examples.R` 5/5 PASS），无版本锚定时 Agent 遇 API 报错无从判断是代码错还是版本差。
- **`evals.json` 2.0 + `scripts/run_evals.mjs`**：为什么改——旧 `test-prompts.json` 只有 3 个 dry-run 提示语、无机器可查标准，评测全凭手感。对齐 tidymodels 官方 skills 的 evals 形态（prompt + expected_output + assertions），扩到 6 题覆盖标准流程/红线拦截/时间序列/不平衡/回归/嵌套重抽样陷阱；评分器零依赖 Node 可跑，自带 `--selftest` 引擎自检（黄金样例 0 FAIL、违规样例 5 断言全命中）。原 `test-prompts.json` 删除（内容被 evals.json 完全覆盖，git 历史可查）。
- **SKILL.md「评估必附可视化」小节**：为什么改——对标 tidymodels 官方 skill 的评估要求（分类 ROC/校准、回归 obs-vs-pred/残差），此前只藏在 `references/evaluation.md` 里，主线不提 Agent 就常漏交付。

### Fixed
- **precrec 依赖活体暴露**：为什么改——`autoplot(type="roc")` 在本机实跑报错 `packages could not be loaded: precrec`（mlr3viz 画 ROC/PRC 依赖它但 mlr3verse 不自带），已装包复测 PASS 并把 precrec 写进「依赖包提示」与可视化代码块注释。
- **frontmatter 负面触发路由**（上轮遗留改动，本轮固化）：description 增加「不要用于」清单，与 data-wrangling / data-cleaning / tidymodels skill 划清边界，防止误路由。

### 验证
- `Rscript scripts/verify_examples.R` → 5/5 PASS（2026-09-13）
- `node scripts/run_evals.mjs --selftest` → 引擎自检 PASS

## [1.x] — 2026-08 及之前

- 初始转换（Autos aardio 版 → Claude Code skill）
- Phase 0.5 基线 + auto-optimize 第一轮：frontmatter 对齐、dim2/红线1 references 一致性声明、dim5 依赖包提示与缩写来源、verify 脚本铁律化（见 git log 36c1312 及之前）
