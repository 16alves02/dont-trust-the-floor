--!nonstrict
-- Privacy-conscious aggregate analytics via Roblox AnalyticsService.
-- Events carry no personal data: no names, no chat, no free text.
-- Only funnel/progression/failure signals the owner needs to operate.

local AnalyticsService = game:GetService("AnalyticsService")

local Analytics = {}

local function log(player, eventName, value)
	pcall(function()
		AnalyticsService:LogCustomEvent(player, eventName, value or 1)
	end)
end

function Analytics.sessionStart(player, canSave)
	log(player, "session_start", if canSave then 1 else 0)
end

function Analytics.lighthouseStage(player, stage)
	log(player, "lighthouse_stage", stage)
end

function Analytics.discovery(player)
	log(player, "discovery", 1)
end

function Analytics.missionClaim(player)
	log(player, "mission_claim", 1)
end

function Analytics.saveFailed(player)
	log(player, "save_failed", 1)
end

return Analytics
