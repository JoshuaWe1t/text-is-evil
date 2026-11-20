class_name NumberFormatter

const SUFFIXES: Array[String] = ["", "K", "M", "B", "T"]
const SCIENTIFIC_THRESHOLD: float = 1e15


static func format(value: float, max_decimals: int = 2) -> String:
	if is_nan(value) or is_inf(value):
		return "INF"

	var sign_prefix: String = "-" if value < 0.0 else ""
	var abs_val: float = absf(value)

	if abs_val < 1000.0:
		return "%s%d" % [sign_prefix, int(abs_val)]

	# Научная нотация для чисел от 1e15 и выше (например, 1.2e15)
	if abs_val >= SCIENTIFIC_THRESHOLD:
		var exponent: int = int(floor(log(abs_val) / log(10.0)))
		var mantissa: float = abs_val / pow(10.0, exponent)
		
		# Защита от погрешности float (чтобы 1e15 не превращалось в 10e14)
		if mantissa >= 10.0:
			mantissa /= 10.0
			exponent += 1
			
		return "%s%se%d" % [sign_prefix, _format_decimal(mantissa, max_decimals), exponent]

	# Сокращения с суффиксами (K, M, B, T)
	var tier: int = int(floor(log(abs_val) / log(1000.0)))
	tier = mini(tier, SUFFIXES.size() - 1)
	var scaled: float = abs_val / pow(1000.0, tier)

	# Защита от погрешности float (чтобы 1 000 000 не стал 1000K)
	if scaled >= 1000.0 and tier < SUFFIXES.size() - 1:
		scaled /= 1000.0
		tier += 1

	return "%s%s%s" % [sign_prefix, _format_decimal(scaled, max_decimals), SUFFIXES[tier]]


static func _format_decimal(value: float, max_decimals: int) -> String:
	var factor: float = pow(10.0, max_decimals)
	# Отбрасываем лишние знаки через floor, а не round:
	# 999 999 покажется как 999.99K, а не как 1M (иначе игрок не поймет, почему не хватает на апгрейд за 1M)
	var truncated: float = floor(value * factor) / factor
	var text: String = ("%." + str(max_decimals) + "f") % truncated
	
	if "." in text:
		text = text.rstrip("0").rstrip(".")
	return text
