extends TestCase
## Figures au bord des tremplins. Les tours complets de chaque circuit sont dans test_circuits.


func test_leap_allows_a_trick() -> void:
	var track := RibbonBuilder.new(Vector3.ZERO)
	var road := RibbonBuilder.Style.new()
	var ramp := RibbonBuilder.Style.new()
	ramp.trick = true
	track.straight("Élan", road, 100.0)
	track.leap("Tremplin", ramp, 30.0, 4.0, 14.0)
	track.straight("Retombée", road, 120.0)
	check_near(track.at("Retombée", 0.0).origin.y, 0.0, 0.01, "la route reprend au niveau de départ")
	check_near(track.at("Retombée", 0.0).origin.z, -144.0, 0.01, "après le vide")
	var parent := Node3D.new()
	add_child(parent)
	track.build(parent)
	var kart := add_kart(Transform3D(Basis.IDENTITY, Vector3(0, 0.1, -20.0)))
	var done := [0]
	kart.trick_performed.connect(func() -> void: done[0] += 1)
	controls(kart).throttle = 1.0
	kart.velocity = Vector3.FORWARD * kart.stats.max_speed
	while kart.global_position.z > -129.0:
		await ticks(1)
	controls(kart).drift = true
	await seconds(0.3)
	controls(kart).drift = false
	await seconds(1.5)
	check(done[0] == 1, "figure réussie au bord du tremplin")
	check(kart.global_position.y < 1.0 and kart.global_position.z < -144.0, "retombe sur la route")
