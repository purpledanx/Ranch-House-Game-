-- Defines tunable timing, distance, and difficulty defaults.
return table.freeze({
	StudsPerMeter = 5.9,
	Tick = 0.2,

	IdleMin = 2,
	IdleMax = 6,
	ActionTimeout = 30,

	HuntDuration = 30,
	HuntGrace = 3,
	HuntCooldown = 25,

	BaseSpeed = 6,
	KillRange = 3,
	SightRange = 80,

	VoiceRange = 9,
	YokaiVoiceRange = 2.5,
	InteractionRange = 12,
	SpiritBoxRange = 12,

	SoundMemory = 5,
	VoiceReportInterval = 0.2,

	SanityDrain = 0.12,
})
