local _, ns = ...

ns.Daylight = {}

local MIN_MINOR = 18
local FONT_SIZE = 13

-- DaylightUI is optional. The skin is on only when its API is major 1 and has the window kit (minor 18).
function ns.Daylight.Api()
	local api = DaylightUI and DaylightUI.API
	if type(api) == "table" and api.major == 1 and (api.minor or 0) >= MIN_MINOR then
		return api
	end
end

function ns.Daylight.Ink(api, role)
	local color = api.Colors()[role] or api.Colors().TEXT
	return color[1] or color.r, color[2] or color.g, color[3] or color.b
end

function ns.Daylight.StyleText(api, fontString, role)
	fontString:SetFont(api.Font(), FONT_SIZE, "")
	fontString:SetTextColor(ns.Daylight.Ink(api, role))
end

-- A flat window in the DaylightUI shell: title, close button and accent line, with no Blizzard art.
function ns.Daylight.CreateWindow(api, name, title)
	local frame = CreateFrame("Frame", name, UIParent)
	frame:SetSize(720, 480)
	frame:SetPoint("CENTER")
	frame:SetFrameStrata("HIGH")
	api.Skin(frame, { window = true })
	local text = api.Text(frame, "title")
	text:SetPoint("TOPLEFT", 16, -14)
	text:SetText(title)
	local close = api.Close(frame, function()
		frame:Hide()
	end)
	close:SetPoint("TOPRIGHT", -10, -10)
	local content = CreateFrame("Frame", nil, frame)
	content:SetPoint("TOPLEFT", 12, -70)
	content:SetPoint("BOTTOMRIGHT", -12, 12)
	frame.content = content
	return frame
end

function ns.Daylight.CreateSearch(api, frame, placeholder, onChange)
	local box = api.Input(frame, { search = true, hint = placeholder, onChange = onChange })
	box:SetSize(200, 24)
	box:SetPoint("TOPRIGHT", -44, -12)
	return box
end

-- Returns a switch with a label. SetOn(value) shows the state. The caller sets OnClick.
function ns.Daylight.CreateSwitch(api, frame, label)
	local switch = api.Switch(frame)
	switch:SetPoint("TOPLEFT", 326, -40)
	local text = api.Text(frame, "body")
	text:SetPoint("LEFT", switch, "RIGHT", 8, 0)
	text:SetText(label)
	return switch
end

function ns.Daylight.StyleRow(api, button)
	local r, g, b = api.Accent()
	button.selected:SetColorTexture(r, g, b, 0.18)
	button.line:SetColorTexture(r, g, b, 0.35)
	button:SetHighlightTexture("Interface\\Buttons\\WHITE8x8")
	local highlight = button:GetHighlightTexture()
	if highlight then
		highlight:SetVertexColor(1, 1, 1, 0.06)
	end
end

function ns.Daylight.StyleLabel(api, fontString, header)
	ns.Daylight.StyleText(api, fontString, header and "VALUE" or "TEXT")
end
