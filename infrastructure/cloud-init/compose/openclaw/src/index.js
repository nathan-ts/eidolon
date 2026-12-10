require('dotenv').config();
const { Client, GatewayIntentBits, Events } = require('discord.js');
const fetch = require('node-fetch');
const git = require('simple-git/promise');
const path = require('path');
const fs = require('fs');
const os = require('os');

const DISCORD_TOKEN = process.env.DISCORD_BOT_TOKEN;
const LITELLM_BASE_URL = process.env.LITELLM_BASE_URL || 'http://litellm:4000';
const LITELLM_MODEL = process.env.LITELLM_MODEL || 'gpt-3.5-turbo';
const GIT_REPO = process.env.GIT_REPO || 'https://github.com/nathan-ts/agent-memory.git';
const GIT_SUBFOLDER = process.env.GIT_SUBFOLDER || 'openclaw';
const ALLOWED_USER_IDS = (process.env.ALLOWED_USER_IDS || '').split(',').filter(Boolean);
const REPO_DIR = path.join(os.tmpdir(), 'openclaw-agent-memory');

if (!DISCORD_TOKEN) {
  console.error('DISCORD_BOT_TOKEN is required');
  process.exit(1);
}

const client = new Client({
  intents: [
    GatewayIntentBits.Guilds,
    GatewayIntentBits.GuildMessages,
    GatewayIntentBits.MessageContent,
  ],
});

function isAllowed(userId) {
  return ALLOWED_USER_IDS.length === 0 || ALLOWED_USER_IDS.includes(userId);
}

async function callLiteLLM(prompt) {
  const resp = await fetch(`${LITELLM_BASE_URL}/v1/chat/completions`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      model: LITELLM_MODEL,
      messages: [{ role: 'user', content: prompt }],
      temperature: 0.7,
      max_tokens: 1000,
    }),
  });
  if (!resp.ok) throw new Error(`LiteLLM ${resp.status}: ${await resp.text()}`);
  const data = await resp.json();
  return data.choices[0].message.content;
}

async function ensureRepo() {
  if (!fs.existsSync(path.join(REPO_DIR, '.git'))) {
    await git().clone(GIT_REPO, REPO_DIR);
  }
  const g = git(REPO_DIR);
  await g.pull('origin', 'main');
  return g;
}

async function commitMemory(g, content) {
  const targetDir = path.join(REPO_DIR, GIT_SUBFOLDER);
  fs.mkdirSync(targetDir, { recursive: true });
  const ts = new Date().toISOString().replace(/[:.]/g, '-');
  const filePath = path.join(targetDir, `${ts}.md`);
  fs.writeFileSync(filePath, content);
  await g.add(filePath);
  await g.commit(`chore(openclaw): memory entry ${ts}`);
  await g.push('origin', 'main');
  return filePath;
}

client.once(Events.ClientReady, (c) => {
  console.log(`OpenClaw ready as ${c.user.tag}`);
});

client.on(Events.MessageCreate, async (message) => {
  if (message.author.bot) return;
  if (!isAllowed(message.author.id)) return;
  if (!message.content.startsWith('!oc')) return;

  const args = message.content.slice(3).trim();
  if (!args) {
    await message.reply('Usage: !oc <prompt> — I will respond via LiteLLM and commit to agent-memory.');
    return;
  }

  await message.channel.sendTyping();
  try {
    let response;
    if (args.startsWith('commit ')) {
      const prompt = args.slice(7);
      response = await callLiteLLM(prompt);
      const g = await ensureRepo();
      const filePath = await commitMemory(g, response);
      await message.reply(`Committed memory to \`${filePath}\`:\n\`\`\`\n${response.slice(0, 1800)}\n\`\`\``);
    } else {
      response = await callLiteLLM(args);
      await message.reply(`\`\`\`\n${response.slice(0, 1900)}\n\`\`\``);
    }
  } catch (err) {
    console.error(err);
    await message.reply(`Error: ${err.message}`);
  }
});

client.login(DISCORD_TOKEN).catch((err) => {
  console.error('Discord login failed:', err.message);
  process.exit(1);
});
