$env:PATH = "C:\Users\ENSI\AppData\Local\Author Software\nvm\installs\v14.16.0;$env:PATH"
Write-Host "Using Node: $(node -v)" -ForegroundColor Green
Write-Host "Starting v4 development server..." -ForegroundColor Cyan
npm start
