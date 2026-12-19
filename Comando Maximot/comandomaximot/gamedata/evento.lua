-- =====================================================================
-- MaximotOS: EVENTO DOOMSDAY 2 "CHOQUE DE PLANETAS" (el mismo archivo en todos los juegos)   (4.0)
-- =====================================================================
-- (idea de Maximo) El DOOMSDAY se ve como PLANETAS QUE CHOCAN y lo trae el REY DEL FIN:
-- traje azul, capa azul oscuro y una MASCARA DE METAL plateada con un visor rojo que brilla.
-- El evento es por TIEMPO LIMITADO: termina el 28 de febrero de 2027 a las 23:59 (hora de la consola).
--
-- COMO SE USA (en una tabla que ya exista, para no gastar locales):
--   MIJUEGO.EV = require("evento")
--   if MIJUEGO.EV.activo() then ... end         -- el evento sigue? (se revisa cada 60 s como mucho)
--   MIJUEGO.EV.diasQuedan()                     -- dias que faltan (0 si ya termino; -1 si la consola no tiene la hora)
--   MIJUEGO.EV.textoAviso()                     -- "EVENTO DOOMSDAY: QUEDAN 12 DIAS" o "EL DOOMSDAY TERMINO. GRACIAS POR JUGAR"
--   MIJUEGO.EV.dibujarChoque(t, x, y, w, h, fuerza, modo)   -- la escena de los dos planetas que chocan
--        t: segundos desde que empezo; fuerza: 0.3 a 1.5 (1 normal: mas pedazos y mas temblor)
--        modo: "una" (por defecto: se acerca, choca y se queda el planeta ardiendo) o "bucle" (se repite cada 4.5 s)
--   MIJUEGO.EV.dibujarVillano(x, y, escala, t, modo, flash) -- el REY DEL FIN (x = centro, y = arriba de la cabeza)
--        modo: "parado", "risa", "furia" o "derrota". flash (opcional): true lo pinta blanco (cuando le pegas)
--        mide unos 34 x 40 pixeles por cada 1 de escala
--   MIJUEGO.EV.lluvia(dt [, cuantos])           -- mueve los pedazos de planeta ardiendo (maximo 40)
--   MIJUEGO.EV.dibujarLluvia(w, h)              -- los dibuja en la pantalla (0,0 a w,h)
--   MIJUEGO.EV.limpiarLluvia()                  -- los quita todos (al terminar el evento)
-- PARA PROBAR (solo pruebas): MIJUEGO.EV._ahora = os.time{...} cambia la fecha (nil = la de verdad)
--
-- RENDIMIENTO (4.0b): el fondo con estrellas y el REY DEL FIN se guardan en MALLAS (Mesh) la primera
-- vez que se ven y luego se dibujan de un jalon. La lluvia va en un solo SpriteBatch. Sin shaders ni canvas.
-- =====================================================================
local E = {_ahora = nil, cache = nil, tCache = -999, txt = nil, txtDias = nil}
local lg = love.graphics
local floor, max, min, sin, cos, pi, sqrt = math.floor, math.max, math.min, math.sin, math.cos, math.pi, math.sqrt

-- ---------------------------------------------------------------- la fecha
E.FIN = os.time({year = 2027, month = 2, day = 28, hour = 23, min = 59, sec = 59})
local function ahora() return E._ahora or os.time() end
local function relojMalo(t)
    local ok, d = pcall(os.date, "*t", t)
    return (not ok) or type(d) ~= "table" or (d.year or 0) < 2026
end
local function calcular()
    local t = ahora()
    if relojMalo(t) then return true, -1 end      -- la consola sin pila de reloj: el evento sigue
    if t > E.FIN then return false, 0 end
    return true, math.ceil((E.FIN - t) / 86400)
end
local function revisar()
    local reloj = love.timer and love.timer.getTime() or 0
    if E._ahora or not E.cache or reloj - E.tCache >= 60 then
        local a, d = calcular()
        E.tCache = reloj
        if not E.cache then E.cache = {} end
        E.cache.activo, E.cache.dias = a, d
    end
    return E.cache
end
function E.activo() return revisar().activo end
function E.diasQuedan() return revisar().dias end
function E.textoAviso()
    local c = revisar()
    local clave = c.activo and c.dias or "fin"
    if E.txtDias ~= clave then
        E.txtDias = clave
        if not c.activo then E.txt = "EL DOOMSDAY TERMINO. GRACIAS POR JUGAR"
        elseif c.dias < 0 then E.txt = "EVENTO DOOMSDAY: HASTA EL 28 FEB"
        elseif c.dias <= 1 then E.txt = "EVENTO DOOMSDAY: ULTIMO DIA!"
        else E.txt = "EVENTO DOOMSDAY: QUEDAN " .. c.dias .. " DIAS" end
    end
    return E.txt
end

-- ---------------------------------------------------------------- cosas que se preparan una vez
local G = nil
local function preparar()
    if G then return G end
    G = {estrellas = {}, pedazos = {}, lava = {}, lluvia = {}, grietas = {}}
    local rg = love.math.newRandomGenerator(20270228)
    for k = 1, 70 do
        G.estrellas[k] = {x = rg:random(), y = rg:random(), b = 0.3 + rg:random() * 0.7, f = rg:random() * 6, g = (k % 9 == 0) and 2 or 1}
    end
    -- pedazos que salen volando del choque (roca y lava)
    for k = 1, 36 do
        local a = rg:random() * pi * 2
        G.pedazos[k] = {a = a, v = 0.18 + rg:random() * 0.5, s = 1 + rg:random() * 2.6, lava = (k % 3 == 0),
            ca = cos(a), sa = sin(a), gira = rg:random() * 6, g = (rg:random() - 0.3) * 0.08}
    end
    -- chorros de lava (arcos)
    for k = 1, 14 do
        local a = (k / 14) * pi * 2 + rg:random() * 0.3
        G.lava[k] = {ca = cos(a), sa = sin(a), v = 0.12 + rg:random() * 0.18, s = 1.5 + rg:random() * 2}
    end
    -- grietas del planeta que queda ardiendo
    for k = 1, 9 do
        local a = (k / 9) * pi * 2 + rg:random() * 0.4
        G.grietas[k] = {ca = cos(a), sa = sin(a), l = 0.55 + rg:random() * 0.45,
            ca2 = cos(a + 0.5), sa2 = sin(a + 0.5)}
    end
    -- la lluvia de pedazos de planeta (40 fijos; se reusan)
    for k = 1, 40 do G.lluvia[k] = {x = 0, y = -1, vx = 0, vy = 0, s = 2, vida = 0, viva = false, c = k % 3} end
    G.rg = rg
    return G
end

-- ---------------------------------------------------------------- (4.0b) la GRABADORA: junta dibujos en una malla
-- Tiene las mismas funciones que love.graphics, pero en vez de dibujar guarda los triangulos.
local R = {v = nil, n = 0, c = {1, 1, 1, 1}, m = {1, 0, 0, 1, 0, 0}, pila = {}}
function R.empezar() R.v, R.n, R.m, R.pila = {}, 0, {1, 0, 0, 1, 0, 0}, {} end
function R.setColor(r, g, b, a) local c = R.c; c[1], c[2], c[3], c[4] = r, g, b, a or 1 end
function R.push() local m = R.m; R.pila[#R.pila + 1] = {m[1], m[2], m[3], m[4], m[5], m[6]} end
function R.pop() R.m = table.remove(R.pila) end
function R.translate(x, y) local m = R.m; m[5], m[6] = m[5] + m[1] * x + m[3] * y, m[6] + m[2] * x + m[4] * y end
function R.rotate(a)
    local m, c, s = R.m, cos(a), sin(a)
    m[1], m[2], m[3], m[4] = m[1] * c + m[3] * s, m[2] * c + m[4] * s, m[3] * c - m[1] * s, m[4] * c - m[2] * s
end
local function punto(x, y)
    local m, c = R.m, R.c
    R.n = R.n + 1
    R.v[R.n] = {m[1] * x + m[3] * y + m[5], m[2] * x + m[4] * y + m[6], 0, 0, c[1], c[2], c[3], c[4]}
end
function R.polygon(_, ...)
    local q = {...}
    for k = 3, #q - 3, 2 do punto(q[1], q[2]); punto(q[k], q[k + 1]); punto(q[k + 2], q[k + 3]) end
end
function R.rectangle(_, x, y, w, h) R.polygon("fill", x, y, x + w, y, x + w, y + h, x, y + h) end
function R.ellipse(_, x, y, rx, ry, n)
    n = n or 16
    for k = 0, n - 1 do
        local a, b = k / n * pi * 2, (k + 1) / n * pi * 2
        punto(x, y); punto(x + cos(a) * rx, y + sin(a) * ry); punto(x + cos(b) * rx, y + sin(b) * ry)
    end
end
function R.circle(_, x, y, r, n) R.ellipse("fill", x, y, r, r, n) end
function R.malla()
    local m = lg.newMesh(R.v, "triangles", "static")
    R.v = nil
    return m
end
-- el fondo del espacio (franjas, nebulosas y estrellas): se rehace solo si cambia el tamano
local FONDO = {w = 0, h = 0}
local function fondoEspacio(g, w, h)
    if FONDO.w == w and FONDO.h == h then return FONDO end
    FONDO.w, FONDO.h = w, h
    local m = min(w, h)
    R.empezar()
    for k = 0, 5 do
        local f = k / 5
        R.setColor(0.02 + 0.05 * f, 0.01 + 0.02 * f, 0.07 + 0.08 * f, 1)
        R.rectangle("fill", -4, -4 + floor(k * (h + 8) / 6), w + 8, floor((h + 8) / 6) + 2)
    end
    R.setColor(0.5, 0.15, 0.6, 0.12); R.circle("fill", w * 0.78, h * 0.25, m * 0.3, 20)
    R.setColor(0.2, 0.3, 0.8, 0.1); R.circle("fill", w * 0.2, h * 0.75, m * 0.28, 20)
    FONDO.cielo = R.malla()
    for q = 1, 3 do   -- 3 grupos de estrellas que brillan a distinto tiempo
        R.empezar()
        for k = q, #g.estrellas, 3 do
            local s = g.estrellas[k]
            R.setColor(1, 1, 1, s.b)
            R.rectangle("fill", floor(s.x * w), floor(s.y * h), s.g, s.g)
        end
        FONDO[q] = R.malla()
    end
    return FONDO
end

-- ---------------------------------------------------------------- colores (nada se crea en cada cuadro)
local function sc(r, g, b, a) lg.setColor(r, g, b, a or 1) end
local AZUL = {0.16, 0.42, 0.95}
local VERDE = {0.22, 0.75, 0.42}
local DOOM = {0.62, 0.1, 0.3}
local DOOM2 = {0.42, 0.08, 0.55}
local LAVA = {{1, 0.55, 0.1}, {1, 0.25, 0.08}, {1, 0.9, 0.35}}

-- un planeta redondo con sombra, brillo y detalles
local function planeta(cx, cy, r, tipo, giro)
    if tipo == 1 then   -- el planeta azul (oceanos y continentes verdes)
        sc(AZUL[1] * 0.45, AZUL[2] * 0.45, AZUL[3] * 0.6, 0.45); lg.circle("fill", cx, cy, r * 1.12, 28)   -- atmosfera
        sc(AZUL[1], AZUL[2], AZUL[3]); lg.circle("fill", cx, cy, r, 28)
        sc(VERDE[1], VERDE[2], VERDE[3])
        local gx = (giro % 1) * r * 0.9
        lg.circle("fill", cx - r * 0.35 + gx * 0.4, cy - r * 0.25, r * 0.32, 12)
        lg.circle("fill", cx + r * 0.25 - gx * 0.3, cy + r * 0.3, r * 0.28, 12)
        lg.circle("fill", cx + r * 0.05 + gx * 0.2, cy - r * 0.05, r * 0.2, 10)
        sc(1, 1, 1, 0.5); lg.circle("fill", cx - r * 0.1, cy - r * 0.62, r * 0.18, 10)   -- nubes
        sc(1, 1, 1, 0.35); lg.circle("fill", cx + r * 0.4, cy - r * 0.1, r * 0.14, 10)
    else                -- el planeta del DOOMSDAY (rojo y morado con crateres)
        sc(1, 0.2, 0.3, 0.3); lg.circle("fill", cx, cy, r * 1.15, 28)
        sc(DOOM[1], DOOM[2], DOOM[3]); lg.circle("fill", cx, cy, r, 28)
        sc(DOOM2[1], DOOM2[2], DOOM2[3])
        local gx = (giro % 1) * r * 0.6
        lg.circle("fill", cx + r * 0.3 - gx * 0.3, cy - r * 0.3, r * 0.3, 12)
        lg.circle("fill", cx - r * 0.35 + gx * 0.2, cy + r * 0.25, r * 0.24, 12)
        sc(0.25, 0.03, 0.12); lg.circle("fill", cx - r * 0.2, cy - r * 0.35, r * 0.12, 10); lg.circle("fill", cx + r * 0.38, cy + r * 0.35, r * 0.1, 10)
        sc(1, 0.6, 0.2, 0.8); lg.circle("fill", cx + r * 0.05, cy + r * 0.05, r * 0.06, 8)   -- un volcan que brilla
    end
    -- sombra del lado de abajo a la derecha y brillo arriba a la izquierda
    sc(0, 0, 0.05, 0.38); lg.circle("fill", cx + r * 0.28, cy + r * 0.28, r * 0.8, 24)
    sc(1, 1, 1, 0.22); lg.circle("fill", cx - r * 0.42, cy - r * 0.42, r * 0.22, 12)
end

-- ---------------------------------------------------------------- la escena: dos planetas que chocan
local DUR_ACERCA, DUR_TODO = 1.6, 4.5
function E.dibujarChoque(t, x, y, w, h, fuerza, modo)
    local g = preparar()
    fuerza = max(0.3, min(1.5, fuerza or 1))
    if modo == "bucle" then t = t % DUR_TODO end
    t = max(0, t or 0)
    local m = min(w, h)
    local cx, cy = x + w * 0.5, y + h * 0.48
    -- temblor del choque (sin numeros al azar: no cambia los del juego)
    local tc = t - DUR_ACERCA
    local tiembla = (tc > 0 and tc < 1.2) and (1.2 - tc) * 2.5 * fuerza * (m / 200) or 0
    local dx, dy = sin(t * 71) * tiembla, cos(t * 53) * tiembla
    lg.push()
    lg.translate(dx, dy)
    -- fondo: espacio con franjas, nebulosas y estrellas que brillan (4.0b: en 4 mallas)
    local fo = fondoEspacio(g, w, h)
    lg.setColor(1, 1, 1, 1); lg.draw(fo.cielo, x, y)
    for q = 1, 3 do lg.setColor(1, 1, 1, 0.55 + 0.45 * sin(t * 3 + q * 2.1)); lg.draw(fo[q], x, y) end
    --[[ (antes) 70 estrellas dibujadas una por una en cada cuadro
    -- fondo: espacio con franjas y estrellas que brillan
    for k = 0, 5 do
        local f = k / 5
        sc(0.02 + 0.05 * f, 0.01 + 0.02 * f, 0.07 + 0.08 * f, 1)
        lg.rectangle("fill", x - 4, y - 4 + floor(k * (h + 8) / 6), w + 8, floor((h + 8) / 6) + 2)
    end
    for k = 1, #g.estrellas do
        local s = g.estrellas[k]
        sc(1, 1, 1, s.b * (0.55 + 0.45 * sin(t * 3 + s.f)))
        lg.rectangle("fill", floor(x + s.x * w), floor(y + s.y * h), s.g, s.g)
    end
    -- una nebulosa morada atras
    sc(0.5, 0.15, 0.6, 0.12); lg.circle("fill", x + w * 0.78, y + h * 0.25, m * 0.3, 20)
    sc(0.2, 0.3, 0.8, 0.1); lg.circle("fill", x + w * 0.2, y + h * 0.75, m * 0.28, 20)
    ]]
    local rA, rB = m * 0.17, m * 0.15
    if t < DUR_ACERCA then
        -- se acercan cada vez mas rapido
        local p = t / DUR_ACERCA
        local e = p * p
        local ax = (x - rA * 0.5) + (cx - rA * 0.7 - (x - rA * 0.5)) * e
        local ay = (y + h * 0.72) + (cy + rA * 0.1 - (y + h * 0.72)) * e
        local bx = (x + w + rB * 0.5) + (cx + rB * 0.7 - (x + w + rB * 0.5)) * e
        local by = (y + h * 0.2) + (cy - rB * 0.1 - (y + h * 0.2)) * e
        -- estelas
        sc(0.4, 0.7, 1, 0.18); lg.circle("fill", ax - rA * 0.6, ay + rA * 0.15, rA * 0.8, 16)
        sc(1, 0.3, 0.4, 0.18); lg.circle("fill", bx + rB * 0.6, by - rB * 0.15, rB * 0.8, 16)
        -- el jalon de gravedad entre los dos (brilla mas al acercarse)
        if p > 0.45 then
            local a = (p - 0.45) / 0.55
            sc(1, 0.85, 0.6, 0.35 * a); lg.setLineWidth(max(1, m / 120))
            lg.line(ax + rA * 0.8, ay, bx - rB * 0.8, by)
            lg.setLineWidth(1)
        end
        planeta(ax, ay, rA, 1, t * 0.25)
        planeta(bx, by, rB, 2, -t * 0.3)
    else
        local tt = tc
        -- el planeta que queda: se juntan y arden
        local rr = m * (0.19 + 0.04 * min(1, tt / 1.2))
        local pul = 0.5 + 0.5 * sin(t * 6)
        sc(1, 0.35, 0.1, 0.22 + 0.12 * pul); lg.circle("fill", cx, cy, rr * 1.35, 28)
        sc(0.35, 0.06, 0.08); lg.circle("fill", cx, cy, rr, 28)
        sc(0.55, 0.12, 0.3); lg.circle("fill", cx - rr * 0.2, cy - rr * 0.15, rr * 0.75, 24)
        -- grietas de lava que brillan
        lg.setLineWidth(max(1, m / 100))
        for k = 1, #g.grietas do
            local gr = g.grietas[k]
            local l = rr * gr.l * min(1, tt * 1.5)
            local c = LAVA[(k % 3) + 1]
            sc(c[1], c[2], c[3], 0.65 + 0.35 * pul)
            local mx, my = cx + gr.ca * l * 0.55, cy + gr.sa * l * 0.55
            lg.line(cx, cy, mx, my, cx + gr.ca2 * l * 0.6 + gr.ca * l * 0.35, cy + gr.sa2 * l * 0.6 + gr.sa * l * 0.35)
        end
        lg.setLineWidth(1)
        sc(1, 0.9, 0.4, 0.75 + 0.25 * pul); lg.circle("fill", cx, cy, rr * 0.22, 14)   -- el nucleo al rojo vivo
        sc(0, 0, 0, 0.3); lg.circle("fill", cx + rr * 0.3, cy + rr * 0.3, rr * 0.7, 20)
        -- chorros de lava en arco
        for k = 1, #g.lava do
            local L = g.lava[k]
            local d = min(tt, 2.2) * L.v * m
            local caida = (tt * tt) * m * 0.02
            local lx, ly = cx + L.ca * (rr + d), cy + L.sa * (rr + d) + caida
            local a = max(0, 1 - tt / 3.2)
            if a > 0 then
                local c = LAVA[(k % 3) + 1]
                sc(c[1], c[2], c[3], a); lg.circle("fill", lx, ly, L.s * (m / 200) * 1.4, 8)
            end
        end
        -- pedazos que salen volando (roca y lava) y se frenan poco a poco
        local n = floor(#g.pedazos * min(1, 0.4 + fuerza * 0.6))
        local viaje = (1 - math.exp(-tt * 1.3)) / 1.3
        for k = 1, n do
            local p = g.pedazos[k]
            local d = rr * 0.8 + p.v * m * viaje * 1.6
            local px, py = cx + p.ca * d, cy + p.sa * d + p.g * m * tt
            local s = p.s * (m / 200) * 1.6
            if p.lava then
                local c = LAVA[(k % 3) + 1]
                sc(c[1], c[2], c[3], 0.35); lg.circle("fill", px, py, s * 1.6, 8)
                sc(c[1], c[2], c[3], 1)
            else
                sc(0.32, 0.26, 0.28, 1)
            end
            local q = s * (0.6 + 0.4 * sin(t * 3 + p.gira))
            lg.polygon("fill", px - s, py, px, py - q, px + s, py, px, py + q)
            if not p.lava then sc(1, 0.5, 0.15, 0.8); lg.rectangle("fill", floor(px), floor(py), 1, 1) end
        end
        -- la onda expansiva: un anillo que crece y se apaga (y otro detras)
        for k = 0, 1 do
            local ta = tt - k * 0.35
            if ta > 0 and ta < 2.4 then
                local rad = ta * m * 0.55 * (1 + k * 0.2)
                local a = (1 - ta / 2.4) * (0.75 - k * 0.3) * min(1, fuerza)
                lg.setLineWidth(max(1, (3 - k) * m / 200 * (1 - ta / 2.4) * 2))
                sc(1, 0.95 - k * 0.4, 0.8 - k * 0.5, a)
                lg.ellipse("line", cx, cy, rad, rad * 0.62, 36)
            end
        end
        lg.setLineWidth(1)
        -- el destello del choque
        if tt < 0.6 then
            sc(1, 1, 0.95, (1 - tt / 0.6) * min(1, 0.6 + fuerza * 0.4))
            lg.rectangle("fill", x - 4, y - 4, w + 8, h + 8)
            sc(1, 1, 1, 1 - tt / 0.6); lg.circle("fill", cx, cy, m * (0.1 + tt), 24)
        end
    end
    lg.pop()
end

-- ---------------------------------------------------------------- el REY DEL FIN con su MASCARA DE METAL
local P = lg   -- con que se dibuja: love.graphics o la GRABADORA (4.0b)
local VF = 0   -- cuanto blanco se le suma (cuando le pegan)
local function vc(r, g, b, a) P.setColor(min(1, r + VF), min(1, g + VF), min(1, b + VF), a or 1) end
local function rc(x, y, w, h) P.rectangle("fill", x, y, w, h) end
local TRAJE, TRAJE_C, TRAJE_O = {0.12, 0.3, 0.78}, {0.3, 0.55, 1}, {0.05, 0.12, 0.36}
local CAPA, CAPA_IN = {0.04, 0.08, 0.26}, {0.1, 0.18, 0.48}
local PLATA, PLATA_C, PLATA_O = {0.76, 0.79, 0.86}, {0.96, 0.97, 1}, {0.48, 0.51, 0.6}
local PICO = {0.12, 0.11, 0.18}
local function pintarVillano(t, modo)
    local furia, risa, derrota = modo == "furia", modo == "risa", modo == "derrota"
    local visor = 0.6 + 0.4 * sin(t * 8)
    if furia then visor = 0.85 + 0.15 * sin(t * 20) end
    if derrota then visor = (floor(t * 9) % 3 == 0) and 0.15 or 0.45 end
    -- aura roja de la FURIA
    if furia then
        P.setColor(1, 0.1, 0.15, 0.22 + 0.1 * sin(t * 12)); P.circle("fill", 0, 16, 26, 20)
    end
    -- CAPA azul oscuro (se mueve con el viento)
    local ondula = sin(t * (furia and 9 or 4)) * (derrota and 0.5 or 2)
    vc(CAPA[1], CAPA[2], CAPA[3])
    P.polygon("fill", -11, 14, 11, 14, 16 + ondula, 35, 6 + ondula * 0.5, 33, 0, 36, -6 - ondula * 0.5, 33, -16 - ondula, 35)
    vc(CAPA_IN[1], CAPA_IN[2], CAPA_IN[3])
    P.polygon("fill", -8, 16, 8, 16, 11 + ondula, 33, 0, 34, -11 - ondula, 33)
    -- piernas azules con botas de metal
    if derrota then   -- de rodillas
        vc(TRAJE_O[1], TRAJE_O[2], TRAJE_O[3]); rc(-8, 27, 6, 3); rc(2, 27, 6, 3)
        vc(PLATA_O[1], PLATA_O[2], PLATA_O[3]); rc(-9, 29, 7, 2); rc(2, 29, 7, 2)
    else
        vc(TRAJE_O[1], TRAJE_O[2], TRAJE_O[3]); rc(-7, 28, 5, 4); rc(2, 28, 5, 4)
        vc(PLATA[1], PLATA[2], PLATA[3]); rc(-8, 32, 6, 2); rc(2, 32, 6, 2)
        vc(PLATA_C[1], PLATA_C[2], PLATA_C[3]); rc(-8, 32, 3, 1); rc(2, 32, 3, 1)
    end
    -- el cuerpo: TRAJE AZUL con hombreras y cinturon de metal
    vc(TRAJE[1], TRAJE[2], TRAJE[3]); rc(-10, 15, 20, 13)
    vc(TRAJE_C[1], TRAJE_C[2], TRAJE_C[3]); rc(-10, 15, 20, 1); rc(-8, 17, 2, 9)
    vc(TRAJE_O[1], TRAJE_O[2], TRAJE_O[3]); rc(6, 17, 2, 9)
    vc(PLATA[1], PLATA[2], PLATA[3]); rc(-10, 26, 20, 2)
    vc(PLATA_O[1], PLATA_O[2], PLATA_O[3]); rc(-2, 26, 4, 2)
    -- el emblema del pecho: un planeta partido (rojo en plata)
    vc(PLATA[1], PLATA[2], PLATA[3]); P.circle("fill", 0, 20.5, 3.2, 12)
    P.setColor(1, 0.15 + 0.2 * visor, 0.15, 1); P.circle("fill", 0, 20.5, 2.2, 10)
    vc(PLATA_O[1], PLATA_O[2], PLATA_O[3]); P.polygon("fill", -0.6, 18, 0.8, 20, -0.4, 21, 0.6, 23, -0.8, 21.2, 0.4, 20.2)
    -- hombreras
    vc(TRAJE_O[1], TRAJE_O[2], TRAJE_O[3]); rc(-15, 14, 6, 5); rc(9, 14, 6, 5)
    vc(PLATA[1], PLATA[2], PLATA[3]); rc(-15, 14, 6, 1); rc(9, 14, 6, 1)
    vc(PICO[1], PICO[2], PICO[3]); P.polygon("fill", -15, 14, -13, 11, -11, 14); P.polygon("fill", 11, 14, 13, 11, 15, 14)
    -- brazos y GUANTES de metal
    if furia then   -- los punos arriba
        vc(TRAJE[1], TRAJE[2], TRAJE[3]); rc(-15, 6, 4, 10); rc(11, 6, 4, 10)
        vc(PLATA[1], PLATA[2], PLATA[3]); rc(-16, 2, 6, 5); rc(10, 2, 6, 5)
        vc(PLATA_C[1], PLATA_C[2], PLATA_C[3]); rc(-16, 2, 6, 1); rc(10, 2, 6, 1)
    elseif risa then   -- una mano en la panza y la otra arriba
        vc(TRAJE[1], TRAJE[2], TRAJE[3]); rc(-14, 19, 4, 6); rc(11, 10, 4, 9)
        vc(PLATA[1], PLATA[2], PLATA[3]); rc(-11, 23, 6, 4); rc(10, 7, 6, 4)
        vc(PLATA_C[1], PLATA_C[2], PLATA_C[3]); rc(-11, 23, 6, 1); rc(10, 7, 6, 1)
    elseif derrota then   -- los brazos caidos hacia el frente
        vc(TRAJE[1], TRAJE[2], TRAJE[3]); rc(-14, 19, 4, 8); rc(10, 19, 4, 8)
        vc(PLATA_O[1], PLATA_O[2], PLATA_O[3]); rc(-15, 27, 6, 4); rc(9, 27, 6, 4)
    else              -- parado: los brazos a los lados
        vc(TRAJE[1], TRAJE[2], TRAJE[3]); rc(-14, 19, 4, 9); rc(10, 19, 4, 9)
        vc(PLATA[1], PLATA[2], PLATA[3]); rc(-15, 27, 6, 4); rc(9, 27, 6, 4)
        vc(PLATA_C[1], PLATA_C[2], PLATA_C[3]); rc(-15, 27, 6, 1); rc(9, 27, 6, 1)
    end
    -- cuello
    vc(TRAJE_O[1], TRAJE_O[2], TRAJE_O[3]); rc(-3, 12, 6, 3)
    -- la cabeza (se echa para atras al reirse y se agacha derrotado)
    P.push()
    P.translate(0, 12)
    if risa then P.rotate(-0.12 + sin(t * 11) * 0.05) elseif derrota then P.rotate(0.22); P.translate(0, 1) end
    P.translate(0, -12)
    -- capucha azul
    vc(TRAJE_O[1], TRAJE_O[2], TRAJE_O[3]); P.polygon("fill", -9, 3, 9, 3, 9, 13, -9, 13)
    vc(TRAJE[1], TRAJE[2], TRAJE[3]); P.polygon("fill", -8, 1, 8, 1, 9, 5, -9, 5)
    -- corona de picos oscuros (con una gema roja)
    vc(PICO[1], PICO[2], PICO[3])
    rc(-8, 0, 16, 2)
    for p = 0, 4 do P.polygon("fill", -8 + p * 3.5, 0, -6.2 + p * 3.5, -5 - ((p == 2) and 2 or 0), -4.5 + p * 3.5, 0) end
    P.setColor(1, 0.15, 0.2, 1); rc(-1, 0, 2, 1)
    vc(0.45, 0.45, 0.55); rc(-8, 0, 16, 0.6)
    -- la MASCARA DE METAL: placa plateada con forma de escudo
    vc(PLATA[1], PLATA[2], PLATA[3]); P.polygon("fill", -6.5, 3, 6.5, 3, 7, 8, 4, 13.5, -4, 13.5, -7, 8)
    vc(PLATA_C[1], PLATA_C[2], PLATA_C[3]); P.polygon("fill", -6.5, 3, -1, 3, -1.5, 13.5, -4, 13.5, -7, 8)    -- luz del lado izquierdo
    vc(PLATA_O[1], PLATA_O[2], PLATA_O[3]); P.polygon("fill", 4.5, 3, 6.5, 3, 7, 8, 4, 13.5, 2.5, 13.5)       -- sombra del lado derecho
    vc(PLATA_O[1], PLATA_O[2], PLATA_O[3]); rc(-0.5, 3, 1, 3); rc(-0.5, 9, 1, 4)                              -- la raya del centro
    -- remaches y ranuras de las mejillas
    vc(PLATA_O[1], PLATA_O[2], PLATA_O[3]); rc(-6, 4, 1, 1); rc(5, 4, 1, 1)
    vc(0.15, 0.15, 0.22); rc(-5, 10, 2, 0.8); rc(-5, 11.5, 2, 0.8); rc(3, 10, 2, 0.8); rc(3, 11.5, 2, 0.8)
    -- el VISOR rojo que brilla
    P.setColor(1, 0.1, 0.1, 0.35 * visor); P.ellipse("fill", 0, 7, 8.5 + visor * (furia and 3 or 1.5), 3.2, 16)
    vc(0.08, 0.02, 0.05); P.polygon("fill", -5.5, 6, 5.5, 6, 4.5, 8, -4.5, 8)
    P.setColor(1, 0.12 + 0.35 * visor, 0.1 + 0.1 * visor, 0.4 + 0.6 * visor); P.polygon("fill", -5, 6.5, 5, 6.5, 4.2, 7.6, -4.2, 7.6)
    P.setColor(1, 0.85, 0.8, visor); rc(-3.5, 6.6, 1.5, 0.6)
    P.pop()
    -- chispas cuando esta derrotado
    if derrota and floor(t * 10) % 4 == 0 then
        P.setColor(1, 0.85, 0.3, 1); rc(4 + sin(t * 13) * 3, 4 + cos(t * 7) * 2, 1, 1); rc(-6 + cos(t * 9) * 2, 18, 1, 1)
    end
end
-- (4.0b) 24 poses por modo (12 por segundo): cada una se graba la primera vez que se usa
local POSES, FPS_POSE, N_POSES = {parado = {}, risa = {}, furia = {}, derrota = {}}, 12, 24
function E.dibujarVillano(x, y, escala, t, modo, flash)
    t = t or 0
    modo = POSES[modo] and modo or "parado"
    escala = escala or 1
    lg.push()
    lg.translate(floor(x), floor(y))
    lg.scale(escala, escala)
    -- como se mueve segun el modo (esto si es en cada cuadro, para que se vea suave)
    local bx, by = 0, 0
    if modo == "risa" then by = -math.abs(sin(t * 11)) * 1.2
    elseif modo == "furia" then bx = sin(t * 47) * 0.7
    elseif modo == "derrota" then by = 5
    else by = sin(t * 2.2) * 0.6 end
    lg.translate(bx, by)
    if flash then
        VF = 0.65; pintarVillano(t, modo); VF = 0   -- blanco un momento: directo
    else
        local n = floor(t * FPS_POSE) % N_POSES
        local malla = POSES[modo][n]
        if not malla then
            R.empezar(); P = R
            pintarVillano(n / FPS_POSE, modo)
            P = lg
            malla = R.malla(); POSES[modo][n] = malla
        end
        lg.setColor(1, 1, 1, 1); lg.draw(malla)
    end
    lg.pop()
end

-- ---------------------------------------------------------------- lluvia de pedazos de planeta ardiendo
local function nacer(p, rg)
    -- entran por arriba o por la derecha y caen en diagonal hacia la izquierda
    if rg:random() < 0.6 then p.x, p.y = 0.1 + rg:random() * 1.1, -0.05 - rg:random() * 0.2
    else p.x, p.y = 1.05 + rg:random() * 0.1, rg:random() * 0.6 end
    p.vx = -(0.1 + rg:random() * 0.14)
    p.vy = 0.32 + rg:random() * 0.3
    p.s = 1 + rg:random() * 2.2
    p.vida = 3 + rg:random() * 2
    p.viva = true
end
function E.lluvia(dt, cuantos)
    local g = preparar()
    cuantos = min(40, cuantos or 40)
    dt = min(dt or 0, 0.1)
    local L = g.lluvia
    for k = 1, 40 do
        local p = L[k]
        if p.viva then
            p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
            p.vida = p.vida - dt
            if p.y > 1.08 or p.x < -0.1 or p.vida <= 0 then p.viva = false end
        end
        if not p.viva and k <= cuantos and g.rg:random() < dt * 1.6 then nacer(p, g.rg) end
    end
end
function E.limpiarLluvia()
    local g = preparar()
    for k = 1, 40 do g.lluvia[k].viva = false end
end
local LL = nil   -- (4.0b) la lluvia en un solo SpriteBatch
local function loteLluvia()
    if LL then return LL end
    local d = love.image.newImageData(8, 2)
    for px = 0, 7 do for py = 0, 1 do d:setPixel(px, py, 1, 1, 1, px < 2 and 1 or (1 - (px - 2) / 6)) end end
    local img = lg.newImage(d); img:setFilter("nearest", "nearest")
    LL = {lote = lg.newSpriteBatch(img, 130, "stream"), solido = lg.newQuad(0, 0, 1, 1, 8, 2), estela = lg.newQuad(2, 0, 6, 2, 8, 2)}
    return LL
end
function E.dibujarLluvia(w, h)
    local g = preparar()
    local L, l = g.lluvia, loteLluvia()
    local b, hay = l.lote, false
    local k2 = max(1, min(w, h) / 200)
    b:clear()
    for k = 1, 40 do
        local p = L[k]
        if p.viva then
            hay = true
            local x, y = p.x * w, p.y * h
            local s = p.s * k2
            local ex, ey = -p.vx * w * 0.13, -p.vy * h * 0.13
            b:setColor(1, 0.55, 0.15, 0.5)   -- la estela de fuego (se apaga hacia atras)
            b:add(l.estela, x, y, math.atan2(ey, ex), sqrt(ex * ex + ey * ey) / 6, 0.5, 0, 1)
            local qx, qy, q = floor(x - s / 2), floor(y - s / 2), math.ceil(s)
            b:setColor(0.28, 0.2, 0.2, 1); b:add(l.solido, qx, qy, 0, q, q)
            local c, i = LAVA[p.c + 1], max(1, floor(s * 0.6))
            b:setColor(c[1], c[2], c[3], 1); b:add(l.solido, qx, qy, 0, i, i)
        end
    end
    if hay then lg.setColor(1, 1, 1, 1); lg.draw(b) end
end

return E
