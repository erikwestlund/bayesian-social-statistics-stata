*! recovery_value: one value of recovery results as text, for prose
*
* Returns in r(text) the value of varname in the one row of the data in
* memory that if selects, written with format() (default %5.3f). sign
* writes a + before positive values, as R's sprintf("%+.3f") does, and
* negative values take a minus sign (U+2212). The R and Python notebooks
* write the same values inline.
*
*   recovery_value bias if n == 10 & set == "Flat":recovery_set, sign
program define recovery_value, rclass
    version 14
    syntax varname [if] [, Format(string) SIGN]
    if "`format'" == "" local format %5.3f
    marksample touse, novarlist
    quietly count if `touse'
    if r(N) != 1 {
        display as error "recovery_value: if selects `r(N)' rows, not 1"
        exit 459
    }
    quietly summarize `varlist' if `touse', meanonly
    local value = r(mean)
    local text = strtrim(string(abs(`value'), "`format'"))
    if `value' < 0 & `text' != 0 local text "−`text'"
    else if "`sign'" != "" local text "+`text'"
    return local text "`text'"
    return scalar value = `value'
end
