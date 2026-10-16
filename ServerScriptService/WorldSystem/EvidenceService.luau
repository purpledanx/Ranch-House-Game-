-- Stores temporary evidence signals and recent activity.
local EvidenceService = {}
EvidenceService.__index = EvidenceService

function EvidenceService.new(clock)
	return setmetatable(
		{ _clock = clock or os.clock, _signals = {}, _activity = {} },
		EvidenceService
	)
end

function EvidenceService:Add(kind, position, value, duration, source)
	local signal = {
		Kind = kind,
		Position = position,
		Value = value,
		Expires = self._clock() + (duration or 20),
		Source = source,
	}
	table.insert(self._signals, signal)
	return signal
end

function EvidenceService:RecordActivity(value)
	table.insert(self._activity, { Time = self._clock(), Value = value })
end

function EvidenceService:Read(kind, position, radius)
	local result = {}
	for _, signal in ipairs(self._signals) do
		if
			signal.Expires > self._clock()
			and signal.Kind == kind
			and (signal.Position - position).Magnitude <= radius
		then
			table.insert(result, signal)
		end
	end
	return result
end

function EvidenceService:Step()
	local now = self._clock()
	for i = #self._signals, 1, -1 do
		if self._signals[i].Expires <= now then
			table.remove(self._signals, i)
		end
	end
	for i = #self._activity, 1, -1 do
		if now - self._activity[i].Time > 60 then
			table.remove(self._activity, i)
		end
	end
end

function EvidenceService:GetActivity()
	local result = {}
	for _, sample in ipairs(self._activity) do
		table.insert(result, table.clone(sample))
	end
	return result
end

function EvidenceService:Clear(kind)
	for i = #self._signals, 1, -1 do
		if self._signals[i].Kind == kind then
			table.remove(self._signals, i)
		end
	end
end
return EvidenceService
