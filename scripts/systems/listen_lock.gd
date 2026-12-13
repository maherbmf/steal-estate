# Listen and feel (spec 4.8, high tier): a slow dial with nothing marked on it. It clicks, rumbles
# and flashes while the needle is on the hidden notch; press then. The rules are the dial's.
extends DialLock


func begin(seed_value: int, params: Dictionary) -> void:
	super.begin(seed_value, params)
	kind = "listen"
