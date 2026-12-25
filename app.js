const $ = id => document.getElementById(id);
const show = id => ["home", "chat", "report"].forEach(s => $(s).hidden = s !== id);

function add(cls, text) {
  const p = document.createElement("p");
  p.className = cls;
  p.textContent = text;
  $("log").append(p);
  p.scrollIntoView();
}

function speak(text) {
  if (!window.speechSynthesis) return;
  speechSynthesis.cancel();
  const u = new SpeechSynthesisUtterance(text);
  u.lang = Agent.lang;
  speechSynthesis.speak(u);
}

function drawProgress() {
  const list = Agent.loadProgress().slice().reverse();
  $("progress").replaceChildren(...(list.length ? list.map(e => `${e.date}: ${e.score}/10 - ${e.goal}`) : ["No practice yet"]).map(t => {
    const li = document.createElement("li");
    li.textContent = t;
    return li;
  }));
}

function drawMemory() {
  const list = Agent.loadMemory();
  $("memory").replaceChildren(...(list.length ? list : ["Nothing yet"]).map(t => {
    const li = document.createElement("li");
    li.textContent = t;
    return li;
  }));
}

async function run(work) {
  const buttons = document.querySelectorAll("button");
  buttons.forEach(b => b.disabled = true);
  $("status").textContent = "Coach is thinking...";
  try {
    await work();
    $("status").textContent = "";
  } catch (e) {
    $("status").textContent = "Error: " + e.message;
  } finally {
    buttons.forEach(b => b.disabled = false);
  }
}

$("start").onclick = () => {
  Agent.key = $("key").value.trim();
  Agent.lang = $("lang").value;
  const goal = $("goal").value.trim();
  if (!Agent.key || !goal) return $("status").textContent = "Enter your API key and a goal.";
  try { localStorage.setItem("bt-key", Agent.key); } catch {}
  run(async () => {
    const s = await Agent.plan(goal, $("person").value.trim());
    $("log").replaceChildren();
    $("score").textContent = "-";
    $("scene").textContent = `${s.role}\n${s.scene}`;
    $("level").textContent = s.difficulty;
    show("chat");
    add("them", s.opening);
    speak(s.opening);
  });
};

async function finish() {
  const r = await Agent.reflect();
  $("summary").textContent = `Score: ${r.score}/10\n\nStrength: ${r.strength}\n\nImprove: ${r.weakness}\n\n` +
    `Better sentence: ${r.better_sentence}\n\nNext practice: ${r.next_practice}`;
  drawMemory();
  drawProgress();
  show("report");
}

$("send").onclick = () => {
  const text = $("msg").value.trim();
  if (!text) return;
  run(async () => {
    const d = await Agent.turn(text);
    add("you", text);
    $("msg").value = "";
    add("them", d.reply);
    add("coach", `Agent decision: ${d.action}. ${d.observation}${d.tip ? "\nTip: " + d.tip : ""}`);
    $("level").textContent = d.difficulty;
    $("score").textContent = d.score;
    speak(d.reply);
    if (d.action === "end") await finish();
  });
};

$("preset").onchange = () => { if ($("preset").value) $("goal").value = $("preset").value; };
$("hint").onclick = () => run(async () => add("coach", "You could say: " + await Agent.hint()));
$("end").onclick = () => run(finish);
$("again").onclick = () => show("home");
$("clear").onclick = () => { Agent.saveMemory([]); try { localStorage.removeItem("bt-progress"); } catch {} drawMemory(); drawProgress(); };

$("mic").onclick = () => {
  const Recognition = window.SpeechRecognition || window.webkitSpeechRecognition;
  if (!Recognition) return $("status").textContent = "Voice input needs Chrome. You can type instead.";
  speechSynthesis.cancel();
  const rec = new Recognition();
  rec.lang = Agent.lang;
  rec.onresult = e => $("msg").value = e.results[0][0].transcript;
  rec.onerror = e => $("status").textContent = "Microphone error: " + e.error;
  rec.onend = () => $("mic").textContent = "Speak";
  rec.start();
  $("mic").textContent = "Listening...";
};

try { $("person").value = localStorage.getItem("bt-person") || ""; } catch {}
$("person").onchange = () => { try { localStorage.setItem("bt-person", $("person").value.trim()); } catch {} };
try { $("key").value = localStorage.getItem("bt-key") || ""; } catch {}
drawMemory();
drawProgress();
if ("serviceWorker" in navigator) navigator.serviceWorker.register("sw.js").catch(() => {});
