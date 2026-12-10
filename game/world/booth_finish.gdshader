shader_type canvas_item;
render_mode unshaded;

uniform int day = 0;
uniform vec4 vinyl : source_color;
uniform vec4 tabletop : source_color;
uniform vec4 trim : source_color;

// Source-pixel bounds from the original diner background. The upper, middle,
// and lower tables have different front edges, even where they share a finish.
const vec4 booths[7] = {
	vec4(27.0, 201.0, 221.0, 135.0), vec4(305.0, 201.0, 219.0, 135.0),
	vec4(850.0, 201.0, 213.0, 135.0), vec4(1127.0, 201.0, 220.0, 135.0),
	vec4(27.0, 398.0, 221.0, 144.0), vec4(1124.0, 397.0, 222.0, 145.0),
	vec4(27.0, 615.0, 221.0, 129.0)
};
const vec4 tables[7] = {
	vec4(92.0, 209.0, 90.0, 91.0), vec4(367.0, 209.0, 97.0, 91.0),
	vec4(907.0, 209.0, 90.0, 91.0), vec4(1194.0, 209.0, 89.0, 91.0),
	vec4(92.0, 414.0, 90.0, 93.0), vec4(1194.0, 414.0, 89.0, 93.0),
	vec4(92.0, 627.0, 90.0, 81.0)
};
const vec3 chair_rows[3] = {
	vec3(237.0, 316.0, 334.0), vec3(432.0, 523.0, 540.0), vec3(650.0, 727.0, 743.0)
};

varying vec4 tint;

bool inside(vec2 p, vec4 bounds) {
	return all(greaterThanEqual(p, bounds.xy)) && all(lessThan(p, bounds.xy + bounds.zw));
}

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 source = texture(TEXTURE, UV);
	vec3 rgb = source.rgb;
	vec2 pixel = floor(UV / TEXTURE_PIXEL_SIZE);
	int index = -1;
	for (int i = 0; i < 7; i++) {
		if (inside(pixel, booths[i])) {
			index = i;
		}
	}
	if (index < 0) {
		discard;
	}
	vec4 booth = booths[index];
	vec4 table = tables[index];
	vec3 rows = chair_rows[index < 4 ? 0 : (index < 6 ? 1 : 2)];
	vec2 local = pixel - table.xy;
	float table_end = table.y + table.w;
	float center = table.x + table.z * 0.5;
	float from_center = abs(pixel.x - center);
	bool top = inside(pixel, table);
	bool left = pixel.x < table.x;
	bool right = pixel.x >= table.x + table.z;
	float outer = left ? pixel.x - booth.x : booth.x + booth.z - pixel.x;
	bool seat = (left || right) && pixel.y < rows.y && (outer < 23.0 || pixel.y >= rows.x);
	bool feet = (left || right) && pixel.y >= rows.y && pixel.y < rows.z &&
		((outer >= 4.0 && outer <= 24.0) || (outer >= 43.0 && outer <= 62.0));
	bool pedestal = pixel.y >= table_end && pixel.y < table_end + 28.0 &&
		from_center < (pixel.y < table_end + 9.0 ? 12.0 : 18.0);
	bool outline = rgb.r < 0.26 && rgb.g < 0.22 && rgb.r >= rgb.b;
	bool cushion = seat && rgb.r - rgb.g > 0.105 && rgb.r - rgb.b > 0.085 && rgb.r > 0.25;
	bool laminate = top && rgb.r > 0.60 && rgb.g > 0.43 && rgb.r - rgb.b > 0.035;
	float alpha = source.a;
	if (laminate) {
		float shade = clamp(rgb.g / 0.92, 0.38, 1.10);
		rgb = tabletop.rgb * shade;
		if (day == 1 && index % 2 == 0 &&
				local.x >= 28.0 && local.x < 59.0 && local.y >= 20.0 && local.y < 59.0) {
			vec2 cloth = local - vec2(28.0, 20.0);
			bool edge = cloth.x < 2.0 || cloth.x >= 29.0 || cloth.y < 2.0 || cloth.y >= 37.0;
			float check = mod(floor(cloth.x / 5.0) + floor(cloth.y / 5.0), 2.0);
			vec3 weave = mix(vec3(0.93, 0.81, 0.68), vec3(0.70, 0.41, 0.37), check);
			rgb = edge ? vec3(0.66, 0.44, 0.39) : weave;
		}
		if ((day == 3 || day == 4) && local.y < table.w - 14.0) {
			float grain = step(0.92, fract(local.y * 0.137 + floor(local.x / 31.0) * 0.283));
			rgb *= 1.0 - grain * 0.07;
		}
		if (day == 4 && (index == 1 || index == 2)) {
			float pool = length((local - vec2(64.0, 33.0)) / vec2(24.0, 21.0));
			float warmth = (1.0 - step(1.0, pool)) * 0.09
				+ (1.0 - step(0.73, pool)) * 0.10 + (1.0 - step(0.44, pool)) * 0.12;
			rgb *= vec3(1.0 + warmth, 1.0 + warmth * 0.55, 1.0 + warmth * 0.15);
		}
		// Tint only the existing inset highlight, leaving the original apron below it.
		bool front_highlight = local.y > table.w - 27.0 && local.y < table.w - 12.0 && source.g > 0.94;
		if (front_highlight && (day == 2 || day == 4)) {
			rgb = mix(rgb, trim.rgb, 0.62);
		}
		if (day == 5 && front_highlight && local.x >= 16.0 && local.x < 42.0) {
			rgb = mix(rgb, vec3(0.74, 0.79, 0.82), 0.46);
		}
	} else if (cushion) {
		float shade = clamp(source.r / 0.87, 0.25, 1.17);
		if (day == 4 && pixel.y > rows.y - 12.0) {
			shade *= 0.78;
		}
		rgb = vinyl.rgb * shade;
		if (day == 4 && outer < 23.0) {
			rgb = vec3(0.45, 0.21, 0.34) * shade;
		}
		if (day == 5 && outer >= 23.0 && pixel.y == rows.y - 15.0 && mod(pixel.x, 6.0) < 3.0) {
			rgb = mix(rgb, vec3(0.91, 0.46, 0.48), 0.44);
		}
		if (day == 5 && index == 2 && left && outer < 16.0 && pixel.y < 245.0) {
			rgb = mix(rgb, vec3(0.98, 0.36, 0.53), 0.12);
		}
		if (day == 2 && pixel.y == rows.y - 14.0 && mod(pixel.x, 5.0) < 2.0) {
			rgb = mix(rgb, vec3(0.77, 0.61, 0.37), 0.30);
		}
		if (day == 4 && pixel.y == rows.y - 16.0) {
			rgb = mix(rgb, vec3(0.72, 0.46, 0.54), 0.52);
		}
	} else if (top || (outline && (seat || feet || pedestal)) ||
			(pedestal && rgb.r > rgb.b + 0.032 && rgb.r > rgb.g + 0.016) ||
			(feet && rgb.r > rgb.g + 0.09)) {
		// Keep the original outlines and wood on the pedestal and chair legs.
	} else if (pixel.y >= rows.y - 4.0 && (from_center < 23.0 || left || right)) {
		// Retain contact shading, but composite it into the new floor without the old floor's hue.
		float tone = dot(rgb, vec3(0.299, 0.587, 0.114));
		alpha *= (1.0 - smoothstep(0.13, 0.29, tone)) * 0.48;
		rgb = vec3(0.12, 0.10, 0.12);
	} else {
		discard;
	}
	COLOR = vec4(rgb, alpha) * tint;
}
