extends Node3D
## Angel Valley signature district: supertall skyline, coastal boulevard,
## beach promenade, lighthouse, rooftop helipads and dense mobile-friendly forest.
## Built from original procedural meshes; roads connect to the existing outer grid.

var glass: StandardMaterial3D
var dark_glass: StandardMaterial3D
var concrete: StandardMaterial3D
var gold: StandardMaterial3D
var road: StandardMaterial3D
var line: StandardMaterial3D
var sand: StandardMaterial3D
var water: StandardMaterial3D
var trunk: StandardMaterial3D
var leaves: Array[StandardMaterial3D] = []

func _ready() -> void:
	_make_materials()
	_build_coastal_links()
	_build_skyline()
	_build_marine_drive()
	_build_beach_and_lighthouse()
	_build_forest()
	_build_forest_bypass()
	_build_city_services()
	_build_extra_skyline()
	_build_public_places()
	_build_city_rail_network()
	_build_royal_ruins_and_stone_homestead()
	_build_city_and_forest_wildlife()

func _make_materials() -> void:
	glass = _mat(Color(0.045,0.19,0.27),0.58,0.2)
	dark_glass = _mat(Color(0.025,0.085,0.14),0.48,0.22)
	concrete = _mat(Color(0.55,0.58,0.59),0.12,0.75)
	gold = _mat(Color(0.72,0.48,0.18),0.72,0.25)
	road = _mat(Color(0.055,0.065,0.075),0.0,0.92)
	line = _mat(Color(0.95,0.84,0.55),0.0,0.75)
	sand = _mat(Color(0.78,0.68,0.48),0.0,0.98)
	water = _mat(Color(0.025,0.29,0.43),0.18,0.16)
	trunk = _mat(Color(0.24,0.13,0.07),0.0,0.98)
	for c in [Color(0.07,0.24,0.11),Color(0.10,0.32,0.14),Color(0.16,0.38,0.16),Color(0.06,0.18,0.10)]:
		leaves.append(_mat(c,0.0,0.98))

func _mat(c: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	return m

func _build_coastal_links() -> void:
	# Boulevard and feeder roads meet the existing coastal promenade/tourist district.
	_box("Marina_Drive_Main_Road",Vector3(310,0.22,14),Vector3(500,0.0,-500),road)
	_box("Marina_Drive_Centre_Line",Vector3(292,0.035,0.22),Vector3(500,0.14,-500),line)
	_box("Coastal_Feeder_Road_West",Vector3(10,0.2,160),Vector3(345,0,-520),road)
	_box("Coastal_Feeder_Road_East",Vector3(10,0.2,160),Vector3(655,0,-520),road)
	_box("Coastal_Grid_Connector",Vector3(32,0.2,10),Vector3(329,0,-520),road)
	_box("Coastal_Forest_Connector",Vector3(210,0.2,10),Vector3(760,0,-520),road)
	for x in range(350,651,24):
		_box("Marina_Lane_Dash",Vector3(5,0.035,0.18),Vector3(float(x),0.14,-500),line)
		_lamp(Vector3(float(x),0,-490))
		_lamp(Vector3(float(x),0,-510))
		_tree(Vector3(float(x),0,-518),1.15)
		_box("Marina_Promenade",Vector3(20,0.18,3.0),Vector3(float(x),0.06,-535),concrete)

func _build_skyline() -> void:
	# Distinctive original supertall tower silhouette, inspired by global skyscraper scale.
	_tower("Angel_Crown_Supertall",Vector3(500,0,-455),Vector2(34,34),168.0,true)
	_tower("Oceanic_Financial_Tower",Vector3(450,0,-455),Vector2(25,25),82.0,false)
	_tower("Sky_Garden_Residence",Vector3(550,0,-455),Vector2(26,25),96.0,false)
	_tower("Grand_Marina_Hotel",Vector3(450,0,-545),Vector2(28,24),68.0,false)
	_tower("Angel_Valley_Mall_Tower",Vector3(550,0,-545),Vector2(31,26),74.0,false)
	_tower("Harbour_Office_Tower",Vector3(500,0,-390),Vector2(27,24),58.0,false)
	# Mixed low-rise shops and glass-fronted retail on the boulevard.
	for i in range(10):
		var x := 380.0 + float(i)*27.0
		_box("Marina_Retail_Shop",Vector3(21,7,15),Vector3(x,3.5,-565),concrete)
		_box("Marina_Shop_Glass",Vector3(17,3.1,0.16),Vector3(x,2.4,-572.6),glass)
		_box("Marina_Shop_Sign",Vector3(13,0.8,0.2),Vector3(x,5.2,-572.7),gold)

func _tower(label: String, p: Vector3, footprint: Vector2, height: float, spire: bool) -> void:
	var w := footprint.x
	var d := footprint.y
	_box(label+"_Podium",Vector3(w+8,4,d+8),p+Vector3(0,2,0),concrete)
	_box(label+"_Glass_Core",Vector3(w,height,d),p+Vector3(0,height*0.5+4,0),glass)
	for y in range(8,int(height),8):
		_box(label+"_Floor_Band",Vector3(w+0.5,0.24,d+0.5),p+Vector3(0,float(y)+4,0),gold if y%24==0 else dark_glass)
	for side in [-1.0,1.0]:
		for floor_index in range(2,int(height/4),1):
			_box(label+"_Window_Ribbon",Vector3(w*0.82,1.25,0.08),p+Vector3(0,4+float(floor_index)*4,side*(d*0.5+0.05)),dark_glass)
	if spire:
		for tier in range(5):
			var tier_scale := 1.0-float(tier)*0.16
			_box(label+"_Stepped_Crown",Vector3(w*tier_scale,5.0,d*tier_scale),p+Vector3(0,height+6+float(tier)*5,0),glass)
		_box(label+"_Spire",Vector3(1.0,34.0,1.0),p+Vector3(0,height+48,0),gold)
	# Functional-looking rooftop helipad marking and H symbol.
	var roof_y := height+4.2
	_box(label+"_Roof_Helipad",Vector3(13,0.25,13),p+Vector3(0,roof_y,0),concrete)
	_box(label+"_Helipad_H",Vector3(5,0.08,1.0),p+Vector3(0,roof_y+0.18,0),gold)
	_box(label+"_Helipad_H_Vert",Vector3(1.0,0.08,5),p+Vector3(0,roof_y+0.18,0),gold)

func _build_marine_drive() -> void:
	# Waterfront drive follows the shoreline and links beach, shops and tower district.
	_box("Marine_Drive_Seaside_Road",Vector3(300,0.22,16),Vector3(500,0,-620),road)
	_box("Marine_Drive_Seaside_Median",Vector3(290,0.12,1.0),Vector3(500,0.17,-620),gold)
	_box("Marine_Drive_Sea_Wall",Vector3(300,1.4,1.4),Vector3(500,0.7,-640),concrete)
	_box("Marine_Drive_Sea_Walk",Vector3(300,0.22,8),Vector3(500,0.12,-650),concrete)
	for x in range(360,641,20):
		_lamp(Vector3(float(x),0,-612))
		_tree(Vector3(float(x),0,-660),1.0)
		_box("Marine_Drive_Bench",Vector3(2.2,0.18,0.6),Vector3(float(x)+5,0.5,-650),dark_glass)

func _build_beach_and_lighthouse() -> void:
	_box("Angel_Bay_Beach_Sand",Vector3(300,0.18,90),Vector3(500,-0.05,-710),sand)
	_box("Angel_Bay_Shallow_Water",Vector3(300,0.12,72),Vector3(500,-0.18,-790),water)
	_box("Beach_Wooden_Walkway",Vector3(5,0.24,70),Vector3(430,0.12,-705),concrete)
	_box("Lighthouse_Base",Vector3(15,3,15),Vector3(640,1.5,-700),concrete)
	_cylinder("Angel_Bay_Lighthouse",5.2,28,Vector3(640,17,-700),concrete)
	_cylinder("Lighthouse_Lantern_Room",4.8,4,Vector3(640,33,-700),gold)
	_box("Lighthouse_Roof",Vector3(10,1,10),Vector3(640,35.5,-700),dark_glass)
	var glow := _mat(Color(1.0,0.82,0.45),0.0,0.25)
	glow.emission_enabled = true
	glow.emission = Color(1.0,0.62,0.22)
	_box("Lighthouse_Light",Vector3(4,1,4),Vector3(640,33,-700),glow)
	for i in range(16):
		var x := 380.0+float(i)*16.0
		_tree(Vector3(x,0,-690),0.8)

func _build_forest() -> void:
	# Dense mixed-height forest belt, with clear walking gaps and a connected dirt trail.
	var dirt := _mat(Color(0.28,0.22,0.13),0.0,1.0)
	_box("Angel_Forest_Trail",Vector3(12,0.18,300),Vector3(760,0,-460),dirt)
	for row in range(9):
		for col in range(13):
			var x := 690.0+float(col)*13.0+float((row%2)*4)
			var z := -590.0+float(row)*30.0
			if absf(x-760.0)>22.0:
				_tree(Vector3(x,0,z),0.85+float((row+col)%4)*0.22)
	for i in range(24):
		var x := 680.0+float(i%8)*22.0
		var z := -610.0+float(int(i/8))*75.0
		_tree(Vector3(x,0,z),1.35)
	# Trail-side rocks and low shrubs add depth without excessive geometry.
	for i in range(18):
		_sphere("Forest_Understory_Shrub",1.1,Vector3(700.0+float(i%6)*26.0,0.65,-570.0+float(int(i/6))*85.0),leaves[i%leaves.size()])


func _build_forest_bypass() -> void:
	# Two-way forest bypass with clear tree-free corridor and feeder junctions.
	_box("Forest_Bypass_Main_Road",Vector3(16,0.24,320),Vector3(760,0.0,-460),road)
	_box("Forest_Bypass_Centre_Line",Vector3(0.22,0.04,300),Vector3(760,0.15,-460),line)
	_box("Forest_Bypass_West_Feeder",Vector3(110,0.22,12),Vector3(705,0.0,-520),road)
	_box("Forest_Bypass_East_Feeder",Vector3(110,0.22,12),Vector3(815,0.0,-520),road)
	_box("Forest_Bypass_North_Link",Vector3(12,0.22,90),Vector3(760,0.0,-655),road)
	_box("Forest_Bypass_South_Link",Vector3(12,0.22,90),Vector3(760,0.0,-265),road)
	for z in range(-600,-299,20):
		_box("Forest_Bypass_Lane_Dash",Vector3(0.18,0.04,5),Vector3(760,0.15,float(z)),line)
		_lamp(Vector3(748,0,float(z)))
		_lamp(Vector3(772,0,float(z)))
	# Small rest pull-offs and bus bays along the route.
	for z in [-570.0,-430.0,-330.0]:
		_box("Forest_Bypass_Pull_Off",Vector3(28,0.18,9),Vector3(785,0.02,z),concrete)
		_box("Forest_Bypass_Bus_Shelter",Vector3(5,2.8,2.5),Vector3(797,1.4,z),dark_glass)

func _build_city_services() -> void:
	# Public services at separated points along the city and bypass.
	_civic_building("North_District_Police_Station",Vector3(390,0,-350),Vector3(25,9,19),Color(0.20,0.30,0.40))
	_civic_building("Forest_Bypass_Police_Post_North",Vector3(785,0,-565),Vector3(18,7,14),Color(0.20,0.30,0.40))
	_civic_building("Forest_Bypass_Police_Post_Central",Vector3(785,0,-430),Vector3(18,7,14),Color(0.20,0.30,0.40))
	_civic_building("Forest_Bypass_Police_Post_South",Vector3(785,0,-315),Vector3(18,7,14),Color(0.20,0.30,0.40))
	_civic_building("Marina_Fire_Station",Vector3(600,0,-350),Vector3(25,8,18),Color(0.72,0.20,0.12))
	_civic_building("Marina_Medical_Centre",Vector3(600,0,-385),Vector3(28,10,20),Color(0.82,0.84,0.82))
	_civic_building("Marina_School",Vector3(400,0,-585),Vector3(28,8,20),Color(0.78,0.62,0.34))
	_civic_building("Marina_Public_Library",Vector3(450,0,-585),Vector3(25,8,18),Color(0.58,0.42,0.28))
	_civic_building("Marina_Bus_Terminal",Vector3(600,0,-585),Vector3(32,7,20),Color(0.35,0.42,0.46))
	_civic_building("Marina_Petrol_Station",Vector3(350,0,-585),Vector3(22,5,16),Color(0.72,0.48,0.16))
	_civic_building("Marina_Bank",Vector3(400,0,-350),Vector3(24,10,18),Color(0.45,0.58,0.64))
	_civic_building("Marina_City_Hall",Vector3(450,0,-350),Vector3(32,13,22),Color(0.64,0.66,0.62))

func _build_extra_skyline() -> void:
	_tower("Angel_Grand_Residences",Vector3(390,0,-445),Vector2(23,25),112.0,false)
	_tower("Aurora_Business_Tower",Vector3(610,0,-445),Vector2(26,26),132.0,true)
	_tower("Skyline_International_Hotel",Vector3(390,0,-495),Vector2(24,25),104.0,false)
	_tower("Crystal_Bay_Tower",Vector3(610,0,-495),Vector2(25,25),146.0,true)
	_tower("Angel_Tech_Park_Tower",Vector3(390,0,-545),Vector2(22,24),92.0,false)
	_tower("Crescent_Residential_Tower",Vector3(610,0,-545),Vector2(24,24),118.0,false)
	_tower("Forest_Edge_Observation_Tower",Vector3(850,0,-450),Vector2(20,20),86.0,false)
	_tower("Marina_Grand_Tower",Vector3(500,0,-350),Vector2(30,28),154.0,true)

func _build_public_places() -> void:
	_civic_building("Angel_Valley_Convention_Centre",Vector3(500,0,-585),Vector3(38,12,24),Color(0.42,0.52,0.58))
	_civic_building("Angel_Valley_Cinema",Vector3(550,0,-585),Vector3(28,9,20),Color(0.32,0.28,0.38))
	_civic_building("Angel_Valley_Sports_Club",Vector3(850,0,-350),Vector3(32,9,24),Color(0.28,0.46,0.34))
	_civic_building("Forest_Eco_Visitor_Centre",Vector3(850,0,-520),Vector3(25,7,18),Color(0.35,0.48,0.30))
	# A landscaped central park and a small plaza.
	_box("Marina_Central_Park_Lawn",Vector3(55,0.16,38),Vector3(500,0.0,-300),_mat(Color(0.12,0.34,0.16),0.0,1.0))
	for i in range(12):
		_tree(Vector3(478.0+float(i%4)*14.0,0,-315.0+float(int(i/4))*12.0),0.9)
	_box("Marina_Civic_Plaza",Vector3(42,0.18,28),Vector3(550,0.02,-300),concrete)
	for i in range(6):
		_lamp(Vector3(535.0+float(i)*6.0,0,-315))

func _build_city_rail_network() -> void:
	# Broad city rail loop with cross-city links and a main passenger terminal.
	var rail_mat := _mat(Color(0.32,0.35,0.38),0.72,0.38)
	var sleeper_mat := _mat(Color(0.20,0.15,0.11),0.0,0.95)
	var platform_mat := _mat(Color(0.62,0.64,0.64),0.08,0.82)
	var station_glass := _mat(Color(0.08,0.25,0.34),0.48,0.22)
	# Outer loop: north, east, south and west sides of Angel Valley.
	_rail_segment("North_City_Rail",Vector3(-900,0.18,-900),Vector3(900,0.18,-900),rail_mat,sleeper_mat)
	_rail_segment("East_City_Rail",Vector3(900,0.18,-900),Vector3(900,0.18,900),rail_mat,sleeper_mat)
	_rail_segment("South_City_Rail",Vector3(900,0.18,900),Vector3(-900,0.18,900),rail_mat,sleeper_mat)
	_rail_segment("West_City_Rail",Vector3(-900,0.18,900),Vector3(-900,0.18,-900),rail_mat,sleeper_mat)
	# Two cross-city corridors connect the outer loop to the central districts.
	_rail_segment("Central_East_West_Rail",Vector3(-900,0.18,0),Vector3(900,0.18,0),rail_mat,sleeper_mat)
	_rail_segment("Central_North_South_Rail",Vector3(0,0.18,-900),Vector3(0,0.18,900),rail_mat,sleeper_mat)
	# Main terminal at the north-west interchange, plus four city stations.
	_rail_station("Angel_Valley_Central_Terminal",Vector3(-820,0,-820),Vector3(78,13,38),platform_mat,station_glass,true)
	_rail_station("North_District_Rail_Station",Vector3(0,0,-900),Vector3(48,9,24),platform_mat,station_glass,false)
	_rail_station("East_Gateway_Rail_Station",Vector3(900,0,0),Vector3(48,9,24),platform_mat,station_glass,false)
	_rail_station("South_City_Rail_Station",Vector3(0,0,900),Vector3(48,9,24),platform_mat,station_glass,false)
	_rail_station("West_City_Rail_Station",Vector3(-900,0,0),Vector3(48,9,24),platform_mat,station_glass,false)
	# Branch spur links the coastal Marina district to the central rail spine.
	_rail_segment("Marina_Rail_Branch",Vector3(500,0.18,-900),Vector3(500,0.18,-300),rail_mat,sleeper_mat)
	_rail_station("Marina_Bay_Rail_Stop",Vector3(500,0,-350),Vector3(42,8,22),platform_mat,station_glass,false)

func _rail_segment(label: String, a: Vector3, b: Vector3, rail_mat: Material, sleeper_mat: Material) -> void:
	var delta := b-a
	var length := delta.length()
	if length < 1.0:
		return
	var midpoint := (a+b)*0.5
	var horizontal := absf(delta.x) >= absf(delta.z)
	var rail_length := length
	for side in [-1.0,1.0]:
		var rail_size := Vector3(rail_length,0.24,0.24) if horizontal else Vector3(0.24,0.24,rail_length)
		var rail_offset := Vector3(0,0,side*1.15) if horizontal else Vector3(side*1.15,0,0)
		_box(label+"_Rail",rail_size,midpoint+rail_offset,rail_mat)
	var sleeper_count := int(length/8.0)
	for i in range(sleeper_count+1):
		var t := float(i)/maxf(1.0,float(sleeper_count))
		var p := a.lerp(b,t)
		var sleeper_size := Vector3(3.4,0.18,1.8) if horizontal else Vector3(1.8,0.18,3.4)
		_box(label+"_Sleeper",sleeper_size,p+Vector3(0,-0.12,0),sleeper_mat)

func _rail_station(label: String, p: Vector3, size: Vector3, platform_mat: Material, station_glass: Material, terminal: bool) -> void:
	_box(label+"_Platform_A",Vector3(size.x,0.55,size.z),p+Vector3(0,0.28,0),platform_mat)
	_box(label+"_Platform_B",Vector3(size.x,0.55,size.z),p+Vector3(0,0.28,0)+Vector3(0,0, size.z+5.0),platform_mat)
	_box(label+"_Main_Hall",Vector3(size.x*0.72,size.y,size.z*0.62),p+Vector3(0,size.y*0.5+0.6,0),station_glass)
	_box(label+"_Roof",Vector3(size.x*0.82,0.8,size.z*0.72),p+Vector3(0,size.y+1.0,0),dark_glass)
	_box(label+"_Front_Glass",Vector3(size.x*0.58,size.y*0.65,0.22),p+Vector3(0,size.y*0.52, -size.z*0.32),glass)
	if terminal:
		_box(label+"_Concourse",Vector3(size.x*0.9,0.3,size.z*0.24),p+Vector3(0,0.75,size.z*0.58),concrete)
		_box(label+"_Terminal_Sign",Vector3(size.x*0.55,1.2,0.3),p+Vector3(0,size.y+0.5,-size.z*0.34),gold)

func _build_city_and_forest_wildlife() -> void:
	var fur_brown := _mat(Color(0.38,0.22,0.11),0.0,0.95)
	var fur_gold := _mat(Color(0.62,0.42,0.18),0.0,0.95)
	var fur_dark := _mat(Color(0.16,0.13,0.11),0.0,0.95)
	var fur_light := _mat(Color(0.72,0.65,0.48),0.0,0.95)
	var elephant_grey := _mat(Color(0.39,0.42,0.42),0.0,0.98)
	var mane := _mat(Color(0.30,0.16,0.07),0.0,0.98)
	var feather_blue := _mat(Color(0.05,0.25,0.55),0.0,0.55)
	var feather_green := _mat(Color(0.05,0.42,0.25),0.0,0.55)
	var feather_red := _mat(Color(0.65,0.12,0.08),0.0,0.6)
	var feather_grey := _mat(Color(0.42,0.45,0.48),0.0,0.75)
	var feather_white := _mat(Color(0.88,0.88,0.82),0.0,0.7)
	var beak := _mat(Color(0.9,0.55,0.08),0.0,0.7)
	# Friendly small wildlife around parks, gardens, waterfront and neighbourhoods.
	_wild_mammal("City_Rabbit",Vector3(520,0.2,-285),0.75,fur_light,fur_light,"rabbit")
	_wild_mammal("City_Fox",Vector3(570,0.2,-320),0.9,fur_gold,fur_gold,"fox")
	_wild_mammal("City_Squirrel",Vector3(475,0.2,-315),0.48,fur_brown,fur_brown,"small")
	_wild_mammal("Park_Deer",Vector3(535,0.2,-270),1.1,fur_gold,fur_light,"deer")
	_wild_mammal("Park_Hedgehog",Vector3(560,0.2,-275),0.4,fur_dark,fur_light,"small")
	_wild_mammal("Waterfront_Otter",Vector3(630,0.2,-675),0.65,fur_brown,fur_brown,"small")
	_wild_mammal("Neighbourhood_Cat",Vector3(360,0.2,-555),0.45,fur_dark,fur_light,"small")
	_wild_mammal("Neighbourhood_Dog",Vector3(385,0.2,-555),0.65,fur_gold,fur_light,"small")
	# A spacious forest wildlife reserve with large animals kept apart from city streets.
	_wild_mammal("Forest_Lion",Vector3(1280,0.2,-680),1.8,fur_gold,mane,"lion")
	_wild_mammal("Forest_Tiger",Vector3(1335,0.2,-735),1.8,fur_gold,fur_dark,"tiger")
	_wild_mammal("Forest_Elephant",Vector3(1240,0.2,-790),2.5,elephant_grey,elephant_grey,"elephant")
	_wild_mammal("Forest_Bear",Vector3(1390,0.2,-650),1.8,fur_dark,fur_dark,"bear")
	_wild_mammal("Forest_Zebra",Vector3(1370,0.2,-800),1.7,feather_white,fur_dark,"zebra")
	_wild_mammal("Forest_Giraffe",Vector3(1460,0.2,-735),2.0,fur_gold,fur_dark,"giraffe")
	_wild_mammal("Forest_Deer",Vector3(1200,0.2,-620),1.1,fur_gold,fur_light,"deer")
	_wild_mammal("Forest_Monkey",Vector3(1450,0.2,-620),0.8,fur_brown,fur_light,"small")
	_wild_mammal("Forest_Wild_Boar",Vector3(1300,0.2,-850),1.1,fur_dark,fur_light,"small")
	# Birds in the city and forest canopy.
	for i in range(8):
		var x := 430.0+float(i%4)*34.0
		var z := -330.0-float(int(i/4))*24.0
		_bird("Park_Pigeon",Vector3(x,5.0+float(i%3),z),0.7,feather_grey,feather_white,beak)
	for i in range(6):
		_bird("Forest_Parrot",Vector3(1190.0+float(i%3)*42.0,8.0+float(i%2)*3.0,-620.0-float(int(i/3))*48.0),0.85,feather_green,feather_red,beak)
	for i in range(5):
		_bird("Forest_Peacock",Vector3(1260.0+float(i%3)*40.0,0.2,-900.0-float(int(i/3))*24.0),1.0,feather_blue,feather_green,beak)
	_bird("City_Sparrow",Vector3(400,4,-300),0.45,fur_brown,fur_light,beak)
	_bird("City_Crow",Vector3(580,6,-350),0.65,fur_dark,fur_dark,beak)
	_bird("Lake_Duck",Vector3(510,0.4,-790),0.75,feather_white,feather_grey,beak)
	_bird("Lake_Swan",Vector3(550,0.4,-800),1.1,feather_white,feather_white,beak)
	_bird("Forest_Owl",Vector3(1410,9,-700),0.75,fur_brown,fur_light,beak)
	_bird("Forest_Eagle",Vector3(1350,24,-600),1.25,fur_dark,feather_white,beak)

func _wild_mammal(label: String, p: Vector3, s: float, body_mat: Material, head_mat: Material, kind: String) -> void:
	var body := _sphere(label+"_Body",0.75*s,p+Vector3(0,0.95*s,0),body_mat)
	body.scale = Vector3(1.55,0.9,0.85)
	var head_pos := p+Vector3(0,1.55*s,-0.78*s)
	if kind == "lion":
		var mane_node := _sphere(label+"_Mane",0.72*s,head_pos,head_mat)
		mane_node.scale = Vector3(1.1,1.05,1.0)
	var head := _sphere(label+"_Head",0.43*s,head_pos,head_mat)
	head.scale = Vector3(1.0,0.9,0.9)
	for x in [-0.42,0.42]:
		for z in [-0.48,0.48]:
			_cylinder(label+"_Leg",0.13*s,0.85*s,p+Vector3(x*s,0.43*s,z*s),body_mat)
	if kind == "elephant":
		_sphere(label+"_Ear_Left",0.42*s,head_pos+Vector3(-0.42*s,0,0),head_mat)
		_sphere(label+"_Ear_Right",0.42*s,head_pos+Vector3(0.42*s,0,0),head_mat)
		_cylinder(label+"_Trunk",0.19*s,1.0*s,head_pos+Vector3(0,-0.55*s,-0.35*s),head_mat)
		_cylinder(label+"_Tusk_Left",0.07*s,0.48*s,head_pos+Vector3(-0.28*s,-0.2*s,-0.25*s),_mat(Color(0.88,0.88,0.82),0.0,0.7))
		_cylinder(label+"_Tusk_Right",0.07*s,0.48*s,head_pos+Vector3(0.28*s,-0.2*s,-0.25*s),_mat(Color(0.88,0.88,0.82),0.0,0.7))
	elif kind == "giraffe":
		_cylinder(label+"_Long_Neck",0.22*s,1.45*s,head_pos+Vector3(0,0.55*s,0),body_mat)
		for i in range(5):
			_sphere(label+"_Spots",0.12*s,p+Vector3(-0.3*s,0.9*s+float(i)*0.2*s,0.2*s),head_mat)
	elif kind == "deer":
		_cylinder(label+"_Antler_Left",0.045*s,0.75*s,head_pos+Vector3(-0.2*s,0.55*s,0),head_mat)
		_cylinder(label+"_Antler_Right",0.045*s,0.75*s,head_pos+Vector3(0.2*s,0.55*s,0),head_mat)
	elif kind == "rabbit":
		_sphere(label+"_Ear_Left",0.16*s,head_pos+Vector3(-0.2*s,0.45*s,0),head_mat)
		_sphere(label+"_Ear_Right",0.16*s,head_pos+Vector3(0.2*s,0.45*s,0),head_mat)
	elif kind == "tiger" or kind == "zebra":
		for i in range(5):
			var stripe := _box(label+"_Stripe",Vector3(0.12*s,0.9*s,0.95*s),p+Vector3((-0.5+float(i)*0.25)*s,1.0*s,0),head_mat)
			stripe.rotation.z = 0.25
	_sphere(label+"_Tail",0.12*s,p+Vector3(0,1.0*s,0.85*s),head_mat)

func _bird(label: String, p: Vector3, s: float, body_mat: Material, wing_mat: Material, beak_mat: Material) -> void:
	var body := _sphere(label+"_Body",0.38*s,p,body_mat)
	body.scale = Vector3(1.4,0.9,0.8)
	_sphere(label+"_Head",0.22*s,p+Vector3(0,0.28*s,-0.28*s),body_mat)
	var left := _sphere(label+"_Wing_Left",0.27*s,p+Vector3(-0.32*s,0.02*s,0),wing_mat)
	left.scale = Vector3(1.2,0.25,0.7)
	var right := _sphere(label+"_Wing_Right",0.27*s,p+Vector3(0.32*s,0.02*s,0),wing_mat)
	right.scale = Vector3(1.2,0.25,0.7)
	_cylinder(label+"_Beak",0.07*s,0.22*s,p+Vector3(0,0.25*s,-0.55*s),beak_mat)

func _build_royal_ruins_and_stone_homestead() -> void:
	# Remote hilltop fort: an abandoned royal-era stone stronghold.
	var rock := _mat(Color(0.34,0.32,0.29),0.0,1.0)
	var old_stone := _mat(Color(0.48,0.45,0.39),0.0,0.98)
	var dark_stone := _mat(Color(0.22,0.22,0.20),0.0,1.0)
	var moss := _mat(Color(0.18,0.27,0.14),0.0,1.0)
	var hill_mesh := SphereMesh.new()
	hill_mesh.radius = 1.0
	hill_mesh.height = 2.0
	var fort_hill := MeshInstance3D.new()
	fort_hill.name = "Old_Royal_Fort_Hill"
	fort_hill.mesh = hill_mesh
	fort_hill.scale = Vector3(175,58,150)
	fort_hill.position = Vector3(1120,48,-760)
	fort_hill.material_override = rock
	add_child(fort_hill)
	# A second isolated rocky hill carries a small all-stone homestead.
	var home_hill := MeshInstance3D.new()
	home_hill.name = "Remote_Stone_House_Hill"
	home_hill.mesh = hill_mesh
	home_hill.scale = Vector3(125,55,112)
	home_hill.position = Vector3(-1080,34,720)
	home_hill.material_override = rock
	add_child(home_hill)
	_build_cliff_path("Royal_Fort_Winding_Cliff_Path",[
		Vector3(980,3,-500),Vector3(1035,18,-560),Vector3(1000,35,-625),
		Vector3(1080,55,-665),Vector3(1060,75,-720),Vector3(1120,95,-760)
	],dark_stone,old_stone)
	_build_cliff_path("Stone_Homestead_Winding_Path",[
		Vector3(-900,2,520),Vector3(-950,14,575),Vector3(-910,28,625),
		Vector3(-1010,48,660),Vector3(-1080,68,720)
	],dark_stone,old_stone)
	# Fort courtyard and ruined perimeter walls.
	_box("Royal_Fort_Courtyard",Vector3(100,1.2,82),Vector3(1120,105,-760),old_stone)
	_box("Fort_Ruined_West_Wall",Vector3(3,13,78),Vector3(1070,112,-760),old_stone)
	_box("Fort_Ruined_East_Wall",Vector3(3,9,64),Vector3(1170,110,-768),old_stone)
	_box("Fort_Ruined_North_Wall",Vector3(96,11,3),Vector3(1120,111,-800),old_stone)
	_box("Fort_Ruined_South_Wall",Vector3(68,7,3),Vector3(1104,109,-720),old_stone)
	# Broken battlements and two weathered watchtowers.
	for x in [1080.0,1100.0,1140.0,1160.0]:
		_box("Fort_Broken_Battlement",Vector3(5,3,4),Vector3(x,120,-800),dark_stone)
	_cylinder("Fort_West_Watchtower",9,24,Vector3(1070,117,-800),old_stone)
	_cylinder("Fort_East_Watchtower",8,19,Vector3(1170,114,-800),old_stone)
	_box("Fort_Watchtower_Rubble",Vector3(12,2,10),Vector3(1170,127,-800),dark_stone)
	# Fallen masonry, cracked-looking blocks and moss patches.
	for i in range(18):
		var x := 1080.0+float(i%6)*15.0
		var z := -735.0+float(int(i/6))*13.0
		var block := _box("Fort_Rubble_Stone",Vector3(3.0+float(i%3),2.0,2.5),Vector3(x,106,z-25.0),dark_stone)
		block.rotation.y = float(i)*0.31
	for i in range(10):
		_box("Fort_Moss_Patch",Vector3(4,0.12,3),Vector3(1080.0+float(i%5)*17.0,106.0,-790.0+float(int(i/5))*48.0),moss)
	# Ancient stone arch entrance and a weathered royal emblem.
	_box("Fort_Entrance_Left_Pillar",Vector3(4,13,4),Vector3(1110,112,-716),old_stone)
	_box("Fort_Entrance_Right_Pillar",Vector3(4,13,4),Vector3(1130,112,-716),old_stone)
	_box("Fort_Entrance_Arch_Lintel",Vector3(24,3,5),Vector3(1120,120,-716),old_stone)
	_box("Fort_Royal_Emblem",Vector3(5,5,0.6),Vector3(1120,116,-713),gold)
	# Isolated stone house on the neighbouring hill.
	_box("Old_Stone_House_Foundation",Vector3(34,2,28),Vector3(-1080,83,720),dark_stone)
	_box("Old_Stone_House_Main_Walls",Vector3(30,13,24),Vector3(-1080,90,720),old_stone)
	_box("Old_Stone_House_Roof",Vector3(34,3,28),Vector3(-1080,98,720),dark_stone)
	_box("Old_Stone_House_Door",Vector3(4,7,0.35),Vector3(-1080,87,707.7),dark_stone)
	for x in [-1090.0,-1070.0]:
		_box("Old_Stone_House_Window",Vector3(3,3,0.3),Vector3(x,91,707.6),glass)
	# Low stone markers and sparse lamps make the remote approach readable at night.
	for p in [Vector3(1010,9,-555),Vector3(1010,16,-625),Vector3(1050,31,-710),Vector3(-930,7,555),Vector3(-940,14,620)]:
		_cylinder("Hill_Path_Stone_Marker",0.55,1.6,p,old_stone)

func _build_cliff_path(label: String, points: Array[Vector3], path_mat: Material, edge_mat: Material) -> void:
	for i in range(points.size()-1):
		var a: Vector3 = points[i]
		var b: Vector3 = points[i+1]
		var delta := b-a
		var length := Vector2(delta.x,delta.z).length()
		var mid := (a+b)*0.5
		var segment := _box(label+"_Narrow_Winding_Segment",Vector3(7.0,0.45,length+2.0),mid,path_mat)
		segment.rotation.y = atan2(delta.x,delta.z)
		# Uneven rock shoulders create a dramatic cliffside silhouette.
		var side := Vector3(-delta.z,0,delta.x).normalized()*5.0
		var left := _box(label+"_Rock_Edge_Left",Vector3(1.4,1.0,length+1.0),mid+side,path_mat)
		left.rotation.y = segment.rotation.y
		var right := _box(label+"_Rock_Edge_Right",Vector3(1.4,0.7,length+1.0),mid-side,path_mat)
		right.rotation.y = segment.rotation.y
		_cylinder(label+"_Old_Path_Lamp",0.12,3.2,a+Vector3(0,1.6,0),edge_mat)

func _civic_building(label: String, p: Vector3, size: Vector3, tint: Color) -> void:
	var body_material := _mat(tint,0.12,0.78)
	_box(label+"_Body",size,p+Vector3(0,size.y*0.5,0),body_material)
	_box(label+"_Roof",Vector3(size.x+1.2,0.65,size.z+1.2),p+Vector3(0,size.y+0.32,0),dark_glass)
	_box(label+"_Entrance",Vector3(3.0,3.0,0.22),p+Vector3(0,1.5,-size.z*0.5-0.12),glass)
	_box(label+"_Sign",Vector3(size.x*0.55,0.85,0.25),p+Vector3(0,size.y-1.0,-size.z*0.5-0.16),gold)

func _tree(p: Vector3, s: float) -> void:
	_cylinder("Forest_Tree_Trunk",0.22*s,3.0*s,p+Vector3(0,1.5*s,0),trunk)
	for tier in range(3):
		var mesh := SphereMesh.new()
		mesh.radius = (1.55-float(tier)*0.18)*s
		mesh.height = (2.4-float(tier)*0.2)*s
		var node := MeshInstance3D.new()
		node.name = "Tree_Canopy"
		node.mesh = mesh
		node.material_override = leaves[(tier+int(abs(p.x+p.z)))%leaves.size()]
		node.position = p+Vector3(0,(2.5+float(tier)*0.72)*s,0)
		add_child(node)

func _cylinder(label: String, radius: float, height: float, p: Vector3, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius*0.78
	mesh.bottom_radius = radius
	mesh.height = height
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.position = p
	add_child(node)

func _sphere(label: String, radius: float, p: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius*2.0
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.position = p
	add_child(node)
	return node

func _lamp(p: Vector3) -> void:
	_cylinder("Marina_Streetlight_Pole",0.09,5.8,p+Vector3(0,2.9,0),dark_glass)
	_box("Marina_Streetlight_Arm",Vector3(1.0,0.12,0.12),p+Vector3(0.45,5.55,0),dark_glass)
	_box("Marina_Streetlight_Bulb",Vector3(0.4,0.16,0.4),p+Vector3(0.9,5.45,0),gold)

func _box(label: String, size: Vector3, p: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.position = p
	add_child(node)
	return node
