extends Node
## Open orders, points and shift timer (#30).
## Points: +10 for every order served, -10 for every order that runs out of patience. A drink
## nobody ordered costs nothing (it's just wasted). Points can go below 0. The shift always
## runs to the end of the timer; stars (50 / 150 / 250 points) show how well the café did.
## Orders come from customers (#27) via add_order().
signal order_added(order)
signal order_completed(customer)
signal order_expired(customer)
signal points_changed(value: int, delta: int)
signal shift_ended()

const SERVED_POINTS := 10
const MISSED_POINTS := -10
const STAR_POINTS := [50, 150, 250] # 1, 2 and 3 stars

var orders: Array = []   # each: {recipe, patience, left, customer, cold}
var points := 0
var shift_length := 180.0
var time_left := 180.0
var served := 0
var paused := false      # emergency meetings (#22) set this to freeze everything
var running := false

## How many stars (0-3) a points total earns.
static func stars_for(total: int) -> int:
	var n := 0
	for at in STAR_POINTS:
		if total >= at:
			n += 1
	return n

func start_shift(length: float = 180.0) -> void:
	orders.clear()
	shift_length = length
	time_left = length
	points = 0
	served = 0
	paused = false
	running = true
	points_changed.emit(points, 0)

func set_paused(value: bool) -> void:
	paused = value

## Customers (customer_manager.gd) still order the generic "drink" until there is a menu;
## the order manager turns that into a random item from `menu` (recipe names).
var menu: Array = []

func add_order(recipe, patience_seconds: float, customer = null) -> void:
	if str(recipe) == "drink" and not menu.is_empty():
		recipe = menu.pick_random()
		# Give the customer (customer.gd `recipe`) the real drink, so the pickup matches the ticket.
		if customer != null and "recipe" in customer:
			customer.recipe = recipe
	# real menu drinks come out hot or iced at random; the drink served must match
	var cold: bool = menu.has(str(recipe)) and randf() < 0.5
	var order := {"recipe": recipe, "patience": patience_seconds, "left": patience_seconds, "customer": customer, "cold": cold}
	orders.append(order)
	order_added.emit(order)

## Orders carry the recipe NAME (customers order by name, see customer_manager.gd).
## Returns true if the drink matched an open order (oldest matching first).
func serve(drink_recipe: Resource, cold := false) -> bool:
	return not serve_order(drink_recipe, cold).is_empty()

## Same as serve(), but returns the order it filled ({recipe, patience, left, customer}),
## or {} if nobody ordered that drink. main.gd uses the customer to know who picks it up.
func serve_order(drink_recipe: Resource, cold := false) -> Dictionary:
	for order in orders:
		if str(order["recipe"]) == drink_recipe.display_name and bool(order.get("cold", false)) == cold:
			orders.erase(order)
			served += 1
			add_points(SERVED_POINTS)
			order_completed.emit(order["customer"])
			return order
	return {} # nobody ordered it: no points either way

func add_points(amount: int) -> void:
	points += amount
	points_changed.emit(points, amount)

func _process(delta: float) -> void:
	if not running or paused:
		return
	time_left -= delta
	for order in orders.duplicate():
		order["left"] -= delta
		if order["left"] <= 0.0:
			orders.erase(order)
			add_points(MISSED_POINTS)
			order_expired.emit(order["customer"])
	if running and time_left <= 0.0:
		running = false
		shift_ended.emit()
