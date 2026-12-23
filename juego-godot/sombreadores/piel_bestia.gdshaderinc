// Piel de la bestia dibujada en 3D con "pixeles" sólidos: manchas, venas, hueso y luz a escalones.
uniform float grietas = 0.0;
uniform float destello = 0.0;
uniform vec3 aura = vec3(0.0);
varying vec3 reposo;
varying float clase;
varying float oscuro;
float azar3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float ruido3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(azar3(i), azar3(i + vec3(1,0,0)), f.x), mix(azar3(i + vec3(0,1,0)), azar3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(azar3(i + vec3(0,0,1)), azar3(i + vec3(1,0,1)), f.x), mix(azar3(i + vec3(0,1,1)), azar3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
vec3 color_piel(out vec3 brillo) {
	vec3 px = floor(reposo * 26.0 + 0.001) / 26.0;
	float a = ruido3(px * 3.4), b = ruido3(px * 9.0 + 7.0), v = abs(ruido3(px * 4.3 + 20.0) - 0.5), t = a * 0.65 + b * 0.35;
	vec3 c = t > 0.6 ? vec3(0.90, 0.83, 0.77) : t > 0.44 ? vec3(0.80, 0.71, 0.68) : t > 0.3 ? vec3(0.68, 0.57, 0.58) : vec3(0.55, 0.43, 0.49);
	if (v < 0.02) c = vec3(0.52, 0.34, 0.42);
	if (clase > 0.5) c = t > 0.55 ? vec3(0.93, 0.86, 0.70) : t > 0.38 ? vec3(0.76, 0.66, 0.50) : vec3(0.55, 0.44, 0.35);
	if (clase > 1.5) c = b > 0.5 ? vec3(0.42, 0.07, 0.10) : vec3(0.27, 0.04, 0.08);
	c = c * c;
	if (clase < 0.5) {
		vec3 lomo = t > 0.5 ? vec3(0.36, 0.30, 0.40) : t > 0.36 ? vec3(0.27, 0.21, 0.32) : vec3(0.19, 0.14, 0.25);
		float d = oscuro + (b - 0.5) * 0.5;
		if (d > 0.5) c = lomo * lomo; else if (d > 0.36) c *= 0.55;
	}
	float g = abs(ruido3(px * 2.6 + 50.0) - 0.5);
	brillo = g < grietas * 0.055 ? vec3(1.5, 0.5, 0.08) * (0.75 + 0.25 * sin(TIME * 7.0 + px.z * 5.0)) : vec3(0.0);
	return c;
}
