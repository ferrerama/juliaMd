# juliaMd: Markdown with Julia to PDF

[![CI](https://github.com/ferrerama/juliaMd/actions/workflows/CI.yml/badge.svg)](https://github.com/ferrerama/juliaMd/actions/workflows/CI.yml)
[![License: PolyForm Noncommercial](https://img.shields.io/badge/License-PolyForm%20Noncommercial-orange.svg)](LICENSE)
[![Julia](https://img.shields.io/badge/Julia-1.10%2B-9558B2?logo=julia)](https://julialang.org)

Write a report in Markdown, with Julia code inside, and get a PDF typeset by LaTeX.
You do not need to know LaTeX, but if you do, you can use it anywhere in the document.

**Examples:**

- A company valuation with [CorporateValuation.jl](https://github.com/ferrerama/CorporateValuation.jl): [`valuation.md`](example/valuation/valuation.md) → [`valuation.pdf`](example/valuation/valuation.pdf)
- A fit to data, with a citation: [`cooling.md`](example/cooling.md) → [`cooling.pdf`](example/cooling.pdf)

````markdown
---
title: Cooling of a glass piece
bibliography: references.bib
---

```julia
k = sum(t .* y) / sum(t .^ 2)
```

With $k =$ `round(k, digits = 4)`{.julia}, following @newton1701:

![Measured temperature and model](curve.svg){width=70%}
````

```sh
juliamd cooling.md      # writes cooling.pdf
```

## What you can write

| In the `.md` | In the PDF |
|---|---|
| ` ```julia ` | the code and its output below it |
| ` ```juliarun ` | nothing: it only runs (data, `savefig`...) |
| `` `expr`{.julia} `` | the value of `expr`, inside the text |
| `![title](x.svg)` | the `x.pdf` saved by Julia: GitHub shows the `.svg`, LaTeX needs the `.pdf`, so save both |
| `$...$`, `$$...$$`, ` ```math ` | formulas |
| `@key`, `[@key]` | citations, in APA 7 unless the YAML says another `csl:` |
| raw LaTeX | goes through untouched |

Everything else is [pandoc Markdown](https://pandoc.org/MANUAL.html#pandocs-markdown).
The YAML accepts `title`, `author`, `date`, `lang`, `abstract`, `toc`, `numbersections`, `geometry`, `fontsize`, `documentclass`, `header-includes`...

- All the code shares one Julia session, in document order.
- If the code did not change, Julia does not run again. If block *k* changes, only blocks *k* onwards run.
- A Julia error is shown in red in the PDF and in the terminal, and the rest of the document is still made.

## Installation

You need these programs on the `PATH`:

| | Windows | Linux |
|---|---|---|
| LuaLaTeX and latexmk | [TinyTeX](https://yihui.org/tinytex/) or TeX Live | TinyTeX or TeX Live |
| [pandoc](https://pandoc.org) ≥ 3 | `winget install --id JohnMacFarlane.Pandoc` | [release](https://github.com/jgm/pandoc/releases) or your distribution's |
| Julia ≥ 1.10 | `winget install --id JuliaLang.Juliaup` | `curl -fsSL https://install.julialang.org \| sh` |

With TinyTeX, also:

```sh
tlmgr install latexmk listings float lm-math dejavu
```

For a document in another language (`lang: es`), add its babel package (`babel-spanish`).

```sh
git clone --recurse-submodules https://github.com/ferrerama/juliaMd
cd juliaMd
julia --project=example -e "using Pkg; Pkg.instantiate()"   # only for the example
bin/juliamd example/cooling.md
```

The valuation has its own environment, `example/valuation`. CorporateValuation.jl is not in the General registry: Julia 1.11+ finds it by itself, and on 1.10 you add it first with `Pkg.add(url = "https://github.com/ferrerama/CorporateValuation.jl", rev = "v0.2.0")`.

On Windows, `bin\juliamd example\cooling.md`. Add `bin` to the `PATH` to use `juliamd` from any folder.

Your own document runs in the environment of the nearest `Project.toml` (its folder or above), or in the one that the `JULIATEX_PROJECT` variable points to.

> [!WARNING]
> The code in the document runs with your user's permissions, and LaTeX is allowed to launch programs (`-shell-escape`).
> Only compile documents you trust.

## How it works

pandoc turns the `.md` into LaTeX and [juliaTex](https://github.com/ferrerama/juliaTex), included in `engine/`, runs the Julia code while LuaLaTeX compiles.
If you prefer to write the `.tex` yourself, use juliaTex directly.
Intermediate files are kept in `build/` and `.juliatex/`, next to the document.

## License

Free to use, study and modify for any noncommercial purpose (personal use, research, teaching, nonprofits, government). Selling it, or using it in a commercial product or service, is not allowed without a separate license from the author. See the [PolyForm Noncommercial License 1.0.0](LICENSE).
The APA citation style has [its own license](THIRD_PARTY_NOTICE.md).
