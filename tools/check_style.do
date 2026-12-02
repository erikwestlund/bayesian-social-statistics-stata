* check_style.do: list Stata code lines longer than 80 characters
*
* Run from the project folder:
*   do tools/check_style.do
*
* Stata has no formatter, so the style is kept by hand: break a command that
* does not fit in 80 characters with ///, one option per line, and indent the
* continuation lines 4 spaces. Comment lines and the webdoc text between /***
* and ***/ are not checked. Third-party code under ado/ is skipped.

capture program drop check_style_file
program define check_style_file, rclass
    * Count the code lines in one file longer than 80 characters
    args path
    tempname lines
    local text 0
    local number 0
    local found 0
    file open `lines' using `"`path'"', read text
    file read `lines' line
    while r(eof) == 0 {
        local ++number
        local trimmed = strtrim(`"`macval(line)'"')
        if substr(`"`macval(trimmed)'"', 1, 4) == "/***" local text 1
        local code = !`text' & substr(`"`macval(trimmed)'"', 1, 1) != "*" ///
            & substr(`"`macval(trimmed)'"', 1, 2) != "//"
        if `code' & ustrlen(`"`macval(line)'"') > 80 {
            display as text `"`path':`number'"'
            local ++found
        }
        if strpos(`"`macval(trimmed)'"', "***/") local text 0
        file read `lines' line
    }
    file close `lines'
    return scalar found = `found'
end

capture program drop check_style_folder
program define check_style_folder, rclass
    * Check every .do and .ado file in a folder and the folders under it
    args folder
    local found 0
    foreach type in do ado {
        local files : dir `"`folder'"' files "*.`type'"
        foreach file of local files {
            check_style_file `"`folder'/`file'"'
            local found = `found' + r(found)
        }
    }
    local folders : dir `"`folder'"' dirs "*"
    foreach sub of local folders {
        if !inlist(`"`folder'/`sub'"', ///
            "./ado", "./outputs", "./inputs", "./shared") ///
            & substr(`"`sub'"', 1, 1) != "." {
            check_style_folder `"`folder'/`sub'"'
            local found = `found' + r(found)
        }
    }
    return scalar found = `found'
end

check_style_folder .
local found = r(found)
if `found' {
    display as error "`found' lines are longer than 80 characters."
    exit 459
}
display as text "All Stata code lines fit in 80 characters."
