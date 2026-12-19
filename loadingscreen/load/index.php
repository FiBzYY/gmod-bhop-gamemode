<?php
// Check if the required GET parameters are set
$requestuser = isset($_GET["s"]) && is_string($_GET["s"]) ? $_GET["s"] : "Unknown";
$requesttype = isset($_GET["t"]) && is_string($_GET["t"]) ? htmlspecialchars($_GET["t"]) : "Unknown";
$mapname = isset($_GET["m"]) && is_string($_GET["m"]) ? htmlspecialchars($_GET["m"]) : "Unknown";

// Your servers' data
$_SERVERS = array(
    "ThisServerIdentifier" => array('Bunny Hop', 'YOUR_SERVER_IP', 27015),
    "AnotherServer" => array('Bunny Hop', 'YOUR_SERVER_IP', 27015),
);

// If the request type is valid, get game data; otherwise, set it to unknown
$gamedata = isset($_SERVERS[$requesttype]) ? $_SERVERS[$requesttype] : array("Unknown", "Unknown", "Unknown");

// Configure the optional Steam key in the web server environment.
$apikey = getenv('STEAM_WEB_API_KEY');
$username = 'Unknown Player';
$validSteamID = preg_match('/^[0-9]{17}$/D', $requestuser);

if ($validSteamID && $apikey) {
    $url = 'https://api.steampowered.com/ISteamUser/GetPlayerSummaries/v0002/?key='
        . rawurlencode($apikey) . '&steamids=' . $requestuser;
    $context = stream_context_create(['http' => ['timeout' => 3, 'follow_location' => 0]]);
    // Keep failed requests and their query strings out of the rendered page.
    $steamapi = @file_get_contents($url, false, $context);
    if ($steamapi !== false) {
        $data = json_decode($steamapi, true);
        $username = htmlspecialchars($data['response']['players'][0]['personaname'] ?? $username, ENT_QUOTES, 'UTF-8');
    }
}

// Function to convert SteamID64 to SteamID
function convertSteamID($steamid64) {
    $baseid = '76561197960265728';
    $difference = bcsub($steamid64, $baseid);
    $authserver = bcmod($difference, '2');
    $authid = bcdiv(bcsub($difference, $authserver), '2');
    return "STEAM_0:$authserver:$authid";
}

$steamid = 'Unknown';
if ($validSteamID) {
    $steamid = function_exists('bcsub') ? convertSteamID($requestuser) : $requestuser;
}
?>

<!DOCTYPE html>
<html lang="en">
<head>
<link href="https://fonts.googleapis.com/css2?family=Roboto:wght@400;700&display=swap" rel="stylesheet">
<link href="https://fonts.googleapis.com/css2?family=Bebas+Neue&display=swap" rel="stylesheet">

    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Bunny Hop Loading Screen</title>
    <style>
        body, html {
            margin: 0;
            padding: 0;
            height: 100%;
            font-family: 'Roboto', monospace; /* Font setup */
            color: #FFFFFF;
            overflow: hidden;
        }

        /* Background Images */
        .background {
            position: fixed;
            top: 0;
            left: 0;
            width: 100%;
            height: 100%;
            background-size: cover;
            background-position: center;
            transition: opacity 1s ease-in-out;
            z-index: -1;
            opacity: 1;
            filter: blur(4px); /* Blur effect for background */
        }

        /* Hidden Background */
        .background.hidden {
            opacity: 0;
        }

        #snow {
            position: fixed;
            top: 0;
            left: 0;
            z-index: -1;
            pointer-events: none;
        }

        #title {
            font-family: 'Bebas Neue', sans-serif;
            font-size: 28px;
            font-weight: normal;
            letter-spacing: 1px;
        }

        /* Title (Bunny Hop) Settings */
        .content h1 {
            font-size: 22px;
            font-weight: 700;
            color: #FFFFFF;
            margin: 0;
            padding: 10px 0;
            letter-spacing: 0.5px;
        }

        /* Center Container */
        .container {
            display: flex;
            align-items: center;
            justify-content: center;
            height: 100%;
            position: relative;
        }

        /* Main Box Container */
        .box {
            width: 600px;
            background-color: rgba(30,30,30);
            border: 0px solid #2a2a2a;
            box-shadow: 0 0 12px rgba(0,0,0,0.4);
            transform: translateX(-15px);
        }

        /* Content Area */
        .content {
            padding: 0px 15px 1px 15px;
            background-color: rgba(30,30,30);
            text-align: left;
        }

        /* Subtext/Paragraph under Title */
        .content p {
            font-size: 14px;
            color: #FFFFFF;
            margin: 4px 0;
        }

        /* Details Section */
        .details {
            display: flex;
            font-size: 13px;
            color: #ffffff;
        }

        /* Both Labels */
        .labels, .values {
            padding: 10px;
        }

        .labels {
            width: 30%;
            background-color: #242424;
            font-weight: 500;
            font-size: 14px;
            padding-left: 10px;
            padding-right: 10px;
            padding-top: 0;
            padding-bottom: 5;
        }

         /* Inside Nav Background */
        .values {
            width: 70%;
            background-color: #2b2b2b;
            font-size: 14px;
            padding: 10px;
            line-height: 2;
        }

        /* General Row Settings inside Labels and Values */
        .labels div, .values div {
            padding: 7px 0px;
        }

        /* Highlight for First Label */
        .labels div:first-child {
            background-color: #00FFFF;
            color: #ffffff;
            padding: 15px 10px;
            margin-bottom: 0px;
            font-weight: 600;
            margin-left: -10px;
            margin-right: -10px;
        }

        /* Specific Label Text Settings */
        .labels div {
            font-size: 15px;
            padding: 14px 0px;
        }

        /* Status Container */
        #status-container {
            position: absolute;
            bottom: 35px;
            width: 100%;
            text-align: center;
            color: #ffffff;
            font-size: 13px;
        }

        #loading {
          width: 50%;
          height: 18px;
          margin: 10px auto;
          background: #343434;
          border: 5px solid #343434;
          position: relative;
          box-shadow: 0 0 12px rgba(0,0,0,0.4);
        }

        #loading-progress {
          height: 100%;
          width: 0.1%;
          background: #4fc3f7;
          position: relative;
          overflow: visible;
        }

        #loading-highlight {
          position: absolute;
          top: -25%;
          right: 0;
          width: 2px;
          height: 150%;
          background: #ffffff;
        }

        #loading-text {
          position: absolute;
          top: -20px;
          left: 0;
          transform: translateX(-50%);
          font-size: 12px;
          color: white;
          /* no background, no shadow */
          padding: 2px 5px;
          white-space: nowrap;
          pointer-events: none;
          z-index: 5;
        }

    </style>
</head>
<body>

    <div id="bg1" class="background" style="background-image: url('backgrounds/images/bg.png');"></div>
    <div id="bg2" class="background hidden" style="background-image: url('backgrounds/images/bg2.png');"></div>

    <div class="container">
        <div class="box">
            <div class="content">
                <h1 id="title">Server Info⠀⠀⠀Velocity</h1>
            </div>
            <div class="details">
                <div class="labels">
                    <!-- Static text labels -->
                    <div>Map</div>
                    <div>Gamemode</div>
                    <div>SteamID</div>
                    <div>Player Name</div>
                    <div>Server IP</div>
                </div>
                <div class="values">
                    <!-- Dynamic values -->
                    <div><span class="js_map"><?php echo $mapname; ?></span></div>
                    <div><span class="js_gamemode"><?php echo $gamedata[0]; ?></span></div>
                    <div><span class="js_steam"><?php echo $steamid; ?></span></div>
                    <div><span class="js_user"><?php echo $username; ?></span></div>
                    <div><span class="js_server_ip"><?php echo htmlspecialchars($gamedata[1] . ':' . $gamedata[2]); ?></span></div>
                </div>
            </div>
        </div>
    </div>
<div id="status-container">
    <div id="loading">
        <div id="loading-progress">
            <div id="loading-highlight"></div>
        </div>
        <div id="loading-text">Loading</div>
    </div>
    <div id="status">Connecting...</div>
</div>

<!-- Dummy box to cover default GMod loading -->
<div id="gmodconnect-placeholder">Loading...</div>

<div id="music-container">
    <div id="player"></div>
</div>

 <script>
    const snowEnabled = true;

    function startSnow() {
        const canvas = document.createElement('canvas');
        const ctx = canvas.getContext('2d');
        if (!ctx) return;

        canvas.id = 'snow';
        canvas.setAttribute('aria-hidden', 'true');
        document.body.appendChild(canvas);

        const flakes = [];

        function resize() {
            canvas.width = window.innerWidth;
            canvas.height = window.innerHeight;
            const count = Math.min(180, Math.ceil(canvas.width * canvas.height / 10000));

            flakes.length = 0;
            for (let i = 0; i < count; i++) {
                const size = 0.8 + Math.random() * 1.8;
                flakes.push({
                    x: Math.random() * canvas.width,
                    y: Math.random() * (canvas.height + 6),
                    size,
                    speed: 18 + size * 20,
                    phase: Math.random() * Math.PI * 2
                });
            }
        }

        function draw(now) {
            const time = now / 1000;
            ctx.clearRect(0, 0, canvas.width, canvas.height);
            ctx.fillStyle = '#fff';

            for (const flake of flakes) {
                const x = flake.x + Math.sin(time * 0.8 + flake.phase) * 18;
                const y = (flake.y + time * flake.speed) % (canvas.height + 6) - 3;

                ctx.globalAlpha = flake.size * 0.32;
                ctx.beginPath();
                ctx.arc(x, y, flake.size, 0, Math.PI * 2);
                ctx.fill();
            }

            requestAnimationFrame(draw);
        }

        resize();
        window.addEventListener('resize', resize);
        requestAnimationFrame(draw);
    }

    // Shuffle
    function shuffle(array) {
        var currentIndex = array.length, temporaryValue, randomIndex;

        while (0 !== currentIndex) {
            randomIndex = Math.floor(Math.random() * currentIndex);
            currentIndex -= 1;

            temporaryValue = array[currentIndex];
            array[currentIndex] = array[randomIndex];
            array[randomIndex] = temporaryValue;
        }

        return array;
    }

    var neededFiles = 0;
    var downloadedFiles = 0;

    function GameDetails(servername, serverurl, mapname, maxplayers, steamid, gamemode) {
     //    setGamemode(gamemode);
     //   setMapname(mapname);
     //
     //   if (!l_serverName && !l_serverImage) {
     //       setServerName(servername);
     //   }
    }

    function DownloadingFile(fileName) {
        downloadedFiles++;
        refreshProgress();
        setStatus("Downloading files...");
    }

    function SetStatusChanged(status) {
        if (status.indexOf("Getting Addon #") != -1) {
            downloadedFiles++;
            refreshProgress();
        } else if (status == "Sending client info...") {
            setProgress(100);
        }

        setStatus(status);
    }

    function SetFilesNeeded(needed) {
        neededFiles = needed + 1;
    }

    function refreshProgress() {
        var progress = Math.floor(((downloadedFiles / neededFiles) * 100));
        setProgress(progress);
    }

    function setStatus(text) {
        var el = document.getElementById("status")

        if (!el) {
            console.error("status element missing")
            return
        }

        el.innerText = text
    }

    function setProgress(progress) {
        const loading = document.getElementById('loading');
        const progressBar = document.getElementById('loading-progress');
        const loadingText = document.getElementById('loading-text');

        // Update progress bar
        progressBar.style.width = progress + "%";

        // Move text across loading container
        const loadingWidth = loading.offsetWidth * (progress / 100);
        loadingText.style.left = loadingWidth + "px";
    }

    function setGamemode(gamemode) {
        document.getElementById("gamemode").innerText = gamemode;
    }

    function setMapname(mapname) {
        document.getElementById("map").innerText = mapname;
    }

    function setServerName(servername) {
        document.getElementById("title").innerText = servername;
    }

    // Function to generate a random RGB color
    function getRandomRGB() {
        var r = Math.floor(Math.random() * 256);
        var g = Math.floor(Math.random() * 256);
        var b = Math.floor(Math.random() * 256);
        return 'rgb(' + r + ',' + g + ',' + b + ')';
    }

    document.addEventListener('DOMContentLoaded', function() {
        if (snowEnabled) startSnow();

        // Array of background images
        const images = [
            'backgrounds/images/bg.png',
            'backgrounds/images/bg2.png',
            'backgrounds/images/bg3.png',
            'backgrounds/images/bg4.png',
            'backgrounds/images/bg5.png',
            'backgrounds/images/bg6.jpg',
            'backgrounds/images/bg7.jpg',
            'backgrounds/images/bg8.jpg',
            'backgrounds/images/bg9.jpg',
            'backgrounds/images/bg10.jpg',
            'backgrounds/images/bg11.jpg',
            'backgrounds/images/bg12.jpg',
            'backgrounds/images/bg13.jpg',
            'backgrounds/images/bg14.jpg',
            'backgrounds/images/bg15.jpg',
            'backgrounds/images/bg16.jpg',
            'backgrounds/images/bg17.jpg',
            'backgrounds/images/bg18.jpg',
            'backgrounds/images/bg19.jpg',
            'backgrounds/images/bg20.jpg',
            'backgrounds/images/bg21.jpg',
            'backgrounds/images/bg22.jpg',
            'backgrounds/images/bg23.jpg',
            'backgrounds/images/bg24.jpg',
            'backgrounds/images/bg25.jpg',
            'backgrounds/images/bg26.jpg',
            'backgrounds/images/bg27.jpg',
            'backgrounds/images/bg28.jpg',
            'backgrounds/images/bg29.jpg',
            'backgrounds/images/bg30.jpg',
            'backgrounds/images/bg31.jpg',
            'backgrounds/images/bg32.jpg',
            'backgrounds/images/bg33.jpg',
            'backgrounds/images/bg34.jpg',
            'backgrounds/images/bg35.jpg',
            'backgrounds/images/bg36.jpg',
            'backgrounds/images/bg37.jpg',
            'backgrounds/images/bg38.jpg',
            'backgrounds/images/bg39.jpg',
            'backgrounds/images/bg40.jpg',
            'backgrounds/images/bg41.jpg',
            'backgrounds/images/bg42.jpg'
        ];

        // Shuffle images to randomize the order
        shuffle(images);

        // Select a random index to start with
        let currentIndex = Math.floor(Math.random() * images.length);
        const bg1 = document.getElementById('bg1');
        const bg2 = document.getElementById('bg2');

        // Initially set the first background to a random image
        bg1.style.backgroundImage = `url(${images[currentIndex]})`;

        // Function to rotate the background images
        function changeBackground() {
            currentIndex = (currentIndex + 1) % images.length;
            if (bg1.classList.contains('hidden')) {
                bg1.style.backgroundImage = `url(${images[currentIndex]})`;
                bg1.classList.remove('hidden');
                bg2.classList.add('hidden');
            } else {
                bg2.style.backgroundImage = `url(${images[currentIndex]})`;
                bg2.classList.remove('hidden');
                bg1.classList.add('hidden');
            }
        }

        // Change background every 10 seconds
        setInterval(changeBackground, 10000);

        // Initialize progress bar
        SetFilesNeeded(100);

        // Load YouTube API for music
        var tag = document.createElement('script');
        tag.src = "https://www.youtube.com/iframe_api";
        var firstScriptTag = document.getElementsByTagName('script')[0];
        firstScriptTag.parentNode.insertBefore(tag, firstScriptTag);

        const progressBar = document.getElementById('loading-progress');
        progressBar.style.backgroundColor = '#00FFFF';

    });
</script>

</body>
</html>