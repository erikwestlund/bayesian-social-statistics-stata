*! prior_set_table: list prior sets, one row per set
*
* Lists one row per prior set and one column per parameter, with each
* prior's name as prior_parse writes it, or Flat. Sets are written as for
* simulate_recovery: a name, a colon, and parameter=prior entries; ||
* separates sets. prior_set_table() in the R and Python projects'
* functions/priors.R and priors.py does the same.
*
*   prior_set_table Weaker: alpha=normal(0, 1) beta=normal(0, 1) ///
*       || Stronger: alpha=normal(0, 0.2) beta=normal(0, 0.5)
program define prior_set_table
    version 14
    syntax anything(name=sets everything equalok)
    local sets = subinstr(`"`sets'"', "||", "|", .)
    local n_sets 0
    while `"`sets'"' != "" {
        gettoken one sets : sets, parse("|")
        if `"`one'"' == "|" continue
        local ++n_sets
        gettoken name priors : one, parse(":")
        gettoken colon priors : priors, parse(":")
        local name_`n_sets' = strtrim(`"`name'"')
        * One parameter=prior per token: close each prior's parenthesis with
        * a space, and keep flat apart from the next entry
        local priors = subinstr(`"`priors'"', " ", "", .)
        local priors = subinstr(`"`priors'"', ")", ") ", .)
        local priors = ustrregexra(`"`priors'"', "=flat", "=flat ", 1)
        local priors_`n_sets' `"`priors'"'
    }
    preserve
    quietly {
        clear
        set obs `n_sets'
        generate str32 set = ""
        forvalues s = 1/`n_sets' {
            replace set = "`name_`s''" in `s'
            foreach entry of local priors_`s' {
                gettoken parameter prior : entry, parse("=")
                gettoken equals prior : prior, parse("=")
                capture confirm variable `parameter'
                if _rc generate str40 `parameter' = ""
                if lower("`prior'") == "flat" local shown Flat
                else {
                    prior_parse `prior'
                    local shown `"`r(name)'"'
                }
                replace `parameter' = `"`shown'"' in `s'
            }
        }
    }
    list, noobs abbreviate(16) separator(0)
    restore
end
