-- Jefes con fases y puntos debiles visibles
local J = {}
local lg = love.graphics
local D = require("dibujo3d")
local Snd = require("sonido")
local H = D.hex
local floor, min, max, abs, sqrt, sin, cos, pi, atan2 = math.floor, math.min, math.max, math.abs, math.sqrt, math.sin, math.cos, math.pi, math.atan2
local rnd = love.math.random

-- subtitulo de la presentacion (letras propias del juego)
J.TITULOS = {tejedora = "Guardiana del Templo Raíz", coralon = "Señor de las Mareas", golem = "Centinela del Hielo Eterno",
    serpiente = "Devoradora de Dunas", sombra = "Hechicero del Faro", rey = "Señor de la Noche sin Fin"}
J.NOMBRES = {tejedora = "TEJEDORA SOMBRÍA", coralon = "CORALÓN", golem = "GÓLEM DE ESCARCHA", serpiente = "SERPIENTE DE ARENA",
    sombra = "SOMBRA DEL FARO", rey = "REY ECLIPSE"}
local HP = {tejedora = 8, coralon = 8, golem = 6, serpiente = 8, sombra = 6, rey = 6}

local function Ent() return PA.Ent end
local function jug() return PA.jug end
local function hacia(e, v)
    local j = jug()
    local dx, dy = j.x - e.x, j.y - e.y
    local d = max(1, sqrt(dx * dx + dy * dy))
    return dx / d * v, dy / d * v, d
end
local function limitar(e)
    e.x = max(40, min(280, e.x)); e.y = max(48, min(200, e.y))
end

function J.crear(id, x, y)
    local e = {clase = "jefe", tipo = id, x = x, y = y, hp = HP[id], hpMax = HP[id], fase = 1, estado = "inicio", tt = 1.2,
        radio = 14, dano = 2, hw = 10, hh = 8, t = 0, dir = "abajo"}
    if id == "golem" then e.placas = 3 end
    if id == "coralon" then e.y = 70; e.vx = 45 end
    if id == "serpiente" then e.estado = "bajo"; e.tt = 2 end
    if id == "sombra" then e.alfa = 0; e.puntos = {{80, 80}, {240, 80}, {80, 170}, {240, 170}} end
    if id == "rey" then e.y = 80 end
    return Ent().agregar(e)
end

-- ===================================================== actualizar
local A = {}

function A.tejedora(e, dt)
    if e.estado == "inicio" then if e.tt <= 0 then e.estado = "anda"; e.tt = 3 end; return end
    if e.estado == "anda" then
        local vx, vy = hacia(e, e.fase == 2 and 42 or 28)
        Ent().mover(e, vx * dt, vy * dt)
        if e.fase == 2 then
            e.tiro = (e.tiro or 1.5) - dt
            if e.tiro <= 0 then
                e.tiro = 1.6
                local tx, ty = hacia(e, 90)
                Ent().proyectil("tela", e.x, e.y - 10, tx, ty)
            end
            e.cria = (e.cria or 0) - dt
            if e.cria <= 0 then
                e.cria = 8
                local n = 0
                for _, o in ipairs(Ent().lista) do if o.tipo == "aranita" and not o.muerto then n = n + 1 end end
                if n < 3 then Ent().crearEnemigo("aranita", e.x - 16, e.y + 6); Ent().crearEnemigo("aranita", e.x + 16, e.y + 6) end
            end
        end
        if e.tt <= 0 then e.estado = "ojo"; e.tt = 2.2 end
    elseif e.estado == "ojo" then
        if e.tt <= 0 then e.estado = "anda"; e.tt = 3 end
    elseif e.estado == "aturdida" then
        if e.tt <= 0 then e.estado = "anda"; e.tt = 3 end
    end
end

function A.coralon(e, dt)
    if e.estado == "inicio" then if e.tt <= 0 then e.estado = "anda"; e.tt = 2.5 end; return end
    if e.estado == "anda" then
        local v = (e.fase == 2) and 75 or 45
        e.vx = (e.vx > 0) and v or -v
        if Ent().mover(e, e.vx * dt, 0) or e.x < 50 or e.x > 270 then e.vx = -e.vx; e.x = max(50, min(270, e.x)) end
        e.y = e.y + (70 - e.y) * min(1, dt * 2)
        if e.tt <= 0 then
            e.tt = (e.fase == 2) and 1.8 or 2.6
            local n = (e.fase == 2) and 3 or 1
            for i = 1, n do
                local vx, vy = hacia(e, 70)
                local a = atan2(vy, vx) + (i - (n + 1) / 2) * 0.35
                Ent().proyectil("burbuja", e.x, e.y - 6, cos(a) * 70, sin(a) * 70)
            end
            Snd.sonar("honda", 0.5)
            if e.fase == 2 and rnd() < 0.4 then e.estado = "embiste"; e.tt = 1.2 end
        end
    elseif e.estado == "embiste" then
        local vx, vy = hacia(e, 90)
        Ent().mover(e, vx * dt * 0.3, 90 * dt)
        if e.tt <= 0 or e.y > 180 then e.estado = "anda"; e.tt = 2 end
    elseif e.estado == "volteado" then
        if e.tt <= 0 then e.estado = "anda"; e.tt = 2 end
    end
end

function A.golem(e, dt)
    if e.estado == "inicio" then if e.tt <= 0 then e.estado = "anda"; e.tt = 3 end; return end
    if e.estado == "anda" then
        local vx, vy = hacia(e, 20)
        Ent().mover(e, vx * dt, vy * dt)
        if e.tt <= 0 then e.estado = "golpe"; e.tt = 0.7 end
    elseif e.estado == "golpe" then
        if e.tt <= 0 then
            Snd.sonar("jefe"); PA.Juego.temblor(0.3)
            local _, _, d = hacia(e, 1)
            if d < 40 then PA.Juego.danarJugador(2, e.x, e.y) end
            Ent().estallido(e.x, e.y, {0.9, 0.95, 1}, 14, 90)
            e.estado = "anda"; e.tt = 3
        end
    end
    if e.fase == 2 then
        e.lluvia = (e.lluvia or 1) - dt
        if e.lluvia <= 0 then
            e.lluvia = 1.3
            local j = jug()
            local p = Ent().proyectil("hielo", j.x + rnd(-20, 20), j.y - 120, 0, 0, {cae = true, sx = 0, sy = 0, vida = 5})
            p.sx, p.sy = p.x, j.y
            p.objY = j.y
        end
    end
end

function A.serpiente(e, dt)
    if e.estado == "bajo" then
        local vx, vy = hacia(e, e.fase == 2 and 80 or 60)
        e.x, e.y = e.x + vx * dt, e.y + vy * dt
        limitar(e)
        if rnd() < 0.3 then Ent().particula(e.x + rnd(-6, 6), e.y, rnd(-20, 20), -30, 0.4, {0.85, 0.7, 0.4}, 2, 80) end
        if e.tt <= 0 then
            e.estado = "sale"; e.tt = 2.6
            Snd.sonar("jefe", 1.3); PA.Juego.temblor(0.2)
            local _, _, d = hacia(e, 1)
            if d < 18 then PA.Juego.danarJugador(2, e.x, e.y) end
            if e.fase == 2 then
                for i = -1, 1 do
                    local vx2, vy2 = hacia(e, 90)
                    local a = atan2(vy2, vx2) + i * 0.4
                    Ent().proyectil("fuego", e.x, e.y - 20, cos(a) * 90, sin(a) * 90)
                end
            end
        end
    elseif e.estado == "sale" then
        if e.tt <= 0 then e.estado = "bajo"; e.tt = 2.5 end
    end
end

function A.sombra(e, dt)
    local vis = Ent().iluminado(e.x, e.y)
    e.alfa = e.alfa + ((vis and 1 or 0.08) - e.alfa) * min(1, dt * 5)
    if e.estado == "inicio" then if e.tt <= 0 then e.estado = "flota"; e.tt = 3 end; return end
    if e.tt <= 0 then
        e.tt = (e.fase == 2) and 2.4 or 3.2
        local p = e.puntos[rnd(1, 4)]
        Ent().humo(e.x, e.y, 6)
        e.x, e.y = p[1], p[2]
        Snd.sonar("risa")
        if e.fase == 2 and PA.sala.antorchas then
            for k in pairs(PA.sala.antorchas) do if rnd() < 0.5 then PA.sala.antorchas[k] = false end end
        end
        local vx, vy = hacia(e, 80)
        Ent().proyectil("orbe", e.x, e.y - 12, vx, vy, {reflejable = true})
    end
end

function A.rey(e, dt)
    if e.estado == "inicio" then if e.tt <= 0 then e.estado = "anda"; e.tt = 2.5 end; return end
    local j = jug()
    if e.fase == 1 then
        if e.estado == "anda" then
            local vx, vy, d = hacia(e, 30)
            e.dir = Ent().dirHacia(vx, vy)
            Ent().mover(e, vx * dt, vy * dt)
            if d < 36 or e.tt <= 0 then e.estado = "carga"; e.tt = 0.55 end
        elseif e.estado == "carga" then
            if e.tt <= 0 then
                e.estado = "tajo"; e.tt = 0.25
                Snd.sonar("espada", 0.6)
                local _, _, d = hacia(e, 1)
                if d < 34 then PA.Juego.danarJugador(2, e.x, e.y) end
            end
        elseif e.estado == "tajo" then
            if e.tt <= 0 then e.estado = "cansado"; e.tt = 1.1 end
        elseif e.estado == "cansado" then
            if e.tt <= 0 then e.estado = "anda"; e.tt = 2.5 end
        end
    elseif e.fase == 2 then
        e.y = e.y + (70 + sin(e.t * 1.5) * 10 - e.y) * min(1, dt * 2)
        if e.estado == "cae" then
            e.y = e.y + (110 - e.y) * min(1, dt * 4)
            if e.tt <= 0 then e.estado = "flota"; e.tt = 1.5 end
            return
        end
        e.x = 160 + sin(e.t * 0.8) * 90
        if e.tt <= 0 then
            e.tt = 2.2
            local vx, vy = hacia(e, 85)
            Ent().proyectil("orbe", e.x, e.y - 14, vx, vy, {reflejable = true})
            Snd.sonar("risa", 0.8)
        end
    else
        -- eclipse total
        if e.estado == "cae" then
            e.y = e.y + (130 - e.y) * min(1, dt * 3)
            if e.tt <= 0 then e.estado = "cerrado"; e.tt = 2.5 end
            return
        end
        e.y = e.y + (76 - e.y) * min(1, dt * 2)
        e.x = 160 + sin(e.t * 0.6) * 70
        if e.estado == "cerrado" and e.tt <= 0 then e.estado = "abierto"; e.tt = 2.2
        elseif e.estado == "abierto" and e.tt <= 0 then e.estado = "cerrado"; e.tt = 2.6 end
        -- fragmentos que giran
        for i = 0, 3 do
            local a = e.t * 1.6 + i * pi / 2
            local fx, fy = e.x + cos(a) * 46, e.y + sin(a) * 30 + 10
            local dx, dy = j.x - fx, (j.y - 8) - fy
            if dx * dx + dy * dy < 100 then PA.Juego.danarJugador(1, fx, fy) end
        end
        e.tiro = (e.tiro or 3) - dt
        if e.tiro <= 0 then
            e.tiro = 3
            for i = 0, 5 do
                local a = i / 6 * 2 * pi + e.t
                Ent().proyectil("orbe", e.x, e.y, cos(a) * 60, sin(a) * 60, {chico = true})
            end
        end
    end
end

-- particulas propias de cada jefe (polvo, burbujas, escarcha, arena, humo, chispas)
local PARTIC = {}
local function P(...) Ent().particula(...) end
PARTIC.tejedora = function(e) if rnd() < 0.15 then P(e.x + rnd(-20, 20), e.y - rnd(0, 6), rnd(-6, 6), -rnd(8, 20), 0.9, {0.75, 0.45, 0.95, 0.8}, 1, -5) end end
PARTIC.coralon = function(e) if rnd() < 0.2 then P(e.x + rnd(-18, 18), e.y - rnd(10, 26), rnd(-5, 5), -rnd(20, 40), 1.0, {0.75, 0.95, 1, 0.8}, 2, -10) end end
PARTIC.golem = function(e) if rnd() < 0.3 then P(e.x + rnd(-30, 30), e.y - 50 - rnd(0, 10), rnd(-6, 6), rnd(10, 25), 1.4, {0.9, 0.97, 1}, 1, 10) end end
PARTIC.serpiente = function(e) end
PARTIC.sombra = function(e) if (e.alfa or 0) > 0.4 and rnd() < 0.45 then P(e.x + rnd(-8, 8), e.y - rnd(0, 20), rnd(-6, 6), -rnd(15, 35), 0.8, {0.35, 0.15, 0.55, 0.7}, 3, -10) end end
PARTIC.rey = function(e) if e.fase > 1 and rnd() < 0.35 then P(e.x + rnd(-22, 22), e.y - rnd(0, 40), rnd(-10, 10), -rnd(10, 30), 0.8, {0.85, 0.5, 1}, 1, -10) end end

function J.actualizar(e, dt)
    e.tt = e.tt - dt
    if e.inv > 0 then e.inv = e.inv - dt end
    if e.kbx ~= 0 or e.kby ~= 0 then
        Ent().mover(e, e.kbx * dt, e.kby * dt)
        e.kbx, e.kby = e.kbx * 0.8, e.kby * 0.8
        if abs(e.kbx) + abs(e.kby) < 5 then e.kbx, e.kby = 0, 0 end
    end
    if PA.Juego.introJefe then e.tt = e.tt + dt; return end
    PARTIC[e.tipo](e)
    if e.muriendo then
        e.muriendo = e.muriendo - dt
        if rnd() < 0.4 then Ent().estallido(e.x + rnd(-14, 14), e.y - rnd(0, 24), {1, 0.8, 0.4}, 6, 80); Snd.sonar("bomba", 1.3) end
        -- se deshace en luz: chispas que suben
        for i = 1, 2 do Ent().particula(e.x + rnd(-18, 18), e.y - rnd(0, 10), rnd(-8, 8), -rnd(40, 90), 0.9, {1, 1, 0.75}, 2, -30) end
        if e.muriendo <= 0 then J.morir(e) end
        return
    end
    A[e.tipo](e, dt)
end

-- contacto: ¿hace dano tocar al jefe ahora?
function J.tocaDano(e)
    if e.muriendo then return false end
    if e.tipo == "serpiente" then return e.estado == "sale" end
    if e.tipo == "sombra" then return e.alfa > 0.5 end
    if e.tipo == "rey" and e.fase == 3 then return false end
    return true
end

-- ===================================================== golpes
local function herir(e, dano, fx, fy)
    e.hp = e.hp - dano
    e.inv = 0.5
    Snd.sonar("jefe")
    Ent().estallido(e.x, e.y - 12, {1, 0.9, 0.5}, 10, 80)
    Ent().estallido(e.x, e.y - 18, {1, 1, 1}, 6, 140)
    -- (antes) PA.Juego.temblor(0.15)
    PA.Juego.temblor(0.25)
    PA.Juego.pausaGolpe = 0.1
    if fx and e.tipo ~= "coralon" and e.tipo ~= "sombra" and not (e.tipo == "rey" and e.fase > 1) then
        local dx, dy = e.x - fx, e.y - fy
        local l = max(1, sqrt(dx * dx + dy * dy))
        e.kbx, e.kby = dx / l * 120, dy / l * 120
    end
    if e.hp <= 0 then
        if e.tipo == "rey" and e.fase < 3 then
            e.fase = e.fase + 1
            e.hp = 6
            e.hpMax = 6
            e.estado = (e.fase == 2) and "flota" or "cerrado"
            e.tt = 1.5
            Snd.sonar("risa", 0.7)
            PA.Juego.temblor(0.6)
            PA.Juego.aviso((e.fase == 2) and "¡Rey Eclipse vuela!" or "¡ECLIPSE TOTAL!")
            Ent().estallido(e.x, e.y, {0.8, 0.3, 1}, 20, 120)
            return true
        end
        e.hp = 0
        e.muriendo = 1.6
        Snd.musica(nil)
    elseif e.hp <= e.hpMax / 2 and e.fase == 1 and e.tipo ~= "rey" then
        e.fase = 2
        if e.tipo == "golem" then e.placas = 1 end
    end
    return true
end

local function clink(e)
    Snd.sonar("clink")
    Ent().estallido(e.x, e.y - 12, {1, 1, 0.8}, 4, 50)
    return "bloqueo"
end

function J.golpe(e, arma, dano, fx, fy)
    if e.muriendo or e.inv > 0 then return false end
    local t = e.tipo
    if t == "tejedora" then
        if e.estado == "ojo" and (arma == "honda" or arma == "espada" or arma == "bumeran") then
            e.estado = "aturdida"; e.tt = 3; Snd.sonar("golpe", 0.6); e.inv = 0.3
            PA.Juego.aviso("¡Ahora! ¡Pégale!")
            return true
        elseif e.estado == "aturdida" and (arma == "espada" or arma == "bomba") then
            return herir(e, dano, fx, fy)
        end
        return clink(e)
    elseif t == "coralon" then
        if e.estado ~= "volteado" and (arma == "bumeran" or arma == "honda") then
            e.estado = "volteado"; e.tt = 3.2; Snd.sonar("golpe", 0.6); e.inv = 0.3
            return true
        elseif e.estado == "volteado" and (arma == "espada" or arma == "bomba") then
            return herir(e, dano, fx, fy)
        end
        return clink(e)
    elseif t == "golem" then
        if arma == "gancho" and e.placas > 0 then
            e.placas = e.placas - 1; e.inv = 0.4
            Snd.sonar("romper"); Ent().estallido(e.x, e.y - 14, {0.8, 0.9, 1}, 12, 90)
            if e.placas == 0 then PA.Juego.aviso("¡Su corazón brilla!") end
            return true
        elseif e.placas == 0 and (arma == "espada" or arma == "bomba") then
            return herir(e, dano, fx, fy)
        end
        return clink(e)
    elseif t == "serpiente" then
        if e.estado == "sale" and (arma == "espada" or arma == "honda" or arma == "bomba") then return herir(e, dano, fx, fy) end
        if e.estado == "sale" then return clink(e) end
        return false
    elseif t == "sombra" then
        if e.alfa > 0.5 and (arma == "espada" or arma == "reflejo") then return herir(e, dano, fx, fy) end
        return false
    elseif t == "rey" then
        if e.fase == 1 then
            if arma == "bomba" or e.estado == "cansado" then return herir(e, dano, fx, fy) end
            if arma == "espada" then
                local v = Ent().DIRV[e.dir]
                local dx, dy = (fx or e.x) - e.x, (fy or e.y) - e.y
                local l = max(1, sqrt(dx * dx + dy * dy))
                if (dx / l) * v[1] + (dy / l) * v[2] < 0.3 then return herir(e, dano, fx, fy) end
            end
            return clink(e)
        elseif e.fase == 2 then
            if arma == "reflejo" then e.estado = "cae"; e.tt = 2.6; Snd.sonar("golpe", 0.5); PA.Juego.aviso("¡Cayó! ¡Pégale!"); e.inv = 0.3; return true end
            if e.estado == "cae" and arma == "espada" then return herir(e, dano, fx, fy) end
            return clink(e)
        else
            if e.estado == "abierto" and (arma == "honda" or arma == "reflejo") then e.estado = "cae"; e.tt = 3; Snd.sonar("golpe", 0.5); e.inv = 0.3; return true end
            if e.estado == "cae" and (arma == "espada" or arma == "bomba") then return herir(e, dano, fx, fy) end
            return clink(e)
        end
    end
    return false
end

function J.morir(e)
    e.muerto = true
    PA.Juego.flash = 0.6
    local sv = PA.save
    local d = PA.sala.maz
    Ent().estallido(e.x, e.y - 10, {1, 1, 0.6}, 30, 140)
    Snd.sonar("cristal")
    if e.tipo == "rey" then
        sv.jefes[d] = true
        PA.Juego.finalJuego()
        return
    end
    sv.jefes[d] = true
    Ent().item("contenedor", 130, 120)
    Ent().item("cristal", 190, 120)
    local m = PA.Datos.MAZMORRAS[d]
    if m.premio and not sv.items[m.premio] then Ent().item("premio", 160, 96, {id = m.premio}) end
    PA.sala.g[11][10] = "z"
    PA.sala.sucia = true
    PA.Juego.aviso("¡Venciste a " .. (J.NOMBRES[e.tipo] or "") .. "!")
    Snd.musica(PA.Datos.MAZMORRAS[d].musica)
end

-- ===================================================== dibujar
local DIB = {}
function DIB.tejedora(e)
    D.sombra(e.x, e.y, 22, 7, 0.35)
    local y = e.y - 14
    local c = H("4a3a6a")
    D.col(H("2a1a3a"))
    lg.setLineWidth(2)
    for i = -1, 1, 2 do
        for k = 0, 3 do
            local w = sin(e.t * 10 + k) * (e.estado == "anda" and 3 or 0.5)
            local bx, by = e.x + i * 8, y + 2 + k * 2
            local mx, my = e.x + i * (18 + k * 2), y - 8 + k * 4 + w
            lg.line(bx, by, mx, my, e.x + i * (24 + k * 2), e.y + k * 2 - 4)
        end
    end
    lg.setLineWidth(1)
    D.facetas(e.x, y + 4, 14, 10, 9, c, 0, 0.45)
    D.facetas(e.x, y - 8, 9, 7, 8, H("5a4a7a"), 0, 0.4)
    D.col(H("d04a8a")); lg.polygon("fill", e.x - 4, y + 6, e.x + 4, y + 6, e.x, y + 12)
    -- ojo (punto debil)
    if e.estado == "ojo" then
        lg.setColor(1, 0.2, 0.2, 0.4 + 0.3 * sin(e.t * 12)); lg.circle("fill", e.x, y - 9, 9)
        D.col(H("ffffff")); lg.ellipse("fill", e.x, y - 9, 6, 4)
        D.col(H("e02a2a")); lg.circle("fill", e.x, y - 9, 3)
    elseif e.estado == "aturdida" then
        D.col(H("ffffff")); lg.line(e.x - 4, y - 11, e.x + 4, y - 7); lg.line(e.x - 4, y - 7, e.x + 4, y - 11)
        for i = 0, 2 do local a = e.t * 5 + i * 2.1; D.col(H("ffe04a")); lg.rectangle("fill", e.x + cos(a) * 10, y - 20 + sin(a) * 3, 2, 2) end
    else
        D.col(H("2a1a3a")); lg.line(e.x - 5, y - 9, e.x + 5, y - 9)
    end
    D.col(H("ff4a6a"))
    for i = -1, 1, 2 do lg.rectangle("fill", e.x + i * 5 - 1, y - 4, 2, 2) end
end
function DIB.coralon(e)
    D.sombra(e.x, e.y + 2, 24, 7, 0.35)
    local c = H("e8603a")
    local y = e.y - 12
    if e.estado == "volteado" then
        D.facetas(e.x, y + 4, 20, 10, 10, H("f0c0a0"), pi, 0.3)
        lg.setColor(0.4, 0.9, 1, 0.5 + 0.3 * sin(e.t * 10)); lg.circle("fill", e.x, y + 2, 7)
        D.gema(e.x, y + 4, H("4ae0ff"), 1.6)
        D.col(c, 0.8); for i = -1, 1, 2 do for k = 0, 2 do lg.line(e.x + i * 10, y, e.x + i * (18 + k * 3), y - 10 + sin(e.t * 20 + k) * 4) end end
        return
    end
    D.col(c, 0.7)
    lg.setLineWidth(2)
    for i = -1, 1, 2 do for k = 0, 2 do lg.line(e.x + i * 12, y + 6, e.x + i * (22 + k * 2), y + 10 + k * 2 + sin(e.t * 15 + k) * 2) end end
    lg.setLineWidth(1)
    D.facetas(e.x, y, 22, 12, 10, c, 0, 0.4)
    D.facetas(e.x - 4, y - 5, 8, 5, 6, H("f08a5a"), 0)
    local ab = sin(e.t * 6) * 3
    D.facetas(e.x - 26, y + 6, 8, 7, 7, c, 0); D.facetas(e.x + 26, y + 6, 8, 7, 7, c, 0)
    D.col(c, 1.2); lg.polygon("fill", e.x - 30, y + 2, e.x - 22, y - 4 - ab, e.x - 24, y + 4); lg.polygon("fill", e.x + 30, y + 2, e.x + 22, y - 4 - ab, e.x + 24, y + 4)
    D.col(H("1a1a2a")); lg.rectangle("fill", e.x - 6, y - 16, 3, 5); lg.rectangle("fill", e.x + 3, y - 16, 3, 5)
    D.col(H("ffffff")); lg.rectangle("fill", e.x - 6, y - 16, 1, 1); lg.rectangle("fill", e.x + 3, y - 16, 1, 1)
    D.col(H("c0a0ff"))
    for i = -2, 2 do D.gema(e.x + i * 6, y - 8 + abs(i) * 2, H("ff9ad0"), 0.6) end
end
function DIB.golem(e)
    local sq = (e.estado == "golpe") and (1 + sin(e.tt * 20) * 0.05) or 1
    D.sombra(e.x, e.y, 20, 6, 0.4)
    local y = e.y - 18
    local c = H("9ab8d0")
    D.facetas(e.x - 9, e.y - 4, 6, 5, 6, c, 0); D.facetas(e.x + 9, e.y - 4, 6, 5, 6, c, 0)
    D.facetas(e.x, y, 16 * sq, 14, 8, c, 0.4, 0.45)
    local brazo = (e.estado == "golpe") and -10 or 0
    D.facetas(e.x - 20, y + 4 + brazo, 7, 8, 6, H("a8c8e0"), 0); D.facetas(e.x + 20, y + 4 + brazo, 7, 8, 6, H("a8c8e0"), 0)
    D.facetas(e.x, y - 16, 8, 6, 7, H("b8d0e4"), 0)
    D.col(H("4ae0ff")); lg.rectangle("fill", e.x - 4, y - 17, 2, 2); lg.rectangle("fill", e.x + 2, y - 17, 2, 2)
    -- corazon / placas
    if e.placas > 0 then
        for i = 1, e.placas do
            local px = e.x + (i - 2) * 9
            D.col(H("6a7a90"), 1.1); lg.polygon("fill", px - 5, y - 4, px + 5, y - 4, px + 4, y + 8, px - 4, y + 8)
            D.col(H("4a5a70")); lg.rectangle("fill", px - 1, y - 2, 2, 8)
        end
    else
        lg.setColor(0.3, 0.9, 1, 0.5 + 0.3 * sin(e.t * 10)); lg.circle("fill", e.x, y + 2, 9)
        D.gema(e.x, y + 4, H("4ae0ff"), 1.5)
    end
end
function DIB.serpiente(e)
    if e.estado == "bajo" then
        lg.setColor(0.6, 0.45, 0.25, 0.6)
        lg.ellipse("fill", e.x, e.y, 14, 5)
        lg.setColor(0.8, 0.65, 0.4, 0.8); lg.ellipse("fill", e.x, e.y - 1, 8, 2)
        return
    end
    local sale = math.min(1, (2.6 - e.tt) * 4)
    D.sombra(e.x, e.y, 16, 5, 0.35)
    local c = H("d8a050")
    for i = 4, 0, -1 do
        local yy = e.y - i * 9 * sale
        local xx = e.x + sin(e.t * 3 + i) * 4
        D.facetas(xx, yy - 4, 9 - i * 0.6, 7, 8, (i % 2 == 0) and c or H("b07a30"), 0, 0.4)
    end
    local hx, hy = e.x + sin(e.t * 3 + 5) * 4, e.y - 50 * sale
    D.facetas(hx, hy, 12, 9, 8, c, 0, 0.4)
    D.col(H("ffffff")); lg.polygon("fill", hx - 6, hy + 5, hx - 4, hy + 11, hx - 2, hy + 5); lg.polygon("fill", hx + 2, hy + 5, hx + 4, hy + 11, hx + 6, hy + 5)
    lg.setColor(1, 0.3, 0.2, 0.4 + 0.3 * sin(e.t * 12)); lg.circle("fill", hx, hy - 5, 6)
    D.gema(hx, hy - 4, H("ff4a3a"), 1.1)
    D.col(H("1a1a1a")); lg.rectangle("fill", hx - 7, hy - 2, 2, 2); lg.rectangle("fill", hx + 5, hy - 2, 2, 2)
end
function DIB.sombra(e)
    local a = e.alfa
    D.sombra(e.x, e.y, 10, 4, 0.3 * a)
    local y = e.y - 18 + sin(e.t * 2) * 3
    lg.setColor(0.15, 0.08, 0.25, a)
    lg.polygon("fill", e.x - 12, y + 16, e.x - 8, y - 4, e.x, y - 14, e.x + 8, y - 4, e.x + 12, y + 16)
    lg.setColor(0.3, 0.15, 0.45, a)
    lg.polygon("fill", e.x, y - 14, e.x + 8, y - 4, e.x + 12, y + 16, e.x + 3, y + 16)
    lg.setColor(1, 0.85, 0.3, a); lg.rectangle("fill", e.x - 4, y - 6, 3, 2); lg.rectangle("fill", e.x + 1, y - 6, 3, 2)
    lg.setColor(0.8, 0.4, 1, a * (0.5 + 0.3 * sin(e.t * 8))); lg.circle("fill", e.x + 14, y + 2, 4)
    lg.setColor(0.6, 0.4, 0.9, a); lg.line(e.x + 10, y + 4, e.x + 14, y + 16)
end
function DIB.rey(e)
    if e.fase == 3 then
        D.sombra(e.x, e.y + 40, 30, 8, 0.4)
        local y = e.y
        lg.setColor(0.4, 0.1, 0.6, 0.3); lg.circle("fill", e.x, y, 36 + sin(e.t * 3) * 3)
        D.facetas(e.x, y, 26, 26, 12, H("2a1a3a"), e.t * 0.3, 0.3)
        lg.setColor(1, 0.85, 0.3, 0.9)
        for i = 0, 11 do
            local a = i / 12 * 2 * pi + e.t * 0.5
            lg.polygon("fill", e.x + cos(a) * 26, y + sin(a) * 26, e.x + cos(a + 0.12) * 34, y + sin(a + 0.12) * 34, e.x + cos(a + 0.24) * 26, y + sin(a + 0.24) * 26)
        end
        if e.estado == "abierto" then
            lg.setColor(1, 0.2, 0.3, 0.5 + 0.3 * sin(e.t * 12)); lg.circle("fill", e.x, y, 12)
            D.col(H("ffffff")); lg.ellipse("fill", e.x, y, 9, 6)
            D.col(H("e02a4a")); lg.circle("fill", e.x, y, 4)
        elseif e.estado == "cae" then
            lg.setColor(0.8, 0.4, 1, 0.6 + 0.3 * sin(e.t * 14)); lg.circle("fill", e.x, y, 10)
            D.gema(e.x, y + 3, H("d04aff"), 1.8)
        else
            D.col(H("5a3a7a")); lg.line(e.x - 8, y, e.x + 8, y)
        end
        for i = 0, 3 do
            local a = e.t * 1.6 + i * pi / 2
            local fx, fy = e.x + cos(a) * 46, e.y + sin(a) * 30 + 10
            D.facetas(fx, fy, 5, 5, 5, H("6a3a9a"), e.t * 3, 0.5)
        end
        return
    end
    local alto = (e.fase == 2) and (24 + sin(e.t * 3) * 4) or 0
    local esc = 1.6
    lg.push()
    lg.translate(e.x, e.y)
    if e.fase == 2 then D.sombra(0, 0, 10, 3, 0.3) end
    lg.translate(0, -alto)
    lg.scale(esc, esc)
    if e.estado == "cae" then lg.setColor(1, 1, 1, 1) end
    D.personaje(0, 0, e.dir or "abajo", e.t, D.SPEC.rey, {anda = (e.estado == "anda")})
    if e.fase == 1 then
        local v = PA.Ent.DIRV[e.dir or "abajo"]
        local ang = (e.estado == "carga") and -2.2 or ((e.estado == "tajo") and 0.8 or -0.6)
        if e.dir == "izq" then ang = pi - ang end
        D.espada(5, -8, ang, 13, 1)
        if e.dir ~= "arriba" then
            local sx, sy = v[1] * 6 - (e.dir == "abajo" and 5 or 0), -9 + v[2] * 2
            D.col(H("4a2a6a"), 1.1); lg.polygon("fill", sx - 3, sy - 5, sx + 3, sy - 5, sx + 3, sy + 2, sx, sy + 5, sx - 3, sy + 2)
            D.col(H("ffcf3a")); lg.rectangle("fill", sx - 1, sy - 2, 2, 2)
        end
    end
    lg.pop()
    if e.estado == "cansado" or e.estado == "cae" then
        for i = 0, 2 do local a = e.t * 5 + i * 2.1; D.col(H("ffe04a")); lg.rectangle("fill", e.x + cos(a) * 10, e.y - 46 - alto + sin(a) * 3, 2, 2) end
    end
end

function J.dibujar(e)
    if e.inv > 0 and floor(e.inv * 30) % 2 == 0 then
        lg.setColor(1, 1, 1, 0.5); lg.circle("fill", e.x, e.y - 14, 18)
    end
    DIB[e.tipo](e)
end

return J
