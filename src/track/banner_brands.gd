class_name BannerBrands
extends RefCounted
## Trackside banner sponsors: fictional brands only (parodies like the car makers, D-013), half
## international and half Portuguese, each with its own colours, emblem and slogan. The order is the
## layout of assets/env/banners.png (tools/generate_banners.gd): COLUMNS per row, one ROW_H strip each.

const COLUMNS := 2
const ROWS := 16
const CELL := Vector2i(512, 64)

## [name, slogan, background, text colour, emblem]
const BRANDS := [
	["VELOX OIL", "PURE SPEED IN EVERY DROP", Color(0.62, 0.1, 0.1), Color(0.97, 0.95, 0.9), "drop"],
	["KESTREL TYRES", "GRIP THE IMPOSSIBLE", Color(0.07, 0.07, 0.09), Color(0.95, 0.78, 0.18), "ring"],
	["NOVA FUEL", "FUEL THE FUTURE", Color(0.1, 0.2, 0.48), Color(0.97, 0.95, 0.9), "star"],
	["ZENITH BRAKES", "STOP ON A COIN", Color(0.92, 0.92, 0.9), Color(0.65, 0.1, 0.08), "chevron"],
	["RAPIDA", "FASTER THAN YESTERDAY", Color(0.95, 0.75, 0.12), Color(0.08, 0.08, 0.08), "bolt"],
	["SUNRISE COLA", "TASTE THE MORNING", Color(0.78, 0.3, 0.08), Color(0.97, 0.95, 0.9), "sun"],
	["ORBITAL SPARK", "IGNITION, PERFECTED", Color(0.1, 0.36, 0.24), Color(0.97, 0.95, 0.9), "bolt"],
	["DXP EXPRESS", "DELIVERED. DONE.", Color(0.98, 0.82, 0.1), Color(0.78, 0.06, 0.06), "chevron"],
	["MERIDIAN BANK", "YOUR MONEY, GOING PLACES", Color(0.06, 0.24, 0.55), Color(0.97, 0.95, 0.9), "diamond"],
	["AERIS AIRWAYS", "THE SKY IS OURS", Color(0.92, 0.94, 0.97), Color(0.08, 0.28, 0.6), "wave"],
	["HELIX TIME", "PRECISION TO THE 1/1000", Color(0.12, 0.12, 0.14), Color(0.85, 0.72, 0.4), "ring"],
	["PULSE ENERGY", "UNLOCK THE NEXT LAP", Color(0.35, 0.8, 0.1), Color(0.05, 0.05, 0.05), "bolt"],
	["TORQ TOOLS", "BUILT FOR THE PIT", Color(0.85, 0.3, 0.05), Color(0.08, 0.08, 0.08), "triangle"],
	["CIRRUS PHONE", "ALWAYS ON THE LINE", Color(0.25, 0.25, 0.3), Color(0.55, 0.85, 1.0), "wave"],
	["APEX MOTOR OIL", "LIVE AT THE LIMIT", Color(0.08, 0.08, 0.08), Color(0.95, 0.2, 0.15), "triangle"],
	["GLACIER WATER", "COLD. CLEAR. CLEAN.", Color(0.55, 0.8, 0.95), Color(0.04, 0.2, 0.45), "drop"],
	["SAGRAS", "SABE A VITÓRIA", Color(0.75, 0.08, 0.1), Color(0.98, 0.92, 0.6), "crown"],
	["SUPER BOCA", "ABRE A BOCA!", Color(0.85, 0.12, 0.1), Color(0.98, 0.95, 0.9), "bars"],
	["DELTO CAFÉS", "BICA A TODA A HORA", Color(0.22, 0.12, 0.08), Color(0.95, 0.78, 0.4), "cup"],
	["GULP", "ENCHE O DEPÓSITO", Color(0.95, 0.45, 0.08), Color(0.98, 0.97, 0.94), "drop"],
	["CAIXA GERALDA", "O SEU BANCO DE SEMPRE", Color(0.05, 0.3, 0.55), Color(0.98, 0.97, 0.94), "diamond"],
	["TAPA AIR", "VOE COMO EM CASA", Color(0.08, 0.45, 0.3), Color(0.95, 0.2, 0.15), "wave"],
	["CTC CORREIOS", "A CARTA CHEGA. UMA ERA.", Color(0.85, 0.08, 0.1), Color(0.98, 0.97, 0.94), "star"],
	["SUMOLA", "A LARANJA QUE RI", Color(0.98, 0.55, 0.05), Color(0.12, 0.3, 0.1), "sun"],
	["PINGO DOSE", "DOSE CERTA, PREÇO CERTO", Color(0.15, 0.5, 0.15), Color(0.98, 0.95, 0.4), "heart"],
	["CONTINENTO", "TUDO, TODOS OS DIAS", Color(0.85, 0.1, 0.12), Color(0.98, 0.97, 0.94), "leaf"],
	["MILÉNIO BPC", "AQUI CONTA CONSIGO", Color(0.45, 0.05, 0.3), Color(0.98, 0.97, 0.94), "ring"],
	["COMPALO", "FRUTA A SÉRIO", Color(0.98, 0.9, 0.3), Color(0.6, 0.1, 0.1), "leaf"],
	["ÁGUA LUSA", "DA SERRA PARA SI", Color(0.2, 0.55, 0.85), Color(0.98, 0.97, 0.94), "drop"],
	["SARDINHA REAL", "O MAR NUMA LATA", Color(0.1, 0.3, 0.5), Color(0.95, 0.8, 0.3), "fish"],
	["GALO DE OURO", "CANTA A QUALIDADE", Color(0.15, 0.12, 0.1), Color(0.95, 0.75, 0.2), "crown"],
	["WURTEN", "NÃO PAGUE MAIS", Color(0.8, 0.05, 0.08), Color(0.98, 0.97, 0.94), "chevron"],
]


## UV rectangle (0..1) of brand k's banner in the atlas.
static func uv_rect(k: int) -> Rect2:
	var col := k % COLUMNS
	var row := k / COLUMNS
	return Rect2(float(col) / COLUMNS, float(row) / ROWS, 1.0 / COLUMNS, 1.0 / ROWS)
