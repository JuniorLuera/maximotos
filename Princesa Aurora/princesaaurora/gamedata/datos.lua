-- Datos del mundo: regiones, conexiones con puzzles, pantallas especiales, mazmorras
local Dt = {}

Dt.ANCHO, Dt.ALTO = 8, 5
Dt.GRID = {
    "BBMMMMKK",
    "BBMMMMKK",
    "BBAALLDD",
    "BBAALLDD",
    "PPPPLLDD",
}
Dt.LETRA = {B = "bosque", M = "montana", K = "castillo", A = "aldea", L = "lago", D = "desierto", P = "costa"}
Dt.NOMBRE_REGION = {bosque = "Bosque Susurro", montana = "Monte Escarcha", castillo = "Tierras Eclipse", aldea = "Aldea Brisa",
    lago = "Lago Espejo", desierto = "Desierto Sol", costa = "Costa Dorada"}
Dt.ESTACION_INICIAL = {bosque = "primavera", montana = "invierno", castillo = "invierno", aldea = "primavera",
    lago = "primavera", desierto = "verano", costa = "verano"}
-- regiones donde el cetro funciona (tienen tocones)
Dt.CAMBIA = {bosque = true, montana = true, lago = true, desierto = true, costa = true}
Dt.MUSICA = {bosque = "bosque", montana = "montana", castillo = "castillo", aldea = "aldea", lago = "lago", desierto = "desierto", costa = "costa"}
Dt.ENEMIGOS = {
    bosque = {"babosa", "hongo", "pico", "murcielago"},
    lago = {"cangrejo", "babosa", "pico"},
    montana = {"bolanieve", "murcielago", "esqueleto"},
    desierto = {"salamandra", "escarabajo", "esqueleto"},
    costa = {"cangrejo", "pico", "murcielago"},
    castillo = {"caballero", "fantasma", "ojopiedra"},
}

function Dt.region(x, y)
    local fila = Dt.GRID[y + 1]
    if not fila or x < 0 or x >= Dt.ANCHO then return nil end
    return Dt.LETRA[fila:sub(x + 1, x + 1)]
end

-- conexiones "x1,y1 x2,y2 [puzzle] [en]"  (en = a/b: pantalla donde esta la barrera)
local CONEX = {
    "2,2 3,2", "2,2 2,3", "3,2 3,3", "2,3 3,3",
    "2,2 1,2 espada a", "2,2 2,1 nieve b", "3,2 4,2", "2,3 2,4",
    "1,2 0,2", "1,2 1,1", "1,2 1,3", "0,2 0,1", "0,2 0,3", "1,1 0,1", "1,3 0,3",
    "0,1 0,0 hongo b", "1,1 1,0 enredadera b", "0,0 1,0",
    "2,4 1,4 pasado b", "1,4 0,4 botas a", "2,4 3,4", "3,4 4,4",
    "4,2 5,2", "4,2 4,3", "4,3 4,4", "4,4 5,4", "4,3 5,3 hielo b", "5,2 6,2 gancho b",
    "6,2 7,2", "6,2 6,3", "6,3 6,4", "6,4 7,4", "6,3 7,3 flor b",
    "2,1 2,0 presente b", "2,0 3,0 derrumbe a", "2,1 3,1 enredadera a", "3,1 4,1", "4,1 5,1", "4,1 4,0", "4,0 5,0",
    "5,1 6,1 cristales b",
    "6,1 7,1", "6,1 6,0", "6,0 7,0",
}
-- Dt.lados["x,y"] = {N = {gate=, aqui=bool}, ...}
Dt.lados = {}
local function lado(dx, dy)
    if dx == 1 then return "E" elseif dx == -1 then return "O" elseif dy == 1 then return "S" else return "N" end
end
local OPUESTO = {N = "S", S = "N", E = "O", O = "E"}
Dt.OPUESTO = OPUESTO
for _, c in ipairs(CONEX) do
    local x1, y1, x2, y2, g, en = c:match("^(%d+),(%d+) (%d+),(%d+) ?(%a*) ?(%a*)$")
    x1, y1, x2, y2 = tonumber(x1), tonumber(y1), tonumber(x2), tonumber(y2)
    local la = lado(x2 - x1, y2 - y1)
    local ka, kb = x1 .. "," .. y1, x2 .. "," .. y2
    Dt.lados[ka] = Dt.lados[ka] or {}
    Dt.lados[kb] = Dt.lados[kb] or {}
    if g == "" then g = nil end
    Dt.lados[ka][la] = {gate = g, aqui = (g and en == "a") or false}
    Dt.lados[kb][OPUESTO[la]] = {gate = g, aqui = (g and en == "b") or false}
end

-- ===================================================== pantallas especiales
-- casas: {x,y,w,h} en baldosas; npcs: {id, x, y, era}; cartel {x,y,texto}
Dt.PANTALLA = {
    ["3,2"] = {nombre = "Plaza de la Aldea", casas = {{3, 3, 3, 2, "roja"}, {14, 3, 4, 2, "azul"}}, fuente = {10, 4},
        npcs = {{"abuelo", 8, 7, "presente"}, {"joven", 8, 7, "pasado"}}},
    ["2,2"] = {casas = {{8, 3, 3, 2, "verde"}, {14, 3, 3, 2, "roja"}}, npcs = {{"nina", 12, 9, "presente"}, {"ninapasado", 12, 9, "pasado"}}},
    ["2,3"] = {nombre = "Tienda", casas = {{4, 3, 3, 2, "azul"}, {13, 10, 3, 2, "verde"}}, puesto = {9, 4},
        npcs = {{"tendera", 10, 5, "presente"}, {"tenderapasado", 10, 5, "pasado"}}},
    ["3,3"] = {portal = {10, 7}, cartel = {13, 7, "cartel_portal"}, casas = {{3, 3, 3, 2, "verde"}}, npcs = {{"perro", 6, 10}}},
    ["0,1"] = {entrada = {10, 5, "d1"}, cartel = {13, 7, "cartel_d1"}},
    ["0,2"] = {npcs = {{"espiritu", 10, 6}}},
    ["0,3"] = {hoyo = {12, 5, "c1"}, tocones = {{6, 5}}},
    ["0,0"] = {cofre = {9, 5, "pieza", "p1"}},
    ["1,0"] = {cofre = {9, 5, "pieza", "p2"}},
    ["4,2"] = {npcs = {{"pescador", 7, 9}}, estanque = {12, 3, 4, 3}},
    ["5,3"] = {entrada = {12, 7, "d2"}, isla = true},
    ["5,4"] = {laguna = {12, 7, "pieza", "p4"}, tocones = {{6, 4}}},
    ["2,0"] = {portal = {8, 5}, cartel = {11, 5, "cartel_portal"}},
    ["3,0"] = {entrada = {10, 6, "d3"}},
    ["2,1"] = {cartel = {7, 8, "cartel_monte"}},
    ["4,1"] = {casas = {{8, 3, 4, 2, "gris"}}, npcs = {{"herrero", 10, 7, "presente"}, {"herrero", 10, 7, "pasado"}}},
    ["4,0"] = {anillo = {10, 6, "A", "pieza", "p7"}, npcs = {{"yeti", 6, 10}}},
    ["5,0"] = {anillo = {10, 6, "B", "gemas100", "g1"}},
    ["6,2"] = {npcs = {{"nomada", 13, 4}}},
    ["7,3"] = {entrada = {13, 7, "d4"}},
    ["7,2"] = {cuevaBomba = {10, 3, "c3"}},
    ["6,4"] = {portal = {10, 7}, cartel = {13, 7, "cartel_portal"}},
    ["2,4"] = {npcs = {{"marinera", 9, 5, "presente"}, {"marinera", 9, 5, "pasado"}}, puesto = {12, 4}, tienda2 = true},
    ["3,4"] = {cuevaBomba = {10, 3, "c2"}},
    ["1,4"] = {cartel = {10, 5, "cartel_faro"}},
    ["0,4"] = {entrada = {10, 6, "d5"}},
    ["6,1"] = {cartel = {9, 4, "cartel_cristales"}},
    ["7,0"] = {entrada = {10, 5, "d6"}},
}
Dt.CUEVAS = {c1 = {"pieza", "p3"}, c2 = {"pieza", "p5"}, c3 = {"pieza", "p6"}}

-- ===================================================== mazmorras
Dt.MAZMORRAS = {
    d1 = {nombre = "Templo Raiz", nombreLargo = "Templo Raíz", item = "honda", jefe = "tejedora", premio = "cetro", sala = {0, 1}, inicio = "2,3",
        musica = "mazmorra",
        salas = {
            ["2,3"] = {"entrada", {"babosa", "babosa", "babosa"}},
            ["1,3"] = {"vacia", {"hongo", "hongo", "babosa"}, cofre = "llave"},
            ["3,3"] = {"pilares", {"murcielago", "murcielago", "murcielago"}, cofre = "mapa"},
            ["2,2"] = {"pilares", {"escarabajo", "babosa"}},
            ["2,1"] = {"vacia", {"hongo", "pico"}, cofre = "honda"},
            ["3,1"] = {"ojo", {"babosa", "babosa"}, cond = "interruptor"},
            ["3,2"] = {"vacia", {"hongo", "hongo"}, cofre = "llavejefe"},
            ["1,1"] = {"jefe", {}, jefe = "tejedora"},
        },
        puertas = {"2,3 2,2", "2,3 1,3", "2,3 3,3", "2,2 2,1 llave", "2,1 3,1", "3,1 3,2 cerrojo", "2,1 1,1 jefe"}},
    d2 = {nombre = "Templo del Lago", item = "bumeran", jefe = "coralon", premio = "reloj", sala = {5, 3}, inicio = "2,3", musica = "mazmorra",
        salas = {
            ["2,3"] = {"entrada", {"cangrejo", "babosa"}},
            ["1,3"] = {"vacia", {"cangrejo", "cangrejo", "cangrejo"}, cond = "enemigos"},
            ["1,2"] = {"pilares", {"pico", "babosa"}, cofre = "bumeran"},
            ["2,2"] = {"agua", {}, cond = "interruptor"},
            ["3,2"] = {"vacia", {"babosa", "cangrejo"}, cofre = "llave"},
            ["1,1"] = {"vacia", {"murcielago", "murcielago", "cangrejo"}, cofre = "mapa"},
            ["2,1"] = {"pilares", {"escarabajo", "escarabajo"}, cofre = "llavejefe"},
            ["3,1"] = {"jefe", {}, jefe = "coralon"},
        },
        puertas = {"2,3 2,2", "2,3 1,3", "1,3 1,2 cerrojo", "1,2 1,1", "2,2 3,2 cerrojo", "1,1 2,1 llave", "2,1 3,1 jefe"}},
    d3 = {nombre = "Cueva Escarcha", item = "gancho", jefe = "golem", sala = {3, 0}, inicio = "2,3", musica = "mazmorra",
        salas = {
            ["2,3"] = {"entrada", {"bolanieve", "murcielago"}, cofre = "mapa"},
            ["3,3"] = {"pilares", {"bolanieve", "bolanieve", "murcielago"}, cofre = "gancho"},
            ["2,2"] = {"foso_gancho", {"murcielago"}},
            ["2,1"] = {"vacia", {"esqueleto"}, cofre = "bombas"},
            ["1,1"] = {"vacia", {"esqueleto", "esqueleto"}, cofre = "llave"},
            ["3,1"] = {"pilares", {"bolanieve", "esqueleto"}, cofre = "llavejefe"},
            ["2,0"] = {"jefe", {}, jefe = "golem"},
        },
        puertas = {"2,3 2,2", "2,3 3,3", "2,2 2,1", "2,1 1,1 bomba", "2,1 3,1 llave", "2,1 2,0 jefe"}},
    d4 = {nombre = "Piramide del Sol", nombreLargo = "Pirámide del Sol", item = "botas", jefe = "serpiente", sala = {7, 3}, inicio = "2,3", musica = "mazmorra",
        salas = {
            ["2,3"] = {"entrada", {"salamandra"}, cofre = "mapa"},
            ["1,3"] = {"vacia", {"salamandra", "salamandra", "escarabajo"}, cofre = "botas"},
            ["3,3"] = {"pilares", {"esqueleto", "salamandra"}, cofre = "llave"},
            ["2,2"] = {"foso_salto", {"murcielago"}},
            ["2,1"] = {"vacia", {"salamandra", "escarabajo"}},
            ["3,1"] = {"foso_salto_v", {}, cofre = "gemas50"},
            ["1,1"] = {"pilares", {"esqueleto", "esqueleto"}, cofre = "llavejefe"},
            ["2,0"] = {"jefe", {}, jefe = "serpiente"},
        },
        puertas = {"2,3 2,2", "2,3 1,3", "2,3 3,3", "2,2 2,1", "2,1 1,1 llave", "2,1 3,1", "2,1 2,0 jefe"}},
    d5 = {nombre = "Faro Sombrio", nombreLargo = "Faro Sombrío", item = "lampara", jefe = "sombra", sala = {0, 4}, inicio = "2,3", musica = "mazmorra",
        salas = {
            ["2,3"] = {"entrada", {"murcielago", "esqueleto"}},
            ["1,3"] = {"pilares", {"fantasma", "fantasma"}, cofre = "lampara"},
            ["2,2"] = {"oscuro", {"murcielago", "fantasma"}, cond = "antorchas", oscuro = true},
            ["2,1"] = {"vacia", {"fantasma", "fantasma", "esqueleto"}, cofre = "llave", oscuro = true},
            ["1,1"] = {"pilares", {"fantasma"}, cofre = "mapa", oscuro = true},
            ["3,1"] = {"vacia", {"caballero"}, cofre = "llavejefe"},
            ["2,0"] = {"jefe", {}, jefe = "sombra", oscuro = true},
        },
        puertas = {"2,3 2,2", "2,3 1,3", "2,2 2,1 cerrojo", "2,1 3,1 llave", "2,1 1,1", "2,1 2,0 jefe"}},
    d6 = {nombre = "Castillo Eclipse", item = nil, jefe = "rey", sala = {7, 0}, inicio = "2,3", musica = "castillo",
        salas = {
            ["2,3"] = {"entrada", {"caballero", "caballero"}, cond = "enemigos"},
            ["1,3"] = {"vacia", {"fantasma", "ojopiedra", "ojopiedra"}, cofre = "llave"},
            ["3,3"] = {"oscuro", {"caballero", "fantasma"}, cofre = "llavejefe", oscuro = true},
            ["2,2"] = {"puente", {"murcielago"}},
            ["2,1"] = {"pilares", {"caballero", "esqueleto", "salamandra"}, cofre = "bombas"},
            ["2,0"] = {"jefe", {}, jefe = "rey"},
        },
        puertas = {"2,3 2,2 cerrojo", "2,3 1,3", "2,3 3,3 llave", "2,2 2,1", "2,1 2,0 jefe"}},
}
Dt.ORDEN_MAZ = {"d1", "d2", "d3", "d4", "d5", "d6"}
-- puertas por sala: Dt.MAZMORRAS[d].lados["x,y"][lado] = {tipo, id, a}
for id, m in pairs(Dt.MAZMORRAS) do
    m.id = id
    m.nombreLargo = m.nombreLargo or m.nombre
    m.lados = {}
    for _, p in ipairs(m.puertas) do
        local x1, y1, x2, y2, t = p:match("^(%d+),(%d+) (%d+),(%d+) ?(%a*)$")
        x1, y1, x2, y2 = tonumber(x1), tonumber(y1), tonumber(x2), tonumber(y2)
        local la = lado(x2 - x1, y2 - y1)
        local ka, kb = x1 .. "," .. y1, x2 .. "," .. y2
        m.lados[ka] = m.lados[ka] or {}
        m.lados[kb] = m.lados[kb] or {}
        local pid = id .. ":" .. ka .. "-" .. kb
        if t == "" then t = nil end
        m.lados[ka][la] = {tipo = t, id = pid, a = ka}
        m.lados[kb][OPUESTO[la]] = {tipo = t, id = pid, a = ka}
    end
    -- la entrada tiene salida al sur
    m.lados[m.inicio] = m.lados[m.inicio] or {}
    m.lados[m.inicio].S = {tipo = "salida", id = id .. ":salida"}
end

-- ===================================================== objetos
Dt.ITEMS = {
    honda = {nombre = "Honda", desc = "Dispara piedritas. ¡Despierta a los ojos de piedra!"},
    bumeran = {nombre = "Bumerán", desc = "Va y vuelve. Aturde enemigos y trae gemas."},
    gancho = {nombre = "Gancho", desc = "Se engancha en postes y te jala sobre los hoyos."},
    botas = {nombre = "Botas de Salto", desc = "¡Salta sobre hoyos pequeños!"},
    bombas = {nombre = "Bombas", desc = "Rompen rocas y paredes con grietas."},
    lampara = {nombre = "Lámpara", desc = "Enciende antorchas e ilumina lo oscuro."},
    cetro = {nombre = "Cetro de las Estaciones", desc = "Úsalo (Y) junto a un tocón mágico para cambiar la estación."},
    reloj = {nombre = "Reloj del Tiempo", desc = "Úsalo (Y) en un portal para viajar entre presente y pasado."},
}
Dt.ORDEN_ITEMS = {"honda", "bumeran", "gancho", "botas", "bombas", "lampara", "cetro", "reloj"}
Dt.ASIGNABLES = {honda = true, bumeran = true, gancho = true, botas = true, bombas = true, lampara = true}
Dt.ESPADAS = {"Espada de Madera", "Espada de Acero", "Espada Aurora"}

Dt.TIENDA = {
    {id = "corazones", nombre = "3 Corazones", precio = 10},
    {id = "bombas5", nombre = "5 Bombas", precio = 20},
    {id = "piezaTienda", nombre = "Pieza de Corazón", precio = 150},
}
Dt.TIENDA2 = {
    {id = "corazones", nombre = "3 Corazones", precio = 10},
    {id = "bombas5", nombre = "5 Bombas", precio = 15},
    {id = "bombas10", nombre = "10 Bombas", precio = 25},
}

return Dt
