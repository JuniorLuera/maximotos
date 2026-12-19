-- =====================================================================
-- MAXI AVENTURA  -  juego original de Maximoto Games para MaximotOS (LOVE 11.x)
-- =====================================================================
-- MAXI es un robot explorador con bufanda roja y espada de luz. El malvado
-- REY SOMBRA robo las 8 ESTRELLAS DEL VALLE y las escondio en 8 mazmorras.
-- Recorre el VALLE pantalla por pantalla (bosque, lago, desierto, montana,
-- cementerio, nieve, volcan y castillo), habla con los robots viejos de las
-- cuevas, compra en las tiendas con GEMAS, busca secretos y piezas de
-- corazon, consigue los objetos de cada mazmorra (cada uno abre caminos
-- nuevos), vence a los jefes y al final entra al CASTILLO SOMBRA.
--
-- Consola: cruceta/stick mover, A espada (mantener y soltar = giro),
--          B usar objeto, X/Y mapa, L1/R1 cambiar objeto,
--          START inventario (pausa), SELECT+START guardar y salir.
-- PC:      flechas, Z espada, X objeto, C mapa, Q/E cambiar, Enter inventario
-- Guardado automatico en 3 ranuras. Dificultad FACIL o NORMAL.
-- Todo el arte se dibuja con codigo (pixel art) al iniciar.
--   * (logros) LOGROS: GANA PUNTOS MAXIMOT (PM). 34 logros con cartel, sonido y su pantalla (TITULO e INVENTARIO).
--   * (texturas) TEXTURAS NUEVAS: suelo del valle, pisos y muros de las mazmorras, arboles, rocas, MAXI y enemigos
-- =====================================================================
local W, H = 200, 200
local TS, COLS, FILAS = 10, 20, 17
local HUD = 30
local PW, PH = COLS * TS, FILAS * TS      -- 200 x 170: la zona de juego
local PASO = 1 / 60
local lg = love.graphics
local floor, ceil, min, max, abs, sqrt = math.floor, math.ceil, math.min, math.max, math.abs, math.sqrt
local sin, cos, atan2, pi = math.sin, math.cos, math.atan2, math.pi
local rnd = love.math.random
local DX, DY = {0, 0, -1, 1}, {1, -1, 0, 0}   -- 1 abajo, 2 arriba, 3 izquierda, 4 derecha
local canvas
local escala, offX, offY = 3, 0, 0

-- espacios de nombres (asi hay pocas variables locales arriba)
local G = {estado = "titulo", t = 0, acum = 0, ent = {}, menu = {}}
local save = nil
local P = {x = 96, y = 80, w = 8, h = 8, dir = 1, anim = 0, atk = 0, inv = 0, kbx = 0, kby = 0, kbt = 0, carga = 0, giro = 0}
local ARTE, Lz, TIL, Q = {}, {}, {}, {}
local Mundo, Maz, Area, Jug, Ene, Jefe, Proj, Part, Pick = {}, {}, {}, {}, {}, {}, {}, {}, {}
local UI, Sav, Ent, Snd, Dib = {}, {}, {}, {}, {}
local V2 = {super = 0, comboN = 0, comboT = -9}   -- (2.0) cosas nuevas de la ACTUALIZACION 2.0
local ATLAS

local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
local function choca(ax, ay, aw, ah, bx, by, bw, bh) return ax < bx + bw and bx < ax + aw and ay < by + bh and by < ay + ah end

-- ------------------------------------------------------------------ paleta (letras -> color)
local PAL = {
    k = {0.10, 0.09, 0.15}, K = {0.24, 0.22, 0.32}, x = {0.05, 0.03, 0.08},
    g = {0.46, 0.49, 0.60}, G = {0.72, 0.75, 0.82}, w = {0.94, 0.96, 1.00}, W = {1, 1, 1},
    r = {0.90, 0.24, 0.28}, R = {0.58, 0.12, 0.20}, o = {1.00, 0.56, 0.16}, y = {1.00, 0.84, 0.26}, Y = {1.00, 0.97, 0.66},
    l = {0.50, 0.86, 0.30}, v = {0.24, 0.62, 0.28}, V = {0.12, 0.38, 0.22},
    c = {0.46, 0.94, 1.00}, b = {0.26, 0.54, 0.98}, B = {0.16, 0.24, 0.58},
    p = {0.70, 0.42, 1.00}, P = {0.40, 0.22, 0.60}, m = {1.00, 0.48, 0.76},
    n = {0.62, 0.42, 0.26}, N = {0.38, 0.24, 0.16}, s = {0.96, 0.82, 0.56}, S = {0.80, 0.62, 0.38},
    i = {0.78, 0.92, 1.00}, e = {0.30, 0.66, 0.54}, E = {0.15, 0.42, 0.38},
    u = {0.60, 0.56, 0.74}, U = {0.38, 0.34, 0.50}, h = {0.90, 0.94, 0.99}, H = {0.66, 0.74, 0.88},
    a = {0.36, 0.28, 0.31}, A = {0.21, 0.16, 0.20}, j = {0.58, 0.48, 0.33}, J = {0.40, 0.32, 0.22},
    f = {0.44, 0.40, 0.54}, F = {0.27, 0.24, 0.35},
}
local function color(c, a)
    if type(c) == "string" then c = PAL[c] end
    lg.setColor(c[1], c[2], c[3], a or 1)
end

-- ------------------------------------------------------------------ fuente pixel 3x5 (solo estos glifos)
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
    ["9"]={"111","101","111","001","110"}, ["."]={"0","0","0","0","1"}, ["!"]={"1","1","1","0","1"},
    ["-"]={"000","000","111","000","000"}, [":"]={"0","1","0","1","0"}, ["+"]={"000","010","111","010","000"},
    ["/"]={"001","001","010","100","100"}, ["%"]={"101","001","010","100","101"}, [","]={"0","0","0","1","1"},
    ["?"]={"110","001","010","000","010"}, [">"]={"100","010","001","010","100"}, ["<"]={"001","010","100","010","001"},
    ["("]={"01","10","10","10","01"}, [")"]={"10","01","01","01","10"}, ["'"]={"1","1","0","0","0"},
    ["="]={"000","111","000","111","000"}, ["*"]={"000","101","010","101","000"}, [" "]={"00","00","00","00","00"},
}

function ARTE.crearFuente()
    local chars = {}
    for k in pairs(GLIFOS) do chars[#chars + 1] = k end
    for b = 97, 122 do chars[#chars + 1] = string.char(b) end   -- minusculas = mayusculas
    table.sort(chars)
    local function gl(ch) return GLIFOS[ch] or GLIFOS[ch:upper()] end
    local ancho = 1
    for _, ch in ipairs(chars) do ancho = ancho + #gl(ch)[1] + 1 end
    local id = love.image.newImageData(ancho, 5)
    local x = 0
    for _, ch in ipairs(chars) do
        for y = 0, 4 do id:setPixel(x, y, 1, 0, 1, 1) end
        x = x + 1
        local g = gl(ch)
        for f = 1, 5 do for c = 1, #g[1] do
            if g[f]:sub(c, c) == "1" then id:setPixel(x + c - 1, f - 1, 1, 1, 1, 1) end
        end end
        x = x + #g[1]
    end
    for y = 0, 4 do id:setPixel(x, y, 1, 0, 1, 1) end
    ARTE.fuente = lg.newImageFont(id, table.concat(chars), 1)
    ARTE.fuente:setFilter("nearest", "nearest")
    local clase = {}
    for _, ch in ipairs(chars) do clase[#clase + 1] = ch:match("%w") and ch or ("%" .. ch) end
    ARTE.raro = "[^" .. table.concat(clase) .. "]"
    lg.setFont(ARTE.fuente)
end

local TXT_CHECK = nil    -- en la prueba: junta los textos que se salen de la pantalla
ARTE.limpio, ARTE.nLimpio = {}, 0   -- (3.0) textos ya revisados
local function textoAncho(s, t)
    return max(0, ARTE.fuente:getWidth(s) - 1) * (t or 1)
end
local function texto(s, x, y, t, col, a)
    t = t or 1
    if col then color(col, a) end
    -- if s:find(ARTE.raro) then s = s:gsub(ARTE.raro, " ") end   (antes: se buscaba en cada texto de cada cuadro)
    local lim = ARTE.limpio[s]   -- (3.0) cada texto se revisa una sola vez
    if lim == nil then
        if ARTE.nLimpio > 3000 then ARTE.limpio = {}; ARTE.nLimpio = 0 end
        lim = s:find(ARTE.raro) and (s:gsub(ARTE.raro, " ")) or false
        ARTE.limpio[s] = lim; ARTE.nLimpio = ARTE.nLimpio + 1
    end
    if lim then s = lim end
    if TXT_CHECK then
        local w = textoAncho(s, t)
        if x < 0 or y < 0 or x + w > W or y + 5 * t > H then TXT_CHECK[#TXT_CHECK + 1] = s .. " @" .. floor(x) .. "," .. floor(y) end
    end
    lg.print(s, floor(x), floor(y), 0, t, t)
end
local function textoC(s, cx, y, t, col, a) texto(s, cx - floor(textoAncho(s, t) / 2), y, t, col, a) end
-- texto con borde oscuro (titulos)
local function textoB(s, x, y, t, col, borde)
    t = t or 1
    color(borde or "k")
    for oy = -1, 1 do for ox = -1, 1 do if ox ~= 0 or oy ~= 0 then lg.print(s, floor(x) + ox * max(1, floor(t / 2)), floor(y) + oy * max(1, floor(t / 2)), 0, t, t) end end end
    texto(s, x, y, t, col)
end
local NUMS = {}
local function num(n)
    n = floor(n)
    local s = NUMS[n]
    if not s then s = tostring(n); NUMS[n] = s end
    return s
end

-- partir un texto largo en renglones (solo al abrir un dialogo, no cada cuadro)
local function partir(s, maxc)
    local lineas, actual = {}, ""
    for palabra in s:gmatch("%S+") do
        if palabra == "/" then lineas[#lineas + 1] = actual; actual = ""
        elseif #actual == 0 then actual = palabra
        elseif #actual + 1 + #palabra <= maxc then actual = actual .. " " .. palabra
        else lineas[#lineas + 1] = actual; actual = palabra end
    end
    if #actual > 0 then lineas[#lineas + 1] = actual end
    return lineas
end

-- ------------------------------------------------------------------ lienzo (dibujar pixel art con codigo al cargar)
function Lz.nuevo(w, h) return {w = w, h = h, p = {}} end
function Lz.px(t, x, y, c)
    x, y = floor(x), floor(y)
    if x >= 0 and y >= 0 and x < t.w and y < t.h then t.p[y * t.w + x + 1] = c end
end
function Lz.get(t, x, y)
    if x < 0 or y < 0 or x >= t.w or y >= t.h then return nil end
    return t.p[y * t.w + x + 1]
end
function Lz.rect(t, x, y, w, h, c) for yy = y, y + h - 1 do for xx = x, x + w - 1 do Lz.px(t, xx, yy, c) end end end
function Lz.elipse(t, cx, cy, rx, ry, c)
    for yy = floor(cy - ry) - 1, ceil(cy + ry) + 1 do for xx = floor(cx - rx) - 1, ceil(cx + rx) + 1 do
        local dx, dy = (xx + 0.5 - cx) / rx, (yy + 0.5 - cy) / ry
        if dx * dx + dy * dy <= 1 then Lz.px(t, xx, yy, c) end
    end end
end
function Lz.circ(t, cx, cy, r, c) Lz.elipse(t, cx, cy, r, r, c) end
function Lz.linea(t, x0, y0, x1, y1, c)
    local n = max(abs(x1 - x0), abs(y1 - y0))
    if n == 0 then Lz.px(t, x0, y0, c) return end
    for i = 0, n do Lz.px(t, x0 + (x1 - x0) * i / n + 0.5, y0 + (y1 - y0) * i / n + 0.5, c) end
end
-- contorno de 1 pixel alrededor de lo pintado
function Lz.borde(t, c)
    local marca = {}
    for y = 0, t.h - 1 do for x = 0, t.w - 1 do
        if not Lz.get(t, x, y) and (Lz.get(t, x - 1, y) or Lz.get(t, x + 1, y) or Lz.get(t, x, y - 1) or Lz.get(t, x, y + 1)) then
            marca[#marca + 1] = y * t.w + x + 1
        end
    end end
    for _, i in ipairs(marca) do t.p[i] = c or "k" end
end
-- sombrear: lo pintado de color c abajo/derecha de una diagonal pasa a s
function Lz.sombra(t, desde, hacia, umbral)
    for y = 0, t.h - 1 do for x = 0, t.w - 1 do
        if t.p[y * t.w + x + 1] == desde and x + y >= umbral then t.p[y * t.w + x + 1] = hacia end
    end end
end
function Lz.filas(t, filas, ox, oy, swap)
    for y, f in ipairs(filas) do for x = 1, #f do
        local ch = f:sub(x, x)
        if ch ~= "." then
            if swap and swap[ch] then ch = swap[ch] end
            Lz.px(t, ox + x - 1, oy + y - 1, ch)
        end
    end end
end
local function rotar(filas)   -- 90 grados a la derecha
    local h, w = #filas, #filas[1]
    local out = {}
    for x = 1, w do
        local s = {}
        for y = h, 1, -1 do s[#s + 1] = filas[y]:sub(x, x) end
        out[x] = table.concat(s)
    end
    return out
end
local function espejo(filas) local o = {}; for i, f in ipairs(filas) do o[i] = f:reverse() end; return o end
local function hsh(x, y, s) local n = sin(x * 12.9898 + y * 78.233 + s * 37.719) * 43758.5453; return n - floor(n) end

-- ------------------------------------------------------------------ atlas (una sola textura para todo)
local ATLAS_TAM = 512
local pack = {x = 0, y = 0, h = 0}
ARTE.pos = {}
local function reservar(w, h)
    if pack.x + w + 1 > ATLAS_TAM then pack.x = 0; pack.y = pack.y + pack.h + 1; pack.h = 0 end
    if pack.y + h > ATLAS_TAM then error("ARTE: el atlas se lleno") end
    local x, y = pack.x, pack.y
    pack.x = pack.x + w + 1
    pack.h = max(pack.h, h)
    return x, y
end
function ARTE.poner(id, t)
    local x, y = reservar(t.w, t.h)
    for yy = 0, t.h - 1 do for xx = 0, t.w - 1 do
        local ch = t.p[yy * t.w + xx + 1]
        if ch then
            local c = PAL[ch]
            if not c then error("ARTE: color desconocido " .. tostring(ch) .. " en " .. id) end
            ARTE.id:setPixel(x + xx, y + yy, c[1], c[2], c[3], 1)
        end
    end end
    ARTE.pos[id] = {x, y, t.w, t.h}
end
function ARTE.spr(id, filas, swap)
    local w = #filas[1]
    for i, f in ipairs(filas) do if #f ~= w then error("ARTE: sprite " .. id .. " fila " .. i .. " mide " .. #f .. " (debe " .. w .. ")") end end
    local t = Lz.nuevo(w, #filas)
    Lz.filas(t, filas, 0, 0, swap)
    ARTE.poner(id, t)
end

-- dibujar un sprite del atlas (se juntan solos en un lote: misma textura)
local SZ = {}
local function spr(id, x, y, flip, s)
    s = s or 1
    local q = Q[id]
    if flip then lg.draw(ATLAS, q, floor(x) + SZ[id][1] * s, floor(y), 0, -s, s)
    else lg.draw(ATLAS, q, floor(x), floor(y), 0, s, s) end
end
local function sprC(id, cx, cy, flip, s)   -- centrado
    s = s or 1
    spr(id, cx - SZ[id][1] * s / 2, cy - SZ[id][2] * s / 2, flip, s)
end
local function rect(x, y, w, h) lg.draw(ATLAS, Q.px, x, y, 0, w, h) end
local function marco(x, y, w, h, fondo, borde, a)
    color("x", 0.45 * (a or 1)); rect(x + 2, y + 2, w, h)
    color(fondo or "F", a or 0.96); rect(x, y, w, h)
    color(borde or "u", a); rect(x, y, w, 1); rect(x, y + h - 1, w, 1); rect(x, y, 1, h); rect(x + w - 1, y, 1, h)
    color("x", 0.5 * (a or 1)); rect(x + 1, y + 1, w - 2, 1)
end

-- ------------------------------------------------------------------ SPRITES (pixel art en letras)
local S = {}
S.maxi_ab1 = {
    "....y.....",
    "....k.....",
    "..kkkkkk..",
    ".kwwwwwwk.",
    ".kbcbbcbk.",
    ".kwwwwwwk.",
    "..rrrrrrR.",
    ".kgGwwGgkR",
    "..kGkkGk..",
    "..kk..kk..",
}
S.maxi_ab2 = {
    "....y.....",
    "....k.....",
    "..kkkkkk..",
    ".kwwwwwwk.",
    ".kbcbbcbk.",
    ".kwwwwwwk.",
    "..rrrrrrR.",
    ".kgGwwGgk.",
    "..kGkkGk.R",
    ".kk....kk.",
}
S.maxi_ar1 = {
    ".....y....",
    ".....k....",
    "..kkkkkk..",
    ".kwwwwwwk.",
    ".kGwwwwGk.",
    ".kwGGGGwk.",
    "..rrrrrrk.",
    ".kgRrwwgk.",
    "..kRkkGk..",
    "..kk..kk..",
}
S.maxi_ar2 = {
    ".....y....",
    ".....k....",
    "..kkkkkk..",
    ".kwwwwwwk.",
    ".kGwwwwGk.",
    ".kwGGGGwk.",
    "..rrrrrrk.",
    ".kgrRwwgk.",
    "..kGkRGk..",
    ".kk....kk.",
}
S.maxi_la1 = {
    "...y......",
    "...k......",
    "..kkkkkk..",
    ".kwwwwwwk.",
    ".kwwwbcck.",
    ".kwwwwwwk.",
    "Rrrrrrrk..",
    ".RkgwwGk..",
    "..kGkkGk..",
    "..kk..kk..",
}
S.maxi_la2 = {
    "...y......",
    "...k......",
    "..kkkkkk..",
    ".kwwwwwwk.",
    ".kwwwbcck.",
    ".kwwwwwwk.",
    ".Rrrrrrk..",
    "R.kgwwGk..",
    "..kGkkGk..",
    ".kk...kk..",
}
S.balsa_bajo = {
    "kkkkkkkkkkkk",
    "knnNnnNnnNnk",
    "kNNkNNkNNkNk",
    ".kkkkkkkkkk.",
}
S.esp_ar = {
    "..kk..",
    ".kcwk.",
    ".kcwk.",
    ".kcwk.",
    ".kcwk.",
    ".kcwk.",
    "kkkkkk",
    "kyGGyk",
    ".kgGk.",
    "..kk..",
}
-- enemigos (10x10, 2 cuadros). Los colores cambian por region (tabla swap)
S.baba1 = {
    "..........",
    "..........",
    "...kkkk...",
    "..klllvk..",
    ".klwlwlvk.",
    ".klklklvk.",
    ".kllllvvk.",
    "kvllllvvvk",
    "kVvvvvvvVk",
    ".kkkkkkkk.",
}
S.baba2 = {
    "..........",
    "..........",
    "..........",
    "..kkkkkk..",
    ".kllllllk.",
    "klwlwlllvk",
    "klklklllvk",
    "kvllllllvk",
    "kVvvvvvvVk",
    ".kkkkkkkk.",
}
S.murc1 = {
    "k........k",
    "kPk....kPk",
    "kPPkkkkPPk",
    "kPPppppPPk",
    ".kPwkpwkP.",
    "..kppppk..",
    "...kmmk...",
    "....kk....",
    "..........",
    "..........",
}
S.murc2 = {
    "..........",
    "..........",
    "...kkkk...",
    "..kppppk..",
    ".kPwkpwkP.",
    "kPPppppPPk",
    "kPPkmmkPPk",
    "kPk.kk.kPk",
    "kk......kk",
    "k........k",
}
S.esq1 = {
    "..kkkkkk..",
    ".kwwwwwwk.",
    ".kwrkwrkk.",
    ".kwwwwwwk.",
    "..kgkgkk..",
    "...kggk...",
    ".kkwkkwkk.",
    "kgkwwwwkgk",
    "...kwwk...",
    "..kk..kk..",
}
S.esq2 = {
    "..kkkkkk..",
    ".kwwwwwwk.",
    ".kwrkwrkk.",
    ".kwwwwwwk.",
    "..kgkgkk..",
    "...kggk...",
    ".kkwkkwkk.",
    "kgkwwwwkgk",
    "...kwwk...",
    ".kk....kk.",
}
S.rana1 = {
    "..........",
    ".kk....kk.",
    "kwwk..kwwk",
    "kwkkkkkkwk",
    "kllllllllk",
    "klrrrrrrlk",
    "kllllllllk",
    "kvllyyllvk",
    ".kvvkkvvk.",
    "kkk....kkk",
}
S.rana2 = {
    ".kk....kk.",
    "kwwk..kwwk",
    "kwkkkkkkwk",
    "kllllllllk",
    "klrrrrrrlk",
    "kllllllllk",
    "kvllyyllvk",
    ".kvkkkkvk.",
    ".kv....vk.",
    "kk......kk",
}
S.espi1 = {
    "...kkkk...",
    "..kiiiik..",
    ".kiiiiiik.",
    ".kikiikik.",
    ".kiiiiiik.",
    ".kiibbiik.",
    ".kiiiiiik.",
    ".kiiiiiik.",
    ".kikiikik.",
    "..k.kk.k..",
}
S.espi2 = {
    "...kkkk...",
    "..kiiiik..",
    ".kiiiiiik.",
    ".kikiikik.",
    ".kiiiiiik.",
    ".kiibbiik.",
    ".kiiiiiik.",
    ".kiiiiiik.",
    ".kiikkiik.",
    ".k..kk..k.",
}
S.cab1 = {
    "...kkkk...",
    "..kGGGGk..",
    "..krkkrk..",
    ".kkGGGGkk.",
    "kyykgggGk.",
    "kyYykggGgk",
    "kyyykggGgk",
    ".kkkgggGk.",
    "..kgk.kgk.",
    "..kk..kk..",
}
S.cab2 = {
    "...kkkk...",
    "..kGGGGk..",
    "..krkkrk..",
    ".kkGGGGkk.",
    "kyykgggGk.",
    "kyYykggGgk",
    "kyyykggGgk",
    ".kkkgggGk.",
    "..kgk..kgk",
    ".kk....kk.",
}
S.abuelo = {
    "....yy....",
    "....kk....",
    "..kkkkkk..",
    ".kSSSSSSk.",
    ".kScSScSk.",
    ".kSSSSSSk.",
    ".kGGGGGGk.",
    "kkSkGGkSkk",
    "knSSSSSSnk",
    ".kk.kk.kk.",
}
-- objetos (iconos 8x8)
S.i_bumeran = {
    ".....kkk",
    "...kkyok",
    ".kkoook.",
    "kyook...",
    "kyook...",
    ".kkoook.",
    "...kkyok",
    ".....kkk",
}
S.i_escudo = {
    ".kkkkkk.",
    "kccccbbk",
    "kcwpcbbk",
    "kcppcbbk",
    "kccccbBk",
    ".kcbbBk.",
    "..kbBk..",
    "...kk...",
}
S.i_bombas = {
    ".....ky.",
    "....kk..",
    "..kkkk..",
    ".kBBBBk.",
    "kBwBBBBk",
    "kBBBBBBk",
    ".kBBBBk.",
    "..kkkk..",
}
S.i_arco = {
    "...kkk..",
    "..knnkw.",
    ".knk..w.",
    ".kn...w.",
    ".kn...w.",
    ".knk..w.",
    "..knnkw.",
    "...kkk..",
}
S.i_linterna = {
    "..kkkk..",
    "..k..k..",
    ".kkkkkk.",
    ".kyYyyk.",
    ".kyooyk.",
    ".kyYyyk.",
    ".kkkkkk.",
    "..kkkk..",
}
S.i_varita = {
    "......cw",
    ".....kck",
    "....kpk.",
    "...kpk..",
    "..kpk...",
    ".kpk....",
    "kpk.....",
    "kk......",
}
S.i_balsa = {
    "........",
    "kkkkkkkk",
    "knnNnnNk",
    "knnNnnNk",
    "kkkkkkkk",
    "knNnnNnk",
    "kkkkkkkk",
    "........",
}
S.i_escalera = {
    "kk....kk",
    "kn....nk",
    "knnnnnnk",
    "kn....nk",
    "knnnnnnk",
    "kn....nk",
    "knnnnnnk",
    "kk....kk",
}
S.i_espada = {
    "......kk",
    ".....kck",
    "....kck.",
    "...kck..",
    "k.kck...",
    "kyyk....",
    ".kyk....",
    "k.kk....",
}
S.i_pocion = {
    "..kkkk..",
    "...kk...",
    "..kwwk..",
    ".kmmmmk.",
    "kmwmmmmk",
    "kmmmmmmk",
    ".kmmmmk.",
    "..kkkk..",
}
S.i_llave = {
    "..kkk...",
    ".kyYyk..",
    ".kykyk..",
    ".kyyyk..",
    "..kyk...",
    "..kyyk..",
    "..kyk...",
    "..kkk...",
}
S.i_mapa = {
    "kkkkkkk.",
    "ksSsSsk.",
    "ksrssSk.",
    "kSssbsk.",
    "ksSsssk.",
    "kssrSsk.",
    "kkkkkkk.",
    "........",
}
S.i_brujula = {
    "..kkkk..",
    ".kwwwwk.",
    "kwwrwwwk",
    "kwwrwwwk",
    "kwwkwwwk",
    "kwwBwwwk",
    ".kwwwwk.",
    "..kkkk..",
}
S.i_flecha = {
    "......k.",
    ".....kGk",
    "....kGk.",
    "...knk..",
    "..knk...",
    "rknk....",
    ".rk.....",
    "r.r.....",
}
S.cor_lleno = {
    ".kk.kk.",
    "krrkrrk",
    "krwrrrk",
    ".krrrk.",
    "..krk..",
    "...k...",
}
S.cor_medio = {
    ".kk.kk.",
    "krrkKKk",
    "krwrKKk",
    ".krrKk.",
    "..krk..",
    "...k...",
}
S.cor_vacio = {
    ".kk.kk.",
    "kKKkKKk",
    "kKKKKKk",
    ".kKKKk.",
    "..kKk..",
    "...k...",
}
S.gema = {
    "..kk..",
    ".klvk.",
    "klwlvk",
    "kllvvk",
    "klvvVk",
    ".kvVk.",
    "..kk..",
}
S.estrella = {
    "....kk....",
    "...kyyk...",
    "...kyYk...",
    "kkkkyYkkkk",
    "kyyyywyyyk",
    ".kyyyyyok.",
    "..kyyyok..",
    ".kyykkyyk.",
    "kyok..kyok",
    "kkk....kkk",
}
S.contenedor = {
    ".kkk.kkk.",
    "krrrkrrrk",
    "krwrrrrrk",
    "krrrrrrRk",
    ".krrrrRk.",
    "..krrRk..",
    "...kRk...",
    "....k....",
}
S.pieza = {
    ".kkk.kkk.",
    "krrrkKKKk",
    "krwrkKKKk",
    "kkkkkKKKk",
    ".kKKKKKk.",
    "..kKKKk..",
    "...kKk...",
    "....k....",
}
S.cofre = {
    ".kkkkkkkk.",
    "knnnnnnnnk",
    "knNNNNNNnk",
    "kkkkyykkkk",
    "knnnyynnnk",
    "knnnkknnnk",
    "knnnnnnnnk",
    "kNNNNNNNNk",
    ".kkkkkkkk.",
}
S.cofreA = {
    ".kkkkkkkk.",
    "kNNNNNNNNk",
    "kxxxxxxxxk",
    "kkkkkkkkkk",
    "knnnnnnnnk",
    "knnnnnnnnk",
    "knnnnnnnnk",
    "kNNNNNNNNk",
    ".kkkkkkkk.",
}
S.fuego1 = {
    "...k....",
    "..kyk...",
    "..kyok..",
    ".kyYok..",
    ".kyYYok.",
    "kroYYork",
    "krooooRk",
    ".kkkkkk.",
}
S.magia = {
    ".kkkk.",
    "kpccpk",
    "kcwwck",
    "kcwwck",
    "kpccpk",
    ".kkkk.",
}
S.flecha_de = {
    "kk......k.",
    "rnnnnnnnGk",
    "kk......k.",
}
S.bala = {
    ".kk.",
    "kryk",
    "kyrk",
    ".kk.",
}
S.sombra = {
    ".kkkkkk.",
    "kkkkkkkk",
    ".kkkkkk.",
}
S.chispa = {
    ".w.",
    "wYw",
    ".w.",
}
S.px = {"W"}
-- (2.0) iconos de las MEJORAS de la tienda y la SUPER CHISPA
S.v2_botas = {"........", ".kkk....", ".kbbk...", ".kbbk.kk", ".kbbbkck", "kbbbbbbk", "kwwwwwwk", ".kkkkkk."}
S.v2_iman = {"kkk..kkk", "kwk..kwk", "krk..krk", "krk..krk", "krrkkrrk", "krrrrrrk", ".krrrrk.", "..kkkk.."}
S.v2_rayo = {"....kkk.", "...kyYk.", "..kyYk..", ".kyyyyk.", "..kkyk..", "..kyk...", ".kyk....", ".kk....."}
S.v2_trebol = {".kk..kk.", "kllkkllk", "kllllllk", ".kllllk.", "kllllllk", "kllkkllk", ".kk.kk..", "....k..."}
S.v2_super = {"...y...", "..yYy..", "yyYWYyy", ".yYWYy.", "..yYy..", ".yy.yy.", "y.....y"}

-- variantes de color por region para los enemigos
local VARIANTE = {
    B = {},
    D = {l = "s", v = "S", V = "n", p = "o", P = "n", w = "w", i = "Y", b = "o", G = "s", g = "S", y = "r", Y = "o", r = "R"},
    L = {l = "c", v = "b", V = "B", p = "b", P = "B", i = "c", b = "B", y = "c", Y = "i"},
    G = {l = "u", v = "U", V = "P", p = "u", P = "U", i = "i", b = "p", G = "u", g = "U"},
    M = {l = "G", v = "g", V = "K", p = "n", P = "N", G = "j", g = "J", y = "o", Y = "y"},
    N = {l = "i", v = "H", V = "B", p = "i", P = "H", i = "w", b = "c", G = "i", g = "H", y = "c", Y = "w"},
    V = {l = "o", v = "r", V = "R", p = "r", P = "R", i = "y", b = "r", G = "a", g = "A", w = "Y", y = "r", Y = "o"},
    C = {l = "p", v = "P", V = "x", p = "m", P = "P", i = "p", b = "P", G = "f", g = "F", w = "m", y = "p", Y = "m"},
}
local ENE_SPR = {"baba", "murc", "esq", "rana", "espi", "cab"}

-- ------------------------------------------------------------------ REGIONES del valle (para el arte de cada una)
local REG = {
    B = {nombre = "BOSQUE",     suelo = {"v", "V", "l"}, muro = {"arbol", "v", "V", "l", "N"}, obst = {"arbusto", "l", "v", "y"}, deco = "flor",   mapa = "v"},
    D = {nombre = "DESIERTO",   suelo = {"s", "S", "Y"}, muro = {"roca", "S", "n", "s"},       obst = {"cactus", "v", "V", "l"},  deco = "hueso",  mapa = "s"},
    L = {nombre = "LAGO",       suelo = {"e", "E", "l"}, muro = {"roca", "G", "g", "w"},       obst = {"agua"},                     deco = "junco",  mapa = "b"},
    G = {nombre = "CEMENTERIO", suelo = {"u", "U", "G"}, muro = {"arbolMuerto", "N", "x", "n"}, obst = {"lapida", "G", "g", "w"}, deco = "hongo",  mapa = "u"},
    M = {nombre = "MONTANA",    suelo = {"j", "J", "s"}, muro = {"roca", "n", "N", "S"},       obst = {"roca", "g", "K", "G"},    deco = "piedra", mapa = "n"},
    N = {nombre = "NIEVE",      suelo = {"h", "H", "W"}, muro = {"pino", "V", "E", "h"},       obst = {"roca", "H", "b", "w"},    deco = "brillo", mapa = "h"},
    V = {nombre = "VOLCAN",     suelo = {"a", "A", "o"}, muro = {"rocaLava", "A", "x", "o"},   obst = {"lava"},                     deco = "brasa",  mapa = "r"},
    C = {nombre = "CASTILLO",   suelo = {"f", "F", "u"}, muro = {"muro", "f", "F", "u"},       obst = {"arbolMuerto", "P", "x", "p"}, deco = "hongo", mapa = "p"},
}

-- ------------------------------------------------------------------ TILES 10x10 (dibujados con codigo)
function TIL.suelo(b, s, l, sem)
    local t = Lz.nuevo(10, 10)
    Lz.rect(t, 0, 0, 10, 10, b)
    for y = 0, 9 do for x = 0, 9 do
        local h = hsh(x, y, sem)
        if h < 0.08 then Lz.px(t, x, y, s) elseif h > 0.955 then Lz.px(t, x, y, l) end
    end end
    return t
end
function TIL.deco(tipo, pal)
    local t = Lz.nuevo(10, 10)
    if tipo == "flor" then
        Lz.px(t, 2, 3, "m"); Lz.px(t, 1, 3, "w"); Lz.px(t, 3, 3, "w"); Lz.px(t, 2, 2, "w"); Lz.px(t, 2, 4, "w"); Lz.px(t, 2, 5, "V")
        Lz.px(t, 7, 6, "y"); Lz.px(t, 6, 6, "w"); Lz.px(t, 8, 6, "w"); Lz.px(t, 7, 5, "w"); Lz.px(t, 7, 7, "w"); Lz.px(t, 7, 8, "V")
    elseif tipo == "hueso" then
        Lz.rect(t, 3, 5, 4, 1, "w"); Lz.px(t, 2, 4, "w"); Lz.px(t, 2, 6, "w"); Lz.px(t, 7, 4, "w"); Lz.px(t, 7, 6, "w")
        Lz.px(t, 6, 2, "S"); Lz.px(t, 7, 2, "S")
    elseif tipo == "junco" then
        Lz.rect(t, 3, 3, 1, 5, "V"); Lz.rect(t, 5, 2, 1, 6, "v"); Lz.rect(t, 7, 4, 1, 4, "V"); Lz.rect(t, 5, 1, 1, 2, "N")
    elseif tipo == "hongo" then
        Lz.rect(t, 3, 4, 4, 2, "m"); Lz.rect(t, 4, 3, 2, 1, "m"); Lz.px(t, 4, 4, "w"); Lz.rect(t, 4, 6, 2, 2, "w")
        Lz.borde(t, "k")
    elseif tipo == "piedra" then
        Lz.rect(t, 2, 6, 3, 2, "G"); Lz.px(t, 2, 6, "w"); Lz.rect(t, 6, 3, 2, 2, "g")
    elseif tipo == "brillo" then
        Lz.px(t, 3, 3, "W"); Lz.px(t, 2, 3, "c"); Lz.px(t, 4, 3, "c"); Lz.px(t, 3, 2, "c"); Lz.px(t, 3, 4, "c"); Lz.px(t, 7, 7, "W")
    elseif tipo == "brasa" then
        Lz.px(t, 3, 4, "o"); Lz.px(t, 4, 4, "y"); Lz.px(t, 7, 7, "r"); Lz.px(t, 6, 2, "o")
    end
    return t
end
function TIL.arbol(h, s, l, tr)
    local t = Lz.nuevo(10, 10)
    Lz.rect(t, 4, 7, 2, 3, tr)
    Lz.circ(t, 5, 4.4, 4.1, h)
    Lz.sombra(t, h, s, 10)
    Lz.px(t, 3, 2, l); Lz.px(t, 4, 2, l); Lz.px(t, 2, 3, l); Lz.px(t, 3, 3, l)
    Lz.px(t, 6, 3, s); Lz.px(t, 4, 5, s)
    Lz.borde(t, "k")
    return t
end
function TIL.arbusto(h, s, l)
    local t = Lz.nuevo(10, 10)
    Lz.circ(t, 5, 5.6, 3.9, h)
    Lz.sombra(t, h, s, 11)
    Lz.px(t, 3, 4, "Y"); Lz.px(t, 4, 3, "Y"); Lz.px(t, 6, 6, l); Lz.px(t, 4, 7, l)
    Lz.borde(t, "k")
    return t
end
function TIL.roca(b, s, l)
    local t = Lz.nuevo(10, 10)
    Lz.elipse(t, 5, 5.4, 4.2, 3.9, b)
    Lz.sombra(t, b, s, 11)
    Lz.px(t, 3, 3, l); Lz.px(t, 4, 3, l); Lz.px(t, 3, 4, l)
    Lz.linea(t, 6, 3, 5, 5, s)
    Lz.borde(t, "k")
    return t
end
function TIL.rocaLava(b, s, l)
    local t = TIL.roca(b, s, "a")
    Lz.px(t, 5, 6, l); Lz.px(t, 6, 6, "y"); Lz.px(t, 3, 5, l); Lz.px(t, 7, 4, l)
    return t
end
function TIL.cactus(b, s, l)
    local t = Lz.nuevo(10, 10)
    Lz.rect(t, 4, 1, 3, 9, b); Lz.rect(t, 1, 3, 2, 3, b); Lz.rect(t, 1, 5, 3, 2, b); Lz.rect(t, 7, 2, 2, 3, b); Lz.rect(t, 6, 4, 3, 2, b)
    Lz.rect(t, 6, 2, 1, 8, s); Lz.rect(t, 4, 2, 1, 7, l)
    Lz.px(t, 5, 3, "Y"); Lz.px(t, 5, 6, "Y"); Lz.px(t, 1, 4, "Y")
    Lz.borde(t, "k")
    return t
end
function TIL.lapida(b, s, l)
    local t = Lz.nuevo(10, 10)
    Lz.rect(t, 2, 2, 6, 7, b); Lz.px(t, 2, 2, nil); Lz.px(t, 7, 2, nil)
    t.p[2 * 10 + 2 + 1] = nil; t.p[2 * 10 + 7 + 1] = nil
    Lz.rect(t, 7, 3, 1, 6, s); Lz.rect(t, 3, 2, 3, 1, l)
    Lz.rect(t, 4, 4, 2, 1, s); Lz.rect(t, 4, 6, 2, 1, s)
    Lz.rect(t, 1, 9, 8, 1, "U")
    Lz.borde(t, "k")
    return t
end
function TIL.arbolMuerto(b, s, l)
    local t = Lz.nuevo(10, 10)
    Lz.rect(t, 4, 3, 2, 7, b)
    Lz.linea(t, 4, 5, 1, 2, b); Lz.linea(t, 5, 4, 8, 1, b); Lz.linea(t, 2, 3, 2, 1, b); Lz.linea(t, 7, 2, 8, 3, b)
    Lz.px(t, 4, 6, l); Lz.px(t, 4, 8, l)
    Lz.borde(t, "k")
    return t
end
function TIL.pino(b, s, l)
    local t = Lz.nuevo(10, 10)
    for y = 1, 8 do
        local half = min(4, floor((y + 1) / 2))
        Lz.rect(t, 5 - half, y, half * 2, 1, b)
        if y % 2 == 1 then Lz.px(t, 5 - half, y, l); Lz.px(t, 6 - half, y, l) end
    end
    Lz.sombra(t, b, s, 11)
    Lz.rect(t, 4, 9, 2, 1, "N")
    Lz.borde(t, "k")
    return t
end
function TIL.muro(b, s, l)
    local t = Lz.nuevo(10, 10)
    Lz.rect(t, 0, 0, 10, 10, b)
    Lz.rect(t, 0, 4, 10, 1, s); Lz.rect(t, 0, 9, 10, 1, s)
    Lz.rect(t, 4, 0, 1, 4, s); Lz.rect(t, 9, 5, 1, 4, s); Lz.rect(t, 0, 5, 1, 4, s)
    Lz.rect(t, 0, 0, 4, 1, l); Lz.rect(t, 5, 0, 4, 1, l); Lz.rect(t, 1, 5, 8, 1, l)
    return t
end
function TIL.agua()
    local t = Lz.nuevo(10, 10)
    Lz.rect(t, 0, 0, 10, 10, "b")
    Lz.rect(t, 0, 8, 10, 2, "B")
    Lz.rect(t, 1, 2, 3, 1, "c"); Lz.rect(t, 6, 5, 3, 1, "c"); Lz.px(t, 0, 5, "c"); Lz.rect(t, 4, 8, 2, 1, "b")
    return t
end
function TIL.lava()
    local t = Lz.nuevo(10, 10)
    Lz.rect(t, 0, 0, 10, 10, "o")
    Lz.rect(t, 1, 1, 3, 1, "y"); Lz.rect(t, 5, 6, 3, 1, "y"); Lz.rect(t, 6, 2, 2, 2, "r"); Lz.rect(t, 1, 6, 2, 2, "r")
    Lz.px(t, 2, 2, "Y"); Lz.px(t, 6, 7, "Y")
    return t
end
function TIL.grieta()
    local t = Lz.nuevo(10, 10)
    Lz.rect(t, 0, 0, 10, 10, "x")
    Lz.rect(t, 0, 0, 10, 2, "K"); Lz.rect(t, 0, 2, 10, 1, "A")
    Lz.px(t, 3, 6, "A"); Lz.px(t, 7, 8, "A")
    return t
end
function TIL.rajada()
    local t = TIL.roca("G", "g", "w")
    Lz.linea(t, 2, 4, 5, 6, "k"); Lz.linea(t, 5, 6, 8, 5, "k"); Lz.linea(t, 5, 6, 5, 8, "k"); Lz.linea(t, 5, 3, 6, 5, "k")
    return t
end
function TIL.seco()
    local t = TIL.arbusto("S", "n", "o")
    Lz.linea(t, 3, 7, 5, 4, "N"); Lz.linea(t, 7, 7, 5, 4, "N"); Lz.px(t, 5, 3, "y")
    return t
end
function TIL.hielo()
    local t = Lz.nuevo(10, 10)
    Lz.rect(t, 1, 1, 8, 8, "i")
    Lz.rect(t, 5, 5, 4, 4, "c"); Lz.rect(t, 6, 1, 3, 4, "H")
    Lz.linea(t, 2, 5, 5, 2, "W"); Lz.px(t, 2, 2, "W")
    Lz.borde(t, "B")
    return t
end
function TIL.zarza()
    local t = Lz.nuevo(10, 10)
    Lz.linea(t, 0, 7, 9, 2, "P"); Lz.linea(t, 0, 2, 9, 8, "P"); Lz.linea(t, 1, 5, 8, 5, "p"); Lz.linea(t, 4, 0, 5, 9, "P")
    Lz.px(t, 2, 6, "m"); Lz.px(t, 7, 3, "m"); Lz.px(t, 3, 2, "m"); Lz.px(t, 6, 7, "m"); Lz.px(t, 5, 4, "W")
    Lz.borde(t, "k")
    return t
end
function TIL.reja()
    local t = Lz.nuevo(10, 10)
    for _, x in ipairs({1, 4, 7}) do Lz.rect(t, x, 0, 2, 10, "g"); Lz.rect(t, x, 0, 1, 10, "G") end
    Lz.rect(t, 0, 2, 10, 1, "K"); Lz.rect(t, 0, 7, 10, 1, "K")
    return t
end
function TIL.ojo(abierto)
    local t = Lz.nuevo(10, 10)
    Lz.rect(t, 0, 0, 10, 10, "g"); Lz.rect(t, 0, 0, 10, 1, "G"); Lz.rect(t, 0, 9, 10, 1, "K")
    Lz.elipse(t, 5, 5, 4, 2.6, "w")
    Lz.circ(t, 5, 5, 1.8, abierto and "l" or "r"); Lz.px(t, 5, 5, "k"); Lz.px(t, 4, 4, "W")
    Lz.rect(t, 1, 2, 8, 1, "k")
    return t
end
function TIL.cristal(encendido)
    local t = Lz.nuevo(10, 10)
    Lz.rect(t, 0, 0, 10, 10, "g"); Lz.rect(t, 0, 0, 10, 1, "G"); Lz.rect(t, 0, 9, 10, 1, "K")
    local c1, c2 = encendido and "y" or "c", encendido and "o" or "b"
    for y = 1, 8 do local hw = (y <= 4) and y or (9 - y); Lz.rect(t, 5 - hw, y, hw * 2, 1, c1) end
    Lz.sombra(t, c1, c2, 10)
    Lz.px(t, 4, 3, "W")
    return t
end
function TIL.cueva()
    local t = Lz.nuevo(10, 10)
    Lz.rect(t, 0, 0, 10, 10, "g"); Lz.rect(t, 0, 0, 10, 1, "G")
    Lz.rect(t, 2, 3, 6, 7, "x"); Lz.rect(t, 3, 2, 4, 1, "x")
    Lz.rect(t, 1, 3, 1, 7, "K"); Lz.rect(t, 8, 3, 1, 7, "K")
    return t
end
function TIL.puertaCastillo()
    local t = Lz.nuevo(10, 10)
    Lz.rect(t, 0, 0, 10, 10, "P")
    Lz.rect(t, 0, 0, 10, 1, "p"); Lz.rect(t, 4, 0, 2, 10, "x")
    Lz.rect(t, 0, 3, 10, 1, "F"); Lz.rect(t, 0, 7, 10, 1, "F")
    Lz.px(t, 3, 5, "y"); Lz.px(t, 6, 5, "y")
    return t
end
-- mazmorras
function TIL.dsuelo(b, s, l)
    local t = Lz.nuevo(10, 10)
    Lz.rect(t, 0, 0, 10, 10, b)
    Lz.rect(t, 0, 0, 10, 1, l); Lz.rect(t, 0, 0, 1, 10, l)
    Lz.rect(t, 0, 9, 10, 1, s); Lz.rect(t, 9, 0, 1, 10, s)
    Lz.px(t, 4, 4, s); Lz.px(t, 5, 5, s)
    return t
end
function TIL.dmuro(b, s, l)
    local t = Lz.nuevo(10, 10)
    Lz.rect(t, 0, 0, 10, 10, b)
    Lz.rect(t, 0, 4, 10, 1, s); Lz.rect(t, 0, 9, 10, 1, s)
    Lz.rect(t, 6, 0, 1, 4, s); Lz.rect(t, 2, 5, 1, 4, s)
    Lz.rect(t, 0, 0, 6, 1, l); Lz.rect(t, 7, 0, 3, 1, l); Lz.rect(t, 3, 5, 7, 1, l); Lz.rect(t, 0, 5, 2, 1, l)
    return t
end
function TIL.dbloque(b, s, l)
    local t = Lz.nuevo(10, 10)
    Lz.rect(t, 0, 0, 10, 10, b)
    Lz.rect(t, 0, 0, 10, 2, l); Lz.rect(t, 0, 0, 2, 10, l)
    Lz.rect(t, 0, 8, 10, 2, s); Lz.rect(t, 8, 0, 2, 10, s)
    Lz.rect(t, 3, 3, 4, 4, s); Lz.rect(t, 4, 4, 2, 2, b)
    Lz.rect(t, 0, 0, 10, 1, "k"); Lz.rect(t, 0, 9, 10, 1, "k"); Lz.rect(t, 0, 0, 1, 10, "k"); Lz.rect(t, 9, 0, 1, 10, "k")
    return t
end
function TIL.destatua(b, s, l)
    local t = Lz.nuevo(10, 10)
    Lz.rect(t, 1, 7, 8, 3, s)
    Lz.elipse(t, 5, 4.5, 3.6, 3.4, b)
    Lz.sombra(t, b, s, 10)
    Lz.rect(t, 3, 4, 1, 1, "k"); Lz.rect(t, 6, 4, 1, 1, "k"); Lz.px(t, 3, 2, l)
    Lz.rect(t, 4, 0, 2, 1, l)
    Lz.borde(t, "k")
    return t
end
function TIL.dpuerta(b, s)
    local t = Lz.nuevo(10, 10)
    Lz.rect(t, 0, 0, 10, 10, s)
    Lz.rect(t, 1, 0, 8, 10, b)
    return t
end
function TIL.dllave()
    local t = Lz.nuevo(10, 10)
    Lz.rect(t, 0, 0, 10, 10, "n"); Lz.rect(t, 0, 0, 10, 1, "s")
    Lz.rect(t, 3, 0, 1, 10, "N"); Lz.rect(t, 6, 0, 1, 10, "N")
    Lz.rect(t, 3, 3, 4, 4, "y"); Lz.rect(t, 4, 4, 2, 1, "k"); Lz.px(t, 4, 5, "k")
    return t
end
function TIL.dreja(b)
    local t = Lz.nuevo(10, 10)
    Lz.rect(t, 0, 0, 10, 10, "x")
    for _, x in ipairs({1, 4, 7}) do Lz.rect(t, x, 0, 2, 10, "g"); Lz.rect(t, x, 0, 1, 10, "G") end
    Lz.rect(t, 0, 4, 10, 1, "K")
    return t
end

-- paletas de mazmorras: suelo {base, sombra, luz}, muro {base, sombra, luz}
local DPAL = {
    {suelo = {"E", "V", "e"}, muro = {"v", "V", "l"}},
    {suelo = {"S", "n", "s"}, muro = {"s", "S", "Y"}},
    {suelo = {"B", "x", "b"}, muro = {"b", "B", "c"}},
    {suelo = {"U", "P", "u"}, muro = {"u", "U", "G"}},
    {suelo = {"J", "N", "j"}, muro = {"n", "N", "S"}},
    {suelo = {"H", "b", "h"}, muro = {"i", "H", "w"}},
    {suelo = {"A", "x", "a"}, muro = {"R", "A", "o"}},
    {suelo = {"F", "U", "f"}, muro = {"y", "o", "Y"}},
    {suelo = {"x", "A", "F"}, muro = {"P", "x", "p"}},
    {suelo = {"A", "x", "a"}, muro = {"a", "A", "g"}},   -- 10: cuevas
    {suelo = {"U", "B", "u"}, muro = {"c", "b", "B"}},   -- 11: TORRE DEL ECO (mazmorra 10, despues del final)
}

-- fachada de cada mazmorra (40x30) con su puerta oscura abajo al centro
function ARTE.fachada(n)
    local t = Lz.nuevo(40, 30)
    local m = DPAL[n].muro
    local b, s, l = m[1], m[2], m[3]
    if n == 1 then        -- arbol hueco gigante
        Lz.rect(t, 8, 10, 24, 20, "n"); Lz.rect(t, 26, 10, 6, 20, "N")
        Lz.circ(t, 20, 8, 12, "v"); Lz.circ(t, 9, 11, 6, "v"); Lz.circ(t, 31, 11, 6, "v")
        Lz.sombra(t, "v", "V", 38); Lz.circ(t, 15, 4, 3, "l")
    elseif n == 2 then    -- templo escalonado
        for k = 0, 4 do Lz.rect(t, 2 + k * 4, 28 - k * 6, 36 - k * 8, 6, (k % 2 == 0) and b or l) end
        Lz.rect(t, 2, 28, 36, 2, s)
    elseif n == 3 then    -- cupula del lago
        Lz.rect(t, 4, 14, 32, 16, b); Lz.elipse(t, 20, 14, 16, 13, l); Lz.elipse(t, 20, 15, 13, 10, b)
        Lz.rect(t, 4, 26, 32, 4, s)
        for k = 0, 3 do Lz.rect(t, 6 + k * 8, 18, 3, 8, s) end
    elseif n == 4 then    -- cripta con techo en punta
        Lz.rect(t, 5, 12, 30, 18, b)
        for y = 0, 11 do Lz.rect(t, 20 - y * 1.5 - 1, y, y * 3 + 2, 1, s) end
        Lz.rect(t, 5, 12, 30, 2, l); Lz.rect(t, 8, 16, 3, 12, s); Lz.rect(t, 29, 16, 3, 12, s)
    elseif n == 5 then    -- torre de piedra
        Lz.rect(t, 9, 4, 22, 26, b)
        for k = 0, 5 do Lz.rect(t, 9 + k * 4, 0, 2, 4, b) end
        for y = 6, 28, 5 do Lz.rect(t, 9, y, 22, 1, s) end
        Lz.rect(t, 9, 4, 2, 26, l); Lz.rect(t, 18, 8, 4, 5, "x")
    elseif n == 6 then    -- cueva de hielo con carambanos
        Lz.elipse(t, 20, 22, 19, 16, b); Lz.sombra(t, b, s, 48)
        for k = 0, 7 do Lz.rect(t, 6 + k * 4, 12, 2, 3 + (k % 3), "w") end
        Lz.circ(t, 12, 12, 2, "w")
    elseif n == 7 then    -- cono del volcan
        for y = 4, 29 do local hw = 4 + (y - 4) * 0.7; Lz.rect(t, 20 - hw, y, hw * 2, 1, b) end
        Lz.sombra(t, b, s, 40); Lz.rect(t, 16, 4, 8, 2, "o"); Lz.rect(t, 18, 2, 4, 2, "y")
        Lz.linea(t, 17, 6, 12, 20, "o"); Lz.linea(t, 23, 6, 27, 18, "o")
    elseif n == 8 then    -- ruinas estelares con columnas
        Lz.rect(t, 2, 6, 36, 4, b); Lz.rect(t, 2, 26, 36, 4, s)
        for k = 0, 3 do Lz.rect(t, 4 + k * 10, 10, 4, 16, l); Lz.rect(t, 7 + k * 10, 10, 1, 16, s) end
        Lz.filas(t, S.estrella, 15, 0)
    elseif n == 11 then   -- TORRE DEL ECO: torre de cristal azul
        Lz.rect(t, 12, 2, 16, 28, b); Lz.rect(t, 8, 14, 24, 16, s)
        for k = 0, 3 do Lz.rect(t, 12 + k * 4, 0, 2, 2, b) end
        Lz.rect(t, 12, 2, 2, 28, l); Lz.rect(t, 8, 14, 2, 16, l)
        Lz.rect(t, 18, 5, 4, 5, "p"); Lz.rect(t, 19, 6, 2, 3, "m")
        for y = 16, 28, 4 do Lz.rect(t, 8, y, 24, 1, "B") end
    else                  -- castillo sombra
        Lz.rect(t, 6, 8, 28, 22, b); Lz.rect(t, 0, 2, 9, 28, s); Lz.rect(t, 31, 2, 9, 28, s)
        for k = 0, 2 do Lz.rect(t, k * 3, 0, 2, 2, s); Lz.rect(t, 31 + k * 3, 0, 2, 2, s) end
        for k = 0, 6 do Lz.rect(t, 6 + k * 4, 6, 2, 2, b) end
        Lz.rect(t, 3, 10, 2, 4, "m"); Lz.rect(t, 35, 10, 2, 4, "m"); Lz.rect(t, 18, 10, 4, 3, "m")
    end
    -- puerta oscura (2 tiles de ancho, abajo al centro)
    Lz.rect(t, 12, 18, 16, 12, "k"); Lz.rect(t, 13, 19, 14, 11, "x")
    Lz.rect(t, 14, 17, 12, 1, "k")
    Lz.borde(t, "k")
    -- numero de la mazmorra con puntitos (o estrella)
    if n <= 8 then for k = 1, n do Lz.px(t, 20 - n + (k - 1) * 2 + 1, 16, "y") end end
    return t
end

-- jefes (dibujados con figuras)
local JARTE = {}
function JARTE.baba(squish)
    local t = Lz.nuevo(26, 20)
    local ry = squish and 7 or 8.5
    local rx = squish and 12 or 11
    Lz.elipse(t, 13, 19 - ry, rx, ry, "l")
    Lz.sombra(t, "l", "v", 26)
    Lz.elipse(t, 9, 19 - ry * 1.3, 2.2, 2.8, "w"); Lz.elipse(t, 17, 19 - ry * 1.3, 2.2, 2.8, "w")
    Lz.px(t, 10, 19 - ry * 1.2, "k"); Lz.px(t, 18, 19 - ry * 1.2, "k")
    Lz.rect(t, 11, 19 - ry * 0.6, 5, 1, "V")
    Lz.rect(t, 11, 19 - ry * 2 - 2, 2, 3, "N"); Lz.elipse(t, 15, 19 - ry * 2 - 2, 2.5, 1.5, "v")
    Lz.px(t, 6, 19 - ry * 1.6, "Y"); Lz.px(t, 7, 19 - ry * 1.7, "Y")
    Lz.borde(t, "k")
    return t
end
function JARTE.gusanoCabeza()
    local t = Lz.nuevo(16, 16)
    Lz.circ(t, 8, 8, 6.5, "S"); Lz.sombra(t, "S", "n", 18)
    Lz.rect(t, 3, 6, 10, 1, "n")
    Lz.circ(t, 5, 5, 1.6, "r"); Lz.circ(t, 11, 5, 1.6, "r"); Lz.px(t, 5, 5, "Y"); Lz.px(t, 11, 5, "Y")
    Lz.rect(t, 5, 10, 6, 3, "x"); Lz.px(t, 6, 10, "w"); Lz.px(t, 9, 10, "w")
    Lz.borde(t, "k")
    return t
end
function JARTE.gusanoSeg()
    local t = Lz.nuevo(12, 12)
    Lz.circ(t, 6, 6, 5, "s"); Lz.sombra(t, "s", "S", 13)
    Lz.rect(t, 2, 5, 8, 1, "n"); Lz.px(t, 4, 3, "Y")
    Lz.borde(t, "k")
    return t
end
function JARTE.calamar(ojos)
    local t = Lz.nuevo(30, 26)
    for k = 0, 4 do
        local x = 6 + k * 4.5
        Lz.linea(t, x, 14, x + ((k % 2 == 0) and -2 or 2), 24, "m")
        Lz.linea(t, x + 1, 14, x + 1 + ((k % 2 == 0) and -2 or 2), 24, "m")
    end
    Lz.elipse(t, 15, 10, 11, 9.5, "p")
    Lz.sombra(t, "p", "P", 30)
    Lz.circ(t, 9, 6, 1.5, "m"); Lz.circ(t, 20, 4, 1.2, "m")
    if ojos then
        Lz.elipse(t, 10, 12, 3, 3.2, "w"); Lz.elipse(t, 20, 12, 3, 3.2, "w")
        Lz.rect(t, 10, 12, 2, 2, "k"); Lz.rect(t, 19, 12, 2, 2, "k")
    else
        Lz.rect(t, 7, 12, 6, 1, "k"); Lz.rect(t, 17, 12, 6, 1, "k")
    end
    Lz.borde(t, "k")
    return t
end
function JARTE.fantasma()
    local t = Lz.nuevo(22, 26)
    Lz.circ(t, 11, 11, 9, "i"); Lz.rect(t, 2, 11, 18, 10, "i")
    for k = 0, 3 do Lz.circ(t, 4 + k * 4.6, 21, 2.3, "i") end
    Lz.sombra(t, "i", "H", 26)
    Lz.elipse(t, 7, 11, 2, 3, "k"); Lz.elipse(t, 15, 11, 2, 3, "k"); Lz.px(t, 7, 11, "p"); Lz.px(t, 15, 11, "p")
    Lz.rect(t, 9, 16, 4, 2, "P")
    for k = 0, 4 do Lz.rect(t, 5 + k * 3, 1, 2, 3, "y") end
    Lz.rect(t, 5, 3, 13, 2, "y"); Lz.px(t, 11, 3, "r")
    Lz.borde(t, "k")
    return t
end
function JARTE.golem(brilla)
    local t = Lz.nuevo(30, 30)
    Lz.rect(t, 6, 6, 18, 18, "g"); Lz.rect(t, 9, 1, 12, 7, "g")
    Lz.rect(t, 1, 8, 6, 14, "g"); Lz.rect(t, 23, 8, 6, 14, "g")
    Lz.rect(t, 7, 24, 6, 5, "g"); Lz.rect(t, 17, 24, 6, 5, "g")
    Lz.sombra(t, "g", "K", 34)
    Lz.rect(t, 6, 6, 18, 1, "G"); Lz.rect(t, 9, 1, 12, 1, "G")
    Lz.rect(t, 11, 3, 2, 2, "y"); Lz.rect(t, 17, 3, 2, 2, "y")
    Lz.circ(t, 15, 14, 4, brilla and "c" or "B"); Lz.circ(t, 15, 14, 2, brilla and "W" or "b")
    Lz.linea(t, 8, 10, 10, 20, "K"); Lz.linea(t, 22, 9, 20, 21, "K")
    Lz.borde(t, "k")
    return t
end
function JARTE.yeti(abre)
    local t = Lz.nuevo(26, 28)
    Lz.elipse(t, 13, 15, 10, 11, "h")
    Lz.elipse(t, 3, 16, 3, 7, "h"); Lz.elipse(t, 23, 16, 3, 7, "h")
    Lz.rect(t, 7, 25, 4, 3, "H"); Lz.rect(t, 15, 25, 4, 3, "H")
    Lz.sombra(t, "h", "H", 30)
    Lz.rect(t, 6, 8, 14, 5, "B"); Lz.rect(t, 8, 9, 3, 2, abre and "r" or "c"); Lz.rect(t, 15, 9, 3, 2, abre and "r" or "c")
    Lz.rect(t, 10, 15, 6, abre and 4 or 2, "k")
    Lz.rect(t, 12, 2, 2, 3, "g"); Lz.px(t, 12, 1, "r")
    Lz.borde(t, "k")
    return t
end
function JARTE.salamandra(paso)
    local t = Lz.nuevo(32, 18)
    Lz.linea(t, 1, 12, 8, 9, "r"); Lz.linea(t, 1, 11, 8, 8, "r"); Lz.linea(t, 0, 13, 3, 12, "o")
    Lz.elipse(t, 15, 9, 9, 5, "r")
    Lz.elipse(t, 26, 7, 5, 4, "r")
    Lz.sombra(t, "r", "R", 26)
    Lz.rect(t, 9, 11, 12, 2, "o")
    local d = paso and 2 or 0
    Lz.rect(t, 9 + d, 13, 2, 4, "R"); Lz.rect(t, 19 - d, 13, 2, 4, "R")
    Lz.px(t, 13, 6, "y"); Lz.px(t, 16, 5, "y"); Lz.px(t, 19, 7, "y")
    Lz.circ(t, 27, 5, 1.3, "Y"); Lz.px(t, 28, 5, "k")
    Lz.rect(t, 28, 9, 3, 1, "x")
    Lz.borde(t, "k")
    return t
end
function JARTE.guardian()
    local t = Lz.nuevo(18, 18)
    for y = 1, 16 do local hw = (y <= 8) and y or (17 - y); Lz.rect(t, 9 - hw, y, hw * 2, 1, "y") end
    Lz.sombra(t, "y", "o", 18)
    Lz.circ(t, 9, 9, 3.2, "w"); Lz.circ(t, 9, 9, 1.6, "p"); Lz.px(t, 9, 9, "k")
    Lz.borde(t, "k")
    return t
end
function JARTE.cristal()
    local t = Lz.nuevo(8, 10)
    for y = 1, 8 do local hw = (y <= 4) and y or (9 - y); Lz.rect(t, 4 - min(hw, 3), y, min(hw, 3) * 2, 1, "c") end
    Lz.sombra(t, "c", "b", 8); Lz.px(t, 3, 3, "W")
    Lz.borde(t, "k")
    return t
end
function JARTE.rey(brazos)
    local t = Lz.nuevo(22, 28)
    for y = 10, 27 do local hw = 4 + (y - 10) * 0.42; Lz.rect(t, 11 - hw, y, hw * 2, 1, "P") end
    Lz.sombra(t, "P", "x", 30)
    Lz.circ(t, 11, 8, 5, "x")
    Lz.elipse(t, 9, 8, 1.4, 1, "m"); Lz.elipse(t, 14, 8, 1.4, 1, "m")
    for k = 0, 4 do Lz.rect(t, 6 + k * 2.5, 0, 1, 4 - (k % 2) * 2, "p") end
    Lz.rect(t, 6, 3, 11, 1, "p")
    if brazos then Lz.linea(t, 5, 14, 0, 9, "P"); Lz.linea(t, 17, 14, 21, 9, "P") end
    Lz.rect(t, 9, 14, 5, 1, "m")
    Lz.borde(t, "k")
    return t
end
function JARTE.sombra()
    local t = Lz.nuevo(46, 36)
    Lz.elipse(t, 23, 20, 20, 15, "x")
    Lz.elipse(t, 23, 22, 14, 10, "P")
    Lz.elipse(t, 16, 17, 4, 2.5, "m"); Lz.elipse(t, 30, 17, 4, 2.5, "m")
    Lz.px(t, 16, 17, "W"); Lz.px(t, 30, 17, "W")
    Lz.rect(t, 17, 26, 12, 2, "m")
    for k = 0, 6 do Lz.rect(t, 9 + k * 4.6, 0, 2, 6 - (k % 2) * 3, "p") end
    Lz.rect(t, 9, 5, 29, 2, "p")
    Lz.circ(t, 23, 9, 2, "y")
    Lz.borde(t, "k")
    return t
end
function JARTE.mano()
    local t = Lz.nuevo(16, 14)
    Lz.elipse(t, 8, 9, 7, 5, "P")
    for k = 0, 3 do Lz.rect(t, 2 + k * 3.5, 1, 2, 6, "P") end
    Lz.sombra(t, "P", "x", 18); Lz.px(t, 4, 7, "p")
    Lz.borde(t, "k")
    return t
end

-- construir el atlas completo (una vez al iniciar)
function ARTE.crearTodo()
    ARTE.crearFuente()
    ARTE.id = love.image.newImageData(ATLAS_TAM, ATLAS_TAM)
    -- sprites en letras
    for id, f in pairs(S) do
        if not id:match("^baba") and not id:match("^murc") and not id:match("^esq") and not id:match("^rana") and not id:match("^espi") and not id:match("^cab") then
            ARTE.spr(id, f)
        end
    end
    -- variantes
    ARTE.spr("maxi_ld1", espejo(S.maxi_la1)); ARTE.spr("maxi_ld2", espejo(S.maxi_la2))
    ARTE.spr("esp_de", rotar(S.esp_ar)); ARTE.spr("esp_ab", rotar(rotar(S.esp_ar))); ARTE.spr("esp_iz", rotar(rotar(rotar(S.esp_ar))))
    local estelar = {c = "y", w = "Y"}
    ARTE.spr("esp2_ar", S.esp_ar, estelar); ARTE.spr("esp2_de", rotar(S.esp_ar), estelar)
    ARTE.spr("esp2_ab", rotar(rotar(S.esp_ar)), estelar); ARTE.spr("esp2_iz", rotar(rotar(rotar(S.esp_ar))), estelar)
    ARTE.spr("i_espada2", S.i_espada, estelar)
    ARTE.spr("tendero", S.abuelo, {S = "o", G = "w", y = "c"})
    ARTE.spr("gemaAzul", S.gema, {l = "c", v = "b", V = "B"})
    ARTE.spr("gemaRoja", S.gema, {l = "m", v = "r", V = "R"})
    ARTE.spr("estrellaGris", S.estrella, {y = "K", Y = "g", o = "K", w = "g"})
    ARTE.spr("bum1", S.i_bumeran); ARTE.spr("bum2", rotar(S.i_bumeran))
    ARTE.spr("fuego2", espejo(S.fuego1))
    ARTE.spr("orbeR", S.magia, {c = "o", p = "r", w = "Y"})
    ARTE.spr("orbeP", S.magia, {c = "p", p = "P", w = "m"})
    ARTE.spr("orbeC", S.magia, {c = "i", p = "H", w = "W"})
    ARTE.spr("flecha_ab", rotar(S.flecha_de)); ARTE.spr("flecha_iz", rotar(rotar(S.flecha_de))); ARTE.spr("flecha_ar", rotar(rotar(rotar(S.flecha_de))))
    ARTE.spr("bomba1", S.i_bombas); ARTE.spr("bomba2", S.i_bombas, {B = "r", w = "Y"})
    -- enemigos por region
    for reg, sw in pairs(VARIANTE) do
        for _, base in ipairs(ENE_SPR) do
            ARTE.spr(base .. "1_" .. reg, S[base .. "1"], sw)
            ARTE.spr(base .. "2_" .. reg, S[base .. "2"], sw)
        end
    end
    -- tiles de cada region
    for code, r in pairs(REG) do
        local su = r.suelo
        ARTE.poner(code .. "_suelo", TIL.suelo(su[1], su[2], su[3], 1))
        ARTE.poner(code .. "_suelo2", TIL.suelo(su[1], su[2], su[3], 7))
        local mu = r.muro
        ARTE.poner(code .. "_muro", TIL[mu[1]](mu[2], mu[3], mu[4], mu[5]))
        local ob = r.obst
        if ob[1] == "agua" then ARTE.poner(code .. "_obst", TIL.agua())
        elseif ob[1] == "lava" then ARTE.poner(code .. "_obst", TIL.lava())
        else ARTE.poner(code .. "_obst", TIL[ob[1]](ob[2], ob[3], ob[4])) end
        ARTE.poner(code .. "_deco", TIL.deco(r.deco))
    end
    -- tiles comunes
    ARTE.poner("t_agua", TIL.agua()); ARTE.poner("t_lava", TIL.lava()); ARTE.poner("t_grieta", TIL.grieta())
    ARTE.poner("t_rajada", TIL.rajada()); ARTE.poner("t_seco", TIL.seco()); ARTE.poner("t_hielo", TIL.hielo())
    ARTE.poner("t_zarza", TIL.zarza()); ARTE.poner("t_reja", TIL.reja())
    ARTE.poner("t_ojo", TIL.ojo(false)); ARTE.poner("t_ojo2", TIL.ojo(true))
    ARTE.poner("t_cristal", TIL.cristal(false)); ARTE.poner("t_cristal2", TIL.cristal(true))
    ARTE.poner("t_cueva", TIL.cueva()); ARTE.poner("t_puertaC", TIL.puertaCastillo())
    -- mazmorras (y cuevas = 10)
    for n, dp in ipairs(DPAL) do
        local su, mu = dp.suelo, dp.muro
        ARTE.poner("d" .. n .. "_suelo", TIL.dsuelo(su[1], su[2], su[3]))
        ARTE.poner("d" .. n .. "_muro", TIL.dmuro(mu[1], mu[2], mu[3]))
        ARTE.poner("d" .. n .. "_bloque", TIL.dbloque(mu[1], mu[2], mu[3]))
        ARTE.poner("d" .. n .. "_estatua", TIL.destatua(mu[1], mu[2], mu[3]))
        ARTE.poner("d" .. n .. "_puerta", TIL.dpuerta(su[1], su[2]))
        -- if n <= 9 then ARTE.poner("fach" .. n, ARTE.fachada(n)) end   (antes)
        if n <= 9 then ARTE.poner("fach" .. n, ARTE.fachada(n)) elseif n == 11 then ARTE.poner("fach10", ARTE.fachada(11)) end
    end
    ARTE.poner("t_llave", TIL.dllave()); ARTE.poner("t_dreja", TIL.dreja())
    -- jefes
    ARTE.poner("j_baba1", JARTE.baba(false)); ARTE.poner("j_baba2", JARTE.baba(true))
    ARTE.poner("j_gusCab", JARTE.gusanoCabeza()); ARTE.poner("j_gusSeg", JARTE.gusanoSeg())
    ARTE.poner("j_calamar1", JARTE.calamar(true)); ARTE.poner("j_calamar2", JARTE.calamar(false))
    ARTE.poner("j_fantasma", JARTE.fantasma())
    ARTE.poner("j_golem1", JARTE.golem(false)); ARTE.poner("j_golem2", JARTE.golem(true))
    ARTE.poner("j_yeti1", JARTE.yeti(false)); ARTE.poner("j_yeti2", JARTE.yeti(true))
    ARTE.poner("j_sala1", JARTE.salamandra(false)); ARTE.poner("j_sala2", JARTE.salamandra(true))
    ARTE.poner("j_guardian", JARTE.guardian()); ARTE.poner("j_cristal", JARTE.cristal())
    ARTE.poner("j_rey1", JARTE.rey(false)); ARTE.poner("j_rey2", JARTE.rey(true))
    ARTE.poner("j_sombra", JARTE.sombra()); ARTE.poner("j_mano", JARTE.mano())
    if V3 and V3.TEX then V3.TEX.atlas() end   -- (texturas) mas detalle y variantes del piso (una vez)
    -- textura y quads
    ATLAS = lg.newImage(ARTE.id)
    ATLAS:setFilter("nearest", "nearest")
    for id, p in pairs(ARTE.pos) do
        Q[id] = lg.newQuad(p[1], p[2], p[3], p[4], ATLAS_TAM, ATLAS_TAM)
        SZ[id] = {p[3], p[4]}
    end
    ARTE.usado = pack.y + pack.h
end


-- =====================================================================
-- DATOS DEL VALLE
-- =====================================================================
-- regiones de las 8x8 pantallas (x 0..7, y 0..7). Empiezas abajo en el bosque (3,7).
local MAPA_REG = {
    "NNMMCCVV",
    "NNMMCCVV",
    "NNMMGGVV",
    "LLMMGGDD",
    "LLBBBBDD",
    "LLBBBBDD",
    "LLBBBBDD",
    "LLBBBBDD",
}
local INICIO = {3, 7}
local DIRS = {n = {0, -1, "s"}, s = {0, 1, "n"}, o = {-1, 0, "e"}, e = {1, 0, "o"}}
local DIR_NUM = {s = 1, n = 2, o = 3, e = 4}
local NUM_DIR = {"s", "n", "o", "e"}
-- pasos entre regiones: {x, y, lado, que lo cierra}
local PUERTAS_MUNDO = {
    {5, 5, "e", "k"},   -- bosque -> desierto: reja con cristal (bumeran)
    {2, 5, "o", "b"},   -- bosque -> lago: rocas rajadas (bombas)
    {4, 4, "n", "W"},   -- bosque -> cementerio: rio (balsa)
    {4, 3, "o", "q"},   -- cementerio -> montana: arbustos secos (linterna)
    {2, 1, "o", "g"},   -- montana -> nieve: grietas (escalera)
    {5, 2, "e", "o"},   -- cementerio -> volcan: reja con ojo (arco)
    {4, 2, "n", "i"},   -- cementerio -> castillo: hielo magico (varita)
    {4, 1, "e", "z"},   -- ruinas -> castillo sombra: zarzas (espada estelar)
}
local SIN_PASO = {["4,0,e"] = true, ["5,0,o"] = true}

-- cosas en cada pantalla: cuevas (c,r = la entrada) y mazmorras (c,r = esquina de la fachada 4x3)
local RASGOS = {
    ["3,7"] = {t = "cueva", id = "inicio", c = 15, r = 4},
    ["4,6"] = {t = "cueva", id = "tienda1", c = 5, r = 4},
    ["2,6"] = {t = "cueva", id = "pieza1", c = 15, r = 12, secreto = "q"},
    ["5,7"] = {t = "cueva", id = "pieza2", c = 5, r = 12, secreto = "b"},
    ["2,4"] = {t = "maz", n = 1, c = 3, r = 3},
    ["5,4"] = {t = "cueva", id = "consejo_bum", c = 15, r = 4},
    ["7,6"] = {t = "maz", n = 2, c = 14, r = 3},
    ["6,4"] = {t = "cueva", id = "tienda2", c = 4, r = 4},
    ["7,3"] = {t = "cueva", id = "pieza3", c = 15, r = 4},
    ["6,7"] = {t = "cueva", id = "consejo_lago", c = 4, r = 12, secreto = "b"},
    ["0,4"] = {t = "maz", n = 3, c = 4, r = 3},
    ["1,6"] = {t = "cueva", id = "tienda3", c = 15, r = 4},
    ["0,7"] = {t = "cueva", id = "pieza4", c = 4, r = 4},
    ["1,3"] = {t = "cueva", id = "pieza5", c = 15, r = 12, secreto = "b"},
    ["5,2"] = {t = "maz", n = 4, c = 4, r = 4},
    ["4,3"] = {t = "cueva", id = "consejo_lint", c = 15, r = 4},
    ["5,3"] = {t = "cueva", id = "pieza6", c = 15, r = 12, secreto = "b"},
    ["2,0"] = {t = "maz", n = 5, c = 14, r = 3},
    ["3,1"] = {t = "cueva", id = "tienda4", c = 5, r = 4},
    ["2,2"] = {t = "cueva", id = "consejo_esc", c = 15, r = 4},
    ["3,0"] = {t = "cueva", id = "pieza7", c = 4, r = 4, secreto = "q"},
    ["0,0"] = {t = "maz", n = 6, c = 4, r = 3},
    ["1,2"] = {t = "cueva", id = "consejo_arco", c = 15, r = 12},
    ["0,1"] = {t = "cueva", id = "gemas1", c = 15, r = 4, secreto = "i"},
    ["7,0"] = {t = "maz", n = 7, c = 14, r = 3},
    ["6,1"] = {t = "cueva", id = "consejo_var", c = 4, r = 4},
    ["7,2"] = {t = "cueva", id = "gemas2", c = 15, r = 12, secreto = "b"},
    ["4,0"] = {t = "maz", n = 8, c = 4, r = 3},
    ["5,0"] = {t = "castillo", n = 9, c = 9, r = 2},
    ["4,1"] = {t = "cueva", id = "consejo_cast", c = 15, r = 12},
    ["3,5"] = {t = "maz", n = 10, c = 8, r = 3},   -- TORRE DEL ECO (despues del final)
}

local CUEVAS = {
    inicio = {npc = "abuelo", regalo = {"gemas", 20}, texto = "HOLA MAXI! SOY EL ROBOT ABUELO. EL REY SOMBRA SE LLEVO LAS 8 ESTRELLAS DEL VALLE. / LA PRIMERA MAZMORRA ESTA ARRIBA A LA IZQUIERDA, EN EL BOSQUE. / TOMA ESTAS GEMAS PARA LAS TIENDAS. MIRA EL MAPA CON X. SUERTE!"},
    -- tienda1 = {npc = "tendero", tienda = {"corazones", "pocion", "bombas", "flechas"}},   (antes)
    -- tienda2 = {npc = "tendero", tienda = {"corazones", "bombas", "flechas", "pocion"}},   (antes)
    -- tienda3 = {npc = "tendero", tienda = {"pocion", "corazones", "flechas", "bombas"}},   (antes)
    -- tienda4 = {npc = "tendero", tienda = {"piezaT", "pocion", "bombas", "flechas"}},   (antes)
    -- (2.0) cada tienda vende una MEJORA nueva
    tienda1 = {npc = "tendero", tienda = {"corazones", "pocion", "bombas", "flechas", "v2botas"}},
    tienda2 = {npc = "tendero", tienda = {"corazones", "bombas", "flechas", "pocion", "v2iman"}},
    tienda3 = {npc = "tendero", tienda = {"pocion", "corazones", "flechas", "bombas", "v2suerte"}},
    tienda4 = {npc = "tendero", tienda = {"piezaT", "pocion", "bombas", "flechas", "v2rayo"}},
    pieza1 = {npc = "abuelo", regalo = {"pieza", "pz1"}, texto = "ENCONTRASTE MI CUEVA SECRETA! TOMA ESTA PIEZA DE CORAZON. CON 4 PIEZAS GANAS UN CORAZON."},
    pieza2 = {npc = "abuelo", regalo = {"pieza", "pz2"}, texto = "UNA BOMBA ABRIO MI PUERTA! TE REGALO UNA PIEZA DE CORAZON."},
    pieza3 = {npc = "abuelo", regalo = {"pieza", "pz3"}, texto = "EL DESIERTO ES DURO. LLEVATE ESTA PIEZA DE CORAZON."},
    pieza4 = {npc = "abuelo", regalo = {"pieza", "pz4"}, texto = "QUE BUEN EXPLORADOR! UNA PIEZA DE CORAZON PARA TI."},
    pieza5 = {npc = "abuelo", regalo = {"pieza", "pz5"}, texto = "ROMPISTE LA ROCA! AQUI TIENES UNA PIEZA DE CORAZON."},
    pieza6 = {npc = "abuelo", regalo = {"pieza", "pz6"}, texto = "NADIE VENIA DESDE HACE SIGLOS. TOMA UNA PIEZA DE CORAZON."},
    pieza7 = {npc = "abuelo", regalo = {"pieza", "pz7"}, texto = "QUEMASTE EL ARBUSTO! PREMIO: UNA PIEZA DE CORAZON."},
    gemas1 = {npc = "abuelo", regalo = {"gemas", 50}, texto = "DERRETISTE EL HIELO! TOMA 50 GEMAS."},
    gemas2 = {npc = "abuelo", regalo = {"gemas", 100}, texto = "UN TESORO ESCONDIDO! 100 GEMAS PARA TI."},
    consejo_bum = {npc = "abuelo", texto = "LA REJA DEL ESTE LLEVA AL DESIERTO. / LA ABRE EL CRISTAL DE LA PARED DE ARRIBA, PERO SOLO SI LE PEGA EL BUMERAN."},
    consejo_lago = {npc = "abuelo", regalo = {"gemas", 30}, texto = "AL OESTE DEL BOSQUE HAY ROCAS RAJADAS. / UNA BOMBA ABRE EL CAMINO AL LAGO. TOMA 30 GEMAS."},
    consejo_lint = {npc = "abuelo", texto = "LOS ARBUSTOS SECOS DEL OESTE TAPAN EL CAMINO A LA MONTANA. / LA LINTERNA DE LA CRIPTA LOS QUEMA."},
    consejo_esc = {npc = "abuelo", texto = "AL OESTE HAY GRIETAS QUE LLEVAN A LA NIEVE. / LA ESCALERA DE LA TORRE TE DEJA CRUZARLAS."},
    consejo_arco = {npc = "abuelo", texto = "EN EL CEMENTERIO, UN OJO DE PIEDRA CUIDA LA REJA DEL VOLCAN. / DISPARALE UNA FLECHA CON EL ARCO!"},
    consejo_var = {npc = "abuelo", texto = "EL CAMINO AL CASTILLO ESTA CONGELADO CON HIELO MAGICO. / LA VARITA DEL VOLCAN LO DERRITE."},
    consejo_cast = {npc = "abuelo", texto = "LA ESPADA ESTELAR CORTA LAS ZARZAS DEL ESTE. / LA PUERTA DEL CASTILLO SOMBRA SOLO SE ABRE CON LAS 8 ESTRELLAS."},
}

local PRODUCTOS = {
    corazones = {nombre = "LLENAR CORAZONES", precio = 10, icono = "cor_lleno"},
    pocion = {nombre = "POCION DE VIDA", precio = 40, icono = "i_pocion"},
    bombas = {nombre = "4 BOMBAS", precio = 15, icono = "i_bombas", requiere = "bombas"},
    flechas = {nombre = "10 FLECHAS", precio = 15, icono = "i_flecha", requiere = "arco"},
    piezaT = {nombre = "PIEZA DE CORAZON", precio = 100, icono = "pieza", unaVez = "pz8"},
    -- (2.0) MEJORAS: se compran una vez y duran para siempre (se guardan como banderas)
    v2botas = {nombre = "BOTAS VELOCES", precio = 60, icono = "v2_botas", unaVez = "v2botas", info = "CAMINAS MAS RAPIDO"},
    v2iman = {nombre = "IMAN DE GEMAS", precio = 80, icono = "v2_iman", unaVez = "v2iman", info = "LAS GEMAS VIENEN A TI"},
    v2suerte = {nombre = "TREBOL DE SUERTE", precio = 100, icono = "v2_trebol", unaVez = "v2suerte", info = "LOS ENEMIGOS SUELTAN MAS COSAS"},
    v2rayo = {nombre = "RAYO DE ESPADA", precio = 150, icono = "v2_rayo", unaVez = "v2rayo", info = "CORAZONES LLENOS: LA ESPADA DISPARA"},
}

-- mazmorras: rejilla doble. Salas en posiciones pares, puertas entre ellas en impares.
-- salas: E entrada, . normal, K llave, M mapa, C brujula, I objeto (cuidado por un mini jefe),
--        J jefe, R tesoro, h corazones
-- puertas: - | abierta, L con llave, c reja (se abre al vencer a todos), G la del objeto de la mazmorra,
--          o letras de candado: b bomba, q fuego, W agua, g grieta, o ojo, k cristal, i hielo, z zarza
local MAZ = {
    {nombre = "GRUTA DEL BOSQUE", item = "bumeran", reg = "B", ene = {"baba", "murc", "rana"}, mini = "rana", jefe = "baba", mundo = {2, 4},
     mapa = {"J K-C", "G c  ", ".-.LI", "  L  ", "K-E-M"}},
    {nombre = "TEMPLO DE ARENA", item = "bombas", reg = "D", ene = {"baba", "esq", "murc"}, mini = "esq", jefe = "gusano", mundo = {7, 6},
     mapa = {"J K I C", "L c L |", ".G.-.-K", "    L  ", "Kc.-E-M"}},
    {nombre = "PALACIO DEL LAGO", item = "balsa", reg = "L", ene = {"rana", "baba", "esq"}, mini = "baba", jefe = "calamar", mundo = {0, 4},
     mapa = {"JL. C", "  G |", "K I .", "c L |", ".-.cK", "  L  ", "M-E-K"}},
    {nombre = "CRIPTA DE NIEBLA", item = "linterna", reg = "G", ene = {"espi", "esq", "murc"}, mini = "espi", jefe = "fantasma", mundo = {5, 2},
     mapa = {".cK JG.", "|     |", "C-.-.LI", "    L  ", "Kc.-E-M"}},
    {nombre = "TORRE DE PIEDRA", item = "escalera", reg = "M", ene = {"cab", "murc", "esq"}, mini = "cab", jefe = "golem", mundo = {2, 0},
     mapa = {"C J K", "L G c", ".-.L.", "  | |", "K I M", "c   L", ".-E-K"}},
    {nombre = "CUEVA HELADA", item = "arco", reg = "N", ene = {"baba", "espi", "cab"}, mini = "cab", jefe = "yeti", mundo = {0, 0},
     mapa = {"J K K C", "L c c |", ".G.L.-.", "    |  ", "K IL.-K", "c   L  ", "M-.-E-."}},
    {nombre = "HORNO DEL VOLCAN", item = "varita", reg = "V", ene = {"esq", "murc", "baba", "cab"}, mini = "esq", jefe = "salamandra", mundo = {7, 0},
     mapa = {"K J   K", "L G   c", "K . I-.", "c | L  ", ".-.-. C", "  L   |", "KcE-M-."}},
    {nombre = "RUINAS ESTELARES", item = "espada2", reg = "C", ene = {"cab", "espi", "esq", "rana"}, mini = "cab", jefe = "guardian", mundo = {4, 0},
     mapa = {".cK JG.", "|     L", "C-.L.-K", "  | |  ", "K . I  ", "c L    ", ".-M-EcK"}},
    {nombre = "CASTILLO SOMBRA", item = nil, reg = "C", ene = {"cab", "espi", "esq", "murc"}, mini = "cab", jefe = "rey", mundo = {5, 0},
     mapa = {"h J R", "| L |", "K . K", "i L z", ".k.o.", "W L g", "KbEq."}},
    -- (contenido nuevo) se abre cuando vences al REY SOMBRA: tu propia sombra te espera arriba
    {nombre = "TORRE DEL ECO", item = "escudo", pal = 11, reg = "C", ene = {"cab", "espi", "esq", "rana", "murc"}, mini = "cab", jefe = "sombra", mundo = {3, 5},
     mapa = {"J R K C", "L c L |", ".-.-I-.", "|   c  ", "K-.L.-M", "  c    ", "h-E-.-K"}},
}

local ITEMS = {
    bumeran = {nombre = "BUMERAN", icono = "i_bumeran", b = true, uso = "LANZALO CON B. ATURDE ENEMIGOS Y TRAE COSAS"},
    bombas = {nombre = "BOMBAS", icono = "i_bombas", b = true, uso = "PON UNA CON B. ROMPE ROCAS RAJADAS"},
    arco = {nombre = "ARCO", icono = "i_arco", b = true, uso = "DISPARA FLECHAS CON B. DESPIERTA LOS OJOS"},
    linterna = {nombre = "LINTERNA", icono = "i_linterna", b = true, uso = "LANZA FUEGO CON B. QUEMA ARBUSTOS SECOS"},
    varita = {nombre = "VARITA", icono = "i_varita", b = true, uso = "RAYO MAGICO CON B. DERRITE EL HIELO"},
    pocion = {nombre = "POCION", icono = "i_pocion", b = true, uso = "B LLENA TUS CORAZONES. Y TE SALVA SI CAES"},
    balsa = {nombre = "BALSA", icono = "i_balsa", uso = "AHORA PUEDES ANDAR SOBRE EL AGUA PROFUNDA"},
    escalera = {nombre = "ESCALERA", icono = "i_escalera", uso = "AHORA PUEDES CRUZAR LAS GRIETAS"},
    espada2 = {nombre = "ESPADA ESTELAR", icono = "i_espada2", uso = "PEGA DOBLE Y CORTA LAS ZARZAS"},
    escudo = {nombre = "ESCUDO ECO", icono = "i_escudo", uso = "LOS ENEMIGOS TE QUITAN LA MITAD DE VIDA"},
}
local ORDEN_B = {"bumeran", "bombas", "arco", "linterna", "varita", "pocion"}
local ORDEN_ITEMS = {"bumeran", "bombas", "balsa", "linterna", "escalera", "arco", "varita", "espada2"}  -- = mazmorras 1..8

-- candados: que objeto los abre y que pista dar
local GATES = {
    b = {item = "bombas", sin = "UNA ROCA RAJADA. ALGO FUERTE LA ROMPERIA", con = "PON UNA BOMBA CON B JUNTO A LA ROCA"},
    q = {item = "linterna", sin = "UN ARBUSTO SECO. EL FUEGO LO QUEMARIA", con = "USA LA LINTERNA CON B"},
    W = {item = "balsa", sin = "AGUA PROFUNDA. NECESITAS UNA BALSA"},
    g = {item = "escalera", sin = "UNA GRIETA. NECESITAS UNA ESCALERA"},
    i = {item = "varita", sin = "HIELO MAGICO. NO SE ROMPE CON LA ESPADA", con = "DERRITELO CON LA VARITA (B)"},
    z = {item = "espada2", sin = "ZARZAS DURAS. TU ESPADA NO LAS CORTA", con = "CORTALAS CON LA ESPADA ESTELAR (A)"},
    o = {item = "arco", sin = "UNA REJA. MIRA EL OJO DE PIEDRA EN LA PARED", con = "DISPARA UNA FLECHA AL OJO (B)"},
    k = {item = "bumeran", sin = "UNA REJA. MIRA EL CRISTAL EN LA PARED", con = "LANZA EL BUMERAN AL CRISTAL (B)"},
}
local GATE_DE_ITEM = {bumeran = "k", bombas = "b", balsa = "W", linterna = "q", escalera = "g", arco = "o", varita = "i", espada2 = "z"}

-- enemigos
local ETIPO = {
    baba = {hp = 1, vel = 30, dano = 2, spr = "baba", nombre = "BABA"},
    murc = {hp = 1, vel = 42, dano = 2, spr = "murc", vuela = true, nombre = "MURCIELAGO"},
    esq = {hp = 2, vel = 26, dano = 2, spr = "esq", nombre = "ESQUELETO ROBOT"},
    rana = {hp = 2, vel = 72, dano = 2, spr = "rana", nombre = "RANA"},
    espi = {hp = 3, vel = 22, dano = 2, spr = "espi", vuela = true, nombre = "ESPIRITU"},
    cab = {hp = 4, vel = 18, dano = 3, spr = "cab", nombre = "CABALLERO DE PIEDRA"},
}
local REG_ENE = {B = {"baba", "rana", "murc"}, D = {"baba", "esq", "murc"}, L = {"rana", "baba"}, G = {"espi", "esq", "murc"},
    M = {"cab", "murc", "baba"}, N = {"baba", "espi", "rana"}, V = {"baba", "murc", "esq"}, C = {"cab", "espi", "esq"}}
local REG_NIVEL = {B = 1, D = 1, L = 2, G = 2, M = 2, N = 3, V = 3, C = 3}

local HISTORIA = {
    "EN EL VALLE BRILLABAN 8 ESTRELLAS QUE DABAN LUZ A TODOS. / UNA NOCHE EL REY SOMBRA LAS ROBO Y LAS ESCONDIO EN 8 MAZMORRAS.",
    "MAXI, UN PEQUENO ROBOT EXPLORADOR CON SU BUFANDA ROJA Y SU ESPADA DE LUZ, DECIDIO RECUPERARLAS.",
    "HABLA CON LOS ROBOTS DE LAS CUEVAS, JUNTA GEMAS, ENCUENTRA OBJETOS Y VENCE A LOS JEFES. / A = ESPADA   B = OBJETO   X = MAPA   START = INVENTARIO",
}

-- =====================================================================
-- SONIDO (todo generado con codigo, melodias originales)
-- =====================================================================
local SFX, MUS = {}, {}
local MUS_TASA = 16000
function Snd.hacer(notas)
    local tasa = 22050
    local total = 0
    for _, n in ipairs(notas) do total = total + n[3] end
    local sd = love.sound.newSoundData(floor(total * tasa) + 8, tasa, 16, 1)
    local i, fase = 0, 0
    for _, n in ipairs(notas) do
        local cnt = floor(n[3] * tasa)
        for k = 0, cnt - 1 do
            local p = k / cnt
            local f = n[1] + (n[2] - n[1]) * p
            fase = fase + f / tasa
            local onda = n[4]
            local v
            if onda == "c" then v = (fase % 1 < 0.5) and 1 or -1
            elseif onda == "r" then v = rnd() * 2 - 1
            elseif onda == "t" then v = abs((fase % 1) * 4 - 2) - 1
            else v = sin(fase * 2 * pi) end
            local env = min(1, k / 60) * (1 - p) ^ (n[6] or 1)
            sd:setSample(i, v * n[5] * env)
            i = i + 1
        end
    end
    return love.audio.newSource(sd, "static")
end
function Snd.crear()
    local h = Snd.hacer
    SFX.espada = h({{1400, 500, 0.09, "r", 0.18, 2}})
    SFX.giro = h({{300, 1200, 0.25, "c", 0.12, 1}})
    SFX.golpe = h({{220, 90, 0.10, "c", 0.25, 1}})
    SFX.tink = h({{1800, 1700, 0.06, "c", 0.12, 2}})
    SFX.dano = h({{400, 120, 0.22, "c", 0.25, 1}})
    SFX.muere = h({{300, 60, 0.18, "r", 0.25, 1}})
    SFX.gema = h({{1320, 1320, 0.05, "c", 0.12}, {1760, 1760, 0.08, "c", 0.12}})
    SFX.corazon = h({{880, 880, 0.06, "s", 0.3}, {1175, 1175, 0.1, "s", 0.3}})
    SFX.llave = h({{1047, 1047, 0.07, "c", 0.15}, {1568, 1568, 0.07, "c", 0.15}, {2093, 2093, 0.12, "c", 0.15}})
    SFX.puerta = h({{110, 60, 0.25, "c", 0.25, 1}})
    SFX.secreto = h({{523, 523, 0.08, "t", 0.35}, {784, 784, 0.08, "t", 0.35}, {659, 659, 0.08, "t", 0.35}, {1047, 1047, 0.25, "t", 0.35}})
    SFX.item = h({{392, 392, 0.12, "c", 0.15}, {523, 523, 0.12, "c", 0.15}, {659, 659, 0.12, "c", 0.15}, {784, 784, 0.12, "c", 0.15}, {1047, 1047, 0.5, "c", 0.15}})
    SFX.estrella = h({{523, 523, 0.1, "t", 0.4}, {659, 659, 0.1, "t", 0.4}, {784, 784, 0.1, "t", 0.4}, {1047, 1047, 0.1, "t", 0.4}, {784, 784, 0.1, "t", 0.4}, {1047, 1047, 0.1, "t", 0.4}, {1319, 1319, 0.6, "t", 0.4}})
    SFX.bomba = h({{180, 30, 0.45, "r", 0.4, 1.5}})
    SFX.flecha = h({{900, 1500, 0.08, "s", 0.25}})
    SFX.magia = h({{600, 1600, 0.15, "t", 0.3}})
    SFX.fuego = h({{200, 400, 0.2, "r", 0.2}})
    SFX.bumeran = h({{700, 900, 0.1, "t", 0.2}})
    SFX.menu = h({{880, 880, 0.04, "c", 0.1}})
    SFX.acepta = h({{660, 660, 0.05, "c", 0.12}, {990, 990, 0.08, "c", 0.12}})
    SFX.no = h({{200, 180, 0.15, "c", 0.15}})
    SFX.texto = h({{1200, 1200, 0.02, "c", 0.06}})
    SFX.jefe = h({{90, 60, 0.6, "c", 0.25, 0.5}})
    SFX.salto = h({{300, 700, 0.1, "s", 0.2}})
    SFX.romper = h({{500, 100, 0.2, "r", 0.3}})
    SFX.cargado = h({{1500, 1500, 0.05, "s", 0.15}})
end
function Snd.sonar(s)
    if not s or G.mudo then return end
    s:stop(); s:play()
end

-- melodias originales: cada nota = un octavo. "-" sigue sonando, "." silencio
local CANCIONES = {
    titulo = {bpm = 100, onda = "t",
        mel = "C5 - E5 - G5 - C6 - B5 - G5 - E5 - - - A5 - F5 - D5 - A4 - B4 - D5 - G5 - - - C5 - E5 - G5 - C6 - D6 - C6 - B5 - G5 - A5 - G5 - F5 - D5 - C5 - - - - - . .",
        bajo = "C3 - - - G2 - - - E3 - - - C3 - - - F2 - - - D3 - - - G2 - - - B2 - - - C3 - - - E3 - - - G2 - - - G3 - - - F2 - - - G2 - - - C3 - - - - - . ."},
    mundo = {bpm = 132, onda = "c",
        mel = "E5 . G5 A5 G5 . E5 D5 C5 . D5 E5 - . C5 . A4 . C5 D5 E5 . G5 . E5 - D5 - . . . . E5 . G5 A5 C6 . A5 G5 A5 . G5 E5 - . D5 . C5 . D5 E5 G5 . E5 D5 C5 - - - . . . .",
        bajo = "C3 . G3 . C3 . G3 . A2 . E3 . A2 . E3 . F2 . C3 . F2 . C3 . G2 . D3 . G2 . B2 . C3 . G3 . C3 . G3 . A2 . E3 . A2 . E3 . F2 . C3 . G2 . D3 . C3 . G3 . C3 . . ."},
    mazmorra = {bpm = 108, onda = "c",
        mel = "A4 . . C5 B4 . E4 . A4 . . C5 D5 . E5 . F5 . E5 . D5 . C5 . B4 - - - . . . . A4 . . C5 B4 . E4 . A4 . C5 . E5 . A5 . G5 . F5 . E5 . D5 . E5 - - - . . . .",
        bajo = "A2 . A2 . A2 . A2 . F2 . F2 . F2 . F2 . D2 . D2 . D2 . D2 . E2 . E2 . E2 . E2 . A2 . A2 . A2 . A2 . F2 . F2 . F2 . F2 . D2 . D2 . E2 . E2 . A2 . E2 . A2 . . ."},
    jefe = {bpm = 150, onda = "c",
        mel = "E5 E5 . E5 G5 . E5 . D5 D5 . D5 F5 . D5 . C5 C5 . C5 E5 . C5 . B4 . D5 . F5 . G#5 .",
        bajo = "E2 E3 E2 E3 E2 E3 E2 E3 D2 D3 D2 D3 D2 D3 D2 D3 C2 C3 C2 C3 C2 C3 C2 C3 B1 B2 B1 B2 E2 E3 E2 E3"},
    cueva = {bpm = 120, onda = "s",
        mel = "C5 E5 G5 E5 C5 E5 G5 E5 A4 C5 E5 C5 A4 C5 E5 C5 F4 A4 C5 A4 F4 A4 C5 A4 G4 B4 D5 B4 G4 B4 D5 B4",
        bajo = "C3 - - - - - - - A2 - - - - - - - F2 - - - - - - - G2 - - - - - - -"},
    final = {bpm = 96, onda = "t",
        mel = "G5 - E5 - C5 - E5 - G5 - C6 - - - A5 - F5 - D5 - F5 - A5 - D6 - - - B5 - G5 - D5 - G5 - B5 - D6 - G5 - C6 - - - - - - - . . . .",
        bajo = "C3 - - - G2 - - - C3 - - - E3 - - - F2 - - - C3 - - - F2 - - - A2 - - - G2 - - - D3 - - - G2 - - - B2 - - - C3 - - - - - - - . . . ."},
}
local SEMI = {C = 0, D = 2, E = 4, F = 5, G = 7, A = 9, B = 11}
local function notaHz(tok)
    local l, s, o = tok:match("^(%a)(#?)(%d)$")
    if not l then return nil end
    local midi = 12 * (tonumber(o) + 1) + SEMI[l] + ((s == "#") and 1 or 0)
    return 440 * 2 ^ ((midi - 69) / 12)
end
local function pista(txt)
    local out = {}
    for tok in txt:gmatch("%S+") do
        if tok == "-" then out[#out + 1] = "-" elseif tok == "." then out[#out + 1] = false else out[#out + 1] = notaHz(tok) or false end
    end
    return out
end
function Snd.componer(nombre)
    local c = CANCIONES[nombre]
    local mel, baj = pista(c.mel), pista(c.bajo)
    local pasos = max(#mel, #baj)
    local dur = 60 / c.bpm / 2
    local porPaso = floor(dur * MUS_TASA)
    local sd = love.sound.newSoundData(porPaso * pasos, MUS_TASA, 16, 1)
    local f1, f2, t1, t2, fase1, fase2 = 0, 0, 0, 0, 0, 0
    local i = 0
    for p = 1, pasos do
        local m, b = mel[(p - 1) % #mel + 1], baj[(p - 1) % #baj + 1]
        if m ~= "-" then f1 = m or 0; t1 = 0 end
        if b ~= "-" then f2 = b or 0; t2 = 0 end
        for k = 0, porPaso - 1 do
            local v = 0
            if f1 > 0 then
                fase1 = fase1 + f1 / MUS_TASA
                local e1 = max(0.25, 1 - t1 * 1.6)
                local w
                if c.onda == "c" then w = (fase1 % 1 < 0.25) and 0.7 or -0.3
                elseif c.onda == "t" then w = abs((fase1 % 1) * 4 - 2) - 1
                else w = sin(fase1 * 2 * pi) end
                v = v + w * 0.16 * e1
            end
            if f2 > 0 then
                fase2 = fase2 + f2 / MUS_TASA
                v = v + (abs((fase2 % 1) * 4 - 2) - 1) * 0.2 * max(0.3, 1 - t2)
            end
            t1 = t1 + 1 / MUS_TASA; t2 = t2 + 1 / MUS_TASA
            sd:setSample(i, v)
            i = i + 1
        end
    end
    local src = love.audio.newSource(sd, "static")
    src:setLooping(true)
    src:setVolume(0.55)
    return src
end
function Snd.musica(nombre)
    if G.musica == nombre then return end
    if G.musica and MUS[G.musica] then MUS[G.musica]:stop() end
    G.musica = nombre
    if not nombre or G.sinMusica then return end
    if save and save.musica == false then return end
    if not MUS[nombre] then MUS[nombre] = Snd.componer(nombre) end
    MUS[nombre]:play()
end


-- =====================================================================
-- MUNDO, CUEVAS Y MAZMORRAS: armar los cuadros de cada pantalla
-- =====================================================================
local MUNDO = {}
local function flag(k) return save and save.f[k] end
local function marcar(k) save.f[k] = true end
local function I(c, r) return (r - 1) * COLS + c end

-- lo que se puede pisar
local PISABLE = {["."] = true, [","] = true, ["2"] = true, E = true, D = true, d = true}
function Area.pasa(ch, quien)
    if PISABLE[ch] then return true end
    if ch == "W" then return quien == "bala" or (quien == "jug" and save.it.balsa) end
    if ch == "g" or ch == "L" then return quien == "bala" or (quien == "jug" and ch == "g" and save.it.escalera) end
    return false
end
function Area.tile(c, r)
    if c < 1 then c = 1 elseif c > COLS then c = COLS end
    if r < 1 then r = 1 elseif r > FILAS then r = FILAS end
    return G.area.t[(r - 1) * COLS + c]
end
function Area.tileEn(x, y) return Area.tile(floor(x / TS) + 1, floor(y / TS) + 1) end
function Area.libre(x, y, w, h, quien)
    local c0, c1 = floor(x / TS) + 1, floor((x + w - 0.01) / TS) + 1
    local r0, r1 = floor(y / TS) + 1, floor((y + h - 0.01) / TS) + 1
    for r = r0, r1 do for c = c0, c1 do
        if not Area.pasa(Area.tile(c, r), quien) then return false end
    end end
    return true
end

function Mundo.iniciar()
    for y = 0, 7 do
        MUNDO[y] = {}
        for x = 0, 7 do MUNDO[y][x] = {x = x, y = y, reg = MAPA_REG[y + 1]:sub(x + 1, x + 1), sal = {}, gate = {}} end
    end
    for y = 0, 7 do for x = 0, 7 do
        local m = MUNDO[y][x]
        for d, v in pairs(DIRS) do
            local nx, ny = x + v[1], y + v[2]
            if nx >= 0 and nx <= 7 and ny >= 0 and ny <= 7 and MUNDO[ny][nx].reg == m.reg and not SIN_PASO[x .. "," .. y .. "," .. d] then m.sal[d] = true end
        end
    end end
    for _, pg in ipairs(PUERTAS_MUNDO) do
        local x, y, d, tipo = pg[1], pg[2], pg[3], pg[4]
        local v = DIRS[d]
        MUNDO[y][x].sal[d] = true
        MUNDO[y][x].gate[d] = tipo
        MUNDO[y + v[2]][x + v[1]].sal[v[3]] = true
    end
    for k, r in pairs(RASGOS) do
        local x, y = k:match("(%d),(%d)")
        MUNDO[tonumber(y)][tonumber(x)].rasgo = r
    end
    for n, d in ipairs(MAZ) do Maz.leer(n) end
end

-- genera los cuadros de una pantalla del valle (siempre igual para la misma pantalla)
function Mundo.generar(sx, sy)
    local m = MUNDO[sy][sx]
    local reg = m.reg
    local rng = love.math.newRandomGenerator(sx * 131 + sy * 977 + 7)
    local t, prot = {}, {}
    for i = 1, COLS * FILAS do t[i] = "." end
    local function set(c, r, ch) if c >= 1 and c <= COLS and r >= 1 and r <= FILAS then t[I(c, r)] = ch end end
    local function prote(c0, r0, c1, r1) for r = max(1, r0), min(FILAS, r1) do for c = max(1, c0), min(COLS, c1) do prot[I(c, r)] = true end end end
    for c = 1, COLS do set(c, 1, "#"); set(c, FILAS, "#") end
    for r = 1, FILAS do set(1, r, "#"); set(COLS, r, "#") end
    prote(8, 6, 13, 11)
    if m.sal.n then for c = 9, 12 do set(c, 1, ".") end; prote(8, 1, 13, 11) end
    if m.sal.s then for c = 9, 12 do set(c, FILAS, ".") end; prote(8, 6, 13, FILAS) end
    if m.sal.o then for r = 7, 10 do set(1, r, ".") end; prote(1, 6, 13, 11) end
    if m.sal.e then for r = 7, 10 do set(COLS, r, ".") end; prote(8, 6, COLS, 11) end
    local rs = m.rasgo
    if rs then
        if rs.t == "cueva" then prote(rs.c - 2, rs.r - 2, rs.c + 2, rs.r + 2) else prote(rs.c - 1, rs.r - 1, rs.c + 4, rs.r + 4) end
    end
    for d, tipo in pairs(m.gate) do if tipo == "o" or tipo == "k" then prote(14, 2, 18, 6) end end
    local obst = (reg == "L") and "W" or ((reg == "V") and "L" or "T")
    -- borde irregular
    for c = 2, COLS - 1 do
        if rng:random() < 0.4 and not prot[I(c, 2)] then set(c, 2, "#") end
        if rng:random() < 0.4 and not prot[I(c, FILAS - 1)] then set(c, FILAS - 1, "#") end
    end
    for r = 2, FILAS - 1 do
        if rng:random() < 0.4 and not prot[I(2, r)] then set(2, r, "#") end
        if rng:random() < 0.4 and not prot[I(COLS - 1, r)] then set(COLS - 1, r, "#") end
    end
    -- grupos de obstaculos
    local nGr = (reg == "B") and 13 or ((reg == "D") and 9 or 10)
    local FORMAS = {{{0, 0}}, {{0, 0}, {1, 0}, {0, 1}, {1, 1}}, {{-1, 0}, {0, 0}, {1, 0}}, {{0, -1}, {0, 0}, {0, 1}}, {{0, 0}, {1, 0}, {2, 0}, {0, 1}, {1, 1}, {2, 1}}}
    for k = 1, nGr do
        local c, r = rng:random(4, COLS - 3), rng:random(4, FILAS - 3)
        local forma = FORMAS[rng:random(1, 5)]
        local ch = (rng:random() < 0.6) and obst or "#"
        for _, d in ipairs(forma) do
            local cc, rr = c + d[1], r + d[2]
            if cc >= 3 and cc <= COLS - 2 and rr >= 3 and rr <= FILAS - 2 and not prot[I(cc, rr)] then set(cc, rr, ch) end
        end
    end
    -- adornos del suelo
    for r = 2, FILAS - 1 do for c = 2, COLS - 1 do
        if t[I(c, r)] == "." then
            local h = rng:random()
            if h < 0.06 then set(c, r, ",") elseif h < 0.2 then set(c, r, "2") end
        end
    end end
    -- caminos libres desde las cosas hasta el centro
    local function libre(c, r)
        if c <= 1 or c >= COLS or r <= 1 or r >= FILAS then return end
        local ch = t[I(c, r)]
        if ch == "#" or ch == "T" or ch == "W" or ch == "L" then set(c, r, ".") end
    end
    local function tallar(c, r)
        local cc, rr = c, r
        libre(cc, rr)
        while cc ~= 10 do cc = cc + ((cc < 10) and 1 or -1); libre(cc, rr) end
        while rr ~= 9 do rr = rr + ((rr < 9) and 1 or -1); libre(cc, rr) end
    end
    local fach = {}
    if rs then
        if rs.t == "cueva" then
            for dc = -1, 1 do set(rs.c + dc, rs.r - 1, "#") end
            set(rs.c - 1, rs.r, "#"); set(rs.c + 1, rs.r, "#")
            local abierto = (not rs.secreto) or flag("s" .. sx .. "_" .. sy)
            set(rs.c, rs.r, abierto and "E" or rs.secreto)
            tallar(rs.c, rs.r + 1)
        else
            for r = rs.r, rs.r + 2 do for c = rs.c, rs.c + 3 do set(c, r, "F") end end
            local puerta = "D"
            if rs.t == "castillo" and Jug.estrellas() < 8 then puerta = "C" end
            if rs.n == 10 and not flag("j9") then puerta = "C" end   -- la TORRE DEL ECO abre despues del final
            set(rs.c + 1, rs.r + 2, puerta); set(rs.c + 2, rs.r + 2, puerta)
            fach[1] = {n = rs.n, c = rs.c, r = rs.r}
            tallar(rs.c + 1, rs.r + 3); tallar(rs.c + 2, rs.r + 3)
        end
    end
    -- candados entre regiones
    local abierto = flag("g" .. sx .. "_" .. sy)
    for d, tipo in pairs(m.gate) do
        local fill = (tipo == "o" or tipo == "k") and "p" or tipo
        if tipo == "W" or tipo == "g" then
            if d == "n" then for c = 2, COLS - 1 do set(c, 2, tipo); set(c, 3, tipo) end; for c = 9, 12 do set(c, 1, tipo) end
            elseif d == "s" then for c = 2, COLS - 1 do set(c, FILAS - 1, tipo); set(c, FILAS - 2, tipo) end; for c = 9, 12 do set(c, FILAS, tipo) end
            elseif d == "o" then for r = 2, FILAS - 1 do set(2, r, tipo); set(3, r, tipo) end; for r = 7, 10 do set(1, r, tipo) end
            else for r = 2, FILAS - 1 do set(COLS - 1, r, tipo); set(COLS - 2, r, tipo) end; for r = 7, 10 do set(COLS, r, tipo) end end
        else
            local ch = abierto and "." or fill
            if d == "n" then for c = 9, 12 do set(c, 1, ch); set(c, 2, ch) end
            elseif d == "s" then for c = 9, 12 do set(c, FILAS, ch); set(c, FILAS - 1, ch) end
            elseif d == "o" then for r = 7, 10 do set(1, r, ch); set(2, r, ch) end
            else for r = 7, 10 do set(COLS, r, ch); set(COLS - 1, r, ch) end end
            if tipo == "o" or tipo == "k" then
                set(16, 1, abierto and ((tipo == "o") and "O" or "K") or tipo)
                for r = 2, 5 do libre(16, r) end
            end
        end
    end
    return t, fach
end

local TSET_MUNDO = {}
function Mundo.tset(reg)
    if not TSET_MUNDO[reg] then
        TSET_MUNDO[reg] = {["#"] = reg .. "_muro", T = reg .. "_obst", [","] = reg .. "_deco", W = "t_agua", L = "t_lava", g = "t_grieta",
            b = "t_rajada", q = "t_seco", i = "t_hielo", z = "t_zarza", p = "t_reja", o = "t_ojo", O = "t_ojo2", k = "t_cristal", K = "t_cristal2",
            E = "t_cueva", C = "t_puertaC"}
    end
    return TSET_MUNDO[reg]
end

-- ------------------------------------------------------------------ mazmorras: leer el plano
function Maz.leer(n)
    local d = MAZ[n]
    local filas = d.mapa
    d.salas, d.con, d.lista = {}, {}, {}
    d.h = (#filas + 1) / 2
    d.w = (#filas[1] + 1) / 2
    d.gate = d.item and GATE_DE_ITEM[d.item] or nil
    local function agregar(ax, ay, ad, bx, by, bd, cc)
        local tipo = (cc == "-" or cc == "|") and "a" or cc
        if tipo == "G" then tipo = d.gate end
        local con = {id = #d.lista + 1, tipo = tipo, ax = ax, ay = ay, ad = ad, bx = bx, by = by, bd = bd}
        d.lista[#d.lista + 1] = con
        d.con[ax .. "," .. ay .. "," .. ad] = con
        d.con[bx .. "," .. by .. "," .. bd] = con
    end
    for ry = 0, d.h - 1 do
        local f = filas[ry * 2 + 1]
        d.salas[ry] = {}
        for rx = 0, d.w - 1 do
            local ch = f:sub(rx * 2 + 1, rx * 2 + 1)
            if ch ~= " " and ch ~= "" then
                d.salas[ry][rx] = ch
                if ch == "E" then d.ex, d.ey = rx, ry end
                if ch == "J" then d.jx, d.jy = rx, ry end
            end
            if rx < d.w - 1 then
                local cc = f:sub(rx * 2 + 2, rx * 2 + 2)
                if cc ~= " " then agregar(rx, ry, "e", rx + 1, ry, "o", cc) end
            end
        end
        if ry < d.h - 1 then
            local fc = filas[ry * 2 + 2]
            for rx = 0, d.w - 1 do
                local cc = fc:sub(rx * 2 + 1, rx * 2 + 1)
                if cc ~= " " and cc ~= "" then agregar(rx, ry, "s", rx, ry + 1, "n", cc) end
            end
        end
    end
end

local PUERTA_POS = {s = {{10, 17}, {11, 17}}, n = {{10, 1}, {11, 1}}, o = {{1, 8}, {1, 9}, {1, 10}}, e = {{20, 8}, {20, 9}, {20, 10}}}
local SW_POS = {o = {4, 1}, e = {17, 1}, n = {1, 4}, s = {20, 14}}
local PLANTILLAS = {
    [0] = {},
    {{6, 5, 2, 2, "B"}, {13, 5, 2, 2, "B"}, {6, 12, 2, 2, "B"}, {13, 12, 2, 2, "B"}},
    {{5, 5, 1, 1, "B"}, {8, 5, 1, 1, "B"}, {13, 5, 1, 1, "B"}, {16, 5, 1, 1, "B"}, {5, 13, 1, 1, "B"}, {8, 13, 1, 1, "B"}, {13, 13, 1, 1, "B"}, {16, 13, 1, 1, "B"}},
    {{5, 5, 3, 2, "W"}, {14, 5, 3, 2, "W"}, {5, 12, 3, 2, "W"}, {14, 12, 3, 2, "W"}},
    {{6, 5, 1, 2, "S"}, {15, 5, 1, 2, "S"}, {6, 12, 1, 2, "S"}, {15, 12, 1, 2, "S"}},
    {{5, 5, 2, 1, "B"}, {5, 6, 1, 1, "B"}, {15, 5, 2, 1, "B"}, {16, 6, 1, 1, "B"}, {5, 13, 2, 1, "B"}, {5, 12, 1, 1, "B"}, {15, 13, 2, 1, "B"}, {16, 12, 1, 1, "B"}},
    {{5, 5, 4, 1, "B"}, {13, 5, 4, 1, "B"}, {5, 13, 4, 1, "B"}, {13, 13, 4, 1, "B"}},
    {{8, 6, 1, 1, "S"}, {13, 6, 1, 1, "S"}, {8, 12, 1, 1, "S"}, {13, 12, 1, 1, "S"}, {5, 9, 1, 1, "B"}, {16, 9, 1, 1, "B"}},
}

function Maz.clave(rx, ry) return rx * 10 + ry end   -- numero: no crea textos
function Maz.limpia(n, rx, ry)
    local d = MAZ[n]
    if d.salas[ry][rx] == "J" then return flag("j" .. n) end
    return G.limpias[Maz.clave(rx, ry)]
end

-- genera los cuadros de una sala; conn: cuadro -> puerta (para llaves, candados e interruptores)
function Maz.generar(n, rx, ry)
    local d = MAZ[n]
    local code = d.salas[ry][rx]
    local t, conn = {}, {}
    for i = 1, COLS * FILAS do t[i] = "." end
    local function set(c, r, ch) t[I(c, r)] = ch end
    for c = 1, COLS do set(c, 1, "#"); set(c, FILAS, "#") end
    for r = 1, FILAS do set(1, r, "#"); set(COLS, r, "#") end
    -- plantilla de bloques
    local tpl = (n * 7 + rx * 3 + ry * 5) % 8
    if code == "J" or code == "E" or code == "I" then tpl = 0 end
    if code == "J" and d.jefe == "calamar" then
        for r = 2, 5 do for c = 2, COLS - 1 do set(c, r, "W") end end
    end
    for _, b in ipairs(PLANTILLAS[tpl]) do
        for r = b[2], b[2] + b[4] - 1 do for c = b[1], b[1] + b[3] - 1 do set(c, r, b[5]) end end
    end
    local limpia = Maz.limpia(n, rx, ry)
    for di = 1, 4 do
        local dir = NUM_DIR[di]
        local con = d.con[rx .. "," .. ry .. "," .. dir]
        if con then
            local tipo = con.tipo
            local ch
            local abierto = flag("p" .. n .. "_" .. con.id)
            if tipo == "a" then ch = "d"
            elseif tipo == "L" then ch = abierto and "d" or "l"
            elseif tipo == "c" then ch = limpia and "d" or "r"
            elseif tipo == "W" or tipo == "g" then
                ch = "d"
                local c0, r0, c1, r1
                if dir == "n" then c0, r0, c1, r1 = 8, 2, 13, 3 elseif dir == "s" then c0, r0, c1, r1 = 8, 15, 13, 16
                elseif dir == "o" then c0, r0, c1, r1 = 2, 6, 3, 12 else c0, r0, c1, r1 = 18, 6, 19, 12 end
                for r = r0, r1 do for c = c0, c1 do set(c, r, tipo) end end
            elseif tipo == "o" or tipo == "k" then
                ch = abierto and "d" or "p"
                local sp = SW_POS[dir]
                set(sp[1], sp[2], abierto and ((tipo == "o") and "O" or "K") or tipo)
                conn[I(sp[1], sp[2])] = con.id
            else
                ch = abierto and "d" or tipo
            end
            if code == "J" and not limpia then ch = "r" end
            for _, p in ipairs(PUERTA_POS[dir]) do set(p[1], p[2], ch); conn[I(p[1], p[2])] = con.id end
        elseif code == "E" and dir == "s" then
            for _, p in ipairs(PUERTA_POS.s) do set(p[1], p[2], "d") end
        end
    end
    return t, conn
end

local TSET_MAZ = {}
function Maz.tset(n)
    if not TSET_MAZ[n] then
        local p = "d" .. (MAZ[n].pal or n) .. "_"   -- (antes "d" .. n): la torre usa la paleta 11
        TSET_MAZ[n] = {["#"] = p .. "muro", B = p .. "bloque", S = p .. "estatua", d = p .. "puerta", l = "t_llave", r = "t_dreja",
            W = "t_agua", g = "t_grieta", b = "t_rajada", q = "t_seco", i = "t_hielo", z = "t_zarza", p = "t_reja",
            o = "t_ojo", O = "t_ojo2", k = "t_cristal", K = "t_cristal2"}
    end
    return TSET_MAZ[n]
end

-- ------------------------------------------------------------------ cuevas
function Area.generarCueva()
    local t = {}
    for i = 1, COLS * FILAS do t[i] = "." end
    for c = 1, COLS do t[I(c, 1)] = "#"; t[I(c, FILAS)] = "#" end
    for r = 1, FILAS do t[I(1, r)] = "#"; t[I(COLS, r)] = "#" end
    t[I(10, FILAS)] = "d"; t[I(11, FILAS)] = "d"
    t[I(10, 5)] = "n"; t[I(11, 5)] = "n"
    t[I(5, 1)] = "K"; t[I(16, 1)] = "K"
    for r = 2, 3 do t[I(3, r)] = "S"; t[I(18, r)] = "S" end
    return t
end

-- ------------------------------------------------------------------ hornear: dibujar los cuadros una vez en un canvas
local cvA, cvB
function Area.hornear(cv)
    local a = G.area
    local prev = lg.getCanvas()
    lg.setCanvas(cv)
    lg.clear(0, 0, 0, 1)
    lg.setColor(1, 1, 1, 1)
    local ts, piso, piso2 = a.ts, Q[a.piso], Q[a.piso2]
    local t = a.t
    for r = 1, FILAS do for c = 1, COLS do
        local ch = t[(r - 1) * COLS + c]
        local x, y = (c - 1) * TS, (r - 1) * TS
        -- lg.draw(ATLAS, (ch == "2") and piso2 or piso, x, y)   (antes)
        lg.draw(ATLAS, V3.TEX and V3.TEX.piso(a, ch, c, r, piso, piso2) or ((ch == "2") and piso2 or piso), x, y)   -- (texturas) cada cuadro con su dibujo (semilla fija)
        local s = ts[ch]
        if s then lg.draw(ATLAS, Q[s], x, y) end
    end end
    for _, f in ipairs(a.fach) do lg.draw(ATLAS, Q["fach" .. f.n], (f.c - 1) * TS, (f.r - 1) * TS) end
    if a.tipo ~= "mundo" then
        lg.setColor(0, 0, 0, 0.28)
        rect(TS, TS, PW - 2 * TS, 3); rect(TS, TS + 3, 3, PH - 2 * TS - 3)
        lg.setColor(0, 0, 0, 0.12)
        rect(TS, TS + 3, PW - 2 * TS, 2)
    else
        -- sombrita bajo arboles y rocas
        lg.setColor(0, 0, 0, 0.16)
        for r = 1, FILAS - 1 do for c = 1, COLS do
            local ch = t[(r - 1) * COLS + c]
            if (ch == "#" or ch == "T") and PISABLE[t[r * COLS + c]] then rect((c - 1) * TS + 1, r * TS, TS - 2, 2) end
        end end
    end
    lg.setColor(1, 1, 1, 1)
    lg.setCanvas(prev)
end

-- arma el area actual segun G.lugar y la hornea en el canvas indicado
function Area.armar(cv)
    local a = G.area
    if a.tipo == "mundo" then
        a.t, a.fach = Mundo.generar(a.sx, a.sy)
        a.conn = {}
        a.reg = MUNDO[a.sy][a.sx].reg
        a.ts = Mundo.tset(a.reg)
        a.piso, a.piso2 = a.reg .. "_suelo", a.reg .. "_suelo2"
    elseif a.tipo == "maz" then
        a.t, a.conn = Maz.generar(a.n, a.rx, a.ry)
        a.fach = {}
        a.ts = Maz.tset(a.n)
        a.piso = "d" .. (MAZ[a.n].pal or a.n) .. "_suelo"; a.piso2 = a.piso
    else
        a.t = Area.generarCueva()
        a.conn, a.fach = {}, {}
        a.ts = Maz.tset(10)
        a.piso = "d10_suelo"; a.piso2 = a.piso
    end
    Area.hornear(cv or G.cv)
end
function Area.reconstruir() Area.armar(G.cv) end

-- romper/abrir un candado (cuadro c, r del area actual)
function Area.abrir(c, r, tipo)
    local a = G.area
    if a.tipo == "mundo" then
        local rs = MUNDO[a.sy][a.sx].rasgo
        if rs and rs.secreto and rs.c == c and rs.r == r then marcar("s" .. a.sx .. "_" .. a.sy)
        else marcar("g" .. a.sx .. "_" .. a.sy) end
    elseif a.tipo == "maz" then
        local id = a.conn[I(c, r)]
        if not id then return false end
        marcar("p" .. a.n .. "_" .. id)
    else
        return false
    end
    Snd.sonar(SFX.secreto)
    Part.estallido((c - 0.5) * TS, (r - 0.5) * TS, tipo == "i" and "i" or (tipo == "q" and "o" or "G"), 14)
    Area.reconstruir()
    Sav.guardar()
    return true
end


-- =====================================================================
-- PARTICULAS (piscina fija: nunca se crean tablas mientras juegas)
-- =====================================================================
local NPART = 160
Part.lista = {}
for i = 1, NPART do Part.lista[i] = {activo = false, x = 0, y = 0, vx = 0, vy = 0, t = 0, vida = 1, c = PAL.w, tam = 1, grav = 0} end
Part.sig = 1
function Part.nueva(x, y, vx, vy, vida, col, tam, grav)
    local p = Part.lista[Part.sig]
    Part.sig = Part.sig % NPART + 1
    p.activo = true; p.x = x; p.y = y; p.vx = vx; p.vy = vy; p.t = 0; p.vida = vida
    p.c = PAL[col] or PAL.w; p.tam = tam or 1; p.grav = grav or 0
end
function Part.estallido(x, y, col, n)
    for k = 1, n do
        local a = rnd() * pi * 2
        local v = 20 + rnd() * 50
        Part.nueva(x, y, cos(a) * v, sin(a) * v, 0.3 + rnd() * 0.4, col, (rnd() < 0.3) and 2 or 1, 40)
    end
end
function Part.actualizar(dt)
    local l = Part.lista
    for i = 1, NPART do
        local p = l[i]
        if p.activo then
            p.t = p.t + dt
            if p.t >= p.vida then p.activo = false
            else p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt; p.vy = p.vy + p.grav * dt end
        end
    end
end
function Part.dibujar(ox, oy)
    local l = Part.lista
    for i = 1, NPART do
        local p = l[i]
        if p.activo then
            local c = p.c
            lg.setColor(c[1], c[2], c[3], 1 - p.t / p.vida * 0.7)
            rect(floor(p.x) + ox, floor(p.y) + oy, p.tam, p.tam)
        end
    end
end

-- =====================================================================
-- PROYECTILES (piscina fija)
-- =====================================================================
local NPROJ = 64
Proj.lista = {}
for i = 1, NPROJ do Proj.lista[i] = {activo = false, tipo = "", x = 0, y = 0, vx = 0, vy = 0, t = 0, dist = 0, estado = 0, dano = 1, r = 0} end
G.lanzId = 0
function Proj.nuevo(tipo, x, y, vx, vy, amigo, dano, spr)
    for i = 1, NPROJ do
        local p = Proj.lista[i]
        if not p.activo then
            p.activo = true; p.tipo = tipo; p.x = x; p.y = y; p.vx = vx; p.vy = vy; p.amigo = amigo; p.dano = dano or 1
            p.t = 0; p.dist = 0; p.estado = 0; p.carga = nil; p.r = 0; p.pego = false; p.spr = spr
            G.lanzId = G.lanzId + 1; p.lanz = G.lanzId
            return p
        end
    end
    return nil
end
function Proj.cuenta(tipo)
    local n = 0
    for i = 1, NPROJ do local p = Proj.lista[i]; if p.activo and p.tipo == tipo then n = n + 1 end end
    return n
end
function Proj.limpiar() for i = 1, NPROJ do Proj.lista[i].activo = false; Proj.lista[i].carga = nil end end
local function fuera(p) return p.x < -10 or p.x > PW + 10 or p.y < -10 or p.y > PH + 10 end
local function chispa(p) Part.estallido(p.x, p.y, "Y", 4) end

-- golpe de algo amigo contra enemigos y jefe
function Proj.golpea(x, y, rad, dano, fuente, ax, ay)
    local l = Ene.lista
    for i = 1, #l do
        local e = l[i]
        if not e.muerto and not e.oculto and choca(x - rad, y - rad, rad * 2, rad * 2, e.x, e.y, e.w, e.h) then
            if Ene.herir(e, dano, fuente, ax, ay) then return true end
        end
    end
    if G.jefe and Jefe.golpe(x - rad, y - rad, rad * 2, rad * 2, dano, fuente) then return true end
    return false
end

local PF = {}
function PF.flecha(p, dt)
    p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt
    local ch = Area.tileEn(p.x, p.y)
    if ch == "o" then Area.activarEn(p.x, p.y); p.activo = false; return end
    if not Area.pasa(ch, "bala") or fuera(p) then chispa(p); p.activo = false; return end
    if Proj.golpea(p.x, p.y, 3, p.dano, "flecha", p.vx, p.vy) then p.activo = false end
end
function PF.bumeran(p, dt)
    if p.estado == 0 then
        p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt
        p.dist = p.dist + 150 * dt
        local ch = Area.tileEn(p.x, p.y)
        if ch == "k" then Area.activarEn(p.x, p.y); p.estado = 1
        elseif not Area.pasa(ch, "bala") then chispa(p); p.estado = 1 end
        if p.dist >= 84 then p.estado = 1 end
    else
        local dx, dy = P.x + 4 - p.x, P.y + 4 - p.y
        local d = sqrt(dx * dx + dy * dy)
        if d < 7 then
            p.activo = false
            if p.carga then local c = p.carga; p.carga = nil; c.llevado = false; Pick.tomar(c) end
            return
        end
        p.x = p.x + dx / d * 175 * dt; p.y = p.y + dy / d * 175 * dt
    end
    -- aturdir enemigos
    local l = Ene.lista
    for i = 1, #l do
        local e = l[i]
        if not e.muerto and not e.oculto and e.ultBum ~= p.lanz and choca(p.x - 4, p.y - 4, 8, 8, e.x, e.y, e.w, e.h) then
            e.ultBum = p.lanz
            e.aturdido = 2.2
            if (e.tipo == "baba" or e.tipo == "murc") and not e.mini then Ene.herir(e, 1, "bumeran", p.vx, p.vy) end
            p.estado = 1
        end
    end
    if G.jefe and p.estado == 0 and Jefe.golpe(p.x - 4, p.y - 4, 8, 8, 0, "bumeran") then p.estado = 1 end
    -- traer cosas
    if not p.carga then
        local pk = Pick.lista
        for i = 1, #pk do
            local k = pk[i]
            if not k.tomado and not k.fijo and choca(p.x - 4, p.y - 4, 8, 8, k.x - 4, k.y - 4, 8, 8) then p.carga = k; k.llevado = true; p.estado = 1; break end
        end
    end
    if p.carga then p.carga.x = p.x; p.carga.y = p.y end
end
function PF.fuego(p, dt)
    if p.estado == 0 then
        p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt
        p.dist = p.dist + 90 * dt
        local ch = Area.tileEn(p.x, p.y)
        if ch == "q" then Area.abrirEn(p.x, p.y, "q"); p.estado = 1; p.t = 0
        elseif not Area.pasa(ch, "bala") then p.x = p.x - p.vx * dt * 2; p.y = p.y - p.vy * dt * 2; p.estado = 1; p.t = 0 end
        if p.dist >= 36 then p.estado = 1; p.t = 0 end
    else
        if p.t > 1.1 then p.activo = false; return end
        for k = 1, 4 do
            if Area.tileEn(p.x + DX[k] * 7, p.y + DY[k] * 7) == "q" then Area.abrirEn(p.x + DX[k] * 7, p.y + DY[k] * 7, "q"); break end
        end
    end
    Proj.golpea(p.x, p.y, 4, 2, "fuego", p.vx, p.vy)
    if rnd() < 0.35 then Part.nueva(p.x + rnd() * 6 - 3, p.y - 2, 0, -18, 0.4, (rnd() < 0.5) and "o" or "y", 1, -10) end
end
function PF.magia(p, dt)
    p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt
    local ch = Area.tileEn(p.x, p.y)
    if ch == "i" then Area.abrirEn(p.x, p.y, "i"); p.activo = false; return end
    if not Area.pasa(ch, "bala") or fuera(p) then Part.estallido(p.x, p.y, "p", 6); p.activo = false; return end
    if Proj.golpea(p.x, p.y, 3, 3, "magia", p.vx, p.vy) then Part.estallido(p.x, p.y, "c", 6); p.activo = false end
    if rnd() < 0.5 then Part.nueva(p.x, p.y, 0, 0, 0.25, "c", 1, 0) end
end
-- (2.0) RAYO DE ESPADA: sale de la espada cuando tus corazones estan llenos
function PF.rayoesp(p, dt)
    p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt
    local ch = Area.tileEn(p.x, p.y)
    if not Area.pasa(ch, "bala") or fuera(p) or p.t > 0.8 then Part.estallido(p.x, p.y, "Y", 5); p.activo = false; return end
    if Proj.golpea(p.x, p.y, 3, p.dano, "espada", p.vx, p.vy) then Part.estallido(p.x, p.y, "y", 6); p.activo = false; return end
    if rnd() < 0.4 then Part.nueva(p.x, p.y, 0, 0, 0.2, "Y", 1, 0) end
end
function PF.bomba(p, dt)
    if p.t >= 1.4 then p.activo = false; Proj.explotar(p.x, p.y) end
end
function PF.explosion(p, dt) if p.t > 0.35 then p.activo = false end end
-- disparos enemigos
local function pegaJug(p, rad)
    if Jug.toca(p.x - rad, p.y - rad, rad * 2, rad * 2) then Jug.danar(p.dano, p.x, p.y); return true end
    return false
end
function PF.bala(p, dt)
    p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt
    if not Area.pasa(Area.tileEn(p.x, p.y), "bala") or fuera(p) then p.activo = false; return end
    if pegaJug(p, 2) then p.activo = false end
end
function PF.orbe(p, dt)
    p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt
    if fuera(p) then p.activo = false; return end
    if pegaJug(p, 3) then p.activo = false end
end
function PF.llama(p, dt)
    if p.t > 1.4 then p.activo = false; return end
    pegaJug(p, 3)
end
function PF.onda(p, dt)
    p.r = p.t * 66
    if p.r > (p.max or 46) then p.activo = false; return end
    if not p.pego then
        local dx, dy = P.x + 4 - p.x, P.y + 4 - p.y
        if abs(sqrt(dx * dx + dy * dy) - p.r) < 5 then p.pego = true; Jug.danar(p.dano, p.x, p.y) end
    end
end
function Proj.actualizar(dt)
    local l = Proj.lista
    for i = 1, NPROJ do
        local p = l[i]
        if p.activo then p.t = p.t + dt; PF[p.tipo](p, dt) end
    end
end
function Proj.explotar(x, y)
    Snd.sonar(SFX.bomba)
    G.temblor = 0.3
    Part.estallido(x, y, "o", 16); Part.estallido(x, y, "y", 10); Part.estallido(x, y, "K", 10)
    Proj.nuevo("explosion", x, y, 0, 0, true, 0)
    local l = Ene.lista
    for i = 1, #l do
        local e = l[i]
        local ex, ey = e.x + e.w / 2, e.y + e.h / 2
        if not e.muerto and (ex - x) ^ 2 + (ey - y) ^ 2 < 26 * 26 then Ene.herir(e, 4, "bomba", ex - x, ey - y) end
    end
    if G.jefe then Jefe.golpe(x - 20, y - 20, 40, 40, 3, "bomba") end
    local c0, r0 = floor(x / TS) + 1, floor(y / TS) + 1
    for r = r0 - 2, r0 + 2 do for c = c0 - 2, c0 + 2 do
        if c >= 1 and c <= COLS and r >= 1 and r <= FILAS and Area.tile(c, r) == "b" then
            local tx, ty = (c - 0.5) * TS, (r - 0.5) * TS
            if (tx - x) ^ 2 + (ty - y) ^ 2 < 24 * 24 then Area.abrir(c, r, "b"); return end
        end
    end end
end
function Area.abrirEn(x, y, tipo) return Area.abrir(floor(x / TS) + 1, floor(y / TS) + 1, tipo) end
function Area.activarEn(x, y)
    local c, r = floor(x / TS) + 1, floor(y / TS) + 1
    if c < 1 then c = 1 elseif c > COLS then c = COLS end
    if r < 1 then r = 1 elseif r > FILAS then r = FILAS end
    return Area.abrir(c, r, Area.tile(c, r))
end

function Proj.dibujar(ox, oy)
    local l = Proj.lista
    lg.setColor(1, 1, 1, 1)
    for i = 1, NPROJ do
        local p = l[i]
        if p.activo then
            local tp = p.tipo
            if tp == "flecha" then
                local id = (p.vx > 0 and "flecha_de") or (p.vx < 0 and "flecha_iz") or (p.vy < 0 and "flecha_ar") or "flecha_ab"
                sprC(id, p.x + ox, p.y + oy)
            elseif tp == "bumeran" then sprC((floor(p.t * 12) % 2 == 0) and "bum1" or "bum2", p.x + ox, p.y + oy)
            elseif tp == "fuego" or tp == "llama" then sprC((floor(p.t * 10) % 2 == 0) and "fuego1" or "fuego2", p.x + ox, p.y + oy)
            elseif tp == "magia" then sprC("magia", p.x + ox, p.y + oy)
            elseif tp == "rayoesp" then sprC("chispa", p.x + ox, p.y + oy, false, (floor(p.t * 16) % 2 == 0) and 3 or 2)   -- (2.0)
            elseif tp == "bomba" then
                sprC((p.t > 0.9 and floor(p.t * 12) % 2 == 0) and "bomba2" or "bomba1", p.x + ox, p.y + oy)
            elseif tp == "explosion" then
                local s = 1 + p.t * 9
                lg.setColor(1, 1, 1, 1 - p.t * 2)
                sprC("orbeR", p.x + ox, p.y + oy, false, s)
                lg.setColor(1, 1, 1, 1)
            elseif tp == "bala" then sprC("bala", p.x + ox, p.y + oy)
            elseif tp == "orbe" then sprC(p.spr or "orbeP", p.x + ox, p.y + oy)
            elseif tp == "onda" then
                for k = 0, 15 do
                    local a = k / 16 * pi * 2
                    color("G"); rect(floor(p.x + cos(a) * p.r) + ox - 1, floor(p.y + sin(a) * p.r) + oy - 1, 3, 2)
                end
                lg.setColor(1, 1, 1, 1)
            end
        end
    end
end

-- =====================================================================
-- COSAS PARA RECOGER (gemas, corazones, llaves, cofres, estrellas)
-- =====================================================================
Pick.lista = {}
function Pick.nuevo(tipo, x, y, vida)
    local k = {tipo = tipo, x = x, y = y, t = 0, vida = vida}
    if tipo == "cofre" or tipo == "estrella" or tipo == "contenedor" then k.fijo = true end
    Pick.lista[#Pick.lista + 1] = k
    return k
end
function Pick.limpiar() for i = #Pick.lista, 1, -1 do Pick.lista[i] = nil end end
local PK_SPR = {gema = "gema", gemaAzul = "gemaAzul", gemaRoja = "gemaRoja", corazon = "cor_lleno", bombas = "i_bombas", flechas = "i_flecha",
    llave = "i_llave", contenedor = "contenedor", pieza = "pieza", estrella = "estrella", superchispa = "v2_super"}   -- (2.0) + SUPER CHISPA
V2.GEMAS = {gema = true, gemaAzul = true, gemaRoja = true}
function Pick.actualizar(dt)
    local l = Pick.lista
    for i = #l, 1, -1 do
        local k = l[i]
        k.t = k.t + dt
        if V2.iman and V2.GEMAS[k.tipo] and not k.llevado and not k.tomado then   -- (2.0) IMAN DE GEMAS
            local dx, dy = P.x + 4 - k.x, P.y + 4 - k.y
            local d2 = dx * dx + dy * dy
            if d2 < 45 * 45 and d2 > 1 then local d = sqrt(d2); k.x = k.x + dx / d * 95 * dt; k.y = k.y + dy / d * 95 * dt end
        end
        if k.tomado or (k.vida and k.t > k.vida and not k.llevado) then table.remove(l, i)
        elseif not k.llevado and not k.abierto and k.t > 0.25 and Jug.toca(k.x - 5, k.y - 5, 10, 10) then Pick.tomar(k) end
    end
end
function Pick.tomar(k)
    if k.tomado or k.abierto then return end
    local t = k.tipo
    if t == "cofre" then
        k.abierto = true
        if k.flag then marcar(k.flag) end
        Jug.recibir(k.contenido)
        return
    end
    k.tomado = true
    if t == "gema" then Jug.sumarGemas(1)
    elseif t == "gemaAzul" then Jug.sumarGemas(5)
    elseif t == "gemaRoja" then Jug.sumarGemas(20)
    elseif t == "corazon" then save.vida = min(save.corMax, save.vida + 2); Snd.sonar(SFX.corazon)
    elseif t == "bombas" then save.bombas = min(save.maxBombas, save.bombas + 4); Snd.sonar(SFX.gema)
    elseif t == "flechas" then save.flechas = min(save.maxFlechas, save.flechas + 5); Snd.sonar(SFX.gema)
    elseif t == "llave" then
        local n = G.area.n or 0
        if n > 0 then save.llaves[n] = min(9, save.llaves[n] + 1) end
        if k.flag then marcar(k.flag) end
        Snd.sonar(SFX.llave)
        UI.pistaUnaVez("llave", "UNA LLAVE PEQUENA! ABRE UNA PUERTA CON CANDADO", 3)
        Sav.guardar()
    elseif t == "contenedor" then
        if k.flag then marcar(k.flag) end
        save.corMax = min(32, save.corMax + 2); save.vida = save.corMax
        UI.celebrar("contenedor", "CONTENEDOR DE CORAZON", "TIENES UN CORAZON MAS!")
        Sav.guardar()
    elseif t == "pieza" then Jug.pieza(k.flag)
    elseif t == "estrella" then Jug.estrella(G.area.n)
    elseif t == "superchispa" then   -- (2.0) SUPER CHISPA: 8 segundos invencible, rapido y los enemigos que tocas reciben golpe
        V2.super = 8
        Snd.sonar(SFX.secreto)
        UI.pista("SUPER CHISPA! ERES INVENCIBLE UN RATO", 2.5)
    end
end
function Pick.dibujar(ox, oy)
    local l = Pick.lista
    for i = 1, #l do
        local k = l[i]
        if not k.tomado then
            local parpadea = k.vida and (k.vida - k.t < 2) and floor(k.t * 10) % 2 == 0
            if not parpadea then
                lg.setColor(1, 1, 1, 1)
                if k.tipo == "cofre" then sprC(k.abierto and "cofreA" or "cofre", k.x + ox, k.y + oy)
                else
                    -- local bob = (k.tipo == "estrella" or k.tipo == "contenedor" or k.tipo == "llave") and floor(sin(k.t * 4) * 2) or 0   (antes)
            local bob = (k.tipo == "estrella" or k.tipo == "contenedor" or k.tipo == "llave" or k.tipo == "superchispa") and floor(sin(k.t * 4) * 2) or 0   -- (2.0)
                    sprC(PK_SPR[k.tipo], k.x + ox, k.y + oy + bob)
                    if k.tipo == "estrella" and floor(k.t * 6) % 3 == 0 then sprC("chispa", k.x + ox + 6, k.y + oy - 5 + bob) end
                end
            end
        end
    end
end

-- =====================================================================
-- MAXI (el jugador)
-- =====================================================================
G.yaPista = {}
function Jug.toca(x, y, w, h) return choca(x, y, w, h, P.x + 1, P.y + 1, P.w - 2, P.h - 2) end
function Jug.estrellas()
    if not save then return 0 end
    local n = 0
    for i = 1, 8 do if save.f["e" .. i] then n = n + 1 end end
    return n
end
function Jug.sumarGemas(n)
    save.gemas = min(999, save.gemas + n)
    Snd.sonar(SFX.gema)
end
function Jug.tiene(id)
    if id == "pocion" then return save.pociones > 0 end
    return save.it[id] == true
end
function Jug.mover(dx, dy)
    local movio = false
    if dx ~= 0 then
        local nx = P.x + dx
        if Area.libre(nx, P.y, P.w, P.h, "jug") then P.x = nx; movio = true
        elseif dy == 0 then
            for k = 1, 5 do
                if Area.libre(nx, P.y - k, P.w, P.h, "jug") and Area.libre(P.x, P.y - 1, P.w, P.h, "jug") then P.y = P.y - min(1, abs(dx) + 0.4); break end
                if Area.libre(nx, P.y + k, P.w, P.h, "jug") and Area.libre(P.x, P.y + 1, P.w, P.h, "jug") then P.y = P.y + min(1, abs(dx) + 0.4); break end
            end
        end
    end
    if dy ~= 0 then
        local ny = P.y + dy
        if Area.libre(P.x, ny, P.w, P.h, "jug") then P.y = ny; movio = true
        elseif dx == 0 then
            for k = 1, 5 do
                if Area.libre(P.x - k, ny, P.w, P.h, "jug") and Area.libre(P.x - 1, P.y, P.w, P.h, "jug") then P.x = P.x - min(1, abs(dy) + 0.4); break end
                if Area.libre(P.x + k, ny, P.w, P.h, "jug") and Area.libre(P.x + 1, P.y, P.w, P.h, "jug") then P.x = P.x + min(1, abs(dy) + 0.4); break end
            end
        end
    end
    return movio
end

-- caja de la espada segun la direccion
local ESPADA_BOX = {{1, 6, 6, 13}, {1, -11, 6, 13}, {-11, 1, 13, 6}, {6, 1, 13, 6}}
function Jug.cajaEspada()
    if P.giro > 0 then return P.x - 12, P.y - 12, 32, 32 end
    local b = ESPADA_BOX[P.dir]
    return P.x + b[1], P.y + b[2], b[3], b[4]
end
function Jug.atacar()
    if P.atk > 0 or P.giro > 0 or P.kbt > 0 then return end
    P.atk = 0.24
    P.carga = 0
    P.swing = (P.swing or 0) + 1
    G.cuentaAtaques = (G.cuentaAtaques or 0) + 1
    Snd.sonar(SFX.espada)
    Jug.golpeEspada()
    -- (2.0) RAYO DE ESPADA (mejora de la tienda): con los corazones llenos la espada lanza un rayo
    if flag("v2rayo") and save.vida >= save.corMax and Proj.cuenta("rayoesp") == 0 then
        local dx, dy = DX[P.dir], DY[P.dir]
        Proj.nuevo("rayoesp", P.x + 4 + dx * 8, P.y + 4 + dy * 8, dx * 170, dy * 170, true, save.it.espada2 and 2 or 1)
        Snd.sonar(SFX.magia)
    end
end
function Jug.golpeEspada()
    local x, y, w, h = Jug.cajaEspada()
    local giro = P.giro > 0
    -- local dano = (save.it.espada2 and 2 or 1) * (giro and 2 or 1)   (antes)
    -- local dano = ((save.it.espada2 and 2 or 1) + (flag("v3espadaDD") and 1 or 0)) * (giro and 2 or 1)   -- (3.0) ESPADA DOOMSDAY pega +1   (antes)
    local dano = ((save.it.espada2 and 2 or 1) + (flag("v3espadaDD") and 1 or 0) + V3.V4.espadaExtra()) * (giro and 2 or 1)   -- (4.0) + la espada de la FORJA
    local fuente = giro and "giro" or "espada"
    local ax, ay = DX[P.dir], DY[P.dir]
    local l = Ene.lista
    for i = 1, #l do
        local e = l[i]
        if not e.muerto and not e.oculto and e.ultGolpe ~= P.swing and choca(x, y, w, h, e.x, e.y, e.w, e.h) then
            e.ultGolpe = P.swing
            if giro then ax, ay = e.x + e.w / 2 - P.x - 4, e.y + e.h / 2 - P.y - 4 end
            Ene.herir(e, dano, fuente, ax, ay)
        end
    end
    if G.jefe and G.jefeGolpe ~= P.swing and Jefe.golpe(x, y, w, h, dano, fuente) then G.jefeGolpe = P.swing end
    -- cuadros que toca la espada
    local cx, cy = x + w / 2, y + h / 2
    local c, r = floor(cx / TS) + 1, floor(cy / TS) + 1
    local ch = Area.tile(c, r)
    if ch == "z" then
        if save.it.espada2 then Area.abrir(c, r, "z") elseif G.ultTink ~= P.swing then G.ultTink = P.swing; Snd.sonar(SFX.tink); UI.pista(GATES.z.sin, 2.5) end
    elseif ch == "," and G.area.tipo == "mundo" and G.ultPasto ~= P.swing then
        G.ultPasto = P.swing
        G.area.t[(r - 1) * COLS + c] = "."
        G.pastoCortado = true
        Part.estallido(cx, cy, "l", 5)
        if rnd() < 0.12 then Pick.nuevo((rnd() < 0.5) and "corazon" or "gema", (c - 0.5) * TS, (r - 0.5) * TS, 7) end
    elseif (ch == "o" or ch == "k" or ch == "i" or ch == "b") and G.ultTink ~= P.swing then
        G.ultTink = P.swing
        Snd.sonar(SFX.tink)
        local gt = GATES[ch]
        UI.pista(Jug.tiene(gt.item) and (gt.con or gt.sin) or gt.sin, 2.5)
    end
end
function Jug.usar()
    local id = save.eq
    if not id or not Jug.tiene(id) then
        UI.pista("NO TIENES OBJETO EN B. ELIGE UNO CON START", 2.5)
        return
    end
    local cx, cy = P.x + 4, P.y + 4
    local dx, dy = DX[P.dir], DY[P.dir]
    if id == "bumeran" then
        if Proj.cuenta("bumeran") == 0 then Proj.nuevo("bumeran", cx + dx * 6, cy + dy * 6, dx * 150, dy * 150, true, 0); Snd.sonar(SFX.bumeran) end
    elseif id == "bombas" then
        if save.bombas <= 0 then UI.pista("NO TIENES BOMBAS. COMPRALAS EN UNA TIENDA", 2.5); Snd.sonar(SFX.no)
        elseif Proj.cuenta("bomba") < 2 then
            save.bombas = save.bombas - 1
            Proj.nuevo("bomba", cx + dx * 9, cy + dy * 9, 0, 0, true, 0)
            Snd.sonar(SFX.menu)
        end
    elseif id == "arco" then
        if save.flechas <= 0 then UI.pista("NO TIENES FLECHAS. COMPRALAS EN UNA TIENDA", 2.5); Snd.sonar(SFX.no)
        elseif Proj.cuenta("flecha") < 2 then
            save.flechas = save.flechas - 1
            Proj.nuevo("flecha", cx + dx * 6, cy + dy * 6, dx * 190, dy * 190, true, 2)
            Snd.sonar(SFX.flecha)
        end
    elseif id == "linterna" then
        if Proj.cuenta("fuego") == 0 then Proj.nuevo("fuego", cx + dx * 6, cy + dy * 6, dx * 90, dy * 90, true, 2); Snd.sonar(SFX.fuego) end
    elseif id == "varita" then
        if Proj.cuenta("magia") == 0 then Proj.nuevo("magia", cx + dx * 6, cy + dy * 6, dx * 160, dy * 160, true, 3); Snd.sonar(SFX.magia) end
    elseif id == "pocion" then
        if save.vida >= save.corMax then UI.pista("TUS CORAZONES YA ESTAN LLENOS", 2)
        else save.pociones = save.pociones - 1; save.vida = save.corMax; Snd.sonar(SFX.corazon); UI.pista("GLUP! CORAZONES LLENOS", 2) end
        if not Jug.tiene("pocion") then Jug.ciclar(1) end
    end
end
function Jug.ciclar(paso)
    local idx = 1
    for i, id in ipairs(ORDEN_B) do if id == save.eq then idx = i end end
    for k = 1, #ORDEN_B do
        idx = (idx - 1 + paso) % #ORDEN_B + 1
        if Jug.tiene(ORDEN_B[idx]) then
            if save.eq ~= ORDEN_B[idx] then Snd.sonar(SFX.menu) end
            save.eq = ORDEN_B[idx]
            return
        end
    end
end

function Jug.actualizar(dt)
    local e = G.ent
    P.inv = max(0, P.inv - dt)
    if P.atk > 0 then
        P.atk = P.atk - dt
        if P.atk > 0.08 then Jug.golpeEspada() end
    end
    if P.giro > 0 then
        P.giro = P.giro - dt
        if P.giro > 0 then Jug.golpeEspada() end
    end
    if P.kbt > 0 then
        P.kbt = P.kbt - dt
        Jug.mover(P.kbx * dt, 0); Jug.mover(0, P.kby * dt)
        Jug.revisarBordes()
        return
    end
    -- carga del giro: mantener A
    if e.a and P.atk <= 0 and P.giro <= 0 then
        local antes = P.carga
        P.carga = P.carga + dt
        -- if antes < 0.6 and P.carga >= 0.6 then Snd.sonar(SFX.cargado) end   (antes)
        if antes < V3.giroT() and P.carga >= V3.giroT() then Snd.sonar(SFX.cargado) end   -- (3.0) GIRO RAPIDO
        if P.carga > 0.1 then Jug.golpeEspada() end
    elseif not e.a then
        -- if P.carga >= 0.6 then   (antes)
        if P.carga >= V3.giroT() then   -- (3.0) GIRO RAPIDO
            P.giro = 0.36; P.swing = (P.swing or 0) + 1
            if V3.LG then V3.LG.ganar("giro") end   -- (logros)
            Snd.sonar(SFX.giro)
            Jug.golpeEspada()
        end
        P.carga = 0
    end
    local vx, vy = 0, 0
    if e.izq then vx = vx - 1 end
    if e.der then vx = vx + 1 end
    if e.arriba then vy = vy - 1 end
    if e.abajo then vy = vy + 1 end
    if vx ~= 0 and vy ~= 0 then vx, vy = vx * 0.7071, vy * 0.7071 end
    -- local vel = 62   (antes)
    local vel = flag("v2botas") and 74 or 62   -- (2.0) BOTAS VELOCES
    if V2.super > 0 then vel = vel * 1.25 end   -- (2.0) SUPER CHISPA
    if flag("v3traje") then vel = vel * 1.1 end   -- (3.0) TRAJE DOOMSDAY
    vel = vel * V3.V4.velExtra()   -- (4.0) BOTAS DE COMETA de la FORJA
    if P.atk > 0.04 then vel = 0 elseif P.carga > 0.1 then vel = 38 end
    P.movio = false
    if vx ~= 0 or vy ~= 0 then
        local quiere
        if vx == 0 then quiere = (vy > 0) and 1 or 2
        elseif vy == 0 then quiere = (vx > 0) and 4 or 3
        else
            local h, v = (vx > 0) and 4 or 3, (vy > 0) and 1 or 2
            quiere = (P.dir == h or P.dir == v) and P.dir or h
        end
        if P.atk <= 0 and P.carga <= 0.1 and P.giro <= 0 then P.dir = quiere end
        if vel > 0 then
            P.anim = P.anim + dt
            P.movio = Jug.mover(vx * vel * dt, 0)
            P.movio = Jug.mover(0, vy * vel * dt) or P.movio
            if not P.movio then Jug.empujar(quiere) end
        end
    end
    Jug.revisarBordes()
    Jug.revisarPiso()
end
-- empujar contra algo: puertas con llave, puerta del castillo y pistas
function Jug.empujar(dir)
    local fx, fy = P.x + 4 + DX[dir] * 7, P.y + 4 + DY[dir] * 7
    local c, r = floor(fx / TS) + 1, floor(fy / TS) + 1
    local ch = Area.tile(c, r)
    local a = G.area
    if ch == "l" and a.tipo == "maz" then
        if save.llaves[a.n] > 0 then
            save.llaves[a.n] = save.llaves[a.n] - 1
            local id = a.conn[I(c, r)]
            if id then marcar("p" .. a.n .. "_" .. id) end
            Snd.sonar(SFX.puerta)
            Area.reconstruir()
            Sav.guardar()
        else
            UI.pista("PUERTA CON CANDADO. NECESITAS UNA LLAVE PEQUENA", 2)
        end
    elseif ch == "C" then
        local ar = G.area
        if ar and ar.tipo == "mundo" and ar.sx == 3 and ar.sy == 5 then UI.pista("LA TORRE DEL ECO SE ABRE CUANDO VENZAS AL REY SOMBRA", 2.5)
        else UI.pista("EL CASTILLO NECESITA LAS 8 ESTRELLAS. TIENES " .. Jug.estrellas(), 2.5) end
    elseif ch == "r" then
        UI.pista(G.jefe and "VENCE AL JEFE PARA ABRIR LAS PUERTAS" or "VENCE A TODOS LOS ENEMIGOS PARA ABRIR", 2)
    elseif GATES[ch] or ch == "p" then
        local gt = GATES[ch]
        if ch == "p" then
            local busca = (G.area.t[I(16, 1)] == "k" or Area.buscar("k")) and "k" or "o"
            gt = GATES[busca]
        end
        if ch == "W" or ch == "g" then UI.pista(gt.sin, 2)
        else UI.pista(Jug.tiene(gt.item) and (gt.con or gt.sin) or gt.sin, 2.5) end
    end
end
function Area.buscar(ch)
    local t = G.area.t
    for i = 1, COLS * FILAS do if t[i] == ch then return true end end
    return false
end
function Jug.revisarPiso()
    local cx, cy = P.x + 4, P.y + 4
    local ch = Area.tileEn(cx, cy)
    local a = G.area
    if a.tipo == "mundo" and not G.fade then
        if ch == "E" then Area.entrarCueva()
        elseif ch == "D" then
            local rs = MUNDO[a.sy][a.sx].rasgo
            if rs then Maz.entrar(rs.n) end
        end
    end
end
function Jug.revisarBordes()
    local cx, cy = P.x + 4, P.y + 4
    if cx < 0 then Area.salir("o") elseif cx > PW then Area.salir("e")
    elseif cy < 0 then Area.salir("n") elseif cy > PH then Area.salir("s") end
end

function Jug.danar(d, fx, fy)
    if P.inv > 0 or P.dios or G.celebra or G.scroll or G.fade or G.estado ~= "juego" then return end
    if V2.super > 0 then return end   -- (2.0) SUPER CHISPA: nada te hace dano
    if save.dif == 1 then d = max(1, ceil(d / 2)) end
    if save.it.escudo then d = max(1, floor(d / 2)) end   -- ESCUDO ECO
    save.vida = save.vida - d
    P.inv = 1.0
    local dx, dy = P.x + 4 - fx, P.y + 4 - fy
    local l = sqrt(dx * dx + dy * dy)
    if l > 0 then P.kbx, P.kby = dx / l * 130, dy / l * 130 else P.kbx, P.kby = 0, 0 end
    P.kbt = 0.14
    P.carga = 0
    Snd.sonar(SFX.dano)
    G.temblor = 0.15
    if save.vida <= 0 then Jug.caer()
    elseif save.vida <= 2 then UI.pistaUnaVez("pocos", "POCOS CORAZONES! BUSCA CORAZONES O USA UNA POCION", 3) end
end
function Jug.caer()
    if save.pociones > 0 then
        save.pociones = save.pociones - 1
        save.vida = save.corMax
        if save.eq == "pocion" and save.pociones == 0 then Jug.ciclar(1) end
        UI.celebrar("i_pocion", "LA POCION TE SALVO!", "TUS CORAZONES SE LLENARON")
        return
    end
    save.vida = 0
    save.muertes = save.muertes + 1
    G.estado = "gameover"
    G.menu.go = 1
    Snd.musica(nil)
    Snd.sonar(SFX.muere)
end
function Jug.revivir()
    save.vida = (save.dif == 1) and save.corMax or max(6, floor(save.corMax / 4) * 2)
    P.inv = 1.5
    G.estado = "juego"
    if save.pos.lugar == "maz" then Maz.entrar(save.pos.n, true)
    else Mundo.ir(save.pos.sx, save.pos.sy, save.pos.x, save.pos.y, 0, 0) end
    Sav.guardar()
end
function Jug.recibir(c)
    if not c then return end
    local tipo = c[1]
    if tipo == "item" then Jug.obtener(c[2])
    elseif tipo == "mapa" then marcar("m" .. G.area.n); UI.celebrar("i_mapa", "MAPA DE LA MAZMORRA", "MIRALO CON X: VES TODAS LAS SALAS")
    elseif tipo == "brujula" then marcar("b" .. G.area.n); UI.celebrar("i_brujula", "BRUJULA", "EN EL MAPA VERAS AL JEFE Y LOS COFRES")
    elseif tipo == "gemas" then Jug.sumarGemas(c[2]); UI.celebrar("gemaRoja", num(c[2]) .. " GEMAS", "PARA COMPRAR EN LAS TIENDAS")
    end
    Sav.guardar()
end
function Jug.obtener(id)
    save.it[id] = true
    if id == "bombas" then save.bombas = save.maxBombas end
    if id == "arco" then save.flechas = 20 end
    local it = ITEMS[id]
    if it.b and (not save.eq or not Jug.tiene(save.eq) or save.eq == "pocion") then save.eq = id end
    UI.celebrar(it.icono, it.nombre .. "!", it.uso, true)
    Sav.guardar()
end
function Jug.pieza(fl)
    if fl then marcar(fl) end
    save.piezas = save.piezas + 1
    if save.piezas >= 4 then
        save.piezas = save.piezas - 4
        save.corMax = min(32, save.corMax + 2)
        save.vida = save.corMax
        UI.celebrar("contenedor", "NUEVO CORAZON!", "JUNTASTE 4 PIEZAS DE CORAZON")
    else
        UI.celebrar("pieza", "PIEZA DE CORAZON", "LLEVAS " .. save.piezas .. " DE 4")
    end
    Sav.guardar()
end
function Jug.estrella(n)
    marcar("e" .. n)
    save.vida = save.corMax
    local cuantas = Jug.estrellas()
    UI.celebrar("estrella", "ESTRELLA DEL VALLE!", "LLEVAS " .. cuantas .. " DE 8", true, function() Maz.salir() end)
    Snd.sonar(SFX.estrella)
    Sav.guardar()
end

-- dibujo de Maxi
local MAXI_SPR = {{"maxi_ab1", "maxi_ab2"}, {"maxi_ar1", "maxi_ar2"}, {"maxi_ld1", "maxi_ld2"}, {"maxi_la1", "maxi_la2"}}
local ESP_SPR = {{"esp_ab", 1, 7}, {"esp_ar", 1, -10}, {"esp_iz", -9, 2}, {"esp_de", 7, 2}}
local ESP2_SPR = {"esp2_ab", "esp2_ar", "esp2_iz", "esp2_de"}
local GIRO_DIR = {1, 4, 2, 3}
function Jug.dibujar(ox, oy)
    local x, y = floor(P.x) + ox - 1, floor(P.y) + oy - 2
    if P.inv > 0 and floor(P.inv * 14) % 2 == 0 then return end
    lg.setColor(1, 1, 1, 1)
    local bajo = Area.tileEn(P.x + 4, P.y + 6)
    if bajo == "W" then spr("balsa_bajo", x - 1, y + 7) elseif bajo == "g" then spr("i_escalera", x + 1, y + 3) end
    local espada = P.atk > 0.04 or P.carga > 0.1 or P.giro > 0
    local dir = P.dir
    if P.giro > 0 then dir = GIRO_DIR[floor(P.giro * 22) % 4 + 1] end
    if espada and dir == 2 then Jug.dibEspada(x, y, dir) end
    local f = (P.movio and floor(P.anim * 7) % 2 == 1) and 2 or 1
    spr(MAXI_SPR[P.dir][f], x, y)
    if espada and dir ~= 2 then Jug.dibEspada(x, y, dir) end
    if G.celebra and G.celebra.alzar then sprC(G.celebra.icono, x + 5, y - 7) end
end
function Jug.dibEspada(x, y, dir)
    local e = ESP_SPR[dir]
    local id = save.it.espada2 and ESP2_SPR[dir] or e[1]
    local ex, ey = x + 1 + e[2], y + 2 + e[3]
    if P.atk > 0.04 and P.atk < 0.12 then ex = ex - DX[dir] * 2; ey = ey - DY[dir] * 2 end
    spr(id, ex, ey)
    -- if P.carga >= 0.6 and floor(G.t * 12) % 2 == 0 then sprC("chispa", ex + 3 + DX[dir] * 6, ey + 4 + DY[dir] * 6) end   (antes)
    if P.carga >= V3.giroT() and floor(G.t * 12) % 2 == 0 then sprC("chispa", ex + 3 + DX[dir] * 6, ey + 4 + DY[dir] * 6) end   -- (3.0)
end

-- =====================================================================
-- ENEMIGOS
-- =====================================================================
Ene.lista = {}
function Ene.nuevo(tipo, x, y, reg, mini)
    local d = ETIPO[tipo]
    local niv = REG_NIVEL[reg] or 1
    local e = {tipo = tipo, x = x, y = y, w = 8, h = 8, hp = d.hp + ((niv >= 3) and 1 or 0), vel = d.vel * (1 + 0.08 * (niv - 1)), dano = d.dano,
        t = rnd() * 1.0, estado = "espera", dir = rnd(1, 4), inv = 0.4, aturdido = 0, kbx = 0, kby = 0, kbt = 0, anim = rnd(), cd = 1 + rnd() * 2,
        s1 = d.spr .. "1_" .. reg, s2 = d.spr .. "2_" .. reg, vuela = d.vuela, alfa = 1, esc = 1, vx = 0, vy = 0}
    if mini then
        e.mini = true; e.esc = 2; e.w = 16; e.h = 16; e.hp = 5 + niv * 2; e.vel = e.vel * 1.1; e.dano = d.dano + 1
    end
    Ene.lista[#Ene.lista + 1] = e
    return e
end
function Ene.limpiar() for i = #Ene.lista, 1, -1 do Ene.lista[i] = nil end end
function Ene.vivos()
    local n = 0
    for i = 1, #Ene.lista do if not Ene.lista[i].muerto then n = n + 1 end end
    return n
end
function Ene.mover(e, dx, dy)
    local bloq = false
    if e.vuela then
        local nx, ny = e.x + dx, e.y + dy
        if nx < TS or nx > PW - TS - e.w then bloq = true; nx = clamp(nx, TS, PW - TS - e.w) end
        if ny < TS or ny > PH - TS - e.h then bloq = true; ny = clamp(ny, TS, PH - TS - e.h) end
        e.x, e.y = nx, ny
        return bloq
    end
    if dx ~= 0 then
        local nx = e.x + dx
        if nx >= TS and nx <= PW - TS - e.w and Area.libre(nx, e.y, e.w, e.h, "ene") then e.x = nx else bloq = true end
    end
    if dy ~= 0 then
        local ny = e.y + dy
        if ny >= TS and ny <= PH - TS - e.h and Area.libre(e.x, ny, e.w, e.h, "ene") then e.y = ny else bloq = true end
    end
    return bloq
end
function Ene.dirHacia(e)
    local dx, dy = P.x - e.x, P.y - e.y
    if abs(dx) > abs(dy) then return (dx > 0) and 4 or 3 end
    return (dy > 0) and 1 or 2
end
local IA = {}
function IA.baba(e, dt)
    e.t = e.t - dt
    if e.estado == "salta" then
        if Ene.mover(e, DX[e.dir] * e.vel * dt, DY[e.dir] * e.vel * dt) then e.t = 0 end
        if e.t <= 0 then e.estado = "espera"; e.t = 0.4 + rnd() * 0.8 end
    elseif e.t <= 0 then
        e.estado = "salta"; e.t = 0.45
        e.dir = (rnd() < 0.45) and Ene.dirHacia(e) or rnd(1, 4)
    end
end
function IA.murc(e, dt)
    e.t = e.t - dt
    if e.t <= 0 then
        if e.estado == "posa" or rnd() < 0.8 then
            local a = rnd() * pi * 2
            if rnd() < 0.4 then a = atan2(P.y - e.y, P.x - e.x) end
            e.vx, e.vy = cos(a) * e.vel, sin(a) * e.vel
            e.estado = "vuela"; e.t = 0.7 + rnd() * 1.0
        else e.estado = "posa"; e.vx, e.vy = 0, 0; e.t = 0.8 end
    end
    if Ene.mover(e, e.vx * dt, e.vy * dt) then e.vx, e.vy = -e.vx, -e.vy end
end
function IA.esq(e, dt)
    e.t = e.t - dt; e.cd = e.cd - dt
    if Ene.mover(e, DX[e.dir] * e.vel * dt, DY[e.dir] * e.vel * dt) or e.t <= 0 then e.dir = rnd(1, 4); e.t = 1 + rnd() * 1.5 end
    local dx, dy = P.x - e.x, P.y - e.y
    if e.cd <= 0 and (abs(dx) < 6 or abs(dy) < 6) and abs(dx) + abs(dy) < 120 then
        e.dir = Ene.dirHacia(e); e.cd = 2.4
        Proj.nuevo("bala", e.x + e.w / 2, e.y + e.h / 2, DX[e.dir] * 85, DY[e.dir] * 85, false, 1)
    end
end
function IA.rana(e, dt)
    e.t = e.t - dt
    if e.estado == "salta" then
        if Ene.mover(e, e.vx * dt, e.vy * dt) then e.t = min(e.t, 0.05) end
        if e.t <= 0 then e.estado = "espera"; e.t = 0.9 + rnd() * 0.8 end
    elseif e.t <= 0 then
        local a = atan2(P.y - e.y, P.x - e.x) + (rnd() - 0.5) * 0.8
        e.vx, e.vy = cos(a) * e.vel, sin(a) * e.vel
        e.estado = "salta"; e.t = 0.38
    end
end
function IA.espi(e, dt)
    e.t = e.t - dt
    if e.estado == "espera" then e.estado = "visible"; e.t = 2.2 end
    if e.estado == "visible" then
        e.oculto = false
        e.alfa = min(1, e.alfa + dt * 3)
        local dx, dy = P.x - e.x, P.y - e.y
        local d = max(1, sqrt(dx * dx + dy * dy))
        Ene.mover(e, dx / d * e.vel * dt, dy / d * e.vel * dt)
        if e.t <= 0 then e.estado = "fade"; e.t = 1.6; local a = rnd() * pi * 2; e.vx, e.vy = cos(a) * 40, sin(a) * 40 end
    else
        e.alfa = max(0, e.alfa - dt * 3)
        e.oculto = e.alfa < 0.5
        if Ene.mover(e, e.vx * dt, e.vy * dt) then e.vx, e.vy = -e.vx, -e.vy end
        if e.t <= 0 then e.estado = "visible"; e.t = 2.2 end
    end
end
function IA.cab(e, dt)
    e.t = e.t - dt
    local dx, dy = P.x - e.x, P.y - e.y
    if e.estado == "carga" then
        if Ene.mover(e, DX[e.dir] * 62 * dt, DY[e.dir] * 62 * dt) or e.t <= 0 then e.estado = "anda"; e.t = 1.2 end
    else
        if e.t <= 0 then e.dir = Ene.dirHacia(e); e.t = 0.8 + rnd() * 0.6 end
        if Ene.mover(e, DX[e.dir] * e.vel * dt, DY[e.dir] * e.vel * dt) then e.dir = rnd(1, 4) end
        if e.t < 0.5 and (abs(dx) < 5 or abs(dy) < 5) and abs(dx) + abs(dy) < 80 then e.dir = Ene.dirHacia(e); e.estado = "carga"; e.t = 0.7 end
    end
end
Ene.IA = IA
function Ene.actualizar(dt)
    local l = Ene.lista
    for i = 1, #l do
        local e = l[i]
        if not e.muerto then
            e.inv = max(0, e.inv - dt)
            e.anim = e.anim + dt
            if e.kbt > 0 then
                e.kbt = e.kbt - dt
                Ene.mover(e, e.kbx * dt, 0); Ene.mover(e, 0, e.kby * dt)
            elseif e.aturdido > 0 then
                e.aturdido = e.aturdido - dt
            else
                IA[e.tipo](e, dt)
            end
            -- if not e.oculto and e.aturdido <= 0 and Jug.toca(e.x, e.y, e.w, e.h) then Jug.danar(e.dano, e.x + e.w / 2, e.y + e.h / 2) end   (antes)
            if not e.oculto and V2.super > 0 and Jug.toca(e.x, e.y, e.w, e.h) then   -- (2.0) con SUPER CHISPA los enemigos que tocas reciben golpe
                Ene.herir(e, 2, "giro", e.x + e.w / 2 - P.x - 4, e.y + e.h / 2 - P.y - 4)
            elseif not e.oculto and e.aturdido <= 0 and Jug.toca(e.x, e.y, e.w, e.h) then Jug.danar(e.dano, e.x + e.w / 2, e.y + e.h / 2) end
        end
    end
    local j = 0
    for i = 1, #l do local e = l[i]; if not e.muerto then j = j + 1; l[j] = e end end
    for i = #l, j + 1, -1 do l[i] = nil end
end
function Ene.herir(e, dano, fuente, ax, ay)
    if e.muerto or e.inv > 0 or e.oculto then return false end
    ax, ay = ax or 0, ay or 0
    local l = sqrt(ax * ax + ay * ay)
    if e.tipo == "cab" and fuente ~= "bomba" and fuente ~= "magia" and fuente ~= "giro" and l > 0 then
        if (ax * DX[e.dir] + ay * DY[e.dir]) / l < -0.5 then
            Snd.sonar(SFX.tink)
            e.inv = 0.2
            Part.estallido(e.x + e.w / 2, e.y + e.h / 2, "Y", 4)
            e.kbx, e.kby, e.kbt = ax / l * 60, ay / l * 60, 0.1
            UI.pistaUnaVez("escudo", "SE CUBRE CON EL ESCUDO. PEGALE DE LADO O CON EL GIRO (MANTEN A)", 3.5)
            return true
        end
    end
    e.hp = e.hp - dano
    e.inv = 0.3
    Snd.sonar(SFX.golpe)
    if l > 0 then
        local k = e.mini and 50 or 120
        e.kbx, e.kby, e.kbt = ax / l * k, ay / l * k, 0.12
    end
    if e.hp <= 0 then Ene.matar(e) end
    return true
end
function Ene.matar(e)
    e.muerto = true
    Snd.sonar(SFX.muere)
    local cx, cy = e.x + e.w / 2, e.y + e.h / 2
    Part.estallido(cx, cy, "w", e.mini and 24 or 10)
    Part.estallido(cx, cy, "K", 6)
    G.vencidos = (G.vencidos or 0) + 1
    if e.mini then
        UI.pista("VENCISTE AL MINI JEFE!", 2)
        return
    end
    V2.combo(cx, cy)   -- (2.0) COMBO
    local r = rnd()
    local suerte = flag("v2suerte")
    if rnd() < (suerte and 0.06 or 0.03) then Pick.nuevo("superchispa", cx, cy, 8); return end   -- (2.0) SUPER CHISPA (rara)
    if suerte then r = r * 0.7 end   -- (2.0) TREBOL DE SUERTE: sueltan mas cosas
    local pc = (save.dif == 1) and 0.22 or 0.12
    if r < pc then Pick.nuevo("corazon", cx, cy, 8)
    elseif r < pc + 0.25 then Pick.nuevo("gema", cx, cy, 8)
    elseif r < pc + 0.33 then Pick.nuevo("gemaAzul", cx, cy, 8)
    elseif r < pc + 0.38 and save.it.bombas then Pick.nuevo("bombas", cx, cy, 8)
    elseif r < pc + 0.43 and save.it.arco then Pick.nuevo("flechas", cx, cy, 8) end
end
function Ene.dibujar(ox, oy)
    local l = Ene.lista
    for i = 1, #l do
        local e = l[i]
        if not e.muerto and e.alfa > 0.02 then
            local f = (floor(e.anim * 4) % 2 == 0) and e.s1 or e.s2
            if e.tipo == "baba" then f = (e.estado == "salta") and e.s1 or e.s2
            elseif e.tipo == "rana" then f = (e.estado == "salta") and e.s2 or e.s1 end
            if e.inv > 0 and e.kbt > 0 then lg.setColor(1, 0.45, 0.45, e.alfa) else lg.setColor(1, 1, 1, e.alfa) end
            local flip = (e.dir == 3) or (e.vx < 0 and (e.tipo == "murc" or e.tipo == "rana"))
            local hop = (e.tipo == "rana" and e.estado == "salta") and -3 or 0
            if hop ~= 0 then color("x", 0.35); spr("sombra", e.x + ox + e.w / 2 - 4, e.y + oy + e.h - 1); lg.setColor(1, 1, 1, e.alfa) end
            spr(f, e.x + ox - e.esc, e.y + oy - 2 * e.esc + hop, flip, e.esc)
            if e.aturdido > 0 then
                lg.setColor(1, 1, 1, 1)
                local a = G.t * 6
                sprC("chispa", e.x + ox + e.w / 2 + cos(a) * 5, e.y + oy - 3 + sin(a) * 2)
            end
        end
    end
    lg.setColor(1, 1, 1, 1)
end

-- poner enemigos en un lugar libre lejos de Maxi
function Area.puntoLibre(dist)
    for k = 1, 60 do
        local c, r = rnd(3, COLS - 2), rnd(3, FILAS - 2)
        local ch = G.area.t[I(c, r)]
        if ch == "." or ch == "," or ch == "2" then
            local x, y = (c - 1) * TS + 1, (r - 1) * TS + 1
            if (x - P.x) ^ 2 + (y - P.y) ^ 2 > dist * dist then return x, y end
        end
    end
    return PW / 2 - 4, PH / 2 - 4
end
function Ene.poblarMundo()
    local a = G.area
    if a.sx == INICIO[1] and a.sy == INICIO[2] then return end
    local reg = a.reg
    local tipos = REG_ENE[reg]
    local n = 2 + rnd(0, 2) + ((REG_NIVEL[reg] >= 2) and 1 or 0)
    for k = 1, n do
        local x, y = Area.puntoLibre(56)
        Ene.nuevo(tipos[rnd(1, #tipos)], x, y, reg)
    end
end


-- =====================================================================
-- JEFES (cada uno con su forma de pelear)
-- =====================================================================
local JT = {}
Jefe.T = JT
local function zona(b, i, cx, cy, w, h, debil, siempre)
    local z = b.zonas[i]
    z.x = cx - w / 2; z.y = cy - h / 2; z.w = w; z.h = h
    z.activo = true; z.debil = debil; z.siempre = siempre
end
local function disparar(x, y, ang, vel, spr, dano)
    Proj.nuevo("orbe", x, y, cos(ang) * vel, sin(ang) * vel, false, dano or 2, spr)
end
local function angJug(x, y) return atan2(P.y + 4 - y, P.x + 4 - x) end

function Jefe.crear(tipo, n)
    local b = {tipo = tipo, n = n, x = PW / 2, y = PH / 2 - 10, t = 0, ta = 0, fase = 1, inv = 0, estado = "inicio", vulnerable = true, zonas = {}, alfa = 1, z = 0, flip = false}
    for i = 1, 6 do b.zonas[i] = {x = 0, y = 0, w = 0, h = 0, activo = false, debil = true, idx = i} end
    JT[tipo].iniciar(b)
    b.hpMax = b.hp
    b.nombre = JT[tipo].nombre
    G.jefe = b
    UI.banner(b.nombre, 2)
    Snd.musica("jefe")
    Snd.sonar(SFX.jefe)
end
function Jefe.actualizar(dt)
    local b = G.jefe
    if not b then return end
    b.t = b.t + dt
    b.inv = max(0, b.inv - dt)
    for i = 1, 6 do b.zonas[i].activo = false end
    JT[b.tipo].actualizar(b, dt)
    if b.muerto then return end
    for i = 1, 6 do
        local z = b.zonas[i]
        if z.activo and Jug.toca(z.x + 2, z.y + 2, z.w - 4, z.h - 4) then Jug.danar(2, z.x + z.w / 2, z.y + z.h / 2) end
    end
end
function Jefe.golpe(x, y, w, h, dano, fuente)
    local b = G.jefe
    if not b or b.muerto then return false end
    for i = 1, 6 do
        local z = b.zonas[i]
        if z.activo and choca(x, y, w, h, z.x, z.y, z.w, z.h) then
            if b.inv <= 0 then
                if z.debil and (b.vulnerable or z.siempre) and dano > 0 then Jefe.herir(b, z, dano, fuente)
                else
                    Snd.sonar(SFX.tink); b.inv = 0.12
                    Part.estallido(x + w / 2, y + h / 2, "Y", 3)
                    if fuente ~= "bumeran" then UI.pistaUnaVez("tink" .. b.tipo, JT[b.tipo].pista or "AHORA NO LE HACES DANO. ESPERA EL MOMENTO", 3) end
                end
            end
            return true
        end
    end
    return false
end
function Jefe.herir(b, z, dano, fuente)
    local T = JT[b.tipo]
    if T.mod then
        dano = T.mod(b, z, dano, fuente)
        if not dano then return end
    end
    b.hp = b.hp - dano
    b.inv = 0.45
    Snd.sonar(SFX.golpe)
    Part.estallido(z.x + z.w / 2, z.y + z.h / 2, "w", 8)
    if b.hp <= 0 then
        if T.siguienteFase and T.siguienteFase(b) then return end
        Jefe.morir(b)
    end
end
function Jefe.morir(b)
    b.muerto = true
    G.jefe = nil
    Snd.sonar(SFX.bomba)
    G.temblor = 0.5
    for k = 1, 4 do Part.estallido(b.x + rnd(-12, 12), b.y + rnd(-12, 12), (k % 2 == 0) and "o" or "w", 14) end
    for i = 1, NPROJ do local p = Proj.lista[i]; if p.activo and not p.amigo then p.activo = false end end
    for i = 1, #Ene.lista do Ene.lista[i].muerto = true end
    local n = b.n
    marcar("j" .. n)
    G.vencidosJefes = (G.vencidosJefes or 0) + 1
    Area.reconstruir()
    if b.tipo == "rey" then
        G.finalT = 2.5
        UI.banner("VENCISTE AL REY SOMBRA!", 3)
        Sav.guardar()
        return
    end
    Snd.musica("mazmorra")
    Maz.premiosJefe()
    UI.pista((n == 10) and "VENCISTE A TU SOMBRA! ERES EL HEROE DEL VALLE" or "TOMA LA ESTRELLA DEL VALLE!", 3)
    Sav.guardar()
end
function Jefe.objetivo(b)
    return JT[b.tipo].objetivo(b)
end
function Jefe.dibujar(ox, oy)
    local b = G.jefe
    if not b then return end
    if b.inv > 0.2 and floor(b.inv * 20) % 2 == 0 then lg.setColor(1, 0.5, 0.5, b.alfa) else lg.setColor(1, 1, 1, b.alfa) end
    JT[b.tipo].dibujar(b, ox, oy)
    lg.setColor(1, 1, 1, 1)
end

-- 1 GRAN BABA: salta hacia ti; cuando esta en el suelo le puedes pegar
JT.baba = {nombre = "GRAN BABA", pista = "PEGALE CUANDO CAIGA AL SUELO",
    iniciar = function(b) b.hp = 10; b.x, b.y = 100, 55; b.estado = "espera"; b.ta = 1.2 end,
    actualizar = function(b, dt)
        b.ta = b.ta - dt
        if b.estado == "espera" then
            b.z = 0
            if b.ta <= 0 then
                b.estado = "salta"; b.ta = 0.8; b.ox, b.oy = b.x, b.y
                b.tx, b.ty = clamp(P.x + 4, 30, PW - 30), clamp(P.y + 4, 30, PH - 25)
                Snd.sonar(SFX.salto)
            end
        else
            local p = 1 - b.ta / 0.8
            b.x = b.ox + (b.tx - b.ox) * p; b.y = b.oy + (b.ty - b.oy) * p
            b.z = sin(p * pi) * 28
            if b.ta <= 0 then
                b.estado = "espera"; b.z = 0; b.ta = (b.hp <= 5) and 0.6 or 1.0
                G.temblor = 0.2
                if b.hp <= 5 and Ene.vivos() < 3 then Ene.nuevo("baba", b.x - 4, b.y + 8, "B") end
            end
        end
        b.vulnerable = b.z < 8
        if b.z < 8 then zona(b, 1, b.x, b.y, 22, 14, true) end
    end,
    dibujar = function(b, ox, oy)
        local a = b.alfa
        color("x", 0.35); spr("sombra", b.x + ox - 8, b.y + oy + 5, false, 2)
        lg.setColor(1, 1, 1, a)
        sprC((b.estado == "espera" and floor(b.t * 3) % 2 == 0) and "j_baba2" or "j_baba1", b.x + ox, b.y + oy - b.z - 3)
    end,
    objetivo = function(b) return b.x, b.y, b.z < 8 end,
}

-- 2 GUSANO DE ARENA: solo la cabeza es debil; a veces se hunde en la arena
JT.gusano = {nombre = "GUSANO DE ARENA", pista = "SOLO LA CABEZA ES DEBIL",
    iniciar = function(b)
        b.hp = 10; b.x, b.y = 100, 50; b.ang = 0.6; b.vel = 52; b.hist = {}; b.hi = 1; b.estado = "anda"; b.ta = 6
        for i = 1, 64 do b.hist[i] = {100, 50} end
    end,
    actualizar = function(b, dt)
        b.ta = b.ta - dt
        if b.estado == "anda" then
            local obj = atan2(P.y + 4 - b.y, P.x + 4 - b.x)
            local d = (obj - b.ang + pi) % (2 * pi) - pi
            b.ang = b.ang + clamp(d, -1.3 * dt, 1.3 * dt) + sin(b.t * 2) * 0.7 * dt
            b.x = b.x + cos(b.ang) * b.vel * dt; b.y = b.y + sin(b.ang) * b.vel * dt
            if b.x < 22 or b.x > PW - 22 then b.ang = pi - b.ang; b.x = clamp(b.x, 22, PW - 22) end
            if b.y < 22 or b.y > PH - 22 then b.ang = -b.ang; b.y = clamp(b.y, 22, PH - 22) end
            b.hi = b.hi % 64 + 1
            b.hist[b.hi][1] = b.x; b.hist[b.hi][2] = b.y
            zona(b, 1, b.x, b.y, 14, 14, true)
            for s = 1, 4 do
                local h = b.hist[(b.hi - s * 7 - 1) % 64 + 1]
                zona(b, 1 + s, h[1], h[2], 10, 10, false)
            end
            b.vulnerable = true
            if b.ta <= 0 then b.estado = "hunde"; b.ta = 1.3; Part.estallido(b.x, b.y, "S", 16); Snd.sonar(SFX.romper) end
        else
            b.vulnerable = false
            if b.ta <= 0 then
                b.estado = "anda"; b.ta = 5 + rnd() * 2
                b.x, b.y = 40 + rnd() * 120, 40 + rnd() * 90
                for i = 1, 64 do b.hist[i][1], b.hist[i][2] = b.x, b.y end
                Part.estallido(b.x, b.y, "S", 16)
                for k = 0, 5 do disparar(b.x, b.y, k * pi / 3, 55, "orbeR", 2) end
            end
        end
    end,
    dibujar = function(b, ox, oy)
        if b.estado == "hunde" then
            color("S"); for k = 0, 7 do local a = k / 8 * pi * 2 + b.t * 3; rect(floor(b.x + cos(a) * 8) + ox, floor(b.y + sin(a) * 5) + oy, 2, 2) end
            return
        end
        lg.setColor(1, 1, 1, 1)
        for s = 4, 1, -1 do local h = b.hist[(b.hi - s * 7 - 1) % 64 + 1]; sprC("j_gusSeg", h[1] + ox, h[2] + oy) end
        if b.inv > 0.2 and floor(b.inv * 20) % 2 == 0 then lg.setColor(1, 0.5, 0.5, 1) end
        sprC("j_gusCab", b.x + ox, b.y + oy)
    end,
    objetivo = function(b) return b.x, b.y, b.estado == "anda" end,
}

-- 3 CALAMAR DEL LAGO: sale del agua, tira tinta y se hunde
JT.calamar = {nombre = "CALAMAR DEL LAGO", pista = "PEGALE CUANDO ABRA LOS OJOS",
    iniciar = function(b) b.hp = 10; b.x, b.y = 100, 34; b.estado = "abajo"; b.ta = 1.5 end,
    actualizar = function(b, dt)
        b.ta = b.ta - dt
        b.x = 100 + sin(b.t * 0.7) * 60
        if b.estado == "abajo" then
            b.vulnerable = false
            if b.ta <= 0 then
                b.estado = "arriba"; b.ta = 2.8; b.disp = false
                local a = angJug(b.x, b.y + 8)
                for k = -1, 1 do disparar(b.x, b.y + 8, a + k * 0.35, 70, "orbeP", 2) end
            end
        else
            b.vulnerable = true
            if b.hp <= 5 and not b.disp and b.ta < 1.4 then
                b.disp = true
                local a = angJug(b.x, b.y + 8)
                for k = -2, 2 do disparar(b.x, b.y + 8, a + k * 0.3, 60, "orbeP", 2) end
            end
            if b.ta <= 0 then b.estado = "abajo"; b.ta = 1.8 end
        end
        zona(b, 1, b.x, b.y + 2, 24, 24, true)
    end,
    dibujar = function(b, ox, oy)
        if b.estado == "abajo" then
            lg.setColor(1, 1, 1, 0.55)
            sprC("j_calamar2", b.x + ox, b.y + oy + 4)
        else
            sprC("j_calamar1", b.x + ox, b.y + oy)
        end
        color("c", 0.8)
        for k = 0, 5 do rect(floor(b.x - 14 + k * 5 + sin(b.t * 4 + k) * 2) + ox, floor(b.y + 12) + oy, 3, 1) end
    end,
    objetivo = function(b) return b.x, b.y + 12, b.estado == "arriba" end,
}

-- 4 FANTASMA REAL: aparece y desaparece; dispara anillos
JT.fantasma = {nombre = "FANTASMA REAL", pista = "PEGALE CUANDO SE VEA BIEN",
    iniciar = function(b) b.hp = 12; b.x, b.y = 100, 60; b.estado = "visible"; b.ta = 2.4 end,
    actualizar = function(b, dt)
        b.ta = b.ta - dt
        if b.estado == "visible" then
            b.alfa = 1; b.vulnerable = true
            local a = angJug(b.x, b.y)
            b.x = clamp(b.x + cos(a) * 18 * dt, 25, PW - 25); b.y = clamp(b.y + sin(a) * 18 * dt, 25, PH - 25)
            if b.ta < 1.4 and not b.disp then b.disp = true; for k = 0, 7 do disparar(b.x, b.y, k * pi / 4 + b.t, 58, "orbeP", 2) end end
            if b.ta <= 0 then b.estado = "fade"; b.ta = 0.5 end
        elseif b.estado == "fade" then
            b.alfa = max(0, b.ta / 0.5); b.vulnerable = false
            if b.ta <= 0 then b.estado = "oculto"; b.ta = 0.7; b.x, b.y = 30 + rnd() * 140, 30 + rnd() * 100 end
        elseif b.estado == "oculto" then
            b.alfa = 0
            if b.ta <= 0 then b.estado = "aparece"; b.ta = 0.4 end
        else
            b.alfa = 1 - max(0, b.ta / 0.4)
            if b.ta <= 0 then b.estado = "visible"; b.ta = 2.4; b.disp = false end
        end
        if b.hp <= 6 and not b.llamo then
            b.llamo = true
            Ene.nuevo("espi", 30, 30, "G"); Ene.nuevo("espi", PW - 40, 30, "G")
        end
        if b.alfa > 0.5 then zona(b, 1, b.x, b.y, 18, 22, true) end
    end,
    dibujar = function(b, ox, oy) sprC("j_fantasma", b.x + ox, b.y + oy + sin(b.t * 3) * 2) end,
    objetivo = function(b) return b.x, b.y, b.estado == "visible" end,
}

-- 5 GOLEM DE PIEDRA: pisoton con onda; despues se cansa y su nucleo brilla
JT.golem = {nombre = "GOLEM DE PIEDRA", pista = "PEGALE CUANDO SU NUCLEO BRILLE",
    iniciar = function(b) b.hp = 12; b.x, b.y = 100, 60; b.estado = "anda"; b.ta = 3.2 end,
    actualizar = function(b, dt)
        b.ta = b.ta - dt
        if b.estado == "anda" then
            b.vulnerable = false
            local a = angJug(b.x, b.y)
            b.x = clamp(b.x + cos(a) * 14 * dt, 25, PW - 25); b.y = clamp(b.y + sin(a) * 14 * dt, 30, PH - 25)
            if b.ta <= 0 then b.estado = "carga"; b.ta = 0.6 end
        elseif b.estado == "carga" then
            b.vulnerable = false
            if b.ta <= 0 then
                local o = Proj.nuevo("onda", b.x, b.y + 12, 0, 0, false, 2)
                if o then o.max = 46 end
                G.temblor = 0.4; Snd.sonar(SFX.bomba)
                b.estado = "cansado"; b.ta = 1.9
            end
        else
            b.vulnerable = true
            if b.ta <= 0 then b.estado = "anda"; b.ta = 3.2 end
        end
        zona(b, 1, b.x, b.y, 24, 28, true)
    end,
    dibujar = function(b, ox, oy)
        local sx = (b.estado == "carga") and rnd(-1, 1) or 0
        sprC((b.estado == "cansado") and "j_golem2" or "j_golem1", b.x + ox + sx, b.y + oy)
    end,
    objetivo = function(b) return b.x, b.y, b.estado == "cansado" end,
}

-- 6 YETI MECANICO: tira bolas de nieve, embiste y choca contra la pared (mareado = dano doble)
JT.yeti = {nombre = "YETI MECANICO", pista = "CUANDO CHOQUE CON LA PARED LE PEGAS DOBLE",
    iniciar = function(b) b.hp = 14; b.x, b.y = 100, 60; b.estado = "anda"; b.ta = 3; b.vx, b.vy = 30, 20; b.cd = 1 end,
    actualizar = function(b, dt)
        b.ta = b.ta - dt
        if b.estado == "anda" then
            b.vulnerable = true
            b.x = b.x + b.vx * dt; b.y = b.y + b.vy * dt
            if b.x < 25 or b.x > PW - 25 then b.vx = -b.vx; b.x = clamp(b.x, 25, PW - 25) end
            if b.y < 28 or b.y > PH - 28 then b.vy = -b.vy; b.y = clamp(b.y, 28, PH - 28) end
            b.cd = b.cd - dt
            if b.cd <= 0 then b.cd = 1.2; local a = angJug(b.x, b.y); for k = -1, 1 do disparar(b.x, b.y, a + k * 0.3, 72, "orbeC", 1) end end
            if b.ta <= 0 then b.estado = "prepara"; b.ta = 0.6; b.ca = angJug(b.x, b.y) end
        elseif b.estado == "prepara" then
            if b.ta <= 0 then b.estado = "carga" end
        elseif b.estado == "carga" then
            b.x = b.x + cos(b.ca) * 150 * dt; b.y = b.y + sin(b.ca) * 150 * dt
            if b.x < 22 or b.x > PW - 22 or b.y < 25 or b.y > PH - 25 then
                b.x = clamp(b.x, 22, PW - 22); b.y = clamp(b.y, 25, PH - 25)
                b.estado = "mareado"; b.ta = 1.9; G.temblor = 0.3; Snd.sonar(SFX.golpe)
            end
        else
            if b.ta <= 0 then b.estado = "anda"; b.ta = 3 end
        end
        zona(b, 1, b.x, b.y, 22, 26, true)
    end,
    mod = function(b, z, dano) if b.estado == "mareado" then return dano * 2 end return dano end,
    dibujar = function(b, ox, oy)
        local sx = (b.estado == "prepara") and rnd(-1, 1) or 0
        sprC((b.estado == "carga" or b.estado == "prepara") and "j_yeti2" or "j_yeti1", b.x + ox + sx, b.y + oy)
        if b.estado == "mareado" then local a = b.t * 6; sprC("chispa", b.x + ox + cos(a) * 9, b.y + oy - 15 + sin(a) * 2) end
    end,
    objetivo = function(b) return b.x, b.y, true end,
}

-- 7 SALAMANDRA DE FUEGO: corre por la orilla dejando fuego; cuando se para es debil
local ESQ = {{30, 30}, {170, 30}, {170, 140}, {30, 140}}
JT.salamandra = {nombre = "SALAMANDRA DE FUEGO", pista = "PEGALE CUANDO SE DETENGA",
    iniciar = function(b) b.hp = 14; b.x, b.y = 30, 30; b.sig = 2; b.estado = "corre"; b.ta = 3.5; b.cd = 0 end,
    actualizar = function(b, dt)
        b.ta = b.ta - dt
        if b.estado == "corre" then
            b.vulnerable = false
            local o = ESQ[b.sig]
            local dx, dy = o[1] - b.x, o[2] - b.y
            local d = sqrt(dx * dx + dy * dy)
            if d < 3 then b.sig = b.sig % 4 + 1
            else b.x = b.x + dx / d * 85 * dt; b.y = b.y + dy / d * 85 * dt; if abs(dx) > 1 then b.flip = dx < 0 end end
            b.cd = b.cd - dt
            if b.cd <= 0 then b.cd = 0.16; Proj.nuevo("llama", b.x, b.y + 4, 0, 0, false, 1) end
            if b.ta <= 0 then b.estado = "para"; b.ta = 2.3; b.disp = false end
        else
            b.vulnerable = true
            b.flip = P.x < b.x
            if b.ta < 1.7 and not b.disp then
                b.disp = true
                local a = angJug(b.x, b.y)
                for k = -1, 1 do disparar(b.x, b.y, a + k * 0.28, 80, "orbeR", 2) end
            end
            if b.ta <= 0 then b.estado = "corre"; b.ta = 3.5 end
        end
        zona(b, 1, b.x, b.y, 26, 14, true)
    end,
    dibujar = function(b, ox, oy)
        sprC((b.estado == "corre" and floor(b.t * 10) % 2 == 0) and "j_sala2" or "j_sala1", b.x + ox, b.y + oy, b.flip)
    end,
    objetivo = function(b) return b.x, b.y, b.estado == "para" end,
}

-- 8 GUARDIAN DE CRISTAL: rompe sus 4 cristales y despues pega al nucleo
JT.guardian = {nombre = "GUARDIAN DE CRISTAL", pista = "ROMPE PRIMERO SUS CRISTALES",
    iniciar = function(b) b.hp = 8; b.x, b.y = 100, 75; b.ang = 0; b.cr = {2, 2, 2, 2}; b.cd = 2 end,
    actualizar = function(b, dt)
        b.ang = b.ang + dt * 1.5
        local vivos = 0
        for k = 1, 4 do if b.cr[k] > 0 then vivos = vivos + 1 end end
        local vel = (vivos > 0) and 0.6 or 1.2
        b.x = 100 + sin(b.t * vel) * 55; b.y = 78 + sin(b.t * vel * 2) * 32
        b.vulnerable = (vivos == 0)
        zona(b, 1, b.x, b.y, 16, 16, true)
        for k = 1, 4 do
            if b.cr[k] > 0 then
                local a = b.ang + k * pi / 2
                zona(b, 1 + k, b.x + cos(a) * 26, b.y + sin(a) * 26, 8, 10, true, true)
            end
        end
        b.cd = b.cd - dt
        if b.cd <= 0 then
            b.cd = (vivos == 0) and 1.3 or 2.4
            local a = angJug(b.x, b.y)
            disparar(b.x, b.y, a, 75, "orbeP", 2)
            if vivos == 0 then disparar(b.x, b.y, a + 0.4, 75, "orbeP", 2); disparar(b.x, b.y, a - 0.4, 75, "orbeP", 2) end
        end
    end,
    mod = function(b, z, dano)
        if z.idx > 1 then
            local k = z.idx - 1
            b.cr[k] = b.cr[k] - 1
            b.inv = 0.3
            if b.cr[k] <= 0 then Part.estallido(z.x + 4, z.y + 5, "c", 14); Snd.sonar(SFX.romper) else Snd.sonar(SFX.tink) end
            return nil
        end
        return dano
    end,
    dibujar = function(b, ox, oy)
        for k = 1, 4 do
            if b.cr[k] > 0 then local a = b.ang + k * pi / 2; sprC("j_cristal", b.x + cos(a) * 26 + ox, b.y + sin(a) * 26 + oy) end
        end
        if b.vulnerable then lg.setColor(1, 1, 1, b.alfa) else color("G") end
        sprC("j_guardian", b.x + ox, b.y + oy)
    end,
    objetivo = function(b)
        for k = 1, 4 do if b.cr[k] > 0 then local a = b.ang + k * pi / 2; return b.x + cos(a) * 26, b.y + sin(a) * 26, true end end
        return b.x, b.y, true
    end,
}

-- 10 MAXI SOMBRA (TORRE DEL ECO): una copia oscura de Maxi que te embiste
JT.sombra = {nombre = "MAXI SOMBRA", pista = "ESQUIVA SU EMBESTIDA Y PEGALE CUANDO SE MAREE",
    iniciar = function(b) b.hp = 14; b.x, b.y = 100, 50; b.estado = "acecha"; b.ta = 1.5; b.dir = 1; b.cd = 2.5; b.veces = 0 end,
    actualizar = function(b, dt)
        b.ta = b.ta - dt
        local dx, dy = P.x + 4 - b.x, P.y + 4 - b.y
        local d = sqrt(dx * dx + dy * dy) + 0.001
        local fase = (b.hp <= 5) and 3 or ((b.hp <= 9) and 2 or 1)
        if b.estado ~= "embiste" then
            if abs(dx) > abs(dy) then b.dir = (dx > 0) and 4 or 3 else b.dir = (dy > 0) and 1 or 2 end
        end
        if b.estado == "acecha" then
            b.vulnerable = false
            local v = 38 + fase * 8
            local s = (d > 50) and 1 or ((d < 36) and -1 or 0)
            b.x = clamp(b.x + (dx / d * v * s - dy / d * 22) * dt, 22, PW - 22)
            b.y = clamp(b.y + (dy / d * v * s + dx / d * 22) * dt, 22, PH - 22)
            b.cd = b.cd - dt
            if fase >= 2 and b.cd <= 0 then
                b.cd = (fase == 3) and 1.6 or 2.4
                local a = angJug(b.x, b.y)
                for k = -1, 1 do disparar(b.x, b.y, a + k * 0.3, 70, "orbeP", 2) end
            end
            if b.ta <= 0 then b.estado = "carga"; b.ta = 0.55; Snd.sonar(SFX.salto) end
        elseif b.estado == "carga" then
            b.vulnerable = false
            if b.ta <= 0 then b.estado = "embiste"; b.ta = 0.5; b.vx, b.vy = dx / d * 190, dy / d * 190; b.veces = b.veces + 1 end
        elseif b.estado == "embiste" then
            b.vulnerable = false
            b.x = b.x + b.vx * dt; b.y = b.y + b.vy * dt
            local choco = b.x < 20 or b.x > PW - 20 or b.y < 20 or b.y > PH - 20
            b.x = clamp(b.x, 20, PW - 20); b.y = clamp(b.y, 20, PH - 20)
            if rnd() < 0.5 then Part.estallido(b.x, b.y, "P", 1) end
            if choco or b.ta <= 0 then
                if fase == 3 and b.veces < 2 then b.estado = "carga"; b.ta = 0.3
                else
                    b.veces = 0; b.estado = "mareado"; b.ta = choco and 1.8 or 1.2
                    if choco then G.temblor = 0.25; Snd.sonar(SFX.golpe) end
                end
            end
        else   -- mareado: ahora si le puedes pegar
            b.vulnerable = true
            if b.ta <= 0 then b.estado = "acecha"; b.ta = 1.2 + rnd() * 0.8 end
        end
        zona(b, 1, b.x, b.y, 16, 16, true)
    end,
    dibujar = function(b, ox, oy)
        local m = MAXI_SPR[b.dir][(floor(b.t * 6) % 2) + 1]
        if b.inv > 0.2 and floor(b.inv * 20) % 2 == 0 then lg.setColor(1, 0.6, 0.6, b.alfa)
        elseif b.estado == "carga" and floor(b.t * 16) % 2 == 0 then lg.setColor(1, 0.3, 0.3, b.alfa)
        elseif b.estado == "mareado" then lg.setColor(0.6, 0.5, 0.8, b.alfa)
        else lg.setColor(0.32, 0.2, 0.45, b.alfa) end
        sprC(m, b.x + ox, b.y + oy, false, 2)
        if b.estado == "mareado" then
            for k = 0, 2 do
                local a = b.t * 5 + k * 2.1
                color("y"); rect(floor(b.x + ox + cos(a) * 8), floor(b.y + oy - 13 + sin(a) * 2), 2, 2)
            end
        end
        lg.setColor(1, 1, 1, 1)
    end,
    objetivo = function(b) return b.x, b.y, true end,
}

-- 9 REY SOMBRA: tres fases
local function reyTeleport(b, dt)
    b.ta = b.ta - dt
    if b.estado == "visible" then
        b.alfa = 1; b.vulnerable = true
        if b.ta < 1.6 and not b.disp then
            b.disp = true
            local a = angJug(b.x, b.y)
            for k = -1, 1 do disparar(b.x, b.y, a + k * 0.25, 78, "orbeP", 2) end
        end
        if b.ta <= 0 then b.estado = "fade"; b.ta = 0.4 end
    elseif b.estado == "fade" then
        b.vulnerable = false; b.alfa = max(0, b.ta / 0.4)
        if b.ta <= 0 then b.estado = "oculto"; b.ta = 0.6; b.x, b.y = 35 + rnd() * 130, 30 + rnd() * 90 end
    elseif b.estado == "oculto" then
        b.alfa = 0
        if b.ta <= 0 then b.estado = "aparece"; b.ta = 0.3 end
    else
        b.alfa = 1 - max(0, b.ta / 0.3)
        if b.ta <= 0 then b.estado = "visible"; b.ta = 2.6; b.disp = false end
    end
    if b.alfa > 0.5 then zona(b, 1, b.x, b.y, 18, 24, true) end
end
JT.rey = {nombre = "REY SOMBRA", pista = "BUSCA EL MOMENTO EN QUE SE PUEDA GOLPEAR",
    iniciar = function(b)
        b.hp = 10; b.x, b.y = 100, 50; b.estado = "visible"; b.ta = 2.6; b.fase = 1
        b.cx, b.cy = {0, 0, 0}, {0, 0, 0}
        b.manos = {{x = 60, y = 60, e = "sigue", t = 0}, {x = 140, y = 60, e = "sigue", t = 1.4}}
    end,
    actualizar = function(b, dt)
        if b.fase == 1 then reyTeleport(b, dt)
        elseif b.fase == 2 then
            b.alfa = 1; b.vulnerable = true
            b.ang = b.ang + dt * 0.9
            b.cd = b.cd - dt
            for k = 1, 3 do
                local a = b.ang + k * pi * 2 / 3
                b.cx[k], b.cy[k] = 100 + cos(a) * 52, 80 + sin(a) * 40
                zona(b, k, b.cx[k], b.cy[k], 18, 24, true)
                if b.cd <= 0 then disparar(b.cx[k], b.cy[k], angJug(b.cx[k], b.cy[k]), 62, "orbeP", 2) end
            end
            if b.cd <= 0 then b.cd = 2.2 end
            b.x, b.y = b.cx[b.real], b.cy[b.real]
        else
            -- SOMBRA GIGANTE
            b.alfa = 1
            b.x = 100 + sin(b.t * 0.6) * 50
            b.ta = b.ta - dt
            if b.estado == "baja" then
                b.vulnerable = true
                b.y = b.y + (95 - b.y) * min(1, dt * 6)
                if b.ta <= 0 then b.estado = "sube"; b.ta = 0.6 end
            else
                b.vulnerable = false
                b.y = b.y + (38 - b.y) * min(1, dt * 4)
                if b.estado == "sube" and b.ta <= 0 then b.estado = "arriba" end
            end
            zona(b, 1, b.x, b.y, 40, 30, true)
            for i = 1, 2 do
                local m = b.manos[i]
                m.t = m.t - dt
                if m.e == "sigue" then
                    m.x = m.x + (P.x + 4 - m.x) * min(1, dt * 2.5)
                    m.y = m.y + (P.y - 26 - m.y) * min(1, dt * 2.5)
                    if m.t <= 0 then m.e = "cae"; m.t = 0.22; m.ty = P.y + 4 end
                elseif m.e == "cae" then
                    m.y = m.y + (m.ty - m.y) * min(1, dt * 14)
                    if m.t <= 0 then
                        m.e = "sube"; m.t = 0.7
                        local o = Proj.nuevo("onda", m.x, m.y + 4, 0, 0, false, 2)
                        if o then o.max = 26 end
                        G.temblor = 0.2; Snd.sonar(SFX.golpe)
                        b.golpes = b.golpes + 1
                        if b.golpes >= 2 and b.estado ~= "baja" then b.golpes = 0; b.estado = "baja"; b.ta = 2.0 end
                    end
                else
                    m.y = m.y - 40 * dt
                    if m.t <= 0 then m.e = "sigue"; m.t = 1.6 end
                end
                zona(b, 1 + i, m.x, m.y, 14, 12, false)
            end
            b.cd = b.cd - dt
            if b.cd <= 0 then
                b.cd = 3
                for k = 1, 4 do Proj.nuevo("orbe", 20 + rnd() * 160, 2, 0, 55, false, 2, "orbeP") end
            end
        end
    end,
    mod = function(b, z, dano)
        if b.fase == 2 then
            if z.idx ~= b.real then
                Part.estallido(z.x + z.w / 2, z.y + z.h / 2, "p", 12)
                Snd.sonar(SFX.tink)
                b.inv = 0.5
                b.real = rnd(1, 3)
                UI.pistaUnaVez("copias", "ESA ERA UNA COPIA! BUSCA AL REY DE VERDAD", 3)
                return nil
            end
            b.real = rnd(1, 3)
        end
        return dano
    end,
    siguienteFase = function(b)
        if b.fase == 1 then
            b.fase = 2; b.hp = 10; b.hpMax = 10; b.ang = 0; b.real = rnd(1, 3); b.cd = 1.5; b.inv = 1
            UI.banner("LA SOMBRA SE DIVIDE!", 2); G.temblor = 0.4; Snd.sonar(SFX.jefe)
            return true
        elseif b.fase == 2 then
            b.fase = 3; b.hp = 14; b.hpMax = 14; b.estado = "arriba"; b.ta = 1; b.y = 38; b.golpes = 0; b.cd = 2; b.inv = 1
            b.nombre = "SOMBRA GIGANTE"
            UI.banner("SOMBRA GIGANTE!", 2); G.temblor = 0.6; Snd.sonar(SFX.jefe)
            return true
        end
        return false
    end,
    dibujar = function(b, ox, oy)
        if b.fase == 1 then sprC("j_rey1", b.x + ox, b.y + oy + sin(b.t * 3) * 2)
        elseif b.fase == 2 then
            for k = 1, 3 do sprC("j_rey2", b.cx[k] + ox, b.cy[k] + oy + sin(b.t * 3 + k) * 2) end
        else
            for i = 1, 2 do local m = b.manos[i]; sprC("j_mano", m.x + ox, m.y + oy) end
            sprC("j_sombra", b.x + ox, b.y + oy)
            if b.estado == "baja" and floor(b.t * 8) % 2 == 0 then sprC("chispa", b.x + ox, b.y + oy - 8) end
        end
    end,
    objetivo = function(b)
        if b.fase == 1 then return b.x, b.y, b.estado == "visible" end
        if b.fase == 2 then return b.cx[b.real], b.cy[b.real], true end
        return b.x, b.y, b.estado == "baja"
    end,
}


-- =====================================================================
-- MOVERSE ENTRE PANTALLAS, CUEVAS Y SALAS
-- =====================================================================
local Cueva, Juego = {}, {}
-- claves de banderas ya hechas (para no crear textos en cada cuadro)
local KEY = {m = {}, b = {}, e = {}, j = {}, h = {}}
for n = 1, 10 do KEY.m[n] = "m" .. n; KEY.b[n] = "b" .. n; KEY.e[n] = "e" .. n; KEY.j[n] = "j" .. n; KEY.h[n] = "h" .. n end
G.visit = {}
G.vistaSala = {}
G.limpias = {}
G.pista = {txt = "", l1 = "", l2 = "", t = 0}
G.temblor = 0

function Mundo.visitados()
    for y = 0, 7 do for x = 0, 7 do G.visit[y * 8 + x] = flag("w" .. x .. "_" .. y) and true or false end end
end
function Maz.salasVistas(n)
    local d = MAZ[n]
    for k in pairs(G.vistaSala) do G.vistaSala[k] = nil end
    for ry = 0, d.h - 1 do for rx = 0, d.w - 1 do
        if d.salas[ry][rx] and flag("v" .. n .. "_" .. rx .. "_" .. ry) then G.vistaSala[Maz.clave(rx, ry)] = true end
    end end
end
function Area.limpiarEntidades()
    Ene.limpiar(); Proj.limpiar(); Pick.limpiar()
    G.jefe = nil
    G.salaConEnemigos = false
end
local function otroCanvas()
    local viejo = G.cv
    G.cv = (G.cv == cvA) and cvB or cvA
    return viejo
end
function Area.poblar()
    local a = G.area
    if a.tipo == "mundo" then Ene.poblarMundo()
    elseif a.tipo == "maz" then Maz.poblarSala() end
end

function Mundo.ir(sx, sy, px, py, dx, dy)
    local viejo = otroCanvas()
    local regAntes = G.area and G.area.tipo == "mundo" and G.area.reg
    G.area = {tipo = "mundo", sx = sx, sy = sy}
    Area.armar(G.cv)
    Area.limpiarEntidades()
    P.x, P.y = px, py
    P.kbt = 0
    if not G.visit[sy * 8 + sx] then marcar("w" .. sx .. "_" .. sy); G.visit[sy * 8 + sx] = true end
    local pos = save.pos
    pos.lugar = "mundo"; pos.sx = sx; pos.sy = sy; pos.x = px; pos.y = py
    if dx ~= 0 or dy ~= 0 then G.scroll = {t = 0, dur = 0.5, dx = dx, dy = dy, viejo = viejo} else Area.poblar() end
    if G.area.reg ~= regAntes then UI.banner(REG[G.area.reg].nombre, 1.8) end
    Snd.musica("mundo")
    Sav.guardarCada(25)
end

function Area.salir(dir)
    if G.scroll or G.fade then return end
    local a = G.area
    local v = DIRS[dir]
    local px, py = P.x, P.y
    if dir == "e" then px = TS + 2 elseif dir == "o" then px = PW - TS - 10 elseif dir == "n" then py = PH - TS - 10 else py = TS + 2 end
    if a.tipo == "mundo" then
        local m = MUNDO[a.sy][a.sx]
        local nx, ny = a.sx + v[1], a.sy + v[2]
        if not m.sal[dir] or nx < 0 or nx > 7 or ny < 0 or ny > 7 then P.x = clamp(P.x, 0, PW - 8); P.y = clamp(P.y, 0, PH - 8); return end
        Mundo.ir(nx, ny, px, py, v[1], v[2])
    elseif a.tipo == "maz" then
        local d = MAZ[a.n]
        if d.salas[a.ry][a.rx] == "E" and dir == "s" then Maz.salir(); return end
        local con = d.con[a.rx .. "," .. a.ry .. "," .. dir]
        if not con then P.x = clamp(P.x, 0, PW - 8); P.y = clamp(P.y, 0, PH - 8); return end
        Maz.irSala(a.rx + v[1], a.ry + v[2], px, py, v[1], v[2])
    else
        if dir == "s" then Area.salirCueva() else P.x = clamp(P.x, 0, PW - 8); P.y = clamp(P.y, 0, PH - 8) end
    end
end

-- ------------------------------------------------------------------ cuevas
function Area.entrarCueva()
    local a = G.area
    local rs = MUNDO[a.sy][a.sx].rasgo
    local vx, vy, sx, sy = (rs.c - 1) * TS + 1, rs.r * TS + 1, a.sx, a.sy
    UI.fundido(function()
        G.area = {tipo = "cueva", id = rs.id, sx = sx, sy = sy, vx = vx, vy = vy}
        Area.armar(G.cv)
        Area.limpiarEntidades()
        P.x, P.y = PW / 2 - 4, PH - TS - 14
        P.dir = 2
        Snd.musica("cueva")
        G.cuevaHablar = 0.5
    end)
end
function Area.salirCueva()
    local a = G.area
    UI.fundido(function() Mundo.ir(a.sx, a.sy, a.vx, a.vy, 0, 0); P.dir = 1 end)
end
function Cueva.cerca()
    local dx, dy = P.x + 4 - 100, P.y + 4 - 45
    return dx * dx + dy * dy < 28 * 28
end
function Cueva.hablar()
    local id = G.area.id
    local cv = CUEVAS[id]
    if not cv then return end
    if cv.tienda then
        UI.dialogo(cv.npc, "BIENVENIDO A MI TIENDA, MAXI! ELIGE LO QUE QUIERAS CON LA CRUCETA Y COMPRA CON A.", function() UI.abrirTienda(cv.tienda) end)
    elseif cv.regalo then
        local fl = "q" .. id
        if flag(fl) then
            UI.dialogo(cv.npc, (cv.regalo[1] == "pieza") and "YA TE DI MI REGALO. SIGUE ASI, MAXI!" or cv.texto)
        else
            UI.dialogo(cv.npc, cv.texto, function()
                marcar(fl)
                local r = cv.regalo
                if r[1] == "gemas" then Jug.sumarGemas(r[2]); UI.celebrar("gemaRoja", num(r[2]) .. " GEMAS", "PARA COMPRAR EN LAS TIENDAS")
                else Jug.pieza(r[2]) end
                Sav.guardar()
            end)
        end
    else
        UI.dialogo(cv.npc, cv.texto)
    end
end
function Cueva.dibujarNpc(ox, oy)
    local cv = CUEVAS[G.area.id]
    if not cv then return end
    lg.setColor(1, 1, 1, 1)
    spr(cv.npc, 95 + ox, 38 + oy + floor(sin(G.t * 2) + 0.5))
    if Cueva.cerca() and not G.dialogo and floor(G.t * 3) % 2 == 0 then texto("A", 98, 28 + oy, 1, "y") end
end

-- ------------------------------------------------------------------ mazmorras
function Maz.entrar(n, directo)
    local function hacer()
        local d = MAZ[n]
        for k in pairs(G.limpias) do G.limpias[k] = nil end
        G.area = {tipo = "maz", n = n, rx = d.ex, ry = d.ey}
        Maz.salasVistas(n)
        Area.armar(G.cv)
        Area.limpiarEntidades()
        P.x, P.y = PW / 2 - 4, PH - TS - 12
        P.dir = 2; P.kbt = 0
        save.pos.lugar = "maz"; save.pos.n = n
        Maz.poblarSala()
        Snd.musica("mazmorra")
        UI.banner(d.nombre, 2.2)
        Sav.guardar()
    end
    if directo then hacer() else UI.fundido(hacer) end
end
function Maz.salir()
    local n = G.area.n
    local d = MAZ[n]
    local rs = RASGOS[d.mundo[1] .. "," .. d.mundo[2]]
    UI.fundido(function()
        Mundo.ir(d.mundo[1], d.mundo[2], (rs.c + 1) * TS - 4, (rs.r + 2) * TS + 1, 0, 0)
        P.dir = 1
        Sav.guardar()
    end)
end
function Maz.irSala(rx, ry, px, py, dx, dy)
    local viejo = otroCanvas()
    local a = G.area
    a.rx, a.ry = rx, ry
    Area.armar(G.cv)
    Area.limpiarEntidades()
    P.x, P.y = px, py
    P.kbt = 0
    G.scroll = {t = 0, dur = 0.45, dx = dx, dy = dy, viejo = viejo}
end
function Maz.poblarSala()
    local a = G.area
    local n = a.n
    local d = MAZ[n]
    local code = d.salas[a.ry][a.rx]
    if not G.vistaSala[Maz.clave(a.rx, a.ry)] then G.vistaSala[Maz.clave(a.rx, a.ry)] = true; marcar("v" .. n .. "_" .. a.rx .. "_" .. a.ry) end
    G.salaConEnemigos = false
    if code == "J" then
        if not flag(KEY.j[n]) then Jefe.crear(d.jefe, n) else Maz.premiosJefe() end
        return
    end
    if Maz.limpia(n, a.rx, a.ry) then Maz.premios(); return end
    local cnt = 0
    if code == "I" then
        if not flag("c" .. n .. "_" .. a.rx .. "_" .. a.ry) then
            local x, y = Area.puntoLibre(60)
            Ene.nuevo(d.mini, x, y, d.reg, true)
            cnt = 1
        end
    elseif code ~= "E" and code ~= "h" then
        local k = 3 + ((n >= 4) and 1 or 0) + rnd(0, 1) + ((n == 9) and 1 or 0) + ((n == 10) and 2 or 0)
        for i = 1, k do
            local x, y = Area.puntoLibre(50)
            Ene.nuevo(d.ene[rnd(1, #d.ene)], x, y, d.reg)
        end
        cnt = k
    end
    if cnt > 0 then G.salaConEnemigos = true else Maz.alLimpiar(true) end
end
function Maz.alLimpiar(silencio)
    local a = G.area
    G.limpias[Maz.clave(a.rx, a.ry)] = true
    if not silencio then Snd.sonar(SFX.puerta) end
    Area.reconstruir()
    Maz.premios()
end
function Maz.premios()
    local a = G.area
    local n = a.n
    local code = MAZ[n].salas[a.ry][a.rx]
    local key = "c" .. n .. "_" .. a.rx .. "_" .. a.ry
    local tomado = flag(key)
    local cx, cy = PW / 2, PH / 2
    if code == "K" then
        if not tomado then local k = Pick.nuevo("llave", cx, cy); k.flag = key end
    elseif code == "M" or code == "C" or code == "I" or code == "R" then
        local k = Pick.nuevo("cofre", cx, cy)
        k.flag = key
        if tomado then k.abierto = true end
        if code == "M" then k.contenido = {"mapa"} elseif code == "C" then k.contenido = {"brujula"}
        elseif code == "I" then k.contenido = {"item", MAZ[n].item} else k.contenido = {"gemas", 50} end
        if not tomado and code == "I" then UI.pista("APARECIO UN COFRE! TOCALO PARA ABRIRLO", 2.5) end
    elseif code == "h" then
        for k = 0, 3 do Pick.nuevo("corazon", cx - 30 + k * 20, cy) end
    end
end
function Maz.premiosJefe()
    local n = G.area.n
    if n == 10 then   -- premio de la TORRE DEL ECO: corazon extra y gemas rojas
        if not flag(KEY.h[n]) then local k = Pick.nuevo("contenedor", PW / 2, PH / 2); k.flag = KEY.h[n]
            for k2 = 0, 4 do Pick.nuevo("gemaRoja", PW / 2 - 40 + k2 * 20, PH / 2 + 25) end end
        return
    end
    if n > 8 then return end
    if not flag(KEY.h[n]) then local k = Pick.nuevo("contenedor", PW / 2 - 25, PH / 2); k.flag = KEY.h[n] end
    if not flag(KEY.e[n]) then Pick.nuevo("estrella", PW / 2 + 25, PH / 2) end
end
-- siguiente meta para guiar a los ninos
function Maz.meta()
    for n = 1, 8 do if not flag(KEY.e[n]) then return n end end
    return 9
end

-- =====================================================================
-- AVISOS, DIALOGOS, CELEBRACIONES
-- =====================================================================
function UI.pista(txt, dur)
    local p = G.pista
    if p.txt ~= txt then
        p.txt = txt
        local ls = partir(txt, 46)
        p.l1 = ls[1] or ""; p.l2 = ls[2] or ""
    end
    p.t = max(p.t, dur or 2.5)
end
function UI.pistaUnaVez(clave, txt, dur)
    if G.yaPista[clave] then return end
    G.yaPista[clave] = true
    UI.pista(txt, dur)
end
function UI.banner(txt, dur) G.banner = {txt = txt, t = dur or 2} end
function UI.fundido(fn) G.fade = {t = 0, fase = 1, fn = fn} end
function UI.celebrar(icono, titulo, sub, alzar, alFin)
    G.celebra = {icono = icono, titulo = titulo, sub = partir(sub or "", 40), t = 0, dur = alzar and 2.6 or 2.0, alzar = alzar, alFin = alFin}
    Snd.sonar(alzar and SFX.item or SFX.corazon)
end
function UI.dialogo(quien, txt, alFin)
    G.dialogo = {quien = quien, lineas = partir(txt, 37), pag = 1, t = 0, alFin = alFin}
    G.estado = "dialogo"
    Snd.sonar(SFX.texto)
end
local LINEAS_PAG = 5
function UI.avanzarDialogo()
    local d = G.dialogo
    if not d then G.estado = "juego"; return end
    local ini = (d.pag - 1) * LINEAS_PAG
    local enPag = min(LINEAS_PAG, #d.lineas - ini)
    if d.t < enPag * 0.12 then d.t = 99; return end
    if ini + LINEAS_PAG < #d.lineas then
        d.pag = d.pag + 1; d.t = 0; Snd.sonar(SFX.texto)
    else
        G.dialogo = nil
        G.estado = "juego"
        if d.alFin then d.alFin() end
    end
end
function UI.abrirTienda(lista)
    G.tienda = {lista = lista, sel = 1, msg = nil, msgT = 0}
    G.estado = "tienda"
end
function UI.tiendaMsg(txt) G.tienda.msg = txt; G.tienda.msgT = 2 end
function UI.comprar()
    local tn = G.tienda
    local id = tn.lista[tn.sel]
    local p = PRODUCTOS[id]
    if p.requiere and not save.it[p.requiere] then UI.tiendaMsg("AUN NO TIENES CON QUE USARLO"); Snd.sonar(SFX.no); return end
    -- if p.unaVez and flag(p.unaVez) then UI.tiendaMsg("YA NO QUEDAN"); Snd.sonar(SFX.no); return end   (antes)
    if p.unaVez and flag(p.unaVez) then UI.tiendaMsg(p.info and "YA ES TUYA!" or "YA NO QUEDAN"); Snd.sonar(SFX.no); return end   -- (2.0)
    if id == "pocion" and save.pociones >= 3 then UI.tiendaMsg("YA LLEVAS 3 POCIONES"); Snd.sonar(SFX.no); return end
    if id == "corazones" and save.vida >= save.corMax then UI.tiendaMsg("TUS CORAZONES YA ESTAN LLENOS"); Snd.sonar(SFX.no); return end
    if id == "bombas" and save.bombas >= save.maxBombas then UI.tiendaMsg("YA NO TE CABEN MAS BOMBAS"); Snd.sonar(SFX.no); return end
    if id == "flechas" and save.flechas >= save.maxFlechas then UI.tiendaMsg("YA NO TE CABEN MAS FLECHAS"); Snd.sonar(SFX.no); return end
    if save.gemas < p.precio then UI.tiendaMsg("TE FALTAN " .. (p.precio - save.gemas) .. " GEMAS"); Snd.sonar(SFX.no); return end
    save.gemas = save.gemas - p.precio
    if id == "corazones" then save.vida = save.corMax
    elseif id == "pocion" then save.pociones = save.pociones + 1; if not save.eq then save.eq = "pocion" end
    elseif id == "bombas" then save.bombas = min(save.maxBombas, save.bombas + 4)
    elseif id == "flechas" then save.flechas = min(save.maxFlechas, save.flechas + 10)
    elseif id == "piezaT" then G.estado = "juego"; Jug.pieza(p.unaVez); return
    -- elseif p.info then marcar(p.unaVez); V2.revisar()   -- (2.0) MEJORA comprada: dura para siempre   (antes)
    elseif p.info then marcar(p.unaVez); V2.revisar(); V3.alComprar(id)   -- (3.0) MEJORA comprada (y las nuevas de la 3.0)
    end
    UI.tiendaMsg("GRACIAS! COMPRASTE " .. p.nombre)
    Snd.sonar(SFX.acepta)
    G.compras = (G.compras or 0) + 1
    Sav.guardar()
end
function UI.abrirMapa()
    G.estado = "mapa"
    Snd.sonar(SFX.menu)
    local a = G.area
    if a.tipo == "maz" then
        local n = a.n
        G.mapaTxt1 = "LLAVES " .. save.llaves[n] .. "   MAPA " .. (flag(KEY.m[n]) and "SI" or "NO") .. "   BRUJULA " .. (flag(KEY.b[n]) and "SI" or "NO")
        G.mapaTxt2 = flag(KEY.m[n]) and "LAS SALAS GRISES AUN NO LAS VISITAS" or "BUSCA EL MAPA EN UN COFRE"
    else
        local meta = Maz.meta()
        local m = MAZ[meta]
        local reg = REG[MAPA_REG[m.mundo[2] + 1]:sub(m.mundo[1] + 1, m.mundo[1] + 1)]
        G.mapaTxt1 = "ESTAS EN: " .. REG[MUNDO[a.sy][a.sx].reg].nombre
        G.mapaTxt2 = (meta <= 8) and ("META: MAZMORRA " .. meta .. " EN " .. reg.nombre) or "META: EL CASTILLO SOMBRA"
        G.mapaMeta = meta
    end
end
function UI.abrirInventario()
    G.estado = "inventario"
    G.menu.inv = 1
    for i, id in ipairs(ORDEN_B) do if id == save.eq then G.menu.inv = i end end
    G.menu.confirmar = false
    G.invTiempo = UI.tiempoTxt(save.tiempo)
    Snd.sonar(SFX.menu)
end
function UI.tiempoTxt(s)
    s = floor(s or 0)
    return string.format("%d:%02d", floor(s / 3600), floor(s / 60) % 60)
end

-- =====================================================================
-- CICLO DEL JUEGO
-- =====================================================================
function Juego.actualizar(dt)
    save.tiempo = save.tiempo + dt
    local p = G.pista
    if p.t > 0 then p.t = p.t - dt end
    if G.banner then G.banner.t = G.banner.t - dt; if G.banner.t <= 0 then G.banner = nil end end
    G.temblor = max(0, G.temblor - dt)
    if G.fade then
        local f = G.fade
        f.t = f.t + dt
        if f.fase == 1 and f.t >= 0.22 then f.fase = 2; f.t = 0; f.fn()
        elseif f.fase == 2 and f.t >= 0.22 then G.fade = nil end
        return
    end
    if G.scroll then
        local s = G.scroll
        s.t = s.t + dt
        if s.t >= s.dur then G.scroll = nil; Area.poblar() end
        return
    end
    if G.celebra then
        local c = G.celebra
        c.t = c.t + dt
        Part.actualizar(dt)
        if c.t >= c.dur then G.celebra = nil; if c.alFin then c.alFin() end end
        return
    end
    if G.finalT then
        G.finalT = G.finalT - dt
        Part.actualizar(dt)
        if G.finalT <= 0 then G.finalT = nil; UI.irFinal() end
        return
    end
    if G.cuevaHablar then
        G.cuevaHablar = G.cuevaHablar - dt
        if G.cuevaHablar <= 0 then G.cuevaHablar = nil; Cueva.hablar(); return end
    end
    Ent.leer()
    V2.paso(dt)   -- (2.0)
    Jug.actualizar(dt)
    if G.estado ~= "juego" or G.fade or G.scroll then return end
    Proj.actualizar(dt)
    Ene.actualizar(dt)
    Jefe.actualizar(dt)
    Pick.actualizar(dt)
    Part.actualizar(dt)
    if G.area.tipo == "maz" and G.salaConEnemigos and Ene.vivos() == 0 then
        G.salaConEnemigos = false
        Maz.alLimpiar()
    end
    if G.pastoCortado then G.pastoCortado = false; Area.hornear(G.cv) end
end

-- =====================================================================
-- DIBUJO
-- =====================================================================
function Dib.escena()
    local ox, oy = 0, HUD
    if G.temblor > 0 then ox = rnd(-1, 1); oy = oy + rnd(-1, 1) end
    lg.setColor(1, 1, 1, 1)
    local s = G.scroll
    if s then
        local p = s.t / s.dur
        p = p * p * (3 - 2 * p)
        lg.draw(s.viejo, floor(ox - s.dx * PW * p), floor(oy - s.dy * PH * p))
        local nx, ny = floor(ox + s.dx * PW * (1 - p)), floor(oy + s.dy * PH * (1 - p))
        lg.draw(G.cv, nx, ny)
        Jug.dibujar(nx, ny)
    else
        lg.draw(G.cv, ox, oy)
        Pick.dibujar(ox, oy)
        if G.area.tipo == "cueva" then Cueva.dibujarNpc(ox, oy) end
        Ene.dibujar(ox, oy)
        Jefe.dibujar(ox, oy)
        Jug.dibujar(ox, oy)
        Proj.dibujar(ox, oy)
        Part.dibujar(ox, oy)
        V2.dibujar(ox, oy)   -- (2.0) textos de COMBO
    end
    lg.setColor(1, 1, 1, 1)
    Dib.hud()
    Dib.avisos()
end

function Dib.hud()
    color("x"); rect(0, 0, W, HUD)
    color("U"); rect(0, HUD - 1, W, 1)
    -- minimapa
    color("K"); rect(3, 2, 26, 26)
    local a = G.area
    if a.tipo == "maz" then
        local d = MAZ[a.n]
        local cw, ch = floor(24 / max(d.w, 4)), floor(24 / max(d.h, 4))
        local x0, y0 = 4 + floor((24 - cw * d.w) / 2), 3 + floor((24 - ch * d.h) / 2)
        local tieneMapa = save.f[KEY.m[a.n]]
        for ry = 0, d.h - 1 do for rx = 0, d.w - 1 do
            if d.salas[ry][rx] then
                local vista = G.vistaSala[Maz.clave(rx, ry)]
                if rx == a.rx and ry == a.ry then color((floor(G.t * 4) % 2 == 0) and "y" or "o")
                elseif vista then color("u")
                elseif tieneMapa then color("U")
                else color("x") end
                rect(x0 + rx * cw, y0 + ry * ch, cw - 1, ch - 1)
            end
        end end
        if save.f[KEY.b[a.n]] and d.jx then color("r"); rect(x0 + d.jx * cw + floor(cw / 2) - 1, y0 + d.jy * ch + floor(ch / 2) - 1, 2, 2) end
    else
        local sx, sy = a.sx, a.sy
        for y = 0, 7 do for x = 0, 7 do
            if x == sx and y == sy then color((floor(G.t * 4) % 2 == 0) and "w" or "y")
            elseif G.visit[y * 8 + x] then color(REG[MUNDO[y][x].reg].mapa, 0.8)
            else color("x") end
            rect(4 + x * 3, 3 + y * 3, 3, 3)
        end end
    end
    -- contadores
    lg.setColor(1, 1, 1, 1)
    spr("gema", 33, 3)
    spr("i_llave", 31, 11)
    spr("i_bombas", 31, 20)
    spr("i_flecha", 55, 3)
    spr("i_pocion", 55, 11)
    spr("estrella", 54, 19)
    -- casillas B y A
    marco(80, 2, 18, 26, "F", "u")
    marco(101, 2, 18, 26, "F", "u")
    lg.setColor(1, 1, 1, 1)
    local eq = save.eq
    if eq and Jug.tiene(eq) then sprC(ITEMS[eq].icono, 89, 18) end
    sprC(save.it.espada2 and "i_espada2" or "i_espada", 110, 18)
    -- corazones
    local nc = save.corMax / 2
    for i = 1, nc do
        local v = save.vida - (i - 1) * 2
        spr((v >= 2) and "cor_lleno" or ((v == 1) and "cor_medio" or "cor_vacio"), 124 + ((i - 1) % 8) * 9, 6 + floor((i - 1) / 8) * 9)
    end
    -- textos al final (se juntan en un lote)
    texto(num(save.gemas), 41, 4, 1, "w")
    texto((a.tipo == "maz") and num(save.llaves[a.n]) or "-", 41, 12, 1, "w")
    texto(save.it.bombas and num(save.bombas) or "-", 41, 21, 1, "w")
    texto(save.it.arco and num(save.flechas) or "-", 65, 4, 1, "w")
    texto(num(save.pociones), 65, 12, 1, "w")
    texto(num(Jug.estrellas()), 66, 22, 1, "y")
    texto("B", 87, 4, 1, "y")
    texto("A", 108, 4, 1, "y")
end

function Dib.avisos()
    local b = G.jefe
    if b and not b.muerto then
        textoC(b.nombre, 100, H - 17, 1, "w")
        color("x"); rect(39, H - 10, 122, 6)
        color("R"); rect(40, H - 9, 120, 4)
        color("r"); rect(40, H - 9, floor(120 * max(0, b.hp) / b.hpMax), 4)
        color("m"); rect(40, H - 9, floor(120 * max(0, b.hp) / b.hpMax), 1)
    end
    local bn = G.banner
    if bn then
        local a = min(1, bn.t * 3)
        local w = textoAncho(bn.txt, 1) + 16
        marco(100 - floor(w / 2), HUD + 5, w, 13, "F", "y", a)
        textoC(bn.txt, 100, HUD + 9, 1, "y", a)
    end
    local p = G.pista
    if p.t > 0 and not G.celebra and G.estado == "juego" then
        local dos = #p.l2 > 0
        local h = dos and 20 or 13
        local y = ((b and not b.muerto) and (H - 22) or (H - 4)) - h
        marco(4, y, 192, h, "x", "c", 0.92)
        textoC(p.l1, 100, y + 4, 1, "w")
        if dos then textoC(p.l2, 100, y + 11, 1, "w") end
    end
    if G.celebra then
        local c = G.celebra
        local h = 34 + #c.sub * 8
        local y = 62
        marco(18, y, 164, h, "x", "y", 0.95)
        lg.setColor(1, 1, 1, 1)
        sprC(c.icono, 100, y + 12, false, 2)
        textoC(c.titulo, 100, y + 24, 1, "y")
        for i, l in ipairs(c.sub) do textoC(l, 100, y + 24 + i * 8, 1, "w") end
    end
    if G.fade then
        local f = G.fade
        local a = (f.fase == 1) and min(1, f.t / 0.22) or max(0, 1 - f.t / 0.22)
        color("x", a); rect(0, 0, W, H)
    end
end

function Dib.dialogo()
    Dib.escena()
    local d = G.dialogo
    if not d then return end
    d.t = d.t + 0   -- el tiempo avanza en actualizar
    marco(5, 126, 190, 68, "x", "u", 0.96)
    color("F"); rect(9, 132, 28, 28)
    lg.setColor(1, 1, 1, 1)
    spr(d.quien, 13, 134, false, 2)
    local ini = (d.pag - 1) * LINEAS_PAG
    local vis = floor(d.t / 0.12) + 1
    for i = 1, LINEAS_PAG do
        local l = d.lineas[ini + i]
        if l and i <= vis then texto(l, 42, 132 + (i - 1) * 9, 1, "w") end
    end
    if floor(G.t * 3) % 2 == 0 then texto("A", 186, 185, 1, "y") end
end

function Dib.tienda()
    Dib.escena()
    local tn = G.tienda
    marco(14, 38, 172, 124, "x", "y", 0.97)
    textoC("TIENDA DEL ROBOT", 100, 44, 1, "y")
    for i, id in ipairs(tn.lista) do
        local p = PRODUCTOS[id]
        -- local y = 56 + (i - 1) * 18   (antes: 4 cosas)
        -- local y = 54 + (i - 1) * 15   -- (2.0) 5 cosas por tienda   (antes)
        local y = 54 + (i - 1) * ((#tn.lista > 6) and 11 or ((#tn.lista > 5) and 13 or 15))   -- (3.0) 6 o 7 cosas por tienda
        local puede = not p.requiere or save.it[p.requiere]
        local agotado = p.unaVez and flag(p.unaVez)
        -- if i == tn.sel then color("P"); rect(20, y - 2, 160, 16); color("y"); rect(20, y - 2, 2, 16) end   (antes)
        -- if i == tn.sel then color("P"); rect(20, y - 2, 160, 14); color("y"); rect(20, y - 2, 2, 14) end   -- (2.0)   (antes)
        if i == tn.sel then local hh = (#tn.lista > 6) and 10 or ((#tn.lista > 5) and 12 or 14); color("P"); rect(20, y - 2, 160, hh); color("y"); rect(20, y - 2, 2, hh) end   -- (3.0)
        lg.setColor(1, 1, 1, (puede and not agotado) and 1 or 0.35)
        sprC(p.icono, 31, y + 6)
        spr("gema", 146, y + 2)
        texto(puede and p.nombre or "???", 42, y + 4, 1, (puede and not agotado) and "w" or "g")
        texto(agotado and "-" or num(p.precio), 154, y + 4, 1, "y")
    end
    local pSel = PRODUCTOS[tn.lista[tn.sel]]
    if tn.msg and tn.msgT > 0 then textoC(tn.msg, 100, 133, 1, "c")
    elseif pSel.info and not flag(pSel.unaVez) then textoC(pSel.info, 100, 133, 1, "c")   -- (2.0) que hace la MEJORA
    else
        lg.setColor(1, 1, 1, 1); spr("gema", 70, 131)
        texto("TIENES", 40, 133, 1, "w"); texto(num(save.gemas), 78, 133, 1, "y"); texto("GEMAS", 96, 133, 1, "w")
    end
    textoC("A COMPRAR    B SALIR", 100, 148, 1, "u")
end

function Dib.inventario()
    color("x"); rect(0, 0, W, H)
    textoC("INVENTARIO", 100, 4, 2, "y")
    -- objetos B
    marco(5, 17, 120, 68, "F", "u")
    texto("OBJETOS PARA B", 10, 21, 1, "u")
    for i, id in ipairs(ORDEN_B) do
        local cx, cy = 10 + ((i - 1) % 3) * 38, 30 + floor((i - 1) / 3) * 27
        color("x"); rect(cx, cy, 34, 24)
        if i == G.menu.inv then color("y"); rect(cx - 1, cy - 1, 36, 1); rect(cx - 1, cy + 24, 36, 1); rect(cx - 1, cy, 1, 24); rect(cx + 34, cy, 1, 24) end
        lg.setColor(1, 1, 1, 1)
        if Jug.tiene(id) then
            sprC(ITEMS[id].icono, cx + 17, cy + 11, false, 2)
        end
    end
    -- equipo
    marco(129, 17, 66, 68, "F", "u")
    texto("EQUIPO", 134, 21, 1, "u")
    -- local pas = {"espada", "balsa", "escalera"}   (antes)
    local pas = V3.INV_PAS   -- (3.0) sin tabla nueva cada cuadro
    for k = 1, 3 do
        local y = 31 + (k - 1) * 17
        local id = pas[k]
        local tiene = (id == "espada") or save.it[id]
        lg.setColor(1, 1, 1, tiene and 1 or 0.25)
        if id == "espada" then spr(save.it.espada2 and "i_espada2" or "i_espada", 134, y) else spr(ITEMS[id].icono, 134, y) end
    end
    -- estrellas
    marco(5, 89, 190, 26, "F", "u")
    lg.setColor(1, 1, 1, 1)
    for k = 1, 8 do spr(save.f[KEY.e[k]] and "estrella" or "estrellaGris", 12 + (k - 1) * 23, 99) end
    -- datos
    marco(5, 119, 190, 44, "F", "u")
    lg.setColor(1, 1, 1, 1)
    for q = 1, 4 do
        if q <= save.piezas then color("r") else color("K") end
        rect(12 + ((q - 1) % 2) * 6, 125 + floor((q - 1) / 2) * 6, 5, 5)
    end
    -- textos
    for i, id in ipairs(ORDEN_B) do
        local cx, cy = 10 + ((i - 1) % 3) * 38, 30 + floor((i - 1) / 3) * 27
        if not Jug.tiene(id) then textoC("?", cx + 17, cy + 9, 1, "K")
        elseif id == save.eq then texto("B", cx + 2, cy + 2, 1, "y") end
        if Jug.tiene(id) and (id == "bombas" or id == "arco" or id == "pocion") then
            texto(num((id == "bombas") and save.bombas or ((id == "arco") and save.flechas or save.pociones)), cx + 24, cy + 17, 1, "w")
        end
    end
    texto(save.it.espada2 and "ESTELAR" or "DE LUZ", 145, 33, 1, "w")
    texto("BALSA", 145, 50, 1, save.it.balsa and "w" or "K")
    texto("ESCALERA", 145, 67, 1, save.it.escalera and "w" or "K")
    texto("ESTRELLAS DEL VALLE", 10, 92, 1, "u")
    texto("PIEZAS", 28, 125, 1, "w"); texto(num(save.piezas), 54, 125, 1, "y"); texto("/4", 59, 125, 1, "y")
    texto("DIFICULTAD", 28, 134, 1, "w"); texto((save.dif == 1) and "FACIL" or "NORMAL", 72, 134, 1, "y")
    texto("TIEMPO", 120, 125, 1, "w"); texto(G.invTiempo or "0:00", 150, 125, 1, "y")
    texto("CAIDAS", 120, 134, 1, "w"); texto(num(save.muertes), 150, 134, 1, "y")
    local sel = G.menu.inv
    if sel <= 6 then
        local id = ORDEN_B[sel]
        if Jug.tiene(id) then textoC(ITEMS[id].nombre, 100, 144, 1, "y"); textoC(ITEMS[id].uso, 100, 153, 1, "w")
        else textoC("AUN NO TIENES ESTE OBJETO", 100, 148, 1, "g") end
    end
    -- opciones
    -- texto(save.musica and "MUSICA: SI" or "MUSICA: NO", 14, 172, 1, (sel == 7) and "y" or "u")   (antes)
    -- texto("GUARDAR Y SALIR", 110, 172, 1, (sel == 8) and "y" or "u")   (antes)
    -- if sel == 7 then texto(">", 8, 172, 1, "y") elseif sel == 8 then texto(">", 104, 172, 1, "y") end   (antes)
    -- (logros) 3 opciones abajo: MUSICA, LOGROS (con sus PM) y GUARDAR Y SALIR
    texto(save.musica and "MUSICA: SI" or "MUSICA: NO", 9, 172, 1, (sel == 7) and "y" or "u")
    texto(V3.LG.textoMenu(), 66, 172, 1, (sel == 9) and "y" or "u")
    texto("GUARDAR Y SALIR", 135, 172, 1, (sel == 8) and "y" or "u")
    if sel == 7 then texto(">", 4, 172, 1, "y") elseif sel == 9 then texto(">", 61, 172, 1, "y") elseif sel == 8 then texto(">", 130, 172, 1, "y") end
    if G.menu.confirmar then
        marco(30, 80, 140, 30, "x", "y")
        textoC("GUARDAR Y SALIR AL MENU?", 100, 87, 1, "w")
        textoC("A SI      B NO", 100, 98, 1, "y")
    end
    textoC("A EQUIPAR   L1/R1 CAMBIAR   START VOLVER", 100, 188, 1, "U")
end

function Dib.mapa()
    color("x"); rect(0, 0, W, H)
    local a = G.area
    if a.tipo == "maz" then
        local n = a.n
        local d = MAZ[n]
        textoC(d.nombre, 100, 8, 1, "y")
        local cw, ch = 30, 24
        local x0, y0 = 100 - floor(d.w * cw / 2), 22 + floor((4 - d.h) * ch / 2)
        local tieneMapa = save.f[KEY.m[n]]
        local bruj = save.f[KEY.b[n]]
        for _, con in ipairs(d.lista) do
            local va, vb = G.vistaSala[Maz.clave(con.ax, con.ay)], G.vistaSala[Maz.clave(con.bx, con.by)]
            if tieneMapa or (va and vb) then
                local tp = con.tipo
                if tp == "a" or tp == "c" then color("u") elseif tp == "L" then color("y") else color("p") end
                local cx = x0 + (con.ax + con.bx) * cw / 2 + cw / 2
                local cy = y0 + (con.ay + con.by) * ch / 2 + ch / 2
                if con.ad == "e" then rect(floor(cx) - 3, floor(cy) - 2, 6, 4) else rect(floor(cx) - 2, floor(cy) - 3, 4, 6) end
            end
        end
        for ry = 0, d.h - 1 do for rx = 0, d.w - 1 do
            local code = d.salas[ry][rx]
            if code then
                local vista = G.vistaSala[Maz.clave(rx, ry)]
                local x, y = x0 + rx * cw + 2, y0 + ry * ch + 2
                if vista or tieneMapa then
                    color(vista and "u" or "K"); rect(x, y, cw - 4, ch - 4)
                    color(vista and "U" or "F"); rect(x + 2, y + 2, cw - 8, ch - 8)
                end
                if rx == a.rx and ry == a.ry and floor(G.t * 3) % 2 == 0 then lg.setColor(1, 1, 1, 1); sprC("maxi_ab1", x + cw / 2 - 2, y + ch / 2 - 2) end
                if bruj then
                    lg.setColor(1, 1, 1, 1)
                    if code == "J" and not save.f[KEY.e[n]] and n <= 8 then sprC("estrella", x + cw / 2 - 2, y + ch / 2 - 2)
                    elseif code == "J" and n == 9 then sprC("j_rey1", x + cw / 2 - 2, y + ch / 2 - 2, false, 0.5) end
                    if (code == "M" or code == "C" or code == "I" or code == "R" or code == "K") and not flag("c" .. n .. "_" .. rx .. "_" .. ry) then color("y"); rect(x + 3, y + 3, 3, 3) end
                end
            end
        end end
        textoC(G.mapaTxt1 or "", 100, 128, 1, "w")
        textoC(G.mapaTxt2 or "", 100, 140, 1, "u")
        if bruj then textoC("ESTRELLA = JEFE   PUNTO AMARILLO = TESORO", 100, 152, 1, "y") end
    else
        textoC("MAPA DEL VALLE", 100, 6, 2, "y")
        local x0, y0, cw, ch = 20, 22, 20, 16
        local meta = G.mapaMeta or 1
        local mx, my = MAZ[meta].mundo[1], MAZ[meta].mundo[2]
        for y = 0, 7 do for x = 0, 7 do
            local m = MUNDO[y][x]
            local vis = G.visit[y * 8 + x]
            local px, py = x0 + x * cw, y0 + y * ch
            if vis then color(REG[m.reg].mapa, 0.85) else color("K", 0.7) end
            rect(px + 1, py + 1, cw - 2, ch - 2)
            if vis then
                color(REG[m.reg].mapa, 0.85)
                if m.sal.e then rect(px + cw - 1, py + 6, 2, 4) end
                if m.sal.s then rect(px + 8, py + ch - 1, 4, 2) end
            end
        end end
        if floor(G.t * 3) % 2 == 0 then
            color("r")
            local px, py = x0 + mx * cw, y0 + my * ch
            rect(px, py, cw, 1); rect(px, py + ch - 1, cw, 1); rect(px, py, 1, ch); rect(px + cw - 1, py, 1, ch)
        end
        lg.setColor(1, 1, 1, 1)
        if floor(G.t * 4) % 2 == 0 then spr("maxi_ab1", x0 + a.sx * cw + 5, y0 + a.sy * ch + 3) end
        -- numeros de mazmorras ya vistas
        for n = 1, #MAZ do
            local m = MAZ[n]
            local x, y = m.mundo[1], m.mundo[2]
            if G.visit[y * 8 + x] then
                local hecho = (n <= 8) and save.f[KEY.e[n]]
                if hecho then spr("estrella", x0 + x * cw + 9, y0 + y * ch + 5) end
                texto((n <= 8) and num(n) or ((n == 10) and "T" or "C"), x0 + x * cw + 3, y0 + y * ch + 3, 1, hecho and "y" or "w")
            end
        end
        textoC(G.mapaTxt1 or "", 100, 154, 1, "w")
        textoC(G.mapaTxt2 or "", 100, 164, 1, "y")
        textoC("EL CUADRO ROJO ES TU SIGUIENTE META", 100, 176, 1, "u")
    end
    textoC("CUALQUIER BOTON PARA VOLVER", 100, 190, 1, "U")
end

-- ------------------------------------------------------------------ titulo y menus
local cvTitulo
function UI.crearTitulo()
    cvTitulo = lg.newCanvas(W, H)
    lg.setCanvas(cvTitulo)
    lg.clear(0, 0, 0, 1)
    for y = 0, H - 1 do
        local t = y / H
        lg.setColor(0.05 + 0.18 * t, 0.04 + 0.08 * t, 0.16 + 0.18 * t, 1)
        rect(0, y, W, 1)
    end
    local rg = love.math.newRandomGenerator(5)
    for k = 1, 90 do
        local b = 0.5 + rg:random() * 0.5
        lg.setColor(b, b, b * 1.05, 1)
        rect(rg:random(0, W - 1), rg:random(0, 120), 1, 1)
    end
    -- luna
    color("Y"); lg.circle("fill", 166, 30, 12); color("y", 0.5); lg.circle("fill", 162, 27, 3); lg.circle("fill", 170, 35, 2)
    -- montanas
    color("P"); lg.polygon("fill", 0, 140, 40, 95, 80, 140); lg.polygon("fill", 60, 140, 110, 88, 160, 140); lg.polygon("fill", 130, 140, 175, 100, 200, 125, 200, 140)
    color("h", 0.8); lg.polygon("fill", 104, 95, 110, 88, 116, 95); lg.polygon("fill", 36, 100, 40, 95, 44, 100)
    -- castillo sombra a lo lejos
    color("x"); rect(150, 88, 24, 22); rect(147, 80, 6, 30); rect(171, 80, 6, 30); rect(158, 74, 8, 36)
    color("m"); rect(161, 80, 2, 2); rect(150, 86, 1, 1); rect(173, 86, 1, 1)
    -- valle
    color("V"); lg.polygon("fill", 0, 200, 0, 150, 60, 132, 140, 138, 200, 128, 200, 200)
    color("v"); lg.polygon("fill", 0, 200, 0, 170, 80, 150, 200, 160, 200, 200)
    lg.setColor(1, 1, 1, 1)
    for k = 0, 9 do spr("B_muro", k * 21 - 4, 140 + (k % 3) * 4) end
    if MENU3 and MENU3.copiarFondo then MENU3.copiarFondo(cvTitulo) end   -- (menu) el fondo sin logo, para las letras que se mueven
    -- logo
    textoB("MAXI", 100 - floor(textoAncho("MAXI", 5) / 2), 8, 5, "y", "R")
    textoB("AVENTURA", 100 - floor(textoAncho("AVENTURA", 3) / 2), 38, 3, "c", "B")
    lg.setColor(1, 1, 1, 1)
    lg.setCanvas()
end
local RANURA_TXT = {"RANURA 1", "RANURA 2", "RANURA 3"}
function UI.irTitulo()
    G.estado = "titulo"
    save = nil
    G.ranura = nil
    G.menu.sel = G.menu.sel or 1
    G.menu.borrar = nil
    G.dialogo, G.celebra, G.fade, G.scroll, G.banner, G.finalT = nil, nil, nil, nil, nil, nil
    G.pista.t = 0
    G.slots = {}
    for i = 1, 3 do
        local s = Sav.cargar(i)
        if s then
            local est = 0
            for k = 1, 8 do if s.f["e" .. k] then est = est + 1 end end
            G.slots[i] = {cor = s.corMax / 2, est = est, txt = ((s.dif == 1) and "FACIL  " or "NORMAL  ") .. UI.tiempoTxt(s.tiempo), fin = s.fin}
        end
    end
    Snd.musica("titulo")
end
function Dib.titulo()
    lg.setColor(1, 1, 1, 1)
    lg.draw(cvTitulo, 0, 0)
    -- maxi y estrellas girando
    local bob = floor(sin(G.t * 2) * 2 + 0.5)
    spr("maxi_ab1", 85, 62 + bob, false, 3)
    for k = 1, 8 do
        local a = G.t * 0.6 + k * pi / 4
        sprC("estrella", 100 + cos(a) * 42, 76 + sin(a) * 14)
    end
    for i = 1, 3 do
        local y = 104 + (i - 1) * 26
        local sel = G.menu.sel == i
        marco(6, y, 188, 23, sel and "P" or "F", sel and "y" or "u", 0.95)
        local s = G.slots[i]
        lg.setColor(1, 1, 1, 1)
        if s then
            spr("cor_lleno", 14, y + 13)
            for k = 1, 8 do spr((k <= s.est) and "estrella" or "estrellaGris", 84 + (k - 1) * 13, y + 7) end
        end
    end
    for i = 1, 3 do
        local y = 104 + (i - 1) * 26
        local sel = G.menu.sel == i
        local s = G.slots[i]
        texto(RANURA_TXT[i], 12, y + 4, 1, sel and "y" or "w")
        if s then
            texto(num(s.cor), 23, y + 14, 1, "w")
            texto(s.txt, 36, y + 14, 1, "u")
            if s.fin then texto("FIN!", 48, y + 4, 1, "y") end
        else
            texto("NUEVA PARTIDA", 84, y + 9, 1, sel and "y" or "u")
        end
    end
    if G.menu.borrar then
        marco(26, 84, 148, 32, "x", "r")
        textoC("BORRAR LA " .. RANURA_TXT[G.menu.borrar] .. "?", 100, 92, 1, "w")
        textoC("A SI      B NO", 100, 103, 1, "y")
    end
    textoC("A JUGAR    X BORRAR    SELECT+START SALIR", 100, 186, 1, "u")
    -- texto("V2.0", 181, 2, 1, "u")   -- (2.0)   (antes)
    texto("V3.0", 181, 2, 1, "u")   -- (3.0)
end
function Dib.dificultad()
    lg.setColor(1, 1, 1, 1)
    lg.draw(cvTitulo, 0, 0)
    color("x", 0.6); rect(0, 0, W, H)
    textoC("ELIGE LA DIFICULTAD", 100, 62, 2, "y")
    -- local ops = {{"FACIL", "5 CORAZONES Y 1 POCION", "LOS ENEMIGOS PEGAN MENOS", "IDEAL PARA EMPEZAR"},   (antes)
    --              {"NORMAL", "3 CORAZONES", "UN RETO DE AVENTURERO", "PARA EXPERTOS"}}   (antes)
    local ops = V3.DIF_OPS   -- (3.0) sin tablas nuevas cada cuadro
    for i = 1, 2 do
        local y = 80 + (i - 1) * 50
        local sel = G.menu.dif == i
        marco(20, y, 160, 44, sel and "P" or "F", sel and "y" or "u")
        textoC(ops[i][1], 100, y + 5, 2, sel and "y" or "w")
        for k = 2, 4 do textoC(ops[i][k], 100, y + 10 + k * 7, 1, "w") end
    end
    textoC("A ELEGIR    B VOLVER", 100, 186, 1, "u")
end
function Dib.intro()
    lg.setColor(1, 1, 1, 1)
    lg.draw(cvTitulo, 0, 0)
    color("x", 0.55); rect(0, 0, W, H)
    local pag = G.menu.pag or 1
    lg.setColor(1, 1, 1, 1)
    if pag == 1 then
        sprC("j_rey1", 100, 76 + sin(G.t * 2) * 3, false, 2)
        for k = 1, 8 do local a = G.t + k * pi / 4; sprC("estrella", 100 + cos(a) * 30, 72 + sin(a) * 18) end
    elseif pag == 2 then
        spr("maxi_la1", 70, 60, false, 4)
    else
        spr("maxi_ab1", 40, 62, false, 2); sprC("abuelo", 150, 72, false, 2); sprC("i_bumeran", 90, 70); sprC("i_arco", 110, 70); sprC("i_varita", 100, 80)
    end
    marco(8, 116, 184, 66, "x", "u")
    local ls = G.introLineas
    if ls then for i, l in ipairs(ls) do texto(l, 14, 122 + (i - 1) * 9, 1, "w") end end
    textoC("A SEGUIR   START SALTAR", 100, 188, 1, "U")
end
function Dib.gameover()
    Dib.escena()
    color("x", 0.85); rect(0, 0, W, H)
    textoC("TE QUEDASTE SIN ENERGIA", 100, 60, 1, "r")
    lg.setColor(1, 1, 1, 0.6)
    spr("maxi_ab2", 90, 74, false, 2)
    -- local ops = {"SEGUIR", "GUARDAR Y SALIR"}   (antes)
    local ops = V3.PAUSA_OPS   -- (3.0) sin tabla nueva cada cuadro
    for i = 1, 2 do
        local sel = G.menu.go == i
        textoC(ops[i], 100, 110 + (i - 1) * 16, sel and 2 or 1, sel and "y" or "u")
    end
    textoC("NO TE RINDAS, MAXI!", 100, 160, 1, "w")
end
function Dib.final()
    lg.setColor(1, 1, 1, 1)
    lg.draw(cvTitulo, 0, 0)
    color("Y", 0.12 + 0.06 * sin(G.t * 2)); rect(0, 0, W, H)
    lg.setColor(1, 1, 1, 1)
    spr("maxi_ab1", 85, 56, false, 3)
    for k = 1, 8 do local a = G.t * 0.8 + k * pi / 4; sprC("estrella", 100 + cos(a) * 46, 78 + sin(a) * 13) end
    marco(10, 102, 180, 80, "x", "y", 0.92)
    textoC("FIN", 100, 108, 2, "y")
    textoC("MAXI RECUPERO LAS 8 ESTRELLAS!", 100, 124, 1, "w")
    textoC("EL VALLE BRILLA OTRA VEZ", 100, 133, 1, "w")
    textoC(G.finTxt or "", 100, 146, 1, "c")
    textoC("GRACIAS POR JUGAR", 100, 160, 1, "y")
    textoC("UN JUEGO DE MAXIMOTO GAMES", 100, 170, 1, "u")
    if G.menu.finT and G.menu.finT > 2 then textoC("A VOLVER AL MENU", 100, 188, 1, "U") end
end
function UI.irFinal()
    G.estado = "final"
    save.fin = true
    G.menu.finT = 0
    G.finTxt = "TIEMPO " .. UI.tiempoTxt(save.tiempo) .. "   CAIDAS " .. save.muertes
    Snd.musica("final")
    Sav.guardar()
end
function UI.empezar()
    G.estado = "juego"
    for k in pairs(G.yaPista) do G.yaPista[k] = nil end
    Mundo.visitados()
    P.dir = 1; P.inv = 1; P.atk = 0; P.giro = 0; P.carga = 0; P.kbt = 0
    G.jefe, G.celebra, G.fade, G.scroll, G.dialogo = nil, nil, nil, nil, nil
    if save.vida < 2 then save.vida = min(save.corMax, 6) end
    local pos = save.pos
    if pos.lugar == "maz" then Maz.entrar(pos.n, true)
    else Mundo.ir(pos.sx, pos.sy, pos.x, pos.y, 0, 0) end
    if save.tiempo < 2 then UI.pista("MUEVETE CON LA CRUCETA. A = ESPADA. ENTRA A LA CUEVA!", 5) end
end


-- =====================================================================
-- GUARDAR Y CARGAR (3 ranuras, copia de respaldo, carga tolerante)
-- =====================================================================
function Sav.nuevo(dif)
    local facil = dif == 1
    return {v = 1, dif = dif, corMax = facil and 10 or 6, vida = facil and 10 or 6, gemas = 0, bombas = 0, maxBombas = 8, flechas = 0, maxFlechas = 30,
        pociones = facil and 1 or 0, piezas = 0, it = {}, eq = facil and "pocion" or nil, llaves = {0, 0, 0, 0, 0, 0, 0, 0, 0, 0}, f = {},
        -- pos = {lugar = "mundo", sx = INICIO[1], sy = INICIO[2], x = 96, y = 112, n = 1}, tiempo = 0, muertes = 0, musica = true, fin = false}   (antes)
        pos = {lugar = "mundo", sx = INICIO[1], sy = INICIO[2], x = 96, y = 112, n = 1}, tiempo = 0, muertes = 0, musica = true, fin = false, doomsdays = 0, reyesFin = 0, doomsitas = 0,   -- (3.0) DOOMSDAY sobrevividos, REYES DEL FIN vencidos y DOOMSITAS
        v3vencidos = 0, v3cofres = 0, v3errantes = 0, v3logros = 0}   -- (3.0) contadores de LOGROS
end
local function serializar(v, sangria)
    local tv = type(v)
    if tv == "number" then return (v == floor(v)) and string.format("%d", v) or string.format("%.3f", v)
    elseif tv == "boolean" then return v and "true" or "false"
    elseif tv == "string" then return string.format("%q", v)
    elseif tv == "table" then
        local claves = {}
        for k in pairs(v) do if type(k) == "string" or type(k) == "number" then claves[#claves + 1] = k end end
        table.sort(claves, function(a, b)
            if type(a) == type(b) then return a < b end
            return type(a) == "number"
        end)
        local partes = {}
        for _, k in ipairs(claves) do
            local val = v[k]
            if type(val) ~= "function" then
                local kk = (type(k) == "number") and ("[" .. k .. "]") or (k:match("^[%a_][%w_]*$") and k or ("[" .. string.format("%q", k) .. "]"))
                partes[#partes + 1] = kk .. "=" .. serializar(val)
            end
        end
        return "{" .. table.concat(partes, ",") .. "}"
    end
    return "nil"
end
Sav.serializar = serializar
local function leerTexto(txt)
    if type(txt) ~= "string" or #txt < 2 then return nil end
    local fn = loadstring("return " .. txt)
    if not fn then return nil end
    setfenv(fn, {})
    local ok, t = pcall(fn)
    if ok and type(t) == "table" then return t end
    return nil
end
-- copia solo lo que tiene el tipo correcto; lo demas queda con su valor nuevo
local function sanear(t)
    local dif = (t.dif == 1) and 1 or 2
    local s = Sav.nuevo(dif)
    local function num_(k, a, b) if type(t[k]) == "number" and t[k] == t[k] then s[k] = clamp(floor(t[k]), a, b) end end
    num_("corMax", 6, 32); num_("vida", 0, 32); num_("gemas", 0, 999); num_("bombas", 0, 8); num_("flechas", 0, 30)
    num_("pociones", 0, 3); num_("piezas", 0, 3); num_("muertes", 0, 99999)
    num_("doomsdays", 0, 99999); num_("reyesFin", 0, 99999); num_("doomsitas", 0, 999)   -- (3.0)
    num_("v3vencidos", 0, 999999); num_("v3cofres", 0, 9999); num_("v3errantes", 0, 9999); num_("v3logros", 0, 63)   -- (3.0) LOGROS
    if s.corMax % 2 == 1 then s.corMax = s.corMax + 1 end
    s.vida = min(s.vida, s.corMax)
    if type(t.tiempo) == "number" and t.tiempo >= 0 then s.tiempo = t.tiempo end
    if type(t.musica) == "boolean" then s.musica = t.musica end
    if type(t.fin) == "boolean" then s.fin = t.fin end
    if type(t.it) == "table" then for k in pairs(ITEMS) do if t.it[k] == true then s.it[k] = true end end end
    if type(t.eq) == "string" and ITEMS[t.eq] and ITEMS[t.eq].b then s.eq = t.eq end
    if type(t.llaves) == "table" then for i = 1, 10 do if type(t.llaves[i]) == "number" then s.llaves[i] = clamp(floor(t.llaves[i]), 0, 9) end end end
    if type(t.f) == "table" then for k, v in pairs(t.f) do if type(k) == "string" and v == true then s.f[k] = true end end end
    local p = t.pos
    if type(p) == "table" then
        if p.lugar == "maz" and type(p.n) == "number" and MAZ[p.n] then s.pos.lugar = "maz"; s.pos.n = p.n end
        if type(p.sx) == "number" and type(p.sy) == "number" and p.sx >= 0 and p.sx <= 7 and p.sy >= 0 and p.sy <= 7 then s.pos.sx = floor(p.sx); s.pos.sy = floor(p.sy) end
        if type(p.x) == "number" and type(p.y) == "number" then s.pos.x = clamp(p.x, TS, PW - TS - 8); s.pos.y = clamp(p.y, TS, PH - TS - 8) end
    end
    if s.vida <= 0 then s.vida = min(s.corMax, 6) end
    return s
end
Sav.sanear = sanear
local function archivo(i) return "ranura" .. i .. ".lua" end
function Sav.cargar(i)
    local fs = love.filesystem
    local nombre = archivo(i)
    local t
    if fs.getInfo(nombre) then t = leerTexto(fs.read(nombre)) end
    if not t and fs.getInfo(nombre .. ".bak") then t = leerTexto(fs.read(nombre .. ".bak")) end
    if not t then return nil end
    return sanear(t)
end
function Sav.guardar()
    if not save or not G.ranura then return false end
    local txt = serializar(save)
    local fs = love.filesystem
    local nombre = archivo(G.ranura)
    local ok = pcall(function()
        fs.write(nombre .. ".bak", txt)
        fs.write(nombre, txt)
    end)
    G.ultGuardado = G.t
    G.guardados = (G.guardados or 0) + 1
    return ok
end
function Sav.guardarCada(seg)
    if (G.t - (G.ultGuardado or -99)) >= seg then Sav.guardar() end
end
function Sav.borrar(i)
    love.filesystem.remove(archivo(i))
    love.filesystem.remove(archivo(i) .. ".bak")
end

-- =====================================================================
-- CONTROLES: cada boton llega dos veces (control + teclado via gptk): filtro de eco
-- =====================================================================
local ECO = {t = {}, via = {}}
local TECLA_BOTON = {z = "a", space = "a", x = "b", backspace = "b", c = "x", v = "x", q = "l1", e = "r1", ["return"] = "start", kpenter = "start", escape = "back",
    up = "arriba", down = "abajo", left = "izq", right = "der"}
local PAD_BOTON = {a = "a", b = "b", x = "x", y = "x", leftshoulder = "l1", rightshoulder = "r1", start = "start", back = "back",
    dpup = "arriba", dpdown = "abajo", dpleft = "izq", dpright = "der"}
Ent.TECLA_BOTON, Ent.PAD_BOTON = TECLA_BOTON, PAD_BOTON
local function esEco(id, via)
    local ahora = love.timer.getTime()
    local t = ECO.t[id]
    if t and ECO.via[id] ~= via and ahora - t < 0.12 then ECO.t[id] = nil; return true end
    ECO.t[id] = ahora; ECO.via[id] = via
    return false
end
Ent.esEco = esEco
local kd = love.keyboard.isDown
function Ent.leer()
    local e = G.ent
    local a = kd("z") or kd("space")
    local ar, ab, iz, de = kd("up"), kd("down"), kd("left"), kd("right")
    -- local sticks = love.joystick.getJoysticks()   (antes: una tabla nueva cada cuadro)
    local sticks = V2.sticks   -- (2.0) lista guardada; cambia solo al conectar o quitar un control
    for i = 1, #sticks do
        local js = sticks[i]
        if js:isGamepad() then
            a = a or js:isGamepadDown("a")
            ar = ar or js:isGamepadDown("dpup"); ab = ab or js:isGamepadDown("dpdown")
            iz = iz or js:isGamepadDown("dpleft"); de = de or js:isGamepadDown("dpright")
            local ax, ay = js:getGamepadAxis("leftx"), js:getGamepadAxis("lefty")
            if ax < -0.45 then iz = true elseif ax > 0.45 then de = true end
            if ay < -0.45 then ar = true elseif ay > 0.45 then ab = true end
        end
    end
    local f = G.forzar
    if f then a = f.a or false; ar = f.arriba or false; ab = f.abajo or false; iz = f.izq or false; de = f.der or false end
    e.a, e.arriba, e.abajo, e.izq, e.der = a, ar, ab, iz, de
end
local function selectApretado()
    if kd("escape") then return true end
    -- local sticks = love.joystick.getJoysticks()   (antes)
    local sticks = V2.sticks   -- (2.0)
    for i = 1, #sticks do if sticks[i]:isGamepad() and sticks[i]:isGamepadDown("back") then return true end end
    return false
end
-- direcciones de los menus: al apretar y repitiendo si se mantiene
local REP = {dir = 0, t = 0}
function Ent.dirMenu(dt)
    local e = G.ent
    local d = 0
    if e.abajo then d = 1 elseif e.arriba then d = 2 elseif e.izq then d = 3 elseif e.der then d = 4 end
    if d == 0 then REP.dir = 0; return 0 end
    if d ~= REP.dir then REP.dir = d; REP.t = 0.34; return d end
    REP.t = REP.t - dt
    if REP.t <= 0 then REP.t = 0.12; return d end
    return 0
end

-- que hace cada boton en cada pantalla
local BOTON = {}
function BOTON.titulo(b)
    local m = G.menu
    if m.borrar then
        if b == "a" then Sav.borrar(m.borrar); m.borrar = nil; Snd.sonar(SFX.romper); UI.irTitulo()
        elseif b == "b" or b == "back" then m.borrar = nil; Snd.sonar(SFX.menu) end
        return
    end
    if (b == "a" or b == "start") and m.sel == 4 then V3.LG.pantalla(); return end   -- (logros) la pantalla de LOGROS
    if b == "a" or b == "start" then
        local s = Sav.cargar(m.sel)
        Snd.sonar(SFX.acepta)
        G.ranura = m.sel
        if s then save = s; Snd.musica(nil); UI.empezar()
        else G.estado = "dificultad"; m.dif = 1 end
    elseif b == "x" then
        if G.slots[m.sel] then m.borrar = m.sel; Snd.sonar(SFX.no) end
    end
end
function BOTON.dificultad(b)
    local m = G.menu
    if b == "a" or b == "start" then
        save = Sav.nuevo(m.dif)
        Sav.guardar()
        Snd.sonar(SFX.acepta)
        G.estado = "intro"; m.pag = 1
        G.introLineas = partir(HISTORIA[1], 41)
    elseif b == "b" or b == "back" then G.estado = "titulo"; G.ranura = nil; Snd.sonar(SFX.menu) end
end
function BOTON.intro(b)
    local m = G.menu
    if b == "a" then
        m.pag = m.pag + 1
        Snd.sonar(SFX.texto)
        if m.pag > #HISTORIA then Snd.musica(nil); UI.empezar() else G.introLineas = partir(HISTORIA[m.pag], 41) end
    elseif b == "start" then Snd.musica(nil); UI.empezar() end
end
function BOTON.juego(b)
    if G.fade or G.scroll or G.finalT then return end
    if G.celebra then
        if (b == "a" or b == "b") and G.celebra.t > 0.7 then G.celebra.t = G.celebra.dur end
        return
    end
    if b == "a" then
        if G.area.tipo == "cueva" and Cueva.cerca() then Cueva.hablar() else Jug.atacar() end
    elseif b == "b" then Jug.usar()
    elseif b == "x" then UI.abrirMapa()
    elseif b == "l1" then Jug.ciclar(-1)
    elseif b == "r1" then Jug.ciclar(1)
    elseif b == "start" then UI.abrirInventario() end
end
function BOTON.dialogo(b) if b == "a" or b == "b" then UI.avanzarDialogo() end end
function BOTON.tienda(b)
    if b == "a" then UI.comprar()
    elseif b == "b" or b == "start" or b == "back" then G.tienda = nil; G.estado = "juego"; Snd.sonar(SFX.menu) end
end
function BOTON.inventario(b)
    local m = G.menu
    if m.confirmar then
        if b == "a" then Sav.guardar(); Snd.sonar(SFX.acepta); UI.irTitulo()
        elseif b == "b" or b == "back" then m.confirmar = false end
        return
    end
    if b == "a" then
        if m.inv <= 6 then
            local id = ORDEN_B[m.inv]
            if Jug.tiene(id) then save.eq = id; Snd.sonar(SFX.acepta) else Snd.sonar(SFX.no) end
        elseif m.inv == 7 then
            save.musica = not save.musica
            local actual = G.musica
            G.musica = nil
            if save.musica then Snd.musica(actual) else if actual and MUS[actual] then MUS[actual]:stop() end; G.musica = actual end
            Snd.sonar(SFX.menu)
        elseif m.inv == 9 then V3.LG.pantalla()   -- (logros) la pantalla de LOGROS
        else m.confirmar = true; Snd.sonar(SFX.menu) end
    elseif b == "b" or b == "start" or b == "back" then G.estado = "juego"; Snd.sonar(SFX.menu)
    elseif b == "l1" then Jug.ciclar(-1)
    elseif b == "r1" then Jug.ciclar(1) end
end
function BOTON.mapa(b) G.estado = "juego"; Snd.sonar(SFX.menu) end
function BOTON.gameover(b)
    if b == "a" or b == "start" then
        if G.menu.go == 1 then Jug.revivir() else Sav.guardar(); UI.irTitulo() end
        Snd.sonar(SFX.acepta)
    end
end
function BOTON.final(b)
    if (b == "a" or b == "start") and (G.menu.finT or 0) > 2 then UI.irTitulo() end
end
local DIR_MENU = {}
function DIR_MENU.titulo(d)
    if G.menu.borrar then return end
    -- if d == 1 then G.menu.sel = G.menu.sel % 3 + 1; Snd.sonar(SFX.menu) elseif d == 2 then G.menu.sel = (G.menu.sel + 1) % 3 + 1; Snd.sonar(SFX.menu) end   (antes)
    if d == 1 then G.menu.sel = G.menu.sel % 4 + 1; Snd.sonar(SFX.menu) elseif d == 2 then G.menu.sel = (G.menu.sel + 2) % 4 + 1; Snd.sonar(SFX.menu) end   -- (logros) 3 ranuras + LOGROS
end
function DIR_MENU.dificultad(d) if d == 1 or d == 2 then G.menu.dif = 3 - G.menu.dif; Snd.sonar(SFX.menu) end end
function DIR_MENU.tienda(d)
    local tn = G.tienda
    if d == 1 then tn.sel = tn.sel % #tn.lista + 1; Snd.sonar(SFX.menu) elseif d == 2 then tn.sel = (tn.sel - 2) % #tn.lista + 1; Snd.sonar(SFX.menu) end
end
function DIR_MENU.inventario(d)
    local m = G.menu
    if m.confirmar then return end
    local s = m.inv
    if s <= 6 then
        local c, r = (s - 1) % 3, floor((s - 1) / 3)
        if d == 3 then c = (c + 2) % 3 elseif d == 4 then c = (c + 1) % 3
        elseif d == 2 then r = 0
        -- elseif d == 1 then if r == 0 then r = 1 else m.inv = (c == 2) and 8 or 7; Snd.sonar(SFX.menu); return end end   (antes)
        elseif d == 1 then if r == 0 then r = 1 else m.inv = (c == 2) and 8 or ((c == 1) and 9 or 7); Snd.sonar(SFX.menu); return end end   -- (logros)
        m.inv = r * 3 + c + 1
    else
        -- if d == 2 then m.inv = (s == 7) and 4 or 6   (antes)
        -- elseif d == 3 or d == 4 then m.inv = (s == 7) and 8 or 7 end   (antes)
        -- (logros) abajo hay 3: MUSICA (7), LOGROS (9) y GUARDAR Y SALIR (8), de izquierda a derecha
        if d == 2 then m.inv = (s == 7) and 4 or ((s == 9) and 5 or 6)
        elseif d == 4 then m.inv = (s == 7) and 9 or ((s == 9) and 8 or 7)
        elseif d == 3 then m.inv = (s == 7) and 8 or ((s == 9) and 7 or 9) end
    end
    Snd.sonar(SFX.menu)
end
function DIR_MENU.gameover(d) if d == 1 or d == 2 then G.menu.go = 3 - G.menu.go; Snd.sonar(SFX.menu) end end

function Ent.boton(b)
    if b == "start" and selectApretado() then
        Sav.guardar()
        love.event.quit()
        return
    end
    G.ultBoton = b
    local f = BOTON[G.estado]
    if f then f(b) end
end
function love.keypressed(k)
    local id = TECLA_BOTON[k]
    if not id then return end
    if esEco(id, "tecla") then return end
    if id == "arriba" or id == "abajo" or id == "izq" or id == "der" then return end
    Ent.boton(id)
end
function love.gamepadpressed(js, b)
    local id = PAD_BOTON[b]
    if not id then return end
    if esEco(id, "control") then return end
    if id == "arriba" or id == "abajo" or id == "izq" or id == "der" then return end
    Ent.boton(id)
end

-- =====================================================================
-- LOVE: cargar, actualizar, dibujar
-- =====================================================================
-- =====================================================================
-- (2.0) ACTUALIZACION 2.0: SUPER CHISPA, COMBO, MEJORAS de la tienda
-- =====================================================================
V2.sticks = {}
function V2.revisarSticks() V2.sticks = love.joystick.getJoysticks() end
function love.joystickadded() V2.revisarSticks() end
function love.joystickremoved() V2.revisarSticks() end
V2.revisarSticks()
function V2.revisar() V2.iman = save and save.f.v2iman or false end
V2.COLS = {"y", "c", "m", "l", "Y"}
V2.TXT = {}   -- textos de COMBO ya armados (no se crean cada vez)
V2.flot = {s = nil, t = 0, x = 0, y = 0, col = "y"}
function V2.paso(dt)
    V2.revisar()
    if V2.super > 0 then
        V2.super = max(0, V2.super - dt)
        if rnd() < 0.6 then
            local a = rnd() * pi * 2
            Part.nueva(P.x + 4 + cos(a) * 6, P.y + 4 + sin(a) * 6, cos(a) * 12, sin(a) * 12 - 10, 0.35, V2.COLS[rnd(#V2.COLS)], 1, 0)
        end
        if V2.super == 0 then UI.pista("SE ACABO LA SUPER CHISPA", 1.5) end
    end
    if V2.flot.t > 0 then V2.flot.t = V2.flot.t - dt; V2.flot.y = V2.flot.y - 14 * dt end
end
-- vences enemigos seguidos (menos de 2.5 seg entre uno y otro): COMBO X3, X4... y gemas de premio
function V2.combo(x, y)
    if G.t - V2.comboT < 2.5 then V2.comboN = V2.comboN + 1 else V2.comboN = 1 end
    V2.comboT = G.t
    local n = V2.comboN
    if n >= 3 then
        local k = min(n, 30)
        local t = V2.TXT[k]
        if not t then t = "COMBO X" .. k .. "!"; V2.TXT[k] = t end
        local f = V2.flot
        f.s, f.t, f.x, f.y, f.col = t, 1.1, clamp(x - floor(textoAncho(t, 1) / 2), 2, PW - textoAncho(t, 1) - 2), max(2, y - 12), V2.COLS[(k - 3) % #V2.COLS + 1]
        Pick.nuevo((n >= 6) and "gemaAzul" or "gema", x, y - 6, 8)
        Part.estallido(x, y, "Y", 8)
    end
end
function V2.dibujar(ox, oy)
    local f = V2.flot
    if f.t > 0 and f.s then textoB(f.s, floor(f.x) + ox, floor(f.y) + oy, 1, f.col, "x") end
end

function love.load()
    lg.setDefaultFilter("nearest", "nearest")
    love.graphics.setLineStyle("rough")
    ARTE.crearFuente()
    ARTE.crearTodo()
    canvas = lg.newCanvas(W, H)
    cvA = lg.newCanvas(PW, PH)
    cvB = lg.newCanvas(PW, PH)
    G.cv = cvA
    Snd.crear()
    Mundo.iniciar()
    UI.crearTitulo()
    love.resize(lg.getDimensions())
    G.menu.sel = 1
    UI.irTitulo()
end
function love.resize(w, h)
    escala = min(w / W, h / H)
    offX = floor((w - W * escala) / 2)
    offY = floor((h - H * escala) / 2)
end
local MENUS = {titulo = true, dificultad = true, tienda = true, inventario = true, gameover = true}
function Juego.paso(dt)
    G.t = G.t + dt
    local est = G.estado
    if est == "juego" then Juego.actualizar(dt)
    else
        Ent.leer()
        if MENUS[est] then
            local d = Ent.dirMenu(dt)
            if d > 0 and DIR_MENU[est] then DIR_MENU[est](d) end
        end
        if est == "dialogo" and G.dialogo then G.dialogo.t = G.dialogo.t + dt; Part.actualizar(dt)
        elseif est == "tienda" and G.tienda then G.tienda.msgT = G.tienda.msgT - dt
        elseif est == "final" then G.menu.finT = (G.menu.finT or 0) + dt end
    end
end
function love.update(dt)
    dt = min(dt, 0.25)
    G.acum = G.acum + dt
    local n = 0
    while G.acum >= PASO and n < 4 do
        Juego.paso(PASO)
        G.acum = G.acum - PASO
        n = n + 1
    end
    if n >= 4 then G.acum = 0 end
end
local DIBUJO = {titulo = Dib.titulo, dificultad = Dib.dificultad, intro = Dib.intro, juego = Dib.escena, dialogo = Dib.dialogo,
    tienda = Dib.tienda, inventario = Dib.inventario, mapa = Dib.mapa, gameover = Dib.gameover, final = Dib.final}
function love.draw()
    lg.setCanvas(canvas)
    lg.clear(0, 0, 0, 1)
    lg.setColor(1, 1, 1, 1)
    DIBUJO[G.estado]()
    lg.setColor(1, 1, 1, 1)
    lg.setCanvas()
    lg.clear(0, 0, 0, 1)
    lg.draw(canvas, offX, offY, 0, escala, escala)
end
function love.quit()
    if save then Sav.guardar() end
end

-- =====================================================================
-- (3.0) ACTUALIZACION 3.0 "DOOMSDAY" (Maximo: "anadele MUCHAS cosas y un evento de DOOMSDAY",
--       "hazlo como una pelicula", "hazlo bien chido")
--   * DOOMSDAY = ECLIPSE OSCURO: de vez en cuando, al llegar a una pantalla del valle, empieza una
--     ESCENA DE CINE: barras negras, la camara tiembla y EL REY DEL FIN (robot rey de armadura azul,
--     corona dorada y ojos rojos) dice "HA LLEGADO EL DOOMSDAY". El cielo se pone rojo y oscuro,
--     suena una sirena y salen muchas SOMBRITAS. Aguanta la cuenta: +150 GEMAS y la ESPADA DOOMSDAY.
--     Despues EL REY DEL FIN baja como jefe final: si lo vences, +250 GEMAS y 5 DOOMSITAS.
--   * DOOMSITA: cristal rojo y morado que brilla. Lo sueltan las SOMBRITAS y EL REY DEL FIN.
--     Con DOOMSITAS se compran cosas EXCLUSIVAS: ESCUDO DOOMSDAY y TRAJE DOOMSDAY.
--   * Enemigo nuevo: SOMBRITA (te persigue volando). Jefe nuevo: EL REY DEL FIN.
--   * Cosas nuevas que sueltan los enemigos: RELOJ DE ARENA (congela a todos) y CORAZON DORADO.
--   * 4 mejoras nuevas con gemas: CORAZON EXTRA, AMULETO DE VIDA, GIRO RAPIDO y BOLSA DE SUERTE.
--   * Evento chiquito: LLUVIA DE GEMAS.
-- Todo va en la tabla global V3 (el archivo ya tiene muchas variables locales).
-- =====================================================================
V3 = V3 or {}
V3.DD_CUENTA = 50          -- segundos del eclipse
V3.DD_PREMIO = 150
V3.REY_PREMIO = 250
V3.REY_DOOMSITAS = 5
V3.DD_CADA = 480           -- 8 minutos en el valle sin DOOMSDAY: el siguiente lo trae seguro
V3.DD_PROB = 0.03          -- si no, 3% en cada pantalla nueva del valle (despues de 1.5 min)
V3.sinDD = 0
V3.amuT = 0
V3.dd = {activo = false}
V3.cine = nil              -- escena de cine que se esta viendo

-- ---- dibujos nuevos (se meten al atlas al iniciar)
S.v3_reloj = {"kkkkkkk", "kyYYYyk", ".kyYyk.", "..kyk..", ".kyYyk.", "kyyyyyk", "kkkkkkk"}
S.v3_corD = {".kk.kk.", "kyYkyyk", "kyYyyyk", ".kyyyk.", "..kyk..", "...k..."}
S.v3_amuleto = {"..kkk..", ".k...k.", ".k...k.", "..kkk..", ".kmmmk.", ".kmWmk.", "..kkk.."}
S.v3_corona = {"y..y..y", "yy.y.yy", "yyyyyyy", "yrywyry", "yyyyyyy"}
S.v3_doomsita = {"...k...", "..kWk..", ".kmrpk.", "kmrrppk", ".krRPk.", "..kPk..", "...k..."}
S.v3_escudo = {"kkkkkkk", "kBbbbBk", "kbrWrbk", "kbrrrbk", ".kbrbk.", "..kbk..", "...k..."}
S.v3_traje = {".kkkkk.", "kbBBBbk", "kbrbrbk", ".kbbbk.", "kbBbBbk", "kb.k.bk", ".k...k."}
do
    local t = {}
    for i, f in ipairs(S.i_espada) do t[i] = f:gsub("c", "r"):gsub("y", "o") end
    S.v3_espadaDD = t
end
PK_SPR.v3reloj, PK_SPR.v3corD, PK_SPR.v3doomsita = "v3_reloj", "v3_corD", "v3_doomsita"

-- ---- enemigo nuevo: SOMBRITA (usa el dibujo del espiritu)
ETIPO.sombrita = {hp = 2, vel = 30, dano = 2, spr = "espi", vuela = true, nombre = "SOMBRITA"}
function IA.sombrita(e, dt)
    e.oculto = false
    e.alfa = 0.85
    local dx, dy = P.x - e.x, P.y - e.y
    local d = max(1, sqrt(dx * dx + dy * dy))
    Ene.mover(e, dx / d * e.vel * dt, dy / d * e.vel * dt)
end

-- ---- mejoras nuevas de las tiendas (se compran una vez y duran para siempre)
PRODUCTOS.v3corazon = {nombre = "CORAZON EXTRA", precio = 120, icono = "contenedor", unaVez = "v3corazon", info = "UN CORAZON MAS PARA SIEMPRE"}
PRODUCTOS.v3amuleto = {nombre = "AMULETO DE VIDA", precio = 90, icono = "v3_amuleto", unaVez = "v3amuleto", info = "RECUPERAS VIDA POCO A POCO"}
PRODUCTOS.v3giro = {nombre = "GIRO RAPIDO", precio = 70, icono = "i_espada", unaVez = "v3giro", info = "EL GIRO (MANTEN A) CARGA MAS RAPIDO"}
PRODUCTOS.v3suerte2 = {nombre = "BOLSA DE SUERTE", precio = 200, icono = "gemaRoja", unaVez = "v3suerte2", info = "A VECES LAS GEMAS VALEN DOBLE"}
-- EXCLUSIVOS DEL DOOMSDAY: se pagan con DOOMSITAS
PRODUCTOS.v3escudo = {nombre = "ESCUDO DOOMSDAY", precio = 6, doomsita = true, icono = "v3_escudo", unaVez = "v3escudo", info = "TE PEGAN MENOS. SE PAGA CON DOOMSITAS"}
PRODUCTOS.v3traje = {nombre = "TRAJE DOOMSDAY", precio = 10, doomsita = true, icono = "v3_traje", unaVez = "v3traje", info = "BRILLAS Y CORRES MAS. CON DOOMSITAS"}
table.insert(CUEVAS.tienda1.tienda, "v3corazon")
table.insert(CUEVAS.tienda2.tienda, "v3amuleto")
table.insert(CUEVAS.tienda3.tienda, "v3giro")
table.insert(CUEVAS.tienda4.tienda, "v3suerte2")
table.insert(CUEVAS.tienda1.tienda, "v3escudo")
table.insert(CUEVAS.tienda2.tienda, "v3traje")
function V3.alComprar(id)
    if id == "v3corazon" then save.corMax = min(32, save.corMax + 2); save.vida = save.corMax end
end
V3.comprarBase = UI.comprar
function UI.comprar()
    local tn = G.tienda
    local id = tn.lista[tn.sel]
    local p = PRODUCTOS[id]
    if not p.doomsita then return V3.comprarBase() end
    if flag(p.unaVez) then UI.tiendaMsg("YA ES TUYO!"); Snd.sonar(SFX.no); return end
    local tiene = save.doomsitas or 0
    if tiene < p.precio then UI.tiendaMsg("TE FALTAN " .. (p.precio - tiene) .. " DOOMSITAS"); Snd.sonar(SFX.no); return end
    save.doomsitas = tiene - p.precio
    marcar(p.unaVez)
    UI.tiendaMsg("GRACIAS! COMPRASTE " .. p.nombre)
    Snd.sonar(SFX.item)
    Sav.guardar()
end
V3.tiendaBase = Dib.tienda
function Dib.tienda()
    V3.tiendaBase()
    local tn = G.tienda
    local hay = false
    for i, id in ipairs(tn.lista) do
        local p = PRODUCTOS[id]
        if p.doomsita then   -- el precio va en DOOMSITAS, no en gemas
            hay = true
            local y = 54 + (i - 1) * ((#tn.lista > 6) and 11 or ((#tn.lista > 5) and 13 or 15))
            color((i == tn.sel) and "P" or "x"); rect(145, y + 1, 9, 9)
            lg.setColor(1, 1, 1, 1); spr("v3_doomsita", 146, y + 2)
        end
    end
    if hay then
        lg.setColor(1, 1, 1, 1); spr("v3_doomsita", 60, 139)
        texto("TIENES " .. num(save.doomsitas or 0) .. " DOOMSITAS", 70, 140, 1, "m")
    end
end
DIBUJO.tienda = Dib.tienda   -- la tabla de pantallas guarda la funcion vieja: poner la nueva
function V3.giroT() return flag("v3giro") and 0.35 or 0.6 end
V3.sumarGemasBase = Jug.sumarGemas
function Jug.sumarGemas(n)
    if flag("v3suerte2") and rnd() < 0.3 then n = n * 2 end
    V3.sumarGemasBase(n)
end
V3.danarBase = Jug.danar
function Jug.danar(d, fx, fy)
    if flag("v3escudo") and d > 1 then d = d - 1 end   -- ESCUDO DOOMSDAY
    V3.danarBase(d, fx, fy)
end
V3.jugDibBase = Jug.dibujar
function Jug.dibujar(ox, oy)
    if flag("v3traje") and not (P.inv > 0 and floor(P.inv * 14) % 2 == 0) then   -- TRAJE DOOMSDAY: brillo azul y rojo
        local x, y = floor(P.x) + ox + 4, floor(P.y) + oy + 3
        local pul = 0.5 + 0.5 * sin(G.t * 5)
        lg.setColor(0.25, 0.45, 1, 0.22 + 0.12 * pul); lg.circle("fill", x, y, 8)
        lg.setColor(1, 0.2, 0.3, 0.25 * pul); lg.circle("fill", x, y, 5)
    end
    V3.jugDibBase(ox, oy)
end

-- ---- sonidos nuevos
V3.sndBase = Snd.crear
function Snd.crear()
    V3.sndBase()
    local h = Snd.hacer
    SFX.v3sirena = h({{450, 900, 0.4, "c", 0.11}, {900, 450, 0.4, "c", 0.11}, {450, 900, 0.4, "c", 0.11}, {900, 450, 0.4, "c", 0.11}})
    SFX.v3reloj = h({{1200, 600, 0.3, "t", 0.3}})
    SFX.v3rey = h({{70, 50, 0.5, "c", 0.3, 0.6}, {140, 60, 0.6, "c", 0.25, 1}})
    SFX.v3doomsita = h({{900, 1800, 0.06, "t", 0.25}, {1800, 2400, 0.1, "t", 0.2}})
end

-- ---- cosas que sueltan los enemigos
V3.matarBase = Ene.matar
function Ene.matar(e)
    V3.matarBase(e)
    if e.mini then return end
    if e.tipo == "sombrita" and rnd() < 0.4 then Pick.nuevo("v3doomsita", e.x + e.w / 2, e.y + e.h / 2, 10); return end
    local r = rnd()
    if r < 0.025 then Pick.nuevo("v3reloj", e.x + e.w / 2, e.y + e.h / 2, 9)
    elseif r < 0.045 then Pick.nuevo("v3corD", e.x + e.w / 2, e.y + e.h / 2, 9) end
end
V3.tomarBase = Pick.tomar
function Pick.tomar(k)
    if k.tomado or k.abierto then return end
    if k.tipo == "v3reloj" then
        k.tomado = true
        local l = Ene.lista
        for i = 1, #l do if not l[i].muerto then l[i].aturdido = 5 end end
        Snd.sonar(SFX.v3reloj)
        UI.pista("RELOJ DE ARENA! LOS ENEMIGOS SE CONGELAN", 2.5)
    elseif k.tipo == "v3corD" then
        k.tomado = true
        save.vida = save.corMax
        Snd.sonar(SFX.corazon)
        UI.pista("CORAZON DORADO! TODA TU VIDA SE LLENO", 2.5)
    elseif k.tipo == "v3doomsita" then
        k.tomado = true
        save.doomsitas = min(999, (save.doomsitas or 0) + 1)
        Snd.sonar(SFX.v3doomsita)
        Part.estallido(k.x, k.y, "m", 6)
        UI.pistaUnaVez("v3doomsita", "UNA DOOMSITA! CON ELLAS COMPRAS COSAS EXCLUSIVAS EN LAS TIENDAS", 3)
    else
        V3.tomarBase(k)
    end
end

-- ---- ESCENAS DE CINE: mientras se ven, el juego se queda quieto (nadie te puede pegar)
-- modo: "entra" (baja del cielo), "habla", "cae" (lo venciste)
function V3.verCine(modo, titulo, frases, dur, alFin)
    V3.cine = {modo = modo, titulo = titulo, frases = frases, dur = dur, t = 0, alFin = alFin}
    G.banner = nil
    G.temblor = 0.3
end
V3.juegoBase = Juego.actualizar
function Juego.actualizar(dt)
    local c = V3.cine
    if c and V3.dd.area and G.area ~= V3.dd.area then V3.cancelarDD(); c = nil end   -- cambiaste de lugar
    if c and not G.fade and not G.scroll and not G.celebra then
        save.tiempo = save.tiempo + dt
        if G.pista.t > 0 then G.pista.t = G.pista.t - dt end
        G.temblor = max((c.modo == "habla") and 0.04 or 0.1, G.temblor - dt)   -- la camara tiembla
        Part.actualizar(dt)
        c.t = c.t + dt
        if c.modo == "cae" and floor(c.t * 8) ~= floor((c.t - dt) * 8) then
            Part.estallido(PW / 2 + rnd(-20, 20), HUD + 60 + rnd(-30, 30), (rnd() < 0.5) and "b" or "y", 6)
        end
        if c.t >= c.dur then
            V3.cine = nil
            G.temblor = 0
            if c.alFin then c.alFin() end
        end
        return
    end
    V3.juegoBase(dt)
end

-- ---- cada paso del juego (va junto con el de la 2.0)
V3.v2paso = V2.paso
function V2.paso(dt)
    V3.v2paso(dt)
    V3.paso(dt)
end
function V3.paso(dt)
    if not save then return end
    if not V3.novVista then   -- NOVEDADES 3.0 (una vez al entrar a jugar)
        V3.novVista = true
        -- UI.pista("NUEVO 3.0: EVENTO DOOMSDAY CON EL REY DEL FIN, DOOMSITAS Y MEJORAS NUEVAS", 6)   (antes)
        -- UI.pista("NUEVO: LOGROS Y TEXTURAS NUEVAS! GANA PUNTOS MAXIMOT EN EL INVENTARIO", 6)   -- (logros) (texturas)   (antes)
        UI.pista("NUEVO 4.0: CHOQUE DE PLANETAS, FORJA (START) Y COFRES!", 6)   -- (4.0)
    end
    -- AMULETO DE VIDA: medio corazon cada 15 segundos
    if flag("v3amuleto") and save.vida < save.corMax then
        V3.amuT = V3.amuT + dt
        if V3.amuT >= 15 then
            V3.amuT = 0
            save.vida = min(save.corMax, save.vida + 1)
            Part.estallido(P.x + 4, P.y, "m", 5)
        end
    end
    local dd = V3.dd
    if not dd.activo then
        if G.area and G.area.tipo == "mundo" then V3.sinDD = V3.sinDD + dt end
        return
    end
    if G.area ~= dd.area then V3.cancelarDD(); return end   -- caiste o cambiaste de lugar
    if dd.fase == "rey" then
        -- ya sobreviviste: ahora EL REY DEL FIN habla y baja a pelear
        if dd.reyT then
            dd.reyT = dd.reyT - dt
            if dd.reyT <= 0 then
                dd.reyT = nil
                V3.verCine("habla", "EL REY DEL FIN", {"BASTA!", "YO MISMO", "TE VENCERE!"}, 3, function()
                    Jefe.crear("reyfin", 0)
                    UI.banner("EL REY DEL FIN BAJA A PELEAR!", 2.5)
                end)
            end
        end
        return
    end
    if dd.fase ~= "eclipse" then return end
    dd.t = dd.t - dt
    local s = ceil(dd.t)
    if s ~= dd.seg then
        dd.seg = s
        if s <= 5 and s > 0 then Snd.sonar(SFX.menu) end
        if s == 20 then Snd.sonar(SFX.v3sirena) end
    end
    if dd.t <= 0 then V3.sobrevivio(); return end
    -- oleadas de SOMBRITAS (y enemigos del lugar)
    dd.olaT = dd.olaT - dt
    if dd.olaT <= 0 then
        dd.olaT = (dd.t < 20) and 1.8 or 2.4
        if Ene.vivos() < 7 then
            local x, y = Area.puntoLibre(60)
            local reg = G.area.reg or "B"
            if rnd() < 0.6 then Ene.nuevo("sombrita", x, y, reg)
            else local tipos = REG_ENE[reg] or REG_ENE.B; Ene.nuevo(tipos[rnd(1, #tipos)], x, y, reg) end
            Part.estallido(x + 4, y + 4, "P", 8)
        end
    end
end

-- ---- empieza al llegar a una pantalla del valle
V3.poblarBase = Area.poblar
function Area.poblar()
    V3.poblarBase()
    local a = G.area
    if not save or not a or a.tipo ~= "mundo" or V3.dd.activo then return end
    if a.sx == INICIO[1] and a.sy == INICIO[2] then return end
    local forzar = V3.forzar
    V3.forzar = nil
    if forzar == "dd" or (forzar == nil and Jug.estrellas() >= 1 and (V3.sinDD >= V3.DD_CADA or (V3.sinDD >= 90 and rnd() < V3.DD_PROB))) then
        V3.empezarDD()
    elseif forzar == "lluvia" or (forzar == nil and rnd() < 0.04) then
        for k = 1, 8 do
            local x, y = Area.puntoLibre(16)
            Pick.nuevo((k == 1) and "gemaAzul" or "gema", x + 4, y + 4, 12)
        end
        UI.banner("LLUVIA DE GEMAS!", 2)
        Snd.sonar(SFX.secreto)
    end
end
function V3.empezarDD()
    local dd = V3.dd
    dd.activo, dd.fase, dd.gano, dd.reyT = true, "aviso", false, nil
    dd.area = G.area
    dd.t = V3.DD_CUENTA
    dd.seg = V3.DD_CUENTA + 1
    dd.olaT = 0.5
    V3.sinDD = 0
    Snd.sonar(SFX.v3sirena)
    Snd.sonar(SFX.v3rey)
    -- escena de cine: EL REY DEL FIN aparece grande
    V3.verCine("entra", "!! DOOMSDAY !!", {"HA LLEGADO", "EL DOOMSDAY!"}, 3.5, function()
        dd.fase = "eclipse"
        G.temblor = 0.4
        Snd.sonar(SFX.bomba)
        UI.pista("AGUANTA HASTA QUE LA CUENTA LLEGUE A 0!", 3)
    end)
end
function V3.limpiarSombras()
    local l = Ene.lista
    for i = 1, #l do
        local e = l[i]
        if not e.muerto then e.muerto = true; Part.estallido(e.x + 4, e.y + 4, "P", 6) end
    end
    for i = 1, NPROJ do local p = Proj.lista[i]; if p.activo and not p.amigo then p.activo = false end end
end
function V3.cancelarDD()
    V3.dd.activo = false
    V3.dd.reyT = nil
    V3.cine = nil
end
-- se acabo la cuenta: SOBREVIVISTE (premio grande) y despues baja EL REY DEL FIN
function V3.sobrevivio()
    local dd = V3.dd
    dd.fase, dd.gano, dd.reyT = "rey", true, 0.6
    V3.limpiarSombras()
    save.doomsdays = (save.doomsdays or 0) + 1
    save.gemas = min(999, save.gemas + V3.DD_PREMIO)
    local nueva = not flag("v3espadaDD")
    marcar("v3espadaDD")
    G.temblor = 0.3
    UI.celebrar(nueva and "v3_espadaDD" or "gemaRoja", "SOBREVIVISTE AL DOOMSDAY!",
        "+" .. V3.DD_PREMIO .. " GEMAS" .. (nueva and " / NUEVA: ESPADA DOOMSDAY (PEGA MAS FUERTE)" or ""), true)
    Sav.guardar()
end
function V3.vencioRey()
    local dd = V3.dd
    dd.activo, dd.reyT = false, nil
    save.reyesFin = (save.reyesFin or 0) + 1
    save.gemas = min(999, save.gemas + V3.REY_PREMIO)
    save.doomsitas = min(999, (save.doomsitas or 0) + V3.REY_DOOMSITAS)
    marcar("v3coronaRey")
    if save.vida < save.corMax then save.vida = save.corMax end
    Snd.musica("mundo")
    UI.celebrar("v3_corona", "DERROTASTE AL REY DEL FIN!", "+" .. V3.REY_PREMIO .. " GEMAS Y " .. V3.REY_DOOMSITAS .. " DOOMSITAS. / TUS CORAZONES SE LLENARON", true)
    Sav.guardar()
end

-- no se puede huir del eclipse
V3.salirBase = Area.salir
function Area.salir(dir)
    if V3.dd.activo and G.area == V3.dd.area then
        P.x = clamp(P.x, 0, PW - 8); P.y = clamp(P.y, 0, PH - 8)
        if (V3.huirT or -9) < G.t then V3.huirT = G.t + 2; UI.pista("EL ECLIPSE NO TE DEJA SALIR! AGUANTA!", 2) end
        return
    end
    V3.salirBase(dir)
end
V3.cuevaBase = Area.entrarCueva
function Area.entrarCueva()
    if V3.dd.activo then
        if (V3.huirT or -9) < G.t then V3.huirT = G.t + 2; UI.pista("EL ECLIPSE NO TE DEJA ENTRAR! AGUANTA!", 2) end
        return
    end
    V3.cuevaBase()
end
V3.mazBase = Maz.entrar
function Maz.entrar(n, directo)
    if V3.dd.activo and not directo then
        if (V3.huirT or -9) < G.t then V3.huirT = G.t + 2; UI.pista("EL ECLIPSE NO TE DEJA ENTRAR! AGUANTA!", 2) end
        return
    end
    V3.mazBase(n, directo)
end

-- ---- EL REY DEL FIN: robot rey gigante con ARMADURA AZUL y detalles de metal, corona dorada y ojos rojos.
-- Se dibuja con rectangulos, circulos y triangulos. cx, cy = centro del cuerpo; s = tamano; a = transparencia.
function V3.dibRey(cx, cy, s, a, rojo)
    local function r_(x, y, w, h) rect(floor(cx + x * s), floor(cy + y * s), w * s, h * s) end
    local m = rojo and 0.45 or 0
    -- piernas y pies
    lg.setColor(0.10 + m, 0.17, 0.42, a); r_(-12, 10, 8, 11); r_(4, 10, 8, 11)
    lg.setColor(0.55 + m, 0.60, 0.70, a); r_(-12, 14, 8, 2); r_(4, 14, 8, 2)
    lg.setColor(0.06 + m, 0.09, 0.24, a); r_(-14, 19, 11, 4); r_(3, 19, 11, 4)
    -- brazos y punos de metal
    lg.setColor(0.13 + m, 0.22, 0.52, a); r_(-25, -7, 8, 17); r_(17, -7, 8, 17)
    lg.setColor(0.55 + m, 0.60, 0.70, a); r_(-25, 1, 8, 2); r_(17, 1, 8, 2)
    lg.setColor(0.42 + m, 0.46, 0.56, a); r_(-26, 8, 10, 7); r_(16, 8, 10, 7)
    -- cuerpo: armadura azul
    lg.setColor(0.12 + m, 0.22, 0.55, a); r_(-16, -11, 32, 23)
    lg.setColor(0.22 + m, 0.40, 0.80, a); r_(-11, -7, 22, 13)
    lg.setColor(0.55 + m, 0.60, 0.70, a); r_(-16, 9, 32, 3); r_(-14, -10, 2, 2); r_(12, -10, 2, 2); r_(-14, 5, 2, 2); r_(12, 5, 2, 2)
    -- hombreras con borde de metal
    lg.setColor(0.55 + m, 0.60, 0.70, a)
    lg.circle("fill", cx - 18 * s, cy - 8 * s, 6.5 * s); lg.circle("fill", cx + 18 * s, cy - 8 * s, 6.5 * s)
    lg.setColor(0.16 + m, 0.30, 0.68, a)
    lg.circle("fill", cx - 18 * s, cy - 8 * s, 5 * s); lg.circle("fill", cx + 18 * s, cy - 8 * s, 5 * s)
    -- corazon de energia
    local pul = 0.6 + 0.4 * sin(G.t * 6)
    lg.setColor(1, 0.15, 0.2, a * 0.35); lg.circle("fill", cx, cy - 1 * s, 5 * s)
    lg.setColor(1, 0.25 * pul, 0.2, a); lg.circle("fill", cx, cy - 1 * s, 3 * s)
    -- cabeza (casco azul)
    lg.setColor(0.14 + m, 0.26, 0.60, a); r_(-10, -27, 20, 16)
    lg.setColor(0.55 + m, 0.60, 0.70, a); r_(-10, -27, 20, 2); r_(-1, -27, 2, 5)
    lg.setColor(0.03, 0.04, 0.10, a); r_(-8, -22, 16, 6)
    lg.setColor(0.42, 0.46, 0.56, a); r_(-6, -14, 12, 2)
    -- ojos rojos que brillan
    lg.setColor(1, 0.1, 0.15, a * (0.25 + 0.2 * pul)); lg.circle("fill", cx - 4 * s, cy - 19 * s, 3.5 * s); lg.circle("fill", cx + 4 * s, cy - 19 * s, 3.5 * s)
    lg.setColor(1, 0.2 + 0.3 * pul, 0.2, a); r_(-6, -20, 4, 2); r_(2, -20, 4, 2)
    -- corona dorada de picos
    lg.setColor(1, 0.80, 0.22, a); r_(-11, -31, 22, 4)
    lg.polygon("fill", cx - 11 * s, cy - 31 * s, cx - 8 * s, cy - 38 * s, cx - 5 * s, cy - 31 * s)
    lg.polygon("fill", cx - 3 * s, cy - 31 * s, cx, cy - 40 * s, cx + 3 * s, cy - 31 * s)
    lg.polygon("fill", cx + 5 * s, cy - 31 * s, cx + 8 * s, cy - 38 * s, cx + 11 * s, cy - 31 * s)
    lg.setColor(1, 0.97, 0.66, a); r_(-11, -31, 22, 1)
    lg.setColor(0.9, 0.24, 0.28, a); r_(-7, -30, 2, 2); r_(5, -30, 2, 2)
    lg.setColor(0.70, 0.42, 1, a); r_(-1, -30, 2, 2)
    lg.setColor(1, 1, 1, 1)
end

-- ---- JEFE NUEVO: EL REY DEL FIN (baja del cielo, dispara de los ojos, pisotones con onda y llama sombritas)
JT.reyfin = {nombre = "REY DEL FIN", pista = "ESPERA A QUE TERMINE DE BAJAR Y PEGALE CON LA ESPADA",
    iniciar = function(b)
        b.hp = 18; b.x, b.y = PW / 2, -40; b.estado = "baja"; b.ta = 2.0; b.tp = 5; b.tl = 8
    end,
    actualizar = function(b, dt)
        if b.estado == "baja" then
            b.vulnerable = false
            b.y = b.y + 45 * dt
            if b.y >= 52 then
                b.y = 52; b.estado = "pelea"; G.temblor = 0.5; Snd.sonar(SFX.bomba)
                for k = 0, 7 do disparar(b.x, b.y + 20, k * pi / 4, 40, "orbeP", 2) end
            end
            return
        end
        b.vulnerable = true
        local enojado = b.hp <= 9
        b.ta = b.ta - dt; b.tp = b.tp - dt; b.tl = b.tl - dt
        -- camina de lado a lado, siguiendo un poco a Maxi
        local objX = clamp(P.x + 4, 34, PW - 34)
        local vel = enojado and 26 or 18
        if abs(objX - b.x) > 4 then b.x = b.x + ((objX > b.x) and vel or -vel) * dt end
        -- rayo de los ojos: 2 bolas rojas hacia Maxi
        if b.ta <= 0 then
            b.ta = enojado and 1.6 or 2.2
            local a = angJug(b.x, b.y - 19)
            disparar(b.x - 4, b.y - 19, a - 0.08, 60, "orbeR", 2)
            disparar(b.x + 4, b.y - 19, a + 0.08, 60, "orbeR", 2)
            Snd.sonar(SFX.magia)
        end
        -- pisoton: la tierra tiembla y sale un anillo de bolas
        if b.tp <= 0 then
            b.tp = enojado and 4.5 or 6
            G.temblor = 0.35; Snd.sonar(SFX.bomba)
            local n = enojado and 10 or 8
            for k = 0, n - 1 do disparar(b.x, b.y + 20, k * 2 * pi / n + b.t, 46, "orbeP", 2) end
        end
        -- llama sombritas
        if b.tl <= 0 then
            b.tl = enojado and 7 or 9
            if Ene.vivos() < 3 then
                Ene.nuevo("sombrita", clamp(b.x - 30, TS, PW - TS - 8), clamp(b.y + 22, TS, PH - TS - 8), G.area.reg or "C")
                Ene.nuevo("sombrita", clamp(b.x + 22, TS, PW - TS - 8), clamp(b.y + 22, TS, PH - TS - 8), G.area.reg or "C")
            end
        end
        zona(b, 1, b.x, b.y - 4, 34, 46, true)
    end,
    dibujar = function(b, ox, oy)
        color("x", 0.35); lg.ellipse("fill", b.x + ox, b.y + oy + 24, 18, 4)
        local herido = b.inv > 0.2 and floor(b.inv * 20) % 2 == 0
        V3.dibRey(b.x + ox, b.y + oy + sin(b.t * 2), 1, 1, herido)
    end,
    objetivo = function(b) return b.x, b.y, true end,
}
V3.morirBase = Jefe.morir
function Jefe.morir(b)
    if b.tipo ~= "reyfin" then return V3.morirBase(b) end
    b.muerto = true
    G.jefe = nil
    Snd.sonar(SFX.bomba)
    V3.limpiarSombras()
    for k = 1, 5 do Part.estallido(b.x + rnd(-14, 14), b.y + rnd(-18, 14), (k % 2 == 0) and "y" or "b", 14) end
    -- escena de cine final: EL REY DEL FIN se cae
    V3.verCine("cae", "!! VICTORIA !!", {"NOOOO...", "VOLVERE!"}, 3, V3.vencioRey)
end

-- ---- dibujo: cielo rojo y oscuro, sol negro (encima de la escena, debajo del HUD)
V3.v2dibujar = V2.dibujar
function V2.dibujar(ox, oy)
    V3.v2dibujar(ox, oy)
    local dd = V3.dd
    if not dd.activo or G.area ~= dd.area then return end
    local pulso = 0.5 + 0.5 * sin(G.t * 3)
    -- primero se oscurece y luego se pone rojo
    lg.setColor(0.02, 0.0, 0.05, (dd.fase == "rey") and 0.3 or 0.4)
    rect(ox, oy, PW, PH)
    lg.setColor(0.75, 0.04, 0.1, ((dd.fase == "rey") and 0.18 or 0.24) + 0.06 * pulso)
    rect(ox, oy, PW, PH)
    if dd.fase ~= "aviso" then
        -- el eclipse: sol negro con corona roja
        color("r", 0.35 + 0.25 * pulso); lg.circle("fill", ox + 170, oy + 22, 13)
        color("o", 0.5); lg.circle("fill", ox + 170, oy + 22, 10)
        color("x"); lg.circle("fill", ox + 171, oy + 22, 9)
    end
    lg.setColor(1, 1, 1, 1)
end

-- ---- avisos del DOOMSDAY y escenas de cine (encima del HUD)
V3.avisosBase = Dib.avisos
function Dib.avisos()
    V3.avisosBase()
    if G.estado ~= "juego" then return end
    local c = V3.cine
    if c and not G.celebra then V3.dibCine(c); return end
    local dd = V3.dd
    if not dd.activo or G.area ~= dd.area then return end
    if dd.fase == "eclipse" then
        local parpadeo = floor(G.t * 5) % 2 == 0
        local urgente = dd.t < 10
        marco(152, HUD + 2, 44, 21, "x", "r", 0.85)
        textoC("DOOMSDAY", 174, HUD + 5, 1, (urgente and parpadeo) and "y" or "r")
        local s = num(max(0, ceil(dd.t)))
        textoB(s, 174 - floor(textoAncho(s, 2) / 2), HUD + 12, 2, (urgente and parpadeo) and "r" or "w", "x")
    end
end
function V3.dibCine(c)
    local parpadeo = floor(G.t * 5) % 2 == 0
    local barra = floor(26 * min(1, c.t / 0.35))
    -- fondo oscuro de pelicula
    lg.setColor(0, 0, 0, 0.35); rect(0, 0, W, H)
    -- EL REY DEL FIN grande (la camara tiembla)
    local tx, ty = rnd(-1, 1), rnd(-1, 1)
    local cy, a, rojo = 112, 1, false
    if c.modo == "entra" then
        local p = min(1, c.t * 1.4)
        cy = 112 - (1 - p) * (1 - p) * 90; a = min(1, c.t * 2.5)
    elseif c.modo == "cae" then
        cy = 112 + c.t * 12; a = max(0.15, 1 - c.t / c.dur); rojo = floor(c.t * 10) % 2 == 0
        tx, ty = rnd(-3, 3), rnd(-2, 2)
    end
    V3.dibRey(100 + tx, cy + ty, 2, a, rojo)
    -- barras negras de cine
    color("x"); rect(0, 0, W, barra); rect(0, H - barra, W, barra)
    if barra >= 26 then
        textoB(c.titulo, 100 - floor(textoAncho(c.titulo, 2) / 2), 7, 2, parpadeo and "r" or "y", "R")
        local i = min(#c.frases, floor(c.t / c.dur * #c.frases) + 1)
        local f = c.frases[i]
        texto("REY DEL FIN:", 6, H - 24, 1, "b")
        textoB(f, 100 - floor(textoAncho(f, 2) / 2), H - 15, 2, "w", "B")
    end
end

-- ---- espada DOOMSDAY: brilla roja
V3.dibEspadaBase = Jug.dibEspada
function Jug.dibEspada(x, y, dir)
    if flag("v3espadaDD") then lg.setColor(1, 0.55, 0.45, 1) end
    V3.dibEspadaBase(x, y, dir)
    lg.setColor(1, 1, 1, 1)
end

-- ---- inventario: DOOMSDAY sobrevividos, REYES DEL FIN vencidos y DOOMSITAS
V3.invBase = Dib.inventario
function Dib.inventario()
    V3.invBase()
    texto("DOOMSDAY", 112, 92, 1, "r"); texto(num(save.doomsdays or 0), 150, 92, 1, "y")
    lg.setColor(1, 1, 1, 1); spr("v3_doomsita", 160, 91); texto(num(save.doomsitas or 0), 169, 92, 1, "m")
    if (save.reyesFin or 0) > 0 then lg.setColor(1, 1, 1, 1); spr("v3_corona", 180, 91); texto(num(save.reyesFin), 189, 92, 1, "y") end
    if flag("v3espadaDD") then texto("DOOMSDAY", 145, 40, 1, "r") end
    lg.setColor(1, 1, 1, 1)
    if flag("v3escudo") then spr("v3_escudo", 186, 47) end
    if flag("v3traje") then spr("v3_traje", 186, 57) end
end
DIBUJO.inventario = Dib.inventario   -- la tabla de pantallas guarda la funcion vieja: poner la nueva

-- ---- (3.0) tablas fijas para no crear tablas nuevas en cada cuadro
V3.INV_PAS = {"espada", "balsa", "escalera"}
V3.DIF_OPS = {{"FACIL", "5 CORAZONES Y 1 POCION", "LOS ENEMIGOS PEGAN MENOS", "IDEAL PARA EMPEZAR"},
              {"NORMAL", "3 CORAZONES", "UN RETO DE AVENTURERO", "PARA EXPERTOS"}}
V3.PAUSA_OPS = {"SEGUIR", "GUARDAR Y SALIR"}

-- =====================================================================
-- (3.0) MAS COSAS (Maximo: "mejora los juegos, anadele mas cosas, optimizalos")
--   * COFRE MISTERIOSO: a veces aparece un cofre morado con "?" en el valle. Adentro hay
--     gemas, vida, bombas, flechas o hasta una DOOMSITA.
--   * JEFE ERRANTE DORADO: a veces un enemigo gigante con corona dorada anda por el valle.
--     Si lo vences: 40 GEMAS y una DOOMSITA.
--   * LOGROS: 6 medallas (CAZADOR I, II y III, BUSCATESOROS, DOMADOR y SOBREVIVIENTE). Cada una da premio.
--   * LUCIERNAGAS en el bosque, el lago y el cementerio (10 lucecitas, sin crear tablas).
--   * Mejora nueva en la tienda: MAPA DEL TESORO (salen el doble de cofres misteriosos).
-- Y optimizaciones para la consola R36S (ver abajo).
-- =====================================================================
S.v3_cofreM = {"kkkkkkkkk", "kpPPPPPpk", "kpPkkkPpk", "kkkkWkkkk", "kpPPkPPpk", "kpPPWPPpk", "kkkkkkkkk"}
S.v3_medalla = {".k...k.", "..k.k..", ".kkkkk.", "kyYYYyk", "kyYwYyk", "kyYYYyk", ".kkkkk."}
S.v3_medallaG = {".k...k.", "..k.k..", ".kkkkk.", "kKKKKKk", "kKKKKKk", "kKKKKKk", ".kkkkk."}
PK_SPR.v3cofreM = "v3_cofreM"
PRODUCTOS.v3mapaT = {nombre = "MAPA DEL TESORO", precio = 60, icono = "v3_cofreM", unaVez = "v3mapaT", info = "SALEN EL DOBLE DE COFRES MISTERIOSOS"}
table.insert(CUEVAS.tienda3.tienda, "v3mapaT")

-- ---- LOGROS
V3.LOGROS = {
    {"CAZADOR I", "VENCE 25 ENEMIGOS", 20, 0, function() return (save.v3vencidos or 0) >= 25 end},
    {"CAZADOR II", "VENCE 100 ENEMIGOS", 50, 0, function() return (save.v3vencidos or 0) >= 100 end},
    {"CAZADOR III", "VENCE 300 ENEMIGOS", 100, 1, function() return (save.v3vencidos or 0) >= 300 end},
    {"BUSCATESOROS", "ABRE 5 COFRES MISTERIOSOS", 40, 0, function() return (save.v3cofres or 0) >= 5 end},
    {"DOMADOR", "VENCE 3 JEFES ERRANTES", 60, 1, function() return (save.v3errantes or 0) >= 3 end},
    {"SOBREVIVIENTE", "SOBREVIVE 3 DOOMSDAY", 80, 2, function() return (save.doomsdays or 0) >= 3 end},
}
-- se revisa solo cuando cambia un contador (no en cada cuadro)
function V3.revisarLogros()
    if not save then return end
    local m = save.v3logros or 0
    for i, L in ipairs(V3.LOGROS) do
        local bit = 2 ^ (i - 1)
        if floor(m / bit) % 2 == 0 and L[5]() then
            m = m + bit
            save.v3logros = m
            Jug.sumarGemas(L[3])
            if L[4] > 0 then save.doomsitas = min(999, (save.doomsitas or 0) + L[4]) end
            -- Snd.sonar(SFX.secreto)   (antes)
            -- UI.pista("LOGRO: " .. L[1] .. "!  +" .. L[3] .. " GEMAS" .. ((L[4] > 0) and ("  +" .. L[4] .. " DOOMSITAS") or ""), 3)   (antes)
            -- (logros) ahora la medalla tambien es un LOGRO nuevo: sale su cartel con PUNTOS MAXIMOT
            -- (las gemas y doomsitas de premio se siguen dando; el aviso viejo solo si no hay LOGROS)
            if not V3.LG then
                Snd.sonar(SFX.secreto)
                UI.pista("LOGRO: " .. L[1] .. "!  +" .. L[3] .. " GEMAS" .. ((L[4] > 0) and ("  +" .. L[4] .. " DOOMSITAS") or ""), 3)
            elseif V3.LGX then V3.LG.ganar(V3.LGX.MEDALLA[i]) end
            V3.logrosTxt = nil
        end
    end
end
function V3.tieneLogro(i) return floor((save.v3logros or 0) / 2 ^ (i - 1)) % 2 == 1 end

-- ---- enemigos vencidos, JEFE ERRANTE DORADO
V3.matarMas = Ene.matar
function Ene.matar(e)
    V3.matarMas(e)
    save.v3vencidos = min(999999, (save.v3vencidos or 0) + 1)
    if e.v3dorado then
        V3.errante = nil
        local cx, cy = e.x + e.w / 2, e.y + e.h / 2
        Pick.nuevo("gemaRoja", cx - 6, cy, 15); Pick.nuevo("gemaRoja", cx + 6, cy, 15)
        Pick.nuevo("v3doomsita", cx, cy + 6, 15)
        Part.estallido(cx, cy, "y", 20)
        save.v3errantes = min(9999, (save.v3errantes or 0) + 1)
        UI.banner("VENCISTE AL JEFE ERRANTE!", 2.5)
    end
    V3.revisarLogros()
end
V3.sobrevivioMas = V3.sobrevivio
function V3.sobrevivio(...)
    V3.sobrevivioMas(...)
    V3.revisarLogros()
end

-- ---- eventos nuevos al llegar a una pantalla del valle (si no toco DOOMSDAY ni LLUVIA)
V3.poblarMas = Area.poblar
function Area.poblar()
    local forzar = V3.forzar
    V3.errante, V3.cofreK = nil, nil
    local b0 = G.banner
    V3.poblarMas()
    local a = G.area
    -- si ya toco DOOMSDAY o LLUVIA DE GEMAS (pusieron su letrero), no sale nada mas
    if not save or not a or a.tipo ~= "mundo" or V3.dd.activo or G.banner ~= b0 then return end
    if a.sx == INICIO[1] and a.sy == INICIO[2] then return end
    -- local pc = flag("v3mapaT") and 0.12 or 0.06   (antes)
    local pc = (flag("v3mapaT") and 0.12 or 0.06) + ((V3.V4 and V3.V4.FJ.tiene("brujula")) and 0.06 or 0)   -- (4.0) BRUJULA DEL TESORO
    if forzar == "cofre" or (forzar == nil and rnd() < pc) then
        local x, y = Area.puntoLibre(40)
        local k = Pick.nuevo("v3cofreM", x + 4, y + 4)
        k.fijo = true
        V3.cofreK = k
        UI.pistaUnaVez("v3cofreM", "UN COFRE MISTERIOSO! TOCALO PARA ABRIRLO", 3)
    elseif forzar == "errante" or (forzar == nil and Jug.estrellas() >= 1 and rnd() < 0.03) then
        local tipos = REG_ENE[a.reg]
        if tipos then
            local x, y = Area.puntoLibre(60)
            local e = Ene.nuevo(tipos[rnd(1, #tipos)], x, y, a.reg, true)
            e.v3dorado = true; e.hp = e.hp + 3
            V3.errante = e
            UI.banner("UN JEFE ERRANTE DORADO!", 2.5)
            Snd.sonar(SFX.v3rey)
        end
    end
end

-- ---- COFRE MISTERIOSO
V3.tomarMas = Pick.tomar
function Pick.tomar(k)
    if k.tipo ~= "v3cofreM" or k.tomado then return V3.tomarMas(k) end
    k.tomado = true
    Part.estallido(k.x, k.y, "p", 12)
    Snd.sonar(SFX.secreto)
    save.v3cofres = min(9999, (save.v3cofres or 0) + 1)
    local r = rnd()
    if r < 0.4 then Jug.sumarGemas(25); UI.pista("COFRE MISTERIOSO: 25 GEMAS!", 2.5)
    elseif r < 0.65 then Jug.sumarGemas(50); UI.pista("COFRE MISTERIOSO: 50 GEMAS!", 2.5)
    elseif r < 0.8 then save.vida = save.corMax; Jug.sumarGemas(10); UI.pista("COFRE MISTERIOSO: VIDA LLENA Y 10 GEMAS!", 2.5)
    elseif r < 0.9 and (save.it.bombas or save.it.arco) then
        if save.it.bombas then save.bombas = min(save.bombasMax or 99, save.bombas + 10) end
        if save.it.arco then save.flechas = min(save.flechasMax or 99, save.flechas + 15) end
        UI.pista("COFRE MISTERIOSO: BOMBAS Y FLECHAS!", 2.5)
    elseif r < 0.9 then Jug.sumarGemas(30); UI.pista("COFRE MISTERIOSO: 30 GEMAS!", 2.5)
    else
        save.doomsitas = min(999, (save.doomsitas or 0) + 1)
        UI.pista("COFRE MISTERIOSO: UNA DOOMSITA!", 2.5)
    end
    V3.revisarLogros()
end

-- ---- dibujo: corona del JEFE ERRANTE, brillo del cofre y LUCIERNAGAS
V3.LUCI = {B = true, L = true, G = true}
V3.dibMas = V2.dibujar
function V2.dibujar(ox, oy)
    local a = G.area
    if a and a.tipo == "mundo" and V3.LUCI[a.reg] and not G.scroll then
        local t = G.t
        for k = 1, 10 do   -- 10 luciernagas: la posicion sale de una cuenta (sin tablas)
            local x = (k * 53 + sin(t * 0.6 + k * 2.1) * 22) % PW
            local y = (k * 37 + cos(t * 0.45 + k * 1.3) * 16) % PH
            local al = 0.3 + 0.7 * sin(t * 2.2 + k * 1.7) ^ 2   -- prenden y se apagan
            do
                lg.setColor(1, 1, 0.3, al * 0.45); rect(floor(x) + ox - 1, floor(y) + oy - 1, 4, 4)
                lg.setColor(1, 1, 0.75, al); rect(floor(x) + ox, floor(y) + oy, 2, 2)
            end
        end
    end
    local k = V3.cofreK   -- el cofre misterioso brilla para que se vea
    if k and not k.tomado then
        lg.setColor(1, 1, 1, 1)
        if floor(G.t * 5) % 3 ~= 0 then sprC("chispa", k.x + ox + 4 * sin(G.t * 3), k.y + oy - 7) end
    end
    local e = V3.errante
    if e and not e.muerto then
        lg.setColor(1, 1, 1, 1)
        spr("v3_corona", floor(e.x + e.w / 2 - 3) + ox, floor(e.y - 2 * e.esc - 6 + sin(G.t * 4)) + oy)
        if floor(G.t * 6) % 3 == 0 then sprC("chispa", e.x + ox + e.w, e.y + oy) end
    end
    V3.dibMas(ox, oy)
end

-- ---- LOGROS en el inventario (medallas abajo del EQUIPO)
V3.invMas = Dib.inventario
function Dib.inventario()
    V3.invMas()
    lg.setColor(1, 1, 1, 1)
    for i = 1, #V3.LOGROS do   -- las 6 medallas, abajo del EQUIPO (gris = falta)
        spr(V3.tieneLogro(i) and "v3_medalla" or "v3_medallaG", 134 + (i - 1) * 9, 76)
    end
end
DIBUJO.inventario = Dib.inventario

-- =====================================================================
-- (3.0) OPTIMIZACIONES para la consola (CPU lenta)
-- =====================================================================
-- 1) PARTICULAS: si ya no queda ninguna viva, no se recorren las 160 (ni al mover ni al dibujar)
V3.partReloj, V3.partFin = 0, -1
V3.partNueva = Part.nueva
function Part.nueva(x, y, vx, vy, vida, ...)
    V3.partNueva(x, y, vx, vy, vida, ...)
    if V3.partReloj + vida > V3.partFin then V3.partFin = V3.partReloj + vida end
end
V3.partAct = Part.actualizar
function Part.actualizar(dt)
    if V3.partReloj > V3.partFin then return end
    V3.partReloj = V3.partReloj + dt
    V3.partAct(dt)
end
V3.partDib = Part.dibujar
function Part.dibujar(ox, oy)
    if V3.partReloj > V3.partFin then return end
    V3.partDib(ox, oy)
end
-- 2) PROYECTILES: si no hay ninguno, no se recorren los 64
V3.projVivo = true
V3.projNuevo = Proj.nuevo
function Proj.nuevo(...)
    local p = V3.projNuevo(...)
    if p then V3.projVivo = true end
    return p
end
V3.projAct = Proj.actualizar
function Proj.actualizar(dt)
    if not V3.projVivo then return end
    V3.projAct(dt)
    local l = Proj.lista
    for i = 1, NPROJ do if l[i].activo then return end end
    V3.projVivo = false
end
V3.projDib = Proj.dibujar
function Proj.dibujar(ox, oy)
    if V3.projVivo then V3.projDib(ox, oy) end
end
-- 3) BARRA DE ARRIBA (HUD): se dibuja en un lienzo y solo se vuelve a pintar cuando algo cambia
--    (gemas, vida, llaves, bombas, flechas, pociones, objeto, pantalla, el parpadeo del mapa o cada medio segundo).
--    Antes se pintaban unos 90 cuadritos, iconos y textos en cada cuadro.
V3.hk = {}
V3.hudBase = Dib.hud
function Dib.hud()
    if not V3.hudCv then V3.hudCv = lg.newCanvas(W, HUD); V3.hudCv:setFilter("nearest", "nearest") end
    local a, h = G.area, V3.hk
    local llaves = (a.tipo == "maz") and save.llaves[a.n] or -1
    local parp = floor(G.t * 4) % 2
    if h.g ~= save.gemas or h.v ~= save.vida or h.c ~= save.corMax or h.l ~= llaves or h.b ~= save.bombas or h.f ~= save.flechas
        or h.p ~= save.pociones or h.e ~= save.eq or h.a ~= a or h.r ~= a.rx or h.y ~= a.ry or h.k ~= parp or G.t - (h.t or -9) > 0.5 or G.t < (h.t or 0) then
        h.g, h.v, h.c, h.l, h.b, h.f, h.p, h.e, h.a, h.r, h.y, h.k, h.t = save.gemas, save.vida, save.corMax, llaves, save.bombas, save.flechas,
            save.pociones, save.eq, a, a.rx, a.ry, parp, G.t
        local prev = lg.getCanvas()
        lg.push("all")
        lg.setCanvas(V3.hudCv); lg.origin(); lg.clear(0, 0, 0, 0)
        V3.hudBase()
        lg.pop()
        lg.setCanvas(prev)
    end
    lg.setColor(1, 1, 1, 1)
    lg.draw(V3.hudCv, 0, 0)
end

-- =====================================================================
-- (menu) MENU CHIDO COMO EL DE EXCAVABOT (Maximo: "mejora el menu de los juegos, como el de Excavabot")
--   * TITULO: las letras de MAXI AVENTURA suben y bajan con sombra, la luna late, pasa una nube,
--     brillan las estrellas del cielo, suben luciernagas del valle y MAXI camina en su lugar.
--   * subtitulo en una franja oscura, ranuras con flechas > < que se mueven y brillo en la escogida,
--     barra de progreso (la mejor partida) y la version chiquita con sombra.
--   * DIFICULTAD con flechas y FIN DE ENERGIA con las 2 opciones en paneles.
--   Todo se arma UNA vez (lienzos, cuadros y textos); en cada cuadro solo se dibuja.
-- =====================================================================
MENU3 = MENU3 or {}
MENU3.LETRAS = {}
MENU3.prog = "EMPIEZA TU AVENTURA!"
-- (menu) se llama una sola vez desde UI.crearTitulo, antes de pintar el logo: guarda el fondo sin logo
function MENU3.copiarFondo(cv)
    MENU3.fondo = lg.newCanvas(W, H)
    lg.setCanvas(MENU3.fondo)
    lg.clear(0, 0, 0, 1)
    lg.setColor(1, 1, 1, 1)
    lg.draw(cv, 0, 0)
    MENU3.crearLogo()
    lg.setCanvas(cv)
end
-- (menu) cada letra del logo se pinta UNA vez en un lienzo; luego se dibuja con su propio cuadrito
function MENU3.crearLogo()
    local cvL = lg.newCanvas(W, 52)
    MENU3.cvLogo = cvL
    lg.setCanvas(cvL)
    lg.clear(0, 0, 0, 0)
    local L = MENU3.LETRAS
    local cw, ch = cvL:getDimensions()
    local function fila(s, t, col, borde, y, cy, n0)
        local b = max(1, floor(t / 2))
        local x = 100 - floor(textoAncho(s, t) / 2)
        local cx = 2
        for i = 1, #s do
            local c = s:sub(i, i)
            local w = textoAncho(c, t)
            textoB(c, cx + b, cy + b, t, col, borde)
            L[#L + 1] = {q = lg.newQuad(cx, cy, w + 2 * b, 5 * t + 2 * b, cw, ch), x = x - b, y = y - b, k = n0 + i}
            cx = cx + w + 2 * b + 3
            x = x + w + t
        end
    end
    fila("MAXI", 5, "y", "R", 8, 0, 0)
    fila("AVENTURA", 3, "c", "B", 38, 32, 4)
    lg.setColor(1, 1, 1, 1)
end
-- (menu) cosas fijas del fondo: brillitos del cielo y luciernagas (se crean una vez, con tope)
MENU3.BRILLOS = {{14, 20}, {40, 64}, {66, 30}, {128, 14}, {150, 58}, {190, 46}, {24, 44}, {112, 60}, {184, 12}, {6, 70}}
MENU3.LUCES = {}
for k = 1, 14 do
    MENU3.LUCES[k] = {x = (k % 2 == 0) and (8 + (k * 37) % 56) or (136 + (k * 23) % 56), v = 0.12 + (k % 5) * 0.03, f = k * 0.173, col = (k % 3 == 0) and "c" or "y"}
end
-- (menu) progreso de la mejor partida: se arma solo al llegar al titulo
function MENU3.armarProgreso()
    local mejor
    for i = 1, 3 do
        local s = G.slots and G.slots[i]
        if s and (not mejor or s.est > mejor.est or (s.fin and not mejor.fin)) then mejor = s end
    end
    if mejor then
        MENU3.prog = "MEJOR PARTIDA: " .. mejor.est .. "/8 ESTRELLAS" .. (mejor.fin and "  FIN!" or "")
    else
        MENU3.prog = "EMPIEZA TU AVENTURA!"
    end
end
MENU3.irBase = UI.irTitulo
function UI.irTitulo(...)
    MENU3.irBase(...)
    MENU3.armarProgreso()
end
function MENU3.titulo()
    local t = G.t
    lg.setColor(1, 1, 1, 1)
    if MENU3.fondo then lg.draw(MENU3.fondo, 0, 0) else lg.draw(cvTitulo, 0, 0) end
    -- la luna late y brillan las estrellas
    color("Y", 0.16 + 0.06 * sin(t * 2)); lg.circle("fill", 166, 30, 15 + sin(t * 2))
    local B = MENU3.BRILLOS
    for k = 1, #B do
        local a = 0.5 + 0.5 * sin(t * 3 + k * 1.7)
        if a > 0.6 then color("Y", a); rect(B[k][1], B[k][2], 1, 1); color("Y", a * 0.5); rect(B[k][1] - 1, B[k][2], 3, 1); rect(B[k][1], B[k][2] - 1, 1, 3) end
    end
    -- nube de noche que pasa
    local nx = (t * 6) % 260 - 40
    color("U", 0.75); rect(nx, 47, 26, 5); rect(nx + 6, 44, 13, 4)
    color("u", 0.35); rect(nx + 6, 44, 13, 1)
    -- luciernagas que suben del valle
    local LU = MENU3.LUCES
    for k = 1, #LU do
        local p = LU[k]
        local f = (t * p.v + p.f) % 1
        color(p.col, (f < 0.8) and 0.9 or (1 - f) * 4.5)
        rect(p.x + sin(t * 2 + k) * 4, 100 - f * 46, 1, 1)
    end
    -- MAXI camina en su lugar y las estrellas giran
    lg.setColor(1, 1, 1, 1)
    local bob = floor(sin(t * 2) * 2 + 0.5)
    spr((floor(t * 4) % 2 == 0) and "maxi_ab1" or "maxi_ab2", 85, 67 + bob, false, 3)
    for k = 1, 8 do
        local a = t * 0.6 + k * pi / 4
        sprC("estrella", 100 + cos(a) * 44, 81 + sin(a) * 13)
    end
    -- logo: cada letra sube y baja, con sombra
    local L = MENU3.LETRAS
    if MENU3.cvLogo then
        for i = 1, #L do
            local l = L[i]
            local dy = floor(sin(t * 3 + l.k * 0.7) * 2 + 0.5)
            lg.setColor(0, 0, 0, 0.5); lg.draw(MENU3.cvLogo, l.q, l.x + 2, l.y + dy + 2)
            lg.setColor(1, 1, 1, 1); lg.draw(MENU3.cvLogo, l.q, l.x, l.y + dy)
        end
    end
    -- subtitulo en su franja
    color("x", 0.6); rect(44, 57, 112, 9)
    textoC("RECUPERA LAS 8 ESTRELLAS", 100, 59, 1, "w")
    -- ranuras en paneles; la escogida brilla y tiene flechas
    local b = floor(t * 4) % 2
    for i = 1, 3 do
        -- local y = 104 + (i - 1) * 24   (antes)
        local y = 99 + (i - 1) * 23   -- (logros) un poco mas juntas: abajo va LOGROS
        local sel = G.menu.sel == i
        -- if sel then color("y", 0.25 + 0.15 * sin(t * 5)); rect(7, y - 1, 186, 24) end   (antes)
        -- marco(8, y, 184, 22, sel and "P" or "F", sel and "y" or "u", 0.95)   (antes)
        if sel then color("y", 0.25 + 0.15 * sin(t * 5)); rect(7, y - 1, 186, 23) end   -- (logros)
        marco(8, y, 184, 21, sel and "P" or "F", sel and "y" or "u", 0.95)   -- (logros)
        local s = G.slots[i]
        lg.setColor(1, 1, 1, 1)
        if s then
            -- spr("cor_lleno", 14, y + 13)   (antes)
            spr("cor_lleno", 14, y + 12)   -- (logros)
            for k = 1, 8 do spr((k <= s.est) and "estrella" or "estrellaGris", 84 + (k - 1) * 13, y + 7) end
        end
    end
    -- (logros) la opcion LOGROS (la 4) con sus PUNTOS MAXIMOT
    do
        local sel = G.menu.sel == 4
        if sel then color("y", 0.25 + 0.15 * sin(t * 5)); rect(49, 167, 102, 11) end
        marco(50, 168, 100, 9, sel and "P" or "F", sel and "y" or "u", 0.95)
        if sel then texto(">", 44 + b, 170, 1, "y"); texto("<", 153 - b, 170, 1, "y") end
        textoC(V3.LG.textoMenu(), 100, 170, 1, sel and "y" or "w")
    end
    for i = 1, 3 do
        -- local y = 104 + (i - 1) * 24   (antes)
        local y = 99 + (i - 1) * 23   -- (logros)
        local sel = G.menu.sel == i
        local s = G.slots[i]
        if sel then texto(">", 2 + b, y + 8, 1, "y"); texto("<", 195 - b, y + 8, 1, "y") end
        texto(RANURA_TXT[i], 12, y + 4, 1, sel and "y" or "w")
        if s then
            -- texto(num(s.cor), 23, y + 14, 1, "w")   (antes)
            -- texto(s.txt, 36, y + 14, 1, "u")   (antes)
            texto(num(s.cor), 23, y + 13, 1, "w")   -- (logros)
            texto(s.txt, 36, y + 13, 1, "u")   -- (logros)
            if s.fin then texto("FIN!", 48, y + 4, 1, "y") end
        else
            texto("NUEVA PARTIDA", 84, y + 9, 1, sel and "y" or "u")
        end
    end
    -- barra de progreso
    -- color("x", 0.7); rect(0, 177, W, 10)   (antes)
    -- textoC(MENU3.prog, 100, 180, 1, "y")   (antes)
    color("x", 0.7); rect(0, 179, W, 9)   -- (logros) un poquito mas abajo
    textoC(MENU3.prog, 100, 181, 1, "y")   -- (logros)
    if G.menu.borrar then
        marco(26, 84, 148, 32, "x", "r")
        textoC("BORRAR LA " .. RANURA_TXT[G.menu.borrar] .. "?", 100, 92, 1, "w")
        textoC("A SI      B NO", 100, 103, 1, "y")
    end
    textoC("A JUGAR    X BORRAR    SELECT+START SALIR", 100, 191, 1, "u")
    -- la version, chiquita arriba a la derecha (con sombra)
    -- texto("V3.0", 182, 3, 1, "x", 0.8); texto("V3.0", 181, 2, 1, "w")   (antes)
    texto("V4.0", 182, 3, 1, "x", 0.8); texto("V4.0", 181, 2, 1, "w")   -- (4.0)
end
-- (menu) DIFICULTAD: paneles un poco mas altos (el ultimo renglon ya no toca el borde),
--        brillo y flechas que se mueven en la escogida
function MENU3.dificultad()
    lg.setColor(1, 1, 1, 1)
    lg.draw(cvTitulo, 0, 0)
    color("x", 0.6); rect(0, 0, W, H)
    textoC("ELIGE LA DIFICULTAD", 100, 62, 2, "y")
    local ops = V3.DIF_OPS
    local b = floor(G.t * 4) % 2
    for i = 1, 2 do
        local y = 80 + (i - 1) * 50
        local sel = G.menu.dif == i
        if sel then color("y", 0.25 + 0.15 * sin(G.t * 5)); rect(19, y - 1, 162, 48) end
        marco(20, y, 160, 46, sel and "P" or "F", sel and "y" or "u")
        textoC(ops[i][1], 100, y + 5, 2, sel and "y" or "w")
        if sel then texto(">", 25 + b, y + 8, 1, "y"); texto("<", 172 - b, y + 8, 1, "y") end
        for k = 2, 4 do textoC(ops[i][k], 100, y + 9 + k * 7, 1, "w") end
    end
    textoC("A ELEGIR    B VOLVER", 100, 186, 1, "u")
end
-- (menu) TE QUEDASTE SIN ENERGIA: las 2 opciones en paneles con flechas
function MENU3.gameover()
    Dib.escena()
    color("x", 0.85); rect(0, 0, W, H)
    textoC("TE QUEDASTE SIN ENERGIA", 100, 60, 1, "r")
    lg.setColor(1, 1, 1, 0.6)
    spr("maxi_ab2", 90, 74, false, 2)
    local ops = V3.PAUSA_OPS
    local b = floor(G.t * 4) % 2
    for i = 1, 2 do
        local y = 104 + (i - 1) * 18
        local sel = G.menu.go == i
        marco(44, y, 112, 14, sel and "P" or "F", sel and "y" or "u", 0.95)
        if sel then texto(">", 49 + b, y + 5, 1, "y"); texto("<", 148 - b, y + 5, 1, "y") end
        textoC(ops[i], 100, y + 5, 1, sel and "y" or "w")
    end
    textoC("NO TE RINDAS, MAXI!", 100, 160, 1, "w")
end
-- DIBUJO.titulo, DIBUJO.dificultad, DIBUJO.gameover = Dib.titulo, Dib.dificultad, Dib.gameover   (antes)
DIBUJO.titulo = MENU3.titulo             -- (menu)
DIBUJO.dificultad = MENU3.dificultad     -- (menu)
DIBUJO.gameover = MENU3.gameover         -- (menu)

-- ===== (musica doom) INICIO =====
-- =====================================================================
-- (musica doom) (idea de Maximo) MUSICA NUEVA DEL DOOMSDAY
--   Cuando llega el Doomsday la musica de siempre se apaga despacito y entra
--   una cancion epica (rapida, con tambores). Cuando sale el REY DEL FIN suena
--   otra mas fuerte, la del jefe. Al terminar regresa la musica de siempre.
--   Las dos canciones son originales y se arman aqui mismo con ondas:
--   se van armando poquito a poco en cada cuadro para no trabar el juego.
--   Si el Doomsday llega antes de que esten listas, sigue la musica de siempre
--   y se arman mas rapido (pero sin congelar la consola) hasta que esten.
--   Todo vive en la tabla global DMus (no agrega locales de arriba).
-- =====================================================================
DMus = {listas = false, pistas = {}, SR = 22050, VOL = 0.8, POR_CUADRO = 2000, RAPIDO = 12000,
    factor = 1, m = nil, base = nil, puesto = nil, sem = 20261218,
    medida = {ms = 0, cuadros = 0, max = 0, listoEn = nil, t0 = nil}}
-- ---- lo de este juego (Maxi Aventura) ----
DMus.TONO, DMus.PULSO = -1, 0.4
DMus.BPM_DOOM, DMus.BPM_JEFE = 140, 166
DMus.ORDEN_DOOM, DMus.ORDEN_JEFE = {2, 1, 3, 4}, {1, 2, 4, 3}
DMus.CAMBIOS_DOOM, DMus.CAMBIOS_JEFE = {}, {}
-- el Doomsday (ECLIPSE OSCURO) vive en V3.dd: activo, fases "aviso" y "eclipse".
-- En la fase "rey" primero se festeja (reyT cuenta) y luego EL REY DEL FIN habla, baja y pelea
-- (reyT ya es nil); la escena "cae" del final tambien es con el rey.
function DMus.quiere()
    local dd = V3 and V3.dd
    if not dd or not dd.activo then return nil end
    if dd.fase == "rey" and dd.reyT == nil then return DMus.jefe end
    return DMus.doom
end
-- la musica de siempre: MUS[G.musica] (el REY DEL FIN tambien pone la "jefe" del juego; esa tambien baja)
function DMus.normal() return G.musica and MUS[G.musica] or nil end
-- AJUSTES: MUSICA SI / NO
function DMus.ajuste() return (save and save.musica ~= false and not G.sinMusica) and 1 or 0 end
-- inventario, mapa, tienda y platicas congelan el juego: la cancion espera
DMus.PAUSAS = {inventario = true, mapa = true, tienda = true, dialogo = true}
function DMus.pausado()
    if G.estado == "juego" then return nil end
    if DMus.PAUSAS[G.estado] then return "pausa" end
    return "menu"
end
-- notas MIDI; 0 = silencio, -1 = la nota de antes sigue sonando
DMus.MEL_DOOM = {
    74, 0, 74, 72, 70, 0, 69, 0,     70, 70, 69, 67, 69, -1, -1, 0,
    74, 0, 74, 77, 76, 0, 74, 73,    74, -1, -1, -1, 0, 0, 69, 0,
    77, 0, 77, 76, 74, 0, 72, 0,     70, 0, 72, 74, 73, -1, 69, 0,
    74, 76, 77, 79, 81, -1, 79, 77,  76, -1, 73, -1, 74, -1, 0, 0,
}
DMus.BAJO_DOOM = {38, 34, 38, 33, 41, 31, 38, 33}
DMus.MEL_JEFE = {
    62, 0, 62, 65, 64, 0, 62, 0,     69, 0, 68, 0, 67, 0, 66, 65,
    62, 0, 62, 65, 64, 0, 62, 0,     70, -1, 69, -1, 68, -1, 67, -1,
    74, 0, 74, 77, 76, 0, 74, 0,     81, 0, 80, 0, 79, 0, 78, 77,
    74, 77, 81, 77, 74, 77, 81, 77,  82, -1, 81, -1, 80, -1, 74, 0,
}
DMus.BAJO_JEFE = {38, 38, 38, 34, 38, 38, 38, 34}

-- ruido propio (no usa math.random para no cambiar los numeros del juego)
function DMus.ruido()
    DMus.sem = (DMus.sem * 16807) % 2147483647
    return DMus.sem / 1073741823.5 - 1
end
-- lee una variable local del juego escondida dentro de una funcion (por ejemplo musicaActual)
function DMus.leerLocal(fn, nombre)
    if type(fn) ~= "function" then return nil end
    local i = 1
    while true do
        local n, v = debug.getupvalue(fn, i)
        if not n then return nil end
        if n == nombre then return v end
        i = i + 1
    end
end
function DMus.hz(m) return 440 * 2 ^ ((m - 69) / 12) end
-- cada juego cambia un poquito la cancion: otro tono, otro orden de frases y otros cambios de notas
function DMus.variar(mel, orden, tono, cambios)
    local r = {}
    for f = 1, 4 do
        local de = (orden[f] - 1) * 16
        for k = 1, 16 do r[#r + 1] = mel[de + k] end
    end
    for k, v in pairs(cambios or {}) do r[k] = v end
    for k = 1, #r do if r[k] > 0 then r[k] = r[k] + tono end end
    return r
end
function DMus.nueva(nombre, bpm, mel, bajos, fuerte, tono)
    local paso = 60 / bpm / 2
    local n = math.floor(#mel * paso * DMus.SR)
    -- se calcula una vez cual nota suena en cada paso, desde cuando y su frecuencia
    local fm, ini, fb = {}, {}, {}
    local ult, desde = 0, 0
    for k = 1, #mel do
        local m = mel[k]
        if m ~= -1 then ult = m; desde = k - 1 end
        fm[k] = (ult > 0) and DMus.hz(ult) or 0; ini[k] = desde
        local r = bajos[math.floor((k - 1) / 8) % #bajos + 1] + tono
        if (k - 1) % 4 == 2 then r = r + 12 end
        fb[k] = DMus.hz(r)
    end
    local p = {nombre = nombre, paso = paso, n = n, i = 0, sd = love.sound.newSoundData(n, DMus.SR, 16, 1),
        fm = fm, ini = ini, fb = fb, fuerte = fuerte, largo = #mel, vol = 0}
    DMus.pistas[#DMus.pistas + 1] = p
    return p
end
function DMus.muestra(p, t)
    local paso = p.paso
    local k = math.floor(t / paso)
    if k >= p.largo then k = p.largo - 1 end
    local tt = t - k * paso
    local v = 0
    -- la melodia: onda de pulso + una voz mas grave para que suene gorda
    local f = p.fm[k + 1]
    if f > 0 then
        local dt = t - p.ini[k + 1] * paso
        local env = math.max(0.35, 1 - dt / (paso * 3))
        if dt < 0.01 then env = env * dt / 0.01 end
        local ph = (t * f) % 1
        v = v + ((ph < DMus.PULSO) and 1 or -1) * 0.055 * env
        local ph2 = (t * f * 0.5) % 1
        v = v + (math.abs(ph2 * 4 - 2) - 1) * 0.035 * env
    end
    -- el bajo: diente de sierra que salta de octava
    local tb = p.fuerte and (tt % (paso / 2)) or tt
    v = v + (((t * p.fb[k + 1]) % 1) * 2 - 1) * 0.05 * math.max(0, 1 - tb / paso * 0.9)
    -- tambores: bombo en cada tiempo, tarola en el 2 y el 4, platillito siempre
    if k % 2 == 0 and tt < 0.13 then
        v = v + math.sin(2 * math.pi * (150 * tt - 380 * tt * tt)) * (1 - tt / 0.13) * 0.13
    end
    if p.fuerte and k % 8 == 7 and tt < 0.1 then
        v = v + math.sin(2 * math.pi * (140 * tt - 350 * tt * tt)) * (1 - tt / 0.1) * 0.1
    end
    if k % 4 == 2 and tt < 0.11 then v = v + DMus.ruido() * (1 - tt / 0.11) * 0.065 end
    if tt < 0.025 then v = v + DMus.ruido() * (1 - tt / 0.025) * 0.022 end
    -- al empezar la cancion: un golpe de aviso
    if k == 0 and tt < 0.3 then v = v + DMus.ruido() * (1 - tt / 0.3) * 0.04 end
    return math.max(-1, math.min(1, v))
end
-- arma un pedacito de las canciones (primero la que se necesita ya)
function DMus.armar(cuantos, primero)
    local p = (primero and not primero.src) and primero or nil
    if not p then
        for _, q in ipairs(DMus.pistas) do if not q.src then p = q; break end end
    end
    if not p then DMus.listas = true; return end
    local md = DMus.medida
    local t0 = love.timer.getTime()
    if not md.t0 then md.t0 = t0 end
    local hasta = math.min(p.n - 1, p.i + cuantos - 1)
    local sd, sr = p.sd, DMus.SR
    for i = p.i, hasta do sd:setSample(i, DMus.muestra(p, i / sr)) end
    p.i = hasta + 1
    if p.i >= p.n then
        p.src = love.audio.newSource(p.sd, "static")
        p.src:setLooping(true); p.src:setVolume(0); p.vol = 0
    end
    local ms = (love.timer.getTime() - t0) * 1000
    md.ms = md.ms + ms; md.cuadros = md.cuadros + 1
    if ms > md.max then md.max = ms end
    local pt = md[cuantos] or {ms = 0, n = 0, max = 0}
    md[cuantos] = pt
    pt.ms, pt.n = pt.ms + ms, pt.n + 1
    if ms > pt.max then pt.max = ms end
    if p.src then
        local todas = true
        for _, q in ipairs(DMus.pistas) do if not q.src then todas = false end end
        if todas then md.listoEn = love.timer.getTime() - md.t0 end
    end
end
DMus.doom = DMus.nueva("doom", DMus.BPM_DOOM, DMus.variar(DMus.MEL_DOOM, DMus.ORDEN_DOOM, DMus.TONO, DMus.CAMBIOS_DOOM), DMus.BAJO_DOOM, false, DMus.TONO)
DMus.jefe = DMus.nueva("jefe", DMus.BPM_JEFE, DMus.variar(DMus.MEL_JEFE, DMus.ORDEN_JEFE, DMus.TONO, DMus.CAMBIOS_JEFE), DMus.BAJO_JEFE, true, DMus.TONO)

function DMus.update(dt)
    local fuera = DMus.pausado()       -- nil, "pausa" o "menu"
    local q = (fuera ~= "menu") and DMus.quiere() or nil
    if not DMus.listas then
        -- (antes) DMus.armar(DMus.quiere() and 10000000 or DMus.POR_CUADRO)  -- congelaba la consola
        DMus.armar(q and DMus.RAPIDO or DMus.POR_CUADRO, q)
    end
    if q and not q.src then q = nil end   -- todavia no esta lista: sigue sonando la de siempre
    DMus.q = q
    -- la musica de siempre baja cuando hay Doomsday y sube al terminar
    local m = DMus.normal()
    if m ~= DMus.m then
        if DMus.m and DMus.base then DMus.m:setVolume(DMus.base) end   -- la de antes recupera su volumen
        DMus.m = m
        DMus.base = m and m:getVolume() or nil
        DMus.puesto = DMus.base
    end
    local obj = (q and fuera == nil) and 0 or 1
    if DMus.factor ~= obj then
        local d = dt * ((obj == 0) and 1.5 or 0.5)
        DMus.factor = (DMus.factor < obj) and math.min(obj, DMus.factor + d) or math.max(obj, DMus.factor - d)
    end
    if m then
        local v = m:getVolume()
        if math.abs(v - DMus.puesto) > 0.001 then DMus.base = v end   -- el juego le cambio el volumen
        local nv = DMus.base * DMus.factor
        if math.abs(nv - v) > 0.0005 then m:setVolume(nv) end
        DMus.puesto = nv
    end
    local aj = DMus.ajuste()
    for _, p in ipairs(DMus.pistas) do
        if p.src then
            if fuera == "menu" then
                -- se salio al menu: la del Doomsday se calla de una vez
                p.vol = 0; p.src:setVolume(0)
                if p.src:isPlaying() then p.src:stop() end
            elseif fuera == "pausa" then
                -- en pausa se queda quieta y sigue donde iba al volver
                if p.src:isPlaying() then p.src:pause() end
            else
                local o = (p == q) and DMus.VOL * aj or 0
                if p.vol ~= o then
                    local d = dt * ((p == q) and 1.2 or 0.8)
                    p.vol = (p.vol < o) and math.min(o, p.vol + d) or math.max(o, p.vol - d)
                    p.src:setVolume(p.vol)
                end
                if p.vol > 0 and not p.src:isPlaying() then p.src:play() end
                if p.vol <= 0 and p.src:isPlaying() then p.src:stop() end
            end
        end
    end
end
DMus._update = love.update
function love.update(dt)
    DMus._update(dt)
    DMus.update(math.min(dt, 0.1))
end
-- (musica doom) fin

-- =====================================================================
-- (texturas) (idea de Maximo) TEXTURAS NUEVAS
--   Mas detalle de pixel art en lo que mas se ve: el suelo del valle (pasto, arena, nieve,
--   tierra, ceniza), los pisos y muros de las mazmorras, los arboles y rocas, MAXI y los enemigos.
--   * motitas claras y oscuras, piedritas con luz y sombra, grietas con su orilla clara,
--     matitas de pasto, olitas de arena, brillitos de nieve y grietas de lava;
--   * cada cuadro del piso escoge su dibujo con una semilla fija (no parpadea, no se repite en diagonal);
--   * luz arriba a la izquierda y sombra abajo a la derecha en arboles, rocas, MAXI y enemigos.
--   Todo se pinta UNA vez en el atlas al iniciar (ImageData) y el piso se hornea una vez por pantalla:
--   en cada cuadro del juego no cuesta nada. Todo vive en V3.TEX.
-- =====================================================================
V3.TEX = {}
-- numero fijo por lugar (0..996): sin diagonales repetidas
function V3.TEX.hash(c, r, s) return (c * 92821 + r * 68917 + ((c * r) % 13) * 7919 + (s or 0) * 3571) % 997 end
-- multiplicar el color de un pixel (solo si ya esta pintado)
function V3.TEX.mul(d, x, y, f)
    local r, g, b, a = d:getPixel(x, y)
    if a == 0 then return end
    d:setPixel(x, y, min(1, r * f), min(1, g * f), min(1, b * f), a)
end
function V3.TEX.esBorde(d, x, y)   -- el contorno negro de los sprites no se toca
    local r, g, b, a = d:getPixel(x, y)
    return a == 0 or (r + g + b) < 0.45
end
-- copiar un cuadro del atlas a un lugar nuevo (para hacer variantes del piso)
function V3.TEX.copiar(desde, id)
    local p = ARTE.pos[desde]
    if not p then return nil end
    local x, y = reservar(p[3], p[4])
    local d = ARTE.id
    for yy = 0, p[4] - 1 do for xx = 0, p[3] - 1 do d:setPixel(x + xx, y + yy, d:getPixel(p[1] + xx, p[2] + yy)) end end
    ARTE.pos[id] = {x, y, p[3], p[4]}
    return ARTE.pos[id]
end
-- motitas: grano fino del suelo (claras x1.12, oscuras x0.86)
function V3.TEX.motitas(p, sem, n)
    local d = ARTE.id
    for yy = 0, p[4] - 1 do for xx = 0, p[3] - 1 do
        local h = V3.TEX.hash(xx + sem * 3, yy + sem, sem)
        if h < (n or 60) then V3.TEX.mul(d, p[1] + xx, p[2] + yy, 0.86)
        elseif h > 996 - (n or 60) then V3.TEX.mul(d, p[1] + xx, p[2] + yy, 1.12) end
    end end
end
-- piedrita de 2x2: luz arriba a la izquierda, sombra abajo a la derecha
function V3.TEX.piedrita(p, x, y)
    local d, X, Y = ARTE.id, p[1] + x, p[2] + y
    V3.TEX.mul(d, X, Y, 1.25); V3.TEX.mul(d, X + 1, Y, 1.12); V3.TEX.mul(d, X, Y + 1, 1.05); V3.TEX.mul(d, X + 1, Y + 1, 0.82)
    V3.TEX.mul(d, X + 2, Y + 1, 0.72); V3.TEX.mul(d, X + 1, Y + 2, 0.72); V3.TEX.mul(d, X + 2, Y + 2, 0.78)
end
-- grieta: raya oscura (x0.6) con su orilla clara justo abajo (x1.16)
function V3.TEX.grieta(p, pts)
    local d = ARTE.id
    for i = 1, #pts, 2 do
        local x, y = p[1] + pts[i], p[2] + pts[i + 1]
        V3.TEX.mul(d, x, y, 0.6)
        if pts[i + 1] + 1 < p[4] then V3.TEX.mul(d, x, y + 1, 1.16) end
    end
end
-- matita de pasto: 3 hojitas oscuras con la punta clara
function V3.TEX.matita(p, x, y)
    local d, X, Y = ARTE.id, p[1] + x, p[2] + y
    V3.TEX.mul(d, X, Y + 1, 0.72); V3.TEX.mul(d, X, Y + 2, 0.72); V3.TEX.mul(d, X, Y, 1.2)
    V3.TEX.mul(d, X + 1, Y + 2, 0.7); V3.TEX.mul(d, X + 1, Y + 3, 0.7); V3.TEX.mul(d, X + 1, Y + 1, 1.22)
    V3.TEX.mul(d, X + 2, Y + 2, 0.74); V3.TEX.mul(d, X + 2, Y + 1, 1.18)
end
-- luz arriba a la izquierda y sombra abajo a la derecha (arboles, rocas, MAXI, enemigos)
function V3.TEX.volumen(id, fuerza)
    local p = ARTE.pos[id]
    if not p then return end
    local d, k = ARTE.id, fuerza or 1
    local tot = p[3] + p[4] - 2
    for yy = 0, p[4] - 1 do for xx = 0, p[3] - 1 do
        local X, Y = p[1] + xx, p[2] + yy
        if not V3.TEX.esBorde(d, X, Y) then
            local u = (xx + yy) / max(1, tot)          -- 0 arriba-izquierda, 1 abajo-derecha
            V3.TEX.mul(d, X, Y, 1 + k * (0.12 - 0.3 * u))
        end
    end end
end
-- lo que lleva cada suelo del valle (segun su region)
V3.TEX.ESTILO = {B = "pasto", L = "pasto", D = "arena", G = "tierra", M = "tierra", N = "nieve", V = "lava", C = "tierra"}
function V3.TEX.detalleSuelo(p, estilo, var)
    local d = ARTE.id
    if estilo == "pasto" then
        if var == 3 then V3.TEX.matita(p, 2, 4); V3.TEX.matita(p, 6, 1)
        else V3.TEX.matita(p, 5, 5); V3.TEX.piedrita(p, 1, 1) end
    elseif estilo == "arena" then   -- olitas de arena
        local y0 = (var == 3) and 3 or 6
        for x = 0, 9 do
            local y = y0 + ((x % 4 < 2) and 0 or 1)
            V3.TEX.mul(d, p[1] + x, p[2] + y, 0.84); V3.TEX.mul(d, p[1] + x, p[2] + y - 1, 1.1)
        end
        if var == 4 then V3.TEX.piedrita(p, 6, 1) end
    elseif estilo == "nieve" then   -- brillitos y una huellita de sombra
        V3.TEX.mul(d, p[1] + 3, p[2] + 2, 1.3)
        if var == 3 then V3.TEX.mul(d, p[1] + 7, p[2] + 6, 1.3); V3.TEX.grieta(p, {1, 7, 2, 7, 3, 8})
        else for x = 5, 7 do V3.TEX.mul(d, p[1] + x, p[2] + 5, 0.88); V3.TEX.mul(d, p[1] + x, p[2] + 6, 0.92) end end
    elseif estilo == "lava" then   -- grieta que brilla naranja
        if var == 3 then
            for _, q in ipairs({{2, 3}, {3, 4}, {4, 4}, {5, 5}, {6, 5}}) do d:setPixel(p[1] + q[1], p[2] + q[2], 1, 0.5, 0.12, 1) end
            d:setPixel(p[1] + 4, p[2] + 4, 1, 0.85, 0.3, 1)
        else V3.TEX.piedrita(p, 5, 5); V3.TEX.grieta(p, {1, 2, 2, 2, 3, 3}) end
    else   -- tierra, piedra y castillo
        if var == 3 then V3.TEX.piedrita(p, 2, 5); V3.TEX.piedrita(p, 6, 2)
        else V3.TEX.grieta(p, {1, 3, 2, 4, 3, 4, 4, 5, 5, 5, 6, 6}) end
    end
end
-- muro de las mazmorras: cada ladrillo con su tono, su orilla y algun despostillado
-- ladrillos de dmuro: arriba x 0..5 y 7..9 (filas 0..3), abajo x 0..1 y 3..9 (filas 5..8)
V3.TEX.LADRILLOS_MAZ = {{0, 0, 6, 4, 1.06}, {7, 0, 3, 4, 0.93}, {0, 5, 2, 4, 0.95}, {3, 5, 7, 4, 1.04}}
-- ladrillos del muro del castillo (TIL.muro): arriba x 0..3 y 5..9, abajo x 1..8
V3.TEX.LADRILLOS_CASTILLO = {{0, 0, 4, 4, 0.94}, {5, 0, 5, 4, 1.06}, {1, 5, 8, 4, 0.98}}
function V3.TEX.muroMaz(id, L)
    local p = ARTE.pos[id]
    if not p then return end
    local d = ARTE.id
    L = L or V3.TEX.LADRILLOS_MAZ
    for _, b in ipairs(L) do
        for yy = b[2], b[2] + b[4] - 1 do for xx = b[1], b[1] + b[3] - 1 do
            local f = b[5]
            if yy == b[2] + b[4] - 1 then f = f * 0.9 end   -- sombrita abajo de cada ladrillo
            V3.TEX.mul(d, p[1] + xx, p[2] + yy, f)
        end end
    end
    V3.TEX.mul(d, p[1] + 2, p[2] + 2, 0.75); V3.TEX.mul(d, p[1] + 3, p[2] + 2, 0.8)   -- despostillado
    V3.TEX.mul(d, p[1] + 7, p[2] + 7, 0.78); V3.TEX.mul(d, p[1] + 7, p[2] + 8, 1.12)
end
-- se llama UNA vez desde ARTE.crearTodo, antes de hacer la textura y sus cuadritos
function V3.TEX.atlas()
    local d = ARTE.id
    -- suelo del valle: grano, y dos dibujos mas (3 y 4) para que no se vea cuadriculado
    for code in pairs(REG) do
        local est = V3.TEX.ESTILO[code] or "tierra"
        local p1, p2 = ARTE.pos[code .. "_suelo"], ARTE.pos[code .. "_suelo2"]
        if p1 then V3.TEX.motitas(p1, 11, 50) end
        if p2 then V3.TEX.motitas(p2, 23, 50) end
        local p3 = V3.TEX.copiar(code .. "_suelo", code .. "_suelo3")
        if p3 then V3.TEX.detalleSuelo(p3, est, 3) end
        local p4 = V3.TEX.copiar(code .. "_suelo2", code .. "_suelo4")
        if p4 then V3.TEX.detalleSuelo(p4, est, 4) end
        if REG[code].muro[1] == "muro" then V3.TEX.muroMaz(code .. "_muro", V3.TEX.LADRILLOS_CASTILLO)
        else V3.TEX.volumen(code .. "_muro", 1) end
        V3.TEX.volumen(code .. "_obst", 0.8)
    end
    -- mazmorras y cuevas
    for n = 1, 11 do
        local id = "d" .. n .. "_suelo"
        local p = ARTE.pos[id]
        if p then
            V3.TEX.motitas(p, 31 + n, 45)
            local p3 = V3.TEX.copiar(id, "d" .. n .. "_suelo3")   -- con grieta
            if p3 then V3.TEX.grieta(p3, {2, 3, 3, 3, 4, 4, 5, 5, 5, 6, 6, 6, 7, 7}) end
            local p4 = V3.TEX.copiar(id, "d" .. n .. "_suelo4")   -- gastado, con piedritas
            if p4 then
                for _, q in ipairs({{2, 6}, {3, 6}, {3, 7}, {6, 2}, {7, 2}}) do V3.TEX.mul(d, p4[1] + q[1], p4[2] + q[2], 0.85) end
                V3.TEX.piedrita(p4, 6, 5)
            end
        end
        V3.TEX.muroMaz("d" .. n .. "_muro")
        V3.TEX.volumen("d" .. n .. "_bloque", 0.7)
        V3.TEX.volumen("d" .. n .. "_estatua", 1)
    end
    -- MAXI y los enemigos: luz y sombra
    for id in pairs(ARTE.pos) do
        if id:match("^maxi_") then V3.TEX.volumen(id, 0.7) end
    end
    for reg in pairs(VARIANTE) do
        for _, base in ipairs(ENE_SPR) do V3.TEX.volumen(base .. "1_" .. reg, 0.8); V3.TEX.volumen(base .. "2_" .. reg, 0.8) end
    end
end
-- el piso de cada cuadro al hornear una pantalla (una vez por pantalla, no en cada cuadro)
function V3.TEX.piso(a, ch, c, r, piso, piso2)
    if ch == "2" then return piso2 end
    local s = (a.tipo == "mundo") and ((a.sx or 0) * 31 + (a.sy or 0) * 17) or ((a.n or 0) * 13 + (a.rx or 0) * 7 + (a.ry or 0) * 5 + 101)
    local h = V3.TEX.hash(c, r, s)
    local base = a.piso
    if h % 12 == 0 then local q = Q[base .. "3"]; if q then return q end
    elseif h % 11 == 1 then local q = Q[base .. "4"]; if q then return q end
    elseif a.tipo == "mundo" and h % 5 == 2 then return piso2 end   -- el segundo dibujo de siempre, salteado
    return piso
end
-- (texturas) fin

-- =====================================================================
-- (logros) (idea de Maximo) LOGROS: GANA PUNTOS MAXIMOT
--   El modulo comun es logros.lua (el mismo en todos los juegos). Aqui esta la lista de
--   Maxi Aventura y donde se ganan. Las 6 medallas de la 3.0 siguen igual (dan sus gemas y
--   doomsitas) y ahora tambien son logros nuevos con su cartel. Todo vive en V3.LG y V3.LGX.
--   Los logros son de todo el juego (no de cada ranura): se revisa la partida que se esta jugando.
-- =====================================================================
V3.LGX = {}
V3.LGX.LISTA = {
    -- la espada
    {id = "primer_enemigo", nombre = "PRIMER GOLPE",      txt = "VENCE A TU PRIMER ENEMIGO",        pts = 10},
    {id = "cazador_1",     nombre = "CAZADOR I",          txt = "VENCE A 25 ENEMIGOS",              pts = 25,  meta = 25},
    {id = "cazador_2",     nombre = "CAZADOR II",         txt = "VENCE A 100 ENEMIGOS",             pts = 50,  meta = 100},
    {id = "cazador_3",     nombre = "CAZADOR III",        txt = "VENCE A 300 ENEMIGOS",             pts = 100, meta = 300},
    {id = "giro",          nombre = "GIRO DE LUZ",        txt = "MANTEN A Y SUELTA: GIRO DE ESPADA", pts = 10},
    {id = "combo_5",       nombre = "COMBO X5",           txt = "VENCE 5 ENEMIGOS SEGUIDOS",        pts = 25},
    {id = "super_chispa",  nombre = "SUPER CHISPA",       txt = "AGARRA UNA SUPER CHISPA",          pts = 10},
    -- la aventura
    {id = "primer_objeto", nombre = "TESORO DE MAZMORRA", txt = "CONSIGUE UN OBJETO DE MAZMORRA",   pts = 10},
    {id = "mapa_maz",      nombre = "CON MAPA",           txt = "ENCUENTRA UN MAPA DE MAZMORRA",    pts = 10},
    {id = "primer_jefe",   nombre = "CAZAJEFES",          txt = "VENCE AL JEFE DE UNA MAZMORRA",    pts = 25},
    {id = "estrella_1",    nombre = "PRIMERA ESTRELLA",   txt = "RECUPERA UNA ESTRELLA DEL VALLE",  pts = 25},
    {id = "estrellas_4",   nombre = "MEDIO VALLE",        txt = "RECUPERA 4 ESTRELLAS",             pts = 50,  meta = 4},
    {id = "estrellas_8",   nombre = "VALLE BRILLANTE",    txt = "RECUPERA LAS 8 ESTRELLAS",         pts = 100, meta = 8},
    {id = "objetos_8",     nombre = "MOCHILA LLENA",      txt = "CONSIGUE LOS 8 OBJETOS",           pts = 50,  meta = 8},
    {id = "rey_sombra",    nombre = "ADIOS REY SOMBRA",   txt = "VENCE AL REY SOMBRA",              pts = 100},
    {id = "valle_32",      nombre = "CARTOGRAFO",         txt = "VISITA 32 PANTALLAS DEL VALLE",    pts = 25,  meta = 32},
    {id = "valle_56",      nombre = "TROTAVALLES",        txt = "VISITA 56 PANTALLAS DEL VALLE",    pts = 50,  meta = 56},
    {id = "secreto",       nombre = "PASO SECRETO",       txt = "ABRE UN PASO SECRETO DEL VALLE",   pts = 25},
    -- corazones
    {id = "pieza",         nombre = "PIEZA DE CORAZON",   txt = "JUNTA UNA PIEZA DE CORAZON",       pts = 10},
    {id = "corazones_10",  nombre = "CORAZON DE ACERO",   txt = "TEN 10 CORAZONES",                 pts = 50,  meta = 10},
    -- gemas y tiendas
    {id = "compra",        nombre = "DE COMPRAS",         txt = "COMPRA ALGO EN UNA TIENDA",        pts = 10},
    {id = "gemas_100",     nombre = "BOLSA DE GEMAS",     txt = "JUNTA 100 GEMAS",                  pts = 25,  meta = 100},
    {id = "gemas_999",     nombre = "BOLSA LLENA",        txt = "LLENA TU BOLSA: 999 GEMAS",        pts = 50,  meta = 999},
    {id = "mejoras",       nombre = "MUY EQUIPADO",       txt = "COMPRA BOTAS IMAN TREBOL Y RAYO",  pts = 50,  meta = 4},
    -- cosas de la 3.0 (las 6 medallas tambien estan aqui)
    {id = "cofres_5",      nombre = "BUSCATESOROS",       txt = "ABRE 5 COFRES MISTERIOSOS",        pts = 25,  meta = 5},
    {id = "errante_1",     nombre = "CORONA DORADA",      txt = "VENCE A UN JEFE ERRANTE",          pts = 25},
    {id = "errante_3",     nombre = "DOMADOR",            txt = "VENCE A 3 JEFES ERRANTES",         pts = 50,  meta = 3},
    -- DOOMSDAY y REY DEL FIN
    {id = "doom_1",        nombre = "ECLIPSE SUPERADO",   txt = "SOBREVIVE A UN DOOMSDAY",          pts = 25},
    {id = "doom_3",        nombre = "SOBREVIVIENTE",      txt = "SOBREVIVE A 3 DOOMSDAY",           pts = 50,  meta = 3},
    {id = "rey_fin",       nombre = "REY DEL FIN",        txt = "VENCE AL REY DEL FIN",             pts = 100},
    {id = "traje_doom",    nombre = "ESTILO DOOMSDAY",    txt = "COMPRA EL TRAJE DOOMSDAY",         pts = 50},
    -- secretos (salen como ??? hasta que los ganas)
    {id = "caida",         nombre = "LEVANTATE MAXI",     txt = "QUEDATE SIN ENERGIA UNA VEZ",      pts = 10,  secreto = true},
    {id = "sombra",        nombre = "TU PROPIA SOMBRA",   txt = "VENCE A TU SOMBRA EN LA TORRE",    pts = 100, secreto = true},
    {id = "veloz",         nombre = "RAYO VELOZ",         txt = "TERMINA EN MENOS DE 3 HORAS",      pts = 100, secreto = true},
    -- (4.0) CHOQUE DE PLANETAS, FORJA y COFRES
    {id = "choque",        nombre = "CHOQUE DE PLANETAS", txt = "VE CHOCAR LOS PLANETAS",           pts = 25},
    {id = "forja_1",       nombre = "PRIMERA FORJA",      txt = "FABRICA ALGO EN LA FORJA",         pts = 10},
    {id = "forja_10",      nombre = "HERRERO DEL VALLE",  txt = "FABRICA 10 COSAS EN LA FORJA",     pts = 50,  meta = 10},
    {id = "espada_ds",     nombre = "ESPADA DEL FIN",     txt = "FORJA LA ESPADA DOOMSITA",         pts = 100},
    {id = "meteoros",      nombre = "CAZAMETEOROS",       txt = "JUNTA 25 PEDAZOS DE PLANETA",      pts = 25,  meta = 25},
    {id = "cofre_ds",      nombre = "COFRE DEL FIN",      txt = "ABRE UN COFRE DOOMSITA",           pts = 50,  secreto = true},
    {id = "fortaleza",     nombre = "FUERTE DE CRISTAL",  txt = "PON 3 TORRETAS A LA VEZ",          pts = 50,  secreto = true},
}
V3.LGX.MEJORAS = {"v2botas", "v2iman", "v2suerte", "v2rayo"}
-- cada medio segundo: los contadores, banderas y medallas que el juego ya guarda en la partida
function V3.LGX.revisar()
    local LG = V3.LG
    if not save or not save.f then return end
    local f = save.f
    local ven = save.v3vencidos or 0
    if ven >= 1 then LG.ganar("primer_enemigo") end
    LG.progreso("cazador_1", ven); LG.progreso("cazador_2", ven); LG.progreso("cazador_3", ven)
    if (V2.comboN or 0) >= 5 then LG.ganar("combo_5") end
    if (V2.super or 0) > 0 then LG.ganar("super_chispa") end
    -- objetos de las mazmorras, estrellas y jefes
    local no, ne = 0, 0
    for k = 1, #ORDEN_ITEMS do if save.it[ORDEN_ITEMS[k]] then no = no + 1 end end
    for k = 1, 8 do if f[KEY.e[k]] then ne = ne + 1 end end
    if no >= 1 then LG.ganar("primer_objeto") end
    LG.progreso("objetos_8", no)
    if ne >= 1 then LG.ganar("estrella_1") end
    LG.progreso("estrellas_4", ne); LG.progreso("estrellas_8", ne)
    for k = 1, 10 do
        if f[KEY.j[k]] then
            if k <= 8 then LG.ganar("primer_jefe") end
        end
        if f[KEY.m[k]] then LG.ganar("mapa_maz") end
    end
    if f[KEY.j[9]] or save.fin then LG.ganar("rey_sombra") end
    if f[KEY.j[10]] then LG.ganar("sombra") end
    -- pantallas del valle que ya visitaste
    local nv = 0
    for i = 0, 63 do if G.visit[i] then nv = nv + 1 end end
    LG.progreso("valle_32", nv); LG.progreso("valle_56", nv)
    -- corazones y gemas
    LG.progreso("corazones_10", floor((save.corMax or 0) / 2))
    LG.progreso("gemas_100", save.gemas or 0); LG.progreso("gemas_999", save.gemas or 0)
    if (G.compras or 0) > 0 then LG.ganar("compra") end
    local nm = 0
    for k = 1, #V3.LGX.MEJORAS do if f[V3.LGX.MEJORAS[k]] then nm = nm + 1 end end
    LG.progreso("mejoras", nm)
    -- las 6 medallas de la 3.0 (V3.LOGROS) y su contador
    LG.progreso("cofres_5", save.v3cofres or 0)
    if (save.v3errantes or 0) >= 1 then LG.ganar("errante_1") end
    LG.progreso("errante_3", save.v3errantes or 0)
    for i = 1, #V3.LOGROS do
        if V3.tieneLogro(i) then LG.ganar(V3.LGX.MEDALLA[i]) end
    end
    -- DOOMSDAY y el REY DEL FIN
    if (save.doomsdays or 0) >= 1 then LG.ganar("doom_1") end
    LG.progreso("doom_3", save.doomsdays or 0)
    if (save.reyesFin or 0) >= 1 then LG.ganar("rey_fin") end
    if f.v3traje then LG.ganar("traje_doom") end
    -- secretos
    if (save.muertes or 0) >= 1 then LG.ganar("caida") end
    if save.fin and (save.tiempo or 0) < 3 * 3600 then LG.ganar("veloz") end
    if not LG.tiene("secreto") then
        for k in pairs(f) do if k:match("^s%d+_%d+$") then LG.ganar("secreto"); break end end
    end
    if V3.V4 then V3.V4.revisarLogros(LG) end   -- (4.0) FORJA y PEDAZOS DE PLANETA
end
-- la medalla i de la 3.0 -> su logro nuevo
V3.LGX.MEDALLA = {"cazador_1", "cazador_2", "cazador_3", "cofres_5", "errante_3", "doom_3"}
-- la pieza de corazon (el juego la junta de 4 en 4: se avisa al tomarla)
V3.LGX.piezaBase = Jug.pieza
function Jug.pieza(...)
    V3.LGX.piezaBase(...)
    if V3.LG then V3.LG.ganar("pieza") end
end
-- el fondo de la pantalla de LOGROS: el mismo del titulo (luna, luciernagas y MAXI caminando)
function V3.LGX.fondo()
    local t = G.t
    lg.setColor(1, 1, 1, 1)
    if MENU3.fondo then lg.draw(MENU3.fondo, 0, 0) else lg.draw(cvTitulo, 0, 0) end
    color("Y", 0.16 + 0.06 * sin(t * 2)); lg.circle("fill", 166, 30, 15 + sin(t * 2))
    local LU = MENU3.LUCES
    for k = 1, #LU do
        local p = LU[k]
        local fr = (t * p.v + p.f) % 1
        color(p.col, (fr < 0.8) and 0.9 or (1 - fr) * 4.5)
        rect(p.x + sin(t * 2 + k) * 4, 100 - fr * 46, 1, 1)
    end
    lg.setColor(1, 1, 1, 1)
    spr((floor(t * 4) % 2 == 0) and "maxi_ab1" or "maxi_ab2", 85, 150, false, 3)
end
V3.LG = require("logros")
V3.LG.iniciar({
    juego = "maxiaventura", ancho = W, alto = H,
    lista = V3.LGX.LISTA,
    fondo = V3.LGX.fondo,
    actualizarFondo = function(dt) G.t = G.t + dt end,   -- la luna y las luciernagas siguen
    revisar = V3.LGX.revisar,
    sonarMenu = function() Snd.sonar(SFX.menu) end,
    colores = {amarillo = PAL.y, panel = PAL.F, oscuro = PAL.U, fondo = PAL.x},
})
V3.LG.enganchar()
-- (logros) fin

-- =====================================================================
-- (4.0) ACTUALIZACION 4.0 "DOOMSDAY: CHOQUE DE PLANETAS"  (ideas de Maximo)
--   * DOOMSDAY 2: el ECLIPSE OSCURO empieza y termina con la escena de cine de DOS PLANETAS
--     QUE CHOCAN y el REY DEL FIN con su MASCARA DE METAL y TRAJE AZUL (evento.lua, el mismo
--     archivo en todos los juegos). Durante el eclipse cae una LLUVIA DE PEDAZOS DE PLANETA:
--     unos se ven al fondo y otros caen de verdad (primero sale su sombra). Al caer dejan un
--     PEDAZO DE PLANETA (material nuevo de la FORJA).
--   * Evento por TIEMPO LIMITADO: hasta el 28 de febrero de 2027. Despues ya no llega el DOOMSDAY.
--   * LA FORJA (forja.lua): con DOOMSITA, PEDAZOS DE PLANETA y GEMAS se fabrican ARMAS,
--     ARMADURAS, MUNICION, BLOQUES y OBJETOS. Se abre en el INVENTARIO (START) y en las TIENDAS (X).
--   * BLOQUES que se ponen (boton Y; ABAJO+Y cambia): TORRETA DE CRISTAL, TRAMPA DE PINCHOS y FOGATA.
--   * COFRES NUEVOS: de MADERA, HIERRO, ORO y DOOMSITA (y el MISTERIOSO), con tapa que se abre.
--   * Enemigo nuevo: METEORIN (roca ardiente que rebota). Sale en el volcan y en el DOOMSDAY.
--   Todo vive en V3.V4 (el archivo ya tiene casi 200 variables locales).
-- =====================================================================
V3.V4 = {
    objetos = {},          -- TORRETAS, TRAMPAS y FOGATAS puestas en la pantalla (8 como maximo)
    anims = {},            -- cofres que se estan abriendo (se reusan)
    impactos = {},         -- pedazos de planeta que van a caer (sombra en el suelo)
    BLOQUES = {"torreta", "trampa", "fogata"},
    NOMBRE_BLOQUE = {torreta = "TORRETA", trampa = "TRAMPA", fogata = "FOGATA"},
    SPR_BLOQUE = {torreta = "v4_torreta", trampa = "v4_trampa", fogata = "v4_fogata"},
    bloque = 1, ultBloque = -9, impT = 3, meteoT = 5,
    escudo = {listo = true, t = 0},
    cache = {},
    METEORO = {1, 0.5, 0.2},
    NOVEDAD = {"NUEVO 4.0: CHOQUE DE PLANETAS!", "NUEVO 4.0: FORJA Y COFRES NUEVOS!"},
    -- (antes) "NUEVO: LOGROS Y TEXTURAS NUEVAS! GANA PUNTOS MAXIMOT EN EL INVENTARIO"
}
V3.V4.EV = require("evento")

-- ---------------------------------------------------------------- dibujos nuevos (se meten al ATLAS una vez)
-- COFRE: L tapa clara, W madera, D veta, M fleje, H remache, K candado, Y brillo del candado, O cerradura,
--        x adentro, T y t el tesoro que brilla
V3.V4.COFRE = {
    cerrado = {".kkkkkkkk.", "kHLLLLLLHk", "kMWDWWDWMk", "kkkkKKkkkk", "kMWWKYWDMk", "kHDWOKWWHk", "kMWWDWWDMk", "kMDDDDDDMk", ".kkkkkkkk."},
    abierto = {".kkkkkkkk.", "kLLLLLLLLk", "kxTtTxtTxk", "kkkkkkkkkk", "kMWWKKWDMk", "kHDWWKWWHk", "kMWWDWWDMk", "kMDDDDDDMk", ".kkkkkkkk."},
    tapa = {".kkkkkkkk.", "kHLLLLLLHk", "kMWDWWDWMk", "kkkkKKkkkk"},
    cuerpo = {"kxTtTxtTxk", "kkkkkkkkkk", "kMWWKKWDMk", "kHDWWKWWHk", "kMWWDWWDMk", "kMDDDDDDMk", ".kkkkkkkk."},
}
V3.V4.PAL_COFRE = {   -- cada tipo cambia las letras por colores de la paleta
    madera   = {L = "s", W = "n", D = "N", M = "g", H = "G", K = "y", Y = "Y", O = "k", x = "x", T = "Y", t = "y"},
    hierro   = {L = "j", W = "J", D = "A", M = "G", H = "w", K = "g", Y = "W", O = "k", x = "x", T = "c", t = "b"},
    oro      = {L = "r", W = "R", D = "A", M = "y", H = "Y", K = "r", Y = "m", O = "k", x = "x", T = "Y", t = "o"},
    doomsita = {L = "p", W = "P", D = "x", M = "m", H = "W", K = "r", Y = "W", O = "x", x = "x", T = "m", t = "p"},
    misterio = {L = "c", W = "P", D = "F", M = "p", H = "w", K = "c", Y = "W", O = "k", x = "x", T = "c", t = "p"},
}
S.v4_meteoro = {"..kkk..", ".kaAak.", "kaoyoAk", "kAyYoak", "kaoyaAk", ".kAaak.", "..kkk.."}
S.v4_torreta = {"...kk...", "..kcck..", "..kwck..", ".kccbck.", ".kbccbk.", "..kbbk..", ".kkGGkk.", "kGGggGGk", "kggggggk", ".kkkkkk."}
S.v4_trampa = {"..k...k..", ".kGk.kGk.", "kGwGkGwGk", "kKKKKKKKk", ".kkkkkkk."}
S.v4_fogata = {".kk...kk.", "knNkkkNnk", ".knnNnnk.", "kNnkkknNk", ".kk...kk."}
S.v4_meteo1 = {"..kkkk..", ".kaooak.", "kaoyYoak", "koyYYyok", "kaoyyoak", ".kaooak.", "..kkkk..", "........"}
S.v4_meteo2 = {"..kkkk..", ".kaAAak.", "kAaooaAk", "kaoyYoak", "kAoyyoAk", ".kaAAak.", "..kkkk..", "........"}
PK_SPR.v4meteoro = "v4_meteoro"
V3.V4.texBase = V3.TEX.atlas
function V3.TEX.atlas()
    V3.V4.texBase()
    local V4 = V3.V4
    for tipo, pal in pairs(V4.PAL_COFRE) do   -- (4.0) COFRES NUEVOS: cerrado, abierto, tapa y cuerpo de cada tipo
        for parte, filas in pairs(V4.COFRE) do ARTE.spr("v4c_" .. tipo .. "_" .. parte, filas, pal) end
    end
end

-- ---------------------------------------------------------------- textos (se arman solo si cambian)
function V3.V4.txt(clave, v, armar)
    local K = V3.V4.cache
    local c = K[clave]
    if not c then c = {}; K[clave] = c end
    if c.v ~= v then c.v = v; c.s = armar(v) end
    return c.s
end
V3.V4.ARMAR_DS = function(n) return "TIENES " .. num(n) .. " DOOMSITAS" end
V3.V4.ARMAR_BLOQUE = function(n) return num(n) end

-- ---------------------------------------------------------------- DOOMSDAY 2: el evento es por tiempo limitado
V3.V4.empezarBase = V3.empezarDD
function V3.empezarDD()
    local V4 = V3.V4
    if not V4.EV.activo() then V3.sinDD = 0; return end   -- (4.0) despues del 28 de febrero ya no llega
    V4.EV.limpiarLluvia()
    for k = #V4.impactos, 1, -1 do V4.impactos[k] = nil end
    V4.impT, V4.meteoT = 3, 5
    V4.empezarBase()
end
V3.V4.cineBase = V3.verCine
function V3.verCine(modo, titulo, frases, dur, alFin)
    if modo == "entra" then dur = math.max(dur, 4.6) end   -- (4.0) que se vean bien los planetas chocar
    V3.V4.cineBase(modo, titulo, frases, dur, alFin)
end
V3.V4.cancelarBase = V3.cancelarDD
function V3.cancelarDD()
    V3.V4.cancelarBase()
    V3.V4.EV.limpiarLluvia()
    for k = #V3.V4.impactos, 1, -1 do V3.V4.impactos[k] = nil end
end
-- (antes) V3.dibCine: solo el REY DEL FIN con casco azul sobre la pantalla oscura
V3.V4.dibCineViejo = V3.dibCine
function V3.dibCine(c)
    local V4 = V3.V4
    local EV = V4.EV
    local parpadeo = floor(G.t * 5) % 2 == 0
    local barra = floor(26 * min(1, c.t / 0.35))
    if c.modo == "entra" then
        EV.dibujarChoque(c.t, 0, 0, W + 30, H, 1)            -- dos planetas se acercan y CHOCAN
        if c.t > 2 and V3.LG then V3.LG.ganar("choque") end
    else
        EV.dibujarChoque(c.t + 3.2, 0, 0, W + 30, H, 0.7)    -- queda el planeta ardiendo
        lg.setColor(0, 0, 0, 0.35); rect(0, 0, W, H)
    end
    -- el REY DEL FIN a la izquierda (mascara de metal, traje azul y capa), la camara tiembla
    local tx, ty = rnd(-1, 1), rnd(-1, 1)
    local y, modo, flash = 50, "parado", false
    if c.modo == "entra" then
        y = 50 - max(0, 1 - c.t * 1.5) * 70 + floor(sin(G.t * 3) * 2)
        modo = (c.t > 1.6) and "risa" or "parado"
    elseif c.modo == "habla" then modo = "furia"
    else
        y = 50 + max(0, c.t - 1.4) * 22
        modo = "derrota"
        flash = floor(c.t * 12) % 2 == 0 and c.t < 1.4
        tx, ty = rnd(-2, 2), rnd(-1, 1)
    end
    EV.dibujarVillano(52 + tx, y + ty, 2, G.t, modo, flash)
    -- barras negras de cine (igual que en la 3.0)
    color("x"); rect(0, 0, W, barra); rect(0, H - barra, W, barra)
    color("r", 0.8); rect(0, barra - 1, W, 1); rect(0, H - barra, W, 1)
    if barra >= 26 then
        textoB(c.titulo, 100 - floor(textoAncho(c.titulo, 2) / 2), 7, 2, parpadeo and "r" or "y", "R")
        local i = min(#c.frases, floor(c.t / c.dur * #c.frases) + 1)
        local f = c.frases[i]
        texto("REY DEL FIN:", 6, H - 24, 1, "b")
        textoB(f, 100 - floor(textoAncho(f, 2) / 2), H - 15, 2, "w", "B")
    end
end
-- el jefe: ahora es el REY DEL FIN de evento.lua (antes: V3.dibRey, robot de casco azul con corona)
JT.reyfin.dibujarViejo = JT.reyfin.dibujar
JT.reyfin.dibujar = function(b, ox, oy)
    color("x", 0.35); lg.ellipse("fill", b.x + ox, b.y + oy + 24, 18, 4)
    local herido = b.inv > 0.2 and floor(b.inv * 20) % 2 == 0
    local modo = (b.estado == "baja") and "risa" or ((b.hp <= 9) and "furia" or "parado")
    V3.V4.EV.dibujarVillano(b.x + ox, b.y + oy - 30 + sin(b.t * 2), 1.3, G.t, modo, herido)
    lg.setColor(1, 1, 1, 1)
end
-- al sobrevivir y al vencer al REY sale un COFRE DOOMSITA
V3.V4.sobrevivioBase = V3.sobrevivio
function V3.sobrevivio(...)
    V3.V4.sobrevivioBase(...)
    V3.V4.EV.limpiarLluvia()
    for k = #V3.V4.impactos, 1, -1 do V3.V4.impactos[k] = nil end
    V3.V4.ponerCofreDS()
end
V3.V4.vencioBase = V3.vencioRey
function V3.vencioRey(...)
    V3.V4.vencioBase(...)
    V3.V4.ponerCofreDS()
    for k = 1, 3 do Pick.nuevo("v4meteoro", PW / 2 - 20 + k * 10, PH / 2 + 22, 20) end
end
function V3.V4.ponerCofreDS()
    if not G.area or G.area.tipo ~= "mundo" then return end
    local x, y = Area.puntoLibre(24)
    local k = Pick.nuevo("v4cofreDS", x + 4, y + 4)
    k.fijo = true
    V3.V4.cofreDS = k
    UI.pistaUnaVez("v4cofreDS", "UN COFRE DOOMSITA! TOCALO PARA ABRIRLO", 3)
end

-- ---------------------------------------------------------------- enemigo nuevo: METEORIN (roca ardiente que rebota)
ETIPO.meteorin = {hp = 3, vel = 46, dano = 2, spr = "espi", vuela = true, nombre = "METEORIN"}
function IA.meteorin(e, dt)
    e.oculto = false
    if not e.mx then local a = (rnd(0, 3) + 0.5) * pi / 2; e.mx, e.my = cos(a), sin(a) end
    local bx = Ene.mover(e, e.mx * e.vel * dt, 0)
    if bx then e.mx = -e.mx end
    local by = Ene.mover(e, 0, e.my * e.vel * dt)
    if by then e.my = -e.my end
    if rnd() < dt * 8 then Part.nueva(e.x + 4, e.y + 6, rnd(-8, 8), -12, 0.35, (rnd() < 0.5) and "o" or "y", 1, 0) end
end
V3.V4.eneNuevoBase = Ene.nuevo
function Ene.nuevo(tipo, x, y, reg, mini)
    local e = V3.V4.eneNuevoBase(tipo, x, y, reg, mini)
    if tipo == "meteorin" then e.s1, e.s2 = "v4_meteo1", "v4_meteo2" end   -- su propio dibujo (igual en todas las regiones)
    return e
end
table.insert(REG_ENE.V, "meteorin")   -- tambien vive en el volcan

-- ---------------------------------------------------------------- PEDAZO DE PLANETA, cofres y lo que sueltan los enemigos
V3.V4.matarBase = Ene.matar
function Ene.matar(e)
    V3.V4.matarBase(e)
    if e.mini then return end
    local cx, cy = e.x + e.w / 2, e.y + e.h / 2
    local p = (e.tipo == "meteorin") and 1 or ((e.tipo == "sombrita") and 0.15 or 0.04)
    if rnd() < p then Pick.nuevo("v4meteoro", cx + 3, cy, 10) end
end
V3.V4.tomarBase = Pick.tomar
function Pick.tomar(k)
    local V4 = V3.V4
    local F = V4.FJ
    if k.tomado or k.abierto then return end
    local t = k.tipo
    if t == "v4meteoro" then
        k.tomado = true
        F.agregar("meteoro", 1); F.agregar("meteorototal", 1)
        Snd.sonar(SFX.gema)
        Part.estallido(k.x, k.y, "o", 6)
        UI.pistaUnaVez("v4meteoro", "UN PEDAZO DE PLANETA! SIRVE PARA LA FORJA (START)", 3)
        return
    elseif t == "v4cofreDS" then
        k.tomado = true
        V4.abrirAnim(k.x, k.y, "doomsita")
        local ds, me = rnd(3, 5), rnd(2, 3)
        save.doomsitas = min(999, (save.doomsitas or 0) + ds)
        F.agregar("meteoro", me); F.agregar("meteorototal", me)
        Jug.sumarGemas(30)
        Snd.sonar(SFX.secreto)
        Part.estallido(k.x, k.y, "p", 16); Part.estallido(k.x, k.y, "m", 10)
        UI.pista("COFRE DOOMSITA: +" .. ds .. " DOOMSITAS, +" .. me .. " PEDAZOS Y 30 GEMAS", 3)
        if V3.LG then V3.LG.ganar("cofre_ds") end
        V4.cofreDS = nil
        Sav.guardar()
        return
    elseif t == "cofre" then
        V4.abrirAnim(k.x, k.y, V4.tipoCofre(k))
        V3.V4.tomarBase(k)
        F.agregar("meteoro", 1); F.agregar("meteorototal", 1)   -- (4.0) los cofres traen un PEDAZO DE PLANETA
        return
    elseif t == "v3cofreM" then
        V4.abrirAnim(k.x, k.y, "misterio")
        V3.V4.tomarBase(k)
        local me = rnd(1, 2)
        F.agregar("meteoro", me); F.agregar("meteorototal", me)
        return
    end
    V3.V4.tomarBase(k)
end
function V3.V4.tipoCofre(k)
    if k.v4tipo then return k.v4tipo end
    local c = k.contenido
    if c and c[1] == "item" then return "oro" elseif c and c[1] == "gemas" then return "hierro" end
    return "madera"
end
function V3.V4.abrirAnim(x, y, tipo)
    local A = V3.V4.anims
    local a
    for i = 1, #A do if A[i].t >= 1 then a = A[i]; break end end
    if not a then
        if #A >= 4 then a = A[1] else a = {}; A[#A + 1] = a end
    end
    a.x, a.y, a.tipo, a.t = x, y, tipo, 0
end
-- los cofres se dibujan con su textura nueva (antes: sprC(k.abierto and "cofreA" or "cofre", ...))
V3.V4.pickDibBase = Pick.dibujar
V3.V4.COFRES = {cofre = true, v3cofreM = true, v4cofreDS = true}
function Pick.dibujar(ox, oy)
    local V4 = V3.V4
    local l = Pick.lista
    for i = 1, #l do
        local k = l[i]
        if not k.tomado then
            local parpadea = k.vida and (k.vida - k.t < 2) and floor(k.t * 10) % 2 == 0
            if not parpadea then
                lg.setColor(1, 1, 1, 1)
                if V4.COFRES[k.tipo] then
                    local tipo = (k.tipo == "cofre") and V4.tipoCofre(k) or ((k.tipo == "v4cofreDS") and "doomsita" or "misterio")
                    local abriendo = false
                    for a = 1, #V4.anims do local an = V4.anims[a]; if an.t < 1 and an.x == k.x and an.y == k.y then abriendo = true end end
                    if not abriendo then sprC("v4c_" .. tipo .. (k.abierto and "_abierto" or "_cerrado"), k.x + ox, k.y + oy) end
                    if not k.abierto and floor(k.t * 2 + k.x) % 4 == 0 then   -- un brillo que recorre el cofre
                        color("W", 0.8); rect(floor(k.x + ox - 3 + (k.t * 20) % 7), floor(k.y + oy - 3), 1, 1)
                    end
                    if k.tipo == "v3cofreM" then texto("?", floor(k.x + ox - 1), floor(k.y + oy - 12 + sin(k.t * 4) * 1.5), 1, "c") end
                else
                    local bob = (k.tipo == "estrella" or k.tipo == "contenedor" or k.tipo == "llave" or k.tipo == "superchispa" or k.tipo == "v4meteoro") and floor(sin(k.t * 4) * 2) or 0
                    sprC(PK_SPR[k.tipo], k.x + ox, k.y + oy + bob)
                    if k.tipo == "estrella" and floor(k.t * 6) % 3 == 0 then sprC("chispa", k.x + ox + 6, k.y + oy - 5 + bob) end
                end
            end
        end
    end
end

-- ---------------------------------------------------------------- LA FORJA: lo que hace cada cosa
function V3.V4.espadaExtra()
    local F = V3.V4.FJ
    if not F then return 0 end
    if F.tiene("espada_ds") then return 2 elseif F.tiene("espada_meteoro") then return 1 end
    return 0
end
function V3.V4.velExtra() return (V3.V4.FJ and V3.V4.FJ.tiene("botas")) and 1.15 or 1 end
-- la espada brilla con el color de la que forjaste
V3.V4.dibEspadaV3 = Jug.dibEspada
function Jug.dibEspada(x, y, dir)
    local F = V3.V4.FJ
    if F and F.tiene("espada_ds") then lg.setColor(0.85, 0.5, 1, 1); V3.dibEspadaBase(x, y, dir); lg.setColor(1, 1, 1, 1)
    elseif F and F.tiene("espada_meteoro") then lg.setColor(1, 0.72, 0.45, 1); V3.dibEspadaBase(x, y, dir); lg.setColor(1, 1, 1, 1)
    else V3.V4.dibEspadaV3(x, y, dir) end
end
-- ARCO DOOMSITA, FLECHAS DE FUEGO y BOMBA DOOMSITA: se le agregan a lo que lanzas con B
V3.V4.usarBase = Jug.usar
function Jug.usar()
    local V4 = V3.V4
    local F = V4.FJ
    local id0 = G.lanzId
    V4.usarBase()
    if G.lanzId == id0 then return end
    local p
    for i = 1, NPROJ do local q = Proj.lista[i]; if q.activo and q.lanz == G.lanzId then p = q end end
    if not p then return end
    if p.tipo == "flecha" then
        if F.tiene("arco_ds") then p.dano = p.dano * 2 end
        if F.usar("flechas_fuego", 1) then p.dano = p.dano + 2; p.v4fuego = true; Snd.sonar(SFX.fuego) end
    elseif p.tipo == "bomba" and F.usar("bomba_ds", 1) then
        p.v4ds = true
    end
end
PF.v4bombaBase = PF.bomba
function PF.bomba(p, dt)
    if p.v4ds then
        if p.t >= 1.4 then p.activo = false; V3.V4.explotarDS(p.x, p.y) end
        return
    end
    PF.v4bombaBase(p, dt)
end
function V3.V4.explotarDS(x, y)
    -- primero el golpe grande (radio 42, 8 de dano); luego la explosion de siempre (rompe rocas rajadas)
    local l = Ene.lista
    for i = 1, #l do
        local e = l[i]
        local ex, ey = e.x + e.w / 2, e.y + e.h / 2
        if not e.muerto and (ex - x) ^ 2 + (ey - y) ^ 2 < 42 * 42 then Ene.herir(e, 8, "bomba", ex - x, ey - y) end
    end
    if G.jefe then Jefe.golpe(x - 34, y - 34, 68, 68, 6, "bomba") end
    Part.estallido(x, y, "p", 18); Part.estallido(x, y, "m", 12)
    Proj.explotar(x, y)
    G.temblor = 0.45
end
-- piedras de cristal de la TORRETA (no abren rejas ni derriten hielo: solo pegan a los enemigos)
function PF.v4cristal(p, dt)
    p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt
    if p.t > 1.2 or fuera(p) or not Area.pasa(Area.tileEn(p.x, p.y), "bala") then p.activo = false; return end
    if Proj.golpea(p.x, p.y, 3, p.dano, "flecha", p.vx, p.vy) then Part.estallido(p.x, p.y, "c", 4); p.activo = false end
end
-- ARMADURAS: un ESCUDO que aguanta un golpe completo y se recarga
V3.V4.danarBase = Jug.danar
function Jug.danar(d, fx, fy)
    local V4 = V3.V4
    local E = V4.escudo
    if E.listo and V4.recargaEscudo() and P.inv <= 0 and not P.dios and not G.celebra and not G.scroll and not G.fade
        and G.estado == "juego" and V2.super <= 0 then
        E.listo, E.t = false, V4.recargaEscudo()
        P.inv = 0.8
        Snd.sonar(SFX.tink)
        Part.estallido(P.x + 4, P.y + 4, "c", 10)
        UI.pistaUnaVez("v4escudo", "TU ARMADURA DETUVO EL GOLPE! SE RECARGA SOLA", 2.5)
        return
    end
    V4.danarBase(d, fx, fy)
end
function V3.V4.recargaEscudo()
    local F = V3.V4.FJ
    if F.tiene("armadura_ds") then return 12 elseif F.tiene("armadura_meteoro") then return 30 end
    return nil
end
-- ELIXIR DE PLANETA: si te quedas sin corazones (y no tienes pocion) te levanta con todo
V3.V4.caerBase = Jug.caer
function Jug.caer()
    local F = V3.V4.FJ
    if save.pociones <= 0 and F.usar("elixir", 1) then
        save.vida = save.corMax
        P.inv = 1.5
        UI.celebrar("i_pocion", "EL ELIXIR DE PLANETA TE SALVO!", "TUS CORAZONES SE LLENARON")
        return
    end
    V3.V4.caerBase()
end

-- ---------------------------------------------------------------- BLOQUES: TORRETA, TRAMPA y FOGATA (boton Y)
function V3.V4.hayBloques()
    local F = V3.V4.FJ
    for _, id in ipairs(V3.V4.BLOQUES) do if F.cantidad(id) > 0 then return true end end
    return false
end
function V3.V4.yApretada()
    local L = V2.sticks
    for i = 1, #L do if L[i]:isGamepad() and L[i]:isGamepadDown("y") then return true end end
    return love.keyboard.isDown("g")
end
function V3.V4.accionBloque()
    local V4 = V3.V4
    if G.estado ~= "juego" or V3.cine or G.fade or G.scroll or G.celebra or G.finalT then return end
    local ahora = love.timer.getTime()
    if ahora - V4.ultBloque < 0.15 then return end   -- (la Y llega como tecla y como boton: una sola vez)
    V4.ultBloque = ahora
    V4.ponerBloque()
end
function V3.V4.ponerBloque()
    local V4 = V3.V4
    local F = V4.FJ
    local L = V4.BLOQUES
    if G.ent.abajo then   -- ABAJO + Y: cambiar de bloque
        for k = 1, #L do
            V4.bloque = V4.bloque % #L + 1
            if F.cantidad(L[V4.bloque]) > 0 then break end
        end
        Snd.sonar(SFX.menu)
        UI.pista("BLOQUE: " .. V4.NOMBRE_BLOQUE[L[V4.bloque]] .. " (" .. F.cantidad(L[V4.bloque]) .. ")", 1.5)
        return
    end
    if F.cantidad(L[V4.bloque]) <= 0 then
        for k = 1, #L do if F.cantidad(L[k]) > 0 then V4.bloque = k; break end end
    end
    local id = L[V4.bloque]
    local x, y = P.x + 4 + DX[P.dir] * 11, P.y + 4 + DY[P.dir] * 11
    if #V4.objetos >= 8 or x < TS or x > PW - TS or y < TS or y > PH - TS or not Area.libre(x - 4, y - 4, 8, 8, "ene") then
        Snd.sonar(SFX.no); UI.pista("AQUI NO SE PUEDE PONER", 1.2); return
    end
    F.usar(id, 1)
    local o = {tipo = id, x = x, y = y, t = 0, cd = 0.4, usos = 3}
    o.vida = (id == "torreta") and 20 or ((id == "fogata") and 25 or 999)
    V4.objetos[#V4.objetos + 1] = o
    Snd.sonar(SFX.acepta)
    Part.estallido(x, y, (id == "torreta") and "c" or ((id == "fogata") and "o" or "G"), 8)
    local nt = 0
    for _, ob in ipairs(V4.objetos) do if ob.tipo == "torreta" then nt = nt + 1 end end
    if nt >= 3 and V3.LG then V3.LG.ganar("fortaleza") end
end
V3.V4.limpiarBase = Area.limpiarEntidades
function Area.limpiarEntidades()
    V3.V4.limpiarBase()
    local O = V3.V4.objetos
    for k = #O, 1, -1 do O[k] = nil end
    for k = #V3.V4.impactos, 1, -1 do V3.V4.impactos[k] = nil end
    V3.V4.cofreDS = nil
end
function V3.V4.actualizarObjetos(dt)
    local O = V3.V4.objetos
    local l = Ene.lista
    for k = #O, 1, -1 do
        local o = O[k]
        o.t = o.t + dt
        if o.tipo == "torreta" then   -- dispara cristales al enemigo mas cercano
            o.cd = o.cd - dt
            if o.cd <= 0 then
                local mejor, tx, ty = 85 * 85, nil, nil
                for i = 1, #l do
                    local e = l[i]
                    if not e.muerto and not e.oculto then
                        local dx, dy = e.x + e.w / 2 - o.x, e.y + e.h / 2 - o.y
                        local d2 = dx * dx + dy * dy
                        if d2 < mejor then mejor, tx, ty = d2, dx, dy end
                    end
                end
                local b = G.jefe
                if not tx and b and not b.muerto then
                    local jx, jy, ok = Jefe.objetivo(b)
                    if jx and ok ~= false then tx, ty = jx - o.x, jy - o.y end
                end
                if tx then
                    local d = max(1, sqrt(tx * tx + ty * ty))
                    Proj.nuevo("v4cristal", o.x, o.y - 4, tx / d * 120, ty / d * 120, true, 1)
                    Snd.sonar(SFX.texto)
                    o.cd = 0.9
                else o.cd = 0.3 end
            end
        elseif o.tipo == "trampa" then   -- pincha y atonta al enemigo que la pisa
            for i = 1, #l do
                local e = l[i]
                if not e.muerto and not e.oculto and e.inv <= 0 and choca(o.x - 4, o.y - 3, 8, 6, e.x, e.y, e.w, e.h) then
                    if Ene.herir(e, 2, "espada", 0, 0) then
                        if not e.muerto then e.aturdido = 1.5 end
                        o.usos = o.usos - 1
                        Part.estallido(o.x, o.y, "G", 5)
                    end
                end
            end
            if o.usos <= 0 then o.vida = 0 end
        elseif o.tipo == "fogata" then   -- cerca de la fogata recuperas medio corazon cada 3 segundos
            o.cd = o.cd - dt
            if o.cd <= 0 then
                o.cd = 3
                local dx, dy = P.x + 4 - o.x, P.y + 4 - o.y
                if dx * dx + dy * dy < 22 * 22 and save.vida < save.corMax then
                    save.vida = min(save.corMax, save.vida + 1)
                    Part.estallido(P.x + 4, P.y, "m", 4)
                end
            end
            if rnd() < dt * 10 then Part.nueva(o.x + rnd(-2, 2), o.y - 6, rnd(-4, 4), -18, 0.5, (rnd() < 0.5) and "o" or "y", 1, 0) end
        end
        if o.t >= o.vida then table.remove(O, k); Part.estallido(o.x, o.y, "K", 5) end
    end
end

-- ---------------------------------------------------------------- cada paso del juego
V3.V4.pasoBase = V3.paso
function V3.paso(dt)
    V3.V4.pasoBase(dt)
    if save then V3.V4.paso(dt) end
end
function V3.V4.paso(dt)
    local V4 = V3.V4
    local dd = V3.dd
    local ecl = dd.activo and dd.fase == "eclipse" and G.area == dd.area
    V4.EV.lluvia(dt, ecl and 12 or 0)   -- (sin eclipse los pedazos solo terminan de caer)
    if ecl then
        V4.impT = V4.impT - dt
        if V4.impT <= 0 and #V4.impactos < 3 then   -- un pedazo de planeta va a caer: primero su sombra
            V4.impT = 3.5 + rnd() * 3
            local x, y = Area.puntoLibre(14)
            V4.impactos[#V4.impactos + 1] = {x = x + 4, y = y + 4, t = 1.2}
        end
        V4.meteoT = V4.meteoT - dt
        if V4.meteoT <= 0 then
            V4.meteoT = 7
            if Ene.vivos() < 8 then
                local x, y = Area.puntoLibre(60)
                Ene.nuevo("meteorin", x, y, G.area.reg or "B")
                Part.estallido(x + 4, y + 4, "o", 8)
            end
        end
    end
    local I = V4.impactos
    for k = #I, 1, -1 do
        local m = I[k]
        m.t = m.t - dt
        if m.t <= 0 then
            table.remove(I, k)
            Snd.sonar(SFX.romper)
            G.temblor = max(G.temblor, 0.2)
            Part.estallido(m.x, m.y, "o", 12); Part.estallido(m.x, m.y, "K", 8)
            local dx, dy = P.x + 4 - m.x, P.y + 4 - m.y
            if dx * dx + dy * dy < 12 * 12 then Jug.danar(2, m.x, m.y) end
            Pick.nuevo("v4meteoro", m.x, m.y, 12)
        end
    end
    V4.actualizarObjetos(dt)
    -- ESCUDO de la armadura
    local E = V4.escudo
    if not E.listo then
        E.t = E.t - dt
        if E.t <= 0 then E.listo = true end
    end
    -- FLECHAS DE FUEGO: dejan chispas
    if V3.projVivo then
        local L = Proj.lista
        for i = 1, NPROJ do
            local p = L[i]
            if p.activo and p.v4fuego and rnd() < 0.6 then Part.nueva(p.x, p.y, 0, 0, 0.3, (rnd() < 0.5) and "o" or "y", 1, 0) end
        end
    end
end

-- ---------------------------------------------------------------- dibujos encima de la escena
V3.V4.dibBase = V2.dibujar
function V2.dibujar(ox, oy)
    V3.V4.dibBase(ox, oy)
    V3.V4.dibujar(ox, oy)
end
function V3.V4.dibujar(ox, oy)
    local V4 = V3.V4
    if not save then return end
    -- TORRETAS, TRAMPAS y FOGATAS
    local O = V4.objetos
    for k = 1, #O do
        local o = O[k]
        local fin = (o.vida - o.t < 2) and floor(o.t * 10) % 2 == 0
        if not fin then
            lg.setColor(1, 1, 1, 1)
            local x, y = o.x + ox, o.y + oy
            if o.tipo == "torreta" then
                sprC("v4_torreta", x, y - 3)
                color("c", 0.25 + 0.15 * sin(G.t * 6 + k)); rect(floor(x) - 1, floor(y) - 8, 2, 2)
            elseif o.tipo == "trampa" then sprC("v4_trampa", x, y)
            else
                sprC("v4_fogata", x, y + 2)
                sprC((floor(G.t * 10 + k) % 2 == 0) and "fuego1" or "fuego2", x, y - 3)
                color("o", 0.12 + 0.05 * sin(G.t * 9)); lg.circle("fill", x, y, 20, 16)
            end
        end
    end
    -- piedras de cristal de las torretas y bombas doomsita
    if V3.projVivo then
        local L = Proj.lista
        for i = 1, NPROJ do
            local p = L[i]
            if p.activo then
                if p.tipo == "v4cristal" then
                    color("c"); rect(floor(p.x + ox) - 1, floor(p.y + oy) - 1, 3, 3)
                    color("W"); rect(floor(p.x + ox), floor(p.y + oy), 1, 1)
                elseif p.v4ds then
                    color("p", 0.35 + 0.25 * sin(G.t * 14)); lg.circle("fill", p.x + ox, p.y + oy, 7, 12)
                end
            end
        end
    end
    -- sombra de los pedazos que van a caer (crece y parpadea)
    local I = V4.impactos
    for k = 1, #I do
        local m = I[k]
        local p = 1 - m.t / 1.2
        color("x", 0.25 + 0.35 * p); lg.ellipse("fill", m.x + ox, m.y + oy, 3 + p * 6, 2 + p * 3)
        if floor(m.t * 10) % 2 == 0 then color("r", 0.7); rect(floor(m.x + ox) - 1, floor(m.y + oy) - 1, 2, 2) end
        -- la roca bajando con su fuego
        local yy = m.y + oy - m.t * 90
        color("o", 0.6); rect(floor(m.x + ox) - 1, floor(yy) - 6, 2, 5)
        lg.setColor(1, 1, 1, 1); sprC("v4_meteoro", m.x + ox, yy)
    end
    -- cofres que se abren: la tapa se levanta, sale luz y saltan chispas
    local A = V4.anims
    for k = 1, #A do
        local a = A[k]
        if a.t < 1 then
            local p = a.t
            local x, y = a.x + ox, a.y + oy
            local col = (a.tipo == "doomsita" or a.tipo == "misterio") and "p" or "y"
            lg.setBlendMode("add")
            color(col, (1 - p) * 0.35)
            lg.polygon("fill", x - 3, y - 2, x + 3, y - 2, x + 6, y - 16, x - 6, y - 16)
            lg.setBlendMode("alpha")
            local fin = (a.tipo == "madera" or a.tipo == "hierro" or a.tipo == "oro") and 1 or ((p > 0.7) and (1 - (p - 0.7) / 0.3) or 1)
            lg.setColor(1, 1, 1, fin)
            spr("v4c_" .. a.tipo .. "_cuerpo", x - 5, y - 2)
            lg.draw(ATLAS, Q["v4c_" .. a.tipo .. "_tapa"], floor(x - 5), floor(y - 1), -min(1, p * 3) * 1.9, 1, 1, 0, 3)
            for s = 0, 5 do
                local ang = s * 1.05 + p * 4
                local rr = 3 + p * 14
                color((s % 2 == 0) and col or "W", 1 - p)
                rect(floor(x + cos(ang) * rr), floor(y - 2 + sin(ang) * rr * 0.7), 1, 1)
            end
        end
    end
    -- LLUVIA DE PEDAZOS DE PLANETA (al fondo, en el eclipse)
    local dd = V3.dd
    if dd.activo and G.area == dd.area then
        lg.push(); lg.translate(ox, oy)
        V4.EV.dibujarLluvia(PW, PH)
        lg.pop()
    end
    -- ESCUDO listo: una burbujita azul alrededor de MAXI
    if V4.escudo.listo and V4.recargaEscudo() and not G.scroll then
        local F = V4.FJ
        color(F.tiene("armadura_ds") and "p" or "c", 0.16 + 0.08 * sin(G.t * 4))
        lg.circle("line", P.x + 4 + ox, P.y + 3 + oy, 8, 14)
    end
    -- BRUJULA DEL TESORO: una flechita apunta al cofre de la pantalla
    if V4.FJ.tiene("brujula") and not G.scroll then
        local k = (V4.cofreDS and not V4.cofreDS.tomado and V4.cofreDS) or (V3.cofreK and not V3.cofreK.tomado and V3.cofreK)
        if k then
            local dx, dy = k.x - P.x - 4, k.y - P.y - 4
            local d = sqrt(dx * dx + dy * dy)
            if d > 14 then
                dx, dy = dx / d, dy / d
                local px, py = P.x + 4 + dx * 12 + ox, P.y + 4 + dy * 12 + oy
                color("y", 0.6 + 0.4 * sin(G.t * 6))
                lg.polygon("fill", px + dx * 3, py + dy * 3, px - dy * 2 - dx, py + dx * 2 - dy, px + dy * 2 - dx, py - dx * 2 - dy)
            end
        end
    end
    lg.setColor(1, 1, 1, 1)
end
-- el bloque que traes (abajo a la izquierda) y los cofres que se abren avanzan solos
V3.V4.avisosBase = Dib.avisos
function Dib.avisos()
    V3.V4.avisosBase()
    local V4 = V3.V4
    if G.estado ~= "juego" or V3.cine or not save or G.celebra then return end
    if V4.hayBloques() then
        local id = V4.BLOQUES[V4.bloque]
        local n = V4.FJ.cantidad(id)
        color("x", 0.6); rect(2, H - 13, 24, 11)
        lg.setColor(1, 1, 1, (n > 0) and 1 or 0.35)
        sprC(V4.SPR_BLOQUE[id], 9, H - 8)
        texto(V4.txt("bl", n, V4.ARMAR_BLOQUE), 16, H - 10, 1, (n > 0) and "w" or "g")
    end
end
V3.V4.juegoBase = Juego.actualizar
function Juego.actualizar(dt)
    local A = V3.V4.anims
    for k = 1, #A do if A[k].t < 1 then A[k].t = A[k].t + dt end end
    V3.V4.juegoBase(dt)
end

-- ---------------------------------------------------------------- botones: Y pone bloques; FORJA en el INVENTARIO y en la TIENDA
V3.V4.botonBase = Ent.boton
function Ent.boton(b)
    local V4 = V3.V4
    if b == "x" and G.estado == "juego" and V4.hayBloques() and V4.yApretada() then V4.accionBloque(); return end   -- (en la consola X y Y llegan como la tecla C)
    V4.botonBase(b)
end
V3.V4.padBase = love.gamepadpressed
function love.gamepadpressed(js, b)
    local V4 = V3.V4
    if b == "y" and G.estado == "juego" and V4.hayBloques() then V4.accionBloque(); return end
    if V4.padBase then return V4.padBase(js, b) end
end
V3.V4.teclaBase = love.keypressed
function love.keypressed(k, ...)
    if k == "g" and G.estado == "juego" then V3.V4.accionBloque(); return end   -- (en la PC: G pone el bloque)
    if V3.V4.teclaBase then return V3.V4.teclaBase(k, ...) end
end
V3.V4.invBoton = BOTON.inventario
function BOTON.inventario(b)
    local m = G.menu
    if b == "a" and m.inv == 10 and not m.confirmar then Snd.sonar(SFX.acepta); V3.V4.FJ.pantalla(); return end
    V3.V4.invBoton(b)
end
V3.V4.invDir = DIR_MENU.inventario
function DIR_MENU.inventario(d)
    local m = G.menu
    if m.confirmar then return end
    if m.inv == 10 then
        if d == 2 then m.inv = 9; Snd.sonar(SFX.menu) end
        return
    end
    if d == 1 and (m.inv == 7 or m.inv == 8 or m.inv == 9) then m.inv = 10; Snd.sonar(SFX.menu); return end
    V3.V4.invDir(d)
end
V3.V4.invDib = Dib.inventario
function Dib.inventario()
    V3.V4.invDib()
    local V4 = V3.V4
    local sel = G.menu.inv == 10
    local b = floor(G.t * 4) % 2
    color("x"); rect(0, 177, W, 23)
    local s = V4.FJ.textoMenu()
    local w = textoAncho(s, 1)
    marco(100 - floor(w / 2) - 6, 177, w + 12, 9, sel and "P" or "F", sel and "o" or "u", 0.95)
    if sel then texto(">", 100 - floor(w / 2) - 12 + b, 179, 1, "o"); texto("<", 100 + floor(w / 2) + 8 - b, 179, 1, "o") end
    textoC(s, 100, 179, 1, sel and "y" or "o")
    if floor(G.t / 3) % 2 == 0 then textoC("A EQUIPAR   L1/R1 CAMBIAR   START VOLVER", 100, 191, 1, "U")
    else
        local EV = V4.EV
        textoC(EV.textoAviso(), 100, 191, 1, EV.activo() and ((floor(G.t * 3) % 2 == 0) and "r" or "y") or "g")
    end
end
DIBUJO.inventario = Dib.inventario
V3.V4.tiendaBoton = BOTON.tienda
function BOTON.tienda(b)
    if b == "x" then Snd.sonar(SFX.acepta); V3.V4.FJ.pantalla(); return end
    V3.V4.tiendaBoton(b)
end
-- la TIENDA: el texto de las DOOMSITAS ya no se arma en cada cuadro, y abajo dice X: FORJA
-- (antes) Dib.tienda de la 3.0 armaba "TIENES " .. num(..) .. " DOOMSITAS" en cada cuadro
function Dib.tienda()
    V3.tiendaBase()
    local tn = G.tienda
    local hay = false
    for i, id in ipairs(tn.lista) do
        local p = PRODUCTOS[id]
        if p.doomsita then
            hay = true
            local y = 54 + (i - 1) * ((#tn.lista > 6) and 11 or ((#tn.lista > 5) and 13 or 15))
            color((i == tn.sel) and "P" or "x"); rect(145, y + 1, 9, 9)
            lg.setColor(1, 1, 1, 1); spr("v3_doomsita", 146, y + 2)
        end
    end
    if hay then
        lg.setColor(1, 1, 1, 1); spr("v3_doomsita", 60, 139)
        texto(V3.V4.txt("ds", save.doomsitas or 0, V3.V4.ARMAR_DS), 70, 140, 1, "m")
    end
    textoC(V3.V4.FJ.textoMenu() == "FORJA !" and "X: FORJA !" or "X: FORJA", 100, 155, 1, "o")
end
DIBUJO.tienda = Dib.tienda
-- el TITULO: la barra de abajo cambia cada 3 segundos (tu progreso, el aviso del evento y lo NUEVO)
V3.V4.tituloBase = MENU3.titulo
function MENU3.titulo()
    V3.V4.tituloBase()
    if G.menu.borrar then return end
    local V4 = V3.V4
    local EV = V4.EV
    local fase = floor(G.t / 3) % 4
    if fase == 0 then return end
    local s, col
    if fase == 1 then
        s = EV.textoAviso()
        col = EV.activo() and ((floor(G.t * 3) % 2 == 0) and "r" or "y") or "g"
    else
        s = V4.NOVEDAD[fase - 1]
        col = (fase == 2) and "o" or "c"
    end
    color("x"); rect(0, 179, W, 9)
    textoC(s, 100, 181, 1, col)
end
DIBUJO.titulo = MENU3.titulo

-- ---------------------------------------------------------------- (4.0) OPTIMIZACION: la barra de arriba (HUD)
-- (antes) el lienzo del HUD se volvia a pintar 4 veces por segundo solo por el parpadeo del minimapa.
-- Ahora se pinta solo cuando cambia algo (o cada 2 s) y el cuadrito que parpadea se dibuja encima.
function Dib.hud()
    if not V3.hudCv then V3.hudCv = lg.newCanvas(W, HUD); V3.hudCv:setFilter("nearest", "nearest") end
    local a, h = G.area, V3.hk
    local llaves = (a.tipo == "maz") and save.llaves[a.n] or -1
    if h.g ~= save.gemas or h.v ~= save.vida or h.c ~= save.corMax or h.l ~= llaves or h.b ~= save.bombas or h.f ~= save.flechas
        or h.p ~= save.pociones or h.e ~= save.eq or h.a ~= a or h.r ~= a.rx or h.y ~= a.ry or G.t - (h.t or -9) > 2 or G.t < (h.t or 0) then
        h.g, h.v, h.c, h.l, h.b, h.f, h.p, h.e, h.a, h.r, h.y, h.t = save.gemas, save.vida, save.corMax, llaves, save.bombas, save.flechas,
            save.pociones, save.eq, a, a.rx, a.ry, G.t
        local prev = lg.getCanvas()
        local t = G.t
        G.t = 0   -- se pinta con el cuadrito del minimapa en su primer color
        lg.push("all")
        lg.setCanvas(V3.hudCv); lg.origin(); lg.clear(0, 0, 0, 0)
        V3.hudBase()
        lg.pop()
        lg.setCanvas(prev)
        G.t = t
    end
    lg.setColor(1, 1, 1, 1)
    lg.draw(V3.hudCv, 0, 0)
    if floor(G.t * 4) % 2 == 1 then   -- el parpadeo del lugar donde estas
        if a.tipo == "maz" then
            local d = MAZ[a.n]
            local cw, ch = floor(24 / max(d.w, 4)), floor(24 / max(d.h, 4))
            color("o"); rect(4 + floor((24 - cw * d.w) / 2) + a.rx * cw, 3 + floor((24 - ch * d.h) / 2) + a.ry * ch, cw - 1, ch - 1)
        else
            color("y"); rect(4 + a.sx * 3, 3 + a.sy * 3, 3, 3)
        end
        lg.setColor(1, 1, 1, 1)
    end
end

-- ---------------------------------------------------------------- LOGROS de la 4.0 (los revisa V3.LGX.revisar)
function V3.V4.revisarLogros(LG)
    local F = V3.V4.FJ
    if not F then return end
    LG.progreso("forja_1", F.fabricadas or 0)
    LG.progreso("forja_10", F.fabricadas or 0)
    if F.tiene("espada_ds") then LG.ganar("espada_ds") end
    LG.progreso("meteoros", F.material("meteorototal"))
end

-- ---------------------------------------------------------------- LA FORJA: iconos y recetas
V3.V4.ICONO = {
    espada_meteoro = function(x, y) lg.setColor(1, 0.72, 0.45, 1); spr("i_espada", x, y, false, 2) end,
    espada_ds = function(x, y)
        color("p", 0.3 + 0.15 * sin(G.t * 5)); lg.circle("fill", x + 8, y + 8, 8, 12)
        lg.setColor(0.85, 0.5, 1, 1); spr("i_espada", x, y, false, 2)
    end,
    arco_ds = function(x, y) lg.setColor(0.85, 0.5, 1, 1); spr("i_arco", x, y, false, 2) end,
    botas = function(x, y) lg.setColor(1, 0.75, 0.5, 1); spr("v2_botas", x, y, false, 2) end,
    bomba_ds = function(x, y) lg.setColor(0.8, 0.45, 1, 1); spr("i_bombas", x, y, false, 2) end,
    flechas_fuego = function(x, y)
        lg.setColor(1, 1, 1, 1); spr("i_flecha", x, y, false, 2)
        lg.setColor(1, 1, 1, 1); spr("fuego1", x + 8, y)
    end,
    elixir = function(x, y) lg.setColor(1, 0.7, 0.4, 1); spr("i_pocion", x, y, false, 2) end,
    torreta = function(x, y) lg.setColor(1, 1, 1, 1); spr("v4_torreta", x + 4, y + 3) end,
    trampa = function(x, y) lg.setColor(1, 1, 1, 1); spr("v4_trampa", x + 3, y + 6) end,
    fogata = function(x, y) lg.setColor(1, 1, 1, 1); spr("v4_fogata", x + 3, y + 9); spr("fuego1", x + 4, y + 1) end,
    brujula = function(x, y) lg.setColor(1, 1, 1, 1); spr("i_brujula", x, y, false, 2) end,
    vender_meteoro = function(x, y) lg.setColor(1, 1, 1, 1); spr("v4_meteoro", x, y); spr("gema", x + 7, y + 7) end,
    cristalizar = function(x, y) lg.setColor(1, 1, 1, 1); spr("v4_meteoro", x, y + 8); spr("v3_doomsita", x + 7, y, false, 1) end,
}
V3.V4.RECETAS = {
    {id = "espada_meteoro", nombre = "ESPADA DE PLANETA", cat = "ARMAS", txt = "TU ESPADA PEGA +1", costo = {meteoro = 6, gemas = 60}},
    {id = "espada_ds", nombre = "ESPADA DOOMSITA", cat = "ARMAS", txt = "TU ESPADA PEGA +2 Y BRILLA", costo = {doomsita = 30, meteoro = 12}, requiere = "espada_meteoro"},
    {id = "arco_ds", nombre = "ARCO DOOMSITA", cat = "ARMAS", txt = "TUS FLECHAS PEGAN EL DOBLE", costo = {doomsita = 12, meteoro = 4}},
    {id = "armadura_meteoro", nombre = "ARMADURA DE PLANETA", cat = "ARMADURAS", txt = "ESCUDO: AGUANTA 1 GOLPE CADA 30 S", costo = {meteoro = 8, gemas = 80}, col = {1, 0.5, 0.2}},
    {id = "armadura_ds", nombre = "ARMADURA DOOMSITA", cat = "ARMADURAS", txt = "ESCUDO: AGUANTA 1 GOLPE CADA 12 S", costo = {doomsita = 25, meteoro = 10}, requiere = "armadura_meteoro", col = {0.7, 0.3, 1}},
    {id = "botas", nombre = "BOTAS DE COMETA", cat = "ARMADURAS", txt = "CORRES 15% MAS RAPIDO", costo = {meteoro = 5, gemas = 50}},
    {id = "flechas_fuego", nombre = "FLECHAS DE FUEGO", cat = "MUNICION", txt = "B CON ARCO: +2 DE DANO Y FUEGO", costo = {meteoro = 1, gemas = 30}, cuantos = 10, max = 30},
    {id = "bomba_ds", nombre = "BOMBA DOOMSITA", cat = "MUNICION", txt = "B CON BOMBAS: EXPLOSION GIGANTE", costo = {doomsita = 10, meteoro = 2}, cuantos = 3, max = 9},
    {id = "elixir", nombre = "ELIXIR DE PLANETA", cat = "MUNICION", txt = "SI CAES TE LEVANTA CON TODO", costo = {meteoro = 3, gemas = 40}, cuantos = 1, max = 3},
    {id = "torreta", nombre = "TORRETA DE CRISTAL", cat = "BLOQUES", txt = "Y: PONLA Y DISPARA 20 SEGUNDOS", costo = {meteoro = 3, gemas = 40}, cuantos = 2, max = 6},
    {id = "trampa", nombre = "TRAMPA DE PINCHOS", cat = "BLOQUES", txt = "Y: PINCHA Y ATONTA ENEMIGOS", costo = {meteoro = 1, gemas = 20}, cuantos = 4, max = 12},
    {id = "fogata", nombre = "FOGATA", cat = "BLOQUES", txt = "Y: CERCA DE ELLA RECUPERAS VIDA", costo = {meteoro = 2, gemas = 30}, cuantos = 2, max = 6},
    {id = "brujula", nombre = "BRUJULA DEL TESORO", cat = "OBJETOS", txt = "MAS COFRES Y UNA FLECHA TE GUIA", costo = {meteoro = 5, gemas = 100}},
    {id = "vender_meteoro", nombre = "VENDER PEDAZO", cat = "OBJETOS", txt = "TE DAN 15 GEMAS POR CADA UNO", costo = {meteoro = 1}, repetir = true},
    {id = "cristalizar", nombre = "CRISTALIZAR DOOMSITA", cat = "OBJETOS", txt = "4 PEDAZOS Y 80 GEMAS: 1 DOOMSITA", costo = {meteoro = 4, gemas = 80}, repetir = true},
}
for _, r in ipairs(V3.V4.RECETAS) do r.icono = V3.V4.ICONO[r.id] end
function V3.V4.alFabricar(id, nivel)
    local V4 = V3.V4
    if not save then return end
    if id == "vender_meteoro" then save.gemas = min(999, save.gemas + 15)
    elseif id == "cristalizar" then save.doomsitas = min(999, (save.doomsitas or 0) + 1)
    else
        for k, b in ipairs(V4.BLOQUES) do if b == id then V4.bloque = k end end
        if id == "armadura_meteoro" or id == "armadura_ds" then V4.escudo.listo = true end
    end
    Sav.guardar()
end
V3.V4.FJ = require("forja")
V3.V4.FJ.iniciar({
    juego = "maxiaventura", ancho = W, alto = H,
    materiales = {
        {id = "doomsita", nombre = "DOOMSITA", corto = "DOOMSITA", col = {0.7, 0.3, 1},
         tener = function() return save and save.doomsitas or 0 end,
         gastar = function(n) if save then save.doomsitas = max(0, (save.doomsitas or 0) - n) end end},
        {id = "meteoro", nombre = "PEDAZO DE PLANETA", corto = "PLANETA", col = V3.V4.METEORO},   -- lo guarda la FORJA
        {id = "gemas", nombre = "GEMAS", corto = "GEMAS", col = PAL.l,
         tener = function() return save and save.gemas or 0 end,
         gastar = function(n) if save then save.gemas = max(0, save.gemas - n) end end},
    },
    recetas = V3.V4.RECETAS,
    sonarMenu = function() Snd.sonar(SFX.menu) end,
    alFabricar = V3.V4.alFabricar,
    colores = {amarillo = PAL.y, panel = PAL.F, oscuro = PAL.U, fondo = PAL.x},
})
V3.V4.FJ.enganchar()
-- (4.0) fin

-- MaximotOS: MENU RAPIDO (SELECT en la consola, F1 en la PC): seguir, guardar, cargar, brillo, volumen, salir, apagar
require("menurapido").poner({nombre = "MAXI AVENTURA", guardar = function() if save then Sav.guardar() end end})
