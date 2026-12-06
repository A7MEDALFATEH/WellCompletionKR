extends RefCounted

const CONFIGURATION_CURVES := {
	1: [[0.0, 12.4], [2.0, 5.76], [5.0, 3.69], [8.0, 2.72], [10.0, 2.32], [12.0, 1.94], [15.0, 1.54], [20.0, 1.03], [25.0, 0.685], [29.0, 0.438]],
	2: [[0.0, 7.63], [2.0, 3.60], [5.0, 1.98], [8.0, 1.40], [10.0, 1.15], [12.0, 0.93], [15.0, 0.653], [20.0, 0.366], [24.0, 0.178]],
	4: [[0.0, 4.25], [2.0, 2.28], [5.0, 1.25], [8.0, 0.81], [10.0, 0.62], [12.0, 0.455], [14.0, 0.289], [15.0, 0.173]],
}
const PARTIAL_CURVES := {
	20: [[0.1, 8.593], [0.15, 6.616], [0.2, 5.172], [0.25, 4.168], [0.3, 3.384], [0.35, 2.768], [0.4, 2.282], [0.45, 1.881], [0.5, 1.539], [0.55, 1.24], [0.6, 0.991], [0.65, 0.787], [0.7, 0.61], [0.75, 0.456], [0.8, 0.313]],
	50: [[0.1, 14.825], [0.15, 11.074], [0.2, 8.527], [0.25, 6.666], [0.3, 5.331], [0.35, 4.328], [0.4, 3.567], [0.45, 2.941], [0.5, 2.406], [0.55, 1.968], [0.6, 1.573], [0.65, 1.249], [0.7, 0.969], [0.75, 0.724], [0.8, 0.486]],
	100: [[0.1, 20.071], [0.15, 14.436], [0.2, 11.031], [0.25, 8.689], [0.3, 6.896], [0.35, 5.599], [0.4, 4.581], [0.45, 3.747], [0.5, 3.089], [0.55, 2.489], [0.6, 1.99], [0.65, 1.579], [0.7, 1.235], [0.75, 0.929], [0.8, 0.663]],
	200: [[0.1, 25.966], [0.15, 18.395], [0.2, 13.846], [0.25, 10.824], [0.3, 8.59], [0.35, 6.87], [0.4, 5.535], [0.45, 4.563], [0.5, 3.705], [0.55, 3.007], [0.6, 2.387], [0.65, 1.909], [0.7, 1.503], [0.75, 1.166], [0.8, 0.852]],
}
const CONFIGURATION_EXAMPLE_READING := 4.25

## Digitized Figure 1-42 from the supplied 135-page PDF, pp. 106 and 131.
## The horizontal axis is linear and the positive vertical axis is logarithmic.
## Only the positive one-sided branch is included. Approximate reading bounds
## are ±15% away from steep termini. Out-of-domain queries return NAN.
static func configuration_skin(contacts: int, length_inches: float) -> float:
	var curve: Array = CONFIGURATION_CURVES.get(contacts, [])
	return curve_value(curve, length_inches)

## Interpolate along the linear b and logarithmic S_pp axes of Figure 1-40.
## Interpolation between the labeled ratio curves is also logarithmic in h_t/r_w.
static func partial_skin(fraction: float, ratio: float) -> float:
	if not is_finite(ratio) or ratio <= 0.0:
		return NAN
	var keys := PARTIAL_CURVES.keys()
	keys.sort()
	if ratio < keys[0] or ratio > keys[-1]:
		return NAN
	for index in range(keys.size()):
		var key: int = keys[index]
		if is_equal_approx(ratio, key):
			return curve_value(PARTIAL_CURVES[key], fraction)
		if index > 0 and ratio < key:
			var lower_key: int = keys[index - 1]
			var lower := curve_value(PARTIAL_CURVES[lower_key], fraction)
			var upper := curve_value(PARTIAL_CURVES[key], fraction)
			if is_finite(lower) and is_finite(upper):
				return exp(lerpf(log(lower), log(upper), inverse_lerp(log(lower_key), log(key), log(ratio))))
			return NAN
	return NAN

static func curve_value(points: Array, input: float) -> float:
	if points.is_empty() or not is_finite(input) or input < points[0][0] or input > points[-1][0]:
		return NAN
	for index in range(1, points.size()):
		var end: Array = points[index]
		if input <= end[0]:
			var start: Array = points[index - 1]
			var fraction := inverse_lerp(start[0], end[0], input)
			return exp(lerpf(log(start[1]), log(end[1]), fraction))
	return NAN
