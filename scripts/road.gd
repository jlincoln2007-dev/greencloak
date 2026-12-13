extends RefCounted
## Shared geometry for the painted woodland road.
##
## The ground, path, and props all treat the road as the same curve. Levels can
## use this to keep wide props — especially brick walls — out of the roadway.

const PATH_POINTS := [
	Vector2(-80, 330), Vector2(160, 318), Vector2(420, 352), Vector2(700, 328),
	Vector2(980, 362), Vector2(1240, 338), Vector2(1520, 386),
]

## The outer edge of the painted shoulder, relative to the base half-width.
const SHOULDER_SCALE := 1.14
const MIN_MARGIN := 6.0


static func point(t: float) -> Vector2:
	var n := PATH_POINTS.size() - 1
	var f := clampf(t, 0.0, 1.0) * n
	var i := mini(int(f), n - 1)
	return PATH_POINTS[i].lerp(PATH_POINTS[i + 1], f - i)


static func tangent(t: float) -> Vector2:
	return (point(minf(1.0, t + 0.002)) - point(maxf(0.0, t - 0.002))).normalized()


## Base half-width of the painted road before the shoulder flare.
static func base_half_width(t: float) -> float:
	return 30.0 + sin(t * 17.0) * 6.0 + sin(t * 41.0 + 1.3) * 3.0


## Half-width of the visible shoulder, which is what props must clear.
static func outer_half_width(t: float) -> float:
	return base_half_width(t) * SHOULDER_SCALE


## How far a rotated rectangle reaches along a direction from its centre.
static func support_along(size: Vector2, rot: float, normal: Vector2) -> float:
	var right := Vector2(cos(rot), sin(rot))
	var down := Vector2(-sin(rot), cos(rot))
	return absf(right.dot(normal)) * size.x * 0.5 + absf(down.dot(normal)) * size.y * 0.5


## Nearest point on the road, used for clearance checks and placement nudges.
static func nearest(p: Vector2, samples: int = 320) -> Dictionary:
	var best := INF
	var best_t := 0.0
	for i in samples + 1:
		var t := float(i) / float(samples)
		var q := point(t)
		var d := p.distance_squared_to(q)
		if d < best:
			best = d
			best_t = t
	return {
		"point": point(best_t),
		"t": best_t,
		"distance": sqrt(best),
		"tangent": tangent(best_t),
	}


static func distance_to(p: Vector2) -> float:
	return nearest(p, 64).distance


static func is_clear(
	pos: Vector2, size: Vector2, rot: float, margin: float = MIN_MARGIN
) -> bool:
	var info := nearest(pos)
	var normal := tangent(info.t).orthogonal()
	var required: float = outer_half_width(info.t) + support_along(size, rot, normal) + margin
	return info.distance >= required


## Push a prop away from the road until its whole footprint clears the shoulder.
## The direction is the side the prop is already on, so prop layouts keep their
## intended north/south placement.
static func keep_clear(
	pos: Vector2, size: Vector2, rot: float, margin: float = MIN_MARGIN
) -> Vector2:
	var p := pos
	for attempt in 4:
		var info := nearest(p)
		var normal := tangent(info.t).orthogonal()
		var required: float = (
			outer_half_width(info.t) + support_along(size, rot, normal) + margin
		)
		if info.distance >= required:
			break
		var dir: Vector2 = p - (info.point as Vector2)
		if dir.length_squared() < 0.000001:
			dir = normal
		p = (info.point as Vector2) + dir.normalized() * (required + 0.5)
	return p
