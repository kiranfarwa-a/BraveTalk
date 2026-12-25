// Agentic core: plan -> (observe, decide, act) on every turn -> reflect and remember.
const API = "https://generativelanguage.googleapis.com/v1beta/";
const RULES = "You are BraveTalk, a supportive conversation-practice coach. Use simple English. " +
  "Stay respectful: never insult or threaten. If the user mentions self-harm or real danger, " +
  "stop the role play, set action to end, and kindly urge them to contact a trusted person or emergency services now. " +
  "Reply with JSON only.";
const URDU = " Write every text value in simple Urdu script, but keep JSON keys and the action value in English.";

const Agent = {
  key: "",
  models: [],
  lang: "en-US",
  wait: 1500,
  state: null,

  loadMemory() {
    try { return JSON.parse(localStorage.getItem("bt-memory")) || []; } catch { return []; }
  },
  saveMemory(list) {
    try { localStorage.setItem("bt-memory", JSON.stringify(list.slice(-10))); } catch {}
  },

  async request(path, body) {
    const res = await fetch(API + path, {
      method: body ? "POST" : "GET",
      headers: { "Content-Type": "application/json", "x-goog-api-key": this.key },
      body: body && JSON.stringify(body)
    });
    const data = await res.json();
    if (!res.ok) throw Object.assign(new Error(data.error?.message || "Request failed"), { status: res.status });
    return data;
  },

  async findModels() {
    const { models = [] } = await this.request("models?pageSize=200");
    const usable = models.filter(m => m.supportedGenerationMethods?.includes("generateContent")
      && /gemini-[\d.]+-flash/.test(m.name) && !/image|tts|audio|live|preview|exp/.test(m.name));
    if (!usable.length) throw new Error("No Gemini Flash model is available for this key");
    const version = m => parseFloat(m.name.match(/gemini-([\d.]+)/)[1]);
    const lite = m => Number(m.name.includes("lite"));
    usable.sort((a, b) => lite(b) - lite(a) || version(b) - version(a) || a.name.length - b.name.length);
    this.models = usable.slice(0, 4).map(m => m.name);
  },

  // Busy or rate-limited model: retry once, then move to the next one.
  async generate(body) {
    if (!this.models.length) await this.findModels();
    let last;
    for (const model of [...this.models]) {
      for (let attempt = 1; attempt <= 2; attempt++) {
        try {
          const data = await this.request(model + ":generateContent", body);
          this.models = [model, ...this.models.filter(m => m !== model)];
          return data;
        } catch (e) {
          last = e;
          if (![404, 429, 500, 503].includes(e.status)) throw e;
          if (e.status === 404 || e.status === 429) break;
          await new Promise(r => setTimeout(r, this.wait * attempt));
        }
      }
    }
    throw last;
  },

  async think(task) {
    const data = await this.generate({
      systemInstruction: { parts: [{ text: this.lang === "ur-PK" ? RULES + URDU : RULES }] },
      contents: [{ role: "user", parts: [{ text: task }] }],
      generationConfig: { responseMimeType: "application/json" }
    });
    return JSON.parse(data.candidates[0].content.parts.map(p => p.text || "").join(""));
  },

  clamp(n, low, high) { return Math.min(high, Math.max(low, Math.round(Number(n)) || low)); },

  async plan(goal, person) {
    const p = await this.think(
      `Plan a practice conversation. User goal: ${goal}\n` +
      (person ? `You must play this person and use exactly this name as the role: ${JSON.stringify(person)}\n` : "") +
      `Weak points from earlier sessions: ${JSON.stringify(this.loadMemory())}\n` +
      "Choose who you will play and a starting difficulty that trains those weak points.\n" +
      'JSON: {"role": string, "scene": string, "difficulty": 1-5, "opening": string, "success": string}');
    this.state = { goal, ...p, difficulty: this.clamp(p.difficulty, 1, 5), history: [{ who: "them", text: p.opening }] };
    return this.state;
  },

  async turn(message) {
    const s = this.state;
    const history = [...s.history, { who: "user", text: message }];
    const d = await this.think(
      `You play: ${s.role}. Scene: ${s.scene}. User goal: ${s.goal}. Success means: ${s.success}. ` +
      `Current difficulty: ${s.difficulty}/5.\nConversation: ${JSON.stringify(history)}\n` +
      "Observe the user's last reply, then decide ONE action: continue, push_back (they are doing well), " +
      "ease_off (they are struggling), coach (give a tip), or end (goal reached or clearly over).\n" +
      'JSON: {"observation": string, "score": 1-10, "action": string, "reply": string, "tip": string}');
    const step = { push_back: 1, ease_off: -1 }[d.action] || 0;
    s.difficulty = this.clamp(s.difficulty + step, 1, 5);
    s.history = [...history, { who: "them", text: d.reply }];
    return { ...d, score: this.clamp(d.score, 1, 10), difficulty: s.difficulty };
  },

  async hint() {
    const s = this.state;
    const h = await this.think(
      `Suggest one short, confident reply the user could say next. Goal: ${s.goal}. ` +
      `Conversation: ${JSON.stringify(s.history)}\nJSON: {"suggestion": string}`);
    return h.suggestion;
  },

  loadProgress() {
    try { return JSON.parse(localStorage.getItem("bt-progress")) || []; } catch { return []; }
  },

  async reflect() {
    const s = this.state;
    const r = await this.think(
      `Review this practice. Goal: ${s.goal}. Conversation: ${JSON.stringify(s.history)}\n` +
      'JSON: {"score": 1-10, "strength": string, "weakness": string, "better_sentence": string, "next_practice": string}');
    this.saveMemory([...this.loadMemory(), r.weakness]);
    const entry = { goal: s.goal, score: this.clamp(r.score, 1, 10), date: new Date().toLocaleDateString("en-GB") };
    try { localStorage.setItem("bt-progress", JSON.stringify([...this.loadProgress(), entry].slice(-10))); } catch {}
    return r;
  }
};
