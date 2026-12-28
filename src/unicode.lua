-- juliamd: Greek letters and symbols in the Julia code and its output (β, α₁, ≤, │)
-- The template loads it. listings misplaces characters from U+0100 on, so it is given a copy
-- of the file with stand-ins from U+0080 to U+00FF that the text does not use, and its
-- "literate" option draws the original. Julia always runs the original code.

juliamd = {}

-- Fonts that complete Latin Modern: DejaVu Sans Mono (TeX or system), Consolas on Windows
local fonts = {}
for _, f in ipairs({ kpse.find_file("DejaVuSansMono.ttf", "truetype fonts") or "",
  "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf",
  (os.getenv("WINDIR") or ""):gsub("\\", "/") .. "/Fonts/consola.ttf" }) do
  if lfs.isfile(f) then fonts[#fonts + 1] = "[" .. f .. "]:mode=node;" end
end
fonts[#fonts + 1] = "[latinmodern-math.otf]:mode=node;"
luaotfload.add_fallback("juliamdmono", fonts)

local function read(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local s = f:read("*a")
  f:close()
  return s
end

-- Prints command[literate=...]{file or its copy}rest
function juliamd.show(command, file, rest)
  local options = ""
  local s = read(file)
  if s and s:find("[\xC4-\xF4]") and utf8.len(s) then
    local used, standin, literate, next = {}, {}, {}, 0x80
    for _, c in utf8.codes(s) do used[c] = true end
    local copy = s:gsub(utf8.charpattern, function(ch)
      if utf8.codepoint(ch) < 0x100 then return nil end
      if not standin[ch] then
        while used[next] do next = next + 1 end
        if next > 0xFF then return nil end -- more than 128 different ones
        standin[ch] = utf8.char(next)
        next = next + 1
        literate[#literate + 1] = "{" .. standin[ch] .. "}{{" .. ch .. "}}1"
      end
      return standin[ch]
    end)
    if #literate > 0 then
      file = file:gsub("%.(%a+)$", "-shown.%1")
      if read(file) ~= copy then
        local f = assert(io.open(file, "wb"))
        f:write(copy)
        f:close()
      end
      options = "literate=" .. table.concat(literate, " ")
    end
  end
  tex.sprint(command .. "[" .. options .. "]{" .. file .. "}" .. rest)
end
