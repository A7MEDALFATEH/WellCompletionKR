extends RefCounted

const OIL_RATE_CONSTANT := 0.00708
const WELL_RADIUS_FT := 0.375
const DRAINAGE_RADIUS_FT := 660.0
const PAY_THICKNESS_FT := 25.0
const PERMEABILITY_MD := 100.0
const OIL_VISCOSITY_CP := 0.5
const VOLUME_FACTOR_RB_STB := 1.4
const DRAWDOWN_PSI := 1000.0
const PACKER_THRESHOLD_LBF := 8000.0
const NEWTONS_PER_LBF := 4.448221615

static func hydraulic(internal_psi: float, opposing_psi: float, area_in2: float) -> Dictionary:
	if not _finite_inputs([internal_psi, opposing_psi, area_in2]) or minf(internal_psi, opposing_psi) < 0.0 or area_in2 <= 0.0:
		return {}
	var differential := internal_psi - opposing_psi
	var force := differential * area_in2
	return {
		"differential": differential,
		"force_lbf": force,
		"force_kn": force * NEWTONS_PER_LBF / 1000.0,
		"travel": clampf(force / PACKER_THRESHOLD_LBF, 0.0, 1.0),
		"sealed": force >= PACKER_THRESHOLD_LBF,
	}

static func flow_path(device: int, condition: int, drive: float) -> Dictionary:
	if device not in [0, 1, 2] or condition not in [0, 1, 2] or not is_finite(drive):
		return {}
	var opening := 0.0
	match device:
		0: opening = 1.0 if condition == 0 else 0.0
		1:
			if condition == 2:
				opening = 1.0 if drive > 0.0 else 0.25
			elif drive > 0.0 and condition == 0:
				opening = 1.0
		2: opening = 0.0 if condition == 1 else 1.0
	return {"opening": opening, "direction": signf(drive) * opening, "drive": drive}

static func formation_skin(k_md: float, altered_md: float, skin_ft: float, well_ft: float, drainage_ft: float) -> Dictionary:
	if not _finite_inputs([k_md, altered_md, skin_ft, well_ft, drainage_ft]):
		return {}
	if minf(k_md, altered_md) <= 0.0 or well_ft <= 0.0 or skin_ft < well_ft or drainage_ft <= skin_ft:
		return {}
	var resistance_ratio := k_md / altered_md
	return {"skin": (resistance_ratio - 1.0) * log(skin_ft / well_ft), "resistance_ratio": resistance_ratio}

static func radial_pressure_fraction(radius_ft: float, k_md: float, altered_md: float, skin_ft: float, well_ft: float, drainage_ft: float) -> float:
	var formation := formation_skin(k_md, altered_md, skin_ft, well_ft, drainage_ft)
	if formation.is_empty() or not is_finite(radius_ft) or radius_ft < well_ft or radius_ft > drainage_ft:
		return NAN
	var ratio: float = formation.resistance_ratio
	var near_resistance := ratio * log(skin_ft / well_ft)
	var total_resistance := near_resistance + log(drainage_ft / skin_ft)
	if radius_ft <= skin_ft:
		return ratio * log(radius_ft / well_ft) / total_resistance
	return (near_resistance + log(radius_ft / skin_ft)) / total_resistance

static func perforated_fraction(interval_ft: float, pay_ft: float) -> float:
	if not _finite_inputs([interval_ft, pay_ft]) or pay_ft <= 0.0 or interval_ft <= 0.0 or interval_ft > pay_ft:
		return NAN
	return interval_ft / pay_ft

static func corrected_configuration_skin(chart_skin: float, interval_ft: float, pay_ft: float) -> float:
	var fraction := perforated_fraction(interval_ft, pay_ft)
	if not is_finite(chart_skin) or not is_finite(fraction):
		return NAN
	return chart_skin / fraction

static func efficiency(formation: float, partial: float, configuration: float, drawdown_psi: float = DRAWDOWN_PSI) -> Dictionary:
	if not _finite_inputs([formation, partial, configuration, drawdown_psi]) or drawdown_psi <= 0.0 or partial < 0.0:
		return {}
	var total := formation + partial + configuration
	var ideal_denominator := log(DRAINAGE_RADIUS_FT / WELL_RADIUS_FT)
	var actual_denominator := ideal_denominator + total
	if actual_denominator <= 0.0001:
		return {}
	var productivity := OIL_RATE_CONSTANT * PERMEABILITY_MD * PAY_THICKNESS_FT / (OIL_VISCOSITY_CP * VOLUME_FACTOR_RB_STB)
	var ideal := productivity * drawdown_psi / ideal_denominator
	var actual := productivity * drawdown_psi / actual_denominator
	return {
		"skin": total,
		"ideal": ideal,
		"actual": actual,
		"efficiency": actual / ideal,
		"skin_pressure": actual * total / productivity,
	}

static func _finite_inputs(values: Array) -> bool:
	for value in values:
		if not is_finite(value):
			return false
	return true
