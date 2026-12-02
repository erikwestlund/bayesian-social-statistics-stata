* 02-known-slope.do: notebook on priors with a known slope
*
* webdoc runs this do-file and writes the text, Stata output, and graphs to
* outputs/notebooks/01-simple-regression/02-known-slope.html. Run it
* through do/render_notebooks.do. The R and Python projects render the same
* notebook (notebooks/01-simple-regression/02-known-slope.qmd and .ipynb).
* The many-studies run is cached in outputs/models/known-slope-<slope>.dta;
* delete the files to rerun it (about an hour).

webdoc init `"$outputs_notebooks/01-simple-regression/02-known-slope.html"', ///
    replace ///
    header(title("Priors with a known slope") ///
        author("Erik") ///
        date("2026-11-29") ///
        width(60em)) ///
    logdir(02-known-slope_files) ///
    grdir(02-known-slope_files) ///
    linesize(100) ///
    nokeep ///
    gropts(as(svg) hardcode)

* fw_scaffold sets the graph scheme from settings.yml (stata_scheme)

/***
<style>
body { font-size: 15px; line-height: 1.5; }
figure { margin: 0 0 1.2em; }
</style>
<script>window.MathJax = { tex: { inlineMath: [["$", "$"], ["\\(", "\\)"]] } };</script>
<script src="https://cdn.jsdelivr.net/npm/mathjax@3.2.2/es5/tex-chtml.js"></script>

<h1>Priors with a known slope</h1>

<p>Erik, 2026-11-29</p>

<h2>Model</h2>

$$
\begin{aligned}
\text{Adult SES}_i &\sim \text{Normal}(\mu_i, \sigma) \\
\mu_i &= \alpha + \beta\,\text{Family SES}_i
\end{aligned}
$$

<ul>
<li>The model from the priors notebook.</li>
<li>Family SES: the real values. Adult SES: simulated from known $\alpha$,
$\beta$, and $\sigma$. The real outcome is not used.</li>
</ul>

<h2>Simulated data</h2>
***/

webdoc stlog
read_els_data, clear
keep parent_ses_z

local true_slopes 0 0.33 0.66
display as text "True slope   Residual SD"
foreach slope of local true_slopes {
    display as result %10.2f `slope' %14.3f sqrt(1 - `slope'^2)
}
webdoc stlog close

/***
<ul>
<li>True slopes: 0, 0.33, 0.66. With both variables standardized, the slope
is the correlation.</li>
<li>Intercept 0: both variables have mean 0.</li>
<li>Residual SD $\sqrt{1 - \beta^2}$: simulated adult SES then has SD 1.</li>
<li>Sample sizes: the first $n$ students in a seeded random order. A larger
sample keeps the smaller one's students and adds more.</li>
<li>The three true slopes share the same students and the same noise
draws.</li>
</ul>
***/

webdoc stlog
local mu alpha + beta * parent_ses_z
local parameters alpha=_cons beta=parent_ses_z sigma=sigma
local sizes 1 5 10 25 50 100 250 1000 `=_N'
local sampler chains(2) burnin(1000) draws(2000) thinning(1)
webdoc stlog close

/***
<ul>
<li><code>simulate_recovery</code> draws adult SES from <code>mu</code> at the
true values with <code>simulate_outcome</code>.</li>
<li><code>bayesmh_fit</code>: fits the model with <code>bayesmh</code>, the
random-walk Metropolis-Hastings sampler, one call per chain:
2 chains of 2,000 draws after 1,000 burn-in iterations.</li>
<li><code>_cons</code>: the intercept is an ordinary coefficient, so its prior
applies to $\alpha$ as written.</li>
</ul>

<h2>Prior sets</h2>
***/

webdoc stlog
local flat Flat: alpha=flat beta=flat sigma=half_t(3, 2.5)
local proper ///
    Weaker: ///
        alpha=normal(0, 1) ///
        beta=normal(0, 1) ///
        sigma=half_t(3, 2.5) ///
    || Stronger: ///
        alpha=normal(0, 0.2) ///
        beta=normal(0, 0.5) ///
        sigma=exponential(1) ///
    || Informed: ///
        alpha=normal(0, 0.2) ///
        beta=normal(0.5, 0.25) ///
        sigma=exponential(1)
local prior_sets `flat' || `proper'

prior_set_table `proper'
webdoc stlog close

/***
<ul>
<li>Weaker, Stronger, Informed: the sets from the priors notebook.</li>
<li>Flat: the brms defaults. Flat on $\alpha$ and $\beta$; Half-t(3, 0, 2.5)
on $\sigma$. <code>bayesmh</code> has no half-t prior, so
<code>bayesmh_priors</code> gives it as its log density.</li>
<li>Flat needs at least 3 students. With fewer, the posterior is not
defined.</li>
</ul>

<h2>One simulated study</h2>
***/

webdoc stlog
local i 0
foreach slope of local true_slopes {
    local ++i
    preserve
    simulate_recovery, ///
        outcome(adult_ses_sim) ///
        mu(`mu') ///
        truth(alpha=0 beta=`slope' sigma=`=sqrt(1 - `slope'^2)') ///
        parameters(`parameters') ///
        sets(`prior_sets') ///
        sizes(`sizes') ///
        minn(Flat=3) ///
        `sampler' ///
        clear
    tempfile study`i'
    quietly save `study`i''
    restore
}
use `study1', clear
quietly append using `study2' `study3'
webdoc stlog close

/***
<ul>
<li>One simulated data set per true slope. Each prior set fits the first $n$
students at each size.</li>
</ul>
***/

webdoc stlog
generate long row = _n
bysort set (row): generate byte head = _n <= 3
list rep set n parameter truth mean sd low high error rmse covered ///
    if head, ///
    noobs ///
    clean
drop head
webdoc stlog close

/***
<ul>
<li><code>simulate_recovery</code>: one row per data set (<code>rep</code>),
prior set, sample size, and parameter.</li>
<li><code>error</code>: posterior mean minus truth. <code>rmse</code>: from the
posterior draws. <code>covered</code>: the 95% interval holds the truth.</li>
</ul>

<h3>Error: posterior mean minus truth</h3>
***/

webdoc stlog
foreach slope of local true_slopes {
    recovery_table beta if truth == `slope', caption("True slope `slope'")
}
webdoc stlog close

webdoc stlog
plot_recovery beta, by(truth) ytitle("Slope")
webdoc stlog close
webdoc graph, nokeep

foreach set in Flat Stronger Informed {
    recovery_value error if parameter == "beta" & n == 10 ///
        & truth == 0.33 & set == "`set'":recovery_set, ///
        sign
    webdoc local one_`set' `r(text)'
}
generate double abs_error = abs(error)
summarize n, meanonly
local n_all = r(max)
summarize abs_error if parameter == "beta" & n == `n_all', meanonly
webdoc local max_error = strtrim(string(r(max), "%5.3f"))
webdoc local n_all = strtrim(string(`n_all', "%12.0fc"))
drop abs_error

/***
<ul>
<li>One data set: each error is one study's miss, not bias.</li>
<li>n = 10, true slope 0.33: Flat `one_Flat'; Stronger `one_Stronger';
Informed `one_Informed'.</li>
<li>n = `n_all': every prior within `max_error' of the truth.</li>
</ul>

<h2>Many simulated studies</h2>
***/

webdoc stlog
read_els_data, clear
keep parent_ses_z
local reps 50

local i 0
foreach slope of local true_slopes {
    local ++i
    preserve
    simulate_recovery, ///
        outcome(adult_ses_sim) ///
        mu(`mu') ///
        truth(alpha=0 beta=`slope' sigma=`=sqrt(1 - `slope'^2)') ///
        parameters(`parameters') ///
        sets(`prior_sets') ///
        sizes(`sizes') ///
        reps(`reps') ///
        minn(Flat=3) ///
        `sampler' ///
        saving(`"$outputs_models/known-slope-`slope'.dta"') ///
        clear
    tempfile many`i'
    quietly save `many`i''
    restore
}
use `many1', clear
quietly append using `many2' `many3'
tempfile many_studies
quietly save `many_studies'

summarize_recovery
webdoc stlog close

webdoc stlog
generate long row = _n
bysort set (row): generate byte head = _n <= 3
list set n parameter truth reps mean bias bias_mcse rmse coverage width ///
    if head, ///
    noobs ///
    separator(0)
drop head row
webdoc stlog close

webdoc local reps `reps'
summarize rhat_max, meanonly
webdoc local rhat_max = strtrim(string(r(max), "%5.2f"))
preserve
use `many_studies', clear
quietly count if rhat > 1.05
webdoc local rhat_over = strtrim(string(r(N), "%12.0fc"))
webdoc local fits_all = strtrim(string(_N / 3, "%12.0fc"))
local seconds 0
foreach slope of local true_slopes {
    use `"$outputs_models/known-slope-`slope'.dta"', clear
    local seconds = `seconds' + `: char _dta[recovery_seconds]'
}
webdoc local minutes = strtrim(string(`seconds' / 60, "%5.0f"))
restore

/***
<ul>
<li>`reps' simulated data sets per true slope, each with its own students and
noise. One seed for the whole run.</li>
<li>Cached in <code>outputs/models/</code>. Delete the files to rerun. The run
took `minutes' minutes.</li>
<li>Split R-hat: at most `rhat_max'; above 1.05 for `rhat_over' of
`fits_all' parameter fits.</li>
<li>Bias: mean error over the data sets. Its Monte Carlo SE (MCSE) shows how
much of it is simulation noise.</li>
<li>RMSE: root mean squared error of the posterior mean. It counts both bias
and spread.</li>
<li>Coverage: share of 95% intervals that hold the true slope.</li>
</ul>

<h3>Bias</h3>
***/

webdoc stlog
generate str20 text = cond(bias < 0, "-", "+") ///
    + string(abs(bias), "%5.3f") ///
    + " (" + string(bias_mcse, "%5.3f") + ")"
foreach slope of local true_slopes {
    recovery_table beta if truth == `slope', ///
        value(text) ///
        caption("True slope `slope' — bias (MCSE)")
}
webdoc stlog close

webdoc stlog
preserve
use `many_studies', clear
plot_recovery beta, show(bias) by(truth)
restore
webdoc stlog close
webdoc graph, nokeep

/***
<h3>RMSE</h3>
***/

webdoc stlog
foreach slope of local true_slopes {
    recovery_table beta if truth == `slope', ///
        value(rmse) ///
        caption("True slope `slope' — RMSE")
}
webdoc stlog close

webdoc stlog
preserve
use `many_studies', clear
plot_recovery beta, show(rmse) by(truth)
restore
webdoc stlog close
webdoc graph, nokeep

/***
<h3>Coverage</h3>
***/

webdoc stlog
foreach slope of local true_slopes {
    recovery_table beta if truth == `slope', ///
        value(coverage) ///
        digits(2) ///
        caption("True slope `slope' — coverage")
}
webdoc stlog close

foreach column in bias rmse coverage {
    local format = cond("`column'" == "coverage", "%4.2f", "%5.3f")
    local sign = cond("`column'" == "bias", "sign", "")
    foreach size in 10 100 {
        local i 0
        foreach slope of local true_slopes {
            local ++i
            foreach set in Flat Stronger Informed {
                recovery_value `column' if parameter == "beta" ///
                    & n == `size' & truth == `slope' ///
                    & set == "`set'":recovery_set, ///
                    format(`format') ///
                    `sign'
                webdoc local `column'_`size'_`i'_`set' `r(text)'
            }
        }
    }
}

/***
<ul>
<li>Flat: bias within about 2 MCSE of 0 at every size.</li>
<li>Stronger: pulls toward 0. Bias at n = 10 grows with the true slope:
`bias_10_1_Stronger' at 0, `bias_10_2_Stronger' at 0.33,
`bias_10_3_Stronger' at 0.66.</li>
<li>Informed: pulls toward 0.5. Bias at n = 10: `bias_10_1_Informed' at 0,
`bias_10_2_Informed' at 0.33, `bias_10_3_Informed' at 0.66.</li>
<li>RMSE at n = 10, true slope 0.33: Flat `rmse_10_2_Flat'; Stronger
`rmse_10_2_Stronger'; Informed `rmse_10_2_Informed'.</li>
<li>RMSE at n = 10, true slope 0: Flat `rmse_10_1_Flat'; Informed
`rmse_10_1_Informed'.</li>
<li>Coverage, Informed, true slope 0: `coverage_10_1_Informed' at n = 10;
`coverage_100_1_Informed' at 100. Flat: `coverage_10_1_Flat' at 10.</li>
<li>n = 1,000 and up: bias, RMSE, and coverage nearly the same for every
prior.</li>
</ul>

<h2>Summary</h2>

<ul>
<li>Known truth: the error of each estimate is visible.</li>
<li>One study: errors at small $n$ are large under every prior.</li>
<li>Many studies: a prior adds bias toward its center and lowers RMSE at
small $n$ when the truth is near that center. Far from it, intervals miss
the truth more often.</li>
<li>By n = 1,000 the prior no longer matters.</li>
<li>Next: the same model on the real outcome.</li>
</ul>
***/
