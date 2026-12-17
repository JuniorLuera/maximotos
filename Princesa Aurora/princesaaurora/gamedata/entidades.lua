-- Enemigos, NPCs, proyectiles, objetos y particulas
local Ent = {}
local lg = love.graphics
local D = require("dibujo3d")
local Sala = require("sala")
local Snd = require("sonido")
local H = D.hex
local floor, min, max, abs, sqrt, sin, cos, pi, atan2 = math.floor, math.min, math.max, math.abs, math.sqrt, math.sin, math.cos, math.pi, math.atan2
local rnd = love.math.random
local TS = 16

Ent.lista = {}
Ent.part = {}

-- ===================================================== colision con baldosas
function Ent.chocaCaja(x, y, hw, hh, volador, fantasma)
    local s = PA.sala
    if not s then return false end
    if fantasma then
        return x < 18 or x > 302 or y < 20 or y > 220
    end
    local x1, x2 = floor((x - hw) / TS) + 1, floor((x + hw - 0.01) / TS) + 1
    local y1, y2 = floor((y - hh) / TS) + 1, floor((y - 0.01) / TS) + 1
    for ty = y1, y2 do
        for tx = x1, x2 do
            local t = Sala.tipo(s, tx, ty)
            if t == "muro" then return true, tx, ty end
            if not volador and (t == "agua" or t == "foso" or t == "fuera") then return true, tx, ty end
            if volador and t == "fuera" then return true, tx, ty end
        end
    end
    return false
end

-- mover con deslizamiento; devuelve si choco
function Ent.mover(e, dx, dy)
    local hw, hh = e.hw or 5, e.hh or 6
    local choco = false
    if dx ~= 0 then
        if not Ent.chocaCaja(e.x + dx, e.y, hw, hh, e.volador, e.atraviesa) then e.x = e.x + dx else choco = true end
    end
    if dy ~= 0 then
        if not Ent.chocaCaja(e.x, e.y + dy, hw, hh, e.volador, e.atraviesa) then e.y = e.y + dy else choco = true end
    end
    return choco
end

local DIRV = {arriba = {0, -1}, abajo = {0, 1}, izq = {-1, 0}, der = {1, 0}}
Ent.DIRV = DIRV
local DIRS = {"arriba", "abajo", "izq", "der"}
local function dirHacia(dx, dy)
    if abs(dx) > abs(dy) then return dx > 0 and "der" or "izq" end
    return dy > 0 and "abajo" or "arriba"
end
Ent.dirHacia = dirHacia
local function dist(a, b) local dx, dy = a.x - b.x, a.y - b.y; return sqrt(dx * dx + dy * dy), dx, dy end
Ent.dist = dist

-- ===================================================== particulas
function Ent.particula(x, y, vx, vy, vida, c, tam, grav)
    if #Ent.part > 140 then return end
    Ent.part[#Ent.part + 1] = {x = x, y = y, y0 = y, vx = vx, vy = vy, vida = vida, max = vida, c = c, tam = tam or 2, grav = grav or 0}
end
function Ent.estallido(x, y, c, n, vel)
    for i = 1, n or 8 do
        local a = rnd() * 2 * pi
        local v = (vel or 50) * (0.4 + rnd() * 0.6)
        Ent.particula(x, y, cos(a) * v, sin(a) * v - 20, 0.35 + rnd() * 0.3, c, 2 + floor(rnd() * 2), 120)
    end
end
function Ent.humo(x, y, n)
    for i = 1, n or 6 do
        Ent.particula(x + rnd(-6, 6), y + rnd(-4, 2), rnd(-15, 15), -rnd(10, 30), 0.5 + rnd() * 0.3, {0.9, 0.9, 0.95, 0.8}, 3, -10)
    end
end
function Ent.actualizarParticulas(dt)
    local P = Ent.part
    local i = 1
    while i <= #P do
        local p = P[i]
        p.vida = p.vida - dt
        if p.vida <= 0 then P[i] = P[#P]; P[#P] = nil
        else
            p.vy = p.vy + p.grav * dt
            p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt
            i = i + 1
        end
    end
end
function Ent.dibujarParticulas()
    for _, p in ipairs(Ent.part) do
        local a = min(1, p.vida / p.max * 2)
        lg.setColor(p.c[1], p.c[2], p.c[3], (p.c[4] or 1) * a)
        lg.rectangle("fill", floor(p.x), floor(p.y), p.tam, p.tam)
    end
end

-- ===================================================== base
local function agregar(e)
    e.t = e.t or 0
    e.aturdido = 0
    e.inv = 0
    e.kbx, e.kby = 0, 0
    Ent.lista[#Ent.lista + 1] = e
    return e
end
Ent.agregar = agregar

-- ===================================================== enemigos
local E = {}
Ent.TIPOS = E

E.babosa = {hp = 2, dano = 1,
    iniciar = function(e) e.vx, e.vy = 0, 0; e.cambio = 0 end,
    act = function(e, dt)
        e.cambio = e.cambio - dt
        if e.cambio <= 0 then
            e.cambio = 0.8 + rnd() * 1.4
            local d = DIRV[DIRS[rnd(1, 4)]]
            local v = e.rapida and 40 or 16
            e.vx, e.vy = d[1] * v, d[2] * v
            if rnd() < 0.3 then e.vx, e.vy = 0, 0 end
        end
        if Ent.mover(e, e.vx * dt, e.vy * dt) then e.cambio = 0 end
    end,
    dib = function(e)
        local sq = 1 + sin(e.t * 8) * 0.12
        local c = e.color or ((PA.sala and PA.sala.region == "bosque") and H("5ad04a") or H("4a9ae8"))
        D.sombra(e.x, e.y, 7, 2.5, 0.3)
        D.facetas(e.x, e.y - 5 * sq, 7 / sq, 5 * sq, 7, c, pi, 0.4)
        D.col(H("ffffff")); lg.rectangle("fill", e.x - 3, e.y - 7, 2, 2); lg.rectangle("fill", e.x + 1, e.y - 7, 2, 2)
        D.col(H("1a1a2a")); lg.rectangle("fill", e.x - 3, e.y - 6, 1, 1); lg.rectangle("fill", e.x + 2, e.y - 6, 1, 1)
    end}

E.aranita = {hp = 1, dano = 1, base = "babosa",
    iniciar = function(e) e.vx, e.vy = 0, 0; e.cambio = 0; e.rapida = true end,
    act = function(e, dt) E.babosa.act(e, dt) end,
    dib = function(e)
        D.sombra(e.x, e.y, 5, 2, 0.3)
        D.facetas(e.x, e.y - 4, 5, 4, 6, H("4a3a5a"), 0, 0.4)
        D.col(H("2a1a3a"))
        for i = -1, 1, 2 do for k = 0, 1 do lg.line(e.x + i * 3, e.y - 4 + k * 2, e.x + i * 7, e.y - 1 + k * 2 + sin(e.t * 20) ) end end
        D.col(H("ff3a3a")); lg.rectangle("fill", e.x - 2, e.y - 6, 1, 1); lg.rectangle("fill", e.x + 1, e.y - 6, 1, 1)
    end}

E.murcielago = {hp = 1, dano = 1, volador = true,
    iniciar = function(e) e.despierto = false; e.fase = rnd() * 6 end,
    act = function(e, dt)
        local j = PA.jug
        local d, dx, dy = dist(j, e)
        if not e.despierto then if d < 80 then e.despierto = true end; return end
        local a = atan2(dy, dx) + sin(e.t * 3 + e.fase) * 1.1
        Ent.mover(e, cos(a) * 46 * dt, sin(a) * 46 * dt)
    end,
    dib = function(e)
        local yy = e.y - 10 - (e.despierto and sin(e.t * 6) * 3 or 0)
        D.sombra(e.x, e.y, 5, 2, 0.25)
        local al = e.despierto and sin(e.t * 25) * 5 or 2
        D.col(H("5a3a7a"), 0.8); lg.polygon("fill", e.x - 2, yy, e.x - 10, yy - al, e.x - 7, yy + 3)
        D.col(H("5a3a7a"), 1.1); lg.polygon("fill", e.x + 2, yy, e.x + 10, yy - al, e.x + 7, yy + 3)
        D.facetas(e.x, yy, 4, 4, 6, H("4a2a6a"), 0, 0.4)
        D.col(H("ffd23a")); lg.rectangle("fill", e.x - 2, yy - 1, 1, 1); lg.rectangle("fill", e.x + 1, yy - 1, 1, 1)
    end}

E.hongo = {hp = 2, dano = 1,
    iniciar = function(e) e.salto = 1 + rnd(); e.alto = 0; e.sv = nil end,
    act = function(e, dt)
        if e.sv then
            e.st = e.st + dt
            local p = e.st / 0.45
            e.alto = sin(min(1, p) * pi) * 12
            Ent.mover(e, e.sv[1] * dt, e.sv[2] * dt)
            if p >= 1 then e.sv = nil; e.alto = 0; e.salto = 0.9 + rnd() * 0.6; Ent.humo(e.x, e.y, 2) end
        else
            e.salto = e.salto - dt
            if e.salto <= 0 then
                local d, dx, dy = dist(PA.jug, e)
                local v = min(80, d / 0.45)
                d = max(d, 1)
                e.sv = {dx / d * v, dy / d * v}
                e.st = 0
            end
        end
    end,
    dib = function(e)
        D.sombra(e.x, e.y, 6, 2.5, 0.3 - e.alto * 0.01)
        local y = e.y - e.alto
        D.col(H("f0e0c0"), 1.05); lg.rectangle("fill", e.x - 3, y - 7, 6, 7)
        D.col(H("1a1a2a")); lg.rectangle("fill", e.x - 2, y - 5, 1, 2); lg.rectangle("fill", e.x + 1, y - 5, 1, 2)
        D.facetas(e.x, y - 9, 8, 5, 8, H("d04a3a"), 0, 0.35)
        D.col(H("ffffff")); lg.rectangle("fill", e.x - 4, y - 12, 2, 2); lg.rectangle("fill", e.x + 3, y - 10, 2, 2)
    end}

E.escarabajo = {hp = 3, dano = 2, frente = true,
    iniciar = function(e) e.dir = "abajo"; e.modo = "anda"; e.cambio = 0; e.carga = nil end,
    act = function(e, dt)
        local j = PA.jug
        if e.modo == "carga" then
            local v = DIRV[e.dir]
            if Ent.mover(e, v[1] * 115 * dt, v[2] * 115 * dt) then e.modo = "mareado"; e.aturdido = 1.3; Snd.sonar("golpe", 0.7); Ent.humo(e.x, e.y, 4) end
            return
        end
        e.modo = "anda"
        local _, dx, dy = dist(j, e)
        if (abs(dx) < 8 and abs(dy) < 130) or (abs(dy) < 8 and abs(dx) < 130) then
            e.dir = dirHacia(dx, dy); e.modo = "carga"; return
        end
        e.cambio = e.cambio - dt
        if e.cambio <= 0 then e.cambio = 1 + rnd(); e.dir = DIRS[rnd(1, 4)] end
        local v = DIRV[e.dir]
        if Ent.mover(e, v[1] * 16 * dt, v[2] * 16 * dt) then e.cambio = 0 end
    end,
    dib = function(e)
        D.sombra(e.x, e.y, 8, 3, 0.3)
        local v = DIRV[e.dir]
        D.facetas(e.x, e.y - 6, 8, 6, 8, H("2a6a7a"), 0, 0.5)
        D.col(H("1a3a4a")); lg.line(e.x, e.y - 12, e.x, e.y - 1)
        D.col(H("ffd23a")); lg.polygon("fill", e.x + v[1] * 6, e.y - 6 + v[2] * 4, e.x + v[1] * 12 - v[2] * 2, e.y - 8 + v[2] * 9, e.x + v[1] * 6 + v[2] * 3, e.y - 6 + v[2] * 4 + v[1] * 2)
        if e.aturdido > 0 then D.col(H("ffffff")); lg.circle("line", e.x + sin(e.t * 9) * 5, e.y - 16, 1.5) end
    end}

E.pico = {hp = 2, dano = 1,
    iniciar = function(e) e.dir = "abajo"; e.cambio = 0; e.tiro = 1.5 + rnd() end,
    act = function(e, dt)
        local j = PA.jug
        local _, dx, dy = dist(j, e)
        e.tiro = e.tiro - dt
        if e.tiro <= 0 and ((abs(dx) < 10 and abs(dy) < 160) or (abs(dy) < 10 and abs(dx) < 160)) then
            e.dir = dirHacia(dx, dy)
            local v = DIRV[e.dir]
            Ent.proyectil("semilla", e.x + v[1] * 6, e.y - 6 + v[2] * 6, v[1] * 110, v[2] * 110)
            e.tiro = 2.2
            Snd.sonar("honda", 0.6)
            return
        end
        e.cambio = e.cambio - dt
        if e.cambio <= 0 then e.cambio = 0.8 + rnd() * 1.2; e.dir = DIRS[rnd(1, 4)]; e.para = rnd() < 0.3 end
        if not e.para then
            local v = DIRV[e.dir]
            if Ent.mover(e, v[1] * 22 * dt, v[2] * 22 * dt) then e.cambio = 0 end
        end
    end,
    dib = function(e)
        D.sombra(e.x, e.y, 7, 2.5, 0.3)
        local v = DIRV[e.dir]
        D.facetas(e.x, e.y - 7, 7, 6, 7, H("8a4ac0"), 0, 0.4)
        D.facetas(e.x + v[1] * 6, e.y - 7 + v[2] * 4, 3, 3, 6, H("b07ae0"), 0, 0.3)
        D.col(H("ffffff"))
        if e.dir ~= "arriba" then lg.rectangle("fill", e.x - 3 + v[1] * 2, e.y - 10, 2, 2); lg.rectangle("fill", e.x + 1 + v[1] * 2, e.y - 10, 2, 2) end
        D.col(H("4ad04a")); lg.polygon("fill", e.x - 2, e.y - 13, e.x, e.y - 18, e.x + 2, e.y - 13)
    end}

E.fantasma = {hp = 2, dano = 1, volador = true, atraviesa = true,
    iniciar = function(e) e.alfa = 0.2 end,
    act = function(e, dt)
        local j = PA.jug
        local d, dx, dy = dist(j, e)
        d = max(d, 1)
        Ent.mover(e, dx / d * 20 * dt, dy / d * 20 * dt)
        local visible = Ent.iluminado(e.x, e.y)
        e.alfa = e.alfa + ((visible and 0.9 or 0.12) - e.alfa) * min(1, dt * 4)
        e.intocable = e.alfa < 0.5
    end,
    dib = function(e)
        local y = e.y - 10 + sin(e.t * 3) * 2
        D.sombra(e.x, e.y, 5, 2, 0.15 * e.alfa)
        lg.setColor(0.92, 0.95, 1, e.alfa)
        lg.polygon("fill", e.x - 7, y + 6, e.x - 7, y - 2, e.x - 4, y - 7, e.x + 4, y - 7, e.x + 7, y - 2, e.x + 7, y + 6)
        for i = 0, 2 do
            local ox = e.x - 7 + i * 5
            lg.polygon("fill", ox, y + 6, ox + 5, y + 6, ox + 2.5, y + 9 + sin(e.t * 6 + i) * 1.5)
        end
        lg.setColor(0.7, 0.75, 0.9, e.alfa); lg.polygon("fill", e.x + 2, y - 7, e.x + 7, y - 2, e.x + 7, y + 6, e.x + 3, y + 6)
        lg.setColor(0.1, 0.1, 0.2, e.alfa); lg.rectangle("fill", e.x - 4, y - 3, 2, 3); lg.rectangle("fill", e.x + 2, y - 3, 2, 3)
        lg.ellipse("fill", e.x, y + 2, 2, 1.5)
    end}

E.esqueleto = {hp = 3, dano = 1,
    iniciar = function(e) e.dir = "abajo"; e.tiro = 2 + rnd(); e.cambio = 0; e.huida = 0 end,
    act = function(e, dt)
        local j = PA.jug
        local d, dx, dy = dist(j, e)
        e.dir = dirHacia(dx, dy)
        if e.huida > 0 then
            e.huida = e.huida - dt
            Ent.mover(e, -dx / max(d, 1) * 90 * dt, -dy / max(d, 1) * 90 * dt)
            e.alto = sin((1 - e.huida / 0.35) * pi) * 8
            return
        end
        e.alto = 0
        if d < 34 and rnd() < 0.04 then e.huida = 0.35; return end
        e.tiro = e.tiro - dt
        if e.tiro <= 0 and d < 150 then
            e.tiro = 2.4
            Ent.proyectil("hueso", e.x, e.y - 10, dx / max(d, 1) * 80, dy / max(d, 1) * 80)
            return
        end
        e.cambio = e.cambio - dt
        if e.cambio <= 0 then e.cambio = 0.7 + rnd(); e.mv = DIRS[rnd(1, 4)] end
        local v = DIRV[e.mv or "abajo"]
        if Ent.mover(e, v[1] * 20 * dt, v[2] * 20 * dt) then e.cambio = 0 end
    end,
    dib = function(e)
        D.personaje(e.x, e.y, e.dir, e.t, Ent.SPEC_ESQ, {anda = true, alto = e.alto or 0})
    end}
Ent.SPEC_ESQ = {piel = H("f0f0e8"), ropa = H("d8d8d0"), pelo = H("f0f0e8"), pantalon = H("c8c8c0"), tipo = "calavera"}

E.cangrejo = {hp = 2, dano = 1,
    iniciar = function(e) e.vx = (rnd() < 0.5) and -50 or 50; e.ciclo = 1 end,
    act = function(e, dt)
        e.ciclo = e.ciclo - dt
        if e.ciclo < 0 then
            if e.ciclo < -0.6 then e.ciclo = 0.6 + rnd() * 0.8; e.vx = (rnd() < 0.5) and -55 or 55 end
            return
        end
        if Ent.mover(e, e.vx * dt, 0) then e.vx = -e.vx end
    end,
    dib = function(e)
        D.sombra(e.x, e.y, 8, 2.5, 0.3)
        local c = H("e8603a")
        local p = (e.ciclo > 0) and sin(e.t * 20) * 1.5 or 0
        D.col(c, 0.75)
        for i = -1, 1, 2 do for k = 0, 2 do lg.line(e.x + i * 4, e.y - 4, e.x + i * (8 + k), e.y - 1 + k + p * i) end end
        D.facetas(e.x, e.y - 6, 7, 5, 7, c, 0, 0.4)
        D.facetas(e.x - 9, e.y - 9, 3, 3, 5, c, 0); D.facetas(e.x + 9, e.y - 9, 3, 3, 5, c, 0)
        D.col(H("1a1a2a")); lg.rectangle("fill", e.x - 3, e.y - 12, 2, 3); lg.rectangle("fill", e.x + 1, e.y - 12, 2, 3)
    end}

E.bolanieve = {hp = 2, dano = 1,
    iniciar = function(e) e.tam = 4; e.vel = 20 end,
    act = function(e, dt)
        local d, dx, dy = dist(PA.jug, e)
        e.vel = min(75, e.vel + dt * 18)
        e.tam = min(9, e.tam + dt * 1.5)
        e.hw, e.hh = e.tam * 0.7, e.tam
        d = max(d, 1)
        if Ent.mover(e, dx / d * e.vel * dt, dy / d * e.vel * dt) and e.vel > 40 then
            Ent.estallido(e.x, e.y - 5, {1, 1, 1}, 12, 60); Snd.sonar("romper"); e.muerto = true; e.sinPremio = true
        end
    end,
    dib = function(e)
        D.sombra(e.x, e.y, e.tam, e.tam * 0.4, 0.25)
        D.facetas(e.x, e.y - e.tam, e.tam, e.tam, 8, H("f4f8ff"), e.t * 4, 0.35)
        D.col(H("2a3a5a")); lg.rectangle("fill", e.x - 3, e.y - e.tam - 2, 2, 2); lg.rectangle("fill", e.x + 1, e.y - e.tam - 2, 2, 2)
    end}

E.salamandra = {hp = 3, dano = 2,
    iniciar = function(e) e.dir = "abajo"; e.cambio = 0; e.tiro = 2 + rnd() end,
    act = function(e, dt)
        local d, dx, dy = dist(PA.jug, e)
        e.tiro = e.tiro - dt
        if e.tiro <= 0 and d < 170 then
            e.tiro = 2.6
            e.dir = dirHacia(dx, dy)
            Ent.proyectil("fuego", e.x, e.y - 6, dx / max(d, 1) * 95, dy / max(d, 1) * 95)
            Snd.sonar("antorcha", 1.4)
            return
        end
        e.cambio = e.cambio - dt
        if e.cambio <= 0 then e.cambio = 0.6 + rnd(); e.dir = DIRS[rnd(1, 4)] end
        local v = DIRV[e.dir]
        if Ent.mover(e, v[1] * 24 * dt, v[2] * 24 * dt) then e.cambio = 0 end
    end,
    dib = function(e)
        D.sombra(e.x, e.y, 8, 2.5, 0.3)
        local v = DIRV[e.dir]
        local c = H("f08a2a")
        local hor = (v[1] ~= 0)
        lg.push(); lg.translate(e.x, e.y - 5)
        if hor then
            D.col(c, 0.8); lg.polygon("fill", -v[1] * 4, 0, -v[1] * 13, 2 + sin(e.t * 10) * 2, -v[1] * 4, 3)
            D.facetas(0, 0, 7, 4, 7, c, 0)
            D.facetas(v[1] * 7, -1, 4, 3, 6, c, 0)
            D.col(H("1a1a1a")); lg.rectangle("fill", v[1] * 8, -3, 1, 1)
        else
            D.col(c, 0.8); lg.polygon("fill", -2, -v[2] * 4, 2 + sin(e.t * 10) * 2, -v[2] * 13, 3, -v[2] * 4)
            D.facetas(0, 0, 4, 7, 7, c, 0)
            D.facetas(0, v[2] * 6, 3, 3, 6, c, 0)
            D.col(H("1a1a1a")); lg.rectangle("fill", -2, v[2] * 6 - 1, 1, 1); lg.rectangle("fill", 1, v[2] * 6 - 1, 1, 1)
        end
        D.col(H("ffd23a")); lg.rectangle("fill", -2, -2, 2, 1); lg.rectangle("fill", 2, 1, 2, 1)
        lg.pop()
    end}

E.ojopiedra = {hp = 2, dano = 1, fijo = true,
    iniciar = function(e) e.ciclo = rnd() * 2; e.abierto = false end,
    act = function(e, dt)
        e.ciclo = e.ciclo + dt
        local c = e.ciclo % 3.6
        local antes = e.abierto
        e.abierto = c > 2
        e.intocable = not e.abierto
        if e.abierto and not antes then
            local d, dx, dy = dist(PA.jug, e)
            Ent.proyectil("orbe", e.x, e.y - 8, dx / max(d, 1) * 85, dy / max(d, 1) * 85, {chico = true})
        end
    end,
    dib = function(e)
        D.bloque(e.x - 8, e.y - 12, 16, 12, 6, H("8a8090"), H("5a5060"), true)
        local yy = e.y - 12
        if e.abierto then
            D.col(H("ffffff")); lg.ellipse("fill", e.x, yy, 5, 3.5)
            D.col(H("d02a4a")); lg.circle("fill", e.x, yy, 2.2)
        else
            D.col(H("5a5060")); lg.line(e.x - 5, yy, e.x + 5, yy)
        end
    end}

E.caballero = {hp = 5, dano = 2, frente = true,
    iniciar = function(e) e.dir = "abajo" end,
    act = function(e, dt)
        local d, dx, dy = dist(PA.jug, e)
        e.dir = dirHacia(dx, dy)
        d = max(d, 1)
        Ent.mover(e, dx / d * 24 * dt, dy / d * 24 * dt)
    end,
    dib = function(e)
        D.personaje(e.x, e.y, e.dir, e.t, Ent.SPEC_CAB, {anda = true})
        local v = DIRV[e.dir]
        if e.dir ~= "arriba" then
            local sx, sy = e.x + v[1] * 6 + (e.dir == "abajo" and 4 or 0), e.y - 9 + v[2] * 3
            D.col(H("6a6a80"), 1.1); lg.polygon("fill", sx - 3, sy - 5, sx + 3, sy - 5, sx + 3, sy + 2, sx, sy + 5, sx - 3, sy + 2)
            D.col(H("d04aff")); lg.rectangle("fill", sx - 1, sy - 2, 2, 2)
        end
    end}
Ent.SPEC_CAB = {piel = H("3a3050"), ropa = H("4a4060"), pelo = H("2a2040"), pantalon = H("2a2040"), tipo = "casco"}

function Ent.crearEnemigo(id, x, y)
    local T = E[id]
    local e = {clase = "enemigo", tipo = id, x = x, y = y, hp = T.hp, hpMax = T.hp, dano = T.dano, volador = T.volador, atraviesa = T.atraviesa,
        hw = 5, hh = 6, dir = "abajo"}
    if T.iniciar then T.iniciar(e) end
    return agregar(e)
end

function Ent.iluminado(x, y)
    local s = PA.sala
    if not s or not s.oscuro then return true end
    local j = PA.jug
    local dx, dy = x - j.x, y - j.y
    local r = PA.radioLuz()
    if dx * dx + dy * dy < r * r then return true end
    if s.antorchas then
        for k, enc in pairs(s.antorchas) do
            if enc then
                local tx, ty = k:match("(%d+),(%d+)")
                local ax, ay = (tonumber(tx) - 0.5) * TS, (tonumber(ty) - 0.5) * TS
                if (x - ax) ^ 2 + (y - ay) ^ 2 < 60 * 60 then return true end
            end
        end
    end
    return false
end

-- danar a un enemigo. arma: espada, honda, bumeran, gancho, bomba, reflejo
function Ent.danar(e, arma, dano, desdeX, desdeY)
    if e.muerto or e.inv > 0 then return false end
    if e.clase == "jefe" then return PA.Jefes.golpe(e, arma, dano, desdeX, desdeY) end
    if e.intocable then if arma == "espada" then Snd.sonar("clink") end; return false end
    local T = E[e.tipo]
    -- frente blindado
    if T.frente and e.aturdido <= 0 and (arma == "espada" or arma == "honda") then
        local v = DIRV[e.dir or "abajo"]
        local dx, dy = (desdeX or e.x) - e.x, (desdeY or e.y) - e.y
        local l = max(1, sqrt(dx * dx + dy * dy))
        if (dx / l) * v[1] + (dy / l) * v[2] > 0.5 then
            Snd.sonar("clink")
            Ent.estallido(e.x + v[1] * 6, e.y - 6 + v[2] * 6, {1, 1, 0.7}, 4, 40)
            return "bloqueo"
        end
    end
    if arma == "bumeran" or (arma == "gancho" and e.hpMax > 1) then
        e.aturdido = 2.2
        Snd.sonar("golpe", 1.4)
        if e.hpMax > 1 then return true end
    end
    e.hp = e.hp - dano
    e.inv = 0.35
    local dx, dy = e.x - (desdeX or e.x), e.y - (desdeY or e.y)
    local l = max(1, sqrt(dx * dx + dy * dy))
    e.kbx, e.kby = dx / l * 160, dy / l * 160
    Snd.sonar("golpe")
    if e.hp <= 0 then
        e.muerto = true
        Snd.sonar("muere")
        Ent.estallido(e.x, e.y - 6, {1, 0.9, 0.6}, 10, 70)
        Ent.humo(e.x, e.y, 5)
        if PA.Juego and PA.Juego.destello then PA.Juego.destello(e.x / 16, e.y / 16, 0.4, 0.8, {1, 0.9, 0.6}, 0.3) end
        PA.save.vencidos = (PA.save.vencidos or 0) + 1
        if not e.sinPremio then Ent.soltarPremio(e.x, e.y) end
    end
    return true
end

function Ent.soltarPremio(x, y)
    local r = rnd()
    local j = PA.save
    if r < 0.28 then Ent.item("gema1", x, y)
    elseif r < 0.36 then Ent.item("gema5", x, y)
    elseif r < 0.48 and j.vida < j.vidaMax * 2 then Ent.item("corazon", x, y)
    elseif r < 0.54 and j.items.bombas then Ent.item("bomba", x, y)
    end
end

-- ===================================================== NPCs
function Ent.crearNPC(id, x, y)
    local spec = D.SPEC[id] or D.SPEC.abuelo
    if id == "joven" then spec = D.SPEC.joven
    elseif id == "ninapasado" then spec = D.SPEC.nina
    elseif id == "tenderapasado" then spec = D.SPEC.tendera end
    local e = {clase = "npc", tipo = id, x = x, y = y, spec = spec, dir = "abajo", hw = 6, hh = 6, solido = true}
    if id == "perro" then e.perro = true end
    return agregar(e)
end

-- ===================================================== proyectiles
function Ent.proyectil(tipo, x, y, vx, vy, extra)
    local e = {clase = "proy", tipo = tipo, x = x, y = y, vx = vx, vy = vy, vida = 3, enemigo = true, alto = 0}
    if extra then for k, v in pairs(extra) do e[k] = v end end
    if tipo == "piedra" or tipo == "bumeran" or tipo == "gancho" or tipo == "reflejo" then e.enemigo = false end
    if tipo == "hueso" then e.giro = 0 end
    return agregar(e)
end

-- ===================================================== objetos que se recogen
function Ent.item(tipo, x, y, extra)
    local e = {clase = "item", tipo = tipo, x = x, y = y, vida = 10, salto = 0.3}
    if tipo == "contenedor" or tipo == "cristal" or tipo == "premio" or tipo == "llave" or tipo == "llavejefe" then e.vida = nil; e.salto = 0 end
    if extra then for k, v in pairs(extra) do e[k] = v end end
    return agregar(e)
end

-- bomba puesta por Maximo
function Ent.bomba(x, y)
    local e = {clase = "bomba", x = x, y = y, mecha = 1.6}
    Snd.sonar("mecha")
    return agregar(e)
end

-- ===================================================== actualizar
function Ent.actualizar(dt)
    local L = Ent.lista
    for i = 1, #L do
        local e = L[i]
        if not e.muerto then
            e.t = e.t + dt
            if e.inv > 0 then e.inv = e.inv - dt end
            if e.clase == "enemigo" then
                if e.kbx ~= 0 or e.kby ~= 0 then
                    Ent.mover(e, e.kbx * dt, e.kby * dt)
                    e.kbx, e.kby = e.kbx * 0.82, e.kby * 0.82
                    if abs(e.kbx) + abs(e.kby) < 5 then e.kbx, e.kby = 0, 0 end
                end
                if e.aturdido > 0 then e.aturdido = e.aturdido - dt
                else E[e.tipo].act(e, dt) end
            elseif e.clase == "jefe" then
                PA.Jefes.actualizar(e, dt)
            elseif e.clase == "proy" then
                PA.Juego.actualizarProyectil(e, dt)
            elseif e.clase == "item" then
                if e.vida then
                    e.vida = e.vida - dt
                    if e.vida <= 0 then e.muerto = true end
                end
                if e.salto > 0 then e.salto = e.salto - dt end
            elseif e.clase == "bomba" then
                e.mecha = e.mecha - dt
                if rnd() < 0.3 then Ent.particula(e.x + 3, e.y - 13, rnd(-10, 10), -20, 0.3, {1, 0.8, 0.2}, 1, 0) end
                if e.mecha <= 0 then e.muerto = true; PA.Juego.explotar(e.x, e.y - 4) end
            elseif e.clase == "npc" then
                local j = PA.jug
                local _, dx, dy = dist(j, e)
                if abs(dx) + abs(dy) < 50 then e.dir = dirHacia(dx, dy) end
            end
        end
    end
    -- limpiar muertos
    local j = 1
    for i = 1, #L do
        if not L[i].muerto then L[j] = L[i]; j = j + 1 end
    end
    for i = j, #L do L[i] = nil end
    Ent.actualizarParticulas(dt)
end

-- ===================================================== dibujar
local function dibujarProy(e)
    local t = e.tipo
    if t == "piedra" then
        D.sombra(e.x, e.y + 6, 2, 1, 0.3); D.col(H("a0a0a8")); lg.circle("fill", e.x, e.y, 2)
    elseif t == "semilla" then
        D.sombra(e.x, e.y + 6, 2, 1, 0.3); D.col(H("8a5a2a")); lg.ellipse("fill", e.x, e.y, 3, 2.5); D.col(H("c08a4a")); lg.rectangle("fill", e.x - 1, e.y - 2, 1, 1)
    elseif t == "hueso" then
        D.sombra(e.x, e.y + 8, 3, 1, 0.3)
        lg.push(); lg.translate(e.x, e.y); lg.rotate(e.t * 12)
        D.col(H("f0f0e0")); lg.rectangle("fill", -4, -1, 8, 2); lg.circle("fill", -4, 0, 2); lg.circle("fill", 4, 0, 2)
        lg.pop()
    elseif t == "fuego" then
        D.col(H("ff8a2a")); lg.circle("fill", e.x, e.y, 4); D.col(H("ffe04a")); lg.circle("fill", e.x, e.y, 2)
        lg.setColor(1, 0.6, 0.2, 0.3); lg.circle("fill", e.x, e.y, 7)
    elseif t == "burbuja" then
        lg.setColor(0.7, 0.9, 1, 0.7); lg.circle("line", e.x, e.y, 4); lg.setColor(1, 1, 1, 0.8); lg.rectangle("fill", e.x - 2, e.y - 2, 1, 1)
    elseif t == "orbe" or t == "reflejo" then
        local r = e.chico and 3 or 5
        local c = (t == "reflejo") and {1, 0.9, 0.3} or {0.8, 0.3, 1}
        lg.setColor(c[1], c[2], c[3], 0.35); lg.circle("fill", e.x, e.y, r + 3)
        lg.setColor(c[1], c[2], c[3], 1); lg.circle("fill", e.x, e.y, r)
        lg.setColor(1, 1, 1, 0.9); lg.circle("fill", e.x - 1, e.y - 1, r * 0.4)
    elseif t == "tela" then
        lg.setColor(0.95, 0.95, 1, 0.9); lg.circle("line", e.x, e.y, 4); lg.line(e.x - 5, e.y, e.x + 5, e.y); lg.line(e.x, e.y - 5, e.x, e.y + 5)
    elseif t == "hielo" then
        D.sombra(e.sx or e.x, e.sy or e.y, 6, 2, 0.4)
        if e.cae then D.col(H("cfeaff")); lg.polygon("fill", e.x - 4, e.y - 8, e.x + 4, e.y - 8, e.x, e.y + 4) end
    elseif t == "bumeran" then
        lg.push(); lg.translate(e.x, e.y); lg.rotate(e.t * 18)
        D.icono("bumeran", 0, 0, 0.9)
        lg.pop()
    elseif t == "gancho" then
        local j = PA.jug
        D.col(H("9aa0b0")); lg.setLineWidth(1)
        local n = 6
        for i = 1, n do
            local f = i / (n + 1)
            lg.rectangle("fill", j.x + (e.x - j.x) * f - 1, (j.y - 8) + (e.y - (j.y - 8)) * f - 1, 2, 2)
        end
        D.col(H("dfe8f0")); lg.circle("fill", e.x, e.y, 3)
    end
end

local function dibujarItem(e)
    if e.vida and e.vida < 2.5 and floor(e.vida * 10) % 2 == 0 then return end
    local b = sin((e.t or 0) * 4) * 1.5 - 3
    local t = e.tipo
    D.sombra(e.x, e.y, 4, 1.5, 0.3)
    if t == "gema1" then D.gema(e.x, e.y + b - 3, H("4ad04a"))
    elseif t == "gema5" then D.gema(e.x, e.y + b - 3, H("4a8aff"))
    elseif t == "gema20" then D.gema(e.x, e.y + b - 3, H("ff4a6a"), 1.3)
    elseif t == "corazon" then D.corazon(e.x, e.y + b - 3, 1, 0.8)
    elseif t == "bomba" then D.icono("bombas", e.x, e.y + b - 4, 0.8)
    elseif t == "contenedor" then
        lg.setColor(1, 0.8, 0.9, 0.3 + 0.2 * sin(e.t * 5)); lg.circle("fill", e.x, e.y + b - 6, 10)
        D.corazon(e.x, e.y + b - 6, 1, 1.4)
    elseif t == "cristal" then
        lg.setColor(0.8, 0.5, 1, 0.3 + 0.2 * sin(e.t * 5)); lg.circle("fill", e.x, e.y + b - 8, 11)
        D.gema(e.x, e.y + b - 8, H("c88aff"), 2)
    elseif t == "premio" then
        lg.setColor(1, 1, 0.6, 0.3 + 0.2 * sin(e.t * 5)); lg.circle("fill", e.x, e.y + b - 8, 11)
        D.icono(e.id, e.x, e.y + b - 8, 1.3)
    elseif t == "llave" or t == "llavejefe" then
        D.icono(t, e.x, e.y + b - 6, 1.2)
    end
end

function Ent.dibujarUno(e)
    if e.clase == "enemigo" then
        if e.inv > 0 and floor(e.inv * 30) % 2 == 0 then lg.setColor(1, 1, 1, 1) end
        E[e.tipo].dib(e)
        if e.inv > 0 and floor(e.inv * 30) % 2 == 0 then
            lg.setColor(1, 1, 1, 0.6); lg.circle("fill", e.x, e.y - 7, 7)
        end
    elseif e.clase == "jefe" then PA.Jefes.dibujar(e)
    elseif e.clase == "npc" then
        if e.perro then
            D.sombra(e.x, e.y, 7, 2.5, 0.3)
            local c = H("c08a4a")
            D.facetas(e.x, e.y - 5, 7, 4, 7, c, 0); D.facetas(e.x + 6, e.y - 10, 4, 4, 6, c, 0)
            D.col(H("6a4024")); lg.rectangle("fill", e.x + 3, e.y - 14, 2, 3); lg.rectangle("fill", e.x - 7, e.y - 8 + sin(e.t * 12) * 1.5, 3, 2)
            D.col(H("1a1a1a")); lg.rectangle("fill", e.x + 7, e.y - 11, 1, 1); lg.rectangle("fill", e.x + 9, e.y - 9, 2, 1)
        else
            D.personaje(e.x, e.y, e.dir, e.t, e.spec)
        end
    elseif e.clase == "proy" then dibujarProy(e)
    elseif e.clase == "item" then dibujarItem(e)
    elseif e.clase == "bomba" then
        local s = 1 + ((e.mecha < 0.6) and sin(e.t * 40) * 0.12 or 0)
        D.sombra(e.x, e.y, 5, 2, 0.35)
        D.facetas(e.x, e.y - 5, 5 * s, 5 * s, 7, (e.mecha < 0.6 and floor(e.t * 20) % 2 == 0) and H("d04a4a") or H("3a3a5a"), 0, 0.5)
        D.col(H("c8a070")); lg.rectangle("fill", e.x + 1, e.y - 12, 2, 3)
    end
end

return Ent
