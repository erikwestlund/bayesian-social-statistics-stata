*! plot_recovery: one parameter of recovery results by sample size
*
* Draws one parameter of simulate_recovery results in memory against
* sample size on a log scale, a color and marker per prior set:
*   show(estimate)  posterior mean and 95% interval of rep 1, with a dashed
*                   line at the truth
*   show(bias)      mean error over reps, with bars of 2 Monte Carlo SEs
*   show(rmse)      root mean squared error of the posterior mean over reps
* Points of different sets at the same size are spread a little apart.
* by() draws one panel per value of a variable, such as truth; for bias
* and rmse it must be truth, as the averages are by true value. The data in
* memory are left as they were. plot_recovery() in the R and Python
* projects' functions/recovery.R and recovery.py draws the same figure; R
* shades the 2-MCSE band, which Stata 14 cannot draw see-through, so the
* bias figure uses bars.
*
*   plot_recovery beta, show(bias) by(truth)
program define plot_recovery
    version 14
    syntax name(name=parameter) ///
        [, SHOW(string) ///
        BY(varname) ///
        YTItle(string) ///
        XSIZe(real 10) ///
        YSIZe(real 3.5)]
    if "`show'" == "" local show estimate
    if !inlist("`show'", "estimate", "bias", "rmse") {
        display as error "plot_recovery: show() must be estimate, bias, or rmse"
        exit 198
    }
    preserve
    quietly keep if parameter == "`parameter'"
    if "`show'" == "estimate" {
        quietly keep if rep == 1
        if `"`ytitle'"' == "" local ytitle "Posterior mean and 95% interval"
    }
    else {
        quietly summarize_recovery
        if `"`ytitle'"' == "" {
            local ytitle = cond("`show'" == "bias", "Bias", "RMSE")
        }
    }

    * Panels: "name: value"
    local by_option
    if "`by'" != "" {
        tempvar panel
        capture confirm string variable `by'
        if _rc {
            quietly generate str40 `panel' = "`by': " + ///
                strofreal(`by', "%9.0g")
            quietly replace `panel' = subinstr(`panel', ": .", ": 0.", 1)
        }
        else quietly generate str40 `panel' = "`by': " + `by'
    }

    * Colors (Okabe-Ito) and markers, one per set
    local colors `""0 114 178" "213 94 0" "0 158 115" "204 121 167""'
    local colors `"`colors' "230 159 0" "86 180 233" "0 0 0""'
    local symbols O D T S Oh Dh Th
    quietly levelsof set
    local sets `r(levels)'
    local n_sets : word count `sets'
    quietly levelsof n
    local sizes `r(levels)'
    tempvar x
    quietly generate double `x' = .
    local plots
    local order
    local i 0
    foreach s of local sets {
        local ++i
        local color : word `i' of `colors'
        local symbol : word `i' of `symbols'
        * Spread the sets over 0.25 log10 units, as R's dodge does
        local shift = 0.25 * ((`i' - 0.5) / `n_sets' - 0.5)
        quietly replace `x' = n * 10^`shift' if set == `s'
        local label : label (set) `s'
        if "`show'" == "estimate" {
            local plots `plots' ///
                (rspike low high `x' if set == `s', ///
                    lcolor("`color'")) ///
                (scatter mean `x' if set == `s', ///
                    mcolor("`color'") ///
                    msymbol(`symbol') ///
                    msize(small))
            local order `order' `=2 * `i'' `"`label'"'
        }
        else if "`show'" == "bias" {
            tempvar low`s' high`s'
            quietly generate double `low`s'' = bias - 2 * bias_mcse
            quietly generate double `high`s'' = bias + 2 * bias_mcse
            local plots `plots' ///
                (rspike `low`s'' `high`s'' `x' if set == `s', ///
                    lcolor("`color'")) ///
                (connected bias `x' if set == `s', ///
                    sort ///
                    lcolor("`color'") ///
                    mcolor("`color'") ///
                    msymbol(`symbol') ///
                    msize(small))
            local order `order' `=2 * `i'' `"`label'"'
        }
        else {
            local plots `plots' ///
                (connected rmse `x' if set == `s', ///
                    sort ///
                    lcolor("`color'") ///
                    mcolor("`color'") ///
                    msymbol(`symbol') ///
                    msize(small))
            local order `order' `i' `"`label'"'
        }
    }
    if "`show'" == "estimate" {
        local plots (line truth n, ///
            sort ///
            lpattern(dash) ///
            lcolor(gs8)) `plots'
        * The truth line is plot 1, so each set's markers move up one
        local shifted
        local i 0
        foreach s of local sets {
            local ++i
            local label : label (set) `s'
            local shifted `shifted' `=2 * `i' + 1' `"`label'"'
        }
        local order `shifted'
        local line
    }
    else local line yline(0, lcolor(gs8))

    local legend legend(order(`order') rows(1) size(small))
    if "`by'" != "" {
        local by_option by(`panel', ///
            rows(1) ///
            note("") ///
            legend(position(6)))
    }
    twoway `plots', ///
        `by_option' ///
        `legend' ///
        `line' ///
        xscale(log) ///
        xlabel(`sizes', format(%12.0fc) angle(45) labsize(small)) ///
        ylabel(, angle(horizontal) format(%4.2f)) ///
        xtitle("Sample size") ///
        ytitle(`"`ytitle'"') ///
        xsize(`xsize') ///
        ysize(`ysize')
    restore
end
