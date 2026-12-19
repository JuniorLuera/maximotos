-- =====================================================================
-- MaximotOS: LOGROS (el mismo archivo en todos los juegos Maximot)   (logros)
-- =====================================================================
-- (idea de Maximo) Logros como los de las consolas: al ganar uno sale un cartel abajo con
-- "LOGRO DESBLOQUEADO", el nombre y sus PUNTOS MAXIMOT (PM). Hay una pantalla de LOGROS con
-- el total de PM, los ganados y los que faltan. El estilo es propio de MaximotOS.
--
-- COMO SE PONE EN UN JUEGO (al final de main.lua, ANTES del require("menurapido")):
--
--   MIJUEGO.LG = require("logros")          -- (en una tabla que ya exista: no gasta locales)
--   MIJUEGO.LG.iniciar{
--       juego = "excavabot",                -- nombre corto (va en logros-resumen.txt)
--       ancho = 200, alto = 200,            -- la resolucion interna del juego (su canvas)
--       lista = {
--         {id = "primer_hoyo", nombre = "PRIMER HOYO", txt = "CAVA TU PRIMER BLOQUE", pts = 10},
--         {id = "cavar_500", nombre = "TOPO", txt = "CAVA 500 BLOQUES", pts = 25, cuenta = "cavar", meta = 500},
--         {id = "secreto1", nombre = "...", txt = "...", pts = 100, secreto = true},
--         -- icono = function(x, y, ganado) ... end  (opcional: dibuja 16x16 en x, y)
--       },
--       fondo = function(t) ... end,         -- (opcional) dibuja el fondo animado del juego en la pantalla de LOGROS
--       actualizarFondo = function(dt) end,  -- (opcional) para que el fondo se mueva mientras esta abierta
--       revisar = function() ... end,        -- (opcional) cada 0.5 s: aqui el juego revisa sus contadores
--       sonarMenu = function() ... end,      -- (opcional) el sonidito de los menus del juego
--       colores = {amarillo = {1, 0.9, 0.2}, ...},   -- (opcional) para que combine con el juego
--   }
--   MIJUEGO.LG.enganchar()                  -- se pone solo en love.update / love.draw / teclas / botones / love.quit
--
-- LO QUE SE USA DESDE EL JUEGO:
--   L.ganar(id)                -> true si es nuevo: lo guarda y sale el cartel (una sola vez)
--   L.progreso(id, n, meta)    -> logros de contar con un numero que ya lleva el juego (gana al llegar a meta)
--   L.sumar(cuenta, n)         -> suma n a un contador propio de LOGROS (se guarda solo) y revisa sus metas
--   L.tiene(id), L.cuenta(nombre), L.puntos() -> pmGanados, pmTotales, nGanados, nTotal
--   L.pantalla()               -> abre la pantalla de LOGROS (lista con scroll, total PM, % completado)
--   L.cerrar(), L.estaAbierta()
--   L.textoMenu()              -> "LOGROS  120 PM" (para la opcion del menu; se arma solo si cambia)
--   L.update(dt), L.dibujar()  -> si NO usas L.enganchar(): llamalos tu (L.dibujar al final de love.draw,
--                                 despues de soltar el canvas: va encima de todo). L.dibujarCartel = L.dibujar
--   L.tecla(k), L.boton(b)     -> si NO usas L.enganchar(): devuelven true si la pantalla se comio el boton
--   L.guardar()                -> guarda ya (si no, se guarda solo al ganar, cada 45 s si cambio algo, al cerrar la pantalla y al salir)
--
-- ARCHIVOS (en la carpeta de guardado del juego):
--   logros.txt          lo ganado y los contadores. Si esta roto o es de otra version no truena:
--                       lee lo que entiende y guarda una copia del roto en logros-roto.txt
--   logros-resumen.txt  "juego,pm_ganados,pm_totales,ganados/total" (para que MaximotOS sume todos)
--
-- RENDIMIENTO: el cartel y la pantalla se dibujan en un canvas del tamano del juego (se hace una vez);
-- si no hay cartel ni pantalla, L.dibujar no hace nada. Textos, iconos y sonido se preparan al iniciar.
-- =====================================================================
local L = {lista = {}, porId = {}, ganados = {}, cuentas = {}, prog = {}, extra = {}, cola = {},
    cartel = nil, abierta = false, t = 0, tRev = 0, tGuardar = 0, sucio = false, bloqueo = 0,
    sel = 1, scroll = 0, rep = {dir = nil, t = 0}, ultima = {}, version = 1}
local lg = love.graphics
local floor, max, min = math.floor, math.max, math.min

-- ---------------------------------------------------------------- colores (los de los menus Maximot)
local COL = {
    fondo = {0.07, 0.07, 0.12}, panel = {0.12, 0.12, 0.2}, oscuro = {0.3, 0.3, 0.4}, negro = {0, 0, 0},
    blanco = {1, 1, 1}, gris = {0.55, 0.55, 0.65}, amarillo = {1, 0.91, 0.23}, verde = {0.23, 0.82, 0.44},
    rojo = {1, 0.23, 0.23}, cian = {0.3, 0.95, 1}, naranja = {1, 0.62, 0.11}, morado = {0.61, 0.36, 1},
    apagado = {0.78, 0.78, 0.86},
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

-- ---------------------------------------------------------------- iconos (trofeo de 16x16 hecho con letras, una sola vez)
local TROFEO = {
    "...OOOOOOOOOO...",
    ".OOOWHMMMMMDOOO.",
    "O..OHHMMMMMDO..O",
    "O..OHMMMMMMDO..O",
    ".O.OHMMMMMMDO.O.",
    "..OOHMMMMMMDOO..",
    "....OHMMMMDO....",
    ".....OHMMDO.....",
    "......OMDO......",
    "......OMDO......",
    ".....OHMMDO.....",
    "....OOOOOOOO....",
    "....OBBBBBBO....",
    "...OBBBBBBBBO...",
    "...OOOOOOOOOO...",
    "................",
}
local CANDADO = {".OOO.", "O...O", "O...O", "OOOOO", "OMHMO", "OMOMO", "OMMMO", "OOOOO"}
local PALOMITA = {"......O", ".....OO", "O...OO.", "OO.OO..", ".OOO...", "..O...."}
local TIERS = {   -- bronce, plata, oro, maximot (cristal) y bloqueado
    {M = {0.8, 0.5, 0.25}, H = {1, 0.76, 0.5}, D = {0.5, 0.28, 0.12}},
    {M = {0.74, 0.77, 0.85}, H = {0.95, 0.97, 1}, D = {0.42, 0.45, 0.55}},
    {M = {1, 0.8, 0.15}, H = {1, 0.95, 0.55}, D = {0.7, 0.45, 0.05}},
    {M = {0.3, 0.9, 1}, H = {0.85, 1, 1}, D = {0.2, 0.42, 0.85}},
    {M = {0.24, 0.24, 0.31}, H = {0.33, 0.33, 0.41}, D = {0.17, 0.17, 0.23}, B = {0.14, 0.14, 0.19}, W = {0.38, 0.38, 0.46}},
}
local ICONOS, Q = nil, {}
local function tierDe(pts) if pts <= 10 then return 1 elseif pts <= 25 then return 2 elseif pts <= 50 then return 3 end return 4 end
local function hacerIconos()
    local id = love.image.newImageData(16 * 5 + 8 + 8, 16)
    local function sello(dib, ox, oy, pal)
        for y, fila in ipairs(dib) do
            for x = 1, #fila do
                local c = pal[fila:sub(x, x)]
                if c then id:setPixel(ox + x - 1, oy + y - 1, c[1], c[2], c[3], c[4] or 1) end
            end
        end
    end
    for k, t in ipairs(TIERS) do
        local pal = {O = {0.08, 0.06, 0.1}, W = t.W or {1, 1, 1}, H = t.H, M = t.M, D = t.D, B = t.B or {0.38, 0.24, 0.16}}
        sello(TROFEO, (k - 1) * 16, 0, pal)
        Q[k] = lg.newQuad((k - 1) * 16, 0, 16, 16, id:getWidth(), 16)
    end
    sello(CANDADO, 80, 0, {O = {0.08, 0.06, 0.1}, M = {0.75, 0.75, 0.82}, H = {1, 1, 1}})
    Q.candado = lg.newQuad(80, 0, 5, 8, id:getWidth(), 16)
    sello(PALOMITA, 88, 0, {O = {0.3, 1, 0.5}})
    Q.palomita = lg.newQuad(88, 0, 7, 6, id:getWidth(), 16)
    ICONOS = lg.newImage(id)
    ICONOS:setFilter("nearest", "nearest")
end

-- ---------------------------------------------------------------- sonidos (hechos con ondas, originales)
local DING, TIC
local function hacerSonidos()
    local sr = 22050
    local n = floor(sr * 1.1)
    local sd = love.sound.newSoundData(n, sr, 16, 1)
    local notas = {{0, 1046.5}, {0.075, 1568}, {0.15, 2093}}   -- tin-tin-tiiin (do, sol, do)
    for i = 0, n - 1 do
        local t = i / sr
        local v = 0
        for _, nt in ipairs(notas) do
            local tt = t - nt[1]
            if tt >= 0 then
                local f = nt[2]
                local env = math.exp(-tt * ((nt[1] > 0.1) and 3.2 or 9)) * min(1, tt / 0.004)
                v = v + (math.sin(2 * math.pi * f * tt) + 0.3 * math.sin(4 * math.pi * f * tt) + 0.12 * math.sin(2 * math.pi * f * 3.01 * tt)) * env
            end
        end
        sd:setSample(i, max(-1, min(1, v * 0.17)))
    end
    DING = love.audio.newSource(sd, "static")
    local n2 = floor(sr * 0.035)
    local sd2 = love.sound.newSoundData(n2, sr, 16, 1)
    for i = 0, n2 - 1 do sd2:setSample(i, (((i / sr) * 990) % 1 < 0.5 and 0.07 or -0.07) * (1 - i / n2)) end
    TIC = love.audio.newSource(sd2, "static")
end
local function sonarDing() if DING then DING:stop(); DING:play() end end
local function sonarTic()
    if L.cfg and L.cfg.sonarMenu then pcall(L.cfg.sonarMenu) elseif TIC then TIC:stop(); TIC:play() end
end

-- ---------------------------------------------------------------- guardar y cargar (robusto)
local ARCHIVO, ROTO, RESUMEN = "logros.txt", "logros-roto.txt", "logros-resumen.txt"
local function numero(v)
    v = tonumber(v)
    if not v or v ~= v then return nil end
    return max(0, min(1e15, floor(v)))
end
local function cargar()
    if not love.filesystem.getInfo(ARCHIVO) then return false end
    local ok, txt = pcall(love.filesystem.read, ARCHIVO)
    if not ok or type(txt) ~= "string" then return true end
    local entendi = 0
    for linea in txt:gmatch("[^\r\n]+") do
        local id = linea:match("^g=([%w_%-]+)%s*$")
        if id then
            entendi = entendi + 1
            if L.porId[id] then L.ganados[id] = true else L.extra[#L.extra + 1] = linea end   -- de otra version: se conserva
        else
            local k, v = linea:match("^c=([%w_%-]+):(%-?[%d%.]+)%s*$")
            if k and numero(v) then L.cuentas[k] = numero(v); entendi = entendi + 1
            else
                local p, pv = linea:match("^p=([%w_%-]+):(%-?[%d%.]+)%s*$")
                if p and numero(pv) then
                    entendi = entendi + 1
                    if L.porId[p] then L.prog[p] = numero(pv) end
                elseif linea:match("^version=") or linea:match("^juego=") or linea:match("^%-%-") then entendi = entendi + 1
                end
            end
        end
    end
    if entendi == 0 and #txt > 0 then pcall(love.filesystem.write, ROTO, txt) end   -- roto: se guarda una copia
    return true
end
function L.guardar()
    local p = {"-- LOGROS de MaximotOS (PUNTOS MAXIMOT)", "version=" .. L.version, "juego=" .. (L.cfg.juego or "")}
    for _, l in ipairs(L.lista) do if L.ganados[l.id] then p[#p + 1] = "g=" .. l.id end end
    for _, e in ipairs(L.extra) do p[#p + 1] = e end
    local ks = {}
    for k in pairs(L.cuentas) do ks[#ks + 1] = k end
    table.sort(ks)
    for _, k in ipairs(ks) do p[#p + 1] = "c=" .. k .. ":" .. string.format("%d", L.cuentas[k]) end
    for _, l in ipairs(L.lista) do
        local v = L.prog[l.id]
        if v and not L.ganados[l.id] then p[#p + 1] = "p=" .. l.id .. ":" .. string.format("%d", v) end
    end
    pcall(love.filesystem.write, ARCHIVO, table.concat(p, "\n") .. "\n")
    local pg, pt, ng, nt = L.puntos()
    pcall(love.filesystem.write, RESUMEN, "juego,pm_ganados,pm_totales,ganados/total\n" ..
        (L.cfg.juego or "juego") .. "," .. pg .. "," .. pt .. "," .. ng .. "/" .. nt .. "\n")
    L.sucio, L.tGuardar = false, 0
end

-- ---------------------------------------------------------------- puntos y textos (se arman solo si cambian)
local PUNTOS = {pg = 0, pt = 0, ng = 0, nt = 0, listo = false}
local function recalcular()
    local pg, pt, ng = 0, 0, 0
    for _, l in ipairs(L.lista) do
        pt = pt + l.pts
        if L.ganados[l.id] then pg = pg + l.pts; ng = ng + 1 end
    end
    PUNTOS.pg, PUNTOS.pt, PUNTOS.ng, PUNTOS.nt, PUNTOS.listo = pg, pt, ng, #L.lista, true
    PUNTOS.menu = "LOGROS  " .. pg .. " PM"
    PUNTOS.total = pg .. " / " .. pt .. " PM"
    PUNTOS.pct = floor(ng / max(1, #L.lista) * 100 + 0.0001)
    PUNTOS.txtPct = PUNTOS.pct .. "%"
    PUNTOS.txtGan = "GANADOS " .. ng .. " DE " .. #L.lista
end
function L.puntos()
    if not PUNTOS.listo then recalcular() end
    return PUNTOS.pg, PUNTOS.pt, PUNTOS.ng, PUNTOS.nt
end
function L.textoMenu() if not PUNTOS.listo then recalcular() end return PUNTOS.menu end
function L.tiene(id) return L.ganados[id] == true end
function L.cuenta(nombre) return L.cuentas[nombre] or 0 end
function L.estaAbierta() return L.abierta end

-- ---------------------------------------------------------------- ganar
function L.ganar(id)
    local l = L.porId[id]
    if not l or L.ganados[id] then return false end
    L.ganados[id] = true
    L.prog[id] = nil
    recalcular()
    L.cola[#L.cola + 1] = l
    L.guardar()
    return true
end
function L.progreso(id, n, meta)
    local l = L.porId[id]
    if not l or L.ganados[id] then return end
    n = tonumber(n) or 0
    meta = meta or l.meta or 1
    if n >= meta then L.ganar(id); return end
    if (L.prog[id] or 0) ~= n then L.prog[id] = n; L.sucio = true end
end
function L.sumar(cuenta, n)
    local v = (L.cuentas[cuenta] or 0) + (n or 1)
    L.cuentas[cuenta] = v
    L.sucio = true
    local ls = L.porCuenta[cuenta]
    if ls then
        for k = 1, #ls do
            local l = ls[k]
            if not L.ganados[l.id] and v >= (l.meta or 1) then L.ganar(l.id) end
        end
    end
    return v
end

-- ---------------------------------------------------------------- canvas del tamano del juego
local AN, AL, U = 200, 200, 1   -- ancho y alto del juego; U = cuanto se agranda el dibujo (1 en 200x200)
local BA, BB = 200, 200         -- tamano en "unidades" (AN / U, AL / U)
local function blit()
    local w, h = lg.getDimensions()
    local e = min(w / AN, h / AL)
    local ox, oy = floor((w - AN * e) / 2), floor((h - AL * e) / 2)
    lg.setColor(1, 1, 1, 1)
    lg.setBlendMode("alpha", "premultiplied")
    -- con escala no entera los pixeles saldrian chuecos: primero se agranda entero y luego suave (como el juego)
    if e - floor(e) > 0.01 and e < 6 then
        local k = math.ceil(e)
        if not L.grande or L.k ~= k then
            if L.grande then L.grande:release() end
            L.grande = lg.newCanvas(AN * k, AL * k)
            L.grande:setFilter("linear", "linear")
            L.k = k
        end
        lg.setCanvas(L.grande)
        lg.clear(0, 0, 0, 0)
        lg.draw(L.lienzo, 0, 0, 0, k, k)
        lg.setCanvas()
        lg.draw(L.grande, ox, oy, 0, e / k, e / k)
    else
        lg.draw(L.lienzo, ox, oy, 0, e, e)
    end
    lg.setBlendMode("alpha")
end

-- panel con esquinas cortadas (como los menus del juego)
local function panel(x, y, w, h, borde, fondo, a)
    color(fondo or COL.panel, a or 0.94)
    rect(x + 1, y + 1, w - 2, h - 2)
    color(borde or COL.oscuro)
    rect(x + 1, y, w - 2, 1); rect(x + 1, y + h - 1, w - 2, 1)
    rect(x, y + 1, 1, h - 2); rect(x + w - 1, y + 1, 1, h - 2)
end
local function icono(l, x, y, ganado)
    if l.icono then
        local ok = pcall(l.icono, x, y, ganado)
        if ok then return end
    end
    lg.setColor(1, 1, 1, 1)
    lg.draw(ICONOS, ganado and Q[l.tier] or Q[5], floor(x), floor(y))
end

-- ---------------------------------------------------------------- el cartel (sale desde abajo)
local DUR, ENTRA, SALE = 3.3, 0.35, 0.3
local function siguienteCartel()
    if #L.cola == 0 then return end
    if #L.cola > 3 then   -- muchos de golpe (por ejemplo una partida vieja): un solo cartel con todos
        local n, pts = #L.cola, 0
        for k = 1, n do pts = pts + L.cola[k].pts; L.cola[k] = nil end
        L.cartel = {t = 0, varios = true, nombre = n .. " LOGROS DE GOLPE!", pts = "+" .. pts .. " PM", tier = 4, l = {tier = 4, pts = pts}}
    else
        local l = table.remove(L.cola, 1)
        L.cartel = {t = 0, nombre = l.nombre, pts = l.txtCartel, tier = l.tier, l = l}
    end
    L.cartel.total = "TOTAL " .. PUNTOS.pg .. " PM"
    sonarDing()
end
local function dibujarCartel()
    local c = L.cartel
    local t = c.t
    local pw = min(BA - 8, 180)
    local ph = 30
    local px = floor((BA - pw) / 2)
    local fy = BB - ph - 5
    local y
    if t < ENTRA then   -- entra rebotando un poquito
        local p = t / ENTRA
        local s = 1.70158
        p = p - 1
        y = BB + 2 + (fy - BB - 2) * (p * p * ((s + 1) * p + s) + 1)
    elseif t > DUR - SALE then
        local p = (t - (DUR - SALE)) / SALE
        y = fy + (BB + 2 - fy) * p * p
    else y = fy end
    y = floor(y)
    -- sombra, panel y borde que brilla
    lg.setColor(0, 0, 0, 0.45); rect(px + 2, y + 2, pw, ph)
    local brillo = 0.75 + 0.25 * math.sin(t * 7)
    panel(px, y, pw, ph, {COL.amarillo[1] * brillo, COL.amarillo[2] * brillo, COL.amarillo[3] * brillo}, COL.panel, 0.97)
    color(COL.blanco, 0.08); rect(px + 1, y + 1, pw - 2, 1)
    -- medalla con el trofeo (salta al entrar)
    local bx, by = px + 4, y + 3
    local salto = (t < 0.6) and floor(math.sin(t / 0.6 * math.pi) * -3) or 0
    color(COL.negro, 0.5); rect(bx + 1, by + 1, 22, 22)
    local tc = TIERS[c.tier].M
    lg.setColor(tc[1] * 0.35, tc[2] * 0.35, tc[3] * 0.35, 1); rect(bx, by, 24, 24)
    lg.setColor(tc[1], tc[2], tc[3], 0.9); rect(bx, by, 24, 1); rect(bx, by + 23, 24, 1); rect(bx, by, 1, 24); rect(bx + 23, by, 1, 24)
    icono(c.l, bx + 4, by + 4 + salto, true)
    -- chispitas alrededor de la medalla (el primer segundo)
    if t < 1.2 then
        for k = 0, 5 do
            local ang = k * 1.047 + t * 3
            local r = 8 + t * 14
            local a = 1 - t / 1.2
            color(COL.amarillo, a)
            rect(floor(bx + 12 + math.cos(ang) * r), floor(by + 12 + math.sin(ang) * r), 1, 1)
        end
    end
    -- textos
    local x0 = px + 32
    texto("LOGRO DESBLOQUEADO", x0, y + 5, COL.amarillo)
    textoSombra(c.nombre, x0, y + 13, COL.blanco)
    texto(c.pts, x0, y + 21, COL.verde)
    texto(c.total, px + pw - 5 - ancho(c.total), y + 21, COL.gris)
    -- un brillo que cruza el cartel
    if t > 0.4 and t < 1.1 then
        local sx = px + (t - 0.4) / 0.7 * (pw + 40) - 20
        lg.setScissor(px * U, y * U, pw * U, ph * U)
        lg.setColor(1, 1, 1, 0.16)
        lg.polygon("fill", sx, y, sx + 8, y, sx - 4, y + ph, sx - 12, y + ph)
        lg.setScissor()
    end
end

-- ---------------------------------------------------------------- la pantalla de LOGROS
local FILA, LISTA_Y = 24, 48
local function filasVisibles() return max(1, floor((BB - 20 - LISTA_Y) / (FILA + 2))) end
local function mover(d)
    local n = #L.lista
    if n == 0 then return end
    local s = L.sel + d
    if d == 1 or d == -1 then s = (s - 1) % n + 1 else s = max(1, min(n, s)) end
    if s ~= L.sel then L.sel = s; sonarTic() end
    local vis = filasVisibles()
    if L.sel < L.scroll + 1 then L.scroll = L.sel - 1 end
    if L.sel > L.scroll + vis then L.scroll = L.sel - vis end
end
local function txtProg(l)
    local v = L.cuentas[l.cuenta or ""] or L.prog[l.id] or 0
    if l.cacheV ~= v then l.cacheV = v; l.cacheTxt = min(v, l.meta) .. "/" .. l.meta end
    return l.cacheTxt, min(1, v / l.meta)
end
local function fondoBase()
    -- el fondo propio (si el juego no da uno): franjas de color y estrellitas que brillan
    for k = 0, 9 do
        local f = k / 9
        lg.setColor(0.05 + 0.08 * f, 0.05 + 0.03 * f, 0.12 + 0.1 * f, 1)
        rect(0, floor(k * BB / 10), BA, math.ceil(BB / 10) + 1)
    end
    for k = 1, 40 do
        local x = (k * 53 + floor(L.t * (4 + k % 5))) % BA
        local y = (k * 37) % BB
        color(COL.blanco, 0.25 + 0.25 * math.sin(L.t * 3 + k))
        rect(x, y, 1, 1)
    end
end
local function dibujarPantalla()
    local t = L.t
    -- titulo con trofeos a los lados
    local tt = "LOGROS"
    local tw = ancho(tt) * 2
    local tx = floor((BA - tw) / 2)
    textoSombra(tt, tx, 5, COL.amarillo, 2)
    local salto = floor(math.sin(t * 3) * 1.5)
    lg.setColor(1, 1, 1, 1)
    lg.draw(ICONOS, Q[3], tx - 22, 2 + salto)
    lg.draw(ICONOS, Q[4], tx + tw + 6, 2 - salto)
    -- resumen: PUNTOS MAXIMOT, barra y % completado
    local rx, rw = 8, BA - 16
    panel(rx, 20, rw, 25, COL.amarillo, COL.panel, 0.95)
    texto("PUNTOS MAXIMOT", rx + 5, 24, COL.gris)
    texto(PUNTOS.total, rx + rw - 5 - ancho(PUNTOS.total), 24, COL.amarillo)
    local bw = rw - 10 - ancho("100%") - 6
    color(COL.negro, 0.6); rect(rx + 5, 32, bw, 4)
    color(COL.verde); rect(rx + 5, 32, floor(bw * PUNTOS.pct / 100 + 0.5), 4)
    color(COL.blanco, 0.35); rect(rx + 5, 32, floor(bw * PUNTOS.pct / 100 + 0.5), 1)
    texto(PUNTOS.txtPct, rx + rw - 5 - ancho(PUNTOS.txtPct), 31, COL.verde)
    texto(PUNTOS.txtGan, rx + 5, 38, COL.blanco)
    -- la lista
    local vis = filasVisibles()
    local lx, lw = 10, BA - 26
    local parpa = floor(t * 4) % 2
    for k = 1, vis do
        local i = L.scroll + k
        local l = L.lista[i]
        if not l then break end
        local y = LISTA_Y + (k - 1) * (FILA + 2)
        local gan = L.ganados[l.id]
        local sel = (i == L.sel)
        panel(lx, y, lw, FILA, sel and COL.amarillo or (gan and COL.oscuro or COL.panel), sel and COL.oscuro or COL.panel, gan and 0.95 or 0.85)
        if sel then
            texto(">", lx - 5 + parpa, y + 9, COL.amarillo)
            texto("<", lx + lw + 2 - parpa, y + 9, COL.amarillo)
        end
        icono(l, lx + 3, y + 4, gan)
        local oculto = l.secreto and not gan
        local nom = oculto and "???" or l.nombre
        local desc = oculto and "LOGRO SECRETO" or l.txt
        texto(nom, lx + 22, y + 5, gan and COL.blanco or COL.apagado)
        texto(desc, lx + 22, y + 13, gan and COL.cian or COL.gris)
        texto(l.txtPts, lx + lw - 4 - ancho(l.txtPts), y + 5, gan and COL.amarillo or COL.gris)
        if gan then
            lg.setColor(1, 1, 1, 1); lg.draw(ICONOS, Q.palomita, lx + lw - 11, y + 13)
        else
            lg.setColor(1, 1, 1, 0.8); lg.draw(ICONOS, Q.candado, lx + lw - 9, y + 12)
            if l.meta and l.meta > 1 and not oculto then
                local s, f = txtProg(l)
                local bx, bw2 = lx + 22, lw - 22 - 30 - ancho(s)
                color(COL.negro, 0.6); rect(bx, y + 20, bw2, 2)
                color(COL.naranja); rect(bx, y + 20, floor(bw2 * f), 2)
                texto(s, lx + lw - 14 - ancho(s), y + 18, COL.naranja)
            end
        end
    end
    -- barrita de scroll
    local n = #L.lista
    if n > vis then
        local sx, sy, sh = BA - 11, LISTA_Y, vis * (FILA + 2) - 2
        color(COL.negro, 0.6); rect(sx, sy, 3, sh)
        local th = max(6, floor(sh * vis / n))
        local ty = sy + floor((sh - th) * L.scroll / (n - vis))
        color(COL.amarillo); rect(sx, ty, 3, th)
    end
    -- abajo: los botones (como en los menus del juego)
    local partes = L.BOTONES
    local total = 0
    for k, b in ipairs(partes) do total = total + ancho(b[1]) + 4 + 3 + ancho(b[2]) + ((k > 1) and 9 or 0) end
    local x = floor((BA - total) / 2)
    local y = BB - 13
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
end

-- ---------------------------------------------------------------- dibujar (al final de love.draw: encima de todo)
function L.dibujar()
    if not L.listo or (not L.abierta and not L.cartel) then return end
    lg.push("all")
    lg.origin(); lg.setScissor(); lg.setShader(); lg.setBlendMode("alpha")
    lg.setCanvas(L.lienzo)
    lg.clear(0, 0, 0, 0)
    lg.setFont(FUENTE)
    if L.abierta then
        local ok = false
        if L.cfg.fondo then ok = pcall(L.cfg.fondo, L.t) end
        lg.origin(); lg.setScissor(); lg.setShader(); lg.setBlendMode("alpha"); lg.setFont(FUENTE)
        lg.scale(U, U)
        if not ok then fondoBase() end
        color(COL.negro, ok and 0.55 or 0.25); rect(0, 0, BA, BB)
        dibujarPantalla()
    else
        lg.scale(U, U)
    end
    if L.cartel and not L.abierta then dibujarCartel() end
    lg.setCanvas()
    lg.origin()
    if L.abierta then lg.clear(0, 0, 0, 1) end
    blit()
    lg.pop()
end
L.dibujarCartel = L.dibujar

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
function L.update(dt)
    if not L.listo then return end
    dt = min(dt, 0.1)
    L.t = L.t + dt
    if L.bloqueo > 0 then L.bloqueo = L.bloqueo - dt end
    if L.abierta then
        if L.cfg.actualizarFondo then pcall(L.cfg.actualizarFondo, dt) end
        -- mantener apretado: se repite
        local d = direccionApretada()
        local R = L.rep
        if d ~= R.dir then R.dir = d; R.t = 0.35
        elseif d then
            R.t = R.t - dt
            if R.t <= 0 then R.t = 0.08; mover(d == "arriba" and -1 or 1) end
        end
        return
    end
    -- el cartel
    if L.cartel then
        L.cartel.t = L.cartel.t + dt
        if L.cartel.t >= DUR then L.cartel = nil end
    end
    if not L.cartel and #L.cola > 0 then siguienteCartel() end
    -- revisar los contadores del juego (cada medio segundo)
    if L.cfg.revisar then
        L.tRev = L.tRev - dt
        if L.tRev <= 0 then
            L.tRev = 0.5
            local ok, err = pcall(L.cfg.revisar)
            if not ok and not L.errRev then L.errRev = true; print("LOGROS: error al revisar: " .. tostring(err)) end
        end
    end
    if L.sucio then
        L.tGuardar = L.tGuardar + dt
        if L.tGuardar > 45 then L.guardar() end
    end
end

-- ---------------------------------------------------------------- abrir, cerrar y botones
function L.pantalla()
    if not L.listo then return end
    L.abierta, L.t = true, 0
    L.sel, L.scroll = 1, 0
    L.bloqueo = 0.2     -- el mismo boton que la abrio (y su eco) no hace nada
    L.rep.dir = direccionApretada()
    recalcular()
    sonarTic()
end
function L.cerrar()
    if not L.abierta then return end
    L.abierta = false
    L.bloqueo = 0.25    -- el eco del boton de cerrar no le llega al juego
    if L.sucio then L.guardar() end
    sonarTic()
    if L.cfg.alCerrar then pcall(L.cfg.alCerrar) end
end
local function accion(a, origen)
    -- en la consola el mismo boton llega dos veces (el mando y la tecla de gptokeyb): una sola cuenta
    local tt = love.timer.getTime()
    local u = L.ultima[a]
    if u and u.o ~= origen and tt - u.t < 0.15 then return end
    L.ultima[a] = {o = origen, t = tt}
    if L.bloqueo > 0 then return end
    if a == "arriba" then mover(-1); L.rep.dir = "arriba"; L.rep.t = 0.35
    elseif a == "abajo" then mover(1); L.rep.dir = "abajo"; L.rep.t = 0.35
    elseif a == "izq" then mover(-filasVisibles())
    elseif a == "der" then mover(filasVisibles())
    elseif a == "b" then L.cerrar() end
end
local TECLA = {up = "arriba", w = "arriba", down = "abajo", s = "abajo", left = "izq", a = "izq", right = "der", d = "der",
    x = "b", escape = "b", backspace = "b", ["return"] = "b", kpenter = "b", z = "a", space = "a"}
local BOTON = {dpup = "arriba", dpdown = "abajo", dpleft = "izq", dpright = "der", b = "b", start = "b", a = "a",
    leftshoulder = "izq", rightshoulder = "der"}
function L.tecla(k)
    if not L.abierta then return L.bloqueo > 0 end
    if TECLA[k] then accion(TECLA[k], "tecla") end
    return true
end
function L.boton(b)
    if not L.abierta then return L.bloqueo > 0 end
    if BOTON[b] then accion(BOTON[b], "mando") end
    return true
end

-- ---------------------------------------------------------------- iniciar
function L.iniciar(cfg)
    if L.listo then return L end
    L.cfg = cfg or {}
    for k, v in pairs(L.cfg.colores or {}) do COL[k] = v end
    AN, AL = L.cfg.ancho or 200, L.cfg.alto or 200
    U = max(1, floor(min(AN, AL) / 200))
    BA, BB = floor(AN / U), floor(AL / U)
    L.lista, L.porId, L.porCuenta = {}, {}, {}
    for _, l in ipairs(L.cfg.lista or {}) do
        if type(l) == "table" and type(l.id) == "string" and not L.porId[l.id] then
            l.nombre = tostring(l.nombre or l.id):upper()
            l.txt = tostring(l.txt or ""):upper()
            l.pts = max(0, floor(tonumber(l.pts) or 10))
            l.txtPts = l.pts .. " PM"
            l.tier = tierDe(l.pts)
            if l.meta then l.meta = max(1, floor(tonumber(l.meta) or 1)) end
            L.lista[#L.lista + 1] = l
            L.porId[l.id] = l
            if l.cuenta then
                L.porCuenta[l.cuenta] = L.porCuenta[l.cuenta] or {}
                table.insert(L.porCuenta[l.cuenta], l)
            end
        end
    end
    for _, l in ipairs(L.lista) do l.txtCartel = "+" .. l.pts .. " PM" end
    L.BOTONES = {{"B", "VOLVER", COL.rojo}, {"^v", "MOVER", COL.gris}, {"<>", "PAGINA", COL.gris}}
    hacerFuente()
    hacerIconos()
    local ok = pcall(hacerSonidos)
    if not ok then DING, TIC = nil, nil end
    L.lienzo = lg.newCanvas(AN, AL)
    L.lienzo:setFilter("nearest", "nearest")
    L.nuevo = not cargar()   -- true: es la primera vez (no habia logros.txt)
    -- lo que ya estaba ganado se revisa: si la lista crecio no pasa nada
    recalcular()
    L.listo = true
    L.guardar()
    return L
end

-- ---------------------------------------------------------------- enganchar solo (update, draw, teclas, botones y salir)
function L.enganchar()
    local j = {update = love.update, draw = love.draw, keypressed = love.keypressed, gamepadpressed = love.gamepadpressed, quit = love.quit}
    L.juego = j
    love.update = function(dt)
        if L.abierta then L.update(dt); return end
        if j.update then j.update(dt) end
        L.update(dt)
    end
    love.draw = function()
        if not L.abierta and j.draw then j.draw() end
        L.dibujar()
    end
    love.keypressed = function(k, ...)
        if L.tecla(k) then return end
        if j.keypressed then return j.keypressed(k, ...) end
    end
    love.gamepadpressed = function(js, b, ...)
        if L.boton(b) then return end
        if j.gamepadpressed then return j.gamepadpressed(js, b, ...) end
    end
    love.quit = function(...)
        if L.listo then L.guardar() end
        if j.quit then return j.quit(...) end
    end
    if love.handlers then
        for _, n in ipairs({"keypressed", "gamepadpressed"}) do
            love.handlers[n] = function(...) if love[n] then return love[n](...) end end
        end
    end
    return L
end

return L
