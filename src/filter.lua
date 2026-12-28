-- juliamd: pandoc filter that hands the Julia code of a .md to juliatex
--   ```julia         -> juliacode: the code and its output below it
--   ```juliarun      -> juliarun: only runs it (data, savefig, ...)
--   `expr`{.julia}   -> \juliav{expr}: the value inside the text
--   ![title](x.svg)  -> the x.pdf saved by Julia (GitHub shows the .svg, LaTeX needs the .pdf)
--   ```math, $`x`$   -> formulas, as on GitHub ($...$ and $$...$$ work too)
-- Raw LaTeX goes through untouched.

local here = PANDOC_SCRIPT_FILE:match("^(.*)[/\\]") or "."
local environments = { julia = "juliacode", juliarun = "juliarun" }
local code = {} -- every block, to know which figures savefig writes
local julia = false

local function block(cb)
  local class = cb.classes[1]
  if class == "math" then return pandoc.Para({ pandoc.Math("DisplayMath", cb.text) }) end
  local env = environments[class]
  if not env then return nil end
  julia = true
  code[#code + 1] = cb.text
  return pandoc.RawBlock("latex",
    "\\begin{" .. env .. "}\n" .. cb.text .. "\n\\end{" .. env .. "}")
end

local function value(c)
  if c.classes[1] ~= "julia" then return nil end
  julia = true
  return pandoc.RawInline("latex", "\\juliav{" .. c.text .. "}")
end

local function math(m)
  local t = m.text:match("^`(.*)`$")
  if t then m.text = t; return m end
end

-- x.svg -> x.pdf if it exists or a block mentions it (Julia writes it when compiling)
local function source(src)
  local pdf = src:match("^(.*)%.svg$")
  if not pdf then return src end
  pdf = pdf .. ".pdf"
  local f = io.open(pdf, "rb")
  if f then f:close(); return pdf end
  return table.concat(code, "\n"):find('"' .. pdf .. '"', 1, true) and pdf or src
end

-- 80% -> 0.8\linewidth
local function length(v)
  local p = v:match("^([%d.]+)%%$")
  return p and string.format("%.4g\\linewidth", tonumber(p) / 100) or v
end

local function image(img)
  img.src = source(img.src)
  if not julia then return img end
  local options = {}
  for _, k in ipairs({ "width", "height" }) do
    if img.attributes[k] then options[#options + 1] = k .. "=" .. length(img.attributes[k]) end
  end
  if img.attributes.height then options[#options + 1] = "keepaspectratio" end
  return pandoc.RawInline("latex",
    "\\juliagraphics[" .. table.concat(options, ",") .. "]{" .. img.src .. "}")
end

-- x₀, 10⁻⁴ in the text: LaTeX fonts lack most of these digits, so they become 0 lowered/raised
local digits = { ["₋"] = { "Subscript", "−" }, ["⁻"] = { "Superscript", "−" } }
for i, c in ipairs({ "₀", "₁", "₂", "₃", "₄", "₅", "₆", "₇", "₈", "₉" }) do
  digits[c] = { "Subscript", tostring(i - 1) }
end
for i, c in ipairs({ "⁰", "¹", "²", "³", "⁴", "⁵", "⁶", "⁷", "⁸", "⁹" }) do
  digits[c] = { "Superscript", tostring(i - 1) }
end

local function sub_super(s)
  local out, plain, found = pandoc.Inlines({}), "", false
  for c in s.text:gmatch(utf8.charpattern) do
    local d = digits[c]
    if d then
      found = true
      if plain ~= "" then out:insert(pandoc.Str(plain)); plain = "" end
      local last = out[#out]
      if last and last.t == d[1] then
        last.content[1].text = last.content[1].text .. d[2]
      else
        out:insert(pandoc[d[1]]({ pandoc.Str(d[2]) }))
      end
    else
      plain = plain .. c
    end
  end
  if not found then return nil end
  if plain ~= "" then out:insert(pandoc.Str(plain)) end
  return out
end

-- Greek or symbols in the text (β, ≤): Latin Modern Roman lacks them
local function needs_fallback(s)
  if not s:find("[\128-\255]") then return false end
  for _, c in utf8.codes(s) do
    if (c >= 0x370 and c <= 0x3FF) or (c >= 0x2190 and c <= 0x22FF) then
      return true
    end
  end
  return false
end

function Pandoc(doc)
  doc = doc:walk({ Str = sub_super })
  local meta = doc.meta
  -- LaTeX already speaks American English: babel only for other languages
  local lang = meta.lang and pandoc.utils.stringify(meta.lang)
  if lang and lang ~= "en" and lang ~= "en-US" then meta.babel = true end
  if meta.bibliography and not meta.csl then meta.csl = here .. "/../third_party/apa.csl" end
  if meta["link-citations"] == nil then meta["link-citations"] = true end
  doc:walk({ Str = function(s)
    if needs_fallback(s.text) then meta["font-fallback"] = true end
  end })
  doc = doc:walk({ CodeBlock = block, Code = value, Math = math })
  -- Afterwards: an image may come before the code that creates it
  doc = doc:walk({ Image = image })
  meta.julia = julia
  if julia then
    -- Raw: a path may have characters that LaTeX would escape
    local folder = pandoc.path.normalize(here):gsub("\\", "/")
    meta["juliamd-folder"] = pandoc.RawInline("latex", folder)
  end
  doc.meta = meta
  return doc
end
