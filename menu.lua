local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

local Window = Window or Rayfield:CreateWindow({
   Name = "19 Flash",
   LoadingTitle = "Iniciando...",
   LoadingSubtitle = "Estabilização de ESP e Hitbox",
   ConfigurationSaving = { Enabled = false },
   KeySystem = false
})

-- Variáveis globais de controle
local highlightEnabled = false
local highlightColor = Color3.fromRGB(255, 255, 255)
local healthBarEnabled = false
local headSize = 0 
local headTransparency = 0
local ignoredPlayers = {}

local highlights = {}
local healthBars = {}

local LocalPlayer = game:GetService("Players").LocalPlayer

-- Filtro de ignorados e times
local function isIgnored(player)
   if ignoredPlayers[player.Name] == true then return true end
   if player.Team and LocalPlayer.Team and player.Team == LocalPlayer.Team then
      return true
   end
   return false
end

-- Limpa de forma limpa os efeitos de um jogador
local function limparEfeitosJogador(player)
   if highlights[player] then
      pcall(function() highlights[player]:Destroy() end)
      highlights[player] = nil
   end
   if healthBars[player] then
      pcall(function() healthBars[player]:Destroy() end)
      healthBars[player] = nil
   end
end

-- Reseta a cabeça do jogador ao estado de fábrica
local function resetarHitboxNativa(player)
   local char = player.Character
   if char and char:FindFirstChild("Head") then
      local head = char.Head
      head.Size = Vector3.new(2, 2, 2)
      head.CanCollide = true
      head.Massless = false
      head.Transparency = 0
   end
end

-- Aplica a modificação de tamanho APENAS se o headSize for maior que 0
local function modificarCabeca(player)
   if isIgnored(player) then 
      resetarHitboxNativa(player)
      return 
   end
   
   local char = player.Character
   if char and char:FindFirstChild("Head") and char:FindFirstChildOfClass("Humanoid") then
      local humanoid = char:FindFirstChildOfClass("Humanoid")
      if humanoid.Health <= 0 then return end

      local head = char.Head
      if headSize == 0 then
         resetarHitboxNativa(player)
      else
         head.CanCollide = false
         head.Massless = true
         head.Size = Vector3.new(headSize * 2, headSize * 2, headSize * 2)
         head.Transparency = headTransparency
      end
   end
end

-- Força a atualização da cabeça para todo mundo
local function aplicarModificacoes()
   for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
      if player ~= LocalPlayer then
         modificarCabeca(player)
      end
   end
end

-- Cria ou reconecta o Highlight de forma persistente
local function updateHighlightForPlayer(player)
   if not highlightEnabled or isIgnored(player) then 
      if highlights[player] then pcall(function() highlights[player]:Destroy() end) highlights[player] = nil end
      return 
   end

   local char = player.Character
   if char and char:FindFirstChild("HumanoidRootPart") and char:FindFirstChildOfClass("Humanoid") then
      local humanoid = char:FindFirstChildOfClass("Humanoid")
      if humanoid.Health <= 0 then return end

      -- Se já existir e foi deletado por limpeza do motor gráfico do jogo, recria
      if not highlights[player] or not highlights[player].Parent then
         local highlight = Instance.new("Highlight")
         highlight.Parent = char
         highlight.FillColor = highlightColor
         highlight.OutlineColor = highlightColor
         highlight.FillTransparency = 1
         highlight.OutlineTransparency = 0
         highlights[player] = highlight
      else
         highlights[player].FillColor = highlightColor
         highlights[player].OutlineColor = highlightColor
      end
   end
end

-- Cria a barra de vida anti-sumiço com cálculo de distância infinito
local function createHealthBar(player)
   if not healthBarEnabled or isIgnored(player) then 
      if healthBars[player] then pcall(function() healthBars[player]:Destroy() end) healthBars[player] = nil end
      return 
   end

   local char = player.Character
   local humanoid = char and char:FindFirstChildOfClass("Humanoid")
   local hrp = char and char:FindFirstChild("HumanoidRootPart")

   if hrp and humanoid and humanoid.Health > 0 then
      if healthBars[player] and healthBars[player].Parent then return end -- Já está rodando perfeitamente

      local bbGui = Instance.new("BillboardGui")
      bbGui.Name = "HealthBarESP_Static"
      bbGui.AlwaysOnTop = true
      bbGui.MaxDistance = math.huge -- Força render infinito do motor
      
      -- Escala estática inteligente baseada no slider da hitbox
      local mult = (headSize == 0 and 1 or headSize)
      bbGui.Size = UDim2.new(0.3, 0, 4.5 * (mult * 0.5 + 0.5), 0)
      bbGui.StudsOffsetWorldSpace = Vector3.new(-2 - (mult * 0.5), 0, 0) 
      bbGui.Parent = hrp

      local bg = Instance.new("Frame", bbGui)
      bg.Size = UDim2.new(0.12, 0, 1, 0)
      bg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
      bg.BorderSizePixel = 0

      local bar = Instance.new("Frame", bg)
      bar.Size = UDim2.new(1, 0, humanoid.Health / humanoid.MaxHealth, 0)
      bar.BackgroundColor3 = Color3.fromRGB(0, 255, 100)
      bar.BorderSizePixel = 0
      bar.AnchorPoint = Vector2.new(0, 1)
      bar.Position = UDim2.new(0, 0, 1, 0)

      local connection
      connection = humanoid.HealthChanged:Connect(function(health)
         if health <= 0 then
            limparEfeitosJogador(player)
            resetarHitboxNativa(player)
            connection:Disconnect()
         elseif bar and humanoid and humanoid.Parent then
            bar.Size = UDim2.new(1, 0, math.clamp(health / humanoid.MaxHealth, 0, 1), 0)
         else
            connection:Disconnect()
         end
      end)

      healthBars[player] = bbGui
   end
end

local function updateVisuals()
   for _, p in pairs(game:GetService("Players"):GetPlayers()) do
      if p ~= LocalPlayer and p.Character then
         updateHighlightForPlayer(p)
         createHealthBar(p)
      end
   end
end

-- Monitoramento total e isolado do ciclo do Personagem
local function monitorarJogador(player)
   player.CharacterAdded:Connect(function(char)
      local humanoid = char:WaitForChild("Humanoid", 10)
      if humanoid then
         humanoid.Died:Connect(function()
            limparEfeitosJogador(player)
            resetarHitboxNativa(player)
         end)
      end
      
      task.wait(1.5) -- Tempo seguro para evitar bugs de carregamento do mapa
      if player.Character == char then
         updateHighlightForPlayer(player)
         createHealthBar(player)
         modificarCabeca(player)
      end
   end)
end

---
-- ABA JOGADORES
---
local TabJogadores = Window:CreateTab("Jogadores", "user")

TabJogadores:CreateToggle({
   Name = "Ativar Contorno (Highlight)",
   CurrentValue = false,
   Callback = function(Value)
      highlightEnabled = Value
      updateVisuals()
   end,
})

TabJogadores:CreateColorPicker({
   Name = "Cor do Contorno",
   Color = Color3.fromRGB(255, 255, 255),
   Callback = function(Value)
      highlightColor = Value
      updateVisuals()
   end,
})

TabJogadores:CreateToggle({
   Name = "Ativar Barra de Vida Fina",
   CurrentValue = false,
   Callback = function(Value)
      healthBarEnabled = Value
      updateVisuals()
   end,
})

local playerNames = {}
for _, p in ipairs(game:GetService("Players"):GetPlayers()) do
   if p ~= LocalPlayer then table.insert(playerNames, p.Name) end
end

local PlayerDropdown = TabJogadores:CreateDropdown({
   Name = "Ignorar Manualmente:",
   Options = playerNames,
   CurrentOption = {},
   MultipleOptions = true,
   Callback = function(Options)
      table.clear(ignoredPlayers)
      for _, optionName in ipairs(Options) do
         ignoredPlayers[optionName] = true
         local p = game:GetService("Players"):FindFirstChild(optionName)
         if p then
            limparEfeitosJogador(p)
            resetarHitboxNativa(p)
         end
      end
      updateVisuals()
      aplicarModificacoes()
   end,
})

---
-- ABA MODIFICAÇÕES
---
local TabModificacoes = Window:CreateTab("Modificações", "sliders")

TabModificacoes:CreateSlider({
   Name = "Tamanho Proporcional da Cabeça",
   Range = {0, 20}, 
   Increment = 1,
   CurrentValue = 0, 
   Callback = function(Value)
      headSize = Value
      aplicarModificacoes()
      updateVisuals()
   end,
})

TabModificacoes:CreateSlider({
   Name = "Transparência da Cabeça",
   Range = {0, 1},
   Increment = 0.1,
   CurrentValue = 0,
   Callback = function(Value)
      headTransparency = Value
      aplicarModificacoes()
   end
})

-- Inicialização e Injeção
for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
   if player ~= LocalPlayer then
      monitorarJogador(player)
   end
end

game:GetService("Players").PlayerAdded:Connect(function(player)
   table.insert(playerNames, player.Name)
   PlayerDropdown:Refresh(playerNames)
   monitorarJogador(player)
end)

game:GetService("Players").PlayerRemoving:Connect(function(player)
   for i, name in ipairs(playerNames) do
      if name == player.Name then table.remove(playerNames, i) break end
   end
   PlayerDropdown:Refresh(playerNames)
   limparEfeitosJogador(player)
end)

-- Loop de verificação de persistência rápido para evitar sumiços por Streaming do Jogo
task.spawn(function()
   while task.wait(1) do
      updateVisuals()
      aplicarModificacoes()
   end
end)
