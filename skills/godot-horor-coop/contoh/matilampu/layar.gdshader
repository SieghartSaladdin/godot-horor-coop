shader_type canvas_item;
// Pasca-proses layar: dipasang di ColorRect paling bawah pada CanvasLayer, UI digambar di atasnya.

uniform sampler2D layar : hint_screen_texture, repeat_disable, filter_nearest;
global uniform float baris;                      // tinggi gambar semu, diisi Net.terap_gambar
uniform float warna = 40.0;                      // tingkat per kanal
uniform float luka : hint_range(0.0, 1.0) = 0.0;
uniform float sekarat : hint_range(0.0, 1.0) = 0.0;
uniform float kejut : hint_range(0.0, 1.0) = 0.0;    // jumpscare: warna pecah dan satu kilatan

float acak(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float bercak(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(acak(i), acak(i + vec2(1.0, 0.0)), f.x),
			mix(acak(i + vec2(0.0, 1.0)), acak(i + vec2(1.0, 1.0)), f.x), f.y);
}

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x / 2.0 + a.y * a.y * 0.75);
}

float bayer4(vec2 a) {
	return bayer2(0.5 * a) * 0.25 + bayer2(a);
}

void fragment() {
	vec2 grid = vec2(baris * SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, baris);
	vec2 sel = floor(SCREEN_UV * grid);
	vec2 uv = (sel + 0.5) / grid;
	vec2 dari_tengah = uv - 0.5;

	vec2 geser = dari_tengah * (0.022 * luka + 0.006 * sekarat + 0.05 * kejut);
	vec3 c = vec3(
			textureLod(layar, uv + geser, 0.0).r,
			textureLod(layar, uv, 0.0).g,
			textureLod(layar, uv - geser, 0.0).b);

	c *= 1.0 + 0.8 * kejut * kejut * kejut;
	float abu = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(abu * 1.04, abu * 0.97, abu * 0.95), sekarat * 0.75);

	float tepi = dot(dari_tengah, dari_tengah) * 2.0;  // 0 tengah, 1 sudut
	c *= 1.05 - 0.28 * tepi * tepi;
	c += (acak(sel + fract(TIME) * 61.0) - 0.5) * 0.022;

	// Bayer rata-rata 0.5: pembulatan tidak menggeser terang gambar.
	c = floor(clamp(c, 0.0, 1.0) * warna + bayer4(sel) + 0.03125) / warna;

	float darah = max(luka, sekarat * 0.38);
	float pinggir = max(abs(dari_tengah.x), abs(dari_tengah.y)) * 2.0;
	float n = bercak(uv * vec2(9.0, 5.0)) * 0.6 + bercak(uv * vec2(31.0, 18.0)) * 0.4;
	float tutup = smoothstep(1.05 - 0.45 * darah, 1.25 - 0.3 * darah, pinggir + n * 0.35);
	c = mix(c, vec3(0.11, 0.004, 0.012), tutup * min(1.0, darah * 1.4));
	COLOR = vec4(c, 1.0);
}
