# 1. Clear any old stuck connections
net use \\192.168.0.40 /delete /y 2>$null

# 2. Prompt for credentials securely inside the console
Write-Host "==================================================" -ForegroundColor Yellow
$InputUser = Read-Host "Enter File Server Username (e.g., vasanthan.R)"
$InputPass = Read-Host "Enter File Server Password" -AsSecureString
Write-Host "==================================================" -ForegroundColor Yellow

# Convert the secure password input to plain text safely in memory
$BSTR = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($InputPass)
$PlainTextPassword = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($BSTR)

# 3. Authenticate to the shared folder
Write-Host "Authenticating to file server..." -ForegroundColor Yellow
net use "\\192.168.0.40\Software's" $PlainTextPassword /user:$InputUser 2>$null

if (-not $?) {
    Write-Host "[ERROR] Login Failed! Aborting." -ForegroundColor Red
    Exit
}

Write-Host "Authentication Successful.`n" -ForegroundColor Green
$BaseFolder = "\\192.168.0.40\Software's"

# =========================================================================
# 4. DATA ZONE: ADD ALL YOUR 20-30 APPLICATIONS HERE
# =========================================================================
# You can add as many as you want following this exact format.
$AppList = @(
    [PSCustomObject]@{ Name = "Spark IM";             Type = "EXE"; Path = "$BaseFolder\Production System Software's 2025\Spark\spark_2_6_3.exe";             Check = "${env:ProgramFiles(x86)}\Spark\Spark.exe";                     Args = "-q -c" },
    [PSCustomObject]@{ Name = "Google Chrome";        Type = "EXE"; Path = "$BaseFolder\Production System Software's 2025\Google Chrome\ChromeStandaloneSetup64.exe"; Check = "$env:ProgramFiles\Google\Chrome\Application\chrome.exe";       Args = "/silent /install" },
    [PSCustomObject]@{ Name = "PDF Exchange Editor";  Type = "MSI"; Path = "$BaseFolder\Production System Software's 2025\PDF Exchange Editor\PDFXVE5.x86.msi";     Check = "${env:ProgramFiles(x86)}\Tracker Software\PDF Editor\PDFXEdit.exe"; Args = "/i `"{PATH}`" /qn /norestart" },
    [PSCustomObject]@{ Name = "Kingsoft Office";      Type = "EXE"; Path = "$BaseFolder\Production System Software's 2025\King Soft\office_free_2013.exe";          Check = "${env:ProgramFiles(x86)}\Kingsoft";                             Args = "/S" },
    [PSCustomObject]@{ Name = "Trend Micro Antivirus";Type = "MSI"; Path = "$BaseFolder\Production System Software's 2025\TREND MICRO ANTI VIRUS\agentX64.msi";    Check = "C:\Program Files (x86)\Trend Micro";                            Args = "/i `"{PATH}`" /qn /norestart" }
    [PSCustomObject]@{ Name = "Mozilla Fire Fox ";Type = "EXE"; Path = "$BaseFolder\Production System Software's 2025\Firefox\FirefoxSetup.exe";    Check = "C:\Program Files\Mozilla Firefox\firefox.exe";                            Args = "/silent /install" }
    # E.g. Application 6:
    # [PSCustomObject]@{ Name = "Zoom Enterprise";     Type = "MSI"; Path = "$BaseFolder\Production System Software's 2025\Zoom\ZoomInstallerFull.msi";              Check = "$env:ProgramFiles\Zoom\bin\Zoom.exe";                          Args = "/i `"{PATH}`" /qn /norestart" }
)

# =========================================================================
# 5. AUTOMATIC MENU GENERATOR
# =========================================================================
Write-Host "==================================================" -ForegroundColor Cyan
Write-Host "         DYNAMIC APPLICATION DEPLOYMENT MENU      " -ForegroundColor Cyan
Write-Host "==================================================" -ForegroundColor Cyan

# Loop through the data list to print choices dynamically
for ($i = 0; $i -lt $AppList.Count; $i++) {
    $MenuNumber = $i + 1
    Write-Host " [$MenuNumber] $($AppList[$i].Name)"
}
Write-Host "==================================================" -ForegroundColor Cyan
Write-Host "Enter the numbers you want to install separated by commas (e.g., 1,4,5): " -NoNewline

$SelectionInput = Read-Host
$Selections = $SelectionInput.Replace(" ", "").Split(",")

Write-Host "`nStarting targeted deployment queue..." -ForegroundColor Green

# =========================================================================
# 6. AUTOMATED DEPLOYMENT ENGINE LOOP
# =========================================================================
foreach ($Selection in $Selections) {
    # Clean check: Ensure the selection is actually a valid number string
    if ($Selection -match '^\d+$') {
        # Convert string choice to an actual integer cleanly
        $Index = [int]$Selection - 1
        
        # Security Check: Ensure the typed number falls within our app library range
        if ($Index -ge 0 -and $Index -lt $AppList.Count) {
            $TargetApp = $AppList[$Index]
            Write-Host "`nProcessing $($TargetApp.Name)..." -ForegroundColor Cyan
            
            # Scenario A: Check if already installed locally
            if (Test-Path -Path $TargetApp.Check) {
                Write-Host "-> $($TargetApp.Name) is already installed on this system. Skipping." -ForegroundColor Yellow
                continue
            }
            
            # Scenario B: Verify network path accessibility
            if (-not (Test-Path -LiteralPath $TargetApp.Path)) {
                Write-Host "[FAIL] Cannot find installer file on server for: $($TargetApp.Name)" -ForegroundColor Red
                continue
            }
            
            Write-Host "-> Running silent installer..." -ForegroundColor Cyan
            
            # Execution Switch depending on framework type (MSI vs EXE)
            if ($TargetApp.Type -eq "MSI") {
                # Dynamically insert the installer network path into the generic MSI argument pattern
                $FinalArgs = $TargetApp.Args.Replace("{PATH}", $TargetApp.Path)
                $Process = Start-Process -FilePath "msiexec.exe" -ArgumentList $FinalArgs  -Wait -NoNewWindow -PassThru
            } else {
                $Process = Start-Process -FilePath $TargetApp.Path -ArgumentList $TargetApp.Args  -Wait -NoNewWindow -PassThru
            }
            
            # Scenario C: Post-install validation check
            if (Test-Path -Path $TargetApp.Check) {
                Write-Host "[SUCCESS] $($TargetApp.Name) installed successfully!" -ForegroundColor Green
            } else {
                Write-Host "[FAIL] Installation completed, but target file not found. (Exit Code: $($Process.ExitCode))" -ForegroundColor Red
            }
        } else {
            Write-Host "`n[WARNING] Selection '$Selection' is out of range. Skipping." -ForegroundColor Orange
        }
    } else {
        Write-Host "`n[WARNING] '$Selection' is not a valid number. Skipping." -ForegroundColor Orange
    }
}


# =========================================================================
# 7. CLEAN UP
# =========================================================================
Write-Host "`nAll selected deployment routines finished. Disconnecting from server share." -ForegroundColor Yellow
net use "\\192.168.0.40\Software's" /delete /y 2>$null