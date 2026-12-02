* 02-likelihood.do: notebook on the likelihood, computed by hand
*
* webdoc runs this do-file and writes the text, Stata output, and graphs to
* outputs/notebooks/01-simple-regression/02-likelihood.html. Run it
* through do/render_notebooks.do. The R and Python projects render the same
* notebook (notebooks/01-simple-regression/02-likelihood.qmd and .ipynb).

webdoc init `"$outputs_notebooks/01-simple-regression/02-likelihood.html"', ///
    replace ///
    header(title("The likelihood") ///
        author("Erik") ///
        date("2026-12-01") ///
        width(60em)) ///
    logdir(02-likelihood_files) ///
    grdir(02-likelihood_files) ///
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

<h1>The likelihood</h1>

<p>Erik, 2026-12-01</p>

<h2>Five students</h2>
***/

webdoc stlog
read_els_data, clear
local n_all = _N

* The five students the R notebook drew at random with seed 2026. Stata's
* random numbers differ from R's, so they are listed here by ID, in the
* order R drew them.
local ids 206113 368222 165113 203202 145209

generate byte student = 0
local i 0
foreach id of local ids {
    local ++i
    quietly replace student = `i' if student_id == `id'
}
keep if student > 0
sort student

generate double x = round(parent_ses_z, 0.01)
generate double y = round(adult_ses_z, 0.01)
keep student x y
format x y %5.2f
list, noobs separator(0)
webdoc stlog close

webdoc local n_all = strtrim(string(`n_all', "%12.0fc"))

/***
<ul>
<li>The same five ELS:2002 students drawn at random in the R notebook
(seed 2026) from the `n_all' with both SES measures. Stata selects them by
student ID.</li>
<li>$x$: family SES (<code>parent_ses_z</code>). $y$: adult SES
(<code>adult_ses_z</code>). Both standardized, rounded to 2 decimals.</li>
</ul>

<h2>Model</h2>

$$
\begin{aligned}
\text{Adult SES}_i &\sim \text{Normal}(\mu_i, \sigma) \\
\mu_i &= \alpha + \beta \, \text{Family SES}_i
\end{aligned}
$$

<h2>The normal curve</h2>

$$
f(y \mid \mu, \sigma) = \frac{1}{\sigma\sqrt{2\pi}}
\exp\left( -\frac{(y - \mu)^2}{2\sigma^2} \right)
$$

<h2>The likelihood</h2>

$$
L(\alpha, \beta, \sigma) = \prod_{i=1}^{n} \frac{1}{\sigma\sqrt{2\pi}}
\exp\left(
-\frac{\bigl(\text{Adult SES}_i -
(\alpha + \beta \, \text{Family SES}_i)\bigr)^2}{2\sigma^2}
\right)
$$

<h2>One candidate, by hand</h2>
***/

webdoc stlog
local alpha 0
local beta 0.5
local sigma 0.75
webdoc stlog close

webdoc local alpha `alpha'
webdoc local beta `beta'
webdoc local sigma `sigma'

/***
<ul>
<li>Candidate values: $\alpha$ = `alpha', $\beta$ = `beta',
$\sigma$ = `sigma'.</li>
</ul>

<h3>Student 1, step by step</h3>
***/

webdoc stlog
scalar x1 = x[1]
scalar y1 = y[1]

scalar mu1 = `alpha' + `beta' * x1
scalar residual1 = y1 - mu1
scalar squared1 = residual1^2
scalar twice_variance = 2 * `sigma'^2
scalar scaled1 = squared1 / twice_variance
scalar kernel1 = exp(-scaled1)
scalar front = 1 / (`sigma' * sqrt(2 * _pi))
scalar height1 = front * kernel1
webdoc stlog close

* Numbers as text for the equations below, with the number of decimals
* after each name; a _par version puts negatives in parentheses for use
* after an operator
foreach pair in "x1 2" "y1 2" "mu1 3" "residual1 3" "squared1 4" ///
    "twice_variance 4" "scaled1 4" "kernel1 4" "front 4" "height1 4" {
    tokenize `pair'
    local text = strtrim(string(`1', "%12.`2'f"))
    webdoc local `1' `text'
    webdoc local `1'_par = cond(`1' < 0, "(`text')", "`text'")
}
webdoc local root_2pi = strtrim(string(sqrt(2 * _pi), "%12.4f"))
webdoc local alpha `alpha'
webdoc local beta `beta'
webdoc local sigma `sigma'

/***
<p>Student 1: $x$ = `x1', $y$ = `y1'.</p>

<ol>
<li>Prediction, the center of this student's curve:
$$
\mu = \alpha + \beta x = `alpha' + `beta' \times `x1_par' = `mu1'
$$
</li>
<li>Residual:
$$
y - \mu = `y1' - `mu1_par' = `residual1'
$$
</li>
<li>Squared residual:
$$
(y - \mu)^2 = `residual1_par'^2 = `squared1'
$$
</li>
<li>Twice the variance:
$$
2\sigma^2 = 2 \times `sigma'^2 = `twice_variance'
$$
</li>
<li>Squared residual divided by twice the variance:
$$
\frac{(y - \mu)^2}{2\sigma^2} =
\frac{`squared1'}{`twice_variance'} = `scaled1'
$$
</li>
<li>Raise $e$ to the negative of that:
$$
\exp(-`scaled1') = `kernel1'
$$
</li>
<li>Scaling factor, so the area under the curve is 1:
$$
\frac{1}{\sigma\sqrt{2\pi}} = \frac{1}{`sigma' \times `root_2pi'}
= `front'
$$
</li>
<li>Height of the curve at this student's $y$:
$$
f(y \mid \mu, \sigma) = `front' \times `kernel1' = `height1'
$$
</li>
</ol>
***/

webdoc stlog
preserve
clear
quietly set obs 401
local low = mu1 - 3.5 * `sigma'
local high = mu1 + 3.5 * `sigma'
range adult_ses `low' `high'
generate double height = front * exp(-(adult_ses - mu1)^2 / twice_variance)

twoway ///
    (line height adult_ses, lcolor(black)) ///
    (scatteri 0 `=y1' `=height1' `=y1', recast(line) lcolor("213 94 0")) ///
    (scatteri `=height1' `=y1', mcolor("213 94 0") msymbol(circle)), ///
    xline(`=mu1', lpattern(dash) lcolor(black)) ///
    xtitle("Adult SES (SD)") ///
    ytitle("Height of the curve") ///
    legend(off) ///
    xsize(6) ///
    ysize(3.5)
restore
webdoc stlog close
webdoc graph, nokeep

webdoc local sigma `sigma'
webdoc local mu1 = strtrim(string(mu1, "%12.3f"))
webdoc local y1 = strtrim(string(y1, "%12.2f"))
webdoc local height1 = strtrim(string(height1, "%12.4f"))

/***
<ul>
<li>Student 1's normal curve: centered at $\mu$ = `mu1' (dashed line), with
standard deviation $\sigma$ = `sigma'.</li>
<li>Red: student 1's observed adult SES, `y1', and the height of the curve
there, `height1'.</li>
</ul>

<h3>All five students</h3>
***/

webdoc stlog
generate double mu = `alpha' + `beta' * x
generate double residual = y - mu
generate double height = 1 / (`sigma' * sqrt(2 * _pi)) * ///
    exp(-residual^2 / (2 * `sigma'^2))

format mu residual %6.3f
format height %6.4f
list student x y mu residual height, noobs separator(0)
webdoc stlog close

webdoc stlog
* Every student's curve has the same shape, sigma, and differs only in its
* center, mu. So one curve of the residual, centered at 0, gives every
* student's height.
preserve
generate str20 label = "Student " + string(student) + ": " ///
    + string(height, "%6.4f")
* Labels go on the outer side of each point, away from the center
generate byte label_side = cond(residual > 0, 3, 9)
tempfile points
quietly save `points'

clear
quietly set obs 401
local high = 3.5 * `sigma'
range curve_residual -`high' `high'
generate double curve_height = front * exp(-curve_residual^2 / twice_variance)
append using `points'

twoway ///
    (line curve_height curve_residual, lcolor(black)) ///
    (dropline height residual, ///
        base(0) ///
        lcolor("213 94 0") ///
        mcolor("213 94 0") ///
        msymbol(circle) ///
        mlabel(label) ///
        mlabvposition(label_side) ///
        mlabcolor("213 94 0") ///
        mlabsize(small)), ///
    xline(0, lpattern(dash) lcolor(black)) ///
    xtitle("Residual: adult SES minus the line's prediction (SD)") ///
    ytitle("Height of the curve") ///
    legend(off) ///
    xsize(7) ///
    ysize(4)
restore
webdoc stlog close
webdoc graph, nokeep

local product 1
local factors
forvalues i = 1/5 {
    local product = `product' * height[`i']
    local text = string(height[`i'], "%6.4f")
    local factors = cond(`i' == 1, "`text'", "`factors' \times `text'")
}
webdoc local factors `factors'
webdoc local alpha `alpha'
webdoc local beta `beta'
webdoc local sigma `sigma'
webdoc local product = strtrim(string(`product', "%12.5f"))

/***
<ul>
<li>One normal curve, centered at 0 (dashed line), with standard deviation
$\sigma$ = `sigma'. Each student's curve is this curve shifted to their own
$\mu$, so a student's height depends only on their residual.</li>
<li>Red: each student's residual and the height of the curve there. These
are the five heights in the table.</li>
</ul>

<p>Likelihood: the product of the five heights.</p>

$$
L(`alpha', `beta', `sigma') = `factors' = `product'
$$

<h2>Log likelihood</h2>
***/

webdoc stlog
generate double log_height = log(height)
format log_height %7.4f
list student log_height, noobs separator(0)
webdoc stlog close

quietly summarize log_height
local log_lik = r(sum)
local terms
forvalues i = 1/5 {
    local text = string(log_height[`i'], "%7.4f")
    if log_height[`i'] < 0 local text (`text')
    local terms = cond(`i' == 1, "`text'", "`terms' + `text'")
}
webdoc local terms `terms'
webdoc local alpha `alpha'
webdoc local beta `beta'
webdoc local sigma `sigma'
webdoc local log_lik = strtrim(string(`log_lik', "%12.4f"))
webdoc local exp_log_lik = strtrim(string(exp(`log_lik'), "%12.5f"))

/***
$$
\log L(`alpha', `beta', `sigma') = `terms' = `log_lik'
$$

$$
\exp(`log_lik') = `exp_log_lik'
$$

<ul>
<li>The sum of the logs is the log of the product: exponentiating it gives
back the likelihood above.</li>
</ul>

<h2>All students</h2>
***/

webdoc stlog
read_els_data, clear
rename parent_ses_z x
rename adult_ses_z y
keep x y

generate double mu = `alpha' + `beta' * x
generate double residual = y - mu
generate double height = 1 / (`sigma' * sqrt(2 * _pi)) * ///
    exp(-residual^2 / (2 * `sigma'^2))

* Product of the heights, one student at a time
generate double product = height
quietly replace product = product[_n - 1] * height if _n > 1
display product[_N]

* Sum of the log heights
generate double log_height = log(height)
quietly summarize log_height
local log_lik_all = r(sum)
display %12.1f `log_lik_all'
webdoc stlog close

webdoc local n_all = strtrim(string(_N, "%12.0fc"))
webdoc local product_all = string(product[_N])
webdoc local alpha `alpha'
webdoc local beta `beta'
webdoc local sigma `sigma'
webdoc local log_lik_all = strtrim(string(`log_lik_all', "%12.1f"))

/***
<ul>
<li>Same candidate, $\alpha$ = `alpha', $\beta$ = `beta', $\sigma$ =
`sigma', for all `n_all' students, with unrounded standardized SES.</li>
<li>The product of the heights: `product_all'. It is too small for the
computer to store, so it rounds to zero.</li>
<li>The sum of the log heights: `log_lik_all'.</li>
<li>The maximum likelihood estimate is the combination of $\alpha$, $\beta$,
and $\sigma$ with the highest log likelihood. Finding it by brute force
means repeating this calculation for every combination.</li>
</ul>

<h2>Other candidates</h2>
***/

webdoc stlog
tempname scores
tempfile candidate_scores
postfile `scores' double(alpha beta sigma log_lik) using `candidate_scores'

* Each candidate is alpha, beta, sigma
foreach candidate in ///
    "0 0.5 0.75" ///
    "0 0 1" ///
    "0 0.3 0.9" ///
    "0 1 0.75" ///
    "0.5 0.5 0.75" ///
    "0 0.5 2" ///
    "-1 -0.5 0.5" {
    tokenize `candidate'
    local a `1'
    local b `2'
    local s `3'
    generate double log_height_c = log(1 / (`s' * sqrt(2 * _pi)) * ///
        exp(-(y - (`a' + `b' * x))^2 / (2 * `s'^2)))
    quietly summarize log_height_c
    post `scores' (`a') (`b') (`s') (r(sum))
    drop log_height_c
}
postclose `scores'

preserve
use `candidate_scores', clear
gsort -log_lik
format alpha beta sigma %5.2f
format log_lik %9.1f
list, noobs separator(0)
* The best candidate's values as text, with a 0 before the decimal point
foreach name in alpha beta sigma {
    local text = string(`name'[1])
    if substr("`text'", 1, 1) == "." local text 0`text'
    local best_`name' `text'
}
local best_log_lik = log_lik[1]
restore
webdoc stlog close

webdoc local best_alpha `best_alpha'
webdoc local best_beta `best_beta'
webdoc local best_sigma `best_sigma'
webdoc local best_log_lik = strtrim(string(`best_log_lik', "%12.1f"))
webdoc local n_all = strtrim(string(_N, "%12.0fc"))

/***
<ul>
<li>Seven candidates, chosen by hand, each scored on all `n_all'
students.</li>
<li>Highest: $\alpha$ = `best_alpha', $\beta$ = `best_beta', $\sigma$ =
`best_sigma', log likelihood `best_log_lik'.</li>
</ul>

<h2>Least squares</h2>
***/

webdoc stlog
quietly regress y x

scalar alpha_hat = _b[_cons]
scalar beta_hat = _b[x]
predict double residual_hat, residuals
generate double squared_hat = residual_hat^2
quietly summarize squared_hat
scalar sigma_hat = sqrt(r(mean))

generate double log_height_hat = log(1 / (sigma_hat * sqrt(2 * _pi)) * ///
    exp(-residual_hat^2 / (2 * sigma_hat^2)))
quietly summarize log_height_hat
scalar log_lik_hat = r(sum)

matrix fit = (alpha_hat, beta_hat, sigma_hat, log_lik_hat, e(ll))
matrix colnames fit = alpha beta sigma log_lik log_lik_from_regress
matlist fit, format(%12.4f) names(columns)
webdoc stlog close

webdoc local alpha_hat = strtrim(string(alpha_hat, "%12.4f"))
webdoc local beta_hat = strtrim(string(beta_hat, "%12.4f"))
webdoc local sigma_hat = strtrim(string(sigma_hat, "%12.4f"))
webdoc local log_lik_hat = strtrim(string(log_lik_hat, "%12.1f"))
webdoc local log_lik_regress = strtrim(string(e(ll), "%12.1f"))

/***
<ul>
<li>Least squares gives the maximum likelihood estimates of $\alpha$ and
$\beta$: $\hat\alpha$ = `alpha_hat', $\hat\beta$ = `beta_hat'.</li>
<li>The maximum likelihood estimate of $\sigma$:
$$
\hat\sigma = \sqrt{\frac{1}{n} \sum_{i=1}^{n}
\bigl(y_i - (\hat\alpha + \hat\beta x_i)\bigr)^2} = `sigma_hat'
$$
</li>
<li>Log likelihood at these values: `log_lik_hat', higher than every
candidate above. <code>e(ll)</code> after <code>regress</code> gives the
same number, `log_lik_regress'.</li>
</ul>
***/
