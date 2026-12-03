# 扩展生态：生存、因果、空间、时序

四个扩展包与 `mlr3verse` 共用同一套 Task / Learner / Measure / Resampling 接口，所以核心流程（划分 → 特征工程 → 调参 → 评估）不变；变的是**任务类型、重抽样方式、预测对象**。

本文件只写 2026-12-04 在本机实跑通过的写法（`R 4.6.2`，包版本见 SKILL.md 实测记录），并给出实测耗时与并行定档。四个扩展都可跳过——没装对应包时，主流程照常工作。

```r
library(mlr3verse)          # 核心
library(mlr3proba)          # 生存
library(mlr3extralearners)  # 生存学习器注册（RSF、Cox 之外的大部分键）
library(DoubleML)           # 因果：双重机器学习
library(grf)                # 因果：因果森林
library(mlr3spatial)        # 空间任务与栅格预测
library(mlr3spatiotempcv)   # 空间重抽样
library(mlr3forecast)       # 时间序列任务与重抽样
```

五大红线在扩展里同样成立：测试集隔离、R6 原地修改、预处理进图、嵌套重抽样只做无偏比较、并行先定档。

> **加载冲突**：`terra` 也导出 `resample()`。空间与时序出现在同一个脚本里时，`resample()` 会解析到 `terra::resample`，报“unable to find an inherited method … TaskFcst”。用 `mlr3::resample()` 显式限定；`find("resample")` 可当场确认到底挂的是哪一份。

---

## 1. 生存：`mlr3proba`

### 任务与预测

```r
lung = as_tibble(survival::lung) |> drop_na() |>
  mutate(status = status - 1)          # event 必须是 0/1
task = as_task_surv(lung, time = "time", event = "status")

cox = lrn("surv.coxph")
set.seed(3847)
split = partition(task, ratio = 0.8)
cox$train(task, row_ids = split$train)
pred = cox$predict(task, row_ids = split$test)
pred$score(msr("surv.cindex"))
```

四种预测类型（默认返回学习器支持的全部类型）：

| 类型 | 含义 | 用法 |
|---|---|---|
| `"response"` | 生存时间 | 删失多时不常用 |
| `"distr"` | 生存概率分布 | 画生存曲线 |
| `"lp"` | 线性预测量 | 传统线性模型 |
| `"crank"` | 连续风险排名 | **最常用**，值越大风险越高 |

评估没有唯一"最佳"指标，用三个组合：

```r
msrs(c("surv.graf", "surv.cindex", "surv.dcalib")) |> pred$score()
```

- `surv.graf`：整合生存 Brier 评分，看分布预测准不准
- `surv.cindex`：一致性指数，看风险排序的区分力
- `surv.dcalib`：D 校准

### 随机生存森林：调参与线程

```r
learner = set_threads(
  lrn("surv.rfsrc", importance = "TRUE"), n = 2)

at = auto_tuner(
  tuner = tnr("random_search", batch_size = 10),
  learner = learner,
  resampling = rsmp("cv", folds = 4),
  measure = msr("surv.cindex"),
  search_space = ps(
    ntree = p_int(500, 2000),
    mtry = p_int(5, 25),
    nodesize = p_int(3, 15)),
  term_evals = 20)

future::plan("multisession", workers = 4)
set.seed(3847)
at$train(task, row_ids = split$train)
future::plan("sequential")
```

为什么是 `n = 2`：`set_threads()` 在 `surv.rfsrc` 上映射到参数 `cores`。实测单次拟合（1250 树）1 线程 12.0 s、2 线程 7.6 s、3 线程 5.9 s；但 4 折并行时每折 3 线程（12 线程，本机 14 物理核）曾让 R 静默崩溃，2 线程稳定。20 次评估 × 4 折实测 **235 s**，单次 3.8 s。

### 可视化

```r
autoplot(task, rhs = "sex")   # 分组 Kaplan-Meier 曲线
autoplot(cox)                 # Cox 森林图，需要 survminer
```

---

## 2. 因果：`DoubleML` + `grf`

### DML 的三段结构

```r
data_dml = DoubleMLData$new(
  data, y_col = "net_tfa", d_cols = "p401",
  x_cols = c("age", "inc", "educ", "fsize", "marr",
             "twoearn", "db", "pira", "hown"))

set.seed(3847)
dml = DoubleMLPLR$new(
  data_dml, lrn("regr.ranger"), lrn("classif.ranger"),
  n_folds = 3)
```

调参：搜索空间按 `ml_l` / `ml_m` 分组，`tune_settings` 用的仍是 `mlr3` 对象。

```r
pset = list(
  "ml_l" = ps(max.depth = p_int(2, 10), mtry = p_int(2, 5),
              min.node.size = p_int(2, 10)),
  "ml_m" = ps(max.depth = p_int(2, 10), mtry = p_int(2, 5),
              min.node.size = p_int(2, 10)))

tune_set = list(
  terminator = trm("evals", n_evals = 10),
  algorithm = tnr("random_search"),
  rsmp_tune = rsmp("cv", folds = 5),
  measure = list("ml_l" = msr("regr.rmse"),
                 "ml_m" = msr("classif.ce")))

future::plan("multisession", workers = 4)
dml$tune(param_set = pset, tune_settings = tune_set)
future::plan("sequential")
```

结果路径固定为 `tuning_res$<处理变量>$<学习器>[[1]]$tuning_result[[1]]$tuning_result`：

```r
dml$tuning_res$p401$ml_l[[1]]$tuning_result[[1]]$tuning_result
dml$tuning_res$p401$ml_m[[1]]$tuning_result[[1]]$tuning_result
```

估计与推断：

```r
dml$fit()
dml$coef; dml$se; dml$t_stat; dml$pval   # 与 summary() 同源
dml$confint()
```

实测：10 次评估 × 5 折 × 2 个学习器 **110 s**（4 worker，ranger 默认 1 线程）；`$fit()` 约 14 s。

### 因果森林

`causal_forest()` 只吃数值型 `X`，分类协变量先做虚拟编码。

```r
fit = causal_forest(
  train_X, train_Y, train_W,
  num.trees = 4000, tune.parameters = "all",
  seed = 3847, num.threads = 8)

fit$tunable.params              # 自动调参结果
variable_importance(fit)        # CATE 异质性贡献
test_calibration(fit)           # 平均预测准不准、异质性有没有捕捉到
average_treatment_effect(fit, target.sample = "treated")

pred = predict(fit, newdata = test_X, estimate.variance = TRUE)
rank_average_treatment_effect(fit_eval, pred$predictions,
  target = "QINI")
```

线程实测（2000 树，14 物理核）：4 线程 52.8 s、8 线程 44.2 s、14 线程 45.7 s——**8 线程是拐点**，再加只有调度开销。

---

## 3. 空间：`mlr3spatial` + `mlr3spatiotempcv`

### 栅格值绑定到观测点

```r
temperature = extract(covariates, temperature, bind = TRUE) |>
  st_as_sf()
temperature$X = NULL    # 不能有名为 X / Y 的列，会和几何列坐标冲突
temperature$Y = NULL
```

### 空间任务

```r
task = as_task_regr_st(
  temperature, target = "temp",
  coords_as_features = TRUE,
  crs = st_crs(temperature))
```

`geometry` 列自动识别为坐标；`coords_as_features = TRUE` 把坐标也作为特征，让模型捕捉空间趋势。

### 空间重抽样

```r
rsmp("spcv_block", folds = 5, range = 5000)
```

`spcv_block` 由 `blockCV` 提供。`range` 是区块间最小距离（米），决定了"模拟多远的外推"。其余三种：`spcv_buffer`（缓冲区）、`spcv_knndm`（K 近邻距离）、`spcv_env`（环境分层）。

调参与普通任务写法一致，只是 `resampling` 换成空间重抽样。

### 栅格预测

```r
pred = terra::predict(covariates, at, na.rm = TRUE)
```

`terra` 的 `cores > 1` 会把任务导出到 worker，遇到 `mlr3fselect` 给任务加的 `always_included` 角色会报"Names must be a permutation of set…"；串行即可（22 波段、40 MB 栅格约 12 s）。

实测：5 空间折、10 次评估 **14 s**；单次 ranger 0.2 s。

---

## 4. 时序：`mlr3forecast`

### 任务

```r
task = as_task_fcst(
  df, target = "export", order = "month",
  freq = "1 month")
```

`freq` 是 `seq()` 可解析的步长（`"1 month"`、`"day"`），不是 `"monthly"`。

**时间索引默认不作为特征**。要用滞后之外的日期特征时，显式加回：

```r
task$set_col_roles("month", add = "feature")
```

### 重抽样

```r
rsmp("fcst.holdout", ratio = 0.9)          # 按时间留出
rsmp("fcst.cv", horizon = 12, folds = 5)   # 滚动交叉验证
```

`fcst.cv` 五个参数：`horizon`（每折测试量）、`folds`、`step_size`、`window_size`、`fixed_window`。

### 传统模型

```r
learner = lrn("fcst.auto_arima")
cv = rsmp("fcst.cv", horizon = 12, folds = 5)
rr = resample(task, learner, cv)
rr$aggregate(msr("regr.rmse"))              # 逐折 RMSE 均值
rr$prediction()$score(msr("regr.rmse"))     # 合并预测的整体 RMSE
```

两种口径数不一样，报告里要写明用的是哪一种。

### 机器学习回归（滞后 + 日期特征）

```r
graph = po("datefeatures", param_vals = list(
  month = TRUE, week_of_year = FALSE, day_of_year = FALSE,
  day_of_month = FALSE, day_of_week = FALSE))

flrn = RecursiveForecaster$new(
  lrn("regr.ranger", num.trees = 100, mtry = 8), lags = 1:12)
glrn = as_learner(graph %>>% flrn)

set.seed(3847)
rr = resample(task, glrn, cv)
```

`lags = 1:12` 表示用前 12 期做滞后特征；`RecursiveForecaster` 负责把回归学习器变成逐步外推的预测器。

### 外推未来

```r
learner$train(task)                 # 或 glrn$train(task)
newdat = generate_newdata(task, 3)  # 未来 3 期骨架
learner$predict_newdata(newdat, task)
```

实测：ARIMA 滚动 CV 1.6 s、随机森林 8.5 s；数据量小，**别开 future**，序列化开销比计算还大。

---

## 5. 并行定档：四个扩展的实测档位

| 扩展 | 单次拟合 | 并行单位 | 实测配置 | 结果 |
|---|---|---|---|---|
| 生存 `surv.rfsrc` | 3.8 s（2 线程） | 4 折 | 4 worker × 2 线程 | 20 次评估 235 s |
| 因果 `DoubleML` 调参 | ranger 约 6 s | 5 折 | 4 worker × 1 线程 | 110 s |
| 因果 `causal_forest` | 单森林 | 不适用 | `num.threads = 8` | 4000 树约 70 s |
| 空间 `spcv_block` | 0.2 s | 5 空间折 | 5 worker × 1 线程 | 10 次评估 14 s |
| 时序 `fcst.cv` | < 1 s | 5 折 | 串行 | ARIMA 1.6 s / RF 8.5 s |

共同规律还是那一条：**workers = 折数；workers × 每折线程 ≤ 物理核；单次拟合不到 1 s 就别加线程**。

---

## 6. 自检

- [ ] 生存 `event` 是否为 0/1（不是 1/2）？
- [ ] 生存是否同时报了 Brier、C 指数与校准？
- [ ] 空间是否删掉 `X`、`Y` 列，CRS 是否与栅格一致？
- [ ] 空间重抽样是否用了 `spcv_*` 而不是随机 CV？
- [ ] 时序 `freq` 是否写成 `seq()` 步长？
- [ ] 时序是否先留出、再滚动 CV，且 `horizon` 不超过每折可用的测试量？
- [ ] 因果的 `X` 是否只含混杂协变量、且已数值编码？
- [ ] 同时加载 `terra` 时，`resample()` 是否写成 `mlr3::resample()`？
- [ ] 扩展包未安装时，是否给出降级说明而不是直接报错？
