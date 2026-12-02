*! plot_prior_lines: the line each prior draw implies, one panel per set
*
* Uses the data prior_draws leaves. mu() is the model's expected outcome, an
* expression in the parameters and one predictor; other predictors are held
* at 0. Draws the first lines() draws of each set over the predictor from -2
* to 2, with a grey band at -2 to 2 on the outcome's scale, or on the scale
* bandscale() names. Axis titles default to the variable names.
* plot_prior_lines() in the R and Python projects draws the same figure.
*
*   plot_prior_lines, mu(alpha + beta * parent_ses_z) xtitle("Family SES (SD)")
program define plot_prior_lines
    version 14
    syntax, MU(string) ///
        [LINes(integer 100) BANDscale(string) XTItle(string) YTItle(string)]
    prior_predictors `mu'
    local predictors `r(predictors)'
    gettoken x others : predictors
    if "`xtitle'" == "" local xtitle `x'
    if "`ytitle'" == "" local ytitle "Expected outcome"
    if "`bandscale'" == "" local bandscale "the outcome's scale"

    * One panel per set, so the width grows with the number of sets
    quietly levelsof set_id
    local n_sets : word count `r(levels)'
    local width = 3.3 * `n_sets'

    preserve
    quietly keep if draw <= `lines'
    quietly expand 2
    bysort set_id draw: generate double `x' = cond(_n == 1, -2, 2)
    foreach other of local others {
        generate double `other' = 0
    }
    generate double mu = `mu'
    sort set_id draw `x'
    * connect(L) starts a new line wherever x falls back to -2: one per draw
    twoway ///
        (function y = 2, ///
            range(-2 2) ///
            recast(area) ///
            base(-2) ///
            color(gs14) ///
            lwidth(none)) ///
        (line mu `x', connect(L) pstyle(p1line) lwidth(vthin)), ///
        by(set_id, ///
            note("") ///
            legend(off) ///
            title("Implied lines, `lines' draws from each prior set", ///
                size(medium) ///
                position(11)) ///
            caption("Grey band: -2 to 2 on `bandscale'.", ///
                size(small) ///
                position(5))) ///
        xtitle(`"`xtitle'"') ///
        ytitle(`"`ytitle'"') ///
        ylabel(, angle(horizontal)) ///
        xsize(`width') ///
        ysize(3.5)
    restore
end
