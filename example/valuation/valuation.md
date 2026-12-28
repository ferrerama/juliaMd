---
title: Company valuation
lang: en
---

What is a company worth if it generates growing cash flows for five years?
We discount them with [CorporateValuation.jl](https://github.com/ferrerama/CorporateValuation.jl).

# Cost of capital

```julia
using CorporateValuation
bu = unlever_beta(beta = 1.3, tax = 0.30, E = 500_000, D = 500_000) # a comparable company
bl = relever_beta(beta = bu, tax = 0.30, E = 800_000, D = 200_000)
ke = capm(rf = 0.04, beta = bl, erp = 0.055, crp = 0.02)
w = wacc(ke = ke, kd = 0.06, tax = 0.30, E = 800_000, D = 200_000)
round(w, digits = 4)
```

Shareholders ask for `round(100ke, digits = 2)`{.julia} % and the average cost of capital is `round(100w, digits = 2)`{.julia} %.

# Value

After the fifth year, the cash flow grows 2 % a year forever.

```julia
fcf = [120_000, 135_000, 150_000, 160_000, 170_000]
r = dcf_valuation(fcf; wacc = w, g = 0.02)
equity = equity_value(ev = r.enterprise_value, debt = 200_000, cash = 30_000);
```

```juliarun
using Plots
thousands(v) = replace(string(round(Int, v)), r"(?<=\d)(?=(\d{3})+$)" => ",")
share = round(Int, 100r.pv_terminal / r.enterprise_value)

values = [fcf ./ (1 + w) .^ (1:5); r.pv_terminal] ./ 1000
bar(["Year 1", "Year 2", "Year 3", "Year 4", "Year 5", "Terminal"], values,
    legend = false, ylabel = "Present value (thousands)", size = (640, 300),
    yformatter = thousands, color = [fill(:steelblue, 5); :darkorange], linewidth = 0)
savefig("value.pdf")   # for the PDF
savefig("value.svg")   # for GitHub
```

| | Amount |
|:---|---:|
| Enterprise value | `thousands(r.enterprise_value)`{.julia} |
| Net debt | `thousands(r.enterprise_value - equity)`{.julia} |
| **Equity value** | **`thousands(equity)`{.julia}** |

![Where the value comes from](value.svg){width=80%}

The terminal value is `share`{.julia} % of the total, so the discount rate and the long-term growth deserve the most attention.
