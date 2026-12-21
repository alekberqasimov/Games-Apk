extends Node3D
# Original Godot 4 prototype: no external models or web wrapper.
const SPEED_LIMIT := 50.0
const EXTENT := 94.0
const LANE := 3.25
const GAP := 8.0
const STOP_LINE := 8.5
const COLORS := [Color("#e1e4e5"), Color("#364e63"), Color("#b3654d"), Color("#a8b7b6"), Color("#cfac6b"), Color("#52595c")]
var rng := RandomNumberGenerator.new()
var cars: Array[Dictionary] = []
var signals: Array[MeshInstance3D] = []
var materials: Dictionary = {}
var officer: Node3D
var camera: Camera3D
const FrameBudget = preload("res://scripts/frame_budget.gd")
var frame_budget:=FrameBudget.new()
var frame_stamp_usec:=0
var application_suspended:=false
var profile_saved_on_background:=false
const FuelStops=preload("res://scripts/fuel_stops.gd")
var fuel_stops:=FuelStops.new()
var fuel_button: Button
const RoadsideFuel=preload("res://scripts/roadside_fuel.gd")
var roadside_fuel:=RoadsideFuel.new()
var roadside_fuel_button: Button
const DriveConsole = preload("res://scripts/drive_console.gd")
var dash: DriveConsole
const MobileOverlay = preload("res://scripts/mobile_overlay.gd")
const CityArt = preload("res://scripts/city_art.gd")
const PatrolVehicle = preload("res://scripts/patrol_vehicle.gd")
const RoadNetwork = preload("res://scripts/road_network.gd")
const Rulebook = preload("res://scripts/rulebook.gd")
const PedestrianPopulation = preload("res://scripts/pedestrian_population.gd")
const EveningTaxi=preload("res://scripts/evening_taxi.gd")
var taxi:=EveningTaxi.new()
var taxi_button: Button
const ProfessionSelect=preload("res://scripts/profession_select.gd")
const ProfessionArt=preload("res://scripts/profession_art.gd")
var profession_art:=ProfessionArt.new()
var profession_select:=ProfessionSelect.new()
var profession_button: Button
const SocialCity=preload("res://scripts/social_city.gd")
const LanternPark=preload("res://scripts/lantern_park.gd")
var social:=SocialCity.new()
const CitySpace=preload("res://scripts/city_space.gd")
var city_space:=CitySpace.new()
const CityConflict = preload("res://scripts/city_npc_conflict.gd")
var city_conflict := CityConflict.new()
const ImpulseMarker=preload("res://scripts/impulse_marker.gd")
var impulse_marker:=ImpulseMarker.new()
const ZoneEvents=preload("res://scripts/zone_events.gd")
var zone_events:=ZoneEvents.new()
var zone_events_automatic:=true
const CityParking=preload("res://scripts/city_parking.gd")
var parking:=CityParking.new()
const ServiceRadio=preload("res://scripts/service_radio.gd")
var service_radio:=ServiceRadio.new()
var service_radio_controls: Array[Button]=[]
var specialty_radio_button: Button
var service_command_buttons: Dictionary={}
var parked_bodies: Array[Node3D]=[]
var moving_contacts: Array[Node3D]=[]
const SocialDispatch=preload("res://scripts/social_dispatch.gd")
var social_dispatch:=SocialDispatch.new()
var social_cancel_button: Button
var stagger_until:=-1.0
const CityEmployment=preload("res://scripts/city_employment.gd")
var employment:=CityEmployment.new()
var workplace_button: Button
var shop_button: Button
var shift_board_button: Button
var end_shift_button: Button
var handback_button: Button
var service_release_pending:=false
var profession:="police"
const ProfileStore = preload("res://scripts/profile_store.gd")
var profile_load_state:="new"
var has_play_profile:=false
var role_jacket: Array[MeshInstance3D]=[]
var role_trousers: Array[MeshInstance3D]=[]
var police_only_avatar: Array[Node3D]=[]
const CityVenues = preload("res://scripts/city_venues.gd")
var city_venues := CityVenues.new()
const StreetCrime = preload("res://scripts/street_crime.gd")
var street_crime := StreetCrime.new()
const FootPatrol = preload("res://scripts/foot_patrol.gd")
var foot_patrol := FootPatrol.new()
const PoliceRecords = preload("res://scripts/police_records.gd")
const CitizenContact = preload("res://scripts/citizen_contact.gd")
const DebtLedger = preload("res://scripts/debt_ledger.gd")
const FieldSupport = preload("res://scripts/field_support.gd")
const CustodySession = preload("res://scripts/custody_session.gd")
var custody:=CustodySession.new()
const CrewTransport=preload("res://scripts/crew_transport.gd")
var transfers:=CrewTransport.new()
var custody_actor: Node3D
var custody_cuffs: Node3D
var custody_label: Label3D
var custody_legs: Array[Node3D]=[]
var custody_stride:=0.0
var station_destination: Dictionary={}
var custody_action_button: Button
var personal_detain_button: Button
var history_custody_tab: Button
var custody_history_view := false
var citizens:=CitizenContact.new()
var debts:=DebtLedger.new()
var field_support:=FieldSupport.new()
var field_officer: Node3D
var field_debt_button: Button
var history_debt_tab: Button
var debt_history_view := false
var citizen_target := -1
var citizen_button: Button
var citizen_docs_button: Button
var citizen_db_button: Button
var citizen_release_button: Button
var citizen_warning_button: Button
var citizen_fine_button: Button
var history_people_tab: Button
var people_history_view:=false
var social_subject:=-1
var citizen_detain_button: Button
var citizen_log_button: Button
var citizen_log_view := false
const PursuitSession = preload("res://scripts/pursuit_session.gd")
const AutonomousPatrol = preload("res://scripts/autonomous_patrol.gd")
const DispatchMission = preload("res://scripts/dispatch_mission.gd")
const CareerState = preload("res://scripts/career_state.gd")
const WorldClimate = preload("res://scripts/world_climate.gd")
var climate: WorldClimate=WorldClimate.new()
var world_env: Environment
var sky_surface: ProceduralSkyMaterial
var weather_button: Button
var headlamp_button: Button
var climate_label: Label
var district_label: Label
var climate_acc := 0.0
var street_light_sites: Array[Vector3]=[]
var street_lights: Array[OmniLight3D]=[]
var lamp_surface: StandardMaterial3D
var vegetation_sites: Array[Dictionary]=[]
const FleetState = preload("res://scripts/fleet_state.gd")
const StationInterior = preload("res://scripts/station_interior.gd")
var station: StationInterior=StationInterior.new()
const ServiceInteriors = preload("res://scripts/service_interiors.gd")
var interiors: ServiceInteriors=ServiceInteriors.new()
const ServiceDoorTransition=preload("res://scripts/service_door_transition.gd")
var service_door:=ServiceDoorTransition.new()
var indoors := false
var station_return := Vector3.ZERO
const UNIFORM_NAMES := ["Повседневная","Дорожный жилет","Оперативная","Парадная"]
var uniform_variant := 0
var operational_uniform: Node3D
var ceremonial_uniform: Node3D
var medal_rack: Node3D
var shown_medals := -1
var duty_vest: Node3D
var rank_marks: Array[Node3D]=[]
var shown_rank := -1
var station_button: Button
var station_action_button: Button
var response_id := -1
var response_target := -1
var response_role := ""
var response_arrived := false
var response_load := 0.0
var response_retry := 0.0
var response_retire_at := 0.0
var response_beacon: Node3D
const SERVICE_LIMIT := 5.0
const STATION_POINT := Vector3(8.6,0.15,-21.0)
const SHIFT_CLOSE_BASE_RADIUS := 8.0
var fleet: FleetState=FleetState.new()
var garage_view := false
var ranks_view := false
var career_finance_view := false
var career_extra_view := ""
var career_awards_button: Button
var career_specialty_button: Button
var specialty_buttons: Array[Button]=[]
var career_finance_button: Button
var garage_button: Button
var career_ranks_button: Button
var fleet_buttons: Array[Button]=[]
var upgrade_buttons: Array[Button]=[]
var station_root: Node3D
const NavigationAssist = preload("res://scripts/navigation_assist.gd")
const DRIVE_MODES := ["Джойстик","Стрелки","Руль"]
var navigation: NavigationAssist=NavigationAssist.new()
var drive_mode := 0
var wheel_angle := 0.0
var wheel_last := 0.0
var wheel_origin := Vector2.ZERO
var wheel_linear := false
var steer_left_button: Button
var steer_right_button: Button
var drive_mode_button: Button
var auto_button: Button
var auto_label: Label
var career: CareerState=CareerState.new()
var baton: Node3D
var traffic_button: Button
var traffic_ns: Button
var traffic_ew: Button
var traffic_stop: Button
var radio_panel: PanelContainer
var radio_scroll: ScrollContainer
var radio_close_button: Button
var radio_close_float: Button
var radio_menu_actions: Array[Button]=[]
var radio_info: Label
var radio_service_info: Label
var radio_decline_offer_button: Button
var radio_units: OptionButton
var radio_crew_toggle: Button
var radio_crew_open:=false
var radio_buttons: Array[Button]=[]
var radio_selected_unit: int=-1
var radio_pending: Array[int]=[]
var radio_next_at:=0.0
var crew_radio_jobs: Dictionary={}
var crew_radio_completed:=0
var crew_radio_failed:=0
var crew_radio_recalled:=0
var autonomous_patrol_enabled:=true
var autonomous_patrol_next:=65.0
var autonomous_patrol_cursor:=0
var autonomous_patrol_cases:=0
var autonomous_patrol_completed:=0
var crew_order_button: Button
var crew_escort_button: Button
var crew_recall_button: Button
var escort_unit_id := -1
var escort_previous_goals: Array=[]
var escort_arrival_count := 0
var escort_started := 0.0
var escort_marker: Label3D
var traffic_started := 0.0
var traffic_initial := 0
var traffic_passed := 0
var traffic_job_node: int=-1
var traffic_offer_node: int=-1 # unaccepted radio offer; never a world marker
var regulator_marker: MeshInstance3D
var regulator_approach: MeshInstance3D
const REGULATOR_RING_RADIUS:=1.28
const REGULATOR_ENTRY_RADIUS:=1.5
var crew_order_at := -100.0
var career_view := false
var career_button: Button
var history_career_tab: Button
var career_start_button: Button
var career_autosave := 0.0
var dispatch: DispatchMission=DispatchMission.new()
var dispatch_done := 0
var dispatch_failed := 0
var dispatch_bonus := 0
var dispatch_log: Array[Dictionary]=[]
var next_dispatch_at := 5.0
var dispatch_request_button: Button
var dispatch_action_button: Button
var dispatch_cancel_button: Button
var dispatch_report_buttons: Array[Button]=[]
var dispatch_history_view := false
var history_patrol_tab: Button
var history_dispatch_tab: Button
var incident_scene: Node3D
var incident_cones: Node3D
var incident_damage: Node3D
var incident_medical: Node3D
var incident_smoke: Node3D
var incident_secondary := -1
var incident_secondary_marker: Node3D
var incident_roadwork: Node3D
var cargo_scene: Node3D
var cargo_items: Array[Node3D]=[]
const CARGO_REACH:=1.55
const CARGO_X:=2.48
const CARGO_Z:=[-2.95,2.95]
var incident_hazard: Node3D
var incident_label: Label3D
var pursuit: PursuitSession=PursuitSession.new()
var pursuits_resolved := 0
var pursuits_lost := 0
var detentions_total := 0
var tows_total := 0
var backup_button: Button
var abort_button: Button
var tablet_detain: Button
var tablet_tow: Button
var population: PedestrianPopulation=PedestrianPopulation.new()
var red_events := 0
var yield_events := 0
var lane_change_events := 0
const AMBIENT_PATROL_COUNT := 8
# One stable circuit per ordinary unit, in startup slot order. All IDs refer to
# existing directed road edges, with a legal connector between adjacent goals.
# Neither the reserve's routing nor assignments change these original circuits.
const AMBIENT_PATROL_CIRCUITS := [
	[98,112,117,55], # cars: western district
	[58,99,114,121], # northeast boundary
	[14,6,3,11], # northeast centre
	[62,31,71,67], # southwest
	[65,79,75,34], # southeast boundary
	[23,19,11,15], # southeast centre
	[69,17,8,12,33,74], # motorcycles: park / central approach
	[73,75,23,33], # south / central approach
]
var ambient_patrol_ids: Array[int]=[]
var incident_detours := 0
var lane_change_checks := 0
var signal_updates := 0
const TrafficIndex = preload("res://scripts/traffic_index.gd")
var traffic_index: TrafficIndex=TrafficIndex.new()
# Scratch containers are reused; the ordered snapshot is refreshed every tick.
var traffic_order: Array[Dictionary]=[]
var traffic_priority_units: Array[Node3D]=[]
var signal_last_mask:=PackedInt32Array()
var signal_axis_lenses: Array=[]
var signal_green_material: Material
var signal_red_material: Material
var sky_day := -2.0
var sky_condition := -1
var sky_sun_step := -999
var last_street_flag := -1
var sky_updates := 0
var traffic_ticks := 0
var next_traffic_owner_check:=0.0
var abandoned_stop_since:=-1.0
var stationary_unowned_since: Dictionary={}
const ABANDONED_STOP_RADIUS_SQ:=42.0*42.0
const ABANDONED_STOP_SECONDS:=16.0
const OWNERLESS_STOP_SECONDS:=2.0
var modal_refresh_acc := 0.0
var tablet_hidden_clean:=false
var perf_samples := 0
var perf_worst_usec := 0
var perf_slow_ticks := 0
var perf_label: Label
const LANE_CHANGE_SECONDS := 2.3
const LANE_CHANGE_LOOKAHEAD := 24.0
var warnings_total := 0
var tablet_warning: Button
const TABLET_TABS := ["Осмотр","База ДПС","Штрафы","История авто"]
const CATALOG_PAGE_SIZE := 6
var tablet_tab := 0
var catalog_page := 0
# 0: full catalog, 1: discovered evidence, 2: selected charges.
var catalog_filter := 0
var catalog_filter_buttons: Array[Button]=[]
var catalog_jump_button: Button
var catalog_clear_button: Button
var tablet_side_panel: ColorRect
var tablet_case_heading: Label
var tablet_case_summary: Label
var catalog_select_button: Button
var tablet_accent: ColorRect
var tablet_tab_buttons: Array[Button]=[]
var catalog_prev: Button
var catalog_next: Button
var tablet_open := false
var checked_groups: Dictionary={}
var charges: Array[String]=[]
var fine_total := 0
var protocols: Array[Dictionary]=[]
const PROTOCOL_PAGE_SIZE := 5
var protocol_page := 0
var protocol_selected := -1
var protocol_row_buttons: Array[Button]=[]
var protocol_prev: Button
var protocol_next: Button
var protocol_page_label: Label
var tablet_panel: ColorRect
var tablet_title: Label
var tablet_result: Label
var tablet_sum: Label
var tablet_buttons: Array[Button]=[]
var check_buttons: Array[Button]=[]
var charge_buttons: Array[Button]=[]
var tablet_issue: Button
var tablet_release: Button
var tablet_close: Button
var history_button: Button
var history_open := false
var roads: RoadNetwork=RoadNetwork.new()
var traffic_signals: Array[Dictionary]=[]
var route_transitions := 0
var turning_transitions := 0
var patrol_car: PatrolVehicle
var driving := false
var enter_button: Button
var gas_button: Button
var brake_button: Button
var reverse_button: Button
var siren_button: Button
var response_alarm: AudioStreamPlayer3D
var response_roof: Dictionary={}
var dispatched_alerts: Dictionary={}
var recover_button: Button
var last_recovery_at := -100.0
const RECOVERY_RADIUS := 38.0
var drive_obstacles: Array[Node3D]=[]
var collision_count := 0
var collision_cooldown := 0.0
var art: CityArt = CityArt.new()
var preview_mode := false
const NO_TOUCH := -999
const MOUSE_TOUCH := -100
var desktop_service_press: Button
const JOY_RADIUS := 78.0
var yaw := 0.0
var pitch := 0.33
var first_person := false
var held: Dictionary = {}
var joy_id := NO_TOUCH
var joy_vector := Vector2.ZERO
var joy_center := Vector2(138,570)
var look_touches: Dictionary = {}
var action_touches: Dictionary = {}
# Match a radio tap to the exact call shown when the finger went down.
var radio_primary_intents: Dictionary={}
# Touch events are consumed by our HUD (mouse emulation is disabled).
var radio_finger:=NO_TOUCH
var radio_down:=Vector2.ZERO
var radio_start_scroll:=0
var radio_dragging:=false
var sensitivity := 1.0
var camera_distance := 6.5
var ambient_audio_acc := 0.0
var ambient_audio_density := 0.0
var sprint_enabled := false
var quality := 1
var ultra_low := false
var graphics_auto:=false
var graphics_floor:=0
var sun_light: DirectionalLight3D
var overlay: MobileOverlay
var hud_panel: ColorRect
const FieldEquipmentTray=preload("res://scripts/field_equipment_tray.gd")
var equipment_tray=FieldEquipmentTray.new()
const PrivateCarMarket=preload("res://scripts/private_car_market.gd")
var private_market=PrivateCarMarket.new()
const PlayerLoadout=preload("res://features/weapon_step1/PlayerLoadout.gd")
var player_gear=PlayerLoadout.new()
const FootObjectiveHud=preload("res://scripts/foot_objective_hud.gd")
var foot_objective=FootObjectiveHud.new()
var foot_tools_button: Button
var foot_tools_open:=false
var view_button: Button
var sensitivity_button: Button
var quality_button: Button
var quality_mode_button: Button
var sprint_button: Button
var reset_button: Button
var action_buttons: Array[Button] = []
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
var gait_phase := 0.0
var selected: int = -1
var score := 0
var cases := 0
var clock := 0.0
var clock_acc := 0.0
var stopped_car := -1
var examined := false
var notice := "Служебная машина рядом. Подойдите и нажмите «Сесть»."
var ui: CanvasLayer
var status: Label
var evidence: Label
var hint: Label
var doc_button: Button
var stop_button: Button
var fine_button: Button
var release_button: Button
var target_button: Button
var radar_button: Button
const PATROL_SCAN_RADIUS := 27.0
var stopped_marker: MeshInstance3D
var test_mode := false
var route_qa := false

func _ready() -> void:
	rng.seed = 813004
	test_mode = "--smoke" in OS.get_cmdline_user_args()
	route_qa="--traffic-qa" in OS.get_cmdline_user_args()
	preview_mode = "--visual-preview" in OS.get_cmdline_user_args()
	zone_events_automatic=not route_qa and OS.get_environment("TRAFFIC_QA_PROFILE")!="isolated"
	art.prepare()
	roads.prepare()
	build_world()
	station_destination=station_route_target(roads,station_root)
	build_officer()
	build_field_officer()
	build_custody_actor()
	station.build(self,art)
	interiors.create(self,art,station,taxi.public_services)
	build_uniform_details()
	profession_art.build(self)
	build_traffic()
	if not test_mode:
		configure_city_traffic()
	population.build(self,roads,art)
	social.build(self)
	social_dispatch.setup(self,social)
	street_crime.setup(self,art,city_venues)
	city_conflict.setup(self,art,city_space)
	foot_patrol.setup(self,art,city_venues)
	population.varied_behavior=not test_mode
	build_incident_scene()
	taxi.clock_square(self)
	taxi.build(self)
	taxi.build_stand(self)
	taxi.public_services.build(self)
	employment.build(self)
	service_radio.setup(self)
	roadside_fuel.setup(self)
	zone_events.setup(self)
	build_hud()
	impulse_marker.setup(self)
	equipment_tray.install(self)
	private_market.install(self)
	player_gear.install(self)
	layout_hud()
	if not test_mode and not preview_mode and not route_qa:
		career.review_enabled=true
		load_profile()
		if not has_play_profile:
			profession="none"
			career.active=false
			career.shift_number=0
			career.player_on_duty=false
			notice="Устройся на работу: участок, таксопарк «Янтарь», больница или депо № 2."
		sync_citizen_roles()
		restore_custody_world()
		transfers.restore(self)
	apply_fleet()
	profession_art.change(self,profession)
	if profession in ["taxi","medical","fire"]: place_at_profession()
	employment.sync_park()
	private_market.sync_offer()
	taxi.resume(self)
	if profile_load_state=="backup":
		notice="Последнее сохранение повреждено. Загружена предыдущая контрольная точка."
	elif profile_load_state=="damaged":
		notice="Не удалось прочитать сохранение. Данные будут сохранены отдельно для восстановления."
	initialize_graphics()
	apply_climate()
	layout_hud()
	get_viewport().size_changed.connect(layout_hud)
	update_camera(1.0)
	update_hud()
	if route_qa:
		test_mode=true
		set_physics_process(false)
	elif test_mode:
		call_deferred("smoke_test")
	elif preview_mode:
		call_deferred("capture_visuals")


func mat(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if materials.has(key):
		return materials[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.84
	materials[key] = m
	return m

func box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = mat(color)
	node.position = pos
	parent.add_child(node)
	return node

func cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	node.mesh = mesh
	node.material_override = mat(color)
	node.position = pos
	parent.add_child(node)
	return node

func build_world() -> void:
	fuel_stops.setup(self)
	roadside_fuel.prepare(self)
	parking.setup(self)
	var env := WorldEnvironment.new()
	var world := Environment.new()
	var sky_mat:=ProceduralSkyMaterial.new()
	world_env=world
	sky_surface=sky_mat
	sky_mat.sky_top_color=Color("#508cb6")
	sky_mat.sky_horizon_color=Color("#d0e0e6")
	sky_mat.ground_bottom_color=Color("#79796b")
	sky_mat.ground_horizon_color=Color("#d0d6d1")
	sky_mat.sun_angle_max=8.0
	var sky:=Sky.new()
	sky.radiance_size=Sky.RADIANCE_SIZE_64
	sky.sky_material=sky_mat
	world.background_mode=Environment.BG_SKY
	world.sky=sky
	world.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color=Color("#c9dbe8")
	world.ambient_light_energy=0.83
	env.environment = world
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -34, 0)
	sun.light_energy = 1.22
	sun.light_color=Color("#fff0d9")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)
	sun_light=sun
	art.cube(self,Vector3(0,-0.21,0),Vector3(RoadNetwork.MAP_BOUND*2.0+16.0,0.4,RoadNetwork.Z_BOUND*2.0+16.0),art.grass_mat)
	# Shared axes with physical bounds, graph and minimap.
	for axis in RoadNetwork.AXES:
		var wide:=RoadNetwork.wide_axis(float(axis))
		var z_axis_active:=absf(float(axis))<=RoadNetwork.Z_BOUND
		var half_width:=10.0 if wide else 7.0
		art.cube(self,Vector3(axis,0.01,0),Vector3(14,0.06,RoadNetwork.Z_BOUND*2.0),art.road_mat)
		if z_axis_active:
			art.cube(self,Vector3(0,0.02,axis),Vector3(RoadNetwork.MAP_BOUND*2.0,0.06,half_width*2.0),art.road_mat)
		for side in [-1,1]:
			for seg in RoadNetwork.Z_SEGMENTS:
				art.cube(self,Vector3(axis+side*8.15,0.07,seg),Vector3(2.25,0.16,64),art.stone_mat)
			if z_axis_active:
				for seg in RoadNetwork.SEGMENTS:
					art.cube(self,Vector3(seg,0.08,axis+side*(half_width+1.15)),Vector3(64,0.16,2.25),art.stone_mat)
		for seg in RoadNetwork.Z_SEGMENTS:
			for k in range(-28,29,8):
				art.road_mark(self,Vector3(axis,0.118,seg+k),Vector3(0.20,0.022,3.6),Color("#e5d7ad"))
		if not z_axis_active:
			continue
		for seg in RoadNetwork.SEGMENTS:
			for k in range(-28,29,8):
				art.road_mark(self,Vector3(seg+k,0.118,axis),Vector3(3.6,0.022,0.20),Color("#e5d7ad"))
				if wide:
					for side in [-1,1]:
						art.road_mark(self,Vector3(seg+k,0.118,axis+side*4.9),Vector3(3.6,0.022,0.18),Color("#f0eee4"))
						art.road_mark(self,Vector3(seg+k,0.118,axis+side*9.65),Vector3(7.5,0.022,0.17),Color("#e4e6e0"))
	# One signal and stop line per approach, shared by its parallel lanes.
	var mounts: Dictionary={}
	signal_last_mask.resize(roads.nodes.size())
	signal_last_mask.fill(-1)
	signal_axis_lenses.resize(roads.nodes.size()*2)
	for i in range(signal_axis_lenses.size()): signal_axis_lenses[i]=[]
	signal_green_material=art.material(Color("#6cdb96"),0.25,0.0,0.75)
	signal_red_material=art.material(Color("#e45445"),0.25,0.0,0.75)
	for edge in roads.edges:
		if int(edge["lane"])!=0:
			continue
		var d: int=edge["dir"]
		var node_id: int=edge["to"]
		var center: Vector3=roads.nodes[node_id]
		var forward:=roads.direction_vector(d)
		var right:=roads.right_vector(d)
		var wide_approach:=d%2==1 and RoadNetwork.wide_axis(center.z)
		var width:=9.7 if wide_approach else 6.4
		var cut:=roads.approach_cut(node_id,d)
		var stop_pos:=center-forward*(cut-1.4)+right*(width*0.5+0.2)
		var stop_size:=Vector3(width,0.024,0.24) if d%2==0 else Vector3(0.24,0.024,width)
		art.road_mark(self,stop_pos+Vector3(0,0.118,0),stop_size,Color("#f2f0e8"))
		for k in range(0,6 if wide_approach else 4):
			var stripe:=center-forward*(cut-3.2)+right*(0.8+float(k)*1.7)
			var stripe_size:=Vector3(0.88,0.022,1.7) if d%2==0 else Vector3(1.7,0.022,0.88)
			art.road_mark(self,stripe+Vector3(0,0.118,0),stripe_size,Color("#ebe8dc"))
		var lamp:=Node3D.new()
		lamp.position=center-forward*cut+right*(11.4 if wide_approach else 8.4)
		add_child(lamp)
		lamp.rotation.y=roads.heading(d)
		if not mounts.has(node_id):
			mounts[node_id]=[]
		mounts[node_id].append(lamp.transform)
		var lens:=art.oval(lamp,Vector3(0,3.73,0.25),Vector3(0.26,0.26,0.085),art.material(Color.RED,0.25,0.0,0.65))
		traffic_signals.append({"node":node_id,"dir":d,"lens":lens})
		signal_axis_lenses[node_id*2+d%2].append(lens)

	art.signal_hardware(self,mounts,mat(Color("#586168")),mat(Color("#253038")))
	# Varied masonry blocks, inset facades, shop fronts and rooftop details.
	for sx in [-1,1]:
		for sz in [-1,1]:
			for ix in range(3):
				for iz in range(3):
					var x: float = sx*(21.0+ix*23.0)
					var z: float = sz*(21.0+iz*23.0)
					var height := rng.randf_range(7.5,17.0)
					var variant:=rng.randi_range(0,4)
					if sx==1 and sz==-1 and ix==0 and iz==0:
						build_station()
					elif sx==-1 and sz==1 and ix==0 and iz==0:
						employment.build_shop(self)
					elif sx==-1 and sz==-1 and ix==0:
						taxi.building(self,z,iz)
					elif sx==1 and sz==1 and ix==0 and iz<2:
						taxi.public_services.build_facade(self,taxi,["medical","fire"][iz])
					else:
						art.decorate_building(self,x,z,height,sx,sz,variant,ix==0 or iz==0)
			for t in range(5):
				var z: float = sz*minf(15.0+16.0*t,70.0)
				var x: float = sx*11.6
				var planting:=Vector3(x,0,z)
				if parking.infrastructure(planting): continue
				if sx==1 and sz==1 and (absf(z-taxi.public_services.HOSPITAL.z)<8.5 or absf(z-taxi.public_services.FIRE_STATION.z)<8.5): continue
				if not RoadNetwork.roadside_clear(planting,2.2):
					continue
				vegetation_sites.append({"position":planting,"radius":2.2})
				cylinder(self,Vector3(x,1.0,z),0.18,2.0,Color("#705e49"))
				var crown := MeshInstance3D.new()
				var mesh := SphereMesh.new()
				mesh.radius=1.65
				mesh.height=3.3
				mesh.radial_segments=10
				mesh.rings=5
				crown.mesh=mesh
				crown.material_override=art.material(Color("#648252"),0.95)
				crown.position=Vector3(x,3.0,z)
				add_child(crown)
				art.oval(self,Vector3(x-0.74,2.95,z+0.30),Vector3(2.1,2.45,2.1),art.material(Color("#567445"),0.95))
				art.oval(self,Vector3(x+0.55,3.32,z-0.55),Vector3(2.0,2.15,2.0),art.material(Color("#799255"),0.95))
	build_outer_districts()
	social.build_geometry(self)
	build_street_lighting()
	art.street_details(self,parking)
	parking.build()
	city_venues.build(self,art)
	build_open_courtyard()
	fuel_stops.build()
	roadside_fuel.build_depot(self)
	city_space.collect(self)
	art.batch_static(self)
	patrol_car=PatrolVehicle.new()
	add_child(patrol_car)
	patrol_car.position=parking.pose("police")
	patrol_car.rotation.y=0.0
	patrol_car.setup_visuals(art)
	patrol_car.use_local_siren(true)
	patrol_car.city_space=city_space

# Every road segment has three fixtures; actual lights are recycled near the player.
# Static lamp bodies and lenses use shared materials so mobile geometry stays batched.
func build_open_courtyard() -> void:
	# A visible garden arch is traversable; its side piers are actual solids.
	var slab: Material=art.material(Color("#aeb1a2"),0.87)
	var stone: Material=art.material(Color("#677c75"),0.84)
	art.cube(self,Vector3(-33,0.088,23),Vector3(6,0.15,34),slab)
	for side in [-1.0,1.0]:
		art.cube(self,Vector3(-33+side*2.0,1.25,13.5),Vector3(0.72,2.5,1.05),stone)
	art.cube(self,Vector3(-33,2.75,13.5),Vector3(4.73,0.48,1.05),stone)
	# The handful of visible boundary rails describe the actual map-edge limit.
	for side in [-1.0,1.0]:
		art.cube(self,Vector3(side*RoadNetwork.MAP_BOUND,0.78,0),Vector3(0.18,1.36,RoadNetwork.Z_BOUND*2),stone)
		art.cube(self,Vector3(0,0.78,side*RoadNetwork.Z_BOUND),Vector3(RoadNetwork.MAP_BOUND*2,1.36,0.18),stone)

func build_street_lighting() -> void:
	lamp_surface=StandardMaterial3D.new()
	lamp_surface.albedo_color=Color("#eee4c9")
	lamp_surface.roughness=0.55
	lamp_surface.emission_enabled=true
	lamp_surface.emission=Color("#fff0cc")
	lamp_surface.emission_energy_multiplier=0.0
	var pole_mat:=art.material(Color("#59656a"),0.8)
	for axis_value in RoadNetwork.AXES:
		var axis:=float(axis_value)
		for segment_value in RoadNetwork.Z_SEGMENTS:
			var segment:=float(segment_value)
			for k in range(3):
				var along:=segment+float(k-1)*24.0
				var side:=1.0 if posmod(roundi(segment/42.0)+k,2)==0 else -1.0
				for direction in range(2):
					if direction==1:
						continue
					var lamp_side:= -signf(axis) if absf(axis)>160.0 else side
					var wide:=direction==1 and RoadNetwork.wide_axis(axis)
					var pole_offset:=13.0 if wide else 10.1
					var head_offset:=6.4 if wide else 3.9
					var pole:=Vector3(axis+lamp_side*pole_offset,0,along) if direction==0 else Vector3(along,0,axis+lamp_side*pole_offset)
					var head:=Vector3(axis+lamp_side*head_offset,5.50,along) if direction==0 else Vector3(along,5.50,axis+lamp_side*head_offset)
					var garage_shift:=parking.private_lamp_offset(pole)
					pole.z+=garage_shift
					head.z+=garage_shift
					if parking.infrastructure(pole):
						pole.z+=8.0
						if parking.infrastructure(pole): continue
					# Use no pole in a driving corridor, even near an intersection.
					if not RoadNetwork.roadside_clear(pole,0.15):
						continue
					art.cube(self,pole+Vector3(0,2.70,0),Vector3(0.17,5.4,0.17),pole_mat)
					var mid:=Vector3(pole.x,5.37,pole.z).lerp(Vector3(head.x,5.37,head.z),0.5)
					var arm_length:=pole_offset-head_offset
					art.cube(self,mid,Vector3(arm_length+0.2,0.15,0.15) if direction==0 else Vector3(0.15,0.15,arm_length+0.2),pole_mat)
					art.cube(self,head,Vector3(1.25,0.17,0.44) if direction==0 else Vector3(0.44,0.17,1.25),pole_mat)
					art.cube(self,head+Vector3(0,-0.14,0),Vector3(1.08,0.07,0.34) if direction==0 else Vector3(0.34,0.07,1.08),lamp_surface)
					street_light_sites.append(head+Vector3(0,-0.35,0))
	for axis_value in RoadNetwork.Z_AXES:
		var axis:=float(axis_value)
		for segment_value in RoadNetwork.SEGMENTS:
			var segment:=float(segment_value)
			for k in range(3):
				var along:=segment+float(k-1)*24.0
				var side:=1.0 if posmod(roundi(segment/42.0)+k,2)==0 else -1.0
				var wide:=RoadNetwork.wide_axis(axis)
				var pole_offset:=13.0 if wide else 10.1
				var head_offset:=6.4 if wide else 3.9
				var lamp_side:= -signf(axis) if absf(axis)>160.0 else side
				var pole:=Vector3(along,0,axis+lamp_side*pole_offset)
				var head:=Vector3(along,5.50,axis+lamp_side*head_offset)
				if not RoadNetwork.roadside_clear(pole,0.15):
					continue
				art.cube(self,pole+Vector3(0,2.70,0),Vector3(0.17,5.4,0.17),pole_mat)
				var mid:=Vector3(pole.x,5.37,pole.z).lerp(Vector3(head.x,5.37,head.z),0.5)
				art.cube(self,mid,Vector3(0.15,0.15,pole_offset-head_offset+0.2),pole_mat)
				art.cube(self,head,Vector3(0.44,0.17,1.25),pole_mat)
				art.cube(self,head+Vector3(0,-0.14,0),Vector3(0.34,0.07,1.08),lamp_surface)
				street_light_sites.append(head+Vector3(0,-0.35,0))
	for i in range(8):
		var light:=OmniLight3D.new()
		light.name="StreetLightPool_%d"%i
		light.omni_range=27.0
		light.omni_attenuation=1.0
		light.light_energy=2.1
		light.light_color=Color("#ffe7c0")
		light.shadow_enabled=false
		light.visible=false
		add_child(light)
		street_lights.append(light)

func update_street_lighting(enabled: bool) -> void:
	lamp_surface.emission_energy_multiplier=2.3 if enabled else 0.0
	var count:=mini(2 if effective_ultra() else [4,6,8][effective_quality()],street_light_sites.size()) if enabled and not indoors else 0
	var nearest: Array[Vector3]=[]
	if count>0:
		nearest.assign(street_light_sites)
		var focus:=officer.position
		nearest.sort_custom(func(a: Vector3,b: Vector3)->bool: return a.distance_squared_to(focus)<b.distance_squared_to(focus))
	for i in range(street_lights.size()):
		var light:=street_lights[i]
		if i<count:
			light.position=nearest[i]
			light.visible=true
		else:
			light.visible=false

func build_officer() -> void:
	officer=Node3D.new()
	add_child(officer)
	officer.position=Vector3(8.6,0.15,-13.0)
	var uniform:=art.material(Color("#293f55"),0.92)
	var dark:=art.material(Color("#202f40"),0.92)
	var skin:=art.material(Color("#b89278"),0.84)
	var belt:=art.material(Color("#242c32"),0.72)
	var badge:=art.material(Color("#b5a474"),0.44,0.3)
	role_jacket.append(art.oval(officer,Vector3(0,1.16,0),Vector3(0.54,0.65,0.33),uniform))
	role_trousers.append(art.oval(officer,Vector3(0,0.79,0),Vector3(0.43,0.26,0.32),dark))
	art.cube(officer,Vector3(0,0.78,0),Vector3(0.46,0.085,0.34),belt)
	art.cube(officer,Vector3(0,0.78,-0.181),Vector3(0.105,0.075,0.025),badge)
	police_only_avatar.append(art.cube(officer,Vector3(-0.13,1.23,-0.16),Vector3(0.075,0.095,0.02),badge))
	police_only_avatar.append(art.cube(officer,Vector3(0.11,1.26,-0.16),Vector3(0.15,0.045,0.02),belt))
	police_only_avatar.append(art.cube(officer,Vector3(0,1.22,0.17),Vector3(0.34,0.075,0.02),art.material(Color("#afbec7"),0.75)))
	art.taper(officer,Vector3(0,1.51,0),0.085,0.096,0.14,skin)

	for side in [-1,1]:
		var leg := Node3D.new()
		leg.position=Vector3(side*0.14,0.73,0)
		officer.add_child(leg)
		legs.append(leg)
		role_trousers.append(art.taper(leg,Vector3(0,-0.20,0),0.108,0.091,0.42,dark))
		role_trousers.append(art.taper(leg,Vector3(0,-0.49,0),0.091,0.066,0.31,dark))
		art.oval(leg,Vector3(0,-0.66,-0.065),Vector3(0.20,0.15,0.32),belt)
		var arm := Node3D.new()
		arm.position=Vector3(side*0.32,1.29,0)
		officer.add_child(arm)
		arms.append(arm)
		role_jacket.append(art.oval(arm,Vector3(0,-0.045,0),Vector3(0.20,0.23,0.21),uniform))
		role_jacket.append(art.taper(arm,Vector3(0,-0.22,0),0.083,0.063,0.32,uniform))
		role_jacket.append(art.taper(arm,Vector3(0,-0.40,0),0.063,0.052,0.15,uniform))
		art.oval(arm,Vector3(0,-0.52,0),Vector3(0.115,0.15,0.10),skin)
		police_only_avatar.append(art.cube(arm,Vector3(side*0.066,-0.08,0),Vector3(0.035,0.075,0.08),badge))
	art.oval(officer,Vector3(0,1.67,0),Vector3(0.26,0.30,0.25),skin)
	for side in [-1,1]:
		art.oval(officer,Vector3(side*0.13,1.66,0),Vector3(0.05,0.09,0.065),skin)
		art.oval(officer,Vector3(side*0.047,1.69,-0.122),Vector3(0.030,0.025,0.016),belt)
	art.oval(officer,Vector3(0,1.64,-0.135),Vector3(0.053,0.063,0.046),skin)
	police_only_avatar.append(art.taper(officer,Vector3(0,1.82,0),0.175,0.15,0.09,dark))
	police_only_avatar.append(art.oval(officer,Vector3(0,1.86,0),Vector3(0.36,0.105,0.34),uniform))
	police_only_avatar.append(art.oval(officer,Vector3(0,1.78,-0.14),Vector3(0.29,0.035,0.19),belt))
	police_only_avatar.append(art.cube(officer,Vector3(0,1.815,-0.169),Vector3(0.065,0.045,0.025),badge))

	baton=Node3D.new()
	arms[1].add_child(baton)
	baton.position=Vector3(0,-0.52,-0.07)
	baton.rotation.x=PI/2.0
	for i in range(5):
		art.cube(baton,Vector3(0,float(i)*0.075,0),Vector3(0.046,0.075,0.046),art.material(Color("#f4f5ec") if i%2==0 else Color("#303b42"),0.65))
	baton.visible=false
	regulator_marker=MeshInstance3D.new()
	regulator_marker.name="RegulatorSafeCircle"
	var ring:=TorusMesh.new()
	ring.inner_radius=0.89
	ring.outer_radius=REGULATOR_RING_RADIUS
	ring.rings=32
	ring.ring_segments=8
	regulator_marker.mesh=ring
	var ring_material:=StandardMaterial3D.new()
	ring_material.albedo_color=Color("#39edf4")
	ring_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	# Opaque, compressed band: all of its lower face clears the overlapping roads.
	regulator_marker.scale.y=0.16
	regulator_marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	regulator_marker.material_override=ring_material
	regulator_marker.visible=false
	add_child(regulator_marker)
	# One little 3D pointer gives the flat ring a readable silhouette from a low windshield.
	# It has no input, collision or lighting and disappears at the standing point.
	var pointer:=CylinderMesh.new()
	pointer.top_radius=0.29
	pointer.bottom_radius=0.035
	pointer.height=0.52
	pointer.radial_segments=4
	pointer.rings=0
	regulator_approach=MeshInstance3D.new()
	regulator_approach.name="RegulatorApproachPointer"
	regulator_approach.mesh=pointer
	regulator_approach.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	regulator_approach.material_override=ring_material
	regulator_approach.visible=false
	add_child(regulator_approach)
	camera=Camera3D.new()
	camera.fov=65
	camera.far=220.0
	add_child(camera)
	camera.make_current()

func car_model(color: Color, police: bool=false, style: int=0, plate: String="AZ 10-AA-001", hinged: bool=false) -> Node3D:
	var n:=Node3D.new()
	add_child(n)
	art.make_vehicle(n,color,style,police,plate,hinged)
	if not police:
		art.optimize_civilian(n)
	return n

# Each car owns a directed edge or its reserved intersection connector.
func build_traffic() -> void:
	for edge in roads.edges:
		if cars.size()>=RoadNetwork.CIVILIAN_COUNT:
			break
		var eid: int=edge["id"]
		# Retain the original 24 cars and spread 24 more across the outer lanes.
		if eid>=24 and posmod(eid-24,2)!=0:
			continue
		var id:=cars.size()
		var color: Color=COLORS[id%COLORS.size()]
		var plate: String="AZ %02d-AB-%03d"%[10+id%4,100+id*31]
		var node:=car_model(color,false,id%3,plate)
		drive_obstacles.append(node)
		cars.append({"node":node,"id":id,"edge":eid,"next_edge":-1,"s":12.0+float((id*13)%28),"turning":false,"speed":0.0,"desired":rng.randf_range(10.0,19.4),"peak":0.0,"state":"drive","license":rng.randf()>0.18,"insurance":rng.randf()>0.22,"plate":plate,"hops":0,"turns":0})
		var c: Dictionary=cars.back()
		c.merge(Rulebook.profile(id),true)
		var personality:=id%3
		c["personality"]=personality
		c["desired"]=[10.8,14.1,19.2][personality]+rng.randf_range(-0.5,0.5)
		c["red_light"]=false
		c["red_junction"]=-1
		c["yield_offset"]=0.0
		c["recheck_after"]=0.0
		c.merge(PoliceRecords.profile(id),true)
		update_car(c)
	stopped_marker=cylinder(self,Vector3(0,0.1,0),1.6,0.025,Color("#f0c86d"))
	stopped_marker.visible=false

func is_ambient_patrol(c: Dictionary) -> bool:
	return String(c.get("service_role",""))=="ambient_patrol"

func motorcycle_model() -> Node3D:
	var unit:=Node3D.new()
	add_child(unit)
	var rubber: Material=art.material(Color("#20262a"),0.94)
	var paint: Material=art.material(Color("#e7ecf0"),0.35)
	var blue: Material=art.material(Color("#285eab"),0.45)
	var uniform: Material=art.material(Color("#293f55"),0.85)
	for z in [-0.83,0.83]:
		var tire:=art.taper(unit,Vector3(0,0.34,z),0.34,0.34,0.18,rubber)
		tire.rotation.z=PI*0.5
	art.oval(unit,Vector3(0,0.75,-0.18),Vector3(0.48,0.45,1.05),paint)
	art.cube(unit,Vector3(0,0.78,0.48),Vector3(0.45,0.18,0.65),blue)
	art.oval(unit,Vector3(0,1.19,0.20),Vector3(0.47,0.62,0.38),uniform)
	art.oval(unit,Vector3(0,1.64,0.12),Vector3(0.32,0.34,0.32),paint)
	art.cube(unit,Vector3(0,1.04,-0.65),Vector3(0.72,0.08,0.10),rubber)
	return unit

func configure_city_traffic() -> void:
	# Convert reserved traffic slots to patrol units while retaining stable IDs.
	if not ambient_patrol_ids.is_empty():
		return
	for i in range(mini(cars.size(),RoadNetwork.CIVILIAN_COUNT)):
		var c: Dictionary=cars[i]
		# Small, bounded differences; all drivers retain the same collision checks.
		c["driver_style"]=posmod(i,3)
	for i in range(AMBIENT_PATROL_COUNT):
		var index:=RoadNetwork.CIVILIAN_COUNT-AMBIENT_PATROL_COUNT+i
		if index<0 or index>=cars.size():
			continue
		var c: Dictionary=cars[index]
		if c["state"]!="drive" or c.has("service_role"):
			continue
		var old:=c["node"] as Node3D
		var plate: String="DPS %02d"%(i+1)
		var motorcycle:=i>=AMBIENT_PATROL_COUNT-2
		var unit:=motorcycle_model() if motorcycle else car_model(Color("#e7ecf0"),true,1,plate,true)
		c["unit_kind"]="motorcycle" if motorcycle else "car"
		if motorcycle:
			plate="MOTO %02d"%(i+1)
		unit.position=old.position
		unit.rotation=old.rotation
		drive_obstacles.erase(old)
		drive_obstacles.append(unit)
		remove_child(old)
		old.queue_free()
		c["node"]=unit
		c["plate"]=plate
		c["service_role"]="ambient_patrol"
		c["driver_style"]=0
		c["personality"]=0
		c["desired"]=12.0
		c["fleeing"]=false
		c["red_light"]=false
		c["red_junction"]=-1
		c["peak"]=0.0
		c["recheck_after"]=1.0e9
		c["patrol_goals"]=AMBIENT_PATROL_CIRCUITS[i].duplicate()
		c["patrol_goal_index"]=0
		c["patrol_visits"]=0
		if not c["turning"] and int(c.get("change_to",-1))<0:
			c["next_edge"]=-1
		ambient_patrol_ids.append(index)

func ambient_next_edge(c: Dictionary) -> int:
	if transfers.jobs.has(int(c["id"])):
		return transfers.next_edge(roads,c)
	var current:=int(c["edge"])
	var goals: Array=c["patrol_goals"]
	var index:=int(c["patrol_goal_index"])
	if current==int(goals[index]):
		index=posmod(index+1,goals.size())
		c["patrol_goal_index"]=index
		c["patrol_visits"]=int(c["patrol_visits"])+1
	var path:=NavigationAssist.lane_route(roads,current,int(goals[index]))
	return int(path[0]) if not path.is_empty() else roads.route_next(current,int(c["id"])+int(c["hops"]))

func driver_following_gap(c: Dictionary) -> float:
	var base:=following_gap(float(c["speed"]))
	var style:=int(c.get("driver_style",-1))
	if style==0:
		return clampf(base+1.0,GAP,14.0)
	if style==2:
		return clampf(base-0.5,GAP,13.0)
	return base

func driver_acceleration(c: Dictionary) -> float:
	match int(c.get("driver_style",-1)):
		0: return 2.4
		2: return 3.1
		_: return 2.8

func lane_has_incident(edge_id: int) -> bool:
	for other in traffic_index.on_lane(edge_id,cars):
		if other["state"]=="incident" and RoadNetwork.occupies(other,edge_id):
			return true
	return false

func incident_detour(c: Dictionary,preferred: int) -> int:
	if c.has("service_role") or c.get("fleeing",false) or preferred<0:
		return preferred
	if zone_events.crash_edge(preferred):
		var parallel:=roads.parallel(preferred)
		if parallel>=0 and parallel in roads.choices(int(c.edge)) and not lane_has_incident(parallel) and first_on_edge(parallel)>=GAP+1.0:
			return parallel
	if not dispatch.active() or not lane_has_incident(preferred):
		return preferred
	for option in roads.choices(int(c["edge"])):
		if option!=preferred and not lane_has_incident(option) and first_on_edge(option)>=GAP+1.0:
			return option
	return preferred

func choose_traffic_edge(c: Dictionary) -> int:
	if is_ambient_patrol(c):
		return ambient_next_edge(c)
	var preferred:=roads.route_next(int(c["edge"]),rng.randi_range(0,1000000))
	var alternative:=incident_detour(c,preferred)
	if alternative!=preferred:
		incident_detours+=1
	return alternative

func car_pose(c: Dictionary,s: float,override_offset: float=-1.0,change_progress: float=-1.0) -> Dictionary:
	if c["turning"]:
		return roads.connector_pose(int(c["edge"]),int(c["next_edge"]),s)
	var pose:=roads.edge_pose(int(c["edge"]),s)
	var to_id:=int(c.get("change_to",-1))
	if to_id>=0:
		var progress:=clampf(float(c.get("change_progress",0.0)) if change_progress<0.0 else change_progress,0.0,1.0)
		var eased:=progress*progress*(3.0-2.0*progress)
		var dest:=roads.edge_pose(to_id,s)
		pose["position"]=(pose["position"] as Vector3).lerp(dest["position"],eased)
	var offset:=float(c.get("yield_offset",0.0)) if override_offset<0.0 else override_offset
	var direction: int=roads.edges[int(c["edge"])]["dir"]
	pose["position"]=(pose["position"] as Vector3)+roads.right_vector(direction)*offset
	return pose

func update_car(c: Dictionary) -> void:
	apply_car_pose(c,car_pose(c,float(c["s"])))

func apply_car_pose(c: Dictionary,pose: Dictionary) -> void:
	var node:=c["node"] as Node3D
	var next_pos: Vector3=pose["position"]
	var next_yaw: float=pose["yaw"]
	if node.position!=next_pos:
		node.position=next_pos
	if absf(wrapf(node.rotation.y-next_yaw,-PI,PI))>0.00001:
		node.rotation.y=next_yaw

func first_on_edge(id: int,exclude: int=-1) -> float:
	var first:=float(roads.edges[id]["length"])+GAP
	for other in traffic_index.on_lane(id,cars):
		if int(other["id"])!=exclude and RoadNetwork.occupies(other,id):
			first=minf(first,float(other["s"]))
	return first

func following_gap(speed: float) -> float:
	return clampf(6.5+maxf(0.0,speed)*0.27+(1.0 if climate.rush_hour() else 0.0),GAP,13.0)

func leader_limit(c: Dictionary) -> float:
	var id: int=c["edge"]
	var progress: float=c["s"]
	var to_id:=int(c.get("change_to",-1))
	var end: float=roads.edges[id]["length"]
	var gap:=driver_following_gap(c)
	# An assisted patrol car is not in the civilian lane index. Reserve normal
	# following space for the rear of the car as it starts turning, too.
	if navigation.active and (navigation.edge==id or navigation.edge==to_id):
		var patrol_s:=float(roads.edges[navigation.edge]["length"]) if navigation.turning else navigation.s
		if patrol_s>progress:
			end=minf(end,patrol_s-gap)
	for other in traffic_index.on_lane(id,cars):
		if other["id"]!=c["id"] and float(other["s"])>progress and RoadNetwork.occupies(other,id):
			end=minf(end,float(other["s"])-gap)
	if to_id>=0:
		for other in traffic_index.on_lane(to_id,cars):
			if other["id"]!=c["id"] and float(other["s"])>progress and RoadNetwork.occupies(other,to_id):
				end=minf(end,float(other["s"])-gap)
	return maxf(progress,end)

func pose_clear(c: Dictionary,s: float,override_offset: float=-1.0,change_progress: float=-1.0) -> bool:
	return car_pose_clear(c,car_pose(c,s,override_offset,change_progress))

func car_pose_clear(c: Dictionary,pose: Dictionary) -> bool:
	var pos: Vector3=pose["position"]
	var angle: float=pose["yaw"]
	var moving_body:=c.get("node") as Node3D
	if not driving and not indoors and CitySpace.vehicle_person(pos,angle,officer.position):
		return false
	if is_instance_valid(moving_body) and not driving and not indoors and CitySpace.sweep_hits_person(moving_body.position,moving_body.rotation.y,pos,angle,officer.position):
		return false
	for body in moving_contacts:
		if body.visible and CitySpace.vehicle_person(pos,angle,body.position): return false
	for parked in parked_bodies:
		if is_instance_valid(parked) and parked.visible and patrol_car.overlaps(pos,angle,parked): return false
	if not city_space.box_clear(pos,angle,1.10,2.25):
		return false
	if population.blocks_vehicle(pos,angle):
		return false
	if pos.distance_squared_to(patrol_car.position)<36.0 and patrol_car.overlaps(pos,angle,patrol_car):
		return false
	for other in traffic_index.near(pos,cars):
		if other["id"]==c["id"] or other["state"]=="impounded":
			continue
		var node:=other["node"] as Node3D
		if pos.distance_squared_to(node.position)<36.0 and patrol_car.overlaps(pos,angle,node):
			return false
	return true

func active_emergency_body() -> Node3D:
	if response_id<0 or response_id>=cars.size() or response_role not in ["ambulance","fire"] or response_arrived:
		return null
	var c: Dictionary=cars[response_id]
	return c["node"] as Node3D if c["state"]=="drive" else null

func priority_body_ahead(c: Dictionary,body: Node3D) -> bool:
	var edge: Dictionary=roads.edges[int(c["edge"])]
	var forward:=roads.direction_vector(int(edge["dir"]))
	var right:=roads.right_vector(int(edge["dir"]))
	var delta: Vector3=(c["node"] as Node3D).position-body.position
	var behind:=delta.dot(forward)
	var heading:=Vector3(-sin(body.rotation.y),0,-cos(body.rotation.y))
	var holding: bool=float(c.get("yield_offset",0.0))>0.15 and behind>=-8.0
	return (behind>0.0 or holding) and behind<42.0 and absf(delta.dot(right))<8.0 and heading.dot(forward)>0.55

func wants_yield(c: Dictionary) -> bool:
	if (c.has("service_role") and not is_ambient_patrol(c)) or c["turning"] or c["state"]!="drive" or c.get("fleeing",false) or int(c.get("change_to",-1))>=0:
		return false
	var edge: Dictionary=roads.edges[int(c["edge"])]
	var s: float=c["s"]
	if s<2.0 or s>float(edge["length"])-9.0:
		return false
	if patrol_car.siren_on and priority_body_ahead(c,patrol_car):
		return true
	var unit:=active_emergency_body()
	if is_instance_valid(unit) and priority_body_ahead(c,unit): return true
	var reserve:=service_radio.priority_vehicle()
	return is_instance_valid(reserve) and priority_body_ahead(c,reserve)

func update_yield(c: Dictionary,dt: float) -> bool:
	if c["turning"]:
		c["yield_offset"]=0.0
		return false
	var wanted:=wants_yield(c)
	var previous:=float(c.get("yield_offset",0.0))
	var desired:=1.8 if wanted else 0.0
	var candidate:=move_toward(previous,desired,dt*1.35)
	# Check the side near the current footprint and just ahead. Never nudge
	# into an occupied shoulder or begin a new lane change to make room.
	var free_head: float=minf(float(roads.edges[int(c.edge)].length)-0.2,float(c.s)+1.25)
	if absf(candidate-previous)>0.00001 and pose_clear(c,float(c["s"]),candidate) and (not wanted or pose_clear(c,free_head,candidate)):
		c["yield_offset"]=candidate
		if previous<0.15 and candidate>=0.15 and wanted:
			yield_events+=1
		update_car(c)
	return wanted and float(c.get("yield_offset",0.0))>=0.18

func body_priority_at(body: Node3D,junction: int) -> bool:
	var delta: Vector3=roads.nodes[junction]-body.position
	var heading:=Vector3(-sin(body.rotation.y),0,-cos(body.rotation.y))
	return delta.length_squared()<22.0*22.0 and (delta.length_squared()<10.0*10.0 or delta.dot(heading)>0.0)

func patrol_priority_at(junction: int) -> bool:
	if patrol_car.siren_on and body_priority_at(patrol_car,junction):
		return true
	var unit:=active_emergency_body()
	return is_instance_valid(unit) and body_priority_at(unit,junction)

func waiting_behind_leader(c: Dictionary) -> bool:
	# The first car at the stop line must be able to leave on green. A siren
	# cannot reserve its own approach while the patrol is queued behind it.
	if not patrol_car.siren_on or not navigation.active or navigation.turning:
		return false
	if int(c["edge"])!=navigation.edge or float(c["s"])<=navigation.s:
		return false
	return not is_instance_valid(active_emergency_body())

func oncoming_body(c: Dictionary,unit: Node3D) -> bool:
	var node:=c["node"] as Node3D
	var delta:=unit.position-node.position
	var direction:=roads.direction_vector(int(roads.edges[int(c["edge"])]["dir"]))
	var heading:=Vector3(-sin(unit.rotation.y),0,-cos(unit.rotation.y))
	return delta.length_squared()<625.0 and delta.dot(direction)>0.0 and absf(delta.dot(roads.right_vector(int(roads.edges[int(c["edge"])]["dir"]))))<8.0 and heading.dot(direction)<-0.55

func priority_oncoming(c: Dictionary) -> bool:
	if (c.has("service_role") and not is_ambient_patrol(c)) or c.get("fleeing",false) or c["turning"]:
		return false
	if patrol_car.siren_on and oncoming_body(c,patrol_car):
		return true
	var unit:=active_emergency_body()
	if is_instance_valid(unit) and oncoming_body(c,unit): return true
	var reserve:=service_radio.priority_vehicle()
	return is_instance_valid(reserve) and oncoming_body(c,reserve)

func may_run_red(c: Dictionary) -> bool:
	return not c.has("service_role") and int(c.get("personality",0))==2 and posmod(int(c["id"])+int(c["hops"]),3)==0

func record_signal_entry(c: Dictionary,junction: int,green_now: bool) -> void:
	if junction==roads.manual_node and green_now:
		traffic_passed+=1
	if not green_now:
		c["red_light"]=true
		c["red_junction"]=junction
		red_events+=1

func may_enter_junction(c: Dictionary,junction: int,direction: int) -> bool:
	if not roads.junction_available(junction) or population.junction_blocked(junction) or float(c["yield_offset"])>=0.025:
		return false
	# Patrols and civilian traffic honor the central officer's manual phase.
	if not roads.green(junction,direction,clock) and (junction==roads.manual_node or not may_run_red(c)):
		return false
	if not ((c.has("service_role") and not is_ambient_patrol(c)) or c.get("fleeing",false) or not patrol_priority_at(junction) or waiting_behind_leader(c)):
		return false
	return first_on_edge(int(c["next_edge"]))>=GAP+1.0

func advance_car(c: Dictionary,dt: float,traffic_factor: float=-1.0,flow_factor: float=-1.0) -> void:
	if c["state"]=="impounded":
		try_replace_impounded(c)
		return
	if c["state"] in ["parked","incident"]:
		c["speed"]=0.0
		return
	if int(c.get("change_to",-1))>=0:
		advance_lane_change(c,dt)
		return
	if c.has("service_role") and not is_ambient_patrol(c) and not c["turning"]:
		prepare_response_route(c)
	var edge: Dictionary=roads.edges[int(c["edge"])]
	var s: float=c["s"]
	var limit: float=c["desired"]
	if c.get("fleeing",false):
		var escape_speed: float=19.0+float(pursuit.behavior)*0.65 if pursuit.active() and int(pursuit.target)==int(c["id"]) else 19.0
		limit=maxf(limit,escape_speed)
	limit*=traffic_factor if traffic_factor>=0.0 else climate.traffic_factor()
	if not c.has("service_role") and not c.get("fleeing",false):
		limit*=flow_factor if flow_factor>=0.0 else climate.flow_factor()
	var end: float=edge["length"]
	var junction: int=edge["to"]
	limit*=zone_events.queue_pressure(c)
	var yielding:=update_yield(c,dt)
	if yielding:
		limit=minf(limit,maxf(3.8,minf(8.2,limit*0.58)))
	elif priority_oncoming(c):
		# No brake-to-zero wall in an adjacent lane. Longitudinal clearance
		# and the normal signal/leader logic can still stop a genuine conflict.
		limit=minf(limit,8.0)
	elif not c["turning"] and try_lane_change(c):
		advance_lane_change(c,dt)
		return
	if c["turning"]:
		end=float(roads.connectors[roads.connector_key(int(c["edge"]),int(c["next_edge"]))]["length"])
		limit=minf(limit,7.5)
	else:
		if int(c["next_edge"])<0:
			c["next_edge"]=choose_traffic_edge(c)
	var stop_at:=end if c["turning"] else leader_limit(c)
	if not c["turning"] and transfers.jobs.has(int(c["id"])):
		stop_at=minf(stop_at,transfers.stop_limit(c))
	# Slow down near the junction whether proceeding or waiting.
	if not c["turning"] and end-s<12.0:
		limit=minf(limit,8.0)
	var target:=minf(limit,sqrt(maxf(0.0,2.0*5.0*(stop_at-s))))
	c["speed"]=move_toward(float(c["speed"]),target,(6.5 if target<float(c["speed"]) else driver_acceleration(c))*dt)
	var candidate:=minf(s+float(c["speed"])*dt,stop_at)
	# Reuse the exact transform checked against the current traffic snapshot.
	var accepted: Dictionary
	if candidate>s+0.00001:
		var proposed:=car_pose(c,candidate)
		if car_pose_clear(c,proposed):
			accepted=proposed
			c["s"]=candidate
		else:
			c["speed"]=0.0
	else:
		c["speed"]=0.0
	if float(c["s"])>=stop_at-0.001 and stop_at<end-0.005:
		c["speed"]=0.0
	c["peak"]=maxf(float(c["peak"]),float(c["speed"])*3.6)
	if float(c["s"])>=end-0.015:
		# Exact endpoints are shared. No wrap or teleport to another road.
		c["s"]=end
		if c["turning"]:
			if first_on_edge(int(c["next_edge"]))>=GAP:
				roads.release(junction,int(c["id"]))
				var next: Dictionary=roads.edges[int(c["next_edge"])]
				if next["dir"]!=edge["dir"]:
					turning_transitions+=1
					c["turns"]=int(c["turns"])+1
				route_transitions+=1
				c["hops"]=int(c["hops"])+1
				c["edge"]=c["next_edge"]
				c["next_edge"]=-1
				c["s"]=0.0
				c["turning"]=false
			else:
				c["speed"]=0.0
		elif may_enter_junction(c,junction,int(edge["dir"])):
			record_signal_entry(c,junction,roads.green(junction,int(edge["dir"]),clock))
			c["yield_offset"]=0.0
			roads.reserve(junction,int(c["id"]))
			c["turning"]=true
			c["s"]=0.0
		else:
			c["speed"]=0.0
		update_car(c)
	elif not accepted.is_empty():
		apply_car_pose(c,accepted)

func stationary_traffic_owned(id: int) -> bool:
	if id==stopped_car or (dispatch.active() and id in [dispatch.target,incident_secondary]): return true
	if service_radio!=null and service_radio.owns_police_target(id): return true
	if id==response_id or transfers.jobs.has(id): return true
	for job in crew_radio_jobs.values():
		if int(job.get("target",-1))==id: return true
	for event in zone_events.running.values():
		if event.kind=="crash" and id in [int(event.front),int(event.rear)]: return true
	return false

func normalize_abandoned_stops() -> void:
	if clock<next_traffic_owner_check: return
	next_traffic_owner_check=clock+1.0
	if stopped_car>=0 and stopped_car<cars.size():
		var c: Dictionary=cars[stopped_car]
		var body: Node3D=c.node
		var away:=indoors or officer.position.distance_squared_to(body.position)>ABANDONED_STOP_RADIUS_SQ
		var clear_to_release:=not custody.active() and not field_support.active() and not tablet_open
		if bool(c.turning) or (away and clear_to_release):
			if abandoned_stop_since<0.0: abandoned_stop_since=clock
			if c.turning or clock-abandoned_stop_since>=ABANDONED_STOP_SECONDS:
				c.state="drive"
				c.speed=0.0
				c.recheck_after=clock+12.0
				if selected==stopped_car: selected=-1
				stopped_car=-1
				examined=false
				checked_groups.clear()
				charges.clear()
				abandoned_stop_since=-1.0
				notice="Оставленная проверка закрыта без штрафа. Машина продолжает движение."
				update_hud()
		else: abandoned_stop_since=-1.0
	else: abandoned_stop_since=-1.0
	for car in cars:
		var id:=int(car.id)
		if car.state not in ["parked","incident"] or stationary_traffic_owned(id):
			stationary_unowned_since.erase(id)
			continue
		if not stationary_unowned_since.has(id):
			stationary_unowned_since[id]=clock
		elif clock-float(stationary_unowned_since[id])>=OWNERLESS_STOP_SECONDS:
			# Release only the frozen state. Lane, pose, ID and any legitimately
			# occupied connector lock are kept; normal physics drives it clear.
			car.state="drive"
			car.speed=0.0
			car.recheck_after=clock+12.0
			stationary_unowned_since.erase(id)
	# Positive owners are traffic IDs. Negative IDs belong to the independent
	# player/responder navigators and must never be swept by this reconciler.
	for junction in roads.owners.keys():
		var owner:=int(roads.owners[junction])
		if owner<0: continue
		if owner>=cars.size() or not bool(cars[owner].turning) or int(roads.edges[int(cars[owner].edge)].to)!=int(junction):
			roads.release(int(junction),owner)

func advance_traffic(dt: float) -> void:
	var started_usec:=Time.get_ticks_usec()
	clock+=dt
	if not test_mode and not route_qa and not preview_mode: normalize_abandoned_stops()
	if roads.manual_node>=0 and (driving or indoors or clock-traffic_started>=90.0 or officer.position.distance_to(roads.nodes[roads.manual_node])>24.0):
		finish_traffic_control(false)
	traffic_priority_units.clear()
	if patrol_car.siren_on:
		traffic_priority_units.append(patrol_car)
	var emergency:=active_emergency_body()
	if is_instance_valid(emergency):
		traffic_priority_units.append(emergency)
	var reserve:=service_radio.priority_vehicle()
	if is_instance_valid(reserve): traffic_priority_units.append(reserve)
	var traffic_factor:=climate.traffic_factor()
	var flow_factor:=climate.flow_factor()
	traffic_index.begin(cars)
	# Cars do not move during the pedestrian pass; reuse the exact vehicle grid.
	population.player_body=officer if not driving and not indoors else null
	population.tick(dt,clock,roads,cars,patrol_car,traffic_priority_units,clampf(traffic_factor,0.85,1.0),traffic_index)
	population.begin_vehicle_pass()
	# Finish reserved crossings first, then process each lane front-to-back.
	traffic_order.assign(cars)
	traffic_order.sort_custom(func(a: Dictionary,b: Dictionary)->bool:
		if a["turning"]!=b["turning"]:
			return bool(a["turning"])
		if a["edge"]==b["edge"]:
			return float(a["s"])>float(b["s"])
		return int(a["edge"])<int(b["edge"]))
	for car in traffic_order:
		if car["state"]=="impounded":
			try_replace_impounded(car)
			traffic_index.insert(car)
			continue
		var old_cell:=traffic_index.cell((car["node"] as Node3D).position)
		var old_edge: int=-1 if car["turning"] else int(car["edge"])
		var old_change:=int(car.get("change_to",-1)) if old_edge>=0 else -1
		advance_car(car,dt,traffic_factor,flow_factor)
		traffic_index.relocate(car,old_cell,old_edge,old_change)
	traffic_index.finish()
	population.end_vehicle_pass()
	update_escort_duty()
	update_dispatched_alerts()
	traffic_ticks+=1
	update_signal_lenses(clock)
	patrol_car.doors.tick(dt,absf(patrol_car.speed)>0.55)
	transfers.tick(self,dt)
	update_response(dt)
	service_radio.update(dt)
	roadside_fuel.step(dt)
	if is_instance_valid(impulse_marker.fx): impulse_marker.tick()
	if not test_mode and not preview_mode: zone_events.tick(dt,zone_events_automatic and not radio_panel.visible)
	update_field_support(dt)
	update_custody(dt)
	update_pursuit(dt)
	update_dispatch(dt)
	if not (test_mode or preview_mode or route_qa or application_suspended):
		city_conflict.tick(dt,clock,officer.position,not indoors)
	var elapsed_usec:=Time.get_ticks_usec()-started_usec
	perf_samples+=1
	perf_worst_usec=maxi(perf_worst_usec,elapsed_usec)
	if elapsed_usec>16667:
		perf_slow_ticks+=1

# Recalculate the authoritative logical mask every tick (after the pedestrian
# pass); the previous mask is used for render changes only, never for traffic.
func update_signal_lenses(at: float) -> void:
	for node_id in range(signal_last_mask.size()):
		var now:=traffic_signal_mask(node_id,at)
		var previous:=signal_last_mask[node_id]
		if now==previous: continue
		signal_last_mask[node_id]=now
		var changed: int=3 if previous<0 else now^previous
		var base:=node_id*2
		if changed&1:
			for lens: MeshInstance3D in signal_axis_lenses[base]:
				lens.material_override=signal_green_material if (now&1)!=0 else signal_red_material
				signal_updates+=1
		if changed&2:
			for lens: MeshInstance3D in signal_axis_lenses[base+1]:
				lens.material_override=signal_green_material if (now&2)!=0 else signal_red_material
				signal_updates+=1

# Two bits represent the NS and EW phases; pedestrian priority still wins.
func traffic_signal_mask(node_id: int,at: float) -> int:
	return 0 if population.junction_blocked(node_id) else roads.green_mask(node_id,at)

func effective_quality() -> int:
	return frame_budget.limit if graphics_auto else clampi(quality,0,2)

func effective_ultra() -> bool:
	return not graphics_auto and ultra_low

func initialize_graphics() -> void:
	# Same startup path on mobile and desktop. A saved manual profile wins
	# before the first frame; the adaptive cap starts at High only if enabled.
	frame_budget.configure(graphics_auto,graphics_floor)
	frame_stamp_usec=0
	apply_quality()

func apply_quality() -> void:
	quality=clampi(quality,0,2)
	var render_quality:=effective_quality()
	var ultra:=effective_ultra()
	sun_light.shadow_enabled=render_quality>0
	sun_light.directional_shadow_max_distance=[0.0,30.0,52.0][render_quality]
	camera.far=75.0 if ultra else [100.0,140.0,180.0][render_quality]
	Engine.max_fps=30 if ultra else [30,45,60][render_quality]
	# Scale only 3D rendering on actual Android; keep HUD at native resolution.
	if OS.get_name()=="Android":
		get_viewport().scaling_3d_scale=0.5 if ultra else [0.65,0.85,1.0][render_quality]
	for c in cars:
		if not c.has("service_role"):
			art.set_civilian_range(c["node"],18.0 if ultra else [28.0,40.0,55.0][render_quality])

func cycle_quality() -> void:
	if graphics_auto:
		graphics_auto=false
		notice="Ручная графика: сохранённое качество восстановлено."
	elif ultra_low:
		ultra_low=false
		quality=0
	elif quality==2:
		ultra_low=true
		quality=0
	else:
		quality+=1
	commit_graphics_choice()

func cycle_graphics_mode() -> void:
	if not graphics_auto:
		graphics_auto=true
		graphics_floor=0
		notice="Автографика включена · минимум Low."
	elif graphics_floor==0:
		graphics_floor=1
		notice="Автографика · минимум Med."
	else:
		graphics_auto=false
		notice="Ручная графика: сохранённое качество восстановлено."
	commit_graphics_choice()

func commit_graphics_choice() -> void:
	initialize_graphics()
	apply_climate()
	if not test_mode and not preview_mode: save_profile()
	update_hud()

func observe_graphics_frame(seconds: float) -> bool:
	if not graphics_auto or not frame_budget.observe(seconds): return false
	apply_quality()
	apply_climate()
	update_hud()
	return true

func cycle_sensitivity() -> void:
	sensitivity=1.0 if sensitivity<0.85 else (1.4 if sensitivity<1.2 else 0.7)
	if not test_mode:
		save_profile()
	update_hud()

func toggle_view() -> void:
	first_person=not first_person
	pitch=0.10 if first_person else 0.33
	update_camera(1.0)
	update_hud()

func reset_view() -> void:
	yaw=patrol_car.rotation.y if driving else officer.rotation.y
	pitch=0.10 if first_person else 0.33
	camera_distance=8.0 if driving else 6.5
	update_camera(1.0)

func clear_touches() -> void:
	joy_id=NO_TOUCH
	joy_vector=Vector2.ZERO
	wheel_angle=0.0
	look_touches.clear()
	action_touches.clear()
	player_gear.intent.clear()
	radio_primary_intents.clear()
	radio_finger=NO_TOUCH
	radio_dragging=false
	held.clear()
	if is_instance_valid(dash):
		dash.release_controls()
	if is_instance_valid(overlay):
		overlay.joy_vector=Vector2.ZERO
		overlay.queue_redraw()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_RESUMED]: service_door.dismiss()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:
		if is_instance_valid(player_gear.anchor):
			player_gear.cancel_active()
			player_gear.expanded=false
			player_gear.refresh()
		desktop_service_press=null
		if what==NOTIFICATION_APPLICATION_PAUSED:
			application_suspended=true
		clear_touches()
		frame_stamp_usec=0
		frame_budget.reset_window()
		if is_instance_valid(dash):
			dash.update_mirror(0.0)
		if is_instance_valid(ui) and not test_mode and not preview_mode and not profile_saved_on_background:
			save_profile()
			profile_saved_on_background=true
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN or what==NOTIFICATION_APPLICATION_RESUMED:
		if what==NOTIFICATION_APPLICATION_RESUMED:
			application_suspended=false
		profile_saved_on_background=false
		frame_stamp_usec=0
		frame_budget.reset_window()
		clear_touches()
		if is_instance_valid(overlay):
			layout_hud()

func _process(dt: float) -> void:
	service_door.advance(dt)
	if not graphics_auto or test_mode or preview_mode or application_suspended or not is_instance_valid(dash):
		return
	var now:=Time.get_ticks_usec()
	if frame_stamp_usec>0: observe_graphics_frame(float(now-frame_stamp_usec)/1000000.0)
	frame_stamp_usec=now

func button_hit_at(b: Button,pos: Vector2,margin: float=0.0) -> bool:
	if not is_instance_valid(b) or not b.is_visible_in_tree():
		return false
	# Map UI-local touches to the actual nested, scaled button.
	var local_point: Vector2=b.get_global_transform().affine_inverse()*pos
	return Rect2(Vector2.ZERO,b.size).grow(margin).has_point(local_point)

func hit_button(pos: Vector2) -> Button:
	if profession_select.visible:
		for role_button in profession_select.input_actions():
			if button_hit_at(role_button,pos): return role_button
		return null
	if is_instance_valid(radio_panel) and radio_panel.visible:
		if button_hit_at(radio_close_float,pos):
			return radio_close_float
		for b in radio_buttons:
			if radio_scroll.is_ancestor_of(b) and not radio_scroll.get_global_rect().has_point(pos):
				continue
			if button_hit_at(b,pos):
				return b
		return null
	if player_gear.modal():
		for gear_button in player_gear.modal_actions():
			if button_hit_at(gear_button,pos): return gear_button
		return null
	var candidates: Array[Button]=tablet_buttons if tablet_open or history_open else action_buttons
	for b in candidates:
		if button_hit_at(b,pos):
			return b
	return null

func has_touch(id: int) -> bool:
	return id==radio_finger or id==joy_id or look_touches.has(id) or action_touches.has(id)

func update_joystick(pos: Vector2) -> void:
	if driving and drive_mode==2:
		if wheel_linear:
			wheel_angle=clampf((pos.x-wheel_origin.x)/overlay.joy_radius*1.5,-1.5,1.5)
		elif pos.distance_to(joy_center)>16.0:
			var current: float=(pos-joy_center).angle()
			wheel_angle=clampf(wheel_angle+wrapf(current-wheel_last,-PI,PI),-1.5,1.5)
			wheel_last=current
		joy_vector=Vector2(wheel_angle/1.5,0.0)
		overlay.joy_vector=joy_vector
		overlay.queue_redraw()
		return
	var raw: Vector2=((pos-joy_center)/overlay.joy_radius).limit_length(1.0)
	var amount:=raw.length()
	joy_vector=Vector2.ZERO if amount<0.10 else raw.normalized()*((amount-0.10)/0.90)
	overlay.joy_vector=joy_vector
	overlay.queue_redraw()

func take_wheel() -> void:
	if driving and navigation.active:
		cancel_navigation(false)
		notice="Ручное управление."

func set_hold(key: String, pressed: bool) -> void:
	held[key]=pressed
	if key=="horn":
		patrol_car.sound_horn(pressed and driving and not test_mode and not preview_mode)
	elif pressed:
		take_wheel()
	if is_instance_valid(dash):
		dash.queue_redraw()

func touch_begin(id: int, pos: Vector2) -> void:
	if has_touch(id):
		return
	var b:=hit_button(pos)
	if radio_panel.visible and b!=radio_close_float and radio_scroll.get_global_rect().has_point(pos):
		if radio_finger!=NO_TOUCH:
			return
		radio_finger=id
		radio_down=pos
		radio_start_scroll=radio_scroll.scroll_vertical
		radio_dragging=false
	if b!=null:
		action_touches[id]=b
		player_gear.capture_press(id,b)
		if radio_panel.visible and profession=="police" and b in [radio_menu_actions[0],radio_decline_offer_button] and not b.disabled:
			radio_primary_intents[id]=radio_primary_intent()
		if not b.disabled and b.has_meta("hold_key"):
			set_hold(String(b.get_meta("hold_key")),true)
		return
	if profession_select.visible or tablet_open or history_open or player_gear.modal() or (is_instance_valid(radio_panel) and radio_panel.visible):
		return
	if (not driving or drive_mode!=1) and pos.distance_to(joy_center)<=overlay.joy_radius+(17.0 if driving else 35.0) and joy_id==NO_TOUCH:
		joy_id=id
		take_wheel()
		if driving and drive_mode==2:
			wheel_angle=0.0
			wheel_origin=pos
			wheel_last=(pos-joy_center).angle()
			wheel_linear=pos.distance_to(joy_center)<20.0
		update_joystick(pos)
	elif look_touches.size()<2:
		look_touches[id]=pos

func pinch_span() -> float:
	if look_touches.size()!=2:
		return 0.0
	var values:=look_touches.values()
	var a: Vector2=values[0]
	var b: Vector2=values[1]
	return a.distance_to(b)

func touch_move(id: int, pos: Vector2) -> void:
	if id==radio_finger:
		var delta:=pos-radio_down
		if not radio_dragging and delta.length()>=10.0:
			radio_dragging=true
			action_touches.erase(id)
		if radio_dragging:
			radio_scroll.scroll_vertical=radio_start_scroll-roundi(delta.y)
		return
	if id==joy_id:
		update_joystick(pos)
	elif action_touches.has(id):
		var key_button: Button=action_touches[id]
		if key_button.has_meta("hold_key") and not button_hit_at(key_button,pos,20.0):
			touch_end(id,pos,true)
	elif look_touches.has(id):
		var old: Vector2=look_touches[id]
		var old_span:=pinch_span()
		look_touches[id]=pos
		if look_touches.size()==2:
			var new_span:=pinch_span()
			if not first_person and old_span>12.0 and new_span>12.0:
				camera_distance=clampf(camera_distance*old_span/new_span,3.0,12.0)
		else:
			var delta:=pos-old
			yaw=wrapf(yaw-delta.x*0.0042*sensitivity,-PI,PI)
			pitch=clampf(pitch+delta.y*0.0036*sensitivity,-0.65,1.05)

func touch_end(id: int, pos: Vector2, cancelled: bool=false) -> void:
	if radio_primary_intents.has(id):
		cancelled=cancelled or radio_primary_intents[id]!=radio_primary_intent()
		radio_primary_intents.erase(id)
	if id==radio_finger:
		cancelled=cancelled or radio_dragging or not radio_scroll.get_global_rect().has_point(pos) or pos.distance_to(radio_down)>=10.0
		radio_finger=NO_TOUCH
		radio_dragging=false
	if id==joy_id:
		joy_id=NO_TOUCH
		joy_vector=Vector2.ZERO
		wheel_angle=0.0
		overlay.joy_vector=Vector2.ZERO
		overlay.queue_redraw()
	elif action_touches.has(id):
		var b: Button=action_touches[id]
		action_touches.erase(id)
		if player_gear.release_press(id,b,not cancelled and is_instance_valid(b) and not b.disabled and hit_button(pos)==b): return
		if is_instance_valid(b) and b.has_meta("hold_key"):
			set_hold(String(b.get_meta("hold_key")),action_touches.values().has(b))
			return
		if not cancelled and is_instance_valid(b) and not b.disabled and button_hit_at(b,pos):
			if b==radio_units:
				if radio_units.item_count>0:
					var next_index:=posmod(radio_units.selected+1,radio_units.item_count)
					radio_units.select(next_index)
					radio_selected_unit=radio_units.get_item_id(next_index)
			else:
				b.pressed.emit()
	else:
		look_touches.erase(id)

func _input(event: InputEvent) -> void:
	if not is_instance_valid(overlay):
		return
	if service_door.hot():
		desktop_service_press=null
		get_viewport().set_input_as_handled()
		return
	if profession_select.visible and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		close_professions()
		get_viewport().set_input_as_handled()
		return
	if player_gear.modal() and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		player_gear.close_access()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"interact") and not event.is_echo() and not player_gear.modal() and not player_gear._where().is_empty():
		player_gear.open_access()
		get_viewport().set_input_as_handled()
		return
	if event.is_action(&"aim") and player_gear.desktop_aim(event.is_pressed()):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			touch_begin(event.index,(ui.transform.affine_inverse()*event.position))
		else:
			touch_end(event.index,(ui.transform.affine_inverse()*event.position),event.canceled)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		touch_move(event.index,(ui.transform.affine_inverse()*event.position))
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			var point: Vector2=ui.transform.affine_inverse()*event.position
			if event.pressed:
				desktop_service_press=null
				var hit: Button=hit_button(point)
				# Native Button mouse focus is lost when a service HUD refreshes.
				# Keep a single press owner; revalidate against the current modal
				# and enabled state on release, not against yesterday's HUD.
				if hit!=null and hit.has_meta(&"gear_item"):
					touch_begin(MOUSE_TOUCH,point)
					get_viewport().set_input_as_handled()
				elif hit in [taxi_button,station_button,dispatch_request_button,end_shift_button,handback_button]:
					if is_instance_valid(hit) and not hit.disabled: desktop_service_press=hit
					get_viewport().set_input_as_handled()
				elif hit==null:
					touch_begin(MOUSE_TOUCH,point)
					get_viewport().set_input_as_handled()
			elif is_instance_valid(desktop_service_press):
				var action:=desktop_service_press
				desktop_service_press=null
				if not action.disabled and hit_button(point)==action: action.pressed.emit()
				get_viewport().set_input_as_handled()
			elif has_touch(MOUSE_TOUCH):
				touch_end(MOUSE_TOUCH,point)
				get_viewport().set_input_as_handled()
		elif event.pressed and not first_person and not radio_panel.visible and not tablet_open and not history_open:
			if event.button_index==MOUSE_BUTTON_WHEEL_UP:
				camera_distance=clampf(camera_distance-0.7,3.0,12.0)
			elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
				camera_distance=clampf(camera_distance+0.7,3.0,12.0)
	elif event is InputEventMouseMotion and has_touch(MOUSE_TOUCH):
		touch_move(MOUSE_TOUCH,(ui.transform.affine_inverse()*event.position))
		get_viewport().set_input_as_handled()

func walkable(pos: Vector3) -> bool:
	if indoors:
		return interiors.move_open(pos,station)
	return city_space.foot_open(pos)

func foot_body_clear(previous: Vector3,next: Vector3,ignore: Node3D=null) -> bool:
	if indoors: return interiors.move_open(next,station,ignore)
	if not city_space.foot_step(previous,next): return false
	for vehicle in drive_obstacles+[patrol_car]+parked_bodies:
		if not is_instance_valid(vehicle) or not vehicle.visible: continue
		if CitySpace.vehicle_person(vehicle.position,vehicle.rotation.y,next) and (not CitySpace.vehicle_person(vehicle.position,vehicle.rotation.y,previous) or next.distance_squared_to(vehicle.position)<=previous.distance_squared_to(vehicle.position)):
			return false
	for body in population.bodies+moving_contacts:
		if not is_instance_valid(body) or not body.visible or body==ignore: continue
		if body.position.distance_squared_to(next)<0.56*0.56 and next.distance_squared_to(body.position)<=maxf(0.56*0.56,previous.distance_squared_to(body.position)) and next.distance_squared_to(body.position)<=previous.distance_squared_to(body.position)+0.0001:
			return false
	return true

func guest_step(body: Node3D, candidate: Vector3) -> bool:
	if not driving and not indoors and candidate.distance_squared_to(officer.position)<0.56*0.56 and candidate.distance_squared_to(officer.position)<=body.position.distance_squared_to(officer.position): return false
	return foot_body_clear(body.position,candidate,body)

func gather_city_contacts() -> void:
	moving_contacts.clear()
	zone_events.add_contacts(moving_contacts)
	city_conflict.add_contacts(moving_contacts)
	moving_contacts.append_array(roadside_fuel.extra_contacts())
	for entry in social.people:
		var body: Node3D=entry.node
		if body.visible: moving_contacts.append(body)
	if is_instance_valid(custody_actor) and custody_actor.visible: moving_contacts.append(custody_actor)
	if is_instance_valid(field_officer) and field_officer.visible: moving_contacts.append(field_officer)
	if is_instance_valid(private_market.seller): moving_contacts.append(private_market.seller)
	if is_instance_valid(service_radio.helper) and service_radio.helper.visible: moving_contacts.append(service_radio.helper)
	if is_instance_valid(service_radio.partner) and service_radio.partner.visible: moving_contacts.append(service_radio.partner)
	if is_instance_valid(service_radio.reserve.staff) and service_radio.reserve.staff.visible: moving_contacts.append(service_radio.reserve.staff)

func move_officer(input: Vector2, dt: float, running: bool) -> void:
	# Remain in the central safety ring while directing traffic.
	if roads.manual_node>=0:
		return
	var motion:=Vector3(input.x,0,input.y).limit_length(1.0).rotated(Vector3.UP,yaw)
	var speed:=2.05 if clock<stagger_until else (7.5 if running else 3.6)
	var step:=motion*speed*player_gear.walk_scale()*minf(dt,0.20)
	var start:=officer.position
	var count:=maxi(1,ceili(step.length()/0.17))
	step/=float(count)
	for i in range(count):
		var next:=officer.position+Vector3(step.x,0,0)
		if foot_body_clear(officer.position,next): officer.position=next
		next=officer.position+Vector3(0,0,step.z)
		if foot_body_clear(officer.position,next): officer.position=next
	var traveled:=officer.position.distance_to(start)
	if first_person:
		officer.rotation.y=yaw
	elif traveled>0.0001:
		var face:=atan2(-motion.x,-motion.z)
		officer.rotation.y=lerp_angle(officer.rotation.y,face,clampf(dt*14.0,0.0,1.0))
	var swing:=0.0
	if traveled>0.0001:
		gait_phase+=traveled*4.8
		swing=sin(gait_phase)*(0.68 if running else 0.43)
	for i in range(legs.size()):
		var signed_swing:=swing if i==0 else -swing
		legs[i].rotation.x=lerpf(legs[i].rotation.x,signed_swing,clampf(dt*14.0,0.0,1.0))
		arms[i].rotation.x=lerpf(arms[i].rotation.x,-signed_swing*0.8,clampf(dt*14.0,0.0,1.0))

func _physics_process(dt: float) -> void:
	player_gear.tick(dt)
	if test_mode or preview_mode or application_suspended or profession_select.visible or player_gear.modal():
		return
	if indoors: interiors.tick(dt,officer.position,station)
	update_career(dt)
	update_climate(dt)
	taxi.tick(self,dt)
	social.pins=social_dispatch.pinned()
	social.tick(dt,climate.hour(),officer.position,career.can_accept())
	social_dispatch.tick(dt)
	gather_city_contacts()
	navigation.extra_obstacles=parked_bodies
	navigation.extra_people=moving_contacts
	var input:=Vector2(float(int(Input.is_physical_key_pressed(KEY_D)))-float(int(Input.is_physical_key_pressed(KEY_A))),float(int(Input.is_physical_key_pressed(KEY_S)))-float(int(Input.is_physical_key_pressed(KEY_W))))
	input=(input+joy_vector).limit_length(1.0)
	var turn:=float(int(Input.is_physical_key_pressed(KEY_E)))-float(int(Input.is_physical_key_pressed(KEY_Q)))
	yaw=wrapf(yaw-turn*dt*1.65,-PI,PI)
	if is_instance_valid(radio_panel) and radio_panel.visible and not service_radio.enabled(): close_radio_for_action()
	if is_instance_valid(radio_panel) and radio_panel.visible:
		# Radio is a non-blocking overlay: driving remains active, not just traffic AI.
		if driving:
			step_driver_input(input,dt)
		advance_traffic(dt)
		patrol_car.update_lights(dt)
		update_camera(dt)
		clock_acc+=dt
		if clock_acc>=0.15:
			clock_acc=0.0
			update_hud()
			refresh_radio_panel(false)
		return
	if tablet_open or history_open:
		advance_traffic(dt)
		patrol_car.update_motion_audio(false,false,climate.wetness,0.0)
		patrol_car.update_lights(dt)
		modal_refresh_acc+=dt
		if (career_view or custody_history_view or field_support.active()) and modal_refresh_acc>=0.25:
			modal_refresh_acc=0.0
			refresh_tablet()
		return
	if driving:
		step_driver_input(input,dt)
	else:
		move_officer(input,dt,sprint_enabled or Input.is_physical_key_pressed(KEY_SHIFT))
	advance_traffic(dt)
	update_realism(dt)
	if not indoors:
		var street_notice:=street_crime.tick(dt,officer.position,walkable,false,climate.hour())
		foot_patrol.tick(dt,officer.position,climate.hour(),walkable,street_crime)
		street_crime.backup_near=foot_patrol.backup_near
		if not street_notice.is_empty():
			notice=street_notice
	patrol_car.update_lights(dt)
	update_camera(dt)
	clock_acc+=dt
	if clock_acc>=0.15:
		clock_acc=0.0
		update_hud()

func step_driver_input(input: Vector2,dt: float) -> void:
	var throttle: float=-input.y
	var steer:=input.x
	if drive_mode==1:
		steer=clampf(steer+float(int(bool(held.get("steer_right",false))))-float(int(bool(held.get("steer_left",false)))),-1.0,1.0)
	if held.get("gas",false):
		throttle=1.0
	if held.get("reverse",false):
		throttle=-1.0
	var braking: bool=bool(held.get("brake",false)) or Input.is_physical_key_pressed(KEY_SPACE)
	if dash.gear=="R":
		throttle=-absf(throttle)
	elif dash.gear=="P" or dash.gear=="N":
		throttle=0.0
	braking=braking or dash.parked or dash.gear=="P"
	apply_drive_controls(throttle,steer,braking,dt)
	dash.tick(dt,throttle,braking)

func nearby_patrol_car() -> bool:
	return is_instance_valid(patrol_car) and officer.position.distance_to(patrol_car.position)<5.5

func enter_exit_vehicle() -> void:
	if fuel_stops.reenter(): return
	if employment.personal_driving:
		employment.park_personal(self)
		return
	if profession in ["medical","fire"] and taxi.vehicle_checked_out:
		if use_duty_vehicle() and service_release_pending and not driving:
			service_release_pending=false
			taxi.detach(self,false)
			notice="Смена уже завершена. Служебная машина освобождена."
			update_hud()
		return
	if taxi.active():
		taxi.request_home(self)
		return
	if not driving and employment.near_personal(self):
		employment.drive_personal(self)
		return
	if profession!="police":
		taxi_action()
		return
	if roads.manual_node>=0:
		finish_traffic_control(false)
	if indoors:
		return
	use_duty_vehicle()

func safe_duty_exit() -> Vector3:
	for side in [-1.0,1.0]:
		for fore in [0.0,0.7,-0.7]:
			var point:=patrol_car.to_global(Vector3(side*1.87,0.0,fore))
			point.y=0.16
			var sill:=patrol_car.to_global(Vector3(side*1.48,0.0,fore))
			sill.y=0.16
			if walkable(point) and city_space.foot_step(sill,point) and foot_body_clear(point,point):
				return point
	return Vector3.INF

func use_duty_vehicle() -> bool:
	if indoors: return false
	if driving:
		if absf(patrol_car.speed)>0.45:
			notice="Сначала полностью остановите машину, затем выйдите."
			update_hud()
			return false
		var point:=safe_duty_exit()
		if not point.is_finite():
			notice="У дверей нет безопасного места. Освободите одну сторону."
			update_hud()
			return false
		cancel_navigation(true)
		clear_touches()
		patrol_car.doors.play(0 if patrol_car.to_local(point).x<0.0 else 1)
		driving=false
		patrol_car.speed=0.0
		patrol_car.set_siren(false)
		patrol_car.set_inside(false)
		officer.position=point
		officer.rotation.y=patrol_car.rotation.y
		yaw=officer.rotation.y
		camera_distance=6.5
		notice="Вы вышли из служебной машины. Текущее задание сохранено."
	else:
		if not nearby_patrol_car():
			notice="Подойдите ближе к служебной машине."
			update_hud()
			return false
		patrol_car.doors.play(0 if patrol_car.to_local(officer.position).x<0.0 else 1)
		driving=true
		patrol_car.speed=0.0
		officer.position=patrol_car.position
		yaw=patrol_car.rotation.y
		camera_distance=8.0
		notice="Вы в служебной машине."
	first_person=false
	pitch=0.33
	layout_hud()
	update_camera(1.0)
	update_hud()
	return true

func can_use_siren() -> bool:
	if not driving or indoors or employment.personal_driving: return false
	if profession=="police": return (career.active and career.player_on_duty) or route_qa or test_mode or preview_mode
	return profession in ["medical","fire"] and taxi.allowed(self) and taxi.phase in ["awaiting","pickup","onboard","working"]

func apply_siren_volume(volume: int) -> void:
	patrol_car.set_siren_volume(volume)
	if is_instance_valid(service_radio.car): service_radio.car.set_siren_volume(volume)
	for alert in dispatched_alerts.values():
		var sound: AudioStreamPlayer3D=alert.audio
		if is_instance_valid(sound):
			sound.volume_db=PatrolVehicle.siren_gain(volume)
			if volume<=0: sound.stop()
	if is_instance_valid(response_alarm):
		response_alarm.volume_db=PatrolVehicle.siren_gain(volume)
		if volume<=0: response_alarm.stop()
		elif is_instance_valid(active_emergency_body()) and not test_mode and not preview_mode and not response_alarm.playing: response_alarm.play()

func toggle_siren() -> void:
	if not can_use_siren(): return
	patrol_car.set_beacon_role(profession)
	patrol_car.set_siren(not patrol_car.siren_on,not test_mode and not preview_mode)
	update_hud()

func recovery_pose_clear(pos: Vector3,angle: float,obstacles: Array[Node3D],pedestrians: Array[Node3D]) -> bool:
	# Require additional longitudinal clearance on the actual destination lane.
	var forward:=Vector3(-sin(angle),0,-cos(angle))
	for offset in [-0.9,0.0,0.9]:
		if not patrol_car.move_clear(pos+forward*float(offset),angle,obstacles,pedestrians,false):
			return false
	return true

func find_lane_recovery(origin: Vector3,heading: float,obstacles: Array[Node3D],pedestrians: Array[Node3D]) -> Dictionary:
	var best: Dictionary={}
	var best_score:=INF
	var facing:=Vector3(-sin(heading),0,-cos(heading))
	# Sample real directed lane centers near the car; stay outside junctions.
	for edge in roads.edges:
		var start: Vector3=edge["start"]
		var forward:=roads.direction_vector(int(edge["dir"]))
		var length:=float(edge["length"])
		if length<14.0:
			continue
		var projected:=clampf((origin-start).dot(forward),7.0,length-7.0)
		if origin.distance_squared_to(start+forward*projected)>RECOVERY_RADIUS*RECOVERY_RADIUS:
			continue
		for offset in [0.0,3.0,-3.0,6.0,-6.0,9.0,-9.0,12.0,-12.0,18.0,-18.0,24.0,-24.0,30.0,-30.0,36.0,-36.0]:
			var progress:=clampf(projected+float(offset),7.0,length-7.0)
			var pose:=roads.edge_pose(int(edge["id"]),progress)
			var pos: Vector3=pose["position"]
			pos.y=origin.y
			var angle: float=pose["yaw"]
			var distance:=origin.distance_to(pos)
			var cost:=distance+4.0*(1.0-facing.dot(forward))
			if distance>RECOVERY_RADIUS or cost>=best_score:
				continue
			if not recovery_pose_clear(pos,angle,obstacles,pedestrians):
				continue
			best_score=cost
			best={"position":pos,"yaw":angle,"edge":int(edge["id"]),"s":progress}
	return best

func recover_patrol_car() -> void:
	if not driving or indoors or absf(patrol_car.speed)>0.6:
		return
	if clock-last_recovery_at<3.0:
		return
	if fuel_stops.block_drive(true):
		update_hud()
		return
	var destination:=find_lane_recovery(patrol_car.position,patrol_car.rotation.y,drive_obstacles,population.bodies)
	if destination.is_empty():
		notice="Нет свободной полосы рядом. Дождитесь проезда машин."
		update_hud()
		return
	# The player explicitly requests this local reset. Do not move other traffic
	# or change the mission, score, fines, equipment or beacon state.
	cancel_navigation(true)
	clear_touches()
	patrol_car.position=destination["position"]
	patrol_car.rotation.y=destination["yaw"]
	patrol_car.speed=0.0
	patrol_car.steering=0.0
	if is_instance_valid(patrol_car.wheel):
		patrol_car.wheel.rotation.z=0.0
	officer.position=patrol_car.position
	officer.rotation.y=patrol_car.rotation.y
	yaw=patrol_car.rotation.y
	last_recovery_at=clock
	notice="Машина восстановлена на свободной полосе."
	update_camera(1.0)
	update_hud()

func drive_step(throttle: float, steer: float, brake: bool, dt: float) -> void:
	if fuel_stops.block_drive(absf(throttle)>0.08): return
	var fuel_prev: Vector3=patrol_car.position
	var old_heading:=patrol_car.rotation.y
	var was_speed:=absf(patrol_car.speed)
	var hit:=patrol_car.step(throttle,steer,brake,dt,drive_obstacles+parked_bodies,population.bodies+moving_contacts)
	fuel_stops.motion(fuel_prev,throttle)
	yaw=wrapf(yaw+wrapf(patrol_car.rotation.y-old_heading,-PI,PI),-PI,PI)
	officer.position=patrol_car.position
	officer.rotation.y=patrol_car.rotation.y
	collision_cooldown=maxf(0.0,collision_cooldown-dt)
	if hit and was_speed>1.0 and collision_cooldown<=0.0:
		collision_count+=1
		collision_cooldown=1.0
		notice="Контакт с препятствием. Сбавьте скорость."
		if not test_mode and not preview_mode:
			score-=5
			career.register_event("collision")
			patrol_car.play_impact()
			save_profile()

func update_realism(dt: float) -> void:
	patrol_car.update_motion_fx(dt,navigation.active,driving)
	ambient_audio_acc+=dt
	if ambient_audio_acc>=0.4:
		ambient_audio_acc=0.0
		ambient_audio_density=0.0
		for c in cars:
			if c["state"]=="impounded" or float(c["speed"])<1.0:
				continue
			var node:=c["node"] as Node3D
			var distance:=officer.position.distance_to(node.position)
			if distance<35.0:
				ambient_audio_density+=(1.0-distance/35.0)*clampf(float(c["speed"])/7.0,0.0,1.0)
	patrol_car.update_motion_audio(driving,not indoors and not test_mode and not preview_mode,climate.wetness,ambient_audio_density)
	patrol_car.beacon_enabled=effective_quality()>0 and not indoors and (climate.daylight()<0.6 or climate.condition()!=WorldClimate.CLEAR)
	if patrol_car.siren_on and not can_use_siren(): patrol_car.set_siren(false)
	overlay.rain_speed=clampf(absf(patrol_car.speed)/maxf(1.0,patrol_car.max_forward),0.0,1.0) if driving else 0.0

func update_vehicle_camera(dt: float) -> void:
	var speed_ratio:=clampf(absf(patrol_car.speed)/maxf(1.0,patrol_car.max_forward),0.0,1.0)
	camera.fov=lerpf(camera.fov,65.0+speed_ratio*(3.0 if first_person else 7.0),1.0-exp(-dt*4.0))
	var center:=patrol_car.position
	patrol_car.set_inside(first_person)
	officer.visible=false
	if first_person:
		camera.position=center+Vector3(-0.40,1.55,0.07).rotated(Vector3.UP,patrol_car.rotation.y)
		var relative:=clampf(wrapf(yaw-patrol_car.rotation.y,-PI,PI),-1.30,1.30)
		var view_yaw:=patrol_car.rotation.y+relative
		var look:=Vector3(0,-sin(pitch),-cos(pitch)).rotated(Vector3.UP,view_yaw)
		camera.look_at(camera.position+look*10.0)
		return
	var aim:=center+Vector3(0,1.30,0)
	var elevation:=maxf(0.18,pitch)
	var radius:=maxf(4.6,camera_distance)
	var desired:=aim+Vector3(0,sin(elevation)*radius,cos(elevation)*radius).rotated(Vector3.UP,yaw)
	for i in range(1,21):
		if not camera_clear(aim.lerp(desired,float(i)/20.0)):
			desired=aim.lerp(desired,float(i-1)/20.0)
			break
	var smoothed:=camera.position.lerp(desired,1.0-exp(-dt*12.0))
	camera.position=smoothed if camera_clear(smoothed) and smoothed.distance_to(aim)>0.2 else desired
	if camera.position.distance_to(aim)>0.05:
		camera.look_at(aim)

func camera_clear(pos: Vector3) -> bool:
	if indoors:
		return interiors.camera_open(pos,station)
	# Use the actual height of the same visible solids. A bench is not a camera wall.
	return city_space.camera_open(pos)

func update_camera(dt: float) -> void:
	if driving:
		update_vehicle_camera(dt)
		return
	patrol_car.set_inside(false)
	camera.fov=lerpf(camera.fov,player_gear.fov(65.0),1.0-exp(-dt*4.0))
	var aim:=officer.position+Vector3(0,1.35,0)
	var elevation:=maxf(0.09,pitch)
	var offset:=Vector3(0,sin(elevation)*camera_distance,cos(elevation)*camera_distance).rotated(Vector3.UP,yaw)
	var desired:=aim+offset
	var eyes:=first_person
	if not eyes:
		for i in range(1,21):
			var point:=aim.lerp(desired,float(i)/20.0)
			if not camera_clear(point):
				desired=aim.lerp(desired,float(i-1)/20.0)
				break
		# At an interior threshold a wall can squeeze the camera into the
		# player's head. Use eye view temporarily without changing their setting.
		eyes=indoors and desired.distance_to(aim)<1.65
	if eyes:
		desired=officer.position+Vector3(0,1.76,0)
		aim=desired+Vector3(0,-sin(pitch),-cos(pitch)).rotated(Vector3.UP,yaw)*10.0
		camera.position=desired
	else:
		var smoothed:=camera.position.lerp(desired,1.0-exp(-dt*15.0))
		var min_gap:=1.65 if indoors else 0.1
		camera.position=smoothed if camera_clear(smoothed) and smoothed.distance_to(aim)>min_gap else desired
	if camera.position.distance_to(aim)>0.01:
		camera.look_at(aim)
	officer.visible=not eyes

func targetable(index: int) -> bool:
	if indoors or index<0 or index>=cars.size():
		return false
	var c: Dictionary=cars[index]
	if c["state"]!="drive" or c.has("service_role") or clock<float(c.get("recheck_after",0.0)):
		return false
	var n:=c["node"] as Node3D
	return is_instance_valid(n) and officer.position.distance_to(n.position)<PATROL_SCAN_RADIUS

func observed_violation(c: Dictionary) -> bool:
	# The field radar exposes only existing traffic observations, not hidden records.
	return Rulebook.offense(c,"speed") or bool(c.get("red_light",false))

func target_candidates(radar_only: bool=false) -> Array[int]:
	var ranked: Array[Dictionary]=[]
	for i in range(cars.size()):
		if not targetable(i):
			continue
		var c: Dictionary=cars[i]
		if radar_only and not observed_violation(c):
			continue
		var n:=c["node"] as Node3D
		ranked.append({"index":i,"distance":officer.position.distance_squared_to(n.position)})
	ranked.sort_custom(func(a: Dictionary,b: Dictionary):
		var ad:=float(a["distance"])
		var bd:=float(b["distance"])
		return int(a["index"])<int(b["index"]) if is_equal_approx(ad,bd) else ad<bd)
	var result: Array[int]=[]
	for row in ranked:
		result.append(int(row["index"]))
	return result

func personal_dispatch_active() -> bool:
	return dispatch.active() and dispatch.phase!="offered"

func field_stop_allowed() -> bool:
	return not indoors and not tablet_open and not history_open and career.can_accept() and not social_dispatch.occupied() and stopped_car<0 and citizen_target<0 and not pursuit.active() and not personal_dispatch_active() and not custody.active() and roads.manual_node<0 and (not driving or absf(patrol_car.speed)<12.0)

func cycle_target(radar_only: bool) -> void:
	if not field_stop_allowed():
		notice="Завершите текущую работу или снизьте скорость."
		update_hud()
		return
	var candidates:=target_candidates(radar_only)
	if candidates.is_empty():
		if not targetable(selected):
			selected=-1
		notice="Радар: в радиусе 27 м нет зафиксированных нарушений." if radar_only else "Подойдите ближе к движущемуся автомобилю."
	else:
		var next:=posmod(candidates.find(selected)+1,candidates.size())
		selected=candidates[next]
		var c: Dictionary=cars[selected]
		notice="%s · %d/%d · %s"%["Радар" if radar_only else "Цель",next+1,candidates.size(),c["plate"]]
		if radar_only:
			var signals: Array[String]=[]
			if Rulebook.offense(c,"speed"):
				signals.append("Скорость %.0f / 50 км/ч"%float(c["peak"]))
			if c.get("red_light",false):
				signals.append("Проезд на красный")
			notice+=" · "+", ".join(signals)
	update_hud()

func scan_radar() -> void:
	cycle_target(true)

func closest() -> int:
	if indoors:
		return -1
	var best := -1
	var distance := 27.0
	for i in range(cars.size()):
		var c:=cars[i]
		if c["state"]!="drive" or c.has("service_role") or clock<float(c.get("recheck_after",0.0)):
			continue
		var n:=c["node"] as Node3D
		var d:=officer.position.distance_to(n.position)
		if d<distance:
			best=i
			distance=d
	return best

func pick_target() -> void:
	if indoors:
		return
	if not career.can_accept():
		notice="Начните следующую смену в разделе «Карьера»."
		update_hud()
		return
	if pursuit.active() or personal_dispatch_active():
		return
	if stopped_car>=0:
		notice="Сначала завершите текущую проверку."
		return
	cycle_target(false)

func request_stop() -> void:
	if not field_stop_allowed():
		notice="Остановка недоступна: завершите текущую работу или снизьте скорость."
		update_hud()
		return
	if selected<0:
		selected=closest()
	if selected<0:
		return
	if not targetable(selected):
		selected=-1
		notice="Авто далеко или уже проверено. Выберите другое."
		update_hud()
		return
	var c:=cars[selected]
	if c.turning or int(c.get("change_to",-1))>=0:
		notice="Дождитесь, пока машина выедет с перекрёстка и закончит перестроение."
		update_hud()
		return
	if c.get("refuses_stop",false) and not c.get("refused_once",false):
		c["refused_once"]=true
		c["refusal"]=true
		c["fleeing"]=true
		var threat: int=2 if c.get("wanted",false) or c.get("stolen",false) else (1 if int(c.get("driver_style",1))==2 else 0)
		pursuit.start(selected,threat)
		notice="%s. Отказ остановиться. Подкрепление ускоряет сдачу; сирена не обязательна."%pursuit.behavior_title()
		update_hud()
		return
	park_target(selected)

func park_target(index: int) -> void:
	var c:=cars[index]
	if c.turning or int(c.get("change_to",-1))>=0: return
	abandoned_stop_since=-1.0
	c["state"]="parked"
	c["speed"]=0.0
	c["fleeing"]=false
	selected=index
	stopped_car=index
	examined=false
	checked_groups.clear()
	charges.clear()
	notice="Машина остановлена. Подойдите и запросите документы."
	update_hud()

func call_backup() -> void:
	if pursuit.request_backup():
		response_retry=2.0
		spawn_response("backup",pursuit.target)
		notice="Запрос принят. Поддержка через 5 сек.; экипаж направлен."
		update_hud()

func abort_pursuit() -> void:
	if pursuit.active():
		finish_pursuit("lost")

func finish_pursuit(outcome: String) -> void:
	if not pursuit.active():
		return
	var index:=pursuit.target
	if outcome=="surrender" and (cars[index].turning or int(cars[index].get("change_to",-1))>=0):
		return
	depart_response("backup")
	cancel_navigation(true)
	var c:=cars[index]
	c["fleeing"]=false
	pursuit.reset()
	if outcome=="surrender":
		pursuits_resolved+=1
		career.register_event("pursuit_complete")
		var profile_pay:=career.award_specialty("pursuit",driver_key(c))
		park_target(index)
		notice="Подозреваемый остановился. Проверьте базу и оформите решение."
		if profile_pay>0: notice+=" Профиль: +%d AZN к расчёту."%profile_pay
	else:
		pursuits_lost+=1
		career.register_event("pursuit_lost")
		c["recheck_after"]=clock+15.0
		score-=5
		selected=-1
		notice="Преследование завершено без остановки: -5."
	if not test_mode and not preview_mode:
		save_profile()
	update_hud()

func update_pursuit(dt: float) -> void:
	if not pursuit.active():
		return
	if pursuit.backup_requested and (response_id<0 or response_role=="return"):
		response_retry-=dt
		if response_retry<=0.0:
			response_retry=2.0
			spawn_response("backup",pursuit.target)
	var c:=cars[pursuit.target]
	var node:=c["node"] as Node3D
	var distance:=officer.position.distance_to(node.position)
	var result:=pursuit.tick(dt,distance,patrol_car.siren_on,driving)
	if result!="":
		finish_pursuit(result)

func impound_vehicle(c: Dictionary) -> void:
	if c["turning"]:
		var edge: Dictionary=roads.edges[int(c["edge"])]
		roads.release(int(edge["to"]),int(c["id"]))
	var n:=c["node"] as Node3D
	c["state"]="impounded"
	c["speed"]=0.0
	c["turning"]=false
	c["next_edge"]=-1
	c["yield_offset"]=0.0
	clear_lane_change(c)
	c["impound_until"]=clock+5.0
	n.visible=false
	n.position=Vector3(500.0,0,500.0)

func try_replace_impounded(c: Dictionary) -> void:
	if clock<float(c["impound_until"]):
		return
	# Virtual transfer; replenish traffic at a free mid-lane pose.
	for k in range(roads.edges.size()):
		var edge_id:=posmod(int(c["id"])+k,roads.edges.size())
		c["edge"]=edge_id
		c["s"]=float(roads.edges[edge_id]["length"])*0.40
		var safe:=true
		for other in cars:
			if other["id"]!=c["id"] and RoadNetwork.occupies(other,edge_id) and absf(float(other["s"])-float(c["s"]))<GAP:
				safe=false
				break
		if not safe or not pose_clear(c,float(c["s"])):
			continue
		if c.get("return_unresolved",false):
			c.erase("return_unresolved")
			c["fleeing"]=false
			c["refusal"]=false
		else:
			var generation:=int(c.get("generation",0))+1
			while custody.unavailable(int(c["id"])+generation*10000,career.shift_number):
				generation+=1
			c.merge(PoliceRecords.profile(int(c["id"]),generation),true)
			c.merge(Rulebook.profile(int(c["id"])+generation*29),true)
			c["license"]=true
			c["insurance"]=true
		c["peak"]=0.0
		c["red_light"]=false
		c["red_junction"]=-1
		c["recheck_after"]=clock+8.0
		c["state"]="drive"
		update_car(c)
		(c["node"] as Node3D).visible=true
		return


func can_examine() -> bool:
	if driving or stopped_car<0: return false
	var c:=cars[stopped_car]
	return c["state"]=="parked" and officer.position.distance_to((c["node"] as Node3D).position)<6.5

func has_violation(c: Dictionary) -> bool:
	return not Rulebook.actual(c).is_empty()

func inspect_documents() -> void:
	if not can_examine():
		notice="Подойдите к остановленной машине (до 6 м)."
		return
	tablet_open=true
	history_open=false
	tablet_tab=0
	catalog_page=0
	catalog_filter=1
	clear_touches()
	update_hud()

func run_check(group: int) -> void:
	if not tablet_open or not can_examine():
		return
	checked_groups[group]=true
	if group==4:
		var car: Dictionary=cars[stopped_car]
		car["old_debt"]=debts.balance(driver_key(car))
		var detail: String="Розыск подтверждён" if bool(car.get("wanted",false)) else "Угон подтверждён" if bool(car.get("stolen",false)) else "Идентификация по базе выполнена"
		if citizens.register_inspection(driver_key(car),career.shift_number,"driver",detail) and not test_mode and not preview_mode: save_profile()
	examined=checked_groups.size()==Rulebook.GROUPS.size()
	refresh_tablet()

func toggle_charge(index: int) -> void:
	if not tablet_open or not can_examine():
		return
	var rule: Dictionary=Rulebook.CATALOG[index]
	if not checked_groups.has(int(rule["group"])):
		return
	var id: String=rule["id"]
	if charges.has(id):
		charges.erase(id)
	else:
		charges.append(id)
	refresh_tablet()

func close_tablet() -> void:
	custody_history_view=false
	cancel_field_support()
	debt_history_view=false
	citizens.cancel()
	social_subject=-1
	social.held_key=-1
	people_history_view=false
	citizen_target=-1
	population.contact_id=-1
	citizen_log_view=false
	garage_view=false
	ranks_view=false
	career_finance_view=false
	career_extra_view=""
	career_view=false
	tablet_open=false
	history_open=false
	clear_touches()
	update_hud()

func show_history() -> void:
	people_history_view=false
	if profession!="police" or profession_select.visible: return
	custody_history_view=false
	if driving or pursuit.active() or personal_dispatch_active() or field_support.active() or citizen_target>=0 or custody.active():
		return
	debt_history_view=false
	garage_view=false
	ranks_view=false
	career_finance_view=false
	career_extra_view=""
	career_view=false
	dispatch_history_view=false
	protocol_page=0
	protocol_selected=protocols.size()-1
	history_open=true
	tablet_open=false
	clear_touches()
	update_hud()

func conclude(issue: bool) -> void:
	resolve_case("fine" if issue else "release")

func issue_warning() -> void:
	resolve_case("warning")

func resolve_case(action: String) -> void:
	if not examined or not can_examine():
		return
	if action in ["fine","warning"] and charges.is_empty():
		return
	var c:=cars[stopped_car]
	var mandatory:=PoliceRecords.detention_required(c)
	if action=="detain" and custody.already_completed(driver_key(c),career.shift_number):
		return
	if action=="detain" and (not mandatory or not checked_groups.has(4) or not (field_support.ready("driver",driver_key(c)) or custody.matches("driver",driver_key(c)))):
		return
	if field_support.active() and action!="detain":
		return
	if action=="tow" and (mandatory or not PoliceRecords.tow_allowed(c)):
		return
	var picked: Array[String]=[]
	if action!="release":
		picked.assign(charges)
	var result:=Rulebook.evaluate(c,picked)
	var correct: bool=result["correct"] and (not mandatory or action=="detain")
	var total: int=result["total"] if action in ["fine","detain","tow"] else 0
	if action=="warning":
		correct=correct and Rulebook.warning_possible(c,picked)
		if correct:
			warnings_total+=1
	if action=="detain":
		detentions_total+=1
		tows_total+=1
	elif action=="tow":
		tows_total+=1
	var award:=5 if action=="warning" and correct else (15 if correct and action=="detain" else (10 if correct else -15))
	score+=award
	var prior_rep:=career.reputation
	var rep_points:=0
	if correct:
		for id in result["accepted"]:
			rep_points+=career.claim_reputation(driver_key(c),"rule:"+String(id),Rulebook.reputation_points(c,String(id)))
		if action=="detain":
			rep_points+=career.claim_reputation(driver_key(c),"detention",15)
		elif action=="release":
			rep_points+=career.claim_reputation(driver_key(c),"clear",1)
	career.register_event("case_correct" if correct else "case_wrong",award,rep_points)
	var rep_delta:=career.reputation-prior_rep
	cases+=1
	fine_total+=total
	if total>0:
		debts.assess(driver_key(c),total)
		c["old_debt"]=debts.balance(driver_key(c))
	var accepted_amounts: Dictionary={}
	for id in result["accepted"]:
		accepted_amounts[String(id)]=Rulebook.amount(c,String(id))
	protocols.append({"number":cases,"plate":String(c["plate"]),"amount":total,"correct":correct,"action":action,"charges":result["accepted"].duplicate(),"missed":result["missed"],"incorrect":result["incorrect"],"tariffs":accepted_amounts,"shift":career.shift_number,"district":RoadNetwork.district(officer.position),"radar_peak":float(c["peak"]),"red_light":bool(c.get("red_light",false)),"reputation_delta":rep_delta})
	if protocols.size()>30:
		protocols.pop_front()
	if correct:
		var verb: String={"warning":"Предупреждение","detain":"Задержание и передача авто","tow":"Передача на стоянку"}.get(action,"Протокол")
		notice="%s: %d AZN, +%d XP, реп. +%d."%[verb,total,award,rep_delta]
	else:
		notice="Ошибка: пропущено %d. Принято %d AZN. Реп. %d."%[result["missed"],total,rep_delta]
	if action in ["detain","tow"]:
		if action=="detain":
			if custody.matches("driver",driver_key(c)):
				protocols.back()["custody_id"]=custody.pending["id"]
				notice+=" Сопроводите задержанного."
			else:
				protocols.back()["support_seconds"]=int(FieldSupport.ARRIVAL_SECONDS)
				transfers.enqueue(self,custody.handoff("driver",PoliceRecords.citizen_profile(driver_key(c)),career.shift_number,correct),officer.position)
				next_dispatch_at=clock+5.0
				notice+=" Экипаж принял задержанного."
		impound_vehicle(c)
	else:
		c["state"]="drive"
		c["speed"]=0.0
		c["peak"]=0.0
		c["red_light"]=false
		c["red_junction"]=-1
		c["refusal"]=false
		c["recheck_after"]=clock+35.0
	cancel_field_support()
	stopped_car=-1
	selected=-1
	examined=false
	checked_groups.clear()
	charges.clear()
	tablet_open=false
	history_open=false
	clear_touches()
	if not test_mode and not preview_mode:
		save_profile()
	update_hud()


func save_profile(report_error: bool=true) -> Error:
	var cfg:=ConfigFile.new()
	cfg.set_value("career","score",score)
	cfg.set_value("progression","state",career.serialize())
	cfg.set_value("garage","state",fleet.serialize())
	cfg.set_value("civilian_taxi","state",taxi.saved())
	cfg.set_value("employment","state",employment.saved(self))
	if is_instance_valid(player_gear.anchor): player_gear.store(cfg)
	cfg.set_value("service_radio","history",service_radio.saved())
	service_radio.reserve.store(cfg)
	cfg.set_value("impulse_marker","state",impulse_marker.save_data())
	cfg.set_value("citizens","state",citizens.serialize())
	cfg.set_value("debts","state",debts.serialize())
	cfg.set_value("custody","state",custody.serialize())
	cfg.set_value("street_crime","state",street_crime.serialize())
	cfg.set_value("station","uniform",uniform_variant)
	cfg.set_value("climate","state",climate.serialize())
	cfg.set_value("career","cases",cases)
	cfg.set_value("career","fine_total",fine_total)
	cfg.set_value("career","warnings_total",warnings_total)
	cfg.set_value("career","dispatch_done",dispatch_done)
	cfg.set_value("career","dispatch_failed",dispatch_failed)
	cfg.set_value("career","dispatch_bonus",dispatch_bonus)
	cfg.set_value("career","dispatch_log",dispatch_log)
	cfg.set_value("career","tows_total",tows_total)
	cfg.set_value("career","detentions_total",detentions_total)
	cfg.set_value("career","pursuits_lost",pursuits_lost)
	cfg.set_value("career","pursuits_resolved",pursuits_resolved)
	cfg.set_value("career","protocols",protocols)
	cfg.set_value("controls","sensitivity",sensitivity)
	cfg.set_value("controls","drive_mode",drive_mode)
	dash.write_settings(cfg)
	cfg.set_value("graphics","quality",quality)
	cfg.set_value("graphics","ultra_low",ultra_low)
	cfg.set_value("graphics","mode","auto" if graphics_auto else "manual")
	cfg.set_value("graphics","auto_floor",graphics_floor)
	var result:=ProfileStore.save(cfg)
	if result==OK and is_instance_valid(player_gear.anchor): player_gear.saved_ok()
	if result!=OK and report_error:
		push_warning("Profile checkpoint could not be saved: "+error_string(result))
		notice="Не удалось сохранить прогресс. Предыдущее сохранение не изменено."
	return result

func load_profile() -> void:
	var cfg:=ConfigFile.new()
	profile_load_state=ProfileStore.load_into(cfg)
	has_play_profile=false
	if profile_load_state in ["primary","backup"]:
		dispatch_log.clear()
		protocols.clear()
		dispatch.serial=0
		has_play_profile=true
		var career_data: Variant=cfg.get_value("progression","state",{})
		if career_data is Dictionary:
			career.restore(career_data)
		service_radio.restore(cfg.get_value("service_radio","history",[]))
		service_radio.reserve.restore(cfg)
		impulse_marker.restore(cfg.get_value("impulse_marker","state",{}))
		var taxi_data: Variant=cfg.get_value("civilian_taxi","state",{})
		var employment_data: Variant=cfg.get_value("employment","state",{})
		var new_schema: bool=employment_data is Dictionary and int(employment_data.get("v",0))>=1
		var saved_role:=String(cfg.get_value("profession","selected",""))
		if new_schema:
			saved_role=String(employment_data.get("role","none")) if employment_data.get("employed",false)==true else "none"
			if not saved_role in CityEmployment.ROLES: saved_role="none"
			employment.restore(self,employment_data)
		elif not saved_role in CityEmployment.ROLES:
			saved_role="police"
			if not career.active and taxi_data is Dictionary and taxi_data.get("phase","off") in ["pickup","onboard","home","working"]:
				var legacy_role:=String(taxi_data.get("role","taxi"))
				if legacy_role in ["taxi","medical","fire"]: saved_role=legacy_role
		if not new_schema and saved_role in CityEmployment.ROLES:
			employment.history.clear()
			employment.role_history("legacy",saved_role)
		profession=saved_role
		career.player_on_duty=profession=="police"
		if taxi_data is Dictionary:
			var overlap:=not new_schema and profession=="taxi" and career.active
			taxi.restore(taxi_data,profession in ["none","police"] or overlap)
			if taxi.active() and taxi.role!=profession: taxi.phase="off"
		var fleet_data: Variant=cfg.get_value("garage","state",{})
		if fleet_data is Dictionary:
			fleet.restore(fleet_data,career.rank_index)
		uniform_variant=clampi(int(cfg.get_value("station","uniform",0)),0,UNIFORM_NAMES.size()-1)
		var citizen_data: Variant=cfg.get_value("citizens","state",{})
		if citizen_data is Dictionary:
			citizens.restore(citizen_data)
		var debt_data: Variant=cfg.get_value("debts","state",{})
		if debt_data is Dictionary:
			debts.restore(debt_data)
		var custody_data: Variant=cfg.get_value("custody","state",{})
		if custody_data is Dictionary:
			custody.restore(custody_data)
		var street_data: Variant=cfg.get_value("street_crime","state",{})
		if street_data is Dictionary:
			street_crime.restore(street_data)
		var climate_data: Variant=cfg.get_value("climate","state",{})
		if climate_data is Dictionary:
			climate.restore(climate_data)
		score=int(cfg.get_value("career","score",0))
		cases=maxi(0,int(cfg.get_value("career","cases",0)))
		fine_total=maxi(0,int(cfg.get_value("career","fine_total",0)))
		warnings_total=maxi(0,int(cfg.get_value("career","warnings_total",0)))
		dispatch_done=maxi(0,int(cfg.get_value("career","dispatch_done",0)))
		dispatch_failed=maxi(0,int(cfg.get_value("career","dispatch_failed",0)))
		dispatch_bonus=maxi(0,int(cfg.get_value("career","dispatch_bonus",0)))
		var saved_calls: Variant=cfg.get_value("career","dispatch_log",[])
		if saved_calls is Array:
			for item in saved_calls:
				if item is Dictionary and item.has("id") and item.has("type") and item.has("plate") and item.has("result") and item.has("bonus"):
					if item.result=="Принят экипажем": item.result="Передача прервана"
					dispatch_log.append(item)
			while dispatch_log.size()>20:
				dispatch_log.pop_front()
			if not dispatch_log.is_empty():
				dispatch.serial=maxi(0,int(dispatch_log.back()["id"]))
		tows_total=maxi(0,int(cfg.get_value("career","tows_total",0)))
		detentions_total=maxi(0,int(cfg.get_value("career","detentions_total",0)))
		pursuits_lost=maxi(0,int(cfg.get_value("career","pursuits_lost",0)))
		pursuits_resolved=maxi(0,int(cfg.get_value("career","pursuits_resolved",0)))
		var stored: Variant=cfg.get_value("career","protocols",[])
		if stored is Array:
			for item in stored:
				if item is Dictionary and item.has("number") and item.has("plate") and item.has("amount") and item.has("correct"):
					protocols.append(item)
			while protocols.size()>30:
				protocols.pop_front()
		sensitivity=clampf(float(cfg.get_value("controls","sensitivity",1.0)),0.7,1.4)
		drive_mode=clampi(int(cfg.get_value("controls","drive_mode",0)),0,2)
		dash.read_settings(cfg)
		quality=clampi(int(cfg.get_value("graphics","quality",1)),0,2)
		ultra_low=bool(cfg.get_value("graphics","ultra_low",false))
		graphics_auto=cfg.get_value("graphics","mode","manual")=="auto"
		graphics_floor=clampi(int(cfg.get_value("graphics","auto_floor",0)),0,1)
		player_gear.restore(cfg)

func label_at(text_value: String, rect: Rect2, font_size: int) -> Label:
	var l:=Label.new()
	l.position=rect.position
	l.size=rect.size
	l.text=text_value
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",Color("#f1f5f4"))
	l.add_theme_color_override("font_shadow_color",Color("#15222c"))
	l.add_theme_constant_override("shadow_offset_x",1)
	l.add_theme_constant_override("shadow_offset_y",2)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(l)
	return l

func button_at(text_value: String, rect: Rect2, action: Callable, key: String="") -> Button:
	var b:=Button.new()
	b.position=rect.position
	b.size=rect.size
	b.text=text_value
	b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",20)
	hud_button_style(b,"default")
	if key!="":
		b.set_meta("hold_key",key)
		b.button_down.connect(func(): set_hold(key,true))
		b.button_up.connect(func(): set_hold(key,false))
	else:
		b.pressed.connect(action)
	ui.add_child(b)
	action_buttons.append(b)
	return b

func hud_button_style(b: Button, role: String) -> void:
	var base:=Color("#182c40")
	var edge:=Color("#58748d")
	if role=="radio":
		base=Color("#173e65")
		edge=Color("#76baff")
	elif role=="access":
		base=Color("#18534d")
		edge=Color("#79dfc5")
	elif role=="alert":
		base=Color("#593b28")
		edge=Color("#ffc47c")
	for state in ["normal","hover","pressed","disabled"]:
		var skin:=StyleBoxFlat.new()
		skin.bg_color=base
		skin.border_color=edge
		skin.set_corner_radius_all(12)
		skin.set_border_width_all(1)
		skin.border_width_bottom=3
		if state=="hover":
			skin.bg_color=base.lightened(0.12)
		elif state=="pressed":
			skin.bg_color=base.lightened(0.25)
			skin.border_width_bottom=1
		elif state=="disabled":
			skin.bg_color=Color("#18232e")
			skin.border_color=Color("#354555")
		b.add_theme_stylebox_override(state,skin)
	for state in ["font_color","font_hover_color","font_pressed_color"]:
		b.add_theme_color_override(state,Color("#f2f7ff"))
	b.add_theme_color_override("font_disabled_color",Color("#8796a5"))

func build_hud() -> void:
	ui=CanvasLayer.new()
	add_child(ui)
	overlay=MobileOverlay.new()
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(overlay)
	hud_panel=ColorRect.new()
	hud_panel.color=Color("#172a38c9")
	hud_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud_panel)
	foot_objective.install(self)
	status=label_at("FIRST PATROL",Rect2(25,18,635,30),23)
	evidence=label_at("",Rect2(25,52,635,72),18)
	hint=label_at("",Rect2(305,552,640,75),20)
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	foot_tools_button=button_at("Настройки",Rect2(0,0,148,50),toggle_foot_tools)
	foot_tools_button.tooltip_text="Камера, вид, графика и погода"
	view_button=button_at("Вид",Rect2(0,0,140,48),toggle_view)
	sensitivity_button=button_at("Камера",Rect2(0,0,145,48),cycle_sensitivity)
	quality_button=button_at("Графика",Rect2(0,0,145,48),cycle_quality)
	quality_mode_button=button_at("Графика: вручную",Rect2(0,0,148,48),cycle_graphics_mode)
	quality_mode_button.add_theme_font_size_override("font_size",16)
	quality_mode_button.tooltip_text="Режим графики: вручную → авто (мин. Low) → авто (мин. Med)"
	reset_button=button_at("Центр",Rect2(0,0,125,46),reset_view)
	sprint_button=button_at("Бег",Rect2(0,0,136,66),func(): sprint_enabled=not sprint_enabled; update_hud())
	target_button=button_at("Выбрать авто",Rect2(0,0,244,60),pick_target)
	citizen_button=button_at("Проверить документы",Rect2(0,0,214,46),open_citizen_contact)
	terminal_style(citizen_button,"primary")
	radar_button=button_at("Радар нарушений",Rect2(0,0,214,46),scan_radar)
	terminal_style(radar_button,"primary")
	stop_button=button_at("Остановить",Rect2(0,0,244,60),request_stop)
	doc_button=button_at("Документы",Rect2(0,0,244,60),inspect_documents)
	fine_button=button_at("Штраф",Rect2(0,0,120,64),func(): conclude(true))
	release_button=button_at("Отпустить",Rect2(0,0,124,64),func(): conclude(false))
	enter_button=button_at("Сесть",Rect2(0,0,128,58),enter_exit_vehicle)
	fuel_button=button_at("АЗС",Rect2(0,0,240,48),fuel_stops.action)
	hud_button_style(fuel_button,"access")
	fuel_button.visible=false
	roadside_fuel_button=button_at("Подвоз топлива",Rect2(0,0,240,48),roadside_fuel.request_action)
	hud_button_style(roadside_fuel_button,"access")
	roadside_fuel_button.visible=false
	hud_button_style(enter_button,"access")
	drive_mode_button=button_at("Управление",Rect2(0,0,184,48),cycle_drive_mode)
	auto_button=button_at("Автопилот",Rect2(0,0,184,48),toggle_navigation)
	auto_label=label_at("",Rect2(0,0,214,64),17)
	auto_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	steer_left_button=button_at("◀",Rect2(0,0,96,82),Callable(),"steer_left")
	steer_right_button=button_at("▶",Rect2(0,0,96,82),Callable(),"steer_right")
	steer_left_button.add_theme_font_size_override("font_size",32)
	steer_right_button.add_theme_font_size_override("font_size",32)
	gas_button=button_at("ГАЗ",Rect2(0,0,118,75),Callable(),"gas")
	brake_button=button_at("ТОРМОЗ",Rect2(0,0,118,75),Callable(),"brake")
	reverse_button=button_at("НАЗАД",Rect2(0,0,118,65),Callable(),"reverse")
	siren_button=button_at("Сирена",Rect2(0,0,132,58),toggle_siren)
	hud_button_style(siren_button,"alert")
	recover_button=button_at("На полосу",Rect2(0,0,210,44),recover_patrol_car)
	terminal_style(recover_button,"primary")
	history_button=button_at("Журнал",Rect2(0,0,132,48),show_history)
	career_button=button_at("Карьера",Rect2(0,0,180,48),show_career)
	garage_button=button_at("Участок",Rect2(0,0,184,48),show_garage)
	station_button=button_at("Войти",Rect2(0,0,184,48),func(): toggle_station(true))
	service_door.install(self)
	hud_button_style(station_button,"access")
	station_action_button=button_at("Взаимодействовать",Rect2(0,0,240,62),station_interact)
	hud_button_style(station_action_button,"access")
	weather_button=button_at("Погода",Rect2(0,0,210,48),cycle_weather)
	headlamp_button=button_at("Фары: авто",Rect2(0,0,210,48),cycle_headlamps)
	hud_button_style(headlamp_button,"alert")
	climate_label=label_at("",Rect2(0,0,370,48),19)
	district_label=label_at("",Rect2(0,0,360,40),19)
	climate_label.add_theme_color_override("font_color",Color("#eff4ff"))
	backup_button=button_at("Подкрепление",Rect2(0,0,240,62),call_backup)
	hud_button_style(backup_button,"radio")
	abort_button=button_at("Завершить погоню",Rect2(0,0,240,62),abort_pursuit)
	traffic_button=button_at("Жезл",Rect2(0,0,200,48),toggle_traffic_control)
	traffic_ns=button_at("Север ↔ Юг",Rect2(0,0,200,48),func(): traffic_axis(0))
	traffic_ew=button_at("Запад ↔ Восток",Rect2(0,0,200,48),func(): traffic_axis(1))
	traffic_stop=button_at("Всем стоп",Rect2(0,0,200,48),func(): traffic_axis(-1))
	crew_order_button=button_at("Экипаж в район",Rect2(0,0,200,48),assign_patrol_district)
	crew_escort_button=button_at("Сопровождение",Rect2(0,0,200,48),begin_escort_duty)
	crew_recall_button=button_at("Отозвать экипаж",Rect2(0,0,200,48),func(): end_escort_duty(false))
	terminal_style(crew_escort_button,"primary")
	terminal_style(traffic_stop,"primary")
	dispatch_request_button=button_at("Вызовы",Rect2(0,0,130,48),toggle_radio_panel)
	hud_button_style(dispatch_request_button,"radio")
	build_radio_panel()
	dispatch_action_button=button_at("Принять вызов",Rect2(0,0,240,62),dispatch_action)
	social_cancel_button=button_at("Снять соцвызов",Rect2(0,0,205,48),func(): social_dispatch.clear_call("Вызов пропущен без начисления.",false))
	hud_button_style(social_cancel_button,"default")
	custody_action_button=button_at("Задержанный",Rect2(0,0,240,62),custody_action)
	terminal_style(custody_action_button,"primary")
	dispatch_cancel_button=button_at("Отказ",Rect2(0,0,133,58),cancel_dispatch)
	for i in range(DispatchMission.CATALOG.size()):
		var choice:=i
		dispatch_report_buttons.append(button_at(String(DispatchMission.CATALOG[i]["name"]),Rect2(0,0,240,62),func(): report_dispatch(choice)))
	taxi_button=button_at("Такси · к 20:00",Rect2(0,0,224,50),taxi_action)
	hud_button_style(taxi_button,"access")
	dash=DriveConsole.new()
	dash.setup(self)
	build_tablet()
	profession_button=button_at("Работа",Rect2(0,0,180,50),open_professions)
	hud_button_style(profession_button,"access")
	workplace_button=button_at("Устроиться на работу",Rect2(0,0,231,48),employment_action)
	shop_button=button_at("Потратить деньги",Rect2(0,0,231,48),open_city_shop)
	shift_board_button=button_at("Начать смену",Rect2(0,0,231,48),shift_at_workplace)
	end_shift_button=button_at("Завершить смену",Rect2(0,0,231,48),end_service_shift)
	handback_button=button_at("Сдать машину",Rect2(0,0,231,48),service_handback)
	for b in [workplace_button,shop_button,shift_board_button,handback_button]: hud_button_style(b,"access")
	hud_button_style(end_shift_button,"alert")
	profession_select.setup(self)

func place_control(c: Control, r: Rect2) -> void:
	if c.position!=r.position:
		c.position=r.position
	if c.size!=r.size:
		c.size=r.size

func layout_hud() -> void:
	if not is_instance_valid(overlay):
		return
	var bounds:=get_viewport().get_visible_rect()
	if OS.get_name()=="Android":
		var physical:=Rect2(DisplayServer.get_display_safe_area())
		var screen_to_ui:=get_viewport().get_screen_transform().affine_inverse()
		var usable:=bounds.intersection(screen_to_ui*physical)
		if usable.has_area():
			bounds=usable
	fit_interface(bounds)

func fit_interface(bounds:Rect2) -> void:
	var zoom:=minf(bounds.size.x/1280.0,bounds.size.y/720.0)
	if zoom<=0:
		return
	ui.transform=Transform2D(0.0,Vector2.ONE*zoom,0.0,bounds.position)
	apply_layout(bounds.size/zoom)
	clear_touches()

func apply_layout(size: Vector2) -> void:
	var w:=size.x
	var h:=size.y
	overlay.size=size
	joy_center=Vector2(128,h-126)
	overlay.joy_center=joy_center
	overlay.joy_radius=JOY_RADIUS
	overlay.map_rect=Rect2(w-164,82,144,144) if driving else Rect2(16,14,132,132)
	var info_width:=minf(668.0,w-632.0) if driving else minf(600.0,w-680.0)
	var info_x:=16.0 if driving else 170.0
	place_control(hud_panel,Rect2(info_x,14,info_width,124))
	place_control(status,Rect2(info_x+13,21,info_width-25,30))
	place_control(evidence,Rect2(info_x+13,55,info_width-25,77))
	place_control(foot_tools_button,Rect2(w-164,16,148,50))
	place_control(view_button,Rect2(w-488,16,148,50))
	place_control(sensitivity_button,Rect2(w-330,16,150,50))
	place_control(quality_button,Rect2(w-488,74,148,50))
	place_control(quality_mode_button,Rect2(w-330,74,150,50))
	place_control(reset_button,Rect2(w-488,132,148,50))
	place_control(history_button,Rect2(w-147,294,130,48))
	place_control(career_button,Rect2(16,150,184,48))
	place_control(profession_button,Rect2(16,469,190,46))
	place_control(workplace_button,Rect2(242,397,231,48))
	place_control(shop_button,Rect2(242,451,231,48))
	place_control(shift_board_button,Rect2(242,343,231,48))
	place_control(end_shift_button,Rect2(242,505,231,48))
	place_control(handback_button,Rect2(242,451,231,48))
	profession_select.layout(size)
	place_control(garage_button,Rect2(16,208,184,48))
	place_control(station_button,Rect2(16,266,184,48))
	place_control(weather_button,Rect2(w-330,132,150,50))
	place_control(headlamp_button,Rect2(16,408,210,48))
	place_control(recover_button,Rect2(16,466,210,44))
	place_control(climate_label,Rect2(258,146,minf(360.0,w-700.0),42))
	place_control(district_label,Rect2(258,185,minf(360.0,w-700.0),36))
	place_control(radar_button,Rect2(258,232,214,46))
	place_control(fuel_button,Rect2(242,392,252,48))
	place_control(taxi_button,Rect2(242,343,224,50))
	place_control(citizen_button,Rect2(258,286,214,46))
	place_control(station_action_button,Rect2(w-256,h-155,240,62))
	place_control(drive_mode_button,Rect2(16,150,210,48))
	place_control(auto_button,Rect2(16,208,210,48))
	place_control(auto_label,Rect2(22,266,214,74))
	place_control(steer_left_button,Rect2(22,h-167,96,82))
	place_control(steer_right_button,Rect2(130,h-167,96,82))
	place_control(traffic_button,Rect2(480,232,210,46))
	place_control(traffic_ns,Rect2(480,286,210,46))
	place_control(traffic_ew,Rect2(480,340,210,46))
	place_control(traffic_stop,Rect2(480,394,210,46))
	place_control(crew_order_button,Rect2(480,286,210,46))
	place_control(crew_escort_button,Rect2(480,340,210,46))
	place_control(crew_recall_button,Rect2(480,394,210,46))
	place_control(dispatch_request_button,Rect2(w-164,234,148,50))
	if is_instance_valid(radio_panel) and radio_panel.visible:
		refresh_radio_panel()
	place_control(social_cancel_button,Rect2(w-369,342,208,47))
	place_control(dispatch_action_button,Rect2(w-256,h-297,240,62))
	place_control(custody_action_button,Rect2(w-256,h-297,240,62))
	place_control(dispatch_cancel_button,Rect2(w-401,h-297,133,58))
	for i in range(dispatch_report_buttons.size()):
		place_control(dispatch_report_buttons[i],Rect2(w-512+float(i%2)*256.0,h-430+floori(float(i)/2.0)*62.0,240,56))
	place_control(sprint_button,Rect2(w-401,h-87,133,65))
	place_control(target_button,Rect2(w-256,h-226,240,62))
	place_control(backup_button,Rect2(w-256,h-297,240,62))
	place_control(abort_button,Rect2(w-256,h-226,240,62))
	place_control(stop_button,Rect2(w-256,h-297 if driving else h-155,240,62))
	place_control(doc_button,Rect2(w-256,h-155,240,62))
	place_control(fine_button,Rect2(w-256,h-87,116,65))
	place_control(release_button,Rect2(w-135,h-87,119,65))
	place_control(hint,Rect2(258,h-110,maxf(180.0,w-700),94))
	if is_instance_valid(impulse_marker.reticle): impulse_marker.layout(size)
	place_control(enter_button,Rect2(w-401,h-165,133,58))
	place_control(siren_button,Rect2(w-401,h-231,133,58))
	place_control(gas_button,Rect2(w-135,h-169,119,75))
	place_control(brake_button,Rect2(w-256,h-169,116,75))
	place_control(reverse_button,Rect2(w-135,h-87,119,65))
	layout_tablet(size)
	if driving:
		dash.layout(size)
	else:
		foot_objective.relayout()
	equipment_tray.layout()
	private_market.layout()
	player_gear.layout()
	overlay.queue_redraw()

func toggle_foot_tools() -> void:
	if driving or radio_panel.visible or tablet_open or history_open or profession_select.visible: return
	foot_tools_open=not foot_tools_open
	clear_touches()
	sync_foot_tools()

func sync_foot_tools() -> void:
	var field:=not driving and not tablet_open and not history_open and not radio_panel.visible and not profession_select.visible
	if not field: foot_tools_open=false
	foot_tools_button.visible=field
	foot_tools_button.text="Свернуть" if foot_tools_open else "Настройки"
	quality_mode_button.visible=field and foot_tools_open
	equipment_tray.refresh()
	private_market.refresh()
	player_gear.sync_role()
	player_gear.refresh()
	if driving: return # DriveConsole owns its own controls, including weather.
	for control in [view_button,sensitivity_button,quality_button,reset_button]:
		control.visible=field and foot_tools_open
	weather_button.visible=field and foot_tools_open and not indoors
	foot_objective.refresh()

func open_professions() -> void:
	if not employment.visible_controls(self): return
	clear_touches()
	profession_select.present(false)
	update_hud()

func open_city_shop() -> void:
	if not employment.visible_controls(self) or not employment.can_shop(self): return
	if profession=="police" and employment.at(self,"police"):
		show_garage()
		return
	clear_touches()
	notice="Покупки доступны у стойки."
	profession_select.present(true)
	foot_objective.refresh()

func close_professions() -> void:
	if not profession_select.visible: return
	profession_select.hide()
	profession_select.used_stage=""
	clear_touches()
	update_hud()

func place_at_profession() -> void:
	first_person=false
	if not profession in ["taxi","medical","fire"]: return
	officer.position=taxi.base_for(profession)
	yaw=PI/2 if profession=="taxi" else -PI/2
	officer.rotation.y=yaw
	pitch=0.29
	camera_distance=6.2

func change_work(which: String) -> void:
	# No selector and no teleport. This is called only from an authorized local desk action.
	if dispatch.phase=="offered": cancel_dispatch()
	radio_pending.clear()
	cancel_navigation(true)
	clear_touches()
	profession=which
	career.player_on_duty=which=="police"
	profession_art.change(self,profession)
	selected=-1
	next_dispatch_at=clock+8.0
	employment.confirm_until=-99.0

func employment_action() -> void:
	if not employment.visible_controls(self): return
	var desk:=employment.near(self)
	if desk.is_empty(): return
	if profession=="none":
		if employment.blocked_cases(self) or taxi.active(): return
		employment.role_history("hired",desk)
		change_work(desk)
		notice="Вы приняты: "+CityEmployment.PLACES[desk]+". "+("Начните смену у стойки своего участка." if desk=="police" else "Возьмите машину у своей базы.")
		if desk=="police": return_patrol_to_base_if_clear()
	elif profession!=desk:
		notice="Сначала увольтесь у стойки своей базы: "+CityEmployment.PLACES[profession]+"."
	else:
		var why:=employment.reason(self)
		if profession!="taxi":
			if employment.blocked_cases(self):
				notice="Сначала завершите смену, чтобы закрыть открытое дело."
				update_hud()
				return
			if duty_shift_active() or service_release_pending:
				notice="Сначала завершите смену и безопасно выйдите из машины."
				update_hud()
				return
			if clock>employment.confirm_until:
				employment.confirm_until=clock+6.0
				notice="Нажмите «Подтвердить увольнение». Прогресс и деньги сохранятся."
				update_hud()
				return
		elif not why.is_empty():
			notice=why
			update_hud()
			return
		employment.role_history("resigned",profession)
		change_work("none")
		notice="Вы уволились. Деньги, достижения, машины и профессиональный прогресс сохранены."
	save_profile()
	update_hud()

func return_patrol_to_base_if_clear() -> void:
	if parking.parked("police",patrol_car): return
	var spot:=parking.find_free("police")
	if spot.is_finite():
		patrol_car.position=spot
		patrol_car.rotation.y=parking.yaw("police")

func duty_shift_active() -> bool:
	if profession=="police": return career.active and career.player_on_duty
	return profession in ["medical","fire"] and taxi.active() and not service_release_pending

func near_own_shift_base() -> bool:
	if not profession in ["police","medical","fire"] or employment.personal_driving:
		return false
	if indoors:
		return interiors.active==profession and not driving
	var point: Vector3=patrol_car.position if driving else officer.position
	var base: Vector3=STATION_POINT if profession=="police" else taxi.base_for(profession)
	# The forecourt, nearby curb and the matching interior qualify; no bay alignment.
	return Vector2(point.x-base.x,point.z-base.z).length_squared()<=SHIFT_CLOSE_BASE_RADIUS*SHIFT_CLOSE_BASE_RADIUS

func shift_at_workplace() -> void:
	if employment.visible_controls(self) and profession=="police" and employment.at(self,"police") and not career.active:
		return_patrol_to_base_if_clear()
		start_career_shift()

func service_handback() -> void:
	if not duty_shift_active(): return
	if profession=="police":
		if driving and parking.parked("police",patrol_car) and use_duty_vehicle():
			notice="Патрульная машина сдана. Смена продолжается."
			update_hud()
		return
	if profession not in ["medical","fire"]: return
	if taxi.phase=="home":
		if driving: taxi.finish(self)
		else:
			notice="Сядьте в машину и подтвердите сдачу в размеченном месте."
			update_hud()
	else: taxi.request_home(self)

func end_service_shift() -> void:
	if not duty_shift_active() or employment.personal_driving: return
	if not near_own_shift_base():
		notice="Завершить смену можно только у своей базы."
		update_hud()
		return
	if driving and absf(patrol_car.speed)>0.45:
		notice="Остановитесь у своей базы, чтобы завершить смену."
		update_hud()
		return
	close_radio_for_action()
	cancel_navigation(true)
	clear_touches()
	patrol_car.set_siren(false)
	service_radio.cancel_shift()
	if profession=="police":
		clear_duty_cases()
		var row:=career.settle(true,not career.due())
		notice="Смена завершена. За завершённую работу начислено %d AZN."%int(row.get("total",0))
	else:
		fuel_stops.foot_recovery=false
		fuel_stops.stranded_key=""
		if taxi.vehicle_checked_out:
			patrol_car.speed=0.0
			if driving: use_duty_vehicle()
			if driving:
				service_release_pending=true
				taxi.phase="off"
				taxi.sync_target(self)
			else: taxi.detach(self,false)
		else:
			taxi.phase="off"
			taxi.sync_target(self)
		notice="Смена завершена. Выполненные выезды оплачены; незавершённый снят."
		if service_release_pending: notice+=" Выйдите, когда место у двери освободится."
	save_profile()
	update_hud()

func clear_duty_cases() -> void:
	if dispatch.active():
		for id in [dispatch.target,incident_secondary]:
			if id>=0: cars[id].state="drive"; cars[id].speed=0.0
		zone_events.finish_crash(dispatch.serial)
		dispatch.reset()
		incident_secondary=-1
		incident_secondary_marker.hide()
		incident_scene.hide()
	if pursuit.active():
		cars[pursuit.target].fleeing=false
		pursuit.reset()
	if stopped_car>=0:
		cars[stopped_car].state="drive"
		stopped_car=-1
	examined=false
	selected=-1
	checked_groups.clear()
	charges.clear()
	if not social_dispatch.call.is_empty(): social_dispatch.clear_call("",false)
	if not social_dispatch.reaction.is_empty(): social_dispatch.finish_reaction(true)
	close_tablet()
	if roads.manual_node>=0: finish_traffic_control(false)
	if escort_unit_id>=0: end_escort_duty(false)
	for id in crew_radio_jobs.keys():
		var job: Dictionary=crew_radio_jobs[id]
		var target:=int(job.get("target",-1))
		if target>=0 and cars[target].state=="incident": cars[target].state="drive"; cars[target].speed=0.0
		restore_radio_unit(int(id),job)
	crew_radio_jobs.clear()
	radio_pending.clear()
	if is_instance_valid(response_alarm): response_alarm.stop()
	remove_response()
	abandon_duty_custody()

func abandon_duty_custody() -> void:
	var loose: Array[Dictionary]=[]
	if custody.active(): loose.append(custody.pending.duplicate())
	custody.pending={}
	custody.remaining=0.0
	custody_actor.hide()
	custody_label.hide()
	for row in transfers.waiting: loose.append(row)
	for id in transfers.jobs.keys():
		var job: Dictionary=transfers.jobs[id]
		loose.append(job.row)
		for key in ["passenger","deputy","label"]:
			if is_instance_valid(job.get(key)): job[key].queue_free()
		if cars[id].state=="parked": cars[id].state="drive"
		if not cars[id].turning: cars[id].next_edge=-1
	transfers.waiting.clear()
	transfers.jobs.clear()
	for row in loose:
		if row.has("transfer"): row.transfer="abandoned"
		var key:=int(row.get("key",-1))
		custody.completed_keys.erase(key)
		for entry in population.people:
			if int(entry.citizen_id)==key:
				entry.body.show()
		var guest: Dictionary=social.by_key(key)
		if not guest.is_empty():
			guest.away_until=0.0
			guest.node.show()
		for item in cars:
			if not item.has("service_role") and item.state=="impounded" and driver_key(item)==key:
				item["return_unresolved"]=true
				item.impound_until=clock
				break

func refresh_work_controls() -> void:
	var enabled:=employment.visible_controls(self)
	var desk:=employment.near(self) if enabled else ""
	profession_button.visible=enabled
	workplace_button.visible=not desk.is_empty()
	shop_button.visible=enabled and ((profession=="police" and garage_access()) or employment.at(self,"shop") or (profession in ["taxi","medical","fire"] and employment.at(self,profession)))
	shop_button.disabled=not employment.can_shop(self)
	shift_board_button.visible=desk=="police" and profession=="police" and not career.active
	var free_ui:=not tablet_open and not history_open and not radio_panel.visible and not profession_select.visible and (not driving or not dash.settings)
	end_shift_button.visible=free_ui and duty_shift_active() and near_own_shift_base()
	var police_return:=profession=="police" and duty_shift_active() and driving and not employment.personal_driving and parking.parked("police",patrol_car)
	handback_button.visible=free_ui and (police_return or (profession in ["medical","fire"] and taxi.vehicle_checked_out and not service_release_pending))
	handback_button.text="Сдать машину" if police_return or taxi.phase=="home" else "В парк"
	if handback_button.visible: shop_button.visible=false
	if not desk.is_empty():
		workplace_button.text="Устроиться на работу" if profession=="none" else (("Подтвердить увольнение" if profession!="taxi" and clock<=employment.confirm_until else "Уволиться") if profession==desk else "Уже трудоустроены")

func taxi_action() -> void:
	if profession in ["none","police"] or profession_select.visible: return
	if taxi.active():
		if taxi.vehicle_checked_out: taxi.service(self)
		elif taxi.near_role(self)==profession: taxi.cancel_waiting(self)
	else:
		taxi.start(self,profession)

func refresh_taxi_hud() -> void:
	taxi.sync_clock(climate.hour())
	overlay.taxi_depot_pos=Vector2(EveningTaxi.DEPOT.x,EveningTaxi.DEPOT.z)
	overlay.taxi_depot_mapped=true
	overlay.hospital_pos=Vector2(taxi.public_services.HOSPITAL.x,taxi.public_services.HOSPITAL.z)
	overlay.fire_base_pos=Vector2(taxi.public_services.FIRE_STATION.x,taxi.public_services.FIRE_STATION.z)
	overlay.city_shop_pos=Vector2(CityEmployment.SHOP.x,CityEmployment.SHOP.z)
	overlay.personal_car_pos=Vector2(employment.personal_pos.x,employment.personal_pos.z)
	overlay.personal_car_mapped=employment.own_car and not employment.personal_driving
	refresh_work_controls()
	if profession=="police" and not employment.personal_driving:
		taxi_button.visible=false
		status.text="ДПС · %s · %d XP · реп. %d/100"%[career.rank_name(),career.xp,career.reputation] if not pursuit.active() else status.text
		if not pursuit.active(): evidence.text+="\nРост: "+career.next_rank_short()
		if not driving and employment.near_personal(self):
			enter_button.visible=true
			enter_button.text="Личная машина"
		return
	for b in [radar_button,target_button,stop_button,citizen_button,career_button,history_button,garage_button,dispatch_action_button,dispatch_cancel_button,traffic_button,crew_order_button,crew_escort_button,crew_recall_button,backup_button,custody_action_button,siren_button,abort_button]:
		b.visible=false
	for b in dispatch_report_buttons: b.visible=false
	overlay.pursuit_active=false
	stopped_marker.visible=false
	status.text=CityEmployment.NAMES[profession].to_upper()+"  •  "+climate.time_text()
	if employment.personal_driving:
		taxi_button.visible=false
		status.text="ЛИЧНЫЙ ТРАНСПОРТ • "+climate.time_text()
		evidence.text="Остановитесь у обочины, чтобы выйти."
		enter_button.visible=true
		enter_button.text="Выйти"
		overlay.target_visible=false
		return
	var has_personal:=employment.near_personal(self)
	if profession=="none":
		taxi_button.visible=false
		enter_button.visible=has_personal
		enter_button.text="Личная машина"
		evidence.text="Устройся на работу: участок, таксопарк «Янтарь»,\nбольница или депо № 2. Мастерская «Маяк» открыта."
		overlay.target_visible=false
		return
	if service_release_pending:
		taxi_button.visible=false
		enter_button.visible=driving
		enter_button.disabled=false
		enter_button.text="Выйти"
		return
	if not taxi.allowed(self):
		enter_button.visible=has_personal
		enter_button.text="Личная машина"
		overlay.target_visible=true
		var spot:=taxi.base_for(profession)
		overlay.target_pos=Vector2(spot.x,spot.z)
		evidence.text={"taxi":"Таксопарк «Янтарь» · поездок %d · %d AZN"%[taxi.jobs,taxi.earned],"medical":"Городская больница · доставлено: %d"%taxi.medical_jobs,"fire":"Пожарное депо № 2 · завершено выездов: %d"%taxi.fire_jobs}[profession]
		taxi_button.visible=not driving and not indoors and not history_open and not tablet_open and not radio_panel.visible and not profession_select.visible and taxi.near_role(self)==profession
		if taxi_button.visible:
			taxi_button.disabled=not taxi.can_begin(self,profession)
			taxi_button.text={"taxi":"Взять такси","medical":"Взять скорую","fire":"Взять пожарную"}[profession]
			if taxi.active() and not taxi.vehicle_checked_out:
				taxi_button.text="Отменить ожидающий выезд"
				taxi_button.disabled=false
		else:
			evidence.text+="\nВернитесь к своей базе, чтобы взять машину."
		return
	if profession in ["medical","fire"]:
		enter_button.visible=driving or nearby_patrol_car()
		enter_button.disabled=false
		enter_button.text="Выйти" if driving else "Сесть"
	siren_button.visible=can_use_siren()
	if not siren_button.visible and patrol_car.siren_on: patrol_car.set_siren(false)
	if taxi.phase=="awaiting":
		taxi_button.visible=false
		evidence.text="Ожидается команда диспетчера. Откройте «Рация»."
		overlay.target_visible=false
		return
	taxi_button.visible=not (driving and dash.settings) and not tablet_open and not history_open and not radio_panel.visible and not profession_select.visible
	taxi_button.disabled=not taxi.action_available(self)
	taxi_button.text=taxi.action_text()
	evidence.text="%s  ·  %.0f м\n%s  |  %d AZN"%[taxi.place_name(),patrol_car.position.distance_to(taxi.target()),taxi.progress_text(),career.balance]
	overlay.target_pos=Vector2(taxi.target().x,taxi.target().z)
	overlay.target_visible=true

func refresh_social_hud() -> void:
	var field:=profession=="police" and not employment.personal_driving and not indoors and not tablet_open and not history_open and not radio_panel.visible
	social_cancel_button.visible=field and social_dispatch.active()
	overlay.social_scene_visible=field and social_dispatch.active()
	overlay.social_points.clear()
	for z in SocialCity.ZONES:
		var spot: Vector3=z.center
		overlay.social_points.append(Vector2(spot.x,spot.z))
	if not field: return
	if social_dispatch.active():
		var place: Vector3=social_dispatch.scene()
		overlay.social_scene_pos=Vector2(place.x,place.z)
		evidence.text=social_dispatch.text()+"\n"+String(SocialCity.ZONES[int(social_dispatch.call.zone)].name)+" · %.0f м"%officer.position.distance_to(place)
	if not social_dispatch.reaction.is_empty():
		var n: Node3D=social_dispatch.reaction.node
		var spot: Vector3=n.position
		overlay.social_scene_pos=Vector2(spot.x,spot.z)
		overlay.social_scene_visible=true
		var threat: bool=social_dispatch.reaction.kind=="threat"
		evidence.text=("АГРЕССИВНАЯ РЕАКЦИЯ" if threat else "ПЕШАЯ ПОГОНЯ")+" · %.0f м"%officer.position.distance_to(spot)+"\nПодойдите, чтобы задержать."
		citizen_button.visible=not driving
		citizen_button.text="Остановить и задержать"
		citizen_button.disabled=not social_dispatch.within_reach()
		social_cancel_button.visible=false

func update_hud() -> void:
	status.text="ДПС  |  Очки %d  |  Проверки %d  |  %d AZN"%[score,cases,fine_total]
	var idx:=stopped_car if stopped_car>=0 else selected
	evidence.text="Лимит 50 км/ч · Выберите автомобиль"
	if idx>=0 and idx<cars.size():
		var c:=cars[idx]
		var n:=c["node"] as Node3D
		evidence.text="%s  |  Радар %d км/ч  |  Макс. %d км/ч\nДистанция %.0f м"%[c["plate"],roundi(c["speed"]*3.6),roundi(c["peak"]),officer.position.distance_to(n.position)]
		if c.get("red_light",false):
			evidence.text+="  |  Красный: зафиксирован"
		if examined:
			evidence.text+="  |  Права: %s  •  Страховка: %s"%["есть" if c["license"] else "нет","есть" if c["insurance"] else "нет"]
		stopped_marker.position=n.position+Vector3(0,0.13,0)
		stopped_marker.visible=true
	else:
		stopped_marker.visible=false
	hint.text=notice
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var close:=can_examine()
	target_button.visible=stopped_car<0
	target_button.disabled=stopped_car>=0
	target_button.text="Следующее авто" if targetable(selected) else "Выбрать авто"
	stop_button.visible=stopped_car<0
	stop_button.disabled=stopped_car>=0 or (selected<0 and closest()<0)
	doc_button.text="Планшет проверки"
	doc_button.visible=stopped_car>=0
	doc_button.disabled=not close
	fine_button.visible=false
	release_button.visible=false
	history_button.visible=not driving
	enter_button.visible=driving or nearby_patrol_car()
	enter_button.text="Выйти" if driving else "В патрульную"
	enter_button.disabled=profession=="taxi" and driving and absf(patrol_car.speed)>0.45
	gas_button.visible=driving
	brake_button.visible=driving
	reverse_button.visible=driving
	recover_button.visible=driving
	recover_button.disabled=absf(patrol_car.speed)>0.6 or clock-last_recovery_at<3.0
	siren_button.visible=can_use_siren()
	siren_button.text="Сирена: ВКЛ" if patrol_car.siren_on else "Сирена"
	sprint_button.visible=not driving
	if driving:
		status.text="ПАТРУЛЬ • %03d км/ч  |  %s  |  Очки %d"%[roundi(absf(patrol_car.speed)*3.6),"R" if patrol_car.speed<-0.05 else "D",score]
		if idx<0:
			evidence.text="Лимит 50 км/ч  |  Контакты: %d  |  %s"%[collision_count,"Маячки включены" if patrol_car.siren_on else "Сирена выключена"]
		target_button.visible=stopped_car<0 and absf(patrol_car.speed)<12.0
		stop_button.visible=target_button.visible
		doc_button.visible=false
		fine_button.visible=false
		release_button.visible=false
	backup_button.visible=pursuit.active()
	backup_button.disabled=pursuit.backup_requested
	abort_button.visible=pursuit.active()
	if pursuit.active():
		target_button.visible=false
		stop_button.visible=false
		history_button.visible=false
		var suspect:=cars[pursuit.target]
		var dist:=officer.position.distance_to((suspect["node"] as Node3D).position)
		status.text="ПОГОНЯ  |  %s  |  %.0f сек."%[suspect["plate"],maxf(0.0,PursuitSession.TIME_LIMIT-pursuit.elapsed)]
		var backup_text: String="Подкрепление: %d сек."%ceili(pursuit.backup_eta) if pursuit.backup_requested and pursuit.backup_eta>0.00001 else (("Поддержка активна · экипаж рядом" if response_arrived else "Поддержка активна · экипаж в пути") if pursuit.backup_requested else "Можно вызвать поддержку")
		evidence.text="Дистанция %.0f м  |  Готовность %.0f%%\n%s"%[dist,100.0*pursuit.compliance/PursuitSession.HOLD_SECONDS,backup_text]
	update_dispatch_hud()
	career_button.visible=not driving and not pursuit.active() and not dispatch.active() and stopped_car<0
	career_button.text="Карьера" if career.active else "Новая смена"
	garage_button.visible=not driving and no_open_cases()
	garage_button.text="Гараж" if garage_access() else "Участок"
	overlay.station_pos=Vector2(STATION_POINT.x,STATION_POINT.z)
	if not career.can_accept() and stopped_car<0 and not pursuit.active() and not dispatch.active():
		target_button.visible=false
		stop_button.visible=false
	if not pursuit.active() and not dispatch.active() and not driving:
		status.text="Смена %d | %s | %d XP | %d AZN"%[career.shift_number,career.rank_name(),career.xp,career.balance]
		if idx<0:
			var left:=maxi(0,ceili(CareerState.SHIFT_SECONDS-career.elapsed))
			evidence.text="Репутация %d/100 | Штрафы %d AZN | %s"%[career.reputation,fine_total,("%02d:%02d"%[left/60,left%60]) if career.active else "Смена завершена"]
	overlay.pursuit_active=pursuit.active()
	refresh_driving_assist()
	overlay.driving=driving
	overlay.patrol_pos=Vector2(patrol_car.position.x,patrol_car.position.z)
	view_button.text="Салон" if driving and first_person else ("1-е лицо" if first_person else "3-е лицо")
	sensitivity_button.text="Камера x%.1f"%sensitivity
	quality_button.text="Ultra Low · 30" if effective_ultra() else ["Low · 30","Med · 45","High · 60"][effective_quality()]
	quality_button.tooltip_text="Нажмите для ручной графики" if graphics_auto else "Переключить ручное качество (сохраняется)"
	quality_mode_button.text=("Авто · мин. "+["Low","Med"][graphics_floor]) if graphics_auto else "Графика: вручную"
	sprint_button.text="Бег: ВКЛ" if sprint_enabled else "Бег"
	overlay.player_pos=Vector2(officer.position.x,officer.position.z)
	overlay.player_yaw=yaw
	overlay.car_positions.clear()
	overlay.ambient_patrol_positions.clear()
	overlay.transport_positions.clear()
	for car in cars:
		if car["state"]=="impounded":
			continue
		var n:=car["node"] as Node3D
		if transfers.jobs.has(int(car["id"])):
			overlay.transport_positions.append(Vector2(n.position.x,n.position.z))
		elif is_ambient_patrol(car):
			overlay.ambient_patrol_positions.append(Vector2(n.position.x,n.position.z))
		else:
			overlay.car_positions.append(Vector2(n.position.x,n.position.z))
	overlay.pedestrian_positions.clear()
	for person in population.bodies:
		if person.visible:
			overlay.pedestrian_positions.append(Vector2(person.position.x,person.position.z))
	if overlay.venue_positions.is_empty():
		for site in range(CityVenues.SITES.size()):
			var poi:=city_venues.site_position(site)
			overlay.venue_positions.append(Vector2(poi.x,poi.z))
		overlay.lantern_pos=Vector2(LanternPark.CENTER.x,LanternPark.CENTER.z)
	overlay.foot_patrol_positions.clear()
	for unit in foot_patrol.units:
		overlay.foot_patrol_positions.append(Vector2(unit.position.x,unit.position.z))
	overlay.street_crime_visible=street_crime.active() and not indoors
	var conflict_map:=city_conflict.map_position()
	overlay.city_conflict_pos=Vector2(conflict_map.x,conflict_map.z) if not indoors and conflict_map.is_finite() else Vector2.INF
	overlay.city_conflict_active=city_conflict.active()
	if overlay.street_crime_visible:
		var crime_pos:=street_crime.position()
		overlay.street_crime_pos=Vector2(crime_pos.x,crime_pos.z)
	refresh_station_hud()
	var person_index:=near_citizen()
	citizen_button.visible=person_index>=0 and not driving and not indoors and base_case_clear() and social_dispatch.reaction.is_empty() and (career.can_accept() or (career.player_on_duty and career.active and social_dispatch.active())) and not history_open and not tablet_open
	citizen_button.disabled=person_index<0
	citizen_button.text="Проверить документы" if person_index>=0 else "Гражданин: подойдите"
	if career.can_accept() and street_crime.can_detain(officer.position,driving) and no_open_cases() and not indoors and not history_open and not tablet_open:
		citizen_button.visible=true
		citizen_button.disabled=false
		citizen_button.text="Задержать подозреваемого"
	radar_button.visible=field_stop_allowed()
	refresh_climate_hud()
	district_label.visible=not indoors
	var zone_name:=RoadNetwork.district(officer.position)
	var flat:=Vector2(officer.position.x,officer.position.z)
	if LanternPark.AREA.has_point(flat) or Rect2(122.5,-22.5,7.0,13.0).has_point(flat):
		zone_name=LanternPark.NAME
	elif absf(officer.position.x)<13.0 and officer.position.z< -11.0 and officer.position.z> -74.0:
		zone_name="Янтарный пассаж"
	district_label.text=zone_name+(" · Час пик" if climate.rush_hour() else "")
	overlay.target_visible=not indoors and idx>=0 and idx<cars.size()
	if overlay.target_visible:
		var n:=cars[idx]["node"] as Node3D
		overlay.target_pos=Vector2(n.position.x,n.position.z)
	if street_crime.active() and not indoors and not overlay.target_visible:
		overlay.target_visible=true
		var suspect_pos:=street_crime.position()
		overlay.target_pos=Vector2(suspect_pos.x,suspect_pos.z)
	refresh_custody_hud()
	if idx<0 and not indoors and not driving and no_open_cases() and not transfers.jobs.is_empty():
		var units: Array[String]=[]
		for job in transfers.jobs.values():
			units.append(transfers.describe(job["row"]))
		evidence.text+="\n"+"   |   ".join(units)
	refresh_traffic_control_hud()
	refresh_taxi_hud()
	refresh_social_hud()
	# Set each interactive control once: hide/show in one refresh discards
	# Godot mouse focus between down and up on desktop.
	dispatch_request_button.visible=service_radio.enabled() and not (radio_panel.visible or tablet_open or history_open or (driving and dash.settings))
	dispatch_request_button.text="Вызов" if profession=="police" and career.can_accept() and police_offer_pending() else "Рация"
	if is_instance_valid(impulse_marker.reticle): impulse_marker.refresh()
	refresh_interior_controls()
	overlay.fuel_points=fuel_stops.map_points()
	fuel_stops.refresh_hud(fuel_button)
	roadside_fuel.update_hud(roadside_fuel_button)
	foot_objective.before_driving()
	dash.sync()
	sync_foot_tools()
	overlay.queue_redraw()
	refresh_tablet()

func smoke_test() -> void:
	var checks:=roads.validate()
	# Run five minutes of the actual connected network.
	for k in range(6000):
		advance_traffic(0.05)
		var owned: Dictionary={}
		for c in cars:
			assert(is_finite(float(c["s"])) and float(c["speed"])>=0.0 and float(c["speed"])<22.0)
			var pose:=car_pose(c,float(c["s"]))
			assert((pose["position"] as Vector3).distance_to((c["node"] as Node3D).position)<0.02)
			checks+=2
			if c["turning"]:
				var junction: int=roads.edges[int(c["edge"])]["to"]
				assert(not owned.has(junction))
				assert(int(roads.owners.get(junction,-1))==int(c["id"]))
				owned[junction]=true
				checks+=2
		assert(owned.size()==roads.owners.size())
		checks+=1
		if k%10==0:
			checks+=population.validate(roads)
			for c in cars:
				var n:=c["node"] as Node3D
				assert(not population.blocks_vehicle(n.position,n.rotation.y))
				checks+=1
	assert(cars.size()==RoadNetwork.CIVILIAN_COUNT)
	assert(route_transitions>100 and turning_transitions>40)
	var moved:=0
	for c in cars:
		if int(c["hops"])>=2:
			moved+=1
	assert(moved>=32,"Traffic must keep moving across linked streets")
	assert(population.completed>=9,"Pedestrian crossings must complete")
	assert(red_events>0,"Reckless drivers must generate actual red-light evidence")
	print("LIVING_NETWORK_OK pedestrians=",population.completed," red=",red_events)
	checks+=3
	print("NETWORK_SMOKE_OK transitions=",route_transitions," turns=",turning_transitions," moving=",moved)
	# Test the actual signal, hold and resume without moving the selected car.
	var chosen:=0
	for i in range(cars.size()):
		if float(cars[i]["speed"])>1.0:
			chosen=i
			break
	var c:=cars[chosen]
	var n:=c["node"] as Node3D
	var original_pos:=n.position
	var original_s: float=c["s"]
	var original_edge: int=c["edge"]
	var original_turning: bool=c["turning"]
	var original_peak: float=c["peak"]
	officer.position=original_pos+Vector3(2,0.16,0)
	selected=chosen
	c["license"]=false
	c["refuses_stop"]=false
	c["wanted"]=false
	c["stolen"]=false
	c["suspended"]=false
	c["refusal"]=false
	request_stop()
	assert(stopped_car==chosen and c["state"]=="parked" and float(c["speed"])==0.0)
	assert(n.position==original_pos and c["s"]==original_s and c["edge"]==original_edge and c["turning"]==original_turning)
	for k in range(40):
		advance_traffic(0.05)
		assert(n.position==original_pos and c["s"]==original_s)
		checks+=1
	assert(float(c["peak"])==original_peak)
	assert(can_examine())
	inspect_documents()
	assert(tablet_open)
	for g in range(Rulebook.GROUPS.size()):
		run_check(g)
	assert(examined)
	charges.assign(Rulebook.actual(c))
	var before:=score
	var expected_fine: int=Rulebook.evaluate(c,charges)["total"]
	conclude(true)
	assert(fine_total==expected_fine and protocols.size()==1 and not tablet_open)
	assert(score==before+10 and cases==1 and stopped_car==-1)
	assert(c["state"]=="drive" and c["edge"]==original_edge)
	checks+=7
	print("IMMEDIATE_STOP_SMOKE_OK")
	checks+=controls_smoke()
	checks+=visual_smoke()
	checks+=vehicle_smoke()
	checks+=lane_recovery_smoke()
	checks+=fine_smoke()
	checks+=living_smoke()
	checks+=pursuit_smoke()
	checks+=dispatch_smoke()
	checks+=tablet_smoke()
	checks+=police_operations_smoke()
	checks+=career_smoke()
	checks+=career_economy_smoke()
	checks+=navigation_smoke()
	checks+=garage_smoke()
	checks+=career_expansion_smoke()
	checks+=station_smoke()
	checks+=citizen_contact_smoke()
	checks+=debt_support_smoke()
	checks+=fast_patrol_reputation_smoke()
	checks+=custody_smoke()
	checks+=station_route_smoke()
	checks+=climate_smoke()
	checks+=realistic_motion_smoke()
	checks+=city_stabilization_smoke()
	checks+=dispatch_decision_smoke()
	checks+=priority_smoke()
	checks+=expanded_city_smoke()
	checks+=intelligent_traffic_smoke()
	checks+=road_contrast_smoke()
	checks+=performance_smoke()
	checks+=emergency_services_smoke()
	checks+=multi_incident_smoke()
	checks+=ambient_patrol_smoke()
	checks+=living_city_closure_smoke()
	checks+=driver_custody_reload_smoke()
	checks+=career_traffic_batch_smoke()
	checks+=traffic_hotpath_smoke()
	checks+=radio_traffic_smoke()
	checks+=crew_driver_026_smoke()
	checks+=autonomous_pursuit_028_smoke()
	checks+=pedestrian_grid_smoke()
	print("PATROL_SMOKE_OK checks=",checks)
	get_tree().quit()

func controls_smoke() -> int:
	var checks:=0
	apply_layout(Vector2(1280,720))
	clear_touches()
	touch_begin(10,joy_center)
	touch_move(10,joy_center+Vector2(0,-JOY_RADIUS))
	assert(joy_vector.y<-0.95 and joy_id==10)
	var prior_yaw:=yaw
	touch_begin(11,Vector2(780,350))
	touch_move(11,Vector2(860,380))
	assert(absf(yaw-prior_yaw)>0.1 and joy_vector.y<-0.95)
	assert(pitch>0.33)
	touch_end(11,Vector2(860,380))
	assert(joy_id==10)
	touch_end(10,joy_center)
	assert(joy_vector==Vector2.ZERO and joy_id==NO_TOUCH)
	checks+=5
	var before_zoom:=camera_distance
	touch_begin(21,Vector2(690,315))
	touch_begin(22,Vector2(820,315))
	touch_move(22,Vector2(940,315))
	assert(camera_distance<before_zoom and camera_distance>=3.0)
	touch_end(21,Vector2(690,315))
	touch_end(22,Vector2(940,315))
	assert(look_touches.is_empty())
	checks+=2
	officer.position=Vector3(5,0.16,-20)
	yaw=0.0
	var before_move:=officer.position
	move_officer(Vector2(0,-1),0.2,false)
	assert(officer.position.z<before_move.z)
	var walk_step:=officer.position.distance_to(before_move)
	before_move=officer.position
	move_officer(Vector2(0,-1),0.2,true)
	assert(officer.position.distance_to(before_move)>walk_step)
	toggle_view()
	assert(first_person and not officer.visible and camera.position.distance_to(officer.position+Vector3(0,1.76,0))<0.001)
	toggle_view()
	assert(not first_person and officer.visible)
	checks+=4
	var before_sprint:=sprint_enabled
	var button_pos:=sprint_button.get_global_rect().get_center()
	touch_begin(32,button_pos)
	touch_end(32,button_pos)
	assert(sprint_enabled!=before_sprint)
	touch_begin(33,button_pos)
	touch_end(33,button_pos,true)
	assert(sprint_enabled!=before_sprint)
	touch_begin(34,joy_center)
	clear_touches()
	assert(joy_id==NO_TOUCH and joy_vector==Vector2.ZERO and look_touches.is_empty() and action_touches.is_empty())
	checks+=3
	for size in [Vector2(1280,720),Vector2(1664,720),Vector2(1920,720)]:
		apply_layout(size)
		for button in action_buttons:
			var rect:=button.get_global_rect()
			assert(rect.position.x>=0 and rect.position.y>=0 and rect.end.x<=size.x+0.01 and rect.end.y<=size.y+0.01)
			checks+=1
		assert(joy_center.y+JOY_RADIUS<size.y)
		checks+=1
	layout_hud()
	print("CONTROLS_SMOKE_OK checks=",checks)
	return checks

func visual_smoke() -> int:
	assert(art.road_mat.albedo_texture!=null)
	assert(art.stone_mat.albedo_texture!=null)
	assert(art.wall_mats.size()==5)
	assert(art.batch_original>100 and art.batch_renderers<art.batch_original)
	var styles: Dictionary={}
	for car in cars:
		var n:=car["node"] as Node3D
		var style: int=n.get_meta("vehicle_style")
		styles[style]=true
		assert(int(n.get_meta("original_geometry_count",0))>25)
		assert(int(n.get_meta("optimized_geometry_count",0))<int(n.get_meta("original_geometry_count",0)))
	assert(styles.size()==3)
	for style in range(3):
		var mesh: ArrayMesh=art.mesh_cache["body%d"%style]
		assert(mesh.get_surface_count()==1)
		assert(mesh.get_aabb().size.z>4.2 and mesh.get_aabb().size.z<4.5)
	print("VISUAL_SMOKE_OK batched=",art.batch_original," batches=",art.batch_renderers," styles=",styles.size())
	return 31

func capture_visuals() -> void:
	var args:=OS.get_cmdline_user_args()
	var index:=args.find("--visual-preview")
	if index<0 or index+1>=args.size():
		get_tree().quit(2)
		return
	var out: String=args[index+1]
	DirAccess.make_dir_recursive_absolute(out)
	# Populate real vehicles at distinct places without changing player saves.
	for k in range(300):
		advance_traffic(0.05)
	officer.position=Vector3(8.6,0.15,-16.0)
	yaw=PI
	officer.rotation.y=yaw
	pitch=0.29
	camera_distance=5.2
	update_camera(1.0)
	update_hud()
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("01_patrol.png"))!=OK:
		get_tree().quit(3)
		return
	# Close view of an actual traffic car and the original officer model.
	var car: Node3D=cars[0]["node"]
	officer.position=car.position+Vector3(2.6,0.15,1.6)
	officer.rotation.y=PI*0.65
	camera.position=car.position+Vector3(5.6,3.0,-6.5)
	camera.look_at(car.position+Vector3(0,0.8,0))
	ui.visible=false
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("02_vehicle.png"))!=OK:
		get_tree().quit(4)
		return
	# Actual driving UI and cockpit captures.
	ui.visible=true
	patrol_car.position=Vector3(5.5,0.08,-25.0)
	patrol_car.rotation.y=0.0
	officer.position=patrol_car.position+Vector3(2,0.1,0)
	enter_exit_vehicle()
	patrol_car.set_siren(true,false)
	patrol_car.speed=8.0
	update_camera(1.0)
	update_hud()
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("03_driving.png"))!=OK:
		get_tree().quit(5)
		return
	drive_mode=2
	update_hud()
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("11_wheel.png"))!=OK:
		get_tree().quit(14)
		return
	drive_mode=1
	update_hud()
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("12_arrows.png"))!=OK:
		get_tree().quit(15)
		return
	drive_mode=0
	update_hud()
	toggle_view()
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("04_cockpit.png"))!=OK:
		get_tree().quit(6)
		return
	# Capture the actual inspection tablet with a deterministic example.
	patrol_car.speed=0.0
	enter_exit_vehicle()
	var sample: Dictionary=cars[0]
	sample["state"]="parked"
	sample["speed"]=0.0
	sample["peak"]=68.0
	sample["license"]=false
	stopped_car=0
	selected=0
	officer.position=(sample["node"] as Node3D).position+Vector3(2,0.16,0)
	inspect_documents()
	for g in range(Rulebook.GROUPS.size()):
		run_check(g)
	charges.assign(Rulebook.actual(sample))
	refresh_tablet()
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("05_tablet.png"))!=OK:
		get_tree().quit(7)
		return
	set_tablet_tab(1)
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("08_database.png"))!=OK:
		get_tree().quit(11)
		return
	set_tablet_tab(2)
	set_catalog_filter(1)
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("09_catalog.png"))!=OK:
		get_tree().quit(12)
		return
	close_tablet()
	# Capture a crossing from the actual live city, not a mock-up.
	for k in range(100):
		advance_traffic(0.05)
	var walker: Dictionary=population.people[0]
	for person in population.people:
		if person["crossing"]:
			walker=person
			break
	var body:=walker["body"] as Node3D
	ui.visible=false
	camera.position=body.position+Vector3(5.0,3.2,6.8)
	camera.look_at(body.position+Vector3(0,0.9,0))
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("06_living_city.png"))!=OK:
		get_tree().quit(8)
		return
	# Capture a real incident after the inspection and living city previews.
	sample["state"]="drive"
	stopped_car=-1
	selected=-1
	examined=false
	checked_groups.clear()
	charges.clear()
	ui.visible=true
	for i in range(80):
		if offer_dispatch(0):
			break
		advance_traffic(0.1)
	if not dispatch.active():
		get_tree().quit(9)
		return
	dispatch_action()
	var incident_car:=cars[dispatch.target]["node"] as Node3D
	officer.position=incident_car.position+Vector3(2.0,0.16,0)
	dispatch_action()
	dispatch_action()
	dispatch_action()
	camera.position=incident_car.position+Vector3(7.0,4.4,6.0)
	camera.look_at(incident_car.position+Vector3(0,0.8,0))
	update_hud()
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("07_dispatch.png"))!=OK:
		get_tree().quit(10)
		return
	var saved_fixture:=isolate_service_fixture(dispatch.target)
	for k in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("28_dispatch_decision.png"))!=OK:
		get_tree().quit(32)
		return
	report_dispatch(dispatch.expected_decision())
	for k in range(30):
		advance_traffic(0.05)
	if response_id<0:
		get_tree().quit(19)
		return
	var tow_node:=cars[response_id]["node"] as Node3D
	camera.position=(tow_node.position+incident_car.position)*0.5+Vector3(7,5.2,8)
	camera.look_at((tow_node.position+incident_car.position)*0.5+Vector3(0,0.6,0))
	update_hud()
	for k in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("17_tow.png"))!=OK:
		get_tree().quit(20)
		return
	for k in range(100):
		advance_traffic(0.05)
		if not dispatch.active():
			break
	restore_service_fixture(saved_fixture)
	career.tick(CareerState.SHIFT_SECONDS)
	settle_career_if_ready()
	show_career()
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("10_career.png"))!=OK:
		get_tree().quit(13)
		return
	close_tablet()
	officer.position=STATION_POINT
	patrol_car.position=Vector3(7.8,0.08,-17.0)
	patrol_car.rotation.y=0.0
	patrol_car.speed=0.0
	career.xp=1800
	career.reputation=85
	career.promote()
	career.balance=380
	fleet.choose(1,career.rank_index)
	apply_fleet()
	camera.position=Vector3(-7.0,8.4,-10.0)
	camera.look_at(Vector3(20.0,2.6,-21.0))
	update_hud()
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("13_station.png"))!=OK:
		get_tree().quit(16)
		return
	show_garage()
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("14_garage.png"))!=OK:
		get_tree().quit(17)
		return
	close_tablet()
	show_career()
	toggle_rank_list()
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("15_ranks.png"))!=OK:
		get_tree().quit(18)
		return
	close_tablet()
	officer.position=STATION_POINT
	toggle_station()
	officer.position=StationInterior.ORIGIN+Vector3(0,0.16,3.0)
	yaw=0.0
	first_person=false
	camera.position=StationInterior.ORIGIN+Vector3(0,3.25,7.0)
	camera.look_at(StationInterior.ORIGIN+Vector3(0,1.35,-3.2))
	update_hud()
	for k in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("16_interior.png"))!=OK:
		get_tree().quit(21)
		return
	officer.position=StationInterior.ENTRY
	toggle_station()
	officer.position=Vector3(5.8,0.16,-19.5)
	patrol_car.position=Vector3(3.25,0.08,-20.0)
	patrol_car.rotation.y=0.0
	patrol_car.speed=0.0
	enter_exit_vehicle()
	climate.elapsed=WorldClimate.DAY_SECONDS*22.0/24.0
	climate.mode=1
	climate.lamp_mode=0
	apply_climate()
	camera.position=patrol_car.position+Vector3(5.7,4.0,8.8)
	camera.look_at(patrol_car.position+Vector3(0,0.8,-7.0))
	update_hud()
	for k in range(6):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("18_night.png"))!=OK:
		get_tree().quit(22)
		return
	climate.elapsed=WorldClimate.DAY_SECONDS*14.0/24.0
	climate.mode=2
	climate.tick(6.0)
	apply_climate()
	update_hud()
	for k in range(6):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("19_rain.png"))!=OK:
		get_tree().quit(23)
		return
	climate.mode=3
	apply_climate()
	update_hud()
	for k in range(6):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("20_fog.png"))!=OK:
		get_tree().quit(24)
		return
	climate.mode=1
	climate.elapsed=WorldClimate.DAY_SECONDS*12.0/24.0
	climate.tick(30.0)
	apply_climate()
	patrol_car.position=Vector3(-126,0.08,-161.45)
	patrol_car.rotation.y=-PI/2.0
	patrol_car.speed=0.0
	officer.position=patrol_car.position
	yaw=patrol_car.rotation.y
	camera.position=Vector3(-145,11.5,-150.0)
	camera.look_at(Vector3(-92,1.2,-168.0))
	update_hud()
	for k in range(6):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("21_avenue.png"))!=OK:
		get_tree().quit(25)
		return
	camera.position=Vector3(105,36,105)
	camera.look_at(Vector3(126,2.5,126))
	officer.position=Vector3(90,0.16,126)
	update_hud()
	for k in range(6):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("22_district.png"))!=OK:
		get_tree().quit(26)
		return
	# Same camera, same weather, same road, three graphics presets.
	climate.mode=1
	climate.elapsed=WorldClimate.DAY_SECONDS*12.0/24.0
	climate.wetness=0.0
	patrol_car.position=Vector3(3.25,0.08,-25.0)
	patrol_car.rotation.y=0.0
	patrol_car.speed=0.0
	officer.position=patrol_car.position
	ui.visible=false
	camera.position=Vector3(4.9,4.9,-17.0)
	camera.look_at(Vector3(0.0,0.0,-49.0))
	for profile in range(3):
		quality=profile
		apply_quality()
		apply_climate()
		for k in range(6):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		img=get_viewport().get_texture().get_image()
		if img.is_empty() or img.save_png(out.path_join(["23_road_low.png","24_road_medium.png","25_road_high.png"][profile]))!=OK:
			get_tree().quit(27+profile)
			return
	climate.mode=2
	climate.wetness=1.0
	apply_climate()
	for k in range(6):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("26_road_wet_high.png"))!=OK:
		get_tree().quit(30)
		return
	# Actual animated patrol shell, wet road, brake/reverse materials and night beacon.
	patrol_car.position=Vector3(3.25,0.08,-24.0)
	patrol_car.rotation.y=0.0
	patrol_car.speed=0.0
	patrol_car.steering=0.6
	patrol_car.brake_command=true
	patrol_car.set_inside(false)
	climate.elapsed=WorldClimate.DAY_SECONDS*22.0/24.0
	climate.mode=2
	climate.wetness=1.0
	apply_climate()
	patrol_car.set_siren(true,false)
	patrol_car.update_motion_fx(0.1,false,true)
	patrol_car.update_lights(0.1)
	camera.position=patrol_car.position+Vector3(5.7,2.8,6.0)
	camera.look_at(patrol_car.position+Vector3(0,0.8,0))
	for k in range(6):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("27_realistic_patrol.png"))!=OK:
		get_tree().quit(31)
		return
	patrol_car.set_siren(false,false)
	climate.mode=1
	climate.wetness=0.0
	climate.elapsed=WorldClimate.DAY_SECONDS*23.0/24.0
	patrol_car.position=Vector3(126,0.08,-164.75)
	patrol_car.rotation.y=-PI/2.0
	officer.position=patrol_car.position
	patrol_car.set_inside(false)
	camera.position=Vector3(116,5.4,-158)
	camera.look_at(Vector3(155,0.65,-168))
	ui.visible=false
	for profile in [0,2]:
		quality=profile
		apply_quality()
		apply_climate()
		for k in range(6):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		img=get_viewport().get_texture().get_image()
		var name_value: String="29_night_avenue_low.png" if profile==0 else "30_night_avenue_high.png"
		if img.is_empty() or img.save_png(out.path_join(name_value))!=OK:
			get_tree().quit(33)
			return
	quality=1
	climate.mode=1
	climate.elapsed=WorldClimate.DAY_SECONDS*12.0/24.0
	apply_quality()
	apply_climate()
	driving=false
	first_person=false
	officer.visible=true
	ui.visible=true
	career=CareerState.new()
	close_tablet()
	var preview_person: int=-1
	for person in population.people:
		if not bool(person["crossing"]):
			preview_person=int(person["id"])
			break
	if preview_person<0:
		get_tree().quit(35)
		return
	population.people[preview_person]["citizen_id"]=7
	officer.position=(population.people[preview_person]["body"] as Node3D).position
	debts.assess(7,80)
	open_citizen_contact()
	query_citizen("documents")
	query_citizen("database")
	if citizen_target<0 or not field_debt_button.visible:
		get_tree().quit(36)
		return
	request_or_handoff("citizen")
	update_field_support(2.0)
	refresh_tablet()
	for k in range(6):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img=get_viewport().get_texture().get_image()
	if img.is_empty() or img.save_png(out.path_join("31_debt_and_backup.png"))!=OK:
		get_tree().quit(37)
		return
	cancel_field_support()
	refresh_tablet()
	if not personal_detain_button.visible or not await capture_custody_frame(out,"32_custody_choice.png"):
		get_tree().quit(38)
		return
	begin_personal_custody()
	custody_action()
	# Reproduce an escort and station intake without reading or saving a user profile.
	patrol_car.position=Vector3(3.25,0.08,-22.0)
	patrol_car.rotation.y=0.0
	officer.position=Vector3(6.15,0.16,-19.4)
	officer.rotation.y=0.0
	custody_actor.position=officer.position+Vector3(1.4,0,0.8)
	yaw=0.0
	pitch=0.22
	camera_distance=5.2
	update_camera(1.0)
	update_custody(0.0)
	update_hud()
	if custody.stage()!="escort" or not await capture_custody_frame(out,"33_custody_escort.png"):
		get_tree().quit(39)
		return
	custody_action()
	officer.position=STATION_POINT
	custody_action()
	update_custody(1.0)
	update_camera(1.0)
	update_hud()
	if custody.stage()!="intake" or not await capture_custody_frame(out,"34_station_intake.png"):
		get_tree().quit(40)
		return
	update_custody(4.0)
	show_history()
	show_custody_history()
	if not custody_history_view or not await capture_custody_frame(out,"35_custody_journal.png"):
		get_tree().quit(41)
		return
	close_tablet()
	# Scripted camera and parked starting pose for the preview only.
	ui.visible=false
	officer.visible=false
	patrol_car.set_inside(false)
	patrol_car.position=Vector3(3.25,0.08,-35.0)
	patrol_car.rotation.y=0.0
	patrol_car.doors.tick(3.0)
	patrol_car.doors.play(1)
	patrol_car.doors.play(3)
	patrol_car.doors.tick(0.5)
	camera.fov=49.0
	camera.position=patrol_car.position+Vector3(5.2,2.5,3.15)
	camera.look_at(patrol_car.position+Vector3(0,0.96,0))
	if not await capture_custody_frame(out,"36_patrol_doors.png"):
		get_tree().quit(42)
		return
	patrol_car.doors.tick(2.0)
	var pickup:=Vector3(7.75,0.16,-51.0)
	var stop:=transfers.pickup_stop(self,pickup)
	var preview_unit: Dictionary=cars[ambient_patrol_ids[0]]
	preview_unit.merge({"edge":stop["edge"],"s":stop["s"],"turning":false,"next_edge":-1,"change_to":-1,"speed":0.0,"yield_offset":0.0,"state":"drive"},true)
	update_car(preview_unit)
	transfers.enqueue(self,custody.handoff("citizen",PoliceRecords.citizen_profile(19),career.shift_number,true),pickup)
	transfers.tick(self,0.05)
	transfers.tick(self,1.1)
	var unit_position: Vector3=stop["stop_position"]
	camera.fov=52.0
	camera.position=unit_position+Vector3(5.8,2.75,3.9)
	camera.look_at(unit_position+Vector3(0.95,1.20,0))
	if custody.history.back().get("transfer","")!="boarding" or not await capture_custody_frame(out,"37_crew_boarding.png"):
		get_tree().quit(43)
		return
	transfers.tick(self,1.65)
	ui.visible=true
	officer.visible=true
	update_hud()
	show_history()
	show_custody_history()
	if not await capture_custody_frame(out,"38_transfer_log.png"):
		get_tree().quit(44)
		return
	# Real, newly built street frontage / curb, not a composited mock-up.
	close_tablet()
	climate.mode=1
	climate.elapsed=WorldClimate.DAY_SECONDS*21.25/24.0
	apply_climate()
	taxi.sync_clock(climate.hour())
	officer.position=EveningTaxi.DEPOT
	ui.visible=false
	camera.fov=70
	camera.position=Vector3(4.2,4.1,-9.0)
	camera.look_at(Vector3(-13.5,2.8,-35))
	if not await capture_custody_frame(out,"39_amber_district.png"):
		get_tree().quit(45)
		return
	# Enter the real taxi HUD for a clear player-facing preview.
	career.active=false
	profession="taxi"
	career.player_on_duty=false
	profession_art.change(self,profession)
	taxi.phase="pickup"
	taxi.sync_car(self,EveningTaxi.CURB)
	ui.visible=true
	first_person=false
	yaw=PI
	camera_distance=7.5
	update_camera(1.0)
	update_hud()
	if not await capture_custody_frame(out,"40_taxi_duty.png"):
		get_tree().quit(46)
		return
	taxi.detach(self)
	officer.position=taxi.public_services.HOSPITAL
	ui.visible=false
	camera.position=Vector3(-4.2,5.8,31.4)
	camera.look_at(Vector3(13.4,3.5,32.9))
	if not await capture_custody_frame(out,"41_hospital_district.png"):
		get_tree().quit(47)
		return
	camera.position=Vector3(-3.8,3.9,69.8)
	camera.look_at(Vector3(13.8,2.9,52.0))
	if not await capture_custody_frame(out,"42_fire_station.png"):
		get_tree().quit(48)
		return
	ui.visible=true
	officer.position=taxi.public_services.FIRE_STATION
	profession="fire"
	profession_art.change(self,profession)
	taxi.role="fire"
	taxi.phase="pickup"
	taxi.sync_car(self,taxi.public_services.curb("fire"))
	update_hud()
	if not await capture_custody_frame(out,"43_fire_duty.png"):
		get_tree().quit(49)
		return
	taxi.detach(self)
	profession="medical"
	profession_art.change(self,profession)
	taxi.role="medical"
	taxi.phase="pickup"
	taxi.sync_car(self,taxi.public_services.curb("medical"))
	if not await capture_custody_frame(out,"44_medical_duty.png"):
		get_tree().quit(50)
		return
	taxi.detach(self)
	profession="none"
	profession_art.change(self,profession)
	profession_select.present(false)
	if not await capture_custody_frame(out,"45_work_status.png"):
		get_tree().quit(51)
		return
	profession_select.hide()
	ui.visible=false
	var shot:=46
	for group in ProfessionSelect.ORDER:
		if not await capture_profession_pair(out,group,shot):
			get_tree().quit(shot+6)
			return
		shot+=1
	taxi.detach(self)
	profession="none"
	profession_art.change(self,profession)
	ui.visible=true
	officer.position=CityEmployment.SHOP
	transfers.jobs.clear()
	crew_radio_jobs.clear()
	remove_response()
	notice="Мастерская «Маяк» · личный транспорт"
	profession_select.present(true)
	if not await capture_custody_frame(out,"50_city_shop.png"):
		get_tree().quit(56)
		return
	profession_select.hide()
	officer.position=STATION_POINT
	profession_art.change(self,profession)
	update_camera(1.0)
	update_hud()
	if not await capture_custody_frame(out,"51_world_hiring.png"):
		get_tree().quit(57)
		return
	if not await capture_lantern_park(out):
		get_tree().quit(77)
		return
	if not await capture_social_world(out):
		get_tree().quit(58)
		return
	if not await capture_street_spaces(out):
		get_tree().quit(59)
		return
	if not await capture_district_response(out):
		get_tree().quit(62)
		return
	if not await capture_service_rooms(out):
		get_tree().quit(75)
		return
	print("VISUAL_CAPTURE_OK")
	get_tree().quit()

func capture_service_rooms(out: String) -> bool:
	if taxi.active(): taxi.detach(self)
	driving=false
	close_radio_for_action()
	if tablet_open or history_open: close_tablet()
	ui.show()
	for group in ServiceInteriors.KINDS:
		profession=group
		profession_art.change(self,group)
		officer.position=interiors.exterior(group,STATION_POINT)
		toggle_station()
		if interiors.active!=group: return false
		var room: Vector3=interiors.origin(station)
		var lens:=Vector3(0.0,3.13,6.9) if group=="police" else Vector3(-1.88,3.1,7.14)
		var look:=Vector3(0,1.28,-4.35) if group=="police" else Vector3(2.34,0.87,-3.84)
		if group=="fire":
			lens=Vector3(0.36,3.10,7.22)
			look=Vector3(-0.74,0.85,-2.5)
		officer.position=room+Vector3(0,0.16,4.48)
		interiors.tick(0.25,officer.position,station)
		camera.fov=64
		camera.position=room+lens
		camera.look_at(room+look)
		update_hud()
		if not await capture_custody_frame(out,"interior_%s.png"%group): return false
		if group=="police":
			officer.position=room+Vector3(0,0.16,-2.85)
			camera.position=room+Vector3(0,3.03,-1.55)
			camera.look_at(room+Vector3(0,2.50,-7.76))
			update_hud()
			if not await capture_custody_frame(out,"interior_dispatch_board.png"): return false
			service_door.show_door(String(ServiceInteriors.TITLES[group]),true)
			if not await capture_custody_frame(out,"interior_door_transition.png"): return false
			service_door.dismiss()
		officer.position=room+Vector3(0,0.16,6.62)
		toggle_station()
		if indoors: return false
	return true

func capture_street_spaces(out: String) -> bool:
	ui.hide()
	officer.hide()
	climate.elapsed=WorldClimate.DAY_SECONDS*16.0/24.0
	apply_climate()
	camera.fov=57.0
	camera.position=Vector3(-32.8,2.94,8.35)
	camera.look_at(Vector3(-33.0,1.15,16.0))
	if not await capture_custody_frame(out,"59_walkable_arch.png"): return false
	patrol_car.position=parking.pose("police")
	patrol_car.rotation.y=parking.yaw("police")
	patrol_car.visible=true
	camera.position=Vector3(6.7,5.4,-12.8)
	camera.look_at(Vector3(12.05,0.52,-22.7))
	if not await capture_custody_frame(out,"60_marked_police_parking.png"): return false
	profession="medical"
	career.player_on_duty=false
	career.active=false
	taxi.role=profession
	taxi.phase="awaiting"
	taxi.sync_car(self,parking.pose("medical"))
	ui.show()
	update_camera(1.0)
	update_hud()
	toggle_radio_panel()
	if not radio_panel.visible: return false
	if not await capture_custody_frame(out,"61_medical_radio.png"): return false
	return true

func capture_district_response(out: String) -> bool:
	close_radio_for_action()
	social_dispatch.clear_call("",false)
	notice=""
	ui.hide()
	officer.hide()
	patrol_car.set_inside(false)
	climate.elapsed=WorldClimate.DAY_SECONDS*21.1/24.0
	apply_climate()
	patrol_car.set_beacon_role("medical")
	patrol_car.set_siren(true,false)
	patrol_car.flash_phase=0.47
	patrol_car.beacon_enabled=true
	patrol_car.update_lights(0.0)
	camera.position=Vector3(4.25,3.72,28.8)
	camera.look_at(patrol_car.position+Vector3(0,1.03,0))
	if not await capture_custody_frame(out,"62_ems_red_beacons.png"): return false
	taxi.detach(self)
	if not zone_events.try_start(1): return false
	var center:=Vector3(-10.7,0.16,-66.0)
	officer.position=Vector3(-8.0,0.16,-58.5)
	for i in range(19): social.tick(0.18,21.1,officer.position)
	camera.position=Vector3(-4.7,3.0,-72.2)
	camera.look_at(center+Vector3(0,1.2,0))
	if not await capture_custody_frame(out,"63_market_gathering.png"): return false
	return true

func capture_lantern_park(out: String) -> bool:
	var saved_quality:=quality
	var saved_ultra:=ultra_low
	var saved_auto:=graphics_auto
	quality=0
	ultra_low=false
	graphics_auto=false
	apply_quality()
	ui.hide()
	officer.hide()
	var views: Array=[
		[Vector3(-138.0,3.6,64.9),Vector3(-127.1,1.15,57.7),Vector3(-126,0.16,63),12.5,"park_west_low.png"],
		[Vector3(129.0,3.8,-28.6),Vector3(126.9,1.00,-46.0),LanternPark.CENTER,13.0,"park_lantern_day_low.png"],
		[Vector3(115.5,3.8,-31.8),Vector3(126.5,1.15,-47.0),LanternPark.CENTER,22.0,"park_lantern_night_low.png"]
	]
	for v in views:
		climate.elapsed=WorldClimate.DAY_SECONDS*float(v[3])/24.0
		apply_climate()
		for tick in range(28): social.tick(0.167,float(v[3]),v[2])
		camera.position=v[0]
		camera.fov=57.0
		camera.look_at(v[1])
		if not await capture_custody_frame(out,v[4]): return false
	quality=saved_quality
	ultra_low=saved_ultra
	graphics_auto=saved_auto
	apply_quality()
	return true

func capture_social_world(out: String) -> bool:
	var scenes: Array=[
		[0,13.0,Vector3(-142.0,3.0,69.5),Vector3(-134.5,1.0,62.2),"52_social_park.png"],
		[1,13.0,Vector3(1.2,3.2,37.2),Vector3(11.0,1.0,39.8),"53_social_bus_stop.png"],
		[2,22.0,Vector3(-4.0,3.2,-73.8),Vector3(-11.45,1.0,-68.0),"54_social_market_night.png"],
		[3,22.0,Vector3(5.5,2.7,-56.9),Vector3(11.0,0.84,-52.7),"55_social_alley.png"],
		[4,14.0,Vector3(3.25,3.0,63.4),Vector3(11,0.93,66.5),"56_social_courtyard.png"]
	]
	ui.visible=false
	officer.visible=false
	for shot in scenes:
		var zone: Dictionary=SocialCity.ZONES[int(shot[0])]
		climate.elapsed=WorldClimate.DAY_SECONDS*float(shot[1])/24.0
		apply_climate()
		social.tick(0.22,float(shot[1]),zone.center)
		camera.position=shot[2]
		camera.fov=52.0
		camera.look_at(shot[3])
		if not await capture_custody_frame(out,shot[4]): return false
	profession="police"
	profession_art.change(self,profession)
	career.active=true
	career.player_on_duty=true
	career.elapsed=12.0
	officer.visible=true
	var guest: Dictionary=social.people[0]
	guest.hidden="clean" # deterministic visual fixture, no change to live profiles
	officer.position=guest.home
	social.tick(0.24,13.0,officer.position)
	update_camera(1.0)
	update_hud()
	ui.visible=true
	open_citizen_contact()
	if social_subject<0: return false
	query_citizen("documents")
	query_citizen("database")
	if not await capture_custody_frame(out,"57_social_document_check.png"): return false
	close_tablet()
	social_dispatch.now=social_dispatch.next_offer+1.0
	if not social_dispatch.offer_from_world(): return false
	if not await capture_custody_frame(out,"58_social_dispatch_world.png"): return false
	return true

func capture_profession_pair(out: String, group: String, number: int) -> bool:
	if taxi.active(): taxi.detach(self)
	profession=group
	profession_art.change(self,group)
	var center:=Vector3(7.4,0.08,-18.6) if group=="police" else taxi.curb_for(group)
	if group=="police":
		apply_fleet()
		patrol_car.position=center
		patrol_car.rotation.y=0
	else:
		taxi.role=group
		taxi.phase="pickup"
		taxi.sync_car(self,center)
		taxi.target_node.visible=false
		taxi.passenger.visible=false
		taxi.public_services.smoke.visible=false
	var side: float=-1.0 if center.x>0.0 else 1.0
	var direction: float=-1.0 if center.x>0.0 else 1.0
	officer.visible=true
	officer.position=center+Vector3(side*1.93,0.085,direction*0.85)
	camera.fov=46.0
	camera.position=center+Vector3(side*7.25,3.0,direction*6.05)
	camera.look_at(center+Vector3(side*0.57,1.02,0))
	officer.rotation.y=atan2(-side*7.25,-direction*6.05)
	return await capture_custody_frame(out,"%02d_profession_%s.png"%[number,group])

func capture_custody_frame(out: String,filename: String) -> bool:
	for k in range(4):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var frame:=get_viewport().get_texture().get_image()
	return not frame.is_empty() and frame.save_png(out.path_join(filename))==OK

func city_stabilization_smoke() -> int:
	var checks:=0
	var probe:=PatrolVehicle.new()
	add_child(probe)
	var empty: Array[Node3D]=[]
	# Full-lock city turns must remain possible while holding the gas.
	for side in [-1.0,1.0]:
		probe.position=Vector3(3.25,0.08,9.0)
		probe.rotation.y=0.0
		probe.speed=8.5
		probe.steering=side
		for k in range(150):
			assert(not probe.step(1.0,side,false,0.02,empty))
			checks+=1
			if absf(probe.rotation.y)>=PI*0.5-0.025:
				break
		assert(absf(probe.rotation.y)>=PI*0.5-0.04)
		assert(probe.road_clear(probe.position,probe.rotation.y))
	assert(probe.steering_limit_at(12.0)>0.28)
	assert(probe.steering_limit_at(13.9)>0.25)
	assert(probe.steering_limit_at(23.0)<probe.steering_limit_at(12.0))
	assert(is_equal_approx(probe.corner_speed_at(0.0),probe.max_forward))
	assert(is_equal_approx(probe.corner_speed_at(1.0),8.5))
	var dry_city_limit:=probe.steering_limit_at(12.0)
	probe.traction=0.72
	assert(probe.corner_speed_at(1.0)<8.5 and probe.steering_limit_at(12.0)<dry_city_limit)
	probe.queue_free()
	# Verify every planted footprint, including former intersection trees at z=79.
	assert(not RoadNetwork.roadside_clear(Vector3(11.6,0,79),2.2))
	assert(vegetation_sites.size()>10)
	for site in vegetation_sites:
		assert(RoadNetwork.roadside_clear(site["position"],float(site["radius"])))
		checks+=1
	assert(street_light_sites.size()==174 and street_lights.size()==8)
	for axis_value in RoadNetwork.AXES:
		for segment_value in RoadNetwork.Z_SEGMENTS:
			for offset in [-24.0,0.0,24.0]:
				var a:=float(axis_value)
				var along:=float(segment_value)+float(offset)
				for point in [Vector3(a,0,along)]:
					var nearest:=INF
					for site in street_light_sites:
						nearest=minf(nearest,site.distance_to(point))
					assert(nearest<25.0)
					checks+=1
	for axis_value in RoadNetwork.Z_AXES:
		for segment_value in RoadNetwork.SEGMENTS:
			for offset in [-24.0,0.0,24.0]:
				var point:=Vector3(float(segment_value)+float(offset),0,float(axis_value))
				var nearest:=INF
				for site in street_light_sites:
					nearest=minf(nearest,site.distance_to(point))
				assert(nearest<25.0)
				checks+=1
	var saved_climate:=climate.serialize()
	var old_quality:=quality
	var old_officer:=officer.position
	climate.elapsed=WorldClimate.DAY_SECONDS*23.0/24.0
	climate.mode=1
	for profile in range(3):
		quality=profile
		for focus in [Vector3(0,0,-40),Vector3(126,0,-168),Vector3(-168,0,42),Vector3(84,0,126)]:
			officer.position=focus
			apply_climate()
			var count:=0
			var nearest:=INF
			for light in street_lights:
				if light.visible:
					count+=1
					nearest=minf(nearest,light.position.distance_to(focus))
					assert(not light.shadow_enabled)
			assert(count==[4,6,8][profile] and nearest<25.0)
			assert(world_env.ambient_light_energy>=0.50 and lamp_surface.emission_energy_multiplier>0.0)
			checks+=3
	climate.elapsed=WorldClimate.DAY_SECONDS*12.0/24.0
	apply_climate()
	for light in street_lights:
		assert(not light.visible)
	climate.restore(saved_climate)
	quality=old_quality
	officer.position=old_officer
	apply_climate()
	print("CITY_STABILIZATION_SMOKE_OK turn_left_right=true lamps=",street_light_sites.size()," vegetation=",vegetation_sites.size()," quality=3")
	return checks+20

func dispatch_decision_smoke() -> int:
	var checks:=0
	for kind in range(DispatchMission.CATALOG.size()):
		var probe:=DispatchMission.new()
		assert(probe.begin(0,kind))
		assert(probe.act(false) and probe.act(true) and probe.act(true) and probe.act(true))
		assert(probe.phase=="decision" and probe.decision_options().size()==1)
		assert(probe.participant_count()==(2 if kind==DispatchMission.MULTI_CRASH else 1))
		assert(probe.decide(probe.expected_decision(),false)=="" and probe.phase=="decision")
		assert(probe.decide(1,true)=="" and probe.errors==0 and probe.phase=="decision")
		if kind in [0,DispatchMission.MULTI_CRASH]:
			assert(String(probe.decision_options()[0]).contains("%d авто"%probe.participant_count()))
		assert(probe.decide(probe.expected_decision(),true)=="accepted" and not probe.decision_text.is_empty())
		assert(probe.remaining==5.0 and probe.tick(5.0)=="complete")
		probe.reset()
		assert(probe.decision_text.is_empty())
		checks+=10
	print("DISPATCH_DECISION_SMOKE_OK scenarios=",DispatchMission.CATALOG.size()," evidence_gate=true single_context_action=true fixed_service=5s")
	return checks

func realistic_motion_smoke() -> int:
	var probe:=PatrolVehicle.new()
	add_child(probe)
	probe.setup_visuals(art)
	probe.position=Vector3(3.25,0.08,-30.0)
	probe.rotation.y=0.0
	assert(probe.wheel_rigs.size()==4 and is_instance_valid(probe.chassis))
	assert(probe.steering_limit_at(22.0)<probe.steering_limit_at(6.0))
	var dry_limit:=probe.steering_limit_at(18.0)
	probe.traction=0.72
	assert(probe.steering_limit_at(18.0)<dry_limit)
	probe.traction=1.0
	assert(probe.acceleration_factor(22.0)<probe.acceleration_factor(3.0))
	var empty: Array[Node3D]=[]
	probe.update_motion_fx(0.1,false,true)
	for k in range(10):
		assert(not probe.step(1.0,0.0,false,0.1,empty))
		probe.update_motion_fx(0.1,false,true)
	assert(probe.speed>3.5 and probe.wheel_phase>0.01 and probe.body_pitch>0.0)
	var pose_before:=probe.position
	var angle_before:=probe.rotation.y
	probe.steering=0.5
	probe.update_motion_fx(0.1,false,true)
	var front_count:=0
	for mount in probe.wheel_rigs:
		if bool(mount.get_meta("front",false)):
			assert(absf(mount.rotation.y)>0.01)
			front_count+=1
		else:
			assert(absf(mount.rotation.y)<0.001)
	assert(front_count==2 and probe.position==pose_before and probe.rotation.y==angle_before)
	assert(not probe.step(0.0,0.0,true,0.1,empty))
	probe.update_motion_fx(0.1,false,true)
	assert(probe.brake_material.emission_energy_multiplier>0.0 and probe.motion_decel>1.0)
	probe.speed=-2.0
	probe.update_motion_fx(0.1,false,true)
	assert(probe.reverse_material.emission_energy_multiplier>0.0)
	probe.beacon_enabled=true
	probe.set_siren(true,false)
	probe.update_lights(0.1)
	assert(probe.beacon_light.visible and probe.blue_material.emission_energy_multiplier+probe.red_material.emission_energy_multiplier>0.0)
	probe.beacon_enabled=false
	probe.update_lights(0.1)
	assert(not probe.beacon_light.visible)
	probe.set_siren(false,false)
	var engine_stream:=probe.engine_audio.stream as AudioStreamWAV
	var tire_stream:=probe.tire_audio.stream as AudioStreamWAV
	assert(engine_stream.data.size()==44100 and tire_stream.loop_end==22050)
	probe.update_motion_audio(true,false,1.0,4.0)
	assert(not probe.engine_audio.playing and not probe.tire_audio.playing and not probe.traffic_audio.playing)
	probe.position+=Vector3(80,0,0)
	var spin_before:=probe.wheel_phase
	probe.update_motion_fx(0.1,false,false)
	assert(is_equal_approx(spin_before,probe.wheel_phase))
	probe.queue_free()
	print("REALISTIC_MOTION_SMOKE_OK wheels=4 steering=true wet_grip=true brake_reverse=true audio_loops=true bounded_beacon=true")
	return 32

func vehicle_smoke() -> int:
	var checks:=0
	var empty: Array[Node3D]=[]
	patrol_car.position=Vector3(5.0,0.08,-20.0)
	patrol_car.rotation.y=0.0
	patrol_car.speed=0.0
	officer.position=patrol_car.position+Vector3(2.0,0.08,0)
	update_hud()
	assert(nearby_patrol_car() and enter_button.visible)
	enter_exit_vehicle()
	assert(driving and not officer.visible and gas_button.visible)
	assert(not can_examine())
	var start:=patrol_car.position
	for i in range(25):
		assert(not patrol_car.step(1.0,0.0,false,0.1,empty))
	assert(patrol_car.speed>9.0 and patrol_car.position.z<start.z-5.0)
	checks+=29
	var before:=patrol_car.position
	enter_exit_vehicle()
	assert(driving and patrol_car.position==before)
	for i in range(30):
		patrol_car.step(0.0,0.0,true,0.1,empty)
	assert(absf(patrol_car.speed)<0.01)
	var angle:=patrol_car.rotation.y
	for i in range(8):
		patrol_car.step(-1.0,0.35,false,0.1,empty)
	assert(patrol_car.speed<-1.0 and absf(patrol_car.rotation.y-angle)>0.01)
	checks+=3
	patrol_car.position=Vector3(7.7,0.08,-30.0)
	patrol_car.rotation.y=0.0
	patrol_car.speed=0.0
	assert(patrol_car.road_clear(patrol_car.position,0.0))
	assert(not patrol_car.road_clear(Vector3(14,0,-30),0.0))
	var blocker:=Node3D.new()
	add_child(blocker)
	blocker.position=patrol_car.position+Vector3(0,0,-5.0)
	var obstacles: Array[Node3D]=[blocker]
	var hit:=false
	for i in range(30):
		if patrol_car.step(1.0,0.0,false,0.1,obstacles):
			hit=true
			break
	assert(hit and absf(patrol_car.speed)<0.01)
	assert(not patrol_car.overlaps(patrol_car.position,patrol_car.rotation.y,blocker))
	# Reverse from an already overlapping front obstacle without clipping deeper.
	patrol_car.position=Vector3(5.0,0.08,-30.0)
	patrol_car.rotation.y=0.0
	patrol_car.speed=0.0
	patrol_car.steering=0.0
	blocker.position=patrol_car.position+Vector3(0,0,-4.2)
	blocker.rotation.y=0.0
	assert(patrol_car.overlaps(patrol_car.position,0.0,blocker))
	for j in range(15):
		patrol_car.step(-1.0,0.0,false,0.1,obstacles)
	assert(not patrol_car.overlaps(patrol_car.position,patrol_car.rotation.y,blocker) and patrol_car.speed<0.0)
	patrol_car.speed=0.0
	# A new obstacle behind must still stop reverse travel.
	blocker.position=patrol_car.position+Vector3(0,0,4.8)
	for j in range(20):
		patrol_car.step(-1.0,0.0,false,0.1,obstacles)
	assert(not patrol_car.overlaps(patrol_car.position,patrol_car.rotation.y,blocker))
	patrol_car.speed=0.0
	blocker.queue_free()
	checks+=7
	toggle_siren()
	assert(patrol_car.siren_on)
	patrol_car.update_lights(0.2)
	assert(patrol_car.blue_material.emission_energy_multiplier+patrol_car.red_material.emission_energy_multiplier>0.0)
	toggle_view()
	assert(first_person and patrol_car.cockpit.visible and not patrol_car.shell.visible)
	toggle_view()
	assert(not first_person and patrol_car.shell.visible and not patrol_car.cockpit.visible)
	var gas_pos:=gas_button.get_global_rect().get_center()
	touch_begin(61,gas_pos)
	assert(held.get("gas",false))
	touch_end(61,gas_pos,true)
	assert(not held.get("gas",false))
	enter_exit_vehicle()
	assert(not driving and officer.visible and not patrol_car.siren_on)
	assert(not gas_button.visible)
	checks+=8
	print("REVERSE_RECOVERY_SMOKE_OK existing_overlap=true rear_guard=true")
	print("VEHICLE_SMOKE_OK checks=",checks)
	return checks

func lane_recovery_smoke() -> int:
	var origin_pose:=roads.edge_pose(0,28.0)
	var origin: Vector3=origin_pose["position"]
	origin.y=0.08
	var heading: float=origin_pose["yaw"]
	var forward:=roads.direction_vector(int(roads.edges[0]["dir"]))
	var front:=Node3D.new()
	var rear:=Node3D.new()
	add_child(front)
	add_child(rear)
	front.position=origin+forward*3.8
	rear.position=origin-forward*3.8
	front.rotation.y=heading
	rear.rotation.y=heading
	var blockers: Array[Node3D]=[front,rear]
	var nobody: Array[Node3D]=[]
	var old_position:=patrol_car.position
	var old_heading:=patrol_car.rotation.y
	patrol_car.position=origin
	patrol_car.rotation.y=heading+0.42
	assert(patrol_car.overlaps(origin,heading,front) and patrol_car.overlaps(origin,heading,rear))
	var pose:=find_lane_recovery(origin,heading+0.42,blockers,nobody)
	assert(not pose.is_empty())
	assert(recovery_pose_clear(pose["position"],pose["yaw"],blockers,nobody))
	assert(origin.distance_to(pose["position"])<=RECOVERY_RADIUS)
	assert(is_equal_approx(float(pose["yaw"]),roads.heading(int(roads.edges[int(pose["edge"])]["dir"]))))
	assert(find_lane_recovery(Vector3(9999,0,9999),heading,blockers,nobody).is_empty())
	# Exercise the actual recovery action and verify retained progress/state.
	var old_score:=score
	var old_cases:=cases
	var old_siren:=patrol_car.siren_on
	var old_officer:=officer.position
	var old_yaw:=yaw
	var old_recovery:=last_recovery_at
	var old_notice:=notice
	var old_obstacles: Array[Node3D]=[]
	old_obstacles.assign(drive_obstacles)
	drive_obstacles.assign(blockers)
	driving=true
	patrol_car.speed=0.0
	patrol_car.set_siren(true,false)
	last_recovery_at=-100.0
	recover_patrol_car()
	assert(last_recovery_at==clock and patrol_car.speed==0.0 and patrol_car.siren_on)
	assert(recovery_pose_clear(patrol_car.position,patrol_car.rotation.y,blockers,population.bodies))
	assert(officer.position==patrol_car.position and score==old_score and cases==old_cases)
	var recovered:=patrol_car.position
	recover_patrol_car()
	assert(patrol_car.position==recovered)
	drive_obstacles.assign(old_obstacles)
	driving=false
	patrol_car.position=old_position
	patrol_car.rotation.y=old_heading
	patrol_car.set_siren(old_siren,false)
	officer.position=old_officer
	yaw=old_yaw
	last_recovery_at=old_recovery
	notice=old_notice
	front.queue_free()
	rear.queue_free()
	update_camera(1.0)
	update_hud()
	print("LANE_RESET_SMOKE_OK boxed_in=true free_lane=true progress_preserved=true cooldown=true")
	return 10

func terminal_style(b: Button,kind: String="default") -> void:
	if b.get_meta("terminal_kind","") == kind:
		return
	b.set_meta("terminal_kind",kind)
	var base:=Color("#20374b")
	var edge:=Color("#3d5569")
	var ink:=Color("#e7eff8")
	if kind=="selected":
		base=Color("#174b62")
		edge=Color("#54c5d7")
	elif kind=="evidence":
		base=Color("#403526")
		edge=Color("#d8a44d")
	elif kind=="primary":
		base=Color("#155c57")
		edge=Color("#47b5a4")
	elif kind=="danger":
		base=Color("#492d39")
		edge=Color("#b86b78")
	for state in ["normal","hover","pressed","disabled"]:
		var style:=StyleBoxFlat.new()
		style.bg_color=base.lightened(0.10) if state=="hover" or state=="pressed" else base
		style.border_color=edge
		style.set_border_width_all(1)
		style.set_corner_radius_all(6)
		if state=="disabled" and kind!="selected":
			style.bg_color=Color("#142231")
			style.border_color=Color("#253748")
		b.add_theme_stylebox_override(state,style)
	b.add_theme_color_override("font_color",ink)
	b.add_theme_color_override("font_hover_color",ink)
	b.add_theme_color_override("font_pressed_color",ink)
	b.add_theme_color_override("font_disabled_color",ink if kind=="selected" else Color("#8191a1"))

func tablet_button(text_value: String,action: Callable) -> Button:
	var b:=button_at(text_value,Rect2(0,0,200,46),action)
	tablet_buttons.append(b)
	b.add_theme_font_size_override("font_size",18)
	b.clip_text=true
	terminal_style(b)
	return b

func build_tablet() -> void:
	tablet_panel=ColorRect.new()
	tablet_panel.color=Color("#0e1925")
	tablet_panel.mouse_filter=Control.MOUSE_FILTER_STOP
	ui.add_child(tablet_panel)
	tablet_accent=ColorRect.new()
	tablet_accent.color=Color("#46b5cf")
	tablet_accent.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(tablet_accent)
	tablet_side_panel=ColorRect.new()
	tablet_side_panel.color=Color("#182a3b")
	tablet_side_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(tablet_side_panel)
	tablet_case_heading=label_at("КАРТОЧКА ДЕЛА",Rect2(0,0,270,32),20)
	tablet_case_heading.add_theme_color_override("font_color",Color("#b6d9e9"))
	tablet_case_summary=label_at("",Rect2(0,0,270,260),18)
	tablet_case_summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	tablet_case_summary.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	tablet_case_summary.add_theme_constant_override("line_spacing",5)
	tablet_title=label_at("СЛУЖЕБНЫЙ ПЛАНШЕТ",Rect2(0,0,1000,44),25)
	tablet_result=label_at("",Rect2(0,0,1000,120),19)
	tablet_result.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	tablet_result.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	tablet_result.add_theme_constant_override("line_spacing",6)
	for i in range(TABLET_TABS.size()):
		var tab:=i
		tablet_tab_buttons.append(tablet_button(TABLET_TABS[i],func(): set_tablet_tab(tab)))
	catalog_prev=tablet_button("Назад",func(): change_catalog_page(-1))
	catalog_next=tablet_button("Далее",func(): change_catalog_page(1))
	for i in range(3):
		var filter:=i
		catalog_filter_buttons.append(tablet_button(["Все","Выявленные","Выбранные"][i],func(): set_catalog_filter(filter)))
	catalog_select_button=tablet_button("Выбрать все выявленные",select_discovered)
	catalog_jump_button=tablet_button("К нарушениям",func(): set_tablet_tab(2))
	catalog_clear_button=tablet_button("Сбросить выбор",clear_catalog_selection)
	terminal_style(catalog_select_button,"primary")
	terminal_style(catalog_jump_button,"primary")
	tablet_sum=label_at("",Rect2(0,0,1000,46),20)
	tablet_sum.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	for i in range(Rulebook.GROUPS.size()):
		var group:=i
		check_buttons.append(tablet_button(Rulebook.GROUPS[i],func(): run_check(group)))
	for i in range(Rulebook.CATALOG.size()):
		var index:=i
		charge_buttons.append(tablet_button(String(Rulebook.CATALOG[i]["label"]),func(): toggle_charge(index)))
	tablet_issue=tablet_button("Оформить",func(): conclude(true))
	tablet_release=tablet_button("Без штрафа",func(): conclude(false))
	tablet_warning=tablet_button("Предупреждение",issue_warning)
	tablet_detain=tablet_button("Подкрепление",func(): request_or_handoff("driver"))
	tablet_tow=tablet_button("Эвакуировать",func(): resolve_case("tow"))
	personal_detain_button=tablet_button("Задержать лично",begin_personal_custody)
	terminal_style(personal_detain_button,"danger")
	tablet_close=tablet_button("Закрыть",close_tablet)
	terminal_style(tablet_issue,"primary")
	terminal_style(tablet_detain,"danger")
	terminal_style(tablet_tow,"danger")
	tablet_title.add_theme_color_override("font_color",Color("#c8e9f5"))
	tablet_sum.add_theme_color_override("font_color",Color("#79dfcd"))
	history_patrol_tab=tablet_button("Протоколы",open_protocol_tab)
	history_dispatch_tab=tablet_button("Вызовы",func(): people_history_view=false; custody_history_view=false; debt_history_view=false; career_view=false; dispatch_history_view=true; refresh_tablet())
	history_career_tab=tablet_button("Карьера",func(): people_history_view=false; custody_history_view=false; debt_history_view=false; career_view=true; refresh_tablet())
	history_debt_tab=tablet_button("Взыскания",show_debt_history)
	history_custody_tab=tablet_button("Задержания",show_custody_history)
	history_people_tab=tablet_button("Люди",open_people_journal)
	for i in range(PROTOCOL_PAGE_SIZE):
		var slot:=i
		protocol_row_buttons.append(tablet_button("",func(): select_protocol_slot(slot)))
	protocol_prev=tablet_button("Новее",func(): change_protocol_page(-1))
	protocol_next=tablet_button("Старее",func(): change_protocol_page(1))
	protocol_page_label=label_at("",Rect2(0,0,180,40),18)
	protocol_page_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	career_start_button=tablet_button("Начать смену",start_career_shift)
	career_ranks_button=tablet_button("Все звания",toggle_rank_list)
	citizen_docs_button=tablet_button("Документы",func(): query_citizen("documents"))
	citizen_db_button=tablet_button("База розыска",func(): query_citizen("database"))
	citizen_log_button=tablet_button("История контактов",toggle_citizen_log)
	citizen_release_button=tablet_button("Завершить контакт",func(): finish_citizen("release"))
	citizen_warning_button=tablet_button("Предупреждение",func(): finish_citizen("warning"))
	citizen_fine_button=tablet_button("Штраф",func(): finish_citizen("fine"))
	citizen_detain_button=tablet_button("Подкрепление",func(): request_or_handoff("citizen"))
	field_debt_button=tablet_button("Взыскать задолженность",collect_current_debt)
	terminal_style(field_debt_button,"primary")
	terminal_style(citizen_release_button,"primary")
	terminal_style(citizen_detain_button,"danger")
	career_finance_button=tablet_button("Финансы",toggle_finance_view)
	career_awards_button=tablet_button("Награды",func(): toggle_career_extra("awards"))
	career_specialty_button=tablet_button("Специализация",func(): toggle_career_extra("specialty"))
	for i in range(CareerState.SPECIALTIES.size()):
		var spec:=i
		specialty_buttons.append(tablet_button(String(CareerState.SPECIALTIES[i]["name"]),func(): select_specialty(spec)))
	for i in range(FleetState.VEHICLES.size()):
		var index:=i
		fleet_buttons.append(tablet_button(String(FleetState.VEHICLES[i]["name"]),func(): select_fleet(index)))
	for i in range(FleetState.UPGRADES.size()):
		var index:=i
		upgrade_buttons.append(tablet_button(String(FleetState.UPGRADES[i]["name"]),func(): buy_upgrade(index)))
	refresh_tablet()

func layout_tablet(size: Vector2) -> void:
	var w:=minf(size.x-36.0,1360.0)
	var h:=minf(size.y-32.0,688.0)
	var x:=(size.x-w)*0.5
	var y:=(size.y-h)*0.5
	place_control(tablet_panel,Rect2(x,y,w,h))
	place_control(tablet_accent,Rect2(x,y,w,4))
	place_control(tablet_title,Rect2(x+18,y+10,w-36,36))
	var tw:=(w-60.0)/4.0
	for i in range(tablet_tab_buttons.size()):
		place_control(tablet_tab_buttons[i],Rect2(x+18+float(i)*(tw+8.0),y+54,tw,48))
	var cw_check:=(w-60.0)/4.0
	for i in range(check_buttons.size()):
		place_control(check_buttons[i],Rect2(x+18+float(i%4)*(cw_check+8.0),y+114,cw_check,48))
	place_control(check_buttons[4],Rect2(x+18,y+114,280,48))
	place_control(catalog_prev,Rect2(x+18,y+114,156,48))
	place_control(catalog_next,Rect2(x+w-174,y+114,156,48))
	var mid:=(w-60.0)/3.0
	for i in range(catalog_filter_buttons.size()):
		place_control(catalog_filter_buttons[i],Rect2(x+18+float(i)*(mid+12),y+114,mid,48))
	place_control(catalog_select_button,Rect2(x+18,y+174,mid,48))
	place_control(catalog_jump_button,Rect2(x+18,y+174,mid,48))
	place_control(catalog_clear_button,Rect2(x+18,y+230,mid,48))
	place_control(tablet_side_panel,Rect2(x+w-324,y+114,306,h-198))
	place_control(tablet_case_heading,Rect2(x+w-308,y+124,274,32))
	place_control(tablet_case_summary,Rect2(x+w-308,y+166,274,270))
	place_control(tablet_result,Rect2(x+20,y+174,w-40,304))
	var journal_controls: Array[Button]=[history_patrol_tab,history_dispatch_tab,history_career_tab,history_debt_tab,history_custody_tab,history_people_tab]
	var jw:=(w-76.0)/6.0
	for i in range(journal_controls.size()): place_control(journal_controls[i],Rect2(x+18+float(i)*(jw+8),y+54,jw,48))
	place_control(career_start_button,Rect2(x+18,y+h-68,300,49))
	place_control(career_ranks_button,Rect2(x+338,y+h-68,300,49))
	var fw:=(w-60.0)/3.0
	for i in range(fleet_buttons.size()):
		place_control(fleet_buttons[i],Rect2(x+18+float(i%3)*(fw+12),y+54+floori(float(i)/3.0)*58.0,fw,52))
	for i in range(upgrade_buttons.size()):
		place_control(upgrade_buttons[i],Rect2(x+18+float(i)*(tw+8),y+284,tw,48))
	for i in range(specialty_buttons.size()):
		place_control(specialty_buttons[i],Rect2(x+18+float(i)*(tw+8),y+118,tw,50))
	var cw:=(w-60.0)/3.0
	for i in range(charge_buttons.size()):
		var slot:=posmod(i,CATALOG_PAGE_SIZE)
		place_control(charge_buttons[i],Rect2(x+18+float(slot%3)*(cw+12),y+224+floori(float(slot)/3.0)*61.0,cw,52))
	place_control(tablet_sum,Rect2(x+18,y+485,w-36,40))
	place_control(tablet_issue,Rect2(x+18,y+h-128,cw,49))
	place_control(tablet_release,Rect2(x+18+cw+12,y+h-128,cw,49))
	place_control(tablet_warning,Rect2(x+18+2.0*(cw+12),y+h-128,cw,49))
	place_control(tablet_detain,Rect2(x+18,y+h-68,cw,49))
	place_control(tablet_tow,Rect2(x+18+cw+12,y+h-68,cw,49))
	place_control(personal_detain_button,tablet_tow.get_rect())
	place_control(tablet_close,Rect2(x+18+2.0*(cw+12),y+h-68,cw,49))
	if history_open and citizen_target>=0:
		var citizen_top: Array[Button]=[citizen_docs_button,citizen_db_button,citizen_log_button,field_debt_button]
		for i in range(citizen_top.size()):
			place_control(citizen_top[i],Rect2(x+18+float(i)*(tw+8),y+54,tw,48))
		var citizen_bottom: Array[Button]=[citizen_release_button,citizen_warning_button,citizen_fine_button,citizen_detain_button,personal_detain_button,tablet_close]
		var bw:=(w-76.0)/6.0
		for i in range(citizen_bottom.size()):
			place_control(citizen_bottom[i],Rect2(x+18+float(i)*(bw+8),y+h-68,bw,49))
		place_control(tablet_result,Rect2(x+20,y+118,w-40,h-276))
		place_control(tablet_sum,Rect2(x+18,y+h-142,w-36,62))
	elif history_open and (people_history_view or debt_history_view or custody_history_view):
		place_control(tablet_result,Rect2(x+20,y+118,w-40,h-276))
		place_control(tablet_sum,Rect2(x+18,y+h-142,w-36,62))
	elif history_open and garage_view:
		place_control(tablet_result,Rect2(x+20,y+345,w-40,h-495))
		place_control(tablet_sum,Rect2(x+18,y+h-142,w-36,62))
	elif history_open and career_view:
		var career_w:=(w-76.0)/6.0
		var career_controls: Array[Button]=[career_start_button,career_ranks_button,career_finance_button,career_awards_button,career_specialty_button,tablet_close]
		for i in range(career_controls.size()):
			place_control(career_controls[i],Rect2(x+18+float(i)*(career_w+8),y+h-68,career_w,49))
		var offset:=180.0 if career_extra_view=="specialty" else 118.0
		place_control(tablet_result,Rect2(x+20,y+offset,w-40,h-offset-158.0))
		place_control(tablet_sum,Rect2(x+18,y+h-142,w-36,62))
	if tablet_open:
		layout_case_tablet()
	elif protocol_view_active():
		layout_protocol_journal()

func layout_protocol_journal() -> void:
	var rect:=tablet_panel.get_global_rect()
	var x:=rect.position.x
	var y:=rect.position.y
	var w:=rect.size.x
	var h:=rect.size.y
	var left_width:=floorf((w-54.0)*0.44)
	var right_x:=x+36.0+left_width
	var right_width:=x+w-18.0-right_x
	place_control(tablet_side_panel,Rect2(right_x,y+114,right_width,h-248))
	place_control(tablet_title,Rect2(x+18,y+10,w-36,36))
	place_control(tablet_result,Rect2(right_x+16,y+126,right_width-32,h-280))
	for i in range(protocol_row_buttons.size()):
		place_control(protocol_row_buttons[i],Rect2(x+18,y+114+float(i)*66.0,left_width,60))
	var pw:=(left_width-136.0)/2.0
	place_control(protocol_prev,Rect2(x+18,y+452,pw,48))
	place_control(protocol_page_label,Rect2(x+18+pw+4,y+452,128,48))
	place_control(protocol_next,Rect2(x+18+pw+136,y+452,pw,48))
	place_control(tablet_sum,Rect2(x+18,y+h-126,w-36,48))

func layout_case_tablet() -> void:
	var rect:=tablet_panel.get_global_rect()
	var x:=rect.position.x
	var y:=rect.position.y
	var w:=rect.size.x
	var h:=rect.size.y
	var right_width:=clampf(w*0.27,290.0,344.0)
	var right_x:=x+w-18-right_width
	var left_width:=right_x-x-36.0
	var left_x:=x+18.0
	place_control(tablet_title,Rect2(left_x,y+10,w-182,42))
	place_control(tablet_close,Rect2(x+w-148,y+10,130,40))
	place_control(tablet_side_panel,Rect2(right_x,y+114,right_width,h-198))
	place_control(tablet_case_heading,Rect2(right_x+14,y+126,right_width-28,33))
	place_control(tablet_case_summary,Rect2(right_x+14,y+170,right_width-28,258))
	place_control(tablet_sum,Rect2(right_x+14,y+h-260,right_width-28,62))
	place_control(catalog_select_button,Rect2(right_x+14,y+h-190,right_width-28,48))
	place_control(catalog_jump_button,Rect2(right_x+14,y+h-190,right_width-28,48))
	place_control(catalog_clear_button,Rect2(right_x+14,y+h-136,right_width-28,42))
	var cell:=(left_width-12.0)*0.5
	for i in range(4):
		place_control(check_buttons[i],Rect2(left_x+float(i%2)*(cell+12.0),y+114+floori(float(i)/2.0)*56.0,cell,48))
	place_control(check_buttons[4],Rect2(left_x,y+114,cell,48))
	place_control(field_debt_button,Rect2(left_x+cell+12.0,y+114,cell,48))
	var filter_width:=(left_width-16.0)/3.0
	for i in range(catalog_filter_buttons.size()):
		place_control(catalog_filter_buttons[i],Rect2(left_x+float(i)*(filter_width+8.0),y+114,filter_width,46))
	if tablet_tab==2:
		place_control(tablet_result,Rect2(left_x,y+168,left_width,50))
	elif tablet_tab==0:
		place_control(tablet_result,Rect2(left_x,y+232,left_width,h-320))
	else:
		place_control(tablet_result,Rect2(left_x,y+174 if tablet_tab==1 else y+114,left_width,h-264))
	var shown:=catalog_indices()
	for i in range(charge_buttons.size()):
		var index:=shown.find(i)
		var slot:=posmod(index if index>=0 else i,CATALOG_PAGE_SIZE)
		place_control(charge_buttons[i],Rect2(left_x+float(slot%2)*(cell+12.0),y+224+floori(float(slot)/2.0)*86.0,cell,76))
	place_control(catalog_prev,Rect2(left_x,y+490,cell,46))
	place_control(catalog_next,Rect2(left_x+cell+12,y+490,cell,46))
	var actions: Array[Button]=[tablet_issue,tablet_release,tablet_warning,tablet_detain,tablet_tow]
	var aw:=(w-36.0-40.0)/5.0
	for i in range(actions.size()):
		place_control(actions[i],Rect2(left_x+float(i)*(aw+10.0),y+h-68,aw,50))
	place_control(personal_detain_button,tablet_tow.get_rect())

func set_tablet_tab(index: int) -> void:
	if not tablet_open or index<0 or index>=TABLET_TABS.size():
		return
	tablet_tab=index
	refresh_tablet()

func discovered_indices() -> Array[int]:
	var found: Array[int]=[]
	if stopped_car<0:
		return found
	var c:=cars[stopped_car]
	for i in range(Rulebook.CATALOG.size()):
		var rule: Dictionary=Rulebook.CATALOG[i]
		if checked_groups.has(int(rule["group"])) and Rulebook.offense(c,String(rule["id"])):
			found.append(i)
	return found

func catalog_indices() -> Array[int]:
	if catalog_filter==1:
		return discovered_indices()
	var found: Array[int]=[]
	for i in range(Rulebook.CATALOG.size()):
		if catalog_filter==0 or charges.has(String(Rulebook.CATALOG[i]["id"])):
			found.append(i)
	return found

func catalog_pages() -> int:
	return maxi(1,ceili(float(catalog_indices().size())/float(CATALOG_PAGE_SIZE)))

func set_catalog_filter(filter: int) -> void:
	if not tablet_open or filter<0 or filter>2:
		return
	catalog_filter=filter
	catalog_page=0
	refresh_tablet()

func clear_catalog_selection() -> void:
	if tablet_open and can_examine():
		charges.clear()
		refresh_tablet()

func select_discovered() -> void:
	if not tablet_open or not can_examine():
		return
	for i in discovered_indices():
		var id:=String(Rulebook.CATALOG[i]["id"])
		if not charges.has(id):
			charges.append(id)
	refresh_tablet()

func change_catalog_page(delta: int) -> void:
	if tablet_open and tablet_tab==2:
		catalog_page=clampi(catalog_page+delta,0,catalog_pages()-1)
		refresh_tablet()

func vehicle_history(c: Dictionary) -> String:
	if not checked_groups.has(4):
		return "Сначала выполните запрос во вкладке «База ДПС»."
	var lines: Array[String]=[]
	lines.append("Текущая задолженность: %d AZN (не новый штраф)."%debts.balance(driver_key(c)))
	lines.append("Последние протоколы по номеру %s в этой игре:"%c["plate"])
	var count:=0
	for i in range(protocols.size()-1,-1,-1):
		var row: Dictionary=protocols[i]
		if String(row.get("plate",""))!=String(c["plate"]):
			continue
		var labels: Array[String]=[]
		for id in row.get("charges",[]):
			labels.append(Rulebook.title_for(String(id)))
		var description: String=", ".join(labels) if not labels.is_empty() else "без начислений"
		lines.append("№%d · %d AZN · %s"%[row["number"],row["amount"],description])
		count+=1
		if count>=4:
			break
	if count==0:
		lines.append("Предыдущих оформленных протоколов по этому номеру нет.")
	return "\n".join(lines)


func protocol_view_active() -> bool:
	return history_open and citizen_target<0 and not people_history_view and not custody_history_view and not debt_history_view and not garage_view and not career_view and not dispatch_history_view

func protocol_action_name(action: String) -> String:
	return {"fine":"Штраф","release":"Отпущен","warning":"Предупреждение","detain":"Задержан","tow":"Эвакуирован"}.get(action,"Протокол")

func protocol_pages() -> int:
	return maxi(1,ceili(float(protocols.size())/float(PROTOCOL_PAGE_SIZE)))

func protocol_index(slot: int) -> int:
	return protocols.size()-1-protocol_page*PROTOCOL_PAGE_SIZE-slot

func open_protocol_tab() -> void:
	people_history_view=false
	custody_history_view=false
	debt_history_view=false
	career_view=false
	dispatch_history_view=false
	protocol_page=0
	protocol_selected=protocols.size()-1
	refresh_tablet()

func select_protocol_slot(slot: int) -> void:
	if not protocol_view_active() or slot<0 or slot>=PROTOCOL_PAGE_SIZE:
		return
	var index:=protocol_index(slot)
	if index<0 or index>=protocols.size():
		return
	protocol_selected=index
	refresh_tablet()

func change_protocol_page(delta: int) -> void:
	if not protocol_view_active():
		return
	protocol_page=clampi(protocol_page+delta,0,protocol_pages()-1)
	protocol_selected=protocol_index(0)
	refresh_tablet()

func protocol_detail(row: Dictionary) -> String:
	var lines: Array[String]=[
		"ПРОТОКОЛ №%d   ·   %s"%[int(row["number"]),String(row["plate"])],
		"%s   ·   %d AZN"%[protocol_action_name(String(row.get("action","fine"))),int(row["amount"])],
		"Решение: "+("верное" if row["correct"] else "с ошибками"),
		"Пропущено: %d   |   Ошибочных: %d"%[int(row.get("missed",0)),int(row.get("incorrect",0))]
	]
	if row.has("reputation_delta"):
		lines.append("Репутация: %+d"%int(row["reputation_delta"]))
	if row.has("shift"):
		lines.append("Смена %d · %s"%[int(row["shift"]),String(row.get("district",""))])
	if row.has("radar_peak"):
		lines.append("Радар: %.0f км/ч · Красный: %s"%[float(row["radar_peak"]),"да" if row.get("red_light",false) else "нет"])
	lines.append("")
	lines.append("Подтверждённые нарушения:")
	var stored: Variant=row.get("charges",[])
	var tariffs: Variant=row.get("tariffs",{})
	var labels: Array[String]=[]
	if stored is Array:
		for raw in stored:
			var id:=String(raw)
			var name:=Rulebook.title_for(id)
			if tariffs is Dictionary and tariffs.has(id):
				name+=" (%d AZN)"%int(tariffs[id])
			labels.append(name)
	if labels.is_empty():
		lines.append("Нет подтверждённых позиций.")
	else:
		for i in range(0,labels.size(),2):
			lines.append(labels[i]+(" · "+labels[i+1] if i+1<labels.size() else ""))
	return "\n".join(lines)

func refresh_protocol_journal() -> void:
	protocol_page=clampi(protocol_page,0,protocol_pages()-1)
	if protocol_selected<0 or protocol_selected>=protocols.size():
		protocol_selected=protocol_index(0)
	tablet_side_panel.visible=true
	protocol_prev.visible=true
	protocol_next.visible=true
	protocol_page_label.visible=true
	protocol_prev.disabled=protocol_page<=0
	protocol_next.disabled=protocol_page>=protocol_pages()-1
	protocol_page_label.text="%d / %d"%[protocol_page+1,protocol_pages()]
	tablet_title.text="ЖУРНАЛ ПРОТОКОЛОВ · %d проверок"%cases
	for i in range(protocol_row_buttons.size()):
		var b:=protocol_row_buttons[i]
		var index:=protocol_index(i)
		b.visible=index>=0 and index<protocols.size()
		if b.visible:
			var row: Dictionary=protocols[index]
			b.text="№%d · %s · %d AZN\n%s · %s"%[row["number"],row["plate"],row["amount"],protocol_action_name(String(row.get("action","fine"))),"Верно" if row["correct"] else "С ошибками"]
			terminal_style(b,"selected" if index==protocol_selected else "default")
	tablet_result.text=protocol_detail(protocols[protocol_selected]) if protocol_selected>=0 and protocol_selected<protocols.size() else "Протоколов пока нет."
	tablet_sum.text="Штрафы: %d AZN  |  Предупр.: %d  |  Задержания: %d  |  Эвакуации: %d"%[fine_total,warnings_total,detentions_total,tows_total]

func refresh_tablet() -> void:
	if not is_instance_valid(tablet_panel):
		return
	var active:=tablet_open or history_open
	if not active and tablet_hidden_clean:
		return
	tablet_hidden_clean=not active
	tablet_panel.visible=active
	tablet_accent.visible=active
	tablet_side_panel.visible=tablet_open
	tablet_case_heading.visible=tablet_open
	tablet_case_summary.visible=tablet_open
	tablet_title.visible=active
	tablet_result.visible=active
	tablet_sum.visible=active
	protocol_page_label.visible=false
	for b in tablet_buttons:
		b.visible=false
	if not active:
		return
	layout_tablet(overlay.size)
	tablet_close.visible=true
	if citizen_target>=0:
		refresh_citizen_contact()
		return
	if history_open:
		if garage_view:
			refresh_garage()
			return
		history_patrol_tab.visible=true
		history_dispatch_tab.visible=true
		history_career_tab.visible=true
		history_debt_tab.visible=true
		history_custody_tab.visible=true
		history_people_tab.visible=true
		if people_history_view:
			refresh_people_journal()
			return
		if custody_history_view:
			refresh_custody_history()
			return
		if debt_history_view:
			refresh_debt_history()
			return
		if career_view:
			refresh_career()
			return
		if dispatch_history_view:
			refresh_dispatch_history()
			return
		refresh_protocol_journal()
		return
	if stopped_car<0:
		return
	var c:=cars[stopped_car]
	tablet_title.text="ДПС / %s    ·    %s"%[c["plate"],TABLET_TABS[tablet_tab]]
	for i in range(tablet_tab_buttons.size()):
		var tab_button:=tablet_tab_buttons[i]
		tab_button.visible=true
		tab_button.disabled=i==tablet_tab
		terminal_style(tab_button,"selected" if i==tablet_tab else "default")
	if tablet_tab==0:
		var results: Array[String]=[]
		for i in range(4):
			var b:=check_buttons[i]
			b.visible=true
			b.disabled=not can_examine()
			var done:=checked_groups.has(i)
			b.text=String(Rulebook.GROUPS[i])+("  ✓" if done else "  →")
			terminal_style(b,"selected" if done else "default")
			results.append(Rulebook.group_result(c,i) if done else String(Rulebook.GROUPS[i])+": не проверено")
		results.append("База ДПС: "+("запрос выполнен" if checked_groups.has(4) else "перейдите во вкладку базы"))
		tablet_result.text="\n".join(results)
	elif tablet_tab==1:
		var query:=check_buttons[4]
		query.visible=true
		query.disabled=not can_examine()
		query.text="Обновить запрос" if checked_groups.has(4) else "Проверить по базе"
		tablet_result.text=PoliceRecords.result_text(c) if checked_groups.has(4) else "Введите запрос по выбранному номеру %s.\nЛокальная вымышленная база, без реальных персональных данных."%c["plate"]
		if checked_groups.has(4):
			tablet_result.text+="\nКонтакты гражданина: "+citizens.last_record(driver_key(c))
			field_debt_button.visible=true
			field_debt_button.disabled=not can_examine() or debts.balance(driver_key(c))<=0
			field_debt_button.text=debt_button_text(driver_key(c))
	elif tablet_tab==2:
		catalog_page=clampi(catalog_page,0,catalog_pages()-1)
		catalog_prev.visible=true
		catalog_next.visible=true
		for i in range(catalog_filter_buttons.size()):
			var b:=catalog_filter_buttons[i]
			b.visible=true
			b.disabled=false
			b.text=["Все (%d)"%Rulebook.CATALOG.size(),"Выявленные (%d)"%discovered_indices().size(),"Выбранные (%d)"%charges.size()][i]
			terminal_style(b,"selected" if i==catalog_filter else "default")
		catalog_select_button.visible=true
		catalog_select_button.disabled=not can_examine() or discovered_indices().is_empty()
		catalog_prev.disabled=catalog_page<=0
		catalog_next.disabled=catalog_page>=catalog_pages()-1
		tablet_result.text="Страница %d / %d   ·   Нажмите на карточку для выбора."%[catalog_page+1,catalog_pages()]
		if catalog_indices().is_empty():
			tablet_result.text+="\nНет позиций. Выполните проверки или измените фильтр."
	else:
		tablet_result.text=vehicle_history(c)
	var total:=0
	var visible_ids:=catalog_indices()
	for i in range(charge_buttons.size()):
		var rule: Dictionary=Rulebook.CATALOG[i]
		var id: String=rule["id"]
		var b:=charge_buttons[i]
		var pos_index:=visible_ids.find(i)
		b.visible=tablet_tab==2 and pos_index>=0 and floori(float(pos_index)/float(CATALOG_PAGE_SIZE))==catalog_page

		var checked:=checked_groups.has(int(rule["group"]))
		b.disabled=not checked or not can_examine()
		var chosen:=charges.has(id)
		var price:=Rulebook.amount(c,id)
		b.add_theme_font_size_override("font_size",20)
		var found:=checked and Rulebook.offense(c,id)
		terminal_style(b,"selected" if chosen else ("evidence" if found else "default"))
		b.text=("✓ " if chosen else ("! " if found else "□ "))+String(rule["label"])+"\n"+("%d AZN · %s +%d"%[price,Rulebook.reputation_label(c,id),Rulebook.reputation_points(c,id)] if checked else "Не проверено")
		if chosen:
			total+=price
	var summary: Array[String]=["Проверки: %d / %d"%[checked_groups.size(),Rulebook.GROUPS.size()],"Выявлено: %d"%discovered_indices().size(),"","ВЫБРАННЫЕ НАРУШЕНИЯ"]
	if charges.is_empty():
		summary.append("Пока ничего не выбрано.")
	else:
		for i in range(mini(4,charges.size())):
			summary.append("✓ "+Rulebook.title_for(charges[i]))
		if charges.size()>4:
			summary.append("И ещё %d…"%(charges.size()-4))
	summary.append("")
	summary.append("Тарифы игровые.")
	tablet_case_summary.text="\n".join(summary)
	tablet_sum.text="Выбрано: %d\nСумма: %d AZN"%[charges.size(),total]
	catalog_jump_button.visible=tablet_tab!=2
	catalog_jump_button.text="Нарушения (%d)"%discovered_indices().size()
	catalog_clear_button.visible=true
	catalog_clear_button.disabled=charges.is_empty()
	tablet_issue.visible=true
	tablet_issue.disabled=not examined or charges.is_empty() or not can_examine()
	tablet_release.visible=true
	tablet_release.disabled=not examined or not can_examine()
	tablet_warning.visible=true
	tablet_warning.disabled=not examined or not can_examine() or not Rulebook.warning_possible(c,charges)
	var mandatory:=checked_groups.has(4) and PoliceRecords.detention_required(c)
	if mandatory:
		tablet_issue.disabled=true
		tablet_release.disabled=true
		tablet_warning.disabled=true
	tablet_detain.visible=true
	tablet_detain.disabled=not examined or not can_examine() or not mandatory or (field_support.matches("driver",driver_key(c)) and not field_support.ready("driver",driver_key(c)))
	tablet_detain.text=field_button_text("driver",driver_key(c))
	if field_support.matches("driver",driver_key(c)):
		tablet_case_summary.text+="\n"+field_status()
	tablet_tow.visible=not mandatory
	tablet_tow.disabled=not examined or not can_examine() or mandatory or not PoliceRecords.tow_allowed(c)
	personal_detain_button.visible=mandatory and not field_support.active()
	personal_detain_button.disabled=not examined or not can_examine() or custody.active() or custody.already_completed(driver_key(c),career.shift_number)

func fine_smoke() -> int:
	var clean: Dictionary={"license":true,"insurance":true,"registration":true,"inspection":true,"belt":true,"phone":false,"lights":true,"alcohol":false,"red_light":false,"refusal":false,"wanted":false,"stolen":false,"suspended":false,"license_expired":false,"wrong_category":false,"plate_unreadable":false,"tires_worn":false,"tint_illegal":false,"kit_missing":false,"brake_fault":false,"overload":false,"peak":48.0}
	var none: Array[String]=[]
	var good:=Rulebook.evaluate(clean,none)
	assert(good["correct"] and good["total"]==0)
	var bad: Dictionary=clean.duplicate(true)
	bad["license"]=false
	bad["phone"]=true
	bad["peak"]=71.0
	var all:=Rulebook.actual(bad)
	assert(all.size()==3 and all.has("license") and all.has("phone") and all.has("speed"))
	var full:=Rulebook.evaluate(bad,all)
	assert(full["correct"] and full["total"]==240)
	var wrong: Array[String]=["license","insurance","license"]
	var partial:=Rulebook.evaluate(bad,wrong)
	assert(not partial["correct"] and partial["total"]==100 and partial["missed"]==2 and partial["incorrect"]==1)
	bad["peak"]=90.0
	assert(Rulebook.amount(bad,"speed")==150)
	bad["peak"]=55.0
	assert(Rulebook.amount(bad,"speed")==20)
	var c: Dictionary=cars[0]
	c.merge(clean,true)
	c["insurance"]=false
	c["state"]="parked"
	c["speed"]=0.0
	stopped_car=0
	officer.position=(c["node"] as Node3D).position+Vector3(2,0.16,0)
	checked_groups.clear()
	charges.clear()
	examined=false
	inspect_documents()
	assert(tablet_open and tablet_issue.disabled)
	toggle_charge(1)
	assert(charges.is_empty())
	run_check(0)
	toggle_charge(1)
	assert(charges.has("insurance") and tablet_issue.disabled)
	for group in [1,2,3,4]:
		run_check(group)
	assert(examined and not tablet_issue.disabled)
	var before_total:=fine_total
	conclude(true)
	assert(fine_total==before_total+50 and not tablet_open and c["state"]=="drive")
	show_history()
	assert(history_open and tablet_result.text.contains("50 AZN"))
	close_tablet()
	assert(not history_open)
	print("FINE_SMOKE_OK categories=",Rulebook.CATALOG.size()," cases=",cases," total=",fine_total)
	return 14

func living_smoke() -> int:
	var clean: Dictionary={"license":true,"insurance":true,"registration":true,"inspection":true,"belt":true,"phone":false,"lights":true,"alcohol":false,"red_light":false,"refusal":false,"wanted":false,"stolen":false,"suspended":false,"license_expired":false,"wrong_category":false,"plate_unreadable":false,"tires_worn":false,"tint_illegal":false,"kit_missing":false,"brake_fault":false,"overload":false,"peak":48.0}
	var red: Dictionary=clean.duplicate(true)
	record_signal_entry(red,4,false)
	assert(red["red_light"] and red["red_junction"]==4)
	var red_ids: Array[String]=["red_light"]
	var red_result:=Rulebook.evaluate(red,red_ids)
	assert(red_result["correct"] and red_result["total"]==90)
	assert(not Rulebook.warning_possible(red,red_ids))
	var c: Dictionary=cars[0]
	c.merge(clean,true)
	c["lights"]=false
	c["state"]="parked"
	c["speed"]=0.0
	stopped_car=0
	officer.position=(c["node"] as Node3D).position+Vector3(2,0.16,0)
	checked_groups.clear()
	charges.clear()
	examined=false
	inspect_documents()
	for group in range(Rulebook.GROUPS.size()):
		run_check(group)
	charges.assign(Rulebook.actual(c))
	refresh_tablet()
	assert(not tablet_warning.disabled)
	var before_total:=fine_total
	var before_warnings:=warnings_total
	var before_score:=score
	issue_warning()
	assert(fine_total==before_total and warnings_total==before_warnings+1 and score==before_score+5)
	assert(c["recheck_after"]>clock and protocols.back()["action"]=="warning")
	# An isolated candidate exercises actual siren response without perturbing other cars.
	var edge: Dictionary=roads.edges[0]
	var ghost:=Node3D.new()
	add_child(ghost)
	var probe: Dictionary={"id":-99,"edge":0,"s":25.0,"turning":false,"state":"drive","yield_offset":0.0,"node":ghost}
	update_car(probe)
	var old_pos:=patrol_car.position
	var old_yaw:=patrol_car.rotation.y
	var forward:=roads.direction_vector(int(edge["dir"]))
	patrol_car.position=ghost.position-forward*13.0
	patrol_car.rotation.y=roads.heading(int(edge["dir"]))
	patrol_car.set_siren(true,false)
	assert(wants_yield(probe))
	patrol_car.position=ghost.position-forward*35.0
	assert(wants_yield(probe))
	patrol_car.position=ghost.position-forward*13.0
	var previous_yields:=yield_events
	# Isolate unrelated traffic during the unit probe; the runtime uses real guards.
	var old_cars: Array[Dictionary]=[]
	old_cars.assign(cars)
	cars.clear()
	for i in range(16):
		update_yield(probe,0.1)
	assert(float(probe["yield_offset"])>1.7 and yield_events>previous_yields)
	patrol_car.set_siren(false,false)
	for i in range(16):
		update_yield(probe,0.1)
	assert(float(probe["yield_offset"])<0.01)
	cars.assign(old_cars)
	patrol_car.position=old_pos
	patrol_car.rotation.y=old_yaw
	ghost.queue_free()
	var empty: Array[Node3D]=[]
	var pedestrian:=Node3D.new()
	add_child(pedestrian)
	patrol_car.position=Vector3(3.25,0.08,-30.0)
	patrol_car.rotation.y=0.0
	patrol_car.speed=0.0
	pedestrian.position=patrol_car.position+Vector3(0,0,-3.1)
	var ped_list: Array[Node3D]=[pedestrian]
	var hit:=false
	for i in range(15):
		if patrol_car.step(1.0,0.0,false,0.1,empty,ped_list):
			hit=true
			break
	assert(hit and not PatrolVehicle.footprint_hits_point(patrol_car.position,patrol_car.rotation.y,pedestrian.position))
	pedestrian.queue_free()
	patrol_car.position=old_pos
	patrol_car.rotation.y=old_yaw
	patrol_car.speed=0.0
	print("LIVING_CITY_SMOKE_OK crossings=",population.completed," red=",red_events," yields=",yield_events," warnings=",warnings_total)
	return 11

func pursuit_smoke() -> int:
	var session:=PursuitSession.new()
	session.start(3)
	assert(session.active() and session.target==3)
	assert(session.request_backup() and not session.request_backup())
	var outcome:=""
	assert(session.backup_eta==5.0)
	for k in range(5):
		outcome=session.tick(1.0,28.0,false,true)
		assert(outcome=="")
	for k in range(5):
		outcome=session.tick(1.0,28.0,false,true)
		if outcome!="":
			break
	assert(outcome=="surrender")
	session.start(4)
	assert(session.tick(0.05,8.0,false,true)=="surrender")
	session.start(4)
	assert(session.tick(0.05,6.0,false,false)=="surrender")
	session.start(4)
	assert(session.tick(0.05,25.0,false,false)=="")
	session.start(7)
	for k in range(18):
		outcome=session.tick(1.0,70.0,false,false)
	assert(outcome=="lost")
	var c: Dictionary=cars[3]
	var n:=c["node"] as Node3D
	var original_pos:=n.position
	c.merge(PoliceRecords.profile(3),true)
	c["state"]="drive"
	c["recheck_after"]=0.0
	officer.position=n.position+Vector3(2,0.16,0)
	selected=3
	request_stop()
	assert(pursuit.active() and stopped_car==-1 and c["fleeing"] and c["refusal"])
	assert(n.position==original_pos)
	request_stop()
	assert(pursuit.active() and stopped_car==-1)
	call_backup()
	assert(pursuit.backup_requested)
	finish_pursuit("surrender")
	assert(not pursuit.active() and stopped_car==3 and c["state"]=="parked" and n.position==original_pos)
	inspect_documents()
	for group in range(Rulebook.GROUPS.size()):
		run_check(group)
	charges.assign(Rulebook.actual(c))
	refresh_tablet()
	assert(examined and not tablet_detain.disabled and tablet_release.disabled and charges.has("refusal"))
	assert(personal_detain_button.visible and not personal_detain_button.disabled and not tablet_tow.visible)
	check_detention_buttons(tablet_detain)
	assert(Rulebook.amount(c,"refusal")==120 and PoliceRecords.detention_required(c))
	var prior:=detentions_total
	var prior_tows:=tows_total
	resolve_case("detain")
	assert(detentions_total==prior and c["state"]=="parked")
	request_or_handoff("driver")
	assert(field_support.matches("driver",driver_key(c)) and tablet_detain.disabled)
	update_field_support(4.0)
	assert(not field_support.ready("driver",driver_key(c)))
	resolve_case("detain")
	assert(detentions_total==prior)
	update_field_support(1.0)
	assert(field_support.ready("driver",driver_key(c)) and not tablet_detain.disabled)
	request_or_handoff("driver")
	assert(detentions_total==prior+1 and tows_total==prior_tows+1 and not n.visible and c["state"]=="impounded" and not field_support.active())
	assert(protocols.back()["action"]=="detain" and protocols.back()["correct"])
	var old_clock:=clock
	try_replace_impounded(c)
	assert(c["state"]=="impounded")
	clock+=5.1
	try_replace_impounded(c)
	assert(c["state"]=="drive" and n.visible and c["generation"]==1)
	clock=old_clock+5.1
	print("PURSUIT_SMOKE_OK resolved=",pursuits_resolved," detained=",detentions_total," towed=",tows_total)
	return 22

func build_incident_scene() -> void:
	incident_scene=Node3D.new()
	add_child(incident_scene)
	incident_cones=Node3D.new()
	incident_scene.add_child(incident_cones)
	var orange:=Color("#f79b2e")
	for point in [Vector3(-1.62,0,3.8),Vector3(1.62,0,3.8),Vector3(-1.62,0,-3.4),Vector3(1.62,0,-3.4)]:
		box(incident_cones,point+Vector3(0,0.04,0),Vector3(0.5,0.08,0.5),Color("#34424a"))
		var cone:=MeshInstance3D.new()
		var mesh:=CylinderMesh.new()
		mesh.top_radius=0.045
		mesh.bottom_radius=0.23
		mesh.height=0.54
		mesh.radial_segments=12
		cone.mesh=mesh
		cone.material_override=mat(orange)
		cone.position=point+Vector3(0,0.32,0)
		incident_cones.add_child(cone)
		cylinder(incident_cones,point+Vector3(0,0.32,0),0.14,0.095,Color("#f4efe4"))
	incident_damage=Node3D.new()
	incident_scene.add_child(incident_damage)
	var bumper:=box(incident_damage,Vector3(0.10,0.36,-2.21),Vector3(1.6,0.16,0.18),Color("#42474a"))
	bumper.rotation.z=0.19
	bumper.rotation.y=0.11
	for i in range(6):
		var scrap:=box(incident_damage,Vector3(-0.6+float(i%3)*0.52,0.08,-2.8-float(i/3)*0.25),Vector3(0.17,0.045,0.12),Color("#465158"))
		scrap.rotation.y=float(i)*0.81
	incident_medical=Node3D.new()
	incident_scene.add_child(incident_medical)
	var medical_red:=Color("#de5257")
	box(incident_medical,Vector3(1.48,0.62,0.4),Vector3(0.60,0.48,0.42),Color("#eceff0"))
	box(incident_medical,Vector3(1.48,0.62,0.173),Vector3(0.34,0.10,0.025),medical_red)
	box(incident_medical,Vector3(1.48,0.62,0.171),Vector3(0.10,0.34,0.025),medical_red)
	incident_medical.visible=false
	incident_smoke=Node3D.new()
	incident_scene.add_child(incident_smoke)
	for i in range(4):
		var puff:=SphereMesh.new()
		puff.radius=0.24+float(i)*0.09
		puff.height=puff.radius*2.0
		puff.radial_segments=8
		puff.rings=4
		art.mesh_node(incident_smoke,puff,Vector3(float(i%2)*0.23,1.14+float(i)*0.46,-1.55+float(i)*0.12),art.material(Color("#778087"),0.98))
	incident_smoke.visible=false
	# Roadwork equipment stays within the stopped vehicle footprint.
	incident_roadwork=Node3D.new()
	incident_scene.add_child(incident_roadwork)
	box(incident_roadwork,Vector3(0,1.65,1.64),Vector3(1.48,0.64,0.08),Color("#efba45"))
	for i in range(5):
		var stripe:=box(incident_roadwork,Vector3(-0.57+float(i)*0.28,1.65,1.70),Vector3(0.12,0.52,0.025),Color("#394048"))
		stripe.rotation.z=-0.35
	var work_label:=Label3D.new()
	work_label.text="ДОРОЖНЫЕ РАБОТЫ"
	work_label.position=Vector3(0,2.25,0)
	work_label.font_size=36
	work_label.pixel_size=0.008
	work_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	incident_roadwork.add_child(work_label)
	incident_roadwork.visible=false
	cargo_scene=Node3D.new()
	incident_scene.add_child(cargo_scene)
	for i in range(2):
		var item:=Node3D.new()
		cargo_scene.add_child(item)
		cargo_items.append(item)
		box(item,Vector3(0,0.16,0),Vector3(0.52,0.32,0.39),Color("#dc9e4b") if i==0 else Color("#507782"))
		box(item,Vector3(0,0.327,0),Vector3(0.14,0.012,0.39),Color("#eee4ba"))
		var marker:=Label3D.new()
		marker.position=Vector3(0,0.94,0)
		marker.font_size=37
		marker.modulate=Color("#ffe5ad")
		marker.pixel_size=0.008
		marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		marker.text="%d / 2"%(i+1)
		item.add_child(marker)
	cargo_scene.hide()
	incident_secondary_marker=Node3D.new()
	add_child(incident_secondary_marker)
	box(incident_secondary_marker,Vector3(0,0.48,-2.10),Vector3(1.46,0.14,0.15),Color("#45494d"))
	var second_label:=Label3D.new()
	second_label.text="УЧАСТНИК 2"
	second_label.position=Vector3(0,2.55,0)
	second_label.font_size=34
	second_label.pixel_size=0.008
	second_label.modulate=Color("#ffd58a")
	second_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	incident_secondary_marker.add_child(second_label)
	incident_secondary_marker.visible=false
	incident_hazard=Node3D.new()
	incident_scene.add_child(incident_hazard)
	for side in [-1,1]:
		for end in [-1,1]:
			art.cube(incident_hazard,Vector3(float(side)*0.8,0.75,float(end)*2.15),Vector3(0.19,0.13,0.14),art.material(orange,0.4,0.0,2.0))
	incident_label=Label3D.new()
	incident_label.position=Vector3(0,2.55,0)
	incident_label.font_size=40
	incident_label.pixel_size=0.008
	incident_label.modulate=Color("#ffd58a")
	incident_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	incident_label.no_depth_test=false
	incident_scene.add_child(incident_label)
	incident_scene.visible=false

func build_radio_panel() -> void:
	radio_panel=PanelContainer.new()
	overlay.add_child(radio_panel)
	var radio_skin:=StyleBoxFlat.new()
	radio_skin.bg_color=Color("#101f30f5")
	radio_skin.border_color=Color("#648eaf")
	radio_skin.set_border_width_all(1)
	radio_skin.set_corner_radius_all(14)
	radio_skin.content_margin_left=12
	radio_skin.content_margin_right=12
	radio_skin.content_margin_top=10
	radio_skin.content_margin_bottom=10
	radio_panel.add_theme_stylebox_override("panel",radio_skin)
	radio_panel.z_index=50
	radio_panel.mouse_filter=Control.MOUSE_FILTER_STOP
	radio_scroll=ScrollContainer.new()
	radio_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	radio_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	radio_panel.add_child(radio_scroll)
	var stack:=VBoxContainer.new()
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation",6)
	radio_scroll.add_child(stack)
	radio_info=Label.new()
	radio_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(radio_info)
	radio_units=OptionButton.new()
	stack.add_child(radio_units)
	radio_buttons.append(radio_units)
	radio_units.item_selected.connect(func(index: int): radio_selected_unit=radio_units.get_item_id(index))
	var primary:=radio_menu_button(stack,"Принять / запросить вызов",service_radio.accept_dispatch)
	stack.move_child(primary,radio_info.get_index()+1)
	radio_decline_offer_button=service_button(stack,"Пропустить",service_radio.decline_police_offer)
	stack.move_child(radio_decline_offer_button,primary.get_index()+1)
	radio_crew_toggle=service_button(stack,"Экипажи и команды",func():
		radio_crew_open=not radio_crew_open
		refresh_radio_panel()
	)
	stack.move_child(radio_crew_toggle,radio_decline_offer_button.get_index()+1)
	specialty_radio_button=Button.new()
	specialty_radio_button.custom_minimum_size=Vector2(0,48)
	hud_button_style(specialty_radio_button,"radio")
	specialty_radio_button.pressed.connect(request_specialty_work)
	stack.add_child(specialty_radio_button)
	radio_buttons.append(specialty_radio_button)
	radio_menu_button(stack,"Передать вызов из очереди",func(): assign_radio_call(); refresh_radio_panel())
	radio_menu_button(stack,"Вызов: устранить пробку",func(): close_radio_for_action(); request_traffic_job())
	radio_menu_button(stack,"Экипаж к моей позиции",func():
		if radio_backup_here(): close_radio_for_action()
		else: refresh_radio_panel()
	)
	radio_menu_button(stack,"Направить в район",func(): assign_patrol_district(); refresh_radio_panel())
	radio_menu_button(stack,"Сопровождение",func(): begin_escort_duty(); refresh_radio_panel())
	radio_menu_button(stack,"Отозвать экипаж",recall_radio_unit)
	radio_menu_button(stack,"Автопатруль: вкл/выкл",toggle_autonomous_patrol)
	# Keep the original police controls in their original order for touch/backwards compatibility.
	radio_close_button=radio_menu_button(stack,"Закрыть",toggle_radio_panel)
	radio_service_info=Label.new()
	radio_service_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	radio_service_info.add_theme_font_size_override("font_size",17)
	stack.add_child(radio_service_info)
	service_radio_controls.append(service_button(stack,"Принять вызов",service_radio.accept_dispatch))
	service_radio_controls.append(service_button(stack,"Запросить помощь",func(): radio_send_help("")))
	service_radio_controls.append(service_button(stack,"Журнал и статусы",func(): service_radio.history_mode=not service_radio.history_mode; refresh_radio_panel()))
	service_radio_controls.append(service_button(stack,"Закрыть рацию",toggle_radio_panel))
	for tag in service_radio.COMMANDS:
		var command: String=tag
		var info: Dictionary=service_radio.COMMANDS[command]
		var key:=service_button(stack,String(info.label),func(): radio_send_help(command))
		service_command_buttons[command]=key
		if command=="handoff_police":
			stack.move_child(key,radio_menu_actions[0].get_index()+1)
		elif command.begins_with("handoff_"):
			stack.move_child(key,service_radio_controls[0].get_index()+1)
	radio_close_float=Button.new()
	radio_close_float.text="✕ Закрыть рацию"
	hud_button_style(radio_close_float,"alert")
	radio_close_float.z_index=51
	radio_close_float.pressed.connect(toggle_radio_panel)
	overlay.add_child(radio_close_float)
	radio_close_float.visible=false
	radio_panel.hide()

func radio_menu_button(parent: VBoxContainer, title: String, action: Callable) -> Button:
	var b:=Button.new()
	b.text=title
	b.custom_minimum_size=Vector2(0,48)
	hud_button_style(b,"radio")
	b.add_theme_font_size_override("font_size",18)
	b.pressed.connect(action)
	parent.add_child(b)
	radio_buttons.append(b)
	radio_menu_actions.append(b)
	return b

func service_button(parent: VBoxContainer, title: String, action: Callable) -> Button:
	var b:=radio_menu_button(parent,title,action)
	radio_menu_actions.erase(b)
	return b

func radio_send_help(command: String) -> void:
	if service_radio.choice(command):
		close_radio_for_action()
	else:
		notice=service_radio.aid_message
		refresh_radio_panel()

func close_radio_for_action() -> void:
	if is_instance_valid(radio_panel) and radio_panel.visible:
		traffic_offer_node=-1
		radio_panel.hide()
		radio_close_float.hide()
		clear_touches()
		update_hud()

func toggle_radio_panel() -> void:
	if radio_panel.visible:
		close_radio_for_action()
		return
	if not service_radio.enabled():
		notice=service_radio.disabled_reason()
		update_hud()
		return
	if tablet_open or history_open or dash.settings:
		notice="Закройте планшет, журнал или настройки перед включением рации."
		update_hud()
		return
	clear_touches()
	radio_crew_open=false
	radio_panel.show()
	radio_scroll.scroll_vertical=0
	radio_close_float.show()
	refresh_radio_panel()
	update_hud()

func toggle_autonomous_patrol() -> void:
	if career.rank_index<7 or not career.can_accept():
		notice="Управление автопатрулем доступно с лейтенанта во время смены."
		refresh_radio_panel()
		return
	autonomous_patrol_enabled=not autonomous_patrol_enabled
	if autonomous_patrol_enabled:
		autonomous_patrol_next=clock+5.0
	notice="Самостоятельное патрулирование: включено." if autonomous_patrol_enabled else "Самостоятельное патрулирование: новые задания отключены."
	refresh_radio_panel()

func police_offer_pending() -> bool:
	return traffic_offer_node>=0 or social_dispatch.offered() or dispatch.phase=="offered"

func radio_primary_intent() -> String:
	if not radio_panel.visible or not service_radio.enabled(): return ""
	if traffic_offer_node>=0: return "traffic:"+str(traffic_offer_node)
	if social_dispatch.offered():
		var call: Dictionary=social_dispatch.call
		return "social:%s:%s:%s"%[call.kind,call.key,call.until]
	return "patrol:%s:%s"%[dispatch.phase,dispatch.serial]

func refresh_radio_panel(refresh_roster:=true) -> void:
	var police:=profession=="police"
	radio_decline_offer_button.visible=police and police_offer_pending()
	radio_decline_offer_button.disabled=not service_radio.enabled()
	radio_crew_toggle.visible=police
	radio_crew_toggle.text="Свернуть команды экипажей" if radio_crew_open else "Экипажи и команды ▾"
	radio_units.visible=police and radio_crew_open
	radio_service_info.visible=police
	if police: radio_service_info.text=service_radio.summary()
	for i in range(radio_menu_actions.size()):
		radio_menu_actions[i].visible=police and (radio_crew_open or i not in [1,3,4,5,6,7])
	specialty_radio_button.visible=police and career.shift_specialty>0 and career.active and service_radio.enabled()
	specialty_radio_button.disabled=not career.can_accept()
	specialty_radio_button.text="Профиль: "+String(CareerState.SPECIALTY_WORK[career.shift_specialty])
	for i in range(service_radio_controls.size()):
		service_radio_controls[i].visible=not police or i in [1,2]
	var unavailable:=service_radio.dispatch_reason()
	var no_crew:=service_radio.request_reason()
	service_radio_controls[0].disabled=not unavailable.is_empty()
	service_radio_controls[0].text="Принять вызов" if unavailable.is_empty() else "Новый вызов недоступен"
	service_radio_controls[1].disabled=not no_crew.is_empty()
	service_radio_controls[1].tooltip_text=no_crew
	service_radio_controls[1].text={"police":"Помощь к задержанному","medical":"Вторая медицинская бригада","fire":"Второе пожарное отделение"}.get(profession,"Подкрепление")
	service_radio_controls[2].text="Назад к диспетчеру" if service_radio.history_mode else "Журнал и статусы"
	for command in service_command_buttons:
		var option: Button=service_command_buttons[command]
		option.visible=String(service_radio.COMMANDS[command].role)==profession
		var why:=service_radio.request_reason(command) if option.visible else ""
		option.disabled=not why.is_empty()
		option.tooltip_text=why
	var handoff_button:=service_command_buttons.get("handoff_"+profession) as Button
	var why_handoff: String=handoff_button.tooltip_text if is_instance_valid(handoff_button) else ""
	var details:=service_radio.summary()
	if not unavailable.is_empty(): details+="\nВызов: "+unavailable
	if not why_handoff.is_empty() and why_handoff!=unavailable: details+="\nПередача: "+why_handoff
	if not no_crew.is_empty() and no_crew not in [unavailable,why_handoff]: details+="\nПомощь: "+no_crew
	if not police:
		radio_info.text=details
		radio_panel.size=Vector2(minf(446.0,overlay.size.x-150.0),minf(326.0,overlay.size.y-181.0))
		radio_panel.position=Vector2((overlay.size.x-radio_panel.size.x)*0.5,145)
		radio_close_float.position=radio_panel.position+Vector2(radio_panel.size.x-180.0,-48)
		radio_close_float.size=Vector2(180,44)
		return
	radio_service_info.text=details if radio_pending.is_empty() else details+"\nОчередь диспетчера: %d · ещё не назначены"%radio_pending.size()
	if refresh_roster:
		radio_units.clear()
		for id in ambient_patrol_ids:
			var state: String=("Самостоятельная проверка" if bool((crew_radio_jobs[id] as Dictionary).get("autonomous",false)) else "На вызове") if crew_radio_jobs.has(id) else ("Сопровождение" if id==escort_unit_id else "Патрулирует")
			var distance: float=officer.position.distance_to((cars[id]["node"] as Node3D).position)
			radio_units.add_item("ДПС-%02d · %s · %.0f м"%[radio_units.item_count+1,state,distance],id)
			if id==radio_selected_unit:
				radio_units.select(radio_units.item_count-1)
		if radio_units.item_count>0 and not ambient_patrol_ids.has(radio_selected_unit):
			radio_units.select(0)
			radio_selected_unit=radio_units.get_item_id(0)
		if radio_units.item_count==0:
			radio_selected_unit=-1
	var controls_available:=career.can_accept() and not indoors
	for b in radio_menu_actions:
		b.disabled=false
	# Permissions are explained here, not by unresponsive-looking buttons.
	radio_menu_actions[0].disabled=not unavailable.is_empty()
	radio_menu_actions[0].tooltip_text=unavailable
	radio_menu_actions[0].text=service_radio.police_call_caption()
	radio_menu_actions[2].text="Отменить выезд к пробке" if traffic_job_node>=0 else "Вызов: устранить пробку"
	radio_menu_actions[2].disabled=traffic_job_node<0 and (not controls_available or not no_open_cases() or dispatch.active() or police_offer_pending())
	radio_menu_actions[1].disabled=not controls_available or career.rank_index<7 or radio_pending.is_empty()
	radio_menu_actions[3].disabled=not controls_available or radio_units.item_count==0 or personal_backup_pending()
	radio_menu_actions[3].text="Подкрепление уже вызвано" if personal_backup_pending() else "Экипаж к моей позиции"
	radio_menu_actions[4].disabled=not controls_available or career.rank_index<7 or radio_units.item_count==0
	radio_menu_actions[5].disabled=not controls_available or career.rank_index<9 or radio_units.item_count==0
	radio_menu_actions[7].disabled=not controls_available or career.rank_index<7
	radio_menu_actions[7].text="Автопатруль: выключить" if autonomous_patrol_enabled else "Автопатруль: включить"
	radio_info.text="ДИСПЕТЧЕР  /  ДПС"
	if traffic_job_node>=0:
		var point: Vector3=roads.nodes[traffic_job_node]
		radio_info.text+="\nПробка · "+RoadNetwork.district(point)+" · %.0f м"%officer.position.distance_to(point)
	elif traffic_offer_node>=0:
		var junction: Vector3=roads.nodes[traffic_offer_node]
		radio_info.text+="\nПробка · "+RoadNetwork.district(junction)+" · %.0f м. Принять выезд?"%officer.position.distance_to(junction)
	elif social_dispatch.offered():
		radio_info.text+="\n"+social_dispatch.text()+" · %.0f м"%officer.position.distance_to(social_dispatch.scene())
	elif dispatch.phase=="offered":
		radio_info.text+="\n№%03d · %s · %.0f м"%[dispatch.serial,dispatch.incident_title(),officer.position.distance_to((cars[dispatch.target]["node"] as Node3D).position)]
	elif dispatch.active():
		radio_info.text+="\n№%03d · %s\n%s"%[dispatch.serial,dispatch.incident_title(),dispatch.instructions()]
	elif not unavailable.is_empty(): radio_info.text+="\n"+unavailable
	else: radio_info.text+="\nЗапросите вызов. Затем выберите, принимать ли его."
	if radio_crew_open: radio_info.text+="\nЭкипажи: %d · Назначены: %d · Завершили: %d"%[radio_units.item_count,crew_radio_jobs.size(),crew_radio_completed]
	radio_panel.size=Vector2(minf(560.0,overlay.size.x-32.0),minf(530.0,overlay.size.y-44.0))
	radio_panel.position=(overlay.size-radio_panel.size)*0.5
	radio_close_float.position=Vector2(minf(overlay.size.x-185.0,radio_panel.position.x+radio_panel.size.x-180.0),maxf(6.0,radio_panel.position.y-48.0))
	radio_close_float.size=Vector2(180,44)

func personal_backup_pending() -> bool:
	if service_radio!=null and service_radio.aid_role=="police" and service_radio.aid_kind in ["self","foot"] and service_radio.phase in ["outbound","assist","board"]: return true
	for job in crew_radio_jobs.values():
		if int(job.get("target",-2))==-1 and job.has("destination"): return true
	return false

func radio_backup_here() -> bool:
	if personal_backup_pending():
		notice="Подкрепление уже направлено к вашей позиции."
		return false
	if indoors or not career.can_accept():
		notice="Подкрепление доступно на улице во время смены."
		return false
	var goal: int=-1
	var distance: float=INF
	for edge in roads.edges:
		var point: Vector3=edge["end"]
		var d: float=point.distance_squared_to(officer.position)
		if d<distance:
			distance=d
			goal=int(edge["id"])
	for id in preferred_radio_units():
		var car: Dictionary=cars[id]
		if goal<0 or id==escort_unit_id or zone_events.ambient_units.has(id) or crew_radio_jobs.has(id) or transfers.jobs.has(int(car["id"])) or car["state"]!="drive" or car["turning"] or int(car.get("change_to",-1))>=0:
			continue
		crew_radio_jobs[id]={"target":-1,"goals":(car["patrol_goals"] as Array).duplicate(),"started":clock,"kind":-1,"destination":officer.position,"status":"enroute"}
		car["patrol_goals"]=[goal]
		car["patrol_goal_index"]=0
		car["next_edge"]=-1
		notice="Подкрепление направлено к вашей позиции."
		return true
	notice="Нет свободного экипажа. Выберите другой."
	return false


func preferred_radio_units() -> Array[int]:
	# The selected unit has priority; if busy, automatically try another free crew.
	var result: Array[int]=[]
	if ambient_patrol_ids.has(radio_selected_unit):
		result.append(radio_selected_unit)
	for id in ambient_patrol_ids:
		if not result.has(id):
			result.append(id)
	return result

func recall_radio_unit() -> void:
	if radio_selected_unit==escort_unit_id and escort_unit_id>=0:
		end_escort_duty(false)
		notice="Рация: сопровождение отозвано."
	elif crew_radio_jobs.has(radio_selected_unit):
		var job: Dictionary=crew_radio_jobs[radio_selected_unit]
		restore_radio_unit(radio_selected_unit,job)
		if int(job["target"])>=0 and int(job["target"])<cars.size():
			var victim: Dictionary=cars[int(job["target"])]
			if victim["state"]=="incident":
				victim["state"]="drive"
				victim["speed"]=0.0
				victim["recheck_after"]=clock+20.0
		crew_radio_jobs.erase(radio_selected_unit)
		crew_radio_recalled+=1
		notice="Рация: экипаж отозван и вернулся к патрулированию."
	else:
		notice="У выбранного экипажа нет задания для отзыва."
	refresh_radio_panel()

func request_specialty_work() -> void:
	if profession!="police" or employment.personal_driving or not service_radio.enabled() or not career.can_accept() or career.shift_specialty==0:
		return
	if career.shift_specialty==3:
		close_radio_for_action()
		if not field_stop_allowed():
			notice="Перехват: завершите текущую работу или снизьте скорость."
		else:
			var observed:=target_candidates(true)
			if observed.is_empty():
				notice="Перехват: в радиусе радара нет зафиксированных нарушений."
			else:
				# Requesting a marker neither starts a chase nor implies hidden guilt.
				var next:=posmod(observed.find(selected)+1,observed.size())
				selected=observed[next]
				var car: Dictionary=cars[selected]
				var reason: String="превышение скорости" if Rulebook.offense(car,"speed") else "проезд на красный"
				notice="Перехват: %s · %s. Запросите остановку обычной кнопкой."%[String(car.plate),reason]
		update_hud()
		return
	if dispatch.active():
		close_radio_for_action()
		notice="Профильный запрос: сначала примите или отклоните текущий вызов." if dispatch.phase=="offered" else "Профильный запрос: завершите текущий вызов."
		update_hud()
		return
	if not dispatch_available():
		close_radio_for_action()
		notice="Профильный запрос недоступен, пока открыто другое дело."
		update_hud()
		return
	for kind in career.specialty_calls():
		if offer_dispatch(kind):
			career.specialty_offered(kind)
			if radio_panel.visible: refresh_radio_panel(false)
			if not test_mode and not preview_mode: save_profile()
			return
	close_radio_for_action()
	notice="Диспетчер: сейчас нет подходящего профильного выезда."
	update_hud()

func offer_real_jam_if_free() -> bool:
	if not radio_panel.visible or not dispatch_available(): return false
	var node:=active_traffic_junction()
	if node<0: return false
	traffic_offer_node=node
	notice="Диспетчер: на перекрёстке образовалась очередь. Подтвердите выезд в рации."
	return true

func radio_request() -> void:
	if dispatch.active() and dispatch.phase=="offered":
		dispatch_action()
		return
	if zone_events.adopt_crash(): return
	if radio_pending.is_empty():
		if not dispatch_available():
			notice="Рация: ожидайте свободного вызова."
			update_hud()
			return
		if not offer_dispatch(): offer_real_jam_if_free()
		return
	if dispatch_available():
		var kind:int=radio_pending[0]
		if offer_dispatch(kind):
			radio_pending.pop_front()
		else: offer_real_jam_if_free()
	elif career.rank_index>=7:
		assign_radio_call()
	else:
		notice="Вызов в очереди. Завершите личное задание."
	update_hud()

func assign_radio_call() -> void:
	if career.rank_index<7 or radio_pending.is_empty() or not career.can_accept():
		notice="Требуется звание лейтенанта и ожидающий вызов."
		return
	for id in preferred_radio_units():
		var car: Dictionary=cars[id]
		if id==escort_unit_id or zone_events.ambient_units.has(id) or crew_radio_jobs.has(id) or transfers.jobs.has(int(car["id"])) or car["state"]!="drive" or car["turning"] or int(car.get("change_to",-1))>=0:
			continue
		for target in range(cars.size()):
			if not incident_candidate(target):
				continue
			var victim: Dictionary=cars[target]
			var goal:int=int(victim["edge"])
			if goal==int(car["edge"]):
				continue
			crew_radio_jobs[id]={"target":target,"goals":(car["patrol_goals"] as Array).duplicate(),"started":clock,"kind":radio_pending.pop_front(),"status":"enroute"}
			victim["state"]="incident"
			victim["speed"]=0.0
			car["patrol_goals"]=[goal]
			car["patrol_goal_index"]=0
			car["next_edge"]=-1
			notice="Рация: экипаж направлен к происшествию."
			return
	notice="Рация: нет свободного экипажа или подходящего места."


func restore_radio_unit(id: int,job: Dictionary) -> void:
	if id<0 or id>=cars.size():
		return
	var car: Dictionary=cars[id]
	car["patrol_goals"]=(job["goals"] as Array).duplicate()
	car["patrol_goal_index"]=0
	if not car["turning"] and int(car.get("change_to",-1))<0:
		car["next_edge"]=-1

func update_autonomous_patrol() -> void:
	if test_mode or preview_mode or indoors or not career.can_accept() or pursuit.active() or dispatch.active() or stopped_car>=0:
		return
	var active_auto:=false
	for job in crew_radio_jobs.values():
		if bool((job as Dictionary).get("autonomous",false)):
			active_auto=true
			break
	if not AutonomousPatrol.should_launch(autonomous_patrol_enabled,clock,autonomous_patrol_next,not no_open_cases(),active_auto):
		return
	autonomous_patrol_next=clock+AutonomousPatrol.SCAN_SECONDS
	var selected_unit: int=-1
	var target: int=-1
	for offset in range(cars.size()):
		var index: int=posmod(autonomous_patrol_cursor+offset,cars.size())
		var candidate: Dictionary=cars[index]
		if AutonomousPatrol.violation(candidate,clock)=="" or not incident_candidate(index):
			continue
		for id in ambient_patrol_ids:
			var car: Dictionary=cars[id]
			if zone_events.ambient_units.has(id) or not AutonomousPatrol.free_patrol(car,crew_radio_jobs.has(id),id==escort_unit_id,transfers.jobs.has(id)) or int(car["edge"])==int(candidate["edge"]):
				continue
			selected_unit=id
			target=index
			break
		if target>=0:
			break
	if target<0:
		return
	var patrol: Dictionary=cars[selected_unit]
	var offender: Dictionary=cars[target]
	var offense: String=AutonomousPatrol.violation(offender,clock)
	crew_radio_jobs[selected_unit]={"target":target,"goals":(patrol["patrol_goals"] as Array).duplicate(),"started":clock,"kind":-2,"status":"enroute","autonomous":true,"offense":offense}
	offender["state"]="incident"
	offender["speed"]=0.0
	patrol["patrol_goals"]=[int(offender["edge"])]
	patrol["patrol_goal_index"]=0
	patrol["next_edge"]=-1
	autonomous_patrol_cases+=1
	autonomous_patrol_cursor=posmod(target+1,cars.size())
	notice="Рация: экипаж самостоятельно выявил нарушение (%s)."%offense

func update_radio_jobs() -> void:
	for id in crew_radio_jobs.keys():
		var job: Dictionary=crew_radio_jobs[id]
		var car: Dictionary=cars[id]
		if int(job["target"])<0:
			var destination: Vector3=job["destination"]
			var reached: bool=(car["node"] as Node3D).position.distance_to(destination)<25.0
			if reached or clock-float(job["started"])>180.0 or car["state"]!="drive":
				restore_radio_unit(int(id),job)
				crew_radio_jobs.erase(id)
				if reached:
					crew_radio_completed+=1
				else:
					crew_radio_failed+=1
				notice="Подкрепление прибыло в район." if reached else "Подкрепление отменено или недоступно."
			continue
		var victim: Dictionary=cars[int(job["target"])]
		if job.has("delivery"):
			var destination: Vector3=job["destination"]
			var reached: bool=(car["node"] as Node3D).position.distance_to(destination)<25.0
			var expired: bool=clock-float(job["started"])>180.0 or car["state"]!="drive"
			if not expired and (not reached or driving or not no_open_cases() or officer.position.distance_to(destination)>25.0):
				continue
			if not expired and custody.begin("driver",PoliceRecords.citizen_profile(driver_key(victim)),career.shift_number,true,false):
				custody_actor.position=(car["node"] as Node3D).position
				impound_vehicle(victim)
				notice="Задержанный передан вам. Сопроводите к машине."
			else:
				victim["state"]="drive"
				victim["recheck_after"]=clock+20.0
				notice="Передача задержанного отменена."
			restore_radio_unit(int(id),job)
			crew_radio_jobs.erase(id)
			if expired:
				crew_radio_failed+=1
			else:
				crew_radio_completed+=1
			continue
		var arrived:bool=(car["node"] as Node3D).position.distance_to((victim["node"] as Node3D).position)<18.0
		var failed:bool=clock-float(job["started"])>180.0 or car["state"]!="drive"
		if arrived and not failed:
			if not job.has("arrival"):
				job["arrival"]=clock
			if clock-float(job["arrival"])<5.0:
				continue
			if bool(job.get("autonomous",false)):
				victim["state"]="drive"
				victim["speed"]=0.0
				victim["recheck_after"]=clock+AutonomousPatrol.RECHECK_SECONDS
				victim["red_light"]=false
				victim["peak"]=0.0
				restore_radio_unit(int(id),job)
				crew_radio_jobs.erase(id)
				crew_radio_completed+=1
				autonomous_patrol_completed+=1
				notice="Рация: экипаж оформил нарушение (%s) и вернулся к патрулю."%String(job.get("offense","Проверка"))
				continue
			if not job.has("delivery") and car.get("unit_kind","car")!="motorcycle" and PoliceRecords.detention_required(victim) and not custody.unavailable(driver_key(victim),career.shift_number):
				var goal: int=-1
				var best: float=INF
				for edge in roads.edges:
					var point: Vector3=edge["end"]
					var d: float=point.distance_squared_to(officer.position)
					if d<best:
						best=d
						goal=int(edge["id"])
				if goal>=0:
					job["delivery"]=true
					job["destination"]=officer.position
					job["started"]=clock
					car["patrol_goals"]=[goal]
					car["patrol_goal_index"]=0
					car["next_edge"]=-1
					notice="Экипаж везёт задержанного к вам."
					continue
		elif not failed:
			job.erase("arrival")
			continue
		victim["state"]="drive"
		victim["speed"]=0.0
		victim["recheck_after"]=clock+20.0
		restore_radio_unit(int(id),job)
		crew_radio_jobs.erase(id)
		if failed:
			crew_radio_failed+=1
		else:
			crew_radio_completed+=1
		if failed and int(job["kind"])>=0 and radio_pending.size()<3 and career.can_accept():
			radio_pending.append(int(job["kind"]))
		notice="Рация: экипаж вернулся к патрулю." if failed else "Рация: экипаж оказал помощь на месте."
	
func dispatch_available() -> bool:
	return traffic_offer_node<0 and traffic_job_node<0 and not social_dispatch.offered() and not taxi.active() and not dispatch.active() and not indoors and career.can_accept() and no_open_cases() and not tablet_open and not history_open

func incident_candidate(index: int) -> bool:
	if index<0 or index>=cars.size():
		return false
	var c: Dictionary=cars[index]
	if c["state"]!="drive" or c.has("service_role") or c["turning"] or c.get("fleeing",false) or int(c.get("change_to",-1))>=0:
		return false
	if clock<float(c.get("recheck_after",0.0)) or float(c.get("yield_offset",0.0))>0.025:
		return false
	var progress: float=c["s"]
	var length: float=roads.edges[int(c["edge"])]["length"]
	return progress>=13.0 and progress<=length-12.0

func incident_pair(candidates: Array[int],max_gap:=17.0) -> Vector2i:
	# Prefer existing nearby vehicles on the same lane. Never teleport or overlap traffic.
	for first in candidates:
		if not incident_candidate(first):
			continue
		var primary: Dictionary=cars[first]
		for second in candidates:
			if first==second or not incident_candidate(second):
				continue
			var other: Dictionary=cars[second]
			if primary["edge"]!=other["edge"]:
				continue
			var distance:=float(primary["s"])-float(other["s"])
			if distance>=GAP+1.0 and distance<=max_gap:
				return Vector2i(first,second)
	return Vector2i(-1,-1)

# Both interaction points must lie on playable ground before the dispatcher can offer this case.
func cargo_approach_side(n: Node3D) -> int:
	for side in [1,-1]:
		var valid:=true
		for z in CARGO_Z:
			var point:=n.to_global(Vector3(CARGO_X*side,0.0,z))
			if not city_space.foot_open(point): valid=false
		if valid: return side
	return 0

func begin_city_incident(chosen: int,scenario: int,secondary: int=-1,max_pair_gap:=17.0) -> bool:
	if not incident_candidate(chosen) or incident_secondary>=0:
		return false
	if scenario==DispatchMission.MULTI_CRASH:
		var pair: Array[int]=[chosen,secondary]
		if incident_pair(pair,max_pair_gap)!=Vector2i(chosen,secondary):
			return false
	elif secondary>=0:
		return false
	var c: Dictionary=cars[chosen]
	var n:=c["node"] as Node3D
	var side:=cargo_approach_side(n) if scenario==DispatchMission.LOST_CARGO else 0
	if scenario==DispatchMission.LOST_CARGO and side==0: return false
	if not dispatch.begin(chosen,scenario):
		return false
	c["state"]="incident"
	c["speed"]=0.0
	incident_secondary=secondary
	incident_secondary_marker.visible=secondary>=0
	if secondary>=0:
		var other: Dictionary=cars[secondary]
		var second_node:=other["node"] as Node3D
		other["state"]="incident"
		other["speed"]=0.0
		incident_secondary_marker.position=second_node.position
		incident_secondary_marker.rotation.y=second_node.rotation.y
	selected=-1
	incident_scene.position=n.position
	incident_scene.rotation.y=n.rotation.y
	incident_scene.visible=true
	incident_cones.visible=false
	incident_damage.visible=scenario in [0,DispatchMission.MULTI_CRASH]
	incident_medical.visible=scenario==3
	incident_smoke.visible=scenario==4
	incident_roadwork.visible=scenario==DispatchMission.ROADWORKS
	cargo_scene.visible=scenario==DispatchMission.LOST_CARGO
	if cargo_scene.visible:
		for i in range(cargo_items.size()):
			cargo_items[i].position=Vector3(CARGO_X*side,0.0,CARGO_Z[i])
			cargo_items[i].show()
	incident_hazard.visible=true
	incident_label.text="ВЫЗОВ %03d"%dispatch.serial
	notice="Диспетчер: поступил новый вызов."
	update_hud()
	return true

func offer_dispatch(kind: int=-1) -> bool:
	if not dispatch_available():
		return false
	if kind in [-1,DispatchMission.MULTI_CRASH] and zone_events.adopt_crash(): return true
	var candidates: Array[int]=[]
	for i in range(cars.size()):
		if not incident_candidate(i):
			continue
		var n:=cars[i]["node"] as Node3D
		if officer.position.distance_to(n.position)<11.0 or patrol_car.position.distance_to(n.position)<11.0:
			continue
		candidates.append(i)
	if candidates.is_empty():
		notice="Диспетчер: сейчас нет свободных вызовов."
		next_dispatch_at=clock+5.0
		update_hud()
		return false
	var pair:=incident_pair(candidates)
	var cargo_candidates: Array[int]=[]
	if kind in [-1,DispatchMission.LOST_CARGO]:
		for i in candidates:
			if cargo_approach_side(cars[i]["node"] as Node3D)!=0: cargo_candidates.append(i)
	var scenarios: Array[int]=[]
	for i in range(DispatchMission.CATALOG.size()):
		if i==DispatchMission.MULTI_CRASH and pair.x<0: continue
		if i==DispatchMission.LOST_CARGO and cargo_candidates.is_empty(): continue
		scenarios.append(i)
	var scenario:=choose_dispatch_scenario(scenarios) if kind<0 else kind
	if scenario==DispatchMission.MULTI_CRASH:
		if pair.x<0:
			return false
		return begin_city_incident(pair.x,scenario,pair.y)
	if scenario==DispatchMission.LOST_CARGO:
		if cargo_candidates.is_empty(): return false
		return begin_city_incident(cargo_candidates[rng.randi_range(0,cargo_candidates.size()-1)],scenario)
	return begin_city_incident(candidates[rng.randi_range(0,candidates.size()-1)],scenario)

# Favor the current specialization and avoid immediate repeat calls where possible.
func choose_dispatch_scenario(scenarios: Array[int]) -> int:
	var weights: Array[int]=[]
	var last_type: String=String(dispatch_log.back().get("type","")) if not dispatch_log.is_empty() else ""
	var favorites: Array= [[],[0,5,6],[2,3,4],[0,5,1]][clampi(career.shift_specialty,0,3)]
	for scenario in scenarios:
		if scenarios.size()>1 and String(DispatchMission.CATALOG[scenario]["name"])==last_type:
			continue
		weights.append(scenario)
		if favorites.has(scenario):
			weights.append(scenario)
			weights.append(scenario)
	return weights[rng.randi_range(0,weights.size()-1)] if not weights.is_empty() else scenarios[0]

func near_incident() -> bool:
	if not dispatch.active() or driving:
		return false
	var item:=dispatch.cargo_index()
	if item>=0:
		return not indoors and cargo_items[item].visible and officer.position.distance_to(cargo_items[item].global_position)<CARGO_REACH
	var n:=cars[dispatch.target]["node"] as Node3D
	if officer.position.distance_to(n.position)<9.0:
		return true
	if incident_secondary>=0:
		var second:=cars[incident_secondary]["node"] as Node3D
		return officer.position.distance_to(second.position)<9.0
	return false

func dispatch_action() -> void:
	if profession!="police" or profession_select.visible: return
	if not dispatch.active():
		return
	if dispatch.phase=="offered" and (not service_radio.enabled() or not career.can_accept()):
		# Do not let a queued/stale HUD action accept a new dispatch after
		# handback, a cabin change, or the end of shift. An already accepted
		# dispatch still uses the existing scene/report completion path.
		notice="Вызов не принят: нужна активная смена и служебная рация."
		update_hud()
		return
	if dispatch.phase=="offered" and (stopped_car>=0 or citizen_target>=0 or pursuit.active() or custody.active() or roads.manual_node>=0):
		notice="Сначала завершите текущую проверку. Вызов пока ожидает."
		update_hud()
		return
	var item:=dispatch.cargo_index()
	if dispatch.act(near_incident()):
		if item>=0: cargo_items[item].hide()
		if dispatch.phase=="enroute" and dispatch.service_role() in ["ambulance","fire"]:
			response_retry=0.0
			spawn_response(dispatch.service_role(),dispatch.target)
		if dispatch.phase in ["survey","decision"]:
			incident_cones.visible=dispatch.kind!=2
		notice=dispatch.instructions()
	else:
		notice=dispatch.instructions() if item>=0 else "Остановитесь, выйдите и подойдите к месту вызова."
	update_hud()

func report_dispatch(choice: int) -> void:
	if dispatch.decide(choice,near_incident())!="accepted":
		return
	var role:=dispatch.service_role()
	if not role.is_empty():
		dispatch.remaining=SERVICE_LIMIT
		response_retry=0.0
		if response_id<0 or response_role=="return":
			spawn_response(role,dispatch.target)
		notice="Доклад принят. %s. Завершение через 5 сек."%response_name(role)
	else:
		notice="Доклад принят. Завершение через 5 сек."
	update_hud()

func cancel_dispatch() -> void:
	if not dispatch.active() or dispatch.phase=="service":
		return
	finish_dispatch("declined" if dispatch.phase=="offered" else "cancelled")

func release_personal_case_to_crew() -> Dictionary:
	# Only called after ONE real reserve was allocated and its navigation started.
	if not personal_dispatch_active() or dispatch.phase=="service": return {}
	var ticket: Dictionary={"id":dispatch.serial,"target":dispatch.target,"second":incident_secondary}
	var entry: Dictionary={"id":dispatch.serial,"kind_id":dispatch.kind,"type":dispatch.incident_title(),"plate":String(cars[dispatch.target].plate),"result":"Принят экипажем","bonus":0,"seconds":roundi(dispatch.elapsed),"errors":dispatch.errors,"priority":dispatch.priority_name(),"decision":dispatch.decision_text,"service":"ДПС","participants":2 if incident_secondary>=0 else 1}
	if incident_secondary>=0: entry.second_plate=String(cars[incident_secondary].plate)
	dispatch_log.append(entry)
	if dispatch_log.size()>20: dispatch_log.pop_front()
	incident_secondary=-1
	incident_secondary_marker.hide()
	incident_scene.hide()
	incident_roadwork.hide()
	cargo_scene.hide()
	cancel_navigation(false)
	dispatch.reset() # preserves serial; next incident is always distinct
	next_dispatch_at=clock+5.0
	return ticket

func finish_crew_ticket(ticket: Dictionary,result: String) -> void:
	# No finish_dispatch, no refresh of another case's objective and no player XP.
	var serial:=int(ticket.id)
	for entry in dispatch_log:
		if int(entry.id)==serial and entry.result=="Принят экипажем":
			entry.result=result
			break
	for id in [int(ticket.target),int(ticket.second)]:
		if id>=0 and id<cars.size() and cars[id].state=="incident":
			cars[id].state="drive"
			cars[id].speed=0.0
			cars[id].recheck_after=clock+12.0
	zone_events.finish_crash(serial)

func finish_dispatch(outcome: String) -> void:
	if not dispatch.active():
		return
	if outcome=="complete" and dispatch.kind==DispatchMission.LOST_CARGO and (dispatch.phase!="service" or dispatch.cargo_collected!=2):
		return
	if service_radio!=null and outcome not in ["handed_off","shift_end"]:
		var recorded: String={"complete":"Завершён","declined":"Отклонён","expired":"Предложение истекло"}.get(outcome,"Не выполнен")
		service_radio.record("police",recorded,dispatch.instructions(),"road:"+str(dispatch.serial))
	depart_response(dispatch.service_role())
	cancel_navigation(true)
	var c: Dictionary=cars[dispatch.target]
	var scenario: Dictionary=DispatchMission.CATALOG[dispatch.kind]
	var reward:=0
	var result_name: String=outcome
	var progress: Dictionary={}
	if outcome=="complete":
		var before_xp:=career.xp
		var before_rep:=career.reputation
		var before_rank:=career.rank_index
		var before_rewards:=career.pending_rewards
		var before_calls:=career.calls_done
		dispatch_done+=1
		reward=int(scenario["bonus"])
		dispatch_bonus+=reward
		career.register_event("dispatch_complete",reward)
		var profile_pay:=career.award_specialty("dispatch",dispatch.serial,dispatch.kind)
		if career.calls_done>before_calls:
			progress={"shift":career.shift_number,"xp":career.xp-before_xp,"rep":career.reputation-before_rep,
				"rank_before":before_rank,"rank_after":career.rank_index,"bonus":career.pending_rewards-before_rewards}
		score+=int(scenario["points"])
		result_name="Выполнен"
		if dispatch.kind in [2,3,DispatchMission.ROADWORKS,DispatchMission.LOST_CARGO]:
			c["state"]="drive"
			c["speed"]=0.0
			c["recheck_after"]=clock+20.0
		else:
			# Fast game service: abstract clearance after the fixed five-second report timer.
			impound_vehicle(c)
		notice="Вызов закрыт. "+dispatch_progress_text(progress,true) if not progress.is_empty() else "Вызов выполнен."
		if not progress.is_empty() and progress.rank_after>progress.rank_before:
			notice+=" Повышение: "+career.rank_name()+"."
		if profile_pay>0: notice+=" Профиль: +%d AZN к расчёту."%profile_pay
	else:
		c["state"]="drive"
		c["speed"]=0.0
		c["recheck_after"]=clock+12.0
		if outcome in ["timeout","cancelled","service_timeout"]:
			dispatch_failed+=1
			career.register_event("dispatch_failed")
			score-=5
			result_name="Не выполнен"
			notice="Вызов завершён без результата: -5."
		elif outcome=="handed_off":
			result_name="Передан экипажу"
			notice="Подъехавший экипаж принял вызов. Без выплаты и штрафа игроку."
		elif outcome=="shift_end":
			result_name="Смена завершена"
			notice="Незавершённый вызов снят без штрафа."
		else:
			result_name="Отклонён"
			notice="Диспетчер: вызов передан другой смене."
	dispatch_log.append({"id":dispatch.serial,"kind_id":dispatch.kind,"type":scenario["name"],"plate":String(c["plate"]),"result":result_name,"bonus":reward,"seconds":roundi(dispatch.elapsed),"errors":dispatch.errors})
	if not progress.is_empty(): dispatch_log.back()["progress"]=progress
	if dispatch.kind==DispatchMission.LOST_CARGO: dispatch_log.back()["cargo_collected"]=dispatch.cargo_collected
	dispatch_log.back()["decision"]=dispatch.decision_text
	dispatch_log.back()["priority"]=dispatch.priority_name()
	dispatch_log.back()["service"]=response_name(dispatch.service_role())
	dispatch_log.back()["participants"]=2 if incident_secondary>=0 else 1
	if incident_secondary>=0:
		var other: Dictionary=cars[incident_secondary]
		dispatch_log.back()["second_plate"]=String(other["plate"])
		if outcome=="complete":
			impound_vehicle(other)
		else:
			other["state"]="drive"
			other["speed"]=0.0
			other["recheck_after"]=clock+12.0
	zone_events.finish_crash(dispatch.serial)
	incident_secondary=-1
	incident_secondary_marker.visible=false
	incident_roadwork.visible=false
	cargo_scene.hide()
	if dispatch_log.size()>20:
		dispatch_log.pop_front()
	dispatch.reset()
	incident_scene.visible=false
	next_dispatch_at=clock+5.0
	if not test_mode and not preview_mode:
		save_profile()
	update_hud()

func update_dispatch(dt: float) -> void:
	update_radio_jobs()
	update_autonomous_patrol()
	if not test_mode and not preview_mode and career.can_accept() and clock>=radio_next_at:
		radio_next_at=clock+25.0
		if not dispatch_available() and radio_pending.size()<3:
			radio_pending.append(2)
	if dispatch.active():
		incident_hazard.visible=fmod(clock,0.9)<0.45
		var role:=dispatch.service_role()
		if dispatch.phase=="service" and not role.is_empty():
			update_tow_service(dt)
		else:
			var result:=dispatch.tick(dt)
			if result!="":
				finish_dispatch(result)
			elif dispatch.phase!="offered" and role in ["ambulance","fire"] and (response_id<0 or response_role=="return"):
				response_retry-=dt
				if response_retry<=0.0:
					response_retry=2.0
					spawn_response(role,dispatch.target)
	elif not test_mode and not preview_mode and clock>=next_dispatch_at and dispatch_available():
		offer_dispatch()

func update_dispatch_hud() -> void:
	dispatch_action_button.visible=false
	dispatch_cancel_button.visible=false
	var screen:=overlay.size
	place_control(dispatch_cancel_button,Rect2(screen.x-401,screen.y-297,133,58))
	for b in dispatch_report_buttons:
		b.visible=false
	overlay.incident_visible=personal_dispatch_active()
	if not overlay.incident_visible:
		return
	var c:=cars[dispatch.target]
	var n:=c["node"] as Node3D
	var item:=dispatch.cargo_index()
	var waypoint:=cargo_items[item].global_position if item>=0 else n.position
	overlay.incident_pos=Vector2(waypoint.x,waypoint.z)
	if personal_dispatch_active():
		target_button.visible=false
		stop_button.visible=false
		doc_button.visible=false
		history_button.visible=false
	var distance:=officer.position.distance_to(n.position)
	status.text="Вызов %03d | %s | %.0f сек."%[dispatch.serial,dispatch.incident_title(),dispatch.remaining]
	var participants: String=" · 2 автомобиля" if incident_secondary>=0 else ""
	evidence.text="До места %.0f м  |  %s%s\n%s"%[distance,c["plate"],participants,dispatch.instructions()]
	dispatch_cancel_button.visible=dispatch.phase!="service"
	dispatch_cancel_button.text="Отмена"
	dispatch_action_button.visible=dispatch.phase!="decision"
	dispatch_action_button.text=dispatch.action_text()
	dispatch_action_button.disabled=dispatch.phase=="service" or not near_incident()
	if dispatch.phase=="decision":
		place_control(dispatch_cancel_button,Rect2(screen.x-147,screen.y-87,130,58))
		var options:=dispatch.decision_options()
		for i in range(options.size()):
			var b:=dispatch_report_buttons[i]
			b.visible=true
			b.disabled=not near_incident()
			b.text=String(options[i])
			b.add_theme_font_size_override("font_size",19)
			place_control(b,Rect2(screen.x-490,screen.y-350+float(i)*64.0,474,56))

func dispatch_progress_text(progress: Dictionary,pending:=false) -> String:
	return "+%d XP · реп. +%d · %d AZN %s"%[int(progress.get("xp",0)),int(progress.get("rep",0)),int(progress.get("bonus",0)),
		"к расчёту" if pending else "бонус смены"]

func latest_dispatch_progress() -> String:
	for i in range(dispatch_log.size()-1,-1,-1):
		var row: Dictionary=dispatch_log[i]
		var progress: Variant=row.get("progress")
		if row.get("result")!="Выполнен" or not progress is Dictionary: continue
		var before:=clampi(int(progress.get("rank_before",0)),0,CareerState.RANKS.size()-1)
		var after:=clampi(int(progress.get("rank_after",0)),0,CareerState.RANKS.size()-1)
		var rank: String=String(CareerState.RANKS[after].name)
		return "Вызов №%03d, смена %d: %s%s"%[int(row["id"]),int(progress.get("shift",0)),dispatch_progress_text(progress),
			(" · Повышение: "+rank) if after>before else ""]
	return ""

func refresh_dispatch_history() -> void:
	tablet_title.text="ЖУРНАЛ ВЫЗОВОВ · ДИСПЕТЧЕР"
	var lines: Array[String]=[]
	for i in range(dispatch_log.size()-1,maxi(-1,dispatch_log.size()-6),-1):
		var row: Dictionary=dispatch_log[i]
		lines.append("№%03d | %s | %s | %s | +%d AZN | Ошибки: %d"%[row["id"],row["type"],row["plate"],row["result"],row["bonus"],int(row.get("errors",0))])
		if i==dispatch_log.size()-1 and not String(row.get("decision","")).is_empty():
			lines.append("Решение: "+String(row["decision"]))
	var last:=latest_dispatch_progress()
	if not last.is_empty(): lines.push_front(last)
	tablet_result.text="\n".join(lines) if not lines.is_empty() else "Вызовов пока нет."
	tablet_sum.text="Выполнено: %d  |  Не выполнено: %d  |  Бонусы: %d AZN (игровые)"%[dispatch_done,dispatch_failed,dispatch_bonus]

func dispatch_smoke() -> int:
	var probe:=DispatchMission.new()
	assert(probe.begin(1,0) and not probe.begin(2,1))
	assert(probe.tick(25.0)=="expired")
	probe.reset()
	assert(probe.begin(1,1) and probe.act(false))
	assert(not probe.act(false) and probe.phase=="enroute")
	assert(probe.act(true) and probe.phase=="secure")
	assert(probe.act(true) and probe.phase=="survey")
	assert(probe.act(true) and probe.phase=="decision")
	assert(probe.decision_options().size()==1)
	assert(probe.decide(1,true)=="" and probe.errors==0)
	assert(probe.decide(0,false)=="" and probe.phase=="decision")
	assert(probe.decide(probe.expected_decision(),true)=="accepted")
	assert(probe.tick(4.0)=="" and probe.tick(1.0)=="complete")
	probe.reset()
	assert(probe.begin(2,2) and probe.act(false) and probe.tick(180.0)=="timeout")
	var started:=false
	for i in range(80):
		if offer_dispatch(0):
			started=true
			break
		advance_traffic(0.1)
	assert(started and dispatch.active() and incident_damage.visible)
	var c: Dictionary=cars[dispatch.target]
	var n:=c["node"] as Node3D
	var position_before:=n.position
	var edge_before: int=c["edge"]
	var progress_before: float=c["s"]
	assert(c["state"]=="incident" and not c["turning"])
	for i in range(20):
		advance_traffic(0.05)
		assert(n.position==position_before and c["edge"]==edge_before and c["s"]==progress_before and c["speed"]==0.0)
	# An offered call is not yet a personal assignment. Accept before testing the stop lock.
	dispatch_action()
	assert(dispatch.phase=="enroute")
	request_stop()
	assert(stopped_car==-1)
	dispatch_action()
	assert(dispatch.phase=="enroute")
	officer.position=n.position+Vector3(2.0,0.16,0)
	dispatch_action()
	assert(dispatch.phase=="secure")
	dispatch_action()
	assert(dispatch.phase=="survey" and incident_cones.visible)
	dispatch_action()
	assert(dispatch.phase=="decision" and dispatch.participant_count()==1)
	assert(dispatch_report_buttons[0].text.contains("1 авто") and not dispatch_report_buttons[1].visible)
	var prior_bonus:=dispatch_bonus
	var fixture:=isolate_service_fixture(dispatch.target)
	var prior_done:=dispatch_done
	var prior_fines:=fine_total
	report_dispatch(1)
	assert(dispatch.phase=="decision" and dispatch.errors==0 and dispatch_bonus==prior_bonus)
	report_dispatch(dispatch.expected_decision())
	assert(dispatch.phase=="service" and response_id>=0)
	assert(is_equal_approx(dispatch.remaining,5.0) and dispatch_bonus==prior_bonus)
	for k in range(99):
		advance_traffic(0.05)
	assert(dispatch.active() and dispatch_bonus==prior_bonus)
	advance_traffic(0.05)
	assert(not dispatch.active())
	restore_service_fixture(fixture)
	assert(not dispatch.active() and dispatch_done==prior_done+1 and dispatch_bonus==prior_bonus+100 and fine_total==prior_fines)
	assert(c["state"]=="impounded" and not n.visible and not incident_scene.visible)
	assert(dispatch_log.back()["result"]=="Выполнен")
	update_dispatch(1.0)
	assert(dispatch_bonus==prior_bonus+100)
	show_history()
	assert(history_open)
	dispatch_history_view=true
	refresh_tablet()
	assert(tablet_result.text.contains("ДТП") and tablet_sum.text.contains("100 AZN"))
	close_tablet()
	print("DISPATCH_SMOKE_OK completed=",dispatch_done," bonus=",dispatch_bonus," history=",dispatch_log.size())
	return 51

func tablet_smoke() -> int:
	catalog_filter=0
	assert(Rulebook.CATALOG.size()==20 and catalog_pages()==4)
	var checked_ids: Dictionary={}
	for rule in Rulebook.CATALOG:
		assert(not checked_ids.has(rule["id"]) and int(rule["amount"])>0)
		checked_ids[rule["id"]]=true
	var probe: Dictionary={"license":false,"suspended":true,"license_expired":true,"wrong_category":true}
	var ids:=Rulebook.actual(probe)
	assert(ids.size()==1 and ids.has("suspended"))
	probe["suspended"]=false
	assert(Rulebook.actual(probe)==["license"])
	probe["license"]=true
	assert(Rulebook.actual(probe)==["license_expired"])
	probe["license_expired"]=false
	assert(Rulebook.actual(probe)==["wrong_category"])
	var index:=-1
	for i in range(cars.size()):
		if cars[i]["state"]=="drive":
			index=i
			break
	assert(index>=0)
	var c: Dictionary=cars[index]
	var clean: Dictionary={"license":true,"insurance":true,"registration":true,"inspection":true,"belt":true,"phone":false,"lights":true,"alcohol":false,"red_light":false,"refusal":false,"wanted":false,"stolen":false,"suspended":false,"license_expired":false,"wrong_category":false,"plate_unreadable":true,"tires_worn":false,"tint_illegal":false,"kit_missing":false,"brake_fault":true,"overload":false,"peak":48.0,"old_debt":80}
	c.merge(clean,true)
	debts.balances[str(driver_key(c))]=80
	park_target(index)
	officer.position=(c["node"] as Node3D).position+Vector3(2,0.16,0)
	inspect_documents()
	assert(tablet_tab==0 and not examined)
	set_tablet_tab(1)
	assert(not tablet_result.text.contains("80 AZN"))
	run_check(4)
	assert(tablet_result.text.contains("80 AZN") and checked_groups.has(4))
	set_tablet_tab(3)
	assert(tablet_result.text.contains("80 AZN"))
	set_tablet_tab(2)
	assert(catalog_filter==1 and discovered_indices().is_empty() and catalog_select_button.disabled)
	catalog_filter=0
	refresh_tablet()
	assert(charge_buttons[0].visible and charge_buttons[5].visible and not charge_buttons[6].visible)
	assert(catalog_filter_buttons[0].visible and catalog_filter_buttons[1].visible and catalog_filter_buttons[2].visible)
	change_catalog_page(1)
	assert(not charge_buttons[5].visible and charge_buttons[6].visible and charge_buttons[11].visible)
	change_catalog_page(1)
	assert(charge_buttons[14].visible and not charge_buttons[19].visible)
	assert(charge_buttons[14].disabled)
	toggle_charge(14)
	assert(charges.is_empty())
	run_check(2)
	catalog_filter=1
	catalog_page=0
	refresh_tablet()
	assert(discovered_indices()==[14,18] and charge_buttons[14].visible and charge_buttons[18].visible and not charge_buttons[0].visible)
	assert(not charge_buttons[14].get_global_rect().intersects(charge_buttons[18].get_global_rect()))
	assert(not charge_buttons[14].get_global_rect().intersects(tablet_side_panel.get_global_rect()))
	select_discovered()
	assert(charges.size()==2)
	assert(tablet_case_summary.text.contains("Нечитаемый номер"))
	set_catalog_filter(2)
	assert(charge_buttons[14].visible and charge_buttons[18].visible)
	toggle_charge(14)
	assert(not charges.has("plate_unreadable"))
	toggle_charge(14)
	# Clear, then restore confirmed selection using the right-hand case panel.
	clear_catalog_selection()
	assert(charges.is_empty() and catalog_clear_button.disabled)
	set_catalog_filter(1)
	select_discovered()
	set_catalog_filter(0)
	catalog_page=2
	refresh_tablet()
	assert(charges.has("plate_unreadable") and charges.has("brake_fault"))
	assert(tablet_sum.text.contains("140 AZN"))
	change_catalog_page(-1)
	assert(charges.size()==2)
	for group in [0,1,3]:
		run_check(group)
	assert(examined and not tablet_issue.disabled)
	var before:=fine_total
	conclude(true)
	assert(fine_total==before+140 and protocols.back()["correct"])
	print("TABLET_LAYOUT_SMOKE_OK explicit_filters=true side_summary=true cards_separated=true clear_selection=true")
	print("FIELD_TABLET_SMOKE_OK discovered_filter=true selected_filter=true batch_selection=true")
	print("TABLET_SMOKE_OK categories=",Rulebook.CATALOG.size()," pages=",catalog_pages()," selected_total=140 prior_debt=80")
	return 45

func police_operations_smoke() -> int:
	assert(not driving and not pursuit.active() and not dispatch.active() and stopped_car<0)
	var old_pos:=officer.position
	var old_selected:=selected
	var old_notice:=notice
	var old_score:=score
	var old_cases:=cases
	var old_states: Array[String]=[]
	for c in cars:
		old_states.append(String(c["state"]))
		c["state"]="impounded"
	var saved: Array[Dictionary]=[]
	var saved_positions: Array[Vector3]=[]
	officer.position=Vector3(5,0.16,-30)
	for i in range(4):
		var c: Dictionary=cars[i]
		saved.append(c.duplicate(true))
		var n:=c["node"] as Node3D
		saved_positions.append(n.position)
		n.position=officer.position+Vector3(0,-0.08,-float(4+i*4))
		c["state"]="drive"
		c["recheck_after"]=0.0
		c["peak"]=48.0
		c["red_light"]=false
	cars[0]["license"]=false
	cars[1]["peak"]=68.0
	cars[2]["red_light"]=true
	cars[3]["recheck_after"]=clock+20.0
	assert(target_candidates()==[0,1,2])
	assert(target_candidates(true)==[1,2])
	selected=-1
	pick_target()
	assert(selected==0)
	pick_target()
	assert(selected==1)
	scan_radar()
	assert(selected==2 and notice.contains("красный"))
	scan_radar()
	assert(selected==1 and notice.contains("68"))
	assert(score==old_score and cases==old_cases and stopped_car<0)
	for i in range(4):
		var n:=cars[i]["node"] as Node3D
		cars[i]=saved[i]
		n.position=saved_positions[i]
	for i in range(cars.size()):
		cars[i]["state"]=old_states[i]
	officer.position=old_pos
	selected=old_selected
	notice=old_notice
	show_history()
	assert(protocol_view_active() and protocol_row_buttons[0].visible)
	assert(tablet_result.text.contains("140 AZN"))
	assert(tablet_result.text.contains("Нечитаемый номер"))
	if protocols.size()>1:
		select_protocol_slot(1)
		assert(protocol_selected==protocols.size()-2)
		assert(tablet_result.text.contains("ПРОТОКОЛ №%d"%int(protocols[protocol_selected]["number"])))
	var legacy: Dictionary={"number":99,"plate":"TEST","amount":50,"correct":true,"charges":["insurance"]}
	assert(protocol_detail(legacy).contains("Нет страховки"))
	assert(not protocol_row_buttons[0].get_global_rect().intersects(tablet_result.get_global_rect()))
	close_tablet()
	print("POLICE_OPERATIONS_SMOKE_OK cycle=true observed_only=true journal=true legacy_profile=true")
	return 13

func no_open_cases() -> bool:
	return not social_dispatch.occupied() and base_case_clear()

func base_case_clear() -> bool:
	return stopped_car<0 and citizen_target<0 and not pursuit.active() and not personal_dispatch_active() and not custody.active() and roads.manual_node<0

func settle_career_if_ready() -> bool:
	var row:=career.settle(no_open_cases() and crew_radio_jobs.is_empty() and not service_radio.active())
	if row.is_empty():
		return false
	selected=-1
	notice="Смена завершена. Начислено %d AZN. Откройте «Карьера»."%int(row["total"])
	if not test_mode and not preview_mode:
		save_profile()
	update_hud()
	return true

func update_career(dt: float) -> void:
	career.tick(dt)
	settle_career_if_ready()
	career_autosave+=dt
	if career_autosave>=15.0:
		career_autosave=0.0
		save_profile()

func show_career() -> void:
	people_history_view=false
	if profession!="police" or profession_select.visible: return
	custody_history_view=false
	if driving or not no_open_cases():
		return
	debt_history_view=false
	garage_view=false
	ranks_view=false
	career_finance_view=false
	career_extra_view=""
	career_view=true
	dispatch_history_view=false
	history_open=true
	tablet_open=false
	clear_touches()
	update_hud()

func start_career_shift() -> void:
	if profession!="police" or profession_select.visible: return
	if taxi.active() or (not test_mode and not preview_mode and not employment.at(self,"police")): return
	if not no_open_cases() or not career.start_shift():
		return
	if not test_mode and not preview_mode:
		sync_citizen_roles()
	next_dispatch_at=clock+5.0
	foot_objective.vehicle_intro_until=clock+22.0
	notice="Смена %d начата. Удачного патрулирования."%career.shift_number
	if not test_mode and not preview_mode:
		save_profile()
	close_tablet()

func refresh_career() -> void:
	career_awards_button.visible=true
	career_specialty_button.visible=true
	career_awards_button.text="Личное дело" if career_extra_view=="awards" else "Награды"
	career_specialty_button.text="Личное дело" if career_extra_view=="specialty" else "Специализация"
	career_finance_button.visible=true
	career_finance_button.text="Личное дело" if career_finance_view else "Финансы"
	career_ranks_button.visible=true
	career_ranks_button.text="Личное дело" if ranks_view else "Все звания"
	if career_extra_view=="awards":
		refresh_awards_view()
		return
	if career_extra_view=="specialty":
		refresh_specialty_view()
		return
	if career_finance_view:
		refresh_finance_view()
		return
	if ranks_view:
		refresh_rank_list()
		return
	tablet_title.text="ЛИЧНОЕ ДЕЛО · %s"%career.rank_name()
	var left:=maxi(0,ceili(CareerState.SHIFT_SECONDS-career.elapsed))
	var shift_state: String="Завершена" if not career.active else ("Завершите текущий вызов / проверку" if career.due() else "Осталось %02d:%02d"%[left/60,left%60])
	var latest:=latest_dispatch_progress()
	var lines: Array[String]=[
		"Смена №%d · %s · Завершено смен: %d"%[career.shift_number,shift_state,career.shifts_completed],
		"Опыт: %d XP · Репутация: %d/100 · Личный баланс: %d AZN"%[career.xp,career.reputation,career.balance],
		"Следующее повышение: "+career.next_rank_text(),
		latest if not latest.is_empty() else "Оклад по новому званию действует с новой смены.",
		"Верные решения: %d · Вызовы: %d · Погони: %d · Ошибки: %d"%[career.correct_cases,career.calls_done,career.chases_done,career.mistakes],
		"Оклад: %d · Премия: %d · Бонусы вызовов: %d AZN"%[career.shift_salary,career.quality_bonus(),career.pending_rewards],
		"Задание смены: "+career.objective_text(),
		"Направление: %s → %s · Надбавка %d AZN"%[CareerState.SPECIALTIES[career.shift_specialty]["name"],CareerState.SPECIALTIES[career.specialty]["name"],career.shift_allowance]
	]
	if career.active and career.shift_specialty>0: lines.append(career.specialty_progress_text())
	if not career.statements.is_empty():
		var last: Dictionary=career.statements.back()
		lines.append("Итог смены %d: %d вызовов · бонусы %d AZN · выплата %d AZN"%[last["shift"],int(last.get("calls",0)),int(last.get("rewards",0)),last["total"]])
	lines.append("Штрафы не являются личным доходом. Все суммы игровые.")
	tablet_result.text="\n".join(lines)
	tablet_sum.text=("К выплате после смены: %d AZN"%career.projected_pay()) if career.active else ("Баланс: %d AZN · Начните новую смену"%career.balance)
	career_start_button.visible=not career.active
	career_start_button.text="Начать смену"
	career_start_button.disabled=not no_open_cases() or (not test_mode and not preview_mode and not employment.at(self,"police"))

func career_smoke() -> int:
	var probe:=CareerState.new()
	assert(probe.active and probe.rank_name()=="Стажёр" and probe.balance==0)
	for i in range(10):
		probe.register_event("case_correct",10)
	assert(probe.xp==100 and probe.rank_index==1 and probe.shift_salary==80)
	probe.register_event("dispatch_complete",100)
	probe.register_event("case_wrong")
	assert(probe.quality_bonus()==42 and probe.projected_pay()==222)
	probe.tick(479.0)
	assert(probe.settle(true).is_empty())
	probe.tick(1.0)
	assert(not probe.can_accept() and probe.settle(false).is_empty())
	var result:=probe.settle(true)
	assert(result["total"]==222 and probe.balance==222 and probe.shifts_completed==1)
	assert(probe.settle(true).is_empty() and probe.balance==222)
	var restored:=CareerState.new()
	restored.restore(probe.serialize())
	assert(restored.balance==222 and not restored.active and restored.statements.size()==1)
	assert(restored.start_shift() and restored.shift_salary==100 and restored.pending_rewards==0 and restored.correct_cases==0)
	assert(not restored.start_shift())
	restored.register_event("case_wrong")
	assert(restored.quality_bonus()==0)
	var prior_fines:=fine_total
	var before_wallet:=career.balance
	career.tick(CareerState.SHIFT_SECONDS)
	assert(settle_career_if_ready())
	assert(not career.active and career.balance>before_wallet and fine_total==prior_fines)
	var paid:=career.balance
	assert(not settle_career_if_ready() and career.balance==paid)
	assert(not dispatch_available())
	show_career()
	assert(history_open and career_view and career_start_button.visible and tablet_result.text.contains("Личный баланс"))
	start_career_shift()
	assert(career.active and not history_open and career.balance==paid)
	print("CAREER_SMOKE_OK ranks=",CareerState.RANKS.size()," payout=",paid," shift=",career.shift_number)
	return 19

func cycle_drive_mode() -> void:
	if not driving:
		return
	drive_mode=posmod(drive_mode+1,DRIVE_MODES.size())
	clear_touches()
	if not test_mode and not preview_mode:
		save_profile()
	update_hud()

# Project the station entrance onto the closest directed lane once at startup.
func station_route_target(graph: RoadNetwork,building: Node3D) -> Dictionary:
	var best:=INF
	var destination: Dictionary={}
	for edge in graph.edges:
		var start: Vector3=edge["start"]
		var forward:=graph.direction_vector(int(edge["dir"]))
		var offset:=clampf((STATION_POINT-start).dot(forward),4.0,float(edge["length"])-4.0)
		var point:=start+forward*offset
		var distance:=point.distance_to(STATION_POINT)
		if distance<best:
			best=distance
			destination={"node":building,"turning":false,"edge":int(edge["id"]),"s":offset,"stop_position":point}
	return destination

func navigation_goal() -> Dictionary:
	if taxi.allowed(self): return taxi.cached_goal
	if social_dispatch.active() and not custody.active() and not pursuit.active(): return social_dispatch.goal()
	if pursuit.active():
		return cars[pursuit.target]
	if dispatch.phase=="enroute":
		return cars[dispatch.target]
	if custody.stage()=="onboard" and (navigation.active or patrol_car.position.distance_to(STATION_POINT)>17.0):
		return station_destination
	return {}

func toggle_navigation() -> void:
	if navigation.active:
		cancel_navigation(true)
		notice="Автопилот выключен."
		update_hud()
		return
	if not driving or navigation_goal().is_empty():
		notice="Примите вызов или выберите цель для автопилота."
		update_hud()
		return
	if fuel_stops.block_drive(true):
		update_hud()
		return
	if dash.parked or dash.gear!="D":
		notice="Для автопилота выберите D и снимите ручник."
		update_hud()
		return
	if not navigation.start(roads,patrol_car):
		notice="Сбавьте скорость до 9 км/ч и направьте машину вдоль полосы."
		update_hud()
		return
	clear_touches()
	if pursuit.active():
		patrol_car.set_siren(true,not test_mode and not preview_mode)
	notice="Автопилот включён. Любая педаль или поворот вернёт ручное управление."
	update_hud()

func cancel_navigation(brake: bool) -> void:
	if navigation.active:
		navigation.stop(roads,patrol_car,brake)

func apply_drive_controls(throttle: float,steer: float,brake: bool,dt: float) -> void:
	if fuel_stops.block_drive(navigation.active or absf(throttle)>0.08): return
	if navigation.active and (absf(throttle)>0.08 or absf(steer)>0.08 or brake):
		cancel_navigation(false)
		notice="Ручное управление."
	if navigation.active:
		var goal:=navigation_goal()
		if goal.is_empty():
			cancel_navigation(true)
			return
		var previous:=patrol_car.rotation.y
		var fuel_prev: Vector3=patrol_car.position
		var result:=navigation.tick(dt,clock,roads,patrol_car,cars,population,goal,pursuit.active())
		fuel_stops.motion(fuel_prev,0.6)
		yaw=wrapf(yaw+wrapf(patrol_car.rotation.y-previous,-PI,PI),-PI,PI)
		officer.position=patrol_car.position
		officer.rotation.y=patrol_car.rotation.y
		if result=="arrived":
			notice="На месте. Выполните действие, указанное на кнопке." if taxi.allowed(self) else "Участок рядом. Выйдите и подойдите к синей метке." if goal.has("stop_position") else "На месте вызова. Выйдите из машины и нажмите «На месте»."
			update_hud()
		return
	drive_step(throttle,steer,brake,dt)

func refresh_driving_assist() -> void:
	drive_mode_button.visible=driving
	drive_mode_button.text="Упр.: "+String(DRIVE_MODES[drive_mode])
	steer_left_button.visible=driving and drive_mode==1
	steer_right_button.visible=steer_left_button.visible
	auto_button.visible=driving and (navigation.active or not navigation_goal().is_empty())
	auto_button.text="Авто: ВКЛ" if navigation.active else ("Авто до участка" if custody.stage()=="onboard" else "Автопилот")
	auto_label.visible=auto_button.visible
	if navigation.active:
		if navigation.state=="wait":
			auto_label.text=navigation.wait_message(roads,clock,patrol_car,cars,population)
		else:
			auto_label.text={"align":"Выравнивание по полосе","drive":"По маршруту","turn":"Проезд перекрёстка"}.get(navigation.state,"Автопилот")
	else:
		auto_label.text="До цели автоматически. Для включения сбавьте скорость."
	overlay.drive_mode=drive_mode
	overlay.route_points=navigation.route_points(roads,patrol_car)
	if navigation.active and custody.stage()=="onboard" and overlay.route_points.size()>1 and (navigation.edge==station_destination["edge"] or not navigation.route.is_empty()):
		var stop: Vector3=station_destination["stop_position"]
		overlay.route_points[-1]=Vector2(stop.x,stop.z)

func navigation_smoke() -> int:
	var checks:=0
	var graph:=RoadNetwork.new()
	graph.prepare()
	for a in range(graph.edges.size()):
		for b in range(graph.edges.size()):
			var path:=NavigationAssist.lane_route(graph,a,b,a==b)
			assert(not path.is_empty() and path.back()==b)
			var prev:=a
			for n in path:
				assert(graph.choices(prev).has(n))
				prev=n
				checks+=1
			checks+=1
	var v:=PatrolVehicle.new()
	add_child(v)
	var start_pose:=graph.edge_pose(0,16.0)
	v.position=(start_pose["position"] as Vector3)+graph.right_vector(int(graph.edges[0]["dir"]))*1.2+Vector3(0,0.08,0)
	v.rotation.y=float(start_pose["yaw"])
	var other:=Node3D.new()
	add_child(other)
	var target_pose:=graph.edge_pose(12,33.0)
	other.position=(target_pose["position"] as Vector3)+Vector3(0,0.08,0)
	other.rotation.y=float(target_pose["yaw"])
	var target: Dictionary={"node":other,"state":"incident","turning":false,"edge":12,"next_edge":-1,"s":33.0}
	var sample: Array[Dictionary]=[target]
	var walkers:=PedestrianPopulation.new()
	var assist:=NavigationAssist.new()
	assert(assist.start(graph,v))
	var outcome:=""
	var total_distance:=0.0
	for k in range(4800):
		var before:=v.position
		outcome=assist.tick(0.05,float(k)*0.05,graph,v,sample,walkers,target,false)
		assert(v.position.distance_to(before)<=0.95 and v.road_clear(v.position,v.rotation.y))
		assert(not v.overlaps(v.position,v.rotation.y,other))
		total_distance+=v.position.distance_to(before)
		checks+=2
		if outcome=="arrived":
			break
	assert(outcome=="arrived" and not assist.active and graph.owners.is_empty() and total_distance>20.0)
	assert(v.position.distance_to(other.position)<=7.6 and v.speed==0.0)
	var start2:=graph.edge_pose(0,8.0)
	v.position=(start2["position"] as Vector3)+Vector3(0,0.08,0)
	v.rotation.y=float(start2["yaw"])
	target["edge"]=0
	target["s"]=23.0
	target["state"]="drive"
	var mission:=PursuitSession.new()
	mission.start(0)
	assert(assist.start(graph,v))
	var chase_result:=""
	for k in range(220):
		target["s"]=23.0+float(k)*0.075
		var target_frame:=graph.edge_pose(0,float(target["s"]))
		other.position=(target_frame["position"] as Vector3)+Vector3(0,0.08,0)
		other.rotation.y=float(target_frame["yaw"])
		assist.tick(0.05,float(k)*0.05,graph,v,sample,walkers,target,true)
		chase_result=mission.tick(0.05,v.position.distance_to(other.position),true,true)
		assert(not v.overlaps(v.position,v.rotation.y,other))
		checks+=1
		if chase_result=="surrender":
			break
	assert(chase_result=="surrender")
	assist.stop(graph,v,true)
	assert(not assist.active and graph.owners.is_empty())
	v.queue_free()
	other.queue_free()
	var prior_driving:=driving
	driving=true
	drive_mode=1
	update_hud()
	var left_pos:=steer_left_button.get_global_rect().get_center()
	touch_begin(95,left_pos)
	assert(bool(held.get("steer_left",false)))
	touch_end(95,left_pos,true)
	assert(not bool(held.get("steer_left",false)))
	drive_mode=2
	update_hud()
	touch_begin(96,joy_center+Vector2(0,-JOY_RADIUS))
	touch_move(96,joy_center+Vector2(JOY_RADIUS,0))
	assert(joy_vector.x>0.8 and joy_vector.y==0.0)
	touch_end(96,joy_center)
	assert(joy_vector==Vector2.ZERO and joy_id==NO_TOUCH)
	drive_mode=0
	driving=prior_driving
	update_hud()
	print("NAVIGATION_SMOKE_OK route_pairs=",graph.edges.size()*graph.edges.size()," dispatch_arrived=",outcome," chase=",chase_result," distance=",roundi(total_distance))
	return checks+10

func build_station() -> void:
	station_root=Node3D.new()
	station_root.name="PoliceStation"
	add_child(station_root)
	station_root.position=Vector3(21,0,-21)
	var wall:=art.material(Color("#e2e6e5"),0.82)
	var blue:=art.material(Color("#254968"),0.68)
	var glass:=art.material(Color("#395c70"),0.25,0.12)
	var steel:=art.material(Color("#697984"),0.66)
	art.cube(station_root,Vector3(0,0.07,0),Vector3(20,0.14,19),art.stone_mat)
	art.cube(station_root,Vector3(2.0,2.6,-2.5),Vector3(13,5.2,12),wall)
	art.cube(station_root,Vector3(2.0,5.28,-2.5),Vector3(13.6,0.22,12.6),blue)
	art.cube(station_root,Vector3(-4.58,4.28,-2.5),Vector3(0.17,0.68,11.7),blue)
	for z in [-6.5,-3.8,1.2]:
		art.cube(station_root,Vector3(-4.6,2.75,z),Vector3(0.18,1.65,2.0),glass)
		art.cube(station_root,Vector3(-4.72,2.75,z),Vector3(0.04,1.7,0.08),steel)
	art.cube(station_root,Vector3(-4.65,1.15,-1.0),Vector3(0.22,2.2,1.8),glass)
	art.cube(station_root,Vector3(-6.3,2.55,-1.0),Vector3(3.6,0.20,3.0),blue)
	for z in [-2.3,0.3]:
		art.cube(station_root,Vector3(-7.9,1.2,z),Vector3(0.16,2.4,0.16),steel)
	# Two enclosed service bays on the same lot; doors are decorative.
	art.cube(station_root,Vector3(2.3,1.8,6.2),Vector3(13.0,3.6,5.4),wall)
	art.cube(station_root,Vector3(2.3,3.72,6.2),Vector3(13.6,0.24,5.8),blue)
	art.cube(station_root,Vector3(-4.26,1.44,6.2),Vector3(0.14,2.8,4.3),steel)
	for n in range(7):
		art.cube(station_root,Vector3(-4.38,0.45+float(n)*0.36,6.2),Vector3(0.045,0.055,4.15),blue)
	for z in [-8.2,3.6,8.5]:
		art.cube(station_root,Vector3(-7.7,0.17,z),Vector3(4.0,0.025,0.09),wall)
	var sign:=Label3D.new()
	sign.text="ДПС  |  POLICE"
	sign.font_size=82
	sign.pixel_size=0.009
	sign.modulate=Color("#f2f6f7")
	sign.position=Vector3(-4.72,4.28,-2.5)
	sign.rotation.y=-PI*0.5
	station_root.add_child(sign)
	var garage_sign:=Label3D.new()
	garage_sign.text="ГАРАЖ"
	garage_sign.font_size=50
	garage_sign.pixel_size=0.009
	garage_sign.position=Vector3(-4.43,3.27,6.2)
	garage_sign.rotation.y=-PI*0.5
	garage_sign.modulate=Color("#24445e")
	station_root.add_child(garage_sign)
	var marker:=Label3D.new()
	marker.text="УЧАСТОК"
	marker.position=Vector3(-11.6,2.7,0)
	marker.font_size=42
	marker.pixel_size=0.008
	marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	marker.modulate=Color("#a2dbff")
	station_root.add_child(marker)

func career_economy_smoke() -> int:
	var probe:=CareerState.new()
	assert(probe.objective_kind==0 and probe.objective_bonus()==0)
	for i in range(4):
		probe.register_event("case_correct",10)
	assert(probe.objective_bonus()==60 and probe.projected_pay()==156)
	probe.tick(CareerState.SHIFT_SECONDS)
	assert(probe.settle(false).is_empty() and probe.wallet_history.is_empty())
	var paid:=probe.settle(true)
	assert(paid["objective"]==60 and paid["total"]==156 and probe.balance==156)
	assert(probe.wallet_history.size()==1 and probe.wallet_history[0]["amount"]==156)
	assert(probe.settle(true).is_empty() and probe.wallet_history.size()==1)
	assert(not probe.spend(157,"Too expensive") and not probe.spend(0,"Invalid"))
	var fleet_probe:=FleetState.new()
	assert(fleet_probe.purchase(1,probe) and probe.balance==36)
	assert(not fleet_probe.purchase(1,probe) and probe.wallet_history.size()==2)
	assert(probe.wallet_history.back()["amount"]==-120 and probe.wallet_history.back()["balance"]==36)
	var restored:=CareerState.new()
	restored.restore(probe.serialize())
	assert(restored.balance==36 and restored.wallet_history.size()==2 and not restored.active)
	assert(restored.settle(true).is_empty())
	assert(restored.start_shift() and restored.objective_kind==1 and restored.objective_bonus()==0)
	restored.register_event("dispatch_complete",70)
	restored.register_event("dispatch_complete",100)
	assert(restored.objective_bonus()==90)
	restored.register_event("case_wrong")
	restored.register_event("case_wrong")
	assert(restored.objective_bonus()==0)
	var legacy:=CareerState.new()
	legacy.restore({"rank_schema":2,"balance":435,"xp":200,"rank_index":1,"reputation":65,"active":true,"elapsed":100.0,"shift_salary":100})
	assert(legacy.balance==435 and legacy.objective_kind==-1 and legacy.wallet_history.is_empty())
	assert(legacy.elapsed==100.0 and legacy.projected_pay()==100 and legacy.rank_index==1)
	show_career()
	toggle_finance_view()
	assert(career_finance_view and tablet_title.text.contains("ЛИЧНЫЕ ФИНАНСЫ") and tablet_sum.text.contains("Личный баланс"))
	for viewport_size in [Vector2(1280,720),Vector2(1664,720),Vector2(1920,720)]:
		layout_tablet(viewport_size)
		assert(not career_finance_button.get_global_rect().intersects(career_ranks_button.get_global_rect()))
		assert(not career_finance_button.get_global_rect().intersects(tablet_close.get_global_rect()))
	toggle_rank_list()
	assert(ranks_view and not career_finance_view)
	close_tablet()
	assert(not career_finance_view and not ranks_view)
	print("CAREER_ECONOMY_SMOKE_OK objectives=3 ledger=true legacy=true duplicate_payment=false")
	return 24

func career_expansion_smoke() -> int:
	var probe:=CareerState.new()
	assert(CareerState.SPECIALTIES.size()==4 and CareerState.AWARDS.size()==6)
	assert(not probe.choose_specialty(0))
	for i in range(20):
		probe.register_event("case_correct",10)
	assert(probe.pending_awards().has("correct20") and probe.earned_awards.is_empty())
	probe.tick(CareerState.SHIFT_SECONDS)
	var expected:=probe.projected_pay()
	assert(probe.settle(false).is_empty())
	var paid:=probe.settle(true)
	assert(int(paid["medal_bonus"])==120 and int(paid["total"])==expected)
	assert(probe.earned_awards.size()==1 and probe.balance==expected)
	assert(probe.settle(true).is_empty() and probe.wallet_history.size()==1)
	probe.xp=1700
	probe.reputation=90
	probe.promote()
	assert(probe.choose_specialty(3))
	assert(probe.start_shift() and probe.shift_specialty==3 and probe.shift_allowance==45 and probe.objective_kind==5)
	assert(not probe.choose_specialty(1))
	probe.register_event("case_correct",10)
	assert(probe.objective_bonus()==0)
	probe.register_event("pursuit_complete")
	assert(probe.objective_bonus()==110 and not probe.pending_awards().has("correct20"))
	var restored:=CareerState.new()
	restored.restore(probe.serialize())
	assert(restored.balance==probe.balance and restored.earned_awards==probe.earned_awards and restored.shift_allowance==45)
	assert(restored.objective_bonus()==110 and restored.projected_pay()==probe.projected_pay())
	restored.reputation=40
	restored.tick(CareerState.SHIFT_SECONDS)
	assert(not restored.settle(true).is_empty())
	assert(restored.start_shift() and restored.specialty==0 and restored.shift_allowance==0)
	var legacy:=CareerState.new()
	legacy.restore({"rank_schema":2,"economy_schema":1,"balance":435,"rank_index":2,"xp":300,"reputation":65,"active":true,"shift_salary":130,"objective_kind":0})
	assert(legacy.balance==435 and legacy.projected_pay()==130 and legacy.earned_awards.is_empty())
	assert(legacy.service_stats["cases"]==0 and legacy.specialty==0 and legacy.shift_allowance==0)
	var vehicles:=FleetState.new()
	assert(FleetState.VEHICLES.size()==7 and FleetState.UPGRADES.size()==4)
	assert(not vehicles.choose(6,3) and vehicles.choose(6,4) and int(FleetState.VEHICLES[6]["style"])==3)
	assert(vehicles.choose(5,11) and vehicles.speed()==29.0)
	assert(not vehicles.choose(5,10) and vehicles.choose(5,11) and vehicles.speed()==29.0)
	legacy.balance=300
	assert(vehicles.purchase(2,legacy) and vehicles.purchase(3,legacy) and legacy.balance==0)
	assert(not vehicles.purchase(2,legacy) and absf(vehicles.grip(0.72)-0.80)<0.001 and vehicles.grip(1.0)==1.0)
	assert(vehicles.steering_response()==6.5 and legacy.service_stats["expenses"]==300)
	var restored_fleet:=FleetState.new()
	restored_fleet.restore(vehicles.serialize(),11)
	assert(restored_fleet.selected==5 and restored_fleet.tires and restored_fleet.steering_upgrade)
	restored_fleet.restore({"selected":2,"engine":true,"brakes":true},6)
	assert(restored_fleet.selected==2 and restored_fleet.engine and restored_fleet.brakes and not restored_fleet.tires and not restored_fleet.steering_upgrade)
	show_career()
	toggle_career_extra("awards")
	assert(career_extra_view=="awards" and tablet_title.text.contains("НАГРАДЫ"))
	toggle_career_extra("specialty")
	assert(career_extra_view=="specialty" and specialty_buttons[0].visible)
	for viewport_size in [Vector2(1280,720),Vector2(1664,720),Vector2(1920,720)]:
		layout_tablet(viewport_size)
		var controls: Array[Button]=[career_start_button,career_ranks_button,career_finance_button,career_awards_button,career_specialty_button,tablet_close]
		for i in range(controls.size()):
			for j in range(i):
				assert(not controls[i].get_global_rect().intersects(controls[j].get_global_rect()))
		for i in range(specialty_buttons.size()):
			for j in range(i):
				assert(not specialty_buttons[i].get_global_rect().intersects(specialty_buttons[j].get_global_rect()))
	close_tablet()
	assert(career_extra_view=="")
	print("CAREER_EXPANSION_SMOKE_OK medals=6 specialties=4 vehicles=6 upgrades=4 once_only=true legacy=true")
	return 40

# On alternating shifts, a bounded set of initial drivers and pedestrians
# exchange their person IDs, not their vehicles or physical positions.
# The identity is stable; vehicle offenses remain attached to the vehicle.
func sync_citizen_roles() -> void:
	social.sync_shift(career.shift_number)
	var swap_roles:=posmod(career.shift_number,2)==0
	for person in population.people:
		(person["body"] as Node3D).visible=true
		person["citizen_id"]=1000+int(person["id"])
		person["state"]="walking"
		var n:=posmod(int(person["id"])*13+career.shift_number*7,71)
		person["hidden"]={1:"drunk",2:"aggressive",3:"has_contraband"}.get(n,"clean")
		if PoliceRecords.citizen_profile(int(person["citizen_id"])).wanted: person["hidden"]="wanted"
	for c in cars:
		if c.has("service_role") or is_ambient_patrol(c) or int(c.get("generation",0))!=0:
			continue
		var id:=int(c["id"])
		if id<0 or id>=population.people.size():
			continue
		var key:=1000+id if swap_roles else id
		if swap_roles:
			population.people[id]["citizen_id"]=id
		if int(c.get("citizen_id",id))==key:
			continue
		var profile:=PoliceRecords.citizen_profile(key)
		c["citizen_id"]=key
		c["wanted"]=profile["wanted"]
		c["suspended"]=profile["suspended"]
		c["refuses_stop"]=bool(c.get("stolen",false)) or bool(profile["wanted"])
		c["refused_once"]=false

func open_people_journal() -> void:
	if not history_open or citizen_target>=0: return
	people_history_view=true
	refresh_tablet()

func refresh_people_journal() -> void:
	tablet_title.text="ПРОВЕРКИ ЛЮДЕЙ · ЖУРНАЛ"
	var lines: Array[String]=[]
	for i in range(citizens.history.size()-1,maxi(-1,citizens.history.size()-7),-1):
		var row: Dictionary=citizens.history[i]
		lines.append("Решение • %s · %s · реп. %+d"%[row.name,row.result,row.get("reputation_delta",0)])
	for i in range(citizens.observations.size()-1,maxi(-1,citizens.observations.size()-7),-1):
		var row: Dictionary=citizens.observations[i]
		lines.append("%s • %s · %s"%["Водитель" if row.source=="driver" else "Пешеход",row.name,row.result])
	lines.append_array(impulse_marker.readable())
	tablet_result.text="\n".join(lines) if not lines.is_empty() else "Зафиксированных проверок пока нет."
	tablet_sum.text="Решения и полученные результаты сохранены; непроверенные сведения не показываются."

func active_citizen_node() -> Node3D:
	if social_subject>=0:
		var p:=social.by_key(social_subject)
		return p.get("node") as Node3D
	return population.people[citizen_target]["body"] as Node3D if citizen_target>=0 and citizen_target<population.people.size() else null

func near_citizen() -> int:
	if driving or indoors or not (career.can_accept() or (career.player_on_duty and career.active and social_dispatch.active())) or not base_case_clear() or not social_dispatch.reaction.is_empty() or history_open or tablet_open:
		return -1
	var best: int=-1
	var dist:=4.6
	var key:=social.near_key(officer.position,career.shift_number)
	if key>=0:
		best=population.people.size()+key-210000
		dist=officer.position.distance_to((social.by_key(key).node as Node3D).position)
	for person in population.people:
		if bool(person["crossing"]) or not (person["body"] as Node3D).visible or citizens.already_checked(int(person["citizen_id"]),career.shift_number):
			continue
		var body:=person["body"] as Node3D
		var d:=officer.position.distance_to(body.position)
		if d<dist:
			dist=d
			best=int(person["id"])
	return best

func open_citizen_contact() -> void:
	if social_dispatch.within_reach() and profession=="police" and career.active:
		resume_verified_contact(social_dispatch.finish_reaction(true))
		begin_personal_custody()
		return
	if not (career.can_accept() or (career.player_on_duty and career.active and social_dispatch.active())): return
	if street_crime.can_detain(officer.position,driving) and no_open_cases() and not indoors:
		var key:=50000+street_crime.serial
		var location:=street_crime.position()
		if custody.begin("citizen",PoliceRecords.citizen_profile(key),career.shift_number,true,false):
			street_crime.detain(officer.position,driving)
			custody_actor.position=location
			detentions_total+=1
			update_custody(0.0)
			notice="Подозреваемый задержан. Сопроводите к машине."
			if not test_mode and not preview_mode:
				save_profile()
			update_hud()
		return
	var index:=near_citizen()
	if index<0:
		return
	if index>=population.people.size():
		var key:=210000+index-population.people.size()
		var guest:=social.by_key(key)
		if guest.is_empty() or not citizens.begin(key,career.shift_number): return
		social_subject=key
		social.held_key=key
		var evidence_row:=social_dispatch.public_evidence(key)
		citizens.use_social(String(guest.hidden),String(evidence_row.get("evidence","")),String(evidence_row.get("incident","")))
		social.wake(guest)
		population.contact_id=-1
	else:
		var person: Dictionary=population.people[index]
		if not citizens.begin(int(person["citizen_id"]),career.shift_number): return
		population.contact_id=index
		var condition: String=person.get("hidden","clean")
		if condition not in ["clean","wanted"]: citizens.use_social(condition)
	citizen_target=index
	citizen_log_view=false
	selected=-1
	history_open=true
	tablet_open=false
	garage_view=false
	career_view=false
	dispatch_history_view=false
	clear_touches()
	update_hud()

func resume_verified_contact(r: Dictionary) -> void:
	if r.is_empty() or not citizens.begin(int(r.key),career.shift_number): return
	citizen_target=int(r.source_index)
	social_subject=int(r.key) if r.key>=210000 else -1
	population.contact_id=citizen_target if social_subject<0 else -1
	social.held_key=social_subject
	citizens.social_data=r.checked.duplicate()
	citizens.documents=true
	citizens.database=true
	history_open=true
	tablet_open=false
	citizen_log_view=false

func query_citizen(kind: String) -> void:
	if citizen_target<0:
		return
	if citizens.query(kind):
		if kind=="database" and citizens.register_inspection(citizens.key,career.shift_number,"pedestrian",citizens.details()):
			if not test_mode and not preview_mode: save_profile()
		if kind=="database":
			var profile:=citizens.info()
			var condition:=String(citizens.social_data.get("condition","wanted" if profile.wanted else "clean"))
			var key:=citizens.key
			# Stable temperament is independent of a wanted record. Preserve compliant
			# sidewalk handoffs; a minority of regular pedestrians may attempt flight.
			var possible_run:=key%3!=0 if social_subject>=0 else posmod(key+2*(career.shift_number-1),5)==1
			var mode:="threat" if condition=="aggressive" else ("flee" if (condition=="wanted" and possible_run) or citizens.social_data.get("incident")=="theft" else "")
			if not mode.is_empty():
				var actor:=active_citizen_node()
				var index:=citizen_target
				var identity:=citizens.social_data.duplicate()
				close_tablet()
				social_dispatch.start_reaction(key,mode,actor,index,identity)
				update_hud()
				return
		citizen_log_view=false
		refresh_tablet()

func toggle_citizen_log() -> void:
	if citizen_target>=0 and citizens.documents:
		citizen_log_view=not citizen_log_view
		refresh_tablet()

func refresh_citizen_contact() -> void:
	tablet_title.text="ПЕШЕХОД · ПРОВЕРКА"
	var person:=citizens.info()
	var declined:=bool(person["declines"])
	var due:=debts.balance(citizens.key)
	citizen_docs_button.visible=true
	citizen_db_button.visible=true
	citizen_log_button.visible=true
	citizen_docs_button.disabled=declined
	citizen_db_button.disabled=declined or not citizens.documents
	citizen_log_button.disabled=not citizens.database
	citizen_docs_button.text="Документы ✓" if citizens.documents else "Документы"
	citizen_db_button.text="База ✓" if citizens.database else "База розыска"
	citizen_log_button.text="Карточка" if citizen_log_view else "История контактов"
	citizen_release_button.visible=true
	citizen_warning_button.visible=true
	citizen_warning_button.text="Попросить отойти" if not citizens.social_data.is_empty() else "Предупреждение"
	citizen_fine_button.visible=not citizens.social_data.is_empty() and citizens.database
	citizen_fine_button.disabled=not citizens.can_finish("fine") or field_support.active()
	citizen_detain_button.visible=true
	citizen_release_button.disabled=not citizens.can_finish("release")
	citizen_warning_button.disabled=not citizens.can_finish("warning")
	citizen_detain_button.disabled=not citizens.can_call_crew() or (field_support.matches("citizen",citizens.key) and not field_support.ready("citizen",citizens.key))
	citizen_detain_button.text=field_button_text("citizen",citizens.key)
	personal_detain_button.visible=citizens.can_finish("detain") and not field_support.active()
	personal_detain_button.disabled=custody.active() or custody.already_completed(citizens.key,career.shift_number)
	field_debt_button.visible=citizens.database and not declined
	field_debt_button.disabled=due<=0 or not citizens.database or declined
	field_debt_button.text=debt_button_text(citizens.key)
	if field_support.active():
		citizen_release_button.disabled=true
		citizen_warning_button.disabled=true
	var lines: Array[String]=["Удостоверение личности · локальная вымышленная база"]
	if declined:
		lines.append("Гражданин отказался от добровольного общения. Завершите контакт.")
	elif not citizens.documents:
		lines.append("Гражданин согласен предъявить документы. Нажмите «Документы».")
	elif citizen_log_view:
		lines.append("%s · %s"%[person["name"],person["number"]])
		lines.append("Последняя запись: "+citizens.last_record(citizens.key))
		lines.append("Остаток задолженности: %d AZN"%due)
	else:
		lines.append("%s · %s · %d лет"%[person["name"],person["number"],person["age"]])
		lines.append("Адрес: "+String(person["address"]))
		lines.append("Документ: "+("действителен" if bool(person["valid"]) else "требует обновления"))
		if citizens.database:
			lines.append("Розыск: "+("активен" if bool(person["wanted"]) else "нет"))
			lines.append("Задолженность: %d AZN · взыскание отдельно, не основание для задержания"%due)
			lines.append("Результат: "+citizens.details())
			lines.append("Вынесите решение по подтверждённым данным.")
		else:
			lines.append("Розыск: запрос ещё не выполнен.")
	tablet_result.text="\n".join(lines)
	tablet_sum.text=field_status() if field_support.active() else "Поза, сон и нахождение в зоне не являются основанием для санкции."

func finish_citizen(action: String) -> void:
	if action=="detain" and custody.already_completed(citizens.key,career.shift_number):
		return
	if citizen_target<0 or (action=="detain" and citizens.legitimate_detention() and not (field_support.ready("citizen",citizens.key) or custody.matches("citizen",citizens.key))):
		return
	if field_support.active() and action!="detain":
		return
	var informed:=citizens.database
	var justified:=citizens.legitimate_detention()
	var row:=citizens.finish(action,career.shift_number)
	if row.is_empty():
		return
	if not bool(row["declined"]):
		var correct:=bool(row["correct"])
		var xp:=12 if action=="detain" else (5 if action=="warning" else 4)
		var prior_rep:=career.reputation
		var rep_points:=career.claim_reputation(int(row["key"]),"detention" if action=="detain" else ("contact_warning" if action=="warning" else "contact_clear"),15 if action=="detain" else (2 if action=="warning" else 1)) if correct else 0
		career.register_event("case_correct" if correct else "case_wrong",xp if correct else 0,rep_points)
		row["reputation_delta"]=career.reputation-prior_rep
		score+=xp if correct else -10
	notice=String(row["result"])
	if action=="fine" and bool(row["correct"]):
		fine_total+=25
		row["fine"]=25
	if informed and social_subject>=0:
		social.depart(social_subject,career.shift_number,(action if bool(row["correct"]) else "release"))
	if action=="detain" and justified:
		var actor:=active_citizen_node()
		if is_instance_valid(actor): actor.visible=false
		detentions_total+=1
		if custody.matches("citizen",int(row["key"])):
			row["custody_id"]=custody.pending["id"]
			notice="Задержание оформлено. Сопроводите гражданина."
		else:
			row["support_seconds"]=int(FieldSupport.ARRIVAL_SECONDS)
			transfers.enqueue(self,custody.handoff("citizen",PoliceRecords.citizen_profile(int(row["key"])),career.shift_number,bool(row["correct"])),officer.position)
			next_dispatch_at=clock+5.0
			notice="Гражданин передан прибывшему экипажу."
	if informed:
		social_dispatch.resolve(int(row["key"]),bool(row["correct"]),String(row["result"]))
	close_tablet()
	if not test_mode and not preview_mode:
		save_profile()

func citizen_contact_smoke() -> int:
	var probe:=CitizenContact.new()
	var id:=7
	assert(PoliceRecords.profile(id)["citizen_id"]==id)
	assert(PoliceRecords.citizen_profile(id)["wanted"])
	assert(probe.begin(id,1) and not probe.can_finish("detain"))
	assert(not probe.query("database") and probe.query("documents") and probe.query("database"))
	assert(probe.can_finish("detain") and not probe.can_finish("warning"))
	var row:=probe.finish("detain",1)
	assert(row["correct"] and probe.key==-1 and not probe.begin(id,1))
	var restored:=CitizenContact.new()
	restored.restore(probe.serialize())
	assert(restored.already_checked(id,1) and not restored.last_record(id).is_empty())
	assert(restored.begin(4,1) and restored.query("documents") and restored.query("database"))
	assert(restored.can_finish("warning") and not restored.can_finish("detain"))
	assert(restored.finish("warning",1)["correct"])
	assert(restored.begin(6,1) and not restored.query("documents") and restored.can_finish("release"))
	assert(restored.finish("release",1)["declined"])
	assert(restored.begin(19,1) and restored.query("documents") and restored.query("database"))
	assert(not restored.finish("release",1)["correct"])
	var career_probe:=CareerState.new()
	career_probe.xp=1800
	career_probe.reputation=90
	career_probe.promote()
	assert(career_probe.plan_specialty(3) and career_probe.shift_specialty==0 and career_probe.shift_allowance==0)
	career_probe.tick(CareerState.SHIFT_SECONDS)
	assert(not career_probe.settle(true).is_empty() and career_probe.start_shift() and career_probe.shift_specialty==3 and career_probe.shift_allowance==45)
	# Real tablet integration without mutating existing smoke fixture career.
	var old_career:=career
	var old_officer:=officer.position
	var old_uniform:=uniform_variant
	career=CareerState.new()
	var chosen: int=-1
	for person in population.people:
		if not bool(person["crossing"]):
			chosen=int(person["id"])
			break
	assert(chosen>=0)
	var body:=population.people[chosen]["body"] as Node3D
	officer.position=body.position
	open_citizen_contact()
	assert(citizen_target==chosen and population.contact_id==chosen and history_open and not no_open_cases())
	assert(citizen_docs_button.visible and citizen_detain_button.visible and citizen_detain_button.disabled)
	for viewport_size in [Vector2(1280,720),Vector2(1664,720),Vector2(1920,720)]:
		layout_tablet(viewport_size)
		var buttons: Array[Button]=[citizen_release_button,citizen_warning_button,citizen_detain_button,tablet_close]
		for a in range(buttons.size()):
			for b in range(a):
				assert(not buttons[a].get_global_rect().intersects(buttons[b].get_global_rect()))
	close_tablet()
	assert(citizen_target==-1 and population.contact_id==-1 and citizens.key==-1)
	for k in range(UNIFORM_NAMES.size()):
		uniform_variant=k
		refresh_uniform()
		assert(duty_vest.visible==(k==1) and operational_uniform.visible==(k==2) and ceremonial_uniform.visible==(k==3))
	career=old_career
	officer.position=old_officer
	uniform_variant=old_uniform
	refresh_uniform()
	update_hud()
	print("CITIZEN_CONTACT_SMOKE_OK consent=true database=true evidence_gate=true once_per_shift=true queue_specialty=true uniforms=4")
	return 36

func driver_key(car: Dictionary) -> int:
	return int(car.get("citizen_id",car.get("id",-1)))

func debt_button_text(key: int) -> String:
	var amount:=debts.balance(key)
	return "Взыскать %d AZN"%amount if amount>0 else "Задолженность погашена"

func collect_current_debt() -> void:
	var kind: String=""
	var key: int=-1
	if citizen_target>=0 and history_open and citizens.database and citizens.documents and not bool(citizens.info()["declines"]):
		kind="citizen"
		key=citizens.key
	elif tablet_open and tablet_tab==1 and checked_groups.has(4) and can_examine():
		kind="driver"
		key=driver_key(cars[stopped_car])
	if key<0:
		return
	var receipt:=debts.collect(key,career.shift_number,kind)
	if receipt.is_empty():
		return
	if kind=="driver":
		cars[stopped_car]["old_debt"]=0
	var prior_rep:=career.reputation
	career.register_event("debt_collected",0,career.claim_reputation(key,"debt_collection",3))
	receipt["reputation_delta"]=career.reputation-prior_rep
	notice="Квитанция №%d: %d AZN. Остаток 0. Реп. +%d."%[receipt["id"],receipt["amount"],receipt["reputation_delta"]]
	if not test_mode and not preview_mode:
		save_profile()
	update_hud()

func show_debt_history() -> void:
	people_history_view=false
	custody_history_view=false
	if not history_open or citizen_target>=0:
		return
	debt_history_view=true
	garage_view=false
	career_view=false
	dispatch_history_view=false
	refresh_tablet()

func refresh_debt_history() -> void:
	tablet_title.text="ЖУРНАЛ ВЗЫСКАНИЙ · КВИТАНЦИИ"
	var lines: Array[String]=[]
	for i in range(debts.receipts.size()-1,maxi(-1,debts.receipts.size()-8),-1):
		var receipt: Dictionary=debts.receipts[i]
		lines.append("№%d · Смена %d · %s · %s · %d AZN · Остаток 0"%[receipt["id"],receipt["shift"],receipt["number"],"Водитель" if receipt["source"]=="driver" else "Гражданин",receipt["amount"]])
	tablet_result.text="\n".join(lines) if not lines.is_empty() else "Взысканий пока нет."
	tablet_sum.text="Взыскано: %d AZN · Отдельно от новых штрафов и личного баланса."%debts.collected

func field_button_text(kind: String,key: int) -> String:
	if field_support.ready(kind,key):
		return "Передать экипажу"
	if field_support.matches(kind,key):
		return "Экипаж: %d с"%ceili(field_support.remaining)
	return "Подкрепление · 5 с"

func field_status() -> String:
	return "Экипаж готов принять задержанного." if field_support.remaining<=0.00001 else "Подкрепление: %d сек."%ceili(field_support.remaining)

func request_or_handoff(kind: String) -> void:
	var key: int=-1
	if kind=="driver" and tablet_open and examined and can_examine() and checked_groups.has(4) and PoliceRecords.detention_required(cars[stopped_car]):
		key=driver_key(cars[stopped_car])
	elif kind=="citizen" and history_open and citizen_target>=0 and citizens.can_call_crew():
		key=citizens.key
	if key<0 or custody.active() or custody.already_completed(key,career.shift_number):
		return
	if field_support.ready(kind,key):
		if kind=="driver":
			resolve_case("detain")
		else:
			finish_citizen("detain")
		return
	if field_support.request(kind,key):
		notice="Экипаж направлен. Ожидание 5 секунд."
		update_hud()

func cancel_field_support() -> void:
	field_support.reset()
	if is_instance_valid(field_officer):
		field_officer.visible=false

func build_custody_actor() -> void:
	custody_actor=Node3D.new()
	custody_actor.name="CustodyPassenger"
	add_child(custody_actor)
	var clothing:=art.material(Color("#8a6553"),0.9)
	var pants:=art.material(Color("#343a45"),0.9)
	var skin:=art.material(Color("#b89278"),0.9)
	art.oval(custody_actor,Vector3(0,1.17,0),Vector3(0.48,0.62,0.33),clothing)
	art.oval(custody_actor,Vector3(0,1.65,0),Vector3(0.25,0.30,0.25),skin)
	var trim:=art.material(Color("#282633"),0.8)
	art.oval(custody_actor,Vector3(0,1.75,0.02),Vector3(0.27,0.15,0.27),trim)
	art.taper(custody_actor,Vector3(0,1.48,0),0.08,0.095,0.15,skin)
	art.oval(custody_actor,Vector3(0,0.86,0),Vector3(0.42,0.25,0.31),pants)
	for side in [-1,1]:
		var leg:=Node3D.new()
		leg.position=Vector3(float(side)*0.11,0.85,0)
		leg.name="Leg%d"%custody_legs.size()
		custody_actor.add_child(leg)
		custody_legs.append(leg)
		art.taper(leg,Vector3(0,-0.37,0),0.105,0.07,0.75,pants)
		art.oval(leg,Vector3(0,-0.77,-0.045),Vector3(0.18,0.15,0.29),trim)
		art.taper(custody_actor,Vector3(float(side)*0.235,1.18,0.05),0.082,0.068,0.36,clothing).rotation.x=-0.28
		art.taper(custody_actor,Vector3(float(side)*0.17,0.93,0.15),0.068,0.05,0.25,clothing).rotation=Vector3(-0.45,0,-float(side)*0.60)
		art.oval(custody_actor,Vector3(float(side)*0.10,0.81,0.20),Vector3(0.115,0.14,0.12),skin)
	custody_cuffs=Node3D.new()
	custody_cuffs.name="Cuffs"
	custody_actor.add_child(custody_cuffs)
	var metal:=art.material(Color("#c0c9d1"),0.32,0.8)
	for side in [-1,1]:
		art.oval(custody_cuffs,Vector3(float(side)*0.105,0.85,0.19),Vector3(0.13,0.075,0.13),metal)
	art.cube(custody_cuffs,Vector3(0,0.85,0.19),Vector3(0.13,0.03,0.03),metal)
	custody_label=Label3D.new()
	custody_label.font_size=27
	custody_label.pixel_size=0.007
	custody_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	custody_label.modulate=Color("#f2d4ab")
	add_child(custody_label)
	custody_actor.visible=false
	custody_label.visible=false

func restore_custody_world() -> void:
	# The road network is regenerated on load. Keep people already in custody out.
	for car in cars:
		if not car.has("service_role") and not is_ambient_patrol(car) and custody.unavailable(driver_key(car),career.shift_number):
			impound_vehicle(car)
	for person in population.people:
		var key:=int(person["citizen_id"])
		if custody.unavailable(key,career.shift_number) and not bool(person["crossing"]):
			(person["body"] as Node3D).visible=false
	if custody.active():
		custody_actor.position=officer.position+Vector3(1.6,0,0)
		notice="Продолжите сохранённое задержание."
		update_custody(0.0)

func begin_personal_custody() -> void:
	if driving or custody.active() or field_support.active():
		return
	if fleet.selected==6:
		notice="На мотопатруле нельзя перевозить задержанного. Вызовите экипаж поддержки."
		update_hud()
		return
	var source: String=""
	var key: int=-1
	var person_node: Node3D=null
	var correct:=true
	if citizen_target>=0 and history_open and citizens.can_finish("detain"):
		source="citizen"
		key=citizens.key
		if not citizens.legitimate_detention():
			finish_citizen("detain")
			return
		person_node=active_citizen_node()
		if officer.position.distance_to(person_node.position)>6.5:
			return
	elif tablet_open and examined and can_examine() and checked_groups.has(4) and PoliceRecords.detention_required(cars[stopped_car]):
		source="driver"
		var car: Dictionary=cars[stopped_car]
		key=driver_key(car)
		person_node=car["node"] as Node3D
		correct=bool(Rulebook.evaluate(car,charges)["correct"])
	if key<0 or not is_instance_valid(person_node):
		return
	if not custody.begin(source,PoliceRecords.citizen_profile(key),career.shift_number,correct,posmod(key,3)==1):
		return
	custody_actor.position=person_node.position if source=="citizen" else officer.position+Vector3(1.6,0,0)
	if source=="citizen":
		finish_citizen("detain")
	else:
		resolve_case("detain")
	update_custody(0.0)
	notice="Задержанный пытается уйти. Подойдите." if custody.stage()=="resisting" else "Наручники надеты. Сопроводите к машине."
	if not test_mode and not preview_mode:
		save_profile()
	update_hud()

func custody_action() -> void:
	if not custody.active() or tablet_open or history_open:
		return
	match custody.stage():
		"resisting":
			if custody.restrain(not driving and officer.position.distance_to(custody_actor.position)<=6.5):
				notice="Задержанный зафиксирован. Сопроводите к машине."
			else:
				notice="Подойдите к задержанному."
		"escort":
			if custody.board(not driving and nearby_patrol_car() and custody_actor.position.distance_to(patrol_car.position)<=7.0,absf(patrol_car.speed)<0.45):
				patrol_car.doors.play(3 if patrol_car.to_local(custody_actor.position).x>=0 else 2,1.4)
				notice="Задержанный в машине. Садитесь и следуйте к синей метке участка."
			else:
				notice="Подведите задержанного к остановленной служебной машине."
		"onboard":
			var near:=officer.position.distance_to(STATION_POINT)<=8.0 and patrol_car.position.distance_to(STATION_POINT)<=17.0
			if custody.intake(near,not driving,absf(patrol_car.speed)<0.45):
				patrol_car.doors.play(3,1.4)
				notice="Передача дежурному. Дождитесь завершения оформления."
			else:
				notice="Припаркуйтесь у синей метки, выйдите и подойдите к участку."
	update_custody(0.0)
	if not test_mode and not preview_mode:
		save_profile()
	update_hud()

func update_custody(dt: float) -> void:
	if not is_instance_valid(custody_actor):
		return
	if not custody.active():
		custody_actor.visible=false
		custody_label.visible=false
		return
	var phase:=custody.stage()
	var previous_position:=custody_actor.position
	custody_actor.visible=phase in ["resisting","escort"]
	custody_cuffs.visible=phase=="escort"
	custody_label.visible=custody_actor.visible or (phase=="onboard" and not driving)
	if phase=="resisting" and not driving:
		var away:=custody_actor.position-officer.position
		away.y=0.0
		if away.length()<0.3:
			away=Vector3(1,0,0)
		if away.length()<9.0:
			var next:=custody_actor.position+away.normalized()*dt*2.0
			if walkable(next) and population.point_clear(next,cars,patrol_car):
				custody_actor.position=next
				custody_actor.rotation.y=atan2(-away.x,-away.z)
		custody_label.text="ПЫТАЕТСЯ УЙТИ"
	elif phase=="escort":
		var goal:=officer.position+Vector3(1.4,0,0.8).rotated(Vector3.UP,officer.rotation.y)
		if not walkable(goal) or not population.point_clear(goal,cars,patrol_car):
			goal=officer.position
		if not driving:
			custody_actor.position=custody_actor.position.move_toward(goal,dt*9.0)
			custody_actor.rotation.y=officer.rotation.y
		custody_label.text="В НАРУЧНИКАХ"
	elif phase=="onboard":
		custody_label.text="ЗАДЕРЖАННЫЙ В АВТО"
	else:
		custody_label.text="ОФОРМЛЕНИЕ"
	if custody_actor.visible:
		var walked:=previous_position.distance_to(custody_actor.position)
		custody_stride=fposmod(custody_stride+walked*4.5,TAU)
		var swing:=sin(custody_stride)*0.45 if walked>0.0001 else 0.0
		for i in range(custody_legs.size()):
			custody_legs[i].rotation.x=lerpf(custody_legs[i].rotation.x,swing if i==0 else -swing,clampf(dt*16.0,0.0,1.0))
	custody_label.position=(custody_actor.position if custody_actor.visible else (patrol_car.position if phase=="onboard" else STATION_POINT))+Vector3(0,2.25,0)
	var row:=custody.tick(dt)
	if not row.is_empty():
		var before:=career.reputation
		if bool(row["correct"]):
			career.register_event("station_delivery",0,career.claim_reputation(int(row["key"]),"station_delivery",5))
		row["delivery_rep"]=career.reputation-before
		next_dispatch_at=clock+5.0
		custody_actor.visible=false
		custody_label.visible=false
		notice="Задержанный оформлен в участке. Реп. +%d."%row["delivery_rep"]
		if not test_mode and not preview_mode:
			save_profile()
		update_hud()

func refresh_custody_hud() -> void:
	custody_action_button.visible=custody.active() and not tablet_open and not history_open
	if not custody.active():
		return
	target_button.visible=false
	stop_button.visible=false
	radar_button.visible=false
	doc_button.visible=false
	citizen_button.visible=false
	history_button.visible=false
	career_button.visible=false
	garage_button.visible=false
	status.text="ЗАДЕРЖАНИЕ · "+String(custody.pending["number"])
	if driving:
		status.text+="  |  %d км/ч"%roundi(absf(patrol_car.speed)*3.6)
	var phase:=custody.stage()
	custody_action_button.disabled=driving or phase in ["intake","backup_inbound"]
	match phase:
		"resisting":
			custody_action_button.text="Зафиксировать"
			evidence.text="Задержанный пытается уйти · %.0f м"%officer.position.distance_to(custody_actor.position)
		"escort":
			custody_action_button.text="Посадить в авто"
			evidence.text="В наручниках · до служебной машины %.0f м"%officer.position.distance_to(patrol_car.position)
		"onboard":
			custody_action_button.text="Передать в участок"
			evidence.text="Задержанный в авто · до участка %.0f м"%officer.position.distance_to(STATION_POINT)
		"backup_inbound":
			custody_action_button.text="Везёт экипаж"
			evidence.text="Задержанный передан экипажу и следует в участок"
		"intake":
			custody_action_button.text="Оформление %d с"%ceili(custody.remaining)
			evidence.text="Дежурная часть оформляет задержанного"
	enter_button.visible=enter_button.visible and (driving or phase=="onboard" or nearby_patrol_car())

func show_custody_history() -> void:
	people_history_view=false
	if not history_open or citizen_target>=0:
		return
	custody_history_view=true
	debt_history_view=false
	career_view=false
	garage_view=false
	dispatch_history_view=false
	refresh_tablet()

func refresh_custody_history() -> void:
	tablet_title.text="ЖУРНАЛ ЗАДЕРЖАНИЙ"
	var lines: Array[String]=[]
	for i in range(custody.history.size()-1,maxi(-1,custody.history.size()-8),-1):
		var row: Dictionary=custody.history[i]
		var method:="Доставлен лично · реп. +%d"%int(row.get("delivery_rep",0)) if row["mode"]=="personal" else transfers.describe(row)
		lines.append("№%d · Смена %d · %s · %s · %s"%[row["id"],row["shift"],row["number"],method,"Верно" if row["correct"] else "С ошибками"])
	tablet_result.text="\n".join(lines) if not lines.is_empty() else "Завершённых задержаний пока нет."
	tablet_sum.text="Показано %d из %d записей"%[lines.size(),custody.history.size()]

func check_detention_buttons(backup: Button) -> void:
	for viewport_size in [Vector2(1280,720),Vector2(1664,720),Vector2(1920,720)]:
		layout_tablet(viewport_size)
		for choice in [backup,personal_detain_button]:
			var rect: Rect2=choice.get_global_rect()
			assert(Rect2(Vector2.ZERO,viewport_size).encloses(rect))
			assert(hit_button(rect.get_center())==choice)
		assert(not personal_detain_button.get_global_rect().intersects(backup.get_global_rect()))
	layout_hud()

func station_route_smoke() -> int:
	var graph:=RoadNetwork.new()
	graph.prepare()
	var goal:=station_route_target(graph,station_root)
	var car:=PatrolVehicle.new()
	add_child(car)
	var assist:=NavigationAssist.new()
	var empty: Array[Dictionary]=[]
	var walkers:=PedestrianPopulation.new()
	var checks:=0
	for start_id in [0,38,57,92,int(goal["edge"])]:
		# The last start is on the destination lane but beyond the entrance.
		var pose:=graph.edge_pose(start_id,24.0)
		car.position=(pose["position"] as Vector3)+Vector3(0,0.08,0)
		car.rotation.y=float(pose["yaw"])
		assert(assist.start(graph,car))
		var outcome:=""
		for k in range(5000):
			var before:=car.position
			outcome=assist.tick(0.05,float(k)*0.05,graph,car,empty,walkers,goal,false)
			assert(car.position.distance_to(before)<=0.95 and car.road_clear(car.position,car.rotation.y))
			checks+=1
			if outcome=="arrived":
				break
		assert(outcome=="arrived" and not assist.active and car.speed==0.0)
		assert(car.position.distance_to(STATION_POINT)<8.0 and graph.owners.is_empty())
		checks+=3
	car.queue_free()
	print("STATION_ROUTE_SMOKE_OK starts=5 stationary=true junctions_released=true")
	return checks

func driver_custody_reload_smoke() -> int:
	# Last isolated fixture. Round-trip the same ConfigFile types used by the game.
	assert(test_mode)
	close_tablet()
	career=CareerState.new()
	custody=CustodySession.new()
	driving=false
	stopped_car=7
	var car: Dictionary=cars[stopped_car]
	assert(not is_ambient_patrol(car))
	car.merge(PoliceRecords.profile(7),true)
	car["state"]="parked"
	var body:=car["node"] as Node3D
	body.visible=true
	officer.position=body.position+Vector3(2.0,0.16,0)
	checked_groups.clear()
	examined=false
	inspect_documents()
	begin_personal_custody()
	assert(not custody.active())
	for group in range(Rulebook.GROUPS.size()):
		run_check(group)
	charges.assign(Rulebook.actual(car))
	refresh_tablet()
	var point:=personal_detain_button.get_global_rect().get_center()
	assert(hit_button(point)==personal_detain_button)
	touch_begin(82,point)
	touch_end(82,point)
	assert(custody.matches("driver",7) and not body.visible and car["state"]=="impounded")
	assert(protocols.back()["custody_id"]==custody.pending["id"] and protocols.back()["correct"])
	custody_action()
	patrol_car.position=officer.position+Vector3(2.0,0,0)
	patrol_car.speed=0.0
	custody_action()
	assert(custody.stage()=="onboard" and not navigation_goal().is_empty())
	var profile:=ConfigFile.new()
	profile.set_value("custody","state",custody.serialize())
	profile.set_value("progression","state",career.serialize())
	var loaded:=ConfigFile.new()
	assert(loaded.parse(profile.encode_to_text())==OK)
	var rep_before:=career.reputation
	career=CareerState.new()
	career.restore(loaded.get_value("progression","state"))
	custody=CustodySession.new()
	custody.restore(loaded.get_value("custody","state"))
	car["state"]="drive"
	body.visible=true
	restore_custody_world()
	assert(custody.stage()=="escort" and not body.visible and car["state"]=="impounded")
	assert(career.reputation==rep_before and career.claim_reputation(7,"detention",15)==0)
	custody_action()
	officer.position=STATION_POINT
	patrol_car.position=STATION_POINT+Vector3(-4.0,0,0)
	custody_action()
	update_custody(5.0)
	assert(not custody.active() and custody.history.size()==1 and career.reputation==mini(100,rep_before+5))
	assert(custody.handoff("driver",PoliceRecords.citizen_profile(7),career.shift_number,true).is_empty())
	print("DRIVER_CUSTODY_RELOAD_SMOKE_OK config=true hidden=true no_repeat=true")
	return 12

func custody_smoke() -> int:
	var probe:=CustodySession.new()
	var person:=PoliceRecords.citizen_profile(7)
	assert(probe.begin("citizen",person,1,true,true))
	assert(not probe.begin("driver",person,1,true,false))
	assert(probe.stage()=="resisting" and not probe.restrain(false) and probe.restrain(true))
	assert(not probe.board(false,true) and not probe.board(true,false) and probe.board(true,true))
	assert(not probe.intake(false,true,true) and not probe.intake(true,false,true))
	var restored:=CustodySession.new()
	restored.restore(probe.serialize())
	assert(restored.stage()=="escort" and restored.matches("citizen",7))
	assert(probe.intake(true,true,true) and probe.tick(4.9).is_empty())
	assert(not probe.tick(0.1).is_empty() and not probe.active() and probe.history.size()==1)
	assert(probe.tick(5.0).is_empty() and probe.handoff("citizen",person,1,true).is_empty())
	restored.restore(probe.serialize())
	assert(restored.already_completed(7,1) and restored.handoff("citizen",person,1,true).is_empty())
	for k in range(41):
		assert(not probe.handoff("driver",PoliceRecords.citizen_profile(200+k),1,true).is_empty())
	restored.restore(probe.serialize())
	assert(restored.history.size()==40 and restored.unavailable(7,1))
	assert(not restored.begin("driver",person,1,true,false) and restored.begin("driver",person,2,true,false))
	# Integrate citizen evidence, visible restraint, boarding and station journal.
	var old_career:=career
	var old_citizens:=citizens
	var old_custody:=custody
	var old_officer:=officer.position
	var old_car:=patrol_car.position
	var old_speed:=patrol_car.speed
	var old_score:=score
	var old_detentions:=detentions_total
	career=CareerState.new()
	citizens=CitizenContact.new()
	custody=CustodySession.new()
	var chosen: int=-1
	for item in population.people:
		if not bool(item["crossing"]):
			chosen=int(item["id"])
			break
	assert(chosen>=0)
	var item: Dictionary=population.people[chosen]
	var key:=int(item["citizen_id"])
	var body:=item["body"] as Node3D
	var was_visible:=body.visible
	body.visible=true
	item["citizen_id"]=7
	officer.position=body.position
	open_citizen_contact()
	assert(citizen_target==chosen)
	begin_personal_custody()
	assert(not custody.active())
	query_citizen("documents")
	query_citizen("database")
	assert(personal_detain_button.visible and not personal_detain_button.disabled)
	check_detention_buttons(citizen_detain_button)
	var touch_point:=personal_detain_button.get_global_rect().get_center()
	touch_begin(79,touch_point)
	touch_end(79,touch_point)
	assert(custody.stage()=="resisting" and not body.visible and citizen_target<0 and not no_open_cases())
	custody_action()
	assert(custody.stage()=="escort" and custody_cuffs.visible)
	patrol_car.position=officer.position+Vector3(2.0,0,0)
	patrol_car.speed=0.0
	custody_actor.position=officer.position
	custody_action()
	assert(custody.stage()=="onboard" and not custody_actor.visible)
	custody_action()
	assert(custody.stage()=="onboard")
	officer.position=STATION_POINT
	patrol_car.position=STATION_POINT+Vector3(2.5,0,0)
	custody_action()
	assert(custody.stage()=="intake" and custody.remaining==5.0)
	update_custody(4.0)
	assert(custody.active())
	update_custody(1.0)
	assert(not custody.active() and custody.history.size()==1 and career.reputation==80 and detentions_total==old_detentions+1)
	assert(custody.history[0]["delivery_rep"]==5 and next_dispatch_at>=clock+4.99)
	update_custody(5.0)
	assert(career.reputation==80 and not custody.begin("driver",person,career.shift_number,true,false))
	show_history()
	show_custody_history()
	assert(custody_history_view and tablet_result.text.contains("Доставлен лично"))
	close_tablet()
	item["citizen_id"]=key
	body.visible=was_visible
	career=old_career
	citizens=old_citizens
	custody=old_custody
	officer.position=old_officer
	patrol_car.position=old_car
	patrol_car.speed=old_speed
	score=old_score
	detentions_total=old_detentions
	update_custody(0.0)
	update_hud()
	print("CUSTODY_SMOKE_OK restraint=true evidence=true board_gate=true station_gate=true intake=5s persisted=true duplicate=false tablet_sizes=3")
	return 107

func build_field_officer() -> void:
	field_officer=Node3D.new()
	field_officer.name="FieldBackupOfficer"
	add_child(field_officer)
	var blue:=art.material(Color("#293f55"),0.92)
	var dark:=art.material(Color("#202f40"),0.92)
	var skin:=art.material(Color("#b89278"),0.84)
	art.oval(field_officer,Vector3(0,1.17,0),Vector3(0.52,0.64,0.33),blue)
	art.oval(field_officer,Vector3(0,1.65,0),Vector3(0.26,0.30,0.25),skin)
	art.oval(field_officer,Vector3(0,1.84,0),Vector3(0.35,0.11,0.33),dark)
	for side in [-1,1]:
		art.taper(field_officer,Vector3(float(side)*0.13,0.44,0),0.105,0.065,0.76,dark)
		art.taper(field_officer,Vector3(float(side)*0.31,1.04,0),0.085,0.054,0.50,blue)
		art.oval(field_officer,Vector3(float(side)*0.31,0.75,0),Vector3(0.10,0.15,0.10),skin)
	art.cube(field_officer,Vector3(0,1.28,-0.18),Vector3(0.32,0.065,0.025),art.material(Color("#b7d3dc"),0.5,0.0,0.4))
	var label:=Label3D.new()
	label.text="ЭКИПАЖ ДПС"
	label.position=Vector3(0,2.25,0)
	label.font_size=38
	label.pixel_size=0.008
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate=Color("#b8e8ff")
	field_officer.add_child(label)
	field_officer.visible=false

func update_field_support(dt: float) -> void:
	if not field_support.tick(dt):
		return
	# Show a representative officer only on a clear sidewalk. The timed game
	# handoff remains available even if no safe visual placement exists.
	var origin:=officer.position
	var found:=false
	for radius in [2.0,3.5,5.0,7.0,9.0,11.0]:
		for i in range(12):
			var angle:=float(i)*TAU/12.0
			var spot:=origin+Vector3(cos(angle)*float(radius),0,sin(angle)*float(radius))
			var h_limit:=10.0 if RoadNetwork.wide_axis(spot.z) else 7.0
			if RoadNetwork.road_distance(spot.x)<7.45 or RoadNetwork.road_distance(spot.z)<h_limit+0.45 or not walkable(spot):
				continue
			if not population.point_clear(spot,cars,patrol_car):
				continue
			var clear:=true
			for body in population.bodies:
				if body.visible and body.position.distance_to(spot)<0.9:
					clear=false
					break
			if not clear:
				continue
			field_officer.position=spot
			field_officer.rotation.y=atan2(spot.x-origin.x,spot.z-origin.z)
			field_officer.visible=true
			found=true
			break
		if found:
			break
	notice="Экипаж прибыл. Подтвердите передачу."
	update_hud()

func debt_support_smoke() -> int:
	var ledger:=DebtLedger.new()
	var key:=5
	assert(ledger.balance(key)==120)
	var receipt:=ledger.collect(key,1,"citizen")
	assert(receipt["amount"]==120 and ledger.balance(key)==0)
	assert(ledger.collect(key,1,"driver").is_empty())
	assert(ledger.assess(key,50) and ledger.balance(key)==50)
	assert(ledger.collect(key,2,"driver")["amount"]==50 and ledger.collected==170)
	var restored:=DebtLedger.new()
	restored.restore(ledger.serialize())
	assert(restored.balance(key)==0 and restored.collected==170 and restored.receipts.size()==2 and restored.serial==2)
	var support:=FieldSupport.new()
	assert(support.request("citizen",7) and not support.request("driver",7))
	assert(not support.tick(4.0) and not support.ready("citizen",7))
	assert(support.tick(1.0) and support.ready("citizen",7) and not support.ready("driver",7))
	assert(not support.tick(1.0))
	support.reset()
	assert(not support.active())
	# Integrated citizen tablet, evidence gating, shared balance and timed handoff.
	var old_career:=career
	var old_debts:=debts
	var old_citizens:=citizens
	var old_officer:=officer.position
	var old_detentions:=detentions_total
	var old_score:=score
	var old_fines:=fine_total
	career=CareerState.new()
	debts=DebtLedger.new()
	citizens=CitizenContact.new()
	var chosen: int=-1
	for person in population.people:
		if not bool(person["crossing"]):
			chosen=int(person["id"])
			break
	assert(chosen>=0)
	var old_key:=int(population.people[chosen]["citizen_id"])
	population.people[chosen]["citizen_id"]=7
	officer.position=(population.people[chosen]["body"] as Node3D).position
	debts.assess(7,80)
	open_citizen_contact()
	assert(citizen_target==chosen)
	collect_current_debt()
	assert(debts.receipts.is_empty())
	query_citizen("documents")
	query_citizen("database")
	assert(field_debt_button.visible and not field_debt_button.disabled)
	var due:=debts.balance(7)
	var before_rep:=career.reputation
	collect_current_debt()
	assert(debts.balance(7)==0 and debts.collected==due and field_debt_button.disabled and career.reputation==before_rep+3)
	collect_current_debt()
	assert(debts.receipts.size()==1 and fine_total==old_fines and career.balance==0 and career.reputation==before_rep+3)
	for viewport_size in [Vector2(1280,720),Vector2(1664,720),Vector2(1920,720)]:
		layout_tablet(viewport_size)
		assert(not field_debt_button.get_global_rect().intersects(citizen_log_button.get_global_rect()))
	request_or_handoff("citizen")
	assert(field_support.active() and citizen_detain_button.disabled)
	finish_citizen("detain")
	assert(citizen_target==chosen and detentions_total==old_detentions)
	update_field_support(4.0)
	assert(not field_support.ready("citizen",7))
	update_field_support(1.0)
	assert(field_support.ready("citizen",7) and not citizen_detain_button.disabled)
	request_or_handoff("citizen")
	assert(citizen_target<0 and not field_support.active() and not field_officer.visible and detentions_total==old_detentions+1 and career.reputation==before_rep+18)
	assert(not (population.people[chosen]["body"] as Node3D).visible)
	(population.people[chosen]["body"] as Node3D).visible=true
	show_history()
	show_debt_history()
	assert(debt_history_view and tablet_title.text.contains("ВЗЫСКАНИЙ") and tablet_sum.text.contains(str(due)))
	close_tablet()
	population.people[chosen]["citizen_id"]=old_key
	career=old_career
	debts=old_debts
	citizens=old_citizens
	officer.position=old_officer
	detentions_total=old_detentions
	score=old_score
	update_hud()
	print("DEBT_SUPPORT_SMOKE_OK shared=true persistent=true no_duplicate=true field=5s pursuit=5s")
	return 32

func fast_patrol_reputation_smoke() -> int:
	assert(PursuitSession.BACKUP_DELAY==5.0 and FieldSupport.ARRIVAL_SECONDS==5.0 and DispatchMission.SERVICE_TIME==5.0)
	var probe:=CareerState.new()
	var c: Dictionary={"peak":55.0}
	assert(Rulebook.reputation_points(c,"speed")==2)
	c["peak"]=72.0
	assert(Rulebook.reputation_points(c,"speed")==7)
	c["peak"]=86.0
	assert(Rulebook.reputation_points(c,"speed")==12)
	assert(Rulebook.reputation_points(c,"insurance")==4 and Rulebook.reputation_points(c,"red_light")==7 and Rulebook.reputation_points(c,"alcohol")==12)
	var initial:=probe.reputation
	var gained:=probe.claim_reputation(8,"rule:insurance",4)+probe.claim_reputation(8,"rule:red_light",7)
	assert(gained==11 and probe.claim_reputation(8,"rule:insurance",4)==0)
	probe.register_event("case_correct",10,gained)
	assert(probe.reputation==initial+11)
	var restored:=CareerState.new()
	restored.restore(probe.serialize())
	assert(restored.reputation==probe.reputation and restored.claim_reputation(8,"rule:insurance",4)==0)
	assert(restored.claim_reputation(9,"rule:insurance",4)==4)
	restored.register_event("case_wrong")
	assert(restored.reputation==initial+6)
	restored.tick(CareerState.SHIFT_SECONDS)
	assert(not restored.settle(true).is_empty() and restored.start_shift())
	assert(restored.claim_reputation(8,"rule:insurance",4)==4)
	print("FAST_PATROL_REPUTATION_SMOKE_OK timers=5s silent_vehicle=true silent_foot=true severity=2/4/7/12 dedup=true persisted=true")
	return 15

func garage_access() -> bool:
	return not driving and no_open_cases() and not navigation.active and absf(patrol_car.speed)<0.05 and officer.position.distance_to(STATION_POINT)<14.0 and patrol_car.position.distance_to(STATION_POINT)<17.0

func show_garage() -> void:
	people_history_view=false
	if profession!="police" or profession_select.visible: return
	custody_history_view=false
	if not garage_access():
		notice="Вернитесь к синей метке участка, припаркуйте служебное авто и выйдите. До участка %.0f м."%officer.position.distance_to(STATION_POINT)
		update_hud()
		return
	garage_view=true
	debt_history_view=false
	career_view=false
	ranks_view=false
	career_finance_view=false
	career_extra_view=""
	dispatch_history_view=false
	history_open=true
	tablet_open=false
	clear_touches()
	update_hud()

func apply_fleet() -> void:
	var info: Dictionary=FleetState.VEHICLES[fleet.selected]
	patrol_car.max_forward=fleet.speed()
	patrol_car.acceleration=fleet.acceleration()
	patrol_car.brake_power=fleet.braking()
	patrol_car.steering_response=fleet.steering_response()
	patrol_car.traction=employment.personal_grip(climate.grip()) if employment.personal_driving else (climate.grip() if taxi.allowed(self) else fleet.grip(climate.grip()))
	if int(patrol_car.get_meta("fleet_index",-1))!=fleet.selected:
		patrol_car.rebuild_shell(art,int(info["style"]),String(info["plate"]),Color(String(info.get("paint","#e7e9e8"))))
		patrol_car.set_meta("fleet_index",fleet.selected)
	ProfessionArt.coachwork(self,patrol_car,"police")

func select_fleet(index: int) -> void:
	if not garage_view or not garage_access() or not fleet.choose(index,career.rank_index):
		return
	apply_fleet()
	notice="Назначен автомобиль: "+String(FleetState.VEHICLES[index]["name"])
	if not test_mode and not preview_mode:
		save_profile()
	update_hud()

func buy_upgrade(index: int) -> void:
	if not garage_view or not garage_access() or not fleet.purchase(index,career):
		return
	apply_fleet()
	notice="Улучшение установлено."
	if not test_mode and not preview_mode:
		save_profile()
	update_hud()

func refresh_garage() -> void:
	tablet_title.text="УЧАСТОК · СЛУЖЕБНЫЙ ГАРАЖ"
	var access:=garage_access()
	var lines: Array[String]=["Доступ определяется званием. Смена автомобиля бесплатна.","Текущий автомобиль: "+String(FleetState.VEHICLES[fleet.selected]["name"])]
	for i in range(fleet_buttons.size()):
		var info: Dictionary=FleetState.VEHICLES[i]
		var available:=fleet.unlocked(i,career.rank_index)
		var b:=fleet_buttons[i]
		b.visible=true
		b.disabled=not access or not available or i==fleet.selected
		var badge: String=" ✓" if i==fleet.selected else (" · ур. %d"%(int(info["rank"])+1) if not available else "")
		b.text="%s%s\n%.0f км/ч · %.1f м/с²"%[String(info["name"]),badge,float(info["speed"])*3.6,float(info["accel"])]
		if i==fleet.selected:
			lines.append("Макс. скорость: %.0f км/ч · Базовый разгон: %.1f м/с²"%[float(info["speed"])*3.6,float(info["accel"])])
	for i in range(upgrade_buttons.size()):
		var info: Dictionary=FleetState.UPGRADES[i]
		var b:=upgrade_buttons[i]
		b.visible=true
		b.disabled=not access or fleet.owns(i) or career.balance<int(info["price"])
		b.text=String(info["name"])+(" ✓" if fleet.owns(i) else " · %d AZN"%int(info["price"]))
	lines.append("Двигатель: +0.8 м/с² · Тормоза: +2 м/с².")
	lines.append("Шины: +0.08 к сцеплению на мокрой дороге (до 1.0). Руль: быстрее реакция.")
	lines.append("Улучшения действуют на весь автопарк; ограничения безопасности сохраняются.")
	tablet_result.text="\n".join(lines)
	tablet_sum.text="Личный баланс: %d AZN · Разгон %.1f м/с² · Торможение %.0f м/с²"%[career.balance,fleet.acceleration(),fleet.braking()]

func toggle_rank_list() -> void:
	career_finance_view=false
	career_extra_view=""
	ranks_view=not ranks_view
	refresh_tablet()

func toggle_finance_view() -> void:
	ranks_view=false
	career_extra_view=""
	career_finance_view=not career_finance_view
	refresh_tablet()

func toggle_career_extra(view: String) -> void:
	ranks_view=false
	career_finance_view=false
	career_extra_view="" if career_extra_view==view else view
	refresh_tablet()

func select_specialty(index: int) -> void:
	if profession!="police" or employment.personal_driving or not career_view or career_extra_view!="specialty" or not no_open_cases() or not career.plan_specialty(index):
		return
	if not test_mode and not preview_mode:
		save_profile()
	refresh_tablet()

func refresh_awards_view() -> void:
	tablet_title.text="СЛУЖЕБНЫЕ НАГРАДЫ И СТАТИСТИКА"
	var stats: Dictionary=career.service_stats
	var lines: Array[String]=["Учёт с v0.16.3: решений %d · вызовов %d · погонь %d · ошибок %d"%[stats["cases"],stats["calls"],stats["chases"],stats["mistakes"]],"Смены %d · без ошибок %d · задания %d · доходы %d AZN · расходы %d AZN"%[stats["shifts"],stats["clean"],stats["objectives"],stats["income"],stats["expenses"]],""]
	var pending:=career.pending_awards()
	for award in CareerState.AWARDS:
		var id:=String(award["id"])
		var progress:=mini(int(stats.get(award["stat"],0)),int(award["target"]))
		var mark: String="✓ Получена" if career.earned_awards.has(id) else ("К выплате" if pending.has(id) else "%d/%d"%[progress,int(award["target"])])
		lines.append("%s · %s · +%d AZN"%[String(award["name"]),mark,int(award["bonus"])])
	tablet_result.text="\n".join(lines)
	tablet_sum.text="Награды: %d/%d · Новые премии после смены: %d AZN"%[career.earned_awards.size(),CareerState.AWARDS.size(),career.award_value(pending)]

func refresh_specialty_view() -> void:
	tablet_title.text="НАПРАВЛЕНИЯ СЛУЖБЫ"
	var lines: Array[String]=["Выбор действует со следующей смены. Текущие задания и надбавка не меняются."]
	for i in range(specialty_buttons.size()):
		var spec: Dictionary=CareerState.SPECIALTIES[i]
		var b:=specialty_buttons[i]
		b.visible=true
		b.disabled=not career.specialty_available(i) or i==career.specialty
		b.text=String(spec["name"])+(" ✓" if i==career.specialty else "")
		terminal_style(b,"selected" if i==career.specialty else "default")
		var required: Dictionary=CareerState.RANKS[int(spec["rank"])]
		var missing: String="Доступно" if career.specialty_available(i) else ("Нужно: %s, %d XP, реп. %d"%[required["name"],required["xp"],spec["rep"]])
		lines.append("%s · %s · надбавка %d AZN"%[spec["name"],missing,spec["allowance"]])
	lines.append("Текущий профиль: "+String(CareerState.SPECIALTY_DETAIL[career.shift_specialty]))
	if career.specialty!=career.shift_specialty: lines.append("Следующий профиль: "+String(CareerState.SPECIALTY_DETAIL[career.specialty]))
	if career.shift_specialty>0: lines.append(career.specialty_progress_text())
	lines.append("При снижении репутации ниже порога следующая смена начинается в общем патруле.")
	tablet_result.text="\n".join(lines)
	tablet_sum.text="Текущее: %s · Следующая смена: %s"%[CareerState.SPECIALTIES[career.shift_specialty]["name"],CareerState.SPECIALTIES[career.specialty]["name"]]
	career_start_button.visible=not career.active
	career_start_button.text="Начать смену"
	career_start_button.disabled=not no_open_cases() or (not test_mode and not preview_mode and not employment.at(self,"police"))

func refresh_finance_view() -> void:
	tablet_title.text="ЛИЧНЫЕ ФИНАНСЫ · %s"%career.rank_name()
	var lines: Array[String]=["Последние операции с v0.16.0 (игровые AZN)."]
	if career.wallet_history.is_empty():
		lines.append("Новых начислений или расходов пока нет.")
	for i in range(career.wallet_history.size()-1,maxi(-1,career.wallet_history.size()-8),-1):
		var item: Dictionary=career.wallet_history[i]
		var amount:=int(item["amount"])
		var sign_text: String="+" if amount>=0 else ""
		lines.append("Смена %d · %s · %s%d AZN · Остаток %d"%[int(item["shift"]),String(item["description"]),sign_text,amount,int(item["balance"])])
	tablet_result.text="\n".join(lines)
	tablet_sum.text="Личный баланс: %d AZN · Штрафы не зачисляются на личный счёт."%career.balance

func refresh_rank_list() -> void:
	tablet_title.text="КАРЬЕРНАЯ ЛЕСТНИЦА · 15 СТУПЕНЕЙ"
	var lines: Array[String]=[]
	for i in range(8):
		var left: Dictionary=CareerState.RANKS[i]
		var one: String="%02d %s %s · %d XP"%( [i+1,"✓" if i<=career.rank_index else "·",left["name"],left["xp"]])
		if i+8<CareerState.RANKS.size():
			var right: Dictionary=CareerState.RANKS[i+8]
			one+="       |       %02d %s %s · %d XP"%[i+9,"✓" if i+8<=career.rank_index else "·",right["name"],right["xp"]]
		lines.append(one)
	tablet_result.text="\n".join(lines)
	tablet_sum.text="Текущее: %s · Следующее: %s"%[career.rank_name(),career.next_rank_text()]

func garage_smoke() -> int:
	assert(CareerState.RANKS.size()==15)
	var probe:=CareerState.new()
	probe.restore({"rank_index":5,"xp":1500,"reputation":85,"balance":420,"shift_salary":250})
	assert(probe.rank_index==9 and probe.balance==420 and probe.shift_salary==250)
	var restored:=CareerState.new()
	restored.restore(probe.serialize())
	assert(restored.rank_index==9 and restored.xp==1500)
	var fresh:=CareerState.new()
	fresh.xp=25000
	fresh.reputation=95
	fresh.promote()
	assert(fresh.rank_index==14)
	var state:=FleetState.new()
	assert(state.choose(0,0) and not state.choose(1,0))
	assert(state.choose(1,3) and state.selected==1)
	assert(not state.choose(2,5) and state.choose(2,6))
	assert(not state.purchase(0,fresh))
	fresh.balance=300
	assert(state.purchase(0,fresh) and fresh.balance==120 and not state.purchase(0,fresh))
	assert(state.purchase(1,fresh) and fresh.balance==0)
	assert(absf(state.acceleration()-5.6)<0.001 and state.braking()==14.0)
	var copy:=FleetState.new()
	copy.restore(state.serialize(),6)
	assert(copy.selected==2 and copy.engine and copy.brakes)
	copy.restore(state.serialize(),0)
	assert(copy.selected==0)
	assert(is_instance_valid(station_root) and walkable(STATION_POINT))
	var old_fines:=fine_total
	var old_balance:=career.balance
	officer.position=Vector3(-80,0.15,80)
	show_garage()
	assert(not garage_view)
	officer.position=STATION_POINT
	patrol_car.position=Vector3(7.8,0.08,-17.0)
	patrol_car.rotation.y=0.0
	patrol_car.speed=0.0
	career.xp=maxi(career.xp,1600)
	career.reputation=85
	career.promote()
	career.balance=old_balance+300
	show_garage()
	assert(garage_view and history_open and garage_access())
	var old_pos:=patrol_car.position
	select_fleet(2)
	assert(fleet.selected==2 and patrol_car.max_forward==27.0 and patrol_car.position==old_pos)
	buy_upgrade(0)
	buy_upgrade(1)
	assert(career.balance==old_balance and patrol_car.brake_power==14.0 and fine_total==old_fines)
	assert(absf(patrol_car.acceleration-5.6)<0.001)
	buy_upgrade(0)
	assert(career.balance==old_balance)
	close_tablet()
	show_career()
	toggle_rank_list()
	assert(ranks_view and tablet_result.text.contains("Начальник дорожной полиции"))
	close_tablet()
	assert(not ranks_view and not garage_view)
	print("GARAGE_SMOKE_OK ranks=",CareerState.RANKS.size()," fleet=",FleetState.VEHICLES.size()," upgrades=",FleetState.UPGRADES.size()," wallet=",career.balance)
	return 28

func build_uniform_details() -> void:
	duty_vest=Node3D.new()
	officer.add_child(duty_vest)
	var yellow:=art.material(Color("#d9d75a"),0.86)
	var silver:=art.material(Color("#c2d0d4"),0.5,0.12)
	for side in [-1,1]:
		art.cube(duty_vest,Vector3(float(side)*0.13,1.15,0.17),Vector3(0.19,0.50,0.055),yellow)
		art.cube(duty_vest,Vector3(float(side)*0.13,1.15,-0.17),Vector3(0.19,0.50,0.055),yellow)
	for z in [-0.20,0.20]:
		art.cube(duty_vest,Vector3(0,1.02,z),Vector3(0.47,0.065,0.035),silver)
		duty_vest.visible=false
	operational_uniform=Node3D.new()
	officer.add_child(operational_uniform)
	var armor:=art.material(Color("#172b3a"),0.93)
	var pocket:=art.material(Color("#384954"),0.9)
	art.cube(operational_uniform,Vector3(0,1.15,0.18),Vector3(0.45,0.48,0.095),armor)
	art.cube(operational_uniform,Vector3(0,1.15,-0.18),Vector3(0.45,0.48,0.095),armor)
	for side in [-1,1]:
		art.cube(operational_uniform,Vector3(side*0.13,1.04,-0.25),Vector3(0.19,0.17,0.055),pocket)
	ceremonial_uniform=Node3D.new()
	officer.add_child(ceremonial_uniform)
	var gold:=art.material(Color("#d7b55d"),0.54,0.2)
	art.cube(ceremonial_uniform,Vector3(0,1.15,-0.18),Vector3(0.44,0.49,0.065),art.material(Color("#17283a"),0.92))
	art.cube(ceremonial_uniform,Vector3(0,1.18,-0.225),Vector3(0.035,0.44,0.018),gold)
	for side in [-1,1]:
		art.cube(ceremonial_uniform,Vector3(side*0.17,1.34,-0.23),Vector3(0.10,0.038,0.018),gold)
	medal_rack=Node3D.new()
	ceremonial_uniform.add_child(medal_rack)
	operational_uniform.visible=false
	ceremonial_uniform.visible=false
	for arm in arms:
		var marks:=Node3D.new()
		arm.add_child(marks)
		marks.position=Vector3(0,0.07,0)
		rank_marks.append(marks)

func refresh_uniform() -> void:
	duty_vest.visible=profession=="police" and uniform_variant==1
	operational_uniform.visible=profession=="police" and uniform_variant==2
	ceremonial_uniform.visible=profession=="police" and uniform_variant==3
	if shown_medals!=career.earned_awards.size():
		shown_medals=career.earned_awards.size()
		for child in medal_rack.get_children():
			medal_rack.remove_child(child)
			child.queue_free()
		for k in range(mini(6,shown_medals)):
			var at:=Vector3(-0.15+float(k%3)*0.054,1.27-float(k/3)*0.09,-0.23)
			var ribbon:=art.material([Color("#427bad"),Color("#c57a42"),Color("#569d7a")][k%3],0.8)
			art.cube(medal_rack,at,Vector3(0.041,0.036,0.018),ribbon)
			art.oval(medal_rack,at+Vector3(0,-0.039,0),Vector3(0.037,0.040,0.018),art.material(Color("#d7b55d"),0.52,0.32))
	if shown_rank==career.rank_index:
		return
	shown_rank=career.rank_index
	for board in rank_marks:
		for child in board.get_children():
			board.remove_child(child)
			child.queue_free()
		art.cube(board,Vector3(0,0,0),Vector3(0.15,0.045,0.21),art.material(Color("#22364b"),0.86))
		if shown_rank==0:
			continue
		var metal:=art.material(Color("#a8bfcb") if shown_rank<6 else (Color("#e1bf68") if shown_rank<11 else Color("#f0da95")),0.45,0.35)
		var count:=shown_rank if shown_rank<6 else (shown_rank-5 if shown_rank<11 else shown_rank-10)
		for k in range(count):
			var at:=Vector3(0,0.035,-0.074+float(k)*0.036)
			if shown_rank<6:
				art.cube(board,at,Vector3(0.12,0.022,0.015),metal)
			else:
				var size_value:=0.055 if shown_rank<11 else 0.080
				var cross_a:=art.cube(board,at,Vector3(size_value,0.020,0.016),metal)
				cross_a.rotation.y=PI*0.25
				var cross_b:=art.cube(board,at,Vector3(size_value,0.020,0.016),metal)
				cross_b.rotation.y=-PI*0.25
		if shown_rank>=11:
			for side in [-1,1]:
				art.cube(board,Vector3(side*0.066,0.030,0),Vector3(0.012,0.016,0.19),metal)

func eligible_interior() -> String:
	if driving or tablet_open or history_open or profession_select.visible or radio_panel.visible or not no_open_cases() or taxi.active():
		return ""
	return interiors.nearby(officer.position,STATION_POINT,profession=="police")

func toggle_station(animate:=false) -> void:
	if animate and service_door.hot(): return
	if tablet_open or history_open or driving or profession_select.visible: return
	var destination: String
	if indoors:
		if not interiors.at_exit(officer.position,station): return
		destination=String(ServiceInteriors.TITLES[interiors.active])
		indoors=false
		interiors.leave(station)
		officer.position=station_return
		yaw=interiors.outside_yaw
		notice="Вы вышли наружу через тот же вход."
	else:
		var access:=eligible_interior()
		if access.is_empty(): return
		station_return=officer.position
		interiors.outside_yaw=yaw
		selected=-1
		indoors=true
		officer.position=interiors.arrive(access,station)
		yaw=0.0
		destination=String(ServiceInteriors.TITLES[access])
		notice="Вход: "+destination+". Выход отмечен у двери."
	officer.rotation.y=yaw
	first_person=false
	pitch=0.25
	camera_distance=4.2 if indoors else 6.5
	clear_touches()
	apply_climate()
	update_camera(1.0)
	update_hud()
	if animate: service_door.show_door(destination,indoors)

func station_interact() -> void:
	if not indoors or tablet_open or history_open: return
	var zone:=interiors.area(officer.position,station)
	if zone<0: return
	interiors.last_action=zone
	interiors.brief_count+=1
	var group:=interiors.active
	if group=="police":
		match zone:
			0:
				career.promote()
				career.last_review_shift=maxi(career.last_review_shift,career.shift_number)
				refresh_uniform()
				notice="Рапорт смены %d: %d проверок, %d вызовов. Звание: %s."%[career.shift_number,career.correct_cases,career.calls_done,career.rank_name()]
				interiors.briefing=notice
				if not test_mode and not preview_mode: save_profile()
				show_career()
			1:
				show_history()
				dispatch_history_view=true
				refresh_tablet()
			2:
				uniform_variant=posmod(uniform_variant+1,UNIFORM_NAMES.size())
				refresh_uniform()
				notice="Форма: "+String(UNIFORM_NAMES[uniform_variant])
				if not test_mode and not preview_mode: save_profile()
				update_hud()
		return
	if group=="medical":
		if zone==0:
			interiors.briefing="Регистратура: в палате %d пациента. Завершено выездов скорой: %d."%[interiors.patient_rows.size(),taxi.medical_jobs]
		else:
			interiors.briefing="Посещение: подходите со стороны прохода и не загораживайте койки. Лечение здесь не проводится."
	elif group=="fire":
		if zone==0:
			interiors.briefing="В шкафчиках форма и каски. " + ("Набор пожарного установлен: 2,5 сек. на месте." if employment.upgrades.get("fire",false) else "Стандартный набор: 4 сек. на месте.")
		else:
			interiors.briefing="Резервная машина в боксе. На выезд берите служебную машину у наружной стойки. Выездов: %d."%taxi.fire_jobs
	notice=interiors.briefing
	update_hud()

func refresh_station_board() -> void:
	# Read-only authoritative lifecycle, not an independent queue or accept/cancel path.
	var onduty: bool=career.active and career.player_on_duty and profession=="police"
	var duty: String=("СМЕНА №%d · %s"%[career.shift_number,career.rank_name()]) if onduty else "ВНЕ СМЕНЫ · РЕЖИМ ПРОСМОТРА"
	var current: String="Новых вызовов нет" if onduty else "Вызовы доступны только на смене"
	if onduty:
		if social_dispatch.offered() or social_dispatch.active():
			# Reporter line only; no subject ID, active flag check, or claimed guilt.
			var public_kind: String=String(social_dispatch.call.get("kind",""))
			var headline: String=String(SocialDispatch.LABELS.get(public_kind,"Городской вызов"))
			current=("Сообщение: " if social_dispatch.offered() else "Принят: ")+headline
		elif dispatch.active():
			var step: String=String({"offered":"Ожидает ответа","enroute":"В пути","secure":"На месте","survey":"Осмотр","decision":"Решение","service":"Работа служб"}.get(dispatch.phase,"Обрабатывается"))
			current=step+" · "+String(DispatchMission.CATALOG[dispatch.kind]["name"])
		elif service_radio.active() and service_radio.aid_role=="police":
			var aid: String=String({"outbound":"в пути","assist":"на месте","board":"помогает","return":"возвращается"}.get(service_radio.phase,"на связи"))
			current="Экипаж поддержки · "+aid
		elif not zone_events.running.is_empty():
			var index_of_latest: float=-INF
			var latest: String=""
			for row in zone_events.running.values():
				if zone_events.clock<float(row.get("until",0.0)) and float(row.get("until",0.0))>index_of_latest:
					index_of_latest=float(row["until"])
					latest=String(row.get("name",""))
			if not latest.is_empty(): current="Город · "+latest
	var allowed_types: Array[String]=[]
	for scenario in DispatchMission.CATALOG:
		allowed_types.append(String(scenario["name"]))
	var recent: Array[String]=[]
	for i in range(dispatch_log.size()-1,maxi(-1,dispatch_log.size()-3),-1):
		var record: Dictionary=dispatch_log[i]
		var kind: String=String(record.get("type",""))
		if kind not in allowed_types: kind="Дорожный вызов"
		var result: String=String(record.get("result",""))
		if result not in ["Выполнен","Не выполнен","Отклонён"]: result="Закрыт"
		recent.append("№%03d  %s · %s"%[clampi(int(record.get("id",0)),0,999999),kind,result])
	station.board_update(duty,current,recent)

func refresh_interior_controls() -> void:
	if not indoors:
		var access:=eligible_interior()
		station_button.visible=not access.is_empty()
		station_button.disabled=false
		if station_button.visible:
			station_button.text={"police":"Войти в участок","medical":"Войти в больницу","fire":"Войти в депо"}[access]
		station_action_button.visible=false
		return
	var region:=interiors.area(officer.position,station)
	var active:=interiors.active
	station_button.visible=interiors.at_exit(officer.position,station) and not tablet_open and not history_open
	station_button.disabled=false
	station_button.text="Выйти наружу"
	station_action_button.visible=region>=0 and not tablet_open and not history_open
	station_action_button.disabled=false
	if station_action_button.visible:
		station_action_button.text=String(interiors.area_data(region,station)["action"])
	for b in [target_button,stop_button,doc_button,garage_button,career_button,history_button,dispatch_request_button,enter_button]:
		b.visible=false
	status.text=ServiceInteriors.TITLES.get(active,"Интерьер")
	if active=="police":
		status.text+=" · "+career.rank_name()
		refresh_station_board()
	evidence.text={"police":"Рапорт и звания · журнал вызовов · раздевалка","medical":"Регистратура слева · палата справа","fire":"Гаражный бокс слева · экипировка справа"}.get(active,"Выход у входной двери")
	if region>=0:
		evidence.text=String(interiors.area_data(region,station)["name"])
		if region==interiors.last_action and not interiors.briefing.is_empty(): evidence.text+="\n"+interiors.briefing

func refresh_station_hud() -> void:
	refresh_uniform()
	overlay.indoors=indoors
	overlay.interior_kind=interiors.active
	var local:=officer.position-interiors.origin(station)
	overlay.interior_pos=Vector2(local.x,local.z)
	overlay.response_visible=response_id>=0
	if response_id>=0:
		var n:=cars[response_id]["node"] as Node3D
		overlay.response_pos=Vector2(n.position.x,n.position.z)
		if response_role!="return":
			evidence.text+="\n"+response_name(response_role)+(": на месте" if response_arrived else ": %.0f м"%officer.position.distance_to(n.position))
	if field_support.active():
		overlay.response_visible=true
		var marker:=field_officer.position if field_officer.visible else officer.position
		overlay.response_pos=Vector2(marker.x,marker.z)
		evidence.text+="\n"+field_status()


func response_name(role: String) -> String:
	return {"backup":"Экипаж ДПС","tow":"Эвакуатор","ambulance":"Скорая помощь","fire":"Пожарная служба"}.get(role,"Помощь водителю")

func make_emergency_unit(role: String) -> Node3D:
	var node:=Node3D.new()
	add_child(node)
	var medical:=role=="ambulance"
	var paint:=Color("#f1f2ef") if medical else Color("#be3239")
	art.make_vehicle(node,paint,1,false,"MED 01" if medical else "FIRE 01")
	var body_mat:=art.material(paint,0.55)
	var stripe:=art.material(Color("#db3b48") if medical else Color("#f3c64c"),0.65)
	art.cube(node,Vector3(0,1.38,0.86),Vector3(1.82,1.45,2.50),body_mat)
	for side in [-1,1]:
		art.cube(node,Vector3(float(side)*0.925,1.26,0.86),Vector3(0.035,0.20,2.42),stripe)
		if medical:
			art.cube(node,Vector3(float(side)*0.95,1.73,0.85),Vector3(0.035,0.45,0.13),stripe)
			art.cube(node,Vector3(float(side)*0.95,1.73,0.85),Vector3(0.035,0.13,0.45),stripe)
		else:
			for j in range(5):
				art.cube(node,Vector3(float(side)*0.936,1.61,0.50+float(j)*0.24),Vector3(0.035,0.48,0.035),art.material(Color("#8b9195"),0.45,0.4))
	response_roof=attach_response_alert(node,"medical" if medical else "fire",2.37,0.74)
	response_beacon=response_roof.rig
	response_alarm=response_roof.audio
	return node

func attach_response_alert(vehicle: Node3D,role: String,height: float,z: float) -> Dictionary:
	var rig:=Node3D.new()
	rig.name="RoofEmergencyBar"
	rig.position=Vector3(0,height,z)
	vehicle.add_child(rig)
	art.cube(rig,Vector3(0,-0.13,0),Vector3(1.18,0.075,0.43),art.material(Color("#14222c"),0.72))
	var left:=StandardMaterial3D.new()
	left.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	left.emission_enabled=true
	var right: StandardMaterial3D=left.duplicate() as StandardMaterial3D
	art.cube(rig,Vector3(-0.30,0,0),Vector3(0.57,0.20,0.39),left).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	art.cube(rig,Vector3(0.30,0,0),Vector3(0.57,0.20,0.39),right).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var alarm:=AudioStreamPlayer3D.new()
	alarm.stream=patrol_car.siren_audio.stream
	alarm.unit_size=13.0
	alarm.max_distance=77.0
	alarm.volume_db=PatrolVehicle.siren_gain(dash.siren_mix)
	vehicle.add_child(alarm)
	return {"rig":rig,"left":left,"right":right,"audio":alarm,"role":role,"active":false}

func sync_response_alert(alert: Dictionary,active: bool) -> void:
	if alert.is_empty() or not is_instance_valid(alert.rig): return
	var phase:=fposmod(clock,0.8)
	var pulse:=active and fposmod(phase,0.2)<0.14
	PatrolVehicle.paint_lens(alert.left,Color("#ff222c") if alert.role=="medical" else Color("#0876ff"),pulse and phase<0.4)
	PatrolVehicle.paint_lens(alert.right,Color("#ff222c"),pulse and phase>=0.4)
	alert["active"]=active
	var alarm: AudioStreamPlayer3D=alert.audio
	if active and dash.siren_mix>0 and not test_mode and not preview_mode and alarm.global_position.distance_squared_to(camera.global_position)<77.0*77.0:
		if not alarm.playing: alarm.play()
	elif alarm.playing: alarm.stop()

func update_dispatched_alerts() -> void:
	for id in ambient_patrol_ids:
		if id<0 or id>=cars.size(): continue
		var job: Dictionary=crew_radio_jobs.get(id,{})
		var active: bool=not job.is_empty() and not job.has("arrival") and cars[id].state=="drive"
		if active and not dispatched_alerts.has(id):
			dispatched_alerts[id]=attach_response_alert(cars[id].node,"police",2.04,0.12)
		if dispatched_alerts.has(id): sync_response_alert(dispatched_alerts[id],active)

func spawn_response(role: String,target_index: int) -> bool:
	if role not in ["backup","tow","ambulance","fire"] or target_index<0 or target_index>=cars.size():
		return false
	if response_id>=0:
		if response_role!="return" or cars[response_id]["turning"]:
			return false
		remove_response()
	var target: Dictionary=cars[target_index]
	var target_body:=target["node"] as Node3D
	var goal: int=target["next_edge"] if target["turning"] else target["edge"]
	var best:=1.0e9
	var chosen: Dictionary={}
	var route_lengths: Dictionary={}
	for edge in roads.edges:
		var eid: int=edge["id"]
		for progress in [10.0,18.0,26.0,34.0,42.0,50.0]:
			var pose:=roads.edge_pose(eid,progress)
			var pos: Vector3=pose["position"]
			var d:=pos.distance_to(target_body.position)
			# Spawn beyond the arrival radius; a visible unit must actually approach the scene.
			var min_distance: float=24.0 if role=="backup" else 14.0
			if d<min_distance or pos.distance_to(officer.position)<13.0 or pos.distance_to(patrol_car.position)<12.0:
				continue
			var safe:=true
			for c in cars:
				if RoadNetwork.occupies(c,eid) and absf(float(c["s"])-progress)<GAP:
					safe=false
					break
			if not safe:
				continue
			var candidate: Dictionary={"id":cars.size(),"edge":eid,"s":progress,"next_edge":-1,"turning":false,"yield_offset":0.0}
			if not pose_clear(candidate,progress):
				continue
			var cycle: bool=eid==goal and not bool(target["turning"]) and float(progress)>float(target["s"])
			var route_key:=eid*2+int(cycle)
			if not route_lengths.has(route_key):
				route_lengths[route_key]=NavigationAssist.lane_route(roads,eid,goal,cycle).size()
			var cost:=float(route_lengths[route_key])*65.0+d
			if cost<best:
				best=cost
				chosen=candidate
	if chosen.is_empty():
		return false
	var node: Node3D
	if role=="backup":
		node=car_model(Color("#edf0f2"),true,1,"DPS UNIT")
		response_roof=attach_response_alert(node,"police",2.10,0.12)
		response_beacon=response_roof.rig
		response_alarm=response_roof.audio
	elif role=="tow":
		node=make_tow_truck()
	else:
		node=make_emergency_unit(role)
	chosen.merge({"node":node,"state":"drive","speed":0.0,"desired":16.0 if role in ["backup","ambulance","fire"] else 12.0,"peak":0.0,"personality":0,"hops":0,"turns":0,"red_light":false,"red_junction":-1,"service_role":role,"service_goal":-1,"service_edge":-1,"recheck_after":1.0e9,"plate":{"backup":"DPS UNIT","tow":"TOW 01","ambulance":"MED 01","fire":"FIRE 01"}[role]})
	cars.append(chosen)
	drive_obstacles.append(node)
	response_id=cars.size()-1
	response_role=role
	response_target=target_index
	response_arrived=false
	response_load=0.0
	update_car(chosen)
	return true

func make_tow_truck() -> Node3D:
	var node:=Node3D.new()
	add_child(node)
	var yellow:=art.material(Color("#e0ab38"),0.55)
	var steel:=art.material(Color("#424e57"),0.75)
	var glass:=art.material(Color("#385d73"),0.28)
	var rubber:=art.material(Color("#25292c"),0.92)
	art.cube(node,Vector3(0,0.48,0),Vector3(1.86,0.42,4.24),steel)
	art.cube(node,Vector3(0,1.18,-1.15),Vector3(1.87,1.42,1.76),yellow)
	art.cube(node,Vector3(0,1.54,-2.045),Vector3(1.61,0.60,0.045),glass)
	for side in [-1,1]:
		art.cube(node,Vector3(float(side)*0.95,1.53,-1.17),Vector3(0.045,0.56,1.14),glass)
		for z in [-1.36,1.34]:
			var wheel_mesh:=art.taper(node,Vector3(float(side)*0.91,0.36,z),0.34,0.34,0.23,rubber)
			wheel_mesh.rotation.z=PI*0.5
	art.cube(node,Vector3(0,0.76,0.96),Vector3(1.90,0.19,2.36),steel)
	for side in [-1,1]:
		art.cube(node,Vector3(float(side)*0.86,0.88,0.96),Vector3(0.13,0.11,2.26),yellow)
	for j in range(6):
		art.cube(node,Vector3(0,0.865,-0.08+float(j)*0.40),Vector3(1.63,0.025,0.07),yellow)
	art.cube(node,Vector3(0,1.96,-1.15),Vector3(0.95,0.15,0.30),art.material(Color("#ffb52a"),0.4,0.0,1.5))
	var l:=Label3D.new()
	l.text="ЭВАКУАТОР"
	l.position=Vector3(0,2.25,0.5)
	l.font_size=36
	l.pixel_size=0.008
	l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	node.add_child(l)
	return node

func prepare_response_route(c: Dictionary) -> void:
	if response_role=="return" or response_target<0 or response_target>=cars.size():
		return
	var target: Dictionary=cars[response_target]
	var goal: int=target["next_edge"] if target["turning"] else target["edge"]
	if int(c.get("service_goal",-1))==goal and int(c.get("service_edge",-1))==int(c["edge"]) and int(c["next_edge"])>=0:
		return
	var cycle: bool=c["edge"]==goal and not target["turning"] and float(c["s"])>float(target["s"])
	var path:=NavigationAssist.lane_route(roads,int(c["edge"]),goal,cycle)
	if not path.is_empty():
		c["next_edge"]=path[0]
	else:
		c["next_edge"]=roads.route_next(int(c["edge"]),int(c["id"]))
	c["service_goal"]=goal
	c["service_edge"]=c["edge"]

func update_response(dt: float) -> void:
	if response_id<0:
		return
	var c: Dictionary=cars[response_id]
	sync_response_alert(response_roof,response_role!="return" and not response_arrived)
	if response_role=="return":
		if clock>=response_retire_at and not c["turning"]:
			remove_response()
		return
	if response_target<0 or response_target>=cars.size():
		depart_response(response_role)
		return
	var target: Dictionary=cars[response_target]
	var n:=c["node"] as Node3D
	var body:=target["node"] as Node3D
	if response_role=="backup":
		response_arrived=n.position.distance_to(body.position)<18.0 and (not pursuit.active() or pursuit.backup_eta<=0.00001)
	else:
		if not response_arrived and not c["turning"] and n.position.distance_to(body.position)<12.0:
			response_arrived=true
			c["state"]="parked"
			c["speed"]=0.0
			response_load=3.0
			notice="%s: на месте происшествия."%response_name(response_role)
		elif response_arrived:
			response_load=maxf(0.0,response_load-dt)

func update_tow_service(dt: float) -> void:
	var result:=dispatch.tick(dt)
	if result!="":
		finish_dispatch(result)
		return
	if response_id<0 or response_role=="return":
		response_retry-=dt
		if response_retry<=0.0:
			response_retry=2.0
			spawn_response(dispatch.service_role(),dispatch.target)

func depart_response(role: String) -> void:
	if is_instance_valid(response_alarm): response_alarm.stop()
	if response_id<0 or response_role!=role:
		return
	var c: Dictionary=cars[response_id]
	c["state"]="drive"
	c["desired"]=12.0
	response_role="return"
	if is_instance_valid(response_beacon):
		response_beacon.visible=false
	response_target=-1
	response_arrived=false
	response_load=0.0
	response_retire_at=clock+5.0

func remove_response() -> void:
	response_roof.clear()
	if response_id<0:
		return
	# Only the final array element is a responder; all civilian indexes stay stable.
	assert(response_id==cars.size()-1)
	var c: Dictionary=cars[response_id]
	if c["turning"]:
		roads.release(int(roads.edges[int(c["edge"])]["to"]),int(c["id"]))
	var n:=c["node"] as Node3D
	drive_obstacles.erase(n)
	cars.pop_back()
	remove_child(n)
	n.queue_free()
	response_id=-1
	response_target=-1
	response_role=""
	response_beacon=null
	response_arrived=false
	response_load=0.0

func emergency_services_smoke() -> int:
	assert(DispatchMission.CATALOG.size()>=5)
	var checks:=0
	var count:=cars.size()
	if response_id>=0:
		remove_response()
	count=cars.size()
	for kind in [3,4]:
		var probe:=DispatchMission.new()
		assert(probe.begin(0,kind) and probe.priority_name()=="Срочный")
		assert(probe.act(false) and probe.remaining==120.0)
		assert(probe.act(true) and probe.act(true) and probe.act(true))
		assert(probe.phase=="decision" and probe.decision_options().size()==1)
		assert(probe.decide(probe.expected_decision(),true)=="accepted" and probe.remaining==5.0)
		assert(probe.tick(4.9)=="" and probe.tick(0.1)=="complete")
		var fixture:=isolate_service_fixture(0)
		var c: Dictionary=cars[0]
		c["state"]="incident"
		assert(dispatch.begin(0,kind))
		incident_scene.visible=true
		incident_damage.visible=false
		incident_medical.visible=kind==3
		incident_smoke.visible=kind==4
		dispatch_action()
		assert(dispatch.phase=="enroute")
		var role:=dispatch.service_role()
		assert(role==("ambulance" if kind==3 else "fire"))
		assert(response_id>=0 and response_role==role and is_instance_valid(response_beacon))
		var unit:=cars[response_id]["node"] as Node3D
		assert(not targetable(response_id))
		var prior_score:=score
		var prior_bonus:=dispatch_bonus
		var prior_done:=dispatch_done
		var prior_fines:=fine_total
		dispatch_action()
		dispatch_action()
		dispatch_action()
		assert(dispatch.phase=="decision")
		assert(dispatch_report_buttons[0].visible)
		assert(not dispatch_report_buttons[0].get_global_rect().intersects(dispatch_cancel_button.get_global_rect()))
		for i in range(1,dispatch_report_buttons.size()):
			assert(not dispatch_report_buttons[i].visible)
		report_dispatch(dispatch.expected_decision())
		assert(dispatch.phase=="service" and dispatch.remaining==5.0)
		update_dispatch(4.0)
		assert(dispatch.active() and dispatch_bonus==prior_bonus)
		update_dispatch(1.0)
		assert(not dispatch.active() and dispatch_done==prior_done+1 and fine_total==prior_fines)
		assert(dispatch_bonus==prior_bonus+int(DispatchMission.CATALOG[kind]["bonus"]))
		assert(score==prior_score+int(DispatchMission.CATALOG[kind]["points"]))
		assert(response_role=="return" and not response_beacon.visible and not incident_scene.visible)
		assert(dispatch_log.back()["service"]==response_name(role))
		restore_service_fixture(fixture)
		assert(response_id==-1 and cars.size()==count and not drive_obstacles.has(unit))
		c["state"]="drive"
		(c["node"] as Node3D).visible=true
		c["speed"]=0.0
		checks+=18
	print("EMERGENCY_SERVICES_SMOKE_OK scenarios=5 priority=true ambulance=true fire=true timer=5s cleanup=true")
	return checks

func multi_incident_smoke() -> int:
	assert(DispatchMission.CATALOG.size()==8 and not dispatch.active())
	var saved_primary: Dictionary=cars[0].duplicate(true)
	var saved_secondary: Dictionary=cars[1].duplicate(true)
	var primary_body:=cars[0]["node"] as Node3D
	var primary_pose:=primary_body.position
	var primary_visible:=primary_body.visible
	var fixture:=isolate_service_fixture(0)
	var first: Dictionary=cars[0]
	var second: Dictionary=cars[1]
	first["state"]="drive"
	first["recheck_after"]=0.0
	first["speed"]=0.0
	second["edge"]=0
	second["s"]=33.0
	second["state"]="drive"
	second["turning"]=false
	second["next_edge"]=-1
	second["yield_offset"]=0.0
	second["recheck_after"]=0.0
	second["speed"]=0.0
	clear_lane_change(second)
	var second_body:=second["node"] as Node3D
	second_body.visible=true
	update_car(second)
	var pair_ids: Array[int]=[0,1]
	assert(incident_pair(pair_ids)==Vector2i(0,1))
	var pose_a:=primary_body.position
	var pose_b:=second_body.position
	assert(begin_city_incident(0,DispatchMission.MULTI_CRASH,1))
	assert(incident_secondary==1 and incident_secondary_marker.visible and incident_damage.visible)
	assert(first["state"]=="incident" and second["state"]=="incident")
	assert(primary_body.position==pose_a and second_body.position==pose_b)
	var before:=dispatch_bonus
	cancel_dispatch()
	assert(not dispatch.active() and incident_secondary==-1 and not incident_secondary_marker.visible)
	assert(first["state"]=="drive" and second["state"]=="drive" and dispatch_bonus==before)
	first["recheck_after"]=0.0
	second["recheck_after"]=0.0
	assert(begin_city_incident(0,DispatchMission.MULTI_CRASH,1))
	dispatch_action()
	dispatch_action()
	dispatch_action()
	dispatch_action()
	assert(dispatch.phase=="decision" and dispatch.participant_count()==2)
	assert(dispatch_report_buttons[0].text.contains("2 авто"))
	assert(not dispatch_report_buttons[1].visible)
	report_dispatch(dispatch.expected_decision())
	assert(dispatch.phase=="service" and dispatch.remaining==5.0)
	update_dispatch(4.0)
	assert(first["state"]=="incident" and second["state"]=="incident")
	update_dispatch(1.0)
	assert(not dispatch.active() and incident_secondary==-1)
	assert(first["state"]=="impounded" and second["state"]=="impounded")
	assert(dispatch_bonus==before+160 and dispatch_log.back()["participants"]==2)
	assert(dispatch_log.back()["second_plate"]==second["plate"])
	remove_response()
	first["edge"]=0
	first["s"]=44.0
	first["state"]="drive"
	first["recheck_after"]=0.0
	primary_body.visible=true
	update_car(first)
	officer.position=primary_body.position+Vector3(2,0.16,0)
	assert(begin_city_incident(0,DispatchMission.ROADWORKS))
	assert(incident_roadwork.visible and not incident_secondary_marker.visible)
	dispatch_action()
	dispatch_action()
	dispatch_action()
	dispatch_action()
	report_dispatch(dispatch.expected_decision())
	assert(dispatch.phase=="service")
	update_dispatch(5.0)
	assert(not dispatch.active() and first["state"]=="drive" and not incident_roadwork.visible)
	assert(dispatch_bonus==before+240 and dispatch_log.back()["participants"]==1)
	cars[0]=saved_primary
	cars[1]=saved_secondary
	primary_body.position=primary_pose
	primary_body.visible=primary_visible
	restore_service_fixture(fixture)
	print("MULTI_INCIDENT_SMOKE_OK pair=true no_teleport=true cancel_cleanup=true roadworks=true timer=5s")
	return 18

func ambient_patrol_smoke() -> int:
	assert(not dispatch.active() and response_id<0)
	var count:=cars.size()
	# Exercise the same startup conversion using intact civilian slots.
	var first_index:=RoadNetwork.CIVILIAN_COUNT-AMBIENT_PATROL_COUNT
	for index in range(first_index,RoadNetwork.CIVILIAN_COUNT):
		var c: Dictionary=cars[index]
		# Prior scenarios may leave this civilian slot under enforcement.
		# Replenish it through the normal safe-lane admission before testing startup conversion.
		if c["state"]!="drive":
			impound_vehicle(c)
			c["impound_until"]=clock
			try_replace_impounded(c)
		assert(c["state"]=="drive" and (c["node"] as Node3D).visible)
	configure_city_traffic()
	assert(cars.size()==count and ambient_patrol_ids.size()==AMBIENT_PATROL_COUNT)
	configure_city_traffic()
	assert(ambient_patrol_ids.size()==AMBIENT_PATROL_COUNT)
	assert(driver_acceleration({"driver_style":0})<driver_acceleration({"driver_style":2}))
	assert(driver_following_gap({"speed":10.0,"driver_style":0})>driver_following_gap({"speed":10.0,"driver_style":2}))
	for index in ambient_patrol_ids:
		var c: Dictionary=cars[index]
		assert(is_ambient_patrol(c) and not targetable(index) and not incident_candidate(index))
		assert(not may_run_red(c))
		assert(drive_obstacles.has(c["node"]))
		var next:=ambient_next_edge(c)
		assert(roads.choices(int(c["edge"])).has(next))
	# Make the first patrol's target its current edge to verify cyclic progression.
	var unit: Dictionary=cars[ambient_patrol_ids[0]]
	var current:=int(unit["edge"])
	var goals: Array=unit["patrol_goals"]
	goals[0]=current
	unit["patrol_goal_index"]=0
	var visits:=int(unit["patrol_visits"])
	assert(roads.choices(current).has(ambient_next_edge(unit)))
	assert(int(unit["patrol_visits"])==visits+1)
	update_hud()
	assert(overlay.ambient_patrol_positions.size()==AMBIENT_PATROL_COUNT)
	# Test legal rerouting against a real incident occupying a possible exit.
	var entry:=0
	var options:=roads.choices(entry)
	assert(options.size()>=2)
	var blocked:=options[0]
	var fixture:=isolate_service_fixture(0)
	var incident: Dictionary=cars[0]
	incident["edge"]=blocked
	incident["s"]=25.0
	incident["state"]="incident"
	update_car(incident)
	assert(dispatch.begin(0,DispatchMission.ROADWORKS))
	var probe: Dictionary={"edge":entry,"state":"drive","id":-71}
	var alternative:=incident_detour(probe,blocked)
	assert(alternative!=blocked and options.has(alternative))
	assert(incident_detour({"edge":entry,"service_role":"ambient_patrol"},blocked)==blocked)
	dispatch.reset()
	restore_service_fixture(fixture)
	incident["state"]="drive"
	# A short actual integration run with both ambient units and all traffic.
	var steps:=0
	for k in range(400):
		advance_traffic(0.05)
		for index in ambient_patrol_ids:
			var c: Dictionary=cars[index]
			var body:=c["node"] as Node3D
			var pose:=car_pose(c,float(c["s"]))
			assert(body.position.distance_to(pose["position"])<0.02)
			assert(not c["red_light"] and c["state"]=="drive")
			steps+=1
	assert(cars.size()==count and response_id<0)
	print("AMBIENT_PATROL_SMOKE_OK units=2 cap=",count," driver_styles=3 detour=true ticks=",steps)
	return steps+17

func living_city_closure_smoke() -> int:
	var probe:=PedestrianPopulation.new()
	probe.varied_behavior=true
	assert(probe.walking_speed({"id":0})<probe.walking_speed({"id":1}))
	assert(probe.walking_speed({"id":1})<probe.walking_speed({"id":2}))
	assert(probe.walking_speed({"id":2},0.85)<probe.walking_speed({"id":2}))
	assert(probe.crossing_wait({"id":0})>29.0)
	var graph:=RoadNetwork.new()
	graph.prepare()
	var walker:=Node3D.new()
	var limb_a:=Node3D.new()
	var limb_b:=Node3D.new()
	add_child(walker)
	walker.add_child(limb_a)
	walker.add_child(limb_b)
	var start:=Vector3(0,0.16,0)
	var goal:=start+Vector3(16.6,0,0)
	walker.position=start
	probe.bodies.append(walker)
	probe.people.append({"id":0,"junction":0,"body":walker,"a":start,"b":goal,"progress":0.0,"crossing":false,"ready":0.0,"arms":[limb_a,limb_b],"legs":[limb_a,limb_b]})
	var emergency:=Node3D.new()
	var far_patrol:=Node3D.new()
	add_child(emergency)
	add_child(far_patrol)
	far_patrol.position=Vector3(500,0,500)
	emergency.position=(start+goal)*0.5+Vector3(0,0,18.0)
	emergency.rotation.y=0.0
	var priorities: Array[Node3D]=[emergency]
	var empty: Array[Dictionary]=[]
	var time:=0.0
	while graph.green(0,0,time):
		time+=0.5
	probe.tick(0.05,time,graph,empty,far_patrol,priorities)
	assert(probe.priority_deferrals==1 and not probe.people[0]["crossing"] and walker.position==start)
	emergency.rotation.y=PI
	probe.people[0]["ready"]=time
	probe.tick(0.05,time,graph,empty,far_patrol,priorities)
	assert(probe.people[0]["crossing"] and probe.junction_blocked(0))
	emergency.rotation.y=0.0
	for k in range(260):
		if not probe.people[0]["crossing"]:
			break
		probe.tick(0.05,time+0.05+float(k)*0.05,graph,empty,far_patrol,priorities)
	assert(probe.completed==1 and not probe.junction_blocked(0) and walker.position.distance_to(goal)<0.001)
	var motorist:=Node3D.new()
	add_child(motorist)
	var pose:=roads.edge_pose(0,24.0)
	motorist.position=pose["position"]
	motorist.rotation.y=pose["yaw"]
	var direction:=roads.direction_vector(int(roads.edges[0]["dir"]))
	emergency.position=motorist.position+direction*14.0
	emergency.rotation.y=motorist.rotation.y+PI
	var sample: Dictionary={"edge":0,"node":motorist}
	assert(oncoming_body(sample,emergency))
	emergency.rotation.y=motorist.rotation.y
	assert(not oncoming_body(sample,emergency))
	for n in [walker,motorist,emergency,far_patrol]:
		n.queue_free()
	print("PEDESTRIAN_PRIORITY_SMOKE_OK profiles=3 weather=true defer=true crossing_preserved=true oncoming=true")
	population.varied_behavior=true
	var count:=cars.size()
	var previous_hops:=route_transitions
	var checks:=0
	for k in range(800):
		advance_traffic(0.05)
		if k%20!=0:
			continue
		assert(cars.size()==count and not dispatch.active() and response_id<0)
		for car in cars:
			assert(is_finite(float(car["s"])) and is_finite(float(car["speed"])))
			assert(float(car["speed"])>=0.0 and float(car["speed"])<22.0)
			if car["state"]!="impounded":
				var n:=car["node"] as Node3D
				var frame:=car_pose(car,float(car["s"]))
				assert(n.position.distance_to(frame["position"])<0.02)
			if is_ambient_patrol(car):
				assert(not car["red_light"])
			checks+=3
	assert(ambient_patrol_ids.size()==AMBIENT_PATROL_COUNT and route_transitions>previous_hops)
	print("LIVING_CITY_STABILITY_SMOKE_OK ticks=800 vehicles=",count," transitions=",route_transitions-previous_hops)
	return checks+10

func isolate_service_fixture(target_index: int) -> Dictionary:
	# Test/preview fixture only: isolate unrelated traffic and place the incident on a long lane.
	assert(test_mode or preview_mode)
	remove_response()
	var saved: Dictionary={"others":{},"owners":roads.owners.duplicate(true),"patrol_pos":patrol_car.position}
	roads.owners.clear()
	for i in range(cars.size()):
		if i==target_index:
			continue
		var c: Dictionary=cars[i]
		var n:=c["node"] as Node3D
		saved["others"][i]={"state":c["state"],"until":c.get("impound_until",0.0),"pos":n.position,"visible":n.visible}
		c["state"]="impounded"
		c["impound_until"]=1.0e9
		n.position=Vector3(500,0,500)
		n.visible=false
	var target: Dictionary=cars[target_index]
	target["edge"]=0
	target["s"]=44.0
	target["next_edge"]=-1
	target["turning"]=false
	target["yield_offset"]=0.0
	clear_lane_change(target)
	update_car(target)
	var n:=target["node"] as Node3D
	officer.position=n.position+Vector3(2.0,0.16,0)
	patrol_car.position=Vector3(7.8,0.08,-17.0)
	incident_scene.position=n.position
	incident_scene.rotation.y=n.rotation.y
	return saved

func restore_service_fixture(saved: Dictionary) -> void:
	assert(test_mode or preview_mode)
	remove_response()
	roads.owners=saved["owners"]
	patrol_car.position=saved["patrol_pos"]
	for i in saved["others"]:
		var c: Dictionary=cars[i]
		var data: Dictionary=saved["others"][i]
		c["state"]=data["state"]
		c["impound_until"]=data["until"]
		var n:=c["node"] as Node3D
		n.position=data["pos"]
		n.visible=data["visible"]

func station_smoke() -> int:
	var before:=cars.size()
	officer.position=STATION_POINT
	var outside:=officer.position
	toggle_station()
	assert(indoors and station.root.visible and station.walkable(officer.position))
	assert(not dispatch_available() and closest()==-1)
	assert(not station.walkable(StationInterior.ORIGIN+Vector3(-4,0,-3)))
	assert(not station.walkable(StationInterior.ORIGIN+Vector3(0,0,-5.9)))
	officer.position=StationInterior.ORIGIN+Vector3(-7.5,0.16,-3.0)
	assert(station.zone(officer.position)==0)
	station_interact()
	assert(history_open and career_view)
	close_tablet()
	officer.position=StationInterior.ORIGIN+Vector3(0,0.16,-3.0)
	station_interact()
	assert(history_open and dispatch_history_view)
	close_tablet()
	officer.position=StationInterior.ORIGIN+Vector3(7.5,0.16,-3.0)
	var previous:=uniform_variant
	station_interact()
	assert(uniform_variant!=previous and duty_vest.visible==(uniform_variant==1))
	toggle_station()
	assert(indoors)
	officer.position=StationInterior.ENTRY
	toggle_station()
	assert(not indoors and not station.root.visible and officer.position==outside and cars.size()==before)
	assert(rank_marks.size()==2 and shown_rank==career.rank_index)
	# Physical backup uses the normal traffic integrator and is never selectable.
	var idx:=0
	var fixture:=isolate_service_fixture(idx)
	var target: Dictionary=cars[idx]
	target["state"]="parked"
	assert(spawn_response("backup",idx))
	assert(response_id==before and cars.size()==before+1)
	var unit:=cars[response_id]["node"] as Node3D
	var start:=unit.position
	var approached:=false
	for k in range(300):
		advance_traffic(0.05)
		if response_arrived:
			approached=true
			break
	assert(approached and unit.position.distance_to(start)>1.0)
	depart_response("backup")
	assert(response_role=="return")
	restore_service_fixture(fixture)
	target["state"]="drive"
	assert(response_id==-1 and cars.size()==before and not drive_obstacles.has(unit))
	print("STATION_SMOKE_OK zones=",StationInterior.ZONES.size()," ranks=",CareerState.RANKS.size()," physical_backup=",approached," fast_service=5s")
	return 22

func update_climate(dt: float) -> void:
	climate.tick(dt)
	patrol_car.traction=employment.personal_grip(climate.grip()) if employment.personal_driving else (climate.grip() if taxi.allowed(self) else fleet.grip(climate.grip()))
	navigation.speed_factor=climate.visibility_factor()
	climate_acc+=dt
	if climate_acc>=(1.5 if OS.get_name()=="Android" and effective_quality()==0 else 0.65) or sky_condition!=climate.condition():
		climate_acc=0.0
		apply_climate()

func set_model_lamps(root: Node3D,enabled: bool) -> void:
	var flag:=1 if enabled else 0
	if int(root.get_meta("climate_lamp_flag",-1))==flag:
		return
	root.set_meta("climate_lamp_flag",flag)
	var head_mat:=art.material(Color("#fff0c9"),0.22,0.05,2.5 if enabled else 0.0)
	var tail_mat:=art.material(Color("#bc3540"),0.25,0.0,1.4 if enabled else 0.0)
	for child in root.get_children():
		if child is MeshInstance3D and child.has_meta("weather_lamp"):
			child.material_override=head_mat if child.get_meta("weather_lamp")=="head" else tail_mat

func apply_climate() -> void:
	var day:=climate.daylight()
	var condition:=climate.condition()
	var cloud:=1.0 if condition==WorldClimate.CLEAR else 0.54
	var light:=day*cloud
	# Updating procedural sky resources can regenerate radiance. Quantize only sky tint.
	if sky_condition!=condition or absf(sky_day-day)>=0.045:
		sky_condition=condition
		sky_day=day
		sky_surface.sky_top_color=Color("#101b36").lerp(Color("#508cb6") if condition==WorldClimate.CLEAR else Color("#667783"),day)
		sky_surface.sky_horizon_color=Color("#26364c").lerp(Color("#d0e0e6") if condition==WorldClimate.CLEAR else Color("#b0bcc2"),day)
		sky_surface.ground_horizon_color=sky_surface.sky_horizon_color
		sky_surface.ground_bottom_color=Color("#242b33").lerp(Color("#79796b"),day)
		sky_updates+=1
	world_env.ambient_light_color=Color("#b0bfd3").lerp(Color("#c9dbe8"),day)
	world_env.ambient_light_energy=0.50+0.22*light
	sun_light.light_energy=0.10+0.88*light
	sun_light.light_color=Color("#b1c5ef").lerp(Color("#fff0d9"),day)
	var sun_step:=floori(climate.hour()*4.0)
	if sky_sun_step!=sun_step:
		sky_sun_step=sun_step
		sun_light.rotation_degrees=Vector3(-maxf(15.0,50.0*day),-34.0+(float(sun_step)*0.25-8.0)*7.0,0.0)
	sun_light.shadow_enabled=effective_quality()>0 and day>0.25
	world_env.fog_enabled=not indoors and condition!=WorldClimate.CLEAR
	world_env.fog_light_color=Color("#344656").lerp(Color("#b5c1c8"),day)
	world_env.fog_density=0.024 if condition==WorldClimate.FOG else (0.006 if condition==WorldClimate.RAIN else 0.0)
	art.update_road_surface(day,climate.wetness)
	patrol_car.traction=employment.personal_grip(climate.grip()) if employment.personal_driving else (climate.grip() if taxi.allowed(self) else fleet.grip(climate.grip()))
	navigation.speed_factor=climate.visibility_factor()
	var lamps_needed:=climate.lights_needed()
	update_street_lighting(lamps_needed)
	if is_instance_valid(patrol_car.head_beam):
		patrol_car.head_beam.visible=(climate.headlights() or patrol_car.high_beam) and not indoors
		patrol_car.head_beam.spot_range=64.0 if patrol_car.high_beam else (22.0 if condition==WorldClimate.FOG else 36.0)
		patrol_car.head_beam.rotation_degrees.x=-3.0 if patrol_car.high_beam else -7.0
		patrol_car.head_beam.light_energy=3.8 if patrol_car.high_beam else (1.75 if condition==WorldClimate.FOG else 2.0)
	if is_instance_valid(patrol_car.chassis):
		set_model_lamps(patrol_car.chassis,climate.headlights() or patrol_car.high_beam)
	patrol_car.beacon_enabled=effective_quality()>0 and not indoors and (day<0.6 or condition!=WorldClimate.CLEAR)
	for c in cars:
		if c["state"]!="impounded":
			var body:=c["node"] as Node3D
			var shell:=body.get_meta("chassis",body) as Node3D
			set_model_lamps(shell,lamps_needed and bool(c.get("lights",true)))
	overlay.rain_strength=1.0 if condition==WorldClimate.RAIN and not indoors else 0.0
	overlay.rain_count=10 if effective_ultra() else [20,32,48][effective_quality()]
	overlay.rain_redraw_rate=15.0 if effective_ultra() else [24.0,30.0,45.0][effective_quality()]
	overlay.queue_redraw()

func cycle_weather() -> void:
	climate.mode=posmod(climate.mode+1,WorldClimate.MODES.size())
	apply_climate()
	if not test_mode and not preview_mode:
		save_profile()
	update_hud()

func cycle_headlamps() -> void:
	if not driving:
		return
	patrol_car.high_beam=false
	climate.lamp_mode=posmod(climate.lamp_mode+1,3)
	apply_climate()
	if not test_mode and not preview_mode:
		save_profile()
	update_hud()

func refresh_climate_hud() -> void:
	weather_button.text="Погода: "+String(WorldClimate.MODES[climate.mode])
	headlamp_button.visible=driving and not indoors
	headlamp_button.text=["Фары: авто","Фары: ВКЛ","Фары: ВЫКЛ"][climate.lamp_mode]
	climate_label.visible=not indoors
	climate_label.text="%s  ·  %s%s"%[climate.time_text(),WorldClimate.NAMES[climate.condition()],"  ·  Скользко" if climate.wetness>0.25 else ""]

func climate_smoke() -> int:
	var checks:=0
	var probe:=WorldClimate.new()
	assert(probe.time_text()=="08:00" and probe.condition()==WorldClimate.CLEAR and probe.grip()==1.0)
	probe.elapsed=WorldClimate.DAY_SECONDS*23.0/24.0
	assert(probe.daylight()<0.1 and probe.headlights())
	probe.tick(100.0)
	assert(probe.hour()<3.0)
	probe.mode=2
	probe.tick(5.0)
	assert(probe.condition()==WorldClimate.RAIN and absf(probe.grip()-0.72)<0.001 and probe.traffic_factor()<0.85)
	probe.mode=3
	assert(probe.condition()==WorldClimate.FOG and probe.visibility_factor()<=0.70)
	probe.lamp_mode=2
	assert(not probe.headlights())
	var copy:=WorldClimate.new()
	copy.restore(probe.serialize())
	assert(copy.mode==3 and copy.lamp_mode==2 and is_equal_approx(copy.wetness,probe.wetness) and is_equal_approx(copy.hour(),probe.hour()))
	copy.mode=1
	copy.tick(30.0)
	assert(copy.grip()==1.0)
	# Actual manual physics: identical starting speed, longer wet stopping distance.
	var dry:=PatrolVehicle.new()
	var wet:=PatrolVehicle.new()
	add_child(dry)
	add_child(wet)
	dry.position=Vector3(3.25,0.08,-12.0)
	wet.position=dry.position
	dry.speed=12.0
	wet.speed=12.0
	wet.traction=0.72
	var start:=dry.position
	var empty: Array[Node3D]=[]
	for i in range(100):
		dry.step(0.0,0.0,true,0.025,empty)
		wet.step(0.0,0.0,true,0.025,empty)
		checks+=1
	assert(dry.speed==0.0 and wet.speed==0.0 and wet.position.distance_to(start)>dry.position.distance_to(start)*1.30)
	dry.queue_free()
	wet.queue_free()
	climate.elapsed=WorldClimate.DAY_SECONDS*22.0/24.0
	climate.mode=1
	climate.lamp_mode=0
	apply_climate()
	assert(patrol_car.head_beam.visible and not world_env.fog_enabled and sun_light.light_energy<0.2)
	climate.mode=2
	climate.tick(6.0)
	apply_climate()
	assert(world_env.fog_enabled and overlay.rain_strength>0.0 and patrol_car.traction<0.8 and navigation.speed_factor<=0.80)
	climate.mode=3
	apply_climate()
	assert(world_env.fog_enabled and is_equal_approx(world_env.fog_density,0.024) and overlay.rain_strength==0.0 and navigation.speed_factor<=0.70)
	climate.lamp_mode=2
	apply_climate()
	assert(not patrol_car.head_beam.visible)
	climate=WorldClimate.new()
	apply_climate()
	print("CLIMATE_SMOKE_OK night=true rain=true fog=true traction=true headlights=true persistence=true wet_stop_ratio=",wet.position.distance_to(start)/dry.position.distance_to(start))
	return checks+16

func priority_smoke() -> int:
	var graph:=RoadNetwork.new()
	graph.prepare()
	var walkers:=PedestrianPopulation.new()
	var unit:=PatrolVehicle.new()
	var civilian:=Node3D.new()
	var goal:=Node3D.new()
	add_child(unit)
	add_child(civilian)
	add_child(goal)
	var frame:=graph.edge_pose(0,8.0)
	unit.position=frame["position"]
	unit.rotation.y=frame["yaw"]
	frame=graph.edge_pose(0,26.0)
	civilian.position=(frame["position"] as Vector3)+graph.right_vector(int(graph.edges[0]["dir"]))*1.8
	civilian.rotation.y=frame["yaw"]
	frame=graph.edge_pose(0,54.0)
	goal.position=frame["position"]
	goal.rotation.y=frame["yaw"]
	var parked: Dictionary={"id":41,"node":civilian,"state":"drive","turning":false,"edge":0,"next_edge":-1,"s":26.0,"yield_offset":1.8}
	var target: Dictionary={"id":42,"node":goal,"state":"incident","turning":false,"edge":0,"next_edge":-1,"s":54.0}
	var sample: Array[Dictionary]=[parked,target]
	var assist:=NavigationAssist.new()
	assert(assist.start(graph,unit))
	for k in range(160):
		assist.tick(0.05,float(k)*0.05,graph,unit,sample,walkers,target,false)
	assert(assist.active and assist.s<26.0 and assist.passes==0)
	unit.siren_on=true
	var arrived:=""
	var checks:=0
	for k in range(280):
		arrived=assist.tick(0.05,8.0+float(k)*0.05,graph,unit,sample,walkers,target,false)
		assert(not unit.overlaps(unit.position,unit.rotation.y,civilian))
		assert(not unit.overlaps(unit.position,unit.rotation.y,goal))
		checks+=2
		if arrived=="arrived":
			break
	print("PRIORITY_PASS_DIAGNOSTIC arrived=",arrived," passes=",assist.passes," progress=",assist.s," lateral=",assist.lateral_offset)
	assert(arrived=="arrived" and assist.passes==1)
	# Red-signal override requires a siren, empty reserved junction and clear connector.
	var next: int=graph.choices(0)[0]
	var junction: int=graph.edges[0]["to"]
	var finish: float=graph.edges[0]["length"]
	frame=graph.edge_pose(0,finish)
	unit.position=frame["position"]
	unit.rotation.y=frame["yaw"]
	unit.speed=0.0
	unit.siren_on=false
	frame=graph.edge_pose(next,40.0)
	goal.position=frame["position"]
	goal.rotation.y=frame["yaw"]
	target["edge"]=next
	target["s"]=40.0
	sample.assign([target])
	var red_clock:=0.0
	while graph.green(junction,int(graph.edges[0]["dir"]),red_clock):
		red_clock+=0.5
	assert(assist.start(graph,unit))
	assist.tick(0.05,red_clock,graph,unit,sample,walkers,target,false)
	assist.tick(0.05,red_clock,graph,unit,sample,walkers,target,false)
	assert(not assist.turning and assist.priority_entries==0)
	unit.siren_on=true
	graph.reserve(junction,999)
	assist.tick(0.05,red_clock,graph,unit,sample,walkers,target,false)
	assert(not assist.turning and graph.owners[junction]==999)
	graph.release(junction,999)
	assist.tick(0.05,red_clock,graph,unit,sample,walkers,target,false)
	assert(assist.turning and assist.priority_entries==1 and graph.owners[junction]==NavigationAssist.OWNER)
	assist.stop(graph,unit,true)
	assert(graph.owners.is_empty())
	unit.queue_free()
	civilian.queue_free()
	goal.queue_free()
	print("PRIORITY_SMOKE_OK passed_yielding=1 red_priority=1 occupied_junction_blocked=true service_seconds=",DispatchMission.SERVICE_TIME)
	return checks+10

func build_outer_districts() -> void:
	# Lower-detail architecture outside the original downtown; no extra random calls.
	var steel:=art.material(Color("#566674"),0.75)
	var east_trim:=art.material(Color("#7db7bb"),0.68)
	var west_trim:=art.material(Color("#bd8852"),0.79)
	var glass:=art.material(Color("#456b80"),0.28,0.10)
	var concrete:=art.material(Color("#c3c7c4"),0.86)
	var lawn:=art.material(Color("#597c51"),0.92)
	for cx in RoadNetwork.SEGMENTS:
		for cz in RoadNetwork.Z_SEGMENTS:
			if absf(cx)<84.0 and absf(cz)<84.0:
				continue
			var center:=Vector3(cx,0,cz)
			if LanternPark.hosts_block(center):
				LanternPark.build(self,art)
				continue
			var district:=RoadNetwork.district(center)
			var eastern:=district=="Восточный округ"
			var western:=district=="Западный округ"
			var commercial:=district=="Деловой район" or eastern
			var industrial:=district=="Южная промзона" or western
			var park:=district=="Западный парк"
			art.cube(self,center+Vector3(0,0.07,0),Vector3(57,0.16,57),lawn if park else art.stone_mat)
			if park:
				for i in range(5):
					var point:=center+Vector3(-20.0+10.0*float(i),0,14.0)
					if not RoadNetwork.roadside_clear(point,2.2):
						continue
					vegetation_sites.append({"position":point,"radius":2.2})
					art.taper(self,point+Vector3(0,1.5,0),0.20,0.28,3.0,art.material(Color("#75594a"),0.9))
					art.oval(self,point+Vector3(0,3.7,0),Vector3(4.0,4.6,4.0),lawn)
				art.cube(self,center+Vector3(0,0.19,0),Vector3(48,0.12,4.2),concrete)
				art.cube(self,center+Vector3(0,1.7,-14),Vector3(16,3.2,10),concrete)
				art.cube(self,center+Vector3(0,3.4,-14),Vector3(17,0.25,11),steel)
			else:
				for i in range(3):
					var x:=float(cx)+float(i-1)*18.0
					var height:=5.5 if industrial else (21.0+float(i)*3.0 if commercial else 10.0+float(i)*2.0)
					var length:=23.0 if industrial else 15.5
					var wall: Material=steel if industrial else (glass if commercial else art.wall_mats[posmod(i+roundi(cx/42.0)+roundi(cz/42.0),art.wall_mats.size())])
					art.cube(self,Vector3(x,height*0.5,cz),Vector3(15.0,height,length),wall)
					art.cube(self,Vector3(x,height+0.22,cz),Vector3(15.7,0.44,length+0.7),concrete)
					# Distinct district silhouettes and colour accents, entirely inside the block.
					if eastern or western:
						var trim: Material=east_trim if eastern else west_trim
						art.cube(self,Vector3(x,height-0.75,cz-length*0.5-0.1),Vector3(14.8,0.65,0.2),trim)
						art.cube(self,Vector3(x,height+0.65,cz),Vector3(5.5,0.85,4.8),trim)
					if industrial:
						for bay in [-4.0,4.0]:
							art.cube(self,Vector3(x+bay,1.6,cz-length*0.5-0.08),Vector3(5.7,3.1,0.12),glass)
					else:
						for floor_id in range(floori(height/3.0)):
							var y:=1.6+float(floor_id)*3.0
							for side in [-1,1]:
								art.cube(self,Vector3(x,y,cz+side*(length*0.5+0.08)),Vector3(11.8,1.15,0.13),glass if not commercial else concrete)
			var sign_node:=Label3D.new()
			sign_node.text=district.to_upper()
			sign_node.position=center+Vector3(0,3.0,-27.0)
			sign_node.font_size=54
			sign_node.pixel_size=0.012
			sign_node.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			sign_node.modulate=Color("#e0f2ef")
			add_child(sign_node)

func expanded_city_smoke() -> int:
	assert(roads.nodes.size()==35 and roads.edges.size()==140 and cars.size()==RoadNetwork.CIVILIAN_COUNT)
	assert(population.people.size()==70)
	assert(RoadNetwork.district(Vector3.ZERO)=="Центр")
	assert(RoadNetwork.district(Vector3(-240,0,0))=="Западный округ")
	assert(RoadNetwork.district(Vector3(240,0,0))=="Восточный округ")
	assert(RoadNetwork.district(Vector3(-150,0,0))=="Западный парк")
	assert(RoadNetwork.district(Vector3(150,0,0))=="Деловой район")
	assert(RoadNetwork.district(Vector3(0,0,-150))=="Северный жилой район")
	assert(RoadNetwork.district(Vector3(0,0,150))=="Южная промзона")
	assert(walkable(Vector3(5,0.16,150)) and not walkable(Vector3(126,0.16,126)))
	assert(walkable(Vector3(252,0.16,0)) and walkable(Vector3(-252,0.16,0)))
	assert(not walkable(Vector3(280,0.16,0)))
	var probe:=PatrolVehicle.new()
	add_child(probe)
	var checks:=0
	var target_id:=-1
	var second_lanes:=0
	for edge_info in roads.edges:
		var eid: int=edge_info["id"]
		if int(edge_info["lane"])==1:
			second_lanes+=1
			target_id=eid
		for k in range(5):
			var sample:=roads.edge_pose(eid,float(edge_info["length"])*float(k)/4.0)
			assert(probe.road_clear(sample["position"],sample["yaw"]))
			checks+=1
		for out_id in roads.choices(eid):
			var length: float=roads.connectors[roads.connector_key(eid,out_id)]["length"]
			for k in range(9):
				var sample:=roads.connector_pose(eid,out_id,length*float(k)/8.0)
				assert(probe.road_clear(sample["position"],sample["yaw"]))
				checks+=1
	assert(second_lanes==24 and target_id>=0)
	# End-to-end route from original city to a new physical lane.
	var start_pose:=roads.edge_pose(12,16.0)
	probe.position=start_pose["position"]
	probe.rotation.y=start_pose["yaw"]
	var target_node:=Node3D.new()
	add_child(target_node)
	var target_pose:=roads.edge_pose(target_id,32.0)
	target_node.position=target_pose["position"]
	target_node.rotation.y=target_pose["yaw"]
	var target: Dictionary={"id":1000,"node":target_node,"state":"incident","turning":false,"edge":target_id,"next_edge":-1,"s":32.0}
	var isolated: Array[Dictionary]=[target]
	var walkers:=PedestrianPopulation.new()
	var graph:=RoadNetwork.new()
	graph.prepare()
	var assist:=NavigationAssist.new()
	assert(assist.start(graph,probe))
	var result:=""
	for i in range(6000):
		var previous:=probe.position
		result=assist.tick(0.05,float(i)*0.05,graph,probe,isolated,walkers,target,false)
		assert(probe.road_clear(probe.position,probe.rotation.y))
		assert(previous.distance_to(probe.position)<0.96 and not probe.overlaps(probe.position,probe.rotation.y,target_node))
		checks+=2
		if result=="arrived":
			break
	assert(result=="arrived" and graph.owners.is_empty())
	assert(probe.position.distance_to(target_node.position)<=7.6)
	probe.queue_free()
	target_node.queue_free()
	print("EXPANDED_CITY_SMOKE_OK junctions=",roads.nodes.size()," edges=",roads.edges.size()," extra_lanes=",second_lanes," traffic=",cars.size()," pedestrians=",population.people.size()," outer_route=",result)
	return checks+10

func clear_lane_change(c: Dictionary) -> void:
	c["change_to"]=-1
	c["change_progress"]=0.0

func try_lane_change(c: Dictionary) -> bool:
	if c["state"]!="drive" or c["turning"] or c.has("service_role") or c.get("fleeing",false) or float(c.get("yield_offset",0.0))>0.025:
		return false
	if int(c.get("change_to",-1))>=0 or clock<float(c.get("change_cooldown",0.0)):
		return false
	var id: int=c["edge"]
	var target:=roads.parallel(id)
	if target<0:
		return false
	var progress: float=c["s"]
	if progress<8.0 or float(roads.edges[id]["length"])-progress<20.0:
		return false
	var body:=c["node"] as Node3D
	if patrol_car.siren_on and body.position.distance_squared_to(patrol_car.position)<45.0*45.0:
		return false
	var obstructed:=false
	var cruise: float=c["desired"]
	for other in traffic_index.on_lane(id,cars):
		if other["id"]==c["id"] or not RoadNetwork.occupies(other,id):
			continue
		var ahead:=float(other["s"])-progress
		if ahead>0.0 and ahead<LANE_CHANGE_LOOKAHEAD and (other["state"]!="drive" or float(other["speed"])+3.0<cruise):
			obstructed=true
			break
	if not obstructed:
		return false
	# Reserve a conservative gap ahead and behind on the destination lane.
	for other in traffic_index.on_lane(target,cars):
		if other["id"]==c["id"] or not RoadNetwork.occupies(other,target):
			continue
		var gap:=float(other["s"])-progress
		var rear:=maxf(12.0,float(other["speed"])*1.1)
		if gap<17.0 and gap> -rear:
			return false
	# Check the whole lateral corridor before initiating.
	c["change_to"]=target
	for i in range(1,7):
		lane_change_checks+=1
		var fraction:=float(i)/6.0
		var pose:=car_pose(c,progress,0.0,fraction)
		if not patrol_car.road_clear(pose["position"],pose["yaw"]) or not pose_clear(c,progress,0.0,fraction):
			clear_lane_change(c)
			c["change_cooldown"]=clock+1.0
			return false
	c["change_progress"]=0.0
	c["next_edge"]=-1
	return true

func advance_lane_change(c: Dictionary,dt: float) -> void:
	# Continuous, bounded sideways movement while holding both lanes.
	var progress: float=c["s"]
	var old_fraction: float=c.get("change_progress",0.0)
	var fraction:=minf(1.0,old_fraction+dt/LANE_CHANGE_SECONDS)
	var stop_at:=minf(leader_limit(c),float(roads.edges[int(c["edge"])]["length"])-12.0)
	var limit:=minf(6.0*climate.traffic_factor(),sqrt(maxf(0.0,8.0*(stop_at-progress))))
	var speed:=move_toward(float(c["speed"]),limit,(7.0 if limit<float(c["speed"]) else 2.8)*dt)
	var candidate:=maxf(progress,minf(progress+speed*dt,stop_at))
	var pose:=car_pose(c,candidate,0.0,fraction)
	lane_change_checks+=1
	if not patrol_car.road_clear(pose["position"],pose["yaw"]) or not pose_clear(c,candidate,0.0,fraction):
		candidate=progress
		speed=0.0
		pose=car_pose(c,candidate,0.0,fraction)
		if not patrol_car.road_clear(pose["position"],pose["yaw"]) or not pose_clear(c,candidate,0.0,fraction):
			c["speed"]=0.0
			return
	c["s"]=candidate
	c["speed"]=speed
	c["peak"]=maxf(float(c["peak"]),speed*3.6)
	c["change_progress"]=fraction
	if fraction>=1.0:
		c["edge"]=int(c["change_to"])
		clear_lane_change(c)
		c["next_edge"]=-1
		c["change_cooldown"]=clock+6.0
		lane_change_events+=1
	update_car(c)

func intelligent_traffic_smoke() -> int:
	# Use actual traffic movement with isolated real vehicle footprints.
	var old_cars: Array[Dictionary]=[]
	old_cars.assign(cars)
	var old_population:=population
	var old_pos:=patrol_car.position
	var old_siren:=patrol_car.siren_on
	var prior_count:=lane_change_events
	population=PedestrianPopulation.new()
	patrol_car.position=Vector3(7.8,0.08,-17.0)
	patrol_car.siren_on=false
	var edge_id:=80
	var twin:=roads.parallel(edge_id)
	assert(twin>=0 and roads.parallel(twin)==edge_id)
	var mover:=Node3D.new()
	var slow:=Node3D.new()
	var rear:=Node3D.new()
	add_child(mover)
	add_child(slow)
	add_child(rear)
	var fast_car: Dictionary={"id":1001,"node":mover,"state":"drive","turning":false,"edge":edge_id,"next_edge":-1,"s":16.0,"speed":6.0,"desired":18.0,"peak":0.0,"yield_offset":0.0}
	var blocker: Dictionary={"id":1002,"node":slow,"state":"parked","turning":false,"edge":edge_id,"next_edge":-1,"s":31.0,"speed":0.0,"desired":0.0,"peak":0.0,"yield_offset":0.0}
	var behind: Dictionary={"id":1003,"node":rear,"state":"drive","turning":false,"edge":twin,"next_edge":-1,"s":10.0,"speed":10.0,"desired":12.0,"peak":0.0,"yield_offset":0.0}
	cars.assign([fast_car,blocker,behind])
	update_car(fast_car)
	update_car(blocker)
	update_car(behind)
	assert(not try_lane_change(fast_car))
	cars.assign([fast_car,blocker])
	assert(try_lane_change(fast_car))
	assert(RoadNetwork.occupies(fast_car,edge_id) and RoadNetwork.occupies(fast_car,twin))
	var checks:=0
	for i in range(12):
		var before:=mover.position
		advance_lane_change(fast_car,0.05)
		assert(mover.position.distance_to(before)<0.5)
		assert(not patrol_car.overlaps(mover.position,mover.rotation.y,slow))
		checks+=2
	assert(int(fast_car["change_to"])==twin and float(fast_car["change_progress"])>0.0)
	# A requested stop freezes the exact pose, even while straddling lanes.
	fast_car["state"]="parked"
	var stopped:=mover.position
	for i in range(10):
		advance_car(fast_car,0.05)
		assert(mover.position==stopped and float(fast_car["speed"])==0.0)
		checks+=1
	fast_car["state"]="drive"
	for i in range(80):
		var before:=mover.position
		advance_lane_change(fast_car,0.05)
		assert(mover.position.distance_to(before)<0.5)
		assert(not patrol_car.overlaps(mover.position,mover.rotation.y,slow))
		checks+=2
		if int(fast_car.get("change_to",-1))<0:
			break
	assert(int(fast_car["edge"])==twin and lane_change_events==prior_count+1)
	assert(not RoadNetwork.occupies(fast_car,edge_id) and RoadNetwork.occupies(fast_car,twin))
	assert(mover.position.distance_to(roads.edge_pose(twin,float(fast_car["s"]))["position"])<0.01)
	var peak:=WorldClimate.new()
	peak.elapsed=WorldClimate.DAY_SECONDS*8.0/24.0
	assert(peak.rush_hour() and peak.flow_factor()<1.0)
	peak.elapsed=WorldClimate.DAY_SECONDS*12.0/24.0
	assert(not peak.rush_hour() and peak.flow_factor()==1.0)
	cars.assign(old_cars)
	population=old_population
	patrol_car.position=old_pos
	patrol_car.siren_on=old_siren
	mover.queue_free()
	slow.queue_free()
	rear.queue_free()
	print("INTELLIGENT_TRAFFIC_SMOKE_OK changes=",lane_change_events," gap_checks=",lane_change_checks," rear_blocked=true exact_stop=true rush_hour=true signal_updates=",signal_updates)
	return checks+11

func road_contrast_smoke() -> int:
	var checks:=0
	var prior_quality:=quality
	var saved:=climate.serialize()
	climate.mode=1
	climate.elapsed=WorldClimate.DAY_SECONDS*12.0/24.0
	climate.wetness=0.0
	for i in range(3):
		quality=i
		apply_quality()
		apply_climate()
		assert(art.road_mat.albedo_color==CityArt.ASPHALT_DRY)
		assert(art.road_mat.specular_mode==BaseMaterial3D.SPECULAR_DISABLED)
		assert(sun_light.light_energy<=1.0)
		for entry in art.paint_materials.values():
			var material: StandardMaterial3D=entry["material"]
			assert(material.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED)
			assert(material.albedo_color.get_luminance()>art.road_mat.albedo_color.get_luminance()*1.7)
			checks+=2
		checks+=3
		climate.mode=2
		climate.wetness=1.0
		apply_climate()
		assert(art.road_mat.albedo_color==CityArt.ASPHALT_WET and art.road_mat.roughness>=0.77)
		climate.mode=1
		climate.wetness=0.0
		checks+=1
	climate.restore(saved)
	quality=prior_quality
	apply_quality()
	apply_climate()
	print("ROAD_CONTRAST_SMOKE_OK profiles=3 dark_asphalt=true independent_paint=true wet_mat=true paint_materials=",art.paint_materials.size())
	return checks

func performance_smoke() -> int:
	# Equivalence audit on the live scene, plus measured work counts, not phone FPS.
	var checks:=0
	var brute_geometry:=0
	var optimized_geometry:=0
	for c in cars:
		if c.has("service_role"):
			continue
		var node:=c["node"] as Node3D
		brute_geometry+=int(node.get_meta("original_geometry_count",0))
		optimized_geometry+=int(node.get_meta("optimized_geometry_count",0))
	assert(brute_geometry>0 and optimized_geometry<brute_geometry*0.75)
	traffic_index.begin(cars)
	for e in roads.edges:
		var id: int=e["id"]
		var actual:=traffic_index.on_lane(id,cars)
		var count:=0
		for c in cars:
			if RoadNetwork.occupies(c,id):
				count+=1
				assert(actual.has(c))
				checks+=1
		assert(actual.size()==count)
		checks+=1
	for c in cars:
		if c["state"]=="impounded":
			continue
		var pos: Vector3=(c["node"] as Node3D).position
		var nearby:=traffic_index.near(pos,cars)
		for other in cars:
			if other["state"]!="impounded" and pos.distance_squared_to((other["node"] as Node3D).position)<36.0:
				assert(nearby.has(other))
				checks+=1
	# Movement membership must be removed before the position/edge changes.
	var first: Dictionary=cars[0]
	var prior_cell:=traffic_index.cell((first["node"] as Node3D).position)
	traffic_index.erase(first)
	assert(not traffic_index.cells.get(prior_cell,[]).has(first))
	traffic_index.insert(first)
	assert(traffic_index.cells.get(prior_cell,[]).has(first))
	traffic_index.finish()
	assert(traffic_index.full_scan_equivalent>0 and traffic_index.lane_full_equivalent>0)
	assert(traffic_index.spatial_candidates<traffic_index.full_scan_equivalent*0.4)
	assert(traffic_index.lane_candidates<traffic_index.lane_full_equivalent*0.35)
	var before:=sky_updates
	apply_climate()
	var once:=sky_updates
	for k in range(10):
		apply_climate()
	assert(sky_updates==once and once-before<=1)
	for c in cars:
		if c.has("service_role"):
			continue
		var node:=c["node"] as Node3D
		for child in node.get_children():
			if child is MeshInstance3D and child.has_meta("weather_lamp"):
				checks+=1
	print("PERFORMANCE_SMOKE_OK mesh_before=",brute_geometry," mesh_after=",optimized_geometry," spatial_candidates=",traffic_index.spatial_candidates," spatial_full=",traffic_index.full_scan_equivalent," lane_candidates=",traffic_index.lane_candidates," lane_full=",traffic_index.lane_full_equivalent," ticks=",perf_samples," worst_tick_us=",perf_worst_usec," ticks_over_16ms=",perf_slow_ticks," sky_updates=",sky_updates)
	return checks+10


func local_junction(radius: float=18.0) -> int:
	var best:=radius
	var found:=-1
	for j in range(roads.nodes.size()):
		var distance:=officer.position.distance_to(roads.nodes[j])
		if distance<best:
			best=distance
			found=j
	return found

func update_regulator_marker() -> void:
	if not is_instance_valid(regulator_marker):
		return
	var node: int=roads.manual_node
	if node<0 and profession=="police" and career.can_accept() and no_open_cases() and not employment.personal_driving:
		node=traffic_job_node if traffic_job_node>=0 else local_junction(36.0)
	regulator_marker.visible=not indoors and node>=0 and node<roads.nodes.size()
	regulator_approach.visible=false
	if regulator_marker.visible:
		var center: Vector3=roads.nodes[node]
		regulator_marker.position=center+Vector3(0,0.095,0)
		var approach_range:=officer.position.distance_squared_to(center)
		regulator_approach.visible=(driving or traffic_job_node>=0) and approach_range>=16.0 and approach_range<=4900.0
		if regulator_approach.visible: regulator_approach.position=center+Vector3(0,0.95,0)

func request_traffic_job() -> void:
	if traffic_job_node>=0:
		traffic_job_node=-1
		notice="Выезд к пробке отменён. Можно запросить другой вызов."
		update_hud()
		return
	if dispatch.active() or social_dispatch.offered() or not no_open_cases() or profession!="police" or not career.can_accept() or indoors:
		notice="Завершите текущую работу."
		update_hud()
		return
	var best:=active_traffic_junction()
	if best<0:
		traffic_job_node=-1
		notice="Диспетчер: пробок сейчас нет."
	else:
		traffic_job_node=best
		notice="Пробка: "+RoadNetwork.district(roads.nodes[best])+" · встаньте в голубой круг в центре."
	update_regulator_marker()
	update_hud()

func jam_is_live(node: int) -> bool:
	if node<0 or node>=roads.nodes.size() or roads.owners.has(node): return false
	if zone_events.jam_nodes.has(node): return true
	var queues:=traffic_queue_snapshot(cars)
	return queues[node*2]+queues[node*2+1]>0

func active_traffic_junction() -> int:
	var event_node: int=zone_events.active_jam(officer.position)
	if event_node>=0 and not roads.owners.has(event_node): return event_node
	var queues:=traffic_queue_snapshot(cars)
	var count:=0
	var best:=-1
	for j in range(roads.nodes.size()):
		var queued: int=queues[j*2]+queues[j*2+1]
		if queued>count and not roads.owners.has(j):
			count=queued
			best=j
	return best

# Fresh directional counts from one pass; no stale cache after manual actions.
# Layout: [node0 NS, node0 EW, node1 NS, node1 EW, ...].
func traffic_queue_snapshot(vehicles: Array[Dictionary]) -> PackedInt32Array:
	var counts:=PackedInt32Array()
	counts.resize(roads.nodes.size()*2)
	counts.fill(0)
	for car in vehicles:
		if car["state"]!="drive" or car["turning"]:
			continue
		var edge: Dictionary=roads.edges[int(car["edge"])]
		if float(edge["length"])-float(car["s"])<36.0 and float(car["speed"])<2.8:
			var index:=int(edge["to"])*2+int(edge["dir"])%2
			counts[index]+=1
	return counts

func queued_traffic(junction: int, axis: int=-1) -> int:
	var total:=0
	for car in cars:
		if car["state"]!="drive" or car["turning"]:
			continue
		var edge: Dictionary=roads.edges[int(car["edge"])]
		if (axis<0 or int(edge["dir"])%2==axis) and int(edge["to"])==junction and float(edge["length"])-float(car["s"])<36.0 and float(car["speed"])<2.8:
			total+=1
	return total

func toggle_traffic_control() -> void:
	if roads.manual_node>=0:
		finish_traffic_control(true)
		update_hud()
		return
	var node:=local_junction()
	if node<0 or driving or indoors or tablet_open or history_open or not no_open_cases() or not career.can_accept():
		notice="Регулирование недоступно: подойдите пешком к перекрёстку и завершите задания."
		update_hud()
		return
	if traffic_job_node>=0 and node!=traffic_job_node:
		notice="Вызов назначен на другом перекрёстке. Идите к отметке на карте."
		update_hud()
		return
	if officer.position.distance_to(roads.nodes[node])>REGULATOR_ENTRY_RADIUS:
		notice="Встаньте внутрь голубого круга в центре перекрёстка (1,5 м)."
		update_hud()
		return
	if not roads.set_manual(node,-1,clock):
		notice="Дождитесь, пока машина освободит перекрёсток, затем начните регулирование."
		update_hud()
		return
	traffic_job_node=-1
	officer.position=Vector3(roads.nodes[node].x,officer.position.y,roads.nodes[node].z)
	traffic_initial=queued_traffic(node)
	traffic_passed=0
	traffic_started=clock
	update_regulator_marker()
	baton.visible=true
	selected=-1
	notice="Жезл: сначала стоп, затем освободите нужное направление."
	update_hud()

func traffic_axis(axis: int) -> void:
	if roads.manual_node>=0:
		# Preserve the junction ownership/clearance gate while switching axes.
		roads.set_manual(roads.manual_node,axis,clock)
		notice=["Разрешено: север / юг","Разрешено: запад / восток"][axis] if axis>=0 else "Всем стоп"
		update_hud()

func finish_traffic_control(evaluate: bool) -> void:
	var node:=roads.manual_node
	if node<0:
		return
	var cleared:=traffic_initial>=2 and traffic_passed>=3 and queued_traffic(node)<traffic_initial
	roads.clear_manual()
	update_regulator_marker()
	baton.visible=false
	if evaluate and cleared: zone_events.relieve(node)
	if evaluate and cleared and career.claim_reputation(node,"traffic_junction",1)>0:
		career.register_event("traffic_clear")
		var profile_pay:=career.award_specialty("junction",node)
		notice="Пробка уменьшилась. +20 XP, +2 репутации."
		if profile_pay>0: notice+=" Профиль: +%d AZN к расчёту."%profile_pay
		if not test_mode and not preview_mode:
			save_profile()
	else:
		notice="Светофор работает автоматически. "+("Нет подтверждённой разгрузки или награда уже получена." if evaluate else "Регулировка закончена.")

func escort_station_edge() -> int:
	var nearest:=-1
	var distance:=INF
	for edge in roads.edges:
		var point: Vector3=edge["end"]
		var d:=point.distance_squared_to(STATION_POINT)
		if d<distance:
			distance=d
			nearest=int(edge["id"])
	return nearest

func begin_escort_duty() -> void:
	if escort_unit_id>=0 or career.rank_index<9 or not career.can_accept() or not no_open_cases() or driving or indoors or tablet_open or history_open:
		notice="Сопровождение: требуется звание и свободный пеший патруль."
		return
	if officer.position.distance_to(STATION_POINT)<70.0:
		notice="Сопровождение назначают вне участка. Отъедьте в другой район."
		update_hud()
		return
	var goal:=escort_station_edge()
	if goal<0:
		return
	for id in preferred_radio_units():
		var car: Dictionary=cars[id]
		if zone_events.ambient_units.has(id) or crew_radio_jobs.has(id) or car["state"]!="drive" or car["turning"] or int(car.get("change_to",-1))>=0 or transfers.jobs.has(int(car["id"])):
			continue
		if (car["node"] as Node3D).position.distance_to(STATION_POINT)<65.0:
			continue
		escort_unit_id=id
		escort_previous_goals=(car["patrol_goals"] as Array).duplicate()
		escort_arrival_count=int(car["patrol_visits"])
		escort_started=clock
		car["patrol_goals"]=[goal]
		car["patrol_goal_index"]=0
		car["next_edge"]=-1
		escort_marker=Label3D.new()
		escort_marker.text="КОЛОННА · СОПРОВОЖДЕНИЕ"
		escort_marker.font_size=40
		escort_marker.pixel_size=0.009
		escort_marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		escort_marker.position=Vector3(0,2.75,0)
		escort_marker.modulate=Color("#f6d983")
		(car["node"] as Node3D).add_child(escort_marker)
		notice="Сопровождение: проведите экипаж к участку, соблюдая дистанцию."
		update_hud()
		return
	notice="Свободного экипажа нет. Повторите назначение позже."
	update_hud()

func update_escort_duty() -> void:
	if escort_unit_id<0:
		return
	var car: Dictionary=cars[escort_unit_id]
	if not career.can_accept() or clock-escort_started>240.0 or car["state"]!="drive":
		end_escort_duty(false)
		return
	var target:=car["node"] as Node3D
	if int(car["patrol_visits"])>escort_arrival_count and target.position.distance_to(STATION_POINT)<42.0 and patrol_car.position.distance_to(STATION_POINT)<42.0 and clock-escort_started>=10.0:
		end_escort_duty(true)

func end_escort_duty(completed: bool) -> void:
	if escort_unit_id<0:
		return
	var id:=escort_unit_id
	var car: Dictionary=cars[id]
	car["patrol_goals"]=escort_previous_goals.duplicate()
	car["patrol_goal_index"]=0
	if not car["turning"] and int(car.get("change_to",-1))<0:
		car["next_edge"]=-1
	escort_unit_id=-1
	escort_previous_goals.clear()
	if is_instance_valid(escort_marker):
		escort_marker.queue_free()
	escort_marker=null
	if completed and career.claim_reputation(900+id,"escort_duty",1)>0:
		career.register_event("dispatch_complete",75)
		notice="Колонна доставлена. Премия 75 AZN, +25 XP."
		if not test_mode and not preview_mode:
			save_profile()
	else:
		notice="Сопровождение прекращено. Экипаж вернулся к обычному маршруту."
	update_hud()

func assign_patrol_district() -> void:
	if career.rank_index<7 or not career.can_accept() or indoors or clock-crew_order_at<30.0 or tablet_open or history_open:
		notice="Назначение района: требуется звание лейтенанта и свободный интервал."
		return
	var node:=-1
	var distance:=INF
	for j in range(roads.nodes.size()):
		var d:=officer.position.distance_squared_to(roads.nodes[j])
		if d<distance:
			distance=d
			node=j
	if node<0:
		return
	for id in preferred_radio_units():
		var car: Dictionary=cars[id]
		if id==escort_unit_id or crew_radio_jobs.has(id) or car["state"]!="drive" or transfers.jobs.has(int(car["id"])) or car["turning"] or int(car.get("change_to",-1))>=0:
			continue
		var goals: Array=[]
		for edge_id in roads.outgoing[node]:
			goals.append(int(edge_id))
		if goals.size()<2:
			continue
		car["patrol_goals"]=goals
		car["patrol_goal_index"]=0
		car["next_edge"]=-1
		crew_order_at=clock
		notice="Экипаж направлен в район: "+RoadNetwork.district(roads.nodes[node])
		update_hud()
		return
	notice="Нет свободного экипажа. Повторите позже."
	update_hud()

func refresh_traffic_control_hud() -> void:
	if profession!="police" or not career.active or not career.player_on_duty:
		traffic_job_node=-1
	update_regulator_marker()
	var controlling:=roads.manual_node>=0
	var field:=not driving and not indoors and not tablet_open and not history_open
	traffic_button.visible=field and (controlling or (career.can_accept() and no_open_cases() and local_junction()>=0))
	traffic_button.text="Завершить" if controlling else "Регулировать"
	traffic_ns.visible=field and controlling
	traffic_ew.visible=field and controlling
	traffic_stop.visible=field and controlling
	crew_order_button.visible=false
	crew_order_button.disabled=clock-crew_order_at<30.0
	crew_escort_button.visible=false
	crew_escort_button.disabled=officer.position.distance_to(STATION_POINT)<70.0
	crew_recall_button.visible=false
	if not controlling:
		if traffic_job_node>=0 and regulator_marker.visible:
			var point: Vector3=roads.nodes[traffic_job_node]
			overlay.incident_visible=true
			overlay.incident_pos=Vector2(point.x,point.z)
			if not personal_dispatch_active():
				evidence.text+="\nПробка: %.0f м · встаньте в голубой круг"%officer.position.distance_to(point)
		if escort_unit_id>=0 and not driving:
			status.text="СОПРОВОЖДЕНИЕ · %d сек."%maxi(0,ceili(240.0-clock+escort_started))
			evidence.text="Доставьте отмеченный экипаж к участку. Два автомобиля должны прибыть вместе."
		return
	target_button.visible=false
	stop_button.visible=false
	doc_button.visible=false
	career_button.visible=false
	garage_button.visible=false
	history_button.visible=false
	enter_button.visible=false
	citizen_button.visible=false
	radar_button.visible=false
	status.text="РЕГУЛИРОВЩИК · %d сек."%maxi(0,ceili(90.0-clock+traffic_started))
	var phase:= "Всем стоп" if roads.manual_axis<0 or clock<roads.manual_ready else ("Север / юг" if roads.manual_axis==0 else "Запад / восток")
	var queues:=traffic_queue_snapshot(cars)
	var ns: int=queues[roads.manual_node*2]
	var ew: int=queues[roads.manual_node*2+1]
	evidence.text="%s · Очередь %d → %d · Проехали %d\nДля премии: уменьшить очередь и пропустить 3 авто."%[phase,traffic_initial,ns+ew,traffic_passed]
	traffic_ns.text="Север / Юг (%d)%s"%[ns," *" if ns>ew else ""]
	traffic_ew.text="Запад / Восток (%d)%s"%[ew," *" if ew>ns else ""]
	traffic_ns.disabled=roads.manual_axis==0
	traffic_ew.disabled=roads.manual_axis==1
	traffic_stop.disabled=roads.manual_axis<0

func radio_traffic_smoke() -> int:
	var old_drive:=driving
	var old_speed:=patrol_car.speed
	var old_job:=traffic_job_node
	var old_transform:=ui.transform
	radio_panel.hide()
	driving=true
	patrol_car.speed=8.0
	toggle_radio_panel()
	assert(radio_panel.visible and radio_scroll.get_parent()==radio_panel and radio_close_float.visible)
	assert(radio_panel.size.y<=overlay.size.y-40.0)
	assert(radio_menu_actions.back()==radio_close_button and radio_close_button.text=="Закрыть")
	# Container layout is deferred in Godot. Use a fixed-size radio action
	# probe to test the touch path deterministically in a headless smoke run.
	var probe:=Button.new()
	probe.position=Vector2(28,520)
	probe.size=Vector2(160,44)
	probe.pressed.connect(toggle_radio_panel)
	overlay.add_child(probe)
	radio_buttons.append(probe)
	ui.transform=Transform2D(0.0,Vector2(0.8,0.8),0.0,Vector2(22,13))
	var screen_point: Vector2=ui.transform*probe.get_global_rect().get_center()
	var point: Vector2=ui.transform.affine_inverse()*screen_point
	assert(hit_button(point)==probe)
	touch_begin(97,point)
	touch_end(97,point)
	assert(not radio_panel.visible and not radio_close_float.visible)
	radio_buttons.erase(probe)
	probe.queue_free()
	ui.transform=old_transform
	driving=old_drive
	patrol_car.speed=old_speed
	traffic_job_node=4
	update_regulator_marker()
	assert(regulator_marker.visible and regulator_marker.position.distance_to(roads.nodes[4])<0.1)
	assert(REGULATOR_RING_RADIUS<RoadNetwork.LANE*0.5)
	traffic_job_node=old_job
	update_regulator_marker()
	assert(not radio_panel.visible and radio_close_float.text.contains("Закрыть"))
	print("RADIO_TRAFFIC_SMOKE_OK scaled_tap=true in_motion=true close=true centre_ring=true")
	return 8

func crew_driver_026_smoke() -> int:
	var checks:=0
	var saved_selection:=radio_selected_unit
	radio_selected_unit=-1
	var candidates:=preferred_radio_units()
	assert(candidates.size()==ambient_patrol_ids.size())
	if not ambient_patrol_ids.is_empty():
		radio_selected_unit=ambient_patrol_ids.back()
		candidates=preferred_radio_units()
		assert(candidates[0]==radio_selected_unit)
		checks+=2
		radio_selected_unit=ambient_patrol_ids[0]
		var id:int=radio_selected_unit
		var car: Dictionary=cars[id]
		var previous_goals: Array=(car["patrol_goals"] as Array).duplicate()
		var previous_index: int=car["patrol_goal_index"]
		var job: Dictionary={"target":-1,"goals":previous_goals.duplicate(),"started":clock,"kind":-1,"destination":(car["node"] as Node3D).position}
		car["patrol_goals"]=[0]
		car["patrol_goal_index"]=0
		crew_radio_jobs[id]=job
		var completed_before:=crew_radio_completed
		update_radio_jobs()
		assert(not crew_radio_jobs.has(id) and crew_radio_completed==completed_before+1)
		assert(car["patrol_goals"]==previous_goals)
		car["patrol_goal_index"]=previous_index
		checks+=3
		job={"target":-1,"goals":previous_goals.duplicate(),"started":clock,"kind":-1,"destination":Vector3(900,0,900)}
		crew_radio_jobs[id]=job
		var recalled_before:=crew_radio_recalled
		recall_radio_unit()
		assert(not crew_radio_jobs.has(id) and crew_radio_recalled==recalled_before+1)
		assert(car["patrol_goals"]==previous_goals)
		car["patrol_goal_index"]=previous_index
		checks+=3
	radio_selected_unit=saved_selection
	assert(not may_run_red({"service_role":"ambient_patrol","personality":2,"id":15,"hops":0}))
	checks+=1
	print("CREW_DRIVER_026_SMOKE_OK selected_fallback=true arrival=true recall=true red_light_guard=true")
	return checks

func autonomous_pursuit_028_smoke() -> int:
	var checks:=0
	var normal:=PursuitSession.new()
	var risky:=PursuitSession.new()
	normal.start(2)
	risky.start(2,2)
	assert(normal.behavior==0 and risky.behavior_title()=="Разыскиваемый")
	for k in range(4):
		assert(normal.tick(1.0,18.0,false,true)=="")
		assert(risky.tick(1.0,18.0,false,true)=="")
	assert(normal.compliance>risky.compliance and risky.active())
	assert(risky.tick(0.05,8.0,false,true)=="surrender")
	checks+=4
	var offender: Dictionary={"state":"drive","turning":false,"peak":85.0,"recheck_after":0.0}
	assert(AutonomousPatrol.violation(offender,clock)=="Скорость")
	offender["red_light"]=true
	assert(AutonomousPatrol.violation(offender,clock)=="Красный свет")
	offender["wanted"]=true
	assert(AutonomousPatrol.violation(offender,clock)=="Розыск")
	offender["service_role"]="ambient_patrol"
	assert(AutonomousPatrol.violation(offender,clock)=="")
	offender.erase("service_role")
	offender["state"]="incident"
	assert(AutonomousPatrol.violation(offender,clock)=="")
	checks+=5
	assert(not AutonomousPatrol.should_launch(false,200.0,80.0,false,false))
	assert(AutonomousPatrol.should_launch(true,200.0,80.0,false,false))
	assert(not AutonomousPatrol.should_launch(true,200.0,80.0,false,true))
	assert(not AutonomousPatrol.free_patrol({"state":"drive","turning":false},true,false,false))
	assert(AutonomousPatrol.free_patrol({"state":"drive","turning":false},false,false,false))
	checks+=5
	print("AUTONOMOUS_PURSUIT_028_SMOKE_OK profiles=3 offense_priority=true rate_limit=true active_case_guard=true")
	return checks

func career_traffic_batch_smoke() -> int:
	var probe:=CareerState.new()
	probe.review_enabled=true # rotated objectives do not block automatic rank
	for i in range(10):
		probe.register_event("case_correct",10)
	assert(probe.rank_index==1 and probe.shift_salary==80)
	probe.tick(CareerState.SHIFT_SECONDS)
	assert(not probe.settle(true).is_empty())
	var restored:=CareerState.new()
	restored.restore(probe.serialize())
	assert(restored.rank_index==1 and restored.start_shift() and restored.shift_salary==100 and restored.shift_pay_rank==1)
	restored.register_event("traffic_clear")
	assert(restored.traffic_jobs==1)
	var network:=RoadNetwork.new()
	network.prepare()
	assert(network.set_manual(4,0,10.0))
	assert(not network.green(4,0,11.0) and not network.walk_start(4,20.0))
	assert(network.green(4,0,12.0) and not network.green(4,1,12.0))
	assert(network.set_manual(4,1,13.0))
	assert(not network.green(4,1,14.0) and network.green(4,1,15.0))
	assert(network.set_manual(4,-1,16.0) and not network.green(4,0,20.0))
	network.clear_manual()
	assert(network.manual_node==-1 and network.green(4,0,0.0)==(network.signal_phase(4,0.0)<RoadNetwork.NS_END))
	assert(FleetState.VEHICLES.size()==7 and int(FleetState.VEHICLES[6]["style"])==3)
	assert(is_instance_valid(crew_escort_button) and is_instance_valid(crew_recall_button))
	print("CAREER_TRAFFIC_BATCH_SMOKE_OK")
	return 12

# Regression against the existing exact queue scan and per-direction lights.
func traffic_hotpath_smoke() -> int:
	var counts:=traffic_queue_snapshot(cars)
	var checks:=0
	for node_id in range(roads.nodes.size()):
		assert(counts[node_id*2]==queued_traffic(node_id,0))
		assert(counts[node_id*2+1]==queued_traffic(node_id,1))
		assert(counts[node_id*2]+counts[node_id*2+1]==queued_traffic(node_id))
		checks+=3
		for at in [clock,clock+5.0,clock+15.0,clock+30.0]:
			var mask:=traffic_signal_mask(node_id,float(at))
			for dir in range(4):
				var expected:=not population.junction_blocked(node_id) and roads.green(node_id,dir,float(at))
				assert(((mask & (1 << (dir%2)))!=0)==expected)
				checks+=1
	var edge: Dictionary=roads.edges[0]
	var length: float=edge["length"]
	var fixture: Array[Dictionary]=[
		{"state":"drive","turning":false,"edge":0,"s":length-35.0,"speed":0.0},
		{"state":"drive","turning":false,"edge":0,"s":length-1.0,"speed":2.79},
		{"state":"drive","turning":false,"edge":0,"s":length-36.0,"speed":0.0},
		{"state":"drive","turning":false,"edge":0,"s":length-1.0,"speed":2.8},
		{"state":"parked","turning":false,"edge":0,"s":length-1.0,"speed":0.0},
		{"state":"drive","turning":true,"edge":0,"s":length-1.0,"speed":0.0}
	]
	var result:=traffic_queue_snapshot(fixture)
	var bucket:=int(edge["to"])*2+int(edge["dir"])%2
	for i in range(result.size()):
		assert(result[i]==(2 if i==bucket else 0))
		checks+=1
	print("TRAFFIC_HOTPATH_SMOKE_OK checks=",checks)
	return checks

# Check the same crossing decisions with and without the live spatial grid.
func pedestrian_grid_smoke() -> int:
	var checks:=0
	traffic_index.begin(cars)
	for person in population.people:
		var a: Vector3=person["a"]
		var b: Vector3=person["b"]
		assert(population.path_clear(a,b,cars,patrol_car,traffic_index)==population.path_clear(a,b,cars,patrol_car))
		checks+=1
		for i in range(12):
			var pos:=a.lerp(b,float(i)/11.0)
			assert(population.point_clear(pos,cars,patrol_car,traffic_index)==population.point_clear(pos,cars,patrol_car))
			checks+=1
	# Probe every real car position and neighbouring cell boundaries.
	for car in cars:
		if car["state"]=="impounded":
			continue
		var pos: Vector3=(car["node"] as Node3D).position
		for delta in [Vector3.ZERO,Vector3(3.16,0,0),Vector3(-3.16,0,0),Vector3(0,0,3.16),Vector3(0,0,-3.16)]:
			var probe: Vector3=pos+delta
			assert(population.point_clear(probe,cars,patrol_car,traffic_index)==population.point_clear(probe,cars,patrol_car))
			checks+=1
	traffic_index.finish()
	assert(checks>0)
	print("PEDESTRIAN_GRID_SMOKE_OK checks=",checks)
	return checks
