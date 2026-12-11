--!strict
local Characters = require("./Characters")
local Config = require("./Config")
local Gun = require("./Gun")
local Hikei = require("./Hikei")
local Jukurendo = require("./Jukurendo")
local Kosen = require("./Kosen")
local Kotaisen = require("./Kotaisen")
local Stats = require("./Stats")
local Tokugi = require("./Tokugi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 節を整理する前の Config.luau の値を書き写したもの。
-- 下忍と上忍の色（Color3）は EnemyService へ移したので含めない。
local SNAPSHOT = {
	Party = {
		MaxMembers = 4,
	},
	PartySize = {
		JoninHealth = { 1, 1.5, 2, 2.5 },
		JoninHeisu = { 1, 1.2, 1.5, 2 },
		Heiryoku = { 10, 2, 2, 3 }, -- #276
	},
	KaseiJonin = {
		Ninzu = { 0, 1, 2, 3 },
		Heisu = 45,
		HeisuStage = { Iga1Haiboku = 30, Test = 30 },
		YobiheiRate = 2,
		Hoshin = "Koryaku",
		Zure = 12,
		ZureKazu = 6,
		ZureWariai = 0.35,
	},
	Stage = {
		TimeLimit = 2400,
		SoloShiboHaiboku = true,
		SaishutsugekiDelay = 5,
		SaishutsugekiSpacing = 6,
		SaishutsugekiKiken = 80,
		SaishutsugekiButaiKiken = 90,
		SaishutsugekiTaihiMargin = 4,
		SaishutsugekiTaihiSearch = 200,
		SaishutsugekiHogo = 3,
		SaishutsugekiAshibaSlope = 40,
		SaishutsugekiAshibaHeight = 5.5,
		SaishutsugekiAshibaWidth = 2,
		SaishutsugekiAshibaStep = 3,
		SaishutsugekiAshibaExitDistance = 8,
		SaishutsugekiAshibaExitMin = 3,
	},
	Stats = {
		Characters = {
			Jin = { MaxHealth = 300, Attack = 12, Defense = 10, WalkSpeed = 24, AttackSpeed = 1 },
			Torika = { MaxHealth = 270, Attack = 11, Defense = 8, WalkSpeed = 26, AttackSpeed = 1.1 },
			Sekishusai = { MaxHealth = 320, Attack = 13, Defense = 12, WalkSpeed = 23, AttackSpeed = 1 },
			KanaOni = { MaxHealth = 360, Attack = 16, Defense = 14, WalkSpeed = 22, AttackSpeed = 0.8 },
		},
		Jonin = { MaxHealth = 600, Attack = 14, Defense = 12, WalkSpeed = 14, AttackSpeed = 1 },
		Shuryo = { MaxHealth = 1500, Attack = 20.16, Defense = 17.28, WalkSpeed = 20.16, AttackSpeed = 1.44 },
		NpcBairitsu = { Karma = 1.2 },
		NpcKomoku = {
			KariGanziGen1 = { MaxHealth = 1.5, Defense = 2 },
			KariGanziGen2 = { MaxHealth = 1.5, Defense = 2 },
			KariGanziGen3 = { MaxHealth = 1.5, Defense = 2 },
		},
		TsuyosaKumi = {
			Oite = { MaxHealth = 1.5, Attack = 1.5 },
			Doko = { MaxHealth = 0.56 },
			Kyoteki = { WalkSpeed = 1.6, AttackSpeed = 1.4, KataKankaku = 0.7 },
			Binsoku = { WalkSpeed = 1.2, KataHayasa = 1.2, KataKankaku = 1 / 1.2 },
		},
		TsuyosaKihon = "Binsoku",
		KataOmomi = {
			Kyoteki = { Kawashi = 2 },
		},
		MikatagunScale = 0.9,
		DefenseHalf = 100,
		MinDamage = 1,
	},
	Tokugi = {
		Trees = {
			Jin = {
				{ Id = "Goriki1", Stat = "Attack", Multiply = 1.03, Makimono = 1 },
				{ Id = "Ganken1", Stat = "MaxHealth", Multiply = 1.04, Makimono = 1 },
				{ Id = "Kenkyaku1", Stat = "WalkSpeed", Multiply = 1.03, Makimono = 1 },
				{ Id = "Goriki2", Stat = "Attack", Multiply = 1.03, Makimono = 2, Zentei = { "Goriki1" } },
				{ Id = "Teppeki1", Stat = "Defense", Add = 2, Makimono = 2, Zentei = { "Ganken1" } },
				{ Id = "Hayawaza1", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 2, Zentei = { "Kenkyaku1" } },
				{ Id = "Goriki3", Stat = "Attack", Multiply = 1.04, Makimono = 3, Zentei = { "Goriki2" } },
				{ Id = "Ganken2", Stat = "MaxHealth", Multiply = 1.06, Makimono = 3, Zentei = { "Teppeki1" } },
				{ Id = "Hayawaza2", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 3, Zentei = { "Hayawaza1" } },
				{
					Id = "Gokui",
					Stat = "Attack",
					Multiply = 1.04,
					Makimono = 5,
					Zentei = { "Goriki3", "Ganken2", "Hayawaza2" },
				},
			},
			Torika = {
				{ Id = "Goriki1", Stat = "Attack", Multiply = 1.03, Makimono = 1 },
				{ Id = "Ganken1", Stat = "MaxHealth", Multiply = 1.04, Makimono = 1 },
				{ Id = "Kenkyaku1", Stat = "WalkSpeed", Multiply = 1.03, Makimono = 1 },
				{ Id = "Goriki2", Stat = "Attack", Multiply = 1.03, Makimono = 2, Zentei = { "Goriki1" } },
				{ Id = "Teppeki1", Stat = "Defense", Add = 2, Makimono = 2, Zentei = { "Ganken1" } },
				{ Id = "Hayawaza1", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 2, Zentei = { "Kenkyaku1" } },
				{ Id = "Goriki3", Stat = "Attack", Multiply = 1.04, Makimono = 3, Zentei = { "Goriki2" } },
				{ Id = "Ganken2", Stat = "MaxHealth", Multiply = 1.06, Makimono = 3, Zentei = { "Teppeki1" } },
				{ Id = "Hayawaza2", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 3, Zentei = { "Hayawaza1" } },
				{
					Id = "Gokui",
					Stat = "AttackSpeed",
					Multiply = 1.04,
					Makimono = 5,
					Zentei = { "Goriki3", "Ganken2", "Hayawaza2" },
				},
			},
			Sekishusai = {
				{ Id = "Goriki1", Stat = "Attack", Multiply = 1.03, Makimono = 1 },
				{ Id = "Ganken1", Stat = "MaxHealth", Multiply = 1.04, Makimono = 1 },
				{ Id = "Kenkyaku1", Stat = "WalkSpeed", Multiply = 1.03, Makimono = 1 },
				{ Id = "Goriki2", Stat = "Attack", Multiply = 1.03, Makimono = 2, Zentei = { "Goriki1" } },
				{ Id = "Teppeki1", Stat = "Defense", Add = 2, Makimono = 2, Zentei = { "Ganken1" } },
				{ Id = "Hayawaza1", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 2, Zentei = { "Kenkyaku1" } },
				{ Id = "Goriki3", Stat = "Attack", Multiply = 1.04, Makimono = 3, Zentei = { "Goriki2" } },
				{ Id = "Ganken2", Stat = "MaxHealth", Multiply = 1.06, Makimono = 3, Zentei = { "Teppeki1" } },
				{ Id = "Hayawaza2", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 3, Zentei = { "Hayawaza1" } },
				{
					Id = "Gokui",
					Stat = "Defense",
					Add = 3,
					Makimono = 5,
					Zentei = { "Goriki3", "Ganken2", "Hayawaza2" },
				},
			},
			KanaOni = {
				{ Id = "Goriki1", Stat = "Attack", Multiply = 1.03, Makimono = 1 },
				{ Id = "Ganken1", Stat = "MaxHealth", Multiply = 1.04, Makimono = 1 },
				{ Id = "Kenkyaku1", Stat = "WalkSpeed", Multiply = 1.03, Makimono = 1 },
				{ Id = "Goriki2", Stat = "Attack", Multiply = 1.03, Makimono = 2, Zentei = { "Goriki1" } },
				{ Id = "Teppeki1", Stat = "Defense", Add = 2, Makimono = 2, Zentei = { "Ganken1" } },
				{ Id = "Hayawaza1", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 2, Zentei = { "Kenkyaku1" } },
				{ Id = "Goriki3", Stat = "Attack", Multiply = 1.04, Makimono = 3, Zentei = { "Goriki2" } },
				{ Id = "Ganken2", Stat = "MaxHealth", Multiply = 1.06, Makimono = 3, Zentei = { "Teppeki1" } },
				{ Id = "Hayawaza2", Stat = "AttackSpeed", Multiply = 1.03, Makimono = 3, Zentei = { "Hayawaza1" } },
				{
					Id = "Gokui",
					Stat = "MaxHealth",
					Multiply = 1.05,
					Makimono = 5,
					Zentei = { "Goriki3", "Ganken2", "Hayawaza2" },
				},
			},
		},
		YomikomiMachi = 10,
		Makimono = {
			Gekihasu = 100,
			GekihasuMax = 5,
			Shori = 3,
		},
	},
	Combo = {
		ComboResetTime = 0.5,
	},
	Bukishu = {
		Shuriken = {
			Fumikomi = { Tomari = 1.5, Haba = 1 },
			Steer = { TurnBefore = 20, TurnAfter = 10, TurnSpeed = 400, Side = 0.5 },
			Attack = {
				{
					Startup = 0.05,
					Active = 0.08,
					Recovery = 0.17,
					CancelFrom = 0.26,
					Advance = 1.5,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 7, Width = 8 },
							Power = 1,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 8,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.05,
					Active = 0.08,
					Recovery = 0.17,
					CancelFrom = 0.26,
					Advance = 1.5,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 7, Width = 8 },
							Power = 1,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 8,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.08,
					Active = 0.1,
					Recovery = 0.17,
					CancelFrom = 0.3,
					Advance = 0,
					InPlace = true,
					Hits = {
						{
							Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
							Power = 0.9,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
					},
				},
				{
					Startup = 0.06,
					Active = 0.1,
					Recovery = 0.2,
					CancelFrom = 0.32,
					Advance = 1.5,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 8, Angle = 180 },
							Power = 1.1,
							Reaction = "Flinch",
							Oshi = 1.5,
							Knockback = 10,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.08,
					Active = 0.1,
					Recovery = 0.22,
					CancelFrom = 0.36,
					Advance = 0,
					InPlace = true,
					Hits = {
						{
							Shape = { Kind = "Line", Length = 28, Width = 3, Speed = 120 },
							Yaw = -15,
							Power = 0.8,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 28, Width = 3, Speed = 120 },
							Power = 0.8,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 28, Width = 3, Speed = 120 },
							Yaw = 15,
							Power = 0.8,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
					},
				},
				{
					Startup = 0.12,
					Active = 0.12,
					Recovery = 0.46,
					CancelFrom = 0.68,
					Advance = 2.5,
					Hits = {
						{
							Shape = { Kind = "Sphere", Radius = 9 },
							Power = 2.2,
							Reaction = "Knockback",
							Knockback = 45,
							Mitame = "Kiseki",
						},
					},
				},
			},
			ChargeKogeki = {
				{
					Startup = 0.18,
					Active = 0.1,
					Recovery = 0.42,
					CancelFrom = 0.7,
					Advance = 2.5,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 9, Width = 8 },
							Power = 2,
							Reaction = "Knockback",
							Knockback = 40,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.14,
					Active = 0.1,
					Recovery = 0.46,
					CancelFrom = 0.7,
					Advance = 1.5,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 8, Angle = 120 },
							Power = 1.6,
							Reaction = "Launch",
							Knockback = 50,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.14,
					Active = 0.5,
					Recovery = 0.4,
					CancelFrom = 1.04,
					Advance = 0,
					InPlace = true,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 8, Width = 8 },
							Power = 1.2,
							Reaction = "Launch",
							Knockback = 45,
							Mitame = "Kiseki",
						},
						{
							Shape = { Kind = "Box", Range = 10, Width = 8, Height = 18 },
							Delay = 0.12,
							Repeat = 3,
							Interval = 0.12,
							Power = 0.5,
							Reaction = "Launch",
							Knockback = 20,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.2,
					Active = 0.1,
					Recovery = 0.5,
					CancelFrom = 0.8,
					Advance = 0,
					InPlace = true,
					Hits = {
						{
							Shape = { Kind = "Sphere", Radius = 11 },
							Power = 1.8,
							Reaction = "Knockback",
							Knockback = 55,
							Mitame = "Kemuri",
						},
					},
				},
				{
					Startup = 0.12,
					Active = 0.45,
					Recovery = 0.4,
					CancelFrom = 0.97,
					Advance = 0,
					InPlace = true,
					Hits = {
						{
							Shape = { Kind = "Line", Length = 26, Width = 3, Speed = 120 },
							Yaw = 0,
							Repeat = 3,
							Interval = 0.15,
							Power = 0.5,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 26, Width = 3, Speed = 120 },
							Yaw = 45,
							Repeat = 3,
							Interval = 0.15,
							Power = 0.5,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 26, Width = 3, Speed = 120 },
							Yaw = 90,
							Repeat = 3,
							Interval = 0.15,
							Power = 0.5,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 26, Width = 3, Speed = 120 },
							Yaw = 135,
							Repeat = 3,
							Interval = 0.15,
							Power = 0.5,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 26, Width = 3, Speed = 120 },
							Yaw = 180,
							Repeat = 3,
							Interval = 0.15,
							Power = 0.5,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 26, Width = 3, Speed = 120 },
							Yaw = 225,
							Repeat = 3,
							Interval = 0.15,
							Power = 0.5,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 26, Width = 3, Speed = 120 },
							Yaw = 270,
							Repeat = 3,
							Interval = 0.15,
							Power = 0.5,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 26, Width = 3, Speed = 120 },
							Yaw = 315,
							Repeat = 3,
							Interval = 0.15,
							Power = 0.5,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Shuriken",
						},
					},
				},
				{
					Startup = 0.15,
					Active = 0.6,
					Recovery = 0.55,
					CancelFrom = 1.3,
					Advance = 0,
					InPlace = true,
					Hits = {
						{
							Shape = { Kind = "Line", Length = 34, Width = 3, Speed = 120 },
							Yaw = -30,
							Repeat = 3,
							Interval = 0.1,
							Power = 0.7,
							Reaction = "Flinch",
							Knockback = 8,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 34, Width = 3, Speed = 120 },
							Yaw = -15,
							Repeat = 3,
							Interval = 0.1,
							Power = 0.7,
							Reaction = "Flinch",
							Knockback = 8,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 34, Width = 3, Speed = 120 },
							Yaw = 0,
							Repeat = 3,
							Interval = 0.1,
							Power = 0.7,
							Reaction = "Flinch",
							Knockback = 8,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 34, Width = 3, Speed = 120 },
							Yaw = 15,
							Repeat = 3,
							Interval = 0.1,
							Power = 0.7,
							Reaction = "Flinch",
							Knockback = 8,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Line", Length = 34, Width = 3, Speed = 120 },
							Yaw = 30,
							Repeat = 3,
							Interval = 0.1,
							Power = 0.7,
							Reaction = "Flinch",
							Knockback = 8,
							Mitame = "Shuriken",
						},
						{
							Shape = { Kind = "Sphere", Radius = 12 },
							Delay = 0.5,
							Power = 3,
							Reaction = "Knockback",
							Knockback = 60,
							Mitame = "Shogeki",
						},
					},
				},
			},
		},
		Katana = {
			Steer = { TurnBefore = 20, TurnAfter = 10, TurnSpeed = 400, Side = 0.5 },
			Attack = {
				{
					Startup = 0.06,
					Active = 0.08,
					Recovery = 0.2,
					CancelFrom = 0.3,
					Advance = 1.5,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 8, Width = 8 },
							Power = 1,
							Reaction = "Flinch",
							Knockback = 8,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.06,
					Active = 0.08,
					Recovery = 0.2,
					CancelFrom = 0.3,
					Advance = 1.5,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 8, Width = 9 },
							Power = 1,
							Reaction = "Flinch",
							Knockback = 8,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.08,
					Active = 0.1,
					Recovery = 0.22,
					CancelFrom = 0.34,
					Advance = 1,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 9, Angle = 140 },
							Power = 1.1,
							Reaction = "Flinch",
							Knockback = 10,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.1,
					Active = 0.08,
					Recovery = 0.24,
					CancelFrom = 0.36,
					Advance = 3,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 12, Width = 4 },
							Power = 1.2,
							Reaction = "Flinch",
							Knockback = 12,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.08,
					Active = 0.12,
					Recovery = 0.24,
					CancelFrom = 0.4,
					Advance = 1,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 9, Angle = 360 },
							Power = 1.2,
							Reaction = "Flinch",
							Knockback = 12,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.14,
					Active = 0.1,
					Recovery = 0.5,
					CancelFrom = 0.72,
					Advance = 2,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 10, Width = 10, Height = 16 },
							Power = 2.4,
							Reaction = "Knockback",
							Knockback = 45,
							Mitame = "Kiseki",
						},
					},
				},
			},
			ChargeKogeki = {
				{
					Startup = 0.2,
					Active = 0.1,
					Recovery = 0.45,
					CancelFrom = 0.75,
					Advance = 4,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 11, Width = 6 },
							Power = 2.2,
							Reaction = "Knockback",
							Knockback = 45,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.15,
					Active = 0.1,
					Recovery = 0.5,
					CancelFrom = 0.75,
					Advance = 1,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 9, Angle = 100 },
							Power = 1.7,
							Reaction = "Launch",
							Knockback = 55,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.14,
					Active = 0.5,
					Recovery = 0.4,
					CancelFrom = 1.04,
					Advance = 1,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 8, Width = 8 },
							Power = 1.3,
							Reaction = "Launch",
							Knockback = 45,
							Mitame = "Kiseki",
						},
						{
							Shape = { Kind = "Box", Range = 9, Width = 9, Height = 18 },
							Delay = 0.12,
							Repeat = 3,
							Interval = 0.12,
							Power = 0.5,
							Reaction = "Launch",
							Knockback = 20,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.2,
					Active = 0.12,
					Recovery = 0.5,
					CancelFrom = 0.82,
					Advance = 0,
					InPlace = true,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 11, Angle = 360 },
							Power = 1.9,
							Reaction = "Knockback",
							Knockback = 55,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.12,
					Active = 0.6,
					Recovery = 0.4,
					CancelFrom = 1.12,
					Advance = 2,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 10, Width = 10 },
							Repeat = 5,
							Interval = 0.1,
							Power = 0.5,
							Reaction = "Flinch",
							Knockback = 5,
							Mitame = "Kiseki",
						},
						{
							Shape = { Kind = "Box", Range = 10, Width = 10 },
							Delay = 0.55,
							Power = 1.4,
							Reaction = "Knockback",
							Knockback = 45,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.3,
					Active = 0.2,
					Recovery = 0.6,
					CancelFrom = 1.1,
					Advance = 3,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 14, Width = 12, Height = 24 },
							Power = 3.2,
							Reaction = "Knockback",
							Knockback = 65,
							Mitame = "Kiseki",
						},
						{
							Shape = { Kind = "Sphere", Radius = 13 },
							Delay = 0.1,
							Power = 1.5,
							Reaction = "Knockback",
							Knockback = 50,
							Mitame = "Shogeki",
						},
					},
				},
			},
		},
		Zanbato = {
			Steer = { TurnBefore = 20, TurnAfter = 10, TurnSpeed = 400, Side = 0.5 },
			Attack = {
				{
					Startup = 0.08,
					Active = 0.1,
					Recovery = 0.22,
					CancelFrom = 0.32,
					Advance = 0.5,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 13, Angle = 200 },
							Power = 1,
							Reaction = "Flinch",
							Knockback = 10,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.08,
					Active = 0.1,
					Recovery = 0.22,
					CancelFrom = 0.32,
					Advance = 0.5,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 13, Angle = 200 },
							Power = 1,
							Reaction = "Flinch",
							Knockback = 10,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.12,
					Active = 0.1,
					Recovery = 0.26,
					CancelFrom = 0.37,
					Advance = 0.5,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 14, Width = 14, Height = 20 },
							Power = 1.2,
							Reaction = "Flinch",
							Knockback = 14,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.1,
					Active = 0.12,
					Recovery = 0.22,
					CancelFrom = 0.36,
					Advance = 1,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 14, Angle = 220 },
							Power = 1.2,
							Reaction = "Flinch",
							Knockback = 12,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.1,
					Active = 0.14,
					Recovery = 0.26,
					CancelFrom = 0.42,
					Advance = 0.5,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 14, Angle = 360 },
							Power = 1.2,
							Reaction = "Flinch",
							Knockback = 12,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.18,
					Active = 0.1,
					Recovery = 0.5,
					CancelFrom = 0.7,
					Advance = 1,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 14, Width = 14, Height = 20 },
							Power = 1.8,
							Reaction = "Knockback",
							Knockback = 45,
							Mitame = "Kiseki",
						},
						{
							Shape = { Kind = "Sphere", Radius = 13 },
							Delay = 0.05,
							Power = 0.5,
							Reaction = "Knockback",
							Knockback = 40,
							Mitame = "Shogeki",
						},
					},
				},
			},
			ChargeKogeki = {
				{
					Startup = 0.24,
					Active = 0.1,
					Recovery = 0.46,
					CancelFrom = 0.74,
					Advance = 2,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 14, Angle = 200 },
							Power = 2.2,
							Reaction = "Knockback",
							Knockback = 50,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.16,
					Active = 0.1,
					Recovery = 0.5,
					CancelFrom = 0.76,
					Advance = 0.5,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 13, Angle = 140, Height = 20 },
							Power = 1.7,
							Reaction = "Launch",
							Knockback = 55,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.16,
					Active = 0.52,
					Recovery = 0.4,
					CancelFrom = 1.08,
					Advance = 0.5,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 13, Angle = 200 },
							Power = 1.3,
							Reaction = "Launch",
							Knockback = 45,
							Mitame = "Kiseki",
						},
						{
							Shape = { Kind = "Box", Range = 13, Width = 14, Height = 20 },
							Delay = 0.12,
							Repeat = 3,
							Interval = 0.12,
							Power = 0.5,
							Reaction = "Launch",
							Knockback = 20,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.24,
					Active = 0.12,
					Recovery = 0.5,
					CancelFrom = 0.86,
					Advance = 0,
					InPlace = true,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 15, Angle = 360 },
							Power = 1.9,
							Reaction = "Knockback",
							Knockback = 55,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.16,
					Active = 0.52,
					Recovery = 0.4,
					CancelFrom = 1.08,
					Advance = 1,
					Hits = {
						{
							Shape = { Kind = "Sector", Radius = 14, Angle = 200 },
							Repeat = 3,
							Interval = 0.16,
							Power = 0.7,
							Reaction = "Flinch",
							Knockback = 6,
							Mitame = "Kiseki",
						},
						{
							Shape = { Kind = "Sector", Radius = 15, Angle = 240 },
							Delay = 0.5,
							Power = 1.6,
							Reaction = "Knockback",
							Knockback = 50,
							Mitame = "Kiseki",
						},
					},
				},
				{
					Startup = 0.32,
					Active = 0.2,
					Recovery = 0.62,
					CancelFrom = 1.14,
					Advance = 1.5,
					Hits = {
						{
							Shape = { Kind = "Box", Range = 14, Width = 14, Height = 24 },
							Power = 3,
							Reaction = "Knockback",
							Knockback = 65,
							Mitame = "Kiseki",
						},
						{
							Shape = { Kind = "Sphere", Radius = 15 },
							Delay = 0.1,
							Power = 1.5,
							Reaction = "Knockback",
							Knockback = 55,
							Mitame = "Shogeki",
						},
					},
				},
			},
		},
	},
	Ougi = {
		PerStock = 100,
		MaxStock = 4,
		InitialStock = 1,
		GainPerHit = 2,
		GainPerDamageTaken = 0.5,
		Timelines = {
			Katon = {
				Startup = 0.25,
				Active = 1.15,
				Recovery = 0.3,
				CancelFrom = 1.7,
				Advance = 0,
				Interrupt = true,
				Hits = {
					{
						Shape = { Kind = "Sector", Radius = 16, Angle = 90, Height = 10 },
						Repeat = 6,
						Interval = 0.15,
						Power = 2,
						Reaction = "Flinch",
						Knockback = 5,
					},
					{
						Shape = { Kind = "Sector", Radius = 18, Angle = 100, Height = 10 },
						Delay = 1,
						Power = 5,
						Reaction = "Knockback",
						Knockback = 60,
					},
				},
			},
			PoisonShuriken = {
				Startup = 0.2,
				Active = 0.8,
				Recovery = 0.3,
				CancelFrom = 1.3,
				Advance = 0,
				Interrupt = true,
				HitOnce = true,
				Hits = {
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 0,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Knockback = 6,
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 30,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Knockback = 6,
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 60,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Knockback = 6,
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 90,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Knockback = 6,
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 120,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Knockback = 6,
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 150,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Knockback = 6,
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 180,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Knockback = 6,
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 210,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Knockback = 6,
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 240,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Knockback = 6,
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 270,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Knockback = 6,
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 300,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Knockback = 6,
					},
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 120 },
						Yaw = 330,
						Repeat = 3,
						Interval = 0.3,
						Power = 1.2,
						Reaction = "Flinch",
						Knockback = 6,
					},
				},
			},
			MutoDori = {
				Startup = 0.2,
				Active = 1.25,
				Recovery = 0.3,
				CancelFrom = 1.75,
				Advance = 0,
				Interrupt = true,
				Hits = {
					{
						Shape = { Kind = "Hemisphere", Radius = 15 },
						Power = 1.6,
						Reaction = "Launch",
						Knockback = 30,
						Mitame = "Hankyu",
					},
					{
						Shape = { Kind = "Hemisphere", Radius = 24 },
						Delay = 0.13,
						Repeat = 9,
						Interval = 0.11,
						Power = 0.8,
						Reaction = "Flinch",
						Oshi = 0,
						Knockback = 5,
						Mitame = "Hankyu",
					},
					{
						Shape = { Kind = "Hemisphere", Radius = 24 },
						Delay = 1.2,
						Power = 3.2,
						Reaction = "Knockback",
						Knockback = 60,
						Mitame = "Hankyu",
					},
				},
			},
			Kinton = {
				Startup = 0.6,
				Active = 0.9,
				Recovery = 0.4,
				CancelFrom = 1.9,
				Advance = 0,
				Interrupt = true,
				Hits = {
					{
						Shape = { Kind = "Ring", Inner = 0, Radius = 6, Height = 10 },
						Power = 3,
						Reaction = "Launch",
						Knockback = 45,
					},
					{
						Shape = { Kind = "Ring", Inner = 6, Radius = 12, Height = 10 },
						Delay = 0.15,
						Power = 3,
						Reaction = "Launch",
						Knockback = 45,
					},
					{
						Shape = { Kind = "Ring", Inner = 12, Radius = 18, Height = 10 },
						Delay = 0.3,
						Power = 3,
						Reaction = "Launch",
						Knockback = 45,
					},
					{
						Shape = { Kind = "Ring", Inner = 18, Radius = 24, Height = 10 },
						Delay = 0.45,
						Power = 3,
						Reaction = "Launch",
						Knockback = 45,
					},
					{
						Shape = { Kind = "Ring", Inner = 0, Radius = 26, Height = 30 },
						Delay = 0.8,
						Power = 4,
						Reaction = "Knockback",
						Knockback = 70,
					},
				},
			},
		},
	},
	Poison = {
		Interval = 1,
		Damage = 8,
		Duration = 8,
	},
	Action = {
		BufferTime = 0.4,
		Flinch = { Startup = 0, Active = 0, Recovery = 0.35, CancelFrom = 0.35, Advance = 0 },
		Down = { Startup = 0, Active = 0, Recovery = 0.8, CancelFrom = 0.8, Advance = 0, Next = "GetUp" },
		GetUp = { Startup = 0, Active = 0, Recovery = 0.5, CancelFrom = 0.5, Advance = 0 },
		GuardHit = { Startup = 0, Active = 0, Recovery = 0.25, CancelFrom = 0.25, Advance = 0, Next = "Guard" },
	},
	Jump = {
		Height = 7.2,
		AirMargin = 1,
	},
	Guard = {
		Angle = 140,
		Oshi = {
			Tsujo = { Kyori = 0.6, Byo = 0.12 },
			Kyoda = { Kyori = 1.2, Byo = 0.16 },
			Mado = 0.5,
			Joshi = 1.8,
			Doji = 0.03,
			Suberi = 0.15,
			Hashi = 0.25,
		},
	},
	GuardCounter = {
		Senko = 0.15,
		Ato = 0.25,
		Renda = 0.35,
		Saihatsudo = 0.5,
		HogoAto = 0.2,
		JoninKankaku = 2.5,
		Furidashi = 0.75,
		Timeline = {
			Startup = 1,
			Active = 0.08,
			Recovery = 0.27,
			CancelFrom = 1.3,
			Advance = 0,
			Next = "Guard",
			Hits = {
				{
					Shape = { Kind = "Sector", Radius = 8, Angle = 140 },
					Power = 1,
					Reaction = "Knockback",
					Knockback = 45,
					Mitame = "Kiseki",
				},
			},
		},
		Hantei = {
			Shuriken = { Radius = 12 },
		},
		Tanshuku = {
			Furidashi = 0.45,
			Startup = 0.65,
			Active = 0.1,
			Recovery = 0.25,
			CancelFrom = 0.95,
		},
		C4 = {
			Wariai = 0.9,
			OtoMae = 0.1,
			MeichuOnryo = 0.7,
			Koka = { Shuriken = "Kemuri", Doku = "Kemuri", Zanbato = "Shogeki" },
			MeichuOto = { Shuriken = "ZanbatoHit", Doku = "ZanbatoHit", Katana = "ZanbatoHit" },
			Ko = {
				Shuriken = {
					{
						Hit = 1,
						Men = "Tate",
						Ugoki = "Harai",
						Kara = 65,
						Made = -15,
						Takasa = -0.5,
						Kaeshi = true,
						Hade = { Mawashi = -20 },
					},
				},
				Doku = {
					{
						Hit = 1,
						Men = "Tate",
						Ugoki = "Harai",
						Kara = 65,
						Made = -15,
						Takasa = -0.5,
						Kaeshi = true,
						Hade = { Mawashi = 25 },
					},
				},
				Katana = {
					{ Hit = 1, Men = "Yoko", Ugoki = "Harai", Kara = 90, Made = -90, Takasa = 0, Kaeshi = true },
				},
				Zanbato = {
					{
						Hit = 1,
						Men = "Yoko",
						Ugoki = "Harai",
						Kara = 90,
						Made = -90,
						Katamuki = -8,
						Takasa = 0.2,
						Kaeshi = true,
						Futosa = 1.5,
					},
				},
			},
		},
		Hirameki = {
			Wariai = 0.9,
			OtoMae = 0.1,
			FuriOto = "ChargeKogeki",
			MeichuOnryo = 0.7,
			SeikoOto = {
				Daiyaku = "GuardCounterSeikoNagai",
				An = {
					Ichibyo = { Id = nil, Volume = 0.8, Hajime = 0, Nagasa = 1.829 },
					Tanshuku = { Id = nil, Volume = 0.8, Hajime = 0, Nagasa = 1.776 },
				},
			},
			Sen = {
				TeMae = 0.3,
				Mae = 0.9,
				Takasa = 0.1,
				Katamuki = 55,
				Nagasa = 4.2,
				Hajime = 0.35,
				Haba = 0.5,
				Nobi = 0.04,
				Nokori = 0.16,
				Toumei = 0.05,
				Iro = { 255, 250, 235 },
				Akarusa = 3,
				Okure = 0.2,
			},
			Chiri = {
				Kazu = 5,
				Kara = 20,
				Made = 160,
				Mae = 0.35,
				Hayasa = 11,
				Juryoku = 30,
				Nagasa = 0.55,
				Futosa = 0.07,
				Nokori = 0.2,
				Iro = { 255, 225, 170 },
			},
			Tame = {
				Kara = 0.16,
				Haba = 0.4,
				Toumei = 0.55,
				Nokori = 0.1,
				Akarusa = 1,
			},
			Yaku = {
				Shuriken = {
					Saki = 0.03,
					Hirogari = 0.04,
					Nokori = 0.12,
					Haba = 1.4,
					Shin = 0.4,
					Toumei = 0.4,
					ShinToumei = 0,
					Iro = { 70, 175, 255 },
					ShinIro = { 235, 248, 255 },
					Akarusa = 4,
					Kiseki = { Nokori = 0.18, Akarusa = 2.2 },
					AuraIro = { 170, 225, 255 },
					AuraFukurami = 0,
				},
				Doku = {
					Saki = 0.03,
					Hirogari = 0.06,
					Nokori = 0.3,
					Haba = 1.2,
					Shin = 0.3,
					Toumei = 0.6,
					ShinToumei = 0.25,
					Iro = { 140, 65, 225 },
					ShinIro = { 200, 255, 160 },
					Akarusa = 2.2,
					Kiseki = { Nokori = 0.3, Akarusa = 1.6 },
					AuraIro = { 175, 245, 130 },
					AuraFukurami = 0,
				},
				Katana = {
					Saki = 0.02,
					Hirogari = 0.03,
					Nokori = 0.09,
					Haba = 0.9,
					Shin = 0.3,
					Toumei = 0.35,
					ShinToumei = 0,
					Iro = { 200, 225, 255 },
					ShinIro = { 255, 255, 255 },
					Akarusa = 5,
					Kiseki = { Nokori = 0.14, Akarusa = 2.6 },
					AuraIro = { 235, 245, 255 },
					AuraFukurami = 0,
				},
				Zanbato = {
					Saki = 0.04,
					Hirogari = 0.06,
					Nokori = 0.2,
					Haba = 1.9,
					Shin = 0.55,
					Toumei = 0.3,
					ShinToumei = 0.05,
					Iro = { 255, 120, 50 },
					ShinIro = { 255, 235, 200 },
					Akarusa = 3.5,
					Kiseki = { Nokori = 0.24, Akarusa = 2.2 },
					AuraIro = { 255, 200, 150 },
					AuraFukurami = 0,
				},
			},
			Koka = { Shuriken = "Tsumeato", Zanbato = "Hahen" },
			Sakuretsu = {
				Kazu = 5,
				Hirogari = 0.7,
				Moto = 2,
				Kara = 0.6,
				Made = 1,
				MadeHashi = 0.7,
				Uki = 0.4,
				Agari = 12,
				Haba = 0.7,
				Nobi = 0.06,
				Nokori = 0.16,
				Toumei = 0.1,
				Iro = { 70, 175, 255 },
				ShinIro = { 240, 250, 255 },
			},
			Tsumeato = {
				Kazu = 4,
				Naname = 65,
				Kara = 0.25,
				Made = 0.8,
				Mijikai = 2,
				Uki = 0.3,
				Takasa = 3.2,
				Haba = 1.5,
				Tamotsu = 0.1,
				Nokori = 0.32,
				Toumei = 0.05,
				Iro = { 70, 175, 255 },
				ShinIro = { 235, 248, 255 },
			},
			Hahen = {
				Kazu = 6,
				Hirogari = 0.7,
				Kara = 0.45,
				Made = 0.8,
				Okisa = 0.7,
				OkisaSaisho = 0.35,
				Agari = 1.6,
				Tobi = 0.8,
				Kaiten = 140,
				Nokori = 0.32,
				Iro = { 92, 84, 76 },
			},
			Meichu = {
				Shuriken = { Iro = { 150, 215, 255 }, Toumei = 0.25, Nokori = 0.1 },
				Doku = { Iro = { 150, 255, 110 }, Toumei = 0.3, Nokori = 0.12 },
				Katana = { Iro = { 255, 255, 255 }, Toumei = 0.2, Nokori = 0.08 },
				Zanbato = { Iro = { 255, 170, 90 }, Toumei = 0.25, Nokori = 0.12 },
			},
			MeichuOto = { Shuriken = "ZanbatoHit" },
		},
	},
	KinkyuKaihi = {
		Distance = 14,
		Duration = 0.3,
		Invulnerable = 0.3,
		Recovery = 0.1,
		RecoveryPerChain = 0.15,
		MaxRecovery = 0.55,
		ChainDecay = 0.6,
	},
	Damage = {
		FlinchImmunity = 1,
		GetUpInvulnerable = 0.8,
		OshimodoshiDistance = 0.5,
		OshimodoshiDuration = 0.12,
	},
	HibanaHade = {
		ShimeWaza = {
			Shuriken = {
				Attack = { [6] = true },
				ChargeKogeki = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true },
				GuardCounter = { [1] = true },
			},
			Katana = {
				Attack = { [6] = true },
				ChargeKogeki = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true },
				GuardCounter = { [1] = true },
			},
			Zanbato = {
				Attack = { [6] = true },
				ChargeKogeki = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true },
				GuardCounter = { [1] = true },
			},
		},
		Tsujo = {
			Shin = 1.5,
			ShinNokori = 0.05,
			ShinIro = { 255, 253, 240 },
			Kasa = 0,
			KasaToumei = 1,
			KasaNokori = 0,
			KasaIro = { 255, 255, 255 },
		},
		Shime = {
			Shin = 2.4,
			ShinNokori = 0.07,
			ShinIro = { 255, 248, 220 },
			Kasa = 4,
			KasaToumei = 0.6,
			KasaNokori = 0.06,
			KasaIro = { 255, 190, 70 },
		},
		ShimeKo = {
			Shin = 1.9,
			ShinNokori = 0.06,
			ShinIro = { 255, 248, 220 },
			Kasa = 0,
			KasaToumei = 1,
			KasaNokori = 0,
			KasaIro = { 255, 190, 70 },
		},
		Kemuri = {
			Tama = 12,
			Hajime = 0.32,
			HajimeOkisa = 3,
			Kyori = 0.66,
			Okisa = 0.6,
			Toumei = 0.3,
			Iro = { 215, 215, 222 },
			Uchi = 5,
			UchiKyori = 0.38,
			UchiOkisa = 0.36,
			UchiToumei = 0.35,
			UchiIro = { 112, 110, 124 },
			UchiNokori = 0.25,
			Nokori = 0.45,
			Nuke = 2,
			Hibana = {
				Shin = 1.6,
				ShinNokori = 0.04,
				Kasa = 0,
			},
			Shin = 0.7,
			ShinHajime = 2,
			ShinTakasa = 2,
			ShinNokori = 0.09,
			ShinIro = { 255, 228, 175 },
		},
		KemuriKyu = {
			Tama = 12,
			Hajime = 0.12,
			HajimeOkisa = 3,
			Kyori = 0.66,
			Okisa = 0.6,
			Toumei = 0.15,
			Iro = { 215, 215, 222 },
			Uchi = 5,
			UchiKyori = 0.3,
			UchiOkisa = 0.44,
			UchiToumei = 0.1,
			UchiIro = { 112, 110, 124 },
			UchiNokori = 0.45,
			Nokori = 0.45,
			Nuke = 0,
			Shin = 0.7,
			ShinHajime = 2,
			ShinTakasa = 2,
			ShinNokori = 0.14,
			ShinIro = { 255, 228, 175 },
		},
		Shogeki = {
			Wa = 16,
			Haba = 1.1,
			Atsumi = 0.25,
			Hajime = 0.2,
			Toumei = 0.05,
			Iro = { 255, 228, 150 },
			Nokori = 0.25,
			Nami = 12,
			NamiHaba = 0.4,
			NamiSoto = 0.8,
			NamiToumei = 0.3,
			NamiIro = { 255, 255, 255 },
			NamiOkure = 0.04,
		},
		Zanko = {
			Nagasa = 5,
			ShimeNagasa = 7,
			Haba = 0.9,
			Toumei = 0.25,
			Hikari = 1,
			Iro = { 190, 225, 255 },
			ShimeIro = { 255, 205, 110 },
		},
		Hamon = {
			Tsujo = {
				Hajime = 0.5,
				Owari = 2,
				Futosa = 4,
				Nokori = 0.14,
				Naka = 0.55,
				NakaNokori = 0.35,
				Akarusa = 2,
				Iro = { 255, 250, 235 },
			},
			Shime = {
				Hajime = 0.6,
				Owari = 2.4,
				Futosa = 5,
				Nokori = 0.15,
				Naka = 0.55,
				NakaNokori = 0.35,
				Akarusa = 2,
				Iro = { 255, 225, 150 },
			},
			Akusento = {
				Hajime = 0.8,
				Owari = 4.2,
				Futosa = 7,
				Nokori = 0.2,
				Naka = 0.45,
				NakaNokori = 0.35,
				Akarusa = 3,
				Iro = { 255, 205, 95 },
			},
			Kemuri = {
				Hajime = 1.5,
				Owari = 8,
				Futosa = 8,
				Nokori = 0.22,
				Naka = 0.8,
				NakaNokori = 0.25,
				Akarusa = 3,
				Iro = { 255, 210, 120 },
			},
			Funbari = {
				Hajime = 0.5,
				Owari = 2.2,
				Futosa = 6,
				Nokori = 0.18,
				Naka = 0.7,
				NakaNokori = 0.4,
				Akarusa = 2,
				Iro = { 255, 205, 90 },
			},
		},
	},
	Hitbox = {
		Height = 8,
		ShowShapes = false,
		ShapeLifetime = 0.3,
	},
	Hibana = {
		Max = 4,
		Interval = 0.1,
	},
	Furinuki = {
		HankeiWariai = 0.92,
		Haba = 1,
		HabaSaisho = 0.2,
		SetsuKakudo = 12,
		Saki = 0.03,
		Hirogari = 0.07,
		Nokori = 0.14,
		TsukiKara = 0.45,
		Toumei = 0.4,
		Hikari = 0.6,
		Iro = { 215, 235, 255 },
		Aura = {
			Okisa = 1.2,
			Toumei = 0.45,
			Iro = { 255, 240, 205 },
			Mae = 0.12,
			Ato = 0.08,
		},
		Hade = {
			HabaSaisho = 0.06,
			Yama = 0.65,
			Zure = 0.5,
			SetsuKakudo = 20,
			TsukiKara = 0.35,
			MaeKoi = 0.4,
			MaeHaba = 0.55,
			Kiekata = 1.7,
			ShinKiekata = 1.5,
			Hosoru = 0.3,
			PikaNokori = 0.08,
			Aura = {
				Okisa = 0.9,
				Toumei = 0.55,
				YamaToumei = 0.1,
				YamaMa = 0.05,
				Mae = 0.12,
				Ato = 0.06,
			},
			Uke = {
				Mae = 1,
				Takasa = 0.9,
				Kasa = 4.6,
				KasaToumei = 0.4,
				KasaIro = { 255, 195, 70 },
				ShinHajime = 0.6,
				ShinMitsu = 2,
				ShinOwari = 3.4,
				ShinToumei = 0,
				ShinIro = { 255, 255, 255 },
				Nokori = 0.1,
			},
			Yaku = {
				Ren = {
					Saki = 0.04,
					Hirogari = 0.06,
					Nokori = 0.12,
					Haba = 1.6,
					Shin = 0.35,
					Toumei = 0.45,
					ShinToumei = 0.05,
					Iro = { 70, 175, 255 },
					ShinIro = { 220, 245, 255 },
					Akarusa = 1.8,
					Kiseki = { Nokori = 0.18, Akarusa = 1.4 },
					AuraIro = { 170, 225, 255 },
					AuraFukurami = 0.6,
				},
				Shime = {
					Saki = 0.05,
					Hirogari = 0.07,
					Nokori = 0.2,
					Haba = 2.6,
					Shin = 0.75,
					Toumei = 0.3,
					ShinToumei = 0,
					Iro = { 155, 95, 255 },
					ShinIro = { 255, 255, 255 },
					Akarusa = 3.5,
					Kiseki = { Nokori = 0.26, Akarusa = 2.2 },
					AuraIro = { 215, 190, 255 },
					AuraFukurami = 1.1,
				},
				Kaeshi = {
					Saki = 0.03,
					Hirogari = 0.04,
					Nokori = 0.14,
					Haba = 3,
					Shin = 0.9,
					Toumei = 0.25,
					ShinToumei = 0,
					Iro = { 255, 180, 45 },
					ShinIro = { 255, 255, 255 },
					Akarusa = 5,
					Kiseki = { Nokori = 0.2, Akarusa = 2.6 },
					AuraIro = { 255, 225, 150 },
					AuraFukurami = 1.4,
				},
			},
		},
		Waza = {
			Shuriken = {
				Attack = {
					[1] = {
						{ Hit = 1, Men = "Yoko", Ugoki = "Harai", Kara = 90, Made = -90, Katamuki = -8, Takasa = 1 },
					},
					[2] = {
						{ Hit = 1, Men = "Yoko", Ugoki = "Harai", Kara = -90, Made = 90, Katamuki = 15, Takasa = 1.2 },
					},
					[4] = {
						{ Hit = 1, Men = "Yoko", Ugoki = "Harai", Kara = 90, Made = -90, Takasa = 1.4 },
					},
					[6] = {
						{
							Hit = 1,
							Men = "Tate",
							Ugoki = "Harai",
							Kara = 120,
							Made = -15,
							Takasa = 0.5,
							Shime = true,
							Hade = { Kara = 65, Takasa = -0.5, Mawashi = -30 },
						},
					},
				},
				ChargeKogeki = {
					[1] = {
						{ Hit = 1, Men = "Yoko", Ugoki = "Tsuki", Kara = -90, Made = 90, Takasa = 1, Shime = true },
					},
					[2] = {
						{
							Hit = 1,
							Men = "Yoko",
							Ugoki = "Harai",
							Kara = -90,
							Made = 90,
							Katamuki = 25,
							Takasa = 0.6,
							Shime = true,
						},
					},
					[3] = {
						{ Hit = 1, Men = "Yoko", Ugoki = "Tsuki", Kara = -90, Made = 90, Takasa = 0 },
						{
							Hit = 2,
							Men = "Tate",
							Ugoki = "Tsuki",
							Kara = -10,
							Made = 60,
							Takasa = 0,
							Shime = true,
							Hade = { Men = "Yoko", Kara = -90, Made = 90, Taoshi = 30 },
						},
					},
				},
				GuardCounter = {
					[1] = {
						{ Hit = 1, Men = "Yoko", Ugoki = "Tsuki", Kara = -90, Made = 90, Takasa = 0, Kaeshi = true },
					},
				},
			},
			Katana = {
				Attack = {
					[1] = {
						{ Hit = 1, Men = "Yoko", Ugoki = "Harai", Kara = 90, Made = -90, Katamuki = -8, Takasa = 0.6 },
					},
					[2] = {
						{ Hit = 1, Men = "Yoko", Ugoki = "Harai", Kara = -90, Made = 90, Katamuki = 18, Takasa = 0.8 },
					},
					[3] = {
						{ Hit = 1, Men = "Yoko", Ugoki = "Harai", Kara = 70, Made = -70, Katamuki = -6, Takasa = 1.4 },
					},
					[4] = {
						{ Hit = 1, Men = "Yoko", Ugoki = "Tsuki", Kara = -30, Made = 30, Takasa = 0.4 },
					},
					[5] = {
						{ Hit = 1, Men = "Yoko", Ugoki = "Harai", Kara = 180, Made = -180, Takasa = 0.2 },
					},
					[6] = {
						{
							Hit = 1,
							Men = "Tate",
							Ugoki = "Harai",
							Kara = 100,
							Made = -15,
							Takasa = 0.5,
							Shime = true,
							Hade = { Kara = 65, Takasa = -0.5, Mawashi = -25 },
						},
					},
				},
				ChargeKogeki = {
					[1] = {
						{ Hit = 1, Men = "Yoko", Ugoki = "Tsuki", Kara = -40, Made = 40, Takasa = 0.4, Shime = true },
					},
					[2] = {
						{
							Hit = 1,
							Men = "Yoko",
							Ugoki = "Harai",
							Kara = -50,
							Made = 50,
							Katamuki = 28,
							Takasa = 0.6,
							Shime = true,
						},
					},
					[3] = {
						{ Hit = 1, Men = "Yoko", Ugoki = "Tsuki", Kara = -90, Made = 90, Takasa = 0.4 },
						{
							Hit = 2,
							Men = "Tate",
							Ugoki = "Tsuki",
							Kara = -10,
							Made = 60,
							Takasa = 0,
							Shime = true,
							Hade = { Men = "Yoko", Kara = -90, Made = 90, Taoshi = 30 },
						},
					},
					[4] = {
						{ Hit = 1, Men = "Yoko", Ugoki = "Harai", Kara = -180, Made = 180, Takasa = 0, Shime = true },
					},
					[5] = {
						{ Hit = 1, Men = "Yoko", Ugoki = "Harai", Kara = 60, Made = -60, Katamuki = 25, Takasa = 0.6 },
						{
							Hit = 2,
							Men = "Yoko",
							Ugoki = "Harai",
							Kara = -90,
							Made = 90,
							Katamuki = 10,
							Takasa = 0.4,
							Shime = true,
						},
					},
					[6] = {
						{
							Hit = 1,
							Men = "Tate",
							Ugoki = "Harai",
							Kara = 100,
							Made = -15,
							Takasa = 0.5,
							Shime = true,
							Hade = { Kara = 65, Takasa = -0.5, Mawashi = -20 },
						},
					},
				},
				GuardCounter = {
					[1] = {
						{ Hit = 1, Men = "Yoko", Ugoki = "Tsuki", Kara = -90, Made = 90, Takasa = 0, Kaeshi = true },
					},
				},
			},
			Zanbato = {
				Attack = {
					[1] = {
						{
							Hit = 1,
							Men = "Yoko",
							Ugoki = "Harai",
							Kara = -100,
							Made = 100,
							Katamuki = -10,
							Takasa = 0,
							Futosa = 1.5,
						},
					},
					[2] = {
						{
							Hit = 1,
							Men = "Yoko",
							Ugoki = "Harai",
							Kara = 100,
							Made = -100,
							Katamuki = -6,
							Takasa = 0.2,
							Futosa = 1.5,
						},
					},
					[3] = {
						{
							Hit = 1,
							Men = "Tate",
							Ugoki = "Harai",
							Kara = 80,
							Made = -15,
							Takasa = 0,
							Futosa = 1.5,
							Hade = { Kara = 60, Takasa = -0.5, Mawashi = -25 },
						},
					},
					[4] = {
						{
							Hit = 1,
							Men = "Yoko",
							Ugoki = "Harai",
							Kara = -110,
							Made = 110,
							Katamuki = 12,
							Takasa = 0.5,
							Futosa = 1.5,
						},
					},
					[5] = {
						{
							Hit = 1,
							Men = "Yoko",
							Ugoki = "Harai",
							Kara = 180,
							Made = -180,
							Takasa = -0.5,
							Futosa = 1.5,
						},
					},
					[6] = {
						{
							Hit = 1,
							Men = "Tate",
							Ugoki = "Harai",
							Kara = 90,
							Made = -15,
							Takasa = 0,
							Shime = true,
							Futosa = 1.5,
							Hade = { Kara = 60, Takasa = -0.5, Mawashi = 25 },
						},
					},
				},
				ChargeKogeki = {
					[1] = {
						{
							Hit = 1,
							Men = "Yoko",
							Ugoki = "Harai",
							Kara = -100,
							Made = 100,
							Katamuki = -10,
							Takasa = 0,
							Shime = true,
							Futosa = 1.5,
						},
					},
					[2] = {
						{
							Hit = 1,
							Men = "Tate",
							Ugoki = "Harai",
							Kara = -15,
							Made = 70,
							Takasa = 0,
							Shime = true,
							Futosa = 1.5,
							Hade = { Mawashi = 20 },
						},
					},
					[3] = {
						{
							Hit = 1,
							Men = "Yoko",
							Ugoki = "Harai",
							Kara = -100,
							Made = 100,
							Takasa = -0.5,
							Futosa = 1.5,
						},
						{
							Hit = 2,
							Men = "Tate",
							Ugoki = "Harai",
							Kara = 80,
							Made = -10,
							Takasa = 0,
							Shime = true,
							Futosa = 1.5,
							Hade = { Kara = 60, Takasa = -0.5, Mawashi = 25 },
						},
					},
					[4] = {
						{
							Hit = 1,
							Men = "Yoko",
							Ugoki = "Harai",
							Kara = 180,
							Made = -180,
							Takasa = 0,
							Shime = true,
							Futosa = 1.5,
						},
					},
					[5] = {
						{
							Hit = 1,
							Men = "Yoko",
							Ugoki = "Harai",
							Kara = -100,
							Made = 100,
							Katamuki = 8,
							Takasa = 0.2,
							Futosa = 1.5,
						},
						{
							Hit = 2,
							Men = "Yoko",
							Ugoki = "Harai",
							Kara = -120,
							Made = 120,
							Katamuki = 8,
							Takasa = 0.2,
							Shime = true,
							Futosa = 1.5,
						},
					},
					[6] = {
						{
							Hit = 1,
							Men = "Tate",
							Ugoki = "Harai",
							Kara = 100,
							Made = -15,
							Takasa = 0,
							Shime = true,
							Futosa = 1.5,
							Hade = { Kara = 65, Takasa = -0.5, Mawashi = -25 },
						},
					},
				},
				GuardCounter = {
					[1] = {
						{ Hit = 1, Men = "Yoko", Ugoki = "Tsuki", Kara = -90, Made = 90, Takasa = 0, Kaeshi = true },
					},
				},
			},
		},
	},
	Genin = {
		DisplayName = "下忍",
		MaxHealth = 30,
		WalkSpeed = 12,
		Damage = 6,
		AttackRange = 4.5,
		AttackCooldown = 1.5,
		KiruMa = 0.3,
		FumikomiJikan = 0.15,
		Fumikomi = 0.5,
		KiruKakudo = 120,
		Reaction = "Flinch",
		Scale = 1,
	},
	Jonin = {
		DisplayName = "上忍",
		MaxHealth = 600,
		WalkSpeed = 14,
		Damage = 20,
		AttackRange = 6,
		AttackCooldown = 1.8,
		KiruMa = 0.3,
		FumikomiJikan = 0.15,
		Fumikomi = 1,
		KiruKakudo = 120,
		Reaction = "Knockback",
		Scale = 1.4,
	},
	EnemyReaction = {
		Gravity = 120,
		KnockbackLift = 0.4,
		LaunchLift = 1,
		LaunchDrift = 0.15,
		AirLift = 16,
		AirDrift = 3,
		Flinch = 0.35,
		Down = 1,
		GetUp = 0.5,
		TaoreByo = { Taore = 0.9, TaoreChakuchi = 0.7 },
		TaoreAge = 0.25,
		TaoreAgeByo = 0.4,
		JoninScale = 0.5,
		FlinchPush = 0.5,
		JoninFlinchPush = 0.25,
		FlinchPushTime = 0.12,
		RockSlideOff = 10,
	},
	Hirumi = {
		Jonin = { Byo = 0.3, Gendo = 1.5, Taisei = 2, Tsunagi = 1, Kaeshi = 0.3 },
		Shuryo = { Byo = 0.25, Gendo = 0.8, Taisei = 3, Tsunagi = 1.5, Kaeshi = 0.1 },
	},
	TekiGuard = {
		Ritsu = { Ippan = 0.15, Namae = 0.65, Shuryo = 0.65 },
		Namae = { Karma = true, Aun = true, Atoza = true },
		Hanno = 0.1,
		Keizoku = 1.2,
		Kankaku = 0.6,
		Iji = 0.9,
		Tsunagi = 0.3,
		Joshi = 3,
		Charge = {
			Senpu = true,
			Daichiwari = true,
			Shogekiha = true,
			KarmaMawashi = true,
			KarmaHitomi = true,
			AunSenpu = true,
			AtozaJiwari = true,
			AtozaShogeki = true,
			-- 伊賀2 の襲来側 3 人のチャージ（#194 の本人の試遊 2026-11-24）
			KohakuIai = true,
			KariSakuyaKuchiyose = true,
			KariGanziJutsu = true,
		},
		Kakudo = 140,
		MukiKakudo = 180,
		TodokuYoyu = 2,
		TodokuJoshi = 20,
		Fusegu = {
			Attack = true,
			ChargeKogeki = true,
			GuardCounter = false,
			Ougi = false,
			Hikei = false,
			Kata = true,
			Musou = false,
		},
		Hamari = { Kaisu = 4, Mado = 6 },
	},
	EnemyAI = {
		AggroRange = 80,
		AITickInterval = 0.25,
		CorpseLifetime = 2,
		PlayerGap = 2,
	},
	KogekiToken = {
		PerPlayer = 3,
		Range = 20,
		Interval = 1.5,
		Rest = 2,
		MaxHold = 4,
		WaitGap = 5,
	},
	CameraView = {
		Interval = 0.5,
		Stale = 3,
		Margin = 14,
		FarDistance = 250,
		MaxDistance = 200,
		FallbackHeight = 2,
		FallbackFov = 70,
		FallbackAspect = 1.78,
		SpawnPitch = 15,
		ChushiUe = 2.0,
	},
	GuardCamera = {
		Duration = 0.18,
		MinAngle = 3,
	},
	KotaiHaibun = {
		GroupDistance = 80,
	},
	GeninKotai = {
		-- 2026-11-27 の本人の指示で 80 から 160（先読み・置ける数・需要の山も合わせた）
		MaxKotai = 160,
		TouchBairitsu = 0.7,
		MaxKotaiStage = {},
		MikataRate = 0.25,
		KyoyoWaku = 4,
		KyoyoWariai = 0.2,
		MikataReclaimStep = 2,
		Interval = 0.5,
		MaxPerTick = 8,
		MaxPerTickStage = {},
		HojuTomeNokoriStage = {},
		-- #481 の仮の値（伊賀3 の測った数を入れる）
		TekiShutsugenJogen = { Byo = 60, Kazu = 490 },
		Spread = 10,
		WideSpread = 40,
		PopDistance = 100,
		ViewMargin = 3,
		HomeRadius = 4,
		KaramachiWait = 0.5,
		KaramachiMinDistance = 15,
	},
	KotaiPool = {
		Prewarm = {
			Mikatagun = 40,
			Tekigun = 160,
		},
		MaxIdle = {
			Mikatagun = 60,
			Tekigun = 240,
		},
		PrewarmPerFrame = 2,
	},
	KotaiFuka = {
		Interval = 0.25,
		MemoryInterval = 1,
		KogekiKyori = 10,
		ChikakuKyori = 30,
		KuhakuMin = 1,
		MaxByo = 900,
		KeikaiHeartbeat = 20,
		KeikaiFrame = 33.3,
		KeikaiAkka = 0.2,
		IdouSokudo = 2,
		GekihaGo = 1,
		JuyoShikii = { 40, 48, 60, 80, 160 },
		BamenJuyo = 40,
		BamenMax = 20,
		KanbikiWariai = 0.9,
		HannouKankaku = 0.5,
		HannouSaidai = 1,
	},
	Jittaikaken = {
		AppearRadius = 120,
		DisappearRadius = 160,
		Interval = 0.25,
		HomeRadius = 6,
		CorpseLifetime = 3,
	},
	Kata = {
		AggroRange = 50,
		ChaseRadius = 40,
		TomeruOi = 0.75,
		AttackerMemory = 5,
		SwitchMargin = 6,
		Maai = 5,
		Interval = 1.2,
		IntervalRandom = 0.8,
		FumikomiJikan = 0.12,
		NeraiKotei = 0.3,
		TsuibiSokudo = 120,
		HanteiIro = { Mikatagun = { 60, 130, 230 }, Tekigun = { 255, 160, 80 } },
		Jonin = {
			Kesagiri = {
				Maai = 7,
				Weight = 4,
				YobiDosa = 0.5,
				Active = 0.1,
				Recovery = 0.6,
				Fumikomi = 1,
				Tsuibi = 20,
				Hits = {
					{
						Shape = { Kind = "Box", Range = 8, Width = 7 },
						Power = 1.2,
						Reaction = "Flinch",
						Knockback = 8,
					},
				},
			},
			Renzan = {
				Maai = 7,
				Weight = 3,
				YobiDosa = 0.6,
				Active = 0.5,
				Recovery = 0.7,
				Fumikomi = 1,
				Tsuibi = 20,
				Hits = {
					{
						Shape = { Kind = "Box", Range = 8, Width = 8 },
						Repeat = 2,
						Interval = 0.2,
						Power = 0.8,
						Reaction = "Flinch",
						Knockback = 6,
					},
					{
						Shape = { Kind = "Box", Range = 9, Width = 9 },
						Delay = 0.45,
						Power = 1.5,
						Reaction = "Knockback",
						Knockback = 40,
					},
				},
			},
			Senpu = {
				Maai = 6,
				Weight = 2,
				YobiDosa = 0.9,
				Active = 0.1,
				Recovery = 0.8,
				Hits = {
					{
						Shape = { Kind = "Sector", Radius = 9, Angle = 360 },
						Power = 1.8,
						Reaction = "Knockback",
						Knockback = 45,
					},
				},
			},
			Shurikenuchi = {
				Maai = 24,
				Weight = 2,
				YobiDosa = 0.6,
				Active = 0.1,
				Recovery = 0.6,
				Saegirareru = true,
				Hits = {
					{
						Shape = { Kind = "Line", Length = 30, Width = 3, Speed = 90 },
						Power = 1,
						Reaction = "Flinch",
						Knockback = 6,
						Mitame = "Shuriken",
					},
				},
			},
		},
		Shuryo = {
			Daichiwari = {
				Maai = 8,
				Weight = 3,
				YobiDosa = 1.728,
				Active = 0.1,
				Recovery = 1,
				Taeru = true,
				Hits = {
					{
						Shape = { Kind = "Sector", Radius = 14, Angle = 360, Height = 10 },
						Power = 2.2,
						Reaction = "Launch",
						Knockback = 50,
					},
				},
			},
			Shogekiha = {
				Maai = 18,
				Weight = 2,
				YobiDosa = 1.296,
				Active = 0.2,
				Recovery = 0.9,
				Saegirareru = true,
				Taeru = true,
				Hits = {
					{
						Shape = { Kind = "Box", Range = 22, Width = 6 },
						Power = 2,
						Reaction = "Knockback",
						Knockback = 55,
					},
				},
			},
		},
	},
	Kosen = {
		StartDistance = 30,
		Zensenhaba = 10,
		ReserveWeight = 0.3,
		ShikiEffect = 0.01,
		ShikiHoseiMin = 0.3,
		ShikiHoseiMax = 2,
		LossRate = 0.02,
		MaxStep = 0.5,
		GunStrength = {
			Mikatagun = 0.9,
			Tekigun = 1,
		},
		JoninPower = 0.6,
		JoninShikiThreshold = 20,
	},
	Zensen = {
		SearchRange = 40,
		KeepRange = 50,
		GiveUp = 6,
		MaxPerAite = 1,
		Damage = 3,
		GunStrength = {
			Mikatagun = 1,
			Tekigun = 1,
		},
		AttackInterval = 1.5,
		AttackRandom = 1,
		AggroRange = 15,
	},
	GeninMotion = {
		Interval = 0.1,
		MoveThreshold = 1,
		IdleDelay = 0.3,
		RunSpeed = 16,
		LocomotionFade = 0.2,
		ActionFade = 0.1,
		AttackEndFade = 0.25,
		LandFade = 0,
	},
	Butai = {
		Speed = 12,
		MoveInterval = 0.5,
		JoninGekihaShiki = 15,
		Heisu = {
			Iga1 = {
				Mikata1 = 36,
				Mikata2 = 48,
				Mikata3 = 36,
				Teki1 = 45,
				Teki2 = 45,
				Teki3 = 60,
				Teki4 = 30,
				Teki5 = 30,
				Teki6 = 45,
				Teki7 = 30,
				Teki8 = 30,
				Teki9 = 30,
			},
			Iga1Haiboku = {
				Mikata1 = 30,
				Mikata2 = 40,
				Teki1 = 30,
				Teki2 = 30,
				Teki3 = 40,
				Teki4 = 30,
				Teki5 = 30,
			},
			Iga1Gundan = {
				Mikata1 = 36,
				Mikata2 = 48,
				Mikata3 = 36,
				Teki1 = 45,
				Teki2 = 45,
				Teki3 = 60,
				Teki4 = 30,
				Teki5 = 30,
				Teki6 = 45,
				Teki7 = 30,
				Teki8 = 30,
				Teki9 = 30,
			},
			Iga2Shin = {
				Mikata1 = 40,
				Mikata2 = 120,
				TekiSakuya = 120,
				TekiKohaku = 120,
				Teki1 = 45,
				Teki2 = 45,
				Teki3 = 45,
				Teki4 = 45,
				Teki5 = 45,
				Teki6 = 45,
				Teki7 = 45,
				Teki8 = 45,
				Teki9 = 45,
				Teki10 = 45,
				Teki11 = 45,
				TekiOite1 = 100,
				TekiOite2 = 100,
				TekiOite3 = 100,
				TekiGanzi = 120,
				TekiGoei1 = 60,
				TekiGoei2 = 60,
				TekiGanziAto = 120,
				TekiSakuyaAto = 80,
				TekiKohakuAto = 80,
				TekiWana1 = 120,
				TekiWana2 = 120,
				TekiWana3 = 120,
				-- 無限の追手（#212）の名の無い上忍の枠。追手と同じ
				TekiMugen1 = 100,
				TekiMugen2 = 100,
			},
			-- 伊賀3「甲賀の城 総攻め」の骨組み（#159 の PM判断 2026-12-03）。味方軍は本人の確定の仮の値（合計 1600）、敵軍は開発の仮の数
			Iga3 = {
				MikataHonjin = 200,
				MikataKarma = 150,
				MikataRei = 200,
				MikataYui = 150,
				MikataAtoza = 400,
				MikataAun = 250,
				MikataAnne = 150,
				MikataShion = 100,
				TekiZensen = 22.5,
				TekiChikurin = 22.5,
				TekiSawa = 22.5,
				TekiNishi = 22.5,
				TekiOte = 22.5,
				TekiHigashi = 22.5,
				TekiOkuNishi = 22.5,
				TekiOkuNaka = 22.5,
				TekiOkuHigashi = 22.5,
				TekiNinomaru = 22.5,
				TekiNinomaruNishi = 22.5,
				TekiNinomaruHigashi = 22.5,
				TekiHonmaru = 22.5,
				TekiSakuyaJo = 120,
				TekiGanziJo = 180,
				TekiOto = 80,
				TekiUka = 80,
				TekiOen = 60,
				TekiBan1 = 100,
				TekiBan2 = 100,
				TekiBan3 = 100,
				TekiBan4 = 100,
				TekiNise = 40,
				TekiKyuchi1 = 100,
				TekiKyuchi2 = 100,
				TekiKyuchi3 = 100,
				TekiKyuchi4 = 100,
				TekiKyuchi5 = 100,
			},
			Test = {
				Mikata1 = 30,
				Mikata2 = 40,
				Teki1 = 30,
				Teki2 = 30,
				Teki3 = 40,
			},
		},
		HeisuBairitsu = {
			Iga1 = { Tekigun = 1.5 },
			Iga3 = { Tekigun = 2 },
		},
	},
	Hoshin = {
		Interval = 2,
		OkimonoTemae = 12,
		GoeiHankei = 25,
		GoeiAiteKyori = 30,
		GeigekiDistance = 120,
		-- 持ち場で待つ部隊の迎え撃つ距離（#367。仮の値）
		MochibaGeigeki = 40,
		ShoMokuhyoDistance = 160,
		ShoMokuhyoHeiHi = 1.0,
		KyuenRate = 0.8,
		SaisetsuzokuRate = 1,
		AnzenDistance = 90,
		RidatsuTime = 6,
		TettaiGun = {
			Tekigun = true,
		},
	},
	Kyoten = {
		Taikyu = {
			Mikatagun = {
				Kyoten = 60,
				Honjin = 120,
			},
			Tekigun = {
				Kyoten = 80,
				Honjin = 300,
			},
		},
		StageTaikyu = {
			Iga2Shin = { Tekigun = { Kyoten = 80, Honjin = 300, ById = { Toride5 = 200 } } },
			Iga3 = {
				Tekigun = {
					Kyoten = 80,
					Honjin = 600,
					ById = {
						NishiKuruwa = 160,
						OteKuruwa = 160,
						HigashiKuruwa = 160,
						OkuNishi = 160,
						OkuNaka = 160,
						OkuHigashi = 160,
						Ninomaru = 160,
						NinoNishi = 160,
						NinoHigashi = 160,
					},
				},
			},
		},
		BanToumei = { Kitei = 0.925, Stage = { Iga2Shin = 0.965 } },
		SeiatsuRate = 1,
		GeninGekiha = 1,
		Shubi = {
			Kyoten = 30,
			Honjin = 40,
		},
		ShubiMokuhyo = 10,
		HojuMachi = 0.5,
		MushubiGensho = 1,
		TickInterval = 0.1,
		MushubiKankaku = 0.5,
		ShiboIchi = true,
		JoninKogeki = {
			Gensho = 6,
			Maai = 5,
			TsumariByo = 2,
		},
	},
	HojuTempo = {
		Kogeki = {
			Enabled = false,
			Interval = 3,
			Heisu = 6,
			Taisho = "Zenbu",
		},
		Mushubi = {
			Enabled = true,
			Gensho = 3,
			Taisho = "Zenbu",
		},
		KumiawaseTaisho = "Kyoten",
		Kyori = 20,
		IdouSokudo = 2,
		Interval = 0.25,
		SettekiLimit = 60,
		ListMax = 60,
	},
	Gundan = {
		YobiheiRate = 2,
		KyotenHojuMugen = true,
		SaihenInterval = 5,
		SaihenHeisu = 5,
		SaikiDelay = 45,
		SaikiSonmo = 10,
		SaikiHealth = 1,
		ChudanKikenTime = 10,
		IdoKyori = 2,
		SeiatsuSaisetsuzoku = {
			Enabled = false,
		},
	},
	Tanki = {
		Power = 1.25,
		Kogekisha = 4,
		SemeBairitsu = 4,
	},
	Zoen = {
		Heisu = 5,
		Interval = 5,
		FirstDelay = 0.5,
		Kyori = 54,
		MinKyori = 30,
		GouryuKyori = 12,
		Speed = 24,
		AshiatoKyori = 4,
		KotaiGouryuKyori = 22,
		KotaiMachi = 6,
	},
	HeitanHoju = {
		Enabled = true,
		SentoKyori = 80,
		MukiKyori = 30,
		OugiKakudo = 60,
		YokoKakudo = 110,
		MichiMin = 40,
		MichiMax = 200,
		MichiKizami = 20,
		MichiHaba = 6,
		MichiMagari = 1.3,
		MichiTameshi = 2,
		KawariMinKyori = 25,
		MichiKankaku = 1,
		KirokuMax = 120,
	},
	HonjinBunri = {
		Enabled = false,
		Kyori = 60,
		Fuchi = 10,
		Step = 5,
		Tsuiseki = {
			Enabled = false,
			Hani = 40,
			Haba = 10,
		},
		Geigeki = {
			Enabled = false,
		},
	},
	Shuryosen = {
		Kyori = 20,
		TekiKyori = 20,
		IdouSokudo = 2,
		Interval = 0.25,
		SuiiInterval = 1,
		HanareKyori = 40,
		SobaKyori = 20,
	},
	LabelSentaku = {
		MaxCount = 3,
		NearDistance = 200,
		NearMargin = 20,
		FocusAngle = 10,
		FocusKeepAngle = 15,
		FocusDelay = 0.3,
		HoldTime = 0.5,
		StickyDistance = 30,
		ScreenMargin = 24,
		OverlapMargin = 8,
		UpdateInterval = 0.1,
		KoteiFuda = true,
		KoteiHoldTime = 0.5,
		KoteiStickyDistance = 10,
		KoteiGap = 6,
	},
	ShihaiArea = {
		Radius = 120,
		Push = 1.2,
		Attack = 1.2,
		Defense = 1.2,
	},
	HeitanSetsudan = {
		Attack = 0.8,
		Defense = 0.8,
		WalkSpeed = 0.8,
		AttackSpeed = 0.8,
		Interval = 0.25,
		HikariMax = 14,
		HikariMaxSumaho = 8,
		HikariIji = 12,
		ObiKyori = 160,
		AuraTakasaMax = 9,
		KaoWariai = 0.33,
		ObiHabaUe = 0.7,
		ObiHabaShita = 0.8,
		ObiTomeiShuyaku = { { 0, 1 }, { 0.33, 0.88 }, { 0.45, 0.6 }, { 0.85, 0.6 }, { 1, 0.95 } },
		ObiTomeiGenin = { { 0, 1 }, { 0.33, 0.85 }, { 0.42, 0.55 }, { 0.8, 0.6 }, { 1, 0.95 } },
		TsubuSize = 0.6,
		TsubuSpeedMin = 2,
		TsubuSpeedMax = 3,
		TsubuLifeMin = 0.6,
		TsubuLifeMax = 0.9,
		TsubuSpread = 35,
		TsubuGravity = 3,
	},
	MichiShoheki = {
		MichiHaba = 40,
		KyotenYoyu = 2,
		AshibaYoyu = 8,
		AshibaHaba = 24,
		SebameHaba = 28,
		SebameAtsusa = 8,
		Takasa = 17,
		Atsusa = 4,
		Shizumi = 3,
		KabeNagasa = 24,
		SotoYoyu = 1.5,
		FukkiMachi = 1,
		FukkiFuchi = 4,
		KotaiFuchi = 2,
		Kankaku = 0.5,
	},
	Shiki = {
		Initial = 50,
		StageInitial = { Iga2Shin = { Tekigun = 60 }, Iga3 = { Tekigun = 80, Mikatagun = 50 } },
		Min = 0,
		Max = 100,
		SageBairitsu = { Mikatagun = 1, Tekigun = 0.5 },
		Radius = 150,
		Duration = 60,
		Dekigoto = {
			JoninGekiha = { Gun = 5, Butai = 15 },
			KyotenKanraku = { Gun = 5, Butai = 15 },
			Hikei = { Gun = 2, Butai = 10 },
		},
		TochakuBairitsu = 1.5,
	},
	Hikei = {
		Duration = {
			Rakuseki = 90,
			Chohatsu = 15,
			Kishinka = 60,
			Daikatsu = 30,
		},
		TargetRange = {
			Rakuseki = 60,
			Daikakei = 60,
		},
		TickInterval = 0.5,
		NoticeTime = 4,
		TekiYochoByo = {
			Daikakei = 2,
		},
	},
	Fukuhei = {
		Heisu = 20,
		KishuRadius = 40,
		JoninKishuRadius = 40,
		KishuShiki = 15,
		TsuigekiRadius = 80,
		TsuigekiTimeout = 15,
		SecchiKinshiRadius = 40,
		AtozusariTime = 30,
		AtozusariSpeed = 0.3,
		AtozusariRange = 8,
	},
	Kishinka = {
		Attack = 1.5,
		Defense = 1.5,
	},
	Daikatsu = {
		Radius = 40,
		Attack = 0.7,
		Defense = 0.7,
		Shiki = 15,
	},
	Daikakei = {
		Power = 120,
		HeisuRate = 0.5,
		FireTime = 3,
	},
	Rakuseki = {
		Eizoku = {
			Enabled = true,
			Hazusu = {},
		},
		Iwa = {
			Takasa = 15,
			Shizumi = 3,
		},
	},
	Bakuhawana = {
		Rate = 1 / 3,
		Power = 80,
		HeisuRate = 0.5,
		Knockback = 60,
		Enshutsu = {
			SenkoTime = 0.25,
			SenkoOkisa = 8,
			SenkoTakasa = 3,
			HashiraTime = 0.4,
			HashiraTakasa = 30,
			HashiraFuto = 1.5,
			WaTime = 0.55,
			WaHaba = 1.6,
			WaHankei = 24,
			WaUsusa = 0.1,
			KemuriTime = 0.9,
			KemuriKazu = 6,
			KemuriKyori = 8,
			KemuriAgari = 2,
			KemuriHajime = 3,
			KemuriOkisa = 8,
			KemuriUsusa = 0.4,
		},
	},
	Chohatsu = {
		Radius = 100,
	},
	HikeiHandan = {
		Interval = 1,
		UseInterval = 30,
		RetryInterval = 10,
		ShuryoHealthRate = 0.5,
		BakuhawanaRadius = 100,
		FukuheiDistance = 100,
		DaikakeiAite = 3,
	},
	Jukurendo = {
		Keito = {
			Buyu = {
				Hikei = {
					{ Id = "Kishinka", Jukurendo = 0 },
					{ Id = "Daikatsu", Jukurendo = 30 },
					{ Id = "Chohatsu", Jukurendo = 100 },
				},
				Rate = 0.1,
				Max = 30,
			},
			Chiryaku = {
				Hikei = {
					{ Id = "Rakuseki", Jukurendo = 0 },
					{ Id = "Daikakei", Jukurendo = 30 },
				},
				Rate = 10,
				Max = 30,
			},
			Kenro = {
				Hikei = {
					{ Id = "Fukuhei", Jukurendo = 0 },
					{ Id = "Hyoroko", Jukurendo = 30 },
					{ Id = "Bakuhawana", Jukurendo = 100 },
				},
				Rate = 1,
				Max = 30,
			},
		},
	},
	Appearance = {
		BoneHeadLift = 0.5,
		BoneHipHeight = 2,
		BoneRootSize = { 2, 2, 1 },
		MaxSlopeAngle = 35,
		BoneFallMargin = 100,
		BoneIdoKasoku = 1000,
		BoneDownMochiage = 0.7,
		BoneDownOkoshi = 18,
		BoneDownNeru = 0.2,
		BoneDownOkiru = 0.6,
		BoneDownYure = 0.12,
		BoneKaoAge = { Kakudo = { Karma = 20, Jin = 20, Aun = 20, Atoza = 20 }, Neru = 0.3, Tatsu = 0.6, Byo = 0.15 },
		BoneAshiYose = { Karma = { Mata = 10, Hiza = 0 } },
		ShikenKarada = { Tekigun = "GeninFuma", Mikatagun = "GeninIga" },
		KariKaradaClan = { Koga = "GeninKoga", Saika = "GeninSaika" },
		ShikenKaradaScale = 1.2,
		KashiraKaradaScale = { KitsuneBi = 1.5 },
		BukiNashiKarada = { KitsuneBi = true, Kudagitsune = true },
		BoneKotaiIdo = {
			MoveThreshold = 0.75,
			IdleDelay = 0.3,
			RunSpeed = 16,
			Fade = 0.2,
			Tochaku = 0.5,
		},
		GeninBukiIchi = { 0.06, 0.3, 0 },
		GeninBukiMuki = { 37, 30, 160 },
	},
	NafudaZurashi = {
		Step = 24,
		MaxDan = 2,
		Margin = 2,
		ReturnMargin = 4,
		StickyDistance = 10,
	},
	Narukami = {
		Scale = 1,
		Buhin = {
			{
				Name = "Do",
				Kata = "Block",
				Size = { 0.66, 0.54, 0.96 },
				Ichi = { 0, 0.01, -0.09 },
				Iro = { 112, 76, 50 },
			},
			{
				Name = "Hara",
				Kata = "Block",
				Size = { 0.56, 0.16, 0.76 },
				Ichi = { 0, -0.3, -0.15 },
				Iro = { 178, 168, 150 },
			},
			{
				Name = "Koshi",
				Kata = "Wedge",
				Size = { 0.58, 0.44, 0.58 },
				Ichi = { 0, -0.05, 0.67 },
				Iro = { 100, 68, 46 },
				Yaw = 180,
			},
			{ Name = "O", Kata = "Block", Size = { 0.86, 0.08, 0.72 }, Ichi = { 0, -0.2, 1.22 }, Iro = { 96, 66, 44 } },
			{
				Name = "OSaki",
				Kata = "Block",
				Size = { 0.92, 0.09, 0.18 },
				Ichi = { 0, -0.2, 1.67 },
				Iro = { 46, 36, 30 },
			},
			{
				Name = "Atama",
				Kata = "Block",
				Size = { 0.44, 0.42, 0.48 },
				Ichi = { 0, 0.26, -0.72 },
				Iro = { 96, 66, 44 },
			},
			{
				Name = "Kuchibashi",
				Kata = "Wedge",
				Size = { 0.2, 0.2, 0.3 },
				Ichi = { 0, 0.2, -1.11 },
				Iro = { 236, 190, 62 },
			},
			{
				Name = "MeMigi",
				Kata = "Block",
				Size = { 0.06, 0.09, 0.1 },
				Ichi = { 0.225, 0.31, -0.84 },
				Iro = { 245, 205, 60 },
			},
			{
				Name = "MeHidari",
				Kata = "Block",
				Size = { 0.06, 0.09, 0.1 },
				Ichi = { -0.225, 0.31, -0.84 },
				Iro = { 245, 205, 60 },
			},
		},
		Hane = {
			Kata = { 0.3, 0.15, -0.2 },
			Uchi = { Span = 1.2, Chord = 1.05, Atsusa = 0.14, Mae = 0.05, Shita = 0, Iro = { 92, 62, 42 } },
			Obi = { Span = 1.2, Chord = 0.32, Atsusa = 0.09, Mae = 0.67, Shita = 0.02, Iro = { 58, 44, 36 } },
			Soto = { Span = 1, Chord = 0.95, Atsusa = 0.11, Mae = 0.05, Shita = 0, Iro = { 70, 52, 40 } },
			Hashi = { Span = 0.85, Chord = 0.95, Atsusa = 0.09, Mae = 0.05, Shita = 0, Iro = { 40, 32, 28 } },
		},
		Mawari = {
			Height = 10,
			Radius = 7,
			Shuki = 5,
			Yure = 0.5,
			YureShuki = 3,
		},
		Kyuko = {
			Jikan = 0.4,
			MinJikan = 0.2,
			Okure = 0.25,
			Kyori = 12,
			Takasa = 0.5,
			Mae = 0.7,
			Modori = 0.9,
			Nukeru = 8,
			Agari = 2,
		},
		Tomaru = {
			Yuko = false,
			Machi = 6,
			UgokiSokudo = 1,
			Oriru = 1.2,
			Ude = 0.6,
			Ue = 0.75,
			Yoko = 0.35,
			Pitch = 55,
			Takasa = 3,
		},
		Habataki = {
			Mawaru = { Ue = 6, Haba = 20, Shuki = 0.8, Hiji = -6, HijiHaba = 14, Ushiro = 6, Hineri = 14 },
			Kyuko = { Ue = 18, Haba = 0, Shuki = 1, Hiji = -30, HijiHaba = 0, Ushiro = 50, Hineri = 8 },
			Kaeru = { Ue = 12, Haba = 30, Shuki = 0.35, Hiji = -8, HijiHaba = 20, Ushiro = 0, Hineri = 18 },
			Oriru = { Ue = 28, Haba = 22, Shuki = 0.3, Hiji = -12, HijiHaba = 12, Ushiro = -8, Hineri = -18 },
			Tomaru = { Ue = -6, Haba = 0, Shuki = 1, Hiji = 0, HijiHaba = 0, Ushiro = 80, Hineri = 72 },
		},
		HijiOkure = 50,
		HaneYose = 14,
		MukiYose = 8,
		MinIdo = 0.002,
		Scene = { Ue = 0.9, Yoko = 1.05, Pitch = 14, Sokudo = 52, Tame = 0.35, Joshou = 3, Noboru = 0.3, Byo = 2.4 },
		MaxPitch = 65,
		Bank = 0.35,
		MaxBank = 35,
	},
	NakamaTairyoku = {
		Haba = 64,
		SaishoHaba = 40,
		Takasa = 4,
		Sukima = 2,
		KinKyori = 20,
		MaxDistance = 100,
		KyoriYoyu = 5,
		ZanzoMachi = 0.5,
		ZanzoHayasa = 1,
		Temae = 2,
	},
	Serifu = {
		CharInterval = 0.04,
		HoldTime = 2.5,
		HoldPerChar = 0.05,
		BattleTime = 5.5,
		BattleKijunMoji = 20,
		BattlePerChar = 0.1,
		BattleTimeMax = 8,
		BattleIsogiMachi = 3,
		BattleIsogiTime = 4,
		Mae = {
			HoldTime = 1.5,
			HoldPerChar = 0.03,
			BattleTime = 4,
			BattleKijunMoji = 20,
			BattlePerChar = 0,
			BattleTimeMax = 4,
			BattleIsogiMachi = 3,
			BattleIsogiTime = 4,
		},
		BattleQueueMax = 8,
		SakiKiriageByo = 1.0,
		Ma = {},
	},
	SenkyoSerifu = {
		CheckInterval = 1,
		SekkinRange = 80,
		SekkinTokeTime = 3,
		HanbunRate = 0.5,
		OshiMargin = 5,
		SoguuKyori = 40,
		SesshokuKyori = 35,
		KurikaeshiMachi = 45,
	},
	TaihiSerifu = {
		MachiMax = 16,
	},
	Sound = {
		Volume = {
			Swing = 0.5,
			Hit = 0.6,
			ChargeKogeki = 0.6,
			Ougi = 0.8,
			Hurt = 0.7,
			Confirm = 0.5,
			Cancel = 0.5,
			Guard = 0.6,
			GuardCounterSeiko = 0.8,
			GuardCounterSeikoNagai = 1,
			KinkyuKaihi = 0.5,
			Down = 0.7,
			Seiatsu = 0.6,
			Kanraku = 0.6,
			HikeiHatsudo = 0.6,
			Cursor = 0.4,
			KatanaSwing = 0.45,
			KatanaChargeKogeki = 0.55,
			KatanaHit = 0.5,
			ZanbatoSwing = 0.5,
			ZanbatoChargeKogeki = 0.6,
			ZanbatoHit = 0.55,
			DokuSwing = 0.4,
			DokuChargeKogeki = 0.45,
			DokuHit = 0.45,
			NiwaMizu = 0.1,
			NiwaTori = 0.08,
			NiwaShishiodoshi = 0.24,
			TenkiAme = 0.22,
			TenkiKaminari = 0.7,
		},
		Hajime = { Down = 0.78 },
		RollOffMinDistance = 10,
		RollOffMaxDistance = 150,
		HitInterval = 0.06,
		HitIntervalBukishu = { Katana = 0.07, Zanbato = 0.2, Doku = 0.1 },
		HokokuKankaku = 0.8,
		Kankyo = { Fade = 1.5, Kankaku = { NiwaShishiodoshi = { 14, 24 } } },
	},
	Uchitori = {
		Oto = { Sound = "Guard", Speed = 1, Volume = 0.6 },
		SerifuDelay = 0.6,
		SerifuMatome = 5.5,
	},
	MusouOto = {
		Id = 87007318225151,
		Volume = 0.8,
	},
	Kanki = {
		Id = 122653341021654,
		Bamen = {
			Uchitori = { Hajime = 0.35, Nagasa = 1.85, Fade = 0.25, Volume = 0.5 },
			Seiatsu = { Hajime = 0.35, Nagasa = 1.85, Fade = 0.25, Volume = 0.5 },
			Ryoho = { Hajime = 0.35, Nagasa = 1.85, Fade = 0.25, Volume = 0.5 },
			Fushime = { Hajime = 0.35, Nagasa = 1.85, Fade = 0.25, Volume = 0.5 },
		},
	},
	GekihaEnshutsu = {
		Matome = 0.08,
		Punch = 1.12,
		MatomePunch = 1.25,
		MatomeFull = 10,
		LandingMin = 0.25,
		LandingMax = 0.45,
		FushimeInterval = 100,
		FushimeStrong = 500,
		FushimeMax = 1000,
		FushimeTime = { 0.9, 1.05, 1.6 },
		FushimePunch = { 1.3, 1.38, 1.45 },
		KasanIdo = 16,
		KasanSaidai = 0.5,
		DaiEnshutsuMax = 1,
		KasanMax = 2,
		SoshokuMax = 8,
		OtoInterval = 0.12,
		OtoMax = 2,
		OtoMatome = 3,
		Oto = {
			Matome = { Sound = "Cancel", Speed = 1.15, Volume = 0.3 },
			Fushime = {
				{ { Sound = "Confirm", Speed = 1, Volume = 0.5 } },
				{
					{ Sound = "Confirm", Speed = 0.85, Volume = 0.55 },
					{ Sound = "Cancel", Speed = 0.9, Volume = 0.45 },
				},
				{
					{ Sound = "Confirm", Speed = 0.75, Volume = 0.6 },
					{ Sound = "Cancel", Speed = 0.8, Volume = 0.5 },
				},
			},
		},
	},
	DaiEnshutsu = {
		Kieru = 0.3,
		HikeiTime = 1.5,
		SeiatsuTime = 1.4,
		KikiTime = 1.6,
	},
	Sumiobi = {
		MihonWidth = 1280,
		MihonHeight = 720,
		ScaleMax = 2,
		Soko = 0.55,
		NagasaMin = 0.75,
		Chijimi = 0.05,
		TouchMojiMin = 16,
		KeigenIn = 0.12,
		Uchikiri = 0.15,
		Fushime = {
			Chushin = 187,
			Haba = 1100,
			Takasa = 150,
			ObiUe = 12,
			ObiTakasa = 130,
			MojiSize = 96,
			Kaku = { 0.8, 0.9, 1 },
			ObiIn = 0.12,
			MojiAt = 0.08,
			MojiIn = 0.22,
			MojiScale = 1.08,
			MojiScaleTime = 0.3,
			ShibukiAt = 0.12,
			ShibukiTime = 0.58,
			ShibukiScale = { 0.4, 1.25 },
			Zure = 6,
		},
		Hikei = {
			Chushin = 200,
			Haba = 1050,
			Takasa = 192,
			ObiUe = 64,
			ObiTakasa = 128,
			ObiKoi = 0.82,
			KaoX = 110,
			KaoSize = 200,
			KaoKiri = 8,
			MeiX = 336,
			MeiY = 74,
			MeiTakasa = 76,
			InHaba = 40,
			InTakasa = 56,
			InSize = 17,
			MeiSize = 76,
			Kan = 16,
			FudaSize = 13,
			FudaShita = 10,
			SetsumeiY = 154,
			SetsumeiSize = 17,
			SetsumeiHaba = 0.93,
			SetsumeiShita = 10,
			ButtonAida = 4,
			HaichiMachi = 0.15,
			ObiIn = 0.12,
			KaoAt = 0.08,
			KaoFade = 0.1,
			KaoSlide = 0.18,
			KaoZure = 60,
			MeiAt = 0.14,
			MeiIn = 0.2,
			SetsumeiAt = 0.26,
			SetsumeiFade = 0.15,
			Zure = 40,
		},
	},
	Bgm = {
		Volume = {
			Lobby = 0.3,
			EventScene = 0.25,
			Battle = 0.3,
			Victory = 0.35,
			Defeat = 0.3,
		},
		FadeTime = 1.5,
	},
	BattleStatus = {
		TimeWarning = 300,
		TimeDanger = 60,
		ManMin = 100000,
		Ichidan = false,
	},
	Minimap = {
		UpdateInterval = 0.25,
		KusenRate = 0.5,
		KusenBlink = 0.5,
		KosenOwariTime = 5,
		ChumokuAngle = 20,
		ChumokuMinDistance = 15,
		ChumokuDelay = 0.6,
		ChumokuNearAngle = 6,
		ChumokuNearMin = 3,
		ChumokuNearDelay = 1.2,
		ChumokuMaxDistance = 120,
		ChumokuKeepDistance = 160,
		ChumokuMarkHeight = 11,
		ChumokuMarkMaxDistance = 600,
		ShikakeKyochoTime = 1.2,
		ShikakeKyochoScale = 2,
		MojiFudaMax = 3,
		MojiFudaYohaku = 2,
		MemberMinScale = 0.8,
		SenMinHaba = 1,
		MemberHishi = true,
		MemberHishiHen = 0.886,
	},
	TouchControls = {
		DesignWidth = 1120,
		DesignHeight = 640,
		Margin = 24,
		Gap = 12,
		AttackSize = 140,
		ChargeKogekiSize = 110,
		GuardSize = 94,
		OugiSize = 94,
		HikeiWidth = 140,
		HikeiHeight = 96,
		TabletHikeiWidth = 88,
		TabletHikeiHeight = 56,
		TabletBotanGap = 10,
		TabletAttackSize = 88,
		TabletChargeKogekiSize = 68,
		TabletGuardSize = 68,
		TabletOugiSize = 68,
		TabletJumpSize = 68,
		OugiTapMoveMax = 24,
		OugiTapTimeMax = 0.8,
		HikeiNoticeMax = 1,
		HikeiNoticeShiboriGyoMax = 3,
		HikeiNoticeHojiMax = 8,
		HikeiNoticeHoryuMax = 4,
		HikeiNoticeEKoho = false,
		HikeiNoticeFKoho = false,
		HikeiNoticeFTekiKyori = 60,
		HikeiNoticeJumpHoshu = false,
		HikeiNoticeJumpHoshuSize = 120,
		HikeiNoticeBunrui = false,
		HikeiNoticeSousaYokushi = false,
		HikeiNoticeFudaKoho = "Off",
		HikeiNoticeFudaMieruDake = false,
		HikeiNoticeKeizokuSage = false,
		HikeiNoticeSousaMamoru = false,
		HikeiNoticeYusenJun = false,
		HikeiNoticeKomaShindan = false,
		HikeiNoticeKeizokuMamoru = false,
		HikeiNoticeShippaiTanbun = false,
	},
	SmallScreen = {
		Width = 1000,
		Height = 480,
		SumahoShortSide = 480,
		Margin = 8,
		Gap = 8,
		MinTextSize = 12,
		MinTouchSize = 44,
		PanelMinWidth = 360,
		PanelMaxWidth = 460,
		DialogueHeight = 128,
		DialogueFaceSize = 104,
		SkipWidth = 220,
		SkipHeight = 52,
	},
	Tsuiju = {
		Kankaku = 0.3,
		WalkSpeed = 30,
		TachiKankaku = 5,
		Narabi = {
			{ Ushiro = 3, Yoko = -15 },
			{ Ushiro = 3, Yoko = 15 },
			{ Ushiro = 6, Yoko = -19 },
			{ Ushiro = 6, Yoko = 19 },
		},
		Retsu = 8,
		Torinaoshi = 2,
		Tochaku = 1.5,
		UtsusuKyori = 80,
		UtsusuTakasa = 30,
		OkureKyori = 25,
		OkureByo = 6,
		YarinaoshiMachi = 1,
		Kogeki = {
			Suru = true,
			Hani = 9,
			Todoku = 7,
			Kankaku = 2,
			KiruMa = 0.3,
			Damage = 10,
			Reaction = "Flinch",
			Knockback = 0,
		},
		Kata = {
			Suru = true,
			KogekiKitei = 10,
			Kogeki = { Atoza = 20.16 },
			Hayasa = { Atoza = 1.44 },
			Nerau = 30,
			SemeHani = 40,
			Buki = { Atoza = true, KariYui = true, KariRei = true, KariShion = true, KariAnne = true },
		},
		Tairyoku = {
			Max = 600,
			HinshiRate = 0.3,
			TekiHeiDamage = 2,
			ShoBairitsu = 0.5,
		},
		Kakomare = {
			KagenRate = 0.2,
			HeruByo = 0.75,
			HitoHeruByo = {
				KariYui = 2.0,
				KariAnne = 0.70,
			},
			TasukeModoshiRate = 0.5,
			HeisuKagenRate = 0,
		},
		Doko = {
			Ban = 5,
			Hani = 120,
		},
		HitoSpeed = {
			KariYui = 24,
			KariAnne = 24,
			KariRei = 22,
			KariShion = 22,
			Atoza = 22,
		},
		Shinro = {
			ShoHani = 50,
			OiHani = 200,
			KirikaeSa = 10,
			MonMae = 16,
			ShuryoMonMae = 26,
			ShoDamage = 3,
			GoeiHeiShoDamage = 3,
		},
		Butai = {
			Heisu = 40,
			SentoHani = 60,
			Speed = 26,
			KotaiSpeed = 26,
			Torinaoshi = 6,
			MamoriHani = 32,
			KaseiHani = 36,
			KaseiMinHeisu = 5,
			KirikaeSa = 8,
			RidatsuKyori = 70,
			RidatsuByo = 6,
			SemeHani = 16,
			SemeMaai = 3,
			JinZure = 4,
		},
	},
}

local ALLOWED_TYPES = { number = true, string = true, boolean = true, table = true }

local function collectDisallowed(value: any, path: string, found: { string })
	if not ALLOWED_TYPES[type(value)] then
		table.insert(found, `{path} ({typeof(value)})`)
		return
	end
	if type(value) == "table" then
		for key, child in value do
			collectDisallowed(child, `{path}.{key}`, found)
		end
	end
end

test("整理の前後で全ての値が一致する", function()
	-- 整理の後に足した酉花の毒の武器種（#141）。手裏剣セットの写しに C4〜C6 の毒だけが足されていることも確かめる
	local doku = Config.Bukishu.Doku
	for _, group in { "Attack", "ChargeKogeki" } do
		for index, timeline in (doku :: any)[group] :: { Config.ActionTimeline } do
			for _, hit in timeline.Hits :: { Config.HitDef } do
				expect(hit.Doku == true).toBe(group == "ChargeKogeki" and index >= 4)
				hit.Doku = nil
			end
		end
	end
	expect(doku).toEqual(SNAPSHOT.Bukishu.Shuriken)
	SNAPSHOT.Bukishu.Doku = doku
	for _, hit in SNAPSHOT.Ougi.Timelines.PoisonShuriken.Hits do
		hit.Mitame = "Shuriken"
	end
	SNAPSHOT.Ketchaku = Config.Ketchaku
	SNAPSHOT.HibanaHade.Doku = Config.HibanaHade.Doku
	SNAPSHOT.HibanaHade.ShimeWaza.Doku = Config.HibanaHade.ShimeWaza.Doku
	SNAPSHOT.Furinuki.Waza.Doku = Config.Furinuki.Waza.Doku
	SNAPSHOT.Furinuki.Waza.Katana = Config.Furinuki.Waza.Katana
	SNAPSHOT.Furinuki.Waza.Zanbato = Config.Furinuki.Waza.Zanbato
	SNAPSHOT.Furinuki.Hade.BukishuIro = Config.Furinuki.Hade.BukishuIro
	SNAPSHOT.KameraYure = Config.KameraYure
	-- 置物の見た目の動き（#303）
	SNAPSHOT.OkimonoMitame = Config.OkimonoMitame
	-- 獣の体の立ち方と動き（#383 #384。Kemono.spec.luau が確かめる）
	SNAPSHOT.Kemono = Config.Kemono
	-- 部隊の交戦で上忍どうしが戦う間の見た目だけの型（#102）
	SNAPSHOT.KosenFuri = Config.KosenFuri
	-- 記録の保存のやり直しと、閉じるときの上限（#150）
	SNAPSHOT.PlayerStore = Config.PlayerStore
	-- 出撃と帰還でサーバーを移る経路（#187）
	SNAPSHOT.Ido = Config.Ido
	-- 戦場へ出るときの暗転（#352）
	SNAPSHOT.Anten = Config.Anten
	-- ロビーの募集（#188）
	SNAPSHOT.Boshu = Config.Boshu
	-- 出撃前の画面の全画面の配置（#185）
	SNAPSHOT.SentakuZenmen = Config.SentakuZenmen
	SNAPSHOT.MutoDoriMitame = Config.MutoDoriMitame
	SNAPSHOT.KintonMitame = Config.KintonMitame
	SNAPSHOT.Kamae = Config.Kamae
	SNAPSHOT.KuchuUde = Config.KuchuUde
	SNAPSHOT.Kyoten.YukaSage = Config.Kyoten.YukaSage
	-- 個体の撃破と交戦の計算の重なりを寄せる比較（#102。既定は切）
	SNAPSHOT.Kyoten.Jufuku = Config.Kyoten.Jufuku
	SNAPSHOT.Sound.FuriMae = Config.Sound.FuriMae
	SNAPSHOT.Sound.Hajime = Config.Sound.Hajime
	SNAPSHOT.TemaeTomei = Config.TemaeTomei
	SNAPSHOT.KuraSukashi = Config.KuraSukashi
	-- カルマの型と気絶（#108）
	SNAPSHOT.Kata.Kojin = Config.Kata.Kojin
	-- 味方の人物の型（#207。#332 で Tsuiju 節の Kata の Kojin から Kata 節の MikataKojin へ移した。付いてくる人物も伊賀3 の部隊の将も
	-- この表を読む）も同じく、値の写しを持たず今の値で比べる（型の中身は MikataKojin.spec が移す前の値と比べ、Tsuiju.spec・
	-- Ugoki.spec も確かめる）
	SNAPSHOT.Kata.MikataKojin = Config.Kata.MikataKojin
	SNAPSHOT.Kata.Hamari = Config.Kata.Hamari
	-- 十一の砦の罠の岩爺 3 人の、型の待ちの倍率（#202。値は Kata.spec.luau が確かめる）
	SNAPSHOT.Kata.MachiBairitsu = Config.Kata.MachiBairitsu
	-- 大技の予兆の記録を残す件数（#202 の計測用。値は YochoRireki.spec.luau が確かめる）
	SNAPSHOT.Kata.YochoRirekiMax = Config.Kata.YochoRirekiMax
	-- 仮の役の試験用の型（#194。既定では出さない）
	SNAPSHOT.Kata.Kari = Config.Kata.Kari
	-- 将が追う境界（#159 の PM判断 2026-11-20 15:45。値は下の検査と OiKyokai.spec.luau が確かめる）
	SNAPSHOT.Kata.OiKyokai = Config.Kata.OiKyokai
	-- アトザの逢魔刻の見た目（#108）
	SNAPSHOT.Kata.OmagatokiMitame = Config.Kata.OmagatokiMitame
	SNAPSHOT.Kata.Funshutsu = Config.Kata.Funshutsu
	SNAPSHOT.Kata.Hanafubuki = Config.Kata.Hanafubuki
	-- 狐火の光る玉の見た目（#293。値は ShurikenMitame.spec.luau が確かめる）
	SNAPSHOT.Kata.Kitsunebi = Config.Kata.Kitsunebi
	-- 三味線の音の波の見た目（#488。値は ShurikenMitame.spec.luau が確かめる）
	SNAPSHOT.Kata.Otonami = Config.Kata.Otonami
	-- 宙に書いて飛ばす漢字一字の見た目（#487。値は IchiyaEnshutsu.spec.luau と ShurikenMitame.spec.luau が確かめる）
	SNAPSHOT.Kata.Moji = Config.Kata.Moji
	-- 体の頭の上へ光の粒が昇る見た目（#410。祝詞の間の鉄砲隊。値は Iga4.spec.luau が確かめる）
	SNAPSHOT.Kata.NoboruHikari = Config.Kata.NoboruHikari
	-- 型の間、戦場を闇にする見た目（#299。値は Yami.spec.luau が確かめる）
	SNAPSHOT.Kata.YamiMitame = Config.Kata.YamiMitame
	-- 足元の予兆を闇と景色で読みやすくする共通の値（#318。値は YochoMitame.spec.luau が確かめる）
	SNAPSHOT.Kata.YochoMitame = Config.Kata.YochoMitame
	-- 伊賀3 の甲賀の敵将 5 人のチャージの型（#294〜#298）は、Config の終わりで敵のガードの反撃の表にも入る
	-- （表と型がそろうことは MusouFuttobi.spec.luau と TekiGuard.spec.luau が確かめる）
	for _, id in
		{
			"KariOto",
			"KariUka",
			"KariOen",
			"KariKogaBan2",
			"KariKogaBan4",
			"KariIchiya",
			"KariSeori",
			"KariMagoichi",
			"KariBenten",
			"KariNagisa",
			"KariKuon",
		}
	do
		for name, def in (Config.Kata.Kojin :: any)[id] do
			if def.Charge then
				SNAPSHOT.TekiGuard.Charge[name] = true
			end
		end
	end
	SNAPSHOT.Action.Kizetsu = Config.Action.Kizetsu
	-- ガードを割られた後の隙と、割れた時に通すダメージの割合（#402。値は Damage.spec.luau が確かめる）
	SNAPSHOT.Action.GuardWare = Config.Action.GuardWare
	SNAPSHOT.Guard.WareDamage = Config.Guard.WareDamage
	SNAPSHOT.Damage.KizetsuImmunity = Config.Damage.KizetsuImmunity
	-- 刀セットと斬馬刀セットは手で作ったクリップに合わせて発生と受付と倍率を決め直した（#141）
	SNAPSHOT.Bukishu.Katana = Config.Bukishu.Katana
	SNAPSHOT.Bukishu.Zanbato = Config.Bukishu.Zanbato
	-- 無双の各命中ののけぞりと最終段（#108 の PM判断 2026-11-04 07:34）
	SNAPSHOT.Ougi.Timelines.Katon = Config.Ougi.Timelines.Katon
	SNAPSHOT.Ougi.Timelines.PoisonShuriken = Config.Ougi.Timelines.PoisonShuriken
	SNAPSHOT.Ougi.Timelines.MutoDori = Config.Ougi.Timelines.MutoDori
	-- 無双の最終段の吹き飛び（#108 の PM判断 2026-11-04 21:04）
	SNAPSHOT.Ougi.Timelines.Kinton = Config.Ougi.Timelines.Kinton
	SNAPSHOT.MusouFuttobi = Config.MusouFuttobi
	-- 敵キャラの 3 段目とチャージの吹き飛び（#108 の PM判断 2026-11-04 22:45）
	SNAPSHOT.Kata.Jonin = Config.Kata.Jonin
	SNAPSHOT.Kata.Shuryo = Config.Kata.Shuryo
	-- 棍棒の接地音と敵将の型の音（#138 の PM判断 2026-11-04 07:34）
	SNAPSHOT.TatakiOto = Config.TatakiOto
	SNAPSHOT.KataOto = Config.KataOto
	-- 上忍と首領の倒れの遷移（#143 の PM判断 2026-11-04 07:34）
	SNAPSHOT.EnemyReaction.Seni = Config.EnemyReaction.Seni
	-- 待機の姿と打つ瞬間の顔（#143 #108 の PM判断 2026-11-04 07:34）
	SNAPSHOT.Taiki = Config.Taiki
	-- プレイヤーの自然回復（#136。Roblox の既定と同じ値。値は Shizenkaifuku.spec.luau が確かめる）
	SNAPSHOT.Stats.Shizenkaifuku = Config.Stats.Shizenkaifuku
	SNAPSHOT.Settchi = Config.Settchi
	SNAPSHOT.Appearance.BoneKaoUchi = Config.Appearance.BoneKaoUchi
	-- 画面の上部の会話の枠（#125・#126 の PM判断 2026-11-10 18:03。見た目だけ）
	SNAPSHOT.KaiwaWaku = Config.KaiwaWaku
	-- 会話の帯（#182 の PM判断 2026-11-28。見た目だけ。値は KaiwaObi.spec.luau が確かめる）
	SNAPSHOT.KaiwaObi = Config.KaiwaObi
	-- 区画の景色（伊賀1の夜明け前から朝日。見た目だけ）
	SNAPSHOT.Keshiki = Config.Keshiki
	-- 開始の会話の流し方の比較案（#87）
	SNAPSHOT.Kaishi = Config.Kaishi
	-- 目標の指示の丸い強調（#184。見た目だけ。値は Mokuhyo.spec.luau が確かめる）
	SNAPSHOT.Mokuhyo = Config.Mokuhyo
	-- 段階の目標（#159。灰箱の仮の値。値は Dankai.spec.luau が確かめる）
	SNAPSHOT.Dankai = Config.Dankai
	-- 攻城兵器（#244。仮の値。値は Heiki.spec.luau が確かめる）
	SNAPSHOT.Heiki = Config.Heiki
	-- 援軍の門（#247。仮の値。値は EngunMon.spec.luau が確かめる）
	SNAPSHOT.EngunMon = Config.EngunMon
	-- 持ち場を行き来する将（#452。仮の値。値は Ikiki.spec.luau が確かめる）
	SNAPSHOT.Ikiki = Config.Ikiki
	-- 行き来する将の閉じた自軍の門の跳び越え（#467。仮の値。値は IkikiTobi.spec.luau が確かめる）
	SNAPSHOT.IkikiTobi = Config.IkikiTobi
	-- 倒せない強敵（#249。仮の値。値は Iga3.spec.luau が確かめる）
	SNAPSHOT.Kyoteki = Config.Kyoteki
	-- 将の登場の煙（#336。仮の値。値は Tojo.spec.luau が確かめる）
	SNAPSHOT.Tojo = Config.Tojo
	-- 拠点の守備の補充を拠点の中央から出す（#482。仮の値。値は ShubiChuo.spec.luau が確かめる）
	SNAPSHOT.ShubiChuo = Config.ShubiChuo
	-- 全身のオーラの種類と現れの演出（#331。仮の値。値は Aura.spec.luau が確かめる）
	SNAPSHOT.Aura = Config.Aura
	-- 敵の罠（#270。仮の値。値は Wana.spec.luau が確かめる）
	SNAPSHOT.Wana = Config.Wana
	-- 窮地（#339。仮の値。値は Kyuchi.spec.luau が確かめる）
	SNAPSHOT.Kyuchi = Config.Kyuchi
	-- 将の弱体（#372。仮の値。値は Jakutai.spec.luau が確かめる）
	SNAPSHOT.Jakutai = Config.Jakutai
	-- 無限の追手（#212。仮の値。値は OiteMugen.spec.luau が確かめる）
	SNAPSHOT.OiteMugen = Config.OiteMugen
	-- 増援の来襲の知らせ（#330。仮の値。値は RaishuNotice.spec.luau が確かめる）
	SNAPSHOT.Raishu = Config.Raishu
	-- 門（#159。灰箱の仮の値。値は Mon.spec.luau が確かめる）
	SNAPSHOT.Mon = Config.Mon
	-- 城の見た目の部品に貼る画像の ID（#373。値は WanaKazari.spec.luau が確かめる）
	SNAPSHOT.ShiroHari = Config.ShiroHari
	-- 味方軍の前線の拠点の危機の案内（#134。値は KyotenKiki.spec.luau が確かめる）
	SNAPSHOT.KyotenKiki = Config.KyotenKiki
	-- 置物の当たり（#129。値は OkimonoAtari.spec.luau が確かめる）
	SNAPSHOT.OkimonoAtari = Config.OkimonoAtari
	-- 体の重なりをよける（#196。値は下の Kasanari の検査と EnemySpacing.spec.luau が確かめる）
	SNAPSHOT.Kasanari = Config.Kasanari
	-- 近くの味方への短い加勢（#102。値は Engun.spec.luau が確かめる）
	SNAPSHOT.Engun = Config.Engun
	-- 頭上の体力バーの中身の最小の幅（#214。値は TairyokuBar.spec.luau が確かめる）
	SNAPSHOT.TairyokuBar = Config.TairyokuBar
	-- 見た目を作る重さの上限（#317。仮の値。値は Omosa.spec.luau が確かめる）
	SNAPSHOT.Omosa = Config.Omosa
	-- 部隊の飛び道具（#402。仮の値。値は Tobidogu.spec.luau が確かめる）
	SNAPSHOT.Tobidogu = Config.Tobidogu
	-- 撃たれた向きの印（#476。見た目の仮の値。値は UtaretaMuki.spec.luau が確かめる）
	SNAPSHOT.UtaretaMuki = Config.UtaretaMuki
	-- 天気（#404。仮の値。値は Tenki.spec.luau と Keshiki.spec.luau が確かめる）
	SNAPSHOT.Tenki = Config.Tenki
	-- イベントシーンの寄せたショット（#415 の side④。値は EventScenes.spec.luau が確かめる）
	SNAPSHOT.EventSceneYori = Config.EventSceneYori
	-- 伊賀4（#399）の値は、Config の終わりで各節の表へ足す（値は Iga4.spec.luau が確かめる。Kata 節の Kojin・Hamari・
	-- Kari は上で今の値と比べている）
	SNAPSHOT.Butai.Heisu.Iga4 = Config.Butai.Heisu.Iga4
	SNAPSHOT.Butai.HeisuBairitsu.Iga4 = Config.Butai.HeisuBairitsu.Iga4
	SNAPSHOT.Shiki.StageInitial.Iga4 = Config.Shiki.StageInitial.Iga4
	SNAPSHOT.Kyoten.StageTaikyu.Iga4 = Config.Kyoten.StageTaikyu.Iga4
	expect(Config).toEqual(SNAPSHOT)
	-- 確かめるために消した毒を戻す
	for _, index in { 4, 5, 6 } do
		for _, hit in doku.ChargeKogeki[index].Hits :: { Config.HitDef } do
			hit.Doku = true
		end
	end
end)

test("値は数値・文字列・真偽値と表だけで、Roblox の型を含まない", function()
	local found = {}
	collectDisallowed(Config, "Config", found)
	expect(found).toEqual({})
end)

test(
	"負荷の記録の需要の山は、しきい値が小さい順で場面の需要（旧既定の上限 40）から始まり、今の既定の上限も数え、移動の速さは補充のテンポの記録と同じ",
	function()
		local p = Config.KotaiFuka
		-- 場面の需要は 10/21 の記録と比べる旧既定の上限 40 のまま。今の上限に届いたかとは別に数える
		expect(p.BamenJuyo).toBe(40)
		expect(p.JuyoShikii[1]).toBe(p.BamenJuyo)
		for index = 2, #p.JuyoShikii do
			expect(p.JuyoShikii[index] > p.JuyoShikii[index - 1]).toBe(true)
		end
		-- 需要が今の既定の上限以上だった回数も数える
		expect(table.find(p.JuyoShikii, Config.GeninKotai.MaxKotai) ~= nil).toBe(true)
		expect(p.BamenMax >= 1).toBe(true)
		expect(p.IdouSokudo).toBe(Config.HojuTempo.IdouSokudo)
		-- 撃破の後とみなす秒は、数える間隔の数回分で、空白に数える秒以下
		expect(p.GekihaGo >= p.Interval * 2 and p.GekihaGo <= p.KuhakuMin).toBe(true)
		-- 描画の間引きは、Studio の 15 fps（Heartbeat 60 回の 0.25）を間引きに、60 fps を前面にする割合
		expect(p.KanbikiWariai > 0.25 and p.KanbikiWariai < 1).toBe(true)
		-- 入力の反応は、押しっぱなしの送り直し（0.1 秒）より長く空けた送信を測り、空ける秒より長く始まりを待つ
		expect(p.HannouKankaku > 0.1 and p.HannouSaidai >= p.HannouKankaku).toBe(true)
	end
)

test(
	"特技ツリーは操作キャラクター全員にあり、定義表の操作キャラクターにだけ置く",
	function()
		for id, character in Characters.definitions do
			if character.playable then
				expect(Config.Tokugi.Trees[id] ~= nil).toBe(true)
			end
		end
		for id in Config.Tokugi.Trees do
			local character = Characters.get(id)
			expect(character ~= nil and character.playable).toBe(true)
		end
	end
)

test(
	"記録の保存で閉じるときに待つ上限は、Roblox が BindToClose を打ち切る 30 秒より短い（#150）",
	function()
		expect(Config.PlayerStore.TojiruMachi < 30).toBe(true)
		expect(Config.PlayerStore.KakinaoshiMachi > 0).toBe(true)
	end
)

test("特技ツリーの特技はキャラクターごとに 8〜12 個", function()
	for _, tree in Config.Tokugi.Trees do
		expect(#tree >= 8 and #tree <= 12).toBe(true)
	end
end)

test(
	"特技ツリーの前提は同じキャラクターのツリーにあり、めぐらず、能力値の名前が正しい",
	function()
		for id, tree in Config.Tokugi.Trees do
			local problems = Tokugi.validateTree(tree)
			if #problems > 0 then
				error(`{id} の特技ツリー: {table.concat(problems, "、")}`)
			end
		end
	end
)

test("特技1つの補正は数％（掛ける値は 1.1 倍まで、足す値は 3 まで）", function()
	for _, tree in Config.Tokugi.Trees do
		for _, definition in tree do
			if definition.Multiply then
				expect(definition.Multiply > 1 and definition.Multiply <= 1.1).toBe(true)
			end
			if definition.Add then
				expect(definition.Add > 0 and definition.Add <= 3).toBe(true)
			end
		end
	end
end)

test("特技を全部覚えても、能力値は基本値の 1.2 倍まで（防御は +5 まで）", function()
	for id, tree in Config.Tokugi.Trees do
		local all = {}
		for _, definition in tree do
			table.insert(all, definition.Id)
		end
		local base = Stats.baseOf(id) :: Stats.Values
		local grown = Stats.compute(base, Tokugi.modifiersOf({ makimono = 0, tokugi = all }, tree))
		for _, name in Stats.names do
			local before = (base :: any)[name]
			local after = (grown :: any)[name]
			expect(after >= before).toBe(true)
			if name == "Defense" then
				expect(after <= before + 5).toBe(true)
			else
				expect(after <= before * 1.2 + 1e-9).toBe(true)
			end
		end
	end
end)

test("巻物の得かたの値は 0 以上で、撃破数の割る数は 1 以上", function()
	local makimono = Config.Tokugi.Makimono
	expect(makimono.Gekihasu >= 1).toBe(true)
	expect(makimono.GekihasuMax >= 0).toBe(true)
	expect(makimono.Shori >= 0).toBe(true)
end)

test(
	"秘計の系統の定義に誤りが無い（系統がそろい、どの秘計も1つの系統にだけあり、覚える熟練度は 0 から増えていく）",
	function()
		expect(Jukurendo.validate()).toEqual({})
	end
)

test("最初から覚えている秘計で、新規の人も持ち込みの上限まで選べる", function()
	expect(#Jukurendo.initialHikei() >= Hikei.MOCHIKOMI_MAX).toBe(true)
end)

test(
	"下忍の個体の体の先読みの数は軍の個体の上限と同数で、プールに置ける数の上限は先読みの数より多い",
	function()
		local pool = Config.KotaiPool
		local p = Config.GeninKotai
		-- 敵軍は、近くに味方軍の部隊がいなければ上限まで出す
		expect(pool.Prewarm.Tekigun).toBe(p.MaxKotai)
		-- 味方軍の個体は、まとまりごとの取り分 × MikataRate の切り捨ての合計なので、1人（まとまりが1つ）の
		-- MaxKotai × MikataRate の切り捨てが一番多い
		expect(pool.Prewarm.Mikatagun).toBe(math.floor(p.MaxKotai * p.MikataRate + 1e-9))
		for _, gun in Gun.list do
			local prewarm = pool.Prewarm[gun]
			local maxIdle = pool.MaxIdle[gun]
			expect(prewarm >= 0 and prewarm == math.floor(prewarm)).toBe(true)
			-- 上限が先読みの数以下だと、倒れた体を見せている間に作り足した体をプールに置ききれない
			expect(maxIdle > prewarm and maxIdle == math.floor(maxIdle)).toBe(true)
		end
		expect(pool.PrewarmPerFrame >= 1).toBe(true)
	end
)

test(
	"個体どうしの戦いは、交戦する部隊の個体に届く距離から相手を探し、選んだ相手は探す距離より離れても少しは追う",
	function()
		local zensen = Config.Zensen
		expect(zensen.SearchRange >= Config.Kosen.StartDistance + Config.GeninKotai.Spread).toBe(true)
		expect(zensen.KeepRange >= zensen.SearchRange).toBe(true)
		expect(zensen.GiveUp > zensen.AttackInterval + zensen.AttackRandom).toBe(true)
		expect(zensen.MaxPerAite >= 1 and zensen.MaxPerAite == math.floor(zensen.MaxPerAite)).toBe(true)
	end
)

test("個体どうしの1回の攻撃では倒れず、何回か斬り合ってから倒れる", function()
	local damage = Config.Zensen.Damage
	expect(damage > 0 and damage * 3 <= Config.Genin.MaxHealth).toBe(true)
end)

test(
	"個体どうしの1撃の軍の強さは両軍で同じで、士気と支配エリアが同じなら下忍を倒す回数もそろう。交戦の計算の軍の強さ（味方軍がやや弱い）は変えない",
	function()
		-- #89 の PM判断 2026-10-22 09:45。近くで斬り合う個体どうしの1撃だけ、交戦の計算の固定の差（味方軍 0.9）を外す
		expect(Kotaisen.strengthOf("Mikatagun")).toBe(Kotaisen.strengthOf("Tekigun"))
		local function side(gun: Gun.Gun): Kosen.Side
			return { heisu = 30, shiki = 50, strength = Kotaisen.strengthOf(gun), shihaiArea = 1 }
		end
		local mikata = Kotaisen.damage(side("Mikatagun"), side("Tekigun"))
		local teki = Kotaisen.damage(side("Tekigun"), side("Mikatagun"))
		expect(mikata).toBe(teki)
		expect(Kotaisen.kaisuOf(mikata, Config.Genin.MaxHealth)).toBe(Kotaisen.kaisuOf(teki, Config.Genin.MaxHealth))
		-- 遠くの交戦（交戦の計算）は味方軍を敵軍よりやや弱くしたまま
		expect(Config.Kosen.GunStrength.Mikatagun < Config.Kosen.GunStrength.Tekigun).toBe(true)
	end
)

test(
	"交戦中の敵軍の個体がプレイヤーを狙う距離は、攻撃トークンを受け取れる距離以下",
	function()
		expect(Config.Zensen.AggroRange > 0 and Config.Zensen.AggroRange <= Config.KogekiToken.Range).toBe(true)
	end
)

test(
	"下忍の移動のモーションに移る速さは下忍の歩く速さより遅く、待機に移るまでの秒数は考える間隔より長い",
	function()
		local params = Config.GeninMotion
		expect(params.Interval > 0).toBe(true)
		expect(params.MoveThreshold > 0 and params.MoveThreshold < Config.Genin.WalkSpeed).toBe(true)
		-- 考える間隔ごとの歩き直しの間の止まりで待機に移ると、走りのモーションを流し直してしまう
		expect(params.IdleDelay > Config.EnemyAI.AITickInterval).toBe(true)
		expect(params.RunSpeed > 0).toBe(true)
		expect(params.LocomotionFade >= 0 and params.ActionFade >= 0).toBe(true)
	end
)

test(
	"下忍と窓口の上忍の斬りは、攻撃の間隔の中で斬り、踏み込みは斬る瞬間に終わる区間に収まる",
	function()
		-- #99 の PM判断 2026-10-23。一般兵の斬りの踏み込みは仮 0.5 スタッド
		expect(Config.Genin.Fumikomi).toBe(0.5)
		for _, def in { Config.Genin, Config.Jonin } do
			expect(def.KiruMa > 0 and def.KiruMa < def.AttackCooldown).toBe(true)
			expect(def.FumikomiJikan >= 0 and def.FumikomiJikan <= def.KiruMa).toBe(true)
			expect(def.Fumikomi >= 0).toBe(true)
			expect(def.KiruKakudo > 0 and def.KiruKakudo <= 360).toBe(true)
		end
	end
)

test(
	"将が追う境界は既定で効き、外した相手を戻す距離は外す距離より手前（行き来でばたつかない）",
	function()
		-- #159 の PM判断 2026-11-20 15:45。仮の値
		local kyokai = Config.Kata.OiKyokai
		assert(kyokai, "Config.Kata.OiKyokai が無い")
		expect(kyokai.Yuko).toBe(true)
		expect(kyokai.Deru).toBe(120)
		expect(kyokai.Modoru).toBe(105)
		expect(kyokai.Modoru > 0 and kyokai.Modoru < kyokai.Deru).toBe(true)
	end
)
