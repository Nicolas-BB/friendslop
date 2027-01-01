class_name TripScreen
extends LoadingScreen
## The loading screen of a trip: shows the car on its way while the place loads (VG4-A).

## In seconds. Enough for the car to start, leave and drive a little.
const MIN_TRIP_TIME := 4.0

@onready var _view: SubViewport = $View
@onready var _stage: TripStage = $View/TripStage


func _ready() -> void:
	_min_time = MIN_TRIP_TIME
	super()
	_fit_view()
	get_viewport().size_changed.connect(_fit_view)
	var destination := Session.travel.place
	var is_going := destination == Travel.Place.NEIGHBORHOOD
	_stage.leave(Travel.Place.AGENCY if is_going else Travel.Place.NEIGHBORHOOD, destination)


func _finish() -> void:
	_doing.text = "Chegando…"
	_stage.arrive()
	await _stage.arrived


## The picture has as many pixels as the window.
func _fit_view() -> void:
	_view.size = get_tree().root.size
