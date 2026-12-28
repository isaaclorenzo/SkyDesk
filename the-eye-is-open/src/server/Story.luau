--!strict
-- La historia de cada jugador: páginas que caen del tornado, criaturas que ya conoce, recuerdos y finales.
-- La página es la misma para todos y no se gasta: cada cual lee la SUYA siguiente. Encontrarla juntos no quita nada a nadie.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Almanac = require(Shared.Almanac)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Sessions = require(script.Parent.Sessions)
local Storm = require(script.Parent.Storm)
local Badges = require(script.Parent.Badges)

local Story = {}
Story.page = nil :: Vector3?
local dice = Random.new()

---------------------------------------------------------------- Título sobre la cabeza
function Story.title(session: Sessions.Session): string?
	local story = session.data.story
	if story.edition > 3 then
		return Almanac.Endings.Door.title
	elseif story.edition > 2 then
		return Almanac.Endings.Rose.title
	end
	local ending = Almanac.Endings[story.ending]
	return if ending then ending.title else nil
end

function Story.dress(session: Sessions.Session)
	local title = Story.title(session)
	session.player:SetAttribute("Rose", session.data.story.edition > 2)
	session.player:SetAttribute("Home", session.data.story.edition > 3) -- han bajado todos
	local root = Sessions.root(session)
	if not title or not root then
		return
	end
	local tag = (root:FindFirstChild("Title") or Instance.new("BillboardGui")) :: any
	tag.Name = "Title"
	tag.Size = UDim2.fromScale(9, 1.1)
	tag.StudsOffsetWorldSpace = Vector3.new(0, 4.6, 0)
	tag.MaxDistance = 90
	tag.LightInfluence = 0
	tag.PlayerToHideFrom = session.player
	local label = (tag:FindFirstChild("Text") or Instance.new("TextLabel")) :: any
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = Font.new(Font.fromEnum(Enum.Font.GrenzeGotisch).Family, Enum.FontWeight.Bold)
	label.TextScaled = true
	label.TextColor3 = Color3.fromHex("F2E6C9")
	label.TextStrokeTransparency = 0
	label.TextStrokeColor3 = Color3.fromHex("2B211C")
	label.Text = "~ " .. title .. " ~"
	label.Parent = tag
	tag.Parent = root
end

---------------------------------------------------------------- Criaturas conocidas
-- La primera vez que ves algo se te explica. Devuelve true si era nuevo.
function Story.meet(session: Sessions.Session, id: string): boolean
	local met = session.data.met
	if met[id] or not Almanac.ById[id] then
		return false
	end
	met[id] = true
	session.dirty = true
	Net.to(session.player, "meet", id)
	Sessions.event(session, "Met_" .. id)
	return true
end

function Story.meetAll(id: string)
	for _, session in Sessions.all do
		Story.meet(session, id)
	end
end

---------------------------------------------------------------- La página de la noche
function Story.drop()
	local angle, radius = dice:NextNumber(0, math.pi * 2), dice:NextNumber(84, 142)
	Story.page = Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
	Net.all("page", Story.page)
end

local function take(session: Sessions.Session)
	session.pageTonight = true
	session.dirty = true
	local story = session.data.story
	Sessions.quest(session, "page", 1)
	local cash = Sessions.minutes(session, 1, 80)
	Sessions.addCash(session, cash, "Page")
	if story.edition <= Almanac.Books and story.pages < Almanac.PageCount then
		story.pages += 1
		Sessions.event(session, "Page", Almanac.read(story))
		Net.to(session.player, "read", story.edition, story.pages, cash)
	elseif story.edition > Almanac.Books then
		-- Ya no quedan páginas: quedan notas.
		Net.to(session.player, "postcard", dice:NextInteger(1, #Almanac.Postcards), cash)
	else
		Sessions.toast(session, "📜 You know this page by heart. +" .. Format.cash(cash), "cash")
	end
end

function Story.step()
	local page = Story.page
	if not page or Storm.ef == 0 then
		return
	end
	for _, session in Sessions.all do
		local root = Sessions.root(session)
		if root and not session.pageTonight and not session.flight then
			local d = (root.Position - page) * Vector3.new(1, 0, 1)
			if d.Magnitude < 9 then
				take(session)
			end
		end
	end
end

function Story.phase(name: string)
	if name == "EF1" then
		for _, session in Sessions.all do
			session.pageTonight = false
			session.dirty = true
		end
		Story.drop()
	elseif name == "Rain" then
		Story.page = nil
		Net.all("page", nil)
	elseif name == "EF2" and not Story.page then
		Story.drop()
	end
end

function Story.send(player: Player)
	Net.to(player, "page", Story.page)
end

---------------------------------------------------------------- Mensajes del cliente
function Story.start()
	Net.on("ending", function(player: Player, id: any)
		local session = Sessions.get(player)
		local ending = if type(id) == "string" then Almanac.Endings[id] else nil
		if not session or not ending or not Almanac.canEnd(session.data.story, ending.id) then
			return
		end
		local story = session.data.story
		story.ending = ending.id
		story.edition += 1
		story.pages = 0
		session.dirty = true
		Sessions.event(session, "Ending_" .. ending.id)
		Net.to(player, "ending", ending.id)
		Net.all("announce", string.format("📕 %s finished the almanac: %s", player.DisplayName, ending.title), "gold")
		Story.dress(session)
		Badges.check(session)
	end)
	Net.on("keepsake", function(player: Player, id: any)
		local session = Sessions.get(player)
		if not session or type(id) ~= "string" or not Almanac.hasKeepsake(session.data.story, id) then
			return
		end
		local story = session.data.story
		story.keepsake = if story.keepsake == id then "" else id
		session.dirty = true
	end)
	Net.on("introDone", function(player: Player)
		local session = Sessions.get(player)
		if session then
			session.data.flags.intro = true
		end
	end)
end

return Story
