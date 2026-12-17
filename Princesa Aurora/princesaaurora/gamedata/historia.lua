-- Historia: escenas de cine con el motor (barras de cine, cámara que se mueve, diálogos con retrato),
-- Chispa (lucecita compañera), brillos aditivos y textos que cambian con el avance.
local Hi = {}
PA.Historia = Hi
local lg = love.graphics
local G = require("g3d")
local Mo = require("modelos")
local D = require("dibujo3d")
local F = require("fuente")
local Dt = require("datos")
local Sala = require("sala")
local Snd = require("sonido")
local sin, cos, pi, min, max, floor, abs = math.sin, math.cos, math.pi, math.min, math.max, math.floor, math.abs
local utf8 = require("utf8")
local W, HH = 640, 480

local NOMBRE = {aurora = "Aurora", maximo = "Máximo", rey = "Rey Eclipse", abuelo = "Abuelo Tomás", chispa = "Chispa"}
local FONDO = {aurora = {1, 0.72, 0.55}, maximo = {0.55, 0.75, 1}, rey = {0.4, 0.25, 0.5}, abuelo = {0.75, 0.85, 0.55}, chispa = {0.35, 0.3, 0.6}}

-- ===================================================== textura de brillo (degradado radial)
local brilloImg
local function imgBrillo()
    if brilloImg then return brilloImg end
    local d = love.image.newImageData(32, 32)
    for y = 0, 31 do
        for x = 0, 31 do
            local r = math.sqrt((x - 15.5) ^ 2 + (y - 15.5) ^ 2) / 16
            local a = max(0, 1 - r)
            a = a * a
            d:setPixel(x, y, 1, 1, 1, a)
        end
    end
    brilloImg = lg.newImage(d)
    brilloImg:setFilter("linear", "linear")
    return brilloImg
end
Hi.imgBrillo = imgBrillo

-- lista de brillos de este cuadro: se dibujan sobre la imagen 3D con mezcla aditiva
local brillos = {}
function Hi.brillo(x, y, z, r, c, a)
    if #brillos >= 70 then return end
    brillos[#brillos + 1] = {x, y, z, r, c, a or 1}
end
function Hi.dibujarBrillos()
    if #brillos == 0 then return end
    local img = imgBrillo()
    lg.setBlendMode("add")
    for _, b in ipairs(brillos) do
        local sx, sy, w = G.proyectar(b[1], b[2], b[3])
        if sx and w > 0.2 then
            local tam = b[4] * 240 / w * 0.9
            local c = b[5]
            lg.setColor(c[1] * b[6], c[2] * b[6], c[3] * b[6], 1)
            lg.draw(img, sx, sy, 0, tam / 32 * 2, tam / 32 * 2, 16, 16)
        end
    end
    lg.setBlendMode("alpha")
    lg.setColor(1, 1, 1, 1)
    for i = #brillos, 1, -1 do brillos[i] = nil end
end

-- lucecitas que flotan en el aire (no necesitan memoria: su posicion sale del tiempo)
local MOTAS = {bosque = {0.8, 1, 0.55}, castillo = {0.75, 0.5, 1}, maz = {0.6, 0.8, 1}, lago = {0.8, 0.95, 1}, montana = {1, 1, 1}}
function Hi.motas(s, t)
    local c = MOTAS[(s.tipo == "maz") and "maz" or s.region]
    if not c or not PA.jug then return end
    local px, pz = PA.jug.x / 16, PA.jug.y / 16
    local n = (s.tipo == "maz") and 14 or 22
    for i = 1, n do
        local h1, h2, h3 = (i * 0.618) % 1, (i * 0.377) % 1, (i * 0.219) % 1
        local x = px - 6 + (h1 * 12 + t * 0.15 * (h2 - 0.5)) % 12
        local z = pz - 5 + (h2 * 10 + t * 0.1) % 10
        local y = 0.3 + h3 * 2.2 + sin(t * (0.6 + h1) + i) * 0.25
        local a = 0.35 + 0.35 * sin(t * (1.5 + h2 * 2) + i * 2)
        if a > 0.05 then Hi.brillo(x, y, z, 0.12, c, a) end
    end
end

-- ===================================================== Chispa
local chispaMalla
local function mallaChispa()
    chispaMalla = chispaMalla or Mo.hacer("chispa", function(b)
        b:elipsoide(0, 0, 0, 0.09, 0.09, 0.09, D.hex("fff6c8"), 8, 5)
        for i = 0, 1 do
            local s = (i == 0) and 1 or -1
            b:triS({0.05 * s, 0.02, 0, 0, 0, 1, D.hex("c8e8ff")}, {0.2 * s, 0.1, -0.02, 0, 0, 1, D.hex("e8f4ff")}, {0.16 * s, -0.04, 0, 0, 0, 1, D.hex("c8e8ff")})
        end
    end)
    return chispaMalla
end
function Hi.dibujarChispa(x, y, z, t)
    local al = sin(t * 30) * 0.5
    G.brillo(2.2)
    G.dibujar(mallaChispa(), x, y, z, t * 2, 1, 1, 1, 0, al * 0.2)
    G.brillo(1)
    Hi.brillo(x, y, z, 0.5 + sin(t * 5) * 0.06, {1, 0.92, 0.6}, 0.9)
    Hi.brillo(x, y, z, 0.18, {1, 1, 1}, 0.9)
end

-- Chispa sigue a Maximo en el juego
local ch = {x = 0, y = 1.2, z = 0}
function Hi.chispaJuego(j, dt)
    if not j then return end
    local TS = 16
    local px, pz = j.x / TS, j.y / TS
    local a = (j.ang or 0)
    local tx = px - sin(a) * 0.45 + cos(a) * 0.55
    local tz = pz - cos(a) * 0.45 - sin(a) * 0.55
    local k = min(1, dt * 3)
    ch.x = ch.x + (tx - ch.x) * k
    ch.z = ch.z + (tz - ch.z) * k
    if abs(ch.x - px) > 4 or abs(ch.z - pz) > 4 then ch.x, ch.z = tx, tz end
end
function Hi.dibujarChispaJuego(t)
    if not PA.save or not PA.save.chispa then return end
    Hi.dibujarChispa(ch.x, 1.15 + sin(t * 2.5) * 0.12, ch.z, t)
end

-- ===================================================== retratos (se dibujan una vez con el motor)
local retratos = {}
local CAMRET = {
    maximo = {0, 0.8, 0.42, 0, 0.77, 0, 1},
    aurora = {0, 0.95, 0.42, 0, 0.92, 0, 1},
    abuelo = {0, 0.9, 0.42, 0, 0.87, 0, 1},
    rey = {0, 1.62, 0.7, 0, 1.56, 0, 1.7},
}
local function guardarCam()
    local c = G.cam
    return {c.x, c.y, c.z, c.tx, c.ty, c.tz, G.niebla, G.nieblaD, G.oscuro, G.sepia}
end
local function ponerCam(s)
    if s[1] then G.camara(s[1], s[2], s[3], s[4], s[5], s[6]) end
    if s[7] then G.ponerAmbiente(s[7], s[8][1], s[8][2], s[9], s[10]) end
end
function Hi.retrato(id)
    if retratos[id] ~= nil then return retratos[id] or nil end
    local cv = lg.newCanvas(96, 72)
    local f = FONDO[id] or {0.4, 0.4, 0.5}
    local antes = lg.getCanvas()
    lg.push("all")
    lg.setCanvas({cv, depth = true})
    lg.clear(f[1] * 0.5, f[2] * 0.5, f[3] * 0.5, 1, true, true)
    for i = 0, 11 do
        local k = i / 11
        lg.setColor(f[1] * (1 - k * 0.5), f[2] * (1 - k * 0.5), f[3] * (1 - k * 0.4), 1)
        lg.rectangle("fill", 0, i * 6, 96, 6)
    end
    local cam = CAMRET[id]
    if cam then
        local s = guardarCam()
        lg.setColor(1, 1, 1, 1)
        G.ponerAmbiente(f, 30, 60, 0, 0)
        G.camara(cam[1] + cam[3] * 0.25, cam[2], cam[3], cam[4], cam[5], cam[6])
        G.empezar()
        Mo.dibujarHumanoide(Mo.persona(id), {x = 0, z = 0, yaw = 0.18, t = 0.3, anda = false, escala = cam[7]})
        G.terminar()
        ponerCam(s)
    elseif id == "chispa" then
        local img = imgBrillo()
        lg.setBlendMode("add")
        lg.setColor(1, 0.9, 0.55, 1); lg.draw(img, 48, 36, 0, 2.2, 2.2, 16, 16)
        lg.setColor(1, 1, 1, 1); lg.draw(img, 48, 36, 0, 0.9, 0.9, 16, 16)
        lg.setBlendMode("alpha")
        lg.setColor(0.2, 0.15, 0.35, 1)
        lg.circle("fill", 43, 34, 2.2); lg.circle("fill", 53, 34, 2.2)
        lg.setLineWidth(1.5)
        lg.arc("line", "open", 48, 38, 4, 0.3, pi - 0.3)
        lg.setLineWidth(1)
    end
    lg.pop()
    lg.setCanvas(antes)
    cv:setFilter("linear", "linear")
    retratos[id] = cv
    return cv
end

-- ===================================================== utilidades de escena
local function figura(id, x, z, yaw, o)
    o = o or {}
    o.x, o.z, o.yaw = x, z, yaw
    o.t = o.t or G.tiempo
    if o.anda == nil then o.anda = false end
    local esc = o.escala or 1
    if (o.y or 0) < 0.5 then Mo.sombra(x, z, 0.3 * esc) end
    Mo.dibujarHumanoide(Mo.persona(id), o)
end
Hi.figura = figura

local function suave(k) k = max(0, min(1, k)); return k * k * (3 - 2 * k) end
local function mezclar(a, b, k) return a + (b - a) * k end

-- prepara una pantalla del mundo como escenario (sin enemigos ni gente: los actores los dibuja la escena)
function Hi.escenario(sx, sy, era, estacion)
    local Juego = PA.Juego
    local Ent = PA.Ent
    PA.save.estaciones[Dt.region(sx, sy)] = estacion or PA.save.estaciones[Dt.region(sx, sy)]
    PA.save.era = era or "presente"
    local s = Sala.mundo(sx, sy)
    Juego.prepararSala(s, true)
    Ent.lista = {}
    Juego.nuevoJugador(9.5 * 16, 9 * 16, 0)
end

-- ===================================================== motor de escenas
function Hi.empezar(def, alFin)
    PA.cine = {def = def, i = 0, alFin = alFin, previo = PA.estado}
    PA.estado = "cine"
    PA.dlg = nil
    Hi.siguiente()
end
function Hi.activo() return PA.estado == "cine" and PA.cine end

function Hi.siguiente()
    local c = PA.cine
    c.i = c.i + 1
    local e = c.def[c.i]
    if not e then
        Hi.terminar()
        return
    end
    c.t = 0
    c.li = 0
    c.n = 0
    c.listo = false
    c.flash = 0
    if e.preparar then e.preparar(c) end
end

function Hi.terminar()
    local c = PA.cine
    PA.cine = nil
    PA.Juego.ocultarJug = nil
    PA.Juego.extra3D = nil
    PA.Juego.tinte = nil
    if PA.estado == "cine" then PA.estado = c.previo or "juego" end
    if c.alFin then c.alFin() end
end

local function lineaActual(c)
    local e = c.def[c.i]
    return e and e.lineas and e.lineas[c.li]
end

function Hi.boton(b)
    local c = PA.cine
    if not c then return end
    if b == "start" then
        -- saltar todo
        Snd.sonar("menu")
        local fin = #c.def
        for k = c.i, fin do local e = c.def[k]; if e and e.alSaltar then e.alSaltar(c) end end
        c.i = fin
        Hi.terminar()
        return
    end
    if b ~= "a" and b ~= "b" then return end
    local l = lineaActual(c)
    if not l then return end
    local largo = utf8.len(l[2]) or #l[2]
    if c.n < largo then c.n = largo; return end
    Snd.sonar("texto", 1.2)
    Hi.avanzarLinea(c)
end

function Hi.avanzarLinea(c)
    local e = c.def[c.i]
    c.li = c.li + 1
    c.n = 0
    if e.alLinea then e.alLinea(c, c.li) end
    if not e.lineas or c.li > #e.lineas then
        if e.alSalir then e.alSalir(c) end
        Hi.siguiente()
    end
end

function Hi.actualizar(dt)
    local c = PA.cine
    if not c then return end
    local e = c.def[c.i]
    if not e then return end
    c.t = c.t + dt
    c.flash = max(0, (c.flash or 0) - dt * 2)
    if e.act then e.act(c, dt, c.t) end
    if PA.cine ~= c or c.def[c.i] ~= e then return end
    -- las lineas empiezan tras una pequena espera
    if c.li == 0 and c.t >= (e.espera or 0.8) then
        if e.lineas and #e.lineas > 0 then c.li = 1; c.n = 0
        elseif c.t >= (e.dur or 2) then Hi.siguiente(); return end
    end
    local l = lineaActual(c)
    if l then
        local antes = floor(c.n)
        c.n = min(utf8.len(l[2]) or #l[2], c.n + dt * 45)
        if floor(c.n) ~= antes and floor(c.n) % 3 == 0 then Snd.sonar("texto", 1.5) end
        -- avance automatico para pruebas sin manos
        if PA.cineAuto and c.n >= (utf8.len(l[2]) or 0) then
            c.auto = (c.auto or 0) + dt
            if c.auto > 0.4 then c.auto = 0; Hi.avanzarLinea(c) end
        end
    end
    if e.cam then G.camara(e.cam(c.t, c)) end
end

-- 3D: actores de la escena
function Hi.dibujar3D()
    local c = PA.cine
    if not c then return end
    local e = c.def[c.i]
    if e and e.actores then e.actores(c.t, c) end
end

-- 2D: tinte, barras de cine y dialogo con retrato
function Hi.dibujar2D()
    local c = PA.cine
    if not c then return end
    local e = c.def[c.i]
    if not e then return end
    -- tinte de la escena (cielo que se oscurece, etc.)
    local tin = e.tinte and e.tinte(c.t, c)
    if tin then
        lg.setColor(tin[1], tin[2], tin[3], tin[4])
        lg.rectangle("fill", 0, 0, W, HH)
    end
    if c.flash and c.flash > 0 then
        lg.setColor(1, 1, 1, min(1, c.flash))
        lg.rectangle("fill", 0, 0, W, HH)
    end
    -- barras de cine
    local bar = 46 * suave((c.i > 1) and 1 or c.t * 2)
    lg.setColor(0, 0, 0, 1)
    lg.rectangle("fill", 0, 0, W, bar)
    lg.rectangle("fill", 0, HH - bar, W, bar)
    if e.titulo then
        local a = suave(c.t * 1.5) * (1 - suave((c.t - 3) * 1.5))
        if a > 0 then F.bordec(e.titulo, W / 2, 70, {1, 0.92, 0.6, a}, 3, {0.2, 0.08, 0.2, a}) end
    end
    F.t("START: saltar", W - 190, 14, {0.6, 0.6, 0.7, 0.8}, 2)
    local l = lineaActual(c)
    if not l then return end
    local quien, txt = l[1], l[2]
    local y = HH - 128
    local x0 = 16
    PA.UI.caja(x0, y, W - 32, 112)
    local tx = x0 + 20
    local ret = (quien ~= "narrador") and Hi.retrato(quien)
    if ret then
        lg.setColor(1, 1, 1, 1)
        lg.draw(ret, x0 + 12, y + 11, 0, 1.25, 1.25)
        lg.setColor(1, 0.85, 0.45, 1)
        lg.rectangle("line", x0 + 12, y + 11, 120, 90)
        tx = x0 + 146
    end
    if NOMBRE[quien] then
        local w = F.ancho(NOMBRE[quien], 2) + 24
        PA.UI.caja(tx - 8, y - 22, w, 28)
        F.t(NOMBRE[quien], tx + 4, y - 15, {1, 0.88, 0.3, 1}, 2)
    end
    local ancho = W - 32 - (tx - x0) - 16
    local lineas = F.partir(txt, ancho / 2)
    local resto = floor(c.n)
    local col = (quien == "narrador") and {0.85, 0.9, 1, 1} or {1, 1, 1, 1}
    for i, ln in ipairs(lineas) do
        if resto <= 0 or i > 4 then break end
        local n = utf8.len(ln) or #ln
        local parte = ln
        if resto < n then parte = ln:sub(1, (utf8.offset(ln, resto + 1) or (#ln + 1)) - 1) end
        F.t(parte, tx, y + 16 + (i - 1) * 22, col, 2)
        resto = resto - n - 1
    end
    if c.n >= (utf8.len(txt) or 0) and floor(G.tiempo * 3) % 2 == 0 then
        lg.setColor(1, 0.85, 0.3, 1)
        lg.polygon("fill", W - 46, y + 92, W - 34, y + 92, W - 40, y + 100)
    end
end

-- ===================================================== escenas
-- plaza: fuente en (10.5, 4.5); Maximo entra por el sur
local PLAZA = {3, 2}

function Hi.intro(alFin)
    local Juego = PA.Juego
    local rey = {y = 6}
    local aur = {y = 0, x = 10.5, z = 6.4}
    local est = {"verano", "otono", "invierno", "primavera", "invierno", "verano"}
    local def = {
        -- 1. la fiesta
        {titulo = "ALDEA BRISA",
            preparar = function(c)
                Hi.escenario(PLAZA[1], PLAZA[2], "presente", "primavera")
                Juego.ocultarJug = true
                Snd.musica("aldea")
            end,
            cam = function(t)
                local k = suave(t / 7)
                return mezclar(16, 12.5, k), mezclar(7, 2.4, k), mezclar(16, 11.8, k), 10.5, mezclar(0.6, 1.0, k), mezclar(8, 7.2, k)
            end,
            actores = function(t)
                figura("aurora", aur.x, aur.z, 0, {t = t, brazoArriba = (t % 4) < 0.8})
                figura("maximo", 10.2, 9.2, pi + 0.15, {t = t})
                figura("abuelo", 8.6, 8.6, pi * 0.8, {t = t})
                figura("nina", 12.4, 8.4, pi * 1.2, {t = t, y = abs(sin(t * 5)) * 0.12})
                figura("tendera", 13.4, 7.2, -pi * 0.6, {t = t})
                figura("herrero", 7.4, 7.0, pi * 0.65, {t = t})
                -- guirnaldas de luces de la fiesta
                for i = 0, 7 do
                    local c = ({{1, 0.5, 0.6}, {1, 0.9, 0.4}, {0.5, 0.8, 1}, {0.6, 1, 0.5}})[i % 4 + 1]
                    Hi.brillo(7 + i * 1.0, 2.4 - abs(sin(i * 0.9)) * 0.3, 5.6, 0.35, c, 0.7 + sin(t * 4 + i) * 0.2)
                end
            end,
            lineas = {
                {"narrador", "En el Reino de las Estaciones, la Aldea Brisa celebra la Fiesta de la Aurora."},
                {"aurora", "¡Bienvenidos! Soy Aurora, guardiana de los Cristales de las Estaciones y del Tiempo."},
                {"aurora", "Mientras los cristales brillen, la primavera, el verano, el otoño y el invierno llegan a tiempo."},
                {"maximo", "(Algún día seré un caballero de verdad... ¡y la voy a proteger!)"},
                {"abuelo", "Máximo, deja de soñar despierto y aplaude, ja, ja."},
            }},
        -- 2. llega el Rey Eclipse
        {preparar = function(c) rey.y = 6; Snd.sonar("golpe", 0.5); c.flash = 0.6; Snd.musica("castillo") end,
            cam = function(t)
                local k = suave(t / 3)
                return mezclar(12.5, 13.5, k), mezclar(2.4, 1.6, k), mezclar(11.8, 10.6, k), 10.5, mezclar(1.2, 2.6, k), 5.5
            end,
            act = function(c, dt, t)
                rey.y = mezclar(rey.y, 1.4, min(1, dt * 1.5))
                if c.li >= 3 then aur.y = mezclar(aur.y, 1.0, min(1, dt * 1.2)); aur.z = mezclar(aur.z, 5.2, min(1, dt)) end
            end,
            tinte = function(t) return {0.18, 0.05, 0.28, 0.45 * suave(t / 2)} end,
            actores = function(t)
                figura("rey", 10.5, 4.6, 0, {t = t, y = rey.y, escala = 1.7, flota = true, brazoArriba = true, mira = 0})
                figura("aurora", aur.x, aur.z, 0, {t = t, y = aur.y, flota = aur.y > 0.1, brazoArriba = aur.y > 0.1})
                figura("maximo", 10.2, 9.2, pi + 0.15, {t = t})
                figura("abuelo", 8.6, 8.6, pi * 0.8, {t = t})
                Hi.brillo(10.5, rey.y + 2.6, 4.6, 1.2, {0.6, 0.2, 0.8}, 0.6)
            end,
            lineas = {
                {"rey", "¡JA, JA, JA! ¡Qué fiesta tan bonita... para arruinarla!"},
                {"rey", "Los Cristales serán MÍOS. ¡Y la guardiana viene conmigo!"},
                {"aurora", "¡Máximo! ¡Los cristales se esparcieron por el reino! ¡Encuéntralos!"},
                {"maximo", "¡AURORA! ¡Suéltala!"},
            },
            alSalir = function(c) Snd.sonar("bomba", 0.6) end},
        -- 3. las estaciones se vuelven locas
        {preparar = function(c) c.flash = 1; c.k = 0; c.cambio = 0 end,
            act = function(c, dt, t)
                c.cambio = c.cambio + dt
                if c.cambio > 1.6 and c.k < #est then
                    c.cambio = 0; c.k = c.k + 1
                    Hi.escenario(PLAZA[1], PLAZA[2], (c.k % 3 == 2) and "pasado" or "presente", est[c.k])
                    Juego.ocultarJug = true
                    c.flash = 0.8
                    Snd.sonar("cristal", 0.6 + c.k * 0.08)
                end
            end,
            alSaltar = function(c) Hi.escenario(PLAZA[1], PLAZA[2], "presente", "primavera") end,
            cam = function(t)
                local a = t * 0.35
                return 10.5 + sin(a) * 8, 4.5, 7.5 + cos(a) * 8, 10.5, 0.8, 6.5
            end,
            tinte = function(t) return {0.18, 0.05, 0.28, 0.3 + sin(t * 3) * 0.08} end,
            actores = function(t)
                figura("maximo", 10.2, 9.2, pi + sin(t * 2) * 0.8, {t = t})
                figura("abuelo", 8.6, 8.6, pi * 0.8, {t = t})
            end,
            espera = 1.2,
            lineas = {
                {"narrador", "El cielo se oscureció. Las estaciones se volvieron locas: nieve en verano, hojas secas en primavera..."},
                {"narrador", "...y el tiempo se rompió. El pasado y el presente quedaron mezclados."},
            }},
        -- 4. el abuelo explica la mision
        {preparar = function(c)
                Hi.escenario(PLAZA[1], PLAZA[2], "presente", "primavera")
                Juego.ocultarJug = true
                c.flash = 0.7
                Snd.musica("aldea")
                c.chispa = nil
            end,
            cam = function(t)
                local k = suave(t / 4)
                return mezclar(7.5, 7.9, k), mezclar(1.5, 1.3, k), mezclar(11.3, 10.8, k), 9.1, 0.85, 8.7
            end,
            act = function(c, dt, t)
                if c.li >= 6 then c.chispa = (c.chispa or 0) + dt end
            end,
            actores = function(t, c)
                figura("abuelo", 8.6, 8.4, 0.9, {t = t, mira = 0.9})
                figura("maximo", 9.6, 9.0, -2.2, {t = t, mira = -2.2})
                if c.chispa then
                    local k = suave(c.chispa / 1.5)
                    Hi.dibujarChispa(mezclar(12, 9.3, k), mezclar(3, 1.35, k) + sin(t * 3) * 0.08, mezclar(5, 8.7, k), t)
                end
            end,
            lineas = {
                {"abuelo", "Máximo, tú siempre soñaste con ser caballero. ¡Hoy el reino te necesita!"},
                {"abuelo", "Primero, habla conmigo en la plaza: te daré mi vieja espada."},
                {"abuelo", "En el Bosque Susurro está el Cetro de las Estaciones. En el Lago Espejo, el Reloj del Tiempo."},
                {"abuelo", "Con ellos recupera los cinco Cristales de Estación de los templos. Así se abre la puerta de las Tierras Eclipse."},
                {"abuelo", "El sexto, el Cristal del Tiempo, lo tiene el Rey. ¡Vence al Rey y rescata a Aurora!"},
                {"chispa", "¡Hola, hola! Soy Chispa, una lucecita del cristal de Aurora. ¡Voy contigo!"},
                {"chispa", "Si no sabes qué hacer, abre el DIARIO con START. ¡Ahí te lo digo!"},
                {"maximo", "¡Vamos, Chispa! ¡Aurora, allá vamos!"},
            }},
    }
    Hi.empezar(def, function()
        PA.save.estaciones.aldea = "primavera"
        PA.save.era = "presente"
        PA.save.chispa = true
        if alFin then alFin() end
    end)
end

-- despues de cada jefe: Aurora habla a traves del cristal
local CRISTAL = {
    d1 = {"¡Máximo! Te escucho a través del cristal... ¡Viniste por mí!", "El Rey me tiene en su castillo, al noreste. ¡Sigue, por favor!"},
    d2 = {"¡Ya son dos cristales! Siento cómo el lago vuelve a respirar.", "Con el Reloj del Tiempo puedes viajar al pasado. ¡Úsalo bien!"},
    d3 = {"¡La montaña ya no está tan fría! Gracias, Máximo.", "Cuidado: el Rey se enoja cada vez más."},
    d4 = {"El sol del desierto brilla otra vez. ¡Solo falta uno!", "El último está en un faro viejo, junto al mar."},
    d5 = {"¡Los cinco cristales! La puerta de las Tierras Eclipse ya puede abrirse.", "Te espero, Máximo. ¡Tú puedes!"},
}
local CHISPA_CRISTAL = {
    d1 = "¡Bien! Ahora el Lago Espejo. Con el cetro, el invierno congela el agua.",
    d2 = "¡Sigue al norte, al Monte Escarcha!",
    d3 = "¡Ahora el desierto! Está al este del lago.",
    d4 = "¡Al faro! Hay que viajar al pasado para llegar.",
    d5 = "¡Vamos a la Puerta de los Cristales, al norte del lago!",
}
function Hi.cristal(d)
    local L = CRISTAL[d]
    if not L then return end
    local j = PA.jug
    local px, pz = j.x / 16, j.y / 16
    local def = {
        {preparar = function(c) c.flash = 0.8; Snd.sonar("cristal", 1.2) end,
            cam = function(t)
                local a = 0.6 + t * 0.12
                return px + sin(a) * 3.2, 1.6, pz + cos(a) * 3.2, px, 1.4, pz
            end,
            tinte = function(t) return {0.3, 0.2, 0.5, 0.25} end,
            actores = function(t)
                -- Aurora aparece como una imagen de luz sobre el cristal
                lg.setColor(1, 1, 1, 0.42)
                G.brillo(1.12)
                Mo.dibujarHumanoide(Mo.persona("aurora"), {x = px, y = 1.3 + sin(t * 2) * 0.06, z = pz, yaw = 0.6 + t * 0.12 , t = t, flota = true, escala = 0.8})
                G.brillo(1)
                lg.setColor(1, 1, 1, 1)
                Hi.brillo(px, 1.75, pz - 0.3, 1.3, {0.8, 0.6, 1}, 0.3)
                Hi.dibujarChispa(px + 0.7, 1.2, pz + 0.3, t)
            end,
            lineas = {{"aurora", L[1]}, {"aurora", L[2]}, {"chispa", CHISPA_CRISTAL[d]}}},
    }
    Hi.empezar(def)
end

-- final: Aurora libre y fiesta en la aldea
function Hi.final(alFin)
    local Juego = PA.Juego
    local def = {
        {titulo = "¡AURORA ESTÁ LIBRE!",
            preparar = function(c)
                Hi.escenario(PLAZA[1], PLAZA[2], "presente", "primavera")
                Juego.ocultarJug = true
                c.flash = 1
                Snd.musica("final")
            end,
            cam = function(t)
                local k = suave(t / 6)
                return mezclar(13, 11.6, k), mezclar(3, 1.4, k), mezclar(12, 9.8, k), 10.5, 0.9, 7.6
            end,
            act = function(c, dt, t)
                if love.math.random() < dt * 3 then Snd.sonar("cristal", 1 + love.math.random() * 0.5); c.fuego = {x = 6 + love.math.random() * 9, y = 3.5 + love.math.random() * 2, t = 0} end
                if c.fuego then c.fuego.t = c.fuego.t + dt end
            end,
            actores = function(t, c)
                figura("aurora", 10.5, 7.0, 0, {t = t, brazoArriba = floor(t * 1.5) % 2 == 0})
                figura("maximo", 10.4, 8.6, pi, {t = t, y = abs(sin(t * 4)) * 0.15, brazoArriba = true})
                figura("abuelo", 8.8, 8.4, pi * 0.75, {t = t})
                figura("nina", 12.2, 8.6, -pi * 0.75, {t = t, y = abs(sin(t * 5 + 1)) * 0.15})
                figura("tendera", 13.0, 7.4, -pi * 0.6, {t = t})
                figura("herrero", 7.6, 7.2, pi * 0.65, {t = t})
                Hi.dibujarChispa(11.2 + sin(t * 2) * 0.6, 1.6 + sin(t * 3) * 0.2, 7.8 + cos(t * 2) * 0.5, t)
                if c.fuego and c.fuego.t < 1.2 then
                    local f = c.fuego
                    local cc = ({{1, 0.4, 0.6}, {1, 0.9, 0.3}, {0.5, 0.8, 1}, {0.6, 1, 0.5}})[floor(f.x * 7) % 4 + 1]
                    for i = 0, 7 do
                        local a = i / 8 * 2 * pi
                        Hi.brillo(f.x + cos(a) * f.t * 1.5, f.y + sin(a) * f.t * 1.5 - f.t * f.t, 4, 0.35, cc, 1 - f.t / 1.2)
                    end
                end
            end,
            lineas = {
                {"aurora", "¡Máximo! ¡Me rescataste! Los seis cristales brillan otra vez."},
                {"narrador", "Sin la oscuridad, el Rey Eclipse se volvió una lucecita chiquita... y se fue volando muy, muy lejos."},
                {"abuelo", "¡Ese es mi nieto! ¡Un caballero de verdad!"},
                {"chispa", "¡Lo logramos! ¡Fiesta, fiesta, fiesta!"},
                {"aurora", "Las estaciones vuelven a llegar a tiempo. ¡Gracias, caballero Máximo!"},
                {"maximo", "¡De nada! ...Abuelo, ¿hay más pastel?"},
            }},
    }
    Hi.empezar(def, alFin)
end

-- ===================================================== diario: objetivo actual
function Hi.capitulo()
    local sv = PA.save
    local n = PA.contarCristales and PA.contarCristales() or 0
    if (sv.espada or 0) < 1 then return "Capítulo 1: El aprendiz" end
    if not sv.jefes.d1 then return "Capítulo 1: El Bosque Susurro" end
    if not sv.jefes.d2 then return "Capítulo 2: El Lago Espejo" end
    if not sv.jefes.d3 then return "Capítulo 3: El Monte Escarcha" end
    if not sv.jefes.d4 then return "Capítulo 4: El Desierto Sol" end
    if not sv.jefes.d5 then return "Capítulo 5: El Faro Sombrío" end
    return "Capítulo 6: Las Tierras Eclipse"
end

return Hi
