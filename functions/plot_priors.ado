*! plot_priors: density curves of one or more priors on shared axes
*
* Each prior is normal(mean, sd) or exponential(rate). With two or more,
* each is labeled on its curve. Colours follow the order given, from the
* scheme fw_scaffold sets. range(lower upper) fixes the x axis, so separate
* graphs compare; without it the axis spans the priors' central 99.8%.
* possible(lower upper) shades the parameter's possible values.
* plot_priors() in the R and Python projects draws the same figure.
*
*   plot_priors normal(0, 1) normal(0, 0.2), xtitle("α") range(-3 3) possible(-1 1)
program define plot_priors
    version 14
    syntax anything(name=priors), ///
        XTItle(string) ///
        [RANGE(numlist min=2 max=2 ascending) ///
        POSsible(numlist min=2 max=2 ascending)]

    * One prior per token: close each prior's parenthesis with a space after it
    local priors = subinstr(subinstr(`"`priors'"', " ", "", .), ")", ") ", .)
    local count : word count `priors'

    * Axis range: given, or the widest central 99.8% of the priors
    if "`range'" != "" {
        gettoken from to : range
        * Round steps, so the axis ends where the range does: 0.5 up to a
        * width of 4, then 1, then 2
        local width = `to' - `from'
        local step = cond(`width' <= 4, 0.5, cond(`width' <= 8, 1, 2))
        local xlabels xlabel(`from'(`step')`to')
    }
    else {
        local from .
        local to .
        foreach prior of local priors {
            prior_parse `prior'
            local from = min(`from', r(from))
            local to = max(`to', r(to))
        }
    }

    * Highest density, for the band and the label boxes
    local peak 0
    foreach prior of local priors {
        prior_parse `prior'
        local peak = max(`peak', r(peak))
    }

    * Labels go at each prior's label_at, or, when a label would overlap one
    * already placed, at the nearest point along its curve where it does not.
    * A label's box is estimated from its length, for a graph about 6 inches
    * wide: 1.6% of the x range per character, and 18% of the y range tall,
    * which leaves room for the gap above the curve. plot_priors() in the R
    * and Python projects places labels the same way.
    local span = `to' - `from'
    local height = 0.18 * `peak'
    local steps 0 0.05 -0.05 0.1 -0.1 0.15 -0.15 0.2 -0.2 0.3 0.4
    * Placed boxes, four numbers each: left, bottom, right, top
    local boxes

    local plots
    local labels
    local names
    local i 0
    foreach prior of local priors {
        prior_parse `prior'
        local ++i
        local name `"`r(name)'"'
        local density `"`r(density)'"'
        local label_at = r(label_at)
        local width = ustrlen(`"`name'"') * 0.016 * `span'
        local spot .
        foreach step of local steps {
            local x = `label_at' + `step' * `span'
            local y = `=ustrregexra(`"`density'"', "\bx\b", "(`x')")'
            local fits = `x' >= `from' & `x' + `width' <= `to' ///
                & `y' > 0.02 * `peak'
            local n : word count `boxes'
            forvalues k = 1(4)`n' {
                local left : word `k' of `boxes'
                local bottom : word `=`k' + 1' of `boxes'
                local right : word `=`k' + 2' of `boxes'
                local top : word `=`k' + 3' of `boxes'
                if `x' < `right' & `x' + `width' > `left' ///
                    & `y' < `top' & `y' + `height' > `bottom' {
                    local fits 0
                }
            }
            if `fits' {
                local spot `x'
                continue, break
            }
        }
        if `spot' == . local spot `label_at'
        local y = `=ustrregexra(`"`density'"', "\bx\b", "(`spot')")'
        local boxes `boxes' `spot' `y' `=`spot' + `width'' `=`y' + `height''
        * pstyle keeps each prior's scheme colour whether or not a band comes first
        local plots `plots' (function y = `density', ///
            range(`from' `to') ///
            pstyle(p`i') ///
            lwidth(medthick) ///
            n(501))
        local labels `labels' text(`y' `spot' "`name'", placement(ne))
        local names `"`names' "`name'""'
    }

    * Title: "A", "A and B", "A, B, and C"
    local title
    forvalues i = 1/`count' {
        local name : word `i' of `names'
        if `i' == 1 local title `"`name'"'
        else if `i' < `count' local title `"`title', `name'"'
        else if `count' == 2 local title `"`title' and `name'"'
        else local title `"`title', and `name'"'
    }
    * One curve needs no label: the title names it
    if `count' == 1 local labels

    * Possible values: a light band behind the curves, as tall as the highest
    local band
    local caption
    if "`possible'" != "" {
        gettoken low high : possible
        local band (function y = 1.05 * `peak', ///
            range(`low' `high') ///
            recast(area) ///
            color(gs14) ///
            lwidth(none))
        local caption ///
            caption("Grey band: possible values.", size(small) position(5))
    }

    twoway `band' `plots', ///
        `labels' ///
        legend(off) ///
        `caption' ///
        title(`"`title'"', position(11) size(medium)) ///
        xtitle(`"`xtitle'"') ///
        `xlabels' ///
        ytitle("Density") ///
        ylabel(, angle(horizontal)) ///
        xsize(6) ///
        ysize(3)
end
