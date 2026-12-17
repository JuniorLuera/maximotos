-- Motor 3D sencillo: mallas de colores con luz "horneada", camara, niebla y luces de antorcha
-- Compatible con GLSL ES (consola ARM): sin texturas, bucles de tamano fijo.
local G = {}
local lg = love.graphics
local sqrt, sin, cos, tan, max, min, floor, pi = math.sqrt, math.sin, math.cos, math.tan, math.max, math.min, math.floor, math.pi
local abs = math.abs

-- posicion, (u, v, celdaX, celdaY) del atlas de texturas, color (alfa = tipo de material), normal
-- alfa del vertice: 1 normal | 0.99 agua | 0.94 metal brillante | 0.86 emisivo (brilla, no le afecta la sombra) | 0.76 hojas que se mecen | <0.5 transparente
G.FORMATO = {{"VertexPosition", "float", 3}, {"VertexTexCoord", "float", 4}, {"VertexColor", "byte", 4}, {"VertexNormal", "byte", 4}}
G.A_AGUA, G.A_METAL, G.A_EMISIVO, G.A_MECE = 0.99, 0.94, 0.86, 0.76

local CODIGO = [[
varying vec3 vMundo;
varying float vDist;
varying vec4 vUV;
varying vec2 vCelda2;
varying vec2 vEnv;
#ifdef VERTEX
attribute vec4 VertexNormal;
uniform mat4 proj;
uniform mat4 vista;
uniform mat4 modelo;
uniform float tiempo;
uniform vec2 segunda[48];
vec4 position(mat4 tp, vec4 vp) {
    vec4 w = modelo * vp;
    float fa = VertexColor.a;
    if (fa > 0.97 && fa < 0.995) {
        w.y += sin(tiempo * 2.0 + w.x * 1.7 + w.z * 1.3) * 0.03;
    } else if (fa > 0.7 && fa <= 0.82) {
        float m = sin(tiempo * 1.6 + w.x * 0.9 + w.z * 0.7);
        w.x += m * 0.035; w.z += m * 0.02;
    }
    vMundo = w.xyz;
    vUV = VertexTexCoord;
    int idx = int(VertexTexCoord.w * 8.0 + VertexTexCoord.z + 0.5);
    vCelda2 = segunda[idx];
    vec3 n = VertexNormal.xyz * 2.0 - 1.0;
    vec3 nv = (vista * (modelo * vec4(n, 0.0))).xyz;
    vEnv = normalize(nv + vec3(0.0, 0.0, 0.001)).xy * 0.48 + 0.5;
    vec4 v = vista * w;
    vDist = -v.z;
    return proj * v;
}
#endif
#ifdef PIXEL
#ifdef GL_ES
precision mediump float;
#endif
uniform vec3 nieblaColor;
uniform vec2 niebla;
uniform float oscuro;
uniform vec3 luces[6];
uniform float radios[6];
uniform float sepia;
uniform float tiempoP;
uniform float brillo;
uniform vec3 tinte;
uniform vec2 celdaManchas;
uniform vec2 celdaCromo;
// atlas 1024x768, celdas de 128: la textura de 64x64 se lee en el centro de su celda (repetida)
vec2 enCelda(vec2 celda, vec2 uv) {
    return (celda * 128.0 + 32.0 + fract(uv) * 64.0) / vec2(1024.0, 768.0);
}
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
    vec4 t = Texel(tex, enCelda(vUV.zw, vUV.xy));
    if (vCelda2.x >= 0.0) {
        // manchas grandes de una segunda textura + variacion de brillo: no se nota la repeticion
        float mk = Texel(tex, enCelda(celdaManchas, vMundo.xz * 0.085)).r;
        vec4 t2 = Texel(tex, enCelda(vCelda2, vUV.xy * 0.93 + 0.31));
        t = mix(t, t2, smoothstep(0.4, 0.62, mk));
        float mac = Texel(tex, enCelda(celdaManchas, vMundo.xz * 0.029 + 0.37)).r;
        t.rgb *= 0.86 + 0.28 * mac;
    }
    if (t.a < 0.5) discard;
    vec3 c = color.rgb * t.rgb * (1.15 * brillo);
    float fa = color.a;
    float a = 1.0;
    float emi = 0.0;
    if (fa < 0.5) {
        a = fa * 2.0;
    } else if (fa > 0.97 && fa < 0.995) {
        float s = sin(vMundo.x * 3.1 + tiempoP * 2.0) * sin(vMundo.z * 2.7 - tiempoP * 1.6);
        c += vec3(0.16, 0.18, 0.2) * clamp(s, 0.0, 1.0);
    } else if (fa > 0.9 && fa <= 0.97) {
        // metal: reflejo de un "cielo cromado" segun la normal vista desde la camara
        vec3 env = Texel(tex, enCelda(celdaCromo, vEnv)).rgb;
        c = c * 0.55 + env * (color.rgb * 0.6 + 0.35) * brillo;
    } else if (fa > 0.82 && fa <= 0.9) {
        emi = 1.0;
        c = color.rgb * (0.75 + t.rgb * 0.45) * brillo;
    }
    if (emi < 0.5) {
        c *= tinte;
        if (oscuro > 0.0) {
            float l = 0.1;
            for (int i = 0; i < 6; i++) {
                float d = distance(vMundo.xz, luces[i].xz);
                l += clamp(1.0 - d / max(radios[i], 0.001), 0.0, 1.0) * 1.3;
            }
            c *= mix(1.0, clamp(l, 0.0, 1.15), oscuro);
        }
    }
    float g = dot(c, vec3(0.3, 0.59, 0.11));
    c = mix(c, vec3(g * 1.12, g * 0.94, g * 0.7), sepia);
    float f = clamp((vDist - niebla.x) / (niebla.y - niebla.x), 0.0, 1.0);
    c = mix(c, nieblaColor, f * (1.0 - emi * 0.7));
    return vec4(c, a);
}
#endif
]]

function G.iniciar(w, h)
    G.W, G.H = w, h
    G.CODIGO = CODIGO
    G.shader = lg.newShader(CODIGO)
    local T = require("texturas")
    G.atlas = T.crear()
    G.celdas = T.celda
    local seg = {}
    for k = 1, 48 do seg[k] = {-1, -1} end
    for a, b2 in pairs(T.SEGUNDA) do
        local ca, cb = T.celda[a], T.celda[b2]
        if ca and cb then seg[ca[2] * 8 + ca[1] + 1] = {cb[1], cb[2]} end
    end
    G.shader:send("segunda", unpack(seg))
    G.shader:send("celdaManchas", T.celda.manchas)
    G.shader:send("celdaCromo", T.celda.cromo or {0, 0})
    G.tinte = {1, 1, 1}
    G.M = {1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1}
    G.luces = {}
    G.radios = {}
    for i = 1, 6 do G.luces[i] = {0, 0, 0}; G.radios[i] = 0 end
    G.cam = {x = 0, y = 3, z = 5, tx = 0, ty = 0, tz = 0}
    G.fov = 58
    G.ponerAmbiente({0.7, 0.8, 0.95}, 9, 24, 0, 0)
    G.tiempo = 0
end

-- ===================================================== matrices (fila mayor)
local function perspectiva(fov, asp, n, f)
    local t = 1 / tan(fov * pi / 360)
    return {t / asp, 0, 0, 0, 0, t, 0, 0, 0, 0, (f + n) / (n - f), 2 * f * n / (n - f), 0, 0, -1, 0}
end
local function norm(x, y, z) local l = sqrt(x * x + y * y + z * z); if l == 0 then return 0, 0, 0 end; return x / l, y / l, z / l end
G.norm = norm
local function mirar(ex, ey, ez, tx, ty, tz)
    local zx, zy, zz = norm(ex - tx, ey - ty, ez - tz)
    -- x = arriba(0,1,0) x z
    local xx, xy, xz = norm(1 * zz - 0 * zy, 0 * zx - 0 * zz, 0 * zy - 1 * zx)
    local yx, yy, yz = zy * xz - zz * xy, zz * xx - zx * xz, zx * xy - zy * xx
    return {xx, xy, xz, -(xx * ex + xy * ey + xz * ez),
        yx, yy, yz, -(yx * ex + yy * ey + yz * ez),
        zx, zy, zz, -(zx * ex + zy * ey + zz * ez),
        0, 0, 0, 1}
end
local function mult(a, b)
    local r = {}
    for i = 0, 3 do for j = 0, 3 do
        local s = 0
        for k = 0, 3 do s = s + a[i * 4 + k + 1] * b[k * 4 + j + 1] end
        r[i * 4 + j + 1] = s
    end end
    return r
end

-- configurar camara y matrices del cuadro
function G.camara(ex, ey, ez, tx, ty, tz)
    local c = G.cam
    c.x, c.y, c.z, c.tx, c.ty, c.tz = ex, ey, ez, tx, ty, tz
    G.vista = mirar(ex, ey, ez, tx, ty, tz)
    G.proj = perspectiva(G.fov, G.W / G.H, 0.15, 60)
    G.vp = mult(G.proj, G.vista)
    -- en un canvas LOVE dibuja de cabeza: la matriz del shader va volteada en Y
    local q = {}
    for i = 1, 16 do q[i] = G.proj[i] end
    for i = 5, 8 do q[i] = -q[i] end
    G.projCanvas = q
end

function G.ponerAmbiente(cielo, n1, n2, oscuro, sepia, tinte)
    G.tinte = tinte or {1, 1, 1}
    G.niebla = {cielo[1], cielo[2], cielo[3]}
    G.nieblaD = {n1, n2}
    G.oscuro = oscuro or 0
    G.sepia = sepia or 0
end
function G.ponerLuz(i, x, z, r)
    G.luces[i][1], G.luces[i][3] = x, z
    G.radios[i] = r
end
function G.apagarLuces() for i = 1, 6 do G.radios[i] = 0 end end

-- empezar a dibujar en 3D (sobre el canvas activo, que debe tener profundidad)
G.tris = 0
function G.empezar(brillo)
    -- si todavia no hay camara (primer cuadro de una partida nueva), una camara por defecto
    if not G.proj or not G.projCanvas or not G.vista then G.camara(0, 5, 8, 0, 0, 0) end
    local s = G.shader
    lg.setShader(s)
    lg.setDepthMode("lequal", true)
    lg.setMeshCullMode("none")
    s:send("proj", "row", lg.getCanvas() and G.projCanvas or G.proj)
    s:send("vista", "row", G.vista)
    s:send("tiempo", G.tiempo)
    s:send("tiempoP", G.tiempo)
    s:send("nieblaColor", G.niebla)
    s:send("niebla", G.nieblaD)
    s:send("oscuro", G.oscuro)
    s:send("sepia", G.sepia)
    s:send("tinte", G.tinte or {1, 1, 1})
    s:send("brillo", brillo or 1)
    s:send("luces", unpack(G.luces))
    s:send("radios", unpack(G.radios))
    G.modelo(0, 0, 0, 0, 1)
end
function G.terminar()
    lg.setShader()
    lg.setDepthMode("always", false)
end
function G.brillo(b) G.shader:send("brillo", b) end

-- matriz de modelo: T * Ry(yaw) * Rx(pitch) * Rz(roll) * S
function G.modelo(x, y, z, yaw, sx, sy, sz, pitch, roll)
    sy = sy or sx; sz = sz or sx
    local cy, sny = cos(yaw or 0), sin(yaw or 0)
    local cp, sp = cos(pitch or 0), sin(pitch or 0)
    local cr, sr = cos(roll or 0), sin(roll or 0)
    -- R = Ry*Rx*Rz
    local r11 = cy * cr + sny * sp * sr
    local r12 = -cy * sr + sny * sp * cr
    local r13 = sny * cp
    local r21 = cp * sr
    local r22 = cp * cr
    local r23 = -sp
    local r31 = -sny * cr + cy * sp * sr
    local r32 = sny * sr + cy * sp * cr
    local r33 = cy * cp
    local M = G.M
    M[1], M[2], M[3], M[4] = r11 * sx, r12 * sy, r13 * sz, x
    M[5], M[6], M[7], M[8] = r21 * sx, r22 * sy, r23 * sz, y
    M[9], M[10], M[11], M[12] = r31 * sx, r32 * sy, r33 * sz, z
    M[13], M[14], M[15], M[16] = 0, 0, 0, 1
    G.shader:send("modelo", "row", M)
end
-- dibujar con una matriz afin completa (12 numeros, filas)
function G.dibujarM(mesh, m)
    if not mesh then return end
    local M = G.M
    for i = 1, 12 do M[i] = m[i] end
    M[13], M[14], M[15], M[16] = 0, 0, 0, 1
    G.shader:send("modelo", "row", M)
    lg.draw(mesh)
    G.tris = G.tris + mesh:getVertexCount() / 3
end
function G.dibujar(mesh, x, y, z, yaw, sx, sy, sz, pitch, roll)
    if not mesh then return end
    G.modelo(x, y, z, yaw, sx or 1, sy, sz, pitch, roll)
    lg.draw(mesh)
    G.tris = G.tris + mesh:getVertexCount() / 3
end

-- proyectar un punto del mundo a la pantalla (para particulas, marcas, textos)
function G.proyectar(x, y, z)
    local m = G.vp
    if not m then return nil end -- todavia no hay camara (primer cuadro)
    local cx = m[1] * x + m[2] * y + m[3] * z + m[4]
    local cy = m[5] * x + m[6] * y + m[7] * z + m[8]
    local cw = m[13] * x + m[14] * y + m[15] * z + m[16]
    if cw <= 0.05 then return nil end
    return (cx / cw * 0.5 + 0.5) * G.W, (1 - (cy / cw * 0.5 + 0.5)) * G.H, cw
end

-- ===================================================== constructor de mallas
local LX, LY, LZ = norm(-0.45, 0.85, 0.38)
local B = {}
B.__index = B
function G.nuevo() return setmetatable({v = {}, jit = 0, cx = 0, cy = 0, esc = 1}, B) end
-- textura activa del constructor (nombre del atlas) y tamano de cada repeticion en el mundo
function B:textura(nombre, esc)
    local c = nombre and G.celdas and G.celdas[nombre]
    if c then self.cx, self.cy = c[1], c[2] else self.cx, self.cy = 0, 0 end
    self.tex = c and nombre or nil
    self.esc = esc or 1
end
-- coordenadas de textura planas segun la normal dominante
local function uvPlano(self, x, y, z, nx, ny, nz)
    if not self.tex then return 0, 0 end
    local e = self.esc
    local ax, ay, az = abs(nx), abs(ny), abs(nz)
    if ay >= ax and ay >= az then return x / e, z / e
    elseif ax >= az then return z / e, -y / e
    else return x / e, -y / e end
end

local function sombrear(nx, ny, nz)
    local d = nx * LX + ny * LY + nz * LZ
    if d < 0 then d = d * 0.25 end
    return 0.46 + 0.6 * d
end
G.sombrear = sombrear

-- triangulo con normal calculada (cx,cy,cz opcional: centro para orientar la normal hacia afuera)
function B:tri(x1, y1, z1, x2, y2, z2, x3, y3, z3, c, cx, cy, cz, alfa)
    if self.m then
        x1, y1, z1 = self:xp(x1, y1, z1); x2, y2, z2 = self:xp(x2, y2, z2); x3, y3, z3 = self:xp(x3, y3, z3)
        if cx then cx, cy, cz = self:xp(cx, cy, cz) end
    end
    local ux, uy, uz = x2 - x1, y2 - y1, z2 - z1
    local vx, vy, vz = x3 - x1, y3 - y1, z3 - z1
    local nx, ny, nz = norm(uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx)
    if cx then
        local mx, my, mz = (x1 + x2 + x3) / 3 - cx, (y1 + y2 + y3) / 3 - cy, (z1 + z2 + z3) / 3 - cz
        if nx * mx + ny * my + nz * mz < 0 then nx, ny, nz = -nx, -ny, -nz end
    elseif ny < 0 then nx, ny, nz = -nx, -ny, -nz end
    local k = sombrear(nx, ny, nz)
    if self.jit > 0 then k = k * (1 + (love.math.random() - 0.5) * self.jit) end
    local ea = alfa or c[4] or 1
    if ea > 0.82 and ea < 0.9 then k = 1 end
    local r, g, b = min(1, c[1] * k), min(1, c[2] * k), min(1, c[3] * k)
    local a = alfa or c[4] or 1
    local v = self.v
    local tx, ty = self.cx, self.cy
    local u1, v1 = uvPlano(self, x1, y1, z1, nx, ny, nz)
    local u2, v2 = uvPlano(self, x2, y2, z2, nx, ny, nz)
    local u3, v3 = uvPlano(self, x3, y3, z3, nx, ny, nz)
    local qx, qy, qz = nx * 0.5 + 0.5, ny * 0.5 + 0.5, nz * 0.5 + 0.5
    v[#v + 1] = {x1, y1, z1, u1, v1, tx, ty, r, g, b, a, qx, qy, qz, 1}
    v[#v + 1] = {x2, y2, z2, u2, v2, tx, ty, r, g, b, a, qx, qy, qz, 1}
    v[#v + 1] = {x3, y3, z3, u3, v3, tx, ty, r, g, b, a, qx, qy, qz, 1}
end
function B:quad(x1, y1, z1, x2, y2, z2, x3, y3, z3, x4, y4, z4, c, cx, cy, cz, alfa)
    self:tri(x1, y1, z1, x2, y2, z2, x3, y3, z3, c, cx, cy, cz, alfa)
    self:tri(x1, y1, z1, x3, y3, z3, x4, y4, z4, c, cx, cy, cz, alfa)
end
-- caja alineada: (x0,y0,z0)-(x1,y1,z1)
function B:caja(x0, y0, z0, x1, y1, z1, c, sinBase, caras)
    local cx, cy, cz = (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2
    caras = caras or {}
    self:quad(x0, y1, z0, x1, y1, z0, x1, y1, z1, x0, y1, z1, c, cx, cy, cz)
    if not caras.s then self:quad(x0, y0, z1, x1, y0, z1, x1, y1, z1, x0, y1, z1, c, cx, cy, cz) end
    if not caras.n then self:quad(x0, y0, z0, x1, y0, z0, x1, y1, z0, x0, y1, z0, c, cx, cy, cz) end
    if not caras.o then self:quad(x0, y0, z0, x0, y0, z1, x0, y1, z1, x0, y1, z0, c, cx, cy, cz) end
    if not caras.e then self:quad(x1, y0, z0, x1, y0, z1, x1, y1, z1, x1, y1, z0, c, cx, cy, cz) end
    if not sinBase then self:quad(x0, y0, z0, x1, y0, z0, x1, y0, z1, x0, y0, z1, c, cx, cy + 10, cz) end
end
-- caja centrada en (x,z), de y0 a y1
function B:bloque(x, z, w, d, y0, y1, c, sinBase)
    self:caja(x - w / 2, y0, z - d / 2, x + w / 2, y1, z + d / 2, c, sinBase)
end
-- cilindro / cono: radio r0 abajo, r1 arriba
function B:cilindro(x, y0, z, r0, y1, r1, n, c, tapa, rot, rz0, rz1)
    rot = rot or 0
    rz0, rz1 = rz0 or r0, rz1 or r1
    local cy = (y0 + y1) / 2
    for i = 0, n - 1 do
        local a1, a2 = rot + i / n * 2 * pi, rot + (i + 1) / n * 2 * pi
        local c1, s1, c2, s2 = cos(a1), sin(a1), cos(a2), sin(a2)
        if r1 > 0 then
            self:quad(x + c1 * r0, y0, z + s1 * rz0, x + c2 * r0, y0, z + s2 * rz0, x + c2 * r1, y1, z + s2 * rz1, x + c1 * r1, y1, z + s1 * rz1, c, x, cy, z)
        else
            self:tri(x + c1 * r0, y0, z + s1 * rz0, x + c2 * r0, y0, z + s2 * rz0, x, y1, z, c, x, cy, z)
        end
        if tapa ~= false and r1 > 0 then self:tri(x, y1, z, x + c1 * r1, y1, z + s1 * rz1, x + c2 * r1, y1, z + s2 * rz1, c, x, y0, z) end
    end
end
-- esfera de pocas caras
function B:esfera(x, y, z, rx, ry, rz, c, n, m, soloArriba)
    n, m = n or 7, m or 4
    local inicio = soloArriba and floor(m / 2) or 0
    for j = inicio, m - 1 do
        local b1, b2 = -pi / 2 + j / m * pi, -pi / 2 + (j + 1) / m * pi
        local y1, y2 = sin(b1) * ry, sin(b2) * ry
        local r1, r2 = cos(b1), cos(b2)
        for i = 0, n - 1 do
            local a1, a2 = i / n * 2 * pi, (i + 1) / n * 2 * pi
            local p1x, p1z = cos(a1) * r1 * rx, sin(a1) * r1 * rz
            local p2x, p2z = cos(a2) * r1 * rx, sin(a2) * r1 * rz
            local p3x, p3z = cos(a2) * r2 * rx, sin(a2) * r2 * rz
            local p4x, p4z = cos(a1) * r2 * rx, sin(a1) * r2 * rz
            if j == 0 then
                self:tri(x + p1x, y + y1, z + p1z, x + p3x, y + y2, z + p3z, x + p4x, y + y2, z + p4z, c, x, y, z)
            elseif j == m - 1 then
                self:tri(x + p1x, y + y1, z + p1z, x + p2x, y + y1, z + p2z, x + p4x, y + y2, z + p4z, c, x, y, z)
            else
                self:quad(x + p1x, y + y1, z + p1z, x + p2x, y + y1, z + p2z, x + p3x, y + y2, z + p3z, x + p4x, y + y2, z + p4z, c, x, y, z)
            end
        end
    end
    if soloArriba then
        for i = 0, n - 1 do
            local a1, a2 = i / n * 2 * pi, (i + 1) / n * 2 * pi
            self:tri(x, y, z, x + cos(a1) * rx, y, z + sin(a1) * rz, x + cos(a2) * rx, y, z + sin(a2) * rz, c, x, y + 1, z)
        end
    end
end
-- octaedro (gemas, cristales)
function B:octaedro(x, y, z, r, h, c)
    local pts = {{r, 0}, {0, r}, {-r, 0}, {0, -r}}
    for i = 1, 4 do
        local a, b = pts[i], pts[i % 4 + 1]
        self:tri(x + a[1], y, z + a[2], x + b[1], y, z + b[2], x, y + h, z, c, x, y, z)
        self:tri(x + a[1], y, z + a[2], x + b[1], y, z + b[2], x, y - h, z, c, x, y, z)
    end
end
-- techo a dos aguas: caballete a lo largo de x
function B:techo(x0, z0, x1, z1, y0, y1, c)
    local zm = (z0 + z1) / 2
    local cx, cz = (x0 + x1) / 2, zm
    self:quad(x0, y0, z1, x1, y0, z1, x1, y1, zm, x0, y1, zm, c, cx, y0, cz)
    self:quad(x0, y0, z0, x1, y0, z0, x1, y1, zm, x0, y1, zm, c, cx, y0, cz)
    self:tri(x0, y0, z0, x0, y0, z1, x0, y1, zm, c, cx, y0, cz)
    self:tri(x1, y0, z0, x1, y0, z1, x1, y1, zm, c, cx, y0, cz)
end
-- disco plano (sombras, charcos)
function B:disco(x, y, z, rx, rz, c, n, alfa)
    n = n or 10
    for i = 0, n - 1 do
        local a1, a2 = i / n * 2 * pi, (i + 1) / n * 2 * pi
        self:tri(x, y, z, x + cos(a1) * rx, y, z + sin(a1) * rz, x + cos(a2) * rx, y, z + sin(a2) * rz, c, nil, nil, nil, alfa)
    end
end

-- ===================================================== sombreado suave (Gouraud horneado)
-- transformacion de construccion (solo giro + escala uniforme + traslacion): b.m = {12 numeros}
function B:xp(x, y, z)
    local m = self.m
    return m[1] * x + m[2] * y + m[3] * z + m[4], m[5] * x + m[6] * y + m[7] * z + m[8], m[9] * x + m[10] * y + m[11] * z + m[12]
end
function B:xn(x, y, z)
    local m = self.m
    return norm(m[1] * x + m[2] * y + m[3] * z, m[5] * x + m[6] * y + m[7] * z, m[9] * x + m[10] * y + m[11] * z)
end
-- matriz de construccion: posicion, giros (yaw, pitch, roll) y escala
function G.matriz(x, y, z, yaw, pitch, roll, s)
    s = s or 1
    local cy, sny = cos(yaw or 0), sin(yaw or 0)
    local cp, sp = cos(pitch or 0), sin(pitch or 0)
    local cr, sr = cos(roll or 0), sin(roll or 0)
    return {(cy * cr + sny * sp * sr) * s, (-cy * sr + sny * sp * cr) * s, sny * cp * s, x or 0,
        cp * sr * s, cp * cr * s, -sp * s, y or 0,
        (-sny * cr + cy * sp * sr) * s, (sny * sr + cy * sp * cr) * s, cy * cp * s, z or 0}
end
-- vertice con su propia normal
function B:vert(x, y, z, nx, ny, nz, c, a, u, w)
    if self.m then x, y, z = self:xp(x, y, z); nx, ny, nz = self:xn(nx, ny, nz) end
    local k = sombrear(nx, ny, nz)
    if not u then u, w = uvPlano(self, x, y, z, nx, ny, nz) end
    local v = self.v
    local ea = a or c[4] or 1
    if ea > 0.82 and ea < 0.9 then k = 1 end
    v[#v + 1] = {x, y, z, u, w, self.cx, self.cy, min(1, c[1] * k), min(1, c[2] * k), min(1, c[3] * k), ea, nx * 0.5 + 0.5, ny * 0.5 + 0.5, nz * 0.5 + 0.5, 1}
end
-- triangulo suave: cada punto {x,y,z,nx,ny,nz,c, u,v (opcional)}
function B:triS(p1, p2, p3)
    self:vert(p1[1], p1[2], p1[3], p1[4], p1[5], p1[6], p1[7], nil, p1[8], p1[9])
    self:vert(p2[1], p2[2], p2[3], p2[4], p2[5], p2[6], p2[7], nil, p2[8], p2[9])
    self:vert(p3[1], p3[2], p3[3], p3[4], p3[5], p3[6], p3[7], nil, p3[8], p3[9])
end
local function rejilla(self, P, filas, cols)
    -- P[j][i] = {x,y,z,nx,ny,nz,c}; une la rejilla con triangulos (omite los degenerados)
    for j = 1, filas - 1 do
        local A, Bf = P[j], P[j + 1]
        for i = 1, cols - 1 do
            local a, b, c, d = A[i], A[i + 1], Bf[i + 1], Bf[i]
            if not (a[1] == b[1] and a[2] == b[2] and a[3] == b[3]) then self:triS(a, b, c) end
            if not (c[1] == d[1] and c[2] == d[2] and c[3] == d[3]) then self:triS(a, c, d) end
        end
    end
end
-- elipsoide suave. o: {lat0, lat1 (radianes), pinta = fn(nx,ny,nz,px,py,pz) -> color}
function B:elipsoide(x, y, z, rx, ry, rz, c, n, m, o)
    o = o or {}
    n, m = n or 8, m or 6
    local la0, la1 = o.lat0 or -pi / 2, o.lat1 or pi / 2
    local P = {}
    for j = 0, m do
        local lat = la0 + (la1 - la0) * j / m
        local cl, sl = cos(lat), sin(lat)
        if abs(cl) < 1e-6 then cl = 0 end
        local fila = {}
        for i = 0, n do
            local lon = (i % n) / n * 2 * pi + (o.giro or 0)
            local px, py, pz = cl * cos(lon) * rx, sl * ry, cl * sin(lon) * rz
            local nx, ny, nz
            if cl == 0 then nx, ny, nz = 0, (sl > 0) and 1 or -1, 0
            else nx, ny, nz = norm(px / (rx * rx), py / (ry * ry), pz / (rz * rz)) end
            local col = o.pinta and o.pinta(nx, ny, nz, px, py, pz) or c
            fila[i + 1] = {x + px, y + py, z + pz, nx, ny, nz, col, (o.ku or 2) * i / n, (o.kv or 1) * j / m}
        end
        P[j + 1] = fila
    end
    rejilla(self, P, m + 1, n + 1)
    if o.tapa and la0 > -pi / 2 then
        local f = P[1]
        for i = 1, n do self:triS({x, y + sin(la0) * ry, z, 0, -1, 0, c}, {f[i + 1][1], f[i + 1][2], f[i + 1][3], 0, -1, 0, c}, {f[i][1], f[i][2], f[i][3], 0, -1, 0, c}) end
    end
end
-- tubo suave de A a B (radios r0 -> r1); o: {kz = aplanado, tapa0, tapa1, c1 = color final}
function B:tubo(x0, y0, z0, r0, x1, y1, z1, r1, c, n, o)
    o = o or {}
    n = n or 6
    local dx, dy, dz = x1 - x0, y1 - y0, z1 - z0
    local L = sqrt(dx * dx + dy * dy + dz * dz)
    if L == 0 then return end
    dx, dy, dz = dx / L, dy / L, dz / L
    local ax, ay, az = 0, 1, 0
    if abs(dy) > 0.9 then ax, ay, az = 0, 0, 1 end
    -- u = a x d, w = d x u
    local ux, uy, uz = norm(ay * dz - az * dy, az * dx - ax * dz, ax * dy - ay * dx)
    local wx, wy, wz = dy * uz - dz * uy, dz * ux - dx * uz, dx * uy - dy * ux
    local kz = o.kz or 1
    local pend = (r0 - r1) / L
    local P = {{}, {}}
    for i = 0, n do
        local a = (i % n) / n * 2 * pi + (o.giro or 0)
        local ca, sa = cos(a), sin(a)
        local rx, ry, rz = ux * ca + wx * sa * kz, uy * ca + wy * sa * kz, uz * ca + wz * sa * kz
        local nx, ny, nz = norm(ux * ca * kz + wx * sa + dx * pend, uy * ca * kz + wy * sa + dy * pend, uz * ca * kz + wz * sa + dz * pend)
        local ku = o.ku or max(1, floor(2 * pi * max(r0, r1) / self.esc + 0.5))
        P[1][i + 1] = {x0 + rx * r0, y0 + ry * r0, z0 + rz * r0, nx, ny, nz, c, ku * i / n, 0}
        P[2][i + 1] = {x1 + rx * r1, y1 + ry * r1, z1 + rz * r1, nx, ny, nz, o.c1 or c, ku * i / n, -L / self.esc}
    end
    rejilla(self, P, 2, n + 1)
    if o.tapa0 and r0 > 0 then
        for i = 1, n do local a, b = P[1][i], P[1][i + 1]; self:triS({x0, y0, z0, -dx, -dy, -dz, c}, {b[1], b[2], b[3], -dx, -dy, -dz, c}, {a[1], a[2], a[3], -dx, -dy, -dz, c}) end
    end
    if o.tapa1 and r1 > 0 then
        local c1 = o.c1 or c
        for i = 1, n do local a, b = P[2][i], P[2][i + 1]; self:triS({x1, y1, z1, dx, dy, dz, c1}, {a[1], a[2], a[3], dx, dy, dz, c1}, {b[1], b[2], b[3], dx, dy, dz, c1}) end
    end
end
-- torno (perfil girado): perfil = {{y, r, color?, dz?}, ...} de abajo a arriba
-- o: {kz = aplanado en z, ondas = amplitud de pliegues, k = numero de pliegues, x, z}
function B:torno(perfil, c, n, o)
    o = o or {}
    n = n or 8
    local kz, ondas, kk = o.kz or 1, o.ondas or 0, o.k or 6
    local cx, cz = o.x or 0, o.z or 0
    local np = #perfil
    local P = {}
    for j = 1, np do
        local p = perfil[j]
        local pa, pb = perfil[max(1, j - 1)], perfil[min(np, j + 1)]
        local dr, dyv = pb[2] - pa[2], pb[1] - pa[1]
        if abs(dr) + abs(dyv) < 1e-6 then dr, dyv = 0, 1 end
        -- normal del perfil: (dy, -dr) en (radial, y)
        local hr, hy = norm(dyv, -dr, 0)
        local col = p[3] or c
        local fila = {}
        for i = 0, n do
            local a = (i % n) / n * 2 * pi + (o.giro or 0)
            local ca, sa = cos(a), sin(a)
            local w = 1 + ondas * cos(kk * a) * (p[5] or 1)
            local r = p[2] * w
            local rp = -p[2] * ondas * kk * sin(kk * a) * (p[5] or 1)
            local nhx, nhz = rp * sa + r * ca, -rp * ca + r * sa
            nhz = nhz / kz
            local l = sqrt(nhx * nhx + nhz * nhz)
            if l > 0 then nhx, nhz = nhx / l, nhz / l else nhx, nhz = ca, sa end
            local nx, ny, nz = norm(nhx * hr, hy, nhz * hr)
            fila[i + 1] = {cx + ca * r, p[1], cz + sa * r * kz + (p[4] or 0), nx, ny, nz, col, (o.ku or 2) * i / n, -p[1] / self.esc}
        end
        P[j] = fila
    end
    rejilla(self, P, np, n + 1)
    if o.tapa0 and perfil[1][2] > 0 then
        local f, y = P[1], perfil[1][1]
        for i = 1, n do self:triS({cx, y, cz + (perfil[1][4] or 0), 0, -1, 0, c}, {f[i + 1][1], y, f[i + 1][3], 0, -1, 0, c}, {f[i][1], y, f[i][3], 0, -1, 0, c}) end
    end
    if o.tapa1 and perfil[np][2] > 0 then
        local f, y, c1 = P[np], perfil[np][1], perfil[np][3] or c
        for i = 1, n do self:triS({cx, y, cz + (perfil[np][4] or 0), 0, 1, 0, c1}, {f[i][1], y, f[i][3], 0, 1, 0, c1}, {f[i + 1][1], y, f[i + 1][3], 0, 1, 0, c1}) end
    end
end
-- calco plano sobre una superficie: poligono 2D pts {u1,v1,u2,v2,...} en el plano con normal (nx,ny,nz)
function B:calco(x, y, z, nx, ny, nz, pts, c, rot)
    nx, ny, nz = norm(nx, ny, nz)
    local rx, ry, rz = norm(nz, 0, -nx)       -- derecha = Y x N
    if rx == 0 and rz == 0 then rx, ry, rz = 1, 0, 0 end
    local ux, uy, uz = ny * rz - nz * ry, nz * rx - nx * rz, nx * ry - ny * rx   -- arriba = N x R
    if rot and rot ~= 0 then
        local cr, sr = cos(rot), sin(rot)
        rx, ry, rz, ux, uy, uz = rx * cr + ux * sr, ry * cr + uy * sr, rz * cr + uz * sr, ux * cr - rx * sr, uy * cr - ry * sr, uz * cr - rz * sr
    end
    local k = #pts / 2
    local q = {}
    for i = 1, k do
        local u, v = pts[i * 2 - 1], pts[i * 2]
        q[i] = {x + rx * u + ux * v, y + ry * u + uy * v, z + rz * u + uz * v, nx, ny, nz, c}
    end
    for i = 2, k - 1 do self:triS(q[1], q[i], q[i + 1]) end
end
-- elipse para calco
function G.elipse(w, h, n)
    local t = {}
    for i = 0, n - 1 do local a = i / n * 2 * pi; t[#t + 1] = cos(a) * w; t[#t + 1] = sin(a) * h end
    return t
end
-- punto y normal sobre un elipsoide (lon: 0 = +x, pi/2 = +z (frente); lat: 0 ecuador)
function G.puntoElip(x, y, z, rx, ry, rz, lon, lat, off)
    local cl, sl = cos(lat), sin(lat)
    local px, py, pz = cl * cos(lon) * rx, sl * ry, cl * sin(lon) * rz
    local nx, ny, nz = norm(px / (rx * rx), py / (ry * ry), pz / (rz * rz))
    off = off or 0
    return x + px + nx * off, y + py + ny * off, z + pz + nz * off, nx, ny, nz
end

function B:malla()
    if #self.v == 0 then return nil end
    local m = lg.newMesh(G.FORMATO, self.v, "triangles", "static")
    if G.atlas then m:setTexture(G.atlas) end
    return m
end
function B:cuenta() return #self.v / 3 end

return G
