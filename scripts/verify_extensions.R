#!/usr/bin/env Rscript
# -*- coding: utf-8 -*-
# verify_extensions.R —— 四个扩展生态的语法回归（自足、可离线、快速）
#
# 覆盖 references/extensions.md 里写到的当前写法：
#   生存 mlr3proba / 因果 DoubleML + grf / 空间 mlr3spatial / 时序 mlr3forecast
#
# 与 verify_examples.R 的分工：那个脚本守 mlr3verse 核心骨架；本脚本只守扩展语法。
# 数据全部现场模拟，不依赖书稿工程里的 data/ 目录；缺包时该用例 SKIP，不算失败。
#
# 用法（skill 目录下）：
#   Rscript scripts/verify_extensions.R
# 退出码：0 = 无 FAIL；1 = 有 FAIL。

suppressPackageStartupMessages({
  library(mlr3verse)
  library(data.table)
})
lgr::get_logger("mlr3")$set_threshold("warn")
lgr::get_logger("bbotk")$set_threshold("warn")

t0_all = proc.time()[["elapsed"]]
results = data.table(case = character(), status = character(), secs = numeric())

run_case = \(name, code) {
  t0 = proc.time()[["elapsed"]]
  status = tryCatch({
    force(code)
    "PASS"
  }, error = \(e) paste0("FAIL: ", conditionMessage(e)))
  secs = proc.time()[["elapsed"]] - t0
  results <<- rbind(results, data.table(case = name, status = status, secs = secs))
  cat(sprintf("[%s] %s（%.1f s）\n", if (grepl("^FAIL", status)) "FAIL" else "PASS", name, secs))
  if (grepl("^FAIL", status)) cat("       ", sub("^FAIL: ", "", status), "\n")
}

skip_case = \(name, why) {
  results <<- rbind(results, data.table(case = name, status = "SKIP", secs = 0))
  cat(sprintf("[SKIP] %s — %s\n", name, why))
}

need = \(pkg, name) {
  ok = requireNamespace(pkg, quietly = TRUE)
  if (!ok) skip_case(name, sprintf("未安装 %s", pkg))
  ok
}

## ---- 1. 生存：任务、Cox、指标 -------------------------------------------------
if (need("mlr3proba", "生存·Cox 与指标")) {
  run_case("生存·Cox 与指标", {
    suppressPackageStartupMessages(library(mlr3proba))
    lung = as.data.frame(survival::lung)
    lung = lung[complete.cases(lung), ]
    lung$status = lung$status - 1
    task = as_task_surv(lung, time = "time", event = "status")

    cox = lrn("surv.coxph")
    set.seed(3847)
    split = partition(task, ratio = 0.8)
    cox$train(task, row_ids = split$train)
    pred = cox$predict(task, row_ids = split$test)
    sc = pred$score(msrs(c("surv.cindex", "surv.graf")))
    stopifnot(is.finite(sc[["surv.cindex"]]), length(sc) == 2L)
  })
}

## ---- 2. 生存：RSF 学习器注册、importance、set_threads --------------------------
if (need("mlr3extralearners", "生存·RSF 与线程")) {
  run_case("生存·RSF 与线程", {
    suppressPackageStartupMessages({
      library(mlr3proba)
      library(mlr3extralearners)
    })
    stopifnot("surv.rfsrc" %in% mlr_learners$keys())
    lung = as.data.frame(survival::lung)
    lung = lung[complete.cases(lung), ]
    lung$status = lung$status - 1
    task = as_task_surv(lung, time = "time", event = "status")

    lr = set_threads(
      lrn("surv.rfsrc", ntree = 100, importance = "TRUE"), n = 2)
    stopifnot(lr$param_set$values$cores == 2)
    lr$train(task)
    stopifnot(length(lr$importance()) > 0L)
  })
}

## ---- 3. 因果：DoubleML 的 PLR 与结果字段 -------------------------------------
if (need("DoubleML", "因果·DoubleML PLR")) {
  run_case("因果·DoubleML PLR", {
    suppressPackageStartupMessages(library(DoubleML))
    set.seed(3847)
    n = 600
    x = matrix(rnorm(n * 4), ncol = 4)
    d = rbinom(n, 1, plogis(x[, 1]))
    y = 2 * d + x[, 1] + rnorm(n)
    dat = data.frame(y = y, d = d)
    for (j in 1:4) dat[[paste0("x", j)]] = x[, j]
    dml_data = DoubleMLData$new(
      dat, y_col = "y", d_cols = "d",
      x_cols = paste0("x", 1:4))

    dml = DoubleMLPLR$new(
      dml_data,
      lrn("regr.ranger", num.trees = 100),
      lrn("classif.ranger", num.trees = 100),
      n_folds = 2)
    dml$fit()
    stopifnot(length(dml$coef) == 1L, is.finite(dml$coef))
    ci = dml$confint()
    stopifnot(ncol(ci) == 2L)
  })
}

## ---- 4. 因果：grf 的 CATE、校准与 RATE ---------------------------------------
if (need("grf", "因果·因果森林")) {
  run_case("因果·因果森林", {
    suppressPackageStartupMessages(library(grf))
    set.seed(3847)
    n = 600
    X = matrix(rnorm(n * 4), ncol = 4)
    W = rbinom(n, 1, plogis(X[, 1]))
    Y = 2 * W + X[, 1] + rnorm(n)

    fit = causal_forest(X, Y, W, num.trees = 200,
      tune.parameters = "all", seed = 3847, num.threads = 2)
    stopifnot(length(variable_importance(fit)) == ncol(X))

    ate = average_treatment_effect(fit)
    stopifnot(is.finite(ate[["estimate"]]))

    pred = predict(fit, newdata = X[1:5, ], estimate.variance = TRUE)
    stopifnot(nrow(pred) == 5L, all(pred$variance.estimates > 0))

    pred_all = predict(fit, newdata = X, estimate.variance = TRUE)
    rate = rank_average_treatment_effect(fit, pred_all$predictions,
      target = "QINI")
    stopifnot(is.finite(rate$estimate))
  })
}

## ---- 5. 空间：栅格绑定、空间任务、空间重抽样键 ---------------------------------
if (need("mlr3spatial", "空间·任务与重抽样")) {
  run_case("空间·任务与重抽样", {
    suppressPackageStartupMessages({
      library(mlr3spatial)
      library(mlr3spatiotempcv)
      library(sf)
      library(terra)
    })
    set.seed(3847)
    pts = st_as_sf(
      data.frame(x = runif(60, 0, 100), y = runif(60, 0, 100),
                 temp = rnorm(60)),
      coords = c("x", "y"), crs = 32630)

    r = rast(nrows = 20, ncols = 20,
      xmin = 0, xmax = 100, ymin = 0, ymax = 100,
      crs = "EPSG:32630")
    values(r) = rnorm(400)
    names(r) = "cov1"

    d = extract(r, pts, bind = TRUE) |> st_as_sf()
    d$X = NULL
    d$Y = NULL

    task = as_task_regr_st(
      d, target = "temp", coords_as_features = TRUE,
      crs = st_crs(d))
    stopifnot(inherits(task, "TaskRegrST"))
    stopifnot("spcv_block" %in% mlr_resamplings$keys())
  })
}

## ---- 6. 时序：任务、滚动 CV、滞后学习器、外推 ---------------------------------
if (need("mlr3forecast", "时序·任务与滚动 CV")) {
  run_case("时序·任务与滚动 CV", {
    suppressPackageStartupMessages(library(mlr3forecast))
    set.seed(3847)
    df = data.frame(
      month = seq(as.Date("2010-01-01"), by = "month", length.out = 72),
      export = as.numeric(arima.sim(list(ar = 0.3), 72)) + 100)

    task = as_task_fcst(df, target = "export", order = "month",
      freq = "1 month")
    stopifnot(!("month" %in% task$feature_names))

    cv = rsmp("fcst.cv", horizon = 3, folds = 3)
    rr = mlr3::resample(task, lrn("fcst.auto_arima"), cv)
    stopifnot(is.finite(rr$aggregate(msr("regr.rmse"))))

    task$set_col_roles("month", add = "feature")
    graph = po("datefeatures", param_vals = list(
      month = TRUE, week_of_year = FALSE, day_of_year = FALSE,
      day_of_month = FALSE, day_of_week = FALSE))
    glrn = as_learner(graph %>>% RecursiveForecaster$new(
      lrn("regr.ranger", num.trees = 50), lags = 1:6))
    glrn$train(task)
    nd = generate_newdata(task, 2)
    p = glrn$predict_newdata(nd, task)
    stopifnot(length(p$response) == 2L)
  })
}

## ---- 汇总 ---------------------------------------------------------------------
elapsed = proc.time()[["elapsed"]] - t0_all
n_pass = sum(results$status == "PASS")
n_skip = sum(results$status == "SKIP")
n_fail = sum(grepl("^FAIL", results$status))
cat(sprintf("\n=== 汇总：%d/%d PASS，%d SKIP，用时 %.1f s ===\n",
  n_pass, n_pass + n_fail, n_skip, elapsed))
if (n_fail > 0L) {
  cat("失败用例：\n")
  cat(paste0("  - ", results$case[grepl("^FAIL", results$status)], "\n"))
  quit(status = 1)
}
cat("扩展语法与 references/extensions.md 一致。\n")
