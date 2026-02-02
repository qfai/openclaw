const { execSync, spawn } = require('child_process');
const fs = require('fs');
const path = require('path');

// Helper to run shell commands
function run(cmd, ignoreError = false) {
    try {
        console.log(`> ${cmd}`);
        execSync(cmd, { stdio: 'inherit' });
    } catch (e) {
        if (!ignoreError) {
            console.error(`Command failed: ${cmd}`);
            process.exit(1);
        } else {
            console.warn(`Command failed (ignored): ${cmd}`);
        }
    }
}

// 1. Initialize OpenClaw if config doesn't exist
const configPath = path.join(process.env.HOME || '/root', '.openclaw', 'openclaw.json');

if (!fs.existsSync(configPath)) {
    console.log('OpenClaw config not found. Initializing...');
    // Initialize default config
    run('npx openclaw setup --force');
}

// 2. Inject Configuration from Environment Variables (Azure App Settings)
console.log('Injecting configuration from environment variables...');

// Teams Configuration
if (process.env.MSTEAMS_APP_ID && process.env.MSTEAMS_APP_PASSWORD) {
    console.log('Configuring Microsoft Teams...');
    run(`npx openclaw config set channels.msteams.enabled true`);
    run(`npx openclaw config set channels.msteams.appId ${process.env.MSTEAMS_APP_ID}`);
    run(`npx openclaw config set channels.msteams.appPassword ${process.env.MSTEAMS_APP_PASSWORD}`);
    
    // Security Defaults
    run(`npx openclaw config set channels.msteams.dmPolicy pairing`);
    run(`npx openclaw config set channels.msteams.groupPolicy disabled`);
    
    // Allowlist injection (comma separated)
    if (process.env.MSTEAMS_ALLOWLIST) {
        // Need to handle array set via CLI might be tricky, iterating
        const ids = process.env.MSTEAMS_ALLOWLIST.split(',');
        // Reset list first? openclaw config currently merges or overwrites.
        // For simplicity, we just add them. Real impl might need a clear command.
        // Assuming 'set' overwrites array or we use specific index logic.
        // Simplified: Just log for now, manual 'openclaw users approve' might be better for safety.
        console.log(`Note: MSTEAMS_ALLOWLIST provided: ${process.env.MSTEAMS_ALLOWLIST}. Please verify in config.`);
    }
}

// LLM Configuration (OpenAI Example)
if (process.env.OPENAI_API_KEY) {
    console.log('Configuring OpenAI...');
    // Assuming we want to set a default profile
    // This part depends on how openclaw handles auth profiles via CLI
    // run(`npx openclaw config set auth.profiles.openai.mode api_key`); // Pseudo-code
}

// 3. Start the Gateway
console.log('Starting OpenClaw Gateway...');
const gateway = spawn('npx', ['openclaw', 'gateway'], { stdio: 'inherit' });

gateway.on('close', (code) => {
    console.log(`Gateway process exited with code ${code}`);
    process.exit(code);
});

// Handle termination signals
process.on('SIGTERM', () => {
    console.log('SIGTERM received. Shutting down gateway...');
    gateway.kill('SIGTERM');
});
