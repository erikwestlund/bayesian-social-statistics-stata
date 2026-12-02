---
name: code-style
description: Use before writing or editing any Stata code in this project (.ado helpers, do-files, notebooks) and before showing Stata code in a post. Lines fit in 80 characters; a command that does not fit is broken with ///, one option per line. Check with do tools/check_style.do.
---

# Code style

Code should make it easy to see what is going on. Erik's rule, in every
project in the series (R, Python, Stata) and in code shown in posts:

- Lines fit in 80 characters.
- A command that fits on one line stays on one line.
- A command that does not fit is broken with ` ///`, one argument or option
  per line, with continuation lines indented 4 spaces past the command.
  Never put two options on one continuation line.

```stata
local intercept_priors normal(0, 0.2) normal(0, 0.5) normal(0, 1)

plot_priors `intercept_priors', ///
    xtitle("α, expected adult SES at family SES = 0 (SD)") ///
    range(-3 3)
```

## Checker

Stata has no formatter, so the layout is kept by hand.

- `do tools/check_style.do` lists every code line longer than 80 characters
  (as `./path:line`) and stops with an error if there are any. Run it before
  committing.
- It skips comment lines, the webdoc text between `/***` and `***/`, and the
  third-party code under `ado/`.
- Do not split a string to make a line fit. A single option that is still
  too long, such as a URL, stays on its own line.

When rewrapping existing code, change only the layout: the tokens must be
identical once `///` and whitespace are removed.

## Code in posts

Code shown in a post matches the notebook exactly, formatted the same way.
See the R and Python projects' `code-style` skills for their tabs.
