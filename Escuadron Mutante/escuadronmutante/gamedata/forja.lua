-- =====================================================================
-- MaximotOS: LA FORJA (el mismo archivo en todos los juegos Maximot)   (4.0)
-- =====================================================================
-- (idea de Maximo) La DOOMSITA y el COBRE ESPECIAL no solo sirven para comprar: en la FORJA
-- se FABRICAN taladros, armaduras, municion, bloques y objetos (como en los juegos de bloques,
-- pero con el estilo propio de MaximotOS). Cada juego pone sus recetas; la pantalla, el guardado,
-- la animacion del martillo y el sonido del yunque son de este archivo.
--
-- COMO SE PONE EN UN JUEGO (al final de main.lua, despues de LOGROS y ANTES del require("menurapido")):
--
--   MIJUEGO.FJ = require("forja")            -- (en una tabla que ya exista: no gasta locales)
--   MIJUEGO.FJ.iniciar{
--       juego = "excavabot", ancho = 200, alto = 200,      -- la resolucion interna del juego
--       materiales = {                                      -- en el orden en que se muestran arriba
--         {id = "doomsita", nombre = "DOOMSITA", corto = "DOOMSITA", col = {0.7, 0.3, 1},
--          tener = function() return save.doomsita end, gastar = function(n) save.doomsita = save.doomsita - n end},
--         {id = "dinero", nombre = "DINERO", dinero = true, tener = ..., gastar = ...},
--         {id = "cobreesp", nombre = "COBRE ESPECIAL", corto = "COBRE", col = {1, 0.55, 0.45}},  -- sin tener/gastar:
--       },                                                  --   lo guarda la FORJA (F.agregar / F.material)
--       recetas = {
--         {id = "taladro_cobre", nombre = "TALADRO DE COBRE", txt = "CAVA MAS RAPIDO", cat = "TALADROS",
--          costo = {cobreesp = 12, dinero = 20000}, max = 1, icono = function(x, y, nivel) end},
--         {id = "mochila", ..., max = 2, costos = {{cobreesp = 4}, {cobreesp = 8}}},     -- un costo por nivel
--         {id = "dinamita_ds", ..., cat = "MUNICION", costo = {doomsita = 10}, cuantos = 3, max = 9},  -- se gasta
--         {id = "vender", ..., repetir = true},                                          -- se hace las veces que quieras
--         {id = "taladro_ds", ..., requiere = "taladro_cobre"},                          -- primero hay que tener otra
--       },
--       sonarMenu = function() end,          -- (opcional) el sonidito de los menus del juego
--       alFabricar = function(id, nivel) end,-- (opcional) se llama al fabricar (nivel = las veces / el nivel nuevo)
--       alCerrar = function() end,           -- (opcional)
--       fondo = function(t) end,             -- (opcional) un fondo propio; si no, la fragua de la FORJA
--       formatoDinero = function(n) return "1,000" end,   -- (opcional)
--       colores = {amarillo = {...}},         -- (opcional)
--   }
--   MIJUEGO.FJ.enganchar()                  -- se pone solo en love.update / love.draw / teclas / botones / love.quit
--
-- LO QUE SE USA DESDE EL JUEGO:
--   F.pantalla()              abre la FORJA (pestanas: TALADROS, ARMADURAS, MUNICION, BLOQUES, OBJETOS)
--   F.cerrar(), F.estaAbierta()
--   F.nivel(id)               nivel (o veces fabricada) de una receta (0 = nunca)
--   F.tiene(id)               true si ya se fabrico (o si quedan unidades de una que se gasta)
--   F.cantidad(id)            unidades que quedan de una receta que se gasta (cuantos)
--   F.usar(id, n)             gasta n unidades (n = 1 si no se pone); true si alcanzaba
--   F.devolver(id, n)         regresa n unidades (sin pasar del maximo); devuelve cuantas quedan
--   F.agregar(id, n)          suma n a un material que guarda la FORJA (por ejemplo el COBRE ESPECIAL)
--   F.material(id)            cuanto tienes de un material (el del juego o el de la FORJA)
--   F.puede(id)               true / false, "por que no"
--   F.fabricar(id)            fabrica sin abrir la pantalla (para pruebas); true / false, "por que no"
--   F.textoMenu()             "FORJA" o "FORJA !" si ya puedes fabricar algo
--   F.icono(id, x, y)         dibuja el icono de una receta (16x16)
--   F.guardar()               guarda ya (si no, se guarda solo al fabricar, cada 20 s si cambio algo, al cerrar y al salir)
--   F.update(dt), F.dibujar(), F.tecla(k), F.boton(b)   si NO usas F.enganchar()
--
-- CONTROLES: ^v elegir, L1 / R1 o <> cambiar de pestana, A fabricar, B salir (teclado: flechas, Q / E, Z o ENTER, X o ESC)
--
-- ARCHIVO forja.txt (carpeta de guardado del juego): lineas "n=id:nivel", "m=material:cantidad",
-- "c=id:unidades". Si esta roto no truena: lee lo que entiende y guarda una copia en forja-roto.txt
-- =====================================================================
local F = {recetas = {}, porId = {}, niveles = {}, cants = {}, mats = {}, extra = {}, abierta = false,
    t = 0, bloqueo = 0, sucio = false, tGuardar = 0, sel = 1, scroll = 0, tab = 1, rep = {dir = nil, t = 0},
    ultima = {}, anim = nil, msg = nil, version = 1}
local lg = love.graphics
local floor, max, min, sin, cos = math.floor, math.max, math.min, math.sin, math.cos

-- ---------------------------------------------------------------- colores
local COL = {
    fondo = {0.07, 0.07, 0.12}, panel = {0.12, 0.12, 0.2}, oscuro = {0.3, 0.3, 0.4}, negro = {0, 0, 0},
    blanco = {1, 1, 1}, gris = {0.55, 0.55, 0.65}, amarillo = {1, 0.91, 0.23}, verde = {0.23, 0.82, 0.44},
    rojo = {1, 0.23, 0.23}, cian = {0.3, 0.95, 1}, naranja = {1, 0.62, 0.11}, morado = {0.61, 0.36, 1},
    apagado = {0.78, 0.78, 0.86}, fuego = {1, 0.45, 0.12},
}
local function color(c, a) lg.setColor(c[1], c[2], c[3], a or 1) end
local function rect(x, y, w, h) lg.rectangle("fill", x, y, w, h) end

-- ---------------------------------------------------------------- letras pixel 3x5 (las de los juegos Maximot)
local GLIFOS = {
    A={"010","101","111","101","101"}, B={"110","101","110","101","110"}, C={"011","100","100","100","011"},
    D={"110","101","101","101","110"}, E={"111","100","110","100","111"}, F={"111","100","110","100","100"},
    G={"011","100","101","101","011"}, H={"101","101","111","101","101"}, I={"111","010","010","010","111"},
    J={"001","001","001","101","010"}, K={"101","101","110","101","101"}, L={"100","100","100","100","111"},
    M={"10001","11011","10101","10001","10001"}, N={"1001","1101","1011","1001","1001"}, O={"010","101","101","101","010"},
    P={"110","101","110","100","100"}, Q={"010","101","101","110","011"}, R={"110","101","110","101","101"},
    S={"011","100","010","001","110"}, T={"111","010","010","010","010"}, U={"101","101","101","101","111"},
    V={"101","101","101","101","010"}, W={"10001","10001","10101","11011","10001"}, X={"101","101","010","101","101"},
    Y={"101","101","010","010","010"}, Z={"111","001","010","100","111"},
    ["0"]={"111","101","101","101","111"}, ["1"]={"010","110","010","010","111"}, ["2"]={"110","001","010","100","111"},
    ["3"]={"110","001","010","001","110"}, ["4"]={"101","101","111","001","001"}, ["5"]={"111","100","110","001","110"},
    ["6"]={"011","100","111","101","111"}, ["7"]={"111","001","010","010","010"}, ["8"]={"111","101","111","101","111"},
    ["9"]={"111","101","111","001","110"}, ["."]={"000","000","000","000","010"}, ["!"]={"010","010","010","000","010"},
    ["-"]={"000","000","111","000","000"}, [":"]={"000","010","000","010","000"}, ["x"]={"000","101","010","101","000"},
    ["+"]={"000","010","111","010","000"}, ["/"]={"001","001","010","100","100"}, ["%"]={"101","001","010","100","101"},
    [","]={"000","000","000","010","100"}, ["?"]={"110","001","010","000","010"}, [">"]={"100","010","001","010","100"},
    ["<"]={"001","010","100","010","001"}, [" "]={"000","000","000","000","000"}, ["$"]={"011","110","010","011","110"},
    ["^"]={"010","101","000","000","000"}, ["v"]={"000","000","101","101","010"}, ["("]={"01","10","10","10","01"},
    [")"]={"10","01","01","01","10"}, ["'"]={"1","1","0","0","0"},
}
local function glifo(ch) return GLIFOS[ch] or GLIFOS[ch:upper()] or GLIFOS[" "] end
local FUENTE
local anchos, nAnchos = {}, 0
local function ancho(s)
    local w = anchos[s]
    if not w then
        w = 0
        for i = 1, #s do w = w + #glifo(s:sub(i, i))[1] + 1 end
        w = max(0, w - 1)
        nAnchos = nAnchos + 1
        if nAnchos > 400 then anchos, nAnchos = {}, 0 end
        anchos[s] = w
    end
    return w
end
local function hacerFuente()
    local lista = {}
    for code = 32, 126 do lista[#lista + 1] = string.char(code) end
    local w = 1
    for _, ch in ipairs(lista) do w = w + #glifo(ch)[1] + 1 end
    local id = love.image.newImageData(w, 5)
    for y = 0, 4 do id:setPixel(0, y, 1, 0, 1, 1) end
    local x = 1
    for _, ch in ipairs(lista) do
        local g = glifo(ch)
        for f = 1, 5 do for c = 1, #g[1] do
            if g[f]:sub(c, c) == "1" then id:setPixel(x + c - 1, f - 1, 1, 1, 1, 1) end
        end end
        x = x + #g[1]
        for y = 0, 4 do id:setPixel(x, y, 1, 0, 1, 1) end
        x = x + 1
    end
    FUENTE = lg.newImageFont(id, table.concat(lista), 1)
    FUENTE:setFilter("nearest", "nearest")
end
local function texto(s, x, y, col, a, t)
    if col then color(col, a) end
    t = t or 1
    lg.print(s, floor(x), floor(y), 0, t, t)
end
local function textoSombra(s, x, y, col, t)
    t = t or 1
    texto(s, x + t, y + t, COL.negro, 0.8, t)
    texto(s, x, y, col, 1, t)
end

-- ---------------------------------------------------------------- dibujos hechos una vez: yunque y martillo (16x16)
local YUNQUE = {
    "................",
    "................",
    "................",
    "................",
    "OOOOOOOOOOOOOO..",
    "OHHHHHHHHHHHHMO.",
    ".OMMMMMMMMMMMMMO",
    "..OOMMMMMMMMOO..",
    "....OMMMMMMO....",
    "....OMMMMMDO....",
    "...OMMMMMMMDO...",
    "..OMMMMMMMMMDO..",
    "..OHMMMMMMMMDO..",
    "..OOOOOOOOOOOO..",
    "................",
    "................",
}
local MARTILLO = {
    "................",
    "...OOOOOOO......",
    "..OHHHHHHMO.....",
    "..OMMMMMMMO.....",
    "..OMMMMMMDO.....",
    "...OOOWWOOO.....",
    "......WBO.......",
    "......WBO.......",
    "......WBO.......",
    "......WBO.......",
    "......WBO.......",
    "......WBO.......",
    "......WBO.......",
    "......OOO.......",
    "................",
    "................",
}
local IMG, QY, QM
local function hacerDibujos()
    local id = love.image.newImageData(32, 16)
    local pal = {O = {0.06, 0.05, 0.08}, H = {0.85, 0.87, 0.95}, M = {0.5, 0.52, 0.6}, D = {0.3, 0.31, 0.38},
        W = {0.75, 0.5, 0.25}, B = {0.5, 0.3, 0.14}}
    local function sello(dib, ox)
        for y, fila in ipairs(dib) do
            for x = 1, #fila do
                local c = pal[fila:sub(x, x)]
                if c then id:setPixel(ox + x - 1, y - 1, c[1], c[2], c[3], 1) end
            end
        end
    end
    sello(YUNQUE, 0); sello(MARTILLO, 16)
    IMG = lg.newImage(id)
    IMG:setFilter("nearest", "nearest")
    QY = lg.newQuad(0, 0, 16, 16, 32, 16)
    QM = lg.newQuad(16, 0, 16, 16, 32, 16)
end

-- ---------------------------------------------------------------- sonidos (hechos con ondas, originales)
local CLANG, TIC, NOPE
local function hacerSonidos()
    local sr = 22050
    local semilla = 12345
    local function ruido()   -- numeros al azar propios (no cambian los del juego)
        semilla = (semilla * 1103515245 + 12345) % 2147483648
        return semilla / 1073741824 - 1
    end
    -- el yunque: dos golpes metalicos (parciales que no son armonicos) con chispa de ruido
    local n = floor(sr * 0.75)
    local sd = love.sound.newSoundData(n, sr, 16, 1)
    local parc = {{523, 1}, {1373, 0.6}, {2310, 0.45}, {3170, 0.3}, {4120, 0.18}}
    for i = 0, n - 1 do
        local t = i / sr
        local v = 0
        for g = 0, 1 do
            local tt = t - g * 0.22
            if tt >= 0 then
                local amp = (g == 0) and 0.7 or 1
                for k = 1, #parc do
                    local p = parc[k]
                    v = v + math.sin(2 * math.pi * p[1] * (1 + g * 0.02) * tt) * p[2] * math.exp(-tt * (6 + k * 3)) * amp
                end
                if tt < 0.02 then v = v + ruido() * (1 - tt / 0.02) * 0.8 * amp end
            end
        end
        sd:setSample(i, max(-1, min(1, v * 0.16)))
    end
    CLANG = love.audio.newSource(sd, "static")
    local n2 = floor(sr * 0.035)
    local sd2 = love.sound.newSoundData(n2, sr, 16, 1)
    for i = 0, n2 - 1 do sd2:setSample(i, (((i / sr) * 990) % 1 < 0.5 and 0.07 or -0.07) * (1 - i / n2)) end
    TIC = love.audio.newSource(sd2, "static")
    local n3 = floor(sr * 0.16)
    local sd3 = love.sound.newSoundData(n3, sr, 16, 1)
    for i = 0, n3 - 1 do sd3:setSample(i, (((i / sr) * 140) % 1 < 0.5 and 0.09 or -0.09) * (1 - i / n3)) end
    NOPE = love.audio.newSource(sd3, "static")
end
local function sonar(s) if s then s:stop(); s:play() end end
local function sonarTic()
    if F.cfg and F.cfg.sonarMenu then pcall(F.cfg.sonarMenu) else sonar(TIC) end
end

-- ---------------------------------------------------------------- materiales
local MAT, MATL = {}, {}   -- por id y en orden
local function infoMat(id)
    local m = MAT[id]
    if not m then
        m = {id = id, nombre = tostring(id):upper(), corto = tostring(id):upper(), col = COL.gris}
        MAT[id] = m
    end
    return m
end
function F.material(id)
    local m = MAT[id]
    if m and m.tener then
        local ok, v = pcall(m.tener)
        return (ok and tonumber(v)) or 0
    end
    return F.mats[id] or 0
end
local function gastarMat(id, n)
    local m = MAT[id]
    if m and m.gastar then pcall(m.gastar, n)
    else F.mats[id] = max(0, (F.mats[id] or 0) - n) end
end
function F.agregar(id, n)
    if type(id) ~= "string" or not id:match("^[%w_%-]+$") then return 0 end
    n = floor(tonumber(n) or 1)
    F.mats[id] = max(0, min(1e12, (F.mats[id] or 0) + n))
    F.sucio = true
    return F.mats[id]
end
local function formatoDinero(n)
    if F.cfg and F.cfg.formatoDinero then
        local ok, s = pcall(F.cfg.formatoDinero, n)
        if ok and s then return tostring(s) end
    end
    local s = tostring(floor(n))
    local r = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (r:gsub("^,", ""))
end
-- textos de cantidades: se arman solo si cambia el numero
local TXT = {}
local function txtNum(clave, v, dinero)
    local c = TXT[clave]
    if not c then c = {}; TXT[clave] = c end
    if c.v ~= v then c.v = v; c.s = dinero and ("$" .. formatoDinero(v)) or tostring(floor(v)) end
    return c.s
end

-- ---------------------------------------------------------------- recetas
local CATS = {"TALADROS", "ARMADURAS", "MUNICION", "BLOQUES", "OBJETOS"}
local TABS = {}          -- las pestanas que tienen recetas: {nombre, lista}
local function costoDe(r, nivel)
    if r.costos and r.costos[nivel] then return r.costos[nivel], r.ordenes[nivel] end
    return r.costo, r.orden
end
local function ordenar(costo)
    local o = {}
    for k, v in pairs(costo or {}) do
        if type(k) == "string" and tonumber(v) and tonumber(v) > 0 then o[#o + 1] = k end
    end
    table.sort(o, function(a, b)
        local ia, ib = (MAT[a] and MAT[a].orden) or 99, (MAT[b] and MAT[b].orden) or 99
        if ia ~= ib then return ia < ib end
        return a < b
    end)
    return o
end
function F.nivel(id) return F.niveles[id] or 0 end
function F.cantidad(id) return F.cants[id] or 0 end
function F.tiene(id)
    local r = F.porId[id]
    if r and r.cuantos then return (F.cants[id] or 0) > 0 end
    return (F.niveles[id] or 0) > 0
end
function F.usar(id, n)
    n = n or 1
    local c = F.cants[id] or 0
    if c < n then return false end
    F.cants[id] = c - n
    F.sucio = true
    return true
end
function F.devolver(id, n)   -- regresa unidades (por ejemplo un bloque que quitaste); no pasa del maximo
    local r = F.porId[id]
    if not r or not r.cuantos then return 0 end
    F.cants[id] = min(r.max, (F.cants[id] or 0) + (n or 1))
    F.sucio = true
    return F.cants[id]
end
local function lleno(r)
    if r.repetir then return false end
    if r.cuantos then return (F.cants[r.id] or 0) + r.cuantos > r.max end
    return (F.niveles[r.id] or 0) >= r.max
end
function F.puede(id)
    local r = F.porId[id]
    if not r then return false, "NO EXISTE" end
    if r.requiere and F.nivel(r.requiere) < 1 then
        local q = F.porId[r.requiere]
        return false, "PRIMERO HAZ: " .. (q and q.nombre or r.requiere), "requiere"
    end
    if lleno(r) then return false, r.cuantos and "YA TIENES EL MAXIMO" or "YA LO TIENES", "lleno" end
    local costo, orden = costoDe(r, (F.niveles[id] or 0) + 1)
    for k = 1, #orden do
        local m = orden[k]
        if F.material(m) < costo[m] then return false, "TE FALTA " .. infoMat(m).nombre, "falta" end
    end
    return true
end
local function verificar()   -- (despues de fabricar) se revisa si hay algo que se pueda hacer para el "FORJA !"
    F.hayAlgo = false
    for _, r in ipairs(F.recetas) do
        -- if F.puede(r.id) then F.hayAlgo = true; return end   (antes)
        -- (4.0b) las de VENDER o CAMBIAR (repetir) no cuentan: si no, "FORJA !" salia casi siempre
        if not r.repetir and F.puede(r.id) then F.hayAlgo = true; return end
    end
end
function F.fabricar(id)
    local ok, porque = F.puede(id)
    if not ok then return false, porque end
    local r = F.porId[id]
    local nv = (F.niveles[id] or 0) + 1
    local costo, orden = costoDe(r, nv)
    for k = 1, #orden do gastarMat(orden[k], costo[orden[k]]) end
    if r.repetir then F.niveles[id] = nv
    else F.niveles[id] = min(r.cuantos and 1e9 or r.max, nv) end
    if r.cuantos then F.cants[id] = min(r.max, (F.cants[id] or 0) + r.cuantos) end
    F.fabricadas = (F.fabricadas or 0) + 1
    if F.cfg.alFabricar then
        local okc, err = pcall(F.cfg.alFabricar, id, F.niveles[id])
        if not okc then print("FORJA: error en alFabricar: " .. tostring(err)) end
    end
    F.guardar()
    verificar()
    return true
end
function F.textoMenu()
    local tt = love.timer.getTime()
    if not F.tMenu or tt - F.tMenu > 0.5 then F.tMenu = tt; verificar() end
    return F.hayAlgo and "FORJA !" or "FORJA"
end

-- ---------------------------------------------------------------- guardar y cargar (robusto)
local ARCHIVO, ROTO = "forja.txt", "forja-roto.txt"
local function numero(v)
    v = tonumber(v)
    if not v or v ~= v then return nil end
    return max(0, min(1e12, floor(v)))
end
local function cargar()
    if not love.filesystem.getInfo(ARCHIVO) then return false end
    local ok, txt = pcall(love.filesystem.read, ARCHIVO)
    if not ok or type(txt) ~= "string" then return true end
    local entendi = 0
    for linea in txt:gmatch("[^\r\n]+") do
        local tipo, k, v = linea:match("^([nmc])=([%w_%-]+):(%-?[%d%.]+)%s*$")
        if tipo and numero(v) then
            entendi = entendi + 1
            if tipo == "m" then F.mats[k] = numero(v)
            elseif F.porId[k] then
                local r = F.porId[k]
                if tipo == "n" then F.niveles[k] = r.repetir and numero(v) or min(r.cuantos and 1e9 or r.max, numero(v))
                else F.cants[k] = min(r.max, numero(v)) end
            else F.extra[#F.extra + 1] = linea end   -- de otra version: se conserva
        elseif linea:match("^version=") or linea:match("^juego=") or linea:match("^%-%-") or linea:match("^f=") then
            entendi = entendi + 1
            local f = linea:match("^f=(%d+)")
            if f then F.fabricadas = numero(f) end
        end
    end
    if entendi == 0 and #txt > 0 then pcall(love.filesystem.write, ROTO, txt) end
    return true
end
function F.guardar()
    if not F.listo then return end
    local p = {"-- FORJA de MaximotOS", "version=" .. F.version, "juego=" .. (F.cfg.juego or ""), "f=" .. (F.fabricadas or 0)}
    for _, r in ipairs(F.recetas) do
        if (F.niveles[r.id] or 0) > 0 then p[#p + 1] = "n=" .. r.id .. ":" .. string.format("%d", F.niveles[r.id]) end
        if (F.cants[r.id] or 0) > 0 then p[#p + 1] = "c=" .. r.id .. ":" .. string.format("%d", F.cants[r.id]) end
    end
    local ks = {}
    for k in pairs(F.mats) do ks[#ks + 1] = k end
    table.sort(ks)
    for _, k in ipairs(ks) do p[#p + 1] = "m=" .. k .. ":" .. string.format("%d", F.mats[k]) end
    for _, e in ipairs(F.extra) do p[#p + 1] = e end
    pcall(love.filesystem.write, ARCHIVO, table.concat(p, "\n") .. "\n")
    F.sucio, F.tGuardar = false, 0
end

-- ---------------------------------------------------------------- canvas del tamano del juego
local AN, AL, U = 200, 200, 1
local BA, BB = 200, 200
local function blit()
    local w, h = lg.getDimensions()
    local e = min(w / AN, h / AL)
    local ox, oy = floor((w - AN * e) / 2), floor((h - AL * e) / 2)
    lg.setColor(1, 1, 1, 1)
    lg.setBlendMode("alpha", "premultiplied")
    if e - floor(e) > 0.01 and e < 6 then
        local k = math.ceil(e)
        if not F.grande or F.k ~= k then
            if F.grande then F.grande:release() end
            F.grande = lg.newCanvas(AN * k, AL * k)
            F.grande:setFilter("linear", "linear")
            F.k = k
        end
        lg.setCanvas(F.grande)
        lg.clear(0, 0, 0, 0)
        lg.draw(F.lienzo, 0, 0, 0, k, k)
        lg.setCanvas()
        lg.draw(F.grande, ox, oy, 0, e / k, e / k)
    else
        lg.draw(F.lienzo, ox, oy, 0, e, e)
    end
    lg.setBlendMode("alpha")
end
local function panel(x, y, w, h, borde, fondo, a)
    color(fondo or COL.panel, a or 0.94)
    rect(x + 1, y + 1, w - 2, h - 2)
    color(borde or COL.oscuro)
    rect(x + 1, y, w - 2, 1); rect(x + 1, y + h - 1, w - 2, 1)
    rect(x, y + 1, 1, h - 2); rect(x + w - 1, y + 1, 1, h - 2)
end
local function gema(x, y, c)
    lg.setColor(c[1] * 0.45, c[2] * 0.45, c[3] * 0.45, 1); rect(x, y, 5, 5)
    color(c); rect(x, y, 4, 4)
    lg.setColor(1, 1, 1, 0.7); rect(x + 1, y + 1, 1, 1)
end

-- iconos por defecto (si la receta no trae el suyo)
local function iconoBase(r, x, y)
    local c = r.col or COL.naranja
    if r.cat == "TALADROS" then
        color(c); lg.polygon("fill", x + 3, y + 4, x + 13, y + 4, x + 8, y + 15)
        lg.setColor(1, 1, 1, 0.5); lg.line(x + 5, y + 6, x + 11, y + 6)
        color(COL.oscuro); rect(x + 5, y + 1, 6, 3)
    elseif r.cat == "ARMADURAS" then
        color(c); lg.polygon("fill", x + 2, y + 2, x + 14, y + 2, x + 13, y + 10, x + 8, y + 15, x + 3, y + 10)
        lg.setColor(1, 1, 1, 0.45); rect(x + 4, y + 4, 2, 5)
    elseif r.cat == "MUNICION" then
        color(c); rect(x + 4, y + 5, 8, 9)
        color(COL.amarillo); rect(x + 7, y + 2, 2, 3)
        lg.setColor(1, 1, 1, 0.5); rect(x + 5, y + 6, 1, 6)
    elseif r.cat == "BLOQUES" then
        color(c); rect(x + 2, y + 2, 12, 12)
        lg.setColor(0, 0, 0, 0.3); rect(x + 2, y + 8, 12, 1); rect(x + 8, y + 2, 1, 6)
        lg.setColor(1, 1, 1, 0.35); rect(x + 2, y + 2, 12, 1)
    else
        color(c); lg.circle("fill", x + 8, y + 8, 6, 12)
        lg.setColor(1, 1, 1, 0.5); rect(x + 5, y + 5, 2, 2)
    end
end
function F.icono(id, x, y)
    local r = F.porId[id]
    if not r then return end
    if r.icono then
        local ok = pcall(r.icono, x, y, F.niveles[id] or 0)
        if ok then return end
    end
    iconoBase(r, x, y)
end

-- ---------------------------------------------------------------- la pantalla de la FORJA
local FILA, LISTA_Y = 22, 47
local function filasVisibles() return max(1, floor((BB - 34 - LISTA_Y) / (FILA + 2))) end
local function listaTab() local t = TABS[F.tab]; return t and t.lista or {} end
local function mover(d)
    local l = listaTab()
    local n = #l
    if n == 0 then return end
    local s = (F.sel - 1 + d) % n + 1
    if s ~= F.sel then F.sel = s; sonarTic() end
    local vis = filasVisibles()
    if F.sel < F.scroll + 1 then F.scroll = F.sel - 1 end
    if F.sel > F.scroll + vis then F.scroll = F.sel - vis end
end
local function cambiarTab(d)
    if #TABS < 2 then return end
    F.tab = (F.tab - 1 + d) % #TABS + 1
    F.sel, F.scroll = 1, 0
    sonarTic()
end
local function fondoBase(t)
    -- la fragua: franjas calientes, carbones al fondo y chispas que suben (sin tablas en cada cuadro)
    for k = 0, 9 do
        local f = k / 9
        lg.setColor(0.06 + 0.12 * f, 0.04 + 0.03 * f, 0.07 + 0.02 * f, 1)
        rect(0, floor(k * BB / 10), BA, math.ceil(BB / 10) + 1)
    end
    for k = 0, 12 do
        local x = k * BA / 12
        local a = 0.25 + 0.15 * sin(t * 2.3 + k * 1.7)
        lg.setColor(1, 0.35, 0.08, a); lg.circle("fill", x, BB + 2, 10 + 3 * sin(t * 1.7 + k), 10)
    end
    for k = 1, 26 do
        local vel = 14 + (k * 7) % 19
        local y = BB - ((t * vel + k * 37) % (BB + 10))
        local x = (k * 47 + sin(t * 1.3 + k) * 6) % BA
        local a = min(1, (y / BB) * 1.4)
        lg.setColor(1, 0.55 + 0.3 * ((k % 3) / 2), 0.15, a * 0.8)
        rect(floor(x), floor(y), 1, 1)
    end
end
local function dibujarCosto(r, x, y, pudo)
    local costo, orden = costoDe(r, (F.niveles[r.id] or 0) + 1)
    for k = 1, #orden do
        local id = orden[k]
        local m = infoMat(id)
        local v = costo[id]
        local alcanza = F.material(id) >= v
        local s
        if m.dinero then s = txtNum("c$" .. r.id .. k, v, true)
        else gema(x, y, m.col); x = x + 6; s = txtNum("c" .. r.id .. k, v) end
        texto(s, x, y, (alcanza and pudo ~= false) and COL.verde or COL.gris)
        x = x + ancho(s) + 6
    end
end
local function estadoReceta(r)
    if r.repetir then return "", COL.gris end
    if r.cuantos then
        return txtNum("t" .. r.id, F.cants[r.id] or 0) .. "/" .. r.max, ((F.cants[r.id] or 0) > 0) and COL.cian or COL.gris
    end
    local nv = F.niveles[r.id] or 0
    if r.max > 1 then return "NV " .. nv .. "/" .. r.max, (nv >= r.max) and COL.cian or COL.gris end
    return (nv >= 1) and "HECHO" or "", COL.cian
end
local function dibujarPantalla()
    local t = F.t
    -- titulo con el yunque y el martillo
    local tt = "FORJA"
    local tw = ancho(tt) * 2
    local tx = floor((BA - tw) / 2)
    textoSombra(tt, tx, 4, COL.naranja, 2)
    lg.setColor(1, 1, 1, 1)
    lg.draw(IMG, QY, tx - 20, 0)
    lg.draw(IMG, QM, tx + tw + 12, 8, sin(t * 4) * 0.4 - 0.2, 1, 1, 8, 13)
    -- lo que tienes (materiales)
    panel(4, 18, BA - 8, 11, COL.oscuro, COL.panel, 0.9)
    local x = 8
    for k = 1, #MATL do
        local m = MATL[k]
        local v = F.material(m.id)
        if m.dinero then
            local s = txtNum("m" .. m.id, v, true)
            texto(s, x, 21, COL.amarillo); x = x + ancho(s) + 8
        else
            gema(x, 21, m.col); x = x + 7
            texto(m.corto, x, 21, COL.gris); x = x + ancho(m.corto) + 3
            local s = txtNum("m" .. m.id, v)
            texto(s, x, 21, COL.blanco); x = x + ancho(s) + 8
        end
    end
    -- pestanas
    local total = 0
    for k = 1, #TABS do total = total + TABS[k].w + 2 end
    if total <= BA - 8 then
        x = floor((BA - total) / 2)
        for k = 1, #TABS do
            local tb = TABS[k]
            local sel = k == F.tab
            panel(x, 32, tb.w, 11, sel and COL.naranja or COL.oscuro, sel and COL.oscuro or COL.panel, 0.95)
            texto(tb.nombre, x + 4, 35, sel and COL.amarillo or COL.gris)
            x = x + tb.w + 2
        end
    else
        local tb = TABS[F.tab]
        if tb then
            x = floor((BA - tb.w) / 2)
            panel(x, 32, tb.w, 11, COL.naranja, COL.oscuro, 0.95)
            texto(tb.nombre, x + 4, 35, COL.amarillo)
            texto("<", x - 8, 35, COL.amarillo); texto(">", x + tb.w + 5, 35, COL.amarillo)
        end
    end
    -- la lista
    local lista = listaTab()
    local vis = filasVisibles()
    local lx, lw = 10, BA - 26
    local parpa = floor(t * 4) % 2
    for k = 1, vis do
        local i = F.scroll + k
        local r = lista[i]
        if not r then break end
        local y = LISTA_Y + (k - 1) * (FILA + 2)
        local sel = (i == F.sel)
        local puede, _, porque = F.puede(r.id)
        local bloq = porque == "requiere"
        panel(lx, y, lw, FILA, sel and COL.amarillo or (puede and COL.naranja or COL.oscuro), sel and COL.oscuro or COL.panel, 0.93)
        if sel then
            texto(">", lx - 5 + parpa, y + 8, COL.amarillo)
            texto("<", lx + lw + 2 - parpa, y + 8, COL.amarillo)
        end
        lg.push()
        F.icono(r.id, lx + 3, y + 3)
        lg.pop()
        if bloq then lg.setColor(0, 0, 0, 0.55); rect(lx + 3, y + 3, 16, 16) end
        texto(r.nombre, lx + 22, y + 4, bloq and COL.gris or (sel and COL.amarillo or COL.blanco))
        if r.cuantos then texto("x" .. r.cuantos, lx + 22 + ancho(r.nombre) + 3, y + 4, COL.naranja) end
        local s, cs = estadoReceta(r)
        if s ~= "" then texto(s, lx + lw - 4 - ancho(s), y + 4, cs) end
        if porque == "lleno" then texto(r.cuantos and "LLENO" or "LO TIENES", lx + 22, y + 13, COL.cian)
        else dibujarCosto(r, lx + 22, y + 13, not bloq) end
    end
    if #lista > vis then
        local sx, sy, sh = BA - 11, LISTA_Y, vis * (FILA + 2) - 2
        color(COL.negro, 0.6); rect(sx, sy, 3, sh)
        local th = max(6, floor(sh * vis / #lista))
        local ty = sy + floor((sh - th) * F.scroll / (#lista - vis))
        color(COL.naranja); rect(sx, ty, 3, th)
    end
    -- abajo: lo que hace la receta elegida (o el mensaje de lo que paso)
    local r = lista[F.sel]
    panel(6, BB - 33, BA - 12, 19, COL.oscuro, COL.panel, 0.95)
    if F.msg and F.msg.t > 0 then
        local w = ancho(F.msg.txt)
        texto(F.msg.txt, floor((BA - w) / 2), BB - 27, F.msg.col)
    elseif r then
        texto(r.txt, 10, BB - 30, COL.cian)
        local ok, porque = F.puede(r.id)
        if ok then texto("A: FABRICAR", 10, BB - 22, (parpa == 0) and COL.verde or COL.amarillo)
        else texto(porque, 10, BB - 22, COL.rojo) end
    end
    -- botones
    local partes = F.BOTONES
    local tot = 0
    for k, b in ipairs(partes) do tot = tot + ancho(b[1]) + 4 + 3 + ancho(b[2]) + ((k > 1) and 9 or 0) end
    x = floor((BA - tot) / 2)
    local y = BB - 11
    for k, b in ipairs(partes) do
        if k > 1 then x = x + 9 end
        local wb = ancho(b[1]) + 4
        local cb = b[3]
        lg.setColor(cb[1] * 0.45, cb[2] * 0.45, cb[3] * 0.45); rect(x, y + 1, wb, 8)
        color(cb); rect(x, y, wb, 8)
        texto(b[1], x + 2, y + 2, COL.fondo)
        x = x + wb + 3
        texto(b[2], x, y + 2, COL.blanco)
        x = x + ancho(b[2])
    end
    -- la animacion del martillo y las chispas al fabricar
    local an = F.anim
    if an then
        local p = an.t / 0.8
        local cx, cy = floor(BA / 2), floor(BB / 2) - 6
        lg.setColor(0, 0, 0, 0.55 * (1 - max(0, p - 0.8) * 5)); rect(0, 0, BA, BB)
        panel(cx - 40, cy - 26, 80, 54, COL.naranja, COL.panel, 0.97)
        lg.setColor(1, 1, 1, 1)
        lg.draw(IMG, QY, cx - 16, cy - 2, 0, 2, 2)
        -- el objeto encima del yunque
        F.icono(an.id, cx - 8, cy - 6)
        -- el martillo: sube y golpea dos veces
        local g = (an.t % 0.4) / 0.4
        local ang = (g < 0.6) and (-1.3 + g / 0.6 * 1.6) or (0.3 - (g - 0.6) / 0.4 * 1.6)
        lg.setColor(1, 1, 1, 1)
        lg.draw(IMG, QM, cx + 16, cy - 2, ang, 1.5, 1.5, 8, 13)
        -- chispas al pegar
        local tg = an.t % 0.4
        if tg < 0.2 then
            for k = 0, 7 do
                local a = k * 0.785 + an.t * 2
                local rr = 3 + tg * 90
                lg.setColor(1, 0.75 + 0.25 * (k % 2), 0.2, 1 - tg / 0.2)
                rect(floor(cx + cos(a) * rr), floor(cy + 2 + sin(a) * rr * 0.6), 1, 1)
            end
        end
        local s = an.nombre
        textoSombra(s, floor((BA - ancho(s)) / 2), cy + 20, COL.amarillo)
    end
end

-- ---------------------------------------------------------------- dibujar (al final de love.draw: encima de todo)
function F.dibujar()
    if not F.listo or not F.abierta then return end
    lg.push("all")
    lg.origin(); lg.setScissor(); lg.setShader(); lg.setBlendMode("alpha")
    lg.setCanvas(F.lienzo)
    lg.clear(0, 0, 0, 1)
    lg.setFont(FUENTE)
    local ok = false
    if F.cfg.fondo then ok = pcall(F.cfg.fondo, F.t) end
    lg.origin(); lg.setScissor(); lg.setShader(); lg.setBlendMode("alpha"); lg.setFont(FUENTE)
    lg.scale(U, U)
    if not ok then fondoBase(F.t) else color(COL.negro, 0.55); rect(0, 0, BA, BB) end
    dibujarPantalla()
    lg.setCanvas()
    lg.origin()
    lg.clear(0, 0, 0, 1)
    blit()
    lg.pop()
end

-- ---------------------------------------------------------------- update
local function direccionApretada()
    local d
    for _, js in ipairs(love.joystick.getJoysticks()) do
        if js:isGamepad() then
            local ay = js:getGamepadAxis("lefty")
            if js:isGamepadDown("dpup") or ay < -0.6 then d = "arriba"
            elseif js:isGamepadDown("dpdown") or ay > 0.6 then d = "abajo" end
        end
    end
    if love.keyboard.isDown("up", "w") then d = "arriba" elseif love.keyboard.isDown("down", "s") then d = "abajo" end
    return d
end
function F.update(dt)
    if not F.listo then return end
    dt = min(dt, 0.1)
    if F.sucio then
        F.tGuardar = F.tGuardar + dt
        if F.tGuardar > 20 then F.guardar() end
    end
    if F.bloqueo > 0 then F.bloqueo = F.bloqueo - dt end
    if not F.abierta then return end
    F.t = F.t + dt
    if F.anim then
        F.anim.t = F.anim.t + dt
        if F.anim.t >= 0.8 then F.anim = nil end
    end
    if F.msg then F.msg.t = F.msg.t - dt; if F.msg.t <= 0 then F.msg = nil end end
    local d = direccionApretada()
    local R = F.rep
    if d ~= R.dir then R.dir = d; R.t = 0.35
    elseif d then
        R.t = R.t - dt
        if R.t <= 0 then R.t = 0.09; mover(d == "arriba" and -1 or 1) end
    end
end

-- ---------------------------------------------------------------- abrir, cerrar y botones
function F.pantalla()
    if not F.listo then return end
    F.abierta, F.t = true, 0
    if F.sel > #listaTab() then F.sel, F.scroll = 1, 0 end
    F.bloqueo = 0.2
    F.rep.dir = direccionApretada()
    F.anim, F.msg = nil, nil
    sonarTic()
end
function F.cerrar()
    if not F.abierta then return end
    F.abierta = false
    F.bloqueo = 0.25
    F.anim = nil
    if F.sucio then F.guardar() end
    sonarTic()
    if F.cfg.alCerrar then pcall(F.cfg.alCerrar) end
end
function F.estaAbierta() return F.abierta end
local function fabricarElegida()
    local r = listaTab()[F.sel]
    if not r or F.anim then return end
    local ok, porque = F.fabricar(r.id)
    if ok then
        F.anim = {t = 0, id = r.id, nombre = r.nombre}
        F.msg = {txt = "HECHO: " .. r.nombre .. "!", col = COL.verde, t = 2.2}
        sonar(CLANG)
    else
        F.msg = {txt = porque or "NO SE PUEDE", col = COL.rojo, t = 1.6}
        sonar(NOPE)
    end
end
local function accion(a, origen)
    local tt = love.timer.getTime()
    local u = F.ultima[a]
    if u and u.o ~= origen and tt - u.t < 0.15 then return end
    if not u then u = {}; F.ultima[a] = u end
    u.o, u.t = origen, tt
    if F.bloqueo > 0 then return end
    if a == "arriba" then mover(-1); F.rep.dir = "arriba"; F.rep.t = 0.35
    elseif a == "abajo" then mover(1); F.rep.dir = "abajo"; F.rep.t = 0.35
    elseif a == "izq" then cambiarTab(-1)
    elseif a == "der" then cambiarTab(1)
    elseif a == "a" then fabricarElegida()
    elseif a == "b" then F.cerrar() end
end
local TECLA = {up = "arriba", w = "arriba", down = "abajo", s = "abajo", left = "izq", a = "izq", right = "der", d = "der",
    q = "izq", e = "der", x = "b", escape = "b", backspace = "b", z = "a", space = "a", ["return"] = "a", kpenter = "a"}
local BOTON = {dpup = "arriba", dpdown = "abajo", dpleft = "izq", dpright = "der", leftshoulder = "izq", rightshoulder = "der",
    a = "a", start = "a", b = "b", back = "b"}
function F.tecla(k)
    if not F.abierta then return F.bloqueo > 0 and (TECLA[k] ~= nil) end
    if TECLA[k] then accion(TECLA[k], "tecla") end
    return true
end
function F.boton(b)
    if not F.abierta then return F.bloqueo > 0 and (BOTON[b] ~= nil) end
    if BOTON[b] then accion(BOTON[b], "mando") end
    return true
end

-- ---------------------------------------------------------------- iniciar
local function corta(s, n) s = tostring(s or ""):upper(); if #s > n then s = s:sub(1, n) end return s end
function F.iniciar(cfg)
    if F.listo then return F end
    F.cfg = cfg or {}
    for k, v in pairs(F.cfg.colores or {}) do COL[k] = v end
    AN, AL = F.cfg.ancho or 200, F.cfg.alto or 200
    U = max(1, floor(min(AN, AL) / 200))
    BA, BB = floor(AN / U), floor(AL / U)
    -- materiales
    for k, m in ipairs(F.cfg.materiales or {}) do
        if type(m) == "table" and type(m.id) == "string" and not MAT[m.id] then
            m.nombre = corta(m.nombre or m.id, 22)
            m.corto = corta(m.corto or m.nombre, 10)
            m.col = m.col or COL.gris
            m.orden = k
            MAT[m.id] = m
            MATL[#MATL + 1] = m
        end
    end
    -- recetas
    F.recetas, F.porId = {}, {}
    for _, r in ipairs(F.cfg.recetas or {}) do
        if type(r) == "table" and type(r.id) == "string" and r.id:match("^[%w_%-]+$") and not F.porId[r.id] then
            r.nombre = corta(r.nombre or r.id, 22)
            r.txt = corta(r.txt, 34)
            r.cat = corta(r.cat or "OBJETOS", 10)
            r.max = max(1, floor(tonumber(r.max) or 1))
            if r.cuantos then r.cuantos = max(1, floor(tonumber(r.cuantos) or 1)); r.max = max(r.max, r.cuantos) end
            r.costo = r.costo or {}
            r.orden = ordenar(r.costo)
            for id in pairs(r.costo) do infoMat(id) end
            if r.costos then
                r.ordenes = {}
                for n, c in ipairs(r.costos) do r.ordenes[n] = ordenar(c); for id in pairs(c) do infoMat(id) end end
            end
            F.recetas[#F.recetas + 1] = r
            F.porId[r.id] = r
        end
    end
    -- pestanas (solo las que tienen recetas; primero las conocidas en su orden)
    TABS = {}
    local vistas = {}
    local function tab(nombre)
        if vistas[nombre] then return end
        local l = {}
        for _, r in ipairs(F.recetas) do if r.cat == nombre then l[#l + 1] = r end end
        if #l > 0 then TABS[#TABS + 1] = {nombre = nombre, lista = l, w = ancho(nombre) + 8} end
        vistas[nombre] = true
    end
    for _, c in ipairs(CATS) do tab(c) end
    for _, r in ipairs(F.recetas) do tab(r.cat) end
    F.BOTONES = {{"A", "FABRICAR", COL.verde}, {"B", "SALIR", COL.rojo}, {"L1R1", "TIPO", COL.gris}}
    hacerFuente()
    hacerDibujos()
    local ok = pcall(hacerSonidos)
    if not ok then CLANG, TIC, NOPE = nil, nil, nil end
    F.lienzo = lg.newCanvas(AN, AL)
    F.lienzo:setFilter("nearest", "nearest")
    F.listo = true
    F.nuevo = not cargar()
    verificar()
    F.guardar()
    return F
end

-- ---------------------------------------------------------------- enganchar solo (update, draw, teclas, botones y salir)
function F.enganchar()
    local j = {update = love.update, draw = love.draw, keypressed = love.keypressed, gamepadpressed = love.gamepadpressed, quit = love.quit}
    F.juego = j
    love.update = function(dt)
        if F.abierta then F.update(dt); return end
        if j.update then j.update(dt) end
        F.update(dt)
    end
    love.draw = function()
        if F.abierta then F.dibujar(); return end
        if j.draw then j.draw() end
    end
    love.keypressed = function(k, ...)
        if F.tecla(k) then return end
        if j.keypressed then return j.keypressed(k, ...) end
    end
    love.gamepadpressed = function(js, b, ...)
        if F.boton(b) then return end
        if j.gamepadpressed then return j.gamepadpressed(js, b, ...) end
    end
    love.quit = function(...)
        if F.listo then F.guardar() end
        if j.quit then return j.quit(...) end
    end
    if love.handlers then
        for _, n in ipairs({"keypressed", "gamepadpressed"}) do
            love.handlers[n] = function(...) if love[n] then return love[n](...) end end
        end
    end
    return F
end

return F
