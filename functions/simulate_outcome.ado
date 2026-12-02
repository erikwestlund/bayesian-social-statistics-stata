*! simulate_outcome: add an outcome drawn from a model at known values
*
* Adds newvar, drawn from mu, an expression in the parameters and the
* variables in memory, at the true values in truth(). family() is normal
* (truth() needs a sigma), bernoulli (mu on the log-odds scale), or poisson
* (mu on the log scale). simulator() in the R project's functions/recovery.R
* and Simulator in the Python project's functions/recovery.py do the same.
* simulate_recovery uses it.
*
*   simulate_outcome y, mu(alpha + beta * x) truth(alpha=0 beta=0.33 sigma=0.94)
program define simulate_outcome
    version 14
    syntax newvarname, MU(string) TRUTH(string) [FAMily(string)]
    if "`family'" == "" local family normal
    if !inlist("`family'", "normal", "bernoulli", "poisson") {
        display as error ///
            "simulate_outcome: family() must be normal, bernoulli, or poisson"
        exit 198
    }

    * Write each true value into mu in place of its name
    local expression `"`mu'"'
    local truth = subinstr(`"`truth'"', " =", "=", .)
    local truth = subinstr(`"`truth'"', "= ", "=", .)
    local sigma
    foreach entry of local truth {
        gettoken name value : entry, parse("=")
        gettoken equals value : value, parse("=")
        if "`equals'" != "=" | "`value'" == "" {
            display as error `"simulate_outcome: write each true value as name=value, not `entry'"'
            exit 198
        }
        local expression = ustrregexra(`"`expression'"', ///
            "\b`name'\b", "(`value')")
        if "`name'" == "sigma" local sigma `value'
    }

    if "`family'" == "normal" {
        if "`sigma'" == "" {
            display as error "simulate_outcome: family normal needs sigma=#"
            exit 198
        }
        generate double `varlist' = rnormal(`expression', `sigma')
    }
    else if "`family'" == "bernoulli" {
        generate byte `varlist' = rbinomial(1, invlogit(`expression'))
    }
    else generate long `varlist' = rpoisson(exp(`expression'))
end
