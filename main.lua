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
import "android.net.Uri"

-- ============================================
-- BOARD GAMES TOOL - MAIN HUB
-- ============================================

-- نیا ساؤنڈ پاتھ (آپ کے بتائے ہوئے راستے کے مطابق)
local soundBasePath = "/sdcard/解说/Tools/Board Games/Sounds/"
local voicePath1 = soundBasePath
local voicePath2 = soundBasePath

-- ساؤنڈ پلے کرنے کا پروفیشنل فنکشن
function playS(k, callback)
  pcall(function()
    local fileName = k .. ".mp3"
    local finalPath = ""
    
    if File(voicePath1 .. fileName).exists() then
      finalPath = voicePath1 .. fileName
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
local pref = activity.getSharedPreferences("BoardGamesTool", Context.MODE_PRIVATE)
local edit = pref.edit()

-- ============================================
-- FEEDBACK SYSTEM (صرف آپ کے پاس جائے گا)
-- ============================================
local YOUR_EMAIL = "jahbazhijbani@gmail.com" -- آپ کی ای میل

function showFeedbackDialog()
    local dialogLayout = LinearLayout(activity)
    dialogLayout.setOrientation(1)
    dialogLayout.setPadding(30, 30, 30, 30)
    
    local titleView = TextView(activity)
    titleView.setText("✍️ اپنا فیڈبیک لکھیں")
    titleView.setTextSize(18)
    titleView.setGravity(17)
    titleView.setPadding(0, 0, 0, 20)
    dialogLayout.addView(titleView)
    
    local feedbackInput = EditText(activity)
    feedbackInput.setHint("یہاں لکھیں...")
    feedbackInput.setHintTextColor(0xFF888888)
    feedbackInput.setLayoutParams(LinearLayout.LayoutParams(-1, 200))
    feedbackInput.setGravity(48)
    feedbackInput.setPadding(20, 20, 20, 20)
    feedbackInput.setBackgroundColor(0xFFF5F5F5)
    dialogLayout.addView(feedbackInput)
    
    local sendBtn = Button(activity)
    sendBtn.setText("📤 فیڈبیک بھیجیں")
    sendBtn.setLayoutParams(LinearLayout.LayoutParams(-1, -2))
    sendBtn.setPadding(20, 15, 20, 15)
    sendBtn.setBackgroundColor(0xFF4CAF50)
    sendBtn.setTextColor(0xFFFFFFFF)
    sendBtn.setTextSize(16)
    sendBtn.onClick = function()
        local feedback = feedbackInput.getText().toString()
        if feedback ~= "" then
            -- فیڈبیک کو ای میل کے ذریعے بھیجیں (صرف آپ تک)
            local intent = Intent(Intent.ACTION_SENDTO)
            intent.setData(Uri.parse("mailto:" .. YOUR_EMAIL))
            intent.putExtra(Intent.EXTRA_SUBJECT, "Board Games Tool - User Feedback")
            intent.putExtra(Intent.EXTRA_TEXT, "User Feedback:\n\n" .. feedback .. "\n\n---\nSent from Board Games Tool")
            activity.startActivity(Intent.createChooser(intent, "Send Feedback"))
        else
            Toast.makeText(activity, "براہ کرم کچھ لکھیں", Toast.LENGTH_SHORT).show()
        end
    end
    dialogLayout.addView(sendBtn)
    
    AlertDialog.Builder(activity)
        .setTitle("📢 فیڈبیک")
        .setView(dialogLayout)
        .setNegativeButton("منسوخ", nil)
        .show()
end

-- ============================================
-- SNAKE & LADDER GAME (بالکل ویسا ہی - کوئی تبدیلی نہیں)
-- ============================================
local pPositions, pNames, winners = {0,0,0,0}, {"", "", "", ""}, {}
local activeP, turn, robotCount = 2, 1, 1
local currentKey = ""
local gameFinished = false
local finishedPlayers = {}

local snakes = {[8]=4, [18]=1, [26]=10, [39]=5, [51]=6, [60]=23, [75]=28, [99]=63}
local ladders = {[3]=20, [11]=28, [17]=74, [38]=59, [73]=86, [88]=91}

local tts = TextToSpeech(activity, TextToSpeech.OnInitListener({
    onInit = function(status) end
}))

function speak(t, callback)
    if t then 
        local params = HashMap()
        params.put(TextToSpeech.Engine.KEY_PARAM_UTTERANCE_ID, "msg_"..os.time())
        
        if callback then
            tts.setOnUtteranceCompletedListener(TextToSpeech.OnUtteranceCompletedListener({
                onUtteranceCompleted = function(utteranceId)
                    activity.runOnUiThread(Runnable({run = callback}))
                end
            }))
        end
        
        tts.speak(t, TextToSpeech.QUEUE_FLUSH, params)
    else
        if callback then 
            activity.runOnUiThread(Runnable({run = callback}))
        end
    end
end

function playRawSound(k, callback)
    pcall(function()
        local resId = activity.getResources().getIdentifier(k, "raw", activity.getPackageName())
        if resId ~= 0 then
            local mp = MediaPlayer.create(activity, resId)
            if mp then
                mp.start()
                mp.setOnCompletionListener(MediaPlayer.OnCompletionListener({
                    onCompletion = function(m) 
                        m.release()
                        if callback then 
                            activity.runOnUiThread(Runnable({run = callback}))
                        end
                    end
                }))
            else
                if callback then callback() end
            end
        else
            if callback then callback() end
        end
    end)
end

function showSnakeLadderMenu()
    playS("start", function() end)
    local layout = {
        LinearLayout,
        orientation="vertical",
        padding="15dp",
        gravity="center",
        {
            TextView,
            text="🐍 SNAKE & LADDER 🪜",
            textSize="25sp",
            padding="20dp"
        },
        {
            Button,
            text="START PLAY GAME",
            layout_width="fill",
            onClick=function() setupGame() end
        },
        {
            Button,
            text="CUSTOM SOUND SETTINGS",
            layout_width="fill",
            onClick=function() soundMenu() end
        },
        {
            Button,
            text="ABOUT GAME",
            layout_width="fill",
            onClick=function() showAbout() end
        },
        {
            Button,
            text="🔙 BACK TO GAMES",
            layout_width="fill",
            onClick=function() showMainHub()
        end}
    }
    activity.setContentView(loadlayout(layout))
end

function setupGame()
    pPositions = {0,0,0,0}
    turn = 1
    winners = {}
    finishedPlayers = {}
    gameFinished = false
    local l = {
        LinearLayout,
        orientation="vertical",
        padding="20dp",
        {
            TextView,
            text="Select Robot Players:",
            textSize="18sp"
        },
        {
            Spinner,
            id="robot_spin",
            items={"1 Robot", "2 Robots", "3 Robots"}
        },
        {
            Button,
            text="NEXT",
            layout_width="fill",
            onClick=function()
                robotCount = robot_spin.getSelectedItemPosition() + 1
                activeP = robotCount + 1
                showNameInputs()
            end
        }
    }
    activity.setContentView(loadlayout(l))
end

function showNameInputs()
    local v = {
        LinearLayout,
        orientation="vertical",
        padding="20dp"
    }
    
    table.insert(v, {TextView, text="Apna Naam Likhen:", textSize="16sp"})
    table.insert(v, {
        EditText,
        id="player_name",
        text="Jahbaz",
        layout_width="fill",
        layout_height="50dp",
        layout_marginBottom="20dp",
        singleLine=true
    })
    
    for i=1, robotCount do
        table.insert(v, {TextView, text="Robot "..i.." ka naam:", textSize="16sp"})
        table.insert(v, {
            EditText,
            id="robot_name_"..i,
            text="Robot "..i,
            layout_width="fill",
            layout_height="50dp",
            layout_marginBottom="20dp",
            singleLine=true
        })
    end
    
    table.insert(v, {
        Button,
        text="START GAME",
        layout_width="fill",
        layout_height="60dp",
        onClick=function()
            pNames[1] = player_name.getText().toString()
            for i=1, robotCount do
                pNames[i+1] = _G["robot_name_"..i].getText().toString()
            end
            playS("play_btn", function() playGame() end)
        end
    })
    
    activity.setContentView(loadlayout(v))
end

function playGame()
    local l = {
        LinearLayout,
        orientation="vertical",
        layout_width="fill",
        {
            LinearLayout,
            id="top_info",
            orientation="horizontal",
            layout_width="fill",
            padding="5dp",
            {
                LinearLayout,
                layout_width="0",
                layout_weight="1",
                orientation="vertical",
                {
                    TextView,
                    text="Saanp:",
                    textSize="16sp",
                    textColor="#FF0000"
                },
                {
                    TextView,
                    id="snake_info",
                    text="8->4, 18->1, 26->10, 39->5, 51->6, 60->23, 75->28, 99->63",
                    textSize="12sp",
                    layout_marginBottom="10dp"
                }
            },
            {
                LinearLayout,
                layout_width="0",
                layout_weight="1",
                orientation="vertical",
                {
                    TextView,
                    text="Seedhi:",
                    textSize="16sp",
                    textColor="#00AA00"
                },
                {
                    TextView,
                    id="ladder_info",
                    text="3->20, 11->28, 17->74, 38->59, 73->86, 88->91",
                    textSize="12sp",
                    layout_marginBottom="10dp"
                }
            }
        },
        {
            LinearLayout,
            id="scr",
            orientation="vertical",
            padding="10dp"
        },
        {
            TextView,
            id="status",
            text="",
            textSize="22sp",
            gravity="center",
            padding="20dp"
        },
        {
            Button,
            id="roll_btn",
            text="ROLL DICE",
            layout_width="fill",
            layout_height="100dp",
            onClick=function() processMove() end
        }
    }
    activity.setContentView(loadlayout(l))
    status.setText("Bari: "..pNames[turn])
    updateUI()
end

function playMoveSound(count, callback)
    if count <= 0 then 
        if callback then callback() end
        return 
    end
    
    playS("move", function()
        if count > 1 then
            playMoveSound(count - 1, callback)
        else
            if callback then callback() end
        end
    end)
end

function getNextActivePlayer()
    local next = turn
    repeat
        next = (next % activeP) + 1
    until not finishedPlayers[next] and next ~= turn
    return next
end

function processMove()
    if gameFinished or finishedPlayers[turn] then
        if not gameFinished then
            turn = getNextActivePlayer()
            status.setText("Bari: "..pNames[turn])
            roll_btn.setEnabled(true)
        end
        return
    end
    
    roll_btn.setEnabled(false)
    
    playS("dice", function()
        local d = math.random(1, 6)
        local name = pNames[turn]
        local old = pPositions[turn]
        local new = old + d
        
        local numberMsg = name.." ka number "..d.." aya"
        if new > 100 then
            numberMsg = numberMsg..", magar jeetne ke liye "..(100-old).." number chahiye"
        end
        speak(numberMsg, function()
            
            if new <= 100 then
                playMoveSound(d, function()
                    
                    speak("ab woh "..old.." se "..new.." par pahunch gaya", function()
                        
                        if snakes[new] then 
                            playS("snake", function()
                                speak("Oho! Sanp ne kata, ab "..new.." se "..snakes[new].." par agaya", function()
                                    new = snakes[new]
                                    pPositions[turn] = new
                                    updateUI()
                                    checkWinOrNext()
                                end)
                            end)
                            return
                        elseif ladders[new] then 
                            playS("ladder", function()
                                speak("Wah! Seerhi mili, ab "..new.." se upar "..ladders[new].." par charh gaya", function()
                                    new = ladders[new]
                                    pPositions[turn] = new
                                    updateUI()
                                    checkWinOrNext()
                                end)
                            end)
                            return
                        else
                            pPositions[turn] = new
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

function announceNextTurn()
    if gameFinished then return end
    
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
        if nextPlayer > 1 and not gameFinished then
            turn = nextPlayer
            Handler().postDelayed(Runnable({
                run = function() 
                    processMove() 
                end
            }), 1500)
        elseif not gameFinished then
            turn = nextPlayer
            roll_btn.setEnabled(true)
        end
    end)
end

function checkWinOrNext()
    if pPositions[turn] == 100 then
        table.insert(winners, pNames[turn])
        finishedPlayers[turn] = true
        
        local activeCount = 0
        for i=1, activeP do
            if not finishedPlayers[i] then activeCount = activeCount + 1 end
        end
        
        if activeCount <= 1 then
            gameFinished = true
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

function updateUI()
    scr.removeAllViews()
    for i=1, activeP do
        local t = TextView(activity)
        local status_symbol = finishedPlayers[i] and " (Winner)" or ""
        t.setText(pNames[i]..": "..pPositions[i]..status_symbol)
        t.setTextSize(i == turn and 40 or 20)
        if finishedPlayers[i] then
            t.setTextColor(0xFFAAAAAA)
        elseif i == turn then
            t.setTextColor(0xFFFF0000)
        else
            t.setTextColor(0xFF000000)
        end
        t.setPadding(0,10,0,10)
        t.setFocusable(true)
        scr.addView(t)
    end
end

function showFinalResults()
    local rankings = {}
    for i=1, activeP do
        table.insert(rankings, {name = pNames[i], pos = pPositions[i], finished = finishedPlayers[i]})
    end
    
    table.sort(rankings, function(a, b) 
        if a.finished and not b.finished then return true
        elseif not a.finished and b.finished then return false
        elseif a.finished and b.finished then return a.pos > b.pos
        else return a.pos > b.pos end
    end)
    
    local msg = "GAME OVER\n\n"
    for idx, player in ipairs(rankings) do
        local rank
        if idx == 1 then
            rank = "FIRST"
        elseif idx == 2 then
            rank = "SECOND"
        elseif idx == 3 then
            rank = "THIRD"
        else
            rank = "FOURTH"
        end
        local status = player.finished and "✓" or "✗"
        msg = msg..rank..": "..player.name.." ("..player.pos..") "..status.."\n"
    end
    
    if #rankings > 0 then
        edit.putInt("win_"..rankings[1].name, pref.getInt("win_"..rankings[1].name, 0) + 1).apply()
    end
    
    AlertDialog.Builder(activity)
        .setTitle("Final Results")
        .setMessage(msg)
        .setPositiveButton("OK", {onClick=function()
            gameFinished = false
            finishedPlayers = {}
            pPositions = {0,0,0,0}
            showMainHub()
        end})
        .setCancelable(false)
        .show()
end

function showAbout()
    local detail = "Created by: Jahbaz Hijbani\n\n"
        .."Saamp aur Seedhiyon ki tafseel:\n\n"
        .."Seedhiyan (Ladders):\n"
        .."* Seedhi 3 se 20 tak le jati hai\n"
        .."* Seedhi 11 se 28 tak le jati hai\n"
        .."* Seedhi 17 se 74 tak le jati hai\n"
        .."* Seedhi 38 se 59 tak le jati hai\n"
        .."* Seedhi 73 se 86 tak le jati hai\n"
        .."* Seedhi 88 se 91 tak le jati hai\n\n"
        .."Saamp (Snakes):\n"
        .."* Saamp 8 se 4 par gira deta hai\n"
        .."* Saamp 18 se 1 par gira deta hai\n"
        .."* Saamp 26 se 10 par gira deta hai\n"
        .."* Saamp 39 se 5 par gira deta hai\n"
        .."* Saamp 51 se 6 par gira deta hai\n"
        .."* Saamp 60 se 23 par gira deta hai\n"
        .."* Saamp 75 se 28 par gira deta hai\n"
        .."* Saamp 99 se 63 par gira deta hai\n\n"
        .."Is game ko khelna bohat aasan hai. Aap robots ke sath khel sakte hain.\n"
        .."Seedhiyan aap ko upar le jati hain aur saamp neeche gira dete hain.\n"
        .."Madad ke liye WhatsApp button dabain."
    
    AlertDialog.Builder(activity)
        .setTitle("About Game")
        .setMessage(detail)
        .setPositiveButton("WHATSAPP SUPPORT", function()
            local url = "https://wa.me/923041011727"
            local i = Intent(Intent.ACTION_VIEW, Uri.parse(url))
            activity.startActivity(i)
        end)
        .setNegativeButton("CLOSE", nil)
        .show()
end

function soundMenu()
    local l = {
        LinearLayout,
        orientation="vertical",
        padding="10dp",
        {
            Button,
            text="Set Start Sound",
            onClick=function() pickS("start") end
        },
        {
            Button,
            text="Set Play Button Sound",
            onClick=function() pickS("play_btn") end
        },
        {
            Button,
            text="Set Dice Sound",
            onClick=function() pickS("dice") end
        },
        {
            Button,
            text="Set Move Sound",
            onClick=function() pickS("move") end
        },
        {
            Button,
            text="Set Snake Sound",
            onClick=function() pickS("snake") end
        },
        {
            Button,
            text="Set Ladder Sound",
            onClick=function() pickS("ladder") end
        },
        {
            Button,
            text="Set Victory Sound",
            onClick=function() pickS("victory") end
        }
    }
    AlertDialog.Builder(activity).setTitle("Settings").setView(loadlayout(l)).show()
end

function pickS(k) 
    currentKey = k 
    local i = Intent(Intent.ACTION_OPEN_DOCUMENT)
    i.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    i.setType("audio/*") 
    activity.startActivityForResult(i, 202) 
end

function onActivityResult(q, s, d)
    if q == 202 and s == activity.RESULT_OK then
        local uri = d.getData()    
        activity.getContentResolver().takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)    
        edit.putString("sound_"..currentKey, uri.toString()).apply()
        speak(currentKey.." sound saved permanent!", nil)
    end
end

-- ============================================
-- MAIN HUB - BOARD GAMES TOOL
-- ============================================
function showMainHub()
    local layout = LinearLayout(activity)
    layout.setOrientation(1)
    layout.setGravity(17)
    layout.setPadding(30, 50, 30, 50)
    layout.setBackgroundColor(0xFF1A1A2E)
    
    -- Title
    local title = TextView(activity)
    title.setText("🎲 BOARD GAMES 🎯")
    title.setTextSize(28)
    title.setTextColor(0xFFFFD700)
    title.setGravity(17)
    title.setPadding(0, 0, 0, 40)
    layout.addView(title)
    
    -- ComboBox / Spinner for Games
    local gameLabel = TextView(activity)
    gameLabel.setText("Select Game:")
    gameLabel.setTextSize(18)
    gameLabel.setTextColor(0xFFFFFFFF)
    gameLabel.setPadding(0, 0, 0, 10)
    layout.addView(gameLabel)
    
    local gameSpinner = Spinner(activity)
    local gamesList = {"🐍 Snake & Ladder", "🎲 More Games Coming Soon"}
    local adapter = ArrayAdapter(activity, android.R.layout.simple_spinner_item, gamesList)
    adapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item)
    gameSpinner.setAdapter(adapter)
    gameSpinner.setLayoutParams(LinearLayout.LayoutParams(-1, -2))
    layout.addView(gameSpinner)
    
    -- Play Button
    local playBtn = Button(activity)
    playBtn.setText("🎮 PLAY SELECTED GAME")
    playBtn.setTextSize(18)
    playBtn.setBackgroundColor(0xFF4CAF50)
    playBtn.setTextColor(0xFFFFFFFF)
    playBtn.setPadding(20, 15, 20, 15)
    playBtn.setLayoutParams(LinearLayout.LayoutParams(-1, -2))
    playBtn.onClick = function()
        local selected = gameSpinner.getSelectedItemPosition()
        if selected == 0 then
            -- Snake & Ladder
            showSnakeLadderMenu()
        else
            Toast.makeText(activity, "Coming Soon! 🎮", Toast.LENGTH_SHORT).show()
        end
    end
    layout.addView(playBtn)
    
    -- Spacer
    local spacer = View(activity)
    spacer.setLayoutParams(LinearLayout.LayoutParams(-1, 30))
    layout.addView(spacer)
    
    -- Feedback Button
    local feedbackBtn = Button(activity)
    feedbackBtn.setText("📝 SEND FEEDBACK")
    feedbackBtn.setTextSize(16)
    feedbackBtn.setBackgroundColor(0xFF2196F3)
    feedbackBtn.setTextColor(0xFFFFFFFF)
    feedbackBtn.setPadding(20, 15, 20, 15)
    feedbackBtn.setLayoutParams(LinearLayout.LayoutParams(-1, -2))
    feedbackBtn.onClick = function()
        showFeedbackDialog()
    end
    layout.addView(feedbackBtn)
    
    -- About Button
    local aboutBtn = Button(activity)
    aboutBtn.setText("ℹ️ ABOUT TOOL")
    aboutBtn.setTextSize(14)
    aboutBtn.setBackgroundColor(0xFF555555)
    aboutBtn.setTextColor(0xFFFFFFFF)
    aboutBtn.setPadding(20, 12, 20, 12)
    aboutBtn.setLayoutParams(LinearLayout.LayoutParams(-1, -2))
    aboutBtn.onClick = function()
        AlertDialog.Builder(activity)
            .setTitle("🎲 Board Games Tool")
            .setMessage("Version: 1.0\n\nCreated by: Jahbaz Hijbani\n\nA collection of classic board games including Snake & Ladder. More games will be added soon!\n\nAll sounds are stored in:\n/sdcard/解说/Tools/Board Games/Sounds/")
            .setPositiveButton("OK", nil)
            .show()
    end
    layout.addView(aboutBtn)
    
    activity.setContentView(layout)
end

-- Cleanup
function onDestroy()
    if tts then
        tts.shutdown()
    end
end

-- Start the Main Hub
showMainHub()