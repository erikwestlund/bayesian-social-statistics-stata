*! summarize_recovery: average simulate_recovery results over reps
*
* Replaces the results of simulate_recovery in memory with one row per
* prior set, size, parameter, and true value, so runs with different truths
* can be combined: reps, mean (of the posterior means), bias (mean error)
* and bias_mcse (its Monte Carlo standard error), rmse (root mean squared
* error of the posterior mean), posterior_rmse (mean of each fit's rmse),
* coverage (share of 95% intervals that hold the truth), width (mean
* interval width), and rhat_max (the largest split R-hat). Rows are grouped
* by true value, as in R, so parameters with the same truth in several runs
* (such as an intercept of 0) are pooled. summarize_recovery() in the R and
* Python projects' functions/recovery.R and recovery.py does the same.
*
*   summarize_recovery
program define summarize_recovery
    version 14
    syntax
    quietly {
        generate double error_2 = error^2
        generate double width = high - low
        generate double covered_d = covered
        generate double bias_mcse = error
        generate long reps = 1
        collapse ///
            (sum) reps ///
            (mean) mean bias = error error_2 posterior_rmse = rmse ///
            coverage = covered_d width ///
            (sd) bias_mcse ///
            (max) rhat_max = rhat, ///
            by(set n parameter truth)
        replace bias_mcse = bias_mcse / sqrt(reps)
        generate double rmse = sqrt(error_2)
        drop error_2
        order set n parameter truth reps mean bias bias_mcse rmse ///
            posterior_rmse coverage width rhat_max
    }
    label variable reps "Simulated data sets"
    label variable mean "Mean posterior mean"
    label variable bias "Bias: mean error"
    label variable bias_mcse "Monte Carlo SE of the bias"
    label variable rmse "RMSE of the posterior mean"
    label variable posterior_rmse "Mean RMSE of the draws"
    label variable coverage "Coverage of the 95% interval"
    label variable width "Mean width of the 95% interval"
    label variable rhat_max "Largest split R-hat"
    format truth mean bias bias_mcse rmse posterior_rmse width %8.3f
    format coverage %5.2f
    format rhat_max %6.3f
end
