// CLAUDE.md ile AGENTS.md'yi senkron tutar.
// PostToolUse hook'u: düzenlenen dosya bunlardan biriyse içeriği diğerine kopyalar.
const fs = require("fs");
const path = require("path");

let input = "";
process.stdin.on("data", (c) => (input += c));
process.stdin.on("end", () => {
  try {
    const data = JSON.parse(input || "{}");
    const filePath = data.tool_input && data.tool_input.file_path;
    if (!filePath) return;

    const projectDir = process.env.CLAUDE_PROJECT_DIR || data.cwd || process.cwd();
    const pair = { "claude.md": "AGENTS.md", "agents.md": "CLAUDE.md" };
    const resolved = path.resolve(filePath);
    const base = path.basename(resolved).toLowerCase();
    if (!pair[base]) return;
    // Sadece proje kökündeki dosyalar
    if (path.dirname(resolved).toLowerCase() !== path.resolve(projectDir).toLowerCase()) return;

    const target = path.join(path.dirname(resolved), pair[base]);
    const content = fs.readFileSync(resolved);
    if (fs.existsSync(target) && fs.readFileSync(target).equals(content)) return;
    fs.writeFileSync(target, content);
    console.log(`${path.basename(resolved)} -> ${pair[base]} senkronize edildi.`);
  } catch (e) {
    console.error("sync-agent-docs hatası: " + e.message);
  }
});
