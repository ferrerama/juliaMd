---
title: Cooling of a glass piece
lang: en
numbersections: true
bibliography: references.bib
---

# Data

A glass piece leaves the oven at 600 °C and cools in a room at 25 °C (made-up data, for the example).

```juliarun
t = [0, 5, 10, 15, 20, 30]            # minutes
T = [600, 371, 239, 150, 104, 52]     # °C
Ta = 25
```

| Time (min) | Temperature (°C) |
|-----------:|-----------------:|
|          0 |              600 |
|          5 |              371 |
|         10 |              239 |
|         15 |              150 |
|         20 |              104 |
|         30 |               52 |

# Model

Newton's law of cooling [@newton1701] says that the temperature decays towards that of the room:

$$T(t) = T_a + (T_0 - T_a)\, e^{-k t}$$

Taking logarithms, $k$ is the slope of a line through the origin, found by least squares:

```julia
y = log.((T[1] - Ta) ./ (T .- Ta))
k = sum(t .* y) / sum(t .^ 2)
```

# Result

With $k =$ `round(k, digits = 4)`{.julia} min$^{-1}$, the model is at most `round(maximum(abs.(T .- (Ta .+ (T[1] - Ta) .* exp.(-k .* t)))), digits = 1)`{.julia} °C away from the data.

```juliarun
using Plots
scatter(t, T, label = "Data", xlabel = "Time (min)", ylabel = "Temperature (°C)")
plot!(x -> Ta + (T[1] - Ta) * exp(-k * x), 0, 30, lw = 2, label = "Model")
savefig("curve.pdf")   # for the PDF
savefig("curve.svg")   # for GitHub
```

![Measured temperature and model](curve.svg){width=70%}

# References
