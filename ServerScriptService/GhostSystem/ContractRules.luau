--!strict

local ContractRules = {}

export type Team = { Present: number, Dead: number, Aboard: number }
export type Outcome = "Departed" | "TeamWipe" | "Abandoned"

function ContractRules.Outcome(team: Team, requestedDeparture: boolean): Outcome?
	if team.Present == 0 then
		return "Abandoned"
	end
	local living = team.Present - team.Dead
	if living == 0 then
		return "TeamWipe"
	end
	if requestedDeparture and team.Aboard == living then
		return "Departed"
	end
	return nil
end

return table.freeze(ContractRules)
