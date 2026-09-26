// 中秋 · 水墨山水  (procedural, 9:16, no text)
// Host prepends "#version 330" (desktop) or "#version 300 es" + precision (WebGL2).
uniform vec2 iResolution;
uniform float iTime;
out vec4 fragColor;

#define PI 3.14159265

// ---------------------------------------------------------------- noise
float hash12(vec2 p){ vec3 p3 = fract(vec3(p.xyx) * .1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
vec2  hash22(vec2 p){ vec3 p3 = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973)); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.xx + p3.yz) * p3.zy); }
float hash11(float p){ p = fract(p * .1031); p *= p + 33.33; p *= p + p; return fract(p); }

float gnoise(vec2 p){
    vec2 i = floor(p), f = fract(p);
    vec2 u = f * f * f * (f * (f * 6. - 15.) + 10.);
    float va = dot(hash22(i) * 2. - 1., f);
    float vb = dot(hash22(i + vec2(1, 0)) * 2. - 1., f - vec2(1, 0));
    float vc = dot(hash22(i + vec2(0, 1)) * 2. - 1., f - vec2(0, 1));
    float vd = dot(hash22(i + vec2(1, 1)) * 2. - 1., f - vec2(1, 1));
    return 1.4 * mix(mix(va, vb, u.x), mix(vc, vd, u.x), u.y);
}
float vnoise(vec2 p){
    vec2 i = floor(p), f = fract(p);
    vec2 u = f * f * (3. - 2. * f);
    return mix(mix(hash12(i), hash12(i + vec2(1, 0)), u.x), mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), u.x), u.y);
}
const mat2 ROT = mat2(0.8, 0.6, -0.6, 0.8);
float fbm(vec2 p){ float s = 0., a = .5; for (int i = 0; i < 5; i++){ s += a * gnoise(p); p = ROT * p * 2.03 + 17.1; a *= .5; } return s; }
float fbm3(vec2 p){ float s = 0., a = .5; for (int i = 0; i < 3; i++){ s += a * gnoise(p); p = ROT * p * 2.03 + 17.1; a *= .5; } return s; }

float S(float a, float b, float t){ float x = clamp((t - a) / (b - a), 0., 1.); return x * x * x * (x * (x * 6. - 15.) + 10.); }
float easeOut(float a, float b, float t){ float x = clamp((t - a) / (b - a), 0., 1.); return 1. - pow(1. - x, 3.); }
float gauss(float x, float c, float w){ float d = (x - c) / w; return exp(-d * d); }
float sdSeg(vec2 p, vec2 a, vec2 b, out float h){ vec2 pa = p - a, ba = b - a; h = clamp(dot(pa, ba) / dot(ba, ba), 0., 1.); return length(pa - ba * h); }
mat2 rot(float a){ float c = cos(a), s = sin(a); return mat2(c, s, -s, c); }

// ---------------------------------------------------------------- camera
// parallax factor f: 0 = infinitely far, 1 = mid ground, >1 = foreground
float gT;
vec2  gCam; float gZoom1, gZoom2;
const vec2 A1 = vec2(0.0, -0.30);     // early close-up anchor (water)
const vec2 A2 = vec2(0.075, 0.215);   // late push-in anchor (moon)

void setupCamera(float t){
    float k = S(0.0, 13.5, t);
    gCam   = mix(vec2(0.015, -0.20), vec2(0.0), k);
    gZoom1 = mix(1.16, 1.0, k);
    gZoom2 = mix(1.0, 1.22, S(18.5, 30.0, t));
}
vec2 toWorld(vec2 p, float f){
    float e = 0.35 + 0.65 * f;
    vec2 q = (p - A2) / pow(gZoom2, e) + A2;
    q = (q - A1) / pow(gZoom1, e) + A1;
    return q + gCam * f;
}
vec2 toScreen(vec2 w, float f){
    float e = 0.35 + 0.65 * f;
    vec2 q = w - gCam * f;
    q = (q - A1) * pow(gZoom1, e) + A1;
    return (q - A2) * pow(gZoom2, e) + A2;
}
float pxScale(float f){ return pow(gZoom1, 0.35 + 0.65 * f) * pow(gZoom2, 0.35 + 0.65 * f); }

// ---------------------------------------------------------------- ink helpers
// wet bloom: pixel receives ink once progress r passes its noise threshold; returns (mask, pooling at front)
vec2 bloom(vec2 w, float r, float seed, float scale){
    float n = 0.5 + 0.55 * fbm3(w * scale + seed);
    float x = r * 1.25 - n;
    float m = smoothstep(-0.10, 0.02, x);
    float pool = exp(-abs(x + 0.03) * 22.) * (1. - step(0.999, r));
    return vec2(m, pool);
}
// glaze ink of colour c with density d onto col
void glaze(inout vec3 col, vec3 c, float d){ col *= mix(vec3(1.), c, clamp(d, 0., 1.)); }

// ---------------------------------------------------------------- mountains
// pk = (cx, top, halfwidth, shape): shape 0 = peak (rounded crown, flaring foot), 1 = boulder (flat dome)
float peakH(float x, vec4 pk, float base){
    float u = (x - pk.x) / pk.z;
    float H = pk.y - base;
    float m = 0.62 * exp(-u * u) + 0.38 / (1. + 2.2 * u * u) * exp(-u * u / 7.);
    float dome = pow(max(1. - u * u, 0.), 0.42);
    return base + H * mix(m, dome, pk.w);
}
void paintPeak(inout vec3 col, vec2 w, vec4 pk, float base, float fadeLen, vec3 ink, float inkAmt,
               vec3 mistCol, float strokes, float dots, float reveal, float seed){
    if (abs(w.x - pk.x) > pk.z * 4.5) return;
    float H = pk.y - base;
    float h = peakH(w.x, pk, base);
    float rel = (h - base) / H;
    // irregular shoulders and a ragged ridge
    float xn = (w.x - pk.x) / pk.z;
    h += H * 0.10 * fbm3(vec2(xn * 1.3 + seed, seed)) * smoothstep(0.05, 0.6, rel);
    h += 0.0028 * gnoise(vec2(w.x * 90., seed)) + 0.0012 * gnoise(vec2(w.x * 300., seed));
    float d = h - w.y;
    if (d < -0.003) return;
    float foot = smoothstep(base - 0.015, base + 0.035 + 0.02 * fbm3(w * 8. + seed), w.y);
    float inside = smoothstep(-0.0007, 0.0007, d) * foot * smoothstep(0.02, 0.10, (h - base) / H);

    vec2 bl = bloom(w, reveal, seed * 3.1, 6.0);
    float mistN = fbm3(w * vec2(3., 10.) + seed + gT * vec2(0.012, 0.));
    col = mix(col, mistCol, inside * 0.97 * bl.x);

    float brk  = smoothstep(-0.35, 0.35, gnoise(vec2(w.x * 60. + seed * 7., seed)));
    float edge = exp(-max(d, 0.) / 0.0030) * (0.45 + 0.55 * brk);
    // ink is heaviest under the ridge and dissolves into mist toward the foot
    float g = exp(-max(d, 0.) / (0.30 * H + 0.012));
    float fade = 1. - smoothstep(0., fadeLen * H, d + 0.22 * H * mistN);
    float blot = 0.80 + 0.35 * fbm3(w * 11. + seed);
    // 披麻皴 fibres fanning down the flanks, mostly on the shaded side
    float X = xn / (0.35 + 1.6 * max(d, 0.) / H);
    float f1 = gnoise(vec2(X * 7. + seed, d / H * 2.2));
    float f2 = gnoise(vec2(X * 19. + seed * 2., d / H * 4.5));
    float fib = smoothstep(0.10, 0.60, 0.6 * f1 + 0.5 * f2);
    float side = hash11(seed) > 0.5 ? 1. : -1.;
    float shade = smoothstep(-0.8, 0.8, side * xn);
    float body = fade * (0.72 * g * blot + strokes * 0.40 * fib * (0.3 + 0.7 * shade) * (0.4 + 0.6 * g) + 0.10);
    float dens = max(edge * (0.5 + 0.5 * fade), body);
    if (dots > 0.) {
        vec2 gg = w * 170.;
        vec2 id = floor(gg), fr = fract(gg);
        vec2 jp = hash22(id + seed);
        float rr = 0.15 + 0.22 * hash12(id + 7.);
        float dd = length((fr - (0.25 + 0.5 * jp)) * vec2(1., 1.3)) - rr;
        float keep = step(0.72, hash12(id * 1.7 + seed)) * (1. - smoothstep(0.002, 0.020, d));
        dens = max(dens, dots * keep * (1. - smoothstep(-0.07, 0.07, dd)));
    }
    dens *= (1. + 0.6 * bl.y) * bl.x;
    glaze(col, ink, dens * inkAmt * inside);
}
// ---------------------------------------------------------------- osmanthus branch (foreground)
vec2 qbez(vec2 a, vec2 b, vec2 c, float s){ return mix(mix(a, b, s), mix(b, c, s), s); }
// brush stroke along a quadratic curve; thickness t0 -> t1; drawn up to 'grow'
float strokeQ(vec2 w, vec2 a, vec2 b, vec2 c, float t0, float t1, float grow, float seed){
    vec2 lo = min(min(a, b), c) - 0.012, hi = max(max(a, b), c) + 0.012;
    if (any(lessThan(w, lo)) || any(greaterThan(w, hi))) return 0.;
    float best = 1e3, bh = 0.;
    vec2 prev = a;
    for (int i = 1; i <= 10; i++){
        float sI = float(i) / 10.;
        vec2 cur = qbez(a, b, c, sI);
        float h; float d = sdSeg(w, prev, cur, h);
        if (d < best){ best = d; bh = (float(i - 1) + h) / 10.; }
        prev = cur;
    }
    float th = mix(t0, t1, bh) * (0.9 + 0.2 * gnoise(vec2(bh * 9. + seed, seed)));
    float dry = 0.78 + 0.22 * smoothstep(-0.2, 0.6, gnoise(vec2(bh * 60. + seed, best / th * 3.)));
    float cov = (1. - smoothstep(th - 0.0006, th + 0.0006, best)) * dry;
    // darker edges of a round brush
    cov *= 0.86 + 0.14 * smoothstep(0.3, 0.95, best / th);
    return cov * smoothstep(bh - 0.04, bh, grow) * step(0.0005, grow);
}
// one leaf; tone = ink density, returns density
float leaf(vec2 w, vec2 base, float ang, float L, float tone, float app, float seed){
    if (app <= 0.) return 0.;
    vec2 q = rot(-ang) * (w - base);
    L *= mix(0.55, 1.0, app);
    float u = q.x / L;
    if (u < 0. || u > 1. || abs(q.y) > L * 0.3) return 0.;
    float bend = 0.10 * L * sin(PI * u) * (hash11(seed) - 0.5);
    float y = q.y - bend;
    float W = L * 0.20;
    float prof = W * pow(sin(PI * pow(u, 0.72)), 0.8);
    float e = prof - abs(y);
    float m = smoothstep(-0.0006, 0.0006, e);
    // two-stroke 没骨 leaf: light midrib, wet darker rim, paler toward the tip
    float vein = exp(-abs(y) / (W * 0.10)) * smoothstep(0.02, 0.12, u) * (1. - smoothstep(0.7, 1.0, u));
    float rim = 1. - smoothstep(0.0, W * 0.28, e);
    float wash = 0.88 + 0.12 * gnoise(q * 220. + seed);
    float d = tone * (0.80 + 0.20 * rim) * (1. - 0.18 * u) * (1. - 0.5 * vein) * wash;
    return m * d * app;
}
// returns ink density in .x, flower coverage in .y
vec2 branch(vec2 w, float t, float grow, float flowerGrow){
    vec2 res = vec2(0.);
    if (w.x > 0.16 || w.y < 0.22) return res;
    vec2 piv = vec2(-0.42, 0.50);
    w = piv + rot(0.010 * sin(t * 0.55) + 0.005 * sin(t * 1.27 + 1.)) * (w - piv);

    float ink = 0.;
    // main bough and twigs
    ink = max(ink, strokeQ(w, vec2(-0.44, 0.505), vec2(-0.25, 0.425), vec2(0.075, 0.318), .0078, .0016, grow, 1.));
    ink = max(ink, strokeQ(w, vec2(-0.265, 0.433), vec2(-0.22, 0.47), vec2(-0.165, 0.482), .0030, .0010, grow * 1.3 - .25, 2.));
    ink = max(ink, strokeQ(w, vec2(-0.150, 0.393), vec2(-0.13, 0.36), vec2(-0.095, 0.335), .0026, .0009, grow * 1.3 - .35, 3.));
    ink = max(ink, strokeQ(w, vec2(-0.060, 0.365), vec2(-0.02, 0.39), vec2(0.020, 0.398), .0022, .0008, grow * 1.3 - .45, 4.));
    ink = max(ink, strokeQ(w, vec2(-0.360, 0.470), vec2(-0.37, 0.43), vec2(-0.352, 0.405), .0022, .0009, grow * 1.3 - .20, 5.));
    ink *= 0.93;

    // leaves in opposite pairs along the twigs: base.xy, angle, length ; tone from hash
    const int NL = 17;
    vec4 LV[NL];
    LV[0]  = vec4(-0.352, 0.405, -1.95, 0.046);
    LV[1]  = vec4(-0.352, 0.405, -0.85, 0.040);
    LV[2]  = vec4(-0.300, 0.446, -2.45, 0.044);
    LV[3]  = vec4(-0.235, 0.462,  2.35, 0.040);
    LV[4]  = vec4(-0.165, 0.482,  0.25, 0.046);
    LV[5]  = vec4(-0.170, 0.481,  1.30, 0.036);
    LV[6]  = vec4(-0.205, 0.410, -1.30, 0.050);
    LV[7]  = vec4(-0.120, 0.360, -2.05, 0.044);
    LV[8]  = vec4(-0.095, 0.335, -0.55, 0.048);
    LV[9]  = vec4(-0.098, 0.336, -1.45, 0.038);
    LV[10] = vec4(-0.060, 0.365,  0.95, 0.042);
    LV[11] = vec4( 0.020, 0.398,  0.10, 0.044);
    LV[12] = vec4( 0.018, 0.397,  1.20, 0.036);
    LV[13] = vec4(-0.010, 0.352, -1.05, 0.046);
    LV[14] = vec4( 0.040, 0.335,  0.45, 0.040);
    LV[15] = vec4( 0.075, 0.318, -0.30, 0.044);
    LV[16] = vec4( 0.072, 0.320, -1.35, 0.038);
    for (int i = 0; i < NL; i++){
        float fi = float(i);
        float app = smoothstep(0.25 + fi * 0.035, 0.45 + fi * 0.035, grow);
        float tone = hash11(fi * 3.7 + 1.) > 0.35 ? mix(0.80, 0.93, hash11(fi)) : mix(0.42, 0.58, hash11(fi));
        ink = max(ink, leaf(w, LV[i].xy, LV[i].z, LV[i].w, tone, app, fi));
    }
    res.x = ink;

    // osmanthus florets clustered at the nodes
    float fl = 0.;
    for (int c = 0; c < 8; c++){
        float fc = float(c);
        vec2 cc = c == 0 ? vec2(-0.268, 0.438) : c == 1 ? vec2(-0.208, 0.418) : c == 2 ? vec2(-0.150, 0.398)
                : c == 3 ? vec2(-0.098, 0.340) : c == 4 ? vec2(-0.058, 0.372) : c == 5 ? vec2(0.018, 0.346)
                : c == 6 ? vec2(-0.352, 0.412) : vec2(0.045, 0.332);
        if (length(w - cc) > 0.025) continue;
        for (int k = 0; k < 9; k++){
            float fk = float(k);
            vec2 o = (hash22(vec2(fc * 13.1, fk * 7.3)) - 0.5) * vec2(0.020, 0.014);
            float r = 0.0019 * (0.8 + 0.4 * hash11(fc * 5. + fk)) * smoothstep(fk * 0.07, fk * 0.07 + 0.4, flowerGrow);
            vec2 q = rot(hash11(fk + fc * 2.) * 6.) * (w - cc - o);
            float a = atan(q.y, q.x);
            float rr = r * (0.70 + 0.30 * abs(cos(2. * a)));
            float m = 1. - smoothstep(rr - 0.00045, rr + 0.00045, length(q));
            m *= 1. - 0.45 * (1. - smoothstep(0.0, r * 0.35, length(q)));   // small warm centre
            fl = max(fl, m);
        }
    }
    res.y = fl;
    return res;
}

// ---------------------------------------------------------------- pavilion (moon-viewing 亭)
float pavilion(vec2 p, float s){
    vec2 q = p / s;
    if (abs(q.x) > 1.3 || q.y < -0.1 || q.y > 1.6) return 0.;
    float m = 0.;
    // roof with upturned eaves
    float eave = 0.72 + 0.10 * pow(abs(q.x) / 1.05, 3.);
    float roofTop = 1.30 - 0.52 * abs(q.x);
    float roof = step(abs(q.x), 1.08) * smoothstep(eave - 0.04, eave + 0.02, q.y) * (1. - smoothstep(roofTop - 0.03, roofTop + 0.03, q.y));
    float fin = (1. - smoothstep(0.03, 0.06, abs(q.x))) * step(1.28, q.y) * step(q.y, 1.45);
    // posts and railing
    float posts = (1. - smoothstep(0.04, 0.07, abs(abs(q.x) - 0.62))) * step(0.06, q.y) * step(q.y, 0.76);
    float rail = step(abs(q.x), 0.66) * (1. - smoothstep(0.02, 0.045, abs(q.y - 0.24)));
    float base = step(abs(q.x), 0.80) * step(0., q.y) * step(q.y, 0.07);
    m = max(max(roof, fin), max(posts, max(rail * 0.85, base)));
    return m;
}

// ---------------------------------------------------------------- birds
float bird(vec2 p, float s, float flap){
    vec2 q = p / s;
    if (dot(q, q) > 2.2) return 0.;
    float h;
    float d = 1e3;
    // wings (flying to the left, seen from slightly below)
    vec2 sh = vec2(0.10, 0.10 + 0.20 * flap);
    vec2 tipL = vec2(-0.30, 0.25 + 0.75 * flap);
    vec2 tipR = vec2(0.55, 0.30 + 0.70 * flap);
    float d1 = sdSeg(q, vec2(0.), sh, h);
    float d2 = sdSeg(q, sh, tipR, h);           float t2 = mix(0.13, 0.03, h);
    float d3 = sdSeg(q, vec2(-0.05, 0.02), tipL, h); float t3 = mix(0.12, 0.03, h);
    float d4 = sdSeg(q, vec2(0.25, -0.02), vec2(-0.40, 0.02), h); float t4 = mix(0.10, 0.06, h);  // body
    float d5 = sdSeg(q, vec2(-0.40, 0.02), vec2(-0.62, 0.07), h); float t5 = 0.045;               // neck
    float m = 0.;
    float aa = 0.03;
    m = max(m, 1. - smoothstep(0.12 - aa, 0.12 + aa, d1));
    m = max(m, 1. - smoothstep(t2 - aa, t2 + aa, d2));
    m = max(m, 1. - smoothstep(t3 - aa, t3 + aa, d3));
    m = max(m, 1. - smoothstep(t4 - aa, t4 + aa, d4));
    m = max(m, 1. - smoothstep(t5 - aa, t5 + aa, d5));
    return m;
}

// ---------------------------------------------------------------- boat
// returns ink in .x, lantern light in .y
vec2 boat(vec2 p, float s, float t){
    vec2 q = p / s;               // boat ~2 units long
    vec2 r = vec2(0.);
    if (abs(q.x) > 1.6 || q.y > 1.8 || q.y < -0.6) return r;
    // hull: thin crescent with upturned ends
    float top = 0.05 + 0.20 * pow(abs(q.x) / 1.0, 3.0);
    float bot = -0.10 + 0.14 * pow(abs(q.x) / 1.0, 1.6);
    float hull = step(abs(q.x), 1.0) * smoothstep(bot - 0.02, bot + 0.02, q.y) * (1. - smoothstep(top - 0.02, top + 0.02, q.y));
    // woven canopy (篷), arched, lighter ink
    vec2 c = (q - vec2(0.12, 0.06)) / vec2(0.52, 0.26);
    float can = (1. - smoothstep(0.96, 1.04, length(c))) * step(0., c.y);
    // fisherman with bamboo hat at the stern (right side: boat drifts right, figure faces forward)
    float h;
    float body = 1. - smoothstep(0.07, 0.10, sdSeg(q, vec2(-0.62, 0.08), vec2(-0.60, 0.40), h));
    vec2 hq = q - vec2(-0.60, 0.46);
    float hat = step(-0.02, hq.y) * (1. - smoothstep(0., 0.03, hq.y - (0.14 - 0.55 * abs(hq.x)) )) * step(abs(hq.x), 0.26);
    // pole with lantern at the bow
    float pole = 1. - smoothstep(0.015, 0.035, sdSeg(q, vec2(0.92, 0.12), vec2(1.05, 0.95), h));
    float ink = max(hull * 0.95, max(can * 0.72, max(body * 0.9, max(hat * 0.95, pole * 0.8))));
    r.x = ink;
    vec2 lp = q - vec2(1.07, 0.84);
    float flick = 0.85 + 0.1 * sin(t * 9.1) + 0.05 * sin(t * 23.7);
    r.y = (1. - smoothstep(0.05, 0.075, length(lp))) + 0.0;
    r.y *= flick;
    return r;
}

// ---------------------------------------------------------------- slender trees on the near bank
float trees(vec2 w, float t, float grow){
    if (w.x < -0.33 || w.x > -0.20 || w.y < -0.31 || w.y > -0.18) return 0.;
    float ink = 0.;
    // trunks
    ink = max(ink, strokeQ(w, vec2(-0.262, -0.292), vec2(-0.268, -0.245), vec2(-0.258, -0.205), .0016, .0006, grow, 41.));
    ink = max(ink, strokeQ(w, vec2(-0.245, -0.294), vec2(-0.236, -0.255), vec2(-0.242, -0.222), .0014, .0005, grow, 42.));
    ink = max(ink, strokeQ(w, vec2(-0.262, -0.238), vec2(-0.275, -0.228), vec2(-0.283, -0.218), .0006, .0003, grow * 2. - 1., 43.));
    ink = max(ink, strokeQ(w, vec2(-0.241, -0.245), vec2(-0.230, -0.236), vec2(-0.224, -0.229), .0005, .0003, grow * 2. - 1., 44.));
    // foliage: clusters of short horizontal dabs (横点)
    float fol = 0.;
    for (int c = 0; c < 5; c++){
        float fc = float(c);
        vec2 cc = c == 0 ? vec2(-0.259, -0.212) : c == 1 ? vec2(-0.279, -0.222) : c == 2 ? vec2(-0.242, -0.228)
                : c == 3 ? vec2(-0.226, -0.234) : vec2(-0.265, -0.232);
        if (length(w - cc) > 0.016) continue;
        for (int k = 0; k < 11; k++){
            float fk = float(k);
            vec2 o = (hash22(vec2(fc * 5.3, fk * 2.9)) - 0.5) * vec2(0.020, 0.012);
            vec2 q = w - cc - o;
            q.x += 0.0006 * sin(t * 0.8 + fc);
            float dab = length(q / vec2(0.0030, 0.0013));
            fol = max(fol, (1. - smoothstep(0.8, 1.1, dab)) * mix(0.55, 0.9, hash11(fk + fc * 11.)));
        }
    }
    return max(ink * 0.9, fol * smoothstep(0.6, 1.0, grow));
}

// ---------------------------------------------------------------- main
void main(){
    float t = iTime;
    gT = t;
    setupCamera(t);
    vec2 p = (gl_FragCoord.xy - 0.5 * iResolution.xy) / iResolution.y;

    // ---------------- paper (fixed to the frame)
    float fib = 0.5 * gnoise(vec2(p.x * 900., p.y * 170.)) + 0.5 * gnoise(vec2(p.x * 150., p.y * 720.) + 3.);
    float mott = fbm3(p * 2.6 + 11.);
    vec3 paper = vec3(0.928, 0.900, 0.836);
    paper *= 1. + 0.010 * fib + 0.020 * mott;
    paper *= 1. - 0.014 * smoothstep(0.4, 0.9, vnoise(p * 650.));
    vec3 col = paper;

    float night    = S(6.0, 14.5, t);
    float moonRise = S(8.5, 15.8, t);
    float swell    = S(15.2, 17.8, t);
    vec3 mistTint  = mix(vec3(1.), vec3(0.80, 0.84, 0.89), night);

    // ---------------- sky (f = 0.25)
    const float fS = 0.25;
    vec2 ws = toWorld(p, fS);
    vec2 moonC = vec2(0.075, mix(-0.095, 0.215, moonRise));
    const float moonR = 0.074;
    float md = length(ws - moonC);

    float rSky = S(5.6, 13.0, t);
    float front = mix(0.72, -0.32, rSky);
    float fN = 0.10 * fbm3(ws * vec2(2.5, 4.) + 3.1);
    float cover = smoothstep(front - 0.01, front + 0.09, ws.y + fN);
    float base = mix(0.40, 0.92, smoothstep(-0.02, 0.60, ws.y));
    // wash blooms: soft watercolor unevenness
    base *= 0.88 + 0.16 * fbm3(ws * 3.5 + 7.) + 0.06 * fbm3(ws * 14.);
    float halo = smoothstep(moonR * 1.0, moonR * 4.6, md);
    float skyD = base * mix(0.22, 1.0, pow(halo, 0.75));
    // clouds left as paper (烘云托月), drifting slowly
    vec2 cq = ws * vec2(1.4, 5.8) + vec2(-t * 0.009, 0.0);
    float cl = fbm(cq + vec2(0., 2.));
    float clouds = smoothstep(0.08, 0.36, cl) * smoothstep(0.02, 0.20, ws.y) * (1. - smoothstep(0.36, 0.50, ws.y));
    skyD *= 1. - 0.50 * clouds;
    skyD *= 0.96 + 0.05 * vnoise(ws * 380.);
    skyD += 0.12 * exp(-abs(ws.y + fN - front) * 32.) * (1. - rSky) * step(0.001, rSky);
    float moonMask = smoothstep(moonR + 0.0011, moonR - 0.0011, md);
    float horizonHide = smoothstep(-0.03, 0.02, ws.y);
    skyD *= cover * (1. - moonMask);
    glaze(col, vec3(0.165, 0.215, 0.30), skyD);

    // moon: the unpainted paper, lit
    float moonOn = smoothstep(0.2, 0.9, night);
    vec2 mq = (ws - moonC) / moonR;
    float maria = smoothstep(0.15, 0.6, fbm(mq * 1.5 + 4.2)) * 0.045 + 0.015 * fbm(mq * 6.);
    vec3 moonCol = vec3(1.0, 0.965, 0.885) * (1. - maria) * (1. - 0.04 * dot(mq, mq));
    float cloudOnMoon = smoothstep(0.16, 0.42, fbm(cq * 1.25 + vec2(5., 0.))) * 0.16;
    col = mix(col, moonCol * (1. - cloudOnMoon), moonMask * moonOn * horizonHide);
    // sky glow around the moon (painted before the mountains so they silhouette against it)
    float gd = max(md - moonR, 0.);
    vec3 skyGlow = vec3(1.0, 0.92, 0.76) * (exp(-gd * 13.) * (0.20 + 0.10 * swell) + exp(-gd * 48.) * (0.14 + 0.06 * swell)) * moonOn * (1. - moonMask) * smoothstep(-0.10, 0.04, moonC.y);
    col = 1. - (1. - col) * (1. - skyGlow);

    // ---------------- birds (f = 0.32), crossing the moon
    {
        vec2 wb = toWorld(p, 0.32);
        float tb = (t - 15.3) / 9.2;
        if (tb > 0. && tb < 1.1) {
            vec2 lead = mix(vec2(0.40, 0.268), vec2(-0.42, 0.200), tb);
            float bd = 0.;
            for (int i = 0; i < 7; i++){
                float fi = float(i);
                // loose 人 formation
                float side = mod(fi, 2.) * 2. - 1.;
                float rank = floor((fi + 1.) / 2.);
                vec2 off = vec2(0.026 * rank, 0.0105 * rank * side) + (hash22(vec2(fi, 3.)) - 0.5) * vec2(0.006, 0.004);
                off.y += 0.0014 * sin(t * 0.9 + fi);
                float flap = sin(t * 6.1 + fi * 1.3 + hash11(fi) * 2.);
                bd = max(bd, bird(wb - lead - off, 0.0108 * (1. - 0.03 * rank), flap));
            }
            glaze(col, vec3(0.11, 0.12, 0.14), bd * 0.9);
        }
    }

    // ---------------- far range (f = 0.42): pale 花青, no texture
    vec2 wf = toWorld(p, 0.42);
    {
        vec3 mc = paper * mix(vec3(1.), vec3(0.74, 0.78, 0.84), night);
        float rv = S(3.3, 7.2, t);
        const float B = -0.07;
        paintPeak(col, wf, vec4(-0.30, 0.028, 0.100, 0.), B, 0.80, vec3(0.50, 0.58, 0.65), 0.55, mc, 0.2, 0., rv, 11.);
        paintPeak(col, wf, vec4( 0.31, 0.040, 0.095, 0.), B, 0.80, vec3(0.50, 0.58, 0.65), 0.55, mc, 0.2, 0., rv, 12.);
        paintPeak(col, wf, vec4(-0.10, 0.058, 0.085, 0.), B, 0.80, vec3(0.50, 0.58, 0.65), 0.60, mc, 0.2, 0., rv, 13.);
        paintPeak(col, wf, vec4( 0.10, 0.066, 0.070, 0.), B, 0.80, vec3(0.50, 0.58, 0.65), 0.62, mc, 0.2, 0., rv, 14.);
    }

    // ---------------- mid range (f = 0.62): ink with 披麻皴
    vec2 wm = toWorld(p, 0.62);
    {
        vec3 mc = paper * mix(vec3(1.), vec3(0.80, 0.84, 0.89), night);
        vec3 ink = mix(vec3(0.23, 0.26, 0.30), vec3(0.17, 0.20, 0.24), night);
        float rv = S(3.0, 6.4, t);
        const float B = -0.118;
        paintPeak(col, wm, vec4(-0.27, 0.030, 0.080, 0.), B, 0.72, ink, 0.70, mc, 0.8, 0.5, rv, 21.);
        paintPeak(col, wm, vec4(-0.06, -0.050, 0.090, 0.), B, 0.72, ink, 0.62, mc, 0.8, 0.5, rv, 22.);
        paintPeak(col, wm, vec4( 0.33, 0.020, 0.070, 0.), B, 0.72, ink, 0.70, mc, 0.8, 0.5, rv, 23.);
        paintPeak(col, wm, vec4( 0.19, 0.150, 0.062, 0.), B, 0.62, ink, 0.88, mc, 1.0, 0.7, rv, 24.);
        paintPeak(col, wm, vec4( 0.06, 0.012, 0.055, 0.), B, 0.68, ink, 0.78, mc, 1.0, 0.6, rv, 26.);
        paintPeak(col, wm, vec4( 0.28, 0.060, 0.045, 0.), B, 0.68, ink, 0.82, mc, 1.0, 0.7, rv, 25.);
        paintPeak(col, wm, vec4(-0.17, -0.030, 0.070, 0.), B, 0.68, ink, 0.78, mc, 1.0, 0.6, rv, 27.);
    }
    // low mist band over the water line
    float mist2 = smoothstep(0.1, 0.6, 0.5 + 0.5 * fbm(vec2(wm.x * 2.6 + t * 0.014, wm.y * 10. + 3.)))
                * gauss(wm.y, -0.112, 0.030);
    col = mix(col, paper * mistTint, mist2 * 0.55);

    // ---------------- water (f = 0.80)
    const float fW = 0.80;
    vec2 ww = toWorld(p, fW);
    const float WL = -0.125;
    float below = smoothstep(WL + 0.003, WL - 0.003, ww.y);
    float depth = max(WL - ww.y, 0.);
    if (below > 0.) {
        // water takes the night tone of the sky, lighter near the horizon
        glaze(col, vec3(0.30, 0.37, 0.45), below * night * (0.18 + 0.40 * smoothstep(0.0, 0.40, depth)));
        // ripple strokes: a few thin broken lines, compressed toward the horizon
        float row = log(depth + 0.015) * 24.;
        float ri = floor(row);
        float rf = fract(row);
        float keepRow = step(0.45, hash11(ri * 1.37));
        float wv = 0.5 + 0.5 * sin(ww.x * (40. + 30. * hash11(ri)) + ri * 2.1 + t * 0.35);
        float thin = exp(-pow((rf - 0.5 - 0.12 * (wv - 0.5)) / 0.045, 2.));
        float seg = smoothstep(0.25, 0.60, gnoise(vec2(ww.x * 7. / (0.25 + depth * 3.) - t * 0.03 * (hash11(ri) - 0.5), ri * 3.1)));
        float line = thin * seg * keepRow;
        glaze(col, vec3(0.26, 0.32, 0.39), line * 0.32 * S(2.0, 7.0, t) * below * (0.35 + 0.65 * smoothstep(0.0, 0.2, depth)));
    }

    float lantern = 0.;
    // moon reflection: column of broken light
    float refLight = 0.;
    {
        vec2 mw = toWorld(toScreen(moonC, fS), fW);
        float dx = ww.x - mw.x;
        float wid = moonR * 0.42 + 0.20 * depth;
        float colm = exp(-pow(dx / wid, 2.));
        float row = log(depth + 0.012) * 34.;
        float dash = smoothstep(0.05, 0.55, gnoise(vec2(dx * 30. / (0.35 + depth * 3.), row - t * 0.55)));
        dash *= smoothstep(-0.25, 0.45, gnoise(vec2(dx * 9. + t * 0.1, row * 0.5 + t * 0.35)));
        float mvis = smoothstep(-0.04, 0.10, moonC.y) * moonOn;
        refLight = below * colm * dash * mvis * (1. - smoothstep(0.02, 0.36, depth)) * 0.85;
    }

    // ---------------- near shore (f = 0.85) with the pavilion
    vec2 wn = toWorld(p, 0.85);
    {
        vec3 mc = paper * mix(vec3(1.), vec3(0.82, 0.86, 0.90), night);
        vec3 ink = vec3(0.10, 0.11, 0.12);
        const float B = -0.365;
        // each guzheng pluck drops one stroke of ink
        paintPeak(col, wn, vec4(-0.33, -0.270, 0.140, 0.85), B, 0.80, ink, 0.86, mc, 1.0, 0.9, S(2.28, 4.08, t), 31.);
        paintPeak(col, wn, vec4(-0.180, -0.284, 0.095, 0.92), B, 0.80, ink, 0.90, mc, 1.0, 0.9, S(0.94, 2.74, t), 32.);
        float pv = pavilion(wn - vec2(-0.200, -0.2865), 0.0125);
        glaze(col, vec3(0.10, 0.10, 0.11), pv * 0.92 * S(2.55, 2.95, t));
        float tr = trees(wn - vec2(0.105, -0.008), t, S(3.30, 5.4, t));
        glaze(col, vec3(0.10, 0.11, 0.11), tr);
        paintPeak(col, wn, vec4(-0.060, -0.322, 0.085, 0.45), B, 0.80, ink, 0.86, mc, 1.0, 0.9, S(1.40, 3.20, t), 33.);
        paintPeak(col, wn, vec4(-0.25, -0.318, 0.150, 0.88), B, 0.80, ink, 0.90, mc, 1.0, 0.9, S(2.74, 4.54, t), 34.);
    }

    // ---------------- boat (f = 0.80)
    {
        float k = clamp((t - 3.5) / 27.0, 0., 1.);
        float bx = mix(-0.37, 0.09, 0.30 * S(0., 1., k) + 0.70 * k);
        vec2 bp = vec2(bx, -0.378 + 0.0012 * sin(t * 1.4));
        const float bs = 0.027;
        float lampOn = S(10.60, 11.4, t);
        vec2 b = boat(ww - bp, bs, t);
        glaze(col, vec3(0.10, 0.105, 0.115), b.x);
        vec2 rp = ww - bp; rp.y = -rp.y - 0.004; rp.x += 0.0025 * gnoise(vec2(rp.y * 300., t));
        vec2 br = boat(rp, bs, t);
        glaze(col, vec3(0.30, 0.34, 0.38), br.x * 0.30 * (1. - smoothstep(0., 0.02, -rp.y)));
        vec2 wq = ww - bp - vec2(-bs * 1.0, -bs * 0.08);
        if (wq.x < 0.) {
            float spread = -wq.x * 0.12;
            float wake = exp(-pow((abs(wq.y) - spread) / 0.0009, 2.)) * exp(wq.x * 16.);
            wake *= 0.6 + 0.4 * gnoise(vec2(wq.x * 200., t));
            glaze(col, vec3(0.3, 0.36, 0.42), wake * 0.35);
        }
        vec2 lpos = bp + vec2(1.07, 0.84) * bs;
        float ld = length(ww - lpos);
        lantern = b.y * lampOn + exp(-ld * 170.) * 0.35 * lampOn + exp(-ld * 45.) * 0.10 * lampOn;
        vec2 lr = ww - vec2(lpos.x, bp.y - (lpos.y - bp.y));
        float lrefl = exp(-pow(lr.x / 0.0028, 2.)) * exp(-pow(lr.y / 0.013, 2.)) * smoothstep(-0.2, 0.5, gnoise(vec2(0.0, lr.y * 900. - t * 2.)));
        lantern += lrefl * 0.45 * lampOn * below;
    }

    // global night wash, lights stay clean
    glaze(col, vec3(0.62, 0.66, 0.72), night * 0.12);

    // ---------------- osmanthus branch (f = 1.20)
    vec3 gold = vec3(0.95, 0.72, 0.30);
    {
        vec2 wbr = toWorld(p, 1.20);
        vec2 br = branch(wbr, t, S(6.5, 12.5, t), S(12.0, 17.2, t));
        glaze(col, vec3(0.085, 0.10, 0.095), br.x);
        col = mix(col, gold, br.y * 0.95);
    }

    // falling osmanthus (f = 1.30)
    float petals = 0.;
    {
        vec2 wp = toWorld(p, 1.30);
        for (int i = 0; i < 14; i++){
            float fi = float(i);
            float t0 = 17.9 + fi * 0.72 + hash11(fi * 3.1) * 0.8;
            float tt = t - t0;
            if (tt < 0. || tt > 11.) continue;
            vec2 st = vec2(mix(-0.26, 0.06, hash11(fi * 7.7)), 0.33 + 0.07 * hash11(fi * 1.9));
            vec2 pos = st + vec2(0.011 * tt + 0.018 * sin(tt * 0.9 + fi), -0.028 * tt - 0.0011 * tt * tt);
            vec2 q = rot(tt * (1.5 + hash11(fi)) + fi) * (wp - pos);
            q.y *= 1.0 + 0.7 * abs(sin(tt * 2. + fi));
            float a = atan(q.y, q.x);
            float r = 0.0024 * (0.72 + 0.28 * abs(cos(2. * a)));
            float m = 1. - smoothstep(r - 0.0005, r + 0.0005, length(q));
            petals = max(petals, m * (1. - smoothstep(7.5, 11., tt)));
        }
    }
    col = mix(col, gold, petals * 0.95);

    // ---------------- lights (screen blend)
    float gdm = max(md - moonR, 0.);
    vec3 atmos = vec3(1.0, 0.90, 0.72) * (exp(-gdm * 9.) * 0.07 + exp(-gdm * 3.) * 0.035) * moonOn;
    vec3 lights = atmos + vec3(1.0, 0.95, 0.84) * refLight + vec3(1.0, 0.60, 0.26) * lantern;
    col = 1. - (1. - col) * (1. - clamp(lights, 0., 1.));

    // ---------------- ending: mist rises from the water, push toward the moon, fade
    float endMist = S(23.5, 29.0, t);
    float em = 0.5 + 0.5 * fbm(vec2(p.x * 2.2 + t * 0.02, p.y * 3.2 - t * 0.035));
    em = smoothstep(0.25, 0.75, em * 0.9 + endMist * 1.25 - (p.y + 0.55) * 1.1);
    em *= endMist * (1. - smoothstep(0.02, 0.20, p.y - (-0.16 + 0.17 * endMist)));
    col = mix(col, paper * mix(vec3(1.), vec3(0.70, 0.74, 0.80), night), em * 0.85);

    float vig = 1. - 0.20 * pow(length(p * vec2(1.3, 0.95)), 2.2);
    col *= vig;
    col = mix(col, vec3(0.040, 0.042, 0.050), S(28.2, 30.0, t));
    col += (hash12(gl_FragCoord.xy + fract(t) * 91.) - 0.5) / 255.;
    fragColor = vec4(clamp(col, 0., 1.), 1.);
}
