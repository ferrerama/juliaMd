-- juliamd: Markdown with Julia code -> PDF
--   texlua juliamd.lua report.md        (bin/juliamd and bin/juliamd.cmd call it)
-- 1. pandoc turns report.md into build/report.tex (defaults.yaml: filter, template, citations)
-- 2. latexmk compiles it with LuaLaTeX; juliatex (engine/) runs the Julia code
-- report.pdf ends up next to report.md.

local here = arg[0]:gsub("\\", "/"):match("^(.*)/") or "."
if not (here:match("^%a:") or here:match("^/")) then
  here = lfs.currentdir():gsub("\\", "/") .. "/" .. here
end

local function fail(msg)
  io.stderr:write("juliamd: " .. msg .. "\n")
  os.exit(1)
end

local function read(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local s = f:read("*a")
  f:close()
  return s
end

local function run(cmd)
  local r = os.execute(cmd)
  return r == true or r == 0
end

local file = arg[1] and arg[1]:gsub("\\", "/")
if not file or #arg > 1 or file:match("^%-") then
  fail("usage: juliamd report.md")
end
local folder, name = file:match("^(.*)/([^/]+)$")
name = (name or file):match("^(.+)%.md$")
if not name then fail("not a .md file: " .. file) end
if not lfs.isfile(file) then fail("file not found: " .. file) end
if name:find("[^%w._-]") then
  fail("use only letters, digits, '.', '_' and '-' in the file name: " .. name .. ".md")
end
if not lfs.isfile(here .. "/../engine/juliatex/juliatex.sty") then
  fail("engine/ is empty; run: git submodule update --init")
end
if folder and not lfs.chdir(folder == "" and "/" or folder) then
  fail("cannot enter the folder " .. folder)
end
lfs.mkdir("build")

local start = os.gettimeofday()
local pandoc = os.getenv("JULIAMD_PANDOC")
pandoc = pandoc and ('"' .. pandoc .. '"') or "pandoc"
local cmd = string.format('%s "%s.md" -d "%s/defaults.yaml" -o "build/%s.tex"',
  pandoc, name, here, name)
-- cmd.exe drops the outer quotes of a command that starts with one
if os.type == "windows" and cmd:sub(1, 1) == '"' then cmd = '"' .. cmd .. '"' end
if not run(cmd) then fail("pandoc failed (is it installed and on the PATH?)") end

local sep = os.type == "windows" and ";" or ":"
os.setenv("TEXINPUTS", here .. "/../engine/juliatex" .. sep .. (os.getenv("TEXINPUTS") or ""))
local ok = run(string.format('latexmk -norc -lualatex -shell-escape -interaction=nonstopmode'
  .. ' -file-line-error -auxdir=build -outdir=. "build/%s.tex" > "build/%s.latexmk.txt" 2>&1',
  name, name))

if not ok then
  local shown = 0
  for line in (read("build/" .. name .. ".log") or ""):gmatch("[^\r\n]+") do
    if (line:match("^! ") or line:match("^%S+%.%a+:%d+: ")) and shown < 10 then
      io.stderr:write(line .. "\n")
      shown = shown + 1
    end
  end
  fail("LaTeX failed; see build/" .. name .. ".log and build/" .. name .. ".latexmk.txt")
end

-- Julia errors do not stop the PDF (they are shown in red inside it): tell them here too
local errors = 0
if (read("build/" .. name .. ".tex") or ""):find("\\usepackage{juliatex}", 1, true) then
  local dir = ".juliatex/" .. name
  local n = 0
  for _ in (read(dir .. "/kinds") or ""):gmatch("[^\n]+") do
    n = n + 1
    local base = string.format("%s/%03d", dir, n)
    if (read(base .. ".status") or ""):match("^error") then
      errors = errors + 1
      io.stderr:write("juliamd: Julia error in this code:\n" .. (read(base .. ".jl") or "")
        .. (read(base .. ".out") or "") .. "\n")
    end
  end
end
-- TeX drops the characters its font lacks and only says so in the log
local missing, seen = {}, {}
for c in (read("build/" .. name .. ".log") or ""):gmatch("Missing character: There is no (%S+)") do
  if not seen[c] then seen[c] = true; missing[#missing + 1] = c end
end
print(string.format("%s.pdf written in %.1f s", name, os.gettimeofday() - start))
if #missing > 0 then
  io.stderr:write("juliamd: characters missing from the PDF (no glyph in the font): "
    .. table.concat(missing, " ") .. "\n")
end
if errors > 0 then fail(errors .. " Julia error(s), shown in red in the PDF") end
