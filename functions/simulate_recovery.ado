*! simulate_recovery: fit prior sets to growing samples of simulated data
*
* Fits each prior set to the first n rows (or clusters) of a simulated data
* set, for each n in sizes(), and compares each parameter's posterior with
* the value the data were simulated from. simulate_recovery() in the R
* project's functions/recovery.R and the Python project's
* functions/recovery.py do the same.
*
* The data in memory supply the predictors. Each rep shuffles the rows (or
* clusters), draws outcome() from mu() at truth() with simulate_outcome,
* and fits the model with bayesmh_fit: outcome() on the terms in
* parameters(). The sample of size n is the first n rows of the shuffled
* order, so each sample holds the smaller ones.
*
*   mu()          the outcome's mean, an expression in the parameters and
*                 variables, such as alpha + beta * x
*   truth()       the true values, name=value, such as alpha=0 beta=0.33
*                 sigma=0.94
*   parameters()  each parameter's term: alpha=_cons beta=x sigma=sigma
*   sets()        prior sets, each a name, a colon, and parameter=prior
*                 entries as bayesmh_priors reads them; || separates sets
*   sizes()       sample sizes; sizes above the number of rows (or
*                 clusters) are dropped
*   reps()        how many simulated data sets (default 1)
*   minn()        the smallest n to fit for a set, such as Flat=3; smaller
*                 sizes are skipped
*   sampleby()    a cluster variable, so sizes count clusters
*   seed()        one seed for the whole run (default 2026)
*   family()      normal (default), bernoulli (fit as logit), or poisson
*   chains() burnin() draws() thinning()   passed to bayesmh_fit
*   saving()      a .dta cache; if it exists it is read instead
*
* Replaces the data in memory with one row per rep, prior set, size, and
* parameter: set (labeled), n, parameter, truth, posterior mean, sd, low
* and high (95% interval; quantiles as R's quantile() type 7), error (mean
* minus truth), rmse (from the draws), covered, and rhat, the split R-hat
* over the chains. The three true values of a run that differ only in
* truth() share the same rows and the same noise draws.
*
*   simulate_recovery, outcome(y) mu(alpha + beta * x) ///
*       truth(alpha=0 beta=0.33 sigma=0.94) ///
*       parameters(alpha=_cons beta=x sigma=sigma) ///
*       sets(Flat: alpha=flat beta=flat sigma=half_t(3, 2.5) ///
*           || Stronger: alpha=normal(0, 0.2) beta=normal(0, 0.5) ///
*           sigma=exponential(1)) ///
*       sizes(10 100 1000) ///
*       minn(Flat=3) ///
*       clear
program define simulate_recovery
    version 14
    syntax, ///
        OUTcome(name) ///
        MU(string) ///
        TRUTH(string) ///
        PARAMeters(string) ///
        SETS(string asis) ///
        SIZEs(numlist ascending integer >0) ///
        clear ///
        [REPs(integer 1) ///
        MINn(string) ///
        SAMPLEby(varname) ///
        SEED(integer 2026) ///
        FAMily(string) ///
        CHAINS(integer 4) ///
        BURNin(integer 2500) ///
        DRAWS(integer 1000) ///
        THINning(integer 10) ///
        SAVing(string)]

    if `"`saving'"' != "" {
        capture confirm file `"`saving'"'
        if !_rc {
            use `"`saving'"', clear
            display as text `"Read `saving': "' ///
                as result _N as text " rows"
            exit
        }
    }
    if "`family'" == "" local family normal
    local fit_family = cond("`family'" == "bernoulli", "logit", "`family'")

    * Parameters: names, terms, and true values
    local map = subinstr(`"`parameters'"', " =", "=", .)
    local map = subinstr(`"`map'"', "= ", "=", .)
    local names
    local predictors
    foreach pair of local map {
        gettoken name term : pair, parse("=")
        gettoken equals term : term, parse("=")
        local names `names' `name'
        if !inlist("`term'", "_cons", "sigma") {
            local predictors `predictors' `term'
        }
    }
    local truth = subinstr(`"`truth'"', " =", "=", .)
    local truth = subinstr(`"`truth'"', "= ", "=", .)
    foreach pair of local truth {
        gettoken name value : pair, parse("=")
        gettoken equals value : value, parse("=")
        local true_`name' = `value'
    }
    foreach name of local names {
        if "`true_`name''" == "" {
            display as error "simulate_recovery: truth() has no `name'"
            exit 198
        }
    }

    * Prior sets: a name and its priors for each
    local sets = subinstr(`"`sets'"', "||", "|", .)
    local n_sets 0
    local labels
    while `"`sets'"' != "" {
        gettoken one sets : sets, parse("|")
        if `"`one'"' == "|" continue
        local ++n_sets
        gettoken set_name priors : one, parse(":")
        gettoken colon priors : priors, parse(":")
        local set_name = strtrim(`"`set_name'"')
        local set_`n_sets' `set_name'
        local priors_`n_sets' `"`priors'"'
        local min_`n_sets' 0
        local labels `labels' `n_sets' `"`set_name'"'
    }
    local minn = subinstr(`"`minn'"', " =", "=", .)
    local minn = subinstr(`"`minn'"', "= ", "=", .)
    foreach pair of local minn {
        gettoken name value : pair, parse("=")
        gettoken equals value : value, parse("=")
        forvalues s = 1/`n_sets' {
            if "`set_`s''" == "`name'" local min_`s' `value'
        }
    }

    * The source data, in a fixed row order
    keep `predictors' `sampleby'
    tempvar row order u
    generate long `row' = _n
    if "`sampleby'" != "" {
        quietly levelsof `sampleby'
        local n_units : word count `r(levels)'
    }
    else local n_units = _N
    local fit_sizes
    foreach n of local sizes {
        if `n' <= `n_units' local fit_sizes `fit_sizes' `n'
    }
    tempfile source simulated drawfile results
    quietly save `source'

    * One seed per rep, from the run's seed
    set seed `seed'
    forvalues r = 1/`reps' {
        local seed_`r' = ///
            string(floor(runiform() * 2147483646) + 1, "%12.0f")
    }

    tempname post
    postfile `post' ///
        int rep ///
        byte set ///
        long n ///
        str32 parameter ///
        double(truth mean sd low high error rmse) ///
        byte covered ///
        double rhat ///
        using `results'
    timer clear 97
    timer on 97
    local fits 0
    forvalues r = 1/`reps' {
        quietly use `source', clear
        set seed `seed_`r''
        * A random order of the rows, or of the clusters
        if "`sampleby'" != "" {
            quietly bysort `sampleby' (`row'): generate double `u' = ///
                runiform() if _n == 1
            quietly bysort `sampleby' (`u'): replace `u' = `u'[1]
            sort `row'
        }
        else generate double `u' = runiform()
        simulate_outcome `outcome', ///
            mu(`mu') ///
            truth(`truth') ///
            family(`family')
        if "`sampleby'" != "" {
            quietly egen long `order' = group(`u')
        }
        else {
            sort `u'
            generate long `order' = _n
        }
        local n_fits = `n_sets' * `: word count `fit_sizes''
        forvalues f = 1/`n_fits' {
            local fit_seed_`f' = ///
                string(floor(runiform() * 2147483646) + 1, "%12.0f")
        }
        quietly save `simulated', replace

        local f 0
        forvalues s = 1/`n_sets' {
            foreach n of local fit_sizes {
                local ++f
                if `n' < `min_`s'' continue
                set seed `fit_seed_`f''
                bayesmh_fit `outcome' `predictors' if `order' <= `n', ///
                    priors(`priors_`s'') ///
                    parameters(`map') ///
                    saving(`drawfile') ///
                    replace ///
                    family(`fit_family') ///
                    chains(`chains') ///
                    burnin(`burnin') ///
                    draws(`draws') ///
                    thinning(`thinning')
                local ++fits
                preserve
                quietly use `drawfile', clear
                foreach name of local names {
                    mata: _recovery_stats("`name'", "chain", `true_`name'')
                    post `post' ///
                        (`r') ///
                        (`s') ///
                        (`n') ///
                        ("`name'") ///
                        (`true_`name'') ///
                        (r(mean)) ///
                        (r(sd)) ///
                        (r(low)) ///
                        (r(high)) ///
                        (r(mean) - `true_`name'') ///
                        (r(rmse)) ///
                        (r(low) <= `true_`name'' & `true_`name'' <= r(high)) ///
                        (r(rhat))
                }
                restore
            }
        }
    }
    postclose `post'
    timer off 97
    quietly timer list 97
    local seconds = r(t97)

    use `results', clear
    label define recovery_set `labels', replace
    label values set recovery_set
    label variable rep "Simulated data set"
    label variable set "Prior set"
    label variable n "Sample size"
    label variable parameter "Parameter"
    label variable truth "True value"
    label variable mean "Posterior mean"
    label variable sd "Posterior SD"
    label variable low "95% interval, lower end"
    label variable high "95% interval, upper end"
    label variable error "Posterior mean minus truth"
    label variable rmse "Root mean squared error of the draws"
    label variable covered "95% interval holds the truth"
    label variable rhat "Split R-hat"
    format truth mean sd low high error rmse %8.3f
    format rhat %6.3f
    char _dta[recovery_seconds] "`seconds'"
    char _dta[recovery_sampler] ///
        "chains(`chains') burnin(`burnin') draws(`draws') thinning(`thinning')"
    display as text "`fits' fits in " %6.0f `seconds' " seconds"
    if `"`saving'"' != "" {
        quietly save `"`saving'"'
        display as text `"Saved `saving'"'
    }
end

mata:
real scalar _recovery_quantile7(real colvector sorted, real scalar p)
{
    real scalar n, h, low, high
    n = rows(sorted)
    h = (n - 1) * p + 1
    low = floor(h)
    high = min((low + 1, n))
    return(sorted[low] + (h - low) * (sorted[high] - sorted[low]))
}

// Split R-hat (Gelman et al., Bayesian Data Analysis, 3rd ed., 11.4): each
// chain cut in half, then the between- and within-chain variances
real scalar _recovery_rhat(real colvector values, real colvector chain)
{
    real colvector ids, x, means, variances
    real scalar i, half, m, n, b, w, k
    ids = uniqrows(chain)
    half = floor(rows(values) / rows(ids) / 2)
    m = 2 * rows(ids)
    means = J(m, 1, .)
    variances = J(m, 1, .)
    k = 0
    for (i = 1; i <= rows(ids); i++) {
        x = select(values, chain :== ids[i])
        means[++k] = mean(x[1::half])
        variances[k] = variance(x[1::half])
        means[++k] = mean(x[(half + 1)::(2 * half)])
        variances[k] = variance(x[(half + 1)::(2 * half)])
    }
    n = half
    b = n * variance(means)
    w = mean(variances)
    return(sqrt(((n - 1) / n * w + b / n) / w))
}

void _recovery_stats(string scalar name,
    string scalar chain,
    real scalar truth)
{
    real colvector values, sorted
    values = st_data(., name)
    sorted = sort(values, 1)
    st_rclear()
    st_numscalar("r(mean)", mean(values))
    st_numscalar("r(sd)", sqrt(variance(values)))
    st_numscalar("r(low)", _recovery_quantile7(sorted, 0.025))
    st_numscalar("r(high)", _recovery_quantile7(sorted, 0.975))
    st_numscalar("r(rmse)", sqrt(mean((values :- truth):^2)))
    st_numscalar("r(rhat)", _recovery_rhat(values, st_data(., chain)))
}
end
