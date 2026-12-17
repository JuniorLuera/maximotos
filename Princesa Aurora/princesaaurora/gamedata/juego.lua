-- Juego: Maximo, objetos, salas, camara en tercera persona, fijar, combate y puzzles
local Juego = {}
local lg = love.graphics
local G = require("g3d")
local D = require("dibujo3d")
local Dt = require("datos")
local Sala = require("sala")
local W3 = require("mundo3d")
local Mo = require("modelos")
local Ent = require("entidades")
local Snd = require("sonido")
local sin, cos, atan2, sqrt, abs, min, max, floor, pi = math.sin, math.cos, math.atan2, math.sqrt, math.abs, math.min, math.max, math.floor, math.pi
local rnd = love.math.random
local TS = 16

PA.Juego = Juego
PA.Ent = Ent
PA.Datos = Dt

-- ===================================================== partida nueva
function Juego.saveNueva()
    return {vidaMax = 3, vida = 6, gemas = 0, bombas = 0, espada = 0, escudo = true, items = {}, eqB = nil, eqX = nil,
        cristales = {}, piezas = 0, piezasT = {}, cofres = {}, rotos = {}, puertas = {}, interruptores = {}, llaves = {}, llaveJefe = {},
        mapas = {}, jefes = {}, estaciones = {}, era = "presente", visto = {}, tiempo = 0, ayuda = false, musica = true, sonido = true,
        vencidos = 0, completado = false, tiendaPieza = false, pos = {lugar = "mundo", sx = 3, sy = 2, x = 8.5 * 16, y = 10 * 16}}
end
function PA.contarCristales()
    local n = 0
    if PA.save then for i = 1, 5 do if PA.save.cristales["d" .. i] then n = n + 1 end end end
    return n
end
function PA.radioLuz() return (PA.save and PA.save.items.lampara) and 70 or 34 end

-- ===================================================== estado general
Juego.camYaw = pi
Juego.temblorT = 0
Juego.avisoT, Juego.avisoTxt = 0, nil
Juego.amb = {}

function Juego.aviso(t) Juego.avisoTxt = t; Juego.avisoT = 2.2 end
function Juego.temblor(t) Juego.temblorT = max(Juego.temblorT, t) end

local function angDif(a, b)
    local d = (a - b) % (2 * pi)
    if d > pi then d = d - 2 * pi end
    return d
end
Juego.angDif = angDif
local function lerpAng(a, b, k) return a + angDif(b, a) * min(1, k) end

local function dirTexto(ang)
    local fx, fy = sin(ang), cos(ang)
    if abs(fx) > abs(fy) then return fx > 0 and "der" or "izq" end
    return fy > 0 and "abajo" or "arriba"
end

-- ===================================================== jugador
function Juego.nuevoJugador(x, y, ang)
    PA.jug = {x = x, y = y, ang = ang or pi, hw = 5, hh = 6, t = 0, inv = 0, kbx = 0, kby = 0, alto = 0, cd = 0,
        entrada = {x = x, y = y}, enFlor = false, dir = "arriba"}
    return PA.jug
end

-- ===================================================== salas
local function spawnear(s)
    Ent.lista = {}
    Ent.part = {}
    for _, sp in ipairs(s.spawns) do
        local x, y = (sp.x - 0.5) * TS, (sp.y - 0.5) * TS
        if sp.clase == "enemigo" then Ent.crearEnemigo(sp.id, x, y)
        elseif sp.clase == "npc" then Ent.crearNPC(sp.id, x, y)
        elseif sp.clase == "jefe" then
            local e = PA.Jefes.crear(sp.id, sp.x * TS, sp.y * TS)
            e.radio = ({tejedora = 22, coralon = 26, golem = 20, serpiente = 16, sombra = 12, rey = 12})[sp.id] or 16
            PA.jefe = e
            -- (antes) Juego.aviso(PA.Jefes.NOMBRES[sp.id])
            -- presentacion del jefe: la camara lo mira y aparece su nombre en grande
            Juego.introJefe = {t = 3.2, max = 3.2, tipo = sp.id}
            if sp.id == "sombra" then e.alfa = 1 end
            Snd.sonar("jefe", 0.7)
        end
    end
end

local function liberar(j)
    -- si quedo dentro de algo solido, buscar la baldosa libre mas cercana
    if not Ent.chocaCaja(j.x, j.y, j.hw, j.hh) then return end
    for r = 1, 6 do
        for dy = -r, r do for dx = -r, r do
            local nx, ny = j.x + dx * 8, j.y + dy * 8
            if not Ent.chocaCaja(nx, ny, j.hw, j.hh) and nx > 8 and nx < 312 and ny > 10 and ny < 220 then j.x, j.y = nx, ny; return end
        end end
    end
end
Juego.liberar = liberar

function Juego.prepararSala(s, sinSpawn)
    -- premios del jefe que quedaron en el suelo: se entregan
    if PA.sala and PA.sala ~= s then
        for _, e in ipairs(Ent.lista) do
            if e.clase == "item" and (e.tipo == "contenedor" or e.tipo == "cristal" or e.tipo == "premio") and not e.muerto then
                Juego.recoger(e, true)
            end
        end
    end
    PA.sala = s
    PA.jefe = nil
    PA.fijo = nil
    Juego.introJefe = nil
    Juego.fx = {}
    Juego.pausaGolpe = nil
    W3.construir(s)
    if not sinSpawn then spawnear(s) end
    PA.save.visto[s.id] = true
    if s.tipo == "mundo" then PA.save.visto["m:" .. s.key] = true end
    Snd.musica(s.musica)
    Juego.ambienteSala()
end

-- atmosfera de cada region (color de la niebla, tinte de la luz y distancia de la neblina)
-- y de cada estacion: asi cada lugar "se siente" distinto, como en las consolas de 64 bits
local ATM = {
    aldea = {niebla = {0.86, 0.9, 0.96}, tinte = {1.04, 1.0, 0.94}, n1 = 13, n2 = 38},
    bosque = {niebla = {0.6, 0.76, 0.6}, tinte = {0.92, 1.03, 0.9}, n1 = 8, n2 = 28},
    lago = {niebla = {0.72, 0.85, 0.96}, tinte = {0.95, 1.0, 1.07}, n1 = 11, n2 = 34},
    montana = {niebla = {0.84, 0.88, 0.98}, tinte = {0.95, 0.99, 1.08}, n1 = 9, n2 = 30},
    desierto = {niebla = {0.98, 0.86, 0.64}, tinte = {1.1, 1.0, 0.84}, n1 = 12, n2 = 40},
    costa = {niebla = {0.8, 0.92, 0.98}, tinte = {1.03, 1.0, 0.97}, n1 = 13, n2 = 42},
    castillo = {niebla = {0.36, 0.27, 0.48}, tinte = {0.9, 0.82, 1.04}, n1 = 7, n2 = 25},
}
local ATM_EST = {
    primavera = {tinte = {1.0, 1.0, 1.02}, niebla = {1, 0.86, 0.94}, k = 0.15},
    verano = {tinte = {1.05, 1.02, 0.94}, niebla = {1, 0.96, 0.8}, k = 0.12},
    otono = {tinte = {1.08, 0.96, 0.84}, niebla = {1, 0.78, 0.55}, k = 0.3},
    invierno = {tinte = {0.93, 0.98, 1.1}, niebla = {0.92, 0.95, 1}, k = 0.45},
}
-- mazmorras: niebla de color segun el templo
local ATM_MAZ = {
    d1 = {niebla = {0.08, 0.16, 0.06}, tinte = {0.92, 1.04, 0.88}},
    d2 = {niebla = {0.04, 0.12, 0.2}, tinte = {0.88, 0.98, 1.1}},
    d3 = {niebla = {0.42, 0.55, 0.68}, tinte = {0.94, 1.0, 1.1}},
    d4 = {niebla = {0.24, 0.14, 0.04}, tinte = {1.1, 0.98, 0.84}},
    d5 = {niebla = {0.06, 0.06, 0.14}, tinte = {0.96, 0.94, 1.06}},
    d6 = {niebla = {0.12, 0.03, 0.18}, tinte = {0.98, 0.86, 1.1}},
    cueva = {niebla = {0.1, 0.07, 0.04}, tinte = {1.05, 0.98, 0.9}},
}
Juego.ATM, Juego.ATM_EST, Juego.ATM_MAZ = ATM, ATM_EST, ATM_MAZ
function Juego.ambienteSala()
    local s = PA.sala
    if s.tipo == "mundo" then
        -- (antes) local c = D.mezcla(s.pal.cielo, {1, 1, 1}, 0.45)
        local a = ATM[s.region] or ATM.aldea
        local e = ATM_EST[s.estacion] or ATM_EST.primavera
        local c = D.mezcla(s.pal.cielo, {1, 1, 1}, 0.45)
        c = D.mezcla(c, a.niebla, 0.55)
        c = D.mezcla(c, {c[1] * e.niebla[1], c[2] * e.niebla[2], c[3] * e.niebla[3]}, e.k)
        local ti = {a.tinte[1] * e.tinte[1], a.tinte[2] * e.tinte[2], a.tinte[3] * e.tinte[3]}
        G.ponerAmbiente(c, a.n1, a.n2, 0, (s.era == "pasado") and 0.35 or 0, ti)
    else
        local m = ATM_MAZ[s.maz] or ATM_MAZ.cueva
        local c = s.oscuro and {0, 0, 0} or D.mezcla(D.mezcla(s.pal.muroLado, {0, 0, 0}, 0.6), m.niebla, 0.6)
        local ti = m.tinte
        local n1, n2 = 9, 22
        -- sala del jefe: mas oscura, con la niebla del color del templo
        if s.jefe then c = D.mezcla(m.niebla, {0, 0, 0}, 0.35); n1, n2 = 7, 20; ti = {ti[1] * 0.95, ti[2] * 0.95, ti[3] * 0.95} end
        G.ponerAmbiente(c, n1, n2, s.oscuro and 1 or 0, 0, ti)
    end
end

local function guardarPos()
    local s, j, sv = PA.sala, PA.jug, PA.save
    if not s or not j then return end
    if s.tipo == "mundo" then sv.pos = {lugar = "mundo", sx = s.sx, sy = s.sy, x = j.entrada.x, y = j.entrada.y}
    elseif s.tipo == "maz" then sv.pos = {lugar = "maz", d = s.maz, key = s.key, x = j.entrada.x, y = j.entrada.y}
    elseif s.tipo == "cueva" and s.origen then sv.pos = {lugar = "mundo", sx = s.origen.sx, sy = s.origen.sy, x = s.origen.x, y = s.origen.y} end
end
Juego.guardarPos = guardarPos

function Juego.autoguardar(forzar)
    local ahora = love.timer.getTime()
    if not forzar and (ahora - (Juego.ultGuardado or -99)) < 8 then return end
    Juego.ultGuardado = ahora
    guardarPos()
    if PA.Sav then PA.Sav.guardar() end
end

-- fundido: accion a la mitad
function Juego.fundido(accion, dur)
    PA.trans = {t = 0, dur = dur or 0.36, accion = accion, hecho = false}
end

function Juego.irMundo(sx, sy, x, y, ang)
    local s = Sala.mundo(sx, sy)
    Juego.prepararSala(s)
    local j = Juego.nuevoJugador(x, y, ang or (PA.jug and PA.jug.ang) or pi)
    liberar(j)
    j.entrada = {x = j.x, y = j.y}
    Juego.camYaw = j.ang
    local reg = s.region
    if reg ~= Juego.regionActual or Juego.eraActual ~= s.era then
        Juego.regionActual = reg
        Juego.eraActual = s.era
        local est = ({primavera = "Primavera", verano = "Verano", otono = "Otoño", invierno = "Invierno"})[s.estacion] or ""
        Juego.banner = {t = 2.8, txt = Dt.NOMBRE_REGION[reg], sub = est .. ((s.era == "pasado") and " - PASADO" or "")}
    end
    Juego.autoguardar()
end

function Juego.irMaz(d, key, x, y, ang)
    local s = Sala.mazmorra(d, key)
    Juego.prepararSala(s)
    local j = Juego.nuevoJugador(x, y, ang or pi)
    liberar(j)
    j.entrada = {x = j.x, y = j.y}
    Juego.camYaw = j.ang
    if Juego.mazActual ~= d then
        Juego.mazActual = d
        Juego.banner = {t = 2.8, txt = Dt.MAZMORRAS[d].nombreLargo, sub = "Mazmorra " .. d:sub(2)}
        Juego.regionActual = nil
    end
    Juego.autoguardar(true)
end

function Juego.entrarMazmorra(d)
    local s = PA.sala
    PA.save.ultimaEntrada = {sx = s.sx, sy = s.sy, x = PA.jug.x, y = PA.jug.y + 18}
    Snd.sonar("puerta")
    Juego.fundido(function()
        Juego.mazActual = nil
        Juego.irMaz(d, Dt.MAZMORRAS[d].inicio, 10 * TS, 12.6 * TS, pi)
    end, 0.6)
end

function Juego.salirMazmorra()
    local d = PA.sala.maz
    local m = Dt.MAZMORRAS[d]
    local sx, sy = m.sala[1], m.sala[2]
    local e = Dt.PANTALLA[sx .. "," .. sy].entrada
    Juego.fundido(function()
        Juego.mazActual = nil
        Juego.regionActual = nil
        Juego.irMundo(sx, sy, (e[1] - 0.5) * TS, (e[2] + 1.1) * TS, 0)
    end, 0.6)
end

function Juego.entrarCueva(id)
    local s, j = PA.sala, PA.jug
    local origen = {sx = s.sx, sy = s.sy, x = j.x, y = j.y + 20}
    Snd.sonar("caida", 1.5)
    Juego.fundido(function()
        local c = Sala.cueva(id, origen)
        Juego.prepararSala(c)
        local nj = Juego.nuevoJugador(10 * TS - 8, 11 * TS, pi)
        nj.entrada = {x = nj.x, y = nj.y}
        Juego.camYaw = pi
    end, 0.5)
end

function Juego.salirCueva()
    local o = PA.sala.origen
    Juego.fundido(function() Juego.irMundo(o.sx, o.sy, o.x, o.y, 0) end, 0.5)
end

-- cargar la posicion guardada
function Juego.empezarPartida()
    local p = PA.save.pos or {}
    Juego.regionActual, Juego.mazActual = nil, nil
    PA.jug = nil
    PA.fijo = nil
    if p.lugar == "maz" and Dt.MAZMORRAS[p.d] then Juego.irMaz(p.d, p.key, p.x, p.y)
    else Juego.irMundo(p.sx or 3, p.sy or 2, p.x or 8.5 * TS, p.y or 10 * TS) end
end

-- ===================================================== entrada del jugador
local function ejes()
    local I = PA.input
    local ix, iy = 0, 0
    if I.izq then ix = ix - 1 end
    if I.der then ix = ix + 1 end
    if I.arriba then iy = iy - 1 end
    if I.abajo then iy = iy + 1 end
    if I.ax and (abs(I.ax) > 0.3 or abs(I.ay) > 0.3) then ix, iy = I.ax, I.ay end
    if PA.forzar then ix, iy = PA.forzar.ix or 0, PA.forzar.iy or 0 end
    local l = sqrt(ix * ix + iy * iy)
    if l > 1 then ix, iy = ix / l, iy / l end
    return ix, iy
end

-- pasar de ejes (relativos a la camara) a movimiento en el suelo
local function mundoDesdeEjes(ix, iy)
    local a = Juego.camYaw
    local fx, fy = sin(a), cos(a)
    local rx, ry = -cos(a), sin(a)
    return fx * (-iy) + rx * ix, fy * (-iy) + ry * ix
end

-- ===================================================== combate
local function adelante(j, d)
    return j.x + sin(j.ang) * d, j.y - 4 + cos(j.ang) * d
end
Juego.adelante = adelante

function Juego.atacar()
    local j = PA.jug
    if (PA.save.espada or 0) < 1 or j.ataque or j.salto or j.jalado then return end
    -- ayudita: girar hacia el enemigo cercano
    if not PA.fijo then
        local mejor, md = nil, 34
        for _, e in ipairs(Ent.lista) do
            if (e.clase == "enemigo" or e.clase == "jefe") and not e.muerto then
                local d = sqrt((e.x - j.x) ^ 2 + (e.y - j.y) ^ 2)
                local a = atan2(e.x - j.x, e.y - j.y)
                if d < md and abs(angDif(a, j.ang)) < 1.9 then mejor, md = e, d end
            end
        end
        if mejor then j.ang = atan2(mejor.x - j.x, mejor.y - j.y) end
    end
    j.ataque = 0
    j.golpeados = {}
    Snd.sonar("espada")
end

local function golpeEspada(j)
    local dano = PA.save.espada or 1
    local alcance = 26
    for _, e in ipairs(Ent.lista) do
        if not e.muerto and not j.golpeados[e] then
            local dx, dy = e.x - j.x, e.y - j.y
            local d = sqrt(dx * dx + dy * dy)
            local r = (e.clase == "jefe") and (e.radio or 16) * 0.8 or 4
            if (e.clase == "enemigo" or e.clase == "jefe") and d < alcance + r and abs(angDif(atan2(dx, dy), j.ang)) < 1.35 then
                j.golpeados[e] = true
                local res = Ent.danar(e, "espada", dano, j.x, j.y)
                if res == "bloqueo" then j.kbx, j.kby = -sin(j.ang) * 90, -cos(j.ang) * 90 end
            elseif e.clase == "proy" and e.enemigo and d < 24 and e.reflejable then
                j.golpeados[e] = true
                local obj = PA.jefe
                if obj then
                    local ox, oy = obj.x - e.x, obj.y - e.y
                    local l = max(1, sqrt(ox * ox + oy * oy))
                    e.vx, e.vy = ox / l * 150, oy / l * 150
                else
                    e.vx, e.vy = -e.vx * 1.4, -e.vy * 1.4
                end
                e.tipo = "reflejo"; e.enemigo = false
                Snd.sonar("clink", 0.8)
            end
        end
    end
    -- arbustos e interruptores al frente
    local s = PA.sala
    local tx0, ty0 = floor(j.x / TS) + 1, floor((j.y - 4) / TS) + 1
    for ty = ty0 - 2, ty0 + 2 do
        for tx = tx0 - 2, tx0 + 2 do
            local c = Sala.char(s, tx, ty)
            if c == "b" or c == "x" then
                local cx, cy = (tx - 0.5) * TS, (ty - 0.5) * TS
                local dx, dy = cx - j.x, cy - (j.y - 4)
                local d = sqrt(dx * dx + dy * dy)
                local key = tx .. "," .. ty
                if d < 24 and abs(angDif(atan2(dx, dy), j.ang)) < 1.1 and not j.golpeados[key] then
                    j.golpeados[key] = true
                    if c == "b" then Juego.cortarArbusto(tx, ty) else Juego.golpeInterruptor(tx, ty) end
                end
            end
        end
    end
end

function Juego.cortarArbusto(tx, ty)
    local s = PA.sala
    s.g[ty][tx] = "."
    s.sucia = true
    Snd.sonar("romper")
    local cx, cy = (tx - 0.5) * TS, (ty - 0.5) * TS
    Ent.estallido(cx, cy, {0.3, 0.7, 0.2}, 10, 60)
    if rnd() < 0.3 then Ent.soltarPremio(cx, cy) end
end

function Juego.golpeInterruptor(tx, ty)
    local s = PA.sala
    if s.interruptor then return end
    s.interruptor = true
    PA.save.interruptores[s.id] = true
    s.sucia = true
    Snd.sonar("interruptor")
    Juego.aviso("¡Clic!")
end

function Juego.danarJugador(n, fx, fy)
    local j = PA.jug
    if not j or j.inv > 0 or j.salto or j.jalado or j.cayendo or PA.estado ~= "juego" then return end
    local sv = PA.save
    sv.vida = sv.vida - n
    j.inv = 1.2
    local dx, dy = j.x - (fx or j.x), j.y - (fy or j.y)
    local l = max(1, sqrt(dx * dx + dy * dy))
    j.kbx, j.kby = dx / l * 170, dy / l * 170
    Snd.sonar("dano")
    Juego.temblor(0.2)
    if sv.vida <= 0 then
        sv.vida = 0
        PA.estado = "gameover"
        PA.menu = {sel = 1, t = 0}
        Snd.musica(nil)
        Snd.sonar("caida", 0.6)
    end
end

-- ===================================================== objetos
local function apuntar(j, rango, filtro)
    -- objetivo fijado
    if PA.fijo and not PA.fijo.muerto then
        return atan2(PA.fijo.x - j.x, PA.fijo.y - j.y)
    end
    local mejor, ma = nil, 0.7
    local s = PA.sala
    for ty = 1, 14 do for tx = 1, 20 do
        local c = s.g[ty][tx]
        if filtro[c] then
            local cx, cy = (tx - 0.5) * TS, (ty - 0.5) * TS
            local dx, dy = cx - j.x, cy - (j.y - 4)
            local d = sqrt(dx * dx + dy * dy)
            local a = atan2(dx, dy)
            local df = abs(angDif(a, j.ang))
            if d < rango and df < ma then mejor, ma = a, df end
        end
    end end
    return mejor or j.ang
end

local function contar(tipo)
    local n = 0
    for _, e in ipairs(Ent.lista) do if e.tipo == tipo and not e.muerto then n = n + 1 end end
    return n
end

function Juego.usarItem(id)
    local j, sv = PA.jug, PA.save
    if not id or not sv.items[id] then return end
    if j.cd > 0 or j.salto or j.jalado or j.cayendo or j.ataque then return end
    if id == "honda" then
        if contar("piedra") >= 2 then return end
        local a = apuntar(j, 170, {x = true})
        Ent.proyectil("piedra", j.x + sin(a) * 6, j.y - 4 + cos(a) * 6, sin(a) * 230, cos(a) * 230, {vida = 1.2})
        j.ang = a
        j.cd = 0.25
        Snd.sonar("honda")
    elseif id == "bumeran" then
        if contar("bumeran") > 0 then return end
        local a = apuntar(j, 120, {x = true})
        Ent.proyectil("bumeran", j.x, j.y - 4, sin(a) * 170, cos(a) * 170, {ida = true, rec = 0, vida = 4, golpe = {}, lleva = {}})
        j.ang = a
        Snd.sonar("bumeran")
    elseif id == "gancho" then
        if contar("gancho") > 0 then return end
        local a = apuntar(j, 7 * TS, {g = true})
        Ent.proyectil("gancho", j.x, j.y - 4, sin(a) * 210, cos(a) * 210, {ida = true, rec = 0, vida = 3})
        j.ang = a
        Snd.sonar("gancho")
    elseif id == "botas" then
        Juego.saltar(j.ang, 58)
    elseif id == "bombas" then
        if sv.bombas <= 0 then Snd.sonar("error"); Juego.aviso("No tienes bombas"); return end
        if contar("bomba") >= 2 then return end
        local bx, by = adelante(j, 12)
        sv.bombas = sv.bombas - 1
        Ent.bomba(bx, by + 4)
        j.cd = 0.3
    elseif id == "lampara" then
        j.cd = 0.4
        Juego.flash = 0.25
        Snd.sonar("antorcha")
        local s = PA.sala
        local encendio = false
        if s.antorchas then
            for k, enc in pairs(s.antorchas) do
                if not enc then
                    local tx, ty = k:match("(%d+),(%d+)")
                    local cx, cy = (tonumber(tx) - 0.5) * TS, (tonumber(ty) - 0.5) * TS
                    if (cx - j.x) ^ 2 + (cy - j.y) ^ 2 < 42 * 42 then s.antorchas[k] = true; encendio = true end
                end
            end
        end
        if encendio then Snd.sonar("interruptor") end
    end
end

function Juego.saltar(ang, distancia)
    local j = PA.jug
    if j.salto then return end
    local dur = 0.42
    j.salto = {t = 0, dur = dur, vx = sin(ang) * distancia / dur, vy = cos(ang) * distancia / dur}
    j.ang = ang
    Snd.sonar("salto")
end

-- magia: cetro en tocones, reloj en portales
function Juego.magia()
    local j, s, sv = PA.jug, PA.sala, PA.save
    if s.tipo ~= "mundo" then return end
    local tx0, ty0 = floor(j.x / TS) + 1, floor((j.y - 4) / TS) + 1
    for ty = ty0 - 1, ty0 + 1 do for tx = tx0 - 1, tx0 + 1 do
        local c = Sala.char(s, tx, ty)
        if c == "S" then
            if not sv.items.cetro then Juego.aviso("Un tocón mágico... falta el Cetro"); Snd.sonar("error"); return end
            if not Dt.CAMBIA[s.region] then Juego.aviso("Aquí no cambian las estaciones"); return end
            PA.estado = "estacion"
            local orden = {"primavera", "verano", "otono", "invierno"}
            local sel = 1
            for i, e in ipairs(orden) do if e == s.estacion then sel = i end end
            PA.menu = {sel = sel, t = 0}
            Snd.sonar("cetro")
            return
        elseif c == "@" then
            if not sv.items.reloj then Juego.aviso("Un portal dormido... falta el Reloj"); Snd.sonar("error"); return end
            Juego.viajarTiempo()
            return
        end
    end end
    if sv.items.cetro or sv.items.reloj then Juego.aviso("Usa Y junto a un tocón o un portal") end
end

function Juego.cambiarEstacion(e)
    local s, sv = PA.sala, PA.save
    sv.estaciones[s.region] = e
    s.estacion = e
    s.pal = D.paleta(s.region, e, s.era)
    W3.construir(s)
    Juego.ambienteSala()
    liberar(PA.jug)
    for _, en in ipairs(Ent.lista) do if en.clase == "enemigo" and not en.volador and Ent.chocaCaja(en.x, en.y, 4, 4) then en.muerto = true end end
    Juego.flash = 0.5
    Juego.banner = nil
    Juego.ola(PA.jug.x / TS, PA.jug.y / TS, Juego.COLOR_EST[e] or {1, 1, 1}, 1.3, 8)
    Juego.ola(PA.jug.x / TS, PA.jug.y / TS, {1, 1, 1}, 0.8, 4)
    Snd.sonar("cetro")
    local nombre = ({primavera = "¡Llegó la primavera!", verano = "¡Llegó el verano!", otono = "¡Llegó el otoño!", invierno = "¡Llegó el invierno!"})[e]
    Juego.aviso(nombre)
end

function Juego.viajarTiempo()
    local s, j, sv = PA.sala, PA.jug, PA.save
    Snd.sonar("reloj")
    local x, y, ang = j.x, j.y, j.ang
    Juego.fundido(function()
        sv.era = (sv.era == "pasado") and "presente" or "pasado"
        Juego.irMundo(s.sx, s.sy, x, y, ang)
        Juego.flash = 0.6
        Juego.aviso((sv.era == "pasado") and "¡Viajaste al PASADO!" or "¡Volviste al PRESENTE!")
    end, 0.9)
end

-- ===================================================== interactuar (A)
function Juego.interactuar()
    local j, s = PA.jug, PA.sala
    -- NPC
    for _, e in ipairs(Ent.lista) do
        if e.clase == "npc" then
            local dx, dy = e.x - j.x, e.y - j.y
            if dx * dx + dy * dy < 26 * 26 and abs(angDif(atan2(dx, dy), j.ang)) < 1.3 then
                Juego.hablar(e)
                return true
            end
        end
    end
    -- cofres y carteles al frente
    for _, d in ipairs({10, 16}) do
        local fx, fy = adelante(j, d)
        local tx, ty = floor(fx / TS) + 1, floor(fy / TS) + 1
        local c = Sala.char(s, tx, ty)
        if c == "c" then
            local cf = s.cofres[tx .. "," .. ty]
            if cf and not PA.save.cofres[cf.id] then
                PA.save.cofres[cf.id] = true
                s.sucia = true
                Snd.sonar("cofre")
                Juego.premio(cf.contenido)
                return true
            end
        elseif c == "k" then
            local txt = Juego.textoCartel(s)
            PA.UI.dialogo({txt}, "Cartel")
            return true
        end
    end
    return false
end

-- muestra a Maximo con el premio arriba y luego el mensaje
function Juego.premio(contenido)
    PA.premio = {id = contenido, t = 0}
    PA.jug.ataque = nil
end

-- ===================================================== dar objetos
local NOMBRE_PREMIO = {llave = "¡Una llave pequeña! Abre una puerta con candado.", llavejefe = "¡La Llave del Jefe! Abre la gran puerta roja.",
    mapa = "¡El mapa de la mazmorra! Míralo en el menú (START).", gemas50 = "¡50 gemas!", gemas100 = "¡100 gemas!",
    bombas = "¡Bombas! Rompen rocas con grietas.", cetro = "¡El Cetro de las Estaciones! Úsalo con Y junto a un tocón mágico.",
    reloj = "¡El Reloj del Tiempo! Úsalo con Y en un portal para viajar al pasado.", espada = "¡Una espada!"}

function Juego.dar(c, silencioso)
    local sv = PA.save
    local d = PA.sala and PA.sala.maz
    local msg
    if c == "llave" then sv.llaves[d] = (sv.llaves[d] or 0) + 1; Snd.sonar("llave")
    elseif c == "llavejefe" then sv.llaveJefe[d] = true; Snd.sonar("llave")
    elseif c == "mapa" then sv.mapas[d] = true
    elseif Dt.ASIGNABLES[c] or c == "cetro" or c == "reloj" then
        local nuevo = not sv.items[c]
        sv.items[c] = true
        if c == "bombas" then sv.bombas = min(30, sv.bombas + 10) end
        if Dt.ASIGNABLES[c] and nuevo then
            if not sv.eqB then sv.eqB = c elseif not sv.eqX then sv.eqX = c end
        end
        msg = NOMBRE_PREMIO[c] or ("¡" .. Dt.ITEMS[c].nombre .. "! " .. Dt.ITEMS[c].desc)
        Snd.sonar("item")
    elseif c == "gemas50" then sv.gemas = min(999, sv.gemas + 50); Snd.sonar("gema")
    elseif c == "gemas100" then sv.gemas = min(999, sv.gemas + 100); Snd.sonar("gema")
    elseif c == "pieza" or c == "piezaTienda" then
        sv.piezas = sv.piezas + 1
        if sv.piezas % 4 == 0 then
            sv.vidaMax = sv.vidaMax + 1; sv.vida = sv.vidaMax * 2
            msg = "¡Juntaste 4 piezas! ¡Un corazón más!"
        else
            msg = "¡Una pieza de corazón! (" .. (sv.piezas % 4) .. "/4)"
        end
        Snd.sonar("corazon")
    elseif c == "contenedor" then
        sv.vidaMax = min(12, sv.vidaMax + 1); sv.vida = sv.vidaMax * 2
        msg = "¡Contenedor de corazón! Tienes un corazón más."
        Snd.sonar("corazon")
    elseif c == "cristal" then
        sv.cristales[d or "d1"] = true
        Snd.sonar("cristal")
        if not silencioso then
            PA.UI.dialogo({"¡Un Cristal de Estación! (" .. PA.contarCristales() .. "/5)"}, nil, function() PA.Historia.cristal(d or "d1") end)
            return
        end
    elseif c == "corazones" then sv.vida = min(sv.vidaMax * 2, sv.vida + 6); Snd.sonar("corazon")
    elseif c == "bombas5" then sv.items.bombas = true; sv.bombas = min(30, sv.bombas + 5); if not sv.eqB then sv.eqB = "bombas" elseif not sv.eqX and sv.eqB ~= "bombas" then sv.eqX = "bombas" end
    elseif c == "bombas10" then sv.items.bombas = true; sv.bombas = min(30, sv.bombas + 10); if not sv.eqB then sv.eqB = "bombas" elseif not sv.eqX and sv.eqB ~= "bombas" then sv.eqX = "bombas" end
    end
    msg = msg or NOMBRE_PREMIO[c]
    if msg and not silencioso then PA.UI.dialogo({msg}) end
end

function Juego.recoger(e, silencioso)
    local sv = PA.save
    local t = e.tipo
    e.muerto = true
    if t == "gema1" then sv.gemas = min(999, sv.gemas + 1); Snd.sonar("gema")
    elseif t == "gema5" then sv.gemas = min(999, sv.gemas + 5); Snd.sonar("gema")
    elseif t == "gema20" then sv.gemas = min(999, sv.gemas + 20); Snd.sonar("gema")
    elseif t == "corazon" then sv.vida = min(sv.vidaMax * 2, sv.vida + 2); Snd.sonar("corazon")
    elseif t == "bomba" then sv.bombas = min(30, sv.bombas + 1); Snd.sonar("gema", 0.8)
    elseif t == "contenedor" then if silencioso then Juego.dar("contenedor", true) else Juego.premio("contenedor") end
    elseif t == "cristal" then if silencioso then Juego.dar("cristal", true) else Juego.premio("cristal") end
    elseif t == "premio" then if silencioso then Juego.dar(e.id, true) else Juego.premio(e.id) end
    elseif t == "llave" then Juego.dar("llave", silencioso)
    end
end

-- ===================================================== bombas
function Juego.explotar(x, y)
    Snd.sonar("bomba")
    Juego.temblor(0.35)
    for i = 1, 14 do
        local a = rnd() * 2 * pi
        Ent.particula(x, y, cos(a) * 60, -rnd(20, 90), 0.5, {1, 0.6 + rnd() * 0.3, 0.2}, 3, 160)
    end
    Ent.humo(x, y, 8)
    Juego.destello(x / TS, y / TS, 0.45, 1.6, {1, 0.65, 0.25}, 0.4)
    Juego.ola(x / TS, y / TS, {1, 0.55, 0.2}, 0.35, 2.2)
    for _, e in ipairs(Ent.lista) do
        if (e.clase == "enemigo" or e.clase == "jefe") and not e.muerto then
            local r = (e.clase == "jefe") and (e.radio or 16) or 0
            if (e.x - x) ^ 2 + (e.y - y) ^ 2 < (30 + r) ^ 2 then Ent.danar(e, "bomba", 2, x, y) end
        end
    end
    local j = PA.jug
    if (j.x - x) ^ 2 + (j.y - y) ^ 2 < 20 * 20 then Juego.danarJugador(1, x, y) end
    local s = PA.sala
    local cambio = false
    local tx0, ty0 = floor(x / TS) + 1, floor(y / TS) + 1
    local pila = {}
    for ty = ty0 - 2, ty0 + 2 do for tx = tx0 - 2, tx0 + 2 do
        local cx, cy = (tx - 0.5) * TS, (ty - 0.5) * TS
        if (cx - x) ^ 2 + (cy - y) ^ 2 < 30 * 30 then
            local c = Sala.char(s, tx, ty)
            if c == "B" then pila[#pila + 1] = {tx, ty}
            elseif c == "Q" then
                s.g[ty][tx] = "q"; PA.save.rotos[s.id .. ":" .. tx .. "," .. ty] = true; cambio = true
                Juego.aviso("¡Una cueva secreta!"); Snd.sonar("cristal", 0.8)
            elseif c == "b" then s.g[ty][tx] = "."; cambio = true
            elseif c == "W" and s.puertas then
                for lado, p in pairs(s.puertas) do
                    for _, cc in ipairs(Sala.celdasPuerta(lado)) do
                        if cc[1] == tx and cc[2] == ty then Juego.abrirPuerta(lado) end
                    end
                end
            end
        end
    end end
    while #pila > 0 do
        local p = table.remove(pila)
        if Sala.char(s, p[1], p[2]) == "B" then
            s.g[p[2]][p[1]] = "."
            PA.save.rotos[s.id .. ":" .. p[1] .. "," .. p[2]] = true
            cambio = true
            Ent.estallido((p[1] - 0.5) * TS, (p[2] - 0.5) * TS, {0.6, 0.55, 0.5}, 6, 60)
            for _, v in ipairs({{1, 0}, {-1, 0}, {0, 1}, {0, -1}}) do
                if Sala.char(s, p[1] + v[1], p[2] + v[2]) == "B" then pila[#pila + 1] = {p[1] + v[1], p[2] + v[2]} end
            end
        end
    end
    if cambio then s.sucia = true; Snd.sonar("romper") end
end

-- ===================================================== puertas
function Juego.abrirPuerta(lado)
    local s = PA.sala
    local p = s.puertas[lado]
    if not p or p.abierta then return end
    p.abierta = true
    PA.save.puertas[p.id] = true
    for _, c in ipairs(Sala.celdasPuerta(lado)) do s.g[c[2]][c[1]] = "." end
    s.sucia = true
    Snd.sonar("puerta")
end

local avisoLlaveT = 0
local function probarPuerta(j, mx, my)
    local s = PA.sala
    if s.tipo ~= "maz" then return end
    local l = max(0.001, sqrt(mx * mx + my * my))
    local px, py = j.x + mx / l * 10, j.y - 3 + my / l * 10
    local tx, ty = floor(px / TS) + 1, floor(py / TS) + 1
    local c = Sala.char(s, tx, ty)
    if c ~= "L" and c ~= "J" then return end
    for lado, p in pairs(s.puertas) do
        for _, cc in ipairs(Sala.celdasPuerta(lado)) do
            if cc[1] == tx and cc[2] == ty then
                local d = s.maz
                if c == "L" then
                    if (PA.save.llaves[d] or 0) > 0 then
                        PA.save.llaves[d] = PA.save.llaves[d] - 1
                        Juego.abrirPuerta(lado); Snd.sonar("llave")
                    elseif love.timer.getTime() > avisoLlaveT then
                        avisoLlaveT = love.timer.getTime() + 2.5
                        Juego.aviso("Necesitas una llave pequeña")
                    end
                else
                    if PA.save.llaveJefe[d] then Juego.abrirPuerta(lado); Snd.sonar("llave")
                    elseif love.timer.getTime() > avisoLlaveT then
                        avisoLlaveT = love.timer.getTime() + 2.5
                        Juego.aviso("Necesitas la Llave del Jefe")
                    end
                end
                return
            end
        end
    end
end

-- condiciones de puertas con rejas
function Juego.condiciones()
    local s = PA.sala
    if s.tipo ~= "maz" or not s.puertas then return end
    for lado, p in pairs(s.puertas) do
        if p.tipo == "cerrojo" and not p.abierta and p.condAqui then
            local ok = false
            if s.cond == "enemigos" then
                ok = true
                for _, e in ipairs(Ent.lista) do if e.clase == "enemigo" and not e.muerto then ok = false end end
            elseif s.cond == "interruptor" then ok = s.interruptor
            elseif s.cond == "antorchas" then
                ok = true
                for _, enc in pairs(s.antorchas) do if not enc then ok = false end end
            end
            if ok then Juego.abrirPuerta(lado); Juego.aviso("¡Se abrió una puerta!") end
        end
    end
end

-- ===================================================== proyectiles
local function tocaJugador(e, r)
    local j = PA.jug
    return (e.x - j.x) ^ 2 + (e.y - (j.y - 4)) ^ 2 < (r or 8) ^ 2
end

local BLOQUEABLE = {semilla = true, hueso = true, fuego = true, burbuja = true, tela = true}

function Juego.actualizarProyectil(e, dt)
    local s = PA.sala
    local j = PA.jug
    e.vida = e.vida - dt
    if e.vida <= 0 then e.muerto = true; return end
    local t = e.tipo
    if t == "hielo" then
        e.y = e.y + 160 * dt
        if e.y >= e.objY then
            e.muerto = true
            Ent.estallido(e.x, e.objY, {0.8, 0.9, 1}, 8, 50)
            Snd.sonar("romper", 1.3)
            if (j.x - e.x) ^ 2 + (j.y - e.objY) ^ 2 < 14 * 14 then Juego.danarJugador(1, e.x, e.objY) end
        end
        return
    end
    if t == "bumeran" then
        if e.ida then
            e.x, e.y = e.x + e.vx * dt, e.y + e.vy * dt
            e.rec = e.rec + sqrt(e.vx * e.vx + e.vy * e.vy) * dt
            local tx, ty = floor(e.x / TS) + 1, floor(e.y / TS) + 1
            if Sala.char(s, tx, ty) == "x" then Juego.golpeInterruptor(tx, ty); e.ida = false
            elseif Sala.tipo(s, tx, ty) == "muro" or Sala.tipo(s, tx, ty) == "fuera" or e.rec > 115 then e.ida = false end
        else
            local dx, dy = j.x - e.x, (j.y - 4) - e.y
            local d = sqrt(dx * dx + dy * dy)
            if d < 8 then
                e.muerto = true
                for _, it in ipairs(e.lleva) do if not it.muerto then Juego.recoger(it) end end
                return
            end
            e.x, e.y = e.x + dx / d * 190 * dt, e.y + dy / d * 190 * dt
        end
        for _, o in ipairs(Ent.lista) do
            if not o.muerto and o ~= e then
                local dd = (o.x - e.x) ^ 2 + (o.y - e.y) ^ 2
                if (o.clase == "enemigo" or o.clase == "jefe") and not e.golpe[o] and dd < ((o.radio or 6) + 6) ^ 2 then
                    e.golpe[o] = true
                    Ent.danar(o, "bumeran", 1, e.x, e.y)
                    e.ida = false
                elseif o.clase == "item" and dd < 100 and o.tipo:sub(1, 4) ~= "pre" then
                    e.lleva[#e.lleva + 1] = o
                end
            end
        end
        for _, it in ipairs(e.lleva) do it.x, it.y = e.x, e.y end
        return
    end
    if t == "gancho" then
        if e.ancla then return end
        if e.ida then
            e.x, e.y = e.x + e.vx * dt, e.y + e.vy * dt
            e.rec = e.rec + sqrt(e.vx * e.vx + e.vy * e.vy) * dt
            local tx, ty = floor(e.x / TS) + 1, floor(e.y / TS) + 1
            local c = Sala.char(s, tx, ty)
            if c == "g" then
                -- jalar a Maximo hasta junto al poste
                local cx, cy = (tx - 0.5) * TS, (ty - 0.5) * TS
                local l = max(1, sqrt(e.vx * e.vx + e.vy * e.vy))
                j.jalado = {x = cx - e.vx / l * 15, y = cy + 4 - e.vy / l * 15, gancho = e}
                e.ancla = true
                Snd.sonar("gancho", 1.3)
                return
            end
            if Sala.tipo(s, tx, ty) == "muro" or Sala.tipo(s, tx, ty) == "fuera" or e.rec > 112 then e.ida = false; Snd.sonar("clink") end
            for _, o in ipairs(Ent.lista) do
                if (o.clase == "enemigo" or o.clase == "jefe") and not o.muerto and (o.x - e.x) ^ 2 + (o.y - e.y) ^ 2 < ((o.radio or 6) + 5) ^ 2 then
                    Ent.danar(o, "gancho", 1, e.x, e.y)
                    e.ida = false
                    break
                end
            end
        else
            local dx, dy = j.x - e.x, (j.y - 4) - e.y
            local d = sqrt(dx * dx + dy * dy)
            if d < 8 then e.muerto = true; return end
            e.x, e.y = e.x + dx / d * 260 * dt, e.y + dy / d * 260 * dt
        end
        return
    end
    -- proyectiles rectos
    e.x, e.y = e.x + e.vx * dt, e.y + e.vy * dt
    local tx, ty = floor(e.x / TS) + 1, floor(e.y / TS) + 1
    local tipo = Sala.tipo(s, tx, ty)
    if t == "piedra" and Sala.char(s, tx, ty) == "x" then Juego.golpeInterruptor(tx, ty); e.muerto = true; return end
    if tipo == "muro" or tipo == "fuera" then
        e.muerto = true
        Ent.estallido(e.x, e.y, {0.8, 0.8, 0.8}, 4, 40)
        return
    end
    if e.enemigo then
        if tocaJugador(e, 9) then
            -- escudo: bloquea lo que viene de frente si no ataca
            local a = atan2(-e.vx, -e.vy)
            if BLOQUEABLE[t] and not j.ataque and abs(angDif(a, j.ang)) < 1.0 then
                Snd.sonar("escudo")
                Ent.estallido(e.x, e.y, {1, 1, 0.8}, 5, 50)
            else
                Juego.danarJugador((t == "fuego" or t == "orbe") and 2 or 1, e.x, e.y)
            end
            e.muerto = true
        end
    else
        for _, o in ipairs(Ent.lista) do
            if (o.clase == "enemigo" or o.clase == "jefe") and not o.muerto then
                local r = (o.clase == "jefe") and (o.radio or 16) or 8
                if (o.x - e.x) ^ 2 + (o.y - e.y) ^ 2 < r * r then
                    if t == "reflejo" then
                        if o.clase == "jefe" then Ent.danar(o, "reflejo", 2, e.x, e.y) else Ent.danar(o, "espada", 2, e.x, e.y) end
                    else
                        Ent.danar(o, "honda", 1, e.x, e.y)
                    end
                    e.muerto = true
                    return
                end
            end
        end
    end
end

-- ===================================================== fijar (lock-on)
function Juego.fijar()
    if PA.fijo then PA.fijo = nil; Snd.sonar("menu", 0.8); return end
    local j = PA.jug
    local mejor, md = nil, 1e9
    for _, e in ipairs(Ent.lista) do
        if (e.clase == "enemigo" or e.clase == "jefe") and not e.muerto then
            local dx, dy = e.x - j.x, e.y - j.y
            local d = sqrt(dx * dx + dy * dy)
            local pen = d + abs(angDif(atan2(dx, dy), j.ang)) * 40
            if d < 170 and pen < md then mejor, md = e, pen end
        end
    end
    if mejor then PA.fijo = mejor; Snd.sonar("acepta", 1.3) else Juego.centrar = true; Snd.sonar("menu") end
end

-- ===================================================== actualizar
local function moverJugador(j, dt)
    local s = PA.sala
    local ix, iy = ejes()
    local mx, my = mundoDesdeEjes(ix, iy)
    local vel = 76
    j.anda = (mx ~= 0 or my ~= 0)
    if j.ataque then vel = 20 end
    if PA.fijo then
        local f = PA.fijo
        if f.muerto or (f.x - j.x) ^ 2 + (f.y - j.y) ^ 2 > 220 * 220 then PA.fijo = nil
        else j.ang = lerpAng(j.ang, atan2(f.x - j.x, f.y - j.y), dt * 14) end
    elseif j.anda and not j.ataque then
        j.ang = lerpAng(j.ang, atan2(mx, my), dt * 14)
    end
    if j.anda then
        local dx, dy = mx * vel * dt, my * vel * dt
        local bx, by = j.x, j.y
        Ent.mover(j, dx, dy)
        if abs(j.x - bx) + abs(j.y - by) < abs(dx + dy) * 0.3 then probarPuerta(j, mx, my) end
    end
    j.dir = dirTexto(j.ang)
end

local function revisarSuelo(j)
    local s = PA.sala
    local tx, ty = floor(j.x / TS) + 1, floor((j.y - 3) / TS) + 1
    local t = Sala.tipo(s, tx, ty)
    if t == "entrada" and s.entrada then Juego.entrarMazmorra(s.entrada[3]); return true end
    if t == "cueva" then
        local id = s.cuevas[tx .. "," .. ty]
        if id then Juego.entrarCueva(id); return true end
    end
    if t == "salida" then
        if s.tipo == "cueva" then Juego.salirCueva() else Juego.salirMazmorra() end
        return true
    end
    if t == "resorte" then
        if not j.enFlor then
            j.enFlor = true
            local a = j.ang
            if j.anda then a = j.ang end
            Snd.sonar("resorte")
            Juego.saltar(a, 54)
            j.salto.dur = 0.5
        end
    else
        j.enFlor = false
    end
    return false
end

local function bordes(j)
    local s = PA.sala
    local dx, dy = 0, 0
    if j.x < 6.6 then dx = -1 elseif j.x > 313.4 then dx = 1 elseif j.y < 7.6 then dy = -1 elseif j.y > 222 then dy = 1 end
    if dx == 0 and dy == 0 then return false end
    local nx, ny = j.x, j.y
    if dx == -1 then nx = 310 elseif dx == 1 then nx = 10 elseif dy == -1 then ny = 216 else ny = 14 end
    local ang = j.ang
    if s.tipo == "mundo" then
        local sx, sy = s.sx + dx, s.sy + dy
        if not Dt.region(sx, sy) then j.x = max(4, min(316, j.x)); j.y = max(8, min(221, j.y)); return false end
        Juego.fundido(function() Juego.irMundo(sx, sy, nx, ny, ang) end, 0.3)
        return true
    elseif s.tipo == "maz" then
        local rx, ry = s.key:match("(%d+),(%d+)")
        rx, ry = tonumber(rx) + dx, tonumber(ry) + dy
        local p = s.puertas[(dx == 1 and "E") or (dx == -1 and "O") or (dy == 1 and "S") or "N"]
        if p and p.tipo == "salida" then Juego.salirMazmorra(); return true end
        local key = rx .. "," .. ry
        if not Dt.MAZMORRAS[s.maz].salas[key] then j.x = max(4, min(316, j.x)); j.y = max(8, min(221, j.y)); return false end
        local d = s.maz
        Juego.fundido(function() Juego.irMaz(d, key, nx, ny, ang) end, 0.3)
        return true
    end
    return false
end

-- ===================================================== efectos de luz: rastro de espada, olas, destellos, polvo
Juego.fx = {}
function Juego.destello(x, z, y, r, c, dur)
    Juego.fx[#Juego.fx + 1] = {tipo = "destello", x = x, y = y, z = z, r = r, c = c, t = dur, max = dur}
end
function Juego.ola(x, z, c, dur, radio)
    Juego.fx[#Juego.fx + 1] = {tipo = "ola", x = x, z = z, c = c, t = dur, max = dur, radio = radio or 7}
end
local COLOR_EST = {primavera = {1, 0.6, 0.85}, verano = {1, 0.85, 0.3}, otono = {1, 0.5, 0.2}, invierno = {0.6, 0.85, 1}}
Juego.COLOR_EST = COLOR_EST
local function actualizarFx(dt)
    local F = Juego.fx
    for i = #F, 1, -1 do
        F[i].t = F[i].t - dt
        if F[i].t <= 0 then table.remove(F, i) end
    end
    -- polvito al caminar (arena, nieve o tierra segun el lugar)
    local j, s = PA.jug, PA.sala
    if j and s and j.anda and not j.salto and (j.alto or 0) < 1 then
        j.polvoT = (j.polvoT or 0) - dt
        if j.polvoT <= 0 then
            j.polvoT = 0.2
            local c = {0.62, 0.5, 0.36, 0.7}
            if s.region == "desierto" then c = {0.95, 0.82, 0.55, 0.8}
            elseif s.estacion == "invierno" or s.region == "montana" then c = {1, 1, 1, 0.85}
            elseif s.maz then c = {0.6, 0.58, 0.62, 0.6} end
            for k = 1, 3 do
                Ent.particula(j.x - sin(j.ang) * 3 + rnd(-4, 4), j.y - cos(j.ang) * 3, rnd(-12, 12), -rnd(6, 16), 0.55, c, 4, -8)
                local p = Ent.part[#Ent.part]
                if p then p.y = p.y0 + 7 end
            end
        end
    end
end
Juego.actualizarFx = actualizarFx
local function suaveF(t) t = max(0, min(1, t)); return t * t * (3 - 2 * t) end
local function dibujarFx(j, alto)
    local Hb = PA.Historia.brillo
    -- rastro brillante de la espada (sigue la punta durante el tajo)
    if j.ataque and j.ataque < 1 and not PA.premio then
        local a = suaveF(j.ataque / 0.85)
        local fade = 1 - max(0, (j.ataque - 0.7) / 0.3)
        local px, pz = j.x / TS, j.y / TS
        local lvl = PA.save.espada or 1
        local c = ({{0.75, 0.9, 1}, {1, 0.85, 0.45}, {1, 0.6, 0.95}})[min(3, lvl)]
        local th1 = -1.35 + a * 2.7
        local n = 14
        for i = 0, n do
            local k = i / n
            local th = -1.35 + (th1 + 1.35) * k
            local yw = j.ang + th
            for capa = 0, 1 do
                local r = 0.5 + capa * 0.28
                Hb(px + sin(yw) * r, 0.5 + alto, pz + cos(yw) * r, 0.07 + 0.08 * k, c, (0.2 + 0.8 * k * k) * fade)
            end
        end
    end
    for _, f in ipairs(Juego.fx) do
        local k = 1 - f.t / f.max
        if f.tipo == "destello" then
            Hb(f.x, f.y, f.z, f.r * (0.6 + k * 0.6), f.c, (1 - k) * 1.2)
        elseif f.tipo == "ola" then
            local rad = 0.3 + suaveF(k) * f.radio
            local n = 16
            for i = 1, n do
                local an = i / n * 2 * pi + k
                Hb(f.x + cos(an) * rad, 0.25 + sin(k * pi) * 0.3, f.z + sin(an) * rad, 0.22, f.c, (1 - k) * 0.9)
            end
        end
    end
end
Juego.dibujarFx = dibujarFx

function Juego.actualizar(dt)
    local sv = PA.save
    PA.Historia.chispaJuego(PA.jug, dt)
    sv.tiempo = sv.tiempo + dt
    G.tiempo = G.tiempo + dt
    if Juego.avisoT > 0 then Juego.avisoT = Juego.avisoT - dt end
    if Juego.temblorT > 0 then Juego.temblorT = Juego.temblorT - dt end
    if Juego.flash and Juego.flash > 0 then Juego.flash = Juego.flash - dt end
    actualizarFx(dt)
    if Juego.banner then Juego.banner.t = Juego.banner.t - dt; if Juego.banner.t <= 0 then Juego.banner = nil end end
    if PA.trans then Juego.camara(dt); return end
    -- pausa cortita al golpear a un jefe (se siente el golpe)
    if Juego.pausaGolpe and Juego.pausaGolpe > 0 then Juego.pausaGolpe = Juego.pausaGolpe - dt; Juego.camara(dt); return end
    if Juego.introJefe then
        Juego.introJefe.t = Juego.introJefe.t - dt
        if Juego.introJefe.t <= 0 or not PA.jefe then Juego.introJefe = nil end
    end
    local j = PA.jug
    local s = PA.sala
    j.t = j.t + dt
    if j.inv > 0 then j.inv = j.inv - dt end
    if j.cd > 0 then j.cd = j.cd - dt end
    if PA.premio then
        PA.premio.t = PA.premio.t + dt
        if PA.premio.t > 1.1 then
            local id = PA.premio.id
            PA.premio = nil
            Juego.dar(id)
        end
        Juego.camara(dt)
        return
    end
    if j.cayendo then
        j.cayendo = j.cayendo - dt
        j.alto = j.alto - dt * 40
        if j.cayendo <= 0 then
            j.cayendo = nil; j.alto = 0
            j.x, j.y = j.entrada.x, j.entrada.y
            Juego.danarJugador(1)
            j.inv = 1.2
        end
        Juego.camara(dt)
        return
    end
    if j.jalado then
        local jl = j.jalado
        local dx, dy = jl.x - j.x, jl.y - j.y
        local d = sqrt(dx * dx + dy * dy)
        if d < 4 then
            j.x, j.y = jl.x, jl.y
            jl.gancho.muerto = true
            j.jalado = nil
            liberar(j)
        else
            j.x, j.y = j.x + dx / d * 220 * dt, j.y + dy / d * 220 * dt
            j.alto = 4
        end
    elseif j.salto then
        local sl = j.salto
        sl.t = sl.t + dt
        local p = min(1, sl.t / sl.dur)
        j.alto = sin(p * pi) * 18
        j.volador = true
        Ent.mover(j, sl.vx * dt, sl.vy * dt)
        j.volador = false
        if p >= 1 then
            j.salto = nil; j.alto = 0
            local tx, ty = floor(j.x / TS) + 1, floor((j.y - 3) / TS) + 1
            local t = Sala.tipo(s, tx, ty)
            if t == "foso" or t == "agua" then
                j.cayendo = 0.5
                Snd.sonar("caida")
                if t == "agua" then Ent.estallido(j.x, j.y, {0.6, 0.8, 1}, 12, 60) end
            else
                Ent.humo(j.x, j.y, 3)
                if Ent.chocaCaja(j.x, j.y, j.hw, j.hh) then liberar(j) end
            end
        end
    else
        if j.kbx ~= 0 or j.kby ~= 0 then
            Ent.mover(j, j.kbx * dt, j.kby * dt)
            j.kbx, j.kby = j.kbx * 0.8, j.kby * 0.8
            if abs(j.kbx) + abs(j.kby) < 6 then j.kbx, j.kby = 0, 0 end
        end
        local ganchoActivo = false
        for _, e in ipairs(Ent.lista) do if e.tipo == "gancho" and not e.muerto then ganchoActivo = true end end
        if not ganchoActivo and not Juego.introJefe then moverJugador(j, dt) else j.anda = false end
        if revisarSuelo(j) then return end
        if bordes(j) then return end
    end
    -- ataque
    if j.ataque then
        j.ataque = j.ataque + dt / 0.26
        if j.ataque < 0.75 then golpeEspada(j) end
        if j.ataque >= 1 then j.ataque = nil end
    end
    Ent.actualizar(dt)
    -- contacto con enemigos y objetos
    for _, e in ipairs(Ent.lista) do
        if not e.muerto then
            if e.clase == "enemigo" and e.aturdido <= 0 and not e.intocable then
                if (e.x - j.x) ^ 2 + (e.y - j.y) ^ 2 < 10 * 10 and (j.alto or 0) < 8 then Juego.danarJugador(e.dano or 1, e.x, e.y) end
            elseif e.clase == "jefe" and PA.Jefes.tocaDano(e) then
                if (e.x - j.x) ^ 2 + (e.y - j.y) ^ 2 < (e.radio or 14) ^ 2 then Juego.danarJugador(e.dano or 2, e.x, e.y) end
            elseif e.clase == "item" and (not e.salto or e.salto <= 0) then
                if (e.x - j.x) ^ 2 + (e.y - j.y) ^ 2 < 12 * 12 then Juego.recoger(e) end
            elseif e.clase == "npc" then
                local dx, dy = j.x - e.x, j.y - e.y
                local d2 = dx * dx + dy * dy
                if d2 < 100 then local d = max(0.1, sqrt(d2)); Ent.mover(j, dx / d * 1.5, dy / d * 1.5) end
            end
        end
    end
    if s.sucia then W3.construir(s) end
    Juego.condiciones()
    Juego.camara(dt)
    Juego.actualizarAmbiente(dt)
end

-- ===================================================== camara
function Juego.camara(dt)
    local j = PA.jug
    if not j then return end
    local objetivo
    local I = PA.input or {}
    if Juego.introJefe and PA.jefe then
        objetivo = atan2(PA.jefe.x - j.x, PA.jefe.y - j.y)
        Juego.camYaw = lerpAng(Juego.camYaw, objetivo, dt * 4)
    elseif PA.fijo and not PA.fijo.muerto then
        objetivo = atan2(PA.fijo.x - j.x, PA.fijo.y - j.y)
        Juego.camYaw = lerpAng(Juego.camYaw, objetivo, dt * 5)
    elseif Juego.centrar then
        Juego.camYaw = lerpAng(Juego.camYaw, j.ang, dt * 8)
        if abs(angDif(Juego.camYaw, j.ang)) < 0.05 then Juego.centrar = false end
    elseif j.anda then
        local d = angDif(j.ang, Juego.camYaw)
        if abs(d) < 2.6 then Juego.camYaw = lerpAng(Juego.camYaw, j.ang, dt * 1.1) end
    end
    if I.l2 then Juego.camYaw = Juego.camYaw + dt * 2.2 end
    if I.r2 then Juego.camYaw = Juego.camYaw - dt * 2.2 end
    local px, pz = j.x / TS, j.y / TS
    local a = Juego.camYaw
    -- (antes) local dist, alto = 4.0, 2.9
    -- camara mas baja y cercana: se ve mas el mundo y menos el suelo
    local dist, alto = 3.6, 2.4
    if PA.jefe then dist, alto = 5.8, 3.7 end
    local ex, ez = px - sin(a) * dist, pz - cos(a) * dist
    -- no salir de la sala: si se acorta la distancia, la camara sube
    local m = -3.2
    local cx, cz = max(m, min(20 - m, ex)), max(m, min(14 - m, ez))
    if cx ~= ex or cz ~= ez then
        local d = sqrt((cx - px) ^ 2 + (cz - pz) ^ 2)
        alto = alto + (dist - d) * 0.8
        ex, ez = cx, cz
    end
    local tx, tz = px + sin(a) * 1.8, pz + cos(a) * 1.8
    local ty = 0.72 + (j.alto or 0) / TS * 0.5
    -- presentacion del jefe: la camara vuela hacia el y lo mira de cerca, luego regresa
    local ij, jf = Juego.introJefe, PA.jefe
    if ij and jf then
        local k = min(1, (ij.max - ij.t) / 0.6, ij.t / 0.6)
        k = k * k * (3 - 2 * k)
        local bx, bz = jf.x / TS, jf.y / TS
        local dx, dz = px - bx, pz - bz
        local l = max(0.01, sqrt(dx * dx + dz * dz))
        local giro = (ij.max - ij.t) * 0.12
        local cdx, cdz = dx / l * cos(giro) - dz / l * sin(giro), dz / l * cos(giro) + dx / l * sin(giro)
        local cer = (jf.tipo == "rey") and 4.2 or 5.2
        local hy = (jf.tipo == "golem" or jf.tipo == "serpiente") and 2.0 or 1.3
        ex, ez = ex + (bx + cdx * cer - ex) * k, ez + (bz + cdz * cer - ez) * k
        alto = alto + (hy + 0.9 - alto) * k
        tx, tz = tx + (bx - tx) * k, tz + (bz - tz) * k
        ty = ty + (hy - ty) * k
    end
    if Juego.temblorT > 0 then ex = ex + (rnd() - 0.5) * 0.15; alto = alto + (rnd() - 0.5) * 0.15 end
    G.camara(ex, alto, ez, tx, ty, tz)
end

-- ===================================================== particulas del clima
function Juego.actualizarAmbiente(dt)
    local s = PA.sala
    local A = Juego.amb
    if s.tipo == "mundo" and #A < 34 and rnd() < dt * 16 then
        local c = G.cam
        local e = s.estacion
        local col = (e == "invierno") and {1, 1, 1} or ((e == "otono") and {0.95, 0.5, 0.15} or ((e == "primavera") and {1, 0.7, 0.85} or {1, 1, 0.7}))
        A[#A + 1] = {x = c.tx + (rnd() - 0.5) * 14, y = 3.5 + rnd() * 1.5, z = c.tz + (rnd() - 0.5) * 14, vx = (rnd() - 0.5) * 0.6,
            vy = (e == "verano") and 0.15 or -(0.4 + rnd() * 0.5), c = col, vida = 6, fase = rnd() * 6}
    end
    local i = 1
    while i <= #A do
        local p = A[i]
        p.vida = p.vida - dt
        p.x = p.x + (p.vx + sin(G.tiempo * 2 + p.fase) * 0.3) * dt
        p.y = p.y + p.vy * dt
        if p.vida <= 0 or p.y < 0 then A[i] = A[#A]; A[#A] = nil else i = i + 1 end
    end
end

-- ===================================================== dibujar el mundo 3D
local function cielo(s)
    if s.tipo == "mundo" then
        local c1 = s.pal.cielo
        local c2 = G.niebla
        for i = 0, 19 do
            local c = D.mezcla(c1, c2, i / 19)
            lg.setColor(c[1], c[2], c[3], 1)
            lg.rectangle("fill", 0, i * 6, 320, 6)
        end
        lg.setColor(c2[1], c2[2], c2[3], 1)
        lg.rectangle("fill", 0, 120, 320, 120)
    else
        local c = G.niebla
        lg.setColor(c[1], c[2], c[3], 1)
        lg.rectangle("fill", 0, 0, 320, 240)
    end
end

function Juego.dibujar3D()
    local s, j = PA.sala, PA.jug
    if not s or not j then return end
    -- si todavia no hay camara (se dibuja antes del primer update), ponerla ya
    if not G.vp then Juego.camara(1) end
    cielo(s)
    -- luces (salas oscuras)
    G.apagarLuces()
    if s.oscuro then
        G.ponerLuz(1, j.x / TS, j.y / TS, PA.radioLuz() / TS)
        local i = 2
        if s.antorchas then
            for k, enc in pairs(s.antorchas) do
                if enc and i <= 6 then
                    local tx, ty = k:match("(%d+),(%d+)")
                    G.ponerLuz(i, tonumber(tx) - 0.5, tonumber(ty) - 0.5, 4.2)
                    i = i + 1
                end
            end
        end
        if Juego.flash and Juego.flash > 0 then G.ponerLuz(6, j.x / TS, j.y / TS, 7) end
    end
    W3.cielo(s, G.W, G.H)
    G.empezar()
    lg.setColor(1, 1, 1, 1)
    W3.dibujar(s, PA.estado ~= "titulo" and PA.estado ~= "final" and PA.estado ~= "intro" and PA.estado ~= "ayuda" and PA.estado ~= "cine")
    W3.dibujarAnimado(s, G.tiempo)
    if Juego.extra3D then Juego.extra3D() end
    if PA.estado == "cine" then PA.Historia.dibujar3D() else PA.Historia.dibujarChispaJuego(G.tiempo) end
    -- entidades
    for _, e in ipairs(Ent.lista) do
        if not e.muerto then
            local c = e.clase
            if c == "enemigo" then Mo.dibujarEnemigo(e)
            elseif c == "jefe" then Mo.dibujarJefe(e)
            elseif c == "npc" then Mo.dibujarNPC(e)
            elseif c == "proy" then Mo.dibujarProy(e)
            elseif c == "item" then Mo.dibujarItem(e)
            elseif c == "bomba" then Mo.dibujarBomba(e) end
        end
    end
    -- Maximo
    local visible = not (j.inv > 0 and floor(j.inv * 20) % 2 == 0) and not Juego.ocultarJug
    if visible then
        local px, pz = j.x / TS, j.y / TS
        local alto = (j.alto or 0) / TS
        Mo.sombra(px, pz, 0.32 - alto * 0.1)
        local atq = j.ataque
        local arriba = PA.premio ~= nil
        Mo.dibujarHumanoide(Mo.persona("maximo"), {x = px, y = alto, z = pz, yaw = j.ang, t = j.t, anda = j.anda and not j.salto,
            espada = (not arriba) and PA.save.espada or 0, escudo = PA.save.escudo and not arriba, ataque = atq, brazoArriba = arriba,
            herido = (j.inv > 0.8) and (j.inv - 0.8) or nil})
        dibujarFx(j, alto)
        if arriba then
            local id = PA.premio.id
            -- rayos de luz alrededor del premio levantado
            local tg = G.tiempo
            local cc = (id == "cristal") and {0.85, 0.6, 1} or {1, 0.9, 0.5}
            PA.Historia.brillo(px, 1.55 + alto, pz, 0.55 + sin(tg * 6) * 0.05, cc, 0.8)
            for i = 1, 8 do
                local an = tg * 1.5 + i * pi / 4
                local rr = 0.35 + (i % 2) * 0.15
                PA.Historia.brillo(px + cos(an) * rr, 1.55 + alto + sin(an * 2) * 0.12, pz + sin(an) * rr, 0.07, cc, 0.9)
            end
            G.brillo(1.3)
            local m = (id == "contenedor" or id == "pieza") and Mo.corazonM() or ((id == "cristal") and Mo.gema(D.hex("c88aff")) or Mo.icono3d(id))
            G.dibujar(m, px, 1.55 + alto, pz, G.tiempo * 2, 1.4)
            G.brillo(1)
        end
    end
    G.terminar()
    -- particulas (2D proyectadas)
    for _, p in ipairs(Ent.part) do
        local sx, sy, w = G.proyectar(p.x / TS, max(0, 8 + p.y0 - p.y) / TS, p.y0 / TS)
        if sx and w < 30 then
            local a = min(1, p.vida / p.max * 2)
            lg.setColor(p.c[1], p.c[2], p.c[3], (p.c[4] or 1) * a)
            local t = max(1, floor(p.tam * 4 / w + 0.5))
            lg.rectangle("fill", floor(sx), floor(sy), t, t)
        end
    end
    for _, p in ipairs(Juego.amb) do
        local sx, sy, w = G.proyectar(p.x, p.y, p.z)
        if sx and w < 20 then
            lg.setColor(p.c[1], p.c[2], p.c[3], 0.9)
            local t = (w < 6) and 2 or 1
            lg.rectangle("fill", floor(sx), floor(sy), t, t)
        end
    end
    -- estrellitas de aturdido
    for _, e in ipairs(Ent.lista) do
        if e.clase == "enemigo" and e.aturdido and e.aturdido > 0 then
            local sx, sy = G.proyectar(e.x / TS, 0.9, e.y / TS)
            if sx then
                for i = 0, 2 do
                    local a = G.tiempo * 6 + i * 2.1
                    lg.setColor(1, 0.95, 0.3, 1)
                    lg.rectangle("fill", sx + cos(a) * 6 - 1, sy + sin(a) * 2 - 1, 2, 2)
                end
            end
        end
    end
    -- marca de FIJAR
    if PA.fijo and not PA.fijo.muerto then
        local f = PA.fijo
        local h = (f.clase == "jefe") and 3.2 or 1.25
        if f.tipo == "rey" and f.fase == 3 then h = 5.2 end
        local sx, sy = G.proyectar(f.x / TS, h + sin(G.tiempo * 5) * 0.08, f.y / TS)
        if sx then
            lg.setColor(1, 0.85, 0.2, 1)
            lg.polygon("fill", sx - 6, sy - 8, sx + 6, sy - 8, sx, sy)
            lg.setColor(0.6, 0.1, 0.1, 1)
            lg.polygon("line", sx - 6, sy - 8, sx + 6, sy - 8, sx, sy)
        end
    end
    -- destello
    if Juego.flash and Juego.flash > 0 then
        lg.setColor(1, 1, 1, min(0.7, Juego.flash * 1.5))
        lg.rectangle("fill", 0, 0, 320, 240)
    end
end

-- ===================================================== textos de NPCs
function Juego.mision()
    local sv = PA.save
    if (sv.espada or 0) < 1 then return "Habla con el Abuelo Tomás en la plaza." end
    if not sv.jefes.d1 then return "Corta los arbustos del oeste y busca el Templo Raíz en el bosque." end
    if not sv.jefes.d2 then return "Ve al Lago Espejo. ¡Con el invierno el agua se congela!" end
    if not sv.jefes.d3 then return "Sube al Monte Escarcha (norte). Busca el portal del tiempo." end
    if not sv.jefes.d4 then return "Cruza al desierto (este del lago) con el gancho." end
    if not sv.jefes.d5 then return "Viaja al pasado y busca el viejo faro de la costa (oeste)." end
    return "¡Junta los 5 cristales y entra al Castillo Eclipse!"
end

function Juego.textoCartel(s)
    local c = s.cartel and Dt.PANTALLA[s.key] and Dt.PANTALLA[s.key].cartel
    local id = c and c[3]
    local T = {
        cartel_portal = "PORTAL DEL TIEMPO. Con el Reloj del Tiempo (botón Y) viajas entre PRESENTE y PASADO.",
        cartel_d1 = "TEMPLO RAÍZ. Los ojos de piedra solo despiertan con una piedrita.",
        cartel_monte = "MONTE ESCARCHA. Al norte hay un puente... y más allá, un derrumbe.",
        cartel_faro = "Al oeste está el Faro Sombrío. Hay un hoyo: ¡necesitas saltar!",
        cartel_cristales = "PUERTA DE LOS CRISTALES. Se abre con los 5 Cristales de Estación.",
    }
    return T[id] or "..."
end

function Juego.hablar(e)
    local sv = PA.save
    local id = e.tipo
    local nombre = ({abuelo = "Abuelo Tomás", joven = "Tomás (joven)", nina = "Sofi", ninapasado = "Niña del pasado", tendera = "Doña Lupe",
        tenderapasado = "Abuela de Lupe", pescador = "Ramón", herrero = "Bruno el herrero", nomada = "Nómada Zaida", marinera = "Marinera Tita",
        espiritu = "Espíritu del Bosque", yeti = "Yeti Copo", perro = "Firulais"})[id] or "Amigo"
    local L
    if id == "abuelo" then
        if (sv.espada or 0) < 1 then
            L = {"Aquí está, Máximo: mi vieja espada de madera. Con ella empecé yo también.",
                "Usa el botón A para dar un tajo.", "Corta los arbustos del oeste y entra al Bosque Susurro. ¡Tú puedes, caballero!"}
            PA.UI.dialogo(L, nombre, function() sv.espada = 1; Juego.premio("espada") end)
            return
        end
        L = {Juego.mision()}
    elseif id == "joven" then L = {"¿Quién eres? Me pareces conocido...", "Algún día seré abuelo y contaré historias de un héroe de gorra roja."}
    elseif id == "nina" then
        local n = PA.contarCristales()
        if n == 0 then L = {"¡El rey malo se llevó a Aurora! Yo vi todo desde la fuente.", "Dicen que en el bosque hay un templo entre raíces."}
        elseif n < 3 then L = {"¡Ya tienes " .. n .. " cristal" .. (n > 1 and "es" or "") .. "! Mi mamá dice que eres un héroe.", "¡Y que el rey malo le tiene miedo a la luz!"}
        elseif n < 5 then L = {"¡Ya casi! Cuando vuelva Aurora haremos otra fiesta. ¡Con pastel!"}
        else L = {"¡Los cinco cristales! ¡Ve al castillo y trae a Aurora!"} end
    elseif id == "ninapasado" then L = {"¡Hola! En mi tiempo el castillo era un jardín precioso."}
    elseif id == "tendera" or id == "tenderapasado" or id == "marinera" then
        if id == "marinera" and sv.era == "presente" then
            PA.UI.dialogo({"El viejo faro está al oeste, pero los árboles tapan el camino.", "¿Y si viajas al pasado? Los árboles eran chiquitos."}, nombre,
                function() PA.UI.abrirTienda(Dt.TIENDA2, "Tienda de la Playa") end)
            return
        end
        PA.UI.abrirTienda(id == "marinera" and Dt.TIENDA2 or Dt.TIENDA, (id == "marinera") and "Tienda de la Playa" or "Tienda de Doña Lupe")
        return
    elseif id == "pescador" then
        if sv.jefes.d2 then L = {"¡El lago está tranquilo otra vez! Los peces volvieron.", "Gracias, Máximo. Dicen que el Monte Escarcha está al norte."}
        else L = {"El Templo del Lago está en la isla del sur.", "Si fuera invierno, el agua se congelaría. ¿Tienes algo mágico?"} end
    elseif id == "herrero" then
        if sv.espada == 1 then
            if sv.gemas >= 100 then
                sv.gemas = sv.gemas - 100; sv.espada = 2
                PA.UI.dialogo({"¡Clang, clang! Tu espada ahora es de ACERO.", "Pega el doble de fuerte."}, nombre)
                Snd.sonar("item")
                return
            end
            L = {"Traigo 100 gemas y te hago una Espada de Acero."}
        elseif sv.espada == 2 then
            if PA.contarCristales() >= 4 and sv.gemas >= 200 then
                sv.gemas = sv.gemas - 200; sv.espada = 3
                PA.UI.dialogo({"Con la luz de los cristales forjé la ESPADA AURORA.", "¡La más fuerte de todas!"}, nombre)
                Snd.sonar("item")
                return
            end
            L = {"Con 4 cristales y 200 gemas puedo forjar la Espada Aurora."}
        else L = {"Esa Espada Aurora brilla como el sol. ¡Cuídala!"} end
    elseif id == "nomada" then L = {"La pirámide está al este del desierto.", "Las flores de primavera te lanzan por los aires. ¡Boing!"}
    elseif id == "espiritu" then
        if sv.jefes.d1 then L = {"El bosque respira de nuevo, pequeño caballero.", "Si ves un tocón mágico, el cetro cambia la estación."}
        else L = {"El templo está al norte de aquí.", "Las raíces guardan el Cetro de las Estaciones."} end
    elseif id == "yeti" then L = {"Brrr... ¡Hola! En verano crecen enredaderas en los acantilados.", "En el pasado aquí había arbolitos..."}
    elseif id == "perro" then L = {PA.contarCristales() >= 3 and "¡Guau! ¡Guau guau! (Firulais mueve la cola muy contento)" or "¡Guau guau!"}
    else L = {"¡Hola, Máximo!"} end
    PA.UI.dialogo(L, nombre)
end

-- ===================================================== final
function Juego.finalJuego()
    PA.save.completado = true
    Juego.guardarPos()
    PA.save.pos = {lugar = "mundo", sx = 3, sy = 2, x = 8.5 * 16, y = 10 * 16}
    PA.save.era = "presente"
    Juego.fundido(function()
        PA.UI.empezarFinal()
        if PA.Sav then PA.Sav.guardar() end
    end, 1.2)
end

return Juego
