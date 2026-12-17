-- Guardar partidas: 3 ranuras en love.filesystem (tabla Lua serializada + copia .bak)
local Sav = {}
PA.Sav = Sav

local function ser(v, sangria)
    local t = type(v)
    if t == "number" then
        if v ~= v or v == math.huge or v == -math.huge then return "0" end
        return string.format("%.17g", v)
    elseif t == "boolean" then return tostring(v)
    elseif t == "string" then return string.format("%q", v)
    elseif t == "table" then
        local partes = {}
        local claves = {}
        for k in pairs(v) do claves[#claves + 1] = k end
        table.sort(claves, function(a, b) return tostring(a) < tostring(b) end)
        for _, k in ipairs(claves) do
            local val = v[k]
            local tv = type(val)
            if tv == "number" or tv == "boolean" or tv == "string" or tv == "table" then
                local kk
                if type(k) == "number" then kk = "[" .. k .. "]"
                else kk = "[" .. string.format("%q", tostring(k)) .. "]" end
                partes[#partes + 1] = kk .. "=" .. ser(val)
            end
        end
        return "{" .. table.concat(partes, ",") .. "}"
    end
    return "nil"
end
Sav.ser = ser

local function nombre(i) return "ranura" .. i .. ".lua" end

local function leer(archivo)
    if not love.filesystem.getInfo(archivo) then return nil end
    local txt = love.filesystem.read(archivo)
    if not txt then return nil end
    local f = loadstring and loadstring(txt) or load(txt)
    if not f then return nil end
    if setfenv then setfenv(f, {}) end
    local ok, r = pcall(f)
    if ok and type(r) == "table" then return r end
    return nil
end

function Sav.guardar()
    if not PA.save or not PA.ranura then return false end
    if PA.Juego and PA.Juego.guardarPos and PA.estado == "juego" then PA.Juego.guardarPos() end
    local txt = "return " .. ser(PA.save)
    local arch = nombre(PA.ranura)
    if love.filesystem.getInfo(arch) then
        local viejo = love.filesystem.read(arch)
        if viejo then love.filesystem.write(arch .. ".bak", viejo) end
    end
    local ok = love.filesystem.write(arch, txt)
    return ok
end

-- rellenar campos que falten (partidas viejas)
local function completar(s)
    local base = PA.Juego.saveNueva()
    for k, v in pairs(base) do
        if s[k] == nil then s[k] = v end
    end
    return s
end

function Sav.cargar(i)
    local s = leer(nombre(i)) or leer(nombre(i) .. ".bak")
    if not s then return false end
    PA.save = completar(s)
    PA.ranura = i
    return true
end

function Sav.info(i)
    local s = leer(nombre(i)) or leer(nombre(i) .. ".bak")
    if not s then return nil end
    local n = 0
    for k = 1, 5 do if s.cristales and s.cristales["d" .. k] then n = n + 1 end end
    return {vidaMax = s.vidaMax or 3, gemas = s.gemas or 0, tiempo = s.tiempo or 0, cristales = n, completado = s.completado}
end

function Sav.borrar(i)
    love.filesystem.remove(nombre(i))
    love.filesystem.remove(nombre(i) .. ".bak")
end

-- opciones generales (musica / sonido)
function Sav.guardarOpciones(o)
    love.filesystem.write("opciones.lua", "return " .. ser(o))
end
function Sav.cargarOpciones()
    return leer("opciones.lua") or {musica = true, sonido = true}
end

return Sav
