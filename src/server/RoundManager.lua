--!strict
local RoundManager = {}

local ALLOWED: {[string]: {[string]: boolean}} = {
    Waiting = { Intermission = true },
    Intermission = { Waiting = true, Countdown = true },
    Countdown = { Active = true, Cleanup = true },
    Active = { Results = true, Cleanup = true },
    Results = { Cleanup = true },
    Cleanup = { Waiting = true },
}

local state: string = "Waiting"
local roundId = 0
local stateChangedAt = os.clock()

function RoundManager.Transition(nextState: string, timeLeft: number?, extra: string?)
    local allowed = ALLOWED[state]
    assert(allowed and allowed[nextState], ("Invalid round transition: %s -> %s"):format(state, tostring(nextState)))

    state = nextState
    stateChangedAt = os.clock()

    return {
        Phase = state,
        Time = timeLeft or 0,
        Round = roundId,
        Extra = extra or "",
        ChangedAt = stateChangedAt,
    }
end

function RoundManager.BeginRound(): number
    assert(state == "Countdown", "A round can only begin from Countdown")
    roundId += 1
    return roundId
end

function RoundManager.IsCurrent(token: number): boolean
    return token == roundId
end

function RoundManager.IsActive(): boolean
    return state == "Active"
end

function RoundManager.GetState(): string
    return state
end

function RoundManager.GetRoundId(): number
    return roundId
end

return RoundManager
