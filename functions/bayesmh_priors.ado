*! bayesmh_priors: a prior set as bayesmh prior() options
*
* A prior set names a prior for each parameter, as parameter=prior: flat,
* normal(mean, sd), exponential(rate), half_normal(sd), or half_t(df,
* scale), the forms prior_parse reads. parameters() maps each parameter to a
* term of the regression: _cons for the intercept, a predictor's name for
* its coefficient, or sigma for the residual SD. Returns the options in
* r(options). brms_priors() in the R project's functions/recovery.R and
* stan_prior() in the Python project's functions/recovery.py do the same.
* bayesmh_fit uses it.
*
* bayesmh has normal(), exponential(), and flat priors, so those are passed
* as they are (normal takes the variance; exponential takes the scale, 1
* over the rate). bayesmh has no half-normal or half-t prior, so those are
* given as their log density, written from prior_parse's density: it is
* missing at 0 and below, and bayesmh rejects those proposals. The prior is
* then exactly the half-normal or half-t, as in brms and Stan.
*
*   bayesmh_priors alpha=flat beta=normal(0, 1) sigma=half_t(3, 2.5), ///
*       parameters(alpha=_cons beta=x sigma=sigma) depvar(y)
*   display `"`r(options)'"'
program define bayesmh_priors, rclass
    version 14
    syntax anything(name=set equalok), PARAMeters(string) DEPvar(name)

    bayesmh_priors_pairs `parameters'
    local map `"`r(pairs)'"'
    bayesmh_priors_pairs `set'
    local options
    foreach entry in `r(pairs)' {
        gettoken name prior : entry, parse("=")
        gettoken equals prior : prior, parse("=")
        local term
        foreach pair of local map {
            gettoken key value : pair, parse("=")
            gettoken equals value : value, parse("=")
            if "`key'" == "`name'" local term `value'
        }
        if "`term'" == "" {
            display as error ///
                "bayesmh_priors: parameters() has no term for `name'"
            exit 198
        }
        if "`term'" == "sigma" local target {sigma}
        else local target {`depvar':`term'}

        if lower("`prior'") == "flat" {
            local options `options' prior(`target', flat)
            continue
        }
        prior_parse `prior'
        local family `r(family)'
        local values = substr("`prior'", strpos("`prior'", "(") + 1, .)
        local values = subinstr("`values'", ")", "", .)
        local values = subinstr("`values'", ",", " ", .)
        tokenize `values'
        if "`family'" == "normal" {
            local options `options' prior(`target', normal(`1', `=`2'^2'))
        }
        else if "`family'" == "exponential" {
            local options `options' prior(`target', exponential(`=1 / `1''))
        }
        else {
            local density = ustrregexra(`"`r(density)'"', "\bx\b", "`target'")
            local options `options' ///
                prior(`target', logdensity(cond(`target' > 0, ///
                ln(`density'), .)))
        }
    }
    return local options `"`options'"'
end

* Split "name=value name=value" into one name=value per token. Spaces inside
* parentheses and around = and commas are dropped first.
program define bayesmh_priors_pairs, rclass
    syntax anything(name=text equalok)
    local text = stritrim(strtrim(`"`text'"'))
    foreach from in " =" "= " " ," ", " "( " " )" " (" {
        while strpos(`"`text'"', "`from'") {
            local to = subinstr("`from'", " ", "", .)
            local text = subinstr(`"`text'"', "`from'", "`to'", .)
        }
    }
    foreach entry of local text {
        if !strpos("`entry'", "=") {
            display as error ///
                `"write each entry as name=value, not `entry'"'
            exit 198
        }
    }
    return local pairs `"`text'"'
end
