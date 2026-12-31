## Extension probe «a new screen»: a stand-in live run (RunLive) with a stand-in service of its own - it sends an
## offer up by the run's one signal (offer_due) and, taken by nobody, lets it pass by.
extends "res://run/run_live.gd"


## The service's ask: `offer` sent up.
func send(offer: Offer) -> void:
	offer_due.emit(offer)
	offer.after_sent()
