*! recovery_table: one parameter of recovery results as a table
*
* Lists one row per sample size and one column per prior set, for one
* parameter of the results in memory: value() is a variable of
* simulate_recovery (for one rep) or summarize_recovery, or a string
* variable made from them. Numbers are rounded to digits() decimals.
* caption() is shown above the table. The data in memory are left as they
* were. recovery_table() in the R and Python projects'
* functions/recovery.R and recovery.py does the same.
*
*   recovery_table beta if truth == 0.33, value(error) caption("True slope")
program define recovery_table
    version 14
    syntax name(name=parameter) [if] [in], ///
        [VALue(varname) ///
        DIGits(integer 3) ///
        CAPtion(string)]
    if "`value'" == "" local value error
    marksample touse, novarlist
    preserve
    quietly keep if `touse' & parameter == "`parameter'"
    keep n set `value'
    capture confirm string variable `value'
    if _rc {
        quietly replace `value' = round(`value', 10^-`digits')
        format `value' %9.`digits'f
    }
    quietly levelsof set
    local sets `r(levels)'
    local labels
    foreach s of local sets {
        local labels `labels' `"`: label (set) `s''"'
    }
    rename `value' value_
    quietly reshape wide value_, i(n) j(set)
    local i 0
    foreach s of local sets {
        local name = strtoname(`"`: word `++i' of `labels''"')
        rename value_`s' `name'
        capture confirm string variable `name'
        if !_rc quietly replace `name' = "." if `name' == ""
    }
    sort n
    quietly generate str12 size = strtrim(string(n, "%12.0fc"))
    drop n
    rename size n
    order n
    if `"`caption'"' != "" display as text _n `"`caption'"'
    list, noobs abbreviate(16) separator(0)
    restore
end
