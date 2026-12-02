*! bayesmh_fit: fit a regression with bayesmh under a prior set, several chains
*
* Fits depvar on indepvars with bayesmh (random-walk Metropolis-Hastings)
* and saves the draws of all chains to one dataset: chain, draw, and one
* variable per parameter, named as in parameters(). brms_fitter() in the R
* project's functions/recovery.R and StanFitter in the Python project's
* functions/recovery.py do the same with Stan. simulate_recovery uses it.
*
* priors() is a prior set, one parameter=prior per parameter, as
* bayesmh_priors reads it. parameters() maps each parameter to a term:
* _cons for the intercept, a predictor's name, or sigma for the residual SD
* of a normal model, such as parameters(alpha=_cons beta=x sigma=sigma).
* family() is normal (the default; the likelihood is normal({sigma}^2), so
* sigma is the parameter, as in bayes_sample), logit, or poisson.
*
* Stata 14 runs one chain per bayesmh call, so the program calls bayesmh
* once per chain. Each chain starts at its own random point, as Stan draws
* its starting points: uniform from -2 to 2 for the coefficients, exp() of a
* uniform from -2 to 2 for sigma. Each chain runs burnin() iterations, then
* keeps draws() draws, one every thinning() iterations. A draw that repeats
* the previous one (a rejected proposal) is stored once by bayesmh with a
* frequency; the saved dataset expands them, so every iteration is a row.
*
*   bayesmh_fit depvar [indepvars] [if] [in], priors(string)
*       parameters(string) saving(filename) [replace family(normal)
*       chains(4) burnin(2500) draws(1000) thinning(10)]
*
* Returns r(seconds), r(N), and r(chains).
program define bayesmh_fit, rclass
    version 14
    syntax varlist(min=1 numeric) [if] [in], ///
        PRIORs(string asis) ///
        PARAMeters(string) ///
        SAVing(string) ///
        [REPLACE ///
        FAMily(string) ///
        CHAINS(integer 4) ///
        BURNin(integer 2500) ///
        DRAWS(integer 1000) ///
        THINning(integer 10)]

    if "`family'" == "" local family normal
    if !inlist("`family'", "normal", "logit", "poisson") {
        display as error ///
            "bayesmh_fit: family() must be normal, logit, or poisson"
        exit 198
    }
    gettoken depvar predictors : varlist
    local terms `predictors' _cons
    if "`family'" == "normal" local terms `terms' sigma

    * The parameter name for each term
    local map = subinstr(`"`parameters'"', " =", "=", .)
    local map = subinstr(`"`map'"', "= ", "=", .)
    foreach pair of local map {
        gettoken name term : pair, parse("=")
        gettoken equals term : term, parse("=")
        local name_`term' `name'
    }
    foreach term of local terms {
        if "`name_`term''" == "" {
            display as error "bayesmh_fit: parameters() has no name for `term'"
            exit 198
        }
    }

    bayesmh_priors `priors', parameters(`map') depvar(`depvar')
    local priors_options `"`r(options)'"'
    if "`family'" == "normal" {
        local model likelihood(normal({sigma}^2))
        local block block({sigma})
    }
    else local model likelihood(`family')

    marksample touse
    local total 0
    forvalues c = 1/`chains' {
        local initial
        foreach term of local terms {
            if "`term'" == "sigma" {
                local initial `initial' {sigma} `=exp(runiform(-2, 2))'
            }
            else {
                local initial `initial' {`depvar':`term'} `=runiform(-2, 2)'
            }
        }
        tempfile chainfile`c'
        timer clear 98
        timer on 98
        quietly bayesmh `depvar' `predictors' if `touse', ///
            `model' ///
            `priors_options' ///
            `block' ///
            burnin(`burnin') ///
            mcmcsize(`draws') ///
            thinning(`thinning') ///
            initial(`initial') ///
            saving(`"`chainfile`c''"', replace) ///
            dots(0)
        timer off 98
        quietly timer list 98
        local total = `total' + r(t98)
        local postvars `e(postvars)'
        local parnames `e(parnames)'
        local n = e(N)
    }

    * One dataset of draws, with bayesmh's eq1_p1 ... renamed by parameter
    preserve
    forvalues c = 1/`chains' {
        quietly use `"`chainfile`c''"', clear
        quietly expand _frequency
        sort _index, stable
        generate int chain = `c'
        generate long draw = _n
        local keep chain draw
        local i 0
        foreach v of local postvars {
            local term : word `++i' of `parnames'
            local term : subinstr local term "`depvar':" ""
            rename `v' `name_`term''
            local keep `keep' `name_`term''
        }
        keep `keep'
        tempfile part`c'
        quietly save `part`c''
    }
    quietly use `part1', clear
    forvalues c = 2/`chains' {
        quietly append using `part`c''
    }
    label variable chain "Chain"
    label variable draw "Draw within the chain"
    char _dta[bayes_priors] `"`priors'"'
    char _dta[bayes_n] "`n'"
    quietly save `"`saving'"', `replace'
    restore

    return scalar seconds = `total'
    return scalar N = `n'
    return scalar chains = `chains'
end
