# IMA ADPCM, 4 bits a sample: at 8 kHz mono that is 4 KB a second. A packet carries its own
# starting state (predictor, step index), so a lost packet does not spoil the next one.
extends RefCounted

const STEPS: Array[int] = [7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37,
		41, 45, 50, 55, 60, 66, 73, 80, 88, 97, 107, 118, 130, 143, 157, 173, 190, 209, 230,
		253, 279, 307, 337, 371, 408, 449, 494, 544, 598, 658, 724, 796, 876, 963, 1060, 1166,
		1282, 1411, 1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428,
		4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899, 15289,
		16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767]
const MOVES: Array[int] = [-1, -1, -1, -1, 2, 4, 6, 8]
const HEADER: int = 3


## An even number of samples from -1 to 1. state is [predictor, index] and is carried on.
static func encode(samples: PackedFloat32Array, state: Array[int]) -> PackedByteArray:
	var out: PackedByteArray = PackedByteArray()
	out.resize(HEADER + samples.size() / 2)
	out.encode_s16(0, state[0])
	out[2] = state[1]
	for i: int in samples.size() / 2 * 2:
		var step: int = STEPS[state[1]]
		var diff: int = clampi(roundi(samples[i] * 32767.0), -32768, 32767) - state[0]
		var code: int = mini(absi(diff) * 4 / step, 7) | (8 if diff < 0 else 0)
		_advance(state, code)
		out[HEADER + i / 2] |= code << (4 * (i % 2))
	return out


static func decode(data: PackedByteArray) -> PackedFloat32Array:
	var samples: PackedFloat32Array = PackedFloat32Array()
	if data.size() <= HEADER:
		return samples
	var state: Array[int] = [data.decode_s16(0), mini(data[2], STEPS.size() - 1)]
	samples.resize((data.size() - HEADER) * 2)
	for i: int in samples.size():
		_advance(state, (data[HEADER + i / 2] >> (4 * (i % 2))) & 15)
		samples[i] = state[0] / 32768.0
	return samples


static func _advance(state: Array[int], code: int) -> void:
	var step: int = STEPS[state[1]]
	var change: int = (step * (code & 7)) / 4 + step / 8
	state[0] = clampi(state[0] + (-change if code & 8 else change), -32768, 32767)
	state[1] = clampi(state[1] + MOVES[code & 7], 0, STEPS.size() - 1)
