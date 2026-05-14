require "import"
import "android.widget.*"
import "android.view.*"
import "android.content.*"
import "android.app.*"
import "android.os.*"
import "android.media.*"
import "java.io.File"
import "java.util.*"
import "android.speech.tts.TextToSpeech"

-- ============================================
-- SOUND LOADING SYSTEM (Working Version)
-- ============================================
local voicePath1 = "/sdcard/解说/Tools/Snake & Ladder Master Creator by Jahbaz Hijbani/res/raw/"
local voicePath2 = "/sdcard/A.K Mods/"

-- ساؤنڈ پلے کرنے کا پروفیشنل فنکشن
function playS(k, callback)
  pcall(function()
    local fileName = k .. ".mp3"
    local finalPath = ""
    
    -- پہلے راستے میں چیک کریں
    if File(voicePath1 .. fileName).exists() then
      finalPath = voicePath1 .. fileName
    -- دوسرے راستے میں چیک کریں
    elseif File(voicePath2 .. fileName).exists() then
      finalPath = voicePath2 .. fileName
    end

    if finalPath ~= "" then
      local mp = MediaPlayer()
      mp.setDataSource(finalPath)
      mp.setAudioStreamType(AudioManager.STREAM_MUSIC)
      mp.prepare()
      mp.start()
      mp.setOnCompletionListener(MediaPlayer.OnCompletionListener({
        onCompletion = function(m)
          m.release()
          if callback then callback() end
        end
      }))
    else
      if callback then callback() end
    end
  end)
end

-- 1. DATABASE SETUP
local pref = activity.getSharedPreferences("Jahbaz_Final_Game", Context.MODE_PRIVATE)
local edit = pref.edit()
local pPositions, pNames, winners = {0,0,0,0}, {"", "", "", ""}, {}
local activeP, turn, robotCount = 2, 1, 1
local currentKey = ""
local gameFinished = false
local finishedPlayers = {}

-- Snake and Ladder definitions
local snakes = {[8]=4, [18]=1, [26]=10, [39]=5, [51]=6, [60]=23, [75]=28, [99]=63}
local ladders = {[3]=20, [11]=28, [17]=74, [38]=59, [73]=86, [88]=91}

-- 2. VOICE ENGINE
local tts = TextToSpeech(activity, TextToSpeech.OnInitListener({
    onInit = function(status) end
}))

function speak(text, callback)
    if text and tts then 
        local params = HashMap()
        params.put(TextToSpeech.Engine.KEY_PARAM_UTTERANCE_ID, "msg_"..os.time())
        
        if callback then
            tts.setOnUtteranceCompletedListener(TextToSpeech.OnUtteranceCompletedListener({
                onUtteranceCompleted = function(utteranceId)
                    activity.runOnUiThread(Runnable({
                        run = function()
                            if callback then callback() end
                        end
                    }))
                end
            }))
        end
        
        tts.speak(text, TextToSpeech.QUEUE_FLUSH, params)
    else
        if callback then 
            activity.runOnUiThread(Runnable({
                run = function()
                    if callback then callback() end
                end
            }))
        end
    end
end

-- 3. MAIN MENU
function showMenu()
    playS("start", function() end)
    
    local startBtn = Button(activity)
    startBtn.setText("START PLAY GAME")
    startBtn.setLayoutParams(LinearLayout.LayoutParams(-1, -2))
    startBtn.onClick = function() setupGame() end
    
    local soundBtn = Button(activity)
    soundBtn.setText("CUSTOM SOUND SETTINGS")
    soundBtn.setLayoutParams(LinearLayout.LayoutParams(-1, -2))
    soundBtn.onClick = function() soundMenu() end
    
    local aboutBtn = Button(activity)
    aboutBtn.setText("ABOUT GAME")
    aboutBtn.setLayoutParams(LinearLayout.LayoutParams(-1, -2))
    aboutBtn.onClick = function() showAbout() end
    
    local layout = LinearLayout(activity)
    layout.setOrientation(1)
    layout.setPadding(30, 50, 30, 50)
    layout.setGravity(17)
    
    local title = TextView(activity)
    title.setText("SNAKE & LADDER MASTER")
    title.setTextSize(25)
    title.setPadding(20, 20, 20, 50)
    title.setGravity(17)
    
    layout.addView(title)
    layout.addView(startBtn)
    layout.addView(soundBtn)
    layout.addView(aboutBtn)
    
    activity.setContentView(layout)
end

-- 4. GAME SETUP
function setupGame()
    pPositions = {0,0,0,0}
    turn = 1
    winners = {}
    finishedPlayers = {}
    gameFinished = false
    
    local layout = LinearLayout(activity)
    layout.setOrientation(1)
    layout.setPadding(30, 30, 30, 30)
    
    local title = TextView(activity)
    title.setText("Select Robot Players:")
    title.setTextSize(18)
    title.setPadding(20, 20, 20, 20)
    layout.addView(title)
    
    local spinner = Spinner(activity)
    local adapter = ArrayAdapter(activity, android.R.layout.simple_spinner_item, {"1 Robot", "2 Robots", "3 Robots"})
    adapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item)
    spinner.setAdapter(adapter)
    layout.addView(spinner)
    
    local nextBtn = Button(activity)
    nextBtn.setText("NEXT")
    nextBtn.setLayoutParams(LinearLayout.LayoutParams(-1, -2))
    nextBtn.onClick = function()
        robotCount = spinner.getSelectedItemPosition() + 1
        activeP = robotCount + 1
        showNameInputs()
    end
    layout.addView(nextBtn)
    
    activity.setContentView(layout)
end

-- NAME INPUT SCREEN
function showNameInputs()
    local layout = LinearLayout(activity)
    layout.setOrientation(1)
    layout.setPadding(30, 30, 30, 30)
    
    local playerLabel = TextView(activity)
    playerLabel.setText("Apna Naam Likhen:")
    playerLabel.setTextSize(16)
    layout.addView(playerLabel)
    
    local playerName = EditText(activity)
    playerName.setText("Jahbaz")
    playerName.setSingleLine(true)
    layout.addView(playerName)
    
    local robotNames = {}
    
    for i = 1, robotCount do
        local robotLabel = TextView(activity)
        robotLabel.setText("Robot "..i.." ka naam:")
        robotLabel.setTextSize(16)
        robotLabel.setPadding(0, 20, 0, 0)
        layout.addView(robotLabel)
        
        local robotName = EditText(activity)
        robotName.setText("Robot "..i)
        robotName.setSingleLine(true)
        layout.addView(robotName)
        robotNames[i] = robotName
    end
    
    local startBtn = Button(activity)
    startBtn.setText("START GAME")
    startBtn.setLayoutParams(LinearLayout.LayoutParams(-1, 100))
    startBtn.onClick = function()
        pNames[1] = playerName.getText().toString()
        for i = 1, robotCount do
            pNames[i+1] = robotNames[i].getText().toString()
        end
        playS("play_btn", function() playGame() end)
    end
    layout.addView(startBtn)
    
    activity.setContentView(layout)
end

function playGame()
    local mainLayout = LinearLayout(activity)
    mainLayout.setOrientation(1)
    mainLayout.setPadding(10, 10, 10, 10)
    
    -- Top info panel
    local topPanel = LinearLayout(activity)
    topPanel.setOrientation(0)
    
    local snakePanel = LinearLayout(activity)
    snakePanel.setOrientation(1)
    snakePanel.setLayoutParams(LinearLayout.LayoutParams(0, -2, 1))
    
    local snakeTitle = TextView(activity)
    snakeTitle.setText("Saanp:")
    snakeTitle.setTextColor(0xFFFF0000)
    snakePanel.addView(snakeTitle)
    
    local snakeInfo = TextView(activity)
    snakeInfo.setText("8→4, 18→1, 26→10, 39→5, 51→6, 60→23, 75→28, 99→63")
    snakeInfo.setTextSize(12)
    snakePanel.addView(snakeInfo)
    
    local ladderPanel = LinearLayout(activity)
    ladderPanel.setOrientation(1)
    ladderPanel.setLayoutParams(LinearLayout.LayoutParams(0, -2, 1))
    
    local ladderTitle = TextView(activity)
    ladderTitle.setText("Seedhi:")
    ladderTitle.setTextColor(0xFF00AA00)
    ladderPanel.addView(ladderTitle)
    
    local ladderInfo = TextView(activity)
    ladderInfo.setText("3→20, 11→28, 17→74, 38→59, 73→86, 88→91")
    ladderInfo.setTextSize(12)
    ladderPanel.addView(ladderInfo)
    
    topPanel.addView(snakePanel)
    topPanel.addView(ladderPanel)
    mainLayout.addView(topPanel)
    
    -- Scroll view for players
    local scrollView = ScrollView(activity)
    local scr = LinearLayout(activity)
    scr.setOrientation(1)
    scr.setPadding(20, 20, 20, 20)
    scrollView.addView(scr)
    mainLayout.addView(scrollView)
    
    -- Status text
    local status = TextView(activity)
    status.setTextSize(22)
    status.setGravity(17)
    status.setPadding(20, 30, 20, 30)
    mainLayout.addView(status)
    
    -- Roll button
    local rollBtn = Button(activity)
    rollBtn.setText("ROLL DICE")
    rollBtn.setLayoutParams(LinearLayout.LayoutParams(-1, 120))
    rollBtn.setTextSize(20)
    mainLayout.addView(rollBtn)
    
    activity.setContentView(mainLayout)
    
    -- Store UI elements in closures
    local updateUI = function()
        scr.removeAllViews()
        for i = 1, activeP do
            local t = TextView(activity)
            local status_symbol = finishedPlayers[i] and " ✓ Winner" or ""
            t.setText(pNames[i]..": "..pPositions[i]..status_symbol)
            t.setTextSize(20)
            if finishedPlayers[i] then
                t.setTextColor(0xFFAAAAAA)
            elseif i == turn then
                t.setTextColor(0xFFFF0000)
                t.setTextSize(28)
            else
                t.setTextColor(0xFF000000)
            end
            t.setPadding(0, 15, 0, 15)
            scr.addView(t)
        end
    end
    
    local gameEnded = false
    
    local function getNextActivePlayer()
        local next = turn
        repeat
            next = (next % activeP) + 1
        until not finishedPlayers[next] and next ~= turn
        return next
    end
    
    local function announceNextTurn()
        if gameEnded then return end
        
        local nextPlayer
        if finishedPlayers[turn] then
            nextPlayer = getNextActivePlayer()
        else
            nextPlayer = (turn % activeP) + 1
            while finishedPlayers[nextPlayer] do
                nextPlayer = (nextPlayer % activeP) + 1
            end
        end
        
        status.setText("Bari: "..pNames[nextPlayer])
        speak(pNames[nextPlayer].." ki bari aa gayi hai", function()
            if not gameEnded then
                turn = nextPlayer
                updateUI()
                if turn > 1 then
                    Handler().postDelayed(Runnable({
                        run = function() 
                            if not gameEnded then processMove() end
                        end
                    }), 1500)
                else
                    rollBtn.setEnabled(true)
                end
            end
        end)
    end
    
    local function playMoveSound(count, cb)
        if count <= 0 then 
            if cb then cb() end
            return 
        end
        
        playS("move", function()
            if count > 1 then
                playMoveSound(count - 1, cb)
            else
                if cb then cb() end
            end
        end)
    end
    
    local function checkWinOrNext()
        if pPositions[turn] == 100 then
            table.insert(winners, pNames[turn])
            finishedPlayers[turn] = true
            updateUI()
            
            local activeCount = 0
            for i = 1, activeP do
                if not finishedPlayers[i] then activeCount = activeCount + 1 end
            end
            
            if activeCount <= 1 then
                gameEnded = true
                playS("victory", function()
                    showFinalResults()
                end)
                return
            else
                playS("victory", function()
                    announceNextTurn()
                end)
                return
            end
        end
        
        announceNextTurn()
    end
    
    local function processMove()
        if gameEnded or finishedPlayers[turn] then
            if not gameEnded then
                turn = getNextActivePlayer()
                status.setText("Bari: "..pNames[turn])
                rollBtn.setEnabled(true)
                updateUI()
            end
            return
        end
        
        rollBtn.setEnabled(false)
        
        playS("dice", function()
            local d = math.random(1, 6)
            local name = pNames[turn]
            local old = pPositions[turn]
            local newPos = old + d
            
            local numberMsg = name.." ka number "..d.." aya"
            if newPos > 100 then
                numberMsg = numberMsg..", magar jeetne ke liye "..(100-old).." chahiye tha"
            end
            
            speak(numberMsg, function()
                if newPos <= 100 then
                    playMoveSound(d, function()
                        speak("woh "..old.." se "..newPos.." par pahunch gaya", function()
                            if snakes[newPos] then 
                                playS("snake", function()
                                    speak("Oho! Sanp ne kata, "..newPos.." se "..snakes[newPos].." par agaya", function()
                                        pPositions[turn] = snakes[newPos]
                                        updateUI()
                                        checkWinOrNext()
                                    end)
                                end)
                            elseif ladders[newPos] then 
                                playS("ladder", function()
                                    speak("Wah! Seerhi mili, "..newPos.." se "..ladders[newPos].." par charh gaya", function()
                                        pPositions[turn] = ladders[newPos]
                                        updateUI()
                                        checkWinOrNext()
                                    end)
                                end)
                            else
                                pPositions[turn] = newPos
                                updateUI()
                                checkWinOrNext()
                            end
                        end)
                    end)
                else
                    checkWinOrNext()
                end
            end)
        end)
    end
    
    -- Expose functions to the button
    rollBtn.onClick = processMove
    
    status.setText("Bari: "..pNames[turn])
    updateUI()
end

-- 7. WINNER SCREEN
function showFinalResults()
    local rankings = {}
    for i = 1, activeP do
        table.insert(rankings, {name = pNames[i], pos = pPositions[i], finished = finishedPlayers[i]})
    end
    
    table.sort(rankings, function(a, b) 
        if a.finished and not b.finished then return true
        elseif not a.finished and b.finished then return false
        else return a.pos > b.pos end
    end)
    
    local msg = "═══════════════\n🏆 GAME OVER 🏆\n═══════════════\n\n"
    for idx, player in ipairs(rankings) do
        local rankStr = idx == 1 and "🥇" or (idx == 2 and "🥈" or (idx == 3 and "🥉" or "📌"))
        local statusIcon = player.finished and "✓" or "✗"
        msg = msg..rankStr.." "..player.name.." ("..player.pos..") "..statusIcon.."\n"
    end
    
    if #rankings > 0 then
        local wins = pref.getInt("win_"..rankings[1].name, 0) + 1
        edit.putInt("win_"..rankings[1].name, wins).apply()
    end
    
    AlertDialog.Builder(activity)
        .setTitle("📊 Final Results")
        .setMessage(msg)
        .setPositiveButton("🏠 HOME", {onClick=function()
            gameFinished = false
            finishedPlayers = {}
            pPositions = {0,0,0,0}
            showMenu()
        end})
        .setCancelable(false)
        .show()
end

-- 8. ABOUT
function showAbout()
    local detail = "═══════════════════════\n"
        .."🎮 SNAKE & LADDER MASTER\n"
        .."═══════════════════════\n\n"
        .."👨‍💻 Created by: Jahbaz Hijbani\n\n"
        .."🐍 SAAMP (Snakes):\n"
        .."• 8 → 4\n• 18 → 1\n• 26 → 10\n• 39 → 5\n"
        .."• 51 → 6\n• 60 → 23\n• 75 → 28\n• 99 → 63\n\n"
        .."🪜 SEEDHIYAN (Ladders):\n"
        .."• 3 → 20\n• 11 → 28\n• 17 → 74\n"
        .."• 38 → 59\n• 73 → 86\n• 88 → 91\n\n"
        .."📌 Aap robots ke sath khel sakte hain!\n"
        .."🔄 Support ke liye WhatsApp button dabain.\n"
        .."═══════════════════════"
    
    AlertDialog.Builder(activity)
        .setTitle("ℹ️ About Game")
        .setMessage(detail)
        .setPositiveButton("📱 WHATSAPP", function()
            local url = "https://wa.me/923041011727"
            local i = Intent(Intent.ACTION_VIEW, Uri.parse(url))
            activity.startActivity(i)
        end)
        .setNegativeButton("❌ CLOSE", nil)
        .show()
end

-- 9. SOUND SETTINGS
function soundMenu()
    local layout = LinearLayout(activity)
    layout.setOrientation(1)
    layout.setPadding(20, 20, 20, 20)
    
    local sounds = {"start", "play_btn", "dice", "move", "snake", "ladder", "victory"}
    local names = {"Start Sound", "Play Button", "Dice Sound", "Move Sound", "Snake Sound", "Ladder Sound", "Victory Sound"}
    
    for i, snd in ipairs(sounds) do
        local btn = Button(activity)
        btn.setText("🎵 "..names[i])
        btn.setLayoutParams(LinearLayout.LayoutParams(-1, -2))
        btn.onClick = function() pickSound(snd) end
        layout.addView(btn)
    end
    
    AlertDialog.Builder(activity)
        .setTitle("🔊 SOUND SETTINGS")
        .setView(layout)
        .setPositiveButton("OK", nil)
        .show()
end

function pickSound(key)
    currentKey = key
    local intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
    intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    intent.setType("audio/*")
    activity.startActivityForResult(intent, 202)
end

function onActivityResult(requestCode, resultCode, data)
    if requestCode == 202 and resultCode == activity.RESULT_OK then
        local uri = data.getData()
        activity.getContentResolver().takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
        edit.putString("sound_"..currentKey, uri.toString()).apply()
        speak(currentKey.." sound saved!", nil)
    end
end

-- Cleanup
function onDestroy()
    if tts then
        tts.shutdown()
    end
end

-- Start the game
showMenu()