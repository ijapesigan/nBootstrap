## ---- test-nBootstrap-b-ca-ci
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    message(text)
    set.seed(seed = 42)
    x <- matrix(data = stats::rnorm(n = 200), ncol = 2)
    thetahat <- c(m1 = mean(x = x[, 1]), m2 = mean(x = x[, 2]))
    thetahatstar <- t(
      x = replicate(
        n = 500,
        expr = colMeans(x = x[sample.int(n = 100, replace = TRUE), ])
      )
    )
    jackknife <- t(
      x = vapply(
        X = seq_len(length.out = 100),
        FUN = function(i) {
          colMeans(x = x[-i, ])
        },
        FUN.VALUE = numeric(length = 2)
      )
    )
    testthat::test_that(
      desc = paste(text, "equals the internal worker"),
      code = {
        out <- BCaCI(
          thetahatstar = thetahatstar,
          thetahat = thetahat,
          jackknife = jackknife,
          alpha = c(0.05, 0.01)
        )
        testthat::expect_equal(
          object = out,
          expected = nBootstrap:::.CIMat(
            thetahatstar = thetahatstar,
            thetahat = thetahat,
            alpha = c(0.05, 0.01),
            type = "bca",
            jackknife = jackknife
          )
        )
        testthat::expect_equal(
          object = rownames(x = out),
          expected = c("m1", "m2")
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "drops missing draws"),
      code = {
        draws <- thetahatstar
        draws[1:5, 1] <- NA
        out <- BCaCI(
          thetahatstar = draws,
          thetahat = thetahat,
          jackknife = jackknife,
          alpha = 0.05
        )
        testthat::expect_equal(
          object = unname(obj = out[, "R"]),
          expected = c(495, 500)
        )
        testthat::expect_true(
          object = all(is.finite(x = out))
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "stops on invalid input"),
      code = {
        testthat::expect_error(
          object = BCaCI(
            thetahatstar = thetahatstar,
            thetahat = 1,
            jackknife = jackknife,
            alpha = 0.05
          )
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "undefined limits are NA for that parameter only"),
      code = {
        Run <- function(thetahat, jackknife) {
          BCaCI(
            thetahatstar = thetahatstar,
            thetahat = thetahat,
            jackknife = jackknife,
            alpha = c(0.05, 0.01)
          )
        }
        good <- Run(thetahat = thetahat, jackknife = jackknife)
        Check <- function(out) {
          testthat::expect_true(object = all(is.na(x = out["m1", -(1:3)])))
          testthat::expect_false(object = anyNA(x = out["m1", 1:3]))
          testthat::expect_identical(
            object = out["m2", ],
            expected = good["m2", ]
          )
        }
        # every draw above, then below, the estimate
        for (value in c(min(thetahatstar[, 1]), max(thetahatstar[, 1]) + 1)) {
          outside <- thetahat
          outside["m1"] <- value
          Check(out = Run(thetahat = outside, jackknife = jackknife))
        }
        constant <- jackknife
        constant[, 1] <- 1
        Check(out = Run(thetahat = thetahat, jackknife = constant))
        failed <- jackknife
        failed[1, 1] <- NA
        Check(out = Run(thetahat = thetahat, jackknife = failed))
      }
    )
  },
  text = "test-nBootstrap-b-ca-ci"
)
